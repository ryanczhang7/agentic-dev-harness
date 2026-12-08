---
id: HARNESS-151
title: The developer agents' tool lists drop TodoWrite and Glob, which no dispatch has called
slug: the-developer-agents-tool-lists-drop-tod
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-151-the-developer-agents-tool-lists-drop-tod
depends_on: []      # none. It shares feature-developer.md, the floors files and VERSION with HARNESS-147 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/agents/feature-developer.md, .claude/agents/test-developer.md, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the dispatch suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10, its
second sentence: "drop TodoWrite and Glob from the developer agents' tool
lists, since no agent has ever called them" (evidence CX-5). The decision is
settled for the two developer agents. The claim under it was re-measured for
this story before cutting (Contract C-2), because a tool that was used
would have stayed.

**Today (main at `4986995`, release 165).** `feature-developer.md` and
`test-developer.md` both declare
`tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite`. HARNESS-133
gave the two planning roles a seven-tool line and left these two unchanged,
"including their unused `TodoWrite`". Every tool an agent declares is sent
to it, schema and description, on every call of every dispatch.

**Measured, 2026-12-08, every subagent transcript on this machine** (2,003
transcripts with a `.meta.json` under `C:/Users/ryanc/.claude/projects/`,
all projects, all dates):

| Agent | Transcripts | `Glob` calls | `TodoWrite` calls | `Grep` calls |
|---|---|---|---|---|
| `feature-developer` | 814 | 0 | 0 | 70 |
| `test-developer` | 468 | 0 | 0 | 98 |
| `mutation-tester` | 23 | 0 | not declared | 0 |
| `lead-designer` | 17 | 0 | not declared | 8 |
| `lead-po` | 620 | 6 | not declared | 59 |

**After.** Both developer agents declare
`tools: Read, Grep, Write, Edit, Bash, Skill`. Nothing else in either file
changes; neither file's body mentions either tool.

**What is not cut, and why.**

- `Grep` stays on both: it was called.
- `Glob` stays on `lead-po`: it was called six times.
- `Glob` stays on `mutation-tester` and `lead-designer`. Neither called it,
  but the audit's decision names the developer agents, and 23 and 17
  transcripts are thin evidence beside 814 and 468. HARNESS-133 pins the
  two planning roles to one shared seven-tool line on purpose.

**Is anything weaker? No.** A `tools:` line is what an agent may call. No
test, gate, check or lock reads it except this story's own guard, and no
dispatch in 1,282 has called either tool. Files are still found with `Grep`
and `Bash`, which is how every one of those dispatches found them.

**The saving cannot be asserted by a suite.** It is the size of two tool
definitions in the client's request, which the harness does not hold. The
criteria below pin the lines; the size is read from the first developer
dispatches after the release (`## Notes`).

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh dispatch`, which holds the tools guard
(`tools_problems`, HARNESS-133), and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1** — Given `.claude/agents/feature-developer.md` and
  `.claude/agents/test-developer.md`, when `tools_problems` reads them, then
  each one's frontmatter carries exactly one `tools:` line, byte for byte
  `tools: Read, Grep, Write, Edit, Bash, Skill`, and the guard prints
  nothing for them. *Control:* each file as it is on `4986995` gives exactly
  one line, `<path>: its tools are not the planned six`.
- **AC-2** — Given a fixture of either file, when its line is the planned
  six with `, TodoWrite` appended, or with `Glob` after `Grep`, or in
  another order, or with a trailing space, then the guard gives exactly the
  one line `<path>: its tools are not the planned six` each time. A line
  that also names an `mcp__` tool or `Agent` gives that file its existing
  reason as well, as HARNESS-133's precedence says, and no third line.
- **AC-3** — Given the other three agent files, when the guard reads them,
  then HARNESS-133's assertions hold with their values unchanged: `lead-po`
  and `lead-designer` carry the planned seven, byte for byte
  `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`, and `mutation-tester`
  carries `tools: Read, Grep, Glob, Bash, Write, Skill`. *Control:* removing
  `Glob` from `lead-po`'s line still gives
  `.claude/agents/lead-po.md: its tools are not the planned seven`.
- **AC-4** — Given the two developer files, when the guard scans their
  bodies, then neither names `TodoWrite` or `Glob` as a tool to use: an
  instruction to call a tool the agent no longer has would be a dead end.
  *Control:* a fixture whose body says "list the files with `Glob`" gives
  exactly one line, `<path>: its body names a tool it does not declare`.

## Contract

**Writes:** `.claude/agents/feature-developer.md`, `.claude/agents/test-developer.md`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The two lines.** Line 4 of each file on `4986995`:

| File | Today | After |
|---|---|---|
| `.claude/agents/feature-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` | `tools: Read, Grep, Write, Edit, Bash, Skill` |
| `.claude/agents/test-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` | `tools: Read, Grep, Write, Edit, Bash, Skill` |

No trailing space. The order is today's with the two entries removed.
HARNESS-147 edits `feature-developer.md`'s `## Method`, not its frontmatter.

**C-2. The measurement, and how it was taken.** For every
`*/subagents/*.meta.json` under `C:/Users/ryanc/.claude/projects/` (2,003),
the agent type is its `"agentType"`, and the calls are the
`"type":"tool_use","id":"...","name":"<tool>"` records of the `.jsonl`
beside it, counted per name. The pattern is not blind: it counts 24,169
`Bash` and 70 `Grep` calls for `feature-developer`, and 6 `Glob` calls for
`lead-po`. It was taken on 2026-12-08 at main `4986995`. A dispatch made
after that is not in it; RED need not re-measure, and GATES re-reads the
two zeros once (DV-2) because the cut rests on them.

**C-3. The guard.** It extends `tools_problems` in
`.claude/tests/dispatch.test.sh` (HARNESS-133 C-4), in its shape and
precedence. `T_FEAT_LINE` and `T_TEST_LINE` (lines 3167 and 3168 on
`4986995`), which HARNESS-133 read out as "the three lines this story must
leave unchanged", take the new value; `T_MUT_LINE` and `T_SEVEN` keep
theirs. Two reasons are added, byte for byte:

- `its tools are not the planned six`, for the two developer files, compared
  as the whole line;
- `its body names a tool it does not declare`, for the two developer files,
  when a body line holds `` `Glob` `` or `` `TodoWrite` `` as a code span.
  The body rows come after the tools rows, as HARNESS-133's do.

A changed value is not a removed assertion: every HARNESS-133 assertion
stays, and the two that pinned the old developer lines pin the new ones.

**C-4. Oracle partition.** AC-1 to AC-4 are **mechanical**: pin the lines
and reasons exactly. The measurement in C-2 is **settled**: read it out.

## Deferred verifications

**DV-1. The defect put back, against the real file.** With the real
`.claude/agents/test-developer.md`'s line turned back into the eight-tool
line, AC-1's assertion over the real tree **must** fail with
`.claude/agents/test-developer.md: its tools are not the planned six`. RED
cannot run this: in RED the file still holds the eight-tool line, so the
assertion is already red and the mutation would change nothing. It is also
the probe against a real line of the tree that a rule over the tree owes.
**Owner: GATES.**

`` bash scripts/mutate.sh .claude/agents/test-developer.md 's/^tools: Read, Grep, Write, Edit, Bash, Skill$/tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite/' -- bash scripts/selftest.sh dispatch ``

Paste the failing assertion and `mutate.sh`'s restore line here.

**DV-2. The two zeros, read again before the PR.** The cut is right only
while no developer dispatch has called either tool, and this story's own RED
and GREEN dispatches run on the old line. Count `Glob` and `TodoWrite`
calls in the `feature-developer` and `test-developer` transcripts written
since 2026-12-08, with C-2's method. Both **must** be 0. If either is not,
stop and return it to the orchestrator: a tool that was used stays, and that
is an `## Amendments` question. RED cannot run this: the dispatches it
counts have not happened yet. **Owner: GATES.** Paste the per-agent counts
here.

Budget (`rules.md`, "Mutation work per story"): DV-1 only. DV-2 is a
measurement, not a mutation. No test here is written against text that
already satisfies it.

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

Planned by `bash scripts/plan.sh write HARNESS-151` from `.claude/harness/models.conf`.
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

- **`mutation-tester`, `lead-designer` and `lead-po`.** Their lines are
  unchanged (Context says why). Dropping `Glob` from `mutation-tester` is
  the user's to ask for once there is more than 23 transcripts of evidence.
- **Any other tool.** `Skill`, `Read`, `Write`, `Edit`, `Grep` and `Bash`
  were all called by both agents.
- **The agents' bodies and `model:` lines.**
- **Moving parts of `CLAUDE.md` and `rules.md`** (the first sentence of the
  audit's item 10, CX-1). Not in this group.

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
- Follow-up for the next audit round, not a criterion: first-turn input of
  developer dispatches before and after. Before, in this repository, the
  first call of the six most recent dispatches of each agent (2026-12-03 to
  12-07) read 33,600 to 34,900 tokens (cache creation plus cache read).
  That figure includes the brief, which varies, so compare medians.
- A session that was already running when the release lands may keep the
  old agent definitions; the audit lists that as unverified. Read the
  "after" figure from a session started after the refresh.
