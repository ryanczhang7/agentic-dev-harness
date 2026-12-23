---
id: HARNESS-157
title: The run-queue suite polls at half a second and waits half as long, and still catches each race
slug: the-run-queue-suite-polls-at-half-a-seco
epic: 
type: chore
status: in-progress
phase: GATES
branch: story/HARNESS-157-the-run-queue-suite-polls-at-half-a-seco
depends_on: []      # none. HARNESS-158 depends on this one. It shares the floors files and VERSION with HARNESS-147 to 156 and 160: collisions, which touches: declares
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
  sums the ten nominal waits, then the total is at most 17.5 s. *Control:*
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

*Amended in RED (2026-12-21):* the margin is read in **hundredths**, not
tenths: C-2's margins 0.75 and 0.25 are not whole tenths. The helper is two
functions: `hold_len <intervals> <margin>` sets `HOLD_S` to
`(intervals x POLL10 x 10 + margin in hundredths) x WAIT_STRETCH10`
thousandths, rounded **up** to the tenth (AC-2's 4.4 s); `hold_for` calls it
and runs the one `sleep "$HOLD_S"`. Rounding up means a stretch-1.0 wait of
1.75 s sleeps 1.8 s and 1.25 s sleeps 1.3 s; the nominal values C-2 and
AC-6 sum are unchanged.

**C-2. The ten waits (settled: read out).** Lines at `6128275`.

| Site | Today | After, at stretch 1.0 | Why that much |
|---|---|---|---|
| `pair_case`, the `ac1-gg` call (701) | 3.5 | 3.0, as `hold_for 2 2.0` | AC-3 reads this case's stderr for a still-queued line with a 1 s heartbeat; the audit keeps its "three seconds held" |
| `pair_case`, the other two calls | 3.5 each | 1.75 each, `hold_for 2 0.75` | two intervals and a margin |
| AC-2 (760) | 2 | 1.0, `hold_for 2 0` | both waiters have tried the queue twice; nothing is asserted absent here |
| live pid (858) | 2.5 | 1.25, `hold_for 2 0.25` | |
| `bypass_case`, twice (912) | 2.5 each | 1.75 each, `hold_for 2 0.75` (AM-1; was 1.25, `hold_for 2 0.25`) | DV-2 found 0.25 too short for the race under load |
| `changed_pair`, twice (1166) | 3.5 each | 1.75 each | |
| reverse (1233) | 3.5 | 1.75 | |
| **Sum** | **30.5** | **17.5** (AM-1; was 16.5) | |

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
| P-5 | a `--changed` run does not queue | **file `scripts/run-lock.sh`** (amended in RED): `s/^    "scripts\/selftest.sh --changed"\|"scripts\/selftest.sh --changed "\*) return 0 ;;$/    "scripts\/selftest.sh --changed"\|"scripts\/selftest.sh --changed "*) return 1 ;;/` - see the note below the table | both `changed_pair` "has not started its work while A holds the queue" |

*Amended in RED (2026-12-21), P-5:* `scripts/selftest.sh` has no line that
takes the queue for a `--changed` run. It calls `run_lock_acquire "$ROOT"
"scripts/selftest.sh${*:+ $*}"` (line 629) for every run, and whether that
run queues is decided by `run_lock_queues` in `scripts/run-lock.sh`, line
139, the `--changed` arm. The fixture trees copy the real `scripts/`, so
mutating that arm is the defect. In the table cell the two `|` in the
expression are written `\|` for the markdown table only; the expression
mutate.sh takes has a bare `|`:

    s/^    "scripts\/selftest.sh --changed"|"scripts\/selftest.sh --changed "\*) return 0 ;;$/    "scripts\/selftest.sh --changed"|"scripts\/selftest.sh --changed "*) return 1 ;;/

Each of the five expressions was run through `sed -e` to stdout against the
file as it is now (no file written) and changes exactly one line: P-1
`run-queue.sh:207`, P-2 `:343` (`continue` -> `rm -f "$lock"`), P-3 `:297`,
P-4 `:251`, P-5 `run-lock.sh:139`.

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

*Amended in RED (2026-12-21):* **one** marker, not a range. The helpers and
the HARNESS-132 block are both above the first queue case, so the scan
reads from the line that begins `# === queue cases (HARNESS-157 C-4)` to the
end of the file; a copy with no marker prints `no queue-case marker`, so the
scan cannot pass by finding nothing. Two more readings, each a decision a
reviewer should see:

- **Only a pid holder is exempt: `sleep N & <name>=$!`.** Line 852 at
  `6128275`, `sleep 600 & SP=$!; BG="$BG $SP"`, holds a live pid for AC-5's
  live case; it is not one of the ten waits (the ADJUDICATE ruling in
  `## Notes`: AC-2 means the ten waits). Every other numeric sleep is a wait
  and is reported and summed, backgrounded or not: `sleep 3 & wait`,
  `sleep 3 & wait $!`, `sleep 3 &` with `wait` on the next line, `sleep 3&
  wait`, `sleep 3 &> /dev/null`, `sleep 2 && x`, and a number with no
  leading digit, `sleep .5`. A line in a queue case that waits for a
  holder's pid (`wait "$<name>"`, `wait $<name>`, `${<name>}`) with no
  `kill` of that pid earlier on the same line is reported as `<line>: a wait
  for the sleep held in $<name>, in a queue case`; the real
  `kill "$SP" 2>/dev/null; wait "$SP" 2>/dev/null` passes.
  *Amended again in RED (2026-12-21), with the reason:* the first version
  exempted any `sleep N &` not followed by a second `&`, and the
  adjudication showed that lets real waits through unreported and unsummed
  (each shape above, and the same inside a called function), and that
  `sleep .5` was not read as a number. Controls pin each shape.
- **The sum counts fixed sleeps too**, so the baseline file reads as 30.5 s
  (AC-6's control) and not as 0. `hold_for`'s nominal value uses the file's
  own `POLL=` line; a `"$k"` argument is read from the k-th word of each call
  line, which is how `pair_case`'s margin is counted.
- *Amended in RED, R-1 (2026-12-21), with the reason (diff review round 1,
  finding 1):* a one-line function definition (braces balanced on the line,
  a trailing comment allowed) has its in-line body read as its body, and a
  wait or a call is read in any command of a line, not only the first word.
  A wait inside a loop counts once. See `## Regressions`, R-1.
- *Amended in RED, R-2 (2026-12-22), with the reason (diff review round 2,
  findings 1 and 2):* a line naming both a fixed sleep and `hold_for` is
  read as its fixed sleep (the sleep is looked for first), and a one-line
  function that calls a function with waits counts them once where it is
  defined, as a multi-line one does. See `## Regressions`, R-2.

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

### Results (GATES, 2026-12-21, tree 57303db)

All eight are met. Every mutation ran through `mutate.sh` against the
command DV names; each restore is verified byte-for-byte, and
`bash scripts/mutate.sh --check` afterwards printed: no stranded mutation.

**DV-1 (P-1, `run-queue.sh:207`).** `run-queue: 788 passed, 257 failed`.
The assertions C-3 names, among the failures:

```
    FAIL AC-5 live: and one starting line, since it had printed the queued lines
    FAIL AC-5 live: and the lock is byte-identical: a live pid is never reclaimed
    FAIL AC-5 live: it names the live pid as what it waits behind
    FAIL AC-5 live: it prints no reclaim line while the pid lives
    FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
    FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-gg: B's work records, as it starts, that A's had finished
    FAIL ac1-gg: B's work saw no other run in progress as it started
    FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-gs: B's work records, as it starts, that A's had finished
    FAIL ac1-gs: B's work saw no other run in progress as it started
    FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-sg: B's work records, as it starts, that A's had finished
    FAIL ac1-sg: B's work saw no other run in progress as it started
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T170621Z.31838.bak) ===
```

**DV-3 (P-3, `run-queue.sh:297`).** `run-queue: 1043 passed, 2 failed`,
exactly the two C-3 names:

```
    FAIL ac6-wrong-pid: B queues behind the live holder
    FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T174141Z.82456.bak) ===
```

**DV-4 (P-4, `run-queue.sh:251`).** `run-queue: 826 passed, 219 failed`.
AC-2's "saw no other run in progress as it started", for B and C:

```
    FAIL AC-2: B's work saw no other run in progress as it ended
    FAIL AC-2: B's work saw no other run in progress as it started
    FAIL AC-2: C's work saw no other run in progress as it ended
    FAIL AC-2: C's work saw no other run in progress as it started
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T174603Z.98826.bak) ===
```

**DV-5 (P-5, `run-lock.sh:139`).** `run-queue: 1018 passed, 27 failed`.
Both `changed_pair` "has not started" assertions:

```
    FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261221T183024Z.149100.bak) ===
```

**DV-2 (P-2, `run-queue.sh:343`), three runs under four-way load.** All
nine "over two poll intervals" assertions failed in every run (27 of 27
lines; the count per title is the left column). `boundaries`, `gates` and
`selftest` passed in each run beside it. No margin needs widening.

```
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 958 passed, 87 failed
selftest: 538 passed, 0 failed
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 962 passed, 83 failed
selftest: 538 passed, 0 failed
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 959 passed, 86 failed
selftest: 538 passed, 0 failed
      3     FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued
      3     FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
      3     FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL ac6-wrong-path: B has not started its work, over two poll intervals after it queued
      3     FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T184507Z.168891.bak) ===
```

**DV-6, ten runs under four-way load, unmutated.** Attested: log
`.claude/state/attest-logs/20261221T193649Z.506086.log`, exit 0, and
`attest.sh check` on the command answers `fresh`. All 40 suite summaries
are `0 failed`. Every run printed `WAIT_STRETCH 1.3`.

```
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
run-queue: 1045 passed, 0 failed
```

**DV-7, the measured saving.** `workflow_dispatch` run 50852343157 of
`gates.yml` on head 02e9ef9, conclusion success. In the colour-forced
step, run-queue took 74.0 s against the 84 s bound:

```
2026-12-21T17:06:50.0199994Z === run-queue ===
2026-12-21T17:08:04.0292178Z run-queue: 1045 passed, 0 failed
2026-12-21T17:08:04.0292467Z === security-audit ===
```

**DV-8, the same assertions.** `VERBOSE=1 bash scripts/selftest.sh
run-queue` gave 1027 at 05d349d and 1045 on the story tree. No baseline
title is missing. The only two baseline lines without an exact match
differ in nothing but a pid embedded in the title: `run-queue.lock.31217`
before and `.505646` after. The 18 titles added are all HARNESS-157's:

```
    ok   HARNESS-157 AC-1: POLL10 is POLL in tenths
    ok   HARNESS-157 AC-1: a queue-on run started through rq_run carries HARNESS_RUN_QUEUE_POLL=0.5 and HARNESS_RUN_QUEUE_HEARTBEAT=1
    ok   HARNESS-157 AC-1: the suite's POLL constant, which rq_run gives every queue-on run, is 0.5 seconds
    ok   HARNESS-157 AC-2 control: precondition: the copy differs from this file in exactly one line, the reverse case's wait put back as sleep 3.5
    ok   HARNESS-157 AC-2 control: the scan of that copy gives exactly one line, <line>: a fixed sleep in a queue case
    ok   HARNESS-157 AC-2: hold_len 2 0.75 at WAIT_STRETCH 1.0 is 1.8 s: rounded up, never under the nominal 1.75
    ok   HARNESS-157 AC-2: hold_len 2 0.75 at WAIT_STRETCH 2.5 is 4.4 s: (2 x 0.5 + 0.75) x 2.5, rounded up to the tenth, not 1.75
    ok   HARNESS-157 AC-2: hold_len 2 2.0 at WAIT_STRETCH 1.0 is 3.0 s: ac1-gg's hold, the three seconds AC-3's heartbeat assertion reads
    ok   HARNESS-157 AC-2: no line of a queue case holds a fixed numeric sleep: each wait is a hold_for
    ok   HARNESS-157 AC-2: the ten waits of the queue cases, in call order, are C-2's nominal seconds
    ok   HARNESS-157 AC-6 control: and that copy's waits sum to 18.25 s, over 17.00
    ok   HARNESS-157 AC-6: the ten nominal waits sum to C-2's 16.50 s
    ok   HARNESS-157 AC-6: the ten nominal waits sum to at most 17.00 s (30.50 s before)
    ok   HARNESS-157 C-1: hold_for starts one process, its sleep, and no other
    ok   HARNESS-157 C-4 control: a copy without the queue-case marker is reported, never scanned as empty
    ok   HARNESS-157 C-4 control: and that copy sums 16.50 + 2.5 + 3 + 3 + 0.5 + 2 x 3 (the function called twice) = 31.50, the holder not counted
    ok   HARNESS-157 C-4 control: only a pid holder, sleep N & <name>=$!, is exempt: sleep 2.5 &&, sleep 3 & wait, sleep 3 &> /dev/null, sleep .5, an unkilled wait for the holder and sleep 3& wait in a function are each reported
    ok   HARNESS-157 C-4 control: the real holder, sleep 600 & SP=$!, and its kill-then-wait are in a queue case and are not reported
```


### Results after R-1 (GATES, 2026-12-22, tree cd3b810)

R-1 changed the test file, so every DV was run again on the tree the PR
carries, with the same commands as the first round. All eight are met
again. The first round's results above stand as history. DV-8's
"before" log is reused, because the baseline commit is unchanged. After
the sequence, `mutate.sh --check` printed: no stranded mutation.

```
DV1:
run-queue: 791 passed, 257 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T224755Z.460.bak) ===
DV3:
run-queue: 1046 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T231822Z.54553.bak) ===
DV4:
run-queue: 829 passed, 219 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261221T233437Z.75106.bak) ===
DV5:
run-queue: 1021 passed, 27 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261222T002655Z.135101.bak) ===
DV-3 failures (exactly C-3's two, plus the floor):
    FAIL ac6-wrong-pid: B queues behind the live holder
    FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
FAIL run-queue  did 1046 units of work, below the floor of 1048 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
DV-4 C-3 assertions:
    FAIL AC-2: B's work saw no other run in progress as it ended
    FAIL AC-2: B's work saw no other run in progress as it started
    FAIL AC-2: C's work saw no other run in progress as it ended
    FAIL AC-2: C's work saw no other run in progress as it started
DV-5 C-3 assertions:
    FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
DV-1 C-3 assertions:
    FAIL AC-5 live: and the lock is byte-identical: a live pid is never reclaimed
    FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
    FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
DV-2 (three runs under load; nine titles x 3 = 27 of 27 red):
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 960 passed, 88 failed
selftest: 538 passed, 0 failed
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 965 passed, 83 failed
selftest: 538 passed, 0 failed
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 965 passed, 83 failed
selftest: 538 passed, 0 failed
      3     FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued
      3     FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
      3     FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3     FAIL ac6-wrong-path: B has not started its work, over two poll intervals after it queued
      3     FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261222T003106Z.152087.bak) ===
DV-6 (attested, log .claude/state/attest-logs/20261222T012318Z.490952.log, exit 0, 8388 s, check: fresh; all 40 suite summaries 0 failed; WAIT_STRETCH 1.3 in all ten):
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
run-queue: 1048 passed, 0 failed
DV-7: workflow_dispatch run 50918117196 on d7124ae, conclusion success; 75.9 s against 84:
2026-12-21T22:55:33.4399000Z === run-queue ===
2026-12-21T22:56:49.3607097Z run-queue: 1048 passed, 0 failed
2026-12-21T22:56:49.3617348Z === security-audit ===
DV-8: 1027 titles at 05d349d, 1048 now. None is missing (the only two inexact
baseline lines differ only by the pid in run-queue.lock.<pid>). 21 HARNESS-157
titles are added: the first round's 18 plus R-1's 3 controls.
```

The R-1 open item: the HARNESS-111 `changed_pair "AC-1 every suite"` failure
seen once in R-1's first M-1 run did not recur. All ten DV-6 runs passed at
1048, as did every unmutated run since; its cause is still not known.

**Results after R-2** (GATES, 2026-12-22, tree 0fe1445, commit f4741a6). DV-1, DV-3, DV-4, DV-5, DV-6, DV-7 and DV-8 are met. **DV-2 is not met:** in the first of its three runs, the `ac6-wrong-pid` and `ac6-wrong-path` "has not started ... over two poll intervals" assertions passed (25 of 27 red). In that run each case went red on its next assertion, "the holder's lock is byte-identical": the lock had been taken by B (pid 164714), so the leak happened, and the "has not started" read came before B wrote its start marker. Under DV-2's own rule this is the halved wait being blind at that site, and its remedy is a larger margin there (R-3).

```
DV-1:
=== mutate: scripts/run-queue.sh (1 line(s) changed by s/^run_queue_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_queue_alive() { return 1; }/) ===
run-queue: 794 passed, 257 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261222T163927Z.428.bak) ===
DV-3:
=== mutate: scripts/run-queue.sh (1 line(s) changed by s/ && \[ "\$pid" = "\${HARNESS_RUN_QUEUE_PID:-}" \]//) ===
run-queue: 1049 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261222T174253Z.67010.bak) ===
DV-4:
=== mutate: scripts/run-queue.sh (1 line(s) changed by s/^    if ln "\$1" "\$2" 2>\/dev\/null; then$/    if cp -f "$1" "$2" 2>\/dev\/null; then/) ===
run-queue: 832 passed, 219 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261222T175427Z.85510.bak) ===
DV-5:
=== mutate: scripts/run-lock.sh (1 line(s) changed by s/^    "scripts\/selftest.sh --changed"|"scripts\/selftest.sh --changed "\*) return 0 ;;$/    "s
run-queue: 1024 passed, 27 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261222T182415Z.132794.bak) ===
DV-2 (P-2, three runs under four-way load), per-run summaries:
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 970 passed, 81 failed
selftest: 536 passed, 2 failed
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 970 passed, 81 failed
selftest: 538 passed, 0 failed
boundaries: 751 passed, 0 failed
gates: 1242 passed, 0 failed
run-queue: 968 passed, 83 failed
selftest: 538 passed, 0 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261222T182813Z.149323.bak) ===
DV-2 "over two poll intervals" failures, all three runs (25 of 27):
      3 FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
      3 FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
      3 FAIL AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued
      3 FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
      3 FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3 FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
      3 FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
      2 FAIL ac6-wrong-path: B has not started its work, over two poll intervals after it queued
      2 FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
DV-2 run 1, the two cases that stayed green on that title (log lines 364-375):
    FAIL ac6-wrong-pid: the holder's lock is byte-identical
    FAIL ac6-wrong-path: the holder's lock is byte-identical
DV-6: attest log .claude/state/attest-logs/20261222T192610Z.491780.log, WAIT_STRETCH 1.4, record fresh:
     10 run-queue: 1051 passed, 0 failed
DV-7: workflow_dispatch run 51112216340 on f4741a6, conclusion success; 73.2 s against 84:
2026-12-22T16:46:06.7351935Z === run-queue ===
2026-12-22T16:47:19.9169604Z === security-audit ===
DV-8: against 05d349d, the only missing lines are the two pid-bearing HARNESS-140 titles:
    ok   HARNESS-140 AC-1: afterwards the lock path is a directory holding exactly the planted run-queue.lock.31217
    ok   HARNESS-140 AC-1: precondition: the real ln then exited non-zero, once (the planted run-queue.lock.31217 was in its way)
added: 26 lines, 24 of them HARNESS-157 titles (21 + R-2's 3); the other 2 are the same two titles with today's pids
```

**Re-verification after R-3, by the user's decision (2026-12-22):** R-3 changes one margin and nothing else, so only DV-2 (the check that failed), DV-6 (the ten loaded runs), DV-7 (CI timing) and DV-8 (titles) run again. DV-1, DV-3, DV-4 and DV-5 put back defects whose catching assertions R-3 does not touch, and their round-3 results above stand.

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

- **AM-1 (AC-6).** AC-6 said: "Given the suite's source, when the static
  check sums the ten nominal waits, then the total is at most 17.0 s." It
  now says the same with **17.5 s** in place of 17.0 s. Nothing else in
  AC-6 changes: the baseline control (30.5 s, fails) and the CI bound (at
  most 84 s, DV-7) stand. With it, C-2's `bypass_case` row becomes 1.75 s
  each, `hold_for 2 0.75`, and C-2's sum 17.5.
  **Why.** DV-2 was not met on tree 0fe1445 ("Results after R-2"): in run 1
  of 3 under P-2, `ac6-wrong-pid` and `ac6-wrong-path` passed "B has not
  started its work, over two poll intervals after it queued" while the next
  assertion, "the holder's lock is byte-identical", failed with the lock
  already B's. The leak had happened inside the wait and the 1.25 s wait
  ended before B wrote its start marker. DV-2's own text names the remedy,
  "a larger margin at that site and never a weaker assertion"; the two
  `bypass_case` calls at `hold_for 2 0.75` add 2 x 0.5 s, so the ten waits
  sum to 17.5 s and the 17.0 s cap cannot hold. The cap was derived from
  C-2's sum (16.5) plus half a second, not from a user-facing budget: the
  saving AC-6 claims is still 13.0 s of 30.5 nominal, and the CI bound that
  measures it is untouched (73.2 s last measured, about 1.3 s more at CI's
  stretch, against 84 s).
  **Why not the margin that fits the cap (0.5, sum exactly 17.0).** No run
  has measured a 0.5 margin at any site; 0.75 is the margin of the five
  other two-interval sites, all red in all three runs of the same log. A
  margin chosen to fit the cap rather than the race would spend another
  loaded DV-2 round to find out, with no slack left in AC-6 if it missed.
  **Evidence.** `## Deferred verifications`, "Results after R-2" (the
  25-of-27 block and "DV-2 run 1, the two cases that stayed green"); raw
  log `h157-r3-dv2.log`, lines 355-380 for run 1, lines 1175-1188 and
  1966-1983 for the same two cases red in runs 2 and 3.
  **Approved by the user, 2026-12-22**, from three options put to them (0.5
  within the cap; 0.75 with the cap at 17.5; back to 2.5 with the cap at
  19.0): 0.75 with the cap at 17.5.
  **Judgement: upheld.** (a) The evidence shows the wait, not another
  defect: the mutation was applied and restored byte-for-byte, the same two
  titles are red in runs 2 and 3, and in run 1 the lock read immediately
  after the green assertion carries B's pid and a fresh `started` stamp, so
  the only thing missing at the read was B's marker. (b) The assertion is
  right and stays byte-identical; only the margin moves, as DV-2 requires.
  (c) The cap moves by exactly the two margins and no further. Not
  established, and not part of this amendment: the live-pid site keeps
  `hold_for 2 0.25`, the same margin that missed here; it was red in all
  three runs, and the DV-2 re-run after R-3 is what judges it.
- **Adjudicated AM-1:** `fable` (resolved Fable 5.2, `claude-fable-5-2`), 2026-12-22, read the raw DV-2 log independently of the claimant's summary: run 1 (WAIT_STRETCH 1.3) has 7 of the 9 "has not started" titles red and the two `bypass_case` titles absent from the failures, with "the holder's lock is byte-identical" red for both and the lock naming pids 164714 and 165146 with `started` 18:30:21Z and 18:30:25Z in B's tree; runs 2 and 3 have all 9 red; the mutation's restore line is verified byte-for-byte. Recomputed the ten nominal waits from the suite's call sites at 0fe1445 by hand: 16.50 s now, 17.50 s with both `bypass_case` margins at 0.75. No loaded mutation run was repeated: a clean repeat would not refute a 1-in-3 miss.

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
- RED (2026-12-21): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- ADJUDICATE (2026-12-21), AC-2 reading claim: `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Rejected: reading (a) holds, no amendment (see `## Notes`).
- DIFF-REVIEW (2026-12-21), round 1: `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. One Should-fix routed RED (R-1); `Verdict: Ship.`
- RED R-1 edits (2026-12-21): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. Edits only, no runs, because the old `--changed` self-test held the run lock. Added 3 controls; floor 1045 -> 1048.
- DIFF-REVIEW (2026-12-22), round 2: `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. `Verdict: fix 1 first.` One Must-fix and one Should-fix, both routed RED (R-2).
- RED R-2 (2026-12-22): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. Two dispatches (edits while the old self-test held the lock, then runs). Added 3 controls; floor 1048 -> 1051; M-4 and M-5 earned.
- ADJUDICATE (2026-12-22), AM-1 (AC-6 cap 17.0 -> 17.5): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Upheld; the user had chosen this option.
- RED R-3 (2026-12-22): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. bypass_case margin 0.25 -> 0.75 and the pins it moves; floor stays 1051; one earning mutation (7 red, restored).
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

All in `.claude/tests/run-queue.test.sh`. The change is to the suite itself,
so RED makes all of it and GREEN is a verified no-op (Context, "Shape of the
cycle"). Level: a static `awk` over the suite's own source for what is a
property of the text (AC-1's constant, AC-2, AC-6's sum), and one queue-on
fixture run for what is a property of a run (AC-1's environment).

| AC | Test (describe "HARNESS-157 ...") | Level | Oracle (C-6) |
|---|---|---|---|
| AC-1 | `h157_source_checks`: the file's `POLL=` reads 0.5 | static | mechanical |
| AC-1 | `POLL10` is `POLL` in tenths (`0.5 5`) | in-shell | mechanical |
| AC-1 | a queue-on run through `rq_run` sees `HARNESS_RUN_QUEUE_POLL=0.5`, `HARNESS_RUN_QUEUE_HEARTBEAT=1` | fixture run | mechanical |
| AC-2 | no foreground numeric `sleep` below the queue-case marker | static | mechanical |
| AC-2 | the ten waits, in call order, are C-2's: `3.00 1.75 1.75 1.00 1.25 1.75 1.75 1.75 1.75 1.75` (R-3: was `... 1.25 1.25 1.25 ...`) | static | settled, read out |
| AC-2 | `hold_len 2 0.75` at stretch 2.5 is 4.4; at 1.0 is 1.8; `hold_len 2 2.0` at 1.0 is 3.0 | in-shell | mechanical |
| AC-2 / C-1 | `hold_for` starts one process, its `sleep` (a `bash -x` trace, `trace_externals`) | in-shell | mechanical |
| AC-2 control | a copy with the reverse case's wait put back as `sleep 3.5`: exactly one differing line (precondition), and exactly one report, `<line>: a fixed sleep in a queue case` | static, fixture | mechanical |
| AC-6 control | that copy sums to 19.25 s, over 17.50 (R-3: was 18.25, over 17.00) | static, fixture | mechanical |
| C-4 control | a copy without the marker prints `no queue-case marker` | static, fixture | mechanical |
| C-4 control | a copy with twelve lines appended: of a holder `sleep 600 & h157_p=$!`, `sleep 2.5 && :`, `sleep 3 & wait`, `sleep 3 &> /dev/null`, `sleep .5`, a kill-then-wait for the holder, a bare `wait "$h157_p"`, and `sleep 3& wait $!` in a function called twice, exactly the six waits are reported, and the copy sums to 32.50 (R-3: was 31.50) | static, fixture | mechanical |
| C-4 control | the real holder `sleep 600 & SP=$!; ...` and `kill "$SP" ...; wait "$SP" ...` are below the marker, and the real file reports nothing | static | mechanical |
| AC-6 | the nominal sum is 17.50, and at most 17.50 (R-3, AM-1: was 16.50, at most 17.00) | static | mechanical |
| AC-3 | no test of its own here: the ten waits change, no title is added to or removed from an existing case; DV-8 compares the titles at GATES | - | deferred |
| AC-4, AC-5, AC-6's 84 s | DV-1..DV-7, at GATES | - | deferred |

Eighteen new assertions; the floor goes 1027 -> 1045 in `floors.conf` and
`floors.test.sh`.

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

Written by the test-developer, 2026-12-21. Dispatched on `opus`; resolved to
Opus 5.5 (`claude-opus-5-5`); no override was stated in the brief.

**What GREEN does: nothing.** This is a chore whose change is the suite (as
HARNESS-132): RED wrote the whole change, the suite is green on this tree,
and no production file changes (`scripts/run-queue.sh` already takes a
fractional poll). GREEN confirms the run below on the tree it receives and
writes nothing.

**Command.**

    bash scripts/attest.sh -- bash scripts/selftest.sh run-queue floors

Result on this tree, after the adjudicated narrowing of C-4 (Windows host,
local, `WAIT_STRETCH 1.3`, 268 s):

    run:      2026-12-21T16:38:41Z
    command:  bash scripts/selftest.sh run-queue floors
    tree:     57303db4ed8028a5aa733726efec72a2c0bd3913
    status:   ok
    exit:     0
    duration: 268s
    last:     2 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261221T163841Z.179.log

    floors: 9 passed, 0 failed
      WAIT_STRETCH 1.3
    run-queue: 1045 passed, 0 failed
    assertion floors: all 2 suite(s) met their declared floor (1054 assertions executed, 1054 declared).

    bash scripts/attest.sh -- bash scripts/gates.sh --fast
    exit:     0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261221T164317Z.20430.log

(The first RED run, before the narrowing, was `run-queue: 1043 passed, 0
failed`, log `.claude/state/attest-logs/20261221T162241Z.646.log`, on a tree
that no longer exists.)

The other six suites `selftest-needed.sh --suites` selects for this diff
(doctor, grep-count, lib, shipped-docs, sigpipe, worktree), also attested:

    bash scripts/attest.sh -- bash scripts/selftest.sh doctor grep-count lib shipped-docs sigpipe worktree
    exit:     0
    last:     6 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261221T164429Z.29995.log

Every gate in `project.conf` is unconfigured, so `--fast` judges nothing
here; the suite is the artifact (Context, "The gate that fails").

**Watched to fail: the new static assertions over the baseline text.** The
five assertions of `h157_source_checks` were run, as the suite defines them,
over the baseline file (`git show HEAD:.claude/tests/run-queue.test.sh`,
the text at `6128275` for these lines) with the one marker line inserted
before `# The status each kind of full run has alone` - without it the scan
prints `no queue-case marker` for all four region checks, which is red, but
for the wrong reason. The driver (scratchpad, so restated here) sources
`_lib.sh`, `eval`s the suite's lines from `# h157_scan <file> <what>` up to
`describe "HARNESS-157`, and calls `h157_source_checks <file>`:

    h157_source_checks over .../baseline-marked.sh
        poll=1 | sleeps=[702: ...;761: ...;859: ...;913: ...;1167: ...;1234: ...;] | waits=[3.50 3.50 3.50 2.00 2.50 2.50 2.50 3.50 3.50 3.50] | sum=30.50
      FAIL HARNESS-157 AC-1: the suite's POLL constant, which rq_run gives every queue-on run, is 0.5 seconds
           expected: 0.5
           actual:   1
      FAIL HARNESS-157 AC-2: no line of a queue case holds a fixed numeric sleep: each wait is a hold_for
           expected:
           actual:   702: a fixed sleep in a queue case
           761: a fixed sleep in a queue case
           859: a fixed sleep in a queue case
           913: a fixed sleep in a queue case
           1167: a fixed sleep in a queue case
           1234: a fixed sleep in a queue case
      FAIL HARNESS-157 AC-2: the ten waits of the queue cases, in call order, are C-2's nominal seconds
           expected: 3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75
           actual:   3.50 3.50 3.50 2.00 2.50 2.50 2.50 3.50 3.50 3.50
      FAIL HARNESS-157 AC-6: the ten nominal waits sum to C-2's 16.50 s
           expected: 16.50
           actual:   30.50
      FAIL HARNESS-157 AC-6: the ten nominal waits sum to at most 17.00 s (30.50 s before)
           expected: yes
           actual:   no (30.50)
    h157-controls: 0 passed, 5 failed

The six reported lines are the baseline's 701, 760, 858, 912, 1166 and 1233,
one later for the inserted marker; `sleep 600 &` (852) is not reported. The
same five over the new file: `5 passed, 0 failed`.

**Controls: expected and measured.** "In suite" = asserted in the 1045, green
in the run above. "Outside" = the same function called directly on this tree.

| Control | Expected | Baseline / candidate | Measured |
|---|---|---|---|
| AC-1 `POLL` (static) | 0.5 | baseline `POLL=1` | baseline 1 (red); new 0.5 |
| AC-1 environment of a queue-on `rq_run` | `0.5 1` | - | in suite, green |
| AC-2 fixed sleeps in queue cases | none | baseline: 6 lines | baseline 6 (red); new none |
| AC-2 copy with reverse wait put back as `sleep 3.5` | exactly one line, `<n>: a fixed sleep in a queue case` | - | outside: `1409: a fixed sleep in a queue case`, the only differing line (1409); in suite, green |
| AC-2 `hold_len 2 0.75` at stretch 2.5 | 4.4 (not 1.75) | - | outside: 4.4; in suite, green |
| `hold_len 2 0.75` / `2 2.0` / `2 0` / `2 0.25` at stretch 1.0 | 1.8 / 3.0 / 1.0 / 1.3 | - | outside: 1.8 / 3.0 / 1.0 / 1.3 |
| the same at stretch 1.3 (this run's) | - | - | 2.3 / 3.9 / 1.3 / 1.7 |
| the same at stretch 4.0 (the cap) | - | - | 7.0 / 12.0 / 4.0 / 5.0 |
| C-1 `hold_for` processes | `1 sleep=1` | - | in suite, green |
| AC-6 sum | <= 17.00 | baseline 30.50 | baseline 30.50 (red); new 16.50 |
| AC-6 sum of the `sleep 3.5` copy | 18.25, over 17.00 | - | outside: 18.25; in suite, green |
| C-4 copy without the marker | `no queue-case marker` | - | outside: that line; in suite, green |
| C-4 copy + twelve lines (L = 3032, lines L+1..L+12) | exactly L+2, L+3, L+4, L+5 (fixed), L+7 (unkilled wait for the holder), L+9 (in the function); not L+1 (holder) nor L+6 (kill-then-wait) | first version's exemption: missed L+3, L+4, L+5, L+7, L+9 | outside: `3034`, `3035`, `3036`, `3037` `: a fixed sleep in a queue case`, `3039: a wait for the sleep held in $h157_p, in a queue case`, `3041: a fixed sleep in a queue case` |
| Sum of that copy | 31.50 (16.50 + 2.5 + 3 + 3 + 0.5 + 2 x 3) | - | outside: 31.50; waits `... 2.50 3.00 3.00 0.50 3.00 3.00` |
| Real holder and kill-then-wait | below the marker, not reported | - | outside: `yes yes`, real file reports nothing |
| Probe on a copy: real wait line with its `kill` removed | reported | - | outside: `1102: a wait for the sleep held in $SP, in a queue case` |
| Probe on a copy: real holder made `sleep 600 & wait; SP=$!` | reported | - | outside: `1090: a fixed sleep in a queue case`, sum 616.50 |

Note what changed in behaviour: the old fixed sleeps were **not**
stretched, and the new waits are. At this run's 1.3 the ten waits total
21.8 s, not 16.5; at the 4.0 cap, 66 s, longer than the old 30.5. That is
AC-2's rule (a slow host gets a longer wait, not a blind one). AC-6's sum
and DV-7's 84 s measure different things: the nominal sum and a CI run.

**Tests, one line each** (all in describe "HARNESS-157 ...", before the
queue-case marker so the scan never reads its own fixtures):

- AC-1: the file's `POLL=` is 0.5 (`h157_source_checks`, static).
- AC-1: `POLL10` is `POLL` in tenths, `0.5 5`.
- AC-1: a queue-on run through `rq_run` sees `HARNESS_RUN_QUEUE_POLL=0.5` and `HARNESS_RUN_QUEUE_HEARTBEAT=1`.
- AC-2: no foreground numeric `sleep` below the marker (static).
- AC-2: the ten waits, in call order, are C-2's nominal values (static).
- AC-6: their sum is 16.50, and is at most 17.00 (two assertions, static).
- AC-2: `hold_len` at stretch 2.5 / 1.0 / 1.0 gives 4.4 / 1.8 / 3.0 (three).
- C-1: `hold_for` starts one process, its sleep.
- AC-2 control: the `sleep 3.5` copy differs in one line (precondition), and the scan reports exactly that line.
- AC-6 control: that copy sums to 18.25.
- C-4 controls: no marker is reported; over the twelve-line copy, exactly the six waits are reported and it sums to 31.50; the real holder and its kill-then-wait are in a queue case and the real file reports nothing.

**AC-3.** No test of its own: the ten waits change in place and no existing
assertion title, count or expected value changes. The only title text near a
change is `pair_case`'s comment and its fourth argument. DV-8 compares.

**Helper shape** (the names other tests or a later story might use):
`POLL=0.5`, `POLL10=5`; `hold_len <intervals> <margin seconds>` sets
`HOLD_S` (`d.d`), builtins only; `hold_for <intervals> <margin seconds>`
runs `hold_len` then `sleep "$HOLD_S"`; `pair_case <label> <holder>
<waiter> <margin>`; `h157_scan <file> poll|sleeps|waits|sum`;
`h157_source_checks <file>`; the marker is a line beginning
`# === queue cases (HARNESS-157 C-4)`. Not constrained: anything outside
this suite.

**Files touched.**

- `.claude/tests/run-queue.test.sh`: `POLL` 1 -> 0.5 and `POLL10`; `hold_len`/`hold_for` after `wait_until`; the HARNESS-157 block and the marker after the HARNESS-132 block; the ten waits.
- `.claude/tests/floors.conf`: run-queue 1027 -> 1045, and its note.
- `.claude/tests/floors.test.sh`: run-queue 1027 -> 1045.
- `.claude/harness/VERSION`: 179 -> 180 (2026-12-21).
- This story: Contract C-1, C-3 (P-5) and C-4 amended in place, with reasons; Test plan; this handoff.

**Contract amendments (read these before GATES).** C-1: margins in
hundredths, rounded up to the tenth. C-3 P-5: the `--changed` queue decision
is in `scripts/run-lock.sh` line 139, not `scripts/selftest.sh`; the
expression is written there. C-4: one marker, not a range; only the pid
holder shape `sleep N & <name>=$!` is exempt, and a wait for its pid with
no kill before it on the line is reported; `sleep .5` is a number; the sum
counts fixed sleeps, so the baseline reads 30.5. None of these touches an
acceptance criterion. The AC-2 reading was put to ADJUDICATE, which ruled
that AC-2 means the ten waits (no amendment) and found the first exemption
too wide; the narrowing above is its finding, made in RED.

**Deferred verifications: declined in RED, owner GATES.** I did not run DV-1
to DV-8 and claim none of them. Every changed wait is a test corrected while
its implementation exists; DV-1 to DV-5 earn those by putting each race
back. What I did check is that each expression changes exactly one line,
with `sed -e` to stdout (no file written):

    == P-1  scripts/run-queue.sh
    207c207
    < run_queue_alive() { kill -0 "$1" 2>/dev/null; }
    > run_queue_alive() { return 1; }
    == P-2  scripts/run-queue.sh
    343c343
    <       continue
    >       rm -f "$lock"
    == P-3  scripts/run-queue.sh
    297c297
    <     if [ -n "$pid" ] && [ "$pid" = "${HARNESS_RUN_QUEUE_PID:-}" ] && run_queue_alive "$pid"; then
    >     if [ -n "$pid" ] && run_queue_alive "$pid"; then
    == P-4  scripts/run-queue.sh
    251c251
    <     if ln "$1" "$2" 2>/dev/null; then
    >     if cp -f "$1" "$2" 2>/dev/null; then
    == P-5  scripts/run-lock.sh
    139c139
    <     "scripts/selftest.sh --changed"|"scripts/selftest.sh --changed "*) return 0 ;;
    >     "scripts/selftest.sh --changed"|"scripts/selftest.sh --changed "*) return 1 ;;

The exact commands GATES runs:

    # DV-1 (P-1)
    bash scripts/mutate.sh scripts/run-queue.sh 's/^run_queue_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_queue_alive() { return 1; }/' -- bash scripts/selftest.sh run-queue
    # DV-2 (P-2), three runs under four-way load
    bash scripts/mutate.sh scripts/run-queue.sh '/^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}' -- bash -c 'for i in 1 2 3; do SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates; done'
    # DV-3 (P-3)
    bash scripts/mutate.sh scripts/run-queue.sh 's/ && \[ "\$pid" = "\${HARNESS_RUN_QUEUE_PID:-}" \]//' -- bash scripts/selftest.sh run-queue
    # DV-4 (P-4)
    bash scripts/mutate.sh scripts/run-queue.sh 's/^    if ln "\$1" "\$2" 2>\/dev\/null; then$/    if cp -f "$1" "$2" 2>\/dev\/null; then/' -- bash scripts/selftest.sh run-queue
    # DV-5 (P-5)
    bash scripts/mutate.sh scripts/run-lock.sh 's/^    "scripts\/selftest.sh --changed"|"scripts\/selftest.sh --changed "\*) return 0 ;;$/    "scripts\/selftest.sh --changed"|"scripts\/selftest.sh --changed "*) return 1 ;;/' -- bash scripts/selftest.sh run-queue
    # DV-6, ten runs, unmutated, in the background
    bash scripts/attest.sh -- bash -c 'for i in 1 2 3 4 5 6 7 8 9 10; do SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates; done'
    # DV-7, once the branch is pushed
    gh workflow run gates.yml --ref story/HARNESS-157-the-run-queue-suite-polls-at-half-a-seco
    # DV-8, baseline titles vs this tree's
    VERBOSE=1 bash scripts/selftest.sh run-queue     # on a worktree at 05d349d, and on this tree

What to expect, as claims GATES checks: under P-1 to P-5 the suite runs
1045 assertions and the C-3 assertions are among the failures. The
HARNESS-157 static assertions stay green under all five (they read the
suite, not `scripts/`). Under P-2, the "has not started" assertions are the
ones the halved waits could miss. For DV-8, the titles this story adds are
the 18 `HARNESS-157 ...` ones; no baseline title should be missing.

**Discovered.** (1) `POLL` and `POLL10` are two constants for one value; the
AC-1 assertion `POLL10 is POLL in tenths` fails if a later change moves one
without the other, and any change to `POLL` moves every nominal wait, which
the AC-2 inventory assertion reads as a failure (intended: C-2's values are
settled). (2) On a host whose `WAIT_STRETCH` hits the 4.0 cap the ten waits
now total 66 s (formerly 30.5 s, fixed). That happens only on a stalled
host, where the suite's other bounds are stretched as well.

### R-1 (the static scan's blind spellings, 2026-12-21)

The return to RED after diff review round 1, finding 1. **GREEN is a
no-op:** no production file changes. The test file, the two floors files
and this story change; no file under `scripts/` does. The run-queue floor
is now **1048** (1045 plus three R-1 controls), and the statements above
that name 1045 refer to the RED before R-1. Everything else is in
`## Regressions`, R-1: what changed in `h157_scan`, the three controls, the
attested run and the three earning mutations with their output.

```
command:  bash scripts/selftest.sh run-queue floors
tree:     cd3b810871706f1b40bcd35b5d7ad2dac334142e
exit:     0
last:     2 harness suite(s) passed.
log:      .claude/state/attest-logs/20261221T222303Z.585.log
run-queue: 1048 passed, 0 failed
```

The red the controls were earned by, one mutation at a time (full output in
R-1):

```
M-1  run-queue: 1045 passed, 3 failed   the three HARNESS-157 R-1 controls
M-2  run-queue: 1046 passed, 2 failed   R-1 "that copy's waits are ..." and "and that copy sums ... = 140.50"
M-3  run-queue: 1046 passed, 2 failed   the same two
each: === mutate: command exited 1; restored (verified byte-for-byte against ...) ===
```

One unexplained red: M-1's first run also failed four `AC-1 every suite`
assertions in `changed_pair`, with A already gone at the check. The rerun did
not repeat it, and neither did M-2, M-3 or the attested run. It is recorded
in R-1 with its output. GATES should note it for AC-5's ten-run loop.

### R-2 (the scan lets `hold_for` win over a fixed sleep, 2026-12-22)

The return to RED after diff review round 2, findings 1 and 2. **GREEN is a
no-op:** no production file changes, only the test file, the two floors
files and this story. The run-queue floor is now **1051**: 1048 plus three
R-2 controls. Finding 2 changed two R-1 controls' expected values but not
the count. What changed in `h157_scan`, the exact title and value edits,
and both earning mutations with their output are in `## Regressions`, R-2.

```
command:  bash scripts/selftest.sh run-queue floors
tree:     0fe144514240bad6eac789ac6850bae03ff30168
exit:     0
last:     2 harness suite(s) passed.
log:      .claude/state/attest-logs/20261222T160940Z.50163.log
run-queue: 1051 passed, 0 failed
```

```
M-4  run-queue: 1048 passed, 3 failed   the three HARNESS-157 R-2 controls
M-5  run-queue: 1049 passed, 2 failed   R-1 "that copy's waits are ..." and "and that copy sums ... = 171.50"
each: === mutate: command exited 1; restored (verified byte-for-byte against ...) ===
```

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

### R-1 (the static scan's blind spellings)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-21, diff review round 1, finding 1

The return: GATES → RED on 2026-12-21, after diff review round 1. Finding 1
(Should fix, routed RED) is taken. Finding 2 (Nice to have) is carried
along as a sentence in the scan's header comment. The test-developer
fills in below what changed, the earning mutation and its pasted output.

**Which test, what it asserted, what was wrong.** The static scan
`h157_scan` in `.claude/tests/run-queue.test.sh`, behind AC-2 ("no line of
a queue case holds a fixed numeric sleep: each wait is a hold_for", "the
ten waits ... are C-2's nominal seconds") and AC-6 (the sum, 16.50 and at
most 17.00). It asserted those over the real file and over fixture copies,
but it could not see three spellings, so a fixed sleep written in one of
them left both criteria green:

- a function defined and closed on one line: both passes skipped the
  definition line whole (`next` when the line ended in `}`), so its body
  was never read. A one-line definition with a trailing comment
  (`s_run() { ...; }   # P T C`, the file's own shape) was worse: it was
  taken for the start of a multi-line function, and every line after it up
  to the next `}` at column 1 was read as that function's body;
- a `hold_for` that is not first on its line: `wait_of` anchored it as
  `^[ \t]*hold_for`, though it already matched `sleep` anywhere;
- a call that is not the first word: pass 2 tested only `$1` against the
  functions holding a wait.

**How it was found.** Diff review round 1, finding 1 (Should fix, routed
RED): appended to a copy of the real file, `h157_g() { sleep 30; }` then
`h157_g` gave no report and a sum of 16.50; so did
`h157_g() { hold_for 2 30; }`, `new_case; hold_for 2 30` and
`new_case; h157_g`. Finding 2 (a wait in a loop is summed once) is carried
as one sentence in the scan's header comment; no code change.

**What it asserts now.** The scan reads a one-line definition (its braces
balance on that line, a trailing comment allowed) and takes the text
between its first `{` and last `}` as the function's body: a fixed sleep
there is reported on the definition line, and every call counts its waits.
`wait_of` matches `hold_for` after any non-word character, as it does
`sleep`. A call is the first word of any command on the line, the pieces
between `;`, `&`, `|`, `&&` and `||`, after any leading
`if/then/do/else/elif/while/until/!/{/(`. The pid-holder exemption,
`sleep N & <name>=$!`, is unchanged and not widened. Three new controls, over
a copy `h157-one` with nine lines appended (L = the file's length):

    h157_g() { sleep 30; }                                  L+1
    h157_h() { hold_for 2 30; }                             L+2
    h157_k() { hold_for 1 0; }   # a trailing comment, as s_run's   L+3
    h157_g                                                  L+4
    h157_h                                                  L+5
    new_case; h157_g                                        L+6
    new_case; hold_for 2 30                                 L+7
    h157_k                                                  L+8
    hold_for 1 1                                            L+9

| Title (each `HARNESS-157 R-1 control: ...`) | Expected |
|---|---|
| `a fixed sleep inside a one-line function, h157_g() { sleep 30; }, is reported on its definition line, and nothing else in that copy is` | exactly `<L+1>: a fixed sleep in a queue case` |
| `that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, and 1.50 for the line after it` | `3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50` |
| `and that copy sums 16.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 = 140.50` | `140.50` |

Each is a whole-output `assert_eq`, so an empty or partial scan cannot
match. The real file's own checks are unchanged and still read exactly the
ten waits, 16.50 and nothing reported, over its 24 one-line helpers below
the marker. Floor: run-queue 1045 -> 1048 in `floors.conf` and
`floors.test.sh`.

**The suite, attested** (2026-12-21, after the old `--changed` self-test
exited). The record:

```
command:  bash scripts/selftest.sh run-queue floors
tree:     cd3b810871706f1b40bcd35b5d7ad2dac334142e
status:   ok
exit:     0
duration: 225s
last:     2 harness suite(s) passed.
log:      .claude/state/attest-logs/20261221T222303Z.585.log
```

and from that log:

```
floors: 9 passed, 0 failed
run-queue: 1048 passed, 0 failed
assertion floors: all 2 suite(s) met their declared floor (1057 assertions executed, 1057 declared).
2 harness suite(s) passed.
```

**What earns the three controls.** They were written against a scan that
already sees the spellings, so they passed on arrival. Each is earned by
putting one part of the defect back on its real line of
`.claude/tests/run-queue.test.sh`, the file the scan reads, through
`scripts/mutate.sh`, one at a time:

    bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's/if (oneline(\$0)) { take(body(\$0)); fn = "" }/if (oneline($0)) fn = ""/' -- bash scripts/selftest.sh run-queue
    bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's#(^|\[^A-Za-z0-9_\])hold_for\[#^[ ]*hold_for[#' -- bash scripts/selftest.sh run-queue
    bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's/for (i = 1; i <= n; i++) {$/for (i = 1; i <= 1; i++) {/' -- bash scripts/selftest.sh run-queue

| Mutation | Defect put back | Red, and nothing else |
|---|---|---|
| M-1 | a one-line body is not read | all three R-1 controls (rerun: 1045 passed, 3 failed) |
| M-2 | `hold_for` counts only when first on its line | the waits and the sum (1046 passed, 2 failed) |
| M-3 | only the first command on a line is read as a call | the waits and the sum (1046 passed, 2 failed) |

M-1, a one-line body not read (the rerun; the first run is below):

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s/if (oneline(\$0)) { take(body(\$0)); fn = "" }/if (oneline($0)) fn = ""/) ===
  HARNESS-157  the poll is half a second; every wait in a queue case is poll intervals plus a margin, stretched
    FAIL HARNESS-157 R-1 control: a fixed sleep inside a one-line function, h157_g() { sleep 30; }, is reported on its definition line, and nothing else in that copy is
         expected: 3080: a fixed sleep in a queue case
         actual:   
    FAIL HARNESS-157 R-1 control: that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, and 1.50 for the line after it
         expected: 3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50
         actual:   3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 31.00 1.50
    FAIL HARNESS-157 R-1 control: and that copy sums 16.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 = 140.50
         expected: 140.50
         actual:   49.00
run-queue: 1045 passed, 3 failed
FAIL run-queue  did 1045 units of work, below the floor of 1048 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261221T223933Z.1960.bak) ===
```

M-2, `hold_for` only first on its line:

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s#(^|\[^A-Za-z0-9_\])hold_for\[#^[ ]*hold_for[#) ===
  HARNESS-157  the poll is half a second; every wait in a queue case is poll intervals plus a margin, stretched
    FAIL HARNESS-157 R-1 control: that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, and 1.50 for the line after it
         expected: 3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50
         actual:   3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 0.50 1.50
    FAIL HARNESS-157 R-1 control: and that copy sums 16.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 = 140.50
         expected: 140.50
         actual:   109.50
run-queue: 1046 passed, 2 failed
FAIL run-queue  did 1046 units of work, below the floor of 1048 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261221T223100Z.203.bak) ===
```

M-3, only the first command on a line is a call:

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s/for (i = 1; i <= n; i++) {$/for (i = 1; i <= 1; i++) {/) ===
  HARNESS-157  the poll is half a second; every wait in a queue case is poll intervals plus a margin, stretched
    FAIL HARNESS-157 R-1 control: that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, and 1.50 for the line after it
         expected: 3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50
         actual:   3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 31.00 0.50 1.50
    FAIL HARNESS-157 R-1 control: and that copy sums 16.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 = 140.50
         expected: 140.50
         actual:   110.50
run-queue: 1046 passed, 2 failed
FAIL run-queue  did 1046 units of work, below the floor of 1048 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261221T223503Z.1585.bak) ===
```

**M-1's first run went red in four more places**, all in one case. Its
three R-1 controls failed as above, and so did four assertions of the
HARNESS-111 `changed_pair "AC-1 every suite"` case. The mutation changes
only the scan's text, which that case does not read. The rerun of the same
mutation, recorded above, failed in the three R-1 controls and nowhere
else; M-2, M-3 and the attested run failed nowhere in that case. The cause
of those four is not known. The output shows A, held on its release file,
already gone at the check:

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s/if (oneline(\$0)) { take(body(\$0)); fn = "" }/if (oneline($0)) fn = ""/) ===
  HARNESS-111 AC-1  a --changed run in another tree waits for the full run that holds the queue, then runs
    FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
         expected: absent
         actual:   present
    FAIL AC-1 every suite: nor printed a suite block: no === <suite> === line yet
         expected: 0
         actual:   2
    FAIL AC-1 every suite: precondition: A is still running at that moment
         expected: alive
         actual:   gone
    FAIL AC-1 every suite: queued line 2 names A's pid, start, tree root and command from A's record, exactly once
         expected: 1
         actual:   0
run-queue: 1041 passed, 7 failed
FAIL run-queue  did 1041 units of work, below the floor of 1048 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261221T222656Z.183.bak) ===
```

That case's wait is `hold_for 2 0.75`. The run shows A had already gone,
which a too-short wait for B could not produce. So it is reported here as an
unexplained red beside the mutation run, not as evidence about the waits.
AC-5's ten-run loop (DV-2/DV-3) is what judges flakiness.

After the four runs:

```
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

`gates.sh --fast`, attested:

```
command:  bash scripts/gates.sh --fast
tree:     cd3b810871706f1b40bcd35b5d7ad2dac334142e
status:   ok
exit:     0
last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
log:      .claude/state/attest-logs/20261221T224358Z.1456.log
```

**GREEN.** A no-op: no production script changes; only the test file, the
two floors files and this story.

### R-2 (the scan lets `hold_for` win over a fixed sleep on the same line)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-22, diff review round 2, finding 1
- **Adjudicated R-2 (finding 2):** `fable` (resolved claude-fable-5-2), 2026-12-22, diff review round 2, finding 2

The return: GATES → RED on 2026-12-22, after diff review round 2. Finding 1
(Must fix, routed RED) and finding 2 (Should fix, routed RED) are made
together, as one round is one return. The test-developer fills in below
what changed, the earning mutation(s) and their pasted output.

**Which test, what it asserted, what was wrong.** The same static scan,
`h157_scan` in `.claude/tests/run-queue.test.sh`, behind AC-2 and AC-6. Two
defects, both introduced or left by R-1:

- **Finding 1.** R-1 let `wait_of` match `hold_for` anywhere on a line, and
  `wait_of` tested `hold_for` before `sleep <number>`, returning one wait
  per line. So a line naming both was read as its `hold_for`, and a real
  fixed sleep beside it was neither reported nor summed. This covers the
  usual put-back, `sleep 3.5   # was hold_for 2 0.75`, and also
  `sleep 30; hold_for 2 0.75` and `hold_for 2 0.75; sleep 30`. All five AC-2
  and AC-6 assertions stayed green. The scan at 39b3cad caught these, so on
  this point R-1 left the guard weaker than it was before round 1.
- **Finding 2.** Pass 2 skipped a one-line definition whole, so a one-line
  function that calls a function with waits (`h_b() { h_a; }`) counted
  nothing. A multi-line `h_b` with the same body counted the wait once.

**How it was found.** Diff review round 2, findings 1 (Must fix) and 2
(Should fix), both routed RED. The reviewer replaced the reverse case's
wait on a scratch copy of the real file, and separately appended
`h_a() { hold_for 2 30; }`, `h_b() { h_a; }` and `h_b` to another copy.

**What it asserts now.**

- `wait_of` looks for the fixed sleep **first**, so a line naming both is
  read as its fixed sleep and reported. Neither match skips a comment or a
  string, and that is on purpose. A `hold_for` mentioned in a comment, with
  no sleep on its line, is still read as a wait. It can only add an
  eleventh wait, which the ten-wait assertion turns red. Cutting each line
  at its `#` was rejected: it would hide the real sleep in
  `echo "a #b"; sleep 30`, which is a silent pass. The header comment above
  `wait_of` says so.
- Pass 2 runs `calls(body($0))` on a one-line definition. A function that
  calls a function with waits now counts those waits once, where it is
  defined, whether its body is on one line or many. The scan's header
  comment says so.
- **Three new controls** (finding 1). Each runs over a copy of the real file
  with the reverse case's top-level `hold_for 2 0.75` line (the same line
  the existing putback control replaces, `$H157_N`) put back one of two ways:

| Title (each `HARNESS-157 R-2 control: ...`) | Copy | Expected |
|---|---|---|
| `sleep 3.5 with the old hold_for left in its comment is reported, exactly that line` | `h157-cmt`: `sleep 3.5   # was hold_for 2 0.75` | `<N>: a fixed sleep in a queue case` |
| `and that copy's waits sum to 18.25 s, the sleep's 3.5 and not the comment's 1.75` | `h157-cmt` | `18.25` |
| `hold_for 2 0.75; sleep 30 is reported, exactly that line: the second command's fixed sleep is not hidden by the first's hold_for` | `h157-two`: `hold_for 2 0.75; sleep 30   # a second command` | `<N>: a fixed sleep in a queue case` |

- **Finding 2's control rides on the R-1 copy `h157-one`.** A tenth line is
  appended, `h157_w() { h157_h; }`, which changes two existing R-1 controls.
  This is a RED edit to those controls, and here is exactly what changes:
  - **Title, old:** `HARNESS-157 R-1 control: that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, and 1.50 for the line after it`
  - **Title, new:** `... 0.50 for a one-line body with a trailing comment, 1.50 for the line after it, and 31.00 for a one-line function that calls h157_h`
  - **Expected value:** `3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50` becomes the same string followed by ` 31.00`.
  - **Sum control, title:** `HARNESS-157 R-1 control: and that copy sums 16.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 = 140.50` becomes `... + 1.5 + 31 = 171.50`.
  - **Sum control, expected value:** `140.50` becomes `171.50`.
  - **Unchanged:** the R-1 sleeps control (`<L+1>: a fixed sleep in a queue case`).
- **The real file** still gives no report, the ten waits and 16.50.
- **Floor:** run-queue goes from 1048 to 1051 in `floors.conf` and
  `floors.test.sh`.

**The suite, attested** (2026-12-22, after the `--changed` self-test
exited). The record:

```
command:  bash scripts/selftest.sh run-queue floors
tree:     0fe144514240bad6eac789ac6850bae03ff30168
status:   ok
exit:     0
duration: 299s
last:     2 harness suite(s) passed.
log:      .claude/state/attest-logs/20261222T160940Z.50163.log
```

and from that log:

```
floors: 9 passed, 0 failed
run-queue: 1051 passed, 0 failed
assertion floors: all 2 suite(s) met their declared floor (1060 assertions executed, 1060 declared).
2 harness suite(s) passed.
```

**What earns them.** Every control R-2 adds or changes passed on arrival,
because the scan already held the fix. Each fix was put back on its real
line of `.claude/tests/run-queue.test.sh`, the file the scan reads, through
`scripts/mutate.sh`, one at a time:

    bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's#if (match(l, /(^|\[^A-Za-z0-9_\])sleep#if (l !~ /hold_for/ \&\& match(l, /(^|[^A-Za-z0-9_])sleep#' -- bash scripts/selftest.sh run-queue
    bash scripts/mutate.sh .claude/tests/run-queue.test.sh 's/{ fn = ""; calls(body(\$0)) }/{ fn = "" }/' -- bash scripts/selftest.sh run-queue

| Mutation | Defect put back | Red, and nothing else |
|---|---|---|
| M-4 | a line naming `hold_for` is not checked for a fixed sleep (finding 1) | the three R-2 controls (1048 passed, 3 failed) |
| M-5 | a one-line definition's calls are not followed (finding 2) | the two changed R-1 controls, waits and sum (1049 passed, 2 failed) |

M-4:

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s#if (match(l, /(^|\[^A-Za-z0-9_\])sleep#if (l !~ /hold_for/ \&\& match(l, /(^|[^A-Za-z0-9_])sleep#) ===
  HARNESS-157  the poll is half a second; every wait in a queue case is poll intervals plus a margin, stretched
    FAIL HARNESS-157 R-2 control: sleep 3.5 with the old hold_for left in its comment is reported, exactly that line
         expected: 1542: a fixed sleep in a queue case
         actual:   
    FAIL HARNESS-157 R-2 control: and that copy's waits sum to 18.25 s, the sleep's 3.5 and not the comment's 1.75
         expected: 18.25
         actual:   16.50
    FAIL HARNESS-157 R-2 control: hold_for 2 0.75; sleep 30 is reported, exactly that line: the second command's fixed sleep is not hidden by the first's hold_for
         expected: 1542: a fixed sleep in a queue case
         actual:   
run-queue: 1048 passed, 3 failed
FAIL run-queue  did 1048 units of work, below the floor of 1051 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261222T161449Z.68648.bak) ===
```

M-5:

```
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by s/{ fn = ""; calls(body(\$0)) }/{ fn = "" }/) ===
  HARNESS-157  the poll is half a second; every wait in a queue case is poll intervals plus a margin, stretched
    FAIL HARNESS-157 R-1 control: that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, 1.50 for the line after it, and 31.00 for a one-line function that calls h157_h
         expected: 3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50 31.00
         actual:   3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50
    FAIL HARNESS-157 R-1 control: and that copy sums 16.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 + 31 = 171.50
         expected: 171.50
         actual:   140.50
run-queue: 1049 passed, 2 failed
FAIL run-queue  did 1049 units of work, below the floor of 1051 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261222T161857Z.922.bak) ===
```

After both:

```
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

`gates.sh --fast`, attested:

```
command:  bash scripts/gates.sh --fast
tree:     0fe144514240bad6eac789ac6850bae03ff30168
status:   ok
exit:     0
last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
log:      .claude/state/attest-logs/20261222T162301Z.958.log
```

**GREEN.** A no-op: no production script changes. Only the test file, the
two floors files and this story change.

### R-3 (the `bypass_case` wait is too short to see the slow leak under load)

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2026-12-22, ADJUDICATE dispatch for AM-1, which read the raw DV-2 log and upheld the margin as DV-2's remedy

**Which test, what it asserted, what was wrong.** `bypass_case` in
`.claude/tests/run-queue.test.sh` (called twice, `ac6-wrong-pid` and
`ac6-wrong-path`) waits `hold_for 2 0.25` (1.25 s nominal) and then asserts
"B has not started its work, over two poll intervals after it queued". The
assertion is right. The wait was too short: under P-2 in DV-2's first loaded
run (GATES after R-2, tree 0fe1445), B had already taken the lock when it
was read, but had not yet written its start marker, so the assertion stayed
green. Evidence: `## Deferred verifications`, "Results after R-2"; raw log
lines 355-380 of `h157-r3-dv2.log`.

**How it was found.** DV-2 in GATES after R-2. Its own text names the remedy:
a larger margin at that site, never a weaker assertion.

**What changes.** The margin only: `hold_for 2 0.25` becomes
`hold_for 2 0.75` at the one `bypass_case` call site (1.75 s nominal, the
margin of the suite's other two-interval waits). The ten waits become
`3.00 1.75 1.75 1.00 1.25 1.75 1.75 1.75 1.75 1.75`, if `bypass_case`'s wait
is the 6th and 7th in call order; the test developer confirms the order from
the scan. The nominal sum becomes 17.50, and AC-6's cap becomes 17.5 s (AM-1,
approved by the user). Each pinned value that follows moves with it: the
waits list and sum assertions, the cap assertion, and each control whose
expected waits or sum includes the ten. No assertion title loses meaning, and
no assertion is weakened.

**Re-verification (the user's decision, 2026-12-22):** DV-2, DV-6, DV-7 and
DV-8 only.

**What it asserts now (RED, test developer, `opus-5.5`, resolved claude-opus-5-5).**
One line of `bypass_case` (`.claude/tests/run-queue.test.sh`, line 1221)
and the values it moves; the AC-5 live-pid `hold_for 2 0.25` (line 1167) is
untouched. Read from the scan itself, `h157_scan <file> waits|sum`: the
`bypass_case` wait is the 6th and 7th in call order, as R-3 supposed.

- `bypass_case`: `hold_for 2 0.25` -> `hold_for 2 0.75` (1.25 s -> 1.75 s nominal), comment kept
- AC-2 ten waits: `3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75` -> `3.00 1.75 1.75 1.00 1.25 1.75 1.75 1.75 1.75 1.75`
- AC-6 nominal sum: 16.50 -> 17.50 (title "C-2's 16.50 s" -> "C-2's 17.50 s")
- AC-6 cap: at most 17.00 s (`-le 1700`) -> at most 17.50 s (`-le 1750`), per AM-1
- AC-6 put-back control (`h157-putback`): 18.25 over 17.00 -> 19.25 over 17.50 (17.50 - 1.75 + 3.5); still over the cap, so still a control
- R-2 control (`h157-cmt`): 18.25 -> 19.25, title with it; `h157-two` pins only the reported line, unchanged
- C-4 control (`h157-bg`): 16.50 + ... = 31.50 -> 17.50 + ... = 32.50
- R-1 control (`h157-one`): waits list's first ten as AC-2's; sum 16.50 + ... = 171.50 -> 17.50 + ... = 172.50

No assertion added, removed or weakened: run-queue still executes 1051, the
floor in `floors.conf` stays 1051.

**The suite, attested.**

```
run-queue: 1051 passed, 0 failed
assertion floors: all 2 suite(s) met their declared floor (1060 assertions executed, 1060 declared).
2 harness suite(s) passed.

command:  bash scripts/selftest.sh run-queue floors
tree:     944b52cffc30f13f68098224d2db10574198bdd0
status:   ok
exit:     0
last:     2 harness suite(s) passed.
log:      .claude/state/attest-logs/20261222T233211Z.1558739.log
```

`attest.sh check -- bash scripts/selftest.sh run-queue floors` after
`gates.sh --fast`: `fresh`. `gates.sh --fast`: `last: All required gates
passed (0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261222T234324Z.1593549.log`.

**What earns it.** The corrected pins were written while the code exists, so
one mutation: the `bypass_case` margin put back to 0.25.

```
$ bash scripts/mutate.sh .claude/tests/run-queue.test.sh '1221s/hold_for 2 0\.75/hold_for 2 0.25/' -- bash scripts/selftest.sh run-queue
=== mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by 1221s/hold_for 2 0\.75/hold_for 2 0.25/) ===
  1221 -   hold_for 2 0.75   # at least two poll intervals after it queued
  1221 +   hold_for 2 0.25   # at least two poll intervals after it queued
    FAIL HARNESS-157 AC-2: the ten waits of the queue cases, in call order, are C-2's nominal seconds
         expected: 3.00 1.75 1.75 1.00 1.25 1.75 1.75 1.75 1.75 1.75
         actual:   3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75
    FAIL HARNESS-157 AC-6: the ten nominal waits sum to C-2's 17.50 s
         expected: 17.50
         actual:   16.50
    FAIL HARNESS-157 AC-6 control: and that copy's waits sum to 19.25 s, over 17.50
         expected: 19.25
         actual:   18.25
    FAIL HARNESS-157 R-2 control: and that copy's waits sum to 19.25 s, the sleep's 3.5 and not the comment's 1.75
         expected: 19.25
         actual:   18.25
    FAIL HARNESS-157 C-4 control: and that copy sums 17.50 + 2.5 + 3 + 3 + 0.5 + 2 x 3 (the function called twice) = 32.50, the holder not counted
         expected: 32.50
         actual:   31.50
    FAIL HARNESS-157 R-1 control: that copy's waits are the ten, then 30.00 and 31.00 for the one-line bodies called first, 30.00 for a call after new_case;, 31.00 for hold_for after new_case;, 0.50 for a one-line body with a trailing comment, 1.50 for the line after it, and 31.00 for a one-line function that calls h157_h
         expected: 3.00 1.75 1.75 1.00 1.25 1.75 1.75 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50 31.00
         actual:   3.00 1.75 1.75 1.00 1.25 1.25 1.25 1.75 1.75 1.75 30.00 31.00 30.00 31.00 0.50 1.50 31.00
    FAIL HARNESS-157 R-1 control: and that copy sums 17.50 + 30 + 31 + 30 + 31 + 0.5 + 1.5 + 31 = 172.50
         expected: 172.50
         actual:   171.50
run-queue: 1044 passed, 7 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261222T233821Z.1575890.bak) ===
  1221:   hold_for 2 0.75   # at least two poll intervals after it queued

$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

Seven red, every pin the margin moves. The cap assertion ("at most 17.50 s")
stays green under this mutation, as it should: 16.50 is under the cap. What
shows the cap still bites is the put-back control above it, 19.25 over 17.50.

**GREEN:** a no-op: no production script changes.

## Diff review

### Round 1 (2026-12-21)

Reviewer: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`). It ran beside the `--changed` self-test,
wrote nothing in the worktree, and made its experiments on a copy under
the session scratchpad.

What this change does: it halves the poll interval the run-queue suite
gives its queue-on runs, to 0.5 s. Each of the ten fixed waits becomes
`hold_for <intervals> <margin>`, which sleeps `(intervals x POLL + margin)
x WAIT_STRETCH`, rounded up to the tenth. It adds a static scan
(`h157_scan`) that reads the suite's own source, refuses a fixed numeric
sleep in a queue case, and pins the ten waits and their 16.50 s sum. The
floor goes from 1027 to 1045 and VERSION to 180. No production script
changes.

**Should fix:**

1. **The static scan cannot see a wait inside a one-line function, or a
   `hold_for` that is not first on its line** (`.claude/tests/run-queue.test.sh`,
   `h157_scan`, the two function-definition branches near lines 783-787
   and 798, and `wait_of`'s `^[ \t]*hold_for` anchor near line 741)
   - **What this is:** the check behind AC-2 ("no line of a case holds
     `sleep` followed by a number") and AC-6 (the waits sum to at most
     17.0 s).
   - **Problem:** a line that defines a function and closes it on the same
     line is skipped whole, so its body is never read. Appended to a copy
     of the real file, `h157_g() { sleep 30; }` followed by `h157_g` gave
     no report and a sum of 16.50, and so did `h157_g() { hold_for 2 30; }`.
     The real file has 24 one-line functions below the marker (`ltd_reset`,
     `marker`, `rs_line` and others), so this is a spelling the file
     already uses. Separately, `new_case; hold_for 2 30` and
     `new_case; h157_g` (a call that is not the first word) are also
     unsummed, with the sum still 16.50.
   - **Fix:** in `.claude/tests/run-queue.test.sh`, have both passes read
     the body of a one-line definition as that function's body, and let
     `wait_of` match `hold_for` after a `;`, as it already does for
     `sleep`. Add controls to the existing appended-lines fixture for the
     one-line function and the mid-line `hold_for`, and earn them by a
     mutation. The floor in `.claude/tests/floors.conf` and
     `.claude/tests/floors.test.sh` rises by the number of controls added.
   - **If we skip it:** a later edit can put a 30 s fixed sleep back into a
     queue case through a helper written the way the file's other helpers
     are, and AC-2 and AC-6 stay green. The first adjudication closed four
     holes of this kind; this is the same kind, in a spelling nobody wrote
     a fixture for.
   - **Route:** RED

**Nice to have:**

2. **A wait inside a loop is summed once, however many times it runs**
   (`.claude/tests/run-queue.test.sh`, `h157_scan`, second pass)
   - **What this is:** the same sum, AC-6's 17.0 s bound.
   - **Problem:** `for i in 1 2 3; do` / `  hold_for 2 5` / `done`
     appended to a copy adds 6.00 to the sum, not 18.00. The exact-list
     assertion still goes red here, because an eleventh wait appears, so a
     different assertion catches this one today.
   - **Fix:** none needed now. If finding 1 is taken, add one sentence to
     the scan's header comment in `.claude/tests/run-queue.test.sh` saying
     that loops count once.
   - **If we skip it:** nothing breaks; the header slightly overstates
     what "sum" means.
   - **Route:** RED

What it checked and found sound:

- **`hold_len` rounding**, on its own inputs: (2, 0.75) 1.8, (2, 2.0) 3.0,
  (2, 0) 1.0, (2, .5) 1.5, (2, 1) 2.0, (2, 0.05) 1.1, (0, 0.1) 0.1, and a
  leading-zero margin `08.09` 9.1 with no octal error. (2, 0.25) at
  stretch 1.0, 1.3, 2.5 and 4.0 gives 1.3, 1.7, 3.2 and 5.0. It never
  rounds under the nominal value.
- **An unset `WAIT_STRETCH10` would give a 0.0 s hold**, but lines 370-373
  always set it between 10 and 40 before any hold, so it cannot happen.
- **The `ac1-gg` heartbeat assertion:** the slack is 1.5 s both before and
  after the change.
- **The other nine sites** each stand before an "is absent" assertion, so
  a short wait can make them miss a defect but cannot make them flake. The
  P-2 runs measured exactly that.
- **Needles:** none that cannot fail, apart from the cases in finding 1.
- **The two floors copies** both read 1045, and the diff adds 18
  assertions.
- **Portability:** bash builtins, awk and coreutils only.

Not checked: whether the 1.25 s sites still catch the one-poll waiter on a
host loaded more heavily than the measured four-way load; and which `awk`
CI uses, beyond the recorded green CI run.

Verdict: Ship.

**Orchestrator (2026-12-21):** finding 1 is taken, not declined. It is
the rules' "probed against the tree it judges" case: a guard that is green
over fixtures but blind to a spelling the real file uses. Followed as
labelled: a return to RED (R-1), with finding 2's header sentence carried
along. The `--changed` self-test was left running, as step 2 says; its
record will go stale once the test file changes.

### Round 2 (2026-12-22)

Reviewer: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`). It ran beside the `--changed` self-test,
wrote nothing in the worktree, and made its experiments on copies under
the session scratchpad.

What this change does: it halves the poll interval the run-queue suite
gives its queue-on runs, to 0.5 s, and turns the ten fixed waits into
`hold_for <intervals> <margin>`. A static scan, `h157_scan`, is meant to
refuse any fixed numeric sleep in a queue case and to pin the ten waits
and their 16.50 s sum. R-1 (commit 611df83) rewrote that scan to read
one-line function bodies and commands that are not first on their line,
and raised the floor to 1048.

**Must fix:**

1. **The rewritten scan no longer sees a fixed sleep on a line that also
   names `hold_for`** (`.claude/tests/run-queue.test.sh:750-764`, `wait_of`)
   - **What this is:** `wait_of` decides whether a line holds a wait. It
     returns one wait per line, and it tests for `hold_for` before it
     tests for `sleep <number>`.
   - **Problem:** R-1 let `hold_for` match anywhere on the line, including
     inside a trailing comment or a string, so it now wins over a real
     `sleep`. On the real file, replacing line 1518 (the reverse case's
     wait) gives:

     | Line 1518 becomes | Scan at HEAD | Scan at 39b3cad |
     |---|---|---|
     | `sleep 3.5   # was hold_for 2 0.75` | nothing reported, ten waits unchanged, sum 16.50 | reported at 1518, sum 18.25 |
     | `sleep 30; hold_for 2 0.75   # ...` | nothing reported, sum 16.50 | reported at 1518, sum 44.75 |
     | `hold_for 2 0.75; sleep 30   # ...` | nothing reported, sum 16.50 | sum `?` |

     All five AC-2 and AC-6 assertions stay green in each case. The same
     happens with `echo "after hold_for 2 0"; sleep 30`, and with a
     one-line body `f() { sleep 30; hold_for 1 0; }`.
   - **Fix:** in `.claude/tests/run-queue.test.sh`, test for the fixed
     sleep before `hold_for` in `wait_of` (swap the two `if` blocks). Add
     one control: a copy of the real file with a wait line replaced by
     `sleep 3.5   # was hold_for 2 0.75`, earned by a mutation. Move the
     floor in `.claude/tests/floors.conf` and in its copy in
     `.claude/tests/floors.test.sh`. The reviewer tried the swap on a
     scratch copy:
     - all three cases are reported at 1518, with sums 18.25, 44.75 and
       44.75;
     - the real file still gives no report, the ten waits and 16.50;
     - `h157-one`, `h157-bg` and `h157-putback` still give exactly the
       values their controls expect.
   - **If we skip it:** someone who puts a fixed sleep back and leaves the
     old call in a comment, the usual way of doing it, gets a green suite.
     AC-2's guard would then be weaker than it was before round 1.
   - **Route:** RED

**Should fix:**

2. **A one-line function that calls a function with waits counts nothing**
   (`.claude/tests/run-queue.test.sh:828`, the pass-2 definition line)
   - **What this is:** in the second pass, a one-line definition is
     skipped whole, so the calls inside its body are never followed.
   - **Problem:** appending `h_a() { hold_for 2 30; }`, `h_b() { h_a; }`
     and `h_b` to the real file adds a 31 s wait, and the scan still gives
     ten waits and 16.50. A multi-line `h_b` with the same body does count
     it, once, so the two spellings disagree. The real file has no such
     function today: none of its 37 one-line definitions below the marker
     holds a wait or a call to `pair_case`, `bypass_case` or
     `changed_pair`.
   - **Fix:** in `.claude/tests/run-queue.test.sh`, run `calls(body($0))`
     on a one-line definition in pass 2, as a line of a multi-line body
     already gets, and add one control line to the `h157-one` copy. It can
     ride on the same return as finding 1.
   - **If we skip it:** AC-6's sum can be exceeded through a one-line
     wrapper with nothing going red.
   - **Route:** RED

What it checked and found sound:

- **The real one-line helpers.** 13 of the 37 read differently under R-1:
  the trailing-comment ones. None is brace-unbalanced, and the real file's
  output is identical under both scans.
- **`calls()` splitting inside quotes.** A quoted separator gives `?`,
  which fails the pin loudly. None of the ten real waits has a separator
  inside a quoted argument.
- **The three limits R-1 named** affect AC-2 and AC-6 on the real file no
  further than finding 2.
- **The three R-1 controls** are exact `assert_eq` checks on the full
  output.
- **Floors and VERSION** are consistent: 1048, and 180 against main's 179.
- **`hold_len`** and **portability** (POSIX awk only) are sound.

Not checked: the suite was not run, because a self-test held the
worktree.

Verdict: fix 1 first.

**Orchestrator (2026-12-22):** both findings are routed RED and both are
taken. They go in one return to RED, R-2, as the procedure has it: one
report is one round. The `--changed` self-test was left running; its
record will go stale once the test file changes.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-22T23:49:01Z
    commit: ce4cab4
    tree:   20759020feb55c30f42183ffaf1ff4b316572b81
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

- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- The audit's same-verdict argument was that `WAIT_STRETCH` already absorbs
  a slow host. It does for `wait_until`; the ten fixed sleeps were not
  stretched. AC-2 stretches them, which is why a slower host is safer after
  this story than before, at stretch above 2.
- DV-2 and DV-6 are about two hours of local runs on a loaded host, once.
- Plan re-checked against `main` at 05d349d (2026-12-21, orchestrator), before
  RED. `git log 6128275..HEAD` shows no commit to `run-queue.test.sh`,
  `scripts/run-queue.sh` or `scripts/selftest.sh`. C-2's ten waits still sit
  at lines 701, 760, 858, 912, 1166 and 1233; `POLL=1` is still at line 89;
  the floor is still 1027 (`floors.conf` line 68). No re-plan dispatch was
  needed, and the 2026-12-08 PLANNED dispatch's contract stands unchanged.
  The release this story bumps to is 180.
  `bash scripts/plan.sh conflicts` lists 162, 163, 164, 166 and 168, which
  share only VERSION and the floors files, so this story runs alone.
- Adjudication (2026-12-21, `fable`, resolved claude-fable-5-2): the claim that AC-2 must change for the pid holder `sleep 600 & SP=$!` is **rejected**, no amendment. AC-2 reads as the ten waits: the baseline at `6128275` has seven numeric-sleep lines below the HARNESS-132 block (701, 760, 852, 858, 912, 1166, 1233), AC-6's baseline control of 30.5 s is the six wait lines only (630.5 with line 852), and AC-2's own control, exactly one line for one `sleep 3.5` put back, cannot hold if line 852 is reported.
- The same adjudication found C-4's exemption too wide, which is a C-4 and test correction for RED and not a criterion change. On fixtures of its own, `h157_scan` reports nothing and sums 0.00 for `sleep 3 & wait`, `sleep 3 & wait $!`, `sleep 3 &` with `wait` on the next line, and `sleep 3 &> /dev/null`, which is a foreground sleep with a redirect. The scan should skip only the holder shape, `sleep N & <name>=$!`, report every other `sleep N &...` (`&>` included), and report a `wait "$<name>"` of a holder that has no `kill "$<name>"` before it on the same line (line 1040 has one). The control at lines 849-851 should pin `sleep 3 & wait` and `sleep 3 &> /dev/null` as reported.
- RED verified by the orchestrator (2026-12-21), after the adjudication's
  hole was closed. `attest.sh check` was `fresh` for both runs, so neither
  was re-run:
  - `selftest.sh run-queue floors`: exit 0, `2 harness suite(s) passed.`,
    `run-queue: 1045 passed, 0 failed`. Log:
    `attest-logs/20261221T163841Z.179.log`.
  - `gates.sh --fast`: exit 0, with 0 gates run and 5 unconfigured.

  The suite is green by design: the story's change is the test file itself,
  so GREEN is a no-op to verify. The new static assertions were watched to
  fail on the baseline text (`0 passed, 5 failed`; the output is in the
  handoff). `mutate.sh --check` was clean. The floor is 1045 in both
  floors files.
- GREEN (2026-12-21): a verified no-op, as the handoff says ("What GREEN
  does: nothing"). No feature-developer was dispatched, because it would
  have had nothing to do. The orchestrator ran the closing full gate run
  itself, with `bash scripts/attest.sh -- bash scripts/gates.sh`, on tree
  57303db: exit 0, `All required gates passed (0 ran, 7 unconfigured, 0
  known).`, `fresh`. RED's `selftest.sh run-queue floors` record is still
  `fresh` on the same tree, with exit 0 and `2 harness suite(s) passed.`
  No file other than this story changed.
- GATES (2026-12-21): DV-1 to DV-8 were all met and pasted under
  `## Deferred verifications`, Results. The five defects put back are each
  caught. P-2's nine "over two poll intervals" assertions failed in all
  three loaded runs, so no wait needs a larger margin. The ten loaded runs
  all passed at 1045 with `WAIT_STRETCH 1.3`. CI measured run-queue at
  74.0 s against the 84 s bound. No title was lost, and 18 were added.
  `mutate.sh --check` is clean. The full `gates.sh` exited 0 on the tree
  after the restores. The orchestrator ran every DV itself; no subagent
  was dispatched in this phase.
- GREEN after R-1 (2026-12-21): a verified no-op again. No feature-developer was dispatched, and `git diff origin/main...HEAD -- scripts/` is empty. The suite record from R-1's RED (`selftest.sh run-queue floors`: exit 0, `2 harness suite(s) passed.`, run-queue 1048/0) and its `gates.sh --fast` record are both `fresh` on tree cd3b810. The closing full run, `bash scripts/attest.sh -- bash scripts/gates.sh`, exited 0 with `All required gates passed (0 ran, 7 unconfigured, 0 known).`; its log is `.claude/state/attest-logs/20261221T224637Z.1275.log`, and its record is `fresh`.
- R-1 open item for GATES: the first M-1 mutation run also failed four assertions in HARNESS-111's `changed_pair "AC-1 every suite"` case ("precondition: A is still running at that moment" was gone). The cause is not known, and it has not recurred in five runs since. The DV-6 ten-run loop in GATES re-runs that case under load.
- GATES after R-1 (2026-12-22): every DV was run again on tree cd3b810, and all eight are met (`## Deferred verifications`, "Results after R-1"). CI measured run-queue at 75.9 s (run 50918117196). The ten loaded runs all passed at 1048. The changed_pair failure from R-1's first M-1 run did not recur. `mutate.sh --check` is clean, and the full `gates.sh` exited 0 after the restores. No subagent was dispatched in this phase. Next is GATES → REVIEW: diff review round 2 (a review of the R-1 fix) and a fresh `--changed` self-test.
- GREEN after R-2 (2026-12-22): a verified no-op. No feature-developer was dispatched, and `git diff origin/main...HEAD -- scripts/` is empty. R-2's records are both `fresh` on tree 0fe1445: the suite record `selftest.sh run-queue floors` (exit 0, run-queue 1051/0) and the `gates.sh --fast` record. The closing full run, `bash scripts/attest.sh -- bash scripts/gates.sh`, exited 0 with `All required gates passed (0 ran, 7 unconfigured, 0 known).`, log `.claude/state/attest-logs/20261222T163152Z.1355.log`; its record is `fresh`.
- GATES after R-2 (2026-12-22): every DV was run again on tree 0fe1445 (`## Deferred verifications`, "Results after R-2"). Seven are met: CI measured run-queue at 73.2 s (run 51112216340), the ten loaded runs all passed at 1051, and no title was lost. DV-2 is not met: in one of three loaded runs, the two `bypass_case` "has not started" assertions stayed green. The user chose to widen that margin to 0.75 and amend AC-6's cap to 17.5 s (AM-1, upheld by ADJUDICATE). The user also chose to re-verify only DV-2, DV-6, DV-7 and DV-8 after R-3. The full `gates.sh` was not run this round, because the next change is to a test file. `mutate.sh --check` is clean. The R-1 open item (HARNESS-111 changed_pair) did not recur.
- GREEN after R-3 (2026-12-22): a verified no-op. No feature-developer was dispatched, and `git diff origin/main...HEAD -- scripts/` is empty. R-3's records are both `fresh` on tree 944b52c: the suite record `selftest.sh run-queue floors` (exit 0, run-queue 1051/0) and the `gates.sh --fast` record. The closing full run, `bash scripts/attest.sh -- bash scripts/gates.sh`, exited 0, log `.claude/state/attest-logs/20261222T234432Z.1594307.log`; its record is `fresh`.
- **Adjudication, 2026-12-22 (AM-2 claim, AC-4 per-case bar): rejected.** `fable` (resolved Fable 5.2, `claude-fable-5-2`). In h157-r4-dv2.log run 2 (lines 1094-1474, WAIT_STRETCH 1.4) `ac1-gs` and `ac1-sg` have no failing assertion under P-2, so "each of the nine cases has at least one failing assertion" is not met; run 1 had 9 of 9 red, run 3 was not in the log. No amendment written. Round 4 run 2 also had 8 of 9 "has not started" assertions green, including both `bypass_case` sites R-3 widened. The choice goes back to the user.
- **Stopped, 2026-12-22, by the user's decision.** After the AM-2 rejection the user chose to stop HARNESS-157 and replace it with a story that makes the "has not started" checks wait for an observed event rather than a fixed time. The round-4 rerun was stopped during DV-2 run 3; `mutate.sh --check` was clean afterwards and `scripts/run-queue.sh` is unchanged. This branch is not merged and no PR was opened. Its evidence stays here for the replacement story: round 3 (25 of 27) and round 4 (run 1 9 of 9, run 2 1 of 9 with `ac1-gs` and `ac1-sg` wholly green under P-2) show that a timed hold at `POLL=0.5` cannot pin "B has not started" on this host under four-way load (WAIT_STRETCH 1.3-1.4).
