// Lot 613: diagnostic only. This probe checks whether the Windows ML
// ONNX Runtime build exposes the legacy DirectML provider API. It does
// not create a session, select a device, or change the application.
#include <winml/onnxruntime_cxx_api.h>

#include <iostream>
#include <string>

namespace {

const char* Nullable(const char* value) { return value ? value : "null"; }

}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  if (argc != 2 || std::wstring(argv[1]) != L"--dml-api-check") {
    std::wcerr << L"usage: pdf_ocr_winml_dml_api_probe --dml-api-check\n";
    return 64;
  }
  try {
    Ort::Env env(ORT_LOGGING_LEVEL_WARNING, "lestang-winml-dml-api-probe");
    std::cout << "winml_probe=ok\n";
    std::cout << "ort_version=" << Ort::GetVersionString() << '\n';
    const void* provider_api = nullptr;
    OrtStatus* status = Ort::GetApi().GetExecutionProviderApi(
        "DML", ORT_API_VERSION, &provider_api);
    if (status) {
      const char* message = Ort::GetApi().GetErrorMessage(status);
      std::cout << "dml_api_check=error message=" << Nullable(message) << '\n';
      Ort::GetApi().ReleaseStatus(status);
      return 4;
    }
    if (!provider_api) {
      std::cout << "dml_api_check=error provider_api_null\n";
      return 4;
    }
    std::cout << "dml_api_check=ok\n";
    return 0;
  } catch (const Ort::Exception& e) {
    std::cerr << "winml_probe=error ort=" << e.what() << '\n';
    return 2;
  } catch (const std::exception& e) {
    std::cerr << "winml_probe=error std=" << e.what() << '\n';
    return 2;
  }
}
