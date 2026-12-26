// Lot 613: a small Windows ML probe. It enumerates EP devices once and,
// when a model is supplied, creates a CPU session and reports the EP devices
// selected for its inputs. It does not run OCR and does not change the app.
#include <winml/onnxruntime_cxx_api.h>

#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

const char* Nullable(const char* value) { return value ? value : "null"; }

void PrintDevice(const Ort::ConstEpDevice& device, size_t index,
                 const char* role) {
  const auto hardware = device.Device();
  std::cout << "device role=" << role << " index=" << index
            << " ep=" << Nullable(device.EpName())
            << " ep_vendor=" << Nullable(device.EpVendor())
            << " hardware_type=" << static_cast<int>(hardware.Type())
            << " vendor=" << Nullable(hardware.Vendor())
            << " vendor_id=0x" << std::hex << hardware.VendorId()
            << " device_id=0x" << hardware.DeviceId() << std::dec << '\n';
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

}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  try {
    std::wstring provider = L"cpu";
    std::wstring model;
    for (int i = 1; i < argc; ++i) {
      const std::wstring arg(argv[i]);
      if (arg == L"--provider" && i + 1 < argc) {
        provider = argv[++i];
      } else if (arg == L"--model" && i + 1 < argc) {
        model = argv[++i];
      } else {
        std::cerr << "usage: pdf_ocr_winml_probe --provider cpu "
                     "[--model <path.onnx>]\n";
        return 64;
      }
    }
    if (provider != L"cpu") {
      std::cerr << "winml_probe=error unsupported_provider\n";
      return 64;
    }

    Ort::Env env(ORT_LOGGING_LEVEL_WARNING, "lestang-winml-probe");
    const auto devices = env.GetEpDevices();
    std::cout << "winml_probe=ok\n";
    std::cout << "ort_version=" << Ort::GetVersionString() << '\n';
    std::cout << "ep_device_count=" << devices.size() << '\n';
    for (size_t i = 0; i < devices.size(); ++i) {
      PrintDevice(devices[i], i, "available");
    }

    if (model.empty()) {
      std::cout << "session=not_requested\n";
      return 0;
    }

    Ort::SessionOptions options;
    options.SetIntraOpNumThreads(1);
    const auto cpu_devices = SelectCpu(devices);
    if (cpu_devices.empty()) {
      throw std::runtime_error("cpu_execution_provider_unavailable");
    }
    Ort::KeyValuePairs ep_options;
    options.AppendExecutionProvider_V2(env, cpu_devices, ep_options);

    Ort::Session session(env, model.c_str(), options);
    const auto input_devices = session.GetEpDeviceForInputs();
    std::cout << "session=created\n";
    std::cout << "session_input_ep_count=" << input_devices.size() << '\n';
    for (size_t i = 0; i < input_devices.size(); ++i) {
      PrintDevice(input_devices[i], i, "session_input");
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
