# ADR 0009: Walk the six shards on the committed LPT plan

## Status

Accepted

## Context

The Linux band walked eight equal shards: `flutter test --total-shards 8`
splits the files on their count, not on their weight. The lot 583 gave the
suite its own clock ( the durations artifact of every shard ) and its
static weight ( the Test Complexity Score of `tools/ci/test_complexity.py` ),
and the two disagree with the equal split: the consolidated families of the
lots 580 to 582 concentrate the weight in a few big files, so one shard
walked the whole pdf editor family while another walked a row of small
suites, and the wave of the band answered the slowest shard.

The durations themselves never draw the plan: the clock of a suite depends
on the machine that answers it ( the GitHub runners walk four vCPU, the WSL
band of the PC walks six agents inside one VM, the MacBook never answers
the Linux band ), so a plan drawn on the durations of one run of one runner
would move with the hardware.

## Decision

Walk six shards on the longest processing time first ( LPT ) repartition
of the static score. `tools/ci/shard_plan.py` walks the files by TCS
descending, every file lands on the least loaded shard, the ties answer
the lowest index: the walk is deterministic, the same sources always answer
the same plan. The plan itself rides the repo as
`tools/ci/shard_plan.json` ( the keys `0` to `5` ), the CI reads the
committed file through `--files-of ${{ matrix.shard }}`, and a runner
without the plan or without python3 falls back on the equal split of the
flags of the tool ( the fallback contract of the lots 534 and 536 stays
pinned verbatim ).

The `--durations` flag of the script answers the future: the medians of
several runs will pair the static score with the real clocks, and the
artifact of every shard now carries `environment.json`
( `$RUNNER_NAME`, `$RUNNER_OS`, `$RUNNER_ARCH` ) so the consumer of the
durations tells the machines apart.

## Consequences

The six shards answer a spread of 1.73 TCS points on a wave of about 402
per shard ( the eight equal shards answered the count, the six LPT shards
answer the weight ), the band walks one wave less and the WSL band of the
PC keeps its six agents of the ADR 0008 busy without the queue of the two
surplus shards. The job graph, the roots of the run and the runner routing
are unchanged: the probe answers `linux_shards=[0,1,2,3,4,5]` and
`linux_total=6`, the MacBook keeps the macOS band, the GitHub runners keep
the fallback. A change of the weight of the tree asks a regeneration of
the plan ( `python3 tools/ci/shard_plan.py --root test --write` ), and the
contract of the lot 584 fails the run when the committed plan stops
covering the files of `test/` exactly once.
