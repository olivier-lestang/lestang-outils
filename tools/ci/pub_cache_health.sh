#!/bin/bash
# Lot 588: the pub-cache health walk of the local Dart/Flutter caches.
# Signature of a corrupted cache ( the empty-file incident of the
# 23rd ): flutter test dies at LOADING with compilation errors INSIDE
# third-party packages ( Type X not found, a part without part of ),
# while the CI stays green on the same tree, and the cache holds files
# at 0 bytes from an interrupted mass write ( a sleep, a reboot or a
# full disk during a pub get or a Flutter upgrade ).
#
# Usage:
#   bash tools/ci/pub_cache_health.sh            # check only, default
#   bash tools/ci/pub_cache_health.sh --repair   # targeted repair
# The repair NEVER walks a global cache repair: it drops only the
# packages that hold an empty file, then a pub get re-downloads them
# alone. Guards, in order:
#   - the disk: the repair refuses when the cache filesystem is nearly
#     full ( a full disk is the cause, the repair would re-corrupt );
#   - the sleep: on macOS the repair refuses on battery ( the lid
#     closing is the classic interrupter );
#   - the running pub: the repair refuses while a pub get, a pub
#     upgrade, a flutter upgrade or a dart pub walks ( two writers
#     never share the cache ).
# A pub get alone repairs NOTHING: the packages are present, so they
# are not re-downloaded. The empty files are the signature, the
# targeted removal is the repair. SPDX-License-Identifier: MIT.
set -euo pipefail

MODE=check
for arg in "$@"; do
  case "$arg" in
    --check) MODE=check ;;
    --repair) MODE=repair ;;
    *) echo "Usage: bash $0 [--check|--repair]"; exit 1 ;;
  esac
done

CACHE_ROOT="${PUB_CACHE:-$HOME/.pub-cache}"
HOSTED="$CACHE_ROOT/hosted/pub.dev"

if [ ! -d "$HOSTED" ]; then
  echo "no hosted cache at $HOSTED, nothing to walk"
  exit 0
fi

# Guard 1: the disk of the cache filesystem.
TOTAL_KB=$(df -k "$HOSTED" | awk 'NR==2 {print $2}')
FREE_KB=$(df -k "$HOSTED" | awk 'NR==2 {print $4}')
if [ "$FREE_KB" -lt 1048576 ] || [ "$((FREE_KB * 100 / TOTAL_KB))" -lt 5 ]; then
  echo "REFUSED: the cache filesystem is nearly full ($FREE_KB Ki free)."
  echo "Free the disk first ( df -h $HOSTED ), then walk the script again."
  exit 1
fi

# Guard 2: the sleep of a laptop on battery ( macOS ).
if [ "$(uname)" = "Darwin" ] && [ "$(pmset -g batt | awk 'NR==2 {print $4}')" = "Battery" ]; then
  echo "REFUSED: the Mac is on battery, the lid can close during the repair."
  echo "Plug the Mac on AC before the repair."
  exit 1
fi

# Guard 3: no other pub writer in flight.
if ps aux | grep -E '[p]ub (get|upgrade)|[f]lutter upgrade|[d]art pub' >/dev/null 2>&1; then
  echo "REFUSED: a pub write walks already:"
  ps aux | grep -E '[p]ub (get|upgrade)|[f]lutter upgrade|[d]art pub'
  exit 1
fi

EMPTY=$(find "$HOSTED" -type f -size 0 | wc -l | tr -d ' ')
echo "empty files in the hosted cache: $EMPTY"
if [ "$EMPTY" = "0" ]; then
  echo "the cache is clean"
  exit 0
fi

if [ "$MODE" = "check" ]; then
  echo "walk --repair to fix; a pub get alone repairs nothing"
  find "$HOSTED" -type f -size 0 | head -20
  exit 1
fi

# The targeted repair: only the packages that hold an empty file.
PACKAGES=$(mktemp)
find "$HOSTED" -type f -size 0 | while read -r f; do
  rel="${f#"$HOSTED"/}"
  echo "${rel%%/*}"
done | sort -u > "$PACKAGES"
echo "packages to re-download: $(wc -l < "$PACKAGES" | tr -d ' ')"
while read -r pkg; do
  [ -z "$pkg" ] && continue
  echo "  drop $pkg"
  rm -rf "$HOSTED/$pkg"
done < "$PACKAGES"
rm -f "$PACKAGES"

if [ ! -f pubspec.yaml ]; then
  echo "run the pub get from the project root ( pubspec.yaml missing )"
  exit 1
fi
if command -v flutter >/dev/null 2>&1; then
  flutter pub get
else
  dart pub get
fi

LEFT=$(find "$HOSTED" -type f -size 0 | wc -l | tr -d ' ')
echo "empty files after the repair: $LEFT"
[ "$LEFT" = "0" ]
