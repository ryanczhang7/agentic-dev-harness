---
id: HARNESS-163
title: phase.sh set refuses to move a story when the phase guard did not run before it
slug: phase-sh-set-refuses-to-move-a-story-whe
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-163-phase-sh-set-refuses-to-move-a-story-whe
depends_on: [HARNESS-161]      # true ordering: HARNESS-161 finds what a script can know about its session, which decides where the stamp lives. It shares phase-guard.sh, doctor.sh and their suites with HARNESS-162, and the floors files and VERSION with the rest: collisions, which touches: declares
touches: [.claude/hooks/phase-guard.sh, scripts/phase.sh, scripts/doctor.sh, .claude/state/README.md, .claude/tests/_lib.sh, .claude/tests/phase-guard.test.sh, .claude/tests/phase.test.sh, .claude/tests/spawns.test.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the phase, phase-guard, spawns and doctor suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Defects found on the
way": HK2-5. In one worktree every hook call exited 127 from 2026-12-01 to
12-04. The phase lock did not run for about 1,800 calls, stories moved
through their phases the whole time, and nothing said so. `doctor.sh`
checks that the hook files exist and parse; it is run on request, and the
hook in that tree passes it today.

**The idea.** The scripts the lock protects check that the lock was
awake. `bash scripts/phase.sh set <id> <PHASE>` is run through the Bash
tool at every phase change, and the guard is a PreToolUse hook on Bash, so
in a working session the guard has always run moments before `phase.sh`
does. The guard leaves a stamp; `phase.sh set` refuses when the stamp is
missing or old. It needs no hook to be working: it is the absence of the
hook's trace, read by a script that runs anyway.

**What it would have done in the four days.** The first `phase.sh set` in
that worktree after 11-29 would have refused, with a message naming the
guard.

**What it does not do, said plainly.**
- It does not notice a single guard call that timed out between two that
  ran. That is HARNESS-162's.
- It is not proof against an agent that wants to defeat it: the stamp is
  a file. It is a check against an accident nobody saw.
- It sees nothing until the next phase change. Writes made in the phase
  that was running are not undone; `check-boundaries.sh` still judges the
  commit in CI.
- A session whose hooks are all down and which never changes phase is not
  caught here. `doctor.sh` reports the stamp's age (AC-5).

**HARNESS-161 decides the key first.** Where the stamp lives depends on
what a script started by the Bash tool can know about its session (that
spike's AC-4). Contract C-2 states the planned key and the spike rewrites
it if the facts differ; `depends_on` enforces the order.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh phase phase-guard spawns doctor settings`,
and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (the guard leaves a stamp, for nothing)** — Given hook input
  for a Bash call or a Write, when `phase-guard.sh` runs, then C-1's
  stamp exists afterwards with a modification time not earlier than the
  call, on every path through the guard: the fast path, the parser path,
  an allow, a deny, and with no story active. Given the `spawns` suite,
  then every process count it pins for the guard is unchanged: the stamp
  costs 0 processes per call once its directory exists. *Control:* a call
  on `4986995`'s guard leaves no stamp; and the suite's existing counts
  are the measure, with no expected number changed by this story.
- **AC-2 (`phase.sh set` refuses when the guard did not run)** — Given
  `CLAUDECODE=1` and no stamp for C-2's key, when
  `bash scripts/phase.sh set <id> <PHASE>` runs, then it exits non-zero,
  prints C-3's refusal, and changes neither `current-story.env` nor the
  story's frontmatter. Given a stamp older than 900 seconds, the same.
  Given a stamp 899 seconds old or newer, it proceeds as at `4986995`.
  *Control:* the pair at 899 and 901 seconds (`touch -d`), same fixture,
  differing only in the stamp's age.
- **AC-3 (and only then)** — Given `CLAUDECODE` unset, when
  `phase.sh set` runs with no stamp, then it proceeds as at `4986995` and
  prints nothing new: a terminal and CI have no guard. Given
  `CLAUDECODE=1`, no stamp and `--force`, then it proceeds and prints
  C-3's warning, as its other two refusals do. Given `phase.sh show`,
  `board` or `clear`, then no stamp is read. *Control:* each case
  beside its refused twin from AC-2.
- **AC-4 (no existing suite learns about it)** — Given
  `.claude/tests/_lib.sh`, when any suite sources it, then `CLAUDECODE`
  and C-2's key variable are unset for the suite's fixtures, so every
  suite that calls `phase.sh set` behaves as it did; the cases of AC-2
  and AC-3 set them explicitly. Every suite's executed assertion count is
  at or above its floor with no floor lowered. *Control:* with that line
  removed from `_lib.sh` and `CLAUDECODE=1` exported, the `phase` suite's
  existing `set` cases fail.
- **AC-5 (doctor reports the age, and the state table knows the file)**
  — Given `CLAUDECODE=1`, when `bash scripts/doctor.sh` runs, then it
  prints one of C-4's rows: the stamp's age in seconds, or that the guard
  has not run in this session. Given `CLAUDECODE` unset, it prints
  neither. `.claude/state/README.md` lists the stamp with its
  `Hand-editable` answer, and the `settings` suite's two-way check
  passes. *Control:* the `settings` suite fails on a state file the table
  does not list, as it does today.

## Contract

**Writes:** `.claude/hooks/phase-guard.sh`, `scripts/phase.sh`, `scripts/doctor.sh`, `.claude/state/README.md`, `.claude/tests/_lib.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/spawns.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. The stamp.** An empty file whose modification time is the
evidence. Written with a builtin redirect (`: > "$stamp"`), as the first
thing the guard does after reading its input and before any `exit`. The
directory is made once, with `mkdir -p`, only when it is missing. The
write must not be able to fail the guard: a stamp that cannot be written
is skipped, and `phase.sh set` then refuses, which is the right outcome.

**C-2. The key: where the stamp lives.** Planned, and HARNESS-161's to
confirm or rewrite:

    ${HARNESS_RUN_QUEUE_DIR:-$HOME/.cache/agentic-harness}/guard-alive/<session id>

`<session id>` is the hook input's `session_id` for the guard and
`$CLAUDE_CODE_SESSION_ID` for `phase.sh`. It is outside the repository,
like the run-queue lock, because the tree `phase.sh` runs in is not
always the tree whose guard ran: an orchestrator drives a second worktree
with `cd <worktree> && bash scripts/phase.sh set ...`, and the Bash tool's
environment was observed at planning to carry no `CLAUDE_PROJECT_DIR`. A
per-tree stamp would refuse every such call. If the spike finds the two
ids differ, in the main session or in a subagent, this block is rewritten
before RED. If the stamp ends up under `.claude/state/`, AC-5's table row
is for that file; if it stays outside, the table's paragraph on files
outside the directory gains a sentence, as the queue lock has.

**C-3. The refusal and the warning.**

    error: the phase guard has not run in this session for <n> seconds (limit 900), or never. Every Write, Edit and Bash call should pass through .claude/hooks/phase-guard.sh first, and this one did not. The phase lock may be off. Run: bash scripts/doctor.sh
    If you know why and want to go on:  bash scripts/phase.sh set <id> <PHASE> --force

    warning: --force overrides the guard check (the phase guard has not run in this session)

**C-4. doctor's rows.**

    ok       guard: phase-guard.sh last ran <n>s ago in this session
    MISSING  guard        phase-guard.sh has not run in this session: the phase lock is not judging this session's writes

**C-5. 900 seconds.** `phase.sh set` is its own tool call, and the guard
for that call finished immediately before it started. 900 is far above
the 15-second hook timeout and any queueing in front of the command, and
far below the hours a dead guard lasts. It is not tuned; it only has to
separate seconds from days. A compound command that runs something long
and then `phase.sh set` in one call would be refused; the procedure runs
`phase.sh set` as its own call.

**C-6. Oracle partition.** Every criterion is **mechanical**. The
process counts of AC-1 are **settled**: read them out of
`.claude/tests/spawns.test.sh`.

**C-7. Callers.** `phase.sh set` is called by fixtures in `phase`,
`plan`, `gates`, `gate-reminder`, `boundaries`, `worktree` and other
suites; AC-4 is why none of them changes. RED lists the suites it ran and
their counts in the handoff.

## Deferred verifications

**DV-1. The defect put back.** With C-1's write removed from
`phase-guard.sh`, AC-1's "the stamp exists" assertion **must** fail. RED
cannot run this: there is no write to remove. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/phase-guard.sh '<expression>' -- bash scripts/selftest.sh phase-guard`.
Paste the failing assertion and the restore line here.

**DV-2. The real session agrees with the fixtures.** The fixtures set the
key by hand; only a live session shows that the guard and `phase.sh`
compute the same one. With GREEN's code in the tree, the orchestrator's
own `bash scripts/phase.sh set <id> GATES` **must** succeed without
`--force`, and `bash scripts/doctor.sh`, run by the orchestrator and by
one subagent dispatch, **must** each print C-4's `ok` row. A refusal or a
`MISSING` row here, with the hooks working, is a wrong key: stop, and
return it to the orchestrator. **Owner: GATES.** Paste the three outputs.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is the check against the real thing rather than the
fixtures, and costs three commands the story runs anyway.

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

Planned by `bash scripts/plan.sh write HARNESS-163` from `.claude/harness/models.conf`.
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

- **A single timed-out guard call.** HARNESS-162.
- **`gates.sh`.** It writes `## Gate results`, and a new line there
  changes a record `check-boundaries.sh` reads. `phase.sh set` runs at
  least as often.
- **Hooks checking each other.** The Stop hook and the prompt hook were
  down in the same four days; a check that needs a hook is no check for
  hooks that cannot start.
- **Reading transcripts** for unjudged calls. HARNESS-161 cuts that story
  if its findings call for it.
- **Undoing or re-judging what was written** while the guard was down.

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


- Planned 2026-12-08 from the runtime audit, round 2, group A (HK2-5).
  Per-run cost added: 0 processes per hook call (AC-1), one file test per
  `phase.sh set`, which runs about five times a story.
- Not to be started until HARNESS-161 has closed and written its word
  here.
- It shares `phase-guard.sh`, `doctor.sh` and their suites with
  HARNESS-162: a collision, which `touches:` declares. Run 162 first.
- **HARNESS-161: confirmed as planned.**
  - The hook input's `session_id` equals the `CLAUDE_CODE_SESSION_ID` a
    Bash call sees in the same session, and a subagent carries the same
    value, so the guard's stamp is findable from `phase.sh`.
  - A 4.5-hour window with no command hook configured at all, which no
    `onFailure` setting can see, is the case this story exists for.
  - Evidence: `docs/wiki/audits/hook-failures-2026-12-08.md`, sections 2
    and 4.
