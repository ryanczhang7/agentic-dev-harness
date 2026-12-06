---
id: HARNESS-140
title: A lock path that is a directory is never taken and never reclaimed
slug: a-lock-path-that-is-a-directory-is-never
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-140-lock-path-turned-directory
depends_on: [HARNESS-138]      # true ordering: this story edits run_queue_link as HARNESS-138 leaves it and extends the ln shim that story adds. RED starts only after PR #228 merges
touches: [scripts/run-queue.sh, scripts/run-lock.sh, .claude/tests/run-queue.test.sh, .claude/tests/run-lock.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # every gate is unconfigured here; the artifact is judged by the run-queue and run-lock suites of the self-test, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

Two locks are taken the same way: a record is written to `<lock>.<pid>` and
hard-linked into place with `ln`, which fails when the lock exists. `ln`
given a directory as its target does something else: it links the record
INTO the directory, as `<lock>/<lock's name>.<pid>`, and exits 0. HARNESS-138
closed that for the machine-wide queue's take (`run_queue_link` in
`scripts/run-queue.sh`). Its diff review, round 1 (2026-12-05), left three
things, and this story is the three of them. They are one defect: **a lock
path that is a directory is treated as a lock**, taken or "reclaimed".

1. **The queue, when `ln` fails onto the directory** (diff review finding 1).
   After a failed `ln`, `run_queue_link` asks `[ -e "$2" ] && return 1`:
   "the lock is there". A directory is there. So when the lock path becomes
   a directory mid-take and `ln` then fails (the directory already holds a
   file named like the run's record, or takes no entries), the caller reads
   a directory as an unreadable lock, prints
   `run-queue: reclaimed an unreadable queue lock (no pid recorded in <lock>).`,
   fails to remove it, and only then prints the cannot-use line. Nothing was
   reclaimed.
2. **The queue's "only that one name is removed" has no test that fails**
   (finding 2). HARNESS-138's shim always makes an empty directory, so a
   `run_queue_link` that emptied the whole directory would pass its suite.
3. **The run lock has no directory check at all** (the review's backlog
   note, confirmed here). `scripts/run-lock.sh` line 65 is
   `run_lock_link() { ln "$1" "$2" 2>/dev/null; }`, and its three callers
   (lines 169, 174, 199) treat exit 0 as taken. A
   `.claude/state/run.lock` that is a directory is "taken" by every run
   that meets it: two runs in one tree both proceed, which is what the run
   lock exists to stop, and each leaves `run.lock/run.lock.<pid>` behind
   for good.

**Evidence.** All three were reproduced at PLANNED on 2026-12-05 (Git Bash
on Windows, GNU `ln`), on inputs of this story's own: the real
`scripts/run-lock.sh` from main `3d5cf80` and HARNESS-138's
`scripts/run-queue.sh` from `8858c03`, each sourced by a ten-line driver in
a scratch directory, with an `ln` wrapper on `PATH`. The outputs are in
Contract C-9, and each criterion's *Today* line is read from them.

**Each lock keeps its own rule.** The queue never refuses: a run that
cannot use it goes on without it and says so. The run lock never waits and
never runs unprotected: a lock that cannot be created is exit 2,
`run-lock: cannot create .claude/state/run.lock; nothing was run.` A
directory at the lock path is, for each, the case it already has a line
for. No message is added or changed.

**The gate that judges it.** Every gate in `bash scripts/gates.sh --list` is
`<unconfigured>` in this repository, so `required_gates` stays empty: there
is no gate to add. The artifact is two suites of the self-test, each under
its floor in `.claude/tests/floors.conf`: `run-queue` (AC-1, AC-2) and
`run-lock` (AC-3 to AC-6). CI runs every suite on the PR.

**Depends on HARNESS-138** (PR #228, in REVIEW on 2026-12-05). The line
this story changes in `run_queue_link`, and the `ln` shim it extends, exist
only on that branch. RED starts after #228 merges; `## Notes` says what RED
re-reads then.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

Terms, used in every criterion below.

- *The queue's cannot-use line* is
  `run-queue: cannot use <queue dir>; scripts/gates.sh runs without the machine-wide queue.`
  and *the run lock's cannot line* is
  `run-lock: cannot create .claude/state/run.lock; nothing was run.`
  Both are compared whole.
- *The shim* is an `ln` on one run's `PATH` (Contract C-4 for the queue,
  C-5 for the run lock). Armed, it makes the lock path a directory at the
  moment of the run's `ln`, puts the files the case names into that
  directory, and then runs the real `ln` with the arguments unchanged. It
  writes what it did, and the real `ln`'s exit status, to a log.
- *A planted file* is a file the shim or the case put into the directory.
  Its content is one line, `bystander <its own name>`. "Byte-identical"
  means that line and its newline, nothing else.
- *The run's own record name* is the name `ln` gives its link inside a
  directory: `run-queue.lock.<pid>` for the queue, `run.lock.<pid>` for the
  run lock, `<pid>` being the run's.

No criterion waits a fixed time for a race: each makes the directory appear
at the `ln` by construction.

- **AC-1 (the queue: `ln` fails onto a directory, and nothing is called
  reclaimed)** — Given an empty queue directory and a full
  `scripts/gates.sh` run in a fixture tree with the queue on, when the lock
  path is made a directory after `run_queue_link` has checked it and that
  directory already holds a planted file under the run's own record name,
  so that the real `ln` fails, then the run's stderr holds the queue's
  cannot-use line exactly once, exactly one line beginning `run-queue:` in
  all, and no line beginning `run-queue: reclaimed`; the run does its work
  and exits with the status it has alone; and afterwards the lock path is a
  directory holding exactly that one planted file, byte-identical, and the
  queue directory holds nothing else.
  *Precondition:* the shim's log shows it made the directory once, for a
  path ending `/run-queue.lock`, and that the real `ln` then exited
  non-zero.
  *Today* (HARNESS-138's `run_queue_link`): two `run-queue:` lines, the
  first
  `run-queue: reclaimed an unreadable queue lock (no pid recorded in <queue dir>/run-queue.lock).`
  *Control:* every existing case in which `ln` fails onto a holder's
  regular lock still queues or reclaims as it did (the HARNESS-108 pair and
  reclaim cases, unedited). A fix that stops returning "the lock is there"
  for a regular file fails there.

- **AC-2 (the queue: only the run's own name leaves the directory)** —
  Given the same run, when the lock path is made a directory after the
  check and that directory holds two planted files, `bystander` and
  `run-queue.lock.bystander`, so that the real `ln` succeeds into it, then
  the run's stderr holds the queue's cannot-use line exactly once and no
  other `run-queue:` line; the run does its work and exits with the status
  it has alone; and afterwards the lock path is a directory holding exactly
  those two names, each byte-identical.
  *Precondition:* the shim's log shows it made the directory once and that
  the real `ln` then exited 0.
  *Today:* this passes. HARNESS-138's line removes one name. No test would
  notice if it removed more.
  *Control:* Deferred verifications DV-2: with that one-name removal made a
  removal of everything in the directory, the listing and both
  byte-identical assertions fail.

- **AC-3 (the run lock: a directory there before the run starts)** — Given
  a fixture tree whose `.claude/state/run.lock` is a directory holding two
  planted files, `bystander` and `run.lock.bystander`, when
  `bash scripts/gates.sh --gate unit` is run there, then it exits 2; its
  stderr holds the run lock's cannot line exactly once, exactly one line
  beginning `run-lock:` in all, and no line beginning `rm:`; the gate
  command never runs; and afterwards the lock path is a directory holding
  exactly those two names, each byte-identical, and `.claude/state` holds
  no entry named `run.lock.*`. The same, with "no suite runs", for
  `bash scripts/selftest.sh tiny`.
  *Today:* each command exits with the status it has alone, having run its
  gate or suite under no lock; stderr holds no `run-lock:` line; and the
  directory also holds `run.lock.<pid>`, one more after each run.
  *Control:* the same tree once the directory is removed: the same
  `gates.sh` command exits 0, prints no `run-lock:` line, its gate command
  sees a regular-file lock recording `scripts/gates.sh --gate unit`, and no
  lock is left. The refusal follows the directory, not the tree.

- **AC-4 (the run lock: a directory that appears at the `ln`)** — Given a
  fixture tree with no lock, when `bash scripts/gates.sh --gate unit` is
  run with the armed shim on its `PATH`, so that the lock path becomes a
  directory holding a planted `bystander` just before the real `ln` and the
  real `ln` succeeds into it, then the run exits 2; its stderr holds the
  run lock's cannot line exactly once and exactly one line beginning
  `run-lock:` in all; the gate command never runs; and afterwards the
  directory holds exactly `bystander`, byte-identical, and `.claude/state`
  holds no entry named `run.lock.*`.
  *Precondition:* the shim's log shows it made the directory once, for a
  path ending `/run.lock`, and that the real `ln` then exited 0.
  *Today:* exit 0, the gate command runs, no `run-lock:` line, and the
  directory holds `run.lock.<pid>`.
  *Control:* the same shim on the same run's `PATH`, not armed: the log
  shows one attempt and no swap, the run exits 0 and prints no `run-lock:`
  line, and its gate command sees a regular-file lock recording the run's
  own command. A fix that refuses every take fails here, and so does a shim
  that causes the refusal by itself.

- **AC-5 (the run lock: the same, on the take that follows a reclaim)** —
  Given a fixture tree whose lock is a regular file recording a pid that is
  not running, when `bash scripts/gates.sh --gate unit` is run with the
  armed shim on its `PATH`, so that the first `ln` meets the stale lock and
  passes through, and the lock path becomes a directory holding a planted
  `bystander` just before the `ln` that follows the reclaim, then the run's
  stderr holds exactly two lines beginning `run-lock:`, in this order: the
  stale-lock line naming that pid and its command, then the run lock's
  cannot line; the run exits 2; the gate command never runs; and afterwards
  the directory holds exactly `bystander`, byte-identical, and
  `.claude/state` holds no entry named `run.lock.*`.
  *Precondition:* the shim's log shows two attempts, the first with the
  lock there and no swap, the second with the lock absent, a swap, and the
  real `ln` exiting 0.
  *Today:* the stale-lock line, then exit 0 with the gate command run and
  `run.lock.<pid>` left in the directory.

- **AC-6 (the run lock: `ln` fails onto a directory, and nothing is called
  reclaimed or held)** — Given a fixture tree with no lock, when
  `bash scripts/gates.sh --gate unit` is run with the armed shim on its
  `PATH`, so that the lock path becomes a directory already holding a
  planted file under the run's own record name and the real `ln` fails,
  then the run exits 2; its stderr holds the run lock's cannot line exactly
  once, exactly one line beginning `run-lock:` in all, and no line
  beginning `rm:`; the gate command never runs; and afterwards the
  directory holds exactly that one planted file, byte-identical, and
  `.claude/state` holds no entry named `run.lock.*`.
  *Precondition:* the shim's log shows it made the directory once and that
  the real `ln` then exited non-zero.
  *Today:* exit 2 for the wrong reason, with five lines where there should
  be one: `run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).`,
  then `rm: cannot remove '<lock>': Is a directory`, then the three refusal
  lines with an empty pid (`run-lock:   pid , started : `). No cannot line.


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

**Writes:** `scripts/run-queue.sh`, `scripts/run-lock.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/run-lock.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are not amendable this
way. Line numbers for `scripts/run-lock.sh` are main `3d5cf80`'s, which
HARNESS-138 does not change. Line numbers for `scripts/run-queue.sh` and
its suite are HARNESS-138's branch at `8858c03`; RED reads them again once
#228 has merged and goes by function and case names where they moved.

**C-1. Who writes which, and in what order.** Every path above classifies
as `harness`, so the lock permits each in every phase; the split is by
role.

1. RED, `test-developer`: the queue shim's extension (C-4) and the AC-1 and
   AC-2 block in `.claude/tests/run-queue.test.sh`; the run lock's shim
   (C-5) and the AC-3 to AC-6 block in `.claude/tests/run-lock.test.sh`;
   both floors (C-7). AC-1 and AC-3 to AC-6 are **watched to fail** as
   their *Today* lines say, and the output goes in the handoff. AC-2, and
   the controls of AC-3 and AC-4, pass on arrival; RED runs DV-2, which
   earns AC-2.
2. GREEN, `feature-developer`: `run_queue_link` and its comments (C-2), and
   nothing else in `scripts/run-queue.sh`; `run_lock_link`,
   `run_lock_acquire` and the header in `scripts/run-lock.sh` (C-3).
3. GATES: `VERSION` (C-11), DV-1 and DV-3.

**Not written:** `scripts/gates.sh`, `scripts/selftest.sh`,
`scripts/run-status.sh`, `.claude/tests/_lib.sh`, `CLAUDE.md`,
`.claude/harness/procedure.md`, anything under `docs/wiki/`. If the work
cannot be done without one of those, that is a finding to report, not a
file to edit.

**C-2. `run_queue_link <tmp> <lock> <self> <root>`** (`scripts/run-queue.sh`).
Signature and return values unchanged: 0 taken, 1 the lock is there, 2 the
directory cannot be used. Its one caller is `run_queue_acquire` in the same
file (HARNESS-138 C-2's grep; RED repeats it after the merge and says so in
the handoff). `run_queue_acquire` does not change, not by one line.

- **"The lock is there" means a regular file is there.** After a failed
  `ln`, with `<tmp>` removed, the function returns 1 only if `<lock>` is a
  regular file: line 263 (re-read in RED on the merged tree, `fee3e12`:
  still 263), `[ -e "$2" ] && return 1`, becomes
  `[ -f "$2" ] && return 1`. Return 1 tells the caller to read the lock's
  record and wait behind it or reclaim it. A directory has no record, is
  never waited behind and is never reclaimed.
- **What happens to a directory instead.** The loop goes round. Its first
  line, the existing check (`[ -e "$2" ] && [ ! -f "$2" ]`), returns 2,
  and `run_queue_acquire`'s existing `2)` arm unmarks and prints the
  cannot-use line. If the failed `ln` was already the second try, the loop
  ends and the function returns 2 from its last line. Either way: 2, once.
- **Nothing in the directory is removed on this path.** `ln` failed, so
  the run created nothing there. The file that made it fail is not the
  run's, whatever its name.
- **A lock path that is absent after a failed `ln`** still gets the second
  try, as now.
- **Comments.** The comment under that line ("ln failed and no lock is
  there") is corrected to say what the three cases are. No message text
  changes and none is added.
- **What is not closed.** A lock that is a regular file at this check and
  a directory by the time `run_queue_acquire` reads it still prints the
  unreadable-lock line before the cannot-use line. That needs two swaps in
  one attempt; it is recorded here and stays.

**C-3. `scripts/run-lock.sh`.**

- **`run_lock_link <tmp> <lock>`: 0 only if `<tmp>` is now also `<lock>`.**
  Signature unchanged; it still returns 0 or non-zero and prints nothing.
  A take counts only if `<lock>` is not a directory after `ln` has returned
  0. `ln <tmp> <lock>` on a directory creates `<lock>/<basename of tmp>`,
  which here is `<lock>/run.lock.<pid>`, and exits 0. When that has
  happened the function removes that one name and returns non-zero.
  Nothing else inside the directory is touched and the directory itself is
  never removed: it is not the run's. If the name cannot be removed the
  function still returns non-zero, silently.
  Callers, grepped on main `3d5cf80`: `scripts/run-lock.sh` lines 169, 174
  and 199, and no other file under `scripts/`, `.claude/` or `docs/wiki/`.
  The fix lives in this one function so that all three get it.
- **`run_lock_acquire`: a directory at the lock path is "cannot create".**
  Whenever a link has failed and `<lock>` is a directory, the function
  removes `<tmp>`, calls `run_lock_cannot` once and returns 2. It does not
  reach step (3) or (4) for a directory: no `reclaimed` line, no refusal
  lines, and no `rm` of the directory (line 198's `rm -f "$lock"` is not
  silenced, and on a directory it prints `rm: cannot remove ...` to the
  run's stderr). Where the check sits is GREEN's choice; AC-3 to AC-6 pin
  what is seen. One shape that satisfies them: after line 169's failed
  link, `if [ -d "$lock" ]; then rm -f "$tmp"; run_lock_cannot; return 2; fi`,
  and the same answer where lines 176 and 201 choose between
  `run_lock_refuse` and `run_lock_cannot`.
- **A check before the `ln` is allowed and not required.** The record is
  written to `.claude/state/run.lock.<pid>`, beside the lock and not inside
  it, so a directory that was there all along ends with nothing of the
  run's in it either way. The check after the `ln` is the required one:
  AC-4 and AC-5 fail without it.
- **The message is `run_lock_cannot`'s, verbatim.** No text is added or
  changed. Exit 2 reaches the user through `scripts/gates.sh:310` and
  `scripts/selftest.sh:629`, both `run_lock_acquire ... || exit 2`, which
  do not change.
- **Release.** A refused run never set `RUN_LOCK_HELD`, so
  `run_lock_release` is a no-op for it, as now. It is not edited.
- **No GNU-only flag.** `ln -T` would refuse a directory target, and BSD
  `ln` (macOS) does not have it. Bash 3.2, awk and coreutils.
- **Lines other suites pin stay exactly as they are:**
  `run_lock_alive() { kill -0 "$1" 2>/dev/null; }` on one line;
  `run_lock_full() {` and `run_lock_queues() {` each alone on a line; and
  `  run_lock_queues "$2" || return 0`.
- **The header** gains one paragraph saying that a lock path that is a
  directory, before the take or at it, is "cannot create", exit 2, and
  that the run removes only the one name its own `ln` made. Existing
  sentences of the header are not reworded: `.claude/tests/run-queue.test.sh`
  reads needles out of harness comment blocks (HARNESS-120 C-5). If a
  needle breaks, that is a finding to report.
- **What is not closed.** A lock that some other process replaces after a
  good take is today's behaviour and stays. Line 174's retry has no
  criterion of its own; it is covered by the fix living in `run_lock_link`.

**C-4. The queue's shim, extended** (`.claude/tests/run-queue.test.sh`, the
`ln` shim of HARNESS-138 C-3, in `$LTD`). Today the armed shim removes the
lock path, makes it a directory, logs `ln-swap <mkdir status> <path>` and
`exec`s the real `ln`. This story adds one thing: **what the claimed arm
file holds.**

- An **empty** arm file (`: > "$LTD_ARM/arm.ln"`, which is how every
  HARNESS-138 case arms it) behaves exactly as today, to the byte of the
  log. No HARNESS-138 case is edited and none changes its outcome.
- A **non-empty** arm file is a list of names, one per line, planted in
  the directory after the `mkdir`. The line `@record` stands for the
  basename of the call's first operand, which is the run's own record name.
  Each planted file holds `bystander <its name>` and a newline. After
  planting, the shim runs the real `ln` (no `exec`), logs
  `ln-rc <its status>`, and exits with that status.
- AC-1 arms it with `@record`; AC-2 with `bystander` and
  `run-queue.lock.bystander`. The second name is there because it matches
  `run-queue.lock.*`: a removal by pattern fails AC-2 where a removal by
  exact name does not.
- Both cases follow HARNESS-138 AC-1's shape (`new_case`, `ltd_reset`,
  `RQ_PATH="$LTD"` for the one `rq_run` and `""` after it, `wait_bounded`,
  `SOLO_GATES`) and remove the lock directory at their end, as that case
  does.

**C-5. The run lock's shim** (`.claude/tests/run-lock.test.sh`). A second,
separate `ln` shim, in a directory of that suite's own under `$W`. It is
not shared with the queue's: the only file both suites source is
`.claude/tests/_lib.sh`, and a change there selects every suite and widens
this story's footprint for forty lines of shell. The real `ln`, `mkdir` and
`mv` are resolved with `command -v` before the directory is on any `PATH`.
It reaches a run through `env PATH=...` in the suite's `run`.

- For a call whose last argument ends `/run.lock`: log
  `attempt there` or `attempt absent`, by whether that path exists. Then,
  **only if the path is absent** and the arm file can be claimed (a `mv`,
  so at most once per arming): `mkdir` the path, log
  `ln-swap <mkdir status> <path>`, then plant the names the arm file lists
  (C-4's rule, `@record` included), logging `plant <name>` for each. Then
  run the real `ln` with the arguments unchanged, log `ln-rc <its status>`,
  and exit with that status. Any other call goes straight to the real `ln`,
  unlogged.
  *Amended in RED (2026-12-05, test-developer):* the `plant <name>` lines,
  and `ln-swap` logged before the planting rather than after. Reason: the
  suite's `run` starts the run in a subshell, so AC-6 cannot know the run's
  pid, and so cannot name "the planted file under the run's own record
  name" exactly; the shim's log now says which name `@record` became, and
  AC-6's listing and byte-identical assertions compare against that name.
  Test-only; GREEN builds nothing from this block.
- *Why "only if absent".* It is what lets one shim serve AC-5: the first
  `ln` of that run meets the planted stale lock and must pass through
  untouched; the `ln` after the reclaim finds the path absent and gets the
  directory. It also means the shim never removes anything.
- AC-3 uses no shim: the case makes the directory and its two files itself.
- **Cleaning up.** The suite's `reset` removes `run.lock*` with `rm -f`,
  which does not remove a directory. Each new case removes its directory
  with `rm -rf` when it ends, and the block ends by asserting that the
  fixture holds no lock of either kind, so a case that forgets fails here
  and not in the block after it. `reset` is not edited.

**C-6. The new blocks.** One `describe` per criterion. In
`run-queue.test.sh` they go at the end, after HARNESS-138's, before
`summary`. In `run-lock.test.sh` they go before "AC-7 state and suite
hygiene", labelled `HARNESS-140 AC-3` to `HARNESS-140 AC-6` so that they
cannot be read as HARNESS-034's AC-3 to AC-6. Lines are compared whole,
with each suite's own helpers (`count_line`, `count_re`, `cannot_line`,
`unread_line`, `stale_line`, `UNREADABLE`, `present`, `seen_field`,
`leftovers`). "Holds exactly" is a listing with `ls -A`, joined on one
line, compared as a string. No existing case of either suite is edited,
skipped or loosened, and no fixed sleep is added.

**C-7. The floors.** `run-queue` and `run-lock` in
`.claude/tests/floors.conf` (each a `floor` line and a dated paragraph in
the history below it) and their two rows in the hand-copied table in
`.claude/tests/floors.test.sh` rise to the new executed counts: the floor
on main when RED begins plus this story's assertions. Expected starting
points: `run-queue` 971 (934 on main `3d5cf80`, plus HARNESS-138's 37) and
`run-lock` 141. RED reads them again when it begins and uses what it
finds. In RED each suite sits below its new floor by the assertions that
are red; the handoff lists them. No other floor moves.

**C-8. Oracle partition.** All six criteria are **mechanical**: pin them
exactly. **Settled, read out, not derived:** the two cannot lines; the
queue's unreadable-lock line (the suite's `unread_line`) and the run
lock's (`UNREADABLE`); the run lock's stale-lock line (`stale_line`) and
its three refusal lines; exit 2 for the run lock; `SOLO_GATES`, which the
queue suite measures; the record names `run-queue.lock.<pid>` and
`run.lock.<pid>`. Nothing here is oracle-free and no criterion names a
threshold.

**C-9. Baselines** (PLANNED, 2026-12-05, Git Bash on Windows, GNU `ln`;
`run_lock_acquire` and `run_queue_acquire` called from a driver that
sources the real file, in a scratch directory, `HARNESS_RUN_QUEUE=off` for
the run-lock runs). Each is what a *Today* line must show; none is a
number to tune. RED's failures come from the fixtures, not from these.

- AC-3's state, twice in one tree:

      acquire rc=0 held=1 pid=627
      run.lock/: bystander  run.lock.627
      acquire rc=0 held=1 pid=636
      run.lock/: bystander  run.lock.627  run.lock.636

- AC-4's: `acquire rc=0 held=1 pid=650`, `run.lock/: run.lock.650`.
- AC-5's: the stale-lock line, then `acquire rc=0 held=1 pid=1125`,
  `run.lock/: run.lock.1125`; the wrapper's log read `attempt there`,
  `ln-rc 1`, `attempt absent`, `swapped`, `ln-rc 0`.
- AC-6's, exit 2:

      run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).
      rm: cannot remove '<root>/.claude/state/run.lock': Is a directory
      run-lock: refusing to start scripts/gates.sh --gate unit: another harness run holds this worktree's lock.
      run-lock:   pid , started : 
      run-lock: wait for it to finish. If pid  is not that run, delete .claude/state/run.lock and run again.

- AC-1's, on HARNESS-138's `run-queue.sh` (`8858c03`):

      run-queue: reclaimed an unreadable queue lock (no pid recorded in <queue dir>/run-queue.lock).
      run-queue: cannot use <queue dir>; scripts/gates.sh runs without the machine-wide queue.

  With line 263 changed as C-2 says, the same run printed the second line
  only, and the planted file was unchanged.
- Not measured: BSD or macOS `ln`. POSIX gives `ln file dir` the same
  meaning there, so the defect is expected, but nobody has run it.

**C-10. Test-only dependencies.** None.

**C-11. `VERSION`.** The next release number at GATES. 156 is on main and
HARNESS-138 takes 157, so 158 unless another story has taken it by then
(HARNESS-139 is in flight and also writes `VERSION`): whichever merges
second takes the number after the first's.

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
for each central claim (DV-1 for the queue, DV-3 for the run lock), and one
mutation for the test that passes on arrival (DV-2, for AC-2). There are
two central claims because there are two locks in two files; nothing is
added beyond the budget. Each runs through `scripts/mutate.sh` against the
one suite that holds its assertions: `bash scripts/selftest.sh run-queue`
for DV-1 and DV-2, `bash scripts/selftest.sh run-lock` for DV-3. The story
changes no rule over the tree, so it owes no separate real-line probe; all
three mutate a real line of a shipped script.

**DV-1. The queue's defect put back.** With `run_queue_link`'s test after
a failed `ln` made `[ -e "$2" ]` again, AC-1's "exactly one line beginning
`run-queue:`" and "no line beginning `run-queue: reclaimed`" **must** fail;
AC-2 and every other case of the suite must pass. RED cannot run it: the
fix does not exist to remove. GREEN's handoff names the line and the `sed`
expression.
**Owner: GATES.**

*Result (GATES, 2026-12-06, orchestrator, Windows host, local).* Held: exactly AC-1's two assertions red, 986 passed, every other case green (AC-2 and the HARNESS-108 and HARNESS-138 cases included); file restored and verified.

    === mutate: scripts/run-queue.sh (1 line(s) changed by s@\[ -f "\$2" \] && return 1@[ -e "$2" ] \&\& return 1@) ===
      263 -     [ -f "$2" ] && return 1
      263 +     [ -e "$2" ] && return 1
    === mutate: running bash scripts/selftest.sh run-queue ===
        FAIL HARNESS-140 AC-1: and exactly one line beginning run-queue: in all
        FAIL HARNESS-140 AC-1: and no line beginning `run-queue: reclaimed` (a directory is not an unreadable lock)
    run-queue: 986 passed, 2 failed
    FAIL run-queue  did 986 units of work, below the floor of 988 in .claude/tests/floors.conf
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261206T005921Z.729.bak) ===

**DV-2. One name, made every name.** With `run_queue_link`'s removal of
`"$2/${1##*/}"` made a removal of everything in the directory (one `sed`
expression on `scripts/run-queue.sh`; RED names it), AC-2's listing and
both of its byte-identical assertions **must** fail. HARNESS-138's AC-1
and AC-2, whose directories are empty, must still pass: that is the gap
this entry closes. This is what earns AC-2, which passes on arrival. The
line it mutates is HARNESS-138's and exists when RED begins, so RED runs
it, once its last edit to the suite is in. AC-1's assertions are red in
that run with or without the mutation; the result says which reds are the
mutation's.
**Owner: RED.** The result is pasted here, not only in the handoff.

*Result (RED, 2026-12-06, test-developer, Windows host, local).* Run once,
after the last edit to `run-queue.test.sh`, on tree `d27e9af`:

    bash scripts/mutate.sh scripts/run-queue.sh \
      's@rm -f "\$2/\${1##\*/}" 2>/dev/null@rm -f "$2"/* 2>/dev/null@' \
      -- bash scripts/selftest.sh run-queue

    === mutate: scripts/run-queue.sh (1 line(s) changed by s@rm -f "\$2/\${1##\*/}" 2>/dev/null@rm -f "$2"/* 2>/dev/null@) ===
      256 -         rm -f "$2/${1##*/}" 2>/dev/null
      256 +         rm -f "$2"/* 2>/dev/null
    === mutate: running bash scripts/selftest.sh run-queue ===
      HARNESS-138 AC-1  a first take that meets a directory between its check and its ln is refused, not taken
      HARNESS-138 AC-2  a waiter whose take meets a directory at its ln is refused: no starting line, the cannot-use line once
        FAIL HARNESS-140 AC-1: and exactly one line beginning run-queue: in all
             expected: 1
             actual:   2
        FAIL HARNESS-140 AC-1: and no line beginning `run-queue: reclaimed` (a directory is not an unreadable lock)
             expected: 0
             actual:   1
      HARNESS-140 AC-2  the queue: only the run's own name leaves the directory
        FAIL HARNESS-140 AC-2: afterwards the lock path is a directory holding exactly bystander and run-queue.lock.bystander
             expected: directory bystander run-queue.lock.bystander 
             actual:   directory 
        FAIL HARNESS-140 AC-2: bystander is byte-identical
             expected: identical
             actual:   absent
        FAIL HARNESS-140 AC-2: run-queue.lock.bystander is byte-identical
             expected: identical
             actual:   absent
    run-queue: 983 passed, 5 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-queue.sh.20261206T000610Z.49878.bak) ===
      256:         rm -f "$2/${1##*/}" 2>/dev/null

    $ bash scripts/mutate.sh --check
    mutate: no stranded mutation; nothing of a previous run is in the tree.

Which reds are whose: the three AC-2 reds (the listing and both
byte-identical assertions) are the mutation's - the unmutated run on the
same tree (`.claude/state/attest-logs/20261206T000057Z.32854.log`) is
`run-queue: 986 passed, 2 failed` with every AC-2 assertion green. The two
AC-1 reds are AC-1's own RED and appear with or without the mutation.
HARNESS-138 AC-1 and AC-2 (empty directories) pass under the mutation, as
DV-2 predicts: they are the gap this entry closes. **DV-2 holds.**

**DV-3. The run lock's defect put back.** With the directory check removed
from `run_lock_link` (a link into a directory counts as a take again),
the exit status, "the gate command never runs" and the directory listing
of AC-3, AC-4 and AC-5 **must** fail; the controls of AC-3 and AC-4 and
every HARNESS-034 and HARNESS-091 case of the suite must pass. AC-6 is not
predicted: whether it fails depends on where GREEN put the caller's check,
and the result records which. RED cannot run it: the check does not exist
to remove. GREEN's handoff names the line and the `sed` expression.
**Owner: GATES.**

*Result (GATES, 2026-12-06, orchestrator, Windows host, local).* Held: 19 red, all HARNESS-140 AC-3, AC-4 and AC-5, including each one's exit status, "never runs" and listing; the AC-3 and AC-4 controls and every HARNESS-034 and HARNESS-091 case green. AC-6 stayed green, as GREEN predicted: its `ln` fails, so `run_lock_link`'s directory check is never reached, and the caller's check after the first link answers it. File restored and verified.

    === mutate: scripts/run-lock.sh (1 line(s) changed by s@^  \[ -d "\$2" \] || return 0$@  return 0@) ===
      75 -   [ -d "$2" ] || return 0
      75 +   return 0
    === mutate: running bash scripts/selftest.sh run-lock ===
        FAIL HARNESS-140 AC-3 gates.sh --gate unit: exits 2
        FAIL HARNESS-140 AC-3 gates.sh --gate unit: stderr holds the cannot line exactly once
        FAIL HARNESS-140 AC-3 gates.sh --gate unit: and exactly one line beginning run-lock: in all
        FAIL HARNESS-140 AC-3 gates.sh --gate unit: the gate command never runs
        FAIL HARNESS-140 AC-3 gates.sh --gate unit: afterwards the lock path is a directory holding exactly bystander and run.lock.bystander
        FAIL HARNESS-140 AC-3 selftest.sh tiny: exits 2
        FAIL HARNESS-140 AC-3 selftest.sh tiny: stderr holds the cannot line exactly once
        FAIL HARNESS-140 AC-3 selftest.sh tiny: and exactly one line beginning run-lock: in all
        FAIL HARNESS-140 AC-3 selftest.sh tiny: no suite runs
        FAIL HARNESS-140 AC-3 selftest.sh tiny: afterwards the lock path is a directory holding exactly bystander and run.lock.bystander
        FAIL HARNESS-140 AC-4: exits 2
        FAIL HARNESS-140 AC-4: stderr holds the cannot line exactly once
        FAIL HARNESS-140 AC-4: and exactly one line beginning run-lock: in all
        FAIL HARNESS-140 AC-4: the gate command never runs
        FAIL HARNESS-140 AC-4: afterwards the directory holds exactly bystander
        FAIL HARNESS-140 AC-5: stderr's run-lock: lines are exactly the stale-lock line, then the cannot line
        FAIL HARNESS-140 AC-5: exits 2
        FAIL HARNESS-140 AC-5: the gate command never runs
        FAIL HARNESS-140 AC-5: afterwards the directory holds exactly bystander
    run-lock: 179 passed, 19 failed
    FAIL run-lock  did 179 units of work, below the floor of 198 in .claude/tests/floors.conf
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261206T010323Z.16640.bak) ===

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

Planned by `bash scripts/plan.sh write HARNESS-140` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-05; no override reported. Planned by `/plan-story`, dispatched into the worktree `D:/adh-HARNESS-140`.
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-06; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-06; no override reported.
- GATES: no dispatch; DV-1 and DV-3 run, VERSION bumped and the full gates run by the orchestrator (Opus 5.5, `claude-opus-5-5`), 2026-12-06.
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-06; no override reported.
- RED (R-1), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-06; no override reported.
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-06; no override reported.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **`run_queue_acquire`.** Not one line. Its reclaim branch, its `2)` arm
  and every `run-queue:` message stay as HARNESS-138 leaves them. The
  queue's fix is the one test in `run_queue_link` and the comment under it.
- **Any other change to how either lock is taken.** `ln` stays: no `mkdir`
  lock, no `flock`, no `ln -T`, no first-come-first-served order.
- **Swapping the rules.** The queue still never refuses and the run lock
  still never runs unprotected. A directory does not make the run lock
  "proceed without the lock", and does not make the queue exit 2.
- **Message texts.** No `run-lock:` or `run-queue:` line changes and none
  is added, including a hint that the lock path is a directory. The run
  lock's existing line names the path.
- **Cleaning up a directory someone else left.** A run removes the one
  name its own `ln` created. It never removes the directory, never removes
  a planted or bystander file, and never removes `run.lock.<pid>` files
  that runs before this fix left inside such a directory.
- **A lock path that is something else**: a FIFO, a symlink, a device. No
  criterion. The queue already answers "cannot use" for anything there
  that is not a regular file; what the run lock does with one was not
  looked at.
- **`scripts/run-status.sh`.** For a `run.lock` that is a directory it
  prints `run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.`
  After this story the next run is refused, so that sentence is wrong for
  that case. Reported in `## Notes` for a follow-up; not changed here.
- **`scripts/gates.sh`, `scripts/selftest.sh`, `.claude/tests/_lib.sh`,
  `CLAUDE.md`, the wiki.** Not written. The two `|| exit 2` call sites
  already do the right thing with a refusal.
- **Every existing case of both suites**, HARNESS-138's included. None is
  edited, removed, skipped or loosened. The queue's `ln` shim changes only
  in what a non-empty arm file means; `lock_to_dir`, the `sleep` shim and
  `reset` are not edited.
- **One shim for both suites.** Each suite has its own (C-5 says why).
- **The windows recorded as open.** Two waiters reclaiming one dead
  holder; the limits of `kill -0`; a lock replaced after a good take; a
  queue lock that changes kind twice inside one attempt (C-2).
- **`run_lock_release`, `run_lock_join`, `run_lock_full`,
  `run_lock_queues`, `run_lock_refuse`, `run_lock_cannot`.** Not edited.
- **BSD or macOS `ln`.** Not verified by this story (C-9).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Level: integration, through the real entry points (`scripts/gates.sh`,
`scripts/selftest.sh`) run in throwaway fixture trees that copy the real
scripts - the level at which a user meets the lock, and the only one at
which "the gate command never runs" and the exit status are observable.
Every criterion is mechanical (C-8): lines compared whole (`grep -cxF`, or
the suite's `count_line`), `run-queue:` / `run-lock:` prefixed lines
counted exactly with an anchored `^`, directory listings as `ls -A` joined
on one line and compared as a string, planted files compared with `cmp`
against `bystander <name>` and a newline. No fixed-time wait: each shim
makes the directory at the run's own `ln`, by construction.

**`.claude/tests/run-queue.test.sh`** (block "HARNESS-140", after
HARNESS-138's, before `summary`; 17 assertions)

- The `ln` shim of HARNESS-138 C-3, extended per C-4: an empty arm file is
  byte-for-byte today's shim (`exec`, no `ln-rc` line); a non-empty one
  plants the listed names (`@record` = basename of the first operand), runs
  the real `ln` without `exec`, logs `ln-rc <status>`, exits with it.
- *AC-1* (9): arm `@record`; one full `gates.sh` in tree B with `$LTD` on
  its PATH. Preconditions: one `ln-swap 0 $QL`, one `ln-rc` and it is
  non-zero. Then the cannot-use line once; exactly one `^run-queue:` line;
  zero `^run-queue: reclaimed`; status `$SOLO_GATES` with the work done;
  `$QL` a directory listing exactly `run-queue.lock.<B's pid>`; that file
  byte-identical; `$Q` lists exactly `run-queue.lock`.
- *AC-2* (8): arm `bystander`, `run-queue.lock.bystander`. Preconditions:
  one `ln-swap 0 $QL`, one `ln-rc 0`. Then the cannot-use line once and no
  other `^run-queue:` line; status and work; listing exactly
  `bystander run-queue.lock.bystander`; each byte-identical.
- *AC-1's control*: the HARNESS-108 pair and reclaim cases, unedited.

**`.claude/tests/run-lock.test.sh`** (block "HARNESS-140", before "AC-7
state and suite hygiene"; 57 assertions)

- A shim of its own (C-5, as amended: `attempt there|absent`, swap only if
  absent, `ln-swap`, `plant <name>`, `ln-rc`), reached by
  `run <tree> env PATH="$RLS:$PATH" ...`.
- *AC-3* (18): the case makes `run.lock/` holding `bystander` and
  `run.lock.bystander`, then runs `gates.sh --gate unit`, then (fresh
  directory) `selftest.sh tiny`. Each: exit 2; the cannot line once;
  exactly one `^run-lock:`; zero `^rm:`; gate/suite marker absent; listing
  exactly the two names; each byte-identical; no `run.lock.*` in
  `.claude/state`.
- *AC-3 control* (5): the directory gone; `gates.sh --gate unit` exits 0,
  no `^run-lock:` on stdout or stderr, the gate command saw a regular-file
  lock (`[ -f ]` in m/unit.sh) recording `scripts/gates.sh --gate unit`, no
  lock left.
- *AC-4* (9): armed `bystander`. Preconditions: one `ln-swap 0 $LOCKA`; the
  `ln-rc` after it is 0. Then exit 2; cannot line once; one `^run-lock:`;
  gate never ran; listing exactly `bystander`; byte-identical; no
  `run.lock.*`.
- *AC-4 control* (5): unarmed shim on PATH; whole log is
  `attempt absent | ln-rc 0`; exit 0; no `^run-lock:`; regular-file lock
  recording the run's command; no lock left.
- *AC-5* (8): planted stale lock (the suite's `$DEAD`), armed `bystander`.
  Preconditions: `$DEAD` is gone; whole log is
  `attempt there | ln-rc 1 | attempt absent | ln-swap 0 $LOCKA | plant bystander | ln-rc 0`.
  Then the `^run-lock:` lines are exactly `stale_line`, then the cannot
  line; exit 2; gate never ran; listing exactly `bystander`; byte-identical;
  no `run.lock.*`.
- *AC-6* (11): armed `@record`. Preconditions: one `ln-swap 0 $LOCKA`; one
  `plant` line and it names `run.lock.<digits>`; the `ln-rc` after the swap
  is non-zero. Then exit 2; cannot line once; one `^run-lock:`; zero
  `^rm:`; gate never ran; listing exactly the planted name; byte-identical;
  no `run.lock.*`.
- *Block hygiene* (1): the fixture's lock path is absent - neither file nor
  directory - and `leftovers` is 0 (C-5's "a case that forgets fails here").

**Floors** (C-7): `run-queue` 971 -> 988, `run-lock` 141 -> 198, in both
`.claude/tests/floors.conf` and the table in `.claude/tests/floors.test.sh`.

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

Written by `test-developer` (planned `opus`; ran as Opus 5.5,
`claude-opus-5-5`, no override given to me), 2026-12-06. Tree after RED:
work hash `5f14337f`; base commit `fee3e12` (main with #228 merged in).

**Commands** (each attested on the final tree; `attest.sh check` is fresh
for all eight):

| Command | `last:` | exit | log |
|---|---|---|---|
| `bash scripts/attest.sh -- bash scripts/selftest.sh run-queue` | `1 of 1 harness suite(s) FAILED.` | 1 | `.claude/state/attest-logs/20261206T002041Z.100124.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh run-lock` | `1 of 1 harness suite(s) FAILED.` | 1 | `.claude/state/attest-logs/20261206T001145Z.66970.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh floors` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T001224Z.70347.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T001229Z.70748.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh grep-count` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T001727Z.85794.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh shipped-docs` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T001815Z.88987.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh sigpipe` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T001827Z.89687.log` |
| `bash scripts/attest.sh -- bash scripts/gates.sh --fast` | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | 0 | `.claude/state/attest-logs/20261206T002500Z.116267.log` |

`selftest-needed.sh --suites` for this diff selects floors, grep-count,
run-lock, run-queue, shipped-docs, sigpipe; all six were run, plus
selftest-needed as asked. `gates.sh --fast` has no gate to run here (every
gate unconfigured), so it says nothing about the tests' shape; the suites
above are the judges, and none failed on a timeout or a config error.
Durations, local Windows host: run-queue 303 s, run-lock 48 s.

**Verbatim failure output, run-queue** (`run-queue: 986 passed, 2 failed`, 988 executed):

    HARNESS-140 AC-1  the queue: ln fails onto a directory, and nothing is called reclaimed
      FAIL HARNESS-140 AC-1: and exactly one line beginning run-queue: in all
           expected: 1
           actual:   2
      FAIL HARNESS-140 AC-1: and no line beginning `run-queue: reclaimed` (a directory is not an unreadable lock)
           expected: 0
           actual:   1
    HARNESS-140 AC-2  the queue: only the run's own name leaves the directory
    run-queue: 986 passed, 2 failed
    FAIL run-queue  did 986 units of work, below the floor of 988 in .claude/tests/floors.conf

Right failure: AC-1's *Today* is exactly this - two `run-queue:` lines, the
first the unreadable-lock line. Both preconditions passed (one `ln-swap 0
$QL`, one non-zero `ln-rc`), as did the cannot-use-once, status, listing,
byte-identical and queue-directory assertions. AC-2 is green (on arrival;
DV-2 earns it, below). Every other case of the suite, HARNESS-138's and
HARNESS-108's pair and reclaim cases included, is green: the empty-arm shim
is unchanged.

**Verbatim failure output, run-lock** (`run-lock: 176 passed, 22 failed`,
198 executed; full text in the log above, lines 25-105). The 22, by AC:

- AC-3, `gates.sh --gate unit` and `selftest.sh tiny` each (5 + 5): exits 2
  (actual 0); the cannot line once (0); one `run-lock:` line (0); the gate /
  suite never runs (present); listing exactly the two names (actual
  `directory bystander run.lock.69495 run.lock.bystander`, and
  `run.lock.69614` for selftest).
- AC-4 (5): exits 2 (0); cannot line (0); one `run-lock:` line (0); gate
  never runs (present); listing exactly `bystander` (actual also
  `run.lock.69771`).
- AC-5 (4): the `run-lock:` lines are the stale line then the cannot line
  (actual: the stale line only); exits 2 (0); gate never runs (present);
  listing (actual also `run.lock.69998`).
- AC-6 (3): cannot line once (0); one `run-lock:` line (4); no `rm:` line
  (1). Its exit 2, "gate never runs" and listing already hold today, as
  AC-6's *Today* says ("exit 2 for the wrong reason").

Right failure: each matches its criterion's *Today* line and C-9's
baselines. Every precondition is green (the shim did what the case
needed), both controls are green, and no `rm:` line appears in AC-3 (no
caller removes a directory there today). No HARNESS-034/091 case changed.

**Tests, one line each** (files: `.claude/tests/run-queue.test.sh`,
`.claude/tests/run-lock.test.sh`; `## Test plan` has the full list):

- run-queue AC-1 (9 assertions): `@record` planted -> `ln` fails onto the
  directory -> cannot-use once, one `run-queue:` line, no `reclaimed`,
  status alone, planted file the only entry and unchanged, `$Q` holds only
  the lock path. **AC-1.**
- run-queue AC-2 (8): `bystander` + `run-queue.lock.bystander` -> `ln`
  succeeds into it -> cannot-use once, no other line, both survive
  byte-identical. **AC-2.**
- run-lock AC-3 x2 commands (18) + control (5). **AC-3.**
- run-lock AC-4 (9) + control (5). **AC-4.**
- run-lock AC-5 (8). **AC-5.**
- run-lock AC-6 (11). **AC-6.**
- run-lock block hygiene (1): no lock of either kind left (C-5).

**Files touched:** `.claude/tests/run-queue.test.sh` (shim extended, block
added), `.claude/tests/run-lock.test.sh` (shim and block added),
`.claude/tests/floors.conf` (run-lock 141 -> 198, run-queue 971 -> 988,
history paragraph), `.claude/tests/floors.test.sh` (the same two rows),
this story (Contract C-2 line note and C-5 amendment, Test plan, this
handoff, DV-2's result). Nothing under `scripts/` or `.claude/hooks/`.

**What GREEN writes, and what the tests pin.** There is no module import:
the tests drive `scripts/gates.sh` and `scripts/selftest.sh` in fixture
trees that copy the real scripts. What is pinned is behaviour, as C-2 and
C-3 say:

- `scripts/run-queue.sh`, `run_queue_link`: after a failed `ln`, return 1
  only for a regular file (line 263, re-read on `fee3e12`: still
  `[ -e "$2" ] && return 1`, still the only such line; `run_queue_link`'s
  one caller is still `run_queue_acquire`, line 308 - grepped across
  `scripts/`, `.claude/`, `docs/wiki/`). Nothing removed on that path. The
  one-name removal at line 256 must stay one name (AC-2, DV-2).
- `scripts/run-lock.sh`: `run_lock_link` (line 65) returns non-zero when
  the link landed in a directory, after removing exactly `<lock>/<tmp's
  basename>`; `run_lock_acquire` answers `run_lock_cannot` + return 2 for a
  directory wherever a link has failed (after 169, and the choices at 176
  and 201). Callers of `run_lock_link`, grepped: lines 169, 174, 199 only.
- The stderr text is pinned whole: `run-lock: cannot create
  .claude/state/run.lock; nothing was run.` exactly once and as the only
  `run-lock:` line (AC-3/4/6), or after the suite's `stale_line` (AC-5);
  the queue's `cannot_line` exactly once and alone (AC-1/2). No `rm:` line
  on stderr (AC-3, AC-6): an unsilenced `rm -f "$lock"` on a directory
  fails AC-6.
- **Not constrained:** where in `run_lock_acquire` the check sits; whether
  a pre-`ln` directory check exists (C-3 allows it); the header paragraph's
  wording (but see C-3 on needles); any internal variable names.

**A preview of the Contract's shape, through `mutate.sh`** (diagnostic,
restored and verified; not a claim of GREEN). C-3's suggested shape applied
to `scripts/run-lock.sh` for one run of the run-lock suite gave
`run-lock: 198 passed, 0 failed` (restored byte-for-byte, `mutate --check`
clean). Expression: line 65 replaced by
`run_lock_link() { ln "$1" "$2" 2>/dev/null || return 1; [ -d "$2" ] || return 0; rm -f "$2/${1##*/}" 2>/dev/null; return 1; }`,
`if [ -d "$lock" ]; then rm -f "$tmp"; run_lock_cannot; return 2; fi`
appended after 169, and `[ -e "$lock" ]` -> `[ -f "$lock" ]` on lines 176
and 201. So the tests are satisfiable by the Contract and do not demand
more. The queue half was not previewed (C-9 records the PO's run of the
C-2 change: the second line only, planted file unchanged).

**Passed on arrival, and what earns it:**

- run-queue AC-2 (all 8): earned by DV-2 in RED, result pasted under
  `## Deferred verifications`: with the removal made `rm -f "$2"/*`, the
  listing and both byte-identical assertions go red (3 reds, the
  mutation's), HARNESS-138 AC-1/AC-2 stay green.
- run-queue AC-1's 7 non-red assertions, run-lock AC-6's exit/never-runs/
  listing/bytes/records, and run-lock's records assertions in AC-3/4/5:
  green today because today's code also leaves those facts true; each is
  paired in its case with an assertion that is red. DV-1 and DV-3 (GATES)
  put the defect back.
- The controls (below) and the preconditions: green by design.

**Controls: expected values** (no threshold or metric here - every
control is an exact value; measured on the shipped scripts in the suite
runs above, so these are real measurements, not claims):

| Control | Expected | Measured in RED (shipped code) | Measured under the C-3 preview |
|---|---|---|---|
| run-queue AC-1 control: HARNESS-108 pair + reclaim cases | all green | all green | not run |
| run-lock AC-3 control: dir gone, `gates.sh --gate unit` | rc 0; 0 `run-lock:` lines; `present scripts/gates.sh --gate unit`; leftovers 0 | exactly that (5/5 green) | 5/5 green |
| run-lock AC-4 control: unarmed shim on PATH | log `attempt absent \| ln-rc 0`; rc 0; 0 `run-lock:`; `present scripts/gates.sh --gate unit`; leftovers 0 | exactly that (5/5 green) | 5/5 green |
| run-queue AC-1 precondition | `ln-swap` 1, `ln-swap 0 $QL` 1; `ln-rc` 1, non-zero 1 | `1 1`, `1 1` | n/a |
| run-queue AC-2 precondition | `1 1`; `ln-rc` 1, `ln-rc 0` 1 | `1 1`, `1 1` | n/a |
| run-lock AC-5 precondition (whole log) | `attempt there \| ln-rc 1 \| attempt absent \| ln-swap 0 $LOCKA \| plant bystander \| ln-rc 0` | exactly that | exactly that |

GREEN confirms the same values against the shipped fix; a control that
goes red under the fix means the fix refuses a take it must allow.

**Discovered:**

- `run-lock.test.sh`'s `count_line` / `count_re` take TEXT, not a file
  (unlike the queue suite's, which take a file). My first run passed a file
  name and the AC-4/AC-6 preconditions read `0 0`; fixed to
  `"$(cat "$RLS_LOG")"` before any recorded run. Noted for whoever next
  writes in both suites.
- C-5 amended (see the Contract): the run-lock shim logs `plant <name>`,
  because `run` gives no way to know the run's pid, and AC-6 needs the
  planted record's exact name.
- Record count arithmetic: run-queue 971 + 17 = 988; run-lock 141 + 57 =
  198. Both executed counts measured, and both floors are what the suites
  will reach once green.
- Nothing found that would need `scripts/gates.sh`, `selftest.sh`,
  `_lib.sh` or the wiki.

**Declined, in writing:** DV-1 and DV-3 are owned by GATES and need the
fix to exist so it can be removed; I did not run them and claim neither.
The C-3 preview above is not DV-3: it shows the fix makes the suite green,
not that removing it makes the suite red.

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


### R-1 (run-lock: the retry's refuse-or-cannot choice has no test)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-06, diff review round 1, finding 1.

- **Which test.** None existed: no assertion pins `scripts/run-lock.sh:192`,
  `if [ -f "$lock" ]; then run_lock_refuse "$self" "$lock"; else run_lock_cannot; fi`
  in step (5), the retry after a holder released between the first failed
  `ln` and the check. GREEN changed its test from `-e` to `-f`.
- **How found.** Diff review round 1, finding 1 (Should fix): with line 192
  back to `[ -e "$lock" ]`, the run-lock suite stayed 198 passed, 0 failed,
  and the case below printed the refusal with an empty pid instead of the
  cannot line.
- **What it should assert.** A new case in `.claude/tests/run-lock.test.sh`: a
  live holder's lock; a shim whose first `ln` onto the lock fails and then
  removes it, and whose second makes the lock path a directory holding a
  planted `bystander` before the real `ln` (which then succeeds into it):
  exit 2, exactly one `run-lock:` line, the cannot line, no refusal line, the
  gate command never runs, the directory holds exactly `bystander`
  byte-identical, `.claude/state` holds no `run.lock.*`. With its
  precondition from the shim's log. run-lock's floor raised in both files.
- **What earns it.** A probe through `scripts/mutate.sh`: line 192 back to
  `[ -e "$lock" ]` must turn the new case red, against
  `bash scripts/selftest.sh run-lock`; output pasted here.

**R-1, done (RED, 2026-12-06, test-developer, planned `opus`; no override).**

- **What it asserts now.** New case `HARNESS-140 R-1` in
  `.claude/tests/run-lock.test.sh`, after AC-6 and before the block's
  no-lock-left check. 10 assertions, all unconditional, every needle a
  whole-value compare:
  1. precondition: `$LIVE1` is alive (`is_alive` = `alive`);
  2. precondition: the shim's whole log is
     `attempt there | ln-rc 1 | release 0 | attempt absent | ln-swap 0 $LOCKA | plant bystander | ln-rc 0`
     (first ln onto the live lock fails and the lock is removed; the retry
     finds it absent, the swap makes a directory, the real ln exits 0 into it);
  3. exits 2;
  4. exactly one line beginning `run-lock:` in stderr;
  5. that line, whole, is `$CANNOT`;
  6. no stderr line contains `pid ` (no refusal line);
  7. the gate command never runs (`m/unit-ran` absent);
  8. the lock path is a directory holding exactly `bystander`;
  9. `bystander` is byte-identical;
  10. `.claude/state` holds no `run.lock.*`.
- **The shim's second mode.** Armed by its own file,
  `$RLS_ARM/arm.release` (`rls_arm_release`), and cleared by `rls_reset`.
  Only on a call that logged `attempt there`, after the real ln returned
  non-zero and `ln-rc` was logged, it claims the arm file by `mv` (once per
  arming), `rm -f`s the path and logs `release <status>`; the shim's exit
  status is still the ln's. Unarmed, no case's behaviour changes: the AC-4
  control's whole-log compare (`attempt absent | ln-rc 0`) and AC-5's
  (`attempt there | ln-rc 1 | attempt absent | ...`) still pass unchanged.
- **Floor.** run-lock 198 -> 208 in `.claude/tests/floors.conf` (floor line
  and a dated history entry) and in the table in `.claude/tests/floors.test.sh`.
- **The probe** - line 192 only back to `[ -e "$lock" ]` (line 217, same
  text, untouched: mutate.sh reports 1 line changed, at 192). Exactly the
  three R-1 assertions on stderr go red; every other assertion, R-1's
  preconditions included, stays green. Restore verified by `cmp`, and
  `mutate.sh --check` clean afterwards:

      $ bash scripts/mutate.sh scripts/run-lock.sh '192s@if \[ -f "$lock" \]; then@if [ -e "$lock" ]; then@' -- bash scripts/selftest.sh run-lock
      === mutate: scripts/run-lock.sh (1 line(s) changed by 192s@if \[ -f "$lock" \]; then@if [ -e "$lock" ]; then@) ===
        192 -     if [ -f "$lock" ]; then run_lock_refuse "$self" "$lock"; else run_lock_cannot; fi
        192 +     if [ -e "$lock" ]; then run_lock_refuse "$self" "$lock"; else run_lock_cannot; fi
      ...
        HARNESS-140 R-1  the run lock: a live holder releases and the retry finds a directory - cannot-create, exit 2
          FAIL HARNESS-140 R-1: exactly one line beginning run-lock: in all
               expected: 1
               actual:   3
          FAIL HARNESS-140 R-1: and it is the cannot line, whole
               expected: run-lock: cannot create .claude/state/run.lock; nothing was run.
               actual:   run-lock: refusing to start scripts/gates.sh --gate unit: another harness run holds this worktree's lock.
               run-lock:   pid , started : 
               run-lock: wait for it to finish. If pid  is not that run, delete .claude/state/run.lock and run again.
          FAIL HARNESS-140 R-1: no refusal line (no line holding 'pid ')
               expected: 0
               actual:   2
      ...
      run-lock: 205 passed, 3 failed
      1 of 1 harness suite(s) FAILED.
      === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261206T033421Z.61952.bak) ===
        192:     if [ -f "$lock" ]; then run_lock_refuse "$self" "$lock"; else run_lock_cannot; fi
      $ bash scripts/mutate.sh --check
      mutate: no stranded mutation; nothing of a previous run is in the tree.

- **Runs (attested, Windows host, local).**
  - `bash scripts/attest.sh -- bash scripts/selftest.sh run-lock` -
    `last: 1 harness suite(s) passed.` (`run-lock: 208 passed, 0 failed`),
    log `.claude/state/attest-logs/20261206T033505Z.64567.log`.
  - `bash scripts/attest.sh -- bash scripts/selftest.sh floors` -
    `last: 1 harness suite(s) passed.` (`floors: 9 passed, 0 failed`),
    log `.claude/state/attest-logs/20261206T033538Z.67136.log`.
  - `bash scripts/attest.sh -- bash scripts/selftest.sh grep-count shipped-docs sigpipe` -
    `last: 3 harness suite(s) passed.` (38, 27, 91 passed, 0 failed),
    log `.claude/state/attest-logs/20261206T033546Z.67562.log`.
  - `bash scripts/attest.sh -- bash scripts/gates.sh --fast` -
    `last: All required gates passed (0 ran, 5 unconfigured, 0 known).`,
    log `.claude/state/attest-logs/20261206T033826Z.79661.log`.
- **GREEN is expected to be a no-op.** `scripts/` and `.claude/hooks/` are
  untouched (`git status --short scripts/ .claude/hooks/` is empty); the
  shipped line 192 already satisfies the case. GREEN's job is the full gate
  run on this tree.

## Diff review

### Round 1 (2026-12-06), fresh `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), on `21cc7fb`

What this change does: a lock path that is a directory is no longer treated
as a lock. The queue's `run_queue_link` returns "the lock is there" only for
a regular file; the run lock's `run_lock_link` no longer counts a link made
into a directory as a take, and `run_lock_acquire` answers a directory with
the cannot line and exit 2.

What it checked: every caller (`run_lock_link` three calls in
`run_lock_acquire`; `run_lock_acquire` from `scripts/gates.sh:310` and
`scripts/selftest.sh:629`, both `|| exit 2`; `run_queue_link` once, in
`run_queue_acquire`; `scripts/run-status.sh` calls none); every exit path for
a leaked record (none); each message printed once on each path; no pinned
line moved; no message text changed; floors (run-lock 141 + 57 = 198,
run-queue 971 + 17 = 988); VERSION 158. Load: a few concurrent sessions on
one machine.

**Should fix:**

1. **The retry's refuse-or-cannot choice has no test** (`scripts/run-lock.sh:192`).
   With line 192 back to `[ -e "$lock" ]`, `selftest.sh run-lock` gave
   198 passed, 0 failed; driven with an `ln` shim (first `ln` fails on a live
   holder's lock and the lock is then removed; the second finds a directory
   holding `bystander`), HEAD prints the cannot line, the reverted line the
   refusal with an empty pid (`run-lock:   pid , started : `). The sibling
   line 217 is covered (AC-5 goes red). Fix: one case in
   `.claude/tests/run-lock.test.sh` with a second shim mode, floor raised in
   `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`, earned by
   the line-192 mutation. If skipped: a later edit can put `-e` back with the
   suite green, and a user in that race is told to wait for "pid " and delete
   a directory. **Route:** RED

**Nice to have:**

2. **A directory that appears after the one check is still called
   "reclaimed"** (`scripts/run-lock.sh:185-214`). If a live holder releases
   and the path becomes a directory between line 185 and the pid read at
   line 197, the run reaches step (4): `run-lock: reclaimed an unreadable
   lock ...`, `rm: cannot remove '<lock>': Is a directory`, then the cannot
   line; still exit 2, nothing run, nothing removed, no record left. Fix:
   repeat the directory check at the top of step (4) in `scripts/run-lock.sh`
   (narrows the window; `ln` cannot close it), or record the window as not
   closed, as C-2 does for the queue. If skipped: a two-event race prints two
   misleading lines before the right one; the outcome is safe. **Route:** GATES

Not checked: BSD or macOS `ln`; a FIFO or device at the lock path (out of
scope); the full self-test and gates (one was running).
`scripts/run-status.sh:86` still says "the next run reclaims it" for a
directory, as `## Notes` already records.

Verdict: Ship.

**Orchestrator, on the findings.** Finding 1 is taken: the story changed
line 192 and nothing pins it, so it returns to RED as R-1. Finding 2 is a
Nice-to-have and is listed, not taken in this story; it goes with the
`run-status.sh` wording to a follow-up.

### Round 2 (2026-12-06), fresh `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), on `7580080`, delta `21cc7fb..HEAD`

What this change does: one test case, `HARNESS-140 R-1`, in
`.claude/tests/run-lock.test.sh`, driving the retry (a live holder's lock
removed just after the first failed `ln`, the retry finding a directory),
with a second shim mode for the removal; run-lock's floor 198 → 208. No
production file changed.

What it checked, in a clone outside the worktree: the case pins R-1 (line
192 back to `-e`: 205 passed, 3 failed, R-1's three; `else run_lock_cannot`
made `else :`: 206 passed, 2 failed, so both arms of the choice turn it
red); the needles are whole-value compares, and the one floating needle
(`pid `, expected 0) went to 2 under the mutation; the precondition is real
(without `rls_arm_release` the log precondition fails, 202 passed,
6 failed); the second mode changes nothing unarmed (the AC-4 control and
AC-5 whole-log compares pass unchanged; `rls_arm_release` is called only in
R-1); the removal happens inside the `ln` call, so the order is fixed, not
timed; the arm file is claimed once by `mv` and cleared by `rls_reset`;
floors 198 + 10 = 208 in both files.

No findings. Round 1's finding 2 is untouched by this delta and not
re-raised.

Not checked: the full self-test and gates on this tree (one was running).

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-06T03:39:23Z
    commit: 75abab3
    tree:   c2b7b830df1d16e45ec8f3e14f628a6db1447707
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

### Planning (2026-12-05)

- **Where this came from.** HARNESS-138 `## Diff review`, round 1
  (2026-12-05): "Nice to have" findings 1 and 2, both routed RED and not
  taken in that story, and the note "Outside this diff, for the backlog"
  about `run_lock_link`. The orchestrator offered the three to the user as
  one follow-up story; this is it.
- **RED starts only after PR #228 (HARNESS-138) merges.** `depends_on:
  [HARNESS-138]` is a true ordering, not a collision: this story changes a
  line HARNESS-138 writes and extends a shim HARNESS-138 adds. When RED
  begins it re-reads, on the merged main: `run_queue_link` and the line
  C-2 names (263 on `8858c03`); the `ln` shim and `ltd_reset` in
  `.claude/tests/run-queue.test.sh`; the two floors (C-7); `VERSION`
  (C-11). HARNESS-138's story file is not on this branch's base, so
  `plan.sh` reports the dependency as not DONE, and keeps doing so until this
  branch has main merged into it after #228 and that story is closed there.
- **One story, not two.** The queue half and the run-lock half are the
  same defect at the same seam, reproduced the same way, each a few lines
  of production code. Split, the two stories would both write
  `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` and
  `.claude/harness/VERSION`, so they could not run side by side anyway,
  and the run-lock half is the one a reviewer would ask about as soon as
  the queue half merged.
- **PO decisions.** (1) A directory at the run lock's path is "cannot
  create", exit 2, nothing runs: the run lock's own existing answer for a
  lock it cannot make, and the only one that keeps two runs out of one
  tree. This changes what such a tree does today (it runs, unprotected):
  after this story it runs nothing until the directory is removed.
  (2) No message is added. `run-lock: cannot create
  .claude/state/run.lock; nothing was run.` names the path and does not
  say a directory is in the way. A clearer line is a product choice the
  user may want; it is asked in the planning report and is not blocking.
  (3) AC-5 keeps the stale-lock line before the cannot line: the stale
  lock really was removed.
- **Reproduced, not read.** C-9 holds the outputs. The review had run
  finding 1 and only read the run-lock hole ("Not run"); both were run
  here, and so were AC-4's and AC-5's states, which the review did not
  describe.
- **Found on the way, not in this story.** `scripts/run-status.sh` tells
  the user the next run reclaims a `run.lock` that is a directory (Out of
  scope). A candidate for the backlog.
- **`docs/wiki/architecture.md` does not exist** in this repository
  (`docs/wiki/` holds `README.md`, `audits/`, `design/`), so no wiki page
  constrains this story.
- **The id.** `HARNESS-140` was free on 2026-12-05: no story file, and the
  only branch naming it is this one. HARNESS-139 is in flight in another
  worktree and also writes `floors.conf`, `floors.test.sh` and `VERSION`:
  a collision at merge time for whichever lands second, not a dependency.
- **`branch:`** was set by hand to the worktree's branch,
  `story/HARNESS-140-lock-path-turned-directory`, which the orchestrator
  created before the title was written; `slug:` is `new-story.sh`'s.

- **`plan.sh`, at PLANNED.** `bash scripts/plan.sh HARNESS-140` answers
  "blocked: depends_on is not DONE — HARNESS-138", and gives no
  `advance-story` or `complete-story` recommendation while that holds. Ask
  it again once #228 has merged and main is merged into this branch.
  `bash scripts/plan.sh conflicts` answers "fewer than two startable
  stories; nothing to compare", and `--pairs` prints no line naming
  HARNESS-140: it is blocked, so it is in no pair, and nothing may run
  beside it on that evidence.

**RED verified by the orchestrator** (2026-12-06). `attest.sh check` answered
`fresh` for all eight of the handoff's commands; nothing was re-run. run-queue
`exit: 1`, 986 passed, 2 failed, both AC-1's ("exactly one line beginning
run-queue:", "no line beginning `run-queue: reclaimed`"); run-lock `exit: 1`,
176 passed, 22 failed, all labelled HARNESS-140 AC-3..AC-6, every
precondition and control green; floors, selftest-needed, grep-count,
shipped-docs, sigpipe and `gates.sh --fast` exit 0. `mutate.sh --check`
clean; no file under `scripts/` or `.claude/hooks/` differs from `fee3e12`.

### GREEN (2026-12-06, feature-developer, ran as Opus 5.5 `claude-opus-5-5`, no override)

**What was built.** `scripts/run-queue.sh`: in `run_queue_link`, after a
failed `ln`, `[ -e "$2" ] && return 1` became `[ -f "$2" ] && return 1`
(line 263, unmoved), and the comment under it now names the three cases
(regular file, directory, nothing). `run_queue_acquire` untouched.
`scripts/run-lock.sh`: `run_lock_link` is now a five-line function (returns
1 on a failed `ln`; 0 unless `<lock>` is a directory; otherwise removes
`<lock>/<tmp's basename>`, silenced, and returns 1); `run_lock_acquire`
gains, right after the first link, `if [ -d "$lock" ]; then rm -f "$tmp";
run_lock_cannot; return 2; fi`, and the two refuse-or-cannot choices test
`[ -f "$lock" ]` instead of `[ -e "$lock" ]`; the header gains one
paragraph ("A DIRECTORY AT THE LOCK PATH"). No message text added or
changed; no existing header sentence reworded; the lines C-3 lists as
pinned by other suites are unchanged.

**For GATES: DV-1 and DV-3, exactly.** Both expressions were checked
against a copy (`sed ... | diff`): each changes exactly one line.

- DV-1 (queue). Line `scripts/run-queue.sh:263`,
  `    [ -f "$2" ] && return 1`. Expression (puts `-e` back):

      bash scripts/mutate.sh scripts/run-queue.sh \
        's@\[ -f "\$2" \] && return 1@[ -e "$2" ] \&\& return 1@' \
        -- bash scripts/selftest.sh run-queue

  Predicted: AC-1's "exactly one line beginning run-queue:" and "no line
  beginning `run-queue: reclaimed`" red; AC-2 and every other case green.

- DV-3 (run lock). Line `scripts/run-lock.sh:75`,
  `  [ -d "$2" ] || return 0`. Expression (a link into a directory counts
  as a take again; the removal and `return 1` below become unreachable):

      bash scripts/mutate.sh scripts/run-lock.sh \
        's@^  \[ -d "\$2" \] || return 0$@  return 0@' \
        -- bash scripts/selftest.sh run-lock

  Predicted: AC-3 (both commands), AC-4 and AC-5's exit, never-runs and
  listing red; controls and every HARNESS-034/091 case green. AC-6
  expected GREEN under DV-3: its `ln` fails, so `run_lock_link`'s
  directory check is never reached and the caller's `[ -d "$lock" ]` check
  (`scripts/run-lock.sh:185`) answers it. GATES records what it measures.

**GREEN verified by the orchestrator** (2026-12-06). `attest.sh check` answered
`fresh`, `exit: 0` for selftest run-queue (988 passed, 0 failed), run-lock
(198 passed, 0 failed), sigpipe, grep-count, lib, floors, shipped-docs, and the
full `gates.sh` (log holds `All required gates passed (0 ran, 7 unconfigured,
0 known).`); nothing was re-run. The GREEN diff touches only
`scripts/run-queue.sh` (one test, `-e` → `-f`, and its comment),
`scripts/run-lock.sh` (`run_lock_link`, the directory check after the first
link, two `-e` → `-f`, a header paragraph) and this story; no test file, floor
or VERSION. `mutate.sh --check` clean.
- GATES (2026-12-06): DV-1 and DV-3 run by the orchestrator and pasted, both held; VERSION 158; full gates run again after the VERSION bump, `fresh`, `exit: 0`, `All required gates passed (0 ran, 7 unconfigured, 0 known).`, log `.claude/state/attest-logs/20261206T010414Z.461.log`.
- GREEN after R-1 (2026-12-06): a no-op, verified by the orchestrator, no feature-developer dispatched. No file under `scripts/` or `.claude/hooks/` differs from `21cc7fb`; `attest.sh check -- bash scripts/selftest.sh run-lock` fresh, exit 0, 208 passed, 0 failed.
- GATES → REVIEW (2026-12-06): self-test after R-1, checked with `attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, answered `fresh`:

      selftest: --changed — 9 of 38 suite(s) selected: doctor floors grep-count lib run-lock run-queue shipped-docs sigpipe worktree
      tree:     feb650046a47f514fd62fb37e18d4512d3345da9
      exit:     0
      duration: 249s
      last:     9 harness suite(s) passed.
      log:      .claude/state/attest-logs/20261206T033937Z.80557.log

  The run before R-1 (tree on `21cc7fb`) also passed, 9 suites, 259 s. Diff review round 2: Ship, no findings.
- REVIEW → DONE (2026-12-06): merged as #229 (`5202d75`), no review comments. CI timings: `gates` job 2m42s, its "Harness self-test" step 2m35s (all 38 suites, 9810 assertions executed, floor 9744), no `timeout-minutes` on the job, so nothing near a limit; `boundaries` 5s. https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47604757277
