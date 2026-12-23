#!/usr/bin/env bash
# Lot 575: installs the heartbeat LaunchAgent from the versioned
# copy of the repository. The installed plist stays byte-identical
# to tools/ci/com.lestang.heartbeat.plist and the installer is
# idempotent, so migrating the clock to another Mac is a clone plus
# this one command. The plist runs the script of the clone at
# ~/lestang-outils: the guard fails loudly before touching launchd
# when the clone lives elsewhere.
# Usage: bash tools/ci/install_heartbeat_launchagent.sh
# SPDX-License-Identifier: MIT.
set -euo pipefail

script="$HOME/lestang-outils/tools/ci/heartbeat_house.sh"
if [ ! -f "$script" ]; then
  echo "the versioned plist expects the clone at ~/lestang-outils" >&2
  exit 1
fi

here="$(cd "$(dirname "$0")" && pwd)"
plist="$here/com.lestang.heartbeat.plist"
plutil -lint "$plist"

mkdir -p "$HOME/Library/LaunchAgents"
dest="$HOME/Library/LaunchAgents/com.lestang.heartbeat.plist"
cp "$plist" "$dest"

uid="$(id -u)"
launchctl bootout "gui/$uid" "$dest" 2>/dev/null || true
launchctl bootstrap "gui/$uid" "$dest"
launchctl print "gui/$uid/com.lestang.heartbeat"
echo "heartbeat LaunchAgent installed from the repository copy"
