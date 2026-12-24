#!/usr/bin/env python3
"""Lot 583: the static Test Complexity Score of the test files.

The score never runs a test, it only reads the sources: every test()
walks one point, every testWidgets() walks two ( the pump of a widget
costs more than a plain assertion ), dart:io walks one, FFI walks
three, and every line walks a hundredth. The real clock of the suite
rides the artifacts of extract_durations.py; the LPT walk of the next
lots pairs the two and rebalances the shards on what the machines
actually answer.

    TCS = tests * TEST_WEIGHT + widget tests * WIDGET_WEIGHT
        + dart:io * IO_WEIGHT + FFI * FFI_WEIGHT + lines * LINE_WEIGHT

Usage ( from the root of the repo ):
    python3 tools/ci/test_complexity.py            # a readable table
    python3 tools/ci/test_complexity.py --json     # { "test/x.dart": score }
SPDX-License-Identifier: MIT.
"""

import argparse
import json
import re
import sys
from pathlib import Path

TEST_WEIGHT = 1.0
WIDGET_WEIGHT = 2.0
IO_WEIGHT = 1.0
FFI_WEIGHT = 3.0
LINE_WEIGHT = 0.01

_NORMAL, _LINE_COMMENT, _BLOCK_COMMENT, _STRING = 0, 1, 2, 3


def mask_comments_and_strings(text):
    """Answer the source with comments and string contents blanked.

    The mask keeps every newline and every offset, the counters walk
    the code only: a test( inside a comment or a string never counts.
    """
    out = []
    i = 0
    n = len(text)
    state = _NORMAL
    quote = ''
    while i < n:
        ch = text[i]
        two = text[i:i + 2]
        three = text[i:i + 3]
        if state == _NORMAL:
            if two == '//':
                state = _LINE_COMMENT
                out.append(two)
                i += 2
                continue
            if two == '/*':
                state = _BLOCK_COMMENT
                out.append(two)
                i += 2
                continue
            if three in ("'''", '"""'):
                state = _STRING
                quote = three
                out.append(three)
                i += 3
                continue
            if ch in ("'", '"'):
                state = _STRING
                quote = ch
                out.append(ch)
                i += 1
                continue
            out.append(ch)
            i += 1
        elif state == _LINE_COMMENT:
            if ch == '\n':
                state = _NORMAL
                out.append(ch)
            else:
                out.append(' ')
            i += 1
        elif state == _BLOCK_COMMENT:
            if two == '*/':
                state = _NORMAL
                out.append(two)
                i += 2
            else:
                out.append('\n' if ch == '\n' else ' ')
                i += 1
        else:  # _STRING
            if ch == '\\':
                out.append('  ')
                i += 2
                continue
            if text[i:i + len(quote)] == quote:
                state = _NORMAL
                out.append(quote)
                i += len(quote)
                continue
            out.append('\n' if ch == '\n' else ' ')
            i += 1
    return ''.join(out)


def score_text(text):
    """Answer ( tests, widgets, uses_io, uses_ffi, lines ) of one source."""
    masked = mask_comments_and_strings(text)
    tests = len(re.findall(r'\btest\(', masked))
    widgets = len(re.findall(r'\btestWidgets\(', masked))
    uses_io = re.search(r"import\s+'dart:io'", text) is not None
    uses_ffi = (re.search(r"import\s+'dart:ffi'", text) is not None
                or 'DynamicLibrary' in masked)
    lines = len(text.splitlines())
    return tests, widgets, uses_io, uses_ffi, lines


def complexity_of(tests, widgets, uses_io, uses_ffi, lines):
    """Answer the Test Complexity Score of one file, two decimals."""
    score = (tests * TEST_WEIGHT
             + widgets * WIDGET_WEIGHT
             + (IO_WEIGHT if uses_io else 0.0)
             + (FFI_WEIGHT if uses_ffi else 0.0)
             + lines * LINE_WEIGHT)
    return round(score, 2)


def main(argv=None):
    parser = argparse.ArgumentParser(
        description='the static Test Complexity Score of the test files')
    parser.add_argument('--root', default='test',
                        help='the folder of the test files ( default: test )')
    parser.add_argument('--json', action='store_true', dest='as_json',
                        help='answer one json object on stdout')
    args = parser.parse_args(argv)

    root = Path(args.root)
    if not root.is_dir():
        print(f'the root {args.root} never answers a walk', file=sys.stderr)
        return 2
    scores = {}
    for path in sorted(root.rglob('*_test.dart')):
        if not path.is_file():
            continue
        try:
            text = path.read_text(encoding='utf-8')
        except (OSError, UnicodeDecodeError) as exc:
            print(f'{path}: {exc}', file=sys.stderr)
            return 2
        try:
            rel = path.relative_to(Path.cwd()).as_posix()
        except ValueError:
            rel = path.as_posix()
        scores[rel] = complexity_of(*score_text(text))

    ranked = sorted(scores.items(), key=lambda item: (-item[1], item[0]))
    if args.as_json:
        json.dump(dict(ranked), sys.stdout, indent=2)
        sys.stdout.write('\n')
    else:
        print('    score  file')
        for rel, score in ranked:
            print(f'{score:9.2f}  {rel}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
