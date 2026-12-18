# Capture a confined OCR worker while it is alive but stops writing markers.
# Start this script in a second PowerShell window BEFORE run.ps1. It watches
# for a new LestangPdfEditor.exe whose path contains \AC\bundle- and whose
# command line carries --ocr-worker, then waits for QuietSeconds without an
# appended design-debug.log line. It writes one native mini-dump and one
# redacted text report, then exits. It compiles only its companion helper,
# never builds or relaunches the probe, calls no suspend or kill API and
# changes no WER setting.
#
# To capture an already running OCR worker instead, pass its PID:
#   .\tools\ocr_diag\capture_hang.ps1 -TargetProcessId 12345
# Both selection modes reject other roles and never report raw command lines.
# TargetProcessId avoids the read-only automatic $PID variable.

param(
  [int]$TargetProcessId = 0,
  [int]$QuietSeconds = 20,
  [int]$TimeoutSeconds = 300,
  [string]$OutDir = "",
  [switch]$IncludeExisting
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo ( pubspec.yaml not found )"
}
if (-not [System.Environment]::Is64BitProcess) {
  throw "run 64-bit PowerShell to capture the x64 worker"
}
if ($TargetProcessId -lt 0) { throw "TargetProcessId cannot be negative" }
if ($QuietSeconds -le 0) { throw "QuietSeconds must be positive" }
if ($TimeoutSeconds -le 0) { throw "TimeoutSeconds must be positive" }

if ($OutDir -eq "") {
  $OutDir = "build/windows/x64/runner/Debug/ocr-hang-dumps"
}
if (-not [System.IO.Path]::IsPathRooted($OutDir)) {
  $OutDir = Join-Path (Get-Location) $OutDir
}
if (-not (Test-Path -LiteralPath $OutDir)) {
  New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

# Compile before watching so a helper error cannot waste a two-minute probe.
$compileError = ""
$nativeTypeName = "LestangOcrDiag.HangDumpNative"
try {
  $existing = @( [System.AppDomain]::CurrentDomain.GetAssemblies() |
    ForEach-Object { $_.GetType($nativeTypeName) } |
    Where-Object { $null -ne $_ } )
  if ($existing.Count -eq 0) {
    $helper = Join-Path $PSScriptRoot "capture_hang_native.cs"
    if (-not (Test-Path -LiteralPath $helper)) {
      throw "native helper not found: $helper"
    }
    $compileTemp = Join-Path $OutDir "compile-temp"
    if (-not (Test-Path -LiteralPath $compileTemp)) {
      New-Item -ItemType Directory -Path $compileTemp -Force | Out-Null
    }
    $oldTmp = $env:TMP
    $oldTemp = $env:TEMP
    try {
      $env:TMP = $compileTemp
      $env:TEMP = $compileTemp
      Add-Type -Path $helper
    } finally {
      $env:TMP = $oldTmp
      $env:TEMP = $oldTemp
    }
  }
} catch {
  $compileError = $_.Exception.Message
  throw "the native helper did not compile: $compileError"
}

function Protect-Line([string]$Line) {
  if ($null -eq $Line) { return "" }
  return [regex]::Replace($Line, "\b[0-9a-fA-F]{32}\b", "<redacted>")
}

function Read-Appended([string]$Path, [long]$Offset) {
  $stream = [System.IO.File]::Open(
    $Path,
    [System.IO.FileMode]::Open,
    [System.IO.FileAccess]::Read,
    [System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete)
  try {
    if ($Offset -gt $stream.Length) { $Offset = 0 }
    $stream.Position = $Offset
    $reader = New-Object System.IO.StreamReader($stream)
    try {
      return $reader.ReadToEnd()
    } finally {
      $reader.Dispose()
    }
  } finally {
    $stream.Dispose()
  }
}

function Test-OcrWorkerCommandLine([string]$CommandLine) {
  if ([string]::IsNullOrWhiteSpace($CommandLine)) { return $false }
  return [regex]::IsMatch($CommandLine, '(^|[\s"])--ocr-worker(?=$|[\s"])')
}

$started = Get-Date
$notBefore = $started.AddSeconds(-3)
$target = $null
$selectionMode = "automatic newest OCR worker"
if ($TargetProcessId -gt 0) {
  $selectionMode = "explicit PID"
  $process = Get-CimInstance Win32_Process `
    -Filter "ProcessId = $TargetProcessId" -ErrorAction SilentlyContinue
  if ($null -eq $process) { throw "no running process with PID $TargetProcessId" }
  if ($process.Name -ne "LestangPdfEditor.exe") {
    throw "PID $TargetProcessId is $($process.Name), not LestangPdfEditor.exe"
  }
  if (-not (Test-OcrWorkerCommandLine ([string]$process.CommandLine))) {
    throw "PID $TargetProcessId is not an OCR worker; --ocr-worker is missing or unavailable"
  }
  $target = [pscustomobject]@{
    ProcessId = [int]$process.ProcessId
    ExecutablePath = [string]$process.ExecutablePath
    CreationDate = $process.CreationDate
  }
} else {
  Write-Host "Watching for a new confined OCR worker. Start run.ps1 now."
  $deadline = $started.AddSeconds($TimeoutSeconds)
  while ($null -eq $target -and (Get-Date) -lt $deadline) {
    $candidates = @(Get-CimInstance Win32_Process `
      -Filter "Name = 'LestangPdfEditor.exe'" -ErrorAction SilentlyContinue |
      Where-Object {
        $_.ExecutablePath -and
        $_.ExecutablePath -like "*\AC\bundle-*" -and
        (Test-OcrWorkerCommandLine ([string]$_.CommandLine)) -and
        ($IncludeExisting -or $_.CreationDate -ge $notBefore)
      } | Sort-Object CreationDate -Descending)
    if ($candidates.Count -gt 0) { $target = $candidates[0] }
    if ($null -eq $target) { Start-Sleep -Milliseconds 500 }
  }
}
if ($null -eq $target) {
  Write-Host "No new confined OCR worker appeared before the timeout."
  return
}

$targetPid = [int]$target.ProcessId
$exePath = [string]$target.ExecutablePath
$logPath = ""
if ($exePath -ne "") {
  $logPath = Join-Path (Split-Path -Parent $exePath) "design-debug.log"
}
if ($logPath -eq "") {
  throw "the executable path of PID $targetPid is unavailable; retry elevated"
}
Write-Host "OCR worker PID $targetPid found. Waiting for $QuietSeconds quiet seconds."

$offset = 0
$markerSeen = $false
$lastChange = Get-Date
$recent = ""
if (Test-Path -LiteralPath $logPath) {
  $initial = Get-Item -LiteralPath $logPath
  if ($TargetProcessId -eq 0 -and -not $IncludeExisting) {
    # Ignore markers left by an earlier worker in a reused bundle.
    $offset = $initial.Length
  } else {
    $lastChange = $initial.LastWriteTime
  }
}

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
$captured = $false
while (-not $captured -and (Get-Date) -lt $deadline) {
  $live = Get-Process -Id $targetPid -ErrorAction SilentlyContinue
  if ($null -eq $live) {
    Write-Host "Worker PID $targetPid exited before a quiet-period capture."
    return
  }

  if ($logPath -ne "" -and (Test-Path -LiteralPath $logPath)) {
    $item = Get-Item -LiteralPath $logPath
    if ($item.Length -lt $offset) {
      $offset = 0
      $markerSeen = $false
      $recent = ""
      $lastChange = Get-Date
    }
    if ($item.Length -gt $offset) {
      try {
        $appended = Read-Appended $logPath $offset
        $offset = $item.Length
        $lastChange = Get-Date
        $recent = ($recent + $appended)
        if ($recent.Length -gt 12000) {
          $recent = $recent.Substring($recent.Length - 12000)
        }
        if ($recent -match "ocr stage trace:|ocr rec begin:|ocr rec trace:") {
          $markerSeen = $true
        }
      } catch {
        # A concurrent append can make a read fail; the next pass retries.
      }
    }
  }

  $quiet = ((Get-Date) - $lastChange).TotalSeconds
  if ($markerSeen -and $quiet -ge $QuietSeconds) {
    $captured = $true
  } else {
    Start-Sleep -Milliseconds 500
  }
}

if (-not $captured) {
  Write-Host "No OCR marker followed by a quiet period appeared before the timeout."
  return
}

# MiniDumpNormal already contains thread stacks and the module list. These
# flags add data segments, private read/write memory, memory region information
# and thread details without requesting every page of the process.
$dumpType = 0x00000001 -bor 0x00000200 -bor 0x00000800 -bor 0x00001000
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$dumpPath = Join-Path $OutDir "ocr-hang-pid-$targetPid-$stamp.dmp"
$reportPath = Join-Path $OutDir "ocr-hang-pid-$targetPid-$stamp.txt"

$errorCode = -1
$dumpOk = $false
$cpu = "unavailable"
$memory = "unavailable"
$threads = "unavailable"
try {
  $live = Get-Process -Id $targetPid -ErrorAction SilentlyContinue
  if ($null -ne $live) {
    $cpu = "$($live.TotalProcessorTime.TotalSeconds)"
    $memory = "$($live.PrivateMemorySize64)"
    $threads = "$($live.Threads.Count)"
  }
} catch {
  # The worker can exit between the quiet check and the metadata read.
}
try {
  $dumpOk = [LestangOcrDiag.HangDumpNative]::Capture(
    [uint32]$targetPid, $dumpPath, [uint32]$dumpType, [ref]$errorCode)
} catch {
  $compileError = $_.Exception.Message
}

$lines = @()
$lines += "OCR hang capture $(Get-Date -Format o)"
$lines += "PID: $targetPid"
$lines += "Role: OCR worker (--ocr-worker)"
$lines += "Selection: $selectionMode"
$lines += "Executable: $exePath"
$lines += "Process started: $(Get-Date $target.CreationDate -Format o)"
$lines += "Log: $logPath"
$lines += "Quiet seconds requested: $QuietSeconds"
$lines += "Quiet seconds observed: $([math]::Round($quiet, 3))"
$lines += "CPU seconds: $cpu"
$lines += "Private bytes: $memory"
$lines += "Threads: $threads"
$lines += "Dump type flags: 0x$($dumpType.ToString('X8'))"
$lines += "Dump: $dumpPath"
$lines += "Dump succeeded: $dumpOk"
$lines += "Win32 error: $errorCode"
if ($compileError) { $lines += "Helper invoke error: $compileError" }
if (Test-Path -LiteralPath $dumpPath) {
  $dump = Get-Item -LiteralPath $dumpPath
  $lines += "Dump bytes: $($dump.Length)"
}
$symbolInputs = @(
  (Join-Path (Get-Location) "windows\flutter\ephemeral\flutter_windows.dll.pdb"),
  (Join-Path (Get-Location) "build\windows\x64\runner\Debug\LestangPdfEditor.pdb")
)
foreach ($symbol in $symbolInputs) {
  if (Test-Path -LiteralPath $symbol) {
    $item = Get-Item -LiteralPath $symbol
    $lines += "Symbol input: $($item.FullName) bytes=$($item.Length)"
  } else {
    $lines += "Symbol input MISSING: $symbol"
  }
}
$lines += "The script calls no suspend or kill API; no probe was relaunched."
$lines | ForEach-Object { Protect-Line ([string]$_) } |
  Set-Content -LiteralPath $reportPath -Encoding UTF8

Write-Host "Wrote $reportPath"
if ($dumpOk) {
  Write-Host "Wrote $dumpPath"
} else {
  Write-Host "Dump failed with Win32 error $errorCode. See $reportPath"
}
