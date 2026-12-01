---
id: HARNESS-126
title: The CI self-test skips a pull request that changes no harness path
slug: the-ci-self-test-skips-a-pull-request-th
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-126-the-ci-self-test-skips-a-pull-request-th
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/selftest.sh, scripts/selftest-needed.sh, scripts/doctor.sh, .github/workflows/gates.yml, .claude/commands/advance-story.md, .claude/commands/complete-story.md, CLAUDE.md, .claude/tests/selftest.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/run-queue.test.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]  # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

The audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, finding CI-2 and
`## Decided` item 3: a consuming project's CI runs the whole harness
self-test on every pull request, including the ones that change no
`harness` path, where the upstream suites have nothing new to read. The
decision this story implements: on a pull request the CI self-test asks
`scripts/selftest-needed.sh`, and only on its `skip` answer runs a small
fixed set instead of every suite. Scheduled and manual runs always run in
full.

**The decision is the audit's; its evidence was re-measured, and one part
of it is wrong.**

- *How often.* The audit counted pull requests that changed no `harness`
  path: fantasy-world-builder 67 of 84, trump-crime-family 23 of 30,
  clean_calendar 82 of 96. Re-measured here for this repository, over the
  100 most recent merge commits on `main` since 2026-09-25 (first-parent
  diff, classified by `scripts/classify.sh --only harness`): **7 of 100**.
  So in the harness repository itself this story changes almost nothing:
  93 of 100 pull requests still run every suite. The saving is the
  consumers'. The same count in fantasy-world-builder's checkout, with its
  own `paths.conf`, gives **67 of 84**, the audit's number. The other two
  consumers were not re-measured; a consumer that adopts `--ci` measures
  its own.
- *What the step costs.* 429 s here (run 45223333374, the sum of the 35
  summary-line intervals); the audit has 344 s, 277 s and 250 s for the
  three consumers, not re-measured.
- *"Only the two tree guards read outside harness paths."* **False both
  ways.** `scripts/check-sigpipe.sh` and `scripts/check-grep-count.sh`
  enumerate through `classify.sh --list harness` (their own headers,
  `check-sigpipe.sh:75`, `check-grep-count.sh:74`), so on a pull request
  that changes no harness path they cannot change their answer either. And
  a consumer's own suites do read outside harness paths:
  fantasy-world-builder's `project-handoff.test.sh` and
  `project-sections.test.sh` read `docs/wiki/**`, which classifies `docs`.
  Upstream allows exactly that: `shipped-docs.test.sh` exempts
  `project-*.test.sh` from its "no suite reads the real `docs/`" rule
  because "it may read its own project's docs/". Skipping those suites on
  a docs-only pull request would lose a verdict.
- *Upstream suites.* A text scan of `.claude/tests/*.sh` at main `d495ae7`
  for a path directly after `$REPO_ROOT/` or `${REPO_ROOT}/` finds 62
  distinct paths: 50 classify `harness`, and the other 12 are lines of
  fixture scripts the suites write (`m/...`, `P1`, `mk`, `./docs/a`), not
  reads of this checkout. `shipped-docs.test.sh` (HARNESS-106 AC-3) pins
  the `docs/` half of that on every run. The scan reads text, not data
  flow; that limit is the same one HARNESS-106 wrote down.

So the skip path is: the two tree guards, kept because they are seconds and
the workflow header promises them on every PR, **and every
`project-*.test.sh` suite**, with its floor. What is skipped is exactly the
upstream suites, whose inputs the pull request did not change.

**The caveat the audit names, addressed.** After this story CI and the
local run trust one script: a wrong `skip` from `selftest-needed.sh` is no
longer caught by the PR's own CI run. Four things bound that:

1. What is shared is only the run/skip answer, which is one question,
   "does `classify` call any changed path `harness`", with every failure
   to answer it mapped to `run`. The `--suites` mapping (R1-R5), which is
   where the judgement is intricate, is not used by `--ci`: when any
   harness path changed, CI runs every suite, as today.
2. A harness refresh always changes harness paths, so the pull request
   that brings new upstream suites in always runs them all.
3. `schedule` and `workflow_dispatch` runs never ask. The weekly run is
   the backstop, and `scripts/doctor.sh` refuses to call CI complete when
   a workflow uses `--ci` and no workflow that runs the self-test has a
   `schedule:` trigger (AC-6). Without that check a consumer whose
   self-test lives in an `on: pull_request` workflow, as both consumers
   read for this story have it, would have no backstop at all.
4. The sentence that says "CI runs the self-test on the PR" is printed by
   `selftest-needed.sh` and repeated in `/advance-story`; it stops being
   true for a project that adopts `--ci` and is corrected (AC-7).

The required gate that fails if this breaks is `selftest`: the cases are
in `.claude/tests/selftest.test.sh`, `selftest-needed.test.sh` and
`doctor.test.sh`.

## Acceptance criteria

- **AC-1 (a pull request with no harness path)** — Given a fixture checkout
  where `selftest-needed.sh origin/main` answers `skip` (exit 1), with
  `GITHUB_EVENT_NAME=pull_request` and `GITHUB_BASE_REF=main`, when
  `bash scripts/selftest.sh --ci` runs, then no upstream suite is started
  (a marker suite in the fixture records that it did not run),
  `check-sigpipe.sh` and `check-grep-count.sh` are each run once, stdout
  carries the `selftest-needed: skip` line and the two `selftest: --ci`
  lines of Contract C-3, and the exit status is 0.
- **AC-2 (the project's own suites still run)** — Given the fixture of
  AC-1 with two `project-*.test.sh` suites floored in
  `project-floors.conf`, when `--ci` runs, then exactly those two suites
  run, their blocks and a floors line are printed, and a failing one, or
  one under its floor, makes the exit status 1.
- **AC-3 (a failing guard fails the step)** — Given the fixture of AC-1
  with a tree guard that exits 1, when `--ci` runs, then the other guard
  and the project suites still run, the guard's output is printed, the
  closing `passed` line is not, and the exit status is 1.
- **AC-4 (anything but a clean `skip` runs in full)** — Given the same
  fixture, when `--ci` runs in each of these states, then every suite
  runs, the exit status is that of `bash scripts/selftest.sh` with no
  argument in that state, and stdout from the first suite's header on is
  byte-identical to that run's: `GITHUB_EVENT_NAME` unset; `schedule`;
  `workflow_dispatch`; `push`; `pull_request` with `GITHUB_BASE_REF`
  empty; `pull_request` where `selftest-needed.sh` answers `run` (exit
  0); `selftest-needed.sh` exiting 2, exiting 127, or absent; either
  guard script absent. In the first four states nothing is printed before
  the first suite's header; in the others, the lines Contract C-2 names
  and no others.
  *Control:* the fixture differs from AC-1's by that one state each time,
  so the same fixture that skips in AC-1 is the one that runs in full
  here.
- **AC-5 (usage)** — Given `--ci` with any further argument, or after a
  suite name, when `selftest.sh` runs, then it exits 2 with a usage line
  on stderr and runs nothing.
- **AC-6 (doctor names a missing backstop)** — Given workflows where a
  step runs `scripts/selftest.sh --ci` and no workflow file that names
  `scripts/selftest.sh` has `schedule` under its `on:`, when
  `bash scripts/doctor.sh` runs, then the Continuous integration block
  prints a `MISSING  ci` line that names `--ci` and the absent schedule,
  does not print its `ok` line, and counts it as missing in the exit
  status. Given the same workflows with a `schedule:` trigger on the file
  that runs the self-test, or with no `--ci` anywhere, the block is as it
  is today.
- **AC-7 (the sentence that is no longer always true)** — Given
  `selftest-needed.sh` answering `skip`, in both modes, when its line is
  read, then it ends with the wording of Contract C-6 and nowhere says
  that CI runs the self-test on the PR; and the header of
  `selftest-needed.sh`, step 2 of GATES to REVIEW in
  `.claude/commands/advance-story.md` and `CLAUDE.md` say the same thing.
- **AC-8 (the template workflow)** — Given `.github/workflows/gates.yml`
  after this story, when it is read, then the `run:` line of the step
  named `Harness self-test` is exactly `bash scripts/selftest.sh --ci`,
  the job's checkout has `fetch-depth: 0`, the colour-forced step and the
  `on:` triggers are unchanged, the header comment says what `--ci` skips,
  what it never skips and that a workflow using it needs a schedule, and
  `bash scripts/ci-local.sh --dry-run` prints that same `run:` line.

## Contract

**Writes:** `scripts/selftest.sh`, `scripts/selftest-needed.sh`, `scripts/doctor.sh`, `.github/workflows/gates.yml`, `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `CLAUDE.md`, `.claude/tests/selftest.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

*Amended in RED (test-developer, 2026-11-30):* `.claude/tests/floors.test.sh`
added, here and in `touches:`. It carries the hand-copied mirror of every
floor in `floors.conf` (its `COUNTS` table), so raising the `selftest`,
`selftest-needed` and `doctor` floors for this story's new assertions has to
raise them there in the same commit or the `floors` suite fails.

*Amended in GREEN (feature-developer, 2026-11-30, on the orchestrator's
decision in `## Notes`):* `.claude/commands/complete-story.md` added here; it
was already in `touches:`. Its line 46 said CI runs the self-test on the PR on
a `skip`; corrected to the C-6 sense, untested.

RED may amend any block below, in place, with a reason; GREEN builds what
the amended block says. The acceptance criteria are not amendable this way.

**C-1. Where the logic lives: a mode of `scripts/selftest.sh`.**

    bash scripts/selftest.sh --ci

`--ci` is the only argument. Not a new script, for three reasons that were
checked: `doctor.sh` looks for the substring `scripts/selftest.sh` in the
workflows and still finds it; `ci-local.sh` replays `run:` lines one line
at a time (`workflow_steps` emits each line of a `run: |` block as its own
command), so the decision cannot be shell written in the workflow; and a
step-level `if:` is invisible to `ci-local.sh`, which would then run both
branches. The mode reads the two variables Actions sets on every run, so
the `run:` line holds no `${{ }}` expression.

*Amended in RED (test-developer, 2026-11-30), the usage line of AC-5:*
`--ci` followed by any argument (an empty one included), or `--ci` after a
suite name, exits 2 before the floors audit, the lock, `selftest-needed.sh`
and any guard or suite, with nothing on stdout; stderr's first line begins
`usage: bash scripts/selftest.sh`, and a stderr line that begins `usage:`
names `--ci`. AC-5
says "a usage line" without its text; this fixes the prefix the tests read,
in the form `selftest-needed.sh`'s usage already has, and leaves the rest of
the wording to GREEN.

**C-2. The decision.** In this order, and the first that applies decides:

1. `GITHUB_EVENT_NAME` is not exactly `pull_request` (unset included):
   **full**, silently. This is every `schedule`, `workflow_dispatch` and
   `push` run, and every local run, `ci-local.sh` included: a local replay
   of a `--ci` step runs every suite, which is never less than CI ran.
2. `GITHUB_BASE_REF` is empty, or `scripts/selftest-needed.sh`,
   `scripts/check-sigpipe.sh` or `scripts/check-grep-count.sh` is not a
   readable file beside this script: **full**, with one line on stdout
   before the first suite naming which.
3. Run `bash scripts/selftest-needed.sh "origin/$GITHUB_BASE_REF"` from the
   script's own root, and print its stdout. Exit 1: **skip path** (C-3).
   Any other status, 0 included: **full**; for a status other than 0 or 1,
   one line saying the status and that the run is in full.

"Full" means the run `bash scripts/selftest.sh` with no argument makes:
the floors audit, the run lock, the machine queue, `SELFTEST_JOBS`, the
same stdout after any line this block adds before the first suite, the
same exit status. `selftest-needed.sh` already answers `run` when the base
does not resolve or has no merge base with `HEAD`, so a shallow checkout
runs in full; that is why AC-8 asks for `fetch-depth: 0`.

**C-3. The skip path.** No floors audit of the whole file, no run lock for
the guards, no machine queue. In this order, all three whatever the
earlier ones returned:

1. `bash scripts/check-sigpipe.sh`, output passed through;
2. `bash scripts/check-grep-count.sh`, output passed through;
3. if any `.claude/tests/project-*.test.sh` exists: this script again,
   with those suite names as its arguments, in glob order, which is the
   several-name run HARNESS-094 defined (each named suite's floor applied,
   nothing else audited). If none exists, nothing, and no "no suites
   matched" message.

Before step 1, one line on stdout, where `<k>` is the number of project
suites and the bracketed part is printed only when `<k>` is 1 or more
(`—` is the em dash the script already holds in `D`):

    selftest: --ci — no harness path changed against origin/<base>: running the tree guards[ and <k> project suite(s)], not the upstream suites

After step 3, only when all three succeeded, one line:

    selftest: --ci — passed. The upstream suites were not run; they run on any pull request that changes a harness path, and in full on schedule.

Exit 0 when all three succeeded, else 1. A guard that cannot be started
counts as failed.

**C-4. `doctor.sh`.** In the existing Continuous integration block, after
the loop over `selftest.sh gates.sh check-boundaries.sh`: if any workflow
file's text holds `scripts/selftest.sh --ci`, then some workflow file whose
text holds `scripts/selftest.sh` must name `schedule` under its top-level
`on:`. The three spellings `ci-local.sh`'s `triggers_on_pull_request`
reads are the ones to read here, for `schedule`: the scalar or flow
sequence on the key's own line, or the first level of the block below it.
The logic is duplicated in `doctor.sh`, not shared: `ci-local.sh` is a
script, not a library. When the condition fails:

    MISSING  ci           scripts/selftest.sh --ci is used, and no workflow that runs the self-test has a schedule: trigger

followed by one indented line saying that `--ci` skips the upstream suites
on a pull request with no harness path and the scheduled full run is what
catches a wrong skip. It adds one to `ci_missing`, so the `ok` line is not
printed and the exit status counts it. Comment lines of a workflow (first
non-blank character `#`) do not count as a use of `--ci`; the existing
three checks keep reading the whole text, as today.

**C-5. `gates.yml`.** The checkout step gains `with: fetch-depth: 0`. The
`Harness self-test` step's `run:` value becomes
`bash scripts/selftest.sh --ci`; if the step carries an `env:` block when
this story starts (HARNESS-125 adds `SELFTEST_JOBS: 4`), it is left as it
is. The colour-forced step keeps the plain `bash scripts/selftest.sh`: it
never runs on a pull request here, and it is the scheduled full run that
C-4 asks for. The header comment above the step gains: what `--ci` does,
that it needs the base branch fetched, that `ci-local.sh` and every
non-pull-request event run in full, that a consumer whose self-test step
is in a workflow with no `schedule:` must add one, and the measured rate
in this repository (7 of 100).

**C-6. The wording.** `selftest-needed.sh`'s `skip` line, in both modes,
ends, after `(merge-base <short>)`:

    ; the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci

in place of `; CI runs the self-test on the PR`. That string is pinned
today, once each, by `.claude/tests/selftest-needed.test.sh`,
`.claude/tests/selftest.test.sh` and `.claude/tests/run-queue.test.sh`;
RED changes those three needles and nothing else in the assertions that
hold them. Each of the three is a test corrected against code that exists,
so it passes or fails on the wording alone: DV-3 earns them. The prose
that says the same thing is corrected to match: `selftest-needed.sh`
header lines 9 and 15-16 ("CI still runs the self-test", "CI's own run on
the PR is the backstop either way"), `advance-story.md` step 2 ("CI runs
the self-test on the PR either way"), and the `selftest-needed.sh` line of
`CLAUDE.md`'s command list if it says so. `selftest-needed.sh:79` ("CI's
full run is the backstop", about `--suites`) stays: `--ci` runs every
suite whenever a harness path changed.

**C-7. What `--ci` trusts, written where it is used.** The header of
`scripts/selftest.sh` gains a block for `--ci` that states the assumption
and its evidence as `## Context` has them: the upstream suites read only
harness paths (62 direct reads scanned at `d495ae7`, 50 harness, 12
fixture lines; `shipped-docs.test.sh` pins the `docs/` half), a project's
own suites may read anything and therefore always run, and the scheduled
full run is the only thing that catches a wrong `skip`.

**Callers of what changes.** No function changes its signature.
`selftest.sh`'s argument handling gains one case before `--changed`
(`scripts/selftest.sh:313`); the callers that pass arguments are
`.claude/commands/advance-story.md`, `complete-story.md`,
`.claude/agents/lead-po.md` (the `--changed` line of its GATES → REVIEW
duty) and `scripts/ci-local.sh` (through the workflow), and none passes
`--ci` today. One more reader of the argument string:
`scripts/run-lock.sh`'s `run_lock_full` / `run_lock_queues` decide from the
command `selftest.sh` hands `run_lock_acquire` (`scripts/selftest.sh${*:+ $*}`)
whether the run joins the machine queue, and they recognise only
`scripts/selftest.sh` and `scripts/selftest.sh --changed[ ...]`; a `--ci`
that resolves to full has to reach the lock as a full run (C-2), without a
change to `run-lock.sh`, which is not in this story's Writes.

*Amended in RED (test-developer, 2026-11-30):* the line was
`scripts/selftest.sh:307`; HARNESS-125 moved the `--changed` case to line
313. Checked against the tree: `.claude/agents/feature-developer.md` holds
no `selftest.sh` call with an argument, `lead-po.md` does, so the list names
it instead; `run-lock.sh` was missing from the list and is the one reader
whose behaviour the new argument changes.

**Oracle partition.**

| AC | Kind | Instruction to RED |
|---|---|---|
| AC-1 to AC-5 | mechanical | Fixture trees with stub `selftest-needed.sh` and stub guards that record that they ran and exit as told; pin whole lines, anchored. The marker suite that must NOT run is the negative half of AC-1 and the positive half of AC-4: the same file in both. |
| AC-4 "byte-identical" | mechanical | Compare against a no-argument run of the same fixture, as HARNESS-036 AC-2 compares two runs. |
| AC-6 | mechanical | Synthetic workflow fixtures, as `doctor.test.sh` already builds them; the whole `MISSING` line, and each of the three `on:` spellings with and without `schedule`. |
| AC-7 | mechanical | The exact string of C-6. |
| AC-8 | mechanical, read at REVIEW | No upstream suite can pin this repository's workflow text without failing in a consumer; `ci-local.test.sh`'s derivation covers the `--dry-run` clause. DV-2 runs the skip path over the real tree; the PR run is recorded in `## Notes`. |
| Context numbers | settled | Read out; do not re-derive. |

No test-only dependency.

## Deferred verifications

The budget is `rules.md`, "Mutation work per story". DV-1 is the defect put
back for the central claim. DV-3 is what the law owes for the three
assertions corrected against code that already exists. DV-2 is not a
mutation: it runs the skip path over the real tree, which every fixture
stubs. None runs the full self-test
locally.

**DV-1. A skip that does not check the event.** With step 1 of C-2 removed
from `scripts/selftest.sh` (one `scripts/mutate.sh` expression, so that a
`schedule` run is asked like a pull request), AC-4's `schedule` and
`workflow_dispatch` cases **must** fail, the marker suite not having run,
and AC-1 must still pass. Run against
`bash .claude/tests/selftest.test.sh` only. RED cannot run it: the mode
does not exist until GREEN. **Owner: GATES.**

Result (GATES, 2026-11-30): as predicted. AC-1 printed no FAIL line; AC-4's
`schedule` and `workflow_dispatch` cases fail on the marker suite not having
run (as do the unset and `push` cases, the same defect); 26 failures in all,
every one under AC-4. `mutate.sh --check` clean afterwards.

```
$ bash scripts/mutate.sh scripts/selftest.sh 's/if \[ "\${GITHUB_EVENT_NAME-}" != pull_request \]; then/if false; then/' -- bash .claude/tests/selftest.test.sh
=== mutate: scripts/selftest.sh (1 line(s) changed by s/if \[ "\${GITHUB_EVENT_NAME-}" != pull_request \]; then/if false; then/) ===
  371 -   if [ "${GITHUB_EVENT_NAME-}" != pull_request ]; then
  371 +   if false; then

  HARNESS-126 AC-1  a pull request with no harness path runs the guards and no upstream suite

  HARNESS-126 AC-2  the project's own suites still run on the skip path, with their floors

  HARNESS-126 AC-3  a failing tree guard fails the step, and everything else still runs

  HARNESS-126 AC-4  anything but a clean skip is the full run
    ...
    FAIL schedule: the marker suite ran
         expected: 1
         actual:   0
    FAIL schedule: no tree guard ran
         expected: 0 0
         actual:   1 1
    FAIL schedule: selftest-needed.sh was asked: not asked
         expected: not asked
         actual:   <origin/main>
    FAIL schedule: stdout from the first suite header on is the no-argument run's, byte for byte
    FAIL schedule: nothing is printed before the first suite header
    FAIL workflow_dispatch: the marker suite ran
         expected: 1
         actual:   0
    FAIL workflow_dispatch: no tree guard ran
    FAIL workflow_dispatch: selftest-needed.sh was asked: not asked
    FAIL workflow_dispatch: stdout from the first suite header on is the no-argument run's, byte for byte
    FAIL workflow_dispatch: nothing is printed before the first suite header
    ...
selftest: 512 passed, 26 failed

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-126/.claude/state/mutations/scripts_selftest.sh.20261130T213030Z.30268.bak) ===
```

**DV-2. The skip path over the real tree, with the real guards.** Every
fixture case stubs `selftest-needed.sh` and the two guards. So, in a
throwaway clone of the story branch (under the scratch directory, never a
worktree of this repository) with one commit on top that changes only a
file under `docs/`, run
`GITHUB_EVENT_NAME=pull_request GITHUB_BASE_REF=<story branch> bash scripts/selftest.sh --ci`.
In a clone the story branch is `origin/<story branch>`, so the diff is
that one docs file. It **must** print the real `selftest-needed: skip`
line with `1 changed path(s)`, both `selftest: --ci` lines of C-3, start
no suite (no `<name>: <n> passed` line in its output) and exit 0. Paste
the output. It runs the two real guards and nothing else, so it is
seconds to minutes and does not queue. RED and GREEN could run it only
once the mode exists and is committed. **Owner: GATES.**

Result (GATES, 2026-11-30): as predicted. Clone of the story branch at
804c0e3 under the session scratch directory, one commit on top appending a
line to `docs/wiki/stack.md`. The real skip line with `1 changed path(s)`,
both C-3 lines, the two real guards, no `<name>: <n> passed` line, exit 0.

```
$ GITHUB_EVENT_NAME=pull_request GITHUB_BASE_REF=story/HARNESS-126-the-ci-self-test-skips-a-pull-request-th bash scripts/selftest.sh --ci
selftest-needed: skip — no harness path among 1 changed path(s) against origin/story/HARNESS-126-the-ci-self-test-skips-a-pull-request-th (merge-base 804c0e3); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
selftest: --ci — no harness path changed against origin/story/HARNESS-126-the-ci-self-test-skips-a-pull-request-th: running the tree guards, not the upstream suites
check-sigpipe: scanned 67 shell file(s), 60 with pipefail, 0 finding(s)
check-grep-count: scanned 67 shell file(s), 0 finding(s)
selftest: --ci — passed. The upstream suites were not run; they run on any pull request that changes a harness path, and in full on schedule.
exit=0
```

At REVIEW, not as a verification: record in `## Notes` that the story's
own PR run printed `selftest-needed: run` and every suite's block (this
PR changes harness paths, so it must run in full). That run cannot show
that `fetch-depth: 0` works, because a base that is not fetched also
answers `run`. The first docs-only pull request after the merge shows
it; whoever opens that PR adds its `selftest: --ci` lines to this story's
`## Notes`.

**DV-3. The corrected wording is earned.** With the new ending of C-6
changed by one word in `scripts/selftest-needed.sh` (one
`scripts/mutate.sh` expression), the assertion that holds the needle in
`.claude/tests/selftest-needed.test.sh` **must** fail. One mutation, one
suite; the same needle in `selftest.test.sh` and `run-queue.test.sh` is
the same string read through a longer path and is not mutated separately.
RED cannot run it: in RED the new wording is not printed, so all three
fail for the ordinary reason. **Owner: GATES.**

Result (GATES, 2026-11-30): as predicted. One word, `where` to `when`; the
expression matches both printf lines of the skip text (168 and 172), which
is one ending printed from two places. Every pinned-line assertion that
holds the needle fails: 12 failures, six cases from root and subdir.
`mutate.sh --check` clean afterwards.

```
$ bash scripts/mutate.sh scripts/selftest-needed.sh 's/its schedule where the workflow uses --ci/its schedule when the workflow uses --ci/' -- bash .claude/tests/selftest-needed.test.sh
=== mutate: scripts/selftest-needed.sh (2 line(s) changed by s/its schedule where the workflow uses --ci/its schedule when the workflow uses --ci/) ===
    FAIL source, test, docs, manifest, config and vendor paths only (and an ignored untracked file) answer skip with the count and the base [from root]: the first line is exactly the pinned line
         expected: selftest-needed: skip — no harness path among 6 changed path(s) against main (merge-base 580a56c); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
         actual:   selftest-needed: skip — no harness path among 6 changed path(s) against main (merge-base 580a56c); the full self-test still runs in CI: on the PR, or on its schedule when the workflow uses --ci
    FAIL ... [from subdir]: the first line is exactly the pinned line
    FAIL a branch with no changes at all answers skip with `0 changed path(s)` [from root]: the first line is exactly the pinned line
    FAIL a branch with no changes at all answers skip with `0 changed path(s)` [from subdir]: the first line is exactly the pinned line
    FAIL control: the same fixture with no argument resolves main and gives the other answer [from root]/[from subdir]: the first line is exactly the pinned line
    FAIL control: `selftest-needed.sh main` on the same fixture gives the other answer [from root]/[from subdir]: the first line is exactly the pinned line
    FAIL a source-only diff: nothing on stdout, exit 1, the existing skip line on stderr [from root]: stderr is exactly the pinned text
         expected: selftest-needed: skip — no harness path among 1 changed path(s) against main (merge-base 6e205c2); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
         actual:   selftest-needed: skip — no harness path among 1 changed path(s) against main (merge-base 6e205c2); the full self-test still runs in CI: on the PR, or on its schedule when the workflow uses --ci
    FAIL a source-only diff: ... [from subdir]: stderr is exactly the pinned text
    FAIL control: `--suites` on the same fixture resolves main and selects nothing [from root]/[from subdir]: stderr is exactly the pinned text
selftest-needed: 1159 passed, 12 failed

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-126/.claude/state/mutations/scripts_selftest-needed.sh.20261130T213650Z.44342.bak) ===
```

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

Planned by `bash scripts/plan.sh write HARNESS-126` from `.claude/harness/models.conf`.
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

- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of four (HARNESS-124 to 127). The oracle partition is in `## Contract`: AC-1 to AC-7 mechanical, AC-8 read at REVIEW.
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- GATES, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported. DV-1..3 as predicted; gates exit 0 (nothing configured).
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-30; no override reported. Verdict Ship; one Should fix (RED), two Nice to have (GATES).
- RED return R-1/R-2, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- GREEN re-entry (round 1 findings 2 and 3), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-30; no override reported. Verdict Ship; one Nice to have (RED).

<!-- One line per dispatch, as it happened: phase, agent, the model that
     actually ran, and — if a phase was planned for one model and ran on
     another — what that changed. A choice with no verdict is folklore. -->
## Out of scope

- Any consumer's workflow. `.github/workflows/**` is project-owned and a
  refresh does not touch it. A consumer adopts `--ci` in its own story:
  change the `run:` line, make sure the job fetches the base branch, add a
  `schedule:` if `doctor.sh` asks for one.
- `scripts/ci-local.sh` and `.claude/tests/ci-local.test.sh`. The local
  replay runs a `--ci` step in full because the two `GITHUB_*` variables
  are unset; making it imitate a pull request is a separate decision.
- Using `selftest-needed.sh --suites` in CI, that is, running only the
  selected suites on a pull request that did change a harness path. CI
  keeps running every suite there; that is the backstop the `--suites`
  mapping's known limit relies on.
- The run/skip rule of `selftest-needed.sh` itself, the classifier, and
  `paths.conf`. Only the last clause of the `skip` line changes.
- A guard that every upstream suite reads only harness paths, beyond what
  `shipped-docs.test.sh` already pins for `docs/`. The evidence is a text
  scan, written down in C-7; a rule over the tree is its own story.
- The colour-forced step, `boundaries.yml`, `SELFTEST_JOBS`, start order
  and `concurrency:` (HARNESS-125), and the push skip (HARNESS-127).
- Dropping the two tree guards from the skip path. They scan harness
  shell files only, so they cannot change their answer on such a pull
  request; they stay because they cost seconds and the workflow promises
  them on every PR.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Every case is a fixture-level integration test of a real script against a
throwaway tree; nothing reads this checkout's workflows (AC-8 is read at
REVIEW, per the oracle table).

**`.claude/tests/selftest.test.sh`** - new block `HARNESS-126`, at the end,
134 assertions. One fixture, `CI_FX` (`make_project_fixture`), with the real
`scripts/selftest.sh` and STUB `selftest-needed.sh`, `check-sigpipe.sh` and
`check-grep-count.sh`: each stub appends a record to `ci/ran/<name>` (the
needed stub records its arguments as `<arg>`), prints one fixed line, and
exits with `ci/<name>.rc` (needed default 1 = skip, guards default 0).
Suites: `upstream` (THE MARKER, 3 assertions, floors.conf; records
`ci/ran/upstream`), and from AC-2 `project-alpha` (2) and `project-beta` (1,
fails while `ci/beta.fail` exists), floored in `project-floors.conf`.
`GITHUB_EVENT_NAME` / `GITHUB_BASE_REF` are set or removed on every run
(`ci_run`), because this suite itself runs inside Actions.

| Case | AC | Level / oracle |
|---|---|---|
| skip path, no project suite: exit 0, marker not run, each guard once, needed asked `<origin/main>`, whole stdout = golden (skip line, C-3 opening line without the project clause, both guard lines, C-3 passed line), no `No suites matched` on stderr | AC-1 | whole-stdout golden + anchored lines |
| `GITHUB_BASE_REF=release`: needed asked `<origin/release>`, opening line names `origin/release` | AC-1, C-2 step 3 | anchored line |
| two project suites: whole stdout = skip line + opening line `... and 2 project suite(s) ...` + guard lines + the stdout of `selftest.sh project-alpha project-beta` in the same fixture + passed line; each ran once; marker not run; exactly two `=== ===` headers; the two-suite floors line | AC-2 | golden built from the several-name run (C-3 step 3) |
| `project-beta` failing: exit 1, `1 of 2 harness suite(s) FAILED.`, no passed line, both guards ran | AC-2 | anchored lines |
| `project-alpha` floored at 3: exit 1, the whole shortfall line naming `project-floors.conf`, no passed line | AC-2 | anchored line |
| `check-sigpipe.sh` exits 1 / `check-grep-count.sh` exits 1: exit 1, its output line, the other guard ran once, both project suites ran, no passed line (marker not run, first case) | AC-3 | anchored lines, run records |
| eleven full states (EVENT unset, schedule, workflow_dispatch, push; pull_request + empty BASE_REF; needed answering run / exiting 2 / 127 / absent; sigpipe absent; grep-count absent): exit = the no-arg run's, marker ran, no guard ran, what needed was asked, stdout's last N lines byte-identical to the no-arg run's N lines, and the prefix: nothing (first four), exactly the stub's `run` line (run), or exactly one line matching `GITHUB_BASE_REF` / the status and `full` / the absent script's name | AC-4 | `cmp` against the no-argument run of the same fixture, as HARNESS-036 AC-2 does |
| `push` with the marker failing: no-arg run exits 1, `--ci` exits 1 and is byte-identical | AC-4 (exit clause with a non-zero status) | `cmp` |
| `--ci x`, `--ci --ci`, `--ci ''`, `project-alpha --ci`, in the skip state: exit 2, empty stdout, stderr's first line begins `usage: bash scripts/selftest.sh`, a `usage:` line on stderr names `--ci`, no record in `ci/ran` | AC-5 | anchored prefix, run records |
| the `--changed` no-selection line now ends with C-6's wording (needle only) | AC-7 | existing whole-line assertion |

**`.claude/tests/doctor.test.sh`** - new block `HARNESS-126 AC-6`, at the
end, 56 assertions. Synthetic workflows in the suite's fixture, as the
existing CI block builds them; `boundaries.yml` runs check-boundaries,
`gates.yml` runs the self-test and `gates.sh`. A MISSING case asserts five
things: the whole `MISSING  ci` line of C-4 exactly once, the next line
indented and naming `--ci`, no ok line, `1 thing(s) missing.`, exit 1. An
ok case asserts three: the existing ok line exactly once, no
`  MISSING  ci ` line, exit 0.

| Case | Expected |
|---|---|
| `--ci`, `on: pull_request` / `on: [push, pull_request]` / block mapping / block sequence, no schedule | MISSING (AC-6, each spelling without) |
| control: `on: pull_request # schedule` | MISSING |
| control: `# schedule:` comment under `on:`, `schedule:` one level too deep (under `push:`), `'schedule'` in an `env:` expression | MISSING |
| control: `schedule` only on `boundaries.yml`, which does not run the self-test | MISSING |
| `--ci`, `on: schedule` / `on: [pull_request, schedule]` / block `schedule:` + cron / block `- schedule` | ok (AC-6, each spelling with) |
| `--ci` on `gates.yml`, schedule on a separate `nightly.yml` that runs `bash scripts/selftest.sh` | ok |
| no `--ci`, no schedule | ok (unchanged) |
| `--ci` only on a `#` comment line, no schedule | ok (C-4: comment lines are no use of `--ci`) |

**`.claude/tests/selftest-needed.test.sh`** - `CI_TAIL` changed to C-6's
ending (the one needle the skip-line assertions share: 12 assertions read
it), and a new block `HARNESS-126 AC-7`, 6 assertions: the header (opening
comment block up to the `--suites` section, joined) no longer holds `CI
still runs the self-test` nor `CI's own run on the PR is the backstop either
way`, and names `schedule`; `advance-story.md` step 2 (the existing
`AS_STEP2` join) no longer holds `CI runs the self-test on the PR` and names
`schedule`; plus a precondition that the header was read.

**`.claude/tests/run-queue.test.sh`** - `HDR_Z` needle only (C-6). No
assertion added.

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

Written by the RED test-developer, planned `opus`, resolved Opus 5.5
(`claude-opus-5-5`), 2026-11-30, no override. Nothing committed.

### Commands

    bash .claude/tests/selftest.test.sh          # AC-1..AC-5, and AC-7's --changed line
    bash .claude/tests/selftest-needed.test.sh   # AC-7
    bash .claude/tests/doctor.test.sh            # AC-6
    bash .claude/tests/run-queue.test.sh         # AC-7's needle (HDR_Z), no new assertion
    bash .claude/tests/floors.test.sh            # the floors mirror, which this RED raised

Run one at a time, each through `bash scripts/attest.sh -- ...`. Never the
full self-test.

### Records (attest, this tree)

All on tree `2e66c9d68d3fb4d6afc9e456b042275a2ec0c739`, status `ok` (local
runs on the Windows/Git Bash host; no CI timing was taken):

    bash .claude/tests/selftest.test.sh         exit 1  248s  last: selftest: 449 passed, 89 failed
                                                log: .claude/state/attest-logs/20261130T202623Z.31949.log
    bash .claude/tests/selftest-needed.test.sh  exit 1  492s  last: selftest-needed: 1154 passed, 17 failed
                                                log: .claude/state/attest-logs/20261130T203034Z.39123.log
    bash .claude/tests/doctor.test.sh           exit 1   54s  last: doctor: 92 passed, 35 failed
                                                log: .claude/state/attest-logs/20261130T203848Z.53856.log
    bash .claude/tests/run-queue.test.sh        exit 1  475s  last: run-queue: 900 passed, 1 failed
                                                log: .claude/state/attest-logs/20261130T203944Z.55930.log
    bash .claude/tests/floors.test.sh           exit 0    8s  last: floors: 9 passed, 0 failed
                                                log: .claude/state/attest-logs/20261130T204741Z.72330.log
    bash scripts/gates.sh --fast                exit 0    1s  last: All required gates passed (0 ran, 5 unconfigured, 0 known).
                                                log: .claude/state/attest-logs/20261130T204751Z.72685.log

`gates.sh --fast` has nothing to say about these tests in this repository:
`project.conf` is unbootstrapped and every gate is unconfigured, so no gate
runs a suite. The suites' own runs above are the evidence; the `selftest`
required CI check is where they are judged. The new selftest block's own
cost was not measured against a run without it (both local runs of the
suite, 240 s and 248 s, already held it); it sets no timeout and holds on
nothing, so it cannot hang: in RED every `--ci` run returns at once with
exit 1.

`run-queue.test.sh`, its one failure (the C-6 needle, `HDR_Z`):

    HARNESS-111 AC-4, AC-1 control  beside a held queue: a --changed run that selects no suite, and one with the queue off
      FAIL AC-4: its stdout is exactly the selected-no-suite line
           expected: selftest: --changed selected no suite — selftest-needed: skip — no harness path among 1 changed path(s) against main (merge-base 257ac87); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
           actual:   selftest: --changed selected no suite — selftest-needed: skip — no harness path among 1 changed path(s) against main (merge-base 257ac87); CI runs the self-test on the PR

### Verbatim failures (from the logs above)

`selftest.test.sh`, the one pre-existing assertion whose needle changed (C-6):

    HARNESS-094 AC-7  --changed with no harness change runs nothing, exit 1
      FAIL and stdout is exactly the selected-no-suite line, the skip line appended
           expected: selftest: --changed selected no suite — selftest-needed: skip — no harness path among 1 changed path(s) against main (merge-base 5130a79); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
           actual:   selftest: --changed selected no suite — selftest-needed: skip — no harness path among 1 changed path(s) against main (merge-base 5130a79); CI runs the self-test on the PR

`selftest.test.sh`, the new block (excerpt; every `--ci` run today exits 1
with `No suites matched '--ci'` on stderr and nothing on stdout):

    HARNESS-126 AC-1  a pull request with no harness path runs the guards and no upstream suite
      FAIL `--ci` on a pull_request against main, needed answering skip, exits 0
           expected: 0
           actual:   1
      FAIL check-sigpipe.sh ran exactly once
           expected: 1
           actual:   0
      FAIL selftest-needed.sh was asked about origin/main, and only that
           expected: <origin/main>
           actual:   not asked
      FAIL stdout is the skip line, the opening line, both guards' output and the passed line, in that order, and nothing else
           expected: identical
           actual:   differ:
           1,5d0
           < selftest-needed: skip — no harness path among 1 changed path(s) against origin/main (merge-base 0abc123); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
           < selftest: --ci — no harness path changed against origin/main: running the tree guards, not the upstream suites
           < check-sigpipe: stub ran, exit 0
           < check-grep-count: stub ran, exit 0
           < selftest: --ci — passed. The upstream suites were not run; they run on any pull request that changes a harness path, and in full on schedule.
      FAIL with no project suite, stderr carries no `No suites matched` line
           expected: 0
           actual:   1
    HARNESS-126 AC-4  anything but a clean skip is the full run
      FAIL schedule: exits as the no-argument run does
           expected: 0
           actual:   1
      FAIL schedule: the marker suite ran
           expected: 1
           actual:   0
      FAIL schedule: nothing is printed before the first suite header
           expected:
           actual:   <stdout has 0 line(s), fewer than the full run's 15>
      FAIL selftest-needed.sh exiting 2: exactly one line before the first suite header, matching /(^|[^0-9])2([^0-9]|$).*full|full.*(^|[^0-9])2([^0-9]|$)/
           expected: 1 1
           actual:   1 0
    HARNESS-126 AC-5  --ci takes no other argument
      FAIL `--ci x`: exits 2
           expected: 2
           actual:   1
      FAIL `--ci x`: stderr's first line is a usage line for scripts/selftest.sh
           expected: usage: bash scripts/selftest.sh
           actual:   No suites matched '--ci'. Looke

`selftest-needed.test.sh` (12 needle failures of the same shape, then AC-7's prose):

      FAIL source, test, docs, manifest, config and vendor paths only (and an ignored untracked file) answer skip with the count and the base [from root]: the first line is exactly the pinned line
           expected: selftest-needed: skip — no harness path among 6 changed path(s) against main (merge-base 1998edb); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
           actual:   selftest-needed: skip — no harness path among 6 changed path(s) against main (merge-base 1998edb); CI runs the self-test on the PR
    HARNESS-126 AC-7: the header and advance-story.md no longer say CI runs the self-test on every PR
      FAIL the header no longer says `CI still runs the self-test`
           expected: 0
           actual:   1
      FAIL the header no longer says CI's own run on the PR is the backstop either way
           expected: 0
           actual:   1
      FAIL the header names the scheduled full run as what still runs the self-test
           expected: yes
           actual:   no
      FAIL advance-story.md's step 2 no longer says CI runs the self-test on the PR
           expected: 0
           actual:   1
      FAIL advance-story.md's step 2 names the scheduled full run
           expected: yes
           actual:   no

`doctor.test.sh` (seven MISSING cases, five failures each, the same shape):

      FAIL AC-6 scalar `on: pull_request`: the MISSING ci line for --ci without a schedule, exactly once
      FAIL AC-6 scalar `on: pull_request`: the line after it is indented and names --ci
      FAIL AC-6 scalar `on: pull_request`: the ok ci line is not printed
      FAIL AC-6 scalar `on: pull_request`: it is counted: one thing missing
      FAIL AC-6 scalar `on: pull_request`: and doctor exits 1

Why these are the right failures: no suite fails to load, no syntax or
fixture error; every failure is an assertion about the absent mode, the
absent doctor check, or the old wording. Outside the new blocks, the only
failures are the C-6 needles (1 in selftest, 12 in selftest-needed, 1 in
run-queue), each showing the old ending as `actual`.

### One line per test

See `## Test plan` for the full table; per AC:

- AC-1: `selftest.test.sh` "HARNESS-126 AC-1" (12): exit 0; marker not run;
  each guard once; needed asked `<origin/main>` (and `<origin/release>` for
  `GITHUB_BASE_REF=release`); the skip line, opening line and passed line
  each exactly once; whole stdout = golden; no `No suites matched`.
- AC-2: "HARNESS-126 AC-2" (16): two preconditions on the several-name
  reference; whole stdout = golden built from that run; each project suite
  once; marker not run; two headers; the floors line; failing suite and
  under-floor suite each exit 1 with no passed line.
- AC-3: "HARNESS-126 AC-3" (11): each guard exiting 1, in turn: exit 1, its
  line printed, the other guard and both project suites ran, no passed line.
- AC-4: "HARNESS-126 AC-4" (75): two preconditions; eleven states x six
  (exit = no-arg, marker ran, no guard ran, what needed was asked, tail
  byte-identical, prefix); the failing-marker state (one precondition + six).
- AC-5: "HARNESS-126 AC-5" (20): four argument shapes x (exit 2, empty
  stdout, usage prefix, a `usage:` line naming `--ci`, no record).
- AC-6: `doctor.test.sh` "HARNESS-126 AC-6" (56): seven MISSING cases x 5,
  seven ok cases x 3.
- AC-7: `selftest-needed.test.sh` CI_TAIL (12 assertions read it) and
  "HARNESS-126 AC-7" (6); `selftest.test.sh` line in HARNESS-094 AC-7;
  `run-queue.test.sh` HDR_Z.
- AC-8: none, by the oracle table (read at REVIEW).

### Files touched

- `.claude/tests/selftest.test.sh` - needle + HARNESS-126 block (+134)
- `.claude/tests/selftest-needed.test.sh` - CI_TAIL + AC-7 block (+6)
- `.claude/tests/doctor.test.sh` - AC-6 block (+56)
- `.claude/tests/run-queue.test.sh` - HDR_Z needle only (+0)
- `.claude/tests/floors.conf` - `selftest` 404 -> 538, `selftest-needed`
  1165 -> 1171, `doctor` 71 -> 127; `run-queue` unchanged (901)
- `.claude/tests/floors.test.sh` - the same three numbers in its `COUNTS`
  mirror (added to `touches:` and the Contract's Writes, amended in place)
- this story: `## Contract` (three amendments, each marked), `## Test plan`,
  this section

Each new floor equals the executed count measured in RED (538, 1171, 127):
every new assertion is unconditional, so the count is the same in GREEN.

### The interface the tests pin (stated as fact)

No module is imported; the tests drive scripts. What they fix:

- `bash scripts/selftest.sh --ci`, run from the root with cwd = root.
- The decision reads exactly `GITHUB_EVENT_NAME` and `GITHUB_BASE_REF`.
- Step 3 runs `scripts/selftest-needed.sh` with exactly one argument,
  `origin/$GITHUB_BASE_REF` (the stub records `<origin/main>`), and copies its
  stdout to stdout first, before anything else `--ci` prints.
- The guards are run with no arguments, sigpipe then grep-count, their stdout
  passed straight to stdout, once each.
- The two C-3 lines are pinned whole (the em dash `—`, `origin/<base>`, the
  bracketed ` and 2 project suite(s)` clause present only with project
  suites). The skip-path stdout is exactly: needed's stdout, the opening
  line, sigpipe's stdout, grep-count's stdout, the stdout of
  `selftest.sh project-alpha project-beta` (step 3, byte for byte; none when
  there is no project suite), the passed line.
- Full states: stdout = [C-2 line(s)] + the no-argument run's stdout, byte for
  byte; exit = the no-argument run's.
- C-2 step 2 is a check that the three scripts exist: a stub that is absent
  must give one line naming it (`selftest-needed.sh`, `check-sigpipe.sh`,
  `check-grep-count.sh`) and selftest-needed must then NOT be run (the tests
  assert `not asked` when a guard is absent - step 2 precedes step 3).
- Usage: exit 2, stdout empty, stderr line 1 begins `usage: bash
  scripts/selftest.sh`, a `usage:` line names `--ci` (Contract C-1 amendment).
- doctor: the whole MISSING line of C-4, with the existing `  MISSING  %-12s`
  layout; the next line starts with whitespace and contains `--ci`; counted
  in `missing` (`1 thing(s) missing.`, exit 1); ok line absent.

NOT constrained (GREEN's choice): the wording of the C-2 lines beyond the
token each must hold (`GITHUB_BASE_REF`; the status number as its own token
plus the word `full`; the absent script's file name); the rest of the usage
text; the indented doctor line beyond `--ci`; whether the three "never ran
before the guards" trailer lines of the existing CI block also print for the
new MISSING line; anything on stderr in the full and skip states (only AC-1
asserts the absence of `No suites matched`); the run lock and the machine
queue (see GREEN notes).

### Passed on arrival (in RED), and what earns each

The mode does not exist, so `--ci` runs nothing: every assertion that says
something did NOT happen passes vacuously today. 46 assertions in the new
selftest block, by kind:

- "the marker suite `upstream` did not run" (AC-1, AC-2, AC-3): earned when
  GREEN runs the skip path, and by DV-1 from the other side.
- "no tree guard ran" (12 AC-4 cases) and "selftest-needed.sh was asked:
  not asked" (the four non-PR states, the empty base, the three absent
  scripts, the failing-marker push): earned by DV-1, which makes a `schedule`
  run ask selftest-needed and must turn the `schedule` and
  `workflow_dispatch` cases red.
- the "closing passed line is not printed" checks (AC-2 x2, AC-3 x2) and the
  exit-1 checks of AC-2's failing and under-floor cases, AC-3's two guard
  cases, and AC-4's failing-marker case: today `--ci` exits 1 for an
  unrelated reason. They become meaningful only once AC-1's exit-0 case is
  green on the same fixture, which is the control for all of them.
- AC-5's "prints nothing on stdout" and "no record" (x4): today's
  `No suites matched` path also prints and runs nothing. AC-5's other three
  assertions per case fail in RED (exit 1, the first stderr line, the
  `usage:` line).
- doctor: the seven ok cases (21 assertions) pass today, by design: they
  pin that the block is "as it is today" with a schedule or without `--ci`.
  The MISSING cases (35) fail.
- selftest-needed: "precondition: the header block was read" passes.

None of these was mutated in RED: there is no implementation to mutate.

### Negative controls: expected values

No control could be observed through the suites in RED, because the mode
and the doctor check do not exist. The selftest preconditions did run
(they need only the no-argument and several-name runs, which exist today).

| Control | Asserted | Expected | Measured in RED |
|---|---|---|---|
| marker `upstream` on the skip path (AC-1/2/3) | `ci_ran upstream` | 0 | 0 (vacuous: `--ci` ran nothing) |
| marker in the no-argument run (AC-4 precondition) | `ci_ran upstream` | 1 | 1 (assertion ran and passed) |
| no-arg run exit, passing fixture | `CI_FULL_RC` | 0 | 0, 15 stdout lines |
| no-arg run exit, marker failing | `CI_FULL_RC` | 1 | 1 |
| several-name reference `project-alpha project-beta` | exit, floors line | 0, `assertion floors: all 2 suite(s) met their declared floor (3 assertions executed, 3 declared).` | 0, line present once |
| AC-6 reader controls (`# schedule` on the on: line; `# schedule:` under on:; `schedule:` under `push:`; `'schedule'` in an `env:` expression) | MISSING | 1 MISSING line each | not observable in RED (no check). Measured outside the framework by running `ci-local.sh`'s `triggers_on_pull_request` awk with `pull_request` replaced by `schedule` over each fixture's `on:` text: `none` for all four controls and the four no-schedule spellings; `schedule` for the four with-schedule spellings and for `nightly.yml` |
| schedule only on a workflow that does not run the self-test | MISSING | 1 | the same reader says `schedule` for that `boundaries.yml`; the MISSING verdict depends on GREEN restricting the search to files naming `scripts/selftest.sh` |
| `--ci` only in a comment line | ok, no MISSING | 1 ok line, 0 MISSING | 1 / 0 (passes today, vacuously) |

GREEN confirms each against the shipped code: the AC-6 controls go from
"not observable" to the asserted MISSING count, and the vacuous ones turn
meaningful once the positive cases on the same fixture are green.

### Deferred verifications

- DV-1 (skip without the event check): **declined in RED** - the mode does not
  exist, so there is no step 1 to remove. Owner GATES, as written.
- DV-2 (skip path over the real tree): **declined in RED** - needs the mode
  committed. Owner GATES.
- DV-3 (the corrected wording earned): **declined in RED** - the new wording
  is not printed yet, so the three needles fail for the ordinary reason
  (pasted above). Owner GATES.

### Callers checked against the tree

`grep -rnE 'scripts/selftest\.sh +[-a-z"$]'` over scripts, agents, commands,
skills, `.github` and `CLAUDE.md`: `advance-story.md`, `complete-story.md`
and `lead-po.md` pass `--changed`; `feature-developer.md` names no
`selftest.sh` call at all; `run-lock.sh:113-121` reads the command string.
None passes `--ci`. The Contract's Callers paragraph is amended to say so
and to fix the line number (313, not 307).

### GREEN notes (discovered in RED)

1. **The machine queue.** `selftest.sh` hands `run_lock_acquire` the command
   `scripts/selftest.sh${*:+ $*}`. `run-lock.sh`'s `run_lock_full` and
   `run_lock_queues` recognise only `scripts/selftest.sh` and
   `scripts/selftest.sh --changed[ ...]`, so a `--ci` that resolves to full
   would NOT queue, against C-2's "the run lock, the machine queue". Clear
   the argument (e.g. `set --`) once `--ci` resolves to full, before the
   lock; `run-lock.sh` is not in Writes. No test pins this
   (`_lib.sh` exports `HARNESS_RUN_QUEUE=off` for every fixture run).
2. `ONLY="$1"` is set before the argument handling; a full `--ci` must not
   leave `ONLY=--ci` (the `No suites matched` message) or `WANT` holding
   `--ci`. AC-4's byte identity catches the second.
3. The skip path runs step 3 as `bash "$ROOT/scripts/selftest.sh" <names>`
   from the root; its own lock is the ordinary several-name one. Its stdout
   must reach stdout unmodified (the AC-2 golden is that run's stdout).
4. Where a C-2 line goes relative to a floors-audit fault report is not
   tested: every AC-4 fixture has clean floors, so the audit prints nothing
   and "before the first suite header" is the only order pinned.
5. **Outside this story's Writes:** `.claude/commands/complete-story.md:46`
   also says "CI runs the self-test" about a `skip`. AC-7 names only the
   `selftest-needed.sh` header, `advance-story.md` step 2 and `CLAUDE.md`
   (whose line does not say it). Not tested; flagged for the orchestrator.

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

### R-1 (no test that a full `--ci` run joins the machine queue)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-11-30, diff review round 1, finding 1

Which test: none existed. C-2 says a full `--ci` run takes the machine-wide queue as a no-argument run does; `run_lock_queues` decides from the command string `selftest.sh` hands the lock, and only GREEN's `set --` turns `scripts/selftest.sh --ci` into `scripts/selftest.sh`. No assertion read the command string or the queue, so an edit that dropped `set --` would leave every AC-4 assertion green while the run stopped queuing. The user chose to fix all three round 1 findings (2026-11-30). The test-developer adds one case and earns it below.

What it asserts now (`.claude/tests/run-queue.test.sh`, describe "HARNESS-126 R-1", after AC-4's `ac4_case` lines; 3 assertions, outside any conditional or loop): in fixture tree A with the queue on, `GITHUB_EVENT_NAME=schedule bash scripts/selftest.sh --ci` (full by C-2 rule 1, independent of the fixture's git state) (1) held the queue lock while its suite ran - `work.sh` copies `$HARNESS_RUN_QUEUE_DIR/run-queue.lock` to `m/k/qlock`, as AC-4 reads it; (2) the lock's `command` field is exactly `scripts/selftest.sh` (`assert_eq` on the whole field, so `scripts/selftest.sh --ci` is not a match; `run_lock_queues "scripts/selftest.sh --ci"` answers 1, measured); (3) it exits as the no-argument run `SOLO_SELF` does. Passed on arrival: `run-queue: 904 passed, 0 failed` (local, Windows host, 941 s).

What earns it: one mutation that models the defect the review named - drop `set --` and instead skip `--ci` when suite names are collected, so every suite still runs and every AC-4 assertion holds, but `--ci` reaches `run_lock_acquire`'s command string. Assertions (1) and (2) went red; (3) stayed green, as it should, since the mutant still runs every suite and exits 0. Nothing else in the suite went red.

```
=== mutate: scripts/selftest.sh (2 line(s) changed by s/^  set --$/  :/; s/\[ -n "\$a" \] \&\& WANT/[ -n "$a" ] \&\& [ "$a" != --ci ] \&\& WANT/) ===
  413 -   set --
  413 +   :
  446 -     [ -n "$a" ] && WANT="${WANT:-$NL}$a$NL"
...
=== mutate: running bash .claude/tests/run-queue.test.sh ===
...
    FAIL HARNESS-126 R-1: a full --ci run (GITHUB_EVENT_NAME=schedule) held the queue lock while its work ran
         expected: present
         actual:   absent
    FAIL HARNESS-126 R-1: and the lock records the no-argument run's command, scripts/selftest.sh
         expected: scripts/selftest.sh
         actual:   
...
run-queue: 902 passed, 2 failed

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-126/.claude/state/mutations/scripts_selftest.sh.20261130T222218Z.169658.bak) ===
  413:   set --
  446:     [ -n "$a" ] && WANT="${WANT:-$NL}$a$NL"
```

`bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation; nothing of a previous run is in the tree.` Floor: run-queue 901 -> 904 (`floors.conf` and the mirror in `floors.test.sh`). GREEN for R-1 is a no-op: the source already satisfies it.

### R-2 (doctor's backstop check: the spellings round 1 found it misreads)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-11-30, diff review round 1, finding 2

Which test: AC-6's cases in `doctor.test.sh` cover the three `on:` spellings and their controls, not the five the review found answering `ok` with no backstop (a `schedule` branch name in a flow mapping under `pull_request`; `scripts/selftest.sh` only in a comment of a scheduled file; `bash "scripts/selftest.sh" --ci`; two spaces before `--ci`; an awk failure printing nothing). Finding 2 is routed GATES for the code, and says the comment and substring changes depart from C-4 and need a case in `doctor.test.sh`; the user chose to fix it (2026-11-30), so the cases are written in this same return to RED and the code follows in GREEN. `cd scripts && bash selftest.sh --ci` is left out: no reading of a path-free `selftest.sh` is safe without false positives, and the review's Fix does not ask for it.

What the cases assert (`.claude/tests/doctor.test.sh`, the end of the AC-6 block, 46 assertions, all unconditional). Each MISSING case runs `h126_missing`: the whole `MISSING  ci ...` line exactly once, an indented line after it naming `--ci`, no `ok ci` line, `1 thing(s) missing.`, exit 1 (5 each). Each ok control runs `h126_ok`: the `ok ci` line once, no `MISSING  ci` line, exit 0 (3 each).

| Case | Fixture | Expected |
|---|---|---|
| (a) | `on: {pull_request: {branches: [schedule]}}`, `bash scripts/selftest.sh --ci` | MISSING |
| (a) control | `on: {pull_request: {branches: [main]}, schedule: [{cron: '0 6 * * 1'}]}`, same step | ok |
| (b) | gates.yml `on: [pull_request]` with `--ci`; nightly.yml scheduled, `# - run: bash scripts/selftest.sh` as a comment line, runs only gates.sh | MISSING |
| (b) control | the same nightly.yml with the comment and a real `- run: bash scripts/selftest.sh` step | ok |
| (c) | `bash "scripts/selftest.sh" --ci`, `on: [pull_request]` | MISSING |
| (c) control | the same with `on: [pull_request, schedule]` | ok |
| (c') | `bash 'scripts/selftest.sh' --ci`, `on: [pull_request]` (the Fix's "optional quote" covers both quotes) | MISSING |
| (c') control | the same with `on: [pull_request, schedule]` | ok |
| (d) | `bash scripts/selftest.sh  --ci` (two spaces), `on: [pull_request]` | MISSING |
| (d) control | the same with `on: [pull_request, schedule]` | ok |
| (e) | `on: [pull_request, schedule]` with `--ci` (ok when the reader works), and an `awk` first on PATH that exits 2 printing nothing for any call naming a `.yml` file or whose program uses `FILENAME`, real awk otherwise | MISSING |
| (e) precondition | that wrapper is the `awk` PATH finds, and exits 2 on a `.yml` | passes |

The (c), (c') and (d) controls pass today only because the current reader does not see `--ci` at all; they bite once GREEN's matcher sees it. (e) holds only while doctor's reader is an awk invoked with the workflow files as arguments or with `FILENAME` in its program: a reader restructured some other way leaves (e) red, and the fix for that is the case, in RED, not the reader.

RED, local, Windows host, `bash scripts/attest.sh -- bash .claude/tests/doctor.test.sh` (83 s): `doctor: 143 passed, 30 failed` - exactly the six MISSING cases, 5 each; every control and the precondition pass. First of them, verbatim (the other five read the same with their own labels):

```
    FAIL AC-6 R-2, flow mapping, `schedule` only as a branch name under pull_request: the MISSING ci line for --ci without a schedule, exactly once
         expected: 1
         actual:   0
    FAIL AC-6 R-2, flow mapping, `schedule` only as a branch name under pull_request: the line after it is indented and names --ci
         expected: yes
         actual:   
    FAIL AC-6 R-2, flow mapping, `schedule` only as a branch name under pull_request: the ok ci line is not printed
         expected: 0
         actual:   1
    FAIL AC-6 R-2, flow mapping, `schedule` only as a branch name under pull_request: it is counted: one thing missing
         expected: 1
         actual:   0
    FAIL AC-6 R-2, flow mapping, `schedule` only as a branch name under pull_request: and doctor exits 1
         expected: 1
         actual:   0

doctor: 143 passed, 30 failed
```

Floor: doctor 127 -> 173 (`floors.conf` and the mirror in `floors.test.sh`); doctor sits 30 below it until GREEN lands.

**GREEN handoff (R-2).** In `scripts/doctor.sh`'s HARNESS-126 C-4 awk (`ci_sched`), and nothing else:

1. **Comment lines do not count for `st[FILENAME]`.** Apply the same `$0 !~ /^[[:space:]]*#/` guard the `ci` rule has, so a file naming `scripts/selftest.sh` only on a comment line is not "a workflow that runs the self-test" (case b).
2. **A use of `--ci` is `scripts/selftest.sh`, an optional closing quote (`"` or `'`), one or more spaces or tabs, then `--ci`** - a regex, not `index($0, "scripts/selftest.sh --ci")` (cases c, c', d). Still on non-comment lines only (the existing "--ci only in a comment line" ok case).
3. **In a flow mapping on the `on:` line, only a first-level key counts.** `on: {pull_request: {branches: [schedule]}}` names no schedule trigger; `on: {..., schedule: [...]}` does. The scalar and flow-sequence spellings keep reading as today (`on: schedule`, `on: [pull_request, schedule]` are ok; `on: pull_request # schedule` is MISSING). One way: when `v` starts with `{`, walk it tracking `{`/`[` depth and accept `schedule` only as a key at depth 1.
4. **Any answer other than `ok` is missing.** Change `if [ "$ci_sched" = missing ]` to `if [ "$ci_sched" != ok ]`, so a reader that fails and prints nothing reports the MISSING line and counts it (case e). Note this also reports MISSING on a reader failure in a tree with no `--ci` at all; no case pins that either way.

These depart from C-4 as written (the comment and substring readings), which is what the review said needs a case here; the cases above are that case. No other doctor assertion should move: run the suite and expect `doctor: 173 passed, 0 failed`.

## Diff review

### Round 1 (2026-11-30)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file and ran no suite; scratch fixtures in the session scratchpad (`wf/`, `sched.awk`).

What it checked: the whole diff by reading, with callers and readers. A full `--ci` run equals a no-argument run (`set --` and `ONLY=""` precede the floors audit and `run_lock_acquire`, so the lock's command string is `scripts/selftest.sh`; `SELFTEST_JOBS` validated before either way). The skip path runs all three steps whatever earlier ones returned; `"${CI_PROJECT[@]}"` only behind `k > 0`; the usage loop's `"$@"` behind `$# -gt 1`. A wrong skip through project suites, floors, `paths.conf` or workflows is impossible: all classify `harness`. `selftest-needed.sh` diffs with `--no-renames`. `GITHUB_BASE_REF` is passed quoted behind `origin/`; an unresolved ref answers `run`. Usage: `--ci x`, `x --ci`, `--ci ""`, `--ci --ci` exit 2; `--changed --ci` exits 2 via `selftest-needed.sh`. `pull_request_target` and `merge_group` run in full. `doctor.sh`'s awk over 23 workflow fixtures: CRLF, quoted keys, a column-0 sequence, a job named `schedule`, a branch named `schedule` in block form, a schedule in a second file all right; misses are finding 2. No stale "CI runs the self-test on the PR" wording left.

**Should fix:**

1. **Nothing pins that a full `--ci` run joins the machine queue** (`scripts/selftest.sh:413-414`, `.claude/tests/selftest.test.sh`)
   - **What this is:** C-2 says a full `--ci` run takes the machine-wide queue as a no-argument run does; `run_lock_queues` decides from the command string `selftest.sh` hands the lock.
   - **Problem:** `run_lock_queues "scripts/selftest.sh --ci"` answers 1, not queued (run by the reviewer); only the `set --` makes the string `scripts/selftest.sh`. No added assertion reads the command string or the queue. Replace `set --` by skipping `--ci` when suite names are collected and every AC-4 assertion still passes while the run stops queuing.
   - **Fix:** one case in `.claude/tests/selftest.test.sh` (or `.claude/tests/run-queue.test.sh`, which already observes queue joins): a full `--ci` run in the fixture joins the queue or records `scripts/selftest.sh` as its lock command. Earn it with one mutation; raise the floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.
   - **If we skip it:** a later edit can make `ci-local.sh`'s replay of the `--ci` step run beside another worktree's full run, the collision the queue exists to prevent, with no test red.
   - **Route:** RED

**Nice to have:**

2. **Doctor's backstop check answers `ok` in spellings where there is no backstop** (`scripts/doctor.sh:199-225`)
   - **What this is:** the awk that decides whether a `--ci` workflow has a scheduled full run behind it.
   - **Problem:** five cases answer `ok` with no backstop: `on: {pull_request: {branches: [schedule]}}` read as a schedule trigger; a scheduled file naming `scripts/selftest.sh` only in a comment counts as running it; `bash "scripts/selftest.sh" --ci` and two spaces before `--ci` not seen as a use; `cd scripts && bash selftest.sh --ci` not seen; an awk that fails prints nothing, and empty is not `missing` (by reading). The comment and substring cases follow C-4 as written. A multi-line flow sequence answers `missing`, the safe side.
   - **Fix:** in `scripts/doctor.sh`: skip comment lines for the `st[FILENAME]` rule as for `ci`; match `selftest.sh` followed by optional quote and spaces then `--ci`; treat any answer other than `ok` as missing. Changing the comment or substring behaviour departs from C-4 and would need a case in `.claude/tests/doctor.test.sh`.
   - **If we skip it:** a consumer with one of these spellings is told CI is complete while a wrong skip has nothing to catch it. Doctor is advisory and the spellings are unusual.
   - **Route:** GATES

3. **The header's "upstream suites read only harness paths" has one exception** (`scripts/selftest.sh:105-112`)
   - **What this is:** the stated evidence for why skipping is safe.
   - **Problem:** `.claude/tests/gates.test.sh:1304` runs `gates.sh --audit` on the real tree, and the audit checks each gate's `cwd` directory exists (`scripts/gates.sh:744`). A consumer PR that removes `src-tauri/` without touching `project.conf` changes that suite's answer and takes the skip path. Nothing passes silently: the workflow's own `gates.sh --audit` step fails on the same thing.
   - **Fix:** one sentence in the `scripts/selftest.sh` header naming this read and the CI step that covers it. No behaviour change.
   - **If we skip it:** the header overstates its evidence.
   - **Route:** GATES

Not checked: no suite run (tests read, not executed); bash < 4.4 array behaviour and `origin/<base>` presence after `fetch-depth: 0` on a real Actions PR checkout, by reading only.

Route labels checked by the orchestrator with `classify.sh`: every path the three fixes name (`scripts/selftest.sh`, `scripts/doctor.sh`, `.claude/tests/selftest.test.sh`, `run-queue.test.sh`, `doctor.test.sh`, `floors.conf`, `floors.test.sh`) classifies `harness`, which the lock permits in both phases; the labels can be followed.

Verdict: Ship.

### Round 2 (2026-11-30)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file and ran no suite; fixtures and the extracted reader in the session scratchpad (`r2/`).

What it checked: round 1's three fixes. The reader extracted from `scripts/doctor.sh:205-242` and run over 36 fixtures under `gawk`, `gawk --posix` and `gawk --traditional`, all three agreeing on every fixture. Correct `ok`: `on: {schedule: [{cron: '0 6 * * 1'}]}`, `{workflow_dispatch: {}, schedule: [...]}`, quoted `schedule` keys, a trailing comment, a tab after `on:`, CRLF, `{pull_request,schedule}`, a `'v{1,2}'` tag pattern beside a real schedule. Correct `missing`: `schedule` as a branch name at any depth, `{workflow_dispatch: schedule}`, `{scheduled: 1}`, `{pull_request_schedule: x}`, a quoted `'a,schedule: x'` branch. `--ci` uses seen with both quote kinds, a tab, two spaces, `./scripts/...`, `"$GITHUB_WORKSPACE/scripts/selftest.sh"  --ci`, CRLF; not seen, correctly, `--changed`, `--ci` only in a trailing comment, `selftestXsh`. The new regexes are literals; `\047` and `[[:space:]]` were already used in this block and in `ci-local.sh`. R-1's test (`run-queue.test.sh:597-604`): `GITHUB_EVENT_NAME=schedule` overrides a CI runner's `pull_request`, `new_case` clears the lock copy, the command is compared whole, the probe turned exactly assertions 1 and 2 red. R-2 (e): the wrapper fails only calls naming a `.yml` or using `FILENAME`; doctor's other awk and the helpers do neither. Floors 904 and 173 add up. The three known unpinned behaviours in `## Notes` are not defects: each lands on MISSING, the safe side.

**Nice to have:**

1. **The flow-mapping reader does not understand quotes** (`scripts/doctor.sh:221-236`)
   - **What this is:** the walker that finds first-level keys in a one-line `on: {...}`, and the comment strip before it.
   - **Problem:** `on: {push: {branches: ['#1']}, schedule: [{cron: '0 6 * * 1'}]}` answers `missing` though the schedule is there (the `#` inside quotes is cut as a comment; that strip predates the fix). `on: {pull_request: {branches: ["]}", schedule: x]}}` answers `ok` with no schedule (the quoted `]}` closes two levels).
   - **Fix:** in `scripts/doctor.sh`, skip characters inside quotes in the walker and cut a comment only at a `#` outside quotes; a case each in `.claude/tests/doctor.test.sh`, floor raised in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.
   - **If we skip it:** a consumer with a `#` in a branch pattern on a one-line `on:` gets a false MISSING from an advisory check. The false `ok` needs a branch pattern of `]}`, which nobody writes.
   - **Route:** RED

Seen and not raised: `bash scripts/selftest.sh "--ci"`, `scripts\selftest.sh --ci` and `selftest.sh -j 4 --ci` are not seen as uses; no real workflow writes them, and `selftest.sh` rejects `--ci` with another argument.

Not checked: no real `mawk`, BusyBox or BWK awk (three gawk modes only); no suite run; the intermittent `HARNESS-120 C-1 R-1` precondition failure in `## Notes` not investigated.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-11-30T23:18:43Z
    commit: 5823dee
    tree:   efeaf3ee3dd8894203d9cad4e3cdd1f2a3c5c2f6
    result: pass (0 ran, 7 unconfigured, 0 known)

    UNCONFIGURED format
    UNCONFIGURED lint
    UNCONFIGURED typecheck
    UNCONFIGURED unit
    UNCONFIGURED coverage
    UNCONFIGURED integration
    UNCONFIGURED build
    ON REQUEST   mutation (not run: per-story cost the user declined (HARNESS-015); run it with /audit-mutations; bash scripts/gates.sh --gate mutation)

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


- **RED verified by the orchestrator (2026-11-30).** `attest.sh check` answered ok on tree `2e66c9d6` for every run, none re-run: `selftest` exit 1, 449 passed / 89 failed (88 in the new HARNESS-126 block, every `--ci` run today exiting 1 with `No suites matched '--ci'`, plus the C-6 needle); `selftest-needed` exit 1, 1154 / 17 (12 needle, 5 AC-7 prose); `doctor` exit 1, 92 / 35 (the seven MISSING cases); `run-queue` exit 1, 900 / 1 (the `HDR_Z` needle); `floors` exit 0; `gates.sh --fast` exit 0 (nothing configured). No failure outside the new or re-needled assertions. Source, workflows, commands and `CLAUDE.md` identical to the branch base.
- **For GREEN, from RED's report** (also in the handoff): a `--ci` run that resolves to full must take the machine queue as a plain `scripts/selftest.sh` run would - `run-lock.sh` decides from the command string and is not in Writes, so clear the argument before taking the lock. `.claude/commands/complete-story.md:46` also says CI runs the self-test on the PR on `skip`; AC-7 does not name it. Orchestrator's decision: GREEN corrects that prose too, untested, and adds the file to `touches:` and Writes; it is a sentence, not behaviour.
- **GREEN verified by the orchestrator (2026-11-30).** `attest.sh check` answered ok on tree `f4795b40` for every run, none re-run: `selftest` 538/0, `selftest-needed` 1171/0, `doctor` 127/0, `run-queue` 901/0 (each equal to its floor); `check-sigpipe.sh` and `check-grep-count.sh` 0 findings; `ci-local.sh --dry-run` exit 0, its first line `bash scripts/selftest.sh --ci` (AC-8) and the colour-forced line unchanged; `gates.sh --fast` exit 0. No test file changed. Every negative control in the handoff measured as RED recorded it. The machine queue: a full `--ci` run ends its decision block with `set --` and `ONLY=""`, so the lock sees `scripts/selftest.sh`; `run_lock_queues` answers 0 for that string and 1 for `scripts/selftest.sh --ci` (checked by sourcing `run-lock.sh`), and no suite pins it because `_lib.sh` turns the queue off. `doctor.sh` lines 68 and 140 (pinned by `sigpipe.test.sh`) did not move: no return to RED. `CLAUDE.md` unchanged: its line never said CI runs the self-test. Not run in GREEN, for GATES' `--changed` run: `ci-local.test.sh` (derives from `gates.yml`) and `procedure.test.sh` (reads the two command files). The Contract's "Callers" reference to `selftest.sh:313` is stale again after GREEN; nothing pins it.
- **R-1/R-2 RED verified by the orchestrator (2026-11-30).** `attest.sh check` ok on the RED tree, none re-run: `run-queue` exit 0, 904/0 (R-1 passes, earned by its probe in `## Regressions`); `doctor` exit 1, 143/30 (exactly R-2's six MISSING cases x 5; controls pass); `floors` exit 0. No source changed. **An intermittent failure, cause not known:** one `run-queue` run on the same tree (`.claude/state/attest-logs/20261130T223536Z.212109.log`, 903/1) failed `HARNESS-120 C-1 R-1: precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work` (expected `1 yes`, actual `0 yes`); it passed in the run before, in the probe run and in the run after. R-1's new case precedes that describe and resets its state per case. Not investigated in this story.
- **GREEN re-entry verified by the orchestrator (2026-11-30).** `attest.sh check` ok on tree `8a4bc366` for every run, none re-run: `doctor` 173/0 (R-2's six cases now pass), `run-queue` 904/0, `selftest` 538/0, both tree guards 0 findings, `gates.sh --fast` exit 0. No test changed. `doctor.sh`'s edits are all in the C-4 block below line 191 (lines 68 and 140 unmoved); `doctor.sh` on the real tree prints `ok ci`, also with `awk` mapped to `gawk --posix`. Known and unpinned: the `--ci` match is a prefix (`--ci-foo` counts as a use); a flow mapping spread over several lines is read from its first line only (lands on MISSING, the safe side); a failed reader reports MISSING even where no workflow uses `--ci`.
- **GATES re-run after the round 1 fixes (2026-11-30).** Run by the orchestrator itself rather than a dispatch, because with `BOOTSTRAPPED=no` every gate is unconfigured and the run does no work: `bash scripts/attest.sh -- bash scripts/gates.sh` exit 0, `attest.sh check` ok; it rewrote `## Gate results` against the current tree. DV-1..DV-3 were not re-run: the fixes do not touch the code they mutate (C-2 step 1 and the C-6 ending).
- **Diff review round 2's Nice to have not fixed (2026-11-30).** The user chose to ship as is: doctor's one-line `on: {...}` reader ignores quotes, so a `#` inside a quoted branch pattern gives a false MISSING (the safe side, in an advisory check); the false `ok` needs a branch pattern of `]}`. A candidate follow-up, not started.
- **Self-test before REVIEW (2026-11-30).** `selftest-needed.sh --suites` answered `all` (`scripts/selftest.sh` is read by every suite). A `feature-developer` on the GATES row (planned `opus`, resolved `claude-opus-5-5`, no override) ran `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` through attest on tree `8a4bc366`: exit 0, `37 harness suite(s) passed.`, 3836 s, floors met (8659 executed, 8629 declared); `attest.sh check` answered ok, not re-run. An earlier run started alongside review round 1 was voided by the round 1 fixes and stopped by the user. At REVIEW: the PR's own CI run must print `selftest-needed: run` and every suite's block, since this PR changes harness paths (DV-2's note).
- **Merged 2026-12-01** as PR #221 (merge commit 38c67fa). CI on the PR: boundaries passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46544901821), gates passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46544901713). The PR's own `--ci` self-test step printed `selftest-needed: run — 13 harness path(s) changed against origin/main (merge-base 652abcb)` and `37 harness suite(s) passed.`, so it ran in full, as DV-2's note requires. Still owed by the first docs-only pull request after this merge: its `selftest: --ci` lines, added here, which are what show `fetch-depth: 0` working.
