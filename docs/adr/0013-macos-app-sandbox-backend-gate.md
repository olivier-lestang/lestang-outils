# ADR 0013: The macOS App Sandbox backend stays gated

## Status

Proposed

## Context

The embedded helper already carries App Sandbox and inheritance entitlements.
The production adapter is still absent, so RunJob refuses every valid job with
sandbox_backend_unavailable. Two capabilities must be proven before registration:

- a per-job process limit, without RLIMIT_NPROC because it is per-user rather
  than per-job;
- the network rights inherited from the Runner, because the debug profile still
  contains com.apple.security.network.server.

CPU, memory, filesystem and timeout capabilities must also be validated on the
physical Mac. No hostile role handler is enabled by this ADR.

## Decision

Keep the macOS production backend fail-closed. Do not register the production
adapter and do not activate render, OCR or image handlers until the macOS lot
provides evidence for every mandatory capability on a physical Mac.

The validation must cover:

1. launch of the embedded headless helper by the real application, without
   sandbox-exec;
2. a per-job process limit without RLIMIT_NPROC, with the exact refusal behavior
   of an excess process pinned by a test;
3. a network-rights audit for debug and release, with network.server removed from
   debug when the worker does not need it;
4. CPU, memory, filesystem and wall-clock limit tests beneath App Sandbox;
5. structured logs and a refusal test when any mandatory capability is absent.

Until this evidence exists, a valid job returns sandbox_backend_unavailable or a
more specific capability refusal. It never falls back to Dart or to an
in-process implementation.

## Consequences

- No Dart twin is removed before the corresponding macOS native path is
  validated.
- App Sandbox inheritance is not presented as a per-job process limit by itself.
- The debug network.server entitlement is a review blocker, not an acceptable
  silent network capability.
- The next macOS lot must record the measured evidence and the final backend
  decision in a new revision of this ADR.

## Probe added in lot 589

The debug app and the embedded helper now provide a test-only App Sandbox
probe. It measures filesystem, network, process creation, CPU, memory and
wall-clock behavior when the helper is launched by the real application.

This probe is feasibility evidence, not production validation. It does not
register a production adapter or activate a hostile role handler. The ADR
remains gated until the physical-Mac evidence and a real-document test are
recorded.
