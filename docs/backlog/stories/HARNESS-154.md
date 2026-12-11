---
id: HARNESS-154
title: CLAUDE.md keeps what every turn needs, and the rest is delivered where it is used
slug: claude-md-keeps-what-every-turn-needs-an
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-154-claude-md-keeps-what-every-turn-needs-an
depends_on: [HARNESS-153]      # true ordering: it moves text under the check HARNESS-153 builds. It shares procedure.md, the two developer agent files, lead-po.md, plan.sh, the floors files and VERSION with HARNESS-147 to 152, 155 and 156: collisions, which touches: declares
touches: [CLAUDE.md, .claude/harness/procedure.md, .claude/agents/test-developer.md, .claude/agents/feature-developer.md, .claude/agents/lead-po.md, .claude/skills/parallel-stories/SKILL.md, scripts/plan.sh, .claude/tests/rules-map.conf, .claude/tests/rules-trim.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/attest.test.sh, .claude/tests/plan.test.sh, .claude/tests/_lib.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # all eight gates are unconfigured here (gates.sh --list at fdaa67b), so none can be required; the artifact is judged by the rules-trim, selftest-needed and attest suites, which CI runs on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10
(evidence CX-1), first batch: `CLAUDE.md`. Which paragraphs may move, and to
whom, is the registry HARNESS-153 merged, `.claude/tests/rules-map.conf`,
checked by `rules_map_problems` in `.claude/tests/rules-trim.test.sh`. This
story makes the moves that registry allows out of `CLAUDE.md`.

**Re-planned 2026-12-10 against HARNESS-153 as merged (`fdaa67b`, release
176).** The first plan (2026-12-08) moved five paragraphs. HARNESS-153's
return R-2 changed three of their consumer rows, so two of the five can no
longer move and one needs a third home. Six things in this plan are the
product owner's to settle and were settled by the user on 2026-12-10: Notes, PO-1 to PO-6.
Every criterion or number that depends on one carries its tag. The story
does not leave PLANNED until each tag is answered and removed.

**Today (`fdaa67b`).** `CLAUDE.md` is 14,085 bytes and 246 lines, sent on
every call of every agent. `git diff 6128275 fdaa67b -- CLAUDE.md` is empty,
so the line numbers of the first plan still hold. Bytes are `sed -n
'<range>p' CLAUDE.md | wc -c`, each paragraph with its trailing blank line.

| Rule | Lines | Bytes | Consumers (registry as merged) | This story |
|---|---|---|---|---|
| `cm.two-stories` | 81-140 | 3,059 | `on-event:second-worktree` | moves to `.claude/skills/parallel-stories/SKILL.md`; 781 bytes stay (C-2) |
| `cm.run.suites` | 194-200 | 415 | `orchestrator:GATES`, `role:test-developer`, `role:lead-po` | moves to `procedure:GATES`, `test-developer.md`, `lead-po.md` (PO-2, decided) |
| `cm.run.fast` | 218-224 | 399 | `role:test-developer`, `role:feature-developer`, `orchestrator:RED`, `orchestrator:GREEN` | moves to both developer agent files, `procedure:RED`, `procedure:GREEN` |
| `cm.run.code-vs-commit` | 201-206 | 344 | `unclear` | **stays** (PO-1, decided) |
| `cm.run.ci-local` | 207-217 | 753 | `unclear` | **stays** (PO-1, decided) |
| `cm.run.mutate` | 188-193 | 391 | `unclear` | stays, as first planned |
| `cm.run.queue` | 225-231 | 430 | `unclear` | stays, as first planned |

The first plan's byte column (659, 390, 350, 330) was wrong for four of the
five rows; the column above is measured.

**After.** `CLAUDE.md` is 10,993 bytes as C-2 writes it, and at most 11,300
(PO-3, decided). The saving is 3,092 bytes off every call of every
agent. Each moved paragraph is, word for word, in every home its consumers
are given.

**What stays, and why.** The law, the loop, the phase lock, the command
block, "Where things live", "Context discipline" and "Reporting to the
user" are `all`. The four `unclear` paragraphs stay because nothing but the
always-loaded text delivers to `unclear` (`rules-map.conf`, header): a
session that opens a PR outside the story loop prints no procedure block
and loads no agent file, and still acts on them.

**Is anything weaker? It must not be, and three criteria say so.** AC-1
holds every moved paragraph to a home each of its consumers is given. AC-3
holds every existing assertion over the moved text to the same text at its
new home. AC-4 refuses a reference left pointing at the old place.

**Per-run cost.** `rules_map_problems` reads three procedure parts once the
registry names them: one `mkdir` and three `bash` per call, 4 processes
where it starts 0 today, under HARNESS-153's bound of 10. The saving is paid
back only where a consumer reads its own copy: 415 bytes in `lead-po.md`,
814 in `test-developer.md`, 399 in `feature-developer.md`, 415 in the GATES
procedure part, 399 in each of the RED and GREEN parts.

**The gate that fails if this story breaks.** `bash scripts/gates.sh
--list`, read at `fdaa67b`: all eight gates are `<unconfigured>` with
`evidence: <none>`, so no gate in `project.conf` reads any path this story
writes and none can be named in `required_gates`. The artifact is judged by
the harness self-test: `bash scripts/selftest.sh rules-trim selftest-needed
attest`, which CI runs on every PR (`.github/workflows/gates.yml`, the
`selftest.sh --ci` step and the full `selftest.sh` job). HARNESS-153 was
judged the same way.

## Acceptance criteria

- **AC-1 (every moved paragraph is given to everyone who acts on it)** —
  Given the real tree after the move, when `rules_map_problems` runs over
  it, then it prints nothing on either reading: every unit of
  `cm.two-stories`, `cm.run.suites` and `cm.run.fast` (PO-1, PO-2: decided)
  is in a home that delivers to each of its consumers.
  *Control:* on a copy of the real tree with `cm.run.fast`'s paragraph
  removed from `.claude/agents/feature-developer.md` alone, the check gives
  exactly one line, `cm.run.fast: role:feature-developer is not given
  .claude/agents/test-developer.md, .claude/agents/feature-developer.md,
  procedure:RED, procedure:GREEN`.
- **AC-2 (the consumers did not shrink)** — Given the registry, when the
  suite compares it with its own lists, then the consumer column of all 28
  rules is HARNESS-153's as merged (C-5), and the four `unclear` rules of
  `CLAUDE.md` (`cm.run.mutate`, `cm.run.code-vs-commit`, `cm.run.ci-local`,
  `cm.run.queue`) still have `CLAUDE.md` as their only home. *Control:* a
  copy of the registry with `role:test-developer` removed from
  `cm.run.suites` fails the equality assertion, differing in exactly that
  row.
- **AC-3 (no assertion was dropped to make room)** (PO-4: decided) —
  Given the suites that pinned the moved paragraphs in `CLAUDE.md`
  (`selftest-needed` for `cm.run.suites`, `attest` for `cm.run.fast`), when
  they run, then every such assertion still runs, reads the paragraph at
  each of its new homes, and keeps its expected value, except the
  assertions C-4 lists by title with the value each takes; and no suite's
  floor is lower than before. *Control:* with one line of the paragraph
  reworded at one new home, the assertion that pinned that line in
  `CLAUDE.md` fails for that home.
- **AC-4 (nothing points at the old place)** — Given every file under
  `.claude/` and `scripts/` but the ones C-3 excludes, when the suite scans
  for the moved paragraphs' old addresses (C-3's needles), then none is
  found. *Control:* a fixture file holding the line "see `CLAUDE.md`, \"Two
  stories at once\"" gives exactly one line, `<path>: points at text
  CLAUDE.md no longer holds`.
- **AC-5 (the pointer says when)** — Given `CLAUDE.md`, when the suite
  reads it, then it holds C-2's trigger line, which names
  `.claude/skills/parallel-stories/SKILL.md` and says to read it before
  starting a second story in a second worktree, and the three rules an
  agent must hold before it has read the skill are still in `CLAUDE.md`
  word for word, once each: "One worktree, one story, one lock",
  "`UNKNOWN` is not `clear`", and "Never read `UNKNOWN` as permission".
  *Control:* with the trigger line deleted, `rules_map_problems` gives
  exactly `cm.two-stories: no line in the always-loaded text points at
  .claude/skills/parallel-stories/SKILL.md`.
- **AC-6 (the saving)** (PO-3: decided) — Given the tree after the
  move, when the suite measures `CLAUDE.md`, then it is at most 11,300
  bytes. *Control:* a file of 11,301 bytes fails and one of 11,300 passes.
  The same block checks that no agent file grew by more than 1,200 bytes
  and no procedure part by more than 1,500 over C-6's baselines, so the
  bytes were moved to their consumers and not copied to everyone.
- **AC-7 (a consumer's own `CLAUDE.md`)** — Given a `bootstrapped` or
  `adopted` tree, when the suites run, then every assertion on `CLAUDE.md`'s
  size or wording stands down through `left_pin`, exactly one assertion on
  every reading, and the assertions on the agent files, the procedure and
  the skill are judged. `LEFT_SINCE_CLAUDE_MD` is `HARNESS-154`.

## Contract

**Writes:** `CLAUDE.md`, `.claude/harness/procedure.md`, `.claude/agents/test-developer.md`, `.claude/agents/feature-developer.md`, `.claude/agents/lead-po.md`, `.claude/skills/parallel-stories/SKILL.md`, `scripts/plan.sh`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/_lib.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen once the story
leaves PLANNED; this section is not. An amendment that changes how many
assertions see a verdict restates DV-1's expected count in the
same edit.

Every line number and value below was read on `fdaa67b` (release 176),
2026-12-10, on `main`. If any Writes path differs from `fdaa67b` when RED
starts, RED says so, uses the newer text and re-measures C-6.

`.claude/tests/rules-corpus.txt` is **not** written: the corpus is the text
as it stood at `7591d0f`, and a paragraph moved word for word is still that
unit. `.claude/agents/lead-po.md` is written only under PO-2's option (a).

**C-0. The phases, since the checks live in suites.** Every Writes path
classifies as `harness` (`bash scripts/classify.sh <path>`), so the lock
lets any phase write any of them and the split is by decision.

| Phase | Who | Writes |
|---|---|---|
| RED | `test-developer` | the four suites, `_lib.sh`'s constant, `floors.conf`, `floors.test.sh`. The suites load and run; the assertions over the real tree are red because nothing has moved. The handoff lists every new assertion that passed on arrival with the control that earns it |
| GREEN | `feature-developer` | `CLAUDE.md`, `procedure.md`, the three agent files, the skill, `rules-map.conf`, the comment in `scripts/plan.sh`, `VERSION` (177). It shows `git diff <RED commit> -- .claude/tests ':!.claude/tests/rules-map.conf'` empty |
| GATES | orchestrator | DV-1, DV-2 |

`rules-map.conf` sits under `.claude/tests/` and is GREEN's all the same:
it is the declaration of where each rule lives, the thing the check judges.
Its double in the suite, `RULE_ROWS` and `OTHER_ROWS`, is the test, and is
RED's. So the two-file edit the registry's header asks for is made across
the RED and GREEN commits of one story; GREEN rewrites lines 44-47 of that
header to say what is now true.

**C-1. What moves, and the registry after it.** Three rules, each paragraph
whole and word for word, pasted at column 0 with `CLAUDE.md`'s own line
breaks and a blank line before and after, in **every** home below. No
`changed` row is used in this story: where a home already says something
close (`procedure.md` lines 392-393 on `fixture-only`), the paragraph is
pasted all the same, because the line pins of C-4 read it there.

```
rule | cm.two-stories | on-event:second-worktree | .claude/skills/parallel-stories/SKILL.md
rule | cm.run.suites  | orchestrator:GATES, role:test-developer, role:lead-po | procedure:GATES, .claude/agents/test-developer.md, .claude/agents/lead-po.md
rule | cm.run.fast    | role:test-developer, role:feature-developer, orchestrator:RED, orchestrator:GREEN | .claude/agents/test-developer.md, .claude/agents/feature-developer.md, procedure:RED, procedure:GREEN
pointer | cm.two-stories | .claude/skills/parallel-stories/SKILL.md | Before starting a second story in a second worktree, read `.claude/skills/parallel-stories/SKILL.md`.
```

The other 25 `rule` rows are unchanged. `RULE_ROWS` carries the three rows
in `rules_map_rows`' shape; `OTHER_ROWS` is exactly the one `pointer` row in
`rules_map_other_rows`' shape. The order of homes is the order above: AC-1's
control line prints it.

Why each home delivers (`rm_delivers`, lines 1206-1217): a `role:<agent>`
is given `.claude/agents/<agent>.md`; `orchestrator:<PHASE>` is given
`procedure:<PHASE>`; `on-event:<name>` is given a pointer home. For each
consumer one home that delivers to it must hold **every** unit of the rule
(lines 1418-1432), so the skill holds all 12 units of `cm.two-stories`,
including the ones whose words also stay in `CLAUDE.md`.

A procedure part is read by `procedure.sh` through a stub story, which turns
every literal `$1` into the stub's id (HARNESS-153 C-5). Neither moved
paragraph holds `$1`; `cm.run.suites` holds `$REPO_ROOT/`, which is
untouched.

**C-2. What stays under `## Two stories at once`.** The section becomes
exactly these 16 lines, 781 bytes, the last a blank line (shown indented
by four spaces so that the heading is not read as a section of this story;
in `CLAUDE.md` every line starts at column 0):

    ## Two stories at once

    **One worktree, one story, one lock.** The lock is already per-worktree:
    `.claude/state/*` is gitignored and a git worktree has its own working
    directory, so each gets its own `current-story.env`, its own gate stamp and its
    own copy of the harness. Nothing is shared and nothing coordinates them.

    **`UNKNOWN` is not `clear`.** `bash scripts/plan.sh conflicts` reports each
    pair of stories as `CONFLICT`, `clear` or `UNKNOWN`, and `UNKNOWN` means a
    story declared nothing to judge. Never read `UNKNOWN` as permission. The
    command exits non-zero only on a real `CONFLICT`, precisely so that the
    ordinary unjudgeable case does not train you to ignore it.

    Before starting a second story in a second worktree, read
    `.claude/skills/parallel-stories/SKILL.md`.


The criteria fix the three quoted rules and the trigger line; the rest of
this text is the Contract's. If RED or GREEN changes it, C-4's line numbers
and C-6's sizes are re-measured in the same edit.

The skill holds lines 83-139 of today's `CLAUDE.md` word for word, all 12
units, code fences included, under frontmatter with `name:
parallel-stories` and a `description` that says when to use it in the
trigger line's words: before starting a second story in a second worktree.
The command block under `## Running things` is unchanged, including its
`plan.sh conflicts` line.

**C-3. The old-address scan (AC-4). New; HARNESS-153 has none.** A new
function in `rules-trim.test.sh`:

`old_address_problems <root>` prints one line per file,
`<path relative to root>: points at text CLAUDE.md no longer holds`, in
`LC_ALL=C` path order, for every regular file under `<root>/.claude` and
`<root>/scripts` that has a line holding `CLAUDE.md` and, on the same line,
one of the needles. Fixed strings, case-sensitive. Silent on a compliant
tree; always returns 0.

Needles: `Two stories at once`, `worktree recipe`, `declaration line`,
`--fast paragraph`, `` `--fast` exists because ``.

Not scanned: `.claude/state/**`, `.claude/worktrees/**`, and the three files
that carry the phrases as data, `.claude/tests/rules-trim.test.sh`,
`.claude/tests/rules-corpus.txt`, `.claude/tests/rules-map.conf`.

The real-tree assertion goes through `left_pin`: the claim is about what
`CLAUDE.md` holds, and a consumer's own `CLAUDE.md` may still hold all of
it. The fixture controls are plain assertions.

Known limit, written here and in the function's header: a reference whose
`CLAUDE.md` and needle fall on different lines is not seen.

Real referrers at `fdaa67b`, found with `grep -rn` over `.claude` and
`scripts` (RED re-runs it and states in the handoff that this list was
checked against the tree):

| Referrer | What it says | Disposition |
|---|---|---|
| `scripts/plan.sh:741` | "the worktree recipe in CLAUDE.md" (comment) | GREEN names the skill instead |
| `.claude/tests/plan.test.sh:2419` | the same phrase (comment) | RED names the skill instead |
| `.claude/tests/attest.test.sh:1358`, `1530`, `1842-1849` | "CLAUDE.md's ... `--fast` exists because paragraph", "CLAUDE.md's --fast paragraph alone" | RED, with C-4's guard change |
| `.claude/tests/selftest-needed.test.sh:1014`, `1068-1104`, `1482-1484` | "CLAUDE.md's declaration line N" | RED, with C-4's pins |
| `.claude/hooks/lib.sh:857` | "One worktree, one story, one lock" (CLAUDE.md) | still true (C-2 keeps it); no needle matches; not written |
| `.claude/tests/plan.test.sh:1164` | "Running two stories at once needs" | lower-case `t`, no `CLAUDE.md` on the line; not a referrer |

No file under `.claude/agents`, `.claude/commands`, `.claude/skills` or
`.claude/harness` names `CLAUDE.md` together with any moved text.

*Checked by RED, 2026-12-10,* with the needles on the same line as
`CLAUDE.md` (the scan's own rule) over `.claude` and `scripts` at `98b5e02`:
exactly these lines matched, `attest.test.sh` 1358, 1530, 1849;
`plan.test.sh` 2419; `selftest-needed.test.sh` 1068-1071, 1482-1484;
`scripts/plan.sh` 741. The table's ranges are wider than the matches but
cover them: `selftest-needed.test.sh:1014` (a `describe` reading "the header
and CLAUDE.md declare") and 1072-1104, and `attest.test.sh` 1842-1848, hold
no needle on a `CLAUDE.md` line. No referrer is missing. After RED's edits
the scan over the real tree prints exactly `scripts/plan.sh: points at
text CLAUDE.md no longer holds`, which is GREEN's to clear.

`README.md` lists the skills in a tree diagram (lines 408-410) and is not
in the scan; adding the new skill there is not part of this story.

**C-4. The pins that move, and the assertions whose value changes
(AC-3).** RED lists every assertion title that reads a moved paragraph,
before and after; the list is the evidence for DV-2. Found at `fdaa67b`:

*`selftest-needed.test.sh`, `cm.run.suites`.* `cm096` (line 1065, 9
`left_pin`s) and `cm115` (line 1479, 3 `left_pin`s), called at 1112, 1487,
1497 and 1498, counted at 1500.

| Assertion (title as it is) | After |
|---|---|
| "CLAUDE.md's declaration line 1..6 appears exactly once" (6: `CM_P1`-`CM_P6`) | one plain `assert_eq` per line per home, expected `1` unchanged, the home's name in place of `CLAUDE.md`: 18 assertions over `procedure.md`, `test-developer.md`, `lead-po.md` |
| "CLAUDE.md's old declaration line 3 ... is gone", "no line of CLAUDE.md still claims a test-data mention does not reach `all`" | one per home, expected `0` unchanged |
| "the declaration is its own paragraph directly before the one beginning `gates.sh` judges the **code**" | **value changes** (PO-4): per home, the six lines are consecutive with a blank line before and after. The neighbour in `CLAUDE.md` is no longer the point |
| "the declaration sits in ## Running things" | **retired** (PO-4): where the paragraph lives is now the registry's `cm.run.suites` row, which AC-1 and AC-2 hold |
| "the code block holding --suites still closes directly into the `mutate.sh` exists paragraph" | unchanged, still `left_pin` on `CLAUDE.md` |
| "CLAUDE.md lines 160-162 are still the selftest-needed.sh, --suites and --changed lines, byte for byte" | **title and line numbers change**: lines 116-118 (the section shrinks from 60 lines to 16). Text unchanged |
| "HARNESS-145 AC-5: the three CLAUDE.md blocks execute as many assertions ..." `4 9 3 \| 4 9 3 \| 0` | **value changes**: the counts of `left_pin`s left in `cm096` and `cm115`. RED writes the new triple and says how it counted |

For a `procedure:` home the pins read `.claude/harness/procedure.md` whole;
which part holds the paragraph is `rules_map_problems`' question.

*`attest.test.sh`, `cm.run.fast`.* The pin is a guard, not a line count:
`green_close_problems <root>` (line 1447; callers `expect_gc` 1625, `gc145`
1767, lines 1775 and 2343) prints `<file>: still says GREEN ends with
--fast` when a file matches `FC_RES` (line 1361), and reads `CLAUDE.md` and
two skills whole (lines 1513-1518). Its signature does not change. It also
reads the two developer agent files whole, the paragraph's new homes
outside `procedure.md`, which it already reads through `procedure_view`.
`gc_tree` (line 1522) gains compliant copies of both files. The
`CLAUDE.md` cases stay: the `--fast` comment in the command block is still
there, so "CLAUDE.md's --fast comment alone" keeps its value, and
"CLAUDE.md's --fast paragraph alone" (line 1849) becomes the same
regression made in `feature-developer.md`, expecting
`.claude/agents/feature-developer.md: still says GREEN ends with --fast`.
That is AC-3's control for this rule.

*Amended by RED, 2026-12-10.* "Which it already reads through
`procedure_view`" does not hold for this guard's needle: `procedure_view`
feeds only the three advance-story regions, and none of them applies
`FC_RES`, so a `RED and GREEN` regression of the paragraph in
`procedure:RED` or `procedure:GREEN` would pass. AC-3 asks for every new
home, so `green_close_problems` also reads `.claude/harness/procedure.md`
whole, through `says_green_fast`, **only when the file is present**
(`procedure_view` treats it as optional; a missing one is not a new line).
`gc_tree` gains compliant copies of all three files (the two agent files
and a `procedure.md` holding the paragraph and no `**X → Y.**` line, so the
regions stay advance-story's), and its `CLAUDE.md` loses the paragraph, as
the real one does. The one regression of line 1849 is made at each of the
three files the guard reads whole (titles `AC-8: <path>'s --fast paragraph
alone`), plus "HARNESS-154: a tree without procedure.md is not reported for
it". attest goes from 260 to 263 executed. The real tree's four
procedure-free sites pass today (checked: none of the five files matches
`FC_RES`).

*Amended by RED, 2026-12-10 (`selftest-needed.test.sh`).* `cm115` keeps
**one** `left_pin`, not zero: "CLAUDE.md holds none of the six lines of the
--suites paragraph: it moved to its homes and was not copied", expected
`0`. Without it nothing but AC-6's byte bound says the paragraph left
`CLAUDE.md`. Its three line pins become `h154_decl115`'s per home. The
triple is therefore `4 2 1 | 4 2 1 | 0`, counted as the `left_pin` calls
left in each function body: `cm094` 4 (unchanged); `cm096` 2 (the
code-block pin and the line-number pin); `cm115` 1. The per-home pins are
`h154_decl096` (6 per home: lines 1-3, old line 3 gone, the claim gone, the
paragraph shape) and `h154_decl115` (3 per home: lines 4-6), 27 in all, and
each has a fixture control run in a subshell (its `FAIL` titles are the
control's actual value). One assertion is added for AC-7's adopted reading:
the three blocks on an adopted tree execute 7 assertions and fail none.

*`rules-trim.test.sh`, HARNESS-153's own assertions.*

| Assertion | After |
|---|---|
| "AC-5: the real registry's rule rows equal RULE_ROWS, row for row" | title unchanged; `RULE_ROWS` holds C-1's three rows |
| "AC-5 (C-4): the real registry is RULE_ROWS' rule rows and, besides them, exactly OTHER_ROWS (no changed or pointer row today): ..." | **title changes** (one pointer row today); value follows `OTHER_ROWS` |
| "AC-5 control: ..." (lines 1815-1819) | unchanged: its `rm_swap` literal ends at the `\|` before the homes |
| "AC-6: the count does not grow with the corpus: 0 over the 91-unit real tree, 0 over the three-unit fixture" `0 0` | **title and value change**: `4 0`, one `mkdir` and three `bash` for the three parts the real registry now names |
| "AC-7: on an adopted tree (no BOOTSTRAPPED, no HARNESS-145 story file) ..." (line 1909) | **title changes** with the constant: `HARNESS-154` |

`run-queue.test.sh`, `story.test.sh`, `mutate.test.sh`, `lib.test.sh` and
`reporting.test.sh` pin text that stays, by section or block and not by
line number (checked: the only absolute line numbers over `CLAUDE.md` are
`selftest-needed.test.sh:1104`). They are not written.
`selftest-needed.test.sh` also carries lists read off the real suites
(`H131_NS_CM`, line 1729, and the expectations at 1744-1790): a suite that
starts naming an agent file, `procedure.md` or the skill can change what
`selftest-needed.sh --suites` prints for that path. RED runs those blocks
and corrects any list that moves, saying which.

**C-5. The consumer column (AC-2), settled: read out.** `RULE_ROWS` at
`fdaa67b` (`rules-trim.test.sh` lines 910-937) with the home column cut:
28 lines, `<rule id> | <consumers>`, a new constant `RULE_CONSUMERS`. The
three that matter here:

```
cm.two-stories | on-event:second-worktree
cm.run.suites | orchestrator:GATES, role:test-developer, role:lead-po
cm.run.fast | role:test-developer, role:feature-developer, orchestrator:RED, orchestrator:GREEN
```

This is HARNESS-153's Contract C-3 as amended by its return R-2 (its line
253), which is what the registry and `RULE_ROWS` hold. The first plan's
"byte for byte HARNESS-153 C-3's" meant the table before R-2. The equality
passes on arrival; AC-2's control earns it.

**C-6. Sizes (settled: read out).** Bytes with CRs removed.

| What | Baseline at `fdaa67b` | Ceiling |
|---|---|---|
| `CLAUDE.md` | 14,085 | 11,300 (PO-3); 10,993 expected: 14,085 - 3,059 - 415 - 399 + 781 |
| `.claude/agents/test-developer.md` | 12,871 | 14,071 (expected +814) |
| `.claude/agents/feature-developer.md` | 11,040 | 12,240 (expected +399) |
| `.claude/agents/lead-po.md` | 18,334 | 19,534 (expected +415, PO-2) |
| `.claude/agents/lead-designer.md` | 2,675 | 3,875 |
| `.claude/agents/mutation-tester.md` | 2,741 | 3,941 |
| procedure part `head` | 2,301 | 3,801 |
| `PLANNED` | 8,649 | 10,149 |
| `RED` | 2,032 | 3,532 (expected +399) |
| `GREEN` | 7,297 | 8,797 (expected +399) |
| `GATES` | 12,860 | 14,360 (expected +415) |
| `REVIEW` | 3,102 | 4,602 |
| `returns` | 3,291 | 4,791 |
| `rules` | 4,819 | 6,319 |
| `finish` | 339 | 1,839 |

A part's size is the byte count of `bash <scratch>/scripts/procedure.sh
RULESMAP-1 --parts <part>` in the stub root HARNESS-153 C-5 describes, so
it counts the stub's id wherever the part holds `$1`. `CLAUDE.md`'s
assertion goes through `left_pin`; the other fourteen are plain. The bound
is a ceiling on the file, not a target: a rule is never moved to meet it,
and never reclassified to meet it. A later story that adds to one of these
files past its ceiling raises the constant and says why.

**C-7. `LEFT_SINCE_CLAUDE_MD` (AC-7).** `.claude/tests/_lib.sh` line 643,
`"HARNESS-145"` becomes `"HARNESS-154"`: this story changes the text the
`CLAUDE.md` pins expect, which is the case lines 636-637 of that file name.
`left_reading` (654), `left_pin` (669) and `left_drop` (683) do not change.

**C-8. Callers of what changes.** No function signature changes. Values
and behaviour that do, with every reader at `fdaa67b`; RED's handoff states
that each list was checked against the tree with `grep -n`:

- `LEFT_SINCE_CLAUDE_MD`: `attest.test.sh` 1766, 2343; `lib.test.sh`
  1261-1262 (asserts only the shape `HARNESS-<n>`); `mutate.test.sh` 958;
  `reporting.test.sh` 421, 450; `rules-trim.test.sh` 1896, 1903, 1906,
  1909, 1910; `run-queue.test.sh` 1987, 2499; `selftest-needed.test.sh`
  892, 1067, 1481; `story.test.sh` 499, 524. All pass it to `left_reading`
  unread; only `rules-trim.test.sh` 1909 prints it in a title.
- `RULE_ROWS`, `OTHER_ROWS`: `rules-trim.test.sh` 1619, 1623, 1803-1818.
- `green_close_problems`: `attest.test.sh` 1625, 1767, 1775, 2343.
- `cm096`, `cm115`: `selftest-needed.test.sh` 1112, 1487, 1497, 1498.

**C-9. Oracle partition.** Every criterion is **mechanical**: each expected
value is a literal of this section or a message of `rules_map_problems`
(`<rule>: <consumer> is not given <homes>`, line 1431; `<rule>: no line in
the always-loaded text points at <path>`, line 1449), compared as a whole
line. C-1's rows, C-2's text, C-5's list and C-6's numbers are **settled**:
read them out, do not re-derive them.

## Deferred verifications

Two entries. `rules.md`, "Mutation work per story" asks for one "defect
put back" for the central claim and one probe against a real line for each
rule over the tree the story adds or changes. DV-1 is the first, and the
probe for the registry. The new scan (AC-4) owes a probe too, and RED makes
it, because the real tree is already the offending case: RED corrects the
referrers in the suites and leaves `scripts/plan.sh` line 741 to GREEN, so
in RED the real-tree assertion **must** be red with exactly one line,
`scripts/plan.sh: points at text CLAUDE.md no longer holds`. RED pastes
that failure in the handoff; any other line in it is a referrer this
section missed, and RED adds it to C-3. DV-2 is a comparison, not a
mutation.

**DV-1. A moved rule taken away from one consumer, on the real tree.**
With `cm.run.fast`'s paragraph deleted from the real
`.claude/agents/feature-developer.md`, the two assertions that see
`rules_map_problems`' whole verdict over the real tree (`adopted` and
`template`, `rules-trim.test.sh` lines 1894-1898 today) **must** fail, each
showing `cm.run.fast: role:feature-developer is not given
.claude/agents/test-developer.md, .claude/agents/feature-developer.md,
procedure:RED, procedure:GREEN`. RED cannot run this: in RED the paragraph
is not in that file. It is the defect this story could introduce, put back.
**Owner: GATES.**

`` bash scripts/mutate.sh .claude/agents/feature-developer.md '/^`--fast` exists because RED otherwise only ever runs the test command, while$/,/^recorded: it is not a full run\.$/d' -- bash scripts/selftest.sh rules-trim ``

**Expected: exactly 3 assertions red** in `rules-trim`, and `rules-trim:
183 passed, 3 failed` (floor 186). AC-6's ceilings stay green (the file
shrinks) and no other suite is run. Paste the failing assertions and
`mutate.sh`'s restore line here.

*Restated by RED, 2026-12-10: 2 became 3.* A third assertion sees the
whole verdict over a copy of the real tree: AC-5's control in `h154_cm`
("AC-5 control: a copy of the tree with the trigger line deleted from
CLAUDE.md gives exactly the pointer line") copies the real
`feature-developer.md`, so with the paragraph gone the copy prints the
`cm.run.fast` line after the pointer line. AC-1's control does not go red:
it deletes the same paragraph from its own copy, which is already gone,
and expects exactly that line. The three red titles are "AC-2, AC-3, AC-4,
AC-7: rules_map_problems over the real tree, read as adopted ...", the same
"... read as the template ...", and that AC-5 control. Measured by RED on a
scratch copy of this tree with GREEN's moves made by hand (C-1, C-2) and
the paragraph then deleted from that copy's `feature-developer.md` with the
same `sed` range: `rules-trim: 183 passed, 3 failed`, those three titles,
each showing the `cm.run.fast` line. It is a claim about the shipped tree
until GATES runs it.

**DV-1 result (GATES, 2026-12-11, orchestrator, on commit 48e5cfc):** caught, as predicted. `rules-trim: 183 passed, 3 failed`, exactly the three titles restated above, each showing the `cm.run.fast` line; the file restored and verified; `bash scripts/mutate.sh --check` clean afterwards.

    === mutate: .claude/agents/feature-developer.md (6 line(s) changed by /^`--fast` exists because RED otherwise only ever runs the test command, while$/,/^recorded: it is not a full run\.$/d) ===
      93 - `--fast` exists because RED otherwise only ever runs the test command, while
      94 - the gates judge those tests with a slower one — the same suite under coverage
      95 - instrumentation. GREEN closes with the full run, which GATES does not repeat
      96 - while its record is fresh. A gate is in `--fast` unless
      97 - a `slow` line in `project.conf` says otherwise, and a `--fast` run is never
      98 - recorded: it is not a full run.
    
        FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing
             expected: 
             actual:   cm.run.fast: role:feature-developer is not given .claude/agents/test-developer.md, .claude/agents/feature-developer.md, procedure:RED, procedure:GREEN
        FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing
             expected: 
             actual:   cm.run.fast: role:feature-developer is not given .claude/agents/test-developer.md, .claude/agents/feature-developer.md, procedure:RED, procedure:GREEN
    
      HARNESS-154 AC-5, AC-6, AC-4 over the real CLAUDE.md, and AC-7: one assertion each on every reading
        FAIL AC-5 control: a copy of the tree with the trigger line deleted from CLAUDE.md gives exactly the pointer line
             expected: cm.two-stories: no line in the always-loaded text points at .claude/skills/parallel-stories/SKILL.md
             actual:   cm.two-stories: no line in the always-loaded text points at .claude/skills/parallel-stories/SKILL.md
             cm.run.fast: role:feature-developer is not given .claude/agents/test-developer.md, .claude/agents/feature-developer.md, procedure:RED, procedure:GREEN
    
    rules-trim: 183 passed, 3 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_agents_feature-developer.md.20261211T033348Z.1744.bak) ===

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh selftest-needed attest rules-trim` on
`fdaa67b` and on the story's tree, and compare the assertion titles. Every
baseline title **must** appear after, passing, either unchanged, or with
`CLAUDE.md` replaced by a home's name, or as one of the titles C-4 marks as
changing or retired. Any other difference fails. RED cannot run the "after"
half. **Owner: GATES.** Paste the two counts per suite and the list of
titles that changed. Baseline floors: `rules-trim` 114, `selftest-needed`
1553, `attest` 260. RED's floors, and the titles RED changed or retired,
are in `## Test plan`.

**DV-2 result (GATES, 2026-12-11, orchestrator):** holds. `VERBOSE=1 bash scripts/selftest.sh selftest-needed attest rules-trim` on `fdaa67b` (a detached worktree) and on commit 48e5cfc, both exit 0, no FAIL in either; titles compared as sorted `ok` lines with `comm -23`.

    before (fdaa67b): attest 260/0, rules-trim 114/0, selftest-needed 1553/0 - 1927 titles
    after  (48e5cfc): attest 263/0, rules-trim 186/0, selftest-needed 1577/0 - 2026 titles
    baseline titles absent after: 29; titles new after: 127

The 29, each accounted for:

- `CLAUDE.md's declaration line 1..6 appears exactly once`, `... old declaration line 3 ... is gone`, `no line of CLAUDE.md still claims ...` (8): now one per home, `CLAUDE.md` replaced by `.claude/harness/procedure.md`, `.claude/agents/test-developer.md`, `.claude/agents/lead-po.md`, all passing.
- `the declaration is its own paragraph directly before the one beginning gates.sh ...`: changed per C-4 / PO-4 to `<home>: the declaration is its own paragraph, its six lines together ...`, three homes, passing.
- `the declaration sits in ## Running things`: retired per C-4 / PO-4 (Test plan line 75).
- `CLAUDE.md lines 160-162 ...`: now `CLAUDE.md lines 116-118 ...` (C-4), plain and `[consumer-fixture]`/`[adopted-fixture]`.
- The 12 `[consumer-fixture] CLAUDE.md ...` stand-down titles: these never judged (left_pin on a bootstrapped tree); after the move the CLAUDE.md pins they shadowed are gone, and the remaining stand-down is cm115's single "moved, not copied" left_pin (C-4 amendment, triple `4 2 1`).
- `AC-5 (C-4): ... (no changed or pointer row today) ...`: now `(one pointer row today)` (C-4, Test plan line 24).
- `AC-6: the count does not grow ... 0 over the 91-unit real tree ...`: now `4 over ...` (C-4, Test plan line 26).
- `AC-7: on an adopted tree (no BOOTSTRAPPED, no HARNESS-145 story file) ...`: now `HARNESS-154` (AC-7, `LEFT_SINCE_CLAUDE_MD`).
- `AC-8: CLAUDE.md's --fast paragraph alone`: now three, one per home of the `--fast` paragraph (C-4 amendment, attest).
- Two `CLAUDE_PROJECT_DIR=...` titles: identical but for a `mktemp` path (`/tmp/tmp.aWHSPAS24Y` vs `/tmp/tmp.PQHolGjKT7`), not a change.

No baseline title is gone without one of these reasons. Floors did not go down (Test plan).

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

Planned by `bash scripts/plan.sh write HARNESS-154` from `.claude/harness/models.conf`.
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
- PLANNED re-check (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. Dispatched by the orchestrator to re-plan against HARNESS-153 as merged (`fdaa67b`); no override was stated in its brief.
- RED (2026-12-10/11): `test-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`), as the dispatch itself reports; no override in its brief.
- GREEN (2026-12-11): `feature-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`), as the dispatch itself reports; no override in its brief. Orchestrator check: `attest.sh check` `fresh` with exit 0 for `gates.sh` (log line 17, All required gates passed, 7 unconfigured) and for the five story suites on tree 32fe03b1, so neither was re-run; `git diff 384ae5a -- .claude/tests ':!.claude/tests/rules-map.conf'` empty; CLAUDE.md 10,993 bytes; the skill holds old CLAUDE.md lines 83-139 verbatim.

## Out of scope

- **`rules.md`** (HARNESS-155) and **the orchestrating rules in `lead-po.md`**
  (HARNESS-156). This story adds one paragraph to that file and takes
  nothing out of it (PO-2).
- **Reclassifying an `unclear` rule.** `rules-map.conf`'s consumer column
  is not edited here (AC-2).
- **The four `unclear` paragraphs (`mutate.sh`, code against commit,
  `ci-local.sh`, the queue), the command block, the law.**
  They stay.
- **Rewording a moved rule.** Moved whole, word for word (C-1).
- **Consumer projects' `CLAUDE.md`.** A refresh leaves that file; the
  saving reaches a consumer when its copy is merged by hand.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Level: the harness self-test suites (bash), which is where every assertion
over these files already lives. No gate in `project.conf` reads them (Context,
"The gate that fails if this story breaks"). Everything is over prose, so the
instrument is "grep for the shape" (`tdd-cycle`): exact lines, normalised
text, byte counts, and `rules_map_problems`' whole-line messages.

**Floors** (executed counts on this tree before GREEN, Windows host, local;
raised in `floors.conf` and `floors.test.sh`, none lowered):

| Suite | Before (fdaa67b) | After (RED) | In RED |
|---|---|---|---|
| `rules-trim` | 114 | 186 | 174 passed, 12 failed |
| `attest` | 260 | 263 | 263 passed, 0 failed |
| `selftest-needed` | 1553 | 1577 | 1554 passed, 23 failed |
| `plan` | 318 | 318 | comment only |
| `floors` | 9 | 9 | 9 passed |

### `rules-trim.test.sh` (all new code is in the `HARNESS-154` block at the end, plus four constant edits above it)

| Assertion (title) | AC | In RED |
|---|---|---|
| "AC-5: the real registry's rule rows equal RULE_ROWS, row for row" (RULE_ROWS now holds C-1's three rows) | AC-1, C-1 | red |
| "AC-5 (C-4): the real registry is RULE_ROWS' rule rows and, besides them, exactly OTHER_ROWS (one pointer row today): ..." (title changed; OTHER_ROWS = C-1's pointer row) | AC-1, AC-5 | red |
| "AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row" (unchanged; follows RULE_ROWS) | AC-2 | red |
| "AC-6: the count does not grow with the corpus: 4 over the 91-unit real tree (one mkdir, three bash for its three procedure parts), 0 over the three-unit fixture" (`0 0` -> `4 0`) | C-4 | red |
| "AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted ..." and "... read as the template ..." (unchanged) | AC-1 | pass (old registry, old tree); DV-1 earns them |
| "AC-7: on an adopted tree (no BOOTSTRAPPED, no HARNESS-154 story file) ..." (title follows the constant) | AC-7 | pass |
| "C-5: RULE_CONSUMERS is 28 rows and is RULE_ROWS with its home column cut, row for row" | AC-2 | pass |
| "C-2: H154_C2 and its trailing blank line are 16 lines and 781 bytes" | AC-5, C-2 | pass |
| "C-6: every agent ceiling is its baseline + 1200 and every part ceiling its baseline + 1500" | AC-6 | pass |
| "C-1: OTHER_ROWS' trigger line is H154_TRIGGER, and names the skill" | AC-5 | pass |
| "AC-1 control: the real tree with cm.run.fast's paragraph removed from .claude/agents/feature-developer.md alone gives exactly one line, ..." | AC-1 | red |
| "AC-2: the real registry's consumer column is RULE_CONSUMERS (HARNESS-153's as merged), all 28 rows" | AC-2 | pass on arrival |
| "AC-2: the four unclear rules of CLAUDE.md still have CLAUDE.md as their only home" | AC-2 | pass on arrival |
| "AC-2 control: the expectation differs from RULE_CONSUMERS in exactly one row" | AC-2 | pass |
| "AC-2 control: a copy of the registry with role:test-developer removed from cm.run.suites no longer equals RULE_CONSUMERS: it differs in exactly that row" | AC-2 | pass |
| "AC-2 control: a copy of the registry giving cm.run.queue a second home is no longer the four rows" | AC-2 | pass |
| "AC-4 control: a fixture file holding the line see `CLAUDE.md`, "Two stories at once" gives exactly one line" | AC-4 | pass |
| "AC-4: each of C-3's five needles, on a line with CLAUDE.md, is one line per file, in LC_ALL=C path order (.claude before scripts)" | AC-4 | pass |
| "AC-4: two old addresses in one file are one line" | AC-4 | pass |
| "AC-4: a CRLF file is scanned the same" | AC-4 | pass |
| "AC-4: a needle on a line without CLAUDE.md is not an old address" | AC-4 | pass |
| "AC-4, C-3 known limit: CLAUDE.md and the needle on different lines are not seen" | AC-4 | pass |
| "AC-4: the needles are case-sensitive" | AC-4 | pass |
| "AC-4: CLAUDE.md with a rule that stays (.claude/hooks/lib.sh's shape) is not an old address" | AC-4 | pass |
| "AC-4: state, worktrees, the three data files and anything outside .claude and scripts are not scanned" | AC-4 | pass |
| "AC-4 control: the same tree plus a file beside an excluded one, under another name, is one line" | AC-4 | pass |
| "AC-4: a tree with neither .claude nor scripts is silent" | AC-4 | pass |
| "AC-5 (C-2): .claude/skills/parallel-stories/SKILL.md's frontmatter names it parallel-stories" | AC-5 | red |
| "AC-5 (C-2): ...SKILL.md's description says when to read it, in the trigger line's words" | AC-5 | red |
| "AC-5: C-2's text holds each of the three kept rules exactly once" | AC-5 | pass |
| "AC-5: C-2's text holds the trigger line exactly once, normalised as the registry's pointer row is" | AC-5 | pass |
| "C-2: the section reader gives C-2's text back from a file holding it" | C-2 | pass |
| "C-2 control: the same file with one more line in the section does not" | C-2 | pass |
| "AC-5 control: a rule doubled is counted twice" | AC-5 | pass |
| "AC-6 control: a file of 11301 bytes is over 11300, one of 11300 is within" | AC-6 | pass |
| "AC-6, C-6: bytes are counted with CRs removed: 113 CRLF lines of 100 bytes are 11300" | AC-6 | pass |
| "AC-6: <agent file> grew by at most 1200 bytes over its <baseline> at fdaa67b (ceiling <c>)" x5 | AC-6 | pass on arrival |
| "AC-6: procedure part <p> grew by at most 1500 bytes over its <baseline> at fdaa67b (ceiling <c>)" x9 | AC-6 | pass on arrival |
| "AC-6 control: the RED part (the RED → GREEN block) with 1,600 bytes added is over its ceiling" | AC-6 | pass |
| `h154_cm` over the real tree, each a `left_pin` (8): "AC-5: CLAUDE.md holds C-2's trigger line, naming ..., exactly once"; "AC-5: CLAUDE.md still holds "<rule>" word for word, exactly once" x3; "C-2: CLAUDE.md's ## Two stories at once is C-2's 16 lines, byte for byte, the last blank"; "AC-6: CLAUDE.md is at most 11300 bytes (PO-3; C-2 gives 10993)"; "AC-4: no file under .claude or scripts points at text CLAUDE.md no longer holds"; "AC-5 control: a copy of the tree with the trigger line deleted from CLAUDE.md gives exactly the pointer line" | AC-4, AC-5, AC-6, AC-7 | 5 red, 3 pass on arrival (the three kept rules) |
| "AC-7: h154_cm executes 8 assertions on the real tree, on a bootstrapped tree and on an adopted one (CLAUDE.md absent), failing none on the last two ..." `8 \| 8 0 \| 8 0` | AC-7 | pass |
| "AC-7, C-7: LEFT_SINCE_CLAUDE_MD is HARNESS-154, and this tree reads template by it" | AC-7 | pass |
| "AC-7 control: on a bootstrapped tree an agent file over its ceiling is still judged ..." | AC-7 | pass |

### `selftest-needed.test.sh` (`cm.run.suites`, AC-3; C-4 as amended)

| Before (title) | After |
|---|---|
| "CLAUDE.md's declaration line 1..3 appears exactly once" (cm096, left_pin) | "<home>'s declaration line N appears exactly once", plain, x3 homes (`h154_decl096`) |
| "CLAUDE.md's old declaration line 3 (ending `does not reach `all`.`) is gone" | "<home>'s old declaration line 3 ... is gone", x3 |
| "no line of CLAUDE.md still claims a test-data mention does not reach `all`" | "no line of <home> still claims ...", x3 |
| "the declaration is its own paragraph directly before the one beginning `gates.sh` judges the **code**" | "<home>: the declaration is its own paragraph, its six lines together with a blank line before and after", x3 (PO-4) |
| "the declaration sits in ## Running things" | **retired** (PO-4) |
| "the code block holding --suites still closes directly into the `mutate.sh` exists paragraph" | unchanged (left_pin) |
| "CLAUDE.md lines 160-162 are still the selftest-needed.sh, --suites and --changed lines, byte for byte" | "CLAUDE.md lines 116-118 are still ..." (left_pin) |
| "CLAUDE.md's declaration line 4 (the fixture-only rule) / 5 / 6 appears exactly once" (cm115, left_pin) | "<home>'s declaration line 4 (the fixture-only rule) / 5 / 6 appears exactly once", plain, x3 homes (`h154_decl115`) |
| (new, cm115's one left_pin) | "CLAUDE.md holds none of the six lines of the --suites paragraph: it moved to its homes and was not copied" |
| "HARNESS-145 AC-5: the three CLAUDE.md blocks execute as many assertions ... (real \| consumer \| failed)" `4 9 3 \| 4 9 3 \| 0` | same title, `4 2 1 \| 4 2 1 \| 0` |
| (new) | "HARNESS-154 AC-3: a home holding the paragraph as C-1 pastes it fails none of h154_decl096's six assertions" |
| (new) | "HARNESS-154 AC-3 control: line 2 reworded at one home fails that home's line-2 pin and its paragraph pin, and nothing else" |
| (new) | "HARNESS-154 AC-3 control: the old line 3 added at one home fails that home's two is-gone pins, and nothing else" |
| (new) | "HARNESS-154 AC-3: the fixture home fails none of h154_decl115's three assertions" |
| (new) | "HARNESS-154 AC-3 control: line 5 reworded at one home fails that home's line-5 pin, and nothing else" |
| (new) | "HARNESS-154 control: a CLAUDE.md that still holds one line of the paragraph, read as the template, fails cm115's one pin" |
| (new) | "HARNESS-154: the same CLAUDE.md without that line, read as the template, fails nothing" |
| (new) | "HARNESS-154 AC-7: on an adopted tree the three CLAUDE.md blocks execute 7 assertions, one per pin, and fail none (assertions \| failed)" |

The `H131` lists (C-4's last paragraph) did not move: the suite ran with no
failure outside the 23 below, so no list was corrected.

### `attest.test.sh` (`cm.run.fast`, AC-3; C-4 as amended)

| Before (title) | After |
|---|---|
| "AC-8: CLAUDE.md's --fast paragraph alone" | "AC-8: .claude/agents/feature-developer.md's --fast paragraph alone", "AC-8: .claude/agents/test-developer.md's --fast paragraph alone", "AC-8: .claude/harness/procedure.md's --fast paragraph alone" |
| (new) | "HARNESS-154: a tree without procedure.md is not reported for it (procedure_view reads it only when present)" |
| "green_close_problems over REPO_ROOT prints nothing", "a compliant tree: silent (near-misses included)", every other title | unchanged |

`green_close_problems` now reads `test-developer.md` and
`feature-developer.md` whole, and `procedure.md` whole when present.

### `plan.test.sh`, `_lib.sh`

`plan.test.sh` line 2419: a comment, the worktree recipe named at the skill
(C-3). `_lib.sh`: `LEFT_SINCE_CLAUDE_MD="HARNESS-154"` (C-7).

## Handoff: RED -> GREEN

Written by the RED `test-developer` dispatch, 2026-12-10. Declared model
`opus`; this dispatch runs as Claude Opus 5.5 (`claude-opus-5-5`), with no
override stated in its brief. Nothing committed; phase left at RED.

### The command

    bash scripts/attest.sh -- bash scripts/selftest.sh rules-trim selftest-needed attest plan floors

Then `bash scripts/attest.sh -- bash scripts/gates.sh` to close GREEN.
Before the PR, `bash scripts/selftest-needed.sh --suites`: the moves touch
`procedure.md`, three agent files and a new skill, which suites outside
these five read (`procedure`, `shipped-docs`, `dispatch` at least); run
what it names.

### RED's runs

Both through `attest.sh`, on tree `f30525361581c72aa90938b973838dfe5700c7c4`,
local, Windows host (another session's runs were on it):

```
$ bash scripts/attest.sh -- bash scripts/selftest.sh rules-trim selftest-needed attest plan floors
exit:     1
duration: 831s
last:     2 of 5 harness suite(s) FAILED.
log:      .claude/state/attest-logs/20261211T023629Z.1760.log

attest: 263 passed, 0 failed
floors: 9 passed, 0 failed
plan: 318 passed, 0 failed
rules-trim: 174 passed, 12 failed
FAIL rules-trim  did 174 units of work, below the floor of 186 in .claude/tests/floors.conf
selftest-needed: 1554 passed, 23 failed
FAIL selftest-needed  did 1554 units of work, below the floor of 1577 in .claude/tests/floors.conf
assertion floors: 3 of 5 suite(s) met their declared floor.

$ bash scripts/attest.sh -- bash scripts/gates.sh --fast
exit:     0
last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
log:      .claude/state/attest-logs/20261211T025035Z.1534.log
```

The shape is the expected one. The two floor lines are what RED always
looks like here: `selftest.sh` compares a floor with the **passed** count,
and the floors are the counts GREEN will reach (186 and 1577). `--fast` is
silent because every gate in `project.conf` is unconfigured (Context, "The
gate that fails if this story breaks"), so the suites are the judge.

### The failing output (verbatim, from the log above)

Every `FAIL` of that log, in order, the number before each title being its
line in the log; an expected or actual value longer than three lines is cut
at `[...]` (the whole is in the log):

```
125:     FAIL AC-5: the real registry's rule rows equal RULE_ROWS, row for row
         expected: cm.intro | all | CLAUDE.md
         cm.loop | all | CLAUDE.md
         cm.law | all | CLAUDE.md
         [...]
182:     FAIL AC-5 (C-4): the real registry is RULE_ROWS' rule rows and, besides them, exactly OTHER_ROWS (one pointer row today): a changed row is an edit in two files
         expected: 28 rule rows; other rows: [pointer | cm.two-stories | .claude/skills/parallel-stories/SKILL.md | Before starting a second story in a second worktree, read `.claude/skills/parallel-stories/SKILL.md`.]
         actual:   28 rule rows; other rows: []
185:     FAIL AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row
         expected: cm.intro | all | CLAUDE.md
         cm.loop | all | CLAUDE.md
         cm.law | all | CLAUDE.md
         [...]
244:     FAIL AC-6: the count does not grow with the corpus: 4 over the 91-unit real tree (one mkdir, three bash for its three procedure parts), 0 over the three-unit fixture
         expected: 4 0
         actual:   0 0
253:     FAIL AC-1 control: the real tree with cm.run.fast's paragraph removed from .claude/agents/feature-developer.md alone gives exactly one line, its consumer not given the rule's homes
         expected: cm.run.fast: role:feature-developer is not given .claude/agents/test-developer.md, .claude/agents/feature-developer.md, procedure:RED, procedure:GREEN
         actual:   
262:     FAIL AC-5 (C-2): .claude/skills/parallel-stories/SKILL.md's frontmatter names it parallel-stories
         expected: 1
         actual:   file is missing
265:     FAIL AC-5 (C-2): .claude/skills/parallel-stories/SKILL.md's description says when to read it, in the trigger line's words
         expected: yes
         actual:   file is missing
272:     FAIL AC-5: CLAUDE.md holds C-2's trigger line, naming .claude/skills/parallel-stories/SKILL.md, exactly once
         expected: 1
         actual:   0
275:     FAIL C-2: CLAUDE.md's ## Two stories at once is C-2's 16 lines, byte for byte, the last blank
         expected: [## Two stories at once]
         []
         [**One worktree, one story, one lock.** The lock is already per-worktree:]
         [...]
352:     FAIL AC-6: CLAUDE.md is at most 11300 bytes (PO-3; C-2 gives 10993)
         expected: within
         actual:   14085 bytes, over 11300
355:     FAIL AC-4: no file under .claude or scripts points at text CLAUDE.md no longer holds
         expected: 
         actual:   scripts/plan.sh: points at text CLAUDE.md no longer holds
358:     FAIL AC-5 control: a copy of the tree with the trigger line deleted from CLAUDE.md gives exactly the pointer line
         expected: cm.two-stories: no line in the always-loaded text points at .claude/skills/parallel-stories/SKILL.md
         actual:   
423:     FAIL CLAUDE.md lines 116-118 are still the selftest-needed.sh, --suites and --changed lines, byte for byte
         expected: bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
         bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         [...]
430:     FAIL .claude/harness/procedure.md's declaration line 1 appears exactly once
         expected: 1
         actual:   0
433:     FAIL .claude/harness/procedure.md's declaration line 2 appears exactly once
         expected: 1
         actual:   0
436:     FAIL .claude/harness/procedure.md's declaration line 3 appears exactly once
         expected: 1
         actual:   0
439:     FAIL .claude/harness/procedure.md: the declaration is its own paragraph, its six lines together with a blank line before and after
         expected: []
         [`--suites` maps a changed path to every suite whose source names it, ending]
         [where the path ends, comments and test data included. A path a suite names]
         [...]
449:     FAIL .claude/agents/test-developer.md's declaration line 1 appears exactly once
         expected: 1
         actual:   0
452:     FAIL .claude/agents/test-developer.md's declaration line 2 appears exactly once
         expected: 1
         actual:   0
455:     FAIL .claude/agents/test-developer.md's declaration line 3 appears exactly once
         expected: 1
         actual:   0
458:     FAIL .claude/agents/test-developer.md: the declaration is its own paragraph, its six lines together with a blank line before and after
         expected: []
         [`--suites` maps a changed path to every suite whose source names it, ending]
         [where the path ends, comments and test data included. A path a suite names]
         [...]
468:     FAIL .claude/agents/lead-po.md's declaration line 1 appears exactly once
         expected: 1
         actual:   0
471:     FAIL .claude/agents/lead-po.md's declaration line 2 appears exactly once
         expected: 1
         actual:   0
474:     FAIL .claude/agents/lead-po.md's declaration line 3 appears exactly once
         expected: 1
         actual:   0
477:     FAIL .claude/agents/lead-po.md: the declaration is its own paragraph, its six lines together with a blank line before and after
         expected: []
         [`--suites` maps a changed path to every suite whose source names it, ending]
         [where the path ends, comments and test data included. A path a suite names]
         [...]
505:     FAIL CLAUDE.md holds none of the six lines of the --suites paragraph: it moved to its homes and was not copied
         expected: 0
         actual:   6
508:     FAIL .claude/harness/procedure.md's declaration line 4 (the fixture-only rule) appears exactly once
         expected: 1
         actual:   0
511:     FAIL .claude/harness/procedure.md's declaration line 5 appears exactly once
         expected: 1
         actual:   0
514:     FAIL .claude/harness/procedure.md's declaration line 6 appears exactly once
         expected: 1
         actual:   0
517:     FAIL .claude/agents/test-developer.md's declaration line 4 (the fixture-only rule) appears exactly once
         expected: 1
         actual:   0
520:     FAIL .claude/agents/test-developer.md's declaration line 5 appears exactly once
         expected: 1
         actual:   0
523:     FAIL .claude/agents/test-developer.md's declaration line 6 appears exactly once
         expected: 1
         actual:   0
526:     FAIL .claude/agents/lead-po.md's declaration line 4 (the fixture-only rule) appears exactly once
         expected: 1
         actual:   0
529:     FAIL .claude/agents/lead-po.md's declaration line 5 appears exactly once
         expected: 1
         actual:   0
532:     FAIL .claude/agents/lead-po.md's declaration line 6 appears exactly once
         expected: 1
         actual:   0
```

Every red line is an assertion over the real tree reading text GREEN has
not moved yet: the registry still homes the three rules in `CLAUDE.md`, the
skill does not exist, the homes do not hold the paragraphs, `CLAUDE.md` is
14,085 bytes and `scripts/plan.sh:741` still names "the worktree recipe in
CLAUDE.md". None is a load error: every suite ran to its summary line.

### The AC-4 real-tree probe (Deferred verifications, preamble)

After RED corrected the suite referrers (`attest.test.sh` 1358, 1530, 1849;
`plan.test.sh` 2419; `selftest-needed.test.sh` 1068-1071, 1482-1484), the
real-tree assertion is red with exactly one line:

    FAIL AC-4: no file under .claude or scripts points at text CLAUDE.md no longer holds
         expected: 
         actual:   scripts/plan.sh: points at text CLAUDE.md no longer holds

No other line: C-3 missed no referrer. GREEN's edit of `scripts/plan.sh`
line 741 (name the skill, drop "CLAUDE.md" or the phrase from that line)
clears it.

### What GREEN must write, exactly

The suites pin these by exact line or exact normalised text. Proven: RED
made these moves by hand in a scratch copy of this tree and the three story
suites went green there (`rules-trim: 186 passed, 0 failed`,
`selftest-needed: 1576 passed, 0 failed` before the one control added
afterwards, `attest`: no failure but two `README:` rows about
`.claude/state/README.md`, which the scratch copy did not carry).

1. **`CLAUDE.md`**: lines 81-140 (`## Two stories at once` through the
   blank line before `## Where things live`) become C-2's 16 lines exactly
   (the story's C-2 block, de-indented; the last a blank line). Delete
   lines 194-200 (the `--suites` paragraph and its blank line) and 218-224
   (the `--fast` paragraph and its blank line). Result: **10,993 bytes**,
   and lines **116-118** are the `selftest-needed.sh`, `--suites` and
   `--changed` command lines (both measured in the scratch copy). The
   section reader takes `## Two stories at once` up to the next `## ` line,
   bracketed per line, and compares with C-2 whole.
2. **`.claude/skills/parallel-stories/SKILL.md`** (new): frontmatter
   opening `---` on line 1, a line exactly `name: parallel-stories`, a
   single-line `description:` that contains the lower-case fixed string
   `before starting a second story in a second worktree`, closing `---`;
   then lines 83-139 of today's `CLAUDE.md` word for word (all 12 units of
   `cm.two-stories`; `rules_map_problems` checks them, normalised).
3. **`.claude/agents/test-developer.md`**: both paragraphs, the `--suites`
   one (CLAUDE.md 194-199) and the `--fast` one (218-223), each pasted at
   column 0 with `CLAUDE.md`'s own line breaks and a blank line before and
   after. **`lead-po.md`**: the `--suites` paragraph. **`feature-developer.md`**:
   the `--fast` paragraph. The six `--suites` lines must each appear
   **exactly once** in each of its homes, consecutive, blank line before
   and after (`h154_decl096`, `h154_decl115`).
4. **`.claude/harness/procedure.md`**: which block is which part is
   `scripts/procedure.sh`'s MARKS, and it is offset by one from the
   heading's first word: **part `RED` is the block that opens
   `**RED → GREEN.**`**, part `GREEN` the one opening `**GREEN → GATES.**`,
   part `GATES` the one opening `**GATES → REVIEW.**`. So the `--fast`
   paragraph goes into the `**RED → GREEN.**` block and again into the
   `**GREEN → GATES.**` block; the `--suites` paragraph goes into the
   `**GATES → REVIEW.**` block, once only in the whole file (the
   per-line counts read `procedure.md` whole and expect 1). The scratch
   copy put each at the end of its block, before the next marker line, and
   `green_close_problems`' regions stayed silent there; the `--fast`
   paragraph holds none of `gates.sh --fast`, `feature-developer` or a
   `**X → Y.**` line, so anywhere inside the block is safe for that guard.
5. **`.claude/tests/rules-map.conf`**: the three `rule` rows' home columns
   per C-1 (in C-1's order: AC-1's control line prints it), the one
   `pointer` row exactly as C-1 writes it, and header lines 44-47
   rewritten. The suite's `RULE_ROWS`/`OTHER_ROWS` already hold the target.
6. **`scripts/plan.sh`** line 741: the comment names the skill, not
   CLAUDE.md (C-3).
7. **`.claude/harness/VERSION`**: 177.

Byte budget (C-6 ceilings, all within in the scratch copy):
`test-developer.md` 13,685 (ceiling 14,071), `feature-developer.md` 11,439
(12,240), `lead-po.md` 18,749 (19,534); parts RED, GREEN, GATES +399,
+399, +415 under +1,500.

### Export shape the tests pin

No module is imported: these are prose files. What the tests read, as fact:

- `rules_map_problems <root> [<reading>]`, `rules_map_rows`,
  `rules_map_other_rows` (unchanged, `rules-trim.test.sh`); new in the same
  suite: `old_address_problems <root>` (C-3), `h154_cm <label> <root>`
  (8 `left_pin`s), `h154_copy`, `h154_without`, `h154_section`,
  `h154_bytes`, `h154_within`, `h154_file_within`, `h154_parts_root`,
  `h154_part_within`, `h154_occ`, `h154_cut`. Constants: `RULE_ROWS`,
  `OTHER_ROWS`, `RULE_CONSUMERS`, `UNCLEAR_CM_ROWS`, `H154_C2`,
  `H154_TRIGGER`, `H154_KEPT`, `H154_FILE_CEILS`, `H154_PART_CEILS`,
  `H154_CM_CEIL=11300`.
- `selftest-needed.test.sh`: `cm096` and `cm115` keep their signatures
  (`<label> <root> <CLAUDE.md file>`); new `h154_decl096 <home> <file>`,
  `h154_decl115 <home> <file>`, `H154_SUITES_HOMES` (C-1's order).
- `attest.test.sh`: `green_close_problems <root>` keeps its signature and
  message; new constant `PROC_MD`.
- `_lib.sh`: `LEFT_SINCE_CLAUDE_MD="HARNESS-154"`.

Not constrained: where inside each agent file the paragraphs go; where
inside its procedure block each goes; the skill's heading and any text
after the 57 lines; the skill's description beyond the fixed string; the
wording of `plan.sh`'s comment and of the registry header.

### Passed on arrival, and what earns each

| Assertion | Earned by |
|---|---|
| "AC-2: the real registry's consumer column is RULE_CONSUMERS ..." | "AC-2 control: a copy of the registry with role:test-developer removed from cm.run.suites no longer equals RULE_CONSUMERS: it differs in exactly that row" (and the control that the expectation differs in one row) |
| "AC-2: the four unclear rules of CLAUDE.md still have CLAUDE.md as their only home" | "AC-2 control: a copy of the registry giving cm.run.queue a second home is no longer the four rows" |
| `h154_cm`'s three "CLAUDE.md still holds "<rule>" word for word, exactly once" | "AC-5 control: a rule doubled is counted twice"; "AC-5: C-2's text holds each of the three kept rules exactly once" (the same counter over C-2's text) |
| the 5 agent-file and 9 procedure-part ceilings | "AC-6 control: a file of 11301 bytes is over 11300, one of 11300 is within"; the CRLF control; "AC-6 control: the RED part ... with 1,600 bytes added is over its ceiling"; "AC-7 control: on a bootstrapped tree an agent file over its ceiling is still judged" |
| `h154_decl096`'s "is gone" and "still claims" pins, x3 homes | "HARNESS-154 AC-3 control: the old line 3 added at one home fails that home's two is-gone pins, and nothing else" |
| the two `rules_map_problems` real-tree assertions | DV-1 (GATES); measured by RED on the scratch copy: 3 red, see DV-1 |
| attest's three new `--paragraph alone` regressions | run against `green_close_problems` as it stood before this story (its loop over `CLAUDE.md` and the two skills only), in a scratch copy: all three red, `attest: 258 passed, 5 failed` (the other two the scratch copy's missing `README.md`): |
| all fixture assertions of the AC-4 scan | each is its own control pair: the one-line control against the silent cases (no `CLAUDE.md`, split lines, case, a staying rule, excluded paths), and "the same tree plus a file beside an excluded one ... is one line" against the exclusion case |

The old-guard run, pasted:

    FAIL AC-8: .claude/agents/feature-developer.md's --fast paragraph alone
         expected: .claude/agents/feature-developer.md: still says GREEN ends with --fast
         actual:   
    FAIL AC-8: .claude/agents/test-developer.md's --fast paragraph alone
         expected: .claude/agents/test-developer.md: still says GREEN ends with --fast
         actual:   
    FAIL AC-8: .claude/harness/procedure.md's --fast paragraph alone
         expected: .claude/harness/procedure.md: still says GREEN ends with --fast
         actual:   

### Negative controls: expected values

Measured by RED (bash on this host). The rules-trim, attest and
selftest-needed suites all load and run in RED, so unlike an import
failure these controls **did execute**; the ones over a copy of the real
tree (AC-1, AC-5) are red until GREEN and are claims until then.

| Control | Threshold / expectation | Measured in RED | After GREEN (scratch copy) |
|---|---|---|---|
| AC-1: real-tree copy, `--fast` paragraph removed from `feature-developer.md` | exactly the `cm.run.fast: role:feature-developer is not given ...` line | empty (old registry homes it in CLAUDE.md) | exactly that line |
| AC-2: registry copy without `role:test-developer` on `cm.run.suites` | RULE_CONSUMERS with exactly that row changed | as expected | as expected |
| AC-2: `cm.run.queue` given a second home | the four rows with that row changed | as expected | as expected |
| AC-3 (selftest-needed): line 2 reworded at a fixture home | exactly 2 FAIL titles (line 2, paragraph) | 2 | 2 |
| AC-3: old line 3 added at a fixture home | exactly 2 FAIL titles (is gone, still claims) | 2 | 2 |
| AC-3: line 5 reworded | exactly 1 FAIL title | 1 | 1 |
| cm115: template CLAUDE.md holding line 5 | exactly cm115's title | 1 title | 1 title |
| AC-3 (attest): `RED and GREEN` at FD / TD / procedure.md | one line naming that file | one line each | one line each |
| AC-4: the fixture line "see `CLAUDE.md`, \"Two stories at once\"" | exactly one line | one line | one line |
| AC-4: real tree | empty | `scripts/plan.sh: ...` only | empty |
| AC-5: real-tree copy with the trigger deleted | exactly the `cm.two-stories: no line ...` line | empty (no pointer row yet) | exactly that line |
| AC-6: 11,301 / 11,300 bytes | over / within at 11,300 | `11301 bytes, over 11300 \| within` | same |
| AC-6: 113 CRLF lines of 100 bytes | 11,300 counted, within | `within 11300` | same |
| AC-6: RED part + 1,600 bytes | over 3,532 (2,032 + 1,600 = 3,632) | over | over (2,431 + 1,600) |
| AC-7: `h154_cm` counts | `8 \| 8 0 \| 8 0` | `8 \| 8 0 \| 8 0` | same |
| AC-7: bootstrapped tree, FD of 12,241 bytes | `bootstrapped \| 12241 bytes, over 12240` | as expected | same |
| DV-1 (GATES) | 3 red, `rules-trim: 183 passed, 3 failed` | not runnable in RED | 3 red, 183/3, in the scratch copy |

### C-8, the callers, checked against the tree with `grep -n`

- `LEFT_SINCE_CLAUDE_MD`: exactly C-8's list (attest 1766, 2343; lib.test
  1261-1262; mutate 958; reporting 421, 450; rules-trim 1896, 1903, 1906,
  1909, 1910; run-queue 1987, 2499; selftest-needed 892, 1067, 1481; story
  499, 524), before RED's edits. RED adds readers in `rules-trim`
  (`h154_cm`, the AC-7 assertion) and `selftest-needed` (the adopted-tree
  count, the cm115 control root); all pass it to `left_reading` except the
  AC-7 assertion, which prints it.
- `RULE_ROWS`, `OTHER_ROWS`: exactly 1619, 1623, 1803-1818; RED adds the
  `RULE_CONSUMERS` cut check and the `OTHER_ROWS` trigger check.
- `green_close_problems`: 1625, 1767, 1775, 2343 as listed, and also
  through `expect_gc` at 2314 and 2319 (HARNESS-147's two cases), which
  C-8 did not list; both build on `gc_tree`, which now also writes the two
  agent files and `procedure.md`, and both stay silent.
- `cm096`, `cm115`: exactly 1112, 1487, 1497, 1498; RED adds three calls
  (the adopted fixture) and two `cm115` calls in `h154_fails` controls.

### Files touched by RED

`.claude/tests/rules-trim.test.sh`, `.claude/tests/selftest-needed.test.sh`,
`.claude/tests/attest.test.sh`, `.claude/tests/plan.test.sh`,
`.claude/tests/_lib.sh`, `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh`, and this story (`## Contract` C-3 and C-4
amended in place, `## Deferred verifications` DV-1 restated, `## Test
plan`, this section). Nothing GREEN owns was written.

### Found on the way

- C-4's claim that `procedure_view` already covers the `--fast` homes in
  `procedure.md` did not hold for this guard; amended (C-4).
- DV-1 sees 3 red, not 2; restated with the reason (DV-1).
- `cm115` keeps one `left_pin` ("moved, not copied"); triple `4 2 1`
  (C-4 amendment).
- Part names are offset from the headings (point 4 above): an easy place
  for GREEN to put a paragraph in the wrong block.
- `shipped-docs.test.sh` reads `.claude/skills`; a new skill may need a
  line there or in its manifest. Not checked by RED; GREEN runs it.
- Timings: `rules-trim` took about 48 s locally on a loaded host (two
  other runs on it); no test here carries a timeout.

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

### Round 1 (2026-12-11), at 0c4723b, `git diff origin/main...HEAD` (merge-base fdaa67b)

Dispatched by the orchestrator: a fresh `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override in its brief. It changed no file; its one experiment ran in a detached copy outside the worktree, since removed (worktree list checked by the orchestrator afterwards).

**Findings:** none.

**What it checked**

- **Where the paragraphs landed.** `scripts/procedure.sh` cuts parts at the `**X → Y.**` markers. `--fast` at `procedure.md:194` is in part RED and at `:315` in part GREEN; `--suites` at `:512` is in part GATES, matching the registry rows. Each paragraph is true where it now sits; none names a neighbour that stayed behind. The commands they explain are still in the `CLAUDE.md` command block.
- **The `attest` guard still reads its regions correctly.** The `--fast` paragraph inside the RED → GREEN region says `` `--fast` exists ``, so it does not trip the check that refuses `gates.sh --fast` there.
- **Nothing still points at the old place.** Searched `.claude/`, `scripts/`, `docs/wiki/` (audits aside, dated records), `README.md` and `.github/` for `CLAUDE.md` next to worktree, `UNKNOWN`, `touches:`, `DRIFT`, `--fast`, `--suites` or `fixture-only` wording. Every remaining mention is about text that stayed (`lib.sh:857`, `check-sigpipe.sh:41`) or says the text moved (`attest.test.sh:1359`, `1543`).
- **The AC-4 scan can fail, on real lines.** In a detached copy: the old comment put back at `scripts/plan.sh:741` and a `CLAUDE.md, "Two stories at once"` line added to the real `story-authoring/SKILL.md`; `rules-trim` went `185 passed, 1 failed`, the AC-4 assertion naming exactly those two files.
- **The new `UNKNOWN` paragraph is accurate.** `scripts/plan.sh:629-657`: a pair is `UNKNOWN` when either story declares no paths, and the exit is `[ "$conflicts" -eq 0 ]`.
- **The skill loads.** Same `name` / `description` frontmatter shape as `diff-review`; the runtime lists `parallel-stories` among the session's skills.
- **A consumer refresh.** `refresh-harness.sh` replaces `.claude/skills`, `.claude/agents`, `.claude/tests` and `procedure.md`, and leaves `CLAUDE.md`; on the `bootstrapped` and `adopted` readings `rules_map_problems` takes `CLAUDE.md` as holding the trigger line (`rules-trim.test.sh:1480`) and the `CLAUDE.md` pins go through `left_pin`.
- **The phase split.** `git diff 384ae5a 48e5cfc -- .claude/tests` touches only `rules-map.conf` (C-0).

**Notes, not findings.** A session started before GREEN keeps the old `CLAUDE.md` text in context until it restarts. The reviewer saw the gate record on attest tree `32fe03b1…` and `## Notes` naming the stamp tree `34b396ab…` and did not read the freshness line; the orchestrator did: `fresh`, `exit: 0` (the two hashes are attest's tree and `gates.sh`'s `TREE=` stamp, which `.claude/state/last-gate-run` gives as `34b396ab…`, `RESULT=pass`).

Not checked by the reviewer: the full self-test and gates on this tree.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-11T03:32:08Z
    commit: 5475ec5 (working tree had uncommitted changes)
    tree:   34b396ab304c5a87a65d121fd602904ba78b7206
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

- REVIEW → DONE (2026-12-11): PR #251 merged at 2026-12-11T06:55:40Z as 15767b5, no comments or reviews. CI: `boundaries` pass 7s; `gates` pass 2m55s (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48728710166), its Harness self-test step 2m49s, `38 harness suite(s) passed.`, floors 10883 executed / 10817 declared; the job sets no `timeout-minutes`, so nothing ran near a limit.
- Self-test at GATES → REVIEW (2026-12-11): `selftest-needed: run` (16 harness paths). `--floors` named attest, floors, rules-trim, selftest-needed; not re-run one by one, because one attested run of all four (with plan) was still `fresh` on this tree, 32fe03b1: `exit: 0`, `last: 5 harness suite(s) passed.` (rules-trim 186/0, selftest-needed 1577/0, attest 263/0, floors 9/0). Then `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`: header `selftest: --changed — every suite: .claude/tests/_lib.sh is read by every suite`; `fresh`, `exit: 0`, `duration: 1313s`, `last: 38 harness suite(s) passed.` (floors audit: all 38 met, 10818 executed, 10817 declared); log `.claude/state/attest-logs/20261211T060650Z.1592.log`. Diff review round 1: `Verdict: Ship.`, no findings.
- GATES (2026-12-11): GREEN's full gate run stands, tree 34b396ab304c5a87a65d121fd602904ba78b7206; not run again.
- RED verified by the orchestrator (2026-12-11): `attest.sh check` was `fresh` for both the suite command and `gates.sh --fast` on tree f3052536, so neither was re-run. Log `.claude/state/attest-logs/20261211T023629Z.1760.log`: 35 assertions red plus 2 floor lines (rules-trim 174/12, selftest-needed 1554/23; attest, plan, floors green), every one reading the real tree GREEN has not changed (registry rows vs RULE_ROWS, CLAUDE.md size and lines, missing skill and homes, AC-4 `scripts/plan.sh`); no load error. `--fast`: exit 0, every gate unconfigured. Only RED's files changed (C-0). AC-1's real-tree assertion passes on arrival by construction; DV-1 earns it in GATES.
- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- **Re-planned 2026-12-10 against HARNESS-153 as merged (`fdaa67b`).** The
  first plan predates HARNESS-153's return R-2 and its diff review. What
  changed: five moving rules became three (`cm.run.ci-local` and
  `cm.run.code-vs-commit` are `unclear` and stay); `cm.run.suites` gained
  `.claude/agents/lead-po.md` as a third home for `role:lead-po`; the byte
  bound went from 10,400 to 11,300; the byte table was re-measured (four of
  five figures were wrong); AC-2 compares with the consumers as merged, not
  with C-3 before R-2; AC-4's scan is specified, since HARNESS-153 built
  none; AC-3 names the assertions that cannot keep their value; AC-6's
  control is a file one byte over the bound; the Contract gained C-0
  (phases), C-5 to C-9, the real referrers and callers with line numbers;
  DV-1's expected line and count are stated; `touches:` gained `lead-po.md`,
  `scripts/plan.sh` and `plan.test.sh`. The check's messages in AC-1 and
  AC-5 were verified against `rules-trim.test.sh` lines 1431 and 1449 and
  are as first written. The text before this re-plan is `git show
  fdaa67b:docs/backlog/stories/HARNESS-154.md`.

**PO decisions.** All six were put to the user by the orchestrator on
2026-12-10, and the user chose the recommended option (a) of each, which is
what the criteria and Contract above are written to. PO-3 (a) and PO-4 (a)
follow from PO-2 (a). PO-5: the approval is recorded in the audit's
`## Decided` in the PLANNED commit.

1. **PO-1, decided 2026-12-10 by the user, option (a): `cm.run.ci-local` (753 bytes) and
   `cm.run.code-vs-commit` (344) stay in `CLAUDE.md`.** HARNESS-153's R-2
   made both `unclear`, and only the always-loaded text delivers to
   `unclear`, so moving either prints a line from the check. (a)
   *Recommended:* they stay; this story moves three rules. (b) Reclassify
   them first, in a story of its own that names who acts on them outside
   the story loop and gives that consumer a home; this story then waits or
   ships without them. Not an option: moving them here, which this story's
   own rule forbids (a rule is never moved to meet the number).
2. **PO-2, decided 2026-12-10 by the user, option (a): `cm.run.suites` has `role:lead-po` as a
   consumer.** (a) *Recommended:* three homes, `procedure:GATES`,
   `test-developer.md` and `lead-po.md`; 415 bytes leave every call of
   every agent and are paid again only by a `lead-po` dispatch, a test
   developer and the GATES procedure. It adds `lead-po.md`, a file
   HARNESS-155 and 156 also write, to this story. (b) The paragraph stays
   in `CLAUDE.md`: the bound becomes 11,700, `lead-po.md` is not written,
   and `selftest-needed.test.sh` and PO-4 drop out of the story.
3. **PO-3, decided 2026-12-10 by the user, option (a): the byte bound.** 10,400 cannot be met without
   the two `unclear` paragraphs. (a) *Recommended:* 11,300, which is the
   10,993 C-2 gives plus 307 of slack, the slack the first plan had. (b)
   11,700 if PO-2 is answered (b). The saving is 3,092 bytes where the
   first plan claimed about 3,700.
4. **PO-4, decided 2026-12-10 by the user, option (a): AC-3 said every moved pin keeps its expected
   value, and seven cannot.** C-4 lists them by title. Five follow
   mechanically from the move (a line number, two counts, two titles). Two
   are about where the `--suites` paragraph sat in `CLAUDE.md`: "directly
   before the `gates.sh` paragraph" and "sits in ## Running things". (a)
   *Recommended:* the first becomes "its own paragraph, six lines together"
   at each new home, and the second is retired because the registry row and
   AC-1 now say where the paragraph lives. (b) Keep the paragraph in
   `CLAUDE.md` (PO-2 (b)), and nothing is restated.
5. **PO-5, decided 2026-12-10 by the user, option (a): the audit does not record the move as approved.**
   `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Decided", says of item
   10 that only its second sentence (the tool lists, HARNESS-151) is
   approved and "the other items are still proposed". This story and
   HARNESS-153 both say the decision to move is settled. (a) *Recommended:*
   the user confirms the first sentence of item 10 for `CLAUDE.md`, and
   the PLANNED commit records it in the audit as HARNESS-149, 150 and 151
   did. (b) The user does not, and the story waits.
6. **PO-6, decided 2026-12-10 by the user, option (a): the audit's figure will not be reached.** Item 10
   promises "about 44%", 16.8 KB of 38 KB, across both files. For
   `CLAUDE.md` this story delivers 3,092 of 14,085 bytes, 22%, because four
   paragraphs (1,918 bytes) are `unclear`. No story delivers the
   difference. (a) *Recommended:* accept it, and record the measured saving
   against item 10 when HARNESS-154 to 156 have closed. (b) Cut a story
   that settles who acts on the `unclear` rules, so that they can move
   later.

- AC-6's ceilings on the agent files and procedure parts are standing
  numbers: a later story that adds more than the slack to one of those
  files raises its constant and says why (C-6). HARNESS-155 and 156 both
  add to files listed there.
- `README.md`'s tree diagram of `.claude/skills/` (lines 408-410) does not
  list every skill today and is not updated by this story.
- The skill is a pointer home, the weakest kind HARNESS-153 allows: the
  agent has to choose to read it. It is used here only for a capability
  `CLAUDE.md` itself calls "not the default", with the three rules that
  must hold before the skill is read kept always-loaded (AC-5).
- Follow-up for the next audit round, not a criterion: first-turn input
  tokens of a subagent dispatch before and after.
- GREEN (feature-developer, resolved Claude Opus 5.5, `claude-opus-5-5`,
  no override), 2026-12-10: built the seven items of the handoff by
  splicing the original lines, not retyping them. `CLAUDE.md` 10,993
  bytes, lines 116-118 the three command lines; the skill is frontmatter,
  a `# Two stories at once` heading and old lines 83-139 verbatim; the
  `--fast` paragraph sits at the end of procedure blocks `**RED → GREEN.**`
  and `**GREEN → GATES.**`, the `--suites` one at the end of
  `**GATES → REVIEW.**`; agent files: test-developer before "You may
  **amend**", feature-developer before "**When you are dispatched for
  GATES**", lead-po after the long-runs paragraph. Sizes as the handoff
  predicted: TD 13,685, FD 11,439, PO 18,749. `git diff 384ae5a --
  .claude/tests ':!.claude/tests/rules-map.conf'` is empty.
