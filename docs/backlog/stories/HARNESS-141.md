---
id: HARNESS-141
title: A lock path that is a directory is never called reclaimable
slug: a-lock-path-that-is-a-directory-is-never
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-141-directory-never-reclaimable
depends_on: [HARNESS-140]      # true ordering: this story edits run_lock_acquire as HARNESS-140 (DONE, merged as #229) leaves it, and adds to the block that story put in run-lock.test.sh
touches: [scripts/run-lock.sh, scripts/run-status.sh, .claude/tests/run-lock.test.sh, .claude/tests/run-queue.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # every gate is unconfigured here; the artifact is judged by the run-lock and run-queue suites of the self-test, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

HARNESS-140 made a lock path that is a directory "not a lock": never taken,
never reclaimed, never removed. Three places still speak of such a directory
as something a run reclaims. The first two were left by that story (its
`## Diff review`, round 1, finding 2; its `## Notes`, "Found on the way"),
and all three are one defect: **a directory at a lock path is still called
reclaimable**, once by the run lock itself and twice by the script that
reports on it.

1. **`scripts/run-lock.sh`, `run_lock_acquire`.** The directory check runs
   once, right after the first failed `ln` (line 185). The next thing the
   function does with the lock is read its pid (line 197). If a live
   holder's lock is replaced by a directory between the two, the read
   finds no pid, and the run goes into step (4) as if it had met an
   unreadable lock: it prints
   `run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).`,
   then `rm`'s own `cannot remove ...: Is a directory`, and only then the
   line that is true, `run-lock: cannot create .claude/state/run.lock; nothing was run.`
   The outcome is already right (exit 2, nothing run, nothing removed).
   Two of the three lines are not.
2. **`scripts/run-status.sh`, the tree's line** (line 86). For a
   `run.lock` that is a directory it prints
   `run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.`
   Since HARNESS-140 the next run is refused with the cannot line and runs
   nothing, for as long as the directory is there.
3. **`scripts/run-status.sh`, the machine queue's line** (line 111). The
   same sentence for the other lock: for a queue lock that is a directory
   it prints `... unreadable lock, no pid recorded; the next run that queues reclaims it (...)`.
   Since HARNESS-138 the next run that queues goes on without the queue and
   says so. This third one was not in the request; it was found while
   reproducing the second, two branches below it, and
   `.claude/tests/run-queue.test.sh` holds one assertion that expects the
   wrong sentence (Contract C-6). `## Notes` records the decision to take
   it here.

**Evidence.** All three were reproduced at PLANNED on 2026-12-06, on main
`736b107` (Git Bash on Windows, GNU coreutils), with the real scripts
copied into a scratch tree. The outputs are in Contract C-8 and each
criterion's *Today* is read from them.

**What does not change.** Exit statuses, what runs, and what is removed:
HARNESS-140 settled those. `run-status.sh` still only reads. No `run-lock:`
or `run-queue:` message text changes; two `run-status:` lines are added
(C-4).

**The gate that judges it.** Every gate in `bash scripts/gates.sh --list`
is `<unconfigured>` in this repository, so `required_gates` stays empty.
The artifact is judged by two suites of the self-test, each under its floor
in `.claude/tests/floors.conf`: `run-lock` (AC-1) and `run-queue`, which
holds every `run-status.sh` case (AC-2, AC-3). CI runs every suite on the
PR. No wiki page constrains this story (`docs/wiki/architecture.md` does
not exist here).

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

Terms, used in every criterion below.

- *The cannot line* is `run-lock: cannot create .claude/state/run.lock; nothing was run.`
- *The directory line* is
  `run-status: idle: .claude/state/run.lock is a directory, not a lock; the next run cannot create its lock and runs nothing until the directory is removed.`
- *The queue's directory line* is
  `run-status: machine queue: cannot be used: the lock path is a directory, not a lock; the next run that queues runs without the queue (<queue lock path>)`
- *The free line* is `run-status: machine queue: free (<queue lock path>)`
  and *the idle line* is `run-status: idle: no harness run holds <root>.`,
  both as shipped.
- *The read shim* is an `awk` on one run's `PATH` (Contract C-3). Armed,
  it replaces the lock with a directory holding a planted file at the
  moment the run first reads the lock's record, then runs the real `awk`
  with the arguments unchanged. It logs what it found and what it did.
- *A planted file* holds one line, `bystander <its own name>`.
  "Byte-identical" means that line and its newline, nothing else.

Every line is compared whole. No criterion waits a fixed time for a race:
the directory appears inside the run's own read, by construction.

- **AC-1 (the run lock: a directory that appears after the check is not
  called reclaimed)** — Given a fixture tree whose `.claude/state/run.lock`
  is a regular file recording a pid that is running, when
  `bash scripts/gates.sh --gate unit` is run there with the armed read shim
  on its `PATH`, so that its `ln` fails on the holder's lock, its directory
  check passes, and the lock path becomes a directory holding a planted
  `bystander` just before the run reads the lock's pid, then the run exits
  2; its stderr holds exactly one line beginning `run-lock:`, and that line
  is the cannot line; it holds no line beginning `run-lock: reclaimed` and
  no line beginning `rm:`; the gate command never runs; and afterwards the
  lock path is a directory holding exactly `bystander`, byte-identical, and
  `.claude/state` holds no entry named `run.lock.*`.
  *Precondition:* the holder's pid is running, and the shim's whole log is
  one read that found a regular file, one swap for a path ending
  `/run.lock` with `mkdir` status 0, and one plant.
  *Today:* exit 2 and the same state afterwards, with three lines where
  there should be one:
  `run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).`,
  then `rm: cannot remove '<lock>': Is a directory`, then the cannot line.
  *Control:* the same tree and holder, the same shim on the run's `PATH`,
  not armed: the run exits 2 with the three refusal lines naming the
  holder's pid, start time and command, no cannot line and no `reclaimed`
  line; the shim's log shows reads of a regular file and no swap; and the
  holder's lock is unchanged, byte for byte. A shim that causes the cannot
  line by itself fails here, and so does a fix that answers "cannot" for a
  held lock. The suite's existing reclaim cases (a dead pid, no pid),
  unedited, are the control for a fix that stops reclaiming.

- **AC-2 (run-status: a `run.lock` that is a directory)** — Given a
  fixture tree whose `.claude/state/run.lock` is a directory holding a
  planted `bystander`, and an empty queue directory, when
  `bash scripts/run-status.sh` is run there, then it exits 0 with nothing
  on stderr and exactly two lines on stdout: the directory line, then the
  free line; and with `--all`, exactly four: those two,
  `run-status: nothing is waiting in the machine queue.`, and the shipped
  closing line about trees on an older release. Afterwards the lock path is
  a directory holding exactly `bystander`, byte-identical.
  *Today:* the first line is
  `run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.`
  *Control:* the existing cases for a `run.lock` that is a regular file
  with no pid, and with a non-numeric pid (`HARNESS-120 C-2`), unedited,
  still print that shipped line. It stays true for them: an empty regular
  file is reclaimed by the next run (C-8). A fix that changes the sentence
  for every lock without a pid fails there.

- **AC-3 (run-status: a queue lock that is a directory)** — Given a
  fixture tree with no `run.lock`, and a queue directory whose
  `run-queue.lock` is a directory holding a planted `bystander`, when
  `bash scripts/run-status.sh` is run there, then it exits 0 with nothing
  on stderr and exactly two lines on stdout: the idle line, then the
  queue's directory line naming that path; and with `--all`, exactly four,
  as in AC-2. Afterwards the queue lock path is a directory holding
  exactly `bystander`, byte-identical, and the queue directory holds
  nothing else. The same second line is printed when the tree's first line
  is `running`: the one existing case that asks while a run works beside a
  queue lock that became a directory (`HARNESS-121 AC-4 (c)`) reads the
  queue's directory line there.
  *Today:* the second line is
  `run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (<queue lock path>)`.
  *Control:* the existing cases for a queue lock that is a regular file
  with no pid, and with a non-numeric pid (`HARNESS-120 C-2`), unedited,
  still print that shipped line.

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

**Writes:** `scripts/run-lock.sh`, `scripts/run-status.sh`, `.claude/tests/run-lock.test.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are not amendable this
way. Every line number is main `736b107`'s (2026-12-06); RED reads them
again when it begins and goes by function and case names where they moved.

**C-1. Who writes which, and in what order.** Every path above classifies
as `harness`, so the lock permits each in every phase; the split is by
role.

1. RED, `test-developer`: the read shim and the AC-1 block in
   `.claude/tests/run-lock.test.sh` (C-3, C-5); the AC-2 and AC-3 block and
   the one corrected assertion in `.claude/tests/run-queue.test.sh` (C-5,
   C-6); both floors (C-7); DV-3. AC-1, AC-2 and AC-3 are **watched to
   fail** as their *Today* lines say, and the output goes in the handoff.
   AC-1's control passes on arrival; DV-3 earns it.
2. GREEN, `feature-developer`: `run_lock_acquire` and the header of
   `scripts/run-lock.sh` (C-2); the two branches, the two lines and the
   header of `scripts/run-status.sh` (C-4).
3. GATES: `VERSION` (C-10), DV-1 and DV-2.

**Not written:** `scripts/run-queue.sh`, `scripts/gates.sh`,
`scripts/selftest.sh`, `.claude/hooks/gate-reminder.sh`,
`.claude/tests/_lib.sh`, `CLAUDE.md`, `.claude/harness/procedure.md`,
anything under `docs/wiki/`. If the work cannot be done without one of
those, that is a finding to report, not a file to edit.

**C-2. `run_lock_acquire <root> <command>`** (`scripts/run-lock.sh`, lines
161-219). Signature, return values and every message text unchanged.

- **Where the window is, on this tree.** Line 182 is the first
  `run_lock_link`. Line 185 is the only directory check,
  `if [ -d "$lock" ]; then rm -f "$tmp"; run_lock_cannot; return 2; fi`.
  Line 189, `[ ! -e "$lock" ]`, sends an absent lock to the retry. Line 197
  is the pid read, `pid="$(run_lock_field "$lock" pid)"`. Lines 185 and
  189 are shell builtins. **The first command the function runs after the
  failed `ln` is the `awk` inside `run_lock_field`** (line 66:
  `awk -v k="$2" '...' "$1" 2>/dev/null`, the lock path its last
  argument). `awk` on a directory prints nothing on stdout, so the pid
  reads as empty; line 201's live test is skipped; step (4) starts at line
  207, prints the unreadable-lock line (212), runs `rm -f "$lock"` (214),
  which fails on a directory and says so, links again (215, into the
  directory: `run_lock_link` removes its one name and returns 1), and
  line 217 prints the cannot line.
- **The change: the directory check is repeated at the top of step (4)**,
  after line 207's comment and before either `reclaimed` line is chosen:
  when `<lock>` is a directory there, remove `<tmp>`, call
  `run_lock_cannot` once, return 2. The same statement as line 185. It
  prints no `reclaimed` line and runs no `rm` on the lock. Tried on a copy
  at PLANNED: C-8.
- **Line 185 stays.** It answers a directory that is there at the `ln`
  (HARNESS-140 AC-3, AC-6); the new check answers one that arrives after
  it. Neither replaces the other.
- **What window remains, exactly.** From the new check to line 214's
  `rm -f "$lock"`. In the unreadable branch one `printf` runs between
  them; in the stale branch (a regular file whose pid is not running was
  read at line 197) the command read of line 209, a second `awk`, and one
  `printf`. A directory that replaces the lock inside that span is met
  first by `rm`: the run prints the `reclaimed` line it had already chosen,
  then `rm: cannot remove '<lock>': Is a directory`, then the cannot line.
  Still exit 2, nothing run, nothing removed, no record left. Measured at
  PLANNED on the fixed copy (C-8). **It is recorded here and stays open**;
  no criterion covers it and no test is owed.
- **Why `ln` cannot close it.** `ln` (no `-f`) gives exactly one atomic
  guarantee: the name is created only if nothing is there. That is what
  makes a *take* safe. A *reclaim* is a different act: decide that what is
  at the path is a dead run's regular file, then remove it. The deciding
  (`[ -d ]`, the `awk` read, `kill -0`) and the removing (`rm`) are
  separate commands, and bash and coreutils have no one command that tests
  what a path is and removes it in the same step. So some span between the
  last test and the `rm` always exists; repeating the test moves its start
  later and cannot end it. What keeps the outcome safe inside the span is
  not the check but two things HARNESS-140 fixed: `rm -f` without `-r`
  never removes a directory, and `run_lock_link` never counts a link made
  into one. This is the run lock's twin of HARNESS-140 C-2's "what is not
  closed" for the queue.
- **Not done here.** `rm -f "$lock"` at line 214 is not silenced and not
  moved above the messages (Out of scope says why it was considered). The
  command read of line 209 is not hoisted above the new check.
- **Callers**, grepped on `736b107` (`grep -rn run_lock_acquire scripts .claude CLAUDE.md .github docs/wiki`):
  `scripts/gates.sh:310` and `scripts/selftest.sh:629`, both
  `run_lock_acquire ... || exit 2`. Neither changes. `run_lock_field` is
  also called by `run_lock_refuse` (lines 83-85), `run_lock_release` (227)
  and `.claude/hooks/gate-reminder.sh` (88, 90, 93, behind `[ -f "$lock" ]`);
  it is not edited.
- **Lines other suites pin stay exactly as they are:**
  `run_lock_alive() { kill -0 "$1" 2>/dev/null; }` on one line
  (`run-lock.test.sh:827`); `run_lock_full() {` and `run_lock_queues() {`
  each alone on a line, and `  run_lock_queues "$2" || return 0`
  (`run-queue.test.sh:1352-1355`, `1425`). All four are matched by text
  with `grep -cxF`, not by line number, so lines may move.
- **The header.** The paragraph "A DIRECTORY AT THE LOCK PATH
  (HARNESS-140)" (lines 21-24) gains two or three lines saying that the
  check is made twice, and that a directory arriving after the second is
  still never removed but is announced by a `reclaimed` line and `rm`'s
  error before the cannot line. Existing sentences are not reworded.

**C-3. The read shim** (`.claude/tests/run-lock.test.sh`). An `awk` shim
in a directory **of its own** under `$W`, with its own arm directory and
its own log. It is not put in `$RLS`, HARNESS-140's `ln` shim directory:
`$RLS` is on the `PATH` of every HARNESS-140 case, a run that proceeds
reads its lock through `awk` when it releases, and those cases compare the
`ln` shim's log whole. The real `awk`, `rm`, `mkdir` and `mv` are resolved
with `command -v` before the directory is on any `PATH`. It reaches a run
as `run <tree> env PATH="<shim dir>:$PATH" ...`, as `$RLS` does. The `ln`
that run uses is the real one.

- For a call whose **last argument ends `/run.lock`**: log
  `read file`, `read directory`, `read other` or `read absent`, by what
  that path is before anything is done. Then, **only if it is a regular
  file** and the arm file can be claimed (a `mv`, so at most once per
  arming): remove the path, `mkdir` it, log
  `awk-swap <mkdir status> <path>`, plant each name the arm file lists
  (one per line, each file holding `bystander <name>` and a newline),
  logging `plant <name>` for each. Then `exec` the real `awk` with the
  arguments unchanged. Any other call goes straight to the real `awk`,
  unlogged: `gates.sh` runs `awk` many times before it reaches the lock.
- *Why "only if a regular file".* It makes the swap the event AC-1 names
  (a lock that was there is replaced), and it means an unarmed or spent
  shim changes nothing.
- *Why the first read is the right moment.* `gates.sh --gate unit` in a
  fixture tree does not reach step (1)'s read: that needs
  `HARNESS_RUN_LOCK` to equal the fixture's own lock path. So the first
  call the shim logs is line 197's. The precondition compares the whole
  log, which is what shows it.
- **Expected logs**, from the PLANNED driver (C-8); RED confirms them
  under `gates.sh`. Armed, today and fixed alike:
  `read file | awk-swap 0 <lock> | plant bystander`. Unarmed, live holder:
  four `read file` (the pid read, then `run_lock_refuse`'s three).
- Helpers the block already has are reused, not copied: `plant`,
  `LIVE1`, `PLANT_STARTED`, `is_alive`, `assert_refused`, `lock_snapshot`,
  `count_line`, `count_re` (both take TEXT, not a file name), `CANNOT`,
  `UNREADABLE`, `dir_kind`, `dir_list`, `bytes`, `records`, `present`,
  `LOCKDIR`, `LOCKA`.

**C-4. `scripts/run-status.sh`.** Two branches and two lines are added.
No existing line's text changes.

- **The tree** (lines 81-103). When `$LOCK` is a directory, the tree's
  line is the directory line of the criteria, verbatim, with no argument:

      run-status: idle: .claude/state/run.lock is a directory, not a lock; the next run cannot create its lock and runs nothing until the directory is removed.

  It is decided before the pid is read: a directory is not asked for a
  pid, and the marker `run.queued` is not consulted for it. Today the
  directory falls to line 85's `[ -z "$P" ]` and prints line 86.
- **The state word stays `idle`.** `.claude/harness/procedure.md:416`
  reads a later `idle` as "the run has exited", and nothing running is
  recorded at that path. The rest of the line says a run cannot start.
  A fourth state word is Out of scope.
- **The machine queue** (lines 106-117). When `$QLOCK` is a directory,
  the queue's line is, with the queue lock's path as its one argument:

      run-status: machine queue: cannot be used: the lock path is a directory, not a lock; the next run that queues runs without the queue (<QLOCK>)

  Decided after "cannot be located" and "free" and before the no-pid
  test: today the directory falls to line 110's `[ -z "$QPID" ]` and
  prints line 111. It does not depend on the tree's line (AC-3's
  `running` case).
- **`--all`** (lines 119-152) is not edited. With either path a directory
  it prints the two lines above it unchanged and then what it prints
  today: `QALIVE` is empty for a directory queue lock, and rule 5's
  `[ -f ... ]` already rejects a directory `run.lock`.
- **Only a directory.** A regular file with no pid, or a non-numeric one,
  keeps lines 86 and 111, which are true for it (C-8). A FIFO, a device
  or a symlink at either path is not looked at (Out of scope); `[ -d ]`
  follows a symlink, and that is accepted.
- **Reads only**, as the header says: no write, no removal, exit 0,
  everything on stdout.
- **The header.** The `idle` entry of the state list (lines 18-19) gains
  the directory case and what the next run does with it; one sentence is
  added for the queue line. Existing sentences are not reworded.
- **Callers.** Nothing parses these lines: `grep -rn 'next run reclaims\|reclaims it' .`
  outside `docs/backlog/` finds only `scripts/run-status.sh` (19, 86, 88,
  111, 116), `scripts/run-lock.sh:30`'s comment and
  `.claude/tests/run-queue.test.sh` (1632, 1633, 1642, 1643). The
  commands and agents that name `run-status.sh` (`procedure.md`,
  `advance-story.md`, `complete-story.md`, `feature-developer.md`,
  `lead-po.md`, `CLAUDE.md`) tell a reader to run it and read the answer.

**C-5. The new blocks.** One `describe` per criterion, and one for AC-1's
control.

- `run-lock.test.sh`: after "HARNESS-140  the block leaves no lock of
  either kind behind" (line 800) and before "AC-7  state and suite
  hygiene" (line 806), labelled `HARNESS-141 AC-1` and
  `HARNESS-141 AC-1 control`. Each case removes what it made (`rm -rf`
  for the directory: the suite's `reset` uses `rm -f`), and the block ends
  with one assertion that the fixture holds no lock of either kind.
  "Exactly one line beginning `run-lock:`, and it is the cannot line" is
  two assertions in the shape of `HARNESS-140 R-1`'s (lines 789-791).
- `run-queue.test.sh`: at the end, after HARNESS-140's block and before
  `summary`, labelled `HARNESS-141 AC-2` and `HARNESS-141 AC-3`, built
  with the HARNESS-120 helpers (`new_case`, `rs_ask`, `rs_expect`,
  `s_idle`, `s_free`, `S_NONE`, `S_PRED`, `h140_bytes`). The two new lines
  join "C-2's lines" (line 1630) as `S_LOCKDIR` and `s_qdir <path>`.
  No run is in flight in either case, so each makes its directory with a
  plain `mkdir` after `new_case` (which removes `$Q` and every tree's
  `run.lock*` with `rm -rf`, so nothing needs its own cleanup). The text
  `rm -f "$QL"; mkdir "$QL"` must not appear: `HARNESS-138 AC-4` counts it.
  No shim, no `lock_to_dir`, no fixed sleep.
- "Holds exactly" is `ls -A` joined on one line and compared as a string;
  "byte-identical" is `cmp`, through `bytes` / `h140_bytes`.

**C-6. The one existing assertion that changes**
(`.claude/tests/run-queue.test.sh`, lines 2392-2393, in
"HARNESS-121 AC-4 (c)"). It asks `run-status.sh` in tree B while B works
beside a queue lock that `lock_to_dir waiter` made a directory, and
expects `$(s_unread "$QL")` as line 2: today's wrong sentence, pinned.
RED changes its expected second line to the queue's directory line and
its label to say so, and nothing else in the case; line 2395's `--all`
assertion reads `$W6L2` out and follows by itself. It is red in RED and
green after GREEN, so it is watched to fail like a new test. Callers of
`s_unread`, grepped: lines 1815 and 1816 (regular files; AC-3's control,
unedited) and 2393. `S_NOPID`: lines 1763 and 1765 (AC-2's control,
unedited). No other existing case of either suite is edited, skipped or
loosened.

**C-7. The floors.** `run-lock` (208 on this tree) and `run-queue` (988)
in `.claude/tests/floors.conf` (lines 67-68, each with a dated paragraph
in the history below) and their rows in the hand-copied table in
`.claude/tests/floors.test.sh` (lines 169-170) rise to the new executed
counts: the floor on main when RED begins plus this story's new
assertions. C-6's change adds none. In RED each suite sits below its new
floor by the assertions that are red; the handoff lists them. No other
floor moves.

**C-8. Baselines** (PLANNED, 2026-12-06, main `736b107`, Git Bash on
Windows; the real `scripts/run-lock.sh`, `run-queue.sh` and
`run-status.sh` copied into a scratch tree; `run_lock_acquire` called
from a driver that sources the file, `HARNESS_RUN_QUEUE=off`; the shim of
C-3 on `PATH`). Each is what a *Today* line must show. RED's failures
come from the fixtures, not from these.

- AC-1's, a live holder's lock, shim armed:

      run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).
      rm: cannot remove '<root>/.claude/state/run.lock': Is a directory
      run-lock: cannot create .claude/state/run.lock; nothing was run.
      acquire rc=2 held=0
      log: read file | awk-swap 0 <root>/.claude/state/run.lock | plant bystander
      .claude/state: run.lock      run.lock/: bystander

- AC-1's control, the same, shim not armed:

      run-lock: refusing to start scripts/gates.sh --gate unit: another harness run holds this worktree's lock.
      run-lock:   pid <holder>, started 2026-12-06T00:00:00Z: scripts/selftest.sh
      run-lock: wait for it to finish. If pid <holder> is not that run, delete .claude/state/run.lock and run again.
      acquire rc=2 held=0
      log: read file | read file | read file | read file

- C-2's change, on a copy (one line inserted after line 207, the text of
  line 185), the armed run again:

      run-lock: cannot create .claude/state/run.lock; nothing was run.
      acquire rc=2 held=0
      log: read file | awk-swap 0 <root>/.claude/state/run.lock | plant bystander
      .claude/state: run.lock      run.lock/: bystander

- The window that remains, on that same fixed copy: a lock recording a
  dead pid, and a shim that swaps at the **second** read (line 209's):

      run-lock: reclaimed a stale lock from pid <dead> (); that process is no longer running.
      rm: cannot remove '<root>/.claude/state/run.lock': Is a directory
      run-lock: cannot create .claude/state/run.lock; nothing was run.
      acquire rc=2 held=0

- AC-2's, `run.lock` a directory, and what the next run then does:

      run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.
      run-status: machine queue: free (<queue dir>/run-queue.lock)

      run-lock: cannot create .claude/state/run.lock; nothing was run.
      acquire rc=2 held=0

- AC-2's control, `run.lock` an empty regular file: the same first line,
  and the next run does reclaim it:

      run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).
      acquire rc=0 held=1

- AC-3's, `run-queue.lock` a directory, and what the next full
  `scripts/gates.sh` take then does:

      run-status: idle: no harness run holds <root>.
      run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (<queue dir>/run-queue.lock)

      run-queue: cannot use <queue dir>; scripts/gates.sh runs without the machine-wide queue.
      acquire rc=0 held=1

- Not measured: BSD or macOS `awk`, `rm` and `ln`.

**C-9. Oracle partition.** All three criteria are **mechanical**: pin
them exactly, whole lines, exact counts, exact listings. **Settled, read
out, not derived:** the cannot line (`CANNOT`); the unreadable-lock line
(`UNREADABLE`); the three refusal lines (`assert_refused`); exit 2 for a
refused run and exit 0 for `run-status.sh`; the two new `run-status:`
lines, whose wording is C-4's and is not RED's or GREEN's to improve; the
shipped lines `S_NOPID`, `s_unread`, `s_idle`, `s_free`, `S_NONE`,
`S_PRED`. Nothing is oracle-free and no criterion names a threshold.
**Test-only dependencies:** none.

**C-10. `VERSION`.** The next release number, at GATES. 158 is on main,
so 159, unless HARNESS-139 (in flight in another worktree, and also
writing `VERSION`, `floors.conf` and `floors.test.sh`) has merged first:
whichever merges second takes the number after the first's and merges
main into its branch before its last gate run.

**C-11. Line-number pins.** `.claude/tests/sigpipe.test.sh` pins line
numbers (its `DISCARDED` list, lines 577-588) in `scripts/check-boundaries.sh`,
`scripts/ci-local.sh`, `scripts/doctor.sh`, `scripts/gates.sh` and
`scripts/refresh-harness.sh`. **None is in `scripts/run-lock.sh` or
`scripts/run-status.sh`**, so lines in those two may move. The story
writes none of the five pinned files, which is one more reason `gates.sh`
is on the "not written" list. What it may not change in `run-lock.sh` is
the four text-pinned lines of C-2.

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

The budget is `rules.md`, "Mutation work per story". There are two central
claims because the defect is fixed in two scripts judged by two suites:
one "defect put back" for each (DV-1, DV-2). One new case passes on
arrival against code that already exists, AC-1's control, and DV-3 earns
it. Nothing is added beyond that. Each runs through `scripts/mutate.sh`
against the one suite that holds its assertions:
`bash scripts/selftest.sh run-lock` for DV-1 and DV-3,
`bash scripts/selftest.sh run-queue` for DV-2. The story changes no rule
over the tree, so it owes no separate real-line probe; all three mutate a
real line of a shipped script.

**DV-1. The run lock's defect put back.** With the directory check that
C-2 adds at the top of step (4) removed, and line 185's left in place,
AC-1's "exactly one line beginning `run-lock:`", "no line beginning
`run-lock: reclaimed`" and "no line beginning `rm:`" **must** fail; AC-1's
control, every HARNESS-140 case and every HARNESS-034 and HARNESS-091
case of the suite must pass. The new check has the same text as line 185,
so the `sed` expression is addressed to the new line alone; GREEN's
handoff names the line and the expression. RED cannot run it: the check
does not exist to remove.
**Owner: GATES.**

*Result (GATES, 2026-12-06, orchestrator, Windows host, local).* Held: the new step-(4) check made false (line 213; line 190 left in place), exactly AC-1's four stderr assertions red (the three this entry names, and "it is the cannot line, whole"), 226 passed; AC-1's control and every HARNESS-140, HARNESS-034 and HARNESS-091 case green. File restored and verified.

    === mutate: scripts/run-lock.sh (1 line(s) changed by /^  # (4) Stale or unreadable: reclaim, and try exactly once more\.$/{n;s/^  if \[ -d "\$lock" \]; then/  if false; then/;}) ===
      213 -   if [ -d "$lock" ]; then rm -f "$tmp"; run_lock_cannot; return 2; fi
      213 +   if false; then rm -f "$tmp"; run_lock_cannot; return 2; fi
    === mutate: running bash scripts/selftest.sh run-lock ===
        FAIL HARNESS-141 AC-1: exactly one line beginning run-lock: in all
        FAIL HARNESS-141 AC-1: and it is the cannot line, whole
        FAIL HARNESS-141 AC-1: no line beginning `run-lock: reclaimed` (a directory is not an unreadable lock)
        FAIL HARNESS-141 AC-1: no line beginning rm: (nothing tries to remove the directory)
    run-lock: 226 passed, 4 failed
    FAIL run-lock  did 226 units of work, below the floor of 230 in .claude/tests/floors.conf
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261206T064958Z.273940.bak) ===

**DV-2. run-status's defect put back.** With both directory tests that
C-4 adds to `scripts/run-status.sh` made false (one `sed` expression that
changes exactly those two lines; GREEN's handoff names it), the first
stdout line of AC-2, the second stdout line of AC-3, and the corrected
assertion of C-6 **must** fail, each showing the shipped `records no pid`
or `unreadable lock` sentence in its place; the HARNESS-120 C-2 cases for
a regular file with no pid must pass. RED cannot run it: the branches do
not exist to remove.
**Owner: GATES.**

*Result (GATES, 2026-12-06, orchestrator, Windows host, local).* Held: both directory tests made false by one expression (lines 88 and 117), exactly five red, 1016 passed: AC-2 line 1 (with and without `--all`) showing the shipped `records no pid; the next run reclaims it.`, AC-3 line 2 (both) showing the shipped `unreadable lock, no pid recorded; the next run that queues reclaims it`, and C-6's corrected HARNESS-121 AC-4 (c); the HARNESS-120 C-2 regular-file cases green. File restored and verified.

    === mutate: scripts/run-status.sh (2 line(s) changed by s/^elif \[ -d "\$Q\{0,1\}LOCK" \]; then$/elif false; then/) ===
      88 - elif [ -d "$LOCK" ]; then
      88 + elif false; then
      117 - elif [ -d "$QLOCK" ]; then
      117 + elif false; then
    === mutate: running bash scripts/selftest.sh run-queue ===
        FAIL HARNESS-121 AC-4 (c): precondition: the no-argument answer in B is running for B's pid, then the queue's directory line (HARNESS-141 AC-3)
             actual:   run-status: running: pid 300864, started 2026-12-06T06:54:04Z: scripts/gates.sh|run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (/t
        FAIL HARNESS-141 AC-2 a run.lock that is a directory: stdout line 1
             actual:   run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.
        FAIL HARNESS-141 AC-2 --all, a run.lock that is a directory: stdout line 1
             actual:   run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.
        FAIL HARNESS-141 AC-3 a queue lock that is a directory: stdout line 2
             actual:   run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (/tmp/tmp.azGjzAr6Pl/q/run-queue.lock)
        FAIL HARNESS-141 AC-3 --all, a queue lock that is a directory: stdout line 2
             actual:   run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (/tmp/tmp.azGjzAr6Pl/q/run-queue.lock)
    run-queue: 1016 passed, 5 failed
    FAIL run-queue  did 1016 units of work, below the floor of 1021 in .claude/tests/floors.conf
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-status.sh.20261206T065032Z.276882.bak) ===

**DV-3. The control, earned.** AC-1's control passes on arrival: the
refusal of a held lock is HARNESS-034's and is shipped. With
`run_lock_alive` made to answer "not running" for every pid (line 62,
`kill -0 "$1" 2>/dev/null` made `false`), the control's three refusal
lines and its "the holder's lock is unchanged" **must** fail. Other cases
that refuse go red with it, and the `grep -cxF` pin of that line does too;
the result says which reds are the control's. The line exists when RED
begins, so RED runs it, once its last edit to the suite is in. AC-1's own
assertions are red in that run with or without the mutation.
**Owner: RED.** The result is pasted here, not only in the handoff.

*Result (RED, 2026-12-06, `test-developer`, Windows host, local).* Run once
the suite's last edit was in (`run-lock.test.sh` is identical to the tree
of the final attested run, `e1adffc5`). The expression changes exactly one
line, line 62, and nothing else; `mutate.sh` restored the file and verified
it with `cmp`; `bash scripts/mutate.sh --check` afterwards printed
`mutate: no stranded mutation; nothing of a previous run is in the tree.`

    $ bash scripts/mutate.sh scripts/run-lock.sh 's/^run_lock_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_lock_alive() { false; }/' -- bash scripts/selftest.sh run-lock
    === mutate: scripts/run-lock.sh (1 line(s) changed by s/^run_lock_alive() { kill -0 "\$1" 2>\/dev\/null; }$/run_lock_alive() { false; }/) ===
      62 - run_lock_alive() { kill -0 "$1" 2>/dev/null; }
      62 + run_lock_alive() { false; }
    [... 40 FAILs in the HARNESS-034 refusal cases (AC-1 x2, AC-3 control, AC-6) elided ...]
      HARNESS-141 AC-1  the run lock: a directory that appears after the check is not called reclaimed
        FAIL HARNESS-141 AC-1: exactly one line beginning run-lock: in all
             expected: 1
             actual:   2
        FAIL HARNESS-141 AC-1: and it is the cannot line, whole
             expected: run-lock: cannot create .claude/state/run.lock; nothing was run.
             actual:   run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).
             run-lock: cannot create .claude/state/run.lock; nothing was run.
        FAIL HARNESS-141 AC-1: no line beginning `run-lock: reclaimed` (a directory is not an unreadable lock)
             expected: 0
             actual:   1
        FAIL HARNESS-141 AC-1: no line beginning rm: (nothing tries to remove the directory)
             expected: 0
             actual:   1

      HARNESS-141 AC-1 control  the same shim on the run's PATH, not armed: a live holder's lock is refused, unchanged
        FAIL HARNESS-141 AC-1 control: the read shim's log shows four reads of a regular file and no swap (the pid read, then the refusal's three)
             expected: read file | read file | read file | read file
             actual:   read file | read file | read file
        FAIL HARNESS-141 AC-1 control: exits 2
             expected: 2
             actual:   0
        FAIL HARNESS-141 AC-1 control: refusal line 1 names this run (scripts/gates.sh --gate unit)
             expected: 1
             actual:   0
        FAIL HARNESS-141 AC-1 control: refusal line 2 names the holder (pid 168242, scripts/selftest.sh ghost)
             expected: 1
             actual:   0
        FAIL HARNESS-141 AC-1 control: refusal line 3 gives the remedy for pid 168242
             expected: 1
             actual:   0
        FAIL HARNESS-141 AC-1 control: no line beginning `run-lock: reclaimed`
             expected: 0
             actual:   1
        FAIL HARNESS-141 AC-1 control: the gate command never runs
             expected: absent
             actual:   present
        FAIL HARNESS-141 AC-1 control: the holder's lock is byte-identical afterwards
             expected: pid	168242
             started	2026-01-02T03:04:05Z
             command	scripts/selftest.sh ghost
             x
             actual:   absent

      HARNESS-141  the block leaves no lock of either kind behind

      AC-7  state and suite hygiene, in this repository
        FAIL scripts/run-lock.sh defines run_lock_alive on exactly the one line DV-1 mutates
             expected: 1
             actual:   0

    run-lock: 177 passed, 53 failed
    FAIL run-lock  did 177 units of work, below the floor of 230 in .claude/tests/floors.conf
    1 of 1 harness suite(s) FAILED.

    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_run-lock.sh.20261206T051816Z.168149.bak) ===
      62: run_lock_alive() { kill -0 "$1" 2>/dev/null; }

Which reds are whose (53 in all; 230 executed, as unmutated):

- **The control's, 8 of its 10** - the mutation's, and the point of the
  run: the log (three reads: pid, command, the release's own read - the
  run reclaimed and took), exit 2 (actual 0), all three refusal lines, no
  `reclaimed` line (one printed), the gate never runs (it ran), the
  holder's lock byte-identical (removed). The two that stay green are
  correct to: the `alive` precondition reads `kill -0` through the suite's
  own `is_alive`, not `run_lock_alive`; and "no cannot line" is true of a
  reclaim as well as of a refusal.
- **AC-1's own 4** - not the mutation's: red with or without it (the
  unmutated runs show the same four). The armed case reads no pid, so
  `run_lock_alive` is never consulted there.
- **The AC-7 text pin, 1** - the mutation's: `grep -cxF` of line 62 (C-2,
  C-11) finds 0.
- **40 in the HARNESS-034 cases** - the mutation's: every case that expects
  a live holder to be refused (AC-1's two holders, AC-3's control, AC-6's
  wrong-pid marker and its nested pass-through, AC-6's control).
  Every HARNESS-140 case stays green.

The full output is `C:\Users\ryanc\AppData\Local\Temp\claude\s\617519010405\scratchpad\dv3.txt`
(scratch, not kept); the 40 elided lines are the HARNESS-034 FAILs listed
above.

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

Planned by `bash scripts/plan.sh write HARNESS-141` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-06; no override reported.
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-06; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-06; no override reported.
- GATES: no dispatch; DV-1 and DV-2 run, VERSION bumped and the full gates run by the orchestrator (Opus 5.5, `claude-opus-5-5`), 2026-12-06.
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-06; no override reported.
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **Closing the window that remains** (C-2). Not attempted, by a second
  repeat of the check or otherwise. Two shapes were looked at and left:
  printing the `reclaimed` line only after `rm` has succeeded, and
  silencing `rm`'s stderr. Together they would leave nothing to see in
  that window, but they change when a message is printed relative to the
  act it reports and hide an error `rm` prints for other reasons too
  (a lock the user cannot remove). That is a different change from
  "repeat the check", and it is put to the user in the planning report.
- **Exit statuses, what runs, what is removed.** HARNESS-140's, unchanged.
  This story changes which lines are printed.
- **Any `run-lock:` or `run-queue:` message text**, and `run_lock_link`,
  `run_lock_field`, `run_lock_refuse`, `run_lock_cannot`,
  `run_lock_release`, `run_lock_join`, `run_lock_full`, `run_lock_queues`.
  Not edited.
- **`scripts/run-queue.sh`.** Not one line. The queue's own recorded
  window (HARNESS-140 C-2: a queue lock that is a regular file at
  `run_queue_link`'s check and a directory by the time
  `run_queue_acquire` reads it) stays as recorded. Nothing found at
  PLANNED gives a reason to take it here, and it sits in a different
  function with a different rule (the queue never refuses).
- **A fourth state word for `run-status.sh`** (`blocked`, or the like).
  The tree's line stays `idle:` (C-4). `procedure.md` and the commands
  that tell an agent how to read `idle` are not edited.
- **Any other `run-status:` line**, including the two `left over from pid`
  / `stale lock from pid` lines, which are true as shipped, and `--all`'s
  five rules.
- **A lock path that is something else**: a FIFO, a device, a symlink.
  No criterion, in either script.
- **BSD or macOS `ln`, `awk`, `rm`.** Not verified by this story.
- **`.claude/hooks/gate-reminder.sh`.** It already requires
  `[ -f "$lock" ]` before reading and treats anything else as "no run in
  flight". Not edited.
- **`scripts/gates.sh`, `scripts/selftest.sh`, `.claude/tests/_lib.sh`,
  `CLAUDE.md`, `.claude/harness/procedure.md`, the wiki.** Not written.
- **Every existing case of both suites** except the one assertion of
  C-6. None is edited, removed, skipped or loosened. HARNESS-140's `ln`
  shim, `rls_reset`, `reset` and `lock_to_dir` are not edited.
- **A test for the window that remains.** It is recorded, not pinned: a
  test would freeze three lines the story calls wrong.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Level: integration, every case. Each drives the real shipped script in a
fixture tree (`run-lock.test.sh`'s `make_project_fixture` copy; the
`run-queue.test.sh` trees `B` and queue directory `$Q`) and compares what it
prints and what it leaves on disk. Nothing is cheaper and still falsifies a
criterion: every criterion is about whole lines a script prints and the
state it leaves. All mechanical (C-9): whole-line compares, exact counts by
prefix, exact `ls -A` listings, `cmp` for planted files. No fixed waits.

| Block (suite) | Assertions | Covers | Today |
|---|---|---|---|
| `HARNESS-141 AC-1` (`run-lock`) | 11: holder alive; the read shim's whole log `read file \| awk-swap 0 <lock> \| plant bystander`; exit 2; exactly one `^run-lock:` line; it is the cannot line, whole; no `^run-lock: reclaimed`; no `^rm:`; gate never runs; lock path a directory holding exactly `bystander`; `bystander` byte-identical; no `run.lock.*` | AC-1 | 4 red: one-`run-lock:`-line (2), cannot-line-whole, no-reclaimed (1), no-`rm:` (1) |
| `HARNESS-141 AC-1 control` (`run-lock`) | 10: holder alive; log `read file` x4 and no swap; exit 2; the three refusal lines (`assert_refused`); no cannot line; no `reclaimed`; gate never runs; holder's lock byte-identical | AC-1's control | green on arrival; earned by DV-3 |
| `HARNESS-141` block-end (`run-lock`) | 1: no lock of either kind left | hygiene (C-5) | green |
| `HARNESS-141 AC-2` (`run-queue`) | 16: `rs_expect` no-arg (6: bound, exit 0, empty stderr, 2 lines, line 1 the directory line, line 2 the free line) and `--all` (8: same, 4 lines, + `S_NONE`, `S_PRED`); directory holds exactly `bystander`; byte-identical | AC-2 | 2 red: stdout line 1, no-arg and `--all` |
| `HARNESS-141 AC-3` (`run-queue`) | 17: `rs_expect` no-arg (6: idle line, queue's directory line) and `--all` (8); queue lock directory holds exactly `bystander`; byte-identical; queue directory holds only `run-queue.lock` | AC-3 | 2 red: stdout line 2, no-arg and `--all` |
| `HARNESS-121 AC-4 (c)` corrected precondition (`run-queue`, C-6) | 1, edited: line 2 of the no-arg answer while B runs beside a directory queue lock is `s_qdir "$QL"` (was `s_unread`) | AC-3's `running` half | red; the `--all` assertion after it reads `$W6L2` out and stays green |

Controls not written here, unedited, as the criteria name them: AC-2's are
`HARNESS-120 C-2 a run.lock with no pid` / `with a non-numeric pid`
(`S_NOPID`); AC-3's are `HARNESS-120 C-2 queue lock with no pid` /
`with a non-numeric pid` (`s_unread`); AC-1's "fix that stops reclaiming"
control is the suite's existing AC-3 reclaim cases (dead pid, no pid,
non-numeric pid). The window that remains (C-2) is not tested (Out of scope).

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
`claude-opus-5-5`, no override given to me), 2026-12-06. Work hash of the
tree after RED: `e1adffc5`; base commit `1eee910`. No Contract block was
amended.

**Commands** (each attested on the final tree; `attest.sh check` prints
`fresh` for all eight):

| Command | `last:` | exit | log |
|---|---|---|---|
| `bash scripts/attest.sh -- bash scripts/selftest.sh run-lock` | `1 of 1 harness suite(s) FAILED.` | 1 | `.claude/state/attest-logs/20261206T052403Z.189780.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh run-queue` | `1 of 1 harness suite(s) FAILED.` | 1 | `.claude/state/attest-logs/20261206T051933Z.172070.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh floors` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T052459Z.193061.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh grep-count` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T052504Z.193439.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh shipped-docs` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T052608Z.197018.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh sigpipe` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T052617Z.197836.log` |
| `bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed` | `1 harness suite(s) passed.` | 0 | `.claude/state/attest-logs/20261206T052822Z.207115.log` |
| `bash scripts/attest.sh -- bash scripts/gates.sh --fast` | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | 0 | `.claude/state/attest-logs/20261206T052820Z.206969.log` |

`selftest-needed.sh --suites` for this diff selects floors, grep-count,
run-lock, run-queue, shipped-docs, sigpipe; all six ran, plus
selftest-needed. `gates.sh --fast` has no gate to run (every gate
unconfigured here), so it says nothing about the tests' shape; the suites
are the judges, and none failed on a timeout or a config error. Durations,
local Windows host: run-queue 265 s, run-lock 55 s. No timeouts were
added or changed: the new cases reuse the suites' existing bounds
(`rs_ask`'s 20 s, `run`'s none - each run-lock case is one refused
`gates.sh` that exits at once).

**Verbatim failure output, run-lock** (`run-lock: 226 passed, 4 failed`,
230 executed):

    HARNESS-141 AC-1  the run lock: a directory that appears after the check is not called reclaimed
      FAIL HARNESS-141 AC-1: exactly one line beginning run-lock: in all
           expected: 1
           actual:   2
      FAIL HARNESS-141 AC-1: and it is the cannot line, whole
           expected: run-lock: cannot create .claude/state/run.lock; nothing was run.
           actual:   run-lock: reclaimed an unreadable lock (no pid recorded in .claude/state/run.lock).
           run-lock: cannot create .claude/state/run.lock; nothing was run.
      FAIL HARNESS-141 AC-1: no line beginning `run-lock: reclaimed` (a directory is not an unreadable lock)
           expected: 0
           actual:   1
      FAIL HARNESS-141 AC-1: no line beginning rm: (nothing tries to remove the directory)
           expected: 0
           actual:   1
    HARNESS-141 AC-1 control  the same shim on the run's PATH, not armed: a live holder's lock is refused, unchanged
    HARNESS-141  the block leaves no lock of either kind behind
    run-lock: 226 passed, 4 failed

Right failure: AC-1's *Today* exactly - the `reclaimed an unreadable lock`
line, an `rm:` line, then the cannot line. The precondition passed: the read
shim's whole log was `read file | awk-swap 0 <lock> | plant bystander`, so
the swap happened at the pid read (line 197), after line 185's check, as C-3
says. Exit 2, the gate never ran, the directory holds exactly a
byte-identical `bystander`, no `run.lock.*`: all green, as *Today* says.
The control and every existing case are green.

**Verbatim failure output, run-queue** (`run-queue: 1016 passed, 5 failed`,
1021 executed):

    HARNESS-121 AC-4 (c)  a waiter that goes on without the queue takes its record with it and is not listed
      FAIL HARNESS-121 AC-4 (c): precondition: the no-argument answer in B is running for B's pid, then the queue's directory line (HARNESS-141 AC-3)
           expected: run-status: running: pid 187414, started 2026-12-06T05:23:28Z: scripts/gates.sh|run-status: machine queue: cannot be used: the lock path is a directory, not a lock; the next run that queues runs without the queue (/tmp/tmp.bE8C6R4GdC/q/run-queue.lock)
           actual:   run-status: running: pid 187414, started 2026-12-06T05:23:28Z: scripts/gates.sh|run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (/tmp/tmp.bE8C6R4GdC/q/run-queue.lock)
    HARNESS-141 AC-2  run-status: a run.lock that is a directory is not called reclaimable
      FAIL HARNESS-141 AC-2 a run.lock that is a directory: stdout line 1
           expected: run-status: idle: .claude/state/run.lock is a directory, not a lock; the next run cannot create its lock and runs nothing until the directory is removed.
           actual:   run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.
      FAIL HARNESS-141 AC-2 --all, a run.lock that is a directory: stdout line 1
           expected: (as above)
           actual:   run-status: idle: .claude/state/run.lock records no pid; the next run reclaims it.
    HARNESS-141 AC-3  run-status: a queue lock that is a directory is not called reclaimable
      FAIL HARNESS-141 AC-3 a queue lock that is a directory: stdout line 2
           expected: run-status: machine queue: cannot be used: the lock path is a directory, not a lock; the next run that queues runs without the queue (/tmp/tmp.bE8C6R4GdC/q/run-queue.lock)
           actual:   run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (/tmp/tmp.bE8C6R4GdC/q/run-queue.lock)
      FAIL HARNESS-141 AC-3 --all, a queue lock that is a directory: stdout line 2
           expected: (as above)
           actual:   run-status: machine queue: unreadable lock, no pid recorded; the next run that queues reclaims it (/tmp/tmp.bE8C6R4GdC/q/run-queue.lock)
    run-queue: 1016 passed, 5 failed
    FAIL run-queue  did 1016 units of work, below the floor of 1021 in .claude/tests/floors.conf

(Copied from the log above. "(as above)" stands for the identical expected
line printed above it in the log.) Right failure: AC-2's and AC-3's *Today* lines exactly, and
C-6's pinned wrong sentence. Every other line of both answers - bound, exit
0, empty stderr, line counts (2 and 4), the free / idle line, `S_NONE`,
`S_PRED` - and the listing and byte-identical checks are green. The
controls (HARNESS-120 C-2 regular-file no-pid / non-numeric-pid cases at
both paths) are green and unedited.

**Files touched, and what each test covers.**

- `.claude/tests/run-lock.test.sh` - the read shim (`$RLA/awk`, its arm
  `$RLA_ARM/arm.awk`, its log `$RLA_LOG`, helpers `rla_reset`, `rla_arm`,
  `rla_log`), and three describes between "HARNESS-140  the block leaves no
  lock of either kind behind" and "AC-7": `HARNESS-141 AC-1` (AC-1, 11
  assertions), `HARNESS-141 AC-1 control` (AC-1's control, 10),
  `HARNESS-141  the block leaves no lock of either kind behind` (1).
  Nothing in `$RLS` and no existing case was touched.
- `.claude/tests/run-queue.test.sh` - `S_LOCKDIR` and `s_qdir <path>` added
  to C-2's lines, after `s_unread`; the one corrected assertion of C-6 in
  `HARNESS-121 AC-4 (c)` (expected line 2 now `s_qdir "$QL"`, label says
  so; nothing else in the case); and two describes before `summary`:
  `HARNESS-141 AC-2` (AC-2, 16) and `HARNESS-141 AC-3` (AC-3, 17). The text
  `rm -f "$QL"; mkdir "$QL"` does not occur (HARNESS-138 AC-4 is green).
- `.claude/tests/floors.conf` - run-lock 208 -> 230, run-queue 988 -> 1021,
  and a dated paragraph at the end of the history.
- `.claude/tests/floors.test.sh` - the same two rows of the hand-copied
  table.
- `docs/backlog/stories/HARNESS-141.md` - `## Test plan`, this handoff,
  DV-3's result.

**What GREEN writes** (the shape the tests pin; C-2 and C-4 are the
contract, unamended):

- `scripts/run-lock.sh`, `run_lock_acquire`: at the top of step (4), before
  either `reclaimed` line is chosen, `if [ -d "$lock" ]; then rm -f "$tmp";
  run_lock_cannot; return 2; fi`. The test pins: exit 2, exactly one
  `run-lock:` line and it is `run_lock_cannot`'s text, no `reclaimed` line,
  no `rm:` line, the gate not run, the directory and its contents untouched,
  no `run.lock.<pid>` left. The check must precede both `printf`s and
  `rm -f "$lock"`. **Not constrained by the test:** whether it also
  precedes line 209's `run_lock_field ... command` (the armed case has no
  pid, so it takes the `else` branch); C-2 places it at the top of step (4)
  and says not to hoist the command read. Line 185 must stay (HARNESS-140 AC-3/AC-6 pin it).
  Line 62, `run_lock_alive() { kill -0 "$1" 2>/dev/null; }`, must stay one
  line, text-identical (AC-7's `grep -cxF`).
- `scripts/run-status.sh`: when `$LOCK` is a directory, print exactly
  `run-status: idle: .claude/state/run.lock is a directory, not a lock; the next run cannot create its lock and runs nothing until the directory is removed.`
  (no argument), decided before the pid read; when `$QLOCK` is a
  directory, print exactly
  `run-status: machine queue: cannot be used: the lock path is a directory, not a lock; the next run that queues runs without the queue (<QLOCK>)`,
  decided after "cannot be located" / "free" and before the no-pid test,
  and independent of the tree's line (the C-6 case asks with the tree
  `running`). Both on stdout, exit 0, nothing on stderr. A regular file
  with no pid or a non-numeric pid at either path keeps today's lines (the
  HARNESS-120 C-2 controls). `--all`'s trailing lines are unchanged
  (asserted: `S_NONE`, `S_PRED`). **Not constrained:** how the branch is
  written (`elif [ -d ]` or otherwise), and the header wording (C-2 / C-4
  say what to add).

**Passed on arrival, and what earns it.** `HARNESS-141 AC-1 control` (10
assertions) - the refusal of a held lock is HARNESS-034's, shipped. Earned
by DV-3, run in RED: with `run_lock_alive` made `false`, 8 of its 10 go red
(the two that stay green are the suite's own `is_alive` precondition and
"no cannot line", true of a reclaim too). Output under
`## Deferred verifications`, DV-3. The block-end "no lock left" assertion
and AC-1's non-line assertions (exit 2, gate not run, listing, bytes,
records) also pass today, as AC-1's *Today* says they must: the outcome is
already right; only the lines are wrong.

**Controls, expected values.** Every number below was measured by the
assertions themselves in the attested runs (no import barrier here: the
scripts exist, so every assertion executed).

| Control | Assertion | Expected | Measured today (unmutated) | Measured under DV-3's mutation |
|---|---|---|---|---|
| AC-1 control: shim log | whole log | `read file \| read file \| read file \| read file` | same | `read file \| read file \| read file` |
| AC-1 control: exit | `$RC` | 2 | 2 | 0 |
| AC-1 control: refusal lines | count of each of the 3, whole | 1, 1, 1 | 1, 1, 1 | 0, 0, 0 |
| AC-1 control: cannot line | count | 0 | 0 | 0 |
| AC-1 control: `reclaimed` lines | count `^run-lock: reclaimed` | 0 | 0 | 1 |
| AC-1 control: gate ran | `m/unit-ran` | absent | absent | present |
| AC-1 control: holder's lock | `lock_snapshot` | the planted 3 lines + `x` | identical | `absent` |
| AC-1 armed: shim log (precondition) | whole log | `read file \| awk-swap 0 <lock> \| plant bystander` | same | same |
| AC-2 control (HARNESS-120 C-2, unedited) | line 1, regular file no pid / `not-a-pid` | `S_NOPID` | `S_NOPID` | not run |
| AC-3 control (HARNESS-120 C-2, unedited) | line 2, queue lock no pid / `not-a-pid` | `s_unread "$QL"` | `s_unread "$QL"` | not run |

GREEN confirms: after the fix, AC-1's four red assertions go green with the
armed log unchanged, and every row of the control table above reads its
"Measured today" value; the AC-2 and AC-3 controls still read `S_NOPID` and
`s_unread`. A fix that makes them read the directory lines is the wrong fix.

**Discovered.**

- `attest.sh`'s tree hash covers only gated paths, so the story file's own
  edits do not stale a record; the floors edits do. All eight records are on
  `e1adffc5`.
- The run lock refuses a second self-test in the same tree: four quick
  suites launched beside the run-queue run were refused (exit 2, records
  superseded by later runs). Run suites one at a time in a tree.
- The armed log is the same today and after the fix (C-3, C-8): nothing in
  step (4) today reads the lock again before the cannot line, so the
  precondition cannot tell the two apart - by design; the four line
  assertions do.

**Declined, in writing.**

- **DV-1** (the run lock's defect put back) - I cannot run it: the check
  C-2 adds does not exist to remove. Owner GATES.
- **DV-2** (run-status's defect put back) - I cannot run it: the two
  directory branches C-4 adds do not exist to make false. Owner GATES.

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

### Round 1 (2026-12-06), fresh `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), on `9c7fa8f`

What this change does: a run whose tree lock path turns into a directory
after its first check now checks again before the reclaim step, and prints
only the cannot line instead of a false "reclaimed" line plus `rm`'s error;
`run-status.sh` gains two branches so a directory at the run lock or the
queue lock is no longer described as something "the next run reclaims".

What it checked, in a `git archive HEAD` copy outside the worktree: every
path through `run_lock_acquire` with a directory arriving at each point
between lines 187 and 220 ends in exit 2, the temporary record removed and
the directory untouched (213 to 220 is C-2's recorded open window); callers
`scripts/gates.sh:310` and `scripts/selftest.sh:629` (`|| exit 2`, release
trap a no-op on this path); run-status's branch order (absent, then
directory, then the pid read; the queue branch independent of the tree's
line); both new lines true against what `run_lock_acquire` (190, 213) and
`run_queue_link` (`scripts/run-queue.sh:244`, return 2) do next; both paths
directories with `--all`, four lines, exit 0; readers of the output
(`procedure.md:416` reads only `idle`, kept); with `rm -f "$tmp";` removed
from line 213, the run-lock suite gave 229 passed, 1 failed (AC-1's "no
`run.lock.*`"); message counts pinned whole.

**Nice to have:**

1. **A queued run's "takes the queue at its next poll" sits beside "cannot
   be used"** (`scripts/run-status.sh:99-104`, with the new line 118). With a
   live `run.lock`, a matching `run.queued` and a queue lock that is a
   directory, the answer says `behind nothing at this instant: it takes the
   queue at its next poll.` and then `machine queue: cannot be used: ...`.
   The first is false (at its next poll that run goes on without the queue,
   `scripts/run-queue.sh:319-321`); it predates this story and the new line
   only makes the contradiction visible, for at most one poll. Fix: a third
   case in the `queued` branch for a directory `$QLOCK`, with a test in
   `.claude/tests/run-queue.test.sh`; Out of scope freezes every other
   `run-status:` line, so a follow-up story. If skipped: for up to one poll
   two sentences disagree; nothing runs wrongly. **Route:** RED

Noted, not a finding: a run whose own `run.lock` is replaced by a directory
while it works is answered `idle:`, which `procedure.md:416` reads as "the
run has exited"; that was already so, and C-4 keeps the word on purpose.

Not checked: BSD/macOS `awk`, `rm`, `ln`; the full self-test and gates (one
was running).

Verdict: Ship.

**Orchestrator, on the findings.** Finding 1 is a Nice-to-have, listed and not
taken: it changes a `run-status:` line this story's Out of scope freezes, so
it goes to a follow-up.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-06T06:55:10Z
    commit: 27c4fdc (working tree had uncommitted changes)
    tree:   bc5b6d50593eaaee73fce39ee62f1f703c6037c2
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

### Planning (2026-12-06)

- **Where this came from.** HARNESS-140's `## Diff review`, round 1,
  finding 2 ("Nice to have", routed GATES, listed and not taken), and its
  `## Notes`, "Found on the way" (`run-status.sh`'s sentence). The
  orchestrator asked for the two as one `fix` story.
- **Reproduced, not read.** C-8 holds the outputs, all taken on main
  `736b107` with the shipped scripts. The review had driven finding 2 with
  an `awk` shim; that was repeated here with a shim of this story's own
  (C-3's shape), and the fix, the control and the window that remains
  were each run as well.
- **PO decisions.**
  1. *A third item is taken: the machine queue's line (AC-3).* The request
     named two. While reproducing the second, the same sentence was found
     for the other lock, in the same file, and one existing assertion
     (`HARNESS-121 AC-4 (c)`, C-6) expects it. Leaving it would ship a
     story titled for this defect with a known instance two branches
     below the fix. Cost: one branch, one line, one corrected expected
     value. If the user does not want it, AC-3, C-6 and DV-2's second half
     are struck before RED; nothing else depends on them.
  2. *The wording of the two new lines* (C-4) is this story's, and frozen
     with the criteria. The tree's line keeps the state word `idle`.
  3. *The window is narrowed, not closed*, as asked, and what remains is
     in C-2 with its measurement. The shape that would leave nothing to
     see is in Out of scope and in the report as a question.
  4. *One story, not two.* The run-lock half and the run-status half are a
     few lines each and would both write `floors.conf`, `floors.test.sh`
     and `VERSION`, so they could not run side by side anyway.
  5. *The control gets its own mutation (DV-3)*, owned by RED, because it
     passes on arrival against shipped code.
- **`depends_on: [HARNESS-140]`** is a true ordering and is met: that
  story is DONE on main (`736b107`, merged as #229).
- **HARNESS-139** is in flight in another worktree and has no file on
  main. It also writes `.claude/tests/floors.conf`,
  `.claude/tests/floors.test.sh` and `.claude/harness/VERSION`: a
  collision at merge time for whichever lands second (C-10), not a
  dependency. `plan.sh conflicts` cannot see it from this checkout.
- **The id.** `HARNESS-141` was free on 2026-12-06: no story file, no
  branch naming it.
- **`branch:`** was set by hand to
  `story/HARNESS-141-directory-never-reclaimable`; `slug:` is
  `new-story.sh`'s. No branch was created at PLANNED.
- **Cost to expect.** HARNESS-140's handoff measured `run-queue` at 303 s
  and `run-lock` at 48 s on this host; DV-2 is one `run-queue` run.


**RED verified by the orchestrator** (2026-12-06). `attest.sh check` answered
`fresh` for all eight of the handoff's commands; nothing was re-run. run-lock
`exit: 1`, 226 passed, 4 failed, all HARNESS-141 AC-1 (one `run-lock:` line,
the cannot line whole, no `reclaimed` line, no `rm:` line), its precondition
and control green; run-queue `exit: 1`, 1016 passed, 5 failed: AC-2 line 1
(twice), AC-3 line 2 (twice) and the C-6 corrected HARNESS-121 AC-4 (c)
assertion. floors, grep-count, shipped-docs, sigpipe, selftest-needed and
`gates.sh --fast` exit 0. `mutate.sh --check` clean; no file under `scripts/`
or `.claude/hooks/` changed.

### GREEN

Written by `feature-developer` (planned `opus`; ran as Opus 5.5,
`claude-opus-5-5`, no override given), 2026-12-06.

**What was built.** `scripts/run-lock.sh`, `run_lock_acquire`: one line at
the top of step (4), directly under its comment, the same text as the check
after the failed `ln` (that one, now line 190, stays); the command read is
not hoisted. Header paragraph "A DIRECTORY AT THE LOCK PATH" gains five
lines; no existing sentence reworded. `scripts/run-status.sh`: `elif [ -d
"$LOCK" ]` between "no run holds" and the pid read, and `elif [ -d "$QLOCK"
]` between "free" and the no-pid test, each printing C-4's line verbatim;
`--all` untouched; header gains an `idle` entry and one sentence for the
queue. The four text-pinned `run-lock.sh` lines each still match
`grep -cxF` once; `sigpipe.test.sh` pins no line of either file.

**For GATES, DV-1** (the run lock's defect put back). The line, 213:

    213:   if [ -d "$lock" ]; then rm -f "$tmp"; run_lock_cannot; return 2; fi

It has the same text as line 190, so the expression is addressed to the
line after step (4)'s comment and makes only its test false:

    bash scripts/mutate.sh scripts/run-lock.sh '/^  # (4) Stale or unreadable: reclaim, and try exactly once more\.$/{n;s/^  if \[ -d "\$lock" \]; then/  if false; then/;}' -- bash scripts/selftest.sh run-lock

Checked with `sed --sandbox -e EXPR | diff` on a copy (not run against the
suite):

    213c213
    <   if [ -d "$lock" ]; then rm -f "$tmp"; run_lock_cannot; return 2; fi
    ---
    >   if false; then rm -f "$tmp"; run_lock_cannot; return 2; fi

**For GATES, DV-2** (run-status's defect put back). The lines, 88 and 117:

    88:elif [ -d "$LOCK" ]; then
    117:elif [ -d "$QLOCK" ]; then

One expression makes both false:

    bash scripts/mutate.sh scripts/run-status.sh 's/^elif \[ -d "\$Q\{0,1\}LOCK" \]; then$/elif false; then/' -- bash scripts/selftest.sh run-queue

Checked the same way:

    88c88
    < elif [ -d "$LOCK" ]; then
    ---
    > elif false; then
    117c117
    < elif [ -d "$QLOCK" ]; then
    ---
    > elif false; then

**GREEN verified by the orchestrator** (2026-12-06). `attest.sh check` answered
`fresh`, `exit: 0` for selftest run-lock (230 passed, 0 failed), run-queue
(1021 passed, 0 failed), dispatch, floors, grep-count, lib, procedure,
shipped-docs, sigpipe, and the full `gates.sh` (log holds `All required gates
passed (0 ran, 7 unconfigured, 0 known).`); nothing was re-run. The GREEN diff
adds one line of code to `scripts/run-lock.sh` (the step-(4) directory check)
and two branches to `scripts/run-status.sh` (C-4's two lines), plus header
comments; no test file, floor or VERSION. `mutate.sh --check` clean.
- GATES (2026-12-06): DV-1 and DV-2 run by the orchestrator and pasted, both held; VERSION 159; full gates run after the VERSION bump, `fresh`, `exit: 0`, `All required gates passed (0 ran, 7 unconfigured, 0 known).`, log `.claude/state/attest-logs/20261206T065509Z.303496.log`.
- GATES → REVIEW (2026-12-06): self-test checked with `attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, answered `fresh`:

      selftest: --changed — 11 of 38 suite(s) selected: dispatch doctor floors grep-count lib procedure run-lock run-queue shipped-docs sigpipe worktree
      tree:     5f79bdda311f41777758d9b02cbfff64884b7a2e
      exit:     0
      duration: 259s
      last:     11 harness suite(s) passed.
      log:      .claude/state/attest-logs/20261206T074149Z.305218.log

  Diff review round 1: Ship; finding 1 (Nice to have) listed, not taken.
- REVIEW → DONE (2026-12-06): merged as #230, no review comments. CI timings: `gates` job 3m18s, its "Harness self-test" step 3m10s (all 38 suites, 9865 assertions executed, floor 9799), no `timeout-minutes` on the job, so nothing near a limit; `boundaries` 6s. https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47624519322
