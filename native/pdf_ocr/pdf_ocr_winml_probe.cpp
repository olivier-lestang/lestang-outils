// Lot 613: a small Windows ML probe. It enumerates EP devices once and,
// when a model is supplied, creates a session and reports the EP devices
// selected for its inputs. Every available device is printed, including
// multiple CPUs, GPUs and NPUs returned by the runtime. Device metadata and
// EP options are printed to diagnose adapter selection. When several GPUs
// share an EP name, GetEpDeviceForInputs cannot identify the physical adapter;
// GPU mode then reports an unverified outcome instead of claiming acceleration
// or fallback. --dml-session-check also creates a session on the verified
// legacy DirectML queue; it does not validate AppendExecutionProvider_V2.
// --dml-inference-check also runs one synthetic inference on that queue and
// reports output shapes and EP graph assignments without benchmarking.
// --dml-compare-check runs the same synthetic input on CPU and DML and
// reports numerical differences without assuming a parity tolerance.
// --ab-compare-check runs two models on CPU with the same deterministic
// synthetic input and requires exact output equality.
// --dml-capability-check creates a DirectML device on the verified legacy
// queue and reports IDMLDevice::CheckFeatureSupport answers: tensor data
// type support (float32/float16/uint8/int8/int32) and the supported DirectML
// feature level. Diagnostic only; it does not create an ONNX session.
// It does not change the app.
#include <winml/onnxruntime_cxx_api.h>
#include <winml/dml_provider_factory.h>

#include <wrl/client.h>

#if __has_include(<directml.h>)
#include <directml.h>
#define LESTANG_PROBE_HAS_DIRECTML_H 1
#endif

#include <cstring>
#include <cstdint>
#include <array>
#include <cmath>
#include <limits>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

const char* Nullable(const char* value) { return value ? value : "null"; }

const char* HardwareKind(OrtHardwareDeviceType type) {
  switch (type) {
    case OrtHardwareDeviceType_CPU: return "cpu";
    case OrtHardwareDeviceType_GPU: return "gpu";
    case OrtHardwareDeviceType_NPU: return "npu";
    default: return "unknown";
  }
}

bool SameHardware(const Ort::ConstEpDevice& left,
                  const Ort::ConstEpDevice& right) {
  const auto a = left.Device();
  const auto b = right.Device();
  return a.Type() == b.Type() && a.VendorId() == b.VendorId() &&
         a.DeviceId() == b.DeviceId();
}

std::wstring EpNameW(const Ort::ConstEpDevice& device) {
  const char* name = device.EpName();
  return name ? std::wstring(name, name + std::strlen(name))
              : std::wstring();
}

void PrintKeyValuePairs(const char* kind, const char* role, size_t index,
                        Ort::ConstKeyValuePairs pairs) {
  std::vector<const char*> keys;
  std::vector<const char*> values;
  pairs.GetKeyValuePairs(keys, values);
  for (size_t i = 0; i < keys.size(); ++i) {
    std::cout << kind << " role=" << role << " index=" << index
              << " key=" << Nullable(keys[i])
              << " value=" << Nullable(values[i]) << '\n';
  }
}

void PrintDevice(const Ort::ConstEpDevice& device, size_t index,
                 const char* role) {
  const auto hardware = device.Device();
  std::cout << "device role=" << role << " index=" << index
            << " ep=" << Nullable(device.EpName())
            << " ep_vendor=" << Nullable(device.EpVendor())
            << " hardware_type=" << static_cast<int>(hardware.Type())
            << " hardware_kind=" << HardwareKind(hardware.Type())
            << " vendor=" << Nullable(hardware.Vendor())
            << " vendor_id=0x" << std::hex << hardware.VendorId()
            << " device_id=0x" << hardware.DeviceId() << std::dec << '\n';
  PrintKeyValuePairs("device_metadata", role, index, hardware.Metadata());
  PrintKeyValuePairs("device_ep_option", role, index, device.EpOptions());
}

std::string LuidKey(const LUID& luid) {
  const uint64_t key = (static_cast<uint64_t>(luid.HighPart) << 32) |
                       static_cast<uint64_t>(luid.LowPart);
  return std::to_string(key);
}

void ThrowOrtError(OrtStatus* status, const char* operation) {
  if (!status) return;
  const char* message = Ort::GetApi().GetErrorMessage(status);
  const std::string copy = message ? message : "unknown error";
  Ort::GetApi().ReleaseStatus(status);
  throw std::runtime_error(std::string(operation) + ": " + copy);
}


bool ParsePositiveDimension(const std::wstring& text, int* value) {
  try {
    size_t consumed = 0;
    const int parsed = std::stoi(text, &consumed);
    if (consumed != text.size() || parsed <= 0) return false;
    *value = parsed;
    return true;
  } catch (const std::exception&) {
    return false;
  }
}

bool ParseNonnegativeFloat(const std::wstring& text, float* value) {
  try {
    size_t consumed = 0;
    const float parsed = std::stof(text, &consumed);
    if (consumed != text.size() || !std::isfinite(parsed) || parsed < 0) {
      return false;
    }
    *value = parsed;
    return true;
  } catch (const std::exception&) {
    return false;
  }
}

size_t CheckedInputElementCount(int width, int height) {
  if (width <= 0 || height <= 0) {
    throw std::invalid_argument("input dimensions must be positive");
  }
  const size_t w = static_cast<size_t>(width);
  const size_t h = static_cast<size_t>(height);
  const size_t max = (std::numeric_limits<size_t>::max)();
  if (w > max / 3 || h > max / (3 * w)) {
    throw std::overflow_error("input tensor is too large");
  }
  return 3 * w * h;
}


void PrintShape(const std::vector<int64_t>& shape) {
  for (size_t i = 0; i < shape.size(); ++i) {
    if (i != 0) std::cout << 'x';
    std::cout << shape[i];
  }
}

void CompareWithCpu(Ort::Session& cpu_session, const Ort::Value& input,
                    const std::vector<Ort::Value>& dml_outputs,
                    const std::vector<std::string>& output_names,
                    float abs_tol, float rel_tol, bool* comparison_ok) {
  const auto cpu_input_names = cpu_session.GetInputNames();
  const auto cpu_output_names = cpu_session.GetOutputNames();
  if (cpu_input_names.size() != 1 || cpu_output_names != output_names) {
    throw std::runtime_error("CPU and DML model interfaces differ");
  }
  if (dml_outputs.size() != output_names.size()) {
    throw std::runtime_error("DML output count differs from model metadata");
  }

  const char* cpu_input_name_ptrs[] = {cpu_input_names[0].c_str()};
  std::vector<const char*> cpu_output_name_ptrs;
  cpu_output_name_ptrs.reserve(cpu_output_names.size());
  for (const auto& name : cpu_output_names) {
    cpu_output_name_ptrs.push_back(name.c_str());
  }
  Ort::RunOptions run_options(nullptr);
  auto cpu_outputs = cpu_session.Run(
      run_options, cpu_input_name_ptrs, &input, 1,
      cpu_output_name_ptrs.data(), cpu_output_name_ptrs.size());
  if (cpu_outputs.size() != dml_outputs.size()) {
    throw std::runtime_error("CPU and DML output counts differ");
  }

  const bool has_tolerance = abs_tol >= 0 || rel_tol >= 0;
  if (has_tolerance && (abs_tol < 0 || rel_tol < 0)) {
    throw std::invalid_argument("both comparison tolerances are required");
  }
  bool all_within_tolerance = true;
  size_t different_elements = 0;
  size_t tolerance_mismatches = 0;
  float max_abs_diff = 0.0f;
  float max_rel_diff = 0.0f;

  for (size_t i = 0; i < cpu_outputs.size(); ++i) {
    if (!cpu_outputs[i].IsTensor() || !dml_outputs[i].IsTensor()) {
      throw std::runtime_error("comparison requires tensor outputs");
    }
    const auto cpu_info = cpu_outputs[i].GetTensorTypeAndShapeInfo();
    const auto dml_info = dml_outputs[i].GetTensorTypeAndShapeInfo();
    if (cpu_info.GetElementType() != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT ||
        dml_info.GetElementType() != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT ||
        cpu_info.GetShape() != dml_info.GetShape() ||
        cpu_info.GetElementCount() != dml_info.GetElementCount()) {
      throw std::runtime_error("CPU and DML output shapes or types differ");
    }
    std::cout << "compare_output_index=" << i << " cpu_shape=";
    PrintShape(cpu_info.GetShape());
    std::cout << " comparison_shape=";
    PrintShape(dml_info.GetShape());
    std::cout << '\n';
    const size_t count = dml_info.GetElementCount();
    const float* cpu_data = cpu_outputs[i].GetTensorData<float>();
    const float* dml_data = dml_outputs[i].GetTensorData<float>();
    if (!cpu_data || !dml_data) {
      throw std::runtime_error("comparison output data is null");
    }
    size_t output_different = 0;
    float output_max_abs = 0.0f;
    float output_max_rel = 0.0f;
    for (size_t j = 0; j < count; ++j) {
      const float cpu_value = cpu_data[j];
      const float dml_value = dml_data[j];
      if (cpu_value == dml_value) continue;
      ++different_elements;
      ++output_different;
      if (!std::isfinite(cpu_value) || !std::isfinite(dml_value)) {
        if (has_tolerance) {
          ++tolerance_mismatches;
          all_within_tolerance = false;
        }
        output_max_abs = std::numeric_limits<float>::infinity();
        output_max_rel = std::numeric_limits<float>::infinity();
        max_abs_diff = std::numeric_limits<float>::infinity();
        max_rel_diff = std::numeric_limits<float>::infinity();
        continue;
      }
      const float diff = std::fabs(cpu_value - dml_value);
      const float cpu_abs = std::fabs(cpu_value);
      const float dml_abs = std::fabs(dml_value);
      const float scale = cpu_abs > dml_abs ? cpu_abs : dml_abs;
      const float rel_diff = diff / (scale > 1.0f ? scale : 1.0f);
      if (diff > output_max_abs) output_max_abs = diff;
      if (rel_diff > output_max_rel) output_max_rel = rel_diff;
      if (diff > max_abs_diff) max_abs_diff = diff;
      if (rel_diff > max_rel_diff) max_rel_diff = rel_diff;
      if (has_tolerance) {
        const float allowed = abs_tol + rel_tol * scale;
        if (!(diff <= allowed)) {
          ++tolerance_mismatches;
          all_within_tolerance = false;
        }
      }
    }
    std::cout << "compare_output_index=" << i
              << " elements=" << count
              << " different_elements=" << output_different
              << " max_abs_diff=" << output_max_abs
              << " max_rel_diff=" << output_max_rel << '\n';
  }
  std::cout << "compare_exact=" << (different_elements == 0 ? 1 : 0) << '\n';
  std::cout << "compare_different_elements=" << different_elements << '\n';
  std::cout << "compare_max_abs_diff=" << max_abs_diff << '\n';
  std::cout << "compare_max_rel_diff=" << max_rel_diff << '\n';
  if (has_tolerance) {
    std::cout << "compare_tolerance_abs=" << abs_tol << '\n';
    std::cout << "compare_tolerance_rel=" << rel_tol << '\n';
    std::cout << "compare_tolerance_mismatches=" << tolerance_mismatches << '\n';
    std::cout << "compare_within_tolerance="
              << (all_within_tolerance ? 1 : 0) << '\n';
  } else {
    std::cout << "compare_within_tolerance=unknown\n";
  }
  std::cout << "compare=completed\n";
  if (comparison_ok) {
    *comparison_ok = !has_tolerance || all_within_tolerance;
  }
}

int RunCpuAbComparison(Ort::Env& env,
                       const std::vector<Ort::ConstEpDevice>& cpu_devices,
                       const std::wstring& original_model,
                       const std::wstring& rewritten_model,
                       int input_width, int input_height) {
  if (cpu_devices.empty()) {
    throw std::runtime_error("A/B comparison requires a CPU execution provider");
  }

  Ort::SessionOptions original_options;
  original_options.SetIntraOpNumThreads(1);
  Ort::KeyValuePairs original_ep_options;
  original_options.AppendExecutionProvider_V2(env, cpu_devices,
                                              original_ep_options);
  Ort::Session original_session(env, original_model.c_str(),
                                original_options);

  Ort::SessionOptions rewritten_options;
  rewritten_options.SetIntraOpNumThreads(1);
  Ort::KeyValuePairs rewritten_ep_options;
  rewritten_options.AppendExecutionProvider_V2(env, cpu_devices,
                                               rewritten_ep_options);
  Ort::Session rewritten_session(env, rewritten_model.c_str(),
                                 rewritten_options);

  const std::array<int64_t, 4> input_shape = {
      1, 3, static_cast<int64_t>(input_height),
      static_cast<int64_t>(input_width)};
  const auto validate_model = [&input_shape](Ort::Session& session) {
    if (session.GetInputCount() != 1) {
      throw std::runtime_error("A/B comparison requires one model input");
    }
    const auto input_info =
        session.GetInputTypeInfo(0).GetTensorTypeAndShapeInfo();
    if (input_info.GetElementType() != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT ||
        !input_info.HasShape()) {
      throw std::runtime_error("A/B comparison requires shaped float inputs");
    }
    const auto model_shape = input_info.GetShape();
    if (model_shape.size() != input_shape.size()) {
      throw std::runtime_error("A/B comparison requires rank-4 inputs");
    }
    for (size_t i = 0; i < input_shape.size(); ++i) {
      if (model_shape[i] > 0 && model_shape[i] != input_shape[i]) {
        throw std::runtime_error(
            "A/B model input shape does not match requested dimensions");
      }
    }
  };
  validate_model(original_session);
  validate_model(rewritten_session);

  const auto original_output_names = original_session.GetOutputNames();
  const auto rewritten_output_names = rewritten_session.GetOutputNames();
  if (original_output_names.empty() ||
      original_output_names != rewritten_output_names) {
    throw std::runtime_error("A/B model output interfaces differ");
  }
  const auto rewritten_input_names = rewritten_session.GetInputNames();
  if (rewritten_input_names.size() != 1) {
    throw std::runtime_error("A/B comparison requires one rewritten model input");
  }

  const size_t input_count = CheckedInputElementCount(input_width, input_height);
  if (input_count > (std::numeric_limits<size_t>::max)() / sizeof(float)) {
    throw std::overflow_error("A/B input tensor is too large");
  }
  std::vector<float> input_data(input_count);
  for (size_t i = 0; i < input_count; ++i) {
    input_data[i] =
        static_cast<float>(static_cast<int>(i % 257) - 128) / 128.0f;
  }
  auto memory_info =
      Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
  auto input = Ort::Value::CreateTensor(
      memory_info, input_data.data(), input_data.size() * sizeof(float),
      input_shape.data(), input_shape.size(),
      ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT);

  const char* rewritten_input_name_ptrs[] = {
      rewritten_input_names[0].c_str()};
  std::vector<const char*> rewritten_output_name_ptrs;
  rewritten_output_name_ptrs.reserve(rewritten_output_names.size());
  for (const auto& name : rewritten_output_names) {
    rewritten_output_name_ptrs.push_back(name.c_str());
  }
  Ort::RunOptions run_options(nullptr);
  auto rewritten_outputs = rewritten_session.Run(
      run_options, rewritten_input_name_ptrs, &input, 1,
      rewritten_output_name_ptrs.data(), rewritten_output_name_ptrs.size());
  if (rewritten_outputs.size() != rewritten_output_names.size()) {
    throw std::runtime_error("A/B rewritten inference returned unexpected outputs");
  }

  bool comparison_ok = false;
  CompareWithCpu(original_session, input, rewritten_outputs,
                 rewritten_output_names, 0.0f, 0.0f, &comparison_ok);
  std::cout << "ab_compare_exact=" << (comparison_ok ? 1 : 0) << '\n';
  std::cout << "ab_compare=completed\n";
  return comparison_ok ? 0 : 8;
}

size_t RunDmlInference(Ort::Session& session, int width, int height,
                       Ort::Session* cpu_session = nullptr, float abs_tol = -1.0f,
                       float rel_tol = -1.0f, bool* comparison_ok = nullptr) {
  if (session.GetInputCount() != 1) {
    throw std::runtime_error("inference probe requires one model input");
  }
  const auto input_info =
      session.GetInputTypeInfo(0).GetTensorTypeAndShapeInfo();
  const auto input_type = input_info.GetElementType();
  if ((input_type != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT &&
       input_type != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16 &&
       input_type != ONNX_TENSOR_ELEMENT_DATA_TYPE_INT8 &&
       input_type != ONNX_TENSOR_ELEMENT_DATA_TYPE_UINT8) ||
      !input_info.HasShape()) {
    throw std::runtime_error(
        "inference probe requires a shaped float, float16, int8 or uint8 input");
  }
  const auto model_shape = input_info.GetShape();
  if (model_shape.size() != 4) {
    throw std::runtime_error("inference probe requires a rank-4 input");
  }
  std::array<int64_t, 4> input_shape = {
      1, 3, static_cast<int64_t>(height), static_cast<int64_t>(width)};
  for (size_t i = 0; i < input_shape.size(); ++i) {
    if (model_shape[i] > 0 && model_shape[i] != input_shape[i]) {
      throw std::runtime_error(
          "model input shape does not match requested dimensions");
    }
  }

  size_t dml_nodes = 0;
  size_t total_nodes = 0;
  const auto assignments = session.GetEpGraphAssignmentInfo();
  for (const auto& subgraph : assignments) {
    const auto nodes = subgraph.GetNodes();
    const size_t count = nodes.size();
    total_nodes += count;
    if (subgraph.GetEpName() == "DmlExecutionProvider") dml_nodes += count;
    std::cout << "ep_assignment ep=" << subgraph.GetEpName()
              << " nodes=" << count << '\n';
    for (const auto& node : nodes) {
      std::cout << "ep_node ep=" << subgraph.GetEpName()
                << " name=" << node.GetName()
                << " domain=" << node.GetDomain()
                << " op=" << node.GetOperatorType() << '\n';
    }
  }
  std::cout << "dml_assigned_nodes=" << dml_nodes << '\n';
  std::cout << "ep_assigned_nodes_total=" << total_nodes << '\n';
  std::cout << "gpu_provider="
            << (dml_nodes > 0 ? "dml_assigned" : "unverified") << '\n';

  const size_t input_count = CheckedInputElementCount(width, height);
  size_t input_element_size = 0;
  switch (input_type) {
    case ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT:
      input_element_size = sizeof(float);
      break;
    case ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16:
      input_element_size = sizeof(Ort::Float16_t);
      break;
    case ONNX_TENSOR_ELEMENT_DATA_TYPE_INT8:
    case ONNX_TENSOR_ELEMENT_DATA_TYPE_UINT8:
      input_element_size = sizeof(uint8_t);
      break;
    default:
      throw std::runtime_error("unsupported inference input type");
  }
  if (input_count > (std::numeric_limits<size_t>::max)() / input_element_size) {
    throw std::overflow_error("input tensor byte count overflow");
  }
  std::vector<uint8_t> input_data(input_count * input_element_size, 0);
  auto memory_info =
      Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
  auto input = Ort::Value::CreateTensor(
      memory_info, input_data.data(), input_data.size(), input_shape.data(),
      input_shape.size(), input_type);
  std::cout << "dml_inference_input_type=" << static_cast<int>(input_type)
            << '\n';

  const auto input_names = session.GetInputNames();
  const auto output_names = session.GetOutputNames();
  if (input_names.size() != 1 || output_names.empty()) {
    throw std::runtime_error("inference probe requires input and output names");
  }
  const char* input_name_ptrs[] = {input_names[0].c_str()};
  std::vector<const char*> output_name_ptrs;
  output_name_ptrs.reserve(output_names.size());
  for (const auto& name : output_names) {
    output_name_ptrs.push_back(name.c_str());
  }
  Ort::RunOptions run_options(nullptr);
  auto outputs = session.Run(run_options, input_name_ptrs, &input, 1,
                             output_name_ptrs.data(), output_name_ptrs.size());
  if (outputs.size() != output_names.size()) {
    throw std::runtime_error("inference probe returned unexpected outputs");
  }
  for (size_t i = 0; i < outputs.size(); ++i) {
    std::cout << "dml_inference_output_index=" << i;
    if (!outputs[i].IsTensor()) {
      std::cout << " type=non_tensor\n";
      continue;
    }
    const auto output_info = outputs[i].GetTensorTypeAndShapeInfo();
    const auto output_shape = output_info.GetShape();
    std::cout << " element_type=" << static_cast<int>(output_info.GetElementType());
    std::cout << " elements=" << output_info.GetElementCount() << " shape=";
    for (size_t j = 0; j < output_shape.size(); ++j) {
      if (j != 0) std::cout << 'x';
      std::cout << output_shape[j];
    }
    std::cout << '\n';
  }
  if (cpu_session) {
    if (input_type != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT) {
      throw std::runtime_error(
          "CPU/DML numerical comparison requires a float input");
    }
    CompareWithCpu(*cpu_session, input, outputs, output_names, abs_tol, rel_tol,
                   comparison_ok);
  }
  std::cout << "dml_inference=ok\n";
  return dml_nodes;
}

std::vector<Ort::ConstEpDevice> SelectCpu(
    const std::vector<Ort::ConstEpDevice>& devices);

bool CheckDmlAdapter(const Ort::ConstEpDevice& selected,
                     Ort::Env* session_env = nullptr,
                     const std::wstring* model = nullptr,
                     bool run_inference = false, int input_width = 0,
                     int input_height = 0, bool* inference_confirmed = nullptr,
                     bool compare_cpu = false, float abs_tol = -1.0f,
                     float rel_tol = -1.0f, bool* comparison_ok = nullptr) {
  const auto metadata = selected.Device().Metadata();
  const char* adapter_text = metadata.GetValue("DxgiAdapterNumber");
  const char* expected_luid = metadata.GetValue("LUID");
  if (!adapter_text || !expected_luid) {
    std::cout << "dml_adapter_check=error missing_dxgi_metadata\n";
    return false;
  }

  int adapter = 0;
  try {
    size_t consumed = 0;
    adapter = std::stoi(adapter_text, &consumed);
    if (consumed != std::strlen(adapter_text)) throw std::invalid_argument("adapter");
  } catch (const std::exception&) {
    std::cout << "dml_adapter_check=error invalid_dxgi_adapter\n";
    return false;
  }

  const void* provider_api = nullptr;
  ThrowOrtError(Ort::GetApi().GetExecutionProviderApi(
      "DML", ORT_API_VERSION, &provider_api), "GetExecutionProviderApi");
  const auto* dml_api = static_cast<const OrtDmlApi*>(provider_api);
  if (!dml_api) {
    std::cout << "dml_adapter_check=error dml_api_unavailable\n";
    return false;
  }

  Ort::SessionOptions options;
  if (run_inference) {
    // EP graph assignment recording must be enabled before session creation.
    options.AddConfigEntry("session.record_ep_graph_assignment_info", "1");
  }
  ThrowOrtError(dml_api->SessionOptionsAppendExecutionProvider_DML(options, adapter),
                "SessionOptionsAppendExecutionProvider_DML");
  // ORT 1.30.1 returns a borrowed queue pointer without AddRef. The
  // SessionOptions owner keeps it alive; releasing it through ComPtr would
  // drop the factory's reference and can crash during DML teardown.
  ID3D12CommandQueue* queue = nullptr;
  ThrowOrtError(dml_api->GetDMLCommandQueue(options, &queue),
                "GetDMLCommandQueue");
  if (!queue) {
    std::cout << "dml_adapter_check=error missing_command_queue\n";
    return false;
  }
  Microsoft::WRL::ComPtr<ID3D12Device> d3d_device;
  const HRESULT hr = queue->GetDevice(IID_PPV_ARGS(&d3d_device));
  if (FAILED(hr)) {
    std::cout << "dml_adapter_check=error get_d3d12_device_failed\n";
    return false;
  }

  const std::string actual_luid = LuidKey(d3d_device->GetAdapterLuid());
  std::cout << "selected_dxgi_adapter=" << adapter << '\n';
  std::cout << "selected_luid=" << expected_luid << '\n';
  std::cout << "dml_actual_luid=" << actual_luid << '\n';
  const bool matches = actual_luid == expected_luid;
  std::cout << "dml_adapter_match=" << (matches ? 1 : 0) << '\n';
  if (matches && session_env && model) {
    Ort::Session session(*session_env, model->c_str(), options);
    std::cout << "dml_session=created\n";
    std::cout << "dml_session_input_count=" << session.GetInputCount() << '\n';
    if (run_inference) {
      if (compare_cpu) {
        Ort::SessionOptions cpu_options;
        cpu_options.SetIntraOpNumThreads(1);
        const auto cpu_devices = SelectCpu(session_env->GetEpDevices());
        if (cpu_devices.empty()) {
          throw std::runtime_error("CPUExecutionProvider is unavailable");
        }
        Ort::KeyValuePairs cpu_ep_options;
        cpu_options.AppendExecutionProvider_V2(*session_env, cpu_devices,
                                              cpu_ep_options);
        Ort::Session cpu_session(*session_env, model->c_str(), cpu_options);
        const size_t dml_nodes = RunDmlInference(
            session, input_width, input_height, &cpu_session, abs_tol, rel_tol,
            comparison_ok);
        if (inference_confirmed) *inference_confirmed = dml_nodes > 0;
      } else {
        const size_t dml_nodes =
            RunDmlInference(session, input_width, input_height);
        if (inference_confirmed) *inference_confirmed = dml_nodes > 0;
      }
    }
  }
  std::cout << "dml_adapter_check=" << (matches ? "ok" : "mismatch") << '\n';
  return matches;
}

#if LESTANG_PROBE_HAS_DIRECTML_H
// --dml-capability-check: query the DirectML device created over the same
// verified D3D12 device as the other DML checks, then report per-tensor-data-
// type support and the highest supported DirectML feature level. The answers
// are per machine and per adapter: they document whether a GPU can host
// FP16 or INT8 tensors at the DirectML level, independently of the ONNX
// Runtime EP kernels actually available.
bool CheckDmlCapabilities(const Ort::ConstEpDevice& selected) {
  const auto metadata = selected.Device().Metadata();
  const char* adapter_text = metadata.GetValue("DxgiAdapterNumber");
  const char* expected_luid = metadata.GetValue("LUID");
  if (!adapter_text || !expected_luid) {
    std::cout << "dml_capability_check=error missing_dxgi_metadata\n";
    return false;
  }

  int adapter = 0;
  try {
    size_t consumed = 0;
    adapter = std::stoi(adapter_text, &consumed);
    if (consumed != std::strlen(adapter_text)) {
      throw std::invalid_argument("adapter");
    }
  } catch (const std::exception&) {
    std::cout << "dml_capability_check=error invalid_dxgi_adapter\n";
    return false;
  }

  const void* provider_api = nullptr;
  ThrowOrtError(Ort::GetApi().GetExecutionProviderApi(
                    "DML", ORT_API_VERSION, &provider_api),
                "GetExecutionProviderApi");
  const auto* dml_api = static_cast<const OrtDmlApi*>(provider_api);
  if (!dml_api) {
    std::cout << "dml_capability_check=error dml_api_unavailable\n";
    return false;
  }

  Ort::SessionOptions options;
  ThrowOrtError(
      dml_api->SessionOptionsAppendExecutionProvider_DML(options, adapter),
      "SessionOptionsAppendExecutionProvider_DML");
  ID3D12CommandQueue* queue = nullptr;
  ThrowOrtError(dml_api->GetDMLCommandQueue(options, &queue),
                "GetDMLCommandQueue");
  if (!queue) {
    std::cout << "dml_capability_check=error missing_command_queue\n";
    return false;
  }
  Microsoft::WRL::ComPtr<ID3D12Device> d3d_device;
  if (FAILED(queue->GetDevice(IID_PPV_ARGS(&d3d_device)))) {
    std::cout << "dml_capability_check=error get_d3d12_device_failed\n";
    return false;
  }

  // DMLCreateDevice is resolved from the DirectML.dll copied next to the
  // probe by the build (same binary the DML sessions use). The four
  // parameter form matches the current DirectML API.
  using FnDmlCreateDevice = HRESULT(WINAPI*)(
      ID3D12Device*, DML_CREATE_DEVICE_FLAGS, REFIID, void**);
  HMODULE dml_module = ::LoadLibraryW(L"DirectML.dll");
  if (!dml_module) {
    std::cout << "dml_capability_check=error directml_dll_load_failed\n";
    return false;
  }
  auto dml_create_device = reinterpret_cast<FnDmlCreateDevice>(
      ::GetProcAddress(dml_module, "DMLCreateDevice"));
  if (!dml_create_device) {
    std::cout << "dml_capability_check=error dml_create_device_missing\n";
    return false;
  }
  Microsoft::WRL::ComPtr<IDMLDevice> dml_device;
  const HRESULT create_hr = dml_create_device(
      d3d_device.Get(), DML_CREATE_DEVICE_FLAG_NONE,
      IID_PPV_ARGS(&dml_device));
  if (FAILED(create_hr)) {
    std::cout << "dml_capability_check=error dml_create_device_failed hr=0x"
              << std::hex << create_hr << std::dec << '\n';
    return false;
  }

  std::cout << "selected_dxgi_adapter=" << adapter << '\n';
  std::cout << "selected_luid=" << expected_luid << '\n';
  std::cout << "dml_actual_luid="
            << LuidKey(d3d_device->GetAdapterLuid()) << '\n';

  struct DataTypeProbe {
    const char* label;
    DML_TENSOR_DATA_TYPE type;
  };
  const DataTypeProbe probes[] = {
      {"float32", DML_TENSOR_DATA_TYPE_FLOAT32},
      {"float16", DML_TENSOR_DATA_TYPE_FLOAT16},
      {"uint8", DML_TENSOR_DATA_TYPE_UINT8},
      {"int8", DML_TENSOR_DATA_TYPE_INT8},
      {"int32", DML_TENSOR_DATA_TYPE_INT32},
  };
  bool all_queries_ok = true;
  for (const auto& probe : probes) {
    DML_FEATURE_QUERY_TENSOR_DATA_TYPE_SUPPORT query{};
    query.DataType = probe.type;
    DML_FEATURE_DATA_TENSOR_DATA_TYPE_SUPPORT support{};
    const HRESULT query_hr = dml_device->CheckFeatureSupport(
        DML_FEATURE_TENSOR_DATA_TYPE_SUPPORT, sizeof(query), &query,
        sizeof(support), &support);
    if (FAILED(query_hr)) {
      all_queries_ok = false;
      std::cout << "dml_tensor_" << probe.label << "_supported=error hr=0x"
                << std::hex << query_hr << std::dec << '\n';
    } else {
      std::cout << "dml_tensor_" << probe.label
                << "_supported=" << (support.IsSupported ? 1 : 0) << '\n';
    }
  }

  // Request the raw numeric range of DML_FEATURE_LEVEL values (1_0..6_0 in
  // current headers) and report the highest supported one. Older headers
  // may not name the newest levels, so numeric values are used and the raw
  // number is always printed alongside the mapped name.
  const DML_FEATURE_LEVEL requested_levels[] = {
      static_cast<DML_FEATURE_LEVEL>(0), static_cast<DML_FEATURE_LEVEL>(1),
      static_cast<DML_FEATURE_LEVEL>(2), static_cast<DML_FEATURE_LEVEL>(3),
      static_cast<DML_FEATURE_LEVEL>(4), static_cast<DML_FEATURE_LEVEL>(5),
      static_cast<DML_FEATURE_LEVEL>(6), static_cast<DML_FEATURE_LEVEL>(7),
      static_cast<DML_FEATURE_LEVEL>(8)};
  static const char* const kLevelNames[] = {
      "1_0", "2_0", "2_1", "3_0", "3_1", "4_0", "4_1", "5_0", "6_0"};
  DML_FEATURE_QUERY_FEATURE_LEVELS level_query{};
  level_query.RequestedFeatureLevelCount = 9;
  level_query.RequestedFeatureLevels = requested_levels;
  DML_FEATURE_DATA_FEATURE_LEVELS level_data{};
  const HRESULT level_hr = dml_device->CheckFeatureSupport(
      DML_FEATURE_FEATURE_LEVELS, sizeof(level_query), &level_query,
      sizeof(level_data), &level_data);
  if (FAILED(level_hr)) {
    all_queries_ok = false;
    std::cout << "dml_feature_level=error hr=0x" << std::hex << level_hr
              << std::dec << '\n';
  } else {
    const int raw =
        static_cast<int>(level_data.MaxSupportedFeatureLevel);
    const char* name =
        (raw >= 0 && raw < 9) ? kLevelNames[raw] : "unknown";
    std::cout << "dml_feature_level=" << name << " raw=" << raw << '\n';
  }

  std::cout << "dml_capability_check=" << (all_queries_ok ? "ok" : "partial")
            << '\n';
  return true;
}
#else
bool CheckDmlCapabilities(const Ort::ConstEpDevice&) {
  std::cout << "dml_capability_check=error directml_header_unavailable\n";
  return false;
}
#endif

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

std::vector<std::wstring> GpuEpNames(
    const std::vector<Ort::ConstEpDevice>& devices) {
  std::vector<std::wstring> names;
  for (const auto& device : devices) {
    if (device.Device().Type() != OrtHardwareDeviceType_GPU) continue;
    const auto name = EpNameW(device);
    bool seen = false;
    for (const auto& known : names) {
      if (known == name) seen = true;
    }
    if (!seen) names.push_back(name);
  }
  return names;
}

bool Contains(const std::vector<std::wstring>& values,
              const std::wstring& wanted) {
  for (const auto& value : values) {
    if (value == wanted) return true;
  }
  return false;
}

std::vector<Ort::ConstEpDevice> SelectGpu(
    const std::vector<Ort::ConstEpDevice>& devices,
    const std::wstring& ep) {
  std::vector<Ort::ConstEpDevice> selected;
  for (const auto& device : devices) {
    if (device.Device().Type() == OrtHardwareDeviceType_GPU &&
        EpNameW(device) == ep) {
      // One device per session keeps the benchmark device explicit.
      selected.push_back(device);
      break;
    }
  }
  return selected;
}

size_t CountGpuDevicesForEp(
    const std::vector<Ort::ConstEpDevice>& devices,
    const std::wstring& ep) {
  size_t count = 0;
  for (const auto& device : devices) {
    if (device.Device().Type() == OrtHardwareDeviceType_GPU &&
        EpNameW(device) == ep) {
      ++count;
    }
  }
  return count;
}

}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  try {
    std::wstring provider = L"cpu";
    std::wstring ep;
    std::wstring model;
    std::wstring ab_model;
    std::wstring device_arg;
    bool device_requested = false;
    bool list_devices = false;
    bool dml_adapter_check = false;
    bool dml_session_check = false;
    bool dml_inference_check = false;
    bool dml_compare_check = false;
    bool dml_capability_check = false;
    bool ab_compare_check = false;
    std::wstring input_width_arg;
    std::wstring input_height_arg;
    std::wstring abs_tol_arg;
    std::wstring rel_tol_arg;
    for (int i = 1; i < argc; ++i) {
      const std::wstring arg(argv[i]);
      if (arg == L"--provider" && i + 1 < argc) {
        provider = argv[++i];
      } else if (arg == L"--ep" && i + 1 < argc) {
        ep = argv[++i];
      } else if (arg == L"--model" && i + 1 < argc) {
        model = argv[++i];
      } else if (arg == L"--ab-model" && i + 1 < argc) {
        ab_model = argv[++i];
      } else if (arg == L"--device" && i + 1 < argc) {
        device_requested = true;
        device_arg = argv[++i];
      } else if (arg == L"--list-devices") {
        list_devices = true;
      } else if (arg == L"--dml-adapter-check") {
        dml_adapter_check = true;
      } else if (arg == L"--dml-session-check") {
        dml_session_check = true;
      } else if (arg == L"--dml-inference-check") {
        dml_inference_check = true;
      } else if (arg == L"--dml-compare-check") {
        dml_compare_check = true;
      } else if (arg == L"--dml-capability-check") {
        dml_capability_check = true;
      } else if (arg == L"--ab-compare-check") {
        ab_compare_check = true;
      } else if (arg == L"--abs-tol" && i + 1 < argc) {
        abs_tol_arg = argv[++i];
      } else if (arg == L"--rel-tol" && i + 1 < argc) {
        rel_tol_arg = argv[++i];
      } else if (arg == L"--input-width" && i + 1 < argc) {
        input_width_arg = argv[++i];
      } else if (arg == L"--input-height" && i + 1 < argc) {
        input_height_arg = argv[++i];
      } else {
        std::cerr << "usage: pdf_ocr_winml_probe --provider cpu|gpu "
                     "[--ep <name>] [--device <index>] [--model <path.onnx>] "
                     "[--list-devices] [--dml-adapter-check] [--dml-session-check] "
                     "[--dml-capability-check] "
                     "[--dml-inference-check --input-width <n> --input-height <n>] "
                     "[--dml-compare-check --input-width <n> --input-height <n> "
                     "[--abs-tol <x> --rel-tol <x>]] "
                     "[--ab-compare-check --ab-model <path.onnx> "
                     "--input-width <n> --input-height <n>]\n";
        return 64;
      }
    }
    if (provider != L"cpu" && provider != L"gpu") {
      std::cerr << "winml_probe=error unsupported_provider\n";
      return 64;
    }

    Ort::Env env(ORT_LOGGING_LEVEL_WARNING, "lestang-winml-probe");
    const auto devices = env.GetEpDevices();
    std::cout << "winml_probe=ok\n";
    std::cout << "ort_version=" << Ort::GetVersionString() << '\n';
    std::cout << "ep_device_count=" << devices.size() << '\n';
    size_t cpu_count = 0;
    size_t gpu_count = 0;
    size_t npu_count = 0;
    size_t unknown_count = 0;
    for (size_t i = 0; i < devices.size(); ++i) {
      PrintDevice(devices[i], i, "available");
      switch (devices[i].Device().Type()) {
        case OrtHardwareDeviceType_CPU: ++cpu_count; break;
        case OrtHardwareDeviceType_GPU: ++gpu_count; break;
        case OrtHardwareDeviceType_NPU: ++npu_count; break;
        default: ++unknown_count; break;
      }
    }
    std::cout << "cpu_ep_device_count=" << cpu_count << "\n";
    std::cout << "gpu_ep_device_count=" << gpu_count << "\n";
    std::cout << "npu_ep_device_count=" << npu_count << "\n";
    std::cout << "unknown_ep_device_count=" << unknown_count << "\n";
    if (list_devices) {
      std::cout << "device_list=ok\n";
      return 0;
    }

    size_t device_index = 0;
    if (device_requested) {
      try {
        size_t consumed = 0;
        const unsigned long parsed = std::stoul(device_arg, &consumed);
        if (consumed != device_arg.size() || parsed >= devices.size()) {
          std::cerr << "winml_probe=error invalid_device_index\n";
          return 64;
        }
        device_index = static_cast<size_t>(parsed);
      } catch (const std::exception&) {
        std::cerr << "winml_probe=error invalid_device_index\n";
        return 64;
      }
    }

    std::vector<Ort::ConstEpDevice> selected_devices;
    std::wstring selected_ep = ep;
    if (device_requested) {
      const auto& selected = devices[device_index];
      const auto type = selected.Device().Type();
      const auto selected_name = EpNameW(selected);
      if ((provider == L"cpu" &&
           (type != OrtHardwareDeviceType_CPU ||
            selected_name != L"CPUExecutionProvider" ||
            (!ep.empty() && selected_name != ep))) ||
          (provider == L"gpu" && type != OrtHardwareDeviceType_GPU) ||
          (provider == L"gpu" && !ep.empty() && selected_name != ep)) {
        std::cerr << "winml_probe=error device_selection_mismatch\n";
        return 64;
      }
      selected_ep = selected_name;
      selected_devices.push_back(selected);
    } else if (provider == L"cpu") {
      selected_devices = SelectCpu(devices);
    } else {
      const auto gpu_ep_names = GpuEpNames(devices);
      if (gpu_ep_names.empty()) {
        std::cout << "gpu_unavailable=1\n";
        return 3;
      }
      if (!ep.empty()) {
        if (!Contains(gpu_ep_names, ep)) {
          std::cout << "gpu_ep_unavailable=1\n";
          return 3;
        }
      } else {
        if (gpu_ep_names.size() != 1) {
          std::cerr << "gpu_ep_required=1 count=" << gpu_ep_names.size()
                    << '\n';
          return 5;
        }
        selected_ep = gpu_ep_names[0];
      }
      selected_devices = SelectGpu(devices, selected_ep);
    }
    if (selected_devices.empty()) {
      std::cerr << "winml_probe=error selected_device_unavailable\n";
      return 3;
    }

    const int dml_check_count =
        (dml_adapter_check ? 1 : 0) + (dml_session_check ? 1 : 0) +
        (dml_inference_check ? 1 : 0) + (dml_compare_check ? 1 : 0) +
        (dml_capability_check ? 1 : 0);
    const int check_count = dml_check_count + (ab_compare_check ? 1 : 0);
    if (check_count > 1) {
      std::cerr << "winml_probe=error checks_are_exclusive\n";
      return 64;
    }
    if (!ab_model.empty() && !ab_compare_check) {
      std::cerr << "winml_probe=error ab_model_requires_ab_compare_check\n";
      return 64;
    }
    if (!(dml_inference_check || dml_compare_check || ab_compare_check) &&
        (!input_width_arg.empty() || !input_height_arg.empty())) {
      std::cerr << "winml_probe=error dimensions_require_inference_or_compare_check\n";
      return 64;
    }
    if (!dml_compare_check && !ab_compare_check &&
        (!abs_tol_arg.empty() || !rel_tol_arg.empty())) {
      std::cerr << "winml_probe=error tolerances_require_compare_check\n";
      return 64;
    }
    if (ab_compare_check) {
      int input_width = 0;
      int input_height = 0;
      if (provider != L"cpu" || !device_requested || model.empty() ||
          ab_model.empty() || model == ab_model ||
          !ParsePositiveDimension(input_width_arg, &input_width) ||
          !ParsePositiveDimension(input_height_arg, &input_height)) {
        std::cerr << "winml_probe=error ab_compare_requires_cpu_device_two_models_and_dimensions\n";
        return 64;
      }
      if (!abs_tol_arg.empty() || !rel_tol_arg.empty()) {
        std::cerr << "winml_probe=error ab_compare_requires_exact_equality\n";
        return 64;
      }
      return RunCpuAbComparison(
          env, selected_devices, model, ab_model, input_width, input_height);
    }
    if (dml_compare_check) {
      int input_width = 0;
      int input_height = 0;
      float abs_tol = -1.0f;
      float rel_tol = -1.0f;
      if (provider != L"gpu" || !device_requested || model.empty() ||
          !ParsePositiveDimension(input_width_arg, &input_width) ||
          !ParsePositiveDimension(input_height_arg, &input_height)) {
        std::cerr << "winml_probe=error dml_compare_requires_gpu_device_model_and_dimensions\n";
        return 64;
      }
      if (abs_tol_arg.empty() != rel_tol_arg.empty()) {
        std::cerr << "winml_probe=error compare_tolerances_require_both_values\n";
        return 64;
      }
      if (!abs_tol_arg.empty() &&
          (!ParseNonnegativeFloat(abs_tol_arg, &abs_tol) ||
           !ParseNonnegativeFloat(rel_tol_arg, &rel_tol))) {
        std::cerr << "winml_probe=error invalid_compare_tolerance\n";
        return 64;
      }
      bool inference_confirmed = false;
      bool comparison_ok = false;
      const bool adapter_ok = CheckDmlAdapter(
          selected_devices.front(), &env, &model, true, input_width,
          input_height, &inference_confirmed, true, abs_tol, rel_tol,
          &comparison_ok);
      if (!adapter_ok) return 4;
      if (!inference_confirmed) return 7;
      return comparison_ok ? 0 : 8;
    }
    if (dml_inference_check) {
      int input_width = 0;
      int input_height = 0;
      if (provider != L"gpu" || !device_requested || model.empty() ||
          !ParsePositiveDimension(input_width_arg, &input_width) ||
          !ParsePositiveDimension(input_height_arg, &input_height)) {
        std::cerr << "winml_probe=error dml_inference_requires_gpu_device_model_and_dimensions\n";
        return 64;
      }
      bool inference_confirmed = false;
      const bool adapter_ok = CheckDmlAdapter(
          selected_devices.front(), &env, &model, true, input_width,
          input_height, &inference_confirmed);
      if (!adapter_ok) return 4;
      return inference_confirmed ? 0 : 7;
    }
    if (dml_session_check) {
      if (provider != L"gpu" || !device_requested || model.empty()) {
        std::cerr << "winml_probe=error dml_session_requires_gpu_device_and_model\n";
        return 64;
      }
      return CheckDmlAdapter(selected_devices.front(), &env, &model) ? 0 : 4;
    }
    if (dml_adapter_check) {
      if (provider != L"gpu") {
        std::cerr << "winml_probe=error dml_check_requires_gpu\n";
        return 64;
      }
      return CheckDmlAdapter(selected_devices.front()) ? 0 : 4;
    }
    if (dml_capability_check) {
      if (provider != L"gpu") {
        std::cerr << "winml_probe=error dml_check_requires_gpu\n";
        return 64;
      }
      return CheckDmlCapabilities(selected_devices.front()) ? 0 : 4;
    }

    size_t selected_index = device_requested ? device_index : devices.size();
    if (provider == L"gpu" && !device_requested) {
      for (size_t i = 0; i < devices.size(); ++i) {
        if (devices[i].Device().Type() == OrtHardwareDeviceType_GPU &&
            EpNameW(devices[i]) == selected_ep) {
          selected_index = i;
          break;
        }
      }
    }
    if (selected_index < devices.size()) {
      std::cout << "selected_device_index=" << selected_index << "\n";
    }
    if (provider == L"gpu" && !device_requested) {
      std::cout << "gpu_device_auto=1\n";
    }

    if (model.empty()) {
      std::cout << "session=not_requested\n";
      return 0;
    }

    Ort::SessionOptions options;
    options.SetIntraOpNumThreads(1);
    Ort::KeyValuePairs ep_options;
    if (provider == L"gpu") {
      const auto& selected = selected_devices.front();
      const char* adapter = selected.Device().Metadata().GetValue("DxgiAdapterNumber");
      if (!adapter || !*adapter) {
        adapter = selected.EpOptions().GetValue("device_id");
      }
      if (adapter && *adapter) {
        ep_options.Add("device_id", adapter);
        std::cout << "selected_dxgi_adapter=" << adapter << '\n';
      } else {
        std::cout << "selected_dxgi_adapter=missing\n";
      }
    }
    options.AppendExecutionProvider_V2(env, selected_devices, ep_options);

    Ort::Session session(env, model.c_str(), options);
    const auto input_devices = session.GetEpDeviceForInputs();
    std::cout << "session=created\n";
    std::cout << "session_input_ep_count=" << input_devices.size() << '\n';
    bool gpu_active = false;
    for (size_t i = 0; i < input_devices.size(); ++i) {
      PrintDevice(input_devices[i], i, "session_input");
      if (provider == L"gpu" &&
          input_devices[i].Device().Type() == OrtHardwareDeviceType_GPU &&
          EpNameW(input_devices[i]) == selected_ep &&
          SameHardware(input_devices[i], selected_devices.front())) {
        gpu_active = true;
      }
    }
    if (provider == L"gpu" &&
        CountGpuDevicesForEp(devices, selected_ep) > 1) {
      // GetEpDeviceForInputs returns the first available device with this EP
      // name, so it cannot prove which physical adapter this session uses.
      std::cout << "gpu_device_unverified=1\n";
      std::cout << "gpu_device_verification=unavailable_shared_ep\n";
      std::cout << "gpu_fallback=unknown\n";
      return 6;
    }
    if (provider == L"gpu" && !gpu_active) {
      std::cout << "gpu_fallback=1\n";
      return 4;
    }
    std::cout << "session_status=ok\n";
    return 0;
  } catch (const Ort::Exception& e) {
    std::cerr << "winml_probe=error ort=" << e.what() << '\n';
    return 2;
  } catch (const std::exception& e) {
    std::cerr << "winml_probe=error std=" << e.what() << '\n';
    return 2;
  }
}
