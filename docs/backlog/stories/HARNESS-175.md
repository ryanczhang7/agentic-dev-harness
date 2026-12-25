---
id: HARNESS-175
title: check-boundaries judges each deferred verification, not the section as a whole
slug: check-boundaries-judges-each-deferred-ve
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-175-check-boundaries-judges-each-deferred-ve
depends_on: []      # none, on purpose: nothing here builds on what HARNESS-165 decides (Notes). It collides with HARNESS-165, 166 and 168 on VERSION and the two floors files, which touches: declares
touches: [scripts/check-boundaries.sh, .claude/tests/boundaries.test.sh, scripts/new-story.sh, .claude/tests/new-story.test.sh, .claude/skills/story-authoring/reference/sections.md, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the boundaries and new-story suites, which CI runs in full on the PR
---

## Context

Follow-up to HARNESS-165, PO decision D-2 there, decided by the user on
2026-12-25: "go ahead, fix after". HARNESS-165 stops recommending a
pause for a story with deferred verifications, on the strength of block
3h of `scripts/check-boundaries.sh`, which refuses a PR whose
`## Deferred verifications` was filed and never run. This story makes
that block judge each entry.

**Today (main at `19afabb`, release 185), block 3h, line 603 to 637.**
It reads the whole section once and asks three questions of it:
`has_owner` (line 113), `has_pasted_output` (126) and `has_waiver` (96).
Each is true when one line anywhere in the section satisfies it. So in a
section with several `**DV-<n>` entries:

- one `Owner: GATES` owns every entry;
- one pasted block is the result of every entry;
- one occurrence of the word `waived` waives every entry;
- a command the PO indented by four spaces at PLANNED is a result, for
  every entry, with nothing run.

Run at PLANNED against the real predicates, lifted out of the script
unchanged, on four sections of my own (a: two entries, one block under
the first; b: two entries, the waiver word in the first; c: one
`Owner: GATES for all three` above three entries, one fence; d: two
entries, an indented command in the first and nothing else). All four
read "owner yes, result or waiver yes": no refusal. AC-1 and AC-2 are
those four sections.

**After.** Where the section heads its entries `**DV-<n>`, each entry
is judged by itself: its own owner, and its own result or waiver. A
section with content and no such heading is judged as it is today.

**Which stories the check reads, and what the rule would say of the
ones on main (measured 2026-12-25, 174 story files, 170 DONE and 4
PLANNED).** The check reads one story per run: the one whose id is in
the branch name, else the one whose `branch:` claims the branch (line
258 to 311). It never reads the others, and the commit that sets a
story DONE goes to main without a PR, so no DONE story on main is read
by this rule, before or after. Read as a measurement of how results are
written today, with the splitter C-1 pins run over every section:

- 158 DONE stories have content in the section; 12 of them head no
  entry `**DV-<n>` or `- **DV-<n>` and keep the section-level reading
  (HARNESS-006 to 011, 013, 015, 018 to 021);
- 146 head at least one entry, 357 entries in all, and 125 of the 146
  have two or more;
- **27 of the 146 would be refused.** Two of those are HARNESS-157 and
  158, stopped and never delivered, which today's reading refuses too.
  The other **25 are delivered stories today's reading passes**: 4 only
  because an entry has no owner of its own (HARNESS-014, 027, 029, 030;
  three say `Owner: GATES` once for all), 21 with at least one entry
  that has no block and no waiver of its own;
- 12 of the 25 are refused only for how the result is labelled: under
  `*DV-1: passed.*`, a bare `DV-1:` or a `###` heading, which C-1 does
  not read as an entry heading. The other 13 are what the story is for,
  or a result kept somewhere the entry does not own: one block for
  several entries under `**Results, GATES**`, a result pasted in
  `## Gate probes` and pointed at, an owner named once above the
  entries;
- the 4 PLANNED stories (HARNESS-165 to 168) head every entry
  `**DV-<n>` with its own `Owner:`, and have no result yet, as PLANNED
  stories should not.

So the rule changes how results are labelled, for about one story in
six, and nothing teaches the label today: no command, skill or template
says to head an entry `DV-<n>` at all (searched). AC-5 puts it in the
template, and the refusal says it (C-2).

**The gate that fails if this story breaks:** none can be named; every
gate in this repository's `project.conf` has an empty command
(`BOOTSTRAPPED=no`), so `required_gates: []` is right. The artifact is
judged by `bash scripts/selftest.sh boundaries new-story`, and CI runs
every suite on the PR.

## Acceptance criteria

In every criterion the story is at REVIEW on its own branch and the
command is `bash scripts/check-boundaries.sh`. "Refused" means the
`FAIL` line Contract C-2 gives, whole, and exit status 1. "Today" is
main at `19afabb`.

- **AC-1 (one result or one waiver no longer covers two entries)** —
  Given a section with entries `**DV-1` and `**DV-2`, each declaring
  `Owner: GATES`, and one pasted block, under DV-1's heading only, then
  DV-2 is refused with C-2's result line naming `DV-2`, and no line
  names `DV-1`. Given the same with the waiver word in DV-1 instead of
  a block, then the same refusal of DV-2. Given the block above the
  first entry heading and none below, then both entries are refused.
  Given DV-1 holding only a command indented by four spaces and DV-2
  holding nothing, then DV-2 is refused. Given DV-2 declaring
  `Owner: REVIEW` and holding no result, then DV-2 is refused the same
  way: the owning phase is not an exemption (Q-1). *Control:* today
  each of the five prints `ok    ## Deferred verifications carries its
  result` or `carries an explicit waiver`, and no `FAIL` from this
  block; DV-1 puts that back.
- **AC-2 (one owner no longer owns two entries)** — Given two entries,
  each with its own pasted block, and `Owner: GATES` in DV-1 only, then
  DV-2 is refused with C-2's owner line naming `DV-2`. Given three
  entries and the one line `Owner: GATES for all three` above the first
  heading, then each of the three is refused with its own owner line,
  in entry order. *Control:* today both print `ok    ## Deferred
  verifications names the phase that owns each entry`.
- **AC-3 (what an entry is)** — Given a section in which every entry
  has its own owner and its own result or waiver, then the two `ok`
  lines of C-2 are printed, with the entry count, and no `FAIL` from
  this block, for each of: entries headed `**DV-<n>`; entries headed
  `- **DV-<n>`; a heading indented by one to three spaces; a result
  pasted under a later line that begins `**DV-1` again (`**DV-1, run at
  GATES:**`) while DV-1's first heading has no block; one block under a
  heading that names two ids (`**DV-1 and DV-2, run at GATES:**`),
  counted for both. Given a complete DV-1 and a paragraph above it that
  mentions `DV-2` and `DV-3`, mid-line and at the start of a line with
  no `**`, then the count is 1 and nothing is refused. Given a complete
  DV-1 and an HTML comment holding a line that begins `**DV-2`, then
  the count is 1 and nothing is refused. *Control:* the same sections
  with the block removed from one entry are refused naming that entry
  and no other.
- **AC-4 (a section with no entry heading is judged as today)** — Given
  a section with content and no line C-1 reads as an entry heading,
  then the output of this block is byte for byte today's, for each of
  today's four outcomes (no owner; owner and no result; a result; a
  waiver). Given no section, or one holding only comments, then nothing
  is printed about it. Every assertion of the `describe` "a deferred
  verification is discharged or waived, never just filed" passes with
  its text unedited. Given a second story file in the tree, DONE, whose
  section would be refused under AC-1, and a branch that is not its
  own, then no line names it. *Control:* those assertions pass today;
  they are the baseline, and RED adds to them without changing one.
- **AC-5 (the template says how to head an entry)** — Given a story
  created by `bash scripts/new-story.sh`, when its `## Deferred
  verifications` comment is read, then it holds C-5's sentence; and the
  `## Deferred verifications` part of
  `.claude/skills/story-authoring/reference/sections.md` holds the same
  sentence. Given that generated story unedited, when
  `check-boundaries.sh` runs on it, then block 3h prints nothing: the
  example heading in the comment is not an entry. *Control:* today the
  word `DV-` is in neither place.

## Contract

**Writes:** `scripts/check-boundaries.sh`, `.claude/tests/boundaries.test.sh`, `scripts/new-story.sh`, `.claude/tests/new-story.test.sh`, `.claude/skills/story-authoring/reference/sections.md`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen once the
story leaves PLANNED; this section is not.

Pinned at PLANNED on 2026-12-25 against main at `19afabb`. A line is
shown without its trailing newline. One clause of AC-1 waits on a
question returned to the user (`## Notes`, Q-1); the Contract is written
for the recommended answer.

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
4. **Lines above the first entry heading belong to no entry.** An
   owner, a block or the waiver word there counts for nothing once the
   section has an entry heading.
5. **The entries** are the distinct ids, in order of first heading;
   `<k>` is how many.
6. **Fences are not tracked.** A line inside a fence that matches 1 is
   a heading. That fails closed: a quoted heading either extends an
   entry that exists or makes one that is then asked for an owner and a
   result. Tracking fences would let one unclosed fence hide every
   later entry.
7. **No entry heading at all:** the section is judged whole, as today
   (C-3).

Each entry's text is put to the three predicates that exist,
`has_owner`, `has_pasted_output` and `has_waiver`, unchanged: the same
regular expressions, the same answer for the same text. This story
changes what they are given, not what they accept.

What this does not catch, by design (Out of scope has each): a
paragraph after the last entry is that entry's text, so a budget
paragraph goes above the first entry; a block the PO indented inside an
entry at PLANNED is still that entry's result; a mention of `DV-<n>`
that is not a heading (mid-line, or at the start of a line without
`**`) is never an entry, so an entry headed `### DV-1` or `*DV-1` is
not judged by itself.

**C-2. The lines, when the section has at least one entry.** `<sid>` is
the story id, `<id>` an entry id such as `DV-2`, and `<BLOCK_RULE>` the
clause 3g and 3h share today, byte for byte (`BLOCK_RULE` in
`.claude/tests/boundaries.test.sh`, line 101):

    ok    ## Deferred verifications names the phase that owns each entry
    FAIL  story <sid>: ## Deferred verifications: <id> does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that entry, on or below a line that begins **<id>. An owner declared in another entry, or above the first entry, does not count: each entry is judged by itself.
    ok    ## Deferred verifications carries a result or a waiver for each of its <k> entries
    FAIL  story <sid>: ## Deferred verifications: <id> has no result and no waiver. What counts as a result is the shape, not the words: <BLOCK_RULE> Paste the output as such a block below a line that begins **<id> - what was mutated and what failed - or write WAIVED with the reason in that entry. A result or a waiver in another entry, or above the first entry, does not count: each entry is judged by itself.

The first `ok` line is today's text, unchanged, and is printed when
every entry declares an owner. Otherwise one owner `FAIL` per entry
that does not, in entry order, and no owner `ok`. Then the results: the
second `ok` line when every entry has a block or the waiver word, with
`for its 1 entry` in place of `for each of its <k> entries` when `<k>`
is 1; otherwise one result `FAIL` per entry that has neither, in entry
order, and no result `ok`. Owner lines come before result lines, as the
two checks do today. A `FAIL` goes through `problem`, so the run exits
1, as today.

The per-entry result `FAIL` does not contain the words today's
section-level one starts with (`## Deferred verifications has no
result`): it reads `## Deferred verifications: <id> has no result`. So
HARNESS-165's DV-2 expression, which addresses the section-level line,
cannot change it.

**C-3. A section with no entry heading.** The four lines block 3h
prints today, for the same inputs, byte for byte: the owner `ok` or
the owner `FAIL` (line 628), then `carries its result`, `carries an
explicit waiver` or the `FAIL` on line 635 (`WANT_3H` in the suite,
line 106). The section-level `problem` call for "no result and no
waiver" keeps its words. Nothing is printed for an absent section or
one with no content.

**C-4. Callers and holders, checked against the tree at `19afabb`.**
RED's handoff states it checked this list against the tree.

- *The predicates.* `has_pasted_output` has one other caller, block 3g
  (line 595, `## Regressions` and `## Gate probes`); it is not changed
  and neither is 3g. `has_owner` and `has_waiver` are called from 3h
  only. `has_content` is not touched.
- *Holders of 3h's lines.* `.claude/tests/boundaries.test.sh` only: 15
  lines, the `describe` at line 898 and the case at line 2040 to 2054
  (a very large section). Every fixture there numbers its entries `1.`
  or uses none, so all of them take C-3 and none changes; that is
  AC-4's baseline. `docs/wiki/audits/enforcement-mutants-2-2026-09-13.md`
  quotes one line and is a record. No command, skill, agent file,
  `README.md`, `CLAUDE.md` or `rules.md` quotes a 3h line (searched for
  each of the five).
- *`rules.md` and the skills on what the check does.* `rules.md` says
  "`check-boundaries.sh` validates both sections and demands pasted
  output from either" and "does not count entries";
  `story-authoring/SKILL.md` says it refuses a section that "names no
  phase" or has "neither a pasted result nor an explicit `WAIVED`".
  All stay true and none is edited.
- *Line numbers another suite pins.* `.claude/tests/sigpipe.test.sh`,
  `DISCARDED` (line 577 to 579), holds
  `scripts/check-boundaries.sh:486`, `:525` and `:717`, and its comments
  name `:483`, `:560` and `:326`. Block 3h is line 603 to 637, so `:717`
  moves by whatever 3h grows; `:486` and `:525` move only if GREEN adds
  a helper above them. GREEN changes those numbers, and only those, in
  the commit that changes `check-boundaries.sh`: they are a fixture's
  addresses, not assertions about the script (HARNESS-162 and
  HARNESS-024 did the same; the path classifies as `harness`, so the
  lock allows it). `bash scripts/selftest.sh sigpipe` says whether they
  are right, in its "C-5 freshness" assertion.
- *The guards over the script.* `check-sigpipe.sh` and
  `check-grep-count.sh` judge `check-boundaries.sh`. The splitter is one
  awk reading the section, or builtins; not a writer piped into a reader
  that exits early, which is the shape the header of `has_content`
  (line 60 to 74) records.
- *HARNESS-165.* Its DV-2 addresses the section-level refusal by its
  four-space indentation and its words, and its C-5 cites lines 950,
  961 and 1020 of the suite. That story is meant to merge first. If
  this one reaches GREEN first, say so in `## Notes` there; its Notes
  already tell its orchestrator to re-read both.

**C-5. The sentence the template and `sections.md` carry.** In
`scripts/new-story.sh`, inside the `## Deferred verifications` comment,
and in the `## Deferred verifications` part of
`.claude/skills/story-authoring/reference/sections.md`, wrapped to
each file's width:

    Head each entry with a line that begins **DV-<n> (or - **DV-<n>), and paste its result below a line that begins the same way. check-boundaries.sh judges each entry by itself: an owner, a result or a waiver under another entry's heading, or above the first one, counts for nothing.

RED pins it as `new-story.test.sh` pins the block rule today (line 148
to 154): the section's own text, runs of whitespace collapsed, then the
whole sentence as one needle. In the template the sentence is inside
the HTML comment, where its example heading is not an entry (C-1); the
third clause of AC-5 holds that.

**C-6. Oracle partition.** Every criterion is **mechanical**: pin each
line whole (`whole_line`, as `WANT_3H` is pinned), never a substring.
**Settled**, read out and not re-derived: `BLOCK_RULE`, the three
predicates' expressions, the heading expression in C-1, C-3's lines.

**C-7. Needles, and what passes on arrival.** `refused "..." "no result
and no waiver"` matches the section-level line and the per-entry one
alike, so it cannot tell AC-1 from today's refusal of a section with no
result at all; AC-1 and AC-2 compare the whole `FAIL` line and count
the `FAIL` lines of this block (exactly one where one entry is
refused). "No line names DV-1" is a count of 0 for `: DV-1 `, with the
trailing space so that `DV-10` is not it.

Pass on arrival, because the code exists: AC-4's byte-for-byte cases
(they are today's assertions, unedited, plus the second-story clause)
and AC-5's third clause. RED earns the one it adds for the second
story with one mutation in RED, through `bash scripts/mutate.sh`
against `bash scripts/selftest.sh boundaries`, pasted in the handoff;
AC-5's third clause is earned by DV-1's run or declared unearned in the
handoff with the reason. One mutation, not one per assertion (`rules.md`,
"Mutation work per story").

**C-8. Floors and VERSION.** `.claude/tests/floors.conf` and the copy
in `.claude/tests/floors.test.sh` say `boundaries` 751 today; RED
raises both, and the `new-story` floor the same way, to the counts it
measures, in the commit that adds the assertions, with the comment
`floors.conf` asks for. `.claude/harness/VERSION` is 185; GREEN sets
the next free release, which HARNESS-165, 166 and 168 also want.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is the probe the law owes a story that changes a rule
over the tree, against a real line of it; it is owned here and
`## Gate probes` is omitted. The mutation that earns the assertion
passing on arrival (C-7) is RED's, in the handoff, and is not an entry.
This paragraph is above the first entry on purpose (C-1, 4), and the
section holds no fence and no line indented by four spaces until a
result is pasted under its own entry's heading.

**DV-1. The defect put back.** With block 3h judging the section whole
again whatever it holds, AC-1's first assertion **must** fail: the
story with two entries and one result is no longer refused. RED cannot
run this: in RED that is what the script does. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh '<expression>' -- bash scripts/selftest.sh boundaries`.
The lines do not exist until GREEN writes them, so GATES writes the
expression: one that makes the test for "the section has an entry
heading" false and changes nothing else. `mutate.sh` exits 3 and runs
nothing when an expression changes nothing. Paste the failing
assertions and the restore line below a line that begins `**DV-1`.

**DV-2. The rule, against a real story of this tree.** The fixtures
are sections I wrote. `docs/backlog/stories/HARNESS-164.md` is a real
DONE story with three entries, each with its own owner and its own
result under a `**DV-<n>, run ...` heading. Two runs of the real
script on the story branch, both with
`GITHUB_HEAD_REF=story/HARNESS-164-complete-story-starts-from-the-story-s-c`
in the environment so that it reads that story:
(a) the tree as it is: exit 0, both `ok` lines of C-2, the second
saying 3 entries, no `FAIL`;
(b) with DV-2's pasted result, and nothing else, taken out of the real
file: it **must** print C-2's result line naming `DV-2`, name neither
`DV-1` nor `DV-3`, and exit 1.
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-164.md '/^\*\*DV-2, run 2026-12-25 at REVIEW/,/^\*\*DV-3\. /{/^    /d}' -- env GITHUB_HEAD_REF=story/HARNESS-164-complete-story-starts-from-the-story-s-c bash scripts/check-boundaries.sh`.
Checked at PLANNED on a stream, not on the file: the expression removes
10 lines, all of them DV-2's indented result; today's script exits 0
with no `FAIL` on the tree as it is, and the section-level predicates
still read "owner yes, result yes" on the mutated text, because DV-1's
and DV-3's blocks remain. That is the defect, on a real story. RED
cannot run (b): there is no per-entry rule to refuse it. If (a) prints
a `FAIL`, the rule cannot read the spelling this tree uses: stop and
return it. **Owner: GATES.** Paste (a)'s 3h lines and (b)'s output with
the restore line below a line that begins `**DV-2`.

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
## Out of scope

- **A block written at PLANNED inside an entry.** A command the PO
  indents by four spaces in DV-1 is still DV-1's result, with nothing
  run. This story stops it from being DV-2's. Telling a result from a
  planned command needs the section as it was when the story left
  PLANNED, which is a second behaviour (`## Notes`, Q-2).
- **What a block holds.** `has_pasted_output` cannot tell output from
  prose in a fence and does not try; unchanged.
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
- **`procedure.md`, `rules.md`, `SKILL.md`, `complete-story.md`.** What
  they say about the check stays true (C-4).
- **`scripts/plan.sh`.** HARNESS-165's C-4 line says "(a result or a
  waiver in the section)". It stays accurate enough and is that
  story's.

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
  ahead, fix after"). Id 175 was free on `origin/main`, on every local
  and remote branch and in `docs/backlog`, checked right before
  `new-story.sh`.
- **`depends_on` is empty, on purpose.** Nothing here builds on what
  HARNESS-165 decides: that story changes `scripts/plan.sh` and reads
  `check-boundaries.sh`; this one changes `check-boundaries.sh` and
  reads neither `plan.sh` nor its answer. The two collide on
  `.claude/harness/VERSION` and the two floors files, which `touches:`
  says and `plan.sh waves` acts on, so they are never in one wave. The
  order the user chose is HARNESS-165 first; C-4 has what to re-read if
  it comes out the other way.
- **What was checked at PLANNED, and how.** Block 3h and the story
  lookup read; the three predicates lifted unchanged into a scratch
  file and run on four sections (Context); a splitter for C-1 written
  in awk in scratch and run over the section of all 174 story files,
  with the phase of each (the numbers in Context); the real script run
  once, read-only, with `GITHUB_HEAD_REF` set to HARNESS-164's branch
  (exit 0, no `FAIL`); DV-2's expression run on a stream. No mutation
  was run against the tree, no suite, and no gate.
- **The scratch splitter is not the implementation.** It used gawk
  arrays of arrays; the script stays in the awk CI has (mawk) and
  bash. GREEN writes its own from C-1.
- **The numbers are a snapshot of 2026-12-25.** Nothing asserts them;
  a suite that counted the real backlog would go stale with the next
  story.

**Questions returned to the user (2026-12-25).** The criteria are
written for the recommended answer to each; nothing is frozen until
the story leaves PLANNED.

- **Q-1 (open). An entry owned by REVIEW, at REVIEW.** Thirteen
  stories name REVIEW as an owner (HARNESS-164 for its DV-2; HARNESS-166 and 167, which
  are PLANNED). When the PR opens such an entry has not run. Today it
  passes on another entry's result. Under AC-1 it is refused until its
  result is pasted, so the PR's `boundaries` check is red from the
  moment the PR opens until the commit that pastes it. Recommended:
  refuse it, as AC-1 says. The merge is the last point anything
  checks, the commit that sets DONE reaches main without a PR, and
  HARNESS-164 pasted its REVIEW result on the PR before the merge. The
  alternative is to let a REVIEW-owned entry through while the story
  is at REVIEW, with a note line and no refusal, and then nothing ever
  checks it; that drops AC-1's fifth clause.
- **Q-2 (open). A planned command read as a result.** Out of scope,
  first item. Per entry, a block indented at PLANNED still discharges
  its own entry. Recommended: leave it to a later story if it is seen
  to happen; it would compare the entry with the section as last
  committed at PLANNED, as the criteria check does. HARNESS-165
  already tells its own section to hold no block until a result.

