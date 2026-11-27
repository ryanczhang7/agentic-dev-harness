---
id: HARNESS-133
title: Lead PO and Lead Designer declare their tools
slug: lead-po-and-lead-designer-declare-their
epic: 
type: chore
status: todo
phase: PLANNED
branch: story/HARNESS-133-lead-po-and-lead-designer-declare-their
depends_on: []      # none. It shares .claude/agents/lead-po.md with HARNESS-134 and HARNESS-135: a collision, which touches: declares, not an ordering
touches: [.claude/agents/lead-po.md, .claude/agents/lead-designer.md, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/selftest.test.sh, .claude/harness/VERSION]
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

**Writes:** `.claude/agents/lead-po.md`, `.claude/agents/lead-designer.md`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/selftest.test.sh`, `.claude/harness/VERSION`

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

**DV-2. A dispatch really carries the seven.** The suite proves the line is
written, not that the runtime honours it. The story's own diff-review
dispatch is a `lead-po`: its brief asks it to list, in its report, the names
of the tools it was given. Expected: the seven of C-1 plus the runtime's
hand-back tool, and no name beginning `mcp__`. If it still lists every tool,
the definitions were loaded when the session started: write `WAIVED` with
that reason, and add a line to `## Notes` saying the first story planned in a
fresh session after the merge records the list instead. RED and GREEN cannot
run this: neither dispatches a `lead-po`. **Owner: GATES.**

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

