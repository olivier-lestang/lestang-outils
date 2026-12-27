#include "pdf_ocr_winml.h"

#include <winml/onnxruntime_cxx_api.h>
#include <winml/dml_provider_factory.h>

#include <windows.h>
#include <wrl/client.h>

#include <d3d12.h>
#include <dxgi1_6.h>

#include <array>
#include <cstdint>
#include <cstdlib>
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

std::string JsonEscape(const std::string& value) {
  static const char hex[] = "0123456789abcdef";
  std::string escaped;
  escaped.reserve(value.size());
  for (const char raw : value) {
    const unsigned char c = static_cast<unsigned char>(raw);
    switch (c) {
      case '"': escaped += "\\\""; break;
      case '\\': escaped += "\\\\"; break;
      case '\b': escaped += "\\b"; break;
      case '\f': escaped += "\\f"; break;
      case '\n': escaped += "\\n"; break;
      case '\r': escaped += "\\r"; break;
      case '\t': escaped += "\\t"; break;
      default:
        if (c < 0x20) {
          escaped += "\\u00";
          escaped.push_back(hex[(c >> 4) & 0x0f]);
          escaped.push_back(hex[c & 0x0f]);
        } else {
          escaped.push_back(static_cast<char>(c));
        }
    }
  }
  return escaped;
}

void AppendJsonString(std::string* json, const std::string& value) {
  json->push_back('"');
  json->append(JsonEscape(value));
  json->push_back('"');
}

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
  if (consumed != std::strlen(adapter_text) || adapter < 0) {
    throw std::runtime_error("GPU device has an invalid DXGI adapter");
  }
  return adapter;
}

std::string NormalizeLuid(const char* luid_text) {
  if (!luid_text || !*luid_text || *luid_text == '-') {
    throw std::runtime_error("GPU device has an invalid LUID");
  }
  size_t consumed = 0;
  unsigned long long value = 0;
  try {
    value = std::stoull(luid_text, &consumed, 10);
  } catch (const std::exception&) {
    throw std::runtime_error("GPU device has an invalid LUID");
  }
  if (consumed != std::strlen(luid_text)) {
    throw std::runtime_error("GPU device has an invalid LUID");
  }
  return std::to_string(value);
}

struct ExplicitDxgiTarget {
  int adapter = -1;
  std::string luid;
  bool present = false;
};

/* MSVC /W4 /WX promotes the std::getenv deprecation warning C4996 to a
   build error. Use the secure CRT API there and fail closed on read errors. */
std::string ReadEnvironment(const char* name) {
#if defined(_MSC_VER)
  char* raw = nullptr;
  size_t len = 0;
  const int error = _dupenv_s(&raw, &len, name);
  if (error != 0) {
    std::free(raw);
    throw std::runtime_error("failed to read environment variable");
  }
  if (raw == nullptr) return std::string();
  const std::string value(raw);
  std::free(raw);
  return value;
#else
  const char* raw = std::getenv(name);
  return raw == nullptr ? std::string() : std::string(raw);
#endif
}

/* Benchmark-only explicit DXGI selection. The two values are required
   together so an EP catalog index is never reused as a DXGI index. */
ExplicitDxgiTarget ReadExplicitDxgiTarget() {
  const std::string adapter_text =
      ReadEnvironment("OCR_BENCH_DXGI_ADAPTER");
  const std::string luid_text =
      ReadEnvironment("OCR_BENCH_GPU_LUID");
  const bool has_adapter = !adapter_text.empty();
  const bool has_luid = !luid_text.empty();
  if (has_adapter != has_luid) {
    throw std::runtime_error(
        "explicit DXGI selection requires both OCR_BENCH_DXGI_ADAPTER "
        "and OCR_BENCH_GPU_LUID");
  }
  ExplicitDxgiTarget result;
  if (!has_adapter) return result;
  result.adapter = ParseDxgiAdapter(adapter_text.c_str());
  result.luid = NormalizeLuid(luid_text.c_str());
  result.present = true;
  return result;
}

/* Production GPU FP16 opt-in has its own variables. All five values are
   mandatory at the native boundary too, so a direct C ABI caller cannot
   bypass the worker's explicit opt-in. An EP catalog index is never silently
   reused as a DXGI adapter index, and a missing LUID never falls back to
   another GPU. */
int ParseOptInDeviceIndex(const std::string& text) {
  size_t consumed = 0;
  int value = -1;
  try {
    value = std::stoi(text, &consumed);
  } catch (const std::exception&) {
    throw std::runtime_error("GPU FP16 opt-in has an invalid device index");
  }
  if (consumed != text.size() || value < 0) {
    throw std::runtime_error("GPU FP16 opt-in has an invalid device index");
  }
  return value;
}

ExplicitDxgiTarget ReadOptInDxgiTarget(int device_index) {
  if (ReadEnvironment("OCR_WINML") != "1" ||
      ReadEnvironment("OCR_WINML_GPU_FP16") != "1") {
    throw std::runtime_error(
        "GPU FP16 opt-in requires OCR_WINML=1 and "
        "OCR_WINML_GPU_FP16=1");
  }
  const std::string device_text =
      ReadEnvironment("OCR_WINML_GPU_DEVICE_INDEX");
  if (device_text.empty() ||
      ParseOptInDeviceIndex(device_text) != device_index) {
    throw std::runtime_error(
        "GPU FP16 opt-in device index does not match "
        "OCR_WINML_GPU_DEVICE_INDEX");
  }
  const std::string adapter_text =
      ReadEnvironment("OCR_WINML_DXGI_ADAPTER");
  const std::string luid_text = ReadEnvironment("OCR_WINML_GPU_LUID");
  if (adapter_text.empty() || luid_text.empty()) {
    throw std::runtime_error(
        "GPU FP16 opt-in requires both OCR_WINML_DXGI_ADAPTER "
        "and OCR_WINML_GPU_LUID");
  }
  ExplicitDxgiTarget result;
  result.adapter = ParseDxgiAdapter(adapter_text.c_str());
  result.luid = NormalizeLuid(luid_text.c_str());
  result.present = true;
  return result;
}

struct DxgiAdapterSelection {
  int index = -1;
  std::string luid;
};

/* LowIL AppContainer processes can hide catalog GPU devices while DXGI
   still enumerates the adapters. Explicit benchmark and GPU FP16 opt-in
   targets use this enumeration and check the requested LUID. The default
   production CPU provider path never calls this selection. */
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

struct DxgiMemorySegmentSnapshot {
  bool ok = false;
  uint64_t usage_bytes = 0;
  uint64_t budget_bytes = 0;
  uint64_t available_for_reservation_bytes = 0;
  uint64_t current_reservation_bytes = 0;
  long error_code = 0;
};

struct DxgiVideoMemorySnapshot {
  int adapter_index = -1;
  int d3d_node_count = 0;
  int node_index = -1;
  std::string node_index_status = "unavailable";
  bool unavailable = false;
  std::string adapter_luid;
  std::string error;
  DxgiMemorySegmentSnapshot local;
  DxgiMemorySegmentSnapshot non_local;
};

DxgiMemorySegmentSnapshot QueryDxgiMemorySegment(
    IDXGIAdapter3* adapter, UINT node_index,
    DXGI_MEMORY_SEGMENT_GROUP group) {
  DxgiMemorySegmentSnapshot result;
  DXGI_QUERY_VIDEO_MEMORY_INFO info = {};
  const HRESULT hr = adapter->QueryVideoMemoryInfo(node_index, group, &info);
  if (FAILED(hr)) {
    result.error_code = static_cast<long>(hr);
    return result;
  }
  result.ok = true;
  result.usage_bytes = static_cast<uint64_t>(info.CurrentUsage);
  result.budget_bytes = static_cast<uint64_t>(info.Budget);
  result.available_for_reservation_bytes =
      static_cast<uint64_t>(info.AvailableForReservation);
  result.current_reservation_bytes =
      static_cast<uint64_t>(info.CurrentReservation);
  return result;
}

/* Benchmark-only DXGI query matched by the verified session LUID.
   QueryVideoMemoryInfo reports the calling process budget, usage and
   reservation. NodeIndex is a DXGI node index, not EnumAdapters1's index:
   use node 0 only when the D3D12 device proves it has one node. */
DxgiVideoMemorySnapshot ReadDxgiVideoMemorySnapshot(
    const std::string& expected_luid, int d3d_node_count) {
  DxgiVideoMemorySnapshot result;
  result.adapter_luid = expected_luid;
  result.d3d_node_count = d3d_node_count;
  Microsoft::WRL::ComPtr<IDXGIFactory1> factory;
  HRESULT hr = CreateDXGIFactory1(IID_PPV_ARGS(&factory));
  if (FAILED(hr) || !factory) {
    result.error = "CreateDXGIFactory1 failed with code " +
                   std::to_string(static_cast<long>(hr));
    return result;
  }
  for (UINT index = 0;; ++index) {
    Microsoft::WRL::ComPtr<IDXGIAdapter1> adapter;
    hr = factory->EnumAdapters1(index, &adapter);
    if (hr == DXGI_ERROR_NOT_FOUND) break;
    if (FAILED(hr) || !adapter) {
      result.error = "EnumAdapters1 failed with code " +
                     std::to_string(static_cast<long>(hr));
      return result;
    }
    DXGI_ADAPTER_DESC1 desc = {};
    hr = adapter->GetDesc1(&desc);
    if (FAILED(hr)) {
      result.error = "GetDesc1 failed with code " +
                     std::to_string(static_cast<long>(hr));
      return result;
    }
    if (LuidKey(desc.AdapterLuid) != expected_luid) continue;
    result.adapter_index = static_cast<int>(index);
    Microsoft::WRL::ComPtr<IDXGIAdapter3> adapter3;
    hr = adapter->QueryInterface(IID_PPV_ARGS(&adapter3));
    if (FAILED(hr) || !adapter3) {
      result.error = "IDXGIAdapter3 is unavailable with code " +
                     std::to_string(static_cast<long>(hr));
      return result;
    }
    if (d3d_node_count != 1) {
      result.unavailable = true;
      result.error = d3d_node_count > 1
          ? "D3D12 device has multiple nodes; an explicit node index is required"
          : "D3D12 device node count is unavailable";
      return result;
    }
    result.node_index = 0;
    result.node_index_status = "verified_single_node";
    result.local = QueryDxgiMemorySegment(
        adapter3.Get(), 0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL);
    result.non_local = QueryDxgiMemorySegment(
        adapter3.Get(), 0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL);
    return result;
  }
  result.error = "the selected DXGI adapter LUID is unavailable";
  return result;
}

std::string DxgiVideoMemoryJson(const DxgiVideoMemorySnapshot& snapshot) {
  const char* status = !snapshot.error.empty()
                           ? (snapshot.unavailable ? "unavailable" : "error")
                           : (snapshot.local.ok && snapshot.non_local.ok
                                  ? "ok"
                                  : "partial");
  std::string json = "{\"status\":";
  AppendJsonString(&json, status);
  json.append(",\"scope\":\"process_adapter_node\","
              "\"attribution\":\"process\",\"nodeIndex\":")
      .append(std::to_string(snapshot.node_index))
      .append(",\"nodeIndexStatus\":");
  AppendJsonString(&json, snapshot.node_index_status);
  json.append(",\"d3dNodeCount\":")
      .append(std::to_string(snapshot.d3d_node_count))
      .append(",\"processId\":")
      .append(std::to_string(GetCurrentProcessId()))
      .append(",\"adapterLuid\":");
  AppendJsonString(&json, snapshot.adapter_luid);
  if (snapshot.adapter_index >= 0) {
    json.append(",\"adapterIndex\":")
        .append(std::to_string(snapshot.adapter_index));
  }
  json.append(",\"error\":");
  if (snapshot.error.empty()) {
    json.append("null");
  } else {
    AppendJsonString(&json, snapshot.error);
  }
  const auto append_segment = [&json, &snapshot](
                                  const char* name,
                                  const DxgiMemorySegmentSnapshot& segment) {
    json.append(",\"").append(name).append("\":{");
    if (segment.ok) {
      json.append("\"status\":\"ok\",\"usageBytes\":")
          .append(std::to_string(segment.usage_bytes))
          .append(",\"budgetBytes\":")
          .append(std::to_string(segment.budget_bytes))
          .append(",\"availableForReservationBytes\":")
          .append(std::to_string(segment.available_for_reservation_bytes))
          .append(",\"currentReservationBytes\":")
          .append(std::to_string(segment.current_reservation_bytes))
          .append(",\"error\":null");
    } else if (!snapshot.error.empty()) {
      json.append("\"status\":\"unavailable\",\"error\":null");
    } else {
      json.append("\"status\":\"error\",\"error\":");
      AppendJsonString(&json,
                       "QueryVideoMemoryInfo failed with code " +
                           std::to_string(segment.error_code));
    }
    json.push_back('}');
  };
  append_segment("local", snapshot.local);
  append_segment("nonLocal", snapshot.non_local);
  json.push_back('}');
  return json;
}

/* The explicit GPU paths are deliberately separate from the default
   AppendExecutionProvider_V2 CPU path. They verify the DXGI adapter, the
   D3D12 queue LUID and the device node count before any session is created.
   The queue is borrowed from SessionOptions in ORT 1.30.1 and must not be
   released here. */
void AppendVerifiedDml(Ort::SessionOptions& options, int adapter,
                       const std::string& expected_luid,
                       std::string* actual_luid, int* d3d_node_count) {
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
  *d3d_node_count = static_cast<int>(d3d_device->GetNodeCount());
}

struct EpAssignedNodeInfo {
  std::string name;
  std::string domain;
  std::string operator_type;
};

struct EpAssignments {
  size_t dml = 0;
  size_t cpu = 0;
  size_t total = 0;
  std::vector<EpAssignedNodeInfo> cpu_nodes;
};

EpAssignments ReadAssignments(Ort::Session& session) {
  EpAssignments result;
  const auto assignments = session.GetEpGraphAssignmentInfo();
  for (const auto& subgraph : assignments) {
    const auto nodes = subgraph.GetNodes();
    result.total += nodes.size();
    const std::string ep = subgraph.GetEpName();
    if (ep == "DmlExecutionProvider") result.dml += nodes.size();
    if (ep == "CPUExecutionProvider") {
      result.cpu += nodes.size();
      for (const auto& node : nodes) {
        result.cpu_nodes.push_back(
            {node.GetName(), node.GetDomain(), node.GetOperatorType()});
      }
    }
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

/* Benchmark-only IEEE 754 binary16 conversion for io16 diagnostic graphs.
   The default CPU entry point and the GPU FP16 io32 opt-in keep FP32 graph
   I/O and never call these helpers. */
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
                   int device_index, bool benchmark,
                   bool gpu_fp16_opt_in = false)
      : env_(ORT_LOGGING_LEVEL_WARNING, "lestang-ocr-winml"),
        det_session_(nullptr),
        rec_session_(nullptr),
        det_output_(nullptr),
        rec_output_(nullptr),
        rec_classes_(rec_classes),
        requested_provider_(provider ? provider : ""),
        device_index_(device_index),
        benchmark_(benchmark),
        gpu_fp16_opt_in_(gpu_fp16_opt_in) {
    if (!det_model || det_model_size <= 0 || !rec_model ||
        rec_model_size <= 0) {
      throw std::invalid_argument("the ONNX model bytes are missing");
    }
    if (!provider) throw std::invalid_argument("the provider is missing");
    requested_provider_ = provider;
    if (benchmark && gpu_fp16_opt_in) {
      throw std::invalid_argument(
          "benchmark and GPU FP16 opt-in are exclusive");
    }
    if (!benchmark && !gpu_fp16_opt_in && requested_provider_ != "cpu") {
      throw std::invalid_argument("only the cpu provider is implemented");
    }
    if (benchmark && requested_provider_ != "cpu" &&
        requested_provider_ != "gpu") {
      throw std::invalid_argument("benchmark provider must be cpu or gpu");
    }
    if (gpu_fp16_opt_in && requested_provider_ != "gpu") {
      throw std::invalid_argument("GPU FP16 opt-in requires the gpu provider");
    }
    if (rec_classes < 0) {
      throw std::invalid_argument("rec_classes cannot be negative");
    }
    if ((benchmark || gpu_fp16_opt_in) && requested_provider_ == "gpu" &&
        device_index < 0) {
      throw std::invalid_argument("GPU mode requires a device index");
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
      const auto explicit_target = gpu_fp16_opt_in_
          ? ReadOptInDxgiTarget(device_index)
          : ReadExplicitDxgiTarget();
      int adapter = -1;
      std::string expected_luid;
      bool dxgi_explicit = false;
      if (explicit_target.present) {
        /* When the EP catalog is visible, its requested GPU entry must
           agree with the explicit DXGI target. A hidden catalog remains
           handled by DXGI itself; no index is guessed in that case. */
        if (gpu_fp16_opt_in_ &&
            static_cast<size_t>(device_index) < devices.size()) {
          const auto& device = devices[static_cast<size_t>(device_index)];
          if (device.Device().Type() != OrtHardwareDeviceType_GPU) {
            throw std::runtime_error(
                "GPU FP16 device index does not name a GPU");
          }
          const auto metadata = device.Device().Metadata();
          const char* adapter_text = metadata.GetValue("DxgiAdapterNumber");
          const char* luid_text = metadata.GetValue("LUID");
          if (!adapter_text || !luid_text) {
            throw std::runtime_error(
                "GPU FP16 device has incomplete DXGI metadata");
          }
          if (ParseDxgiAdapter(adapter_text) != explicit_target.adapter ||
              NormalizeLuid(luid_text) != explicit_target.luid) {
            throw std::runtime_error(
                "GPU FP16 device index does not match the explicit DXGI "
                "target");
          }
        }
        /* Explicit DXGI selection is authoritative. It never reuses the
           EP catalog index and verifies the selected queue LUID below. */
        const auto selected = SelectDxgiAdapter(explicit_target.adapter);
        if (selected.luid != explicit_target.luid) {
          throw std::runtime_error(
              "DXGI adapter LUID does not match the explicit target");
        }
        adapter = selected.index;
        expected_luid = selected.luid;
        dxgi_explicit = true;
      } else if (!gpu_fp16_opt_in_ &&
                 static_cast<size_t>(device_index) < devices.size() &&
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
        expected_luid = NormalizeLuid(expected_luid_text);
      } else if (gpu_fp16_opt_in_) {
        throw std::runtime_error(
            "GPU FP16 opt-in requires an explicit DXGI target");
      } else {
        throw std::runtime_error(
            "requested GPU EP device index is unavailable or is not a GPU; "
            "set OCR_BENCH_DXGI_ADAPTER and OCR_BENCH_GPU_LUID for explicit "
            "DXGI selection");
      }
      options.AddConfigEntry("session.record_ep_graph_assignment_info", "1");
      AppendVerifiedDml(options, adapter, expected_luid, &actual_luid_,
                         &d3d_node_count_);
      dxgi_adapter_ = adapter;
      dxgi_explicit_ = dxgi_explicit;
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

    if (benchmark || gpu_fp16_opt_in_) {
      det_assignments_ = ReadAssignments(det_session_);
      rec_assignments_ = ReadAssignments(rec_session_);
      if (requested_provider_ == "gpu" &&
          (det_assignments_.dml == 0 || rec_assignments_.dml == 0)) {
        throw std::runtime_error(gpu_fp16_opt_in_
            ? "GPU FP16 opt-in has no DML assignment in one OCR graph"
            : "GPU benchmark has no DML assignment in one OCR graph");
      }
      if (benchmark && requested_provider_ == "cpu" &&
          (det_assignments_.dml != 0 || rec_assignments_.dml != 0)) {
        throw std::runtime_error("CPU benchmark unexpectedly uses DML");
      }
    }
  }

  std::string ProviderInfoJson() const {
    std::string json;
    json.reserve(2048);
    json.append("{\"requested_provider\":");
    AppendJsonString(&json, requested_provider_);
    json.append(",\"actual_provider\":");
    AppendJsonString(&json, actual_provider_);
    json.append(",\"gpu_fp16_opt_in\":")
        .append(std::to_string(gpu_fp16_opt_in_ ? 1 : 0));
    json.append(",\"device_index\":")
        .append(std::to_string(device_index_))
        .append(",\"dxgi_adapter\":")
        .append(std::to_string(dxgi_adapter_))
        .append(",\"gpu_device_source\":");
    AppendJsonString(&json,
                     requested_provider_ == "gpu"
                         ? (dxgi_explicit_ ? "dxgi_explicit" : "ep_device")
                         : "not_applicable");
    json.append(",\"legacy_dml\":")
        .append(std::to_string(legacy_dml_ ? 1 : 0))
        .append(",\"adapter_luid\":");
    AppendJsonString(&json, actual_luid_);
    json.append(",\"det_dml_nodes\":")
        .append(std::to_string(det_assignments_.dml))
        .append(",\"rec_dml_nodes\":")
        .append(std::to_string(rec_assignments_.dml))
        .append(",\"det_cpu_nodes\":")
        .append(std::to_string(det_assignments_.cpu))
        .append(",\"rec_cpu_nodes\":")
        .append(std::to_string(rec_assignments_.cpu))
        .append(",\"det_total_nodes\":")
        .append(std::to_string(det_assignments_.total))
        .append(",\"rec_total_nodes\":")
        .append(std::to_string(rec_assignments_.total))
        .append(",\"gpu_fallback\":");
    AppendJsonString(&json,
                     requested_provider_ == "gpu"
                         ? (det_assignments_.cpu + rec_assignments_.cpu > 0
                                ? "partial_cpu"
                                : "none")
                         : "not_applicable");
    if (benchmark_ || gpu_fp16_opt_in_) {
      json.append(",\"assignment_recorded\":1");
      const auto append_string_field = [&json](const char* name,
                                               const std::string& value) {
        json.append(",\"").append(name).append("\":");
        AppendJsonString(&json, value);
      };
      if (gpu_fp16_opt_in_) {
        append_string_field("model_precision", "fp16_weights_fp32_io");
      }
      append_string_field("det_input_type", ElementTypeName(det_input_type_));
      append_string_field("det_output_type",
                          ElementTypeName(det_output_type_));
      append_string_field("rec_input_type", ElementTypeName(rec_input_type_));
      append_string_field("rec_output_type",
                          ElementTypeName(rec_output_type_));
      const auto append_cpu_nodes = [&json](
                                        const char* name,
                                        const std::vector<EpAssignedNodeInfo>&
                                            nodes) {
        json.append(",\"").append(name).append("\":[");
        for (size_t i = 0; i < nodes.size(); ++i) {
          if (i != 0) json.push_back(',');
          json.append("{\"name\":");
          AppendJsonString(&json, nodes[i].name);
          json.append(",\"domain\":");
          AppendJsonString(&json, nodes[i].domain);
          json.append(",\"operatorType\":");
          AppendJsonString(&json, nodes[i].operator_type);
          json.push_back('}');
        }
        json.push_back(']');
      };
      append_cpu_nodes("det_cpu_node_details", det_assignments_.cpu_nodes);
      append_cpu_nodes("rec_cpu_node_details", rec_assignments_.cpu_nodes);
    }
    json.push_back('}');
    return json;
  }

  std::string VramInfoJson() const {
    if ((!benchmark_ && !gpu_fp16_opt_in_) || actual_luid_.empty()) {
      std::string json =
          "{\"status\":\"unavailable\",\"scope\":\"process_adapter_node\","
          "\"attribution\":\"process\",\"nodeIndex\":-1,"
          "\"nodeIndexStatus\":\"unavailable\",\"error\":";
      AppendJsonString(&json,
                       "VRAM diagnostics require a verified GPU session");
      json.push_back('}');
      return json;
    }
    return DxgiVideoMemoryJson(
        ReadDxgiVideoMemorySnapshot(actual_luid_, d3d_node_count_));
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
  int d3d_node_count_ = 0;
  int device_index_ = -1;
  int dxgi_adapter_ = -1;
  bool dxgi_explicit_ = false;
  bool benchmark_ = false;
  bool gpu_fp16_opt_in_ = false;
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

PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create_gpu_fp16(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int device_index, int rec_classes) {
  g_last_error.clear();
  try {
    return new PdfoWinmlSession(det_model, det_model_size, rec_model,
                                rec_model_size, provider, rec_classes,
                                device_index, false, true);
  } catch (const Ort::Exception& e) {
    SetError(std::string("onnxruntime GPU FP16 opt-in: ") + e.what());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML GPU FP16 opt-in session creation failure");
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

PDFO_WINML_EXPORT int pdfo_winml_vram_info(
    PdfoWinmlSession* session, char* out, int cap) {
  g_last_error.clear();
  if (!session || cap < 0 || (cap > 0 && !out)) {
    SetError("invalid VRAM info argument");
    return -2;
  }
  try {
    const std::string json = session->VramInfoJson();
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
    SetError("unknown Windows ML VRAM info failure");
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
