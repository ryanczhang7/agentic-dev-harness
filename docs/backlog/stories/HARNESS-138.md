---
id: HARNESS-138
title: A queue lock that turns into a directory mid-take is refused, not taken
slug: a-queue-lock-that-turns-into-a-directory
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-138-a-queue-lock-that-turns-into-a-directory
depends_on: [HARNESS-132]      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/run-queue.sh, .claude/tests/run-queue.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION, scripts/doctor.sh, .claude/tests/_lib.sh, .claude/tests/procedure.test.sh]         # files this story expects to write; `plan.sh conflicts` reads it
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

**The gate that judges it.** Every gate is unconfigured in this repository.
The artifact is the `run-queue` suite, under its floor in
`.claude/tests/floors.conf`. CI runs it in the full self-test on the PR.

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

- **AC-1** — Given <state>, when <action>, then <observable outcome>.
- **AC-2** — Given <state>, when <action>, then <observable outcome>.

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

**Writes:** `scripts/run-queue.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason. The acceptance
criteria are not amendable this way. Line numbers are not given: HARNESS-132
merges first and moves them. Functions and case labels are named instead.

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
2. GREEN, `feature-developer`: `run_queue_link` and the comments that
   describe it (C-2). Nothing else in `scripts/run-queue.sh`.
3. GATES: `VERSION` (the next release number), DV-1.

**Not written:** `scripts/run-lock.sh`, `scripts/run-status.sh`,
`scripts/gates.sh`, `scripts/selftest.sh`, `.claude/tests/_lib.sh`,
`CLAUDE.md`. If the fix cannot be made without one of those, that is a
finding to report, not a file to edit.

**C-2. `run_queue_link <tmp> <lock> <self> <root>`.** Signature and return
values unchanged: 0 taken, 1 the lock is there, 2 the directory cannot be
used. Its one caller is `run_queue_acquire` in the same file (grepped at
PLANNED, main `f4bd784`: `run_queue_link` appears in `scripts/run-queue.sh`
and, in one comment, in `.claude/tests/run-queue.test.sh`; nowhere else).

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
the floor on main when RED begins (932 once HARNESS-132 has merged, 904
before it) plus this story's assertions. In RED the suite sits below its
new floor by the AC-1 and AC-2 assertions that are red; the handoff lists
them.

**C-7. Oracle partition.** All four criteria are **mechanical**: pin them
exactly. **Settled, read out, not derived:** the cannot-use line and the
`starting` prefix (the suite's `cannot_line` and `start_prefix`, HARNESS-108
C-3's text); the return values 0, 1, 2; the solo status `SOLO_GATES`, which
the suite measures. Nothing here is oracle-free, and no criterion names a
threshold.

**C-8. Baselines.** HARNESS-132 `## Handoff`, step 1 (2026-12-01, Windows
host, local, unchanged helpers, `POLL=1`):
`mkdir: cannot create directory '/tmp/tmp.VvCOSWono7/q/run-queue.lock': File exists`,
then both preconditions `expected: 1 yes`, `actual: 0 yes`. The isolated
reproduction at `POLL=0.2`: B's stderr ended
`run-queue: starting scripts/gates.sh after waiting 0m01s.`, the lock
directory non-empty. Both are what AC-2's *Today* and AC-3's control must
show; neither is a number to tune.

**C-9. Test-only dependencies.** None.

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
for the central claim (DV-1), and one mutation for the tests that pass on
arrival because they pin code RED itself writes (DV-2). Each runs through
`scripts/mutate.sh` against the one suite, `bash scripts/selftest.sh run-queue`.

**DV-1. The defect put back.** With the fix removed from `run_queue_link`
(the check after `ln` made never true, so a link into a directory counts as
a take again), AC-1's "the cannot-use line exactly once" and "that
directory is empty" and AC-2's "no `starting` line" **must** fail; AC-1's
control, AC-3, AC-4 and every other case must pass. RED cannot run it: the
fix does not exist to remove. GREEN's handoff names the line and the `sed`
expression.
**Owner: GATES.**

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
  case changes; no assertion is removed, skipped or loosened; no fixed
  sleep is added.
- **`scripts/run-status.sh`, `gates.sh`, `selftest.sh`, `_lib.sh`,
  `CLAUDE.md` and the wiki.** Not written.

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
