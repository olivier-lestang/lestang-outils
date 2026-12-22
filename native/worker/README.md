# Native worker

The native worker is the headless C++ process that will own hostile PDF,
OCR, deskew and image jobs. It does not load a nib, does not start Flutter
and does not fall back to an in-process Dart twin.

## Current contract

The macOS App Sandbox backend is not ready yet. Every well-formed job is
therefore refused with exit code 3 and the error code
`sandbox_backend_unavailable`. Invalid requests use exit code 2. No input
file is opened and no output file is created while the backend is absent.

## Command line

```text
LestangPdfEditorHelper --job-id ID --role render|ocr|image|network \
  --input PATH --output PATH [--memory-mib N] [--cpu-seconds N] \
  [--max-input-bytes N] [--max-processes N]
```

## Logs

Refusals are structured JSON on stderr with an ISO 8601 UTC timestamp,
job id, pid, role, stage and error code. Hostile paths, file contents and
secrets are never logged. An unsafe job id is replaced by `invalid`.

## Tests

`native/worker/job_smoke.cpp` pins the validation contract, the fail-closed
exit code and the privacy of the refusal log. The macOS CI compiles and runs
this smoke with clang before building the app.

## macOS self-test and packaging

The macOS CI validates the embedded helper signature, entitlements, and dynamic
dependencies. It also compiles and runs `native/worker/main.cpp --self-test`
as a standalone unsandboxed binary, because a helper with App Sandbox
inheritance is intended to be launched by the sandboxed app rather than from a
terminal. The embedded helper itself is not executed by CI.
