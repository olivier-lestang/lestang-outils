# Lot 613 real-page benchmark launcher. Run from the repository root on
# the Windows machine that owns the GPU:
#
#   .\tools\ocr_bench\run.ps1 -Doc "$HOME\Downloads\invoice.pdf" -GpuDevice 1
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf", "b.pdf" -Pages 1,2 -NoBuild
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDevice 1 -GpuVariant io16 -NoBuild
#
# The default build is Release so the latency is meaningful. Use
# -Configuration Debug only for a smoke test. The build is opt-in because
# it needs the pinned Windows ML NuGet root. -WinMlRoot defaults to
# WINML_ROOT. The benchmark itself never changes the production OCR
# provider or pins an FP16 model. GPU counters are system-wide and are
# collected only with -GpuSampling; they never replace per-process metrics.

param(
  [Parameter(Mandatory = $true)][string[]]$Doc,
  [string[]]$Pages = @("1"),
  [int]$Dpi = 0,
  [int]$Cap = 4000,
  [int]$CpuDevice = 0,
  [int]$GpuDevice = 1,
  [ValidateSet("io32", "io16")][string]$GpuVariant = "io32",
  [int]$Warmup = 3,
  [int]$Iterations = 10,
  [ValidateSet("Debug", "Release")][string]$Configuration = "Release",
  [string]$OutDir = "",
  [string]$WinMlRoot = "",
  [switch]$NoBuild,
  [switch]$GpuSampling
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo (pubspec.yaml not found)"
}
$root = (Get-Location).Path
if ($OutDir -eq "") {
  $OutDir = "build/windows/x64/runner/$Configuration/ocr-bench"
}
$docs = @()
foreach ($d in $Doc) {
  if (-not (Test-Path $d)) { throw "the document $d does not exist" }
  $docs += (Resolve-Path $d).Path
}
if (-not [System.IO.Path]::IsPathRooted($OutDir)) {
  $OutDir = Join-Path $root $OutDir
}
$runDir = Join-Path $OutDir ("{0}-{1}" -f `
    [DateTime]::Now.ToString("yyyyMMdd-HHmmss"),
    ([guid]::NewGuid().ToString("N").Substring(0, 8)))
New-Item -ItemType Directory -Force -Path $runDir | Out-Null
$pagesText = $Pages -join ","

if (-not $NoBuild) {
  if ($WinMlRoot -eq "") { $WinMlRoot = $env:WINML_ROOT }
  if ($WinMlRoot -eq "") {
    throw "set -WinMlRoot or WINML_ROOT, or use -NoBuild with an existing WinML build"
  }
  Write-Host "==> building the $Configuration app with the opt-in WinML backend"
  # The benchmark-only CMake opt-in is deliberately an environment variable,
  # not a forced cache entry. Flutter therefore performs its normal generated
  # file setup before CMake reads the WinML package.
  $env:OCR_BENCH_WINML = "1"
  $env:OCR_BENCH_WINML_ROOT = $WinMlRoot
  try {
    & flutter build windows "--$($Configuration.ToLowerInvariant())"
    if ($LASTEXITCODE -ne 0) { throw "the WinML build failed" }
  } finally {
    Remove-Item Env:OCR_BENCH_WINML, Env:OCR_BENCH_WINML_ROOT `
      -ErrorAction SilentlyContinue
  }
}
$exe = "build/windows/x64/runner/$Configuration/LestangPdfEditor.exe"
if (-not (Test-Path $exe)) { throw "no executable at $exe" }
$exePath = (Resolve-Path $exe).Path
$processReport = Join-Path $runDir "process-metrics.jsonl"
$gpuReport = Join-Path $runDir "gpu-samples.jsonl"
$failed = $false

for ($i = 0; $i -lt $docs.Count; $i++) {
  $d = $docs[$i]
  $docDir = Join-Path $runDir ("doc{0}" -f ($i + 1))
  New-Item -ItemType Directory -Force -Path $docDir | Out-Null
  $metrics = Join-Path $docDir "metrics.json"
  $differences = Join-Path $docDir "word-differences.json"
  $env:OCR_BENCH_DOC = $d
  $env:OCR_BENCH_PAGES = $pagesText
  $env:OCR_BENCH_CAP = "$Cap"
  $env:OCR_BENCH_CPU_DEVICE = "$CpuDevice"
  $env:OCR_BENCH_GPU_DEVICE = "$GpuDevice"
  $env:OCR_BENCH_GPU_VARIANT = $GpuVariant
  $env:OCR_BENCH_WARMUP = "$Warmup"
  $env:OCR_BENCH_ITERATIONS = "$Iterations"
  $env:OCR_BENCH_OUT = $metrics
  $env:OCR_BENCH_DIFF = $differences
  if ($Dpi -gt 0) { $env:OCR_BENCH_DPI = "$Dpi" } else { Remove-Item Env:OCR_BENCH_DPI -ErrorAction SilentlyContinue }
  Write-Host "==> benchmarking $d (CPU device $CpuDevice, GPU device $GpuDevice, GPU variant $GpuVariant)"
  $proc = $null
  try {
    $proc = Start-Process -FilePath $exePath -ArgumentList '--ocr-bench' -PassThru
    $sampleNumber = 0
    while (-not $proc.HasExited) {
      if ($GpuSampling) {
        try {
          $counter = Get-Counter -Counter "\GPU Engine(*)\Utilization Percentage" -ErrorAction Stop
          foreach ($sample in $counter.CounterSamples) {
            $sampleNumber++
            $record = [ordered]@{
              timestampUnixMs = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
              doc = $d
              sample = $sampleNumber
              scope = "system_wide_not_per_process"
              path = $sample.Path
              value = $sample.CookedValue
            }
            ($record | ConvertTo-Json -Compress) | Out-File -FilePath $gpuReport -Append -Encoding utf8
          }
        } catch {
          # Counter availability is platform/driver dependent. The JSON
          # report keeps gpuUtilizationPercent null when no sample exists.
        }
      }
      Start-Sleep -Milliseconds 500
    }
    $proc.WaitForExit()
    $proc.Refresh()
    $cpuMs = $proc.TotalProcessorTime.TotalMilliseconds
    $peakWorkingSet = [double]$proc.PeakWorkingSet64
    $record = [ordered]@{
      doc = $d
      exitCode = $proc.ExitCode
      mainProcessCpuMs = $cpuMs
      mainProcessPeakWorkingSetBytes = $peakWorkingSet
      timestampUnixMs = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    }
    ($record | ConvertTo-Json -Compress) | Out-File -FilePath $processReport -Append -Encoding utf8
    Write-Host ("    exit {0}, main process CPU {1:N0} ms, peak working set {2:N1} MiB" -f `
        $proc.ExitCode, $cpuMs, ($peakWorkingSet / 1MB))
    if ($proc.ExitCode -ne 0 -or -not (Test-Path $metrics) -or
        -not (Test-Path $differences)) {
      $failed = $true
    }
  } finally {
    Remove-Item Env:OCR_BENCH_DOC, Env:OCR_BENCH_PAGES, Env:OCR_BENCH_CAP, `
      Env:OCR_BENCH_CPU_DEVICE, Env:OCR_BENCH_GPU_DEVICE, `
      Env:OCR_BENCH_GPU_VARIANT, Env:OCR_BENCH_WARMUP, `
      Env:OCR_BENCH_ITERATIONS, Env:OCR_BENCH_DPI, Env:OCR_BENCH_OUT, `
      Env:OCR_BENCH_DIFF -ErrorAction SilentlyContinue
    if ($null -ne $proc -and -not $proc.HasExited) { $proc.Kill() }
  }
}

Write-Host ""
Write-Host "==> reports: $runDir"
Write-Host "Metrics contain no recognized text. Word operations are in each word-differences.json."
Write-Host "Optional GPU counters are system-wide, not per-process, and are in gpu-samples.jsonl."
Write-Host "Power is power_not_measured. Paddle parity remains not_run; no model is pinned."
if ($failed) { exit 1 }
