# Linux native sandbox backend

This directory contains the Linux security boundary for native workers. It is
not wired to hostile jobs yet: the portable worker still refuses valid jobs
with `sandbox_backend_unavailable` until the backend is integrated and its
runtime smoke passes on every Linux runner.

## Current boundary

`ApplySandbox` must be called in a dedicated child process before any untrusted
input is opened. It applies, in order:

- `no_new_privs`;
- an unprivileged user namespace mapped to the current user;
- private mount, network, IPC, and UTS namespaces;
- a Landlock ruleset that permits the handled write operations only beneath
  the job workdir;
- a seccomp BPF filter that refuses socket and administration syscalls.

The Landlock ABI is probed at runtime. Newer header flags are requested only
when the running kernel supports them. Any unavailable mandatory mechanism
returns `false`; there is no unsandboxed fallback.

The current foundation does not create a PID namespace in `ApplySandbox`.
The future job launcher must create the PID namespace and fork the actual job
child after applying this backend, then wait for that child and propagate its
exit status.

## Smoke tests

`sandbox_smoke.cpp` runs isolated children and pins four runtime properties:

- `no_new_privs` is set;
- network socket creation is refused;
- writing outside the workdir is refused;
- writing inside the workdir is allowed.

Logs are structured English diagnostics. Hostile paths, file contents, and
secrets are never included. CI compiles and runs this smoke before the native
crypt core so an unavailable kernel security mechanism reddens the run instead
of silently disabling the sandbox.
