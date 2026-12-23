---
id: HARNESS-173
title: The CI self-test step runs five suites at a time only if a paired trial on the runner shows it is faster
slug: the-ci-self-test-step-runs-five-suites-a
epic: 
type: spike
status: done
phase: DONE
branch: story/HARNESS-173-the-ci-self-test-step-runs-five-suites-a
depends_on: []      # none. It replaces HARNESS-158, stopped 2026-12-23. It shares VERSION with HARNESS-162 to 168 in one of its two outcomes: a collision, which touches: declares
touches: [.github/workflows/gates.yml, scripts/selftest.sh, .claude/harness/VERSION, docs/wiki/audits/selftest-five-at-a-time-trial.md, docs/wiki/audits/runtime-cut-2-2026-12-08.md]
required_gates: []  # a spike: every gate is unconfigured here, and the kept value is judged by the PR's own `Harness self-test` step (AC-6)
---

## Context

The user stopped HARNESS-158 on 2026-12-23 and asked for this trial instead:
try five suites at a time in the pull-request self-test step, and keep five
only if it is measurably faster.

**Today.** `.github/workflows/gates.yml` line 214 sets `SELFTEST_JOBS: 4` on
the `Harness self-test` step. HARNESS-125 chose 4 as the runner's vCPU count.
The comment above the step (lines 190-195) says that above 4 "the schedule
gains nothing, because the longest suite alone is most of the optimum". That
reason no longer holds: the 38 suites together take more than four times as
long as the longest one, so four slots are bound by the total.

**What is known, and what is not.** From the one-at-a-time, colour-forced
step of four runs, a longest-first simulation gives:

    run          all 38   run-queue  4 slots  5 slots  simulated saving
    49426268258  489.8 s  97.0 s     122.6 s   98.1 s  24.5 s
    50740646557  416.1 s  95.3 s     104.0 s   95.3 s   8.7 s
    51348410845  443.9 s  93.3 s     111.2 s   93.3 s  17.9 s
    51381046944  570.2 s  97.3 s     142.7 s  114.2 s  28.5 s

The simulation ignores contention. Measured four-way steps are longer than it
says: 147.7 s against 111.2 s (51348410845) and 208.7 s against 142.7 s
(51381046944). Nobody has run five suites at once on the runner. A fifth
suite on four vCPUs may be faster, slower, or make a timing-sensitive suite
fail: suites measure their own load (`WAIT_STRETCH`, `scripts/host-load.sh`)
and stretch their waits. This story measures it.

**Why a spike.** The story is a measurement with a decision rule, and "stay
at 4, with the evidence" is a complete result. No script changes behaviour in
either outcome, so no failing test can come first: the test of a concurrency
value on a hosted runner is a run on that runner. The path is PLANNED,
REVIEW, DONE, as HARNESS-159 and HARNESS-161 ran. Unlike those two, this one
also makes the small change its verdict calls for, in the same PR. The files
involved all classify `harness`, which PLANNED and REVIEW may write, and a
second story for one value and two comments would cost a second cycle.

**Evidence for 4 so far:** HARNESS-125 (DV-2: 154 s at four against 441 s one
at a time, run 45900075305) and HARNESS-036 (the Windows host, 1,135 s to
336 s). `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, item 9 and ST2-2, is
the round this belongs to. HARNESS-158 called this trial "the audit's step
(c)" and asked for two trial runs; the audit's own text has no step (c), so
that wording is HARNESS-158's.

**The gate that fails if this story breaks:** none locally, where every gate
is unconfigured. On the PR, the `gates` check runs the
`Harness self-test` step at the kept value (AC-6).

## Acceptance criteria

Every criterion holds in each of the three verdicts (`FIVE`, `FOUR`,
`UNDECIDED`); where the expected value differs by verdict, the criterion says
so. Each is checked by a command the Contract names, with its output pasted
in the trial document.

- **AC-1 (the trial is recorded)** — Given the trial workflow of the Contract
  dispatched twice on `trial/HARNESS-173`, when the spike closes, then
  `## Evidence` of `docs/wiki/audits/selftest-five-at-a-time-trial.md` holds
  both run ids, the commit the jobs checked out, each job's `nproc` line, and
  one row per job in the Contract's six-column form: 18 rows, or, for each
  row that is missing, the job id and the reason. Each time is the step's own
  `trial: arm=` line, and each `ok` or `FAIL` is read from the step's exit
  status and its two summary lines.
- **AC-2 (the verdict is the rule's, not a reading)** — Given those rows,
  when the Contract's `verdict.awk` reads them, then its whole output is
  pasted in `## Evidence`, and `## Decided` states its `verdict:` line word
  for word. *Control:* the same file, run first on the Contract's two control
  tables, prints `verdict: FIVE` for table A (every pair 20 s faster at five,
  control pairs 3 s apart) and `verdict: FOUR (balanced saving under 5 s)`
  for table B (no saving); both outputs are pasted beside the real one.
- **AC-3 (the workflow carries the verdict)** — When the spike closes, then
  `.github/workflows/gates.yml` has exactly one `SELFTEST_JOBS:` line, on the
  `Harness self-test` step, and it reads `SELFTEST_JOBS: 5` if the verdict is
  `FIVE` and `SELFTEST_JOBS: 4` if it is `FOUR` or `UNDECIDED`. The step's
  `run: bash scripts/selftest.sh --ci` line is unchanged.
- **AC-4 (every statement of the CI value is true, and says why)** — When the
  spike closes, then the comment paragraph above the step no longer says
  `the longest suite alone is most of the optimum`; it names `HARNESS-173`,
  the number of valid pairs, the balanced saving in seconds, the verdict, and
  the `nproc` the trial's jobs reported. If the verdict is `FIVE`, the
  sentence in `scripts/selftest.sh`'s header about CI's step states 5, no
  line of that file says CI sets 4, and `.claude/harness/VERSION` is one
  release above `main`'s. If the verdict is `FOUR` or `UNDECIDED`,
  `scripts/selftest.sh` and `.claude/harness/VERSION` are identical to
  `main`'s.
- **AC-5 (nothing of the trial is left)** — When the PR opens, then no branch
  matching `trial/*` exists on `origin`; the story branch's
  `.github/workflows/gates.yml` differs from `main`'s only in comment lines
  and, if the verdict is `FIVE`, the one value line; and the PR changes no
  file outside the Contract's `**Writes:**` line and this story file.
- **AC-6 (the kept value passes on the PR)** — Given the story's PR, when its
  `gates` run ends, then the `Harness self-test` step has succeeded and
  printed `<n> harness suite(s) passed.` with the same `<n>` the trial's
  passing four-way steps printed. Its duration is recorded in the trial
  document as one observation. It is not a bound and decides nothing.

## Contract

This is a spike: PLANNED, REVIEW, DONE. No RED and no GREEN. The blocks below
are the method; the spike may amend one, in place, with a reason. The decision
rule's numbers are not amendable after the first dispatch: they are fixed
before any result is seen.

**Writes:** `.github/workflows/gates.yml`, `docs/wiki/audits/selftest-five-at-a-time-trial.md`, `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, `scripts/selftest.sh`, `.claude/harness/VERSION`

The last two are written only when the verdict is `FIVE`.

### Oracle partition

- **Settled, read out:** the decision rule's numbers below (10 s, 5 s, 10
  pairs, 4 control pairs, 2 dispatches of 9 jobs), once the user has answered
  the questions in `## Notes`. Do not tune them to the data.
- **Mechanical:** AC-1 to AC-6. Each is a command with an exact expected
  output.
- **Oracle-free:** none. The one statistic (the balanced saving) has its
  negative control in the design: the control jobs, which run the four-way
  step twice and change nothing.

### C-1. The trial: both values on the same runner, order alternated

Run-to-run spread is large: the one-at-a-time total ranged from 416 s to
570 s over four runs. So one step at each value on two different runners
decides nothing. Each trial job therefore runs two full self-test steps on
one runner, and the result is their difference.

- **Jobs.** One dispatch is 9 jobs, each on its own `ubuntu-latest` runner:
  3 `four-first` (four, then five), 3 `five-first` (five, then four), and
  3 `control` (four, then four). Two dispatches, so 12 pairs and 6 control
  pairs. Alternating the order cancels the second step's advantage (a warm
  file cache); the control jobs measure how far two identical steps on one
  runner differ.
- **The tree under test is `main`'s.** Each job checks out `<BASE_SHA>`, the
  commit of `main` the trial branch was cut from, not the trial branch. The
  suites then read the tree every pull request is judged against, and the
  trial's own workflow file is not in it.
- **Each step is the production step.** A step-level `env: SELFTEST_JOBS:`
  and `bash scripts/selftest.sh --ci`. On `workflow_dispatch`, `--ci` is the
  full run, which is what a pull request that changes a harness path runs.
- **Where the time comes from.** Each step prints
  `trial: arm=<n> ms=<elapsed> rc=<status>`, timed around the one
  `selftest.sh` process with `date +%s%N`. Do not derive any time from the
  timestamps of a suite's log lines: `selftest.sh` prints a suite's output
  when the suite ends, in suite order, so those timestamps say when a block
  was printed. Per-suite times at four or five are therefore not available
  from these runs, and the story claims none. Cross-check each `ms` against
  the step's `started_at` and `completed_at` from the jobs API (whole
  seconds); a row where they differ by more than 3 s is reported in the
  document and still counted.
- **That the arm is what its label says.** `arm=<n>` is `$SELFTEST_JOBS` as
  the shell that starts `selftest.sh` holds it, so a workflow typo that ran
  four in a five step shows in the line. The trial does not sample how many
  suites were alive at once; `selftest.test.sh` covers that the value is
  obeyed.
- **Possible with the workflow as it is.** `gates.yml` on `main` already has
  `workflow_dispatch`, and a dispatch with `--ref <branch>` runs that
  branch's copy of the file (runs 51381046944 and 51348410845 were dispatched
  on a story branch). The trial branch never has a pull request, so
  `boundaries.yml` and the `pull_request` trigger never see it.

The trial branch is cut from `main` in a separate worktree, so the story's
checkout is not disturbed. It carries one commit, which replaces
`.github/workflows/gates.yml` with this file (`<BASE_SHA>` filled in, all 40
characters of `git rev-parse main`):

```yaml
name: gates
on:
  workflow_dispatch:
jobs:
  trial:
    runs-on: ubuntu-latest
    timeout-minutes: 30
    strategy:
      fail-fast: false
      matrix:
        order: [four-first, five-first, control]
        rep: [1, 2, 3]
    steps:
      - uses: actions/checkout@v5
        with:
          ref: <BASE_SHA>
          fetch-depth: 0
      - name: runner
        run: |
          printf 'trial: nproc=%s head=%s order=%s rep=%s\n' "$(nproc)" "$(git rev-parse HEAD)" "${{ matrix.order }}" "${{ matrix.rep }}"
      - name: four, as the first step
        if: ${{ !cancelled() && matrix.order != 'five-first' }}
        env:
          SELFTEST_JOBS: 4
        run: |
          rc=0; s=$(date +%s%N)
          bash scripts/selftest.sh --ci || rc=$?
          e=$(date +%s%N)
          printf 'trial: arm=%s ms=%s rc=%s\n' "$SELFTEST_JOBS" "$(( (e - s) / 1000000 ))" "$rc"
          exit "$rc"
      - name: five
        if: ${{ !cancelled() && matrix.order != 'control' }}
        env:
          SELFTEST_JOBS: 5
        run: |
          rc=0; s=$(date +%s%N)
          bash scripts/selftest.sh --ci || rc=$?
          e=$(date +%s%N)
          printf 'trial: arm=%s ms=%s rc=%s\n' "$SELFTEST_JOBS" "$(( (e - s) / 1000000 ))" "$rc"
          exit "$rc"
      - name: four, as the second step
        if: ${{ !cancelled() && matrix.order != 'four-first' }}
        env:
          SELFTEST_JOBS: 4
        run: |
          rc=0; s=$(date +%s%N)
          bash scripts/selftest.sh --ci || rc=$?
          e=$(date +%s%N)
          printf 'trial: arm=%s ms=%s rc=%s\n' "$SELFTEST_JOBS" "$(( (e - s) / 1000000 ))" "$rc"
          exit "$rc"
```

`!cancelled()` is there so that the second step runs when the first one
failed: a five-way failure counts only on a runner where four passed.

The steps, in order. `gh` is `"/c/Program Files/GitHub CLI/gh.exe"` on this
host:

    git worktree add -b trial/HARNESS-173 ../adh-h173-trial main
    # in that worktree: write the file above, commit it, then
    git push origin trial/HARNESS-173
    gh workflow run gates.yml --ref trial/HARNESS-173      # dispatch 1
    gh run watch <run-1>                                    # wait for it to end
    gh workflow run gates.yml --ref trial/HARNESS-173      # dispatch 2
    gh run watch <run-2>
    gh run view <run> --log | grep -aE 'trial: |harness suite\(s\) passed\.|assertion floors:'
    gh api 'repos/{owner}/{repo}/actions/runs/<run>/jobs?per_page=100' --jq '.jobs[] | .name as $j | .steps[] | select(.name | test("^(four|five)")) | [$j, .name, .started_at, .completed_at, .conclusion] | @tsv'
    git push origin --delete trial/HARNESS-173
    git worktree remove ../adh-h173-trial && git branch -D trial/HARNESS-173

Rules for the dispatches:

- **Two dispatches, and no third.** The number is fixed before any result is
  seen. Running more until the answer looks decided is not allowed; an
  `UNDECIDED` verdict is a result. The one exception: a dispatch in which no
  job started a self-test step (an Actions outage) is repeated once, and the
  document says so.
- The second dispatch starts after the first has ended. The trial workflow
  has no `concurrency:` block, so nothing is cancelled either way.
- Run logs outlive the branch. Record both run ids before deleting it.
- The story branch is cut from `main`, never from the trial branch.

### C-2. Reading a step, and the table

A step is `ok` when its `trial:` line says `rc=0` and its log has both
`assertion floors: all <n> suite(s) met their declared floor (...)` and
`<n> harness suite(s) passed.`, with the same `<n>` as every other `ok` step
of the trial. Anything else from a step that started is `FAIL`, a timeout
included (its time is then the jobs API's). A job whose runner never started
the step is a missing row, with its reason, and is neither.

One row per job, six columns, in the order the steps ran:

    <job-id> <order> <ms of the first step> <ok|FAIL> <ms of the second step> <ok|FAIL>

For `four-first` the first step is four and the second five; for
`five-first` the first is five and the second four; for `control` both are
four. Writing them in time order means nothing has to be swapped by hand.

For every `FAIL`, paste the failing suite's block from the log into the
document. If the executed assertion total on the `assertion floors:` line
differs between two `ok` steps, say so in the document; it does not change a
row.

### C-3. The decision rule, fixed in advance

For a pair (a `four-first` or `five-first` job), the saving is the four-way
step's time minus the five-way step's time, in seconds. Positive means five
was faster.

- **A pair is void** when its four-way step is not `ok`. That says nothing
  about five. Report it: a failure at four is news of its own.
- **Balanced saving** = the mean of two medians: the median saving of the
  valid `four-first` pairs and that of the valid `five-first` pairs. A
  second-step advantage adds to one group and subtracts from the other, so
  it cancels.
- **Control difference** = the median, over valid control jobs, of the
  absolute difference between the two four-way steps.

The verdict, first match wins:

| # | Condition | Verdict | The workflow |
|---|---|---|---|
| 1 | a five-way step is `FAIL` in a job whose four-way step is `ok`, even once | `FOUR` | stays 4 |
| 2 | fewer than 10 valid pairs of 12, or one order has none | `UNDECIDED` | stays 4 |
| 3 | balanced saving under 5.0 s, negative included | `FOUR` | stays 4 |
| 4 | fewer than 4 valid control pairs of 6 | `UNDECIDED` | stays 4 |
| 5 | balanced saving 10.0 s or more, and greater than the control difference, and five faster in all but at most 2 valid pairs | `FIVE` | becomes 5 |
| 6 | anything else | `UNDECIDED` | stays 4 |

The semantics behind each number:

- **10 s to keep five.** About 7% of a 148 s four-way step and about 6% of
  the 2.7-minute PR wall. The simulation predicts 9 to 29 s, so a real gain
  of the predicted size clears it, and one that contention has mostly eaten
  does not. Below it, a second number to explain in the workflow is not
  worth what it saves.
- **5 s to call it four.** Between 5 and 10 s the trial has not shown enough
  either way, and says so.
- **Greater than the control difference.** If two identical four-way steps
  on one runner differ by as much as the saving, the saving is not
  distinguishable from nothing. The control difference has never been
  measured; this trial is its first measurement.
- **All but at most 2 pairs.** With 12 pairs and no real difference, 10 or
  more favouring five happens by chance about 2 times in 100 (79 of 4,096).
- **One five-way failure is decisive.** A suite that fails at five where four
  passed on the same runner would fail pull requests. No saving pays for it.
- **`UNDECIDED` leaves 4 in place and ends the story.** The workflow changes
  only on evidence. A further trial is a new story with its own fixed count.

`verdict.awk`, to be saved under `.claude/state/h173/` (ignored by git) and
run as `awk -f .claude/state/h173/verdict.awk <table>`:

```awk
# rows: <job> <order> <ms-first-step> <ok|FAIL> <ms-second-step> <ok|FAIL>
# order: four-first (4 then 5), five-first (5 then 4), control (4 then 4)
function med(a, n,    i, j, t) {
  for (i = 2; i <= n; i++) { t = a[i]; for (j = i - 1; j >= 1 && a[j] > t; j--) a[j+1] = a[j]; a[j+1] = t }
  if (n == 0) return 0
  return (n % 2) ? a[(n+1)/2] : (a[n/2] + a[n/2+1]) / 2
}
function abs(x) { return x < 0 ? -x : x }
BEGIN { KEEP = 10; DROP = 5; MINPAIRS = 10; MINCONTROL = 4 }
/^[[:space:]]*(#|$)/ { next }
NF != 6 || ($2 != "four-first" && $2 != "five-first" && $2 != "control") || ($4 != "ok" && $4 != "FAIL") || ($6 != "ok" && $6 != "FAIL") || $3 !~ /^[0-9]+$/ || $5 !~ /^[0-9]+$/ { printf "unreadable row %d: %s\n", NR, $0; bad++; next }
$2 == "control" {
  if ($4 == "ok" && $6 == "ok") { c[++nc] = abs(($3 - $5) / 1000) } else cvoid++
  next
}
{
  if ($2 == "four-first") { ms4 = $3; p4 = $4; ms5 = $5; p5 = $6 } else { ms5 = $3; p5 = $4; ms4 = $5; p4 = $6 }
  if (p4 != "ok") { void++; next }
  if (p5 != "ok") { failfive++; next }
  d = (ms4 - ms5) / 1000; V++; if (d > 0) pos++
  f4[V] = ms4 / 1000
  if ($2 == "four-first") a1[++n1] = d; else a2[++n2] = d
}
END {
  if (bad) { print "verdict: NONE (unreadable rows: fix the table)"; exit 2 }
  m1 = med(a1, n1); m2 = med(a2, n2); m = (m1 + m2) / 2; A = med(c, nc); t4 = med(f4, V)
  printf "pairs: %d valid (%d four-first, %d five-first), %d void (four failed), %d with five failing where four passed\n", V, n1, n2, void + 0, failfive + 0
  printf "saving, four minus five: median %.1f s four-first, %.1f s five-first, balanced %.1f s (%.1f%% of the median four-way step, %.1f s); five faster in %d of %d\n", m1, m2, m, (t4 > 0 ? 100 * m / t4 : 0), t4, pos + 0, V
  printf "control, two four-way steps on one runner: median difference %.1f s over %d pair(s), %d void\n", A, nc + 0, cvoid + 0
  if (failfive > 0)                                   v = "FOUR (a five-way step failed on a runner where the four-way step passed)"
  else if (V < MINPAIRS || n1 == 0 || n2 == 0)        v = "UNDECIDED (fewer than " MINPAIRS " valid pairs, or one order missing)"
  else if (m < DROP)                                  v = "FOUR (balanced saving under " DROP " s)"
  else if (nc < MINCONTROL)                           v = "UNDECIDED (fewer than " MINCONTROL " valid control pairs)"
  else if (m >= KEEP && m > A && pos >= V - 2)        v = "FIVE"
  else                                                v = "UNDECIDED (saving between the two bounds, not above the control, or five slower in more than 2 pairs)"
  print "verdict: " v
}
```

The control tables of AC-2, made by this function. Table A is `gen 20 20 3`
and table B is `gen 0 0 3`:

    gen() {   # gen <saving, four-first> <saving, five-first> <control difference>, in seconds
      for i in 1 2 3 4 5 6; do echo "j$i four-first 150000 ok $((150000 - $1 * 1000 + i * 100)) ok"; done
      for i in 1 2 3 4 5 6; do echo "k$i five-first $((150000 - $2 * 1000 + i * 100)) ok 150000 ok"; done
      for i in 1 2 3 4 5 6; do echo "c$i control 150000 ok $((150000 - $3 * 1000)) ok"; done
    }

Measured at planning (2026-12-23, Git Bash `awk` on the planning host), the
script above on fabricated tables. These are what the rule does, not trial
data:

    table                                             verdict
    A  gen 20 20 3                                    FIVE  (balanced 19.6 s, 12 of 12)
    B  gen 0 0 3                                      FOUR (balanced saving under 5 s)
    C  gen 7 7 3                                      UNDECIDED (saving between the two bounds, ...)
    D  gen 20 20 25   control as large as the saving  UNDECIDED (...)
    E  A plus one row "x four-first 150000 ok 120000 FAIL"   FOUR (a five-way step failed ...)
    F  gen 50 -10 3   a 30 s second-step advantage    UNDECIDED (balanced 19.7 s, five faster in 6 of 12)
    G  gen -15 -15 3  five slower                     FOUR (balanced saving under 5 s)
    H  A with three four-way steps FAIL               UNDECIDED (fewer than 10 valid pairs, ...)
    I  A plus a row with "15s" for a time             verdict: NONE, exit 2

### C-4. Every place that pins or explains 4 for CI

Found by `grep -rn SELFTEST_JOBS` and by grep for `vCPU`, `four suites`,
`four at a time` and `four-way` over `.github/`, `scripts/`, `.claude/`,
`docs/wiki/`, `CLAUDE.md` and `README.md`, at `2020218`.

| Place | What it says | `FIVE` | `FOUR` or `UNDECIDED` |
|---|---|---|---|
| `.github/workflows/gates.yml:214` | `SELFTEST_JOBS: 4` | becomes `5` | unchanged |
| `.github/workflows/gates.yml:190-195` | "FOUR SUITES AT A TIME (HARNESS-125) ... 4 is the vCPU count ... above it the schedule gains nothing, because the longest suite alone is most of the optimum" | rewritten | rewritten |
| `scripts/selftest.sh:24-27` | "CI's `Harness self-test` step sets SELFTEST_JOBS=4, the vCPU count of its runner (HARNESS-125)" | rewritten to state 5 and HARNESS-173 | unchanged |
| `.claude/harness/VERSION` | 180 | 181, because `scripts/selftest.sh` ships to consumers | unchanged: `.github/workflows/**` is not carried by a refresh |
| `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, item 9 | "It is the floor of the four-at-a-time CI schedule" | one dated line added beneath, pointing at the trial document | the same |

The rewritten workflow paragraph, in either verdict, keeps the two sentences
about the step-level `env:` and `ci-local.sh` (they are still true), and
says: the value and that it came from HARNESS-125 or HARNESS-173; the
`nproc` the trial's jobs reported; the valid pairs, the balanced saving and
the control difference; the verdict; and where the evidence is
(`docs/wiki/audits/selftest-five-at-a-time-trial.md`). If the verdict is
`FIVE` it adds one sentence: a suite that fails at five and passes at four is
the reason to go back to 4.

**No suite pins the workflow's value.** `.claude/tests/ci-local.test.sh`
derives its step list from the workflows' `run:` lines only, and neither it
nor `.claude/tests/doctor.test.sh` contains `SELFTEST_JOBS`. So no test and
no floor changes in either verdict. `.claude/tests/selftest.test.sh` uses
`SELFTEST_JOBS` of 1, 2, 3 and 10 on fixtures and never reads the workflow.

Not about CI, and unchanged: `scripts/selftest.sh:14` (a usage example) and
`:28-30` (the Windows measurement of HARNESS-036); the developer-machine
guidance `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` in `CLAUDE.md`,
`.claude/harness/procedure.md`, `.claude/commands/advance-story.md` and
`complete-story.md`, `scripts/attest.sh:22`, `scripts/selftest-needed.sh:15`,
and the suites and corpus files that pin those strings (`attest.test.sh`,
`selftest-needed.test.sh`, `dispatch.test.sh`, `procedure.test.sh`,
`rules-trim.test.sh`, `rules-map.conf`, `rules-corpus.txt`);
`.claude/state/README.md:25,180` (says "above 1", no number); the earlier
audits and the stories, which are records.

### C-5. The trial document

`docs/wiki/audits/selftest-five-at-a-time-trial.md`, with the sections the
other audits use:

- `## Decided`: the `verdict:` line word for word, and what the workflow now
  sets.
- `## Evidence`: the run ids and `<BASE_SHA>`; the `nproc` lines; the table;
  `verdict.awk`'s output on tables A and B and on the real table; the jobs
  API cross-check; every `FAIL` block; the PR run's step duration (AC-6).
- `## What was not checked`: per-suite times at four and five (C-1); how many
  suites were alive at once; any value other than 4 and 5; Windows and the
  developer machine; pull requests on the `--ci` skip path, which run no
  upstream suite.

### C-6. The commands behind AC-3, AC-4 and AC-5

    grep -c 'SELFTEST_JOBS:' .github/workflows/gates.yml                       # 1
    grep -cx '          SELFTEST_JOBS: <4 or 5>' .github/workflows/gates.yml   # 1, for the verdict's value
    grep -cx '        run: bash scripts/selftest.sh --ci' .github/workflows/gates.yml   # 1
    grep -c 'the longest suite alone is most of the optimum' .github/workflows/gates.yml   # 0
    grep -c 'HARNESS-173' .github/workflows/gates.yml                          # 1 or more
    grep -c 'sets SELFTEST_JOBS=4' scripts/selftest.sh                         # FIVE: 0
    git diff --quiet main -- scripts/selftest.sh .claude/harness/VERSION; echo $?   # FOUR, UNDECIDED: 0
    git ls-remote --heads origin 'trial/*'                                     # prints nothing
    git diff -U0 main -- .github/workflows/gates.yml | grep -E '^[-+]' | grep -vE '^(---|\+\+\+) ' | grep -vcE '^[-+]      #( |$)|^[-+]          SELFTEST_JOBS: [45]$'   # 0
    git diff --name-only main...HEAD                                           # only the Writes line's files and this story

A count of 0 from `grep -c` comes with exit status 1; read the number.

### C-7. Expected cost

- **CI:** two dispatches of 9 jobs. A job is a checkout and two full
  self-test steps, each 119 to 209 s as measured at four, so 5 to 8 minutes;
  the jobs of a dispatch run side by side. About 20 minutes of waiting in
  all, and about 100 to 140 runner-minutes, which cost nothing on a public
  repository. The PR's own run is 3 to 4 minutes.
- **Local:** the trial runs no suite on this machine. Writing the trial
  branch, reading two logs and writing the document is 30 to 45 minutes of
  the orchestrator's work.
- **The local self-test before the PR, if the procedure asks for it:** with
  `FOUR` or `UNDECIDED` only `gates.yml` changes among harness paths, and
  `--changed` selects the 5 suites whose source names it (`ci-local`,
  `doctor`, `lib`, `proven-tree`, `refresh`) of 38; not measured for that
  selection. With `FIVE`, `scripts/selftest.sh` changes, which selects every
  suite: recorded local runs of that size took 15 to 190 minutes, queued and
  unattended. The user chose to skip that run (`## Notes`, answer 3).

## Deferred verifications

<!-- None. A spike ships no assertion and mutates nothing. Its controls are in
     the method: the control jobs of C-1, and verdict.awk's two control tables
     (AC-2). -->

## Amendments

<!-- Acceptance criteria are frozen once the story leaves PLANNED. If one turns
     out to be wrong or unsatisfiable, stop, put it to the product owner, and
     record the change here: which AC, what it said, what it says now, who
     approved it and why. check-boundaries.sh fails a PR whose criteria differ
     from their last committed PLANNED state (else the base branch) without an
     entry here. Omit the section if unused.
     Head each entry AM-<n> (`- **AM-1 (AC-2).** ...`), and give it its
     adjudication record, a line of its own in this section, outside any
     comment or fence - check-boundaries.sh refuses a new entry without one:
       - **Adjudicated AM-<n>:** `fable` (resolved <name>), <date>, <what it reproduced>
     A claim that a criterion is wrong is also what an agent says when it
     wants to stop failing, so it is judged by a fresh `fable` dispatch - a
     `lead-po` on the ADJUDICATE row of models.conf, on different inputs, not
     the claimant's code - and that dispatch writes the judgement and the
     record line; the judgement is never the orchestrator's. An entry that
     follows a diff-review or PR-feedback finding routed RED or AMEND was
     judged by that review, so the orchestrator writes its record, naming the
     round and finding (or the PR-feedback item) and the model the review was
     planned on and resolved to:
       - **Adjudicated AM-<n>:** `fable` (resolved <name>), <date>, diff review round <r>, finding <f>
     Its being upheld does not replace the user's approval; both go in the
     entry. A change
     the user asked for unprompted is not a claim: `- **Adjudicated AM-<n>:**
     requested by the user, <date>`. -->

## Suppressions

<!-- One line per suppression this story's GREEN or GATES deliberately added:
     the path, the rule id in brackets, `approved by <who>`, and why that line
     and not a fix. check-boundaries.sh refuses any lint, type, coverage or
     mutation suppression a GREEN or GATES commit adds to source or config
     unless one line here names it. Omit the section if unused. -->

## Model guidance

Planned by `bash scripts/plan.sh write HARNESS-173` from `.claude/harness/models.conf`.
A PLAN, not a record: a session setting or an explicit override can beat both
this and the agent's own `model:` field, and nothing here can see which won.
The orchestrator still writes down the model each dispatch **resolved** to, by
name, below the table.

| Phase | Agent | Planned | Why |
|---|---|---|---|
| PLANNED | `lead-po` | `fable` | planning is the judgement phase - decomposition, the oracle partition, the contract - and planning is what fable is judged best at |
| RED | `test-developer` | `opus` | writing the failing tests, the negative controls and the handoff is development work, and opus is judged the stronger model for it |
| GREEN | `feature-developer` | `opus` | the failure mode of a weaker model here is reaching green by weakening a test, which is the one thing this harness exists to prevent |
| GATES | `feature-developer` | `opus` | same risk as GREEN, and a gate failure is where "make it stop complaining" is most tempting |
| DIFF-REVIEW | `lead-po` | `fable` | reading a whole diff for the defect no test was written for is judgement against the contract, and it is where a wrong call ships; a finding it labels goes back to GATES or RED, on opus |
| REVIEW | `lead-po` | `fable` | reading review feedback against the contract is orchestration judgement, and a wrong call here ships; a fix it finds goes back to GATES or RED, on opus |
| SCAFFOLD | `lead-po` | `opus` | source, tests and config in one indivisible derivation - code, with no failing test in front of any of it, so the stronger development model |
| ADJUDICATE | `lead-po` | `fable` | a claim that an acceptance criterion, a threshold or a frozen test is wrong is judged against the contract by a fresh dispatch on different inputs, never by the orchestrator that wants the answer; needed in any phase, so it is last |

**Resolved:**

<!-- One line per dispatch, as it happened: phase, agent, the model that
     actually ran, and — if a phase was planned for one model and ran on
     another — what that changed. A choice with no verdict is folklore. -->
- PLANNED (2026-12-23): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; dispatched for `/plan-story` with the session on `main` and no story active. No override was stated in its brief.
- A spike runs PLANNED, REVIEW, DONE, so the RED, GREEN, GATES and SCAFFOLD rows are not used. This is not a departure from the plan: no phase runs on a model other than its row. The trial itself (C-1 to C-3) is `gh` commands and one `awk` run by the orchestrator, with no dispatch; if it does dispatch one, it records the resolved model here.

## Out of scope

- **Any value other than 4 and 5.** At five slots the simulation's floor is
  the run-queue suite (93 to 97 s), so six gains nothing in the model. A
  trial of six, or of splitting that suite (HARNESS-158), is a new story.
- **A third dispatch, or more pairs, to settle an `UNDECIDED`.** C-1 says
  why.
- **A new test or assertion.** No suite reads the workflow's value today
  (C-4) and this story adds none; no floor changes.
- **The developer machine.** `SELFTEST_JOBS=4` in `CLAUDE.md`, the procedure
  and the two commands is about a Windows host, where the evidence is
  HARNESS-036's. It stays.
- **Making any suite faster or less sensitive to load.** If a suite fails at
  five, the story reports it with its output and stays at 4. It does not
  change the suite.
- **The colour-forced step, `ci-local.sh`, `boundaries.yml` and the
  `concurrency:` block.** Unchanged.
- **Keeping the trial workflow.** It exists on `trial/HARNESS-173` only and
  is deleted with the branch (AC-5).
- **`docs/backlog/stories/HARNESS-158.md`.** Another session's edit is in the
  tree; this story does not write that file.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

## Handoff: RED -> GREEN

<!-- Filled by the Test Developer at the end of RED. This is the ONLY channel
     to the Feature Developer, whose context is fresh. Must contain:
       * the exact command that runs the new tests
       * the failure output, and why it is the RIGHT failure
       * every file touched, and which AC each test covers
       * the EXPORT SHAPE the tests already pin: every module they import, the
         exact exported names and signatures, and the types the assertions
         destructure. Not a suggestion - a test already imports them, so a
         wrong guess is a compile error. Say what the tests do NOT constrain
         too, so it stays the implementer's choice.
       * any test that passed on arrival, and the probe or negative control
         that earns it
       * the EXPECTED VALUE of every negative control, as a table: threshold,
         candidate range, and the number the control measured. In RED the
         suite fails at import, so no assertion in it has run - the controls
         are claims until GREEN confirms them against the shipped module
       * anything discovered that changes the approach -->

## Regressions

<!-- REQUIRED if this story ever returned to RED after GREEN or GATES; omit
     otherwise. A test that is wrong is never edited into passing, and the
     return is not a footnote - it is the story failing to be one clean cycle,
     and the next person needs to know why. One block per return, headed
     R-<n> (`### R-1 (the count test)`), and carrying its adjudication
     record - a line of its own, outside any comment or fence, written by
     the fresh `fable` dispatch (a `lead-po` on the ADJUDICATE row of
     models.conf) that judged the claim the test is wrong; the judgement is
     never the orchestrator's. check-boundaries.sh refuses a new entry
     without one:
       - **Adjudicated R-<n>:** `fable` (resolved <name>), <date>, <what it reproduced>
     A return that follows a diff-review or PR-feedback finding routed RED
     or AMEND was judged by that review, so the orchestrator writes the
     record, naming the round and finding (or the PR-feedback item) and the
     model the review was planned on and resolved to:
       - **Adjudicated R-<n>:** `fable` (resolved <name>), <date>, diff review round <r>, finding <f>
     Then:
       * which test, what it asserted, and what was wrong with it
       * how the defect was found
       * what it asserts now
       * what earns it, since "watched it fail" cannot apply once the
         implementation exists - the corrected assertion passes on its first
         run and every run after, whether or not it asserts anything: either a
         PROBE (mutate the specific behaviour the test pins, paste the red,
         confirm the revert) or, where the defect was cost rather than
         correctness, a BEFORE/AFTER measurement taken under the gate command -
         not the plain test command, which is the faster one.
         PASTE THE OUTPUT. check-boundaries.sh refuses a PR whose Regressions
         or Gate probes section describes a failure without showing one.
         A result counts only as a block: a line beginning with three
         backticks or three tildes (a fence), or a line indented by exactly
         four spaces. Prose does not count, nor inline code in backticks, nor
         a tab, nor anything inside an HTML comment
       * whether GREEN was a no-op, and the command output proving the source
         was untouched and still passes -->

## Gate results

<!-- Written by scripts/gates.sh itself on every full run, stamped with the
     commit and a hash of the code it ran against. Do not paste or edit it:
     check-boundaries.sh refuses a PR whose recorded run does not match the
     code being merged. -->

## Gate probes

<!-- REQUIRED if this story adds or changes a gate, its command, or its
     evidence line. Omit the section entirely otherwise.
     A gate that has never been observed to fail is not a gate: break the thing
     it guards, run the gate, paste the failure, revert. A result counts
     only as a block: a line beginning with three backticks or three tildes
     (a fence), or a line indented by exactly four spaces. Prose does not
     count, nor inline code in backticks, nor a tab, nor anything inside an
     HTML comment. One block per gate:
       * what was broken, and where
       * the gate output proving it failed
       * confirmation the probe was reverted -->

## Scaffold inventory

<!-- REQUIRED for a bootstrap or chore story that writes production code under
     SCAFFOLD, where nothing forces a test to exist first, and for a spike that
     commits its throwaway code. Omit otherwise.
     One line per production file written, and for anything with behaviour
     rather than configuration, the test that covers it:
       src/core/palette.ts        - src/core/palette.test.ts
       vite.config.ts             - configuration, no behaviour
     check-boundaries.sh refuses the PR if any changed source file is not
     named here. -->

## Notes

- **Planned 2026-12-23** on `main` at `2020218`, by a `lead-po` dispatch for
  `/plan-story`: planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`);
  no override was stated in its brief. `new-story.sh` was run with `chore`,
  as the request named it, and `type:` was then set to `spike` by hand at
  PLANNED for the reason in `## Context`.
- **Why not a `chore`.** A chore here runs RED then GREEN, and there is
  nothing to write a failing test against: no script's behaviour changes in
  any verdict, and a test that pinned the workflow's number or the wording
  of its comment would be a needle on prose. `check-boundaries.sh` treats the
  two types alike except that a spike needs no gate record (block 3e), and
  the gate record here would be "0 ran, 7 unconfigured".
- **What stands in for the tests.** The trial's control jobs and
  `verdict.awk`'s control tables (AC-2), the commands of C-6, and the PR's
  required `gates` check at the kept value (AC-6).
- **Read from CI at planning** (`gh`, no run started): the summary lines of
  runs 51399262452 and 51381046944 are `assertion floors: all 38 suite(s)
  met their declared floor (11022 assertions executed, 10956 declared).` and
  `38 harness suite(s) passed.`; the jobs API gives the four-way step of
  51381046944 as 16:24:32Z to 16:28:01Z, 209 s, which agrees with the 208.7 s
  in `## Context`.
- **"The vCPU count" is itself unverified.** HARNESS-125 took 4 from the
  runner's documentation for public repositories. The trial's `nproc` lines
  are the first reading from a runner, and AC-4 puts them in the comment.
- **Questions for the user, to be answered before the first dispatch.** The
  planning dispatch cannot approve these. Its recommendation is what the
  story is written to; an answer that differs changes the lines named.
  1. *What saving keeps five?* Recommended: a balanced saving of 10 s or
     more (C-3, row 5). It is about 6% of the PR's wall time, and under it
     the change saves less than the spread between two identical runs is
     likely to be. A different number changes `KEEP` in `verdict.awk` and the
     table.
  2. *What does `UNDECIDED` do?* Recommended: stay at 4, record the numbers,
     close the story, no further dispatches. Deciding the number of runs
     after seeing them is how a trial finds what it hoped for.
  3. *If the verdict is `FIVE`, `scripts/selftest.sh`'s header must stop
     saying CI sets 4, and any edit to that file selects all 38 suites for
     the local pre-PR self-test (15 to 190 minutes recorded, unattended).*
     Recommended: make the edit and let the run queue in the background. A
     header that says 4 while CI runs 5 is the drift the comment in
     `gates.yml` already shows. The alternative is the user's to choose:
     accept the PR's own full CI self-test as the evidence for a
     comment-only edit and skip the local run.
- **Answers, the user, 2026-12-23, before any dispatch.** They settle the
  three questions above.
  1. Approved: the rule of C-3 as written, five kept at a balanced saving of
     10 s or more. It does not change once results are in.
  2. Approved with it: `UNDECIDED` stays at 4, is recorded, and starts no
     further runs.
  3. **The alternative, not the recommendation:** if the verdict is `FIVE`,
     the `scripts/selftest.sh` header is still corrected, and the local
     all-38-suite run is skipped. The PR's own full CI self-test is the
     evidence, and it must be green before the merge. This holds only while
     the edit to that file is comment lines and nothing else; show that with
     the diff. It does not cover the smaller local run of a `FOUR` or
     `UNDECIDED` verdict.
- **The trial was run, 2026-12-23**, by the orchestrator (Opus 5.6,
  `claude-opus-5-6`), with no dispatch. Runs 51417549313 and 51419047301, 18
  jobs, 36 steps, all `ok`. `verdict: FIVE`: balanced saving 13.1 s, five
  faster in 12 of 12 pairs, control difference 2.1 s, `nproc` 4 throughout.
  Evidence: `docs/wiki/audits/selftest-five-at-a-time-trial.md`.
- **C-1 amended in place, before the first dispatch.** The `runner` step's
  `run:` was a plain one-line value holding `trial: `, which YAML reads as a
  key, so GitHub rejected the file. It is now a block. The trial branch
  therefore carried two commits, not one; no job had run on the first.
- **The local self-test was not run**, by the user's answer 3. The edit to
  `scripts/selftest.sh` is one comment line:

      -# step sets SELFTEST_JOBS=4, the vCPU count of its runner (HARNESS-125), in a
      +# step sets SELFTEST_JOBS=5, one above its runner's 4 vCPUs (HARNESS-173), in a

  The PR's full CI self-test is the evidence and must be green before merge.
- AC-6: PR #255, `gates` run 51421105986 on `456dfbe`: `Harness self-test` success at five, 139 s, `38 harness suite(s) passed.` This is the full self-test that answer 3 asks for.
- DONE (2026-12-23): PR #255 merged as c080e9c (head 9b74f5d). CI on the head commit: `boundaries` and `gates` green. No reviews or comments.
