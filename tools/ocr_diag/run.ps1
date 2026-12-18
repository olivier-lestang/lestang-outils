# The harness of the OCR measure ( lot 476 ). One command renders the
# pages of one or several documents, asks the real models of a confined
# worker at the caps you name, reads the text layer of the same pages
# and writes one line of JSONL per ( document, page, cap ) next to the
# built executable. The app is never clicked: the probe of
# lib/pdf_editor/ocr/ocr_probe.dart runs at the boot and ends the
# process.
#
# Run from the root of the repo:
#
#   .\tools\ocr_diag\run.ps1 -Doc "$HOME\Downloads\invoice.pdf"
#   .\tools\ocr_diag\run.ps1 -Doc "a.pdf", "b.pdf" -Pages 1,2
#   .\tools\ocr_diag\run.ps1 -Doc "...\scan.pdf" -Caps 1568
#   .\tools\ocr_diag\run.ps1 -Doc "a.pdf", "b.pdf" -Pages 1 -Caps 1568,2496
#
# The two lists take their commas with or without quotes: PowerShell reads
# -Caps 1568,2496 as an array of two strings, the script joins it back into
# the one comma list the probe parses itself.
#
# Every document of the SAME run lands in the SAME report, so two
# documents never erase each other ( the lot 476 lost the invoice that
# way: the second run reset the file of the first ).
#
# The JSONL lands in build\windows\x64\runner\Debug\ocr-probe.jsonl and
# the script prints the count of every family of the diagnostic.

param(
  [Parameter(Mandatory = $true)][string[]]$Doc,
  # the two lists take a comma list NATURALLY: PowerShell parses
  # -Caps 1568,2496 as an array of two strings, and a plain [string]
  # parameter then fails to convert it ( "Impossible de convertir la
  # valeur en type System.String", the run of the 18/12 at 21h10 ).
  # Both spellings reach the probe the same way, quoted or not.
  [string[]]$Pages = @("1"),
  [string[]]$Caps = @("1568", "4000"),
  # 0 ( the default ) walks the policy of the lot 479: every page renders
  # at the scale of its own size, the 300 dpi of the reference raised to
  # the 736 of the short side and capped by the 4000 of the long one.
  # Any other value PINS the dpi of every page, the measure of the old
  # frozen 300 ( -Dpi 300 ) and of a 150 or 600 dpi render stay open.
  [int]$Dpi = 0,
  [string]$Pack = "",
  [string]$Out = "",
  [switch]$NoBuild,
  # Off by default. Writes cheap design-debug.log markers per crop:
  # box, recW, code, steps, classes, attempt and fallback, without SHA-256.
  [switch]$TraceRec,
  # Additionally hashes the exact normalized CHW bytes and implies TraceRec.
  # This second opt-in can slow the run and adds memory pressure.
  [switch]$TraceRecHash
)

$pagesText = ($Pages -join ",")
$capsText = ($Caps -join ",")

$ErrorActionPreference = "Stop"
if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo ( pubspec.yaml not found )"
}
$docs = @()
foreach ($d in $Doc) {
  if (-not (Test-Path $d)) { throw "the document $d does not exist" }
  $docs += (Resolve-Path $d).Path
}
if ($Out -eq "") {
  $Out = "build/windows/x64/runner/Debug/ocr-probe.jsonl"
}
if (Test-Path $Out) { Remove-Item -Force $Out }

$env:OCR_PROBE_PAGES = $pagesText
$env:OCR_PROBE_CAPS = $capsText
if ($Dpi -gt 0) { $env:OCR_PROBE_DPI = "$Dpi" } else { Remove-Item Env:OCR_PROBE_DPI -ErrorAction SilentlyContinue }
$env:OCR_PROBE_OUT = (Join-Path (Get-Location) $Out)
if ($Pack -ne "") { $env:OCR_PROBE_PACK = $Pack } else { Remove-Item Env:OCR_PROBE_PACK -ErrorAction SilentlyContinue }
Remove-Item Env:OCR_TRACE_REC -ErrorAction SilentlyContinue
Remove-Item Env:OCR_TRACE_REC_HASH -ErrorAction SilentlyContinue
# Both trace variables are set only around each child, after a successful build.

# the debug build speaks the same assets and the same DLLs as the run
# of the editor, and it launches WITHOUT flutter run: no VM service, no
# hot reload keys, no terminal to read. The probe ends the process by
# itself, so the wait returns on its own.
if (-not $NoBuild) {
  & flutter build windows --debug
  if ($LASTEXITCODE -ne 0) { throw "the build failed" }
}
$exe = "build/windows/x64/runner/Debug/LestangPdfEditor.exe"
if (-not (Test-Path $exe)) { throw "no executable at $exe" }

$dpiText = if ($Dpi -gt 0) { "$Dpi" } else { "the policy ( ocr_raster.dart )" }
Write-Host ("==> pages {0}, caps {1}, dpi {2}" -f $pagesText, $capsText, $dpiText)
foreach ($d in $docs) {
  Write-Host ("==> {0}" -f $d)
  $env:OCR_PROBE_DOC = $d
  if ($TraceRec -or $TraceRecHash) { $env:OCR_TRACE_REC = "1" } else { Remove-Item Env:OCR_TRACE_REC -ErrorAction SilentlyContinue }
  if ($TraceRecHash) { $env:OCR_TRACE_REC_HASH = "1" } else { Remove-Item Env:OCR_TRACE_REC_HASH -ErrorAction SilentlyContinue }
  try {
    $proc = Start-Process -FilePath (Resolve-Path $exe).Path -PassThru -Wait
  } finally {
    Remove-Item Env:OCR_TRACE_REC -ErrorAction SilentlyContinue
    Remove-Item Env:OCR_TRACE_REC_HASH -ErrorAction SilentlyContinue
  }
  Write-Host ("    the probe left with the code {0}" -f $proc.ExitCode)
}
$report = $env:OCR_PROBE_OUT
Remove-Item Env:OCR_PROBE_DOC, Env:OCR_PROBE_PAGES, Env:OCR_PROBE_CAPS, Env:OCR_PROBE_DPI, Env:OCR_PROBE_OUT -ErrorAction SilentlyContinue
Remove-Item Env:OCR_TRACE_REC, Env:OCR_TRACE_REC_HASH -ErrorAction SilentlyContinue

if (-not (Test-Path $report)) {
  throw "the probe wrote no report: $report ( read the lines above )"
}

Write-Host ""
Write-Host ("==> {0}" -f $report)
$lines = Get-Content $report | Where-Object { $_.Trim() -ne "" }
foreach ($line in $lines) {
  $r = $line | ConvertFrom-Json
  $c = $r.counts
  $name = [System.IO.Path]::GetFileName($r.doc)
  Write-Host ("{0} page {1} cap {2}: {3} boxes, {4} words for {5} in the layer" -f `
      $name, $r.page, $r.cap, $r.boxes, $r.tokens, $r.layerTokens)
  Write-Host ("    read {0}, missed {1}, empty {2}, merged {3}, misread {4}, spurious {5}, {6} ms" -f `
      $c.read, $c.missed, $c.empty, $c.merged, $c.misread, $r.spurious, $r.millis)
  # Paddle never drops a crop ( text_rec_score_thresh 0.0 ), we drop the
  # doubting heads at the floor below: the count says what that costs
  Write-Host ("    mean score {0:N3}, {1} of {2} boxes under our floor {3}, which Paddle keeps" -f `
      $r.score.mean, $r.below, $r.boxes, $r.floor)
  if ($null -ne $r.note) { Write-Host ("    note: {0}" -f $r.note) }
  # the first lost words, the ones the next lot must explain: the family,
  # the word of the PDF, what the head answered and its score
  $lost = @($r.hits | Where-Object { $_.family -ne "read" })
  foreach ($h in ($lost | Select-Object -First 12)) {
    Write-Host ("      {0,-8} {1} <- '{2}' {3:N2}" -f `
        $h.family, $h.text, $h.answer, $h.score)
  }
  if ($lost.Count -gt 12) { Write-Host ("      ... {0} more in the file" -f ($lost.Count - 12)) }
}
Write-Host ""
Write-Host "the raw answer, the layer and the verdict of every word are in the file"
