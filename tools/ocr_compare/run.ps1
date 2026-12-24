# Diagnostic comparison of RGB, 140-level gray and threshold-140 OCR.
# Run from the root of the repository on Windows:
#
#   .\tools\ocr_compare\run.ps1 -Doc "$HOME\Downloads\invoice.pdf" -Pages 1
#   .\tools\ocr_compare\run.ps1 -Doc "a.pdf", "b.pdf" -Pages 1,2 -Dpi 300
#   .\tools\ocr_compare\run.ps1 -Doc "scan.pdf" -NoBuild
#
# The script creates a new timestamped folder below OutDir. It never
# overwrites the source PDF: each variant receives its own PDF with an
# invisible text layer. Stage durations in the JSONL are wall-clock
# durations; the script also reads the main process CPU and peak working set.
# The confined worker records its own RSS and the code-path sidecar counters.
# The main-process values are read after the probe exits, so a short-lived
# diagnostic never leaves a sampling loop behind. The child worker is separate.

param(
  [Parameter(Mandatory = $true)][string[]]$Doc,
  [string[]]$Pages = @("1"),
  [int]$Dpi = 0,
  [string]$Pack = "",
  [int]$Cap = 1568,
  [string]$OutDir = "build/windows/x64/runner/Debug/ocr-compare",
  [switch]$NoBuild
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo ( pubspec.yaml not found )"
}
$root = (Get-Location).Path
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
  & flutter build windows --debug
  if ($LASTEXITCODE -ne 0) { throw "the build failed" }
}
$exe = "build/windows/x64/runner/Debug/LestangPdfEditor.exe"
if (-not (Test-Path $exe)) { throw "no executable at $exe" }
$exePath = (Resolve-Path $exe).Path

Write-Host "==> comparison folder: $runDir"
for ($i = 0; $i -lt $docs.Count; $i++) {
  $d = $docs[$i]
  $docDir = Join-Path $runDir ("doc{0}" -f ($i + 1))
  $pdfDir = Join-Path $docDir "pdf"
  $report = Join-Path $docDir "ocr-compare.jsonl"
  New-Item -ItemType Directory -Force -Path $pdfDir | Out-Null
  $env:OCR_COMPARE_DOC = $d
  $env:OCR_COMPARE_PAGES = $pagesText
  $env:OCR_COMPARE_OUT = $report
  $env:OCR_COMPARE_PDF_DIR = $pdfDir
  $env:OCR_COMPARE_CAP = "$Cap"
  if ($Dpi -gt 0) { $env:OCR_COMPARE_DPI = "$Dpi" } else { Remove-Item Env:OCR_COMPARE_DPI -ErrorAction SilentlyContinue }
  if ($Pack -ne "") { $env:OCR_COMPARE_PACK = $Pack } else { Remove-Item Env:OCR_COMPARE_PACK -ErrorAction SilentlyContinue }
  Write-Host "==> $d"
  try {
    $proc = Start-Process -FilePath $exePath -PassThru -Wait
    $cpuMs = $proc.TotalProcessorTime.TotalMilliseconds
    $peakWorkingSet = [double]$proc.PeakWorkingSet64
    $exitCode = $proc.ExitCode
  } finally {
    Remove-Item Env:OCR_COMPARE_DOC, Env:OCR_COMPARE_PAGES, Env:OCR_COMPARE_DPI, `
      Env:OCR_COMPARE_OUT, Env:OCR_COMPARE_PDF_DIR, Env:OCR_COMPARE_PACK, `
      Env:OCR_COMPARE_CAP -ErrorAction SilentlyContinue
  }
  Write-Host ("    exit {0}, main process CPU {1:N0} ms, peak working set {2:N1} MiB" -f `
      $exitCode, $cpuMs, ($peakWorkingSet / 1MB))
  if ($exitCode -ne 0) { Write-Host "    the probe refused the run; read its stderr and worker log" }
}

Write-Host ""
Write-Host "==> reports and PDF variants"
$reports = Get-ChildItem -Path $runDir -Filter "ocr-compare.jsonl" -Recurse
foreach ($reportFile in $reports) {
  Write-Host "-- $($reportFile.FullName)"
  $lines = Get-Content $reportFile.FullName | Where-Object { $_.Trim() -ne "" }
  foreach ($line in $lines) {
    $r = $line | ConvertFrom-Json
    if ($r.type -ne "page") { continue }
    $name = [System.IO.Path]::GetFileName($r.doc)
    if ($null -eq $r.variants) {
      if ($null -ne $r.notes -and $r.notes.Count -gt 0) { Write-Host "    notes: $($r.notes -join '; ')" }
      continue
    }
    foreach ($variantName in @("rgb", "gray140", "threshold140")) {
      $property = $r.variants.PSObject.Properties[$variantName]
      if ($null -eq $property) { continue }
      $v = $property.Value
      $m = $v.metrics
      $total = if ($null -ne $m) { $m.totalMs } else { 0 }
      $deskew = if ($null -ne $m) { $m.deskewMs } else { 0 }
      $ocr = if ($null -ne $m) { $m.ocrMs } else { 0 }
      $words = if ($null -ne $v.wordCount) { $v.wordCount } else { 0 }
      $kept = if ($null -ne $v.keptWordCount) { $v.keptWordCount } else { 0 }
      Write-Host ("{0} page {1} {2}: {3} words ({4} kept), total {5} ms, deskew {6} ms, OCR {7} ms" -f `
          $name, $r.page, $variantName, $words, $kept, $total, $deskew, $ocr)
      if ($null -ne $v.error) { Write-Host "    error: $($v.error)" }
      if ($null -ne $r.outputs) {
        $outputProperty = $r.outputs.PSObject.Properties[$variantName]
        if ($null -ne $outputProperty) { Write-Host "    PDF: $($outputProperty.Value)" }
      }
    }
    if ($null -ne $r.notes -and $r.notes.Count -gt 0) { Write-Host "    notes: $($r.notes -join '; ')" }
  }
}
Write-Host ""
Write-Host "The source PDFs were not modified. Stage times are wall-clock; see the JSONL for RSS and code-path sidecar counters."
