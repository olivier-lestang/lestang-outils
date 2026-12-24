#!/usr/bin/env python3
"""The ninety-day archive report of the lot groups.

The consolidated suite never shrinks on its own: every lot leaves its
groups behind and the families only grow. This tool walks the git log
of main for the first arrival of every lot, walks the consolidated
suite for the groups every lot still answers, and prints the lots
older than the threshold. The report NEVER deletes anything: it only
answers the age, a human decides what walks to test/archive/.
SPDX-License-Identifier: MIT.
"""

import argparse
import datetime
import re
import subprocess
import sys
from pathlib import Path

# the subject of a lot answers two shapes on main: the squash and the
# branch commits open with "lot NNN:" / "Lot NNN:", the merge commits
# carry the branch name "lot-NNN-..."
LOT_IN_SUBJECT = re.compile(r"\b[Ll]ot[- ](\d{2,3})\b")
# the groups of the consolidated suite: group('Lot NNN', ...
GROUP_PIN = re.compile(r"group\('Lot (\d{3})'")


def lot_first_walk():
    """The first arrival of every lot on main, answered by the log.

    git log walks newest first, so the last hit of a lot in the walk
    is its oldest commit: the date the lot landed on main.
    """
    out = subprocess.run(
        ["git", "log", "--date=short", "--pretty=format:%as|%s"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    dates = {}
    for line in out.splitlines():
        if "|" not in line:
            continue
        date, subject = line.split("|", 1)
        for m in LOT_IN_SUBJECT.finditer(subject):
            dates[int(m.group(1))] = date
    return dates


def suite_groups(root):
    """The lot groups the consolidated suite still answers."""
    groups = {}
    for path in sorted(Path(root).glob("*.dart")):
        text = path.read_text(encoding="utf-8", errors="replace")
        for m in GROUP_PIN.finditer(text):
            groups.setdefault(int(m.group(1)), []).append(path.name)
    return groups


def main():
    parser = argparse.ArgumentParser(
        description="the ninety-day archive report of the lot groups")
    parser.add_argument(
        "--days",
        type=int,
        default=90,
        help="the age a lot must answer to walk the report ( default 90 )")
    parser.add_argument(
        "--root",
        default="test",
        help="the root of the suite ( default test )")
    args = parser.parse_args()

    today = datetime.date.today()
    dates = lot_first_walk()
    groups = suite_groups(args.root)

    rows = []
    for n in sorted(groups):
        date = dates.get(n)
        if date is None:
            rows.append((n, None, None, groups[n]))
            continue
        first = datetime.date.fromisoformat(date)
        rows.append((n, date, (today - first).days, groups[n]))

    old = [r for r in rows if r[2] is not None and r[2] >= args.days]
    young = [r for r in rows if r[2] is not None and r[2] < args.days]
    unknown = [r for r in rows if r[2] is None]

    print("## the archive report of the lots")
    print()
    print(f"- threshold: {args.days} days")
    print(f"- lots walking the suite: {len(rows)}")
    print(
        f"- lots past the threshold: {len(old)} ( the candidates of the"
        " archive review )")
    print(f"- lots still young: {len(young)}")
    if unknown:
        print(
            f"- lots without a date in the log: {len(unknown)}"
            " ( the subject of no commit carries their number )")
    print()
    print("The report answers the age only, it never deletes anything:")
    print("a human decides what walks to test/archive/.")
    print()
    if old:
        print("| lot | first walk on main | age | groups in |")
        print("|-----|--------------------|-----|----------|")
        for n, date, age, files in sorted(old, key=lambda r: -r[2]):
            print(f"| {n} | {date} | {age} d | {', '.join(files)} |")
        print()
    else:
        print(
            "No lot answers the threshold today: the youngest walk of"
            " the suite stays under the age of the report.")
        print()
    if young:
        oldest = max(young, key=lambda r: r[2])
        print(
            f"The oldest lot still under the threshold: {oldest[0]},"
            f" {oldest[2]} days ( lands in the report in"
            f" {args.days - oldest[2]} days ).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
