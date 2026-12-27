#ifndef PDF_OCR_WINML_H
#define PDF_OCR_WINML_H

/* Lot 613: the native Windows ML inference bridge. The OCR core stays
   independent of the runtime; this API answers the two inference callbacks
   for the thin Dart bridge. CPU FP32 is the default provider; GPU FP16 is
   available only through its explicit opt-in entry point below.
   All outputs are borrowed from the session and remain valid until the next
   inference on the same session, release_outputs, or destroy. */
#if defined(_WIN32)
#define PDFO_WINML_EXPORT extern "C" __declspec(dllexport)
#else
#define PDFO_WINML_EXPORT extern "C" __attribute__((visibility("default")))
#endif

typedef struct PdfoWinmlSession PdfoWinmlSession;

/* Creates both sessions from verified ONNX bytes. provider must be "cpu"
   for this unit. rec_classes pins the recognition head when positive; zero
   leaves the shape check to the caller. Returns null on failure and fills
   the thread-local error returned by pdfo_winml_last_error. */
PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int rec_classes);

/* Explicit production GPU FP16 opt-in. provider must be "gpu" and
   device_index is the exact EP catalog index requested by the caller.
   OCR_WINML=1, OCR_WINML_GPU_FP16=1 and OCR_WINML_GPU_DEVICE_INDEX must
   agree with this call. OCR_WINML_DXGI_ADAPTER and OCR_WINML_GPU_LUID are
   both required and name an explicit DXGI target; the EP index is never
   reused as a DXGI index. The caller supplies pinned FP16-weight graphs with
   FP32 graph I/O, so the float C ABI and the default CPU entry point stay
   unchanged.
   Creation fails unless the verified legacy DirectML queue matches the
   requested LUID and both graphs receive DML assignments. This entry
   point is used only after the worker's explicit OCR_WINML_GPU_FP16=1
   opt-in; it never activates GPU automatically. */
PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create_gpu_fp16(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int device_index, int rec_classes);

/* Benchmark-only session creation. provider is "cpu" or "gpu" and
   device_index is the exact EP catalog index printed by the device
   diagnostic. If that catalog is unavailable, the benchmark refuses to
   guess: OCR_BENCH_DXGI_ADAPTER and OCR_BENCH_GPU_LUID must both name an
   explicit DXGI target. GPU mode uses the separately verified legacy
   DirectML queue; it never changes the production CPU/V2 entry point
   above. FP16-I/O diagnostic graphs are accepted only here: float inputs
   are converted to the graph FP16 boundary and FP16 outputs are converted
   back to float. */
PDFO_WINML_EXPORT PdfoWinmlSession* pdfo_winml_create_benchmark(
    const unsigned char* det_model, int det_model_size,
    const unsigned char* rec_model, int rec_model_size,
    const char* provider, int device_index, int rec_classes);

/* Writes a small JSON object with the requested and actual provider,
   device, adapter LUID and EP graph assignment counts. No document text
   or tensor value is included. Returns the required byte count; a short
   buffer is NUL terminated and truncated. */
PDFO_WINML_EXPORT int pdfo_winml_provider_info(
    PdfoWinmlSession* session, char* out, int cap);

/* DXGI video-memory diagnostic for a verified GPU session adapter.
   QueryVideoMemoryInfo reports the calling process budget, current usage and
   current reservation. The JSON scope is process_adapter_node and attribution
   is process. NodeIndex is a DXGI node index, not the adapter enumeration
   index; node 0 is used only after D3D12 verifies a single-node device.
   Multi-node devices without an explicit node selection return unavailable.
   Returns the required byte count; a short buffer is NUL terminated and
   truncated. */
PDFO_WINML_EXPORT int pdfo_winml_vram_info(
    PdfoWinmlSession* session, char* out, int cap);

PDFO_WINML_EXPORT void pdfo_winml_destroy(PdfoWinmlSession* session);

/* Detection input is [1, 3, h, w], row major CHW BGR floats. The output is
   the borrowed [1, 1, h, w] probability map. Returns 0 on success. */
PDFO_WINML_EXPORT int pdfo_winml_det(
    PdfoWinmlSession* session, const float* chw, int w, int h,
    const float** out, int* out_length, int* out_w, int* out_h);

/* Recognition input is [1, 3, h, w]. The output is the borrowed logits
   [steps, classes], or [1, steps, classes], row major. */
PDFO_WINML_EXPORT int pdfo_winml_rec(
    PdfoWinmlSession* session, const float* chw, int w, int h,
    const float** out, int* out_length, int* steps, int* classes);

/* Releases both borrowed outputs. The sessions stay alive. */
PDFO_WINML_EXPORT void pdfo_winml_release_outputs(PdfoWinmlSession* session);

/* Never null: the reason of the last failure on the calling thread. */
PDFO_WINML_EXPORT const char* pdfo_winml_last_error(void);

#endif
