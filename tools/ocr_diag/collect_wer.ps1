# Collect the native crash evidence after an OCR worker abort.
# Run from the repository root after closing the CRT dialog with Abort.
# This script does not build, relaunch the probe, change WER settings or
# delete files. It writes one redacted text report next to the Debug exe.

param(
  [int]$Minutes = 180,
  [string]$Out = "",
  [string]$ReportId = ""
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo ( pubspec.yaml not found )"
}
if ($Minutes -le 0) { throw "Minutes must be positive" }

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
if ($Out -eq "") {
  $Out = "build/windows/x64/runner/Debug/ocr-wer-$stamp.txt"
}
if (-not [System.IO.Path]::IsPathRooted($Out)) {
  $Out = Join-Path (Get-Location) $Out
}
$parent = Split-Path -Parent $Out
if (-not (Test-Path -LiteralPath $parent)) {
  New-Item -ItemType Directory -Path $parent -Force | Out-Null
}

# Worker session tokens are 32 hexadecimal characters. No token may be
# persisted in this report, including a command line copied by WER.
function Protect-Line([string]$Line) {
  if ($null -eq $Line) { return "" }
  return [regex]::Replace($Line, "\b[0-9a-fA-F]{32}\b", "<redacted>")
}

$lines = @()
$lines += "OCR WER collection $(Get-Date -Format o)"
$lines += "Window minutes: $Minutes"
$lines += "Report ID filter: $(if ($ReportId -eq '') { '<none>' } else { $ReportId })"
$lines += ""

$start = (Get-Date).AddMinutes(-$Minutes)
$events = @()
try {
  $events = @(Get-WinEvent -FilterHashtable @{
    LogName = "Application"
    Id = @(1000, 1001)
    StartTime = $start
  } -ErrorAction SilentlyContinue | Where-Object {
    $_.Message -match "LestangPdfEditor|flutter_windows|onnxruntime|3221226505|C0000409|c0000409|abort"
  } | Sort-Object TimeCreated -Descending)
} catch {
  $lines += "Event query failed: $($_.Exception.Message)"
}

$lines += "APPLICATION EVENTS: $($events.Count)"
foreach ($e in $events) {
  $lines += ""
  $lines += "----- $(Get-Date $e.TimeCreated -Format o) id=$($e.Id) record=$($e.RecordId) -----"
  $lines += Protect-Line ($e.Message | Out-String -Width 240)
}

$lines += ""
$lines += "LOCAL DUMP CONFIGURATION"
$dumpKeys = @(
  "HKCU:\Software\Microsoft\Windows\Windows Error Reporting\LocalDumps",
  "HKCU:\Software\Microsoft\Windows\Windows Error Reporting\LocalDumps\LestangPdfEditor.exe"
)
foreach ($key in $dumpKeys) {
  try {
    $p = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
    if ($null -ne $p) {
      $lines += "$key"
      $lines += Protect-Line ($p | Select-Object DumpFolder, DumpType, DumpCount, CustomDumpFlags | Out-String -Width 240)
    }
  } catch {
    $lines += "$key : $($_.Exception.Message)"
  }
}

$lines += ""
$lines += "RECENT CRASH FILES"
$roots = @(
  (Join-Path $env:LOCALAPPDATA "CrashDumps"),
  (Join-Path $env:LOCALAPPDATA "Microsoft\Windows\WER\ReportArchive"),
  (Join-Path $env:LOCALAPPDATA "Microsoft\Windows\WER\ReportQueue"),
  (Join-Path $env:PROGRAMDATA "Microsoft\Windows\WER\ReportArchive"),
  (Join-Path $env:PROGRAMDATA "Microsoft\Windows\WER\ReportQueue"),
  (Join-Path (Get-Location) "build\windows\x64\runner\Debug")
)
$files = @()
foreach ($root in $roots) {
  if (-not (Test-Path -LiteralPath $root)) { continue }
  try {
    $files += @(Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
      $_.LastWriteTime -ge $start -and
      $_.Extension -in ".dmp", ".hdmp", ".mdmp", ".wer" -and
      ($_.FullName -match "LestangPdfEditor|lestangoutils" -or
        ($ReportId -ne "" -and $_.FullName.Contains($ReportId)))
    })
  } catch {
    $lines += "File query failed for ${root}: $($_.Exception.Message)"
  }
}
$files = @($files | Sort-Object FullName -Unique | Sort-Object LastWriteTime -Descending | Select-Object -First 60)
$lines += "File count: $($files.Count)"
foreach ($f in $files) {
  $lines += "$(Get-Date $f.LastWriteTime -Format o) $($f.Length) $($f.FullName)"
}

# Report.wer is found by name above. Read only crash metadata keys, never a
# whole report or an unrelated file, and redact every line before storage.
$lines += ""
$lines += "WER REPORT METADATA"
$reportFiles = @($files | Where-Object { $_.Name -eq "Report.wer" } | Select-Object -First 8)
foreach ($f in $reportFiles) {
  $lines += "----- $($f.FullName) -----"
  try {
    $metadata = Get-Content -LiteralPath $f.FullName -ErrorAction SilentlyContinue | Where-Object {
      $_ -match "^\s*(AppName|AppPath|ReportIdentifier|ExceptionCode|ExceptionOffset|FaultModuleName|FaultModulePath|DumpFile|DumpFilePath|FriendlyEventName|TargetAppId|TargetAppVer)="
    } | Select-Object -First 50
    foreach ($line in $metadata) { $lines += Protect-Line $line }
  } catch {
    $lines += "Metadata query failed: $($_.Exception.Message)"
  }
}

$lines += ""
$lines += "SYMBOLIZATION INPUTS"
$pdb = Join-Path (Get-Location) "windows\flutter\ephemeral\flutter_windows.dll.pdb"
$dll = Join-Path (Get-Location) "windows\flutter\ephemeral\flutter_windows.dll"
foreach ($f in @($dll, $pdb)) {
  if (Test-Path -LiteralPath $f) {
    $item = Get-Item -LiteralPath $f
    $lines += "$($item.FullName) size=$($item.Length) mtime=$(Get-Date $item.LastWriteTime -Format o)"
  } else {
    $lines += "$f MISSING"
  }
}
$cdb = Get-Command cdb -ErrorAction SilentlyContinue

if ($null -ne $cdb) {
  $lines += "cdb: $($cdb.Source)"
} else {
  $kitCdb = "C:\Program Files (x86)\Windows Kits\10\Debuggers\x64\cdb.exe"
  if (Test-Path -LiteralPath $kitCdb) {
    $lines += "cdb: $kitCdb"
  } else {
    $lines += "cdb: NOT FOUND on PATH or at $kitCdb"
  }
}

$redacted = @($lines | ForEach-Object { Protect-Line ([string]$_) })
$redacted | Set-Content -LiteralPath $Out -Encoding UTF8
Write-Host "Wrote $Out"
Write-Host "Events: $($events.Count); crash files: $($files.Count). No probe was relaunched."
