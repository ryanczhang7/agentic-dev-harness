---
id: HARNESS-133
title: Lead PO and Lead Designer declare their tools
slug: lead-po-and-lead-designer-declare-their
epic: 
type: chore
status: done
phase: DONE
branch: story/HARNESS-133-lead-po-and-lead-designer-declare-their
depends_on: []      # none. It shares .claude/agents/lead-po.md with HARNESS-134 and HARNESS-135: a collision, which touches: declares, not an ordering
touches: [.claude/agents/lead-po.md, .claude/agents/lead-designer.md, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the dispatch suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, finding **CY-5**, decided
item 10: `lead-po` and `lead-designer` get an explicit `tools:` line. The
decision is settled and this story implements it. The audit's numbers are not
settled; the ones this story depends on were measured again at PLANNED
(2026-11-25, main at `d495ae7`, release 142) and are in the Contract's
baseline block.

`.claude/agents/lead-po.md` and `.claude/agents/lead-designer.md` have no
`tools:` line in their frontmatter, so a dispatch of either inherits every
tool the dispatching session has. The other three definitions declare a list.
Measured over every subagent transcript since 2026-11-01 in the harness and
its consuming projects: the first turn of a `lead-po` dispatch is 66.5 k
tokens at the median (313 dispatches) and of a `lead-designer` 60.9 k (11),
against 31.8 k for `feature-developer` (525) and 33.9 k for `test-developer`
(290). The planner that wrote this story was itself a `lead-po` dispatch and
was handed 43 callable tools, 31 of them MCP tools (a browser pane, a
document connector, session controls), plus a list of deferred ones.

The roles do not use what they inherit. In those 313 `lead-po` dispatches the
tools called were `Bash`, `Edit`, `Write`, `Read`, `Skill`, `Grep`, `Glob`,
the runtime's own hand-back tool, and four others, each of which the Contract
answers: `Agent` (17 calls), `Monitor` (24), `TaskStop` (10) and a
session-plan tool (8). No web tool and no question-asking tool was called by
either role.

This is a `chore` and it takes the ordinary path, PLANNED, RED, GREEN, GATES,
REVIEW: a suite assertion is written first and fails on the two definitions
that declare nothing. It does not use SCAFFOLD.

**The gate that fails if this story breaks:** every gate in this repository's
`project.conf` is unconfigured. The artifact is judged by
`bash scripts/selftest.sh dispatch`, which CI runs with every other suite on
the PR.

## Acceptance criteria

- **AC-1** — Given the agent definitions under `.claude/agents/`, when each
  file's frontmatter (the lines between the first two `---` lines) is read,
  then every definition has exactly one line beginning `tools:`, with at
  least one entry, and no entry is `*`, begins `mcp__`, or is `Agent` or
  `Task`. *Controls (a fixture, one regression at a time, each reported with
  exactly one line):* a definition with no `tools:` line; one whose only
  `tools:` line is in the body, below the frontmatter; one with
  `tools: Read, mcp__x__y`; one with `tools: Read, Agent`; one with an empty
  `tools:` line.
- **AC-2** — Given `.claude/agents/lead-po.md` and
  `.claude/agents/lead-designer.md`, when their frontmatter is read, then each
  carries the line `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`,
  byte for byte: seven entries where a dispatch carries 43 tools today. The
  `tools:` lines of `feature-developer.md`, `test-developer.md` and
  `mutation-tester.md` are unchanged byte for byte (Contract C-1 holds all
  five). *Control:* the two files as they are on `main` at `d495ae7` are each
  reported with exactly one line.
- **AC-3** — Given the same two files, when their bodies are read, then
  `lead-designer.md`'s `## Reviewing` section says `no browser tool of your
  own` and no longer says `If a browser tool is available`, and `lead-po.md`
  says `You cannot dispatch an agent` above its `## You write` heading.
  *Control:* a fixture holding today's `## Reviewing` sentence is reported
  with exactly one line; so is a `lead-po.md` whose only `You cannot dispatch
  an agent` is below `## You write`.

Every criterion is structural: the sites are frontmatter and prose that the
runtime reads, not code a suite can execute. The suite pins that the
declaration is there; DV-2 is the one observation of what a dispatch then
carries.

## Contract

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `.claude/agents/lead-po.md`, `.claude/agents/lead-designer.md`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

*Amended in RED:* `.claude/tests/selftest.test.sh` replaced by
`.claude/tests/floors.test.sh`. HARNESS-131 moved the hand-copied floor table
out of `selftest.test.sh` (it now carries no `dispatch` count:
`grep -n 205 .claude/tests/selftest.test.sh` finds none) into
`floors.test.sh`'s `COUNTS` block, which is the mirror that fails when the two
disagree. Both written in RED; see C-7.

**C-1. The five lines (settled, read out).**

| File | `tools:` line after this story |
|---|---|
| `.claude/agents/feature-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` (unchanged) |
| `.claude/agents/test-developer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill, TodoWrite` (unchanged) |
| `.claude/agents/mutation-tester.md` | `tools: Read, Grep, Glob, Bash, Write, Skill` (unchanged) |
| `.claude/agents/lead-po.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill` (new) |
| `.claude/agents/lead-designer.md` | `tools: Read, Grep, Glob, Write, Edit, Bash, Skill` (new) |

The new line goes directly above `model:` in each file, where the three
existing definitions have it. `name:`, `description:` and `model:` are not
changed: `plan.test.sh:183-190` reads each agent's `model:` from the
frontmatter by key, not by line number, so an added line does not move it.

**C-2. Why these seven and not the four others the role was seen calling
(PO decisions, each returned to the user before RED).**

1. *No `Agent`.* 16 of the 17 `Agent` calls were a `lead-po` subagent that
   had been handed a whole story loop and dispatched the developers itself,
   in one consuming project. The definition's own description forbids that
   ("do not hand their whole orchestration to a lead-po subagent"), and
   `## When you are dispatched inside a story` says "you dispatch no agent".
   The seventeenth was a planner asking the Lead Designer for design notes.
   Without the tool the planner returns that need in its report and the
   session dispatches the designer; C-3 puts the sentence in the file.
2. *No `Monitor`, no `TaskStop`.* They were loaded on demand to wait on a
   background command, in 34 of 313 dispatches. The developer agents have
   neither and called neither in 815 dispatches: a long command run with the
   Bash tool's `run_in_background` reports back when it exits.
3. *No web tool, no question-asking tool.* Neither role called one. A
   subagent cannot put a question to the user in any case; `create-product.md`
   already says the interview runs in the main conversation when that is what
   it takes, and `/plan-product` heads `stack.md` "Unverified" for the
   bootstrap story to check.
4. *No `TodoWrite`.* The two developer lists carry it; it was called 0 times
   in those 815 dispatches. Removing it there is out of scope; adding it here
   has nothing behind it.
5. *The hand-back tool is not listed.* The runtime adds its own: the three
   definitions that already declare a list handed back 834 times without
   naming it.
6. *No browser tool for the designer.* `lead-designer.md` says "If a browser
   tool is available, drive the real screen". With a declared list none is,
   and a browser tool's name differs per host, so it cannot be listed. In the
   11 designer dispatches measured, none called one. C-3 rewords the sentence.

**C-3. The two body sentences (settled wording; RED pins the needles AC-3
names, not the whole sentence).**

- `lead-designer.md`, `## Reviewing`, in place of the sentence beginning
  "If a browser tool is available": *You have no browser tool of your own.
  Where the project can drive the real screen from the shell (a
  browser-driven suite, or a screenshot task through `bash scripts/task.sh`),
  do that: check states, keyboard traversal, contrast, and behaviour at the
  narrow breakpoint. Where it cannot, name in your report the screens that
  need a look in a browser, and the session that dispatched you does it.*
- `lead-po.md`, as its own paragraph directly above `## You write`: *You
  cannot dispatch an agent. When planning needs the Lead Designer, say what
  you need from it in your report, and the session that dispatched you
  dispatches it.*

**C-4. Where the assertions live, and the pins on the files this story
edits.** New assertions go in `.claude/tests/dispatch.test.sh` (the suite for
what a dispatch is given), as a `tools_problems <root>` guard run over the
real tree, where it prints nothing, and over a fixture compliant by
construction with one site regressed, as that suite's other guards are.
Reported lines, `<path>: <reason>`:

| Condition | Reason |
|---|---|
| no `tools:` line in the frontmatter | `declares no tools` |
| more than one | `declares tools more than once` |
| a line with no entry | `declares an empty tools list` |
| an entry `*` or beginning `mcp__` | `its tools name an MCP tool or every tool` |
| an entry `Agent` or `Task` | `its tools let it dispatch` |
| `lead-po.md` or `lead-designer.md` line not C-1's | `its tools are not the planned seven` |
| `lead-designer.md` `## Reviewing` still says `If a browser tool is available`, or lacks `no browser tool of your own` | `## Reviewing still expects a browser tool` |
| `lead-po.md` lacks `You cannot dispatch an agent` above `## You write` | `does not say it cannot dispatch` |
| `lead-po.md` or `lead-designer.md` absent | `file is missing` |

*Amended in RED:* the last row added, as every other guard in
`dispatch.test.sh` reports an absent site (otherwise a deleted lead file
would make the guard silent). And the precedence, which the table left open
and the "exactly one line" controls need: rows 1-3 are exclusive and end the
judgement of that file's tools line (a lead file with no line says only
`declares no tools`, not also `not the planned seven` - which is what makes
AC-2's control and DV-1's expected output one line); with exactly one
non-empty line, rows 4, 5 and 6 are independent, each at most once per file,
in that order; then the two body rows; files in glob order, missing files
last. "Above `## You write`" means in the body (after the frontmatter) before
the first line exactly `## You write`; with no such line nothing is above it.
Needles are matched against the region's lines trimmed and joined by one
space (the suite's `flat`), so a phrase reflowed across a line break counts -
today's `If a browser tool is` / `available` is wrapped exactly so.

Existing pins on the two files, each checked against the tree at PLANNED and
left satisfied by C-1 and C-3 (RED re-checks and says so in the handoff):

- `plan.test.sh:183-190`: each agent's `model:` value. Unaffected.
- `attest.test.sh` (`attest_problems`, lead-po rows): `## Orchestrating`
  exists and names `bash scripts/attest.sh check`. Unaffected.
- `dispatch.test.sh`: lead-po's `## Orchestrating` long-run paragraph
  (HARNESS-085 AC-4, HARNESS-095 AC-3), the dispatch section and description
  (HARNESS-101 AC-7, HARNESS-102 AC-1). Unaffected; C-3's paragraph sits
  above `## You write`, outside every region those read.
- `briefs.test.sh`, `reporting.test.sh`, `story.test.sh`, `phase.test.sh:212`
  and `shipped-docs.test.sh`: needles in lead-po.md's body sections.
  Unaffected.
- No suite reads `lead-designer.md` (`grep -n lead-designer .claude/tests/*.sh`
  finds only the `plan.test.sh` model row and one comment).

**C-5. Oracle partition.** AC-1, AC-2, AC-3: mechanical. Pin the lines and
needles exactly, anchored (`tools:` at column 0 inside the frontmatter, an
entry compared whole after trimming, never as a substring: `Agent` must not
be found inside another entry's name).

**C-6. Baseline measurements (2026-11-25; every subagent transcript since
2026-11-01 under the harness and its consuming projects; a "first turn" is
input plus cache-write plus cache-read tokens of the first model call).**

| Agent | Dispatches | First-turn median |
|---|---|---|
| `lead-po` | 313 | 66,525 |
| `lead-designer` | 11 | 60,904 |
| `feature-developer` | 525 | 31,781 |
| `test-developer` | 290 | 33,940 |

The audit's 66.7 k against 32 k agrees. Its "about 117 M excess tokens" was
not re-derived and is not a criterion: the excess is paid again on every turn
only while the prompt cache misses, and this story does not measure that.

**C-7. Floors.** `dispatch` is 205 in `.claude/tests/floors.conf` and in the
copy in `.claude/tests/selftest.test.sh`. RED reads the executed count off
`bash scripts/selftest.sh dispatch` and GREEN raises both in the same commit.

*Amended in RED:* the mirror is `.claude/tests/floors.test.sh`, not
`selftest.test.sh` (see **Writes:**), and RED raised both, as its brief
directed: `dispatch` 205 -> 248 in `floors.conf` and in `floors.test.sh`'s
`COUNTS`, the count RED executed (`dispatch: 245 passed, 3 failed`). Every
new assertion is unconditional, so the count is the same in GREEN. GREEN
changes neither number; until GREEN lands, `selftest.sh dispatch` also
reports the suite 3 passes below its floor, which is expected.

**No existing export changes signature.** Nothing to list.

## Deferred verifications

**DV-1. The declaration is pinned on the real file, not only on fixtures.**
With the `tools:` line deleted from the real `.claude/agents/lead-po.md`,
`tools_problems` over the real tree must print exactly
`.claude/agents/lead-po.md: declares no tools`, and the suite must fail on
that assertion and on AC-2's. This is the story's "defect put back" (the
defect is the missing line) and its probe against a real line of the tree.
RED cannot run it: in RED the line does not exist yet, so there is nothing to
take away. **Owner: GATES.**

    bash scripts/mutate.sh .claude/agents/lead-po.md '/^tools:/d' -- bash scripts/selftest.sh dispatch

**DV-1 result (GATES, 2026-11-28, orchestrator):** ran as written on tree
`4b7b231`. The guard printed exactly the one line, and the suite failed on
it and on AC-2's `lead-po.md` pin; nothing else went red. `mutate.sh`
restored the file and verified the restore.

```
=== mutate: .claude/agents/lead-po.md (1 line(s) changed by /^tools:/d) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
    FAIL HARNESS-133 AC-1, AC-2, AC-3: tools_problems over the real tree prints nothing: ...
         expected: 
         actual:   .claude/agents/lead-po.md: declares no tools
    FAIL HARNESS-133 AC-2 / C-1: lead-po.md's frontmatter carries exactly one tools line, byte for byte `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`
         expected: tools: Read, Grep, Glob, Write, Edit, Bash, Skill
         actual:   <none>
dispatch: 246 passed, 2 failed
FAIL dispatch  did 246 units of work, below the floor of 248 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_agents_lead-po.md.20261128T174918Z.2551897.bak) ===
```

**DV-2. A dispatch really carries the seven.** The suite proves the line is
written, not that the runtime honours it. The story's own diff-review
dispatch is a `lead-po`: its brief asks it to list, in its report, the names
of the tools it was given. Expected: the seven of C-1 plus the runtime's
hand-back tool, and no name beginning `mcp__`. If it still lists every tool,
the definitions were loaded when the session started: write `WAIVED` with
that reason, and add a line to `## Notes` saying the first story planned in a
fresh session after the merge records the list instead. RED and GREEN cannot
run this: neither dispatches a `lead-po`. **Owner: GATES.**


**DV-2 result (GATES, 2026-11-28): WAIVED.** The diff-review `lead-po`
dispatch (resolved `claude-fable-5-2`) listed every tool the session has, not
the seven. Its directly callable tools included `Agent`, `Artifact`,
`SearchPlugins`, `ToolSearch` and 30 `mcp__` tools (browser, session, turn,
docs, terminal, visualize), and over 100 more were deferred. The session's own
agent listing still describes `lead-po` and `lead-designer` as
"(Tools: All tools)" while the three developer roles show their declared
lists. That fits definitions read when the session started, from the main
checkout, which does not carry this story's lines; the mechanism was not
confirmed. This is the case the entry names, so per its own text: WAIVED, and
`## Notes` records that the first story planned in a fresh session after the
merge records the list instead.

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

Planned by `bash scripts/plan.sh write HARNESS-133` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of four (HARNESS-133 to 136).
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-27; no override. Orchestrator checked all three attest records `fresh` itself on tree `0025a98` (`dispatch: 245 passed, 3 failed` exit 1, `floors: 9 passed, 0 failed`, `--fast` exit 0, vacuous), read the three FAIL lines (the real-tree guard printing exactly the four defects, and the two lead files' `tools:` pins reading `<none>`), checked no line of dispatch.test.sh was removed, and ran none of them again.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-28; no override. Orchestrator checked all three attest records `fresh` itself on tree `4b7b231` (`dispatch: 248 passed, 0 failed` exit 0, `floors: 9 passed, 0 failed`, `--fast` exit 0, vacuous) and ran none of them again; shipped-docs 24/0 run directly by the agent. Orchestrator also corrected `touches:` to list `floors.test.sh` in place of `selftest.test.sh`, matching the RED amendment of the **Writes:** line.
- GATES, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-28; no override. Ran `attest.sh -- bash scripts/gates.sh` once; orchestrator checked the record `fresh`, exit 0, verdict `All required gates passed (0 ran, 7 unconfigured, 0 known).` (vacuous: no gate is configured in this repository; the self-test judges the artifact).
- DIFF-REVIEW, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-28; no override seen. Round 1, `Verdict: Ship.`; two findings declined (see `## Diff review` and `## Notes`); its tool list is the DV-2 observation.
- GATES self-test, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-28; no override. Ran `attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` once, 3268 s, never queued; orchestrator checked the record `fresh`, exit 0, `14 harness suite(s) passed.`, floors 1529 executed / 1529 declared.
## Out of scope

- The `tools:` lines of `feature-developer`, `test-developer` and
  `mutation-tester`, including their unused `TodoWrite`.
- The commands' `allowed-tools`, `.claude/settings.json`, and which MCP
  servers a session connects.
- `.claude/commands/plan-product.md` and `create-product.md`. "Consulting the
  lead-designer subagent" stays as written; C-2 decision 1 says who dispatches.
- Any `model:` line, `models.conf`, or which row a dispatch runs on.
- Measuring or claiming a token saving as a criterion. C-6 is the baseline,
  DV-2 the one observation.
- A browser-driven design review mechanism. C-3 says where that work goes; it
  builds nothing.
- The rest of audit `runtime-cut-2026-11-25`: HARNESS-134, 135 and 136.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level: a structural guard in `.claude/tests/dispatch.test.sh`, the shape
`tdd-cycle` calls "code no machine you have can execute: grep for the shape".
The sites are frontmatter and prose the runtime reads; nothing executes them,
so the guard pins that the declaration and the two sentences are there, and
DV-2 is the one observation of what a dispatch then carries.

`tools_problems <root>` (pure bash, one `load` per file) reads every
`.claude/agents/*.md` under `<root>` and prints C-4's lines (as amended in
RED). It runs over:

- **the real tree** - must print nothing (AC-1, AC-2, AC-3). Red today.
- **five real-tree line pins** - `tools_line` on each definition equals C-1's
  line byte for byte (AC-2; the three unchanged lines pass on arrival and are
  regression guards, the two lead lines are red today).
- **a fixture compliant by construction**, one site regressed at a time
  (`t_case`). The fixture's bodies all carry a column-0 `tools: Read, Agent`
  line, so a reader that ran past the frontmatter is caught by the silent
  compliant case; lead-designer's neighbouring sections carry both
  `## Reviewing` phrases, so a section bound that slipped is caught both ways;
  lead-po carries the sentence below `## You write` too.

| Case(s) | AC | Expected |
|---|---|---|
| compliant, CRLF | all | silent |
| whole-entry comparison (`TaskStop`, `AgentSkill`, `xmcp__y`, `Read*`, `Tasks`, no-space commas) | AC-1, C-5 | silent |
| no `tools:` line, once per definition (5) | AC-1 control | `declares no tools` |
| only `tools:` line in the body | AC-1 control | `declares no tools` |
| indented `  tools:` | AC-1, C-5 | `declares no tools` |
| `tools: Read, mcp__x__y` | AC-1 control | `its tools name an MCP tool or every tool` |
| entry `*` | AC-1 | same |
| `tools: Read, Agent` | AC-1 control | `its tools let it dispatch` |
| entry `Task` (trimmed) | AC-1 | same |
| `tools:` empty | AC-1 control | `declares an empty tools list` |
| `tools:` of commas and spaces | AC-1 | same |
| two `tools:` lines | AC-1 | `declares tools more than once` |
| `mcp__a, Agent` | C-4 | both lines, MCP first |
| per lead file: eighth entry, reordered, trailing space (6) | AC-2 | `its tools are not the planned seven` |
| lead-po / lead-designer frontmatter verbatim at d495ae7 (2) | AC-2 control | `declares no tools`, one line each |
| today's `## Reviewing` verbatim | AC-3 control | `## Reviewing still expects a browser tool` |
| new phrase plus old phrase; neither; no `## Reviewing` heading | AC-3 | same |
| lead-po sentence only below `## You write` | AC-3 control | `does not say it cannot dispatch` |
| sentence only in frontmatter; no `## You write` heading | AC-3 | same |
| sentence wrapped across a line | AC-3 | silent |
| both files as at d495ae7 together | AC-2, AC-3 | the four lines the real tree prints today |
| lead-designer.md / lead-po.md missing (2) | C-4 amended | `file is missing` |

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

Written by the Test Developer, RED, 2026-11-27. Dispatched as
`test-developer`; ran as Opus 5.5 (`claude-opus-5-5`), no override. All
timings and runs below are local (Windows host); none came from CI.

### Commands

    bash scripts/selftest.sh dispatch          # the suite, with its floor
    bash .claude/tests/dispatch.test.sh        # the suite alone, ~32 s locally
    bash .claude/tests/floors.test.sh          # the floor mirror

Attested runs, the last of each on the final tree (`0025a981...`; story-file
edits do not move it - `attest.sh check` reported `fresh` after them):

    bash scripts/attest.sh -- bash scripts/selftest.sh dispatch
      exit: 1   duration: 99s
      last: 1 of 1 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261127T073048Z.2479831.log
    bash scripts/attest.sh -- bash .claude/tests/floors.test.sh
      exit: 0   duration: 24s
      last: floors: 9 passed, 0 failed
      log:  .claude/state/attest-logs/20261127T073332Z.2483466.log
    bash scripts/attest.sh -- bash scripts/gates.sh --fast
      exit: 0   duration: 0s
      last: All required gates passed (0 ran, 5 unconfigured, 0 known).
      log:  .claude/state/attest-logs/20261127T073403Z.2484317.log

`gates.sh --fast` has nothing to judge here: every gate in this repository's
`project.conf` is unconfigured (story Context). The artifact is judged by the
self-test, which is the red one. `check-sigpipe.sh` (0 findings),
`check-grep-count.sh` (0 findings) and `shipped-docs.test.sh` (24 passed, 0
failed) - three of the five suites `selftest-needed.sh --suites` selects for
this diff - were run directly and are clean.

### The failure, verbatim from the selftest log

```
  HARNESS-133 the real tree: every agent declares its tools, the planning roles the planned seven
    FAIL HARNESS-133 AC-1, AC-2, AC-3: tools_problems over the real tree prints nothing: every .claude/agents/*.md declares exactly one non-empty frontmatter `tools:` line with no `*`, `mcp__`, `Agent` or `Task` entry; lead-po.md and lead-designer.md declare `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`; lead-designer's ## Reviewing says `no browser tool of your own` and not `If a browser tool is available`; lead-po.md says `You cannot dispatch an agent` above ## You write
         expected: 
         actual:   .claude/agents/lead-designer.md: declares no tools
         .claude/agents/lead-designer.md: ## Reviewing still expects a browser tool
         .claude/agents/lead-po.md: declares no tools
         .claude/agents/lead-po.md: does not say it cannot dispatch
    FAIL HARNESS-133 AC-2 / C-1: lead-po.md's frontmatter carries exactly one tools line, byte for byte `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`
         expected: tools: Read, Grep, Glob, Write, Edit, Bash, Skill
         actual:   <none>
    FAIL HARNESS-133 AC-2 / C-1: lead-designer.md's frontmatter carries exactly one tools line, byte for byte `tools: Read, Grep, Glob, Write, Edit, Bash, Skill`
         expected: tools: Read, Grep, Glob, Write, Edit, Bash, Skill
         actual:   <none>

dispatch: 245 passed, 3 failed
FAIL dispatch  did 245 units of work, below the floor of 248 in .claude/tests/floors.conf
```

Why each is the right failure:

- **The guard's four lines** are exactly the four defects the story removes,
  and nothing else: both lead files have no frontmatter `tools:` line (AC-1 /
  AC-2), lead-designer's `## Reviewing` still says `If a browser tool is
  available` (AC-3; the phrase is wrapped across lines 42-43 and still found),
  lead-po.md has no `You cannot dispatch an agent` above `## You write`
  (AC-3). The three definitions that declare a list print nothing, so the
  reader neither misses their lines nor flags `TodoWrite`/`Skill`. The fixture
  case `today` reproduces precisely these four lines from verbatim d495ae7
  text, so the real-tree output is the controlled one, not a coincidence.
- **The two `<none>` pins** are AC-2's byte-for-byte lines on the lead files,
  absent today.
- **The floor line** is the floor raised in RED (C-7 as amended): 248
  executed, 245 passing; `selftest.sh` counts passes. Clears when the three
  go green.

No other assertion in the suite failed: all 205 pre-existing assertions pass.

### Files touched

- `.claude/tests/dispatch.test.sh` - the HARNESS-133 block, inserted before
  `summary "dispatch"`: `tools_problems`, `tools_line`, the fixture writers
  and 43 assertions.
- `.claude/tests/floors.conf` - `dispatch` 205 -> 248, and a dated note at
  the foot.
- `.claude/tests/floors.test.sh` - `COUNTS`: `dispatch 248`.
- this story: Contract **Writes:**, C-4 and C-7 amended in RED; `## Test
  plan`; this handoff.

Not touched, and GREEN's: `.claude/agents/lead-po.md`,
`.claude/agents/lead-designer.md`, `.claude/harness/VERSION`.

### Tests and the AC each covers

Real tree:

- `tools_problems over the real tree prints nothing` - AC-1, AC-2, AC-3. RED.
- `<agent>.md's frontmatter carries exactly one tools line, byte for byte`,
  x5 - AC-2 / C-1. RED for lead-po and lead-designer; the other three pass on
  arrival (below).

Fixture (each is one `assert_eq` on `tools_problems "$d"`; all pass on
arrival - they are the guard's own controls, see below):

- compliant fixture silent; CRLF silent; whole-entry comparison silent - all
  ACs / C-5.
- no `tools:` line, one case per definition (5); only in the body; indented -
  AC-1 -> `declares no tools`.
- `tools: Read, mcp__x__y`; entry `*` - AC-1 -> `its tools name an MCP tool
  or every tool`.
- `tools: Read, Agent`; entry ` Task ` - AC-1 -> `its tools let it dispatch`.
- `tools:`; `tools:  , ,  ` - AC-1 -> `declares an empty tools list`.
- two `tools:` lines - AC-1 -> `declares tools more than once`.
- `mcp__a, Agent` - C-4 -> two lines, MCP first.
- per lead file: eighth entry, reordered, trailing space - AC-2 -> `its
  tools are not the planned seven`.
- lead-po / lead-designer frontmatter verbatim at d495ae7 - AC-2 control ->
  `declares no tools`, one line.
- today's `## Reviewing` verbatim; new + old phrase; neither phrase; no
  `## Reviewing` heading - AC-3 -> `## Reviewing still expects a browser tool`.
- lead-po sentence only below `## You write` (AC-3 control); only in the
  frontmatter; no `## You write` heading - AC-3 -> `does not say it cannot
  dispatch`. Sentence wrapped across a line - silent.
- both files as at d495ae7 - the four real-tree lines, in order.
- missing lead-designer.md / lead-po.md - `file is missing`.

### The shape the tests pin (GREEN's target)

There is no module: the "interface" is two lines of frontmatter and two body
sentences. Pinned as fact:

- `lead-po.md` and `lead-designer.md`: exactly one frontmatter line (between
  the first two lines exactly `---`), at column 0, equal byte for byte to
  `tools: Read, Grep, Glob, Write, Edit, Bash, Skill` - no trailing space, no
  CR difference matters (CRs are stripped on read).
- `lead-designer.md`: the section from the line exactly `## Reviewing` to the
  next `## ` line contains `no browser tool of your own` and does not contain
  `If a browser tool is available`, after its lines are trimmed and joined by
  single spaces.
- `lead-po.md`: `You cannot dispatch an agent` (case-sensitive) appears in the
  body, after the frontmatter and before the first line exactly
  `## You write`, again after trim-and-join.
- The other three `tools:` lines stay as C-1 lists them.
- A body line beginning `tools:` is ignored by design (the fixture carries
  one); it neither satisfies nor violates anything.

Not constrained: where in the frontmatter the line sits (C-1 says directly
above `model:`, and GREEN should do that, but the test does not check
position); the rest of C-3's wording beyond the two needles; whether the
lead-po sentence is its own paragraph; anything else in either file.

A dry run (in the scratchpad, never in the tree): the real `.claude/` copied,
C-1's line inserted above `model:` in both files, C-3's lead-po paragraph
above `## You write` and C-3's designer sentence in place of the old one; the
suite then reported `dispatch: 248 passed, 0 failed`. So C-1 + C-3 as written
satisfy every assertion, the existing HARNESS-085/095/101/102 ones included.

### Passed on arrival, and what earns each

- **The three unchanged C-1 line pins** (feature-developer, test-developer,
  mutation-tester) are regression guards for lines an earlier story wrote.
  They pin AC-2's "unchanged byte for byte". Earned by the reader they share
  with the guard, which two mutations of the guard's own code (below) showed
  to be discriminating; their needle is the whole line compared with `=`, so
  any change to those lines, including whitespace, turns them red. Not
  separately mutated against the agent files: GREEN has no reason to touch
  them, and the budget in rules.md does not ask for it.
- **Every fixture case** passes on arrival by design: each is a control that
  asserts the guard FIRES (or stays silent) on a constructed tree, and each
  was observed to produce exactly its expected line. To show they are not
  vacuous, two mutations of the guard itself, through `scripts/mutate.sh`,
  each restored and verified by `cmp`:

```
$ bash scripts/mutate.sh .claude/tests/dispatch.test.sh 's/\[ "\$T" = '\''Agent'\'' \]/[[ "$T" == *Agent* ]]/' -- bash .claude/tests/dispatch.test.sh
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/\[ "\$T" = 'Agent' \]/[[ "$T" == *Agent* ]]/) ===
    FAIL HARNESS-133 AC-1, AC-2, AC-3: tools_problems over the real tree prints nothing: ...
    FAIL HARNESS-133 AC-2 / C-1: lead-po.md's frontmatter carries exactly one tools line, ...
    FAIL HARNESS-133 AC-2 / C-1: lead-designer.md's frontmatter carries exactly one tools line, ...
    FAIL HARNESS-133 C-5: entries are compared whole after trimming: `TaskStop`, `AgentSkill`, `xmcp__y`, `Read*`, `Tasks` and no-space commas are not `Task`, `Agent`, `mcp__` or `*`: silent
dispatch: 244 passed, 4 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-133/.claude/state/mutations/.claude_tests_dispatch.test.sh.20261127T072636Z.2471021.bak) ===
```

  (substring matching for `Agent`: the whole-entry control goes red, the one
  C-5 asks for - `AgentSkill` must not read as `Agent`.)

```
$ bash scripts/mutate.sh .claude/tests/dispatch.test.sh 's/  for i in "\${TF\[@\]}"; do/  for i in "${!LN[@]}"; do/' -- bash .claude/tests/dispatch.test.sh
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/  for i in "\${TF\[@\]}"; do/  for i in "${!LN[@]}"; do/) ===
    FAIL HARNESS-133: the compliant fixture is silent (every body carries a column-0 `tools: Read, Agent`, which must not count)
    ... (37 more fixture cases)
dispatch: 208 passed, 40 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-133/.claude/state/mutations/.claude_tests_dispatch.test.sh.20261127T072827Z.2474402.bak) ===
```

  (reading `tools:` from the whole file instead of the frontmatter: the
  compliant fixture and 39 others go red - the body-only control's purpose.)

### Expected value of each control

No module is missing here, so unlike an import-failing RED every control in
the file did execute. Measured on this tree, local, and expected unchanged in
GREEN (the fixtures do not read the real agent files):

| Control | Threshold | Expected = measured in RED |
|---|---|---|
| no `tools:` line (x5, one per file) | exactly 1 line | `<path>: declares no tools` |
| `tools:` only in the body | 1 line | `.claude/agents/mutation-tester.md: declares no tools` |
| `tools: Read, mcp__x__y` | 1 line | `...mutation-tester.md: its tools name an MCP tool or every tool` |
| `tools: Read, Agent` | 1 line | `...mutation-tester.md: its tools let it dispatch` |
| empty `tools:` | 1 line | `...mutation-tester.md: declares an empty tools list` |
| lead-po frontmatter at d495ae7 | 1 line | `.claude/agents/lead-po.md: declares no tools` |
| lead-designer frontmatter at d495ae7 | 1 line | `.claude/agents/lead-designer.md: declares no tools` |
| today's `## Reviewing` | 1 line | `.claude/agents/lead-designer.md: ## Reviewing still expects a browser tool` |
| lead-po sentence below `## You write` | 1 line | `.claude/agents/lead-po.md: does not say it cannot dispatch` |
| both files at d495ae7 | 4 lines | the four lines of the real-tree failure above, same order |
| whole-entry comparison | 0 lines | silent |

Real tree: 4 lines in RED (above); 0 expected after GREEN.

### Floor

`dispatch` 205 -> **248** in `.claude/tests/floors.conf` and in
`.claude/tests/floors.test.sh`'s `COUNTS` (C-7 as amended). 43 new
assertions, all unconditional, so 248 executed in RED and in GREEN. GREEN
does not change either number. `floors.test.sh` passes (9/9) with both
raised.

### C-4's existing pins, re-checked against the tree in RED

- `plan.test.sh:183-190` - reads `model:` by key (`awk ... /^model:/`) inside
  the frontmatter, so a `tools:` line above `model:` does not move it.
  Unaffected; confirmed.
- `attest.test.sh` lead-po rows - read `## Orchestrating`; C-3 adds nothing
  there. Unaffected.
- `dispatch.test.sh` HARNESS-085/095/101/102 - the dry run above passes all
  of them with C-1 and C-3 applied.
- `briefs.test.sh` reads feature-developer.md and test-developer.md only;
  `reporting`, `story`, `phase.test.sh:212`, `shipped-docs` read lead-po.md's
  body sections or needles C-3 does not touch. `shipped-docs` judges `docs/`
  paths named in agents, and neither C-3 sentence names one.
- `lead-designer.md` is read by no suite other than `plan.test.sh`'s model
  row (and, now, this guard): confirmed with
  `grep -n lead-designer .claude/tests/*.sh`.
- Two suites C-4 does not list mention `lead-po.md`: `refresh.test.sh` and
  `security-audit.test.sh`. Both only WRITE a fixture copy of that path; neither
  reads the real file. Unaffected.

### For GREEN

- Put each line directly above `model:` as C-1 says; the test does not check
  the position, but the three existing definitions have it there.
- Watch the wrap in lead-designer's `## Reviewing`: the old phrase is matched
  after joining lines, so splitting `If a browser tool is` / `available`
  differently does not hide it. Remove the sentence.
- DV-1 (GATES) expects exactly `.claude/agents/lead-po.md: declares no tools`
  from the guard with the line deleted; the precedence in C-4 (amended) makes
  that one line, and the suite then fails on the guard assertion and on the
  lead-po C-1 pin. RED cannot run DV-1 or DV-2: DV-1 needs the line to exist
  before it can be taken away, and DV-2 needs a `lead-po` dispatch. Both are
  left to GATES, their owner.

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

Round 1, 2026-11-28. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), no override seen. It ran
alongside the self-test and changed no file. Its tool list, the DV-2
observation, is summarised under DV-2 rather than pasted here. Report, verbatim
from "What this change does":

What this change does: It gives the Lead PO and Lead Designer agent definitions an explicit list of seven tools, so a dispatch of either no longer carries every tool the session has. It rewords one sentence in each file to match (the designer has no browser tool; the PO cannot dispatch an agent). It adds a guard to `dispatch.test.sh` that checks every agent definition declares a safe tool list, and raises the `dispatch` floor from 205 to 248.

What I checked:
- The whole diff against `origin/main` (the branch is not behind it).
- Both agent files against Contract C-1 and C-3: they match.
- The guard's code and its helpers (`load`, `trim`, `flat`, `section`).
- The count of new assertions: 43, matching the floor in both `floors.conf` and `floors.test.sh`.
- Readers of the agent files: no script or hook parses an agent's `tools:` line. `plan.test.sh` reads `model:` by key. `selftest-needed.sh` maps agent files to suites by path only.
- The `VERSION` bump follows the previous releases' form.

**Should fix:**

1. **A dispatch entry written with parentheses passes the guard** (`.claude/tests/dispatch.test.sh`, `t_file`, the line `[ "$T" = 'Agent' ] || [ "$T" = 'Task' ]`)
   - **What this is:** The check that no agent definition lists a tool that lets it dispatch another agent.
   - **Problem:** It compares each entry whole against `Agent` and `Task`. The runtime also accepts a scoped form, `Agent(feature-developer)`, which still grants dispatch. With `tools: Read, Agent(feature-developer)` in `test-developer.md`, the guard prints nothing. `Agent(a, b)` splits on its comma into `Agent(a` and `b)` and also passes. This rests on my reading of the runtime's `tools:` syntax; I did not run it here.
   - **Fix:** In `.claude/tests/dispatch.test.sh`, also treat an entry beginning `Agent(` or `Task(` as a dispatch entry, and add one fixture case for it next to the `agent` case. Raise `dispatch` by one in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`. Contract C-5's "compared whole" gets an in-place note. `AgentSkill` and `TaskStop` stay silent.
   - **If we skip it:** The two lead files are still safe, because their whole line is pinned byte for byte. The three developer files are not: the likeliest way anyone would grant them narrow dispatch is exactly the form the guard cannot see.
   - **Route:** RED

**Nice to have:**

2. **The design skill still carries the old browser sentence** (`.claude/skills/design-system/SKILL.md:40-41`)
   - **What this is:** The skill `lead-designer.md` tells the designer to load; its `## Reviewing` is a near-copy of the section this story rewrote.
   - **Problem:** It still says "If a browser tool is available, drive the real screen" and has no fallback. A designer dispatch now reads two versions: the agent file says to drive the screen from the shell or name the screens in its report, the skill says neither.
   - **Fix:** In `.claude/skills/design-system/SKILL.md`, add one sentence after it: when none is available, drive it from the shell where the project can, else name the screens in the report. The existing sentence stays, because a main session that loads the skill may have a browser.
   - **If we skip it:** Nothing breaks. The sentence is conditional and the agent file is the more specific instruction. The two copies drift.
   - **Route:** GATES

Not checked: I ran no suite, as instructed; the self-test running alongside is the evidence for 248/0 and for the other suites that read `lead-po.md`. Whether the runtime honours the declared list could not be observed from this dispatch (see DV-2 above).

Verdict: Ship.

**Orchestrator, on the routes.** `classify.sh` calls every path both fixes
name `harness` (`dispatch.test.sh`, `floors.conf`, `floors.test.sh`,
`design-system/SKILL.md`), which the lock permits in both phases, so each
label stands as written. Neither finding is a Must fix and the verdict is
Ship. Both are declined for this story and recorded in `## Notes` as
follow-ups. Finding 1 rests on an unverified reading of the runtime's
`tools:` syntax, and no agent file in the tree uses the scoped form. Finding 2
is a conditional sentence in a skill outside this story's `touches:`. Taking
either would change the tree under the running self-test.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-11-28T17:51:32Z
    commit: 727cc3e (working tree had uncommitted changes)
    tree:   ceb74ff9af534bafd157df008f0d05cbc5d33e0e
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

- Planned 2026-11-25 by a `lead-po` dispatch on the PLANNED row, `fable`
  (resolved `claude-fable-5-2`), from audit `runtime-cut-2026-11-25`, CY-5.
- Open questions for the user, to settle before RED (the criteria freeze
  when the story leaves PLANNED):
  1. `lead-po` gets no `Agent` tool (Contract C-2, decision 1). A planner
     that needs the Lead Designer returns the need and the session
     dispatches. Agreed?
  2. `lead-designer` gets no browser tool (decision 6); a screen review that
     needs one is driven from the shell or returned to the session. Agreed,
     or should the designer keep an undeclared list, which AC-1 would then
     have to exempt?
  3. No web tool for `/plan-product`'s stack research (decision 3). Agreed?
- Answered by the user, 2026-11-25, when the audit's stories were planned: all three agreed as written - `lead-po` has no `Agent`, web or browser tool, and `lead-designer` no browser tool; no exemption in AC-1.

- **DV-2 waived, 2026-11-28.** The first story planned in a fresh session after this merges asks its PLANNED `lead-po` dispatch to list the tools it was given, and records the list in its own `## Notes`: the seven of C-1 plus the hand-back tool, and no `mcp__` name, is the expected answer.
- **Diff review round 1 declined two findings, both follow-ups (2026-11-28):** (1) `tools_problems` should also refuse a scoped dispatch entry, `Agent(...)` or `Task(...)` - a small test-only story once the runtime's syntax is confirmed; (2) `.claude/skills/design-system/SKILL.md`'s `## Reviewing` should gain the no-browser fallback this story gave `lead-designer.md`.
- **Merged 2026-11-28** as PR #217 (merge commit 034fb7c). CI on the PR: gates passed in 2m6s (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46181493256), boundaries passed in 12s (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46181493196).
