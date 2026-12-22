# Native sandbox architecture

## Boundaries

The interactive Flutter runner owns UI, file selection, saving, and orchestration. Native C++ cores own security-sensitive transformations. A separate headless worker owns untrusted PDF, OCR, deskew, and image processing.

The common native contract lives in `native/common`. Platform backends live in `macos`, `linux`, and `windows`. Dart clients remain thin and never silently replace a missing native security boundary with an in-process implementation.

## macOS helper

The Xcode project embeds `LestangPdfEditorHelper` in the app bundle and links the non-image native cores. The helper uses App Sandbox inheritance and currently refuses every valid job with `sandbox_backend_unavailable`; it opens no input and uses no Dart twin while the backend is absent.

## Resource and measurement policy

Windows defines the minimum compatible memory policy for the same build mode and worker role. Debug, profile, and release measurements remain separate. Every job record identifies the physical machine or VM, includes a UTC ISO 8601 timestamp, and excludes hostile file contents and secrets.

`native/common/worker_measurement.h` is the common writer for those records. It validates the job identifier and host metadata, emits `timestamp_utc` as `YYYY-MM-DDTHH:MM:SSZ`, and keeps `build`, `role`, `ram_mib`, `duration_ms`, `peak_memory_mib`, `exit_code`, `respawns`, `timeout`, and `sandbox` in one JSON object. The CI aggregator must preserve these fields when it publishes CSV or JSON artifacts; it must never merge debug and normal-mode measurements silently.

## Evolution

Add a new backend or profile for a new platform mechanism. Do not disperse sandbox conditions through native cores. Review these boundaries at each lot and record durable decisions in `docs/adr`.