# Lot 613 FP16 conversion and A/B control

## Method

Use ONNX Converter Common for this FP16 conversion:

```python
from onnxconverter_common.float16 import convert_float_to_float16

model_fp16 = convert_float_to_float16(model, keep_io_types=True)
```

`keep_io_types=True` keeps the graph inputs and outputs in FP32 while
converting internal tensors to FP16. This matches the current float C ABI
and the existing `ppocrv6_small_det_fp16.onnx` and
`ppocrv6_small_rec_fp16.onnx` assets.

PaddleSlim is not the tool for this FP16 A/B. It belongs to Paddle
quantization workflows such as INT8 post-training quantization or
quantization-aware training. A plain FP16 conversion does not need
calibration samples; mixed-precision validation with real samples is a
separate accuracy gate.

## Diagnostic variants

The benchmark A/B uses three configurations:

| Configuration | Models | Boundary types |
| --- | --- | --- |
| `winml-cpu-fp32` | existing FP32 det/rec | FP32 |
| `winml-gpu-fp16-io32` | existing `_fp16.onnx` det/rec | FP32 |
| `winml-gpu-fp16-io16` | new `_fp16_io16.onnx` det/rec | FP16 |

The third row is the explicit **without the correct boundary method**
control. It is not a claim that the existing FP16 assets are wrong. The
control files must be new diagnostic assets; the existing assets and the
production pins are not replaced.

## Convert without overwriting assets

Install the pinned converter versions used by the diagnostic CI:

```powershell
python -m pip install onnx==1.19.0 onnxconverter-common==1.16.0
```

Generate both variants in a temporary directory:

```powershell
$out = Join-Path $env:TEMP 'ocr-fp16-variants'
New-Item -ItemType Directory -Force -Path $out | Out-Null

python tools/ocr_bench/convert_fp16.py `
  assets/ocr/ppocrv6_small_det.onnx `
  (Join-Path $out 'ppocrv6_small_det_fp16.onnx') `
  --io-types fp32 --report (Join-Path $out 'det_fp32_io.json')

python tools/ocr_bench/convert_fp16.py `
  assets/ocr/ppocrv6_small_det.onnx `
  (Join-Path $out 'ppocrv6_small_det_fp16_io16.onnx') `
  --io-types fp16 --report (Join-Path $out 'det_fp16_io.json')

python tools/ocr_bench/convert_fp16.py `
  assets/ocr/ppocrv6_small_rec.onnx `
  (Join-Path $out 'ppocrv6_small_rec_fp16.onnx') `
  --io-types fp32 --report (Join-Path $out 'rec_fp32_io.json')

python tools/ocr_bench/convert_fp16.py `
  assets/ocr/ppocrv6_small_rec.onnx `
  (Join-Path $out 'ppocrv6_small_rec_fp16_io16.onnx') `
  --io-types fp16 --report (Join-Path $out 'rec_fp16_io.json')
```

The script refuses to overwrite an existing output unless `--force` is
explicitly supplied. It checks the converted graph and fails if the
requested boundary types are not present. JSON reports contain sizes,
SHA-256 digests and the actual input/output element types, never OCR text.

To inspect an existing model without converting it:

```powershell
python tools/ocr_bench/convert_fp16.py `
  assets/ocr/ppocrv6_small_det_fp16.onnx `
  --inspect-only --expect-io-types fp32 `
  --report (Join-Path $out 'existing_det_fp32_io.json')
```

## Run the three configurations

The A/B uses two benchmark invocations with the same CPU FP32 reference.
The GPU variant is selected with `-GpuVariant` (default `io32`):

```powershell
.\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDevice 1 -GpuVariant io32
.\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDevice 1 -GpuVariant io16 -NoBuild
```

OCR_BENCH_GPU_VARIANT selects the diagnostic GPU assets in the confined
worker. io32 keeps the existing FP32-I/O assets and behavior. io16 selects
the committed FP16-I/O control models. The native benchmark bridge converts
float inputs to the graph FP16 boundary and FP16 outputs back to float only
for this diagnostic variant. Reports label the hypothesis `gpu_fp16_io32` or
`gpu_fp16_io16`, and benchmark provider JSON includes the graph I/O element
types.

## CI artifact

The `winml-probe` workflow generates the four diagnostic models and their
JSON reports in the `ocr-fp16-variants` artifact. The artifact is for the
A/B investigation only. Downloading or inspecting it does not pin, activate
or deploy an FP16 model.

## Validation gates

No latency, GPU acceleration, Paddle parity, OCR accuracy or AppContainer
compatibility is claimed by this conversion step. The real-page benchmark
still needs the FP16-I/O benchmark bridge, real PDF samples, provider
checks and the existing validation gates. Production remains CPU-only.

References:

- [ONNX Runtime FP16 and mixed precision models](https://onnxruntime.ai/docs/performance/model-optimizations/float16.html)
- [onnxconverter-common on PyPI](https://pypi.org/project/onnxconverter-common/)
