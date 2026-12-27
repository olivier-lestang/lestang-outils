# Lot 613 production A/B launcher. Run from the repository root on Windows.
# Example:
#   .\tools\ocr_bench\run_production_ab.ps1 -Doc "invoice.pdf", "contract.pdf" `
#     -GpuDevice 1 -GpuDxgiAdapter 0 -GpuLuid "<fresh-canonical-luid>"
#
# The five OCR_WINML_* values are required at runtime. The LUID must come from
# a fresh pdf_ocr_winml_probe --dml-adapter-check run after reboot/driver changes.
# No OCR_BENCH_* variable, memory override, io16/Squeeze variant, or word
# difference report is used by this measurement path.

param(
  [Parameter(Mandatory = $true)][string[]]$Doc,
  [string[]]$Pages = @("1"),
  [int]$Dpi = 0,
  [int]$Cap = 1568,
  [int]$GpuDevice = 1,
  [int]$GpuDxgiAdapter = -1,
  [string]$GpuLuid = "",
  [int]$Warmup = 3,
  [int]$Iterations = 10,
  [ValidateSet("Debug", "Release")][string]$Configuration = "Release",
  [string]$OutDir = "",
  [string]$WinMlRoot = "",
  [switch]$NoBuild,
  [switch]$GpuSampling,
  [switch]$MemorySampling
)

$ErrorActionPreference = "Stop"
[int]$effectiveCap = [Math]::Max(1568, [Math]::Min(4000, $Cap))
if ($effectiveCap -ne $Cap) {
  Write-Warning "Cap $Cap is outside [1568, 4000]; using $effectiveCap."
  $Cap = $effectiveCap
}
if ($GpuDevice -lt 0) {
  throw "Set -GpuDevice >= 0 from a fresh device probe."
}
if ($GpuDxgiAdapter -lt 0 -or $GpuLuid -notmatch '^(0|[1-9][0-9]*)$') {
  throw "Set -GpuDxgiAdapter >= 0 and a canonical decimal -GpuLuid from a fresh probe."
}
if ($Warmup -lt 0 -or $Warmup -gt 20 -or $Iterations -lt 1 -or $Iterations -gt 100) {
  throw "Warmup must be 0..20 and Iterations must be 1..100."
}
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo (pubspec.yaml not found)"
}
$root = (Get-Location).Path
if ($OutDir -eq "") {
  $OutDir = "build/windows/x64/runner/$Configuration/ocr-production-ab"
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
  if ($WinMlRoot -eq "") { $WinMlRoot = $env:OCR_PRODUCTION_AB_WINML_ROOT }
  if ($WinMlRoot -eq "") { $WinMlRoot = $env:WINML_ROOT }
  if ($WinMlRoot -eq "") {
    throw "set -WinMlRoot or OCR_PRODUCTION_AB_WINML_ROOT, or use -NoBuild"
  }
  Write-Host "==> building the $Configuration app with the production A/B WinML backend"
  $env:OCR_PRODUCTION_AB_WINML = "1"
  $env:OCR_PRODUCTION_AB_WINML_ROOT = $WinMlRoot
  try {
    & flutter build windows "--$($Configuration.ToLowerInvariant())"
    if ($LASTEXITCODE -ne 0) { throw "the WinML Release build failed" }
  } finally {
    Remove-Item Env:OCR_PRODUCTION_AB_WINML, Env:OCR_PRODUCTION_AB_WINML_ROOT `
      -ErrorAction SilentlyContinue
  }
}
$exe = "build/windows/x64/runner/$Configuration/LestangPdfEditor.exe"
if (-not (Test-Path $exe)) { throw "no executable at $exe" }
$exePath = (Resolve-Path $exe).Path
$processReport = Join-Path $runDir "process-metrics.jsonl"
$gpuReport = Join-Path $runDir "gpu-samples.jsonl"
$memoryReport = Join-Path $runDir "memory-samples.jsonl"
$failed = $false

for ($i = 0; $i -lt $docs.Count; $i++) {
  $d = $docs[$i]
  $docDir = Join-Path $runDir ("doc{0}" -f ($i + 1))
  New-Item -ItemType Directory -Force -Path $docDir | Out-Null
  $metrics = Join-Path $docDir "metrics.json"
  $appStdout = Join-Path $docDir "app.stdout.txt"
  $appStderr = Join-Path $docDir "app.stderr.txt"

  # Production opt-in only. In particular, never set OCR_BENCH_* here.
  $env:OCR_WINML = "1"
  $env:OCR_WINML_GPU_FP16 = "1"
  $env:OCR_WINML_GPU_DEVICE_INDEX = "$GpuDevice"
  $env:OCR_WINML_DXGI_ADAPTER = "$GpuDxgiAdapter"
  $env:OCR_WINML_GPU_LUID = $GpuLuid
  Remove-Item Env:OCR_WINML_DIAGNOSTIC_WORDS, Env:OCR_PRODUCTION_AB_WORDS `
    -ErrorAction SilentlyContinue
  $env:OCR_PRODUCTION_AB_DOC = $d
  $env:OCR_PRODUCTION_AB_PAGES = $pagesText
  $env:OCR_PRODUCTION_AB_CAP = "$Cap"
  $env:OCR_PRODUCTION_AB_WARMUP = "$Warmup"
  $env:OCR_PRODUCTION_AB_ITERATIONS = "$Iterations"
  $env:OCR_PRODUCTION_AB_OUT = $metrics
  Remove-Item Env:OCR_PRODUCTION_AB_DIFF, Env:OCR_PRODUCTION_AB_MEMORY_MB `
    -ErrorAction SilentlyContinue
  if ($Dpi -gt 0) { $env:OCR_PRODUCTION_AB_DPI = "$Dpi" } else {
    Remove-Item Env:OCR_PRODUCTION_AB_DPI -ErrorAction SilentlyContinue
  }
  Write-Host "==> production A/B $d (GPU device $GpuDevice, DXGI $GpuDxgiAdapter)"

  $proc = $null
  try {
    $proc = Start-Process -FilePath $exePath -ArgumentList '--ocr-production-ab' -PassThru `
      -RedirectStandardOutput $appStdout -RedirectStandardError $appStderr
    $sampleNumber = 0
    $memorySampleNumber = 0
    $mainPeakObserved = 0.0
    $childPeakObserved = 0.0
    while (-not $proc.HasExited) {
      if ($MemorySampling) {
        try {
          $rows = @(Get-CimInstance Win32_Process `
            -Filter "ProcessId = $($proc.Id) OR ParentProcessId = $($proc.Id)" `
            -ErrorAction Stop)
          foreach ($row in $rows) {
            $isMain = [int]$row.ProcessId -eq [int]$proc.Id
            $workingSet = [double]$row.WorkingSetSize
            $observedPeak = [double]$row.PeakWorkingSetSize * 1024
            if ($observedPeak -le 0) { $observedPeak = $workingSet }
            $memorySampleNumber++
            if ($isMain -and $observedPeak -gt $mainPeakObserved) {
              $mainPeakObserved = $observedPeak
            } elseif (-not $isMain -and $observedPeak -gt $childPeakObserved) {
              $childPeakObserved = $observedPeak
            }
            $record = [ordered]@{
              timestampUnixMs = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
              doc = $d
              sample = $memorySampleNumber
              role = $(if ($isMain) { "main" } else { "direct_child" })
              processId = [int]$row.ProcessId
              parentProcessId = [int]$row.ParentProcessId
              workingSetBytes = $workingSet
              peakWorkingSetBytes = $observedPeak
              scope = "process_tree_not_system_wide"
            }
            ($record | ConvertTo-Json -Compress) | Out-File -FilePath $memoryReport -Append -Encoding utf8
          }
          $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
          $record = [ordered]@{
            timestampUnixMs = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
            doc = $d
            sample = $memorySampleNumber
            role = "system"
            totalPhysicalMemoryBytes = ([double]$os.TotalVisibleMemorySize * 1024)
            availablePhysicalMemoryBytes = ([double]$os.FreePhysicalMemory * 1024)
            scope = "system_ram_not_gpu"
          }
          ($record | ConvertTo-Json -Compress) | Out-File -FilePath $memoryReport -Append -Encoding utf8
        } catch {
          # Memory sampling is diagnostic and never changes the A/B result.
        }
      }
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
          # Counter availability is platform/driver dependent.
        }
      }
      Start-Sleep -Milliseconds 500
    }
    $proc.WaitForExit()
    $proc.Refresh()
    $record = [ordered]@{
      doc = $d
      exitCode = $proc.ExitCode
      mainProcessCpuMs = $proc.TotalProcessorTime.TotalMilliseconds
      mainProcessPeakWorkingSetBytes = $mainPeakObserved
      directChildrenSampledPeakWorkingSetBytes = $childPeakObserved
      memorySampleCount = $memorySampleNumber
      timestampUnixMs = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    }
    ($record | ConvertTo-Json -Compress) | Out-File -FilePath $processReport -Append -Encoding utf8
    Write-Host ("    exit {0}, main process CPU {1:N0} ms" -f $proc.ExitCode, $record.mainProcessCpuMs)
    if ($proc.ExitCode -ne 0 -or -not (Test-Path $metrics)) { $failed = $true }
  } finally {
    Remove-Item Env:OCR_WINML, Env:OCR_WINML_GPU_FP16, `
      Env:OCR_WINML_GPU_DEVICE_INDEX, Env:OCR_WINML_DXGI_ADAPTER, `
      Env:OCR_WINML_GPU_LUID, Env:OCR_PRODUCTION_AB_DOC, `
      Env:OCR_PRODUCTION_AB_PAGES, Env:OCR_PRODUCTION_AB_CAP, `
      Env:OCR_PRODUCTION_AB_WARMUP, Env:OCR_PRODUCTION_AB_ITERATIONS, `
      Env:OCR_PRODUCTION_AB_OUT, Env:OCR_PRODUCTION_AB_DPI `
      -ErrorAction SilentlyContinue
    if ($null -ne $proc -and -not $proc.HasExited) { $proc.Kill() }
  }
}

Write-Host ""
Write-Host "==> reports: $runDir"
Write-Host "metrics.json contains technical counters only; no word-differences.json is written."
Write-Host "Power is power_not_measured. Paddle parity remains not_run; no model is pinned."
if ($failed) { exit 1 }
exit 0
