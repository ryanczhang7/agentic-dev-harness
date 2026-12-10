---
id: HARNESS-151
title: The developer agents' tool lists drop TodoWrite and Glob, which no dispatch has called
slug: the-developer-agents-tool-lists-drop-tod
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-151-the-developer-agents-tool-lists-drop-tod
depends_on: []      # none. It shares feature-developer.md, the floors files and VERSION with HARNESS-147 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/agents/feature-developer.md, .claude/agents/test-developer.md, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION, docs/wiki/audits/runtime-cut-2-2026-12-08.md]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the dispatch suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, item 10 under
"Decided", its second sentence: "drop TodoWrite and Glob from the developer
agents' tool lists, since no agent has ever called them" (evidence CX-5).
The item names the two developer agents and no other. On `e350d64` the
audit's approval line records items 6 and 7 only and says "the other items
are still proposed", so the user's approval of this sentence is asked for
before RED; the user approved it on 2026-12-09 (`## Notes`). The claim under
it was re-measured for this story
before cutting (Contract C-2), because a tool that was used would have
stayed.

**Today.** The story was cut on main at `4986995` (release 165) and re-read
on `e350d64` (release 172) on 2026-12-09; the two lines, the guard and the
line numbers below are the same on both. `feature-developer.md` and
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
Confirmed on `e350d64`: `bash scripts/gates.sh --list` shows all eight gates
`<unconfigured>`, so `required_gates` stays empty, and
`.github/workflows/gates.yml` runs `bash scripts/selftest.sh --ci` and the
full `bash scripts/selftest.sh`.

## Acceptance criteria

- **AC-1** — Given `.claude/agents/feature-developer.md` and
  `.claude/agents/test-developer.md`, when `tools_problems` reads them, then
  each one's frontmatter carries exactly one `tools:` line, byte for byte
  `tools: Read, Grep, Write, Edit, Bash, Skill`, and the guard prints
  nothing for them. *Control:* each file as it is on `e350d64` gives exactly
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
  bodies, then neither names `TodoWrite` or `Glob` as a tool to use, which
  is read as: no body line holds `` `TodoWrite` `` or `` `Glob` `` as a code
  span, and the guard prints nothing for them. An
  instruction to call a tool the agent no longer has would be a dead end.
  *Control:* a fixture whose body says "list the files with `Glob`" gives
  exactly one line, `<path>: its body names a tool it does not declare`.

## Contract

**Writes:** `.claude/agents/feature-developer.md`, `.claude/agents/test-developer.md`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`, `docs/wiki/audits/runtime-cut-2-2026-12-08.md`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The two lines.** Line 4 of each file on `e350d64` (the same on
`4986995`, where the story was cut):

| File | Today | After |
|---|---|---|
| `.claude/agents/feature-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` | `tools: Read, Grep, Write, Edit, Bash, Skill` |
| `.claude/agents/test-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` | `tools: Read, Grep, Write, Edit, Bash, Skill` |

No trailing space. The order is today's with the two entries removed.
HARNESS-147, merged since, edited `feature-developer.md`'s `## Method`, not
its frontmatter. Both files are LF in the index and the worktree
(`eol=lf`), which DV-1's `$` anchor relies on.

**C-2. The measurement, and how it was taken.** For every
`*/subagents/*.meta.json` under `C:/Users/ryanc/.claude/projects/` (2,003),
the agent type is its `"agentType"`, and the calls are the
`"type":"tool_use","id":"...","name":"<tool>"` records of the `.jsonl`
beside it, counted per name. The pattern is not blind: it counts 24,169
`Bash` and 70 `Grep` calls for `feature-developer`, and 6 `Glob` calls for
`lead-po`. It was taken on 2026-12-08 at main `4986995`. A dispatch made
after that is not in it; RED need not re-measure, and GATES re-reads the
two zeros once (DV-2) because the cut rests on them.

Read again at PLANNED, 2026-12-09, with DV-2's command, over the
transcripts written since 2026-12-08: `feature-developer` 24 transcripts,
`test-developer` 27, and 0 `Glob` and 0 `TodoWrite` calls in either. The
pattern still counts: 20 and 6 `Grep` calls, 770 and 1,663 `Bash`.

**C-3. The guard.** It extends `tools_problems` in
`.claude/tests/dispatch.test.sh` (HARNESS-133 C-4), in its shape and
precedence. On `e350d64` the function is at line 3267, its per-file body
`t_file` at 3217, and the planned-seven row at 3235 to 3237. `T_SEVEN` is
line 3165, `T_FEAT_LINE` 3167, `T_TEST_LINE` 3168 and `T_MUT_LINE` 3169 (the
same lines as on `4986995`). `T_FEAT_LINE` and `T_TEST_LINE`, which
HARNESS-133 read out as "the three lines this story must leave unchanged",
take the new value; `T_MUT_LINE` and `T_SEVEN` keep theirs. Two reasons are
added, byte for byte:

- `its tools are not the planned six`, for the two developer files, compared
  as the whole line;
- `its body names a tool it does not declare`, for the two developer files,
  when a body line holds `` `Glob` `` or `` `TodoWrite` `` as a code span.
  The body rows come after the tools rows, as HARNESS-133's do.

Pinned so that each control is exactly one line:

- *The six row* sits where the seven row does: only when the file has
  exactly one non-empty `tools:` line, after the MCP and dispatch rows,
  independent of both, at most once per file. A developer file with no
  `tools:` line, more than one, or an empty one gives HARNESS-133's line and
  not also the six line.
- *The two developer files* are the paths
  `.claude/agents/feature-developer.md` and
  `.claude/agents/test-developer.md`, compared whole, as `LEADPO` and
  `T_LEADDES` are.
- *The body* is every line after the frontmatter's closing `---`
  (`t_frontmatter`'s `TB`); the `description:` line is not body. *A code
  span* is the literal bytes `` `Glob` `` or `` `TodoWrite` `` anywhere in
  one line, backticks included: `` `Globs` `` and a bare Glob are not it.
- *The body row* is printed at most once per file, however many lines or
  which of the two words, and does not depend on the `tools:` line: a
  fixture with the eight-tool line and a body naming `` `Glob` `` gives the
  six line, then the body line.
- *AC-1's control* is a fixture: the compliant fixture (`t_case`) with one
  developer file's line set to the eight-tool line, written out in the
  suite. Not `git show e350d64:...`, which a shallow CI clone cannot
  answer.
- *The compliant fixture* (`write_t_plain`, line 3342) gives the developer
  files a body with no code span, so it stays silent once the constants
  change.

A changed value is not a removed assertion: every HARNESS-133 assertion
stays, and the two that pinned the old developer lines pin the new ones.

**C-4. Oracle partition.** AC-1 to AC-4 are **mechanical**: pin the lines
and reasons exactly. The measurement in C-2 is **settled**: read it out.
In RED, against the unchanged agent files, three assertions are red: the
guard over `REPO_ROOT` (line 3383) and the two developer `tools_line` pins
(line 3386). The fixture assertions pass in RED, as HARNESS-133's did: the
guard lives in the suite and a fixture does not read the real files. Each
is a control, the compliant fixture one regression away with a non-empty
line expected, so none can pass by asserting nothing. RED's handoff lists
them with the count.

**C-5. Readers of each changed value** (`git grep` over the whole tree at
`e350d64`, 2026-12-09, for `TodoWrite`, the word `Glob`, `T_FEAT_LINE`,
`T_TEST_LINE`, `tools_problems`, `T_R_SEVEN`, `planned seven`, a
frontmatter `tools:` line, and the two file names). **RED's handoff must
state that this list was checked against the tree, and name any reader it
found that is not here.**

*The two `tools:` lines (C-1).* Read by:

- `.claude/tests/dispatch.test.sh`, `tools_problems` and `tools_line`
  (lines 3267 and 3282): the only code that reads an agent's `tools:` line.
- The client, when it dispatches the agent. Not in the tree.
- Nothing in `scripts/`, `.claude/hooks/`, `.claude/commands/`,
  `.claude/skills/`, `.claude/harness/`, `CLAUDE.md`, `README.md` or
  `docs/wiki/` (the audit apart) names `TodoWrite`, or `Glob` as an agent's
  tool. The other `Glob` hits are `allowed-tools:` lines of commands
  (`setup-environment.md:3`, and their copies in `procedure.test.sh` and
  `attest.test.sh`) and `settings.json:21`: a different field, not changed.
- `attest.test.sh` (`FD`, `TD`, lines 832 and 833), `briefs.test.sh` and
  `run-queue.test.sh` read the two files' **bodies**, never the frontmatter
  `tools:` line; none carries a fixture of it. They are selected by
  `selftest.sh --changed` because they name the files, and must stay green
  unchanged.

*`T_FEAT_LINE` and `T_TEST_LINE` (lines 3167 and 3168).* Every use, all in
`dispatch.test.sh`:

| Line | Use | After the value changes |
|---|---|---|
| 3363, 3365 | the compliant fixture's two developer files (`write_t_plain`) | the fixture carries the six, and stays compliant |
| 3386 | the real-tree byte-for-byte pins (`tools_line`), one per file | pin the six: red in RED, green after GREEN |
| 3414 | the "no `tools:` line" loop's fixture | unchanged result, `declares no tools` and no second line |

The comment on line 3166, "the three lines this story must leave unchanged",
stops being true of two of them: RED rewrites it. The label of the real-tree
assertion on line 3383 names only the planned seven: RED may extend it, and
a changed label is not a changed assertion.

*`tools_problems`' output.* Called only inside `dispatch.test.sh` (lines
3384 to 3571, every HARNESS-133 assertion). Two of them hand it a developer
fixture today, both through the constants above. `floors.conf:1484` names it
in a comment. No other suite, script or document calls it or matches its
reasons. Line 3407's fixture puts `TodoWrite` on `mutation-tester`, which
has no planned line, so it stays silent.

*Records, not readers.* `docs/backlog/stories/HARNESS-133.md` (its C-1 table
says the two developer lines are "unchanged") and the audit are history and
are not edited.

**C-6. The floor and the release.** `dispatch` is `312` in
`.claude/tests/floors.conf` (line 46) and in the table in
`.claude/tests/floors.test.sh` (line 148). RED raises both to the executed
count it measures, in the RED commit, with a comment block in `floors.conf`
in the shape of HARNESS-170's. `.claude/harness/VERSION` is
`172 (2026-12-10)` on `e350d64`; this story takes the next free number at
GATES, `173` unless another story lands first, with the real date.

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

Predicted: `dispatch` ends with exactly 2 failed, the guard over the real
tree and `test-developer.md`'s byte-for-byte pin, and no other. RED's
handoff confirms that count or corrects it with the reason. Re-checked at
PLANNED on `e350d64`: `mutate.sh` and `selftest.sh dispatch` take these
arguments, and the file is LF, so the `$` anchor matches.

Paste the failing assertions and `mutate.sh`'s restore line here.

**Result (GATES, 2026-12-10): caught, as RED predicted** (2 red,
`341 passed, 2 failed`; predicted 2, the same two):

```
=== mutate: .claude/agents/test-developer.md (1 line(s) changed by s/^tools: Read, Grep, Write, Edit, Bash, Skill$/tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite/) ===
  4 - tools: Read, Grep, Write, Edit, Bash, Skill
  4 + tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite
    FAIL HARNESS-133 AC-1, AC-2, AC-3: tools_problems over the real tree prints nothing: ...
         actual:   .claude/agents/test-developer.md: its tools are not the planned six
    FAIL HARNESS-133 AC-2 / C-1, HARNESS-151 AC-1 / AC-3: test-developer.md's frontmatter carries exactly one tools line, byte for byte `tools: Read, Grep, Write, Edit, Bash, Skill`
         actual:   tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite
dispatch: 341 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-151/.claude/state/mutations/.claude_agents_test-developer.md.20261210T032120Z.1534.bak) ===
  4: tools: Read, Grep, Write, Edit, Bash, Skill
```

**DV-2. The two zeros, read again before the PR.** The cut is right only
while no developer dispatch has called either tool, and this story's own RED
and GREEN dispatches run on the old line. Count `Glob` and `TodoWrite`
calls in the `feature-developer` and `test-developer` transcripts written
since 2026-12-08, with C-2's method. Both **must** be 0. If either is not,
stop and return it to the orchestrator: a tool that was used stays, and that
is an `## Amendments` question. RED cannot run this: the dispatches it
counts have not happened yet. **Owner: GATES**, run by the orchestrator: it
reads the user's transcript directory, outside the repository, and writes
nothing. The command, which ran in 21 s at PLANNED and gave the counts in
C-2:

```bash
cd /c/Users/ryanc/.claude/projects && find . -path '*/subagents/*.meta.json' -newermt 2026-12-08 | while IFS= read -r m; do
  t=$(grep -o '"agentType":"[^"]*"' "$m" | head -1 | cut -d'"' -f4); j="${m%.meta.json}.jsonl"; [ -f "$j" ] || continue
  grep -o '"type":"tool_use","id":"[^"]*","name":"[^"]*"' "$j" | sed 's/.*"name":"//; s/"$//' | sed "s|^|$t |"
done | sort | uniq -c | grep -E ' (feature-developer|test-developer) '
```

It prints one line per agent and tool that was called. The reading is
right when it shows `Bash` and `Grep` lines for both agents (the pattern
counts) and no `Glob` or `TodoWrite` line for either. Paste its output
here.

**Result (GATES, 2026-12-10): both zeros hold.** Run by the orchestrator
with the command above, over every subagent transcript written since
2026-12-08 (this story's own RED and GREEN dispatches included). No `Glob`
or `TodoWrite` line for either agent; the `Bash` and `Grep` lines show the
pattern counts:

```
    834 feature-developer Bash
    258 feature-developer Edit
     20 feature-developer Grep
    148 feature-developer Read
      4 feature-developer Skill
     27 feature-developer SubagentHandback
     12 feature-developer Write
   1781 test-developer Bash
    333 test-developer Edit
      6 test-developer Grep
    156 test-developer Read
     58 test-developer Skill
     33 test-developer SubagentHandback
     26 test-developer Write
```

`SubagentHandback` is the client's own hand-back call, which no `tools:`
line declares.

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
- PLANNED re-read (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Dispatched from `/advance-story HARNESS-151`; no override.
- RED (2026-12-10): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override.
- GREEN (2026-12-10): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override.
- DIFF-REVIEW round 1 (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`). No override.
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

Level: the `dispatch` harness suite (`.claude/tests/dispatch.test.sh`), the
one place an agent's `tools:` line is read. `tools_problems` (HARNESS-133) is
extended in its shape and precedence per Contract C-3; every criterion is
mechanical (C-4), so each assertion is an exact string compare. C-2's
measurement is settled and was read out, not re-taken.

Guard changes (test code, in the suite):

- constants `T_FEATDEV`, `T_TESTDEV` (the two paths, compared whole),
  `T_SIX='tools: Read, Grep, Write, Edit, Bash, Skill'`, `T_EIGHT` (the
  e350d64 line, written out), `T_R_SIX='its tools are not the planned six'`,
  `T_R_BODY='its body names a tool it does not declare'`;
- `T_FEAT_LINE` and `T_TEST_LINE` now take `$T_SIX`; `T_MUT_LINE` and
  `T_SEVEN` unchanged. The stale "three lines this story must leave
  unchanged" comment is rewritten;
- in `t_file`: the six row sits right after the seven row, inside the
  exactly-one-non-empty-line branch, after the MCP and dispatch rows; the body
  row follows the tools rows, outside that branch, scanning lines from
  `t_frontmatter`'s `TB` for the literal `` `Glob` `` or `` `TodoWrite` ``,
  printing once and breaking;
- the real-tree guard's label (line 3420 now) gains a HARNESS-151 clause; the
  `tools_line` pins' label names HARNESS-151 AC-1 / AC-3. No assertion
  removed.

New assertions, 31, all against fixtures built from HARNESS-133's compliant
fixture (`t_case`) through a new writer `t_dev <name> <tools-line> [<body>]`:

| # | Describe / case | Expected | AC |
|---|---|---|---|
| 2 | each developer file carrying `T_EIGHT` | `<path>: its tools are not the planned six` | AC-1 control |
| 1 | both developer files carrying `T_EIGHT` | the two six lines, feature- then test- | AC-1 control |
| 2x4 | per developer file: six + `, TodoWrite`; `Glob` after `Grep`; another order; trailing space | the one six line | AC-2 |
| 2x2 | per developer file: six + `mcp__x__y`; six + `Agent` | the MCP (resp. dispatch) line, then the six line, no third | AC-2 |
| 2x2 | per developer file: two `tools:` lines; an empty `tools:` | HARNESS-133's `declares tools more than once` / `declares an empty tools list` only | C-3 precedence |
| 2 | lead-po, lead-designer with `Glob` removed (their line set to the six) | `<path>: its tools are not the planned seven` | AC-3 control |
| 1 | mutation-tester carrying `T_EIGHT` | silent | AC-3 (six row is the developers' alone) |
| 1 | mutation-tester body naming `` `Glob` `` | silent | AC-3 (body row is the developers' alone) |
| 2 | each developer body "list the files with `` `Glob` ``" | `<path>: its body names a tool it does not declare` | AC-4 control |
| 1 | test-developer body naming `` `TodoWrite` `` | the one body line | AC-4 |
| 1 | feature-developer body naming both, three lines | the body line once | C-3 |
| 1 | bare Glob/TodoWrite, `` `Globs` ``, `` `TodoWrites` ``, `` ` Glob` ``, `` `Glob ` ``, unmatched backticks, a body `tools: Read, Glob, TodoWrite` | silent | C-3 (what a code span is) |
| 1 | the `description:` line naming `` `Glob` `` and `` `TodoWrite` `` | silent | C-3 (frontmatter is not body) |
| 1 | `T_EIGHT` plus a body naming `` `Glob` `` | the six line, then the body line | C-3 |
| 1 | no `tools:` line plus a body naming `` `TodoWrite` `` | `declares no tools`, then the body line | C-3 (body row independent) |

Real-tree assertions (existing, values changed by C-3): the guard over
`REPO_ROOT`, and the `tools_line` pins for feature-developer and
test-developer, now pinning `T_SIX`. These three are red in RED; nothing else.

## Handoff: RED -> GREEN

**Resolved model:** this RED ran on `claude-opus-5-5` (Opus 5.5), the
`test-developer` definition's declared `opus`; no override.

**Command:** `bash scripts/selftest.sh dispatch`

**Attested runs (this tree):**

- `bash scripts/attest.sh -- bash scripts/selftest.sh dispatch` ->
  `last:     1 of 1 harness suite(s) FAILED.`, exit 1, tree
  `979f52871266aec8461d694aeb8a49429aeec2a2`, log
  `.claude/state/attest-logs/20261210T012835Z.24686.log`
- `bash scripts/attest.sh -- bash scripts/gates.sh --fast` ->
  `last:     All required gates passed (0 ran, 5 unconfigured, 0 known).`,
  exit 0, log `.claude/state/attest-logs/20261210T012918Z.27678.log`. Every
  gate in this repository's `project.conf` is unconfigured (Context), so the
  shape is as expected: nothing ran, the artifact is judged by the suite.
- `bash scripts/selftest.sh floors` (unattested): `1 harness suite(s) passed.`
  (9 of 9).

**Failure output, verbatim from the log** (the long first label truncated by
the reporter at its own width, as printed):

```
    FAIL HARNESS-133 AC-1, AC-2, AC-3: tools_problems over the real tree prints nothing: every .claude/agents/*.md declares exactly one non-empty frontmatter `tools:` line with no `*`, `mcp__`, `Agent` or `Task` entry; lead-po.md and lead-designer.md declare `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`; lead-designer's ## Reviewing says `no browser tool of your own` and not `If a browser tool is available`; lead-po.md says `You cannot dispatch an agent` above ## You write; and (HARNESS-151 AC-1, AC-4) feature-developer.md and test-developer.md declare `tools: Read, Grep, Write, Edit, Ba
         expected: 
         actual:   .claude/agents/feature-developer.md: its tools are not the planned six
         .claude/agents/test-developer.md: its tools are not the planned six
    FAIL HARNESS-133 AC-2 / C-1, HARNESS-151 AC-1 / AC-3: feature-developer.md's frontmatter carries exactly one tools line, byte for byte `tools: Read, Grep, Write, Edit, Bash, Skill`
         expected: tools: Read, Grep, Write, Edit, Bash, Skill
         actual:   tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite
    FAIL HARNESS-133 AC-2 / C-1, HARNESS-151 AC-1 / AC-3: test-developer.md's frontmatter carries exactly one tools line, byte for byte `tools: Read, Grep, Write, Edit, Bash, Skill`
         expected: tools: Read, Grep, Write, Edit, Bash, Skill
         actual:   tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite
dispatch: 340 passed, 3 failed
FAIL dispatch  did 340 units of work, below the floor of 343 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
```

It is the right failure: exactly the three assertions C-4 names (the guard
over `REPO_ROOT`, and the two developer `tools_line` pins), each red with the
real e350d64 line, and the guard's output is exactly the two six lines - no
body line, because neither real body names either tool. The floor line is
the expected consequence of raising the floor to the executed count (the
floor counts passes); it clears when the three go green. C-4's line numbers
moved with the edit (the guard is now at line 3420, the pins loop at 3423);
the mechanism holds.

**What GREEN must change: exactly C-1's two lines, nothing else.**

| File | Line 4 today | Line 4 after |
|---|---|---|
| `.claude/agents/feature-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` | `tools: Read, Grep, Write, Edit, Bash, Skill` |
| `.claude/agents/test-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` | `tools: Read, Grep, Write, Edit, Bash, Skill` |

No trailing space, LF. No body edit is needed: neither body holds a
`` `Glob` `` or `` `TodoWrite` `` code span today (checked with `grep`).

**Simulated GREEN.** On a scratch copy outside both checkouts
(`git ls-files -co --exclude-standard` of this worktree, fresh `git init` in
the scratch directory, removed afterwards), C-1 applied with `sed` to the two
copies: `dispatch: 343 passed, 0 failed`, `assertion floors: all 1 suite(s)
met their declared floor (343 assertions executed, 312 declared)` (that copy
was taken before the floor was raised; 343 meets 343 too).

**Export shape pinned.** A harness suite, no module import. What the suite
pins of the product: line 4 of the two files, byte for byte, and that each
has exactly one frontmatter `tools:` line; that neither body line holds
`` `Glob` `` or `` `TodoWrite` ``. Not constrained: anything else in either
file (the other HARNESS suites that read their bodies stay as they are).

**Files touched (all staged):**

- `.claude/tests/dispatch.test.sh` - the guard extension and 31 assertions;
- `.claude/tests/floors.conf` - `dispatch` 312 -> 343, with a HARNESS-151
  comment block at the end in HARNESS-170's shape;
- `.claude/tests/floors.test.sh` - the hand-copied table, `dispatch 343`;
- `docs/backlog/stories/HARNESS-151.md` - this section and `## Test plan`.

Not touched: `.claude/harness/VERSION` (GATES bumps it), the agent files
(frozen in RED).

**Assertion count.** 31 new, none removed: 312 -> 343 executed. In RED 340
pass, 3 fail.

**Assertions that pass on arrival, and what earns them.** All 31 new ones
pass in RED, as HARNESS-133's did (C-4): the guard lives in the suite and no
fixture reads the real files. 27 of them expect a non-empty line, so a guard
that asserted nothing would fail them. The 4 silent ones, and the once-only
rule, were each earned by a mutation of the guard on the scratch copy (the
guard is test code; the real files were never touched), one run each. M1
turned the body pattern `` *'`Glob`'* | *'`TodoWrite`'* `` into
`*Glob* | *TodoWrite*`; M2 started every `for ((i = TB; ...` loop at 0; M3
made the body row's file check `if true`; M5 dropped its `break`. The
headings are the probe script's own echoes:

```
=== M1 span -> bare word
    FAIL HARNESS-151 C-3: a bare word, `Globs`, a span with a space inside, an unmatched backtick and a column-0 body `tools:` line are not a code span: silent
dispatch: 342 passed, 1 failed
=== M2 body from line 0 (all such loops)
    FAIL HARNESS-133 AC-3: `You cannot dispatch an agent` in the frontmatter is not the body: the one line
    FAIL HARNESS-151 C-3: the `description:` line is frontmatter, not body: a code span there is silent
dispatch: 341 passed, 2 failed
=== M3 body row on every file
    FAIL HARNESS-151 AC-3: mutation-tester.md, which keeps `Glob`, may name it in its body: silent
dispatch: 342 passed, 1 failed
=== M5 body row printed per line, not once
    FAIL HARNESS-151 C-3: a body naming both tools on three lines gives the one line once
dispatch: 342 passed, 1 failed
```

M4, the six row applied to every file, turned 69
assertions red including `HARNESS-151 AC-3: mutation-tester.md carrying the
e350d64 developer line is not judged against the six: silent`: it earns that
one, not narrowly.

**Control values** (exact strings; every one measured in RED, since the guard
is in the suite and the fixtures ran - these are not claims awaiting GREEN):

| Control | Expected | Measured in RED |
|---|---|---|
| AC-1: feature-developer.md with `T_EIGHT` | `.claude/agents/feature-developer.md: its tools are not the planned six` | pass |
| AC-1: test-developer.md with `T_EIGHT` | `.claude/agents/test-developer.md: its tools are not the planned six` | pass |
| AC-1: the real tree (RED) | the same two lines, nothing else | exactly those two (the red guard above) |
| AC-2: each of four variants, per file | one six line | pass (8) |
| AC-2: + `mcp__x__y` / + `Agent`, per file | MCP / dispatch line, then the six line; 2 lines | pass (4) |
| AC-3: lead-po with `Glob` removed | `.claude/agents/lead-po.md: its tools are not the planned seven` | pass |
| AC-3: lead-designer with `Glob` removed | `.claude/agents/lead-designer.md: its tools are not the planned seven` | pass |
| AC-4: each body "list the files with `` `Glob` ``" | `<path>: its body names a tool it does not declare` | pass (2) |
| DV-1 (GATES), predicted | 2 failed: the `REPO_ROOT` guard (actual `.claude/agents/test-developer.md: its tools are not the planned six`) and test-developer.md's `tools_line` pin | 2 failed, those two, on the scratch copy (below) |

**Deferred verifications.**

- **DV-1 - declined, GATES owns it.** I cannot run it here: in RED the real
  file still holds the eight-tool line, so the assertion is already red and
  the mutation would change nothing. Predicted count, confirmed on the
  scratch copy with C-1 applied and test-developer.md's line put back
  (`sed` on the copy, restored): `dispatch: 341 passed, 2 failed` - exactly
  the guard over the real tree (actual: one line,
  `.claude/agents/test-developer.md: its tools are not the planned six`) and
  `HARNESS-133 AC-2 / C-1, HARNESS-151 AC-1 / AC-3: test-developer.md's
  frontmatter carries exactly one tools line, byte for byte ...` (actual: the
  eight-tool line). No other suite assertion reads that line. That run is
  evidence of the prediction only; DV-1 itself is GATES', with `mutate.sh`
  on the real file.
- **DV-2 - declined, GATES owns it** (run by the orchestrator). I cannot run
  it here: the dispatches it counts, this RED's included, are not all made
  yet. Not re-measured in RED: C-2 is settled.

**C-5 checked against the tree** (`git grep` at this worktree's HEAD,
6852897, for `TodoWrite`, the word `Glob`, `T_FEAT_LINE`, `T_TEST_LINE`,
`tools_problems`, `T_R_SEVEN`, `planned seven`, column-0 `tools:` lines, and
the two file names). The list holds. Readers found that it does not name,
none affected:

- `.claude/commands/advance-story.md:5` and `.claude/commands/complete-story.md:5`
  carry `Glob` in their `allowed-tools:` lines (C-5 names only
  `setup-environment.md:3` and "lines of commands"); a different field, not
  changed. `procedure.test.sh:1717` and `:2210` are copies of those lines.
- `.claude/tests/plan.test.sh:2313` has the word `Glob` in a comment ("Glob
  order"), unrelated.
- `dispatch.test.sh` line 76, `FEATDEV`, reads feature-developer.md's body
  (`## Run and report`), not its frontmatter.
- `floors.conf:642` names feature-developer.md in a comment.

**Discovered.** Nothing that changes the approach. Line numbers in C-3/C-4
shifted by the edit (`t_file` 3240, `tools_problems` 3304, `write_t_plain`
3379, the real-tree guard 3420, the pins loop 3423); the mechanism is as
named.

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

## Diff review

### Round 1 (2026-12-10)

Dispatch: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`), no override. It ran beside the attested
`--changed` run on `ac862d5` and changed no file. Report, pasted whole:

**What this change does:** It removes `Glob` and `TodoWrite` from the `tools:` line of the two developer agents (`feature-developer.md`, `test-developer.md`), so those two tool definitions are no longer sent on every developer dispatch. It extends the existing tools guard in `.claude/tests/dispatch.test.sh` (`tools_problems`) to pin the new six-tool line byte for byte and to refuse a developer body that names either dropped tool in backticks. The dispatch floor goes 312 to 343, the release to 173, and the audit records the user's approval of item 10's second sentence.

**What I checked:** No findings.

- **The diff against `origin/main` (`e350d64`).** The two agent files change on line 4 only. The six row sits inside the "exactly one non-empty `tools:` line" branch, after the MCP and dispatch rows, as the planned-seven row does. The body row sits outside that branch.
- **The suite at HEAD.** In a `git archive HEAD` export outside both trees, `bash scripts/selftest.sh dispatch` gave `dispatch: 343 passed, 0 failed` and met the floor.
- **The assertion count.** The new assertions are 3 + 16 + 4 + 8 = 31, which matches the floor change in both `floors.conf` and `floors.test.sh`.
- **My own probe, on inputs the suite does not use.** In the export I rewrote `feature-developer.md` with CRLF line endings and appended a fenced block holding `` `Glob` ``. I appended to `test-developer.md` a line with a bare "Glob tool", `` `Glob(pattern)` `` and a bare TodoWrite.
  - The real-tree assertion gave exactly one line: `.claude/agents/feature-developer.md: its body names a tool it does not declare`.
  - So CRLF does not trip the six-line compare, because `load` strips the `\r`.
  - A code span inside a fence is caught.
  - Bare words and `` `Glob(pattern)` `` are silent, which is what AC-4 and C-3 define.
- **Instructions a developer agent could still receive.** I grepped `Glob`, `glob` and `TodoWrite` over `.claude/agents`, `.claude/skills`, `.claude/commands`, `procedure.md`, `rules.md`, `CLAUDE.md`, `README.md`, `scripts`, `.claude/hooks` and `docs/wiki` (audits apart).
  - As a tool name, the only hits are the three other agents' `tools:` lines, `setup-environment.md`'s `allowed-tools:` and `settings.json:21`.
  - Every lowercase "glob" in the skills means a file pattern, not the tool.
  - No skill, command or procedure tells a developer to call either tool, so narrowing the guard to the two bodies leaves no dead end today.
- **C-5's readers list.** Nothing outside `dispatch.test.sh` reads an agent's `tools:` line or matches the guard's reasons. The only other mention of "planned six" is the `floors.conf` comment.
- **Precedence for odd files.** A developer file with no `tools:` line, two, or an empty one gives HARNESS-133's line and not the six line; the body row is still judged. Each case is pinned by a fixture.

Two things I noticed that are not findings:

- **The audit file is outside the story's declaration.** `docs/wiki/audits/runtime-cut-2-2026-12-08.md` is in the diff but not on the Contract's `**Writes:**` line or in `touches:`. `plan.sh conflicts` therefore cannot see a second story from the same audit group editing the same approval line.
- **A stale comment, not from this diff.** The header of `t_frontmatter` says `TB` is "n when there is no closing `---`"; the code sets 0. In a developer file with an unclosed frontmatter the body scan would read the `description:` line too. No fixture or real file is in that state.

Not checked: the consumers' own agent files. A consumer that has customised a developer `tools:` line will fail `dispatch` in its CI after refreshing to 173, as it already would for a customised `lead-po` line under HARNESS-133. HARNESS-171 in the main checkout also names release 173; the story's Notes say the second to reach GATES renumbers.

Verdict: Ship.

**Orchestrator, round 1.** No finding. The first note is taken: the audit
file is added to `touches:` and the Contract's `**Writes:**` line, after the
self-test exited (both are story text, no harness path). The stale
`t_frontmatter` comment predates this story and is left to a later one.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-10T03:23:20Z
    commit: 00691a2 (working tree had uncommitted changes)
    tree:   b0d82617c8e4eef6f6ca772226a0929031e3f7df
    result: pass (0 ran, 7 unconfigured, 0 known)

    UNCONFIGURED format
    UNCONFIGURED lint
    UNCONFIGURED typecheck
    UNCONFIGURED unit
    UNCONFIGURED coverage
    UNCONFIGURED integration
    UNCONFIGURED build
    ON REQUEST   mutation (not run: per-story cost the user declined (HARNESS-015); run it with /audit-mutations; bash scripts/gates.sh --gate mutation)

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

- **Open before RED, for the user (2026-12-09):** the audit's approval line
  on `e350d64` records items 6 and 7 and says the other items are still
  proposed. Item 10's second sentence, which is this story, has no recorded
  approval. The planning dispatch did not write one. Once the user answers,
  the orchestrator records it in the audit as items 6 and 7 are recorded.
- Re-read at PLANNED on `e350d64` (release 172), 2026-12-09. Changed: AC-1's
  control names `e350d64` instead of `4986995` (the two lines are the same
  on both); AC-4 says what "names as a tool to use" is read as, a code
  span, which Contract C-3 already said; C-3 gained its pins, C-4 the RED
  expectation, C-5 the readers, C-6 the floor and release; DV-1 gained its
  predicted count and DV-2 its command. HARNESS-147 to 150, which the
  frontmatter says to run first, are DONE.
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
- RED verified by the orchestrator with `attest.sh check` (both `fresh`, not
  re-run). `selftest.sh dispatch`: exit 1, `dispatch: 340 passed, 3 failed`.
  The three are the ones C-4 names: the real-tree guard (actual
  `.claude/agents/feature-developer.md: its tools are not the planned six`) and
  the two developer `tools_line` pins (actual the eight-tool line).
  `gates.sh --fast`: exit 0, `All required gates passed (0 ran, 5
  unconfigured, 0 known)`. The five removed lines in `dispatch.test.sh` are
  the stale comment, the two constants C-3 changes, and two labels extended;
  no assertion removed.
- GREEN verified by the orchestrator with `attest.sh check` (both `fresh`,
  tree `74efe5e`, not re-run): `selftest.sh dispatch` exit 0, `dispatch: 343
  passed, 0 failed`; `gates.sh` exit 0, every gate unconfigured. The diff is
  C-1's two lines and nothing else; no test file in it. Unattested by the
  developer: `attest` 260/0, `briefs` 31/0.
- GATES (2026-12-10): DV-1 caught exactly the two assertions RED predicted;
  DV-2's two zeros hold over every developer transcript since 2026-12-08.
  Release 173 (main is at 172). HARNESS-171, planned in the main checkout,
  also names 173 and takes the next free number when it reaches GATES.
- GATES → REVIEW (2026-12-10): `--floors` named `dispatch` and `floors`; run
  on their own, one after another: `dispatch` - `1 harness suite(s)
  passed.`; `floors` - `1 harness suite(s) passed.`
- Self-test at GATES → REVIEW (2026-12-10), log
  `attest-logs/20261210T032635Z.757.log`:

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     ee89d0e8f4a7e15feab947eb792f8ec9b4747173
      exit:     0
      duration: 288s
      last:     11 harness suite(s) passed.

  Header: `selftest: --changed — 11 of 38 suite(s) selected`. Diff review
  round 1: `Verdict: Ship.`
- DONE (2026-12-10): merged as #247 (`36b0cf0`). CI on the PR, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48465197029: `gates` 2 m 24 s, `38 harness suite(s) passed.`, `dispatch: 343 passed, 0 failed`, floors `10704 assertions executed, 10638 declared`; `boundaries` (run 48465197041) 8 s, passed. Closed from the story's worktree switched to `main`, because the main checkout holds HARNESS-171's branch mid-RED.
