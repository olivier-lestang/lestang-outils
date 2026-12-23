# Linux native sandbox backend

This directory contains the Linux security boundary for native workers. The
production adapter registers `kLinuxLandlockSeccomp` with the portable worker
when it is linked. A job still fails closed when the adapter or its role
handler is absent.

## Current `landlock_seccomp` profile

The unprivileged profile does not claim user, mount, PID namespace or cgroup
isolation:

- `no_new_privs` is set before any untrusted input is opened;
- a Landlock ruleset permits the handled write operations only beneath the
  dedicated job workdir;
- a seccomp BPF filter refuses socket and administration syscalls, including
  credential-changing calls;
- `RLIMIT_AS` enforces the address-space limit derived from the Windows
  compatibility reference;
- with `max_processes = 1`, a stacked seccomp filter refuses `fork`, `vfork`
  and `clone` without `CLONE_THREAD`. `clone3` answers `ENOSYS` so the C library
  falls back to the filtered `clone` path. Threads remain allowed.

`RLIMIT_NPROC` is never used: it is a per-user limit, not a per-job limit.
`max_processes > 1` is refused with `process_limit_unavailable` because this
profile has no delegable cgroup v2 `pids` controller. The compatibility
`RunSandboxed` entry point keeps `max_processes = 0` for escape probes only.

The Landlock ABI is probed at runtime. Any unavailable mandatory mechanism
returns `false`; there is no unsandboxed fallback.

## Launcher and production adapter contract

`RunSandboxedWithLimits` forks a dedicated child, applies CPU, address-space,
Landlock and seccomp limits before calling the child callback, waits for that
child, and propagates its exit status. The parent process is never sandboxed.
A setup failure exits the child instead of running the callback without the
boundary.

`RunLinuxJobBackend` validates the request, resolves the Windows-compatible
memory policy and refuses unsupported process counts before opening job files.
The parent copies bounded input into a dedicated workdir. The child runs
`RunJobCallback`; a bounded result file preserves structured callback refusals.
On success, the parent copies the bounded output to the requested path and
removes the workdir.

`native/worker/job_callback.cpp` is a role-handler registry, not an implicit
copy implementation. The network role links a real SHA-256 hex handler. Render,
OCR and image roles remain `role_handler_unavailable` until their native
handlers are linked.

## Runner target and packaging (lot 577)

The real Linux runner CMake project builds `LestangPdfEditorWorker` with this
adapter and installs it as `bundle/lib/LestangPdfEditorWorker` beside the runner
through the CMake install rule.
The `native-linux` CI job compiles the same translation units as a standalone
production CLI and executes the network role through `RunJob`. Render, OCR and
image roles remain `role_handler_unavailable`; no hostile handler is enabled.

## Runner launcher and Flutter channel (lot 578)

`linux/runner/worker_launcher.cpp` is linked into the runner and registered on
the `linux_worker` method channel. The channel derives the worker beside
`/proc/self/exe`; Dart cannot choose another executable. The launcher validates
the portable request, uses a private temporary directory and a new process
group, drains worker output without retaining hostile text and enforces an
outer watchdog. A bounded `--result-json` record carries the structured result
without input or output paths. Missing workers, missing or malformed results
and timeouts fail closed. The native smoke and the real Flutter Linux build
cover the route; render, OCR and image handlers remain disabled.

## Smoke tests

`sandbox_smoke.cpp` runs isolated children and pins `no_new_privs`, network
refusal, outside-workdir write refusal and inside-workdir write permission.
It also pins `ptrace` and `process_vm_writev` refusal and proves that a
symlink beneath the workdir cannot create or modify a file outside it.

`sandbox_job_smoke.cpp` pins bounded copy, input-size enforcement, CPU timeout,
exit-code propagation and the explicit refusal of `max_processes > 1`. It also
proves that `fork` is refused, a thread is allowed, a large allocation fails
under `RLIMIT_AS`, and the production adapter computes the expected SHA-256 for
a hostile job. Missing handlers and memory below the Windows reference are
refused without creating output.

Logs are structured English diagnostics. Hostile paths, file contents and
secrets are never included. CI compiles and runs these smokes before the native
crypt core so an unavailable kernel security mechanism reddens the run instead
of silently disabling the sandbox.
