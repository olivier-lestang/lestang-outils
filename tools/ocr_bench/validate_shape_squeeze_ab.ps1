# Run from the repository root on the Windows machine that owns the probe:
#
#   .\tools\ocr_bench\validate_shape_squeeze_ab.ps1
#   .\tools\ocr_bench\validate_shape_squeeze_ab.ps1 -Widths 320,640
#
# Synthetic FP32 A/B comparison only. The probe runs the original and the
# Squeeze FP32 recognition graphs on the same deterministic CPU input and
# requires exact equality. It writes no model outputs and no recognized text.
# This is not Paddle parity, OCR accuracy validation, or production activation.

param(
  [string]$Probe = "build/winml-probe/Release/pdf_ocr_winml_probe.exe",
  [string]$OriginalModel = "assets/ocr/ppocrv6_small_rec.onnx",
  [string]$SqueezeModel = "tools/ocr_bench/reports/shape-squeeze-probe/ppocrv6_small_rec_squeeze.onnx",
  [string]$OutDir = "tools/ocr_bench/reports/shape-squeeze-probe/ab-compare",
  [int]$CpuDevice = 0,
  [int]$InputHeight = 48,
  [int[]]$Widths = @(320, 640),
  [string]$OriginalModelSha256 = "5435fd747c9e0efe15a96d0b378d5bd157e9492ed8fd80edf08f30d02fa24634",
  [string]$SqueezeModelSha256 = "08385afb4d98b9ee69eab47f403c1d10983b4439476dadca1aad7b5e0689e7c2"
)

$ErrorActionPreference = "Stop"
if ($null -ne (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue)) {
  $PSNativeCommandUseErrorActionPreference = $false
}
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo (pubspec.yaml not found)"
}
if ($InputHeight -le 0 -or $CpuDevice -lt 0 -or $Widths.Count -eq 0) {
  throw "InputHeight must be positive, CpuDevice must be nonnegative, and Widths must not be empty"
}
foreach ($width in $Widths) {
  if ($width -le 0) { throw "input widths must be positive" }
}

$root = (Get-Location).Path
function Resolve-RepoPath {
  param([string]$Path)
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return (Join-Path $root $Path)
}
$probePath = Resolve-RepoPath $Probe
$originalPath = Resolve-RepoPath $OriginalModel
$squeezePath = Resolve-RepoPath $SqueezeModel
$outDirPath = Resolve-RepoPath $OutDir
foreach ($path in @($probePath, $originalPath, $squeezePath)) {
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "required file not found: $path"
  }
}
$originalHash = (Get-FileHash -LiteralPath $originalPath -Algorithm SHA256).Hash.ToLowerInvariant()
$squeezeHash = (Get-FileHash -LiteralPath $squeezePath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($originalHash -ne $OriginalModelSha256.ToLowerInvariant()) {
  throw "SHA-256 mismatch for the original FP32 model"
}
if ($squeezeHash -ne $SqueezeModelSha256.ToLowerInvariant()) {
  throw "SHA-256 mismatch for the Squeeze FP32 model"
}
New-Item -ItemType Directory -Force -Path $outDirPath | Out-Null

function Get-LogValue {
  param([string[]]$Lines, [string]$Key)
  $prefix = $Key + "="
  foreach ($line in $Lines) {
    if ($line.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
      return $line.Substring($prefix.Length)
    }
  }
  return $null
}

$cases = @()
$allOk = $true
foreach ($width in $Widths) {
  $stdoutName = "ab_w${width}.stdout.txt"
  $stderrName = "ab_w${width}.stderr.txt"
  $stdoutPath = Join-Path $outDirPath $stdoutName
  $stderrPath = Join-Path $outDirPath $stderrName
  $arguments = [string[]]@(
    "--provider", "cpu",
    "--device", [string]$CpuDevice,
    "--ab-compare-check",
    "--model", $originalPath,
    "--ab-model", $squeezePath,
    "--input-width", [string]$width,
    "--input-height", [string]$InputHeight
  )
  $exitCode = -1
  $launchError = $null
  try {
    & $probePath @arguments > $stdoutPath 2> $stderrPath
    $exitCode = [int]$LASTEXITCODE
  } catch {
    $launchError = $_.Exception.Message
  }
  $lines = @()
  if (Test-Path -LiteralPath $stdoutPath) {
    $lines = @(Get-Content -LiteralPath $stdoutPath)
  }
  $exact = Get-LogValue -Lines $lines -Key "ab_compare_exact"
  $different = Get-LogValue -Lines $lines -Key "compare_different_elements"
  $maxAbs = Get-LogValue -Lines $lines -Key "compare_max_abs_diff"
  $maxRel = Get-LogValue -Lines $lines -Key "compare_max_rel_diff"
  $completed = Get-LogValue -Lines $lines -Key "compare"
  $caseOk = ($exitCode -eq 0 -and $exact -eq "1" -and
             $different -eq "0" -and $completed -eq "completed")
  if (-not $caseOk) { $allOk = $false }
  $status = if ($caseOk) { "ok" } else { "failed" }
  $case = [ordered]@{
    width = [int]$width
    height = [int]$InputHeight
    cpu_device = [int]$CpuDevice
    exit_code = [int]$exitCode
    status = $status
    ab_compare_exact = $exact
    compare_different_elements = $different
    compare_max_abs_diff = $maxAbs
    compare_max_rel_diff = $maxRel
    compare = $completed
    stdout = $stdoutName
    stderr = $stderrName
    launch_error = $launchError
  }
  $cases += $case
  Write-Host ("width {0}: exit={1}, exact={2}, different={3}, status={4}" -f `
    $width, $exitCode, $exact, $different, $status)
}

$summary = [ordered]@{
  generated_utc = [DateTime]::UtcNow.ToString("o")
  mode = "synthetic_fp32_ab_exact_comparison"
  production_modified = $false
  paddle_parity = "not_run"
  ocr_accuracy_validated = $false
  probe = $probePath
  cpu_device = [int]$CpuDevice
  input_height = [int]$InputHeight
  widths = @($Widths)
  original_model = $originalPath
  squeeze_model = $squeezePath
  original_sha256 = $originalHash
  squeeze_sha256 = $squeezeHash
  all_cases_ok = [bool]$allOk
  cases = @($cases)
}
$jsonPath = Join-Path $outDirPath "summary.json"
$markdownPath = Join-Path $outDirPath "summary.md"
Set-Content -LiteralPath $jsonPath -Value (ConvertTo-Json -InputObject $summary -Depth 8) -Encoding UTF8
$md = @()
$md += "# Synthetic FP32 Squeeze A/B comparison"
$md += ""
$md += "Diagnostic only. No model outputs or recognized text are written."
$md += "This does not establish Paddle parity or OCR accuracy."
$md += ""
$md += "| Width | Exit | Exact | Different elements | Max abs diff | Max rel diff | Status |"
$md += "| ---: | ---: | --- | ---: | ---: | ---: | --- |"
foreach ($case in $cases) {
  $md += "| {0} | {1} | {2} | {3} | {4} | {5} | {6} |" -f `
    $case.width, $case.exit_code, $case.ab_compare_exact, `
    $case.compare_different_elements, $case.compare_max_abs_diff, `
    $case.compare_max_rel_diff, $case.status
}
Set-Content -LiteralPath $markdownPath -Value $md -Encoding UTF8
Write-Host ""
Write-Host "==> JSON: $jsonPath"
Write-Host "==> Markdown: $markdownPath"
if (-not $allOk) { exit 1 }
exit 0
