# Lot 613 real-page benchmark launcher. Run from the repository root on
# the Windows machine that owns the GPU:
#
#   .\tools\ocr_bench\run.ps1 -Doc "$HOME\Downloads\invoice.pdf" -GpuDevice 1
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf", "b.pdf" -Pages 1,2 -NoBuild
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDevice 1 -GpuVariant io16 -NoBuild
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuVariant squeeze -GpuRecModel "diagnostic.onnx" -GpuRecModelSha256 "<sha256>"
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDxgiAdapter 0 -GpuLuid "<LUID>" -NoBuild
#   .\tools\ocr_bench\run.ps1 -Doc "a.pdf" -MemoryMb 4096
#
# -GpuDxgiAdapter and -GpuLuid are required together only for an explicit
# DXGI target when the EP catalog is hidden. The EP index is never reused
# as a DXGI index. The default build is Release so the latency is meaningful. Use
# -Configuration Debug only for a smoke test. The build is opt-in because
# it needs the pinned Windows ML NuGet root. -WinMlRoot defaults to
# WINML_ROOT. The benchmark itself never changes the default production OCR
# provider. The separate explicit GPU FP16 opt-in uses OCR_WINML_* variables
# and the pinned io32 assets documented in native/pdf_ocr/README.md. GPU
# counters are system-wide and are collected only with -GpuSampling.
# Process-tree and system RAM sampling is
# optional with -MemorySampling; neither replaces per-process metrics.

param(
  [Parameter(Mandatory = $true)][string[]]$Doc,
  [string[]]$Pages = @("1"),
  [int]$Dpi = 0,
  [int]$Cap = 1568,
  [int]$MemoryMb = 0,
  [int]$CpuDevice = 0,
  [int]$GpuDevice = 1,
  [int]$GpuDxgiAdapter = -1,
  [string]$GpuLuid = "",
  [ValidateSet("io32", "io16", "squeeze")][string]$GpuVariant = "io32",
  [string]$GpuRecModel = "",
  [string]$GpuRecModelSha256 = "",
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
# The native detector clamps its cap to [1568, 4000]. Report the effective
# value instead of letting metrics.json claim a cap the worker will not use.
[int]$effectiveCap = [Math]::Max(1568, [Math]::Min(4000, $Cap))
if ($effectiveCap -ne $Cap) {
  Write-Warning "Cap $Cap is outside the native detector range [1568, 4000]; using $effectiveCap. Use -Dpi to reduce the rendered page."
  $Cap = $effectiveCap
}
# Zero keeps the native default. A positive value is a benchmark-only override.
if ($MemoryMb -ne 0 -and ($MemoryMb -lt 64 -or $MemoryMb -gt 65536)) {
  throw "MemoryMb must be 0 (native default) or between 64 and 65536"
}
if ($GpuDxgiAdapter -lt -1 -or
    ($GpuDxgiAdapter -ge 0 -and $GpuLuid -eq "") -or
    ($GpuDxgiAdapter -lt 0 -and $GpuLuid -ne "")) {
  throw "set both -GpuDxgiAdapter and -GpuLuid, or neither"
}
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
$GpuRecModelBytes = 0
if ($GpuVariant -eq "squeeze") {
  if ($GpuRecModel -eq "") { throw "squeeze requires -GpuRecModel" }
  if ($GpuRecModelSha256 -notmatch '^[0-9a-fA-F]{64}$') {
    throw "squeeze requires a 64-character -GpuRecModelSha256"
  }
  if (-not (Test-Path -LiteralPath $GpuRecModel -PathType Leaf)) {
    throw "the recognition model $GpuRecModel does not exist"
  }
  $GpuRecModel = (Resolve-Path -LiteralPath $GpuRecModel).Path
  $GpuRecModelBytes = (Get-Item -LiteralPath $GpuRecModel).Length
  $actualGpuRecModelSha256 =
    (Get-FileHash -LiteralPath $GpuRecModel -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actualGpuRecModelSha256 -ne $GpuRecModelSha256.ToLowerInvariant()) {
    throw "SHA-256 mismatch for the benchmark recognition model"
  }
} elseif ($GpuRecModel -ne "" -or $GpuRecModelSha256 -ne "") {
  throw "-GpuRecModel and -GpuRecModelSha256 are only valid with -GpuVariant squeeze"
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
$memoryReport = Join-Path $runDir "memory-samples.jsonl"
$failed = $false

for ($i = 0; $i -lt $docs.Count; $i++) {
  $d = $docs[$i]
  $docDir = Join-Path $runDir ("doc{0}" -f ($i + 1))
  New-Item -ItemType Directory -Force -Path $docDir | Out-Null
  $metrics = Join-Path $docDir "metrics.json"
  $differences = Join-Path $docDir "word-differences.json"
  $appStdout = Join-Path $docDir "app.stdout.txt"
  $appStderr = Join-Path $docDir "app.stderr.txt"
  $env:OCR_BENCH_DOC = $d
  $env:OCR_BENCH_PAGES = $pagesText
  $env:OCR_BENCH_CAP = "$Cap"
  if ($MemoryMb -gt 0) {
    $env:OCR_BENCH_MEMORY_MB = "$MemoryMb"
  } else {
    Remove-Item Env:OCR_BENCH_MEMORY_MB -ErrorAction SilentlyContinue
  }
  $env:OCR_BENCH_CPU_DEVICE = "$CpuDevice"
  $env:OCR_BENCH_GPU_DEVICE = "$GpuDevice"
  if ($GpuDxgiAdapter -ge 0) {
    $env:OCR_BENCH_DXGI_ADAPTER = "$GpuDxgiAdapter"
    $env:OCR_BENCH_GPU_LUID = $GpuLuid
  } else {
    Remove-Item Env:OCR_BENCH_DXGI_ADAPTER, Env:OCR_BENCH_GPU_LUID `
      -ErrorAction SilentlyContinue
  }
  $env:OCR_BENCH_GPU_VARIANT = $GpuVariant
  if ($GpuVariant -eq "squeeze") {
    $env:OCR_BENCH_REC_MODEL = $GpuRecModel
    $env:OCR_BENCH_REC_MODEL_SHA256 = $GpuRecModelSha256.ToLowerInvariant()
    $env:OCR_BENCH_REC_MODEL_BYTES = "$GpuRecModelBytes"
  } else {
    Remove-Item Env:OCR_BENCH_REC_MODEL, Env:OCR_BENCH_REC_MODEL_SHA256, `
      Env:OCR_BENCH_REC_MODEL_BYTES -ErrorAction SilentlyContinue
  }
  $env:OCR_BENCH_WARMUP = "$Warmup"
  $env:OCR_BENCH_ITERATIONS = "$Iterations"
  $env:OCR_BENCH_OUT = $metrics
  $env:OCR_BENCH_DIFF = $differences
  if ($Dpi -gt 0) { $env:OCR_BENCH_DPI = "$Dpi" } else { Remove-Item Env:OCR_BENCH_DPI -ErrorAction SilentlyContinue }
  Write-Host "==> benchmarking $d (CPU device $CpuDevice, GPU device $GpuDevice, GPU variant $GpuVariant)"
  if ($MemoryMb -gt 0) {
    Write-Host "    benchmark-only Job Object memory override: $MemoryMb MiB"
  }
  if ($GpuDxgiAdapter -ge 0) {
    Write-Host "    explicit DXGI target: adapter $GpuDxgiAdapter, LUID $GpuLuid"
  }
  $proc = $null
  try {
    $proc = Start-Process -FilePath $exePath -ArgumentList '--ocr-bench' -PassThru `
      -RedirectStandardOutput $appStdout -RedirectStandardError $appStderr
    $sampleNumber = 0
    $memorySampleNumber = 0
    $mainPeakObserved = 0.0
    $childPeakObserved = 0.0
    while (-not $proc.HasExited) {
      # Sample while the processes are alive. PeakWorkingSet64 read after
      # exit can be zero and cannot diagnose an OOM by itself.
      if ($MemorySampling) {
        try {
          $rows = @(Get-CimInstance Win32_Process `
            -Filter "ProcessId = $($proc.Id) OR ParentProcessId = $($proc.Id)" `
            -ErrorAction Stop)
          foreach ($row in $rows) {
            $isMain = [int]$row.ProcessId -eq [int]$proc.Id
            $workingSet = [double]$row.WorkingSetSize
            # Win32_Process.PeakWorkingSetSize is kilobytes, while
            # WorkingSetSize is bytes. Normalize both before JSON output.
            $peakWorkingSet = [double]$row.PeakWorkingSetSize * 1024
            $observedPeak = $peakWorkingSet
            if ($observedPeak -le 0) { $observedPeak = $workingSet }
            $memorySampleNumber++
            if ($isMain) {
              if ($observedPeak -gt $mainPeakObserved) {
                $mainPeakObserved = $observedPeak
              }
            } elseif ($observedPeak -gt $childPeakObserved) {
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
              peakWorkingSetBytes = $peakWorkingSet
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
          # Memory sampling is diagnostic and must not change the benchmark result.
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
          # Counter availability is platform/driver dependent. The JSON
          # report keeps gpuUtilizationPercent null when no sample exists.
        }
      }
      Start-Sleep -Milliseconds 500
    }
    $proc.WaitForExit()
    $proc.Refresh()
    $cpuMs = $proc.TotalProcessorTime.TotalMilliseconds
    $peakWorkingSet = $mainPeakObserved
    $memoryPeakSource = "unavailable"
    if ($memorySampleNumber -gt 0) { $memoryPeakSource = "sampled_while_running" }
    $record = [ordered]@{
      doc = $d
      exitCode = $proc.ExitCode
      mainProcessCpuMs = $cpuMs
      mainProcessPeakWorkingSetBytes = $peakWorkingSet
      directChildrenSampledPeakWorkingSetBytes = $childPeakObserved
      memorySampleCount = $memorySampleNumber
      memoryPeakSource = $memoryPeakSource
      timestampUnixMs = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    }
    ($record | ConvertTo-Json -Compress) | Out-File -FilePath $processReport -Append -Encoding utf8
    Write-Host ("    exit {0}, main process CPU {1:N0} ms, sampled main peak {2:N1} MiB, direct-child peak {3:N1} MiB" -f `
        $proc.ExitCode, $cpuMs, ($peakWorkingSet / 1MB), ($childPeakObserved / 1MB))
    if ($proc.ExitCode -ne 0 -or -not (Test-Path $metrics) -or
        -not (Test-Path $differences)) {
      $failed = $true
    }
  } finally {
    Remove-Item Env:OCR_BENCH_DOC, Env:OCR_BENCH_PAGES, Env:OCR_BENCH_CAP, `
      Env:OCR_BENCH_MEMORY_MB, Env:OCR_BENCH_CPU_DEVICE, Env:OCR_BENCH_GPU_DEVICE, `
      Env:OCR_BENCH_DXGI_ADAPTER, Env:OCR_BENCH_GPU_LUID, `
      Env:OCR_BENCH_GPU_VARIANT, Env:OCR_BENCH_WARMUP, `
      Env:OCR_BENCH_REC_MODEL, Env:OCR_BENCH_REC_MODEL_SHA256, `
      Env:OCR_BENCH_REC_MODEL_BYTES, Env:OCR_BENCH_ITERATIONS, `
      Env:OCR_BENCH_DPI, Env:OCR_BENCH_OUT, Env:OCR_BENCH_DIFF `
      -ErrorAction SilentlyContinue
    if ($null -ne $proc -and -not $proc.HasExited) { $proc.Kill() }
  }
}

Write-Host ""
Write-Host "==> reports: $runDir"
Write-Host "Metrics contain no recognized text. Word operations are in each word-differences.json."
Write-Host "Optional GPU counters are system-wide, not per-process, and are in gpu-samples.jsonl."
Write-Host "With -MemorySampling, process-tree and system RAM samples are in memory-samples.jsonl."
Write-Host "Power is power_not_measured. Paddle parity remains not_run; no model is pinned."
if ($failed) { exit 1 }
exit 0
