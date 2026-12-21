---
id: HARNESS-156
title: The orchestrating rules in lead-po.md move to the procedure the orchestrator is given
slug: the-orchestrating-rules-in-lead-po-md-mo
epic: 
type: feature
status: done
phase: DONE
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

*Amended in RED (2026-12-21, test-developer), with reasons.* The list was
checked against the tree RED started from (HEAD `70a97e8`, which differs from
`6751f37` only in this story file) by `grep -rn` for `lead-po.md`,
`LEADPO`, `LEAD_PO`, `Orchestrating` and `More than one worktree` over
`.claude/` and `scripts/`. One caller was missing, and four re-points are
built differently from the table:

- **Missing: `dispatch`, `adj_problems` (HARNESS-102 AC-1).** It read
  lead-po.md's bullet `- **A claim that the contract is wrong is adjudicated
  by a fresh dispatch` (`po.orch.adjudicate/1`) with `CLAIM_NEEDLES` and
  `LP_CLAIM_NOT` ('reproduce it on different inputs'). Its home,
  `procedure:rules`, holds the bullet advance-story's half of the same guard
  already reads (`procedure_view`'s first `- **A claim that the contract`),
  and the registry's `changed` row names that bullet. A second read of it
  would be the assertion dropped under another name, so `LP_CLAIM_NOT` joins
  `ADV_CLAIM_NOT` on that bullet; lead-po.md is still read for its
  description and dispatch section, which stay. The eight fixture cases that
  read lead-po.md's bullet are gone (they would re-read the same bullet);
  one real-tree control (the phrase written into the real procedure's bullet
  gives exactly advance-story's line) and the retargeted "still says" case
  take their place. `dispatch` keeps its floor: 354 -> 355.
- **`attest`: a guard of its own, `home_problems`.** The two lead-po halves
  left `attest_problems` and `green_close_problems` for `home_problems`,
  which reads the procedure's GATES part (`po.orch.claim`, needle
  `bash scripts/attest.sh check`) and GREEN part (`po.orch.long-runs`,
  `close_story_problem`), each through `procedure_view` and the region
  readers the suite has. Kept apart so a fixture that regresses a region for
  the old guards does not trip these too.
- **`dispatch` S-5: two homes.** The long-run, wait, rung and check needles
  read the procedure's GATES part (from `**GATES → REVIEW.**` to
  `**REVIEW → DONE.**`, procedure.md alone); the joint-run needle reads the
  parallel-stories skill, whole. The joint reason keeps its place in
  HARNESS-135 C-6's order (at most one S-5 line). The GATES part's step 2 is
  the paragraph S-2 also reads; that overlap is the contract's choice of
  home, not a second read of the whole procedure.
- **`phase`, `reporting`, `story`:** the REVIEW part (`phase`, `reporting`:
  `**REVIEW → DONE.**` to `**Returning to RED from GREEN or GATES.**`) and
  the rules part (`story`: `Rules for you as orchestrator:` to
  `Finish by reporting`), cut with awk as `procedure.sh` cuts them, not
  through a stub run of `procedure.sh`. `reporting`'s and `story`'s fixtures
  now carry a `procedure.md`, which `procedure_view` also reads for their
  advance-story site; two of their cases changed to match (handoff).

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

*Amended in RED (2026-12-21), the rows raised.* RED made GREEN's moves by
hand on a scratch copy and measured the parts: `rules` 8,377 (7,144 +
1,233), GATES 14,479 (13,275 + 1,204), GREEN 8,081 (under its 8,797),
REVIEW 3,471 (under 4,602); PLANNED and RED unchanged. Two rows are
raised, to the next hundred: `GATES 13275 6751f37 14500` and
`rules 7144 6751f37 8400`. The per-phase prints on that copy: PLANNED
22,957, RED 17,107, GREEN 22,389, GATES 28,787, REVIEW 17,779, every one
within AC-5's bound (GATES has 63 bytes to spare).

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

*RED's addition (2026-12-21).* The rule's homes, as the registry lists them
and the line prints them: `po.orch.discovery: orchestrator:GATES is not given
.claude/agents/lead-po.md, procedure:GATES`. The paragraph GREEN pastes
into the GATES part opens `- **A claim about what a runner discovers is
checked by running the runner.**` and ends `has the case where a coverage
threshold covered a directory no project ran.` Delete that range, and only
that range, in the GATES part (the copy in `lead-po.md` stays):

    bash scripts/mutate.sh .claude/harness/procedure.md \
      '/^- \*\*A claim about what a runner discovers is checked by running the runner\.\*\*$/,/threshold covered a directory no project ran\.$/d' \
      -- bash scripts/selftest.sh rules-trim

Expected: both real-tree `rules_map_problems` assertions fail with exactly
that line, and every control built on a copy of the real tree (six) shows it
beside its own line: 8 failed. RED ran this on a scratch copy with GREEN's
moves made by hand: 5 lines deleted, `rules-trim: 251 passed, 8 failed`,
restored byte for byte (handoff). It is a claim about the real tree until
GATES runs it there.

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

**Results, GATES (2026-12-21), on the GREEN commit 58f441d.**

*DV-1: passed.* The mutation ran on the real `procedure.md` through
`mutate.sh`, against `bash scripts/selftest.sh rules-trim`. Both real-tree
assertions printed the predicted line, the six copy-based controls carried
it, and the file was restored. `mutate.sh --check` was clean afterwards.

```
=== mutate: .claude/harness/procedure.md (5 line(s) changed by /^- \*\*A claim about what a runner discovers is checked by running the runner\.\*\*$/,/threshold covered a directory no project ran\.$/d) ===
    FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing
         actual:   po.orch.discovery: orchestrator:GATES is not given .claude/agents/lead-po.md, procedure:GATES
    FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing
         actual:   po.orch.discovery: orchestrator:GATES is not given .claude/agents/lead-po.md, procedure:GATES
rules-trim: 251 passed, 8 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_procedure.md.20261221T134935Z.398.bak) ===
```

*DV-2: passed, with one deviation already accepted in `## Notes`.* Both
runs used `VERBOSE=1 bash scripts/selftest.sh attest dispatch phase
procedure reporting story rules-trim`. The "before" run was in a detached
worktree at 70a97e8. Both exited 0. No suite's count went down:

```
suite       before  after
attest      263     265
dispatch    354     355
phase        73      74
procedure   744     744
reporting    31      31
rules-trim  226     259
story       100     103
```

Of 1,791 titles before, 61 are not found unchanged after. Each falls into
one of these groups:

- Renamed only for the file, section or part they read, with the same
  assertion re-pointed. Examples:
  - attest's `lead-po ... ## Orchestrating` became the GREEN and GATES part
    titles.
  - dispatch's `## Orchestrating` / `## More than one worktree` cases became
    the GATES-part and parallel-stories skill cases.
  - phase's `AC-6: lead-po.md names plan.sh after` became `procedure.md,
    its REVIEW part`.
  - The procedure, reporting and story suites' lead-po sites became
    procedure-part sites.
- Changed only in a count or a byte size:
  - rules-trim's 28 rules / 91 units, and its ceilings.
  - procedure's AC-4 byte sizes.
- Changed only in a random temporary path: attest's two
  `CLAUDE_PROJECT_DIR` titles.
- Removed: dispatch's eight `HARNESS-102 AC-1: .claude/agents/lead-po.md's
  contract-is-wrong bullet without ...` cases, which re-read a bullet
  lead-po.md no longer holds. They are replaced by one real-tree control,
  `HARNESS-156 C-5: ... gives exactly advance-story's one line`. The
  "today's words" control drops from 28 to 20 lines for the same reason.
  This is the RED decision recorded in `## Notes`.

*DV-3: passed.* `git diff 70a97e8 -- .claude/agents/lead-po.md`:

```
 .claude/agents/lead-po.md | 168 ++--------------------------------------------
 1 file changed, 4 insertions(+), 164 deletions(-)
+them. The orchestrating rules are in the procedure the orchestrator is given,
+`bash scripts/procedure.sh <id>`. The rules for more than one worktree are in
+`.claude/skills/parallel-stories/SKILL.md`.
+## Rules you share with the orchestrator
```

The removed lines are old 129-131 (C-4 (a)'s sentence) and lines within
167-344 (the two sections), and nothing else. The three kept paragraphs
are unchanged in place.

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
- RED (2026-12-21): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- GREEN (2026-12-21): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- DIFF-REVIEW round 1 (2026-12-21): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override.
- GATES fix, round 1 finding 1 (2026-12-21): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. One sentence was added to the parallel-stories skill's preface; no run was made.
- DIFF-REVIEW round 2 (2026-12-21): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override.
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

All shell, at the level where each rule lives: the registry check
(`rules_map_problems`) over the real tree for AC-1..AC-3, and a re-pointed
pin per suite for AC-3's callers. Every real-tree assertion has a control on
a copy of the real tree or a fixture, and the expected value of each control
is in the handoff.

| AC | Where | What it pins |
|---|---|---|
| AC-1 | `rules-trim`, HARNESS-156 AC-1; `rules-corpus.txt`, 23 lines | each new corpus line is C-2's unit (bytes, opening); `cm.run.suites/1` once; control: one line dropped gives `corpus: 113 units, expected 114` |
| AC-2 | `rules-trim`, HARNESS-153's two real-tree `rules_map_problems` assertions, over the 38-row registry; HARNESS-156 AC-2 | every `po.` unit in its homes (pasted or `changed`), every consumer given its homes; controls: GREEN part without step 4 (one line), today's defect (26 lines) |
| AC-3 | `attest` (`home_problems`), `dispatch` (S-5, `adj_problems`), `phase` (REVIEW part), `procedure` (`h136_ac6_problems`), `reporting` (REVIEW part), `story` (rules part) | each pin that read `lead-po.md`'s two sections reads its rule's registry home |
| AC-4 | `rules-trim`, HARNESS-156 AC-4, C-4 | headings (none old, seven in order), the kept section's three paragraphs, the dispatched section's pointer, every `role:lead-po` unit word for word; control: required_gates paragraph removed |
| AC-5 | `rules-trim`, HARNESS-156 AC-5; HARNESS-154 C-6 ceilings | `lead-po.md` <= 12,019; each phase's print <= baseline + 2,500; control: both sections pasted into `rules` is over for every phase |
| AC-6 | `rules-trim`, HARNESS-156 AC-6 | `old_address_problems <root> lead-po.md 'Orchestrating' 'More than one worktree'` over the real tree; fixture controls |
| AC-7 | `rules-trim`, HARNESS-153's AC-7 assertions, now over the 114-unit registry | unchanged pins, recounted |

## Handoff: RED -> GREEN

Written by the test-developer, 2026-12-21, on HEAD `70a97e8` (which differs
from `6751f37` only in this story file: `lead-po.md`, `procedure.md` and the
parallel-stories skill are byte for byte C-2's and C-6's, so no number in
them is restated). Model: Opus 5.5 (`claude-opus-5-5`), the planned `opus`;
no override in the brief.

**Command.**

    bash scripts/attest.sh -- bash scripts/selftest.sh rules-trim attest dispatch phase procedure reporting story floors

**RED's record.** `last:     5 of 8 harness suite(s) FAILED.` (`status: ok`, `exit: 1`, 290s, tree `503a08a`), log `.claude/state/attest-logs/20261221T075725Z.1844.log`; `attest.sh check` on that command: `fresh`.

`bash scripts/attest.sh -- bash scripts/gates.sh --fast`: `last:     All required gates passed (0 ran, 5 unconfigured, 0 known).` (`exit: 0`, tree `503a08a`), log `.claude/state/attest-logs/20261221T080330Z.834.log`. This repository configures no project gate, so `--fast` runs nothing: the suites above are the only judge, and their shape is the one wanted - every red is a real-tree assertion or a control on a copy of it, no load error, no timeout.

**Per suite** (passed / failed in RED; every FAIL is a real-tree assertion
or a control built on a copy of the real tree, and each fails because the
text has not moved yet; no suite fails to load, nothing unrelated fails):

| Suite | RED | After GREEN's moves by hand (scratch copy) | FAIL titles in RED, and why it is the right failure |
|---|---|---|---|
| `rules-trim` | 246 / 13 | 259 / 0 | (1-2) "AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted / as the template, prints nothing": 18 lines, every one a `po.` unit or rule whose home does not hold it yet (list below). (3-8) HARNESS-153 AC-1 x2, HARNESS-154 AC-5, HARNESS-153 AC-4 and HARNESS-156's AC-2 (PO-7) and AC-4 controls: each copies the real tree, so each prints the same 18 lines beside its own expected line, which it does print. (9-12) AC-4 "no line exactly `## Orchestrating` or `## More than one worktree`", C-4 (PO-4) headings, C-4 (b), C-4 (a): lead-po.md not edited. (13) AC-5 "lead-po.md ... at most 12019": `21519 bytes, over 12019`. |
| `attest` | 264 / 1 | 265 / 0 | "home_problems over REPO_ROOT prints nothing ...": `.claude/harness/procedure.md, its GREEN part: does not say GREEN ends with the attested full run`. The GREEN part says it only in step 4's GATES wording, not as GREEN's close; `po.orch.long-runs/1`'s GREEN needle is that sentence. |
| `dispatch` | 355 / 0 | 355 / 0 | none: every pin it re-points is already true of the GATES part and the skill (passed on arrival; probes below) |
| `phase` | 74 / 0 | 74 / 0 | none: the REVIEW part already names `bash scripts/plan.sh after` (passed on arrival; probe below) |
| `procedure` | 742 / 2 | 744 / 0 | "AC-6 h136_ac6_problems over the real tree prints nothing": `lead-po.md: its ## When you are dispatched inside a story does not name bash scripts/procedure.sh` (C-4 a not written). "HARNESS-150 AC-2 control ... and nothing else": copies the real lead-po.md, so it gains that same line. |
| `reporting` | 30 / 1 | 31 / 0 | "reporting_problems over the real tree prints nothing": `.claude/harness/procedure.md: its REVIEW part does not carry the reference: rules.md, "Reporting to the user"` (`po.orch.close/1` not pasted). |
| `story` | 102 / 1 | 103 / 0 | "story_problems over the real tree prints nothing": `.claude/harness/procedure.md, its rules part: does not read the story by section` (`po.orch.dispatch/1` not pasted). |
| `floors` | 9 / 0 | 9 / 0 | none |

The 18 real-tree lines in RED: `po.orch.dispatch/1,2,3,5,6: not in
procedure:rules`; `po.orch.dispatch/4,7,8: its changed text is not in
procedure:rules`; `po.orch.close/1: not in procedure:REVIEW`;
`po.orch.long-runs/1: its changed text is not in procedure:GREEN`;
`po.worktrees/1..6: not in .claude/skills/parallel-stories/SKILL.md`;
`po.orch.claim: orchestrator:GATES is not given procedure:PLANNED,
procedure:RED, procedure:GREEN, procedure:GATES`; `po.orch.discovery:
orchestrator:GATES is not given .claude/agents/lead-po.md, procedure:GATES`.
That list is the whole of GREEN's job in the procedure and the skill.

**What GREEN writes, and where (the shape the tests pin).** A "verbatim"
unit is the corpus line's text (`.claude/tests/rules-corpus.txt`, the
23 `po.` lines); the check normalises whitespace, so line breaks are free,
words are not. A needle is the `changed` row's fourth field in
`.claude/tests/rules-map.conf`, matched as a substring of the normalised
part: write it exactly, punctuation included.

1. **`procedure.md`, the `rules` part** (`Rules for you as orchestrator:` to
   `Finish by reporting`): `po.orch.dispatch/1`, `/2`, `/3`, `/5`, `/6`
   verbatim, and the three reworded rows' needles `/4`, `/7`, `/8` (C-3's
   trap: `/7` is the agent's fact, not "you"; `/8` drops the paragraph's
   case). `/1` names `bash scripts/story.sh section`, which `story` reads in
   this part. RED placed the block just before the `rules` part's model
   paragraph ("The roles split by kind of work"); the place is yours.
   `po.orch.lock/1`, `adjudicate/1`, `mutation/1`: already said, nothing to
   write.
2. **The REVIEW part** (`**REVIEW → DONE.**` to `**Returning to RED from
   GREEN or GATES.**`): `po.orch.close/1` verbatim. It carries
   `` `rules.md`, "Reporting to the user" ``, which `reporting` reads there.
3. **The GREEN part**: `po.orch.long-runs/1`'s GREEN needle as a paragraph
   of its own (`The full gate run is GREEN's closing run, ...already judged
   the code GATES holds.`). `attest`'s `home_problems` needs a block saying
   GREEN ends with `bash scripts/attest.sh -- bash scripts/gates.sh`, and one
   with `bash scripts/attest.sh check -- bash scripts/gates.sh` and
   `not \`fresh\``: this paragraph is both. RED put it after step 5, so the
   numbered steps `attest` and `dispatch` read in order are untouched. Do not
   edit step 4: it is `po.orch.claim/2`'s GREEN needle and AC-2's control
   deletes it.
4. **The GATES part**: `po.orch.claim/1`, `po.orch.claim/2` and
   `po.orch.discovery/1` verbatim (no `changed` row for GATES: the part does
   not say them). RED put them at the end of the part. `claim/1` opens
   "Verification is a ladder, and every rung is something you run, or have
   run" - not the old rung sentence `dispatch` refuses.
5. **`.claude/skills/parallel-stories/SKILL.md`**: `po.worktrees/1` to `/6`
   verbatim. `/1` and `/6` say "as above" of text that was in lead-po.md;
   you may add words around them (the check needs only the units).
   `dispatch` refuses "Dispatch `bash scripts/gates.sh` there" anywhere in
   the skill; `/6` says "run `bash scripts/gates.sh` there", which is fine.
6. **`lead-po.md`** (C-4): headings in this order, each once: `## You
   write`, `## Skills you rely on`, `## Interviewing`, `## Decomposing`,
   `## When you are dispatched inside a story`, `## Rules you share with
   the orchestrator`, `## When you are blocked`. In the dispatched section,
   the sentence that names `## Orchestrating` goes, and the section names
   both `bash scripts/procedure.sh` and
   `.claude/skills/parallel-stories/SKILL.md`. The shared section holds
   exactly three paragraphs, in this order: `cm.run.suites/1` (its six lines
   as they are), `po.orch.discovery/1`, `po.orch.required-gates/1`. At most
   12,019 bytes with CRs removed (RED's version: 11,082).
7. **`VERSION`**: 179.

Not constrained: where in each part a pasted unit goes (except item 3's step
4), the wording around the skill's units, the two sentences' wording in C-4
(a) beyond the two names, and the paragraph order inside the `rules` part.

**The bounds, measured on RED's scratch copy with items 1-6 made by hand.**
lead-po.md 11,082 (bound 12,019). Prints: PLANNED 22,957 (24,224), RED
17,107 (18,374), GREEN 22,389 (23,271), GATES 28,787 (28,850: 63 to spare),
REVIEW 17,779 (18,677). Parts: `rules` 8,377 and GATES 14,479; RED raised
their `H154_PART_CEILS` rows to 8,400 and 14,500 (C-6, amended). **GATES is
tight**: anything you add to the GATES part, `rules`, `head`, `returns` or
`finish` beyond the verbatim units comes out of 63 bytes. If the units will
not fit, that is C-6's stop: an `## Amendments` question, not a shorter
paste.

**Controls, expected values.** Every control below ran in RED (nothing fails
to load here) and again on the scratch copy; GREEN confirms each against the
real files.

| Control | Expected | RED measured |
|---|---|---|
| `rules-trim` AC-1: corpus without `po.orch.lock/1` | first line `corpus: 113 units, expected 114` | as expected (passes) |
| AC-2 (PO-7): GREEN part without step 4 (`H156_STEP4_FIRST` to `_LAST`) | exactly `po.orch.claim/2: its changed text is not in procedure:GREEN` | that line plus the 18 (RED); exactly that line on the copy |
| AC-2 today's defect: units appended to a copy of lead-po.md, every `po.` rule homed there, their `changed`/`pointer` rows dropped | 26 `is not given` lines (5+5+1+2+4+5+1+1+1, and 1 for `po.worktrees`) | 26, exactly (passes in RED and on the copy) |
| AC-4: required_gates paragraph removed from lead-po.md | exactly `po.orch.required-gates: role:lead-po is not given .claude/agents/lead-po.md, procedure:PLANNED` | that line plus the 18 (RED); exactly that line on the copy |
| AC-5: both sections pasted after the `rules` marker | every phase over its bound | all five over (passes) |
| AC-5: what was pasted | 11,353 bytes (C-2's 24 units, normalised; the 11,519 of C-6 is the sections with headings and breaks) | 11,353. RED's first title said 11,519 and failed on 11,353; the title was wrong, not the units: corrected before RED ended |
| AC-6: fixture lines naming lead-po.md and a heading | one line per file | as expected (passes) |
| HARNESS-154 AC-5: trigger line deleted from CLAUDE.md | `cm.two-stories: ...` and now `po.worktrees: no line in the always-loaded text points at .claude/skills/parallel-stories/SKILL.md` | both lines plus the 18 (RED); both, exactly, on the copy |
| `attest` `home_problems`: compliant tree / claim only outside GATES / no GATES paragraph / GREEN part with lead-po's long-run text / without the record check / sentences only outside | silent / `procedure.md, its GATES part: does not check the record` / `procedure.md: has no **GATES → REVIEW.** part` / `..., its GREEN part: does not say GREEN ends with the attested full run` / `... does not say GATES runs the full gates again only when the record is not fresh` / the first GREEN line | all as expected |
| `dispatch` S-5 over copies of the real files: wait paragraph last in GATES / at the head of REVIEW / old rung in / out / joint sentence in the skill / in procedure.md / no skill | the wait line / silent / the rung line / silent / the joint line / silent / `SKILL.md: file is missing` | all as expected |
| `dispatch` adj: `reproduce it on different inputs` written into the real procedure's claim bullet | exactly advance-story's `still says` line | as expected |
| `phase`: `plan.sh after` changed in the real REVIEW part alone | part silent, whole file still names it | `silent|names` |
| `reporting`: reference only after the REVIEW part / no REVIEW line | `procedure.md: its REVIEW part does not carry the reference: ...` / `procedure.md: has no line beginning **REVIEW → DONE.**` | as expected |
| `story`: needle only before / only after the rules part / no rules line | the rules-part line / same / `procedure.md: has no Rules for you as orchestrator: part` | as expected |

**Passed on arrival, and what earns each.** Each was probed with
`scripts/mutate.sh` against the real `procedure.md`, one run of the one
suite, restored and verified byte for byte (`mutate.sh --check`: clean):

    attest: '/^\*\*GATES → REVIEW\./,/^\*\*REVIEW → DONE\./s/attest\.sh check/attest.sh CHECK/g' (2 lines)
      FAIL home_problems over REPO_ROOT prints nothing ...
           actual:   .claude/harness/procedure.md, its GATES part: does not check the record
      attest: 264 passed, 1 failed
    phase: '/^\*\*REVIEW → DONE\./,/^\*\*Returning to RED from GREEN or GATES\./s/plan\.sh after/plan.sh AFTER/g' (3 lines)
      FAIL AC-6: .claude/harness/procedure.md, its REVIEW part names bash scripts/plan.sh after
      phase: 72 passed, 1 failed
    dispatch: '/^\*\*GATES → REVIEW\./,/^\*\*REVIEW → DONE\./s/run_in_background/run_in_the_background/g' (1 line, 421)
      FAIL dispatch_problems over the real tree prints nothing ...
           actual:   .claude/commands/advance-story.md: the self-test step does not run the self-test itself
           .claude/harness/procedure.md, its GATES part: does not run the long runs itself

(The dispatch probe also turns the seven `rt-` controls red, because they
copy the mutated file: 347 passed, 8 failed.) The `dispatch` wait, rung,
joint and missing-skill reasons are earned by the seven `rt-` controls over
copies of the real files; the merged adjudication needle by its real-tree
control. `rules-trim`'s AC-1 assertions pass in RED by construction (RED
wrote the corpus); their control is the 113/114 line. HARNESS-156 AC-6 was
red at RED's first run (`attest`, `dispatch` and `reporting` held lines
naming lead-po.md and the old headings) and went green when RED re-pointed
them: that is its observed failure.

**DV-1 stand-in (not DV-1).** On the scratch copy, DV-1's expression (in
`## Deferred verifications`) deleted 5 lines and gave `rules-trim: 251
passed, 8 failed`, both real-tree assertions printing exactly
`po.orch.discovery: orchestrator:GATES is not given .claude/agents/lead-po.md,
procedure:GATES`; restored byte for byte. **DV-1, DV-2 and DV-3 are GATES'.
RED did not run them on the real tree and does not claim them.** For DV-2,
the titles RED changed, before -> after, are all of the form "names the
file, section or part read, or a count": `rules-trim` (38 rule rows, 114
units, 17 other rows; RULE_CONSUMERS 38; "all 38 rows"; AC-6 trace "7 over
the 114-unit real tree"; HARNESS-154 AC-5 "the pointer lines"; HARNESS-154
C-6 ceilings), `attest` (the five lead-po titles become `home_problems`'
seven), `dispatch` (real tree, the five-files list, the S-5 titles naming
the GATES part or the skill, the adj real-tree title and the HARNESS-102
"today" count 28 -> 20), `phase` (the third site), `procedure` (the
titles naming the dispatched section), `reporting` (AC-5's describe and two
titles), `story` (the titles naming the rules part). DV-2 compares the
full lists.

**C-5 checked against the tree.** Done, by `grep -rn` over `.claude/` and
`scripts/` for `lead-po.md`, `LEADPO`, `LEAD_PO`, `Orchestrating` and
`More than one worktree`. One caller was missing: `dispatch`'s
`adj_problems` (lead-po.md's contract-is-wrong bullet). C-5 is amended in
place with how it and four other re-points were built; read that block
before you start. Callers found and left alone, because they read lead-po.md
for text that stays: `dispatch`'s `row_problems` (`DIFF-REVIEW row`, the
model split), `tools_problems`, `adj_problems`' description and dispatch
section; `selftest-needed`'s `H154_SUITES_HOMES`; `plan`, `policy`,
`boundaries`, `shipped-docs`, `refresh`, `security-audit` and
`check-boundaries.sh`, `plan.sh`, `new-story.sh` (none reads either section).
C-1 (a) re-checked: no `agent:` key in any command, and neither
`CLAUDE.md` nor `procedure.md` nor the two commands name `lead-po.md`.

**Contract amendments RED made, in place:** C-5 (the missing caller; the
four re-points), C-6 (the two part ceilings raised, with the measured
prints), DV-1 (the line's homes and the `mutate.sh` expression). Not amended
but RED's judgement under C-3, for the diff reviewer: the 15 `changed` rows
in `rules-map.conf` with their whys. `po.orch.claim` is `changed` in
PLANNED, RED and GREEN (each part's own check sentences) and pasted in
GATES; `po.orch.long-runs` is `changed` in both its homes, the GREEN needle
being new text GREEN writes.

**Doubt, for the orchestrator.** `dispatch`'s HARNESS-102 block lost eight
assertions (seven needle cases and one "no bullet" case over lead-po.md's
bullet) because that bullet is gone and its home is the bullet the
advance-story half already reads. Its forbidden phrase still runs, on that
bullet, with a real-tree control; the floor did not fall (354 -> 355). If
AC-3's "every assertion C-5 lists still runs" is read to cover a caller C-5
did not list, this is the place to say so.

**Files RED touched.** `.claude/tests/rules-corpus.txt`,
`.claude/tests/rules-map.conf`, `.claude/tests/rules-trim.test.sh`,
`.claude/tests/attest.test.sh`, `.claude/tests/dispatch.test.sh`,
`.claude/tests/phase.test.sh`, `.claude/tests/procedure.test.sh`,
`.claude/tests/reporting.test.sh`, `.claude/tests/story.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` (floors:
rules-trim 259, attest 265, dispatch 355, phase 74, story 103; procedure 744
and reporting 31 unchanged), and this story (Contract C-5, C-6, DV-1, Test
plan, this handoff).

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

### Round 1 (2026-12-21, HEAD 92ca12f)

The reviewer was a `lead-po` on the DIFF-REVIEW row, planned on `fable`,
resolved Fable 5.2 (`claude-fable-5-2`). It changed no file and ran no suite.

What this change does: It takes the `## Orchestrating` and `## More than
one worktree` sections out of `.claude/agents/lead-po.md` (21,519 to
11,082 bytes). The orchestrating rules now sit in the parts of
`.claude/harness/procedure.md` that `scripts/procedure.sh` prints for the
phase that acts on them, and the six worktree paragraphs sit in
`.claude/skills/parallel-stories/SKILL.md`. Three paragraphs stay in
lead-po.md under `## Rules you share with the orchestrator`, and the
registry, corpus and six suites are re-pointed to the new homes.

Load assumed: one orchestrating session per worktree, reading one phase's
print per turn.

**Must fix:**

1. **"as above" in the skill's Two-PRs rule now points at the wrong
   instruction** (`.claude/skills/parallel-stories/SKILL.md:68-70` and
   `:121-122`).
   - **What this is:** The moved paragraph "Two PRs at REVIEW" says: "Run
     `bash scripts/gates.sh` there, as above, commit its record". In
     lead-po.md, "above" was the long-runs paragraph: you start the full
     gate run yourself, through `bash scripts/attest.sh --` with
     `run_in_background`, and check it with `attest.sh check`.
   - **Problem:** The new preface explains "as above" only in the first
     rule (the one-story dispatch). For the second, nothing above it in the
     skill says how to run the gates. The nearest text above that names
     `gates.sh` is "Dispatching into a worktree", so the reference now reads
     as "dispatch it". That is the instruction HARNESS-135 removed. The
     REVIEW print carries no how-to either: it holds no `run_in_background`
     (only the GREEN and GATES prints do). RED's handoff, item 5, named both
     `/1` and `/6` as saying "as above"; GREEN covered `/1` only.
   - **Fix:** In `.claude/skills/parallel-stories/SKILL.md`, extend the
     preface under `## Holding the worktrees together` by one sentence: in
     "Two PRs at REVIEW", "as above" means the way the procedure's
     GREEN → GATES step 5 runs the full gates. That is, yourself, through
     `bash scripts/attest.sh -- bash scripts/gates.sh` with the Bash tool's
     `run_in_background`, then checked with
     `bash scripts/attest.sh check -- bash scripts/gates.sh`. Leave the six
     pasted units word for word, and do not write the words "Dispatch
     `bash scripts/gates.sh` there". No test file changes, and
     `procedure.md` is untouched.
   - **If we skip it:** An orchestrator with two PRs open either dispatches
     the joint gate run or runs it in the foreground unattested, where a
     tool timeout can kill it.
   - **Route:** GATES

Checked and clean:
- **Per-phase delivery.** Every phase's print holds the dispatch block.
  GATES holds the ladder and the discovery bullet, REVIEW the closing
  paragraph, GREEN the closing-run paragraph.
- **The fifteen `changed` rows.** One cross-reference is dropped
  ("`story-authoring` carries the case where it was right"). It is not a
  rule, and putting it back would spend about 55 of GATES' 63 spare bytes.
- **Part cuts.** The awk and bash cuts use `procedure.sh`'s marker lines,
  each with an inside/outside control.
- **Re-pointed needles.** The `story` and `reporting` pins match only the
  pasted text, so they can fail. The `phase`, `attest` (GATES part) and
  `dispatch` S-5 pins are as strong as the old ones were.
  `rules_map_problems` pins every pasted unit word for word.
- **Stale references.** No file outside the tests names either old heading.

Verdict: fix 1 first.

Classification of the Fix's path (orchestrator, 2026-12-21):
`harness	.claude/skills/parallel-stories/SKILL.md`. The lock permits it in
GATES, so the `GATES` label is followed.

### Round 2 (2026-12-21, HEAD 92ca12f plus the staged fix)

The reviewer was a `lead-po` on the DIFF-REVIEW row, planned on `fable`,
resolved Fable 5.2 (`claude-fable-5-2`). It changed no file and ran no
suite.

What this change does: It adds one sentence to the preface under
`## Holding the worktrees together` in the parallel-stories skill. The
sentence says what "as above" means in "Two PRs at REVIEW": the
orchestrator runs the full gates itself, as the procedure's GREEN → GATES
step 5 does. This is the fix round 1's finding 1 asked for.

No findings. Checked:
- **The fix matches the finding.** It names the attested run,
  `run_in_background` and the check.
- **Step 5 says what the sentence claims.** `bash scripts/procedure.sh
  HARNESS-156 --parts GREEN` prints it. The REVIEW print still holds no
  `run_in_background`, so the pointer is needed.
- **The six pasted paragraphs are unchanged.** The diff is six lines
  added, none removed.
- **The phrase `dispatch.test.sh` refuses is absent.**
- **No other reference is made wrong.** The skill's only other "as above"
  is the one the sentence now covers.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-21T14:28:23Z
    commit: 92ca12f (working tree had uncommitted changes)
    tree:   c715451226c684d80c050075645771df8ccb36c8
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
- RED verified by the orchestrator (2026-12-21). `attest.sh check` was
  `fresh` for both runs on tree 503a08a, so neither was re-run. The suite
  run exited 1 with `5 of 8 harness suite(s) FAILED.` Its log
  (`attest-logs/20261221T075725Z.1844.log`) shows 18 FAILs, every one a
  real-tree assertion or a control built on a copy of the real tree,
  failing because the text has not moved yet:
  - rules-trim: 13
  - procedure: 2
  - attest, reporting and story: 1 each

  dispatch (355), phase (74) and floors (9) passed. The log shows no load
  error and no timeout. `gates.sh --fast`: exit 0, with 0 gates run and 5
  unconfigured. `mutate.sh --check` was clean.
- The RED report's decision on dispatch's `adj_problems` is accepted, and
  needs no ruling before GREEN. lead-po.md's contract-is-wrong bullet moves
  into the procedure's rules-part bullet, which advance-story's half of
  `adj_problems` already reads. So adding lead-po's forbidden phrase to that
  half's list keeps every check AC-3 protects. The eight fixture lines
  dropped from the "today's words" control described a bullet lead-po.md
  will no longer hold. C-5 was amended in place, with its reason, as RED may.
- GREEN verified by the orchestrator (2026-12-21). `attest.sh check` was
  `fresh` for both closing runs on tree e79b1f7, so neither was re-run:
  - The judging suites exited 0 with `8 harness suite(s) passed.`, every
    floor met. Log: `attest-logs/20261221T092011Z.147632.log`.
  - `gates.sh` exited 0 with `All required gates passed (0 ran, 7
    unconfigured, 0 known).`. Log: `attest-logs/20261221T092611Z.168002.log`.

  `lead-po.md` is 11,082 bytes, against a bound of 12,019. Its headings now
  have `## Rules you share with the orchestrator` where `## Orchestrating`
  was, and no `## More than one worktree`. The GATES print is 28,787 bytes,
  63 under its bound. `mutate.sh --check` was clean.

  Placement note: the GREEN part's long-runs paragraph sits one paragraph
  after RED's planned spot, after "When it exits", so that "When it exits"
  still refers to step 5's run. No test or size is affected. DV-1..3 and the
  `--changed` self-test are left to GATES.
- GATES (2026-12-21): GREEN's full gate run stands, tree c715451226c684d80c050075645771df8ccb36c8; not run again.
- Floor suites before `--changed` (GATES → REVIEW, 2026-12-21), each run on
  its own: attest, dispatch, floors, phase, rules-trim and story each ended
  `1 harness suite(s) passed.`
- Self-test at GATES → REVIEW (2026-12-21), on tree 31681d3 (the round-1
  fix included):
  - header: `selftest: --changed — 21 of 38 suite(s) selected: attest boundaries dispatch doctor floors grep-count lib phase plan policy procedure refresh reporting rules-trim run-queue security-audit selftest-needed shipped-docs sigpipe story worktree`
  - `exit:     0`, `duration: 1124s`, `last:     21 harness suite(s) passed.`
  - `attest.sh check`: `fresh`.
- GATES (2026-12-21): the round-1 fix moved the tree. I ran the full gates
  myself with `bash scripts/attest.sh -- bash scripts/gates.sh` on tree
  31681d3: `exit: 0`, `All required gates passed (0 ran, 7 unconfigured, 0
  known).`, `fresh`. Round 2 reviewed the fix: `Verdict: Ship.`
- DONE (2026-12-21): PR #253 merged 2026-12-21T16:12:34Z, merge commit
  aff5a65. No comments or reviews. CI on the PR:
  - `boundaries` passed in 8s.
  - `gates` passed in 2m46s, of which the self-test step took 2m40s
    (14:30:06 to 14:32:46).
  - The job sets no `timeout-minutes`, so it runs under GitHub's default and
    is far from any limit.
