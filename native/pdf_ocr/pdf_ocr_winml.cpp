#include "pdf_ocr_winml.h"

#include <winml/onnxruntime_cxx_api.h>
#include <winml/dml_provider_factory.h>

#include <wrl/client.h>

#include <d3d12.h>
#include <dxgi1_6.h>

#include <array>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <initializer_list>
#include <limits>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace {

thread_local std::string g_last_error;

void SetError(const std::string& message) { g_last_error = message; }

void ThrowOrtError(OrtStatus* status, const char* operation) {
  if (!status) return;
  const char* message = Ort::GetApi().GetErrorMessage(status);
  const std::string copy = message ? message : "unknown error";
  Ort::GetApi().ReleaseStatus(status);
  throw std::runtime_error(std::string(operation) + ": " + copy);
}

std::string LuidKey(const LUID& luid) {
  const uint64_t key = (static_cast<uint64_t>(luid.HighPart) << 32) |
                       static_cast<uint64_t>(luid.LowPart);
  return std::to_string(key);
}

std::string EpName(const Ort::ConstEpDevice& device) {
  const char* name = device.EpName();
  return name ? std::string(name) : std::string();
}

std::string DeviceListDescription(
    const std::vector<Ort::ConstEpDevice>& devices) {
  std::string result = std::to_string(devices.size()) + " device(s)";
  for (size_t i = 0; i < devices.size(); ++i) {
    const char* kind = "other";
    if (devices[i].Device().Type() == OrtHardwareDeviceType_CPU) kind = "cpu";
    if (devices[i].Device().Type() == OrtHardwareDeviceType_GPU) kind = "gpu";
    result += " [" + std::to_string(i) + ":" + EpName(devices[i]) + "/" +
              kind + "]";
  }
  return result;
}

size_t CheckedProduct(std::initializer_list<size_t> values) {
  const size_t limit = (std::numeric_limits<size_t>::max)();
  size_t result = 1;
  for (const size_t value : values) {
    if (value != 0 && result > limit / value) {
      throw std::overflow_error("tensor element count overflow");
    }
    result *= value;
  }
  return result;
}

int CheckedInt(size_t value) {
  if (value > static_cast<size_t>((std::numeric_limits<int>::max)())) {
    throw std::overflow_error("tensor length does not fit the C ABI");
  }
  return static_cast<int>(value);
}

std::vector<Ort::ConstEpDevice> SelectCpu(
    const std::vector<Ort::ConstEpDevice>& devices) {
  std::vector<Ort::ConstEpDevice> selected;
  for (const auto& device : devices) {
    const char* name = device.EpName();
    if (name && std::string(name) == "CPUExecutionProvider") {
      selected.push_back(device);
    }
  }
  return selected;
}

int ParseDxgiAdapter(const char* adapter_text) {
  if (!adapter_text) {
    throw std::runtime_error("GPU device has no DXGI adapter metadata");
  }
  size_t consumed = 0;
  int adapter = 0;
  try {
    adapter = std::stoi(adapter_text, &consumed);
  } catch (const std::exception&) {
    throw std::runtime_error("GPU device has an invalid DXGI adapter");
  }
  if (consumed != std::strlen(adapter_text)) {
    throw std::runtime_error("GPU device has an invalid DXGI adapter");
  }
  return adapter;
}

struct DxgiAdapterSelection {
  int index = -1;
  std::string luid;
};

/* LowIL AppContainer processes can hide catalog GPU devices while DXGI
   still enumerates the adapters. This diagnostic fallback keeps the same
   index and LUID checks without changing the production provider path. */
DxgiAdapterSelection SelectDxgiAdapter(int requested) {
  Microsoft::WRL::ComPtr<IDXGIFactory1> factory;
  const HRESULT factory_hr = CreateDXGIFactory1(IID_PPV_ARGS(&factory));
  if (FAILED(factory_hr) || !factory) {
    throw std::runtime_error("CreateDXGIFactory1 failed with code " +
                             std::to_string(static_cast<long>(factory_hr)));
  }
  std::string available;
  for (UINT index = 0;; ++index) {
    Microsoft::WRL::ComPtr<IDXGIAdapter1> adapter;
    const HRESULT enum_hr = factory->EnumAdapters1(index, &adapter);
    if (enum_hr == DXGI_ERROR_NOT_FOUND) break;
    if (FAILED(enum_hr) || !adapter) {
      throw std::runtime_error("EnumAdapters1 failed with code " +
                               std::to_string(static_cast<long>(enum_hr)));
    }
    DXGI_ADAPTER_DESC1 desc = {};
    const HRESULT desc_hr = adapter->GetDesc1(&desc);
    if (FAILED(desc_hr)) {
      throw std::runtime_error("GetDesc1 failed with code " +
                               std::to_string(static_cast<long>(desc_hr)));
    }
    available += " [" + std::to_string(index) + ":LUID:" +
                 LuidKey(desc.AdapterLuid) +
                 ((desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE)
                      ? ":software]"
                      : ":hardware]");
    if (static_cast<int>(index) == requested) {
      if (desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE) {
        throw std::runtime_error("the requested DXGI adapter is software");
      }
      return DxgiAdapterSelection{static_cast<int>(index),
                                  LuidKey(desc.AdapterLuid)};
    }
  }
  throw std::runtime_error("DXGI adapter index is unavailable; " + available);
}

/* The benchmark GPU path is deliberately separate from the production
   AppendExecutionProvider_V2 path. It verifies the DXGI adapter and the
   D3D12 queue LUID before any session is created. The queue is borrowed
   from SessionOptions in ORT 1.30.1 and must not be released here. */
void AppendBenchmarkDml(Ort::SessionOptions& options, int adapter,
                        const std::string& expected_luid,
                        std::string* actual_luid) {
  const void* provider_api = nullptr;
  ThrowOrtError(
      Ort::GetApi().GetExecutionProviderApi("DML", ORT_API_VERSION,
                                            &provider_api),
      "GetExecutionProviderApi");
  const auto* dml_api = static_cast<const OrtDmlApi*>(provider_api);
  if (!dml_api) throw std::runtime_error("DirectML API is unavailable");
  ThrowOrtError(
      dml_api->SessionOptionsAppendExecutionProvider_DML(options, adapter),
      "SessionOptionsAppendExecutionProvider_DML");
  ID3D12CommandQueue* queue = nullptr;
  ThrowOrtError(dml_api->GetDMLCommandQueue(options, &queue),
                "GetDMLCommandQueue");
  if (!queue) throw std::runtime_error("DirectML queue is missing");
  Microsoft::WRL::ComPtr<ID3D12Device> d3d_device;
  const HRESULT hr = queue->GetDevice(IID_PPV_ARGS(&d3d_device));
  if (FAILED(hr) || !d3d_device) {
    throw std::runtime_error("D3D12 device query failed with code " +
                             std::to_string(static_cast<long>(hr)));
  }
  const std::string luid = LuidKey(d3d_device->GetAdapterLuid());
  if (!expected_luid.empty() && luid != expected_luid) {
    throw std::runtime_error("DirectML queue LUID does not match the device");
  }
  *actual_luid = luid;
}

struct EpAssignments {
  size_t dml = 0;
  size_t cpu = 0;
  size_t total = 0;
};

EpAssignments ReadAssignments(Ort::Session& session) {
  EpAssignments result;
  const auto assignments = session.GetEpGraphAssignmentInfo();
  for (const auto& subgraph : assignments) {
    const size_t count = subgraph.GetNodes().size();
    result.total += count;
    const std::string ep = subgraph.GetEpName();
    if (ep == "DmlExecutionProvider") result.dml += count;
    if (ep == "CPUExecutionProvider") result.cpu += count;
  }
  return result;
}

size_t FindHead(const std::vector<std::string>& names,
                const char* needle) {
  if (names.empty()) {
    throw std::runtime_error("the graph answers no output");
  }
  for (size_t i = 0; i < names.size(); ++i) {
    if (names[i].find(needle) != std::string::npos) return i;
  }
  return 0;
}

void CheckOutputType(const Ort::Value& value, int64_t expected) {
  const auto info = value.GetTensorTypeAndShapeInfo();
  if (info.GetElementType() != expected) {
    throw std::runtime_error("the graph output type does not match the session");
  }
}

const char* ElementTypeName(int64_t type) {
  if (type == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT) return "float";
  if (type == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16) return "float16";
  return "other";
}

/* Benchmark-only IEEE 754 binary16 conversion. The production entry point
   never calls these helpers: its float C ABI and its FP32 graph I/O stay
   unchanged. */
uint16_t FloatToFloat16Bits(float value) {
  uint32_t bits = 0;
  std::memcpy(&bits, &value, sizeof(bits));
  const uint32_t sign = (bits >> 16) & 0x8000u;
  const uint32_t exponent = (bits >> 23) & 0xffu;
  const uint32_t mantissa = bits & 0x007fffffu;
  if (exponent == 0xffu) {
    if (mantissa == 0) {
      return static_cast<uint16_t>(sign | 0x7c00u);
    }
    uint32_t payload = mantissa >> 13;
    if (payload == 0) payload = 1;
    return static_cast<uint16_t>(sign | 0x7c00u | payload);
  }
  int half_exponent = static_cast<int>(exponent) - 127 + 15;
  if (half_exponent >= 0x1f) {
    return static_cast<uint16_t>(sign | 0x7c00u);
  }
  if (half_exponent <= 0) {
    if (half_exponent < -10) {
      return static_cast<uint16_t>(sign);
    }
    const uint32_t full_mantissa = mantissa | 0x00800000u;
    const int shift = 14 - half_exponent;
    uint32_t half_mantissa = full_mantissa >> shift;
    const uint32_t remainder = full_mantissa & ((1u << shift) - 1u);
    const uint32_t halfway = 1u << (shift - 1);
    if (remainder > halfway ||
        (remainder == halfway && (half_mantissa & 1u) != 0)) {
      half_mantissa += 1;
    }
    if (half_mantissa >= 0x400u) {
      return static_cast<uint16_t>(sign | 0x0400u);
    }
    return static_cast<uint16_t>(sign | half_mantissa);
  }
  uint32_t half_mantissa = mantissa >> 13;
  const uint32_t remainder = mantissa & 0x1fffu;
  if (remainder > 0x1000u ||
      (remainder == 0x1000u && (half_mantissa & 1u) != 0)) {
    half_mantissa += 1;
    if (half_mantissa == 0x400u) {
      half_mantissa = 0;
      half_exponent += 1;
      if (half_exponent >= 0x1f) {
        return static_cast<uint16_t>(sign | 0x7c00u);
      }
    }
  }
  return static_cast<uint16_t>(
      sign | (static_cast<uint32_t>(half_exponent) << 10) | half_mantissa);
}

float Float16BitsToFloat(uint16_t bits) {
  const uint32_t sign = (static_cast<uint32_t>(bits) & 0x8000u) << 16;
  const uint32_t exponent = (bits >> 10) & 0x1fu;
  const uint32_t mantissa = bits & 0x03ffu;
  uint32_t output = 0;
  if (exponent == 0) {
    if (mantissa == 0) {
      output = sign;
    } else {
      int exp = -14;
      uint32_t normalized = mantissa;
      while ((normalized & 0x0400u) == 0) {
        normalized <<= 1;
        --exp;
      }
      normalized &= 0x03ffu;
      output = sign | (static_cast<uint32_t>(exp + 127) << 23) |
               (normalized << 13);
    }
  } else if (exponent == 0x1fu) {
    output = sign | 0x7f800000u | (mantissa << 13);
  } else {
    output = sign |
             (static_cast<uint32_t>(static_cast<int>(exponent) - 15 + 127)
              << 23) |
             (mantissa << 13);
  }
  float value = 0.0f;
  std::memcpy(&value, &output, sizeof(value));
  return value;
}

}  // namespace

struct PdfoWinmlSession {
  PdfoWinmlSession(const unsigned char* det_model, int det_model_size,
                   const unsigned char* rec_model, int rec_model_size,
                   const char* provider, int rec_classes,
                   int device_index, bool benchmark)
      : env_(ORT_LOGGING_LEVEL_WARNING, "lestang-ocr-winml"),
        det_session_(nullptr),
        rec_session_(nullptr),
        det_output_(nullptr),
        rec_output_(nullptr),
        rec_classes_(rec_classes),
        requested_provider_(provider ? provider : ""),
        device_index_(device_index),
        benchmark_(benchmark) {
    if (!det_model || det_model_size <= 0 || !rec_model ||
        rec_model_size <= 0) {
      throw std::invalid_argument("the ONNX model bytes are missing");
    }
    if (!provider) throw std::invalid_argument("the provider is missing");
    requested_provider_ = provider;
    if (!benchmark && requested_provider_ != "cpu") {
      throw std::invalid_argument("only the cpu provider is implemented");
    }
    if (benchmark && requested_provider_ != "cpu" &&
        requested_provider_ != "gpu") {
      throw std::invalid_argument("benchmark provider must be cpu or gpu");
    }
    if (rec_classes < 0) {
      throw std::invalid_argument("rec_classes cannot be negative");
    }
    if (benchmark && requested_provider_ == "gpu" && device_index < 0) {
      throw std::invalid_argument("GPU benchmark requires a device index");
    }

    Ort::SessionOptions options;
    options.SetIntraOpNumThreads(1);
    /* GetEpDevices is called once here, at session creation only. */
    const auto devices = env_.GetEpDevices();
    std::vector<Ort::ConstEpDevice> selected_devices;
    if (requested_provider_ == "cpu") {
      if (device_index >= 0) {
        if (static_cast<size_t>(device_index) >= devices.size()) {
          throw std::runtime_error("CPU device index is unavailable; " +
                                   DeviceListDescription(devices));
        }
        const auto& device = devices[static_cast<size_t>(device_index)];
        if (device.Device().Type() != OrtHardwareDeviceType_CPU ||
            EpName(device) != "CPUExecutionProvider") {
          throw std::runtime_error("selected device is not a CPU device");
        }
        selected_devices.push_back(device);
      } else {
        selected_devices = SelectCpu(devices);
      }
      if (selected_devices.empty()) {
        throw std::runtime_error("CPUExecutionProvider is unavailable; " +
                                 DeviceListDescription(devices));
      }
      if (benchmark) {
        options.AddConfigEntry("session.record_ep_graph_assignment_info", "1");
      }
      Ort::KeyValuePairs ep_options;
      options.AppendExecutionProvider_V2(env_, selected_devices, ep_options);
      actual_provider_ = "cpu";
    } else {
      int adapter = device_index;
      std::string expected_luid;
      bool dxgi_fallback = false;
      if (static_cast<size_t>(device_index) < devices.size() &&
          devices[static_cast<size_t>(device_index)].Device().Type() ==
              OrtHardwareDeviceType_GPU) {
        const auto& device = devices[static_cast<size_t>(device_index)];
        const auto metadata = device.Device().Metadata();
        const char* adapter_text = metadata.GetValue("DxgiAdapterNumber");
        const char* expected_luid_text = metadata.GetValue("LUID");
        if (!expected_luid_text) {
          throw std::runtime_error("GPU device has no DXGI adapter metadata");
        }
        adapter = ParseDxgiAdapter(adapter_text);
        expected_luid = expected_luid_text;
      } else {
        const auto selected = SelectDxgiAdapter(device_index);
        adapter = selected.index;
        expected_luid = selected.luid;
        dxgi_fallback = true;
      }
      options.AddConfigEntry("session.record_ep_graph_assignment_info", "1");
      AppendBenchmarkDml(options, adapter, expected_luid, &actual_luid_);
      dxgi_adapter_ = adapter;
      dxgi_fallback_ = dxgi_fallback;
      actual_provider_ = "dml";
      legacy_dml_ = true;
    }

    det_session_ = Ort::Session(
        env_, det_model, static_cast<size_t>(det_model_size), options);
    rec_session_ = Ort::Session(
        env_, rec_model, static_cast<size_t>(rec_model_size), options);

    const auto det_inputs = det_session_.GetInputNames();
    const auto rec_inputs = rec_session_.GetInputNames();
    if (det_inputs.size() != 1 || rec_inputs.size() != 1) {
      throw std::runtime_error("each OCR graph must have one input");
    }
    det_input_name_ = det_inputs[0];
    rec_input_name_ = rec_inputs[0];

    const auto det_outputs = det_session_.GetOutputNames();
    const auto rec_outputs = rec_session_.GetOutputNames();
    det_head_ = FindHead(det_outputs, "sigmoid");
    rec_head_ = FindHead(rec_outputs, "ctc");
    det_output_name_ = det_outputs[det_head_];
    rec_output_name_ = rec_outputs[rec_head_];

    det_input_type_ = det_session_.GetInputTypeInfo(0)
                          .GetTensorTypeAndShapeInfo()
                          .GetElementType();
    rec_input_type_ = rec_session_.GetInputTypeInfo(0)
                          .GetTensorTypeAndShapeInfo()
                          .GetElementType();
    det_output_type_ = det_session_.GetOutputTypeInfo(det_head_)
                           .GetTensorTypeAndShapeInfo()
                           .GetElementType();
    rec_output_type_ = rec_session_.GetOutputTypeInfo(rec_head_)
                           .GetTensorTypeAndShapeInfo()
                           .GetElementType();
    const auto supported_io = [benchmark](int64_t type) {
      return type == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT ||
             (benchmark && type == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16);
    };
    if (!supported_io(det_input_type_) || !supported_io(rec_input_type_) ||
        !supported_io(det_output_type_) || !supported_io(rec_output_type_)) {
      throw std::runtime_error(
          benchmark ? "benchmark graphs must have float or float16 I/O"
                    : "production graphs must have float I/O");
    }

    if (benchmark) {
      det_assignments_ = ReadAssignments(det_session_);
      rec_assignments_ = ReadAssignments(rec_session_);
      if (requested_provider_ == "gpu" &&
          (det_assignments_.dml == 0 || rec_assignments_.dml == 0)) {
        throw std::runtime_error(
            "GPU benchmark has no DML assignment in one OCR graph");
      }
      if (requested_provider_ == "cpu" &&
          (det_assignments_.dml != 0 || rec_assignments_.dml != 0)) {
        throw std::runtime_error("CPU benchmark unexpectedly uses DML");
      }
    }
  }

  std::string ProviderInfoJson() const {
    char buffer[1024];
    const int written = std::snprintf(
        buffer, sizeof(buffer),
        "{\"requested_provider\":\"%s\",\"actual_provider\":\"%s\","
        "\"device_index\":%d,\"dxgi_adapter\":%d,"
        "\"gpu_device_source\":\"%s\",\"legacy_dml\":%d,"
        "\"adapter_luid\":\"%s\","
        "\"det_dml_nodes\":%zu,\"rec_dml_nodes\":%zu,"
        "\"det_cpu_nodes\":%zu,\"rec_cpu_nodes\":%zu,"
        "\"det_total_nodes\":%zu,\"rec_total_nodes\":%zu,"
        "\"gpu_fallback\":\"%s\"",
        requested_provider_.c_str(), actual_provider_.c_str(), device_index_,
        dxgi_adapter_, requested_provider_ == "gpu"
            ? (dxgi_fallback_ ? "dxgi_fallback" : "ep_device")
            : "not_applicable",
        legacy_dml_ ? 1 : 0, actual_luid_.c_str(), det_assignments_.dml,
        rec_assignments_.dml, det_assignments_.cpu, rec_assignments_.cpu,
        det_assignments_.total, rec_assignments_.total,
        requested_provider_ == "gpu"
            ? (det_assignments_.cpu + rec_assignments_.cpu > 0
                   ? "partial_cpu"
                   : "none")
            : "not_applicable");
    if (written < 0) return "{}";
    const size_t length = static_cast<size_t>(written) < sizeof(buffer)
                              ? static_cast<size_t>(written)
                              : sizeof(buffer) - 1;
    std::string json(buffer, length);
    if (benchmark_) {
      char io[512];
      const int io_written = std::snprintf(
          io, sizeof(io),
          ",\"det_input_type\":\"%s\",\"det_output_type\":\"%s\","
          "\"rec_input_type\":\"%s\",\"rec_output_type\":\"%s\"",
          ElementTypeName(det_input_type_), ElementTypeName(det_output_type_),
          ElementTypeName(rec_input_type_), ElementTypeName(rec_output_type_));
      if (io_written > 0) {
        const size_t io_length =
            static_cast<size_t>(io_written) < sizeof(io)
                ? static_cast<size_t>(io_written)
                : sizeof(io) - 1;
        json.append(io, io_length);
      }
    }
    json.push_back('}');
    return json;
  }

  Ort::Value RunOne(Ort::Session& session, const std::string& input_name,
                    const std::string& output_name, int64_t input_type,
                    const float* chw, int w, int h) {
    if (!chw || w <= 0 || h <= 0) {
      throw std::invalid_argument("the inference input is invalid");
    }
    const size_t input_count = CheckedProduct(
        {3, static_cast<size_t>(w), static_cast<size_t>(h)});
    const std::array<int64_t, 4> input_shape = {
        1, 3, static_cast<int64_t>(h), static_cast<int64_t>(w)};
    auto memory_info =
        Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
    Ort::Value input(nullptr);
    std::vector<uint16_t> fp16_input;
    if (input_type == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT) {
      input = Ort::Value::CreateTensor<float>(
          memory_info, const_cast<float*>(chw), input_count,
          input_shape.data(), input_shape.size());
    } else if (input_type == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16 &&
               benchmark_) {
      /* Diagnostic control only: the C ABI stays float, this benchmark
         session converts its input to the graph FP16 boundary. */
      fp16_input.resize(input_count);
      for (size_t i = 0; i < input_count; ++i) {
        fp16_input[i] = FloatToFloat16Bits(chw[i]);
      }
      input = Ort::Value::CreateTensor(
          memory_info, fp16_input.data(),
          fp16_input.size() * sizeof(uint16_t), input_shape.data(),
          input_shape.size(), ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16);
    } else {
      throw std::runtime_error(
          "the graph input type is not supported by this session");
    }
    const char* input_names[] = {input_name.c_str()};
    const char* output_names[] = {output_name.c_str()};
    Ort::RunOptions run_options(nullptr);
    auto outputs = session.Run(run_options, input_names, &input, 1,
                               output_names, 1);
    if (outputs.size() != 1) {
      throw std::runtime_error("the graph did not answer one output");
    }
    return std::move(outputs[0]);
  }

  void Detect(const float* chw, int w, int h, const float** out,
              int* out_length, int* out_w, int* out_h) {
    det_output_ = Ort::Value(nullptr);
    det_output_float_.clear();
    det_output_ = RunOne(det_session_, det_input_name_, det_output_name_,
                         det_input_type_, chw, w, h);
    CheckOutputType(det_output_, det_output_type_);
    const auto info = det_output_.GetTensorTypeAndShapeInfo();
    const auto shape = info.GetShape();
    if (shape.size() != 4 || shape[0] != 1 || shape[1] != 1 ||
        shape[2] != static_cast<int64_t>(h) ||
        shape[3] != static_cast<int64_t>(w)) {
      throw std::runtime_error(
          "the detection map does not answer [1, 1, h, w]");
    }
    const size_t expected =
        CheckedProduct({static_cast<size_t>(w), static_cast<size_t>(h)});
    if (info.GetElementCount() != expected) {
      throw std::runtime_error("the detection map has a wrong length");
    }
    const float* data = nullptr;
    if (det_output_type_ == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT) {
      data = det_output_.GetTensorMutableData<float>();
    } else {
      const uint16_t* raw = static_cast<const uint16_t*>(
          det_output_.GetTensorMutableRawData());
      if (!raw) throw std::runtime_error("the detection map is null");
      det_output_float_.resize(expected);
      for (size_t i = 0; i < expected; ++i) {
        det_output_float_[i] = Float16BitsToFloat(raw[i]);
      }
      data = det_output_float_.data();
    }
    if (!data) throw std::runtime_error("the detection map is null");
    *out = data;
    *out_length = CheckedInt(expected);
    *out_w = w;
    *out_h = h;
  }

  void Recognize(const float* chw, int w, int h, const float** out,
                 int* out_length, int* steps, int* classes) {
    rec_output_ = Ort::Value(nullptr);
    rec_output_float_.clear();
    rec_output_ = RunOne(rec_session_, rec_input_name_, rec_output_name_,
                         rec_input_type_, chw, w, h);
    CheckOutputType(rec_output_, rec_output_type_);
    const auto info = rec_output_.GetTensorTypeAndShapeInfo();
    const auto shape = info.GetShape();
    int64_t step_count = 0;
    int64_t class_count = 0;
    if (shape.size() == 3 && shape[0] == 1) {
      step_count = shape[1];
      class_count = shape[2];
    } else if (shape.size() == 2) {
      step_count = shape[0];
      class_count = shape[1];
    } else {
      throw std::runtime_error(
          "the recognition head does not answer steps x classes");
    }
    if (step_count <= 0 || class_count <= 0) {
      throw std::runtime_error("the recognition head has an empty shape");
    }
    if (rec_classes_ > 0 && class_count != rec_classes_) {
      throw std::runtime_error("the recognition head has wrong classes");
    }
    const size_t expected = CheckedProduct(
        {static_cast<size_t>(step_count), static_cast<size_t>(class_count)});
    if (info.GetElementCount() != expected) {
      throw std::runtime_error("the recognition head has a wrong length");
    }
    const float* data = nullptr;
    if (rec_output_type_ == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT) {
      data = rec_output_.GetTensorMutableData<float>();
    } else {
      const uint16_t* raw = static_cast<const uint16_t*>(
          rec_output_.GetTensorMutableRawData());
      if (!raw) throw std::runtime_error("the recognition logits are null");
      rec_output_float_.resize(expected);
      for (size_t i = 0; i < expected; ++i) {
        rec_output_float_[i] = Float16BitsToFloat(raw[i]);
      }
      data = rec_output_float_.data();
    }
    if (!data) throw std::runtime_error("the recognition logits are null");
    *out = data;
    *out_length = CheckedInt(expected);
    *steps = CheckedInt(static_cast<size_t>(step_count));
    *classes = CheckedInt(static_cast<size_t>(class_count));
  }

  void ReleaseOutputs() {
    det_output_ = Ort::Value(nullptr);
    rec_output_ = Ort::Value(nullptr);
    det_output_float_.clear();
    rec_output_float_.clear();
  }

  Ort::Env env_;
  Ort::Session det_session_;
  Ort::Session rec_session_;
  Ort::Value det_output_;
  Ort::Value rec_output_;
  std::vector<float> det_output_float_;
  std::vector<float> rec_output_float_;
  int64_t det_input_type_ = ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT;
  int64_t rec_input_type_ = ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT;
  int64_t det_output_type_ = ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT;
  int64_t rec_output_type_ = ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT;
  std::string det_input_name_;
  std::string rec_input_name_;
  std::string det_output_name_;
  std::string rec_output_name_;
  size_t det_head_ = 0;
  size_t rec_head_ = 0;
  int rec_classes_ = 0;
  std::string requested_provider_;
  std::string actual_provider_;
  std::string actual_luid_;
  int device_index_ = -1;
  int dxgi_adapter_ = -1;
  bool dxgi_fallback_ = false;
  bool benchmark_ = false;
  bool legacy_dml_ = false;
  EpAssignments det_assignments_;
  EpAssignments rec_assignments_;
};

PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int rec_classes) {
  g_last_error.clear();
  try {
    return new PdfoWinmlSession(det_model, det_model_size, rec_model,
                                rec_model_size, provider, rec_classes, -1,
                                false);
  } catch (const Ort::Exception& e) {
    SetError(std::string("onnxruntime: ") + e.what());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML session creation failure");
  }
  return nullptr;
}

PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create_benchmark(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int device_index, int rec_classes) {
  g_last_error.clear();
  try {
    return new PdfoWinmlSession(det_model, det_model_size, rec_model,
                                rec_model_size, provider, rec_classes,
                                device_index, true);
  } catch (const Ort::Exception& e) {
    SetError(std::string("onnxruntime benchmark: ") + e.what());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML benchmark session creation failure");
  }
  return nullptr;
}

PDFO_WINML_EXPORT int pdfo_winml_provider_info(
    PdfoWinmlSession* session, char* out, int cap) {
  g_last_error.clear();
  if (!session || cap < 0 || (cap > 0 && !out)) {
    SetError("invalid provider info argument");
    return -2;
  }
  try {
    const std::string json = session->ProviderInfoJson();
    if (out && cap > 0) {
      const size_t count = json.size() < static_cast<size_t>(cap - 1)
                               ? json.size()
                               : static_cast<size_t>(cap - 1);
      if (count > 0) std::memcpy(out, json.data(), count);
      out[count] = '\0';
    }
    return static_cast<int>(json.size());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML provider info failure");
  }
  return -3;
}

PDFO_WINML_EXPORT void pdfo_winml_destroy(PdfoWinmlSession* session) {
  try {
    delete session;
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML session destruction failure");
  }
}

PDFO_WINML_EXPORT int pdfo_winml_det(
    PdfoWinmlSession* session, const float* chw, int w, int h,
    const float** out, int* out_length, int* out_w, int* out_h) {
  g_last_error.clear();
  if (!session || !chw || !out || !out_length || !out_w || !out_h) {
    SetError("invalid detection argument");
    return -2;
  }
  try {
    session->Detect(chw, w, h, out, out_length, out_w, out_h);
    return 0;
  } catch (const Ort::Exception& e) {
    SetError(std::string("onnxruntime detection: ") + e.what());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML detection failure");
  }
  return -3;
}

PDFO_WINML_EXPORT int pdfo_winml_rec(
    PdfoWinmlSession* session, const float* chw, int w, int h,
    const float** out, int* out_length, int* steps, int* classes) {
  g_last_error.clear();
  if (!session || !chw || !out || !out_length || !steps || !classes) {
    SetError("invalid recognition argument");
    return -2;
  }
  try {
    session->Recognize(chw, w, h, out, out_length, steps, classes);
    return 0;
  } catch (const Ort::Exception& e) {
    SetError(std::string("onnxruntime recognition: ") + e.what());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML recognition failure");
  }
  return -3;
}

PDFO_WINML_EXPORT void pdfo_winml_release_outputs(
    PdfoWinmlSession* session) {
  if (session) session->ReleaseOutputs();
}

PDFO_WINML_EXPORT const char* pdfo_winml_last_error(void) {
  return g_last_error.c_str();
}
