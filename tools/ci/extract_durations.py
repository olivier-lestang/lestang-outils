#!/usr/bin/env python3
"""Lot 583: the real durations of every test file of one shard.

The json file reporter of the test runner walks its events beside the
expanded console; this extractor reads them and answers one clock per
file: the sum of the durations of the tests of the file ( sum_ms ),
the span from the first start to the last done of the file ( span_ms ),
and the counts ( tests, failed ). The artifact of the shard carries
the answer, the LPT walk of the next lots pairs it with the static
score of test_complexity.py and rebalances the shards on what the
machines actually answer.

Usage ( from the root of the repo, on the runner ):
    python3 tools/ci/extract_durations.py events.json durations.json
SPDX-License-Identifier: MIT.
"""

import json
import os
import sys


def bucket_of(files, rel):
    """Answer the counters of one file, walking the file in first."""
    return files.setdefault(
        rel, {'tests': 0, 'failed': 0, 'sum_ms': 0,
              'first_ms': None, 'last_ms': None})


def extract(events_path, out_path):
    suites = {}
    starts = {}
    files = {}
    with open(events_path, encoding='utf-8') as handle:
        for line in handle:
            line = line.strip()
            if not line:
                continue
            try:
                event = json.loads(line)
            except ValueError:
                continue
            kind = event.get('type')
            if kind == 'suite':
                suite = event.get('suite') or {}
                path = suite.get('path', '')
                rel = os.path.relpath(path, os.getcwd()).replace(os.sep, '/')
                if rel.startswith('..'):
                    rel = path.replace(os.sep, '/')
                suites[suite.get('id')] = rel
                bucket_of(files, rel)
            elif kind == 'testStart':
                test = event.get('test') or {}
                starts[test.get('id')] = (test.get('suiteID'),
                                          event.get('time'))
            elif kind == 'testDone':
                started = starts.pop(event.get('testID'), None)
                if not started:
                    continue
                suite_id, started_ms = started
                rel = suites.get(suite_id)
                if rel is None or started_ms is None:
                    continue
                done_ms = event.get('time')
                if done_ms is None:
                    continue
                bucket = bucket_of(files, rel)
                bucket['tests'] += 1
                if event.get('result') in ('failure', 'error'):
                    bucket['failed'] += 1
                bucket['sum_ms'] += max(0, done_ms - started_ms)
                if bucket['first_ms'] is None or started_ms < bucket['first_ms']:
                    bucket['first_ms'] = started_ms
                if bucket['last_ms'] is None or done_ms > bucket['last_ms']:
                    bucket['last_ms'] = done_ms

    out = {}
    for rel in sorted(files):
        bucket = files[rel]
        if bucket['tests'] == 0:
            continue
        span_ms = 0
        if bucket['first_ms'] is not None and bucket['last_ms'] is not None:
            span_ms = max(0, bucket['last_ms'] - bucket['first_ms'])
        out[rel] = {'tests': bucket['tests'],
                    'failed': bucket['failed'],
                    'sum_ms': bucket['sum_ms'],
                    'span_ms': span_ms}
    with open(out_path, 'w', encoding='utf-8') as handle:
        json.dump(out, handle, indent=2, sort_keys=True)
        handle.write('\n')
    return len(out)


def main():
    if len(sys.argv) != 3:
        print('usage: extract_durations.py <events.json> <durations.json>',
              file=sys.stderr)
        return 2
    events_path, out_path = sys.argv[1], sys.argv[2]
    if not os.path.isfile(events_path):
        print(f'the events file {events_path} never answers a walk',
              file=sys.stderr)
        return 2
    count = extract(events_path, out_path)
    print(f'{count} files walked into {out_path}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
