# Real-PDF Squeeze worker benchmark

Diagnostic only. Production remains CPU-only; no model is pinned and Paddle parity is not run.
The private word-differences.json file was not read.

- Focused test exit: skipped
- Launcher exit: 0
- Process exit: 0
- Reference: C:\Users\olivl\projects\lestang-outils\build\windows\x64\runner\Release\ocr-bench\20261227-123802-6a4e0f01\doc1\metrics.json
- Squeeze metrics: C:\Users\olivl\projects\lestang-outils\tools\ocr_bench\reports\shape-squeeze-probe\final\worker-squeeze\runs\20261227-141500-af0e879c\doc1\metrics.json
- Comparison basis: separate runs with the same PDF, page, and settings.

| Metric | io32 reference | Squeeze |
| --- | ---: | ---: |
| CPU median latency (ms) | 2635 | 2643.5 |
| GPU median latency (ms) | 1197 | 1216 |
| CPU median RSS (bytes) | 1356824576 | 1357987840 |
| GPU median RSS (bytes) | 1379459072 | 1357977600 |
| Recognition DML / total | 287 / 289 | 286 / 286 |
| Recognition CPU nodes | 2 | 0 |
| GPU fallback | partial_cpu | none |
| Different words vs CPU FP32 | 5 | 5 |
| CER vs CPU FP32 | 0.00437397484964461 | 0.00437397484964461 |

- Fallback removed: True
- OCR exact against CPU FP32: False
- VRAM scope/attribution: adapter_wide/not_per_process
- VRAM is adapter-wide, not a per-process allocation measurement.

