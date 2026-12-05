---
id: HARNESS-138
title: A queue lock that turns into a directory mid-take is refused, not taken
slug: a-queue-lock-that-turns-into-a-directory
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-138-a-queue-lock-that-turns-into-a-directory
depends_on: [HARNESS-132]      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/run-queue.sh, .claude/tests/run-queue.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION, scripts/doctor.sh, .claude/tests/_lib.sh, .claude/tests/doctor.test.sh, .claude/tests/procedure.test.sh, .claude/tests/attest.test.sh]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

`scripts/run-queue.sh` takes the machine-wide queue in `run_queue_link`: it
checks that the lock path is not a directory, writes its record to
`run-queue.lock.<pid>` (starting a `date`), and hard-links the record into
place with `ln`. The check and the link are two steps. If the lock path
becomes a directory between them, `ln` links the record INTO that directory
and exits 0, so the run believes it took the queue. The function's own
comment says a directory is "refused before the record is written, so
nothing is left in it"; that holds only if the path is a directory at the
moment of the check.

**What goes wrong.** The run prints no `cannot use` line. A run that was
waiting prints `run-queue: starting ... after waiting ...` for a queue it
does not hold. The directory is left holding `run-queue.lock.<pid>`, and
`run_queue_release` does not remove it. Until someone deletes that directory
by hand, every later full run on the machine finds a lock path that is not
a regular file and runs without the queue.

**Evidence.** HARNESS-132's test-developer reproduced it in isolation
(2026-12-01, HARNESS-132 `## Handoff`, "Discovered", and Contract C-4's
amendment): B's stderr ended
`run-queue: starting scripts/gates.sh after waiting 0m01s.` and the lock
directory was left non-empty. That reproduction depended on timing
(`POLL=0.2`). This story's criteria reproduce it without timing.

**The same gap is in the suite.** Two cases of
`.claude/tests/run-queue.test.sh` turn the lock into a directory while a
waiter B is alive, with `rm -f "$QL"; mkdir "$QL"` run from the suite's
shell: HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c). B polls once a second.
A poll that lands between the `rm` and the `mkdir` finds no lock, links its
own, takes the queue and starts; the case's `mkdir` then fails. Recorded
three times: HARNESS-126 `## Notes` (2026-11-30, `expected 1 yes, actual
0 yes`, cause not known then), HARNESS-125, and HARNESS-132's step-1 run,
which printed
`mkdir: cannot create directory '.../q/run-queue.lock': File exists` just
before the failure. Both preconditions are labelled "with the queue lock a
directory, B prints the cannot-use line once and starts its work".

**One story, two fixes, one seam.** The production fix and the suite fix
are both reproduced by putting a shim on the waiter's `PATH` (the suite's
existing `RQ_PATH`, HARNESS-112), and both land in the same block of the
same suite. Contract C-1 says who writes which.

**Two items carried in from HARNESS-136** (2026-12-04, the user's decision;
`## Notes`, PO decisions 1 to 3). They share no code with the queue fix.

- *doctor and the procedure file.* `/advance-story` now gets its text from
  `.claude/harness/procedure.md` through `scripts/procedure.sh`, which exits
  1 when the file is absent. `scripts/doctor.sh` checks four harness files
  and this is not one of them, so a tree without it is reported healthy and
  the gap shows at the first `/advance-story`. AC-5.
- *The last marker out of order.* `scripts/procedure.sh` refuses a procedure
  file whose markers are out of order, and no test puts the last marker,
  `Finish by reporting`, out of order. With the order loop one short, such a
  file prints `--parts rules` as nothing, with exit 0 and no reason line.
  The shipped script is right; the test is missing. AC-6.

**The gate that judges it.** Every gate in `bash scripts/gates.sh --list` is
`<unconfigured>` in this repository, required and optional alike, so
`required_gates` stays empty: there is no gate to add. The artifact is three
suites of the self-test, each under its floor in `.claude/tests/floors.conf`:
`run-queue` (AC-1 to AC-4), `doctor` (AC-5) and `procedure` (AC-6). Because
`.claude/tests/_lib.sh` changes, `bash scripts/selftest-needed.sh --suites`
answers `all`, so the local self-test before the PR is every suite, and CI
runs every suite on the PR.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

"The shim" is Contract C-3's: an `ln` and a `sleep` on one run's `PATH`,
each passing its call through unchanged unless the case has armed it, and
each writing what it did to a log. "The cannot-use line" is
`run-queue: cannot use <queue dir>; scripts/gates.sh runs without the machine-wide queue.`,
compared whole. No criterion waits a fixed time for a race to happen: each
makes the two steps see different states by construction.

- **AC-1 (a first take that meets a directory mid-take)** — Given an empty
  queue directory and a full `scripts/gates.sh` run in a fixture tree with
  the queue on, when the lock path is made a directory after
  `run_queue_link` has checked it and before its `ln` runs (the armed `ln`
  shim), then the run's stderr holds the cannot-use line exactly once and no
  other `run-queue:` line; the run does its work and exits with the status
  it has alone; and afterwards the lock path is still a directory, that
  directory is empty, and the queue directory holds nothing else.
  *Precondition:* the shim's log shows it made the directory, once, for a
  path ending `/run-queue.lock`.
  *Today:* no `run-queue:` line at all, and the directory holds
  `run-queue.lock.<pid>`.
  *Control:* the same shim on the same run's `PATH`, not armed: the run
  prints no `run-queue:` line, its work sees the lock as a regular file
  recording the run's own pid, and the queue directory is empty afterwards.
  A fix that refuses every take fails here.

- **AC-2 (a waiter that meets a directory mid-take: the reproduction)** —
  Given B queued behind a planted live holder (its queued line printed, its
  `run.queued` and its waiter record written), when B's next attempt finds
  the holder's regular lock at its check and a directory at its `ln` (the
  armed `ln` shim removes the lock and makes the directory), then B's stderr
  holds the cannot-use line exactly once and no line beginning
  `run-queue: starting scripts/gates.sh after waiting `; B starts its work;
  B's `run.queued` and its waiter record are gone; the lock directory is
  empty; and once released B exits with the status it has alone.
  *Today:* one `starting ... after waiting` line, no cannot-use line, and
  the directory holds B's record: HARNESS-132's reproduction.

- **AC-3 (the suite's way of making the lock a directory cannot lose to the
  waiter)** — Given B queued behind a planted live holder, when the case
  makes the lock a directory with `lock_to_dir waiter` (the swap runs inside
  B's own poll, in the armed `sleep` shim), then the log shows `swap-begin`
  and `swap-end 0` with no `attempt` line between them; and B prints the
  cannot-use line exactly once, prints no `starting` line, and starts its
  work.
  *Control (the gap, forced):* the same case with `lock_to_dir shell`:
  today's two steps from the suite's shell, with the gap between the `rm`
  and the `mkdir` held open until the log shows a link attempt by B. Then
  the log shows an `attempt` between `swap-begin` and `swap-end`, `swap-end`
  carries a non-zero `mkdir` status, and B prints one `starting` line and no
  cannot-use line. This is the intermittent failure, made to happen on
  every run, and the control asserts exactly that outcome.

- **AC-4 (the two cases use it, and assert what they asserted)** — Given the
  suite after this story, then HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c)
  make the lock a directory with `lock_to_dir waiter`; each asserts, before
  its existing "with the queue lock a directory" precondition, that the swap
  ended `0` with no `attempt` in the gap; every assertion either case
  executed before is still executed with the same description and expected
  value; no line of the suite outside `lock_to_dir` removes the queue lock
  and makes it a directory in one step (`rm -f "$QL"; mkdir "$QL"` occurs
  0 times); and the suite's executed count is the floor it had when RED
  began plus this story's new assertions, with the floor raised to it.
  *Control:* Deferred verifications DV-2: with `lock_to_dir waiter` made to
  take the `shell` path, both preconditions fail on every run.

AC-5 and AC-6 are the two items carried in from HARNESS-136. "A project
fixture" is a tree from `make_project_fixture` in `.claude/tests/_lib.sh`.
Doctor's lines are compared whole, leading spaces included.

- **AC-5 (doctor names a tree with no procedure file)** — Given a project
  fixture, unmodified, on which `bash scripts/doctor.sh` exits 0, when
  `.claude/harness/procedure.md` is moved away and doctor is run again, then
  its output holds the line `  MISSING  .claude/harness/procedure.md`
  exactly once, no line `  ok       .claude/harness/procedure.md`, and the
  line `1 thing(s) missing.` exactly once; and doctor exits 1.
  *Precondition:* the fixture's procedure file is Contract C-10's one line,
  compared as a whole file.
  *Today:* no line of doctor's output names the file, present or absent, and
  doctor exits 0 either way.
  *Control:* the same fixture before the file is moved, and again after it
  is moved back: the line `  ok       .claude/harness/procedure.md` exactly
  once, no `MISSING` line naming the file, exit 0. A doctor that reports the
  file missing whatever is there fails here, and so does a fixture that does
  not carry the file.
  *Floor:* the `doctor` suite's executed count is the floor it had when RED
  began plus this criterion's assertions, with the floor raised to it.

- **AC-6 (the last marker out of order prints every block)** — Given a
  procedure file in which every one of the nine markers begins exactly one
  line and the `finish` part stands directly above the `rules` part
  (Contract C-11's variant of the suite's synthetic file), when
  `scripts/procedure.sh` is run for a feature story at GREEN with no
  `--parts`, with `--parts phase`, with `--parts phase,returns,rules`, with
  `--parts rules` and with `--parts finish`, then each run exits 0, its
  first line is exactly
  ``procedure: printing every block: the line beginning `Finish by reporting` is out of order``,
  and the rest is the whole file, byte for byte, with every `$1` made the
  story id.
  *Precondition:* the suite's own reader, `h136_order`, reads the variant as
  `out of order: Finish by reporting`.
  *Today:* this passes: the shipped script checks every marker against the
  one before it. No test would notice if it stopped checking the last.
  *Control:* Deferred verifications DV-3: with the order loop one short,
  `--parts rules` prints nothing and the other four runs print parts with no
  reason line, so the first-line and byte assertions of all five runs fail.
  *Floor:* the `procedure` suite's executed count is the floor it had when
  RED began plus this criterion's assertions, with the floor raised to it.


## Contract

<!-- Written by the Lead PO BEFORE RED, and AMENDABLE BY RED IN PLACE with a
     reason - GREEN then builds what the amended block says. This is where "RED
     tested one shape and GREEN built another" is prevented, and it is not the
     acceptance criteria: the criteria are frozen and change only through
     ## Amendments; this is a working agreement RED is expected to sharpen.
     One block per thing the story touches:
       * the files it WRITES, on one line at column 0 that starts
         `**Writes:**`, each path backticked and repository-relative:
           **Writes:** `src/core/world.ts`, `tests/world.test.ts`
         `bash scripts/plan.sh conflicts` compares it with `touches:` and prints
         DRIFT for a written file `touches:` does not cover. Without the line
         there is no DRIFT at all, and files the prose merely cites never count
       * module paths and exported names, exactly
       * exact signatures, and the types the assertions will destructure
       * THE SEMANTICS BEHIND EACH NUMBER - not clamp(latitude) but "latitude
         clamps at +/-85, and dragging DOWN brings the north into view". One
         sentence per number settles a sign error in one line
       * the accessible markup for anything user-facing: roles, labels, what is
         a sibling of what
       * the oracle partition of the criteria (settled / oracle-free /
         mechanical - see story-authoring)
       * baseline measurements the story may read out rather than re-derive,
         each with what it was measured on
       * TEST-ONLY DEPENDENCIES this story is likely to need, by name. RED
         may add them itself, but only inside the dev block - so a library
         production will ALSO use is a GREEN change and is better decided
         here than discovered mid-phase. Where the ecosystem has no dev
         block at all (go.mod, requirements.txt, *.csproj), RED cannot
         declare one and the phase round trip is yours to plan for
       * FOR EVERY EXISTING EXPORT WHOSE SIGNATURE THIS STORY CHANGES: every
         caller, source and test, grep-listed here before dispatch. RED cannot
         find these itself - the old signature still exists during RED, so a
         caller of it still compiles and is absent from RED's typecheck. One
         such file went missing and took 25 tests with it, silently, at GREEN. -->

**Writes:** `scripts/run-queue.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`, `scripts/doctor.sh`, `.claude/tests/_lib.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/procedure.test.sh`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are not amendable this
way. Line numbers are not given for `scripts/run-queue.sh` and its suite:
functions and case labels are named instead. C-1 to C-9 were written on
2026-12-01 for the queue fix; C-10 to C-13 on 2026-12-04 for the two items
carried in, and C-1, C-6, C-7 and C-9 were brought up to date then.

**C-1. Who writes which, and in what order.** Every path above classifies
as `harness`, so the lock permits each in every phase; the split is by
role.

1. RED, `test-developer`: the shims and `lock_to_dir` (C-3), the new block
   (C-5), the two cases' setup (C-4), the floor (C-6). Run against the
   shipped `scripts/run-queue.sh`, AC-1 and AC-2 are **watched to fail** as
   their *Today* lines say, and the output goes in the handoff. AC-1's
   control, AC-3 and AC-4 pass on arrival: they pin the suite's own helper,
   which RED writes. AC-3's control is the watched failure of the old
   setup; DV-2 earns the rest.
   Also RED, in this order: the fixture's procedure file in `make_fixture`
   (`.claude/tests/_lib.sh`, C-10), written first because every doctor run
   in a fixture depends on it once GREEN lands; AC-5's cases in
   `.claude/tests/doctor.test.sh` (C-10), **watched to fail** as AC-5's
   *Today* line says; AC-6's variant and cases in
   `.claude/tests/procedure.test.sh` (C-11), which pass on arrival and are
   earned by DV-3, run by RED; the `doctor` and `procedure` floors (C-6).
2. GREEN, `feature-developer`: `run_queue_link` and the comments that
   describe it (C-2), and nothing else in `scripts/run-queue.sh`; and the
   one line of `scripts/doctor.sh` C-10 names. `scripts/procedure.sh` is not
   written: AC-6 is a missing test over a script that is right.
3. GATES: `VERSION` (the next release number; 156 is on main, so 157 unless
   another story has taken it), DV-1 and DV-4.

**Not written:** `scripts/run-lock.sh`, `scripts/run-status.sh`,
`scripts/gates.sh`, `scripts/selftest.sh`, `scripts/procedure.sh`,
`scripts/selftest-needed.sh`, `.claude/tests/selftest-needed.test.sh`,
`.claude/tests/worktree.test.sh`, `.claude/tests/lib.test.sh`,
`.claude/tests/sigpipe.test.sh`, `.claude/harness/procedure.md`,
`CLAUDE.md`. If the work cannot be done without one of those, that is a
finding to report, not a file to edit.

**C-2. `run_queue_link <tmp> <lock> <self> <root>`.** Signature and return
values unchanged: 0 taken, 1 the lock is there, 2 the directory cannot be
used. Its one caller is `run_queue_acquire` in the same file (grepped at
PLANNED, main `f4bd784`, and again on `3d5cf80`, 2026-12-04:
`run_queue_link` appears in `scripts/run-queue.sh`, 3 lines, and in
`.claude/tests/run-queue.test.sh`, 1 comment line; nowhere else).

- **A take counts only if the lock path is not a directory after `ln` has
  returned 0.** `ln <tmp> <lock>` on a directory creates
  `<lock>/<basename of tmp>`, which here is `<lock>/run-queue.lock.<pid>`,
  and exits 0. When that has happened the function removes that one name,
  removes `<tmp>`, clears `RUN_QUEUE_TMP`, and returns 2 at once, without
  the second try. `run_queue_acquire`'s existing `2)` arm then unmarks and
  prints the cannot-use line; that arm does not change.
- **Only that one name is removed.** Nothing else inside the directory is
  touched and the directory itself is never removed: it is not the run's.
  If the name cannot be removed the function still returns 2, silently.
- **The check before the record is written stays.** It is what keeps the
  ordinary case, a lock path that is a directory all along, from writing
  anything (HARNESS-108 AC-9: "nothing is left inside that directory").
- **No GNU-only flag.** `ln -T` would refuse a directory target, and BSD
  `ln` (macOS) does not have it; the file is Bash 3.2, awk and coreutils.
- **Comments.** The comment above the check ("Refused before the record is
  written, so nothing is left in it") is corrected to say what is checked
  when. The header's WHERE paragraph may gain one clause. No message text
  changes and none is added.
- **What is not closed.** A lock that some other process removes after a
  good take is today's behaviour and stays.

**C-3. The shims, and `lock_to_dir`.** In `.claude/tests/run-queue.test.sh`,
defined before the HARNESS-120 block, which uses them. A directory of the
suite's own under `$W` (not `$W/shim`, which holds HARNESS-112's `rm`),
given to a run through `RQ_PATH` exactly as HARNESS-112 does, and reset to
`""` after the `rq_run`. The real `ln`, `sleep`, `rm` and `mkdir` are
resolved with `command -v` before the directory is on any `PATH`. One log
file; every event is one `printf >>` of one line. Each arm file is claimed
with a `mv` to another name, so a shim acts at most once per arming,
whichever process of the run's tree reaches it first.

- **`ln`.** For a call whose last argument ends `/run-queue.lock`: append
  `attempt`. Then, if its arm file can be claimed: remove that path, `mkdir`
  it, append `ln-swap <the mkdir status>`. Then run the real `ln` with the
  arguments unchanged. Any other call (the tree's `run.lock`, say) goes
  straight to the real `ln`, unlogged.
  *Why `ln` and not `date`:* `date` is the one process `run_queue_link`
  starts between its check and its link today, but `ln` is the last moment.
  A fix that only moves the check later still fails AC-1.
- **`sleep`.** If its arm file can be claimed: append `swap-begin`, remove
  `$QL`, `mkdir "$QL"`, append `swap-end <the mkdir status>`. Then run the
  real `sleep` with the arguments unchanged. While B is queued the only
  `sleep` in B's process tree is the poll in `run_queue_acquire`, so the
  swap runs between two of B's attempts and B cannot attempt during it.
  Once B works, the fixture's hold loop also calls `sleep`; the arm file is
  gone by then and those calls pass through.
- **`lock_to_dir waiter`.** Arms the `sleep` shim and waits, with
  `wait_until`, for a `swap-end` line. Used by AC-3 and by the two cases.
- **`lock_to_dir shell`.** From the suite's shell: append `swap-begin`,
  `rm -f "$QL"`, `wait_until` an `attempt` line after that `swap-begin`,
  `mkdir "$QL"`, append `swap-end <status>`. The `ln` shim, unarmed, is on
  B's `PATH` to log the attempt. Used by AC-3's control only. The wait is
  for an event, not for a time: B polls every `POLL` seconds, and the bound
  is the one `wait_until` is given.
- **Reading the log.** One helper gives the number of `attempt` lines
  between the last `swap-begin` and its `swap-end`, and the status on that
  `swap-end`. The log is emptied at the start of each case that uses it.

*Amended by RED, 2026-12-04, two sharpenings; GREEN builds nothing from
C-3 (it is the suite's), so this only records what the suite does.*
(1) The `ln` shim's line is `ln-swap <the mkdir status> <the path>`, not
`ln-swap <the mkdir status>`: AC-1's precondition is that the shim made the
directory "for a path ending `/run-queue.lock`", and without the path in the
log nothing can show that. The precondition compares the whole line
`ln-swap 0 $QL`, and counts `ln-swap` lines (exactly 1).
(2) `lock_to_dir shell` holds the gap open until an `attempt` after the
`swap-begin` **and** the lock path is a regular file again, not until the
`attempt` line alone. The shim appends `attempt` and only then runs the
real `ln`, so a `mkdir` issued on seeing the line can land before that
`ln`; GNU `ln` would then link into the directory, B would print
`starting`, and `swap-end` would carry `0` - the control would be the race
it exists to remove, in a new place. Waiting for the link to land makes the
control's outcome (`attempt` in the gap, `swap-end` non-zero, one
`starting` line, no cannot-use line) hold on every run. It is still an
event, not a time. In the code, the helper is `ltd_linked`.

**C-4. The two cases.** In HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c):
`RQ_PATH` is set for B's `rq_run` and cleared after it; the line
`rm -f "$QL"; mkdir "$QL"` becomes `lock_to_dir waiter`; two assertions are
added before the existing "with the queue lock a directory" precondition
(the swap ended `0`; no `attempt` in the gap). Nothing else in either case
changes: not a description, not an expected value, not a bound. These cases
still reach the first check in `run_queue_link` with a directory there, the
plain `2`, as their comments say. The other `mkdir "$QL"` in the suite
(HARNESS-108 AC-9, the lock a directory before any run starts) has no
waiter alive and stays as it is.
AC-4's text pin reads the suite's own source; its needle is assembled from
parts so that the assertion's line is not itself a match.

**C-5. The new block.** One `describe` per criterion, AC-1 to AC-3, for
HARNESS-138, at the end of the file. Each case starts with `new_case`,
uses `qplant`, `rq_run`, `wait_until`, `wait_bounded`, `is_queued`,
`is_started`, `count_line`, `count_re`, `cannot_line`, `start_prefix`,
`marker`, `wrec`, `qsnap` and `SOLO_GATES` as they are after HARNESS-132,
and leaves the queue directory as `new_case` expects (the lock directory
removed, every run released and waited for). In AC-3's control B takes the
queue and works; the case releases it and waits for it like any holder.

**C-6. The floor.** `run-queue` in `.claude/tests/floors.conf` (the `floor`
line and a dated paragraph in the history below it) and the hand-copied
table in `.claude/tests/floors.test.sh` rise to the new executed count:
the floor on main when RED begins plus this story's assertions. In RED the
suite sits below its new floor by the AC-1 and AC-2 assertions that are
red; the handoff lists them. The same two edits, a `floor` line with a
dated paragraph and the table row, are made for `doctor` (AC-5; below its
new floor in RED by the AC-5 assertions that are red) and for `procedure`
(AC-6; nothing red, so at its floor in RED).
Floors on main `3d5cf80`, release 156, read from `floors.conf` on
2026-12-04, HARNESS-132 merged: `run-queue` 934, `doctor` 173, `procedure`
483. RED reads them again when it begins and uses what it finds. These
floors do not move: `worktree` 73, `lib` 332, `selftest-needed` 1213, and
every other suite's.

**C-7. Oracle partition.** All six criteria are **mechanical**: pin them
exactly. **Settled, read out, not derived:** the cannot-use line and the
`starting` prefix (the suite's `cannot_line` and `start_prefix`, HARNESS-108
C-3's text); the return values 0, 1, 2; the solo status `SOLO_GATES`, which
the suite measures; doctor's two line shapes, `  ok       <path>` and
`  MISSING  <path>`, and its count line `<n> thing(s) missing.`, which are
`scripts/doctor.sh`'s own `printf` formats; the reason line
``procedure: printing every block: the line beginning `<marker>` is out of order``,
which is `scripts/procedure.sh`'s, and the suite's `H136_OPEN`. Nothing here
is oracle-free, and no criterion names a threshold.

**C-8. Baselines.** HARNESS-132 `## Handoff`, step 1 (2026-12-01, Windows
host, local, unchanged helpers, `POLL=1`):
`mkdir: cannot create directory '/tmp/tmp.VvCOSWono7/q/run-queue.lock': File exists`,
then both preconditions `expected: 1 yes`, `actual: 0 yes`. The isolated
reproduction at `POLL=0.2`: B's stderr ended
`run-queue: starting scripts/gates.sh after waiting 0m01s.`, the lock
directory non-empty. Both are what AC-2's *Today* and AC-3's control must
show; neither is a number to tune.

**C-9. Test-only dependencies.** None, for any of the six criteria.

**C-10. doctor and the fixture's procedure file (AC-5).**

- **`make_fixture` writes the fixture's own procedure file; it does not copy
  the real one.** One line in `make_fixture` (`.claude/tests/_lib.sh`),
  beside the line that writes `VERSION` and before `git add -A`:
  `printf '# fixture procedure\n' > "$d/.claude/harness/procedure.md"`.
  The file is exactly that one line and its newline. The comment above
  `make_fixture` gains a clause saying so. Because it is written before the
  `git add -A`, `make_project_fixture` commits it, and a linked worktree cut
  from a project fixture has it.
- **Why not a copy** (PO decision 3, `## Notes`). The carried-in note said
  "copies". Three things, read on main `3d5cf80`: (a)
  `.claude/tests/selftest-needed.test.sh`, "HARNESS-117 AC-4", asserts that
  `_lib.sh` copies exactly three files from `$REPO_ROOT` with a single-file
  `cp`, and then requires `scripts/selftest-needed.sh --suites` to answer
  `all` for each; a fourth `cp "$REPO_ROOT/...` line fails that assertion
  and would bring `scripts/selftest-needed.sh`, its pinned header and its
  suite into this story. (b) A copied procedure file would make every
  suite's fixtures change whenever the procedure's text does, which is what
  HARNESS-116 removed for `VERSION`. (c) doctor asks only whether the file
  is there. That existing assertion is this block's guard: it must still
  pass, unedited.
- **`scripts/doctor.sh`, one line.** In "Harness integrity", the loop
  `for f in paths.conf phases.conf models.conf project.conf; do` becomes
  `for f in paths.conf phases.conf models.conf procedure.md project.conf; do`.
  The loop body is unchanged, so the file gets the same `ok` and `MISSING`
  lines as the others and one more in `missing` when absent. It is checked
  with `[ -f ]`: an empty file is present, a directory there is missing.
  Nothing reads its content.
- **No line is added to or removed from `scripts/doctor.sh`.**
  `.claude/tests/sigpipe.test.sh` pins `scripts/doctor.sh:68` and
  `scripts/doctor.sh:140` by line number, and the loop is at line 133. The
  edit is within that one line. A comment, if wanted, goes on a line that
  already exists.
- **The cases, in `.claude/tests/doctor.test.sh`.** One `describe` for
  HARNESS-138 AC-5, on a fixture of its own or on `$FIX` with a
  `project.conf` under which doctor exits 0 before the file is moved (the
  suite's `write_conf`; `.claude/tests/worktree.test.sh` has a fixture on
  which doctor exits 0). Lines are counted with the suite's `exact_lines`,
  which compares a whole line. The file is moved with `mv` to a name beside
  it and moved back, as the suite's HARNESS-116 case does with `VERSION`,
  and the case after it starts from a fixture that has the file again.
- **What RED watches fail.** Before GREEN, doctor prints no line naming the
  file: the control's "`ok` line exactly once" is 0, the criterion's
  "`MISSING` line exactly once" is 0, "`1 thing(s) missing.` once" is 0 and
  the exit status is 0 where 1 is expected. The precondition (the fixture's
  file is the one line) passes in RED; it pins code RED wrote, and DV-4's
  second half earns it.

**C-11. The variant and the cases (AC-6).** In
`.claude/tests/procedure.test.sh`, inside the HARNESS-136 section, after the
"AC-3 (R-1)" `describe` and before the AC-4 one, in a `describe` of its own
marked HARNESS-138 AC-6.

- **The variant.** `H136_VAR` := the suite's synthetic file `H136_SYN` with
  the `finish` part (the line beginning `Finish by reporting` to the end of
  the file) taken from the end and put back directly before the line
  beginning `Rules for you as orchestrator:`. Every marker still begins
  exactly one line at column 0, and the file has the same lines as
  `H136_SYN` in another order. `h136_move` cannot make it: it cuts a part up
  to the next marker and `finish` has none, and its comment says "never
  `finish`". RED writes a helper of its own beside it or extends
  `h136_move`; which is RED's choice, and the existing four rows and their
  expected values do not change either way.
- **The cases.** `h136_use` the variant; `h136_order` over it gives
  `out of order: Finish by reporting`; then `h136_expect_open` (exit 0, the
  first line, the whole file byte for byte) for story `F-GREEN` with the
  five argument lists AC-6 names; then `h136_use "$H136_SYN"` again, as the
  R-1 block ends.
- **What the numbers mean.** Marker 9 of 9 is the last, so it is the one
  an order loop that stops at `i < n` never compares. With `finish` above
  `rules`, the `rules` part runs from its marker to the line before the
  `finish` marker, which is above it: no lines.
- **Measured at PLANNED** (2026-12-04, a scratch copy of `scripts/` and
  `.claude/hooks/` from `3d5cf80`, a nine-marker file of 358 bytes with
  `finish` above `rules`, story at GREEN; not the suite's synthetic file).
  Shipped script: all four argument lists tried (`--parts rules`,
  `--parts finish`, none, `--parts phase,returns,rules`) print the reason
  line first and 488 bytes. With line 125's
  `for (i = 2; i <= n; i++)` made `for (i = 2; i < n; i++)`: 0 bytes, 110
  bytes, 323 bytes and 147 bytes, none with a reason line, each exit 0.
  `--parts phase` was not run. These are what DV-3 must show on the suite's
  own file; the byte counts are that scratch file's and are not expected
  values.

**C-12. No signature changes; what changes instead, and who reads it.**
Checked against the tree at PLANNED, main `3d5cf80`. RED's handoff states
that it checked each list below against the tree it started from.

- `run_queue_link`: signature and return values unchanged (C-2).
- `scripts/doctor.sh`: arguments and exit statuses unchanged. Its output
  gains one line in "Harness integrity". Suites that run it:
  `.claude/tests/doctor.test.sh` and `.claude/tests/worktree.test.sh`, and
  `doctor_golden` in `.claude/tests/_lib.sh`, which keeps only the
  "Project toolchain" and "Test discovery" sections and so does not see the
  new line. `gates`, `sigpipe`, `story` and `lib` name `doctor.sh` in text
  or read its source and do not run it.
- `make_fixture`: no arguments, before and after. What changes is what
  every fixture tree holds: one more tracked file. Suites that call it
  directly: `gate-reminder`, `guard-equiv`, `lib`, `phase-guard`,
  `settings`, `spawns`. Suites that reach it through
  `make_project_fixture`: `attest`, `boundaries`, `ci-local`, `classify`,
  `doctor`, `gates`, `grep-count`, `host-load`, `lib`, `mutate`, `phase`,
  `plan`, `profiles`, `proven-tree`, `run-lock`, `run-queue`,
  `selftest-needed`, `selftest`, `sigpipe`, `story`, `worktree`.
  `selftest-needed` and `scripts/selftest-needed.sh` also name
  `make_fixture` in text (C-10's guard).
- `procedure_view` in `_lib.sh` appends a root's procedure file when it has
  one. Read at PLANNED: its callers pass `$REPO_ROOT` or a directory the
  suite built itself under its work directory, not a `make_fixture` tree.
  If RED finds one that passes a fixture tree, that suite's text gains the
  fixture line, and RED reports it before going on.
- **The check that covers the list.** After the `_lib.sh` edit and before
  anything else of AC-5 is written, RED runs five suites one at a time,
  `bash scripts/selftest.sh <suite>` for `doctor`, `worktree`, `lib`,
  `selftest-needed` and `phase-guard`: the ones that read a fixture's
  harness directory, its git status or `_lib.sh`'s own text. Expected: each
  passes with the count it has on main. The other suites are covered by the
  full self-test the orchestrator runs before the PR, which this story
  cannot skip (`_lib.sh` changed, so `--suites` answers `all`). A suite that
  goes red because of the fixture's new file, in RED or in that run, is the
  stop condition of PO decision 2.

**C-13. Where the three halves meet.** Only in `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh` and `VERSION`. No assertion of AC-1 to AC-4
depends on AC-5 or AC-6 or the reverse, and the handoff reports the three
separately: for each, its command, its red output or its "passes on
arrival", and its files.

## Deferred verifications

<!-- REQUIRED when a verification this story depends on provably cannot run in
     the phase that wants it; omit the section otherwise. Written by the Lead PO
     at PLANNED, and the phase that owns it pastes the result in.
     The case this exists for: a negative control for a round trip, a threshold
     or a codec has to break the real implementation to mean anything, and in
     RED there is no implementation to break. RED naming the control and saying
     it could not run it is the honest answer; RED claiming a verification it
     did not do is the failure. One block per entry:
       * what it verifies, as a falsifiable condition - "with one field dropped
         from the encoder, AC-1's property test MUST fail"
       * why the phase that wants it cannot run it
       * THE PHASE THAT OWNS IT, declared as `Owner: GATES` (or RED, GREEN,
         REVIEW). check-boundaries.sh refuses a PR
         whose block names no phase
       * the RESULT, pasted, once that phase runs it: what was mutated, what
         failed, and that the file was restored - or the word WAIVED with the
         reason. check-boundaries.sh refuses a PR that has neither. A result
         counts only as a block: a line beginning with three backticks or
         three tildes (a fence), or a line indented by exactly four spaces.
         Prose does not count, nor inline code in backticks, nor a tab, nor
         anything inside an HTML comment
     Schedule it into GATES rather than RED where you can: source is writable
     there, and a story that bounced back to RED mid-cycle gets its corrected
     assertions earned by the same mutation, for free. How many entries is the
     budget in rules.md, `Mutation work per story`: by default ONE
     "defect put back" entry for the story's central claim, run against the one
     suite that holds its assertion. A format or codec story may add one wrong VALUE
     mutation - a codec that is uniformly wrong round-trips through itself
     perfectly. Exhaustive earning of assertions that passed on arrival is not
     an entry here; it goes to `/audit-mutations`. -->

The budget is `rules.md`, "Mutation work per story": one "defect put back"
for each central claim (DV-1 for the queue, DV-4 for doctor), and one
mutation for each group of tests that pass on arrival (DV-2 for the suite's
own helper, DV-3 for AC-6). Each runs through `scripts/mutate.sh` against
the one suite that holds its assertions: `bash scripts/selftest.sh run-queue`
for DV-1 and DV-2, `bash scripts/selftest.sh procedure` for DV-3,
`bash scripts/selftest.sh doctor` for DV-4. There are four entries because
the story has three halves (PO decision 1); none is added beyond the budget.

**DV-1. The defect put back.** With the fix removed from `run_queue_link`
(the check after `ln` made never true, so a link into a directory counts as
a take again), AC-1's "the cannot-use line exactly once" and "that
directory is empty" and AC-2's "no `starting` line" **must** fail; AC-1's
control, AC-3, AC-4 and every other case must pass. RED cannot run it: the
fix does not exist to remove. GREEN's handoff names the line and the `sed`
expression.
**Owner: GATES.**

Result (GATES, 2026-12-05, run by the orchestrator): `scripts/run-queue.sh:255`, `if [ -d "$2" ]; then` made `if false; then`; exactly the six AC-1/AC-2 assertions DV-1 names went red, every other assertion passed (965), AC-1 control, AC-3 and AC-4 included; file restored and verified.

```
=== mutate: scripts/run-queue.sh (1 line(s) changed by s/^      if \[ -d "\$2" \]; then$/      if false; then/) ===
=== mutate: running bash scripts/selftest.sh run-queue ===
    FAIL HARNESS-138 AC-1: the run prints the cannot-use line naming the queue directory, exactly once
    FAIL HARNESS-138 AC-1: and no other run-queue: line
    FAIL HARNESS-138 AC-1: and that directory is empty (the run's record is not left inside it)
    FAIL HARNESS-138 AC-2: B prints the cannot-use line naming the queue directory, exactly once
    FAIL HARNESS-138 AC-2: B prints no line beginning `run-queue: starting scripts/gates.sh after waiting `
    FAIL HARNESS-138 AC-2: the queue lock is a directory, and it is empty
run-queue: 965 passed, 6 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261205T001005Z.3077.bak) ===
```

**DV-2. The suite's setup, put back.** With `lock_to_dir waiter` made to
take the `shell` path (one `sed` expression on
`.claude/tests/run-queue.test.sh`), AC-3's "no `attempt` between
`swap-begin` and `swap-end`" and "`swap-end 0`" **must** fail, and so must
the "with the queue lock a directory" preconditions of HARNESS-120 C-1 R-1
and HARNESS-121 AC-4 (c), on that one run and not one run in several. That
is what earns AC-3 and AC-4, which pass on arrival, and it shows the forced
gap is the failure the two cases had. It mutates the suite, not production
code, and needs the suite in its final form, so it runs once RED's last
edit is in.
**Owner: RED.** The result is pasted here, not only in the handoff.

*Result (RED, 2026-12-04, Windows host, local, suite in its final form,
`scripts/run-queue.sh` unchanged).* The expression
`s/^    waiter)$/    waiter-off)/` matched one line, the `waiter)` arm of
`lock_to_dir`, so `lock_to_dir waiter` fell to the `shell` path. Command:
`bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's/^    waiter)$/    waiter-off)/' -- bash scripts/selftest.sh run-queue`.
One run, 17 failed: the 6 AC-1/AC-2 reds that the unmutated RED run shows too
(below), and 11 more, all caused by the mutation - AC-3's four, and in each
of the two cases the two new AC-4 assertions plus the existing "with the
queue lock a directory" precondition (`expected 1 yes`, `actual 0 yes`, the
HARNESS-126/132 failure exactly), and HARNESS-121 AC-4 (c)'s run-status
answer that follows from B holding the queue. AC-3's control passed, as it
must. The file was restored and verified.

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s/^    waiter)$/    waiter-off)/) ===
    FAIL HARNESS-120 C-1 R-1: precondition (HARNESS-138 AC-4): the swap that made the queue lock a directory ended 0
         expected: 0
         actual:   1
    FAIL HARNESS-120 C-1 R-1: precondition (HARNESS-138 AC-4): no attempt of B's landed between swap-begin and swap-end
         expected: 0
         actual:   1
    FAIL HARNESS-120 C-1 R-1: precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
         expected: 1 yes
         actual:   0 yes
    FAIL HARNESS-121 AC-4 (c): precondition (HARNESS-138 AC-4): the swap that made the queue lock a directory ended 0
         expected: 0
         actual:   1
    FAIL HARNESS-121 AC-4 (c): precondition (HARNESS-138 AC-4): no attempt of B's landed between swap-begin and swap-end
         expected: 0
         actual:   1
    FAIL HARNESS-121 AC-4 (c): precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
         expected: 1 yes
         actual:   0 yes
    FAIL HARNESS-121 AC-4 (c): precondition: the no-argument answer in B is running for B's pid, then 120's unreadable-lock line
    FAIL HARNESS-138 AC-1: the run prints the cannot-use line naming the queue directory, exactly once
    FAIL HARNESS-138 AC-1: and no other run-queue: line
    FAIL HARNESS-138 AC-1: and that directory is empty (the run's record is not left inside it)
    FAIL HARNESS-138 AC-2: B prints the cannot-use line naming the queue directory, exactly once
    FAIL HARNESS-138 AC-2: B prints no line beginning `run-queue: starting scripts/gates.sh after waiting `
    FAIL HARNESS-138 AC-2: the queue lock is a directory, and it is empty
    FAIL HARNESS-138 AC-3: lock_to_dir waiter: no attempt line between swap-begin and swap-end
         expected: 0
         actual:   1
    FAIL HARNESS-138 AC-3: lock_to_dir waiter: swap-end carries mkdir's status 0
         expected: 0
         actual:   1
    FAIL HARNESS-138 AC-3: B prints the cannot-use line naming the queue directory, exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-3: B prints no starting line
         expected: 0
         actual:   1
run-queue: 954 passed, 17 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261204T224238Z.149231.bak) ===
```

The AC-4 text pin's needle, probed against the suite before this story
(HEAD `23757ab`) and after:

```
HEAD: 2
tree: 0
```

**DV-3. The order loop, one short (earns AC-6).** With
`scripts/procedure.sh`'s order loop stopped before the last marker
(through `scripts/mutate.sh`, the `sed` expression
`s/for (i = 2; i <= n; i++)/for (i = 2; i < n; i++)/`, against
`bash scripts/selftest.sh procedure`; the command is given inline because
an indented block in this section is read as a pasted result),
AC-6's "first line is the reason" and "the whole file, byte for byte"
assertions **must** fail for all five runs, the `--parts rules` run showing
0 bytes of output; AC-6's precondition (`h136_order`, the suite's own
reader) and every assertion that passed before the mutation must still
pass. If the expression matches no line, or a different one, RED says so
and gives the expression it used. The script exists, so RED can run this,
and it must: AC-6 passes on its first run and proves nothing until this is
seen. `mutate.sh` restores the file and checks the restore.
**Owner: RED.** The result is pasted here, not only in the handoff.

*Result (RED, 2026-12-04, Windows host, local).* The expression matched one
line, line 125 of `scripts/procedure.sh`, as written. One run, 10 failed,
exactly AC-6's first-line and byte assertions of all five runs; `--parts
rules` printed 0 bytes; both preconditions and every other assertion of the
suite passed (490). The file was restored and verified.

```
=== mutate: scripts/procedure.sh (1 line(s) changed by s/for (i = 2; i <= n; i++)/for (i = 2; i < n; i++)/) ===
=== mutate: running bash scripts/selftest.sh procedure ===
    FAIL HARNESS-138 AC-6 [no --parts] the finish part above the rules part: the first line is the reason, exactly
    FAIL HARNESS-138 AC-6 [no --parts] the finish part above the rules part: then the whole file, byte for byte
         actual:   differs: expected 942 bytes, got 610; first lines: Act as the **lead-po** orchestrator for F-GREEN, one phase only.|Read `bash scripts/story.sh frontmatter F-GREEN` first.|
    FAIL HARNESS-138 AC-6 [--parts phase] the finish part above the rules part: the first line is the reason, exactly
    FAIL HARNESS-138 AC-6 [--parts phase] the finish part above the rules part: then the whole file, byte for byte
         actual:   differs: expected 942 bytes, got 125; first lines: **GREEN → GATES.** Run `bash scripts/attest.sh -- bash scripts/gates.sh` for F-GREEN.|**The stamp covers tracked files.**|
    FAIL HARNESS-138 AC-6 [--parts phase,returns,rules] the finish part above the rules part: the first line is the reason, exactly
    FAIL HARNESS-138 AC-6 [--parts phase,returns,rules] the finish part above the rules part: then the whole file, byte for byte
         actual:   differs: expected 942 bytes, got 341; first lines: **GREEN → GATES.** Run `bash scripts/attest.sh -- bash scripts/gates.sh` for F-GREEN.|**The stamp covers tracked files.**|
    FAIL HARNESS-138 AC-6 [--parts rules] the finish part above the rules part: the first line is the reason, exactly
         actual:   
    FAIL HARNESS-138 AC-6 [--parts rules] the finish part above the rules part: then the whole file, byte for byte
         actual:   differs: expected 942 bytes, got 0; first lines: 
    FAIL HARNESS-138 AC-6 [--parts finish] the finish part above the rules part: the first line is the reason, exactly
         actual:   Finish by reporting what is true of F-GREEN, then `bash scripts/plan.sh F-GREEN`.
    FAIL HARNESS-138 AC-6 [--parts finish] the finish part above the rules part: then the whole file, byte for byte
         actual:   differs: expected 942 bytes, got 147; first lines: Finish by reporting what is true of F-GREEN, then `bash scripts/plan.sh F-GREEN`.|Rules for you as orchestrator:|
procedure: 490 passed, 10 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_procedure.sh.20261204T224115Z.146570.bak) ===
```

**DV-4. doctor's check put back, and the fixture's file taken away.** Two
runs, each against `bash scripts/selftest.sh doctor`.
(a) With `procedure.md` taken out of doctor's loop again (one `sed`
expression on `scripts/doctor.sh` through `scripts/mutate.sh`, the reverse
of C-10's edit), AC-5's "`MISSING` line exactly once", "`1 thing(s)
missing.`", "exits 1" and its control's "`ok` line exactly once" **must**
fail, and every other case of the suite must pass. RED cannot run it: the
check is not there to remove.
(b) With the `printf` that writes the fixture's procedure file taken out of
`make_fixture` (one `sed` expression on `.claude/tests/_lib.sh` through
`scripts/mutate.sh`), AC-5's precondition and its control's "exit 0" **must**
fail. Other cases of the suite that expect doctor to exit 0 fail with them;
that is the point, and the result says how many. This is what shows the
fixture line is needed, and it needs doctor's check to exist.
**Owner: GATES.**

Result (GATES, 2026-12-05, run by the orchestrator). (a) `procedure.md` taken out of doctor's loop: exactly AC-5's five named assertions went red, 179 passed; restored.

```
=== mutate: scripts/doctor.sh (1 line(s) changed by s/ models.conf procedure.md project.conf; do$/ models.conf project.conf; do/) ===
=== mutate: running bash scripts/selftest.sh doctor ===
    FAIL HARNESS-138 AC-5 control (before the file is moved): the ok line for the procedure file, exactly once
    FAIL HARNESS-138 AC-5: with the procedure file moved away, the MISSING line for it, exactly once
    FAIL HARNESS-138 AC-5: with the procedure file moved away, `1 thing(s) missing.` exactly once
    FAIL HARNESS-138 AC-5: with the procedure file moved away, doctor exits 1
    FAIL HARNESS-138 AC-5 control (after the file is moved back): the ok line for the procedure file, exactly once
doctor: 179 passed, 5 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_doctor.sh.20261205T000459Z.4120.bak) ===
```

(b) the `printf` that writes the fixture's procedure file deleted from `make_fixture`: 35 red. AC-5's precondition and both controls' `ok` line, no-`MISSING` and exit-0 assertions (7), and 28 other doctor cases that expect a healthy fixture to exit 0 or count one thing missing; 149 passed; restored. The AC-5 lines and the count:

```
=== mutate: .claude/tests/_lib.sh (1 line(s) changed by /printf '# fixture procedure/d) ===
=== mutate: running bash scripts/selftest.sh doctor ===
  HARNESS-138 AC-5: doctor names a tree with no procedure file
    FAIL HARNESS-138 AC-5: precondition: the fixture's procedure file is the one line `# fixture procedure`
    FAIL HARNESS-138 AC-5 control (before the file is moved): the ok line for the procedure file, exactly once
    FAIL HARNESS-138 AC-5 control (before the file is moved): no MISSING line naming the procedure file
    FAIL HARNESS-138 AC-5 control (before the file is moved): doctor exits 0
    FAIL HARNESS-138 AC-5 control (after the file is moved back): the ok line for the procedure file, exactly once
    FAIL HARNESS-138 AC-5 control (after the file is moved back): no MISSING line naming the procedure file
    FAIL HARNESS-138 AC-5 control (after the file is moved back): doctor exits 0
doctor: 149 passed, 35 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests__lib.sh.20261205T000756Z.126.bak) ===
```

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

Planned by `bash scripts/plan.sh write HARNESS-138` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override reported. Planned by `/plan-story`.
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-04; carry-in pass. No override reported.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **HARNESS-132's work.** How the suite waits (`new_case`, `wait_bounded`,
  `wait_until`, `is_queued`), the `POLL` value and `WAIT_STRETCH` are used
  as that story leaves them and are not edited.
- **Any other change to the queue.** `ln` stays the way the lock is taken:
  no `mkdir` lock, no `flock`, no first-come-first-served order. The two
  windows the header records as open stay recorded and open: two waiters
  reclaiming one dead holder, and the limits of `kill -0`.
- **`scripts/run-lock.sh`.** `run_lock_link` takes a tree's `run.lock` with
  the same `ln`. Whether it has the same hole was not looked at here. If
  RED or GREEN finds it does, that is a finding to report, not a line to
  change.
- **A lock path that becomes something else mid-take**: a FIFO, a symlink,
  a device. Only a directory is in this story; it is the only kind `ln`
  links into and reports success.
- **Cleaning up a directory someone else left.** The run removes the one
  name its own `ln` created. It never removes the directory, and never
  removes anything else inside it.
- **Message texts.** No `run-queue:` line changes and none is added.
- **Every other case of the suite.** Outside the two cases C-4 names, no
  case of `run-queue.test.sh` changes; no assertion is removed, skipped or
  loosened; no fixed sleep is added. The same holds for `doctor.test.sh`
  and `procedure.test.sh`: this story adds cases to them and edits none.
- **`scripts/run-status.sh`, `gates.sh`, `selftest.sh`, `CLAUDE.md` and
  the wiki.** Not written.
- **`.claude/tests/_lib.sh` beyond one line.** The line in `make_fixture`
  that writes the fixture's procedure file, and the comment above the
  function. Nothing else in the file.
- **A copy of the real procedure file in fixtures**, and with it any change
  to `scripts/selftest-needed.sh` or its suite (C-10).
- **What doctor says about the procedure file's content.** Whether its
  markers are present and in order is `scripts/procedure.sh`'s to report,
  each time it runs. doctor asks only whether the file is there.
- **Any change to `scripts/procedure.sh`.** AC-6 adds a test; the script is
  right. If DV-3 shows otherwise, that is a finding to report.
- **The other files `/advance-story` needs.** Whether doctor should also
  check `scripts/procedure.sh`, the command files or the skills was not
  asked and is not decided here.
- **Making `h136_move` general.** RED may extend it for the one variant
  C-11 names; a general "move any part anywhere" helper is not wanted.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Written by the RED `test-developer` dispatch, 2026-12-04. Three halves, kept
apart (C-13). Every level is the self-test suite that already owns the
script: integration through a whole `scripts/gates.sh` run in a fixture tree
for the queue (that is where `run_queue_link` meets a real `ln`), a whole
`scripts/doctor.sh` run for AC-5, and a whole `scripts/procedure.sh` run for
AC-6. Every new assertion is unconditional, so the executed count is the
same in RED and GREEN.

**Queue half - `.claude/tests/run-queue.test.sh`** (+37; floor 934 -> 971).

- Shims and `lock_to_dir` (C-3, as amended): defined before the HARNESS-120
  block. `$W/ltd/ln` and `$W/ltd/sleep`, armed by `$W/ltd-arm/arm.ln` /
  `arm.sleep`, logging to `$W/ltd.log`; helpers `ltd_reset`, `ltd_kind`,
  `ltd_gap`, `ltd_ended`, `ltd_swapped`, `ltd_linked`, `lock_to_dir`.
- AC-1 (7): precondition `ln-swap` once, `ln-swap 0 $QL`; the cannot-use line
  once; no other `run-queue:` line; work done with `SOLO_GATES`; the lock
  still a directory; that directory empty; the queue directory holds only
  `run-queue.lock`. AC-1 control (5): the unarmed shim logged one `attempt`
  and no `ln-swap`; no `run-queue:` line; the work saw the lock as a regular
  file recording the run's own pid; `SOLO_GATES` with work done; the queue
  directory empty afterwards.
- AC-2 (8): precondition B queued with `run.queued` and waiter record;
  precondition `ln-swap 0 $QL` once; cannot-use line once; no line with the
  `starting` prefix; B starts; `run.queued` and waiter record gone; the lock
  a directory and empty; once released B exits `SOLO_GATES`.
- AC-3 (6): precondition B queued; `lock_to_dir waiter` - no `attempt` in
  the gap; `swap-end 0`; cannot-use line once; no `starting` line; B starts.
  AC-3 control (6): precondition B queued; `lock_to_dir shell` - at least
  one `attempt` in the gap; `swap-end` non-zero; one `starting` line (prefix
  plus span); no cannot-use line; B took the queue and starts.
- AC-4 (5): in HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c), two assertions
  each before the existing "with the queue lock a directory" precondition
  (swap ended `0`; no `attempt` in the gap); and the text pin - the one-line
  `rm -f "$QL"; mkdir "$QL"` occurs 0 times in the suite, needle assembled
  from two parts. Every assertion either case executed before is still
  executed, with the same description and expected value (read the diff).

**doctor half - `.claude/tests/doctor.test.sh`** (+11; floor 173 -> 184), and
the one line in `make_fixture` (`.claude/tests/_lib.sh`, C-10).

- AC-5 (11), one `describe` at the end, on a project fixture of its own with
  a `project.conf` under which doctor exits 0: precondition - the fixture's
  `procedure.md` is exactly `# fixture procedure\n` (`cmp`); control before
  the move (the `ok` line once, no `MISSING` line, exit 0); moved away (the
  `MISSING` line once, no `ok` line, `1 thing(s) missing.` once, exit 1);
  control after the move back (the same three as before).

**procedure half - `.claude/tests/procedure.test.sh`** (+17; floor 483 -> 500).

- AC-6 (17), one `describe` after the AC-3 (R-1) one and before AC-4:
  helper `h138_finish_up` (C-11: RED's own helper beside `h136_move`, which is
  not touched); precondition - the variant has the synthetic file's lines in
  another order; precondition - `h136_order` reads it as
  `out of order: Finish by reporting`; then `h136_expect_open` (exit 0, the
  reason line first, the whole file byte for byte) for `F-GREEN` with no
  `--parts`, `--parts phase`, `--parts phase,returns,rules`, `--parts rules`,
  `--parts finish` (5 x 3).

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

Written by the RED `test-developer` dispatch, 2026-12-04, declared `opus`
(no override in the dispatch). All timings are local, Windows host, under
load from concurrent runs; none is from CI. Nothing is committed.

**Return to RED, R-1 (2026-12-05): GREEN is expected to be a no-op.** The only
change is a test fixture correction in `.claude/tests/attest.test.sh` (C-2
setup removes `.claude/harness/procedure.md` from `WFIX` before the baselines);
no source file changed. `bash scripts/attest.sh -- bash scripts/selftest.sh attest`
passes 226/226 on the untouched source (log
`.claude/state/attest-logs/20261205T044427Z.879.log`). GREEN writes nothing and
closes with its full gate run. Details and both probes: `## Regressions`, R-1.
`bash scripts/attest.sh -- bash scripts/gates.sh --fast` on the same tree
(`d88801e80b8c9870d2f9aaa03c9330cdba870af7`): `last: All required gates passed
(0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261205T050948Z.26161.log` (harness repo, not
bootstrapped: the selftest is its test gate).

### What GREEN writes (C-1.2, unchanged)

1. `scripts/run-queue.sh`, `run_queue_link` only (and the comments that
   describe it): after `ln "$1" "$2"` returns 0, if `"$2"` is a directory,
   remove `"$2/${1##*/}"` (that one name, silently, failure ignored), remove
   `"$1"`, clear `RUN_QUEUE_TMP`, `return 2` at once - no second try. Keep
   the check before the record. No `ln -T`. No message text changes.
2. `scripts/doctor.sh`, the one loop line (now line 133):
   `for f in paths.conf phases.conf models.conf procedure.md project.conf; do`.
   **No line added or removed**: `.claude/tests/sigpipe.test.sh` pins
   `scripts/doctor.sh:68` and `:140` by number.
3. Nothing in `scripts/procedure.sh` (AC-6 is a missing test; DV-3 shows the
   shipped script right). Nothing in any test file (frozen).

### Commands (each run through attest; the orchestrator checks these words)

    bash scripts/attest.sh -- bash scripts/selftest.sh run-queue
    bash scripts/attest.sh -- bash scripts/selftest.sh doctor
    bash scripts/attest.sh -- bash scripts/selftest.sh procedure
    bash scripts/attest.sh -- bash scripts/selftest.sh floors
    bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed
    bash scripts/attest.sh -- bash scripts/selftest.sh worktree
    bash scripts/attest.sh -- bash scripts/selftest.sh lib
    bash scripts/attest.sh -- bash scripts/selftest.sh phase-guard
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

All on tree `36c17cc0983f0559077033693523f791c27d3666`; `last:` lines and logs:

| command | last: | log |
|---|---|---|
| selftest.sh run-queue | `1 of 1 harness suite(s) FAILED.` (965 passed, 6 failed; 902 s) | `.claude/state/attest-logs/20261204T222605Z.126502.log` |
| selftest.sh doctor | `1 of 1 harness suite(s) FAILED.` (179 passed, 5 failed) | `.claude/state/attest-logs/20261204T215352Z.83127.log` |
| selftest.sh procedure | `1 harness suite(s) passed.` (500 passed) | `.claude/state/attest-logs/20261204T215502Z.85790.log` |
| selftest.sh floors | `1 harness suite(s) passed.` (9) | `.claude/state/attest-logs/20261204T215342Z.82742.log` |
| selftest.sh selftest-needed | `1 harness suite(s) passed.` (1213) | `.claude/state/attest-logs/20261204T215614Z.88175.log` |
| selftest.sh worktree | `1 harness suite(s) passed.` (73) | `.claude/state/attest-logs/20261204T220807Z.103699.log` |
| selftest.sh lib | `1 harness suite(s) passed.` (332) | `.claude/state/attest-logs/20261204T221034Z.106531.log` |
| selftest.sh phase-guard | `1 harness suite(s) passed.` (388) | `.claude/state/attest-logs/20261204T221316Z.109688.log` |
| gates.sh --fast | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261204T224111Z.146407.log` |

`gates.sh --fast` has nothing to say here: every gate is `<unconfigured>`
(Context); the self-test suites and their floors judge the story.

### Floors (read at RED start: run-queue 934, doctor 173, procedure 483 - as C-6 recorded)

| suite | before | new assertions | after (floor raised, both files) | RED run |
|---|---|---|---|---|
| run-queue | 934 | 37 | 971 | 971 executed, 965 passed, 6 failed |
| doctor | 173 | 11 | 184 | 184 executed, 179 passed, 5 failed |
| procedure | 483 | 17 | 500 | 500 executed, 500 passed |

### Queue half - verbatim RED failure (`run-queue`, the right failure)

Exactly the six C-1 names; every other assertion of the suite, AC-1's
control, AC-3 and its control, AC-4 and the two edited cases included, passed.

```
    FAIL HARNESS-138 AC-1: the run prints the cannot-use line naming the queue directory, exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-1: and no other run-queue: line
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-1: and that directory is empty (the run's record is not left inside it)
         expected: 
         actual:   run-queue.lock.144786 
    FAIL HARNESS-138 AC-2: B prints the cannot-use line naming the queue directory, exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-2: B prints no line beginning `run-queue: starting scripts/gates.sh after waiting `
         expected: 0
         actual:   1
    FAIL HARNESS-138 AC-2: the queue lock is a directory, and it is empty
         expected: directory []
         actual:   directory [run-queue.lock.145204 ]
run-queue: 965 passed, 6 failed
FAIL run-queue  did 965 units of work, below the floor of 971 in .claude/tests/floors.conf
```

That is AC-1's and AC-2's *Today*, and HARNESS-132's reproduction: the run
"took" a directory, said nothing (a waiter said `starting`), and left
`run-queue.lock.<pid>` inside it. Mechanism verified on this host first:
Git Bash `ln file dir` exits 0 and creates `dir/file`.

One line per assertion (all in `.claude/tests/run-queue.test.sh`):

- AC-1 precondition: `ln-swap` lines = 1 and `ln-swap 0 $QL` once (C-3 amended: the line carries the path).
- AC-1: cannot-use line once - RED. / no other `run-queue:` line (total 1) - RED. / `SOLO_GATES` and work finished. / lock path a directory. / that directory empty - RED. / `ls -A $Q` is `run-queue.lock` only.
- AC-1 control (unarmed shim): one `attempt`, no `ln-swap` / no `run-queue:` line / `m/k/qlock` is a file recording the run's pid / `SOLO_GATES` and work finished / `qsnap` empty.
- AC-2: precondition `1 present seen` (queued line, `run.queued`, waiter record) / precondition `ln-swap 0 $QL` once / cannot-use once - RED / no `starting` prefix line - RED / B starts / `run.queued` and waiter record `absent absent` / lock `directory []` - RED / after release, `SOLO_GATES`.
- AC-3 (`lock_to_dir waiter`): precondition queued / 0 attempts in the gap / `swap-end 0` / cannot-use once / no `starting` / B starts.
- AC-3 control (`lock_to_dir shell`): precondition queued / at least 1 attempt in the gap / `swap-end` non-zero / one `starting` line (prefix + `START_RE`) / no cannot-use line / B starts.
- AC-4: in HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c), `swap ended 0` and `no attempt in the gap`, inserted before the existing "with the queue lock a directory" precondition (4) / the suite holds 0 lines containing the one-step `rm`+`mkdir` (1).

The two cases otherwise changed only as C-4 says: `new_case` became
`new_case; ltd_reset`, `RQ_PATH="$LTD"` around B's `rq_run`, the one-step line
became `lock_to_dir waiter`, a one-line comment each. No description,
expected value or bound of theirs changed.

### doctor half - verbatim RED failure (`doctor`, the right failure)

```
    FAIL HARNESS-138 AC-5 control (before the file is moved): the ok line for the procedure file, exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-5: with the procedure file moved away, the MISSING line for it, exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-5: with the procedure file moved away, `1 thing(s) missing.` exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-5: with the procedure file moved away, doctor exits 1
         expected: 1
         actual:   0
    FAIL HARNESS-138 AC-5 control (after the file is moved back): the ok line for the procedure file, exactly once
         expected: 1
         actual:   0
doctor: 179 passed, 5 failed
FAIL doctor  did 179 units of work, below the floor of 184 in .claude/tests/floors.conf
```

AC-5 (11, `.claude/tests/doctor.test.sh`, last describe, own fixture `H138`,
removed at the end): precondition - the fixture's procedure file is
`# fixture procedure\n` by `cmp` (passes: it pins RED's `_lib.sh` line) /
control before: `ok` line once - RED, no `MISSING` line, exit 0 / moved away:
`MISSING` once - RED, no `ok`, `1 thing(s) missing.` once - RED, exit 1 - RED /
control after: `ok` once - RED, no `MISSING`, exit 0. Exactly C-10's "What RED
watches fail".

### procedure half - passes on arrival, earned by DV-3

AC-6 (17, `.claude/tests/procedure.test.sh`, a describe between AC-3 (R-1)
and AC-4): helper `h138_finish_up` (RED's own, beside `h136_move`, which is
untouched) / precondition: same lines as `H136_SYN`, reordered / precondition:
`h136_order` gives `out of order: Finish by reporting` / then for `F-GREEN`
with no `--parts`, `--parts phase`, `--parts phase,returns,rules`,
`--parts rules`, `--parts finish`: exit 0, reason first line, whole file byte
for byte (5 x 3). DV-3 ran in RED and is pasted under `## Deferred
verifications`: 10 red, exactly the first-line and byte assertions, `--parts
rules` 0 bytes, 490 others green, file restored.

### Passed on arrival, and what earns each

| what | earned by |
|---|---|
| AC-1 control (5), AC-3 and its control (12), AC-4 (5), AC-2/AC-1 preconditions | DV-2, run in RED, pasted under DV-2: with `lock_to_dir waiter` forced down the `shell` path, AC-3's four and the two cases' AC-4 pair and old precondition go red on one run (17 failed in all, 6 of them the unmutated RED reds). AC-1's control is GREEN's to confirm (see table below). AC-4's text pin: needle probed against HEAD (2 matches) and the tree (0), pasted under DV-2. |
| AC-5 precondition | DV-4 (b), GATES. |
| AC-6 (17) | DV-3, run in RED, pasted. |

### Negative controls - expected values (GREEN confirms against the fixed `run_queue_link`)

| control | assertion | threshold / expected | measured in RED (unfixed script) |
|---|---|---|---|
| AC-1 control, unarmed shim | `attempt` lines, `ln-swap` lines | `1 0` | `1 0` (passed) |
| AC-1 control | `run-queue:` lines | 0 | 0 |
| AC-1 control | `m/k/qlock` kind and pid | `file <run pid>` | passed |
| AC-1 control | `qsnap` after | empty | empty |
| AC-3 control, `lock_to_dir shell` | attempts in gap | >= 1 | passed (>= 1) |
| AC-3 control | `swap-end` status | non-zero | passed (non-zero; mkdir `File exists`) |
| AC-3 control | `starting` lines / cannot-use lines | 1 / 0 | 1 / 0 |
| AC-3 main, `lock_to_dir waiter` | attempts in gap / status | 0 / 0 | 0 / 0; under DV-2's mutation 1 / 1 |

The AC-1 and AC-3 controls are about inputs the fix must still let through
(a plain take, and a link onto a path that does not exist); a fix that
refuses every take, or that removes the lock when it is a regular file,
fails them. They ran and passed against the unfixed script; GREEN reruns
them against the fixed one and they must still pass with the same values.

### The caller list (C-12), checked against the tree

`rg make_fixture|make_project_fixture` over `.claude/tests` and `scripts`
gave exactly C-12's lists (27 suites plus `_lib.sh` and
`scripts/selftest-needed.sh`). Every `procedure_view` caller passes
`$REPO_ROOT` or a directory it built under its own work directory; none
passes a `make_fixture` tree. After the `_lib.sh` line, the five suites:
`doctor` 173/173, `worktree` 73/73, `lib` 332/332, `phase-guard` 388/388
green (first pass, intermediate tree, and again on the final tree above);
`selftest-needed` went **red on the first pass, 6 failed**, and is green
on the final tree. See "Discovered" - the cause was not the fixture's file.

### Discovered

1. **selftest-needed HARNESS-136 AC-8 and the doctor suite's text.** The
   first `selftest-needed` run (log
   `.claude/state/attest-logs/20261204T210919Z.10384.log`, a tree with the
   AC-5 block already in `doctor.test.sh`) failed its six AC-8 assertions:
   the change to `.claude/harness/procedure.md` alone selected 12 suites,
   `doctor` added, because the new AC-5 block named that path whole (R3,
   "mentioned"). The fixture's new file was not the cause (`lib`, which
   holds the `_lib.sh` line, was not selected). Declaring
   `# fixture-only:` would not have helped: AC-8 pins the not-selected
   line as exactly `  not selected (fixture-only): refresh`. The doctor
   suite reads only its fixture's copy, never the real file, so not being
   selected for it is the true answer. **What RED did:** the AC-5 block
   assembles the path from two parts, `H138_REL=".claude/harness/""procedure.md"`,
   the technique `selftest-needed.test.sh` itself uses for `H136_P`, with a
   comment saying why. `selftest-needed` is then 1213/1213. This is a
   judgment call on a suite this story does not write; the orchestrator
   may prefer to treat it as PO decision 2's stop condition instead.
2. **C-3 amended twice** (in place, with reasons, in the Contract): the
   `ln-swap` line carries the path; `lock_to_dir shell` waits for B's link
   to land (`attempt` after `swap-begin` and the lock a regular file), not
   for the `attempt` line alone, which would race the real `ln` the shim
   runs after logging.
3. **`scripts/run-lock.sh`** (`run_lock_link`) was not looked at (Out of scope).

### Files touched

`.claude/tests/run-queue.test.sh`, `.claude/tests/doctor.test.sh`,
`.claude/tests/procedure.test.sh`, `.claude/tests/_lib.sh` (the one `printf`
in `make_fixture` and three comment lines above it), `.claude/tests/floors.conf`
(three floor lines, one dated paragraph), `.claude/tests/floors.test.sh`
(three table rows), this story (Contract C-3 amendment, Test plan, Handoff,
DV-2 and DV-3 results).

### Declined

- **DV-1** (Owner: GATES) - not run: the fix it removes does not exist in RED.
- **DV-4** (Owner: GATES) - not run: (a) needs doctor's check to exist to
  take it out; (b) needs that check for the fixture line to matter.
- `VERSION` not written (GATES).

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

### R-1 (attest C-2: two equalities with the gate hash, on a fixture that now tracks harness markdown)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-05, upheld: on a hand-built tree the work hash equals the gate hash only while the tree tracks no harness markdown, and one tracked `.claude/harness/*.md` breaks both equalities with no code changed, so the two `attest` assertions are wrong about their fixture and `work_tree_hash` is not.

Reproduction (the adjudicator's, in a copy outside the worktree; nothing the
claimant ran was reused). A new git repository, not a `make_fixture` tree:
`.claude/hooks/lib.sh` and `.claude/harness/*.conf` from `git archive HEAD`
(`8c2d9a9`), plus `lib/adj.rs` (`source`) and `scripts/adj.sh` (`harness`).
Both hashes from the real `gate_tree_hash` and `work_tree_hash` in
`.claude/hooks/lib.sh`, sourced with `set_harness_root` on that tree. The
markdown file is `.claude/harness/adjudication.md`, not the procedure file.

```
classify:
source	lib/adj.rs
harness	scripts/adj.sh
harness	.claude/harness/procedure.md
harness	.claude/harness/adjudication.md
1 no harness markdown, clean:
gate=18dad73d973960f076da02fa4a07fa5409e8a83b work=18dad73d973960f076da02fa4a07fa5409e8a83b
2 + untracked lib/fresh.rs:
gate=18dad73d973960f076da02fa4a07fa5409e8a83b work=05682b4bfc22581a554678891768ffb2c6a7e67b
3 staged lib/fresh.rs:
gate=05682b4bfc22581a554678891768ffb2c6a7e67b work=05682b4bfc22581a554678891768ffb2c6a7e67b
4 + tracked .claude/harness/adjudication.md, clean:
gate=05682b4bfc22581a554678891768ffb2c6a7e67b work=2ab1e06cb6499d15399ea5fa1a2ff967ae64165c
5 that tree + untracked lib/two.rs:
gate=05682b4bfc22581a554678891768ffb2c6a7e67b work=90dabccf5ff3591e7819e53d7759fd23d96ba4a2
6 that tree, lib/two.rs staged:
gate=4efdfb21a3adc1bb8812e767b609c7a10c9fad41 work=90dabccf5ff3591e7819e53d7759fd23d96ba4a2
7 markdown removed from tree and index, clean:
gate=05682b4bfc22581a554678891768ffb2c6a7e67b work=05682b4bfc22581a554678891768ffb2c6a7e67b
```

Rows 1 and 3 are the two assertions' relations and hold without harness
markdown. Rows 4 and 6 are the same two relations with one tracked harness
markdown file, and both fail. Row 7: with the file out of the tree and the
index, the first relation holds again. And what a project fixture tracks, from
`make_project_fixture` in the archived copy:

```
$ git -C "$fixture" ls-files | grep '\.md$'
.claude/harness/procedure.md
docs/notes.md
```

Why the test and not the code:

- The difference between the two hashes is a recorded decision, not a defect:
  HARNESS-084 A-2, stated at `work_gated_stdin` and `work_tree_hash` in
  `.claude/hooks/lib.sh` ("On a tree with no harness markdown and no untracked
  file this IS gate_tree_hash") and pinned by the same suite further down
  ("committed harness markdown is part of the work hash", "control:
  gate_tree_hash does not see committed harness markdown (C-10)"). Making the
  two agree on this fixture would fail those.
- The fixture line is what AC-5 asks for: its precondition compares the
  fixture's procedure file whole, and its control says a fixture that does not
  carry the file fails. Contract C-10 fixes the line and the reasons it is
  written rather than copied.
- The two assertions state their own condition ("no harness markdown", and
  the comment above them: "This fixture tracks none"). This story made that
  false. Contract C-12 listed `attest` among the suites that reach
  `make_fixture` and did not follow it to this block.

What the corrected test asserts: the same two descriptions and the same
expected relation, on a `WFIX` that tracks no harness markdown again. The
procedure file leaves `WFIX`'s tree and index in the block's own setup, in the
commit it already makes, BEFORE `g0` and `w0` are taken, since both are the
baseline of every later assertion in the block. The comment above the first
assertion says the fixture carries one and this block removes it. No other
assertion's description or expected value changes, and `FIX` is untouched.
The rest of this entry is the Test Developer's.

**Test Developer, return to RED (2026-12-05, `test-developer` declared `opus`,
resolved Opus 5.5 `claude-opus-5-5`, no override in the dispatch).**

*Which test, and what was wrong with it.* `.claude/tests/attest.test.sh`, block
C-2, two assertions: "with nothing untracked and no harness markdown, it IS
gate_tree_hash: the same listing" (`ghash WFIX` == `w0`) and "an untracked file
is hashed exactly as gate_tree_hash hashes it once staged" (`ghash WFIX` == `w1`
after `git add`). Both state as their premise that `WFIX` tracks no harness
markdown. This story's `make_fixture` line (AC-5, C-10) makes every project
fixture track `.claude/harness/procedure.md`, which the work hash counts
(HARNESS-084 A-2) and the gate hash does not, so the premise went false and
both equalities failed with `work_tree_hash` correct.

*How it was found.* The full self-test before REVIEW,
`.claude/state/attest-logs/20261205T003049Z.1846.log`:

```
    FAIL with nothing untracked and no harness markdown, it IS gate_tree_hash: the same listing
         expected the hash: 18e9274dea9882243d47f37c350afd43260e2ffd
         actual:            262961bfdddcec998c357a83f2bc1593850d18c9
    FAIL an untracked file is hashed exactly as gate_tree_hash hashes it once staged
         expected the hash: d8d4bb91a6f406d3dfbf4df5ba84fcb89e94395a
         actual:            ac5432853d9865a4078fb971e8a207c18799ded0
```

*What it asserts now.* Unchanged descriptions and expected relations. The
block's setup, between its `git add -A` and the "ignore state" commit it
already made, now runs `git -C "$WFIX" rm -q -- .claude/harness/procedure.md`,
so the file leaves `WFIX`'s tree and index before `g0` and `w0` are taken and
every later assertion in the block keeps a baseline with no harness markdown.
The comment above the first assertion now says the fixture carries one and
this block removes it. Diff: `.claude/tests/attest.test.sh` only (one command
line, two comment lines in the setup, comment reworded above the assertion);
no `scripts/` or `.claude/hooks/` file changed, `_lib.sh` and `FIX` untouched,
no assertion added, floor 226 unchanged.

On the untouched source, through attest:

```
command:  bash scripts/selftest.sh attest
tree:     d88801e80b8c9870d2f9aaa03c9330cdba870af7
status:   ok
exit:     0
duration: 331s
last:     1 harness suite(s) passed.
log:      .claude/state/attest-logs/20261205T044427Z.879.log

attest: 226 passed, 0 failed
assertion floors: all 1 suite(s) met their declared floor (226 assertions executed, 226 declared).
```

*What earns it.* The corrected assertions pass on arrival, so two mutations,
each through `scripts/mutate.sh` against `bash scripts/selftest.sh attest`.

Probe 1, production: the listing shape `_work_hash_blob_listing` feeds to
`git hash-object` (`.claude/hooks/lib.sh` line 1779, `<blob>  <path>`, two
spaces, as `_hash_blob_listing` at line 1465 prints it) is changed to one
space for the work hash only. The expression is line-addressed because the
same text is on line 1465; previewed with `sed` to stdout first, one line
changed. Exactly the two corrected assertions go red, nothing else:

```
$ bash scripts/mutate.sh .claude/hooks/lib.sh '1779s/print blob\[p\] "  " p/print blob[p] " " p/' -- bash scripts/selftest.sh attest
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by 1779s/print blob\[p\] "  " p/print blob[p] " " p/) ===
  1779 -           print blob[p] "  " p
  1779 +           print blob[p] " " p
=== mutate: running bash scripts/selftest.sh attest ===
    FAIL with nothing untracked and no harness markdown, it IS gate_tree_hash: the same listing
         expected the hash: dbf61a6ac78736baab7a9150bd8d26023641a0f1
         actual:            c41e77c0dbe688917d35ab27ab71ea325ea04ac7
    FAIL an untracked file is hashed exactly as gate_tree_hash hashes it once staged
         expected the hash: 06c667506536d6413ec9dbe1db0c00b9886c3077
         actual:            4d951268e631bcc51f485db20614c807b859032d
attest: 224 passed, 2 failed
FAIL attest  did 224 units of work, below the floor of 226 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_hooks_lib.sh.20261205T045046Z.7183.bak) ===
```

Probe 2, the correction itself: delete the new removal line from the test
file. The same two assertions go red with the very hashes of the self-test
failure above, so the removal is what makes them pass and nothing else is:

```
$ bash scripts/mutate.sh .claude/tests/attest.test.sh '/^git -C "\$WFIX" rm -q -- \.claude\/harness\/procedure\.md /d' -- bash scripts/selftest.sh attest
=== mutate: .claude/tests/attest.test.sh (1 line(s) changed by /^git -C "\$WFIX" rm -q -- \.claude\/harness\/procedure\.md /d) ===
  283 - git -C "$WFIX" rm -q -- .claude/harness/procedure.md >/dev/null 2>&1
=== mutate: running bash scripts/selftest.sh attest ===
    FAIL with nothing untracked and no harness markdown, it IS gate_tree_hash: the same listing
         expected the hash: 18e9274dea9882243d47f37c350afd43260e2ffd
         actual:            262961bfdddcec998c357a83f2bc1593850d18c9
    FAIL an untracked file is hashed exactly as gate_tree_hash hashes it once staged
         expected the hash: d8d4bb91a6f406d3dfbf4df5ba84fcb89e94395a
         actual:            ac5432853d9865a4078fb971e8a207c18799ded0
attest: 224 passed, 2 failed
FAIL attest  did 224 units of work, below the floor of 226 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_attest.test.sh.20261205T050110Z.18595.bak) ===
```

```
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

*GREEN.* Expected to be a no-op: no source changed, and the attest run above
is on the untouched source. GREEN's evidence is its own full gate run.

## Diff review

### Round 1 (2026-12-05)

Reviewer: fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. Changed no file in the worktree, started no run there; experiments on a `git archive HEAD` copy outside it.

**What this change does:** `run_queue_link` now looks at the lock path again after `ln` succeeds; a directory there means the one name `ln` made inside it is removed, the temporary record removed, and 2 returned, so the run goes on without the queue and says so. `doctor.sh` reports a tree with no `.claude/harness/procedure.md` as one thing missing; fixtures get a one-line procedure file of their own; a test covers the last procedure marker out of order.

**What was checked**
- Callers of `run_queue_link`: one, `run_queue_acquire`; its `2)` arm unmarks and prints the cannot-use line on a first take and a waiter's poll alike. Return-0, return-1 and second-try paths unchanged.
- `run_queue_release` afterwards is a no-op (temporary-record variable cleared, held flag never set).
- Shell options: `gates.sh`, `selftest.sh`, `doctor.sh` run under `set -uo pipefail`, no `-e`; every variable the new lines read is a positional parameter the function already used.
- Probe (real `run_queue_acquire`, an `ln` wrapper changing the lock path just before the real `ln`, Git Bash): a plain directory → cannot-use line once, empty directory left; a symlink to a directory → cannot-use line once, link left, nothing inside its target; a directory already holding this run's record name → a false "reclaimed" line then the cannot-use line, bystander's file untouched (finding 1).
- Doctor on trees without the file: exit 1 is right. `refresh-harness.sh` already copies `procedure.md` (lines 309, 444), so a consumer gets it in the refresh that brings the new `doctor.sh`; a tree without it cannot run `/advance-story`. No workflow, `gates.sh` or `refresh-harness.sh` runs doctor.
- Doctor's line count unchanged; sigpipe's pins hold.
- The two edited cases (AC-4): only lines added apart from the swap line; no description, expected value or bound changed.
- Floors: run-queue +37, doctor +11, procedure +17, each matching a count of added assertions.
- The split path in `doctor.test.sh` hides nothing: every procedure-file assertion reads the fixture's copy; doctor is still selected when `scripts/doctor.sh` or `_lib.sh` changes; DV-4 (a)/(b) show the assertions fail when the check or fixture line is removed.

**Nice to have**

1. **A false "reclaimed" line when `ln` fails onto a mid-take directory** (`scripts/run-queue.sh:263`). If the lock path becomes a directory mid-take and `ln` then fails (directory not writable, or already holding `run-queue.lock.<pid>`), the function returns 1; the caller prints `run-queue: reclaimed an unreadable queue lock`, cannot remove the directory, then prints the cannot-use line. Nothing was reclaimed. Reproduced. Fix: a case with an `ln` shim that makes the directory and plants that name, then `[ -e "$2" ] && return 1` → `[ -f "$2" ] && return 1`. If skipped: the run still goes on without the queue and leaves the other file alone; one misleading line, in a case needing two unlikely things at once; pre-existing, not made worse. **Route: RED**
2. **"Only that one name is removed" has no test that fails** (`scripts/run-queue.sh:256`; run-queue suite, HARNESS-138 AC-1). The shim always makes an empty directory, so a version emptying the whole directory passes; removing the directory itself is caught. Fix: plant a bystander file in one armed case and assert it survives, earned by one mutation. If skipped: narrow gap; the line as written is correct; no AC claims this clause. **Route: RED**

**Outside this diff, for the backlog:** `run_lock_link` in `scripts/run-lock.sh:65` is a bare `ln "$1" "$2"` whose callers treat 0 as taken; by reading, a `.claude/state/run.lock` that is a directory would be "taken" the same way, record left inside. Not run. Out of scope says report, not change.

Not checked: the full self-test (running), BSD/macOS `ln`.

Verdict: Ship.

**Orchestrator, on the two Nice-to-have findings:** not taken in this story. The verdict is Ship; neither is a criterion of this story; finding 1 is a pre-existing path the story does not make worse. Both, with the `run-lock.sh` observation, are offered to the user as one follow-up story.

### Round 2 (2026-12-05): the R-1 fix

Reviewer: fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override stated. Read-only; no run started. Reviewed `git diff 8c2d9a9 HEAD` (R-1 commit `bfd8495`, gate record `c1d9cc4`): `.claude/tests/attest.test.sh` (one command, comments) and this story.

No findings.
1. **Later assertions on WFIX:** every one compares against `w0`/`g0` (clean, no harness markdown) or `wt` (after the block commits `.claude/agents/role.md` and `CLAUDE.md`); all keep their meaning, and "harness markdown moves it" now starts from a true zero baseline. The later `git add -A` cannot bring the file back (`git rm` removed it from tree and index). `NOGIT` copies only `lib.sh` and `paths.conf`. `FIX` and `F134` are untouched and no assertion on them compares the two hashes.
2. **The swallowed `git rm`:** every way it can fail is loud (the two equalities go red with a hash diff, as R-1's probe 2 shows) or harmless (the fixture stops carrying the file, and the baseline is already right).
3. **Other suites:** `work_tree_hash`/`whash` is called only from `attest`; no other suite compares the two hashes or asserts a fixture's markdown listing (read: `lib.test.sh` 637, 671-684, 1188-1195; `gates.test.sh` 865-877; `shipped-docs.test.sh`). Empirically, the failing full run (`20261205T003049Z.1846.log`) ran all 38 suites with the fixture line and only `attest`'s two C-2 lines failed.
4. **R-1 entry:** adjudication record, reproduction, the original failure, two fenced probes, `mutate.sh --check` clean; descriptions, expected relations and floor 226 unchanged.

Not checked: the `attest` suite was not re-run by the reviewer (the running full self-test covers it).

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-05T05:11:44Z
    commit: bfd8495
    tree:   814a57e9666c6aff4ce92560ea741fc409a452a9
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

**Read at PLANNED** (2026-12-01, main `f4bd784`; nothing was run).
`run_queue_link` checks `[ -e "$2" ] && [ ! -f "$2" ]`, then writes the
record with a `$(date ...)` in it, then runs `ln "$1" "$2"`. After a
successful `ln` it checks nothing. The two cases' swap is the one line
`rm -f "$QL"; mkdir "$QL"`, in the suite's shell, with B alive and polling
at `POLL=1`. `RQ_PATH` and a shim that records what it did are already in
the suite (HARNESS-112's `rm`).

**Why one story.** The production race and the suite's gap are two
behaviours, and they are kept together for three reasons: the same shim
directory reproduces both; both edits are in the one suite, where two
stories would have to run one after the other anyway; and the suite half is
written wholly in RED, so there is still one RED to GREEN cycle with one
production change. If RED finds the two halves pull apart, it says so
before writing the second.

**Why `depends_on: [HARNESS-132]`.** That story rewrites the wait helpers
this story's cases call, raises the floor this story's count starts from,
and its AC-5 requires the two cases named in C-4 to be byte-identical to
main when it merges. This story edits those two cases, so it builds on the
tree HARNESS-132 leaves.

**The id.** HARNESS-138 was checked free on `origin/main`, the remote
branches and the open PR titles by the dispatching session before planning;
the highest existing id was HARNESS-137.

**Not established here.** That every platform's `ln` links into a directory
and exits 0. GNU coreutils (Linux CI, Git Bash) does, which is what the
suite's AC-9 comment records. Where an `ln` behaves otherwise, AC-1 fails
at its precondition or its *Today* line does not reproduce, and RED reports
that rather than adjusting the criterion.

**Planning.** Planned by a `lead-po` dispatch for `/plan-story`, declared
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override
reported.


### Carried in from HARNESS-136 (2026-12-04, user's decision)

Two items HARNESS-136 left open; this story's PLANNED pass decides whether
they stay here or split out, and writes criteria for what stays.

1. **doctor checks for `.claude/harness/procedure.md`** (HARNESS-136 diff
   review round 1, finding 3, its `scripts/doctor.sh` part). Adding the file
   to doctor's harness-file loop makes every doctor and worktree fixture
   exit 1, because `make_fixture` in `.claude/tests/_lib.sh` copies only
   `paths.conf`, `phases.conf` and `models.conf`. So `make_fixture` copies
   the procedure file too (RED), then doctor's loop names it (GREEN).
   Without it, doctor reports a tree with no procedure file as healthy, and
   the gap shows only at the first `/advance-story` (procedure.sh exits 1).
2. **A test for the last marker out of order** (HARNESS-136 diff review
   round 2, finding 4). No R-1 row in `.claude/tests/procedure.test.sh`
   makes `Finish by reporting` the first marker out of order, and
   `h136_move` cannot move the last part (its end is end of file). With
   `scripts/procedure.sh`'s order loop shortened to `i < n`, finish above
   rules prints `--parts rules` as 0 bytes with no reason line. Add that
   reordered file; it passes on arrival, so earn it with the `i < n`
   mutation through `scripts/mutate.sh`; floors move.

### PO decisions, carry-in pass (2026-12-04)

Planned by a `lead-po` dispatch on the PLANNED row, declared `fable`,
resolved Fable 5.2 (`claude-fable-5-2`); no override reported. Main was
`3d5cf80`, release 156, no story active.

1. **Both items stay in this story.** Neither shares code with the queue
   fix, and by `story-authoring`'s sizing rule three behaviours would be
   three stories. They stay because: the user put them here; a split-out
   story would write `floors.conf`, `floors.test.sh` and `VERSION` as this
   one does, so it could never run beside this one, only after it, each
   with its own release and its own full self-test;
   `bash scripts/plan.sh conflicts` has nothing to weigh ("fewer than two
   startable stories"); and the cycle is still one RED and one GREEN, with
   GREEN's work two small edits in two files. The title and branch still
   name only the queue fix and are left alone: the branch name is in the
   frontmatter and a rename buys nothing. What keeps the three apart is
   C-13: separate criteria, separate verifications, a handoff in three
   parts.
2. **When item 1 leaves anyway.** Item 1 changes what every fixture tree
   holds. If the fixture's new file turns a suite red that this story does
   not write (C-12's check, or the full self-test before the PR), RED or
   the orchestrator stops and reports, and the question of splitting item 1
   out goes to the user then. The story does not grow to fix that suite.
3. **The fixture gets a procedure file of its own, not a copy of the real
   one.** This departs from the carried-in note's wording ("`make_fixture`
   copies the procedure file too"); C-10 has the three reasons. The
   deciding one: a fourth `cp "$REPO_ROOT/...` in `_lib.sh` fails
   HARNESS-117 AC-4's existing assertion in `selftest-needed.test.sh`
   ("copies exactly the three confs") and would pull
   `scripts/selftest-needed.sh` and its suite into the story. What the note
   wanted, doctor passing in every fixture once it checks the file, is
   kept.
4. **Item 1's tests go in `.claude/tests/doctor.test.sh`**, which the
   carried-in `touches:` did not name; it is added to `touches:` and to the
   Contract's `**Writes:**` line. `worktree.test.sh` and `lib.test.sh` are
   not written: their floors do not move.
5. **Item 2 is earned by RED** (DV-3). The script exists, so RED can run
   the `i < n` mutation, and a test that passes on arrival is not finished
   until it has. The mechanism was checked at PLANNED on a scratch copy
   (C-11, "Measured at PLANNED"): it does what the note says.
6. **Item 1's defect put back is owned by GATES** (DV-4), in two runs:
   doctor's check removed, and the fixture's line removed.
7. **No `required_gates`.** Every gate in `gates.sh --list` is
   `<unconfigured>`; the self-test suites and their floors judge the story
   (Context).
8. **No epic.** `epic:` is empty and `docs/backlog/epics/` holds none for
   the harness's own stories, so there is no done-when to check this story
   against.

**Brought up to date in this pass.** Context (the two items, the three
suites); the two template lines at the end of the criteria, removed; C-1
(who writes which, and "Not written", which had listed `_lib.sh`); C-2 (the
grep, repeated); C-6 (the floors: HARNESS-132 has merged and `run-queue` is
934, not 932); C-7 (six criteria); the Deferred verifications preamble;
Out of scope (`_lib.sh` is written, one line). "Why one story" above was
written for the queue fix alone and its "one production change" is now two:
`run_queue_link` and doctor's loop.

**A clause checked by reading, not by a test.** AC-4's "every assertion
either case executed before is still executed with the same description
and expected value" has no assertion behind it; the suite's executed count
and the diff review are what check it. It is kept as written. Every other
clause of AC-1 to AC-6 has an assertion or a deferred verification.

**RED verified by the orchestrator** (2026-12-04, tree `36c17cc`). `attest.sh check`
answered `fresh` for all eight suite runs and `gates.sh --fast`; nothing was re-run.
Logs read: run-queue fails exactly AC-1's three and AC-2's three assertions
(`20261204T222605Z.126502.log`); doctor fails exactly AC-5's five
(`20261204T215352Z.83127.log`); the floor misses are those failures. procedure,
selftest-needed, floors, worktree, lib and phase-guard pass. No file under
`scripts/` changed. RED dispatch: `test-developer`, planned `opus`, resolved Opus 5.5
(`claude-opus-5-5`), no override reported.
**The split path in doctor.test.sh** (`".claude/harness/""procedure.md"`): accepted
by the orchestrator, not treated as PO decision 2's stop. That stop is for the
fixture's file turning a suite red; here the cause was the doctor suite naming the
real path, and doctor's cases read only the fixture's copy, so not selecting doctor
for a change to the real file is the true mapping. Put to the user in the RED report.

**GREEN** (2026-12-04, `feature-developer`, planned `opus`, resolved Opus 5.5
`claude-opus-5-5`, no override). Wrote `scripts/run-queue.sh`
(`run_queue_link`: after `ln` returns 0, `[ -d "$2" ]` removes
`"$2/${1##*/}"` silently, removes `"$1"`, clears `RUN_QUEUE_TMP`, returns 2
with no second try; the pre-record check stays; the check's comment and the
header's WHERE paragraph corrected, no message text changed) and
`scripts/doctor.sh` (the loop line only, `procedure.md` added; line count
unchanged, so sigpipe's `:68` and `:140` pins hold - sigpipe 91/91). Nothing in
`scripts/procedure.sh` or any test file.
Return 2 checked against the caller: `run_queue_acquire`'s `2)` arm calls
`run_queue_unmark` (removes `run.queued` and the waiter record) and prints the
cannot-use line, returning before the `starting` printf in the `0)` arm. That
holds on the first take and on a waiter's poll alike; AC-2's assertions pass.
Suites, each through `attest.sh`: run-queue 971/971 (floor 971, 1066s), doctor
184/184, procedure 500/500, sigpipe 91/91, floors 9/9.
Negative controls against the fixed `run_queue_link`, all passing with the
asserted values: AC-1 control `attempt`/`ln-swap` `1 0`, `run-queue:` lines 0,
lock seen as `file <run pid>`, `qsnap` empty; AC-3 control (`lock_to_dir
shell`) an attempt in the gap `yes` (>= 1), `swap-end` `non-zero`, 1 starting
line / 0 cannot-use lines; AC-3 main (`lock_to_dir waiter`) `0 / 0`. The suite
prints no value on a pass, so ">= 1" and "non-zero" are confirmed as the
asserted predicate, not as a raw count.

**DV-1 for GATES: the line and the expression.** The fix is the one line
`      if [ -d "$2" ]; then` in `scripts/run-queue.sh` (line 255, unique in the
file). Removing the fix (the check after `ln` never true):

    bash scripts/mutate.sh scripts/run-queue.sh 's/^      if \[ -d "\$2" \]; then$/      if false; then/' -- bash scripts/selftest.sh run-queue

**GREEN verified by the orchestrator** (2026-12-04). `attest.sh check` answered
`fresh`, `exit: 0` for selftest run-queue (971/971), doctor (184), procedure (500),
sigpipe (91), floors (9) and the full `gates.sh` (log holds `All required gates
passed`); nothing was re-run. The GREEN diff touches only `scripts/run-queue.sh`,
`scripts/doctor.sh` (one line) and this story; no test file. GREEN dispatch:
`feature-developer`, planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), no
override reported.
- GATES (2026-12-05): DV-1 and DV-4 run by the orchestrator and pasted; VERSION 157; full gates run again after the VERSION bump (GREEN's record described the tree before it).

**PO decision 2's stop, met at GATES → REVIEW (2026-12-05).** The full self-test
(`--changed`, every suite because `_lib.sh` changed; 11,525 s; log
`.claude/state/attest-logs/20261205T003049Z.1846.log`) failed 1 of 38: `attest`,
224 of floor 226, C-2's "with nothing untracked and no harness markdown, it IS
gate_tree_hash" and "an untracked file is hashed exactly as gate_tree_hash hashes
it once staged". Cause shown by one mutation: with the `printf` that writes the
fixture's procedure file deleted from `make_fixture`, `attest` is 226 passed,
0 failed (restored, verified). The fixture's `.claude/harness/procedure.md` is
harness markdown, which the work hash counts and the gate hash does not; the
assertion holds only for a fixture with none. C-12's five suites did not include
`attest`. Stopped and put to the user; the story does not grow without them.
- GREEN after R-1 (2026-12-05): a no-op, verified by the orchestrator, no feature-developer dispatched. No file under `scripts/` or `.claude/hooks/` differs from `8c2d9a9`; `attest.sh check -- bash scripts/selftest.sh attest` fresh, exit 0, 226 passed. R-1 dispatches: ADJUDICATE `lead-po` planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); RED `test-developer` planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`); no overrides reported.
- GATES → REVIEW (2026-12-05): full self-test after R-1, checked with `attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, answered `fresh`:

      tree:     d88801e80b8c9870d2f9aaa03c9330cdba870af7
      status:   ok
      exit:     0
      duration: 11601s
      last:     38 harness suite(s) passed.
      log:      .claude/state/attest-logs/20261205T051207Z.28866.log

  Diff review round 2 (fable): Ship, no findings.
- REVIEW → DONE (2026-12-05): merged as #228 (`e84b696`), no review comments. CI timings: `gates` job 2m13s, its "Harness self-test" step 2m03s (38 suites, 9726 assertions executed, floor 9660), no `timeout-minutes` set on the job, so nothing near a limit; `boundaries` 5s. https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47582641074
