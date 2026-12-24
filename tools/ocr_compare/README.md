# OCR colour/gray comparison

This diagnostic runs on the Windows desktop build. It compares three roads on
the same rendered page:

- `rgb`: the decoded colour page;
- `gray140`: Rec.601 luma quantized on 140 evenly spaced values from 0 to 255,
  duplicated on the three RGB channels required by the native interfaces;
- `threshold140`: luma strictly below 140 becomes black (0), every other pixel
  becomes white (255), again duplicated on the three channels.

For each variant the confined worker runs Deskew, recognition and the inverse
word transform without writing an intermediate JPEG or raw RGB sidecar. The
parent then writes a **new** PDF per variant with an invisible PDF text layer
(render mode 3). The source PDF is read only and is never overwritten.

## Run

From the repository root on Windows:

```powershell
.\tools\ocr_compare\run.ps1 -Doc "$HOME\Downloads\invoice.pdf" -Pages 1
.\tools\ocr_compare\run.ps1 -Doc "a.pdf", "b.pdf" -Pages 1,2 -Dpi 300
.\tools\ocr_compare\run.ps1 -Doc "scan.pdf" -NoBuild
```

The script builds the debug Windows executable unless `-NoBuild` is supplied.
It creates a new timestamped folder below
`build/windows/x64/runner/Debug/ocr-compare` by default. Use `-OutDir` to choose
another destination.

## Reports

Each document gets an `ocr-compare.jsonl` file and a `pdf` folder containing
`rgb`, `gray140` and `threshold140` PDFs when text was recognized.

The JSON report contains, per page and variant:

- recognized text and word counts;
- wall-clock `totalMs`, `deskewMs` and `ocrMs` durations (`totalMs` covers
  Deskew, recognition and word reprojection, not the color conversion);
- worker RSS after decode, conversion, Deskew, recognition and at the end of
  each variant, plus process peak RSS in bytes (`decodeRssBytes`,
  `conversionRssBytes`, `deskewRssBytes`, `ocrRssBytes`, `endRssBytes`);
- the input sidecar size and deletion flag;
- `intermediateSidecarWrites` and `intermediateSidecarReads`, both zero by
  construction for this in-memory comparison path (they are code-path counters,
  not operating-system I/O counters).

The PowerShell script additionally reads the main process CPU time and peak
working set after the probe exits. The confined OCR worker is a separate
process: its CPU is not included in that main-process value. None of these
values is a GPU measurement or a per-stage CPU-time measurement. The ordinary `recognize` and `realign` paths
still use JPEG sidecars; this diagnostic is intended to show what an in-memory
Deskew-to-OCR road would save, not to change the application default.

## Limits

The stamped layer uses the base Helvetica font with Windows-1252 encoding.
Words containing characters outside that encoding are skipped in the stamped
PDF and counted in `skippedWinAnsiWords` and `unsupportedCharacters`; the full
recognized text remains in the JSON report. Word boxes are axis-aligned in the
page display frame. Rotated pages and non-zero CropBox origins follow the same
inverse-turn rules as the editor annotations.

No test result is produced by editing these files alone: run the PowerShell
command on the Windows machine to build and measure the real models.
