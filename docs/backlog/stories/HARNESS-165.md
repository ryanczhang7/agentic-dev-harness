---
id: HARNESS-165
title: plan.sh recommends complete-story for a story in flight and for one with deferred verifications
slug: plan-sh-recommends-complete-story-for-a
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-165-plan-sh-recommends-complete-story-for-a
depends_on: [HARNESS-164]      # true ordering: the command has to say how it continues a story before plan.sh recommends it for one. It shares plan.sh and plan.test.sh with HARNESS-152: a collision, which touches: declares
touches: [scripts/plan.sh, .claude/tests/plan.test.sh, .claude/tests/phase.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the plan and phase suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 12
(evidence CY2-1), approved for planning on 2026-12-08. `scripts/plan.sh`
decides which command drives a story, and `phase.sh board`, `plan.sh
after` and every end-of-story report relay its answer. Today it answers
`advance-story` for every story past PLANNED and for every story with a
deferred verification, which is nearly every story: 120 `/advance-story`
invocations against 5 `/complete-story` since 12-04.

**Today (main at `4986995`), `cmd_next` in `scripts/plan.sh`:**

- line 279 to 284: any phase other than PLANNED answers
  `advance-story` with "`<id>` is already in `<PHASE>`; advance it to
  `<NEXT>`. complete-story drives a cycle from the start.";
- line 289 to 292: a `bootstrap` story answers `advance-story`;
- line 293 to 296: a story with a non-empty `## Deferred verifications`
  answers `advance-story`, "Something has to stop in that phase and
  look.";
- line 297 to 303: a story with `AC_MANY` (6) or more criteria answers
  `advance-story`;
- otherwise `complete-story`.

`cmd_after` (line 858) prints `/advance-story <id>` for every story in
flight, without asking `cmd_next`.

**After.** A story in RED, GREEN or GATES is recommended
`/complete-story`, which HARNESS-164 teaches to continue from the current
phase. A deferred verification is no longer a reason to stop. Bootstrap
stories and stories with six or more criteria stay on `/advance-story`,
in flight as well as at PLANNED. A story at REVIEW stays on
`/advance-story`, which closes it after the merge.

**Why dropping the deferred-verification reason is safe.** The reason
given today is that "something has to stop in that phase and look". Two
things already do, without a pause: the procedure has the owning phase
run each entry, and `check-boundaries.sh` refuses a PR whose `## Deferred
verifications` has neither a pasted result nor an explicit `WAIVED`
(`.claude/tests/boundaries.test.sh`, the block "a deferred verification
is discharged or waived, never just filed"). AC-4 does not take that on
trust: DV-2 removes the refusal from the real `check-boundaries.sh` and
watches that suite fail.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh plan phase`, and CI runs every suite on the
PR.

## Acceptance criteria

- **AC-1 (a story in flight is recommended the whole run)** — Given a
  story of type `feature`, `fix` or `chore` with fewer than 6 criteria,
  no unmet dependency, and `phase:` RED, GREEN or GATES, when
  `bash scripts/plan.sh next <id>` runs, then it prints Contract C-1's
  in-flight line: the command `complete-story` and the reason naming the
  phase. *Control:* the same call on `4986995` prints `advance-story`,
  and DV-1 puts that answer back.
- **AC-2 (the exceptions are kept, in flight too)** — Given a
  `bootstrap` story at PLANNED, then the answer is today's bootstrap
  line, byte for byte; given one at SCAFFOLD or GATES, then
  `advance-story` with C-2's line. Given a story with 6 or more criteria
  at PLANNED, then today's many-criteria line, byte for byte; given one
  at RED, GREEN or GATES, then `advance-story` with C-2's line. Given any
  story at REVIEW, then `advance-story` with C-3's line. Given a DONE
  story, or one with an unmet dependency, then today's `none` and
  `blocked` lines, byte for byte. *Control:* a story with 5 criteria and
  one with 6, otherwise identical and both at GREEN, get different
  commands.
- **AC-3 (a deferred verification is not a reason to stop)** — Given a
  story at PLANNED with a non-empty `## Deferred verifications`, fewer
  than 6 criteria and type not `bootstrap`, when `plan.sh next <id>`
  runs, then it prints `complete-story` with C-4's line, which counts the
  entries and says who runs and who checks them. Given the same story
  with the section empty or holding only its template comment, then it
  prints today's ordinary-cycle line, byte for byte. *Control:* on
  `4986995` the first prints `advance-story`.
- **AC-4 (the check this leans on exists)** — Given the `boundaries`
  suite, when it runs, then the assertions C-5 names pass: a story at
  REVIEW whose deferred verification has no result and no waiver is
  refused. This story changes neither `check-boundaries.sh` nor that
  suite. *Control:* DV-2.
- **AC-5 (the reports relay it)** — Given a backlog with one story in
  flight at GREEN and one at REVIEW, when `bash scripts/plan.sh after
  <id>` runs, then the `In flight:` block gives each story the command
  `cmd_next` gives it, `/complete-story` for the first and
  `/advance-story` for the second. Given `bash scripts/phase.sh board`,
  then each row carries the same command. Given `plan.sh models`,
  `write`, `conflicts`, `waves` and `plan.sh <id>`'s model plan, then
  their output for the suite's fixtures is byte for byte what `4986995`
  prints. *Control:* on `4986995` the `In flight:` block prints
  `/advance-story` for both.

## Contract

**Writes:** `scripts/plan.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. In flight.** `cmd_next` prints `<command><TAB><reason>`; that
shape does not change.

    complete-story	<id> is in <PHASE>; run it on to REVIEW from there. /advance-story <id> moves it one phase and stops.

**C-2. In flight, kept a phase at a time.**

    advance-story	<id> is a bootstrap story in <PHASE>; advance it to <NEXT>. SCAFFOLD has no failing test in front of it, so it is driven a phase at a time.
    advance-story	<id> is in <PHASE> and has <n> acceptance criteria (6 or more); advance it to <NEXT>. A cycle this wide is worth seeing between phases.

The order of the tests in flight is the order at PLANNED: bootstrap,
then the count.

**C-3. At REVIEW.**

    advance-story	<id> is at REVIEW: its PR is open. Once it is merged, advance it to DONE.

**C-4. At PLANNED, with deferred verifications.** `<k>` is the number of
lines in the section that begin `**DV-`.

    complete-story	<id> is an ordinary cycle: a contract to work from, <n> criteria, <k> deferred verifications that the owning phase runs and check-boundaries.sh requires pasted, no dependency waiting. Run it end to end.

When `<k>` is 0 because the section has content but no `**DV-` line,
the phrase reads `deferred verifications that the owning phase runs ...`
without a number. The ordinary-cycle line for a story with none is
unchanged.

**C-5. The assertions AC-4 names** (`.claude/tests/boundaries.test.sh`
on `4986995`, the `describe` at line 898): the case whose expected line
is `WANT_3H`, "`## Deferred verifications` has no result and no waiver",
and the case "an explicit Owner: satisfies it". RED quotes both
assertion names in the handoff and confirms they pass untouched.

**C-6. `cmd_after` and the board.** The `In flight:` block calls
`cmd_next` for each story and prints `/<command> <id>`. `phase.sh board`
already takes its command from `plan.sh`; RED confirms that by reading
`cmd_board` and says so in the handoff, or adds `scripts/phase.sh` to
this block with a reason.

**C-7. Existing assertions that hold these outputs.**
`.claude/tests/plan.test.sh` has about fifty lines naming one command or
the other, several inside whole `after` reports; `.claude/tests/phase.test.sh`
reads the board and the report `phase.sh set <id> DONE` prints. RED lists
each assertion it changes and the criterion that changes it. An
assertion that pinned `advance-story` for a story in flight or with a
deferred verification is rewritten to the new answer; none is deleted.
HARNESS-152 also writes `cmd_after` (one line in the `Next:` block): a
collision, not a dependency.

**C-8. Oracle partition.** Every criterion is **mechanical**: pin each
line exactly. The number 6 is **settled**: it is `AC_MANY` and does not
change.

## Deferred verifications

**DV-1. The defect put back.** With `cmd_next`'s in-flight branch
answering `advance-story` again, AC-1's assertion **must** fail. RED
cannot run this: in RED that is what the code does. **Owner: GATES.**
`bash scripts/mutate.sh scripts/plan.sh '<expression>' -- bash scripts/selftest.sh plan`.
Paste the failing assertion and the restore line here.

**DV-2. The refusal this story leans on, probed on the real script.**
With the "no result and no waiver" refusal removed from
`scripts/check-boundaries.sh` (the real line, not a fixture), the
assertion C-5 names **must** fail. If it passes, nothing stops a story
from reaching REVIEW with a deferred verification nobody ran, and AC-3's
change is not safe: stop, and return it to the user. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh '<expression>' -- bash scripts/selftest.sh boundaries`.
Paste the failing assertion and the restore line here.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is one more than the default, and the reason is that this
story removes a pause on the strength of a check in another script; the
probe is what shows that check fires.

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

Planned by `bash scripts/plan.sh write HARNESS-165` from `.claude/harness/models.conf`.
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

- **`.claude/commands/complete-story.md`.** HARNESS-164, which this story
  depends on.
- **`check-boundaries.sh` and its suite.** Read and probed, not changed.
- **`AC_MANY`.** Stays 6.
- **Asking the user which command to use.** `plan.sh` answers; that is
  its job.
- **Whether a story in flight may be driven by `/complete-story` at
  all.** Nothing refuses it today or after; this is a recommendation.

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


- Planned 2026-12-08 from the runtime audit, round 2, group B (CY2-1,
  decided item 12). Per-run cost added: none. `cmd_after` calls
  `cmd_next` once per story in flight, which is one or two.
- The saving is the audit's estimate, 20 to 30 minutes a story, and no
  criterion depends on it. It is measured the way the audit measured it,
  from transcripts, after a few stories have run this way.
- It shares `scripts/plan.sh` and its suite with HARNESS-152: a
  collision, which `touches:` declares.
