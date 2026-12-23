# The heartbeat of the house

Lot 573 moved the routine heartbeat out of the GitHub queue. One
machine, the MacBook, owns the only clock: a busy band never
queues the ping again, and no second scheduler can ever dispatch
it twice.

## The model

Every five minutes, a launchd timer on the MacBook runs
`tools/ci/heartbeat_house.sh`:

1. The script proves the local agents ( the `Runner.Listener`
   processes ) and pushes the empty commit to
   `runner-heartbeat-macos` itself.
2. The script dispatches ONE run through `gh workflow run`, with
   `-f target=house -f source=house`: inside that single run the
   `ping-windows` and `ping-linux-x64` jobs still run on the agents
   of the fixed PC, so the Windows and x64 proofs stay end to end.
3. The ARM64 target is never dispatched: the VM is retired, and a
   dead label would only stack a mute queue.

`heartbeat.yml` keeps no schedule. The four ping jobs answer an
explicit dispatch only: the Run workflow button stays the manual
diagnostic that proves the agents end to end. The probe of
`ci.yml` did not change: it still reads the four
`runner-heartbeat-*` branches with its fifteen-minute threshold,
and a stale branch still walks the band to the GitHub runners.

A machine that is off, or whose agents are dead, lets its branch
stale: the routing falls back to GitHub, honestly. The house
script pushes the macOS branch only when the local agents answer.

## Provenance of the ticks and pings

Every heartbeat commit carries its origin next to its UTC time:
`heartbeat <time> from <source>`. The house script stamps its own
push of `runner-heartbeat-macos` with `house`, and its dispatch
passes `-f target=house -f source=house`, so a `git log` on a
heartbeat branch answers where a ping came from. The `source`
input is optional: a manual Run workflow answers `manual` by
default, and the run page shows both inputs. The local journal
`/tmp/lestang-heartbeat.log` writes one line per tick with the
UTC time and the host, including the ticks that push nothing.

## The clock on the MacBook

`~/Library/LaunchAgents/com.lestang.heartbeat.plist`, with the
path adapted to the clone of the MacBook:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.lestang.heartbeat</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>-lc</string>
    <string>exec bash "$HOME/projects/lestang-outils/tools/ci/heartbeat_house.sh"</string>
  </array>
  <key>StartInterval</key>
  <integer>300</integer>
  <key>RunAtLoad</key>
  <true/>
  <key>StandardOutPath</key>
  <string>/tmp/lestang-heartbeat.log</string>
  <key>StandardErrorPath</key>
  <string>/tmp/lestang-heartbeat.err</string>
</dict>
</plist>
```

Then:

```bash
launchctl load -w ~/Library/LaunchAgents/com.lestang.heartbeat.plist
launchctl list | grep lestang
tail -f /tmp/lestang-heartbeat.log
```

`launchctl unload -w` removes the clock. The timer keeps no memory
resident between ticks: the script lives a few seconds, pushes,
then disappears.

## The single-clock rule

One machine answers one clock. The retired
`tools/ci/heartbeat_scheduler.dart` could run twice and dispatch
the ping twice; the launchd timer of the MacBook is the only
automatic source of heartbeats. Never run the house script by
hand in a loop, and never install a second timer: the Run
workflow button stays the manual diagnostic.

## Prerequisites

- `gh` authenticated on the MacBook ( `gh auth token` answers ).
- The clone of the repository on `main`, with
  `tools/ci/heartbeat_house.sh` present.
