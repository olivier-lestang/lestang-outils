# ADR 0003: Linux output file-size limit

- Status: Proposed
- Date: 2026-12-23
- Context: Lestang Outils

## Decision

Linux jobs may request an optional max_output_bytes limit. Zero selects
the 1 MiB platform default and negative values are rejected. The sandboxed
child applies the positive value with RLIMIT_FSIZE, with an overflow check
before the conversion to rlim_t.

A child terminated by SIGXFSZ is reported as kExitOutputTooLarge with
the output_too_large error code. The parent does not read a partial child
result in that case and does not copy a partial output file. The final output
copy is bounded by JobOutputLimitBytes.

The limit applies to every file written by the confined child, including its
result channel. A value that is too small therefore refuses the job instead of
silently truncating a result. This lot does not use RLIMIT_NPROC or a silent
Dart or in-process fallback.

## Consequences

- A hostile native handler cannot grow a file past the requested output limit.
- Quick jobs keep their natural result when the limit is large enough.
- No production render, OCR or image handler is enabled by this ADR, and no
  Dart twin is removed.
