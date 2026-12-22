# Native sandbox architecture

## Process boundaries

The Flutter runner owns the interface, file selection, saving and
orchestration. Hostile documents, OCR, deskew and image conversion run in a
separate native worker. The worker has a dedicated working directory,
timeouts and resource limits.

## macOS

The Xcode project embeds `LestangPdfEditorHelper` in the app's
`Contents/MacOS` directory. The helper is a command-line tool target with
App Sandbox inheritance. Its entitlements contain only App Sandbox and
inheritance. The app target depends on the helper target and the Embed Helper
Tools copy phase signs the executable on copy.

Until the backend is ready, the helper refuses every valid job with
`sandbox_backend_unavailable`. This is an explicit failure, not a fallback
to Dart or to the runner process.

## Linux and Windows

Linux will combine Landlock, seccomp BPF and unprivileged namespaces behind a
capability probe. Windows remains the memory-policy reference and keeps its
existing AppContainer and job-object boundary. A backend that cannot provide
its required security restrictions must refuse hostile input.

## Dart boundary

Dart keeps only the Flutter method channel and thin orchestration clients.
Profiles, commands, resource-limit validation, worker protocol, timeouts and
respawn policy move to C++ with the native worker. Dart twins are removed only
after the corresponding native route is validated on every target OS.

## Audit and measurements

Logs and job measurements use English structured fields. Each measurement
identifies the build mode (debug, profile or release), the physical or VM
origin, and an ISO 8601 UTC timestamp. Hostile file contents and secrets are
never recorded.
