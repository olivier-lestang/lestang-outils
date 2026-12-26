// Lot 613: a small Windows ML probe. It enumerates EP devices once and,
// when a model is supplied, creates a session and reports the EP devices
// selected for its inputs. GPU mode never claims acceleration without an
// active GPU device on the session inputs. It does not change the app.
#include <winml/onnxruntime_cxx_api.h>

#include <cstring>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

const char* Nullable(const char* value) { return value ? value : "null"; }

std::wstring EpNameW(const Ort::ConstEpDevice& device) {
  const char* name = device.EpName();
  return name ? std::wstring(name, name + std::strlen(name))
              : std::wstring();
}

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

}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  try {
    std::wstring provider = L"cpu";
    std::wstring ep;
    std::wstring model;
    for (int i = 1; i < argc; ++i) {
      const std::wstring arg(argv[i]);
      if (arg == L"--provider" && i + 1 < argc) {
        provider = argv[++i];
      } else if (arg == L"--ep" && i + 1 < argc) {
        ep = argv[++i];
      } else if (arg == L"--model" && i + 1 < argc) {
        model = argv[++i];
      } else {
        std::cerr << "usage: pdf_ocr_winml_probe --provider cpu|gpu "
                     "[--ep <name>] [--model <path.onnx>]\n";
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
    for (size_t i = 0; i < devices.size(); ++i) {
      PrintDevice(devices[i], i, "available");
    }

    std::vector<Ort::ConstEpDevice> selected_devices;
    std::wstring selected_ep = ep;
    if (provider == L"cpu") {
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

    if (model.empty()) {
      std::cout << "session=not_requested\n";
      return 0;
    }

    Ort::SessionOptions options;
    options.SetIntraOpNumThreads(1);
    Ort::KeyValuePairs ep_options;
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
          EpNameW(input_devices[i]) == selected_ep) {
        gpu_active = true;
      }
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
