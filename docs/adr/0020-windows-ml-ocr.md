# ADR 0020: Windows ML OCR backend

## Status

Proposed (Lot 613 implementation in progress)

## Context

The OCR pipeline keeps its native C++ core in native/pdf_ocr. The current
application injects ONNX Runtime sessions through Dart callbacks. Windows
needs a real Windows ML path so that CPU FP32 and GPU FP16 can be measured
with the runtime that will ship in the application.

The first unit does not change the application, the model catalog or the
pinned models. It adds an opt-in native probe and records the deployment
constraints before the backend is connected.

## Decision

- Use the self-contained Microsoft.Windows.AI.MachineLearning NuGet package,
  pinned to version 2.6.93 for this probe. Its CMake package is consumed from
  build/cmake through CMAKE_PREFIX_PATH.
- Use the Windows ML ONNX Runtime C++ API in a separate C++20 target. The
  probe requires CMake 3.21 or later and Visual Studio 2022 or a compatible
  newer toolset.
- Keep CUDA, NHWC and TensorRT out of the critical path. CPU and DirectML
  compatibility paths are tested first when the GPU backend is added.
- FP32 remains the default reference. GPU FP16 is available only through an
  explicit opt-in with pinned io32 assets; it is not a default activation and
  does not claim Paddle parity or OCR accuracy before those gates pass.
  INT8 and FP16-I/O diagnostic graphs remain outside the production pins.
- GetEpDevices is called once during probe initialization, never in an
  inference loop.

## Probe

The probe enumerates every EP device returned by GetEpDevices and prints
its provider, vendor, hardware identifiers and hardware kind (CPU, GPU,
NPU or unknown). --list-devices exits after this diagnostic. --device
<index> selects an exact available device; automatic GPU selection is
logged explicitly. With --model it creates a session from the pinned
detection model and reports the EP devices selected for its inputs. A
missing CPU provider or a session failure is an explicit error. The API
does not distinguish integrated, discrete or external GPUs and does not
prove physical CPU or NPU topology.

When several GPU devices share an EP name, the
[ORT 1.30.1 GetEpDeviceForInputs implementation](https://raw.githubusercontent.com/microsoft/onnxruntime/v1.30.1/onnxruntime/core/session/inference_session.cc)
returns the first available device with that EP name; it does not identify
the physical adapter used by the session. In that case
the probe prints `gpu_device_verification=unavailable_shared_ep` and
`gpu_fallback=unknown`, then exits with code 6. It does not claim either GPU
acceleration or fallback from that ambiguous result.

The `--dml-adapter-check` diagnostic creates a separate DirectML command
queue for the requested DXGI adapter and compares its D3D12 adapter LUID with
the Windows ML metadata. It does not run inference and does not prove the
adapter of a session created through `AppendExecutionProvider_V2`.
`--dml-session-check` requires an explicit device and model, reuses that
verified legacy queue to create a real session, and prints its input count.
`--dml-inference-check` additionally requires explicit input dimensions. It
runs one synthetic inference, prints output shapes and EP graph assignments,
and exits 7 when no DML-assigned node is reported. The legacy queue is
borrowed from SessionOptions in ORT 1.30.1 and must not be released through
a ComPtr. Neither diagnostic benchmarks or validates the V2 production path.
The default production CPU/V2 entry point is not migrated. The later explicit
GPU FP16 opt-in is a separate C ABI decision: it uses the verified legacy DML
queue only when its own OCR_WINML_* target and LUID are supplied.

The workflow restores the pinned NuGet package on a Windows hosted runner,
builds the probe and creates a real CPU session. It does not claim GPU
availability or GPU acceleration.

## Consequences

- The application still defaults to its current ONNX Runtime path. The
  native WinML backend is compiled only with LESTANG_WINML_OCR=ON and is
  selected only with OCR_WINML=1; a missing backend is an explicit refusal.
  GPU FP16 additionally requires OCR_WINML_GPU_FP16=1,
  OCR_WINML_GPU_DEVICE_INDEX, OCR_WINML_DXGI_ADAPTER and OCR_WINML_GPU_LUID.
  Without that complete explicit target, the worker refuses rather than
  guessing a GPU or silently remaining on CPU.
- The self-contained runtime is expected to add about 41 MB when DirectML
  is included. The final deployment unit must copy and verify every required
  DLL, including DirectML.dll for the GPU probe.
- The OCR worker AppContainer remains the required validation environment.
  A standalone probe is not proof that the sandboxed worker can use WinML.

## Validation gates

1. The Windows probe builds and creates a CPU session.
2. A later native backend passes the OCR smoke tests without changing the
   existing core algorithms.
3. The WinML probe works inside the existing OCR worker sandbox.
4. CPU FP32 and GPU FP16 reports name the actual provider, device and any
   fallback. No GPU speedup is claimed without an active GPU provider.
5. The pinned io32 FP16 opt-in still requires numerical, OCR and Paddle
   parity checks before any parity claim or default-GPU deployment decision.

## Implemented Lot 613 units

- The native CPU backend creates sessions from ONNX bytes and validates
  detection and recognition tensor shapes. The backend probe executes both
  models; it does not replace the full OCR smoke or AppContainer validation.
- The thin Dart bridge is opt-in with OCR_WINML=1. The CMake option
  LESTANG_WINML_OCR=ON isolates the C++20 backend from the C++17 runner.
- The GPU probe selects an identifiable GPU EP and checks the session input
  devices, including vendor and device IDs when several GPUs share an EP.
  If the EP name is shared, the result is `gpu_device_unverified` (exit 6)
  rather than a proven fallback or acceleration. The separate DML LUID
  diagnostic verifies only its own command queue, not the V2 session adapter.
  Every returned CPU, GPU and NPU entry is listed; NPU inference remains
  outside this unit. The io32 FP16 models are pinned for the separate explicit
  GPU opt-in; io16 and INT8 are not production pins.

## CPU/DML comparison diagnostic

The opt-in --dml-compare-check mode runs one zero-filled synthetic input on
an explicit CPU FP32 session and the verified legacy DirectML FP32 session.
It compares model interfaces, output shapes, tensor types and values, and
reports exact-different element counts plus maximum absolute and relative
differences. Without explicit tolerances it is report-only and does not claim
numerical parity. Supplying both --abs-tol and --rel-tol enables a gate and
returns exit code 8 when a value exceeds tolerance. This diagnostic does not
replace Paddle parity, OCR accuracy validation, benchmarking or AppContainer
validation, and it does not change the production backend.

## FP16 and INT8 diagnostics

The model-variant PowerShell script is restricted to FP16 and INT8 ONNX files;
it does not select an FP32 model for GPU execution. Its default mode checks
model hashes and CPU session creation. -Gpu adds synthetic DirectML inference
on explicitly selected devices. The probe can create zero-filled float,
float16, int8 and uint8 inputs for this diagnostic, while CPU/DML numerical
comparison remains restricted to float inputs.

These tests do not establish Paddle parity, OCR accuracy, performance,
INT8 pinning or AppContainer compatibility. The default production backend
remains CPU FP32; only the separate explicit GPU FP16 opt-in can activate DML.

## FP16 benchmark graph interface

The ppocrv6_small_det_fp16.onnx and ppocrv6_small_rec_fp16.onnx graph
metadata were inspected directly. Their input x and output fetch_name_0
both use ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT (elem_type 1). Internal
value_info tensors use FP16 (elem_type 10), with explicit casts at the
FP32 boundaries. The float C ABI used by the benchmark is therefore
correct for these two assets; an Ort::Float16_t I/O conversion is not
required. This finding is limited to these two FP16 assets and is not a
Paddle parity, OCR accuracy, INT8 or production activation result.

## Explicit GPU FP16 production opt-in

The worker's normal engine remains CPU FP32 unless the caller supplies the
complete GPU FP16 opt-in. The dedicated `pdfo_winml_create_gpu_fp16` export
and `OcrWinmlRunner.openGpuFp16` bridge are separate from the benchmark export.
The base bundle's `ppocrv6_small_det_fp16.onnx` and
`ppocrv6_small_rec_fp16.onnx` assets are SHA-256 pinned with FP32 graph I/O;
the FP16-I/O io16 controls and script-pack FP16 models are not production
pins. A script pack therefore refuses this opt-in instead of mixing an FP32
recognition model with an FP16 detector.

The native side checks the opt-in flags and device index at the C ABI
boundary, selects the explicit DXGI adapter, verifies its decimal LUID
against the DirectML command queue, checks the requested EP device when the
catalog is visible, and requires DML assignments in both graphs. The Dart
side checks `actual_provider=dml`, `device_index`, `gpu_device_source=dxgi_explicit`, the
exact requested DXGI adapter and canonical decimal LUID, and nonzero DML
counts before returning the runner. Any missing or contradictory value is an
explicit engine refusal. This implementation
does not claim numerical parity, OCR accuracy, performance or AppContainer
compatibility; those remain physical validation gates.

## Real-page benchmark decision

The diagnostic benchmark is an additional, opt-in path. It does not alter the
default production `pdfo_winml_create` CPU/V2 entry point. The benchmark-only
GPU path uses the separately verified legacy DirectML queue, checks its D3D12
adapter LUID and requires DML graph assignments before reporting a GPU
configuration. The separate GPU FP16 production opt-in uses the same verified
queue checks but its own OCR_WINML_* variables and pinned io32 assets; it does
not reuse OCR_BENCH_* settings or activate automatically.

The launcher builds a Release executable by default and runs the existing
confined OCR worker. A page is rendered and decoded once; CPU FP32 and GPU
FP16 then consume the same RGB buffer. Warmup and measured iterations are
interleaved, with median/p95 latency, process CPU and RSS samples. The report
also contains word counts, exact word differences and CER against the CPU
FP32 reference. Recognized text is written only to the dedicated
word-difference report, never to the metrics report or ordinary logs.

GPU memory and utilization remain null when a reliable per-process counter is
unavailable. Optional Windows GPU counters are system-wide, are not assigned
to the OCR process and are off by default because they can perturb the
measurement. Electrical power is `power_not_measured`.

The benchmark does not establish Paddle parity. Paddle parity remains
`not_run` until an actual PaddlePaddle inference comparison is supplied; the
existing `OcrOnnxRunner` is not a Paddle installation. Real-PDF OCR validation
and AppContainer validation are physical gates. The io32 FP16 assets are
pinned only for the explicit opt-in and benchmark; io16 and INT8 remain
diagnostic-only and excluded from `ocrAllPinnedFiles`. No parity or accuracy
claim is made before those gates pass.

## Runtime deployment and sandbox bundle

The default Windows CMake build can install the repository-root
`onnxruntime.dll` beside the executable. In a WinML build that copy must
not be installed: it can overwrite the DirectML-capable runtime from the
pinned Microsoft.Windows.AI.MachineLearning package. The CMake install rule
is therefore skipped when LESTANG_WINML_OCR=ON, and the probe workflow
compares the deployed runtime hash with the hashes in the pinned package.

The confined OCR worker keys its bundle on the executable, the Dart image
and every top-level native DLL size and modification time. A DLL-only
rebuild therefore cannot reuse a stale confined runtime. The diagnostic
launcher compares an outside process with AppContainer modes with and
without the packageQuery capability. Production sandbox capabilities are
unchanged.

On a GitHub hosted Windows runner with ORT 1.30.1, the outside process and
both AppContainer modes returned `dml_api_check=ok`. EP enumeration returned
one CPU device in every mode and zero GPU devices because the hosted runner
has no physical GPU. This diagnostic does not claim GPU acceleration. It
shows that AppContainer did not block the DML API or CPU enumeration in this
setup; the earlier provider error is consistent with the CPU-only runtime
DLL collision fixed above. Real-PDF GPU benchmarking and AppContainer OCR
validation remain physical gates on a GPU machine.

## Production A/B measurement mode

The versioned `productionAb` worker command is a separate production
measurement path. It does not change the existing `benchmark` command,
its protocol version, its `OCR_BENCH_*` settings or its diagnostic model
selection. The production engines are built by one shared helper: the
reference is explicitly named `winml_cpu_fp32`, and the hypothesis is
`winml_gpu_fp16_io32` through `OcrWinmlRunner.openGpuFp16`.

The A/B request requires the complete production GPU target: `OCR_WINML=1`,
`OCR_WINML_GPU_FP16=1`, `OCR_WINML_GPU_DEVICE_INDEX`,
`OCR_WINML_DXGI_ADAPTER` and `OCR_WINML_GPU_LUID`. The worker verifies the
CPU provider, the DML provider, the EP device, the DXGI adapter and LUID,
and nonzero DML assignments in both detection and recognition graphs. A
missing or contradictory value refuses the request without an automatic
CPU or GPU fallback. The client refuses a benchmark memory override, and
the launcher does not set any `OCR_BENCH_*` variable.

The ordinary A/B response contains samples, provider diagnostics and word
counts only. It does not contain recognized words or word operations. The
separate versioned `productionAbWords` command is a local diagnostic and
is refused unless `OCR_WINML_DIAGNOSTIC_WORDS=1` is explicitly present.
Only that diagnostic can write the dedicated word-difference report. It is
not part of the Release A/B measurement run.

The Release launcher is `tools/ocr_bench/run_production_ab.ps1`. It uses
the pinned base io32 assets, reports `assetPolicy=base_io32_pinned`, keeps
`paddleParity=not_run`, and does not modify the production sandbox. The
real-PDF A/B run remains gated on Flutter analysis, targeted and full
tests, a Release Windows build and a fresh device/LUID probe.

## Lot 617: the opset 17 switchover and the FP16 verdicts

The models of `assets/ocr` are the opset 17 re-exports of the 28/12
campaign. The production verdicts are now measured on the real corpus:

- Detection FP16 native (io32) is VALIDATED in the app: the production
  A/B of the 28/12 ran 266 DML nodes for the detector and 256 for the
  base recognizer on the RTX 5070, zero fallback, no SimplifiedLayerNorm
  merge, with median page latencies of -47 % and -57 % versus CPU FP32.
- Every script pack recognizer stays FP32. The multilingual corpus
  (714 lines across 7 packs, the Korean document is still missing)
  rejected the native FP16 packs: 16.7 % of the lines diverge on
  DirectML against 14.6 % on CPU FP16, and five packs of seven are
  worse on the GPU than on the CPU. The FP16 loss is intrinsic to the
  recognizer graphs, not a CPU kernel artifact. The Greek pack, first
  kept in FP16, returned to FP32 on Olivier's decision; the Korean
  pack is validated FP32 without its corpus document.
- The io16 diagnostic controls and every dead `_int8.onnx` or pack
  `_fp16.onnx` file left the package (20 files, the archive of the
  26/12 keeps the full rollback). No pin may name a file the package
  no longer carries, the benchmark variant set is io32 and squeeze,
  and the removed io16 value reads io32 like any untold value.
- The 22/12 decision to always embed the fp16 and int8 variants under
  Windows is superseded: an int8 or pack FP16 variant re-enters the
  package only after its own Paddle parity and real-corpus validation,
  at the opset of the production weights.
