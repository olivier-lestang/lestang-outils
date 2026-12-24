# Native worker

The native worker is the headless C++ process that owns hostile PDF, OCR,
deskew and image jobs. It does not load a nib, does not start Flutter and does
not fall back to an in-process Dart twin.

## Current contract

`RunJob` fails closed with exit code 3 and `sandbox_backend_unavailable` when
no production adapter is registered for the current platform. Invalid requests
use exit code 2. No input file is opened and no output file is created while
the backend is absent.

The Linux adapter in `linux/runner/sandbox/sandbox_job_backend.cpp` registers
`kLinuxLandlockSeccomp` when it is linked. It authorizes mandatory filesystem,
network, CPU, memory and per-job process capabilities, then runs a registered
role handler beneath the Linux boundary. A role without a native handler is
refused with `role_handler_unavailable`; there is no implicit copy handler in
production.

`AuthorizeJobBackend` keeps backend selection explicit. A successful
authorization only permits an adapter to be called; it does not execute a job.
Missing memory or process capabilities produce distinct refusal codes and
never cause a fallback.

## Linux production worker target (lot 577)

The real `linux/runner/CMakeLists.txt` builds `LestangPdfEditorWorker` with
`sandbox.cpp`, `sandbox_job_backend.cpp` and the portable worker sources, then
installs the executable as `bundle/lib/LestangPdfEditorWorker` beside the runner
through the CMake install rule.
The `native-linux` CI job also compiles the same translation units as a
standalone production CLI and executes the network role through `RunJob` beneath
Landlock and seccomp. That CLI verifies the SHA-256 of synthetic `abc` input and
refuses a render job with exit code 3 and `role_handler_unavailable`, without
creating output. Render, OCR and image handlers remain unregistered.

## Linux worker launcher (lot 578)

The `linux_worker` Flutter channel uses `linux/runner/worker_launcher.cpp` to
start only the packaged `bundle/lib/LestangPdfEditorWorker`. Dart never supplies
an executable path. The launcher validates the request, creates a private
temporary directory below an absolute `TMPDIR` with `/tmp` as the fallback, forks
the worker in a new process group, drains stdout and
stderr without retaining hostile text, enforces an outer wall-clock watchdog
and kills the process group on timeout.

With `--result-json PATH`, the worker writes a bounded structured result with
the job id, role, pid, exit code, error code and message. It never writes input
or output paths into that record. The launcher accepts at most 16 KiB and
reports `worker_unavailable`, `worker_result_missing`, `worker_result_invalid`
or `job_timeout` explicitly. There is no Dart or in-process fallback. Render,
OCR and image handlers remain unregistered.

## Command line

```text
LestangPdfEditorHelper --job-id ID --role render|ocr|image|network \
  --input PATH --output PATH [--memory-mib N] [--cpu-seconds N] \
  [--max-input-bytes N] [--max-output-bytes N] [--max-processes N] \
  [--wall-clock-seconds N] [--build-mode debug|profile|release] \
  [--total-ram-mib N] [--result-json PATH]
```

`total_ram_mib = 0` means that the RAM probe is unavailable. The Linux memory
policy then uses the Windows fallback reference.

`max_output_bytes = 0` selects the 1 MiB platform default. Linux enforces a
`RLIMIT_FSIZE`; `SIGXFSZ` returns `output_too_large`.
`wall_clock_seconds = 0` means that no worker-internal wall-clock deadline is
requested. The lot 578 launcher still applies its own 300-second outer watchdog
when the caller leaves this value at zero.

`cpu_seconds = 0` means that no CPU limit is requested. Linux sets the soft
`RLIMIT_CPU` deadline to `cpu_seconds` and the hard deadline one second later.
A soft `SIGXCPU` result returns `cpu_timeout`; a hard `SIGKILL` remains a refused job.

## Logs

Refusals are structured JSON on stderr with an ISO 8601 UTC timestamp, job id,
pid, role, stage and error code. Hostile paths, file contents and secrets are
never logged. An unsafe job id is replaced by `invalid`.

## Tests

`native/worker/job_smoke.cpp` pins validation, explicit backend authorization,
mandatory capabilities, the fail-closed exit code and refusal-log privacy.
`native/common/resource_limits_smoke.cpp` pins the Windows-compatible Linux
address-space policy. The Linux job smoke covers the production adapter and
the network SHA-256 handler end to end. The lot 578 launcher smoke covers the
structured result protocol, missing worker, missing result, hostile render
refusal and process-group watchdog, and the Flutter Linux build packages and
executes the worker self-test.

The Windows native-msvc job also compiles and runs this smoke with MSVC, so
the shared memory policy and measurement JSON are validated on that toolchain.

The Linux native CI job also compiles and runs the standalone
`native/worker/main.cpp --self-test` binary. It links no production backend
and no render, OCR or image handler. The standalone self-test links the native
network SHA-256 handler and checks its bounded input/output contract with a
synthetic input.
The native-mingw CI job cross-compiles the portable worker translation units
with the Windows ABI. This is a compile-only alignment check: it does not
register a Windows production backend or enable a role handler.

## Windows self-test target

The standalone `windows/worker/CMakeLists.txt` project defines
`LestangPdfEditorWorker`. The `windows-build` CI job configures it in
`worker-build`, compiles it explicitly with MSVC and runs `--self-test`.
The target links the portable worker sources, bounded job I/O, the native
network SHA-256 handler and the native crypt core. It registers no production
backend and no render, OCR or image handler.
If CMake is unavailable, the CI selects the MSVC developer environment and
compiles the same sources directly with the same warning policy.

No Windows production backend or role handler is registered.

## macOS self-test and packaging

The macOS CI validates the embedded helper signature, entitlements, and dynamic
dependencies. It also compiles and runs `native/worker/main.cpp --self-test`
as a standalone unsandboxed binary, because a helper with App Sandbox
inheritance is intended to be launched by the sandboxed app rather than from a
terminal. The embedded helper itself is not executed by CI.

The Helper target links the portable callback registry, bounded job I/O and
the native network SHA-256 handler. No macOS production backend is registered
by this linkage: RunJob still fails closed, and render, OCR and image handlers
remain unavailable.

The standalone self-test also exercises the native network SHA-256 handler
with synthetic bounded input and output files. It also covers CLI overflow and
the remaining resource limit validation pins for
input size, process count, memory range and total RAM.

The standalone self-test also pins that render, OCR and image handlers are
absent and that a render job is refused with `role_handler_unavailable`.

## macOS App Sandbox probe (lot 589)

The debug app accepts `--macos-app-sandbox-probe`. Launch the real app binary
directly after `flutter build macos --debug --no-pub`:

    "build/macos/Build/Products/Debug/LestangPdfEditor.app/Contents/MacOS/LestangPdfEditor" --macos-app-sandbox-probe

The app starts the embedded helper with `--app-sandbox-probe`, sets `TMPDIR` to
the app container temporary directory, and applies a 30-second outer timeout.
The probe is test-only: it does not register a production backend or a hostile
role handler.

The probe writes these files in the app container temporary directory:

- `lestang-macos-app-sandbox-probe.json`
- `lestang-macos-app-sandbox-probe.log`

For the default debug bundle identifier, the directory is
`~/Library/Containers/com.example.lestangOutils/Data/tmp`.

The JSON reports filesystem, network, process creation, CPU, memory and
wall-clock results. `ok:true` requires every mandatory check to pass.
`fork_eagain_not_per_job` is never accepted as a per-job process limit because
Darwin counts `RLIMIT_NPROC` per user. `fork_unavailable` means that the
child-based CPU, memory and wall-clock probes could not run; it is not a pass.

App Sandbox inheritance only carries static entitlements. User-selected
PowerBox access must be tested separately by opening a real document after the
production backend is implemented.
