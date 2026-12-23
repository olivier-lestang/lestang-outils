#!/bin/bash
# Lot 537: the floor of the Linux house of the CI. The six
# agents of the WSL band of the PC ( 9800X3D-WSL-1..6 ) share
# one system, the jobs of the band skip their apt provisioning
# on the machines of the house ( the gates runner.environment
# of ci.yml ), this script answers the floor ONCE: after a
# fresh install of the system, or when a lot adds a package
# of the band. Run by hand from the home of the WSL user, the
# sudoers of ci-apt answers the apt without a password:
#   bash tools/ci/provision-linux-house.sh
# Lot 579: the count of the band lives in
# tools/ci/setup-wsl-agents.sh, this script never counts the
# agents again.
# The jq of the floor answers the manifest: the setup.sh of
# flutter-action reads the versions of the channel through
# jq, a bare agent answers "jq not found" and the whole
# band dies in seconds ( the run 2307 of the 21st walked
# eight shards to that guard before their first test )
# SPDX-License-Identifier: MIT.
set -e
sudo apt-get update
sudo apt-get install -y \
  build-essential g++ cmake pkg-config perl xz-utils unzip jq \
  libgtk-3-dev libx11-dev libxi-dev ccache zlib1g-dev \
  g++-mingw-w64-x86-64 g++-mingw-w64-i686
echo "the floor of the house answers"
