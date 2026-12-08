---
id: HARNESS-152
title: plan.sh after recommends a new session for the next story
slug: plan-sh-after-recommends-a-new-session-f
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-152-plan-sh-after-recommends-a-new-session-f
depends_on: []      # none. It shares the floors files and VERSION with HARNESS-147 to 151: collisions, which touches: declares. Run them one after another, in id order
touches: [scripts/plan.sh, .claude/tests/plan.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the plan suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, item 15: "A fresh
session per story" (evidence CY2-8). The audit lists it under "Needs the
user's decision", and the user decided: the harness suggests it and never
enforces it. This story is that suggestion, one line in the report
`bash scripts/plan.sh after <id>` prints when a story closes.

**Why.** An orchestrating session re-sends everything it has read on every
turn. A session that goes straight on to the next story carries the closed
story's procedure, reports and logs into every call of the new one. The
audit found one clean_calendar session that carried 60 stories, and
estimates 10 to 12% of tokens for the habit. That estimate is evidence, not
a measurement, and no criterion depends on it.

**Today (main at `4986995`, release 165).** `cmd_after` in `scripts/plan.sh`
prints `After <id>:`, then a `Next:` block (the command and the reason
`cmd_next` gives), then `Alongside:`, `In flight:`, `Blocked:` and `Epic:`
when they have something to say. `phase.sh set <id> DONE` prints it, and the
orchestrator relays it to the user as printed (`procedure.md`, REVIEW →
DONE). Nothing in it mentions the session.

**After.** When the report is for a story that has just closed and names a
next story to start, the `Next:` block ends with one more line recommending
a new session for it. It is a recommendation: the report still exits 0,
nothing reads the line, and nothing refuses a story started in the same
session.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh plan`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1** — Given a backlog in which story `A` is DONE and story `C` is
  startable, when `bash scripts/plan.sh after A` runs, then the `Next:`
  block is three lines: `Next:      /<command> C`, the reason line as
  today, and Contract C-1's line with `A` in it, byte for byte, as a whole
  line. The line occurs exactly once in the output, directly after the
  reason line and before the blank line that ends the block. *Control:* the
  same call on `4986995` prints a two-line block and no line containing
  `new session`.
- **AC-2** — Given the same backlog, when `bash scripts/plan.sh after` runs
  with no id, or with an id that names no story file, then the output holds
  no line containing `new session`: with no story just closed there is no
  session to leave. Given a backlog with nothing startable, when
  `bash scripts/plan.sh after A` runs, then the `Next:` block is
  `Next:      no new story is startable.` as today and holds no such line.
- **AC-3** — Given any of those calls, when it runs, then it exits 0, prints
  nothing on stderr, and every other line of its output is byte for byte
  what `4986995` prints: the header, the command and reason, `Alongside:`,
  `In flight:`, `Blocked:` and `Epic:`. Given `bash scripts/phase.sh set A DONE`
  in a fixture, then it still succeeds and still prints the report, the new
  line included. The line is never a refusal: no script reads it.

## Contract

**Writes:** `scripts/plan.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The line.** Eleven spaces of indent (`cmd_after`'s `IND`, the column
the reason line starts in), then:

    Start it in a new session: this one re-sends what it read for <closed> on every turn. A recommendation; nothing checks it.

`<closed>` is the id given to `after`. One line, no wrapping, ASCII only.

**C-2. When it prints.** Both must hold: the id given names a story file
(`cfile` is set, the condition that already prints the `After <id>:`
header), and at least one story is startable (`start_ids` is not empty, the
condition that already prints `Next:      /<command> <id>`). It is appended
to that block, so it sits between the reason line and the block's end.
It does not depend on the closed story's phase: `after` already prints its
header for any id that names a story, and `/complete-story` relays it with
the story at REVIEW.

**C-3. What does not change.** `cmd_next`, `story_walk`, the `Alongside:`
judgement, the exit status (always 0) and stdout-only output (`cmd_after`'s
header comment). `procedure.md`'s REVIEW → DONE block already says the
report is relayed "as printed", so the line reaches the user with no edit
there.

**C-4. Existing assertions that hold whole outputs.**
`.claude/tests/plan.test.sh` compares several whole `after` reports
(`AFTER_A_BODY` at line 2522 on `4986995`, and the bodies at 2618, 2636,
2701, 2746 and 2755). Those for a closed story with a startable next story
gain the line; those with nothing startable, or no id, do not. Their
whole-line needles (`grep -cxF`) are unchanged. `.claude/tests/phase.test.sh`
lines 171 to 205 read the report `phase.sh set <id> DONE` prints, by whole
line and by order; they are expected to hold unedited, and RED's handoff
says it ran that suite.

**C-5. Oracle partition.** Every criterion is **mechanical**: pin the line
and its position exactly.

**C-6. Baseline the story may read out, not re-derive** (audit CY2-8): one
clean_calendar session carried 60 stories; the estimate is 10 to 12% of
tokens. No criterion depends on it.

## Deferred verifications

**DV-1. The defect put back.** With the recommendation removed from
`cmd_after` in `scripts/plan.sh` (its text emptied, or the condition made
false), AC-1's assertion **must** fail: the `Next:` block is two lines
again. RED cannot run this: in RED there is no line to remove. **Owner:
GATES.** Run it with
`bash scripts/mutate.sh scripts/plan.sh '<expression>' -- bash scripts/selftest.sh plan`,
the expression chosen against the code GREEN wrote. Paste the failing
assertion and the restore line here.

Budget (`rules.md`, "Mutation work per story"): this one entry. `plan.sh
after` is a report, not a rule over the tree, so no real-tree probe is
owed; the whole-output assertions of C-4 that gain the line are red in RED
for want of it.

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

Planned by `bash scripts/plan.sh write HARNESS-152` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-147 to 152 from the runtime audit, round 2 ("no-risk" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
## Out of scope

- **Enforcing it.** No hook, lock or script reads the session, and none may
  refuse a story because of it. The user asked for a suggestion.
- **Detecting whether the session is long.** The line prints whenever a
  story has closed and another can start. `plan.sh` cannot see a session.
- **`plan.sh <id>`, `plan.sh next` and `phase.sh board`.** Only `after`
  changes.
- **The audit's item 12** (`plan.sh` recommending `/complete-story` for
  stories in flight). That needs the user's decision and is not in this
  group.
- **`CLAUDE.md`, `rules.md` and the commands.** None describes the report
  line by line.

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

- Planned 2026-12-08 from the runtime audit, round 2, "no-risk" group. The
  group's rule: remove only work whose result is already known, or add a
  check; no test, gate, check or phase-lock verdict gets weaker. This story
  adds one line to a report.
- The wording in Contract C-1 is the PO's. If the user wants other words,
  that is a change to C-1 before RED and to nothing else.
