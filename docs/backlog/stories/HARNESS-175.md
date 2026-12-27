---
id: HARNESS-175
title: check-boundaries judges each deferred verification, not the section as a whole
slug: check-boundaries-judges-each-deferred-ve
epic: 
type: fix
status: done
phase: DONE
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
reads `section "$sfile" "Deferred verifications"`, as today. Closed HTML
comments are removed first, from the whole section, as the three
predicates remove them. An opener with no closer after it is ordinary
text here and hides no later entry. (*Amended in RED's return, R-2: it
used to take the rest of the section, entries included.*) The predicates
are unchanged and still stop at it, so within its own entry it hides
what follows from them; that fails closed. Then:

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
7. **A line inside a closed fence is content.** It starts no entry and
   ends none, whatever it looks like: it is text of the entry the fence
   is in, as is what follows the fence, and an id it quotes gets no
   owner, block or waiver from any of it. (*Amended in RED's return,
   R-1: fences were untracked, which failed open.*)
   - *Opener:* outside a fence, a line `has_pasted_output` calls a
     fence, `^[[:space:]]*(```|~~~)`. Any indentation counts, and
     anything may follow the run of characters.
   - *Closer:* a later line that is, after any blanks, a run of the same
     character at least as long as the opener's, and then nothing but
     `[[:space:]]`. That class and not `[ \t]`: a CRLF file's closer
     ends in a carriage return. A run of the other character, or a
     shorter one, is content, with words after it or not.
   - *Refused:* a fence still open at the end of the section, or a run
     that would close one but has words after it (it opens another, so
     the first was never closed). Where any line of the section matches
     1's expression, inside a fence or not, that is C-2's fence line and
     no entry is judged. A `## ` line inside a fence ends the section
     (`section` does not track fences), so it is refused this way too.
8. **No entry heading at all:** the section is judged whole, as today
   (C-3). That includes one whose only heading-shaped lines are inside
   closed fences (R-1).

Each entry's text is put to the three predicates that exist,
`has_owner`, `has_pasted_output` and `has_waiver`, unchanged: the same
regular expressions, the same answer for the same text. This story
changes what they are given, not what they accept.

**[Q-1] An entry is owned by REVIEW** when its text, comments removed
as the predicates remove them (*R-2: an opener with no closer can now be
in it, and cuts it there*) and lowercased, matches
`(^|[^a-z])owner[^a-z]*:?[^a-z]*review([^a-z]|$)`: `has_owner`'s
expression with `review` as the only phase. `Owner: GATES, checked
again at REVIEW` does not match; an entry that declares both `Owner:
GATES` and `Owner: REVIEW` does. It is asked of an entry only, never of
a section with no entry heading.

Declared limits (R-1, R-2). Two fences that are both never closed, the
second a bare run of the same character, pair up and hide a heading
between them; only the count says so. A line of three backticks that
ends its own code on the same line is an opener, as it is to
`has_pasted_output`. A comment opener quoted in one entry pairs with any
closer below it, a real comment's included, and takes the lines between,
entries too.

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
through `note`, so it begins with two spaces. The fence line, first, was
added in RED's return (R-1); it is printed alone:

    FAIL  story <sid>: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line is cannot be told and no entry was judged. A fence is opened by a line that begins, indented or not, with three or more backticks or tildes, and closed by a later line of nothing but the same character, at least as many of them. A line that begins '## ' ends the section, inside a fence too: put a space in front of a pasted one. Close the fence; where the pasted text has fence lines of its own, put it in a longer fence.

The others, where every fence is closed:

    ok    ## Deferred verifications names the phase that owns each entry
    FAIL  story <sid>: ## Deferred verifications: <id> does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that entry, on or below a line that begins **<id>. An owner declared in another entry, or above the first entry, does not count: each entry is judged by itself.
      ## Deferred verifications: <id> is owned by REVIEW and has no result yet. That is not refused while the story is at REVIEW, where the result may need the open pull request; it is refused once the story is DONE. Paste the result below a line that begins **<id>, or write WAIVED with the reason in that entry, in the story's next commit.
    ok    ## Deferred verifications carries a result or a waiver for each of its <k> entries
    FAIL  story <sid>: ## Deferred verifications: <id> has no result and no waiver. What counts as a result is the shape, not the words: <BLOCK_RULE> Paste the output as such a block below a line that begins **<id> - what was mutated and what failed - or write WAIVED with the reason in that entry. A result or a waiver in another entry, or above the first entry, does not count: each entry is judged by itself.

Where a fence is refused (C-1, 7), the fence line is the only line
of this block: no `ok`, no note and no other `FAIL`, because which entry
a line belongs to is not known. It goes through `problem`. In every other
case:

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

C-3 did not move in RED's return: an unterminated comment opener still
takes the rest of a section judged whole, and a fence never closed there
is still a result.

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

    Head each entry with a line that begins `**DV-<n>` (or `- **DV-<n>`), and paste its result inside that entry, or below a later line that begins the same way. check-boundaries.sh judges each entry by itself: an owner, a result or a waiver under another entry's heading, or above the first one, counts for nothing.
    An entry owned by REVIEW may wait for the open pull request: it is noted, not refused, while the story is at REVIEW, and refused once the story is DONE.

*Amended in RED's return, R-3: the two heading spellings are in
backticks, in both places, so the text stays the same in both. Without
them Markdown reads `<n>` as a tag and drops it.*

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

**Result, DV-1 (GATES, 2026-12-26, on the code after the return to RED):**
AC-1's first assertion is red, as predicted. 27 fail in all: the 21 of the
first RED and six of R-1's and R-2's. (Before the return: 21 of 788.)
Restored byte for byte.

    bash scripts/mutate.sh scripts/check-boundaries.sh 's/^if \[ -n "\$dv_ids" \]; then$/if false; then/' -- bash scripts/selftest.sh boundaries
    FAIL AC-1: DV-1's result does not discharge DV-2, and DV-2 alone is refused
    FAIL AC-1: and that is what fails the run
    FAIL AC-1: DV-1's waiver does not waive DV-2, and DV-2 alone is refused
    FAIL AC-2: DV-1's owner does not own DV-2, and DV-2 alone is refused
    FAIL AC-3 (R-1): a heading quoted inside a closed fence heads nothing: ten entries, nothing refused
    FAIL AC-6: at DONE the same entry is refused, and nothing is noted
    boundaries: 776 passed, 27 failed
    === mutate: command exited 1; restored (verified byte-for-byte) ===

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

**Result, DV-2 (GATES, 2026-12-26; both run again on the code after the
return to RED, with the same lines):** as predicted. Both runs
exit 1 on
HARNESS-164's stale gate record, so the evidence is the lines: one `FAIL`
in (a), two in (b). (a), block 3h's lines, no note:

    ok    ## Deferred verifications names the phase that owns each entry
    ok    ## Deferred verifications carries a result or a waiver for each of its 3 entries

(b), 10 lines taken out of the real file (474 to 478 and 482 to 486), all
of DV-2's result; neither DV-1 nor DV-3 is named. Restored byte for byte.

    ok    ## Deferred verifications names the phase that owns each entry
    FAIL  story HARNESS-164: ## Deferred verifications: DV-2 has no result and no waiver. What counts as a result is the shape, not the words: a line beginning with three backticks or three tildes (a fence), or a line indented by exactly four spaces - a tab does not count, nor does inline code in backticks, nor anything inside an HTML comment. Paste the output as such a block below a line that begins **DV-2 - what was mutated and what failed - or write WAIVED with the reason in that entry. A result or a waiver in another entry, or above the first entry, does not count: each entry is judged by itself.
    === mutate: command exited 1; restored (verified byte-for-byte) ===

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
- RED (2026-12-26): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. No override was stated in its brief.
- GREEN (2026-12-26): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. No override was stated in its brief.
- DIFF-REVIEW, round 1 (2026-12-26): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. `Verdict: fix 1 first.`, three findings, all RED.
- RED, the return for R-1 to R-3 (2026-12-26): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. No override.
- GREEN, after the return (2026-12-26): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. No override.
- DIFF-REVIEW, round 2 (2026-12-26): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. `Verdict: Ship.`, one Should-fix, RED.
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

All tests are at the level of the script: a two-branch fixture repository,
the real `check-boundaries.sh`, its printed lines and exit status. The two
suites are `boundaries` (AC-1 to AC-4, AC-6) and `new-story` (AC-5).

`dv_says` compares every output line that holds `## Deferred
verifications`, in order, with the lines given. That is `whole_line` and
the count of this block's lines in one assertion: a missing line, an extra
one, a wrong id or a wrong order all fail it. `dv_exit` compares the exit
status and lists any `FAIL` line of another block; it is used only where a
twin exits 0. Fixtures are `spike` stories, which need no gate record.

| AC | Tests | On arrival |
|---|---|---|
| AC-1 | DV-1's block and DV-2 without (exit 1, twin exit 0); DV-1's waiver; block and waiver word above the first heading; four-space command in DV-1; a megabyte inside DV-1 | fail |
| AC-2 | owner in DV-1 only (exit 1, same twin); one owner line above three entries headed 2, 12, 1 (entry order, DV-1 against DV-12) | fail |
| AC-3 | two plain entries; ten entries in one section covering every heading shape and result position, then two controls that take the results from five entries each, one of them moving DV-5's labelled block under DV-6; what is not a heading, in one section (count 1), and its control | fail |
| AC-4 | today's four outcomes, whole, added after the four existing runs; no entry heading, owned by REVIEW, at REVIEW; a section holding only a comment with a heading in it; a second story, DONE, with an unrun entry | pass |
| AC-5 | C-5's two texts, each one needle, whitespace collapsed, in a generated story and in `sections.md` | fail |
| AC-6 | DV-2 owned by REVIEW without a result at REVIEW (note, exit 0) and at DONE (refused, exit 1); with its result at both; a control of four entries: REVIEW, GATES "checked again at REVIEW", both owners, none | fail |
| Return, R-1 | ten entries, the odd ones quoting the even in closed fences, complete and with five results and an owner taken away; a heading only inside a fence; four fences never closed; one with no heading | fail but for two (Handoff, last part) |
| Return, R-2 | four entries, two comment openers never closed, complete and with three results and an owner taken away | fail but for the exit 0 |
| Return, R-3 | C-5's first needle, with backticks, in both places | fail |

The `refused` helper is tightened (C-7): its needle must be on a line that
begins `FAIL  `. CRLF is covered at one point only: a fence's closer that ends in
a carriage return (R-1).

## Handoff: RED -> GREEN

**This is the first RED's handoff, already built; what GREEN has to do now is
in the last part, "Return to RED (R-1 to R-3)".**

**State.** Only tests, floors and this story changed. 41 assertions are new
(37 in `boundaries`, 4 in `new-story`); 25 fail, 16 pass on arrival. No
existing assertion's text changed. No Contract block was amended: every
mechanism C-1 to C-8 names held when tried. RED ran as Opus 5.6
(`claude-opus-5-6`), no override.

**Files.** `.claude/tests/boundaries.test.sh`,
`.claude/tests/new-story.test.sh`, `.claude/tests/floors.conf` and
`.claude/tests/floors.test.sh` (`boundaries` 751 to 788, `new-story` 80 to
84).

**Commands.** The gates here are unconfigured, so the suites are the test
command:

    bash scripts/selftest.sh boundaries new-story floors
    bash scripts/selftest.sh sigpipe grep-count shipped-docs

**The failures.** Titles from the attested log, `boundaries` first, then
`new-story`; each title begins with its criterion.

    FAIL AC-3: two entries headed **DV-<n>, each with its own owner and result, are counted and nothing is refused
    FAIL AC-1: DV-1's result does not discharge DV-2, and DV-2 alone is refused
    FAIL AC-1: and that is what fails the run
    FAIL AC-1: DV-1's waiver does not waive DV-2, and DV-2 alone is refused
    FAIL AC-1: a block, and the waiver word, above the first entry heading are no entry's: both are refused
    FAIL AC-1: a command indented by four spaces in DV-1 is not DV-2's result
    FAIL AC-2: DV-1's owner does not own DV-2, and DV-2 alone is refused
    FAIL AC-2: and that is what fails the run
    FAIL AC-2: an owner above the first entry heading owns none of the three, each refused in the order they are headed
    FAIL AC-3: every heading shape and every place a result may sit: ten entries, nothing refused
    FAIL AC-3: control: with no block under the later heading, the one-space heading, or the heading of two ids, and DV-5's labelled block below DV-6, those five are refused and no other
    FAIL AC-3: control: with the list item's, the three-space heading's, the unlabelled, the waived and DV-12's taken away, those five are refused and no other
    FAIL AC-3: a mention, a comment, a second bold, a # heading, one asterisk, a tab and four spaces are not entry headings: the count is 1
    FAIL AC-3: control: the same section without DV-1's result is refused naming DV-1 and no other
    FAIL AC-6: at REVIEW, an entry owned by REVIEW with no result is noted, not refused, and the results are not called complete
    FAIL AC-6: at DONE the same entry is refused, and nothing is noted
    FAIL AC-6: and that is what fails the run at DONE
    FAIL AC-6: at REVIEW the same entry with its own result is complete, with no note
    FAIL AC-6: at DONE the same entry with its own result is complete, with no note
    FAIL AC-6: control: only an entry that declares Owner: REVIEW waits; one owned by GATES, or by nobody, is refused at REVIEW
    FAIL HARNESS-175 AC-1: a megabyte into DV-1 its result is still found, and DV-2 after it is still refused
    FAIL HARNESS-175 AC-5: a new story's comment says how to head an entry and where its result goes
    FAIL HARNESS-175 AC-5: a new story's comment says an entry owned by REVIEW may wait for the pull request
    FAIL HARNESS-175 AC-5: story-authoring's sections.md says how to head an entry and where its result goes
    FAIL HARNESS-175 AC-5: story-authoring's sections.md says an entry owned by REVIEW may wait for the pull request
    boundaries: 767 passed, 21 failed
    floors: 9 passed, 0 failed
    new-story: 80 passed, 4 failed

The first refusal (the log's second case), whole, with its exit status:

    FAIL AC-1: DV-1's result does not discharge DV-2, and DV-2 alone is refused
         expected: ok    ## Deferred verifications names the phase that owns each entry
         FAIL  story T-1: ## Deferred verifications: DV-2 has no result and no waiver. What counts as a result is the shape, not the words: a line beginning with three backticks or three tildes (a fence), or a line indented by exactly four spaces - a tab does not count, nor does inline code in backticks, nor anything inside an HTML comment. Paste the output as such a block below a line that begins **DV-2 - what was mutated and what failed - or write WAIVED with the reason in that entry. A result or a waiver in another entry, or above the first entry, does not count: each entry is judged by itself.
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries its result
    FAIL AC-1: and that is what fails the run
         expected: exit 1; other FAIL lines: none
         actual:   exit 0; other FAIL lines: none

**Why this is the right failure.** In each red case the actual lines are
today's section-level answer (`carries its result`, `carries an explicit
waiver`, or the whole-section `FAIL`) beside the per-entry lines of C-2.
None is an error, a timeout or a fixture that did not build: the twins that
are complete exit 0 today as well. The four AC-5 cases print the section
they read, without the two texts.

**Closing runs**, one after another on one tree, after the last edit:

    bash scripts/selftest.sh boundaries new-story floors
    exit 1    last: 2 of 3 harness suite(s) FAILED.    .claude/state/attest-logs/20261227T040119Z.102324.log
    bash scripts/selftest.sh sigpipe grep-count shipped-docs
    exit 0    last: 3 harness suite(s) passed.    .claude/state/attest-logs/20261227T041504Z.154733.log
    bash scripts/gates.sh --fast
    exit 0    last: All required gates passed (0 ran, 5 unconfigured, 0 known).    .claude/state/attest-logs/20261227T041801Z.167367.log

The third proves nothing about the tests: no gate has a command here.

**What passed on arrival (16), and what earns it.**

- *AC-4, ten:* the four whole outcomes; a section with no entry heading,
  owned by REVIEW (lines, exit 1); a comment-only section (lines, exit 0);
  the second story (lines, exit 0). Mutation 1 earns the owner-and-no-result
  outcome and the no-heading section, mutation 2 the second story. The
  comment-only pair failed on the clone when comments were not removed
  before splitting. The other three outcomes have no mutation of their own:
  they are C-7's baseline.
- *Six are exit-status halves,* all exit 0: the complete twin, the ten
  shapes, the mentions, the REVIEW note, and the entry with its result at
  REVIEW and at DONE. They mean something only beside the refusals.

*Mutation 1, the `refused` helper (C-7).* `problem` made `ok` on line 635.
"named, owned, and never run" fails with it, so the helper is tightened.
`boundaries: 757 passed, 31 failed`: the 21 of RED and these ten:

    FAIL named, owned, and never run
         expected a FAIL line saying: no result and no waiver
    FAIL HARNESS-175 AC-4: an owner and no result: byte for byte
    FAIL AC-2: a result reported in prose with inline backticks is refused
    FAIL AC-2: the 3h refusal is exactly the line the contract gives, naming what counts
    FAIL AC-3 (d): output quoted in inline backticks within prose is refused
    FAIL AC-3 (d): and the refusal is AC-2's whole line
    FAIL HARNESS-062 AC-3: 'unwaived' is not a waiver, so the entry has no result and no waiver
    FAIL HARNESS-062 AC-3: and the refusal is the whole 3h line
    FAIL AC-4: a section with no entry heading is judged whole and refused at REVIEW, whoever owns it
    FAIL AC-4: and that is what fails the run
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_check-boundaries.sh.20261227T034143Z.29654.bak) ===

*Mutation 2, the second story (C-7).* Line 307 made to read `T-2.md`.
`boundaries: 255 passed, 533 failed`: most of the suite has no T-2, so the
count says little; the two that matter:

    FAIL AC-4: another story's entry with no result refuses nothing on this branch
         expected: 
         actual:   FAIL  story T-1: ## Deferred verifications has no result and no waiver. The phase that owned it has passed [cut]
    FAIL AC-4: and this story still merges
         expected: exit 0; other FAIL lines: none
         actual:   exit 1; other FAIL lines: none
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_check-boundaries.sh.20261227T035522Z.81931.bak) ===

**DV-1 and DV-2 are declined.** Both are GATES'. RED did not run either:
there is no per-entry rule in this tree to break or to refuse with.

**Control values for GREEN to confirm.** Measured on a scratch clone with a
prototype of C-1 to C-5, which is evidence about the tests, not about
GREEN's code.

| Control | Expected | Measured on the clone |
|---|---|---|
| `boundaries` whole | 788 passed, 0 failed | 788 passed, 0 failed |
| `new-story` whole | 84 passed, 0 failed | 84 passed, 0 failed |
| complete twin of AC-1 and AC-2 | exit 0, 2 entries | the same |
| shapes, tags 1 3 5 8 dropped | DV-1, 3, 5, 8, 9 refused, no other | the same |
| shapes, tags 2 4 6 7 12 dropped | DV-2, 4, 6, 7, 12 refused, no other | the same |
| mentions | 1 entry; DV-1 refused without its result | the same |
| four owners at REVIEW | notes for DV-2 and DV-4, `FAIL` for DV-1 and DV-3 | the same |

Wrong splitters tried on the clone, against the 33 assertions of the new
describe and the megabyte case: ids matched by prefix (DV-1 in DV-12), 1
fails; a tab accepted before a heading, 4; comments not removed before
splitting, 5; ids read from the whole line, not the bold, 2; only the first
id of a heading, 3. DV-2's two runs were also tried there: (a) 3 entries, no
`FAIL` from this block; (b) `DV-2` refused and no other. GATES still owes
both.

**What the tests pin.** The output lines of C-2 and C-3 whole, their order
and number, and exit status where a twin exits 0; C-5's two texts, words and
punctuation, wrapping free (R-3 put its two heading spellings in
backticks). **Not pinned:** how the splitter is written, any function name, where
C-5's texts sit in their sections, whether a REVIEW-owned entry is noted at a
phase other than REVIEW or DONE (C-2 says refused; such a PR is refused by 3b
anyway), and CRLF.

**Traps.**

- *mawk (CI's awk).* C-1's ` {0,3}` is an interval expression and older mawk
  reads it literally: write ` ? ? ?`. No mawk here; the prototype passed
  under `gawk --traditional`, which has no intervals.
- *Comments first.* Remove closed ones from the whole section before splitting: one
  that spans lines hides a heading. (An unclosed one no longer does: R-2.)
- *Size.* An entry can hold 1.5 MiB (the case beside the one at line 2040):
  not in an argument, an awk `-v` or the environment, and not on a
  here-string (65,536 to 65,566 bytes hang Cygwin bash, HARNESS-089).
- *sigpipe.* No writer piped into an awk that exits at its first match, and
  no printing `grep -c` fallback.
- *`DISCARDED`.* `sigpipe.test.sh` lines 577 to 579 hold
  `check-boundaries.sh:486`, `:525`, `:781` (`:717` before GREEN), and comments at 1130, 1177 and
  1205 hold `:483`, `:560`, `:326`. GREEN moves them with the script; a
  helper beside the predicates moves all six.
- *Waiver word.* An entry headed `**DV-7. Waived.**` is waived by its own
  heading. One of my fixtures did that before I reworded it.

**C-4 checked against this tree:** the callers of the three predicates, the
holders of 3h's lines, the texts that describe the check, the readers of the
template and `sections.md`, and the pinned line numbers are as listed.
Missing from it, none needing an edit: `sigpipe.test.sh` line 210 is a fixture
function that shares the name `has_pasted_output`, and
`.claude/tests/fixtures/boundaries/HARNESS-089.md` quotes old `DISCARDED`
addresses as story text. C-4's `boundaries.test.sh` line numbers are now
stale: this commit added lines above and between them.

### Return to RED (R-1 to R-3)

**State.** The rest of 3h stands; what is owed is small. Written by Opus 5.6
(`claude-opus-5-6`), no override. Files: the four test files of the first RED
and this story. Contract amended in place: C-1 (before 1, items 7 and 8, how an
entry is owned by REVIEW, declared limits), C-2 (the fence line), C-3 (a
sentence: nothing moved), C-5 (backticks). No criterion changed.

**What to build.** In 3h's splitter: fences tracked as C-1, 7 says, and an
unclosed comment opener left as text. In `owned_by_review`: stop at an
unclosed opener. C-2's fence line. C-5's backticks in `scripts/new-story.sh`
and `sections.md`.

**Command and counts.** 15 assertions are new in `boundaries` (788 to 803);
none in `new-story` (84), whose one changed needle is asked twice.

    bash scripts/selftest.sh boundaries new-story floors

    boundaries: 791 passed, 12 failed
    new-story: 82 passed, 2 failed
    floors: 9 passed, 0 failed

The 14 failures are pasted under R-1, R-2 and R-3. Passing on arrival, three:
the exit-status halves "that is what fails the run" of the five R-1 refusals
and "that run is clean" of R-2, and the control with no heading.

**Closing runs**, one after another on one tree, after the last edit to a test:

    bash scripts/selftest.sh boundaries new-story floors
    exit 1    last: 2 of 3 harness suite(s) FAILED.    .claude/state/attest-logs/20261227T055351Z.1824.log
    bash scripts/selftest.sh sigpipe grep-count shipped-docs
    exit 0    last: 3 harness suite(s) passed.    .claude/state/attest-logs/20261227T060816Z.355.log
    bash scripts/gates.sh --fast
    exit 0    last: All required gates passed (0 ran, 5 unconfigured, 0 known).    .claude/state/attest-logs/20261227T061114Z.13143.log

The third proves nothing about the tests: no gate has a command here.

**The claim behind R-1's rule, checked.** The review's narrower fix was built
on a clone. It refuses the review's own case and still exits 0 for four others;
R-1 lists them. So a closed fence is content whole.

**Scan of this tree.** 175 story files have the section, 163 with content, 151
with an entry heading, 313 fences. Fences never closed: 0. Fences opened inside
another: 0. Headings inside a fence: 0. Comment openers never closed: 0. The
rule refuses nothing that exists.

**Control values for GREEN to confirm.** From a prototype on a scratch clone,
18 lines of the script changed or added: evidence about the tests, not about
GREEN's code.

| Control | Expected | Measured on the clone |
|---|---|---|
| `boundaries` whole | 803 passed, 0 failed | 803 passed, 0 failed |
| `new-story` whole | 84 passed, 0 failed | 84 passed, 0 failed |
| quoted headings, complete | exit 0, 10 entries | the same |
| tags 2 4 6 8 10 dropped | owner line DV-8; results DV-2, 4, 6, 8, 10; no other | the same |
| two openers, complete | exit 0, 4 entries | the same |
| tags 2 3 4 dropped | owner line DV-3; results DV-2, 3, 4; no note | the same |

Wrong versions of the prototype, against the 47 assertions of the describe:

| Wrong version | Fails |
|---|---|
| the other character closes a fence | 3 |
| a shorter run closes | 2 |
| only an equal run closes | 3 |
| a closer may have no trailing blanks | 3 |
| a fence indented by more than three spaces is not seen | 2 |
| a fence opened inside another is let pass | 1 |
| a fence never closed is let pass | 5 |
| the same is refused with no heading in the section | 1 |
| only headings outside a fence make it a refusal | 1 |
| `owned_by_review` reads below an unclosed opener | 1 |
| an unclosed opener takes the rest | 3 |
| a carriage return is not a blank | 0 here, see below |

**Traps.**

- *Carriage return.* Git Bash's awk drops one at the end of a line on reading,
  so a closer tested with `[ \t]*$` passes here. It would refuse every CRLF
  story with a fence on Linux, and one test line catches it there, in CI only.
  Use `[[:space:]]`.
- *Fence characters in an awk program.* It is in single quotes, so backticks
  are safe there; not in a double-quoted `problem` text.
- *`m` in the splitter* is the number of entries the current heading names. A
  fence loop that borrows it has to put it back to 0.
- *Comments before fences.* The fixture has an open fence inside a comment.
- *`DISCARDED`.* `sigpipe.test.sh` names `check-boundaries.sh:781`, below 3h:
  it moves by whatever this adds.
- *VERSION* is 190 for this story already.
- *GATES' results under `## Deferred verifications`* (DV-1, DV-2) were taken on
  the code before this return. DV-1 predicts "the 21 of RED" and matches the line
  `if [ -n "$dv_ids" ]; then` whole: keep that line as it is, or its command runs
  nothing. Against 803 assertions its count will be another.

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

### R-1 (a heading quoted inside a fence)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-26, diff review round 1, finding 1

No assertion put an entry heading inside a fence, and C-1's item 7 said the
untracked reading fails closed. It fails open: DV-1's pasted output that quotes
a `**DV-2` line leaves the fence's closing line in DV-2's text, and a fence
line is a result, so one result covers two entries again.


- **Which test.** The describe "each deferred verification is judged by
  itself" in `.claude/tests/boundaries.test.sh`. It lacked any fixture with
  an entry heading inside a fence.
- **How found.** Diff review round 1, finding 1, on the real script. The
  narrower fix it proposed (the fence's closing line to no entry) was tried in
  RED on a scratch clone and leaves four holes, each exit 0 with the real DV-2 lacking just that: a
  four-space line in the fence after the quoted heading, the waiver word
  there, `Owner:` there, and a second block after the fence. A quoted id that
  is no entry here is refused as one, before and after that fix.
- **What it asserts now.** Contract C-1, 7 and 8, and C-2's fence line. Ten
  entries, the odd ones quoting the even in closed fences: complete, and with
  five results and an owner taken away. A section whose only heading is in a
  closed fence is judged whole. A fence never closed is refused by a line of
  its own, in four shapes: at the end, across a later entry's fence that has
  words after it, cut short by a `## ` line, and above the first heading.
- **What earns it.** The code has the defect, so nine of the eleven are red
  now. Two pass on arrival: the exit status 1 of the five refusals, which
  means something beside the complete twin's exit 0, and the control "with no
  heading at all, a fence never closed changes nothing", which failed on the
  clone when the fence was refused without asking for a heading.

    FAIL AC-3 (R-1): a heading quoted inside a closed fence heads nothing: ten entries, nothing refused
         expected: ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for each of its 10 entries
         actual:   FAIL  story T-1: ## Deferred verifications: DV-99 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that e [cut]
         FAIL  story T-1: ## Deferred verifications: DV-9 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that entry, on or [cut]
         ok    ## Deferred verifications carries a result or a waiver for each of its 11 entries
    FAIL AC-3 (R-1): and that run is clean
         expected: exit 0; other FAIL lines: none
         actual:   exit 1; other FAIL lines: none
    FAIL AC-1, AC-2 (R-1): an entry quoted in another's pasted output gets no owner, block or waiver from it: the five quoted are refused and no other
         expected: FAIL  story T-1: ## Deferred verifications: DV-8 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that en [cut]
         FAIL  story T-1: ## Deferred verifications: DV-2 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         FAIL  story T-1: ## Deferred verifications: DV-4 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         FAIL  story T-1: ## Deferred verifications: DV-6 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         FAIL  story T-1: ## Deferred verifications: DV-8 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         FAIL  story T-1: ## Deferred verifications: DV-10 has no result and no waiver. What counts as a result is the shape, not the words: a line be [cut]
         actual:   FAIL  story T-1: ## Deferred verifications: DV-99 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that e [cut]
         FAIL  story T-1: ## Deferred verifications: DV-9 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that entry, on or [cut]
         FAIL  story T-1: ## Deferred verifications: DV-4 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
    FAIL AC-4 (R-1): a section whose only heading is quoted in a closed fence has no entry heading, and is judged whole
         expected: ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries its result
         actual:   FAIL  story T-1: ## Deferred verifications: DV-1 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that en [cut]
         ok    ## Deferred verifications carries a result or a waiver for its 1 entry
    FAIL AC-1 (R-1): a fence that is never closed is refused, and hides no entry in silence
         expected: FAIL  story T-1: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line [cut]
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for each of its 2 entries
    FAIL AC-1 (R-1): and that is what fails the run
         expected: exit 1; other FAIL lines: none
         actual:   exit 0; other FAIL lines: none
    FAIL AC-1 (R-1): a fence never closed is refused when a later entry's fence with words after it would seem to close it
         expected: FAIL  story T-1: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line [cut]
         actual:   FAIL  story T-1: ## Deferred verifications: DV-2 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that en [cut]
         FAIL  story T-1: ## Deferred verifications: DV-2 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
    FAIL AC-1 (R-1): a '## ' line inside a fence cuts the section short, and that is refused as a fence never closed
         expected: FAIL  story T-1: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line [cut]
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for its 1 entry
    FAIL AC-1 (R-1): a fence opened above the first heading and never closed is refused, not judged whole
         expected: FAIL  story T-1: ## Deferred verifications: a fence in the section is never closed, or another is opened inside it, so whose a line [cut]
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for each of its 2 entries

### R-2 (a comment opener that is never closed)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-26, diff review round 1, finding 2

The "never closed" line of the mentions fixture asserted that a comment opener
with no closer takes the rest of the section, entries included. So one quoted in
inline code hides every entry after it, and only the count says so. Taken in
this return, not declined: it is the same awk, and the return is made anyway.


- **Which test.** The mentions fixture (AC-3, "the count is 1"). Its last two
  lines were a comment opener with no closer and a `**DV-13` heading, and the
  count said that heading was hidden.
- **How found.** Diff review round 1, finding 2.
- **What it asserts now.** Those two lines are gone from it. A fixture of its
  own has four entries and two openers never closed, one in inline code in
  DV-1 and one in DV-4: complete it counts 4 and exits 0; with DV-2's, DV-3's
  and DV-4's results and DV-3's owner taken away, those are refused. DV-4's
  block and its second owner, REVIEW, stand below its opener and must count
  for nothing: a refusal, not a note.
- **What earns it.** Three of the four are red now. The complete one's exit 0
  passes on arrival; it is the twin of the exit 1. The mentions count passes
  with the shorter fixture, as it did.

    FAIL AC-3 (R-2): a comment opener that is never closed hides no later entry: the count is 4
         expected: ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for each of its 4 entries
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for its 1 entry
    FAIL AC-1, AC-2 (R-2): entries after an unclosed comment opener are judged, and what is below one in its own entry still counts for nothing
         expected: FAIL  story T-1: ## Deferred verifications: DV-3 does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that en [cut]
         FAIL  story T-1: ## Deferred verifications: DV-2 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         FAIL  story T-1: ## Deferred verifications: DV-3 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         FAIL  story T-1: ## Deferred verifications: DV-4 has no result and no waiver. What counts as a result is the shape, not the words: a line beg [cut]
         actual:   ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for its 1 entry
    FAIL AC-1, AC-2 (R-2): and that is what fails the run
         expected: exit 1; other FAIL lines: none
         actual:   exit 0; other FAIL lines: none

### R-3 (the heading rule as Markdown)

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2026-12-26, diff review round 1, finding 3

The needle for C-5's first sentence has `**DV-<n>` with no backticks, so
`sections.md` renders without the `<n>`. A Nice-to-have, taken because the
return is made anyway and the needle is one line.


- **Which test.** `.claude/tests/new-story.test.sh`, C-5's first needle, asked
  of a new story's comment and of `sections.md`.
- **How found.** Diff review round 1, finding 3.
- **What it asserts now.** The same sentence with its two heading spellings in
  backticks, in both places. The second needle did not change.
- **What earns it.** Both are red now, for want of the backticks and nothing
  else: the section each one prints holds the sentence without them.

    FAIL HARNESS-175 AC-5: a new story's comment says how to head an entry and where its result goes
         expected to contain: Head each entry with a line that begins `**DV-<n>` (or `- **DV-<n>`), and paste its result inside that entry, or below a [cut]
         actual: [cut] Head each entry with a line that begins **DV-<n> (or - **DV-<n>), and paste its result inside that entry, or below a later line [cut]
    FAIL HARNESS-175 AC-5: story-authoring's sections.md says how to head an entry and where its result goes
         expected to contain: Head each entry with a line that begins `**DV-<n>` (or `- **DV-<n>`), and paste its result inside that entry, or below a [cut]
         actual: [cut] Head each entry with a line that begins **DV-<n> (or - **DV-<n>), and paste its result inside that entry, or below a later line [cut]

## Diff review

What this change does: Block 3h of `scripts/check-boundaries.sh` now splits `## Deferred verifications` into entries at each line that begins `**DV-<n>`, and asks each entry for its own owner and its own result or waiver. An entry owned by REVIEW with no result is noted at REVIEW and refused at DONE. A section with no such heading is judged whole, in the old words, and the template and `sections.md` tell authors how to head an entry.

**Must fix:**

1. **A quoted `**DV-2` line inside DV-1's fenced result discharges DV-2** (`scripts/check-boundaries.sh:646-656`, Contract C-1 clause 7)
   - **What this is:** The awk that splits the section into entries. It does not track fences (a fence is a block opened and closed by a line of three backticks), so a heading-shaped line inside one starts an entry.
   - **Problem:** The fence's closing line then lands in the quoted entry's text, and a fence line is all `has_pasted_output` asks for. Reproduced on the real script, spike story at REVIEW, both exit 0 with `ok    ## Deferred verifications carries a result or a waiver for each of its 2 entries`:

         **DV-1. a.** Owner: GATES.

         ```
         report said:
         **DV-2** is still owed.
         ```

         **DV-2. b.** Owner: GATES.

     and the same with DV-2 headed first and the fence under a later `**DV-1, run at GATES:**`. DV-2 has no result in either. A pasted story diff does it too, because `-**DV-2` matches the heading expression. C-1.7 says this case "fails closed"; it fails open. No fixture in the suite puts a heading inside a fence, so nothing pins either behaviour. No story in this tree has such a line today (I scanned every `## Deferred verifications`).
   - **Fix:** In the splitter in `scripts/check-boundaries.sh`, give a fence line that closes a fence opened under a different entry heading to no entry. Six lines of awk: a counter bumped at each heading, an open flag, and the counter value at the opener. On streams this refuses DV-2 in both cases above, keeps a real result that follows an unclosed fence in an earlier entry, and leaves ordinary sections unchanged. Add the two cases and the unclosed-fence control to `.claude/tests/boundaries.test.sh`, and correct C-1.7 in the story (RED may amend the Contract).
   - **If we skip it:** One result still covers two entries, which is the defect this story removes, for anyone who pastes a report or diff that quotes another entry's id.
   - **Route:** RED

**Should fix:**

2. **An HTML comment opener quoted in inline code hides every later entry** (`scripts/check-boundaries.sh:638-642`, Contract C-1 preamble)
   - **What this is:** The splitter removes HTML comments first, and an opener with no closer takes the rest of the section.
   - **Problem:** Reproduced: a complete DV-1, then the prose line ``nothing inside an HTML comment (`<!--`) counts``, then DV-2 with an owner and no result, then DV-3 with no owner. Output: `carries a result or a waiver for its 1 entry`, exit 0. DV-2 and DV-3 are never judged. The same section passed before this story, and the contract and the "never closed" fixture pin it, so it is not a regression. No story in this tree has the spelling.
   - **Fix:** In the splitter only, in `scripts/check-boundaries.sh`, read the entry headings before removing comments from an unterminated opener onward, or refuse a section whose comment never closes. Either needs a new case in `.claude/tests/boundaries.test.sh` and a change to the "never closed" fixture there. Declining it to the follow-up story is reasonable.
   - **If we skip it:** The rule this story adds has one more way to not see an entry, and the only sign is the entry count in the `ok` line.
   - **Route:** RED

**Nice to have:**

3. **`sections.md` renders the heading rule without its `<n>`** (`.claude/skills/story-authoring/reference/sections.md:63`)
   - **What this is:** C-5's sentence, pasted as plain Markdown prose.
   - **Problem:** `**DV-<n> (or - **DV-<n>)` has no backticks, so a Markdown renderer reads `<n>` as an HTML tag and drops it: the page shows "a line that begins **DV- (or - **DV-)". The asterisks stay literal. Every other `<n>` in that file is in backticks or an indented block. Raw readers and the template comment in `scripts/new-story.sh` are fine.
   - **Fix:** Put the two spellings in backticks in `sections.md`. The needle in `.claude/tests/new-story.test.sh` is one sentence shared by both files, so it needs a second needle or a backtick-stripping step for `sections.md`.
   - **If we skip it:** Someone reading the skill on GitHub sees a heading rule with no number in it; agents read the raw file and are unaffected.
   - **Route:** RED

What I checked and found sound, so the orchestrator need not re-ask:
- **Line endings:** A CRLF story file gives the REVIEW note at REVIEW and the two `ok` lines when complete.
- **Heading spellings:** `**DV-1**`, `**DV-01`, a nested list result, a numbered-list heading and ids in a table all behave as C-1 says.
- **Load:** 1,200 entries pass, with no open-file failure on gawk.
- **Split failure:** An id too long for a file name prints `could not split` plus per-entry FAILs and exits 1, so it fails closed.
- **Scratch files:** They are removed by the existing trap; the directory was empty after every run.
- **Shell safety:** `$dv_ids` holds only `DV-<digits>`, IFS is default at that point, and `id` is used nowhere else in the script.
- **Unchanged paths:** C-3's four lines are untouched context in the diff, and a story with no section prints nothing.
- **Other guards:** `check-sigpipe.sh` and `check-grep-count.sh` report 0 findings, and line 781 is the `ph_at=` line `sigpipe.test.sh` now names.
- **The story's own section:** With its uncommitted results it prints both `ok` lines for 2 entries.
- **Tests:** `refused` is strictly tighter, and `dv_says` compares every 3h line whole and in order. No existing assertion is weaker.
- **Messages:** Each refusal and the note say where to paste and what else would do.
- **Consumers:** `refresh-harness.sh` carries no upgrade note, so a consumer's open PR with one result under several headed entries is refused on its next CI run. The refusal names the entry and where to paste; I did not raise it as a finding.

Not checked: mawk or busybox awk (only gawk 5.4.1 here; the Ubuntu CI run on the PR is the first evidence), and I did not run the `boundaries` suite myself.

Verdict: fix 1 first.

### Round 2

What this change does: Block 3h of `scripts/check-boundaries.sh` splits `## Deferred verifications` into entries at each line that begins `**DV-<n>` and asks each entry for its own owner and its own result or waiver. An entry owned by REVIEW with no result is noted at REVIEW and refused at DONE. Since round 1 the splitter also tracks fences (blocks opened and closed by a line of three or more backticks or tildes): a heading quoted inside a closed fence starts no entry, a fence never closed is refused with a line of its own, and a comment opener that is never closed no longer hides later entries.

Round 1's three findings are fixed, and the tests for them can fail. I extracted block 3h and the predicates from the clone's script into a rig, ran the suite's own R-1 and R-2 fixtures through it, and applied twelve one-line mutations to the new awk. Ten changed the pinned output; two did not (finding 1, and the carriage-return case under "Not checked").

**Should fix:**

1. **The "words after a closing run" refusal has no test that fails without it** (`.claude/tests/boundaries.test.sh`, the fixture for "a fence never closed is refused when a later entry's fence with words after it would seem to close it"; `scripts/check-boundaries.sh:670`)
   - **What this is:** The second arm of C-1.7's refusal. Inside an open fence, a run that would close it but has words after it (` ```console `) sets `reopened`, and the section is refused.
   - **Problem:** The fixture named for this arm ends with a bare ` ``` ` line after ` x three`. That line opens a third fence which is still open at the end of the section, so the other arm (`w` non-zero) refuses it anyway. With `reopened = 1` changed to `reopened = 0` every R-1 and R-2 fixture printed the same lines. The arm does real work, reproduced with the fixture's last line removed:

         **DV-1. a.** Owner: GATES.

         ```
          x one

         **DV-2. b.**

         **DV-3. c.** Owner: GATES.

         ```console
          x three

     Real script: the fence `FAIL`. Arm removed: `ok    ## Deferred verifications carries a result or a waiver for its 1 entry`, with DV-2 and DV-3 never judged.
   - **Fix:** In `.claude/tests/boundaries.test.sh`, delete the closing ` ``` ` line from that fixture, so the count of fence lines is even and only `reopened` can refuse it. No assertion is added, so `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` do not move. Earn it with one mutation: `bash scripts/mutate.sh scripts/check-boundaries.sh 's/) reopened = 1$/) reopened = 0/' -- bash scripts/selftest.sh boundaries`. No change to `scripts/check-boundaries.sh`.
   - **If we skip it:** Someone simplifying the fence loop can drop the arm, the suite stays green, and two unclosed fences (the second with a language word) hide the entries between them in silence. That is one step wider than the limit C-1 declares.
   - **Route:** RED

Classification of the paths the Fix names (`bash scripts/classify.sh`, in the clone): `.claude/tests/boundaries.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` and `scripts/check-boundaries.sh` are all `harness`.

What I checked and found sound, so the orchestrator need not re-ask:
- **Round 1, finding 1:** Its two reproductions are now refused. A shorter run, a run of the other character and a fence inside a comment are each pinned by a fixture that a mutation turned red.
- **Round 1, finding 2:** An unclosed comment opener hides no later entry (count 4 in the fixture). Putting the old cut back changes 10 pinned lines.
- **Round 1, finding 3:** `sections.md` and the template carry the two spellings in backticks. Raw they read correctly, and rendered the code spans keep `<n>`.
- **Real sections:** I ran the block over all 175 stories in the clone. None gets the fence refusal. Stories refused for a missing owner or result are the "stories on main" item under Out of scope.
- **This story's section:** As committed it prints both `ok` lines for 2 entries at REVIEW.
- **Fence spellings:** Fences in list items, `~~~` inside backticks, a comment inside a fence, CRLF with a REVIEW note, and an empty section all behave as C-1 says.
- **False refusals:** Three shapes are refused although a person might write them: an indented block quoting one fence line, a one-line ` ```code``` ` span at the start of a line, and a same-length fence pasted inside another. The message's "indented or not" and "put it in a longer fence" tell the author what to do.
- **Silent passes:** I found two, both reproduced and both rare, and neither is raised as a finding.
  - Two indented blocks that each quote an odd number of fence lines hide the entries between them. This is C-1's declared pairing limit reached through indented text; no `## Deferred verifications` in the tree has an indented fence line.
  - A wrapped prose line that happens to begin `**DV-2**` is a heading by C-1.1, so a block below it counts for DV-2. No section in the tree has a `**DV-` line in mid-paragraph.
- **Comment pairing:** A `<!--` quoted in one entry's fence, with a real comment further down, is refused as an unclosed fence. It fails closed, but the message does not mention comments. It is inside the limit C-1 declares.
- **Fail-closed paths:** After the fence refusal `dv` and `dv_ids` are emptied and used nowhere later, so nothing else is printed; leaving `dv` set changes 8 pinned lines. `id` is used only in the two loops. The scratch files match the exit trap's glob, and the directory was empty after every run.
- **Other guards:** `check-sigpipe.sh` and `check-grep-count.sh` report 0 findings, and line 810 is the `ph_at=` line `sigpipe.test.sh` names. Floors read 803 and 84 in both files, and VERSION is 190.
- **mawk, by reading:** The new awk uses only constructs the script already runs under CI's awk or that are plain POSIX: `[[:space:]]`, `match` and `RLENGTH`, `in`, `split("", x)`, and ` ? ? ?` in place of an interval.

Not checked: mawk itself (only gawk 5.4.1 here), so the PR's Ubuntu run is the first evidence. The carriage-return half of the closer rule is also unproven locally: narrowing `[^[:space:]]` to `[^ \t]` changed nothing here, because Git Bash's awk drops the carriage return, as the suite's own comment says. I did not run the `boundaries` suite, as instructed; the mutations ran on the extracted block with the suite's fixtures.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-27T06:33:01Z
    commit: 1b3b833 (working tree had uncommitted changes)
    tree:   737fb59d296aa3a1372c20ccc0e44221904b95f8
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

**RED verified (2026-12-26).** The test diff was read whole. `attest.sh check` answered `fresh` for all three closing runs, so none was repeated; the first log has `boundaries` 21 and `new-story` 4 failing, each on the per-entry lines or the two texts, and no shell error. C-7's two mutations are in the handoff with their restores; `mutate.sh --check` is clean.

**GREEN verified (2026-12-26).** The diff was read whole; `attest.sh check` answered `fresh`, `exit: 0` for all three closing runs, so none was repeated: `boundaries` 788, `new-story` 84, `floors` 9, `sigpipe` 91, `grep-count` 38, `shipped-docs` 27, `lib` 356, all 0 failed. Two things the dispatch reported:

- A `FAIL` line C-2 does not list, `could not split ## Deferred verifications into its entries`, printed when the splitter's awk fails. It fails closed; no test covers it.
- It wrote three files through a shell function whose redirect target was `$1`, which the phase guard declined to judge and logged. All three classify as `harness`, writable in GREEN, and the diff holds only the contract's changes, so nothing was written that the lock would have refused.

- GATES (2026-12-26): GREEN's full gate run stands, tree 33567a7ba196fcae717745fafbcc5816b515e434; not run again. `mutate.sh --check` clean after DV-1 and DV-2. No GATES dispatch was needed.
- The handoff's table of wrong splitters: its one row with a single predicted catch (ids matched by prefix) is a splitter this code does not have (each entry has its own file), so it cannot be put to it in one line. The count checked is DV-1's: 21 predicted, 21 found.
- Self-test left to CI at GATES → REVIEW (2026-12-26): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash

**The return to RED, verified (2026-12-26).** `attest.sh check` answered `fresh` for all three closing runs, so none was repeated: `boundaries` 791 passed, 12 failed; `new-story` 82 and 2; `floors` 9 and 0; the other three suites pass. The 14 failures are the ones pasted under R-1 to R-3 and no others. The orchestrator's claim that the review's narrower fix leaves holes was put to RED as a claim, and was confirmed on a clone in four cases. DV-1's result was taken on the code before this return; it is run again at GATES.

**GREEN after the return, verified (2026-12-26).** The diff was read whole; `attest.sh check` answered `fresh`, `exit: 0` for all three closing runs, so none was repeated: `boundaries` 803, `new-story` 84, `floors` 9, `sigpipe` 91, `grep-count` 38, `shipped-docs` 27, `lib` 356, all 0 failed. The six control values match. The dispatch also ran the splitter before and after over all 175 story files: the same ids and entry texts, and no story refused for a fence. When the splitter's awk itself fails, the block goes on to judge whatever ids came out, so an `ok` may follow the `could not split` line; the run still exits 1.

**Round 2's finding is declined here and goes to the follow-up story (F-1), 2026-12-26.** The refusal of a closing run with words after it works; what is missing is a test that fails without it, because its fixture is also refused for a fence still open at the end. The handoff's table row "a fence opened inside another is let pass, 1 fails" was measured on RED's prototype and does not hold for the shipped awk by the review's rig. The follow-up owes: that fixture's last fence line deleted, and `s/) reopened = 1$/) reopened = 0/` on `scripts/check-boundaries.sh` seen to turn it red.

- GATES, after the return (2026-12-26): GREEN's full gate run stands, tree 737fb59d296aa3a1372c20ccc0e44221904b95f8; not run again. `mutate.sh --check` clean after DV-1 and DV-2.
- Self-test left to CI at GATES → REVIEW (2026-12-26): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- selftest-windows (2026-12-27): success on 247e531d6fd2363d4aee883eb865df0fc3e5bfa3, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52071080238, 24m48s, 22 harness suite(s) passed.
