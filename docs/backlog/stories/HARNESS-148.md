---
id: HARNESS-148
title: A diff-review round takes one RED return, one GREEN dispatch and one re-review
slug: a-diff-review-round-takes-one-red-return
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-148-a-diff-review-round-takes-one-red-return
depends_on: []      # none. It shares procedure.md, the floors files and VERSION with HARNESS-147, 149 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/harness/procedure.md, .claude/skills/diff-review/SKILL.md, .claude/tests/procedure.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 5: "One
RED return and one re-review per diff-review round" (evidence CY2-5). The
decision is settled and this story implements it. The audit's figures are
evidence: the story does not depend on them (Contract C-6).

**Today (main at `4986995`, release 165; unchanged at `ad7e725`, release 166, Contract C-0).** `procedure.md`, GATES → REVIEW
step 1, routes each finding of a diff review by its label: "A `GATES`
finding ... is made in GATES by a feature-developer dispatch; the tree has
changed, so `bash scripts/gates.sh` runs again and these steps start over,
with a review of the fix. A `RED` finding, a test added or changed, is a
return to RED". It says nothing about a report that carries both, so each
goes round on its own: a GATES dispatch, a full gate run and a re-review,
then a return to RED, a GREEN, another full gate run and another re-review.
The audit's case is CAL-125: three review rounds and two returns to RED took
137 of its 301 minutes.

**After.** A report is taken as one round:

- all of its `RED` findings go in one return to RED;
- all of its `GATES` findings go in one feature-developer dispatch;
- when it carries both, the return to RED comes first, and the `GATES`
  findings go into the brief of the GREEN dispatch that follows it. That
  GREEN closes with one full gate run, and the GATES → REVIEW steps start
  over once, with one review of all the fixes.

**What stays exactly as it is.**

- Every finding is routed by its own label. The orchestrator still checks
  each label with `bash scripts/classify.sh` before acting, and still sends
  a label it cannot follow back to be relabelled.
- Every `RED` finding still gets its own `## Regressions` entry, `R-<n>`,
  with its adjudication record and the output that earns its test: a
  mutation, or the red it shows against the unfixed code.
- An `AMEND` finding is still a question for the user.
- The last review still reads the whole diff on the final tree, and the
  story still goes on only on `Verdict: Ship.`.

**Is anything weaker? No.** A `GATES` fix made in GREEN is written under the
same permissions (`rules.md`, the phase table: source, config, manifest,
docs, harness; tests frozen), by the same agent, on a row with the same
model (`models.conf`, GREEN and GATES). The full gate run and the review
that judged the fixes separately now judge them together, on the tree that
ships. And the order is the stronger one for a test: a `RED` finding's test
is written against the code *before* the `GATES` fix, so a test that pins
the same defect is watched to fail instead of passing on arrival.

The audit's own condition (its item 5 under "What would have to be true"):
a `GATES` fix cannot change what a pending `RED` test asserts. Here the
tests are corrected first and frozen, and the fix is then built against
them. If a fix cannot be made without a test being wrong, that is the
ordinary return to RED, as today.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh procedure`, which holds the route guard
(`route_problems`), and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1** — Given `.claude/harness/procedure.md`, when the route guard
  reads GATES → REVIEW step 1, then the step says that a report carrying
  both `GATES` and `RED` findings takes the return to RED first, and that
  its `GATES` findings are not dispatched in GATES but go into the brief of
  the GREEN dispatch that follows the return (Contract C-1), and the guard
  prints nothing. *Control:* step 1 as it is on `4986995` gives exactly one
  line,
  `.claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch`.
- **AC-2** — Given the same step, when the guard reads it, then it says
  that all of a report's `GATES` findings go in one dispatch and all of its
  `RED` findings in one return, and that each `RED` finding keeps its own
  `## Regressions` entry and its own earning output. *Control:* a fixture
  whose step says the combined round but drops the per-finding
  `## Regressions` clause gives exactly one line,
  `.claude/harness/procedure.md: step 1 does not keep one Regressions entry per RED finding`.
- **AC-3** — Given the same step, when the guard reads it, then it says
  that the GREEN which follows such a return is not the no-op GREEN the
  return section allows, because it has `GATES` fixes to make, and that it
  closes with the full gate run. *Control:* a fixture without that sentence
  gives exactly one line,
  `.claude/harness/procedure.md: step 1 does not say the GREEN after a combined round is dispatched`.
- **AC-4** — Given `.claude/skills/diff-review/SKILL.md`, when the guard
  reads the paragraph after the route table, then it says that a report
  with both `GATES` and `RED` findings is one round, the return to RED
  first, each finding still routed by its own label (Contract C-2).
  *Control:* the skill as it is on `4986995` gives exactly one line,
  `.claude/skills/diff-review/SKILL.md: does not say a report with GATES and RED findings is one round`.
- **AC-5** — Given the procedure suite before and after this story, when
  both run over the real tree, then every existing assertion over step 1
  holds with its needle unchanged: each finding carries a `Route`, the
  orchestrator follows and does not choose it, checks it with
  `bash scripts/classify.sh`, a `GATES`-only round is made in GATES and
  starts the steps over with a review of the fix, a `RED` finding is a
  return to RED with a `## Regressions` entry, an `AMEND` finding goes to
  the user, and the story goes on only on `Verdict: Ship.`.
- **AC-6** — Given a combined round, when the guard reads GATES → REVIEW
  step 1, then the step names where the carried `GATES` findings are
  recorded in the story: a line `Carried to GREEN:` in the return's
  `## Regressions` entry, naming them by their numbers in `## Diff review`
  (Contract C-1). And when the guard reads the RED → GREEN block of
  `.claude/harness/procedure.md`, the block GREEN's dispatch is built from,
  then it says to look for that line, read the findings it names from
  `## Diff review`, and put them in the feature-developer's brief (Contract
  C-10), so a fresh session running GREEN finds them. *Controls:* a fixture
  whose step 1 says the combined round but not where the findings are
  recorded gives exactly one line,
  `.claude/harness/procedure.md: step 1 does not say where a combined round's GATES findings are recorded`;
  and the RED → GREEN block as it is on `ad7e725` gives exactly one line,
  `.claude/harness/procedure.md: RED → GREEN does not read the GATES findings a combined round carried`.

## Contract

**Writes:** `.claude/harness/procedure.md`, `.claude/skills/diff-review/SKILL.md`, `.claude/tests/procedure.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen once the story
leaves PLANNED; this section is not.

**C-0. The tree this was pinned against.** Written against `4986995`
(release 165) and re-checked at PLANNED → RED against `ad7e725` (release
166), after HARNESS-147, 159 and 161 merged. Between the two commits
`procedure.md` changed in one hunk only, in the RED → GREEN block (two lines
added near line 173), so GATES → REVIEW step 1 is byte for byte what it was
and now sits at lines 306 to 340; the two sentences C-1 replaces are at
lines 333 to 337. `diff-review/SKILL.md`, `procedure.test.sh` and
`dispatch.test.sh` did not change at all. So "as it is on `4986995`" in
AC-1 and AC-4 names the text the tree still holds, and the control is the
real tree in RED. Nothing this story asks for is on `main` yet: none of the
needles in C-4 occurs in step 1 or in the skill's output section today
(checked with `grep -F`, zero hits each).

*C-1 below, superseded in part by diff review round 1, findings 1-3 (2026-12-08): the line is written in the last entry of the return, reads `Carried to GREEN: round <r>, findings <n>, <m>`, and carries only the `GATES` findings being fixed; with none, no line and an ordinary return. The quoted text below is what RED and GREEN built from; the tree holds the corrected wording.*

**C-1. `procedure.md`, GATES → REVIEW step 1.** Two sentences are replaced
and the rest of the step is untouched. Today (lines 333 to 337):

    A `GATES` finding (a Must fix in the code) is made in GATES by a
    feature-developer dispatch; the tree has changed, so
    `bash scripts/gates.sh` runs again and these steps start over, with a
    review of the fix. A `RED` finding, a test added or changed, is a return
    to RED, with a `## Regressions` entry.

After (wording is RED's to sharpen; the clauses, and the needles of C-4, are
not):

    Take a report as one round: all of its `GATES` findings go in one
    feature-developer dispatch, and all of its `RED` findings in one return
    to RED, each `RED` finding with its own `## Regressions` entry and the
    output that earns its test. With no `RED` finding, the `GATES` findings
    (each a Must fix in the code) are made in GATES by that dispatch; the
    tree has changed, so `bash scripts/gates.sh` runs again and these steps
    start over, with a review of the fix. A `RED` finding, a test added or
    changed, is a return to RED, with a `## Regressions` entry. With both,
    the return to RED comes first and the `GATES` findings are not
    dispatched in GATES: paste them whole into the brief of the GREEN
    dispatch that follows the return, and record which they are where
    that dispatch is built from: a line of its own in the return's
    `## Regressions` entry, `Carried to GREEN: findings <n>, <m>`, the
    numbers as `## Diff review` has them. That GREEN is never the no-op the
    return section allows, since it has fixes to make; it closes with the
    full gate run, and these steps then start over once, with one review of
    every fix.

Today's second sentence survives word for word. The first does not: its
subject becomes plural ("the `GATES` findings (each a Must fix in the code)
are made in GATES by that dispatch"), and everything from "; the tree has
changed" on is kept. That is safe because no suite holds a needle on the
reworded words against the real tree (C-7). The words the step may **not**
gain, because guards over the real step refuse them: `GATES row`,
`one named suite`, `stops that run first`,
`It comes before the self-test because`. The After text has none of them.
`procedure.sh`'s nine marker lines are untouched. The paragraph about a fix
routed while the self-test runs (step 2) is untouched: a combined round's
RED return is the "two dispatches" case that paragraph already describes.
"The full gate run" is GREEN's closing run as the RED → GREEN block now
describes it (HARNESS-147), which GATES does not repeat while its record is
fresh; step 1 names it and does not restate it.

**C-2. `diff-review/SKILL.md`.** The route table (lines 110 to 114) is
unchanged. Two sentences are added directly after it, in `## 4. Output`,
before "A Missing-test finding is `RED` by definition." (line 116):

    A report that carries both `GATES` and `RED` findings is one round: the
    orchestrator takes the return to RED first and gives the `GATES`
    findings to the GREEN dispatch that follows it. Each finding is still
    routed by its own label.

The reviewer's own work does not change: it labels each finding exactly as
today and does not group them. `## 5. What happens to a finding` is not
edited.

*C-3 below, superseded in part by diff review round 1, finding 2 (2026-12-08): the REVIEW → DONE block is edited after all, by one sentence: the REVIEW-row report is pasted into `## Diff review` as a further round, so its findings have numbers a `Carried to GREEN:` line can name.*

**C-3. PR feedback at REVIEW inherits this by reference.** The REVIEW → DONE
block already says "You follow and check each label as GATES → REVIEW step 1
says" (line 496). It is not edited.

**C-4. The guard.** A new function in `.claude/tests/procedure.test.sh`,
`round_problems <root>`, beside `route_problems` (HARNESS-101 AC-5, defined
at line 1871) and in its shape: one line `<path>: <reason>` per defect,
silent on a compliant tree, always returns 0, a compliant-by-construction
fixture and one regression per reason. It is the "route guard" the criteria
name.

*Why a sibling and not more lines inside `route_problems`.* The existing
compliant fixtures (`RT_STEP1_GOOD`, `RT_OUTPUT_GOOD`, lines 1927 to 2029)
carry no combined-round clause and no route table, so new needles inside
`route_problems` would add a line to the expected value of every existing
case, which AC-5 forbids. It is the reason the suite itself gives at lines
1792 to 1794 for keeping `route_problems` out of `procedure_problems`.

It reads the procedure through `procedure_view` (HARNESS-136 C-6) and step 1
through `gates_steps` and `rflat`, as `route_problems` does, so every needle
is matched against the step's lines trimmed and joined by one space: a
needle may span a line break in the file, and its backticks are part of it.

The reasons, byte for byte, and what prints each:

| Line | Printed when, in step 1 | Needles (all must be present) |
|---|---|---|
| R1: `.claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch` | any needle is missing, or there is no step 1 | `one feature-developer dispatch` · `one return to RED` · `the return to RED comes first` · `not dispatched in GATES` · `brief of the GREEN dispatch` |
| R2: `.claude/harness/procedure.md: step 1 does not keep one Regressions entry per RED finding` | R1 did not print, and any needle is missing | ``its own `## Regressions` entry`` · `the output that earns its test` |
| R3: `.claude/harness/procedure.md: step 1 does not say the GREEN after a combined round is dispatched` | R1 did not print, and any needle is missing | `never the no-op` · `fixes to make` · `closes with the full gate run` |

- R1 prints once however many of its needles are missing, and when it
  prints R2 and R3 are not evaluated. That is what makes AC-1's control
  "exactly one line": today's step has none of R1's, R2's or R3's needles.
  R2 and R3 are independent of each other, so a step missing both gives two
  lines, R2 then R3.
- AC-2's first half ("all of a report's `GATES` findings go in one dispatch
  and all of its `RED` findings in one return") is pinned by R1's first two
  needles, not by R2. AC-2 gives one reason and its control drops only the
  per-finding clause; R1's reason is the one whose words say "one RED
  return and one ... dispatch".
- ``its own `## Regressions` entry`` is the needle, not `` `## Regressions`
  entry``: today's step already says the shorter one, so it could not fail.

For the skill:

| Line | Printed when | Needles (all must be present) |
|---|---|---|
| R4: `.claude/skills/diff-review/SKILL.md: does not say a report with GATES and RED findings is one round` | any needle is missing from the region, or the region is empty | `is one round` · `takes the return to RED first` · `GREEN dispatch that follows` · `routed by its own label` |

The region is "the paragraph after the route table", read as: inside the
section `h2_where '## *Output'` returns, the lines after the last line
beginning `|` and before the first line indented by four spaces (the worked
example), flattened by `rflat`. No output section, or no table in it, is an
empty region and prints R4. The same words in
`## 5. What happens to a finding` only do not count, and a fixture pins
that.

*The clauses step 1 keeps (AC-5).* AC-5 lists seven things step 1 goes on
saying. Four have an existing assertion over the real tree, which stays as
it is: a `Route` (`STEP1_NEEDLES`, `dispatch.test.sh` line 1914),
`follows the label`, `bash scripts/classify.sh` and `DIFF-REVIEW row`
(`ROUTE_FOLLOW`, line 1809) and `Verdict: Ship.` (`REVIEW_WORDS`, line
122). Three have none today: nothing fails if the real step stops saying
that a `GATES`-only round is made in GATES and starts over with a review of
the fix, that a `RED` finding is a return to RED with a `## Regressions`
entry, or that an `AMEND` finding goes to the user. So `round_problems`
also requires these in step 1, each on its own, whether or not R1 printed
(but not when there is no step 1), in the suite's existing line shape
`rl_say "$ADVANCE" 'GATES → REVIEW step 1' "<needle>"`:

- `made in GATES by`
- `these steps start over, with a review of the fix`
- ``is a return to RED, with a `## Regressions` entry``
- `` `## Amendments` question for the user``

All four are in today's step and in C-1's After text, so they print nothing
over the real tree in RED or after GREEN. They are tests written against
text that already exists: each is watched to fail in a fixture, and C-6
says how one is earned against the real file.

Output order: the skill's line, then R1 to R3, R5, the kept clauses in the
order above, then R6. A missing file gives `<path>: file is missing` for that file
and nothing else for it, as in `route_problems`.

*RED amendment (2026-12-08), making the sentence above exact.* "A missing
file" means the two files `route_problems` checks: `diff-review/SKILL.md`
(then R4 is not evaluated) and `.claude/commands/advance-story.md` (then
nothing is printed for the procedure: no R1 to R3, R5, kept clause or R6).
A missing `.claude/harness/procedure.md` is **not** a missing file:
`procedure_view` reads the command file alone, which is how every
unsplit fixture is built, and over the real short command file that gives
R1 (no step 1) and R6 (no RED → GREEN block), pinned by the `h136-short`
case. Reason: the sentence did not say which file, and the procedure file
cannot be required without making every unsplit fixture a missing file.

Fixtures, at least: compliant (silent); LF and CRLF read the same; step 1
as it is today (R1 only); one regression per R1 needle (R1 only, once);
AC-2's control (the combined round said, the per-finding clause dropped: R2
only); AC-3's control (R3 only); R2 and R3 together (two lines, in order);
the combined-round words in step 2 and not in step 1 (R1); each kept clause
dropped (its one line); the skill as it is today (R4 only); the skill's
words in section 5 only (R4); no table (R4); the fixture moved apart as
HARNESS-136 moves the real files (silent); AC-6's two controls (R5 only;
R6 only); `Carried to GREEN:` in step 2 and not in step 1 (R5); the RED →
GREEN needles after the `**GREEN → GATES.**` marker only (R6).

*AC-6's two lines.*

| Line | Printed when | Needles (all must be present) |
|---|---|---|
| R5: `.claude/harness/procedure.md: step 1 does not say where a combined round's GATES findings are recorded` | in step 1, R1 did not print, and any needle is missing | `Carried to GREEN:` · ``return's `## Regressions` entry`` |
| R6: `.claude/harness/procedure.md: RED → GREEN does not read the GATES findings a combined round carried` | in the RED → GREEN region, any needle is missing, or there is no such region | `Carried to GREEN:` · `` `## Diff review` `` · `feature-developer's brief` |

R5 waits on R1 as R2 and R3 do, so a step that does not say the combined
round at all still gives one line about step 1. R6 does not wait on
anything: it reads another block. The RED → GREEN region is the text of
`procedure_view` from the line beginning `**RED → GREEN.**` up to the line
beginning `**GREEN → GATES.**`, flattened by `rflat`; both are among
`procedure.sh`'s marker lines (`H136_MARKS`, `procedure.test.sh` line
2188). So over the real tree in RED the guard prints three lines, one per
site: R4 for the skill, R1 for step 1, R6 for RED → GREEN. "Exactly one
line" in AC-1, AC-4 and AC-6 is the line for that criterion's site, and
each has a fixture that isolates it.

**C-5. Oracle partition.** Every criterion is **mechanical**: there is an
exact expected output for each, and the guard and its fixtures live in a
test path, so RED writes and runs all of them.

- AC-1 and AC-4 over the real tree: the real-tree assertion
  (`round_problems "$REPO_ROOT"` prints nothing) is **red in RED**, printing
  exactly R4, R1 and R6, and nothing else. Those three lines are the right
  failure, and they are also AC-1's, AC-4's and AC-6's controls observed on the real
  tree.
- AC-1 to AC-4 over fixtures, and AC-2's and AC-3's controls: pass in RED,
  each regression having been seen to print its line.
- AC-5: the suite's existing 500 assertions pass in RED and after GREEN with
  no line of them changed (DV-2), plus the kept clauses above.

Nothing here is a threshold, a measurement or a judgement of quality; no
criterion needs a human or a baseline to decide it.

**C-6. What RED's handoff must state.**

- The command, `bash scripts/selftest.sh procedure`, and its red: the count
  line, and the failing real-tree assertion showing exactly R4, R1 and R6.
- That the caller list of C-7 was checked against the tree as RED found it,
  with the commands run and what they printed. If the tree has moved, the
  list is corrected in place, with the reason.
- The kept clauses pass on arrival over the real tree. RED earns one of
  them against the real file and pastes the output in the handoff:

  `` bash scripts/mutate.sh .claude/harness/procedure.md 's/question for the user\. Go on/matter for later. Go on/' -- bash scripts/selftest.sh procedure ``

  Expected: the real-tree assertion's output gains
  ``.claude/commands/advance-story.md: GATES → REVIEW step 1 does not say `` `## Amendments` question for the user` ``
  beside R4, R1 and R6, and `mutate.sh` reports the restore verified. One
  mutation, not four: each kept clause is seen red in its own fixture, and
  this one shows the guard is pointed at the real step.
- The floor: `procedure` raised from 500 to the count the suite executes,
  in `.claude/tests/floors.conf` (line 61) and in the `COUNTS` table of
  `.claude/tests/floors.test.sh` (line 163), in the same commit, with the
  note at the end of `floors.conf` in the form the earlier stories use. The
  floor counts passes, so until GREEN lands the suite sits one below it, on
  the real-tree assertion; that is the RED.

**C-7. Callers and readers of what changes.** Checked at `ad7e725` with
`grep -n -F` over `.claude/tests/`, `scripts/`, `.claude/harness/*.conf`
and `.github/`.

*Guards that read the real step 1, and must stay silent with no edit:*

| Suite | Guard | Needles over the real step |
|---|---|---|
| `procedure.test.sh` | `procedure_problems` (line 348) | `REVIEW_WORDS` (line 122): `## Diff review`, `Must fix`, `bash scripts/gates.sh`, `Verdict: Ship.` |
| `procedure.test.sh` | `route_problems` (line 1871) | `ROUTE_FOLLOW` (line 1809): `follows the label`, `bash scripts/classify.sh`, `DIFF-REVIEW row` |
| `dispatch.test.sh` | `row_problems` (line 2074) | `STEP1_NEEDLES` (line 1914): `lead-po`, `DIFF-REVIEW row`, `bash scripts/plan.sh models`, `Route`, `bash scripts/classify.sh`; must not say `GATES row` (line 1915) |
| `dispatch.test.sh` | `dispatch_problems` (line 524), its step 1 check at lines 462 to 472 | `step 2`, `before the review is dispatched`, `writes nothing in the worktree`, `in a copy outside the worktree`; must not say `It comes before the self-test because`, `one named suite`, `stops that run first` |

C-1 keeps every "must say" and adds no "must not".

*Copies of the old sentences in fixtures:* `dispatch.test.sh` lines 684 to
689 and 2210 to 2214, and `procedure.test.sh` lines 593, 1972 and 2005.
Each is a fixture's own text, read by the fixture's own guard and never
compared with the real file, so none moves.

*Readers of the skill:* `route_problems` (output section and section 5) and
`row_problems` (`description:` and `## Who runs it`, `dispatch.test.sh`
lines 2120 to 2134). Neither reads the paragraph after the table for
anything but the route values, which the new sentences do not remove.

*Nothing pins a line number* of `procedure.md`, `diff-review/SKILL.md` or
`procedure.test.sh`: no `<name>:<line>` or `line <n>` reference to them in
`scripts/`, `.claude/harness/*.conf`, `.claude/tests/*.conf` or `.github/`.
The eleven suites that read the procedure through `procedure_view` read it
by marker and needle.

*RED amendment (2026-12-08).* This said "no hit for those names", which is
not what the tree holds: `procedure.md` is named by `scripts/doctor.sh`
(133), `scripts/procedure.sh` (10, 29), `scripts/refresh-harness.sh` (309,
438, 444), `.claude/harness/docs-shipped.conf` (24) and
`.claude/tests/floors.conf` (1740). Every one names the file as a path to
read, copy or ship, none a line in it, so the conclusion stands; the
sentence now says what was checked.

*Guards that read the RED → GREEN block, and must stay silent with no
edit:* `attest.test.sh`, three of them (the region read at lines 1460 and
1954). They require the check of GREEN's full gate run, `exit: 0` and
HARNESS-147's "nothing runs in front of the closing run" sentence, and
refuse `gates.sh --fast` in the region and a region that "still re-runs
the tests" (reason lines at 1281, 1467 to 1471 and 1960). C-10's sentence
names no run and no test command. `dispatch.test.sh` and `story.test.sh`
hold the block and the section table only in fixtures (lines 2194 and
423). The section table at the top of `procedure.md` is not edited: its
RED → GREEN row already has `Regressions`, and `## Diff review` is read
only when the line is there.

*Prose that describes the same routing and is not edited:*
`complete-story.md`'s GATES → REVIEW bullet (lines 54 to 59) points at step
1; the skill's section 5 bullet "is fixed in GATES" stays as the
`GATES`-only case.

*C-10 below, superseded in part by diff review round 1, findings 1-2 (2026-12-08): the passage reads every entry of the latest return, not only the newest, and takes the findings from the round the line names.*

**C-10. `procedure.md`, the RED → GREEN block.** One passage is added at
the end of the block, after "a `fresh` record still has to show `exit: 0`
and a passing verdict." and before `**GREEN → GATES.**` (wording is RED's
to sharpen; the needles of R6 are not):

    If the newest entry in `## Regressions` has a `Carried to GREEN:` line,
    a diff review routed `GATES` findings to this GREEN. Read
    `## Diff review` with `bash scripts/story.sh section $1 "Diff review"`
    and paste the findings that line names, whole, into the
    feature-developer's brief, beside the handoff. This GREEN is
    dispatched even when the returned tests already pass.

*Why `## Regressions`.* A combined round always has a return to RED, so it
always has an `R-<n>` entry, which the orchestrator already writes a
record line into; and `Regressions` is already in the RED → GREEN row of
the section table, so the fresh session reads it without being told
anything new. The findings themselves stay where the review put them, in
`## Diff review`, and are not copied by hand. "The newest entry" matters
because an earlier round's line stays in the story. A story with no
`## Diff review` has no such line, and `story.sh section` is not asked
(it exits 1 for a section that is not there).

**C-8. The numbers.**

- `procedure` floor: 500 today, and the suite executes exactly 500
  (`procedure: 500 passed, 0 failed`, run at `ad7e725` on 2026-12-08). It
  rises by the number of assertions RED adds, all unconditional; no other
  floor moves. `attest` is 260 since HARNESS-147 and is not this story's.
- `.claude/harness/VERSION`: `166 (2026-12-08)` today. GREEN bumps it to
  `167` with the date of the change, because GREEN makes the harness change
  `check-boundaries.sh` asks the bump for.

**C-9. Baselines the story may read out, not re-derive** (audit CY2-5): 12
of 38 A-window stories (32%) had a return to RED or a second review round;
CAL-125's three rounds and two returns took 137 of its 301 minutes; the
audit's estimate is 10 to 15 minutes per story on average. No criterion
depends on these numbers. Whether rounds then merge is read from the story
files and transcripts in the next audit round (`## Notes`).

## Deferred verifications

**DV-1. The defect put back, against the real file.** With the combined-round
clause of step 1 replaced, in `.claude/harness/procedure.md`, by words that
send each finding round on its own, the real-tree assertion **must** fail,
its output exactly the line
`.claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch`.
RED cannot run this: in RED the clause does not exist yet, so the real-tree
assertion is already red and the mutation would change nothing. It is the
story's "defect put back" mutation and also its probe against a real line
of the tree, since the guard is a rule over the tree. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/harness/procedure.md 's/the return to RED comes first and the `GATES` findings are not/each finding goes round on its own and the `GATES` findings are/' -- bash scripts/selftest.sh procedure ``

Adjust the expression to the sentence as GREEN wrote it: `sed` works a line
at a time, so it must match within one line of the file. Paste the failing
assertion and `mutate.sh`'s restore line here. If the suite stays green
under the mutation, the guard does not read the real step and the story is
not done.

**DV-1 result (GATES, 2026-12-08): caught.** The expression matched procedure.md line 347 as written; exactly the AC-1 line went red, and the file was restored byte for byte.

```
=== mutate: .claude/harness/procedure.md (1 line(s) changed by s/the return to RED comes first and the `GATES` findings are not/each finding goes round on its own and the `GATES` findings are/) ===
=== mutate: running bash scripts/selftest.sh procedure ===
    FAIL HARNESS-148 AC-1..AC-4, AC-6: round_problems over the real tree prints nothing: [...]
         actual:   .claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch
procedure: 550 passed, 1 failed
FAIL procedure  did 550 units of work, below the floor of 551 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-148/.claude/state/mutations/.claude_harness_procedure.md.20261208T231723Z.1229959.bak) ===
```

**DV-2. Nothing existing was edited to make room.** On the branch at GATES,

`git diff --name-only main...HEAD -- .claude/tests` and
`git diff --numstat main...HEAD -- .claude/tests/procedure.test.sh`

**must** print, for the first, exactly `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh` and `.claude/tests/procedure.test.sh`, and
for the second a deleted-lines count of `0`. A fourth test file, or a
deleted line in `procedure.test.sh`, means an existing needle, fixture or
expected line was changed, which AC-5 says does not happen; RED cannot run
it because GREEN and GATES can still add commits. If RED had a reason to
delete a line, the reason is in the Contract block it amended and this
entry is read against it. **Owner: GATES.** Paste both outputs here.

**DV-2 result (GATES, 2026-12-08): holds.** Three test files, zero deleted lines in `procedure.test.sh`.

```
$ git diff --name-only main...HEAD -- .claude/tests
.claude/tests/floors.conf
.claude/tests/floors.test.sh
.claude/tests/procedure.test.sh
$ git diff --numstat main...HEAD -- .claude/tests/procedure.test.sh
579	0	.claude/tests/procedure.test.sh
```

**DV-3. The other suites that read step 1 and the skill stay green
unedited.** C-7 names them; `dispatch` is the one outside this story's own
suite. The `--changed` self-test at GATES → REVIEW **must** select
`dispatch` and `procedure` and pass, with `dispatch: 312 passed, 0 failed`
or more. RED cannot run it: the prose it judges is GREEN's. **Owner:
GATES**, as the run the procedure already makes there; the header line and
the result go in `## Notes` as usual, and this entry points at them.

**DV-3 result (GATES → REVIEW, 2026-12-08): holds.** The `--changed` run on the final tree selected `dispatch` and `procedure` and passed; the header and result are in `## Notes`:

```
dispatch: 312 passed, 0 failed
procedure: 551 passed, 0 failed
```

Budget (`rules.md`, "Mutation work per story"): two mutations. DV-1 is the
"defect put back" for the central claim and the real-line probe in one.
C-6's is the one that earns the kept clauses, which pass on arrival; RED
runs it, so it is not deferred. Nothing else is owed, and the handoff's
fixtures are not re-earned one by one.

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

Planned by `bash scripts/plan.sh write HARNESS-148` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-147 to 152 from the runtime audit, round 2 ("no-risk" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
- PLANNED re-check at advance (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. Dispatched from `/advance-story` at PLANNED → RED with the checklist as its brief; no override was stated in the brief. It rewrote the Contract and the Deferred verifications against `ad7e725`. AC-1 to AC-5 are unchanged; it then added AC-6 on the user's decision, relayed by the orchestrator in the same dispatch.

## Out of scope

- **How the reviewer labels findings.** The `diff-review` skill's method,
  severity groups and route values are unchanged.
- **`AMEND` findings.** Still a question for the user, exactly as today;
  this story does not say where one falls in a combined round.
- **Should-fix and Nice-to-have findings** the orchestrator is not acting
  on. Nothing changes about which findings are acted on.
- **The self-test paragraph of step 2**, and `scripts/*`. No script changes.
- **`complete-story.md`.** Its GATES → REVIEW bullet points at step 1 and
  needs no edit.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level: the harness suite `.claude/tests/procedure.test.sh`, the only
instrument that addresses prose (`tdd-cycle`, "grep for the shape"). A new
guard `round_problems <root>`, a sibling of `route_problems` (Contract
C-4), appended as a new block just before `summary "procedure"`: 579 lines
added, 0 deleted. It is run once over `$REPO_ROOT` (must be silent; red in
RED) and over fixtures built compliant by construction with one thing
regressed (each must print exactly its pinned line). 51 assertions, all
unconditional, in nine describes:

| Describe | Assertions | Covers |
|---|---|---|
| the real tree | 1 | AC-1..AC-6 over the real files (the RED) |
| the fixture: compliant by construction | 7 | silent compliant; CRLF; a needle wrapped in each region; HARNESS-136 split (silent) and short command file alone (R1, R6); a missing skill / command file |
| the three sites as they are today | 4 | AC-1, AC-4, AC-6 controls, verbatim text as on `ad7e725`: all three (R4, R1, R6), step 1 alone (R1), skill alone (R4), RED → GREEN alone (R6) |
| step 1 says one round (R1) | 9 | AC-1, AC-2 first half: each R1 needle out (5, R1 once each), all out (R1 once), the words in step 2 only (R1), no step 1 (R1, no kept lines), R1 plus a kept clause (both lines) |
| R2, R3, R5 | 11 | AC-2 control (R2), AC-3 control (R3), AC-6 step-1 control (R5), each R2/R3/R5 needle out (7), R2 and R3 together (two lines, in order) |
| the clauses step 1 keeps | 4 | AC-5: each kept clause out gives its `rl_say` line |
| the skill's paragraph (R4) | 9 | AC-4: each needle out (4), words in section 5 only, after the example only, before the table, no table, no output section |
| RED → GREEN (R6) | 5 | AC-6: each needle out (3), needles after the `**GREEN → GATES.**` marker only, no RED → GREEN block |
| the output order | 1 | C-4's order: R4, R2, R3, R5, the four kept clauses, R6 |

AC-5's other half (nothing existing edited) is DV-2's `--numstat`, and the
500 existing assertions passing unchanged in the same run.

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

Written by the test-developer (RED, 2026-12-08). Dispatched as `opus`
(the agent definition's `model:`); no override was given in the brief.

**Command.** `bash scripts/selftest.sh procedure` (the only test command
for this story; no configured gate runs it - `gates.sh --list` is all
`<unconfigured>`).

**The red, attested.** `bash scripts/attest.sh -- bash scripts/selftest.sh procedure`

    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261208T225241Z.1141369.log
    tree:     d09a9357160c913b0f574c21902d08ec0c2f31d5   exit: 1   duration: 82s

Verbatim from that log (the assertion's name is cut here; it is in the log):

```
  HARNESS-148 the real tree: one round per diff-review report
    FAIL HARNESS-148 AC-1..AC-4, AC-6: round_problems over the real tree prints nothing: ...
         expected: 
         actual:   .claude/skills/diff-review/SKILL.md: does not say a report with GATES and RED findings is one round
         .claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch
         .claude/harness/procedure.md: RED → GREEN does not read the GATES findings a combined round carried

procedure: 550 passed, 1 failed
FAIL procedure  did 550 units of work, below the floor of 551 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
```

Why it is the right failure: exactly R4, R1 and R6 in C-4's order, one per
site, which C-5 predicts; every fixture case passes (550 = the 500
existing + 50 new), so each regression has been seen to print its line and
the compliant fixture to be silent. The floor line is C-6's expected
one-below: 551 executed, the floor counts passes.

`bash scripts/attest.sh -- bash scripts/gates.sh --fast`:

    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261208T225412Z.1148108.log

Shape: every gate `UNCONFIGURED` (BOOTSTRAPPED=no), so no gate judges these
tests; the harness suite is the judge, and CI runs it. Nothing timed out or
tripped a lint rule. `bash scripts/check-sigpipe.sh` and
`bash scripts/check-grep-count.sh`: 0 findings each. `bash scripts/selftest.sh floors`:
`floors: 9 passed, 0 failed`, floor met - it passes, it does not fail as C-8
might have predicted, because `floors.test.sh`'s `COUNTS` table and
`floors.conf` moved together.

**Files touched.**
- `.claude/tests/procedure.test.sh` - the new block (579 added, 0 deleted)
- `.claude/tests/floors.conf` - `procedure` 500 -> 551, and the note at the end
- `.claude/tests/floors.test.sh` - `COUNTS`: `procedure 551`
- this story: `## Test plan`, this handoff, two in-place Contract amendments
  (C-4's missing-file sentence made exact; C-7's "no hit" sentence corrected)

**What GREEN must write (the shape the tests pin).** No module is imported;
the tests pin prose by needle. Stated as fact:
- `.claude/harness/procedure.md`, GATES → REVIEW step 1 (the numbered step
  `1.` after the line beginning `**GATES → REVIEW.**`, continued over
  indented lines; read joined by one space, so wrapping is free) must
  contain, byte for byte: `one feature-developer dispatch`,
  `one return to RED`, `the return to RED comes first`,
  `not dispatched in GATES`, `brief of the GREEN dispatch`,
  ``its own `## Regressions` entry``, `the output that earns its test`,
  `never the no-op`, `fixes to make`, `closes with the full gate run`,
  `Carried to GREEN:`, ``return's `## Regressions` entry``, and keep
  `made in GATES by`, `these steps start over, with a review of the fix`,
  ``is a return to RED, with a `## Regressions` entry``,
  ``` `## Amendments` question for the user```.
- `.claude/harness/procedure.md`, between the line beginning
  `**RED → GREEN.**` and the line beginning `**GREEN → GATES.**`:
  `Carried to GREEN:`, `` `## Diff review` ``, `feature-developer's brief`
  (straight apostrophe).
- `.claude/skills/diff-review/SKILL.md`, in `## 4. Output`, after the last
  line beginning `|` (the route table) and before the first line indented
  four spaces (the worked example): `is one round`,
  `takes the return to RED first`, `GREEN dispatch that follows`,
  `routed by its own label`.
- Checked, not assumed: C-1's After text, C-2's sentences and C-10's passage,
  applied to copies of the three real files outside the worktree, make
  `round_problems` silent (a driver sourcing the guard from the suite;
  over the real tree the same driver printed R4, R1, R6). So the Contract's
  wording as written is sufficient; GREEN may sharpen it within the needles.
- Not constrained: wording around the needles, line wrapping, where in
  step 1 the new sentences go, anything outside these three regions. Do not
  add `GATES row`, `one named suite`, `stops that run first` or
  `It comes before the self-test because` to step 1 (dispatch.test.sh
  refuses them; C-1).
- For DV-1 at GATES: its `sed` needs `the return to RED comes first and the
  \`GATES\` findings are not` on ONE line of the file; in the preview built
  from C-1's text it is. If GREEN wraps differently, adjust the expression.

**Passed on arrival, and what earns them.** The four kept-clause needles
(AC-5) pass over the real tree because today's step 1 already says them.
Each is seen red in its own fixture (`kept-without-*`). One is earned
against the real file, per C-6:

```
$ bash scripts/mutate.sh .claude/harness/procedure.md 's/question for the user\. Go on/matter for later. Go on/' -- bash scripts/selftest.sh procedure
=== mutate: .claude/harness/procedure.md (1 line(s) changed by s/question for the user\. Go on/matter for later. Go on/) ===
  338 -    criterion in question, is an `## Amendments` question for the user. Go on
  338 +    criterion in question, is an `## Amendments` matter for later. Go on

=== mutate: running bash scripts/selftest.sh procedure ===
    FAIL HARNESS-148 AC-1..AC-4, AC-6: round_problems over the real tree prints nothing: ...
         expected: 
         actual:   .claude/skills/diff-review/SKILL.md: does not say a report with GATES and RED findings is one round
         .claude/harness/procedure.md: step 1 does not say a report with GATES and RED findings takes one RED return and one GREEN dispatch
         .claude/commands/advance-story.md: GATES → REVIEW step 1 does not say ``## Amendments` question for the user`
         .claude/harness/procedure.md: RED → GREEN does not read the GATES findings a combined round carried

procedure: 550 passed, 1 failed

assertion floors: all 1 suite(s) met their declared floor (550 assertions executed, 500 declared).
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-148/.claude/state/mutations/.claude_harness_procedure.md.20261208T224901Z.1131051.bak) ===
  338:    criterion in question, is an `## Amendments` question for the user. Go on
```

Exactly the predicted extra line, beside R4, R1 and R6; restore verified;
`bash scripts/mutate.sh --check` afterwards: no stranded mutation. (The
floor line reads 500 because that run started before the floor was
raised.)

**Controls (expected values; mechanical, so each is one exact line).** All
were executed in RED and observed - unlike an import-failing suite, every
fixture assertion here ran. GREEN cannot change them (they read fixtures),
so there is nothing for GREEN to confirm beyond the suite going 551/0.

| Control | Expected | Observed in RED |
|---|---|---|
| AC-1: step 1 as on `4986995` (verbatim) | R1 only | R1 only |
| AC-2: per-finding clause dropped | R2 only | R2 only |
| AC-3: GREEN-after sentence dropped | R3 only | R3 only |
| AC-4: skill output as on `4986995` (verbatim) | R4 only | R4 only |
| AC-6 (a): step 1 without where-recorded | R5 only | R5 only |
| AC-6 (b): RED → GREEN as on `ad7e725` (verbatim) | R6 only | R6 only |
| the real tree in RED | R4, R1, R6 | R4, R1, R6 |

**C-7 re-checked against the tree as RED found it** (HEAD `7d170d3`,
release 166). Commands and results:
- `grep -n -E '^(STEP1_NEEDLES|row_problems|dispatch_problems)|^REVIEW_WORDS|^ROUTE_FOLLOW|^H136_MARKS=' .claude/tests/{dispatch,procedure}.test.sh`:
  `dispatch_problems` 524, `STEP1_NEEDLES` 1914 (needles as listed),
  `STEP1_NOT=('GATES row')` 1915, `row_problems` 2074, `REVIEW_WORDS` 122,
  `ROUTE_FOLLOW` 1809, `H136_MARKS` 2188 in procedure.test.sh - as listed.
- `grep -n -E 'It comes before the self-test because|one named suite|stops that run first' .claude/tests/dispatch.test.sh`:
  `S3_STILL` 131, `S3_SUITE` 138, `S3_STOPS` 141 - the step 1 refusals as listed.
- `attest.test.sh` RED → GREEN readers: `region_lines "**RED → GREEN.**"` at
  1460 and 1954 (`load "$root/$PROC"` region at 1954), `RERUN='run the tests yourself'`
  (843); C-10's passage contains none of the refused words.
- `grep -rn -l -F -e procedure.md -e diff-review/SKILL.md scripts .claude/harness/*.conf .claude/tests/*.conf .github`:
  five hits, none a line number - C-7's sentence corrected in place (amendment there).
The list otherwise stands as written; the tree has not moved since `ad7e725`
in any file C-7 names.

**Deferred verifications.** DV-1 (defect put back against the real file),
DV-2 (`git diff` name-only / numstat) and DV-3 (`--changed` self-test with
`dispatch`) are declined in RED, owner GATES as the entries say: DV-1 needs
the clause GREEN writes, and DV-2/DV-3 judge commits and prose not yet made.
Not run here. For DV-2: at the end of RED `git diff --numstat` on
`procedure.test.sh` is `579 0`.

**Discovered.** Nothing that changes the approach. Timing: the suite took
82 s locally (Windows host), most of it pre-existing cases; the new block is
pure bash, no fork per needle except the one `awk` in `r4-no-table`.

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

Round 1, 2026-12-08. Dispatch: `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`). Reviewed
`origin/main...9d437b3`; nothing written in the worktree. Checked that
`procedure.sh` substitutes `$1` in the new `story.sh section $1 "Diff review"`,
that the RED → GREEN block is shown in phase RED, and, in a scratch copy, that
the suite gives 551/0 and goes to 550/1 with `Carried to GREEN:` reworded in the
real RED → GREEN passage.

**Must fix**

1. `.claude/harness/procedure.md:186` and `:349-352`: with two `RED` findings
   the return has two `## Regressions` entries; step 1 writes the
   `Carried to GREEN:` line in "the return's entry" (singular) while RED →
   GREEN reads only "the newest entry", so the line can sit in R-1 and be
   missed in R-2 (also when an upheld frozen-test claim adds a newer entry).
   Fix: writer and reader agree (the last entry of the return / every entry of
   the latest return). Route: GATES.

**Should fix**

2. `.claude/harness/procedure.md:186-190`, `:351-353`, `:513-517`: finding
   numbers restart in every round, and REVIEW-row PR feedback is never pasted
   into `## Diff review`, so `findings <n>` can point at an old, fixed finding.
   Fix: `Carried to GREEN: round <r>, findings <n>, <m>`, RED → GREEN reads
   that round, and the REVIEW-row report is pasted into `## Diff review` as a
   further round. Route: GATES.
3. `.claude/harness/procedure.md:345-356`: "With both" carries "the `GATES`
   findings" unqualified, so a `GATES` Nice-to-have (or a declined Should-fix)
   would force a GREEN dispatch. Fix: only the findings being fixed are
   carried; with none, no `Carried to GREEN:` line and an ordinary return.
   Route: GATES.

Not checked by the reviewer: `dispatch`, `attest`, `floors` (the `--changed`
run judges them).

Verdict: fix 1 first.

Disposition (orchestrator): all three name only `procedure.md`, which
classifies `harness`, so the GATES label stands; all three are made in GATES by
one feature-developer dispatch, with the needles of `round_problems` and DV-1's
one-line clause kept.

Round 2, 2026-12-08, the review of the fix. Dispatch: `lead-po` on the
DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`). In
scratch copies with the fix: `procedure` 551/0, `dispatch` 312/0, `attest`
passed, floors met. Findings 1-3 of round 1 judged closed. Three new:

1. Should fix, `procedure.md:186-191`, `:352-358`: a second return taken
   before the carrying GREEN closes (an upheld frozen-test claim) starts a new
   "latest return" without the line, so a carried finding can be skipped.
   Fix: such a return copies the line into its own entry. Route: GATES.
2. Should fix, the story's Contract C-1, C-3, C-10 still quote the pre-fix
   wording. Fix: a dated superseded note under each, quoted blocks kept; no AC
   changes (AC-6 still holds). Route: GATES.
3. Nice to have, `procedure.md:520-521`: REVIEW-row items may come back
   unnumbered; say "numbered in the order the report gives them". Route: GATES.

Verdict: Ship.

Disposition (orchestrator): 2 is made (a note under C-1, C-3 and C-10; a
`docs/` change only). 1 is declined: it needs a carried round, an interrupted
GREEN and an upheld frozen-test claim at once, and the diff review that always
follows would report the missed finding again, at the cost of one round, never
an unreviewed change. 3 is declined as a Nice to have: the orchestrator numbers
the items in report order, which is what the sentence would say.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-09T01:32:51Z
    commit: 9d437b3 (working tree had uncommitted changes)
    tree:   d84eef0612dd8b9586113e6bea21b427de86ddf7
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

- Planned 2026-12-08 from the runtime audit, round 2, "no-risk" group. The
  group's rule: remove only work whose result is already known, or add a
  check; no test, gate, check or phase-lock verdict gets weaker. Context
  says how this story was read against that rule.
- Follow-up for the next audit round, not a criterion: for stories whose
  first diff review carried both routes, count full gate runs and review
  dispatches after it. Baseline in Contract C-6.
- Order: this story edits GATES → REVIEW step 1 of `procedure.md`;
  HARNESS-147 edits the RED → GREEN block and HARNESS-149 edits step 2. The
  three run one after another, in id order.
- PLANNED re-check at advance (2026-12-08), against `ad7e725`, release 166,
  after HARNESS-147, 159 and 161 merged. Not already delivered: step 1 and
  the skill are byte for byte what they were at `4986995`, and none of
  C-4's needles is in either. Contract rewritten: C-0 (the tree), C-1 (the
  claim that both old sentences survive word for word was wrong for the
  first), C-4 (a sibling guard `round_problems`, the needles per reason,
  and the three clauses of AC-5 no assertion held), C-6 to C-8 (handoff,
  callers, floor 500 and VERSION 166 to 167). DV-2 and DV-3 added.
- Epic: `epic:` is empty, so there is no epic done-when to read these
  criteria against. The story answers to audit
  `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 5.
- Gate: `bash scripts/gates.sh --list` shows every gate `<unconfigured>`,
  so no gate reads these paths and `required_gates: []` is right. The
  artifact is judged by `bash scripts/selftest.sh procedure`, which the
  `--changed` run selects at GATES and CI runs on the PR
  (`.github/workflows/gates.yml`, `selftest.sh --ci` and the full run).
- Resolved (2026-12-08): the open question from the PLANNED re-check, where
  the carried `GATES` findings of a combined round are written so a fresh
  session at RED → GREEN finds them. User chose to add AC-6, 2026-12-08:
  a `Carried to GREEN:` line in the return's `## Regressions` entry, which
  the RED → GREEN block reads (Contract C-1, C-4 and C-10). Added in
  PLANNED, so no `## Amendments` entry. AC-5 keeps the wider reading, the
  kept-clause needles of C-4.
- RED verified by the orchestrator, 2026-12-08: `attest.sh check` on `selftest.sh procedure` was `fresh`, exit 1, `procedure: 550 passed, 1 failed`, the one failure the real-tree assertion with the three pinned lines; `--fast` record `fresh`, exit 0 (every gate unconfigured). Not re-run.
- GREEN verified by the orchestrator, 2026-12-08: `attest.sh check` `fresh`, exit 0 for both `selftest.sh procedure` (551/551) and the closing `gates.sh` (`All required gates passed`), same tree 28a402e. Not re-run. `dispatch` 312/312, run plainly by the feature-developer.
- GATES (2026-12-08): GREEN's full gate run stands, tree d84eef0612dd8b9586113e6bea21b427de86ddf7; not run again. DV-1 caught (exactly the AC-1 line), DV-2 holds; DV-3 is the --changed self-test at GATES → REVIEW. `mutate.sh --check` clean.
- GATES → REVIEW, 2026-12-09. Diff review round 1 routed three GATES fixes to `procedure.md`, made by one feature-developer dispatch; round 2: `Verdict: Ship.`, one Should-fix made (Contract notes), one declined, one Nice to have declined, reasons under `## Diff review`. The `--changed` run started before the fix was voided by it (`void: tree changed during the run`, 17 suites passed on the old tree, 6,835 s). Full `bash scripts/gates.sh` re-ran on the fixed tree: exit 0. The self-test then re-ran on it:
    selftest: --changed — 17 of 38 suite(s) selected: attest boundaries dispatch doctor floors grep-count lib phase policy procedure reporting run-queue selftest-needed shipped-docs sigpipe story worktree
    status: ok / exit: 0 / duration: 6169s
    last: 17 harness suite(s) passed.
- CI on #241: gates run https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48219718828 - 38 harness suites passed (procedure 551/0, dispatch 312/0), job 2m54s; boundaries 12 s. Merged 2026-12-09 as 95feb6f.
