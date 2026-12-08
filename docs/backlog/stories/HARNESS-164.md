---
id: HARNESS-164
title: complete-story starts from the story's current phase and reports what a pause would have shown
slug: complete-story-starts-from-the-story-s-c
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-164-complete-story-starts-from-the-story-s-c
depends_on: []      # none. HARNESS-165 depends on this one. It shares complete-story.md with HARNESS-147, 150 and 167, and procedure.test.sh, reporting.test.sh, the floors files and VERSION with others: collisions, which touches: declares
touches: [.claude/commands/complete-story.md, .claude/tests/procedure.test.sh, .claude/tests/reporting.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure and reporting suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 12
(evidence CY2-1), which the user approved for planning on 2026-12-08:
whole stories by default. Since 12-04 there were 120 `/advance-story`
invocations against 5 `/complete-story`. Stories in the A window had 3.3
go-aheads each at a median wait of 8.5 minutes, and the audit estimates 20
to 30 minutes a story for the pauses. This story is the command's half.
HARNESS-165 is `plan.sh`'s half and depends on this one: the command has
to say how it continues a story before anything recommends it for one.

**The risk the user accepted:** losing their own look between phases, for
example at the tests before GREEN.

**How this story makes that safe.**

1. **Every stop condition is pinned by a test.** The command's "Stop and
   ask the user only when:" list is compared whole, so a condition cannot
   be dropped or softened without a suite failing (AC-2).
2. **What the user would have looked at is put in front of them at the
   end.** The final report names the tests RED wrote, each deferred
   verification's result, and every change of course (AC-3).
3. **No new pause is added, and the old one stays.** Chosen at planning:
   `/advance-story <id>` still moves one phase and stops, and the command
   says so (AC-4). A pause inside `/complete-story` was considered and not
   planned, for three reasons. HARNESS-142 to 146 ran without per-phase
   go-aheads, took 45 to 142 minutes with 0 to 15 minutes of waits, and
   none needed a look it did not get. The tests are frozen once RED ends,
   so a look before GREEN and a look at the PR read the same files. And a
   pause that is on by default is the cost this story exists to remove,
   while one that is off by default is `/advance-story`.

**What the command says today (main at `4986995`, release 165).** Its
description already reads "Drive one story from its current phase", and
its body already says the block for the current phase is printed above.
What it does not say is what to do with a phase that is partly done, or
with a story at REVIEW or DONE, and `plan.sh` tells the user that
"complete-story drives a cycle from the start". Its stop list has six
items. Its end report asks for the PR link, each criterion with its test,
the gate summary, what was left out and the next action.

**The audit's four stops, against the list.** The audit names a red gate,
a RED or AMEND route, an adjudication and a BLOCKED gate. Read against
`4986995`: a required gate that fails "in a way that needs a product
decision" or reports `BLOCKED` is on the list; a return to RED is on the
list; an `AMEND` route and an upheld claim against a criterion are stops
in `procedure.md` (an `## Amendments` question for the user) and are not
on the command's list by name. A red gate that a `feature-developer` on
the GATES row can fix is not a stop today and is not made one here: the
audit's decision is that the stop conditions stay as they are. This story
keeps all six, byte for byte, and adds the two that were only in the
procedure.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh procedure reporting`, and CI runs every
suite on the PR.

## Acceptance criteria

- **AC-1 (it continues from where the story is)** — Given
  `.claude/commands/complete-story.md`, when the `procedure` suite reads
  it, then it holds Contract C-1's paragraph as whole lines: a story at
  RED, GREEN or GATES is continued from that phase, starting with what
  the story's record already shows for it and never by repeating a
  dispatch whose result is recorded and fresh; a story at REVIEW or DONE
  is not driven, and the command reports that and stops. *Control:* with
  any one line of the paragraph removed, the assertion for that line
  fails; the needles are whole lines.
- **AC-2 (every stop condition, pinned whole)** — Given the same file,
  when the suite extracts the lines from `Stop and ask the user only
  when:` to `Never resolve one of those by guessing in order to keep the
  loop running.`, then the result equals C-2's text exactly: the six
  items of `4986995` byte for byte and in order, then C-2's two added
  items, and nothing else. The comparison is of the whole extract, so a
  removed item, an added "unless", a reordering or a ninth item fails it.
  *Control:* DV-1 removes one item and the assertion fails; and the six
  original items are also asserted, each as a whole line, against
  `git show 4986995:.claude/commands/complete-story.md`.
- **AC-3 (the end report shows what a pause would have shown)** — Given
  the same file, when the `reporting` suite reads the paragraph that
  begins `At the end, report:`, then it holds C-3's five report lines as
  whole lines, in order, and still ends with the output of
  `bash scripts/plan.sh after $1` relayed as printed. The five lines
  cover: the tests RED wrote, by file and count; each deferred
  verification with its result or waiver; every return to RED,
  adjudication, amendment and contract block RED amended, or `none`; the
  diff review's verdict and each finding's route; and the gate summary.
  *Control:* the visible list stays at five items, as `rules.md`,
  "Reporting to the user" requires; a sixth fails the count.
- **AC-4 (the one-phase command is untouched, and named)** — Given
  `.claude/commands/advance-story.md`, then it is byte for byte the file
  on the story's base. Given `complete-story.md`, then it holds C-4's
  line naming `/advance-story <id>` as the way to move one phase and
  stop, and its frontmatter and its two `!` lines are byte for byte the
  base's. *Control:* `git diff --exit-code <base> -- .claude/commands/advance-story.md`
  exits 0.
- **AC-5 (nothing it relied on moved)** — Given the suites that read
  `complete-story.md` (`attest`, `dispatch`, `phase`, `plan`, `policy`,
  `procedure`, `reporting`, `run-queue`, `story`), when each runs, then
  each passes at or above its floor with no floor lowered and no existing
  assertion edited except those C-5 lists. *Control:* the floors in
  `.claude/tests/floors.conf`.

## Contract

**Writes:** `.claude/commands/complete-story.md`, `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. Continuing a story.** A new paragraph after the one that begins
`Act as the **lead-po** orchestrator`:

    **Start where the story is.** A story at PLANNED starts with the
    PLANNED → RED dispatch below. A story at RED, GREEN or GATES is
    continued from that phase: read that phase's block, then read what
    the story already records for it, and do only what is missing.
    A dispatch whose result is in the story and whose runs
    `bash scripts/attest.sh check` calls `fresh` is not made again.
    A phase whose closing run is `stale`, `void` or `none` has not
    closed, whatever the story says.
    A story at REVIEW or DONE is not driven: report its phase and its
    PR, relay `bash scripts/plan.sh $1`, and stop.

**C-2. The stop list.** The six items of `4986995`, unchanged, then:

    - a diff-review finding or a PR-feedback item is routed `AMEND`: the
      criterion is the user's to change, under `## Amendments`;
    - an ADJUDICATE dispatch upholds a claim against an acceptance
      criterion: the amendment is the user's to approve.

The item that today ends the list ends with a full stop; it takes a
semicolon so the list still reads as one sentence. That one character is
the only change to an existing item, and AC-2's control compares the six
with that character normalised. The line `Never resolve one of those by
guessing in order to keep the loop running.` follows, unchanged.

The audit's four stops map as follows, and RED asserts each mapped line:

| Audit | Line of the list |
|---|---|
| a red gate | `a required gate fails in a way that needs a product decision, or reports` ... (item 2) |
| a BLOCKED gate | the same item: `BLOCKED` for anything other than a tool you can install |
| a RED route | `the tests turn out to be wrong, so the story must return to RED;` (item 4) |
| an AMEND route | the first added item |
| an adjudication | the second added item; a rejected claim is a line in `## Notes` and the run goes on, as today |

**C-3. The end report.** The paragraph `At the end, report:` becomes:

    At the end, report the PR link, then these five lines, then what to
    run next:

    - **Tests:** the test files RED wrote or changed, the number of tests
      in each, and for every acceptance criterion the test that covers it.
    - **Deferred verifications:** each entry's id, its owner phase and
      `passed` or `WAIVED` with the reason, as the story records it.
    - **Changes of course:** every return to RED, adjudication, amendment
      and contract block RED amended, each in half a line, or `none`.
    - **Review:** the diff review's verdict, and each finding with its
      route and what was done.
    - **Gates:** the full gate summary, and anything deliberately left out.

The rest of that paragraph (`bash scripts/plan.sh after $1`, relayed as
printed; `In flight:`; `rules.md`, "Reporting to the user") is unchanged.
Each line is read from the story file, which already holds all of it:
`## Test plan`, `## Deferred verifications`, `## Regressions`,
`## Amendments`, `## Contract`, the diff-review report and
`## Gate results`.

**C-4. The other command, named.** One line, after C-1's paragraph:

    To move one phase and stop, the user runs `/advance-story $1` instead.

**C-5. Existing assertions that hold this file's text.** RED greps the
nine suites of AC-5 for needles into the stop list and the end-report
paragraph, lists each in the handoff, and edits only those whose needle
is a line C-2 or C-3 rewrote. `reporting.test.sh` reads the end-report
paragraph of both commands. HARNESS-147 and HARNESS-150 also write this
file (GREEN's closing run; the `$1` placeholder): collisions, not
dependencies. Whichever runs later rebases its needles.

**C-6. Oracle partition.** Every criterion is **mechanical**: this is
prompt text, pinned as whole lines. Nothing here can test that a model
obeys it; DV-2 is the one observation of that.

## Deferred verifications

**DV-1. The defect put back.** With the `BLOCKED` item deleted from the
stop list, AC-2's whole-extract assertion **must** fail. RED can run the
suite but not this mutation to its end: in RED the two added items are
not there, so the extract already differs. **Owner: GATES.**
`bash scripts/mutate.sh .claude/commands/complete-story.md '<expression>' -- bash scripts/selftest.sh procedure`.
Paste the failing assertion and the restore line here.

**DV-2. One run from the middle, observed.** No suite can show that an
orchestrator follows C-1 and C-3. This story is itself moved to RED with
`/advance-story HARNESS-164` and then driven with
`/complete-story HARNESS-164`, which starts mid-cycle. Its end report
**must** carry C-3's five lines, and it **must not** have repeated the
RED dispatch. One run is one observation, not a proof. **Owner: REVIEW.**
Paste the five lines of the report as sent, and the story's `Resolved:`
lines showing one RED dispatch.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 costs nothing the story would not run anyway.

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

Planned by `bash scripts/plan.sh write HARNESS-164` from `.claude/harness/models.conf`.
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

- **`scripts/plan.sh`.** What it recommends is HARNESS-165.
- **A pause inside `/complete-story`**, by flag or by default. Context
  says why. If the user wants one, it is a new story and a new decision.
- **Making every red gate a stop.** Not what the command does today and
  not what the audit decided.
- **`procedure.md` and `advance-story.md`.** The per-phase procedure is
  the same for both commands and does not change.
- **Bootstrap and many-criteria stories.** `plan.sh` keeps them on
  `/advance-story` (HARNESS-165, AC-2).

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
  decided item 12). Per-run cost added: none; a few static assertions in
  two suites that already run.
- The two added stop items are stops already, in `procedure.md` (GATES →
  REVIEW step 1, and the adjudication rules). They are added to the list
  so that the list is complete, not to add a stop.
- A question for the user, recorded so it is not decided silently: the
  audit's words are "a red gate". This story keeps today's rule, where
  only a gate failure that needs a product decision stops the run. If the
  user wants every red gate to stop it, C-2 changes before RED.
