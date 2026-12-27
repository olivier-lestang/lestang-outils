# Grouped Squeeze benchmark-only diagnostics

Diagnostic only. Production remains CPU-only; no model is pinned or activated.
The private word-differences.json file was not read.

| Diagnostic | Exit |
| --- | ---: |
| ab | 0 |
| dml | 0 |
| worker | 0 |

- All diagnostic cases ok: True
- Paddle parity: not_run
- OCR exact against CPU FP32: False
- Production activation allowed: false
- Latency comparison basis: separate_runs_same_pdf_page_and_settings

Paddle parity and real-PDF OCR exactness remain required before production activation.
