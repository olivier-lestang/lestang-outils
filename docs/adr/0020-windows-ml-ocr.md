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
- FP32 remains the reference. FP16 and INT8 are not pinned before Paddle
  parity and OCR accuracy validation.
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
Any move of the production backend to the legacy DML API is a separate decision.

The workflow restores the pinned NuGet package on a Windows hosted runner,
builds the probe and creates a real CPU session. It does not claim GPU
availability or GPU acceleration.

## Consequences

- The application still defaults to its current ONNX Runtime path. The
  native WinML backend is compiled only with LESTANG_WINML_OCR=ON and is
  selected only with OCR_WINML=1; a missing backend is an explicit refusal.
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
5. FP16 remains unpinned until numerical, OCR and Paddle parity checks pass.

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
  outside this unit. No FP16 model is converted, pinned or activated.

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
FP16/INT8 pinning, production activation or AppContainer compatibility. The
production backend is unchanged and remains CPU-only in this unit.
