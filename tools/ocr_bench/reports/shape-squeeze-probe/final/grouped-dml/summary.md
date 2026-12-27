# Shape/Squeeze grouped DML validation

Diagnostic only. Synthetic inputs are used; no real document or OCR text is processed.

- Generated UTC: 2026-12-27T13:14:57.7901707Z
- Probe: C:\Users\olivl\projects\lestang-outils\build\winml-probe\Release\pdf_ocr_winml_probe.exe
- GPU EP index: 1
- Input height: 48
- Widths: 320, 640
- Original SHA-256: 3d994c22285b8dba95d3e92add80191640054e92c316bb04b6b303a562947743
- Squeeze SHA-256: 817de73338c6ac01ec8e6731863969a16f42fdbdb4eeb77417afa6f8d4e8f5d7

| Case | Width | Exit | DML / total | CPU assigned | Target CPU nodes | Squeeze diagnostic EP | Output | Status |
| --- | ---: | ---: | ---: | ---: | --- | --- | --- | --- |
| original_fp16_w320 | 320 | 0 | 287 / 289 | 2 | Slice.2, Concat.2 | - | 1x40x18710 | ok |
| original_fp16_w640 | 640 | 0 | 287 / 289 | 2 | Slice.2, Concat.2 | - | 1x80x18710 | ok |
| squeeze_fp16_w320 | 320 | 0 | 286 / 286 | 0 | - | DmlExecutionProvider | 1x40x18710 | ok |
| squeeze_fp16_w640 | 640 | 0 | 286 / 286 | 0 | - | DmlExecutionProvider | 1x80x18710 | ok |

## CPU node details

### original_fp16_w320

- Slice.2(Slice)
- Concat.2(Concat)

### original_fp16_w640

- Slice.2(Slice)
- Concat.2(Concat)

### squeeze_fp16_w320

- None reported.

### squeeze_fp16_w640

- None reported.

Squeeze cases fail if any CPU EP assignment is reported or if Squeeze.diagnostic is not assigned to DML.
