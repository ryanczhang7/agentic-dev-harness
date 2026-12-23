---
id: HARNESS-172
title: The run-queue suite's has-not-started checks wait for two observed polls, not for a fixed time
slug: the-run-queue-suite-s-has-not-started-ch
epic: 
type: chore
status: done
phase: DONE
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

**The gate that fails if this story breaks:** none of `gates.sh`'s. Every
gate in this repository's `project.conf` is unconfigured
(`bash scripts/gates.sh --list`, 2026-12-22: all eight read
`<unconfigured>`, with no `covers` line), so no gate reads
`.claude/tests/`, and none can be put in `required_gates`. The artifact is
judged by the harness self-test suite `run-queue`
(`bash scripts/selftest.sh run-queue`), with `floors` for the pinned
count. CI runs both on every PR: `gates.yml`'s `selftest.sh --ci` step
runs every suite when the diff changes a harness path, and this one does.
That run is what fails if a hold, a precondition or the floor breaks.

**Epic.** None, and nothing to check a done-when against:
`docs/backlog/epics/` is empty in this repository, so there is no
run-queue or harness-speed epic this story belongs to. The audit that
names the suite's cost is `docs/wiki/audits/runtime-cut-2-2026-12-08.md`
(ST2-2), and the story that follows this one is HARNESS-158.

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
  queued" assertions (C-2) is read after a hold on that case's waiter,
  with no fixed sleep and nothing else that waits between the waiter
  queuing and the read, and before each the suite asserts
  `<label>: precondition: the waiter was seen to poll the queue twice before that was read`,
  which passes only on `polled`. *Control:* the baseline has none of the
  nine precondition titles in its `VERBOSE=1` output, and five lines that
  match `^ *sleep (3\.5|2\.5)( |$)` where the story has none (DV-2).
- **AC-4 (the leak is caught every time)** — Given `scripts/run-queue.sh`
  with the defect of C-3 put back (a waiter that stops waiting after one
  poll), when the suite runs beside three other suites
  (`SELFTEST_JOBS=4`), then every one of the nine "has not started ... over
  two poll intervals after it queued" assertions fails, in each of three
  runs. *Control:* the restored tree, run once under the same load, passes
  at its full count.
- **AC-5 (the same assertions)** — Given the suite before and after, when
  both run with `VERBOSE=1`, then every assertion title of the baseline is
  present after, byte for byte, and passes; the only difference allowed is
  the pid inside the two HARNESS-140 titles that carry one, which changes
  from run to run. The executed count is the baseline's 1,027, plus the
  nine precondition assertions of AC-3, plus the assertions of the helper
  block, whose titles all begin `HARNESS-172 AC-1: ` or
  `HARNESS-172 AC-2: `, and nothing else; the floor is raised to that count
  and not lowered. *Control:* DV-2's comparison, which fails on one missing
  title and on one added title of any other shape.
- **AC-6 (no slower)** — Given one serial CI run of the branch, when the
  suite's time is read, then it is at most 100 s (AM-1; the 12-07 run
  read 94 s; DV-3). *Control:* a hold that ran to its 60 s bound at one site alone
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

RED may amend any block below, in place, with the reason written beside the
change, and GREEN builds what the amended block says. GREEN is a no-op here,
so in practice GATES runs C-7's commands against what the amended block
says. The acceptance criteria are frozen; this section is not.

Line numbers are those of `main` at `2b31301`. `2b31301` differs from
`05d349d` in three story files only, so they are also the lines at
`05d349d`.

**C-0. The observable (settled: read out).** What counts as one poll is one
line of the waiter's stderr file that **begins** with these 35 bytes, the
last a space:

    run-queue: still queued behind pid 

It is printed in one place, `scripts/run-queue.sh`, `run_queue_acquire`:

    336          last=$SECONDS
    337        elif [ $(( SECONDS - last )) -ge "$beat" ]; then
    338          printf 'run-queue: still queued behind pid %s in %s: %s (waited %s)\n' \
    339            "$pid" "$where" "$command" "$(run_queue_span $(( SECONDS - t0 )))" >&2
    340          last=$SECONDS
    341        fi
    342        sleep "$poll"
    343        continue

The anchor is the start of the line, matched as `is_queued` matches its
own: `case "$l" in "run-queue: still queued behind pid "*)`. Never a
floating match: the third queued line (line 335) holds the words
`If pid <n> is not that run`, and the second begins `run-queue:   behind pid`.
Neither begins with the 35 bytes.

*Does a healthy waiter print one on every pass after the first?* Yes, at
the suite's settings (`HARNESS_RUN_QUEUE_POLL=1`,
`HARNESS_RUN_QUEUE_HEARTBEAT=1`, lines 454-455). Pass 1 finds the live
holder, prints the three `queued:` lines and sets `last` (line 336). Every
later pass comes after `sleep 1` (line 342), so `SECONDS`, which counts
whole seconds, has gone up by at least 1, and `1 -ge 1` is true: the pass
prints one line and sets `last` again. So line *k* means the waiter has come
back from *k* polls and chosen to wait again each time. If a `sleep 1` ever
returned short of a whole second, that pass would print nothing and the
next would: the hold would last one poll longer and would not be wrong.

*Can a waiter with C-3's defect print one before it leaves?* No, at these
nine sites. Pass 1 prints the queued lines, sleeps, and removes the lock
(line 343 as mutated). It falls through to line 349,
`[ -e "$lock" ] && ... || continue`, and the lock is gone, so it continues.
Pass 2 links its own record and returns at line 318. Line 338 is reached
only on a pass after the first that finds a lock with a live pid, and that
needs a third run to take the queue between the removal and the next link.
None of the nine sites has a third run: the holder does not take the queue
twice, and a planted lock is planted once.

Both were also run, on 2026-12-22, on this host (Git Bash, bash 5.3.15):
one waiter behind a planted lock whose pid was a live `sleep`, with a poll
and a heartbeat of 1 s, each stderr line stamped as it arrived (seconds).
The mutant was a copy of the script with C-3's expression applied.

    healthy   05.585  run-queue: queued: test waits for another harness run ...
              06.782  run-queue: still queued behind pid 1083 in /ghost: c (waited 0m01s)
              07.974  run-queue: still queued behind pid 1083 in /ghost: c (waited 0m02s)
              09.165  run-queue: still queued behind pid 1083 in /ghost: c (waited 0m04s)
              (one more on each of the next three passes, 1.18 to 1.20 s apart)
    mutant    17.490  run-queue: queued: test waits for another harness run ...
              18.720  run-queue: starting test after waiting 0m01s.
              (no still queued line)

So here a healthy hold ends about 2.4 s after the queued line. That is a
reading on one unloaded host, not a bound.

**C-1. The helpers.** Four functions beside `wait_until`, in
`.claude/tests/run-queue.test.sh`. All four read with builtins only, as
`is_queued` does, so a hold starts no process per 0.2 s poll except
`wait_until`'s own `sleep` (HARNESS-132 removed the others).

| Name and arguments | What it does | Returns |
|---|---|---|
| `polls_seen <errfile>` | sets `POLLS_SEEN` to the number of lines of the file that begin with C-0's 35 bytes; 0 for a file that is not there | 0 always |
| `started_or_polled <tree> <errfile>` | the test `wait_until` repeats: true when `is_started <tree>`, or when `polls_seen` gives 2 or more | 0 when true, 1 when not |
| `hold_wait <seconds> <tree> <errfile>` | `wait_until <seconds> started_or_polled <tree> <errfile>`, then sets `HOLD_SAW` to one word | 0 always |
| `hold_polls <label> <tree> <errfile> [seconds]` | `hold_wait` with `<seconds>`, 60 when not given, then exactly one assertion | 0 always |

- **The three words.** `HOLD_SAW` is `started`, `polled` or `neither`.
- **How `started` wins.** After `wait_until` returns, `hold_wait` tests
  `is_started <tree>` first. If the marker `<tree>/m/k/started` is there,
  the word is `started`, whatever the count of lines. Only if it is not
  there does it count the lines again: `polled` at 2 or more, else
  `neither`. A marker that appears after that test is not lost: the "has
  not started" assertion reads the same marker next and fails.
- **The upper bound, and what happens at it.** `<seconds>` is
  `wait_until`'s: it gives up once `<seconds>` x 5 polls are spent and
  `<seconds>` x `WAIT_STRETCH` seconds have passed. At the bound the word
  is `neither`, `hold_polls`' assertion fails, and the suite goes on to the
  next line. Nothing aborts and nothing hangs. The nine sites pass no
  fourth argument, so their bound is 60, the same as every
  `wait_until 60` beside them. It is never lowered to save time. The
  fourth argument exists so that AC-2 can be tested in about a second.
- **The assertion.** `assert_eq "<label>: precondition: the waiter was seen to poll the queue twice before that was read" polled "$HOLD_SAW"`.
- **The names.** `HELD` is already a variable of this suite (line 2143),
  so the word is in `HOLD_SAW`. `HOLDING` (line 468) is `hold_run`'s and is
  not touched.

Why two polls: the assertions' own words are "over two poll intervals after
it queued". Two lines are two polls the waiter came back from and went on
waiting.

Why the assertion is inside `hold_polls`: a site that loses its hold loses
an executed assertion, and the suite then falls below its floor. That is
what pins the nine sites, and it is why this story adds **no static scan**
of the suite's source. HARNESS-157's scan for fixed sleeps cost two
returns to RED on spellings it could not see.

**C-2. The nine sites (settled: read out).** At each, the fixed sleep is
replaced by one `hold_polls` call with three arguments, on the same tree
and stderr file as the `wait_until 60 started_or_queued` line above it,
which stays. Nothing else at the site changes, and no title changes.

| Site (function, line) | `wait_until` | Sleep today | Assertion | Label | Waiter's tree, stderr |
|---|---|---|---|---|---|
| `pair_case` (692), three calls | 700 | 701 `sleep 3.5` | 702 | `ac1-gg`, `ac1-gs`, `ac1-sg` | `$B`, `$W/$lbl-B.err` |
| live pid (no function) | 857 | 858 `sleep 2.5` | 859 | `AC-5 live` | `$B`, `$W/ac5-live.err` |
| `bypass_case` (904), two calls | 911 | 912 `sleep 2.5` | 914 | `ac6-wrong-pid`, `ac6-wrong-path` | `$B`, `$W/$lbl.err` |
| `changed_pair` (1158), two calls | 1165 | 1166 `sleep 3.5` | 1169 | `AC-1 every suite`, `AC-1 subset` | `$t`, `$W/$lbl-B.err` |
| reverse (no function) | 1232 | 1233 `sleep 3.5` | 1234 | `AC-2 reverse` | `$A`, `$W/ac2r-A.err` |

At two sites another assertion already stands between the sleep and the
"has not started" one: line 913 in `bypass_case` ("B queues behind the
live holder") and lines 1167-1168 in `changed_pair` (the `--changed`
header). They stay where they are. They wait for nothing, which is all
AC-3 asks of what stands between the hold and the read.

These five are the only lines of the suite that match
`^ *sleep (3\.5|2\.5)( |$)` (counted on main: 5). After the story the count
is 0.

The nine titles, as `VERBOSE=1` prints them after `    ok   `:

    ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
    ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    AC-5 live: the run has not started its work, over two poll intervals after it queued
    ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
    ac6-wrong-path: B has not started its work, over two poll intervals after it queued
    AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued

The nine new precondition titles, one per label:

    ac1-gg: precondition: the waiter was seen to poll the queue twice before that was read
    ac1-gs: precondition: the waiter was seen to poll the queue twice before that was read
    ac1-sg: precondition: the waiter was seen to poll the queue twice before that was read
    AC-5 live: precondition: the waiter was seen to poll the queue twice before that was read
    ac6-wrong-pid: precondition: the waiter was seen to poll the queue twice before that was read
    ac6-wrong-path: precondition: the waiter was seen to poll the queue twice before that was read
    AC-1 every suite: precondition: the waiter was seen to poll the queue twice before that was read
    AC-1 subset: precondition: the waiter was seen to poll the queue twice before that was read
    AC-2 reverse: precondition: the waiter was seen to poll the queue twice before that was read

The source has five lines that hold `over two poll intervals after it
queued` (702, 859, 914, 1169, 1234), which make the nine titles, and no
other. A failing assertion prints `    FAIL <title>` (`_lib.sh` line 47),
so C-7's two needles count exactly these and the nine preconditions. They
are the needles HARNESS-157's runs were counted with.

Not changed: the `sleep 2` of the three-way case (760), which stands before
no "has not started" assertion; `value_case` (1024), whose "has not started"
makes no claim about two polls; the `sleep 600` that holds a live pid
(852); the HARNESS-132 block's own children (596-663); every `wait_until`
and `wait_bounded` bound; `POLL=1` (89); the heartbeat of 1 s (454).

One title's wording is now looser than what happens, and it stays byte
for byte: "AC-3: with a heartbeat of 1 s and A held over 3 s, at least one
still-queued line naming A". A is no longer held for a fixed 3 s. The
assertion is safer than before, because the `ac1-gg` hold returns `polled`
only once two such lines are in the file it reads.

**C-3. The defect, and what must go red (settled: read out).** HARNESS-157's
probe P-2, unchanged:

    /^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}

It changes one line of `run_queue_acquire`, line 343: `continue` after
`sleep "$poll"` becomes `rm -f "$lock"`. The waiter then removes the
holder's lock after its first poll and takes the queue on the next pass.
Checked against `2b31301` on 2026-12-22 with `sed` to stdout and `diff`:
`343c343`, one line.

With it, all nine "has not started" titles of C-2 **must** fail, and so
must the nine precondition titles (each reads `started`). The mutated
waiter prints no `still queued` line (C-0), so each hold ends only when
the leaking run writes its start marker, however long that takes up to the
bound. The one way a "has not started" title could stay green is a leaking
run that takes longer than 60 s x `WAIT_STRETCH` to start its work; then
the precondition reads `neither` and is still red.

The other four race probes of HARNESS-157 (P-1, P-3, P-4, P-5) are **not**
re-run: this story changes no poll and shortens no window, and each of
those defects makes the waiter start at once, which a hold that also ends
on `started` sees at least as soon as a sleep did.

**C-4. What RED shows.** The suite is both the test and the change, so:

1. RED writes one block of assertions for the helpers (AC-1, AC-2) before
   the helpers exist, runs the suite, and pastes those failures. The block
   uses fixture files and a fixture tree under `$W` and starts no fixture
   run. Every title in it begins `HARNESS-172 AC-1: ` or
   `HARNESS-172 AC-2: `, and none ends with either of C-7's two phrases.
   The suite runs under `set -u`, so the block must not read an unset
   `HOLD_SAW` or `POLLS_SEEN` bare: the failing run has to reach its
   summary line with failed assertions, not stop at an unbound variable.
   At least these, each its own assertion:
   - `polls_seen` gives 0 for a file that is not there, 0 for the three
     queued lines alone, 1 for them and one line, 2 for them and two;
   - a line that holds the 35 bytes after two leading spaces is not
     counted;
   - `hold_wait 60` over a file with two lines and no marker gives `polled`,
     and returns in under 10 s by `$SECONDS` (it must not wait out a bound
     whose event is already there; 10 is far above one 0.2 s poll on a
     loaded host and far below 60);
   - over a tree with the marker and a file with no line, `started`;
   - over a tree with the marker and a file with two lines, `started`;
   - AC-2, in a subshell with its stdout sent to a file and its counters
     written out: `hold_polls <label> <tree> <file> 1` over the three
     queued lines and no marker leaves `HOLD_SAW` as `neither`, adds one to
     the failed count and none to the passed, and prints the whole line
     `    FAIL <label>: precondition: the waiter was seen to poll the queue twice before that was read`.
     The subshell keeps that deliberate failure out of the suite's own
     count and out of its stdout. This is the only call in the block that
     waits out a bound.
2. RED adds the helpers and converts the nine sites. The suite passes.
3. The nine sites are tests corrected while the code they test exists, and
   the nine preconditions pass on arrival, so both are earned by one
   mutation (`rules.md`): RED runs C-7's first command once, with no load
   beside it, and pastes the two counts, the eighteen FAIL lines and the
   restore line into the handoff. Each count **must** be 9. If either is
   lower, RED stops and reports; it does not adjust a bound or an assertion
   to get there.
4. RED reads the new executed count off the run, raises the floor in
   `floors.conf` (line 68) and the pin in `floors.test.sh` (line 170) to
   it, and bumps `.claude/harness/VERSION` to the next release number (179
   today, so 180 unless another story lands first). The count is 1,027,
   plus 9, plus the assertions of step 1's block.

GREEN is a verified no-op: `git diff origin/main...HEAD -- scripts/` is
empty.

No rule over the tree and no gate is added or changed, so the story owes no
probe of a real line beyond C-3's and no `## Gate probes` entry.

**C-5. Baselines (settled).** 1,027 executed assertions (`floors.conf`
line 68, `floors.test.sh` line 170). CI serial duration 94 s on 12-07
(audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, ST2-2); HARNESS-157's
story gives 96 and 95 s for 11-23 and 11-30, which the audit does not
repeat. Since AM-1 the 94 s is one run's reading and not AC-6's bound,
which is 100 s; that run's suite had 1,021 assertions, not the 1,027 of
this story's base. Local wall time is not a criterion: a local run took 360 s on a
loaded host. Expected, not promised: on CI a hold of about 2.2 s in place
of 3.5 s at six executions and 2.5 s at three, less about 2 s for step 1's
one bounded wait, so a saving of about 6 s.

**C-6. Oracle partition.** AC-1, AC-2, AC-3 and AC-5 are **mechanical**:
pin them exactly. C-0's observable, C-2's sites and C-3's expression are
**settled**: read them out, do not redesign the event or tune the count of
polls. AC-4 is a deferred verification (DV-1). AC-6 is a measurement with
a **settled** bound; if it misses, that is an `## Amendments` question, not
a reason to shorten a bound.

**C-7. The exact commands.** Each is run from the repository root. Output
goes under `.claude/state/`, which is ignored and writable in every phase.
`<N>` is the floor RED set in C-4 step 4.

RED, C-4 step 3 (one mutated run, no load):

    bash scripts/mutate.sh scripts/run-queue.sh '/^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}' -- bash scripts/selftest.sh run-queue > .claude/state/h172-red-p2.log 2>&1
    grep -c '^    FAIL .*over two poll intervals after it queued$' .claude/state/h172-red-p2.log
    grep -c '^    FAIL .*: precondition: the waiter was seen to poll the queue twice before that was read$' .claude/state/h172-red-p2.log
    grep '^=== mutate: ' .claude/state/h172-red-p2.log

DV-1 (three mutated runs under four-way load, then one restored). Start
the first line in the background: HARNESS-157's ten loaded runs took
8,388 s, about 14 minutes each. While it runs, start no full `gates.sh`, no full `selftest.sh` and no
`selftest.sh --changed` in this worktree: those join the machine queue,
and with the defect in place they would remove another session's lock. A
run of named suites, as here, does not join it (`run_lock_queues`).

    bash scripts/mutate.sh scripts/run-queue.sh '/^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}' -- bash -c 'for i in 1 2 3; do SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates; done' > .claude/state/h172-dv1.log 2>&1
    grep -c '^    FAIL .*over two poll intervals after it queued$' .claude/state/h172-dv1.log
    grep '^    FAIL .*over two poll intervals after it queued$' .claude/state/h172-dv1.log | LC_ALL=C sort | uniq -c
    grep -c '^    FAIL .*: precondition: the waiter was seen to poll the queue twice before that was read$' .claude/state/h172-dv1.log
    grep -e '^  WAIT_STRETCH ' -e '^run-queue: [0-9]* passed, [0-9]* failed$' -e '^=== mutate: ' .claude/state/h172-dv1.log
    bash scripts/mutate.sh --check
    SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates > .claude/state/h172-dv1-restored.log 2>&1
    grep -cx 'run-queue: <N> passed, 0 failed' .claude/state/h172-dv1-restored.log

DV-2 (the same assertions, and the sleeps gone). The two HARNESS-140
titles of lines 2702 and 2712 carry a pid, which differs from run to run,
so the digits after `run-queue.lock.` are replaced before comparing.

    git worktree add --detach ../h172-base "$(git merge-base origin/main HEAD)"
    ( cd ../h172-base && VERBOSE=1 bash scripts/selftest.sh run-queue ) > .claude/state/h172-base.out 2>&1
    VERBOSE=1 bash scripts/selftest.sh run-queue > .claude/state/h172-after.out 2>&1
    for s in base after; do grep '^    ok   ' ".claude/state/h172-$s.out" | sed 's/run-queue\.lock\.[0-9][0-9]*/run-queue.lock.PID/' | LC_ALL=C sort > ".claude/state/h172-$s.titles"; done
    wc -l .claude/state/h172-base.titles .claude/state/h172-after.titles
    LC_ALL=C comm -23 .claude/state/h172-base.titles .claude/state/h172-after.titles
    LC_ALL=C comm -13 .claude/state/h172-base.titles .claude/state/h172-after.titles
    LC_ALL=C comm -13 .claude/state/h172-base.titles .claude/state/h172-after.titles | grep -v -e '^    ok   HARNESS-172 AC-[12]: ' -e ': precondition: the waiter was seen to poll the queue twice before that was read$'
    grep -c ': precondition: the waiter was seen to poll the queue twice before that was read$' .claude/state/h172-after.titles
    grep -cE '^ *sleep (3\.5|2\.5)( |$)' .claude/tests/run-queue.test.sh
    git worktree remove ../h172-base

DV-3 (the measured time), once the branch is pushed. `gh` is not on Git
Bash's `PATH` on this host; it is at `C:/Program Files/GitHub CLI/gh.exe`.

    gh workflow run gates.yml --ref story/HARNESS-172-the-run-queue-suite-s-has-not-started-ch
    gh run view <run id> --log | grep -E '=== [a-z0-9-]+ ===$' | grep -A1 '=== run-queue ===$' | tail -2

A `workflow_dispatch` run prints the header twice: once in the four-way
step, where the headers of a batch are milliseconds apart, and once in the
colour-forced step, which runs the suites one at a time and comes last.
`tail -2` takes the second pair. Checked on 2026-12-22 against
HARNESS-157's run 51112216340, where it gives 16:46:06.735 and
16:47:19.916. The log names the step `UNKNOWN STEP` on every line, so the
step cannot be selected by name.

**C-8. Callers of changed signatures.** None change. The four helpers are
new, and `wait_until`, `is_started`, `is_queued` and `started_or_queued`
keep their signatures and every caller. The suite sources `_lib.sh` only
(lines 81, 163, 225 and 232; the last three are inside fixture files it
writes), and no other suite sources it. Checked on `2b31301` with
`grep -rn` over `.claude/tests`, `scripts` and `.claude/hooks`:
`hold_wait`, `hold_polls`, `polls_seen`, `started_or_polled`, `HOLD_SAW`
and `POLLS_SEEN` are used nowhere today; `HELD` is, at lines 2143-2156,
which is why it is not the name. RED's handoff states that it ran the same
search on its own tree before adding the names, and what it found.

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

The exact commands are in `## Contract`, C-7. They are not repeated here as
blocks, because in this section a block is read as a pasted result.

**DV-1 (AC-4). The leak, three times under load, then the restored tree.**
With C-3's expression applied to `scripts/run-queue.sh`, and the suite run
three times while three other suites run beside it (`SELFTEST_JOBS=4`,
with `selftest`, `boundaries` and `gates`), all of these **must** hold, by
C-7's DV-1 commands over the one log:

- the count of `    FAIL` lines that end `over two poll intervals after it
  queued` is exactly 27;
- `sort | uniq -c` over the same lines gives nine lines, one per title of
  C-2, each with the count 3;
- the count of `    FAIL` lines that end `: precondition: the waiter was
  seen to poll the queue twice before that was read` is exactly 27;
- the log's `=== mutate:` line says `restored (verified byte-for-byte`,
  and `bash scripts/mutate.sh --check` reports no stranded mutation.

Then, on the restored tree, one run of the same four suites **must** print
the whole line `run-queue: <N> passed, 0 failed`, with `<N>` the floor RED
set: C-7's `grep -cx` prints 1.

A count of 26 or less, or any title with a count below 3, is a failure of
this DV. So is a count above 27, which would mean a needle matches a line
it should not.

RED cannot run this to its end: it is owed on the tree the PR will carry,
and RED's own single run is not under load. **Owner: GATES.** Paste the
output of each `grep` of C-7's DV-1 block, in order: the two counts, the
nine `uniq -c` lines, the three `WAIT_STRETCH` lines with the three
`run-queue:` summary lines and the restore line, the `--check` line, and
the restored run's count.

If any of the nine is green in any of the three runs, the story's claim is
false as built: stop and return it to the orchestrator with that run's
output for the case. Do not raise a bound, add a sleep or change an
assertion to get to nine.

Why it exists: it is the story's central claim, and the one HARNESS-157
could not meet. Why three runs under load: HARNESS-157's misses were one
run in three, and only under load.

**DV-2 (AC-3, AC-5). The same assertions, and the sleeps gone.** The suite
is run with `VERBOSE=1` on a worktree at the commit the branch left `main`
from and on the story's tree, and the two sorted lists of `    ok   `
lines are compared, with the pid in the two HARNESS-140 titles replaced
(C-7's DV-2 commands). All of these **must** hold:

- the baseline list has exactly 1,027 lines and the story's has exactly
  `<N>`;
- `comm -23` prints nothing: no baseline title is missing or changed;
- every line `comm -13` prints begins `    ok   HARNESS-172 AC-1: ` or
  `    ok   HARNESS-172 AC-2: `, or ends with the precondition phrase: the
  `grep -v` over it prints nothing;
- the story's list holds exactly 9 lines that end with the precondition
  phrase;
- the suite's source holds 0 lines that match
  `^ *sleep (3\.5|2\.5)( |$)` (5 on `main`).

RED could run it, but it is owed on the tree the PR carries, which a
return to RED would change. **Owner: GATES.** Paste the `wc -l` lines, the
output of both `comm` commands (the first is empty: say so beside it), and
the two counts. A comparison, not a mutation.

Why it exists: the user's condition that no assertion is lost, and
HARNESS-158 splits the suite by these titles next. The last count is the
half of AC-3 that the floor cannot show: a site that kept its sleep beside
a new hold would still run every assertion.

**DV-3 (AC-6). The measured time.** One `workflow_dispatch` run of
`gates.yml` on the story's branch. Its colour-forced step runs the suites
one at a time. The time from that step's `=== run-queue ===` line to the
next suite's header **must** be at most 100.0 s (AM-1; it said 94.0 s
when both results below were pasted) (C-7's DV-3 commands print
the two lines). It cannot run before the branch is pushed.
**Owner: GATES**, once the branch is pushed and before the PR opens. Paste
the run id, the two lines and the difference in seconds.

Why it exists: it shows an event hold costs no time, and its figure is the
baseline HARNESS-158's AC-5 is measured against.

Budget (`rules.md`, "Mutation work per story"): one mutation, the defect
put back for the central claim, which also earns the nine corrected sites
and the nine preconditions. It is run once by RED and three times in DV-1,
against the one suite that holds the assertions; the three suites beside
it are the load, not more verification. Not here, each on purpose:
HARNESS-157's ten loaded runs of the unmutated suite (one restored run
under load stands in; a hold that waits for an event cannot be too short,
and CI runs the suite again on the PR), and its other four race probes
(C-3 says why).

**Results, GATES, 2026-12-23, on e44ab67: DV-1 met, DV-2 NOT MET (one title), DV-3 met.**

**DV-1 result: met.** The two counts, the nine titles, the stretches with the summaries and the restore line, `--check`, and the restored run's count:

    27
    27
          3     FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
          3     FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
          3     FAIL AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued
          3     FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
          3     FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
          3     FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
          3     FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
          3     FAIL ac6-wrong-path: B has not started its work, over two poll intervals after it queued
          3     FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
    === mutate: scripts/run-queue.sh (1 line(s) changed by /^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}) ===
    === mutate: running bash -c for i in 1 2 3; do SELFTEST_JOBS=4 bash scripts/selftest.sh run-queue selftest boundaries gates; done ===
      WAIT_STRETCH 1.3
    run-queue: 962 passed, 86 failed
      WAIT_STRETCH 1.3
    run-queue: 959 passed, 89 failed
      WAIT_STRETCH 1.3
    run-queue: 961 passed, 87 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261223T135051Z.1753.bak) ===
    mutate: no stranded mutation; nothing of a previous run is in the tree.
    1

**DV-2 result: NOT MET.** The counts, `comm -23` (empty), the nine preconditions and the zero fixed sleeps all hold. The `grep -v` over `comm -13` had to print nothing and prints one line: a RED title begins `HARNESS-172 AC-1 control: `, which AC-5's closed list does not allow. The assertion itself passes and is one of the planned 12; only its title is wrong. In order: `wc -l`, `comm -23`, the `grep -v`, the preconditions, the sleeps:

      1027 .claude/state/h172-base.titles
      1048 .claude/state/h172-after.titles
      2075 total
    comm -23: []
    comm -13 | grep -v:
        ok   HARNESS-172 AC-1 control: started_or_polled is false over one still-queued line and no start marker (one poll is not polled)
    9
    0

The other 20 added titles, `comm -13` less that line:

        ok   AC-1 every suite: precondition: the waiter was seen to poll the queue twice before that was read
        ok   AC-1 subset: precondition: the waiter was seen to poll the queue twice before that was read
        ok   AC-2 reverse: precondition: the waiter was seen to poll the queue twice before that was read
        ok   AC-5 live: precondition: the waiter was seen to poll the queue twice before that was read
        ok   HARNESS-172 AC-1: hold_wait 60 over two still-queued lines and no marker reports polled, and returns in under 10 s (it does not wait out a bound whose event is there)
        ok   HARNESS-172 AC-1: hold_wait over a started tree and no still-queued line reports started
        ok   HARNESS-172 AC-1: hold_wait over a started tree and two still-queued lines reports started (started wins)
        ok   HARNESS-172 AC-1: polls_seen counts 0 in the three queued lines alone (line 2 begins 'run-queue:   behind pid', line 3 holds 'If pid')
        ok   HARNESS-172 AC-1: polls_seen counts 0 still-queued lines in a file that does not exist
        ok   HARNESS-172 AC-1: polls_seen counts 1 in the queued lines and one still-queued line
        ok   HARNESS-172 AC-1: polls_seen counts 2 in the queued lines and two still-queued lines
        ok   HARNESS-172 AC-1: polls_seen does not count a line holding the same words after two leading spaces (one real line, two indented: 1)
        ok   HARNESS-172 AC-1: started_or_polled is true over two still-queued lines and no start marker
        ok   HARNESS-172 AC-2: and it prints the whole precondition FAIL line for its label, once
        ok   HARNESS-172 AC-2: hold_polls at a 1 s bound over the queued lines only, no marker: HOLD_SAW neither, one failed assertion and no passed one
        ok   ac1-gg: precondition: the waiter was seen to poll the queue twice before that was read
        ok   ac1-gs: precondition: the waiter was seen to poll the queue twice before that was read
        ok   ac1-sg: precondition: the waiter was seen to poll the queue twice before that was read
        ok   ac6-wrong-path: precondition: the waiter was seen to poll the queue twice before that was read
        ok   ac6-wrong-pid: precondition: the waiter was seen to poll the queue twice before that was read

**DV-3 result: met.** Run 51348410845 (`workflow_dispatch`, head e44ab67, success); the difference is 93.3 s against 94.0 s:

    2026-12-23T13:57:23.8820270Z === run-queue ===
    2026-12-23T13:58:57.1400003Z === security-audit ===
    difference: 93.258 s

**Second round, GATES, 2026-12-23, on 496624f, after R-1: DV-2 met, DV-3 NOT MET.**

**DV-1 is not re-run.** The user approved keeping its result after R-1. R-1
changes the text of one title in the helper block, which is neither one of
the nine checks nor a precondition, and nothing they execute.

**DV-2 result after R-1: met.** `VERBOSE=1`, `run-queue: 1048 passed, 0
failed`, against the same baseline list. In order: `wc -l`, `comm -23`
(empty), the count of `comm -13`, the `grep -v` over it (empty), the
preconditions, the fixed sleeps:

      1027 .claude/state/h172-base.titles
      1048 .claude/state/h172-after.titles
    comm -23: []
    21
    comm -13 | grep -v: []
    9
    0

The 21 are the list above with the one title renamed.

**DV-3 result after R-1: NOT MET.** Run 51381046944 (`workflow_dispatch`,
head 496624f, success): 97.3 s against 94.0 s. It stands beside the first
round's 93.3 s; it was not repeated to get a lower one.

    2026-12-23T16:33:38.4936621Z === run-queue ===
    2026-12-23T16:35:15.8406687Z === security-audit ===
    difference: 97.347 s

The same measurement over the other serial runs among the last 40 successful
`gates.yml` runs, HARNESS-157's branch (which halved the poll) left out:

    47886607406  schedule           main  c159425  2026-12-07  93.9 s
    49426268258  schedule           main  3b20e2f  2026-12-15  97.0 s
    50740646557  schedule           main  6751f37  2026-12-21  95.3 s
    51348410845  workflow_dispatch  172   e44ab67  2026-12-23  93.3 s
    51381046944  workflow_dispatch  172   496624f  2026-12-23  97.3 s

What this shows: main's own last two serial runs are over 94 s, and the
story's two runs span about what main's three do. What it does not show: the
saving of about 6 s that C-5 expected. Five runs cannot settle a difference
of a second or two. By C-6 a miss is an `## Amendments` question.

**DV-3 under AM-1, 2026-12-23: met.** AM-1 raised the bound from 94.0 s to
100.0 s. Both runs already pasted above meet it; no new CI run was made.

    51348410845  e44ab67   93.258 s
    51381046944  496624f   97.347 s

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

- **AM-1 (AC-6).** It said the suite's time in one serial CI run of the
  branch is "at most 94 s, the 12-07 baseline". It now says "at most 100 s".
  The control is unchanged and still holds: a hold that ran to its 60 s
  bound at one site alone puts the suite over 140 s, which 100 s rejects.
  Why: 94 s was a single run's reading (93.9 s), and the lowest of the seven
  serial runs of the unconverted suite measured below. That run's suite had
  1,021 assertions, six fewer than the 1,027 this branch left `main` from.
  The only two serial runs of the 1,027 suite on `main` read 97.0 and
  95.3 s, so the unchanged suite misses 94 s both times. The suite before
  it, unchanged over four serial runs, read 94.8 to 96.6 s and misses 94 s
  four times in four. The highest reading of any of these, and of the
  branch's own two runs, is 97.3 s; 100 s is 2.7 s above it. What the new
  bound gives up: it no longer shows that the event hold saves time, and a
  real slowdown of up to about 4 s would pass it. The branch's two runs
  (93.3 and 97.3 s) against the base suite's two (95.3 and 97.0 s) show no
  slowdown, and they do not show C-5's expected saving of about 6 s either.
  HARNESS-158's AC-5 takes its baseline from this figure and should be read
  against a range of about 93 to 97 s, not one run.
  The user approved 94 -> 100 s on 2026-12-23, subject to this judgement.
- **Adjudicated AM-1:** `fable` (resolved claude-fable-5-2), 2026-12-23, upheld: read the run-queue suite's time, from its header to the next suite's in the colour-forced step, out of the logs of 16 `gates.yml` runs, of which 9 are not in the DV-3 table, and matched each run's commit to the suite it ran by git blob

  Method: `gh run view <id> --log`, the last `=== run-queue ===` line of
  each log to the header after it (`security-audit` in every run), and the
  suite's own summary line from the same step. `test` and `script` are the
  first ten hex digits of `git rev-parse <head>:.claude/tests/run-queue.test.sh`
  and `<head>:scripts/run-queue.sh`. `rest` is the time of every other suite
  in the same step (first header to last header, less the suite), as a
  reading of how fast that runner was.

    run          event              head     date   test        script      assertions  suite   rest
    45223333374  schedule           40cb34f  11-23  7818c6451f  29f7f2e6a1   901        95.5 s  327.5 s
    45676157091  workflow_dispatch  47de612  11-25  7818c6451f  29f7f2e6a1   901        95.2 s  278.5 s
    45900075305  workflow_dispatch  680f6ae  11-26  7818c6451f  29f7f2e6a1   901        96.6 s  341.1 s
    46479443479  schedule           9b7ad85  11-30  7818c6451f  29f7f2e6a1   901        94.8 s  316.3 s
    47886607406  schedule           c159425  12-07  60453e3b2a  70b847e470  1021        93.9 s  292.4 s
    49426268258  schedule           3b20e2f  12-15  8f907832c5  70b847e470  1027        97.0 s  390.5 s
    50740646557  schedule           6751f37  12-21  8f907832c5  70b847e470  1027        95.3 s  318.9 s
    51348410845  workflow_dispatch  e44ab67  12-23  80a703717e  70b847e470  1048        93.3 s  348.6 s
    51381046944  workflow_dispatch  496624f  12-23  8ddcda0aa3  70b847e470  1048        97.3 s  470.1 s

  Comparability. `git log origin/main -- .claude/tests/run-queue.test.sh
  scripts/run-queue.sh` ends at `ad0fd79` (HARNESS-145, 2026-12-07 20:58 UTC),
  which is not an ancestor of `c159425`: the 12-07 run came before it. So
  the suite this branch left `main` from (`8f907832c5`) has run serially on
  `main` twice only, 12-15 and 12-21, and both are in the orchestrator's
  table. No comparable run outside that table exists. I measured those two
  again from their logs and got the same figures. The inputs of my own are
  the first four rows: one earlier suite and one earlier script, byte for
  byte the same in all four (two on `main`, two on branches that did not
  touch either file), which gives the spread of an unchanged suite from run
  to run: 1.8 s, and all four over 94 s. The difference between the 12-07
  suite and the base is 59 lines that add six assertions over text and no
  wait, so its 93.9 s is near to comparable; it is still one run.

  Not counted, because the suite itself was changed: HARNESS-157's four
  runs (74.0, 75.9, 73.2, 76.2 s; the last two both at 1,051 assertions,
  3.0 s apart), 43886158056 of 11-16 (229 assertions, 43.0 s), and the
  runs of 11-02 and 11-09, whose trees have no such suite.

  What this does not settle. In the last five rows the two slowest readings
  (97.0, 97.3 s) are in the two runs whose other suites were slowest, and
  the 12-07 reading (93.9 s) is in the run whose other suites were
  fastest, which is what a slower or faster runner would give; five runs do
  not prove it, and in the first four rows the order holds for three and
  not for 11-25. The logs are not verbose, so they cannot show how long each
  hold took on CI, and so cannot say why the saving C-5 expected is not
  visible.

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

- PLANNED (2026-12-22), the PLANNED-phase checklist: `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Rewrote the Contract (C-0 to C-8) and the DVs; reworded AC-3 and AC-5 as PO decisions 1 and 2.
- RED (2026-12-23): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. Helpers and 12 helper assertions; nine sites converted; floor 1027 -> 1048; P-2 run once unloaded, 9 + 9 red, restored.
- ADJUDICATE R-1 (2026-12-23): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; upheld.
- RED, return R-1 (2026-12-23): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports. One title renamed and probed.

- ADJUDICATE AM-1 (2026-12-23): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; upheld.

- DIFF-REVIEW round 1 (2026-12-23): `lead-po`, planned on `fable`, resolved `claude-fable-5-2`, as the dispatch reports; no override. One Should-fix, routed RED (R-2); `Verdict: Ship.`

- RED, return R-2 (2026-12-23): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports. One assertion given a time limit and probed.

- DIFF-REVIEW round 2 (2026-12-23): `lead-po`, planned on `fable`, resolved `claude-fable-5-2`, as the dispatch reports; no override. No findings; `Verdict: Ship.`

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

All in `.claude/tests/run-queue.test.sh`, the one suite that holds the
assertions, run by `bash scripts/selftest.sh run-queue` (with `floors` for
the pinned count). Level: the harness's own bash suite; the helpers are
unit-tested on fixture files and fixture trees under `$W`, and the nine
sites are integration cases that already start real queued runs.

| AC | Test | Level | Oracle |
|---|---|---|---|
| AC-1 | `HARNESS-172 AC-1: ...` (10 assertions, block "HARNESS-172  the hold", after the HARNESS-132 block): `polls_seen` gives 0 for no file, 0 for the three queued lines, 1 and 2 for one and two `still queued` lines, 1 over one real line and two with two leading spaces; `started_or_polled` 0 over two lines, 1 over one (control); `hold_wait 60` gives `polled` in under 10 s over two lines, `started` over a marker with no line and with two lines | unit (fixtures) | mechanical |
| AC-2 | `HARNESS-172 AC-2: ...` (2 assertions): `hold_polls h172-ac2-control <tree> <q0> 1` in a subshell with its own `_pass`/`_fail` and stdout in a file leaves `neither 0 1` and prints the whole `    FAIL h172-ac2-control: precondition: ...` line once | unit (fixture, one 1 s bound) | mechanical |
| AC-3 | the nine `<label>: precondition: the waiter was seen to poll the queue twice before that was read` assertions, made by `hold_polls` at the five converted lines (C-2), each just before its "has not started" read; the five `sleep 3.5`/`sleep 2.5` lines are gone (count 0). Earned by C-3's mutation: all nine preconditions and all nine "has not started" titles red | integration | mechanical |
| AC-4 | not run in RED: DV-1, owner GATES (three mutated runs under `SELFTEST_JOBS=4`) | integration, loaded | deferred |
| AC-5 | the executed count: 1,027 + 9 + 12 = 1,048, pinned in `floors.conf` and `floors.test.sh`; the title-by-title comparison is DV-2, owner GATES | floor + comparison | mechanical, comparison deferred |
| AC-6 | not run in RED: DV-3, owner GATES (one serial CI run, at most 94 s) | CI measurement | settled bound, deferred |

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

Written by the Test Developer, RED, 2026-12-23 (`test-developer`, planned
`opus`, resolved Opus 5.5, `claude-opus-5-5`; no override).

**What RED built.** The story's change is the suite itself, so RED wrote all
of it and GREEN is expected to be a **verified no-op**: no production
change, `git diff origin/main...HEAD -- scripts/` empty. Nothing RED found
needs one: the queue already prints what the hold reads (C-0), and C-3's
mutation confirmed it at all nine sites.

- `.claude/tests/run-queue.test.sh`
  - four helpers beside `wait_until`/`started_or_queued`, exactly as C-1:
    `polls_seen <errfile>` (sets `POLLS_SEEN`), `started_or_polled <tree>
    <errfile>` (0/1), `hold_wait <seconds> <tree> <errfile>` (sets
    `HOLD_SAW` to `started`, `polled` or `neither`; `is_started` is tested
    first, so `started` wins), `hold_polls <label> <tree> <errfile>
    [seconds]` (bound 60 unless given, then exactly one `assert_eq "<label>:
    precondition: the waiter was seen to poll the queue twice before that
    was read" polled "$HOLD_SAW"`). Builtins only, as `is_queued`; the match
    is `case "$l" in "run-queue: still queued behind pid "*)`, anchored at
    the line's start. `POLLS_SEEN` and `HOLD_SAW` are initialised to empty
    beside them.
  - a block `describe "HARNESS-172  the hold: ..."` right after the
    HARNESS-132 block (before the solo runs), 12 assertions, titles all
    beginning `HARNESS-172 AC-1: ` or `HARNESS-172 AC-2: `, fixture files and
    trees under `$W` only, no fixture run. Every result variable is set to
    `sentinel` before the call that should set it, so an absent helper reads
    as a failed assertion and nothing reads an unset variable under `set -u`.
  - the five lines of C-2 (`sleep 3.5` x3, `sleep 2.5` x2) each replaced by
    one `hold_polls` call on the same tree and stderr file as the
    `wait_until 60 started_or_queued` line above it, which stays. No title
    changed; the two assertions that already stood between (bypass_case's
    "B queues behind the live holder", changed_pair's `--changed` header)
    stay where they were and wait for nothing.
  - the suite header's sentence on how "has not started" is waited for,
    updated to say it is an event (comment only).
- `.claude/tests/floors.conf`: `run-queue` 1027 -> 1048, with a log entry at
  the end of the file.
- `.claude/tests/floors.test.sh`: the pinned `run-queue 1027` -> `1048`.
- `.claude/harness/VERSION`: `179 (2026-12-21)` -> `180 (2026-12-23)`.
- this story: `## Test plan`, this handoff.

**Commands.**

    bash scripts/selftest.sh run-queue floors       # the suite and the floor
    VERBOSE=1 bash scripts/selftest.sh run-queue    # with every ok title (DV-2)

**Step 1 (C-4.1): the helper block before the helpers existed.** The block
was in the file, the four helpers were not, and the nine sites were not yet
converted. All 12 assertions of the block fail on their own value, with the
sentinel or `127` as `actual`; the run reached its summary line (no unbound
variable), and every other block passed. Run through `attest.sh`, local,
Windows host, `WAIT_STRETCH 1.9`;
`last: 1 of 1 harness suite(s) FAILED.`, log
`.claude/state/attest-logs/20261223T054807Z.1875.log`, exit 1, 1,041 s.

```
  HARNESS-172  the hold: two observed polls or a started run, whichever comes first
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 708: polls_seen: command not found
    FAIL HARNESS-172 AC-1: polls_seen counts 0 still-queued lines in a file that does not exist
         expected: 0
         actual:   sentinel
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 710: polls_seen: command not found
    FAIL HARNESS-172 AC-1: polls_seen counts 0 in the three queued lines alone (line 2 begins 'run-queue:   behind pid', line 3 holds 'If pid')
         expected: 0
         actual:   sentinel
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 712: polls_seen: command not found
    FAIL HARNESS-172 AC-1: polls_seen counts 1 in the queued lines and one still-queued line
         expected: 1
         actual:   sentinel
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 714: polls_seen: command not found
    FAIL HARNESS-172 AC-1: polls_seen counts 2 in the queued lines and two still-queued lines
         expected: 2
         actual:   sentinel
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 716: polls_seen: command not found
    FAIL HARNESS-172 AC-1: polls_seen does not count a line holding the same words after two leading spaces (one real line, two indented: 1)
         expected: 1
         actual:   sentinel
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 718: started_or_polled: command not found
    FAIL HARNESS-172 AC-1: started_or_polled is true over two still-queued lines and no start marker
         expected: 0
         actual:   127
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 720: started_or_polled: command not found
    FAIL HARNESS-172 AC-1 control: started_or_polled is false over one still-queued line and no start marker (one poll is not polled)
         expected: 1
         actual:   127
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 722: hold_wait: command not found
    FAIL HARNESS-172 AC-1: hold_wait 60 over two still-queued lines and no marker reports polled, and returns in under 10 s (it does not wait out a bound whose event is there)
         expected: polled, in time
         actual:   sentinel, in time
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 725: hold_wait: command not found
    FAIL HARNESS-172 AC-1: hold_wait over a started tree and no still-queued line reports started
         expected: started
         actual:   sentinel
/d/agentic-dev-harness/.claude/tests/run-queue.test.sh: line 727: hold_wait: command not found
    FAIL HARNESS-172 AC-1: hold_wait over a started tree and two still-queued lines reports started (started wins)
         expected: started
         actual:   sentinel
    FAIL HARNESS-172 AC-2: hold_polls at a 1 s bound over the queued lines only, no marker: HOLD_SAW neither, one failed assertion and no passed one
         expected: neither 0 1
         actual:   sentinel 0 0
    FAIL HARNESS-172 AC-2: and it prints the whole precondition FAIL line for its label, once
         expected: 1
         actual:   0
[... every other block: no FAIL ...]
run-queue: 1027 passed, 12 failed
assertion floors: all 1 suite(s) met their declared floor (1027 assertions executed, 1027 declared).
1 of 1 harness suite(s) FAILED.
```

The floor line reads 1027 because `selftest.sh` counts passes; 1,027
passed + 12 failed = 1,039 executed, the baseline plus the block.

**Step 3 (C-4.3): C-3's mutation, once, unloaded.** The nine converted sites
are corrected tests against existing code, and the nine preconditions pass
on arrival; one mutation earns both. Command exactly as C-7:
`bash scripts/mutate.sh scripts/run-queue.sh '/^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}' -- bash scripts/selftest.sh run-queue > .claude/state/h172-red-p2.log 2>&1`,
then C-7's three greps. Both counts are **9**, as required. All nine
precondition FAILs read `actual:   started` (C-3's prediction: the mutant
prints no `still queued` line, so each hold ends on the leaking run's start
marker). Output, in order (the two counts, the eighteen FAIL lines, the
mutate lines, the one-line diff mutate printed, and the run's stretch and
summary):

```
9
9
    FAIL ac1-gg: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL ac1-gg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-gs: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL ac1-gs: B's full selftest.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL ac1-sg: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL ac1-sg: B's full gates.sh has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL AC-5 live: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL AC-5 live: the run has not started its work, over two poll intervals after it queued
    FAIL ac6-wrong-pid: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL ac6-wrong-pid: B has not started its work, over two poll intervals after it queued
    FAIL ac6-wrong-path: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL ac6-wrong-path: B has not started its work, over two poll intervals after it queued
    FAIL AC-1 every suite: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL AC-1 every suite: X's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL AC-1 subset: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL AC-1 subset: Y's --changed run has not started its work while A holds the queue, over two poll intervals after it queued
    FAIL AC-2 reverse: precondition: the waiter was seen to poll the queue twice before that was read
    FAIL AC-2 reverse: A's full gates.sh has not started its gate command while X's --changed run holds, over two poll intervals after it queued
=== mutate: scripts/run-queue.sh (1 line(s) changed by /^      sleep "\$poll"$/{n;s/^      continue$/      rm -f "$lock"/;}) ===
=== mutate: running bash scripts/selftest.sh run-queue ===
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261223T062940Z.330.bak) ===
  343 -       continue
  343 +       rm -f "$lock"
  WAIT_STRETCH 1.3
run-queue: 962 passed, 86 failed
```

The mutated run's other 68 failures are assertions elsewhere in the suite
that the same leak breaks: HARNESS-121 39, HARNESS-120 6, HARNESS-138 and
the AC-2/AC-3 cases 5, and the nine sites' own later assertions 18 (B's
work overlapping A's, its done-before and the like). None of them is this
story's, and none was counted.
`bash scripts/mutate.sh --check` after it: `mutate: no stranded mutation;
nothing of a previous run is in the tree.`

**The count and the floor (C-4.4, AC-5).** 1,027 baseline + 9 preconditions
+ 12 helper-block assertions = **1,048**, read off the run below, not
derived: `run-queue: 1048 passed, 0 failed`. Floor raised to 1048 in
`floors.conf` and `floors.test.sh`.

**The green run (end of RED), on the final tree**, through `attest.sh`,
local, Windows host, `WAIT_STRETCH 1.3`; `attest.sh check` reports it
`fresh` on this tree:

```
run:      2026-12-23T06:36:26Z
command:  bash scripts/selftest.sh run-queue floors
tree:     70080a7d27dfeb674fa0ed186ebc70e32e1d8234
exit:     0
duration: 328s
last:     2 harness suite(s) passed.
log:      .claude/state/attest-logs/20261223T063626Z.441.log
floors: 9 passed, 0 failed
run-queue: 1048 passed, 0 failed
```

An earlier green run of the same command (06:08:48Z, 1,090 s,
`WAIT_STRETCH 2.0`, log `.claude/state/attest-logs/20261223T060848Z.379.log`)
also gave `run-queue: 1048 passed, 0 failed`; it went stale only because
the `floors.conf` log comment was appended after it.

`gates.sh --fast`, through `attest.sh`, on the same tree (`fresh`):
`last: All required gates passed (0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261223T063603Z.18199.log`, exit 0. Its shape is
this repository's: every gate is unconfigured (Context), so no gate reads
`.claude/tests/` and none goes red; the suite run above is the judgement.

**One line per test.**

| Title (all in run-queue.test.sh) | Asserts | AC |
|---|---|---|
| `HARNESS-172 AC-1: polls_seen counts 0 still-queued lines in a file that does not exist` | `POLLS_SEEN` = 0 | AC-1 control |
| `HARNESS-172 AC-1: polls_seen counts 0 in the three queued lines alone (...)` | 0; q2 begins `run-queue:   behind pid`, q3 holds `If pid` | AC-1 |
| `HARNESS-172 AC-1: polls_seen counts 1 in the queued lines and one still-queued line` | 1 | AC-1 |
| `HARNESS-172 AC-1: polls_seen counts 2 in the queued lines and two still-queued lines` | 2 | AC-1 |
| `HARNESS-172 AC-1: polls_seen does not count a line holding the same words after two leading spaces (...)` | 1 of 1 real + 2 indented | AC-1 control |
| `HARNESS-172 AC-1: started_or_polled is true over two still-queued lines and no start marker` | rc 0 | AC-1 |
| `HARNESS-172 AC-1 control: started_or_polled is false over one still-queued line and no start marker (...)` | rc 1 | AC-1 control |
| `HARNESS-172 AC-1: hold_wait 60 over two still-queued lines and no marker reports polled, and returns in under 10 s (...)` | `polled, in time` | AC-1 |
| `HARNESS-172 AC-1: hold_wait over a started tree and no still-queued line reports started` | `started` | AC-1 |
| `HARNESS-172 AC-1: hold_wait over a started tree and two still-queued lines reports started (started wins)` | `started` | AC-1 |
| `HARNESS-172 AC-2: hold_polls at a 1 s bound over the queued lines only, no marker: HOLD_SAW neither, one failed assertion and no passed one` | subshell leaves `neither 0 1` | AC-2 |
| `HARNESS-172 AC-2: and it prints the whole precondition FAIL line for its label, once` | `grep -cxF` of `    FAIL h172-ac2-control: precondition: ...` = 1 | AC-2 |
| `<label>: precondition: the waiter was seen to poll the queue twice before that was read`, x9 (C-2's labels) | `HOLD_SAW` = `polled` before each "has not started" read | AC-3 (and AC-5's +9) |
| the nine "has not started ... over two poll intervals after it queued" titles, unchanged | now read after `hold_polls`, no sleep | AC-3, earned by C-3 |

Note on the `hold_wait 60 ... in under 10 s` assertion: in step 1 its time
half passed vacuously (the missing function returned at once); the
assertion went red on its word half (`sentinel, in time`). Its time half is
earned only in the green run, where it returned within the 10 s.

**Export shape.** Bash functions and globals of the suite itself, no module:
`polls_seen <errfile>` -> `POLLS_SEEN` (integer, 0 for no file), returns 0;
`started_or_polled <tree> <errfile>` -> 0/1; `hold_wait <seconds> <tree>
<errfile>` -> `HOLD_SAW` in {`started`, `polled`, `neither`}, returns 0;
`hold_polls <label> <tree> <errfile> [seconds]` -> one assertion, returns 0.
The tests pin those names, arguments, variables and words, and the exact
precondition title. Not constrained: the helpers' internals beyond "builtins
only" (C-1), where in the file they sit, and the fixtures' pid (4242).

**Negative controls: expected values.** Unlike an import-failing RED, every
control here has executed: in step 1 against absent helpers (all red, as
expected) and in the green run against the helpers (all green). The values
below are those of the green run; GREEN has nothing to re-measure, since it
writes nothing.

| Control | Input | Expected | Measured (green run, local) |
|---|---|---|---|
| no file | `$W/h172-no-such-file` | `POLLS_SEEN` 0 | 0 |
| queued lines only | q1, q2, q3 | `POLLS_SEEN` 0 | 0 |
| one poll is not polled | queued + 1 `still queued` | `started_or_polled` rc 1 | 1 |
| two leading spaces not counted | queued + 1 real + 2 indented | `POLLS_SEEN` 1 | 1 |
| AC-2 bound | queued only, no marker, bound 1 s | `neither`, `_pass` 0, `_fail` 1, FAIL line x1 | `neither 0 1`, 1 |
| AC-3 sleeps gone | suite source | `grep -cE '^ *sleep (3\.5\|2\.5)( \|$)'` 0 (5 on main) | 0 (5 before the edit) |
| AC-3 / C-3 defect put back | P-2, unloaded | 9 + 9 FAIL lines | 9 and 9 (above) |
| AC-4 / DV-1 | P-2, `SELFTEST_JOBS=4`, x3 | 27, nine x 3, 27 | not run (GATES) |

**Deferred verifications: declined in RED, each left to its owner.**

- **DV-1 (AC-4), Owner GATES. Not run by RED.** It is owed on the tree the
  PR carries and under four-way load; RED's one mutated run was unloaded and
  is C-4.3's earning, not DV-1. RED claims nothing about AC-4.
- **DV-2 (AC-3, AC-5), Owner GATES. Not run by RED.** It is owed on the
  PR's tree, which a return to RED would change. What RED did see, and which
  is not the DV: the source's fixed-sleep count is 0 (it was 5), and the
  executed count is 1,048. The title-by-title `comm` was not run.
- **DV-3 (AC-6), Owner GATES. Not run by RED.** It needs the pushed branch
  and a CI `workflow_dispatch` run. Local times say nothing about it (step 1
  took 1,041 s, the green run 1,090 s, on a loaded host).

**C-8 caller search, on RED's tree.** Before adding the names: on `HEAD`
(`4ec43f7`), `git show HEAD:.claude/tests/run-queue.test.sh | grep -n -E
'hold_wait|hold_polls|polls_seen|started_or_polled|HOLD_SAW|POLLS_SEEN'`
gave nothing, and `grep -rn` of the same pattern over `.claude/tests`,
`scripts` and `.claude/hooks` on the working tree at the start of RED gave
nothing. After: the names occur in `.claude/tests/run-queue.test.sh` (the
definitions, the block, the nine sites) and in `floors.conf`'s comment
only. `HELD` stays the suite's own (now line 2247, was 2143), untouched. No
signature of `wait_until`, `is_started`, `is_queued` or
`started_or_queued` changed.

**Discovered.** Nothing that changes the approach. Two things for GATES:
- local runs of this suite took 17-18 min each on this host today (another
  session's load), against C-5's 360 s; DV-1's three loaded runs should be
  budgeted accordingly and started in the background, as C-7 says.
- the C-7 DV-1 needle for preconditions also matches the helper block's
  AC-2 FAIL line only if that line reached stdout; it does not (it is
  written to `$W/h172-ac2.out` inside a subshell), which is why the mutated
  run counted exactly 9, not 10.

**After the return from GATES:** one title in the suite changed (line 764);
see `### R-1` under `## Regressions`. GREEN is owed nothing. The records above
are of the earlier run and keep the old title.

**After the diff review:** one assertion in the suite changed (lines 768-770); see `### R-2` under `## Regressions`. GREEN is owed nothing.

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

### R-1 (the control title)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-23, upheld: read from the suite's source against the merge base, with no suite run and without DV-2's output, the story adds 13 assertion lines and exactly one title among them begins with neither `HARNESS-172 AC-1: ` nor `HARNESS-172 AC-2: ` and is not the precondition title; the criterion (AC-5, and C-4 step 1 in the same words) is right and the title of `.claude/tests/run-queue.test.sh` line 764 is wrong

The claim judged: the assertion at line 764 of
`.claude/tests/run-queue.test.sh` has a title that begins
`HARNESS-172 AC-1 control: `, which AC-5's closed set of added titles does
not admit, and only the title has to change, to begin `HARNESS-172 AC-1: `.

Reproduction, by a different route from DV-2: DV-2 compares the `ok` lines
of two `VERBOSE=1` runs. This reads the added `assert_` lines of
`git diff <merge base> HEAD` on the suite, takes each title from its
quotes, and drops the two shapes AC-5 allows. Nothing was run but `git`,
`grep`, `sed` and `awk`. The merge base is `2b31301`.

    $ git diff 2b31301 HEAD -- .claude/tests/run-queue.test.sh | grep '^+' | grep -v '^+++' | grep -c 'assert_'
    13
    $ (the 13 titles) | grep -v -e '^HARNESS-172 AC-[12]: ' -e ': precondition: the waiter was seen to poll the queue twice before that was read$'
    HARNESS-172 AC-1 control: started_or_polled is false over one still-queued line and no start marker (one poll is not polled)
    $ (the same, with -c)
    1
    $ git diff 2b31301 HEAD -- .claude/tests/run-queue.test.sh | grep '^-' | grep -v '^---' | grep -c 'assert_'
    0
    $ grep -o 'HARNESS-172 AC-[^:]*:' .claude/tests/run-queue.test.sh | sort | uniq -c
          1 HARNESS-172 AC-1 control:
          9 HARNESS-172 AC-1:
          2 HARNESS-172 AC-2:

The 13 lines are the one `assert_eq` inside `hold_polls`, whose title is
`$1: precondition: ...` and which runs nine times, and the twelve of the
helper block: 1,027 + 9 + 12 = 1,048, the floor in `floors.conf` line 68.
No baseline assertion line is removed. So the other twelve added titles
conform, and this one is the only one that does not.

Why the title and not the criterion: AC-5 was confirmed by the user in
PLANNED and names the two prefixes "and nothing else"; C-4 step 1 says
"Every title in it begins `HARNESS-172 AC-1: ` or `HARNESS-172 AC-2: `".
The assertion's subject is one of AC-1's own controls ("one `still queued`
line is not `polled`"), so it belongs under the AC-1 prefix, and its
expectation (`1`, `started_or_polled`'s return over `h172-q1`) is what C-1
states. Nothing about what it checks is in question.

What depends on the current title, and whether the new one collides:

    $ git grep -n -c -F 'HARNESS-172 AC-1 control: '
    .claude/tests/run-queue.test.sh:1
    docs/backlog/stories/HARNESS-172.md:5
    $ grep -c -F '"HARNESS-172 AC-1: started_or_polled is false over one still-queued line and no start marker (one poll is not polled)"' .claude/tests/run-queue.test.sh
    0
    $ (the 13 titles) | sort | uniq -d | wc -l
    0

No other tracked file holds the title: no other suite, `floors.conf`,
`floors.test.sh`, `scripts/`, `.github/` or the hooks. The five lines in
this story are records of runs already made (DV-2's result, the RED
handoff's FAIL line and table, the GATES note) and stay as they are. The
proposed title is not in the suite today and differs from line 762's
("is true over two still-queued lines"), so it collides with nothing. The
count stays 1,048: one title changes and no assertion is added or removed.

**The correction (RED, 2026-12-23, Test Developer resolved to Opus 5.6,
`claude-opus-5-6`).**

*Which test, and what was wrong.* The assertion at line 764 of
`.claude/tests/run-queue.test.sh`: `started_or_polled` over a file with one
`still queued` line, and no start marker, returns 1. What it asserts was
right. Only its title was wrong: it began `HARNESS-172 AC-1 control: `, a
prefix AC-5 does not admit.

*How it was found.* DV-2 in GATES: its `grep -v` had to print nothing and
printed this line:

        ok   HARNESS-172 AC-1 control: started_or_polled is false over one still-queued line and no start marker (one poll is not polled)

*What it says now.* The title begins `HARNESS-172 AC-1: `; the rest of the
title, the expected value and the actual value are unchanged. The whole diff
of the file is that one line. `floors.conf` (1048) and `VERSION` are
untouched.

*What earns it.* One probe on the renamed tree, against the run-queue suite
only: the threshold in `started_or_polled` (line 422) lowered from two polls
to one. Log: `.claude/state/h172-r1-probe.log`.

    === mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by /^started_or_polled() {/s/-ge 2/-ge 1/) ===
      422 - started_or_polled() { is_started "$1" && return 0; polls_seen "$2"; [ "$POLLS_SEEN" -ge 2 ]; }
      422 + started_or_polled() { is_started "$1" && return 0; polls_seen "$2"; [ "$POLLS_SEEN" -ge 1 ]; }

The renamed assertion went red, for the reason it names:

    FAIL HARNESS-172 AC-1: started_or_polled is false over one still-queued line and no start marker (one poll is not polled)
         expected: 1
         actual:   0

Ten assertions failed in all: this one and the nine `hold_polls`
preconditions (`ac1-gg`, `ac1-gs`, `ac1-sg`, `AC-5 live`, `ac6-wrong-pid`,
`ac6-wrong-path`, `AC-1 every suite`, `AC-1 subset`, `AC-2 reverse`). Each of
the nine read `expected: polled`, `actual: neither`: the mutated helper ends
the wait after one poll, and `hold_wait`'s own `-ge 2`, which the probe did
not touch, then reports `neither`. No other assertion failed.

    run-queue: 1038 passed, 10 failed
    FAIL run-queue  did 1038 units of work, below the floor of 1048 in .claude/tests/floors.conf

The restore, after which `bash scripts/mutate.sh --check` was clean and
`git diff` showed only the title in the suite:

    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261223T161254Z.1674.bak) ===
      422: started_or_polled() { is_started "$1" && return 0; polls_seen "$2"; [ "$POLLS_SEEN" -ge 2 ]; }

*Closing runs*, on the finished tree, after the probe. First
`bash scripts/attest.sh -- bash scripts/selftest.sh run-queue floors`, log
`.claude/state/attest-logs/20261223T161844Z.18965.log`:

    run-queue: 1048 passed, 0 failed
    assertion floors: all 2 suite(s) met their declared floor (1057 assertions executed, 1057 declared).
    last:     2 harness suite(s) passed.

Then `bash scripts/attest.sh -- bash scripts/gates.sh --fast`, log
`.claude/state/attest-logs/20261223T162323Z.443.log`. It exits 0 but judges
nothing here, because this repository configures none of those gates:

    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).

*GREEN is owed nothing.* No production file changed. DV-2 was not re-run
here; it belongs to GATES, on the new tree.

### R-2 (the started hold's early return)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-23, diff review round 1, finding 1

**The correction (RED, 2026-12-23, Test Developer resolved to Opus 5.6,
`claude-opus-5-6`).**

*Which test, and what was wrong.* `HARNESS-172 AC-1: hold_wait over a started
tree and no still-queued line reports started`, in
`.claude/tests/run-queue.test.sh` (line 769). It asserted only that `HOLD_SAW`
is `started`. AC-1 also says the hold returns as soon as the work has started,
and `hold_wait` reads the marker again after its wait, so a hold that waited
out its whole bound reported `started` too and the assertion passed.

*How it was found.* Diff review round 1, finding 1: with the early-return
clause of `started_or_polled` deleted in a copy of the helpers, every
assertion gave the same answer.

*What it asserts now.* `started, in time`: `HOLD_SAW` is `started` and the
call took under 10 s by `$SECONDS`, the check its `polled` neighbour already
had. The title is unchanged. No assertion is added, so the count stays 1048;
`floors.conf`, `floors.test.sh` and `VERSION` are untouched.

*What earns it.* One probe on the corrected suite, against the run-queue suite
only: the early-return clause deleted. Log: `.claude/state/h172-r2-probe.log`.

    === mutate: .claude/tests/run-queue.test.sh (1 line(s) changed by /^started_or_polled() {/s/is_started "$1" && return 0; //) ===
      422 - started_or_polled() { is_started "$1" && return 0; polls_seen "$2"; [ "$POLLS_SEEN" -ge 2 ]; }
      422 + started_or_polled() { polls_seen "$2"; [ "$POLLS_SEEN" -ge 2 ]; }

The corrected assertion went red for the reason it exists, and it was the only
assertion that failed:

    FAIL HARNESS-172 AC-1: hold_wait over a started tree and no still-queued line reports started
         expected: started, in time
         actual:   started, after 79 s

    run-queue: 1047 passed, 1 failed
    FAIL run-queue  did 1047 units of work, below the floor of 1048 in .claude/tests/floors.conf

The restore, after which `bash scripts/mutate.sh --check` was clean and
`git diff .claude/tests` showed only this assertion:

    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_run-queue.test.sh.20261223T173433Z.10621.bak) ===
      422: started_or_polled() { is_started "$1" && return 0; polls_seen "$2"; [ "$POLLS_SEEN" -ge 2 ]; }

*Closing runs*, on the corrected suite, after the probe. First
`bash scripts/attest.sh -- bash scripts/selftest.sh run-queue floors`, log
`.claude/state/attest-logs/20261223T174017Z.27302.log`:

    run-queue: 1048 passed, 0 failed
    assertion floors: all 2 suite(s) met their declared floor (1057 assertions executed, 1057 declared).
    last:     2 harness suite(s) passed.

Then `bash scripts/attest.sh -- bash scripts/gates.sh --fast`, log
`.claude/state/attest-logs/20261223T174457Z.44235.log`. It exits 0 but judges
nothing here, because this repository configures none of those gates:

    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).

*GREEN is owed nothing.* No production file changed.

## Diff review

**Round 1, 2026-12-23, on ce89b89.** Finding 1 is taken, not declined: AC-1 says the hold "returns as soon as the waiter's work has started", and no assertion fails when that is broken. It is R-2.

What this change does: In `.claude/tests/run-queue.test.sh`, nine checks that a queued run "has not started" used to be read after a fixed sleep of 2.5 or 3.5 s. They are now read after `hold_polls`, which waits until the waiting run's stderr holds two `run-queue: still queued behind pid ` lines (it came back from two polls and chose to wait again) or its start marker appears, and asserts that it was the two polls. Twelve assertions test the four new helpers on fixture files, the floor goes from 1027 to 1048, and no production script changes.

**Should fix:**

1. **Nothing fails if the hold stops returning early on a started run** (`.claude/tests/run-queue.test.sh:423`, tested at `:768-769`)
   - **What this is:** `started_or_polled` is the test the hold repeats every 0.2 s. Its first clause, `is_started "$1" && return 0;`, is what makes the hold return "as soon as the waiter's work has started", the first half of AC-1.
   - **Problem:** Delete that clause and every assertion still gives the same answer, because `hold_wait` tests the marker again after the wait and still says `started`. Only the `polled` assertion carries a time limit ("under 10 s"); the two `started` assertions carry none. Reproduced in a copy of the five helpers outside the worktree, with a bound of 4 s: over a started tree and no poll line, the original reports `started after 0s`, the copy without the clause reports `started after 5s`; the other three cases are identical in both. At the real bound that is 60 s x `WAIT_STRETCH` (60 to 240 s) in that one helper assertion on every run, and at each of the nine sites when a waiter leaks, with the suite still 1048 passed, 0 failed on a healthy tree.
   - **Fix:** In `.claude/tests/run-queue.test.sh`, give the "started tree and no still-queued line" assertion (line 768) the same `$SECONDS` check the `polled` one has at line 765-767: expected `started, in time`. One assertion changed, no assertion added, so `floors.conf` and `floors.test.sh` stay at 1048. Earn it with one mutation that deletes the clause.
   - **If we skip it:** No wrong green can come of it: a leaking waiter still turns both assertions red. The cost is time only. A later edit that drops the clause would add one to four minutes to every run of the suite and nine times that to a run that catches a leak, and AC-6's 100 s bound on CI would be the first thing to notice.
   - **Route:** RED

What I checked: the whole diff `git diff origin/main...HEAD` (merge base `2b31301`, which is still `origin/main`, so VERSION 180 and the floor line collide with nothing); the four helpers against `wait_until`, `is_started`, `is_queued`, `rq_run` and `_lib.sh`'s `assert_eq`/`_bad`; all five converted sites and the lines after each that used to rely on the sleep (the AC-3 "at least one still-queued line" assertion now has two guaranteed by `polled`; the lock byte-compare, the kill and the release at each site do not depend on elapsed time); `run_queue_acquire` in `scripts/run-queue.sh` lines 310-343, to confirm a heartbeat line is printed only on a pass after the first that again found a live holder, so two lines mean two polls returned from; that each waiter's stderr file is removed by `rq_run` before the run starts, so no stale line from an earlier case can count; that a last line still being written counts only once its 35-byte prefix is complete, which is after the waiter decided to wait (probed with a file ending in a partial line: `polled`); that the AC-2 control's deliberate failure stays in its subshell (`_fail` and stdout are both local to it, and `_bad` writes nowhere else); the count 1027 + 12 + 9 = 1048 against `floors.conf` line 68 and `floors.test.sh` line 170, with no other pin of the old count outside older stories. Load assumed: the suite beside three others on a loaded host (`SELFTEST_JOBS=4`, `WAIT_STRETCH` up to 4.0), as DV-1 states. The experiment was one 40-line script in the session scratchpad; nothing was written in the worktree.

Model: planned on `fable`, resolved claude-fable-5-2. No override was stated in the dispatch.

Not checked: no suite was run, by the dispatch's limits, so the 1048/0 count, DV-1's 27/27 under load, DV-2's title comparison and the CI times behind AM-1 are taken as the story records them, not re-measured.

Verdict: Ship.

**Round 2, 2026-12-23, on 075920f.**

What this change does: In `.claude/tests/run-queue.test.sh`, nine checks that a queued run "has not started" used to be read after a fixed sleep of 2.5 or 3.5 s. They are now read after `hold_polls`, which waits until the waiting run's stderr holds two `run-queue: still queued behind pid ` lines or its start marker appears, and asserts that it was the two polls. Since round 1, one helper assertion (lines 768-770) also has a time limit: the hold over an already-started tree must report `started` in under 10 s, so deleting the early-return clause of `started_or_polled` now turns it red. No production script changes.

No findings.

What I checked:

- **The R-2 fix** (`git diff ce89b89 HEAD`): one assertion changed, none added, title unchanged, so the count stays 1048 and `floors.conf`, `floors.test.sh` and `VERSION` are untouched by it.
  - With the clause deleted, the fixture (marker present, no poll line) can only end at `wait_until`'s bound, which is at least 60 s, so "under 10 s" cannot be met by the broken helper. The story's pasted probe shows `started, after 79 s` and that one assertion alone failing.
  - On a healthy tree the first test of `started_or_polled` is true before any sleep, so the 10 s limit is missed only if the shell stalls for 10 s. It is the same limit its `polled` neighbour has had since RED.
  - The third `started` assertion (marker and two lines) has no time limit and needs none: either clause ends that wait at once, so there is no behaviour there for a limit to pin.
- **The whole diff** (`git diff origin/main...HEAD`: the suite, `floors.conf`, `floors.test.sh`, `VERSION`, the story), read again from the code, not from round 1's notes:
  - The four helpers against `wait_until`, `is_started`, `is_queued` and `rq_run`.
  - `run_queue_acquire` in `scripts/run-queue.sh` lines 307-343: a `still queued` line is printed only on a pass after the first that again found a live holder, after `sleep "$poll"`, and with poll and heartbeat both 1 s (`rq_run` lines 497-498) every such pass prints one. Two lines are two polls returned from.
  - `rq_run` removes the `.err` file before each run, so no stale line counts.
  - All five converted source sites, and what follows each: nothing after a hold depends on elapsed time. The one `at_least` over heartbeat lines (line 842) asks for one where `polled` guarantees two, and the two time regexes match any duration.
  - No line matching `sleep 3.5` or `sleep 2.5` remains. The remaining `sleep 2` (line 865) is the three-way case the Contract leaves alone.
  - The six new names are used in no other suite, script or hook.
  - AC-6 as AM-1 amended it (100 s), and its control: one hold run to its 60 s bound still puts the suite far over 100 s.
- Load assumed: the suite beside three others on a loaded host (`SELFTEST_JOBS=4`, `WAIT_STRETCH` up to 4.0), as DV-1 states.
- Nothing was written in the worktree and no experiment was run. The fix's failing case follows from `wait_until`'s arithmetic and is shown in the story's pasted probe.

Model: planned on `fable`, resolved claude-fable-5-2. No override was stated in the dispatch.

Not checked: no suite, gate or mutation was run, by the dispatch's limits, so the 1048/0 count, the R-2 probe output, DV-1, DV-2 and the CI times behind AM-1 are taken as the story records them. Nor did I check whether the `## Gate results` stamp, which names ce89b89 with uncommitted changes, matches the tree at 075920f; `check-boundaries.sh` judges that.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-23T17:45:38Z
    commit: ce89b89 (working tree had uncommitted changes)
    tree:   9ff7af0d810a57f437b9fab7795fc763c88c2f60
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


- Planned 2026-12-22, at the user's request, to replace HARNESS-157 (stopped
  the same day). `lead-po`: planned `fable`, resolved Fable 5.2
  (`claude-fable-5-2`); no override.
- Id check before creating the file: no `HARNESS-172` story file, remote
  branch or open PR.
- PLANNED → RED checklist, 2026-12-22, a second `lead-po` dispatch: planned
  `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override. What it
  changed, each from a reading of the tree:
  1. **PO decision 1 (AC-3), for the user to confirm before RED.** AC-3
     said each "has not started" assertion is read "directly after" its
     hold, with the precondition "directly before" it. That is false at
     four of the nine as C-2 builds them: `bypass_case` has an assertion
     between (line 913) and `changed_pair` has one (lines 1167-1168), and
     C-2 says nothing else at a site changes. AC-3 now says "after", with
     nothing that waits between, and its control names the count of fixed
     sleeps.
  2. **PO decision 2 (AC-5), for the user to confirm before RED.** AC-5
     said every baseline title is present "byte for byte". Two HARNESS-140
     titles (lines 2702, 2712) carry a pid, and HARNESS-157's DV-8 found
     exactly those two "missing" for that reason. AC-5 now excepts the
     pid, and says what "only what this story adds" is: the nine
     preconditions and titles that begin `HARNESS-172 AC-1: ` or
     `HARNESS-172 AC-2: `.
  3. `## Contract`: C-0 is new (the poll line quoted, the two questions
     answered from the code and from a run); C-1 has a fourth function and
     an optional bound on `hold_polls`, so that AC-2's "the assertion
     fails" can be tested in a subshell; the result is in `HOLD_SAW`
     because `HELD` is taken; C-7 holds every command in full; C-8 is the
     callers list.
  4. `## Deferred verifications`: each condition is now a count or a whole
     line. DV-3's command takes the second `=== run-queue ===` header of
     the log, because a dispatched run prints it twice.
  5. C-5 no longer cites the audit for 96 and 95 s; it records 94 s only.
- The contract was first read against `main` at `05d349d`. `git log` shows no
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
- **PO decisions 1 and 2 confirmed by the user, 2026-12-22**, before the story left PLANNED: AC-3's "after a hold, with no fixed sleep and nothing else that waits between" and AC-5's pid exception and closed list of added titles both stand as written.
- RED verified by the orchestrator (2026-12-23): `attest.sh check` is `fresh` for `selftest.sh run-queue floors` (exit 0, run-queue 1048/0, log `20261223T063626Z.441.log`) and for `gates.sh --fast`. The helpers-absent run's log (`20261223T054807Z.1875.log`) reads `run-queue: 1027 passed, 12 failed`, and those are the 12 new assertions. In `.claude/state/h172-red-p2.log` the anchored greps count 9 "over two poll intervals" FAILs and 9 precondition FAILs, with the restore verified byte-for-byte. The suite has 0 fixed `sleep 3.5`/`sleep 2.5` lines, and `mutate.sh --check` is clean.
- GREEN (2026-12-23): a verified no-op. No feature-developer was dispatched, because the handoff owes GREEN nothing and `git diff origin/main...HEAD -- scripts/` is empty. RED's suite record, `selftest.sh run-queue floors` (exit 0, run-queue 1048/0), is still `fresh`. The orchestrator ran the closing full run itself, `bash scripts/attest.sh -- bash scripts/gates.sh`: exit 0, `All required gates passed (0 ran, 7 unconfigured, 0 known).`, tree 70080a7, log `.claude/state/attest-logs/20261223T134931Z.645.log`, record `fresh`.
- GATES (2026-12-23), NOT finished: the full `gates.sh` run is `fresh` and exit 0; DV-1 (27 of 27) and DV-3 (93.3 s) are met; DV-2 is not, on one title. AC-5 closes the list of added titles at the prefixes `HARNESS-172 AC-1: ` and `HARNESS-172 AC-2: `; RED wrote one as `HARNESS-172 AC-1 control: `. RED's orchestrator check compared counts and missed it. Tests are frozen here, so the fix (that one title) is a return to RED with an adjudicated R-1; the alternative is an amendment of AC-5. Put to the user. Do not go to REVIEW before one of them is done.
- GATES after R-1 (2026-12-23), NOT finished: GREEN was a no-op (no production change; `selftest.sh run-queue floors` exit 0 and `fresh`, 1048/0). Full `gates.sh` re-run, `fresh`, exit 0 with 0 gates configured. DV-2 is met. DV-3 missed on the second run (97.3 s; the first was 93.3 s), and main's own runs are 93.9, 97.0 and 95.3 s, so AC-6's bound sits at the bottom of the unchanged suite's range. Put to the user as a proposed amendment of AC-6; it needs their approval and an ADJUDICATE dispatch. HARNESS-158's AC-5 is measured from this figure, so its baseline should come from the range and not from one run.
- GATES finished (2026-12-23): DV-1, DV-2 and DV-3 are met, DV-3 by AM-1 (AC-6 at 100 s, approved by the user, adjudicated and upheld). The `## Test plan` row for AC-6 still says 94 s: it is RED's record, and AM-1 governs. Full gates `fresh`, exit 0, 0 gates configured.
- After R-2 (2026-12-23): GREEN was a no-op (no production change). Full `gates.sh` re-run, `fresh`. DV-1, DV-2 and DV-3 are not re-run: R-2 adds a time limit to one helper assertion, with its title, the count and the nine holds unchanged. The two `--floors` suites ran together on this tree, `selftest.sh run-queue floors`: exit 0, 272 s, `run-queue: 1048 passed, 0 failed`, `2 harness suite(s) passed.`, record `fresh`, log `20261223T174017Z.27302.log`; they are not run again singly.
- Self-test at GATES → REVIEW (2026-12-23), on 075920f: `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, `selftest: --changed — 8 of 38 suite(s) selected: doctor floors grep-count lib run-queue shipped-docs sigpipe worktree`; exit 0, duration 268s, last `8 harness suite(s) passed.`, record `fresh`, log `.claude/state/attest-logs/20261223T174551Z.45011.log`.
- DONE (2026-12-23): PR #254 merged as b023ba0 (head ad4369c). CI: boundaries run 51399262365, 4 s; gates run 51399262452, 2 min 16 s, `run-queue: 1048 passed, 0 failed`, `38 harness suite(s) passed.`; both green. No reviews or comments.
