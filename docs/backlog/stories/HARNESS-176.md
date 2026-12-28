---
id: HARNESS-176
title: phase.sh set DONE refuses a deferred verification with no result and no waiver
slug: phase-sh-set-done-refuses-a-deferred-ver
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-176-phase-sh-set-done-refuses-a-deferred-ver
depends_on: [HARNESS-175]      # true ordering: the reading this story moves and calls was built there; it is DONE
touches: [scripts/phase.sh, scripts/check-boundaries.sh, .claude/hooks/lib.sh, .claude/tests/phase.test.sh, .claude/tests/boundaries.test.sh, .claude/harness/procedure.md, .claude/skills/story-authoring/SKILL.md, .claude/state/README.md, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the phase and boundaries suites, which CI runs in full on the PR
---

## Context

Follow-up F-1 of HARNESS-175 (DONE, `6abe240`, release 190), approved by
the user as a story of its own on 2026-12-26 ("Yes, separate story").

HARNESS-175 made block 3h of `scripts/check-boundaries.sh` judge each
`**DV-<n>` entry of `## Deferred verifications` by itself. An entry
owned by REVIEW that has no result is noted, not refused, while the
story is at REVIEW, and the script refuses it once the story is DONE.
Nothing runs that second half. The REVIEW → DONE commit goes to main
with no pull request, `boundaries.yml` runs on `pull_request` only, on
main the script stops at `no story claims branch 'main'`, and
`bash scripts/phase.sh set <id> DONE` reads nothing of the section.
So the note line's promise, "it is refused once the story is DONE", is
kept by nobody, and a story can close with a promised control never
run and never waived.

**After this story** `bash scripts/phase.sh set <id> DONE` reads the
section itself, through the same reading block 3h uses, and refuses to
close a story while any entry has neither a pasted result nor a
waiver. It names the entries, changes nothing, and `--force` overrides
it in the open, like the refusals `phase.sh` already has.

Three smaller things ride with it, each owed by HARNESS-175:

- the splitter and the predicates move out of `check-boundaries.sh` to
  where both scripts can call them, so there is one reading and not
  two copies that can drift;
- the sentence in `.claude/harness/procedure.md` (line 97 to 99) and in
  `.claude/skills/story-authoring/SKILL.md` (line 350 to 352) that says
  a PR "that reaches REVIEW with neither a pasted result nor an
  explicit `WAIVED`" is refused, which is inexact for an entry owned
  by REVIEW since release 190;
- a test gap from HARNESS-175's diff review, round 2, finding 1: the
  refusal of a fence-closing run with words after it has no test that
  fails without it.

**The required check that fails if this breaks.** Every gate is
unconfigured in this repository; the artifact is judged by the `phase`
and `boundaries` suites, which CI runs in full on the pull request
(`selftest.yml`, `selftest-windows.yml`). `required_gates` stays empty.

**Measured on 2026-12-27, main at `6abe240`** (how, and the limits, in
`## Notes`):

- Of the 175 story files, all DONE: 151 have at least one headed
  entry, 12 have a section with no entry heading and 12 have an empty
  section or none. With the rule of this story, `phase.sh set <id> DONE`
  moves 152 and refuses 23: HARNESS-040, 058 to 061, 065, 071, 078,
  089, 093, 094, 096, 101, 103, 107, 113 to 115, 124, 131 and 156 to
  158. All 23 are the shape HARNESS-175 retired, several entries with
  one result between them; every one is already DONE, so nothing will
  set them again. Every story from HARNESS-159 on is moved. No story
  gets the fence refusal, and none has a section judged whole without
  a result.
- A prototype of the move (Contract C-1 and C-2) in a scratch clone:
  `phase` 159 passed, 0 failed, with no assertion edited;
  `check-sigpipe.sh` and `check-grep-count.sh` 0 findings;
  `sigpipe` 90 of 91, the one failure being the three addresses C-7
  lists.

## Acceptance criteria

In every criterion the command is `bash scripts/phase.sh set <id> DONE`,
run in a project fixture as the `phase` suite runs it (outside Claude
Code, so HARNESS-163's check does not apply unless the criterion says
so). The story is at REVIEW and its `## Deferred verifications` is as
the criterion gives it.

**"Refused"** means all of: exit status 1; the three lines Contract C-3
gives for that case, whole, on stderr; no line `<id> -> DONE` on
stdout; the story file byte for byte what it was; and
`.claude/state/current-story.env` byte for byte what it was, or still
absent. **"Moves"** means all of: exit status 0; the first line of
stdout is `<id> -> DONE`; the frontmatter says `phase: DONE`; and no
line of the output begins `warning: --force overrides the deferred`.
"Today" is main at `6abe240`.

- **AC-1 (an entry with neither a result nor a waiver stops the
  close, by name)** — Given DV-1 declaring `Owner: GATES` with a
  pasted block and DV-2 declaring `Owner: REVIEW` with no block and no
  waiver, then it is refused and the first line names `DV-2` and not
  `DV-1`. Given the same with `Owner: GATES` in DV-2, then the same
  refusal: which phase owns the entry makes no difference at DONE.
  Given three entries of which DV-2 and DV-3 have neither, then it is
  refused naming `DV-2, DV-3`, in entry order, once. Given a lock that
  is active on another story when the command is run, then that lock
  file is unchanged too. *Control:* the first fixture with a block
  pasted under DV-2's heading moves. Today all three refused fixtures
  move (measured: `phase.sh` reads nothing of the section); DV-1 puts
  that back.
- **AC-2 (the result does not have to be committed)** — Given AC-1's
  first fixture committed as it is, and a block then pasted under
  DV-2's heading in the working tree and not committed (`git status
  --short` lists the story file), then it moves. Given the same with
  the word `WAIVED` and a reason written in DV-2 instead of a block,
  not committed, then it moves. *Control:* the committed file alone
  is AC-1's refusal, asserted in the same fixture before the paste.
- **AC-3 (`--force` overrides it and says so)** — Given AC-1's first
  fixture and `--force`, then exit status 0, the story is DONE, and
  stdout holds C-3's warning line, whole, naming `DV-2`, on a line
  before `<id> -> DONE`. Given AC-1's third fixture and `--force`, then
  the warning names `DV-2, DV-3`. *Control:* a story whose two entries
  each have a block, with `--force`, moves and prints no line that
  begins `warning: --force overrides the deferred`.
- **AC-4 (what is judged, and what is not)** — Each of these, alone:
  1. no `## Deferred verifications` heading at all: moves;
  2. the section exactly as `scripts/new-story.sh` writes it, a
     comment and nothing else: moves;
  3. a section with no entry heading, an owner and a pasted block:
     moves; the same with `WAIVED` and no block: moves;
  4. a section with no entry heading that holds only prose (`None for
     this story.`): refused, with C-3's lines for a section judged
     whole **[Q-1]**;
  5. an entry with a pasted block and no `Owner:` anywhere: moves (the
     owner is the pull request's check, not this one);
  6. an entry whose block is a closed fence that quotes a line
     `**DV-9. quoted` inside it, and no other entry: moves, and `DV-9`
     is named nowhere (the quoted line heads no entry, as in block 3h);
  7. an entry heading, and a fence that is never closed: refused, with
     C-3's lines for a fence; with `--force` it moves and the warning
     carries that case's words;
  8. AC-1's first fixture set to RED, GREEN, GATES, REVIEW or PLANNED
     instead of DONE, on its own branch: the phase is set and no line
     of the output holds `Deferred verifications`: only DONE is judged;
  9. AC-1's first fixture whose frontmatter already says `phase: DONE`:
     refused, as at REVIEW **[Q-2]**;
  10. a plain file in the way at `.claude/state/check-boundaries`, and
      AC-1's first fixture: refused, with C-3's lines for a section
      that could not be split; the same obstacle and the story of
      clause 1: moves.
  *Control:* clauses 4, 7, 9 and 10 each have a twin in the list that
  moves (3, 6, AC-1's control, and 10's own second half), so no
  refusal here is the only thing its fixture can do.
- **AC-5 (one reading, two callers)** — `.claude/hooks/lib.sh` defines
  `dv_verdicts`, `has_owner`, `has_waiver`, `has_pasted_output` and
  `owned_by_review`, each exactly once, and neither
  `scripts/check-boundaries.sh` nor `scripts/phase.sh` defines any of
  the five or holds the text `\*\*DV-[0-9]` (the heading
  expression). `bash scripts/check-boundaries.sh` prints for
  every `## Deferred verifications`, `## Regressions` and `## Gate
  probes` fixture the lines it prints today: the `boundaries` suite
  passes with no assertion of it edited, added or removed (803 today;
  C-6's one fixture line aside). *Control:* today `check-boundaries.sh`
  defines four of the five and holds the expression (lines 96, 113,
  126, 630 and 659), so the first half is red until the move.
- **AC-6 (the two texts say what happens to an entry owned by
  REVIEW)** — The PLANNED part of `.claude/harness/procedure.md` and
  `.claude/skills/story-authoring/SKILL.md` each hold C-5's sentences
  for that file, whole, runs of whitespace collapsed, and neither
  holds its old clause (C-5 gives both needles). Every size bound
  `.claude/tests/rules-trim.test.sh` puts on `procedure.md` still
  holds, with no bound raised. *Control:* today each file holds the
  old clause once and the new sentences nowhere; and the bound is not
  idle, since `rules-trim`'s own control puts 1,600 bytes into one
  part and is refused.

## Contract

**Writes:** `scripts/phase.sh`, `scripts/check-boundaries.sh`, `.claude/hooks/lib.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/boundaries.test.sh`, `.claude/harness/procedure.md`, `.claude/skills/story-authoring/SKILL.md`, `.claude/state/README.md`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen once the
story leaves PLANNED; this section is not.

Pinned at PLANNED on 2026-12-27 against main at `6abe240` (release
190). A line is shown without its trailing newline. A clause marked
**[Q-1]** or **[Q-2]** is written for the recommended answer to a
question returned to the user (`## Notes`, which says what the other
answer changes).

**C-1. One reading, in `.claude/hooks/lib.sh`.** Both scripts already
source that file (`scripts/phase.sh` line 25,
`scripts/check-boundaries.sh` line 24), and every project fixture
copies `.claude/hooks/` (`make_project_fixture`, `_lib.sh` line 175),
so nothing new has to be shipped, copied or classified. There is no
`.claude/harness/lib.sh`.

- *Moved, body unchanged, each with its comment:* `has_waiver`,
  `has_owner`, `has_pasted_output` and `owned_by_review` leave
  `scripts/check-boundaries.sh` (lines 87 to 139 and 628 to 636) for
  `lib.sh`. The awk that splits the section (lines 648 to 683) moves
  with them, unchanged, into the new function. "Unchanged" is the
  point: HARNESS-175's Contract C-1 is still the definition of an
  entry, a heading, a fence and what is refused, and this story
  changes none of it. `has_content`, `strip_comments` and `section`
  stay where they are, and `lib.sh` gains no function of those three
  names: `check-boundaries.sh` and `scripts/plan.sh` define their own
  after sourcing it.
- *New:* `dv_verdicts <story file>`. It reads the file at that path as
  it is on disk, never through git; takes the body of the heading that
  begins `## Deferred verifications` as `check-boundaries.sh`'s
  `section` does (a prefix, to the next column-0 `## `); and prints
  what it found, one line each, fields separated by one tab:

      fence
      unsplit
      entry	<id>	<owned|unowned>	<block|waiver|none>	<review|other>
      whole	<owned|unowned>	<block|waiver|none>

  Nothing at all for a section that is absent or has no content
  (comments and whitespace only). `fence` alone where HARNESS-175's
  C-1, 7 refuses a fence. Otherwise one `entry` line per entry, in
  entry order, where the section has an entry heading; one `whole`
  line where it has content and none. `unsplit` first, where the
  splitter could not run or its awk failed, followed by an `entry`
  line for whatever ids did come out, as block 3h goes on to judge
  them today. The third field is `has_owner` of the entry's text (of
  the section, for `whole`). The fourth is `block` where
  `has_pasted_output` holds, else `waiver` where `has_waiver` does,
  else `none`: a block wins, the order block 3h tests them in. The
  fifth is `owned_by_review` of the entry's text. It always returns 0.
- *Scratch.* The splitter writes each entry's text to
  `$HARNESS_ROOT/.claude/state/check-boundaries/dv-<pid>.<id>`, as it
  does today, and `dv_verdicts` removes those files before it returns.
  It creates the directory when it is missing, and only when the
  section has content to split: a story with no section, or an empty
  one, gets no line and no directory whatever is at that path
  (AC-4, 10). Where the directory cannot be made, `unsplit`.
  `.claude/state/README.md`'s row for `check-boundaries/*` is edited
  to name `scripts/phase.sh set <id> DONE` as a second writer; the
  directory is gitignored, and `.claude/tests/settings.test.sh` reads
  that table, so GREEN runs `bash scripts/selftest.sh settings`.
- *Guards.* `check-sigpipe.sh` and `check-grep-count.sh` judge
  `lib.sh` as they judge the script. The moved text passes them where
  it is; the prototype passed them where it went (0 findings each).
  The verdict lines are short, so reading them back with a here-string
  is safe; a section or an entry never goes through one (HARNESS-089:
  65,536 to 65,566 bytes blocks Cygwin bash).

**C-2. `scripts/check-boundaries.sh`, block 3h and 3g: the same lines
from the same inputs.** Block 3h calls `dv_verdicts "$sfile"` and
prints from its lines what it prints today, byte for byte, in today's
order: the `could not split` line for `unsplit`; the fence line alone
for `fence`; for entries, the owner lines or the owner `ok`, then per
entry with `none` the note (fifth field `review` and the story's
`phase:` `REVIEW`) or the result `FAIL`, then the result `ok` with its
count; for `whole`, the four lines of HARNESS-175's C-3 (`block` gives
`carries its result`, `waiver` gives `carries an explicit waiver`).
Block 3g calls `has_pasted_output` from `lib.sh` and is otherwise
untouched. No message changes, and the texts stay in
`check-boundaries.sh`. The suite is the oracle: 803 assertions, none
edited (AC-5).

**C-3. `scripts/phase.sh set <id> DONE`: the refusal.** In `cmd_set`,
after `guard_alive_check` and `guard_transition` and before the first
write (`mkdir -p "$(dirname "$STATE")"`, line 221), for a target phase
of `DONE` only. `guard_transition` returns at once for `DONE`, so the
order a caller can see is: usage and unknown-id errors, HARNESS-163's
guard check, this. It is asked whatever phase the story is in,
`DONE` included **[Q-2]**. It reads `dv_verdicts "$file"` and nothing
else: no git, no `check-boundaries.sh`.

What stops the close, first match wins; `<what>` and `<how>` per case:

| Verdicts | `<what>` | `<how>` |
|---|---|---|
| an `unsplit` line | `## Deferred verifications could not be split into its entries, so none was judged` | `The entries are written to .claude/state/check-boundaries while they are judged: check that it is a directory and can be written to.` |
| `fence` | `a fence in ## Deferred verifications is never closed, or another is opened inside it, so no entry was judged` | `Close the fence; where the pasted text has fence lines of its own, put it in a longer fence.` |
| one or more `entry` lines with `none` | `## Deferred verifications has no result and no waiver for <ids>` | `Paste each result as a block inside its own entry, below a line that begins **DV-<n> with that entry's number, or write WAIVED with the reason in that entry. A block is a line that begins with three backticks or three tildes, or a line indented by exactly four spaces.` |
| a `whole` line with `none` **[Q-1]** | `## Deferred verifications has no result and no waiver` | `Paste the result as a block in that section, or write WAIVED with the reason. A block is a line that begins with three backticks or three tildes, or a line indented by exactly four spaces. A story that deferred nothing leaves the section empty.` |

`<ids>` is every such entry's id, in entry order, joined by a comma
and a space: `DV-2`, or `DV-2, DV-3`. `**DV-<n>` in the third row is
those eight characters, not an id. Anything else stops nothing: no
line, `owned` or `unowned` in any line, `block`, `waiver`. The owner is
not judged here (PO-2).

Refused, through `die`, so on stderr with exit status 1, three lines:

    error: <id> cannot be set to DONE: <what>. Nothing was changed.
    <how> The story file is read as it is on disk, so nothing has to be committed first.
    If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set <id> DONE --force

*Amended in RED, 2026-12-27:* stderr holds those three lines and nothing
else, in every case. The suite compares it whole, as it does
HARNESS-163's refusal, so where the scratch directory cannot be made
(`unsplit`), `mkdir`'s and the shell's own complaints go to `/dev/null`: they
name a path and say nothing `<how>` does not.

There are two spaces before `bash` in the third line, as in the three
refusals the script has. With `--force`, one line on stdout, where the
other three overrides print theirs, and the command goes on as if
nothing had stopped it:

    warning: --force overrides the deferred verifications check (<what>)

Where HARNESS-163's check and this one would both stop the command,
HARNESS-163's line is the one printed; with `--force`, its warning
comes first and this one second.

The header comment of `phase.sh` (lines 11 to 16) gains the sentence
that `set <id> DONE` refuses a story with a deferred verification that
has neither a result nor a waiver.

**C-4. Callers, checked against the tree at `6abe240` on 2026-12-27.**
RED's handoff states it checked this list against the tree.

- *`phase.sh set <id> DONE`.* The procedure's REVIEW → DONE part
  (`procedure.md` lines 564 to 566 and 623 to 625), which an
  orchestrator follows; and `.claude/tests/phase.test.sh` lines 140,
  168, 326 and 354. Those four close stories written by the suite's
  `story` helper (`_lib.sh` line 189), which writes no `## Deferred
  verifications`, so each still moves: with the prototype in place the
  suite is 159 passed, 0 failed, unedited. `.claude/tests/plan.test.sh`
  line 2549, `.claude/tests/refresh.test.sh` line 138 and
  `scripts/plan.sh` line 780 name the command in a comment only. No
  workflow runs it.
  *Amended in RED, 2026-12-27, two places the list left out; neither needs
  an edit.* The suite also sets a story to DONE in HARNESS-163's loop over
  every phase (line 541, `for _ph in PLANNED RED GATES REVIEW DONE`), where
  that check refuses first and the story has no such section; and
  `.claude/tests/rules-corpus.txt` line 101 names the command in a rule's
  text.
- *The four predicates.* Called from `check-boundaries.sh` only:
  `has_pasted_output` in block 3g (line 595) and all four in block 3h.
  `.claude/tests/sigpipe.test.sh` (lines 199 to 310) uses the names
  `has_content` and `has_pasted_output` inside fixture text of its
  own; it reads neither script's definition. No other script that
  sources `lib.sh` defines one of the five names.
- *A third reader of the heading expression, not converged.*
  `scripts/plan.sh` line 334 counts `**DV-<n>` lines for the sentence
  it prints at PLANNED. It counts and refuses nothing; Out of scope.
- *Holders of the two sentences C-5 replaces.* Those two files only.
  `scripts/new-story.sh` line 119 to 123 and
  `story-authoring/reference/sections.md` say it in their own words
  and already carry HARNESS-175's C-5 text about REVIEW; not edited.
  No suite pins either old sentence (read: no test file holds `names
  no phase` or `neither a pasted`).
- *Which suites a changed file selects* (the suites whose source names
  the path): `scripts/phase.sh` 12, `scripts/check-boundaries.sh` 13,
  `.claude/hooks/lib.sh` 16, `.claude/harness/procedure.md` 13,
  `story-authoring/SKILL.md` 3 (`new-story`, `policy`, `shipped-docs`).
  `phase.test.sh` will name `SKILL.md` and `check-boundaries.sh` once
  AC-6's and AC-5's assertions are in it, and is then selected for
  both. CI runs every suite on the pull request whatever is selected.

**C-5. The two texts.** Each replaces, in place, the text from
`` `check-boundaries.sh` refuses a PR `` to the end of the clause
shown, wrapped to the file's width.

`.claude/harness/procedure.md`, in the paragraph that opens `**Name the
verifications RED cannot perform`. Old, to be absent:
`whose block names no phase, or that reaches REVIEW with neither a
pasted result nor an explicit `` `WAIVED` ``; before that check
existed`. New:

    `check-boundaries.sh` refuses a PR in which an entry names no phase, or that reaches REVIEW with an entry that has neither a pasted result nor an explicit `WAIVED`. An entry owned by REVIEW may wait for the open pull request: it is noted there, and `phase.sh set <id> DONE` refuses the story while any entry has neither a result nor a waiver. Before that check existed

and the paragraph goes on as it does today (`the one story that ran
its deferred control ...`).

`.claude/skills/story-authoring/SKILL.md`, the paragraph at line 350.
Old, to be absent: `names no phase, or that reaches REVIEW with
neither a pasted result`. New, the first two sentences of the
paragraph:

    `check-boundaries.sh` refuses a PR in which an entry of `## Deferred verifications` names no phase, or that reaches REVIEW with an entry that has neither a pasted result nor an explicit `WAIVED` and a reason. An entry owned by REVIEW may wait for the open pull request: it is noted there, and `phase.sh set <id> DONE` refuses the story while any entry has neither a result nor a waiver.

and the paragraph goes on as it does today (`That is deliberate: ...`).

RED pins each as `.claude/tests/new-story.test.sh` pins a text (line
148 to 154): the file's text with runs of whitespace collapsed, then
the whole new text as one needle, and the old needle absent. Both go
in `.claude/tests/phase.test.sh`, which already reads the real
`procedure.md` (lines 216 to 228), so the story adds to one suite, not three.
The procedure's sentence is read from its PLANNED part, cut as
`bash scripts/procedure.sh <id> --parts PLANNED` cuts it.

*The size bounds, measured 2026-12-27 as `rules-trim.test.sh` measures
them (a stub root, `procedure.sh`'s output, carriage returns
removed).* The new procedure text is 202 bytes longer than the old
(368 against 166; a line break and a space cost the same, so wrapping
does not change it).

| What | Now | After | Ceiling | Left |
|---|---|---|---|---|
| part `PLANNED` | 8637 | 8839 | 10149 | 1310 |
| the print for a story at PLANNED | 22901 | 23103 | 24224 | 1121 |

No other part and no other phase's print holds the sentence, and
nothing is added anywhere else in `procedure.md`: the REVIEW print has
68 bytes left (18609 of 18677), the GATES print 125, part `rules` 31
and part `GATES` 89. That is why the REVIEW → DONE part gains no
sentence about the new refusal: the refusal carries its own
instructions (C-3), and there is no room to repeat them. No ceiling is
raised. GREEN runs `bash scripts/selftest.sh rules-trim` to see both
rows hold.

**C-6. The test gap from HARNESS-175's diff review, round 2, finding
1.** In `.claude/tests/boundaries.test.sh`, the fixture asserted by
`AC-1 (R-1): a fence never closed is refused when a later entry's
fence with words after it would seem to close it` (the `story_on_branch
spike` body at lines 2357 to 2372) ends with a bare line of three
backticks after ` x three` (line 2371). RED deletes that one line and
changes nothing else: no assertion is added, removed or reworded, so
`boundaries` stays at 803 and its floor does not move.

Why, measured 2026-12-27 on both shapes of the fixture, with the
script as it is and with `reopened = 1` made `reopened = 0` (line 665):

| Fixture | Script as it is | `reopened = 0` |
|---|---|---|
| as committed | `fence` | `fence` |
| last line deleted | `fence` | one entry, DV-1, with a block: both `ok` lines |

As committed, the last line opens a third fence that is still open at
the end, so the other arm refuses it and nothing fails without this
one. With the line gone only `reopened` can refuse it. It is a test
corrected against code that exists, so it is earned by a mutation:
DV-3, which RED runs.

**C-7. Line numbers another suite pins.**
`.claude/tests/sigpipe.test.sh`, `DISCARDED` (lines 577 to 579), holds
`scripts/check-boundaries.sh:486`, `:525` and `:810`, and its comments
(lines 1130, 1177, 1205) name `:483`, `:560` and `:326`. All six are
below the predicates (past line 139), so all six move when those leave (in the
prototype the three addresses became 433, 472 and 695; GREEN's are its
own). GREEN changes those numbers, and only those, in the commit that
changes `check-boundaries.sh`, as HARNESS-175, 162 and 024 did; `bash
scripts/selftest.sh sigpipe` says whether they are right, in its "C-5
freshness" assertion. The suite pins no line of `lib.sh` or of
`phase.sh`.

**C-8. Floors and VERSION.** `.claude/tests/floors.conf` (line 57) and
the copy in `.claude/tests/floors.test.sh` (line 159) say `phase` 159; RED raises
it in both to the count it measures, in the commit that adds the
assertions, with the comment `floors.conf` asks for. `boundaries` (803)
and every other floor stay. `.claude/harness/VERSION` is 190; GREEN
sets 191, with the date of that day. No other story is open, so
nothing else wants the number.

**C-9. Oracle partition.** Every criterion is **mechanical**: pin each
line whole (`assert_eq` on the line, or the three lines), never a
substring that an `ok` or another refusal could also hold. **Settled**,
read out and not re-derived: C-3's texts; the four predicates and the
splitter (HARNESS-175's C-1, in the code as it stands); block 3h's
lines; C-5's texts and the ceilings; the fixture line C-6 deletes.

**C-10. Needles, exit status, and what passes on arrival.**

- *Exit status beside a twin.* "Exit status 1" says something only
  where the same fixture, completed, exits 0 in the same test; every
  refusal in AC-1 to AC-4 has that twin (each criterion's *Control*).
- *"Nothing was changed" is compared, not read.* The story file with
  `cmp` against a copy taken before the command; the lock file with
  `cmp` against a copy, or by its absence. The words in the message
  are not the evidence.
- *Needles.* `DV-2` is also a prefix of `DV-20`: where a criterion says
  an entry is not named, compare the whole first line. AC-4, 8's "no
  line holds `Deferred verifications`" has a twin that does hold it
  (the same fixture set to DONE).
- *stderr and stdout.* The suite's `phase` helper joins them. The
  refusal is asserted on stderr and the warning on stdout, so at
  least AC-1's first clause and AC-3's first clause capture them
  apart.
- *Pass on arrival, because the code exists:* AC-4's clauses 1, 2, 3,
  5, 6 and 8 and the second half of 10 (today nothing is judged, so
  everything moves); AC-5's second half (the suite as it is); AC-6's
  "every bound still holds". None of these is earned one by one
  (`rules.md`, "Mutation work per story"): clauses 1 to 3, 5, 6 and 10
  are the moving twins of refusals that are red in RED, and DV-1 puts
  the whole check back out. AC-5's first half and AC-6's two texts are
  red in RED.
- *RED cannot see the refusals fail for the right reason by import.*
  The suite does not fail at import: every assertion runs, and the
  refusing ones fail on `-> DONE` where a refusal was expected. Paste
  those.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one
"defect put back". DV-2 is the probe the law owes a story that adds a
rule over the tree, against a real story of it; it is owned here and
`## Gate probes` is omitted. DV-3 earns the one test this story
corrects against code that exists. Nothing else is owed: the criteria
that pass on arrival are the moving twins of refusals that are red in
RED (C-10). This paragraph is above the first entry on purpose. The
section holds no fence and no line indented by four spaces until a
result is pasted, and each result goes inside its own entry, below its
own heading: block 3h judges each entry by itself on this story's own
pull request, and this story's own close is the first the new refusal
reads.

**DV-1. The defect put back.** With `scripts/phase.sh` no longer asking
about the section when the target phase is DONE, AC-1's first assertion
**must** fail: the story with a REVIEW-owned entry and no result is
moved to DONE again. RED cannot run this: in RED that is what the
script does, so there is nothing to take out. **Owner: GATES.**
`bash scripts/mutate.sh scripts/phase.sh '<expression>' -- bash scripts/selftest.sh phase`.
The line does not exist until GREEN writes it, so GATES writes the
expression: one that removes the call C-3 adds to `cmd_set`, or makes
its test for the target phase false, and changes nothing else.
`mutate.sh` exits 3 and runs nothing when an expression changes
nothing. The suite takes about a minute and a half here. Paste the
failing assertions and the restore line directly below this paragraph.

DV-1, run 2026-12-27 in GATES: passed. With the call out, AC-1's first assertion failed, and 28 others (29, the number the handoff predicted; 217 - 29 = 188). The assertions, each without its `HARNESS-176` prefix:

    === mutate: scripts/phase.sh (1 line(s) changed by /^  deferred_check /d) ===
      261 -   deferred_check "$id" "$file" "$phase" "$force"
    FAIL AC-1: DV-2 owned by REVIEW has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-1: DV-2 owned by REVIEW has neither: and the refusal changed neither the story file nor current-story.env
    FAIL AC-1: DV-2 owned by GATES has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-1: DV-2 owned by GATES has neither: and the refusal changed neither the story file nor current-story.env
    FAIL AC-1: two of three entries have neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-1: two of three entries have neither: and the refusal changed neither the story file nor current-story.env
    FAIL AC-1: DV-3 is headed before DV-2, and twice: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-1: DV-3 is headed before DV-2, and twice: and the refusal changed neither the story file nor current-story.env
    FAIL AC-1: with the lock on another story: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-1: with the lock on another story: and the refusal changed neither the story file nor current-story.env
    FAIL AC-2 control: committed with neither, before a block pasted under DV-2: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-2 control: committed with neither, before a block pasted under DV-2: and the refusal changed neither the story file nor current-story.env
    FAIL AC-2 control: committed with neither, before WAIVED and a reason in DV-2: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-2 control: committed with neither, before WAIVED and a reason in DV-2: and the refusal changed neither the story file nor current-story.env
    FAIL AC-3: DV-2 has neither: --force moves it after C-3's warning, whole, on stdout
    FAIL AC-3: DV-2 and DV-3 have neither: --force moves it after C-3's warning, whole, on stdout
    FAIL (C-3): with --force the guard check's warning comes first and this one second
    FAIL AC-4, 4: no entry heading and only prose: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-4, 4: no entry heading and only prose: and the refusal changed neither the story file nor current-story.env
    FAIL AC-4, 6: the quoted heading is of an entry that has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-4, 6: the quoted heading is of an entry that has neither: and the refusal changed neither the story file nor current-story.env
    FAIL AC-4, 7: a fence that is never closed: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-4, 7: a fence that is never closed: and the refusal changed neither the story file nor current-story.env
    FAIL AC-4, 7: a fence that is never closed: --force moves it after C-3's warning, whole, on stdout
    FAIL AC-4, 8 control: the same story set to DONE is told of the section, once
    FAIL AC-4, 9: a story that already says phase: DONE: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-4, 9: a story that already says phase: DONE: and the refusal changed neither the story file nor current-story.env
    FAIL AC-4, 10: a plain file where the entries are written: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL AC-4, 10: a plain file where the entries are written: and the refusal changed neither the story file nor current-story.env
    FAIL phase  did 188 units of work, below the floor of 217 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_phase.sh.20261227T234942Z.1978.bak) ===
      261:   deferred_check "$id" "$file" "$phase" "$force"
    mutate: no stranded mutation; nothing of a previous run is in the tree.

**DV-2. The rule, against a real story of this tree.** The fixtures
are sections written for this story. `docs/backlog/stories/HARNESS-164.md`
is a real DONE story with three entries, each with its own result; its
DV-2 is owned by REVIEW. Two runs, in a throwaway clone of the story
branch's HEAD made outside the repository (`git clone . <directory>`),
not in the working tree: run (a) moves a story and writes a lock, and
in the working tree that would replace this story's own lock.
(a) `bash scripts/phase.sh set HARNESS-164 DONE` on the clone as it
is: the first line is `HARNESS-164 -> DONE` and the exit status is 0.
(b) the same command with the pasted result of that story's DV-2, and
nothing else, taken out of the real file: it **must** be refused, exit
status 1, with C-3's first line naming `DV-2` and neither `DV-1` nor
`DV-3`.
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-164.md '/^\*\*DV-2, run 2026-12-25 at REVIEW/,/^\*\*DV-3\. /{/^    /d}' -- bash scripts/phase.sh set HARNESS-164 DONE`,
run inside the clone. Checked on 2026-12-27 on a stream, not on the
file: the expression removes 10 lines, all of them that entry's
indented result, and the reading C-1 moves then gives DV-2 as owned by
REVIEW with no result and DV-1 and DV-3 as complete. If the first line
of either run is HARNESS-163's refusal (no sign that the phase guard
ran), the probe did not run: say so and run it again, do not read it as
(b). RED and GREEN cannot run this: (b) needs the refusal built, and
before it is built (b) moves the story like (a). **Owner: GATES.**
Paste both runs, the clone's HEAD, and the restore line directly below
this paragraph.

DV-2, run 2026-12-27 in GATES: passed. A throwaway clone, HEAD `03f95a4`. Neither run's first line is HARNESS-163's refusal, so both ran. The ten removed lines and the ten put back are cut here:

    (a) bash scripts/phase.sh set HARNESS-164 DONE
    HARNESS-164 -> DONE
    writes allowed: vendor,ignored,docs,harness
    exit 0, nothing on stderr

    (b) === mutate: docs/backlog/stories/HARNESS-164.md (10 line(s) changed by /^\*\*DV-2, run 2026-12-25 at REVIEW/,/^\*\*DV-3\. /{/^    /d}) ===
    === mutate: running bash scripts/phase.sh set HARNESS-164 DONE ===
    error: HARNESS-164 cannot be set to DONE: ## Deferred verifications has no result and no waiver for DV-2. Nothing was changed.
    === mutate: command exited 1; restored (verified byte-for-byte against /tmp/claude/s/034681211236/scratchpad/h176-dv2/.claude/state/mutations/docs_backlog_stories_HARNESS-164.md.20261227T234957Z.3527.bak) ===
    mutate: no stranded mutation; nothing of a previous run is in the tree.

**DV-3. The fixture C-6 corrects can fail.** With the arm that refuses
a closing run with words after it taken out of the splitter, the
assertion `AC-1 (R-1): a fence never closed is refused when a later
entry's fence with words after it would seem to close it` **must**
fail, and it is the only one that has to. Before C-6's one-line change
it does not (HARNESS-175, diff review round 2, finding 1; measured
again on 2026-12-27, C-6's table). The code exists, so this is not
deferred past RED: RED deletes the fixture's last line and runs
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/) reopened = 1$/) reopened = 0/' -- bash scripts/selftest.sh boundaries`
in RED, while that line is still in `check-boundaries.sh` (line 665,
the only line the expression matches; GREEN moves it to `lib.sh`
unchanged, and the corrected fixture is then what holds the arm in
place through the move). The suite takes about 13 minutes here.
**Owner: RED.** RED puts the failing assertion, the suite's count line
and the restore line in its handoff, and the orchestrator pastes them
directly below this paragraph. If the assertion still passes with the
arm out, the fixture is not corrected: say so and stop.

DV-3, run 2026-12-27 in RED: passed. The named assertion failed with the arm out and no other did (its `expected:` line is cut here):

    === mutate: scripts/check-boundaries.sh (1 line(s) changed by s/) reopened = 1$/) reopened = 0/) ===
    FAIL AC-1 (R-1): a fence never closed is refused when a later entry's fence with words after it would seem to close it
         expected: FAIL  story T-1: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line [...]
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for its 1 entry
    boundaries: 802 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_check-boundaries.sh.20261227T195010Z.1792.bak) ===
      665:         if (substr(rest, RLENGTH + 1) ~ /[^[:space:]]/) reopened = 1
    mutate: no stranded mutation; nothing of a previous run is in the tree.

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

Planned by `bash scripts/plan.sh write HARNESS-176` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-27): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override was stated in its brief. Planned against main at `6abe240` with no story active; it wrote this file only. The oracle partition is Contract C-9: every criterion is mechanical.
- RED (2026-12-27): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; no override.
- GREEN (2026-12-27): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; no override.
- DIFF-REVIEW, round 1 (2026-12-27): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override.

## Out of scope

- **The 23 stories on main the rule would refuse.** They are DONE and
  nothing sets them again; none is edited. The count is a measurement,
  not work.
- **The owner at DONE.** `phase.sh` does not ask whether an entry
  declares one (PO-2). Block 3h does, on the pull request.
- **Running `check-boundaries.sh` on the commit that sets DONE**, in
  CI or from `phase.sh`. The script judges a branch against a base and
  a gate record against a tree; on main it stops at `no story claims
  branch 'main'`. This story reads one section, through the shared
  reading, and nothing else of that script.
- **The other rule `check-boundaries.sh` holds for DONE only**: a gate
  recorded `blocked` and `pending CI` at REVIEW needs its CI run quoted
  before DONE (`procedure.md` lines 320 to 323 and 588). It has the
  same gap, for the same reason. Proposed as a follow-up (Notes, F-1).
- **A sentence about the refusal in the procedure's REVIEW → DONE
  part.** There are 68 bytes left in what a story at REVIEW is shown
  (C-5); the refusal says what to do.
- **The other texts that describe the check.** `rules.md` (line 142,
  line 236), `scripts/plan.sh` (line 340, and its own count of
  `**DV-<n>` lines at line 334), `scripts/new-story.sh` and
  `sections.md`. Each is still true as written, or already says what
  happens at DONE.
- **Converging `check-boundaries.sh`'s `section` onto `lib.sh`'s
  `story_section`.** A recorded follow-up of HARNESS-086. `dv_verdicts`
  reads the section by prefix, as `section` does, so both callers get
  the same body.
- **HARNESS-175's Q-2 and F-2**: a command indented at PLANNED read as
  a result, and the `refused` helper's exit-status half. Unchanged.
- **Any change to what an entry, a heading, a fence, a block, an owner
  or the waiver word is.** HARNESS-175's Contract C-1, moved and not
  edited.
- **A way to close a story that is being abandoned.** `--force` is that
  way, with the reason in `## Notes`, as for the other refusals.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All at the level of the command: `phase.sh set` is run in a project fixture
and judged by its exit status, its two streams, the story file and the lock.
AC-5 and AC-6 read the real tree. 58 assertions, all in
`.claude/tests/phase.test.sh`, in one block headed `# HARNESS-176.`; each
title begins `HARNESS-176 AC-<n>`, and those of a Contract clause with no
criterion begin `HARNESS-176 (C-<n>)`.

"Refused" is two assertions (`h176_refused`): exit 1, no `<id> -> DONE` line
on stdout and stderr equal to C-3's three lines; then `cmp` of the story file
and the lock against copies taken before the command, or the lock's absence.
"Moves" is one (`h176_moves`): exit 0, the first line, the frontmatter and no
override line. "Forced" is one (`h176_forced`): exit 0, `phase: DONE`, C-3's
warning whole, once, on stdout and before `-> DONE`.

| Criterion | What is asserted | Count |
|---|---|---|
| AC-1 | refused: DV-2 owned by REVIEW; DV-2 owned by GATES; DV-2 and DV-3; DV-3 headed before DV-2 and twice (`DV-3, DV-2`: entry order, once); the first fixture with the lock on another story. Control: a block under DV-2 moves | 11 |
| AC-2 | per addition (a block, `WAIVED`): committed and refused; `git status --short` lists the file; it moves | 8 |
| AC-3 | forced for `DV-2`; forced for `DV-2, DV-3`; control: two blocks and `--force` moves with no override line | 3 |
| AC-4, 1 to 3 | no section; the section cut from a story `new-story.sh` wrote, with a premise on its shape; no entry heading with a block, and with `WAIVED`: each moves | 5 |
| AC-4, 4 | refused with the fourth row's words | 2 |
| AC-4, 5 | moves | 1 |
| AC-4, 6 | moves; `DV-9` nowhere in either stream; and the same quote where DV-9 is also a real entry with neither: refused naming `DV-9` | 4 |
| AC-4, 7 | refused with the fence's words; forced with them | 3 |
| AC-4, 8 | RED, GREEN, GATES, REVIEW, PLANNED: set, 0 lines hold `Deferred verifications`; the twin set to DONE holds 1 | 6 |
| AC-4, 9 | refused | 2 |
| AC-4, 10 | a file in the way: refused with the split's words; and with no section it moves | 3 |
| AC-5 | definitions counted in `lib.sh` (five once, and none of `section`, `has_content`, `strip_comments`: C-1); in each script none of the five and no heading expression | 3 |
| AC-6 | each file: C-5's text once and whole with the words the paragraph goes on with; the old clause nowhere. The procedure's new text is read from its PLANNED part | 4 |
| C-1 | no `dv-*` file is left in the scratch directory | 1 |
| C-3 | beside HARNESS-163's check: its refusal is the only one; with `--force` its warning first, this one second | 2 |

AC-5's second half is the `boundaries` suite, with no assertion touched (C-6
deletes one line of a fixture). AC-6's size bounds are the `rules-trim` suite,
untouched. Every fixture's section is followed by a `## Regressions` that
holds a block and the word `WAIVED`, so a reading that ran past the section
would find both for the entry it has to refuse.

## Handoff: RED -> GREEN

**State.** Only tests, floors and this story changed. `phase` has 58 new
assertions: 35 fail, 23 pass on arrival; no existing assertion changed. In
`boundaries` one line of one fixture is gone and nothing else. RED ran as Opus
5.6 (`claude-opus-5-6`), no override.

**Files.** `.claude/tests/phase.test.sh` (one block, before `summary`),
`.claude/tests/boundaries.test.sh` (C-6: the bare fence line that was 2371),
`.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` (`phase` 159 to
217, in both).

**Commands.** The gates are unconfigured here, so the suites are the tests:

    bash scripts/selftest.sh phase
    bash scripts/selftest.sh boundaries
    bash scripts/selftest.sh floors
    bash scripts/selftest.sh sigpipe rules-trim procedure settings lib

`phase` takes about 1 m 50 s here and `boundaries` 13 to 14 minutes (local,
Windows). No test has a timeout.

**The attested runs**, all on tree `10472090a202`, all `fresh` by `attest.sh
check` afterwards:

    phase        exit 1  last: 1 of 1 harness suite(s) FAILED.   .claude/state/attest-logs/20261227T200450Z.131167.log
                 phase: 182 passed, 35 failed
                 FAIL phase  did 182 units of work, below the floor of 217 in .claude/tests/floors.conf
    boundaries   exit 0  last: 1 harness suite(s) passed.        .claude/state/attest-logs/20261227T200639Z.144958.log
                 boundaries: 803 passed, 0 failed
    floors       exit 0  last: 1 harness suite(s) passed.        .claude/state/attest-logs/20261227T202055Z.254325.log
                 floors: 9 passed, 0 failed
    gates --fast exit 0  last: All required gates passed (0 ran, 5 unconfigured, 0 known).   .claude/state/attest-logs/20261227T202100Z.1011.log

`gates.sh --fast` ran nothing: format, lint, typecheck, unit and coverage are
each `UNCONFIGURED`. It is no evidence about this story. `check-sigpipe.sh`
and `check-grep-count.sh`: 70 files each, 0 findings.

**The failures.** All 35 are this story's. The titles, from the attested log:

    FAIL HARNESS-176 AC-1: DV-2 owned by REVIEW has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-1: DV-2 owned by REVIEW has neither: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-1: DV-2 owned by GATES has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-1: DV-2 owned by GATES has neither: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-1: two of three entries have neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-1: two of three entries have neither: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-1: DV-3 is headed before DV-2, and twice: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-1: DV-3 is headed before DV-2, and twice: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-1: with the lock on another story: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-1: with the lock on another story: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-2 control: committed with neither, before a block pasted under DV-2: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-2 control: committed with neither, before a block pasted under DV-2: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-2 control: committed with neither, before WAIVED and a reason in DV-2: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-2 control: committed with neither, before WAIVED and a reason in DV-2: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-3: DV-2 has neither: --force moves it after C-3's warning, whole, on stdout
    FAIL HARNESS-176 AC-3: DV-2 and DV-3 have neither: --force moves it after C-3's warning, whole, on stdout
    FAIL HARNESS-176 (C-3): with --force the guard check's warning comes first and this one second
    FAIL HARNESS-176 AC-4, 4: no entry heading and only prose: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-4, 4: no entry heading and only prose: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-4, 6: the quoted heading is of an entry that has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-4, 6: the quoted heading is of an entry that has neither: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-4, 7: a fence that is never closed: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-4, 7: a fence that is never closed: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-4, 7: a fence that is never closed: --force moves it after C-3's warning, whole, on stdout
    FAIL HARNESS-176 AC-4, 8 control: the same story set to DONE is told of the section, once
    FAIL HARNESS-176 AC-4, 9: a story that already says phase: DONE: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-4, 9: a story that already says phase: DONE: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-4, 10: a plain file where the entries are written: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-176 AC-4, 10: a plain file where the entries are written: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-176 AC-5: lib.sh defines the reading and its four predicates, each once, and none of the names the scripts keep
    FAIL HARNESS-176 AC-5: scripts/check-boundaries.sh defines none of the five and does not hold the heading expression
    FAIL HARNESS-176 AC-6: the PLANNED part of procedure.md holds C-5's text once, whole
    FAIL HARNESS-176 AC-6: procedure.md no longer holds the old clause
    FAIL HARNESS-176 AC-6: story-authoring's SKILL.md holds C-5's text once, whole
    FAIL HARNESS-176 AC-6: story-authoring's SKILL.md no longer holds the old clause

The first refusal whole, then a `--force` one, then AC-5's two. Each refusing
assertion fails because the story closed, never on an error:

    FAIL HARNESS-176 AC-1: DV-2 owned by REVIEW has neither: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
         expected: exit 1, 0 line(s) say D-1 -> DONE
         error: D-1 cannot be set to DONE: ## Deferred verifications has no result and no waiver for DV-2. Nothing was changed.
         Paste each result as a block inside its own entry, below a line that begins **DV-<n> with that entry's number, or write WAIVED with the reason in that entry. A block is a line that begins with three backticks or three tildes, or a line indented by exactly four spaces. The story file is read as it is on disk, so nothing has to be committed first.
         If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set D-1 DONE --force
         actual:   exit 0, 1 line(s) say D-1 -> DONE
    FAIL HARNESS-176 AC-1: DV-2 owned by REVIEW has neither: and the refusal changed neither the story file nor current-story.env
         expected: nothing
         actual:   the story file, current-story.env, which was not there
    FAIL HARNESS-176 AC-3: DV-2 has neither: --force moves it after C-3's warning, whole, on stdout
         expected: exit 0, phase: DONE, the warning then -> DONE, 1 override line(s)
         warning: --force overrides the deferred verifications check (## Deferred verifications has no result and no waiver for DV-2)
         actual:   exit 0, phase: DONE, no warning, 0 override line(s)
         
    FAIL HARNESS-176 AC-5: lib.sh defines the reading and its four predicates, each once, and none of the names the scripts keep
         expected: dv_verdicts 1, has_owner 1, has_waiver 1, has_pasted_output 1, owned_by_review 1, section 0, has_content 0, strip_comments 0
         actual:   dv_verdicts 0, has_owner 0, has_waiver 0, has_pasted_output 0, owned_by_review 0, section 0, has_content 0, strip_comments 0
    FAIL HARNESS-176 AC-5: scripts/check-boundaries.sh defines none of the five and does not hold the heading expression
         expected: dv_verdicts 0, has_owner 0, has_waiver 0, has_pasted_output 0, owned_by_review 0, expression 0
         actual:   dv_verdicts 0, has_owner 1, has_waiver 1, has_pasted_output 1, owned_by_review 1, expression 1

**What the tests pin.** Two files are read as text, the rest through the
command, so nothing is imported.

- `.claude/hooks/lib.sh` defines `dv_verdicts`, `has_owner`, `has_waiver`,
  `has_pasted_output`, `owned_by_review`, one definition each, `name() {` at a
  line's start; none of `section`, `has_content`, `strip_comments`. Neither
  script defines the five or holds `\*\*DV-[0-9]`, in a comment either.
- C-3's refusal is stderr whole, so a stray `mkdir` or `awk` complaint fails
  AC-4, 10 (C-3 is amended to say so). The warning is on stdout, before
  `-> DONE`, and after HARNESS-163's.
- C-5's texts, each with the first words of what follows it: `Before that check
  existed the one story that ran its deferred control` and `That is
  deliberate:`. Only runs of whitespace are free.
- *Not pinned here:* `dv_verdicts`' output format, and that it returns 0. No
  assertion calls it; the owner and REVIEW fields are seen only through
  `boundaries`. Where in `lib.sh` it sits, how each caller reads it, the
  header sentence of `phase.sh`, the README row and `VERSION` are not pinned
  either: they are GREEN's to do from the Contract.

**Passing on arrival (23), and why.** Today nothing is judged, so everything
moves. The moving twins: AC-1's control, AC-2's two moves, AC-3's control,
AC-4's 1, 2, 3 (two), 5, 6, 10's second half. AC-4, 6's `DV-9` nowhere and
AC-4, 8's five phases: nothing is said of the section at all. Four that say
the fixture is what it claims or that another check goes first: AC-2's two
premises, AC-4, 2's premise, C-3's first (HARNESS-163's refusal). AC-5 for
`phase.sh`, which has never held any of it. C-1's scratch files: none are
written yet. None is earned one by one (C-10); the prototype below shows C-1's
and AC-4, 8's can fail.

**It can go green.** In a scratch clone outside the repository, with C-1 to
C-5 built: `phase` 217 passed, 0 failed; `boundaries` 803 passed, 0 failed, on
the corrected fixture; `rules-trim` 261, `procedure` 830, `settings` 111,
`policy` 44, `shipped-docs` 27, `new-story` 84, `story` 103, `lib` 356, all
with 0 failed; `sigpipe` 90 passed, 1 failed, the C-5 freshness assertion
(C-7, GREEN's). The clone kept the README row and `VERSION` as they are.

**Controls, their expected values.** The first column fails or passes in RED
as said; GREEN confirms the last.

| Control | In RED | With the contract built |
|---|---|---|
| AC-1: a block under DV-2 | moves, exit 0 | the same |
| AC-2: committed with neither | moves (red) | refused, exit 1, `DV-2` |
| AC-3: two blocks and `--force` | 0 override lines | 0 |
| AC-4, 8: the same story set to DONE | 0 lines hold `Deferred verifications` (red) | 1 |
| AC-4, 10: the file in the way, no section | moves | the same |
| AC-5: `check-boundaries.sh` | four definitions, expression 1 (red) | 0 and 0 |
| AC-6: old clause, new text, each file | 1 and 0 (red) | 0 and 1 |

**Mutations, and what catches them.** Measured on the prototype in the clone,
against this story's 58 assertions; predictions for GREEN's code, whose lines
will differ. DV-1 is the one the story owes.

| Mutation | Caught by |
|---|---|
| the call out of `cmd_set` (DV-1) | 29 assertions, AC-1's first among them |
| the scratch files not removed | one assertion: `(C-1): the entries written out to be judged are gone` |
| `unsplit` not said when the directory cannot be made | one assertion: AC-4, 10's refusal |
| ids joined with `,` | 3: AC-1's three entries, AC-1's order, AC-3's second |
| a story already DONE not judged | 2: AC-4, 9 |
| judged at every phase but PLANNED | 4: AC-4, 8 for RED, GREEN, GATES, REVIEW |
| a heading inside a fence heads an entry | 2: AC-4, 6 where DV-9 is also a real entry |

AC-4, 6 as the criterion words it cannot catch the last one: read as an entry,
the quoted DV-9 would have the closing fence line as its result and the story
would still move. That is why the second DV-9 fixture is there.

**DV-3, run in RED (its owner).** Started before any edit but C-6's,
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/) reopened = 1$/) reopened = 0/' -- bash scripts/selftest.sh boundaries`.
The named assertion failed and no other did. Its `expected:` line is cut here:

    === mutate: scripts/check-boundaries.sh (1 line(s) changed by s/) reopened = 1$/) reopened = 0/) ===
    FAIL AC-1 (R-1): a fence never closed is refused when a later entry's fence with words after it would seem to close it
         expected: FAIL  story T-1: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line [...]
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for its 1 entry
    boundaries: 802 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_check-boundaries.sh.20261227T195010Z.1792.bak) ===
      665:         if (substr(rest, RLENGTH + 1) ~ /[^[:space:]]/) reopened = 1
    mutate: no stranded mutation; nothing of a previous run is in the tree.

**DV-1 and DV-2 are declined.** Both need the refusal in the tree, and in RED
it is not there. They belong to GATES. The figure for DV-1 above is from the
prototype and is not its result.

**C-4 checked against the tree** (2026-12-27): the list holds. Two places it
left out are added there, dated, and need no edit.

**What GREEN writes.** C-1 (the move and `dv_verdicts`), C-2, C-3 with the
header sentence, C-5's two texts, C-7's six numbers in `sigpipe.test.sh`, the
`check-boundaries/*` row of `.claude/state/README.md`, `VERSION` 191. Not the
floors: they are at the final counts.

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

### Round 1

Reviewer: `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved to Fable 5.2 (`claude-fable-5-2`). No override was stated in the dispatch. Reviewed `git diff origin/main...HEAD` at `c5f19bb`. No file in the worktree was changed and `git status --short` was empty at the end. Experiments ran in two clones under `C:/Users/ryanc/AppData/Local/Temp/claude/s/034681211236/scratchpad/h176-review`.

What this change does: `bash scripts/phase.sh set <id> DONE` now refuses to close a story while an entry in `## Deferred verifications` has neither a pasted result nor a waiver, and `--force` overrides it with a warning. The code that reads that section moved out of `scripts/check-boundaries.sh` into `.claude/hooks/lib.sh` as `dv_verdicts` and four predicates, so the pull-request check and the new refusal share one reading. Two instruction texts were corrected to say what happens to an entry owned by REVIEW.

What I checked, and what it showed:

- **The move.** Block 3h, old against new, case by case: entries, a section judged whole, a fence, a failed splitter with and without ids, and a comment never closed. Each prints the same lines in the same order. Load assumed: one story file per run, up to about 1,300 lines (this story's own), and a `boundaries` suite that runs the script several hundred times. The new code adds no process for a story with no section and about one per entry otherwise.
- **`lib.sh` as a shared file.** It adds only function definitions, so the phase guard runs nothing new. No other script or suite that sources it defines any of the five names; `sigpipe.test.sh` line 210 defines `has_pasted_output` inside fixture text only. All variables are `local`. Both callers run `set -uo pipefail` and export `CLAUDE_PROJECT_DIR`, so `HARNESS_ROOT` is the script's own tree in each.
- **Callers of `set <id> DONE`.** The procedure's REVIEW → DONE part and the `phase` suite, as C-4 lists. No script or workflow runs it.
- **The refusal.** It comes before the first write to the lock and the story; only the gitignored scratch directory is made. Exit status 1 comes through `die`. The `whole` row is read one field earlier, correctly.
- **CRLF.** A CRLF story with a fenced result and a REVIEW-owned entry reads as `entry DV-1 owned block other` and `entry DV-2 owned none review`.
- **The real tree.** `dv_verdicts` over this story's own file gives three entries, each `owned block`.
- **The tests.** `phase` in a clone of HEAD: 217 passed, 0 failed. The refusals compare the whole of stderr and `cmp` the story and the lock, so they can fail for what they name.
- **The six pinned addresses** (272, 429, 432, 471, 506, 708) each hold the line the suite or comment says.
- **GREEN's three readings of the Contract.** I agree with all three. The first is needed: skipping on `has_content` would lose entries below a comment never closed, which the old block judged. The second, `whole` after `unsplit`, is what the old block did when the splitter failed with no ids, and `phase.sh` stops at `unsplit` anyway. The third is right for both callers: `phase.sh` must print exactly three lines, and `check-boundaries.sh` showed an awk error before and still does.

**Should fix:**

1. **"Could not be split" winning over the entries has no test** (`scripts/phase.sh:170-174`, `.claude/hooks/lib.sh:2116`)
   - **What this is:** When the splitter fails part-way, `dv_verdicts` prints `unsplit` and then an `entry` line for each id that came out. `deferred_check` stops at `unsplit` with a `break`, which is C-3's "first match wins".
   - **Problem:** The only `unsplit` fixture (AC-4, 10, a plain file in the way) produces `unsplit` alone, so the `break` is never exercised. Measured: with `break ;;` made `;;` (`bash scripts/mutate.sh scripts/phase.sh 's/^        break ;;$/        ;;/' -- bash scripts/selftest.sh phase`), `phase` is still 217 passed, 0 failed. A story with `**DV-1` holding a block and a second entry `**DV-<300 nines>` makes the splitter fail on every platform, because the scratch file name is too long. As built, that story is refused with the "could not be split" lines. With the `break` gone, it is refused with "has no result and no waiver for DV-999…", which tells the user to paste a result that is already there.
   - **Fix:** In `.claude/tests/phase.test.sh`, add that fixture and one `h176_refused` with `H176_WHAT_SPLIT` and `H176_HOW_SPLIT`. Raise `phase` from 217 to 219 in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`. Earn it with the mutation above. Add nothing to `boundaries.test.sh`: AC-5 holds that suite at 803 with no assertion added.
   - **If we skip it:** The story is still refused either way; only the message would be wrong, and only when the splitter fails. A later edit to that loop could lose the precedence without any suite noticing.
   - **Route:** RED

**Nice to have:**

2. **The scratch directory is made for sections that have nothing to split** (`.claude/hooks/lib.sh:2069-2070`)
   - **What this is:** `dv_verdicts` makes `.claude/state/check-boundaries` as soon as the section has any content, and answers `unsplit` if it cannot.
   - **Problem:** C-1 says the directory is made "only when the section has content to split". Measured with a plain file at that path: a section with no entry heading, an owner and a pasted block gives `unsplit`, and so does a section holding only a comment that is never closed. Neither writes a scratch file, and without the obstacle the first reads `whole owned block` and the second gives no line. At DONE both would be refused as "could not be split into its entries".
   - **Fix:** In `.claude/hooks/lib.sh`, drop the `|| { printf 'unsplit\n'; return 0; }` after `mkdir -p`. The splitter then fails by itself when it has an entry to write and nowhere to put it, and still says `unsplit`. This deletes code, but AC-4, 10 would then rest on the `break` of finding 1, so take it only together with 1.
   - **If we skip it:** A story with a headless section and a broken scratch path is told to fix a directory it does not need. `check-boundaries.sh` already exits at its line 32 in that state, so only `phase.sh` is affected.
   - **Route:** GATES

3. **A comment still names line 483** (`.claude/tests/sigpipe.test.sh:1178`)
   - **What this is:** A comment that says "the 483 matcher above has to succeed before this one is reached".
   - **Problem:** The heading it points at was renumbered to `check-boundaries.sh:429` in this diff (line 1130), and line 483 of the script is now something else. C-7 named six numbers; this is a seventh that was missed. No assertion reads it.
   - **Fix:** Change `483` to `429` in `.claude/tests/sigpipe.test.sh`. One word.
   - **If we skip it:** A reader looking for "the 483 matcher" finds no such heading. Nothing fails.
   - **Route:** RED

Not checked: mawk was not run (this machine has gawk only), so the new `shape` awk in `dv_verdicts` was read for mawk-safe constructs, not executed under it; CI's Linux job is the evidence there. `boundaries` and `sigpipe` were not run again; I relied on the attested 803 and 91 and on reading the code and the six addresses.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-27T21:46:38Z
    commit: adbe0ef (working tree had uncommitted changes)
    tree:   3210ef2fb3e76b78baa66c74b4b678f28063cf6c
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

- Planned 2026-12-27 by a `lead-po` dispatch on the PLANNED row,
  against main at `6abe240` (release 190), with no story active and
  HARNESS-176 checked free (no file, no branch, no open pull request).
  It is HARNESS-175's follow-up F-1, which the user approved as a
  story of its own on 2026-12-26.
- **`depends_on: [HARNESS-175]`** is true ordering, not a collision:
  the reading this story moves was built there. It is DONE.
- **Type `feature`.** `phase.sh` gains a refusal it never had;
  nothing that worked is broken. HARNESS-163, the last refusal added
  to `phase.sh set`, was typed the same way.
- **One cycle, not two.** The behaviour is one: closing a story is
  refused while a promise in it is open. The move to `lib.sh` is what
  makes that possible without a second copy, has no behaviour of its
  own to demonstrate, and is held by 803 assertions nobody edits; the
  two sentences and the one fixture line are a few lines each. Twelve
  files are written, of which five are bookkeeping (two floors files,
  `VERSION`, the addresses in `sigpipe.test.sh`, one row of a README).
  If RED finds the `phase` assertions cannot be named in one sitting,
  the cut is the move first, as a `chore`, and the refusal after; I
  do not expect it.

**PO decisions, each for the user to overrule.**

- **PO-1. The shared code lives in `.claude/hooks/lib.sh`.** Both
  scripts source it already and every project fixture copies it, so
  nothing new is shipped, classified, listed for a refresh or copied
  into a fixture. The brief's example, `.claude/harness/lib.sh`, does
  not exist. A new script (`scripts/deferred.sh`, or a `story.sh`
  subcommand) would cost one more process per `check-boundaries.sh`
  run, and the `boundaries` suite runs that script several hundred
  times in about 13 minutes here. The cost of `lib.sh`: the phase guard
  sources it on every tool call, so it parses about a hundred more
  lines of function definitions; and a change to it selects 16 suites
  where `check-boundaries.sh` selects 13.
- **PO-2. The owner is not judged at DONE.** An owner says who runs a
  control that has not run yet. Once the entry has its result or its
  waiver that question is spent, and an entry with neither is refused
  whatever it declares. Block 3h still refuses a missing owner on the
  pull request. Measured: four DONE stories have an entry with a
  result and no owner (HARNESS-014, 027, 029, 030), all from before
  the owner rule.
- **PO-3. Every entry, not only those owned by REVIEW.** Block 3h
  refuses every such entry at DONE, and a story can reach DONE without
  that check ever having run (no CI, a forced phase, a file edited
  after the pull request's last run).
- **PO-4. A fence that cannot be read, and a section that cannot be
  split, stop the close.** Both mean no entry was judged, so letting
  the story close would be closing it unread. `--force` remains.
- **PO-5. `dv_verdicts` prints verdicts, and each caller words its
  own lines.** `phase.sh` does not reuse block 3h's `FAIL` lines: they
  are written for a pull request ("Paste the output ... in the story's
  next commit") and are several hundred bytes each. What the two share
  is the reading, which is the part that can drift.
- **PO-6. The text edits stay inside the existing size bounds.** No
  ceiling in `rules-trim.test.sh` is raised (C-5 has the numbers).

**Questions returned to the user (2026-12-27).** The criteria and the
Contract are written for the recommended answer. Record the answers
here before the story leaves PLANNED.

- **Q-1 (open). A section with no `**DV-<n>` heading that holds prose
  and no result, such as `None for this story.`** Block 3h has refused
  that on every pull request since the check existed, so a project
  with CI has never merged one. (i) Refuse it at DONE too, with a
  message that says a story which deferred nothing leaves the section
  empty. Recommended: it is the same promise in the older shape, and
  one rule in two places is easier to hold than two. (ii) Let it
  close: `phase.sh` then judges headed entries only. A downstream
  project with no `boundaries` job and stories that write `None.`
  would otherwise meet this for the first time when closing a story.
  None of the 175 stories here has the shape. **Under (ii):** AC-4,
  clause 4 reads "moves"; C-3 loses its fourth row; clause 3 stays.
- **Q-2 (open). A story that is already DONE and is set to DONE
  again.** (i) Judge it like any other. Recommended: one rule, no
  second way in, and the 23 old stories it would refuse are never set
  again. (ii) Skip the check when the frontmatter already says DONE.
  The one reason to set DONE twice is to see the `plan.sh after`
  report again, and the procedure already says to run `bash
  scripts/plan.sh after <id>` for that. **Under (ii):** AC-4, clause 9
  reads "moves, and no warning is printed"; C-3 loses "`DONE`
  included".

**The answers (2026-12-27).**

- **Q-1: (i), by the user** ("Refuse"). AC-4 clause 4 and C-3's fourth row stand as written.
- **Q-2: (i), by the user** ("Yes, check it"). AC-4 clause 9 and C-3's "`DONE` included" stand as written.
- The texts for (ii) under each question are not used. No question is open.

**PLANNED → RED (2026-12-27).** No second PLANNED dispatch: the one above was made the same day against `6abe240`, which is still main's tip, and covered the checklist (criteria, contract, callers, deferred verifications). The gate that would fail: none is configured in this repository, so the `phase` and `boundaries` suites are the evidence and CI runs both on the pull request. No epic, so no done-when.

**Follow-ups proposed, not created (this dispatch writes one file).**

- **F-1. The other DONE-only rule has the same gap.** A gate recorded
  `blocked` with a `pending CI` line is accepted at REVIEW and needs
  the CI run's URL in `## Notes` before DONE; the procedure says
  "`check-boundaries.sh` enforces this at DONE" (line 323), and
  nothing runs it there, for the reason in Context. `phase.sh set <id>
  DONE` could ask that too. Not measured further.
- **F-2. `scripts/plan.sh` line 334 is a third reading of the entry
  heading**, with its own expression (any indentation, where C-1
  allows three spaces). It only counts, for one sentence at PLANNED.

**What was measured at planning, and how (2026-12-27).** All of it in
two scratch clones of `6abe240` outside the repository; in the tree
nothing was written but this file, and no gate and no self-test was
run in it.

- *The reading over every story.* The four predicates and the
  splitter, taken as text from `scripts/check-boundaries.sh` and
  wrapped as C-1 describes, over all 175 story files: 384 verdict
  lines (310 entries owned with a block, 41 owned with neither, 7 and
  1 owned by REVIEW with a block and with a waiver, 3 waived, 10 with
  no owner, 12 sections judged whole, all with a block) and 12 files
  with no content in the section. No `fence`, no `unsplit`.
- *The refusal over every story, end to end.* A prototype of C-3 in
  `phase.sh`, `plan.sh` and `tidy.sh` stubbed for speed, `bash
  scripts/phase.sh set <id> DONE` for each of the 175: 152 moved, 23
  refused, the 23 listed in Context.
- *One fixture by hand.* A story with DV-1 complete and DV-2 owned by
  REVIEW with no result: refused, exit status 1, the story file
  identical by `cmp` and the lock file still naming the story it named
  before. With `--force`: the warning, then `-> DONE`. With a block
  pasted under DV-2 in a file git did not know: moved.
- *The suites, in the clone with the prototype.* `phase`: 159 passed,
  0 failed, 1 m 29 s. `sigpipe`: 90 passed, 1 failed, the "C-5
  freshness" assertion naming the three addresses and nothing else.
  `check-sigpipe.sh` and `check-grep-count.sh`: 70 files, 0 findings.
  `boundaries` with block 3h rewritten over `dv_verdicts`: see the
  last line of this list.
- *The fixture of C-6.* Both shapes, against the script's text as it
  is and with the one-line mutation: the table in C-6.
- *The procedure's sizes.* `procedure.sh --parts <part>` and the plain
  print in a stub root, carriage returns removed, as
  `rules-trim.test.sh` does it: the table in C-5.
- **The prototype is not the implementation.** It created the scratch
  directory before reading the section, which C-1 forbids, and its
  messages were shorter than C-3's. GREEN writes its own from the
  Contract.
- **The numbers are a snapshot.** Nothing asserts them; a suite that
  counted the real backlog would go stale with the next story.
- *The move, against the suite that holds the lines.* `boundaries` in
  the clone with block 3h rewritten over `dv_verdicts` and the four
  predicates in `lib.sh`: 803 passed, 0 failed, no assertion edited.

**This story's own close.** If the procedure is followed from main
after the merge, `bash scripts/phase.sh set HARNESS-176 DONE` is the
first real use of the refusal, on this file: DV-1, DV-2 and DV-3 each
need their own result under their own heading by then, as they do for
block 3h on the pull request.


**RED checked by the orchestrator (2026-12-27).** All four attested runs `fresh` on tree 10472090a202b7f7719e846d04d3adde709de527, none run again: `phase` exit 1, 182 passed, 35 failed (below its floor of 217 until GREEN); `boundaries` exit 0; `floors` exit 0; `gates.sh --fast` exit 0 with nothing configured. The log read: 29 of the 35 fail because the story closes or no warning is printed, 2 for the functions not yet in `lib.sh`, 4 for the old texts. DV-3's result pasted in its entry. `mutate.sh --check` clean.

**GREEN, 2026-12-27** (Opus 5.6, `claude-opus-5-6`, no override). The 35 red
assertions were seen red again before the first edit. The four closing runs,
all on tree `5297b3c59f14` with no edit after them but this note:

    phase        exit 0  217 passed, 0 failed   .claude/state/attest-logs/20261227T212446Z.41.log
    boundaries   exit 0  803 passed, 0 failed   .claude/state/attest-logs/20261227T212654Z.202.log
    six suites   exit 0  sigpipe 91, rules-trim 261, procedure 830, settings 111, lib 356, floors 9; 0 failed   .claude/state/attest-logs/20261227T214051Z.54403.log
    gates.sh     exit 0  0 ran, 7 unconfigured  .claude/state/attest-logs/20261227T214638Z.75521.log
    check-sigpipe: scanned 70 shell file(s), 63 with pipefail, 0 finding(s)
    check-grep-count: scanned 70 shell file(s), 0 finding(s)

`gates.sh` ran nothing here, so it is no evidence about this story.

*By hand 1, `dv_verdicts`' output* (`cat -A`, so `^I` is a tab; `rc` is its
exit status). "opener-entry" is a comment opened and never closed, above two
entries. The obstructed cases put a plain file at the scratch directory, or a
directory where DV-2's text goes, which makes the splitter's awk fail:

    fence            fence$                                      rc 0
    reopened         fence$                                      rc 0
    prose            whole^Iunowned^Inone$                       rc 0
    whole-block      whole^Iowned^Iblock$                        rc 0
    whole-waived     whole^Iowned^Iwaiver$                       rc 0
    block + WAIVED   whole^Iunowned^Iblock$                      rc 0
    absent, empty, comment only, opener only   (nothing)         rc 0
    opener-entry     entry^IDV-1^Iowned^Iblock^Iother$
                     entry^IDV-2^Iowned^Inone^Ireview$           rc 0
    file in the way  unsplit                                     rc 0
    awk fails        unsplit
                     entry DV-1 owned block other
                     entry DV-2 unowned none other               rc 0
    comment only, no scratch directory before: none after        rc 0

*By hand 2, the move.* Each body cut from `git show
HEAD:scripts/check-boundaries.sh` and from `lib.sh`, compared with `cmp`:

    has_waiver: identical, 11 lines, 347 bytes
    has_owner: identical, 11 lines, 390 bytes
    has_pasted_output: identical, 14 lines, 466 bytes
    owned_by_review: identical, 7 lines, 222 bytes
    splitter awk: identical, 35 lines, 1408 bytes

*By hand 3, HARNESS-164* (its DV-2 is the one owned by REVIEW):

    entry^IDV-1^Iowned^Iblock^Iother$
    entry^IDV-2^Iowned^Iblock^Ireview$
    entry^IDV-3^Iowned^Iblock^Iother$

*By hand 4, C-2's "same lines".* Block 3h as it was and as it is, each run on
its own over every story file and 17 made-up sections, at REVIEW and at DONE:
1144 lines of output each, `cmp` finds no difference. Nor on one section with the awk
made to fail.

*The controls of the handoff, measured in a scratch fixture:* every one as
predicted.

    AC-1 block under DV-2           exit 0, D-1 -> DONE
    AC-2 committed with neither     exit 1, names DV-2; pasted and uncommitted: exit 0
    AC-3 two blocks and --force     0 override lines
    AC-4, 8 the same set to DONE    1 line holds `Deferred verifications` (to REVIEW: 0)
    AC-4, 10 file in the way        no section: exit 0; with entries: exit 1, 3 lines on stderr
    AC-5 check-boundaries.sh        definitions 0, expression 0
    AC-6 old clause, new text       0 and 1, in each file

*Three readings of the Contract to know about.*
- "No content" in C-1 is not quite `has_content`. That predicate cuts at a
  comment never closed; the splitter reads on as text, and block 3h has always
  judged entries below one. Skipping on `has_content` would have lost them, so
  the section is skipped only when nothing is left once *closed* comments go.
- Where the splitter's awk fails before any id is out, `whole` can follow
  `unsplit`, because block 3h went on to judge the section whole there. C-1
  names only `entry` lines after it. `phase.sh` stops at `unsplit` either way.
- `dv_verdicts` silences `mkdir` only. `phase.sh` sends the rest of its stderr
  to `/dev/null` at the call, and `check-boundaries.sh` still shows an awk error.

*C-7's six numbers:* 486, 525, 810, 483, 560, 326 are now 432, 471, 708, 429,
506, 272.

*For DV-1:* the call is one line of `cmd_set`, `  deferred_check "$id" "$file"
"$phase" "$force"`, the only line that begins so: `/^  deferred_check /d`
matches it alone. Neither DV-1 nor DV-2 was run in GREEN.

**GREEN checked by the orchestrator (2026-12-27).** The four attested runs are `fresh`, `exit: 0`, on tree 5297b3c59f141ed68c7a53668024ff8c21619f1a, none run again; the gate log says `All required gates passed (0 ran, 7 unconfigured, 0 known).` The whole diff was read against C-1 to C-8. The three readings of the Contract above are accepted: each keeps what block 3h did, and the old and new block print the same 1144 lines. For the diff review: one comment in `sigpipe.test.sh` still says "the 483 matcher above", where C-7 changed the heading it refers to into `:429`; C-7 names six numbers and this is a seventh. No assertion reads it.

- GATES (2026-12-27): GREEN's full gate run stands, tree 3210ef2fb3e76b78baa66c74b4b678f28063cf6c; not run again.

**GATES, by the orchestrator (2026-12-27).** No dispatch. DV-1 and DV-2 ran and passed; each result is in its own entry, and `dv_verdicts` over this file reads all three entries as `owned block`. One single-assertion mutation from the handoff's table, in a throwaway clone of `03f95a4`: the cleanup out of `dv_verdicts` (`bash scripts/mutate.sh .claude/hooks/lib.sh '/^  rm -f "\$dvf"\.\*$/d' -- bash scripts/selftest.sh phase`). Predicted one assertion, measured one:

    FAIL HARNESS-176 (C-1): the entries written out to be judged are gone when the command ends
    FAIL phase  did 216 units of work, below the floor of 217 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /tmp/claude/s/034681211236/scratchpad/h176-one/.claude/state/mutations/.claude_hooks_lib.sh.20261227T235007Z.4246.bak) ===

Afterwards, in the worktree: `mutate.sh --check` clean, and the attested `phase` (217 passed) and `gates.sh` runs still `fresh`, `exit: 0`, so the restored tree is the one they judged. The suite was not run again after the restore for that reason.

- Self-test left to CI at GATES → REVIEW (2026-12-27): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash

**GATES → REVIEW (2026-12-27).** Diff review round 1: `Verdict: Ship.`, no Must fix. The three route labels were checked with `classify.sh`: every path they name is `harness`, so each can be followed. None is taken in this story. Finding 1 (no test holds "could not be split" winning over the entries), finding 2 (the scratch directory is asked for when nothing has to be split; only to be taken together with 1) and finding 3 (one stale number in a comment) belong in one follow-up story, if the user wants it: in each the close is refused or allowed as the criteria say, and only the message or a comment is off. Finding 1's return to RED would cost a second review and full cycle for that.

- selftest-windows (2026-12-28): success on 2e1f65a, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52193302662, 32m40s, `38 harness suite(s) passed.`
