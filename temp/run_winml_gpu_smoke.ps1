#Requires -Version 5.1

[CmdletBinding()]
param(
  [string]$ProjectRoot = (Get-Location).Path,
  [switch]$NoLaunch
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Resolve-ProjectFile {
  param([Parameter(Mandatory = $true)][string]$RelativePath)

  $path = Join-Path $ProjectRoot $RelativePath
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "Missing file: $path"
  }
  return (Resolve-Path -LiteralPath $path).Path
}

$probeExe = Resolve-ProjectFile 'build\winml-probe\Release\pdf_ocr_winml_probe.exe'
$appExe = Resolve-ProjectFile 'build\windows\x64\runner\Debug\LestangPdfEditor.exe'
$tempDir = [System.IO.Path]::GetTempPath()
$probeOut = Join-Path $tempDir 'winml-probe.stdout.txt'
$probeErr = Join-Path $tempDir 'winml-probe.stderr.txt'

# Keep native stdout, stderr, and the exit code separate.
$probe = Start-Process -FilePath $probeExe `
  -ArgumentList '--provider gpu --dml-adapter-check --device 1' `
  -Wait -PassThru `
  -RedirectStandardOutput $probeOut `
  -RedirectStandardError $probeErr

if ($probe.ExitCode -ne 0) {
  throw "GPU probe failed with exit code $($probe.ExitCode). See $probeOut and $probeErr"
}

$probeText = ''
foreach ($logPath in @($probeOut, $probeErr)) {
  if (Test-Path -LiteralPath $logPath -PathType Leaf) {
    $probeText += Get-Content -Raw -LiteralPath $logPath
  }
}
$luidMatches = [regex]::Matches($probeText, 'selected_luid=(\d+)')
if ($luidMatches.Count -eq 0) {
  throw "GPU probe did not report selected_luid. See $probeOut and $probeErr"
}
$luid = $luidMatches[$luidMatches.Count - 1].Groups[1].Value
if (-not [regex]::IsMatch($luid, '^(0|[1-9][0-9]*)$')) {
  throw "GPU probe returned a non-canonical LUID"
}

# Explicit opt-in only: no automatic CPU fallback is introduced by this script.
$env:OCR_WINML = '1'
$env:OCR_WINML_GPU_FP16 = '1'
$env:OCR_WINML_GPU_DEVICE_INDEX = '1'
$env:OCR_WINML_DXGI_ADAPTER = '0'
$env:OCR_WINML_GPU_LUID = $luid

Write-Host "GPU FP16 opt-in configured: device=1, dxgi_adapter=0, luid=$luid"
if (-not $NoLaunch) {
  Start-Process -FilePath $appExe -WorkingDirectory $ProjectRoot
  Write-Host "Started LestangPdfEditor.exe"
}
