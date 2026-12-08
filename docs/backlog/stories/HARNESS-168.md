---
id: HARNESS-168
title: doctor reports a project that declares repeated-by and schedules no separate run
slug: doctor-reports-a-project-that-declares-r
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-168-doctor-reports-a-project-that-declares-r
depends_on: []      # none. It shares doctor.sh and doctor.test.sh with HARNESS-162, 163 and 166, and the floors files and VERSION with the rest: collisions, which touches: declares
touches: [scripts/doctor.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the doctor suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 1
(evidence PG-1, CI2-1, CI2-5, CI2-7): the four consumers declare
`repeated-by | unit | coverage` in their own `project.conf`. Those lines
are planned in those repositories, by another dispatch. This story is the
one thing the harness owes for that to be safe.

**What `repeated-by` gives up, and what was meant to cover it.**
HARNESS-137 lets a green `coverage` gate stand for the `unit` gate when
the one is the other's command plus arguments. What a green run then no
longer sees is a test that passes with instrumentation on and fails with
it off. HARNESS-137's answer was that `bash scripts/gates.sh
--separately` runs every gate's own command, "for a weekly scheduled"
run. The flag exists and is tested. **Nothing checks that a project
which declares the line has such a run.** The audit proposes a weekly
`--separately` for manga-translator, whose workflow has no `schedule:`.
Whether the other three consumers run `--separately` on the schedules
they have was not checked at planning. So a project can take the saving
and never run the check that makes it safe, and nothing says so.

**What the harness already provides, so it is not planned again:** the
`--separately` flag; `gates.sh --audit`'s equivalence check on the line;
`unit` running by itself whenever `coverage` does not pass; and, for the
parallel case of `selftest.sh --ci`, a `doctor.sh` row that reports
`MISSING` when no workflow running the self-test has a `schedule:`
trigger (`scripts/doctor.sh` lines 190 to 246 on `4986995`).

**This story adds the same kind of row for `repeated-by`.** It is in
`doctor.sh`, which runs on request and at environment setup. It adds
nothing to a gate run, a self-test run or a hook.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh doctor`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (declared, and nothing scheduled)** — Given a tree whose
  `.claude/harness/project.conf` has a `repeated-by | S | P` line that is
  not a comment, and no workflow under `.github/workflows/` that both
  has a `schedule` trigger and has a step whose `run:` holds
  `gates.sh --separately`, when `bash scripts/doctor.sh` runs, then it
  prints Contract C-1's `MISSING` row and its hint, and counts it as
  missing. *Control:* the same tree with the line turned into a comment
  prints no such row.
- **AC-2 (declared, and scheduled)** — Given the same `project.conf` and
  a workflow that has a `schedule` trigger, in each of the spellings the
  self-test row already accepts, and a `run:` step holding
  `gates.sh --separately`, then doctor prints C-1's `ok` row and no
  `MISSING` row for it. *Control:* three near misses each print
  `MISSING`: the step in a workflow with no `schedule`; a `schedule` in
  one workflow and the step in another; and `gates.sh --separately`
  appearing only in a YAML comment.
- **AC-3 (this repository, and every project that declares nothing)** —
  Given this repository's own tree, whose `project.conf` names
  `repeated-by` only in its explanatory comment, when
  `bash scripts/doctor.sh` runs, then its output is byte for byte what
  the story's base prints, and its exit status is the same. *Control:*
  DV-2 adds a declaring line to the real `project.conf` and the row
  appears.
- **AC-4 (nothing else runs it)** — Given the story's diff, then it
  changes `scripts/doctor.sh`, its suite, the floors files and `VERSION`,
  and no other file: not `gates.sh`, not `selftest.sh`, not a hook, not a
  workflow. The check costs a gate run, a self-test run and a hook call
  nothing. *Control:* `git diff --name-only <base>` at GATES, pasted in
  `## Notes`.

## Contract

**Writes:** `scripts/doctor.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. The rows,** in doctor's `ci` group, beside the self-test
schedule row:

    ok       ci: repeated-by is declared, and a scheduled workflow runs scripts/gates.sh --separately
    MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
               a green run no longer runs the repeated gate by itself; a weekly run that does is what
               catches a test that passes only with instrumentation on. Add to a workflow with schedule:
                 - if: github.event_name == 'schedule'
                   run: bash scripts/gates.sh --separately

The hint's indentation follows the self-test row's (`%-10s` and three
spaces). Printed only when the tree has a `.github/workflows/` directory
or a declaring line; a project with neither CI nor the line sees
nothing new.

**C-2. "Declares".** A line of `project.conf` whose first field,
trimmed, is `repeated-by`, read with the grammar `gates.sh` uses: `#`
comments and blank lines ignored, fields `|`-separated. One such line is
enough.

**C-3. "A scheduled workflow runs it".** One `*.yml` or `*.yaml` file
under `.github/workflows/` for which both hold: the existing
`schedule`-trigger test of the self-test row answers yes for that file
(reuse that awk; do not write a second reading of `on:`), and some line
that is not a YAML comment holds `gates.sh --separately` after `run:` or
inside a `run: |` block. Whether the step is guarded by `if:` is not
read: a step that also runs on pull requests still runs on the schedule.

**C-4. Oracle partition.** Every criterion is **mechanical**: pin the
rows exactly, as whole lines.

**C-5. Callers.** `doctor.sh`'s output is read by
`.claude/tests/doctor.test.sh` and `.claude/tests/refresh.test.sh`. No
existing row changes; RED says in the handoff that it ran both.

## Deferred verifications

**DV-1. The defect put back.** With the new check removed from
`doctor.sh` (its condition made false), AC-1's assertion **must** fail.
RED cannot run this: in RED there is no check to remove. **Owner:
GATES.**
`bash scripts/mutate.sh scripts/doctor.sh '<expression>' -- bash scripts/selftest.sh doctor`.
Paste the failing assertion and the restore line here.

**DV-2. The rule against the real tree.** The fixtures are written from
this story's own reading of `project.conf` and of a workflow. With one
line, `repeated-by | unit | coverage`, appended to this repository's real
`.claude/harness/project.conf`, `bash scripts/doctor.sh` on the real
tree **must** print C-1's `MISSING` row: this repository's `gates.yml`
has a `schedule:` and no `--separately` step. If it prints nothing, the
rule cannot see the real file. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/project.conf '$a repeated-by | unit | coverage' -- bash scripts/doctor.sh`.
Paste the row and the restore line here.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back"; DV-2 is the probe against a real line that a story adding a
rule over the tree owes.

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

Planned by `bash scripts/plan.sh write HARNESS-168` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-161 to 168 from the runtime audit, round 2 (group A, hook failures; group B, the small-risk items), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.

## Out of scope

- **Declaring `repeated-by` anywhere.** The consumers' own stories.
- **Adding the scheduled step to a consumer's workflow.** Theirs too;
  the row tells them what to add.
- **`gates.sh`.** `--separately`, `--audit` and the run itself are
  unchanged. `--audit` does not learn about workflows: it judges the
  manifest, and CI runs it on every pull request, where a red result
  would block a line the project is entitled to declare.
- **This repository's `gates.yml`.** It declares no `repeated-by`.
- **Checking that the scheduled run passed.** doctor reads files, not
  run history.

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


- Planned 2026-12-08 from the runtime audit, round 2, item 5 of the
  planning brief ("don't run the tests twice"). Per-run cost added:
  none. `doctor.sh` only.
- For the dispatch planning the consumer stories: each consumer story
  that declares the line should add a scheduled `--separately` step in
  the same PR, or this row will read `MISSING` there after the next
  refresh. Which consumers already have one was not checked here.
