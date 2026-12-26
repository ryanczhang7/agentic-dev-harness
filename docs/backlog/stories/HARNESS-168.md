---
id: HARNESS-168
title: doctor reports a project that declares repeated-by and schedules no separate run
slug: doctor-reports-a-project-that-declares-r
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-168-doctor-reports-a-project-that-declares-r
depends_on: []      # none. HARNESS-162, 163 and 166, which wrote doctor.sh and doctor.test.sh before it, are DONE; it shares the floors files and VERSION with every open harness story: collisions, which touches: declares
touches: [scripts/doctor.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the doctor suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 1
(evidence PG-1, CI2-1, CI2-5, CI2-7): the four consumers declare
`repeated-by | unit | coverage` in their own `project.conf`. Those lines
are planned in those repositories, by another dispatch. This story is the
one thing the harness owes for that to be safe.

**What `repeated-by` gives up, and what was meant to cover it.**
HARNESS-137 lets a green `coverage` gate stand for the `unit` gate when
the one is the other's command plus arguments. What a green run then no
longer sees is a test that passes with instrumentation on and fails with
it off. HARNESS-137's answer was that `bash scripts/gates.sh
--separately` runs every gate's own command, "for a weekly scheduled"
run. The flag exists and is tested. **Nothing checks that a project
which declares the line has such a run.** The audit proposes a weekly
`--separately` for manga-translator, whose workflow has no `schedule:`.
Whether the other three consumers run `--separately` on the schedules
they have was not checked at planning. So a project can take the saving
and never run the check that makes it safe, and nothing says so.

**What the harness already provides, so it is not planned again:** the
`--separately` flag; `gates.sh --audit`'s equivalence check on the line;
`unit` running by itself whenever `coverage` does not pass; and, for the
parallel case of `selftest.sh --ci`, a `doctor.sh` row that reports
`MISSING` when no workflow running the self-test has a `schedule:`
trigger (`scripts/doctor.sh` lines 372 to 465 on `9d32c8c`, release 187;
the reader is the awk on lines 415 to 452).

**This story adds the same kind of row for `repeated-by`.** It is in
`doctor.sh`, which runs on request and at environment setup. It adds
nothing to a gate run, a self-test run or a hook.

**Still needed, checked on 2026-12-25 at release 187.** `scripts/doctor.sh`
holds neither `repeated-by` nor `--separately`, and no release since 137
added a check of this kind anywhere else.

**The gate that fails if this story breaks:** none.
`bash scripts/gates.sh --list` shows every gate `<unconfigured>`. The
artifact is judged by `bash scripts/selftest.sh doctor`, and CI runs
every suite on the PR.

**The epic** is empty, so there is no done-when to check this story
against.

**Size:** one RED to GREEN cycle. One script, one suite, two floor
files and the release stamp; the whole change was built on a scratch
copy at planning in 35 added lines.

## Acceptance criteria

"A workflow doctor reads" is defined once, in Contract C-3.

- **AC-1 (declared, and nothing scheduled)** — Given a tree whose
  `.claude/harness/project.conf` has a `repeated-by | S | P` line that is
  not a comment, and no workflow doctor reads that both has a `schedule`
  trigger and has a step whose `run:` holds `gates.sh --separately`,
  when `bash scripts/doctor.sh` runs, then it prints Contract C-1's
  `MISSING` row and its hint, and counts it as missing. *Control:* the
  same tree with the line turned into a comment prints no such row.
- **AC-2 (declared, and scheduled)** — Given the same `project.conf` and
  a workflow doctor reads that has a `schedule` trigger, in each of the
  spellings the self-test row already accepts, and a `run:` step holding
  `gates.sh --separately`, then doctor prints C-1's `ok` row and no
  `MISSING` row for it. *Control:* three near misses each print
  `MISSING`: the step in a workflow with no `schedule`; a `schedule` in
  one workflow and the step in another; and `gates.sh --separately`
  appearing only in a YAML comment.
- **AC-3 (this repository, and every project that declares nothing)** —
  Given this repository's own tree, whose `project.conf` names
  `repeated-by` only in its explanatory comment, when
  `bash scripts/doctor.sh` runs, then its output is byte for byte what
  the story's base prints, and its exit status is the same. *Control:*
  DV-2 adds a declaring line to the real `project.conf` and the row
  appears.
- **AC-4 (nothing else runs it)** — Given the story's diff, then it
  changes `scripts/doctor.sh`, its suite, the floors files and `VERSION`,
  and, this story file aside, no other file: not `gates.sh`, not
  `selftest.sh`, not a hook, not a workflow. The check costs a gate run,
  a self-test run and a hook call nothing. *Control:*
  `git diff --name-only <base>` at GATES, pasted in `## Notes`.

## Contract

**Writes:** `scripts/doctor.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

Every block was built on a scratch copy of `9d32c8c` on 2026-12-25 and
the outputs below are that copy's, pasted. The existing doctor suite ran
against it unchanged: `doctor: 306 passed, 0 failed`. So no existing
assertion has to change, and RED changes none.

**C-1. The rows.** Two new rows, both in doctor's `ci` shape (two
spaces, the status padded to nine, `ci` padded to twelve, as
`printf '  ok       %-12s ...' ci`). Whole lines:

The `ok` row:

      ok       ci           project.conf declares repeated-by, and a scheduled workflow runs scripts/gates.sh --separately

The `MISSING` row and its four hint lines:

      MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
                   a green run no longer runs the repeated gate by itself; a weekly run that does is what
                   catches a test that passes only with instrumentation on. Add a .github/workflows/*.yml whose
                   on: is schedule alone (ci-local.sh replays the steps of one a pull request triggers), with a step:
                     - run: bash scripts/gates.sh --separately

(This document indents the blocks by four. In the output a row starts
with two spaces, a hint line with 15, and the hint's last line with 17.)

*Why the hint names a workflow of its own.* `scripts/ci-local.sh` replays
every `run:` line of a workflow that a pull request triggers and does
not read `if:`. A `--separately` step added to `gates.yml` behind
`if: github.event_name == 'schedule'` would run a second full gate run in
every local `ci-local.sh`. A workflow whose `on:` is `schedule` alone is
not replayed and needs no marker.

*Declares nothing: nothing.* A tree with no declaring line (C-2) prints
neither row and no other new byte, whatever its workflows are.

*Where.* The new row is the last row of the `Continuous integration`
block: after the existing summary (`ok ... runs the self-test, the gates
and the boundaries check`, or the existing `MISSING` rows and their
hints) and before the block's closing blank line.

*It is its own row.* It does not go through `ci_missing`. The existing
summary `ok` row is printed or not exactly as today, whatever the new
row says, and the existing `MISSING` rows are untouched. The new
`MISSING` adds one to `missing`, so on a tree whose `project.conf` has
a gate or task command doctor ends `N thing(s) missing.` and exits 1.
(On a tree with no command at all doctor leaves at its
`project.conf has no commands` exit with status 0, as it does today for
every `ci` row. That is why DV-2 reads the row and not the status.)

*No `Continuous integration` block today.* The block is printed only
when `.github/workflows/` exists and holds a `*.yml`. When it is not
printed and the tree declares, doctor prints in the same place the
heading, the `MISSING` row with its hint, and the closing blank line,
and nothing else: no `no workflow runs ...` rows. A project with no CI
that declares nothing still sees nothing (the existing "no workflows is
not a complaint" assertion stays as it is).

The four blocks RED pins whole, from the `Continuous integration` line
to the blank line that closes it. In each, `project.conf` is
`write_conf` with one `gate | unit | required | . | printf ...` line and
`repeated-by | unit | coverage`:

    (a) a complete CI set, no scheduled step: exit 1, `1 thing(s) missing.`
    Continuous integration
      ok       ci           runs the self-test, the gates and the boundaries check
      MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
                   (the four hint lines)

    (b) the same, plus weekly.yml (`on: schedule`, `- run: bash scripts/gates.sh --separately`): exit 0
    Continuous integration
      ok       ci           runs the self-test, the gates and the boundaries check
      ok       ci           project.conf declares repeated-by, and a scheduled workflow runs scripts/gates.sh --separately

    (c) gates.yml uses `selftest.sh --ci` with no schedule, no scheduled step: exit 1, `2 thing(s) missing.`
    Continuous integration
      MISSING  ci           scripts/selftest.sh --ci is used, and no workflow that runs the self-test has a schedule: trigger
                   --ci skips the upstream suites on a pull request with no harness path;
                   the scheduled full run is what catches a wrong skip - add a schedule:
      MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
                   (the four hint lines)

    (d) no .github directory: exit 1, `1 thing(s) missing.`
    Continuous integration
      MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
                   (the four hint lines)

**C-2. "Declares".** A line of `project.conf` that `scripts/gates.sh`
would put in its `REPEATEDBY` table (lines 181 to 229 on `9d32c8c`): it
is not blank, its first non-blank character is not `#`, it holds a `|`,
its first field trimmed is exactly `repeated-by`, and its second field
trimmed is not empty. One such line is enough. Read with doctor's own
`field` helper in a `while IFS= read -r line` loop over `$CONF`, as the
toolchain loop already reads it (the prototype added one line to that
loop).

Measured on the prototype, each appended to this repository's
`project.conf`:

| Line | Declares |
|---|---|
| `repeated-by \| unit \| coverage` | yes |
| the same with CRLF line endings | yes (`trim` drops the carriage return) |
| `  repeated-by\|unit\|coverage` | yes |
| `repeated-by \| unit` (no third field) | yes |
| `repeated-by \| nosuch \| coverage` (no such gate) | yes |
| two `repeated-by` lines for one gate | yes |
| `# repeated-by \| unit \| coverage` | no |
| `repeated-by` (no `\|`) | no |
| `repeated-by \|  \| coverage` (empty gate id) | no |
| `repeated-bye \| unit \| coverage` | no |
| `repeated-by: unit` | no |
| `repeated-by \| unit \| coverage` as the last line with no newline after it | no |

*Why a line `gates.sh` refuses still declares.* A malformed or doubled
line is refused by a run and by `gates.sh --audit`, which is where it is
reported; the project then corrects it, and the corrected line needs the
scheduled run. doctor does not copy `rb_judge`. The wrong direction here
is a `MISSING` that asks for the schedule early.

*Why the unterminated last line does not.* `gates.sh` reads the manifest
with `while IFS= read -r line`, which drops a last line that has no
newline, so the line saves nothing and gives nothing up. doctor's
toolchain loop reads the same way.

*A bootstrapped consumer's `project.conf`* carries the template's
comment block (`# Format:  repeated-by | <gate id> | <gate id that
repeats it>` and the lines under it, lines 151 to 165 here), all
comments, plus whatever declaring line the project added below. A
consumer vendored before release 137 has no such block; neither case
changes the reading.

**C-3. "A workflow doctor reads", and "a scheduled workflow runs it".**

*Which files.* Exactly the files the self-test schedule row reads: the
`wf_files` list, which is `.github/workflows/*.yml` less every file
whose first line is `# ci-local: not replayed (<reason>)` (HARNESS-166
C-11). So two kinds of real workflow cannot satisfy this row, and both
read `MISSING`:

- **A marked workflow.** Decided here, for three reasons. C-11 already
  says a marked workflow counts for nothing in this block, and one rule
  for the block is one thing to remember. Reading it would mean giving
  the awk the marked files, which the existing row must not read, so the
  existing row's inputs would change. And the layout the hint asks for,
  a workflow whose `on:` is `schedule` alone, is never replayed by
  `ci-local.sh` and so never needs the marker. The wrong direction is a
  `MISSING` on a run that does happen, with a one-file way out.
- **A `*.yaml` file.** Nothing in this block, nor `ci-local.sh`, reads
  `*.yaml` today; a tree with only `*.yaml` workflows has no block at
  all. This story does not widen that. The hint says `*.yml`.

*The test, per file.* One file for which both hold:

1. The existing reader's `schedule` answer for that file is yes: the
   `sch[FILENAME]` entry of the awk that sets `ci_sched`. All five
   spellings it accepts count: `on: schedule`, `on: [pull_request,
   schedule]`, a block mapping with `schedule:`, a block sequence with
   `- schedule`, and a flow mapping with a first-level `schedule` key.
2. Some `run:` of that file holds the command. A `run:` is a line
   `run:` or `- run:` after spaces only; what it holds is the rest of
   that line and every following line indented deeper than the `r` of
   `run`, up to the first line that is neither blank nor a comment and
   is not deeper. So `run: |`, `run: >` and a plain scalar on the next
   line are all read. A line whose first non-blank character is `#` is
   skipped everywhere, inside a `run: |` too. Each held line is cut at
   its first blank followed by `#`. A held line counts when it has
   `gates.sh` not preceded by a letter, digit, `_`, `.` or `-`, then an
   optional closing quote of either kind, then a blank, and later on the
   same line ` --separately` followed by the end of the line, a blank, a
   carriage return, a quote, `;`, `&`, `|` or `)`.

*Reuse.* The same awk process answers both rows: it gains the `run:`
rule and a second answer, and the shell reads the two apart. The rule
that reads `on:` stays the only one. The existing row's answer is still
`ok` or not `ok` from the same rules over the same files, and any
answer for the new row other than its yes, a reader that failed and
printed nothing included, is `MISSING`. When there is no block (C-1)
the reader does not run and the answer is `MISSING`.

Measured on the prototype, declaring `project.conf`, a complete
`gates.yml` beside the file described:

| `weekly.yml` | Row |
|---|---|
| `on: schedule`, `- run: bash scripts/gates.sh --separately` | ok |
| flow sequence, `- name: x` then `run: bash scripts/gates.sh --separately` | ok |
| block mapping, `- run: \|` with the command on its second line | ok |
| flow mapping, `- run: FOO=1 bash "scripts/gates.sh" --separately` | ok |
| `- run: bash scripts/gates.sh --skip integration --separately` | ok |
| `- run: ./scripts/gates.sh --separately`, CRLF line endings | ok |
| `- run:` and the command alone on the next line | ok |
| `on: pull_request`, the step present | MISSING |
| `schedule` in `weekly.yml`, the step only in `other.yml` (`on: pull_request`) | MISSING |
| `# - run: bash scripts/gates.sh --separately`, and a plain `gates.sh` step | MISSING |
| `- run: bash scripts/gates.sh # --separately` | MISSING |
| `- run: echo hi # bash scripts/gates.sh --separately` | MISSING |
| `- name: bash scripts/gates.sh --separately`, `run: bash scripts/gates.sh` | MISSING |
| `- run: \|`, `# bash scripts/gates.sh --separately`, `bash scripts/gates.sh` | MISSING |
| `- run: bash scripts/gates.sh --separately-not` | MISSING |
| `- run: bash scripts/mygates.sh --separately` | MISSING |
| `gates.sh` on one step, `selftest.sh --separately` on the next | MISSING |
| `run: \|` closed by `env:`, the words in an `env:` value | MISSING |
| `- run: >`, `bash scripts/gates.sh` and `--separately` on two lines | MISSING |
| the first row's file, marked on line 1 | MISSING |
| the first row's file, named `weekly.yaml` | MISSING |
| no `.github/`, or every `*.yml` marked | MISSING |

*Not read, and said so:* whether the step is guarded by `if:` (a step
that also runs on pull requests still runs on the schedule); which
other arguments stand beside `--separately`; a command split over lines
(the `run: >` row above, and a `\` continuation), which reads `MISSING`;
a step in a flow mapping (`- { run: ... }`); a reusable workflow called
with `uses:`.

**C-4. Oracle partition.** Every criterion is **mechanical**: pin the
rows exactly, as whole lines, with `exact_lines` or a whole-block
`assert_eq`; no substring needle for a row. Nothing is derived or tuned.

- AC-1: blocks (a), (c), (d) whole, the count line and the exit status;
  the control (the line commented out) is a whole block with no new row.
  The C-2 table's "no" rows each print no line holding `repeated-by`,
  and its "yes" rows each print the `MISSING` row once.
- AC-2: block (b), then the five `schedule` spellings each `ok`, then
  AC-2's three near misses and the rest of C-3's `MISSING` rows. Give
  each `MISSING` case its `ok` twin in the same assertion or beside it,
  as HARNESS-166's cases do, so that "always MISSING" passes none. One
  case with the failing `awk` of the existing `H126_AWK` block on a
  fixture that is `ok` without it: the new row is then `MISSING`.
- AC-3 has two halves. *In the suite:* this repository's real
  `project.conf` and real `.github/workflows/` copied into the fixture
  give the two-line block doctor prints today (the heading and the
  existing `ok` row) and no line holding `repeated-by`; read the real
  files through `left_pin` if more than one assertion reads them. And
  none of the 306 existing assertions is edited. *Outside the suite:*
  "what the story's base prints" has no oracle inside a suite, which has
  no base. DV-3 makes the byte comparison.
- AC-4: the control is its test; nothing in the suite.

**C-5. Baselines RED may read out,** each measured on `9d32c8c`,
Windows host, 2026-12-25:

- `floor | doctor | 306` in `floors.conf` and `doctor 306` on line 149
  of `floors.test.sh`. Both rise by the number of assertions RED adds.
- `.claude/harness/VERSION` is `187 (2026-12-25)` and becomes `188` with
  the date of the commit that ships it.
- `scripts/doctor.sh` is 559 lines. This repository's `Continuous
  integration` block is the heading and
  `  ok       ci           runs the self-test, the gates and the boundaries check`.
- With `repeated-by | unit | coverage` appended to the real
  `project.conf`, the prototype printed the `MISSING` row and its four
  hint lines after that `ok` row, and exited 0 (no command in this
  `project.conf`).

**C-6. What the script's text is held to.**

- `sigpipe.test.sh` lines 581 and 582 pin `scripts/doctor.sh:159` and
  `:139`. GREEN adds no line above line 160, so neither moves. The
  prototype's first added line is 341.
- `check-grep-count.sh` finds no counting grep in `doctor.sh` today;
  GREEN adds none. `check-sigpipe.sh`: no new pipeline ends in a
  matcher.
- `gates.test.sh` AC-6 (lines 1600 to 1612): no `sed` trim body, no
  `cut -d'|'`, and `trim`, `from_field`, `rest`, `field` byte-identical
  to `gates.sh`'s. The new read uses `field`.
- **Pinned for DV-1:** the declaring-line read records its answer in a
  shell variable named `rb_declared`, set to `0` before the loop and to
  `1` by a statement spelled `rb_declared=1`, which appears exactly once
  in `scripts/doctor.sh`. Every use of the answer reads that variable.
- **Not constrained:** the awk's variable names, how its two answers
  reach the shell, whether the rows are printed by a function, and the
  comment text.

**C-7. Callers.** Searched in `scripts/`, `.claude/`, `.github/`,
`docs/wiki/` and `README.md` on `9d32c8c`. No existing row changes, so
no caller needs a change; RED's handoff states it checked this list
against the tree.

- Run plain `doctor.sh` and read its rows: `.claude/tests/doctor.test.sh`;
  `.claude/tests/worktree.test.sh` (lines 348 to 408, the `worktree`
  row); `doctor_golden` in `.claude/tests/_lib.sh` line 394 (the
  `Project toolchain` and `Test discovery` sections, which end at the
  next unindented line, so a `Continuous integration` heading ends the
  first as it does today).
- Read its text: `.claude/tests/gates.test.sh` (the helpers, above) and
  `.claude/tests/sigpipe.test.sh` (the two line numbers).
- Run only `--git-bash` or `--verify-sha256`, which this story does not
  touch: `.github/workflows/selftest-windows.yml` and
  `.claude/tests/ci-local.test.sh`.
- Name it in prose: `README.md`, `.claude/commands/setup-environment.md`,
  `.claude/harness/procedure.md`, the `quality-gates` and
  `stack-profiles` skills, `scripts/refresh-harness.sh` line 530,
  `scripts/gates.sh` line 1458, `scripts/phase.sh` line 116. None quotes
  a `ci` row.
- `.claude/tests/refresh.test.sh`, which the first plan named, does not
  mention doctor.
- No suite's fixture `project.conf` under `.claude/tests/` other than in
  `gates.test.sh` holds a `repeated-by` line, and `gates.test.sh` does
  not run doctor, so the no-block case of C-1 reaches no existing
  fixture.

## Deferred verifications

No result is written in this section before its phase runs it. Until
then it holds no fenced block and no line indented by four spaces: block
3h of `check-boundaries.sh` reads either as a result.

**DV-1. The defect put back.** With the declaring-line read made to
answer no (C-6's pinned statement), doctor prints neither new row, so
the assertions on blocks (a) and (b) of C-1 **must** both fail, and the
existing assertions **must** stay green. RED cannot run this: in RED
there is no check to remove. **Owner: GATES.**
`bash scripts/mutate.sh scripts/doctor.sh 's/rb_declared=1/rb_declared=0/' -- bash scripts/selftest.sh doctor`.
Tried at planning on the prototype: the expression changes one line, and
the mutant prints no line holding `repeated-by` where the prototype
prints one. Paste the failing assertions, the suite's summary line and
the restore line here.

*Result, GATES, 2026-12-25: passed.* Blocks (a) and (b) both failed, as did the other eight new assertions; the 306 existing ones stayed green.

```
=== mutate: scripts/doctor.sh (1 line(s) changed by s/rb_declared=1/rb_declared=0/) ===
    FAIL HARNESS-168 AC-1: a complete CI set and no scheduled --separately: the MISSING row, its hint, counted; with the line commented out, today's block
    FAIL HARNESS-168 AC-2: the same with a scheduled --separately workflow: the ok row, exit 0
    FAIL HARNESS-168 AC-2: the same tree when the workflow reader fails and prints nothing: both rows it answers are MISSING
    FAIL HARNESS-168 AC-1: selftest.sh --ci with no schedule either: both MISSING rows, the new one last, counted as two
    FAIL HARNESS-168 AC-1: no .github, and a .github holding only a *.yaml: the heading, the MISSING row and the blank line, nothing else
    FAIL HARNESS-168 AC-1: which project.conf lines declare, on a tree with nothing scheduled
    FAIL HARNESS-168 AC-2: the step counts in a workflow with a schedule trigger, in each of its five spellings, and in no other
    FAIL HARNESS-168 AC-2: which steps of a scheduled workflow run gates.sh --separately
    FAIL HARNESS-168 AC-2: a scheduled --separately workflow counts as an unmarked *.yml, and not marked as not replayed or named *.yaml
    FAIL HARNESS-168 AC-3: this repository's project.conf and workflows: today's block; with a declaring line added, the MISSING row under it
doctor: 306 passed, 10 failed
FAIL doctor  did 306 units of work, below the floor of 316 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_doctor.sh.20261226T042933Z.1168.bak) ===
```

**DV-2. The rule against the real tree.** The fixtures are written from
this story's own reading of `project.conf` and of a workflow. With one
line, `repeated-by | unit | coverage`, appended to this repository's real
`.claude/harness/project.conf`, `bash scripts/doctor.sh` on the real
tree **must** print C-1's `MISSING` row and its four hint lines directly
under the existing `ok       ci` row: this repository's `gates.yml` has
a `schedule:` and no `--separately` step, and `selftest-windows.yml` is
marked. If it prints nothing new, the rule cannot see the real files.
The exit status is 0 and is not the evidence (C-1). **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/project.conf '$a repeated-by | unit | coverage' -- bash scripts/doctor.sh`.
Tried at planning: the expression runs under `sed --sandbox` and appends
the line; the prototype then printed the row. Paste the
`Continuous integration` block and the restore line here.

*Result, GATES, 2026-12-25: passed.* The row and its four hint lines are printed under the existing `ok` row.

```
=== mutate: .claude/harness/project.conf (1 line(s) changed by $a repeated-by | unit | coverage) ===
Continuous integration
  ok       ci           runs the self-test, the gates and the boundaries check
  MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
               a green run no longer runs the repeated gate by itself; a weekly run that does is what
               catches a test that passes only with instrumentation on. Add a .github/workflows/*.yml whose
               on: is schedule alone (ci-local.sh replays the steps of one a pull request triggers), with a step:
                 - run: bash scripts/gates.sh --separately

=== mutate: command exited 0; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_project.conf.20261226T042930Z.1022.bak) ===
```

**DV-3. AC-3's byte comparison.** The base's `doctor.sh`, put one
directory below the root so that it reads this tree, **must** print
what the story's `doctor.sh` prints, byte for byte, with the same exit
status. `out/` is ignored by `.gitignore`, so it is writable in every
phase. Not a mutation; it is here because AC-3's claim has no oracle
inside the suite. RED cannot run it: the script is unchanged in RED.
**Owner: GATES.** In one command, from the repository root:
`mkdir -p out && git show "$(git merge-base HEAD origin/main)":scripts/doctor.sh > out/doctor.sh && CLAUDECODE= bash out/doctor.sh > out/base.txt 2>&1; echo "exit $?" >> out/base.txt; CLAUDECODE= bash scripts/doctor.sh > out/story.txt 2>&1; echo "exit $?" >> out/story.txt; cmp out/base.txt out/story.txt && wc -l out/story.txt; rm -rf out`.
`CLAUDECODE=` leaves out the guard row, which prints an age in seconds.
Both runs read the same `VERSION`, so the bump does not show. Tried at
planning with the prototype against the base script: `cmp` was silent
over 33 lines. Paste `cmp`'s silence as the `wc -l` line it lets
through, and `git status --short` showing `out/` gone.

*Result, GATES, 2026-12-25: passed.* `cmp` was silent, so `wc -l` ran; both exited 0; `out/` is gone.

```
34 out/story.txt
exit 0
 M docs/backlog/stories/HARNESS-168.md
```

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back"; DV-2 is the probe against a real line that a story adding a
rule over the tree owes. DV-3 is one more entry and no mutation, for the
reason it gives.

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

Planned by `bash scripts/plan.sh write HARNESS-168` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override was stated in its brief. Dispatched by `/complete-story HARNESS-168` to plan the story again against release 187: the Contract and the deferred verifications rewritten, two criteria reworded (`## Notes`).
- RED (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- GREEN (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW round 1 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.
- RED, return R-1 (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- GREEN after R-1 (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW round 2 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.

## Out of scope

- **Declaring `repeated-by` anywhere.** The consumers' own stories.
- **Adding the scheduled workflow to a consumer.** Theirs too; the row
  tells them what to add.
- **`gates.sh`.** `--separately`, `--audit` and the run itself are
  unchanged. `--audit` does not learn about workflows: it judges the
  manifest, and CI runs it on every pull request, where a red result
  would block a line the project is entitled to declare.
- **This repository's workflows.** It declares no `repeated-by`.
- **Checking that the scheduled run passed.** doctor reads files, not
  run history.
- **Reading `*.yaml` workflows, or a marked one.** Contract C-3 says why
  each reads `MISSING`. Widening what the `Continuous integration`
  block reads changes its existing rows and is a story of its own.
- **The skills and `project.conf`'s comment block.** AC-4 keeps the diff
  to five files; the row and its hint are the documentation.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Ten assertions, all in `.claude/tests/doctor.test.sh`, in one new describe
placed after HARNESS-166 C-11's. The level is the script itself: each case
is one run of `doctor.sh` in the suite's fixture, and an assertion compares
several runs at once. Rows, hints and blocks are compared whole.

| # | Assertion (title after `HARNESS-168`) | Covers | Runs |
|---|---|---|---|
| 1 | AC-1: a complete CI set and no scheduled --separately | AC-1, block (a), and its control: the line commented out gives today's block | 2 |
| 2 | AC-2: the same with a scheduled --separately workflow | AC-2, block (b) | 1 |
| 3 | AC-2: the same tree when the workflow reader fails | C-3 "Reuse": block (b)'s tree, awk failing | 1 |
| 4 | AC-1: selftest.sh --ci with no schedule either | AC-1, block (c) | 1 |
| 5 | AC-1: no .github, and a .github holding only a *.yaml | AC-1, block (d), twice | 2 |
| 6 | AC-1: which project.conf lines declare | C-2's table; the lines that declare nothing share one run | 6 |
| 7 | AC-2: the step counts in a workflow with a schedule trigger | the five spellings `ok`; no schedule, schedule as a branch name, and schedule and step in two files `MISSING` | 7 |
| 8 | AC-2: which steps of a scheduled workflow run it | C-3's step rows: 6 `ok`, 10 `MISSING` | 16 |
| 9 | AC-2: a workflow counts as an unmarked *.yml | marked, `*.yaml`, every `*.yml` marked `MISSING`; the same file unmarked `ok` | 4 |
| 10 | AC-3: this repository's project.conf and workflows | AC-3's suite half, through `left_pin`; and the same files with a declaring line added | 2 |

AC-4 has no test (C-4). Floor `doctor` 306 -> 316 in both floors files.
Added time: 24.6 s (84.9 s before, 109.5 s after, the suite alone, Windows
host, local).

## Handoff: RED -> GREEN

**Run it:** `bash scripts/selftest.sh doctor` (about 110 s here).

**Files touched:** `.claude/tests/doctor.test.sh` (the new describe, and the
one `rm -rf` of H126's failing `awk` moved down to where the new describe has
used it), `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, this
file. No existing assertion was edited, and the 306 all pass.

**The closing runs,** on one tree, `scripts/doctor.sh` unchanged:

    bash scripts/selftest.sh doctor floors                      exit 1
    last:     1 of 2 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261226T033918Z.915.log
    bash scripts/selftest.sh sigpipe grep-count shipped-docs    exit 0
    last:     3 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261226T034113Z.1147.log
    bash scripts/gates.sh --fast                                exit 0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261226T034414Z.394.log

`--fast` is green because every gate here is unconfigured; it says nothing
about these tests.

**The failure.** Every failing line of the first log, then the first two
assertions' output whole:

```
    FAIL HARNESS-168 AC-1: a complete CI set and no scheduled --separately: the MISSING row, its hint, counted; with the line commented out, today's block
    FAIL HARNESS-168 AC-2: the same with a scheduled --separately workflow: the ok row, exit 0
    FAIL HARNESS-168 AC-2: the same tree when the workflow reader fails and prints nothing: both rows it answers are MISSING
    FAIL HARNESS-168 AC-1: selftest.sh --ci with no schedule either: both MISSING rows, the new one last, counted as two
    FAIL HARNESS-168 AC-1: no .github, and a .github holding only a *.yaml: the heading, the MISSING row and the blank line, nothing else
    FAIL HARNESS-168 AC-1: which project.conf lines declare, on a tree with nothing scheduled
    FAIL HARNESS-168 AC-2: the step counts in a workflow with a schedule trigger, in each of its five spellings, and in no other
    FAIL HARNESS-168 AC-2: which steps of a scheduled workflow run gates.sh --separately
    FAIL HARNESS-168 AC-2: a scheduled --separately workflow counts as an unmarked *.yml, and not marked as not replayed or named *.yaml
    FAIL HARNESS-168 AC-3: this repository's project.conf and workflows: today's block; with a declaring line added, the MISSING row under it
doctor: 306 passed, 10 failed
FAIL doctor  did 306 units of work, below the floor of 316 in .claude/tests/floors.conf
floors: 9 passed, 0 failed

    FAIL HARNESS-168 AC-1: a complete CI set and no scheduled --separately: the MISSING row, its hint, counted; with the line commented out, today's block
         expected: exit 1
         1 thing(s) missing.
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
           MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
                        a green run no longer runs the repeated gate by itself; a weekly run that does is what
                        catches a test that passes only with instrumentation on. Add a .github/workflows/*.yml whose
                        on: is schedule alone (ci-local.sh replays the steps of one a pull request triggers), with a step:
                          - run: bash scripts/gates.sh --separately
         (blank)
         the line commented out:
         exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
         actual:   exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
         the line commented out:
         exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
    FAIL HARNESS-168 AC-2: the same with a scheduled --separately workflow: the ok row, exit 0
         expected: exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
           ok       ci           project.conf declares repeated-by, and a scheduled workflow runs scripts/gates.sh --separately
         (blank)
         actual:   exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
```

**Why it is the right failure.** In all ten, "actual" is what doctor prints
today: the block without the new row, or no block at all. In the tables
(6 to 9) every case reads `none` where `ok` or `MISSING` is expected. The
suite ran to its end, 316 executed, so nothing failed at load. The `FAIL
doctor did 306 units` line is the raised floor and goes with GREEN.

**What the tests pin.** The two rows, the four hint lines, the count line,
the exit status and the row's place in the block, as C-1 gives them; which
lines declare (C-2); which files and steps count (C-3). DV-1, not a test,
pins the name `rb_declared` and the single statement `rb_declared=1` (C-6).

**What they do not pin.** Everything C-6 lists as not constrained. Also: a
`run:` command ending in `&`, `|` or `)` right after the flag (only end of
line, `;` and CR are tried); a `gates.sh` path with a character other than a
letter or `/` before it; that nothing else is printed between a tree with no
CI's closing blank line and the next section, beyond any line holding
`repeated-by`.

**Passed on arrival:** no assertion. These parts of failing assertions
already match today and are held by the other half of the same comparison: the
commented-out control in 1, the "declares nothing" case in 6, and the first
half of 10. M7, M8 and M11 below show each of the three failing.

**The failing `awk` in 3** is H126's wrapper: it exits 2 for a call that
names a `*.yml` or uses `FILENAME`. If GREEN's reader is reached by neither,
3 stays red; that is a return to RED, not a reader to bend.

**Control values, measured on a scratch clone** (deleted; nothing of it is in
the tree) with C-1 to C-3 built in about 35 lines. GREEN confirms the first
row, and GATES owns DV-1 to DV-3:

| `doctor.sh` | Of the ten | Red |
|---|---|---|
| contract built | 10 pass; the suite 316 passed, 0 failed | none |
| M1 `rb_declared=0` (DV-1's expression) | 0 pass | all ten, 1 and 2 among them |
| M2 always `MISSING` | 6 pass | 2, 7, 8, 9 |
| M3 a reader that printed nothing read as yes | 9 pass | 3 |
| M4 every line read, not only what a `run:` holds | 9 pass | 8 |
| M5 schedule and step in different files | 9 pass | 7 |
| M6 nothing printed when there is no CI block | 9 pass | 5 |
| M7 any line beginning `repeated-by` declares | 9 pass | 6 |
| M8 a last line with no newline is read | 9 pass | 6 |
| M9 `--separately` matched as a prefix | 9 pass | 8 |
| M10 marked workflows read | 9 pass | 9 |
| M11 every tree taken to declare | 7 pass | 1, 6, 10 |

M1 to M11 ran against a cut of the suite holding the new describe and the
helpers it uses, not the whole suite.

**The contract held; no block was amended.** On the clone DV-2's command
printed the row and four hint lines under the `ok` row, and a byte comparison
of base and story output, in DV-3's manner, was silent.

**The neighbours of the new text,** with the contract built on that clone:
`selftest-needed` 1581 passed, `gates` 1242, `sigpipe` 91, `grep-count` 38, 0
failed in each. `selftest-needed` was run because `doctor.test.sh` now names
`project.conf` and the workflows of the real tree, and so is selected by them.

**Declined in RED:** DV-1, DV-2 and DV-3. They need the shipped
`scripts/doctor.sh`; the runs above were against a scratch copy and are not
their results. GATES owns them.

**C-7 checked against the tree.** The callers it names are there, and no
other script, suite or workflow runs plain `doctor.sh`. It leaves out some
files that only mention doctor in prose or as a permission, none of which
quotes the new row or needs a change: `scripts/selftest.sh` line 114 and
`.github/workflows/gates.yml` line 212 (the `--ci` row, unchanged),
`scripts/task.sh`, `.claude/harness/{VERSION,project.conf,git-bash.conf}`,
`.claude/settings.json`, `.claude/hooks/phase-guard.sh`, the
`parallel-stories` skill, and comments or quoted text in the `lib`, `phase`,
`phase-guard`, `settings`, `story` and `selftest-needed` suites.
`.claude/tests/_lib.sh` also holds the word `repeated-by`, in a comment.

**Steps for GREEN**

1. `scripts/doctor.sh`: `rb_declared=0` before the toolchain loop and, inside
   it, before the line that skips every kind but `gate` and `task`, the one
   `rb_declared=1` (second field, read with `field`, not empty). Add no line
   above line 160.
2. In the reader awk, put the `run:` rule before `done { next }`: that rule
   drops every line after `on:` is read. Reset its state at `FNR == 1`.
   Print two answers; `ci_sched` is compared with `ok` below it, so split
   them there. Test for the new row's yes, so that no answer is `MISSING`.
3. Print the row after the existing summary, outside `ci_missing`, and add
   the heading, row and blank line for a declaring tree with no block.
4. `.claude/harness/VERSION` to 188 with the date of the commit.
5. `bash scripts/selftest.sh doctor floors gates sigpipe grep-count`, then the
   closing full run.

### GREEN

**Written:** `scripts/doctor.sh` (first added line 341) and
`.claude/harness/VERSION` (188). The contract held as written, and no test
file was touched.

- The toolchain loop sets `rb_declared`, as step 1 says.
- `weekly_row`, defined beside `WFDIR`, prints C-1's row and counts a missing
  one. Its two callers are the end of the block and the new branch for a
  declaring tree with no block.
- The reader prints two words on one line, read into `ci_sched` and
  `ci_weekly`. The rules that answered `ci_sched` are unchanged.

**Control confirmed.** The ten failed first on the unchanged script (306
passed, 10 failed). With the script written, the first row of RED's table
holds:

    bash scripts/selftest.sh doctor
    doctor: 316 passed, 0 failed

**The reader in other awks.** Beside the suite, 22 one-file workflows (C-3's
table, plus `&`, `|` and `)` right after the flag, which RED left untried), the
schedule and the step in two files, and `/dev/null` gave the same answers in
gawk 5.4.1, that gawk with `--traditional` and with `--posix`, and mawk 1.3.4
and gawk on Ubuntu 24.04 under WSL. macOS's own awk was not available and is
untested. On those 22 files and this repository's workflows, each read alone,
the `ci_sched` answer equals the base reader's.

**A limit of C-3 as written:** a job whose id is `run` is itself a line `run:`,
so everything under it is held, and the command named only in a `name:` there
would read `ok`.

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


### R-1 (the AC-3 test runs a consumer's own discovery commands)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-25, diff review round 1, finding 1
- What was wrong: the last HARNESS-168 assertion (AC-3) copies the real
  `project.conf` into the fixture and runs doctor there twice before
  `left_pin` decides whether the result is judged. In a bootstrapped
  project it is not judged, but that project's `discovery` commands have
  run, in a temporary directory that is not the project.
- How it was found: the review ran the suite in a scratch clone with
  `BOOTSTRAPPED=yes` and a `discovery` line that writes a marker; the
  marker held two lines.
- What it asserts now: the same comparison, on the same reading. Nothing
  is copied or run unless the reading is `template`; still one assertion.

- What earns it, 1, the probe (the implementation exists, so the corrected
  test passes on arrival): `doctor.sh` never seeing a declaring line. Ten
  assertions fail, all of them this story's; the AC-3 one, in this template
  tree, reads:

```
$ bash scripts/mutate.sh scripts/doctor.sh 's/rb_declared=1/rb_declared=0/' -- bash scripts/selftest.sh doctor
=== mutate: scripts/doctor.sh (1 line(s) changed by s/rb_declared=1/rb_declared=0/) ===
  348 -     || { field 2 "$line" id; [ -z "$id" ] || rb_declared=1; }
  348 +     || { field 2 "$line" id; [ -z "$id" ] || rb_declared=0; }
...
    FAIL HARNESS-168 AC-3: this repository's project.conf and workflows: today's block; with a declaring line added, the MISSING row under it
         expected: exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
         with repeated-by | unit | coverage added:
         exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
           MISSING  ci           project.conf declares repeated-by, and no scheduled workflow runs scripts/gates.sh --separately
                        a green run no longer runs the repeated gate by itself; a weekly run that does is what
                        catches a test that passes only with instrumentation on. Add a .github/workflows/*.yml whose
                        on: is schedule alone (ci-local.sh replays the steps of one a pull request triggers), with a step:
                          - run: bash scripts/gates.sh --separately
         (blank)
         actual:   exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
         with repeated-by | unit | coverage added:
         exit 0
         Continuous integration
           ok       ci           runs the self-test, the gates and the boundaries check
         (blank)
...
doctor: 306 passed, 10 failed
...
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_doctor.sh.20261226T043911Z.1668.bak) ===
  348:     || { field 2 "$line" id; [ -z "$id" ] || rb_declared=1; }
```

- What earns it, 2, before and after: two scratch clones of 8512fd6 with
  `BOOTSTRAPPED=yes` and `discovery | probe | . | pwd >> <marker>` in
  `project.conf`, `bash .claude/tests/doctor.test.sh` in each, `new` with the
  corrected test file. Same count of assertions; the project's command no
  longer runs:

```
== old
doctor: 316 passed, 0 failed
exit 0
marker lines: 2
/tmp/tmp.shJqFDEbgO
/tmp/tmp.shJqFDEbgO
== new
doctor: 316 passed, 0 failed
exit 0
marker lines: 0
```

- Carried to GREEN: round 1, findings 2
- GREEN after R-1 (finding 2): `scripts/doctor.sh` sets `ci_sched=""` beside
- DIFF-REVIEW round 2 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.
  `ci_weekly=""`, so a here-string that cannot be set up leaves both answers
  empty, which reads as `MISSING`, instead of stopping the script under
  `set -u`. One line, nothing else; `VERSION` stays 188. The suite after it:
  `doctor: 316 passed, 0 failed`. No assertion pins this line. The mechanism,
  reproduced with a redirect from a path that does not exist (bash 5.3, not a
  bash 3.2 with no writable temp directory), first unset, then initialised:

```
$ bash -uc 'read -r a < /no/such/dir/f; echo "a=[$a]"; echo reached'; echo "exit $?"
$ bash -uc 'a=""; read -r a < /no/such/dir/f; echo "a=[$a]"; echo reached'; echo "exit $?"
bash: line 1: /no/such/dir/f: No such file or directory
bash: line 1: a: unbound variable
exit 127
bash: line 1: /no/such/dir/f: No such file or directory
a=[]
reached
exit 0
```

## Diff review

What this change does: Plain `scripts/doctor.sh` now reads `project.conf` for a `repeated-by` line and, when there is one, prints one more row in its `Continuous integration` block. The row is `ok` when one plain, unmarked `*.yml` workflow has both a `schedule` trigger and a `run:` holding `gates.sh ... --separately`, and `MISSING` (counted) otherwise, including for a project with no workflows at all. The workflow-reading awk gained a `run:` rule and a second answer; the suite gained ten assertions.

**Should fix:**

1. **In a consumer, the new AC-3 test runs the project's own `discovery` commands inside the fixture, twice, and throws the result away** (`.claude/tests/doctor.test.sh:1150-1170`)
   - **What this is:** The last new assertion copies the real `project.conf` and workflows into the temporary fixture and runs doctor there twice. `left_pin` then compares the output only when the tree is this repository (`template`); in a bootstrapped project it records one pass without comparing.
   - **Problem:** The copy and both doctor runs happen before `left_pin`, whatever the reading. Doctor runs every `discovery | id | cwd | command` line with `eval`. Case: in a scratch clone with `BOOTSTRAPPED=yes` and `discovery | probe | . | pwd >> <clone>/marker.txt` added to `project.conf`, `bash .claude/tests/doctor.test.sh` ended `316 passed, 0 failed` and the marker held two lines, both the fixture's temp directory. So after a refresh every consumer self-test runs its `pnpm exec vitest list`, `uv run pytest --collect-only`, `cargo test --workspace --no-run` or whatever else it declared, in a directory that is not the project, for an assertion that is not judged. No other assertion in this suite runs doctor on the real `project.conf`.
   - **Fix:** In `.claude/tests/doctor.test.sh`, read `left_reading` once into a variable and do the `cp`, the two `h168_run` calls and the appended line only when it is `template`; call `left_pin` with that reading as now, so it stays exactly one assertion on every reading and the floor of 316 does not move. Nothing in `scripts/doctor.sh` changes.
   - **If we skip it:** Each consumer's self-test, locally and in CI, executes project-owned shell commands in a temp directory on every run, costing whatever those commands cost there and leaving whatever they write, with nothing reporting it.
   - **Route:** RED

**Nice to have:**

2. **`ci_sched` is no longer assigned when the here-string cannot be set up** (`scripts/doctor.sh:379,441`)
   - **What this is:** The reader's two answers are now split with `read -r ci_sched ci_weekly <<< "$(awk ...)"`. Before, `ci_sched="$(awk ...)"` always assigned the variable. This is the first here-string on plain doctor's path (the others are in `--git-bash`).
   - **Problem:** `ci_weekly=""` is set beforehand, `ci_sched` is not. A bash older than 5.1 (macOS's 3.2 among them) backs a here-string with a temp file; with no writable temp directory the redirect fails, `read` never runs, and under `set -u` the next line stops the script. Same mechanism shown here on bash 5.3: `set -u; w=""; read -r s w < /nonexistent/x; [ "$s" != ok ]` prints `s: unbound variable` and exits 127. Doctor would end there without its dependency, discovery and summary sections, where the base printed them.
   - **Fix:** In `scripts/doctor.sh`, write `ci_sched=""` beside `ci_weekly=""`. Both rows then read `MISSING`, as they do for a reader that printed nothing.
   - **If we skip it:** On an old bash with a full or read-only temp directory, doctor dies with an `unbound variable` message instead of reporting.
   - **Route:** GATES

Not checked: macOS's own awk and bash 3.2 were not run (none on this host); the new regexes use only constructs the existing reader already uses (`(^|[^...])`, `["\047]`, `[[:space:]]`), read, not executed there.

Verdict: fix 1 first.

### Round 2

What this change does: Two fixes to round 1's findings. In `.claude/tests/doctor.test.sh` the AC-3 assertion now reads `left_reading` once into `H168_R`, and copies the real `project.conf` and workflows into the fixture and runs doctor on them only when that reading is `template`; `left_pin` is still called once on every reading. In `scripts/doctor.sh` one line, `ci_sched=""`, sits beside `ci_weekly=""`, so a reader whose here-string cannot be set up leaves both answers empty instead of stopping the script.

Checked, each by running it on scratch copies of `99d9db2` (`git archive`, outside the worktree), not by reading alone:

- **One assertion on every reading, same count.** `bash .claude/tests/doctor.test.sh` ended `doctor: 316 passed, 0 failed`, exit 0, in all three copies: `template` (as committed), `bootstrapped` (`BOOTSTRAPPED=yes`), `adopted` (`BOOTSTRAPPED=no`, the story file removed).
- **No project command runs unless `template`.** With `discovery | probe | . | pwd >> <marker>` appended to `project.conf`, the `bootstrapped` and `adopted` copies left no marker file. The same line in the `template` copy left a marker of 2 lines, so the marker does fire where the block runs.
- **Really judged here.** In the `template` copy with `rb_declared=1` changed to `rb_declared=0` in `scripts/doctor.sh`: `doctor: 306 passed, 10 failed`, and `FAIL HARNESS-168 AC-3: this repository's project.conf and workflows...` is among them. In the `bootstrapped` copy under the same change: `307 passed, 9 failed`, no AC-3 failure, no marker. So the assertion compares in this repository and stands down, as one pass, elsewhere.
- **Any other reading.** Read, not run: `left_reading` can only print three words; `left_pin`'s `*)` arm is one `_bad`, and the `if` runs nothing for it.
- **The fixture left behind.** On a non-template reading the fixture keeps the previous assertion's `.github` (one marked workflow) and its `h168_conf` file. The two lines after `left_pin`, `rm -rf "$FIX/.github"` and `write_conf "$FIX"`, replace both on every reading, so the code after it starts from the same state as before. The three 316/0 runs agree.
- **`ci_sched=""` with a working reader.** Old (`8512fd6`) and new `doctor.sh` on the same tree, with a declaring line, once with a scheduled `--separately` workflow and once without: outputs identical except the `phase-guard.sh last ran Ns ago` line (a clock reading), same exit status.
- **`ci_sched=""` with a failed reader.** The `read` given a redirect from a path that does not exist, in both versions. New: the block prints the self-test schedule `MISSING` row and the `repeated-by` `MISSING` row with their hints, doctor goes on to its last line, `2 thing(s) missing.`, exit 1, 47 lines. Old: `line 494: ci_sched: unbound variable`, output stops at line 29.
- **Line numbers and pins.** The added line is 381. `sigpipe.test.sh` pins `scripts/doctor.sh:159` and `:139`, both above it; `rb_declared=1` is still line 348 and still appears once.
- **No other real project file is run in the new describe.** Every other HARNESS-168 case writes `project.conf` with `h168_conf` and workflows with `h168_ci`/`h168_wf` into `$FIX`. The only uses of `$REPO_ROOT` between lines 907 and 1183 are the two `cp` lines now inside the `template` branch.
- **Regressions R-1** carries the adjudication record line, a pasted probe and a pasted before/after; its numbers (316 both ways, marker 2 then 0) match what I measured.

No findings.

Not checked: bash 3.2 and macOS awk were not run (none on this host); the failed here-string was simulated on bash 5.3 with a failing redirect on the same `read`, which is the same "read never runs" path, not the real no-temp-directory case.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-26T04:51:10Z
    commit: 7b37699 (working tree had uncommitted changes)
    tree:   de0560909fd6b8739d0fc29457978819dc10a99a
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

- Planned 2026-12-08 from the runtime audit, round 2, item 5 of the
  planning brief ("don't run the tests twice"). Per-run cost added:
  none. `doctor.sh` only.
- For the dispatch planning the consumer stories: each consumer story
  that declares the line should add the scheduled run in the same PR, or
  this row will read `MISSING` there after the next refresh. Put it in a
  workflow of its own whose `on:` is `schedule` alone, in a `*.yml`,
  unmarked (Contract C-1 and C-3). Which consumers already have one was
  not checked here.
- **Planned again 2026-12-25 against release 187 (`9d32c8c`),** after
  HARNESS-162, 163 and 166 had changed `doctor.sh`. The change was built
  on a scratch copy and the Contract's outputs are that copy's. What in
  the first plan no longer held:
  - C-1's `ok` row was `ok       ci: ...`, a shape doctor does not
    print. Both rows are now `ci` rows in the `%-12s` shape.
  - "Reuse that awk" did not say how one awk that answers one question
    for all files gives a second answer. C-3 now does.
  - C-3 read `*.yml` or `*.yaml`. The block reads `*.yml` only, and
    since HARNESS-166 C-11 leaves out a marked workflow. C-3 follows
    the block on both.
  - C-1 said the row is printed when there is a workflows directory or
    a declaring line, and did not say what a declaring tree with no
    block prints. It now pins the heading, the row and the blank line.
  - The hint told the project to add an `if: schedule` step to a
    workflow. `ci-local.sh` does not read `if:` and would replay it on
    every local run. The hint now asks for a schedule-only workflow.
  - C-5 named `.claude/tests/refresh.test.sh` as a reader of doctor's
    output. It does not mention doctor. C-7 has the list.
  - The line numbers (190 to 246 on `4986995`) are now 372 to 465.
- Acceptance criteria wording changed in PLANNED, 2026-12-25, no
  `## Amendments` entry owed: AC-1 and AC-2 say "a workflow doctor
  reads" (defined in C-3) where they said a workflow under
  `.github/workflows/`; AC-4 says "this story file aside". AC-3 is
  unchanged.
- Seen while planning, not this story's: on a tree whose `project.conf`
  has no command, doctor exits 0 at `project.conf has no commands` even
  when a `ci` row is `MISSING`; and `gates.sh` does not read a last
  manifest line that has no newline after it, so a gate declared there
  is silently absent.
- Answers from the user, 2026-12-25, before the commit at PLANNED: (1) a `*.yaml` workflow, or one marked as not replayed, does not satisfy the row ("No, only plain .yml"); (2) a project that declares the line and has no CI at all gets the `MISSING` row and exit 1 ("Yes, report it"). Both are what the Contract already pins.
- RED (2026-12-25), checked by the orchestrator: whole test diff and handoff read; the three attested runs `fresh`, none re-run; `doctor` 306 passed, 10 failed, only the new assertions, each for the absent row; `floors` 9 passed; `gates.sh --fast` exit 0 with 0 gates run, 5 unconfigured.
- GREEN (2026-12-25), checked by the orchestrator: whole diff read against C-1 to C-3; both attested runs `fresh`, exit 0, none re-run (`doctor` 316, `floors` 9, `gates` 1242, `grep-count` 38, `lib` 356, `sigpipe` 91, 0 failed; `gates.sh` 0 ran, 7 unconfigured). A limit of C-3 as written, left alone: a job whose id is `run` reads as a `run:` key.
- GATES (2026-12-25): GREEN's full gate run stands, tree 40f9a122f670411669451a6dabb122c235eae9de; not run again. DV-1 to DV-3 passed. `mutate.sh --check` clean. The floor suites (`doctor`, `floors`) were not run apart before `--changed`: GREEN's attested run of both is `fresh` on this tree.
- AC-4, GATES (2026-12-25): `git diff --name-only origin/main`: .claude/harness/VERSION .claude/tests/doctor.test.sh .claude/tests/floors.conf .claude/tests/floors.test.sh docs/backlog/stories/HARNESS-168.md scripts/doctor.sh - the five files AC-4 names and this story file.
- Self-test at GATES, round 1 (2026-12-25), attested `fresh`, exit 0, 350s: `selftest: --changed — 13 of 38 suite(s) selected: ci-local doctor floors grep-count lib phase phase-guard selftest-needed settings shipped-docs sigpipe story worktree`; 13 suites, 3486 assertions, 0 failed.
- Diff review round 1 (2026-12-25): `Verdict: fix 1 first.` Finding 1 goes back to RED (R-1). Finding 2, routed GATES, is a nice-to-have this story caused and one line long, so it is fixed too, by the GREEN after that return.
- Return to RED, R-1 (2026-12-25), checked by the orchestrator: test diff and pasted evidence read; the three attested runs `fresh`, none re-run (`doctor` 316, `floors` 9, 0 failed).
- GREEN and GATES after R-1 (2026-12-25), checked by the orchestrator: the one-line diff read; both attested runs `fresh`, exit 0 (`doctor` 316, `floors` 9, `sigpipe` 91, 0 failed). GREEN's full gate run stands, tree de0560909fd6b8739d0fc29457978819dc10a99a; not run again. DV-3's comparison repeated on this script: `cmp` silent over 34 lines. DV-1's mutation was repeated in R-1 on the corrected suite; DV-2 is not repeated, the rule it probes did not change. `mutate.sh --check` clean.
- Self-test at GATES after R-1 (2026-12-25), attested `fresh`, exit 0, 382s: `selftest: --changed — 13 of 38 suite(s) selected: ci-local doctor floors grep-count lib phase phase-guard selftest-needed settings shipped-docs sigpipe story worktree`; 13 suites, 3486 assertions, 0 failed. Diff review round 2: `Verdict: Ship.`, no findings.
- PR #263 merged as 5979227 (2026-12-26). Its CI on aef8836: boundaries 6s, gates 2m21s, selftest-windows 7m20s, all passed. Closed on main.
