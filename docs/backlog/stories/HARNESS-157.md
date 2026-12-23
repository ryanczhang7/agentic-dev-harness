---
id: HARNESS-157
title: SUPERSEDED by HARNESS-172, not delivered: The run-queue suite polls at half a second and waits half as long, and still catches each race
slug: the-run-queue-suite-polls-at-half-a-seco
epic: 
type: chore
status: superseded
phase: DONE
branch: story/HARNESS-157-the-run-queue-suite-polls-at-half-a-seco
depends_on: []      # none. Stopped and superseded by HARNESS-172; HARNESS-158 now depends on that. It shares the floors files and VERSION with HARNESS-147 to 156 and 160: collisions, which touches: declares
touches: [.claude/tests/run-queue.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the run-queue suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 9, first
half (evidence ST2-2). The decision is settled: halve the run-queue suite's
poll and its fixed waits. The audit's saving is an estimate and is measured
here (AC-6, DV-7).

**Today (main at `6128275`).** `.claude/tests/run-queue.test.sh` takes 94 s
on CI (96, 95, 94 s on 11-23, 11-30 and 12-07) and that did not move when
HARNESS-132 cut its processes, because its time is waiting:

- every fixture run polls the queue once a second (`POLL=1`, line 89);
- ten waits are fixed sleeps sized to that poll, 30.5 s in all: `sleep
  3.5` in `pair_case` (line 701, run three times), `changed_pair` (1166,
  run twice) and the reverse case (1233); `sleep 2.5` in the live-pid case
  (858) and `bypass_case` (912, run twice); `sleep 2` in AC-2 (760).

It is the longest suite, so it is the floor of the four-at-a-time CI
schedule.

**After.** The poll is 0.5 s and each wait is half what it was, except the
one hold that HARNESS-108 AC-3's heartbeat assertion needs, which stays 3 s
for the one case that assertion reads.

**The risk.** These are timing tests, and nine of the ten waits sit in
front of an assertion that something has *not* happened: "B has not started
its work, over two poll intervals after it queued". Such an assertion
cannot fail by being given too little time. It passes sooner. A wait that is
too short turns it into a test that cannot see the race it is there for,
and the suite stays green.

**So the safety checks are these.**

- Every wait is written as poll intervals plus a margin, scaled by the
  host calibration the suite already has (`WAIT_STRETCH`), so a slow host
  gets a longer wait and not a blind one (AC-2).
- No assertion is removed or reworded (AC-3).
- For each race the waits stand in front of, the defect is put back with
  `scripts/mutate.sh` and the assertion is watched to fail: five probes,
  one of them the slow leak that only a long enough wait can catch, and
  that one is run under four-way load (AC-4, DV-1 to DV-5).
- Ten runs in a row under four-way load pass (AC-5, DV-6).

All of that is one-time work at GATES. **Per-run cost added: none.** The
suite gains one static assertion over its own source, a single `awk`.

**Is anything weaker? It must not be.** No production file changes:
`scripts/run-queue.sh` already takes a fractional poll (`sleep "$poll"`).

**Shape of the cycle.** As HARNESS-132, the same file's last story: the
change is to a suite, so RED makes it and GREEN is a verified no-op. Every
changed wait is a test corrected while its implementation exists, which
`rules.md` says is earned by a mutation; DV-1 to DV-5 are those.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh run-queue`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (half the poll)** — Given the suite, when a queue-on fixture run
  is started through `rq_run`, then its environment carries
  `HARNESS_RUN_QUEUE_POLL=0.5`, and `HARNESS_RUN_QUEUE_HEARTBEAT=1` as
  today. *Control:* the baseline file's `POLL=1` fails the assertion that
  reads the constant.
- **AC-2 (every wait is intervals plus a margin, stretched)** — Given the
  suite's source, when its static check reads it, then no line of a case
  holds `sleep` followed by a number: each of the ten waits calls one
  helper with a count of poll intervals and a margin in seconds, and the
  helper sleeps `(intervals x POLL + margin) x WAIT_STRETCH`. The ten
  nominal waits are C-2's, byte for byte. *Controls:* a fixture copy of the
  file with `sleep 3.5` put back at one site gives exactly one line,
  `<line>: a fixed sleep in a queue case`; with `WAIT_STRETCH10=25`, the
  helper's computed wait for (2, 0.75) is 4.4 s (1.75 x 2.5, rounded up to the tenth), not 1.75.
- **AC-3 (the same assertions)** — Given the suite before and after, when
  both run with `VERBOSE=1`, then every assertion title of the baseline is
  present after, byte for byte, and passes; the executed count is the
  baseline's 1,027 plus only what this story adds; the floor is not
  lowered. *Control:* DV-8's comparison, which fails on one missing title.
- **AC-4 (each race is still caught)** — Given `scripts/run-queue.sh` or
  `scripts/selftest.sh` with one defect of C-3 put back, when the suite
  runs, then the assertions C-3 names for that defect fail. Five defects:
  a live holder treated as gone; a waiter that stops waiting after one
  poll; the inherited variables accepted with the wrong pid; a take that is
  not exclusive; a `--changed` run that does not queue. The second is the
  one a wait can be too short for, and it fails in each of three runs made
  under four-way load. *Control:* each probe's restored tree passes.
- **AC-5 (it does not flake)** — Given the changed suite, when it runs ten
  times in a row beside three other suites (`SELFTEST_JOBS=4`), then it
  passes all ten with its full count each time. *Control:* DV-2's three
  runs go through the same loop and are reported red by it, so the loop can
  report a failure.
- **AC-6 (the saving)** — Given the suite's source, when the static check
  sums the ten nominal waits, then the total is at most 17.0 s. *Control:*
  the baseline file sums to 30.5 s and fails. And on one serial CI run of
  the branch the suite takes at most 84 s, against 94 s on 12-07 (DV-7).

## Contract

**Writes:** `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The helper.** `hold_for <intervals> <margin seconds>` beside
`wait_until`, in tenths like `WAIT_STRETCH10`, with one `sleep` and no
other process. `POLL` is held as `POLL10=5` as well, so the arithmetic
stays integer.

**C-2. The ten waits (settled: read out).** Lines at `6128275`.

| Site | Today | After, at stretch 1.0 | Why that much |
|---|---|---|---|
| `pair_case`, the `ac1-gg` call (701) | 3.5 | 3.0, as `hold_for 2 2.0` | AC-3 reads this case's stderr for a still-queued line with a 1 s heartbeat; the audit keeps its "three seconds held" |
| `pair_case`, the other two calls | 3.5 each | 1.75 each, `hold_for 2 0.75` | two intervals and a margin |
| AC-2 (760) | 2 | 1.0, `hold_for 2 0` | both waiters have tried the queue twice; nothing is asserted absent here |
| live pid (858) | 2.5 | 1.25, `hold_for 2 0.25` | |
| `bypass_case`, twice (912) | 2.5 each | 1.25 each | |
| `changed_pair`, twice (1166) | 3.5 each | 1.75 each | |
| reverse (1233) | 3.5 | 1.75 | |
| **Sum** | **30.5** | **16.5** | |

`pair_case` takes the margin as an argument. The HARNESS-132 block's own
children (1 s, 3 s, a 20 s bound, lines 596-663) test the wait helpers
themselves and are not changed. No `wait_until` or `wait_bounded` bound is
lowered: those are upper limits, and shortening one is how a suite starts
to flake.

**C-3. The five defects, and what must go red.** Each through
`bash scripts/mutate.sh <file> '<expression>' -- bash scripts/selftest.sh
run-queue`. RED checks each expression matches exactly one line of the
file as it is then and corrects it here if not.

| Probe | Defect put back | Expression (file `scripts/run-queue.sh` unless named) | Must fail |
|---|---|---|---|
| P-1 | a live holder is treated as gone | `s/^run_queue_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_queue_alive() { return 1; }/` | "AC-5 live: the run has not started its work", "a live pid is never reclaimed", and every `pair_case` "has not started" |
| P-2 | a waiter stops waiting after one poll | `/^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}` | every "has not started ... over two poll intervals" assertion: three in `pair_case`, two in `changed_pair`, the reverse case, the live pid, two in `bypass_case` |
| P-3 | the inherited variables pass with the wrong pid | `s/ && \[ "\$pid" = "\${HARNESS_RUN_QUEUE_PID:-}" \]//` | "ac6-wrong-pid: B queues behind the live holder" and its "has not started" |
| P-4 | the take is not exclusive | `s/^    if ln "\$1" "\$2" 2>\/dev\/null; then$/    if cp -f "$1" "$2" 2>\/dev\/null; then/` | AC-2's "saw no other run in progress as it started" for B or C |
| P-5 | a `--changed` run does not queue | in `scripts/selftest.sh`, the line that takes the queue for a `--changed` run, made a no-op; RED writes the expression | both `changed_pair` "has not started its work while A holds the queue" |

P-2 is the probe of the waits themselves. With it, B takes the queue about
one poll after it queued, so "has not started" is caught only if the wait
outlasts one poll plus B's start-up. That is what halving could lose, so
P-2 is run three times while three other suites run beside it.

**C-4. The static check (AC-2, AC-6).** One function in the suite, one
`awk` over the suite's own source: it reports a numeric `sleep` inside a
case (outside the helpers and the HARNESS-132 block, by line range markers
RED adds), and sums the `hold_for` arguments, counting a call inside a
function once per call of that function. It runs over the real file and
over fixture copies.

**C-5. Baselines (settled).** 1,027 executed assertions
(`floors.conf` line 68). CI serial duration 94 s on 12-07 (run
47886607406), from the audit; DV-7 re-measures the "after" only.
A local run took 360 s on a loaded host (HARNESS-132's GATES note), so
local wall time is not a criterion.

**C-6. Oracle partition.** AC-1, AC-2, AC-3 and AC-6's sum are
**mechanical**. C-2's values are **settled**: read them out, do not tune
them. AC-4 and AC-5 are deferred verifications. AC-6's 84 s is a
measurement on a shared runner: one run, and if it lands between 84 and 94
the saving is real but smaller than planned, which is an `## Amendments`
question, not a reason to cut a wait further.

## Deferred verifications

RED cannot run any of these to their end: the probes are owed on the tree
the PR will carry, and DV-7 needs the branch pushed.

**DV-1 (P-1), DV-3 (P-3), DV-4 (P-4), DV-5 (P-5). The defect put back,
once each.** With C-3's expression applied, the assertions C-3 names
**must** fail, and the restored tree must pass. **Owner: GATES.** One
`mutate.sh` run each against `bash scripts/selftest.sh run-queue`. Paste,
per probe, the failing assertion lines and the restore line here.

**DV-2 (P-2). The slow leak, three times under load.** With P-2's
expression applied, every "has not started ... over two poll intervals"
assertion **must** fail in each of three runs made while three other
suites run beside it:

`` bash scripts/mutate.sh scripts/run-queue.sh '<P-2>' -- bash -c 'for i in 1 2 3; do SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates; done' ``

If any of the nine is green in any of the three runs, the halved wait is
blind to that race on this host: stop, and return it to the orchestrator.
The remedy is a larger margin at that site and never a weaker assertion.
**Owner: GATES.** Paste the nine lines from each run and the restore line.

**DV-6. Ten runs under four-way load.** `SELFTEST_JOBS=4 bash
scripts/selftest.sh run-queue selftest boundaries gates`, ten times in a
row, on the unmutated tree. `run-queue` **must** pass all ten at its full
count. **Owner: GATES.** Start it through `bash scripts/attest.sh --` in
the background. Paste the ten `run-queue:` summary lines and the
`WAIT_STRETCH` each printed.

**DV-7. The measured saving.** One `workflow_dispatch` run of `gates.yml`
on the story's branch; its colour-forced step runs the suites one at a
time. The time from `=== run-queue ===` to the next header **must** be at
most 84 s. **Owner: GATES**, once the branch is pushed and before the PR opens (`gh workflow run gates.yml --ref <branch>`): a PR may not reach REVIEW with this unanswered. Paste the run id and the two timestamps.

**DV-8. The same assertions.** `VERBOSE=1 bash scripts/selftest.sh
run-queue` on the baseline commit and on the story's tree; every baseline
title **must** be present after, unchanged. **Owner: GATES.** Paste both
counts and the titles added. A comparison, not a mutation.

Budget (`rules.md`, "Mutation work per story"): the default is one defect
put back. This story has five, and says why, as that section allows: the
story's whole claim is that five races are still caught after their waits
were halved, each race has a different defect, and no one mutation shows
the other four. Each runs against the one suite. DV-2's three runs are the
only repeats.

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

Planned by `bash scripts/plan.sh write HARNESS-157` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-153 to 160 from the runtime audit, round 2 ("careful" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
## Out of scope

- **Splitting the suite** (HARNESS-158) and **`SELFTEST_JOBS=5` on CI**
  (the audit's step (c), which wants two trial runs of its own).
- **`scripts/run-queue.sh` and the production defaults** (poll 5 s,
  heartbeat 60 s).
- **The HARNESS-132 block's waits**, and every `wait_until` and
  `wait_bounded` bound.
- **An event in place of a wait** (having the waiter record each attempt,
  so a test could wait for "two attempts" and not for time). It would
  remove the risk and needs a production change; a later story if DV-2
  shows the margins are thin.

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

- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- The audit's same-verdict argument was that `WAIT_STRETCH` already absorbs
  a slow host. It does for `wait_until`; the ten fixed sleeps were not
  stretched. AC-2 stretches them, which is why a slower host is safer after
  this story than before, at stretch above 2.
- DV-2 and DV-6 are about two hours of local runs on a loaded host, once.
- **Stopped 2026-12-22 by the user, and superseded by HARNESS-172. Not
  delivered: nothing of this story is on `main`.** After four rounds, its
  timed holds at `POLL=0.5` could not be shown to catch the early-leaving
  waiter under four-way load. HARNESS-172 makes those checks wait for an
  observed event instead, and does not halve the poll. The evidence, every
  round's results and the two adjudications are on the unmerged branch
  `origin/story/HARNESS-157-the-run-queue-suite-polls-at-half-a-seco`, in
  this file as it is there; keep that branch.
- The frontmatter says `phase: DONE` with `status: superseded`, set by hand
  on 2026-12-22. The harness has no "will not be done" phase: `plan.sh`
  and `phase.sh board` read only `phase:`, and DONE is the one value that
  makes them stop recommending a story and drop it from `conflicts` and
  `waves`. `status:` and the title carry what is true. It never left
  PLANNED on `main`, so it has no gate record, and none is owed.
