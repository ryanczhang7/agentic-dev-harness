---
id: HARNESS-153
title: Every always-loaded rule has an id, its consumers and a home, and a check fails when one is lost or unreachable
slug: every-always-loaded-rule-has-an-id-its-c
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-153-every-always-loaded-rule-has-an-id-its-c
depends_on: []      # none. HARNESS-154, 155 and 156 depend on this one. It shares the floors files and VERSION with HARNESS-147 to 152 and 157 to 160: collisions, which touches: declares
touches: [.claude/tests/rules-map.conf, .claude/tests/rules-corpus.txt, .claude/tests/rules-trim.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the rules-trim suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10
(evidence CX-1): `CLAUDE.md` plus `rules.md` is 38,072 bytes, sent on every
call of every agent, and a large share of it serves one phase or one role.
The decision to move that share is settled. **This story moves nothing.** It
builds the check that makes the moves safe, and HARNESS-154, 155 and 156 make
the moves under it.

**The risk the moves carry.** A rule ends up in a file the agent acting under
it does not read, and nothing notices. No suite reads `CLAUDE.md` to decide a
verdict, so a lost or misplaced rule fails no test today.

**What this story adds.** Three things, all under `.claude/tests/`:

- a **corpus**: every paragraph of today's `CLAUDE.md` and `rules.md`, one
  per line, each under a stable unit id;
- a **registry**: for each rule, who acts under it (its consumers) and which
  file holds it (its home);
- a **check**, in the `rules-trim` suite that already reads `rules.md`:
  every corpus unit is still present in a declared home (nothing lost), and
  every home is one its consumers are given without choosing to read it, or
  one the always-loaded text points at by name (nothing unreachable).

A rule whose consumers are unclear is recorded as `unclear`, and the check
refuses to let it leave the always-loaded text.

**What counts as "given".** Measured, not assumed (audit CX-2, CX-3):

| Home | Who is given it | Evidence |
|---|---|---|
| `CLAUDE.md`, `rules.md` | every agent, every call | the first request of every subagent opens with both |
| `.claude/agents/<role>.md` | that role, every call | it is the subagent's system prompt |
| a part of `procedure.md` | the session running `/advance-story` or `/complete-story`, in that phase | `procedure.sh` prints it |
| a skill | whoever chooses to load it | 90 of 94 `test-developer` dispatches loaded `tdd-cycle`; 14 of 151 `feature-developer` dispatches did |

So a skill is never a sufficient home by itself. It counts only as a
**pointer** home: the always-loaded text keeps one line that names the file
and the event at which to read it.

**Is anything weaker? No.** No file an agent reads changes in this story.
The check is static text comparison in a suite that already runs.

**Per-run cost.** A few hundred substring tests in bash and at most ten
processes per `rules-trim` run, bounded by AC-6. Nothing is added to a gate
run, a hook call or a CI step.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh rules-trim`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (the corpus is today's text)** — Given the baseline commit named in
  Contract C-1, when the suite reads `.claude/tests/rules-corpus.txt`, then
  it holds exactly one line per paragraph unit (C-2) of the baseline's
  `CLAUDE.md` and `.claude/harness/rules.md`, in file order, each line
  `<unit id><TAB><normalised text>`, with no unit id repeated, and the count
  equals the number the suite pins. *Control:* a fixture corpus with one line
  removed gives exactly one line, `corpus: <n> units, expected <N>`; a
  fixture with a repeated unit id gives exactly one line,
  `<unit id>: listed twice`.
- **AC-2 (nothing is lost)** — Given a tree, when the check runs, then every
  corpus unit's normalised text is found in the normalised text of at least
  one home its rule declares, or the unit has a `changed` row (C-4) whose
  needle is found in a declared home. The real tree prints nothing.
  *Controls,* each over a fixture that is otherwise compliant and each giving
  exactly one line: a unit's paragraph deleted from its home
  (`<unit id>: not in <homes>`); the same paragraph present only in a file
  that is not a declared home (the same line: presence elsewhere does not
  count); a `changed` row whose needle is absent
  (`<unit id>: its changed text is not in <home>`).
- **AC-3 (nothing is unreachable)** — Given the registry, when the check
  runs, then for every rule and every consumer it names, at least one
  declared home that delivers to that consumer (C-5's table) holds every unit
  of the rule. The real tree prints nothing. *Controls,* one line each: a
  rule with consumer `role:test-developer` whose only home is
  `.claude/agents/feature-developer.md`
  (`<rule id>: role:test-developer is not given <homes>`); a rule with
  consumer `all` whose only home is `procedure:GATES`; a rule with consumer
  `unclear` whose home is anything but `CLAUDE.md` or `rules.md`; a rule
  split so that one of its units is in a delivering home and another is not.
- **AC-4 (a pointer is a line that names the file)** — Given a rule whose
  home is a pointer home, when the check runs, then the always-loaded text
  holds the rule's trigger line and that line contains the home's path.
  *Controls,* one line each: the trigger line absent
  (`<rule id>: no line in the always-loaded text points at <path>`); the
  trigger line present but naming another path; a pointer home declared for
  a rule whose consumers include `all` or `unclear`.
- **AC-5 (the registry is closed and recorded twice)** — Given the registry,
  when the check runs, then every unit's rule has exactly one `rule` row,
  every `rule` row has at least one unit, every consumer and home token is
  one C-5 lists, and the real tree's `rule` rows equal the list the suite
  itself carries, row for row. *Controls,* one line each: an unknown
  consumer token; an unknown home token; a unit whose rule has no row; and,
  over the real registry with one rule's `role:` consumer deleted, the
  equality assertion fails. A consumer dropped to make a move pass is then
  an edit in two files, as a lowered floor is.
- **AC-6 (it costs processes, not time, and few)** — Given the real tree,
  when the check function runs under `set -x`, then it starts at most 10
  external processes, and the number does not grow with the corpus.
  *Control:* the same counter over a loop that runs `grep` once per unit
  reports at least the unit count, so the counter can see a per-unit fork.
- **AC-7 (a consumer's own `CLAUDE.md` is not judged)** — Given a tree that
  `left_reading` calls `bootstrapped` or `adopted`, when the check runs,
  then a unit whose only home is `CLAUDE.md` is not judged, through
  `left_pin` (exactly one assertion on every reading), and a unit homed in a
  file a refresh replaces is judged as on the template. *Control:* a
  bootstrapped fixture whose `CLAUDE.md` lacks a unit prints nothing; the
  same fixture with a unit deleted from `rules.md` prints that unit's line.

## Contract

**Writes:** `.claude/tests/rules-map.conf`, `.claude/tests/rules-corpus.txt`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not. An amendment that changes how many assertions see a verdict restates
DV-1's and DV-3's expected counts in the same edit.

Every line number and value below was read on `7591d0f` (release 175),
2026-12-10, in the story's worktree.

**C-0. The phases, since the check lives in a suite.** Every Writes path
classifies as `harness` (`bash scripts/classify.sh <path>`, all seven), so
the lock lets any phase write any of them and the split is by decision, not
by the lock. The check is a function in a `.test.sh` file, which the Feature
Developer does not write and GREEN does not change. So this story has the
shape of HARNESS-092 (its Notes, decision 3) and HARNESS-171 (its C-5):

| Phase | What happens |
|---|---|
| RED | writes everything in **Writes** except `VERSION`, in two steps. **Step 1:** the two data files, the pinned constants and every assertion, with `rules_map_problems` and `rules_map_rows` not yet defined; run `bash scripts/selftest.sh rules-trim` and keep the output. Every control that expects a line is red (an undefined function prints nothing on stdout), and every assertion that expects silence passes: paste both lists into the handoff. That run is the controls' "watched to fail". **Step 2:** write the two functions; the suite goes green; raise the floors (C-6) |
| GREEN | changes no file but `.claude/harness/VERSION` (C-6), makes the closing full gate run, and shows `git diff <RED commit> -- .claude/tests` empty |
| GATES | the orchestrator runs DV-1, DV-2 and DV-3 and pastes the results |

The assertions that expect silence (the real tree, the compliant fixture)
passed in step 1 with no check behind them. They are earned by DV-1 on the
real tree and, on the fixture, by the controls built from it.

**C-1. The baseline.** `7591d0f` (release 175). `git diff 6128275 7591d0f --
CLAUDE.md .claude/harness/rules.md` is empty, so the text is the one this
story was planned against: `CLAUDE.md` 14,085 bytes and 246 lines,
`.claude/harness/rules.md` 23,987 bytes and 370 lines, 38,072 bytes
together. If either file differs from `7591d0f` when RED starts, RED says so
and uses the newer text, and every count in C-2 and C-3 is re-measured.

**C-2. A paragraph unit.** Read each file a line at a time with a trailing
CR removed. Outside a fence:

- a blank line ends the current unit;
- a column-0 line beginning `#` is a heading: it ends the current unit and
  is not a unit, because headings change when text moves;
- a column-0 line beginning `- `, or digits then `. `, starts a new unit: a
  top-level list item is a unit of its own, with its indented continuation
  lines and nested items. (Changed at this re-check, Notes decision 2:
  without it `# Non-negotiables`, lines 179-303, is one unit of 125 lines.)

A line beginning three backticks opens or closes a fence. Inside a fence
only a blank line ends a unit; the fence lines belong to the units they
touch. Normalised text is the unit's lines joined with one space, every run
of space, tab and CR made one space, leading and trailing space removed. A
home's normalised text is its whole file treated the same way, so a
paragraph re-wrapped or re-indented at its new home is still found.

**The seven sentence cuts.** Some units hold sentences with different
consumers. Each cut below starts a new unit at the words given, which occur
exactly once in `rules.md`; the unit before it ends at the word before.
There are no cuts in `CLAUDE.md`.

| Line | A new unit starts at | What it separates |
|---|---|---|
| 22 (mid-line) | `That is the only time` | the bootstrap exception's first two sentences, to "directly, under SCAFFOLD.", are `all`; the rest is its price, `ru.bootstrap` |
| 84 | `The roles split by kind of work,` | the section's first sentence (lines 82-83, which the five agent files cite as "`rules.md` says why") is `all`; the rest is `ru.models` |
| 208 | `Four in one day, across two repositories` | history (208-209) |
| 210 | `Three defences, cheapest first:` | the rule resumes (210-217) |
| 226 | `Three in one round, in this repository,` | history (226-228) |
| 229 | `None of the three was reachable from the fixtures.` | the rule resumes (229-245): it holds the method, "mutate a REAL line" |
| 246 | `**This is law rather than a comment beside the mechanism` | history (246-250) |

Unit ids are `<rule id>/<k>`, `k` from 1 in file order within the rule. A
rule's units need not be adjacent.

**Counts, by the planner's own awk (not handed to RED).** Without the cuts:
36 units in `CLAUDE.md`, 48 in `rules.md`, 15 headings, 36,731 bytes of
normalised text. Each cut adds a unit and removes one joining space, so:
**91 units** (36 and 55) and 36,724 bytes. RED cuts the corpus with its own
script and pins what it measures as `RULES_MAP_UNITS`. A difference from 91
is reconciled against this block's text before RED ends, never averaged,
and the handoff says which reading was wrong.

**C-3. Rules, consumers and homes (settled: read out, do not re-derive).**
28 rules. In this story every `cm.` rule's home is `CLAUDE.md` and every
`ru.` rule's is `rules.md`. Rows are in the order of each rule's first unit,
which is the order of the registry and of the list the suite carries.

| Rule id | Units | Lines | Consumers |
|---|---|---|---|
| `cm.intro` | 2 | `CLAUDE.md` 3-5, 7 | `all` |
| `cm.loop` | 2 | 11-24, 26-28 | `all` |
| `cm.law` | 6 | 32-56, one per numbered item | `all` |
| `cm.phase-lock` | 2 | 60-71, 73-79 | `all` |
| `cm.two-stories` | 12 | 83-139, all of `## Two stories at once` | `on-event:second-worktree` |
| `cm.where` | 1 | 143-150 | `all` |
| `cm.run` | 3 | 154-155, 157-186, 232-233 | `all` |
| `cm.run.mutate` | 1 | 188-192 | `unclear` |
| `cm.run.suites` | 1 | 194-199 | `orchestrator:GATES`, `role:test-developer`, `role:lead-po` |
| `cm.run.code-vs-commit` | 1 | 201-205 | `unclear` |
| `cm.run.ci-local` | 1 | 207-216 | `unclear` |
| `cm.run.fast` | 1 | 218-223 | `role:test-developer`, `role:feature-developer`, `orchestrator:RED`, `orchestrator:GREEN` |
| `cm.run.queue` | 1 | 225-230 | `unclear` |
| `cm.context` | 1 | 237-239 | `all` |
| `cm.reporting` | 1 | 243-246 | `all` |
| `ru.path-ownership` | 4 | `rules.md` 3-8, 10-16, 18-22 to "directly, under SCAFFOLD.", 30-38 | `all` |
| `ru.bootstrap` | 1 | 22-28 from "That is the only time" | `role:lead-po` |
| `ru.portability` | 1 | 40-45 | `unclear` |
| `ru.classify` | 6 | 47-48, 50-52, 54-57, 59-62, 64-68, 70-78 | `role:test-developer` |
| `ru.models.why` | 1 | 82-83 | `all` |
| `ru.models` | 3 | 84-97, 99-104, 106-116 | `orchestrator:PLANNED`, `orchestrator:RED`, `orchestrator:GREEN`, `orchestrator:GATES`, `orchestrator:REVIEW`, `role:lead-po` |
| `ru.phase-permissions` | 3 | 120-129, 131-132, 165-175 | `all` |
| `ru.red-manifest` | 5 | 134-139, 141-148, 150, 152-154, 155-157 | `role:test-developer` |
| `ru.red-manifest.stop` | 1 | 159-163 | `role:test-developer`, `orchestrator:RED` |
| `ru.non-negotiables` | 14 | 179-303 less the three history units: 12 list items, two of them in two pieces | `all` |
| `ru.history` | 3 | 208-209, 226-228, 246-250 | `reference` |
| `ru.mutation-budget` | 5 | 307-310, 312-318, 319-321, 322-327, 329-331 | `unclear` |
| `ru.reporting` | 8 | 335-337, then 339-370 one per item | `all` |

36 units under `cm.`, 55 under `ru.`. The planned table's `rules.md` ranges
were one line long in six places (18-29, 41-45, 80-117, 134-158, 160-163,
305-332); the text meant is the same, and the ranges above are the file's.

Why three candidates of the audit's table are `unclear`: the queue and
`mutate.sh` paragraphs are acted on by all three developer roles, by the
orchestrator and by a session driving a phase by hand; `# Mutation work per
story` calls itself "the one place the budget is stated" and is cited by
name from commands, skills, the story template and the agents. `unclear`
keeps them where they are.

*Amended in RED (return R-2), 2026-12-10, diff review round 1, finding 2:* `cm.run.suites` gains `role:lead-po` (a planner applies its `fixture-only` rule, as C-6 "The suite's own header" does), and `cm.run.code-vs-commit` and `cm.run.ci-local` were `orchestrator:GATES` and are `unclear` (a session opening a PR outside the story loop, a harness refresh, prints no procedure block and acts on both: the reason `cm.run.queue` is `unclear`).

**C-4. The two files.**

`.claude/tests/rules-corpus.txt`: one line per unit, `<unit id><TAB><normalised
text>`, in file order, `CLAUDE.md` first. No comment lines and no blank
lines, so the line count is the unit count. A trailing CR on a line is
removed before it is read.

`.claude/tests/rules-map.conf`: `floors.conf`'s grammar. `#` comments, blank
lines ignored, fields separated by `|` and trimmed, a trailing CR removed.

    rule    | <rule id> | <consumer>[, <consumer>...] | <home>[, <home>...]
    pointer | <rule id> | <path> | <trigger line, normalised>
    changed | <unit id> | <home> | <needle now in that home> | <why>

A needle or a trigger line holds no `|`; choose a stretch of the text
without one. `changed` is how a unit may differ from the corpus: reworded,
or dropped because the home already says it, in which case the needle is
the text that says it. A unit with a `changed` row for a home is judged in
that home by the needle alone. There is no way to drop a unit with no
needle. In this story the real registry has the 28 `rule` rows of C-3 and
nothing else. *Amended in RED (return R-1), 2026-12-10, diff review round 1,
finding 1:* "nothing else" is asserted. The suite carries the registry's
non-`rule` rows a second time, as `OTHER_ROWS` (empty here), and the real
registry's must equal it, so a `changed` row, whose needle can be one word,
is an edit in two files like a dropped consumer.

**C-5. Tokens, and what delivers to whom.**

Consumer tokens, a closed list: `all`, `unclear`, `reference`, `role:<agent>`
for the five files in `.claude/agents/` (`lead-po`, `lead-designer`,
`test-developer`, `feature-developer`, `mutation-tester`),
`orchestrator:<PHASE>` for `PLANNED`, `RED`, `GREEN`, `GATES`, `REVIEW`, and
`on-event:<name>` with `<name>` lower-case letters, digits and `-`.

Home tokens: `CLAUDE.md` (the file `<root>/CLAUDE.md`), `rules.md`
(`<root>/.claude/harness/rules.md`), `.claude/agents/<agent>.md` for those
five, `procedure:<part>` for `procedure.sh`'s nine parts (`head`, `PLANNED`,
`RED`, `GREEN`, `GATES`, `REVIEW`, `returns`, `rules`, `finish`), and a
**pointer home**: any other token that holds no `:`, does not begin with `/`
and names a regular file under `<root>`. Anything else is an unknown home.
A known home whose file is missing reads as empty text.

| Consumer | Delivered by |
|---|---|
| `all`, `unclear` | `CLAUDE.md`, `rules.md` only |
| `role:<agent>` | those two, or `.claude/agents/<agent>.md` for the same agent |
| `orchestrator:<PHASE>` | those two, or `procedure:<PHASE>` for the same phase, or `procedure:returns`, or `procedure:rules` |
| `on-event:<name>` | those two, or a pointer home |
| `reference` | those two, or any home whose file is under `.claude/` |

**Which parts both story commands always print (settled here, read on
`7591d0f`).** `.claude/commands/advance-story.md` line 14 runs
`bash scripts/procedure.sh $ARGUMENTS[0]`, which prints
`head,phase,returns,rules,finish` (`scripts/procedure.sh`, step 5).
`.claude/commands/complete-story.md` line 12 runs it with
`--parts phase,returns,rules`. Common to both on every invocation: the
block of the story's own phase, `returns` and `rules`. `head` and `finish`
are printed by `/advance-story` alone, so as homes they deliver to
`reference` and to nobody else. The changes to both commands and to the
script since `6128275` (the `$ARGUMENTS[0]` placeholder, HARNESS-170's
trailing punctuation) change no part list.

**Reading a part (corrected at this re-check, Notes decision 3).** The
planned text said to ask `bash scripts/procedure.sh --parts <part>`. With no
story id that call fails open: measured on `7591d0f`, `bash
scripts/procedure.sh --parts rules` prints `procedure: printing every block:
no story id was given` and then all 666 lines of `procedure.md`. It also
fails open for a story that is DONE, so no story of the real tree can be
relied on. The check still asks the script rather than re-implementing its
markers, through a stub:

- only when the registry names at least one `procedure:` home, make a
  scratch root under the suite's `$WORK` holding copies of the root's
  `scripts/procedure.sh`, `.claude/hooks/lib.sh` and
  `.claude/harness/procedure.md`, and one stub story file,
  `docs/backlog/stories/RULESMAP-1.md` in that scratch root, with
  `type: feature` and `phase: PLANNED` in its frontmatter. The copies are
  written with builtins (`$(<file)` and `printf`), so the scratch root
  costs one `mkdir -p` and nothing else;
- for each part the registry names, once: `bash
  <scratch>/scripts/procedure.sh RULESMAP-1 --parts <part>`;
- output whose first line begins `procedure: printing every block:` is
  never taken as a part: the check prints `procedure:<part>: procedure.sh
  printed every block` and the part reads as empty;
- the script turns every literal `$1` into `RULESMAP-1`. No unit of the
  corpus holds `$1` (measured: 0 in both files), so no unit is affected. A
  `changed` needle holding `$1` cannot be found in a procedure part; choose
  another stretch.

Nothing is written under `<root>`. The suite's source must name no `docs/`
path of the real tree (`shipped-docs.test.sh` scans every suite for them):
compose the stub's path from the scratch root.

**C-6. The functions, the messages and the constants.** All in
`.claude/tests/rules-trim.test.sh`, in the shape of `rules_trim_problems`
there (line 313): one line per violation, silent on a compliant tree,
always returning 0. Pure bash over the files (`mapfile`, `[[ $J ==
*"$needle"* ]]`): no process per unit or per rule.

- `rules_map_problems <root> [<reading>]` — `<reading>` is `template`
  (the default), `bootstrapped` or `adopted`; any other word prints one
  line, `reading: <word> is not bootstrapped, template or adopted`, and
  nothing else. The function does not call `left_reading`; the caller does.
- `rules_map_rows <root>` — the registry's `rule` rows, one per line, as
  `<rule id> | <consumers> | <homes>`, each list joined with `, ` in the
  order written. AC-5's equality is this output against `RULE_ROWS`.
- Constants: `RULES_MAP_UNITS` (91 by C-2; a fixture assigns its own count
  around the call, `RULES_MAP_UNITS=3 rules_map_problems "$d"`), and
  `RULE_ROWS`, C-3's 28 rows in `rules_map_rows`' shape.
- *Amended in RED (return R-1), 2026-12-10, diff review round 1, finding 1:*
  `rules_map_other_rows <root>` - every non-comment, non-blank registry row
  whose first field is not `rule` (`pointer`, `changed`, or a misspelt kind
  `rm_parse` skips), in the order written, fields trimmed and joined with
  ` | `; a row that joins to nothing is printed as written. Constant
  `OTHER_ROWS`, empty. The assertion compares `<n> rule rows; other rows:
  [<rows>]` for both, so a missing or empty registry reads `0 rule rows` and
  cannot equal the empty list.

Messages. `<homes>` is the row's home list joined with `, `. The six the
criteria give are theirs word for word; the rest are settled here.

| Line | When |
|---|---|
| `<file>: file is missing` | the corpus or the registry is absent; nothing else is printed |
| `corpus: <n> units, expected <N>` | the corpus has `<n>` lines and `RULES_MAP_UNITS` is `<N>` (AC-1) |
| `corpus: line <k> is not <unit id><TAB><text>` | a line with no TAB, an empty id or an empty text |
| `<unit id>: listed twice` | a unit id on two corpus lines, once per repeated id (AC-1) |
| `<rule id>: listed twice` | two `rule` rows for one rule (AC-5) |
| `<rule id>: unknown consumer <token>` | AC-5 |
| `<rule id>: unknown home <token>` | AC-5 |
| `<rule id>: no unit in the corpus` | a `rule` row no unit belongs to (AC-5) |
| `<unit id>: no rule row for <rule id>` | AC-5 |
| `<unit id>: changed row names <home>, which is not a home of <rule id>` | a `changed` row outside the rule's homes |
| `<unit id>: its changed text is not in <home>` | AC-2 |
| `<unit id>: not in <homes>` | the unit is in no declared home and has no `changed` row (AC-2) |
| `<rule id>: <consumer> is not given <homes>` | no declared home that delivers to that consumer holds every unit of the rule; one line per such consumer (AC-3, and AC-4's third control) |
| `<rule id>: no line in the always-loaded text points at <path>` | a pointer home with no `pointer` row, or whose trigger line is not in the always-loaded text, or whose trigger line does not hold `<path>` (AC-4) |

What keeps each control to one line:

- a rule with an unknown token, or listed twice, gets that line and is
  judged no further; nor are its units;
- a unit already reported under AC-2 (`not in`, `its changed text`, the
  `changed row names` line) is left out of AC-3's "every unit": a lost unit
  is one line, not a lost line and an unreachable line;
- a home **holds** a unit when the unit's normalised text is in the home's,
  or a `changed` row for that unit and home has its needle there;
- a pointer home delivers to `on-event:` whether or not its trigger line is
  right; the trigger line is AC-4's line alone;
- the always-loaded text is the normalised `CLAUDE.md` then `rules.md` of
  the root.

Order: the `corpus:` lines, then registry lines in registry order, then
unit lines in corpus order, then `is not given` and pointer lines in
registry order.

**The reading (AC-7).** With `bootstrapped` or `adopted`, `<root>/CLAUDE.md`
is not read: it is taken to hold every unit, every needle and every trigger
line. So a rule that names `CLAUDE.md` among its homes is not judged for
loss there, and every other home is judged as on the template. On the real
tree the suite makes exactly two assertions that see the whole verdict, and
both execute on every reading:

- `assert_eq`, expecting nothing from `rules_map_problems "$REPO_ROOT"
  adopted`: the files a refresh replaces, judged everywhere;
- `left_pin "$(left_reading "$REPO_ROOT" "$LEFT_SINCE_CLAUDE_MD")"`,
  expecting nothing from `rules_map_problems "$REPO_ROOT" template`:
  `CLAUDE.md` included, compared on the template only.

AC-7's control passes the fixture's own reading:
`rules_map_problems "$d" "$(left_reading "$d" "$LEFT_SINCE_CLAUDE_MD")"`.

`left_reading` is `_lib.sh` line 654, `left_pin` line 669,
`LEFT_SINCE_CLAUDE_MD="HARNESS-145"` line 643. **The constant does not
change**, for a different reason from the one planned: this story does pin
`CLAUDE.md`'s text, but `CLAUDE.md` last changed in HARNESS-136, before
HARNESS-145, so every tree that holds HARNESS-145's story file already
holds every unit of the corpus. HARNESS-154 changes `CLAUDE.md` and sets
the constant.

**Line endings.** A refresh does not ship the root `.gitattributes`, so a
consumer's checkout may give any of these files CRLF. Hence the CR rules in
C-2 and C-4. One control: the compliant fixture with `rules.md` rewritten
with CRLF line ends is still silent.

**AC-6's instrument.** An external process is what `.claude/tests/_spawns.sh`
counts: a traced simple command that is neither a builtin nor a keyword and
resolves on `PATH`; the number is `spawn_tally`'s `TOTAL` over an xtrace of
one call with `PS4` set to `SPAWN_PS4` inside the traced shell, and
`spawn_traced_calls` shows the trace reached the function. RED may source
`_spawns.sh` or carry a counter of the same definition, and says which.
Expected: 0 on the real tree and on the three-unit compliant fixture (the
same number, which is "does not grow with the corpus"); 2 on a fixture
whose registry names one procedure part (one `mkdir`, one `bash`). The
bound of 10 is one `mkdir` and nine parts. RED confirms each measured
number in the handoff.

**The suite's own header.** Lines 62-63 of `rules-trim.test.sh` declare
`# fixture-only: CLAUDE.md`, "never reads the file". That stops being true,
and left in place it would keep `selftest.sh --changed` from selecting this
suite when HARNESS-154 edits `CLAUDE.md`. RED deletes both lines. The
suite's source then names `CLAUDE.md` and `.claude/harness/procedure.md`,
and two lists in `.claude/tests/selftest-needed.test.sh` that are read off
the real suites change with it:

- line 1729, `H131_NS_CM`, and the expectation at lines 1744-1756
  (HARNESS-131 AC-1): `rules-trim` moves from the eight that declare
  `CLAUDE.md` to the selected, six becoming seven and eight becoming seven;
- lines 1892-1912 (HARNESS-136 AC-8): the eleven readers of the procedure
  file become twelve.

Titles and counts in those two blocks follow. No assertion is added or
removed there, so `selftest-needed`'s floor (1547) does not move.
*Amended in RED, 2026-12-10:* a third block moves with them, HARNESS-131
AC-3 (lines 1767-1787, a copy of `mutate.test.sh` declaring `CLAUDE.md`),
which compares against the same `H131_NS_CM` and the same selected list:
`rules-trim` joins it, six becoming seven. And the floor does move,
1547 -> 1553: `h115_expect` asserts one reason line per selected suite in
each of its two modes (root, subdir), so three calls gaining `rules-trim`
add six executed assertions with no assertion written. Measured: 1547
executed before the edit (`selftest-needed: 1525 passed, 22 failed`, the 22
in these three blocks), `selftest-needed: 1553 passed, 0 failed` after.
RED raised the floor in `floors.conf` and `floors.test.sh`. Neither change
touches DV-1's or DV-3's counts, which are `rules-trim`'s. RED runs
`bash scripts/selftest.sh selftest-needed` and `bash scripts/selftest.sh
shipped-docs`; any other list that moves is RED's to report, and `touches:`
gains its file.

**Floors and VERSION.** `rules-trim`'s floor is 50: `floors.conf` line 66,
and the hand-copied table in `floors.test.sh` line 168. RED raises both by
the count of assertions it adds, all unconditional, and appends a history
comment at the end of `floors.conf` (after line 2044) in the form of the
HARNESS-152 entry there. `.claude/harness/VERSION` holds `175 (2026-12-10)`;
GREEN takes the next free release, 176 unless another story has taken it,
as `<n> (<the real date>)`.

**C-7. Shipping (confirmed, no script change).** `scripts/refresh-harness.sh`
lines 410-416 remove a consumer's `.claude/tests` and copy upstream's whole
directory in its place, so both data files ship with no line naming them.
`refresh.test.sh` lines 1077-1137 already pin that for a data file there:
upstream's `floors.conf` replaces the project's in the same refresh that
keeps `project-floors.conf`. `touches:` does not gain the script.

**C-8. Oracle partition.** AC-1 to AC-5 and AC-7 are **mechanical**: C-6
pins every message, compare whole lines. C-3 and C-5's part list are
**settled**: read them out. AC-6's bound of 10 is **settled** (one `mkdir`,
nine parts). AC-1's "is the baseline's text" has no oracle inside the
suite, which cannot read a commit on a consumer's tree: the suite pins the
count and the ids, and DV-2 owns the comparison with the baseline.

**C-9. Callers of changed signatures.** None. No existing export changes:
`rules_trim_problems`, `left_reading`, `left_pin`, `spawn_tally` and
`scripts/procedure.sh` are used as they are. `rules_map_problems` and
`rules_map_rows` are new and have no caller outside this suite. What does
change is data two other blocks read: the `fixture-only` declaration, with
its two lists in `selftest-needed.test.sh` (C-6).

## Deferred verifications

Three entries. `rules.md`, "Mutation work per story" asks for one probe
against a real line of the tree and one "defect put back"; DV-1 is both.
DV-3 is one more than the default, for a stated reason: the story's claim
has two halves, lost and unreachable, and no one-file mutation of the real
tree can make a rule unreachable without also losing it (every real unit
lives in a file that delivers to everyone), so the unreachable half has no
real-tree probe and is checked by weakening the check instead. DV-2 is a
comparison, not a mutation.

**DV-1. A rule lost, on the real tree.** With one real paragraph of
`.claude/harness/rules.md` deleted, the real-tree assertions **must** fail
and show the line `ru.phase-permissions/2: not in rules.md`. It earns the
two assertions that expect silence from the real tree, which passed in RED's
step 1 with no check behind them, and it is the probe against a real line
that a rule over the tree owes. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/harness/rules.md '/^No active story means no restrictions\./,/^is not a general permission system\./d' -- bash scripts/selftest.sh rules-trim ``

The paragraph was changed at this re-check. The planned one, "- Agentic
scaffolding", is also a line `rules_trim_problems` pins by prefix, so its
deletion turned two older assertions red as well and the count said less.
This one is lines 131-132, the second unit of `ru.phase-permissions`, and no
older assertion names it. Dry-run on a copy of `7591d0f`'s file with
`sed --sandbox -e`: exactly lines 131 and 132 removed, nothing else.
`mutate.sh` itself was not run and the real file was not touched.

**Expected: exactly 2 assertions red**, C-6's two real-tree assertions, and
`rules-trim: <floor - 2> passed, 2 failed`. RED writes the floor into this
line: the floor is 113, so `rules-trim: 111 passed, 2 failed`. Paste the failing assertions and `mutate.sh`'s restore line here.

*Restated at the return to RED (R-1, R-2), 2026-12-10:* the floor is now
114, so **`rules-trim: 112 passed, 2 failed`**, the same two real-tree
assertions. Predicted by reading, not run: R-1's new assertion reads only
`rules-map.conf`, which this mutation does not touch, and R-2 changed three
consumer lists that the real-tree verdict still finds delivered (every home
is `CLAUDE.md`, which delivers to `unclear` and `role:lead-po`). The result
below was taken at 113 and stands for that tree; GATES re-runs it on the
new one.

**DV-1 result (GATES, 2026-12-10): caught, as predicted.** Run by the orchestrator on the GREEN commit `6a26f2c`: exactly the two real-tree assertions red, each printing `ru.phase-permissions/2: not in rules.md`; `rules.md` restored and verified.

```
=== mutate: .claude/harness/rules.md (2 line(s) changed by /^No active story means no restrictions\./,/^is not a general permission system\./d) ===
=== mutate: running bash scripts/selftest.sh rules-trim ===
    FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing
         expected: 
         actual:   ru.phase-permissions/2: not in rules.md
    FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing
         expected: 
         actual:   ru.phase-permissions/2: not in rules.md
rules-trim: 111 passed, 2 failed
FAIL rules-trim  did 111 units of work, below the floor of 113 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-153/.claude/state/mutations/.claude_harness_rules.md.20261210T232427Z.754.bak) ===
```

**DV-2. The corpus regenerated by someone else.** The corpus is complete
only if it was cut from the whole baseline. The orchestrator regenerates it
from `git show 7591d0f:CLAUDE.md` and `git show
7591d0f:.claude/harness/rules.md` with an awk written from C-2's text, not
with RED's script, and compares the text column, line for line. The two
**must** be identical: 91 lines and 36,724 bytes of text by the planner's
count, which is a third reading. RED cannot run this: it is a check on
RED's own output. **Owner: GATES.** Paste the `cmp` result and both counts
here.

**DV-2 result (GATES, 2026-12-10): identical.** The orchestrator cut `git show 7591d0f:CLAUDE.md` and `:.claude/harness/rules.md` with an awk written from C-2's text and its seven cuts (not RED's script; kept at the session scratchpad as `dv2/cut.awk`), and compared it with the text column of `.claude/tests/rules-corpus.txt` (`cut -f2-`):

```
orchestrator: 91 lines, 36724 bytes of text
RED corpus:   91 lines, 36724 bytes of text
cmp: IDENTICAL (no output, exit 0)
```

Both equal the planner's third reading (91 units, 36,724 bytes), 96.5% of the two files' 38,072 bytes, the rest being headings and blank lines.

**DV-3. The delivery rule switched off.** With the test in
`rules_map_problems` that decides whether a home delivers to a consumer
made to answer yes for every home, AC-3's four controls and AC-4's third
control **must** fail, and no real-tree assertion may. RED cannot state the
expression before the function exists: RED writes the exact `mutate.sh`
command and the predicted count into the handoff, and the orchestrator
copies both here before running it. **Owner: GATES.** Expected: 5 red,
unless RED's handoff says otherwise and why. Paste the result and the
restore line here.


**DV-3 command and expectation, copied from RED's handoff:** `` bash scripts/mutate.sh .claude/tests/rules-trim.test.sh 's/^rm_delivers() {$/rm_delivers() { return 0;/' -- bash scripts/selftest.sh rules-trim ``, expected 7 red (`rules-trim: 106 passed, 7 failed`): the planned 5 plus AC-4's third control counted as two assertions (`all`, `unclear`) and "AC-3: one line per consumer not given the rule".

*Restated at the return to RED (R-1, R-2), 2026-12-10:* the same command
(its target line `rm_delivers() {` is unchanged and still unique), the same
seven, **`rules-trim: 107 passed, 7 failed`** at floor 114. Predicted by
reading, not run: the new assertion calls `rules_map_rows` and
`rules_map_other_rows`, neither of which calls `rm_delivers`; R-2 changed
real-registry rows, and the seven are fixture controls; the real-tree
verdicts stay silent because with every home `CLAUDE.md` or `rules.md`
`rm_delivers` already answers yes for each real consumer. The result below
was taken at 113 and stands for that tree; GATES re-runs it on the new one.

**DV-3 result (GATES, 2026-12-10): caught, as predicted.** Exactly the seven named, no real-tree assertion red; the suite file restored and verified. `bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation; nothing of a previous run is in the tree.`

```
=== mutate: .claude/tests/rules-trim.test.sh (1 line(s) changed by s/^rm_delivers() {$/rm_delivers() { return 0;/) ===
=== mutate: running bash scripts/selftest.sh rules-trim ===
    FAIL AC-3 control: consumer role:test-developer whose only home is the feature-developer's file is one line
    FAIL AC-3: one line per consumer not given the rule, the given one silent
    FAIL AC-3 control: consumer all whose only home is procedure:GATES is one line (the part holds both units, so nothing is lost)
    FAIL AC-3 control: consumer unclear homed anywhere but CLAUDE.md or rules.md is one line
    FAIL AC-3 control: a rule split so one unit is in a delivering home and the other only in a home that does not deliver is one line
    FAIL AC-4 control: a pointer home declared for a rule whose consumers include all is one line
    FAIL AC-4 control: a pointer home declared for a rule whose consumers include unclear is one line
rules-trim: 106 passed, 7 failed
FAIL rules-trim  did 106 units of work, below the floor of 113 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-153/.claude/state/mutations/.claude_tests_rules-trim.test.sh.20261210T232542Z.2138.bak) ===
```

**DV-1 and DV-3 re-run after return R-1/R-2 (GATES, 2026-12-11): both caught, as restated.** The tree changed at the return (floor 113 -> 114, `OTHER_ROWS`, three registry rows), so both mutations ran again on the GREEN commit `9307d1c`. DV-1: exactly the two real-tree assertions red, each `ru.phase-permissions/2: not in rules.md`, `rules-trim: 112 passed, 2 failed`. DV-3: exactly the same seven, `rules-trim: 107 passed, 7 failed`. Both files restored and verified; `mutate.sh --check` clean. DV-2 stands as run: the corpus did not change at the return (`git diff c4158f2 -- .claude/tests/rules-corpus.txt` is empty).

```
=== mutate: .claude/harness/rules.md (2 line(s) changed by /^No active story means no restrictions\./,/^is not a general permission system\./d) ===
=== mutate: running bash scripts/selftest.sh rules-trim ===
    FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing
         actual:   ru.phase-permissions/2: not in rules.md
    FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing
         actual:   ru.phase-permissions/2: not in rules.md
rules-trim: 112 passed, 2 failed
FAIL rules-trim  did 112 units of work, below the floor of 114 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-153/.claude/state/mutations/.claude_harness_rules.md.20261211T003237Z.971.bak) ===
=== mutate: .claude/tests/rules-trim.test.sh (1 line(s) changed by s/^rm_delivers() {$/rm_delivers() { return 0;/) ===
=== mutate: running bash scripts/selftest.sh rules-trim ===
    FAIL AC-3 control: consumer role:test-developer whose only home is the feature-developer's file is one line
    FAIL AC-3: one line per consumer not given the rule, the given one silent
    FAIL AC-3 control: consumer all whose only home is procedure:GATES is one line (the part holds both units, so nothing is lost)
    FAIL AC-3 control: consumer unclear homed anywhere but CLAUDE.md or rules.md is one line
    FAIL AC-3 control: a rule split so one unit is in a delivering home and the other only in a home that does not deliver is one line
    FAIL AC-4 control: a pointer home declared for a rule whose consumers include all is one line
    FAIL AC-4 control: a pointer home declared for a rule whose consumers include unclear is one line
rules-trim: 107 passed, 7 failed
FAIL rules-trim  did 107 units of work, below the floor of 114 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-153/.claude/state/mutations/.claude_tests_rules-trim.test.sh.20261211T003344Z.2113.bak) ===
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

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

Planned by `bash scripts/plan.sh write HARNESS-153` from `.claude/harness/models.conf`.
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
- PLANNED re-check (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; dispatched from `/advance-story` in `D:/adh-HARNESS-153` at `7591d0f`, no override in its brief.
- RED (2026-12-10): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- GREEN (2026-12-10): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- DIFF-REVIEW round 1 (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; Verdict: Ship, findings 1 and 2 (Should fix, RED) taken.
- RED, return R-1/R-2 (2026-12-10/11): two `test-developer` dispatches (edits, then runs), each planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatches report; no override.
- DIFF-REVIEW round 2 (2026-12-11): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no findings, `Verdict: Ship.`
## Out of scope

- **Moving any text.** `CLAUDE.md`, `rules.md`, the agent files and
  `procedure.md` are byte-identical before and after this story.
  HARNESS-154, 155 and 156 move text.
- **Rules written after the baseline.** A sentence added to `CLAUDE.md`
  later is not in the corpus. It is always-loaded, so it is reachable; a
  later story that moves it adds its unit first.
- **Skill bodies (audit CX-3).** Splitting `tdd-cycle` and
  `story-authoring` into per-phase cores is not planned in this round. A
  skill is loaded by choice, so this check cannot certify a rule that lives
  only in one.
- **Whether an agent obeys a rule it was given.** The check proves delivery,
  not compliance.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level: shell functions in `.claude/tests/rules-trim.test.sh`, judged
over the real tree and over three-unit fixtures built under the suite's
`$WORK`. 63 new assertions, all unconditional, in eight describes headed
`HARNESS-153` before `summary`. Every message compared as a whole line
(C-6); every control is the compliant fixture with one change.

| Describe | n | What it pins | AC |
|---|---|---|---|
| the pinned values are the Contract's | 3 | 28 rows, 91 ids, `RULES_MAP_UNITS` 91; the ids give C-3's unit count per rule; RULE_ROWS and the counts name the same rules in order | AC-1, AC-5 (C-3) |
| AC-1: the corpus is today's text | 11 | real corpus: 91 lines, ids equal `RULES_MAP_IDS` in order; compliant fixture silent; `rules_map_rows` trims and joins; controls: line removed, repeated id, a line with no TAB, corpus missing, registry missing; CRLF in all four files silent; an unknown reading word | AC-1, AC-5, C-6 |
| AC-2: nothing is lost | 8 | deleted from home; present only in a non-declared (always-loaded) file; default reading is template (CLAUDE.md unit lost is reported); `changed` needle absent; `changed` needle present after rewording (silent); same rewording with no row is lost; `changed` row naming a non-home; unit found in a rule's second home (silent) | AC-2, AC-7 |
| AC-3: nothing is unreachable | 11 | `role:test-developer` only in feature-developer's file; in its own file (silent); one line per consumer not given; `reference` via an agent file (silent); `all` only in `procedure:GATES`; `orchestrator:GATES` via `procedure:GATES` and `orchestrator:RED` via `procedure:returns` (silent, read through procedure.sh); procedure.sh failing open is one line; `unclear` in an agent file; split rule (one unit only in a non-delivering home); spread rule (two delivering homes, neither holding both) | AC-3, C-5 |
| AC-4: a pointer is a line that names the file | 6 | pointer rule silent; trigger absent; trigger naming another path; no `pointer` row; pointer home for `all`; for `unclear` | AC-4 |
| AC-5: closed and recorded twice | 11 | real rows equal RULE_ROWS; real registry has RULE_ROWS' 28 rule rows and, besides them, exactly OTHER_ROWS (empty; R-1); the control's expectation differs from RULE_ROWS; real registry with `role:test-developer` deleted from `cm.run.suites` gives exactly that changed row; unknown consumer; bad `on-event:` name; unknown home (an agent file not among the five); unknown procedure part; unit with no rule row; rule row with no unit; rule listed twice | AC-5 |
| AC-6: processes, not time | 7 | real-tree trace reached the body (`rm_words` traced); real tree at most 10; 0 on the real tree and 0 on the three-unit fixture; one part = mkdir 1, bash 1, total 2; nine parts silent and exactly 10; control: a grep-per-unit loop counts at least 91 | AC-6 |
| AC-7: a consumer's own CLAUDE.md is not judged | 7 | the two real-tree verdicts of C-6 (`adopted` by `assert_eq`, `template` through `left_pin`); bootstrapped fixture missing a CLAUDE.md unit silent; same with a rules.md unit deleted prints it; adopted fixture with no CLAUDE.md silent; bootstrapped reading takes CLAUDE.md to hold the trigger line; a trigger naming another path is still reported | AC-7, AC-4 |

`selftest-needed.test.sh`: three expectations move (C-6 as amended), no
assertion written; `floors.conf` and `floors.test.sh`: `rules-trim` 50 ->
113, `selftest-needed` 1547 -> 1553. On the return to RED (R-1), `rules-trim`
113 -> 114: one assertion in the AC-5 describe, 64 new in all.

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

Written by the Test Developer, RED, 2026-12-10, in `D:/adh-HARNESS-153` on
`53c8e89` (release 175). Model: `opus` per the agent definition, running as
Opus 5.5 (`claude-opus-5-5`); no override in the brief. Every timing below is
from a local run on the Windows host; none is from CI.

**GREEN's job (Contract C-0):** change no file but `.claude/harness/VERSION`
(176 unless taken, `<n> (<real date>)`), make the closing full gate run, and
show `git diff <RED commit> -- .claude/tests` empty. The check, both data
files and every assertion are already written: they live in a suite, which
GREEN does not write.

**Commands.**

    bash scripts/selftest.sh rules-trim          # the suite: 113 assertions
    bash scripts/selftest.sh selftest-needed     # the three moved lists
    bash scripts/selftest.sh floors              # the two floors
    bash scripts/selftest.sh shipped-docs        # the suite names no real docs/ path

**Baseline (C-1).** `git diff 7591d0f -- CLAUDE.md .claude/harness/rules.md`
is empty in this worktree: the planned text stands. RED's own awk (C-2's
rules: blank line, column-0 `#` heading, column-0 `- ` or `N. ` list item,
three-backtick fences, CR stripped, whitespace runs collapsed) cut 36 units
from `CLAUDE.md` and 48 from `rules.md`; the seven sentence cuts made 55.
**91 units, 36,724 bytes of text (`LC_ALL=C`), equal to the planner's count
on both numbers**; no reading was wrong. Each cut phrase occurs exactly once
in `rules.md` and not in `CLAUDE.md`; no unit holds `$1` (0 in both files).
Per-rule unit counts equal C-3's Units column, all 28.

**Step 1 (C-0): the assertions, with `rules_map_problems` and
`rules_map_rows` not yet defined** (nor their helpers). Tree `d29376155e`.

    run:      2026-12-10T22:18:12Z
    command:  bash scripts/selftest.sh rules-trim
    tree:     d29376155e158bc7541a8e0612e4565e00e95df2
    exit:     1
    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261210T221812Z.1787.log

    rules-trim: 74 passed, 39 failed
    assertion floors: all 1 suite(s) met their declared floor (74 assertions executed, 50 declared).

113 executed: the 50 older assertions passed, 24 new passed, 39 new red.
Every red is for want of the function: the log's only errors are 51
`rules_map_problems: command not found` / `rules_map_rows: command not
found` lines, no syntax error, no other missing name. The 39 red, verbatim:

    FAIL AC-5: rules_map_rows gives the fixture's rule rows trimmed, each list joined with ', ' in the order written
    FAIL AC-1 control: a corpus with one line removed gives exactly one line, its count against the pinned one
    FAIL AC-1 control: a repeated unit id gives exactly one line naming it
    FAIL AC-1: a corpus line with no TAB is reported by its line number
    FAIL C-6: a missing corpus is one line and nothing else
    FAIL C-6: a missing registry is one line and nothing else
    FAIL C-6: a reading that is none of the three words is one line and nothing else
    FAIL AC-2 control: a unit's paragraph deleted from its home is one line, naming the unit and its homes
    FAIL AC-2 control: the paragraph present only in a file that is not a declared home - even an always-loaded one - is the same line
    FAIL AC-2, AC-7: with no reading given the tree is read as the template, and a unit lost from CLAUDE.md is reported
    FAIL AC-2 control: a changed row whose needle is absent from its home is one line, and not also a lost line
    FAIL AC-2: the same rewording with no changed row is the unit lost
    FAIL C-6: a changed row naming a file that is not a home of the unit's rule is one line
    FAIL AC-3 control: consumer role:test-developer whose only home is the feature-developer's file is one line
    FAIL AC-3: one line per consumer not given the rule, the given one silent
    FAIL AC-3 control: consumer all whose only home is procedure:GATES is one line (the part holds both units, so nothing is lost)
    FAIL C-5: when procedure.sh fails open its output is never taken as a part: one line, and the part reads empty
    FAIL AC-3 control: consumer unclear homed anywhere but CLAUDE.md or rules.md is one line
    FAIL AC-3 control: a rule split so one unit is in a delivering home and the other only in a home that does not deliver is one line
    FAIL AC-3: two delivering homes holding one unit each are not enough - one home must hold every unit of the rule
    FAIL AC-4 control: the trigger line absent from the always-loaded text is one line
    FAIL AC-4 control: the trigger line present but naming another path is the same line
    FAIL C-6: a pointer home with no pointer row is the same line
    FAIL AC-4 control: a pointer home declared for a rule whose consumers include all is one line
    FAIL AC-4 control: a pointer home declared for a rule whose consumers include unclear is one line
    FAIL AC-5: the real registry's rule rows equal RULE_ROWS, row for row
    FAIL AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row
    FAIL AC-5 control: an unknown consumer token is one line, and its rule is judged no further
    FAIL C-5: an on-event name outside lower-case letters, digits and - is an unknown consumer
    FAIL AC-5 control: an unknown home token is one line, and its rule is judged no further
    FAIL C-5: a procedure part outside the nine is an unknown home
    FAIL AC-5 control: a unit whose rule has no rule row is one line
    FAIL AC-5: a rule row no unit belongs to is one line
    FAIL AC-5: two rule rows for one rule are one line
    FAIL AC-6: the real-tree trace reached the check's body (it read a home through rm_words)
    FAIL AC-6, C-5: a registry naming one procedure part costs one mkdir and one bash, 2 in all
    FAIL AC-6, C-8: all nine parts cost the bound exactly, one mkdir and nine bash: 10
    FAIL AC-7 control: the same bootstrapped tree with a unit deleted from rules.md prints that unit's line
    FAIL AC-7, AC-4: a trigger line that names another path is still reported on a bootstrapped reading

The 24 new that passed in step 1 (from a `VERBOSE=1` run of the same file,
just before the attested one):

    ok   C-3: 28 rule rows and 91 unit ids are pinned, and RULES_MAP_UNITS is 91
    ok   C-3: the pinned unit ids give every rule C-3's unit count, rules in the order of their first unit
    ok   C-3: RULE_ROWS and the unit counts name the same 28 rules, in the same order
    ok   AC-1: the real corpus has exactly 91 lines, the number the suite pins
    ok   AC-1: the real corpus's unit ids are C-3's, in file order, CLAUDE.md first
    ok   AC-1..AC-5: the compliant fixture is silent (a paragraph re-wrapped, re-indented and with a TAB and a run of spaces is still found)
    ok   C-6 line endings: the compliant fixture with CLAUDE.md, rules.md, the corpus and the registry all CRLF is still silent
    ok   AC-2: a unit reworded at its home, with a changed row whose needle is there, is silent
    ok   AC-2: a unit found in the second of its rule's homes is not lost, and the home holding every unit delivers
    ok   AC-3: consumer role:test-developer homed in its own agent file is given it
    ok   AC-3: consumer reference is given any home under .claude/
    ok   AC-3, C-5: consumer orchestrator:GATES is given procedure:GATES, read through procedure.sh
    ok   AC-3, C-5: consumer orchestrator:RED is given procedure:returns, which both story commands print
    ok   AC-4: an on-event rule in a pointer home, its trigger line in the always-loaded text naming the path, is silent
    ok   AC-5 control: the expectation itself differs from RULE_ROWS
    ok   AC-6: the check over the real tree starts at most 10 external processes
    ok   AC-6: the count does not grow with the corpus: 0 over the 91-unit real tree, 0 over the three-unit fixture
    ok   AC-6: a rule homed in all nine procedure parts is silent (reference is given a part under .claude/)
    ok   AC-6 control: the same counter over a loop running grep once per unit reports at least the unit count (91)
    ok   AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing
    ok   AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing
    ok   AC-7 control: on a bootstrapped tree (left_reading's word) a unit missing from CLAUDE.md is not judged
    ok   AC-7: on an adopted tree (no BOOTSTRAPPED, no HARNESS-145 story file) CLAUDE.md is not read, even when it is absent
    ok   AC-7, C-6: on a bootstrapped reading CLAUDE.md is taken to hold every trigger line

**How each of the 24 is earned.** The five data pins (the first five) read
the files directly, not through the check; they are pins of RED's own data,
cross-checked by DV-2. The eleven fixture silences are each paired with a
red control that differs from them in one change (silent rewording with a
row / the same without one; own agent file / another's; `orchestrator:GATES`
/ `all` on one part; pointer silent / three pointer reds; bootstrapped
CLAUDE.md silent / rules.md red; and so on). The two AC-6 bounds that
passed (`<= 10`, `0 0`) are earned by the two that were red (2 and 10 on
the procedure fixtures, which only a body that forks can reach) and by the
grep control. The two real-tree verdicts are earned by **DV-1** (owner
GATES), whose prediction RED checked on a scratch copy, below. The one
sanity line (`the expectation itself differs`) guards the AC-5 control
against an expectation equal to RULE_ROWS.

**Step 2: the two functions, then the runs Contract C-0 names, on the final
tree** (`5f2635870e`, every file `git add`-ed, story edits included):

    run:      2026-12-10T22:37:04Z
    command:  bash scripts/selftest.sh rules-trim
    tree:     5f2635870e24ed75bd7071f3ea591aa197810b1b
    exit:     0
    last:     1 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261210T223704Z.273.log
    rules-trim: 113 passed, 0 failed
    assertion floors: all 1 suite(s) met their declared floor (113 assertions executed, 113 declared).

    run:      2026-12-10T22:37:44Z
    command:  bash scripts/selftest.sh selftest-needed
    tree:     5f2635870e24ed75bd7071f3ea591aa197810b1b
    exit:     0
    last:     1 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261210T223744Z.2022.log
    selftest-needed: 1553 passed, 0 failed

    run:      2026-12-10T22:43:56Z
    command:  bash scripts/selftest.sh floors
    tree:     5f2635870e24ed75bd7071f3ea591aa197810b1b
    exit:     0
    last:     1 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261210T224356Z.19491.log
    floors: 9 passed, 0 failed

    run:      2026-12-10T22:44:02Z
    command:  bash scripts/selftest.sh shipped-docs
    tree:     5f2635870e24ed75bd7071f3ea591aa197810b1b
    exit:     0
    last:     1 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261210T224402Z.19878.log
    shipped-docs: 27 passed, 0 failed

    run:      2026-12-10T22:44:14Z
    command:  bash scripts/gates.sh --fast
    tree:     5f2635870e24ed75bd7071f3ea591aa197810b1b
    exit:     0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261210T224414Z.1107.log

`check-sigpipe.sh` and `check-grep-count.sh`: 0 findings over 70 files each.
`rules-trim` takes about 36 s locally (about 18 s before step 2); 19 s of it
is the AC-6 describe, and about 10 s of that is `spawn_tally` reading the
11,676-line real-tree trace. The suite framework has no per-test timeout.

**Files touched** (all `git add`-ed, none committed):

- `.claude/tests/rules-corpus.txt` (new): 91 lines, `<unit id><TAB><text>`,
  LF. Generated by RED's awk from `git show 7591d0f:<file>`, not hand-typed.
- `.claude/tests/rules-map.conf` (new): a header of comments and C-3's 28
  `rule` rows; no `pointer` or `changed` row.
- `.claude/tests/rules-trim.test.sh`: header lines 62-63 (`# fixture-only:
  CLAUDE.md`) removed and a HARNESS-153 paragraph added; `_spawns.sh`
  sourced; the constants, the check and its helpers (all prefixed `rm_`), the
  fixtures and the 63 assertions, before `summary`.
- `.claude/tests/selftest-needed.test.sh`: three expectations (C-6, amended).
- `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`: `rules-trim`
  113, `selftest-needed` 1553, one history paragraph at the foot.
- this story: `## Contract` C-6 amended, DV-1's floor line, `## Test plan`,
  this handoff.

Not touched: `.claude/harness/VERSION`, `CLAUDE.md`, `rules.md`, agent
files, `procedure.md`, `_lib.sh`, `_spawns.sh`, anything under `scripts/`.

**The export shape (fact, not suggestion).** Defined in the suite itself;
nothing outside it calls them.

- `rules_map_problems <root> [<reading>]`: stdout only, always returns 0.
  `<reading>` defaults to `template`; `bootstrapped` and `adopted` skip
  `CLAUDE.md`. Reads `RULES_MAP_UNITS` (91) from the environment at call
  time, so `RULES_MAP_UNITS=3 rules_map_problems "$d"` works. Needs the
  suite's `WORK` and `RULES` for a procedure part and for rules.md.
- `rules_map_rows <root>`: `<rule id> | <consumers> | <homes>` per `rule`
  row, lists joined with `, `; nothing when the registry is missing.
- Constants: `RULES_MAP_UNITS`, `RULE_ROWS`, `RULE_UNITS`, `RULES_MAP_IDS`,
  `RM_CORPUS`, `RM_MAP`, `RM_PROC_SH`, `RM_PROC_LIB`, `RM_PROC_MD`.
- Messages, settled where C-6 left the wording to RED: `<file>` in
  `<file>: file is missing` is the root-relative path
  (`.claude/tests/rules-corpus.txt`, `.claude/tests/rules-map.conf`), both
  printed when both are missing; `corpus: line <k> is not <unit id><TAB><text>`
  carries `<unit id><TAB><text>` literally; the corpus count line comes before
  the malformed-line lines; a `procedure:<part>: procedure.sh printed every
  block` line comes after the registry lines and before the unit lines; a
  repeated unit id prints once, at its second occurrence, among the unit
  lines; an empty `changed` needle is never found. A rule listed twice is
  judged no further, so neither row's units are judged.

No existing export changes (Contract C-9), checked against the tree: `git
diff` shows no change to `_lib.sh` (`left_reading`, `left_pin`),
`_spawns.sh` (`spawn_tally`, `spawn_count`, `spawn_traced_calls`) or
`scripts/procedure.sh`, and the only lines removed from `rules-trim.test.sh`
are the two `fixture-only` header lines: `rules_trim_problems` and every
older helper are byte-identical.

**AC-6's instrument.** RED sources `_spawns.sh`. `rm_trace` runs one call in
a `( PS4="$SPAWN_PS4"; set -x; ... )` subshell, PS4 set inside the traced
shell, and the count is `spawn_tally`'s `TOTAL`; `spawn_traced_calls ...
rm_words` is the vacuity check.

**Negative controls: expected and measured** (local, Windows host, against
the module as shipped in this suite; no control ran in step 1, when the
function was missing):

| Control | Expected (C-6 / C-8) | Measured |
|---|---|---|
| AC-6 processes, real tree (91 units) | at most 10; 0 | 0 |
| AC-6 processes, three-unit fixture | equal to the real tree; 0 | 0 |
| AC-6 one procedure part | mkdir 1, bash 1, total 2 | mkdir 1, bash 1, total 2 |
| AC-6 nine procedure parts | 10 (the bound) | 10 |
| AC-6 counter control, grep once per unit | at least 91 | 91 grep, 91 TOTAL |
| AC-6 vacuity: `rm_words` calls in the real trace | at least 1 | 2 (CLAUDE.md, rules.md) |
| AC-1 one corpus line removed | `corpus: 2 units, expected 3` | that line, alone |
| AC-2 a paragraph deleted | `fx.b/2: not in rules.md` | that line, alone |
| AC-3, AC-4 delivery controls | one `is not given` line each | that line, alone, in all seven |

**Deferred verifications: RED declines all three; GATES owns them.**

- **DV-1** cannot be RED's: it is the earning probe of RED's own
  real-tree assertions. Floor written into its line: expected
  `rules-trim: 111 passed, 2 failed`, the two C-6 real-tree assertions,
  each showing `ru.phase-permissions/2: not in rules.md`. RED checked the
  prediction on a scratch copy outside the worktree (CLAUDE.md, `.claude/`,
  `scripts/`, the HARNESS-145 story file; the copy's rules.md put through
  DV-1's sed expression, which removed exactly lines 131-132): `rules-trim:
  111 passed, 2 failed`, those two. The real file was not touched and
  `mutate.sh` was not run.
- **DV-2** is a check on RED's output; RED cannot run it.
- **DV-3**, the command (dry-run on a copy outside the worktree: the
  expression changes line 1197 alone, `rm_delivers() {` becoming
  `rm_delivers() { return 0;`, and `bash -n` accepts the result):

      bash scripts/mutate.sh .claude/tests/rules-trim.test.sh 's/^rm_delivers() {$/rm_delivers() { return 0;/' -- bash scripts/selftest.sh rules-trim

  **Expected: 7 red, not 5**, `rules-trim: 106 passed, 7 failed`. The story
  allowed RED to say otherwise; why: RED wrote two delivery controls beyond
  the five C-6 counts. AC-4's third control is two assertions (`all` and
  `unclear`), and `AC-3: one line per consumer not given the rule` pins one
  line per consumer. The seven: the four AC-3 controls (`role:test-developer`
  in the feature-developer file, `all` on `procedure:GATES`, `unclear` in an
  agent file, the split rule), `one line per consumer`, and AC-4's `all`
  and `unclear`. The AC-3 `spread` assertion stays green under DV-3 by
  design (both of its homes already deliver; it pins "one home holds every
  unit", not delivery), and no real-tree assertion goes red. RED measured
  this on the same scratch copy with the mutated suite: exactly these seven
  among the HARNESS-153 assertions (the copy had four unrelated reds from a
  skills directory not yet copied, which the DV-1 run above did not have).

**Amendment.** Contract C-6, in place (`*Amended in RED, 2026-12-10*`): a
third `selftest-needed` block moves (HARNESS-131 AC-3), and that suite's
floor moves 1547 -> 1553, because `h115_expect` asserts per selected suite
per mode. The acceptance criteria were not touched. DV-1's count (111/2)
is unaffected; DV-3's count is 7, for the reason above.

**For the approach.** None for GREEN, which writes no code here. For
HARNESS-154 to 156: a move edits the home column of `rules-map.conf` and
`RULE_ROWS` together; a reworded unit needs a `changed` row with a needle
holding no `|` and no `$1` if the home is a procedure part; and
`LEFT_SINCE_CLAUDE_MD` stays `HARNESS-145` until a story changes CLAUDE.md.

**Return R-1/R-2 (diff review round 1, findings 1 and 2).** What changed,
all in test paths and this story: `rules-trim.test.sh` gains one assertion
(`AC-5 (C-4): the real registry is RULE_ROWS' rule rows and, besides them,
exactly OTHER_ROWS ...`), the helper `rules_map_other_rows` and
`OTHER_ROWS=''`; `RULE_ROWS` and `rules-map.conf` widen the consumers of
`cm.run.suites` (adds `role:lead-po`), `cm.run.code-vs-commit` and
`cm.run.ci-local` (both now `unclear`); the AC-5 control substitutes the
whole `cm.run.suites` list; floor `rules-trim` 113 -> 114 in `floors.conf`
and `floors.test.sh`; Contract C-3, C-4 and C-6 amended in place. Details
and the earning mutations, both red exactly as predicted, are in
`## Regressions`, R-1 and R-2. Runs on this tree (test-developer, Opus 5.5,
2026-12-11, all local):

| Command | Summary | attest `last:` | Log |
|---|---|---|---|
| `bash scripts/attest.sh -- bash scripts/selftest.sh rules-trim` | `rules-trim: 114 passed, 0 failed`, floor 114 met | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261211T000930Z.1956.log` |
| R-1 mutation (`mutate.sh`, not attested) | `rules-trim: 113 passed, 1 failed` | n/a | backup `.claude_tests_rules-map.conf.20261211T001050Z.1839.bak`, restored |
| R-2 mutation (`mutate.sh`, not attested) | `rules-trim: 112 passed, 2 failed` | n/a | backup `.claude_tests_rules-map.conf.20261211T001203Z.3184.bak`, restored |
| `bash scripts/mutate.sh --check` | `no stranded mutation` | n/a | n/a |
| `bash scripts/attest.sh -- bash scripts/selftest.sh floors` | `floors: 9 passed, 0 failed` | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261211T001311Z.1565.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed` | `selftest-needed: 1553 passed, 0 failed` (863 s) | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261211T001333Z.2151.log` |
| `bash scripts/attest.sh -- bash scripts/gates.sh --fast` | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | same | `.claude/state/attest-logs/20261211T002805Z.877.log` |

The `selftest-needed` run is clean. An earlier run that overlapped the
staging of these edits printed one failure, `FAIL C-2: an unmapped
h115-aa.conf before P3 in sort order gives the reason, as today [from
subdir]: stderr is exactly the pinned text` (`1552 passed, 1 failed`). It
did not come back on the finished tree, and its cause is not known.
**GREEN is a no-op for this return:** VERSION is already 176, and
everything that changed is in `.claude/tests` or this story, none of it
GREEN's to write.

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

### R-1 (a `changed` or `pointer` row in the registry is pinned nowhere)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-10, diff review round 1, finding 1.

- **Which test, and what was wrong:** AC-5's "recorded twice" equality
  (`AC-5: the real registry's rule rows equal RULE_ROWS, row for row`)
  compares only the `rule` rows. Nothing pins the real registry's `changed`
  and `pointer` rows, so one `changed` row with a one-word needle drops a
  paragraph with the suite green: in the reviewer's clone, `rules.md` lines
  131-132 deleted and `changed | ru.phase-permissions/2 | rules.md | the |
  trimmed` appended gave `rules-trim: 113 passed, 0 failed`.
- **How found:** diff review round 1, finding 1.
- **What it asserts now:** one new assertion in the AC-5 describe of
  `.claude/tests/rules-trim.test.sh`, `AC-5 (C-4): the real registry is
  RULE_ROWS' rule rows and, besides them, exactly OTHER_ROWS (no changed or
  pointer row today): a changed row is an edit in two files`. It compares
  `<count of RULE_ROWS> rule rows; other rows: [<OTHER_ROWS>]`, i.e. `28 rule
  rows; other rows: []`, against the same string built from the real
  registry by `rules_map_rows` and the new `rules_map_other_rows`, which
  prints every non-comment, non-blank row whose first field is not `rule`
  (`pointer`, `changed`, or a misspelt kind `rm_parse` would skip), fields
  trimmed and joined with ` | `, and a row that joins to nothing as written.
  The rule-row count is what makes the needle sharp: a missing or empty
  registry reads `0 rule rows` and does not pass by matching the empty list.
  `OTHER_ROWS=''` sits beside `RULE_ROWS`; Contract C-4 and C-6 amended in
  place. Floor `rules-trim` 113 -> 114 in `floors.conf` (history paragraph
  appended to HARNESS-153's) and `floors.test.sh`.
  Measured outside the suite (the helpers extracted into a scratch shell, on
  copies of the edited registry; the suite was not run): real registry `28
  rule rows; other rows: []` (pass); reviewer's row appended `28 rule rows;
  other rows: [changed | ru.phase-permissions/2 | rules.md | the | trimmed]`
  (fail); empty file and missing file `0 rule rows; other rows: []` (fail);
  a bare ` | ` row appended `28 rule rows; other rows: [ | ]` (fail).
- **What earns it:** the reviewer's row appended to the real registry,
  through `mutate.sh`, pasted here after the runs (this dispatch ran
  nothing):

      bash scripts/mutate.sh .claude/tests/rules-map.conf '$a changed | ru.phase-permissions/2 | rules.md | the | trimmed' -- bash scripts/selftest.sh rules-trim

  Dry run, `sed --sandbox -e` on a copy of the edited registry outside the
  worktree: one line added after the last line (76), nothing else changed
  (`diff`: `76a77 > changed | ru.phase-permissions/2 | rules.md | the |
  trimmed`). The paragraph is not deleted: the row alone must turn the new
  assertion red. **Predicted: `rules-trim: 113 passed, 1 failed`**, only
  the new assertion. Nothing else reads the row so as to fail:
  `rules_map_rows` and so AC-5's equality and its control see only `rule`
  rows; the two real-tree verdicts see a `changed` row for a home of
  `ru.phase-permissions` whose needle `the` is in `rules.md`, which is
  silent (that silence is finding 1); AC-6's real-tree counts gain no
  procedure part.

  **Run 2026-12-11 (test-developer, Opus 5.5): `rules-trim: 113 passed, 1
  failed`, as predicted**, the new assertion alone; restore verified by
  `cmp`. The floor line below it is the floor check counting the failed
  assertion out of the units of work, not a second assertion. Output,
  verbatim, the unchanged pass headings between the `running` line and the
  AC-4 heading cut:

  ```
  === mutate: .claude/tests/rules-map.conf (1 line(s) changed by $a changed | ru.phase-permissions/2 | rules.md | the | trimmed) ===
    77 + changed | ru.phase-permissions/2 | rules.md | the | trimmed

  === mutate: running bash scripts/selftest.sh rules-trim ===

    HARNESS-153 AC-4: a pointer is a line that names the file

    HARNESS-153 AC-5: the registry is closed and recorded twice
      FAIL AC-5 (C-4): the real registry is RULE_ROWS' rule rows and, besides them, exactly OTHER_ROWS (no changed or pointer row today): a changed row is an edit in two files
           expected: 28 rule rows; other rows: []
           actual:   28 rule rows; other rows: [changed | ru.phase-permissions/2 | rules.md | the | trimmed]

    HARNESS-153 AC-6: it costs processes, not time, and few

    HARNESS-153 AC-7: a consumer's own CLAUDE.md is not judged

  rules-trim: 113 passed, 1 failed
  FAIL rules-trim  did 113 units of work, below the floor of 114 in .claude/tests/floors.conf

  assertion floors: 0 of 1 suite(s) met their declared floor.
  1 of 1 harness suite(s) FAILED.

  === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-153/.claude/state/mutations/.claude_tests_rules-map.conf.20261211T001050Z.1839.bak) ===
  ```

### R-2 (three consumer rows leave out someone who acts on the rule)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-10, diff review round 1, finding 2.

- **Which test, and what was wrong:** the `RULE_ROWS` / `rules-map.conf`
  rows for `cm.run.suites` (missing `role:lead-po`, who applies the
  `fixture-only` rule when planning), `cm.run.code-vs-commit` and
  `cm.run.ci-local` (only `orchestrator:GATES`, though a session opening a PR
  outside the story loop acts on both). Moved per these rows, the rule would
  leave someone who acts on it with the check silent.
- **How found:** diff review round 1, finding 2.
- **What it asserts now:** `RULE_ROWS` and `rules-map.conf` both read
  `cm.run.suites | orchestrator:GATES, role:test-developer, role:lead-po |
  CLAUDE.md`, `cm.run.code-vs-commit | unclear | CLAUDE.md` and
  `cm.run.ci-local | unclear | CLAUDE.md`, so AC-5's equality pins the new
  consumers. Contract C-3's table amended in place, with the reason. The
  AC-5 control now substitutes the whole list, `orchestrator:GATES,
  role:test-developer, role:lead-po` -> `orchestrator:GATES, role:lead-po`,
  in the copied registry and the matching `cm.run.suites | ... |` row in its
  expectation: it still deletes exactly one rule's `role:` consumer (the
  test developer's), and the old literal, a prefix of the new list, would
  have left the expectation equal to `RULE_ROWS` and turned "the
  expectation itself differs" red. No assertion added or removed by R-2.
  Measured outside the suite (helpers extracted, the edited registry): the
  control's expectation differs from `RULE_ROWS` and equals the copied
  registry's rows, differing in row 9 only.
- **What earns it:** `role:lead-po` dropped from the real registry's
  `cm.run.suites` row, through `mutate.sh`, pasted here after the runs (this
  dispatch ran nothing):

      bash scripts/mutate.sh .claude/tests/rules-map.conf '/^rule | cm\.run\.suites /s/, role:lead-po//' -- bash scripts/selftest.sh rules-trim

  Dry run, `sed --sandbox -e` on a copy of the edited registry outside the
  worktree: exactly line 57 changed, `orchestrator:GATES,
  role:test-developer, role:lead-po` -> `orchestrator:GATES,
  role:test-developer`. **Predicted: `rules-trim: 112 passed, 2 failed`**:
  AC-5's equality (`AC-5: the real registry's rule rows equal RULE_ROWS, row
  for row`), and the AC-5 control `... it differs in exactly that row`,
  because the control copies the mutated registry, its substitution finds
  no `role:lead-po` to keep and matches nothing, so the copy reads
  `orchestrator:GATES, role:test-developer` against an expectation of
  `orchestrator:GATES, role:lead-po` (measured outside the suite: that
  comparison fails). The real-tree verdicts stay silent (`CLAUDE.md`
  delivers to every consumer) and the R-1 assertion counts rule rows, still
  28.

  **Run 2026-12-11 (test-developer, Opus 5.5): `rules-trim: 112 passed, 2
  failed`, as predicted**, those two assertions alone; restore verified by
  `cmp`. Each failure prints all 28 rows on both sides; the output below is
  filtered by `grep -E '=== mutate|^  57 [-+:]|FAIL|expected:|actual:|cm\.run\.suites|passed|floor|^  57:'`,
  so of each 28-row block only the first row (on the `expected:` /
  `actual:` line) and the `cm.run.suites` row are shown, which is the only
  row that differs. Verbatim otherwise:

  ```
  === mutate: .claude/tests/rules-map.conf (1 line(s) changed by /^rule | cm\.run\.suites /s/, role:lead-po//) ===
    57 - rule | cm.run.suites         | orchestrator:GATES, role:test-developer, role:lead-po | CLAUDE.md
    57 + rule | cm.run.suites         | orchestrator:GATES, role:test-developer | CLAUDE.md
  === mutate: running bash scripts/selftest.sh rules-trim ===
      FAIL AC-5: the real registry's rule rows equal RULE_ROWS, row for row
           expected: cm.intro | all | CLAUDE.md
           cm.run.suites | orchestrator:GATES, role:test-developer, role:lead-po | CLAUDE.md
           actual:   cm.intro | all | CLAUDE.md
           cm.run.suites | orchestrator:GATES, role:test-developer | CLAUDE.md
      FAIL AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row
           expected: cm.intro | all | CLAUDE.md
           cm.run.suites | orchestrator:GATES, role:lead-po | CLAUDE.md
           actual:   cm.intro | all | CLAUDE.md
           cm.run.suites | orchestrator:GATES, role:test-developer | CLAUDE.md
  rules-trim: 112 passed, 2 failed
  FAIL rules-trim  did 112 units of work, below the floor of 114 in .claude/tests/floors.conf
  assertion floors: 0 of 1 suite(s) met their declared floor.
  1 of 1 harness suite(s) FAILED.
  === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-153/.claude/state/mutations/.claude_tests_rules-map.conf.20261211T001203Z.3184.bak) ===
    57: rule | cm.run.suites         | orchestrator:GATES, role:test-developer, role:lead-po | CLAUDE.md
  ```

  `bash scripts/mutate.sh --check` afterwards: `mutate: no stranded
  mutation; nothing of a previous run is in the tree.`

## Diff review

### Round 1

Dispatched at GATES → REVIEW, 2026-12-10, as a fresh `lead-po` on the
DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`),
as the dispatch reports; no override in its brief. It ran beside the
`--changed` self-test, wrote nothing in the worktree, and experimented in a
clone at the session scratchpad (`t/c`). Its report, as returned:

**What this change does.** It records the 91 paragraph units of `CLAUDE.md`
and `.claude/harness/rules.md` as they stood at `7591d0f`, and a registry of
who acts on each of 28 rules and which file holds it. Two new functions in
`.claude/tests/rules-trim.test.sh` fail when a unit is gone from its declared
home or a home does not reach a declared consumer. Nothing moves yet; the
suite also stops declaring `CLAUDE.md` fixture-only, and floors and VERSION
follow.

**What was checked.**

- The whole diff; `rules_map_problems`, `rules_map_rows` and every helper
  line by line; all 63 new assertions.
- Vacuous matches: every one of the 91 units occurs exactly once in its
  home's normalised text, so no unit is satisfied by a second copy. The
  shortest is `cm.intro/2`, the `@.claude/harness/rules.md` include line,
  which is also unique.
- Procedure parts: `procedure.sh` finds its root from its own path, so the
  scratch root is self-contained. A non-zero exit or empty output reads as
  an empty part and the units report as lost: fail-closed. The fail-open
  print is caught and tested.
- AC-6: the counts are as the Contract says (0, 0, 2, 10), and the grep
  control sees the per-unit fork.
- Suite selection, in the clone: a change to each of `CLAUDE.md`,
  `rules.md`, `procedure.md`, `scripts/procedure.sh`, `.claude/hooks/lib.sh`,
  the `lead-po`, `test-developer` and `feature-developer` agent files,
  `rules-corpus.txt`, `rules-map.conf` and `_spawns.sh` selects `rules-trim`.
  `lead-designer.md` and `mutation-tester.md` do not, which is correct today:
  no registry row names them and the check never reads them; a row that does
  puts the path into `RULE_ROWS` and so into the suite's source.
- `ru.classify`'s consumer was put to the user on 2026-12-10 and kept; not
  re-raised.

**Should fix**

1. **A one-word `changed` row drops a paragraph, in one file, with the suite
   green** (`.claude/tests/rules-trim.test.sh:1213-1220`, `1761-1762`;
   `.claude/tests/rules-map.conf`)
   - **What this is:** a `changed` row lets a unit differ from the corpus: the
     unit is then judged by a needle found in its home.
   - **Problem:** any needle passes, and nothing pins the real registry's
     non-`rule` rows. In the clone, `rules.md` lines 131-132 (DV-1's
     paragraph) deleted and `changed | ru.phase-permissions/2 | rules.md | the
     | trimmed` appended to `rules-map.conf` gave `rules-trim: 113 passed, 0
     failed`. AC-5's "an edit in two files" covers `rule` rows only; Contract
     C-4's "the 28 `rule` rows and nothing else" has no assertion.
   - **Fix:** in `.claude/tests/rules-trim.test.sh`, assert the real
     registry's `changed` and `pointer` rows equal a list the suite carries
     (empty today), as `RULE_ROWS` does for `rule` rows. Raise the floor by
     one in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.
     Earn the new assertion with the mutation above.
   - **If we skip it:** HARNESS-154 to 156 add `changed` rows, and a rule
     reworded away there needs only a short needle in the data file to pass.
   - **Route:** RED

2. **Three consumer rows leave out someone who acts on the rule**
   (`.claude/tests/rules-map.conf`, rows `cm.run.suites`,
   `cm.run.code-vs-commit`, `cm.run.ci-local`; `RULE_ROWS` in
   `.claude/tests/rules-trim.test.sh`)
   - **What this is:** the consumer column says who must still be given a
     rule after a later story moves it.
   - **Problem:** `cm.run.suites` lists the GATES orchestrator and the test
     developer, but the planning `lead-po` acts on it (this story's own
     Contract C-6, "The suite's own header", is a planner applying the
     `fixture-only` rule); moved to `procedure:GATES` plus
     `test-developer.md`, the planner no longer gets it.
     `cm.run.code-vs-commit` and `cm.run.ci-local` list only
     `orchestrator:GATES`, but a session opening a PR outside the story loop
     (a harness refresh) prints no procedure block and would lose both - the
     reason C-3 gives for keeping `cm.run.queue` `unclear`.
   - **Fix:** add `role:lead-po` to `cm.run.suites`; make the other two
     `unclear`, in `.claude/tests/rules-map.conf` and `RULE_ROWS` in
     `.claude/tests/rules-trim.test.sh`. The AC-5 control at lines 1766-1767
     substitutes the literal `orchestrator:GATES, role:test-developer`, so it
     follows. Contract C-3 amended in place with the reason. No assertion
     count changes.
   - **If we skip it:** nothing breaks here, since nothing moves; HARNESS-154
     can then move these three paragraphs out of `CLAUDE.md` with the check
     silent. If declined, carry it into HARNESS-154's brief.
   - **Route:** RED

**Nice to have**

3. **Half the suite's time is the AC-6 block**
   (`.claude/tests/rules-trim.test.sh:1801-1837`)
   - **What this is:** the block that traces the check under `set -x` and
     counts the processes it starts.
   - **Problem:** profiled in the clone while the worktree's self-test ran:
     the suite took 83 s, this block 39.5 s, the other seven new blocks 23 s.
   - **Fix:** call `spawn_tally` once per trace and reuse it; trace the
     nine-part case once instead of running the check twice.
   - **If we skip it:** about 40 s more per local self-test run on this host;
     little on CI.
   - **Route:** RED

4. **A `procedure.sh` that errors is reported as lost units, with no cause**
   (`.claude/tests/rules-trim.test.sh:1244`)
   - **What this is:** the call that asks `procedure.sh` for one part in a
     scratch root holding three copied files.
   - **Problem:** its stderr goes to `/dev/null` and its exit status is not
     read; if `lib.sh` ever needs a fourth file at load, every unit homed in
     a procedure part prints `not in procedure:<part>` with nothing naming
     the error. Fail-closed, so nothing passes wrongly.
   - **Fix:** on a non-zero exit print one line, `procedure:<part>:
     procedure.sh exited <n>`, beside the fail-open line, with one fixture.
   - **If we skip it:** a slower diagnosis on the day it happens; no real
     registry row names a procedure part yet.
   - **Route:** RED

Not checked: the suite on Linux CI (Windows only), and the full self-test,
which was the orchestrator's run in progress.

Verdict: Ship.

**Orchestrator's disposition, round 1.** Findings 1 and 2 (Should fix,
`RED`) are taken: one return to RED, entries R-1 and R-2 under
`## Regressions`. Each Fix names only `.claude/tests/` files, which
`classify.sh` calls `harness` (writable in RED). Findings 3 and 4 are
Nice-to-have and are listed only. No `GATES` finding, so no
`Carried to GREEN:` line.


### Round 2 (a review of the fixes for R-1 and R-2)

Dispatched at the second GATES → REVIEW, 2026-12-11, as a fresh `lead-po` on
the DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2
(`claude-fable-5-2`), as the dispatch reports; no override in its brief. It
ran beside the `--changed` self-test, wrote nothing in the worktree, and
experimented in a `git archive HEAD` copy (`5819ce5`) at the session
scratchpad (`r2/c`), where it ran the `rules-trim` suite twice. Its report,
as returned:

**What this change does.** Since `c4158f2` the fix adds one assertion that
the real registry holds the 28 `rule` rows and no other row (helper
`rules_map_other_rows`, empty `OTHER_ROWS`), widens three consumer lists in
the registry and `RULE_ROWS`, rewrites the AC-5 control's substitution to
match, and raises the `rules-trim` floor 113 → 114.

**What was checked.**

- Baseline in the copy: `rules-trim: 114 passed, 0 failed`, floor 114 met.
- Round 1's exploit replayed end to end: `rules.md` lines 131-132 deleted
  and a `changed` row appended (no spaces, CRLF): `rules-trim: 113 passed,
  1 failed`, only the new assertion, `actual: 28 rule rows; other rows:
  [changed | ru.phase-permissions/2 | rules.md | the]`. Round 1 measured
  113/0 for the same exploit. The hole is closed.
- Other row shapes: 15 registry variants through both AC-5 comparisons and
  through `rm_parse`, looking for a row the parser acts on and the new
  assertion misses. None exists:

  | Variant appended to the real registry | rule-row equality | new assertion | parser sees |
  |---|---|---|---|
  | none (real file) | pass | pass | 28 rules |
  | `changed` row, spaced | pass | FAIL | 1 changed |
  | `changed`, no spaces, CRLF | pass | FAIL | 1 changed |
  | `changed`, leading tab, no final newline | pass | FAIL | 1 changed |
  | `changed`, leading vertical tab / form feed | pass | FAIL | 1 changed |
  | `pointer` row | pass | FAIL | 1 pointer |
  | `Changed` (misspelt) | pass | FAIL | nothing |
  | `changed` behind a BOM, a no-break space, or a mid-line CR | pass | FAIL | nothing |
  | whole file converted to CRLF | pass | pass | 28 rules (correct: nothing changed) |
  | 29th `rule` row with extra fields | FAIL | FAIL | 29 rules |
  | a 5th field on an existing `rule` row | pass | pass | 28 rules; the parser ignores the field |
  | empty file / missing file | FAIL | FAIL | 0 |

  It holds by construction: `rules_map_other_rows` reads lines exactly as
  `rm_parse` does (same CR strip, trim, comment and blank test, `IFS='|'`
  split) and prints every row whose first field is not `rule`.
- The rewritten AC-5 control: the substituted literal occurs once in the
  registry (line 57) and nowhere in its comments; it still removes exactly
  one `role:` consumer from one rule, and the control still asserts the copy
  differs from `RULE_ROWS` in that row only. Meaning kept.
- Text the fix touched: the AC-5 describe holds 11 assertions, as the test
  plan says; 114 - 50 = 64 new. The floors history, `floors.test.sh`, the
  registry and suite headers, and the C-3, C-4 and C-6 amendments agree with
  the code. R-1 and R-2 carry their adjudication lines and fenced output;
  DV-1 (112/2) and DV-3 (107/7) are re-run and pasted with restore lines.
- Round 1's findings 3 and 4: the fix does not change their case; not
  re-raised.

No findings.

**Notes for the orchestrator, not findings on this diff:**

1. `HARNESS-154` (PLANNED, on `main`) can no longer be built as written: its
   Context table moves `cm.run.ci-local` and `cm.run.code-vs-commit` to
   `procedure:GATES` only and `cm.run.suites` to `procedure:GATES` plus
   `test-developer.md`. After R-2 the first two are `unclear` (only
   `CLAUDE.md` or `rules.md` deliver to it) and `cm.run.suites` has
   `role:lead-po`, which neither planned home reaches, so the check prints a
   line for each. Its "five blocks", the 10,400-byte target and AC-2's
   `unclear` list follow from that. It needs re-planning before it starts;
   how much still moves is a product question.
2. A missing newline joined two `## Model guidance` bullets in this story
   (fixed by the orchestrator in the same commit as this round).

Not checked: the suite on Linux CI (Windows host only), and the `--changed`
self-test, which was the orchestrator's run in progress.

Verdict: Ship.

**Orchestrator's disposition, round 2.** No findings. Note 1 goes to the
user with this report and into HARNESS-154's re-plan; it changes nothing in
this story.
## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-11T00:30:50Z
    commit: 8348608
    tree:   79900493269d424817682c08b15d2cd4611a6330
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

- Planned 2026-12-08 from the runtime audit, round 2, "careful" group: each
  item is a speed-up that is safe only if done carefully, so each story
  carries a check that it weakened nothing, and that check may not cost back
  what the audit saved. This story is that check for item 10.
- The consumer column in C-3 is the planner's judgement and the part a
  reviewer should read hardest. Moving a rule later means its row already
  says who must still be given it.
- In a consumer project `CLAUDE.md` is the project's own file and a refresh
  leaves it, so text moved out of it by HARNESS-154 stays in a consumer's
  copy until someone merges it by hand. That costs the saving there, never a
  rule: the new homes are files a refresh replaces.

**Re-check before RED, 2026-12-10, against `7591d0f` (release 175).** PO
decisions, numbered. The acceptance criteria were not changed.

1. **Baseline.** `7591d0f`. `CLAUDE.md` and `rules.md` are byte-identical
   to `6128275`, so the planned text stands; six `rules.md` ranges in C-3
   were one line long and are corrected to the file's.
2. **A top-level list item is a unit (C-2).** As planned, a unit was a
   maximal run of non-blank lines, which makes `# Non-negotiables` one
   unit of 125 lines: one `changed` row with one needle could then stand
   in for every non-negotiable at once. With list items as units the
   corpus is 91 units, and a reworded rule costs a needle for that rule.
3. **A procedure part is read through a stub story (C-5).** The planned
   call, `procedure.sh --parts <part>` with no id, prints the whole file
   (measured). The check copies the script, `lib.sh` and `procedure.md`
   into a scratch root with one stub story and asks there. It still asks
   the script; it re-implements no marker. `scripts/procedure.sh` is not
   changed, so no other story's file is touched.
4. **Both commands always print the phase block, `returns` and `rules`
   (C-5).** Settled now, not left to RED. `head` and `finish` are
   `/advance-story`'s alone.
5. **RED writes the check; GREEN is the VERSION bump (C-0).** The check is
   a function in a suite, as in HARNESS-092 and HARNESS-171. RED runs the
   assertions once before the functions exist, so every control that
   expects a line is watched to fail; the assertions that expect silence
   are earned by DV-1.
6. **Messages and precedence (C-6).** The criteria give six messages; the
   other eight are settled in C-6, with the rules that keep each control
   to one line: a lost unit is reported as lost and not also as
   unreachable, and a rule with an unknown token is judged no further.
7. **AC-7's reading (C-6).** On a bootstrapped or adopted tree
   `CLAUDE.md` is not read and is taken to hold everything, so a rule
   that names it among its homes is not judged for loss there. This is
   wider than "a unit whose only home is `CLAUDE.md`": the registry
   records homes per rule, not per unit, so on a consumer's tree the
   check cannot know which of two homes a unit was left in. This
   repository and CI read `template` and judge everything.
8. **`LEFT_SINCE_CLAUDE_MD` stays `HARNESS-145`.** The story does pin
   `CLAUDE.md`'s text, contrary to the planned reason; the constant stays
   because `CLAUDE.md` has not changed since HARNESS-136. Changing it
   would touch `_lib.sh`, which every suite sources.
9. **The suite stops declaring `CLAUDE.md` fixture-only (C-6).** It now
   reads the file. Two lists in `selftest-needed.test.sh` follow, so
   `touches:` and `**Writes:**` gain that file.
10. **DV-1 deletes another paragraph**, lines 131-132, which no older
    assertion pins, so the expected count is exactly the two new
    assertions. DV-3 is added for the unreachable half, with its reason
    in the section.
11. **Gate.** Every gate in `project.conf` has an empty command
    (`bash scripts/gates.sh --list`: all eight `<unconfigured>`). The
    artifact is judged by `bash scripts/selftest.sh rules-trim`, which CI
    runs on the PR (`gates.yml` runs `selftest.sh --ci`, which runs every
    suite when the PR changes a harness path). `required_gates: []` stays.
12. **Epic.** `epic:` is empty and `docs/backlog/epics/` holds no epic for
    this round, so there is no done-when to check the criteria against.
13. **Open for the user, not blocking RED:** `ru.classify` is lines 47-78
    as planned (1,592 bytes, the figure HARNESS-155 uses). Lines 47-52,
    "Categories are decided by `paths.conf`" and the one-path
    `classify.sh` example, are arguably every agent's. Kept as planned:
    `CLAUDE.md` line 180 keeps the command in front of everyone, and
    nothing moves in this story. The row is one line to change before
    HARNESS-155 moves it.
- User decision (2026-12-10), on the PLANNED re-check's one question: `ru.classify` keeps `rules.md` lines 47-78, as planned ("Keep 47–78"). C-3 and HARNESS-155's byte target stand.
- RED (2026-12-10), orchestrator check: `attest.sh check` on tree `5f263587`, each `status: ok`, `exit: 0`: `selftest.sh rules-trim` (log `20261210T223704Z.273.log`, `rules-trim: 113 passed, 0 failed`), `selftest-needed` (`20261210T223744Z.2022.log`), `floors` (`20261210T224356Z.19491.log`), `shipped-docs` (`20261210T224402Z.19878.log`), `gates.sh --fast` (`20261210T224414Z.1107.log`, `All required gates passed (0 ran, 5 unconfigured, 0 known).`). Step 1's log `20261210T221812Z.1787.log` reads `rules-trim: 74 passed, 39 failed`, 39 FAIL lines, and no error but the `command not found` for the two undefined functions: the controls were red for want of the check. `git diff 53c8e89 --cached` touches nothing under `scripts/`, `CLAUDE.md`, `.claude/harness/` or `.claude/agents/`. I ran nothing myself. DV-3's expected count is 7 per the handoff (not the planned 5); GATES copies it into the DV block.
- GREEN (2026-12-10), orchestrator check: staged diff is `.claude/harness/VERSION` 175 -> 176 only (origin/main at 175); `git diff 225c819 -- .claude/tests` is empty. `attest.sh check` on tree `d992f8a5`, both `status: ok`, `exit: 0`: `selftest.sh rules-trim` (log `20261210T232051Z.5680.log`, `rules-trim: 113 passed, 0 failed`, floor met) and `gates.sh` (log `20261210T232231Z.505.log`, `All required gates passed (0 ran, 7 unconfigured, 0 known).`); `## Gate results` is on the stamp's tree `31d2e81a`. The developer re-measured the per-unit grep counter control at 91, as the handoff records. I ran nothing myself.
- GATES (2026-12-10): GREEN's full gate run stands, tree 31d2e81a72808e3caf6cb80b3ec03090b2f98bc8; not run again. DV-1 (111/2), DV-2 (identical, 91 lines, 36,724 bytes) and DV-3 (106/7) run by the orchestrator, results under `## Deferred verifications`; `mutate.sh --check` clean.
- GATES → REVIEW, round 1 (2026-12-10): `selftest-needed` answered `run`; `--floors` named `floors`, `rules-trim`, `selftest-needed`. `floors` (9/0) and `rules-trim` passed alone. The diff review returned with two Should-fix `RED` findings while `selftest-needed` ran, so the story returned to RED (R-1, R-2). I stopped the background chain before its `--changed` run started, since that run would have judged a superseded tree; the `selftest-needed` run already in flight finished on its own: `selftest-needed: 1552 passed, 1 failed`, `FAIL C-2: an unmapped h115-aa.conf before P3 in sort order gives the reason, as today [from subdir]: stderr is exactly the pinned text`. It ran while the first R-1/R-2 dispatch edited the tree; its cause is not known. The same suite on the finished tree: 1553/0 (log `20261211T001333Z.2151.log`).
- RED return (2026-12-11), orchestrator check: `attest.sh check` on tree `3b0bd473`, each `status: ok`, `exit: 0`: `rules-trim` (114/0), `floors`, `selftest-needed` (1553/0), `gates.sh --fast`. `mutate.sh --check` clean. Staged diff: the three registry rows as finding 2 asks, `OTHER_ROWS` and its assertion (finding 1), floors `rules-trim` 113 -> 114. I ran nothing myself.
- GREEN after return R-1/R-2 (2026-12-11): a no-op, not dispatched. VERSION is already `176 (2026-12-10)`; `git diff 8348608` touched only the story's phase line. The suite and the fast gates were already recorded on this tree: `attest.sh check` on `3b0bd473`, `status: ok`, `exit: 0` for `selftest.sh rules-trim` (114/0) and `gates.sh --fast`. I ran the closing full gate run myself: `bash scripts/attest.sh -- bash scripts/gates.sh`, `exit: 0`, log `20261211T003047Z.1360.log`, `All required gates passed (0 ran, 7 unconfigured, 0 known).`, `## Gate results` on tree `79900493`.
- GATES after return R-1/R-2 (2026-12-11): GREEN's full gate run stands, tree 79900493269d424817682c08b15d2cd4611a6330; not run again. DV-1 (112/2) and DV-3 (107/7) re-run by the orchestrator on `9307d1c`; DV-2 stands (corpus unchanged). `mutate.sh --check` clean.
- GATES → REVIEW, round 2 (2026-12-11): `--floors` named `floors`, `rules-trim`, `selftest-needed`; each already had a run recorded on this tree (`3b0bd473`, `status: ok`, `exit: 0`, from the return's runs: logs `20261211T001311Z.1565.log`, `20261211T000930Z.1956.log`, `20261211T001333Z.2151.log`), and the commits since touched only this story, so they were not run again. `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`: header `selftest: --changed — 9 of 38 suite(s) selected: doctor floors grep-count lib rules-trim selftest-needed shipped-docs sigpipe worktree`; `attest.sh check`: `fresh` on `3b0bd473`, `exit: 0`, `duration: 381s`, `last: 9 harness suite(s) passed.` (floors: 2445 executed, 2445 declared). Diff review round 2: `Verdict: Ship.`, no findings.
- Round 2's note 1 for HARNESS-154: after R-2, HARNESS-154's planned homes for `cm.run.ci-local`, `cm.run.code-vs-commit` and `cm.run.suites` no longer satisfy this check; HARNESS-154 needs re-planning before it leaves PLANNED. Reported to the user 2026-12-11.
- DONE (2026-12-11): merged as #250 (merge `d3cc3af`). CI on `dc41189`: gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48684896203 (3 m 32 s; `38 harness suite(s) passed.`, `rules-trim: 114 passed, 0 failed`, floors 10784 executed / 10718 declared), boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48684896159 (6 s). No limit near.
