# The heartbeat of the house

Lot 573 moved the routine heartbeat out of the GitHub queue. One
machine, the MacBook, owns the only clock: a busy band never
queues the ping again, and no second scheduler can ever dispatch
it twice. Lot 575 makes the single run of the tick walk every
living band and versions the LaunchAgent in the repository.

## The model

Every five minutes, a launchd timer on the MacBook runs
`tools/ci/heartbeat_house.sh`:

1. The script proves the local agents ( the `Runner.Listener`
   processes ) and pushes the empty commit to
   `runner-heartbeat-macos` itself: the branch stays fresh even
   when the two agents are busy with a big run.
2. The script dispatches ONE run through `gh workflow run`, with
   `-f target=house -f source=house`: inside that single run the
   `ping-macos`, `ping-windows` and `ping-linux-x64` jobs answer
   ( lot 575 ). The macOS ping walks the local agents, the Windows
   and x64 pings the agents of the fixed PC: every living band
   shows green with its provenance on the Actions page, and every
   proof stays end to end. When the macOS agents are busy, the
   concurrency group cancels the queued ping instead of stacking
   it, and the direct push of the script keeps the branch fresh.
3. The ARM64 target is never dispatched: the VM is retired, and a
   dead label would only stack a mute queue. The ARM64 ping keeps
   answering the manual diagnostic only, so its tile stays skipped
   on a tick run, by design.

`heartbeat.yml` keeps no schedule. The four ping jobs answer an
explicit dispatch only: the Run workflow button stays the manual
diagnostic that proves the agents end to end. The probe of
`ci.yml` did not change: it still reads the four
`runner-heartbeat-*` branches with its seven-minute threshold ( lot 589 ),
and a stale branch still walks the band to the GitHub runners.

A machine that is off, or whose agents are dead, lets its branch
stale: the routing falls back to GitHub, honestly. The house
script pushes the macOS branch only when the local agents answer.

## Provenance of the ticks and pings

Every heartbeat commit carries its origin next to its UTC time:
`heartbeat <time> from <source>`. The house script stamps its own
push of `runner-heartbeat-macos` with `from house`, and its
dispatch passes `-f target=house -f source=house`, so a `git log`
on a heartbeat branch answers where a ping came from. The
`source` input is optional: a manual Run workflow answers `manual`
by default, and the run page shows both inputs.

The local journal `/tmp/lestang-heartbeat.log` writes one line
per tick, including the ticks that push nothing:

```
heartbeat house tick 2026-12-23T12:31:44Z host MacBook boot 2026-12-23T08:42:10Z
```

The `boot` stamp is the boot time of the machine ( lot 575 ): a
tick seconds after the boot proves that the LaunchAgent ran the
script at the start of the session ( `RunAtLoad` ), and the space
between two ticks answers whether the machine slept.

## The clock on the MacBook, versioned in the repository

The LaunchAgent lives in the repository:
`tools/ci/com.lestang.heartbeat.plist` ( `StartInterval 300`,
`RunAtLoad`, logs in `/tmp/lestang-heartbeat.log` and `.err`,
the script of the clone at `~/lestang-outils` ). To install or
reinstall it, from the clone on `main`:

```bash
bash tools/ci/install_heartbeat_launchagent.sh
```

The installer is idempotent: it lints the plist, copies it to
`~/Library/LaunchAgents`, bootouts the previous agent if any, then
bootstraps the new one, which fires a tick at once ( `RunAtLoad` ).
The plist expects the clone at `~/lestang-outils`: the installer
fails loudly before touching launchd when the script is not
there. Migrating the clock to another Mac is therefore a clone,
a `gh auth login`, and the installer command.

To remove the clock:

```bash
launchctl bootout "gui/$(id -u)" ~/Library/LaunchAgents/com.lestang.heartbeat.plist
```

The timer keeps no memory resident between ticks: the script
lives a few seconds, pushes, then disappears.

## The single-clock rule

One machine answers one clock. The retired
`tools/ci/heartbeat_scheduler.dart` could run twice and dispatch
the ping twice; the launchd timer of the MacBook is the only
automatic source of heartbeats. Never run the house script by
hand in a loop, and never install a second timer: the Run
workflow button stays the manual diagnostic.

## The heartbeat keeps the disks honest

Lot 576 gives the heartbeat a housekeeping duty. Every ping prunes
the diagnostic logs of its own agent: the runner writes one log
per job under `$RUNNER_DIAGPATH` ( the `_diag` folder ) and never
grooms them, so every ping drops the files that are older than
fourteen days, through `find -mtime +14` on macOS and Linux
and a `LastWriteTime` filter on Windows. The log of the running
job is always fresh, so the prune never touches a live file.

The `flutter` action of the repository grooms the SDKs too: after
a valid setup it keeps exactly one `stable-*` SDK per agent, the
one named after the runner, and drops the stale siblings left by
a version bump. A failed setup never prunes anything, and the
saved cache stays the only SDK of the agent on the disk.

## The band of the PC: memory and units

Lot 579 arbitrates the band of the PC on paper and in one script. The
agents live inside one VM of WSL: the `.wslconfig` of the profile
arbitrates the VM ( `memory=20GB`, `swap=8GB` ) and
`tools/ci/setup-wsl-agents.sh` arbitrates the band ( `AGENT_COUNT=6` ).
The OOM of the 23rd of December killed a listener of the eight-agent
band on the invisible default of 15 GiB, and the jobs answered
"The operation was canceled" without a failed test.

Doctrine: a fast `Restart=` never saves the running job, a restart of
a service with a job in flight cancels the job. The units exist to
prevent the death of the listener, not to resurrect it fast. Each unit
carries the versioned drop-in of the installer:
`OOMScoreAdjust=-500` ( the kernel never feeds a shard with the listener ), `Restart=on-failure` and
`RestartSec=10`, `StartLimitBurst=5` and
`StartLimitIntervalSec=60`, `After=` and `Wants=network-online.target`. Lot 589 retires the nonexistent OOM policy directive and this second ExecStart: systemd
refused the units as a bad-setting at the next WSL boot and kept the six
agents offline. The drop-in never walks an ExecStart of its own, the base
unit of svc.sh keeps its single one. The
installer is idempotent and never restarts an active unit; the ADR 0008
records the boundary. The CI never counts the band: the eight shards
and the three native jobs queue behind six agents in two waves.

## Prerequisites

- `gh` authenticated on the MacBook ( `gh auth token` answers ).
- The clone of the repository on `main`, with
  `tools/ci/heartbeat_house.sh` present.
