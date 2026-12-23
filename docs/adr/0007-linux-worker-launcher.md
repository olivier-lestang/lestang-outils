# ADR 0007: Launch the packaged Linux worker through a Flutter channel

## Status

Accepted

## Context

Lot 577 builds `LestangPdfEditorWorker` in the real Linux runner project, but the
Flutter application has no native route that can start it. A Dart process launch
would bypass the packaged-worker boundary and could silently become an
in-process fallback. The worker also needs a structured result channel and an
outer watchdog so a broken child cannot block the runner indefinitely.

## Decision

Add `linux/runner/worker_launcher.cpp` to the runner. The native launcher
validates the portable `JobRequest`, resolves an executable that is a regular
executable file, and creates a private temporary directory.
The private directory is created below `TMPDIR` when that variable is an absolute
path, with `/tmp` as the fallback, so a full WSL `/tmp` does not break the launcher. The Flutter channel
`linux_worker` never accepts an executable path from Dart: it derives
`LestangPdfEditorWorker` beside `/proc/self/exe` in `bundle/lib`.

The launcher forks the packaged worker in a new process group, drains stdout and
stderr without retaining hostile text, enforces a wall-clock watchdog, kills the
process group on timeout and reads at most 16 KiB of structured JSON. The worker
accepts `--result-json PATH` and writes a bounded result containing the job id,
role, pid, exit code, error code and message, but never input or output paths.
Missing executables, missing results, malformed results and timeouts have
explicit error codes. There is no Dart or in-process fallback.

The channel runs the launcher on a GLib worker thread and responds on the main
context. The Dart client in `lib/core/os_sandbox/src/linux_worker_client.dart`
decodes the structured result and returns an explicit error for an unavailable
channel or malformed answer.

The `native-linux` CI job compiles and runs launcher smokes for invalid requests,
a missing worker, network SHA-256 success, render refusal, a missing result and
a timeout. Shard 0 also runs `flutter build linux --debug` and executes the
packaged worker self-test. Render, OCR and image handlers remain unregistered
and return `role_handler_unavailable`.

## Consequences

A Dart caller can invoke the packaged Linux worker without spawning an
arbitrary executable or bypassing its sandbox. The network role can be validated
end to end while hostile roles remain fail-closed. Wiring a specific PDF feature
to this client and verifying the bundle on a physical Linux machine remain
separate work.

The profile does not use `RLIMIT_NPROC`. Existing memory limits, runner routing,
existing CI job timeouts and the eight `changes`/`runners` dependencies are
unchanged. No Dart twin is removed by this lot.
