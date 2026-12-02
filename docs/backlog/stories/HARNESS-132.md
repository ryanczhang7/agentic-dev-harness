---
id: HARNESS-132
title: The run-queue suite waits without a process per poll
slug: the-run-queue-suite-waits-without-a-proc
epic: 
type: chore
status: done
phase: DONE
branch: story/HARNESS-132-the-run-queue-suite-waits-without-a-proc
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/tests/run-queue.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

`.claude/tests/run-queue.test.sh` is the longest suite in the self-test:
95.9 s of the 438 s CI step, and 2,205 s in one profiled local run on a
loaded Windows host. It starts real `gates.sh` and `selftest.sh` runs in
fixture trees and waits for them to queue, hold and finish. The audit
`docs/wiki/audits/runtime-cut-2026-11-25.md` (finding **ST-7**, decision 9)
points at the suite's own waiting and resetting, not at what it tests:

- `new_case` (`:427-435` at main `d495ae7`) resets the queue directory and
  six fixture trees with a separate `rm` or `mkdir` for each piece;
- `wait_bounded` (`:367-381`) waits for a child by polling `kill -0` and
  starting a `sleep 0.2` each time;
- `wait_until` (`:353-361`) polls a predicate, and the predicate
  `is_queued` starts an `awk` on every poll;
- every fixture run is told to poll the queue once a second (`POLL=1`,
  `:89`), where `scripts/run-queue.sh` passes the value straight to `sleep`
  and takes a fraction.

**The decision is settled; the numbers are not.** Read from the source at
PLANNED, not from the profile: `new_case` runs 2 programs plus 3 per tree,
20 with all six trees set, and the suite calls it about fifty times, so
about a thousand programs per run are resets; `wait_bounded` is called
about fifty times and `wait_until` about forty. The audit's "the poll loops took 1,441 s" is time spent
inside those loops, most of which is the fixture run being waited for, so
it is not a saving this story claims. What a process costs on the loaded
host was measured by the audit at 160 to 250 ms; on CI it is a few
milliseconds. **So the criteria are process counts, and the wall time is
recorded, not promised** (Deferred verifications DV-5).

**The suite is timing-sensitive, and that is the risk.** It asserts that a
waiter "has not started" over a stated interval, and that a signalled run
"exits within" a bound. On a loaded host today's bounds are longer than
they look, because each poll costs a process start. Removing those
processes would quietly shorten every bound on exactly the host where the
suite is slowest. The Contract says how each margin is kept (C-5).

No assertion is deleted, skipped or loosened; no case changes what it
asserts; no fixed sleep and no stated bound changes its number.

**The gate that judges it.** Every gate is unconfigured in this repository.
The artifact is the `run-queue` suite itself, under its floor in
`.claude/tests/floors.conf`. CI runs it in the full self-test on the PR.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->


Every criterion is about a helper of `.claude/tests/run-queue.test.sh`,
exercised by that suite on itself, in a block that runs before the first
queue case. "The count" is the number of external processes in a `bash -x`
trace of the call, as `trace_externals` in `.claude/tests/_lib.sh` counts
them (builtins and the suite's own functions are not processes).

- **AC-1 (a case reset costs two processes)** — Given the suite's six
  fixture trees set, and a planted file in the queue directory, in the
  shared marker directory, in each tree's `m/k` and as each tree's
  `.claude/state/run.lock`, `run.lock.1` and `run.queued`, when `new_case`
  is called, then the count is exactly 2 (one `rm`, one `mkdir`); the queue
  directory and the shared marker directory exist and are empty; each
  tree's `m/k` exists and is empty; no tree has a `run.lock`, a
  `run.lock.*` or a `run.queued`; and the queue environment is
  `rq_defaults`'.
  *Control:* the planted files make a `new_case` that does nothing fail the
  state half. Today the count is 20.

- **AC-2 (asking whether a run has queued costs no process)** — Given a
  file with no line beginning `run-queue: queued: `, when `wait_until 1
  is_queued <file>` is called, then it returns 1 and the trace holds at
  least 4 `sleep` and no other external process (today it also holds an
  `awk` for every poll, five or more). Given a file whose second line
  begins `run-queue: queued: `, then it returns 0 and the count is 0. Given
  a file that does not exist, then it returns 1.
  *Control:* the first and second files differ in that one line, so an
  `is_queued` that always answers the same fails one of them.

- **AC-3 (waiting for a child does not cost a process per poll)** — Given a
  child that exits 7 after about 1 second and another that exits 7 after
  about 3 seconds, when `wait_bounded <pid> 30` is called on each, then
  each sets `WRC` to 7 and `WTO` to `no`, the two counts are equal, and
  each is at most 3.
  *Control:* today the count grows with the wait, about five `sleep` a
  second on an idle host, so the two counts differ.

- **AC-4 (a timeout still releases, terminates, then kills)** — Given a
  child that would run 20 seconds, when `wait_bounded <pid> 1` is called,
  then `WTO` is `yes`, `WRC` is 143, and every tree's `m/k/release` exists
  (`release_all` ran). Given a child that ignores TERM, then `WTO` is `yes`
  and `WRC` is 137 once the grace has passed. In both, after the call
  returns, `jobs -pr` lists no process that was not listed before it.
  *Control:* AC-3's children, under a bound they do not reach, report `no`;
  so a helper that always reports `yes`, or never does, fails one of the
  two criteria.

- **AC-5 (every case still asserts what it asserted)** — Given the suite
  after this story, then every assertion it executed on main is still
  executed with the same description, needle and expected value; its
  executed count is today's plus this story's new ones (901 is today's
  floor); and outside the four helpers, `cleanup`'s guard, the `POLL` line, the new block and
  comments, the file is byte-identical to main.
  *Control:* the floor is raised to the new count, so an assertion that
  stopped executing is a count below the floor.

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

**Writes:** `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason. The acceptance
criteria are not amendable this way. No function changes its arguments
except `wait_bounded`, which gains an optional third (C-3); its callers
are all in this suite and pass two.

**C-1. Who writes which, and in what order.** Every path above classifies
as `harness`, and the change is to a suite's own helpers, so the
test-developer writes it, in RED, in this order:

1. the new block (AC-1 to AC-4), run against the unchanged helpers and
   **watched to fail** where it should: AC-1's count (20), AC-2's `awk`
   per poll, AC-3's equality. AC-4 and the return values pass on the old
   helpers; Deferred verifications says what earns them. The output goes in
   the handoff;
2. the four helpers and `POLL` (C-2 to C-4), and the margin (C-5);
3. the whole suite again, passing, at its new count; then the floor and
   the hand-copied floor table (in `selftest.test.sh` today; in
   `floors.test.sh` if HARNESS-131 has merged).

GREEN is a verified no-op (the handoff says so, with the passing run);
GATES writes `VERSION`. **Not written: `scripts/run-queue.sh`,
`scripts/run-lock.sh`, `scripts/run-status.sh`, `scripts/gates.sh`,
`scripts/selftest.sh`, `.claude/tests/_lib.sh`.** If a helper cannot be
made cheaper without one of those changing, that is a finding to report.

**C-2. `new_case`.** One `rm -rf` naming everything it removes today (the
queue directory, the shared marker directory, each set tree's `m/k`, and
each set tree's `.claude/state/run.lock*` and `run.queued`), then one
`mkdir -p` naming everything it creates today, then `rq_defaults`. An unset
tree is skipped as today. The glob `run.lock*` is expanded by the shell
before `rm` runs; unmatched, it is passed as written and `rm -f` ignores
it, as today.

**C-3. `wait_bounded <pid> <seconds> [grace]`.** The child is waited for
with the `wait` builtin, so the call returns when the child ends and starts
no process per poll. A watchdog, a background subshell started by the
call, enforces the bound: when the bound passes it records that it did
(a file in the suite's scratch directory, so the answer does not depend on
a race between two exit statuses), calls `release_all`, sends TERM, and
after `grace` seconds (default 10, today's `50 x 0.2`) sends KILL. When the
child ends first, the call kills the watchdog and whatever it is sleeping
in, and waits for it, so nothing it started outlives the call. `WRC` is the
child's status; `WTO` is `yes` exactly when the watchdog recorded that the
bound passed. The optional `grace` exists so AC-4's second case does not
cost ten seconds; no existing caller passes it.

*Amended in RED (2026-12-01, test-developer):* the grace is stretched by
`WAIT_STRETCH` too, as the bound is, because today's grace is `50 x 0.2`
polls each costing a process start, and C-5 sentence 3 applies to it as
much as to the bound. The record file is `$W/wb.<child pid>`, read after the
watchdog has been reaped and removed when present (an `rm` only on the
timeout path), so no stale file can answer for a later child. The watchdog's
stdin and stdout are `/dev/null`; its stderr is inherited, so its `sleep` is
in a trace of the call and counts (AC-3 measures 1 for each child).

*Amended in RED (2026-12-01, test-developer, diff review round 1, finding 1 / R-1):* each of the watchdog's three stops repeats `kill` on its sleep until the sleep is gone (`while kill "$s" 2>/dev/null; do :; done`, a builtin, so AC-3's count stays 1), because on Windows a single `kill` sent just after `&` can be lost and the orphaned sleep then held any `$( ... 2>&1)` capture of the suite for its whole bound; a new assertion in the HARNESS-132 block pins it.

**C-4. `wait_until` and `is_queued`, and `POLL`.**

- `wait_until` keeps its arithmetic (five polls a stated second, a `sleep
  0.2` between polls) and its return values.
- `is_queued <file>` reads the file with the `read` builtin and answers 0
  at the first line that begins `run-queue: queued: `. Same answer as
  `count_re '^run-queue: queued: ' <file>` being above 0, including for a
  missing file (1) and a line ending in CR. `count_re` itself is untouched;
  every assertion that uses it still does.
- `POLL=0.2`. Before changing it, RED lists every assertion whose expected
  value could depend on how many times a waiter polled (the heartbeat
  lines, `qsnap`, anything counting `run-queue.lock.<pid>` records) and
  shows each is indifferent: read at PLANNED, the heartbeat assertion is
  "at least one" (`:516`), and comparisons made while a waiter is alive
  already use `qlock`, not `qsnap`, for the reason its comment gives
  (`:324-327`). An assertion that does depend on the poll count keeps
  `POLL=1` for its own case; the assertion is not changed.

*Amended in RED (2026-12-01, test-developer): `POLL` stays `1`.* The listing
found two assertions that are not poll-indifferent: the "queue lock a
directory" preconditions of HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c)
(`rm -f "$QL"; mkdir "$QL"` while B waits, then "B prints the cannot-use
line once"). They race B's poll against the gap between the case's `rm`
and its `mkdir`, in two shapes. (a) B's poll links a fresh lock in the gap,
so the case's `mkdir` fails: the step-1 run, at `POLL=1` on the unchanged
helpers, printed `mkdir: cannot create directory '/tmp/tmp.VvCOSWono7/q/run-queue.lock': File exists`
just before the HARNESS-120 failure. (b) `scripts/run-queue.sh`'s
`run_queue_link` checks that the lock is not a directory BEFORE writing the
record (a `date` process) and linking it, so a poll that checks in the gap
then links its record INTO the new directory, takes the queue and prints
`starting`, not `cannot use`: reproduced in isolation at `POLL=0.2` (B's
stderr ends `run-queue: starting scripts/gates.sh after waiting 0m01s.` and
the lock directory is left non-empty). Both cases failed in the step-1 run
and in a run at `POLL=0.2`, and HARNESS-125 recorded one of them failing
under load, so the race is on main. Keeping
`POLL=1` "for its own case" would edit two cases outside the four helpers,
which AC-5's byte-identity forbids; and a faster poll makes the race
likelier on CI, where the poll period, not process cost, sets the rate.
`POLL` was never a criterion (Notes: the criteria claim no saving from it),
so the least change that keeps every criterion is not to make it. The race
itself is in a file this story does not write; it is a finding for the
orchestrator.

**C-5. How each margin is kept.** Three rules, each because of the loaded
host.

1. *No fixed sleep changes.* Every `sleep N` in a case (`:480`, `:539`,
   `:619`, `:673`, `:927`, `:994`: 3.5, 2, 2.5, 2.5, 3.5, 3.5 seconds)
   keeps its number. Each stands for "at least two poll intervals after it
   queued", and `:480` also for AC-3's three seconds of heartbeat.
   With a 0.2 s poll the same wall time covers more poll attempts than
   before, so every "has not started" assertion is harder to pass by
   accident, not easier.
2. *No stated bound changes*, in any `wait_until` or `wait_bounded` call.
3. *Up to the cap of 4.0 (R-3), no wait gives up sooner than it does today on the same host.* Today a
   bound of N seconds is N x 5 polls, and each poll costs 0.2 s plus one or
   two process starts, so on the loaded host the real bound is two to three
   times N, and cases that pass there may be relying on it. A watchdog that
   sleeps exactly N would take that away. So the suite measures the stretch
   once, at its start: it times five polls of the OLD loop shape (an `awk`
   one-liner and a `sleep 0.2`, the costlier of the two shapes) and takes
   `WAIT_STRETCH` as that time over one second, never below 1. The watchdog
   sleeps `seconds x WAIT_STRETCH`. `wait_until` gives up only when its
   polls are spent AND `seconds x WAIT_STRETCH` have passed by `$SECONDS`.
   On an idle host the stretch is about 1.2, which is what `is_queued`
   waits effectively get today and about a tenth more than `wait_bounded`
   gets; on the loaded host it is today's two to three. No assertion reads
   `WAIT_STRETCH`. The measurement costs about one second per suite run.

If RED finds a simpler rule that also satisfies sentence 3's first line, it
amends this block and says why.

*Amended in RED (2026-12-01, test-developer), how rule 3 is built:* the
measurement sits immediately above `wait_until`, at top level, and prints one
line, `  WAIT_STRETCH <n.n>`, so DV-4 can read it off the log. It is held in
tenths (`WAIT_STRETCH10`, `ceil(elapsed_us / 100000)`, floor 10) so no wait
needs a process to multiply by it; elapsed comes from `$EPOCHREALTIME`, and
on a bash without it (3.2) from `$SECONDS`, whole seconds, which can only err
long. `wait_until`'s condition is `SECONDS - t0 > ceil(seconds x stretch)`,
strictly greater because `$SECONDS` ticks whole seconds and `>=` could give
up up to one second early. Measured: 2.8 and 3.7 on this host under load,
1.4 on a quieter moment.

*Amended in RED (2026-12-01, test-developer, diff review round 1, findings 2 and 3 / R-2, R-3):* the `$SECONDS` fallback is `(SECONDS - _ws_s0 + 1) * 10`, because a whole-second difference can be almost one second under the real time, so without the added second it could err short (the sentence above, "can only err long", was wrong for the fallback); and `WAIT_STRETCH10` is capped at 40 (stretch 4.0), above the two to three this rule protects, so one stall in the measured second cannot multiply every bound of a failing run.

**C-6. The new block.** One `describe`, for HARNESS-132, after the trees
and helpers are defined and before the first queue case. Counts come from a
trace taken in a subshell that also starts the child, so `wait` is waiting
for its own child: the child is started, then `set -x`, the call, `set +x`,
and `WRC` / `WTO` written to a file the suite reads. `trace_externals
<trace> <this suite> <_lib.sh>` gives the count. AC-1's state half is a
second, untraced call in the suite's own shell, since a subshell's
`rq_defaults` is lost. The block leaves every tree as `new_case` leaves it.

**C-7. Oracle partition.** Settled, read out: 2 and 20 (AC-1), "no
process but `sleep`" (AC-2), the statuses 7, 143 and 137. Mechanical: everything else in AC-1 to
AC-5. Nothing is oracle-free. The suite's CI time is not a criterion; it is
recorded (DV-5).

**C-8. Baselines.** CI, the self-test step of a recent PR at release 142:
`run-queue` 95.9 s of 438 s. Local, one profiled run on the loaded Windows
host: 2,205 s, of which 1,472 `rm` calls took 254 s. Source, main
`d495ae7`: about fifty call sites each of `new_case` and `wait_bounded`
(54 lines name each, definition and comments included) and about forty of
`wait_until`; `wait_bounded` bounds of 60 (20 calls), 10, 15 and 120;
`wait_until` bounds of 60 (25), 5 (13) and 30 (5).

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

The budget is `rules.md`, "Mutation work per story": one "defect put back",
and one mutation for each group of assertions that passes on arrival (AC-2's
answers and AC-4's statuses hold on the old helpers too). Two entries more
than that, with the reason: this suite is timing-sensitive on the host it
is slowest on, so its margin is shown by running it under load, and its
saving is a wall time that only CI can state. The mutations run through
`bash scripts/mutate.sh .claude/tests/run-queue.test.sh '<expression>' --
bash scripts/selftest.sh run-queue`; GATES picks each expression against
the real line and pastes the expression, the failing assertions, the
summary line and the restore line.

- **DV-1 (defect put back: a process per tree).** With one line added to
  `new_case` that runs `rm -f` once per tree, as it did, AC-1's count
  **must** be 8 and its assertion fail; its state assertions and every
  queue case still pass. RED cannot run it against the new helper before
  writing it. **Owner: GATES.**

  Result (GATES, 2026-12-01, 541 s): AC-1's count fails reading 8, and it is
  the only failure, so the state assertions and every queue case passed.

  ```
  $ bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's|^    m+=("$t/m/k")$|&; rm -f "$t/.claude/state/run.queued"|' -- bash scripts/selftest.sh run-queue
  === mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s|^    m+=("$t/m/k")$|&; rm -f "$t/.claude/state/run.queued"|) ===
    470 -     m+=("$t/m/k")
    470 +     m+=("$t/m/k"); rm -f "$t/.claude/state/run.queued"
    WAIT_STRETCH 1.6
      FAIL HARNESS-132 AC-1: new_case with six trees set starts exactly two processes, one rm and one mkdir
           expected: 2 rm=1 mkdir=1
           actual:   8 rm=7 mkdir=1
        the trace counted: 7 rm 1 mkdir 8 TOTAL
  run-queue: 931 passed, 1 failed
  === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_run-queue.test.sh.20261201T063440Z.839754.bak) ===
    470:     m+=("$t/m/k")
  ```

- **DV-2 (AC-2: the answer).** With the prefix `is_queued` looks for
  changed by one character, AC-2's "returns 0 for a file holding a queued
  line" **must** fail. Queue cases that wait on `is_queued` will fail with
  it; the entry is earned by the AC-2 line. **Owner: GATES.**

  Result (GATES, 2026-12-01, 2,929 s): AC-2's queued-line answer fails (1,
  not 0), and so does its "starts no process" (10, one `sleep` per poll of a
  wait that never ends early). The other 41 failures are all HARNESS-121
  AC-1 and AC-2 cases, which wait on `is_queued` (counts by case below).

  ```
  $ bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's|"run-queue: queued: "\*) return 0|"run-queue: queuedX: "*) return 0|' -- bash scripts/selftest.sh run-queue
  === mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s|"run-queue: queued: "\*) return 0|"run-queue: queuedX: "*) return 0|) ===
    384 -     case "$l" in "run-queue: queued: "*) return 0 ;; esac
    384 +     case "$l" in "run-queue: queuedX: "*) return 0 ;; esac
    WAIT_STRETCH 1.5
      FAIL HARNESS-132 AC-2: wait_until 1 is_queued over a file whose second line is a queued line returns 0
           expected: 0
           actual:   1
      FAIL HARNESS-132 AC-2: and starts no process
           expected: 0
           actual:   10
  failures by case (grep 'FAIL HARNESS' | uniq -c):
        2 HARNESS-132 AC-2
        3 HARNESS-121 AC-1
        7 HARNESS-121 AC-1 --all in A (the holder)
        9 HARNESS-121 AC-1 --all in B (the first waiter)
        9 HARNESS-121 AC-1 --all in C (the second waiter)
        6 HARNESS-121 AC-1 --all in D (nothing runs there)
        2 HARNESS-121 AC-2
        5 HARNESS-121 AC-2 --all in D, one waiter through
  run-queue: 889 passed, 43 failed
  === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_run-queue.test.sh.20261201T064347Z.856040.bak) ===
    384:     case "$l" in "run-queue: queued: "*) return 0 ;; esac
  ```

- **DV-3 (AC-4: the watchdog acts).** With the watchdog's TERM removed,
  AC-4's first case **must** fail on `WRC` (the child runs its own 20
  seconds and exits 0 or is killed, not 143). **Owner: GATES.**

  Result (GATES, 2026-12-01, 337 s): AC-4's first case fails on `WRC`,
  reading 137 (the watchdog's KILL after the grace), and it is the only
  failure.

  ```
  $ bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's|^    kill -TERM "$c" 2>/dev/null$|    :|' -- bash scripts/selftest.sh run-queue
  === mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s|^    kill -TERM "$c" 2>/dev/null$|    :|) ===
    409 -     kill -TERM "$c" 2>/dev/null
    409 +     :
    WAIT_STRETCH 1.3
      FAIL HARNESS-132 AC-4: a child that would run 20 s, under a 1 s bound: WTO yes, WRC 143
           expected: yes 143
           actual:   yes 137
  run-queue: 931 passed, 1 failed
  === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_run-queue.test.sh.20261201T073245Z.925808.bak) ===
    409:     kill -TERM "$c" 2>/dev/null
  ```

- **DV-4 (the margin, under load).** `bash scripts/selftest.sh run-queue`
  twice on the loaded host: once alone, once while `bash
  scripts/selftest.sh boundaries` runs beside it. Both **must** end `0
  failed` at the new count. Paste both summary lines, both wall times and
  the `WAIT_STRETCH` each run measured. A failure here that does not
  reproduce on CI is a margin C-5 did not keep: back to RED, with the
  failing assertion named. **Owner: GATES.**

  **Result (GATES, 2026-12-01).** Method changed by the orchestrator: a second `selftest.sh` in the same worktree is refused by the per-worktree run lock (`run-lock: refusing to start scripts/selftest.sh boundaries: another harness run holds this worktree's lock.`), so the load ran from the main checkout, which has its own lock: `bash scripts/selftest.sh boundaries` there, started 5 s before `run-queue` here and still running when `run-queue` finished. Two unloaded runs by the GATES `feature-developer` and the loaded run by the orchestrator:

  ```
  alone 1:  run-queue: 932 passed, 0 failed   WAIT_STRETCH 1.3   335 s   rc 0
  alone 2:  run-queue: 932 passed, 0 failed   WAIT_STRETCH 1.4   360 s   rc 0   (the in-worktree "loaded" attempt; boundaries was refused, so this ran alone)
  loaded:   run-queue: 932 passed, 0 failed   WAIT_STRETCH 1.7   383 s   rc 0
            beside it, in the main checkout: boundaries: 751 passed, 0 failed   1194 s   rc 0
  ```

  Every run passed at the new count. The loaded run measured a higher stretch (1.7), the margin C-5 widens for. Against the 2,205 s profile of C-8 (a different load), DV-5 owns the comparable number.

- **DV-5 (the saving, measured where it is stable).** From the PR's CI
  self-test log, the `run-queue` suite's time, beside the 95.9 s baseline
  of Contract C-8, written in `## Notes`; and the local wall time of DV-4's
  first run beside the 2,205 s profile. No number is promised. If the CI
  time did not fall, say so; the process counts of AC-1 to AC-3 are the
  criteria. **Owner: REVIEW.**

  **Result (REVIEW, 2026-12-02).** The CI log does not print a per-suite time, and suites' output is flushed together at the end of the step, so `run-queue`'s own CI time cannot be read from it. What can be read, one sample each:

  ```
  PR 222 (release 151, main helpers)  Harness self-test step  03:04:32 -> 03:06:52   140 s
  PR 223 (this story, final push)     Harness self-test step  06:15:24 -> 06:18:17   173 s   run-queue: 934 passed, 0 failed, WAIT_STRETCH 1.1
  ```

  The CI step did not fall; on these two samples it rose 33 s, within what one sample each cannot separate from runner variance, and the new block adds about 28 s of its own fixed waits (AC-3's 1 s and 3 s children, AC-4's 1 s bound and grace, R-1's ten calls) plus the one-second stretch measurement. Locally, the final runs on the loaded Windows host took 335 s, 360 s and 383 s (DV-4, quiet to loaded) and 794 s to 6,000+ s under heavier load, against the 2,205 s profile of C-8 and 3,120 s for the old helpers on 2026-12-01; host load varied between every run, so no local number is a measured saving either. The criteria are the process counts of AC-1 to AC-3, which hold (2, 0 per poll, equal and at most 1).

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

- **AM-1 (AC-5).** AC-5's third clause said "outside the four helpers, the `POLL` line, the new block and comments, the file is byte-identical to main". It now says "outside the four helpers, `cleanup`'s guard, the `POLL` line, the new block and comments, the file is byte-identical to main". Why: PR 223's ubuntu CI run (46715633635) ended `run-queue: 366 passed, 567 failed` because the suite's `cleanup` EXIT trap ran in a forked child of the suite's shell (most likely `wait_bounded`'s watchdog, TERMed before it reset the inherited trap) and deleted every fixture mid-suite (R-5). The remedy is a guard in `cleanup` so only the suite's own shell runs it, and `cleanup` is not one of the four helpers. What every case asserts is unchanged, which is AC-5's purpose. Approved by the user, 2026-12-01 ("Yes, amend AC-5").
- **Adjudicated AM-1:** `fable` (resolved claude-fable-5-2), 2026-12-01, the ADJUDICATE dispatch on the PR 223 CI failure (run 46715633635) read the log independently, found `cleanup` removing `$W` and tree A inside the first AC-7 `wait_bounded` while all 933 assertions still executed, upheld the guard in `cleanup`, and named the AC-5 amendment as the condition

## Suppressions

<!-- One line per suppression this story's GREEN or GATES deliberately added:
     the path, the rule id in brackets, `approved by <who>`, and why that line
     and not a fix. check-boundaries.sh refuses any lint, type, coverage or
     mutation suppression a GREEN or GATES commit adds to source or config
     unless one line here names it. Omit the section if unused. -->

## Model guidance

Planned by `bash scripts/plan.sh write HARNESS-132` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of five (HARNESS-128 to 132).
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- GATES, `feature-developer` (deferred verifications DV-1..DV-3 and the unloaded DV-4 runs): planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- GATES, `feature-developer` (full `gates.sh`): planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override reported.
- RED return (R-1..R-3), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- GATES after round 1, `feature-developer` (full `gates.sh`): planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override reported.
- Self-test before REVIEW, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- Re-check after R-4, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- ADJUDICATE R-5 / AM-1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override reported.
- RED return (R-5), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- DIFF-REVIEW round 3, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-02; no override reported.
- GATES after R-5, `feature-developer` (gates and scanner suites): planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **The module under test.** `scripts/run-queue.sh`, `run-lock.sh` and
  `run-status.sh` are not edited; the default poll (5 s) and heartbeat
  (60 s) of a real run do not change.
- **What any case asserts.** No case is added to the queue behaviour, none
  is removed, none is merged with another, and no fixed sleep or stated
  bound changes its number.
- **The fixture's own hold loop** (`m/work.sh`, `:146`, a `sleep 0.2` per
  poll while a run is held). It runs inside the fixture run, not in the
  suite's shell, and is bounded at 600 polls. Left as it is.
- **Fewer fixture runs, shared fixtures, or running cases side by side.**
  Each is a change to what the suite does, not to how it waits.
- **Running the CI self-test four suites at a time, or longest first**
  (audit ST-1, ST-2). Another story.
- **`.claude/tests/_lib.sh`.** A helper worth sharing stays in this suite
  for now: editing `_lib.sh` selects every suite.
- **A wall-time criterion.** The time is recorded (DV-5), not asserted.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One new `describe` in `.claude/tests/run-queue.test.sh`, "HARNESS-132  the
suite's own helpers: ...", placed after `PLANT_STARTED` and before the solo
runs, so it runs before the first queue case with all six trees set. Level:
the suite testing its own helpers, in its own shell. Counts are read from a
`bash -x` trace of one call, taken in a subshell, through `trace_externals`
(`_lib.sh`) naming this suite and `_lib.sh` as the function sources. 28
assertions, all unconditional:

- AC-1 (12): precondition, six trees set; the traced `new_case` count is
  `2 rm=1 mkdir=1`; control premise, all 26 planted files present before the
  untraced call; queue directory and marker directory `empty`; per tree (x6)
  `m/k` empty, no `run.lock`/`run.lock.*`, no `run.queued`; the queue
  environment equals `rq_defaults`' after being set to non-defaults.
- AC-2 (6): control, the two files differ only in line 2 (`xrun-queue:
  queued: ...` against `run-queue: queued: ...`, both ending in CR); no
  queued line returns 1 with `sleep >= 4, others 0`; queued line returns 0
  with count 0; missing file returns 1.
- AC-3 (5): children exiting 7 after 1 s and 3 s, bound 30: `7 no` each;
  counts equal; each at most 3.
- AC-4 (5): `sleep 20` under bound 1: `yes 143`; every tree's
  `m/k/release` exists; no new `jobs -pr` entry. A TERM-ignoring child under
  bound 1, grace 1: `yes 137`; no new `jobs -pr` entry.
- AC-5: the floor 904 -> 932 (`floors.conf`, `floors.test.sh`); the diff
  against main `f4bd784` touches only the four helpers, the stretch
  measurement above `wait_until`, the new block and comments (hunks listed in
  the handoff).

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

Written by the `test-developer` (RED, 2026-12-01; dispatched on `opus`,
resolved Opus 5.5, `claude-opus-5-5`, no override reported). This is a
chore whose whole change lives in a harness test file, so RED wrote the
helpers too (C-1). **GREEN is a verified no-op**: there is no production code
to write, and the final run below passes on the tree RED leaves.

**Commands** (every one through `attest.sh`, the last record of each on the
final tree `b3d259b7fd2acd7cfec01147c9692384e8300600`):

    bash scripts/attest.sh -- bash scripts/selftest.sh run-queue
    bash scripts/attest.sh -- bash scripts/selftest.sh floors
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

**Step 1: the new block against the unchanged helpers** (`POLL=1`, the four
helpers as on main). Record: `last: 1 of 1 harness suite(s) FAILED.`, exit 1,
3120 s, log `.claude/state/attest-logs/20261201T044056Z.727341.log`. Verbatim:

```
  HARNESS-132  the suite's own helpers: a reset costs two processes, a wait costs none per poll
    FAIL HARNESS-132 AC-1: new_case with six trees set starts exactly two processes, one rm and one mkdir
         expected: 2 rm=1 mkdir=1
         actual:   20 rm=13 mkdir=7
      the trace counted: 13 rm 7 mkdir 20 TOTAL 
    FAIL HARNESS-132 AC-2: and its trace holds at least 4 sleep and no other external process
         expected: sleep>=4 yes, others 0
         actual:   sleep>=4 yes, others 5
    FAIL HARNESS-132 AC-2: and starts no process
         expected: 0
         actual:   1
    FAIL HARNESS-132 AC-3: waiting 3 s starts as many processes as waiting 1 s
         expected: 5
         actual:   12
    FAIL HARNESS-132 AC-3: waiting 1 s starts at most 3 processes
         expected: yes
         actual:   no (5: 5 sleep 5 TOTAL )
    FAIL HARNESS-132 AC-3: waiting 3 s starts at most 3 processes
         expected: yes
         actual:   no (12: 12 sleep 12 TOTAL )
...
mkdir: cannot create directory '/tmp/tmp.VvCOSWono7/q/run-queue.lock': File exists
    FAIL HARNESS-120 C-1 R-1: precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
         expected: 1 yes
         actual:   0 yes
...
    FAIL HARNESS-121 AC-4 (c): precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
         expected: 1 yes
         actual:   0 yes

run-queue: 924 passed, 8 failed
```

The right failures: AC-1's count is the 20 the story read out at PLANNED;
AC-2's `others 5` is one `awk` per poll, and its second file's 1 is the one
`awk` of a poll that answers at once; AC-3's counts grow with the wait (5
against 12). AC-1's state half, AC-2's return values and AC-4 pass on the old
helpers, as C-1 expected (DV-2, DV-3 earn them). 932 executed = main's 904 +
28. The last two failures are not this block's: see "Discovered" below.

**Final run** (the four helpers rewritten, `POLL` unchanged): record
`last: 1 harness suite(s) passed.`, status ok, exit 0, 547 s, log
`.claude/state/attest-logs/20261201T060147Z.812224.log`:

```
  WAIT_STRETCH 1.5
run-queue: 932 passed, 0 failed
assertion floors: all 1 suite(s) met their declared floor (932 assertions executed, 932 declared).
```

A run on the tree before the last comment edit also passed 932/0 (448 s,
`WAIT_STRETCH 1.5`, log `.claude/state/attest-logs/20261201T055349Z.797112.log`,
void only because I edited `floors.conf`'s comment during it). `floors`:
`last: 1 harness suite(s) passed.`, `floors: 9 passed, 0 failed`, log
`.claude/state/attest-logs/20261201T060133Z.811680.log`. `gates.sh --fast`:
`last: All required gates passed (0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261201T060143Z.812101.log` - every gate is
unconfigured here, so it judges nothing; the `run-queue` suite is the gate.

**New executed count: 932** (floor raised 904 -> 932 in `floors.conf` line 68
with a dated comment at the end of the file, and in `floors.test.sh` line 170).

**Files touched:** `.claude/tests/run-queue.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, this story.
Not touched: every file C-1 lists as not written, and `VERSION` (GATES).

**AC-5, the diff against main `f4bd784`** (`git diff -U0 f4bd784 --
.claude/tests/run-queue.test.sh`, hunk headers):

```
@@ -350 +350,19 @@ leftovers() {
@@ -352 +370 @@ wait_until() {
@@ -354 +372 @@ wait_until() {
@@ -360 +378,10 @@ is_started()        { [ -e "$1/m/k/started" ]; }
@@ -363,3 +390,7 @@ started_or_queued() { is_started "$1" || is_queued "$2"; }
@@ -368,13 +399,19 @@ wait_bounded() {
@@ -427,3 +464,3 @@ hold_run() {
@@ -432,2 +469,2 @@ new_case() {
@@ -434,0 +472 @@ new_case() {
@@ -459,0 +498,134 @@ PLANT_STARTED="2026-01-02T03:04:05Z"
```

That is: `wait_until`'s comment and body, with the `WAIT_STRETCH`
measurement inserted directly above it (C-5 as amended); `is_queued`;
`wait_bounded`'s comment and body; `new_case`; the new block. No `-` line
outside those helpers. The `POLL` line is unchanged (C-4 as amended).

**One line per test** (all in the HARNESS-132 block):

| Assertion | AC |
|---|---|
| precondition: all six fixture trees are set | AC-1 |
| new_case with six trees set starts exactly two processes, one rm and one mkdir (`2 rm=1 mkdir=1`) | AC-1 |
| control: all 26 planted files are in place before new_case | AC-1 control |
| queue directory existing and empty | AC-1 |
| shared marker directory existing and empty | AC-1 |
| tree A/B/C/X/Y/Z: m/k empty, no run.lock, run.lock.*, run.queued (six) | AC-1 |
| the queue environment as rq_defaults sets it | AC-1 |
| control: the two files differ in their second line and nowhere else | AC-2 control |
| no queued line: returns 1 | AC-2 |
| and its trace holds at least 4 sleep and no other external process | AC-2 |
| a queued second line: returns 0 | AC-2 |
| and starts no process | AC-2 |
| a file that does not exist: returns 1 | AC-2 |
| child exits 7 after 1 s, bound 30: `7 no` | AC-3 |
| child exits 7 after 3 s, bound 30: `7 no` | AC-3 |
| waiting 3 s starts as many processes as waiting 1 s | AC-3 |
| waiting 1 s starts at most 3 processes | AC-3 |
| waiting 3 s starts at most 3 processes | AC-3 |
| `sleep 20`, bound 1: `yes 143` | AC-4 |
| every tree's release file was written | AC-4 |
| after a timeout nothing the call started is still running | AC-4 |
| TERM-ignoring child, bound 1, grace 1: `yes 137` | AC-4 |
| after a kill nothing the call started is still running | AC-4 |

**The shape the tests pin** (no module imports; the suite's own functions):
`new_case` (no args); `wait_until <seconds> <cmd> [args]` returning 0/1;
`is_queued <file>` returning 0/1; `wait_bounded <pid> <seconds> [grace]`
setting the globals `WRC` (child status) and `WTO` (`yes`/`no`). Not
constrained: how the watchdog is built, the record file's name, how the
stretch is measured, so long as the counts and statuses hold.

**Controls, measured** (the block's controls ran in the suite, so these are
measured against the shipped helpers, not claims; a direct run of the block
with its traces printed, 2026-12-01, Windows host, local, `WAIT_STRETCH 2.1`):

| Control | Threshold | Old helpers (step 1) | New helpers |
|---|---|---|---|
| AC-1 count | exactly 2 | 20 (13 rm, 7 mkdir) | 2 |
| AC-1 state half, `new_case` that does nothing | 26 planted files must go | premise 26 present (passes) | 26 present, then all gone |
| AC-2 no-queued file | `sleep >= 4`, others 0 | others 5 | 12 sleep, others 0 |
| AC-2 queued file | 0 | 1 | 0 |
| AC-2 files differ in line 2 only | `2` | 2 | 2 |
| AC-3 1 s / 3 s child | equal, each <= 3 | 5 / 12 | 1 / 1 |
| AC-4 statuses | `yes 143`, `yes 137` | pass | pass |

**Poll-count indifference (C-4)**, every assertion whose expected value could
depend on how often a waiter polls, read against main:

- the heartbeat (AC-3 `:517` on main): `at_least 1` over a 3.5 s hold with a
  1 s heartbeat, compared through `$SECONDS`; a faster poll prints at least
  as many - indifferent;
- every "exactly once" line count - queued lines q1/q2/q3, the starting
  line, the stale and unreadable reclaim lines, the cannot-use line in
  `unremovable_case`: `run-queue.sh` prints each once per wait, guarded by
  `queued` or by the reclaim's own checks - indifferent;
- `qsnap` comparisons (`:494`, `:554`, `:584`, `:622`, `:650`, `:677`,
  `:723`, `:751`, `:761`, `:845`, `:865`, `:898`, `:974`, `:1000`, `:1029`,
  `:1054`, `:1068`, `:1191`): each is taken once no waiter is alive (after
  `wait_bounded`) or, where a run is alive, before it starts; comparisons
  made while a waiter lives use `qlock` (`:324-327`) - indifferent;
- HARNESS-121's `other_rq` (`:1977` region) excludes heartbeat lines by
  pattern, so their number cannot move it - indifferent;
- the run-status answers name the waiter's marker `since`, written once when
  it queues - indifferent;
- **not indifferent**: the two "queue lock a directory" preconditions
  (HARNESS-120 C-1 R-1, HARNESS-121 AC-4 (c)). Their failure rate rises with
  the poll rate. Hence the C-4 amendment: `POLL` stays 1.

**WAIT_STRETCH measured** (all local, this Windows host): 3.7 (the block
alone, while step 1 ran beside it), 2.8 (a whole run at `POLL=0.2`), 1.5 and
1.5 (the two passing whole runs), 2.1 (the controls run above), 1.4 (the
isolated race repro).
Rule 3 is met by construction: a `wait_until` gives up only after its polls
AND `ceil(seconds x stretch) + 1` seconds of `$SECONDS`; the watchdog sleeps
`seconds x stretch`, and the grace `grace x stretch`.

**Contract amendments** (in place above, each with its reason): C-3 (the
grace is stretched; the record file and how it is read), C-4 (`POLL` stays
1), C-5 (where and how the stretch is measured, and `>` not `>=`).

**Discovered - for the orchestrator.**

1. *A race on main in two cases, and in `scripts/run-queue.sh`.* The "queue
   lock a directory" preconditions failed in the step-1 run (unchanged
   helpers, `POLL=1`) and in a run at `POLL=0.2`, and HARNESS-125 recorded
   one failing under load. Two shapes, evidence in C-4's amendment: B's poll
   links a fresh lock between the case's `rm -f "$QL"` and `mkdir "$QL"` (the
   `mkdir: ... File exists` above), or `run_queue_link` passes its
   not-a-directory check in the gap and then `ln` links the record INTO the
   new directory and reports success, so the run takes the queue it should
   have refused (reproduced in isolation; the directory is left holding the
   record). The second is a real TOCTOU in production: the comment at
   `run_queue_link` says a directory lock is "refused before the record is
   written", and it is only refused if it is a directory at the moment of the
   check. Both are outside this story (`scripts/run-queue.sh` and two cases
   are not written). Both passing runs here passed them; on this host they
   are intermittent.
2. Wall time is not a criterion, but for DV-5's context: whole-suite runs on
   this host took 3120 s (step 1, old helpers), and 448 s and 547 s (new
   helpers). Host load moved between them; no saving is claimed from these.

**Deferred verifications - declined in RED, each left to its owner.** I did
not run DV-1 to DV-4. They need the final helpers to be mutated and the
suite rerun under GATES' control; DV-5 is REVIEW's. The lines GATES will
mutate, in `.claude/tests/run-queue.test.sh` on the final tree:

- DV-1, line 470: `    m+=("$t/m/k")` - append a per-tree `rm`, e.g.
  `bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's|^    m+=("$t/m/k")$|&; rm -f "$t/.claude/state/run.queued"|' -- bash scripts/selftest.sh run-queue`;
  AC-1's count must read `8 rm=7 mkdir=1` and fail; its state assertions pass.
- DV-2, line 384: `    case "$l" in "run-queue: queued: "*) return 0 ;; esac`
  - change one character of the prefix (e.g. `queued:` -> `queuedX:`); AC-2's
  "a queued second line ... returns 0" must fail (queue cases that wait on
  `is_queued` fail with it).
- DV-3, line 409: `    kill -TERM "$c" 2>/dev/null` (the watchdog's TERM;
  the call's own `kill -TERM "$wd"` is a different line) - replace with `:`;
  AC-4's first case must fail on `WRC` (137 after the grace, not 143).
- DV-4: the two runs under load, as written; read `WAIT_STRETCH` off the
  line the suite prints after its fixtures.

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

### R-1 (the watchdog's sleep outlives `wait_bounded`)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-01, diff review round 1, finding 1

Which test: none existed. Contract C-3 says nothing `wait_bounded` starts outlives the call; AC-4's `jobs -pr` check sees only the call's own children, not the watchdog's `sleep`, a grandchild. The review reproduced the lost `kill` on this host (8 orphans in 20 calls) and a `$( ... 2>&1)` capture held open by the orphan for the whole bound. The user chose to fix all three round 1 findings (2026-12-01). The test-developer adds one assertion that fails on the leak, then the helper fix, and earns the assertion below.

What it asserts now (test-developer, RED, 2026-12-01). A new assertion in the HARNESS-132 block, after AC-4's second `jobs -pr` check:

    HARNESS-132 C-3 (R-1): ten wait_bounded 30 calls on a child already ended, captured with stderr, return within 20 x WAIT_STRETCH s (a watchdog sleep left behind holds the capture 30 x WAIT_STRETCH s)
    expected: 10 calls, returned in time

Ten rounds of `( exit 0 ) & p=$!; kill -TERM "$p"; wait_bounded "$p" 30` inside one `$( { ...; } 2>&1 )`, timed by `$SECONDS` (no process). The child is a subshell that ends by itself rather than a `sleep 20` sent TERM, because a TERM to a just-started `sleep` can itself be lost on this host (the defect being pinned), which would make a healthy helper wait 20 s a round and fail the assertion for the wrong reason; the TERM is still sent, as the cases send it. The threshold is `20 x WAIT_STRETCH` s (`(20 * WAIT_STRETCH10 + 9) / 10`), an expression over what drives the cost: a leaked sleep holds the capture at least `30 x WAIT_STRETCH` s after the call that leaked it, so a leak is always over the limit (by ten stretched seconds, more than `$SECONDS`' one-second error), and a healthy run is given twice what it took here. Timings, all local, Windows host: healthy, the fixed helper in a scratch copy of the helper, 3, 8, 9 and 10 s at stretch 1.3; leaked, 41 and 47 s at stretch 1.3 in scratch, and in suite runs below 201 s (limit 128, stretch 6.4) and 78 s (limit 50, stretch 2.5). No CI timing yet: CI is the first Linux run of the new loop.

The fix, in all three of the watchdog's stops: `kill "$s" 2>/dev/null` becomes `while kill "$s" 2>/dev/null; do :; done`, a builtin, so AC-3's count is unchanged at 1.

Watched to fail on the helpers before the fix (run 1, `bash scripts/attest.sh -- bash scripts/selftest.sh run-queue`, log `.claude/state/attest-logs/20261201T141227Z.1098967.log`, 4103 s under load). The other two failures are the "queue lock a directory" preconditions of HARNESS-120 C-1 R-1 and HARNESS-121 AC-4 (c), the race in `scripts/run-queue.sh` this story already reports (C-4 amendment), not this block:

```
  WAIT_STRETCH 6.4
    FAIL HARNESS-132 C-3 (R-1): ten wait_bounded 30 calls on a child already ended, captured with stderr, return within 20 x WAIT_STRETCH s (a watchdog sleep left behind holds the capture 30 x WAIT_STRETCH s)
         expected: 10 calls, returned in time
         actual:   10 calls, returned after 201 s, over the 128 s limit
run-queue: 930 passed, 3 failed
```

Earned against the fixed helper with the defect put back: ONE of the three stops (the first, the stop seen when the TERM arrives before the sleep's pid is assigned) reverted to a single `kill`. The leak is a race, but this mutation reproduced it in the one run made (and in a scratch run of the same mutated helper beforehand: 41 s at stretch 1.3, against 3 s fixed), so no deterministic fallback mutation was needed. The two other failures are again the known race's preconditions (HARNESS-121 AC-4 (c), two of its preconditions this time; HARNESS-120 C-1 R-1 passed):

```
$ bash scripts/mutate.sh .claude/tests/run-queue.test.sh '0,/done; exit 0; }$/s/{ while kill "\$s" 2>\/dev\/null; do :; done; exit 0; }$/{ kill "$s" 2>\/dev\/null; exit 0; }/' -- bash scripts/selftest.sh run-queue
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by 0,/done; exit 0; }$/s/{ while kill "\$s" 2>\/dev\/null; do :; done; exit 0; }$/{ kill "$s" 2>\/dev\/null; exit 0; }/) ===
  415 -     [ -z "$stop" ] || { while kill "$s" 2>/dev/null; do :; done; exit 0; }
  415 +     [ -z "$stop" ] || { kill "$s" 2>/dev/null; exit 0; }

=== mutate: running bash scripts/selftest.sh run-queue ===
  WAIT_STRETCH 2.5
    FAIL HARNESS-132 C-3 (R-1): ten wait_bounded 30 calls on a child already ended, captured with stderr, return within 20 x WAIT_STRETCH s (a watchdog sleep left behind holds the capture 30 x WAIT_STRETCH s)
         expected: 10 calls, returned in time
         actual:   10 calls, returned after 78 s, over the 50 s limit
    FAIL HARNESS-121 AC-4 (c): precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
    FAIL HARNESS-121 AC-4 (c): precondition: the no-argument answer in B is running for B's pid, then 120's unreadable-lock line
run-queue: 930 passed, 3 failed
FAIL run-queue  did 930 units of work, below the floor of 932 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_run-queue.test.sh.20261201T152450Z.1154866.bak) ===
  415:     [ -z "$stop" ] || { while kill "$s" 2>/dev/null; do :; done; exit 0; }
```

(The floor named is 932 because the floor was raised to 933 after this run; the run executed 933.)

On the final tree (fix, R-2, R-3, floor 933), two attested runs, local, Windows host, under load. The first, `WAIT_STRETCH 2.0`, 2217 s: `run-queue: 932 passed, 1 failed`, the one failure HARNESS-120 C-1 R-1's "queue lock a directory" precondition, the race reported in the C-4 amendment; the new assertion passed. The second, the record of the final tree:

```
  WAIT_STRETCH 3.9
run-queue: 933 passed, 0 failed
assertion floors: all 1 suite(s) met their declared floor (933 assertions executed, 933 declared).
1 harness suite(s) passed.
```

(log `.claude/state/attest-logs/20261201T162738Z.1204061.log`, 1714 s.)

### R-2 (the `$SECONDS` fallback can measure the stretch short)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-01, diff review round 1, finding 2

Which test: none; no assertion reads `WAIT_STRETCH`, by C-5's design. On a bash without `EPOCHREALTIME` the whole-second `$SECONDS` difference can be almost a second under the real time, so a wait could give up sooner than the old loop did, which C-5 rule 3 forbids. One line in the fallback and its comment. The user chose to fix it (2026-12-01).

What changed (test-developer, RED, 2026-12-01). No assertion reads `WAIT_STRETCH`, by C-5's design, so no assertion pins this change and none was added or edited; the evidence is a run of the measurement lines themselves. The fallback line in `.claude/tests/run-queue.test.sh`, as changed:

    else WAIT_STRETCH10=$(( (SECONDS - _ws_s0 + 1) * 10 )); fi   # whole seconds, plus the one $SECONDS can lose

and the block's comment now says the fallback "can err long, never short" because of that added second (the old comment said a `$SECONDS` difference "can only err long", which was wrong). Shown reached with `EPOCHREALTIME` unset: a scratch script made of the suite's measurement lines, extracted verbatim from the changed file with `sed -n '/^_ws_t0=/,/^WAIT_STRETCH=/p'`, preceded by `unset EPOCHREALTIME` (bash 5.3 then behaves as bash 3.2 does here) and the suite's `count_re`, and followed by a report line. `real` is a `date +%s%N` difference around the block, so it includes two `date` starts; the fallback's values are whole multiples of 10, which only the `$SECONDS` branch produces, and each is above the real time. Local, Windows host, under load from another run:

```
$ bash demo.sh noepoch 0   (three times), then bash demo.sh epoch 0
EPOCHREALTIME unset  stall 0s  real 2522 ms  SECONDS diff 3  WAIT_STRETCH10 40  WAIT_STRETCH 4.0
EPOCHREALTIME unset  stall 0s  real 2626 ms  SECONDS diff 3  WAIT_STRETCH10 30  WAIT_STRETCH 3.0
EPOCHREALTIME unset  stall 0s  real 2246 ms  SECONDS diff 2  WAIT_STRETCH10 30  WAIT_STRETCH 3.0
EPOCHREALTIME set  stall 0s  real 2364 ms  SECONDS diff 2  WAIT_STRETCH10 23  WAIT_STRETCH 2.3
```

(`SECONDS diff` is printed after the block, so it can be one tick later than the difference the block used: in the first row the block saw 3, giving `(3 + 1) x 10 = 40`. In the third, a real 2.2 s gives 3.0; without the added second the same tick difference would have given 2.0, under the real time.)

### R-3 (the stretch has no ceiling)

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2026-12-01, diff review round 1, finding 3

Which test: none. One stall during the one-second measurement multiplies every bound in the run (8.6 measured in scratch), so a failing run spends that much longer on each timeout. A cap on `WAIT_STRETCH10`. The user chose to fix it (2026-12-01).

What changed (test-developer, RED, 2026-12-01). One line after the floor of 10, with the reason in the block's comment ("never above 4"; C-5 protects two to three, and one stall in the measured second must not multiply every bound of a failing run):

    [ "$WAIT_STRETCH10" -le 40 ] || WAIT_STRETCH10=40   # the cap: stretch 4.0 (R-3)

No assertion reads the value, so none pins the cap. Shown with the same scratch script as R-2 (the suite's measurement lines verbatim), with its `count_re` sleeping once for the given stall inside the measured second. Local, Windows host, under load; the 6 s stall stretched to about 30 s on that host, which is the kind of stall the finding describes. The `SECONDS diff` of 33 would have given 330 to 340 tenths uncapped:

```
$ bash demo.sh noepoch 6; bash demo.sh epoch 6
EPOCHREALTIME unset  stall 6s  real 32915 ms  SECONDS diff 33  WAIT_STRETCH10 40  WAIT_STRETCH 4.0
EPOCHREALTIME set  stall 6s  real 33069 ms  SECONDS diff 33  WAIT_STRETCH10 40  WAIT_STRETCH 4.0
```

The first suite run of this return, on the helpers before the fix, measured `WAIT_STRETCH 6.4` (log `.claude/state/attest-logs/20261201T141227Z.1098967.log`, line 11), so the uncapped stretch did go above 4 on this host in a real run, and a 120 s bound there was 768 s.

### R-4 (two sentences still promised "never sooner" without the cap)

- **Adjudicated R-4:** `fable` (resolved claude-fable-5-2), 2026-12-01, diff review round 2, finding 1

Which test: none; words only. The comment above `wait_until` in `.claude/tests/run-queue.test.sh` and C-5 rule 3's first sentence now say "up to the cap of 4.0". No assertion, needle, expected value, sleep or bound changed, so there is no assertion to earn; the change is shown by its diff. The user chose to fix it before the PR (2026-12-01). Made by the orchestrator, since it is a comment and a Contract sentence and no test changed.

    -# passed by $SECONDS (C-5: it never gives up sooner than it did).
    +# passed by $SECONDS (C-5: up to the cap of 4.0, it never gives up sooner
    +# than it did).

### R-5 (on Linux, `cleanup` ran in a forked child and deleted the fixtures mid-suite)

- **Adjudicated R-5:** `fable` (resolved claude-fable-5-2), 2026-12-01, PR 223 CI failure (run 46715633635), the log shows `cleanup` removing `$W` and tree A inside the first AC-7 `wait_bounded` while all 933 assertions still executed, so it ran in a forked child; the fork-then-TERM trigger is reasoned and not reproduced on Git Bash (0 of 600 the adjudicator's, 0 of 200 the investigator's); the guard in `cleanup` is upheld subject to an AC-5 amendment (AM-1, approved by the user)

Which test: none existed. On PR 223's ubuntu run `run-queue` ended 366 passed, 567 failed in about 53 minutes. The log shows `run-queue.test.sh: line 100: wait_for: No record of process 117429` (inside `cleanup()`), then `$W/q` reading `no-dir`, `touch: cannot touch '/tmp/.../m/k/release'`, holder A `gone` and exiting 143, and every later `rq_run` failing to write `$W/*.out`, while the suite went on executing every assertion. **The effect is shown by the log; the trigger is reasoned:** `wait_bounded`'s watchdog `( ... ) &` is TERMed straight after the fork when the child has already ended (first in the AC-7 `beside_case`, queue off), and on Linux the TERM can land before the subshell drops the inherited EXIT trap. Git Bash never shows it. The fix: `cleanup` returns at once unless `${BASHPID:-$$}` is `$$` (the idiom of `scripts/run-lock.sh` and `scripts/run-queue.sh`), printing one stderr note when it does, so a later CI log can show the trigger firing and being contained. The new assertion runs `cleanup` in a subshell over decoy directories (never the live fixtures) and requires both to survive; it is earned by removing the guard through `mutate.sh`. **Success condition:** locally the suite passes at 934 and the mutation turns exactly that assertion red; the fix is confirmed only by the PR's ubuntu run going green.

Step 1, the new assertion against the unguarded `cleanup` (`bash scripts/selftest.sh run-queue`, 2026-12-01, Windows host, local, 107 min wall clock with two `gates.sh` runs from another repository on the host). The new assertion is red as intended; 934 executed (912 + 22):

```
  HARNESS-132  the suite's own helpers: a reset costs two processes, a wait costs none per poll
    FAIL HARNESS-132 R-5: cleanup run in a forked child of the suite's shell deletes nothing (two decoys, a work directory and a tree, both survive)
         expected: w present, t present
         actual:   w absent, t absent
...
run-queue: 912 passed, 22 failed
```

The same run had 21 other failures, observed under heavy host load: two other `gates.sh` runs on the host when the suite started and another repository's `gates.sh --fast` runs during it, 107 min wall clock against 4 min user CPU. One is the known HARNESS-120 C-1 R-1 "queue lock a directory" precondition (`expected: 1 yes`, `actual: 0 yes`). The other 20 are "within the bound" / 143 assertions: four HARNESS-112 AC-1/AC-2 ("exits within the bound", `actual: yes`; status `143`) and sixteen HARNESS-121 AC-1, AC-3 (b), C-2 and AC-5 `--all` assertions ("answers within the bound: it never waits", `actual: yes`; exit `143`; the stdout lines that follow missing; one `A is still running`, `actual: ... gone`). Their cause is not established. In that run `cleanup` was unchanged and the new assertion reaches only decoy paths, so the 21 are not this change's. The orchestrator directed the test developer to go on.

Step 2 added the guard as the first statement of `cleanup` (after its `local` line): `[ "${BASHPID:-$$}" = "$$" ] || { printf '      note: cleanup skipped in forked child %s of suite shell %s\n' ... >&2; return 0; }`. No assertion reads the note.

Step 3 earned the assertion on the guarded code by deleting the guard line through `mutate.sh`. The first attempt ran under load from other sessions on the host. It ended `run-queue: 924 passed, 10 failed`: the R-5 assertion, the known HARNESS-121 AC-4 (c) precondition, and eight bound / 143 assertions (HARNESS-132 AC-4 and C-3 among them, C-3 `returned after 147 s, over the 80 s limit`). Their cause is not established. The re-run waited until no other `gates.sh` or `selftest.sh` was running on the host:

```
$ bash scripts/mutate.sh .claude/tests/run-queue.test.sh '/cleanup skipped in forked child/d' -- bash scripts/selftest.sh run-queue
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by /cleanup skipped in forked child/d) ===
  105 -   [ "${BASHPID:-$$}" = "$$" ] || { printf '      note: cleanup skipped in forked child %s of suite shell %s\n' "${BASHPID:-?}" "$$" >&2; return 0; }
...
    FAIL HARNESS-132 R-5: cleanup run in a forked child of the suite's shell deletes nothing (two decoys, a work directory and a tree, both survive)
         expected: w present, t present
         actual:   w absent, t absent
...
    FAIL HARNESS-120 C-1 R-1: precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
         expected: 1 yes
         actual:   0 yes
...
    FAIL HARNESS-121 AC-4 (c): precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
         expected: 1 yes
         actual:   0 yes
...
run-queue: 931 passed, 3 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_run-queue.test.sh.20261202T010925Z.1399833.bak) ===
  105:   [ "${BASHPID:-$$}" = "$$" ] || { printf '      note: cleanup skipped in forked child %s of suite shell %s\n' "${BASHPID:-?}" "$$" >&2; return 0; }
```

Of the HARNESS-132 assertions, only R-5 went red. The two other reds are the known "queue lock a directory" preconditions, the `scripts/run-queue.sh` race that HARNESS-138 fixes, and the mutation does not touch them. All 934 assertions executed. `bash scripts/mutate.sh --check` reports no stranded mutation.

## Diff review

### Round 1 (2026-12-01)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no repository file and ran no suite; the four helpers were extracted into the session scratchpad and exercised there (bash 5.3.15, Git Bash, Windows, while another self-test was running).

What this change does: the `run-queue` suite's own helpers start fewer programs. `new_case` resets with one `rm` and one `mkdir`, `is_queued` reads with builtins, `wait_bounded` waits with the `wait` builtin while a background watchdog subshell enforces the bound, and a `WAIT_STRETCH` factor measured once lengthens every bound so no wait gives up sooner than before; 28 new assertions, floor 904 -> 932.

**Must fix:**

1. **The watchdog's `sleep` outlives the call when the child ends quickly** (`.claude/tests/run-queue.test.sh:401-417`)
   - **What this is:** `wait_bounded`'s watchdog runs `sleep <bound x stretch> &`, and the call stops it with TERM once the child has ended; the watchdog's trap then kills that sleep.
   - **Problem:** a `kill` sent to the sleep just after `&`, before it has finished starting, is lost on this host, so the watchdog exits and the sleep is orphaned for the whole bound. Reproduced with the shipped helper in the suite's own shape, `kill -TERM "$p"; wait_bounded "$p" N` (lines 867, 891, 984, 2156): 8 orphans in 20 calls, and 13 `sleep 771.0` with parent 1 after 32 calls on children that had already ended. The orphan inherits the suite's stderr, and `scripts/selftest.sh:751` captures a suite with `out="$(bash "$suite" 2>&1)"`: a scratch script that finished its calls at 10 s was returned by that capture only after 40 s (bound 30). Contract C-3 says "nothing it started outlives the call"; AC-4's `jobs -pr` check cannot see this, because the sleep is a grandchild.
   - **Fix:** in `.claude/tests/run-queue.test.sh`, make the three stop paths confirm the sleep is gone, e.g. replace each `kill "$s" 2>/dev/null` with `while kill "$s" 2>/dev/null; do :; done` (no process started, so AC-3's count stays 1). Tried in scratch: 0 orphans over the same 45 calls, and the capture returned at 10 s. Add one assertion to the HARNESS-132 block that fails on the leak: ten rounds of TERM-then-`wait_bounded "$p" 30` inside a `$( ... 2>&1)` capture must return in well under 30 s. Raise the floor by the same count in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.
   - **If we skip it:** every run on Windows leaves stray sleeps of 15 to 120 seconds times the stretch, and a serial `selftest.sh run-queue` can sit silent for up to that long after the suite has printed its summary (the stretch measured 4.5 and 8.6 here under load, so minutes).
   - **Route:** RED

**Should fix:**

2. **On a bash without `EPOCHREALTIME` the stretch can be measured short** (`.claude/tests/run-queue.test.sh:361-362`)
   - **What this is:** the fallback for bash 3.2 and 4.x (which `selftest.sh` says it supports) takes the stretch from a difference of `$SECONDS`.
   - **Problem:** `$SECONDS` ticks on whole seconds, so the difference can be almost one second under the real time, not only over it as the C-5 amendment and the comment say. Run in scratch with `EPOCHREALTIME` unset: stretch 3.0 for a real 3.6 s. Then `wait_bounded` and `wait_until` give up sooner than the old loops did on that host, which C-5 rule 3 forbids.
   - **Fix:** add the missing second in the fallback, `$(( (SECONDS - _ws_s0 + 1) * 10 ))`, and correct the comment, in `.claude/tests/run-queue.test.sh`. One line.
   - **If we skip it:** on macOS's bash 3.2 a loaded host can lose up to one stretch unit of margin, with nothing reporting it, since no assertion reads the value.
   - **Route:** RED

**Nice to have:**

3. **The stretch has no ceiling** (`.claude/tests/run-queue.test.sh:363`)
   - **What this is:** the one-second measurement at the top of the suite sets the multiplier for every bound in the run.
   - **Problem:** one stall during that second inflates all of them: it measured 8.6 in scratch while the suite's own runs recorded 1.3 to 1.7. A run in which waits do time out then spends 8.6 times as long on each (a 120 s bound becomes 17 minutes). Passing runs are not affected.
   - **Fix:** cap `WAIT_STRETCH10` (for example at 40) in `.claude/tests/run-queue.test.sh`; C-5 names "two to three" as the range it protects.
   - **If we skip it:** a failing run on a busy host takes much longer to say so.
   - **Route:** RED

Checked and found sound: `is_queued` gives `count_re`'s answer for CR line endings, a last line with no newline, an empty file, a leading space, a BOM, a directory and a missing file (12 inputs side by side). `wait_until` never returns 1 before its polls are spent and cannot wait forever. `wait_bounded` returned `143 yes` after a timeout, `137 yes` for a TERM-ignoring child after the grace, and `no` with the right status for a child already ended or already waited for; no `wb.<pid>` file was left behind; the suite has no `set -e`. A child that ends by itself in the few milliseconds after the bound reports `WTO=yes` with its own status, an edge the old loop also had. `new_case` skips an unset tree, passes an unmatched `run.lock*` through to `rm -f` as before, and no case makes a per-tree lock a directory. AC-5: all 25 removed lines sit inside the four helpers; `POLL` is unchanged; `scripts/` and `_lib.sh` have no diff. Floor arithmetic 904 + 28 = 932 in both files.

Not checked: the suite itself was not run (a self-test held that worktree), so how often finding 1 fires inside a real run is inferred from the helper in isolation; nothing was run on bash 3.2 or on Linux, where finding 1's lost-kill window is much narrower.

Verdict: fix 1 first.

Route labels checked by the orchestrator: `bash scripts/classify.sh` gives `harness` for `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`; the lock permits both phases, so the `RED` labels can be followed.

### Round 2 (2026-12-01)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no repository file and ran no suite; the helpers were extracted into the session scratchpad and exercised there (Git Bash on Windows, while another self-test was running; raw stretch 3.0 to 4.6 during the experiments). No stray process was left behind.

What it checked: round 1's three fixes. R-1: the fixed helper left 0 sleeps after 60 and 80 calls in the suite's own shape, against 13 of 30 and 10 of 20 with the single `kill` put back; the trap stop and the grace stop left none; the bare loop always ended (1 to about 380 kills, 0 to 200 ms); one TERM per call, no trap re-entry; no reachable pid-reuse case. The new assertion cannot pass with a leak (a leaked sleep holds the capture 30 x stretch s against a 20 x stretch limit) and also requires ten `WTO=no`; healthy runs took 2 to 7 s against 60 to 80 s limits. The R-1 mutation evidence is sound; the trap and grace stops are covered by scratch runs, within the one-mutation budget. R-2: `(d + 1) x 10` is never under the real stretch. R-3: the cap is a Contract decision the user chose, not an acceptance criterion, so nothing routes `AMEND`; `wait_until` with any predicate but `is_queued` / `started_or_queued` (24 of 52 lines) is never shorter than main; `wait_until N is_queued` (28 lines) is shorter once the raw stretch passes 4.0 (240 s against 384 s for a 60 s bound at 6.4); `wait_bounded` only above about 7. No case is known to need the lost time. Correction to round 1: a stretch above 4 is not "one stall" on this host under a concurrent self-test (6.4 in a real run, 4.1 to 4.6 in three of six samples). The HARNESS-120/121 "queue lock a directory" failure: nothing in this branch makes it more likely as far as code and logs show (a race in the `rm -f "$QL"; mkdir "$QL"` gap, not a timeout; both cases byte-identical to main; the waits after the gap are of the kind the cap cannot shorten); recorded failures fall on both sides of the cap. Floor 932 + 1 = 933 in both files.

**Nice to have:**

1. **Two sentences still promise "never sooner" without the cap** (`.claude/tests/run-queue.test.sh:372-374`, and C-5 rule 3's first sentence in `docs/backlog/stories/HARNESS-132.md`)
   - **What this is:** the comment above `wait_until` says "it never gives up sooner than it did", and C-5 rule 3 opens with "No wait gives up sooner than it does today on the same host".
   - **Problem:** with the cap, both hold only while the raw stretch is 4.0 or less. At the 6.4 this host measured today, `wait_until 60 is_queued` gives up after 240 s where main's loop took about 384 s. The R-3 amendment says so; these two sentences do not.
   - **Fix:** add "up to the cap of 4.0" to the comment in `.claude/tests/run-queue.test.sh` and to rule 3's first sentence in the story's Contract. Words only.
   - **If we skip it:** someone reading a timeout on a heavily loaded host is told the wait was as long as before, when it was not.
   - **Route:** RED

Not checked: nothing run on Linux or bash 3.2 (the loop ending there rests on how bash reaps a child; CI is its first Linux run); the suite itself was not run; no run has combined a raw stretch above 4.0 with the capped helpers.

Verdict: Ship.

Route label checked by the orchestrator: `.claude/tests/run-queue.test.sh` classifies `harness`; the label can be followed.

### Round 3 (2026-12-02)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. Scope: `git diff 78a68e6 HEAD -- .claude/tests/ .claude/harness/` (the R-5 fix after PR 223's ubuntu failure). It changed no repository file and ran no suite; `release_all` and `cleanup` were extracted into the session scratchpad and exercised there.

What it checked: the guard sits in `cleanup` itself, so it covers every forked child whatever started it, not only the watchdog (line 658's fork-then-TERM, `rq_run` / `hold_run` subshells and every `$( )` inherit the trap for the same instant); no other destructive work runs from a child (the watchdog's TERM trap kills only its own `sleep`; its `release_all` is the intended timeout path); after the guard returns the child still dies of the TERM, so `wait "$wd"` returns as before. The stderr note is never read by `selftest.sh` (which reads only a column-one `run-queue: N passed, M failed`), never by an assertion, and never lands in a trace window. The decoy assertion reaches nothing live (scratch: a live directory beside the decoys survived both guarded and unguarded runs; `BG=""` kills no pid). The R-5 mutation changes exactly line 105, turns R-5 red with `w absent, t absent`, 931 + 3 = 934 executed, restore verified. Nothing outside AM-1's allowance changed. Linux behaviour (EXIT trap on a fatal signal in the fork window, `BASHPID` already the child's) is reasoned, not run.

**Should fix:**

1. **On a bash without `BASHPID` the guard does nothing and the new assertion is red** (`.claude/tests/run-queue.test.sh:105`, `:675-678`)
   - **What this is:** the guard's fallback, `${BASHPID:-$$}`, for shells older than bash 4 (macOS ships 3.2; `selftest.sh` and this suite's line 361 allow for 3.2).
   - **Problem:** with `BASHPID` unset the test reads `$$ = $$`, always true, so `cleanup` runs in every child. Simulated with `unset BASHPID`: the R-5 line gives `w absent, t absent`. On such a shell the suite is one failure red on every run and the defect is unguarded. In `scripts/run-lock.sh:209` the same fallback is harmless because a second check follows it; here nothing does.
   - **Fix:** in `.claude/tests/run-queue.test.sh`, the guard only: `${BASHPID:-$(exec sh -c 'echo "$PPID"')}`, evaluated only when `BASHPID` is missing, so bash 4+ starts no process. Tried in scratch with `BASHPID` unset: `own` in the main shell, `child` in `( )` and `( ) &`. Inside AM-1's "`cleanup`'s guard"; the assertion and floor do not change.
   - **If we skip it:** ubuntu CI and Git Bash are unaffected (both have `BASHPID`); anyone running the self-test under macOS's stock bash gets a permanent red in `run-queue`.
   - **Route:** RED

**Nice to have:**

2. **The R-5 comments name only the watchdog** (`.claude/tests/run-queue.test.sh:102-104`, `:668-670`)
   - **What this is:** the two comments explaining why the guard exists.
   - **Problem:** they say the child is `wait_bounded`'s watchdog; the log shows where it happened, not which child, and line 658 forks and TERMs at once the same way. A reader could move the guard to the watchdog.
   - **Fix:** in `.claude/tests/run-queue.test.sh`, comment only: "any forked child TERMed before it drops the inherited trap, e.g. the watchdog".
   - **If we skip it:** nothing breaks; the guard is already in the right place.
   - **Route:** RED

Not checked: Linux behaviour and a real bash 3.2 (reasoned or simulated, not run); whether the suite otherwise passes on bash 3.2. Finding 1 does not affect PR 223's ubuntu run.

Verdict: Ship.

Route labels checked by the orchestrator: `.claude/tests/run-queue.test.sh` classifies `harness`; the labels can be followed.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-02T02:28:28Z
    commit: 9bb55e2
    tree:   9cbeddceb9476ce322b60dcc964ee08e9f10de99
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


**Read at PLANNED** (2026-11-25, main `d495ae7`; nothing was run, the suite
queues nothing but takes half an hour on this host).

- `new_case` (`:427-435`): `rm -rf "$Q" "$SH"`, `mkdir -p "$Q" "$SH"`, then
  per set tree `rm -rf`, `mkdir -p`, `rm -f`: 2 + 3 x 6 = 20.
- `wait_until` (`:353-361`) with `is_queued` (`:360`, through `count_re`,
  `:296`): one `awk` and one `sleep` per poll. With `is_started` the
  predicate is already a builtin test.
- `wait_bounded` (`:367-381`): one `sleep 0.2` per poll while the child
  lives; `kill -0` is a builtin.
- `scripts/run-queue.sh:270` reads the poll value, and the wait loop below
  it passes it to `sleep "$poll"` with no validation, so `0.2` is accepted;
  the heartbeat is compared through `$SECONDS` and stays whole seconds.
- One poll of a waiter in `run_queue_acquire` costs about ten programs
  (`date`, `ln`, two `rm`, the lock's fields). At 0.2 s a waiter on the
  loaded host is bound by those, not by the sleep, so it polls about as
  often as it does at 1 s there; on CI it polls about three times as often
  as before. That is more work for the fixture runs, not less, and is why
  the criteria do not claim a saving from `POLL` and DV-5 measures it.
- The audit's profile attributes 1,441 s of 2,205 s to "the poll loops".
  That is where the suite's shell was while fixture runs worked; it is not
  1,441 s of removable polling.

**Planning.** Planned by a `lead-po` dispatch on `fable`, resolved
`claude-fable-5-2`, 2026-11-25; no override.

- **Before RED (2026-12-01), orchestrator.** HARNESS-131 has merged, so the hand-copied floor table is `.claude/tests/floors.test.sh` (`run-queue 904` at line 170), not `selftest.test.sh`: `touches:` and the Contract's `**Writes:**` line now name it (C-1 step 3 already allowed for this). AC-5's "901 is today's floor" was true at planning; HARNESS-126 has since raised it to 904 (release 151), so "today's" executed count is the one on main `f4bd784`, and the byte-identical comparison is against that main. The Contract's line numbers are from `d495ae7`; HARNESS-126 moved some (`is_queued` is at `:360`, `wait_bounded` `:367`, `new_case` `:427`, `POLL` `:89`).
- **RED verified by the orchestrator (2026-12-01).** `attest.sh check` ok, none re-run, on tree `b3d259b7`: `run-queue` exit 0, 932 passed / 0 failed (floor raised 904 -> 932 in `floors.conf` and `floors.test.sh`); `floors` exit 0; `gates.sh --fast` exit 0 (nothing configured); `mutate.sh --check` clean. Step 1, the new block against the unchanged helpers (log `20261201T044056Z.727341`): 924 passed / 8 failed, the six expected reds (AC-1 count 20, AC-2 others 5 and 1, AC-3 equality and both at-most-3) plus the two known intermittent "queue lock a directory" preconditions (HARNESS-120 C-1 R-1, HARNESS-121 AC-4 (c)), which failed on main's helpers too. Contract C-4 amended by RED: `POLL` stays 1, because those two preconditions depend on the poll count and keeping `POLL=1` per case would edit lines AC-5 freezes. **RED's finding, outside this story:** a check-then-act race in `scripts/run-queue.sh` `run_queue_link` lets a waiter link its record into a queue lock that has just become a directory and start without queuing; reproduced in isolation by the test-developer. Not fixed here (C-1 forbids `scripts/run-queue.sh`); offered to the user as its own story.
- **GREEN verified by the orchestrator (2026-12-01): a no-op, no dispatch.** No file written. `git diff --quiet main HEAD -- scripts/` exit 0 (no production change). On the unchanged tree:

```
$ bash scripts/attest.sh check -- bash scripts/selftest.sh run-queue
tree:     b3d259b7fd2acd7cfec01147c9692384e8300600
status:   ok
exit:     0
last:     1 harness suite(s) passed.
$ bash scripts/attest.sh check -- bash scripts/gates.sh --fast
status:   ok
exit:     0
last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
```

  The negative-control values RED recorded were measured on the final tree by the RED run itself (AC-1 count 2, AC-2 0 others, AC-3 counts 1 and 1); the controls that pass on the old helpers (AC-2 answers, AC-4 statuses) are earned at GATES by DV-2 and DV-3.
- **GATES verified by the orchestrator (2026-12-01).** DV-1..DV-3 pasted by the GATES dispatch, each one changed line, restored and verified; DV-4's loaded half re-run by the orchestrator from the main checkout (the per-worktree run lock refuses a second `selftest.sh` in one tree), all three runs 932/0. VERSION 151 -> 152. `gates.sh` `attest.sh check` ok on tree `f60579ab`, exit 0, `All required gates passed (0 ran, 7 unconfigured, 0 known).` (BOOTSTRAPPED=no; the suite is the gate). `mutate.sh --check` clean. DV-1..DV-4 were not run through `attest.sh`; the logs are the GATES dispatch's and the orchestrator's scratch logs, and the summary lines are pasted in each block.
- **RED return verified by the orchestrator (2026-12-01).** `attest.sh check` ok on tree `1e52e1ac`, none re-run: `run-queue` exit 0 at 933 (floor 932 -> 933), `floors` exit 0, `gates.sh --fast` exit 0; `mutate.sh --check` clean. The test-developer's first run on the final tree ended 932/1 on the known HARNESS-120 C-1 R-1 "queue lock a directory" precondition (the `scripts/run-queue.sh` race HARNESS-138 fixes) and was re-run; the race is intermittent here and can fire on CI too.
- **GREEN on re-entry: a verified no-op (2026-12-01).** No file written; `git diff --quiet main HEAD -- scripts/` exit 0.

```
$ bash scripts/attest.sh check -- bash scripts/selftest.sh run-queue
tree:     1e52e1ac3bed5e0cea5f899df5e21f207d689141
status:   ok
exit:     0
last:     1 harness suite(s) passed.
```
- **Self-test before REVIEW (2026-12-01).** `selftest-needed.sh --suites` selected 8 of 38. `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` through attest on tree `1e52e1ac` (after round 1's fixes): exit 0, `8 harness suite(s) passed.`, 916 s, floors met (1673 executed, 1673 declared); `attest.sh check` ok. run-queue 933/0. An earlier run started alongside review round 1 was voided by its fixes and stopped by the user.
- **After the self-test (2026-12-01)**, round 2's one finding (R-4) changed only a comment of `.claude/tests/run-queue.test.sh` (tree `27bc903b`), by the user's choice to fix it before the PR. On that tree, through attest: `run-queue` 933/0 (`WAIT_STRETCH 1.4`, 794 s) and `gates.sh` exit 0. The other 7 selected suites were not re-run on the comment change; CI runs every suite on the PR. GREEN on this re-entry was a no-op (`git diff --quiet main HEAD -- scripts/` exit 0).
- **R-5 verified by the orchestrator (2026-12-02).** `attest.sh check` ok on tree `3e9e081a`, none re-run: `run-queue` exit 0, 934 passed / 0 failed (`WAIT_STRETCH 3.4`), floor 933 -> 934; `floors` exit 0; `gates.sh --fast` exit 0; `mutate.sh --check` clean. The earning mutation (guard line deleted) turned R-5 red and, among the HARNESS-132 assertions, only R-5; its two other reds were the known HARNESS-120/121 "queue lock a directory" preconditions. The fix is confirmed only by the PR's ubuntu run.
- **GREEN on re-entry after R-5: a verified no-op (2026-12-02).** `git diff --quiet main HEAD -- scripts/` exit 0; `attest.sh check -- bash scripts/selftest.sh run-queue` ok on tree `3e9e081a`, exit 0.
- **GATES after R-5 (2026-12-02).** On tree `3e9e081a`, through attest, `attest.sh check` ok: `gates.sh` exit 0 (0 ran, 7 unconfigured); `grep-count` 38/0, `sigpipe` 91/0, `shipped-docs` 24/0 (the three suites that scan `.claude/tests/*.sh`); `run-queue` 934/0 and `floors` from RED. The other selected suites (doctor, lib, worktree) read only `VERSION`, unchanged since the 8-suite self-test. Host heavily loaded throughout (sigpipe took 6,812 s).
- **Round 3 findings deferred by the user (2026-12-02, "Push").** The user chose to push the R-5 fix for the PR's ubuntu run first; finding 1 (the bash 3.2 guard fallback) and finding 2 (the comments) are open, to be decided after CI.
- **Merged 2026-12-02** as PR #223 (merge commit e3352e5). CI on the final push passed: boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46823212789, gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46823212811 (`run-queue: 934 passed, 0 failed`, `38 harness suite(s) passed.`). The first push had failed on ubuntu (run 46715633635, R-5). **R-5 confirmed on Linux:** the final run logged `note: cleanup skipped in forked child <pid> of suite shell 2487` four times, each after `wait_for: No record of process <pid>` at line 100, so the forked-child cleanup fired and the guard contained it. DV-5 is in its block: the CI self-test step did not fall on one sample (140 s -> 173 s). Round 3 findings 1 (the bash 3.2 guard fallback) and 2 (the comments) remain open.
