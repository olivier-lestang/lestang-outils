#!/usr/bin/env python3
"""Lot 584: the LPT plan of the shards of the suite.

The longest processing time first walk keeps the six runners of the
Linux wave busy: the files walk by weight descending, every file
lands on the least loaded shard, the ties answer the lowest index,
and the whole walk answers the same plan on every machine ( the
weights come from the static Test Complexity Score of the lot 583,
never from the clock: the durations of a runner depend on the
runner, the TCS does not ). The plan itself rides the repo as
tools/ci/shard_plan.json, the CI reads the committed file, and the
rebuild answers the same bytes as long as the sources stand still.

    TCS = the weights of test_complexity.py ( lot 583 )
    plan = LPT ( TCS, 6 ): the balanced static repartition

Usage ( from the root of the repo ):
    python3 tools/ci/shard_plan.py                  # the plan as json
    python3 tools/ci/shard_plan.py --write         # tools/ci/shard_plan.json
    python3 tools/ci/shard_plan.py --plan tools/ci/shard_plan.json \
        --files-of 3                               # the files of the shard 3
SPDX-License-Identifier: MIT.
"""

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_complexity import complexity_of, score_text  # noqa: E402

DEFAULT_SHARDS = 6


def lpt(weights, shards):
    """Answer the LPT repartition of the weights on the shards.

    The files walk by weight descending, the ties walk by name, every
    file lands on the least loaded shard, the ties of the load answer
    the lowest index: the walk is deterministic, the same weights
    always answer the same plan.
    """
    loads = [0.0] * shards
    plan = [[] for _ in range(shards)]
    for name in sorted(weights, key=lambda n: (-weights[n], n)):
        target = min(range(shards), key=lambda i: (loads[i], i))
        plan[target].append(name)
        loads[target] += weights[name]
    return plan, loads


def weights_of(root, durations):
    """Answer the weight of every test file under the root.

    A durations json ( { "test/x.dart": seconds } ) overrides the
    TCS: the future lots will pair the real clocks of the artifacts
    with the static score, the median of several runs tames the
    noise of the machine that answers.
    """
    if durations:
        raw = json.loads(Path(durations).read_text())
        return {Path(k).name: float(v) for k, v in raw.items()}
    root = Path(root)
    weights = {}
    for p in sorted(root.glob('*.dart')):
        weights[p.name] = complexity_of(*score_text(p.read_text()))
    return weights


def main(argv=None):
    parser = argparse.ArgumentParser(
        description='The LPT plan of the shards of the test suite.')
    parser.add_argument('--root', default='test',
                        help='the folder of the test files ( default test )')
    parser.add_argument('--shards', type=int, default=DEFAULT_SHARDS,
                        help='the number of the shards ( default 6 )')
    parser.add_argument('--durations',
                        help='a json of the real durations per file, '
                             'the weights of the plan')
    parser.add_argument('--plan',
                        help='a committed plan json, the walk reads it '
                             'instead of recomputing')
    parser.add_argument('--write', action='store_true',
                        help='write the plan to tools/ci/shard_plan.json')
    parser.add_argument('--files-of', type=int, dest='files_of', default=None,
                        help='print the test/ paths of the shard K, one '
                             'per line, for the runner of the CI')
    args = parser.parse_args(argv)

    if args.plan:
        plan = json.loads(Path(args.plan).read_text())
        plan = {int(k): plan[k] for k in sorted(plan)}
    else:
        weights = weights_of(args.root, args.durations)
        plan, _ = lpt(weights, args.shards)
        plan = {i: names for i, names in enumerate(plan)}

    if args.files_of is not None:
        if args.files_of not in plan:
            sys.exit(f'no shard {args.files_of} in the plan')
        for name in plan[args.files_of]:
            print(f'test/{name}')
        return 0

    out = {str(i): plan[i] for i in sorted(plan)}
    if args.write:
        target = Path(__file__).resolve().parent / 'shard_plan.json'
        target.write_text(json.dumps(out, indent=2) + '\n')
        print(f'the plan walks to {target}')
    else:
        print(json.dumps(out, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
