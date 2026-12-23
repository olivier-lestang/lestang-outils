# ADR 0005: Windows worker self-test without a CMake dependency

- Status: Accepted
- Date: 2026-12-23

## Context

The portable worker self-test must compile on GitHub-hosted and self-hosted
Windows runners. Some self-hosted runners do not expose CMake on PATH.

## Decision

Use the standalone CMake project when CMake is available. Otherwise use the
MSVC developer environment provided by ilammy/msvc-dev-cmd and compile the same
sources directly with the same warning policy. Both paths run --self-test.

## Consequences

No production backend or role handler is registered. Runner routing and CI
timeouts are unchanged. Render, OCR and image handlers remain fail-closed.
