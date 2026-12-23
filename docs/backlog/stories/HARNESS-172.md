---
id: HARNESS-172
title: The run-queue suite's has-not-started checks wait for two observed polls, not for a fixed time
slug: the-run-queue-suite-s-has-not-started-ch
epic: 
type: chore
status: todo
phase: PLANNED
branch: story/HARNESS-172-the-run-queue-suite-s-has-not-started-ch
depends_on: []      # none. HARNESS-158 depends on this one. It replaces HARNESS-157, which was stopped. It shares the floors files and VERSION with HARNESS-162 to 168: collisions, which touches: declares
touches: [.claude/tests/run-queue.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the run-queue suite, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

Replaces HARNESS-157, which the user stopped on 2026-12-22 after four
rounds. Its evidence is on its unmerged branch:

    git show origin/story/HARNESS-157-the-run-queue-suite-polls-at-half-a-seco:docs/backlog/stories/HARNESS-157.md

**Today (main at `05d349d`).** Nine assertions of
`.claude/tests/run-queue.test.sh` say that a queued run "has not started
its work ... over two poll intervals after it queued". Each stands behind a
fixed sleep: `sleep 3.5` in `pair_case` (line 701, run three times),
`changed_pair` (1166, run twice) and the reverse case (1233); `sleep 2.5`
in the live-pid case (858) and `bypass_case` (912, run twice).

An assertion that something has *not* happened cannot fail by being given
too little time. It passes sooner. So each of these nine is only as good
as its sleep is long, and nothing in the suite says how long is long
enough on a loaded host.

**What HARNESS-157 found.** It halved the poll and the sleeps, then put
back the defect these assertions exist for: a waiter that stops waiting
after one poll (C-3 below). Under four-way load (`SELFTEST_JOBS=4`,
`WAIT_STRETCH` 1.3 to 1.4) the timed hold did not reliably give the
leaking run time to write its start marker:

- round 3, run 1: 7 of the 9 assertions went red; the two `bypass_case`
  ones stayed green, with the lock already taken by the leaking run;
- round 4, run 2: 1 of 9 went red, and the `ac1-gs` and `ac1-sg` cases had
  no failing assertion at all (raw log `h157-r4-dv2.log`, lines 1094-1474,
  in the session scratchpad; the summary is in that branch's `## Notes`).

**Not measured.** Those runs were at `POLL=0.5` with the shortened holds.
Nobody has measured how reliably today's suite, at `POLL=1` with the 3.5 s
and 2.5 s sleeps, catches the same defect under four-way load. It passes
on main, which says nothing about that. This story does not assume the
baseline is safe; it removes the dependence on time.

**After.** Each of the nine waits for an event instead: the waiter has been
seen to poll the queue twice, or its work has started, whichever comes
first. Then the assertion is read. A healthy waiter is seen to poll twice
and the assertion passes. A waiter that leaves early never polls twice, so
the hold ends when its work starts, and the assertion fails. Neither
outcome depends on the poll length or on how loaded the host is.

**What the queue emits per poll.** Read from `scripts/run-queue.sh`,
`run_queue_acquire` (lines 284-345). A pass that finds a live holder prints
the three `queued:` lines the first time, and on a later pass prints one
`run-queue: still queued behind pid ...` line when at least
`HARNESS_RUN_QUEUE_HEARTBEAT` seconds have gone by since the last line;
then it sleeps one poll. So a `still queued` line is printed only by a
waiter that has come back from at least one poll and decided to keep
waiting, and two such lines mean at least two polls. The suite already
runs every fixture with a heartbeat of 1 s and a poll of 1 s, so a line
arrives about once a poll. Nothing else is emitted per poll: the marker
and the waiter record are written once, and the temporary record lives
only inside one attempt. **No production change is needed**, and
`scripts/` is not touched.

**This story does not halve the poll.** `POLL=1` and the heartbeat of 1 s
stay. Reason: this story's claim is that the checks no longer depend on a
timed window, and that can be shown with one defect put back. A shorter
poll is a second change with its own risks (the three-way case's
`sleep 2`, the heartbeat assertion, every other race probe of
HARNESS-157), and joining the two is how HARNESS-157 came to four rounds.
Once this lands, a short poll is a small story of its own; `## Notes` says
what it has to decide.

**Shape of the cycle.** As HARNESS-132, the same file's last merged story:
the change is to a suite, so RED makes it and GREEN is a verified no-op.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh run-queue`, and CI runs every suite on the PR.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

- **AC-1 (the hold is an event)** — Given a waiter's tree and its stderr
  file, when the suite's hold is asked to wait, then it returns as soon as
  the waiter's work has started (`started`) or its stderr holds at least
  two lines that begin `run-queue: still queued behind pid ` (`polled`),
  and reports which; when both are true it reports `started`. *Controls,
  each on a fixture file:* a stderr with the queued lines and one
  `still queued` line is not `polled`; a line that holds the same words but
  does not begin with them (two leading spaces) is not counted; a file that
  does not exist counts zero.
- **AC-2 (a hold that saw neither event is red)** — Given a waiter that
  neither starts nor polls twice within the hold's bound, when the hold
  ends, then it reports `neither`, and the assertion the hold makes fails.
  *Control:* a fixture stderr with the queued lines only, no start marker
  and a bound of 1 s reports `neither`.
- **AC-3 (the nine checks use it)** — Given the suite, when it runs, then
  each of the nine "has not started ... over two poll intervals after it
  queued" assertions (C-2) is read directly after a hold on that case's
  waiter, with no fixed sleep between the waiter queuing and the read, and
  directly before each the suite asserts `<label>: precondition: the waiter
  was seen to poll the queue twice before that was read`, which passes only
  on `polled`. *Control:* the baseline has none of the nine precondition titles
  in its `VERBOSE=1` output.
- **AC-4 (the leak is caught every time)** — Given `scripts/run-queue.sh`
  with the defect of C-3 put back (a waiter that stops waiting after one
  poll), when the suite runs beside three other suites
  (`SELFTEST_JOBS=4`), then every one of the nine "has not started ... over
  two poll intervals after it queued" assertions fails, in each of three
  runs. *Control:* the restored tree, run once under the same load, passes
  at its full count.
- **AC-5 (the same assertions)** — Given the suite before and after, when
  both run with `VERBOSE=1`, then every assertion title of the baseline is
  present after, byte for byte, and passes; the executed count is the
  baseline's 1,027 plus only what this story adds; the floor is raised to
  that count and not lowered. *Control:* DV-2's comparison, which fails on
  one missing title.
- **AC-6 (no slower)** — Given one serial CI run of the branch, when the
  suite's time is read, then it is at most 94 s, the 12-07 baseline
  (DV-3). *Control:* a hold that ran to its 60 s bound at one site alone
  would put the suite over 140 s.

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

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The helpers.** Three functions beside `wait_until`, in
`.claude/tests/run-queue.test.sh`. Like `is_queued`, the two that run
inside a `wait_until` loop read the file with builtins only, so a hold
starts no process per 0.2 s poll (HARNESS-132 removed those).

- `polls_seen <errfile>` sets `POLLS` to the number of lines of the file
  that begin `run-queue: still queued behind pid `; 0 for a file that is
  not there. The needle is anchored at the start of the line. The `queued:`
  line does not match it.
- `hold_wait <seconds> <tree> <errfile>` waits with `wait_until <seconds>`
  for `is_started <tree>` or `POLLS >= 2`, then sets `HELD`:
  `started` if the start marker is there (checked first, so it wins when
  both are true), else `polled` if `POLLS >= 2`, else `neither`.
- `hold_polls <label> <tree> <errfile>` calls `hold_wait 60` and then makes
  one assertion, expected `polled`, actual `$HELD`:
  `<label>: precondition: the waiter was seen to poll the queue twice before that was read`.

Why two polls: the assertions' own words are "over two poll intervals after
it queued". Two `still queued` lines are two polls the waiter came back
from and went on waiting; a waiter that leaves after one prints none.

Why the assertion is inside `hold_polls`: a site that loses its hold loses
an executed assertion, and the suite then falls below its floor. That is
what pins the nine sites, and it is why this story adds **no static scan**
of the suite's source. HARNESS-157's scan for fixed sleeps cost two
returns to RED on spellings it could not see.

Why `60`: it is an upper limit, like every other `wait_until 60` beside
these sites, and it is stretched by `WAIT_STRETCH` as they are. A healthy
hold ends after about two polls. It is never lowered to save time.

**C-2. The nine sites (settled: read out).** Lines at `05d349d`. At each,
the fixed sleep is replaced by one `hold_polls` call on the same tree and
stderr file as the `wait_until 60 started_or_queued` line above it, which
stays. Nothing else at the site changes, and no title changes.

| Site | Today | Label | Waiter's tree, stderr |
|---|---|---|---|
| `pair_case` (701), three calls | `sleep 3.5` | `ac1-gg`, `ac1-gs`, `ac1-sg` | `$B`, `$W/$lbl-B.err` |
| live pid (858) | `sleep 2.5` | `AC-5 live` | `$B`, `$W/ac5-live.err` |
| `bypass_case` (912), two calls | `sleep 2.5` | `ac6-wrong-pid`, `ac6-wrong-path` | `$B`, `$W/$lbl.err` |
| `changed_pair` (1166), two calls | `sleep 3.5` | `AC-1 every suite`, `AC-1 subset` | `$t`, `$W/$lbl-B.err` |
| reverse (1233) | `sleep 3.5` | `AC-2 reverse` | `$A`, `$W/ac2r-A.err` |

The nine titles, as `VERBOSE=1` prints them:

    ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
    ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    AC-5 live: the run has not started its work, over two poll intervals after it queued
    ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
    ac6-wrong-path: B has not started its work, over two poll intervals after it queued
    AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued

No other title of the suite ends `over two poll intervals after it queued`,
so `grep -c '^    FAIL .*over two poll intervals after it queued$'` over
one run's output counts exactly these. RED confirms both halves of that
against the suite's real output and corrects the needle here if the FAIL
line is spelled differently.

Not changed: the `sleep 2` of the three-way case (760), which stands before
no "has not started" assertion; `value_case` (1032), whose "has not started"
makes no claim about two polls; the `sleep 600` that holds a live pid
(852); the HARNESS-132 block's own children (596-663); every `wait_until`
and `wait_bounded` bound; `POLL=1` (89); the heartbeat of 1 s (454).

One title's wording is now looser than what happens, and it stays byte
for byte: "AC-3: with a heartbeat of 1 s and A held over 3 s, at least one
still-queued line naming A". A is no longer held for a fixed 3 s. The
assertion is safer than before, because the `ac1-gg` hold returns `polled`
only once two such lines are in the file it reads.

**C-3. The defect, and what must go red (settled: read out).**

    bash scripts/mutate.sh scripts/run-queue.sh '/^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}' -- <command>

It changes one line of `run_queue_acquire`, line 343 at `05d349d`:
`continue` after `sleep "$poll"` becomes `rm -f "$lock"`. The waiter then
removes the holder's lock after its first poll and takes the queue on the
next pass. Checked against main on 2026-12-22 with `sed` to stdout: one
line changes. This is HARNESS-157's probe P-2, unchanged.

With it, all nine titles of C-2 **must** fail, and so must the nine new
precondition assertions (they read `started`). The mutated waiter prints no
`still queued` line, so each hold ends only when the leaking run writes its
start marker, however long that takes up to the bound.

The other four race probes of HARNESS-157 (P-1, P-3, P-4, P-5) are **not**
re-run: this story changes no poll and shortens no window, and each of
those defects makes the waiter start at once, which a hold that also ends
on `started` sees at least as soon as a sleep did.

**C-4. What RED shows.** The suite is both the test and the change, so:

1. RED writes the helper block's assertions (AC-1, AC-2: fixture files
   under `$W`, no fixture run) before the helpers exist, runs the suite,
   and pastes those failures.
2. RED adds the helpers and converts the nine sites. The suite passes.
3. The nine sites are tests corrected while the code they test exists, so
   they are earned by a mutation (`rules.md`): RED runs C-3's command once,
   with `bash scripts/selftest.sh run-queue` as the command and no load
   beside it, and pastes the nine FAIL lines and the restore line into the
   handoff. If fewer than nine are red, RED stops and reports; it does not
   adjust a bound or an assertion to get there.
4. RED reads the new executed count off the run, raises the floor in
   `floors.conf` (line 68) and the pin in `floors.test.sh` (line 170) to
   it, and bumps `.claude/harness/VERSION` to the next release number.

GREEN is a verified no-op: `git diff origin/main...HEAD -- scripts/` is
empty.

**C-5. Baselines (settled).** 1,027 executed assertions (`floors.conf`
line 68). CI serial duration 96, 95 and 94 s on 11-23, 11-30 and 12-07
(audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, ST2-2). Local wall
time is not a criterion: a local run took 360 s on a loaded host.
Expected, not promised: about 2 s a hold on CI in place of 3.5 or 2.5, so
a saving under 10 s.

**C-6. Oracle partition.** AC-1, AC-2, AC-3 and AC-5 are **mechanical**:
pin them exactly. C-2's sites and C-3's expression are **settled**: read
them out, do not redesign the event or tune the count of polls. AC-4 is a
deferred verification (DV-1). AC-6 is a measurement with a **settled**
bound; if it misses, that is an `## Amendments` question, not a reason to
shorten a bound.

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

**DV-1 (AC-4). The leak, three times under load, then the restored tree.**
With C-3's expression applied, every one of C-2's nine titles **must** fail
in each of three runs made while three other suites run beside it:

`` bash scripts/mutate.sh scripts/run-queue.sh '<C-3>' -- bash -c 'for i in 1 2 3; do SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates; done' ``

Then, on the restored tree, one run of the same four suites **must** pass,
`run-queue` at its full count.

RED cannot run this to its end: it is owed on the tree the PR will carry,
and RED's own single run is not under load. **Owner: GATES.** Start it
through `bash scripts/attest.sh --` in the background. Paste, per mutated
run, the `WAIT_STRETCH` line, the nine FAIL lines and the count C-2's
needle gives; then the restore line and the restored run's `run-queue:`
summary line.

If any of the nine is green in any of the three runs, the story's claim is
false as built: stop and return it to the orchestrator with that run's
output for the case. Do not raise a bound, add a sleep or change an
assertion to get to nine.

Why it exists: it is the story's central claim, and the one HARNESS-157
could not meet. Why three runs under load: HARNESS-157's misses were one
run in three, and only under load.

**DV-2 (AC-5). The same assertions.** `VERBOSE=1 bash scripts/selftest.sh
run-queue` on `05d349d` (or the commit RED started from) and on the
story's tree: every baseline title **must** be present after, unchanged.
RED could run it, but it is owed on the tree the PR carries, which a
return to RED would change. **Owner: GATES.** Paste both counts and the
titles added. A comparison, not a mutation.

Why it exists: the user's condition that no assertion is lost, and
HARNESS-158 splits the suite by these titles next.

**DV-3 (AC-6). The measured time.** One `workflow_dispatch` run of
`gates.yml` on the story's branch; its colour-forced step runs the suites
one at a time. The time from `=== run-queue ===` to the next header
**must** be at most 94 s. It cannot run before the branch is pushed.
**Owner: GATES**, once the branch is pushed and before the PR opens
(`gh workflow run gates.yml --ref <branch>`). Paste the run id and the two
timestamps.

Why it exists: it shows an event hold costs no time, and its figure is the
baseline HARNESS-158's AC-5 is measured against.

Budget (`rules.md`, "Mutation work per story"): one mutation, the defect
put back for the central claim, which also earns the nine corrected sites.
It is run once by RED and three times in DV-1, against the one suite that
holds the assertions; the three suites beside it are the load, not more
verification. Not here, each on purpose: HARNESS-157's ten loaded runs of
the unmutated suite (one restored run under load stands in; a hold that
waits for an event cannot be too short, and CI runs the suite again on the
PR), and its other four race probes (C-3 says why).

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

Planned by `bash scripts/plan.sh write HARNESS-172` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-22; no override.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- Halving the poll, or changing `POLL`, the heartbeat or any bound. A later
  story (`## Notes`).
- Any change under `scripts/`. The queue already emits what the hold
  reads. If RED finds it does not, that is a stop and a re-plan, because an
  observable added to `scripts/run-queue.sh` is production work with its
  own criteria.
- The three-way case's `sleep 2` and `value_case`: neither is one of the
  nine.
- A static scan of the suite for fixed sleeps (C-1 says what pins the
  sites instead).
- Rewording any existing title, the AC-3 "held over 3 s" one included.
- Splitting the suite: HARNESS-158.
- HARNESS-157's probes P-1, P-3, P-4 and P-5, and its ten loaded runs.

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


- Planned 2026-12-22, at the user's request, to replace HARNESS-157 (stopped
  the same day). `lead-po`: planned `fable`, resolved Fable 5.2
  (`claude-fable-5-2`); no override.
- Id check before creating the file: no `HARNESS-172` story file, remote
  branch or open PR.
- The contract was read against `main` at `05d349d`. `git log` shows no
  commit to `.claude/tests/run-queue.test.sh` or `scripts/run-queue.sh`
  since HARNESS-145 and HARNESS-140, so HARNESS-157's line numbers for the
  sleeps still hold. Re-check them before RED if `main` has moved.
- What is not known: how reliably the suite on main (`POLL=1`, sleeps of
  3.5 s and 2.5 s) catches C-3's defect under four-way load. It was never
  measured. DV-1 measures the suite after this story only.
- For the later story that shortens the poll. Two `still queued` lines
  take at least two heartbeats, so with the heartbeat at 1 s a hold lasts
  about 2 s whatever the poll is. To make the holds follow a shorter poll,
  that story has to choose the per-poll observable: read from the code and
  not run, `HARNESS_RUN_QUEUE_HEARTBEAT=0` makes every pass after the first
  print a `still queued` line, because the test is `SECONDS - last >= beat`.
  That behaviour is not documented in `scripts/run-queue.sh`'s header and no
  test pins it. Relying on it means documenting and pinning it, which is a
  production change with a criterion of its own. The "AC-3: with a
  heartbeat of 1 s" assertion needs its 1 s kept for the `ac1-gg` case.
