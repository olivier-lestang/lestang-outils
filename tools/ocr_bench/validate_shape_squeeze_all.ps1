# Run from the repository root on the Windows machine that owns the GPU:
#
#   .\tools\ocr_bench\validate_shape_squeeze_all.ps1
#   .\tools\ocr_bench\validate_shape_squeeze_all.ps1 -NoBuild -SkipTests
#
# Grouped benchmark-only Squeeze diagnostics:
#   1. exact synthetic FP32 original/Squeeze A/B comparison;
#   2. synthetic FP16 DML graph and fallback validation;
#   3. one real-PDF page in the confined OCR worker.
#
# The private word-differences.json file is never read. Production assets,
# production model pins, the native sandbox, and packageQuery are not changed.
# This script does not establish Paddle parity or OCR accuracy and never
# enables production activation.

param(
  [string]$Probe = "build/winml-probe/Release/pdf_ocr_winml_probe.exe",
  [string]$Doc = "$HOME\Downloads\2019-01-12 - Lapeyre - Factures.pdf",
  [string]$ReferenceMetrics = "build/windows/x64/runner/Release/ocr-bench/20261227-123802-6a4e0f01/doc1/metrics.json",
  [string]$WinMlRoot = "$HOME\Downloads\winml-2.6.93",
  [string]$OutDir = "tools/ocr_bench/reports/shape-squeeze-probe/final",
  [int]$CpuDevice = 0,
  [int]$GpuDevice = 1,
  [int]$InputHeight = 48,
  [int[]]$Widths = @(320, 640),
  [switch]$NoBuild,
  [switch]$SkipTests
)

$ErrorActionPreference = "Stop"
if ($null -ne (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue)) {
  $PSNativeCommandUseErrorActionPreference = $false
}
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo (pubspec.yaml not found)"
}
if ($CpuDevice -lt 0 -or $GpuDevice -lt 0 -or $InputHeight -le 0 -or $Widths.Count -eq 0) {
  throw "device indexes must be nonnegative, InputHeight must be positive, and Widths must not be empty"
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
if (-not (Test-Path -LiteralPath $probePath -PathType Leaf)) {
  throw "required probe not found: $probePath; build the Windows ML probe first"
}
$outDirPath = Resolve-RepoPath $OutDir
$abDir = Join-Path $outDirPath "ab-compare"
$dmlDir = Join-Path $outDirPath "grouped-dml"
$workerDir = Join-Path $outDirPath "worker-squeeze"
New-Item -ItemType Directory -Force -Path $abDir, $dmlDir, $workerDir | Out-Null

$scriptRoot = Join-Path $root "tools/ocr_bench"
$abScript = Join-Path $scriptRoot "validate_shape_squeeze_ab.ps1"
$dmlScript = Join-Path $scriptRoot "validate_shape_squeeze_dml.ps1"
$workerScript = Join-Path $scriptRoot "validate_shape_squeeze_worker.ps1"
foreach ($path in @($abScript, $dmlScript, $workerScript)) {
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "required grouped diagnostic script not found: $path"
  }
}

$script:results = @{}
$script:failed = $false
function Invoke-Diagnostic {
  param(
    [string]$Name,
    [string]$Script,
    [hashtable]$Arguments
  )
  Write-Host ""
  Write-Host "==> $Name"
  $exitCode = -1
  try {
    & $Script @Arguments
    $exitCode = [int]$LASTEXITCODE
  } catch {
    Write-Host "==> $Name launch error: $($_.Exception.Message)"
  }
  $script:results[$Name] = [ordered]@{
    script = $Script
    exit_code = $exitCode
  }
  if ($exitCode -ne 0) { $script:failed = $true }
}

Invoke-Diagnostic "ab" $abScript @{
  Probe = $probePath
  OutDir = $abDir
  CpuDevice = $CpuDevice
  InputHeight = $InputHeight
  Widths = $Widths
}
Invoke-Diagnostic "dml" $dmlScript @{
  Probe = $probePath
  OutDir = $dmlDir
  GpuDevice = $GpuDevice
  InputHeight = $InputHeight
  Widths = $Widths
}
$workerArgs = @{
  Doc = $Doc
  ReferenceMetrics = $ReferenceMetrics
  WinMlRoot = $WinMlRoot
  OutDir = $workerDir
  GpuDevice = $GpuDevice
}
if ($NoBuild) { $workerArgs.NoBuild = $true }
if ($SkipTests) { $workerArgs.SkipTests = $true }
Invoke-Diagnostic "worker" $workerScript $workerArgs

function Read-DiagnosticSummary {
  param([string]$Path)
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
  return (Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json)
}

$abReport = Join-Path $abDir "summary.json"
$dmlReport = Join-Path $dmlDir "summary.json"
$workerReport = Join-Path $workerDir "summary.json"
$abSummary = Read-DiagnosticSummary $abReport
$dmlSummary = Read-DiagnosticSummary $dmlReport
$workerSummary = Read-DiagnosticSummary $workerReport
$abOk = ($null -ne $abSummary -and [bool]$abSummary.all_cases_ok)
$dmlOk = ($null -ne $dmlSummary -and [bool]$dmlSummary.all_cases_ok)
$workerOk = ($null -ne $workerSummary -and [bool]$workerSummary.all_cases_ok)
$allDiagnosticsOk = ($script:failed -eq $false -and $abOk -and $dmlOk -and $workerOk)
$ocrExact = $false
$latencyComparisonBasis = $null
if ($null -ne $workerSummary -and $null -ne $workerSummary.comparison) {
  $ocrExact = [bool]$workerSummary.comparison.ocr_exact_against_cpu_fp32
  $latencyComparisonBasis = [string]$workerSummary.comparison.basis
}

$finalSummary = [ordered]@{
  generated_utc = [DateTime]::UtcNow.ToString("o")
  mode = "grouped_squeeze_benchmark_only"
  production_modified = $false
  production_activation_allowed = $false
  paddle_parity = "not_run"
  ocr_accuracy_validated = $ocrExact
  all_diagnostic_cases_ok = [bool]$allDiagnosticsOk
  diagnostics = $script:results
  reports = [ordered]@{
    ab = $abReport
    dml = $dmlReport
    worker = $workerReport
  }
  latency_comparison_basis = $latencyComparisonBasis
  note = "Diagnostic only. Paddle parity and real-PDF OCR exactness remain required before any production model pinning or activation."
}
$jsonPath = Join-Path $outDirPath "summary.json"
$markdownPath = Join-Path $outDirPath "summary.md"
Set-Content -LiteralPath $jsonPath -Value (ConvertTo-Json -InputObject $finalSummary -Depth 10) -Encoding UTF8

$md = @()
$md += "# Grouped Squeeze benchmark-only diagnostics"
$md += ""
$md += "Diagnostic only. Production remains CPU-only; no model is pinned or activated."
$md += "The private word-differences.json file was not read."
$md += ""
$md += "| Diagnostic | Exit |"
$md += "| --- | ---: |"
foreach ($name in @("ab", "dml", "worker")) {
  $case = $script:results[$name]
  $exitText = if ($null -eq $case) { "not_run" } else { [string]$case.exit_code }
  $md += "| $name | $exitText |"
}
$md += ""
$md += "- All diagnostic cases ok: $allDiagnosticsOk"
$md += "- Paddle parity: not_run"
$md += "- OCR exact against CPU FP32: $ocrExact"
$md += "- Production activation allowed: false"
$md += "- Latency comparison basis: $(if ($null -eq $latencyComparisonBasis) { 'unavailable' } else { $latencyComparisonBasis })"
$md += ""
$md += "Paddle parity and real-PDF OCR exactness remain required before production activation."
Set-Content -LiteralPath $markdownPath -Value $md -Encoding UTF8

Write-Host ""
Write-Host "==> all diagnostic cases ok: $allDiagnosticsOk"
Write-Host "==> OCR exact against CPU FP32: $ocrExact"
Write-Host "==> JSON: $jsonPath"
Write-Host "==> Markdown: $markdownPath"
if ($allDiagnosticsOk -eq $false) { exit 1 }
exit 0
