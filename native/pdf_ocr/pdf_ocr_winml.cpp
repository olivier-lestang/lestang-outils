#include "pdf_ocr_winml.h"

#include <winml/onnxruntime_cxx_api.h>

#include <array>
#include <cstdint>
#include <initializer_list>
#include <limits>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace {

thread_local std::string g_last_error;

void SetError(const std::string& message) { g_last_error = message; }

size_t CheckedProduct(std::initializer_list<size_t> values) {
  const size_t limit = std::numeric_limits<size_t>::max();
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
  if (value > static_cast<size_t>(std::numeric_limits<int>::max())) {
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

void CheckFloat(const Ort::Value& value) {
  const auto info = value.GetTensorTypeAndShapeInfo();
  if (info.GetElementType() != ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT) {
    throw std::runtime_error("the graph output is not a float tensor");
  }
}

}  // namespace

struct PdfoWinmlSession {
  PdfoWinmlSession(const unsigned char* det_model, int det_model_size,
                   const unsigned char* rec_model, int rec_model_size,
                   const char* provider, int rec_classes)
      : env_(ORT_LOGGING_LEVEL_WARNING, "lestang-ocr-winml"),
        det_session_(nullptr),
        rec_session_(nullptr),
        det_output_(nullptr),
        rec_output_(nullptr),
        rec_classes_(rec_classes) {
    if (!det_model || det_model_size <= 0 || !rec_model ||
        rec_model_size <= 0) {
      throw std::invalid_argument("the ONNX model bytes are missing");
    }
    if (!provider || std::string(provider) != "cpu") {
      throw std::invalid_argument("only the cpu provider is implemented");
    }
    if (rec_classes < 0) {
      throw std::invalid_argument("rec_classes cannot be negative");
    }

    Ort::SessionOptions options;
    options.SetIntraOpNumThreads(1);
    const auto devices = env_.GetEpDevices();
    const auto cpu_devices = SelectCpu(devices);
    if (cpu_devices.empty()) {
      throw std::runtime_error("CPUExecutionProvider is unavailable");
    }
    Ort::KeyValuePairs ep_options;
    options.AppendExecutionProvider_V2(env_, cpu_devices, ep_options);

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
  }

  Ort::Value RunOne(Ort::Session& session, const std::string& input_name,
                    const std::string& output_name, const float* chw,
                    int w, int h) {
    if (!chw || w <= 0 || h <= 0) {
      throw std::invalid_argument("the inference input is invalid");
    }
    const size_t input_count = CheckedProduct(
        {3, static_cast<size_t>(w), static_cast<size_t>(h)});
    const std::array<int64_t, 4> input_shape = {
        1, 3, static_cast<int64_t>(h), static_cast<int64_t>(w)};
    auto memory_info =
        Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
    auto input = Ort::Value::CreateTensor<float>(
        memory_info, const_cast<float*>(chw), input_count,
        input_shape.data(), input_shape.size());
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
    det_output_ = RunOne(det_session_, det_input_name_, det_output_name_,
                         chw, w, h);
    CheckFloat(det_output_);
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
    const float* data = det_output_.GetTensorMutableData<float>();
    if (!data) throw std::runtime_error("the detection map is null");
    *out = data;
    *out_length = CheckedInt(expected);
    *out_w = w;
    *out_h = h;
  }

  void Recognize(const float* chw, int w, int h, const float** out,
                 int* out_length, int* steps, int* classes) {
    rec_output_ = Ort::Value(nullptr);
    rec_output_ = RunOne(rec_session_, rec_input_name_, rec_output_name_,
                         chw, w, h);
    CheckFloat(rec_output_);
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
    const float* data = rec_output_.GetTensorMutableData<float>();
    if (!data) throw std::runtime_error("the recognition logits are null");
    *out = data;
    *out_length = CheckedInt(expected);
    *steps = CheckedInt(static_cast<size_t>(step_count));
    *classes = CheckedInt(static_cast<size_t>(class_count));
  }

  void ReleaseOutputs() {
    det_output_ = Ort::Value(nullptr);
    rec_output_ = Ort::Value(nullptr);
  }

  Ort::Env env_;
  Ort::Session det_session_;
  Ort::Session rec_session_;
  Ort::Value det_output_;
  Ort::Value rec_output_;
  std::string det_input_name_;
  std::string rec_input_name_;
  std::string det_output_name_;
  std::string rec_output_name_;
  size_t det_head_ = 0;
  size_t rec_head_ = 0;
  int rec_classes_ = 0;
};

PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int rec_classes) {
  g_last_error.clear();
  try {
    return new PdfoWinmlSession(det_model, det_model_size, rec_model,
                                rec_model_size, provider, rec_classes);
  } catch (const Ort::Exception& e) {
    SetError(std::string("onnxruntime: ") + e.what());
  } catch (const std::exception& e) {
    SetError(e.what());
  } catch (...) {
    SetError("unknown Windows ML session creation failure");
  }
  return nullptr;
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
