---
id: HARNESS-154
title: CLAUDE.md keeps what every turn needs, and the rest is delivered where it is used
slug: claude-md-keeps-what-every-turn-needs-an
epic: 
type: feature
status: todo
phase: PLANNED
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

**Expected: exactly 2 assertions red** in `rules-trim`, and `rules-trim:
<floor - 2> passed, 2 failed`. RED writes the floor into this line. AC-6's
ceilings stay green (the file shrinks) and no other suite is run. Paste the
failing assertions and `mutate.sh`'s restore line here.

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh selftest-needed attest rules-trim` on
`fdaa67b` and on the story's tree, and compare the assertion titles. Every
baseline title **must** appear after, passing, either unchanged, or with
`CLAUDE.md` replaced by a home's name, or as one of the titles C-4 marks as
changing or retired. Any other difference fails. RED cannot run the "after"
half. **Owner: GATES.** Paste the two counts per suite and the list of
titles that changed. Baseline floors: `rules-trim` 114, `selftest-needed`
1553, `attest` 260.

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
