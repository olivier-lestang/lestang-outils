# native/pdf_ocr ( the OCR core, the lots 402 to 620 )

The C++ twin of the OCR pipeline: the detection prep, the band
splitter, the recognition prep, the argmax and the CTC decode,
then the deskew with its cache. The core never links
onnxruntime: the inference rides the two callbacks the host
passes, so the audit reads the whole pixel work line by line.

## Layout

    native/pdf_ocr/
      pdf_ocr_native.h / .cpp        the legacy core ( det, rec, CTC )
      pdf_ocr_ex.cpp                 the capacity-checked wrappers ( lot 497 )
      pdf_ocr_checked.h              the checked arithmetic
      pdf_ocr_deskew.cpp / .h        the angle estimate, the six-zone consensus ( lot 502 )
      pdf_ocr_deskew_cache.cpp       the single-resampling RGB cache, lanczos3 ( lot 523 )
      pdf_ocr_deskew_ex.cpp          the checked deskew exports
      pdf_ocr_smoke.cpp              the deterministic smoke, synthetic fakes
      pdf_ocr_deskew_smoke.cpp       the deskew smoke
      pdf_ocr_layout.h / .cpp        the PP-DocLayout-S geometry and bands plan ( lot 620 )
      pdf_ocr_layout_ex.cpp          the checked layout exports
      pdf_ocr_layout_smoke.cpp       the deterministic layout smoke

## Layout analysis ( lot 620 )

The layout core keeps the model inference behind `PdfoLayoutFn`, like the
detection and recognition callbacks. It owns the official 480 x 480 cubic
preprocessing, the raw box parsing, the uncovered-rectangle plan and the
point ownership. A degraded layout answers the whole page through the
default band method; small uncovered rectangles stay out of the OCR walk.
The pinned model and its yml config ride `assets/ocr/ppdoclayout_s.onnx`
and `assets/ocr/ppdoclayout_s.yml`. The Dart side only carries the
multi-input ONNX Runtime session and the asset pins. The standalone smoke
is compiled and run by the Linux and Windows CI bands. The production worker
wiring remains a validation gate for this lot.

## The deskew

The lower edge answers the angle. Lot 625 first searches the fast
central range [-5, +5] degrees; a boundary refusal or an unstable
estimate can fall back to [-15, -5] or [+5, +15], reusing the same
edge points. The shared +/-5 degree boundary is accepted by the outer
ranges, while +/-15 is the hard limit. Each zone rejects line-angle
outliers with a median/MAD strict-majority filter before the six zones
vote their inverse-variance consensus ( lot 502 ). The inclusive
+/-0.3 degree deadband is applied in the native consensus and in the
Dart worker, so no resampling is requested for a smaller correction.
The pixels ride ONE lanczos3 resampling ( lot 523, the LUT of six taps,
the window of the sinc ): the bilinear of the detector stays pinned to
the reference cv2 INTER_LINEAR ( the angle must not move ), only the
resampling of the cache gained the sharper window.

```mermaid
flowchart TD
    A["the RGB lines of the scan"] --> B["the lower edge, central [-5, +5] search"]
    B --> C{"central OK?"}
    C -- "boundary or unstable" --> B2["outer [-15, -5] or [+5, +15], same edge points"]
    B2 --> C2{"outer consensus OK?"}
    C -- "yes" --> D{"|angle| > 0.3 degree?"}
    C2 -- "yes" --> D
    C -- "no" --> Z["the honest refusal, no byte is built"]
    C2 -- "no" --> Z
    D -- "no" --> F["keep the original raster"]
    D -- "yes" --> E["deskewExpandedDimensions and one lanczos3 pass"]
    E --> F2["the deskewed RGB, the words ride the boxes transform"]
```

The exports walk `PDFO_EXPORT` and the `_ex` wrappers carry the
checked lengths ( lot 497 ): an untrusted length never reaches an
allocation. The CI compiles and runs the smoke with g++ and with
MSVC `cl /W4`, and proves the export table with dumpbin on every
push.



      pdf_ocr_winml_probe.cpp       the opt-in Windows ML device and session probe ( lot 613 )

## Windows ML probe ( lot 613 )

The probe lives in pdf_ocr_winml_probe.cpp and is built by the separate
windows/winml_probe CMake project. It is not linked into the application yet.
The probe enumerates EP devices once and can create a CPU session from a
supplied ONNX model. ADR 0020 records the deployment and validation limits.

## Windows ML native backend (lot 613)

The native backend lives in pdf_ocr_winml.h/.cpp. It creates both sessions
from verified ONNX bytes, runs the two inference callbacks and keeps output
tensors borrowed until the next inference or release. The default production
entry point remains CPU FP32.

A separate pdfo_winml_create_gpu_fp16 entry point implements the explicit
production GPU FP16 opt-in for the base OCR bundle. It uses the pinned FP16-
weight/FP32-I/O io32 graphs, so the float C ABI does not change. Activation
requires all of OCR_WINML=1, OCR_WINML_GPU_FP16=1,
OCR_WINML_GPU_DEVICE_INDEX, OCR_WINML_DXGI_ADAPTER and OCR_WINML_GPU_LUID.
The native entry point also checks the opt-in flags and device index, so a
direct C ABI caller cannot bypass them. The native bridge checks the requested
EP device when the catalog is visible, selects the explicit DXGI adapter,
verifies the DirectML queue LUID and
requires DML assignments in both graphs. The Dart bridge also requires the
reported DXGI adapter and canonical decimal LUID to match the requested
target exactly. Missing or contradictory settings are refused; there is no
automatic GPU fallback. Script packs currently
refuse this opt-in because their FP16 recognition models are not pinned.

The benchmark-only creation entry point also accepts FP16-I/O diagnostic
graphs: it converts float inputs to the graph FP16 boundary and FP16 outputs
back to float. The default production entry point still requires FP32 graph
I/O and never converts tensor elements. The GPU FP16 opt-in likewise keeps
FP32 graph I/O; io16 remains benchmark-only.
For a normal OCR smoke test, launch the Windows app with the five OCR_WINML_*
values above and run OCR on the base bundle. Do not substitute the benchmark
OCR_BENCH_* variables. The benchmark launcher's -MemoryMb option is a
benchmark-only Job Object override; it is not required or applied by ordinary
production OCR callers.

pdf_ocr_winml_backend_probe.cpp executes detection and recognition on
synthetic tensors; it is not the application OCR smoke test.

The Dart bridge is lib/pdf_editor/ocr/ocr_winml.dart. The worker selects
it only with OCR_WINML=1; the existing OcrOnnxRunner remains the default.
OCR_WINML=1 alone keeps the CPU WinML path. GPU FP16 requires the additional
explicit variables above and the dedicated openGpuFp16 bridge. A Windows
build opts into the backend with LESTANG_WINML_OCR=ON, CMake 3.21 or later
and the pinned Windows ML package in CMAKE_PREFIX_PATH. The default build
does not find or link the Windows ML package.

The device probe also accepts --provider gpu, --ep <name>, --device <index>
and --list-devices. It prints every EP device returned by GetEpDevices,
including multiple CPU, GPU and NPU entries, with hardware_kind and counts.
The index is the available device index printed by the probe. Automatic
GPU selection is logged as gpu_device_auto=1; use --device for a
reproducible benchmark. The benchmark GPU path never reuses an EP catalog
index as a DXGI adapter index. If the catalog is hidden, it refuses to guess
unless OCR_BENCH_DXGI_ADAPTER and OCR_BENCH_GPU_LUID are both supplied as an
explicit DXGI target. The API does not distinguish integrated, discrete
or external GPUs and does not prove physical CPU or NPU topology. NPU
inference is not implemented in this lot. The probe reports
gpu_unavailable, gpu_ep_required or gpu_fallback instead of claiming a
GPU speedup. When several GPUs share an EP name, ORT's session-input EP
lookup is ambiguous: the probe prints gpu_device_unverified=1 and
gpu_fallback=unknown, then exits 6 rather than guessing the adapter.
--dml-adapter-check verifies the LUID of a separate DirectML command queue;
it does not prove the adapter of a V2 session and does not run inference.
--dml-session-check requires --device and --model. It reuses that verified
legacy DirectML queue to create a real session and prints its input count.
--dml-inference-check additionally requires --input-width and --input-height.
It runs one zero-filled float inference, prints output shapes and EP graph
assignments, and exits 7 when no DmlExecutionProvider node is assigned.
It does not benchmark or validate the V2 production path. The legacy queue
is borrowed from SessionOptions in ORT 1.30.1 and must not be released
through a ComPtr.
The probe itself does not convert or pin an FP16 model. The application's
separate GPU FP16 opt-in uses the existing pinned io32 assets, but still
requires numerical, Paddle parity and OCR accuracy gates, plus validation
inside the existing AppContainer OCR worker.

## CPU/DML comparison (lot 613)

The --dml-compare-check diagnostic runs the same zero-filled synthetic input
on an explicit CPU session and the verified legacy DirectML session. It reports
output shapes, exact-different element counts, and maximum absolute/relative
differences. Without tolerances it is report-only. Supplying both --abs-tol
and --rel-tol enables a numerical gate and exits 8 on a mismatch. This does
not establish Paddle or OCR accuracy parity.

## CPU A/B model comparison (lot 613)

The --ab-compare-check diagnostic runs two FP32 ONNX models on the same
explicit CPU device with one deterministic synthetic input. Use --model for
the original model and --ab-model for the rewritten model. The probe checks
that both models have compatible input and output interfaces, runs both
models, and reuses the existing numerical comparison with zero tolerances.
It reports different element counts and maximum absolute/relative differences
without writing model outputs or recognized text.

The A/B mode requires --provider cpu, an explicit --device, both model paths,
and --input-width/--input-height. It is exclusive with the DML checks and
does not accept tolerance arguments: equality is exact. Exit code 0 means
that all outputs are exactly equal; exit code 8 means that differences were
found. This is a synthetic diagnostic, not Paddle parity, OCR accuracy
validation, benchmarking, or production model activation.

## FP16 and INT8 model probes (lot 613)

windows/winml_probe/test-model-variants.ps1 enumerates only *_fp16.onnx and
*_int8.onnx. It never selects an FP32 model for GPU execution. By default it
computes SHA-256 hashes and creates a CPU session for every variant. With
-Gpu it also runs --dml-inference-check on each requested device (defaults to
1 and 2), using 64x64 inputs for detection and 320x48 inputs for recognition.
It writes one log per run and a results.csv summary. -AllowFailures keeps the
hosted CI report non-blocking; omit it for a failing local gate.

The inference diagnostic accepts zero-filled float, float16, int8 and uint8
inputs. CPU/DML numerical comparison remains float-only. These are synthetic
diagnostics, not Paddle parity, OCR accuracy validation, benchmarking, model
pinning, production activation or AppContainer validation. The default
application backend remains CPU FP32; only the separate explicit GPU FP16
opt-in described above can select DML.

## Real-page benchmark (lot 613)

`tools/ocr_bench/run.ps1` runs the diagnostic from the repository root on
the Windows machine that owns the GPU. The default is a Release build; use
`-Configuration Debug` only for a smoke test. The WinML package root is
required for a build, for example `-WinMlRoot "$HOME\Downloads\winml-2.6.93"`.
Use `-NoBuild` with an existing build of the same configuration.

The launcher renders each selected page once and sends the same JPEG to the
confined OCR worker. The worker decodes it once and runs CPU FP32 and GPU FP16
on the same RGB buffer, with three warmups and ten interleaved measurements by
default. CPU device 0 and GPU device 1 are the defaults on the reference
machine; GPU device 2 is the AMD device in the earlier diagnostics. `-Pages 0`
selects every page. When a confined LowIL AppContainer hides catalog GPU
devices, the benchmark-only GPU path refuses to guess. Use
`-GpuDxgiAdapter <index> -GpuLuid <decimal-LUID>` together to select an
explicit DXGI target; the launcher sets the two corresponding environment
variables and the native bridge verifies the DirectML queue LUID. The EP
index is never reused as a DXGI index. The provider report records
`dxgi_adapter` and `gpu_device_source=dxgi_explicit` for this path. The default
production CPU provider and its model pins are not changed; the separate GPU
FP16 opt-in uses the OCR_WINML_* variables documented above, never the
OCR_BENCH_* variables.

The explicit `-GpuVariant squeeze` mode is a benchmark-only graph diagnostic.
It requires `-GpuRecModel` and `-GpuRecModelSha256`; the launcher verifies the
file before building, copies it into the confined worker's working folder, and
the worker verifies its size and SHA-256 again before loading it. The Squeeze
model is not added to `ocrAllPinnedFiles`, and ordinary OCR callers do not pass
the benchmark model argument. Use
`tools/ocr_bench/validate_shape_squeeze_worker.ps1` for the grouped build,
focused test, real-page run, and aggregate comparison. That script never reads
`word-differences.json`; keep that private file for a separate authorized review.

The launcher writes a timestamped report directory containing:

- `metrics.json`: durations, median/p95 latency, process CPU, RSS, provider and
  EP assignment diagnostics, word counts, exact word differences and CER. It
  does not contain recognized text. Benchmark provider JSON sets
  `assignment_recorded=1` and lists `det_cpu_node_details` and
  `rec_cpu_node_details` with node `name`, `domain` and `operatorType`, so CPU
  fallback operators are identifiable without changing the existing counts.
  Each recorded GPU sample contains `vramBefore` and `vramAfter` DXGI snapshots
  for the selected adapter LUID. Their `local` and `nonLocal` segments contain
  the calling process's usage, budget, available reservation and current
  reservation bytes. The scope is `process_adapter_node`, with
  `attribution=process` and the process ID recorded. `nodeIndex` is a DXGI
  node index, not the `EnumAdapters1` index; node 0 is used only when D3D12
  reports one node (`nodeIndexStatus=verified_single_node`). Multi-node or
  unknown-node devices return unavailable instead of guessing. The aggregate
  summary uses `unverified` when snapshot labels are missing or inconsistent.
  The legacy `gpuMemoryBytes` and `gpuUtilizationPercent` fields remain null;
  electrical power is `power_not_measured`.
- `word-differences.json`: only non-equal word operations, including the
  recognized words needed for review. Keep this file private; it is the only
  report that contains recognized text.
- `app.stdout.txt` and `app.stderr.txt`: the benchmark application's console
  output, captured separately for diagnosis. They contain status and error
  messages, not the recognized words; the private word operations remain only
  in `word-differences.json`.
- `process-metrics.jsonl`: main-process CPU time; with `-MemorySampling`, also
  sampled peaks for the main process and direct children, and the sample count.
- `memory-samples.jsonl`: with `-MemorySampling`, working-set observations for
  the main process and its direct children while they are running, plus system
  RAM totals and availability; never system-wide GPU memory. Process values
  are bytes: the WMI peak value in kilobytes is converted before reporting.
- `gpu-samples.jsonl`: optional Windows GPU counters requested with
  `-GpuSampling`. These counters are system-wide, not attributed to the OCR
  process, and are not merged into the per-configuration metrics. They can
  perturb a measurement, so sampling is off by default.

The CMake opt-in is `OCR_BENCH_WINML=1` with optional
`OCR_BENCH_WINML_ROOT`; the ordinary `LESTANG_WINML_OCR=ON` option remains
available for manual diagnostics. The default build does not find or link
Windows ML. `GetEpDevices` is called only at session creation or in a
diagnostic, never in an inference loop.

A real-PDF report is required before any conclusion about acceleration or
OCR accuracy. Paddle parity remains `not_run`, and AppContainer validation
remains a physical gate. The io32 FP16 assets are pinned only for the explicit
GPU opt-in and its benchmark; io16 and INT8 remain excluded from
`ocrAllPinnedFiles`. No parity, accuracy or default-GPU claim is made until
those gates pass.
