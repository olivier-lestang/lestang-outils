# ADR 0001: Native sandbox and worker boundaries

- Status: Proposed
- Date: 2026-12-21
- Context: Lestang Outils

## Decision

The application keeps Flutter and Dart in the interactive runner. Security boundaries for untrusted PDF, OCR, deskew, and image data live in native C++ workers. Dart keeps only the Flutter channel and thin orchestration clients.

macOS uses an App Sandboxed headless helper instead of `sandbox-exec` and generated Seatbelt profiles. The helper is embedded in `Contents/MacOS` with Code Sign On Copy. Its signature uses only `com.apple.security.app-sandbox` and `com.apple.security.inherit`; base entitlement injection is disabled and `SKIP_INSTALL` is enabled. Until the backend is ready, every valid job returns `sandbox_backend_unavailable`. Linux uses Landlock, seccomp BPF, and unprivileged namespaces, with Bubblewrap only as a non-setuid launcher when needed. Windows remains the resource-limit compatibility reference.

## Consequences

- A missing mandatory security backend fails closed for untrusted input.
- Backend selection is explicit. Filesystem, network, CPU, memory and per-job
  process capabilities are mandatory; authorization never opens job files and
  never executes a job by itself.
- An unavailable optional resource limit produces a diagnostic and never causes a silent in-process fallback.
- Memory policy is never more restrictive than the Windows reference for the same build and role.
- Native workers emit structured English logs and UTC JSON measurements without file contents or secrets.
- Dart twin implementations are removed only after the corresponding native path is validated.

## Review

Review the application/worker/native-core boundaries at the end of every lot. Record platform-specific exceptions in new ADRs rather than dispersing conditions through the cores.
