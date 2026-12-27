# Run from the repository root on the Windows machine that owns the GPU:
#
#   .\tools\ocr_bench\validate_shape_squeeze_worker.ps1
#   .\tools\ocr_bench\validate_shape_squeeze_worker.ps1 -NoBuild
#   .\tools\ocr_bench\validate_shape_squeeze_worker.ps1 -SkipTests
#
# This is a benchmark-only diagnostic. It builds the current sources by
# default, runs one real PDF page with the Squeeze FP16 diagnostic model,
# and compares the aggregates with the existing io32 reference run. It
# never modifies production assets or pins a model. The private
# word-differences.json file is never read by this script.

param(
  [string]$Doc = "$HOME\Downloads\2019-01-12 - Lapeyre - Factures.pdf",
  [string]$SqueezeModel = "tools/ocr_bench/reports/shape-squeeze-probe/ppocrv6_small_rec_squeeze_fp16_diagnostic.onnx",
  [string]$SqueezeModelSha256 = "817de73338c6ac01ec8e6731863969a16f42fdbdb4eeb77417afa6f8d4e8f5d7",
  [string]$ReferenceMetrics = "build/windows/x64/runner/Release/ocr-bench/20261227-123802-6a4e0f01/doc1/metrics.json",
  [string]$WinMlRoot = "$HOME\Downloads\winml-2.6.93",
  [string]$OutDir = "tools/ocr_bench/reports/shape-squeeze-probe/worker-squeeze",
  [int]$GpuDevice = 1,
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

$root = (Get-Location).Path
function Resolve-RepoPath {
  param([string]$Path)
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return (Join-Path $root $Path)
}

$docPath = Resolve-RepoPath $Doc
$modelPath = Resolve-RepoPath $SqueezeModel
$referencePath = Resolve-RepoPath $ReferenceMetrics
$outDirPath = Resolve-RepoPath $OutDir
$runRoot = Join-Path $outDirPath "runs"
$winMlRootPath = Resolve-RepoPath $WinMlRoot
$runScript = Join-Path $root "tools/ocr_bench/run.ps1"

foreach ($path in @($docPath, $modelPath, $referencePath, $runScript)) {
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "required file not found: $path"
  }
}
if (-not $NoBuild -and
    -not (Test-Path -LiteralPath (Join-Path $winMlRootPath "build/cmake") -PathType Container)) {
  throw "WinML CMake root not found: $winMlRootPath; pass -WinMlRoot or use -NoBuild for an existing current build"
}

$modelHash = (Get-FileHash -LiteralPath $modelPath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($modelHash -ne $SqueezeModelSha256.ToLowerInvariant()) {
  throw "SHA-256 mismatch for the Squeeze diagnostic model: $modelPath"
}
$modelBytes = (Get-Item -LiteralPath $modelPath).Length
New-Item -ItemType Directory -Force -Path $runRoot | Out-Null
$testExit = $null
$testStdout = Join-Path $outDirPath "test.stdout.txt"
$testStderr = Join-Path $outDirPath "test.stderr.txt"
if (-not $SkipTests) {
  Write-Host "==> running the focused OCR benchmark configuration tests"
  try {
    & flutter test test/pdf_ocr_bench_test.dart > $testStdout 2> $testStderr
    $testExit = [int]$LASTEXITCODE
  } catch {
    $testExit = -1
  }
  if ($testExit -ne 0) {
    throw "focused OCR benchmark tests failed (exit $testExit); see $testStdout and $testStderr"
  }
}
$beforeRuns = @()
if (Test-Path -LiteralPath $runRoot) {
  $beforeRuns = @(Get-ChildItem -LiteralPath $runRoot -Directory | ForEach-Object { $_.Name })
}

$runArgs = @{
  Doc = $docPath
  Pages = @("1")
  Cap = 1568
  MemoryMb = 4096
  CpuDevice = 0
  GpuDevice = $GpuDevice
  GpuVariant = "squeeze"
  GpuRecModel = $modelPath
  GpuRecModelSha256 = $modelHash
  Warmup = 3
  Iterations = 10
  Configuration = "Release"
  OutDir = $runRoot
  WinMlRoot = $winMlRootPath
}
if ($NoBuild) { $runArgs.NoBuild = $true }

$launcherStdout = Join-Path $outDirPath "launcher.stdout.txt"
$launcherStderr = Join-Path $outDirPath "launcher.stderr.txt"
$launcherExit = -1
$launchError = $null
Write-Host "==> building and running the real-PDF Squeeze benchmark (one page, 3 warmups, 10 iterations)"
try {
  & $runScript @runArgs > $launcherStdout 2> $launcherStderr
  $launcherExit = [int]$LASTEXITCODE
} catch {
  $launchError = $_.Exception.Message
}

$newRun = $null
if (Test-Path -LiteralPath $runRoot) {
  $newRun = Get-ChildItem -LiteralPath $runRoot -Directory |
    Where-Object { $beforeRuns -notcontains $_.Name } |
    Sort-Object Name -Descending |
    Select-Object -First 1
}
$metricsPath = $null
if ($null -ne $newRun) {
  $candidate = Join-Path $newRun.FullName "doc1/metrics.json"
  if (Test-Path -LiteralPath $candidate -PathType Leaf) { $metricsPath = $candidate }
}
$processExit = $null
$appStdoutPath = $null
$appStderrPath = $null
if ($null -ne $newRun) {
  $appStdoutCandidate = Join-Path $newRun.FullName "doc1/app.stdout.txt"
  $appStderrCandidate = Join-Path $newRun.FullName "doc1/app.stderr.txt"
  if (Test-Path -LiteralPath $appStdoutCandidate -PathType Leaf) { $appStdoutPath = $appStdoutCandidate }
  if (Test-Path -LiteralPath $appStderrCandidate -PathType Leaf) { $appStderrPath = $appStderrCandidate }
  $processReport = Join-Path $newRun.FullName "process-metrics.jsonl"
  if (Test-Path -LiteralPath $processReport -PathType Leaf) {
    $lastProcess = Get-Content -LiteralPath $processReport | Select-Object -Last 1
    if ($lastProcess) {
      $processRecord = $lastProcess | ConvertFrom-Json
      $processExit = [int]$processRecord.exitCode
    }
  }
}

function Read-BenchmarkAggregate {
  param([string]$Path)
  $report = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
  if ($null -eq $report -or $null -eq $report.pages -or $report.pages.Count -lt 1) {
    throw "metrics has no page aggregate: $Path"
  }
  $page = $report.pages[0]
  if ($null -eq $page.gpu -or $null -eq $page.gpu.provider) {
    throw "metrics has no GPU provider aggregate: $Path"
  }
  $provider = $page.gpu.provider
  $vram = $page.gpu.adapterVram
  return [ordered]@{
    variant = [string]$report.gpuVariant
    cpuMedianLatencyMs = [double]$page.cpu.summary.latencyMs.median
    gpuMedianLatencyMs = [double]$page.gpu.summary.latencyMs.median
    cpuMedianRssBytes = [double]$page.cpu.summary.rssBytes.median
    gpuMedianRssBytes = [double]$page.gpu.summary.rssBytes.median
    detDmlNodes = [int]$provider.det_dml_nodes
    detCpuNodes = [int]$provider.det_cpu_nodes
    recDmlNodes = [int]$provider.rec_dml_nodes
    recCpuNodes = [int]$provider.rec_cpu_nodes
    recTotalNodes = [int]$provider.rec_total_nodes
    gpuFallback = [string]$provider.gpu_fallback
    recCpuNodeNames = @($provider.rec_cpu_node_details | ForEach-Object { $_.name })
    vramStatus = if ($null -eq $vram) { "unavailable" } else { [string]$vram.status }
    vramScope = if ($null -eq $vram) { $null } else { [string]$vram.scope }
    vramAttribution = if ($null -eq $vram) { $null } else { [string]$vram.attribution }
    vramLocalUsageDeltaMedianBytes = if ($null -eq $vram) { $null } else { [double]$vram.localUsageDeltaBytes.median }
    differentWords = [int]$page.comparison.differentWordCount
    cer = [double]$page.comparison.cer
    paddleParity = [string]$report.paddleParity
    pinned = [bool]$report.pinned
  }
}

$reference = Read-BenchmarkAggregate -Path $referencePath
$squeeze = $null
if ($null -ne $metricsPath) {
  $squeeze = Read-BenchmarkAggregate -Path $metricsPath
}
$fallbackRemoved = $false
$ocrExact = $false
$measurementOk = $false
if ($null -ne $squeeze) {
  $fallbackRemoved = ($squeeze.detCpuNodes -eq 0 -and
                      $squeeze.recCpuNodes -eq 0 -and
                      $squeeze.gpuFallback -eq "none")
  $ocrExact = ($squeeze.differentWords -eq 0 -and $squeeze.cer -eq 0)
  $measurementOk = ($launcherExit -eq 0 -and $processExit -eq 0 -and
                    $squeeze.variant -eq "squeeze" -and
                    $squeeze.paddleParity -eq "not_run" -and
                    -not $squeeze.pinned)
}
$allOk = ($measurementOk -and $fallbackRemoved)

$comparison = [ordered]@{
  basis = "separate_runs_same_pdf_page_and_settings"
  fallback_removed = [bool]$fallbackRemoved
  rec_cpu_nodes_reference = [int]$reference.recCpuNodes
  rec_cpu_nodes_squeeze = if ($null -eq $squeeze) { $null } else { [int]$squeeze.recCpuNodes }
  gpu_fallback_reference = [string]$reference.gpuFallback
  gpu_fallback_squeeze = if ($null -eq $squeeze) { $null } else { [string]$squeeze.gpuFallback }
  cpu_median_latency_ms_reference = [double]$reference.cpuMedianLatencyMs
  cpu_median_latency_ms_squeeze = if ($null -eq $squeeze) { $null } else { [double]$squeeze.cpuMedianLatencyMs }
  gpu_median_latency_ms_reference = [double]$reference.gpuMedianLatencyMs
  gpu_median_latency_ms_squeeze = if ($null -eq $squeeze) { $null } else { [double]$squeeze.gpuMedianLatencyMs }
  cpu_median_rss_bytes_reference = [double]$reference.cpuMedianRssBytes
  cpu_median_rss_bytes_squeeze = if ($null -eq $squeeze) { $null } else { [double]$squeeze.cpuMedianRssBytes }
  gpu_median_rss_bytes_reference = [double]$reference.gpuMedianRssBytes
  gpu_median_rss_bytes_squeeze = if ($null -eq $squeeze) { $null } else { [double]$squeeze.gpuMedianRssBytes }
  vram_scope = if ($null -eq $squeeze) { $null } else { $squeeze.vramScope }
  vram_attribution = if ($null -eq $squeeze) { $null } else { $squeeze.vramAttribution }
  vram_local_usage_delta_median_bytes = if ($null -eq $squeeze) { $null } else { $squeeze.vramLocalUsageDeltaMedianBytes }
  ocr_exact_against_cpu_fp32 = [bool]$ocrExact
  different_words_against_cpu_fp32 = if ($null -eq $squeeze) { $null } else { [int]$squeeze.differentWords }
  cer_against_cpu_fp32 = if ($null -eq $squeeze) { $null } else { [double]$squeeze.cer }
  note = "VRAM is adapter_wide and not_per_process; no Paddle parity or production activation is claimed."
}

$summary = [ordered]@{
  generated_utc = [DateTime]::UtcNow.ToString("o")
  mode = "real_pdf_benchmark_only"
  production_modified = $false
  doc = $docPath
  page = 1
  settings = [ordered]@{
    cap = 1568
    memoryMb = 4096
    warmup = 3
    iterations = 10
    gpuDevice = [int]$GpuDevice
  }
  squeeze_model = [ordered]@{
    path = $modelPath
    sha256 = $modelHash
    bytes = [int64]$modelBytes
  }
  reference_metrics = $referencePath
  squeeze_metrics = $metricsPath
  app_stdout = $appStdoutPath
  app_stderr = $appStderrPath
  run_dir = if ($null -eq $newRun) { $null } else { $newRun.FullName }
  focused_test_exit_code = $testExit
  launcher_exit_code = [int]$launcherExit
  process_exit_code = $processExit
  launch_error = $launchError
  reference = $reference
  squeeze = $squeeze
  comparison = $comparison
  measurement_ok = [bool]$measurementOk
  fallback_removed = [bool]$fallbackRemoved
  all_cases_ok = [bool]$allOk
}
$jsonPath = Join-Path $outDirPath "summary.json"
$markdownPath = Join-Path $outDirPath "summary.md"
$json = ConvertTo-Json -InputObject $summary -Depth 10
Set-Content -LiteralPath $jsonPath -Value $json -Encoding UTF8

$md = @()
$md += "# Real-PDF Squeeze worker benchmark"
$md += ""
$md += "Diagnostic only. Production remains CPU-only; no model is pinned and Paddle parity is not run."
$md += "The private word-differences.json file was not read."
$md += ""
$md += "- Focused test exit: $(if ($null -eq $testExit) { 'skipped' } else { $testExit })"
$md += "- Launcher exit: $launcherExit"
$md += "- Process exit: $(if ($null -eq $processExit) { '-' } else { $processExit })"
$md += "- Reference: $referencePath"
$md += "- Squeeze metrics: $(if ($null -eq $metricsPath) { '-' } else { $metricsPath })"
$md += "- Comparison basis: separate runs with the same PDF, page, and settings."
$md += ""
$md += "| Metric | io32 reference | Squeeze |"
$md += "| --- | ---: | ---: |"
$md += "| CPU median latency (ms) | $($reference.cpuMedianLatencyMs) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.cpuMedianLatencyMs }) |"
$md += "| GPU median latency (ms) | $($reference.gpuMedianLatencyMs) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.gpuMedianLatencyMs }) |"
$md += "| CPU median RSS (bytes) | $($reference.cpuMedianRssBytes) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.cpuMedianRssBytes }) |"
$md += "| GPU median RSS (bytes) | $($reference.gpuMedianRssBytes) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.gpuMedianRssBytes }) |"
$md += "| Recognition DML / total | $($reference.recDmlNodes) / $($reference.recTotalNodes) | $(if ($null -eq $squeeze) { '-' } else { "$($squeeze.recDmlNodes) / $($squeeze.recTotalNodes)" }) |"
$md += "| Recognition CPU nodes | $($reference.recCpuNodes) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.recCpuNodes }) |"
$md += "| GPU fallback | $($reference.gpuFallback) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.gpuFallback }) |"
$md += "| Different words vs CPU FP32 | $($reference.differentWords) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.differentWords }) |"
$md += "| CER vs CPU FP32 | $($reference.cer) | $(if ($null -eq $squeeze) { '-' } else { $squeeze.cer }) |"
$md += ""
$md += "- Fallback removed: $fallbackRemoved"
$md += "- OCR exact against CPU FP32: $ocrExact"
$md += "- VRAM scope/attribution: $(if ($null -eq $squeeze) { '-' } else { "$($squeeze.vramScope)/$($squeeze.vramAttribution)" })"
$md += "- VRAM is adapter-wide, not a per-process allocation measurement."
$md += ""
Set-Content -LiteralPath $markdownPath -Value $md -Encoding UTF8

Write-Host ""
Write-Host "==> launcher exit: $launcherExit, process exit: $(if ($null -eq $processExit) { 'unavailable' } else { $processExit })"
Write-Host "==> fallback removed: $fallbackRemoved, OCR exact against CPU FP32: $ocrExact"
Write-Host "==> JSON: $jsonPath"
Write-Host "==> Markdown: $markdownPath"
if ($null -eq $metricsPath -and $null -ne $appStderrPath) {
  Write-Host "==> application stderr: $appStderrPath"
}
if ($launchError) { Write-Host "==> launcher error: $launchError" }
if (-not $allOk) { exit 1 }
exit 0
