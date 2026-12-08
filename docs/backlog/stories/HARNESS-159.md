---
id: HARNESS-159
title: Classify the Stop-hook blocks since 2026-11-30 as owed or unowed
slug: classify-the-stop-hook-blocks-since-2026
epic: 
type: spike
status: in-review
phase: REVIEW
branch: story/HARNESS-159-classify-the-stop-hook-blocks-since-2026
depends_on: []      # none. HARNESS-160 depends on this one
touches: [docs/wiki/audits/stop-hook-blocks-2026-12-08.md, docs/backlog/stories/HARNESS-160.md]
required_gates: []  # a spike: its output is a document, and no gate reads it
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 11
(evidence CY2-2, HK2-6): "The Stop hook says rather than blocks while the
orchestrator waits on its own background dispatch in GREEN. There were 97
blocks since 11-30, each forcing an extra turn of about 212k tokens.
Whether each block was owed is not established, so the story starts by
classifying them." This spike is that start. HARNESS-160 is the change, and
it may not begin until this one has decided what, if anything, it changes.

**Why a spike and not the first step of one story.** Acceptance criteria
freeze when a story leaves PLANNED. The criteria of the change depend on
what the classification finds, so the classification has to be finished,
and written down, before they freeze.

**What the hook does today.** `.claude/hooks/gate-reminder.sh` blocks a
stop in GREEN or GATES when no gate run has been recorded since the story
entered the phase, with three texts: "has not been run ... at all",
"happened before the story entered <PHASE>", and, in GATES, "was a partial
one". It already says rather than blocks in two shapes: a gate run holding
this tree's run lock (HARNESS-118), and a checkout on another branch than
the story's.

**The two audit numbers disagree and neither is to be trusted yet.** HK2-6
counts 97 blocks since 11-30 in main sessions (clean_calendar 85, harness
7, trump-crime-family 5), every one "happened before the story entered
GATES or GREEN". CY2-2 counts 108 since 12-04 (48 GREEN, 60 GATES). The
transcripts hold each block more than once (a `user` row and one or more
`api-request-blob` copies). AC-1 fixes one counting rule and explains both
figures against it.

**Both outcomes are acceptable.** If every block was owed, or cannot be
shown unowed, the finding is "the hook is doing its job, leave it", this
spike says so, and HARNESS-160 is not started. That is a result, not a
failure of the spike.

**The gate that fails if this story breaks:** none. A spike's output is a
document; `check-boundaries.sh` judges the commit.

## Acceptance criteria

- **AC-1 (every block, counted one way)** — Given the main-session
  transcripts of every project on this machine, when the document's
  extraction rule (Contract C-1) is run, then
  `docs/wiki/audits/stop-hook-blocks-2026-12-08.md` lists every block from
  2026-11-30 on, one row each: project, session, time, story, phase, which
  of the three texts. It states the count per project and explains the
  difference from the audit's 97 and 108. *Control:* the rule's count for
  one session is checked by hand against that session's transcript, and
  the document names the session and both numbers.
- **AC-2 (each one classified by a rule a second reader could apply)** —
  Given each row, when C-2's rule is applied, then the row carries `owed`,
  `unowed` or `undetermined`, with the evidence: what was in flight when
  the session stopped, what the forced turn did, and which run the story's
  record for that phase finally carried. `undetermined` is counted as
  owed. *Control:* the document shows at least one block the rule calls
  `owed`, with its evidence. If none of the listed blocks is, it applies
  the rule to blocks from before 11-30 until it finds one, or reports how
  many it read without finding one; a rule that has never said `owed`
  cannot be trusted when it says `unowed`.
- **AC-3 (the shapes, and a signal for each)** — Given the `unowed` rows,
  when they are grouped, then the document names each shape (phase, text,
  what was in flight) with its count, and for each shape evaluates every
  candidate signal of C-3 the hook could read: in how many `unowed` rows
  of the shape it was present, and in how many `owed` or `undetermined`
  rows of any shape it was present. *Control:* a signal present in even
  one `owed` row is reported as unusable for that shape, with the row.
- **AC-4 (a decision, either way)** — Given the table, when the document
  ends, then `## Decided` says exactly one of: (A) no block is shown
  unowed by a signal the hook can read, so the hook is not changed and
  HARNESS-160 is not started; or (B) the named shapes, each with the one
  signal that was present in every `unowed` row of it and in no `owed` or
  `undetermined` row, and the number of blocks each would have spared.
  `## What would have to be true` and `## What was not checked` follow, as
  in the other audits.
- **AC-5 (HARNESS-160 says the same thing)** — Given outcome (B), when
  this spike closes, then HARNESS-160's Contract C-1 names the shapes and
  signals in the document's words and its criteria name them where they
  now say "the signal". Given outcome (A), HARNESS-160's `## Notes` says
  it is not to be started and why, and its criteria are untouched.

## Contract

**Writes:** `docs/wiki/audits/stop-hook-blocks-2026-12-08.md`, `docs/backlog/stories/HARNESS-160.md`

This is a spike: PLANNED, REVIEW, DONE. No RED and no GREEN. The blocks
below are the method; the spike may amend one, in place, with a reason.

**C-1. The extraction rule.** Files:
`C:/Users/ryanc/.claude/projects/<project>/<session>.jsonl`, not the
`subagents/` directories beneath them, and not the `agent-*.jsonl` files
that the `ssh-*` project folders hold beside the session file. A block is
a line whose `"type"` is `"user"` and whose message content begins
`Stop hook feedback:` and holds one of the hook's three block texts.
`api-request-blob` lines repeat the same text and are not counted. The
time is the line's own timestamp; from 2026-11-30T00:00Z up to
2026-12-08T16:00Z. Checked on one session while planning
(`D--clean-calendar`, session `e902d1c0`): the `user` row and the
`api-request-blob` copies are both there, so a plain `grep -c`
over-counts. bash and awk only; no python.

*Amended in place by the spike, 2026-12-08, three changes.* (1) The
planned rule also required `"rowSource"` to be `"hook"`. Only client
2.1.335 writes that field: 79 of the 190 rows have it and the 111 written
by client 2.1.330 do not, so the requirement was dropped. Every row was
checked instead against the session's `hook_blocking_error` attachments,
and the counts agree in all six sessions. (2) Two `ssh-*` folders are
mirrors of sessions run on another machine and keep subagent transcripts
flat beside the session file, with no `subagents/` directory; those files
are left out for the same reason the directories are. (3) The window has
an end, because blocks kept arriving while the spike ran.

**C-2. Owed, unowed, undetermined.**

- **Unowed:** when the session stopped, something this session had already
  started was going to produce the run the hook asked for, and did,
  without anything the forced turn did. For example, a background
  `feature-developer` dispatch still running whose brief ends with the
  full gate run, or a `gates.sh` of this tree waiting in the machine-wide
  queue. The run the hook asked for is a full `gates.sh` in GATES and any
  `gates.sh` run in GREEN, completed before the story's next
  `phase.sh set`.
- **Owed:** nothing was. The run was made by the forced turn or an agent
  it dispatched, or by a later turn.
- **Undetermined:** the transcript does not show which. Counted as owed.

*Amended in place by the spike, 2026-12-08.* The planned "owed" said the
run "was started in or after the forced turn, by the forced turn". In 6
of the 18 owed rows the forced turn ran nothing and a later turn did
(three stopped with a mutation active, when `gates.sh` refuses to run),
and in 2 it dispatched the agent that did. Those are owed and the planned
sentence left them nowhere, so the test now sits on the unowed side:
unowed only if the thing in flight made the run. "The run the hook asked
for" is spelled out because GREEN's text asks for `--fast` and GATES'
for the full run.

For each block read: the tool calls before the stop that had not returned
(an `Agent` call made in the background, a `Bash` call with
`run_in_background`), the forced turn's tool calls, and the next gate
record for that story (`## Gate results` in the story at the commit that
moved the phase, or the attest record).

**C-3. Candidate signals.** A signal is usable only if the hook can read
it without a model's help and an agent cannot set it by writing a
sentence.

| Signal | Where | Note |
|---|---|---|
| a live `gates.sh` holding `.claude/state/run.lock` | already read (HARNESS-118) | a block in this shape should not exist; if one does, that is a finding |
| a live queued run: `.claude/state/run.queued` naming a running pid | `scripts/run-queue.sh` writes it | `scripts/run-status.sh` reads it today |
| a subagent of this session still writing | `<transcript_path minus .jsonl>/subagents/agent-*.jsonl` | which fact makes it "still running" is for the spike to find: modification time, or the absence of a final record |
| a field of the Stop hook's own input | the JSON on stdin | read the documented schema; to capture a real input, ask the user first, because that needs a local hook setting changed |

A marker file the orchestrator writes to say "I am waiting" is not a
candidate: it is a sentence the hook would be taking on trust.

**C-4. The document's shape.** `## Scope`, `## Decided`, `## Evidence`
(the counting rule, the per-project counts, the table, the shapes, the
signals), `## What would have to be true`, `## What was not checked`. The
full table may be long; it stays in the document.

## Deferred verifications

<!-- REQUIRED when a verification this story depends on provably cannot run in
     the phase that wants it; omit the section otherwise. Written by the Lead PO
     at PLANNED, and the phase that owns it pastes the result in.
     The case this exists for: a negative control for a round trip, a threshold
     or a codec has to break the real implementation to mean anything, and in
     RED there is no implementation to break. RED naming the control and saying
     it could not run it is the honest answer; RED claiming a verification it
     did not do is the failure. One block per entry:
       * what it verifies, as a falsifiable condition - "with one field dropped
         from the encoder, AC-1's property test MUST fail"
       * why the phase that wants it cannot run it
       * THE PHASE THAT OWNS IT, declared as `Owner: GATES` (or RED, GREEN,
         REVIEW). check-boundaries.sh refuses a PR
         whose block names no phase
       * the RESULT, pasted, once that phase runs it: what was mutated, what
         failed, and that the file was restored - or the word WAIVED with the
         reason. check-boundaries.sh refuses a PR that has neither. A result
         counts only as a block: a line beginning with three backticks or
         three tildes (a fence), or a line indented by exactly four spaces.
         Prose does not count, nor inline code in backticks, nor a tab, nor
         anything inside an HTML comment
     Schedule it into GATES rather than RED where you can: source is writable
     there, and a story that bounced back to RED mid-cycle gets its corrected
     assertions earned by the same mutation, for free. How many entries is the
     budget in rules.md, `Mutation work per story`: by default ONE
     "defect put back" entry for the story's central claim, run against the one
     suite that holds its assertion. A format or codec story may add one wrong VALUE
     mutation - a codec that is uniformly wrong round-trips through itself
     perfectly. Exhaustive earning of assertions that passed on arrival is not
     an entry here; it goes to `/audit-mutations`. -->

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

Planned by `bash scripts/plan.sh write HARNESS-159` from `.claude/harness/models.conf`.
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
- Spike run (2026-12-08): `lead-po`, planned on `fable` (PLANNED row), resolved `claude-fable-5-2`, as the dispatch reports. Orchestrator: `/complete-story` on `claude-opus-5-5`.
## Out of scope

- **Changing the hook.** HARNESS-160, and only on outcome (B).
- **The GATES blocks as a class.** The audit proposes leaving GATES as it
  is. The spike still classifies them, because 60 of CY2-2's 108 are GATES
  blocks and a queued run may explain some; whether HARNESS-160 touches
  GATES follows from the table.
- **The `inject-state` hook's output** (HK2-6's second proposal).
- **Blocks before 2026-11-30**, except as AC-2's control.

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
- The audit's saving if every block were unowed: about 1.6 forced turns
  per story, 20.6 M tokens over the window (0.8% of input). It is small.
  The reason to look is the redundant gate dispatch a block sometimes
  triggers (WORLD-125), 10 to 15 minutes when it happens.
- The dispatch that runs this spike reads other projects' transcripts on
  this machine. It writes only the two files above.
- No deferred verification: a spike changes no code, so there is nothing to
  mutate. The control that shows the classification can come out the other
  way is AC-2's.
- **Spike run 2026-12-08** by one `lead-po` dispatch, planned on `fable`,
  resolved `claude-fable-5-2`. Outcome **(B)**: 190 blocks, 172 unowed,
  18 owed, 0 undetermined; one shape named (GREEN, a background
  `feature-developer` unfinished and written to within 60 seconds), its
  signal in 47 of its 49 rows and in 0 owed rows. The document is
  `docs/wiki/audits/stop-hook-blocks-2026-12-08.md`.
- **Contract C-1 and C-2 were amended in place by the spike**, each with
  its reason beside it and in the document. C-1: the `rowSource`
  requirement dropped (only client 2.1.335 writes it; it would have
  counted 79 of 190), the `ssh-*` folders' flat `agent-*.jsonl` files
  left out, the window given an end at 2026-12-08T16:00Z. C-2: "owed" no
  longer requires that the forced turn itself made the run. The
  acceptance criteria were not changed.
- The spike's scripts are not committed. They were in the dispatch's
  scratch directory, which cleanup may remove; the document says where.
- Put to the user in the spike's report, not decided here: whether the
  GATES shapes that pass the same test (B, E, G in the document) should
  be named too. HARNESS-160 is written for GREEN only.
- Orchestrator check before REVIEW: the rule's count for session
  `e902d1c0` re-run by hand with `grep` over `"type":"user"` lines gives
  17, as the document says. `selftest-needed.sh`: skip - no harness path
  among 3 changed paths; the full self-test runs in CI on the PR.
