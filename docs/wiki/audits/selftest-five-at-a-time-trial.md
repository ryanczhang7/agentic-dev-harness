# Five suites at a time in the CI self-test step: the trial, 2026-12-23

## Scope

HARNESS-173: does `SELFTEST_JOBS: 5` finish the `Harness self-test` step of
`.github/workflows/gates.yml` sooner than 4 on the hosted runner, without a
suite failing? The design and the decision rule are the story's Contract, C-1
to C-3. The rule was approved by the user before the first dispatch.

## Decided

    verdict: FIVE

The workflow now sets `SELFTEST_JOBS: 5`.

## Evidence

**Runs.** Two dispatches of 9 jobs, all 18 successful:
[51417549313](https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51417549313) and [51419047301](https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51419047301).
Every job checked out `7fb00cd84f28cc482e6b00c528eb9b356b99c68f`, `main` as the trial branch
was cut from it.

**An earlier push that was not a trial.** GitHub could not parse the first
version of the trial workflow (a plain `run:` line held `trial: `, which YAML
reads as a key), and recorded that as run 51417053166, with no job. A dispatch
was refused with HTTP 422. The line was put in a block and both dispatches were
made on the corrected file, `9f86a9c`.

**Processors.** The `runner` step's line of each job:

    51417549313 trial (four-first, 1) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=four-first rep=1
    51417549313 trial (five-first, 1) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=five-first rep=1
    51417549313 trial (five-first, 2) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=five-first rep=2
    51417549313 trial (control, 3) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=control rep=3
    51417549313 trial (control, 2) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=control rep=2
    51417549313 trial (four-first, 2) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=four-first rep=2
    51417549313 trial (five-first, 3) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=five-first rep=3
    51417549313 trial (four-first, 3) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=four-first rep=3
    51417549313 trial (control, 1) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=control rep=1
    51419047301 trial (four-first, 2) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=four-first rep=2
    51419047301 trial (four-first, 1) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=four-first rep=1
    51419047301 trial (five-first, 1) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=five-first rep=1
    51419047301 trial (five-first, 3) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=five-first rep=3
    51419047301 trial (control, 3) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=control rep=3
    51419047301 trial (five-first, 2) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=five-first rep=2
    51419047301 trial (control, 1) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=control rep=1
    51419047301 trial (four-first, 3) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=four-first rep=3
    51419047301 trial (control, 2) trial: nproc=4 head=7fb00cd84f28cc482e6b00c528eb9b356b99c68f order=control rep=2

**The table.** One row per job, in the order its steps ran: job id, order,
first step in ms and result, second step in ms and result.

    158877398889 four-first 132694 ok 117711 ok
    158877399286 five-first 165297 ok 179266 ok
    158877399368 five-first 199980 ok 212793 ok
    158877399422 control 129892 ok 130353 ok
    158877399423 control 165638 ok 161317 ok
    158877399438 four-first 209441 ok 197985 ok
    158877399460 five-first 201586 ok 211748 ok
    158877399474 four-first 209162 ok 197889 ok
    158877399511 control 212556 ok 210027 ok
    158882590757 four-first 129642 ok 114487 ok
    158882591167 four-first 181297 ok 163848 ok
    158882591323 five-first 171438 ok 179044 ok
    158882591340 five-first 195949 ok 208047 ok
    158882591346 control 184895 ok 188264 ok
    158882591348 five-first 143349 ok 152630 ok
    158882591481 control 195126 ok 194560 ok
    158882591737 four-first 176733 ok 161046 ok
    158882592110 control 208746 ok 206988 ok

**The verdict.** `verdict.awk` from the Contract, on this table:

    pairs: 12 valid (6 four-first, 6 five-first), 0 void (four failed), 0 with five failing where four passed
    saving, four minus five: median 15.1 s four-first, 11.1 s five-first, balanced 13.1 s (7.3% of the median four-way step, 180.3 s); five faster in 12 of 12
    control, two four-way steps on one runner: median difference 2.1 s over 6 pair(s), 0 void
    verdict: FIVE

**Its controls.** Table A, every pair 20 s faster at five:

    pairs: 12 valid (6 four-first, 6 five-first), 0 void (four failed), 0 with five failing where four passed
    saving, four minus five: median 19.6 s four-first, 19.6 s five-first, balanced 19.6 s (13.1% of the median four-way step, 150.0 s); five faster in 12 of 12
    control, two four-way steps on one runner: median difference 3.0 s over 6 pair(s), 0 void
    verdict: FIVE

Table B, no saving:

    pairs: 12 valid (6 four-first, 6 five-first), 0 void (four failed), 0 with five failing where four passed
    saving, four minus five: median -0.3 s four-first, -0.3 s five-first, balanced -0.3 s (-0.2% of the median four-way step, 150.0 s); five faster in 0 of 12
    control, two four-way steps on one runner: median difference 3.0 s over 6 pair(s), 0 void
    verdict: FOUR (balanced saving under 5 s)

**Results of the steps.** All 36 steps ended `rc=0`, and each printed the same
two summary lines, so there is no `FAIL` block to paste:

    assertion floors: all 38 suite(s) met their declared floor (11022 assertions executed, 10956 declared).
    38 harness suite(s) passed.

**Cross-check against the jobs API.** Step time from `started_at` and
`completed_at` (whole seconds) less the step's own `ms`; none is over 3 s:

    36 steps, difference from -0.8 s to 0.7 s

**The pull request's own run (AC-6).** Run 51421105986 on `456dfbe`, the step
at five: success in 139 s, `38 harness suite(s) passed.`, the count the trial's
steps printed. One observation on one runner; it is not a bound and decides
nothing.

## What was not checked

- Per-suite times at four and five: `selftest.sh` prints a suite's output when
  the suite ends, so the logs do not hold them.
- How many suites were alive at once.
- Any value other than 4 and 5.
- Windows and the developer machine. The local guidance stays
  `SELFTEST_JOBS=4`.
- Pull requests on the `--ci` skip path, which run no upstream suite.
- How often a timing-sensitive suite fails at five. None did in 12 steps,
  which cannot rule out a rare one.
