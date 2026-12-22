# ADR 0001: Native sandbox workers with platform confinement

- Status: Accepted
- Date: 2026-12-21

## Context

Hostile PDF, OCR, deskew and image data must not be processed in the
interactive Flutter runner. The existing macOS route relies on the
deprecated `sandbox-exec` wrapper. Windows already provides the resource
reference: release and debug ceilings, explicit overrides and a private
job object.

## Decision

- Embed a headless C++ helper in the macOS app with App Sandbox inheritance.
- Sign the helper with only `com.apple.security.app-sandbox` and
  `com.apple.security.inherit`, and align its code-signing identifier with
  the app bundle identifier.
- Link the non-image native cores into the helper. Keep image codecs out of
  this increment until their dependencies are reviewed separately.
- Refuse every hostile job until the backend is validated. Never fall back
  silently to an in-process Dart twin.
- Keep memory policy compatible with Windows and never silently more
  restrictive. Resource limits are supervision controls, not a substitute
  for the sandbox boundary.
- Emit structured English logs and measurements with build mode, physical
  or VM origin, and an ISO 8601 UTC timestamp. Never log hostile contents or
  secrets.

## Consequences

The helper is embedded in `Contents/MacOS` with code signing on copy. The
app depends on the helper target. Dart remains limited to the Flutter
channel and orchestration until the native route is validated. The Linux
backend will use Landlock, seccomp and namespaces, and the Dart twins will be
removed only after the corresponding native route passes its tests.

## References

- Apple: Embedding a command-line tool in a sandboxed app.
  https://developer.apple.com/documentation/xcode/embedding-a-helper-tool-in-a-sandboxed-app
