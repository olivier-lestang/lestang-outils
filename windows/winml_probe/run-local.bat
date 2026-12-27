@echo off
setlocal
rem Lot 613: run the Windows ML probes from the repository root.
rem Optional: pass --ep <name> to select a GPU execution provider.
set "WINML_VERSION=2.6.93"
set "WINML_ROOT=%USERPROFILE%\Downloads\winml-%WINML_VERSION%"
set "WINML_ARCHIVE=%USERPROFILE%\Downloads\Microsoft.Windows.AI.MachineLearning.%WINML_VERSION%.zip"

if not exist "%WINML_ARCHIVE%" (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; Invoke-WebRequest -Uri 'https://www.nuget.org/api/v2/package/Microsoft.Windows.AI.MachineLearning/%WINML_VERSION%' -OutFile '%WINML_ARCHIVE%'"
  if errorlevel 1 exit /b 1
)

rem Windows 10 1803+ provides tar.exe with ZIP support.
if not exist "%WINML_ROOT%\build\cmake" (
  if not exist "%WINML_ROOT%" mkdir "%WINML_ROOT%"
  tar.exe -xf "%WINML_ARCHIVE%" -C "%WINML_ROOT%"
  if errorlevel 1 exit /b 1
)

cmake -S windows/winml_probe -B build/winml-probe -DCMAKE_PREFIX_PATH="%WINML_ROOT%\build/cmake"
if errorlevel 1 exit /b 1
cmake --build build/winml-probe --config Release
if errorlevel 1 exit /b 1

set "WINML_PROBE=build/winml-probe/Release/pdf_ocr_winml_probe.exe"
set "WINML_BACKEND=build/winml-probe/Release/pdf_ocr_winml_backend_probe.exe"

"%WINML_PROBE%" --provider cpu --model "assets/ocr/ppocrv6_small_det.onnx"
if errorlevel 1 exit /b 1
"%WINML_BACKEND%" --det-model "assets/ocr/ppocrv6_small_det.onnx" --rec-model "assets/ocr/ppocrv6_small_rec.onnx"
if errorlevel 1 exit /b 1

"%WINML_PROBE%" --provider gpu --model "assets/ocr/ppocrv6_small_det.onnx" %*
set "WINML_GPU_RC=%ERRORLEVEL%"
if not "%WINML_GPU_RC%"=="0" echo GPU not validated (code %WINML_GPU_RC%); no GPU speedup is claimed.
exit /b %WINML_GPU_RC%
