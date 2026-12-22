# ADR 0001: Native sandbox and worker boundaries

- Status: Proposed
- Date: 2026-12-22
- Context: Lestang Outils

## Decision

The application keeps Flutter and Dart in the interactive runner. Security boundaries for untrusted PDF, OCR, deskew, and image data live in native C++ workers. Dart keeps only the Flutter channel and thin orchestration clients.

macOS uses an App Sandboxed headless helper instead of `sandbox-exec` and generated Seatbelt profiles. The helper is embedded in `Contents/MacOS` with Code Sign On Copy. Its signature uses only `com.apple.security.app-sandbox` and `com.apple.security.inherit`; base entitlement injection is disabled and `SKIP_INSTALL` is enabled. While its backend is absent, every valid job returns `sandbox_backend_unavailable`.

Linux uses an unprivileged Landlock and seccomp BPF profile with `RLIMIT_AS` and a stacked process-creation filter. It does not claim namespace or cgroup isolation. One process per job is enforced without `RLIMIT_NPROC`; higher process counts fail closed until a delegable cgroup v2 `pids` controller is available. The production adapter copies bounded input and output through a dedicated workdir and dispatches only to registered native role handlers. Windows remains the resource-limit compatibility reference.

## Consequences

- A missing mandatory security backend fails closed for untrusted input.
- Backend selection is explicit. Filesystem, network, CPU, memory and per-job
  process capabilities are mandatory; authorization never opens job files and
  never executes a job by itself.
- An unavailable optional resource limit produces a diagnostic and never causes a silent in-process fallback.
- A missing native role handler produces `role_handler_unavailable`; production never substitutes an implicit copy or Dart twin.
- Memory policy is never more restrictive than the Windows reference for the same build and role. Linux derives `RLIMIT_AS` with runtime headroom and refuses an explicit request below that reference.
- Native workers emit structured English logs and UTC JSON measurements without file contents or secrets.
- Dart twin implementations are removed only after the corresponding native path is validated.

## Review

Review the application/worker/native-core boundaries at the end of every lot. Record platform-specific exceptions in new ADRs rather than dispersing conditions through the cores.
