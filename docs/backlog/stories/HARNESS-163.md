---
id: HARNESS-163
title: phase.sh set refuses to move a story when the phase guard did not run before it
slug: phase-sh-set-refuses-to-move-a-story-whe
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-163-phase-sh-set-refuses-to-move-a-story-whe
depends_on: [HARNESS-161]      # true ordering: HARNESS-161 found what a script can know about its session, which decided where the stamp lives; it is DONE. HARNESS-162 shared phase-guard.sh, doctor.sh and their suites and has merged (release 182). The floors files and VERSION are shared with the rest: collisions, which touches: declares
touches: [.claude/hooks/phase-guard.sh, scripts/phase.sh, scripts/doctor.sh, .claude/state/README.md, .claude/tests/_lib.sh, .claude/tests/phase-guard.test.sh, .claude/tests/phase.test.sh, .claude/tests/spawns.test.sh, .claude/tests/doctor.test.sh, .claude/tests/settings.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the phase, phase-guard, spawns, doctor and settings suites, which CI runs in full on the PR (gates.yml, selftest.sh --ci)
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Defects found on the
way": HK2-5. In one worktree every hook call exited 127 from 2026-12-01 to
12-04. The phase lock did not run for about 1,800 calls, stories moved
through their phases the whole time, and nothing said so. `doctor.sh`
checks that the hook files exist and parse; it is run on request, and the
hook in that tree passes it today.

**The idea.** The scripts the lock protects check that the lock was
awake. `bash scripts/phase.sh set <id> <PHASE>` is run through the Bash
tool at every phase change, and the guard is a PreToolUse hook on Bash, so
in a working session the guard has always run moments before `phase.sh`
does. The guard leaves a stamp; `phase.sh set` refuses when the stamp is
missing or old. It needs no hook to be working: it is the absence of the
hook's trace, read by a script that runs anyway.

**What is left for it to catch, now that HARNESS-162 has merged
(release 182).** That story made a guard that fails, times out or cannot
load refuse the call. It cannot see a guard that was never asked to run.
Four such states, each with its evidence:

- **No command hook configured at all.** On 2026-12-01 the session ran
  for 4.5 hours with 101 guarded calls and no hook record of any kind
  (`docs/wiki/audits/hook-failures-2026-12-08.md`, Evidence 2, "A third
  state"). `onFailure` belongs to a hook that is configured.
- **`"disableAllHooks": true` left in `.claude/settings.local.json`.**
  It is the way out HARNESS-162 publishes for a guard that cannot start,
  in `README.md`, in the guard's own refusal and under doctor's `ok` row.
  With the line left in, no hook runs and doctor still prints `ok` for
  the setting. HARNESS-162's diff review raised it (round 1, finding 4)
  and it was declined there by name: this story is what catches it.
- **A client that ignores `onFailure`**, or a project whose
  `settings.json` has not yet been given the line (HARNESS-162,
  `## Out of scope`).
- **A session started in a folder that is not this repository**, which
  then drives the tree with `cd`: that folder's settings run no guard.

In each, `phase.sh set` is still run, by the Bash tool, and finds no
fresh stamp.

**What it does not do, said plainly.**
- It does not notice a single guard call that failed between two that
  ran. That is HARNESS-162's, and it is merged.
- It is not proof against an agent that wants to defeat it: the stamp is
  a file. It is a check against an accident nobody saw.
- It sees nothing until the next phase change. Writes made in the phase
  that was running are not undone; `check-boundaries.sh` still judges the
  commit in CI.
- A session whose hooks are all down and which never changes phase is not
  caught here. `doctor.sh` reports the stamp's age (AC-5).

**HARNESS-161 decided the key.** The hook input's `session_id` equals the
`CLAUDE_CODE_SESSION_ID` a Bash call sees, and a subagent carries the
main session's value (that audit, Evidence 4). Contract C-2 is written on
that. The decision is settled; one number under it is not, and DV-2
checks it: no subagent's own hook input was captured.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh phase`, `phase-guard`, `spawns`, `doctor`
and `settings`, one at a time, and CI runs every suite on the PR
(`.github/workflows/gates.yml`, `bash scripts/selftest.sh --ci`).

**The epic is empty**, so there is no done-when to check this story
against.

## Acceptance criteria

- **AC-1 (the guard leaves a stamp, for nothing)** — Given hook input
  for a Bash call or a Write, when `phase-guard.sh` runs, then C-1's
  stamp exists afterwards with a modification time not earlier than the
  call, on every path through the guard: the fast path, the parser path,
  an allow, a deny, and with no story active. Given the `spawns` suite,
  then every process count it pins for the guard is unchanged: the stamp
  costs 0 processes per call once its directory exists. *Control:* a call
  on the guard as it is before this story (`d8293c6`) leaves no stamp; and the suite's existing counts
  are the measure, with no expected number changed by this story.
- **AC-2 (`phase.sh set` refuses when the guard did not run)** — Given
  `CLAUDECODE=1` and no stamp for C-2's key, when
  `bash scripts/phase.sh set <id> <PHASE>` runs, then it exits non-zero,
  prints C-3's refusal, and changes neither `current-story.env` nor the
  story's frontmatter. Given a stamp older than 900 seconds, the same.
  Given a stamp 899 seconds old or newer, it proceeds as it does before this story (`d8293c6`).
  *Control:* the pair at 899 and 901 seconds (`touch -d`), same fixture,
  differing only in the stamp's age.
- **AC-3 (and only then)** — Given `CLAUDECODE` unset, when
  `phase.sh set` runs with no stamp, then it proceeds as it does before this story (`d8293c6`) and
  prints nothing new: a terminal and CI have no guard. Given
  `CLAUDECODE=1`, no stamp and `--force`, then it proceeds and prints
  C-3's warning, as its other two refusals do. Given `phase.sh show`,
  `board` or `clear`, then no stamp is read. *Control:* each case
  beside its refused twin from AC-2.
- **AC-4 (no existing suite learns about it)** — Given
  `.claude/tests/_lib.sh`, when any suite sources it, then `CLAUDECODE`
  and C-2's key variable are unset for the suite's fixtures, so every
  suite that calls `phase.sh set` behaves as it did; the cases of AC-2
  and AC-3 set them explicitly. Every suite's executed assertion count is
  at or above its floor with no floor lowered. *Control:* with that line
  removed from `_lib.sh` and `CLAUDECODE=1` exported, the `phase` suite's
  existing `set` cases fail.
- **AC-5 (doctor reports the age, and the state table knows the file)**
  — Given `CLAUDECODE=1`, when `bash scripts/doctor.sh` runs, then it
  prints one of C-4's rows: the stamp's age in seconds, or that the guard
  has not run in this session. Given `CLAUDECODE` unset, it prints
  neither. `.claude/state/README.md` lists the stamp with its
  `Hand-editable` answer, and the `settings` suite's two-way check
  passes. *Control:* the `settings` suite fails on a state file the table
  does not list, as it does today.
- **AC-6 (doctor names the switch, from any terminal)** — Given
  `.claude/settings.local.json` or `.claude/settings.json` holding a
  line on which the key and the value `true` both stand - the text
  `"disableAllHooks"`, not directly after a backslash, then any number
  of spaces and tabs, a colon, any number of spaces and tabs, `true`,
  and after `true` the end of the line or a space, a tab, a carriage
  return, `,` or `}` - whatever else is on the line before the key or
  after the value, and with LF or CRLF line ends, when
  `bash scripts/doctor.sh` runs, with `CLAUDECODE` set or unset, then it
  prints C-4b's `MISSING` row naming that file and counts it. Given
  neither file holds such a line - no key at all, the key as `false`,
  as the string `"true"`, as `true` run on into a letter or a digit,
  another key of the same line being the one that is `true`, a longer
  key that ends or begins with the same letters, the same text inside a
  string value with its quotes escaped, or the key on one line and
  `true` on the next - then the row is absent and every other line is
  unchanged. *Control:* the same fixture with and without the line, and
  each one-line form beside its `false` twin. *(Amended 2026-12-24,
  AM-1.)*

## Contract

**Writes:** `.claude/hooks/phase-guard.sh`, `scripts/phase.sh`, `scripts/doctor.sh`, `.claude/state/README.md`, `.claude/tests/_lib.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/spawns.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/settings.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

Two blocks waited on the user and were settled on 2026-12-23 (`## Notes`):
C-2's `noid` row refuses, and C-4b is part of this story (AC-6).

**C-0. The baseline, re-taken at `d8293c6` (release 182), 2026-12-23.**
The contract was first written at `4986995` (release 165). Since then
HARNESS-162 changed `phase-guard.sh`, `doctor.sh` and their suites;
`scripts/phase.sh` has not changed. No story merged since delivers any
part of this one: `CLAUDECODE`, `CLAUDE_CODE_SESSION_ID` and
`guard-alive` appear in no script, hook or suite.

Read out of the tree, not to be re-derived:

- `phase-guard.sh` is 371 lines. The input is read and trimmed by line
  75 (`done`). Line 81 starts finding the guard's own directory. Lines
  101 to 102 load `lib.sh` or refuse (`could_not_load`, exit 2). Line 110
  is the idle exit, line 111 refuses without `paths.conf`, line 162
  refuses for another worktree's, line 251 is the fast path, line 371 is
  the last `exit 0`.
- `scripts/phase.sh` is 223 lines. `die` is line 25 (`error: ` and the
  text on stderr, exit 1). `cmd_set` starts at 151 and calls
  `guard_transition` at line 168, after its four usage checks and before
  it writes anything. Its two existing warnings go to stdout.
- `scripts/doctor.sh` is 384 lines. HARNESS-162's settings row is the
  `case` at 158 to 167; the harness-file loop starts at 168. Line 175 is
  `BOOTSTRAPPED="$(grep`, which `sigpipe.test.sh` pins by address (its
  line 582). Lines 292 to 298 are an `exit 0` for a tree with no gate,
  task or discovery line configured, above the count of `MISSING` rows.
  This repository is such a tree: `bash scripts/doctor.sh` exits 0 here
  whatever it counted (measured).
- All 38 suites source `.claude/tests/_lib.sh`, on a line of their own
  near the top.
- **No hook input any suite sends holds a `session_id`.** None of the 99
  files in `.claude/tests/fixtures/guard/` does, and neither `guard()`
  (`_lib.sh`) nor `spawn_trace` (`_spawns.sh`) composes one.
  `gate-reminder.test.sh` is the only suite holding the word, for the
  Stop hook.
- Executed counts, each suite run alone on this host: `phase` 74
  (measured 2026-12-23, 34 s), and from HARNESS-162's runs of the same
  day `spawns` 158, `doctor` 202, `settings` 104, `phase-guard` 414,
  `guard-equiv` 453. RED reads each again before it adds anything.

**C-1. The stamp, and the guard's part.** An empty file whose
modification time is the evidence. The guard writes it between line 75
and line 81: after the input is read, before `lib.sh` is loaded and
before any `exit`. In shape (GREEN's to spell, except the one line
marked):

```
__pg_sid=""
case "${HOOK_INPUT%%\"tool_input\"*}" in
  *'"session_id":"'*) __pg_sid=${HOOK_INPUT#*\"session_id\":\"}; __pg_sid=${__pg_sid%%\"*} ;;
esac
case "$__pg_sid" in
  ''|*[!A-Za-z0-9_-]*) ;;
  *)
    __pg_alive=${HARNESS_RUN_QUEUE_DIR:-${HOME:+$HOME/.cache/agentic-harness}}
    if [ -n "$__pg_alive" ] && [ "${#__pg_sid}" -le 128 ]; then
      __pg_alive=$__pg_alive/guard-alive
      [ -d "$__pg_alive" ] || mkdir -p "$__pg_alive" 2>/dev/null
      { : > "$__pg_alive/$__pg_sid"; } 2>/dev/null
    fi ;;
esac
```

- **The write is one line whose trimmed text is exactly**
  `{ : > "$__pg_alive/$__pg_sid"; } 2>/dev/null`. AC-1's in-suite
  control edits that line in a copy (C-8), so its spelling is pinned.
- **Builtins only, and nothing from `lib.sh`**, which is not loaded yet
  and may be what is missing. `mkdir -p` is the one process, and runs
  only while the directory is missing.
- **"Every path" includes a refusal.** The stamp says the hook was
  started for this session, not that the call was allowed. A guard that
  refuses with `could not load` is a guard that is on, so it stamps too.
  Measured: with `lib.sh` removed from beside a copy, exit 2, the
  refusal on stderr, and the stamp written.
- **The session id** is the text between `"session_id":"` and the next
  `"`, and only when that key comes before the first `"tool_input"` (or
  the input has no `"tool_input"`). That is the shape HARNESS-161
  captured: `{"session_id":"<uuid>","transcript_path":...,"cwd":...`.
  Inside a JSON string a quote is written `\"`, so text in a command or
  a file's content cannot spell the key.
- **It becomes a file name, so it is checked.** One to 128 characters,
  each a letter, a digit, `_` or `-`. Anything else writes no stamp:
  no `/`, no `.`, no space, no backslash can reach the path.
- **No id, no stamp.** Input with no `session_id`, an empty one, or one
  the check rejects, is judged exactly as today and leaves nothing. This
  is what keeps every existing suite's guard calls from writing under
  the real `$HOME` (C-0, C-8).
- **The write cannot fail the guard.** `set -u` is on, so `$HOME` is
  read as `${HOME:+...}`. Stderr of the redirect is discarded. Nothing
  reads the status.

Measured 2026-12-23 on a copy of the guard at `d8293c6` with the block
above inserted after line 75, `lib.sh` beside it, in a scratch
directory, bash 5.3.15 (Git Bash). Input carried
`"session_id":"h163-..."` and `HARNESS_RUN_QUEUE_DIR` named a scratch
directory:

| Path through the guard | status | stdout | stderr | stamp | processes, live guard | candidate, directory missing | candidate, directory there |
|---|---|---|---|---|---|---|---|
| no story, Bash `git status` | 0 | empty | empty | yes | 0 | 1 (`mkdir`) | 0 |
| no story, Write `src/main.ts` | 0 | empty | empty | yes | 0 | 1 | 0 |
| RED, Bash, fast path | 0 | empty | empty | yes | 0 | 1 | 0 |
| RED, Bash, parser, allowed | 0 | empty | empty | yes | 10 | 11 | 10 |
| RED, Bash, parser, denied | 0 | the denial, 545 bytes | empty | yes | 12 | 13 | 12 |
| RED, Write, denied | 0 | the denial | empty | yes | 4 | 5 | 4 |
| RED, Write, allowed | 0 | empty | empty | yes | 2 | 3 | 2 |
| `lib.sh` missing | 2 | empty | the refusal | yes | not counted | | |

The process columns were counted with `_spawns.sh`'s `spawn_tally` over
a `bash -x` trace. They are this planning run's own inputs, not the
suite's: RED reads the suite's numbers out of `spawns.test.sh`.

| What stops the write | status | stdout | stderr |
|---|---|---|---|
| the stamp path is a directory | 0 | the same denial | empty |
| `guard-alive` is a file | 0 | the same denial | empty |
| the queue directory is a file, or on a path that does not exist | 0 | the same denial | empty |
| `HOME` unset or empty, no `HARNESS_RUN_QUEUE_DIR` | 0 | the same denial | empty |
| `HOME` is a file | 0 | the same denial | empty |

| `session_id` in the input | stamp |
|---|---|
| a UUID; 128 letters | written |
| key absent; empty; `../x`; `a/b`; `a b`; `..`; one holding a backslash; 129 letters | none |
| `"session_id": "x"` with a space after the colon | none |
| only inside `tool_input`; only inside the command text; only after `tool_input` | none |
| empty stdin; `not json` | none, status 0 |

- Over all 99 payloads of `fixtures/guard/`, in a RED fixture: the live
  guard on the payload and the candidate on the same payload with a
  `session_id` put first gave the same stdout, stderr and status, 99 of
  99, and the candidate stamped 99 of 99.
- **`: > file` moves the modification time of a file that is already
  empty** on this host: 2,000 seconds old before, 0 after. Linux does
  the same by the definition of `O_TRUNC`; CI runs AC-1 there. macOS was
  not measured (`## Notes`).

**C-2. The key, and the reading both scripts take.**

    ${HARNESS_RUN_QUEUE_DIR:-$HOME/.cache/agentic-harness}/guard-alive/<session id>

`<session id>` is the hook input's `session_id` for the guard and
`$CLAUDE_CODE_SESSION_ID` for `phase.sh` and `doctor.sh`. It is outside
the repository, beside the run-queue lock, because the tree `phase.sh`
runs in is not always the tree whose guard ran: an orchestrator drives a
second worktree with `cd <worktree> && bash scripts/phase.sh set ...`,
and the guard that judges that call is the one of the folder the session
was started in. HARNESS-161 confirmed the two ids are equal, and that
`CLAUDE_PROJECT_DIR` is not in the Bash tool's environment, so no
per-tree key is possible.

The check is on only when `${CLAUDECODE:-}` is exactly `1`. Otherwise
neither script reads anything (AC-3, AC-5).

Both scripts take one reading, by the same steps in the same order.
`doctor.sh` cannot source `lib.sh` (it reports a missing one), so each
script carries its own copy of about fifteen lines; C-7 names the pair.

| Reading | When | `<reason>` in C-3 and C-4 |
|---|---|---|
| `noid` | `CLAUDE_CODE_SESSION_ID` is unset, empty, over 128 characters, or holds a character outside letters, digits, `_`, `-` | `CLAUDE_CODE_SESSION_ID is unset or is not usable as a file name` |
| `nowhere` | `HARNESS_RUN_QUEUE_DIR` and `HOME` are both unset or empty | `neither HARNESS_RUN_QUEUE_DIR nor HOME is set` |
| `none` | no regular file at the key (`[ -f ]`; a directory there is `none`) | `no stamp for this session at <path>` |
| `undatable` | the file is there and its age cannot be computed | `the stamp at <path> cannot be dated` |
| `old` | age over 900 | `the last stamp for this session is <n> seconds old (limit 900)` |
| `fresh` | age 900 or under | none: `phase.sh set` goes on and prints nothing new |

- **The `noid` row refuses**, the user's decision of 2026-12-23. It is also
  the literal reading of AC-2: with no key there is no stamp for it.
- **The age** is `$(date +%s)` minus the file's modification time. The
  time is read with `stat -c %Y -- <file>` (GNU), and when that prints
  anything but digits, with `stat -f %m -- <file>` (BSD). Both answers
  are checked to be digits only; so is the clock's. Anything else is
  `undatable`. Measured here: GNU `stat -f %m` fails with status 1 and
  prints no number, so the order is safe on GNU; BSD `stat -c` is an
  illegal option. BSD itself was not run.
- **A negative age is 0**, so a stamp dated ahead of the clock is
  `fresh`.
- **900 itself is `fresh`.** AC-2 refuses a stamp "older than 900
  seconds". Measured with the clock fixed: 0, 899 and 900 are `fresh`,
  901 is `old`; a failing `stat` and a `date` that prints `garbage` are
  each `undatable`; a directory at the key is `none`; `set -u` with all
  three variables unset is `noid` and no error.
- `<path>` is printed as the script built it. `<n>` is whole seconds.

**C-3. `phase.sh set`: where the check runs, the refusal and the
warning.** A function `guard_alive_check <id> <phase> <force>`, called
from `cmd_set` on a line that is exactly

    guard_alive_check "$id" "$phase" "$force"

with two leading spaces, immediately before the `guard_transition` line
(168 today). So the four usage errors come first, as they do now, and
this refusal comes before the dependency and branch refusals. It runs
for every target phase, `PLANNED` and `DONE` included. DV-1 replaces
that line.

The refusal, through `die`: stderr, exit 1, nothing written. `<id>` and
`<PHASE>` are the arguments as `cmd_set` holds them at that point
(`<PHASE>` upper-cased):

```
error: no sign that the phase guard ran before this command: <reason>. Nothing was changed.
When the phase lock is on, every Write, Edit and Bash call passes through .claude/hooks/phase-guard.sh first, and each run leaves a stamp for the session. No fresh stamp means the lock may be off in this session. Stop and tell the user. bash scripts/doctor.sh names what to look for, in its guard row. If this command waited more than 15 minutes for approval, run it again.
The user may decide to go on:  bash scripts/phase.sh set <id> <PHASE> --force
```

With `--force`, on stdout, before the other two warnings, and then the
command goes on as today:

```
warning: --force overrides the guard check (<reason>)
```

- The reader of this refusal is usually an agent. It is told to stop
  and tell the user, and `--force` is named as the user's decision, for
  the reason HARNESS-162 C-2 gives: an agent offered a way past a check
  takes it.
- `show`, `board` and `clear` call no part of this (AC-3). What a test
  can observe: with `CLAUDECODE=1` and no stamp, each prints what it
  prints with `CLAUDECODE` unset and exits 0, and a trace of it
  (`trace_externals`, `_lib.sh`) holds no `stat`.

**C-4. doctor's rows.** Printed in `Harness integrity`, by one block
placed after HARNESS-162's `case` (which ends at line 167) and before
the harness-file loop (168). Only when `${CLAUDECODE:-}` is `1`. The
lines as doctor prints them, in the layout of its other rows (`%-12s`
for the name, fifteen spaces before a continuation):

```
  ok       guard        phase-guard.sh last ran <n>s ago in this session
```

```
  MISSING  guard        no sign that phase-guard.sh ran in this session: <reason>
               the phase lock may not be judging this session's writes. Look for:
               "disableAllHooks": true left in .claude/settings.local.json (take the setting out, restart Claude Code)
               a session started in a folder whose .claude/settings.json does not run phase-guard.sh
               a harness in that folder from before this check (its doctor prints no guard row)
```

- *Amended 2026-12-24, the orchestrator's decision:* the third line said
  "(take the line out, restart Claude Code)". In a file that is one line,
  taking the line out empties the file or drops the other settings on it.
- `ok` for `fresh`. `MISSING`, with all four lines under it, for every
  other reading of C-2, `old` included. The four lines are the same
  text every time: nothing is parsed to choose them.
- `MISSING` adds one to doctor's count. The exit status is then 1 in a
  tree where doctor reaches its count, and stays 0 in a tree with
  nothing configured (C-0, lines 292 to 298). `doctor.test.sh`'s
  HARNESS-162 block has a fixture of each kind; reuse its shape.
- With `CLAUDECODE` unset, or any value but `1`: neither row, nothing
  counted, and the output is byte for byte what it is today. So
  `worktree.test.sh` 348 to 407 and `doctor_golden` do not move.
- **This moves a line `sigpipe.test.sh` pins.** The block goes in above
  line 175, so `scripts/doctor.sh:175:BOOTSTRAPPED="$(grep` (that
  suite's line 582) moves by the block's line count, and
  `scripts/doctor.sh:68:` does not. GREEN changes that one number, in
  the commit that changes `doctor.sh`. `bash scripts/selftest.sh
  sigpipe` says whether it is right: `C-5 freshness: all twelve
  status-discarded lines are still where this suite says they are`.
- No `sed`, no `cut -d'|'`: `gates.test.sh` 1599 to 1604 counts both in
  `doctor.sh`.

**C-4b. doctor's row for the switch itself (AC-6).** With or without
`CLAUDECODE`, when
`.claude/settings.local.json` or `.claude/settings.json` holds a line
that matches the rule below, doctor prints, after HARNESS-162's row and
counted:

```
  MISSING  <file> holds "disableAllHooks": true: no hook runs, so the phase lock is off in every session of this folder
               take the setting out and restart Claude Code
```

*Amended 2026-12-24, the orchestrator's decision.* The second line said
"take the line out and restart Claude Code". With AM-1 the switch may
share its line with the rest of the file, and taking that line out empties
the file or drops the other settings on it. HARNESS-162's own row ("then
take that line out") and `README.md` keep their words.

*Amended 2026-12-24 (AM-1).* The block read "a line whose trimmed text
is `"disableAllHooks": true` or `"disableAllHooks": true,`". It now
reads a line by this rule; the rule changes nothing in the row above.

**The matching rule.** The file is read a line at a time (the last line
too, when it ends without a newline) and each line is judged alone, as
text; nothing is parsed. A line matches when, at some occurrence in it
of the 17 characters `"disableAllHooks"`, both quotes included, all
four of these hold:

1. the character before the opening quote is not a backslash (the
   start of the line counts as not one);
2. after the closing quote come zero or more spaces and tabs, and then
   a colon;
3. after the colon come zero or more spaces and tabs, and then the
   four characters `true`;
4. after `true` comes the end of the line, or one of space, tab,
   carriage return, `,` and `}`.

Every occurrence on the line is tried, left to right, and one that
holds is enough. A file gets its row when any of its lines matches, and
one row however many do. Builtins only, as the block above this one in
`doctor.sh` is: `read -r`, `${rest%%"$key"*}`, `${rest#*"$key"}`,
`[[ ... ]]`, `case`. No `sed`, no `cut`, no process.

`<CR>` and `<TAB>` below are the one character each. Every row was run,
as a settings file of its own, through a prototype of this rule on
2026-12-24 (`## Amendments`, AM-1); the last column is what a JSON
reader makes of the same file, and it is there to show where the rule
and the setting part.

| # | The line (the file around it is `{`, `}` where the line has none) | Row | A JSON reader |
|---|---|---|---|
| 1 | `  "disableAllHooks": true` | yes | on |
| 2 | `  "disableAllHooks": true,` | yes | on |
| 3 | `<TAB>"disableAllHooks": true  <CR>` | yes | on |
| 4 | `  "disableAllHooks": true` as the last line, no newline, no `}` | yes | not JSON |
| 5 | `{ "disableAllHooks": true }` | yes | on |
| 6 | `{"disableAllHooks":true}` | yes | on |
| 7 | `{ "disableAllHooks": true }<CR>` | yes | on |
| 8 | `{"disableAllHooks":true}` with no newline after it | yes | on |
| 9 | `  "disableAllHooks":true` | yes | on |
| 10 | `  "disableAllHooks":   true,` | yes | on |
| 11 | `  "disableAllHooks"<TAB>:<TAB>true` | yes | on |
| 12 | `  "disableAllHooks" : true` | yes | on |
| 13 | `{ "env": {}, "disableAllHooks": true, "model": "x" }` | yes | on |
| 14 | `{ "a": "disableAllHooks", "disableAllHooks": true }` | yes | on |
| 15 | `{"x": false, "disableAllHooks":true}` | yes | on |
| 16 | `  "disableAllHooks": false` | no | off |
| 17 | `{ "disableAllHooks": false }` | no | off |
| 18 | `{"disableAllHooks": false, "x": true}` | no | off |
| 19 | `{ "disableAllHooks": "true" }` | no | off |
| 20 | `{ "disableAllHooks": trueish }` | no | not JSON |
| 21 | `{ "disableAllHooks": true1 }` | no | not JSON |
| 22 | `{ "disableAllHooks": True }` | no | not JSON |
| 23 | `{ "notdisableAllHooks": true }` | no | off |
| 24 | `{ "disableAllHooksToo": true }` | no | off |
| 25 | `{ "x": "\"disableAllHooks\": true" }` | no | off |
| 26 | `{ "note": "put \"disableAllHooks\" : true in the file", "y": true }` | no | off |
| 27 | `{ "a\"disableAllHooks": true }` | no | off |
| 28 | `{ "a": "disableAllHooks", "b": true }` | no | off |
| 29 | `  "disableAllHooks":` and `    true` on the next line | no | **on** |
| 30 | `  "disableAllHooks"` and `  : true` on the next line | no | **on** |
| 31 | `  "env": {}` | no | off |
| 32 | an empty file | no | not JSON |
| 33 | `{ "env": { "disableAllHooks": true } }` | **yes** | off |

Where the rule and the setting part, said plainly:

- **The key on one line and `true` on another stays out** (29, 30). The
  setting is on and doctor prints no row. A line is judged alone, and
  joining lines is a JSON reader, which this block is not. Nobody
  writes the instruction that way by hand and no formatter was seen to;
  it is a known miss, not a pinned behaviour, and a test of 29 pins
  only that the rule did not grow.
- **A key of that name inside another object gets a row** (33), because
  nothing is parsed. The block as first written had the same limit, for
  such a key on a line of its own.
- **A file that is not JSON can get a row** (4), as RED's fixture "ends
  in it, with no newline" already has it.
- **`"true"` as a string, `True`, `trueish`: no row** (19 to 22). What
  Claude Code makes of a settings file holding one of those was not
  checked; the rule reports the value `true` and nothing near it.
- **A carriage return in the middle of a line**, between the key, the
  colon and `true`, is not in the rule and not in the table: the
  prototype skipped one there and no case had one. It is GREEN's, and
  no test reads it. The carriage return the rule does name is the one
  clause 4 allows after `true`, which is what CRLF needs (3, 7).
- 27 is what clause 1 is for: a key that is a different string, ending
  in an escaped quote and the same letters. 25 and 26 need no clause:
  with the quotes escaped the 17 characters are not on the line.

Which of the rows RED pins is RED's, with the Test plan; 5, 6, 9, 13,
18 and 19 are the least that says the amended criterion and not the old
one. The fixtures RED committed at `391e307` read the same under this
rule as under the old one: rows 1 to 4 and 16 are among them, and its
"comma, CRLF", "only talks about it" and "`false` with a comma" files
were run through the prototype as cases 34 to 36 (AM-1). So no
committed assertion changes its expected value; RED adds cases.

*Amended by RED, 2026-12-24, where the block left it open.* `<file>` is
the path from the root, `.claude/settings.local.json` or
`.claude/settings.json`, as doctor's other rows spell theirs. Each file
that holds the line gets its own row, both lines of it, and counts one.
Both blocks print between HARNESS-162's row and the harness-file loop;
which of C-4's and C-4b's comes first is GREEN's, and no test reads the
order.

**C-5. 900 seconds.** `phase.sh set` is its own tool call, and the guard
for that call wrote the stamp as its first act, before the command
started. So the age `phase.sh` reads is the guard's own run time, under
15 seconds by HARNESS-162's timeout, plus whatever stood between the
hook and the command. 900 is far above that and far below the hours a
dead guard lasts. It is not tuned; it only has to separate seconds from
days. Two ways to meet it by accident, both answered by running the
command again:

- a compound command that runs something long and then `phase.sh set`
  in one call. The procedure runs `phase.sh set` as its own call; no
  command, agent definition, skill or `procedure.md` chains it after
  another command (searched).
- a call that waits more than 15 minutes for the user's approval. The
  hook runs before the prompt. C-3's message says so.

**C-6. Oracle partition.**

- AC-2, AC-3, AC-4, AC-5 and AC-6 are **mechanical**: pin C-2's readings and
  the lines of C-3 and C-4 exactly, whole lines, with `<n>` and `<path>`
  filled in by the test.
- AC-1's stamp half is **mechanical**. Its process counts are
  **settled**: read each expected number out of `spawns.test.sh`; change
  none.
- 900 is **settled** (C-5). Do not derive or tune it.

**C-7. Callers.** No signature changes. What reads the things that do
change, checked against the tree at `d8293c6`; RED's handoff says the
list was checked again:

- **`phase.sh set`, run for real.** The orchestrator, through the Bash
  tool. No script and no hook runs it: `new-story.sh` 317,
  `refresh-harness.sh` 140, `inject-state.sh` 21 and `phase-guard.sh`
  204 only print the command. CI does not run it. Suites that execute
  it in a fixture, by a search for the spelled command: `phase`,
  `gates` (4569, 4571, 5047) and `worktree` (221, 238, 261, 303 and
  more). `dispatch`, `procedure`, `reporting`, `rules-trim`, `plan`,
  `boundaries`, `refresh` and `phase-guard` hold it only as text. A
  suite that reaches it through a helper would not show in that search;
  RED runs the three named suites and says so. AC-4's one line in
  `_lib.sh` is why none of them changes: a suite run from a Claude Code
  session inherits `CLAUDECODE=1` and the real session id, and without
  that line its fixtures would be judged by the real session's stamp,
  green or red by how long ago the guard last ran.
- **`_lib.sh`.** All 38 suites. The new line is exactly
  `unset CLAUDECODE CLAUDE_CODE_SESSION_ID`, at column 0, beside the two
  exports at lines 23 and 33, with a comment in their style. DV-3
  deletes it. A change to `_lib.sh` selects every suite
  (`selftest-needed.sh --suites`).
- **The guard's stdout, stderr and status.** The client; `guard()` in
  `_lib.sh`; `judge()` in `guard-equiv.test.sh`; `_spawns.sh`. None
  sends a `session_id`, so none sees a difference (C-0, C-1).
- **doctor's output.** `doctor.test.sh`; `worktree.test.sh` 348 to 407;
  `doctor_golden` in `_lib.sh`. All run with `CLAUDECODE` unset after
  AC-4.
- **doctor's line numbers.** `sigpipe.test.sh` 582 (C-4).
- **The floors.** `floors.conf` and the hand-copied table in
  `floors.test.sh`, raised together or the `floors` suite fails. RED
  raises `phase`, `phase-guard`, `spawns`, `doctor` and `settings` in
  the commit that adds the assertions. `guard-equiv` runs
  `phase-guard.test.sh` nested and counts only its exit status: its
  floor does not move.
- **The reading, twice.** `scripts/phase.sh` and `scripts/doctor.sh`
  each hold C-2's steps. A test in each suite pins the same boundary
  pair (900 and 901) so that one cannot drift from the other.

**C-8. How the tests reach it, and what they must not do.**

- **No test writes under the real `$HOME`.** Every guard, `phase.sh` or
  `doctor.sh` call that carries a session id also sets
  `HARNESS_RUN_QUEUE_DIR` to a directory the suite made, and the ids
  begin `h163-`.
  *Amended by RED, 2026-12-24:* the cases about the `$HOME` fallback and
  about both variables unset cannot name `HARNESS_RUN_QUEUE_DIR`; they
  give a `HOME` of the suite's own, or none.
- **AC-1 in `phase-guard.test.sh`.** `guard()` cannot send a
  `session_id`; pipe a whole input, as HARNESS-162's block does for exit
  2. One case per path of AC-1, each in two halves: no stamp before, a
  stamp after; and a stamp aged with `touch -d` is younger after the
  call than before. The suite runs a second time with the fast path off
  (`guard-equiv` AC-6), so every case has to hold both ways.
- **AC-1's control, in the suite, on a copy.** Copy the guard and
  `lib.sh` to a temporary directory; in the copy replace
  `{ : > "$__pg_alive/$__pg_sid"; }` by `{ :; }` with `sed`; assert
  first that the copy now differs from the guard (red in RED: there is
  no such line yet), then that the copy leaves no stamp where the
  unedited copy leaves one. This is how HARNESS-162 earned its guard
  assertions, and it is why no deferred verification mutates the live
  guard (C-9).
- **AC-1's process counts, in `spawns.test.sh`.** Every count the suite
  pins today is for input with no session id, which writes no stamp: by
  themselves they would measure nothing. So for each path the suite
  pins (no story, the fast path, a parsed allow, a parsed deny, a
  Write), add a twin through `spawn_trace_payload`: the same input with
  `"session_id":"h163-...",` put first and `HARNESS_RUN_QUEUE_DIR`
  naming a directory whose `guard-alive` exists. The twin's count equals
  the number the suite already expects for that path, and the stamp is
  there afterwards (the control that the twin reached the write). One
  more case with `guard-alive` missing: exactly one `mkdir` more.
  `_spawns.sh` is not changed.
  *Amended by RED, 2026-12-24:* the suite holds the parsed paths and the
  Writes to "at most" 10, 12, 4 and 2, not to an equality, so the twin
  is held to two things: exactly as many processes as the same input
  without a session id, and at most that number. Both were equal to it
  here; the first is what can say 0 was added on any host.
- **AC-2's pair needs a fixed clock.** `touch -d '899 seconds ago'` and
  then `phase.sh` a moment later reads 899, 900 or 901 by how busy the
  host is, and this host runs suites under load. Fix the clock: a `date`
  first on `PATH` that prints a number of the test's choosing for the
  one argument `+%s` and hands everything else to the real `date`
  (`mutate.test.sh` 715 has the shape), and `touch -d "@$((T - 899))"`
  (the form `gate-reminder.test.sh` uses). Then 899, 900 and 901 are
  exact. On Git Bash the directory put on `PATH` has to be spelled
  `/c/...`, not `C:/...`: the colon splits the entry and the stand-in is
  silently not used (met while planning). `mktemp -d` gives the right
  form. Assert once that the stand-in answered.
- **AC-2 "changes neither".** Compare `current-story.env` and the story
  file byte for byte before and after, and with no `current-story.env`
  before, none after.
- **AC-4.** In a subshell: export both variables, source `_lib.sh`,
  assert both are unset. DV-3 is its control.
- **AC-5's README half in `settings.test.sh`**, beside its other checks
  of `.claude/state/README.md`, as a function over a file with a copy
  that fails.
- **Names not to write in any suite's source, comments included:**
  `VERSION`, `floors.conf`, `CLAUDE.md`. `selftest-needed.test.sh` pins,
  over the real suites, which of them a change to each selects (its
  lines 1283 to 1320), and a suite that newly spells one joins the list
  and turns that suite red.

**C-9. `.claude/state/README.md`.** The stamp is not in `.claude/state/`
and gets no table row: the table is this tree's own files, and
`settings.test.sh` checks its `no` rows against `Edit` deny rules, which
cannot name a path outside the project. AC-5's "lists the stamp with its
`Hand-editable` answer" is met in the paragraph that already describes
the queue lock (`**The machine-wide queue lock is not in this directory,
and not in the table.**`, line 160), by one paragraph after it. Pinned
phrases, found after joining the paragraph's lines: `guard-alive/<session id>`,
`.claude/hooks/phase-guard.sh`, `scripts/phase.sh set`, and
`hand-editable: yes`. The text, GREEN's to adjust around them:

```
**Neither is the guard's stamp.** Beside the queue lock, in
`guard-alive/<session id>` under the same directory, the phase guard
(`.claude/hooks/phase-guard.sh`) leaves one empty file per Claude Code
session and touches it on every call. `bash scripts/phase.sh set` and
`bash scripts/doctor.sh` read its age to tell whether the guard ran in
the session they were started from (HARNESS-163). It is hand-editable:
yes. Deleting one is safe, and the next guarded call writes it again;
they are never removed, and each is empty.
```

AC-5's control is the suite's existing case (a row with an empty
`Hand-editable` cell fails, `settings.test.sh` 336): it passes on
arrival and is not new.

**C-10. Building it without locking the session out.** HARNESS-162's
setting is live: a guard that exits anything but 0 or 2, or runs over 15
seconds, refuses every Write, Edit and Bash call of every session in
this checkout, the repairing call included. HARNESS-162 C-9 holds the
method; this is the same method for this story's edits.

*The order, for GREEN.*

1. `scripts/doctor.sh` and the `sigpipe` address. No exposure. Until
   step 2, doctor's new row says `MISSING` in this session: expected.
2. **The guard, as a candidate copy.** First
   `git status --short .claude/hooks` must print nothing: the committed
   guard is then the restore point, and
   `git checkout -- .claude/hooks/phase-guard.sh`, typed by the user,
   returns to it. Copy `.claude/hooks/` to a directory outside the tree
   and edit `phase-guard.sh` there. Then `bash -n` it and run it, with
   `HARNESS_RUN_QUEUE_DIR` naming a scratch directory, on: a Bash
   `git status` with a `session_id` (0, both streams empty, the stamp
   written); the same with the scratch directory replaced by a file (0,
   both streams empty); the same with `HOME` and `HARNESS_RUN_QUEUE_DIR`
   unset (0, both streams empty); a denied Write in a RED fixture (0,
   the denial on stdout); and empty stdin (0). Install with one command
   that copies the candidate to a new name beside the live file, renames
   it over, and runs `bash -n` on the live file. **Never the Edit tool
   on the live guard**: each Edit is live for the next call, and a state
   that does not parse refuses the Edit that would fix it.
3. The next call is the first under the new guard. Make it
   `ls -l "${HARNESS_RUN_QUEUE_DIR:-$HOME/.cache/agentic-harness}/guard-alive/$CLAUDE_CODE_SESSION_ID"`.
   A file dated now is DV-2's first half. No file means the key is
   wrong: stop before `phase.sh` changes, and report.
4. `phase-guard`, `guard-equiv`, `spawns`, one at a time.
5. **`scripts/phase.sh` last**, then `bash scripts/selftest.sh phase`.
   From here `phase.sh set` refuses in a session whose guard does not
   stamp. That is not a lock-out: nothing else is refused.
6. `.claude/state/README.md`, the floors, `VERSION`.

*While it is being built.*

- A refusal that reads `timed out; blocking because onFailure is "block"`
  is the 15 seconds, not a verdict. Make the same call once more, and
  count it in `## Notes`.
- `failed; blocking ...` or `phase-guard: could not load` on every call:
  stop and report the words. The user's steps are HARNESS-162 C-9's.
- If the orchestrator's own `phase.sh set` is refused by this story's
  check with the hooks working, do not pass `--force`: it is DV-2's
  finding, and it goes back to the orchestrator.

*Mutations.*

- **No mutation of the live guard, `lib.sh` or `paths.conf`**, as in
  HARNESS-162. The stamp's assertion is earned on a copy (C-8).
- **DV-1 mutates `scripts/phase.sh`**, which no hook runs. While it
  runs, a `phase.sh set` in this checkout skips the check, as it does
  today.
- **DV-3 mutates `.claude/tests/_lib.sh`**, which only suites source.
  Run no other suite in this checkout while it runs.

## Deferred verifications

Each command below is written inline, at column 0, on purpose: in this
section a fenced or four-space block is read as a pasted result
(`check-boundaries.sh`), and none exists yet. Each names one suite or one
command; none runs the whole self-test.

**DV-1. The defect put back.** With the call to C-3's check taken out of
`cmd_set`, AC-2's refusal assertions **must** fail: `phase.sh set` with
`CLAUDECODE=1` and no stamp goes through, as it does today. RED cannot
run this: there is no call to take out. **Owner: GATES.** The command,
whole:
`bash scripts/mutate.sh scripts/phase.sh 's/^  guard_alive_check "\$id" "\$phase" "\$force"$/  :/' -- bash scripts/selftest.sh phase`.
It mutates `scripts/phase.sh`, not the guard (C-10). `mutate.sh` exits 3
before running anything if the expression matches no line, which would
mean GREEN spelled the call another way than C-3 pins: fix the
expression to the line as built and say so. The suite ran in 34 seconds
on 2026-12-23. Paste the red assertions, the suite's count line and
`mutate.sh`'s restore line here.

**DV-1, done at GATES, 2026-12-24.** Caught. One line changed, 57 of 158
red: every AC-2 refusal, and AC-3's `--force` cases and `stat` count.
None is older than this story. The first and the last two:

    FAIL HARNESS-163 AC-2: CLAUDECODE=1 and no stamp: phase.sh set refuses, exit 1 and C-3's three lines
    FAIL HARNESS-163 AC-3: --force with a stamp 901 seconds old goes on after C-3's warning
    FAIL HARNESS-163 AC-3: show, board and clear date no stamp; control: set dates it, once
    phase: 101 passed, 57 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_phase.sh.20261224T161040Z.969.bak) ===

**DV-2. The real session agrees with the fixtures.** The fixtures set
the key by hand; only a live session shows that the guard and `phase.sh`
compute the same one, and no subagent's own hook input has ever been
captured (HARNESS-161, "What was not checked"). **Owner: GATES**, with
GREEN's code in the tree and the story still in GREEN. Four steps, each
its own Bash call, in this order:

1. By the orchestrator:
`ls -l "${HARNESS_RUN_QUEUE_DIR:-$HOME/.cache/agentic-harness}/guard-alive/$CLAUDE_CODE_SESSION_ID"`.
It **must** print one file dated within the last minute.
2. By the orchestrator, standing in for a session that never had a
guard, on the live scripts:
`CLAUDE_CODE_SESSION_ID=h163-dv2-never bash scripts/phase.sh set HARNESS-163 GATES; echo "rc=$?"; bash scripts/phase.sh show | grep -n "PHASE="`.
It **must** print C-3's refusal with `no stamp for this session at` and
a path ending `/guard-alive/h163-dv2-never`, then `rc=1`, then
`PHASE=GREEN`. It writes nothing under the real cache directory.
3. By the orchestrator: `bash scripts/phase.sh set HARNESS-163 GATES`.
It **must** succeed without `--force`.
4. By the orchestrator, and again by one subagent dispatch:
`bash scripts/doctor.sh | grep -E '^  (ok|MISSING) +guard +'`.
Each **must** print C-4's `ok` row and no `MISSING`. doctor's exit
status says nothing here: this tree has no gate configured (C-0).

A refusal at step 3, or a `MISSING` row at step 4, with the hooks
working, is a wrong key: stop, do not pass `--force`, and return it to
the orchestrator. If only the subagent's row is `MISSING`, a subagent's
hook input carries another id than its environment, and C-2 is wrong for
subagents. Paste the four outputs and the subagent's.

**DV-2, done at GATES, 2026-12-24**, steps 1 to 3 with the story in GREEN.
The four outputs, in order, then the subagent's (`feature-developer`, whose
environment had an id of 36 characters). No refusal but the one asked for;
step 3 needed no `--force`.

    -rw-r--r-- 1 ryanc 197609 0 Dec 24 10:10 /c/Users/ryanc/.cache/agentic-harness/guard-alive/50de93ba-4d5e-42a5-809d-92380e90a179
    Thu Dec 24 10:10:10 CST 2026

    error: no sign that the phase guard ran before this command: no stamp for this session at /c/Users/ryanc/.cache/agentic-harness/guard-alive/h163-dv2-never. Nothing was changed.
    (its other two lines are C-3's, whole)
    rc=1
    7:  PHASE=GREEN

    HARNESS-163 -> GATES
    rc=0

    ok       guard        phase-guard.sh last ran 2s ago in this session
    ok       guard        phase-guard.sh last ran 1s ago in this session

**DV-3. AC-4's control.** With `_lib.sh`'s line deleted, a session id
that has no stamp and `CLAUDECODE=1`, the `phase` suite's existing `set`
cases **must** fail: each is refused by C-3's check. RED cannot run
this: until GREEN, `phase.sh` reads neither variable, so the line's
absence changes nothing. **Owner: GATES.** The command, whole, from the
repository root:
`mkdir -p .claude/state/h163-dv3 && CLAUDECODE=1 CLAUDE_CODE_SESSION_ID=h163-dv3 HARNESS_RUN_QUEUE_DIR="$PWD/.claude/state/h163-dv3" bash scripts/mutate.sh .claude/tests/_lib.sh '/^unset CLAUDECODE CLAUDE_CODE_SESSION_ID$/d' -- bash scripts/selftest.sh phase`.
Run no other suite in this checkout while it runs. The scratch directory
is under `.claude/state/`, which is ignored; it must hold no
`guard-alive` before the run. Paste the red `set` assertions (at least
one that existed before this story, by its name), the count line and
the restore line here.

**DV-3, done at GATES, 2026-12-24.** Caught. 89 of 158 red, 39 of them older
than this story, `phase.sh set`'s own cases among them. The scratch
directory held no `guard-alive`, before or after, and is removed.

    FAIL it refuses on the wrong branch
    FAIL on the right branch it moves
    FAIL and the story did not move
    phase: 69 passed, 89 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests__lib.sh.20261224T161231Z.6322.bak) ===

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back", against the one suite that holds its assertion. DV-3 is owed
by AC-4 itself, which names this control and which no earlier phase can
run. DV-2 is the check against the real thing rather than the fixtures:
no mutation, four commands the story runs anyway. AC-1's stamp
assertions are watched to fail in an ordinary RED and controlled in the
suite on a copy (C-8); no mutation of the live guard is owed or allowed
(C-10). This story adds no rule over the tree, so no real-line probe is
owed.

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

- **AM-1 (AC-6).** The test-developer's claim, from RED's handoff: the
  criterion is too narrow. **It said:** doctor prints the row for a
  settings file "holding a line whose trimmed text is
  `"disableAllHooks": true`, with or without a trailing comma", and no
  row when "neither file holds the line, or holds it as `false`".
  **It says now:** the row is printed for a line on which the key and
  the value `true` both stand - `"disableAllHooks"`, not directly after
  a backslash, any spaces and tabs, a colon, any spaces and tabs,
  `true`, and then the end of the line or a space, a tab, a carriage
  return, `,` or `}` - whatever else is on the line; and no row for
  `false`, the string `"true"`, `true` run on into a letter or digit,
  another key of the line being the true one, a longer key with the
  same letters, the text inside a string with escaped quotes, or the
  key and `true` on different lines. C-4b has the rule in four clauses
  and a table of 33 lines. **Why:** `README.md`, "When the guard cannot
  run", and doctor's own ok row tell the user to put the setting in
  `.claude/settings.local.json` by hand, a file that usually does not
  exist, so the file made for it may be the one line
  `{ "disableAllHooks": true }`. That switches every hook off exactly
  as the three-line form does, and under the criterion as frozen doctor
  printed nothing for it: the check missed the file the instruction is
  most likely to produce. Nothing else in AC-6 changes: both files,
  `CLAUDECODE` set or unset, the row, the count. The key on one line
  and `true` on the next stays unreported (C-4b, rows 29 and 30); the
  row's two lines are unchanged.
  Approved by the user, 2026-12-24 (the one-line and no-space forms are covered).
- **Adjudicated AM-1:** `fable` (resolved claude-fable-5-2), 2026-12-24, upheld: 36 settings files of my own outside the tree, each read by a builtins-only prototype of the frozen rule, a builtins-only prototype of the amended rule, and `node`'s `JSON.parse` as the reader of what the setting is; on cases 5 to 15 the setting is on and the frozen rule prints no row, and the amended rule is as wanted on all 36

  The prototypes are mine, written for this judgement; no line of
  `doctor.sh` or of RED's tests was run. `frozen` is AC-6 as it left
  PLANNED, `amended` is C-4b's rule, `want` is what I wrote down for
  the amended rule before running it, `json` is `on` when the parsed
  file's `disableAllHooks` is `true`.

     1  frozen=row  amended=row  want=row  json=on      own line, no comma
     2  frozen=row  amended=row  want=row  json=on      own line, comma
     3  frozen=row  amended=row  want=row  json=on      own line, CRLF, tab before, spaces after
     4  frozen=row  amended=row  want=row  json=invalid last line, no newline
     5  frozen=none amended=row  want=row  json=on      whole file on one line, spaced
     6  frozen=none amended=row  want=row  json=on      whole file on one line, tight
     7  frozen=none amended=row  want=row  json=on      whole file on one line, CRLF
     8  frozen=none amended=row  want=row  json=on      whole file on one line, no newline
     9  frozen=none amended=row  want=row  json=on      own line, no space after the colon
    10  frozen=none amended=row  want=row  json=on      three spaces after the colon
    11  frozen=none amended=row  want=row  json=on      tabs both sides of the colon
    12  frozen=none amended=row  want=row  json=on      a space before the colon
    13  frozen=none amended=row  want=row  json=on      text before and after on the line
    14  frozen=none amended=row  want=row  json=on      the same word as a value, then the key
    15  frozen=none amended=row  want=row  json=on      false first key, true key later on the line
    16  frozen=none amended=none want=none json=off     false
    17  frozen=none amended=none want=none json=off     false on one line
    18  frozen=none amended=none want=none json=off     false, and another key true on the line
    19  frozen=none amended=none want=none json=off     the string "true"
    20  frozen=none amended=none want=none json=invalid trueish
    21  frozen=none amended=none want=none json=invalid true1
    22  frozen=none amended=none want=none json=invalid True
    23  frozen=none amended=none want=none json=off     a key ending in the same letters
    24  frozen=none amended=none want=none json=off     a key starting with the same letters
    25  frozen=none amended=none want=none json=off     inside a string, escaped quotes
    26  frozen=none amended=none want=none json=off     inside a string, escaped, spaced
    27  frozen=none amended=none want=none json=off     a key that ends in an escaped quote and the word
    28  frozen=none amended=none want=none json=off     the word as a value only
    29  frozen=none amended=none want=none json=on      key and value on different lines
    30  frozen=none amended=none want=none json=on      colon on the next line
    31  frozen=none amended=none want=none json=off     no such key
    32  frozen=none amended=none want=none json=invalid empty file
    33  frozen=none amended=row  want=row  json=off     a nested key (a limit: read as text)
    34  frozen=row  amended=row  want=row  json=on      RED fixture: comma, CRLF
    35  frozen=none amended=none want=none json=off     RED fixture: only talks about it
    36  frozen=none amended=none want=none json=off     RED fixture: false with a comma
    cases 36, amended differs from want in 0

  Both rules, read-only, over this tree's own settings files:

    settings.json: frozen=none amended=none
    settings.local.json: absent

  What this does not show. That Claude Code itself switches its hooks
  off for the one-line file was not run: it would mean writing the
  switch into a live settings file. `json=on` is a JSON reader's
  account of the file, which is what a settings file is read by. Where
  the amended rule still parts from the setting (29, 30: on, no row;
  33: off, a row) is in C-4b, as limits.

## Suppressions

<!-- One line per suppression this story's GREEN or GATES deliberately added:
     the path, the rule id in brackets, `approved by <who>`, and why that line
     and not a fix. check-boundaries.sh refuses any lint, type, coverage or
     mutation suppression a GREEN or GATES commit adds to source or config
     unless one line here names it. Omit the section if unused. -->

## Model guidance

Planned by `bash scripts/plan.sh write HARNESS-163` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-23, re-plan): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. The orchestrator read the contract whole, put the two open questions to the user and wrote in the answers.
- RED (2026-12-24): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- ADJUDICATE (2026-12-24, AM-1): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Upheld.
- RED (2026-12-24, AM-1's cases): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- GREEN (2026-12-24): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- GATES (2026-12-24, DV-2 step 4 only): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports. No gate failed, so no other dispatch.
- DIFF-REVIEW (2026-12-24, round 1): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Ship, one Nice-to-have.

## Out of scope

- **A single guard call that failed or timed out.** HARNESS-162, merged.
- **`gates.sh`.** It writes `## Gate results`, and a new line there
  changes a record `check-boundaries.sh` reads. `phase.sh set` runs at
  least as often.
- **`phase.sh clear`, `show` and `board`.** AC-3: they read no stamp.
  `clear` turns the lock off by design and is typed by a person.
- **Hooks checking each other.** The Stop hook and the prompt hook were
  down in the same four days; a check that needs a hook is no check for
  hooks that cannot start.
- **Reading transcripts** for unjudged calls.
- **Undoing or re-judging what was written** while the guard was down.
- **Removing old stamps.** One empty file per session id is left in
  `guard-alive/` and never removed. A subagent shares its session's id,
  so the count is sessions, not dispatches: this project has 22 session
  transcripts from 2026-10-10 to 12-23. Deleting by age from a hook
  or from `phase.sh`, in a directory named by an environment variable,
  is a risk with nothing to buy. C-9 tells the user they are safe to
  delete.
- **`README.md`, `CLAUDE.md`, `rules.md`, `procedure.md`.** The refusal
  and doctor's row carry the words. `CLAUDE.md` is at 11,258 of its
  11,300 bytes and `selftest-needed.test.sh` pins three of its lines by
  address.
- **`.claude/hooks/lib.sh` and `.claude/settings.json`.** Not touched.
  The reading is not shared through `lib.sh`: `doctor.sh` cannot depend
  on it, and an edit to the live guard's library is the lock-out risk
  of C-10 for fifteen lines.
- **A command typed at Claude Code's own `!` prompt.** No hook runs
  before it. If the session's last guarded call was over 15 minutes
  ago, `phase.sh set` typed there is refused; from a terminal it is not
  checked.
- **A session started in a checkout whose harness is older than this
  story, driving a newer worktree with `cd`.** Its guard leaves no
  stamp, so the newer `phase.sh` refuses, and doctor's third "look for"
  line names it. `--force` with a line in `## Notes`, or refresh the
  older checkout.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Every test drives a file or a process from outside: the guard by its stdin,
status, two streams and the file it leaves; `phase.sh` and `doctor.sh` by
their status, their output whole and what they changed. No new suite. Every
new title begins `HARNESS-163`.

| AC | Suite | What is pinned |
|---|---|---|
| AC-1, the stamp | `phase-guard` (66) | nine paths (idle Bash, idle Write, fast path, parsed allow, parsed deny, Write allow, Write deny, `lib.sh` missing, `paths.conf` missing), each: the answer whole, a stamp where there was none, a 2,000-second-old stamp brought up to date; a copy without the write line leaves none; which ids become a file name (3 do, 11 inputs do not, plus empty stdin and `not json`); the `$HOME` fallback; six ways the write cannot happen, none of which changes the denial or prints on stderr |
| AC-1, the cost | `spawns` (13) | six paths with a session id: the verdict; the same number of processes as without one, at most the number the suite already holds, and a stamp; and one `mkdir`, no more, when `guard-alive` is missing |
| AC-2 | `phase` | every reading of C-2: status, both streams whole, and both files byte for byte; 901 and 86,400 refused, 900, 899, 0 and 50 ahead go on; every target phase; usage errors first; before the dependency and branch refusals |
| AC-3 | `phase` | `CLAUDECODE` unset, empty, `0`, `11`, `true`; `--force` for three readings and its place before the other two warnings; `show`, `board`, `clear`, and no `stat` in their traces |
| AC-4 | `phase` | sourcing `_lib.sh` with both variables exported leaves both unset (`phase` is 84 new in all) |
| AC-5 | `doctor`, `settings` | both rows of C-4 whole, in place, with the count and exit status, for every reading; from a terminal, nothing; the README paragraph by a function over a file, with a copy that fails per phrase (`settings`, 7) |
| AC-6 | `doctor` (73 new with AC-5, 31 of them for AM-1) | seven spellings of the switch on a line of its own, over the two files, both files at once, `false`, a mention; C-4b rows 5, 6, 7 and 9 to 15 in `settings.local.json`, each beside the same text with `false` for `true` (row 17 is one of the twins), and the switch on the opening-brace line of `settings.json` with its twin; no row for C-4b rows 18 to 21, 23, 24, 25, 27 and 28; `CLAUDECODE` set and unset; counted, exit 1; with nothing configured, exit 0 and every other line unchanged |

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

Written by the RED `test-developer` dispatch, 2026-12-24, on `f1d5e06` plus
this phase's edits. The dispatch resolved to `claude-opus-5-6`. A second RED
dispatch the same day, on `015bc63`, also `claude-opus-5-6`, added the cases
AM-1 owes and the new wording of C-4 and C-4b: only `doctor.test.sh` and the
two floors files changed, and the counts below are from its runs.

**Commands.** The first runs everything this story added; one suite at a
time is the same with one name.

    bash scripts/selftest.sh phase phase-guard spawns doctor settings floors

**Files touched:** `.claude/tests/phase-guard.test.sh`,
`.claude/tests/spawns.test.sh`, `.claude/tests/phase.test.sh`,
`.claude/tests/doctor.test.sh`, `.claude/tests/settings.test.sh`,
`.claude/tests/_lib.sh` (C-7's line and its comment),
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, and this file.
No script, hook, `settings.json`, `VERSION`, state README or `sigpipe` suite.

**The recorded runs** (`scripts/attest.sh`, this host, local timings).

    bash scripts/selftest.sh phase phase-guard spawns doctor settings floors
      last: 5 of 6 harness suite(s) FAILED.
      log:  .claude/state/attest-logs/20261224T070441Z.478.log (405s, exit 1)
      phase: 101 passed, 57 failed
      phase-guard: 455 passed, 25 failed
      spawns: 164 passed, 7 failed
      doctor: 234 passed, 41 failed
      settings: 110 passed, 1 failed
      floors: 9 passed, 0 failed
    bash scripts/gates.sh --fast
      last: All required gates passed (0 ran, 5 unconfigured, 0 known).
      log:  .claude/state/attest-logs/20261224T071131Z.1501.log (1s, exit 0)
    bash scripts/selftest.sh gates
      last: 1 harness suite(s) passed.
      log:  .claude/state/attest-logs/20261224T061620Z.107394.log (402s, exit 0; the first dispatch's, not run again)
    bash scripts/check-sigpipe.sh
      check-sigpipe: scanned 70 shell file(s), 63 with pipefail, 0 finding(s)
    bash scripts/check-grep-count.sh
      check-grep-count: scanned 70 shell file(s), 0 finding(s)
    bash scripts/selftest.sh sigpipe grep-count
      sigpipe: 91 passed, 0 failed
      grep-count: 38 passed, 0 failed

`gates.sh --fast` exits 0 because every gate it reaches is unconfigured in
this repository: it judges nothing, so it says nothing about these tests.

| Suite | Assertions before | After, and the new floor | Red now |
|---|---|---|---|
| `phase` | 74 | 158 | 57 |
| `phase-guard` | 414 | 480 | 25 |
| `spawns` | 158 | 171 | 7 |
| `doctor` | 202 | 275 | 41 |
| `settings` | 104 | 111 | 1 |

`selftest.sh` counts passes against a floor, so each of the five also prints
`below the floor` until it is green. All 131 red assertions are this story's;
no older one moved. Every assertion ran: nothing dies at import or half-way.

**What fails, and why it is the right failure.** Each is red because the
behaviour is absent: no stamp is written, nothing reads one, doctor has no
such rows, the README has no such paragraph.

*`phase`, 57.* The command goes through where C-3 has to refuse, or `--force`
prints no warning.

    HARNESS-163 AC-2: a stamp 901 seconds old: phase.sh set refuses, exit 1 and C-3's three lines
         expected: exit 1
         stdout []
         stderr [error: no sign that the phase guard ran before this command: the last stamp for this session is 901 seconds old (limit 900). Nothing was changed. (the rest of C-3's three lines)]
         actual:   exit 0
         stdout [T-1 -> GREEN
         writes allowed: vendor,ignored,source,config,manifest,docs,harness]
         stderr []
    HARNESS-163 AC-2: a stamp 901 seconds old: the refusal changed neither current-story.env nor the story file
         expected: nothing
         actual:   current-story.env, the story file

All 57, by title:

    AC-2: CLAUDECODE=1 and no stamp: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: CLAUDECODE=1 and no stamp: the refusal changed neither current-story.env nor the story file
    AC-2: no guard-alive directory at all: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no guard-alive directory at all: the refusal changed neither current-story.env nor the story file
    AC-2: a fresh stamp, but another session's: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a fresh stamp, but another session's: the refusal changed neither current-story.env nor the story file
    AC-2: a directory where the stamp goes: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a directory where the stamp goes: the refusal changed neither current-story.env nor the story file
    AC-2: a stamp 901 seconds old: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a stamp 901 seconds old: the refusal changed neither current-story.env nor the story file
    AC-2: a stamp 86400 seconds old: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a stamp 86400 seconds old: the refusal changed neither current-story.env nor the story file
    AC-2: a stat that cannot answer: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a stat that cannot answer: the refusal changed neither current-story.env nor the story file
    AC-2: a clock that prints garbage: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a clock that prints garbage: the refusal changed neither current-story.env nor the story file
    AC-2: a stat that knows only the BSD spelling, 901 seconds: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: a stat that knows only the BSD spelling, 901 seconds: the refusal changed neither current-story.env nor the story file
    AC-2: no CLAUDE_CODE_SESSION_ID: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no CLAUDE_CODE_SESSION_ID: the refusal changed neither current-story.env nor the story file
    AC-2: an empty CLAUDE_CODE_SESSION_ID: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: an empty CLAUDE_CODE_SESSION_ID: the refusal changed neither current-story.env nor the story file
    AC-2: an id of 129 characters: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: an id of 129 characters: the refusal changed neither current-story.env nor the story file
    AC-2: the id [h163 x]: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: the id [h163 x]: the refusal changed neither current-story.env nor the story file
    AC-2: the id [h163.x]: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: the id [h163.x]: the refusal changed neither current-story.env nor the story file
    AC-2: the id [../h163-x]: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: the id [../h163-x]: the refusal changed neither current-story.env nor the story file
    AC-2: the id [../guard-alive/h163-x]: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: the id [../guard-alive/h163-x]: the refusal changed neither current-story.env nor the story file
    AC-2: neither HARNESS_RUN_QUEUE_DIR nor HOME: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: neither HARNESS_RUN_QUEUE_DIR nor HOME: the refusal changed neither current-story.env nor the story file
    AC-2: both of them empty: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: both of them empty: the refusal changed neither current-story.env nor the story file
    AC-2: no HARNESS_RUN_QUEUE_DIR, and no stamp under HOME: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no HARNESS_RUN_QUEUE_DIR, and no stamp under HOME: the refusal changed neither current-story.env nor the story file
    AC-2: no stamp, to PLANNED: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no stamp, to PLANNED: the refusal changed neither current-story.env nor the story file
    AC-2: no stamp, to RED: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no stamp, to RED: the refusal changed neither current-story.env nor the story file
    AC-2: no stamp, to GATES: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no stamp, to GATES: the refusal changed neither current-story.env nor the story file
    AC-2: no stamp, to REVIEW: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no stamp, to REVIEW: the refusal changed neither current-story.env nor the story file
    AC-2: no stamp, to DONE: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no stamp, to DONE: the refusal changed neither current-story.env nor the story file
    AC-2: no stamp, the phase in lower case: phase.sh set refuses, exit 1 and C-3's three lines
    AC-2: no stamp, the phase in lower case: the refusal changed neither current-story.env nor the story file
    AC-2: with no current-story.env before the refusal there is none after
    AC-2: no stamp, on a story with an unmet dependency and the wrong branch: phase.sh set refuses, exit 1 and C-3's three lines
    AC-3: --force with no stamp warns of the guard check first, then of the other two
    AC-3: --force with no stamp goes on after C-3's warning
    AC-3: --force with no session id goes on after C-3's warning
    AC-3: --force with a stamp 901 seconds old goes on after C-3's warning
    AC-3: show, board and clear date no stamp; control: set dates it, once

*`phase-guard`, 25.* The guard answers as before and leaves no file.

    HARNESS-163 AC-1: no story active, a Bash git status: the guard leaves a stamp where there was none
         expected: no stamp, then a stamp from this call
         actual:   no stamp, then no stamp
    HARNESS-163 AC-1: no story active, a Bash git status: the guard brings an old stamp up to date
         expected: a stamp from before the call, then a stamp from this call
         actual:   a stamp from before the call, then a stamp from before the call
    HARNESS-163 AC-1 control: the copy differs from the guard in one line, the one that writes the stamp
         expected: 1
         actual:   0

All 25, by title:

    AC-1: no story active, a Bash git status: the guard leaves a stamp where there was none
    AC-1: no story active, a Bash git status: the guard brings an old stamp up to date
    AC-1: no story active, a source Write: the guard leaves a stamp where there was none
    AC-1: no story active, a source Write: the guard brings an old stamp up to date
    AC-1: RED, a Bash git status (the fast path): the guard leaves a stamp where there was none
    AC-1: RED, a Bash git status (the fast path): the guard brings an old stamp up to date
    AC-1: RED, a Bash redirect into docs (parsed, allowed): the guard leaves a stamp where there was none
    AC-1: RED, a Bash redirect into docs (parsed, allowed): the guard brings an old stamp up to date
    AC-1: RED, a Bash redirect into source (parsed, denied): the guard leaves a stamp where there was none
    AC-1: RED, a Bash redirect into source (parsed, denied): the guard brings an old stamp up to date
    AC-1: RED, a docs Write (allowed): the guard leaves a stamp where there was none
    AC-1: RED, a docs Write (allowed): the guard brings an old stamp up to date
    AC-1: RED, a source Write (denied): the guard leaves a stamp where there was none
    AC-1: RED, a source Write (denied): the guard brings an old stamp up to date
    AC-1: RED, lib.sh missing (refused): the guard leaves a stamp where there was none
    AC-1: RED, lib.sh missing (refused): the guard brings an old stamp up to date
    AC-1: RED, paths.conf missing (refused): the guard leaves a stamp where there was none
    AC-1: RED, paths.conf missing (refused): the guard brings an old stamp up to date
    AC-1 control: the copy differs from the guard in one line, the one that writes the stamp
    AC-1 control: the whole copy leaves a stamp and the copy without the line leaves none
    AC-1: a session id of 41 characters, h163-0bec..., leaves that one stamp
    AC-1: a session id of 128 characters, h163-0000..., leaves that one stamp
    AC-1: a session id of 8 characters, h163_A-z..., leaves that one stamp
    AC-1: with HARNESS_RUN_QUEUE_DIR unset the stamp goes under $HOME/.cache/agentic-harness
    AC-1: with HARNESS_RUN_QUEUE_DIR empty the stamp goes under $HOME/.cache/agentic-harness

*`spawns`, 7.* The counts are already right; the stamp in the same answer is
what is missing, which is why the count cannot pass by measuring nothing.

    HARNESS-163 AC-1: Bash echo hi > docs/x.md (parsed, allowed): with a session id it leaves a stamp, and spawns what it does without one, at most 10
         expected: 10 processes, within 10, a stamp
         actual:   10 processes, within 10, no stamp

All 7, by title:

    AC-1: Bash git status, no story active: with a session id it leaves a stamp, and spawns what it does without one, at most 0
    AC-1: Bash git status, story active (the fast path): with a session id it leaves a stamp, and spawns what it does without one, at most 0
    AC-1: Bash echo hi > docs/x.md (parsed, allowed): with a session id it leaves a stamp, and spawns what it does without one, at most 10
    AC-1: Bash echo hi > src/main.ts (parsed, denied): with a session id it leaves a stamp, and spawns what it does without one, at most 12
    AC-1: Write src/main.ts: with a session id it leaves a stamp, and spawns what it does without one, at most 4
    AC-1: Write docs/x.md: with a session id it leaves a stamp, and spawns what it does without one, at most 2
    AC-1: with no guard-alive directory yet, git status costs one mkdir and nothing else

*`doctor`, 41.* Neither row exists.

    HARNESS-163 AC-5: a stamp 0 seconds old: the ok row with the stamp's age, and exit 0
         expected:   ok       guard        phase-guard.sh last ran 0s ago in this session
         exit 0
         actual:
         exit 0
    HARNESS-163 AC-6: settings.local.json holds it: the MISSING row naming the file, counted, exit 1
         expected:   MISSING  .claude/settings.local.json holds "disableAllHooks": true: no hook runs, so the phase lock is off in every session of this folder
                        take the setting out and restart Claude Code
         counted 1, exit 1
         actual:
         counted 0, exit 0
    HARNESS-163 AC-6: settings.local.json, the whole file on one line: the MISSING row naming the file, counted, exit 1
         expected:   MISSING  .claude/settings.local.json holds "disableAllHooks": true: no hook runs, so the phase lock is off in every session of this folder
                        take the setting out and restart Claude Code
         counted 1, exit 1
         actual:
         counted 0, exit 0

All 41, by title:

    AC-5: a stamp 0 seconds old: the ok row with the stamp's age, and exit 0
    AC-5: a stamp 899 seconds old: the ok row with the stamp's age, and exit 0
    AC-5: a stamp 900 seconds old: the ok row with the stamp's age, and exit 0
    AC-5: a stamp dated ahead of the clock: the ok row with the stamp's age, and exit 0
    AC-5: a stamp 901 seconds old: the MISSING row and its four lines, counted, exit 1
    AC-5: a stamp 86400 seconds old: the MISSING row and its four lines, counted, exit 1
    AC-5: no stamp but another session's: the MISSING row and its four lines, counted, exit 1
    AC-5: a directory where the stamp goes: the MISSING row and its four lines, counted, exit 1
    AC-5: a stat that cannot answer: the MISSING row and its four lines, counted, exit 1
    AC-5: a clock that prints garbage: the MISSING row and its four lines, counted, exit 1
    AC-5: a stat that knows only the BSD spelling: the ok row with the stamp's age, and exit 0
    AC-5: no CLAUDE_CODE_SESSION_ID: the MISSING row and its four lines, counted, exit 1
    AC-5: an empty CLAUDE_CODE_SESSION_ID: the MISSING row and its four lines, counted, exit 1
    AC-5: an id of 128 characters: the ok row with the stamp's age, and exit 0
    AC-5: an id of 129 characters: the MISSING row and its four lines, counted, exit 1
    AC-5: the id [../h163-x]: the MISSING row and its four lines, counted, exit 1
    AC-5: neither HARNESS_RUN_QUEUE_DIR nor HOME: the MISSING row and its four lines, counted, exit 1
    AC-5: no HARNESS_RUN_QUEUE_DIR, and no stamp under HOME: the MISSING row and its four lines, counted, exit 1
    AC-5: with nothing configured, no stamp: the MISSING row is printed and doctor exits 0
    AC-6: settings.local.json holds it: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json holds it with a comma after it: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json holds it, CRLF, a tab before and spaces after: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json holds it with a comma, CRLF: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json ends in it, with no newline: the MISSING row naming the file, counted, exit 1
    AC-6: settings.json holds it with a comma after it: the MISSING row naming the file, counted, exit 1
    AC-6: settings.json holds it as its last entry, no comma: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, the whole file on one line: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, the whole file on one line, no spaces: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, the whole file on one line, CRLF: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, a line of its own, no space after the colon: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, a line of its own, three spaces after the colon: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, a line of its own, tabs round the colon: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, a line of its own, a space before the colon: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, one line, other settings before and after it: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, one line, the same word as a value before it: the MISSING row naming the file, counted, exit 1
    AC-6: settings.local.json, one line, another key false before it: the MISSING row naming the file, counted, exit 1
    AC-6: settings.json, on the line of its opening brace: the MISSING row naming the file, counted, exit 1
    AC-6: both files hold it: a row for each, two counted, exit 1
    AC-6: with CLAUDECODE=1 and a fresh stamp: the same row beside the guard's ok row, one counted, exit 1
    AC-6: with CLAUDECODE=1 and no stamp: both MISSING rows, two counted, exit 1
    AC-6: with nothing configured the row is printed and doctor exits 0

*`settings`, 1.*

    HARNESS-163 AC-5: README.md's paragraph on the guard's stamp names it, its writer, its reader and its hand-editable answer
         expected:
         actual:   no paragraph names guard-alive/<session id>

**What the tests pin, as fact.**

- The guard's write is one line, any indentation, then exactly
  `{ : > "$__pg_alive/$__pg_sid"; } 2>/dev/null` and nothing after it. The
  control edits that line in a copy, and wants one line changed.
- The stamp is an empty regular file at C-2's key. Exit status and both
  streams are what they were, on every path and when the write cannot happen.
- `phase.sh`: C-2's seven reasons and C-3's text byte for byte; the refusal
  on stderr alone; `--force`'s warning on stdout, before the other two; the
  check after the four usage errors and before `guard_transition`; one `stat`
  process for a fresh stamp on a GNU host.
- `doctor.sh`: the new rows come after HARNESS-162's last line and before
  `  ok       .claude/harness/paths.conf`, with nothing else between; every
  line whole, leading spaces included. AC-6's row comes from C-4b's rule,
  wherever on its line the switch stands, one row and one count per file.
- The clock is asked as `date +%s`, one argument; the BSD reading as
  `stat -f %m -- <file>`, after `stat -c %Y` gave no digits. The stand-ins
  answer only those.
- `.claude/state/README.md`: C-9's four phrases in ONE paragraph, its lines
  joined by a space.

**Not constrained:** names of variables and functions other than the call
line DV-1 mutates (no test reads that line); whether one function or two
takes the reading; the order of C-4's row and C-4b's; the stamp for
`"session_id": "x"` with a space after the colon (C-1 measured none, and no
test pins it); the rest of the README paragraph; and what C-4b leaves open: the key
and `true` on different lines (29, 30), a nested key (33), a carriage return in
the middle of a line. C-4b rows 8, 22, 26, 31 and 32 have no case of their own.

**Passed on arrival, and what earns each.** Every one was run again on
mutants of a scratch candidate (below). "Alone" means nothing else went red.

| Assertions | Earned by |
|---|---|
| `phase-guard`: the answer on nine paths, 9 | the same comparison of the whole answer as HARNESS-162's; they show each case took the path its title names. The write that lets an error out turns the stderr ones red (next rows) |
| `phase-guard`: ids that leave no stamp, 11 inputs, judged as before and no file, 22; empty stdin and `not json`, 4 | candidate without the character check: `../`, a slash, a space, a dot, a backslash red, alone; without the length check: 129 red, alone; reading past `tool_input`: the inside and the after case red, alone. The text-in-a-file case went red under none of these: a quote in a JSON string is escaped, so only a guard that unescapes could fail it |
| `phase-guard`: six ways the write cannot happen, 6 | candidate without the write's `2>/dev/null`: four red; without `mkdir`'s: three; with a bare `$HOME`: the both-unset one, alone. The both-empty one went red under none |
| `spawns`: verdicts of the six twins, 6 | they show the run reached the path; the counts are in the red assertions |
| `phase`: 900, 899, 0, -50, the BSD 900, 128 characters, the HOME fallback, `--force` at 900: goes on, 8 | candidate with the limit at 899: 900, the BSD 900 and `--force` at 900 red, alone. The rest are controls beside a refused twin |
| `phase`: five usage errors, 5 | candidate with the check first in `cmd_set`: all five and the lower-case one red |
| `phase`: `CLAUDECODE` unset, none set, empty, `0`, `11`, `true`, 6 | candidate testing for any value: `0`, `11`, `true` red, alone. The unset ones are red with `_lib.sh`'s line gone (below) |
| `phase`: `show`, `board`, `clear`, 3 | the whole output is compared; that no stamp is read is the red assertion with `set 1` in it |
| `phase`: AC-4, 1 | run before the line went into `_lib.sh`, it failed: pasted below |
| `phase`: premises, 3, and T-2's "changed neither", 1 | the premises read the fixture; T-2 is refused today by its dependency, so nothing moves either way |
| `doctor`: terminal output, 5, and the unconfigured tree's other lines, 1 | candidate testing `CLAUDECODE` for any value: `0`, `11`, `true` red, alone. The rest are the absent half of a red twin |
| `doctor`: AC-6 without the line, `false` in each file, a mention, 4; the unconfigured tree's other lines, 1; the clock premise, 1 | candidate taking `false` too: the two `false` cases, alone; matching the word anywhere: the mention, alone |
| `doctor`: AM-1's no-row cases, 20: eleven `false` twins, nine lines that hold the letters and `true` | each twin is its red partner with one word changed; the mutants of C-4b's rule under "The candidate for AM-1" turn every one of the 20 red |
| `settings`: six controls | each expects its own exact complaint, and the good text expects silence |

AC-4's assertion before its line was added:

    FAIL HARNESS-163 AC-4: with both variables exported, sourcing _lib.sh leaves both unset
         expected: CLAUDECODE unset, CLAUDE_CODE_SESSION_ID unset
         actual:   CLAUDECODE 1, CLAUDE_CODE_SESSION_ID h163-lib

**The candidate.** A clone in the session's scratch directory with C-1's
block, C-2, C-3, C-4, C-4b and C-9 applied, and `sigpipe`'s address moved. It
is not in the tree and GREEN does not need it. This part is from before AM-1:
its `doctor` numbers are of the 244-assertion suite and the 42-assertion block.
Run on it, whole suites:

    phase: 158 passed, 0 failed
    phase-guard: 480 passed, 0 failed
    spawns: 171 passed, 0 failed
    doctor: 244 passed, 0 failed
    settings: 111 passed, 0 failed
    sigpipe: 91 passed, 0 failed

This story's `phase-guard` block was also green there with
`HARNESS_GUARD_NO_FASTPATH=1`. Not run on it: `guard-equiv`, `gates`,
`worktree`, `lib`, or any other suite.

Its mutants, each of this story's block (`spawns`: the whole suite):

    guard, no character check                82 passed, 5 failed
    guard, no length check                   86 passed, 1 failed
    guard, write's stderr let out            81 passed, 6 failed
    guard, mkdir's stderr let out            84 passed, 3 failed
    guard, id read past tool_input           85 passed, 2 failed
    guard, bare $HOME                        86 passed, 1 failed
    guard, `touch` instead of `: >`          spawns: 164 passed, 7 failed
    phase.sh, the call taken out             27 passed, 57 failed
    phase.sh, any CLAUDECODE                 81 passed, 3 failed
    phase.sh, limit 899                      81 passed, 3 failed
    phase.sh, limit 901                      79 passed, 5 failed
    phase.sh, check before the usage errors  78 passed, 6 failed
    phase.sh, check after guard_transition   82 passed, 2 failed
    phase.sh, show takes the reading too     83 passed, 1 failed
    doctor.sh, limit 899                     40 passed, 2 failed
    doctor.sh, any CLAUDECODE                39 passed, 3 failed
    doctor.sh, `false` matches too           40 passed, 2 failed
    doctor.sh, settings.json not read        39 passed, 3 failed
    doctor.sh, the word matched anywhere     41 passed, 1 failed

**The candidate for AM-1.** A copy of that candidate with C-4b's four clauses
in `doctor.sh` (builtins only) and the new wording. This story's `doctor`
block on it, and on mutants of the rule:

    C-4b's rule                                       73 passed, 0 failed
    the rule before AM-1 (trimmed whole line)          62 passed, 11 failed
    `false` matches too                                59 passed, 14 failed
    clause 1 (backslash) dropped                       72 passed, 1 failed
    clause 4 (what follows `true`) dropped             71 passed, 2 failed
    only the first occurrence on the line tried        72 passed, 1 failed
    the key without its opening quote                  71 passed, 2 failed
    letters allowed before the closing quote           71 passed, 2 failed
    any `true` later on the line                       68 passed, 5 failed
    the string "true" taken as true                    72 passed, 1 failed
    backslashes removed from the line first            72 passed, 1 failed
    backslashes removed, and clause 4 dropped          68 passed, 5 failed
    settings.json not read                             69 passed, 4 failed

The `false` mutant's 14 are the two older `false` cases, the eleven twins and
"false, and another key true after it":

    FAIL HARNESS-163 AC-6: settings.local.json, the whole file on one line, but false: no row, and every line as it is without the file
    FAIL HARNESS-163 AC-6: settings.json, on the line of its opening brace, but false: no row, and every line as it is without the file
    FAIL HARNESS-163 AC-6: settings.local.json, one line, false, and another key true after it: no row, and every line as it is without the file

What turns each of the other eight red: the string "true", its own mutant;
letters and a digit after `true`, clause 4 dropped; a key that ends in the same
letters, no opening quote; one that begins with them, letters before the
closing quote; a key ending in an escaped quote, clause 1 dropped (alone); the
word as a value, any `true` later on; the text inside a string, only the mutant
with backslashes removed and clause 4 dropped, because either half alone still
refuses it. The pre-AM-1 rule's 11 are the 11 new ones red today.

**Expected value of every negative control.** The ones marked "candidate"
are claims until GREEN measures them against the shipped files.

| Control | Limit | Value |
|---|---|---|
| lines that differ in the copy without the write | exactly 1 | 0 now; candidate 1 |
| that copy, and the whole one | no stamp; a stamp | none and none now; candidate as wanted |
| twin counts: idle, fast, docs redirect, source redirect, Write source, Write docs | 0, 0, 10, 12, 4, 2 | 0, 0, 10, 12, 4, 2, now and on the candidate |
| `guard-alive` missing | 1 `mkdir`, 1 in all | 0 and 0 now; candidate 1 and 1 |
| stamp age, `phase.sh` and `doctor.sh` | 900 | candidate: 899 and 900 go on, 901 is refused |
| id length | 128 | candidate: 128 is a name, 129 is not |
| `stat`s traced in `show`, `board`, `clear`, `set` | 0, 0, 0, 1 | 0, 0, 0, 0 now; candidate as wanted |
| README controls | one complaint each | measured now, final |

**Deferred verifications, declined.** DV-1, DV-2 and DV-3 are GATES' and were
not run: in RED `phase.sh` has no call to take out and reads neither
variable. What the candidate gave, for comparison only:

- DV-1's expression, on the candidate, red the 57 that are red today, so
  expect `phase: 101 passed, 57 failed`.
- DV-3's deletion with its environment, on the candidate, whole `phase`
  suite: `phase: 69 passed, 89 failed`, 39 of them older than this story,
  the first `it refuses on the wrong branch`.
- DV-2 needs the live guard. Nothing here observed that the live session's
  hook input holds the id `phase.sh` will see.

**C-7's callers, checked again against the tree.** The list held. The suites
that run `phase.sh set` are `phase`, `gates` (4569, 4571, 5047) and
`worktree` (221, 238, 261, 303, 326); the rest hold it as text. The suites
that run `doctor.sh` are `doctor` and `worktree` (348 to 407), and
`doctor_golden` is `doctor`'s. No script, hook or workflow runs `phase.sh
set`. With `_lib.sh`'s line in place and nothing else changed:

    worktree: 73 passed, 0 failed
    gates: 1242 passed, 0 failed
    guard-equiv: 451 passed, 2 failed

`guard-equiv`'s red is its nested run of `phase-guard` (HARNESS-128 AC-6),
which sees the 25; it goes green when `phase-guard` does.

**For GREEN.**

- **The block C-4 puts above `doctor.sh:175` moves `sigpipe.test.sh`'s
  address.** The new number is `grep -n '^BOOTSTRAPPED="\$(grep'
  scripts/doctor.sh`.
- **`phase-guard.test.sh` copies the live guard and `lib.sh`; it never edits
  them.** C-10's order still holds.
- **Do not add `2>&1`, a comment or a second statement to the write line.**
  The control's `sed` is anchored at both ends.
- **A switch written on one line is seen, and pinned (AM-1).** Comparing the
  trimmed line, as `doctor.sh` does for `onFailure`, is not enough: read
  C-4b's rule. Try every occurrence of the key on the line, not only the first
  (row 14 is the one case that tells), and look at the character before the
  opening quote (row 27 is the one case that tells).
- **Not covered:** macOS (`touch -d`, BSD `stat`, `: >` on an empty file).
  The BSD branch is driven by a stand-in, not by BSD.
- **One call was refused by the phase lock**, not by a timeout: a compound
  command that changed directory into `.claude/tests` and then ran `sed -i`
  on a bare `floors.conf` was judged on `floors.conf` at the root, `source`.
  The same edit naming `.claude/tests/floors.conf` was allowed, as
  `classify.sh` says it should be (`harness`). No timed-out call, no retry.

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

### Diff review, round 1 (HARNESS-163, `origin/main...HEAD`, merge-base d8293c6)

What this change does: The phase guard (the hook that judges every Write, Edit and Bash call) now leaves an empty file per Claude Code session, outside the repository, each time it starts. Inside Claude Code, `phase.sh set` refuses when that file is missing or more than 15 minutes old, and `doctor.sh` reports the file's age. `doctor.sh` also reports, from any terminal, a settings file that holds `"disableAllHooks": true`.

What I checked: the whole non-docs diff, every caller of `phase.sh set` and `doctor.sh`, the other users of the cache directory, the four changed suites' new blocks, and the stamp block run on inputs of my own in a scratch directory. I found nothing that must or should be fixed before the PR.

**Nice to have:**

1. **The session id is searched for in the whole input; only its first 4 KB can hold it** (`.claude/hooks/phase-guard.sh:85-88`)
   - **What this is:** The two lines that cut the hook input at `"tool_input"` and read `session_id` from what comes before.
   - **Problem:** The cost is roughly (bytes before `"tool_input"`) x (total bytes). With no such key it is quadratic in the whole input: 64 KB took 0.13 s and 128 KB 0.43 s here, in line with GREEN's 91 s at 2 MB. No real call has that shape today, so the 15 s limit holds only because the client puts short fields first.
   - **Fix:** In `.claude/hooks/phase-guard.sh`, take `__pg_head=${HOOK_INPUT:0:4096}` and run both expansions on `__pg_head` instead of `HOOK_INPUT`. The write line is untouched, so the suite's one-line control still holds. Measured on a copy: 2 MB with no key 0.05 s, and the stamp is still written for every shape I tried.
   - **If we skip it:** Nothing changes today. If a later client moves `tool_input` or adds a long field before it, large writes time out and are refused, with nothing pointing at this line.
   - **Route:** GATES

### Answers to the questions put

- **Is the 91 s shape reachable, and is the expansion bounded?**
  - Not reachable from `.claude/settings.json`. The guard is matched only on `PreToolUse` for `Write|Edit|MultiEdit|NotebookEdit|Bash`, and every such input carries `"tool_input"` after a few short fields.
  - Bounded for the real shape: about 220 bytes before the key cost 0.04 s at 500 KB and 0.07 s at 2 MB, the same with multibyte text.
  - With a long field before the key it grows: 2 KB before it cost 0.09 s and 16 KB cost 0.40 s, both at 500 KB. The only fields there are `cwd` and `transcript_path`, which are path-length limited, so I estimate under 1 s at 2 MB in the worst case.
- **Can agent-controlled text forge or suppress the id, or redirect the write?**
  - No. Inside a JSON string a quote is written `\"`, so neither `"session_id":"` nor `"tool_input"` can be spelled in a command, file content, description, path or cwd.
  - The id is taken at its first occurrence, which is the real one, and must be 1 to 128 characters of letters, digits, `_` and `-`, so no `/` or `.` reaches the path. The suite pins all of this.
  - The hook's own environment picks the directory, not the Bash tool's.
  - A symlink at the stamp path would be followed, and the guard would empty its target on every call. Planting one takes a deliberate `ln -s` the agent could equally write through directly, so I did not count it. It was not run: Git Bash `ln -s` makes a copy.
- **Does `phase.sh set` refuse in ordinary use?** I found no case beyond the ones the story already names (the `!` prompt, a session started in an older checkout, a 15-minute approval wait).
  - A terminal and CI have `CLAUDECODE` unset, so the check is off.
  - A git worktree and a second session work because the key is per session and outside the tree.
  - A subagent was seen working in DV-2, and this dispatch also saw `CLAUDECODE=1` with the main session's id.
  - A clock set back reads as fresh.
  - A refresh overwrites `phase.sh` and the guard together.
  - No script, hook or workflow runs `phase.sh set` or `doctor.sh`; they only print the commands. No document chains `phase.sh set` after another command.
  - The suites that run `phase.sh set` all source `_lib.sh`, which unsets both variables.
  - One way to cause it yourself: prefixing `HARNESS_RUN_QUEUE_DIR=` to the `phase.sh set` call makes it look where the hook did not write. No document tells anyone to do that.
- **Are the refusal, the `--force` warning and doctor's rows true, and is any document now false?**
  - The texts are true in each reading I traced.
  - No document is false. `.claude/harness/procedure.md:118` and `.claude/harness/rules.md:189-192` still describe two refusals and do not mention the third. The story puts those files out of scope and the refusal carries its own instruction, so this is not a finding.
- **Two copies of `guard_alive_reading`:** byte-identical, 23 lines each (`diff` of the two function bodies is empty). No test pins the text, but each suite pins every reading on its own copy.
- **Do the suites touch the real `~/.cache/agentic-harness`?** No. Every guard, `phase.sh` and `doctor.sh` call that carries a session id also sets `HARNESS_RUN_QUEUE_DIR` or a `HOME` of the suite's own, and no other fixture holds a `session_id` for the guard. After my runs the real `guard-alive` holds no `h163-` file.

Load assumed: one developer machine, a handful of sessions, one hook call per tool call, about five `phase.sh set` per story.

Not checked: whether the hook's `session_id` and the Bash tool's `CLAUDE_CODE_SESSION_ID` stay equal after `/clear` or a resumed session, and whether the terminal client exports the variable at all (only the desktop client was ever probed). If either fails, every `phase.sh set` there is refused and none of doctor's three hints names the cause. Also not run: macOS, and the 2 MB no-key input itself (I ran 64 KB and 128 KB).

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-24T08:04:30Z
    commit: 8ea0496 (working tree had uncommitted changes)
    tree:   67cd7aa01785bfc3004c2e6f33ab30ab849b656f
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

- Planned 2026-12-08 from the runtime audit, round 2, group A (HK2-5).
  Per-run cost added: 0 processes per hook call (AC-1), one file test per
  `phase.sh set`, which runs about five times a story.
- Not to be started until HARNESS-161 has closed and written its word
  here.
- It shares `phase-guard.sh`, `doctor.sh` and their suites with
  HARNESS-162: a collision, which `touches:` declares. Run 162 first.
- **HARNESS-161: confirmed as planned.**
  - The hook input's `session_id` equals the `CLAUDE_CODE_SESSION_ID` a
    Bash call sees in the same session, and a subagent carries the same
    value, so the guard's stamp is findable from `phase.sh`.
  - A 4.5-hour window with no command hook configured at all, which no
    `onFailure` setting can see, is the case this story exists for.
  - Evidence: `docs/wiki/audits/hook-failures-2026-12-08.md`, sections 2
    and 4.
- **Re-planned 2026-12-23 at `d8293c6` (release 182), after HARNESS-162
  merged.** What changed in this file: the three `4986995` references in
  AC-1, AC-2 and AC-3 now name `d8293c6` (a stale reference, not a
  change of meaning: `scripts/phase.sh` is the same file at both, and
  the guard at `d8293c6` leaves no stamp either, measured);
  `## Context` says what is left to catch; `## Contract`,
  `## Deferred verifications` and `## Out of scope` are rewritten;
  `touches:` gains `settings.test.sh` (AC-5's README half) and
  `sigpipe.test.sh` (the address C-4 moves).
- **Still worth building: yes.** HARNESS-162 refuses a guard that fails.
  It cannot see a guard that was never asked to run: no hook configured
  (the 4.5 hours of 2026-12-01), `disableAllHooks` left in, a client
  that ignores `onFailure`, a session started outside the repository.
  `## Context` has the evidence for each.
- **One cycle: yes.** One behaviour (a stamp, read in two places), about
  65 lines of script over three files and five suites, smaller than
  HARNESS-162. If it had to be cut: (a) the stamp, `phase.sh set` and
  `_lib.sh` (AC-1 to AC-4); (b) doctor's row and the state README
  (AC-5), which needs (a) merged.
- **DV-1 as first written mutated the live guard.** With HARNESS-162's
  setting live that is not allowed (its C-9). The defect put back is now
  a mutation of `scripts/phase.sh`, and the stamp's assertion is
  controlled in the suite on a copy (C-8, C-10).
- **Readings taken, each inside the criterion as written.**
  - AC-1, "on every path": a `could not load` refusal stamps too (C-1).
  - AC-1, input with no usable `session_id`: there is no key, so no
    stamp; real hook input always carries one.
  - AC-1, "every process count it pins is unchanged": true as written,
    and empty by itself, since no pinned input has a session id; C-8
    adds a twin per path that has one, held to the same numbers.
  - AC-2, the 899 and 901 pair: run with the clock fixed (C-8).
    900 itself goes through.
  - AC-5, "lists the stamp with its `Hand-editable` answer": a paragraph
    beside the queue lock's, not a table row, as the first contract's
    C-2 already allowed for a stamp outside `.claude/state/` (C-9).
- **Measured while planning, on copies under a scratch directory, never
  on the live files:** the tables in C-1 and C-2. Not measured: macOS
  (bash 3.2, BSD `stat` and `touch`, whether `: >` moves the time of an
  empty file on APFS); Linux, which CI runs; the terminal client, whose
  Bash tool was never seen to set `CLAUDE_CODE_SESSION_ID` (HARNESS-161
  probed the desktop client only, 2.1.335; this dispatch ran on 2.1.355
  and had it); a subagent's own hook input (DV-2).
- **Whether `disableAllHooks` is caught, checked by reading, not by
  turning hooks off in this session:** with it set, no guard runs, so no
  stamp is refreshed. In a session started with it, `phase.sh set`
  refuses at once (`none`); in one where it was added mid-session, from
  15 minutes after the last guarded call (`old`). The refusal sends the
  reader to doctor, whose `MISSING` row names the setting first. What it
  does not reach is the user's own terminal: question 2.
- **Question 1, answered: refuse (the user, 2026-12-23) (C-2, `noid`).** `CLAUDECODE=1` and no usable
  `CLAUDE_CODE_SESSION_ID`: refuse, or go on with a warning? Written as
  refuse.
- **Question 2, answered: add it here, as AC-6 (the user, 2026-12-23) (C-4b).** A doctor row for `"disableAllHooks": true`
  that prints from any terminal. The criterion as proposed and approved,
  now in `## Acceptance criteria`:
  *AC-6 (doctor names the switch, from any terminal). Given
  `.claude/settings.local.json` or `.claude/settings.json` holding a
  line whose trimmed text is `"disableAllHooks": true`, with or without
  a trailing comma, when `bash scripts/doctor.sh` runs, with `CLAUDECODE`
  set or unset, then it prints C-4b's `MISSING` row naming that file and
  counts it. Given neither file holds the line, or holds it as `false`,
  then the row is absent and every other line is unchanged. Control: the
  same fixture with and without the line.*
- **Does the guard run for a subagent's calls, and for a second
  worktree driven with `cd`?** Hooks do fire for subagents: the audit
  counted 1,088 failed PreToolUse Bash records in subagent transcripts
  (`hook-failures-2026-12-08.md`, Evidence 1). This planning dispatch
  was a subagent and saw the main session's id in
  `CLAUDE_CODE_SESSION_ID` (it names the main transcript file), with
  `CLAUDECODE=1` and no `CLAUDE_PROJECT_DIR`, on client 2.1.355. A `cd`
  into another worktree changes neither the session nor which folder's
  guard judges the call, so the stamp is found there too; that is why
  the key is outside the tree (C-2). Neither was observed end to end:
  DV-2 step 4 is the subagent's check.
- **Refused calls while planning (2026-12-23):** none. No
  `timed out; blocking` retry was needed.
- RED, checked by the orchestrator (2026-12-24): both attested records
  `fresh`; the log's 120 failures all carry this story's name (doctor 30,
  phase-guard 25, phase 57, settings 1, spawns 7), no older assertion red,
  no suite died; nothing under the real `guard-alive`. Also run:
  `selftest-needed: 1581 passed, 0 failed`.
- RED met one refusal by the phase lock: a `cd` into `.claude/tests` and
  `sed -i` on a bare `floors.conf` was judged as a root-level path. Not
  reproduced by the orchestrator in five simple spellings against the live
  guard. Cause not known; the call went through with the full path.
- RED closed (2026-12-24): 131 assertions fail (doctor 41, phase 57,
  phase-guard 25, spawns 7, settings 1), all this story's, checked in the
  attested log; both records `fresh`.
- **A bug in the phase lock, found here and not this story's.** Cause of the
  two refusals above (`floors.conf`, and an adjudicator's `fns.sh`): the
  guard resolves every relative target in a Bash command against the
  directory of the command's LAST `cd`, also for a write that comes before
  it. It fails open as well as shut. Asked of the live guard (identical to
  `main`'s, d8293c6) by piping hook input, in RED, nothing written;
  SCRATCH is a directory outside the repository:

    DENIED   echo a > src/main.ts
    allowed  echo a > src/main.ts; cd SCRATCH
    allowed  echo a > src/main.ts && cd .claude/tests && ls
    allowed  cd src; echo a > main.ts; cd SCRATCH
    allowed  cd SCRATCH && echo a > fns.sh
    DENIED   cd SCRATCH && echo a > fns.sh; cd /d/agentic-dev-harness && git status

  It needs a story of its own, not yet in the backlog. GREEN here leaves the
  guard's path resolution alone.
- **GREEN (2026-12-24), by the `feature-developer` dispatch, resolved to
  `claude-opus-5-6`, in C-10's order.**
  1. `scripts/doctor.sh`: 73 lines after HARNESS-162's `case`, C-4b's row
     first, then C-4's. `sigpipe.test.sh`'s address 175 -> 248. `doctor` 275
     and `sigpipe` 91 green before the guard was touched.
  2. The guard as a candidate outside the tree: `bash -n`, C-10's five runs
     as wanted (the unset-HOME run first failed on my own `env` option
     order, status 127, and was 0 with both streams empty once that was
     fixed), then the whole `phase-guard` suite on it in a scratch clone,
     480 passed. Installed with one `cp`, `mv`, `bash -n`; mode unchanged.
  3. The first call under the new guard, the same session id a subagent sees
     in `CLAUDE_CODE_SESSION_ID`:

    -rw-r--r-- 1 ryanc 197609 0 Dec 24 01:27 /c/Users/ryanc/.cache/agentic-harness/guard-alive/50de93ba-4d5e-42a5-809d-92380e90a179

     The next call read the clock as 01:27:13, the file as 01:27:12, and
     doctor printed `phase-guard.sh last ran 1s ago in this session`. DV-2 is
     still GATES' to run; this is not a claim on it.
  4. `phase-guard` 480, `guard-equiv` 453, `spawns` 171, one at a time.
  5. `scripts/phase.sh`, then `phase` 158.
  6. `.claude/state/README.md` and `VERSION` (183). Floors not touched.
- **GREEN, the controls RED marked "candidate", measured on the shipped
  files.** All equal to RED's numbers:

    lines that differ in a copy without the write            1
    twins idle, fast, docs, source, Write source, Write docs 0 0 10 12 4 2 (same without a session id)
    guard-alive missing                                      1 mkdir, 1 in all
    age 0, 899, 900 / 901, phase.sh and doctor.sh            go on / refused
    id of 128 / 129 characters, both scripts                 usable / not usable
    stat in show, board, clear, set                          0 0 0 1

  The `stat` row and "the copy leaves no stamp" are the suites' own
  equality assertions, passing; the rest I also ran by hand. C-4b's 33 rows
  were run through the shipped `doctor.sh` in the scratch clone: 33 as the
  table says.
- **GREEN, runs.** The six suites of the handoff: 1204 assertions, all green,
  at the floors. Twenty more suites (`guard-equiv`, `sigpipe`,
  `selftest-needed`, `worktree`, `gates` and those that name a changed file):
  8036, all green. `gates.sh` exits 0 with every gate unconfigured: it judged
  nothing.
- **GREEN, a limit of C-1's shape, not changed.** `${HOOK_INPUT%%"tool_input"*}`
  is slow on a large input that holds no `"tool_input"`: 2 MB took 91 s here
  (2.5 s before), 256 KB 1.7 s (0.4 s). With `"tool_input"` near the front, as
  the client writes it, 2 MB costs 2.7 s against 2.6 s. No input without it
  is known for the tools this hook is matched to.
- **GREEN, refused calls:** none; no timed-out call, no retry. No departure
  from the contract.
- GREEN, checked by the orchestrator (2026-12-24): read the whole code diff
  against C-1 to C-4b and C-9; both attested records `fresh` and `exit: 0`
  (nothing re-run directly); the only suite file changed is `sigpipe`'s one
  address. One mutation from the handoff's table, the one predicted to be
  caught by a single assertion, against the committed `scripts/doctor.sh`:
  only the first occurrence of the key on a line is tried
  (`/=~ \$switch_re \]\] && return 0$/s/$/; break/`), suite `doctor`:

    FAIL HARNESS-163 AC-6: settings.local.json, one line, the same word as a value before it: the MISSING row naming the file, counted, exit 1
    doctor: 274 passed, 1 failed

  One red, as predicted. Restored: `git status` clean, and the attested
  green record is `fresh` again on the restored tree.
- For the diff review: the guard on a 2 MB input with no `"tool_input"` at
  all takes 91 s by GREEN's measurement, over the 15 s limit. The hook's
  tools always send that key, so no real call is known to have the shape.
- GATES (2026-12-24): GREEN's full gate run stands, tree 67cd7aa0; not run again.
- Diff review round 1, finding 1 (Nice to have, the id searched for in the
  whole input): not taken here. No real call has the shape, and the fix is a
  change to the live guard that would restart these steps. Left for the
  story that fixes the guard's last-`cd` resolution, which edits it anyway.
- Not known, from the same review: whether the hook's `session_id` and
  `CLAUDE_CODE_SESSION_ID` stay equal after `/clear` or a resumed session,
  and whether the terminal client sets the variable. If not, `phase.sh set`
  is refused there and the user goes on with `--force`.
- Self-test at GATES → REVIEW (2026-12-24). The suites `--floors` named, each
  alone, all `1 harness suite(s) passed.`: doctor 275, floors 9, phase 158,
  phase-guard 480, settings 111, spawns 171. Then `--changed`, attested,
  `fresh`: `exit: 0`, `duration: 1477s`, `last: 38 harness suite(s) passed.`
  (11,383 assertions). Its header:
  `selftest: --changed — every suite: .claude/tests/_lib.sh is read by every suite`
- DONE (2026-12-24): PR #257 merged by the user as 7c1a71e. CI on it, first
  run: `boundaries` 8 s, `gates` 2 m 33 s, of which the self-test 2 m 26 s,
  all 38 suites (11,448 assertions executed there, 11,383 declared); the job
  has no limit near that. No review comment.
