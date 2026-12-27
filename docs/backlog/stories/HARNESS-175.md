---
id: HARNESS-175
title: check-boundaries judges each deferred verification, not the section as a whole
slug: check-boundaries-judges-each-deferred-ve
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-175-check-boundaries-judges-each-deferred-ve
depends_on: []      # none: HARNESS-165 to 168 are DONE and no other story is open (Notes)
touches: [scripts/check-boundaries.sh, .claude/tests/boundaries.test.sh, scripts/new-story.sh, .claude/tests/new-story.test.sh, .claude/skills/story-authoring/reference/sections.md, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the boundaries and new-story suites, which CI runs in full on the PR
---

## Context

Follow-up to HARNESS-165 (DONE), PO decision D-2 there, decided by the
user on 2026-12-25: "go ahead, fix after". HARNESS-165 stopped
recommending a pause for a story with deferred verifications, on the
strength of block 3h of `scripts/check-boundaries.sh`, which refuses a
PR whose `## Deferred verifications` was filed and never run. This
story makes that block judge each entry.

**Today (main at `cd03738`, release 189), block 3h, line 603 to 637.**
It reads the whole section once and asks three questions of it:
`has_owner` (line 113), `has_pasted_output` (126) and `has_waiver` (96).
Each is true when one line anywhere in the section satisfies it. So in a
section with several `**DV-<n>` entries:

- one `Owner: GATES` owns every entry;
- one pasted block is the result of every entry;
- one occurrence of the word `waived` waives every entry;
- a command the PO indented by four spaces at PLANNED is a result, for
  every entry, with nothing run.

Measured 2026-12-25 with the real predicates, lifted out of the script
unchanged, on four sections of my own (a: two entries, one block under
the first; b: two entries, the waiver word in the first; c: one
`Owner: GATES for all three` above three entries, one fence; d: two
entries, an indented command in the first and nothing else). All four
read "owner yes, result or waiver yes": no refusal. AC-1 and AC-2 are
those four sections. The script has not changed since (`git diff
19afabb..cd03738` is empty for it and for its suite), so every line
number of those two files in this story was read again on 2026-12-26
and holds.

**After.** Where the section heads its entries `**DV-<n>`, each entry
is judged by itself: its own owner, and its own result or waiver. A
section with content and no such heading is judged as it is today. An
entry owned by REVIEW may wait for the open pull request (AC-6, Q-1).

**Which stories the check reads, and what the rule would say of the
ones on main (measured 2026-12-26, 175 story files, 174 DONE and this
one PLANNED).** The check reads one story per run: the one whose id is
in the branch name, else the one whose `branch:` claims the branch
(line 259 to 311). It never reads the others, and the commit that sets
a story DONE goes to main without a PR, so no DONE story on main is
read by this rule, before or after. Read as a measurement of how
results are written today, with a scratch splitter for C-1 run over
every section:

- 162 DONE stories have content in the section; 12 of them head no
  entry `**DV-<n>` or `- **DV-<n>` and keep the section-level reading
  (HARNESS-006 to 011, 013, 015, 018 to 021);
- 150 head at least one entry, 370 entries in all, and 129 of the 150
  have two or more;
- **27 of the 150 would be refused.** Two of those are HARNESS-157 and
  158, stopped and never delivered, which today's reading refuses too.
  The other **25 are delivered stories today's reading passes**: 4 only
  because an entry has no owner of its own (HARNESS-014, 027, 029,
  030), 21 with at least one entry that has no block and no waiver of
  its own. The newest of the 25 is HARNESS-156;
- 12 of the 25 are refused only for how the result is labelled: under
  `*DV-1: passed.*`, a bare `DV-1:` or a `###` heading, which C-1 does
  not read as an entry heading. The other 13 are what the story is for,
  or a result kept somewhere the entry does not own: one block for
  several entries under `**Results, GATES**`, a result pasted in
  `## Gate probes` and pointed at, an owner named once above the
  entries. (That split was read on 2026-12-25; none of the 25 files has
  changed since.)
- **HARNESS-164 to 168 all pass**: every entry has its own owner and
  its own result. They label the result four ways, and each works
  because the result sits inside its own entry: a second heading
  (`**DV-2, run 2026-12-25 at REVIEW: ...`, HARNESS-164; `**DV-1 result
  (GATES, ...)`, HARNESS-165), or a line that is not a heading, below
  the entry's own (`*Result, GATES, 2026-12-25: passed.*`, HARNESS-166
  and 168; `**Result, DV-1 (GATES, 2026-12-26):**`, HARNESS-167).

So the rule changes how results are labelled for about one delivered
story in six, and nothing teaches the label today: no command, skill
or template says to head an entry `DV-<n>` at all (`grep -c 'DV-'` is
0 in `scripts/new-story.sh` and in `sections.md`). AC-5 puts it in the
template, and the refusal says it (C-2).

**Entries owned by REVIEW (measured 2026-12-26, each story's file at
each of its commits).** Thirteen stories name REVIEW as an owner. Six
head no entry (HARNESS-006 to 011) and keep the section-level reading.
Seven head entries, eight REVIEW-owned entries in all (HARNESS-038,
047, 050, 132, 164, 166 with two, 167). At the commit the PR was opened
on, one of the seven held that entry's result (HARNESS-047) and six did
not. Two pasted it in a later commit on the open PR (HARNESS-164, 166).
Four pasted it in the commit that set DONE, on main, which no check
reads (HARNESS-038, 132, 167; HARNESS-050 as a waiver). Since release
189 the procedure asks for exactly that: a result read off the open PR
stays uncommitted until the story's next commit, because a commit of
its own moves the head and starts `selftest-windows` again (7 to 20
minutes). AC-6 is written for that case.

**The gate that fails if this story breaks:** none can be named; every
gate in this repository's `project.conf` has an empty command
(`bash scripts/gates.sh --list` on 2026-12-26: eight gates, each
`<unconfigured>`), so `required_gates: []` is right. The artifact is
judged by `bash scripts/selftest.sh boundaries new-story`, and CI runs
every suite on the PR.

## Acceptance criteria

In every criterion the command is `bash scripts/check-boundaries.sh`,
run on the story's own branch, and the story is at REVIEW unless the
criterion says DONE. "Refused" means the `FAIL` line Contract C-2
gives, whole, and exit status 1 from a story that exits 0 once the
entry is completed (C-7). "Nothing is refused" means no `FAIL` line
holding `## Deferred verifications`. "Today" is main at `cd03738`.

- **AC-1 (one result or one waiver no longer covers two entries)** —
  Given a section with entries `**DV-1` and `**DV-2`, each declaring
  `Owner: GATES`, and one pasted block, under DV-1's heading only, then
  DV-2 is refused with C-2's result line naming `DV-2`, and no line
  names `DV-1`. Given the same with the waiver word in DV-1 instead of
  a block, then the same refusal of DV-2. Given the block above the
  first entry heading and none below, then both entries are refused.
  Given DV-1 holding only a command indented by four spaces and DV-2
  holding nothing, then DV-2 is refused. *Control:* today each of the
  four prints `ok    ## Deferred verifications carries its result` or
  `carries an explicit waiver`, and no `FAIL` from this block; DV-1
  puts that back.
- **AC-2 (one owner no longer owns two entries)** — Given two entries,
  each with its own pasted block, and `Owner: GATES` in DV-1 only, then
  DV-2 is refused with C-2's owner line naming `DV-2`. Given three
  entries and the one line `Owner: GATES for all three` above the first
  heading, then each of the three is refused with its own owner line,
  in entry order. *Control:* today both print `ok    ## Deferred
  verifications names the phase that owns each entry`.
- **AC-3 (what an entry is)** — Given a section in which every entry
  has its own owner and its own result or waiver, then the two `ok`
  lines of C-2 are printed, with the entry count, and nothing is
  refused, for each of: entries headed `**DV-<n>`; entries headed
  `- **DV-<n>`; a heading indented by one to three spaces; a result
  pasted under a later line that begins `**DV-1` again (`**DV-1, run at
  GATES:**`) while DV-1's first heading has no block; a result pasted
  inside DV-1's entry under a line that is not an entry heading
  (`**Result, DV-1 (GATES):**`, and `*Result, GATES: passed.*`); one
  block under a heading that names two ids (`**DV-1 and DV-2, run at
  GATES:**`), counted for both. Given a complete DV-1 and a paragraph
  above it that mentions `DV-2` and `DV-3`, mid-line and at the start
  of a line with no `**`, then the count is 1 and nothing is refused.
  Given a complete DV-1 and an HTML comment holding a line that begins
  `**DV-2`, then the count is 1 and nothing is refused. *Control:* the
  same sections with the block removed from one entry are refused
  naming that entry and no other; and with the `**Result, DV-1` line
  and its block moved below DV-2's heading, where DV-2 has a block of
  its own, DV-1 is refused and DV-2 is not.
- **AC-4 (a section with no entry heading is judged as today)** — Given
  a section with content and no line C-1 reads as an entry heading,
  then the output of this block is byte for byte today's, for each of
  today's four outcomes (no owner; owner and no result; a result; a
  waiver). Given no section, or one holding only comments, then nothing
  is printed about it. Every assertion of the `describe` "a deferred
  verification is discharged or waived, never just filed" passes with
  its text unedited. Given a complete story on its own branch and a
  second story file in the tree, DONE, on no branch, whose DV-1 has an
  owner and no result, then nothing is refused. *Control:* those
  assertions pass today; they are the baseline, and RED adds to them
  without changing one. The second-story clause passes today too; C-7
  has the mutation that earns it.
- **AC-5 (the template says how to head an entry)** — Given a story
  created by `bash scripts/new-story.sh`, when its `## Deferred
  verifications` comment is read, then it holds C-5's text; and the
  `## Deferred verifications` part of
  `.claude/skills/story-authoring/reference/sections.md` holds the same
  text. *Control:* today the word `DV-` is in neither place.
- **AC-6 (an entry owned by REVIEW may wait for the open pull request)
  [Q-1]** — Given a complete DV-1, and a DV-2 that declares
  `Owner: REVIEW` and holds no result and no waiver: when the story is
  at REVIEW, then nothing is refused, C-2's note line names `DV-2`, the
  owner `ok` line is printed, the result `ok` line is not, and the exit
  status is 0; when the same story is at DONE, then DV-2 is refused
  with C-2's result line and no note is printed. Given that DV-2 with
  its own pasted block, at REVIEW and at DONE, then both `ok` lines and
  no note. *Control:* the same DV-2 declaring `Owner: GATES` is refused
  at REVIEW (AC-1), so the note is the owner's doing and not the
  phase's; and today all of these print `carries its result` and no
  note.

## Contract

**Writes:** `scripts/check-boundaries.sh`, `.claude/tests/boundaries.test.sh`, `scripts/new-story.sh`, `.claude/tests/new-story.test.sh`, `.claude/skills/story-authoring/reference/sections.md`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen once the
story leaves PLANNED; this section is not.

Pinned at PLANNED on 2026-12-26 against main at `cd03738`. A line is
shown without its trailing newline. A clause marked **[Q-1]** is written
for the recommended answer to a question returned to the user
(`## Notes`, Q-1, which lists what each other answer changes).

**C-1. What an entry is.** Block 3h of `scripts/check-boundaries.sh`
reads `section "$sfile" "Deferred verifications"`, as today. With HTML
comments removed the way the three predicates remove them (the whole
text, an unterminated comment taking the rest):

1. **An entry heading** is a line that matches
   `^ {0,3}(-[[:space:]]*)?\*\*DV-[0-9]+`: none to three spaces, an
   optional list dash, two asterisks, `DV-` and digits. A line indented
   by four spaces or more, or by a tab, is not a heading; four spaces is
   a result line.
2. **The ids a heading names** are every `DV-<digits>` between that
   `**` and the next `**` on the same line, or the end of the line when
   the bold runs on. `**DV-1. The defect put back.** Unlike DV-2, ...`
   names DV-1 only. `**DV-1 and DV-2, run at GATES:**` names both. A
   range is not expanded: `**DV-1..DV-3` names DV-1 and DV-3. A letter
   after the digits is not part of the id: `**DV-2b` is DV-2. `DV-1`
   and `DV-12` are different ids.
3. **An entry's text** is every line from a heading that names its id,
   the heading included, to the line before the next entry heading of
   any id, or the end of the section; and where several headings name
   the id, all of those runs, in file order. So a result pasted under
   `**DV-1, run at GATES:**` belongs to DV-1 wherever in the section it
   is.
4. **A result's own label is not a heading unless it begins `**DV-`.**
   `**Result, DV-1 (GATES):**` and `*Result, GATES: passed.*` are
   ordinary lines: the block below one belongs to whichever entry's
   text it sits in, whatever id the label names. Below DV-1's heading
   and above the next entry heading it is DV-1's, which is how
   HARNESS-166, 167 and 168 are written; below DV-2's heading it is
   DV-2's, and DV-1 is refused with a line that says where to paste.
5. **Lines above the first entry heading belong to no entry.** An
   owner, a block or the waiver word there counts for nothing once the
   section has an entry heading.
6. **The entries** are the distinct ids, in order of first heading;
   `<k>` is how many.
7. **Fences are not tracked.** A line inside a fence that matches 1 is
   a heading. That fails closed: a quoted heading either extends an
   entry that exists or makes one that is then asked for an owner and a
   result. Tracking fences would let one unclosed fence hide every
   later entry.
8. **No entry heading at all:** the section is judged whole, as today
   (C-3).

Each entry's text is put to the three predicates that exist,
`has_owner`, `has_pasted_output` and `has_waiver`, unchanged: the same
regular expressions, the same answer for the same text. This story
changes what they are given, not what they accept.

**[Q-1] An entry is owned by REVIEW** when its text, comments removed
and lowercased, matches
`(^|[^a-z])owner[^a-z]*:?[^a-z]*review([^a-z]|$)`: `has_owner`'s
expression with `review` as the only phase. `Owner: GATES, checked
again at REVIEW` does not match; an entry that declares both `Owner:
GATES` and `Owner: REVIEW` does. It is asked of an entry only, never of
a section with no entry heading.

What this does not catch, by design (Out of scope has each): a
paragraph after the last entry is that entry's text, so a budget
paragraph goes above the first entry; a block the PO indented inside an
entry at PLANNED is still that entry's result; the waiver word anywhere
in an entry waives it, `may be WAIVED if ...` included; a mention of
`DV-<n>` that is not a heading (mid-line, or at the start of a line
without `**`) is never an entry, so an entry headed `### DV-1` or
`*DV-1` is not judged by itself.

**C-2. The lines, when the section has at least one entry.** `<sid>` is
the story id, `<id>` an entry id such as `DV-2`, and `<BLOCK_RULE>` the
clause 3g and 3h share today, byte for byte (`BLOCK_RULE` in
`.claude/tests/boundaries.test.sh`, line 101). The third line is printed
through `note`, so it begins with two spaces:

    ok    ## Deferred verifications names the phase that owns each entry
    FAIL  story <sid>: ## Deferred verifications: <id> does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that entry, on or below a line that begins **<id>. An owner declared in another entry, or above the first entry, does not count: each entry is judged by itself.
      ## Deferred verifications: <id> is owned by REVIEW and has no result yet. That is not refused while the story is at REVIEW, where the result may need the open pull request; it is refused once the story is DONE. Paste the result below a line that begins **<id>, or write WAIVED with the reason in that entry, in the story's next commit.
    ok    ## Deferred verifications carries a result or a waiver for each of its <k> entries
    FAIL  story <sid>: ## Deferred verifications: <id> has no result and no waiver. What counts as a result is the shape, not the words: <BLOCK_RULE> Paste the output as such a block below a line that begins **<id> - what was mutated and what failed - or write WAIVED with the reason in that entry. A result or a waiver in another entry, or above the first entry, does not count: each entry is judged by itself.

The first `ok` line is today's text, unchanged, and is printed when
every entry declares an owner. Otherwise one owner `FAIL` per entry
that does not, in entry order, and no owner `ok`. Then the results, one
line per entry that has neither a block nor the waiver word, in entry
order: **[Q-1]** the note line where the entry is owned by REVIEW and
the story's `phase:`, as block 3b reads it, is `REVIEW`; the result
`FAIL` in every other case, `DONE` included. The second `ok` line is
printed only when every entry has a block or the waiver word, so never
beside a note or a result `FAIL`; it reads `for its 1 entry` in place
of `for each of its <k> entries` when `<k>` is 1. Owner lines come
before result lines, as the two checks do today. A `FAIL` goes through
`problem`, so the run exits 1, as today; a note does not change the
exit status.

The per-entry result `FAIL` does not contain the words today's
section-level one starts with (`## Deferred verifications has no
result`): it reads `## Deferred verifications: <id> has no result`.

**C-3. A section with no entry heading.** The four lines block 3h
prints today, for the same inputs, byte for byte: the owner `ok` or
the owner `FAIL` (line 628), then `carries its result`, `carries an
explicit waiver` or the `FAIL` on line 635 (`WANT_3H` in the suite,
line 106). The section-level `problem` call for "no result and no
waiver" keeps its words. Nothing is printed for an absent section or
one with no content. No note is ever printed here: a section with no
entry heading that names REVIEW as its owner is refused at REVIEW as
today.

**C-4. Callers and holders, checked against the tree at `cd03738` on
2026-12-26.** RED's handoff states it checked this list against the
tree.

- *The predicates.* `has_pasted_output` has one other caller, block 3g
  (line 595, `## Regressions` and `## Gate probes`); it is not changed
  and neither is 3g. `has_owner` and `has_waiver` are called from 3h
  only. `has_content` is not touched.
- *Holders of 3h's lines.* `.claude/tests/boundaries.test.sh` only: the
  `describe` at line 898 and the case at line 2040 to 2054 (a very
  large section). Every fixture there numbers its entries `1.` or uses
  none, so all of them take C-3 and none changes; that is AC-4's
  baseline. `.claude/tests/plan.test.sh`, line 456, pins `plan.sh`'s
  own sentence about the check, not a line the check prints.
  `docs/wiki/audits/enforcement-mutants-2-2026-09-13.md` quotes one
  line and is a record. No command, skill, agent file, `README.md`,
  `CLAUDE.md` or `rules.md` quotes a 3h line.
- *Texts that describe the check.* `rules.md` (line 142, "validates
  both sections and demands pasted output from either"; line 236, "does
  not count entries"), `procedure.md` (line 99) and
  `story-authoring/SKILL.md` (line 350), both "refuses a PR whose block
  names no phase, or that reaches REVIEW with neither a pasted result
  nor an explicit `WAIVED`", and `scripts/plan.sh` (line 340, "a result
  or a waiver in the section"). None is edited. **[Q-1]** The
  `procedure.md` and `SKILL.md` sentence stops being exact for one
  case, an entry owned by REVIEW; C-5's second sentence says so in the
  two places an author reads before writing an entry, and Out of scope
  says why the other two wait.
- *The template's other readers.* `scripts/new-story.sh` is named by
  eight suites and `sections.md` by two (`new-story`, `policy`); only
  `new-story.test.sh` reads the `## Deferred verifications` comment
  (line 148 to 154). No suite bounds the size of either file.
- *Line numbers another suite pins.* `.claude/tests/sigpipe.test.sh`,
  `DISCARDED` (line 577 to 579), holds
  `scripts/check-boundaries.sh:486`, `:525` and `:717`, and its comments
  (line 1130, 1177, 1205) name `:483`, `:560` and `:326`. Block 3h is
  line 603 to 637, so `:717` moves by whatever 3h grows; `:486` and
  `:525` move only if GREEN adds a helper above them. GREEN changes
  those numbers, and only those, in the commit that changes
  `check-boundaries.sh`: they are a fixture's addresses, not assertions
  about the script (HARNESS-162 and HARNESS-024 did the same; the path
  classifies as `harness`, so the lock allows it). `bash
  scripts/selftest.sh sigpipe` says whether they are right, in its "C-5
  freshness" assertion.
- *The guards over the script.* `check-sigpipe.sh` and
  `check-grep-count.sh` judge `check-boundaries.sh`. The splitter is one
  awk reading the section, or builtins; not a writer piped into a reader
  that exits early, which is the shape the header of `has_content`
  (line 60 to 74) records, and not a printing `grep -c` fallback
  (HARNESS-165's first count was one, and the `grep-count` suite caught
  it).
- *`scripts/phase.sh`.* `phase.sh set <id> DONE` reads nothing of the
  section, and this story does not change that (Notes, Q-1).

**C-5. The text the template and `sections.md` carry.** In
`scripts/new-story.sh`, inside the `## Deferred verifications` comment,
and in the `## Deferred verifications` part of
`.claude/skills/story-authoring/reference/sections.md`, wrapped to
each file's width, two sentences, the second **[Q-1]**:

    Head each entry with a line that begins **DV-<n> (or - **DV-<n>), and paste its result inside that entry, or below a later line that begins the same way. check-boundaries.sh judges each entry by itself: an owner, a result or a waiver under another entry's heading, or above the first one, counts for nothing.
    An entry owned by REVIEW may wait for the open pull request: it is noted, not refused, while the story is at REVIEW, and refused once the story is DONE.

RED pins each as `new-story.test.sh` pins the block rule today (line
148 to 154): the section's own text, runs of whitespace collapsed, then
the whole sentence as one needle. In the template both are inside the
HTML comment; `**DV-<n>` has no digit, so it is not an entry heading
there or anywhere.

**C-6. Oracle partition.** Every criterion is **mechanical**: pin each
line whole (`whole_line`, as `WANT_3H` is pinned), never a substring.
**Settled**, read out and not re-derived: `BLOCK_RULE`, the three
predicates' expressions, the heading expression in C-1, the REVIEW
expression, C-3's lines.

**C-7. Needles, exit status, and what passes on arrival.**

- *The `refused` helper (line 44) is tightened, and no new assertion
  leans on it.* Today it passes when its needle is anywhere in the
  output, an `ok` line included, and the exit status is non-zero for
  any reason; `story_on_branch` fixtures have no `## Gate results`, so
  they always exit 1 (HARNESS-165, DV-2: with `problem` turned into
  `ok` on line 635, "named, owned, and never run", line 961, stayed
  green). RED changes the helper so that the needle must be on one
  line of the output that begins `FAIL  `; its exit-status half and
  its call sites are not edited. Measured 2026-12-26 in a scratch
  clone of `cd03738` with the helper so changed: `boundaries: 751
  passed, 0 failed`, 12 m 57 s, so no existing assertion moves and the
  floor does not. It is a test corrected against code that exists, so
  RED earns it with one mutation, pasted in the handoff:
  `bash scripts/mutate.sh scripts/check-boundaries.sh 's/^    problem \("story \$sid: ## Deferred verifications has no result and no waiver\)/    ok \1/' -- bash scripts/selftest.sh boundaries`
  (line 635 and no other). "named, owned, and never run" **must** fail
  with it; on 2026-12-25 it did not. If it still passes, the helper is
  not tightened: say so and stop.
- *Needles.* `refused "..." "no result and no waiver"` matches the
  section-level line and the per-entry one alike, so AC-1, AC-2 and
  AC-6 compare the whole line (`whole_line`) and count the lines of
  this block that begin `FAIL  story T-1: ## Deferred verifications`
  (exactly one where one entry is refused). "No line names DV-1" is a
  count of 0 for `: DV-1 `, with the trailing space so that `DV-10` is
  not it.
- *Exit status.* "Exit status 1" means something only beside a twin
  that exits 0. For AC-1's first clause, AC-2's first clause and AC-6,
  the fixture is one that exits 0 when complete, asserted: a `spike`
  story, which needs no gate record (the fixture at line 1900 to 1908
  exits 0), or a feature with a record made by the real `gates.sh`
  (the suite's `gates_recorded`, line 1868). The refused one then
  exits 1 for this block's line and no other. The other clauses
  compare lines and counts only. AC-6's DONE fixture is
  `story_on_branch`'s third argument.
- *Pass on arrival, because the code exists:* AC-4's byte-for-byte
  cases (today's assertions, unedited) and its second-story clause.
  RED earns the second-story assertion with one mutation in RED, pasted
  in the handoff:
  `bash scripts/mutate.sh scripts/check-boundaries.sh 's|^sfile="docs/backlog/stories/\$sid\.md"|sfile="docs/backlog/stories/T-2.md"|' -- bash scripts/selftest.sh boundaries`
  (line 307, the only line that begins `sfile=`; `T-2` is whatever id
  RED gives the second story). With it the check reads the other
  story's section and the assertion **must** fail. One mutation for
  it and one for the helper, not one per assertion (`rules.md`,
  "Mutation work per story"); each is a run of the one suite, about
  13 minutes here.

**C-8. Floors and VERSION.** `.claude/tests/floors.conf` (line 42 and
56) and the copy in `.claude/tests/floors.test.sh` (line 144 and 158)
say `boundaries`
751 and `new-story` 80 today; RED raises both in both files to the
counts it measures, in the commit that adds the assertions, with the
comment `floors.conf` asks for. `.claude/harness/VERSION` is 189;
GREEN sets 190, with the date of that day. No other story is open, so
nothing else wants the number.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is the probe the law owes a story that changes a rule
over the tree, against a real line of it; it is owned here and
`## Gate probes` is omitted. The two mutations that earn what passes
on arrival (C-7) are RED's, in the handoff, and are not entries.
This paragraph is above the first entry on purpose (C-1, 5). The
section holds no fence and no line indented by four spaces until a
result is pasted, and each result goes inside its own entry: this
story's own PR is the first the new rule reads.

**DV-1. The defect put back.** With block 3h judging the section whole
again whatever it holds, AC-1's first assertion **must** fail: the
story with two entries and one result is no longer refused. RED cannot
run this: in RED that is what the script does. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh '<expression>' -- bash scripts/selftest.sh boundaries`.
The lines do not exist until GREEN writes them, so GATES writes the
expression: one that makes the test for "the section has an entry
heading" false and changes nothing else. `mutate.sh` exits 3 and runs
nothing when an expression changes nothing. Paste the failing
assertions and the restore line directly below this paragraph.

**DV-2. The rule, against a real story of this tree.** The fixtures
are sections I wrote. `docs/backlog/stories/HARNESS-164.md` is a real
DONE story with three entries, each with its own owner and its own
result under a `**DV-<n>, run ...` heading; its DV-2 is owned by
REVIEW. Two runs of the real script on the story branch, both with
`GITHUB_HEAD_REF=story/HARNESS-164-complete-story-starts-from-the-story-s-c`
in the environment so that it reads that story:
(a) the tree as it is: both `ok` lines of C-2, the second saying 3
entries, no note, and no `FAIL` line holding `## Deferred
verifications`;
(b) with DV-2's pasted result, and nothing else, taken out of the real
file: it **must** print C-2's result line naming `DV-2`, and name
neither `DV-1` nor `DV-3`.
Both runs exit 1, on a line that is not this block's: HARNESS-164's
gate record describes a tree that has since moved (block 3e; on main
on 2026-12-26 it is the run's only `FAIL`). So the evidence is the
lines, and the count of `FAIL` lines: one in (a), two in (b).
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-164.md '/^\*\*DV-2, run 2026-12-25 at REVIEW/,/^\*\*DV-3\. /{/^    /d}' -- env GITHUB_HEAD_REF=story/HARNESS-164-complete-story-starts-from-the-story-s-c bash scripts/check-boundaries.sh`.
Checked on 2026-12-26 on a stream, not on the file: the expression
removes 10 lines, all of them DV-2's indented result (between line 465
and line 491); the scratch splitter then reads DV-2 as owned by REVIEW
with no result, and DV-1 and DV-3 as complete; today's script prints
both section-level `ok` lines on the tree as it is, and its predicates
still read "owner yes, result yes" on the mutated text, because DV-1's
and DV-3's blocks remain. That is the defect, on a real story. RED
cannot run (b): there is no per-entry rule to refuse it. If (a) prints
a `FAIL` holding `## Deferred verifications`, the rule cannot read the
spelling this tree uses: stop and return it. **Owner: GATES.** Paste
(a)'s 3h lines and (b)'s output with the restore line directly below
this paragraph.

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

Planned by `bash scripts/plan.sh write HARNESS-175` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-26): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. A re-plan against main at `cd03738`, dispatched from `/complete-story HARNESS-175` with no story active; it wrote this file only. No override was stated in its brief.
## Out of scope

- **A block written at PLANNED inside an entry.** A command the PO
  indents by four spaces in DV-1 is still DV-1's result, with nothing
  run. This story stops it from being DV-2's. Telling a result from a
  planned command needs the section as it was when the story left
  PLANNED, which is a second behaviour (`## Notes`, Q-2).
- **What a block holds, and what the waiver word is.**
  `has_pasted_output` cannot tell output from prose in a fence, and
  `has_waiver` reads `may be WAIVED if ...` as a waiver (HARNESS-047's
  DV-2 said so from PLANNED on). Neither changes.
- **The three predicates.** Their expressions do not change.
- **Other headings.** `### DV-1`, `*DV-1` and a bare `DV-1:` are not
  entry headings. Twelve delivered stories label results that way; a
  story that does is told, by the refusal, where the result goes.
- **Text after the last entry.** It is that entry's. No rule ends an
  entry but the next heading.
- **A result kept in `## Gate probes` and pointed at.** The entry is
  then waived in writing, or the probe is not an entry: `rules.md`
  already says to choose which section owns it.
- **Stories on main.** None is read by the check and none is edited.
  The 25 the rule would refuse are a measurement, not work.
- **Counting entries against the budget.** `rules.md` says the check
  does not count them; it still does not.
- **[Q-1] Anything that runs the check on the commit that sets DONE.**
  That commit goes to main with no PR; on main the script says `no
  story claims branch 'main'; the story checks below did not run`, and
  `phase.sh set <id> DONE` reads nothing of the section. AC-6's DONE
  half is a rule in the script, read wherever a PR is opened from DONE
  or the script is pointed at the story; making `phase.sh` ask the
  same question is a second behaviour in a second script and its
  suite (`## Notes`, Q-1 and F-1).
- **[Q-1] `procedure.md`, line 99, and `story-authoring/SKILL.md`,
  line 350.** "Refuses a PR ... that reaches REVIEW with neither a
  pasted result nor an explicit `WAIVED`" stays exact for every entry
  but one owned by REVIEW. C-5 says the exception where an author
  writes the entry. Both sentences wait for F-1, which has to change
  the procedure's text anyway; `procedure.md`'s parts are under size
  bounds in `rules-trim.test.sh`, not measured for this line.
- **`rules.md`, `complete-story.md`.** What they say about the check
  stays true (C-4).
- **`scripts/plan.sh`.** Its line 340 says "(a result or a waiver in
  the section)", pinned by `plan.test.sh` line 456. It stays accurate
  enough: the result is in the section, in its own entry.
- **`refused`'s exit-status half.** C-7 tightens which line the needle
  must be on. A `story_on_branch` fixture still exits 1 for want of a
  gate record, so the helper's "and exited non-zero" is true of it
  whatever the script does (`## Notes`, F-2).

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

- Planned 2026-12-25 on the user's decision D-2 in HARNESS-165 ("go
  ahead, fix after"), against main at `19afabb` (release 185).
- Re-planned 2026-12-26 by a `lead-po` dispatch on the PLANNED row,
  against main at `cd03738` (release 189), with no story active.
  HARNESS-165, 166, 168 and 167 merged in between. The story was still
  at PLANNED, so the criteria changed without an `## Amendments` entry;
  each change is listed below.
- **`depends_on` is empty.** Every story this one collided with is
  DONE, and it is the only story not DONE, so `VERSION` and the floors
  files are its own.
- **Six criteria.** AC-6 is the old fifth clause of AC-1 made a
  criterion, and with it `bash scripts/plan.sh HARNESS-175` recommends
  `/advance-story` ("6 or more") where it said `/complete-story`. The
  work is one block of one script and one sentence in two texts, still
  one cycle; which command drives it is the orchestrator's to settle.

**What the re-plan found (2026-12-26).**

1. *The two files the story is about did not move.*
   `scripts/check-boundaries.sh` and `.claude/tests/boundaries.test.sh`
   are byte for byte what they were at `19afabb`; every line number of
   theirs holds. What moved: `VERSION` 185 to 189, three addresses in
   `sigpipe.test.sh`'s `DISCARDED` that are not this script's, and
   eight floors that are not this story's. `boundaries` is still 751
   and `new-story` 80.
2. *DV-2's run (a) no longer exits 0.* With `GITHUB_HEAD_REF` set to
   HARNESS-164's branch the real script prints one `FAIL` on main
   today, block 3e: that story's gate record is for a tree that has
   moved. Block 3h's two lines are unchanged. DV-2 now says the
   evidence is the lines and the `FAIL` count, not the exit status.
3. *Q-1's recommendation does not survive release 189.* See Q-1.
4. *The `refused` helper.* HARNESS-165's DV-2 found it passes on an
   `ok` line and left it to this story. Tightened in a scratch clone,
   the suite stays 751 of 751, so it is in C-7 with the mutation that
   earns it.
5. *An exit status beside a fixture that always exits 1 says nothing.*
   The first plan's "exit status 1" would have been true of every
   `story_on_branch` fixture, refused or not. The preamble and C-7 now
   ask for a twin that exits 0.
6. *How results are labelled since.* HARNESS-166, 167 and 168 put the
   result under a line that is not a heading, inside the entry. C-1,
   4 says what the rule makes of that, and AC-3 has both spellings.

**Criteria changed at this re-plan (before / after).**

- Preamble. Before: the story is at REVIEW; "Refused" is the line and
  exit status 1. After: at REVIEW unless the criterion says DONE;
  exit status 1 from a story that exits 0 once completed; "nothing is
  refused" defined.
- AC-1. Before: five clauses, the fifth "Given DV-2 declaring
  `Owner: REVIEW` and holding no result, then DV-2 is refused the same
  way". After: four; the fifth is AC-6, with the other answer.
- AC-3. Added: a result under a line that is not an entry heading
  (`**Result, DV-1 (GATES):**`, `*Result, GATES: passed.*`), and the
  control that moves it under DV-2's heading.
- AC-4. Before: "a second story file in the tree, DONE, whose section
  would be refused under AC-1, and a branch that is not its own, then
  no line names it". After: "then nothing is refused". No line the
  check prints carries another story's id whatever it reads, so the
  old wording could not fail.
- AC-5. Removed the third clause, "block 3h prints nothing [for the
  generated story]: the example heading in the comment is not an
  entry". `**DV-<n>` has no digit, so it is not a heading in or out of
  a comment, and the clause could not fail for the reason it gave.
  AC-3's HTML-comment case holds what it was reaching for. "C-5's
  sentence" is now "C-5's text".
- AC-6. New (Q-1).

**What was measured at this re-plan, and how.** All of it in a scratch
directory outside the repository; nothing in the tree was written but
this file, no gate and no self-test was run in it.

- A splitter for C-1 in gawk, with the three predicates' expressions
  and the REVIEW one, over the section of all 175 story files (the
  numbers in Context), and over each REVIEW-naming story's file at
  each of its commits (`git show`).
- The real script, read-only, on main, with and without
  `GITHUB_HEAD_REF` set to HARNESS-164's branch.
- A clone of `cd03738`: the real script on main (`no story claims
  branch 'main'; the story checks below did not run`, exit 0); on a
  branch named as HARNESS-167's `branch:` says, where the story is
  DONE (`ok    story HARNESS-167 is in DONE`, and block 3h's two
  section-level `ok` lines, exit 0); and the same with DV-2's result
  taken out of that story's file (the same two `ok` lines, exit 0:
  today's defect at DONE, on the story whose REVIEW entry it is).
- In that clone, `bash scripts/selftest.sh boundaries` with the
  `refused` helper tightened as C-7 says: 751 passed, 0 failed.
- DV-2's expression and both of C-7's, each on a stream: 10 lines, one
  line (307) and one line (635).
- **The scratch splitter is not the implementation.** It used gawk
  arrays; the script stays in the awk CI has (mawk) and bash. GREEN
  writes its own from C-1.
- **The numbers are a snapshot.** Nothing asserts them; a suite that
  counted the real backlog would go stale with the next story.

**This story's own GATES → REVIEW.** `bash scripts/selftest-needed.sh
--where` answers `selftest-where: ci` on main today (exit 1), and this
story's diff touches neither the workflow nor `git-bash.conf`, so
expect `ci`: no local self-test, and the `selftest-windows` result
line goes in this section, uncommitted until the REVIEW → DONE commit.
That line is a note, not an entry, so block 3h does not read it.
DV-1 and DV-2 are GATES-owned and run locally whatever `--where` says:
one suite and one script, neither of which queues. This story's PR is
also the first the new rule reads, in step 5 and in the `boundaries`
job: both entries need their own result inside their own entry by
then.

**Questions returned to the user (2026-12-26).** The criteria and the
Contract are written for the recommended answer to each. Record the
answers here before the story leaves PLANNED.

- **Q-1 (open). An entry owned by REVIEW that has no result when the
  PR opens.** Such an entry usually needs the open PR: it watches a
  check on it, or a first real use. Since release 189 the procedure
  says its result stays uncommitted until the story's next commit,
  and step 5 says `check-boundaries.sh` is clean before the push.
  (i) Refuse it, like any other entry. Step 5 then cannot be clean for
  such a story; the PR opens with `boundaries` red, and goes green
  only on a second, docs-only commit that pastes the result, which
  moves the head and starts `gates` (about 2.5 minutes) and
  `selftest-windows` (7 to 20) again, the loop HARNESS-167's PO-6
  exists to avoid. Six of the seven stories with such an entry would
  have been refused at step 5.
  (ii) Let it pass while the story is at REVIEW, with a note line that
  names it, and refuse it once the story is DONE. The PR opens clean
  and says what is still to run. Recommended.
  (iii) As (ii), with no refusal at DONE.
  **What enforces (ii).** At REVIEW, nothing but the note line and the
  procedure, as today. At DONE the refusal is real in the script and
  tested, but nothing in this repository runs the script on that
  commit: it goes to main with no PR, `boundaries.yml` runs on
  `pull_request` only, on main the script stops at `no story claims
  branch 'main'`, and `phase.sh set <id> DONE` reads nothing of the
  section (all four read or run, above). It fires where a PR is opened
  from DONE, and when the script
  is pointed at the story, as DV-2 does. So (ii) differs from (iii) by
  one `case` and two fixtures today, and by having the rule ready for
  F-1.
  **Why (ii).** (i) makes a clean PR impossible for a shape four
  delivered stories needed and the procedure now prescribes, and
  teaches the orchestrator to push past a red step 5. (iii) writes
  "REVIEW entries are never checked" into the script. (ii) costs
  almost nothing more than (iii) and is honest about its limit.
  **Clauses that hang on it:** AC-6; C-1's REVIEW paragraph; C-2's
  note line and the sentence marked [Q-1]; the last sentence of C-3;
  C-4's [Q-1] sentence and its `phase.sh` bullet; C-5's second
  sentence; "the REVIEW expression" in C-6; AC-6's fixtures in C-7;
  "no note" in DV-2 (a); the two [Q-1] items of Out of scope; the last
  sentence of "After" in Context.
  **Under (i):** AC-6 reads "Given a complete DV-1, and a DV-2 that
  declares `Owner: REVIEW` and holds no result and no waiver, then
  DV-2 is refused with C-2's result line, at REVIEW and at DONE: the
  owning phase is not an exemption. *Control:* today both print
  `carries its result`." Delete every other clause in the list above;
  C-2's results rule becomes "the result `FAIL` for each such entry".
  DV-2 stands.
  **Under (iii):** AC-6 loses "when the same story is at DONE ... no
  note is printed" and gains "at DONE, the same lines as at REVIEW";
  C-2's note is printed at REVIEW and DONE and loses "; it is refused
  once the story is DONE"; C-5's second sentence ends at "noted, not
  refused."; the first [Q-1] item of Out of scope goes. DV-2 (b) must
  then take out a GATES-owned result, since HARNESS-164's DV-2 would
  only be noted: the expression becomes
  `'/^\*\*DV-3, run 2026-12-25 at GATES/,/^## /{/^    /d}'` (4 lines on
  a stream, DV-3 then without a result) and (b) names `DV-3`.
- **Q-2 (open). A planned command read as a result.** Out of scope,
  first item. Per entry, a block indented at PLANNED still discharges
  its own entry. Measured 2026-12-26 over every story's last PLANNED
  commit: twelve stories held a block inside an entry then (HARNESS-033,
  034, 037, 038, 052, 053, 108, 133, 135, 136, 137, 151; 21 entries),
  none since HARNESS-151, and every one of the 21 entries gained block
  lines afterwards. So a planned block has not been seen to stand in
  for a result that was never pasted. Recommended: leave it out; a
  later story would compare the entry with the section as last
  committed at PLANNED, as the criteria check does.

**The answers (2026-12-26).**

- **Q-1: (ii), by the user** ("Allow, with a note"). Every clause marked [Q-1] stands as written; the texts for (i) and (iii) above are not used.
- **F-1: yes, a story of its own, by the user** ("Yes, separate story"): `phase.sh set <id> DONE` refuses a missing result. It is planned once this story has landed, because it needs the splitter built here; it is not part of this one.
- **Q-2: left out of scope, a PO decision by the orchestrator** on the measurement above (no planned block has been seen to stand in for a missing result); reported to the user, who can overrule it. F-2 stays a note.
- `/complete-story` drives it, as the user typed it after `plan.sh` had recommended it; the sixth criterion is a clause split off AC-1, not more work.

**Follow-ups proposed, not created (this dispatch writes one file).**

- **F-1, only under Q-1 (ii).** `phase.sh set <id> DONE` refuses a
  story whose entry has neither a result nor a waiver, `--force`
  aside, and `procedure.md` line 99 and `SKILL.md` line 350 say what
  happens to an entry owned by REVIEW. It needs the splitter where
  `phase.sh` can call it, the `phase` suite, and the procedure's size
  bounds read first. A story of its own: a second behaviour in a
  second script.
- **F-2.** `refused`'s exit-status half is still satisfied by any
  `story_on_branch` fixture, which exits 1 for want of a gate record.
  Giving those fixtures a record changes what many call sites
  exit with; not measured.
