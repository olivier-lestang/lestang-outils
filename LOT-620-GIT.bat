@echo off
rem Lot 620: validate first, then commit and push one review branch.
setlocal
set "LOT_SCRIPT=%~dp0commit_lot_620.ps1"
if exist "%LOT_SCRIPT%" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%LOT_SCRIPT%"
  exit /b %ERRORLEVEL%
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\Downloads\ONNX\commit_lot_620.ps1"
exit /b %ERRORLEVEL%
