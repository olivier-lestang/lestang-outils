# ADR 0006: Build the Linux production worker in the runner project

## Status

Accepted

## Context

The Linux Landlock and seccomp adapter already had isolated smokes, but the real
`linux/runner/CMakeLists.txt` did not link it. A standalone worker built without
the adapter therefore kept `RunJob` at `sandbox_backend_unavailable`, even when
the kernel supported every mandatory mechanism.

## Decision

Build `LestangPdfEditorWorker` in the real Linux runner project with
`sandbox.cpp`, `sandbox_job_backend.cpp`, the portable worker sources and the
native SHA-256 callback. Install the executable as
`bundle/lib/LestangPdfEditorWorker` beside the runner with the CMake install
rule. The `native-linux` CI job compiles the same translation units
as a standalone production CLI and executes the network role through `RunJob`.

The CI check verifies the SHA-256 of synthetic `abc` input and requires a render
job to fail with exit code 3 and `role_handler_unavailable`, without creating
output. Render, OCR and image handlers remain unregistered.

## Consequences

A linked Linux worker can register `kLinuxLandlockSeccomp` and execute a
registered role beneath the boundary. A missing adapter or role handler still
fails closed. The Dart launch route, production packaging verification on a
physical machine and hostile role handlers remain later work.

The profile does not use `RLIMIT_NPROC`. Its address-space limit remains derived
from the Windows compatibility reference and is never more restrictive than
that reference. Runner routing, CI timeouts and the `changes`/`runners` graph are
unchanged.
