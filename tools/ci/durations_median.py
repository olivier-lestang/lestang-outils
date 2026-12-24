#!/usr/bin/env python3
"""Lot 587: the medians of the real durations of the suite.

The artifacts test-durations-<shard> of the lot 584 ride every run
of the band: each one carries durations.json ( the clock of
extract_durations.py of the lot 583, one sum_ms per file of the
shard ) beside environment.json ( the runner, the os and the arch
of the machine that answered ). The clock of ONE run answers the
noise of one machine on one morning; this tool walks the
artifacts of many runs, tells the environments apart, and answers
the MEDIAN of sum_ms of every file: the walk of many clocks tames
the noise of one. The report pairs every median with the static
Test Complexity Score of the lot 583: the plan of the shards
stays on the static score ( the durations depend on the machine,
the TCS does not ), the medians tell what the machines actually
answer, and a human decides the day the plan walks on the real
clocks. The tool never deletes anything and never rewrites the
plan.

Usage ( from the root of the repo ):
    python3 tools/ci/durations_median.py --inputs runs \\
        --json durations-median.json \\
        --weights durations-weights.json \\
        --md durations-report.md
SPDX-License-Identifier: MIT.
"""

import argparse
import datetime
import json
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_complexity import complexity_of, score_text  # noqa: E402


def environment_of(artifact_dir):
    """Answer the label of the machine that wrote one artifact.

    The label joins the runner, the os and the arch of
    environment.json: the medians of the WSL band of the PC never
    mix with the medians of the ephemeral GitHub runners.
    """
    env_path = artifact_dir / 'environment.json'
    if not env_path.is_file():
        return None
    try:
        environment = json.loads(env_path.read_text(encoding='utf-8'))
    except ValueError:
        return None
    runner = environment.get('runner') or '?'
    os_name = environment.get('os') or '?'
    arch = environment.get('arch') or '?'
    return f'{runner} ({os_name}/{arch})'


def walk_observations(inputs):
    """Answer the observations of every artifact under the inputs.

    One observation answers ( file, environment, sum_ms ): the
    walk reads one durations.json per artifact, the files of a
    shard never meet twice in one run.
    """
    observations = []
    artifacts = 0
    inputs = Path(inputs)
    if not inputs.is_dir():
        return observations, artifacts
    for run_dir in sorted(inputs.iterdir()):
        if not run_dir.is_dir():
            continue
        for artifact_dir in sorted(run_dir.iterdir()):
            if not artifact_dir.is_dir():
                continue
            if not artifact_dir.name.startswith('test-durations-'):
                continue
            durations_path = artifact_dir / 'durations.json'
            environment = environment_of(artifact_dir)
            if not durations_path.is_file() or environment is None:
                continue
            try:
                durations = json.loads(
                    durations_path.read_text(encoding='utf-8'))
            except ValueError:
                continue
            artifacts += 1
            for rel, bucket in durations.items():
                if not isinstance(bucket, dict):
                    continue
                observations.append(
                    (Path(rel).name, environment,
                     float(bucket.get('sum_ms', 0))))
    return observations, artifacts


def tcs_of(root):
    """Answer the static score of every test file under the root."""
    scores = {}
    root = Path(root)
    if not root.is_dir():
        return scores
    for path in sorted(root.glob('*.dart')):
        if not path.is_file():
            continue
        scores[path.name] = complexity_of(*score_text(
            path.read_text(encoding='utf-8', errors='replace')))
    return scores


def median_or_none(values):
    """Answer the median of the values, None answers an empty walk."""
    return statistics.median(values) if values else None


def main():
    parser = argparse.ArgumentParser(
        description='the medians of the real durations of the suite')
    parser.add_argument('--inputs', default='runs',
                        help='the root of the gathered artifacts, one '
                             'directory per run ( default runs )')
    parser.add_argument('--root', default='test',
                        help='the folder of the test files for the TCS '
                             'pairing ( default test )')
    parser.add_argument('--json', dest='json_path',
                        help='the json answer: the median of every file, '
                             'per environment')
    parser.add_argument('--weights',
                        help='the flat json of the medians in seconds, '
                             'the file shard_plan.py --durations reads')
    parser.add_argument('--md', dest='md_path',
                        help='the markdown report')
    args = parser.parse_args()

    observations, artifacts = walk_observations(args.inputs)
    scores = tcs_of(args.root)

    per_file = {}
    per_environment = {}
    for name, environment, sum_ms in observations:
        per_file.setdefault(name, []).append(sum_ms)
        per_environment.setdefault(environment, {}).setdefault(
            name, []).append(sum_ms)

    today = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d')
    answer = {}
    for name in sorted(per_file):
        environments = {}
        for environment in sorted(per_environment):
            values = per_environment[environment].get(name)
            env_median = median_or_none(values)
            if env_median is not None:
                environments[environment] = round(env_median, 1)
        median = median_or_none(per_file[name])
        answer[name] = {
            'tcs': scores.get(name),
            'median_ms': round(median, 1),
            'observations': len(per_file[name]),
            'environments': environments,
        }

    if args.json_path:
        with open(args.json_path, 'w', encoding='utf-8') as handle:
            json.dump(answer, handle, indent=2, sort_keys=True)
            handle.write('\n')

    if args.weights:
        weights = {name: round(answer[name]['median_ms'] / 1000.0, 3)
                   for name in sorted(answer)}
        with open(args.weights, 'w', encoding='utf-8') as handle:
            json.dump(weights, handle, indent=2, sort_keys=True)
            handle.write('\n')

    print(f'## the medians of the real durations ({today})')
    print()
    print(f'- artifacts walked: {artifacts}')
    print(f'- files answered: {len(answer)}')
    print(f'- environments: {len(per_environment)}')
    for environment in sorted(per_environment):
        files = per_environment[environment]
        total = 0.0
        for name in files:
            env_median = median_or_none(files[name])
            if env_median is not None:
                total += env_median
        print(f'  - {environment}: {len(files)} files, '
              f'{round(total / 1000.0, 1)} s of medians')
    print()
    if answer:
        print('| file | tcs | median ms | ms per tcs | runs |')
        print('|------|-----|-----------|------------|------|')
        ranked = sorted(answer,
                        key=lambda n: (-answer[n]['median_ms'], n))
        for name in ranked:
            row = answer[name]
            tcs = row['tcs']
            ratio = f'{row["median_ms"] / tcs:.1f}' if tcs else 'n/a'
            shown = f'{tcs:.2f}' if tcs is not None else 'n/a'
            print(f'| {name} | {shown} | {row["median_ms"]:.0f} '
                  f'| {ratio} | {row["observations"]} |')
        print()
    else:
        print('No artifact answered a duration under the inputs: the '
              'report walks empty, it never fails.')
        print()
    print('The plan of the shards stays on the static score: the '
          'medians tell')
    print('what the machines actually answered, a human decides the '
          'day the')
    print('plan walks on the real clocks ( --weights feeds '
          'shard_plan.py ).')
    return 0


if __name__ == '__main__':
    sys.exit(main())
