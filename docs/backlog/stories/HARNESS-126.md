---
id: HARNESS-126
title: The CI self-test skips a pull request that changes no harness path
slug: the-ci-self-test-skips-a-pull-request-th
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-126-the-ci-self-test-skips-a-pull-request-th
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/selftest.sh, scripts/selftest-needed.sh, scripts/doctor.sh, .github/workflows/gates.yml, .claude/commands/advance-story.md, CLAUDE.md, .claude/tests/selftest.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/run-queue.test.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/harness/VERSION]  # files this story expects to write; `plan.sh conflicts` reads it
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

**Writes:** `scripts/selftest.sh`, `scripts/selftest-needed.sh`, `scripts/doctor.sh`, `.github/workflows/gates.yml`, `.claude/commands/advance-story.md`, `CLAUDE.md`, `.claude/tests/selftest.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/harness/VERSION`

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
(`scripts/selftest.sh:307`); the callers that pass arguments are
`.claude/commands/advance-story.md`, `complete-story.md`,
`.claude/agents/feature-developer.md` and `scripts/ci-local.sh` (through
the workflow), and none passes `--ci` today.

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

