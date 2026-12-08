---
id: HARNESS-162
title: A phase guard that cannot start, times out or crashes blocks the call instead of letting it run
slug: a-phase-guard-that-cannot-start-times-ou
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-162-a-phase-guard-that-cannot-start-times-ou
depends_on: [HARNESS-161]      # true ordering: HARNESS-161 finds whether the client honours onFailure, and rewrites or withdraws this story. It shares phase-guard.sh, doctor.sh, their suites, the floors files and VERSION with HARNESS-163 and the rest: collisions, which touches: declares
touches: [.claude/settings.json, .claude/hooks/phase-guard.sh, scripts/doctor.sh, .claude/tests/settings.test.sh, .claude/tests/phase-guard.test.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the settings, phase-guard, guard-equiv, spawns and doctor suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Defects found on the
way": HK2-4 and HK2-5. A security fix, not a speed-up.

**The defect.** The phase lock is a PreToolUse hook, and the client treats
a hook that fails as a reason to go ahead:

- **It could not start** (HK2-5): every hook call in one worktree exited
  127 for four days, about 1,800 calls. Each was a "non-blocking error",
  and every write went through unjudged.
- **It timed out** (HK2-4): 15 of 15 sampled guard timeouts were followed
  by the tool running normally. Timeouts fell from 5.5 to 2.0 per story
  after the first round, and still happen on calls that spawn no process.
- **It gave up by itself.** `.claude/hooks/phase-guard.sh` at `4986995`
  line 92 reads `. "$__pg_dir/lib.sh" 2>/dev/null || exit 0`, and line 101
  reads `[ -f "$HARNESS_DIR/paths.conf" ] || exit 0`. A guard whose
  library or path rules are missing allows the write.

**The mechanism.** The client's settings schema gives a command hook
`"onFailure": "block"`: a hook that could not start, timed out, exited
with a code other than 0 or 2, or printed invalid JSON "counts as exit
code 2, so the action the event guards ... is blocked". HARNESS-161 probes
whether the user's client does this (its AC-3). **This story is not to
start unless that spike's `## Decided` says `confirmed as planned` or
`re-planned`**; `depends_on` enforces the order, and the spike rewrites
the blocks below if what it observed differs from the schema text.

**What this story claims, and what it does not.** It claims that on a
client that honours `onFailure`, a guard that cannot judge a call refuses
it. It does not claim anything about a client that ignores the key: an
unknown key is skipped and the old behaviour remains, silently.
HARNESS-163 is the check that does not depend on the client. It does not
make the Stop hook or the prompt hook fail closed: the client ignores
`onFailure` on Stop, and a prompt hook that blocks every prompt leaves the
user unable to ask what is wrong.

**The cost the user is accepting.** While the guard cannot run, every
Write, Edit and Bash call is refused, in every phase and with no story
active, until someone repairs it outside Claude Code. That is the point,
and it is also a lock-out. AC-2 puts the way out in the refusal itself.
A guard that times out under host load now costs a refused call and a
retry, about twice per story on the audit's figures, where it used to cost
an unjudged write.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh settings phase-guard guard-equiv spawns
doctor`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (the setting)** — Given `.claude/settings.json`, when the
  `settings` suite reads it, then the PreToolUse hook object whose command
  runs `phase-guard.sh` holds the line `"onFailure": "block"` (Contract
  C-1), its `timeout` is still 15, and no other hook object in the file
  (UserPromptSubmit, Stop) and not `statusLine` holds an `onFailure` key.
  The needle is the whole trimmed line, counted inside that one object.
  *Control:* with the line removed the assertion fails (DV-1); with the
  same line moved into the Stop object it also fails.
- **AC-2 (the guard no longer gives up by itself)** — Given hook input
  for a Write to a path, when `phase-guard.sh` runs and
  `.claude/hooks/lib.sh` cannot be read or fails to load, then it exits 2
  and prints C-2's message on stderr, which names the file and the way
  out; at `4986995` it exits 0. Given a story active in this tree or in
  another worktree of the repository and no `.claude/harness/paths.conf`,
  then it exits 2 with C-2's message for that file. Given no story active
  anywhere and no `paths.conf`, then it exits 0 as today: the lock is off.
  *Control:* with both files present, the same inputs get the exit status
  and stderr `4986995` gives.
- **AC-3 (0 or 2, nothing else)** — Given every input of the
  `guard-equiv` corpus, and C-3's malformed inputs (empty stdin, stdin
  that is not JSON, JSON with no `tool_name`), when the guard runs, then
  its exit status is 0 or 2 and never anything else, and for the
  malformed inputs it is the status C-3 records for `4986995`. A status
  of 1 would now be a refusal the guard never decided. *Control:* the
  assertion compares the status with `-eq`, per input, so a guard patched
  to end `exit 1` on one input fails that input by name.
- **AC-4 (no verdict changed, no process added)** — Given the
  `guard-equiv` golden, when the suite runs with the fast path on and
  off, then every verdict is byte for byte what `4986995` gives. Given
  the `spawns` suite, then every process count it pins for the guard is
  unchanged: this story adds 0 processes to any hook call. *Control:* the
  existing counts in `.claude/tests/spawns.test.sh`; the story's diff
  changes no expected number there.
- **AC-5 (doctor says which it is)** — Given a tree whose
  `settings.json` has C-1's line, when `bash scripts/doctor.sh` runs,
  then it prints C-4's `ok` row. Given a tree where the PreToolUse guard
  entry has no `"onFailure": "block"`, then it prints C-4's `MISSING` row
  and counts it as missing. *Control:* both fixtures, and the `ok` row is
  absent from the second.

## Contract

**Writes:** `.claude/settings.json`, `.claude/hooks/phase-guard.sh`, `scripts/doctor.sh`, `.claude/tests/settings.test.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. The setting.** In the PreToolUse entry, after `"timeout": 15`:

    "onFailure": "block"

Nothing else in `settings.json` changes: the matcher, the command, the
other two hooks, the permissions.

**C-2. The guard's refusal when it cannot load.** One line on stderr,
exit 2. `<file>` is `.claude/hooks/lib.sh` or
`.claude/harness/paths.conf`:

    phase-guard: cannot read <file>, so this call was not judged and is refused. Repair it outside Claude Code (bash scripts/doctor.sh names what is missing), or set "disableAllHooks": true in .claude/settings.local.json while you do, then remove it.

The `lib.sh` branch cannot call anything from `lib.sh`; it is a literal
`printf` and `exit 2`. Whether a story is active is not knowable without
`lib.sh`, so that branch refuses always. The `paths.conf` branch keeps
line 100's order: IDLE with no active worktree still exits 0 before it.
The way out is one only the user can take: with the guard down, the Bash
and Edit calls that could write `settings.local.json` are themselves
refused.

**C-3. Malformed input, read out and not re-derived.** RED runs
`4986995`'s guard on empty stdin, on `not json`, and on `{}`, and writes
the three exit statuses here before pinning them. They are expected to be
0; if one is neither 0 nor 2, that is a finding for the orchestrator, not
a number to pin.

**C-4. doctor's rows**, beside the existing hook rows:

    ok       hooks: phase-guard.sh blocks the call when it cannot run (onFailure: block)
    MISSING  hooks        .claude/settings.json runs phase-guard.sh without "onFailure": "block": a guard that cannot start or times out lets the call run

**C-5. The timeout stays 15 seconds.** With `block`, a timeout is a
refusal and a retry, not an unjudged write. The audit's durations are all
capped at the timeout, so nothing shows what a longer one would save. Not
changed here.

**C-6. Oracle partition.** AC-1, AC-2, AC-3 and AC-5 are **mechanical**:
pin the lines exactly. AC-4 is **settled**: read the golden and the
counts out; do not regenerate either.

**C-7. Callers.** No signature changes. `settings.json` is read by
`.claude/tests/settings.test.sh`, `scripts/doctor.sh` and
`scripts/refresh-harness.sh` (which copies it whole to a consumer, so the
line reaches every project at its next refresh).

## Deferred verifications

**DV-1. The defect put back.** With C-1's line removed from
`.claude/settings.json`, AC-1's assertion **must** fail. RED cannot run
this to its end: the line is not there in RED. **Owner: GATES.**
`bash scripts/mutate.sh .claude/settings.json '<expression>' -- bash scripts/selftest.sh settings`.
Paste the failing assertion and the restore line here.

**DV-2. The client does what the setting says.** No suite can show this:
the client enforces it, and nothing in this repository does. With the
story's `settings.json` in the tree, and a temporary entry in
`.claude/settings.local.json` shaped like the real one (PreToolUse,
`"onFailure": "block"`, an `if` of `Bash(echo hk2-probe*)`):
(a) a command naming a script that does not exist: `echo hk2-probe-a`
**must** be refused; (b) `sleep 5` with `"timeout": 1`: `echo hk2-probe-b`
**must** be refused; (c) the control: the same two entries without
`onFailure`, and both echoes **must** run. The orchestrator asks the user
before adding the entry and removes it after. If (a) or (b) runs, the
story's claim is false on this client: stop, and return it to the user.
**Owner: GATES.** Paste the four tool results, the client version, and the
line showing the entry was removed. This probes a twin of the real entry,
not the real one: breaking the real guard would refuse the probe's own
commands.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is not a mutation; it is the only evidence for the
story's central claim and costs four tool calls, once. AC-2's and AC-3's
tests are red in RED (the guard exits 0 today), so none is owed an
earning mutation.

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

Planned by `bash scripts/plan.sh write HARNESS-162` from `.claude/harness/models.conf`.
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

- **The Stop hook and the prompt hook.** The client ignores `onFailure`
  on Stop. The prompt hook stays `continue` so a user whose hooks are
  down can still ask why.
- **A client that ignores `onFailure`.** HARNESS-163 covers the guard
  that never runs without relying on the client.
- **Why guards time out, and the timeout value** (C-5).
- **`gate-reminder.sh`, `inject-state.sh` and `lib.sh`.** Not changed.
- **`CLAUDE.md` and `rules.md`.** The refusal and doctor's row carry the
  explanation; HARNESS-154 and 155 are moving those files.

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


- Planned 2026-12-08 from the runtime audit, round 2, group A (HK2-4,
  HK2-5). Per-run cost added: 0 processes per hook call (AC-4); a handful
  of assertions in three suites that already run.
- Not to be started until HARNESS-161 has closed and written its word
  here.
- Chosen at planning, and the user's to overrule before RED: only the
  phase guard fails closed. A prompt hook that fails closed would make the
  failure impossible to miss and the session impossible to use.
- **HARNESS-161: confirmed as planned.** On client 2.1.335,
  `"onFailure": "block"` refused the call in all three failure modes, and
  each twin without it let the call run.
  - Carry into RED: when the guard cannot start, the model sees the
    client's message (`[command hook N]: failed; blocking because onFailure
    is "block"`), not the guard's.
  - So the way out (restart the client, or `disableAllHooks` in
    `.claude/settings.local.json`) has to be in the documentation and in
    `doctor.sh`, not only in the guard's own refusals.
  - Evidence: `docs/wiki/audits/hook-failures-2026-12-08.md`, sections 2
    and 3.
