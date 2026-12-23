---
id: HARNESS-158
title: The run-queue suite is two suites, so neither is the floor of the four-way schedule
slug: the-run-queue-suite-is-two-suites-so-nei
epic: 
type: chore
status: todo
phase: PLANNED
branch: story/HARNESS-158-the-run-queue-suite-is-two-suites-so-nei
depends_on: [HARNESS-172]      # true ordering: the split's time bound is measured against the suite as HARNESS-172 leaves it (its DV-3), and both rewrite the same cases. Was HARNESS-157, stopped 2026-12-22 and superseded by 172. It shares selftest-needed.test.sh, the floors files and VERSION with HARNESS-149 and the rest: collisions, which touches: declares
touches: [.claude/tests/run-queue.test.sh, .claude/tests/run-status.test.sh, .claude/tests/_run-queue.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the run-queue, run-status, floors and selftest-needed suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 9, second
half (evidence ST2-2). The decision is settled: split the run-queue suite so
its halves can sit in different slots of the four-at-a-time CI schedule.

**Today.** `.claude/tests/run-queue.test.sh` is one file of 2,794 lines and
1,027 executed assertions (at `6128275`; HARNESS-172 changes its holds
first). CI runs four suites at a time, longest first. The schedule cannot
finish sooner than its longest suite, and this one, at 94 s, equals the
simulated four-slot optimum of 98-102 s. The measured step is 117-194 s.

**After.** Two suites and one shared fixture file:

- `run-queue`: the queue itself (the HARNESS-108, 111, 112, 126, 132, 138
  and 140 blocks);
- `run-status`: asking about it (the HARNESS-120, 121 and 141 blocks, which
  test `scripts/run-status.sh`);
- `.claude/tests/_run-queue.sh`: the fixture and helpers both source, named
  like `_lib.sh` so `selftest.sh` does not take it for a suite.

**The risk.** A split is where assertions go missing: a block that lands in
neither file, a case that passes in the new file because a helper it needs
is defined as empty, a floor set to whatever the new file happens to count.

**So the safety checks are these.** Every assertion title of the single
suite is in exactly one of the two, and the two floors sum to the single
suite's count, recorded in `floors.test.sh` as a sum (AC-2). Each suite
passes alone and both pass at once (AC-1, AC-3). One defect is put back in
each half's subject and watched to fail in that half (DV-1, DV-2).

**Per-run cost added.** The second suite calibrates `WAIT_STRETCH` and
builds the fixture trees again, about 2 s of work that used to happen once.
AC-5 bounds it: the two together may take at most 8 s more than the one.

**Is anything weaker? It must not be.** No production file changes and no
assertion changes.

**Shape of the cycle.** As HARNESS-132 and HARNESS-172: the change is to a
suite, so RED makes it and GREEN is a verified no-op.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh run-queue run-status floors selftest-needed`, and
CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (two suites, each whole by itself)** — Given the tree after the
  split, when `bash scripts/selftest.sh run-queue` and `bash
  scripts/selftest.sh run-status` are run separately, then each passes at
  its floor, and `.claude/tests/_run-queue.sh` is run as a suite by
  neither `selftest.sh` nor `selftest.sh --changed`. *Control:* a fixture
  tests directory holding `_run-queue.sh` and no floor for it passes the
  floors audit; the same file named `run-queue-lib.test.sh` fails it, as any suite
  with no floor does.
- **AC-2 (the same assertions, each exactly once)** — Given the single
  suite as HARNESS-172 left it, with N executed assertions, when the two
  suites run, then `floors.conf` holds a floor for each, the two sum to N,
  and `floors.test.sh` asserts that sum as well as each value. Every
  assertion title of the single suite appears in exactly one of the two
  suites' `VERBOSE=1` output, byte for byte (DV-3). *Control:* with one
  floor lowered by one, the sum assertion fails.
- **AC-3 (they do not share anything)** — Given both suites started at the
  same moment (`SELFTEST_JOBS=2 bash scripts/selftest.sh run-queue
  run-status`), when they finish, then both pass at their floors, five
  times in five (DV-4). Each works in a `mktemp` directory of its own and
  gives its fixture runs a queue directory inside it; a static assertion in
  each suite checks that its queue directory is under its own work
  directory. *Control:* a fixture copy of one suite with its queue
  directory set to a fixed path fails that static assertion.
- **AC-4 (selection sees the split)** — Given `selftest-needed.sh
  --suites`, when the changed path is `.claude/tests/_run-queue.sh`, then
  the answer is exactly `run-queue` and `run-status`, not `all`; when it is
  `scripts/run-status.sh`, the answer contains `run-status`; when it is
  `scripts/run-queue.sh`, it contains both. Every list of suites
  `selftest-needed.test.sh` pins over the real tree is updated to name
  `run-status` wherever the new suite's source names the changed path, and
  no pinned list loses a suite. *Control:* the pinned list for a
  `CLAUDE.md` change, unedited, fails once `run-status` exists and names
  `CLAUDE.md`.
- **AC-5 (the floor of the schedule drops, and the split is cheap)** —
  Given one serial CI run of the branch (DV-5), when the two suites' times
  are read, then the longer is at most 65% of the single suite's time from
  HARNESS-172's DV-3, and the two together are at most that time plus 8 s.
  *Control:* the unsplit suite is 100% of itself and fails the first half.

## Contract

**Writes:** `.claude/tests/run-queue.test.sh`, `.claude/tests/run-status.test.sh`, `.claude/tests/_run-queue.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The boundary.** Whole `# ====` blocks move; no block is cut. Planned:
lines 1553-2521 (HARNESS-120 and 121) and 2745 to the end (HARNESS-141) go
to `run-status.test.sh`; the rest stays. Lines are `6128275`'s. All ten
fixed waits are in the half that stays, so the planned boundary may not
balance. RED times each block first (`SECONDS` around each, one local run)
and, if the longer half would exceed 65%, moves one more whole block:
HARNESS-111's (`--changed` queues, 1134-1356) is the candidate. RED writes
the measured shares and the final boundary here.

**C-2. The shared file.** `_run-queue.sh` holds lines 84-512 of today's
file: the work directory, the fixture, the instruments, `WAIT_STRETCH`,
`wait_until`, `wait_bounded`, `rq_run`, `hold_run`, `new_case` and the
expected-line helpers, plus HARNESS-172's hold helpers. It asserts nothing:
every `assert_` stays in a suite. The HARNESS-132 block, which tests those
helpers, stays in `run-queue`. The `lock_to_dir` shims (1438-1552) go with
whichever suite uses them; if both do, into the shared file.

**C-3. Names in the tree.** By grep at `6128275`, files that name the
suite: `floors.conf` (line 68 and its history comments, which stay as
history), `floors.test.sh` (line 170), `selftest-needed.test.sh` (the
pinned lists at 1252, 1272, 1398, 1744-1784, 1900-1912), `_lib.sh` (a
comment). `dispatch.test.sh` names `run-status.sh` the script, not the
suite. Each suite's header keeps the `# fixture-only:` lines that apply to
it. `CLAUDE.md` pins (`cm120`, `cm121`, through `left_pin`) go with the
HARNESS-120 and 121 blocks.

**C-4. Floors.** The two values are read off `bash scripts/selftest.sh
<suite>`, not counted from the source. `floors.test.sh` gains one
assertion: `run-queue + run-status` equals N, where N is the single suite's
count when RED starts (1,027 plus what HARNESS-172 added).

**C-5. The 65% and the 8 s (settled).** The audit estimates the floor
falls from 94 s to 45-50 s with both halves of item 9, which is 48-53%; 65%
leaves room for a boundary that cannot balance better without cutting a
block. 8 s is four times the second calibration and fixture build as
estimated. Both are read from one serial CI run; if either misses, that is
an `## Amendments` question for the user, not a reason to cut a block in
two.

**C-6. Oracle partition.** AC-1 to AC-4 are **mechanical**. AC-5 is a
measurement with **settled** bounds.

## Deferred verifications

**DV-1. A queue defect, caught in `run-queue`.** With
`run_queue_alive` in `scripts/run-queue.sh` made to return 1 (the expression
is in `## Notes`), `bash scripts/selftest.sh run-queue` **must** fail on the
"has not started" and "a live pid is never reclaimed" assertions. RED
cannot run this to its end: it is owed on the tree the PR will carry.
**Owner: GATES.** Paste the failing lines and the restore line.

**DV-2. A status defect, caught in `run-status`.** With the `running:`
line of `scripts/run-status.sh` changed (one word of its text; GATES writes
the expression against the file as it is then), `bash scripts/selftest.sh
run-status` **must** fail on the HARNESS-120 assertions that pin that line.
**Owner: GATES.** Paste the failing lines and the restore line.

**DV-3. Every title, exactly once.** `VERBOSE=1` output of the single
suite on the commit RED started from, and of the two suites on the story's
tree: the sorted titles **must** be identical as multisets. **Owner:
GATES.** Paste the three counts and the result of the comparison. Not a
mutation.

**DV-4. Five runs together.** `SELFTEST_JOBS=2 bash scripts/selftest.sh
run-queue run-status`, five times in a row: both **must** pass at their
floors each time. **Owner: GATES.** Paste the ten summary lines.

**DV-5. The measured floor.** One `workflow_dispatch` run of `gates.yml`
on the story's branch: the serial step's time for each of the two suites.
The longer **must** be at most 65% of HARNESS-172 DV-3's figure and the sum
at most that figure plus 8 s. **Owner: GATES**, once the branch is pushed and before the PR opens (`gh workflow run gates.yml --ref <branch>`). Paste the run id and the
two durations. Also record in `## Notes`, without a bound, the four-way step's duration
on the PR run: the audit expects it to fall from a median of 140 s.

Budget (`rules.md`, "Mutation work per story"): two mutations, one per
suite, because the story's claim is about two files and a defect caught in
one says nothing about the other. No assertion is rewritten, so none is
owed for a corrected test.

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

Planned by `bash scripts/plan.sh write HARNESS-158` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-153 to 160 from the runtime audit, round 2 ("careful" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
## Out of scope

- **`SELFTEST_JOBS=5` on CI** (the audit's step (c)). It wants two trial
  runs of its own after this lands.
- **Changing any assertion, wait or bound.** The split moves text.
- **Splitting any other suite.** `selftest` (55 s) and `boundaries` (47 s)
  are next longest; nothing here touches them.
- **`scripts/` files.**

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

- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- The repository is public, so this saves wall time on the harness's own
  PRs and no money. The audit's 18-25% of harness PR CI wall counts its
  step (c), five jobs, as well; the two halves of item 9 alone are less.
- A local `--changed` run that selects both suites runs them in whatever
  slots `SELFTEST_JOBS` gives it; nothing else changes locally.
- 2026-12-22: `depends_on` moved from HARNESS-157 to HARNESS-172. The user
  stopped HARNESS-157 that day, and HARNESS-172 replaces it. The reason for
  the ordering is the same: both stories rewrite the same queue cases, and
  AC-5 needs the single suite's CI time, which is now HARNESS-172's DV-3.
  Each `HARNESS-157` in this file now reads `HARNESS-172`; nothing else in
  a criterion changed.
- **To re-check before RED, not yet decided.** HARNESS-172 makes the nine
  "has not started" holds wait for an event and does not halve the poll.
  The audit's 45-50 s floor, which C-5's 65% was set against, assumed both
  halves of item 9. The single suite this story will split is expected to
  take about 85 s on CI, not the 73-76 s HARNESS-157's branch measured.
  65% is a share of whatever HARNESS-172's DV-3 measures, so AC-5 is still
  well formed; whether C-1's boundary can reach it is for RED's block
  timings to say, as C-1 already provides.
- DV-1's expression, HARNESS-157's probe P-1, which is on no merged
  branch: `s/^run_queue_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_queue_alive() { return 1; }/`
  on `scripts/run-queue.sh`. GATES checks it changes exactly one line.
