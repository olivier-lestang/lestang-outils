# ADR 0008: Arbitrate the memory of the WSL band and version its units

## Status

Accepted

## Context

The CI walks eight `analyze-and-test` shards and three native jobs on the
self-hosted WSL band of the PC. On the 23rd of December the band counted
eight agents inside one VM without a `.wslconfig`: the VM lived on the
invisible default of 15 GiB, the waves of the lot 578 filled the memory, the
kernel killed a `Runner.Listener` and systemd stopped the unit, so GitHub
answered "The operation was canceled" on shards that never failed a test.
The scattered installers of the PC also answered three inventories: the
floor said four agents, the first setup said five, the setup of the eighth
said eight.

## Decision

Arbitrate the band explicitly. The `.wslconfig` of the profile caps the VM
at `memory=20GB` and `swap=8GB`, the band walks six agents
(`AGENT_COUNT=6` in `tools/ci/setup-wsl-agents.sh`), and the CI keeps its
eight shards: six agents answer the first wave, the last two shards queue
behind them.

The canonical installer `tools/ci/setup-wsl-agents.sh` registers the
agents, installs the services and writes one systemd drop-in per unit
(`<unit>.d/oom.conf`): `OOMScoreAdjust=-500`,
`Restart=on-failure`, `RestartSec=10`, `StartLimitBurst=5`,
`StartLimitIntervalSec=60`, `After=` and `Wants=network-online.target`.
The installer is idempotent: an unchanged drop-in answers nothing, a changed drop-in walks
one `daemon-reload`, an active unit is never restarted by the script.

Amended by lot 590 ( the 24th of December ): the first drop-in carried
a nonexistent OOM policy directive and a second `ExecStart=` beside the
single one of the base unit. systemd refused every unit as a
bad-setting at the next WSL boot and the six agents stayed offline.
The drop-in no longer walks an OOM policy nor an `ExecStart=` of its
own: the base unit of `svc.sh` keeps its single `ExecStart=`. The
anti-double listener lock of the first drop-in never cold-started and
stays out until a cold-start test proves it.

Doctrine: a fast `Restart=` never saves the running job. Restarting a
service with a job in flight cancels the job; the units exist to prevent
the death of the listener, not to resurrect it fast.

## Consequences

The kernel never feeds a shard with the listener, an OOM child never stops
the unit, and a dead listener walks back in ten seconds. The drop-ins posed
by hand on the eight former units are superseded by the versioned drop-in
of the script, which converges the six kept agents on the first run.

Recreating an agent is a walk of the installer again ( the drop-in and the
count come back alone ). The scattered inventories of the PC
(`C:\actions-runner`) are obsolete. Runner routing, the eight shards, the
CI job graph and the `changes`/`runners` roots are unchanged.
