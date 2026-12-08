---
id: HARNESS-160
title: The Stop hook says rather than blocks in the shape HARNESS-159 found was never owed
slug: the-stop-hook-says-rather-than-blocks-in
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-160-the-stop-hook-says-rather-than-blocks-in
depends_on: [HARNESS-159]      # true ordering: HARNESS-159 decides whether this story exists and which shape it relaxes. It shares the floors files and VERSION with the rest of the group: collisions, which touches: declares
touches: [.claude/hooks/gate-reminder.sh, .claude/tests/gate-reminder.test.sh, .claude/tests/gate-reminder-blocks.tsv, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gate-reminder suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 11
(evidence CY2-2, HK2-6): the Stop hook says rather than blocks while the
orchestrator waits on its own background dispatch in GREEN.

**This story was conditional; HARNESS-159 came out (B).** The spike
(`docs/wiki/audits/stop-hook-blocks-2026-12-08.md`, `## Decided`) read
190 blocks from 2026-11-30 to 2026-12-08T16:00Z: 172 unowed, 18 owed, 0
undetermined. It named one shape and one signal, and the criteria below
now carry both:

- **The shape (the document's shapes A and C):** the story is in GREEN,
  the hook's text is "The last gate run for story <ID> happened before
  the story entered GREEN", and a `feature-developer` subagent this
  session launched in the background after the story entered GREEN has
  not finished and is still writing.
- **The signal ("a fresh unfinished developer"):** in
  `<transcript_path minus .jsonl>/subagents/` there is an
  `agent-<id>.meta.json` that says `"agentType":"feature-developer"` and
  does not hold `"finished":true`, whose `agent-<id>.jsonl` was last
  modified no more than 60 seconds ago and whose first record is
  timestamped after the story entered GREEN.

It was present in 47 of shape A's 49 blocks and in 0 of the 18 owed ones.
GATES is not relaxed: the spike found GATES rows that pass the same test
and did not name them, and put that to the user. If the user names them,
that is a change to these criteria made while the story is still PLANNED.

**What the hook does today.** `.claude/hooks/gate-reminder.sh` blocks a
stop in GREEN or GATES when no gate run has been recorded since the story
entered the phase. A block forces one more main-session turn. Since
HARNESS-135 the orchestrator starts GREEN's developer in the background and
ends its turn to wait; the hook then blocks, although the dispatch it is
waiting for closes with the full gate run.

**What must not change.** The hook is a reminder; `check-boundaries.sh` and
GATES' own `attest.sh check` are the enforcement, and neither is touched.
But the reminder has caught real omissions, so "it is only a reminder" is
not the safety argument here. The argument is the criteria: every case
HARNESS-159 found owed still blocks, each pinned by a test (AC-1), and any
doubt about the signal blocks (AC-3).

**Per-call cost.** The Stop hook runs at the end of every turn. Outside
GREEN and GATES it must start exactly the processes it starts today, and
in the relaxed phase at most three more (AC-5).

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh gate-reminder`, and CI runs every suite on the
PR.

## Acceptance criteria

- **AC-1 (every owed case still blocks)** — Given each owed case of
  Contract C-2, one test per case, when the hook runs, then it prints
  `{"decision":"block",...}` with the reason text it prints today, byte for
  byte. The cases are at least: GREEN with no gate stamp and no
  `subagents/` directory; GREEN with a stamp older than the phase and no
  unfinished developer; GREEN with a stamp older than the phase where the
  only unfinished subagent stopped writing long ago; GATES with a stamp
  older than the phase and a tree that moved; GATES with a partial run.
  Every assertion the `gate-reminder` suite has today (floor 79) still
  runs and passes unchanged. *Control:* DV-1.
- **AC-2 (a fresh unfinished developer in GREEN is said, not blocked)** —
  Given a story in GREEN whose stamp is older than the phase, and the
  signal of Contract C-1 present (a `feature-developer` meta file without
  `"finished":true`, its transcript modified within 60 seconds and begun
  after the story entered GREEN), when the hook runs, then it prints
  `{"continue":true,"systemMessage":...}` and no `decision`, and the
  message is the block's own text followed by one sentence naming the
  developer still running (its agent id and description) and that its
  gate run's record lands in the story when it ends. *Control:* the same
  state with the meta file's `"finished":true` put back prints the block.
- **AC-3 (any doubt blocks)** — Given the state of AC-2 with one fact in
  doubt, when the hook runs, then it blocks exactly as today. One test
  per doubt: the meta file holds `"finished":true`; the transcript was
  last modified more than 60 seconds ago; the transcript's first record
  is older than the story's entry into GREEN; the meta file's `agentType`
  is not `feature-developer`, or is absent; the meta file is unreadable
  or is not JSON; the transcript file is missing; the hook's input
  carries no `transcript_path`, or one whose `subagents/` directory does
  not exist; the unfinished developer is in another session's
  `subagents/` directory. *Control:* each of those fixtures, with the one
  doubt repaired, prints the message of AC-2.
- **AC-4 (GREEN's "before the phase" text and nothing else)** — Given the
  signal present in GATES with either GATES text, or in GREEN with the
  "has not been run ... at all" text, when the hook runs, then it blocks
  as today. *Control:* the same subagent fixture in GREEN with a stamp
  older than the phase prints the message.
- **AC-5 (replay)** — Given `.claude/tests/gate-reminder-blocks.tsv`, one
  row per block HARNESS-159 classified (phase, text, stamp state, signal
  state, class), when the suite builds each row's state as a fixture with
  no `run.lock` and runs the hook, then every `owed` row blocks, every
  GREEN row whose signal state is present is said, and every other row
  blocks. The row count is 190: 18 `owed`, 172 `unowed`, no
  `undetermined`. No `owed` row has the signal present. *Control:* a row
  whose class is flipped from `owed` to `unowed` fails.
- **AC-6 (what it costs per stop)** — Given the hook traced with `set -x`,
  when no story is active, or the story is in PLANNED, RED, REVIEW or
  DONE, then it starts exactly the processes it starts on the baseline
  commit; in a relaxed phase it starts at most three more. *Control:* a
  variant that reads the signal before the phase test starts more
  processes with no story active, and the assertion fails.

## Contract

**Writes:** `.claude/hooks/gate-reminder.sh`, `.claude/tests/gate-reminder.test.sh`, `.claude/tests/gate-reminder-blocks.tsv`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen once the story
leaves PLANNED; this section is not.

**C-1. The shape and the signal.** From HARNESS-159's `## Decided`, in
its words. *Shape:* GREEN; the text "The last gate run for story <ID>
happened before the story entered GREEN"; a background
`feature-developer` of this session, launched after the story entered
GREEN, not finished and still writing. *Signal:* in
`<transcript_path minus .jsonl>/subagents/`, a pair
`agent-<id>.meta.json` / `agent-<id>.jsonl` where (1) the meta says
`"agentType":"feature-developer"`, (2) the meta does not hold
`"finished":true`, (3) the `.jsonl` was last modified no more than 60
seconds ago, (4) the `.jsonl`'s first record is timestamped after the
story entered GREEN. One such pair is enough.

What the spike found about those files, which RED builds fixtures from:
`"finished":true` is written into the meta when the agent ends (681 of
684 local meta files have it; the 3 without were one running agent and
two that never ended); the `.jsonl`'s modification time is the time of
its last record; a real meta file is one line of JSON, for example
`{"agentType":"feature-developer","isBuiltIn":false,"description":"CAL-121 GREEN: make tests pass","toolUseId":"toolu_...","spawnDepth":1,"requestShape":"background","requestNonInteractive":true,"model":"opus","pickedEffortModel":"claude-opus-5-5","finished":true}`;
each transcript record carries `"timestamp":"<ISO UTC>"`. `transcript_path`
comes from the hook's JSON input, beside the `stop_hook_active` the hook
already reads. 60 seconds is a margin: the largest gap measured in a
shape-A row was 9 seconds. Which time the hook takes as "the story
entered GREEN" is the one it already compares the gate stamp against. No
real Stop input was captured by the spike; RED says what it relied on.

Not acceptable, as before: a marker the orchestrator writes to say it is
waiting. The hook's header already records why a hook "cleared by prose
it cannot read" was removed, and a hook cleared by a file an agent writes
at will is the same thing. `run.queued` is not a signal either: a queued
run already holds `run.lock`, which the hook reads today.

**C-2. The owed cases.** From HARNESS-159's table (row numbers are that
table's); each line is one test of AC-1.

- GREEN, no gate stamp, no `subagents/` directory. No row in the window
  (the "not run at all" text never fired); kept because it is the hook's
  first block.
- GREEN, stamp older than the phase, no unfinished developer: rows 8, 29,
  77, 91, 145, 158, 185.
- GREEN, stamp older than the phase, the only unfinished subagent silent
  for days (`a9b887cc`, never finished): rows 15, 43.
- GATES, stamp older than the phase, tree moved, nothing in flight: rows
  14, 32, 116, 127, 134, 135, 149. Rows 116, 134 and 149 stopped with a
  mutation active; the hook's state is the same.
- GATES, stamp older than the phase, only a partial run called: row 19.
  With that run's `run.lock` present the existing in-flight branch says,
  with its partial-run sentence, and that is unchanged; with no lock it
  blocks.
- GATES, the last run partial, nothing in flight: row 188.

**C-3. Where the change goes.** In `block()`, beside the two existing
"said rather than enforced" branches (`gate_run_in_flight`, HARNESS-118,
and `OTHER_SESSION`), in their form: a function that returns 0 only when
every fact checks out, and falls through to the block on any doubt. The
phase test at the top of the hook stays first, so no other stop pays for
the new read. The three block texts do not change.

**C-4. Baselines (settled).** `gate-reminder` floor 79 (`floors.conf` line
49). Processes per stop, from the audit's trace (HK2-6): 3 with no story or
in RED, 6 in GREEN or GATES, plus the tree hash when a full run stands. RED
re-reads these with the suite's own counter on the baseline commit and
pins what it measures.

**C-5. Oracle partition.** Every criterion is **mechanical**: pin the JSON
and the texts exactly. C-1, C-2 and the replay table are **settled** by
HARNESS-159: read them out, do not re-classify.

## Deferred verifications

**DV-1. The relaxation made unconditional.** With the new function made to
return 0 always (the signal check skipped), AC-1's owed-case tests and
AC-5's `owed` rows **must** fail: the hook says where it must block. RED
cannot run this: the function does not exist in RED. It is the defect this
story could introduce, put back. **Owner: GATES.** Through `bash
scripts/mutate.sh .claude/hooks/gate-reminder.sh '<expression>' -- bash
scripts/selftest.sh gate-reminder`. Paste the failing assertions and the
restore line.

**DV-2. A real block, replayed.** Take one `owed` and one `unowed` block
from HARNESS-159's table, rebuild each state by hand from its transcript
(not from the `.tsv`), and run the real hook on it: the first **must**
block and the second must be said. RED cannot run this: the hook is
unchanged in RED. **Owner: GATES.** Paste both outputs. Not a mutation.

Budget (`rules.md`, "Mutation work per story"): DV-1 only.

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

Planned by `bash scripts/plan.sh write HARNESS-160` from `.claude/harness/models.conf`.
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

- **Anything on outcome (A).** Then this story is deleted, not narrowed.
- **The three block texts, the two existing "said" branches, the notes the
  hook says without blocking.**
- **`check-boundaries.sh` and the procedure's own checks.** Unchanged.
- **The `inject-state` hook.**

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
- **The criteria were completed on 2026-12-08 from HARNESS-159's
  `## Decided` (outcome B)**, by the spike's own `lead-po` dispatch
  (planned on `fable`, resolved `claude-fable-5-2`), while this story was
  PLANNED with no `## Amendments` entry. AC-1 to AC-5, Contract C-1 and
  C-2 and the Context now name the shape and the signal. AC-6 is as it
  was. `depends_on` makes `phase.sh` refuse the start until HARNESS-159 is
  DONE.
- **Open with the user: GATES.** The spike found the same signal in 99 of
  100 unowed GATES rows with a developer running and in no owed row, and
  did not name them. If the user wants them, AC-4 and C-1 change before
  this story leaves PLANNED.
- **The saving.** 47 of the 190 blocks in the window had the shape with
  the signal, 7 of the 15 on release 152 or later. The audit's estimate
  was about 1.6 forced turns per story at most (HK2-6). Three of the 47
  forced turns ran a redundant `--fast`. Whether that is worth the story
  is the user's call.
- The replay table's rows come from the document's full table. Its
  "in flight at the stop" column gives each developer's last-record age;
  the signal state is present when that is 60 seconds or less and the
  agent is a `feature-developer`.
