# ADR 0002: Linux wall-clock job deadline

- Status: Proposed
- Date: 2026-12-22
- Context: Lestang Outils

## Decision

Linux jobs may request an optional `wall_clock_seconds` limit. Zero disables
 the deadline. The sandbox parent polls `waitpid(..., WNOHANG)`, sleeps for
10 ms, sends `SIGKILL` and reaps the child when a positive deadline expires.
A timeout returns `kExitJobTimeout` with the `job_timeout` error code and
never reads a partial child result.

The parent preserves a natural child exit that raced with `SIGKILL`; only a
child signaled by `SIGKILL` is reported as a wall-clock timeout. Negative
values are rejected. The lot does not use `RLIMIT_NPROC` or a silent Dart or
in-process fallback.

## Consequences

- A stuck native handler cannot block the interactive runner past its requested
  wall-clock limit.
- The deadline is a resource limit, not a security boundary; filesystem, network
  and process isolation remain mandatory.
- Quick jobs keep their natural result when a positive deadline is configured.
- No production render, OCR or image handler is enabled by this ADR, and no Dart
  twin is removed.
