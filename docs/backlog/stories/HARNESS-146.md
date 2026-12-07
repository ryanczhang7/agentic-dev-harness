---
id: HARNESS-146
title: The spawn counter counts a trace record wherever it lands in a line
slug: the-spawn-counter-counts-a-trace-record
epic: 
type: fix
status: in-review
phase: REVIEW
branch: story/HARNESS-146-ac2-spawn-count-deterministic
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/tests/_lib.sh, .claude/tests/gates.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gates suite and the four other suites that read a trace, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

One assertion of `.claude/tests/gates.test.sh` failed once on CI and passed
on the same code everywhere else. It is HARNESS-024's AC-2 over a full run,
line 1423 at `648e4f5`: `same_count "AC-2: a full gates.sh run spawns as
many processes over the padded manifest as over the plain one"`, fed by two
`trace_script` calls. `trace_script`, `trace_externals` and `same_count` are
in `.claude/tests/_lib.sh`, lines 480 to 553. The suite ships to consuming
projects, whose CI runs it, so an assertion that fails at random fails
consumer PRs at random.

**Field evidence.** fantasy-world-builder PR #173, boundaries run
47892632245, harness release 161, `ubuntu-latest`, `SELFTEST_JOBS=4`,
`selftest.sh --ci`:

    FAIL AC-2: a full gates.sh run spawns as many processes over the padded manifest as over the plain one
         plain manifest: 78 processes; padded (+100 comment/blank lines): 77

The two per-command tables were identical except `16 awk` (plain) against
`15 awk` (padded). The same release passed in clean_calendar #131,
manga-translator #200, trump-crime-family #57, upstream #231 and
fantasy-world-builder's `main` run 47922460095.

**What the orchestrator measured, 2026-12-07.**

1. Twelve traced full runs on this host (6 plain, 6 padded; Windows, Cygwin
   bash 5.3.15): 78 processes and 16 `awk` every time. So CI's plain count
   is the normal one and its padded run LOST one `awk`; `gates.sh` spawned
   the same processes.
2. The instrument is what varies, not `gates.sh`. `trace_externals` counts
   only trace lines that START with `+`s and a space (`/^\++ /`). `bash -x`
   writes each trace line through a line-buffered stdio stream. A line
   longer than the buffer goes out in several `write()` calls, and the trace
   line of a concurrent pipeline element (another process, the same file)
   can land between them: mid-line, where it is not counted. A full run has
   such pipelines. `_hash_blob_listing` in `.claude/hooks/lib.sh` (lines
   1452 to 1460) runs `{ printf '%s\n' "$listing" | awk ...; printf '%s\n'
   "$listing" | cut | classify_stdin | gated_stdin | awk ...; } | awk ...`:
   the `printf` trace line carries the whole blob listing (2816 bytes on
   this host) while up to six `awk` elements trace concurrently.
3. The mechanism reproduces standalone. Script: `big=<N x's>`, then in a
   loop `{ printf '%s\n' "$big" | awk '{print 1}'; printf '%s\n' "$big" |
   cut -c1 | awk '{print 2}'; } | awk '{n++}'`, under `bash -x`, counting
   lines that match `^+* awk`:
   - Cygwin bash 5.3.15, N=2800, 300 iterations: 898 of 900 counted. The 2
     lost sit mid-line at byte 2049 of a 2071-byte `+ printf` line
     (`xxxxx+ awk '{ n++ } END { }'`): the split is at the 2048-byte stdio
     buffer.
   - WSL Ubuntu 24.04, bash 5.2.21, N=2800, 1000 iterations: 3000 of 3000.
     N=9000: 2923 of 3000, 77 mid-line.
4. **What is not shown.** Which line split on the CI runner, and at what
   size, is not in the evidence. The mechanism is shown on both platforms,
   and what it produces is the CI signature: one `awk` fewer, nothing else
   different.
5. A design the orchestrator checked: trace under a distinctive `PS4`, so
   a record is recognised by its marker wherever it sits in a line. `PS4`
   has to reach the traced shell through `BASH_ENV` (a file holding the
   assignment), not through the environment: in WSL, `unshare -r env
   PS4=... bash -x` (uid 0) ignores an inherited `PS4`, and
   `BASH_ENV=<file> bash -x` applies it as root too.

**Re-measured at PLANNED** (lead-po, 2026-12-07, this host, Cygwin bash
5.3.15, in a scratch directory, nothing in the tree changed): Contract C-6.

**The precedent in this repository.** `.claude/tests/_spawns.sh`, the
phase-guard's process counter, already traces under a marker
(`SPAWN_PS4='+|xt| '`, lines 30 to 33) and sets it inside the traced shell
because "bash declines to import PS4 from the environment in some
configurations" (lines 39 to 41). It still matches the marker at line start
only (lines 119 to 120), so it shares the exposure; it is listed under Out of scope.

**The gate that judges it.** No gate in `project.conf` is configured in
this repository. The artifact is judged by `bash scripts/selftest.sh gates`
and, for the four other suites that read a trace through the same
functions, by `bash scripts/selftest.sh doctor mutate boundaries run-queue`;
CI runs every suite on the PR. `required_gates` is empty for that reason,
as it was for HARNESS-143. This repository has no
`docs/wiki/architecture.md`; nothing in `docs/wiki/` constrains the story.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->


**The counter** is `trace_externals` in `.claude/tests/_lib.sh`. **A
record** is one traced command: the depth `+`s, the marker, the command's
words. **The marker** is the text `PS4` puts after the depth `+`s (Contract
C-1). **A fragment** is what is left of a record's text after another
record landed inside it: it follows the intruding record, on that line or
the next, and carries no marker.

- **AC-1** — Given a trace in which one command's record begins mid-line,
  2048 bytes into another command's longer record (the shape measured in
  Context item 3), when the counter reads it, then that command is counted
  once. Given a line holding two such records, both are counted.
  *Control:* with records recognised only at the start of a line, which is
  the counter before this story, the mid-line command counts 0. Deferred
  verifications DV-1.
  *Judged by:* `bash scripts/selftest.sh gates`.
- **AC-2** — Given the same trace, where the line after the long one is a
  fragment whose first word is a program on `PATH` (`cat`), when the counter
  reads it, then the fragment is not counted: `cat` counts 0, and the whole
  table is exactly the three external commands the trace records, with a
  builtin, an assignment and a function of the named script still left out.
  *Judged by:* `bash scripts/selftest.sh gates`.
- **AC-3** — Given any script traced through the instrument (`trace_script`,
  and the entry point the instrument control uses), when the trace is
  taken, then (a) every record of the script carries the marker, set inside
  the traced shell and not inherited through the environment; (b) a child
  shell the traced script starts sees no `BASH_ENV`, as it would have
  untraced; and (c) the HARNESS-024 instrument control, taken through that
  same entry point, still counts its one `sed`, one `cut`, no `printf`, no
  `f` and three in total.
  *Control:* a trace whose records carry no marker has every line in the
  unmarked form; AC-3 (a)'s assertion reads how many lines are, and fails on
  any number but the one line the marker's own assignment leaves.
  *Judged by:* `bash scripts/selftest.sh gates`.
- **AC-4** — Given a trace taken with `set -x` inside a suite's own shell,
  where no marker is set (the form `run-queue.test.sh` reads), when the
  counter reads it, then it counts what it counted before this story.
  *Judged by:* `bash scripts/selftest.sh run-queue`, its file unchanged.
- **AC-5** — Given a `gates.sh` whose manifest parser starts one external
  process per manifest line, when the gates suite runs, then HARNESS-024's
  full-run AC-2 assertion fails, with the padded count above the plain one.
  Its text, and AC-1's and AC-2's thresholds (zero `sed`, zero `cut`, at
  most 20, equal totals), are what they were at `648e4f5`.
  *Control:* this criterion is the control: Deferred verifications DV-2.
  *Judged by:* `bash scripts/selftest.sh gates` under DV-2's mutation.
- **AC-6** — Given the tree after this story, when the suites that read a
  trace run (`gates`, `doctor`, `mutate`, `boundaries`, `run-queue`), then
  all pass, the last four with their files unchanged, and the `gates` floor
  is the number of assertions the suite now executes, in
  `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` alike
  (Contract C-4).
  *Judged by:* `bash scripts/selftest.sh gates doctor mutate boundaries run-queue floors`.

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

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says. The acceptance criteria are not amendable this way.

**Writes:** `.claude/tests/_lib.sh`, `.claude/tests/gates.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. The instrument, in `.claude/tests/_lib.sh`. GREEN writes it.** One
new variable, one new function, two changed bodies. No signature of an
existing function changes.

- `TRACE_PS4='+@xt@ '`, beside the functions. bash repeats the FIRST
  character of `PS4` once per nesting level, so a record reads `+@xt@ cmd`,
  `++@xt@ cmd`. **The marker** is `${TRACE_PS4#+}`, the six bytes `@xt@ `.
- `traced_bash <out-prefix> <bash arguments...>` (new). Writes
  `<out-prefix>.ps4`, a file of one line, `PS4='+@xt@ '; unset BASH_ENV`,
  then runs `BASH_ENV=<out-prefix>.ps4 bash -x <bash arguments...>` with
  the trace (stderr) to `<out-prefix>.trace`. stdin, stdout and the working
  directory are the caller's; the return status is bash's. `PS4` goes in
  through `BASH_ENV` and never through the environment (Context item 5).
  `unset BASH_ENV` is there so the traced script's own child shells start
  as they would untraced (AC-3 (b), measured in C-6).
- `trace_script <fixture> <out-prefix> <script> [args...]`: unchanged
  signature, unchanged outputs (`.trace`, `.out`, `.rc`, the table on
  stdout). Its `bash -x` becomes `traced_bash "$pre" "scripts/$s" "$@"`,
  still inside `( cd "$fix" && ... > "$pre.out" )`. One new file beside the
  others, `<out-prefix>.ps4`.
- `trace_externals <trace> <script>...`: unchanged signature and output.
  What changes is what counts as a record, in its `awk`:
  1. On each line, every occurrence of one or more `+` followed by the
     marker starts a record, WHEREVER it is in the line. The record's text
     runs to the next such occurrence or the end of the line. Its first
     word is judged exactly as today: an assignment is skipped, the quotes
     `bash -x` adds are stripped, an empty word is dropped.
  2. The text before the first marker of a line, or a whole line with no
     marker, is a record only in the unmarked form it has today, `+`s then
     a space at the START of the line (AC-4: a `set -x` trace taken inside
     a suite's shell). Anything else there is a fragment or a continuation
     line and is not counted.
  3. The bash loop below the `awk` (functions of the named scripts left
     out; builtins and keywords left out; only a `file` on `PATH` counted)
     is not touched.
  The occurrence pattern is built on ONE line, written exactly so, because
  DV-1's expression matches it:

      BEGIN { RE = "[+]+" M }

  with `M` passed as `-v M="${TRACE_PS4#+}"`, and every search for a record
  uses `match(<text>, RE)`. Plain `awk` only: `match`, `substr`, `sub`; no
  `gensub`, no `RS` tricks (`rules.md`, "Portability").

**What each number means.** `2048` is the stdio buffer at which the
measured line split (Context item 3): the bytes of the long record that
precede the intruder. `@xt@ ` was chosen to occur in no traced command of
this repository's scripts; the one place its text appears outside a record
is the trace of the `.ps4` file being read, `+ PS4='+@xt@ '`, under the old
`PS4`. Rule 2 reads that line's head as an assignment and skips it; rule 1
finds the marker inside the quotes and gets the record `'`, which is empty
once its quote is stripped. So it counts nothing, and C-3 row 5 pins that
the line is there exactly once.

**Known limits, stated and not fixed here.** A continuation line of a
multi-line traced value that happens to begin with `+`s and a space is
counted, as it is today. The first word of a record is never cut: a record
begins a line of the stream, so its first bytes go out in its first
`write()`. That is reasoning from the mechanism in Context, not a
measurement on the CI runner.

**C-2. The instrument control. RED rewrites its one line.** In describe
`"HARNESS-024 C-3 instrument: the trace counter counts processes, and only
processes"`, line 1354 at `648e4f5`, `bash -x "$_h24/ctl.sh" 2>
"$_h24/ctl.trace" >/dev/null` becomes `traced_bash "$_h24/ctl"
"$_h24/ctl.sh" >/dev/null`. The trace is still `$_h24/ctl.trace`; the five
assertions, their titles and their expected values (`1`, `1`, `0`, `0`,
`3`) stay byte for byte. A control that ran `bash -x` by itself would be a
control on a different instrument from the one AC-1 and AC-2 use.

**C-3. The new assertions. RED writes them**, in a describe of their own,
`"HARNESS-146: the counter finds a record wherever it lands in a line"`,
directly after the C-3 instrument block and before `"HARNESS-024 fixtures"`.
Names start `HARNESS-146 AC-<n>`. All unconditional. Traces are written
with `printf` into `$_h24`; no new fixture tree, no change to the `trap`.

*Trace R* (`$_h24/h146.r.trace`), seven lines, counted as
`trace_externals "$_h24/h146.r.trace" "$_h24/ctl.sh"` (`ctl.sh` defines
`f`):

    + PS4='+@xt@ '
    +@xt@ printf '%s\n' '<2027 x>+@xt@ awk '{ n++ } END { }'
    cat xxxxxxxxxxxxxxxxxxxxxx'
    ++@xt@ sed s/a/b/
    +@xt@ cut -c1
    +@xt@ kind=gate
    +@xt@ f

Line 2 is the measured shape: `+@xt@ printf '%s\n' '` is 21 bytes, 2027
`x` bring it to 2048, and the `awk` record starts at byte 2049. Line 3 is
the fragment: the tail of the `printf` record, beginning with a word that
is a program on `PATH`. The `\n` on line 2 is the two characters backslash
and `n`, as `bash -x` prints them.

*Trace T* (`$_h24/h146.t.trace`), one line, two intruders at two depths:

    +@xt@ printf '%s\n' 'aa++@xt@ tr a b+@xt@ tr c d

*Script `$_h24/h146.ch.sh`*, one line:
`bash -c 'printf "%s" "${BASH_ENV-unset}"'`.

| # | What is compared | Expected | AC |
|---|---|---|---|
| 1 | `ext_count <R's table> awk` | `1` | AC-1 |
| 2 | `ext_count` of `cat` and of `TOTAL` over R, as one value | `0 3` | AC-2 |
| 3 | R's whole table, through `sort` | the three lines `1 awk`, `1 cut`, `1 sed`, then `3 TOTAL` | AC-2 |
| 4 | `ext_count` of `tr` and of `TOTAL` over T, as one value | `2 2` | AC-1 |
| 5 | over `$_h24/ctl.trace` as C-2 takes it: the number of lines in the unmarked form (`^[+]+ `), the number of those that are exactly `+ PS4='+@xt@ '`, and the number of lines in the marked form (`^[+]+@xt@ `), as one value | `1 1 11` | AC-3 (a) |
| 6 | stdout of `traced_bash "$_h24/h146.ch" "$_h24/h146.ch.sh"` | `unset` | AC-3 (b) |

`trace_externals` prints its rows in `awk`'s `for (w in n)` order, which is
not defined: row 3 sorts before it compares. Row 2 joins a zero with a
total on purpose: a counter that counts nothing gives `0 0`, so the zero
cannot pass alone. The `11` of row 5 is the eleven records `ctl.sh` leaves
after the `.ps4` line (`unset`, `f`, `:`, `printf`, `sed`, `cut`, `printf`,
`tr`, `v=bb`, `f`, `:`), measured in C-6; if RED's reading of the script
differs it says which record and amends the number, never the form of the
assertion.

**C-4. The floor. RED writes it.** `gates` goes from 1230 to 1236 (the six
of C-3; C-2 replaces a line and adds no assertion) in
`.claude/tests/floors.conf` line 50 (`floor | gates         | 1230`) and
`.claude/tests/floors.test.sh` line 152 (`gates 1230`), with a dated
comment at the end of `floors.conf` as HARNESS-143 left its own. 1230 is
the floor on `main` at `648e4f5`; it was not re-measured at PLANNED, so RED
measures the untouched suite and, if it executes a different number, says
so and raises the floor by six from what it measured. No other floor moves.

**C-5. Which phase writes what, and what is red.** Every path in
`**Writes:**` classifies as `harness` (`bash scripts/classify.sh`,
2026-12-07, `648e4f5`), so the lock permits each in every phase and the
roles decide:

- **RED, Test Developer:** `gates.test.sh` (C-2, C-3) and both floor files
  (C-4). Not `_lib.sh`.
- **GREEN, Feature Developer:** `_lib.sh` (C-1, those four things and their
  header comments, nothing else in the file) and `.claude/harness/VERSION`.
  `_lib.sh` sits under `.claude/tests/` but is the instrument this story
  repairs, so it is this story's production code: the reproduction is
  written and watched to fail by someone who does not write the fix, and
  the fix is written with the reproduction frozen. That departs from
  HARNESS-143, where the defect was in an assertion and RED wrote all of
  it. GREEN edits no `*.test.sh` and no floor.
- **VERSION.** `163 (2026-12-07)` on `main` at `648e4f5` (the brief for
  this story said 162; `origin/main` was read at PLANNED and holds 163,
  from HARNESS-144's merge commit `64ed711`). It becomes one above whatever
  `main` holds when the PR merges, with the real date of the bump:
  `164 (<date>)` if nothing lands first. Re-read it at GREEN and again if
  `main` is merged in before REVIEW.
- **What is red at the end of RED.** `traced_bash` does not exist, and the
  suite runs under `set -uo pipefail` without `-e`, so its call prints
  `command not found` and the suite goes on. Expected: all six rows of C-3
  red (rows 1 to 4 because today's counter finds no record in a marked
  trace; rows 5 and 6 because no trace and no output were made), and three
  of C-2's five red (`sed` 0, `cut` 0, total 0 where `1`, `1`, `3` are
  expected). C-2's two zeros (`printf`, `f`) pass in RED for the wrong
  reason and are held by the total beside them. Expected count line:
  `gates: 1227 passed, 9 failed`. Each red line with its expected and
  actual goes in the handoff. `bash scripts/selftest.sh gates` reports the
  suite below its floor until GREEN; that is the RED.
- **What GREEN must leave.** `gates: 1236 passed, 0 failed`, and `doctor`,
  `mutate`, `boundaries` and `run-queue` passing with their files
  unchanged (AC-6). `_lib.sh` is on `selftest-needed.sh`'s `every` list
  (line 284), so the self-test before the PR is the full one.
- No source file changes, so `check-boundaries.sh` block 3a counts none and
  no `## Scaffold inventory` is owed. No gate, command or evidence line
  changes, so `## Gate probes` owes nothing; DV-2 holds the real-line probe.

**C-6. Measurements RED and GREEN may read out rather than repeat**
(lead-po at PLANNED, 2026-12-07, this host, Cygwin bash 5.3.15, scratch
directory, the tree untouched).

`ctl.sh` (C-2's script, with one more line starting a child shell) under
`BASH_ENV=<file holding PS4='+@xt@ '; unset BASH_ENV> bash -x`:

    child-BASH_ENV=[unset] PS4=[+ ]
    + PS4='+@xt@ '
    +@xt@ unset BASH_ENV
    +@xt@ f
    +@xt@ :
    +@xt@ printf 'x\n'
    +@xt@ sed s/x/y/
    +@xt@ cut -c1
    ++@xt@ printf ab
    ++@xt@ tr a b
    +@xt@ v=bb
    +@xt@ f
    +@xt@ :
    +@xt@ bash -c 'echo child-BASH_ENV=[${BASH_ENV-unset}] PS4=[$PS4]'

The same file without `unset BASH_ENV`: the child printed its `BASH_ENV`
as the file's path and `PS4=[+@xt@ ]`. So the `unset` is what keeps the
child's start unchanged.

A prototype of C-1's rules, in `awk`, over a hand-built trace of Trace R's
shape (a 2073-byte line with the `awk` record mid-line, a `cat` fragment
line, `cut`, `sed` at depth 2, `kind=gate`), first words before the
builtin filter:

    as C-1 says:                      1 awk, 1 cut, 1 printf, 1 sed
    RE = "^[+]+" M (DV-1's mutation): 1 cut, 1 printf, 1 sed
    today's /^\++ / over that trace:  (nothing)

and over a plain `bash -x` trace of `ctl.sh` the prototype and today's
`awk` print the same table. The prototype is not in the tree and GREEN
does not owe its text, only C-1's behaviour and the one pinned line.

**C-7. The oracle partition.** Every criterion is **mechanical**: a count,
a table, a word. Pin them exactly as C-3's table says. The numbers in
Context and C-6 are **settled** read-outs: RED does not re-run the timing
experiment and writes no assertion that depends on two processes racing.
Nothing is oracle-free.

**C-8. No new dependency; callers.** bash, awk and coreutils. No existing
signature changes, so no caller has to change. The callers that get the
marker without an edit, through `trace_script`: `gates.test.sh` lines 1381
to 1422 (six calls), `doctor.test.sh` 459 to 463 (four),
`mutate.test.sh` 514 to 515 (two), `boundaries.test.sh` 4666 (`h130_trace`).
The callers of `trace_externals` over an unmarked trace, which rule 2
serves: `run-queue.test.sh` 527, 529, 565, 595 and the traces it takes with
`set -x` at 564, 593, 598, 609. `nested_measure` (`gates.test.sh` 1593 to
1605) runs its own `bash -x` with `BASH_XTRACEFD` and greps `^++` itself;
it uses neither function and is not touched.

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

The budget is `rules.md`, "Mutation work per story". This story owes two
runs and takes no more: the "defect put back", and one probe against a real
line of the tree the instrument judges, which is also AC-5.

**DV-1. The line-start-only match put back.** With `trace_externals`
recognising a record only at the start of a line, which is the counter as
it stood before this story, Trace R's mid-line `awk` **must** go uncounted.
Exactly four assertions fail and no other: C-3 row 1 with `0` where `1` is
expected, row 2 with `0 2`, row 3 with a table lacking `1 awk` and ending
`2 TOTAL`, row 4 with `0 0`. Expected count line: `gates: 1232 passed, 4
failed`. The run, verbatim, is
`bash scripts/mutate.sh .claude/tests/_lib.sh 's/RE = "\[+\]+" M/RE = "^[+]+" M/' -- bash scripts/selftest.sh gates`.

The expression must change exactly one line, the one C-1 fixes; if RED or
GREEN amends that line the expression is amended with it. RED cannot run
this: the line it mutates is GREEN's. Under the mutation the suite's real
traces are read as before this story, so the field failure itself can show
in the full-run AC-2 assertion; if it does, it is reported as that and the
run is made once more, not explained away. Pasted under this entry: the
`=== mutate:` header with the changed line, the four `FAIL` lines with
expected and actual, the count line and the restore line, in a fenced
block. If the run shows anything else, stop and report it; no assertion is
adjusted. **Owner: GATES.**

**Result, GATES, 2026-12-07, run by the orchestrator (Opus 5.5) on `24e042c`:** exactly the four predicted assertions red with the predicted values, count line `gates: 1232 passed, 4 failed`, the full-run AC-2 assertion green in this run; the file restored.

```
=== mutate: .claude/tests/_lib.sh (1 line(s) changed by s/RE = "\[+\]+" M/RE = "^[+]+" M/) ===
=== mutate: running bash scripts/selftest.sh gates ===
    FAIL HARNESS-146 AC-1: a command whose trace record begins 2048 bytes into another record's line is counted once
         expected: 1
         actual:   0
    FAIL HARNESS-146 AC-2: the fragment line after it (first word cat, a program on PATH) is not counted, and the total is the three externals
         expected: 0 3
         actual:   0 2
    FAIL HARNESS-146 AC-2: the whole table is awk, cut and sed once each - no builtin, assignment, function or fragment
         expected: 1 awk
         3 TOTAL
         actual:   1 cut
         2 TOTAL
    FAIL HARNESS-146 AC-1: two records landing mid-line in one line, at two depths, are both counted
         expected: 2 2
         actual:   0 0
gates: 1232 passed, 4 failed
FAIL gates  did 1232 units of work, below the floor of 1236 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-146/.claude/state/mutations/.claude_tests__lib.sh.20261207T230411Z.1860.bak) ===
```

**DV-2. A fork per manifest line put into `gates.sh`.** With one external
process added to each turn of the manifest parser's loop in the real
`scripts/gates.sh` (line 181 at `648e4f5`), HARNESS-024's full-run AC-2
assertion **must** go red, the padded count 100 above the plain one. This
is AC-5: the counter was taught to find more records, and this shows it
still tells a parser that pays per line from one that does not. Predicted,
not required: four assertions red, the three AC-2 `same_count`s (`--list`,
`--audit`, the full run) and AC-1's "at most 20", and the count line
`gates: 1232 passed, 4 failed`. Required: the full-run one. The run,
verbatim, is
`bash scripts/mutate.sh scripts/gates.sh 's/^while IFS= read -r line; do$/while IFS= read -r line; do cat \/dev\/null;/' -- bash scripts/selftest.sh gates`.

The expression changes exactly one line (checked at PLANNED with `sed` and
`diff`: line 181 and no other) and keeps the file's line count. `cat
/dev/null` reads no stdin, so the loop still reads the manifest. It runs
after GREEN, on the repaired instrument, since that is the instrument the
claim is about. Pasted under this entry: the `=== mutate:` header, every
`FAIL` line with its message, the count line and the restore line, in a
fenced block. If the full-run assertion stays green, that is a finding
against this story's fix and goes back to RED; if an assertion outside the
predicted four goes red, it is reported and not touched. **Owner: GATES.**

**Result, GATES, 2026-12-07, run by the orchestrator (Opus 5.5) on `24e042c`:** the full-run AC-2 assertion is red, padded 238 against plain 138 (100 above); the other three red are the predicted three, nothing outside them; the file restored.

```
=== mutate: scripts/gates.sh (1 line(s) changed by s/^while IFS= read -r line; do$/while IFS= read -r line; do cat \/dev\/null;/) ===
=== mutate: running bash scripts/selftest.sh gates ===
    FAIL AC-1: tracing --list over the synthetic manifest records at most 20 external processes
         counted 65; by command:
         65 TOTAL
    FAIL AC-2: gates.sh --list spawns as many processes over the padded manifest as over the plain one
         plain manifest: 65 processes; padded (+100 comment/blank lines): 165
         by command, plain:
         65 TOTAL
         by command, padded:
         165 TOTAL
    FAIL AC-2: gates.sh --audit spawns as many processes over the padded manifest as over the plain one
         plain manifest: 65 processes; padded (+100 comment/blank lines): 165
         by command, plain:
         65 TOTAL
         by command, padded:
         165 TOTAL
    FAIL AC-2: a full gates.sh run spawns as many processes over the padded manifest as over the plain one
         plain manifest: 138 processes; padded (+100 comment/blank lines): 238
         by command, plain:
         138 TOTAL
         by command, padded:
         238 TOTAL
gates: 1232 passed, 4 failed
FAIL gates  did 1232 units of work, below the floor of 1236 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-146/.claude/state/mutations/scripts_gates.sh.20261207T231330Z.31724.bak) ===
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

Planned by `bash scripts/plan.sh write HARNESS-146` from `.claude/harness/models.conf`.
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

- PLANNED: lead-po, resolved `claude-fable-5-2` (Fable 5.2), as planned; no override.
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **`scripts/gates.sh`, `.claude/hooks/lib.sh`, `scripts/run-lock.sh`,
  `scripts/run-queue.sh`.** What `gates.sh` does and spawns does not
  change. `_hash_blob_listing` keeps its pipelines. `gates.sh` is mutated
  once through `mutate.sh` (DV-2) and written never.
- **AC-1's and AC-2's thresholds and titles.** Zero `sed`, zero `cut`, at
  most 20, equal totals, as HARNESS-024 left them. `same_count` is not
  touched, including that it passes two equal totals of `0`.
- **`.claude/tests/_spawns.sh`.** The phase-guard's counter matches its
  own marker at line start only and so shares the exposure. No failure of
  it has been seen. The orchestrator may propose a follow-up; nothing here
  touches it, and the two markers are not merged into one.
- **`run-queue.test.sh`'s in-shell `set -x` traces.** They stay unmarked
  and are read by rule 2 as today. Moving them to the marker is not this
  story.
- **`nested_measure`** and its `PS4='+ '` in the environment.
- **Making the interleave not happen** (an unbuffered trace, one trace
  file per process, `BASH_XTRACEFD` tricks). The story makes the counter
  right about a trace in which it happened.
- **A timing-based test.** No assertion here depends on two processes
  racing; the race is Context's evidence, not the suite's.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level for everything: the bash suite `.claude/tests/gates.test.sh`, run by
`bash scripts/selftest.sh gates`. The thing under test is a shell function in
`.claude/tests/_lib.sh` that the suite sources, so a unit-level call on a
hand-built trace is both the cheapest and the only falsifying level: the race
that produces the real shape is Context's evidence and is not reproduced (C-7,
Out of scope "a timing-based test").

| Where | What it asserts | AC |
|---|---|---|
| describe "HARNESS-024 C-3 instrument...", one line changed (C-2) | the control script `ctl.sh` is now traced through `traced_bash "$_h24/ctl" ...` instead of a bare `bash -x`; its five assertions (`1` sed, `1` cut, `0` printf, `0` f, `3` total) unchanged byte for byte | AC-3 (c) |
| HARNESS-146 row 1 | Trace R: `awk`, whose record begins at byte 2049 of line 2, counts `1` | AC-1 |
| HARNESS-146 row 2 | Trace R: `cat` (first word of the fragment line 3) and TOTAL, as one value, `0 3` | AC-2 |
| HARNESS-146 row 3 | Trace R: the whole table through `LC_ALL=C sort` is `1 awk` / `1 cut` / `1 sed` / `3 TOTAL` (printf builtin, `kind=gate` assignment, `f` function of ctl.sh, `cat` fragment all absent) | AC-2 |
| HARNESS-146 row 4 | Trace T: two `tr` records mid-line in one line, depths 2 and 1; `tr` and TOTAL `2 2` | AC-1 |
| HARNESS-146 row 5 | `ctl.trace` as C-2 takes it: lines `^[+]+ `, of those exactly `+ PS4='+@xt@ '`, lines `^[+]+@xt@ `, as one value: `1 1 11` | AC-3 (a) |
| HARNESS-146 row 6 | stdout of `traced_bash "$_h24/h146.ch" "$_h24/h146.ch.sh"`, where the script runs `bash -c 'printf "%s" "${BASH_ENV-unset}"'`: `unset` | AC-3 (b) |

Judged by suites unchanged, not by new tests: AC-4 (`run-queue`), AC-6
(`gates doctor mutate boundaries run-queue floors`; the floor moved here, C-4).
AC-5 is DV-2 (GATES). The central "defect put back" is DV-1 (GATES).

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

Test Developer, RED, 2026-12-07, worktree `D:/adh-HARNESS-146`, Windows host,
Cygwin bash 5.3.15, local. Dispatched as `test-developer` (declared `opus`);
no model override was given to me.

**Command.** `bash scripts/selftest.sh gates` (and `bash scripts/selftest.sh
floors` for the floor files). Recorded run:

    bash scripts/attest.sh -- bash scripts/selftest.sh gates
    tree:     4c9ec6d4af9673aa6a1372c103b7019d6b70330a
    exit:     1
    duration: 610s
    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261207T220822Z.953450.log

    bash scripts/attest.sh -- bash scripts/gates.sh --fast
    tree:     4c9ec6d4af9673aa6a1372c103b7019d6b70330a
    exit:     0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261207T221841Z.84.log

`gates.sh --fast` has nothing to judge here: every gate is UNCONFIGURED
(`BOOTSTRAPPED=no`, upstream harness) and `mutation` is on request. A first
`--fast` attempt at 22:08:37Z exited 2 with `run-lock: refusing to start ...
another harness run holds this worktree's lock` (the attested selftest above);
the run quoted is the one made after it finished. `bash
.claude/tests/floors.test.sh`: `floors: 9 passed, 0 failed`.
`check-sigpipe.sh` and `check-grep-count.sh`: 0 findings.

**Baseline**, the untouched tree (before any edit), `bash scripts/selftest.sh
gates`: `gates: 1230 passed, 0 failed`, floor met (1230 executed, 1230
declared). So C-4's 1230 holds; the floor is now 1236.

**The failure, verbatim from the log** (lines 61-97 and 200-204):

```
  HARNESS-024 C-3 instrument: the trace counter counts processes, and only processes
/d/adh-HARNESS-146/.claude/tests/gates.test.sh: line 1354: traced_bash: command not found
awk: fatal: cannot open file `/tmp/tmp.kfpmFBsD1q/ctl.trace' for reading: No such file or directory
    FAIL the counter sees the one sed in a trace with one sed
         expected: 1
         actual:   0
    FAIL the counter sees the one cut in a trace with one cut
         expected: 1
         actual:   0
    FAIL and the total is exactly the three externals
         expected: 3
         actual:   0

  HARNESS-146: the counter finds a record wherever it lands in a line
    FAIL HARNESS-146 AC-1: a command whose trace record begins 2048 bytes into another record's line is counted once
         expected: 1
         actual:   0
    FAIL HARNESS-146 AC-2: the fragment line after it (first word cat, a program on PATH) is not counted, and the total is the three externals
         expected: 0 3
         actual:   0 0
    FAIL HARNESS-146 AC-2: the whole table is awk, cut and sed once each - no builtin, assignment, function or fragment
         expected: 1 awk
         1 cut
         1 sed
         3 TOTAL
         actual:   0 TOTAL
    FAIL HARNESS-146 AC-1: two records landing mid-line in one line, at two depths, are both counted
         expected: 2 2
         actual:   0 0
awk: fatal: cannot open file `/tmp/tmp.kfpmFBsD1q/ctl.trace' for reading: No such file or directory
    FAIL HARNESS-146 AC-3 (a): the control's trace has one unmarked line, the PS4 assignment itself, and eleven marked records
         expected: 1 1 11
         actual:   
/d/adh-HARNESS-146/.claude/tests/gates.test.sh: line 1401: traced_bash: command not found
    FAIL HARNESS-146 AC-3 (b): a child shell a traced script starts sees no BASH_ENV
         expected: unset
         actual:   
...
gates: 1227 passed, 9 failed
FAIL gates  did 1227 units of work, below the floor of 1236 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
```

Exactly C-5's prediction, `1227 passed, 9 failed`, and every red line is red
for the reason C-5 names:

- C-2's three (`sed`, `cut`, total): `traced_bash: command not found` at
  line 1354, so no `ctl.trace` was written and the counter read an absent
  file (the `awk: fatal` above is `trace_externals`' own `awk`, on the missing
  trace). C-2's `printf 0` and `f 0` pass for the wrong reason and are held by
  the total beside them.
- Rows 1-4: the traces exist (written by `printf`, not by `traced_bash`) and
  today's counter, which recognises `^\++ ` only, finds no record in a marked
  trace. Row 3's `0 TOTAL` and row 2's `0 0` show it: the counter counted
  nothing, it did not fail to load. These four are the real reproduction of
  AC-1/AC-2.
- Row 5: no `ctl.trace` (as C-2), so the `awk` printed nothing.
- Row 6: `traced_bash: command not found` at line 1401, so no stdout.
No other assertion in the suite changed state: the baseline was 1230/0, and
1227 + 9 = 1236 = 1230 + 6.

**Files touched.**

- `.claude/tests/gates.test.sh`: C-2 (line 1354, one line) and C-3 (new
  describe, lines 1361-1401, before "HARNESS-024 fixtures").
- `.claude/tests/floors.conf`: `gates` 1230 -> 1236, and a dated comment at
  the end.
- `.claude/tests/floors.test.sh`: `gates 1230` -> `gates 1236`.
- This story: `## Test plan`, this section.
- Not touched: `.claude/tests/_lib.sh`, `.claude/harness/VERSION` (GREEN's,
  C-5).

**One line per test** (AC in brackets):

- C-2, 5 assertions, unchanged text: `ctl.sh` traced through `traced_bash
  "$_h24/ctl" "$_h24/ctl.sh" >/dev/null`; sed 1, cut 1, printf 0, f 0, total 3
  [AC-3 (c)].
- Row 1: Trace R's mid-line `awk` counts `1` [AC-1].
- Row 2: Trace R, `cat` and TOTAL as one value: `0 3` [AC-2].
- Row 3: Trace R's whole table, `LC_ALL=C sort`ed: `1 awk`, `1 cut`, `1 sed`,
  `3 TOTAL` [AC-2].
- Row 4: Trace T, `tr` and TOTAL: `2 2` [AC-1].
- Row 5: `ctl.trace`: unmarked lines, of those exactly `+ PS4='+@xt@ '`,
  marked lines: `1 1 11` [AC-3 (a)].
- Row 6: stdout of `traced_bash "$_h24/h146.ch" "$_h24/h146.ch.sh"`: `unset`
  [AC-3 (b)].

**What the tests pin, as fact** (they call these; a different name or
argument order is a red suite):

- `traced_bash <out-prefix> <bash args...>`, a function visible to
  `gates.test.sh` after it sources `_lib.sh`. Called twice: `traced_bash
  "$_h24/ctl" "$_h24/ctl.sh" >/dev/null` and `"$(traced_bash "$_h24/h146.ch"
  "$_h24/h146.ch.sh")"`. Pinned: the trace lands at exactly
  `<out-prefix>.trace` (row 5 and C-2 read `$_h24/ctl.trace`); the script's
  stdout is the caller's stdout (row 6 captures it); stderr does not leak onto
  stdout (row 6 compares stdout to exactly `unset`); the traced script's child
  shells see `BASH_ENV` unset (row 6); the trace's first line is the old-`PS4`
  record of the assignment, exactly `+ PS4='+@xt@ '`, once, and it is the only
  line in the unmarked form (row 5), so `PS4` must be set by the
  `BASH_ENV` file with that exact text and quoting, as C-1 says, not by
  the environment (reasoning, not measured: a `PS4` exported into the
  traced shell writes no `+ PS4=` record, so row 5 could not read `1 1 11`).
  Every other record is marked: 11 lines start
  `^[+]+@xt@ ` (row 5), which includes the `unset BASH_ENV` record.
- `TRACE_PS4`: not read by any test directly. Its value is pinned
  indirectly as `+@xt@ ` through the marked form in row 5 and the literal
  marker in Traces R and T (rows 1-4).
- `trace_externals <trace> <script>...`: signature and output unchanged
  (`<count> <name>` lines, then `<total> TOTAL`). Rows 1-4 pin C-1's rules 1
  and 2: a marked record anywhere in a line, at any depth, is a record; a
  line (or line head) with no marker and not starting `+`s-space is not
  (Trace R line 3, `cat ...`); the assignment and the `'` record from line 1
  count nothing.
- `ext_count` and `trace_script`: used, not changed. No test calls
  `trace_script` new; the six `gates.test.sh` callers (1381-1422 at
  `648e4f5`, now shifted by +40) pick up the marker through it.
- **Not constrained:** the `.ps4` file's name and contents beyond what row 5
  sees (`<out-prefix>.ps4` is C-1's, untested here); how the `awk` splits
  records, as long as rules 1-2 hold; the exact text of the `RE` line is NOT
  tested by the suite, but DV-1's `mutate.sh` expression matches it
  (`s/RE = "\[+\]+" M/RE = "^[+]+" M/`), so GREEN writes `BEGIN { RE =
  "[+]+" M }` on one line exactly as C-1 says or DV-1 cannot run.

**Passed on arrival.** In the new describe: none - all six are red. C-2's
`printf 0` and `f 0` pass in RED for the wrong reason (the counter read no
trace); they are the HARNESS-024 control's assertions, earned there, and in
RED they are held only by the `3` total beside them. No other assertion was
added.

**Controls and expected values.** In RED no row 1-6 assertion ran against a
counter that implements C-1, so the GREEN values below are claims until
GREEN's run shows them. I measured them outside the suite on this host:
the trace fixtures by building them with the block's own `printf` lines in
a scratch directory, the GREEN values with a throwaway `awk` prototype of
C-1's rules (not in the tree; GREEN owes C-1's behaviour, not its text),
and row 5/6 by running `BASH_ENV=<file holding PS4='+@xt@ '; unset
BASH_ENV> bash -x` directly, five times for row 5.

| Control | Pinned | RED, measured by the suite | GREEN, measured outside the suite | DV-1 mutation (`RE = "^[+]+" M`), measured on the prototype |
|---|---|---|---|---|
| R line 2, offset of `+@xt@ awk` | byte 2049 of a 2075-byte line | (fixture) 2049 | 2049 | - |
| Row 1, `awk` in R | `1` | `0` | `1` | `0` |
| Row 2, `cat`, TOTAL in R | `0 3` | `0 0` | `0 3` (prototype raw table `awk cut sed printf f`; builtin/function filter drops `printf`, `f`) | `0 2` |
| Row 3, R table | `1 awk/1 cut/1 sed/3 TOTAL` | `0 TOTAL` | as pinned | `1 cut/1 sed/2 TOTAL` |
| Row 4, `tr`, TOTAL in T | `2 2` | `0 0` | `2 2` | `0 0` |
| Row 5, ctl.trace | `1 1 11` | empty (no trace) | `1 1 11`, five runs of five | - (not mutated by DV-1) |
| Row 6, child `BASH_ENV` | `unset` | empty | `unset`; with `BASH_ENV=/x` and no `unset`, the child prints `/x` | - |
| C-2, sed/cut/printf/f/total | `1 1 0 0 3` | `0 0 0 0 0` | prototype raw table over the marked ctl trace: `1 cut, 1 sed, 1 tr, 2 printf, 2 f, 2 :, 1 unset`; after the builtin/function filter `1 cut 1 sed 1 tr`, total 3 | - |

The DV-1 column agrees with DV-1's own prediction (four rows red: `0`, `0
2`, a table without `awk` ending `2 TOTAL`, `0 0`); measured on the
prototype only, so it is GATES's run that confirms it.

**C-3 row 5's `11` read against the script.** Agreed, no amendment. The
eleven marked records of `ctl.sh` under the `.ps4` file are `unset
BASH_ENV`, `f`, `:`, `printf 'x\n'`, `sed s/x/y/`, `cut -c1`, `++ printf
ab`, `++ tr a b`, `v=bb`, `f`, `:` - C-6's listing minus its added `bash -c`
line, and what five direct runs printed (`1 1 11` each). The pipeline's
three records come from three processes writing one file, so in principle
they can interleave the way Context item 3 describes; on lines this short
none did in five runs, and the contract (C-7) accepts that.

**Deferred verifications, declined.** I cannot run either; both mutate code
GREEN has not written yet.

- **DV-1** (the line-start-only match put back): its expression targets the
  `RE` line C-1 has GREEN write in `_lib.sh`, which does not exist in RED.
  Not run. **Owner: GATES.** Expected result above, from the prototype only.
- **DV-2 / AC-5** (a fork per manifest line in `scripts/gates.sh`): it is
  about the repaired instrument, which does not exist in RED. Not run, not
  claimed. **Owner: GATES.**

**C-8 checked against the tree** (worktree, before my edit): `trace_script`
callers are `gates.test.sh` 1381, 1402, 1410, 1412, 1420, 1422 (six),
`doctor.test.sh` 459, 460, 462, 463 (four), `mutate.test.sh` 514, 515 (two),
`boundaries.test.sh` 4666 (`h130_trace`); `trace_externals` over unmarked
traces in `run-queue.test.sh` 527, 529, 565, 595, with `set -x` at 564, 593,
598, 609; `nested_measure` at `gates.test.sh` 1596-1605 (its comment begins
1593) runs its own `bash -x` with `PS4='+ '` and uses neither function. All
as C-8 says. My edits shift every `gates.test.sh` line after 1361 by +40
(1381 is now 1421, `nested_measure` 1636).

**For GREEN.** Nothing found that changes the approach. Two things worth
having in hand: (1) row 6 discriminates: a `traced_bash` without
`unset BASH_ENV` in its `.ps4` file makes the child print the `.ps4` path
(measured with `BASH_ENV=/x`: the child printed `/x`); (2) the
`awk` in row 5 reads `$_h24/ctl.trace`, so `traced_bash` must write the
trace to `<prefix>.trace` literally (`$_h24/ctl` + `.trace`). A full
`gates` run took 610 s on this host under load from another worktree's
selftest.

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

## Diff review

Round 1, 2026-12-07. Dispatched as a fresh `lead-po` on the DIFF-REVIEW row
(planned `fable`); resolved to Fable 5.2 (`claude-fable-5-2`), no override.
Report pasted by the orchestrator, as the skill says.

What this change does: The spawn counter (`trace_externals`) used to count a
traced command only when its record started a line of the `bash -x` trace.
Traced scripts now run through `traced_bash`, which marks every record with
`+@xt@ ` (PS4 set from a BASH_ENV file), and the counter counts a marked record
wherever it starts in a line. Unmarked `set -x` traces are still counted at line
start only, as before.

What I checked: the story's diff in `_lib.sh`, `gates.test.sh`, both floor files
and VERSION; the merge of main at `4ac6d01`; all callers of `trace_script`,
`traced_bash` and `trace_externals`; and probes of my own in a scratch directory
against the shipped `_lib.sh`.

**Nice to have:**

1. **Two header comments say more than was measured** (`.claude/tests/_lib.sh`,
   the `trace_externals` header "at the 2048-byte stdio buffer", and the
   `traced_bash` header "start as they would untraced")
   - **What this is:** The comments explaining why a record can land mid-line
     and what `unset BASH_ENV` preserves.
   - **Problem:** 2048 bytes is the Cygwin measurement; on Linux, where the
     consumer's CI failed, the split was above 2800 bytes. Separately, when the
     caller already has a BASH_ENV, the traced script and its child shells no
     longer read it (probe with a preset BASH_ENV: untraced, the child saw the
     file and its export; under `traced_bash`, it saw neither).
   - **Fix:** In `.claude/tests/_lib.sh`, comments only: "at the stdio buffer's
     size (2048 bytes measured on Cygwin, larger on Linux)", and "a BASH_ENV the
     caller already had is not read by the traced script or its children".
   - **If we skip it:** No count changes. A later reader may take 2048 as a
     property of the mechanism, or be surprised on a runner that sets BASH_ENV.
   - **Route:** GATES

Not checked: the full self-test on the merged tree (the orchestrator's), a root
shell, and a Linux host. Everything the reviewer ran was on the Windows host.

Also confirmed: the merge left HARNESS-145's `left_reading`, `left_pin` and
`left_drop` intact and `_lib.sh`'s diff against main is exactly this story's
hunks; the floor 1242 agrees in both files; a preset BASH_ENV, an exported PS4
(non-root) and `POSIXLY_CORRECT` each either count the same table or fail AC-3
(a) loudly; over-counting needs `+@xt@ ` in a traced script's data, and the
marker occurs only in `_lib.sh`, `gates.test.sh` and this story, none of which a
traced fixture copies.

Orchestrator's decision on finding 1: not taken in this story. It changes
comments only, no count; taking it moves the tree and costs a second full
self-test. Recorded in `## Notes` as a follow-up for the next story that
touches `_lib.sh`.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-07T23:23:21Z
    commit: 4ac6d01
    tree:   a0b7de8c0197075368dd64ba8e50c4bb9367b7f3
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

- PLANNED, lead-po, 2026-12-07. Planned in the worktree `D:/adh-HARNESS-146`
  on `story/HARNESS-146-ac2-spawn-count-deterministic`, cut from
  `origin/main` at `648e4f5`. `new-story.sh` wrote a `branch:` from the
  title's slug; the frontmatter was set to the worktree's branch by hand,
  before the story left PLANNED.
- The brief gave `main`'s VERSION as 162. `origin/main:.claude/harness/VERSION`
  reads `163 (2026-12-07)` at `648e4f5`, so this story's bump is to 164
  unless something lands first (C-5).
- A choice the orchestrator may overrule before RED: C-5 gives `_lib.sh`
  to GREEN and the assertions to RED, where HARNESS-143 gave RED the whole
  fix. If it is overruled, DV-1's owner becomes RED and C-5's "what is red"
  paragraph is rewritten with it.
- GREEN, feature-developer, 2026-12-07 (declared `opus`; no override given).
  `.claude/tests/_lib.sh`: `TRACE_PS4='+@xt@ '` and `traced_bash` added
  before `trace_externals`, with header comments; `trace_externals`' `awk`
  rewritten to C-1's rules 1-2 (`-v M="${TRACE_PS4#+}"`, the pinned line
  `BEGIN { RE = "[+]+" M }`, every search `match(<text>, RE)`, plain POSIX
  awk, the bash loop untouched) and its header extended; `trace_script` now
  runs `traced_bash "$pre" "scripts/$s" "$@"` inside the same
  `( cd "$fix" && ... > "$pre.out" )`. Nothing else in the file.
  DV-1's expression, run through `sed` to stdout and `diff`ed, changes
  exactly line 544 (the `RE` line). `.claude/harness/VERSION`: `origin/main`
  read `164 (2026-12-07)` (HARNESS-145 merged as #235 after PLANNED), so
  this story's bump is `165 (2026-12-07)`; the branch has not merged main
  yet. Controls confirmed against the shipped instrument, all equal to RED's
  table: R `1 awk/1 cut/1 sed/3 TOTAL`, T `2 tr/2 TOTAL`, the C-2 control
  `1 cut/1 sed/1 tr/3 TOTAL`, `ctl.trace` exactly C-6's twelve lines (one
  unmarked `+ PS4='+@xt@ '`, eleven marked). Results:
  `bash scripts/attest.sh -- bash scripts/selftest.sh gates doctor mutate boundaries run-queue floors`
  exit 0, 2311 s, log `.claude/state/attest-logs/20261207T222329Z.963.log`:
  gates 1236/0, doctor 184/0, mutate 328/0, boundaries 751/0, run-queue
  1021/0, floors 9/0. `check-sigpipe.sh`, `check-grep-count.sh`: 0 findings.
- GATES -> REVIEW (orchestrator, 2026-12-07). Main merged in at `4ac6d01`
  (HARNESS-145, #235): VERSION kept at 165 over main's 164; HARNESS-145 and
  this story each raised the `gates` floor 1230 -> 1236, so both floor files
  say 1242. Self-test: `selftest-needed.sh --suites` answered `all`
  (`.claude/tests/_lib.sh is read by every suite`), so the full run was taken:
  `SELFTEST_JOBS=4 bash scripts/attest.sh -- bash scripts/selftest.sh`,
  `exit: 0`, `last: 38 harness suite(s) passed.`, log
  `.claude/state/attest-logs/20261207T232337Z.853.log`, `gates: 1242 passed,
  0 failed`, floors 9931 executed against 9930 declared.
- Follow-up, not taken here: diff review round 1's nice-to-have - `_lib.sh`'s
  comments name only the Cygwin 2048-byte split and do not say a caller's own
  BASH_ENV is not read by the traced script. Also out of scope and unchanged:
  `.claude/tests/_spawns.sh` matches its marker at line start only and shares
  the exposure.
