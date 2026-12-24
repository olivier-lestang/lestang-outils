# ADR 0012: The medians of many runs answer the real durations

## Status

Accepted

## Context

The lot 584 balanced the six shards on the static Test Complexity
Score of the lot 583, and the run of every shard answers an artifact
`test-durations-<shard>`: the real clock of `extract_durations.py` (
one `sum_ms` per file ) beside `environment.json` ( the runner, the
os and the arch of the machine that answered ). The static score
answers the same plan on every machine, but the clock of ONE run
answers the noise of one machine on one morning: a widget test
walks slower behind a cold pub cache, a suite rides the GitHub
runner one day and the WSL band of the PC the next. Nothing today
pairs the two ingredients the chantier called for from the start.

## Decision

A weekly report on the medians of many runs, never an automatic
rewrite of the plan. The `durations-report` workflow ( `schedule`
every Monday at 07:00 UTC plus `workflow_dispatch` ) gathers the
artifacts of the last twenty successful runs of `ci` on main (
`gh run download`, the `actions: read` permission answers the
artifacts of other runs ), then `tools/ci/durations_median.py`
walks them: the observations of every file group by the
environment that answered ( the label joins the runner, the os and
the arch ), the median of `sum_ms` tames the noise of one run, and
the report pairs every median with the static score of the lot
583. The report and its json ride the step summary and the
`ci-durations-report` branch, the lot 410 pattern nobody reads the
log of a run from a phone. The `--weights` answer writes the flat
json of the medians in seconds, the exact shape
`shard_plan.py --durations` reads: the day a human decides the plan
walks on the real clocks, the rebuilt plan rides its own lot and
its own review, never a Monday morning alone.

## Consequences

The pairing answers the honest question of the chantier ( does the
static score rank the files the way the machines answer them? )
without ever betting the band on a Monday median: the plan stays on
the static score until a lot says otherwise. The medians of the
GitHub runners and of the WSL band never mix: the label of the
environment tells them apart, the report answers one line per
machine. The artifacts walk away after the retention of the repo (
ninety days ), a Monday without artifacts answers an empty report,
never a red run. The ceiling of the living comment moves to
`311-587`.
