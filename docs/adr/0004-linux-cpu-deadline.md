# ADR 0004: Linux CPU deadline reporting

- Status: Proposed
- Date: 2026-12-23
- Context: Lestang Outils

## Decision

Linux jobs may request an optional cpu_seconds limit. Zero disables the CPU
limit and negative values are rejected. The sandboxed child sets RLIMIT_CPU
with a soft deadline of cpu_seconds and a hard deadline one second later,
with an overflow check before conversion to rlim_t.

A child terminated by the soft SIGXCPU signal is reported as
kExitCpuTimeout with the cpu_timeout error code. The parent does not read a
partial child result and does not copy a partial output file in that case.
A hard SIGKILL remains a refused job, and the wall-clock timeout handling
from ADR 0002 is unchanged.

This lot does not use RLIMIT_NPROC or a silent Dart or in-process fallback.
The spinning handler used by the smoke test is test-only and is not a
production render, OCR or image handler.

## Consequences

- A CPU-bound hostile handler is refused at its soft CPU deadline.
- Quick jobs keep their natural result when they stay below cpu_seconds.
- No production role handler is enabled by this ADR, and no Dart twin is
  removed.
