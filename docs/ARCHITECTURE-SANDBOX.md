# Native sandbox architecture

## Boundaries

The interactive Flutter runner owns UI, file selection, saving, and orchestration. Native C++ cores own security-sensitive transformations. A separate headless worker owns untrusted PDF, OCR, deskew, and image processing.

The common native contract lives in `native/common`. Platform backends live in `macos`, `linux`, and `windows`. Dart clients remain thin and never silently replace a missing native security boundary with an in-process implementation.

## macOS helper

The Xcode project embeds `LestangPdfEditorHelper` in the app bundle and links the non-image native cores. The helper uses App Sandbox inheritance and currently refuses every valid job with `sandbox_backend_unavailable`; it opens no input and uses no Dart twin while the backend is absent.

CI validates the embedded helper signature, entitlements, and dynamic dependencies. It runs the worker self-test as a standalone unsandboxed binary because App Sandbox inheritance is intended to be launched by the app, not from a terminal.

## macOS XPC services

Lot 591 embeds two XPC services in `Contents/XPCServices`. `DocumentsXPC` serves the render, OCR and image roles without any network entitlement and carries the document-scope bookmark entitlement. `NetworkXPC` serves the network role with `com.apple.security.network.client` only. The helper keeps exactly `app-sandbox` and `inherit`; it is launched by a service and inherits that service sandbox instead of the Runner sandbox. The former `sandbox-exec` route is not used.

The XPC protocol accepts job identifiers, roles and bounded limits only. Paths, executables and arguments are refused by the protocol. Production `runJob` calls still refuse with `sandbox_backend_unavailable` until the physical validation gate of ADR 0013 is satisfied.

`ProcessTreeSupervisor` supervises the worker process tree from the service with kqueue process sources, `proc_listchildpids` child enumeration, `proc_pidinfo` identity checks, a polling walk that complements `NOTE_FORK`, a wall-clock timeout and `SIGKILL`. `RLIMIT_NPROC` is never used because it is per-user rather than per-job.

PowerBox access uses a bookmark with document scope. A transient bookmark passed from the app to an XPC service is created with empty creation options and resolved with `.withoutImplicitStartAccessing`; every access is bracketed with `startAccessingSecurityScopedResource` and `stopAccessingSecurityScopedResource`. A bookmark stored for use after a relaunch is instead created with `.withSecurityScope` (and `.securityScopeAllowOnlyReadAccess` for read-only access) and resolved with `.withSecurityScope`. The document is copied into the service workdir before any hostile processing; that copy step remains to be validated before production activation.

CI validates signatures, entitlements, the exact helper entitlement set and a normal Xcode build. The integration probe is launched by the real sandboxed application with `--xpc-integration-probe`; it covers service ping, fail-closed production jobs, invalid roles, helper self-test, process limits, network isolation and transient PowerBox bookmark access. The self-hosted
macOS runner has validated that transient round trip with an external LaunchServices
document. The normal `xcodebuild build` action is used because `build-for-testing` can inject temporary exceptions into every sandboxed product through Swift Build. The exact freshly built app is validated before the probe runs, and no test host re-signing is used. The current network probe is loopback-only and the PowerBox fixture is a text file. Real PDF processing, a real external network request, and a persistent PowerBox bookmark after an actual application relaunch remain separate validation gates.

## Linux backend

`linux/runner/sandbox` applies no_new_privs, a runtime-probed Landlock ruleset restricted to the dedicated job workdir, and stacked seccomp BPF filters. The profile does not claim user, mount, PID namespace or cgroup isolation. `RLIMIT_AS` enforces the memory policy; with `max_processes = 1`, a second filter refuses new processes while allowing threads. Higher process counts fail closed without a delegable cgroup v2 `pids` controller, and `RLIMIT_NPROC` is never used. The production adapter dispatches to registered native role handlers; a missing adapter or handler fails closed. Its isolated smokes pin network refusal, workdir write boundaries, CPU and address-space limits, fork refusal, thread allowance, and the network SHA-256 callback end to end.

The real Linux runner CMake project builds `LestangPdfEditorWorker` with
`sandbox_job_backend.cpp` and the portable worker sources, then copies the
executable beside the runner in the Linux bundle. The `native-linux` CI job
also builds the same translation units as a standalone production CLI and
executes the network role beneath the boundary. It pins the SHA-256 of
synthetic input and refuses render with `role_handler_unavailable`; render,
OCR and image handlers remain unregistered.

Lot 578 adds the native launch route. The `linux_worker` Flutter channel derives
`bundle/lib/LestangPdfEditorWorker` beside the runner instead of accepting an
executable path from Dart. `worker_launcher.cpp` validates the request, forks the
packaged worker in its own process group, drains worker output without retaining
hostile text, enforces a watchdog and reads a bounded structured JSON result.
The worker's optional `--result-json` output excludes input and output paths.
Missing workers, missing or malformed results and timeouts are explicit errors;
there is no Dart or in-process fallback. CI runs native launcher smokes and a
real `flutter build linux --debug` with the packaged worker self-test. Render,
OCR and image handlers remain unregistered.

## Resource and measurement policy

Windows defines the minimum compatible memory policy for the same build mode and worker role. Linux resolves an address-space rlimit of two bases plus 1 GiB of runtime headroom and refuses an explicit request below the Windows reference. Debug, profile, and release measurements remain separate. Every job record identifies the physical machine or VM, includes a UTC ISO 8601 timestamp, and excludes hostile file contents and secrets.

`native/common/worker_measurement.h` is the common writer for those records. It validates the job identifier and host metadata, emits `timestamp_utc` as `YYYY-MM-DDTHH:MM:SSZ`, and keeps `build`, `role`, `ram_mib`, `duration_ms`, `peak_memory_mib`, `exit_code`, `respawns`, `timeout`, and `sandbox` in one JSON object. The CI aggregator must preserve these fields when it publishes CSV or JSON artifacts; it must never merge debug and normal-mode measurements silently.

## Evolution

Add a new backend or profile for a new platform mechanism. Do not disperse sandbox conditions through native cores. Review these boundaries at each lot and record durable decisions in `docs/adr`.