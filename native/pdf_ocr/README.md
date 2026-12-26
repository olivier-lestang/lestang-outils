# native/pdf_ocr ( the OCR core, the lots 402 to 523 )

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

## The deskew

The lower edge answers the angle, the six zones vote their
consensus ( lot 502 ), the pixels ride ONE lanczos3 resampling
( lot 523, the LUT of six taps, the window of the sinc ): the
bilinear of the detector stays pinned to the reference cv2
INTER_LINEAR ( the angle must not move ), only the resampling of
the cache gained the sharper window.

```mermaid
flowchart TD
    A["the RGB lines of the scan"] --> B["the lower edge, the six zones vote"]
    B --> C{"|angle| <= maxAngleDeg ?"}
    C -- "no" --> Z["the honest refusal, no byte is built"]
    C -- "yes" --> D["deskewExpandedDimensions: the sides of the rotation"]
    D --> E["the lanczos3 cache: one pass, six taps, the LUT"]
    E --> F["the deskewed RGB, the words ride the boxes transform"]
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

The native CPU backend lives in pdf_ocr_winml.h/.cpp. It creates both
sessions from verified ONNX bytes, runs the two inference callbacks and
keeps output tensors borrowed until the next inference or release.
pdf_ocr_winml_backend_probe.cpp executes detection and recognition on
synthetic tensors; it is not the application OCR smoke test.

The Dart bridge is lib/pdf_editor/ocr/ocr_winml.dart. The worker selects
it only with OCR_WINML=1; the existing OcrOnnxRunner remains the default.
A Windows build opts into the backend with LESTANG_WINML_OCR=ON, CMake
3.21 or later and the pinned Windows ML package in CMAKE_PREFIX_PATH.
The default build does not find or link the Windows ML package.

The device probe also accepts --provider gpu, --ep <name>, --device <index>
and --list-devices. It prints every EP device returned by GetEpDevices,
including multiple CPU, GPU and NPU entries, with hardware_kind and counts.
The index is the available device index printed by the probe. Automatic
GPU selection is logged as gpu_device_auto=1; use --device for a
reproducible benchmark. The API does not distinguish integrated, discrete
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
It does not convert or pin an FP16 model. GPU FP16 still requires a separate
numerical, Paddle parity and OCR accuracy gate, plus validation inside the
existing AppContainer OCR worker.

## CPU/DML comparison (lot 613)

The --dml-compare-check diagnostic runs the same zero-filled synthetic input
on an explicit CPU session and the verified legacy DirectML session. It reports
output shapes, exact-different element counts, and maximum absolute/relative
differences. Without tolerances it is report-only. Supplying both --abs-tol
and --rel-tol enables a numerical gate and exits 8 on a mismatch. This does
not establish Paddle or OCR accuracy parity.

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
pinning, production activation or AppContainer validation. The application
backend remains CPU-only in this unit.
