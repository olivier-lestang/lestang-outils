# Native sandbox architecture

## Boundaries

The interactive Flutter runner owns UI, file selection, saving, and orchestration. Native C++ cores own security-sensitive transformations. A separate headless worker owns untrusted PDF, OCR, deskew, and image processing.

The common native contract lives in `native/common`. Platform backends live in `macos`, `linux`, and `windows`. Dart clients remain thin and never silently replace a missing native security boundary with an in-process implementation.

## Resource and measurement policy

Windows defines the minimum compatible memory policy for the same build mode and worker role. Debug, profile, and release measurements remain separate. Every job record identifies the physical machine or VM, includes a UTC ISO 8601 timestamp, and excludes hostile file contents and secrets.

## Evolution

Add a new backend or profile for a new platform mechanism. Do not disperse sandbox conditions through native cores. Review these boundaries at each lot and record durable decisions in `docs/adr`.
