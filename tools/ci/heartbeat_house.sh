#!/usr/bin/env bash
# Lot 573: the single heartbeat clock of the house walks on the
# MacBook, never in the GitHub queue. Every five minutes the
# script proves the local macOS agents, pushes the macOS branch
# itself, then dispatches the two remaining targets so their proof
# still runs end to end on the agents of the fixed PC. The ARM64
# target is never dispatched: the VM is retired and a dead label
# would only stack a mute queue.
# Lot 575: the house run now walks the macOS band too, the tick
# line of the local journal carries the boot time of the machine,
# and every heartbeat commit stamps its origin ( from house ).
# Usage: heartbeat_house.sh (no arguments, launchd runs it)
# The GitHub CLI must answer gh auth token.
# SPDX-License-Identifier: MIT.
set -euo pipefail

repository='olivier-lestang/lestang-outils'

boot_epoch="$(sysctl -n kern.boottime 2>/dev/null | sed -n 's/.*sec = \([0-9]\{1,\}\).*/\1/p' || true)"
if [ -n "$boot_epoch" ] && boot_utc="$(date -u -r "$boot_epoch" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)"; then
  echo "heartbeat house tick $(date -u +%Y-%m-%dT%H:%M:%SZ) host $(hostname -s) boot $boot_utc"
else
  echo "heartbeat house tick $(date -u +%Y-%m-%dT%H:%M:%SZ) host $(hostname -s) boot unknown"
fi

# The local proof: the runner agents must live on this machine,
# or the macOS branch would prove a dead band.
test "$(uname -s)" = "Darwin"
listeners="$(pgrep -f 'Runner.Listener' | wc -l | tr -d ' ')"
if [ "$listeners" -lt 1 ]; then
  echo "no runner listener answers, the heartbeat stays still" >&2
  exit 1
fi

token="$(gh auth token)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git clone -q --depth 1 \
  "https://x-access-token:${token}@github.com/${repository}.git" "$work"
cd "$work"
git checkout -q -B runner-heartbeat-macos
git config user.name heartbeat
git config user.email "heartbeat@users.noreply.github.com"
git commit -q --allow-empty -m "heartbeat $(date -u +%Y-%m-%dT%H:%M:%SZ) from house"
git push -q -f origin runner-heartbeat-macos

# Lot 575: one dispatch with the house target walks the three
# living bands in a single run: ping-macos answers on the agents
# of this machine, ping-windows and ping-linux-x64 on the agents
# of the fixed PC; a machine that answers nothing lets its
# branch stale.
gh workflow run heartbeat.yml --repo "$repository" --ref main -f target=house -f source=house
