---
id: HARNESS-162
title: A phase guard that cannot start, times out or crashes blocks the call instead of letting it run
slug: a-phase-guard-that-cannot-start-times-ou
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-162-a-phase-guard-that-cannot-start-times-ou
depends_on: [HARNESS-161]      # true ordering: HARNESS-161 finds whether the client honours onFailure, and rewrites or withdraws this story. It shares phase-guard.sh, doctor.sh, their suites, the floors files and VERSION with HARNESS-163 and the rest: collisions, which touches: declares
touches: [.claude/settings.json, .claude/hooks/phase-guard.sh, scripts/doctor.sh, .claude/tests/settings.test.sh, .claude/tests/phase-guard.test.sh, .claude/tests/guard-equiv.test.sh, .claude/tests/doctor.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION, README.md, CLAUDE.md]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the settings, phase-guard, guard-equiv, spawns, doctor and sigpipe suites, which CI's self-test step runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Defects found on the
way": HK2-4 and HK2-5. A security fix, not a speed-up.

**The defect.** The phase lock is a PreToolUse hook, and the client treats
a hook that fails as a reason to go ahead:

- **It could not start** (HK2-5): every hook call in one worktree exited
  127 for four days, about 1,800 calls. Each was a "non-blocking error",
  and every write went through unjudged.
- **It timed out** (HK2-4): 15 of 15 sampled guard timeouts were followed
  by the tool running normally. Timeouts fell from 5.5 to 2.0 per story
  after the first round, and still happen on calls that spawn no process.
- **It gave up by itself.** `.claude/hooks/phase-guard.sh` at `4986995`
  line 92 reads `. "$__pg_dir/lib.sh" 2>/dev/null || exit 0`, and line 101
  reads `[ -f "$HARNESS_DIR/paths.conf" ] || exit 0`. A guard whose
  library or path rules are missing allows the write.

**The mechanism.** The client's settings schema gives a command hook
`"onFailure": "block"`: a hook that could not start, timed out, exited
with a code other than 0 or 2, or printed invalid JSON "counts as exit
code 2, so the action the event guards ... is blocked". HARNESS-161 probes
whether the user's client does this (its AC-3). **This story is not to
start unless that spike's `## Decided` says `confirmed as planned` or
`re-planned`**; `depends_on` enforces the order, and the spike rewrites
the blocks below if what it observed differs from the schema text.

**What this story claims, and what it does not.** It claims that on a
client that honours `onFailure`, a guard that cannot judge a call refuses
it. It does not claim anything about a client that ignores the key: an
unknown key is skipped and the old behaviour remains, silently.
HARNESS-163 is the check that does not depend on the client. It does not
make the Stop hook or the prompt hook fail closed: the client ignores
`onFailure` on Stop, and a prompt hook that blocks every prompt leaves the
user unable to ask what is wrong.

**The cost the user is accepting.** While the guard cannot run, every
Write, Edit and Bash call is refused, in every phase and with no story
active, until someone repairs it outside Claude Code. That is the point,
and it is also a lock-out. AC-2 puts the way out in the refusal itself.
A guard that times out under host load now costs a refused call and a
retry, about twice per story on the audit's figures, where it used to cost
an unjudged write.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command (`bash scripts/gates.sh
--list`, 2026-12-23: all eight `<unconfigured>`), so `required_gates`
stays empty. The artifact is judged by six suites, each run by name
(`bash scripts/selftest.sh settings`, then `doctor`, `phase-guard`,
`guard-equiv`, `spawns`, `sigpipe`), and by CI's `Harness self-test` step,
which runs every suite on the PR.

**Re-planned 2026-12-23, at `1b9dc5a` (release 181).** HARNESS-161 closed
with `confirmed as planned`, and with one finding this story did not have
when it was cut: when the guard cannot START, the model is shown the
client's words (`[command hook N]: failed; blocking because onFailure is
"block"`), not the guard's. AC-2's message therefore reaches nobody in
the case that caused the audit's 1,941 failures. The way out has to be
written where it can be read without the guard: Contract C-4 (doctor)
and C-8 (`README.md`, `CLAUDE.md`), which AC-6 pins (approved by the user,
2026-12-23).

## Acceptance criteria

- **AC-1 (the setting)** — Given `.claude/settings.json`, when the
  `settings` suite reads it, then the PreToolUse hook object whose command
  runs `phase-guard.sh` holds the line `"onFailure": "block"` (Contract
  C-1), its `timeout` is still 15, and no other hook object in the file
  (UserPromptSubmit, Stop) and not `statusLine` holds an `onFailure` key.
  The needle is the whole trimmed line, counted inside that one object.
  *Control:* with the line removed the assertion fails (DV-1); with the
  same line moved into the Stop object it also fails.
- **AC-2 (the guard no longer gives up by itself)** — Given hook input
  for a Write to a path, when `phase-guard.sh` runs and
  `.claude/hooks/lib.sh` cannot be read or fails to load, then it exits 2
  and prints C-2's message on stderr, which names the file and the way
  out; at `4986995` it exits 0. Given a story active in this tree or in
  another worktree of the repository and no `.claude/harness/paths.conf`,
  then it exits 2 with C-2's message for that file. Given a write to a path
  inside another worktree of the repository that has a story active and no
  `.claude/harness/paths.conf` of its own, then it exits 2 with C-2's
  message naming that worktree's file; at `4986995` it exits 0 and the
  write is not judged. Given no story active
  anywhere and no `paths.conf`, then it exits 0 as today: the lock is off.
  *Control:* with both files present, the same inputs get the exit status
  and stderr `4986995` gives.
- **AC-3 (0 or 2, nothing else)** — Given every input of the
  `guard-equiv` corpus, and C-3's malformed inputs (empty stdin, stdin
  that is not JSON, JSON with no `tool_name`), when the guard runs, then
  its exit status is 0 or 2 and never anything else, and for the
  malformed inputs it is the status C-3 records for `4986995`. A status
  of 1 would now be a refusal the guard never decided. *Control:* the
  assertion compares the status with `-eq`, per input, so a guard patched
  to end `exit 1` on one input fails that input by name.
- **AC-4 (no verdict changed, no process added)** — Given the
  `guard-equiv` golden, when the suite runs with the fast path on and
  off, then every verdict is byte for byte what `4986995` gives. Given
  the `spawns` suite, then every process count it pins for the guard is
  unchanged: this story adds 0 processes to any hook call. *Control:* the
  existing counts in `.claude/tests/spawns.test.sh`; the story's diff
  changes no expected number there.
- **AC-5 (doctor says which it is)** — Given a tree whose
  `settings.json` has C-1's line, when `bash scripts/doctor.sh` runs,
  then it prints C-4's `ok` row. Given a tree where the PreToolUse guard
  entry has no `"onFailure": "block"`, then it prints C-4's `MISSING` row
  and counts it as missing. *Control:* both fixtures, and the `ok` row is
  absent from the second.
- **AC-6 (the way out is written where the guard cannot print it)** — Given
  `README.md` and `CLAUDE.md`, when the `settings` suite reads them, then
  `README.md` holds a paragraph opened by `**When the guard cannot run.**`
  that holds C-8's five phrases, and the `## Phase lock` section of
  `CLAUDE.md` holds C-8's three: the client's words
  `blocking because onFailure is "block"`, the guard's
  `phase-guard: could not load`, and the pointer to that paragraph.
  `CLAUDE.md` stays within its 11,300 bytes. *Control:* a copy of each
  document with one phrase taken out fails by the document's name and the
  phrase.

## Contract

**Writes:** `.claude/settings.json`, `.claude/hooks/phase-guard.sh`, `scripts/doctor.sh`, `.claude/tests/settings.test.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/guard-equiv.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`, `README.md`, `CLAUDE.md`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

The user approved both open decisions on 2026-12-23, before RED: C-8 (AC-6)
and the third site of C-2 (AC-2).

**C-0. The baseline, re-taken at `1b9dc5a` (release 181), 2026-12-23.**
The contract was first written at `4986995` (release 165). What changed
in the files this story reads, `git diff 4986995 1b9dc5a`:

- `.claude/hooks/phase-guard.sh`: one comment line (249). `lib.sh`: four
  comment lines. `phase-guard.test.sh`: one comment line.
- `.claude/settings.json`, `scripts/doctor.sh`, the `settings`, `doctor`,
  `guard-equiv` and `spawns` suites and `.claude/tests/fixtures/guard/`:
  no change.

So wherever a criterion says "what `4986995` gives", the commit RED starts
from gives the same bytes, and RED reads it as that commit. No story
merged since delivers any part of this one: `onFailure` and
`disableAllHooks` appear nowhere in the tree outside `docs/backlog/` and
`docs/wiki/audits/`.

Read out of the tree, not to be re-derived:

- `phase-guard.sh` is 358 lines. Line 92 is
  `. "$__pg_dir/lib.sh" 2>/dev/null || exit 0`, line 100 is
  `if [ "$PHASE" = "IDLE" ]; then any_active_worktree || exit 0; fi`,
  line 101 is `[ -f "$HARNESS_DIR/paths.conf" ] || exit 0`. Line 149, in
  `check_path`, is
  `if [ "$PHASE" != "IDLE" ] && [ -f "$HARNESS_DIR/paths.conf" ]; then`.
  The fast path is line 238, after all of them.
- **A denial is exit 0 with JSON on stdout** (`deny`, `lib.sh` 1683).
  Today's guard never exits 2. Exit 2 with a line on stderr is new and
  is used only by C-2.
- `settings.json` is 76 lines, LF. Line 43 is `"timeout": 15`, the last
  key of the guard's hook object, and the only line holding that text.
- `doctor.sh` is 349 lines. The hook rows are the loop at 122 to 131,
  under `Harness integrity` (121). Nothing in it reads `settings.json`.
- Executed counts on this host, each suite run alone: `settings` 71
  (floor 70), `doctor` 184, `phase-guard` 388, `floors` 9.

**C-1. The setting.** The guard's hook object, lines 40 to 45 after the
change:

```
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/phase-guard.sh\"",
            "timeout": 15,
            "onFailure": "block"
          }
```

Nothing else in `settings.json` changes: the matcher, the command, the
other two hooks, the permissions. This is the shape HARNESS-161 saw the
client honour: the key inside the hook object, beside `command`.

- **"That one object"**, for AC-1 and for doctor (C-4): the lines
  strictly between the nearest line above the `phase-guard.sh` command
  whose trimmed text is `{` and the first line below it whose trimmed
  text is `}` or `},`. A trailing CR is dropped first.
- **The checker is a function over a file**, as every check in
  `settings.test.sh` is (its header says why: the live file cannot be
  mutated to earn an assertion). The live file must produce no complaint,
  which is red in RED. AC-1's two controls are copies of the live file
  the suite builds: the line removed, and the line moved into the Stop
  object. Build the compliant copy by inserting, as `compliant()` does
  for HARNESS-047, so each fixture is the same text either side of GREEN.
- **The comma is part of it.** Nothing in this repository parses JSON, so
  a missing comma after `15` would be found by the client and by nobody
  else. Pin `"timeout": 15,` as a whole trimmed line in that object.
- The suite's last assertion today (`C-1: settings.json is the live file
  with exactly the two lines appended to deny`) rebuilds its copy from
  the live file, so the new line does not move it. Read, not run.

**C-2. The guard's refusal when it cannot load.** Exit 2, nothing on
stdout, and on stderr this one line and its newline. `<file>` is
`.claude/hooks/lib.sh` or `.claude/harness/paths.conf`, spelled so,
whatever the tree's own path is:

```
phase-guard: could not load <file>, so this call was not judged and is refused. Do not retry it and do not work around it: tell the user. The way out is theirs, from their own terminal: bash scripts/doctor.sh names what is missing or broken, and "disableAllHooks": true in .claude/settings.local.json turns the hooks off while it is repaired and is taken out again after.
```

The reader of a hook's stderr is the model, so the line tells the model
what to do and what to pass on. The way out is one only the user can
take: with the guard down, the Bash and Edit calls that could write
`settings.local.json` are themselves refused.

*Site 1, line 92: `lib.sh`.* One mechanism for every cause: the status of
`.`, and then one builtin that asks whether the library is all there.
In shape (GREEN's to spell):

```
. "$__pg_dir/lib.sh" 2>/dev/null && declare -F story_section >/dev/null || { <the line, to stderr>; exit 2; }
```

- It cannot call anything from `lib.sh`: a literal `printf` and `exit 2`.
- Whether a story is active is not knowable without `lib.sh`, so this
  site refuses always, with no story active too.
- `story_section` is the last function `lib.sh` defines (line 1847). A
  file cut short at a point where it still parses loads with status 0
  and leaves the guard without `load_state`; that guard exits 1 today.
  The sentinel turns it into a C-2 refusal (PO decision D-1, `## Notes`).
- Both are builtins: 0 processes (AC-4).

Measured 2026-12-23 on copies in a scratch directory, never on the live
files: a copy of the guard alone in a directory, each `lib.sh` variant
beside it, input a Write to `src/a.ts`, bash 5.3.15. "Now" is the guard
at `1b9dc5a`; "candidate" is that guard with lines 92 and 101 replaced
as above. The same statuses with and without a story active.

| `lib.sh` beside the guard | now | candidate | pinned by RED |
|---|---|---|---|
| missing | 0 | 2 | yes |
| a directory of that name | 0 | 2 | yes |
| whole file, then a line that does not parse | 0 | 2 | yes |
| whole file, then `return 3` | 0 | 2 | yes |
| whole file, then `false` as its last command | 0 | 2 | no, same path as `return 3` |
| zero bytes | 1 | 2 | yes |
| its first 30 lines (parses, defines one function) | 1 | 2 | no, same path as zero bytes |
| its first 900 lines (ends inside a quote) | 0 | 2 | no, same path as the parse error |
| `exit 5` as its first line | 5 | 5 | no: see below |
| intact | 0, or the denial | the same bytes | yes, AC-2's control |

- **`exit` inside `lib.sh` cannot be caught**: `.` never returns. The
  status reaches the client, and C-1 is what refuses the call, with the
  client's words. Not pinned; `## Out of scope`.
- **"Cannot be read" by permission is not pinned.** On this host
  `chmod 000` leaves the file readable (measured: `[ -r ]` is still
  true), so the case would be an assertion that runs on Linux only. It is
  the same path as a missing file: `.` fails before it reads. The
  directory row is the "exists and cannot be read" case that every host
  can run.
- **How the tests reach it.** The guard finds `lib.sh` in its own
  directory (lines 81 to 88). So a test copies
  `$REPO_ROOT/.claude/hooks/phase-guard.sh` into a temporary directory
  and puts the variant beside it. **No test and no deferred verification
  moves, removes or mutates the live `.claude/hooks/lib.sh`,
  `.claude/hooks/phase-guard.sh` or `.claude/harness/paths.conf`**
  (C-9 says why).
- **`guard()` in `.claude/tests/_lib.sh` cannot see a C-2 refusal.** It
  merges stderr into stdout and looks for `"permissionDecision":"deny"`,
  so exit 2 reads as "allowed", and `assert_allowed` passes on it. AC-2's
  tests capture the status, stdout and stderr themselves. `_lib.sh` is
  not changed: HARNESS-163 owns it next.

*Site 2, line 101: this tree's `paths.conf`.* `exit 0` becomes the C-2
refusal. Line 100 stays as it is and stays first, so a tree with no
story active anywhere still exits 0 with no `paths.conf`. Measured with
the candidate: story active and no `paths.conf`, Write to `src/a.ts`,
2; the same tree, Bash `git status`, 2 (line 101 runs before the fast
path); no story and no `paths.conf`, 0 with both streams empty. AC-2's
"another worktree of the repository" is line 100's second way in: this
tree idle, a sibling worktree with a story active, this tree without
`paths.conf`. The HARNESS-035 block of `phase-guard.test.sh` (from line
1340) builds linked worktrees; reuse its shape, in a fixture of this
story's own.

*Site 3, line 149: the other worktree's `paths.conf`.* Approved by the
user, 2026-12-23. A write to a path inside another worktree of this
repository is judged by that tree's lock. When that tree has a story
active and no `paths.conf` of its own, line 149 skips the judgement and
the write is allowed: a third place where the guard gives up by itself,
which the contract of 2026-12-08 did not list. It now
becomes the C-2 refusal, and `<file>` is that worktree's root followed by
`/.claude/harness/paths.conf`, so the message says which tree. A
worktree with no story active is still not judged.

*Comments.* Lines 80 and 90 to 91 of the guard say the lock is "silently
off" and that degrading to "allow" is "what we want". GREEN rewrites both
to say what the code now does. `lib.sh`'s header (`Fail OPEN`) is not
touched: it stays true of what `lib.sh` does with a parse it cannot
believe.

**C-3. Malformed input, read out.** Measured 2026-12-23, on copies, with
the guard of `4986995` and of `1b9dc5a`, in a tree with no story and in
one with a story in RED:

| stdin | status | stdout | stderr |
|---|---|---|---|
| empty | 0 | empty | empty |
| `not json` | 0 | empty | empty |
| `{}` | 0 | empty | empty |
| `{"tool_input":{"file_path":"src/a.ts"}}` | 0 | empty | empty |

RED pins 0 for the first three with `-eq`, in the tree with a story
active; the fourth is RED's to add.

- **The corpus half of AC-3 goes in `guard-equiv.test.sh`**, which is why
  that suite is in `touches`. The corpus is the 99 files
  `.claude/tests/fixtures/guard/*.payload`; they hold `@ROOT@`
  placeholders that only that suite's `judge()` expands. `judge()` keeps
  the hook's status beside what it already keeps, and a new block
  compares it per payload, by name. No record, and not the golden,
  changes (AC-4; DV-3).
- **Every assertion of AC-3 passes on arrival**: today's statuses are
  all 0. What earns them is AC-3's own control, run in the suite on a
  copy: the guard copied to a temporary directory with `lib.sh` beside
  it, its last line `exit 0` (358) made `exit 1`, and one payload (and
  one malformed input) that reaches that line. The check must name that
  input. RED runs this control and pastes it in the handoff. It is not a
  mutation of the live guard, and none is owed (C-9).
- `guard-equiv` runs the whole `phase-guard` suite a second time, nested,
  with the fast path off (its AC-6). AC-2's and AC-3's new assertions
  therefore have to pass both ways, and that suite's time grows by
  whatever `phase-guard`'s does.

**C-4. doctor's rows.** Printed in `Harness integrity`, by one block
placed between the hook-file loop (which ends at line 131) and the
harness-file loop (132). The lines as doctor prints them, two leading
spaces on the row and fifteen on what follows it:

```
  ok       .claude/settings.json: a phase guard that cannot run blocks the call (onFailure: block)
               if Claude Code refuses every Write, Edit and Bash call with: blocking because onFailure is "block"
               restart the client; if it goes on, put "disableAllHooks": true in .claude/settings.local.json
               by hand, repair what this script reports MISSING or BROKEN, then take that line out
```

```
  MISSING  .claude/settings.json runs phase-guard.sh without "onFailure": "block": a guard that cannot start or times out lets the call run
```

- The three lines under `ok` are HARNESS-161's finding: doctor is run
  from the user's terminal when Claude Code refuses everything, and it
  is the one place that can say the way out then. They are part of the
  row, and AC-5's test pins all four lines.
- `MISSING` adds one to doctor's count, so doctor exits 1.
- **The rule** is C-1's "that one object": `ok` when every hook object
  whose command names `phase-guard.sh` holds the trimmed line
  `"onFailure": "block"`, with or without a trailing comma; `MISSING`
  when one does not. A `settings.json` laid out some other way (an
  object on one line) reads as `MISSING`. That is the safe direction,
  and the file is upstream's: a refresh replaces it whole.
- **No `settings.json`, or none whose command names `phase-guard.sh`:
  neither row, and nothing counted** (PO decision D-2). The fixtures of
  `doctor.test.sh` and `worktree.test.sh` have no `settings.json`, and
  `worktree.test.sh` asserts doctor exits 0 on them (lines 348 to 358).
  A tree with no guard configured at all is HARNESS-163's case.
- Builtins only, as the rest of doctor's parsing is since HARNESS-024.
- **This moves a line `sigpipe.test.sh` pins.** Its `DISCARDED` list
  holds `scripts/doctor.sh:68:v="$(grep` and
  `scripts/doctor.sh:140:BOOTSTRAPPED="$(grep`. The block goes in above
  line 140 and below line 68, so the second address moves by the block's
  line count and the first does not. GREEN changes that one number, in
  the commit that changes `doctor.sh`, and nothing else in the suite; it
  is a fixture's address, not an assertion about doctor (HARNESS-024's
  GREEN did the same). `bash scripts/selftest.sh sigpipe` says whether
  the number is right: `C-5 freshness: all twelve status-discarded lines
  are still where this suite says they are`.

**C-5. The timeout stays 15 seconds.** With `block`, a timeout is a
refusal and a retry, not an unjudged write. HARNESS-161 measured the
timed-out records: 15 to 151 seconds until the client had cancelled the
hook, which is a floor on the guard's run time and supports no other
value. Not changed here.

**C-6. Oracle partition.**

- AC-1, AC-2, AC-5 and AC-6 are **mechanical**: pin
  the lines of C-1, C-2, C-4 and C-8 exactly, whole.
- AC-3 is **mechanical**, and its three numbers are C-3's, read out.
- AC-4 is **settled**: read the golden and the counts out; regenerate
  neither. `fixtures/guard/verdicts.golden` and `spawns.test.sh` are not
  in the story's diff (DV-3).

**C-7. Callers.** No signature changes. What reads the things that do
change, checked against the tree at `1b9dc5a`; RED's handoff says the
list was checked again:

- **The guard's exit status.** The client; `guard()` in
  `.claude/tests/_lib.sh` (see C-2, it cannot see exit 2); `judge()` in
  `guard-equiv.test.sh` (keeps stdout only, until this story);
  `spawns.test.sh` (counts processes). `refresh.test.sh` and
  `security-audit.test.sh` name the file and never run it.
- **`settings.json`.** `settings.test.sh`; `attest.test.sh` 2501 (the
  deny lines only); `scripts/refresh-harness.sh` 310 and 445, which
  copies it whole to a consumer, so the line reaches every project at
  its next refresh; `refresh.test.sh`, on fixtures of its own. After
  this story, `scripts/doctor.sh` too.
- **doctor's output.** `doctor.test.sh`; `worktree.test.sh` 348 to 407
  (the `worktree` row and the exit status); `doctor_golden` in
  `_lib.sh`, which keeps only the `Project toolchain` and `Test
  discovery` sections, so the manifest goldens do not move.
- **doctor's line numbers.** `sigpipe.test.sh` 581 and 582 (C-4).
- **The floors.** `floors.conf` and the hand-copied table in
  `floors.test.sh`, raised together or the `floors` suite fails.

- **Added by RED, 2026-12-23: which suites a `CLAUDE.md` change selects.**
  `selftest-needed.test.sh` pins, over the real suites, the list for a
  changed `CLAUDE.md` (HARNESS-131 AC-1 and AC-3). `settings.test.sh` now
  reads the real file (AC-6), so it is the eighth on that list. RED changed
  the two pinned lists, as HARNESS-145 and HARNESS-153 did when a suite of
  theirs began to read it; `settings` must not spell the path in two halves
  to stay off the list, because it does read the file. Hence that suite on
  the `**Writes:**` line, and four more executed assertions there for the
  floors.
- **Added by RED: `.claude/tests/_spawns.sh`** runs the live guard, for
  `spawns.test.sh`, and it is the one place besides `_lib.sh`,
  `guard-equiv.test.sh` and `phase-guard.test.sh` that does. `worktree` and
  `classify` reach it through `guard()`.

**C-8. The way out, in the documents.** Pinned by AC-6.

*`README.md`*, in `## The phase lock`, after the paragraph that ends "it
is not a general permission system." A paragraph opened by the bold
words `**When the guard cannot run.**`, not a heading. It holds these
five phrases, which the test finds after joining the paragraph's lines
and collapsing white space, up to the next `## ` heading:

- `blocking because onFailure is "block"`
- `phase-guard: could not load`
- `bash scripts/doctor.sh`
- `restart Claude Code`
- `"disableAllHooks": true` and, in the same sentence,
  `.claude/settings.local.json`

The text, GREEN's to adjust around those phrases:

```
**When the guard cannot run.** The lock is a hook, and a hook that cannot
start, times out or crashes used to let the call go ahead. `.claude/settings.json`
gives the guard `"onFailure": "block"`, so Claude Code refuses the call
instead, and the guard itself refuses when it cannot load its library or
its path rules. This holds with no story active too: a guard that cannot
run cannot tell whether one is.

- `timed out; blocking because onFailure is "block"` on one call: the guard
  took more than 15 seconds, usually on a busy machine. Run the call again.
- `failed; blocking because onFailure is "block"` on every Write, Edit and
  Bash call: the guard cannot start. Nothing inside the session can repair
  it, because the repair is itself a refused call. From your own terminal,
  `bash scripts/doctor.sh` names a missing or broken hook file; then
  restart Claude Code. If it goes on, put `"disableAllHooks": true` in
  `.claude/settings.local.json` by hand, repair, and take the line out
  again. While it is there the phase lock is off.
- `phase-guard: could not load ...`: the same, and the message names the
  file.
```

*`CLAUDE.md`*, in `## Phase lock`, one paragraph after the first, 229
bytes with its blank line, which takes the file from 10,993 to 11,222 of
the 11,300 bytes `rules-trim` allows it (`H154_CM_CEIL`):

```
A call refused with `blocking because onFailure is "block"` or `phase-guard:
could not load` was never judged: the guard could not run. Stop and tell the
user; the way out is theirs, in `README.md`, "When the guard cannot run".
```

- Pinned in `CLAUDE.md`'s `## Phase lock` section, joined the same way:
  `blocking because onFailure is "block"`, `phase-guard: could not load`,
  and `README.md`, "When the guard cannot run". And that `README.md`
  holds the bold words the pointer names.
- **Why these two and not `rules.md`.** `rules.md` is the file that
  reaches a consumer at refresh, but every paragraph of it is a unit in
  `rules-corpus.txt` with a row in `rules-map.conf`, and it has 329 bytes
  and 9 lines left under its ceilings. A paragraph there is a story about
  the rules map. `CLAUDE.md` is in the model's context on every turn,
  which is where the client's message is read; a consumer merges it by
  hand at refresh. `README.md` has no ceiling and is where a person
  looks.
- The tests go in `settings.test.sh`, beside HARNESS-050's document
  checks, each as a function over a file with a copy that fails.
- **Amended by RED, 2026-12-23: the three pins on the live documents go
  through `left_pin`** (`_lib.sh`, HARNESS-145). `README.md` and `CLAUDE.md`
  are files a refresh leaves alone, and `settings.test.sh` ships to every
  consumer: a bare assertion would turn each consumer's self-test red over
  text it was never given. The reading is taken against this story's id, in
  a constant of the suite's own (`H162_SINCE`). `_lib.sh` asks a story that
  adds a `CLAUDE.md` pin to move `LEFT_SINCE_CLAUDE_MD` instead; that file is
  out of scope here, and the local constant judges exactly the trees that
  hold this story and moves no other suite's pin. AC-6 is unchanged: in this
  repository all three are judged. The controls judge copies the suite
  builds, so they run in full in every tree.

**C-9. Building it without locking the session out.** GREEN and GATES
edit the guard and the settings of the checkout their own session runs
in. What was measured, on copies:

- **A guard that does not parse already refuses.** With a parse error on
  line 1 the guard exits 2, and exit 2 on PreToolUse is a block today.
  With a story active, bash reaches every top-level line of the guard,
  so a broken live guard refuses every Write, Edit and Bash call before
  this story changes anything, the repairing call included.
- **What C-1 adds** is that a status other than 0 or 2, and a run longer
  than 15 seconds, refuse too.
- **Not observed:** whether the client re-reads `settings.json` when it
  is edited mid-session. It did re-read `settings.local.json` when that
  file was created (HARNESS-161, Evidence 3). Plan as if C-1 is live
  from the moment it is written.
- The hook's matcher is `Write|Edit|MultiEdit|NotebookEdit|Bash`. Read,
  Grep and Glob are not matched: a locked-out agent can still read and
  report, and cannot repair.
- Every path this story writes classifies `harness`
  (`bash scripts/classify.sh`), which the lock allows in every phase. The
  phase lock does not order these edits. This block does.

*The order, for GREEN.*

1. `scripts/doctor.sh` and the `sigpipe` address. No exposure.
2. **The guard, as a candidate copy.** Copy `.claude/hooks/` to a
   directory outside the tree, edit `phase-guard.sh` there, then
   `bash -n` it and run it on five inputs: a Write with `lib.sh` beside
   it (0), with `lib.sh` removed from the copy (2 and C-2's line), empty
   stdin (0), a story-active fixture with no `paths.conf` (2), and a
   Bash `git status` in an ordinary fixture (0). Install it with one
   command that copies the candidate to a new name beside the live file
   and renames it over, then runs `bash -n` on the live file. **Never
   the Edit tool on the live guard**: each Edit is live for the next
   call, and a state that does not parse refuses the Edit that would fix
   it.
3. `phase-guard`, `guard-equiv`, `spawns`, one at a time.
4. **The orchestrator commits here**, before C-1 exists, so that
   `git checkout -- .claude/hooks .claude/settings.json`, typed by the
   user, always returns to a tree whose suites were green.
5. **`settings.json` last, in one Edit** that replaces `"timeout": 15`
   with the two lines of C-1, so the file is valid JSON at every moment.
   The next call is the first under the new setting: make it
   `bash scripts/selftest.sh settings`.
6. `README.md`, `CLAUDE.md`, the floors, `VERSION`.

*Once C-1 is live.*

- A refusal that reads `timed out; blocking because onFailure is "block"`
  is the 15 seconds, not a verdict. Make the same call again; do not
  reword the command to get past it. Count them in `## Notes`: the
  number is evidence for the timeout story.
- So do not load the host: one suite at a time, and while the pre-PR
  self-test runs, wait for it and call nothing else.
- A refusal that reads `failed; blocking ...` on every call: stop. Report
  the words to the orchestrator, which gives the user these steps, in
  their own terminal, in the checkout:
  1. `git status --short`, then `bash -n .claude/hooks/phase-guard.sh`
     and `bash scripts/doctor.sh`.
  2. `git checkout -- .claude/hooks .claude/settings.json` to go back to
     the last commit; step 4 above is why that is safe.
  3. If it goes on, restart Claude Code. Last, `"disableAllHooks": true`
     in `.claude/settings.local.json`, by hand, and out again after.

*Mutations.*

- **DV-1 and DV-4 mutate the live `settings.json`, and are safe**: the
  mutated file is, byte for byte, the file as it is today. Checked on a
  candidate copy: C-1's two lines inserted, the expression applied,
  `cmp` against the live file, equal. For the seconds the command runs,
  the guard fails open as it does now. If the run is killed, the file
  stays in today's state, nothing is refused, and
  `bash scripts/mutate.sh --check` reports it.
- **No mutation of the live guard, `lib.sh` or `paths.conf`.** With C-1
  live, a mutated guard that exits 1 refuses the calls of every session
  in this checkout while it runs, and stays if the run is killed. The
  assertions that would need one are earned on copies instead (C-2,
  C-3).
- **DV-2 adds twin hooks to `.claude/settings.local.json`**, which does
  not exist today. If they refuse more than their marked calls, the user
  deletes that file by hand.

## Deferred verifications

Each one names a single suite or a single command. None runs the whole
self-test. Times are this host's on 2026-12-23, each suite run alone.

**DV-1. The defect put back.** With C-1 taken out of the live
`.claude/settings.json`, AC-1's assertions on the live file **must**
fail, and no other assertion of the suite may. RED cannot run this to
its end: the line is not there in RED. **Owner: GATES.** The command,
whole:
`bash scripts/mutate.sh .claude/settings.json '/^ *"onFailure": "block"$/d;s/^\( *"timeout": 15\),$/\1/' -- bash scripts/selftest.sh settings`.
The expression is fixed and is not to be shortened: it gives today's
file byte for byte (C-9), and deleting the one line alone would leave a
trailing comma, which is not JSON, in a file the client may re-read.
The result is the suite's summary line, `settings: <P> passed, <F>
failed`, with F equal to the number of live-file assertions RED's
handoff records for AC-1 and P the rest, and `mutate.sh`'s line saying
the file was restored. Paste both, and the failing assertions. About 15
seconds.

**DV-1 result (GATES, 2026-12-23): caught.** The two live-file assertions
of AC-1 went red and no other; the file was restored. The floor line is
the two missing passes, 102 of 104.

      43 -             "timeout": 15,
      44 -             "onFailure": "block"
      43 +             "timeout": 15
        FAIL HARNESS-162 AC-1: the live settings.json says onFailure block, once, on the phase guard's hook and on no other
             expected: 
             actual:   the phase-guard.sh hook object holds the line "onFailure": "block" 0 time(s), not once
             the phase-guard.sh hook object holds the line "timeout": 15, 0 time(s), not once
        FAIL HARNESS-162 AC-1/C-1: the live phase guard's hook object is exactly C-1's four lines, comma and all
             expected: "type": "command",
             "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/phase-guard.sh\"",
             "timeout": 15,
             "onFailure": "block"
    settings: 102 passed, 2 failed
    FAIL settings  did 102 units of work, below the floor of 104 in .claude/tests/floors.conf
    
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.
    
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_settings.json.20261224T032108Z.438939.bak) ===
      43:             "timeout": 15,
      44:             "onFailure": "block"

**DV-2. The client does what the setting says.** No suite can show
this: the client enforces it, and nothing in this repository does.
HARNESS-161 already saw it for Bash on client 2.1.335 (Evidence 3: cannot
start, times out, exits 1, each with its twin). What that left out, and
what this buys: the Write tool, which the guard's matcher also names,
and the client version of the day. It costs five tool calls and the
user's permission for a temporary file. **Owner: GATES.**

- The entries go in `.claude/settings.local.json`, which does not exist
  today, in the shape HARNESS-161 used: **no `if` key**. Each command
  filters on its own marker in the hook input on stdin. An `if` key was
  never observed working, and an unrecognised one would make a blocking
  twin fire on every call.
- Five hooks under PreToolUse, matcher `Write|Bash`: (a) command
  `bash -c 'if grep -q hk2-probe-a; then __hk2_no_such_command; fi'`
  with `"onFailure": "block"`; (b) the same with marker `hk2-probe-b`,
  for a Write; (c) `bash -c 'if grep -q hk2-probe-c; then sleep 5; fi'`
  with `"timeout": 1` and `"onFailure": "block"`; (d) and (e), the twins
  of (a) and (b) with markers `hk2-probe-d` and `hk2-probe-e` and no
  `onFailure`.
- The calls: Bash `echo hk2-probe-a ran` **must** be refused; a Write to
  a file named `hk2-probe-b.txt` in the session's scratch directory
  **must** be refused, and the file must not exist after; Bash `echo
  hk2-probe-c ran` **must** be refused; Bash `echo hk2-probe-d ran`
  **must** print its line; a Write to `hk2-probe-e.txt` there **must**
  create the file.
- The orchestrator asks the user before writing the file and deletes it
  after. If a `block` call runs, the story's claim is false on this
  client: stop, and return it to the user.
- Paste the five tool results, the client version, and the output of
  `ls .claude/settings.local.json` after the removal.
- If the user declines the temporary file, write `WAIVED`, with
  HARNESS-161's Evidence 3 as the standing evidence and the sentence
  "the Write tool was not observed".

This probes twins of the real entry, not the real one: breaking the real
guard would refuse the probe's own commands.

**DV-2 result (GATES, 2026-12-23): the client does what the setting says,
for Bash and for Write.** Client 2.1.355. The user approved the temporary
file first. The five tool results, in order (a) to (e):

    (a) PreToolUse:Bash hook error: [command hook 2]: failed; blocking because onFailure is "block"
        exit 127, a shell's code for a program it could not run; the hook's stderr is left out
    (b) PreToolUse:Write hook error: [command hook 3]: failed; blocking because onFailure is "block"
        exit 127, a shell's code for a program it could not run; the hook's stderr is left out
    (c) PreToolUse:Bash hook error: [command hook 4]: timed out; blocking because onFailure is "block"
    (d) hk2-probe-d ran
    (e) File created successfully at: ...\scratchpad\hk2-probe-e.txt

    $ ls .claude/settings.local.json          (after the removal)
    ls: cannot access '.claude/settings.local.json': No such file or directory
    $ ls <scratchpad>/hk2-*                   (the refused Write left no file)
    <scratchpad>/hk2-probe-e.txt

**DV-3. No verdict and no count was touched (AC-4).** The golden, the
payloads, the process counts and `lib.sh` are not in the story's diff.
RED cannot run this: it is a statement about GREEN's diff. **Owner:
GATES.** The command, whole:
`git diff --name-only "$(git merge-base main HEAD)" -- .claude/tests/fixtures/guard .claude/tests/spawns.test.sh .claude/hooks/lib.sh | wc -l`,
and the result is the whole line `0` (the working tree against the
commit the branch left `main` at, so a later merge to `main` cannot
change it). Then `bash scripts/selftest.sh
spawns` and its summary line with `0 failed`. Paste both.

**DV-3 result (GATES, 2026-12-23): nothing touched.** The diff count, then
the suite:

    0
    spawns: 158 passed, 0 failed

**DV-4. doctor against the real file.** AC-5's fixtures are copies the
suite writes; this is the rule pointed at the one real `settings.json`.
With C-1 taken out of the live file by DV-1's expression, doctor
**must** print C-4's `MISSING` line, whole, **must not** print the `ok`
row, and **must** exit 1. RED cannot run this: in RED doctor has no such
row. **Owner: GATES.** The command, whole:
`bash scripts/mutate.sh .claude/settings.json '/^ *"onFailure": "block"$/d;s/^\( *"timeout": 15\),$/\1/' -- bash scripts/doctor.sh`.
Paste doctor's `Harness integrity` section and `mutate.sh`'s restore
line. A few seconds.

**DV-4 result (GATES, 2026-12-23): the row is right; the exit code was 0,
not the 1 this entry expects.** The `MISSING` line is whole and there is no
`ok` row for the setting. Doctor's older early exit for a `project.conf`
with no commands returns 0 whatever it counted. Adjudicated in `## Notes`
("DV-4's exit code"): the expectation is wrong for an unconfigured tree,
AC-5 holds, and exit 1 is pinned by the suite on a configured fixture.

    Harness integrity
      ok       .claude/hooks/phase-guard.sh
      ok       .claude/hooks/inject-state.sh
      ok       .claude/hooks/gate-reminder.sh
      ok       .claude/hooks/statusline.sh
      ok       .claude/hooks/lib.sh
      MISSING  .claude/settings.json runs phase-guard.sh without "onFailure": "block": a guard that cannot start or times out lets the call run
      ok       .claude/harness/paths.conf
      ok       .claude/harness/phases.conf
      ok       .claude/harness/models.conf
      ok       .claude/harness/procedure.md
      ok       .claude/harness/project.conf
    === mutate: command exited 0; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_settings.json.20261224T032123Z.440101.bak) ===
      43:             "timeout": 15,
      44:             "onFailure": "block"

**What was left out, and why.**

- **No mutation of the live guard.** AC-2's assertions are red in RED
  against the real guard, which is the defect itself, watched. AC-3's
  pass on arrival and are earned in RED by the control AC-3 names, on a
  copy (C-3). A `mutate.sh` run on the live `phase-guard.sh` would add
  nothing to either and can refuse this session's calls (C-9).
- **No whole-table check of C-2's measurements.** Five rows are pinned by
  tests; the other four are the same code path as one that is.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back" and DV-4 the one probe against a real line of the tree. DV-2
is not a mutation. Two `mutate.sh` runs, about 20 seconds together.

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

Planned by `bash scripts/plan.sh write HARNESS-162` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-161 to 168 from the runtime audit, round 2 (group A, hook failures; group B, the small-risk items), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
- PLANNED (2026-12-23, re-plan): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. The orchestrator checked lines 92, 100, 101 and 149 of the guard and the size of `CLAUDE.md` against the tree, put the two open decisions to the user and wrote in the approved text.
- RED (2026-12-23): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- GREEN (2026-12-23): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override. One dispatch in two parts, resumed after the restore-point commit 6c0f095.
- ADJUDICATE (2026-12-23, DV-4): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Upheld.
- GATES (2026-12-23): no dispatch; the orchestrator ran the four deferred verifications.
- DIFF-REVIEW round 1 (2026-12-23): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Verdict: fix 1 first.
- GATES (2026-12-23, findings 1 and 7): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- ADJUDICATE (2026-12-23, R-1): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Upheld.
- RED (2026-12-23, R-1): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW round 2 (2026-12-23): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Verdict: Ship.
- GATES (2026-12-23, round 2 findings 1 and 2): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW round 3 (2026-12-23): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Verdict: Ship, no findings.

## Out of scope

- **The Stop hook and the prompt hook.** The client ignores `onFailure`
  on Stop. The prompt hook gets no `onFailure`, so a user whose hooks
  are down can still ask why.
- **A client that ignores `onFailure`.** HARNESS-163 covers the guard
  that never runs without relying on the client. So does a tree with no
  `settings.json` or no guard entry at all: doctor says nothing about it
  here (C-4).
- **Why guards time out, and the timeout value** (C-5).
- **`gate-reminder.sh`, `inject-state.sh`, `lib.sh` and
  `.claude/tests/_lib.sh`.** Not changed.
- **`rules.md`.** Every paragraph of it is a unit of the rules map; the
  way out goes in `README.md` and `CLAUDE.md` instead (C-8).
  HARNESS-154 and 155, which were moving those files when this story was
  cut, have both merged.
- **A `lib.sh` that calls `exit` while it loads.** `.` never returns, so
  the guard cannot answer; the client refuses the call under C-1, in its
  own words (C-2's table).
- **The guard's other deliberate "allow"s**: a parse it does not believe
  (`decline`), a working directory it cannot account for, an empty
  command. Those are judgements about a call it did read, not a guard
  that could not run.
- **Whether the client treats non-JSON on a hook's stdout as a failure.**
  The schema says invalid JSON counts; HARNESS-161 did not probe it, and
  the guard prints either nothing or one JSON line.
- **Other sessions.** Each worktree has its own `settings.json`, so only
  sessions in a checkout that holds this change are affected, from the
  merge on.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Every test drives a file or a process from outside: the hook by its stdin,
status and two streams; doctor by its printed lines and status; the setting
and the two documents as text. No new suite.

| AC | Suite | What is pinned |
|---|---|---|
| AC-1 | `settings` | the live guard object, by a checker over a file and by its four lines whole; eleven copies of the live file, each broken one way, each named |
| AC-2 | `phase-guard` | whole answer (status, stdout, stderr byte for byte) at the three sites: five states of `lib.sh`; this tree's `paths.conf`, story active here or in a sibling; another worktree's `paths.conf`; with the cases that must still go ahead or be denied as before |
| AC-3 | `phase-guard` | C-3's four malformed inputs, by name |
| AC-3 | `guard-equiv` | the status `judge()` already saw for each of the 99 payloads, both ways, by name; no extra hook run |
| AC-4 | none new | the golden, the payloads and `spawns.test.sh` are untouched (DV-3 is GATES') |
| AC-5 | `doctor` | everything doctor prints between the `lib.sh` row and the `paths.conf` row, whole, and its exit status: seven `settings.json` states and none at all |
| AC-6 | `settings` | three pins on the live documents; a copy of each per missing phrase |
| (upkeep) | `selftest-needed` | `settings` joins the list a `CLAUDE.md` change selects (C-7, added by RED) |

## Handoff: RED -> GREEN

Written by the RED `test-developer` dispatch, 2026-12-23, on `df376a3` plus
this phase's edits.

**Commands**, one at a time, nothing beside them:

    bash scripts/selftest.sh settings
    bash scripts/selftest.sh doctor
    bash scripts/selftest.sh phase-guard
    bash scripts/selftest.sh guard-equiv
    bash scripts/selftest.sh selftest-needed

**Files touched:** `.claude/tests/settings.test.sh`, `doctor.test.sh`,
`phase-guard.test.sh`, `guard-equiv.test.sh`, `selftest-needed.test.sh` (all
under `.claude/tests/`) and this file. No production file, no `_lib.sh`, no
floors, no `VERSION`, no `sigpipe.test.sh`. Every new title begins
`HARNESS-162`.

**The recorded runs** (`scripts/attest.sh`; the host was loaded, so these
times are several times the planner's).

    bash scripts/selftest.sh settings
      last: 1 of 1 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261223T221326Z.275111.log (36s, exit 1)
      settings: 100 passed, 4 failed
    bash scripts/selftest.sh doctor
      last: 1 of 1 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261223T221405Z.276179.log (110s, exit 1)
      doctor: 193 passed, 9 failed
    bash scripts/selftest.sh selftest-needed
      last: 1 harness suite(s) passed.
      log:  .claude/state/attest-logs/20261223T221559Z.279255.log (771s, exit 0)
      selftest-needed: 1581 passed, 0 failed
    bash scripts/selftest.sh phase-guard
      last: 1 of 1 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261223T222854Z.297633.log (758s, exit 1)
      phase-guard: 402 passed, 12 failed
    bash scripts/selftest.sh guard-equiv
      last: 1 of 1 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261223T224136Z.318553.log (1143s, exit 1)
      guard-equiv: 451 passed, 2 failed
    bash scripts/gates.sh --fast
      last: All required gates passed (0 ran, 5 unconfigured, 0 known).
      log:  .claude/state/attest-logs/20261223T230043Z.347611.log (4s, exit 0)

`gates.sh --fast` exits 0 because all five of its gates are unconfigured
here (`0 ran, 5 unconfigured`): it judges nothing, so it is not evidence
that the tests are admissible. The suites are.

**What fails, and why it is the right failure.** 25 assertions, in three
suites, each because the behaviour is absent.

*`settings`, 4.*

    HARNESS-162 AC-1: the live settings.json says onFailure block, once, on the phase guard's hook and on no other
         expected:
         actual:   the phase-guard.sh hook object holds the line "onFailure": "block" 0 time(s), not once
         the phase-guard.sh hook object holds the line "timeout": 15, 0 time(s), not once
    HARNESS-162 AC-1/C-1: the live phase guard's hook object is exactly C-1's four lines, comma and all
    HARNESS-162 AC-6: README.md has the paragraph on a guard that cannot run, with the way out
         actual:   README.md has no paragraph opened by **When the guard cannot run.**
    HARNESS-162 AC-6: CLAUDE.md's Phase lock section names both refusals and points at README.md
         actual:   CLAUDE.md does not hold: blocking because onFailure is "block"
         CLAUDE.md does not hold: phase-guard: could not load
         CLAUDE.md does not hold: `README.md`, "When the guard cannot run"

*`doctor`, 9.* For three compliant files (C-1's line in place; CRLF; the line
above the command with its comma) the `ok` row is absent. For three others
(no key; the key in the Stop object; two guard entries with one lacking it)
the `MISSING` row is absent, and `1 1` expected (one thing missing, exit 1) is
`0 0`.

    HARNESS-162 AC-5: the guard's hook object has no onFailure: the MISSING row, once, and no ok row
         expected:   MISSING  .claude/settings.json runs phase-guard.sh without "onFailure": "block": a guard that cannot start or times out lets the call run
         actual:
    HARNESS-162 AC-5: the guard's hook object has no onFailure: it is counted: `1 thing(s) missing.` and exit 1
         expected: 1 1
         actual:   0 0

*`phase-guard`, 12.* Each expects `exit 2`, empty stdout and C-2's line. Eleven
get `exit 0` and two empty streams, which is the defect. The zero-byte
`lib.sh` gets `exit 1`, as C-2's table says.

    HARNESS-162 AC-2: lib.sh missing: a Write is refused, exit 2 and C-2's line
         expected: exit 2
         stdout []
         stderr [phase-guard: could not load .claude/hooks/lib.sh, so this call was not judged and is refused. (the rest of C-2's line)
         ]
         actual:   exit 0
         stdout []
         stderr []
    HARNESS-162 AC-2: lib.sh is a directory: ...
    HARNESS-162 AC-2: lib.sh ends in a line that does not parse: ...
    HARNESS-162 AC-2: lib.sh loads and returns 3: ...
    HARNESS-162 AC-2: lib.sh is zero bytes: ...
         actual:   exit 1
         stderr [.../empty/phase-guard.sh: line 95: load_state: command not found
         .../empty/phase-guard.sh: line 100: PHASE: unbound variable
    HARNESS-162 AC-2: lib.sh missing and no story active: a Bash git status is refused too
    HARNESS-162 AC-2: a story active here and no paths.conf: a Write is refused, exit 2 and C-2's line
    HARNESS-162 AC-2: a story active here and no paths.conf: a Bash git status is refused too
    HARNESS-162 AC-2: a story active only in another worktree and no paths.conf here: a Write is refused
    HARNESS-162 AC-2: this tree idle, B active with no paths.conf: a Write into B is refused, naming B's file
    HARNESS-162 AC-2: this tree active, B active with no paths.conf: a Write into B is refused, naming B's file
    HARNESS-162 AC-2: a Bash redirect into B, legal in B's phase, is refused too, naming B's file

*`guard-equiv`, 2, and only because of `phase-guard`.* Its nested run of
`phase-guard` (HARNESS-128 AC-6) sees the same 12 failures: "exits 0" and "its
summary line reports 0 failed". They go green when `phase-guard` does.

**DV-1's number is 2.** With C-1 out of the live `settings.json`, exactly
these two fail, and nothing else in the suite (AC-6's two will have gone green):

    HARNESS-162 AC-1: the live settings.json says onFailure block, once, on the phase guard's hook and on no other
    HARNESS-162 AC-1/C-1: the live phase guard's hook object is exactly C-1's four lines, comma and all

The summary line to expect is `settings: 102 passed, 2 failed`. DV-1's
expression, applied to a scratch copy of the finished tree, gave that line,
those two titles, and a `settings.json` that `cmp` called equal to today's.

**What the tests pin, as fact.**

- `settings.json`: the guard object's inner lines, trimmed, are exactly C-1's
  four in C-1's order. No line of the file outside that object may mention
  `"onFailure"`.
- C-2's line, byte for byte with one newline, for `.claude/hooks/lib.sh`,
  `.claude/harness/paths.conf`, and at site 3 the other worktree's root as the
  call's own path spelled it, then `/.claude/harness/paths.conf`. `$owner` and
  `$HARNESS_DIR` both give that.
- The guard finds `lib.sh` in its own directory; the tests rely on it.
- doctor prints the new rows directly after `  ok       .claude/hooks/lib.sh`
  and directly before `  ok       .claude/harness/paths.conf`, with nothing
  else between. Two guard entries, one lacking the key: ONE `MISSING` row,
  counted once.
- `README.md`: the bold words start a line that follows a blank one; the five
  phrases come before the next heading; `"disableAllHooks": true` and
  `.claude/settings.local.json` share a sentence (a sentence ends at a full
  stop and a space). `CLAUDE.md`: C-8's three phrases inside the Phase lock
  section, and at most 11,300 bytes. Wrapped lines are joined first.

**Not constrained:** how the guard spells the refusal (one function or three
literals, `printf` or not), the sentinel's name, variable names, how doctor
reads the file (builtins only is C-4's rule and no new test checks it), the
rest of both paragraphs, and where in `README.md` the paragraph sits.

**Passed on arrival, and what earns each.** Scratch copies only; no live
hook file was edited. "Candidate" is a clone in the session's scratch
directory with C-1, C-2, C-4 and C-8 applied: there the new assertions of
`settings`, `doctor` and `phase-guard` all pass, `phase-guard`'s with the
fast path on and off. It is not in the tree and GREEN does not need it.

| Assertions | Earned by |
|---|---|
| AC-1's copies, 11 (`settings`) | each expects its own exact complaint; the two compliant copies expect silence, which an empty or guardless file cannot give (`0 hook object(s) run phase-guard.sh, not one`) |
| AC-6's copies, 15 (`settings`) | the same: exact complaints, by document and phrase |
| AC-6, `CLAUDE.md` at most 11,300 bytes | its two size controls, 11,300 silent and 11,301 named; `rules-trim` pins the same ceiling |
| AC-2 idle tree, no `paths.conf`: goes ahead | candidate with line 100's idle exit moved below the refusal: this assertion alone fails |
| AC-2 B idle, no `paths.conf`: goes ahead | candidate that ignores B's phase: this assertion alone fails |
| AC-2 other controls, 7: whole copy denies in RED, allows docs, allows when idle; `paths.conf` back; B's own denial; a legal write here while B is broken; the fixture premise | they show the refusals come from the missing file and not from the fixture. Whole answers are compared, so an unbuilt fixture fails them |
| AC-3 malformed, 4 (`phase-guard`) | the `exit 1` control below |
| AC-3 corpus, 99 (`guard-equiv`) | the `exit 1` control below |
| AC-5 D-2, neither row, 4 (`doctor`) | candidate doctor that prints `MISSING` whenever it did not print `ok`: exactly these four fail |
| AC-5 exit 0 on the three compliant files, 3; two preconditions | the same three files' `ok` rows are red now; the preconditions read the fixture |

**AC-3's control, run.** A copy of the guard with `lib.sh` beside it and its
last line `exit 0` made `exit 1`. The checks answer:

    empty stdin: exit 1, stdout [], stderr []
    not JSON: exit 1, stdout [], stderr []
    an empty object: exit 1, stdout [], stderr []
    no tool_name: exit 1, stdout [], stderr []
    30-allow-redirect-docs.payload (exit1): exit status 1, not 0 or 2

`01-deny-redirect.payload`, which that copy denies before its last line, is
still 0 and still denied; a payload never judged answers `no exit status`.

**The two over-eager guards and the over-eager doctor, run on the candidate:**

    FAIL HARNESS-162 AC-2: no paths.conf and no story active in any worktree: exit 0, the lock is off
    pgnew: 25 passed, 1 failed
    FAIL HARNESS-162 AC-2 control: B idle with no paths.conf is still not judged: the write into B goes ahead
    pgnew: 25 passed, 1 failed
    FAIL HARNESS-162 AC-5 (D-2): a tree with no settings.json: neither row
    FAIL HARNESS-162 AC-5 (D-2): a tree with no settings.json: and nothing counted, exit 0
    FAIL HARNESS-162 AC-5 (D-2): a settings.json none of whose commands names phase-guard.sh: neither row
    FAIL HARNESS-162 AC-5 (D-2): a settings.json none of whose commands names phase-guard.sh: and nothing counted, exit 0
    docnew: 14 passed, 4 failed

(`pgnew` and `docnew` are this story's block of each suite, run alone.)

**Expected value of every negative control.** Every assertion ran in RED: no
suite fails at import. So these are measured, and GREEN need only see them
stay green.

| Control | Limit | Measured |
|---|---|---|
| guard ending `exit 1`, malformed inputs | exit 0 | 1, all four named |
| guard ending `exit 1`, payload 30 | 0 or 2 | 1, named |
| guard ending `exit 1`, payload 01 | 0 or 2 | 0, and `deny` |
| `CLAUDE.md` size | at most 11,300 | 11,300 silent; 11,301 named |
| `onFailure` line in the guard object | exactly 1 | 0 when removed, moved or `allow` |
| `"timeout": 15,` in the guard object | exactly 1 | 0 with no comma, or at 30 |

**C-7's callers, checked again against the tree.** The list held, with two
additions, now in C-7: `.claude/tests/_spawns.sh` runs the live guard, and
`selftest-needed.test.sh` pins which suites a `CLAUDE.md` change selects.

- **Does an existing assertion run the guard on a story-active tree with no
  `paths.conf`? No.** Measured: the candidate guard, made to write a line to a
  file at each of its three refusals, under each suite that reaches the guard,
  in its form before this story. The instrument was checked first: this
  story's own 12 refusals wrote 12 lines.

    worktree: 73 passed, 0 failed | hits 0
    classify: 77 passed, 0 failed | hits 0
    spawns: 158 passed, 0 failed | hits 0
    phase-guard: 388 passed, 0 failed | hits 0

- `guard-equiv` was not instrumented: its one fixture is `make_fixture`'s,
  which copies `paths.conf`, and its nested suite is the `phase-guard` above.
- So `spawns` passes with the candidate's refusals in place, unchanged.
- `rules-trim` was run on the candidate too, with C-8's text in `CLAUDE.md`
  (11,222 bytes): `rules-trim: 259 passed, 0 failed`.

**For GREEN and GATES.**

- A LEFT document's pin has to go through `left_pin`: C-8, as amended.
- `README.md` wraps the sentence C-8 names: "permission system." is a line of
  its own, line 186. A one-line search for the whole phrase finds nothing.
- Floors at GATES: `settings`, `doctor`, `phase-guard`, `guard-equiv`, and
  `selftest-needed` too, by 4.
- `touches:` in the frontmatter does not name `selftest-needed.test.sh`; the
  `**Writes:**` line now does. The frontmatter is the orchestrator's.
- `settings.test.sh` must keep reading `CLAUDE.md` under its whole name (C-7).

**Deferred verifications: RED ran none of them, and claims none.** DV-1 needs
C-1 in the live file. DV-2 needs the user's permission and a client. DV-3 is a
statement about GREEN's diff. DV-4 needs doctor's row. DV-1's and DV-4's
expression was rehearsed on the scratch candidate, which is not the live file
and discharges neither. All four stay with GATES.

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

### R-1 (the CLAUDE.md line pin)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-23, upheld: the three lines `.claude/tests/selftest-needed.test.sh` pins at CLAUDE.md 116-118 are byte for byte the same at merge-base `1b9dc5a` and at HEAD `f8e0e57`, and sit at 121-123 now; the only change to CLAUDE.md is AC-6's five lines added at 73-77, inside `## Phase lock`, above them. The test's address is wrong, not the document.

**The claim.** The last `left_pin` of `cm096()` in
`.claude/tests/selftest-needed.test.sh` (lines 1087-1091 at `f8e0e57`),
"CLAUDE.md lines 116-118 are still the selftest-needed.sh, --suites and
--changed lines, byte for byte", fails on this story's CLAUDE.md. The
orchestrator's claim: the address is stale, the three lines are untouched.

**The reproduction** (adjudicator's own, a script outside the tree under
the session scratchpad, `h162-adj2`; the suite was not run and the
claimant's numbers were not used). `git show 1b9dc5a:CLAUDE.md`,
`git show 38107eb:CLAUDE.md` and `git show HEAD:CLAUDE.md` were written to
`base.md`, `green.md` and `head.md`; the working copy of CLAUDE.md is HEAD's
(`git diff --quiet HEAD -- CLAUDE.md` exits 0).

What changed in CLAUDE.md, `git diff -U0 1b9dc5a HEAD -- CLAUDE.md`, whole:

    @@ -72,0 +73,5 @@ form of "working around the lock" that is allowed.
    +A call refused with `blocking because onFailure is "block"` or `phase-guard:
    +could not load` was never judged. After `timed out`, make the same call again;
    +otherwise stop and tell the user: the way out is theirs, in `README.md`, "When
    +the guard cannot run".
    +

Five lines added, none removed, all inside `## Phase lock` (line 58;
the next heading, `## Two stories at once`, is at 86; `## Running things`
is at 113). Base lines 116-118 against HEAD lines 121-123, and against
HEAD lines 116-118, with `awk 'NR>=a&&NR<=b'` and `cmp`:

    base 116-118 vs head 121-123: cmp=0   cksum 2907257178 351 (both)
    base 116-118 vs head 116-118: differ: char 1, line 1   cmp=1

Where each of the three base lines sits as a whole line (`grep -nxF`),
and how many times, per commit:

    base  (1b9dc5a): 116 117 118   count 1 each
    green (38107eb): 120 121 122   count 1 each
    head  (f8e0e57): 121 122 123   count 1 each

So the address moved twice in this story: by 4 at GREEN, and by 1 more
when the diff review's round 1 reworded the paragraph from four lines to
five. A pin corrected against `38107eb` would be wrong again.

**The alternatives, judged.**

- *Put the paragraph where it moves nothing.* Not available. AC-6 and
  C-8 put the three phrases in the `## Phase lock` section, and
  `settings.test.sh` holds a control for exactly that ("C-8's text in
  another section of CLAUDE.md is not in its Phase lock section"). The
  section ends at line 85; the pinned lines are in `## Running things`.
  Any line added there moves them. Removing five unrelated lines above
  the pin to hold a number still would be editing the document to fit
  the test.
- *Is a line changed?* No: cmp 0 and one checksum, above.
- *Is the pin's purpose still served?* Yes. The fixed address adds one
  thing to the byte comparison: the three lines are adjacent, in this
  order, at a known place, so a line added or dropped in the command
  block above them is noticed. That survives a re-address. On a copy of
  HEAD's file, with the range 121-123:

    one line inserted at 119, lines 121-123 vs base: cmp=1
    line 122 deleted,        lines 121-123 vs base: cmp=1

  The pin has been re-addressed once before for the same reason
  (HARNESS-154, 160-162 to 116-118, recorded in the comment above it).
- *Any other pin broken?* None found. No other suite addresses CLAUDE.md
  or README.md by line number (searched `.claude/tests/*.test.sh` for
  `NR` ranges, `sed -n Np` and the numbers 116-118, 188, 193, 10993).
  `rules-trim`'s ceiling is 11300 bytes and HEAD's CLAUDE.md is 11252
  (10993 at base); its "16 781" pin is on `## Two stories at once`,
  which the diff does not touch. This is a search, not a run: the full
  self-test is still what says so.

**What the corrected pin names.** The address only, in three places, the
comparison untouched (`$CM_ANCHOR`, `$CM_L1`, `$CM_L2` and the `left_pin`
call as they are):

- the title: `CLAUDE.md lines 121-123 are still the selftest-needed.sh, --suites and --changed lines, byte for byte`
- the range: `awk 'NR >= 121 && NR <= 123'`
- the comment above `cm096()`, which now ends "moved from 160-162 to
  116-118": add that HARNESS-162 moved them from 116-118 to 121-123,
  because C-8's five lines went into `## Phase lock`.

The three lines at HEAD, first 60 characters of each:

    121:bash scripts/selftest-needed.sh  # does this story's diff to
    122:bash scripts/selftest-needed.sh --suites   # which suites th
    123:SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run e

The numbers hold only while CLAUDE.md is HEAD's `f8e0e57` text. If this
return to RED, or anything after it, adds or removes a line above 121,
take the range again from the file before closing.

**What was wrong, and how it was found.** The last `left_pin` of `cm096()`
asserted that CLAUDE.md lines 116-118 are the `selftest-needed.sh`,
`--suites` and `--changed` lines, byte for byte. The lines were intact; the
address was stale. The suite run that `--floors` names at GATES -> REVIEW
found it, 1580 passed and 1 failed: GREEN never reran this suite after
CLAUDE.md grew.

**What it asserts now.** The same three lines, byte for byte, at CLAUDE.md
121-123. Three places changed, all in `cm096()` and the comment above it: the
title, the `awk` range, and the comment, which records this move. The
comparison, every other assertion and the floor (1581) are untouched.
Checked before the edit: `cksum` of 116-118 at `1b9dc5a` and of 121-123 in
the working copy are both `2907257178 351`.

**The probe.** The corrected pin is green on its first run, so one line was
inserted above the three, through `scripts/mutate.sh`, which moves them to
122-124 unchanged (checked first on a scratch copy, same `cksum`):
`bash scripts/mutate.sh CLAUDE.md '119s/$/\nprobe line/' -- bash scripts/selftest.sh selftest-needed`.
Extracts of its output; the one `FAIL` assertion is the whole of the red, and
the adjacent pin (the code block closing into the `mutate.sh` exists
paragraph) stayed green:

    === mutate: CLAUDE.md (1 line(s) changed by 119s/$/\nprobe line/) ===
      120 + probe line
    FAIL CLAUDE.md lines 121-123 are still the selftest-needed.sh, --suites and --changed lines, byte for byte
         expected: bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
         bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         actual:   bash scripts/selftest.sh         # the harness's own tests (bash + git only)
         bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
         bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
    selftest-needed: 1580 passed, 1 failed
    FAIL selftest-needed  did 1580 units of work, below the floor of 1581 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/CLAUDE.md.20261224T035042Z.2194.bak) ===

The floor line follows from the one failure: the floor counts passes.

**The clean run**, after the restore, recorded with `bash scripts/attest.sh --
bash scripts/selftest.sh selftest-needed` (329 s, log
`.claude/state/attest-logs/20261224T035733Z.105.log`), then the `settings`
suite and `bash scripts/mutate.sh --check`:

    selftest-needed: 1581 passed, 0 failed
    last:     1 harness suite(s) passed.
    settings: 104 passed, 0 failed
    mutate: no stranded mutation; nothing of a previous run is in the tree.

**GREEN was a no-op.** No source, config or document changed after the return:
`git diff --stat HEAD -- . ':!docs' ':!.claude/tests'` printed nothing, the
attested `selftest-needed` run above was still `fresh` when the
orchestrator checked it, and the full gate run closed it:

    exit:     0
    result: pass (0 ran, 7 unconfigured, 0 known)

## Diff review

### Diff review, round 1 (2026-12-23)

What this change does: the phase guard used to let a call run when it could not load `lib.sh` or `paths.conf`; it now refuses with exit 2 and one line on stderr. `settings.json` gives the guard's hook `"onFailure": "block"`, so the client refuses a call whose guard cannot start, times out or crashes. `doctor.sh`, `README.md` and `CLAUDE.md` carry the way out for the case where the guard cannot print it.

**What I checked and found sound**

- **`exit 2` ends the hook at every call site.** `could_not_load` is called at top level (lines 102, 111) and inside `check_path` (162). `check_path` is called at 245 and 246, and at 355, 361 and 365 inside a `while ... done <<< "$CANDIDATES"` loop. That loop is fed by a here-string, not a pipe, so it runs in the main shell. The suite pins both routes into site 3 (a Write and a Bash redirect into the other worktree).
- **No new exit status other than 0 or 2.** The guard does not use `set -e`. `lib.sh` and the guard have no array expansion that `set -u` could trip on older bash. `lib.sh` has no top-level `exit`. `deny` still exits 0 with JSON on stdout; a C-2 refusal prints nothing on stdout.
- **Other hooks.** `inject-state.sh`, `gate-reminder.sh` and `statusline.sh` are unchanged, and nothing outside the guard calls `check_path`, `judge_path` or `could_not_load`.
- **Refresh.** `refresh-harness.sh` copies `settings.json` and the hooks whole (lines 310, 445), so a consumer gets the guard and the setting together. `settings.local.json` is gitignored, so the way out cannot be committed by accident.
- **Doctor's parser.** On the real file it prints `ok`. On a one-line file, `"onFailure":"block"` without the space, `"onFailure": "allow"`, a setting-less guard object beside another hook that has the key, and a nested object before the key, it prints `MISSING`. Finding 6 is the one layout that reads `ok` wrongly.

**The four questions the work left**

1. `CLAUDE.md` against `README.md` on a timeout: finding 1.
2. An empty or garbled `paths.conf`: finding 3.
3. **`git checkout -- .claude/hooks .claude/settings.json`: no finding.** That step is only in Contract C-9, as a build-time instruction; `README.md` does not contain it. The published way out is doctor, restart, then `"disableAllHooks": true` in `.claude/settings.local.json`. That file is not committed and is read by the client, not the guard, so it works when the committed state is itself the broken one. A restore to the last commit would not help in that case, and nobody is told to rely on it.
4. **DV-4's exit code: no finding; I agree with the adjudication.** Doctor's early exit at `scripts/doctor.sh:292-297` returns 0 before the count is read and treats every integrity row alike. AC-5 holds on a configured fixture. The follow-up story is the right place.

**Must fix:**

1. **`CLAUDE.md` tells the model to stop on a timeout that `README.md` says to retry** (`CLAUDE.md:73-75`)
   - **What this is:** The paragraph every agent has in context, saying what to do when a call is refused because the guard could not run.
   - **Problem:** It says any refusal holding `blocking because onFailure is "block"` means stop and tell the user. A timeout's message holds those words too (`timed out; blocking because onFailure is "block"`). `README.md` and Contract C-9 say to make that call again, and the audit measured about two timeouts per story.
   - **Fix:** Reword the paragraph in `CLAUDE.md`, keeping AC-6's three phrases. For example: "A call refused with `blocking because onFailure is "block"` or `phase-guard: could not load` was never judged. After `timed out`, make the same call again; otherwise stop and tell the user: the way out is theirs, in `README.md`, "When the guard cannot run"." That is 257 bytes against today's 227, so the file goes from 11,222 to 11,252 of 11,300. No test changes: the suite's control text is its own copy.
   - **If we skip it:** Every agent that follows `CLAUDE.md` as written halts its story about twice per story on a loaded host, for a refusal that a retry clears.
   - **Route:** GATES

**Should fix:**

2. **Doctor says `ok` for a `lib.sh` the guard refuses to load** (`scripts/doctor.sh:123-131`)
   - **What this is:** Doctor's row per hook file, which the guard's own refusal sends the user to ("`bash scripts/doctor.sh` names what is missing or broken").
   - **Problem:** Doctor only runs `bash -n`. A zero-byte `lib.sh`, or one cut to its first 30 lines, parses. Measured on a copy: the guard exits 2 with `could not load .claude/hooks/lib.sh`, and doctor prints `ok       .claude/hooks/lib.sh`.
   - **Fix:** In `scripts/doctor.sh`, give `lib.sh` the guard's own test: after `bash -n`, print `BROKEN` when no line defines `story_section`. Use builtins, as the rest of that block does. Add the two cases to `.claude/tests/doctor.test.sh`. The pinned address in `.claude/tests/sigpipe.test.sh` moves again, and the floors in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` rise.
   - **If we skip it:** In the case PO decision D-1 added, the user is locked out, runs the one tool the message names, and is told everything is fine.
   - **Route:** RED

3. **An empty or cut-short `paths.conf` turns the test freeze off, silently** (`.claude/hooks/phase-guard.sh:111`, `:162`)
   - **What this is:** The guard's check that its path rules exist, which is `[ -f ... ]` only. This is AC-2's "no `.claude/harness/paths.conf`".
   - **Problem:** With no rule matching, `classify` answers `source` for every path. Measured on a copy with a story in GREEN: a Write and a Bash redirect to `tests/a.test.ts` are denied with the real file, and exit 0 in silence with a zero-byte file, its first 300 bytes, or garbage. Doctor prints `ok       .claude/harness/paths.conf` for all three. This is older than the story and the diff does not make it worse.
   - **Fix:** A question for the user on AC-2: widen it now to "holds no rule line", or take a follow-up story. I recommend the follow-up. "No rule at all" is easy to detect, but a file cut short part-way still has rules and needs an end marker or a count, which is a design of its own. Either way the change is in `.claude/hooks/phase-guard.sh`, `scripts/doctor.sh` and `.claude/tests/phase-guard.test.sh`.
   - **If we skip it:** A truncated write to `paths.conf` leaves test files editable in GREEN and GATES with no message anywhere, which is the same hole this story closes for a missing file.
   - **Route:** AMEND

4. **Nothing says the lock is off once `disableAllHooks` is left in** (`scripts/doctor.sh:158-163`)
   - **What this is:** The `ok` row doctor prints for the setting, and the way out that tells the user to add `"disableAllHooks": true` and take it out afterwards.
   - **Problem:** With that line still in `.claude/settings.local.json`, doctor prints `ok ... a phase guard that cannot run blocks the call`. Measured on a copy. No hook runs at all in that state, and `disableAllHooks` appears in no other script.
   - **Fix:** In `scripts/doctor.sh`, read `.claude/settings.local.json` and print a counted row when it holds `"disableAllHooks": true`. Add the case to `.claude/tests/doctor.test.sh`. If HARNESS-163 already catches a session whose guard never ran, declining this with that reason is fair; I did not confirm that it does.
   - **If we skip it:** A user who forgets the last step of the published way out works with the lock off indefinitely, and the tool they were sent to says the guard is protected.
   - **Route:** RED

5. **The "cut short where it still parses" half of the sentinel has no test** (`.claude/hooks/phase-guard.sh:99-102`)
   - **What this is:** The `declare -F story_section` check, which is right only while `story_section` is the last function `lib.sh` defines.
   - **Problem:** I changed the sentinel to `set_harness_root` on a copy. The zero-byte case is still refused, so every pinned assertion would pass, while a 30-line `lib.sh` gives exit 1 and two "command not found" lines. Nothing fails either when a later story adds a function below `story_section`.
   - **Fix:** In `.claude/tests/phase-guard.test.sh`, add the 30-line case from C-2's table, and one assertion that the last function defined in `.claude/hooks/lib.sh` is `story_section`.
   - **If we skip it:** The next function appended to `lib.sh` quietly weakens the check, and a cut-short library is refused only by a client that honours `onFailure`.
   - **Route:** RED

**Nice to have:**

6. **Doctor reads `ok` for one layout where the key is in the wrong place** (`scripts/doctor.sh:146`)
   - **What this is:** The parser's reset of "seen the key", which fires only on a line that is exactly `{`.
   - **Problem:** With `"onFailure": "block",` at the matcher level and the hook object opened as `"hooks": [ {`, doctor prints `ok`, although the key is not in the hook object. Measured on a copy. C-4 says any other layout reads `MISSING`.
   - **Fix:** In `scripts/doctor.sh`, reset on any line that ends in `{` while outside a guard object. Add the case to `.claude/tests/doctor.test.sh`.
   - **If we skip it:** A hand-edited consumer file can be reported as protected when it is not. The shipped file is not affected.
   - **Route:** RED

7. **`README.md` does not name the one cause that was measured** (`README.md:197-203`)
   - **What this is:** The bullet for `failed; blocking ...` on every call, which says doctor "names a missing or broken hook file".
   - **Problem:** The audit's cause was `$CLAUDE_PROJECT_DIR` naming a worktree that had been removed. In that case every hook file in the tree the user is standing in is present, so doctor prints all `ok`.
   - **Fix:** One clause in `README.md`: if doctor reports nothing, the folder the session started in may be gone (a removed worktree), and restarting Claude Code is the repair.
   - **If we skip it:** The user still gets there, because "restart Claude Code" is the next step; they just spend a moment on a doctor run that shows nothing wrong.
   - **Route:** GATES

Not checked: macOS bash 3.2 and Linux (this host is Git Bash 5.x only); the client's own behaviour beyond DV-2's pasted results; the suites, which I read but did not run; whether HARNESS-163 covers finding 4; and whether the client offers a PowerShell tool, which the guard's matcher (`Write|Edit|MultiEdit|NotebookEdit|Bash`) would not cover, a gap older than this story.

Verdict: fix 1 first.

**What was done with round 1 (orchestrator, 2026-12-23).**

- 1 and 7 (GATES): fixed in one `feature-developer` dispatch.
- 2, 5 and 6 (RED, Should-fix and Nice-to-have): declined here and moved to
  a follow-up story, the user's decision of 2026-12-23. The shipped files
  behave correctly today.
- 3 (AMEND): put to the user, who chose a separate story. No criterion
  changes, so no `## Amendments` entry.
- 4 (RED, Should-fix): declined. HARNESS-163 (planned) makes `phase.sh set`
  refuse, and doctor say so, when the guard has not run in the session,
  whatever turned it off.

### Diff review, round 2 (2026-12-23)

What this change does: since round 1, `CLAUDE.md` tells an agent to make a timed-out call again and to stop for every other "guard could not run" refusal, and `README.md` names the removed-worktree cause when doctor finds nothing wrong. The line pin in `.claude/tests/selftest-needed.test.sh` moves from 116-118 to 121-123, with the comparison untouched.

**What I checked and found sound**

- **Round 1, finding 1 is fixed.** `CLAUDE.md:73-76` is word for word the text round 1 proposed. AC-6's three phrases are still in `## Phase lock` once the lines are joined as `part_of` joins them: `blocking because onFailure is "block"`, `phase-guard: could not load` (split over 73-74) and `` `README.md`, "When the guard cannot run" `` (split over 75-76). The file is 11,252 bytes of 11,300.
- **Round 1, finding 7 is fixed.** `README.md:201-203` adds the removed-worktree sentence. C-8's five README phrases are all still there, and `"disableAllHooks": true` and `.claude/settings.local.json` are still in one sentence, as `readme_way_out` cuts sentences (at a full stop followed by a space).
- **R-1's pin.** Lines 121-123 of HEAD's `CLAUDE.md` are the `selftest-needed.sh`, `--suites` and `--changed` lines. The diff changes the title, the `awk` range and the comment, and nothing in the comparison. The comment's "five lines" matches `git diff -U0`.
- **The four cases, across `CLAUDE.md`, `README.md`, the guard's message and doctor's `ok` row.**
  - *Timed out once:* `CLAUDE.md` says make the same call again; `README.md` says run the call again; C-9 says the same. The guard prints nothing in this case. They agree.
  - *Timed out repeatedly:* no text covers it. Finding 1.
  - *Failed on every call:* `CLAUDE.md` says stop and tell the user; `README.md` gives doctor, restart, the removed worktree, then `disableAllHooks`; doctor's `ok` row gives restart, then `disableAllHooks`, then repair. They agree, and the order is the same in each.
  - *Could not load:* the guard says do not retry, tell the user, doctor, `disableAllHooks`; `CLAUDE.md` says stop and tell the user. They agree. The guard's message does not hold the words `timed out`, so the retry clause cannot catch it. One wrinkle in `README.md`: finding 2.
- **Round 1's Must fix list was complete.** I re-read the diff of `.claude/hooks/phase-guard.sh` and `.claude/settings.json` against `main` and found no new defect. The other files that mention `onFailure`, `could not load` or `disableAllHooks` are the three suites and `scripts/doctor.sh`; no agent definition, command, skill or `procedure.md` holds a competing instruction.

**Should fix:**

1. **Nothing bounds the retry after a timeout** (`CLAUDE.md:74`)
   - **What this is:** The clause round 1 added: "After `timed out`, make the same call again".
   - **Problem:** A guard that hangs on every call (a stalled disk, a loop in a damaged `lib.sh` that still defines `story_section`) gives `timed out; blocking ...` every time. `CLAUDE.md` then says to retry each one, with no end; `README.md` describes a timeout only "on one call" and gives no step for a second. An agent following the text spends 15 seconds per attempt and never reaches "stop and tell the user".
   - **Fix:** In `CLAUDE.md`, add one word: "make the same call again, once;" (6 bytes, 11,258 of 11,300; no line is added, so the 121-123 pin holds). In `README.md`, end the timeout bullet with "If the same call times out again, treat it as the next case." Neither touches a pinned phrase.
   - **If we skip it:** On the one failure where every call times out, the agent loops until the user notices, and the user has no written step for it. A single timeout on a busy machine is unaffected.
   - **Route:** GATES

**Nice to have:**

2. **`README.md` now sends a "could not load" reader toward the removed-worktree cause** (`README.md:207-208`)
   - **What this is:** The last bullet, "`phase-guard: could not load ...`: the same, and the message names the file", where "the same" is the bullet above it.
   - **Problem:** That bullet now says that when doctor reports nothing missing or broken, the session's folder may be gone and a restart is the repair. For a refusal that names another worktree's `paths.conf` (AC-2's third case), doctor run in the session's tree reports everything `ok`, the folder is not gone, and a restart repairs nothing. The same holds for a cut-short `lib.sh` until the follow-up story to round 1's finding 2 lands.
   - **Fix:** In `README.md`, make the bullet: "`phase-guard: could not load ...`: the message names the file, in the tree it belongs to. Restore that file; the rest is the same." No pinned phrase changes.
   - **If we skip it:** The user loses one restart, then reaches `disableAllHooks`, which does work. The file they need is already in the message.
   - **Route:** GATES

Not checked: the suites were read, not run (R-1's pasted runs are the evidence for `selftest-needed` 1581/0 and `settings` 104/0); the client's exact refusal words when `$CLAUDE_PROJECT_DIR` names a removed folder, which the README sentence relies on and only the audit observed; macOS and Linux.

Verdict: Ship.

**What was done with round 2 (orchestrator, 2026-12-23).** Both findings are
one-line wording fixes to text this story wrote, so both were made before the
self-test, in one `feature-developer` dispatch, and round 3 reviews them.

### Diff review, round 3 (2026-12-23)

What this change does: commit `1f7a1bb` makes the two wording fixes round 2 asked for. `CLAUDE.md` now says to make a timed-out call again "once", and `README.md` says what to do when the same call times out a second time and tells a "could not load" reader to restore the file the message names. Apart from the story file, nothing else changed since `6e65464` (`CLAUDE.md` 3 lines, `README.md` 3 lines).

**What I checked and found sound**

- **Round 2, finding 1 is fixed.** `D:\agentic-dev-harness\CLAUDE.md:73-76` reads "After `timed out`, make the same call again, once; otherwise stop and tell the user". `D:\agentic-dev-harness\README.md:197` adds "If the same call times out again, treat it as the next case." Both are the text round 2 proposed.
- **Round 2, finding 2 is fixed.** `README.md:208-209` reads "the message names the file, in the tree it belongs to. Restore that file; the rest is the same."
- **The five cases, read as an agent and as the user.**
  - *Timed out once:* `CLAUDE.md` says make the same call again, once; `README.md` says run the call again. They agree.
  - *Timed out again:* the one retry is spent, so `CLAUDE.md`'s "otherwise stop and tell the user" applies. `README.md` sends the user to the "cannot start" bullet: doctor, restart, the removed worktree, then `disableAllHooks`. Doctor's `ok` row gives the same order (restart, `disableAllHooks`, repair). No loop is left.
  - *Failed on every call:* unchanged since round 2, and still in agreement across `CLAUDE.md`, `README.md` and doctor's `ok` row.
  - *Could not load, this tree:* the guard's message (`.claude/hooks/phase-guard.sh:94`) says "Do not retry it ... tell the user". It does not hold the words `timed out`, so the retry clause cannot catch it. The message names a relative path (`.claude/hooks/lib.sh` or `.claude/harness/paths.conf`), which a reader takes as the tree they are in, correctly.
  - *Could not load, another worktree's file:* `phase-guard.sh:162` passes the full path (`$HARNESS_DIR/paths.conf`), so the message does name the file in the tree it belongs to, as the README now says. The reader is no longer sent to the removed-worktree cause first.
- **AC-6 / Contract C-8 phrases, as `.claude/tests/settings.test.sh` reads them.** `part_of` joins lines with one space. In `CLAUDE.md`'s `## Phase lock` section the three phrases are present: `blocking because onFailure is "block"` (line 73), `phase-guard: could not load` (split over 73-74) and `` `README.md`, "When the guard cannot run" `` (split over 75-76). In `README.md`'s paragraph the four phrases are present (`blocking because onFailure is "block"`, `phase-guard: could not load`, `bash scripts/doctor.sh`, `restart Claude Code`), and `"disableAllHooks": true` with `.claude/settings.local.json` are still in one sentence as `readme_way_out` cuts them. Neither new sentence falls inside that sentence.
- **Size.** `CLAUDE.md` is 11,258 bytes, under the 11,300 ceiling (`H162_CM_CEIL`).
- **The line pin.** `CLAUDE.md` lines 121-123 are the `selftest-needed.sh`, `--suites` and `--changed` lines, as `.claude/tests/selftest-needed.test.sh:1088-1090` pins them. The fix reflowed three lines into three, so no line moved.

No findings.

Not checked: the suites were read, not run (suites are running in this worktree and the brief forbids it), so "the phrases match" is my reading of `part_of`, `lacks` and `readme_way_out` against the text, not a pasted pass; the client's own behaviour on a second timeout; macOS and Linux.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-24T04:14:08Z
    commit: 1f7a1bb
    tree:   1dcdba146af1071c13bf010d5d2441930297ad18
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


- Planned 2026-12-08 from the runtime audit, round 2, group A (HK2-4,
  HK2-5). Per-run cost added: 0 processes per hook call (AC-4); a handful
  of assertions in three suites that already run.
- Not to be started until HARNESS-161 has closed and written its word
  here.
- Chosen at planning, and the user's to overrule before RED: only the
  phase guard fails closed. A prompt hook that fails closed would make the
  failure impossible to miss and the session impossible to use.
- **HARNESS-161: confirmed as planned.** On client 2.1.335,
  `"onFailure": "block"` refused the call in all three failure modes, and
  each twin without it let the call run.
  - Carry into RED: when the guard cannot start, the model sees the
    client's message (`[command hook N]: failed; blocking because onFailure
    is "block"`), not the guard's.
  - So the way out (restart the client, or `disableAllHooks` in
    `.claude/settings.local.json`) has to be in the documentation and in
    `doctor.sh`, not only in the guard's own refusals.
  - Evidence: `docs/wiki/audits/hook-failures-2026-12-08.md`, sections 2
    and 3.
- **Re-planned 2026-12-23 at `1b9dc5a`** by a `lead-po` dispatch on the
  PLANNED row, from inside `/advance-story`. It wrote C-0, C-8 and C-9,
  rewrote C-1 to C-7 and the deferred verifications, and changed no
  acceptance criterion. Everything it measured was on copies in the
  session's scratch directory; the live guard, `lib.sh`, `paths.conf`
  and `settings.json` were only read.
- **Decided by the user, 2026-12-23, before RED: yes to both.**
  1. AC-6 added: the way out in `README.md` and `CLAUDE.md` (C-8).
  2. AC-2 gained its sentence on a write into another worktree (C-2, site 3).
- **PO decisions made at planning, inside the criteria as written; the
  user may overrule any before RED.**
  - **D-1.** "Fails to load" (AC-2) includes a `lib.sh` that loads with
    status 0 and without its functions: zero bytes, or cut short where
    it still parses. One builtin detects it. Without it that guard
    exits 1, which only a client that honours `onFailure` refuses.
  - **D-2.** doctor prints neither row for a tree with no
    `settings.json` or no guard entry. Printing `MISSING` there would
    turn doctor's exit status to 1 on every fixture of `worktree` and
    `doctor`, and the row's text would be false: nothing "runs
    `phase-guard.sh` without" the key.
  - **D-3.** GREEN, not RED, moves the one line address in
    `sigpipe.test.sh`: the number is the line count of GREEN's doctor
    block, which does not exist in RED.
  - **D-4.** DV-2 is cut to what HARNESS-161 did not already observe,
    and may be waived by the user.
- **No epic.** `epic:` is empty, so there is no done-when to check
  these criteria against.
- **Local time, this host, 2026-12-23, each suite alone and nothing
  else running** (the same suites take several times longer on a loaded
  host): `floors` 5 s, `settings` 11 s, `spawns` 30 s, `doctor` 39 s,
  `phase-guard` 188 s, `guard-equiv` more than 300 s (stopped by the
  planner's own limit, not measured to its end; it runs `phase-guard`
  again inside itself), `sigpipe` more than 300 s (stopped the same
  way).
  - **RED:** the four suites it writes into (`settings`, `doctor`,
    `phase-guard`, `guard-equiv`), once each, is 10 minutes or more;
    allow 25 for a second pass. `guard-equiv` is the long one: run it
    once the other three say what they should. RED has no reason to run
    `spawns` or `sigpipe`.
  - **GREEN:** those four, plus `spawns`, `sigpipe` and `floors`, once
    each after the last edit: 20 minutes or more, of which `guard-equiv`
    and `sigpipe` are at least 10. Then the closing
    `bash scripts/gates.sh`, which is seconds here (every gate is
    unconfigured) once it leaves the queue.
  - **GATES:** DV-1, DV-3 and DV-4 together are about a minute; DV-2 is
    five calls. The pre-PR `SELFTEST_JOBS=4 bash scripts/selftest.sh
    --changed` is the cost: the paths in `touches` are named by roughly
    20 of the 38 suites (a grep over the suites, not the script's own
    answer), `gates`, `attest`, `refresh`, `mutate` and `rules-trim`
    among them. Not measured; with C-1 live, call nothing else while it
    runs (C-9).
- **Traps, for whoever writes into this file next.**
  - An adjudication record is read only in the form `(resolved
    claude-fable-5-2)`: the model id, not its display name.
  - No deferred verification here lists test titles, and RED's titles
    are RED's. A closed list of allowed titles failed a DV in
    HARNESS-172 over one title that began `AC-1 control:`.
  - A line that begins with two hashes and a space is read as a section
    heading even inside a fence. Do not paste one into any section.
  - In `## Deferred verifications` a fence or a line indented by exactly
    four spaces is read as a pasted result. The commands there are
    inline for that reason; paste results as blocks, and nothing else.
  - `VERSION` is 181 today. This story takes the next free number at
    GREEN, 182 unless another story merges first.
  - A floor is raised in `floors.conf` and in `floors.test.sh` in one
    commit, to the executed counts GATES reads off each suite's summary
    line. `settings`, `phase-guard`, `guard-equiv` and `doctor` gain
    assertions here.
- **RED verified by the orchestrator, 2026-12-23.** `attest.sh check` said
  `fresh` for all six recorded runs, so none was re-run. The logs name 25
  failing `HARNESS-162` assertions (`settings` 4, `doctor` 9, `phase-guard`
  12) and the two in `guard-equiv` that nest `phase-guard`; the diff of all
  five suites was read. The criteria match the PLANNED commit. The dispatch
  edited `selftest-needed.test.sh`, which its brief did not list: accepted,
  because `settings` now reads `CLAUDE.md` and that suite pins who does.
  `touches:` names it now.
- **Local time, loaded host:** the five suites took 47 minutes, not the 10 to
  25 planned: `guard-equiv` 1143 s, `selftest-needed` 771 s, `phase-guard`
  758 s. GREEN should run each once, after its last edit.
- **GREEN verified by the orchestrator, 2026-12-23.** Part one (guard, doctor,
  the `sigpipe` address) was committed as 6c0f095 before the setting existed;
  part two did the documents and floors first and `settings.json` last, a
  deliberate change from C-9's order. Records read `fresh`: the four guard
  suites at part one (`phase-guard` 414, `guard-equiv` 453, `spawns` 158,
  `sigpipe` 91, 0 failed; 359 s side by side) and the closing gate run (exit 0,
  0 gates ran, 7 unconfigured, so the suites are the evidence). `settings` had no
  record and was run again by the orchestrator: 104 assertions, passed. The
  part-one suites were not rerun on the final tree; the pre-PR self-test is
  their first run there, and `selftest-needed`'s.
- **Refused calls under the new setting so far: 0**, timed out or failed.
- **For the diff review to judge:** `CLAUDE.md`'s paragraph (C-8's text) says
  any `blocking because onFailure is "block"` refusal means stop and tell the
  user, while `README.md` and C-9 say a single `timed out; blocking ...` is
  retried unchanged. `CLAUDE.md` has 78 bytes left. Also: an empty or garbled
  `paths.conf` still passes the `-f` check; the criteria name only a missing one.
- **Adjudication, 2026-12-23 (DV-4's exit code): upheld.** `fable` (resolved
  claude-fable-5-2), on the ADJUDICATE row; the claim is the orchestrator's.
  Reproduced on nine scratch trees of my own (this tree's `scripts/`, hooks,
  harness files and `settings.json`, each its own git repository), without the
  live file being touched. Doctor's exit status follows `project.conf`, not
  the row: with no gate or task command it prints `project.conf has no
  commands` and exits 0 whatever `Harness integrity` counted; with one command
  the same `MISSING` row gives `1 thing(s) missing.` and exit 1. A different
  row, a deleted `.claude/hooks/gate-reminder.sh`, behaves the same way, and
  does so on the merge-base's `doctor.sh` (`1b9dc5a`) too, so the early exit
  is older than this story and treats every integrity row alike; `git log -L`
  on it reaches `c2c5b66`, which moved the CI check above that exit and
  asserted text only there. AC-5 holds as frozen: the row is printed whole,
  the `ok` row is absent, and `missing` is incremented, which the suite pins
  as `1 thing(s) missing.` and exit 1 on a fixture that has a command. C-4's
  "so doctor exits 1" is true of a tree with a command and was written
  without the unconfigured case in view; no acceptance criterion changes, so
  no `## Amendments` entry. **Read DV-4 on this repository as:** the `MISSING`
  line whole, no `ok` row, and exit 0 under `project.conf has no commands`,
  because this repository's `project.conf` has no command; exit 1 is the
  expectation only where one exists, and the suite's fixture is where that is
  shown. What is not satisfied anywhere in this repository, and is not this
  story's to fix: in an unconfigured tree, the template's own state, no
  caller can observe any integrity count, this row's included. That wants its
  own story (the early exit honouring `$missing`), since it changes the exit
  status of rows this story does not own.

    tree (project.conf / settings / doctor.sh)      exit  rows
    unconf-set          none / C-1 present / HEAD     0    ok row; "project.conf has no commands"
    unconf-noset        none / C-1 removed / HEAD     0    MISSING .claude/settings.json runs phase-guard.sh without "onFailure": "block": ...; no ok row; "project.conf has no commands"
    conf-set            1 gate / C-1 present / HEAD   0    ok row
    conf-noset          1 gate / C-1 removed / HEAD   1    same MISSING row; no ok row; "1 thing(s) missing."
    unconf-nohook       none / hook deleted / HEAD    0    MISSING  .claude/hooks/gate-reminder.sh; "project.conf has no commands"
    conf-nohook         1 gate / hook deleted / HEAD  1    MISSING  .claude/hooks/gate-reminder.sh; "1 thing(s) missing."
    unconf-nohook-base  none / hook deleted / 1b9dc5a 0    MISSING  .claude/hooks/gate-reminder.sh; "project.conf has no commands"
    conf-nohook-base    1 gate / hook deleted / 1b9dc5a 1  MISSING  .claude/hooks/gate-reminder.sh; "1 thing(s) missing."
    unconf-noset-base   none / C-1 removed / 1b9dc5a  0    neither row; "project.conf has no commands"

- GATES (2026-12-23): GREEN's full gate run stands, tree 99c7cd126459e830f4abb4d0c5fcb5268e11aa72; not run again.
- GATES: no real call was refused by the live guard while the four verifications ran.
- GATES -> REVIEW, first attempt (2026-12-23). The suites `--floors` names,
  one after another: settings 104/0, floors 9/0, doctor 202/0, phase-guard
  414/0, guard-equiv 453/0, selftest-needed **1580 passed, 1 failed** (the
  pin on `CLAUDE.md` lines 116-118; see `## Regressions`, R-1). The
  `--changed` run was not started on that tree. No call was refused.
- Finding 1's fix rewords C-8's `CLAUDE.md` paragraph: after `timed out`, make
  the same call again; otherwise stop and tell the user. C-8's three phrases
  are unchanged. The file is 11,252 bytes and the paragraph four lines.
- GATES (2026-12-23, after R-1): GREEN's full gate run stands, tree 1dcdba146af1071c13bf010d5d2441930297ad18; not run again.
- GATES -> REVIEW, second attempt (2026-12-23). The `--floors` suites after R-1, one after another: selftest-needed 1581/0 (R-1's attested run; `CLAUDE.md` was reworded once more after it, three pinned lines unmoved), and:

    floors rc=0 4 s | floors: 9 passed, 0 failed
    doctor rc=0 42 s | doctor: 202 passed, 0 failed
    phase-guard rc=0 190 s | phase-guard: 414 passed, 0 failed
    guard-equiv rc=0 331 s | guard-equiv: 453 passed, 0 failed
    settings: 104 passed, 0 failed  (on round 2's wording)

- The full gate run was made again after round 2's wording fixes; exit 0.
- Pre-PR self-test (2026-12-23), once, alone; no call was refused while it ran:

    selftest: --changed — 19 of 38 suite(s) selected: attest doctor floors grep-count guard-equiv lib mutate phase-guard refresh reporting rules-trim run-queue security-audit selftest-needed settings shipped-docs sigpipe story worktree
    exit:     0
    duration: 664s
    last:     19 harness suite(s) passed.
- REVIEW -> DONE (2026-12-23). PR #256 merged as 34c1c36; no review comments, so no REVIEW dispatch. CI: `boundaries` 5 s (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51508945055), `gates` 2m48s, of which the self-test 2m44s, all 38 suites (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51508945068). The workflows set no job timeout, and nothing in the log reports one.
- Follow-ups not yet in the backlog: (a) doctor's early exit 0, its `ok` for a cut-short `lib.sh`, the missing test for that file, and the one misread layout (diff review round 1, findings 2, 5, 6; DV-4's adjudication); (b) a damaged `paths.conf` (finding 3).
