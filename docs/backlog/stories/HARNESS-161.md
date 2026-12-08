---
id: HARNESS-161
title: Find why every hook exited 127 in one worktree, and what the client does when a hook cannot run
slug: find-why-every-hook-exited-127-in-one-wo
epic: 
type: spike
status: in-review
phase: PLANNED
branch: story/HARNESS-161-find-why-every-hook-exited-127-in-one-wo
depends_on: []      # none. HARNESS-162 and HARNESS-163 depend on this one
touches: [docs/wiki/audits/hook-failures-2026-12-08.md, docs/backlog/stories/HARNESS-162.md, docs/backlog/stories/HARNESS-163.md]
required_gates: []  # a spike: its output is a document, and check-boundaries.sh judges the commit
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Defects found on the
way": HK2-5 (hooks failed silently in one worktree for four days) and HK2-4
(a timed-out guard lets the call run). Neither is a speed-up. Both are the
phase lock being off with nothing saying so. This spike finds what can be
found about the cause, and establishes what the client does when a hook
cannot run, before HARNESS-162 and HARNESS-163 freeze criteria that depend
on both.

**Why a spike.** The criteria of the two fixes depend on facts nobody has
yet: whether the client honours a hook's `onFailure` setting on the version
the user runs, and what a script started by the Bash tool can know about
the session that started it. Criteria freeze when a story leaves PLANNED,
so those facts are written down first.

**What the audit measured (HK2-5).** 1,584 `hook_non_blocking_error`
PreToolUse results, 107 UserPromptSubmit and 105 Stop, all
`"exitCode":127`, about 70 ms each, 2026-12-01 to 12-04, `cwd`
`D:\trump-crime-family-TCF-022`. The same hook exits 0 in that tree today.
Cause not known.

**What planning read from the transcript, to be re-derived, not trusted**
(`C:/Users/ryanc/.claude/projects/D--trump-crime-family-TCF-022/81111dbb-b509-4fe7-9dd4-bdb0b5c18d99.jsonl`,
the main session file only; the audit's larger counts include its
`subagents/` directory):

- 585 lines hold `"exitCode":127`. The first is 2026-11-29T21:26:47Z with
  `cwd` `D:\trump-crime-family-TCF-046`, two days before the audit's window
  and in another worktree. The last is 2026-12-04T20:26:32Z in TCF-022.
- Every one is client version 2.1.330, entrypoint `claude-desktop`. The
  session also ran on 2.1.317, 2.1.321, 2.1.325 and 2.1.335.
- The session began 2026-11-10 and moved through thirteen worktrees. It
  holds 300 `hook_success` results. One is at 2026-12-03T04:08:19Z with
  `cwd` `D:\trump-crime-family-TCF-035`, between failures in TCF-022 on
  12-02 and 12-04. So the failure followed the tree the session was in,
  not the session.
- The hook's stderr is not in the transcript. Each record's `stderr` field
  reads `Failed with non-blocking status code: exit 127, a shell's code for
  a program it could not run; the hook's stderr is left out`.
- `D:\trump-crime-family-TCF-046` no longer exists. TCF-022 does, on
  `story/TCF-022-review-queue-screen` at `0e1e0b9`.

**What the client's settings schema says, read at planning and unverified
on the user's client.** A command hook takes `"onFailure": "continue"`
(the default: "the failure is reported and the action goes ahead") or
`"block"`: a hook that "could not start (a missing script or plugin
directory), timed out, exited with a code other than 0 or 2, or printed
JSON that is invalid" then "counts as exit code 2, so the action the event
guards (a tool call, a permission request, a prompt) is blocked". It is
"ignored for async hooks and on Stop, SubagentStop, TaskCompleted and
TeammateIdle". If the user's client honours it, it is the fail-closed
mechanism for both HK2-4 and HK2-5 on PreToolUse. Whether it does is AC-3.

**"Not known" is an acceptable result** for the cause. A cause is recorded
only with a reproduction.

**The gate that fails if this story breaks:** none. A spike's output is a
document; `check-boundaries.sh` judges the commit.

## Acceptance criteria

- **AC-1 (the run, counted one way)** — Given the session file above and
  its `subagents/` directory, when Contract C-1's rule is run, then
  `docs/wiki/audits/hook-failures-2026-12-08.md` states the number of
  exit-127 hook results by hook event, by `cwd`, by day and by client
  version, the first and last timestamps, and the commands that produced
  the numbers. It explains the difference from the audit's 1,584 + 107 +
  105 and from planning's 585. *Control:* the count for one day and one
  `cwd` is checked by hand against the file, and the document names the
  day and both numbers.
- **AC-2 (each lead tested, and a cause only with a reproduction)** —
  Given the leads of Contract C-2, when each is tested, then the document
  gives each one row: what was tested, the evidence, and one of
  `reproduced`, `ruled out`, `could not be tested` (with why). The section
  ends with one line, `Cause:`, followed by either a named cause or the
  words `not known`. A named cause requires that putting the condition
  back in a scratch copy of the tree makes
  `bash "$CLAUDE_PROJECT_DIR/.claude/hooks/phase-guard.sh"` exit 127
  again, with the command and its output pasted. A lead that fits the
  evidence and was not reproduced is recorded as a lead. *Control:* the
  document shows the same command exiting 0 in the scratch copy before the
  condition is put back.
- **AC-3 (what the client does, observed)** — Given the user's client,
  when the probes of Contract C-3 are run, then the document holds a
  table with one row per probe: event (PreToolUse, UserPromptSubmit,
  Stop), failure (cannot start, times out, exits 1), `onFailure` (absent,
  `block`), whether the guarded action went ahead, what the model was
  shown, and the transcript record type. It states the client version and
  entrypoint the probes ran on. A row that was not probed says `not
  probed` and why; a row filled from the schema text alone says `from the
  schema, not observed`. *Control:* each `block` row has its `absent`
  twin run in the same session, and the twin's action going ahead is what
  shows the probe hook was really failing.
- **AC-4 (what a script can know about its session)** — Given a Bash tool
  call in the main session and one inside a subagent dispatch, when each
  prints the variables of Contract C-4, then the document records, for
  each, whether `CLAUDECODE` is set, whether `CLAUDE_PROJECT_DIR` is set,
  and whether `CLAUDE_CODE_SESSION_ID` equals the `session_id` of the hook
  input for that same call. *Control:* the hook input is captured by a
  probe hook for that call, not assumed.
- **AC-5 (the timeouts, as far as the evidence goes)** — Given the
  `hook_cancelled` records since 2026-11-30, when the audit's sample is
  redone under C-5, then the document states how many timed-out
  PreToolUse calls were followed by a normal tool result, out of how many
  sampled, and says plainly that the time a timed-out guard would have
  needed is not in the evidence, because a timed-out hook's recorded
  duration is when the client gave up on it, not when it would have
  finished. It does not recommend a timeout value the evidence cannot
  support.
- **AC-6 (the two stories say the same thing)** — Given the findings,
  when the spike closes, then `## Decided` in the document says, for each
  of HARNESS-162 and HARNESS-163, exactly one of `confirmed as planned`,
  `re-planned` (with the changed blocks named) or `withdrawn` (with why),
  and each story's `## Notes` carries the same word and a one-line reason.
  Where AC-3 found that `onFailure: block` does not block on the user's
  client, HARNESS-162 is `withdrawn`, and the document names the follow-up
  to cut: a check after the fact that reports each tool call whose guard
  did not run. Where AC-4 found no session key a script can read,
  HARNESS-163's Contract C-2 is rewritten to the key that does exist, or
  the story is `withdrawn`. `## What would have to be true` and `## What
  was not checked` follow, as in the other audits.

## Contract

**Writes:** `docs/wiki/audits/hook-failures-2026-12-08.md`, `docs/backlog/stories/HARNESS-162.md`, `docs/backlog/stories/HARNESS-163.md`

This is a spike: PLANNED, REVIEW, DONE. No RED and no GREEN. The blocks
below are the method; the spike may amend one, in place, with a reason.

**C-1. The counting rule.** A hook result is one line whose `attachment`
has `"type":"hook_non_blocking_error"` and `"exitCode":127`. Fields read:
`hookName`, `timestamp`, `cwd`, `version`, `entrypoint`. Count the main
session file and the files under its `subagents/` directory separately and
say which is which. bash, awk and grep only; no python.

**C-2. The leads.** None is a cause. Test each against what still exists:
the TCF-022 worktree, the repository's history and reflogs, the other
sessions in `D--trump-crime-family-TCF-022/` (`1f0572d5`, `56596063`,
`e30f336f`), and a session in the same tree whose hooks ran.

1. The hook file was not there. Was `.claude/hooks/phase-guard.sh` present
   on the branches those worktrees had checked out between 11-29 and
   12-04? Read the branch history and the worktree's reflog.
2. The command was a different one. What did `.claude/settings.json` say
   on those branches then, and which harness release were they on
   (`.claude/harness/VERSION`)? A session keeps the settings it loaded;
   compare with what the tree held.
3. `$CLAUDE_PROJECT_DIR` did not name the tree. The successes in TCF-035
   show it can follow the worktree. Find what it resolved to for a failing
   call, if any record holds it.
4. Line endings. A hook script checked out with CRLF runs commands ending
   in a carriage return, and bash answers 127 for a command it cannot
   find. `git -C <tree> ls-files --eol .claude/hooks scripts` and the
   tree's `.gitattributes` on those branches.
5. `bash` was not found, or was a different one. The same session ran the
   same command successfully from another tree, which argues against it;
   record what the evidence says.
6. Something at 2026-11-29T21:26Z. What did the session do in the minutes
   before the first failure (a refresh, a merge, a worktree created or
   removed, a client update to 2.1.330)? Read the transcript around
   line 20873.
7. What ended it. The last failure is 12-04T20:26Z in TCF-022, and the
   hook works there today. Find the first success in that tree after it
   and what changed in between.

**C-3. The client probes.** They need a temporary hook entry, which is a
change to the user's configuration. **The orchestrator asks the user
before adding it and removes it afterwards**; the document pastes the
entry and the line showing it was removed. Use
`.claude/settings.local.json` (gitignored), never the tracked
`settings.json`. Give each probe hook an `if` that matches only a marker
command, so nothing else is affected:

- cannot start: `"command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/__probe_missing.sh\""`,
  `"if": "Bash(echo hk2-probe-a*)"`;
- times out: `"command": "sleep 5"`, `"timeout": 1`,
  `"if": "Bash(echo hk2-probe-b*)"`;
- exits 1: `"command": "exit 1"`, `"if": "Bash(echo hk2-probe-c*)"`.

Each is run with `onFailure` absent and with `"onFailure": "block"`. The
tool result of `echo hk2-probe-…` is the evidence: the echoed text means
the action went ahead. A settings file edited mid-session may not be
re-read; if a probe hook does not fire at all, say so and ask the user to
run the probes in a new session. The UserPromptSubmit and Stop rows need
the user to type a prompt and to let a turn end; if they are not run,
they are `not probed`.

**C-4. Session variables.** `printf '%s\n' "${CLAUDECODE:-unset}"
"${CLAUDE_PROJECT_DIR:-unset}" "${CLAUDE_CODE_SESSION_ID:-unset}"` from a
Bash tool call, once in the main session and once in a subagent, beside
the `session_id` and `cwd` a probe hook captured from its stdin for that
call. Read at planning, in one subagent on the desktop client:
`CLAUDECODE=1`, `CLAUDE_CODE_SESSION_ID` set, `CLAUDE_PROJECT_DIR` not in
the Bash tool's environment.

**C-5. The timeout sample.** A timed-out hook is an attachment of type
`hook_cancelled` with `"timedOut":true`. For each sampled one on
PreToolUse, find the `tool_result` for its `toolUseID`. Sample at least
the audit's 15, from at least two projects.

## Deferred verifications

<!-- None. A spike mutates nothing and ships no assertion; its controls are in
     its criteria and run while it runs. -->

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

Planned by `bash scripts/plan.sh write HARNESS-161` from `.claude/harness/models.conf`.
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

- **Fixing anything.** No hook, script or tracked settings file changes.
  HARNESS-162 and HARNESS-163 are the changes.
- **The cause of the timeouts.** The audit shows they cluster on days of
  heavy concurrent runs and happen on calls that spawn nothing. This spike
  recounts them and says what the evidence cannot show.
- **Other projects' transcripts**, except as the working sessions C-2
  compares against and the sample C-5 needs.
- **Auditing what was written while the lock was off.** Every commit made
  in that window was still judged by `check-boundaries.sh` in CI.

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


- Planned 2026-12-08 from the runtime audit, round 2, group A (HK2-5,
  HK2-4): a security fix, not a speed-up. Per-run cost added: none.
- The transcript figures in Context were read at planning with `grep` over
  the main session file. They are leads for AC-1, which re-derives them.
- The `claude` CLI is not on this machine's Git Bash PATH; the client is
  the desktop app. The probes of C-3 run in the orchestrating session.
- **2026-12-08, the spike was run.** The transcript work was a `lead-po`
  dispatch, resolved `claude-fable-5-2`. The probes and the write-up were
  the orchestrator, `claude-opus-5-5`, with the user's permission for the
  temporary hook entry.
- **AC-5 changed while still PLANNED, so no `## Amendments` entry.** Its
  premise "every duration is capped at the timeout" was false. The 118
  timed-out calls recorded 15,075 to 150,629 ms against a 15,000 ms
  timeout, so the record is when the client gave up, not a cap. The
  criterion's demand is unchanged: say the needed time is not in the
  evidence, and recommend no timeout value.
- **C-3 amended in place**, as the Contract allows: the probe hooks filter
  on their marker inside the command instead of using an `if` key. The
  document gives the reason.
- **Outcome:** HARNESS-162 `confirmed as planned`, HARNESS-163 `confirmed
  as planned`. The cause is named, with its limits stated in the document.
