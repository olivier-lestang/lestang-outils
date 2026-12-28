# Confined PDF render worker

`pdf_worker_main.dart` owns worker bootstrap, private state, the request scan
loop, watch notifications, and response writing. `pdf_worker_handle.dart` is a
Dart `part` of that same library: its extension handles requests through the
private `_PdfWorkerContext`, without creating another compilation unit or
exporting the worker internals.

The split is textual and behavioral: the handler body is unchanged, while the
entry point supplies the session token, log callback, document registry,
encryption state, and input/output directories. Protocol and crypt helpers stay
in their existing modules.
