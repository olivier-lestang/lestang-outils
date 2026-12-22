# Linux native sandbox backend

This directory contains the Linux security boundary for native workers. It is
not wired to hostile jobs yet: the portable worker still refuses valid jobs
with `sandbox_backend_unavailable` until the backend is integrated and its
runtime smoke passes on every Linux runner.

## Current `landlock_seccomp` profile

The `LinuxVM` CI runner refuses unprivileged user namespace mapping
(`unshare -Ur` returns `EPERM`) and does not provide `newuidmap`. This backend
therefore uses an explicit `landlock_seccomp` profile and does not claim
user, mount, or PID namespace isolation:

- `no_new_privs` is set before any untrusted input is opened;
- a Landlock ruleset permits the handled write operations only beneath the job
  workdir;
- a seccomp BPF filter refuses socket and administration syscalls, including
  credential-changing calls.

The Landlock ABI is probed at runtime. Any unavailable mandatory mechanism
returns `false`; there is no unsandboxed fallback. A future profile can add
namespaces on runners where unprivileged namespace creation is permitted.

## Launcher contract

`RunSandboxed` forks a dedicated child, applies the profile before calling the
child callback, waits for that child, and propagates its exit status. The
parent process is never sandboxed. A setup failure exits the child instead of
running the callback without the boundary.

`RunSandboxedWithLimits` applies `RLIMIT_CPU` in the dedicated child. A
nonzero `max_processes` is refused with `process_limit_unavailable` because
the `landlock_seccomp` profile has no per-job process namespace or cgroup.
The compatibility `RunSandboxed` entry point remains for escape probes and
requests no execution limits.

`sandbox_job_smoke.cpp` also runs the portable, smoke-only
`RunJobCallback` beneath the workdir boundary and verifies that a
non-zero callback exit code is propagated to the parent. The callback
never runs if profile setup fails. It validates the portable job request
and enforces `max_input_bytes`; the smoke also pins the CPU timeout and
the explicit refusal of unsupported process limits. It is not used by the
production `RunJob` API, which remains fail-closed. Memory limits are
not enforced by this smoke and must be implemented and measured before
hostile jobs are enabled.

## Smoke tests

`sandbox_smoke.cpp` runs isolated children and pins four runtime properties:

- `no_new_privs` is set;
- `sandbox_job_smoke.cpp` proves the portable smoke-only input/output
  callback, input-size enforcement, CPU timeout and exit-code propagation;
  unsupported process limits are refused; the production `RunJob` remains
  fail-closed;
- network socket creation is refused;
- writing outside the workdir is refused;
- writing inside the workdir is allowed.

Logs are structured English diagnostics. Hostile paths, file contents, and
secrets are never included. CI compiles and runs this smoke before the native
crypt core so an unavailable kernel security mechanism reddens the run instead
of silently disabling the sandbox.
