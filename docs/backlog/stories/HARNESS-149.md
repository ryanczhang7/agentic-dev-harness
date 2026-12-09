---
id: HARNESS-149
title: A harness story runs each suite whose floor it changed before the --changed self-test
slug: a-harness-story-runs-each-suite-whose-fl
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-149-a-harness-story-runs-each-suite-whose-fl
depends_on: []      # none. It shares procedure.md, the floors files and VERSION with HARNESS-147, 148 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [scripts/selftest-needed.sh, .claude/harness/procedure.md, .claude/tests/selftest-needed.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the selftest-needed suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 6:
"Harness stories: run the suites whose floor changed before `--changed`"
(evidence CY2-6). The decision is settled and this story implements it. It
adds a run and removes none.

**Today (main at `7384ce0`, release 167; the story was cut at `4986995`,
release 165, and re-read at PLANNED: GATES → REVIEW step 2,
`scripts/selftest-needed.sh`, `scripts/selftest.sh` and the test suite's
helpers are byte-identical between the two; only step 1, the RED → GREEN
block and the `attest` and `procedure` floors moved).** A story that adds assertions to
a harness suite raises that suite's line in `.claude/tests/floors.conf`, and
the copy of it in `.claude/tests/floors.test.sh`'s table. The number is read
off one run of the suite, and the tree usually moves again before the story
reaches GATES → REVIEW. Nothing runs that suite against its new floor until
`SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, which waits in the
machine-wide queue and takes minutes to hours on the Windows host. The
audit's case: on 2026-12-05 a `--changed` run that selected all 38 suites
took 192 minutes and failed on one line, `attest did 224 … floor of 226`
(`attest-logs/20261205T003049Z.1846.log`). The audit counts 11 of 19 failed
harness self-tests as failing only on a floor.

**After.** A new mode, `bash scripts/selftest-needed.sh --floors`, names the
suites whose floor line the story's diff changed, plus `floors` (the suite
that checks the copied table) when `floors.conf` is among them. GATES →
REVIEW step 2 asks it on `run`, and runs each named suite on its own,
`bash scripts/selftest.sh <suite>`, before the `--changed` run starts. A
single-suite run enforces that suite's own floor (`selftest.sh`, "assertion
floors") and does not wait in the machine queue (`CLAUDE.md`, "Running
things"). A floor that is wrong is found in that run, and the `--changed`
run is not started on a tree already known to fail it.

**What stays exactly as it is.** The `--changed` run: its selection, its
floors audit, its record and its check. It still runs every suite it
selects, the ones just run included. `--floors` is an early look, and it
takes nothing out of the run that judges.

**It fails closed, and that loses nothing.** When `--floors` cannot make its
comparison it names no suite and says why, and the procedure goes straight
on to the `--changed` run, which is today's behaviour. "When in doubt, run"
belongs to the mode that decides whether the judging run happens at all;
this mode only decides whether an extra, earlier run happens.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh selftest-needed`, and CI runs every suite on the
PR. Confirmed at PLANNED: `bash scripts/gates.sh --list` prints all eight
gates `<unconfigured>` with no `covers` line, so no gate, required or
optional, reads the artifact and `required_gates` has nothing to name. The
check that binds is `.github/workflows/gates.yml`'s `bash scripts/selftest.sh --ci`
step: this story changes harness paths, so `selftest-needed.sh` answers
`run` there and every suite runs on the PR, `selftest-needed` at its raised
floor among them. Locally the same suite runs in GREEN (attested) and again
inside the `--changed` run at GATES → REVIEW.

## Acceptance criteria

- **AC-1** — Given a checkout whose working tree changes the value of
  `floor | alpha | <n>` in `.claude/tests/floors.conf` against the merge
  base, or adds that line, and `.claude/tests/alpha.test.sh` exists, when
  `bash scripts/selftest-needed.sh --floors` runs, then it exits 0 and
  stdout is the changed suites' names, one per line, sorted, followed by
  nothing else; `floors` is among them exactly when
  `.claude/tests/floors.test.sh` exists. The change counts whether it is
  committed, staged or only in the working tree. *Control:* a suite whose
  line is byte-identical on both sides is not named, and a line whose only
  change is its padding is not named.
- **AC-2** — Given the same checkout with a changed line in
  `.claude/tests/project-floors.conf` for `project-mine`, when `--floors`
  runs, then `project-mine` is named, and `floors` is not named on account
  of that file. A changed line whose `.claude/tests/<suite>.test.sh` does
  not exist names nothing.
- **AC-3** — Given no changed floor line, when `--floors` runs, then stdout
  is empty, the exit status is 1, and stderr carries one line that begins
  `selftest-needed: --floors: no floor changed`. Given a checkout where the
  comparison cannot be made (no base ref resolves, no merge base, not a git
  checkout, or a floors file that is in the merge base's tree and cannot be
  read from it), then stdout is empty, the exit status is 1, and stderr
  carries one line that begins `selftest-needed: --floors: cannot compare`,
  with the reason. `--floors` with two or more further arguments, or with an
  option after it, exits 2 with the usage text on stderr and nothing on
  stdout. *Control:* the run/skip mode and `--suites` answer exactly as
  before on the same checkouts.
- **AC-4** — Given a fixture checkout in which a suite `alpha` executes 3
  assertions and the story's diff changes its floor from 3 to 5, when
  `--floors` runs and then `bash scripts/selftest.sh alpha` runs in that
  checkout, then `--floors` names `alpha`, and the single-suite run exits
  non-zero with the floor line for `alpha`
  (`FAIL alpha  did 3 units of work, below the floor of 5 in .claude/tests/floors.conf`,
  in `selftest.sh`'s own words). This is the 2026-12-05 failure, found by one
  suite instead of by the whole selection. *Control:* with the floor changed
  from 3 to 3 padded differently, `--floors` names nothing; with it changed
  from 2 to 3, `alpha` is named and its run passes.
- **AC-5** — Given `.claude/harness/procedure.md`, when the suite's guard
  reads GATES → REVIEW step 2, then the step tells the orchestrator, on
  `run`, to ask `bash scripts/selftest-needed.sh --floors` and to run each
  suite it names with `bash scripts/selftest.sh <suite>`, one after another,
  before the `--changed` run starts; that a suite failing there takes GATES'
  own routes and the `--changed` run is not started on that tree; and that
  the `--changed` run still runs afterwards and still selects those suites
  (Contract C-3 has the passage, C-4 the phrase each clause is read by). The
  step's first `` `bash scripts/selftest-needed.sh --floors` `` code span
  comes before its first
  `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` code span, the
  one that names the run. Over the real tree the guard prints nothing.
  *Control:* a fixture holding step 2 as it stands before this story (no
  `--floors` code span; the step is the same on `4986995` and `7384ce0`)
  gives exactly one line,
  `.claude/harness/procedure.md: step 2 does not run the suites whose floor changed before the --changed run`;
  a fixture that holds the whole passage only after that `--changed` code
  span gives exactly one line,
  `.claude/harness/procedure.md: step 2 asks --floors after the --changed run has started`.

## Contract

**Writes:** `scripts/selftest-needed.sh`, `.claude/harness/procedure.md`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

Every line number and quoted text below was read on `7384ce0` (release 167).

**C-1. The mode.**

    bash scripts/selftest-needed.sh --floors [base-ref]

    stdout  the names of the suites whose floor the diff changed, each once,
            sorted (LC_ALL=C), one per line; nothing otherwise
    exit 0  at least one name
    exit 1  no name: no floor changed, or the comparison cannot be made
    exit 2  usage: stdout empty, the usage text on stderr
    stderr  exit 0: one line per name on stdout, in stdout's order
              selftest-needed: --floors: <suite>: <file> <old> -> <new>
            `<file>` is the repo-relative floors file, `<old>` the trimmed
            value at the merge base or the word `none` for a line added,
            `<new>` the trimmed value in the working tree. The line for the
            added `floors` name (C-2, last item), unless `floors` has a
            changed line of its own, is
              selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
            exit 1, nothing changed: exactly
              selftest-needed: --floors: no floor changed against <base> (merge-base <short>)
            exit 1, no comparison: exactly
              selftest-needed: --floors: cannot compare: <reason>

It is a third value of `MODE`, parsed where `--suites` is
(`scripts/selftest-needed.sh`, lines 100 to 103): `--floors` is recognised
only as the first argument, then at most one further argument, which may not
begin with `-`. So `--floors a b`, `--floors -x`, `--floors --suites`,
`--suites --floors` and `main --floors` are all exit 2. `usage()` (lines 95
to 99) gains a third line,
`       bash scripts/selftest-needed.sh --floors [base-ref]`. The mode
reads; it writes nothing and takes no lock.

It shares the script's preamble through line 151 (`short=`): locating
itself, `git rev-parse --show-toplevel`, the `cd`, the `lib.sh` probe, the
`paths.conf` check, base resolution, the merge base. `fallback()` (lines 106
to 114) gains a `floors` branch: stderr
`selftest-needed: --floors: cannot compare: <reason>`, stdout empty, exit 1,
with the `<reason>` text each existing call site already passes
(`no origin/main or main to compare against`, `no merge base with <base>`,
`not a git checkout`, `cannot load <lib>`, ...). So a library that will not
load is `cannot compare` in this mode as well: it fails closed, which C-2
says loses nothing. The mode then answers before the `git diff` at line 156:
it needs no path enumeration and no `classify_stdin`. The tests pin the
three reasons AC-3 names and leave the others to the shared `fallback`.

The header gains a section for the mode, headed
`` # --- `--floors [base-ref]`: ... `` in the style of the `--suites` one, and
its only free place is **directly before the `--suites` section** (after
line 35, `# no file, and is misread.`). The suite pins what follows the
header's other landmarks line for line: the R2 row then the four R3 lines
(test lines 1023 to 1040), the A-1 sentence then the declaration block
(1450 to 1474), and the `CI's full run is the backstop.` line then the
fixture-conf block, a blank line and `set -uo pipefail` (1686 to 1707). The
new section then falls inside the text `H126_HDR` reads (test line 1834,
the opening comment up to the `--suites` section), so it must not contain
the string `bash scripts/selftest-needed.sh [base-ref]` (counted there,
exactly 1; `... --floors [base-ref]` does not contain it), nor
`CI still runs the self-test`, nor
`CI's own run on the PR is the backstop either way` (both counted, exactly
0). No criterion pins the new section's wording.

**C-2. What "changed" means.**

- The two files are `.claude/tests/floors.conf` and
  `.claude/tests/project-floors.conf`, under the checkout's top level (the
  script has `cd`'d there, so the mode answers the same from a
  subdirectory). Each is compared on its own and the names are united.
- The base is the one the other modes use: the first of `origin/main` and
  `main` that resolves, or `[base-ref]`; the comparison is the file at
  `git merge-base <base> HEAD` against the file **in the working tree**,
  which is what makes a committed, a staged and an unstaged change count
  alike (AC-1) with no read of the index.
- A file absent on either side is an empty file, and that is not a failure.
  A file that **is** in the merge base's tree and cannot be read from it (a
  missing or corrupt object) is `cannot compare: cannot read <file> at merge-base <short>`.
  The two must be told apart: read as empty, an unreadable copy would make
  every floor line look added and name every suite. The tests' instance is
  a fixture whose merge-base blob for `floors.conf` has had its loose object
  file removed from `.git/objects`. Which git plumbing does the read is
  GREEN's choice.
- A floor line is read as `selftest.sh`'s `load_floors` reads it (lines 259
  to 307): a trailing CR dropped, the line trimmed, blank lines and lines
  whose first character is then `#` ignored, a line with fewer than two `|`
  ignored, the first field the kind, the second the name, **everything after
  the second `|`** the value, each trimmed; only kind `floor` counts; a suite
  repeated inside one file takes its last line. There is no inline-comment
  stripping, because `load_floors` has none.
- A suite is changed when its value, as trimmed text, differs between the
  two sides, or when it has a line in the working tree and none at the merge
  base. A line removed in the working tree names nothing: there is no suite
  left to run, or the full run's audit reports it. A value that is not a
  number still counts as text: the suite is named, and its single-suite run
  ends `FAIL ... floor for '<suite>' is not a number` and
  `Nothing was run.` (`selftest.sh`, lines 287 to 291 and 520 to 534).
- A name is printed only when `.claude/tests/<name>.test.sh` exists in the
  working tree (the rule `--suites` applies, amendment A-1 of HARNESS-094).
  When that leaves no name, the answer is `no floor changed`, exit 1.
- `floors` is added when at least one printed name came from
  `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` exists.
  That suite compares `floors.conf` with its hand-copied table, which is the
  other half of every floor change (`floors.conf`'s own header). A change in
  `project-floors.conf` alone never adds it (AC-2).
- **Why failing closed is right here and failing open is right in the other
  modes.** `run` and `--suites` decide whether the judging run happens and
  what it holds, so doubt answers `run` and `all`. This mode decides only
  whether an extra, earlier run happens, and the `--changed` run that
  follows judges the same suites either way.

**C-3. `procedure.md`, GATES → REVIEW step 2.** One passage is inserted
between `On `run`,` (line 376, which ends `on the same answer. On `run`,`)
and `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` (line 377);
nothing is removed from the step. The passage, as PLANNED tried it (the
result is under "What PLANNED measured" below):

       on the same answer. On `run`, first ask
       `bash scripts/selftest-needed.sh --floors`: it names the suites whose
       floor line this story's diff changed, and `floors`, the suite that
       checks the copied table, when the change is in `floors.conf`. Run each
       suite it names on its own, `bash scripts/selftest.sh <suite>`, one after
       another, each detached as the `--changed` run below is and each ended
       before the next starts, and all of them before the `--changed` run
       starts. A single suite does not wait in the machine queue, and it
       enforces its own floor. Paste each run's last line into `## Notes`. A
       suite that fails there would fail the `--changed` run too, much later:
       it takes GATES' own routes now (the feature-developer, or RED if a test
       is wrong), and you do not start the `--changed` run on that tree. When
       `--floors` names none (exit 1), go straight on. The `--changed` run
       still selects and runs these suites; nothing is taken out of it. Then
       `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` — the suites this

Wording outside the five phrases of C-4 is RED's to sharpen. What each
clause rests on:

- *detached.* A single suite can outlast the Bash tool's longest foreground
  timeout (600 s) on the Windows host: C-7 has `selftest-needed` at 711 s
  and `run-queue` at 1,066 s. So each runs as the `--changed` run does, with
  `run_in_background`, and the session is told when it exits.
- *one after another, and before `--changed`.* Every `selftest.sh` run takes
  this worktree's run lock and a second one is refused with exit 2, never
  queued (`selftest.sh`, lines 537 to 543 and 629). Only the machine-wide
  queue is skipped by a single suite (`run-lock.sh`, `run_lock_queues`).
- *not attested.* `bash scripts/selftest.sh <suite>` is permitted by
  `Bash(bash scripts/selftest.sh:*)`, and
  `bash scripts/selftest-needed.sh --floors` by
  `Bash(bash scripts/selftest-needed.sh:*)`, both already on the
  `allowed-tools` line of `advance-story.md` and `complete-story.md`. An
  attested single suite (`bash scripts/attest.sh -- bash scripts/selftest.sh <suite>`)
  is **not** on those lines, and this story does not add it: the early run
  is a look, and the record that judges is the `--changed` run's.

Step 1's opening ("Start step 2's self-test before the review is
dispatched ... on `run` start the run as step 2 says, so the review runs
beside it") is not edited: "as step 2 says" now includes the floor suites,
so they run first, the `--changed` run starts when they have passed, and the
review is dispatched beside it as today (PO decision 2 in `## Notes`).
`procedure.sh`'s marker lines are untouched. `complete-story.md` defers to
this step and is not edited.

**C-4. The guard for AC-5** lives in `.claude/tests/selftest-needed.test.sh`,
which already reads step 2 through `procedure_view` (its `AS_STEP2`, test
lines 1502 to 1517: from the line that is exactly
`` 2. `bash scripts/selftest-needed.sh` — it answers `run` (exit 0) when the ``
to the next line beginning `3. `, each line trimmed, joined by single
spaces). That suite has no `<path>: <reason>` guard today; its step checks
are phrase counts over `AS_STEP2`. The new guard takes the shape of
`procedure_problems` in `procedure.test.sh` (line 348) and
`attest_problems` in `attest.test.sh` (line 1017): a function over a root,

    floors_step_problems <root>

which reads step 2 of `procedure_view <root>` as above and prints one line
`<path>: <reason>` per violation, nothing on a compliant tree, and always
returns 0. `<path>` is the fixed text `.claude/harness/procedure.md`. The
phrases, each matched as a fixed substring of the joined step:

| | phrase | AC-5 clause |
|---|---|---|
| N1 | `` `bash scripts/selftest-needed.sh --floors` `` | asks `--floors` |
| N2 | `` `bash scripts/selftest.sh <suite>` `` | runs each named suite on its own |
| N3 | `one after another` | one after another |
| N4 | ``do not start the `--changed` run on that tree`` | a failure stops the `--changed` run |
| N5 | ``The `--changed` run still selects and runs these suites`` | nothing is taken out of it |
| CHG | `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` | the run |

- **Reason 1**, `step 2 does not run the suites whose floor changed before the --changed run`:
  printed once when the step cannot be found or any of N1 to N5 is absent.
- **Reason 2**, `step 2 asks --floors after the --changed run has started`:
  printed once when N1 and CHG are both present and the first N1 does not
  come before the first CHG.

Reason 1 first. N1's closing backtick keeps it apart from the HARNESS-075
needle `` `bash scripts/selftest-needed.sh` ``, and CHG's opening backtick
keeps it apart from the attested command, which follows `-- `. The suite
asserts: nothing over `$REPO_ROOT`; nothing over a compliant-by-construction
fixture; AC-5's two controls, each exactly one line; and one regression per
phrase N1 to N5 (the compliant fixture with that phrase alone removed gives
exactly reason 1), so that each clause of AC-5 has an assertion that fails
when that clause is broken. A fixture is a root holding a stub
`.claude/commands/advance-story.md` and a `.claude/harness/procedure.md`.

**C-5. Oracle partition.** AC-1 to AC-3 and AC-5 are **mechanical**: pin
stdout whole, the exit status, and stderr as C-1 words it (whole lines for
`no floor changed` and for each exit-0 line; the prefix
`selftest-needed: --floors: cannot compare: ` for the no-comparison cases,
whose reason text is `fallback`'s). AC-4 is **settled**: the failure it
reproduces is the audit's, and the floor line is `selftest.sh`'s existing
output (line 671), read out rather than reworded. No criterion is
oracle-free, and none names a statistic or a threshold.

**C-6. Fixtures.** AC-1 to AC-4 need a real git checkout with a merge base;
the suite already builds them (`new_fixture`, `put`, `commit_all`,
`story_branch`, `run_sn`, test lines 40 to 79; `es_run` for a mode's
stdout and stderr). `new_fixture` is `make_project_fixture`
(`_lib.sh`, line 162), which copies the real `scripts/` and `.claude/hooks/`
into the fixture, so the fixture already holds `scripts/selftest.sh` and
the two files it sources, `scripts/run-lock.sh` (required, line 625) and
`scripts/host-load.sh` (optional, line 631). `selftest.sh` does not source
`.claude/tests/_lib.sh`. AC-4's `alpha` is a stub suite that prints its own
summary line, `alpha: 3 passed, 0 failed`, which is what `executed_count`
reads (ending at line 337); `selftest.test.sh` runs fixture copies of
`selftest.sh` the same way, under the outer run's lock. AC-4's passing
control ends `1 harness suite(s) passed.` with exit 0. No new dependency,
test or production.

**C-7. Baselines the story may read out, not re-derive.**

- From the audit (CY2-6 and ST2-1): local `--changed` runs since 2026-11-15
  took 249 s to 11,601 s; two runs on 2026-12-05 took 192 and 193 minutes
  and the first failed only on `attest did 224 … floor of 226`; 11 of 19
  failed harness self-tests failed only on a floor. These are the audit's
  evidence: the story depends on none of them, and re-verifies none.
- Single-suite durations on the Windows host, read at PLANNED from the main
  checkout's machine-local `.claude/state/attest.log` (records since
  2026-11-01, under whatever load the host carried): `floors` 1 to 14 s,
  `procedure` 37 to 175 s, `attest` 331 s, `gates` 478 s,
  `selftest-needed` 249 to 711 s, `run-queue` 235 to 1,066 s. The story as
  cut said nobody had measured these; they were on disk. They are why C-3
  says *detached*.

No criterion depends on any of these numbers.

**C-8. This story is its own first user.** It raises `selftest-needed`'s
floor (1234 today, in `floors.conf` line 70 and in `floors.test.sh`'s
table), so at its own GATES → REVIEW `--floors` must name `floors` and
`selftest-needed`, and step 2 as amended has the orchestrator run both
before `--changed`. The procedure a session follows is the worktree's own
`procedure.md`, so the new passage is in force for this story's own
GATES → REVIEW. Record both runs' last lines in `## Notes`.

**What PLANNED measured (2026-12-09).** C-3's passage was inserted into a
scratch clone of `7384ce0` and the eleven suites that read the procedure
(`attest`, `boundaries`, `dispatch`, `phase`, `policy`, `procedure`,
`reporting`, `run-queue`, `selftest-needed`, `shipped-docs`, `story`) were
run over it, to learn before RED whether an existing pin refuses the
wording. Result: none does.

    SELFTEST_JOBS=4 bash scripts/selftest.sh attest boundaries dispatch phase policy procedure reporting run-queue selftest-needed shipped-docs story
    assertion floors: all 11 suite(s) met their declared floor (4383 assertions executed, 4383 declared).
    11 harness suite(s) passed.

What that shows and what it does not: no existing assertion in those eleven
suites fails on this passage, at these counts, so GREEN can insert it as
written. It was one run in a clone, of the passage only: the script, the new
tests and the floor change were not in it, and a reworded passage is a new
question. The clone was deleted afterwards and nothing was written in this
worktree.

### Callers of what this story changes

`scripts/selftest-needed.sh` gains a mode; the two existing modes keep their
arguments, exit codes and output, which AC-3's control pins. What changes
for an existing reader is the usage text (one more line) and the header.
`rg 'selftest-needed\.sh'` over the tree on `7384ce0`, outside
`docs/backlog`, `docs/wiki/audits` and `floors.conf`'s history comments:

| Caller | What it does with the script | Touched by this story |
|---|---|---|
| `scripts/selftest.sh:380`, `:386` | `--ci`: checks the file exists, runs `selftest-needed.sh "origin/$ci_base"` (run/skip mode) | no; mode unchanged |
| `scripts/selftest.sh:425` | `--changed`: runs `selftest-needed.sh --suites "${@:2}"`, parses stdout, stderr and status | no; mode unchanged |
| `scripts/selftest.sh:9`, `:86` to `:88`, `:171`, `:342`, `:390` | comments and one message naming the script | no |
| `scripts/proven-tree.sh:128` | comment | no |
| `.claude/harness/procedure.md:316`, `:365`, `:379` | step 1 and step 2 name the run/skip call and `--suites` | step 2 gains C-3's passage; these three lines stay |
| `.claude/commands/advance-story.md:5`, `complete-story.md:5` | `allowed-tools: ... Bash(bash scripts/selftest-needed.sh:*)` | no; the prefix already permits `--floors` |
| `.claude/commands/complete-story.md:59` | prose, defers to the procedure | no |
| `CLAUDE.md:160`, `:161` | the command list's two lines | no (`## Out of scope`) |
| `.github/workflows/gates.yml:137`, `:198` | comments | no |
| `.claude/tests/selftest-needed.test.sh` | the suite: `run_sn`, `gf_run`, `es_run`; usage cases at 245 to 256 and 846 to 851 (exit 2, empty stdout, non-empty stderr; the usage text itself is pinned nowhere); header pins at 1016 to 1040, 1450 to 1474, 1686 to 1707, 1834 to 1852 (C-1); step-2 phrase counts at 1524 to 1533, 1709 to 1712, 1855 to 1858 | new blocks added; no existing assertion edited |
| `.claude/tests/selftest.test.sh:2338` to `:2635` | stubs `selftest-needed.sh` for `--ci` and asserts what it was asked | no |
| `.claude/tests/procedure.test.sh` (needle `STEP_NEEDED`, line 112; `needed_before`, line 337; `OLD_SELFTEST`, line 1208) | exact code spans `` `bash scripts/selftest-needed.sh` `` and `` `bash scripts/selftest.sh` `` in step 2, and their order against the `--changed` span | no; C-3's spans `` `... --floors` `` and `` `... <suite>` `` are neither |
| `.claude/tests/dispatch.test.sh:696` to `:1315` | its own fixture copies of step 2 | no |
| `.claude/tests/run-queue.test.sh:1001`, `:1331` | `scripts/selftest-needed.sh --suites` in a table of commands that do not queue | no |
| `.claude/tests/boundaries.test.sh:4332`, `doctor.test.sh:839` | comments | no |

Readers of step 2's text, which C-3 changes: the eleven suites above, each
through `procedure_view`. "What PLANNED measured" has what they said.

**RED's handoff states that this list was checked against the tree**, with
the `rg` it ran and any line that had moved.

## Deferred verifications

**DV-1. The defect put back.** With the comparison in
`scripts/selftest-needed.sh` made blind to a changed value (the two sides
compared as equal), AC-1's assertion **must** fail: `--floors` prints
nothing where the fixture changed `alpha`'s floor. RED cannot run this:
there is no `--floors` mode to mutate in RED. **Owner: GATES.** Run it with
`bash scripts/mutate.sh scripts/selftest-needed.sh '<expression>' -- bash scripts/selftest.sh selftest-needed`,
the expression chosen against the code GREEN wrote. Paste the failing
assertion and the restore line here.

**Result (GATES, 2026-12-09): caught.** The comparison made blind with
`s/b\[s\] != w\[s\]/b[s] != b[s]/` (an added line is still named; a changed
value no longer is):

    === mutate: scripts/selftest-needed.sh (1 line(s) changed by s/b\[s\] != w\[s\]/b[s] != b[s]/) ===
      217 -           if (!(s in b) || b[s] != w[s]) print s "\t" ((s in b) ? b[s] : "none") "\t" w[s]
      217 +           if (!(s in b) || b[s] != b[s]) print s "\t" ((s in b) ? b[s] : "none") "\t" w[s]
        FAIL AC-1: a COMMITTED change of alpha's floor names alpha and floors [from root]: exits 0
        FAIL AC-1: a COMMITTED change of alpha's floor names alpha and floors [from root]: stdout is exactly the pinned list
    selftest-needed: 1400 passed, 104 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-149/.claude/state/mutations/scripts_selftest-needed.sh.20261209T174832Z.1270.bak) ===
      217:           if (!(s in b) || b[s] != w[s]) print s "\t" ((s in b) ? b[s] : "none") "\t" w[s]

**DV-2. The mode, probed against a real line of the tree.** The mode is a
rule over the real `floors.conf`, whose lines are padded and sit above a
thousand lines of history comments that no fixture reproduces, so it is
probed there and not only on fixtures (`rules.md`, non-negotiables). With
the real line `floor | attest        | 260` changed to another number,
`bash scripts/selftest-needed.sh --floors` run in this repository **must**
print `attest` and `floors` (beside whatever this story's own diff already
names, which C-8 says is `floors` and `selftest-needed`), and without the
mutation it must not print `attest`. RED cannot run this: the mode does not
exist. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/tests/floors.conf 's/^\(floor | attest  *| \)[0-9][0-9]*$/\19999/' -- bash scripts/selftest-needed.sh --floors ``

PLANNED ran the expression through `sed -n ...p` on `7384ce0`: it rewrites
exactly one line, to `floor | attest        | 9999`. Paste the mutated
run's output, the same command's output without the mutation, and the
restore line here.

**Result (GATES, 2026-12-09): holds.** Mutated, then unmutated:

    === mutate: .claude/tests/floors.conf (1 line(s) changed by s/^\(floor | attest  *| \)[0-9][0-9]*$/\19999/) ===
      41 - floor | attest        | 260
      41 + floor | attest        | 9999
    selftest-needed: --floors: attest: .claude/tests/floors.conf 260 -> 9999
    selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
    selftest-needed: --floors: selftest-needed: .claude/tests/floors.conf 1234 -> 1504
    attest
    floors
    selftest-needed
    === mutate: command exited 0; restored (verified byte-for-byte against /d/adh-HARNESS-149/.claude/state/mutations/.claude_tests_floors.conf.20261209T174826Z.1305.bak) ===
      41: floor | attest        | 260
    --- the same command, no mutation:
    selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
    selftest-needed: --floors: selftest-needed: .claude/tests/floors.conf 1234 -> 1504
    floors
    selftest-needed

**DV-3. The guard, probed against a real line of the tree.** AC-5's guard
is a second rule over the tree, and over a different file: it reads the real
`procedure.md`. With the real step 2's `--floors` code span broken,
`floors_step_problems` over `$REPO_ROOT` **must** print
`.claude/harness/procedure.md: step 2 does not run the suites whose floor changed before the --changed run`,
and the suite's real-tree assertion must go red on it. RED cannot run this:
in RED the real step has no passage, so that assertion is red for the
ordinary reason and says nothing about whether it can see a broken one.
**Owner: GATES.**

`` bash scripts/mutate.sh .claude/harness/procedure.md 's/selftest-needed\.sh --floors`/selftest-needed.sh --floorz`/' -- bash scripts/selftest.sh selftest-needed ``

Paste the failing assertion and the restore line here.

**Result (GATES, 2026-12-09): caught**, by the real-tree assertion alone:

    === mutate: .claude/harness/procedure.md (1 line(s) changed by s/selftest-needed\.sh --floors`/selftest-needed.sh --floorz`/) ===
      377 -    `bash scripts/selftest-needed.sh --floors`: it names the suites whose
      377 +    `bash scripts/selftest-needed.sh --floorz`: it names the suites whose
        FAIL AC-5: over the real tree, floors_step_problems prints nothing
             expected:
             actual:   .claude/harness/procedure.md: step 2 does not run the suites whose floor changed before the --changed run
    selftest-needed: 1503 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-149/.claude/state/mutations/.claude_harness_procedure.md.20261209T175341Z.18658.bak) ===
      377:    `bash scripts/selftest-needed.sh --floors`: it names the suites whose

Budget (`rules.md`, "Mutation work per story"): DV-1 is the central claim's
"defect put back". DV-2 and DV-3 are the real-tree probes the law owes a
rule over the tree, and there are two because the story adds two such
rules over two files: the mode reads `floors.conf`, the guard reads
`procedure.md`, and neither probe can stand in for the other. Nothing else
is owed. AC-4's second half runs existing `selftest.sh` behaviour, the
single-suite floor check, which HARNESS-020 and the `selftest` suite already
earn; it is asserted here inside a fixture that is red in RED for want of
`--floors`, so it owes no mutation of its own. AC-3's control (the two
existing modes answer as before) passes on arrival by design; exhaustively
earning it is `/audit-mutations`' work, not this story's.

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

Planned by `bash scripts/plan.sh write HARNESS-149` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-09, second pass): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; dispatched from `/advance-story HARNESS-149` on `7384ce0`. No override.
- RED (2026-12-09): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override.
- GREEN (2026-12-09): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override.
- RED (R-1, R-2, 2026-12-09): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), two dispatches (edits, then runs). No override.
- GREEN (after R-1/R-2, 2026-12-09): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), carrying round 1 finding 1. No override.
- DIFF-REVIEW round 1 (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`). No override.
- DIFF-REVIEW round 2 (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`). No override.
- GATES (round 2 finding 1, 2026-12-09): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), edits only. No override.
- DIFF-REVIEW round 3 (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`). No override.

## Out of scope

- **Changing `--changed`.** Its selection, order, audit and queueing are
  untouched. Making it run floor-changed suites first, or stop early, is a
  different story.
- **Attesting the early runs.** They are run bare. An attested single suite
  is not on the commands' `allowed-tools` lines, and adding it would edit
  `advance-story.md` and `complete-story.md`, which this story does not
  touch. The record that judges stays the `--changed` run's.
- **A floor that is wrong without its line changing.** A story that removes
  assertions and leaves the floor alone fails the same way, and `--floors`
  does not name that suite: the audit's item is the changed floor. The
  `--changed` run still catches it.
- **Who writes the floor.** The feature-developer still reads the count off
  a run and writes both copies; this story does not move that.
- **`CLAUDE.md`'s "Running things" list.** The mode is documented in the
  script's header and in the step that uses it. `CLAUDE.md` is sent on every
  call, and the audit's item 10 wants it smaller.
- **A consumer's own suites beyond AC-2.** `project-floors.conf` is read;
  nothing else about a consumer's self-test changes.
- **Harness CI.** The audit's item 8 (the `--changed` run as a required
  Windows CI job) is a separate decision.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All new tests are five new describes appended to
`.claude/tests/selftest-needed.test.sh`, directly before `summary`. No
existing assertion, helper or fixture line was edited. Level: integration -
the fixture's own copy of `scripts/selftest-needed.sh` run in a real git
checkout (`new_fixture` = `make_project_fixture`), from the root and from
`src/` (`expect_suites`, 4 assertions per directory: exit status, stdout
whole, stdout line count, stderr whole). AC-4 also runs the fixture's copy of
`scripts/selftest.sh`. AC-5 is a `<path>: <reason>` guard over a root
(`floors_step_problems`), over the real tree and over throwaway roots.

Oracles as C-5 partitions them: AC-1..AC-3 and AC-5 mechanical (pinned
whole), AC-4 settled (selftest.sh's floor line read out). The two floors file
paths are never spelled whole in the suite (`$H115_F`, `$H131_FT`,
`$H149_PF` are two halves each), so HARNESS-115's "holds the whole path on no
line" pins and HARNESS-131 AC-2's selection stay true.

| AC | Case (describe `HARNESS-149 AC-n`) | Pinned | Assertions |
|---|---|---|---|
| AC-1 | committed alpha 3 -> 5 | stdout `alpha`,`floors`; stderr alpha line + floors copy line | 8 |
| AC-1 | staged alpha 3 -> 5 | same | 8 |
| AC-1 | unstaged alpha 3 -> 5 | same | 8 |
| AC-1 | beta 4 -> 6 and alpha 3 -> 2 in reverse file order, gamma unchanged | sorted `alpha`,`beta`,`floors`, gamma not named | 8 |
| AC-1 (+control) | gamma line ADDED (`none -> 2`) beside alpha re-padded, beta CRLF-ended, a commented `# floor \| delta \| 99`, delta unchanged | stdout `floors`,`gamma` only | 8 |
| AC-1 control | padding-only change of two lines | exit 1, empty, `no floor changed against main (merge-base <short>)` | 8 |
| AC-1 | no floors suite in the tree | stdout `alpha` only, no copy line | 8 |
| C-2 | floors file absent at merge base | `none -> 3`, not a failure | 8 |
| C-2 | suite repeated in one file: first line changed / last line changed | nothing / `3 -> 9` | 16 |
| C-2 | a line removed / a value `five` | nothing / `3 -> five` | 16 |
| AC-3 control | run/skip and `--suites` on the committed-change checkout | the unchanged run line; `all` with the R5 reason | 16 |
| AC-2 | project-mine 2 -> 4 in project-floors.conf | `project-mine` only, no `floors` | 8 |
| AC-2 | project-mine and alpha both changed | `alpha`,`floors`,`project-mine` (united, sorted) | 8 |
| AC-2 | `ghost` line added, no `ghost.test.sh` | exit 1, no floor changed | 8 |
| AC-2 | ghost in floors.conf + project-mine changed | `project-mine` only - `floors` needs a PRINTED name from floors.conf | 8 |
| AC-3 | no change; a source-only change | exit 1, no-floor-changed line | 16 |
| AC-3 / C-1 | `--floors release` vs `--floors` | alpha named against release; nothing against main | 16 |
| AC-3 | no origin/main or main | `cannot compare: no origin/main or main to compare against` | 8 |
| AC-3 control | run/skip on that checkout | its unchanged fallback run line | 6 |
| AC-3 | unrelated main | `cannot compare: no merge base with main` | 8 |
| AC-3 | not a git checkout | `cannot compare: not a git checkout` | 8 |
| AC-3 | merge-base blob of floors.conf deleted from `.git/objects` (+1 precondition) | `cannot compare: cannot read <floors.conf> at merge-base <short>` | 9 |
| AC-3 | `--floors main extra`, `--floors -x`, `--floors --suites`, `--suites --floors`, `main --floors` | exit 2, stdout empty, stderr exactly the three-line usage | 15 |
| AC-4 | alpha (3 assertions) floor 3 -> 5 | `--floors` names `alpha`; `selftest.sh alpha` exits non-zero and prints `FAIL alpha  did 3 units of work, below the floor of 5 in <floors.conf>` exactly once | 10 |
| AC-4 control | 3 -> padded 3 | `--floors` names nothing | 8 |
| AC-4 control | 2 -> 3 | `alpha` named; `selftest.sh alpha` exits 0, last line `1 harness suite(s) passed.` | 10 |
| AC-5 | real tree | `floors_step_problems "$REPO_ROOT"` prints nothing | 1 |
| AC-5 | compliant fixtures: C-3's passage as wrapped; one-line passage; same with CRLF | nothing | 3 |
| AC-5 control | step 2 as on 7384ce0 (lines 365-378) | exactly reason 1 | 1 |
| AC-5 control | the whole passage only after the `--changed` span | exactly reason 2 | 1 |
| AC-5 | step 2 head not found | exactly reason 1 | 1 |
| AC-5 | compliant step with N1, N2, N3, N4, N5 each removed alone | exactly reason 1, five times | 5 |

Total 270 (AC-1 112, AC-2 32, AC-3 86, AC-4 28, AC-5 12).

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

Dispatch: test-developer, declared `model: opus`; resolved model Opus 5.5
(`claude-opus-5-5`), no override.

**Command.** `bash scripts/selftest.sh selftest-needed` (attested:
`bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed`).

**Record of the RED run** (Windows host, local, 2,907 s):

    command:  bash scripts/selftest.sh selftest-needed
    tree:     f38527cfe34ed10fe1ec620df9c19a4485dd7d1a
    status:   ok
    exit:     1
    duration: 2907s
    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261209T163714Z.17276.log

Verbatim excerpt from that log:

    HARNESS-149 AC-1: --floors names each suite whose floor line changed, committed, staged or in the working tree
      FAIL AC-1: a COMMITTED change of alpha's floor names alpha and floors [from root]: exits 0
           expected: 0
           actual:   2
      FAIL AC-1: a COMMITTED change of alpha's floor names alpha and floors [from root]: stdout is exactly the pinned list
           expected: alpha
           floors
           actual:
      FAIL AC-1: a COMMITTED change of alpha's floor names alpha and floors [from root]: stderr is exactly the pinned text
           expected: selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
           selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
           actual:   usage: bash scripts/selftest-needed.sh [base-ref]
                  bash scripts/selftest-needed.sh --suites [base-ref]
    ...
      FAIL AC-3: a floors file in the merge base's tree that cannot be read from it: ... [from root]: stderr is exactly the pinned text
           expected: selftest-needed: --floors: cannot compare: cannot read .claude/tests/floors.conf at merge-base 5a50081
           actual:   usage: bash scripts/selftest-needed.sh [base-ref]
    ...
      FAIL AC-3: `--floors main extra` prints exactly the three-line usage text on stderr
           expected: usage: bash scripts/selftest-needed.sh [base-ref]
                  bash scripts/selftest-needed.sh --suites [base-ref]
                  bash scripts/selftest-needed.sh --floors [base-ref]
    ...
    HARNESS-149 AC-5: step 2 runs the suites whose floor changed, one after another, before the --changed run
      FAIL AC-5: over the real tree, floors_step_problems prints nothing
           expected:
           actual:   .claude/harness/procedure.md: step 2 does not run the suites whose floor changed before the --changed run

    selftest-needed: 1330 passed, 174 failed
    FAIL selftest-needed  did 1330 units of work, below the floor of 1504 in .claude/tests/floors.conf

**Why it is the right failure.** Every red assertion is the `--floors` mode
being absent (`--floors` is today a `-`-prefixed argument: exit 2, empty
stdout, the two-line usage) or the step-2 passage being absent from the real
procedure. 1330 = 1234 existing assertions, all passing, plus 96 new ones
that pass on arrival by design. No syntax, fixture or precondition failure:
the unreadable-blob precondition passed. 1330 + 174 = 1504.

**`bash scripts/attest.sh -- bash scripts/gates.sh --fast`:** `last: All
required gates passed (0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261209T172559Z.73352.log`. Every gate in this
repository is unconfigured, so nothing here judges the tests; the judging
run is the self-test. Also run: `bash scripts/selftest.sh floors` gives
`floors: 9 passed, 0 failed`, so the table copy matches. `check-sigpipe.sh`
and `check-grep-count.sh` give 0 findings over 70 files.

**Files touched.** `.claude/tests/selftest-needed.test.sh` (five new
describes before `summary`, with no line deleted: `git diff` shows only
additions), `.claude/tests/floors.conf` (`selftest-needed` 1234 -> 1504 and a
history entry), `.claude/tests/floors.test.sh` (table `selftest-needed 1504`),
and this story (`## Test plan`, this section). VERSION was not bumped.

**The floor derivation.** 270 new unconditional assertions (the per-case table
in `## Test plan`: AC-1 112, AC-2 32, AC-3 86, AC-4 28, AC-5 12), counted by
hand, and the same figure measured twice. (1) The new blocks run alone,
after the suite's first 226 assertions, gave `322 passed, 174 failed`:
496 - 226 = 270. (2) The attested whole-suite run gave 1330 + 174 = 1504 =
1234 + 270. selftest.sh counts *passed* assertions, so RED sits at 1330,
below the floor. That is this RED. GREEN's run must show
`selftest-needed: 1504 passed, 0 failed`.

**What each test pins** is the table in `## Test plan`, one row per case
with its AC. Exact lines are as in C-1. The two floors-file paths are always
built from halves (`$H115_F`, `$H131_FT`, `$H149_PF`). The output prints them
whole, and the source does not.

**The interface the tests pin (stated as fact).**

- `bash scripts/selftest-needed.sh --floors [base-ref]`, run as the fixture's
  copy (`$d/scripts/selftest-needed.sh`) from the fixture root and from
  `src/`.
- stdout: the names, sorted (LC_ALL=C), one per line, with nothing else.
- exit 0 stderr: exactly one line per name, in stdout's order. Each is
  `selftest-needed: --floors: <suite>: <file> <old> -> <new>`, where `<file>`
  is `.claude/tests/floors.conf` or `.claude/tests/project-floors.conf`,
  `<old>` is the trimmed value at the merge base or `none`, and `<new>` is
  the trimmed value in the working tree. The added `floors` name has the line
  `selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf`.
  **No header line and no other stderr line.**
- exit 1, nothing changed: stderr exactly one line,
  `selftest-needed: --floors: no floor changed against <base> (merge-base <short>)`,
  where `<short>` is `git rev-parse --short <base>`'s output. In every fixture
  the merge base is the base itself.
- exit 1, no comparison: stderr exactly one line, `selftest-needed: --floors:
  cannot compare: <reason>`. The reasons pinned are `no origin/main or main
  to compare against`, `no merge base with main`, `not a git checkout`, and
  `cannot read .claude/tests/floors.conf at merge-base <short>`. These are
  whole lines: C-1 and C-2 give each reason's exact text, so this is stricter
  than C-5's "prefix" but within the contract.
- exit 2: stdout empty and stderr **exactly** the three lines
  `usage: bash scripts/selftest-needed.sh [base-ref]` /
  `       bash scripts/selftest-needed.sh --suites [base-ref]` /
  `       bash scripts/selftest-needed.sh --floors [base-ref]`. The usage
  function is shared, so the two existing lines must keep their exact text.
- AC-5: `floors_step_problems` is defined **in the test file**. GREEN writes
  no guard, only the passage in `procedure.md`. The guard needs step 2
  (from the line that is exactly `` 2. `bash scripts/selftest-needed.sh` — it
  answers `run` (exit 0) when the `` to the next `3. `, joined) to hold N1 to N5
  of C-4 as fixed substrings, with the first N1 before the first CHG. The
  C-3 passage as written in the Contract satisfies it: the test's
  "wrapped" fixture is that passage verbatim.

**What the tests do NOT constrain:** the git plumbing that reads the
merge-base blob, the implementation's parsing code (only its results), the
header comment's wording (C-1's prohibitions on three strings are pinned by
existing HARNESS-126 assertions, not new ones), and the passage's wording
outside N1 to N5 and CHG.

**Passed on arrival (96), and what earns them:**

- Empty-stdout and zero-line pins on exit-1 cases (48). They are paired in
  every call with exit and stderr assertions that are red now.
- Usage cases: exit 2 and empty stdout (10). These are today's behaviour,
  and the stderr pin beside them is red.
- AC-3 controls: run/skip and `--suites` unchanged on the same checkouts
  (22). They pass by design; earning them exhaustively is
  `/audit-mutations`' work (story budget paragraph).
- The unreadable-blob precondition (1).
- AC-4's single-suite runs (4). This is existing selftest.sh behaviour, earned
  by HARNESS-020 and the `selftest` suite (budget paragraph).
- AC-5's fixture assertions (11). The guard is test code and has no
  production half to mutate. Its discrimination is shown by the two controls
  and the five per-phrase regressions, each giving exactly the reason it
  claims, against compliant fixtures that give nothing. These were run in
  RED, not merely claimed. The one real-tree assertion is red for the
  ordinary reason.

**Negative controls: expected values, all observed in this RED run** (they
are fixtures, not the missing module):

| Control | Expected | Measured in RED |
|---|---|---|
| step 2 as on 7384ce0 (lines 365-378) | exactly reason 1 | exactly reason 1 (pass) |
| passage only after the `--changed` span | exactly reason 2 | exactly reason 2 (pass) |
| each of N1..N5 removed | exactly reason 1, x5 | x5 (pass) |
| compliant: wrapped / one-line / CRLF | nothing | nothing (pass) |
| padding-only change, 3 -> padded 3 (AC-1, AC-4) | exit 1, no floor changed | exit 2, usage (red, as expected) |

GREEN confirms the `--floors` controls when the mode exists.

**Deferred verifications.** DV-1, DV-2 and DV-3 are GATES-owned and **declined
here: I cannot run them in RED.** There is no `--floors` mode to mutate, and
the real step 2 has no passage to break. None was claimed.

**Callers list, checked against the tree.** I ran
`git grep -n 'selftest-needed\.sh' -- . ':!docs/backlog' ':!docs/wiki/audits' ':!.claude/tests/floors.conf' ':!.claude/tests/selftest-needed.test.sh'`
on this branch. Every row of the Contract's table is present at its stated
lines. Some lines it lists differ:

- `procedure.test.sh`'s `needed_before` is at line 338, not 337 (337 is its
  comment).
- `selftest.test.sh` also names the script at 2054 and 2333, both comments.
- `procedure.test.sh` and `dispatch.test.sh` name it on many more lines,
  which are fixture text and comments inside the ranges the table gives.

Nothing outside the script pins its usage text or the string `--floors`
(`git grep 'usage: bash scripts/selftest-needed\|--floors'`: only
`scripts/selftest-needed.sh:96`). No caller changes.

**For GREEN.**

- Every stderr line in this mode is pinned **whole**. Do not add a header
  line as `--suites` does.
- In the CRLF/padding control, the working tree's `beta` line ends in `\r`
  and must read as unchanged, so drop the CR before trimming (`load_floors`
  does).
- The unreadable-blob fixture leaves the merge base's commit and tree
  readable and only the blob missing. `git merge-base` and
  `git rev-parse --short` still succeed there, so the read itself has to
  fail closed.
- C-8: once GREEN lands, this story's own `--floors` should name `floors`
  and `selftest-needed`.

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


### R-1 (the comparison step failing, and a floors file at real size)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-09, diff review round 1, finding 2
- **Which tests, and what was wrong:** AC-3's "cannot compare" cases pin
  four causes, and every fixture floors file is under 100 bytes. Nothing
  fails when the line-reading `awk` itself fails, or when a floors file is
  as large as the real one (130,888 bytes on this branch). Finding 1 shows
  the cost: on Linux, past 131,072 bytes, the mode answers "no floor
  changed" with every assertion green.
- **How found:** diff review round 1, finding 2, reproduced on WSL Ubuntu
  24.04 (gawk 5.2.1).
- **What it asserts now:** two new cases at the end of the HARNESS-149 AC-3
  describe in `.claude/tests/selftest-needed.test.sh`, 35 assertions, every
  one unconditional.
  (a) The stub is `$WORK/h149bin/awk`: it exits 126 when any argument holds
  the text `floor`, and otherwise execs the real awk. It breaks only the
  floor-reading step: `lib.sh` holds no `floor` anywhere, and no other awk
  program the script runs before that step names it (the two that print the
  result run only after it succeeds). The broader exit-2 stub of HARNESS-077
  would fail `cannot load` or `classify_stdin` first and pass for the wrong
  reason. **This binds GREEN:** the floor-reading awk program has to keep
  naming the kind `floor` in its argument text (today `kind != "floor"`), or
  the stub stops reaching it. Cases, in order:
  `R-1 precondition: with the stub first on PATH, an awk program not naming
  floor runs as awk`; `R-1 precondition: ... an awk program naming floor
  exits 126`; `R-1 control: without the stub, this checkout's alpha 3 -> 5
  names alpha and floors` (expect_suites, 8); `R-1: an awk that fails reading
  the floor lines is cannot compare, never no floor changed [from root|
  subdir]`: exits 1, stdout is empty, stderr is exactly one line, the line
  begins `cannot compare: ` (`selftest-needed: --floors: cannot compare: `);
  `R-1 control: under the same stub --suites answers as without it, so the
  stub breaks only the floor reading [from root|subdir]`: exit 0, stdout
  exactly `all`, one line, stderr exactly the `floors.conf is mapped by no
  rule` line.
  (b) `R-1 precondition: floors.conf is over 131,072 bytes at the merge base
  and in the working tree` (a comment block of 1,000 lines of 146 bytes on
  both sides, 146,018 bytes in all), then `R-1: a floors.conf over 131,072
  bytes with alpha 3 -> 5 still names alpha and floors` (expect_suites, 8:
  stdout `alpha`, `floors`, stderr the alpha line and the floors copy line).
  The `selftest-needed` floor rises 1504 -> 1547 with R-2's 8, in
  `.claude/tests/floors.conf` and `floors.test.sh`'s table.
- **What earns it:** run by the second RED dispatch (test-developer,
  resolved Opus 5.5, `claude-opus-5-5`), 2026-12-09, against
  `scripts/selftest-needed.sh` as it stands before GREEN.
  (a) is red against the current code on this Windows host: the stubbed
  `--floors` run says `no floor changed`, so exactly the two "begins
  `cannot compare: `" assertions fail (one per directory), and nothing else
  in the suite does. Attested run, record
  `last:     1 of 1 harness suite(s) FAILED.`, log
  `.claude/state/attest-logs/20261209T182915Z.1774.log`, tree
  `c05ede93105fea968a9089432f7f50833d6be4f0`, exit 1, 312 s:

    $ bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed
      HARNESS-149 AC-3: no floor changed, or no comparison, is exit 1 with one stderr line; bad arguments are usage
        FAIL R-1: an awk that fails reading the floor lines is cannot compare, never no floor changed [from root]: the line begins `cannot compare: `
             expected: selftest-needed: --floors: cannot compare: 
             actual:   selftest-needed: --floors: no floor changed
        FAIL R-1: an awk that fails reading the floor lines is cannot compare, never no floor changed [from subdir]: the line begins `cannot compare: `
             expected: selftest-needed: --floors: cannot compare: 
             actual:   selftest-needed: --floors: no floor changed
    ...
    selftest-needed: 1545 passed, 2 failed
    FAIL selftest-needed  did 1545 units of work, below the floor of 1547 in .claude/tests/floors.conf
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.

  Executed 1545 + 2 = 1547, the new floor; the floors line fails only
  because two of them are red.
  (b) passes on arrival on this Windows host (it is green in the run
  above), where an environment string of 1,000,000 bytes still reaches
  awk. It is earned on Linux: WSL `Ubuntu-24.04` (kernel
  6.18.58.1-microsoft-standard-WSL2, GNU Awk 5.2.1), a WSL-side `git clone`
  of this branch's committed tip `e764a55`, the three working-tree test
  files (`floors.conf`, `floors.test.sh`, `selftest-needed.test.sh`) copied
  in with CRs stripped, and each of those plus `scripts/selftest-needed.sh`
  checked with `cmp` against the worktree (all four identical), then
  `bash scripts/selftest.sh selftest-needed`, exit 1. Both expect_suites
  directories are red with `Argument list too long` and `no floor changed`,
  and (a)'s two are red here too. The copy was removed afterwards.

    $ bash scripts/selftest.sh selftest-needed     # WSL Ubuntu-24.04, pre-fix source
        FAIL R-1: an awk that fails reading the floor lines is cannot compare, never no floor changed [from root]: the line begins `cannot compare: `
             expected: selftest-needed: --floors: cannot compare: 
             actual:   selftest-needed: --floors: no floor changed
        FAIL R-1: an awk that fails reading the floor lines is cannot compare, never no floor changed [from subdir]: the line begins `cannot compare: `
             expected: selftest-needed: --floors: cannot compare: 
             actual:   selftest-needed: --floors: no floor changed
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from root]: exits 0
             expected: 0
             actual:   1
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from root]: stdout is exactly the pinned list
             expected: alpha
             floors
             actual:   
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from root]: stdout has exactly 2 line(s)
             expected: 2
             actual:   0
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from root]: stderr is exactly the pinned text
             expected: selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
             selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
             actual:   /tmp/tmp.jvZIx4dPzf/scripts/selftest-needed.sh: line 218: /usr/bin/awk: Argument list too long
             selftest-needed: --floors: no floor changed against main (merge-base caaf749)
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from subdir]: exits 0
             expected: 0
             actual:   1
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from subdir]: stdout is exactly the pinned list
             expected: alpha
             floors
             actual:   
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from subdir]: stdout has exactly 2 line(s)
             expected: 2
             actual:   0
        FAIL R-1: a floors.conf over 131,072 bytes with alpha 3 -> 5 still names alpha and floors [from subdir]: stderr is exactly the pinned text
             expected: selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
             selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
             actual:   /tmp/tmp.jvZIx4dPzf/scripts/selftest-needed.sh: line 218: /usr/bin/awk: Argument list too long
             selftest-needed: --floors: no floor changed against main (merge-base caaf749)
    ...
    selftest-needed: 1591 passed, 10 failed
    assertion floors: all 1 suite(s) met their declared floor (1591 assertions executed, 1547 declared).
    1 of 1 harness suite(s) FAILED.

  The R-1(b) precondition (both sides over 131,072 bytes) passed there, so
  the red is the size and not the fixture. Linux executed 1601 assertions
  where Windows executed 1547; which cases account for the 54 was not
  checked here (the floor is met on both). CI on ubuntu sees only the final, fixed
  tree, so it can confirm (b) green and never this red; this WSL run is the
  only red (b) has.

### R-2 (each name once, across the two floors files)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-09, diff review round 1, finding 3
- **Which test, and what was wrong:** C-1 says each suite is named once, but
  no fixture puts the same suite in `floors.conf` and `project-floors.conf`,
  so deleting the `case "$seen"` line leaves every assertion green.
- **How found:** diff review round 1, finding 3.
- **What it asserts now:** one new case at the end of the HARNESS-149 AC-2
  describe, `R-2: alpha changed in floors.conf and added to
  project-floors.conf is named once, with floors.conf's line alone`
  (expect_suites, 8 assertions, from root and from `src/`): `floors.conf`
  changes `alpha` 3 -> 5 and `project-floors.conf`, absent at the merge
  base, is written with `floor | alpha | 5`. Exit 0, stdout exactly `alpha`,
  `floors` (two lines), stderr exactly the `floors.conf 3 -> 5` line for
  `alpha` and the floors copy line.
- **What earns it:** it passes on arrival, so it is earned by putting the
  defect back, in the run dispatch, with
  `bash scripts/mutate.sh scripts/selftest-needed.sh '/\$fl_s "\*) continue ;; esac/d' -- bash scripts/selftest.sh selftest-needed`
  (kept inline here so that no block stands in for the output before it is
  pasted). The expression matches exactly one line of the file, line 221,
  `      case "$seen" in *" $fl_s "*) continue ;; esac` (checked with
  `sed -n '/.../='`, which prints `221` alone); line 230's
  `case "$seen" in *" floors "*)` does not match. Expected red: the R-2
  case's stdout becomes `alpha`, `alpha`, `floors` (3 lines) and stderr
  gains `project-floors.conf none -> 5` for alpha, so its stdout, line-count
  and stderr assertions fail from both directories.
  Run by the second RED dispatch (test-developer, resolved Opus 5.5,
  `claude-opus-5-5`), 2026-12-09, on this Windows host. Exactly as
  expected: six R-2 assertions red (stdout list, line count, stderr, from
  root and from `src/`); its exit-0 assertions stay green. R-1(a)'s two
  "begins `cannot compare: `" assertions are red here as well, because the
  source is pre-GREEN, not because of the mutation (they are red in the
  unmutated run above). Restore verified by `mutate.sh`, and
  `bash scripts/mutate.sh --check` afterwards printed `mutate: no stranded
  mutation; nothing of a previous run is in the tree.`

    === mutate: scripts/selftest-needed.sh (1 line(s) changed by /\$fl_s "\*) continue ;; esac/d) ===
      221 -       case "$seen" in *" $fl_s "*) continue ;; esac

    === mutate: running bash scripts/selftest.sh selftest-needed ===
    ...
      HARNESS-149 AC-2: project-floors.conf names its suite and never adds floors; a suite with no file names nothing
        FAIL R-2: alpha changed in floors.conf and added to project-floors.conf is named once, with floors.conf's line alone [from root]: stdout is exactly the pinned list
             expected: alpha
             floors
             actual:   alpha
             alpha
             floors
        FAIL R-2: alpha changed in floors.conf and added to project-floors.conf is named once, with floors.conf's line alone [from root]: stdout has exactly 2 line(s)
             expected: 2
             actual:   3
        FAIL R-2: alpha changed in floors.conf and added to project-floors.conf is named once, with floors.conf's line alone [from root]: stderr is exactly the pinned text
             expected: selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
             selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
             actual:   selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
             selftest-needed: --floors: alpha: .claude/tests/project-floors.conf none -> 5
             selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
        FAIL R-2: alpha changed in floors.conf and added to project-floors.conf is named once, with floors.conf's line alone [from subdir]: stdout is exactly the pinned list
             expected: alpha
             floors
             actual:   alpha
             alpha
             floors
        FAIL R-2: alpha changed in floors.conf and added to project-floors.conf is named once, with floors.conf's line alone [from subdir]: stdout has exactly 2 line(s)
             expected: 2
             actual:   3
        FAIL R-2: alpha changed in floors.conf and added to project-floors.conf is named once, with floors.conf's line alone [from subdir]: stderr is exactly the pinned text
             expected: selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
             selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf
             actual:   selftest-needed: --floors: alpha: .claude/tests/floors.conf 3 -> 5
             selftest-needed: --floors: alpha: .claude/tests/project-floors.conf none -> 5
             selftest-needed: --floors: floors: .claude/tests/floors.test.sh holds a copy of .claude/tests/floors.conf

      HARNESS-149 AC-3: no floor changed, or no comparison, is exit 1 with one stderr line; bad arguments are usage
        FAIL R-1: an awk that fails reading the floor lines is cannot compare, never no floor changed [from root]: the line begins `cannot compare: `
        ...
        FAIL R-1: an awk that fails reading the floor lines is cannot compare, never no floor changed [from subdir]: the line begins `cannot compare: `
    ...
    selftest-needed: 1539 passed, 8 failed
    FAIL selftest-needed  did 1539 units of work, below the floor of 1547 in .claude/tests/floors.conf

    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.

    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-149/.claude/state/mutations/scripts_selftest-needed.sh.20261209T183440Z.56.bak) ===
      221:       case "$seen" in *" $fl_s "*) continue ;; esac

Carried to GREEN: round 1, findings 1

## Diff review

### Round 1 (2026-12-09)

Dispatch: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`), no override. It ran beside the attested
`--changed` self-test on tree `e764a55` + the GATES → REVIEW Notes line, and
changed no file. Report, pasted whole:

Diff review, HARNESS-149, round 1. Resolved model: Fable 5.2 (`claude-fable-5-2`), with no override that I can see. I changed no file and wrote nothing in `D:/adh-HARNESS-149`. Experiments ran in the session scratchpad and in a throwaway clone under WSL's `/tmp`, since removed.

**What this change does:** `scripts/selftest-needed.sh` gains a `--floors` mode. It compares the two floors files at the merge base with the working tree and prints the suites whose floor (the minimum assertion count a suite must execute) changed, plus `floors` when the change is in `floors.conf`. GATES → REVIEW step 2 in `procedure.md` now tells the orchestrator to run each named suite on its own before the long `--changed` run, so a wrong floor fails in minutes and not hours.

Load assumed: `.claude/tests/floors.conf` as it stands and as it grows. It is 130,888 bytes on this branch and was 14,456 on 2026-10-04, 78,620 on 2026-11-12 and 102,207 on 2026-11-29. This story's own history comment added about 1 KB.

**Must fix:**

1. **On Linux the mode answers "no floor changed" once `floors.conf` passes about 131,000 bytes** (`scripts/selftest-needed.sh:199-218`)
   - **What this is:** The step that hands both copies of a floors file to `awk`, as the environment variables `FL_BASE` and `FL_WORK`.
   - **Problem:** Linux refuses to start a program when one environment string exceeds 131,072 bytes, and the file is 175 bytes short of that. The script does not check `awk`'s exit status, so the refusal reads as an empty result. I ran it in a Linux clone of this branch (WSL Ubuntu 24.04, gawk 5.2.1): as committed it names `floors` and `selftest-needed`; with `attest` raised 260 → 300 and one 300-byte comment line added (131,186 bytes) it prints
     ```
     scripts/selftest-needed.sh: line 218: /usr/bin/awk: Argument list too long
     selftest-needed: --floors: no floor changed against origin/main (merge-base 7384ce0)
     rc=1
     ```
     On this Windows host the same call works at 1,000,000 bytes per variable. At 4,000,000 `awk` starts, exits 0 and sees an empty variable.
   - **Fix:** In `scripts/selftest-needed.sh`, pipe the two texts to `awk` on stdin with a separator line between them (`printf` is a shell builtin, so no size limit applies), and add `|| fallback "cannot read the floor lines of $fl_f"` to the `fl_changed=` assignment. The mode still writes nothing.
   - **If we skip it:** After the next story that adds a floor comment, every Linux or WSL session and every Linux consumer gets a false "no floor changed" and skips the early run this story exists to add. The `--changed` run still catches the floor, hours later.
   - **Route:** GATES

**Should fix:**

2. **No test fails when the line-reading step itself fails** (`.claude/tests/selftest-needed.test.sh`, HARNESS-149 AC-3 block)
   - **What this is:** AC-3's "comparison cannot be made" cases; the suite pins four of them (no base, no merge base, not a checkout, unreadable blob).
   - **Problem:** None covers `awk` failing or a floors file at real size; every fixture file is under 100 bytes. That is why finding 1 passed 1,504 assertions and DV-2, which ran on Windows.
   - **Fix:** In `.claude/tests/selftest-needed.test.sh`, add two cases. One puts a stub `awk` that exits 126 first on `PATH` and expects exit 1, empty stdout and a `selftest-needed: --floors: cannot compare: ` line; this is red today on every host. The other is a fixture whose `floors.conf` carries a comment block over 131,072 bytes with `alpha` changed 3 → 5, and expects `alpha` and `floors`; this is red today on Linux CI only. Raise the `selftest-needed` floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` to match.
   - **If we skip it:** Finding 1's fix has no test behind it, and the next change to how the text reaches `awk` can bring the silent wrong answer back.
   - **Route:** RED

3. **"Each name once" is not pinned across the two files** (`scripts/selftest-needed.sh:221-222`; `.claude/tests/selftest-needed.test.sh`, AC-2 block)
   - **What this is:** The `seen` list that stops a suite named from `floors.conf` being named again from `project-floors.conf`; C-1 says "each once".
   - **Problem:** No fixture puts the same suite in both files, so deleting the `case "$seen"` line leaves every assertion green. Example: `floors.conf` changes `alpha` 3 → 5 and `project-floors.conf` adds `floor | alpha | 5`; without the line, stdout carries `alpha` twice.
   - **Fix:** One case in `.claude/tests/selftest-needed.test.sh` with that fixture, pinning stdout `alpha`, `floors` and the single `floors.conf` stderr line for `alpha`. Earn it by a mutation that removes the `seen` check. Raise the floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` in the same return.
   - **If we skip it:** A regression there makes the orchestrator run the same suite twice, minutes each, with nothing red.
   - **Route:** RED

Not checked: the new suite under `mawk`, the default `awk` on `ubuntu-latest`. My Linux run had gawk, and the `--changed` run in the worktree was still going, so I read no result from it.

Verdict: fix 1 first.

**Orchestrator, round 1.** `classify.sh` gives `harness` for every path the
three fixes name (`scripts/selftest-needed.sh`, `.claude/tests/selftest-needed.test.sh`,
`floors.conf`, `floors.test.sh`), so the labels stand. All three are taken:
findings 2 and 3 in one return to RED (R-1, R-2), finding 1 carried to the
GREEN that follows it. The `--changed` run started before the review was left
running; its record will not stand for the fixed tree.


### Round 2 (2026-12-09)

Dispatch: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`), no override. Review of the round-1 fix,
`e764a55..f336be4`, beside the attested `--changed` run on `f336be4` +
Notes. Report, pasted whole:

Diff review, HARNESS-149, round 2 (review of the round-1 fix, `e764a55..f336be4`). Resolved model: Fable 5.2 (`claude-fable-5-2`), with no override that I can see. I changed no file in `D:/adh-HARNESS-149` and started no gates or self-test run there.

**What this change does:** `scripts/selftest-needed.sh --floors` now sends both copies of a floors file to `awk` on standard input, each line prefixed `b` (merge base) or `w` (working tree). It no longer passes them in environment variables, which Linux caps at 131,072 bytes per string. A failing `awk` now answers `cannot compare`, where before it answered "no floor changed". Three new test cases pin the failing `awk`, a floors file over 131,072 bytes, and one name across both floors files; the `selftest-needed` floor rises 1504 → 1547.

Load assumed: `.claude/tests/floors.conf` as it stands and as it grows. It is 131,622 bytes at `f336be4`, up from 102,207 on 2026-11-29.

**Round 1's findings are closed.** All runs below were in a throwaway clone at `f336be4` on WSL Ubuntu 24.04 (bash 5.2.21), plus the two code versions side by side on this Windows host.
- **Finding 1 (size limit):** closed. On Linux the round-1 code still prints `Argument list too long` and "no floor changed" on this tree. The fix names `floors`, `gate-reminder` and `selftest-needed` against the clone's `main`.
- **Finding 2 (no test for a failing reader):** closed. An `awk` killed mid-read gives exit 1 and `cannot compare: cannot read the floor lines of .claude/tests/floors.conf`. A missing `awk` and one that stops after 10 bytes both reach the fallback.
- **Finding 3 (each name once):** closed. The R-2 case is there, and its pasted mutation shows the six assertions going red.
- **Round 1's "not checked: mawk":** now checked. The suite as committed passes with `mawk` first on `PATH`: 1601 passed, 0 failed, floor met (1547 declared).
- **Same answers as before:** old and new reading code agree on 16 input pairs here (empty sides, CRLF, lines starting with `b` or `w`, `%`, `&`, backslashes, the real file). On Linux they differ only on the three pairs that use the real file, where the old code fails on size.

**Should fix:**

1. **On Linux the fix makes each `--floors` run take about 4.6 seconds, and the cost grows faster than the file** (`scripts/selftest-needed.sh:209`)
   - **What this is:** The two `${fl_base//$NL/${NL}b}` expansions, which put the side letter on every line inside bash.
   - **Problem:** In a UTF-8 locale, bash 5.2 does this replacement very slowly on a large string. Measured on WSL (`C.UTF-8`) with the real file: 2.7 s per expansion, 8.9 s for the file doubled, about 50 s for it four times over. The whole run is 4.6 s, against 0.04 s for the round-1 code and 0.06 s under `LC_ALL=C`. Git Bash here (bash 5.3) takes 0.02 s, so this host does not show it.
   - **Fix:** In `scripts/selftest-needed.sh`, add a line `LC_ALL=C` directly under `if [ "$MODE" = floors ]; then`. The block always exits, so nothing after it is affected. I tried it in the Linux clone: the run takes 0.054 s, stdout and stderr are byte-identical to the fix's, and the suite still passes (1601 passed, 0 failed).
   - **If we skip it:** Nothing is wrong today. Linux and WSL sessions pay about 5 s per run now and, on these measurements, over a minute and a half once the file is four times its size. The file grew 29 KB in the last ten days.
   - **Route:** GATES

Not checked: bash 3.2 (macOS), where I could not run the new expansion or time it. The self-test running in the worktree is not mine and I read no result from it.

One thing for the orchestrator outside the review: my first two WSL commands ran in the wrong directory and left an untracked `t2.sh` in `D:/agentic-dev-harness` (the main checkout, not the worktree) and `~/m` in WSL. I removed both. `git status` in the main checkout is clean again, and the worktree shows only your own uncommitted story-file edit.

Verdict: Ship.

**Orchestrator, round 2.** `classify.sh` gives `harness` for
`scripts/selftest-needed.sh`, so the label stands. Finding 1 (Should fix) is
taken, in GATES: one line, and the cost it removes grows faster than a file
that grows every story. The `--changed` run on `f336be4` is left running;
its record will not stand for the fixed tree. Round 3 reviews the one line.


### Round 3 (2026-12-09)

Dispatch: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`), no override. Review of the round-2 fix,
`f336be4..64f4ada`, beside the attested `--changed` run on `ce3230d`.
Report, pasted whole:

Diff review, HARNESS-149, round 3 (review of the round-2 fix, `f336be4..64f4ada`). Resolved model: Fable 5.2 (`claude-fable-5-2`), with no override that I can see. I changed no file in `D:/adh-HARNESS-149` or `D:/agentic-dev-harness`, started no gates or self-test run there, and changed no git config. `git status` is clean in both after my runs.

**What this change does:** `scripts/selftest-needed.sh --floors` now sets and exports `LC_ALL=C` (the plain byte-wise locale) as the first statement of its block. That makes bash's per-line prefixing of the floors file fast on Linux bash 5.2, and makes the `awk` it starts read bytes too.

Load assumed: `.claude/tests/floors.conf` as it stands (131,622 bytes) and at four times that size (562,020 bytes).

What I checked, in a throwaway clone at `64f4ada` under WSL Ubuntu 24.04 `/tmp` (bash 5.2.21, gawk and mawk), since removed, plus a read of `scripts/selftest-needed.sh:129-254`:

- **Round 2's finding 1 is closed.** Timings for one `--floors` run against the clone's `origin/main`:

  | Caller's locale | `f336be4` | `64f4ada` |
  |---|---|---|
  | `LANG=C.UTF-8` | 5.164 s | 0.052 s |
  | `LC_ALL=C.UTF-8` (the export has to override it) | 4.855 s | 0.063 s |
  | `LANG=C.UTF-8`, file four times its size | 58.330 s | 0.118 s |

- **Nothing after the block is affected.** Every path out of it exits: `fallback` exits 1 in floors mode (`:130-133`), "no floor changed" exits 1 (`:248`), and the block ends in `exit 0` (`:253`). The export sits after the last shared code (the merge-base lookup), and the other two modes never reach it.
- **Output is unchanged on the real tree.** Stdout and stderr are byte-identical between `f336be4` and `64f4ada` in all three rows above. Both name `floors`, `gate-reminder` and `selftest-needed`.
- **Output on non-ASCII input is unchanged, bar one improvement.** I used a `project-floors.conf` with suite names `café`, `é`, an invalid byte (`bad\xff`) and no-break spaces around a name and a value.
  - Stdout is byte-identical old to new, under gawk and under mawk.
  - The `selftest-needed:` stderr lines are byte-identical too.
  - The one difference: under gawk in a UTF-8 locale the old code also printed three `awk: ... warning: Invalid multibyte data detected` lines on stderr. The exported version prints none.
  - The round-2 reviewer's bare `LC_ALL=C` keeps those warnings and is no faster (0.048 s against 0.052 s), so the export is the better form.
  - The `awk` trim uses an explicit character list and `length`/`substr` are used consistently within one process, so no result depends on the locale.
- **The suite passes in the clone:** `selftest-needed: 1601 passed, 0 failed` under gawk, and the same under mawk.

Not checked: bash 3.2 (macOS), which I could not run. The `en_US.UTF-8` locale is not installed in that WSL image, so the UTF-8 rows are `C.UTF-8` only. The self-test running in the worktree is not mine and I read no result from it.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-09T19:32:34Z
    commit: 0930b66
    tree:   ac808e5cb100b53498a87f631dbcc79ff5d786b0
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
  check; no test, gate, check or phase-lock verdict gets weaker. This story
  adds a run and removes none.
- Order: this story edits GATES → REVIEW step 2 of `procedure.md`;
  HARNESS-147 edited the RED → GREEN block and HARNESS-148 edited step 1.
  Both are DONE and on `main` (`7384ce0`), and neither touched step 2.
- **PLANNED, second pass (2026-12-09, on `7384ce0`, release 167).** The
  story was re-read against the tree before RED. What changed in it:
  - AC-3: the no-comparison cases are now ones a fixture can build. It said
    "no base ref resolves, no merge base, or git fails"; "git fails" named
    no instance, and the run mode's instance (a corrupted index) does not
    fail a comparison that never reads the index. It now says "no base ref
    resolves, no merge base, not a git checkout, or a floors file that is in
    the merge base's tree and cannot be read from it", and the usage case
    says stdout is empty.
  - AC-4: the floor line is written whole, ending
    `in .claude/tests/floors.conf`, where it ended `in ...`.
  - AC-5: "one at a time" became "one after another" (the phrase C-4 reads);
    "the step's first `--changed` code span that starts a run" became the
    exact span, `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``;
    "over the real tree the guard prints nothing" was added; the first
    control names a fixture rather than a commit; the second control's
    fixture holds the passage after that span rather than "after the
    attested `--changed` command", which sits later in the step and so
    left the stretch between the two spans unjudged.
  - Contract: C-1 gained the exact stderr lines, the argument rule, the
    `fallback` branch and where the header section may go; C-2 the
    unreadable-copy rule and `load_floors`' grammar in full; C-3 the
    passage as tried, with *detached*; C-4 the guard's name, its five
    phrases and which reason each gives (the story as cut said the guard
    took "the shape of that suite's existing step guards", and that suite
    has none); C-6 what `selftest.sh` really sources; C-7 the single-suite
    durations that were already on disk. DV-3 is new.
- **PO decision 1: no criterion measures the saving.** The audit's
  `## Decided` opens "each item lands as its own story, tests first, with
  the measured saving as an acceptance criterion". This story has no such
  criterion, deliberately. The saving exists only in a later story whose
  floor is wrong: there, one suite (seconds to about 18 minutes, C-7) finds
  what the `--changed` run found after up to 193 minutes. A story whose
  floors are right pays the early runs and saves nothing, and this story
  cannot stage the other kind except as a fixture, which is AC-4: the
  2026-12-05 failure reproduced by one suite. A wall-clock criterion would
  measure host load (C-7's ranges are three- and four-fold for one suite).
  What the story records instead is each early run's last line, here and
  in every later story, for the next audit round to count. The gap is
  returned to the user with the PLANNED report.
- **PO decision 2: the diff review starts later by the floor suites' run
  time.** Step 1 starts "the run as step 2 says" before it dispatches the
  review, and step 2 now runs the floor suites first, so on a story that
  changed a floor the review is dispatched after those suites have passed
  and the `--changed` run has started: `floors` (1 to 14 s) plus each named
  suite (C-7). The alternative, the review beside the floor suites, would
  leave nobody to start the `--changed` run when they end, since the
  session is inside the review dispatch. A story that changed no floor is
  not delayed at all.
- **PO decision 3: a removed floor line names nothing, `floors` included.**
  Deleting a suite and its line also needs the line gone from
  `floors.test.sh`'s table, and the `floors` suite would catch a miss in
  seconds. The mode does not name it there: the audit's item is the changed
  floor, the `--changed` run selects `floors` for any `floors.conf` edit
  (HARNESS-131), and the mode failing closed loses nothing.
- At this story's own GATES → REVIEW: paste the last line of each run its
  own `--floors` answer leads to (C-8).
- **User answers, 2026-12-09.** All three PLANNED questions answered yes:
  PO decision 1 (no measured-saving criterion; AC-4 stands in) accepted;
  PO decision 2 (the review starts after the floor suites) accepted; and
  audit item 6 approved, recorded under the audit's `## Decided`.
- RED verified by the orchestrator with `attest.sh check` (both `fresh`, tree
  `f38527c`, not re-run): the suite exits 1 with 1330 passed, 174 failed; every
  failure read in `attest-logs/20261209T163714Z.17276.log` is `--floors` exiting 2
  with the usage (AC-1..4, C-1, C-2) or the AC-5 real-tree reason line. `--fast`
  exits 0 with every gate unconfigured, so it judges nothing here.
- GREEN verified by the orchestrator with `attest.sh check` (both `fresh`, tree
  `b1e66ef`, not re-run): `selftest.sh selftest-needed` exit 0, `1504 passed, 0
  failed` (484 s); `gates.sh` exit 0, `All required gates passed` with every gate
  unconfigured. No test file in the diff. C-8 checked: `--floors` here prints
  `floors` and `selftest-needed`. Unattested by the developer: `procedure` 551/0,
  `floors` 9/0.
- GATES (2026-12-09): merged `origin/main` (`b8d6f18`, release 168 from
  HARNESS-160); HARNESS-169 holds 169 on its branch, so this story takes 170.
  `floors.conf` conflicted only in the history comments; both stories' entries
  kept, both floors kept (`gate-reminder 166`, `selftest-needed 1504`, the
  table copy matching). The tree moved, so GREEN's gate run no longer stands;
  the full gates and the `selftest-needed` and `floors` suites run again on it.
- GATES (2026-12-09): on the merged tree (attest tree `c0e0757`), the orchestrator
  ran, each through `attest.sh`, each `fresh` and exit 0: `selftest.sh floors`
  (9/9), `selftest.sh selftest-needed` (`1504 passed, 0 failed`, 307 s) and
  `gates.sh` (`All required gates passed (0 ran, 7 unconfigured, 0 known)`,
  `## Gate results` tree `6305193`). No GATES dispatch: nothing failed.
- GATES → REVIEW (2026-12-09): `--floors` named `floors` and `selftest-needed`
  (C-8). Run on their own, one after another: `floors` - `1 harness suite(s)
  passed.`; `selftest-needed` - `1 harness suite(s) passed.`
- The `--changed` run started before review round 1 (attested, log
  `attest-logs/20261209T181210Z.735.log`, 994 s) is `void`: the RED return
  edited the tests under it. Its header was `18 of 38 suite(s) selected`; it
  ended `1 of 18 harness suite(s) FAILED.`, the one failure being the new R-1(a)
  case it picked up mid-run (`selftest-needed: 1545 passed, 2 failed`). Not a
  verdict on anything; a new `--changed` run follows the fix.
- GREEN after R-1/R-2 verified by the orchestrator with `attest.sh check`
  (both `fresh`, tree `404dcb2`, not re-run): `selftest.sh selftest-needed`
  exit 0, `1547 passed, 0 failed`; `gates.sh` exit 0, `All required gates
  passed`. The developer also ran the suite in a WSL Ubuntu 24.04 clone (gawk
  5.2.1) with the fix: `selftest-needed: 1601 passed, 0 failed` - R-1(b), red
  there before the fix, passes. Linux executes 54 more assertions than Windows
  (1601 vs 1547); cause not looked into; the floor holds on both.
- GATES (2026-12-09, after R-1/R-2): GREEN's full gate run stands, tree `404dcb2`; not run again.
- GATES → REVIEW, round 2 (2026-12-09): `--floors` named `floors` and
  `selftest-needed`; run on their own, one after another: `floors` - `1 harness
  suite(s) passed.`; `selftest-needed` - `1 harness suite(s) passed.`
- The `--changed` run on `f336be4` (log `attest-logs/20261209T185755Z.1675.log`,
  852 s, `18 of 38` selected as before) ended `18 harness suite(s) passed.`, exit
  0, and is `void`: round 2's one-line fix (`export LC_ALL=C` in the floors
  block, finding 1) was staged under it. The developer exported it rather than
  the reviewer's bare assignment, so the child `awk` runs in C as bash does
  (checked: a bare assignment leaves the child in the caller's locale).
- GATES (2026-12-09, after round 2): full gates on the fixed tree, attested,
  `fresh`, exit 0, `All required gates passed (0 ran, 7 unconfigured, 0 known)`.
- GATES → REVIEW, round 3 (2026-12-09): `--floors` named `floors` and
  `selftest-needed`; on their own, one after another: `floors` - `1 harness
  suite(s) passed.`; `selftest-needed` - `1 harness suite(s) passed.`
- Self-test at GATES → REVIEW, round 3 (2026-12-09), on the final tree:
  `selftest: --changed — 18 of 38 suite(s) selected: attest boundaries dispatch
  doctor floors grep-count lib phase policy procedure reporting run-queue selftest
  selftest-needed shipped-docs sigpipe story worktree`

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     e442d4a9870a42a4c62456c64270fde2b89eaa40
      exit:     0
      duration: 842s
      last:     18 harness suite(s) passed.

  Round 3 of the diff review: `Verdict: Ship.`
- GATES (2026-12-09): main moved to release 169 (HARNESS-169, #243) during that
  run; merged it (`0930b66`), VERSION kept at 170, floors kept (`gate-reminder
  172`, `selftest-needed 1547`). On the merged tree: full gates attested, `fresh`,
  exit 0; `--floors` named `floors` and `selftest-needed`, each run on its own -
  `1 harness suite(s) passed.` twice; then the self-test:

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     2ad04c1131b181f2f2b99ce8a9f5a4489735e42b
      exit:     0
      duration: 840s
      last:     18 harness suite(s) passed.
- DONE (2026-12-09): merged as #244 (`1d195b9`). CI on the PR, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48391197018: `gates` 2 m 56 s, `38 harness suite(s) passed.`, `selftest-needed: 1601 passed, 0 failed`, floors `10484 assertions executed, 10418 declared`; `boundaries` (run 48391197253) 10 s, passed.
