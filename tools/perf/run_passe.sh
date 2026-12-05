#!/bin/sh
# The harness of the perf campaign of the PDF scanner
# ( protocol docs/PROTOCOLE-PERF-SCANNER.md, annexe B ): chains the
# passes of one machine with the pauses of section 5, one JSON per
# ( machine, pass ) under tools/perf/results/.
#
# Run from the root of the repo, in a terminal, machine at rest
# ( power plugged, every other application closed, corpus folder
# out of every sync, no cloud folder ).
#
#   J2 on machine B:   ./tools/perf/run_passe.sh --machine B-neo --model "MacBook Neo ( A18 Pro )" --ram 8 --phase J2
#   J3 on machine B:   ( reboot first, the P5 run 1 must stay cold )
#                      ./tools/perf/run_passe.sh --machine B-neo --model "MacBook Neo ( A18 Pro )" --ram 8 --phase J3
#   one pass only:     ./tools/perf/run_passe.sh --machine B-neo --passe P2
#   verify the corpus: ./tools/perf/run_passe.sh --verify

set -e

MACHINE="B-neo"
MODEL=""
RAM=""
PHASE="J2"
PASSE=""
CORPUS="tools/perf/corpus"
RESULTS="tools/perf/results"
SEED=20261206
PAUSE=30
VERIFY=0
VM=""

while [ $# -gt 0 ]; do
  case "$1" in
    --machine) MACHINE="$2"; shift 2 ;;
    --model) MODEL="$2"; shift 2 ;;
    --ram) RAM="$2"; shift 2 ;;
    --phase) PHASE="$2"; shift 2 ;;
    --passe) PASSE="$2"; shift 2 ;;
    --corpus) CORPUS="$2"; shift 2 ;;
    --results) RESULTS="$2"; shift 2 ;;
    --seed) SEED="$2"; shift 2 ;;
    --pause) PAUSE="$2"; shift 2 ;;
    --vm) VM="$2"; shift 2 ;;
    --verify) VERIFY=1; shift ;;
    *) echo "unknown argument $1"; exit 2 ;;
  esac
done

if [ ! -f "tools/perf/bench.dart" ]; then
  echo "run from the root of the repo ( tools/perf/bench.dart not found )"
  exit 2
fi
if [ "$PHASE" != "J1" ] && [ "$PHASE" != "J2" ] && [ "$PHASE" != "J3" ]; then
  echo "unknown phase $PHASE ( J1 | J2 | J3 )"
  exit 2
fi

if [ "$VERIFY" = "1" ]; then
  echo "==> verify of the corpus copy"
  dart run tools/perf/corpus/make_manifest.dart --mode verify --corpus "$CORPUS" --seed "$SEED"
fi

if [ -n "$PASSE" ]; then
  PASSES="$PASSE"
elif [ "$PHASE" = "J3" ]; then
  PASSES="P5"
else
  PASSES="P0 P1 P2 P3 P4"
fi

mkdir -p "$RESULTS"
echo "machine $MACHINE, passes: $PASSES"
echo "reminders of the protocol: every other application closed, no cloud folder, the fanless throttling is measured, not fought"
if [ "$PHASE" = "J3" ]; then
  echo "P5: this machine must have been RESTARTED before this command ( the run 1 is the cold one )"
fi

LAST=$(echo "$PASSES" | awk '{print $NF}')

for p in $PASSES; do
  out="$RESULTS/${MACHINE}_${p}.json"
  if [ -f "$out" ]; then
    echo "==> $p: $out ALREADY EXISTS, it is renamed $out.old ( the results are never edited by hand )"
    mv -f "$out" "$out.old"
  fi
  echo "==> $p -> $out"
  # Every option is quoted: the model carries spaces and
  # parentheses; an empty option is read as absent by the bench.
  dart run tools/perf/bench.dart \
    --corpus "$CORPUS" \
    --passe "$p" \
    --seed "$SEED" \
    --out "$out" \
    --machine "$MACHINE" \
    --model "$MODEL" \
    --ram "$RAM" \
    --vm "$VM"
  if [ "$p" != "$LAST" ]; then
    echo "pause $PAUSE s between the passes"
    sleep "$PAUSE"
  fi
done
echo "done: the JSON of the passes are in $RESULTS, commit them"
