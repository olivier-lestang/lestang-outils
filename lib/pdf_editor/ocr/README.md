# lib/pdf_editor/ocr ( the OCR chain, the lots 335 to 523 )

The recognition of the scans and the realign of the crooked
pages. The ONNX models answer through a sandboxed worker, the
native cores of `native/pdf_ocr` and `native/image_convert` hold
the pixel work, this module owns the walk, the plan and the
words.

## Layout

    lib/pdf_editor/ocr/
      ocr_engine.dart, ocr_machine.dart   the walk of the pages
      ocr_assets.dart, ocr_dict.dart      the models, the dictionary
      ocr_onnx.dart, ocr_ort.dart         the inference, the ort bindings
      ocr_client.dart, ocr_pool.dart      the worker pool, one shard per document
      ocr_worker_main.dart, ocr_worker_protocol.dart   the confined worker
      ocr_worker_operations.dart       the engine and page operations part
      ocr_raster.dart, ocr_native.dart    the render, the native core
      ocr_deskew_geometry.dart, ocr_deskew_native.dart  the deskew plan
      ocr_realign_plan.dart, ocr_realign_walk.dart      the realign
      ocr_realign_progress.dart          the progress of the realign
      ocr_text.dart, ocr_rec_trace.dart   the words, the trace
      ocr_probe.dart, ocr_diag.dart       the probes, the diagnosis

## The recognition

pdfium renders the page, the detection answers its boxes on
tiles ( deduplicated, lot 425 ), the bands split the lines
( lots 426 and 427 ), the recognition reads the bands through
the CTC decode and the dictionary answers the words. The worker
runs confined ( see `lib/core/os_sandbox/README.md` ), the
source bytes never reach the UI process.

`ocr_worker_main.dart` keeps bootstrap, the protocol dispatcher, and the scan
loop. `ocr_worker_operations.dart` is a textual `part` of the same library: its
extension shares the private `_OcrWorkerContext` for engine construction,
benchmark, production A/B, realign, and compare operations. It is not a separate
compilation unit and exports no new worker API.

## The realign ( lot 523 )

The crooked scans answer two roads and the direct road keeps the
pixels of the source JPEG:

```mermaid
flowchart TD
    A["inspectPdfRealignPagesTask: the /DCTDecode span of each page"] --> B{"ocrRealignDirectEligible ?"}
    B -- "yes: the slice of the JPEG, no re-encode" --> C["realignDirectJpegTask in a compute isolate"]
    B -- "no: progressive image, other filter" --> D["client.renderJpeg through pdfium"]
    C --> E["the deskew core of native/pdf_ocr: the angle, the lanczos3 resample"]
    D --> E
    E --> F["the encode of the deskewed page, the quality menu of the lot 523"]
    F --> G["replacePdfPagesWithJpegTask: the pages ride the new image"]
```

The quality rides the options of the save ( 90 by default, the
menu of the lot 523 ), the cache of the deskew bounds its bytes
( `kRealignMaxCacheBytes` ) and its sides (
`kRealignMaxSide` ), the correction stays under
`kRealignMaxCorrectionDeg`.
