---
id: HARNESS-156
title: The orchestrating rules in lead-po.md move to the procedure the orchestrator is given
slug: the-orchestrating-rules-in-lead-po-md-mo
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-156-the-orchestrating-rules-in-lead-po-md-mo
depends_on: [HARNESS-153, HARNESS-154]      # true ordering, both DONE: it moves text under HARNESS-153's check, and its worktree rules go into the skill HARNESS-154 created. HARNESS-155 (DONE) wrote to the same files first; the numbers below are read after it
touches: [.claude/agents/lead-po.md, .claude/harness/procedure.md, .claude/skills/parallel-stories/SKILL.md, .claude/tests/rules-map.conf, .claude/tests/rules-corpus.txt, .claude/tests/rules-trim.test.sh, .claude/tests/attest.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/phase.test.sh, .claude/tests/procedure.test.sh, .claude/tests/reporting.test.sh, .claude/tests/story.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here (`bash scripts/gates.sh --list`, 2026-12-21: all eight `<unconfigured>`); the artifact is judged by the rules-trim suite and the six suites that pin the moved text, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10,
evidence CX-2. The decision is settled: orchestrating text belongs where the
orchestrator is given it.

**Re-planned 2026-12-21 on `main` at `6751f37` (release 178).** The first
plan read `6128275`. HARNESS-153, 154 and 155 merged since; every number
below was measured again on `6751f37`, and `## Notes` lists what changed.

**Today.** `.claude/agents/lead-po.md` is 21,519 bytes. Two of its sections
tell an orchestrator how to dispatch and verify: `## Orchestrating` (7,395
bytes, lines 167-281) and `## More than one worktree` (4,124 bytes, lines
282-345). Together 11,519 bytes, 54% of the file.

- **They are sent to a reader told not to use them.** A `lead-po` subagent
  gets the whole file on every call, and the same file tells it "you
  dispatch no agent, set no phase". 191 `lead-po` dispatches from 11-30 to
  the audit, all on the PLANNED, DIFF-REVIEW, REVIEW and ADJUDICATE rows.
- **They are not sent to the reader they are for.** The orchestrator is the
  main session. Nothing loads `lead-po.md` into it (Contract C-1, checked
  again at this re-plan). So this is a reachability defect today, and
  HARNESS-153's check, pointed at these sections, is what shows it.

**After.** Every paragraph of the two sections is in the procedure part of
each phase that acts on it, or in the parallel-stories skill, or was already
there and a `changed` row names the sentence. `lead-po.md` keeps what a
`lead-po` subagent itself acts on: three paragraphs of the 24 (C-2).

**The cost that could cancel the saving.** Text added to the procedure is
sent to the main session, whose calls are the largest (about 212k tokens
each). So AC-5 bounds what any one phase's procedure may grow by. Most of
these paragraphs are already in the procedure in other words (C-3 names
where); if the remainder does not fit the bound, the story stops and says so.

**Is anything weaker? It must not be.** AC-1 and AC-2 hold every paragraph
to a home its consumer is given; AC-3 holds the existing assertions to the
text at its new home; AC-4 keeps in `lead-po.md` what a subagent acts on.

**Per-run cost: none added.** The check is HARNESS-153's.

**The gate that fails if this story breaks:** none. Every gate in this
repository's `project.conf` has an empty command, so no gate can be put in
`required_gates`. The artifact is judged by
`bash scripts/selftest.sh rules-trim attest dispatch phase procedure reporting story floors`,
and CI runs every suite on the PR. `rules-trim` ran green on `6751f37` at
this re-plan: 226 passed, 0 failed, floor 226.

## Acceptance criteria

- **AC-1 (the two sections are in the corpus)** — Given `lead-po.md` as it
  is when RED starts, when the suite reads the corpus, then it holds one
  unit per paragraph of `## Orchestrating` and `## More than one worktree`
  under the rule ids of Contract C-2, cut by HARNESS-153 C-2's rule, except
  the one paragraph that is already a unit of the corpus (`cm.run.suites/1`,
  the "`--suites` maps a changed path" paragraph), and the pinned unit count
  rises by exactly that many. *Control:* a copy of the corpus with one of
  the new lines removed gives `corpus: <n - 1> units, expected <n>`.
- **AC-2 (every paragraph is given to the orchestrator that acts on it)** —
  Given the real tree after the move, when HARNESS-153's check runs, then
  it prints nothing: each unit is in a home that delivers to each consumer
  C-2 names, or has a `changed` row whose needle is there. *Control:* on a
  copy of the real tree with what holds the "report of success is a claim"
  unit removed from the procedure's GREEN part alone, the check gives
  exactly one line: `po.orch.claim: orchestrator:GREEN is not given <homes>`
  when that part held the unit's text, or `<unit id>: its changed text is
  not in procedure:GREEN` when a `changed` row's needle held it there.
  *Control on today's defect:* over the tree as it is when RED starts, with
  C-2's consumers and `lead-po.md` as every new rule's only home, the check
  gives one `is not given` line for each consumer of each new rule that is
  not `role:lead-po`, and no other line.
- **AC-3 (no assertion was dropped to make room)** — Given the six suites
  that pin text of the two sections (`attest`, `dispatch`, `phase`,
  `procedure`, `reporting`, `story`), when they run, then every assertion
  C-5 lists still runs, with the same needles and the same verdict, and
  reads the home the registry gives that text; its title and its expected
  line differ from before only where they name the file, section or part
  read; and no suite's floor is lower. *Control:* for each check function
  C-5 lists, a fixture with the pinned wording changed at the new home
  gives the line that check gave for `lead-po.md`, with the new name in it.
- **AC-4 (the subagent keeps what it acts on)** — Given `lead-po.md` after
  the move, when the suite reads it, then it has the headings `## You
  write`, `## Skills you rely on`, `## Interviewing`, `## Decomposing`,
  `## When you are dispatched inside a story` and `## When you are blocked`
  exactly once each, no line exactly `## Orchestrating` or `## More than
  one worktree`, and every unit of every rule whose consumers include
  `role:lead-po`. And given `git diff <the commit RED started from> --
  .claude/agents/lead-po.md`, then every line it removes is a line of the
  two sections or of the one sentence C-4 rewords, and every line it adds
  is C-4's. *Control:* a fixture with the `required_gates` paragraph
  removed from `lead-po.md` gives
  `po.orch.required-gates: role:lead-po is not given <homes>`.
- **AC-5 (the saving, net)** — Given the tree after the move, when the
  suite measures it, then `lead-po.md` is at least 9,500 bytes smaller than
  when RED started, and for each phase the text `procedure.sh` prints for a
  story in that phase is at most 2,500 bytes larger than when RED started.
  *Control:* a fixture procedure with both sections pasted whole into the
  `rules` part fails the second half, for every phase.
- **AC-6 (nothing points at the old place)** — Given every file under
  `.claude/` and `scripts/` that HARNESS-154's old-address scan reads, when
  the suite scans for a line that holds `lead-po.md` and also `Orchestrating`
  or `More than one worktree`, then none is found. *Control:* a fixture
  file with one such line gives one line of output naming the file.

## Contract

**Writes:** `.claude/agents/lead-po.md`, `.claude/harness/procedure.md`, `.claude/skills/parallel-stories/SKILL.md`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-corpus.txt`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/story.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

Every line number, byte count and value below was read on `main` at
`6751f37` (release 178), 2026-12-21. Bytes are counted with CRs removed
(`tr -d '\r' | wc -c`), as `h154_bytes` in `rules-trim.test.sh` counts them.
If `lead-po.md`, `procedure.md` or the parallel-stories skill differs from
`6751f37` when RED starts, RED says so in the handoff, uses the newer text,
and restates every number of C-2 and C-6 in place.

**C-0. The phases.** Every Writes path is one the lock lets any phase
write, so the split is by decision (HARNESS-153 C-0's shape):

| Phase | Writes |
|---|---|
| RED | the two data files (`rules-corpus.txt`, `rules-map.conf`), every suite in **Writes**, `floors.conf`, `floors.test.sh`. The registry says where each rule will live, so the real-tree assertions are red until the text moves |
| GREEN | `lead-po.md`, `procedure.md`, the skill, `VERSION` (the next free release; 179 on this tree). No file under `.claude/tests/` |
| GATES | the orchestrator runs DV-1, DV-2 and DV-3 |

**C-1. Two audit claims, checked at this re-plan; RED checks them again.**
(a) No command, procedure or `CLAUDE.md` line loads `lead-po.md` into the
main session. Found on `6751f37`: `grep -n 'agent:' .claude/commands/*.md`
prints nothing; `advance-story.md` and `complete-story.md` carry `model:
opus` and no agent key; the only `lead-po` in `advance-story.md`'s text,
`complete-story.md`, `procedure.md`, `CLAUDE.md` and the skills is the words
"Act as the **lead-po** orchestrator" and the dispatch instructions, none
naming the file. If RED finds the main session does load the file, stop and
return to the orchestrator: the story's premise is wrong. (b) The byte
counts: C-6.

**C-2. Units, rules and consumers (settled: read out, do not re-derive).**
HARNESS-153 C-2's cut, by the planner's own awk over lines 167-345: 18
units in `## Orchestrating`, 6 in `## More than one worktree`, 24 in all.
One of the 24 is already in the corpus, so **23 new units, 10 new rules**:
`RULES_MAP_UNITS` 91 → 114, rule rows 28 → 38. No sentence cut. The new
lines go after the existing 91, in file order.

| Unit id | Line | Opens | Normalised bytes |
|---|---|---|---|
| `po.orch.dispatch/1` | 169 | "For each phase, dispatch the specialist" | 265 |
| `po.orch.dispatch/2` | 174 | "- the story id and file path" | 28 |
| `po.orch.dispatch/3` | 175 | "- the acceptance criteria, restated" | 59 |
| `po.orch.dispatch/4` | 176 | "- the story's `## Contract`" | 356 |
| `po.orch.dispatch/5` | 181 | "- the relevant wiki constraints" | 31 |
| `po.orch.dispatch/6` | 182 | "- the exact command to run its tests or gates" | 45 |
| `po.orch.dispatch/7` | 184 | "Dispatch each one on the model" | 195 |
| `po.orch.dispatch/8` | 188 | "**Record the resolved model of every dispatch in the story**" | 555 |
| `po.orch.lock/1` | 196 | "Between phases, move the lock" | 447 |
| `po.orch.close/1` | 203 | "When a story closes, and at the end of every run" | 367 |
| `po.orch.long-runs/1` | 209 | "The two long runs" | 1,274 |
| (`cm.run.suites/1`, already a unit) | 227 | "`--suites` maps a changed path" | 413 |
| `po.orch.claim/1` | 234 | "Verification is a ladder" | 142 |
| `po.orch.claim/2` | 237 | "- **A report of success is a claim.**" | 666 |
| `po.orch.adjudicate/1` | 247 | "- **A claim that the contract is wrong is adjudicated by a fresh dispatch" | 1,099 |
| `po.orch.mutation/1` | 262 | "- **A claim that the suite is rigorous is checked by a mutation you run.**" | 736 |
| `po.orch.discovery/1` | 272 | "- **A claim about what a runner discovers is checked by running the runner.**" | 365 |
| `po.orch.required-gates/1` | 278 | "When a story's acceptance criteria can only be checked by a gate marked `optional`" | 225 |
| `po.worktrees/1` to `/6` | 284, 289, 293, 305, 315, 325 | all of `## More than one worktree` | 288, 203, 792, 671, 657, 1,474 |

RED cuts the corpus with its own script and reconciles any difference from
23 against this table before RED ends, never averaged.

| Rule id | Consumers |
|---|---|
| `po.orch.dispatch` | `orchestrator:PLANNED`, `orchestrator:RED`, `orchestrator:GREEN`, `orchestrator:GATES`, `orchestrator:REVIEW` |
| `po.orch.lock` | the same five |
| `po.orch.close` | `orchestrator:REVIEW` |
| `po.orch.long-runs` | `orchestrator:GREEN`, `orchestrator:GATES` |
| `po.orch.claim` | `orchestrator:PLANNED`, `orchestrator:RED`, `orchestrator:GREEN`, `orchestrator:GATES` |
| `po.orch.adjudicate` | the same five as `po.orch.dispatch` |
| `po.orch.mutation` | `orchestrator:GATES` |
| `po.orch.discovery` | `role:lead-po`, `orchestrator:GATES` |
| `po.orch.required-gates` | `role:lead-po`, `orchestrator:PLANNED` |
| `po.worktrees` | `on-event:second-worktree` |

`orchestrator:<PHASE>` is HARNESS-153's: the orchestrator of a story whose
phase is `<PHASE>`, who is printed the block that *leaves* that phase. So
`orchestrator:PLANNED` reads `**PLANNED → RED.**`, which dispatches the
test-developer and checks its report. That is why `po.orch.claim` has
`orchestrator:PLANNED` here and did not in the first plan (PO-2).

AC-2's control on today's defect therefore expects **26 lines**: 5 + 5 + 1 +
2 + 4 + 5 + 1 + 1 + 1 for the nine `po.orch.` rules' orchestrator
consumers, and 1 for `po.worktrees` (`lead-po.md` is not a pointer home).

**Homes.** A rule with `role:lead-po` keeps `lead-po.md` as a home and gains
a procedure home. `po.worktrees` goes to
`.claude/skills/parallel-stories/SKILL.md`, all six units pasted: the skill
holds none of them today (it has `cm.two-stories`' twelve, about
`plan.sh conflicts`; nothing on `--pairs`, dispatching into a worktree, a
failed gate or two PRs). The registry gains a `pointer | po.worktrees | ...`
row with `cm.two-stories`' trigger line, which `CLAUDE.md` already holds, so
`CLAUDE.md` does not change. `po.orch.claim`'s homes are the four phase
parts, never `procedure:rules` or `procedure:returns`: AC-2's control
removes it from the GREEN part alone. Every other `po.orch.` home is RED's
choice under C-3, among the homes that deliver: `procedure:<PHASE>`,
`procedure:returns`, `procedure:rules`. `procedure:head` and
`procedure:finish` deliver to no orchestrator in HARNESS-153's table, so
text there holds nothing.

The same rows go in `RULE_ROWS`, `RULE_CONSUMERS`, `RULES_MAP_IDS`,
`RULE_UNITS` and `OTHER_ROWS`, in the same commit (C-5, "rules-trim").

**C-3. Paste or `changed`.** For each unit and each home RED reads the
part and decides: the part says it (a `changed` row with the sentence that
does), or it does not (the paragraph is pasted, whole). The reviewer reads
every `changed` row: a needle that says less than the paragraph did is a
rule lost. Where the planner found the procedure already speaking, on
`6751f37` (a starting point, not a verdict):

| Rule | Already in the procedure | Not found |
|---|---|---|
| `po.orch.dispatch` | `head`'s section table and "A dispatch prompt is built from those sections, pasted" (not a delivering part); `rules`' "**`lead-po` records the resolved model of every dispatch, by name, in the story.**" | "Never the word "default""; the model passed explicitly; the wiki constraints |
| `po.orch.lock` | `rules`: "Change phase only with `bash scripts/phase.sh set" | — |
| `po.orch.close` | `REVIEW`: "relay the report that `phase.sh set <id> DONE` printed" ... "Do not rebuild it from memory"; `finish` (not a delivering part) | the pointer to `rules.md`, "Reporting to the user", in a delivering part |
| `po.orch.long-runs` | `GREEN` steps 4 and 5; `GATES` step 2 | RED reads |
| `po.orch.claim` | `PLANNED`, `RED`, `GREEN`: their `bash scripts/attest.sh check --` sentences; `rules`: "A report of success is a claim." | RED reads `GATES` |
| `po.orch.adjudicate` | `rules`: "**A claim that the contract itself is wrong" | — |
| `po.orch.mutation` | `rules`: "**When the claim is "this suite discriminates", the check is a mutation you run.**" | — |
| `po.orch.discovery` | nothing | all of it: pasted |
| `po.orch.required-gates` | `PLANNED`: "put it in the story's `required_gates` now" | — |

Three traps. A needle holds no `|` and **no `$1`**: the check reads each
part as `procedure.sh` prints it, with `$1` already made the story id. A
sentence of a unit that only says where the procedure is ("lives in
`.claude/harness/procedure.md` and is not repeated here", in
`po.orch.lock/1`) cannot be pasted into the procedure and mean anything:
that unit is a `changed` row, and its why says so. And "you" changes
reader: "you are declared `fable` and SCAFFOLD runs you on `opus`"
(`po.orch.dispatch/7`) is said to a `lead-po`; if it is pasted, the
`changed` row carries the reworded sentence.

**C-4. What `lead-po.md` says in their place.** (a) In `## When you are
dispatched inside a story`, the sentence "`## Orchestrating` below is the
orchestrator's work: the session running `/advance-story` or
`/complete-story` acts as the lead-po orchestrator and follows it, on
`opus`." becomes two: the orchestrating rules are in the procedure the
orchestrator is given (`bash scripts/procedure.sh <id>`), and the rules for
more than one worktree are in the parallel-stories skill. No other line of
that section changes; `ru.models`' three units (lines 133-165) are in it
and stay, as `ru.bootstrap`'s (line 37, `## You write`) does. (b) Where
`## Orchestrating` was, a section `## Rules you share with the
orchestrator` (PO-4) holds exactly the three paragraphs that stay, each
with a blank line before and after: `cm.run.suites/1` (its six lines as
they are: `selftest-needed.test.sh`'s `h154_decl096` pins them),
`po.orch.discovery/1` and `po.orch.required-gates/1`. `## More than one
worktree` leaves whole. `## When you are blocked` follows.

**C-5. The pins that move (AC-3), and every caller.** By `grep -n` over
`.claude/` and `scripts/` on `6751f37`; `docs/` and `.claude/state/` are
not callers. RED's handoff states that this list was checked against the
tree it started from, names any caller missing from it, and lists every
assertion title that reads either section, before and after: that list is
DV-2's evidence.

| Suite (floor) | Where | What it pins in `lead-po.md` | Rule it belongs to |
|---|---|---|---|
| `attest` (263) | lines 1072-1079, in the check whose `complete-story` half ends "does not check the record" | `## Orchestrating` holds `bash scripts/attest.sh check`; else "has no `## Orchestrating` section" | `po.orch.claim` |
| `attest` | lines 1509-1514, `green_close_problems` | `close_story_problem` over the section's lines: GREEN ends with the attested full run, GATES re-runs only when not `fresh` | `po.orch.long-runs` |
| `attest` | fixtures at 1176-1183, 1597-1605, 1728-1751; titles at 1325, 1328, 1861, 1867 | the two headings, in fixture files and titles | — |
| `dispatch` (354) | `s5_problem`, lines 496-518 (`ORCH_HEAD`, `WT_HEAD`, lines 156-157) | one paragraph of `## Orchestrating` holds all of `S5_RUN`; none holds `are not yours to wait on` or the old rung sentence; one holds `bash scripts/attest.sh check`; `## More than one worktree` does not hold "Dispatch `bash scripts/gates.sh` there" | `po.orch.long-runs`, `po.orch.claim`, `po.worktrees` |
| `dispatch` | fixtures and titles at 588, 815, 1058-1096, 1659-1718, 2434, 3057, 3103-3109, 3247, 3551 | the headings and "Verification is a ladder" in fixture text | — |
| `phase` (73) | lines 212-219 | `lead-po.md`, whole, names `bash scripts/plan.sh after` | `po.orch.close` |
| `procedure` (744) | `h136_ac6_problems` (2940), lines 2959-2968; fixtures 2986-2998 | `## Orchestrating` names `bash scripts/procedure.sh` | stays in `lead-po.md`: C-4 (a)'s sentence |
| `reporting` (31) | lines 288-299 (`ORCH_HEADING`, line 37); controls 623-636; fixture 368 | `## Orchestrating` carries `` `rules.md`, "Reporting to the user" `` | `po.orch.close` |
| `story` (100) | lines 397-401; `write_leadpo`, line 450 | `lead-po.md`, whole, holds `bash scripts/story.sh section` | `po.orch.dispatch` |
| `rules-trim` (226) | `RULES_MAP_UNITS` (1080), `RULE_ROWS` (1084), `OTHER_ROWS` (1125), `RULE_CONSUMERS` (1131), `RULE_UNITS` (1168), `RULES_MAP_IDS` (1200), the titles at 1838-1843, 2026-2030, 2335, 2363 ("28 rule rows", "91 unit ids", "all 28 rows") | the registry and corpus, twice | AC-1, AC-2 |
| `rules-trim` | `H154_FILE_CEILS`, `H154_PART_CEILS` (2194-2207) | `lead-po.md` at most 21,749; nine part ceilings | C-6 |
| `selftest-needed` | `H154_SUITES_HOMES` (1133) | the `--suites` paragraph in `lead-po.md`, its own paragraph | not touched: the paragraph stays (C-4 b) |
| `procedure` | lines 2854-2857 | each phase's print is at most 60% of `--parts all` | holds after any move within AC-5 (GATES: 28,850 of at least 50,928) |

Each re-pointed pin reads **the registry home of its rule**: the procedure
part, read through the reader that suite already has (`procedure_view` and
`region_lines` in `_lib.sh` and `attest`), or the skill. Not the whole
procedure: `phase`'s loop already reads the whole procedure for
`advance-story.md`, and a second read of the same text would be the
assertion dropped under another name. The `procedure` pin is the one that
stays on `lead-po.md`, re-scoped to `## When you are dispatched inside a
story`. No pin is retired and no floor falls. A fixture or a title that
only *names* `## Orchestrating` as an example heading is renamed where AC-6
would otherwise find it (`dispatch` line 3247 holds `lead-po.md` and
`## Orchestrating` on one line).

Other suites read `procedure.md` whole and can refuse pasted text:
`policy` (no `mutation-tester`, no "two mutations" or "three mutations"),
`attest` (`says_green_fast`), `dispatch` (its absence needles). The moved
text passes them where it is today; GREEN's closing run is what shows it
still does.

**C-6. The bounds, and the baseline (settled: read out).**

| Measured on `6751f37` | Bytes | Bound after |
|---|---|---|
| `lead-po.md` | 21,519 | at most 12,019 (AC-5: 9,500 smaller) |
| `procedure.sh <id>` for a story at PLANNED | 21,724 | at most 24,224 |
| at RED | 15,874 | at most 18,374 |
| at GREEN | 20,771 | at most 23,271 |
| at GATES | 26,350 | at most 28,850 |
| at REVIEW | 16,177 | at most 18,677 |

A phase's print is `head`, the phase's part, `returns`, `rules`, `finish`,
from a stub root as `h154_parts_root` builds one, the stub story's `phase:`
set to the phase. The parts today: `head` 2,301, PLANNED 8,649, RED 2,799,
GREEN 7,696, GATES 13,275, REVIEW 3,102, `returns` 3,291, `rules` 7,144,
`finish` 339.

Of the 11,519 bytes, about 1,010 stay (the three paragraphs of C-4 b) and
C-4 adds a heading and two sentences, so 9,500 leaves about 650 bytes of
room. 2,500 bytes per phase is about 625 tokens on each main-session call
of that phase; the saving is about 2,500 tokens on each of about 47
`lead-po` calls per story (audit CX-2). Pasted whole, the units GATES
consumes come to about 6,200 bytes, so the bound holds only if C-3's
`changed` rows are real. If the pasted remainder does not fit 2,500 for
some phase, stop: that is a finding about the procedure, and the bound is
an `## Amendments` question for the user.

**HARNESS-154's part ceilings (PO-5).** `H154_PART_CEILS` leaves `rules`
175 bytes (7,144 of 7,319) and `RED` 232 (2,799 of 3,031), both set by the
user at HARNESS-155 PO-2; PLANNED 1,500, GREEN 1,101, GATES 1,085, REVIEW
1,500, `returns` 1,500. A part this story adds to past its ceiling has its
row raised to the part's new size, with a comment naming this story, as
that table's header provides; AC-5's 2,500 per phase is the bound that
binds. `H154_FILE_CEILS`' `lead-po.md` row (21,749) is left as it is.

**C-7. AC-6's scan.** `old_address_problems <root> lead-po.md
'Orchestrating' 'More than one worktree'` (`rules-trim.test.sh`, line
2232): one line per file, `<path>: points at text lead-po.md no longer
holds`, for a line holding the name and a needle. Same line, not same
sentence: its known limit, pinned by HARNESS-154's own assertion. It skips
`.claude/state`, `.claude/worktrees` and the three data files of
`H154_OLD_SKIP`, which is where this story's own constants name the old
headings.

**C-8. Oracle partition.** Every criterion is **mechanical**. C-2's units,
rules and consumers and C-6's bounds are **settled**: read them out. C-3's
paste-or-`changed` choice per unit is **judgement**, RED's, read by the
diff reviewer row by row; no assertion can say a needle carries a rule.

## Deferred verifications

**DV-1. A moved rule taken away from the orchestrator, on the real tree.**
With the paragraph that carries `po.orch.discovery/1` deleted from the real
`.claude/harness/procedure.md`, AC-2's assertion over the real tree
**must** fail, its output holding the line
`po.orch.discovery: orchestrator:GATES is not given <the rule's homes>`.
The unit is still in `lead-po.md`, so this is today's defect put back: the
rule exists and the orchestrator is not given it. It is also the probe
against a real line. RED cannot run it: in RED the procedure does not hold
the paragraph. **Owner: GATES.** Run it with `bash scripts/mutate.sh`
against `bash scripts/selftest.sh rules-trim`; RED's handoff gives the
`sed` expression's first and last line. Paste the failing assertion and
the restore line here.

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh attest dispatch phase procedure reporting story rules-trim`
on the commit RED started from and on the story's tree, and compare the
assertion titles. Every earlier title **must** appear after, unchanged or
changed only where it names the file, section or part read (or a count of
rules or units, in `rules-trim`), each passing; and no suite's count is
lower. RED cannot run the "after" half. **Owner: GATES.** Paste the two
counts per suite and every title that changed. This is a comparison, not a
mutation.

**DV-3. `lead-po.md` lost only what moved (AC-4).**
`git diff <the commit RED started from> -- .claude/agents/lead-po.md`
**must** remove only lines of old lines 167-345 and of the one sentence
C-4 (a) rewords, and add only C-4's heading and sentences; the three kept
paragraphs appear as unchanged or as moved whole. RED cannot run it: GREEN
writes the file. **Owner: GATES.** Paste the diff's `--stat` line and the
added lines. A comparison, not a mutation.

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

Planned by `bash scripts/plan.sh write HARNESS-156` from `.claude/harness/models.conf`.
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
- PLANNED re-plan (2026-12-21): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override in its brief. Re-measured against `main` at 6751f37 after HARNESS-153..155 merged.
## Out of scope

- **The duplicated generator and needle material in `test-developer.md`
  and `tdd-cycle`** (audit CX-2's last paragraph). Removing a copy from a
  role's own definition needs a guarantee that every dispatch loads the
  skill, and 4 of 94 did not.
- **Splitting the skills** (audit CX-3). Not planned in this round.
- **Making the main session load `lead-po.md`.** That would send 21 KB to
  the largest calls there are.
- **Rewording a rule.** Moved whole, or shown as already said; the only
  rewording is one a `changed` row records, with its reason (C-3).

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

- PO-1 to PO-9 decided by the user on 2026-12-21, each as recommended: PO-1 to 4, 7 and 8 accepted together; PO-5 "raise as needed, cap growth" (any part ceiling this story must exceed is raised to the part's new size; AC-5's 2,500 bytes per phase binds); PO-6 keep 9,500 and 2,500; PO-9 one story.
- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- The saving here is small (audit: about 0.3% of input tokens). The reason
  to do it is the second bullet of Context: these rules reach nobody who
  acts on them unless the procedure repeats them.
- **Re-planned 2026-12-21** on `main` at `6751f37` (release 178), by a
  `lead-po` dispatch on the PLANNED row, after HARNESS-153, 154 and 155
  merged. What the first plan (`6128275`) said, and what is true now:
  - `lead-po.md` 18,334 → 21,519 bytes. `## Orchestrating` 6,980 (from line
    125) → 7,395 (lines 167-281); `## More than one worktree` 4,124 (from
    line 233) → 4,124 (lines 282-345); together 11,104 (61%) → 11,519 (54%).
  - The only change inside either section since `6128275` is HARNESS-154's
    paste of the `--suites` paragraph (`cm.run.suites`, 415 bytes) into
    `## Orchestrating`. No paragraph of either section was moved or copied
    out by 154 or 155: the skill 154 created holds `cm.two-stories` only.
    155's pastes into `lead-po.md` (`ru.bootstrap` at line 37, `ru.models`
    at lines 133-165) are outside both sections and are not touched.
  - Registry: 28 rules and 91 units today, three with `lead-po.md` as a
    home (`cm.run.suites`, `ru.bootstrap`, `ru.models`). After: 38 and 114.
  - Six suites pin the moved text, not five: `phase.test.sh` line 212 reads
    `lead-po.md` for `bash scripts/plan.sh after`. Added to `touches:`.
  - Next free release: 179. No unmerged branch holds a `VERSION` above 178.
  - `bash scripts/plan.sh conflicts`: CONFLICT with 157, 162, 163, 164, 166
    and 168 (all on `VERSION` and the floors files; 164 also on
    `procedure.test.sh` and `reporting.test.sh`). One at a time.
- **`epic:` is empty**, so there is no epic done-when to read these
  criteria against, and closing the story recommends no audit.
- **PO decisions written in as recommended at the re-plan, each open until
  the user confirms it; none may change after PLANNED without an
  `## Amendments` entry.**
  - **PO-1 (AC-1).** The `--suites` paragraph is inside `## Orchestrating`
    and is already `cm.run.suites/1`, with `role:lead-po`. It is not cut a
    second time and it stays in `lead-po.md`: 23 new units, not 24.
  - **PO-2 (C-2).** `po.orch.claim` gains `orchestrator:PLANNED`: the
    `**PLANNED → RED.**` block is where the test-developer's report is
    checked.
  - **PO-3 (AC-3).** "Expected value unchanged" could not hold where the
    expected line names `lead-po.md` or `## Orchestrating`. Now: same
    needles, same verdict, the name of what is read may change; six suites;
    each pin reads its rule's registry home; none retired.
  - **PO-4 (AC-4, C-4).** `## When you are dispatched inside a story` does
    change, by C-4's one sentence, so "unchanged" became a diff read at
    GATES (DV-3). The three paragraphs that stay get a section of their
    own, `## Rules you share with the orchestrator`.
  - **PO-5 (C-6).** HARNESS-155 PO-2's part ceilings leave `rules` 175
    bytes and `RED` 232. This story raises a row it has to exceed; AC-5's
    2,500 per phase is the bound.
  - **PO-6 (AC-5).** 9,500 and 2,500 are kept. Expected saving is about
    10,150 bytes.
  - **PO-7 (AC-2).** The control's line has two shapes, by whether the unit
    was pasted or has a `changed` row; today's-defect control is 26 lines.
  - **PO-8 (AC-6).** Same line, not same sentence: HARNESS-154's scanner.
  - **PO-9 (size).** Kept as one story. The split, if wanted, is
    `po.worktrees` to the skill first, on its own.
- DV-1's target changed from `po.orch.mutation` to `po.orch.discovery`: the
  mutation rung is already in `procedure:rules` and will be a `changed`
  row, whose failure line has another shape; the discovery rung is in no
  part of the procedure today and is certainly pasted.
