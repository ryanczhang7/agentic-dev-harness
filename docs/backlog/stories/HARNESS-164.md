---
id: HARNESS-164
title: complete-story starts from the story's current phase and reports what a pause would have shown
slug: complete-story-starts-from-the-story-s-c
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-164-complete-story-starts-from-the-story-s-c
depends_on: []      # none. HARNESS-165 depends on this one. HARNESS-147 and 150 wrote complete-story.md and are DONE; HARNESS-167 (PLANNED, blocked on 166) will write it later. It shares procedure.test.sh, reporting.test.sh, the floors files and VERSION with others: collisions, which touches: declares
touches: [.claude/commands/complete-story.md, .claude/tests/procedure.test.sh, .claude/tests/reporting.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure and reporting suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 12
(evidence CY2-1), which the user approved for planning on 2026-12-08:
whole stories by default. Since 12-04 there were 120 `/advance-story`
invocations against 5 `/complete-story`. Stories in the A window had 3.3
go-aheads each at a median wait of 8.5 minutes, and the audit estimates 20
to 30 minutes a story for the pauses. This story is the command's half.
HARNESS-165 is `plan.sh`'s half and depends on this one: the command has
to say how it continues a story before anything recommends it for one.

**The risk the user accepted:** losing their own look between phases, for
example at the tests before GREEN.

**How this story makes that safe.**

1. **Every stop condition is pinned by a test.** The command's "Stop and
   ask the user only when:" list is compared whole, so a condition cannot
   be dropped or softened without a suite failing (AC-2).
2. **What the user would have looked at is put in front of them at the
   end.** The final report names the tests RED wrote, each deferred
   verification's result, and every change of course (AC-3).
3. **No new pause is added, and the old one stays.** Chosen at planning:
   `/advance-story <id>` still moves one phase and stops, and the command
   says so (AC-4). A pause inside `/complete-story` was considered and not
   planned, for three reasons. HARNESS-142 to 146 ran without per-phase
   go-aheads, took 45 to 142 minutes with 0 to 15 minutes of waits, and
   none needed a look it did not get. The tests are frozen once RED ends,
   so a look before GREEN and a look at the PR read the same files. And a
   pause that is on by default is the cost this story exists to remove,
   while one that is off by default is `/advance-story`.

**What the command says today (main at `4986995`, release 165).** Its
description already reads "Drive one story from its current phase", and
its body already says the block for the current phase is printed above.
What it does not say is what to do with a phase that is partly done, or
with a story at REVIEW or DONE, and `plan.sh` tells the user that
"complete-story drives a cycle from the start". Its stop list has six
items. Its end report asks for the PR link, each criterion with its test,
the gate summary, what was left out and the next action.

**The audit's four stops, against the list.** The audit names a red gate,
a RED or AMEND route, an adjudication and a BLOCKED gate. Read against
`4986995`: a required gate that fails "in a way that needs a product
decision" or reports `BLOCKED` is on the list; a return to RED is on the
list; an `AMEND` route and an upheld claim against a criterion are stops
in `procedure.md` (an `## Amendments` question for the user) and are not
on the command's list by name. A red gate that a `feature-developer` on
the GATES row can fix is not a stop today and is not made one here: the
audit's decision is that the stop conditions stay as they are. This story
keeps all six, byte for byte, and adds the two that were only in the
procedure.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command (`bash scripts/gates.sh
--list` prints `<unconfigured>` for all eight, checked 2026-12-25), so no
gate can. The artifact is judged by two suites, each run on its own:
`bash scripts/selftest.sh procedure` and `bash scripts/selftest.sh reporting`.
CI runs every suite on the PR: `.github/workflows/gates.yml` runs
`bash scripts/selftest.sh --ci` on `pull_request`, and this story's diff
holds `harness` paths, so `--ci` does not skip.

**What changed between planning and RED (`4986995`, release 165, to
`c21dc93`, release 184; checked 2026-12-25).** Two stories wrote this
command and are DONE. HARNESS-150 renamed its argument: every `$1` is
now `$ARGUMENTS[0]`, the `procedure` suite refuses a `$` followed by a
digit anywhere in the file, and it requires `$ARGUMENTS[0]` exactly 8
times. HARNESS-147 added one clause to the "subagent runs them" bullet.
Neither touched the stop list, the end-report paragraph's wording other
than the placeholder, the frontmatter or the first `!` line: the stop
list's extract is the same bytes on both commits (`cksum` 2735853091,
631 bytes). `advance-story.md` changed in its two placeholder lines
only. The paragraphs above describe `4986995` and are left as written;
the criteria and the contract below are against `c21dc93`.

## Acceptance criteria

- **AC-1 (it continues from where the story is)** — Given
  `.claude/commands/complete-story.md`, when the `procedure` suite reads
  it, then it holds Contract C-1's paragraph as whole lines, each exactly
  once and in C-1's order: a story at RED, GREEN or GATES is continued
  from that phase, starting with what the story's record already shows
  for it and never by repeating a dispatch whose result is recorded and
  fresh; a story at REVIEW or DONE is not driven, and the command reports
  that and stops. *Control:* a fixture holding the paragraph with any one
  line removed gives exactly the one report line naming that line; the
  needles are whole lines.
- **AC-2 (every stop condition, pinned whole)** — Given the same file,
  when the suite extracts the lines from the line that is exactly `Stop
  and ask the user only when:` to the line that is exactly `Never resolve
  one of those by guessing in order to keep the loop running.`, both
  included, then the extract equals C-2's text exactly: the six items the
  command has today, in order and unchanged except that the full stop
  closing the sixth becomes a semicolon, then C-2's two added items, and
  nothing else. The comparison is of the whole extract, so a removed
  item, an added "unless", a reordering or a ninth item fails it. The
  expected text is held in the suite, word for word, and never read from
  git history. *Control:* a fixture holding today's list (C-2's baseline,
  six items) fails the comparison, and so does one with any single item
  removed; DV-1 removes one of the six original items from the real file
  and the assertion fails.
- **AC-3 (the end report shows what a pause would have shown)** — Given
  the same file, when the `reporting` suite reads from the line that
  begins `At the end, report` to the end of the file, then that region
  holds C-3's text as whole lines, in order: the opening sentence, the
  five report lines, and the closing paragraph, whose last paragraph
  still names `bash scripts/plan.sh after $ARGUMENTS[0]`, relayed as
  printed, and carries the reference to `rules.md`, "Reporting to the
  user". The five lines cover: the tests RED wrote, by file and count,
  with the test for each criterion; each deferred verification with its
  result or waiver; every return to RED, adjudication, amendment and
  contract block RED amended, or `none`; the diff review's verdict and
  each finding's route; and the gate summary, with each gate that failed
  on the way. *Control:* the region holds exactly five lines beginning
  `- **`, the cap `rules.md`, "Reporting to the user" sets for a visible
  list; a fixture with a sixth fails the count, and one with any of the
  five removed fails that line.
- **AC-4 (the one-phase command is named, and not changed)** — Given
  `complete-story.md`, then it holds C-4's line, naming `/advance-story
  <id>` as the way to move one phase and stop, exactly once as a whole
  line. Given `.claude/commands/advance-story.md`, then the assertions
  that already pin it (HARNESS-136 AC-4: its frontmatter, its two `!`
  lines, no marker line, a body of at most 1,200 bytes; HARNESS-150 AC-1:
  its `Story:` line) pass with their needles unchanged. Given
  `complete-story.md`, then it still holds `$ARGUMENTS[0]` exactly 8
  times and no `$` followed by a digit (HARNESS-150 AC-2, AC-3, needles
  unchanged): the text this story adds names no placeholder. *Control:*
  a fixture without C-4's line gives exactly one report line; DV-3 shows
  the story's diff holds neither `advance-story.md` nor any line of
  `complete-story.md` above its first paragraph.
- **AC-5 (nothing it relied on moved)** — Given the nine suites that
  name `complete-story.md` (`attest`, `dispatch`, `phase`, `plan`,
  `policy`, `procedure`, `reporting`, `run-queue`, `story`), when each
  runs, then each passes at or above its floor with no floor lowered and
  no existing assertion edited or removed: C-5 lists what was measured,
  and it found none that needs a change. *Control:* the floors in
  `.claude/tests/floors.conf`, which rise for `procedure` and `reporting`
  by the assertions this story adds.

## Contract

**Writes:** `.claude/commands/complete-story.md`, `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

Every block was re-pinned on 2026-12-25 against `c21dc93` (release 184).
Each indented block is the text as it goes into the file, less the four
spaces; a needle is one whole line of it. No block names a placeholder:
the added text says `<id>`, as the adjudication bullet of this command
already does, because the `procedure` suite requires `$ARGUMENTS[0]`
exactly 8 times in this file and refuses `$1` (HARNESS-150 AC-2, AC-3).
The one `$ARGUMENTS[0]` in C-3 is a span the file holds today.

**C-1. Continuing a story.** A new paragraph, after the paragraph that
ends `test-developer brief is in `PLANNED`).` (line 26 today) and a
blank line:

    **Start where the story is.** The block printed above is the one that
    leaves the story's current phase, so a story at RED, GREEN or GATES is
    continued from there and not started again. First read what the story
    already records for the phase it is in, and do only what is missing.
    A dispatch whose result is in the story, and whose runs
    `bash scripts/attest.sh check` calls `fresh` with the `exit:` its block
    asks for, is not made again.
    A phase with no such record has not finished, whatever the frontmatter
    says: finish it before you leave it.
    A story at REVIEW or DONE is not driven: report its phase and its PR,
    relay `bash scripts/plan.sh <id>` as printed, and stop.

What stands behind each sentence, checked on 2026-12-25:

- **"The block printed above is the one that leaves the current phase."**
  `bash scripts/procedure.sh <id> --parts phase` prints the part named
  for the story's `phase:`, and each part opens with a transition: `RED`
  is `**RED → GREEN.**`, `GREEN` is `**GREEN → GATES.**`. So a story at
  GREEN is already handed the steps that check GREEN's closing run, and
  the earlier draft's "PLANNED → RED dispatch below" is dropped: the
  PLANNED case needs no sentence, and "below" pointed at a bullet while
  the block is above.
- **`fresh` and `exit:`.** `bash scripts/attest.sh check -- <words>`
  answers `fresh`, `stale`, `void` or `none` and prints `exit:`.
  `fresh` says the run was made on this tree, not that it passed, and
  RED's test run is meant to exit non-zero, so the sentence asks for the
  `exit:` the phase's block asks for and names no number.
- **"Finish it before you leave it."** What finishing means is the
  block's own text and is not restated: at RED an empty handoff means
  the test-developer dispatch (its brief is in the `PLANNED` part, which
  the paragraph above C-1 already says); at GREEN a record that is not
  `fresh` is GREEN → GATES step 5.
- **REVIEW and DONE.** The command's first paragraph ends it at REVIEW.
  `procedure.md`'s REVIEW part (PR feedback, closing after the merge) is
  `/advance-story`'s work and stays there; C-1 does not contradict it,
  it declines it. `bash scripts/plan.sh <id>` prints, for a story at
  REVIEW, `Recommended: /advance-story <id>` with
  `<id> is already in REVIEW; advance it to DONE.` and, for a DONE
  story, `<id> is DONE. Nothing to drive; start the next story.`
  (measured on HARNESS-174). HARNESS-165 rewords the REVIEW line; C-1
  says "as printed", so it does not move with it.

**C-2. The stop list.** The extract AC-2 compares, whole, 16 lines:

    Stop and ask the user only when:

    - an acceptance criterion is ambiguous and the readings lead to different code;
    - a required gate fails in a way that needs a product decision, or reports
      `BLOCKED` for anything other than a tool you can install;
    - the epic's done-when needs something no story so far delivers, so this story
      has to close the gap;
    - the tests turn out to be wrong, so the story must return to RED;
    - the story is bigger than one cycle and needs splitting;
    - something outside the story is broken and fixing it would exceed this scope;
    - a diff-review finding is routed `AMEND`: the criterion is the user's to
      change, under `## Amendments`;
    - an ADJUDICATE dispatch upholds a claim against an acceptance criterion:
      the amendment is the user's to approve.

    Never resolve one of those by guessing in order to keep the loop running.

Baseline: today's extract is 12 lines, 631 bytes, `cksum` 2735853091, on
`c21dc93` and on `4986995` alike (`cmp` of the two, 2026-12-25). The
block above is 16 lines, 854 bytes, `cksum` 3868551236. The command to
take either: `awk '$0 == "Stop and ask the user only when:" { on = 1 } on { print } $0 == "Never resolve one of those by guessing in order to keep the loop running." { on = 0 }' <file> | cksum`.
The file has LF line endings (`.gitattributes`: `*.md text eol=lf`).
Each of the two bounding lines occurs exactly once in the file today.

The suite holds the expected extract as a literal, copied from the block
above, and holds today's 12 lines as a second literal for AC-2's
control. It does not call `git show`: CI's checkout has the history
(`gates.yml` sets `fetch-depth: 0`), but a consuming project's vendored
copy has neither commit, and no suite in `.claude/tests/` reads a real
commit by its hash. RED checks each literal against the `cksum` above
before it trusts it.

The only change to an existing item is the last character of the sixth,
a full stop to a semicolon, so the list still reads as one sentence. The
earlier draft's first added item also named "a PR-feedback item"; it is
dropped, because PR feedback arrives at REVIEW, where C-1 says this
command does not act.

The audit's four stops map as follows; the whole-extract comparison
covers every row, so RED writes no assertion per row:

| Audit | Line of the list |
|---|---|
| a red gate | item 2, `a required gate fails in a way that needs a product decision, or reports` (see `## Notes`, question 1) |
| a BLOCKED gate | item 2, its second line |
| a RED route | item 4, `the tests turn out to be wrong, so the story must return to RED;` |
| an AMEND route | the first added item |
| an adjudication | the second added item; a rejected claim is a line in `## Notes` and the run goes on, as today |

**C-3. The end report.** The last paragraph of the file, which begins
`At the end, report:`, is replaced, from that line to the end of the
file, by:

    At the end, report the PR link first, then these five lines, each as short
    as what it reports allows:

    - **Tests:** the test files RED wrote or changed, the number of tests
      in each, and for every acceptance criterion the test that covers it.
    - **Deferred verifications:** each entry's id, its owner phase and
      `passed` or `WAIVED` with the reason, as the story records it.
    - **Changes of course:** every return to RED, adjudication, amendment
      and contract block RED amended, each in half a line, or `none`.
    - **Review:** the diff review's verdict, and each finding with its
      route and what was done.
    - **Gates:** the full gate summary, each gate that failed on the way
      and what fixed it, and anything deliberately left out.

    Last, what to run next: the output of `bash scripts/plan.sh after $ARGUMENTS[0]`, relayed as printed.
    The story is at REVIEW by then, so it appears under `In flight:`. Report as
    `rules.md`, "Reporting to the user" says.

- **The last three lines must stay one paragraph, and last.** The
  `reporting` suite reads the file's last paragraph (the lines after the
  last blank line) and requires in it both
  `bash scripts/plan.sh after $ARGUMENTS[0]` and the reference
  `` `rules.md`, "Reporting to the user" ``; the `procedure` suite
  requires the span `` `bash scripts/plan.sh after $ARGUMENTS[0]` ``
  exactly once in the file. Two of the three lines are today's, word for
  word; the first is today's with `Last, what` in front.
- **Against `rules.md`, "Reporting to the user".** The PR link first is
  "lead with the outcome". Five lines is the cap that rule sets for a
  visible list, and AC-3 counts them. The next action stays last and
  stays `plan.sh after`'s output. What each line holds is what a pause
  would have shown, which is what the user "must act on or know in order
  to trust it"; the closing sentence still sends the wording to the rule,
  so plain words and "five items, then offer the rest" apply inside each
  line. A story that reaches this command has fewer than 6 criteria
  (`AC_MANY` in `plan.sh`), so the Tests line stays inside the cap.
- **Nothing the old paragraph asked for is lost.** "Every acceptance
  criterion with the test that covers it" is in the Tests line, "the
  full gate summary" and "anything you deliberately left out" in the
  Gates line. The Gates line also names each gate that failed on the way
  and what fixed it: a failing gate a developer can fix does not stop
  the run (C-2, item 2), so this is where the user sees it.
- **Where each line is read from**, all in the story file:
  `## Test plan`, `## Deferred verifications`, `## Regressions`,
  `## Amendments`, `## Contract`, `## Diff review`, `## Gate results`
  and `## Notes`.

**C-4. The other command, named.** One line, a paragraph of its own
directly after C-1's:

    To move one phase and stop, the user runs `/advance-story <id>` instead.

**C-5. Who reads this file, measured.** The file with C-1 to C-4 applied
(190 lines, 12,404 bytes, against 160 and 10,849 today) was put in a
scratch clone of `c21dc93` on 2026-12-25 and the nine suites that name
`complete-story.md` were run there, unedited:

| Suite | Result over the new text | Floor |
|---|---|---|
| `attest` | 265 passed, 0 failed | 265 |
| `dispatch` | 355 passed, 0 failed | 355 |
| `phase` | 158 passed, 0 failed | 158 |
| `plan` | 318 passed, 0 failed | 318 |
| `policy` | 44 passed, 0 failed | 44 |
| `procedure` | 744 passed, 0 failed | 744 |
| `reporting` | 31 passed, 0 failed | 31 |
| `run-queue` | 1048 passed, 0 failed | 1048 |
| `story` | 103 passed, 0 failed | 103 |

Each was run as `bash .claude/tests/<suite>.test.sh` in the clone
(`attest` also as `bash scripts/selftest.sh attest`, which met its
floor). The seven that read the body were run again after the Gates line
took its final wording. The nine are every suite whose source names the
file (`grep -c complete-story .claude/tests/*.sh`); no other suite reads
it, and those that touch `.claude/commands/` write fixtures of their own.

So no existing assertion needs a change, and AC-5 says so. What each
suite reads of this file, by `grep` on `c21dc93`:

- `procedure`: the allowed-tools entries; the `- **GATES → REVIEW`
  bullet; HARNESS-136 AC-6 (`H136_CS_LINE` once, `H136_CS_SPAN` after
  `bash scripts/phase.sh set`); HARNESS-150 AC-2 and AC-3
  (`H150_COUNT=8`, the six `H150_SPANS`, no `$<digit>`, no bare
  `$ARGUMENTS`). The new assertions go in this suite.
- `reporting`: the last paragraph, as C-3 says. AC-3's go in this suite.
- `attest`: the allowed-tools entries, and the body's first bullets
  (GREEN's closing run, the record check, nothing in front of it).
- `dispatch`: the GATES → REVIEW bullet (S-4), the `- **PLANNED → RED`
  bullets, the `- **A claim that the contract` bullet. The added stop
  item names `ADJUDICATE` in a different bullet, which that guard does
  not read.
- `story`: `bash scripts/story.sh section` and its allowed-tools entry.
- `policy`: no mutation count and no `mutation-tester` in the file.
- `phase`: the whole file names `bash scripts/plan.sh after`.
- `plan`: `model: opus` in the frontmatter.
- `run-queue`: one allowed-tools entry.

No suite pins a line number of this file in an assertion. The two
mentions (`dispatch.test.sh` line 624, "complete-story.md 45-69";
`policy.test.sh` line 327, "complete-story.md:75") are comments that
say where a text was copied from at an older release. No suite compares
the whole file, caps its size or word count, or holds a golden of it;
`.claude/tests/rules-corpus.txt` holds `CLAUDE.md` and `rules.md` text
only. `floors.conf` and `floors.test.sh` each hold `procedure 744` and
`reporting 31`; both rise by the assertions RED adds, in both files.
`.claude/harness/VERSION` goes from 184 to the next free number, or
`check-boundaries.sh` refuses the harness change.

Other text that describes this command and is NOT changed here:
`scripts/plan.sh` line 282 still prints "complete-story drives a cycle
from the start" for a story in flight, which this story makes untrue
until HARNESS-165 lands (it depends on this one, and that line is its
AC-1). `README.md` line 119 ("stops only for gate failures and genuine
ambiguity") stays true.

HARNESS-167 (PLANNED, blocked on HARNESS-166) will write the GATES →
REVIEW bullet of this file: a collision that `touches:` declares, in a
part this story does not edit. Whichever lands later rebases.

**C-6. Oracle partition.** Every criterion is **mechanical**: this is
prompt text, pinned as whole lines and whole extracts. Read the text out
of C-1 to C-4; do not reword it in the suite. Nothing is **settled** by
a number except the two it reads out: `H150_COUNT` stays 8, and AC-3's
count is 5. Nothing is **oracle-free**: no suite can test that a model
obeys the text, and DV-2 is the one observation of that.

**C-7. Assertions that pass on arrival.** Written as C-1 to C-4 say,
each new real-tree assertion fails in RED, because the text is not there
yet: C-1's and C-4's lines are absent, the extract has 12 lines and not
16, and the end-report region has no line beginning `- **`. RED confirms
that in the handoff, assertion by assertion. One that passes on arrival
(for example a separate check that an original stop item is still
present) is owed its own mutation by `rules.md`, so RED does not add
one: the whole-extract comparison already covers it, and DV-1 shows it.

## Deferred verifications

**DV-1. The defect put back.** With the second line of the `BLOCKED`
item deleted from the real `complete-story.md`, AC-2's whole-extract
assertion over the real tree **must** fail, and the suite must be green
again once the file is back. This is the story's one "defect put back",
and its probe against a real line of the tree. RED cannot run it to its
end: in RED the two added items are absent, so the extract differs
before anything is mutated. **Owner: GATES.**
`bash scripts/mutate.sh .claude/commands/complete-story.md '/^  .BLOCKED. for anything other than a tool you can install;$/d' -- bash scripts/selftest.sh procedure`
The expression matches exactly one line of the file on `c21dc93`
(`grep -c`, 2026-12-25); the dots stand for the two backticks. Paste
here, as a block: the failing assertion's name, the suite's count line,
and the line `mutate.sh` prints when it has restored the file.

**DV-1, run 2026-12-25 at GATES: caught, by exactly one assertion.**

    === mutate: .claude/commands/complete-story.md (1 line(s) changed by /^  .BLOCKED. for anything other than a tool you can install;$/d) ===
        FAIL HARNESS-164 AC-2: h164_stop_problems over the real tree prints nothing: the stop list is C-2's text exactly, eight items and nothing else
             expected:
             actual:   .claude/commands/complete-story.md: its stop list differs at line 5: has [- the epic's done-when needs something no story so far delivers, so this story], wants [  `BLOCKED` for anything other than a tool you can install;]
    procedure: 785 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_complete-story.md.20261225T050953Z.1492.bak) ===

With the file back, `attest.sh check` calls the record of
`selftest.sh procedure reporting floors` (786, 53 and 9 passed) `fresh`: the
tree is the one that run passed on.

**DV-2. One run from the middle, observed.** No suite can show that an
orchestrator follows C-1 and C-3, and the run that plans this story
cannot show it either: a command's text is expanded when it is typed,
so a `/complete-story` typed before GREEN has written the new text runs
the old one. So the order is fixed. This story goes PLANNED → RED and
RED → GREEN with `/advance-story HARNESS-164`, twice. When the second
has ended, the story is at GREEN, the GREEN dispatch's closing run is
recorded, and the new text is on disk in this checkout. The user then
types `/complete-story HARNESS-164`. Three things **must** hold:
(a) the command text that session received holds the line that begins
`**Start where the story is.**`; if it does not, the client loaded the
command before GREEN wrote it, nothing was observed, and the session
says so and stops for the user to type it again in a new session;
(b) no second GREEN dispatch is made: under `**Resolved:**` in
`## Model guidance` there is exactly one `GREEN` line before the first
`GATES` or `DIFF-REVIEW` line, unless a diff-review finding routed one;
(c) the end report carries C-3's five labelled lines, in C-3's order,
between the PR link and the next action.
Either of (b) and (c) can fail, and a failure is a finding against the
text, recorded here as it happened. One run is one observation, not a
proof. **Owner: REVIEW.** The session that ran the command pastes here,
as a block, the five lines of the report as sent and the `Resolved:`
lines, in a commit to the open PR that changes this file only.
`check-boundaries.sh` runs before that report exists and cannot wait
for this entry: it reads this section as a whole and is satisfied by
DV-1's and DV-3's blocks. So this entry is the orchestrator's to keep,
and REVIEW → DONE does not close the story while it is empty.
If the user drives the rest of the story a phase at a time instead, this
entry cannot run: write that it is given up and why, in the word
`check-boundaries.sh` looks for, and name HARNESS-165's first run from
the middle as the observation that replaces it.

**DV-2, run 2026-12-25 at REVIEW: all three hold.** The user typed
`/complete-story HARNESS-164` with the story at GREEN. (a) The text the session
received held the line beginning `**Start where the story is.**`. (b) One
`GREEN` line stands before `DIFF-REVIEW`, and it is the dispatch made under
`/advance-story`, before this command was typed. (c) The report's five lines,
written here first and sent with the same words, between the PR link
(https://github.com/ryanczhang7/agentic-dev-harness/pull/259) and
`plan.sh after`'s output:

    - **Tests:** 64 new ones: 42 in `procedure.test.sh` and 22 in `reporting.test.sh`. AC-1 (picks up mid-story) has 17, AC-2 (stop list) 17, AC-3 (end report) 22 and AC-4 (names `/advance-story`) 4; the other 4 are shared samples. AC-5 (nothing else broke) is the nine suites that mention the command, all passing.
    - **Deferred verifications:** DV-1 (GATES) passed: with a stop reason deleted, exactly one test failed. DV-2 (REVIEW) passed: this run got the new text, repeated no finished work and sent this report. DV-3 (GATES) passed: `/advance-story`, the shared procedure and `plan.sh` are unchanged.
    - **Changes of course:** none.
    - **Review:** Ship, with three optional findings, all routed RED and left for a follow-up story. 1: the end-report test misses an extra line that isn't bold. 2: a closed story should be pointed at `plan.sh after`. 3: a resumed story isn't told where its current phase's own steps are.
    - **Gates:** passed, but none of the 7 is set up here (0 ran), so the self-test is the evidence: 14 of 14 selected suites passed. No gate failed on the way. Left out: the full 38-suite run, which CI does on the PR.

The `Resolved:` lines, each cut after the model:

    - PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`)
    - PLANNED, the re-plan (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`)
    - RED (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`)
    - GREEN (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`)
    - DIFF-REVIEW, round 1 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`)

One observation, not a proof. The session that ran it had also driven the
earlier phases, so it knew the story; a fresh session has not been observed.

**DV-3. The story's diff leaves the other files alone.** AC-4 says the
one-phase command is not changed, which is a claim about this story's
diff and not about the tree, so no suite can hold it. Both commands
**must** hold, on the tree GATES judges:
`git diff --exit-code "$(git merge-base origin/main HEAD)" -- .claude/commands/advance-story.md .claude/harness/procedure.md scripts/plan.sh`
exits 0 and prints nothing, and
`git diff -U0 "$(git merge-base origin/main HEAD)" -- .claude/commands/complete-story.md | grep '^@@'`
prints three hunk headers whose old-file line numbers are 27 or later
(the frontmatter, the `Story:` line and the two `!` lines are lines 1 to
12). Measured on the scratch copy that C-5 describes: `-27,0`, `-148`
and `-156,3`. RED cannot run it: its diff holds no change to the command
yet. **Owner: GATES.** Paste both outputs here, as a block. No mutation.

**DV-3, run 2026-12-25 at GATES: both hold.** The first command exits 0 and
prints nothing; the second prints three hunks, none above old line 27:

    exit 0
    @@ -27,0 +28,14 @@ test-developer brief is in `PLANNED`).
    @@ -148 +162,5 @@ Stop and ask the user only when:
    @@ -156,3 +174,15 @@ an assertion that it passed.

Budget (`rules.md`, "Mutation work per story"): one mutation, DV-1. It
is the "defect put back" for the central claim, that no stop condition
can be dropped unseen, and it mutates a real line of the tree, which is
what a rule over the tree owes. No test of this story is written against
text that already exists (C-7), so nothing more is owed. DV-2 and DV-3
mutate nothing.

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

Planned by `bash scripts/plan.sh write HARNESS-164` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-161 to 168 from the runtime audit, round 2 (group A, hook failures; group B, the small-risk items), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
- PLANNED, the re-plan (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. The orchestrator checked C-2's two baselines (`cksum` 2735853091 over the file, 3868551236 over the block).
- RED (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- GREEN (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override. Its result is under `## Notes`, "GREEN, 2026-12-25".
- DIFF-REVIEW, round 1 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override.

## Out of scope

- **`scripts/plan.sh`.** What it recommends is HARNESS-165. Until that
  lands, its in-flight line still says "complete-story drives a cycle
  from the start" (Contract C-5).
- **A pause inside `/complete-story`**, by flag or by default. Context
  says why. If the user wants one, it is a new story and a new decision.
- **Making every red gate a stop.** Not what the command does today and
  not what this story plans; `## Notes`, question 1, puts it to the user.
- **`procedure.md` and `advance-story.md`.** The per-phase procedure is
  the same for both commands and does not change (DV-3).
- **What happens at REVIEW.** PR feedback and closing after the merge
  stay with `/advance-story`; this command reports and stops there.
- **A placeholder in the added text.** `H150_COUNT` stays 8.
- **Bootstrap and many-criteria stories.** `plan.sh` keeps them on
  `/advance-story` (HARNESS-165, AC-2).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Static assertions over prompt text (Contract C-6: every oracle mechanical).
Each guard is one function, run over the real tree and over fixtures built
from the contract's text with one thing changed.

| AC | Suite | Guard | Real tree | Controls |
|---|---|---|---|---|
| AC-1 | `procedure` | `h164_start_problems`: each of C-1's 11 lines once as a whole line, then all together, in order, as one paragraph | 1 | clean; each line removed (11); two sentences swapped; a line inserted; a line appended; a longer line; a line twice |
| AC-2 | `procedure` | `h164_stop_problems`: the extract against C-2's 16 lines, whole; reports the first line that differs | 1 | clean; today's list; each of the 8 items removed; half the `BLOCKED` item; an "unless"; a reordering; a ninth item; no opening line; no closing line; a second list |
| AC-4 | `procedure` | `h164_one_phase_problems`: C-4's line once as a whole line | 1 | clean; missing; twice; longer |
| AC-3 | `reporting` | `h164_report_problems`: the region holds C-3's 15 non-blank lines once each, in order, and exactly 5 lines beginning `- **` | 1 | clean; each of the five removed; each other line but the first removed (9); a sixth; two swapped; a line above the region; a longer line; no region |
| AC-4, AC-5 | the nine suites | existing assertions, none edited; floors 744 to 786 and 31 to 53 | | |

One more assertion per suite covers a missing file. AC-3's "last paragraph"
clauses are the `reporting` suite's existing complete-story row.

## Handoff: RED -> GREEN

Written by the RED `test-developer` dispatch, 2026-12-25, on `9f5b53b` plus
this phase's edits.

**Command:**

    bash scripts/selftest.sh procedure reporting floors

**The recorded runs** (`scripts/attest.sh`, Windows host, local; tree
`4850675b817cb2d14a6ee6b5c9ee186d9de5c698`):

    bash scripts/selftest.sh procedure reporting floors
      last: 2 of 3 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261225T034925Z.378.log (69s, exit 1)
      procedure: 783 passed, 3 failed
      reporting: 52 passed, 1 failed
      floors: 9 passed, 0 failed
    bash scripts/gates.sh --fast
      last: All required gates passed (0 ran, 5 unconfigured, 0 known).
      log:  .claude/state/attest-logs/20261225T035035Z.425.log (0s, exit 0)

`gates.sh --fast` judges nothing here: no gate is configured.

**What fails, and why it is the right failure.** Four assertions, the four
new real-tree ones, each because the text is not in the command yet. None
passed on arrival (C-7). Titles shortened after the colon:

    HARNESS-164 AC-1: h164_start_problems over the real tree prints nothing: ...
      actual: .claude/commands/complete-story.md: does not carry exactly once, as a whole line: **Start where the story is.** The block printed above is the one that
              (and one such line for each of the other ten lines of C-1)
    HARNESS-164 AC-2: h164_stop_problems over the real tree prints nothing: ...
      actual: .claude/commands/complete-story.md: its stop list differs at line 10: has [- something outside the story is broken and fixing it would exceed this scope.], wants [- something outside the story is broken and fixing it would exceed this scope;]
    HARNESS-164 AC-4: h164_one_phase_problems over the real tree prints nothing: ...
      actual: .claude/commands/complete-story.md: does not carry exactly once, as a whole line: To move one phase and stop, the user runs `/advance-story <id>` instead.
    HARNESS-164 AC-3: h164_report_problems over the real tree prints nothing: ...
      actual: .claude/commands/complete-story.md: its end report does not carry exactly once, as a whole line: At the end, report the PR link first, then these five lines, each as short
              (and one for each other line of C-3 but the last two, which are there today)
              .claude/commands/complete-story.md: its end report has 0 lines beginning `- **`, wants exactly 5

Both suites also sit below their new floors, because `selftest.sh` counts
passes. That ends with GREEN.

**Files touched:** `.claude/tests/procedure.test.sh` and
`.claude/tests/reporting.test.sh` (one block each, before `summary`),
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, this file. No
existing assertion edited or removed. No contract block amended.

**The target is reachable.** In a scratch clone, C-1 to C-4 were cut out of
this file by script and put into the command, nothing retyped. The result is
190 lines and 12,404 bytes, C-5's figures, with DV-3's three hunks (`-27,0`,
`-148`, `-156,3`). Over it:

    procedure: 786 passed, 0 failed
    reporting: 53 passed, 0 failed
    floors: 9 passed, 0 failed

**Literals checked.** The suite's new stop list has `cksum` 3868551236 (854
bytes) and its old one 2735853091 (631), C-2's two numbers. Its C-1 lines
equal the contract block by `cmp`, and its C-3 lines equal the block's
non-blank lines.

**The controls, and what earned them.** 38 of the 42 new `procedure`
assertions and 20 of the 22 new `reporting` ones are controls that pass now;
the rest are the four red ones and each suite's missing-file case. Unlike a
suite that fails at import, they have run. Each guard was broken three ways
in copies in the scratch clone, over the compliant command file:

| Break | `procedure` | `reporting` | What went red |
|---|---|---|---|
| none | 786 / 0 | 53 / 0 | nothing |
| guards always silent | 750 / 36 | 33 / 20 | every control that expects a report line, and nothing else |
| guards always print a line | 744 / 42 | 31 / 22 | every new assertion, so the clean fixtures too |
| part of a line matches; order and count unchecked | 781 / 5 | 44 / 9 | `procedure`: swapped, inserted, appended, longer (AC-1), longer (AC-4). `reporting`: the five items, sixth, swapped, above the region, longer |

Expected values for GREEN to confirm against the shipped text:

| Control | Expected |
|---|---|
| today's six-item list | differs at line 10, full stop against semicolon |
| an item removed | differs at that item's first line: 3, 4, 6, 8, 9, 10, 11, 13 |
| the `BLOCKED` item's second line removed | differs at line 5 |
| "unless", reordering | line 8 |
| a ninth item | line 15 |
| a line of C-1 or C-4's line removed | exactly 1 report line |
| one of the five report lines removed | 3 lines: its two, and a count of 4 |
| a sixth report line | 1 line, a count of 6 |
| `$ARGUMENTS[0]` in the file (existing) | 8 |

**C-5's callers, checked again:** `grep -l complete-story .claude/tests/*.sh`
gives the same nine suites. Only `procedure`, `reporting` and `floors` were
run here; the other seven are C-5's measurement, not repeated.

**Declined.** DV-1 and DV-3 are GATES' and DV-2 is REVIEW's. None was run on
this tree. DV-1's expression was rehearsed in the scratch clone only: one
failure, the AC-2 real-tree assertion (`procedure: 785 passed, 1 failed`),
file restored. That is a prediction for GATES, not its result.

**Not run:** no `mawk` on this host. The new code calls no awk; it is bash
only (`mapfile`, `case`, `[ = ]`). `check-sigpipe.sh` and
`check-grep-count.sh` report 0 findings.

**Traps for GREEN.**

- Copy C-1 to C-4 out of this file by script, less four spaces. A rewrapped
  line fails: every needle is a whole line.
- C-1 stands alone: a blank line before and after it, nothing inside it.
  C-4 is a paragraph of its own after it.
- The sixth stop item's full stop becomes a semicolon.
- C-3's last three lines stay one paragraph and the last of the file.
- C-3 holds the one `$ARGUMENTS[0]` that replaces today's; the added text
  says `<id>`. The count stays 8, and `$1` is refused.
- A second line exactly `Stop and ask the user only when:`, or an earlier
  line beginning `At the end, report`, moves an extract.
- Nothing above line 27 changes, nor `advance-story.md`, `procedure.md` or
  `plan.sh` (DV-3).
- `.claude/harness/VERSION` is GREEN's to raise from 184.

**Not constrained by a test:** that C-4's line comes directly after C-1's
paragraph, where in the file C-1's paragraph stands, and the blank lines
around the five report lines. The contract fixes all three.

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

**Round 1 (2026-12-25), tree at `987a0b6`.**

**The orchestrator's decision, 2026-12-25.** Finding 1 (Should fix, `RED`) is
**declined here**: nothing in the shipped file is wrong, no criterion is
unmet, and the review ships. It is a real gap in the suite, so it is recorded
in `## Notes` for a follow-up story with findings 2 and 3 (Nice to have,
`RED`), which are listed and not acted on. No route was followed, so there is
no return and no second round.

What this change does: `/complete-story`'s prompt gains a paragraph on continuing a story from the phase it is in, a line naming `/advance-story <id>` for a single phase, two more reasons to stop and ask the user, and a five-line end report. Two test suites pin that text as whole lines. The floors and the release number rise to match.

**Should fix:**

1. **The end-report check lets an extra line through** (`.claude/tests/reporting.test.sh`, `h164_report_problems`)
   - **What this is:** The check for AC-3. It looks for each of C-3's 15 lines once, in order, and counts the lines that begin `- **` (must be 5).
   - **Problem:** It never asks whether the region holds anything else. In the scratch clone I added each of these to the real `complete-story.md`, one at a time, and `reporting` stayed at `53 passed, 0 failed`:
     - after line 186, `- Time: how long each phase took.` (a sixth visible item, not bold);
     - after line 186, `* **Time:** how long.` (a sixth item with another bullet mark);
     - after line 175, `Skip any line that has nothing to report, and all five when the user is in a hurry.`
     
     The needle `- **` is narrower than "a list item", so the cap of five that AC-3's control names can be passed unseen. AC-1 and AC-2 both have a control for an added line; AC-3 has none.
   - **Fix:** In `.claude/tests/reporting.test.sh`, also require the region to hold exactly C-3's 15 non-blank lines (or compare the region whole, as `h164_stop_problems` does). Add one fixture control with an unbolded sixth item. The new real-tree assertion passes on arrival, so it is earned with one `mutate.sh` insertion on `.claude/commands/complete-story.md`. Floors rise in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`. AC-3's wording does not change: the region still "holds C-3's text as whole lines, in order".
   - **If we skip it:** A later edit can grow the report past five items, or add a sentence that excuses it, and the suite stays green. Nothing is wrong in the file today.
   - **Route:** RED

**Nice to have:**

2. **A closed story is pointed at the less useful command** (`.claude/commands/complete-story.md:37-38`)
   - **What this is:** C-1's last sentence, for a story at REVIEW or DONE: relay `bash scripts/plan.sh <id>` as printed, and stop.
   - **Problem:** For a DONE story that prints `HARNESS-174 is DONE. Nothing to drive; start the next story.` and then the whole model table (measured in the clone). It names no next story. `rules.md`, "Reporting to the user", says the next action after a story closes comes from `bash scripts/plan.sh after <id>`, which names `Next:` and its command.
   - **Fix:** Say `plan.sh after <id>` for DONE, in `.claude/commands/complete-story.md`, with the literal in `.claude/tests/procedure.test.sh` (`H164_START`) and Contract C-1 changed to match. AC-1's wording does not change.
   - **If we skip it:** A user who types the command on a closed story gets a correct but empty answer and has to run `plan.sh after` themselves.
   - **Route:** RED

3. **The paragraph does not say where the current phase's own steps are** (`.claude/commands/complete-story.md:28-36`)
   - **What this is:** C-1 says the printed block is the one that leaves the current phase, and to do "only what is missing" for the phase the story is in.
   - **Problem:** The steps a phase does are in the block that enters it. A story at GATES is shown GATES → REVIEW; the GATES-owned deferred verifications and `mutate.sh --check` are steps 2 and 3 of GREEN → GATES, which is not printed. Case: a session ends right after `phase.sh set <id> GATES`, with one deferred verification already pasted by an earlier phase and a GATES-owned one empty. `check-boundaries.sh` is satisfied by the one block (the story's own Notes say so), so only the reader can notice. The table does send the reader to `Deferred verifications`, which is why this is not higher.
   - **Fix:** One sentence in C-1 naming the earlier block (`--parts <the phase before>`), in `.claude/commands/complete-story.md`, with `H164_START` in `.claude/tests/procedure.test.sh` and Contract C-1 changed to match. No acceptance criterion changes.
   - **If we skip it:** A resumed story at GATES can open its PR with a GATES-owned verification unrun, if the reader does not look.
   - **Route:** RED

**The five places the GREEN dispatch noted, judged:**

1. *No fresh record, and what to do then.* Not a defect. The same file says it at lines 61-66 ("run the command itself, directly, only when the answer is not `fresh`"), and GREEN → GATES step 5 says it for the gate run. One wrinkle: "finish it before you leave it" and step 1, "Set the phase", give two orders for a stale GREEN record. Both end with a full gate run on the tree, and GREEN and GATES allow the same writes, so the result is the same. A wording change would be RED (test literal and C-1), with no criterion changed.
2. *Item 4 against the lines on a return to RED.* Present before this story; AC-2 pins item 4 unchanged. One real ambiguity sits in it: a review finding routed `RED` for a missing test, or a mechanical return (a reflow of a test file), is a return to RED where no test is "wrong", so a reader cannot tell whether to stop. The contract's table maps "a RED route" to item 4, so the plan assumes it stops. Settling that changes item 4, which is AMEND on AC-2. It is a question for a later story, not a fault in this diff.
3. *"Only when" is not every stop.* Present before this story. The list is of stops that ask; C-1's stop at REVIEW or DONE reports and asks nothing, as do the procedure's other stops (a `phase.sh` refusal, a dirty `mutate.sh --check`, a run found in flight). No contradiction is introduced. Rewording the opening line is AMEND on AC-2, which quotes it.
4. *DONE prints every block.* Not a defect. Confirmed: the first printed line is `procedure: printing every block: HARNESS-174 is in phase DONE, which has no block of its own`, then 782 lines. C-1's first sentence is untrue there, and for a bootstrap, chore or spike story, but the banner says so and C-1's last sentence is specific and comes after. A wording change would be RED.
5. *`plan.sh` is not in `allowed-tools`.* Present before this story: the file already calls `plan.sh models` and `plan.sh after`. This diff adds one more call on the REVIEW and DONE path. The fix is in the frontmatter, which DV-3 keeps out of this story's diff and the `procedure` suite pins, so it belongs to another story.

**Checked and found sound:**

- **The command read as its reader**, with the procedure blocks and `advance-story.md`, at each phase:
  - PLANNED: unchanged.
  - RED, handoff empty: the RED → GREEN block and C-1 both say RED is not finished; the brief is in `--parts PLANNED`, which the paragraph above C-1 names.
  - RED, handoff filled: no second dispatch.
  - GREEN, fresh: no dispatch; this run did exactly that (Notes).
  - GREEN, stale or no record: step 5.
  - GATES, review not begun: step 1.
  - GATES, review shipped with a self-test running: the review is not repeated, and the procedure's "ask `run-status.sh` once and stop" applies.
  - REVIEW and DONE: C-1 declines the printed REVIEW block plainly.
  - SCAFFOLD: neither C-1 nor the procedure names it; unchanged by this diff, and out of scope.
- **The two new stop items** match the procedure: step 1 of GATES → REVIEW for `AMEND`, and the adjudication rule ("an upheld `AC` claim still goes to the user").
- **The end report** keeps everything the old paragraph asked for, leads with the PR link, ends with `plan.sh after`, and `plan.sh after` does list the story under `In flight:` (measured).
- **Contract claims measured:** `plan.sh` output for a DONE story and for a story in flight is as C-1 and C-5 quote it.
- **AC-1, AC-2, AC-4 guards.** Whole-line and whole-extract comparisons; I found no edit inside what each criterion names that they miss. A sentence added outside the pinned paragraph or after the list's closing line passes (tried both), which is beyond what the criteria claim. The controls are real: each builds a fixture with one thing changed and expects one exact report line.
- **Counts.** 42 new assertions in `procedure` and 22 in `reporting`, matching the floors. Both suites pass in a fresh clone: `procedure: 786 passed, 0 failed`, `reporting: 53 passed, 0 failed`.
- **Portability.** The new test code uses bash only: no awk, grep or sed, so mawk against gawk does not arise. `mapfile` needs bash 4, as nine other places in the same suite already do. No commit is read, so a vendored copy works. `reporting`'s `load` does not strip a carriage return, where `procedure`'s does; that suite's existing whole-line needles have the same property, so a CRLF checkout gains no new exposure.
- **Other files.** `VERSION` 184 to 185; the two floor tables agree; no existing assertion is edited or removed.

Not checked: Linux and mawk were not run (this host is Git Bash only); the judgement there is from reading the code, which calls no external tool but `mkdir`.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-25T04:38:57Z
    commit: 177dae3 (working tree had uncommitted changes)
    tree:   c00819ce3dbbb715e02d48c928bda5a512b2488a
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


- Planned 2026-12-08 from the runtime audit, round 2, group B (CY2-1,
  decided item 12). Per-run cost added: none; a few static assertions in
  two suites that already run.
- The two added stop items are stops already, in `procedure.md` (GATES →
  REVIEW step 1, and the adjudication rules). They are added to the list
  so that the list is complete, not to add a stop.
- A question for the user, recorded so it is not decided silently: the
  audit's words are "a red gate". This story keeps today's rule, where
  only a gate failure that needs a product decision stops the run. If the
  user wants every red gate to stop it, C-2 changes before RED.
- **Re-planned 2026-12-25** against `c21dc93` (release 184) by a
  `lead-po` dispatch on the PLANNED row, before RED. The story was cut on
  `4986995` (release 165). What changed, and why:
  - **Placeholders.** HARNESS-150 (DONE) made the file's argument
    `$ARGUMENTS[0]` and has the `procedure` suite refuse `$1` and require
    exactly 8 `$ARGUMENTS[0]`. C-1 and C-4 named `$1`. They now say
    `<id>`, AC-3 names `bash scripts/plan.sh after $ARGUMENTS[0]`, and no
    HARNESS-150 assertion is edited. An argument typed with words after
    it is therefore no concern of the added lines.
  - **AC-2's control read git history.** `git show 4986995:...` works in
    CI (`fetch-depth: 0`) and not in a consuming project's vendored copy,
    and no suite reads a real commit. The six items are a literal in the
    suite, checked against a `cksum` taken here (C-2). AC-2 also said the
    six are "byte for byte" while C-2 changed one character; it now says
    which character.
  - **AC-4 compared with "the story's base".** No suite knows a base, and
    after the merge `main` is the base, so the control would pass on
    anything. The tree part is now the pins that already hold
    `advance-story.md` (HARNESS-136 AC-4, HARNESS-150 AC-1); the diff
    part is DV-3, run once at GATES. The frontmatter pin on
    `complete-story.md` is dropped as a new assertion: it would pass on
    arrival and owe a mutation, and other suites already hold its
    entries.
  - **AC-3 named a paragraph "that begins `At the end, report:`"**,
    which C-3 rewrites. It names the region from `At the end, report` to
    the end of the file, and requires the closing lines to stay the last
    paragraph, which is what the `reporting` suite already reads.
  - **C-1** lost "PLANNED → RED dispatch below" and gained the reason a
    mid-cycle start is safe (the printed block is the one that leaves the
    phase), the `exit:` clause, and "as printed" for `plan.sh`.
  - **C-2** lost "or a PR-feedback item": that arrives at REVIEW, where
    this command does not act.
  - **C-3** is written out whole, and its Gates line names each gate
    that failed on the way and what fixed it.
  - **C-5** is a measurement and no longer a job for RED: the nine
    suites pass, unedited, over the file with the new text.
  - **DV-2** could not observe what it said: `/complete-story` typed
    right after RED expands the old text. It now runs after GREEN, with a
    check that the session received the new text. DV-3 is new.
  - **AC-5** says no existing assertion is edited, where it said "except
    those C-5 lists".
- **For the orchestrator, about DV-2.** After RED → GREEN,
  `bash scripts/plan.sh HARNESS-164` will still recommend
  `/advance-story` (that is HARNESS-165's to change). For this story the
  next action to give the user at that point is `/complete-story
  HARNESS-164`, and the reason to say with it is DV-2. Do not type it or
  simulate it yourself: the observation is of a command the user typed.
- **The DV section avoids one word on purpose.** `check-boundaries.sh`
  accepts the section as soon as it holds the word it looks for in a
  waiver, anywhere, or one fenced or four-space block. Until an entry has
  its result, neither may appear in that section.
- **Question 1 for the user, open (asked at planning, 2026-12-08, and
  not yet answered).** The audit's words for the first stop are "a red
  gate". Today, and in this plan, a failing gate does not stop the run:
  it goes to a developer, who fixes it, and the run goes on; it stops
  only when the fix needs a product decision or the gate could not start
  (`BLOCKED`). This plan keeps that and adds the failed gate to the end
  report (C-3, the Gates line). The other answer is that every failing
  gate stops the run and asks. That brings back a pause on each such
  failure, which is the cost this story removes, and changes C-2's item
  2 and AC-2's expected text. It must be settled before RED, because the
  criteria freeze there.
  **Answered by the user, 2026-12-25: "Only when needed".** The plan
  stands as written; C-2 and AC-2 do not change.
- **RED, 2026-12-25 (orchestrator's check).** Both records `fresh`:
  `selftest.sh procedure reporting floors` exit 1, `procedure` 783 passed
  and 3 failed, `reporting` 52 and 1, `floors` 9
  (`20261225T034925Z.378.log`); `gates.sh --fast` exit 0 with no gate
  configured. The four red assertions are the four over the real tree, one
  per guard, each for the absence of C-1's, C-2's, C-3's or C-4's text. No
  existing assertion is edited or removed: the only lines the test diff takes
  away are the two floors, in two files.
  Auto mode refused one command of the dispatch, which wrote test code
  holding an `rm -f` of a fixture path; nothing of it ran, and the fixtures
  were redesigned to need no removal.
- **GREEN, 2026-12-25 (the dispatch's result, checked by the
  orchestrator).** `complete-story.md` holds C-1 (lines 28-38), C-4 (40),
  C-2 (153-168) and C-3 (174-190): 190 lines, 12,404 bytes, stop list
  `cksum` 3868551236, 854 bytes. `VERSION` is 185; `origin/main` is at 184.
  No test file changed. Three records, all `fresh` with `exit: 0` on tree
  `f4e6f446`; check each with its exact words:
  - `bash scripts/attest.sh check -- bash scripts/selftest.sh procedure reporting floors`:
    786, 53 and 9 passed, 0 failed.
  - `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh attest dispatch phase plan policy run-queue story`:
    265, 355, 158, 318, 44, 1048 and 103 passed, 0 failed, each at its
    floor (AC-5).
  - `bash scripts/attest.sh check -- bash scripts/gates.sh`: `All required
    gates passed`, with 0 ran and 7 unconfigured, so the suites are the
    evidence.
  Every control in the handoff's table gave its expected value.
- **What the GREEN dispatch noticed reading the whole command, for the diff
  review.** Nothing was changed for these; the contract pins the text.
  1. C-1 says a phase with no `fresh` record is not finished, and not that
     the missing step is then to run the command again rather than repeat
     the dispatch. `attest.log` is machine-local, so in another worktree
     every check answers `none`. The printed block does say it.
  2. Item 4 of the stop list (a return to RED stops) and the command's own
     lines on handling such a return, which name no stop, both predate this
     story.
  3. "Only when" is not every stop: C-1 stops at REVIEW and DONE, and the
     PLANNED bullet puts questions to the user.
  4. At DONE `procedure.sh` has no block and prints all of them, so C-1's
     last sentence arrives after much text that says otherwise.
  5. `plan.sh` is not in this command's `allowed-tools`; no command file
     lists it.
- GATES (2026-12-25): GREEN's full gate run stands, tree c00819ce; not run again.
- **`/complete-story HARNESS-164`, typed by the user at GREEN (2026-12-25).**
  The command text the session received held the line beginning `**Start
  where the story is.**` (DV-2 (a)). The three GREEN records answered
  `fresh`, `exit: 0`, and no GREEN dispatch was made.
- **Self-test at GATES (2026-12-25).** The three suites whose floors moved, each alone, then the `--changed` run; the last answers `fresh`:

      procedure rc=0: 1 harness suite(s) passed.
      reporting rc=0: 1 harness suite(s) passed.
      floors rc=0: 1 harness suite(s) passed.
      selftest: --changed — 14 of 38 suite(s) selected: attest dispatch doctor floors grep-count lib phase policy procedure reporting shipped-docs sigpipe story worktree
      exit:     0
      duration: 197s
      last:     14 harness suite(s) passed.
      log:      .claude/state/attest-logs/20261225T051249Z.5456.log
- **For a follow-up story, not in the backlog yet (2026-12-25).** From the
  diff review: `h164_report_problems` accepts an extra line in the end report
  that does not begin `- **` (finding 1); C-1 sends a DONE story to
  `plan.sh <id>`, where `plan.sh after <id>` names the next story (finding
  2); C-1 does not say that the current phase's own steps are in the block
  before the printed one, so a GATES-owned verification could be missed on a
  resume (finding 3). And from its judgement of the GREEN dispatch's point 2:
  whether a review finding routed `RED`, or a mechanical return, is a stop is
  not clear from item 4, and settling it changes AC-2's text.
- **DONE, 2026-12-25.** PR #259 merged as b35fc74. CI on 2774e75:
  `boundaries` 4 s, `gates` 2m49s, all 38 suites passed (11,616 assertions),
  no suite failed and nothing timed out. No comments or reviews on the PR.
  https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51731656256
