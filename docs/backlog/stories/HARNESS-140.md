---
id: HARNESS-140
title: A lock path that is a directory is never taken and never reclaimed
slug: a-lock-path-that-is-a-directory-is-never
epic: 
type: fix
status: todo
phase: PLANNED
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
  regular file: line 263, `[ -e "$2" ] && return 1`, becomes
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
  so at most once per arming): `mkdir` the path, plant the names the arm
  file lists (C-4's rule, `@record` included), and log
  `ln-swap <mkdir status> <path>`. Then run the real `ln` with the
  arguments unchanged, log `ln-rc <its status>`, and exit with that status.
  Any other call goes straight to the real `ln`, unlogged.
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

**DV-3. The run lock's defect put back.** With the directory check removed
from `run_lock_link` (a link into a directory counts as a take again),
the exit status, "the gate command never runs" and the directory listing
of AC-3, AC-4 and AC-5 **must** fail; the controls of AC-3 and AC-4 and
every HARNESS-034 and HARNESS-091 case of the suite must pass. AC-6 is not
predicted: whether it fails depends on where GREEN put the caller's check,
and the result records which. RED cannot run it: the check does not exist
to remove. GREEN's handoff names the line and the `sed` expression.
**Owner: GATES.**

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
