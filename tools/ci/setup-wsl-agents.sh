#!/bin/bash
# Lot 579: the canonical, versioned and idempotent installer of the
# WSL band of the PC ( the agents 9800X3D-WSL-1..AGENT_COUNT ). The
# scattered copies of the PC answered three inventories ( the floor
# said four, the first setup said five, the setup of the eighth said
# eight ), this script is the only one that counts: AGENT_COUNT
# below is the band, provision-linux-house.sh answers the floor,
# svc.sh answers the service.
#
# Doctrine, born on the OOM of the 23rd of December: a fast Restart
# never saves the running job, a restart of a service with a job in
# flight cancels the job. The units exist to prevent the death of
# the listener, not to resurrect it fast. The drop-in below answers:
#   - OOMScoreAdjust=-500: the kernel never feeds a shard with the
#     listener, an OOM child never stops the unit;
#   - Restart=on-failure, RestartSec=10, StartLimitBurst=5,
#     StartLimitIntervalSec=60: a dead listener walks back in ten
#     seconds, five failed walks stop the storm;
#   - After= and Wants=network-online.target: the listener never
#     starts before the network;
#   - no ExecStart= of its own: the base unit of svc.sh already answers
#     one ( runsvc.sh ), and systemd refuses a second ExecStart= unless
#     Type=oneshot. Lot 590: the bad-setting of the 24th kept the six
#     agents offline at the next WSL boot. The nonexistent OOM policy
#     directive is retired too. The anti-double listener lock of the
#     lot 579 never cold-started and stays out until a cold-start test.
#
# The band lives inside one VM of WSL: the .wslconfig of the profile
# ( memory=20GB, swap=8GB ) arbitrates the VM, AGENT_COUNT=6
# arbitrates the band ( the OOM of the 23rd walked eight agents on
# the invisible default of 15GB ). The CI never counts the band:
# the eight shards and the three native jobs queue behind six
# agents in two waves.
#
# Usage, from the home of the WSL user:
#   bash tools/ci/setup-wsl-agents.sh           # doctrine refresh only
#   bash tools/ci/setup-wsl-agents.sh <JETON>   # also registers the missing agents
# Idempotence: an unchanged drop-in answers nothing ( no write, no
# daemon-reload ), a changed drop-in walks the write and exactly
# one daemon-reload, an active unit is never restarted here ( the
# restart of a changed active unit is a hand walk, after the job ).
# SPDX-License-Identifier: MIT.
set -euo pipefail

AGENT_COUNT=6
URL="https://github.com/olivier-lestang/lestang-outils"
TARBALL="$HOME/actions-runner-1/actions-runner-linux-x64-2.338.2.tar.gz"
UNIT_PREFIX="actions.runner.olivier-lestang-lestang-outils.9800X3D-WSL-"
TOKEN="${1:-}"
changed=0

if [ -z "$TOKEN" ] && [ -n "${GITHUB_RUNNER_TOKEN:-}" ]; then
  TOKEN="$GITHUB_RUNNER_TOKEN"
fi

for i in $(seq 1 "$AGENT_COUNT"); do
  D="$HOME/actions-runner-$i"
  NAME="9800X3D-WSL-$i"
  UNIT="$UNIT_PREFIX$i.service"
  DROPIN="/etc/systemd/system/$UNIT.d/oom.conf"

  mkdir -p "$D"
  if [ ! -f "$D/config.sh" ]; then
    if [ ! -f "$TARBALL" ]; then
      echo "ERROR: the runner archive is missing at $TARBALL"
      exit 1
    fi
    tar xzf "$TARBALL" -C "$D"
  fi

  if [ ! -f "$D/.runner" ]; then
    if [ -z "$TOKEN" ]; then
      echo "ERROR: the agent $NAME is not registered and no token walked the call"
      echo "Usage: bash $0 <JETON>   ( Settings, Actions, Runners, New self-hosted runner )"
      exit 1
    fi
    ( cd "$D" && ./config.sh --url "$URL" --token "$TOKEN" --name "$NAME" \
        --labels "self-hosted,Linux,X64" --unattended --replace )
  else
    echo "  agent $i: already registered"
  fi

  ( cd "$D" && sudo ./svc.sh install >/dev/null 2>&1 || true )

  BODY="[Unit]
After=network-online.target
Wants=network-online.target
StartLimitBurst=5
StartLimitIntervalSec=60

[Service]
Restart=on-failure
RestartSec=10
OOMScoreAdjust=-500
"
  if sudo test -f "$DROPIN" && printf '%s' "$BODY" | sudo diff -q - "$DROPIN" >/dev/null 2>&1; then
    echo "  agent $i: doctrine already in place, nothing to do"
  else
    sudo mkdir -p "/etc/systemd/system/$UNIT.d"
    printf '%s' "$BODY" | sudo tee "$DROPIN" >/dev/null
    changed=1
    echo "  agent $i: doctrine written to $UNIT.d/oom.conf"
  fi
done

if [ "$changed" = 1 ]; then
  sudo systemctl daemon-reload
fi

for i in $(seq 1 "$AGENT_COUNT"); do
  UNIT="$UNIT_PREFIX$i.service"
  if systemctl is-active --quiet "$UNIT"; then
    echo "  agent $i: active, NOT restarted here ( a restart cancels the running job )"
  else
    sudo systemctl start "$UNIT"
    echo "  agent $i: started"
  fi
done

echo "the band answers $AGENT_COUNT agents inside the arbitrated VM"
