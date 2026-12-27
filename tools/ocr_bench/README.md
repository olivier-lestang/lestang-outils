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

The benchmark A/B keeps the original FP32/FP16 controls and adds an
explicit Squeeze graph diagnostic:

| Configuration | Models | Boundary types |
| --- | --- | --- |
| `winml-cpu-fp32` | existing FP32 det/rec | FP32 |
| `winml-gpu-fp16-io32` | existing `_fp16.onnx` det/rec | FP32 |
| `winml-gpu-fp16-io16` | new `_fp16_io16.onnx` det/rec | FP16 |
| `winml-gpu-fp16-squeeze` | copied Squeeze diagnostic rec model | FP32 |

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

## Run the benchmark configurations

The A/B uses two benchmark invocations with the same CPU FP32 reference.
The GPU variant is selected with `-GpuVariant` (default `io32`):

```powershell
.\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDevice 1 -GpuVariant io32
.\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDevice 1 -GpuVariant io16 -NoBuild
```

For the real-page Squeeze diagnostic, use the grouped script from the
repository root. It runs the focused test, builds Release, verifies the
model digest, runs one page, and writes an aggregate comparison without
reading `word-differences.json`:

```powershell
.\tools\ocr_bench\validate_shape_squeeze_worker.ps1
```

The direct launcher equivalent requires both `-GpuRecModel` and
`-GpuRecModelSha256` with `-GpuVariant squeeze`. The model is copied into
the confined worker workDir and verified again there; it is never added to
the production asset pins.

For the separate synthetic FP32 exact-equality check of the original and
Squeeze graphs, run `.\tools\ocr_bench\validate_shape_squeeze_ab.ps1`.
It uses the existing CPU probe at widths 320 and 640, writes no model outputs
or recognized text, and does not establish Paddle parity or OCR accuracy.

For one grouped diagnostic run, use
`.\tools\ocr_bench\validate_shape_squeeze_all.ps1`. It runs the synthetic
FP32 A/B check, the synthetic FP16 DML check, and the confined real-PDF
Squeeze benchmark, then writes a final summary under
`tools/ocr_bench/reports/shape-squeeze-probe/final`. Use `-NoBuild` and
`-SkipTests` only with an existing current build. Each child script and
`run.ps1` returns an explicit exit code so the grouped runner propagates
failures instead of reusing a stale native exit code. The grouped runner
never reads `word-differences.json`, changes production assets, or enables
model pinning or production activation. Paddle parity and real-PDF OCR
exactness remain separate gates.

If the EP catalog is hidden in the confined worker, select the DXGI target
explicitly with both values from the device probe:

```powershell
.\tools\ocr_bench\run.ps1 -Doc "a.pdf" -GpuDxgiAdapter 0 -GpuLuid "<decimal-LUID>" -NoBuild
```

The EP index is never reused as a DXGI index. Omitting both values when the
catalog is hidden is a fail-closed error, not an automatic adapter fallback.

The native detector clamps `-Cap` to the range 1568 through 4000. The launcher
warns and reports the effective cap when the requested value is outside that
range. Use `-Dpi` to reduce the rendered page instead of requesting a smaller
detector cap.

`-MemoryMb` is an optional benchmark-only Job Object memory override. Its
default value `0` keeps the native platform default. A positive value must be
between 64 and 65536 MiB and is passed only to the confined OCR worker started
by this benchmark. Production OCR callers keep their existing default. The
report records the requested value as `memoryMb` and the effective counters as
`jobMemory`.

With `-MemorySampling`, the launcher samples the main process and its direct
children while they are running. `memory-samples.jsonl` contains working-set
and peak observations in bytes (the WMI peak value in kilobytes is converted),
plus system RAM totals and availability. `process-metrics.jsonl` summarizes
the sampled process peaks and their source. Process-tree and RAM measurements
are not system-wide GPU memory counters.

The benchmark also reads the existing confined-worker Job Object counters
after each call. The page report contains `jobMemory` with the job memory
limit, peak job memory and system commit counters when the Windows channel
provides them. This is diagnostic only: the benchmark never changes the job
limit, and the report contains no recognized text.

Benchmark provider JSON also records `assignment_recorded=1` and the CPU node
names, domains and operator types in `det_cpu_node_details` and
`rec_cpu_node_details`. This identifies execution-provider fallback operators
for the current FP16 diagnostic and can be reused for a later INT8 diagnostic;
it does not change model conversion or production provider selection.

Each recorded GPU sample contains `vramBefore` and `vramAfter` snapshots from
`IDXGIAdapter3::QueryVideoMemoryInfo`, matched to the verified session LUID.
The report includes the calling process's local and non-local usage, budget,
available reservation and current reservation bytes. These values have
`scope=process_adapter_node`, `attribution=process` and a recorded process ID.
`nodeIndex` is a DXGI node index, not the adapter enumeration index; node 0 is
used only after D3D12 verifies one node. Multi-node or unknown-node devices
return unavailable rather than guessing. The page report exposes their summary
as `gpu.adapterVram`; the legacy `gpuMemoryBytes` and `gpuUtilizationPercent`
fields remain null, and `gpu-samples.jsonl` remains a separate system-wide
diagnostic.

OCR_BENCH_GPU_VARIANT selects the diagnostic GPU assets in the confined
worker. io32 keeps the existing FP32-I/O assets and behavior. io16 selects
the committed FP16-I/O control models. squeeze selects the explicitly copied
and digest-verified diagnostic recognition graph with the FP32-I/O detector.
The native benchmark bridge converts float inputs to the graph FP16 boundary
and FP16 outputs back to float only for these diagnostic variants. Reports
label the hypothesis `gpu_fp16_io32`, `gpu_fp16_io16`, or `gpu_fp16_squeeze`,
and benchmark provider JSON includes the graph I/O element types.

## CI artifact

The `winml-probe` workflow generates the four diagnostic models and their
JSON reports in the `ocr-fp16-variants` artifact. The artifact is for the
A/B investigation only. Downloading or inspecting it does not pin, activate
or deploy an FP16 model.

## Validation gates

No latency, GPU acceleration, Paddle parity, OCR accuracy or AppContainer
compatibility is claimed by this conversion step. The real-page benchmark
still needs the FP16-I/O benchmark bridge, real PDF samples, provider
checks and the existing validation gates. The default production path remains
CPU FP32; GPU FP16 is available only through the separate explicit
OCR_WINML_* opt-in documented in native/pdf_ocr/README.md.

References:

- [ONNX Runtime FP16 and mixed precision models](https://onnxruntime.ai/docs/performance/model-optimizations/float16.html)
- [onnxconverter-common on PyPI](https://pypi.org/project/onnxconverter-common/)
