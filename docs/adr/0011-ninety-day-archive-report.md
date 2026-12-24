# ADR 0011: The archive report walks the lots, the human decides

## Status

Accepted

## Context

The lots 580 to 582 packed 143 original suites under six family files
and every new lot leaves its groups behind them: the suite never
shrinks on its own, the families only grow. The chantier called for a
ninety-day threshold from the start ( a lot merged more than 90 days
ago and stable becomes a candidate for the archive review ), but the
consolidation never built the walk: nothing answers the age of a lot
today, and an automatic deletion would answer nothing either, the
groups of the old lots still pin contracts the CI walks every push.

## Decision

A weekly report, never a deletion. The `archive-report` workflow
( `schedule` every Monday at 06:00 UTC plus `workflow_dispatch` ) runs
`tools/ci/archive_report.py --days 90` on an ephemeral GitHub runner:
the tool walks `git log --pretty=format:%as|%s` for the first arrival
of every lot ( the subjects open with `lot NNN:` / `Lot NNN:`, the
merge commits carry the `lot-NNN` branch names ), walks
`group\('Lot (\d{3})'` across `test/*.dart` for the groups every lot
still answers, and prints the lots past the threshold with their age
and their family files. The report rides the step summary and the
`ci-archive-report` branch, the lot 410 pattern nobody reads the log
of a run from a phone. The tool carries no deletion path at all, and
the contract of the lot 586 pins the absence ( no `git rm`, no
`rm -rf` ): a human decides what walks to `test/archive/`, on a day
the report says so.

## Consequences

The accumulation stays visible from a phone every Monday, without a
scheduled job on the machines of the house ( the ephemeral runner
answers, the heartbeat never sees it ). The first arrival of a lot is
the date its branch landed on main, not the date of its last fix, so
the age errs on the young side. The lots whose number never answers a
subject of the log walk a separate line of the report ( the early
history squashed its subjects ). The threshold answers `--days`, the
suite answers `--root`, and the ceiling of the living comment moves to
`311-586`.
