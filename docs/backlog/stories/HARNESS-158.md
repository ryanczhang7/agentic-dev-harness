---
id: HARNESS-158
title: STOPPED, replaced by HARNESS-173, not delivered: The run-queue suite is two suites, so neither is the floor of the four-way schedule
slug: the-run-queue-suite-is-two-suites-so-nei
epic: 
type: chore
status: superseded
phase: DONE
branch: story/HARNESS-158-the-run-queue-suite-is-two-suites-so-nei
depends_on: [HARNESS-172]      # true ordering: the split's time bound is measured against the suite as HARNESS-172 leaves it (its DV-3), and both rewrite the same cases. Was HARNESS-157, stopped 2026-12-22 and superseded by 172. It shares selftest-needed.test.sh, the floors files and VERSION with HARNESS-149 and the rest: collisions, which touches: declares
touches: [.claude/tests/run-queue.test.sh, .claude/tests/run-status.test.sh, .claude/tests/_run-queue.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the run-queue, run-status, floors and selftest-needed suites, which CI runs in full on the PR
---

## Context

**Stopped 2026-12-23 by the user, at PLANNED. Nothing was built, and there is
no branch or PR.** The story's reason was that this suite is the floor of the
four-way CI schedule. It no longer is: the 38 suites together take more than
four times as long as this one, so the four-way step is bound by the total,
and a split only adds its second set-up.

Measured from the serial, colour-forced step of four CI runs, then a
longest-first simulation; the split is taken as 62/38 with 4 s of extra
set-up:

    run          suite   all 38   a quarter  4 slots  4, split  5 slots  5, split
    49426268258  97.0 s  489.8 s  122.5 s    122.6 s  123.5 s    98.1 s   98.9 s
    50740646557  95.3 s  416.1 s  104.0 s    104.0 s  105.1 s    95.3 s   84.1 s
    51348410845  93.3 s  443.9 s  111.0 s    111.2 s  112.0 s    93.3 s   89.7 s
    51381046944  97.3 s  570.2 s  142.5 s    142.7 s  143.8 s   114.2 s  115.0 s

The simulation ignores contention, so real steps are longer. HARNESS-173
tries five slots without a split, which is where the model shows a gain.

If this is ever revived: the split would pay at five slots only when the
runner is fast (two of the four runs above), and it would let a change to
`CLAUDE.md` or `scripts/run-status.sh` select the shorter half locally. The
Contract, Deferred verifications and Notes below were redone against
`2020218` by the PLANNED dispatch (`lead-po`, planned on `fable`, resolved
`claude-fable-5-2`). The criteria were not: AC-2, AC-3, AC-4 and AC-5 each
need a wording change first, and the Contract says where. The text from here
on is the plan as it stood.


Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 9, second
half (evidence ST2-2). The decision is settled: split the run-queue suite so
its halves can sit in different slots of the four-at-a-time CI schedule.

**Today.** `.claude/tests/run-queue.test.sh` is one file of 2,794 lines and
1,027 executed assertions (at `6128275`; HARNESS-172 changes its holds
first). CI runs four suites at a time, longest first. The schedule cannot
finish sooner than its longest suite, and this one, at 94 s, equals the
simulated four-slot optimum of 98-102 s. The measured step is 117-194 s.

**After.** Two suites and one shared fixture file:

- `run-queue`: the queue itself (the HARNESS-108, 111, 112, 126, 132, 138
  and 140 blocks);
- `run-status`: asking about it (the HARNESS-120, 121 and 141 blocks, which
  test `scripts/run-status.sh`);
- `.claude/tests/_run-queue.sh`: the fixture and helpers both source, named
  like `_lib.sh` so `selftest.sh` does not take it for a suite.

**The risk.** A split is where assertions go missing: a block that lands in
neither file, a case that passes in the new file because a helper it needs
is defined as empty, a floor set to whatever the new file happens to count.

**So the safety checks are these.** Every assertion title of the single
suite is in exactly one of the two, and the two floors sum to the single
suite's count, recorded in `floors.test.sh` as a sum (AC-2). Each suite
passes alone and both pass at once (AC-1, AC-3). One defect is put back in
each half's subject and watched to fail in that half (DV-1, DV-2).

**Per-run cost added.** The second suite calibrates `WAIT_STRETCH` and
builds the fixture trees again, about 2 s of work that used to happen once.
AC-5 bounds it: the two together may take at most 8 s more than the one.

**Is anything weaker? It must not be.** No production file changes and no
assertion changes.

**Shape of the cycle.** As HARNESS-132 and HARNESS-172: the change is to a
suite, so RED makes it and GREEN is a verified no-op.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh run-queue run-status floors selftest-needed`, and
CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (two suites, each whole by itself)** — Given the tree after the
  split, when `bash scripts/selftest.sh run-queue` and `bash
  scripts/selftest.sh run-status` are run separately, then each passes at
  its floor, and `.claude/tests/_run-queue.sh` is run as a suite by
  neither `selftest.sh` nor `selftest.sh --changed`. *Control:* a fixture
  tests directory holding `_run-queue.sh` and no floor for it passes the
  floors audit; the same file named `run-queue-lib.test.sh` fails it, as any suite
  with no floor does.
- **AC-2 (the same assertions, each exactly once)** — Given the single
  suite as HARNESS-172 left it, with N executed assertions, when the two
  suites run, then `floors.conf` holds a floor for each, the two sum to N,
  and `floors.test.sh` asserts that sum as well as each value. Every
  assertion title of the single suite appears in exactly one of the two
  suites' `VERBOSE=1` output, byte for byte (DV-3). *Control:* with one
  floor lowered by one, the sum assertion fails.
- **AC-3 (they do not share anything)** — Given both suites started at the
  same moment (`SELFTEST_JOBS=2 bash scripts/selftest.sh run-queue
  run-status`), when they finish, then both pass at their floors, five
  times in five (DV-4). Each works in a `mktemp` directory of its own and
  gives its fixture runs a queue directory inside it; a static assertion in
  each suite checks that its queue directory is under its own work
  directory. *Control:* a fixture copy of one suite with its queue
  directory set to a fixed path fails that static assertion.
- **AC-4 (selection sees the split)** — Given `selftest-needed.sh
  --suites`, when the changed path is `.claude/tests/_run-queue.sh`, then
  the answer is exactly `run-queue` and `run-status`, not `all`; when it is
  `scripts/run-status.sh`, the answer contains `run-status`; when it is
  `scripts/run-queue.sh`, it contains both. Every list of suites
  `selftest-needed.test.sh` pins over the real tree is updated to name
  `run-status` wherever the new suite's source names the changed path, and
  no pinned list loses a suite. *Control:* the pinned list for a
  `CLAUDE.md` change, unedited, fails once `run-status` exists and names
  `CLAUDE.md`.
- **AC-5 (the floor of the schedule drops, and the split is cheap)** —
  Given one serial CI run of the branch (DV-5), when the two suites' times
  are read, then the longer is at most 65% of the single suite's time from
  HARNESS-172's DV-3, and the two together are at most that time plus 8 s.
  *Control:* the unsplit suite is 100% of itself and fails the first half.

## Contract

**Writes:** `.claude/tests/run-queue.test.sh`, `.claude/tests/run-status.test.sh`, `.claude/tests/_run-queue.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

Every line number, count and list below was re-taken on 2026-12-23 on `main`
at `2020218`, after HARNESS-172 merged (`b023ba0`). The suite is 2,899 lines
and 1,048 executed assertions (`floors.conf` line 68, `floors.test.sh` line
170). Nothing from `6128275` is left in this section.

Six questions are with the user (PO-1 to PO-6, `## Notes`). A block that
depends on one says so and is written as the recommendation. If the user
decides otherwise, the block is rewritten before RED. **RED does not start
until PO-1 to PO-5 are answered**: four of them change an acceptance
criterion, and PLANNED is the last phase in which that needs no amendment.

**C-0. The premise, measured (PO-1).** `## Context` says the four-way CI
schedule cannot finish sooner than this suite. On the runs measured, it is
no longer this suite that bounds it. A schedule of four slots cannot finish
sooner than the longest suite, nor sooner than a quarter of all the suites'
time. The serial, colour-forced step gives every suite's time alone:

    run          date   suite    all suites  a quarter  four-way step, measured
    47886607406  12-07   93.9 s   386.3 s     96.6 s    (not read)
    49426268258  12-15   97.0 s   487.5 s    121.9 s    (not read)
    50740646557  12-21   95.3 s   414.2 s    103.6 s    (not read)
    51348410845  12-23   93.3 s   444.0 s    111.0 s    147.7 s
    51381046944  12-23   97.3 s   570.2 s    142.5 s    208.7 s

The first three rows are from HARNESS-172's AM-1 table (suite plus `rest`).
The last two were read again for this story from `gh run view <id> --log`:
each suite's time is its header to the next header in the serial step, and
the four-way step is its first line to its last. In eight of the nine runs
of that AM-1 table a quarter of the total is above the suite's time; the
one exception is 45676157091 (11-25: 95.2 s against 93.4 s).

Longest-first into four slots, simulated from the serial times of the last
two runs, with the suite whole and split three ways (the split adds 4 s of
set-up to the total):

    run          slots  whole    62/37    72/27
    51348410845  4      111.2 s  112.0 s  112.0 s
    51381046944  4      142.7 s  143.7 s  143.7 s
    51348410845  5       93.3 s   89.6 s   89.7 s
    51381046944  5      114.2 s  115.0 s  115.0 s

So at four slots the split is expected to cost about 1 s, not save any. At
five slots (`SELFTEST_JOBS=5`, which `## Out of scope` leaves to a later
story) it saves about 4 s on a fast runner and costs about 1 s on a slow
one. Where the boundary falls (62/37 or 72/27) changes nothing in either.
The simulation is of serial times; the measured four-way step is 33% to
46% longer than it, so it shows direction, not seconds.

What the split does buy, which the story did not claim: selection. Today a
change to `CLAUDE.md`, `.claude/harness/procedure.md`,
`.claude/agents/feature-developer.md`, `.claude/harness/project.conf` or
`scripts/run-status.sh` selects the whole suite in a local `--changed` run,
4 to 18 minutes on this host. After the split it selects `run-status` only
(C-3), and a change to `scripts/run-lock.sh` selects `run-queue` only.

**C-1. The boundary (PO-6).** Whole banner blocks move; no block is cut.
The parts of the file, with the executed assertions under each (counted
from `VERBOSE=1` output of the 1,048-assertion suite, HARNESS-172's DV-2
list; RED reads them again off its own run):

| Lines | Part | Assertions | Goes to |
|---|---|---|---|
| 1-82 | header comments | 0 | each paragraph with its subject (C-3) |
| 83-555 | work directory, fixture, instruments, waits, hold helpers, expected lines, `LIVE1`, `LIVE2`, `DEAD` | 0 | `_run-queue.sh` (line 83, the `_lib.sh` source, stays in each suite) |
| 556-1238 | HARNESS-132 (30), HARNESS-172 (12), HARNESS-108's blocks with HARNESS-126 R-1 (231) | 273 | `run-queue` |
| 1239-1461 | HARNESS-111, `--changed` queues | 111 | `run-queue` as planned; the one block that may move |
| 1462-1542 | HARNESS-112 (23), "C-4, C-6 the shipped pieces" (8) | 31 | `run-queue` |
| 1543-1657 | HARNESS-138's shims, `lock_to_dir` | 0 | `_run-queue.sh`: both halves call them |
| 1658-2131 | HARNESS-120 | 224 | `run-status` |
| 2132-2626 | HARNESS-121 | 326 | `run-status` |
| 2627-2774 | HARNESS-138 | 33 | `run-queue` |
| 2775-2849 | HARNESS-140 | 17 | `run-queue` |
| 2850-2898 | HARNESS-141 | 33 | `run-status` |

As planned: `run-queue` 465 and `run-status` 583 of the 1,048. With
HARNESS-111 moved: 354 and 694.

*No block's time is measured.* The CI logs cannot give it: `selftest.sh`
captures a suite's output and prints it when the suite ends, so in both
logs every heading of the suite carries the second the suite finished
(51381046944: one line at 16:33:38, the other 123 at 16:35:15). What
follows is an estimate from the waits each block must sit through at the
suite's settings (poll and heartbeat 1 s, `WAIT_STRETCH` 1.1 on CI), not a
reading:

- set-up, paid by each suite: the 1 s calibration, six fixture trees, three
  of them git checkouts, and the two solo runs. About 2 to 4 s.
- HARNESS-132: two `wait_until 1` that run out, children of 1 s and 3 s,
  a 1 s bound, a 1 s bound and 1 s grace. About 12 to 14 s.
- HARNESS-172: one 1 s bound that runs out. About 2 to 3 s.
- the nine holds, two polls each: about 20 to 22 s. Six are in
  HARNESS-108's blocks and three in HARNESS-111's.
- every other wait is a waiter's next 1 s poll after its holder ends, or a
  fixture run.

From those: `run-queue` as planned about 67 to 74 s and `run-status` about
18 to 25 s, of a single suite of 93 to 97 s. That is 70% to 78% for the
longer half, **over AC-5's 65%**. With HARNESS-111 moved to `run-status`:
about 53 to 60 s and 36 to 45 s, 56% to 63%, under 65% by a margin the
estimate cannot vouch for. HARNESS-111 in `run-status` is a `--changed`
queue block in a suite named for asking; the alternative that keeps the
names true is moving HARNESS-138 and HARNESS-140 (about 8 to 10 s), which
alone is not enough.

**The measurement that settles it (PO-6), before RED.** One
`workflow_dispatch` run of `gates.yml` on a scratch branch off `main` that
is never merged, with these lines added to `.claude/tests/run-queue.test.sh`
and nothing else changed. They add no assertion. After line 83:

    eval "$(declare -f describe | sed '1s/^describe /h158_describe /')"
    describe() { printf '  @h158 %s\n' "${EPOCHREALTIME:-$SECONDS}"; h158_describe "$@"; }
    printf '  @h158 %s set-up starts\n' "${EPOCHREALTIME:-$SECONDS}"

and before line 556, and again before `summary` on line 2899:

    printf '  @h158 %s mark\n' "${EPOCHREALTIME:-$SECONDS}"

Each `@h158` line carries the clock of the moment it was printed, so it
does not matter when the log shows it. Read the last 61 such lines of
`gh run view <id> --log` (the serial step is last; 58 headings and three
marks). Two things a heading does not mark: the two solo runs (lines
788-791) sit under HARNESS-172's heading and are set-up, and the shims
(1572-1656) sit under the "C-4, C-6" heading and wait for nothing. The
orchestrator writes the seconds per part into this block and pins the
boundary from them. If that run is not made, RED uses the planned boundary
and DV-5 decides, at the price of an `## Amendments` question if it misses.

**C-2. The shared file.** `.claude/tests/_run-queue.sh` is sourced by each
suite straight after `_lib.sh` and sources nothing itself. It holds:

- lines 85-555;
- lines 1543-1657, the shims and `lock_to_dir`, with their banner comment;
- the helpers one half defines and the other calls: `marker`, `has_marker`
  (1681-1682), `wrec`, `has_rec` (2161-2162), `h140_bytes` (2788-2795);
- the two solo runs (786-791), which set `SOLO_GATES` and `SOLO_SELF`.
  `run-status` reads `SOLO_GATES` (line 1815). They assert nothing;
- one new function, `dir_under <dir> <parent>`, which prints `inside` when
  `<dir>` is `<parent>` followed by `/` and at least one more character,
  and `outside` otherwise (C-4).

It asserts nothing: it holds no `assert_`, `_ok`, `_bad`, `rs_eq` or
`mk_eq` call, and no `describe` or `summary`. Each suite gets its own
`mktemp` work directory `W`, its own `Q="$W/q"` and its own six fixture
trees by sourcing it. `trap cleanup EXIT` is set by the sourcing shell, as
today.

Found by search on `2020218`, each a place where moved text would pass
while meaning less:

- **HARNESS-132's process counts.** `trace_externals` leaves out functions
  defined in the scripts it is given, and the block gives it
  `${BASH_SOURCE[0]}` and `_lib.sh` (lines 566-572). `new_case`,
  `wait_until`, `is_queued` and `wait_bounded` will be defined in
  `_run-queue.sh`, so `h132_count` and `h132_table` pass that file as a
  third script.
- **HARNESS-138 AC-4's scan of the suite's own source** (lines 2771-2773)
  greps `run-queue.test.sh` alone for a one-step `rm` and `mkdir` of the
  lock. After the split the text it guards is in three files. It reads the
  three joined (`cat` of the three into one `grep -cF`; `grep -c` over three
  names prints three lines). Its title stays byte for byte, though it says
  `run-queue.test.sh`: PO decision D-1 in `## Notes`.
- **No other name crosses the boundary.** Every upper-case variable set in
  one half and read in the other is in the list above (`SOLO_GATES`, `LTD`,
  `LTD_ARM`, `LTD_LOG`). File names under `$W` were not searched: a case
  that reads a file an earlier case in the other half wrote would fail in
  RED's first run of each suite alone, and DV-3 counts what ran.

**C-3. Names in the tree, and selection (PO-5).** `selftest-needed.sh
--suites` reads `.claude/tests/*.test.sh` only (line 374), so a path named
only in `_run-queue.sh` is named by no suite. What each part names, among
tracked paths, by the script's own `clean_hit` rule run over `2020218`:

| Path | Named in | After the split |
|---|---|---|
| `CLAUDE.md` | HARNESS-120, 121 (14 lines), header line 77 | `run-status` only |
| `.claude/harness/procedure.md`, `.claude/agents/feature-developer.md`, `.claude/harness/project.conf` | HARNESS-120 | `run-status` only |
| `scripts/run-status.sh` | HARNESS-120, 121, 141, header | `run-status` only |
| `scripts/run-lock.sh`, `scripts/attest.sh`, `scripts/check-boundaries.sh`, `scripts/ci-local.sh`, `scripts/selftest-needed.sh` | the queue blocks | `run-queue` only (`run-lock.sh` moves with HARNESS-111 if that block moves) |
| `scripts/run-queue.sh`, `scripts/gates.sh`, `scripts/selftest.sh` | both halves | both |
| `.claude/tests/floors.conf` | the fixture (124, 170, 238) and the header's `# fixture-only:` line | both headers keep the `# fixture-only:` line, so both are listed as not selected, as `run-queue` is today |
| `.gitignore` | the fixture only (line 246) | neither: it was the fixture's own file, never a read. D-2 in `## Notes` |

Each suite's header holds the literal path `.claude/tests/_run-queue.sh`
on a comment line, which is what selects it when that file changes. The
header paragraphs go with their blocks: "HARNESS-120 (asking)" (lines
64-78) to `run-status`, so that `run-queue` stops naming `CLAUDE.md` and
`scripts/run-status.sh`.

A change to `.claude/tests/_run-queue.sh` alone answers five suites, not
two: `grep-count`, `run-queue`, `run-status`, `shipped-docs` and `sigpipe`.
The three others come from R4's `add` rows, which match every `.sh`
(`selftest-needed.sh` lines 306-311). AC-4 says "exactly `run-queue` and
`run-status`", which only a change to `scripts/` could make true (PO-5).

Files that name the suite, by `grep -rn` over `.claude`, `scripts`,
`.github`, `CLAUDE.md` and `README.md` on `2020218`:

- `floors.conf` line 68 (its history comments from 1225 stay as history);
- `floors.test.sh` line 170, in the `COUNTS` table;
- `selftest-needed.test.sh`: the "not selected (fixture-only)" lists at
  1295, 1315, 1441 and 1853, which gain `run-status` after `run-queue`; the
  two `CLAUDE.md` lists at 1831-1843 and 1863-1875 and the procedure list
  at 1985-2010, where `run-status` **replaces** `run-queue` (seven and
  twelve suites, as now) - or is added beside it, if PO-5 goes the other
  way;
- `_lib.sh` line 32, a comment, which names both suites afterwards;
- the suite itself: lines 1102-1103 and 1425-1427 (rows of the
  `run_lock_full` and `run_lock_queues` tables, data, unchanged) and
  2772-2773 (above).

`dispatch.test.sh`, `procedure.test.sh`, `rules-trim.test.sh`,
`rules-map.conf`, `rules-corpus.txt`, `feature-developer.md` and
`procedure.md` name `run-status.sh` the script or the `run-queue:` output
prefix, not the suite. Nothing pins the number of suites, 38 today:
`selftest-needed.test.sh` counts them (`H115_M`, line 1199).

`selftest-needed.test.sh` and `floors.test.sh` spell the new file's path in
two pieces (`".claude/tests/""_run-queue.sh"`, as `H136_P` does on line
1970), so that neither names it and neither is selected when it changes.

**C-4. Floors, and the three added assertions (PO-3, PO-4).** N is 1,048.
The two floors are read off `bash scripts/selftest.sh <suite>`, never
counted from the source. The story adds exactly three assertions to the
two suites, and every added title begins with the 12 bytes `HARNESS-158 `,
the last a space. No title of the single suite begins with them (counted:
0 of 1,048):

    HARNESS-158 AC-3: run-queue: the queue directory every fixture run is given is inside this suite's own work directory
    HARNESS-158 AC-3 control: a queue directory at a fixed path outside the work directory is reported as outside
    HARNESS-158 AC-3: run-status: the queue directory every fixture run is given is inside this suite's own work directory

The first two are in `run-queue`, the third in `run-status`. The two
`AC-3:` assertions run after `rq_defaults` and compare `inside inside` with
`dir_under "$Q" "$W"` and `dir_under "$RQ_DIR" "$W"`. The control gives
`dir_under` the fixed path `/var/tmp/h158-fixed-queue` and expects
`outside`; nothing is created there. So the floors sum to 1,051:
`run-queue` 467 and `run-status` 584 as planned, 356 and 695 with
HARNESS-111 moved.

`floors.test.sh` gains, beside the two `COUNTS` rows:

- the sum: `run-queue` plus `run-status` in the real `floors.conf` equals
  `$((1048 + 3))`, written as that sum;
- AC-2's control: over a copy of the real file with one of the two lowered
  by one, the same sum is 1,050;
- AC-1's control, through `suites_without_floor` (line 55), over a fixture
  root with one floored suite: with `_run-queue.sh` beside it the answer is
  empty; with the same file named `run-queue-lib.test.sh` it is
  `run-queue-lib`. D-3 in `## Notes` says what this does not show.

`selftest-needed.test.sh` gains AC-4's three checks over the real suites
(`h115_real`, `h115_edit`): the five names for `_run-queue.sh` (PO-5),
`run-status` among the answer for `scripts/run-status.sh`, and both among
the answer for `scripts/run-queue.sh`. The floors of `floors` (9) and
`selftest-needed` (1,577) rise by what RED reads off its runs.
`.claude/harness/VERSION` goes to the next release number (180 today).

**C-5. The time bounds (PO-2).** The baseline is **95.3 s**: the mean of
the only two serial CI readings of the 1,048-assertion suite, 93.258 s
(run 51348410845) and 97.347 s (run 51381046944), HARNESS-172's DV-3. So
the longer suite is at most **62.0 s** (65% of 95.3) and the two together
at most **103.3 s** (95.3 plus 8).

What one run can decide. Two readings of the same suite were 4.1 s apart,
and the suite before it, unchanged over four runs, spread 1.8 s.

- *The 62.0 s bound.* A reading under about 60 s meets it and one over
  about 64 s misses it, whatever the runner. Between those the run cannot
  tell. C-1's estimate puts the planned boundary at 67 to 74 s, a miss.
- *The 103.3 s bound.* The expected sum is the baseline plus one more
  set-up, 97 to 99 s. A sum over about 108 s shows the split added
  something large: a hold that ran to its bound, a doubled fixture. A sum
  between 99 and 107 s says nothing either way, because the baseline is
  itself known only to about 2 s each side. This bound catches a gross
  cost and cannot show that the cost is 8 s or less.

One run is read and it stands. A second run is never taken to get a lower
figure. A miss is an `## Amendments` question, not a reason to cut a block
in two.

**C-6. Oracle partition.** AC-1 to AC-4 are **mechanical**: pin them
exactly. C-2's list of what crosses the boundary, C-3's tables and C-4's
three titles are **settled**: read them out. AC-5 is a measurement with
**settled** bounds (C-5). The boundary is settled once PO-6's measurement
is written into C-1; until then it is the planned one.

**C-7. The exact commands.** From the repository root. Output goes under
`.claude/state/`, which is ignored and writable in every phase. `<a>` and
`<b>` are the floors RED set for `run-queue` and `run-status`. `gh` is not
on Git Bash's `PATH` here; it is `"/c/Program Files/GitHub CLI/gh.exe"`.

The title lists (RED, C-9 steps 1 and 3; DV-3). The two HARNESS-140 titles
of lines 2807 and 2817 carry a process id, so the digits after
`run-queue.lock.` are replaced before comparing:

    git worktree add --detach ../h158-base "$(git merge-base origin/main HEAD)"
    git -C ../h158-base rev-parse HEAD:.claude/tests/run-queue.test.sh > .claude/state/h158-base.blob
    ( cd ../h158-base && VERBOSE=1 bash scripts/selftest.sh run-queue ) > .claude/state/h158-base.out 2>&1
    git worktree remove ../h158-base
    VERBOSE=1 bash scripts/selftest.sh run-queue > .claude/state/h158-rq.out 2>&1
    VERBOSE=1 bash scripts/selftest.sh run-status > .claude/state/h158-rs.out 2>&1
    for s in base rq rs; do grep '^    ok   ' ".claude/state/h158-$s.out" | sed 's/run-queue\.lock\.[0-9][0-9]*/run-queue.lock.PID/' | LC_ALL=C sort > ".claude/state/h158-$s.titles"; done
    LC_ALL=C sort -m .claude/state/h158-rq.titles .claude/state/h158-rs.titles > .claude/state/h158-both.titles
    wc -l .claude/state/h158-base.titles .claude/state/h158-rq.titles .claude/state/h158-rs.titles
    LC_ALL=C uniq -d .claude/state/h158-both.titles
    LC_ALL=C comm -23 .claude/state/h158-base.titles .claude/state/h158-both.titles
    LC_ALL=C comm -13 .claude/state/h158-base.titles .claude/state/h158-both.titles
    LC_ALL=C comm -13 .claude/state/h158-base.titles .claude/state/h158-both.titles | grep -vc '^    ok   HARNESS-158 '
    grep -cx 'run-queue: <a> passed, 0 failed' .claude/state/h158-rq.out
    grep -cx 'run-status: <b> passed, 0 failed' .claude/state/h158-rs.out

DV-1 (a queue defect, in `run-queue`). While it runs, start no full
`gates.sh`, no full `selftest.sh` and no `selftest.sh --changed` in this
worktree: those join the machine queue, and with the defect in place they
would take another session's lock. A run of named suites does not join it.

    bash scripts/mutate.sh scripts/run-queue.sh 's/^run_queue_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_queue_alive() { return 1; }/' -- bash scripts/selftest.sh run-queue > .claude/state/h158-dv1.log 2>&1
    grep -c 'over two poll intervals after it queued$' .claude/state/h158-rq.titles
    grep -c '^    FAIL .*over two poll intervals after it queued$' .claude/state/h158-dv1.log
    grep -cx '    FAIL AC-5 live: and the lock is byte-identical: a live pid is never reclaimed' .claude/state/h158-dv1.log
    grep -e '^run-queue: [0-9]* passed, [0-9]* failed$' -e '^=== mutate: ' .claude/state/h158-dv1.log
    bash scripts/mutate.sh --check

The expression changes line 207 of `scripts/run-queue.sh` and no other
(checked on `2020218` with `sed` to stdout and `diff`: `207c207`).

DV-2 (a status defect, in `run-status`). The expression changes line 107 of
`scripts/run-status.sh` and no other (checked the same way: `107c107`); it
drops one letter from `running`:

    bash scripts/mutate.sh scripts/run-status.sh "s/^    printf 'run-status: running: pid /    printf 'run-status: runing: pid /" -- bash scripts/selftest.sh run-status > .claude/state/h158-dv2.log 2>&1
    grep -cx '    FAIL HARNESS-120 AC-1 asked in A (the holder, at the same moment): stdout line 1' .claude/state/h158-dv2.log
    grep -cx '    FAIL HARNESS-120 AC-2 asked in B (running, holding the queue): stdout line 1' .claude/state/h158-dv2.log
    grep -c '^    FAIL ' .claude/state/h158-dv2.log
    grep '^    FAIL ' .claude/state/h158-dv2.log | grep -vcE ': stdout line [0-9]+$'
    grep -e '^run-status: [0-9]* passed, [0-9]* failed$' -e '^=== mutate: ' .claude/state/h158-dv2.log
    bash scripts/mutate.sh --check

DV-4 (both at once, three times; PO-4):

    for i in 1 2 3; do SELFTEST_JOBS=2 bash scripts/selftest.sh run-queue run-status; done > .claude/state/h158-dv4.log 2>&1
    grep -cx 'run-queue: <a> passed, 0 failed' .claude/state/h158-dv4.log
    grep -cx 'run-status: <b> passed, 0 failed' .claude/state/h158-dv4.log
    grep -c '^    FAIL ' .claude/state/h158-dv4.log

DV-5 (the measured times), once the branch is pushed. In the serial step
the three headers follow each other in name order, and `tail -3` takes the
serial step's, which is last:

    gh workflow run gates.yml --ref story/HARNESS-158-the-run-queue-suite-is-two-suites-so-nei
    gh run view <run id> --log | grep -E '=== (run-queue|run-status|security-audit) ===$' | tail -3
    gh run view <run id> --log | grep -c '=== _run-queue ===$'
    gh run view <run id> --log | grep -c '39 harness suite(s) passed\.$'

`run-queue`'s time is the first timestamp to the second, `run-status`'s the
second to the third.

**C-8. Callers of changed signatures.** No signature changes. Every
function moves with its name and arguments, and the one new function is
`dir_under`. By `grep -rn` over `.claude/tests`, `scripts` and
`.claude/hooks` on `2020218`: `dir_under`, `_run-queue.sh` and
`run-status.test.sh` are named nowhere; `run-queue.test.sh` is named by
itself (2772-2773), by `_lib.sh` line 32 and by `floors.conf`'s history
comments; no suite sources another suite. RED's handoff states that it ran
the same search on its own tree, and what it found.

**C-9. What RED shows.** The suites are both the test and the change, so
GREEN is a verified no-op: `git diff origin/main...HEAD -- scripts/` is
empty. In order:

1. The baseline list, C-7's first four commands and the `base` pass of the
   loop: 1,048 lines. It is taken once. GATES takes it again only if
   `.claude/state/h158-base.blob` no longer matches the merge-base's suite.
2. RED writes the new assertions of `floors.test.sh` and
   `selftest-needed.test.sh` (C-4) and runs those two suites before any
   file is split. They fail because `run-status` has no floor and
   `_run-queue.sh` is mapped by no rule. Paste those failures.
3. RED splits the file, runs each suite alone with `VERBOSE=1`, and runs
   the rest of C-7's title commands. All of DV-3's conditions must hold
   now, in RED, where a lost block is cheapest to find. RED reads `<a>` and
   `<b>` off these two runs.
4. RED runs `selftest-needed` with its pinned lists not yet edited: the
   `CLAUDE.md` lists fail (AC-4's control). Paste that, then edit the
   lists.
5. RED sets the floors and the `COUNTS` rows, bumps `VERSION`, and runs
   `floors` and `selftest-needed` green.

The three `HARNESS-158` assertions pass on arrival; the control among them
is what shows the other two can fail. The moved assertions are not
rewritten, so none is owed a mutation of its own; DV-1 and DV-2 put one
defect back per suite. No rule over the tree and no gate is added, so the
story owes no `## Gate probes` entry.

Local cost, from 4 to 18 minutes for one run of the single suite on this
host (`<u>` below), with `selftest-needed` not measured locally (28 to 37 s
on CI against the suite's 93 to 97 s) and taken as 5 to 20 minutes:

- RED: the baseline (1 `<u>`), the two suites alone (about 1.1 `<u>`),
  `selftest-needed` three times, `floors` twice. About 25 to 100 minutes.
- GATES: DV-1 (about 0.65 `<u>`), DV-2 (about 0.45), DV-3's two runs
  (about 1.1), DV-4's three (about 0.7 each), then the `--changed`
  self-test before the PR. About 30 to 140 minutes. Five runs for DV-4, as
  AC-3 now reads, would add about 1.4 `<u>`: 6 to 25 minutes.

## Deferred verifications

The exact commands are in `## Contract`, C-7. They are not repeated here as
blocks, because in this section a block is read as a pasted result. `<a>`
and `<b>` are the floors RED set for `run-queue` and `run-status`. DV-3,
DV-4 and DV-5 are written as PO-2, PO-3 and PO-4 recommend (`## Notes`);
if the user decides otherwise they are rewritten before RED.

**DV-1 (AC-1). A queue defect, caught in `run-queue`.** With
`run_queue_alive` in `scripts/run-queue.sh` made to return 1, and
`bash scripts/selftest.sh run-queue` run once, all of these **must** hold,
by C-7's DV-1 commands over the one log:

- the count of `    FAIL` lines that end `over two poll intervals after it
  queued` equals the count of such titles in `run-queue`'s own passing
  list, and that count is 9 with the planned boundary or 6 if HARNESS-111
  moved;
- the whole line `    FAIL AC-5 live: and the lock is byte-identical: a
  live pid is never reclaimed` is in the log exactly once;
- the summary line is `run-queue: <p> passed, <f> failed` with `<p>` plus
  `<f>` equal to `<a>`;
- the log's `=== mutate:` line says `restored (verified byte-for-byte`,
  and `bash scripts/mutate.sh --check` reports no stranded mutation.

A count below the list's is a failure of this DV, and so is one above it,
which would mean the needle matches a line it should not. RED cannot run
it to its end: it is owed on the tree the PR will carry. **Owner: GATES.**
Paste the output of each command of C-7's DV-1 block after the first, in
order.

Why it exists: a block that moved into a file where a helper it needs does
nothing would pass on arrival. This is the queue's oldest defect put back,
in the half that keeps the queue cases.

**DV-2 (AC-1). A status defect, caught in `run-status`.** With one letter
dropped from the `running:` line of `scripts/run-status.sh` (line 107), and
`bash scripts/selftest.sh run-status` run once, all of these **must** hold,
by C-7's DV-2 commands:

- each of the two whole lines `    FAIL HARNESS-120 AC-1 asked in A (the
  holder, at the same moment): stdout line 1` and `    FAIL HARNESS-120
  AC-2 asked in B (running, holding the queue): stdout line 1` is in the
  log exactly once;
- every `    FAIL` line ends `: stdout line <n>`: the count of those that
  do not is 0;
- the summary line is `run-status: <p> passed, <f> failed`, with `<f>` the
  count of `    FAIL` lines and `<p>` plus `<f>` equal to `<b>`;
- the restore line and `--check`, as in DV-1.

**Owner: GATES.** Paste the output of each command of C-7's DV-2 block
after the first, in order. The count of `    FAIL` lines is recorded, not
bounded: it is every answer that holds a `running:` line, which the source
does not give without a run.

**DV-3 (AC-2). Every title, exactly once.** The single suite is run with
`VERBOSE=1` on a worktree at the commit the branch left `main` from, and
the two suites on the story's tree. The three sorted lists of `    ok   `
lines are compared, with the process id in the two HARNESS-140 titles
replaced (C-7's title commands). All of these **must** hold:

- the baseline list has exactly 1,048 lines, `run-queue`'s exactly `<a>`
  and `run-status`'s exactly `<b>`, and `<a>` plus `<b>` is 1,051;
- `uniq -d` over the two lists merged prints nothing: no title is in both
  suites or twice in one;
- `comm -23` prints nothing: no title of the single suite is missing or
  changed;
- `comm -13` prints exactly three lines, and each begins
  `    ok   HARNESS-158 `: the `grep -vc` over it prints 0;
- each suite's own summary line is whole: each `grep -cx` prints 1.

RED runs this too (C-9, step 3), and it is owed again on the tree the PR
carries. **Owner: GATES.** GATES may use RED's lists instead of two new
runs only if `git diff <RED's commit> HEAD -- .claude/tests scripts` is
empty, and says so. Paste the `wc -l` lines, the output of `uniq -d` and
both `comm` commands (two are empty: say so beside each), and the three
counts. A comparison, not a mutation.

**DV-4 (AC-3). Both at once.** `SELFTEST_JOBS=2 bash scripts/selftest.sh
run-queue run-status`, three times in a row into one log: the whole line
`run-queue: <a> passed, 0 failed` **must** be there exactly 3 times, the
whole line `run-status: <b> passed, 0 failed` exactly 3 times, and the
count of `    FAIL` lines **must** be 0. **Owner: GATES.** Paste the three
counts.

This is the DV that buys least for its cost. Each suite makes its own
`mktemp` directory by sourcing the shared file, so a shared path would be
a defect of construction and would show in every run, not one in five. CI
also runs the two beside each other in the four-way step of every PR run.

**DV-5 (AC-5, AC-1). The measured times.** One `workflow_dispatch` run of
`gates.yml` on the story's branch. From its serial step: the time from the
`=== run-queue ===` header to the `=== run-status ===` header, and from
that to the `=== security-audit ===` header. The longer **must** be at
most 62.0 s and the two together at most 103.3 s (C-5). In the same log
the count of lines that end `=== _run-queue ===` **must** be 0 and the
count of lines that end `39 harness suite(s) passed.` **must** be 2, one
for each self-test step (run 51381046944 has 2 for 38). It cannot run before
the branch is pushed. **Owner: GATES**, once the branch is pushed and
before the PR opens. Paste the run id, the three header lines, the two
differences in seconds and the two counts. One run, read once: C-5 says
what it can and cannot decide.

Also record in `## Notes`, without a bound, the four-way step's duration
on that run beside C-0's 147.7 s and 208.7 s. C-0 expects no fall.

Budget (`rules.md`, "Mutation work per story"): two mutations, one per
suite, because the story's claim is about two files and a defect caught in
one says nothing about the other. No assertion is rewritten, so none is
owed for a corrected test. Each runs once, against the one suite that
holds its assertions.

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

Planned by `bash scripts/plan.sh write HARNESS-158` from `.claude/harness/models.conf`.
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

- **`SELFTEST_JOBS=5` on CI** (the audit's step (c)). It wants two trial
  runs of its own after this lands.
- **Changing any assertion, wait or bound.** The split moves text.
- **Splitting any other suite.** `selftest` (55 s) and `boundaries` (47 s)
  are next longest; nothing here touches them.
- **`scripts/` files.**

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
- The repository is public, so this saves wall time on the harness's own
  PRs and no money. The audit's 18-25% of harness PR CI wall counts its
  step (c), five jobs, as well; the two halves of item 9 alone are less.
- A local `--changed` run that selects both suites runs them in whatever
  slots `SELFTEST_JOBS` gives it; nothing else changes locally.
- 2026-12-22: `depends_on` moved from HARNESS-157 to HARNESS-172. The user
  stopped HARNESS-157 that day, and HARNESS-172 replaces it. The reason for
  the ordering is the same: both stories rewrite the same queue cases, and
  AC-5 needs the single suite's CI time, which is now HARNESS-172's DV-3.
  Each `HARNESS-157` in this file now reads `HARNESS-172`; nothing else in
  a criterion changed.
- **To re-check before RED, not yet decided.** HARNESS-172 makes the nine
  "has not started" holds wait for an event and does not halve the poll.
  The audit's 45-50 s floor, which C-5's 65% was set against, assumed both
  halves of item 9. The single suite this story will split is expected to
  take about 85 s on CI, not the 73-76 s HARNESS-157's branch measured.
  65% is a share of whatever HARNESS-172's DV-3 measures, so AC-5 is still
  well formed; whether C-1's boundary can reach it is for RED's block
  timings to say, as C-1 already provides.
- DV-1's expression, HARNESS-157's probe P-1, which is on no merged
  branch: `s/^run_queue_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_queue_alive() { return 1; }/`
  on `scripts/run-queue.sh`. GATES checks it changes exactly one line.
- **Re-planned 2026-12-23 against `main` at `2020218`, after HARNESS-172
  merged.** `lead-po`, PLANNED row, planned on `fable`, resolved
  `claude-fable-5-2`; dispatched by the orchestrator, no override stated in
  the brief. `## Contract` and `## Deferred verifications` are rewritten;
  `## Acceptance criteria` are untouched and wait for the user. The
  "to re-check before RED" note above is answered by C-0, C-1 and C-5.
  `## Context` still carries the figures of `6128275` (2,794 lines, 1,027
  assertions, "at 94 s equals the simulated optimum"): read C-0 instead.
- **Nothing merged since `6128275` delivers part of this story.**
  `git diff --stat 6128275..HEAD` is 74 files. Of this story's seven it
  touches five: the suite (HARNESS-172), `selftest-needed.test.sh`, the two
  floors files and `VERSION`, which is why every line number moved. It does
  not touch `scripts/run-queue.sh`, `run-status.sh`, `run-lock.sh` or
  `selftest.sh`. No `run-status.test.sh` or `_run-queue.sh` exists. The two
  new files that name `run-status`, `rules-map.conf` and `rules-corpus.txt`,
  name the script, not a suite (C-3's list).
- **The block times could not be read from the CI logs.** The orchestrator
  expected each `describe` heading in the serial step to carry its own
  time. It does not: a suite's output is captured and printed when the
  suite ends (C-1). No per-block time is measured anywhere yet.
- **Questions with the user, 2026-12-23. RED waits for PO-1 to PO-5.**
  - **PO-1. Is the story still worth doing?** C-0: at four slots the split
    is expected to cost about 1 s on CI and save none; the schedule is
    bound by a quarter of the total, not by this suite. It pays at five
    slots (about 4 s on a fast runner), which is out of scope here, and it
    narrows local selection (C-0, last paragraph). Recommended: go on, as
    the step that makes five slots worth trying and for the local
    selection, and say so in `## Context`; or stop it and re-plan it with
    the five-slot story.
  - **PO-2. AC-5's baseline.** "The single suite's time from HARNESS-172's
    DV-3" is two readings, 93.3 and 97.3 s. Recommended: 95.3 s, their
    mean, written into the criterion as 62.0 s and 103.3 s (C-5).
  - **PO-3. AC-2 against AC-3.** AC-2 says the two floors sum to N; AC-3
    adds assertions to both suites, so they sum to N plus those. And "byte
    for byte" cannot hold for the two HARNESS-140 titles that carry a
    process id. Recommended: N plus the named additions; the same but for
    that id (C-4, DV-3).
  - **PO-4. AC-3's control and its five runs.** "A fixture copy of one
    suite with its queue directory set to a fixed path" would run a whole
    suite, 4 to 18 minutes, against a queue outside its work directory.
    Recommended: the same check given a fixed path (C-4), and three runs
    together, not five (DV-4).
  - **PO-5. AC-4, twice.** "Exactly `run-queue` and `run-status`" is false:
    three suites that scan every `.sh` are selected too (C-3). And "no
    pinned list loses a suite" would make `run-queue` keep naming
    `CLAUDE.md` and the procedure file, which it will no longer read, so
    the longer suite would still run on every change to them. Recommended:
    the five names; `run-status` replaces `run-queue` in those three lists.
  - **PO-6. Measure the blocks on CI before RED?** C-1: by estimate the
    planned boundary misses 65% (70% to 78%), and moving HARNESS-111 meets
    it narrowly. Recommended: one scratch-branch run with C-1's lines,
    about ten minutes of CI and no local run, then pin the boundary.
- **PO decisions made here, for the user to overrule.**
  - **D-1.** HARNESS-138 AC-4's scan reads the three files joined and its
    title stays as it is, though the title names `run-queue.test.sh` alone
    (C-2). `## Out of scope` says no assertion changes: this one's title
    and expected value do not, and its input follows the text it guarded.
    Leaving it on one file would let the pattern it forbids into the other
    two unseen.
  - **D-2.** `.gitignore` stops selecting the suite (C-3). It was named
    only where the fixture writes its own `.gitignore`.
  - **D-3.** AC-1's control is `suites_without_floor` over a fixture root
    in `floors.test.sh` (C-4). That function is the suite's own copy of the
    audit, not `selftest.sh`'s. What shows `selftest.sh` itself does not
    run the file is DV-5's two counts on the real tree in CI.
- **No epic.** `epic:` is empty, so there is no done-when to read these
  criteria against. The claim the story was planned on is the audit's item
  9, and C-0 is the check of it.
