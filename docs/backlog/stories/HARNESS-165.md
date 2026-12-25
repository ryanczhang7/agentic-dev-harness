---
id: HARNESS-165
title: plan.sh recommends complete-story for a story in flight and for one with deferred verifications
slug: plan-sh-recommends-complete-story-for-a
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-165-plan-sh-recommends-complete-story-for-a
depends_on: [HARNESS-164]      # true ordering: the command has to say how it continues a story before plan.sh recommends it for one. HARNESS-164 is DONE (release 185). VERSION and the two floors files collide with HARNESS-166, 168 and 175, which touches: declares
touches: [scripts/plan.sh, .claude/tests/plan.test.sh, .claude/tests/phase.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the plan and phase suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 12
(evidence CY2-1), approved for planning on 2026-12-08. `scripts/plan.sh`
decides which command drives a story, and `phase.sh board`, `plan.sh
after` and every end-of-story report relay its answer. Today it answers
`advance-story` for every story past PLANNED and for every story with a
deferred verification, which is nearly every story: 120 `/advance-story`
invocations against 5 `/complete-story` since 12-04.

**Today (main at `19afabb`, release 185; re-read on 2026-12-25, the
story was first written against `4986995`), `cmd_next` in
`scripts/plan.sh`, line 253 to 307:**

- line 267 to 271: an unmet dependency answers `blocked`, before anything
  else, a DONE story included;
- line 273 to 276: a DONE story answers `none`;
- line 280 to 285: any phase other than PLANNED answers
  `advance-story` with "`<id>` is already in `<PHASE>`; advance it to
  `<NEXT>`. complete-story drives a cycle from the start.";
- line 289 to 292: a `bootstrap` story answers `advance-story`;
- line 293 to 296: a story with a non-empty `## Deferred verifications`
  answers `advance-story`, "Something has to stop in that phase and
  look.";
- line 297 to 303: a story with `AC_MANY` (6) or more criteria answers
  `advance-story`;
- line 305: otherwise `complete-story`.

`cmd_after` (line 763; the `In flight:` block is line 859 to 868, the
command on line 864) prints `/advance-story <id>` for every story in
flight, without asking `cmd_next`.

Since `4986995` `scripts/plan.sh` changed by twelve lines, none in
`cmd_next`: HARNESS-152 added the "new session" line to the `Next:`
block of `after`, and three comments were re-pointed.
`scripts/check-boundaries.sh` and `.claude/tests/boundaries.test.sh` have
not changed at all.

**After.** A story in RED, GREEN or GATES is recommended
`/complete-story`, which HARNESS-164 teaches to continue from the current
phase. A deferred verification is no longer a reason to stop. Bootstrap
stories and stories with six or more criteria stay on `/advance-story`,
in flight as well as at PLANNED. A story at REVIEW stays on
`/advance-story`, which closes it after the merge.

**Why dropping the deferred-verification reason is safe.** The reason
given today is that "something has to stop in that phase and look". Two
things already do, without a pause: the procedure has the owning phase
run each entry, and `check-boundaries.sh` refuses a PR whose `## Deferred
verifications` has neither a pasted result nor an explicit `WAIVED`
(`.claude/tests/boundaries.test.sh`, the block "a deferred verification
is discharged or waived, never just filed"). AC-4 does not take that on
trust: DV-2 removes the refusal from the real `check-boundaries.sh` and
watches that suite fail.

**What that check does and does not do (read at PLANNED, 2026-12-25;
PO decision D-2, decided by the user the same day: go ahead, and
HARNESS-175 makes the check judge each entry).** Block 3h judges the SECTION,
not each entry. `has_pasted_output` is true when any one line of the
section starts a fence or is indented by exactly four spaces, and
`has_waiver` when the word `waived` appears once. Run on two inputs of
my own against the real predicate: a section with two entries and one
pasted result passes, and so does a section whose only block is a
command the PO indented at planning time, with nothing run. So "the PR
is refused" holds for a section with no block and no waiver at all, and
that is the case DV-2 probes. Which entry ran is something only the
owning phase and the end report of `/complete-story` (HARNESS-164: each
entry's id and owner phase) show. C-4's line is worded to claim no more
than this.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command (`BOOTSTRAPPED=no`,
re-read 2026-12-25), so `required_gates: []` is right and no gate could
be named. The artifact is judged by `bash scripts/selftest.sh plan
phase`, and by `boundaries` for AC-4; CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (a story in flight is recommended the whole run)** — Given a
  story of type `feature`, `fix` or `chore` with fewer than 6 criteria,
  no unmet dependency, and `phase:` RED, GREEN or GATES, when
  `bash scripts/plan.sh next <id>` runs, then it prints Contract C-1's
  in-flight line: the command `complete-story` and the reason naming the
  phase. *Control:* the same call on `19afabb` prints `advance-story`,
  and DV-1 puts that answer back.
- **AC-2 (the exceptions are kept, in flight too)** — Given a
  `bootstrap` story at PLANNED, then the answer is today's bootstrap
  line, byte for byte; given one at SCAFFOLD or GATES, then
  `advance-story` with C-2's line. Given a story with 6 or more criteria
  at PLANNED, then today's many-criteria line, byte for byte; given one
  at RED, GREEN or GATES, then `advance-story` with C-2's line. Given a
  story that is not `bootstrap`, with fewer than 6 criteria, in a phase
  other than PLANNED, RED, GREEN, GATES, REVIEW and DONE, then
  `advance-story` with C-2's third line. Given any
  story at REVIEW, then `advance-story` with C-3's line. Given a DONE
  story, or one with an unmet dependency, then today's `none` and
  `blocked` lines, byte for byte. *Control:* a story with 5 criteria and
  one with 6, otherwise identical and both at GREEN, get different
  commands.
- **AC-3 (a deferred verification is not a reason to stop)** — Given a
  story at PLANNED with a non-empty `## Deferred verifications`, fewer
  than 6 criteria and type not `bootstrap`, when `plan.sh next <id>`
  runs, then it prints `complete-story` with C-4's line, which counts the
  entries and says who runs and who checks them. Given the same story
  with the section empty or holding only its template comment, then it
  prints today's ordinary-cycle line, byte for byte. *Control:* on
  `19afabb` the first prints `advance-story`.
- **AC-4 (the check this leans on exists)** — Given the `boundaries`
  suite, when it runs, then the assertions C-5 names pass: a story at
  REVIEW whose deferred verification has no result and no waiver is
  refused. This story changes neither `check-boundaries.sh` nor that
  suite. *Control:* DV-2.
- **AC-5 (the reports relay it)** — Given a backlog with one story in
  flight at GREEN and one at REVIEW, when `bash scripts/plan.sh after
  <id>` runs, then the `In flight:` block gives each story the command
  `cmd_next` gives it, `/complete-story` for the first and
  `/advance-story` for the second. Given `bash scripts/phase.sh board`,
  then each row carries the same command. Given `plan.sh models`,
  `write`, `conflicts`, `waves` and `plan.sh <id>`'s model plan, then
  their output for the suite's fixtures is byte for byte what `19afabb`
  prints. *Control:* on `19afabb` the `In flight:` block prints
  `/advance-story` for both.

## Contract

**Writes:** `scripts/plan.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

Pinned at PLANNED on 2026-12-25 against main at `19afabb`. In every block
`<TAB>` stands for one tab character, and a line is shown without its
trailing newline. No block waits on a question: the user answered Q-1
on 2026-12-25 and AC-2 now names the case (`## Notes`, D-1).

**C-0. Baseline: the lines that must not change.** Read out of
`scripts/plan.sh` at `19afabb`; RED reads them out of here and does not
re-derive them. "Today's line, byte for byte" in AC-2 and AC-3 means
these.

    blocked<TAB><id> is blocked: depends_on is not DONE —<deps>. Finish it first, or drop the dependency.
    none<TAB><id> is DONE. Nothing to drive; start the next story.
    advance-story<TAB><id> is a bootstrap story: SCAFFOLD writes source, tests and config with no failing test in front of any of it. Drive it a phase at a time.
    advance-story<TAB><id> has <n> acceptance criteria (6 or more). Size is the crudest signal here, but a cycle this wide is worth seeing between phases.
    complete-story<TAB><id> is an ordinary cycle: a contract to work from, <n> criteria, nothing deferred, no dependency waiting. Run it end to end.

`<deps>` is one ` <dep>` per unmet dependency, each with its leading
space, and ` <dep>(missing)` for one with no story file. `<n>` is the
count `cmd_next` already takes: lines of the whole file matching
`^[[:space:]]*-[[:space:]]*\*\*AC-`. The ordinary line keeps `1 criteria`
for a story with one; this story does not touch it.

**C-1. In flight.** File `scripts/plan.sh`, function `cmd_next <id>`,
reached as `bash scripts/plan.sh next <id>`. It prints one line,
`<command><TAB><reason>`, on stdout and exits 0; that shape does not
change. For a story at RED, GREEN or GATES that no earlier test in
C-order has answered:

    complete-story<TAB><id> is in <PHASE>; run it on to REVIEW from there. /advance-story <id> moves it one phase and stops.

`<PHASE>` is the story's `phase:` as written. The line does not mention
deferred verifications or the criteria count.

**C-2. In flight, kept a phase at a time.**

    advance-story<TAB><id> is a bootstrap story in <PHASE>; advance it to <NEXT>. SCAFFOLD has no failing test in front of it, so it is driven a phase at a time.
    advance-story<TAB><id> is in <PHASE> and has <n> acceptance criteria (6 or more); advance it to <NEXT>. A cycle this wide is worth seeing between phases.
    advance-story<TAB><id> is in <PHASE>; advance it to <NEXT>. /complete-story continues a story from RED, GREEN or GATES only.

The first is a `bootstrap` story in any phase but PLANNED, REVIEW and
DONE. The second is a story of another type with 6 or more criteria in
any phase but those three, SCAFFOLD included: AC-2 names RED, GREEN and
GATES for it, and a story of another type with 6 or more criteria at
SCAFFOLD is answered here, by C-order step 5, before the third line is
reached. The third is what is left, and AC-2 names it: a story that is
not `bootstrap`, has fewer than 6 criteria, and is in a phase other
than PLANNED, RED, GREEN, GATES, REVIEW and DONE. In practice that is
a `chore` at SCAFFOLD; a `phase:` no file defines lands there too. RED
pins the third line as written, citing AC-2. Today's line for that
case ("complete-story drives a cycle from the start") stops being true
when this story lands.

`<NEXT>` is what `next_phase <PHASE>` prints (the order in
`.claude/harness/phases.conf`: RED to GREEN, GREEN to GATES, GATES to
REVIEW), with two exceptions. For SCAFFOLD it is `GATES`: `next_phase`
leaves SCAFFOLD out of the order and prints nothing for it, so today a
story at SCAFFOLD is told "advance it to the next phase" (measured on a
scratch copy of this tree). For a phase `next_phase` prints nothing for
otherwise, it stays the words `the next phase`.

**C-3. At REVIEW.** Any type, any number of criteria:

    advance-story<TAB><id> is at REVIEW: its PR is open. Once it is merged, advance it to DONE.

`/complete-story` relays `bash scripts/plan.sh <id>` for a story at
REVIEW (`.claude/commands/complete-story.md`, "Start where the story
is"), so this is the line the user reads there, as
`  Recommended:  /advance-story <id>` and `  Because:      <reason>`.
`cmd_both` and `phase.sh show` print the reason whole after a prefix and
do not wrap it; neither changes.

**C-4. At PLANNED, with deferred verifications.** A story no earlier
test has answered, whose `## Deferred verifications` has content as
`has_content` in `plan.sh` judges it today: anything but whitespace once
HTML comments are removed. A fence, an indented line and plain prose are
all content; the template comment alone is not.

    complete-story<TAB><id> is an ordinary cycle: a contract to work from, <n> criteria, <k> deferred verifications, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.

`<k>` is the number of lines of that section, HTML comments removed
first with `strip_comments`, that match
`^[[:space:]]*(-[[:space:]]*)?\*\*DV-[0-9]`. Three forms of the phrase:

- `<k>` is 2 or more: `<k> deferred verifications, run by ...`;
- `<k>` is 1: `1 deferred verification, run by ...`;
- `<k>` is 0, the section having content but no such line:
  `deferred verifications, run by ...` with no number, so the line
  reads `... <n> criteria, deferred verifications, run by the owning
  phase ...`.

Everything else in the line is fixed. A story whose section is empty or
holds only comments gets C-0's ordinary line, "nothing deferred"
included.

Amended at PLANNED from the first draft, three reasons. (1) The count
was "lines that begin `**DV-`". Of the 162 stories on main whose section
has content, that reads 63 as zero, because 89 story files head entries
`- **DV-1`; with the optional dash it reads 12 as zero, all older
stories whose entries carry no id, and those get the numberless form.
(2) `1 deferred verifications` was wrong at the commonest count.
(3) "check-boundaries.sh requires pasted" claimed a check per entry;
block 3h judges the section (Context, D-2). A `**DV-` line inside a
fence is counted and one inside an HTML comment is not; C-4 applies only
at PLANNED, before any result is pasted, so a pasted line cannot inflate
it.

**C-order. The order of the tests in `cmd_next`.** First match answers.

1. an unmet dependency: C-0 `blocked`. Unchanged, and still first, so a
   story in flight with an unmet dependency (forced past the refusal of
   `phase.sh set`) is `blocked`, and so is a DONE story with one;
2. `phase:` DONE: C-0 `none`;
3. `phase:` REVIEW: C-3;
4. type `bootstrap`: at PLANNED C-0's bootstrap line, otherwise C-2's
   first line;
5. 6 or more criteria (`AC_MANY`, unchanged): at PLANNED C-0's
   many-criteria line, otherwise C-2's second line;
6. `phase:` RED, GREEN or GATES: C-1;
7. `phase:` PLANNED, or empty or absent, which `cmd_next` already reads
   as PLANNED: C-4 when the section has content, else C-0's ordinary
   line;
8. any other phase: C-2's third line (AC-2's clause for a story that is
   not `bootstrap`, with fewer than 6 criteria).

Two consequences, both intended. A PLANNED story with deferred
verifications and 6 or more criteria used to print the
deferred-verification line and now prints the many-criteria line: the
same command, a different reason. And the deferred-verification line of
today ("Something has to stop in that phase and look.") is printed for
no story.

**C-5. The assertions AC-4 names.** `.claude/tests/boundaries.test.sh`,
unchanged since `4986995`, the `describe` at line 898, "a deferred
verification is discharged or waived, never just filed". Its fixture
story is at REVIEW (`story_on_branch` defaults to it). Three assertions:

- line 950, `an explicit Owner: satisfies it`;
- line 961, `named, owned, and never run`, a `refused` on "no result and
  no waiver";
- line 1020, `AC-2: the 3h refusal is exactly the line the contract
  gives, naming what counts`, a `whole_line` on `WANT_3H` (line 106).

RED quotes the three names in the handoff, runs `bash scripts/selftest.sh
boundaries`, and confirms they pass with the suite untouched. DV-2 must
turn the second and third red; the first asserts the owner line and
stays green under that mutation.

**C-6. `cmd_after` and the board.** The `In flight:` block of
`bash scripts/plan.sh after [<id>]` calls `cmd_next` for each story in
flight and prints field 1 as the command. The line format does not
change: the label `In flight:` padded to 11 columns on the first line,
11 spaces on each later one, then `<id> (<PHASE>)  /<command> <id>` with
two spaces before the slash. A story in flight with an unmet dependency
is under `Blocked:`, as today, and never reaches this block.

`phase.sh board` and `phase.sh show` already take the command from
`plan.sh next` (`recommended()`, `scripts/phase.sh` line 184 to 186, and
line 172 to 175), confirmed at PLANNED by reading them and by running
the board on a scratch backlog. So `scripts/phase.sh` is not written.
RED confirms it the same way and says so in the handoff, or adds the
file to `**Writes:**` and `touches:` with a reason. No assertion in
`.claude/tests/phase.test.sh` reads the board's `NEXT` column today, so
AC-5's board clause is a new assertion there: the `NEXT` column of the
whole board, compared as one value, for a backlog holding at least a
story at GREEN, one at REVIEW and one at PLANNED.

"Byte for byte what `19afabb` prints" for `models`, `write`,
`conflicts`, `waves` and the model plan of `plan.sh <id>` is judged by
the assertions the suite already holds for them: RED edits none of them,
they all pass in RED and after GREEN, and the handoff says so with the
suite's count. None of those commands reads the command or the reason:
`story_walk` asks `cmd_next` only whether a story is `blocked`.

**C-7. Callers and holders, checked against the tree at `19afabb`.**
RED's handoff states it checked this list against the tree.

*Source that calls `cmd_next` or reads `plan.sh next`:*

- `scripts/plan.sh`: `cmd_both` (line 313; prints command and reason),
  `story_walk` (552; field 1, `blocked` only), `cmd_after` (795, the
  `Next:` block, command and reason; 843, `Alongside:`, command), and
  the `next)` dispatch (910). The `In flight:` block (864) is the new
  caller;
- `scripts/phase.sh`: `cmd_show` (172 to 175, command and reason),
  `recommended` (185) for `cmd_board`, and `cmd_set` at DONE (259),
  which prints the `after` report whole.

*Assertions that hold a line this story changes, all in
`.claude/tests/plan.test.sh`* (53 lines there name one command or the
other; these are the ones whose expected value changes):

- 430 and 431, T-11 at GREEN: AC-1;
- 448 and 449, T-13 with a deferred verification: AC-3 (its entry has no
  id, so the numberless form);
- 2527, 2574 to 2575 and 2585, story E listed under `Alongside:` as
  `/advance-story E` because of its deferred verification: AC-3;
- 2538, 2601 to 2602 and 2606, `In flight: D (RED)  /advance-story D`,
  the first inside the whole report `AFTER_A_BODY`: AC-5;
- 2690, R at RED (U at REVIEW keeps `/advance-story`): AC-5;
- 2754, W at GREEN: AC-5;
- the comments at 426 to 427, 445 to 446 and 2465 to 2477, which state
  the old rule.

Rewritten to the new answer; none is deleted. `C_REASON` (2515) and the
assertions at 473 to 486 hold C-0 lines and do not change.

*Other suites.* Searched `.claude/tests/**` for both command names, for
each reason string and for `In flight:`, `Recommended:`, `plan.sh next`,
`plan.sh after` and the board. `phase.test.sh` 171 holds
`Next:      /complete-story K-2`, a C-0 answer, and compares the DONE
report with what `plan.sh after` prints, so it follows the change by
itself. `reporting.test.sh` 692 quotes the sentence of
`complete-story.md` about `In flight:` and no command. `dispatch`,
`procedure`, `security-audit` and `rules-corpus.txt` hold the words
`bash scripts/plan.sh after` only. No other suite holds a changed line.

*Prose that states the old recommendation.* Only `scripts/plan.sh`
itself: the comments above the in-flight branch (line 278 to 279) and
above the PLANNED tests (287 to 288), which GREEN rewrites with the
code. `README.md`, `CLAUDE.md`, `rules.md`, `procedure.md`, the commands
(`plan-story.md`, `status.md`, `complete-story.md`, `advance-story.md`),
the skills and `lead-po.md` say that `plan.sh` recommends one or the
other and never say which for which story, so nothing outside
`touches:` has to change. `README.md` line 88 tells a new project to run
`/complete-story <bootstrap-id>`, which `plan.sh` contradicts before and
after this story; it is not this story's.

**C-8. Oracle partition.** Every criterion is **mechanical**: pin each
line exactly. The number 6 is **settled**: it is `AC_MANY` and does not
change. C-0's lines and C-5's assertion names are **settled**: read them
out.

**C-9. How RED pins a line, and what passes on arrival.** Two needles
here cannot fail, so neither is used alone. Today's in-flight reason
contains the word `complete-story`, and C-1's reason contains
`/advance-story <id>`: `assert_contains "... " "advance-story"` against
a story in flight passes before and after, which is what line 430 does
now. Compare field 1 whole (`cut -f1`) and the whole line with
`assert_eq`.

Assertions RED writes for C-0's lines (AC-2's "byte for byte" cases and
AC-3's empty and comment-only cases) pass on arrival, because that code
exists. RED puts them in one assertion over the whole output of the
eight calls, and earns it in RED with one mutation of one of those lines
through `bash scripts/mutate.sh scripts/plan.sh '<expression>' -- bash
scripts/selftest.sh plan`, pasted in the handoff. One, not eight: the
budget in `rules.md`, "Mutation work per story". The REVIEW row of the
board and the `U (REVIEW)` line keep `/advance-story` and are held
inside whole-value comparisons that are red in RED for their other
rows.

Amended in RED, 2026-12-25: "five calls" is eight. The five are one per
line of C-0; the other three are the comment-only section AC-3 names, a
story in flight with an unmet dependency (C-order 1), and one whose
`phase:` is empty (C-order 7). Still one assertion and one mutation.

**C-10. Floors and VERSION.** `.claude/tests/floors.conf` and the copy
of the table in `.claude/tests/floors.test.sh` say `plan` 318 and
`phase` 158 today. A floor is recorded in both files, so RED raises both
in the same commit, to the counts it measures, with the comment
`floors.conf` asks for. `.claude/harness/VERSION` is 185 today; GREEN
sets the next free release, 186 unless HARNESS-166, 168 or 175 has taken
it.

## Deferred verifications

Keep this section free of fences and of lines indented by four spaces
until a result is pasted, and do not write the waiver word block 3h
looks for unless an entry is being given up: either one satisfies the
check for the whole section (Context, D-2).

**DV-1. The defect put back.** With `cmd_next`'s in-flight branch
answering `advance-story` again, AC-1's assertion **must** fail. RED
cannot run this: in RED that is what the code does. **Owner: GATES.**
`bash scripts/mutate.sh scripts/plan.sh '<expression>' -- bash scripts/selftest.sh plan`.
The line does not exist until GREEN writes it. If GREEN writes C-1's
format as one literal, the expression is
`s/complete-story\\t%s is in %s; run it on/advance-story\\t%s is in %s; run it on/`;
otherwise GATES writes one that changes only C-1's command.
`mutate.sh` exits 3 and runs nothing when an expression changes nothing,
so a wrong guess shows. Paste the failing assertion and the restore line
here.


**DV-1 result (GATES, 2026-12-25): passed.** The planned expression changed
line 318 of `scripts/plan.sh` and no other; AC-1's three assertions went red,
with every assertion that relays the same answer:

    FAIL HARNESS-165 AC-1: a feature at RED is recommended complete-story, a deferred verification or not
    FAIL HARNESS-165 AC-1: a fix at GREEN is recommended complete-story
         expected: complete-story	Q-green is in GREEN; run it on to REVIEW from there. /advance-story Q-green moves it one phase and stops.|0
         actual:   advance-story	Q-green is in GREEN; run it on to REVIEW from there. /advance-story Q-green moves it one phase and stops.|0
    FAIL HARNESS-165 AC-1: a chore at GATES is recommended complete-story
    plan: 324 passed, 14 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_plan.sh.20261225T211948Z.530.bak) ===

**DV-2. The refusal this story leans on, probed on the real script.**
With the "no result and no waiver" refusal removed from
`scripts/check-boundaries.sh` (the real line, 635 at `19afabb`, the only
line of the file holding those words; not a fixture), the two refusal
assertions C-5 names **must** fail. If they pass, nothing stops a story
from reaching REVIEW with a deferred verification nobody ran, and AC-3's
change is not safe: stop, and return it to the user. RED could run it,
the script exists; it is owned later so that it runs against the tree
the PR merges. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/^    problem \("story \$sid: ## Deferred verifications has no result and no waiver\)/    ok \1/' -- bash scripts/selftest.sh boundaries`.
Checked at PLANNED on a stream, not on the file: the expression changes
line 635 and no other. Paste the failing assertions and the restore line
here.


**DV-2 result (GATES, 2026-12-25): passed, on a second expression.** The
planned one does not remove the refusal: it turns `problem` into `ok` and
keeps the words. Line 1020's assertion went red and line 961's stayed green:

    FAIL AC-2: the 3h refusal is exactly the line the contract gives, naming what counts
    FAIL AC-3 (d): and the refusal is AC-2's whole line
    FAIL HARNESS-062 AC-3: and the refusal is the whole 3h line
    boundaries: 748 passed, 3 failed

Line 961 stays green because the suite's `refused` helper looks for the
words anywhere in the output and for a non-zero exit, and its fixture exits
non-zero for another reason (no `## Gate results`). The condition above is
the refusal removed, so it was run again with the line replaced by `:`,
`s/^    problem "story \$sid: ## Deferred verifications has no result and no waiver.*$/    :/`,
which changes line 635 and no other. Both assertions C-5 names went red:

    FAIL named, owned, and never run
         expected a refusal saying: no result and no waiver
    FAIL AC-2: a result reported in prose with inline backticks is refused
    FAIL AC-2: the 3h refusal is exactly the line the contract gives, naming what counts
    FAIL AC-3 (d): output quoted in inline backticks within prose is refused
    FAIL AC-3 (d): and the refusal is AC-2's whole line
    FAIL HARNESS-062 AC-3: 'unwaived' is not a waiver, so the entry has no result and no waiver
    FAIL HARNESS-062 AC-3: and the refusal is the whole 3h line
    boundaries: 744 passed, 7 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_check-boundaries.sh.20261225T213944Z.1471.bak) ===

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is one more than the default, and the reason is that this
story removes a pause on the strength of a check in another script; the
probe is what shows that check fires. It shows the section-level refusal
and nothing finer. The mutation that earns the assertion passing on
arrival (C-9) is RED's, in the handoff, and is not an entry here.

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

Planned by `bash scripts/plan.sh write HARNESS-165` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Re-checked the plan against `19afabb`, rewrote the Contract, returned D-1 to D-3.
- PLANNED, second dispatch (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Applied the user's answers to D-1 to D-3 and planned HARNESS-175.
- RED (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- GREEN (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW, round 1 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.

## Out of scope

- **`.claude/commands/complete-story.md`.** HARNESS-164, which this story
  depends on.
- **`check-boundaries.sh` and its suite.** Read and probed, not changed.
- **`AC_MANY`.** Stays 6, in flight too (the user, 2026-12-25, D-3).
- **Asking the user which command to use.** `plan.sh` answers; that is
  its job.
- **Whether a story in flight may be driven by `/complete-story` at
  all.** Nothing refuses it today or after; this is a recommendation.
- **Making block 3h of `check-boundaries.sh` judge each entry.** It
  judges the section (Context, D-2). That is HARNESS-175, planned on
  2026-12-25 on the user's decision; this story goes first and does
  not wait for it.
- **`scripts/phase.sh`.** The board and `show` already relay
  `plan.sh next` (C-6).
- **`README.md` line 88**, which sends a bootstrap story to
  `/complete-story` against what `plan.sh` says, before and after.
- **A DONE story with an unmet dependency reading `blocked`** on the
  board. Today's order, kept (C-order, 1).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All in the two existing suites, at the level where the contract lives: the
real `scripts/plan.sh` and `scripts/phase.sh`, copied into a fixture
repository and run as commands. Every new comparison is a whole line (or a
whole report) with `assert_eq`; `next` lines carry the exit status too.

| Where | Assertions | Covers |
|---|---|---|
| `plan`, "which command to drive the story with" | T-11 at GREEN (2) and T-13, a deferred verification with no DV id (2), rewritten | AC-1, AC-3 |
| `plan`, new describe "HARNESS-165: a story in flight runs on to REVIEW, ..." | feature at RED (with a deferred verification), fix at GREEN, chore at GATES (3) | AC-1 |
| same | bootstrap at SCAFFOLD and at GATES with 6 criteria; 6 criteria at RED, GREEN and SCAFFOLD, 7 at GATES; a chore at SCAFFOLD; a phase no file defines (8) | AC-2, C-2 |
| same | 5 criteria against 6, both a `fix` at GREEN (1) | AC-2 control |
| same | REVIEW: feature, bootstrap, 6 criteria (3) | AC-2, C-3 |
| same | 1 entry (`**DV-`), 2 entries (`- **DV-` and one indented in a fence, a third in a comment not counted), and 6 criteria beside one (3) | AC-3, C-4 |
| same | the eight lines that must not change, as one value (1), green on arrival | AC-2, AC-3, C-0 |
| `plan`, the `after` describe | nine assertions rewritten; one new, a whole report with stories in flight at GREEN, REVIEW and GREEN with 6 criteria, and a 6-criteria story alongside | AC-5 |
| `phase`, new last describe | the board's ID, PHASE and NEXT columns, header included, for GREEN, PLANNED and REVIEW (1) | AC-5 |
| `boundaries`, untouched | the three C-5 names | AC-4 |

## Handoff: RED -> GREEN

**State.** Only tests, floors and this story changed; `scripts/plan.sh` is as
it was. 21 assertions are new (20 in `plan`, 1 in `phase`), 13 are rewritten,
none deleted. 33 fail, each because `plan.sh` still gives the old answer.

**Commands.** The gates in `project.conf` are unconfigured here, so the suites
are the test command. `plan` alone takes three to four minutes on this host.

    bash scripts/selftest.sh plan phase floors
    bash scripts/selftest.sh boundaries sigpipe grep-count

**What GREEN must do.** Nothing below is a suggestion where a test compares a
line: the lines are C-0 to C-4, tab included.

1. `scripts/plan.sh`, `cmd_next`: the tests in C-order, with C-1 to C-4's
   lines. `strip_comments`, `has_content`, `section` and `next_phase` are
   there to use. `next_phase` prints nothing for SCAFFOLD, so `GATES` has to
   be said in `cmd_next`.
2. `scripts/plan.sh`, `cmd_after`, the `In flight:` block (line 864 today):
   field 1 of `cmd_next` in place of the literal `/advance-story`.
3. `scripts/plan.sh`, two comments that state the old rule: above the
   in-flight branch (278 to 279) and above the PLANNED tests (287 to 288).
4. `.claude/harness/VERSION`: 185 to 186, or the next free number if
   HARNESS-166, 168 or 175 has taken it.
5. If C-1's format is written as one literal, DV-1's expression in
   `## Deferred verifications` fits it: tried here on a stream of a scratch
   copy, it changed that one line and no other.

Not constrained: how `cmd_next` is laid out, where `<k>` is counted, whether
`<NEXT>` is a helper. `scripts/phase.sh`, `check-boundaries.sh` and the test
files are not to be written. `plan.sh` declares no exports; the surface the
tests pin is `next <id>` (one line, exit 0), `after [<id>]` and
`phase.sh board`.

**Why this is the right failure.** Every red assertion shows today's
`advance-story` line, or a report holding it, beside the wanted one; none is
an error or a timeout. Checked further than RED has to: on a scratch clone
with a reference `cmd_next` written from C-0 to C-4, the same test files gave

    floors: 9 passed, 0 failed
    phase: 159 passed, 0 failed
    plan: 338 passed, 0 failed

so the expected values are consistent with one another and reachable. That
clone is deleted and is evidence about the tests only; GREEN's own run is
what counts.

**The failures, pasted** (from the attested run's log; long lines whole, the
three `after A` reports cut to the lines that differ).

    floors: 9 passed, 0 failed
        FAIL HARNESS-165 AC-5: the board's NEXT column is complete-story at GREEN and PLANNED, advance-story at REVIEW
             expected: ID PHASE NEXT
             B-GREEN GREEN complete-story
             B-PLANNED PLANNED complete-story
             B-REVIEW REVIEW advance-story
             actual:   ID PHASE NEXT
             B-GREEN GREEN advance-story
             B-PLANNED PLANNED complete-story
             B-REVIEW REVIEW advance-story

    phase: 158 passed, 1 failed
    FAIL phase  did 158 units of work, below the floor of 159 in .claude/tests/floors.conf
        FAIL a story already in flight is run on to REVIEW
             expected: complete-story
             actual:   advance-story
        FAIL and the reason names the phase it is in
             expected: complete-story	T-11 is in GREEN; run it on to REVIEW from there. /advance-story T-11 moves it one phase and stops.
             actual:   advance-story	T-11 is already in GREEN; advance it to GATES. complete-story drives a cycle from the start.
        FAIL one carrying a deferred verification still runs end to end
             expected: complete-story
             actual:   advance-story
        FAIL and the reason names it, with no number when the entry has no DV id
             expected: complete-story	T-13 is an ordinary cycle: a contract to work from, 2 criteria, deferred verifications, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.
             actual:   advance-story	T-13 carries a Deferred verification, which names a control and the phase that must run it. Something has to stop in that phase and look.

        FAIL HARNESS-165 AC-1: a feature at RED is recommended complete-story, a deferred verification or not
             expected: complete-story	Q-red is in RED; run it on to REVIEW from there. /advance-story Q-red moves it one phase and stops.|0
             actual:   advance-story	Q-red is already in RED; advance it to GREEN. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-1: a fix at GREEN is recommended complete-story
             expected: complete-story	Q-green is in GREEN; run it on to REVIEW from there. /advance-story Q-green moves it one phase and stops.|0
             actual:   advance-story	Q-green is already in GREEN; advance it to GATES. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-1: a chore at GATES is recommended complete-story
             expected: complete-story	Q-gates is in GATES; run it on to REVIEW from there. /advance-story Q-gates moves it one phase and stops.|0
             actual:   advance-story	Q-gates is already in GATES; advance it to REVIEW. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a bootstrap story at SCAFFOLD is advanced one phase, to GATES
             expected: advance-story	Q-boot1 is a bootstrap story in SCAFFOLD; advance it to GATES. SCAFFOLD has no failing test in front of it, so it is driven a phase at a time.|0
             actual:   advance-story	Q-boot1 is already in SCAFFOLD; advance it to the next phase. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a bootstrap story at GATES is advanced one phase, as a bootstrap story even with 6 criteria
             expected: advance-story	Q-boot2 is a bootstrap story in GATES; advance it to REVIEW. SCAFFOLD has no failing test in front of it, so it is driven a phase at a time.|0
             actual:   advance-story	Q-boot2 is already in GATES; advance it to REVIEW. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a story with 6 criteria at RED is advanced one phase
             expected: advance-story	Q-six1 is in RED and has 6 acceptance criteria (6 or more); advance it to GREEN. A cycle this wide is worth seeing between phases.|0
             actual:   advance-story	Q-six1 is already in RED; advance it to GREEN. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a story with 6 criteria at GREEN is advanced one phase
             expected: advance-story	Q-six2 is in GREEN and has 6 acceptance criteria (6 or more); advance it to GATES. A cycle this wide is worth seeing between phases.|0
             actual:   advance-story	Q-six2 is already in GREEN; advance it to GATES. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a story with 7 criteria at GATES is advanced one phase
             expected: advance-story	Q-six3 is in GATES and has 7 acceptance criteria (6 or more); advance it to REVIEW. A cycle this wide is worth seeing between phases.|0
             actual:   advance-story	Q-six3 is already in GATES; advance it to REVIEW. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a chore with 6 criteria at SCAFFOLD is answered by its count
             expected: advance-story	Q-six4 is in SCAFFOLD and has 6 acceptance criteria (6 or more); advance it to GATES. A cycle this wide is worth seeing between phases.|0
             actual:   advance-story	Q-six4 is already in SCAFFOLD; advance it to the next phase. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a chore with 5 criteria at SCAFFOLD is advanced one phase, to GATES
             expected: advance-story	Q-chore is in SCAFFOLD; advance it to GATES. /complete-story continues a story from RED, GREEN or GATES only.|0
             actual:   advance-story	Q-chore is already in SCAFFOLD; advance it to the next phase. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a phase no file defines is advanced to the next phase, in those words
             expected: advance-story	Q-odd is in PARKED; advance it to the next phase. /complete-story continues a story from RED, GREEN or GATES only.|0
             actual:   advance-story	Q-odd is already in PARKED; advance it to the next phase. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2 control: at GREEN, 5 criteria and 6 get different commands
             expected: complete-story|advance-story
             actual:   advance-story|advance-story
        FAIL HARNESS-165 AC-2: a story at REVIEW is advanced to DONE once its PR is merged
             expected: advance-story	Q-rev1 is at REVIEW: its PR is open. Once it is merged, advance it to DONE.|0
             actual:   advance-story	Q-rev1 is already in REVIEW; advance it to DONE. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a bootstrap story at REVIEW gets the same answer
             expected: advance-story	Q-rev2 is at REVIEW: its PR is open. Once it is merged, advance it to DONE.|0
             actual:   advance-story	Q-rev2 is already in REVIEW; advance it to DONE. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-2: a story with 6 criteria at REVIEW gets the same answer
             expected: advance-story	Q-rev3 is at REVIEW: its PR is open. Once it is merged, advance it to DONE.|0
             actual:   advance-story	Q-rev3 is already in REVIEW; advance it to DONE. complete-story drives a cycle from the start.|0
        FAIL HARNESS-165 AC-3: one entry reads as 1 deferred verification, and the story runs end to end
             expected: complete-story	Q-dv1 is an ordinary cycle: a contract to work from, 5 criteria, 1 deferred verification, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.|0
             actual:   advance-story	Q-dv1 carries a Deferred verification, which names a control and the phase that must run it. Something has to stop in that phase and look.|0
        FAIL HARNESS-165 AC-3: two entries are counted under either heading, one inside a comment is not
             expected: complete-story	Q-dv2 is an ordinary cycle: a contract to work from, 2 criteria, 2 deferred verifications, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.|0
             actual:   advance-story	Q-dv2 carries a Deferred verification, which names a control and the phase that must run it. Something has to stop in that phase and look.|0
        FAIL HARNESS-165 AC-3: with 6 criteria too, the count is the reason, not the deferred verification
             expected: advance-story	Q-dv6 has 6 acceptance criteria (6 or more). Size is the crudest signal here, but a cycle this wide is worth seeing between phases.|0
             actual:   advance-story	Q-dv6 carries a Deferred verification, which names a control and the phase that must run it. Something has to stop in that phase and look.|0

        FAIL AC-1..AC-4: after A prints exactly the Contract's report for this backlog
             (report cut: expected /complete-story E and D (RED)  /complete-story D, actual /advance-story for both)
        FAIL AC-2: a disjoint startable story is listed under Alongside with its command (complete-story, its Deferred verification notwithstanding)
             expected: 1
             actual:   0
        FAIL AC-2: a story whose only overlap is with a DONE story is listed (DONE is not a member)
             expected: 1|0
             actual:   0|0
        FAIL AC-4: an in-flight story is named with its phase and /complete-story
             expected: 1
             actual:   0
        FAIL AC-4: the in-flight story is offered neither as Next nor Alongside
             expected: 0|0|1
             actual:   0|0|0
        FAIL after with no id prints the same report without the header, exit 0
             (the same report, the same two lines)
        FAIL after with an id that names no story prints the report without a header, exit 0
             (the same report, the same two lines)
        FAIL AC-4: several in-flight stories are one line each, continuation lines indented 11
             expected: 1|1
             actual:   0|1
        FAIL AC-5 control: with another story in E1 not DONE (W, GREEN), no audit is recommended
             expected: 0|0|1
             actual:   0|0|0
        FAIL HARNESS-165 AC-5: after gives each story in flight, and each one alongside, the command plan.sh next gives it
             expected: Next:      /complete-story K1
                        K1 is an ordinary cycle: a contract to work from, 1 criteria, nothing deferred, no dependency waiting. Run it end to end.

             Alongside: can start now, in parallel with K1 - no two of these, and no story in flight, declare a shared path:
                          /advance-story K2
                        To run them together, give each its own worktree (one worktree, one story):
                          git worktree add ../tmp.xEdZzaZw2P-K2 -b story/K2-fixture
                        then run its command from inside that worktree.

             In flight: W (GREEN)  /complete-story W
                        Y (REVIEW)  /advance-story Y
                        Z (GREEN)  /advance-story Z
             actual:   Next:      /complete-story K1
                        K1 is an ordinary cycle: a contract to work from, 1 criteria, nothing deferred, no dependency waiting. Run it end to end.

             Alongside: can start now, in parallel with K1 - no two of these, and no story in flight, declare a shared path:
                          /advance-story K2
                        To run them together, give each its own worktree (one worktree, one story):
                          git worktree add ../tmp.xEdZzaZw2P-K2 -b story/K2-fixture
                        then run its command from inside that worktree.

             In flight: W (GREEN)  /advance-story W
                        Y (REVIEW)  /advance-story Y
                        Z (GREEN)  /advance-story Z

    plan: 306 passed, 32 failed
    FAIL plan  did 306 units of work, below the floor of 338 in .claude/tests/floors.conf
    assertion floors: 1 of 3 suite(s) met their declared floor.
    2 of 3 harness suite(s) FAILED.

**Which criterion each new red assertion pins** is in its name (`HARNESS-165
AC-n`), and in `## Test plan`.

**Rewritten assertions: 13, none deleted.** All in
`.claude/tests/plan.test.sh`; "was" and "now" are the expected values. All 13
are red now.

| Assertion (new name) | Was | Now | AC |
|---|---|---|---|
| `a story already in flight is run on to REVIEW` (was `... advances one phase`), T-11 | contains `advance-story` | field 1 is `complete-story` | AC-1 |
| `and the reason names the phase it is in` (was `and names the phase it would move to`) | contains `GATES` | C-1's whole line for T-11 at GREEN | AC-1 |
| `one carrying a deferred verification still runs end to end` (was `so is one carrying ...`), T-13 | contains `advance-story` | field 1 is `complete-story` | AC-3 |
| `and the reason names it, with no number when the entry has no DV id` (was `and the reason names it`) | contains `Deferred` | C-4's whole numberless line | AC-3 |
| `AC-1..AC-4: after A prints exactly the Contract's report for this backlog` | `/advance-story E`, `In flight: D (RED)  /advance-story D` in the report | `/complete-story E`, `/complete-story D` | AC-3, AC-5 |
| `after with no id prints the same report without the header, exit 0` | same report value | same change | AC-3, AC-5 |
| `after with an id that names no story prints the report without a header, exit 0` | same report value | same change | AC-3, AC-5 |
| `AC-2: a disjoint startable story is listed under Alongside with its command (complete-story, ...)` (renamed) | one line `/advance-story E` | one line `/complete-story E` | AC-3 |
| `AC-2: a story whose only overlap is with a DONE story is listed (DONE is not a member)` | `/advance-story E` | `/complete-story E` | AC-3 |
| `AC-4: an in-flight story is named with its phase and /complete-story` (renamed) | `In flight: D (RED)  /advance-story D` | `... /complete-story D` | AC-5 |
| `AC-4: the in-flight story is offered neither as Next nor Alongside` | no `/advance-story D` as Next or Alongside, and the old In flight line | the same with `/complete-story D`, all three needles, or the two absences would check a command nobody prints | AC-5 |
| `AC-4: several in-flight stories are one line each, continuation lines indented 11` | `R (RED)  /advance-story R` | `R (RED)  /complete-story R`; `U (REVIEW)` keeps `/advance-story` | AC-5 |
| `AC-5 control: with another story in E1 not DONE (W, GREEN), no audit is recommended` | `W (GREEN)  /advance-story W` | `/complete-story W` | AC-5 |

The comments beside them were rewritten too. E was the only story whose
`Alongside:` command differed from `/complete-story`; with this change it no
longer does, so the new AC-5 report lists K2 (6 criteria) there as
`/advance-story K2`, to keep "its own command" pinned.

**Passed on arrival: one new assertion**, `HARNESS-165 AC-2, AC-3: blocked,
DONE, bootstrap, many-criteria and ordinary stories get the lines they always
had`, eight `next` calls compared as one value. Earned with one mutation:

    bash scripts/mutate.sh scripts/plan.sh 's/Size is the crudest signal here/Size is a crude signal here/' -- bash scripts/selftest.sh plan

It turned that assertion red and no other (the list of failing names differs
from the unmutated run's by that one):

        FAIL HARNESS-165 AC-2, AC-3: blocked, DONE, bootstrap, many-criteria and ordinary stories get the lines they always had
             expected (the one line that differs): advance-story	Q-six has 6 acceptance criteria (6 or more). Size is the crudest signal here, but a cycle this wide is worth seeing between phases.|0
             actual:                                advance-story	Q-six has 6 acceptance criteria (6 or more). Size is a crude signal here, but a cycle this wide is worth seeing between phases.|0

    plan: 305 passed, 33 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_plan.sh.20261225T194124Z.1237.bak) ===
      300:     printf 'advance-story\t%s has %s acceptance criteria (%s or more). Size is the crudest signal here, but a cycle this wide is worth seeing between phases.\n' \

`bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation;
nothing of a previous run is in the tree.` Two parts of whole-value
assertions are also true today and are held inside values red for their other
rows, as C-9 says: the REVIEW rows, and `/advance-story K2` and `Z`.

**Controls**, measured in RED (nothing fails at import here, every assertion
runs):

| Control | Wanted | Measured in RED |
|---|---|---|
| 5 criteria against 6, a `fix` at GREEN (AC-2) | `complete-story\|advance-story` | `advance-story\|advance-story` (red) |
| a comment-only section holding a `**DV-1` (AC-3) | the ordinary line | the ordinary line (green, earned above) |
| a commented `**DV-2` beside two real entries (AC-3) | `2 deferred verifications` | today's deferred line (red) |
| AC-1 and AC-5 on `19afabb` | `advance-story`, `/advance-story` for both | as pasted (red) |

GREEN confirms the red ones reach the wanted value.

**AC-5's unchanged commands.** The suite's assertions on `models`, `write`,
`conflicts`, `waves` and the bare form's model plan were not edited; all of
them pass here and passed with the reference `cmd_next`.

**AC-4.** `check-boundaries.sh` and `boundaries.test.sh` are untouched.
`VERBOSE=1 bash scripts/selftest.sh boundaries`, the C-5 names as printed:

        ok   an explicit Owner: satisfies it
        ok   named, owned, and never run
        ok   AC-2: the 3h refusal is exactly the line the contract gives, naming what counts
    boundaries: 751 passed, 0 failed

**C-7 checked against the tree.** Searched `scripts`, `.claude/hooks`,
`.github`, `.claude/tests`, the commands, skills, agents, harness files,
`README.md` and `CLAUDE.md` for `cmd_next`, `plan.sh next`, `plan.sh after`,
both command names and each old reason string. The list holds: `cmd_next` is
called at 313, 552, 795, 843 and 910 of `plan.sh` and nowhere else;
`phase.sh` calls `plan.sh next` at 172 and 185; the old reasons occur only at
282 and 294 of `plan.sh`; and the assertions that went red among the existing
ones are exactly C-7's. `phase.sh` need not change: the board's row for a
PLANNED story already reads `complete-story` through `recommended()`, and the
board assertion passed on the scratch clone with only `plan.sh` changed.

**Contract amended:** C-9, "five calls" to eight, with the reason there. No
criterion was questioned.

**Declined.** DV-1 and DV-2 were not run. Both are owned by GATES: DV-1's line
does not exist until GREEN writes it, and DV-2 is to run on the tree the PR
merges.

**Floors.** `plan` 318 to 338 and `phase` 158 to 159, in both files. The floor
counts passes, so until GREEN lands `selftest.sh` also prints `below the
floor` for both; that is not a further failure.

**Files touched:** `.claude/tests/plan.test.sh`, `.claude/tests/phase.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, this story.

**Attested runs**, on this tree (the hash leaves `docs/` out, so this
section could be written after them; `attest.sh check` with the same words
says `fresh`):

    run:      2026-12-25T20:02:53Z
    command:  bash scripts/selftest.sh plan phase floors
    tree:     3d49e8dc7ef4d8bea49c08c29cce6e851dfec4a5
    after:    3d49e8dc7ef4d8bea49c08c29cce6e851dfec4a5
    status:   ok
    exit:     1
    duration: 484s
    last:     2 of 3 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261225T200253Z.333.log

    run:      2026-12-25T20:10:58Z
    command:  bash scripts/selftest.sh boundaries sigpipe grep-count
    tree:     3d49e8dc7ef4d8bea49c08c29cce6e851dfec4a5
    after:    3d49e8dc7ef4d8bea49c08c29cce6e851dfec4a5
    status:   ok
    exit:     0
    duration: 957s
    last:     3 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261225T201058Z.39421.log

    run:      2026-12-25T20:26:56Z
    command:  bash scripts/gates.sh --fast
    tree:     3d49e8dc7ef4d8bea49c08c29cce6e851dfec4a5
    after:    3d49e8dc7ef4d8bea49c08c29cce6e851dfec4a5
    status:   ok
    exit:     0
    duration: 1s
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261225T202656Z.101244.log

Every gate is unconfigured in this repository, so the third says nothing
about the tests; the first two do. Every timing here is local, Windows host.

### GREEN: controls confirmed, and notes for GATES

Measured on a scratch fixture holding a copy of the shipped `scripts/plan.sh`
(`cmp` equal) and hand-written stories, not the suite's. The number after `C-`
is the criteria count for the first two; `C-cmt` holds only a comment with a
`**DV-1`, `C-dv` two entries and a commented `**DV-2`. Every control reaches the
wanted value of the table above; no divergence.

    complete-story	C-5 is in GREEN; run it on to REVIEW from there. /advance-story C-5 moves it one phase and stops.
    advance-story	C-6 is in GREEN and has 6 acceptance criteria (6 or more); advance it to GATES. A cycle this wide is worth seeing between phases.
    complete-story	C-cmt is an ordinary cycle: a contract to work from, 2 criteria, nothing deferred, no dependency waiting. Run it end to end.
    complete-story	C-dv is an ordinary cycle: a contract to work from, 2 criteria, 2 deferred verifications, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.
    complete-story	C-dv1 is an ordinary cycle: a contract to work from, 2 criteria, 1 deferred verification, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.
    complete-story	C-dv0 is an ordinary cycle: a contract to work from, 2 criteria, deferred verifications, run by the owning phase and checked by check-boundaries.sh (a result or a waiver in the section), no dependency waiting. Run it end to end.
    advance-story	C-rev is at REVIEW: its PR is open. Once it is merged, advance it to DONE.

The last block of `plan.sh after` on the same fixture:

    In flight: C-5 (GREEN)  /complete-story C-5
               C-6 (GREEN)  /advance-story C-6
               C-rev (REVIEW)  /advance-story C-rev

C-1's format is one literal: DV-1's expression, tried on a stream and not on
the file, changes that one line of `scripts/plan.sh` and no other. DV-1 and DV-2
were not run. `check-boundaries.sh` and every test file are as RED left them.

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

### Diff review, round 1 (2026-12-25)

Reviewer: fresh `lead-po` dispatch on the DIFF-REVIEW row, running as Fable 5.2 (`claude-fable-5-2`). No file changed, nothing committed, no phase set.

What this change does: `scripts/plan.sh next` now recommends `/complete-story` for a story at RED, GREEN or GATES, and for a PLANNED story that carries deferred verifications, counting the `**DV-n` entries in its reason. Bootstrap stories, stories with 6 or more criteria, stories at REVIEW and stories in any other phase stay on `/advance-story`, each with its own reason line. The `In flight:` block of `plan.sh after` prints the command `next` gives each story, where it used to print `/advance-story` for all of them.

What I checked: the whole diff `19afabb...HEAD` and the uncommitted story change, read against Contract C-0 to C-10. No finding.

- **Order of tests in `cmd_next`.** It matches C-order steps 1 to 8, and every printed line matches its contract block.
- **Callers.** I read each one: `cmd_both`, `story_walk`, the three call sites in `cmd_after`, and `cmd_show` and `recommended` in `scripts/phase.sh`.
  - Each takes field 1, or field 1 and the rest; the one-line `<command><TAB><reason>` shape is unchanged.
  - `story_walk` drops DONE and blocked stories before the `In flight:` block, so that block only ever prints one of the two commands.
  - The new `cmd_next` call there runs in a command substitution, so its `local k` cannot disturb the loop counter.
- **Prose.** Nothing in `README.md`, `CLAUDE.md`, `rules.md`, `procedure.md`, the commands, skills or agents states the old rule. The new REVIEW and "RED, GREEN or GATES only" lines agree with `.claude/commands/complete-story.md`, "Start where the story is".
- **Tests.** I looked for a branch that could break unnoticed and found none. Each of these has an assertion that compares the whole line:
  - REVIEW asked before type; type asked before the criteria count; the count asked before the phase;
  - SCAFFOLD advancing to GATES, and the "the next phase" fallback;
  - the three forms of the count (none, 1, 2 or more);
  - the count's anchor, optional dash and leading space, comment stripping, and its limit to the one section;
  - the command per story in the `In flight:` block (W, Y and Z get different commands).
- **Floors.** Counting the diff gives plan +20 (19 in the new describe, 1 for the `after` report) and phase +1, which is what `floors.conf` and `floors.test.sh` say.
- **Inputs of my own, in a scratch copy (since deleted).** All answered as the contract says:
  - a section with tab-dashed, dashed, indented and two-digit `**DV-` entries, plus a `* **DV-` and a `### DV-` line, counted 4;
  - a comment-only section read "nothing deferred"; an entry after an inline comment counted 1;
  - a `spike` at GREEN got `complete-story`; a bootstrap at RED got `advance-story` to GREEN;
  - `phase: IDLE` and `phase: green` got C-2's third line;
  - a story file with CRLF line endings at GREEN answered correctly;
  - `plan.sh after` and `phase.sh board` on that backlog gave each row the command `next` gave it.
- **The real tree, read-only.**
  - `plan.sh next HARNESS-165` prints `complete-story ... is in GATES`.
  - HARNESS-166 reads "3 deferred verifications" and HARNESS-175 reads 2, each matching the entry heads in its section.
  - `plan.sh after HARNESS-164` prints `In flight: HARNESS-165 (GATES)  /complete-story HARNESS-165`.
- **HARNESS-175's plan.** It does not contradict this story. It leaves `scripts/plan.sh` alone, says C-4's "(a result or a waiver in the section)" stays accurate, and declares the collision on `VERSION` and the two floors files in `touches:`. It says VERSION is 185 "today", which this story makes 186; its C-8 already says "the next free release".
- **DV-2's follow-up in `## Notes`.** The `refused` helper in `boundaries.test.sh` passes when the words appear on an `ok` line. That is in a suite this story does not write, and it is correctly left to HARNESS-175.

Not checked: I ran no suite, because a self-test was running in this worktree; the 338 and 159 counts and the DV-1 and DV-2 mutation outputs are taken from the story's records and the attested runs, not reproduced.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-25T21:16:28Z
    commit: 81517b6 (working tree had uncommitted changes)
    tree:   e6539734d0ee033cb3d0d3db4721b8e3eac290fa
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
  decided item 12). Per-run cost added: none. `cmd_after` calls
  `cmd_next` once per story in flight, which is one or two.
- The saving is the audit's estimate, 20 to 30 minutes a story, and no
  criterion depends on it. It is measured the way the audit measured it,
  from transcripts, after a few stories have run this way.
- It shared `scripts/plan.sh` and its suite with HARNESS-152, which is
  DONE. What collides today is `VERSION` and the two floors files, with
  HARNESS-166 and HARNESS-168 (`plan.sh conflicts`, 2026-12-25).
- **Re-planned 2026-12-25 against main at `19afabb`**, HARNESS-164 DONE
  at release 185, no story in flight. What was checked and how:
  `cmd_next`, `cmd_after`, `cmd_both`, `story_walk` and `phase.sh` read;
  today's answers printed from a scratch copy of the tree for fourteen
  fixture stories (every phase, both exceptions, an unmet dependency in
  flight and at DONE, a comment-only section); `has_pasted_output` run
  on two inputs; DV-2's expression run on a stream; every
  `## Deferred verifications` on main counted under three rules. No
  mutation was run against the tree, and no suite.

**PO decisions (2026-12-25).** D-1 to D-3 went back to the user through
the orchestrator, and the user decided all three on 2026-12-25, each as
recommended. The story was still PLANNED, so AC-2's new clause is a
criterion written before the freeze and needs no `## Amendments` entry.

- **D-1 (Q-1; decided by the user, 2026-12-25: `advance-story`). A
  story that is not `bootstrap`, at SCAFFOLD.** A `chore` may use
  SCAFFOLD. AC-1 names RED, GREEN and GATES and AC-2 named SCAFFOLD
  for `bootstrap` only, so no criterion said what it is told, and
  today's line for it becomes false. AC-2 now carries the clause:
  "Given a story that is not `bootstrap`, with fewer than 6 criteria,
  in a phase other than PLANNED, RED, GREEN, GATES, REVIEW and DONE,
  then `advance-story` with C-2's third line". The reason:
  `/complete-story` says it continues a story from RED, GREEN or GATES,
  and `procedure.sh` has no block for a chore at SCAFFOLD (it prints
  every block). The alternative, `complete-story` there, was not
  taken: it recommends a run the command does not describe. "With
  fewer than 6 criteria" is in the clause so that it cannot disagree
  with C-order: a story of another type with 6 or more criteria at
  SCAFFOLD is answered one step earlier, with C-2's second line (C-2,
  C-order 5), and AC-2's many-criteria clause is unchanged.
- **D-2 (decided by the user, 2026-12-25: go ahead, fix after). The
  check AC-3 leans on judges the section.** Context has the
  measurement. With two or more entries, one pasted result, or a block
  written at planning time, satisfies block 3h for all of them. Item
  12 is decided and this did not reopen it; it is the evidence under
  it, and it is weaker than "requires pasted". This story goes ahead
  with C-4 worded as it is, and HARNESS-175 makes 3h judge each
  `**DV-` entry. The alternative, holding AC-3 until that story lands,
  was not taken.
- **D-3 (decided by the user, 2026-12-25: keep 6). How much of the
  lever the six-criteria exception keeps.** Of the 40 stories
  HARNESS-130 to 169, 23 have 6 or more criteria and stay on
  `/advance-story` under AC-2, in flight too. Item 12 lists two
  changes and does not mention the count, and Out of scope keeps
  `AC_MANY` at 6, so the story matches the decided item; the audit's
  20 to 30 minutes a story does not say how many stories it counted
  on. `AC_MANY` stays 6, and the number is looked at again from the
  transcripts after a few stories have run this way. Dropping the
  count exception in flight, or raising the number, was not taken;
  either changes AC-2.
- **D-4 (decided, contract only). C-4's count and wording.** The count
  accepts `- **DV-<n>` as well as `**DV-<n>`, comments removed first;
  one entry reads `1 deferred verification`; the phrase says what block
  3h checks. Reasons and numbers in C-4.
- **D-5 (decided, contract only). The order of the tests.** REVIEW is
  asked before type and count, because AC-2 says "any story at REVIEW";
  the dependency and DONE tests stay first and in today's order, because
  AC-2 says their lines do not change; SCAFFOLD advances to `GATES` by
  name. C-order.
- **D-6 (decided). "Byte for byte what `19afabb` prints" in AC-5** is
  judged by the assertions the suite already holds for `models`,
  `write`, `conflicts`, `waves` and the model plan, none edited (C-6).
  RED cannot run two versions of the script side by side, and the
  baseline commit in AC-1, AC-3 and AC-5 was refreshed from `4986995`;
  `cmd_next` has not changed between the two.
- **Against the decided item (audit item 12, CY2-1).** Its three changes
  are all covered: in-flight stories (AC-1, AC-5), the deferred
  verification (AC-3, AC-4), and `/complete-story` accepting a story
  mid-cycle (HARNESS-164, DONE). Its stop conditions belong to that
  command and are untouched here. The gaps were D-1 to D-3, which the
  user closed on 2026-12-25.
- **HARNESS-175 and this story's pins (2026-12-25).** HARNESS-175
  rewrites block 3h of `scripts/check-boundaries.sh` and adds to
  `.claude/tests/boundaries.test.sh`. This story is meant to go first.
  If HARNESS-175 has merged before this story reaches GATES, re-read
  two things against the tree before running anything: DV-2's
  expression (it addresses the refusal by its four-space indentation
  and its words, and `mutate.sh` exits 3 if it changes nothing), and
  C-5's line numbers (the three assertion names stay; HARNESS-175
  keeps them, AC-4 there).
- RED (2026-12-25), checked by the orchestrator: the whole test diff read; all three attested runs `fresh`, none re-run. From the log: `plan` 306 passed, 32 failed, `phase` 158 passed, 1 failed, `floors` 9 passed; every failure shows the old `advance-story` answer beside the wanted one. `gates.sh --fast` exit 0 with 0 gates run, 5 unconfigured. `mutate.sh --check` clean.
- GREEN (2026-12-25), checked by the orchestrator: the whole diff read against C-0 to C-6; both attested runs `fresh`, exit 0, none re-run. Seven suites, 1266 assertions, 0 failed (`plan` 338, `phase` 159). `gates.sh` passed with 0 gates run, 7 unconfigured, so the suites are the evidence. An earlier closing run failed one `grep-count` assertion: the first DV count added a `grep -c ... || true` line, and that suite pins how many the tree has; the count is awk now. On the real tree `plan.sh next` answers `complete-story` for this story at GREEN.
- GATES (2026-12-25): GREEN's full gate run stands, tree e6539734d0ee033cb3d0d3db4721b8e3eac290fa; not run again. `mutate.sh --check` clean after three mutations (DV-1, DV-2 twice; the second DV-2 because the planned expression kept the refusal's words).
- Follow-up seen in DV-2, not this story's (`boundaries.test.sh` is out of scope): `refused` in that suite passes when the words are printed on an `ok` line, because its fixtures exit non-zero for a missing gate record. HARNESS-175 writes that suite and is the place for it.
- `selftest-needed.sh --floors` names `floors`, `phase` and `plan`. Not run one by one again: GREEN's attested seven-suite run holds all three, passing and at their floors, and `attest.sh check` calls it `fresh` on this tree.
- Self-test at GATES → REVIEW (2026-12-25), attested `fresh`, exit 0, duration 451s: `selftest: --changed — 17 of 38 suite(s) selected: dispatch doctor floors grep-count host-load lib phase phase-guard plan procedure refresh reporting rules-trim security-audit shipped-docs sigpipe worktree`; `17 harness suite(s) passed.` 3713 assertions, every floor met. Local, Windows host.
- DONE (2026-12-25): PR https://github.com/ryanczhang7/agentic-dev-harness/pull/260 merged as 9b33aa9. CI on ad56989: `boundaries` 4 s, `gates` 3m25s, all 38 suites, 11,637 assertions; the workflow sets no `timeout-minutes`, so no pass was near a limit. No PR comment or review.
