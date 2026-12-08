---
id: HARNESS-148
title: A diff-review round takes one RED return, one GREEN dispatch and one re-review
slug: a-diff-review-round-takes-one-red-return
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-148-a-diff-review-round-takes-one-red-return
depends_on: []      # none. It shares procedure.md, the floors files and VERSION with HARNESS-147, 149 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/harness/procedure.md, .claude/skills/diff-review/SKILL.md, .claude/tests/procedure.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 5: "One
RED return and one re-review per diff-review round" (evidence CY2-5). The
decision is settled and this story implements it. The audit's figures are
evidence: the story does not depend on them (Contract C-6).

**Today (main at `4986995`, release 165).** `procedure.md`, GATES → REVIEW
step 1, routes each finding of a diff review by its label: "A `GATES`
finding ... is made in GATES by a feature-developer dispatch; the tree has
changed, so `bash scripts/gates.sh` runs again and these steps start over,
with a review of the fix. A `RED` finding, a test added or changed, is a
return to RED". It says nothing about a report that carries both, so each
goes round on its own: a GATES dispatch, a full gate run and a re-review,
then a return to RED, a GREEN, another full gate run and another re-review.
The audit's case is CAL-125: three review rounds and two returns to RED took
137 of its 301 minutes.

**After.** A report is taken as one round:

- all of its `RED` findings go in one return to RED;
- all of its `GATES` findings go in one feature-developer dispatch;
- when it carries both, the return to RED comes first, and the `GATES`
  findings go into the brief of the GREEN dispatch that follows it. That
  GREEN closes with one full gate run, and the GATES → REVIEW steps start
  over once, with one review of all the fixes.

**What stays exactly as it is.**

- Every finding is routed by its own label. The orchestrator still checks
  each label with `bash scripts/classify.sh` before acting, and still sends
  a label it cannot follow back to be relabelled.
- Every `RED` finding still gets its own `## Regressions` entry, `R-<n>`,
  with its adjudication record and the output that earns its test: a
  mutation, or the red it shows against the unfixed code.
- An `AMEND` finding is still a question for the user.
- The last review still reads the whole diff on the final tree, and the
  story still goes on only on `Verdict: Ship.`.

**Is anything weaker? No.** A `GATES` fix made in GREEN is written under the
same permissions (`rules.md`, the phase table: source, config, manifest,
docs, harness; tests frozen), by the same agent, on a row with the same
model (`models.conf`, GREEN and GATES). The full gate run and the review
that judged the fixes separately now judge them together, on the tree that
ships. And the order is the stronger one for a test: a `RED` finding's test
is written against the code *before* the `GATES` fix, so a test that pins
the same defect is watched to fail instead of passing on arrival.

The audit's own condition (its item 5 under "What would have to be true"):
a `GATES` fix cannot change what a pending `RED` test asserts. Here the
tests are corrected first and frozen, and the fix is then built against
them. If a fix cannot be made without a test being wrong, that is the
ordinary return to RED, as today.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh procedure`, which holds the route guard
(`route_problems`), and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1** — Given `.claude/harness/procedure.md`, when the route guard
  reads GATES → REVIEW step 1, then the step says that a report carrying
  both `GATES` and `RED` findings takes the return to RED first, and that
  its `GATES` findings are not dispatched in GATES but go into the brief of
  the GREEN dispatch that follows the return (Contract C-1), and the guard
  prints nothing. *Control:* step 1 as it is on `4986995` gives exactly one
  line,
  `.claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch`.
- **AC-2** — Given the same step, when the guard reads it, then it says
  that all of a report's `GATES` findings go in one dispatch and all of its
  `RED` findings in one return, and that each `RED` finding keeps its own
  `## Regressions` entry and its own earning output. *Control:* a fixture
  whose step says the combined round but drops the per-finding
  `## Regressions` clause gives exactly one line,
  `.claude/harness/procedure.md: step 1 does not keep one Regressions entry per RED finding`.
- **AC-3** — Given the same step, when the guard reads it, then it says
  that the GREEN which follows such a return is not the no-op GREEN the
  return section allows, because it has `GATES` fixes to make, and that it
  closes with the full gate run. *Control:* a fixture without that sentence
  gives exactly one line,
  `.claude/harness/procedure.md: step 1 does not say the GREEN after a combined round is dispatched`.
- **AC-4** — Given `.claude/skills/diff-review/SKILL.md`, when the guard
  reads the paragraph after the route table, then it says that a report
  with both `GATES` and `RED` findings is one round, the return to RED
  first, each finding still routed by its own label (Contract C-2).
  *Control:* the skill as it is on `4986995` gives exactly one line,
  `.claude/skills/diff-review/SKILL.md: does not say a report with GATES and RED findings is one round`.
- **AC-5** — Given the procedure suite before and after this story, when
  both run over the real tree, then every existing assertion over step 1
  holds with its needle unchanged: each finding carries a `Route`, the
  orchestrator follows and does not choose it, checks it with
  `bash scripts/classify.sh`, a `GATES`-only round is made in GATES and
  starts the steps over with a review of the fix, a `RED` finding is a
  return to RED with a `## Regressions` entry, an `AMEND` finding goes to
  the user, and the story goes on only on `Verdict: Ship.`.

## Contract

**Writes:** `.claude/harness/procedure.md`, `.claude/skills/diff-review/SKILL.md`, `.claude/tests/procedure.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. `procedure.md`, GATES → REVIEW step 1.** Two sentences are replaced
and the rest of the step is untouched. Today:

    A `GATES` finding (a Must fix in the code) is made in GATES by a
    feature-developer dispatch; the tree has changed, so
    `bash scripts/gates.sh` runs again and these steps start over, with a
    review of the fix. A `RED` finding, a test added or changed, is a return
    to RED, with a `## Regressions` entry.

After (wording is RED's to sharpen; the clauses are not):

    Take a report as one round: all of its `GATES` findings go in one
    feature-developer dispatch, and all of its `RED` findings in one return
    to RED, each `RED` finding with its own `## Regressions` entry and the
    output that earns its test. With no `RED` finding, the `GATES` findings
    (each a Must fix in the code) are made in GATES by that dispatch; the
    tree has changed, so `bash scripts/gates.sh` runs again and these steps
    start over, with a review of the fix. A `RED` finding, a test added or
    changed, is a return to RED, with a `## Regressions` entry. With both,
    the return to RED comes first and the `GATES` findings are not
    dispatched in GATES: paste them whole into the brief of the GREEN
    dispatch that follows the return. That GREEN is never the no-op the
    return section allows, since it has fixes to make; it closes with the
    full gate run, and these steps then start over once, with one review of
    every fix.

Both of today's sentences survive word for word inside the new text, so the
needles other suites hold on them (`dispatch.test.sh` lines 684 to 687 and
2212 on `4986995`, in fixtures written to be compliant) do not move.
`procedure.sh`'s nine marker lines are untouched. The paragraph about a fix
routed while the self-test runs (step 2) is untouched: a combined round's
RED return is the "two dispatches" case that paragraph already describes.

**C-2. `diff-review/SKILL.md`.** The route table is unchanged. One sentence
is added directly after it, before "A Missing-test finding is `RED` by
definition.":

    A report that carries both `GATES` and `RED` findings is one round: the
    orchestrator takes the return to RED first and gives the `GATES`
    findings to the GREEN dispatch that follows it. Each finding is still
    routed by its own label.

The reviewer's own work does not change: it labels each finding exactly as
today and does not group them.

**C-3. PR feedback at REVIEW inherits this by reference.** The REVIEW → DONE
block already says "You follow and check each label as GATES → REVIEW step 1
says". It is not edited.

**C-4. The guard.** It extends `route_problems` in
`.claude/tests/procedure.test.sh` (HARNESS-068 AC-2, HARNESS-101 AC-5), in its shape: one line
`<path>: <reason>` per defect, silent on a compliant tree, a
compliant-by-construction fixture and one regression per reason. The four
reasons are those quoted in AC-1 to AC-4, byte for byte. It reads the
procedure through `procedure_view` (HARNESS-136 C-6), as the suite's other
guards do.

**C-5. Oracle partition.** Every criterion is **mechanical**: pin the
clauses and the reasons exactly.

**C-6. Baselines the story may read out, not re-derive** (audit CY2-5): 12
of 38 A-window stories (32%) had a return to RED or a second review round;
CAL-125's three rounds and two returns took 137 of its 301 minutes; the
audit's estimate is 10 to 15 minutes per story on average. No criterion
depends on these numbers. Whether rounds then merge is read from the story
files and transcripts in the next audit round (`## Notes`).

## Deferred verifications

**DV-1. The defect put back, against the real file.** With the combined-round
clause of step 1 replaced, in `.claude/harness/procedure.md`, by words that
send each finding round on its own, AC-1's assertion over the real tree
**must** fail with the line
`.claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch`.
RED cannot run this: in RED the clause does not exist yet, so the real-tree
assertion is already red and the mutation would change nothing. It is also
this story's probe against a real line of the tree, since the guard is a
rule over the tree. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/harness/procedure.md 's/the return to RED comes first and the `GATES` findings are not/each finding goes round on its own and the `GATES` findings are/' -- bash scripts/selftest.sh procedure ``

Adjust the expression to the sentence as GREEN wrote it. Paste the failing
assertion and `mutate.sh`'s restore line here.

Budget (`rules.md`, "Mutation work per story"): this one entry. No test in
this story is written against text that already satisfies it.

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

Planned by `bash scripts/plan.sh write HARNESS-148` from `.claude/harness/models.conf`.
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

- **How the reviewer labels findings.** The `diff-review` skill's method,
  severity groups and route values are unchanged.
- **`AMEND` findings.** Still a question for the user, exactly as today;
  this story does not say where one falls in a combined round.
- **Should-fix and Nice-to-have findings** the orchestrator is not acting
  on. Nothing changes about which findings are acted on.
- **The self-test paragraph of step 2**, and `scripts/*`. No script changes.
- **`complete-story.md`.** Its GATES → REVIEW bullet points at step 1 and
  needs no edit.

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
  check; no test, gate, check or phase-lock verdict gets weaker. Context
  says how this story was read against that rule.
- Follow-up for the next audit round, not a criterion: for stories whose
  first diff review carried both routes, count full gate runs and review
  dispatches after it. Baseline in Contract C-6.
- Order: this story edits GATES → REVIEW step 1 of `procedure.md`;
  HARNESS-147 edits the RED → GREEN block and HARNESS-149 edits step 2. The
  three run one after another, in id order.
