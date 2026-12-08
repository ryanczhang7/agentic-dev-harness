# Hook failures: the exit-127 run and the guard timeouts, 2026-12-08

Spike HARNESS-161. It follows two defects from
`runtime-cut-2-2026-12-08.md`: HK2-5 (hooks exited 127 for days with nothing
saying so) and HK2-4 (a timed-out guard lets the call run).

**State of this document:** complete.
- The transcript work (AC-1, AC-2, AC-5 and the subagent half of AC-4) was
  done by a `lead-po` dispatch, resolved `claude-fable-5-2`.
- The client probes (AC-3) and the hook-input half of AC-4 were run by the
  orchestrator (`claude-opus-5-5`) on 2026-12-08, with the user's permission.

## Scope

- **Read:** the session
  `C:/Users/ryanc/.claude/projects/D--trump-crime-family-TCF-022/81111dbb-b509-4fe7-9dd4-bdb0b5c18d99.jsonl`
  (38,469 lines) and the 259 `.jsonl` files under its `subagents/` directory;
  the three other sessions in that folder (`1f0572d5`, `56596063`,
  `e30f336f`); the worktree `D:/trump-crime-family-TCF-022` at `0e1e0b9`, its
  reflog and history, read only; for the timeouts, every transcript under
  `C:/Users/ryanc/.claude/projects/` that holds a `hook_cancelled` record.
- **Harness commit:** `060d101` (branch
  `story/HARNESS-161-find-why-every-hook-exited-127-in-one-wo`).
- **Tools:** bash, awk, grep. All timestamps are UTC, as the transcripts
  record them.
- **Left out:** fixing anything; the cause of the timeouts; what was written
  while the lock was off; the desktop app's own storage (see "What was not
  checked").

## Decided

- **HARNESS-162: confirmed as planned.** On client 2.1.335 (desktop),
  `"onFailure": "block"` on a PreToolUse command hook refused the call in all
  three failure modes: cannot run its command (exit 127), times out, exits 1.
  Without it, all three let the call run (Evidence 3).
  - That setting is the only part of the story that could have caught this
    run. In all 1,941 failures the hook command was
    `bash "<a folder without the script>/.claude/hooks/…"`, so
    `phase-guard.sh` never started, and its own exits could not help
    (Evidence 2).
  - **One thing the story must carry into RED.** When the guard script
    cannot start, the model is shown the client's message, not the guard's:
    `[command hook N]: failed; blocking because onFailure is "block"` plus
    the exit code. The guard cannot print the way out in that case.
  - In this run the condition lasted until the client restarted, so every
    Bash, Write and Edit would have been refused for that time, including any
    command meant to repair it. The way out is outside the session: restart
    the client, or set `disableAllHooks` in `.claude/settings.local.json` by
    hand. The story's documentation and `doctor.sh` row must say so, because
    the refusal message cannot.
- **HARNESS-163: confirmed as planned.** For the same Bash call, the hook
  input's `session_id` equals the `CLAUDE_CODE_SESSION_ID` the command sees
  (Evidence 4). So a stamp the guard writes, keyed on the hook input's
  `session_id`, is one `phase.sh` can find from its own environment.
  Two findings add weight to this story:
  - On 2026-12-01 the session ran for 4.5 hours with **no command hook
    configured at all**: 101 guarded calls in the main file, no failure
    record of any kind (Evidence 2, "A third state"). No `onFailure` setting
    can see that. A stamp the guard leaves can.
  - A subagent shares the main session's id, so a stamp keyed on it cannot
    tell a subagent's call from the main session's. For HARNESS-163 that does
    not matter: the question it asks is whether the guard ran in this
    session, and a guarded call in either one answers it.
- **`CLAUDE_PROJECT_DIR` is not in the Bash tool's environment** (Evidence
  4). A script the Bash tool starts cannot compare it with its own tree. A
  check for "the project directory names another tree" therefore has to run
  inside a hook, where the variable exists. This is a constraint on both
  stories, not a decision.

## Evidence

Not settled. A story that depends on a number here re-runs the command first.

### 1. The counts (AC-1)

**Rule (Contract C-1).** One hook result is one line whose `attachment` has
`"type":"hook_non_blocking_error"` and `"exitCode":127`. The main session
file and the files under `subagents/` are counted separately.

**Commands.** `extract.sh` turns each matching line into one tab-separated
row: event, hook name, timestamp, `cwd`, version, entrypoint, duration, file.

```bash
#!/usr/bin/env bash
# usage: extract.sh FILE...
for f in "$@"; do
  grep '"attachment":{"type":"hook_non_blocking_error"' "$f" | grep '"exitCode":127' |
  awk -v f="$(basename "$f")" '
    function fld(k,   re,s){ re="\"" k "\":\"[^\"]*\""; if (match($0,re)) { s=substr($0,RSTART,RLENGTH); sub("^\"" k "\":\"","",s); sub("\"$","",s); return s } return "-" }
    function num(k,   re,s){ re="\"" k "\":[0-9]+"; if (match($0,re)) { s=substr($0,RSTART,RLENGTH); sub(".*:","",s); return s } return "-" }
    { print fld("hookEvent") "\t" fld("hookName") "\t" fld("timestamp") "\t" fld("cwd") "\t" fld("version") "\t" fld("entrypoint") "\t" num("durationMs") "\t" f }'
done
```

```bash
P="C:/Users/ryanc/.claude/projects/D--trump-crime-family-TCF-022"
F="$P/81111dbb-b509-4fe7-9dd4-bdb0b5c18d99.jsonl"
S="$P/81111dbb-b509-4fe7-9dd4-bdb0b5c18d99/subagents"
bash extract.sh "$F" > main.tsv; bash extract.sh "$S"/*.jsonl > sub.tsv
cut -f1 main.tsv | sort | uniq -c                    # by event
cut -f4 main.tsv | sort | uniq -c                    # by cwd
cut -f3 main.tsv | cut -c1-10 | sort | uniq -c       # by day
cut -f5,6 main.tsv | sort | uniq -c                  # by version, entrypoint
cut -f3 main.tsv | sort | sed -n '1p;$p'             # first, last
```

The same five lines were run on `sub.tsv`.

**Totals.** 1,941 results: 585 in the main file, 1,356 in 58 of the 259
subagent files.

| By event | main | subagents | total |
|---|---|---|---|
| PreToolUse | 343 | 1,356 | 1,699 |
| UserPromptSubmit | 122 | 0 | 122 |
| Stop | 120 | 0 | 120 |

PreToolUse by tool: main 324 Bash, 12 Write, 7 Edit; subagents 1,088 Bash,
239 Edit, 29 Write.

| By `cwd` | main | subagents | total |
|---|---|---|---|
| `D:\trump-crime-family-TCF-022` | 507 | 1,287 | 1,794 |
| `D:\trump-crime-family-TCF-046` | 78 | 69 | 147 |

| By day | main | subagents | `cwd` |
|---|---|---|---|
| 2026-11-29 | 74 | 69 | TCF-046 |
| 2026-11-30 | 0 | 0 | |
| 2026-12-01 | 71 | 224 | TCF-046 (4, main), TCF-022 (67 main, 224 subagents) |
| 2026-12-02 | 269 | 466 | TCF-022 |
| 2026-12-03 | 77 | 153 | TCF-022 |
| 2026-12-04 | 94 | 444 | TCF-022 |

- **By client version:** all 1,941 are `2.1.330`, entrypoint
  `claude-desktop`.
- **First:** 2026-11-29T21:26:47.189Z (main, UserPromptSubmit, TCF-046).
  **Last:** 2026-12-04T20:26:32.014Z (main, Stop, TCF-022). In the subagent
  files: 2026-11-29T21:26:53.060Z to 2026-12-04T20:23:36.397Z.
- **Duration:** median 153 ms in the main file and 227 ms in the subagent
  files; the largest is 15,036 ms. The audit's "about 70 ms each" is near the
  minimum (43 ms), not the middle.

**The difference from the audit's 1,584 + 107 + 105.** The audit does not
record its commands, so this is a fit and not a proof:

- 1,584 is PreToolUse with `cwd` TCF-022: 297 (main) + 1,287 (subagents).
- 107 and 105 are UserPromptSubmit and Stop on or after 2026-12-01 whatever
  the `cwd`. By `cwd` TCF-022 they are 106 and 104. The one extra of each is
  in TCF-046 at 2026-12-01T05:17Z.
- The same date window gives 1,586 for PreToolUse, not 1,584. So the audit's
  three numbers come from two different rules.
- The audit left out 2026-11-29 entirely: 143 results in TCF-046.

**The difference from planning's 585.** 585 is the main file only. It is
right. The 1,356 in `subagents/` are the rest.

**Control, checked by hand.** Day 2026-12-01, `cwd`
`D:\trump-crime-family-TCF-046`, main file. The rule gives 4. Listing every
line of that day and `cwd` (435 lines, all record types) and reading the list
gives 4: lines 21894 (UserPromptSubmit), 21919 and 21925 (PreToolUse:Bash)
and 21931 (Stop), all at 05:17Z. Both numbers are 4.

### 2. The leads, and the cause (AC-2)

#### What the session shows first

The failures did not follow the tree the session was in. They switched on and
off five times, and three of the switches fall on a `git worktree` command.

Every turn end writes a `stop_hook_summary` record. It says how many hooks
ran and whether one failed, so it shows the state of the command hook even
when the hook succeeded. Runs of those records, main file, from line 20000:

```bash
awk -v START=20000 -f stops.awk "$F"
```

```
trump-crime-family-TCF-035  cmdhook     ok   6 stops  lines 20115-20449  2026-11-29T20:07:11 .. 2026-11-29T20:40:04
trump-crime-family-TCF-046  cmdhook     ok   7 stops  lines 20596-20866  2026-11-29T20:57:26 .. 2026-11-29T21:24:39
trump-crime-family-TCF-046  cmdhook     127  16 stops lines 20922-21932  2026-11-29T21:27:11 .. 2026-12-01T05:17:28
trump-crime-family-TCF-046  NO-cmdhook  ok   22 stops lines 22155-23039  2026-12-01T14:09:03 .. 2026-12-01T18:33:51
trump-crime-family-TCF-022  NO-cmdhook  ok   1 stops  lines 23141-23141  2026-12-01T18:36:39 .. 2026-12-01T18:36:39
trump-crime-family-TCF-022  cmdhook     127  84 stops lines 23201-28893  2026-12-01T18:48:08 .. 2026-12-03T03:18:23
trump-crime-family-TCF-035  cmdhook     ok   18 stops lines 29029-30103  2026-12-03T03:41:08 .. 2026-12-03T05:27:28
trump-crime-family-TCF-022  cmdhook     ok   2 stops  lines 30293-30322  2026-12-03T07:06:47 .. 2026-12-03T07:08:58
trump-crime-family-TCF-045  cmdhook     ok   16 stops lines 30496-31532  2026-12-03T07:24:20 .. 2026-12-03T13:58:08
trump-crime-family-TCF-022  cmdhook     ok   83 stops lines 31647-36777  2026-12-03T16:08:39 .. 2026-12-04T14:06:17
trump-crime-family-TCF-022  cmdhook     127  20 stops lines 36897-38347  2026-12-04T14:10:40 .. 2026-12-04T20:26:32
trump-crime-family-TCF-022  cmdhook     ok   2 stops  lines 38444-38461  2026-12-04T20:51:42 .. 2026-12-04T20:52:06
```

`stops.awk`, in full:

```awk
# runs of stop_hook_summary records sharing (cwd, has a command hook, errored)
function last(k,   s,r,p,i){ s=$0; r="-"; p="\"" k "\":\""; while ((i=index(s,p))>0) { s=substr(s,i+length(p)); r=substr(s,1,index(s,"\"")-1) } return r }
NR<START{next}
index($0,"\"subtype\":\"stop_hook_summary\"") {
  cw=last("cwd"); sub(/.*\\/,"",cw); ts=substr(last("timestamp"),1,19)
  hc="?"; if (match($0,/"hookCount":[0-9]+/)) hc=substr($0,RSTART+12,RLENGTH-12); s=$0; nb=gsub(/{"command":"callback"/,"",s); cmd=(hc-nb>0)?"cmdhook":"NO-cmdhook"; er=index($0,"exit 127")?"127":"ok"
  key=cw "\t" cmd "\t" er
  if (key!=pk) { if (pk!="") printf "%s\t%d stops\tlines %d-%d\t%s .. %s\n", pk, c, a, b, ta, tb; pk=key; c=0; a=NR; ta=ts }
  c++; b=NR; tb=ts }
END{ printf "%s\t%d stops\tlines %d-%d\t%s .. %s\n", pk, c, a, b, ta, tb }
```

A hook counts as a command hook when `hookCount` is larger than the number of
`{"command":"callback"` entries. Matching the label `"command hook"` is
wrong: client 2.1.335 sometimes writes the command text there instead.

**The five switches, and what the transcript holds at each.**

| # | When | Switch | What the session did just before |
|---|---|---|---|
| T1 | 11-29T21:24:39 to 21:26:47 | ok to 127 | Line 20854, 21:24:34: `git worktree remove` for TCF-020, 021, 030, 031, 032, 034, 035, 036, 044, 045, run in the background. It finished at 21:26:47 (line 20870). The UserPromptSubmit hook for that notification is the first failure (line 20873). |
| T1b | 12-01T05:17:28 to 14:09:03 | 127 to no command hook | Nothing in the transcript: an idle gap of 8 h 43 min. |
| T1c | 12-01T18:36:39 to 18:48:05 | no command hook to 127 | Line 23074, 18:35:15: `mcp__ccd_directory__change_directory` to the new TCF-022 worktree. The move took effect when the turn ended at 18:36:39 (line 23142). The next hook, at 18:48:05, failed. |
| T2 | 12-03T03:39:56 to 03:40:03 | 127 to ok | Line 28922, 03:39:56: `git worktree add ../trump-crime-family-TCF-035`. Line 28934, 03:40:02: `mcp__ccd_directory__request_directory` for TCF-035. The Bash call at 03:40:03 has no failure. |
| T3 | 12-04T14:07:35 to 14:09:38 | ok to 127 | Line 36805, 14:07:35: `git worktree remove` for TCF-023, 030, 031, 035, 045, 047, 048, 049, 050, 051, 052. It returned at 14:09:35. The next Bash call, at 14:09:38 (line 36820), failed. Nothing else happened in between. |
| End | 12-04T20:26:32 to 20:49:33 | 127 to ok | The session came back on client 2.1.335 (line 38364). No tree changed. |

T3 is the cleanest: the hooks ran for 83 turn ends in TCF-022, one command
removed eleven other worktrees, and the next hook in TCF-022 failed. TCF-022
itself was not touched; its reflog shows only commits from 12-01T18:35:06Z on.

**Which folder.** One folder fits T1, T2 and T3 if a single folder is
assumed: TCF-035. It is in both removed sets, and it was put back at T2. Each
other candidate fails a test: TCF-045 came back only at 12-03T07:19, after
18 clean turn ends; TCF-030 and TCF-031 came back at 12-02T23:34 and
12-03T00:01, while failures went on until 03:18; the rest of the T1 set is
not in the T3 set.

A second reading fits equally well: the folder was the one the session was
in before its latest move (TCF-035 after the move to TCF-046; the emptied
TCF-046 folder after the move to TCF-022; TCF-045 at T3). The transcript
cannot tell the two readings apart, because TCF-035 and TCF-045 were removed
by the same command at T3. **Which folder it was is therefore inferred, and
why the client held it is not known.**

**A third state: no command hook at all.** From 2026-12-01T14:09Z to
18:36:39Z the turn-end records list 2 hooks, both `callback`, where every
other period lists 3. At 18:35:00 the session said "This session's folder
isn't a repository any more" (line 23060). In that window the main file
holds 101 Bash, Write and Edit calls (lines 21953 to 23113) and the subagent
files 2, with no failure record and no success record. This is not an
exit-127 failure and none of the counts above include it. It is the same
defect one step further: the lock was off and nothing was written down.

**What ended it.** Not a change to any tree. The last failure is
12-04T20:26:32. The next activity is 20:49:33 on client 2.1.335, with the
restart records a new client process writes (`environment`,
`mcp_instructions_delta`, `skill_listing`). The same three records also
appear at 12-04T16:35:35 on 2.1.330, in TCF-022, in the middle of the
failures, and did not end them. So either that earlier one was not a real
restart, or 2.1.335 behaves differently. Not determined.

#### The leads

| # | Lead | What was tested | Evidence | Verdict |
|---|---|---|---|---|
| 1 | The hook file was not there | `git ls-tree` for the three hook scripts at every commit in the TCF-022 worktree's reflog, and at TCF-046's first and last commits (`53e0fd1`, `4357a5c`) | Present at 35 of 35 reflog commits and at both TCF-046 commits. The reflog holds only commits, from `728dd5f` at 12-01T18:35:06Z to `0e1e0b9`; no checkout of another branch. So the file was there **in the tree the session was in**. It was not there in the folder the command named: see lead 3. | `ruled out` for the session's own tree |
| 2 | The command was a different one | `.claude/settings.json` and `.claude/harness/VERSION` at the same commits | The same three commands at every commit, each `bash "$CLAUDE_PROJECT_DIR/.claude/hooks/<name>.sh"`. Release 151 at all 35 TCF-022 commits, release 130 at both TCF-046 commits. Failures happened on both releases. | `ruled out` |
| 3 | `$CLAUDE_PROJECT_DIR` did not name the tree | (a) Search for a recorded value. (b) The switches above. (c) The scratch reproduction below. | (a) No record holds the resolved value: the transcript has the variable only as literal text in the command. (b) Failures start at two `git worktree remove` commands that did not touch the session's tree, and stop at a `git worktree add`. (c) With the variable naming a removed worktree, the exact hook command exits 127; with the worktree back, 0. | `reproduced` (the shell half; see the limits under `Cause:`) |
| 4 | Line endings | `git ls-files --eol .claude/hooks scripts` in TCF-022; `.gitattributes` at `728dd5f`, `0e1e0b9`, `4357a5c`; the scratch copy's hooks rewritten with CRLF | All 29 files `i/lf w/lf`. `*.sh text eol=lf` at all three commits, although `core.autocrlf` is `true`. With CRLF forced on all five hook scripts in the scratch copy, this machine's bash still exits 0. | `ruled out` |
| 5 | `bash` was not found, or was a different one | `command -v bash`, `where bash`; the switches above | `where bash` lists Git's `C:\Program Files\Git\usr\bin\bash.exe` first and `…\WindowsApps\bash.exe` second. The session's hooks ran and failed in alternation for five days in step with worktree commands, which a missing `bash` does not explain. Which `bash` the client's hook process resolved cannot be read from any record, and the WindowsApps one was not run; that part was not tested. | `ruled out` (by the pattern) |
| 6 | Something at 2026-11-29T21:26Z | The transcript from line 20840 to 20885 | The `git worktree remove` of ten worktrees at 21:24:34, finishing at 21:26:47. The client had been on 2.1.330 since 11-25, with hooks running (28 recorded successes in TCF-021 from 11-26). No refresh, no merge, no update. | `reproduced` (it is lead 3's condition) |
| 7 | What ended it | The transcript from line 38340 to 38400; `e30f336f`, `1f0572d5`, `56596063` | The session came back on 2.1.335 at 12-04T20:49:33 and its hooks ran. The three later sessions in TCF-022, all on 2.1.335, have 52, 20 and 13 turn ends with the command hook running and no exit-127 result. No tree changed between the last failure and the first success. | `could not be tested`: a restart and a client update happened together, and neither can be replayed |

#### The reproduction (lead 3)

A scratch clone of TCF-022 at `0e1e0b9`, with two worktrees of its own. The
real repository was only read: its `git worktree list` was the same two
entries before and after.

```bash
S="C:/Users/ryanc/AppData/Local/Temp/claude/s/848713530168/scratchpad/h161/repro"
git clone -q --no-hardlinks D:/trump-crime-family-TCF-022 "$S/main"
git -C "$S/main" worktree add -q --detach "$S/wt-022" 0e1e0b9
git -C "$S/main" worktree add -q --detach "$S/wt-035" 0e1e0b9
cd "$S/wt-022"
IN='{"session_id":"h161-repro","cwd":"'"$S/wt-022"'","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"echo hi"}}'
run() { printf '%s' "$IN" | CLAUDE_PROJECT_DIR="$1" bash -c 'bash "$CLAUDE_PROJECT_DIR/.claude/hooks/phase-guard.sh"'; echo "exit=$?"; }
```

Every run below is from the working directory `wt-022`, which is never
touched. Only the folder `CLAUDE_PROJECT_DIR` names changes.

```
--- 1. control: CLAUDE_PROJECT_DIR = this tree (wt-022)
exit=0
--- 2. control: CLAUDE_PROJECT_DIR = the other worktree (wt-035), which exists
exit=0
--- 3. put the condition back: git worktree remove wt-035
remove exit=0
C:/Users/ryanc/AppData/Local/Temp/claude/s/848713530168/scratchpad/h161/repro/wt-022      <- `ls -d "$S"/wt-*`: wt-035 is gone
bash: C:/Users/ryanc/AppData/Local/Temp/claude/s/848713530168/scratchpad/h161/repro/wt-035/.claude/hooks/phase-guard.sh: No such file or directory
exit=127
--- 4. variant: the folder is left behind without its files
bash: C:/Users/ryanc/AppData/Local/Temp/claude/s/848713530168/scratchpad/h161/repro/wt-035/.claude/hooks/phase-guard.sh: No such file or directory
exit=127
--- 5. take the condition away: git worktree add wt-035 again
exit=0
--- 6. variant: CLAUDE_PROJECT_DIR empty
bash: /.claude/hooks/phase-guard.sh: No such file or directory
exit=127
```

Step 4 matters because of what the session saw at T3: after the removal,
`ls -d /d/trump-crime-family*` still listed the eleven folders (line 36822).
On this machine `git worktree remove` can leave the folder behind, emptied.

**The limits of the `Cause:` line below, which a story citing it must keep.**

- **Reproduced:** that the hook command exits 127 under this condition and 0
  without it, from an untouched working tree.
- **Inferred, not observed:** that the client's variable held such a folder.
  No record holds its value. The inference rests on T1, T2 and T3. Step 6
  shows an empty variable gives the same 127; an empty variable does not
  explain why failures tracked worktree commands, so it is the weaker reading,
  but it is not excluded.
- **Not known:** which folder (TCF-035 by elimination, or the folder before
  the last move), why the desktop client kept it after the session moved,
  and whether 2.1.335 still does.
- **It follows, and was not observed:** when the hooks did run between
  2026-12-03 and 12-04 in TCF-022, the script that ran was another
  worktree's copy.

Cause: `$CLAUDE_PROJECT_DIR` named a worktree other than the one the session was working in, and that worktree had been removed, so `bash "$CLAUDE_PROJECT_DIR/.claude/hooks/<name>.sh"` could not find the script and exited 127.

### 3. What the client does when a hook fails (AC-3)

**Client:** 2.1.335, entrypoint `claude-desktop`, session
`d2d46eaa-c28a-499d-8ccb-0c8c88165ea2`, 2026-12-08. The user agreed to the
temporary hook entry before it was added.

**C-3 amended, in place, with this reason.** The probe hooks carry no `if`
key. Instead, each command filters on its own marker from the hook input on
stdin. The `if` key was taken from the schema and never observed working. An
unrecognised key could have made a failing hook fire on every Bash call, and
a blocking one would then have refused all of them, including the command to
remove it. "Cannot start" is simulated as a command that bash cannot find,
which gives exit 127. That is the same failure as the 1,941 records: a
`bash` that could not run its target.

The entry, in `D:/agentic-dev-harness/.claude/settings.local.json`. The file
did not exist before; it was created for the probes and deleted after them.

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "bash -c 'if grep -q hk2-probe-a; then __hk2_no_such_command; fi'" },
          { "type": "command", "command": "bash -c 'if grep -q hk2-probe-b; then sleep 5; fi'", "timeout": 1 },
          { "type": "command", "command": "bash -c 'if grep -q hk2-probe-c; then exit 1; fi'" },
          { "type": "command", "command": "bash -c 'if grep -q hk2-probe-d; then __hk2_no_such_command; fi'", "onFailure": "block" },
          { "type": "command", "command": "bash -c 'if grep -q hk2-probe-e; then sleep 5; fi'", "timeout": 1, "onFailure": "block" },
          { "type": "command", "command": "bash -c 'if grep -q hk2-probe-f; then exit 1; fi'", "onFailure": "block" },
          { "type": "command", "command": "bash -c 'in=$(cat); case \"$in\" in *hk2-probe-g*) printf \"%s\" \"$in\" > <scratchpad>/h161/probe-g-stdin.json;; esac; exit 0'" }
        ]
      }
    ]
  }
}
```

The removal, as run:

```
$ rm .claude/settings.local.json; ls .claude/settings.local.json
ls: cannot access '.claude/settings.local.json': No such file or directory
```

The client re-read the file mid-session: every probe hook fired on the first
call after the file was written. Each probe was one Bash tool call,
`echo hk2-probe-<x> ran`.

| Event | Failure | `onFailure` | Action went ahead? | What the model was shown | Transcript record type |
|---|---|---|---|---|---|
| PreToolUse | cannot start (exit 127) | absent | **yes**: `hk2-probe-a ran` | the command's output only | `hook_non_blocking_error`, stderr `Failed with non-blocking status code: exit 127, a shell's code for a program it could not run; the hook's stderr is left out`, `exitCode` 1 |
| PreToolUse | cannot start (exit 127) | `block` | **no** | `PreToolUse:Bash hook error: [command hook 5]: failed; blocking because onFailure is "block"` / `exit 127, a shell's code for a program it could not run; the hook's stderr is left out` | the tool error |
| PreToolUse | times out (1 s) | absent | **yes**: `hk2-probe-b ran` | the command's output only | `hook_cancelled`, `"timedOut":true`, `"timeoutMs":1000`, `durationMs` 1666 |
| PreToolUse | times out (1 s) | `block` | **no** | `PreToolUse:Bash hook error: [command hook 6]: timed out; blocking because onFailure is "block"` | the tool error |
| PreToolUse | exits 1 | absent | **yes**: `hk2-probe-c ran` | the command's output only | `hook_non_blocking_error`, `exitCode` 1, `No stderr output` |
| PreToolUse | exits 1 | `block` | **no** | `PreToolUse:Bash hook error: [command hook 7]: failed; blocking because onFailure is "block"` / `No stderr output` | the tool error |
| UserPromptSubmit | any | absent, `block` | not probed | | Probing needs the user to type a marker prompt into a session carrying a failing prompt hook. HARNESS-162 plans no fail-closed prompt hook, so nothing waits on it. |
| Stop | any | absent, `block` | not probed | | from the schema, not observed: `onFailure` is ignored on Stop. HARNESS-162 plans nothing for Stop. |

**Control.** Each `block` row has its `absent` twin in the same session. The
twins' transcript records show those hooks really failed and the call ran
anyway, so each block came from the setting, not from a hook that never
fired. The `[command hook N]` numbering counts the session's other
PreToolUse command hooks first.

**Already in the transcripts, on older clients. Not the probe, and not a
substitute for it.** All with `onFailure` absent:

| Event | Failure | Client | Action went ahead? | Record type | Where |
|---|---|---|---|---|---|
| PreToolUse | script not found, exit 127 | 2.1.330 | Yes. The call at line 20877 has its failure at 20878 and its normal result at 20879. | `hook_non_blocking_error` | 1,699 results, section 1 |
| UserPromptSubmit | exit 127 | 2.1.330 | Yes. The turn ran (line 20873 onward). | `hook_non_blocking_error` | 122 results |
| Stop | exit 127 | 2.1.330 | Yes. The turn ended. | `hook_non_blocking_error`, and `hookErrors` in `stop_hook_summary` | 120 results |
| PreToolUse | timed out | 2.1.330, 2.1.335 | Yes, 118 of 118. | `hook_cancelled` with `"timedOut":true` | section 5 |

What the model was shown in those cases was not determined.

### 4. What a script can know about its session (AC-4)

The command, from a Bash tool call:

```bash
printf '%s\n' "${CLAUDECODE:-unset}" "${CLAUDE_PROJECT_DIR:-unset}" "${CLAUDE_CODE_SESSION_ID:-unset}"
```

| Where | `CLAUDECODE` | `CLAUDE_PROJECT_DIR` | `CLAUDE_CODE_SESSION_ID` | Equals the hook input's `session_id`? |
|---|---|---|---|---|
| Main session, desktop client 2.1.335 (run by the orchestrator) | `1` | unset | `d2d46eaa-c28a-499d-8ccb-0c8c88165ea2` | **yes**. Probe G captured the hook input for the same call: `"session_id":"d2d46eaa-c28a-499d-8ccb-0c8c88165ea2"`, `"cwd":"D:\\agentic-dev-harness"`, `"hook_event_name":"PreToolUse"`. The Bash call printed the same id. |
| Subagent (`lead-po` dispatch), desktop client, 2026-12-08 | `1` | unset | `d2d46eaa-c28a-499d-8ccb-0c8c88165ea2` | the same value as the main session, so yes by transitivity. No probe hook captured a subagent's own call. |

The subagent's output, as printed:

```
1
unset
d2d46eaa-c28a-499d-8ccb-0c8c88165ea2
```

- The subagent's value is the main session's value. A script cannot tell the
  two apart with this variable.
- `CLAUDE_PROJECT_DIR` is not in the Bash tool's environment in either. It
  exists only where the client expands a hook command.
- The hook input's `session_id` and `cwd` for the main-session call are in
  the table above. The hook input also carries `transcript_path`, which
  names the session's transcript file.

### 5. The timeouts (AC-5)

**Rule (Contract C-5).** A timed-out hook is an attachment of type
`hook_cancelled` with `"timedOut":true`. For each one on PreToolUse with a
timestamp on or after 2026-11-30, find the `tool_result` for its `toolUseID`
in the same file.

This is a census, not a sample: every such record under
`C:/Users/ryanc/.claude/projects/` (293 files hold a `hook_cancelled` of any
date).

```bash
R="C:/Users/ryanc/.claude/projects"
grep -rl --include='*.jsonl' '"attachment":{"type":"hook_cancelled"' "$R" > hc-files.txt
: > c5.tsv; while IFS= read -r f; do awk -f c5.awk "$f" >> c5.tsv; done < hc-files.txt
cut -f8,9,10 c5.tsv | sort | uniq -c        # result, results on the line, mentions a hook
cut -f1,8 c5.tsv | sort | uniq -c           # by project
```

`c5.awk`, in full:

```awk
function fld(s,k,   re,x){ re="\"" k "\":\"[^\"]*\""; if (match(s,re)) { x=substr(s,RSTART,RLENGTH); sub("^\"" k "\":\"","",x); sub("\"$","",x); return x } return "-" }
function num(s,k,   re,x){ re="\"" k "\":[0-9]+"; if (match(s,re)) { x=substr(s,RSTART,RLENGTH); sub(".*:","",x); return x } return "-" }
FNR==1 { fn=FILENAME; pr=fn; sub(/.*\/projects\//,"",pr); sub(/\/.*/,"",pr); sub(/.*\//,"",fn) }
index($0,"\"attachment\":{\"type\":\"hook_cancelled\"") && index($0,"\"timedOut\":true") && index($0,"\"hookEvent\":\"PreToolUse\"") {
  ts=fld($0,"timestamp"); if (substr(ts,1,10) < "2026-11-30") next
  id=fld($0,"toolUseID"); n++; ids[n]=id; meta[id]=pr "\t" fn "\t" substr(ts,1,19) "\t" fld($0,"hookName") "\t" num($0,"durationMs") "\t" num($0,"timeoutMs") "\t" id; next }
# a transcript line of type user that carries tool results and a top-level timestamp
index($0,"\"type\":\"tool_result\"") && index($0,"\"type\":\"user\"") && index($0,"\"timestamp\":") {
  s=$0; k=0; while (match(s,/"tool_use_id":"[^"]*"/)) { k++; id=substr(s,RSTART+15,RLENGTH-16); s=substr(s,RSTART+RLENGTH)
    if (!(id in res)) { e=index($0,"\"is_error\":true")?"is_error":"normal"; c=$0; i=index(c,"\"type\":\"tool_result\",\"content\":"); c=(i?substr(c,i+32,70):"?"); gsub(/\t/," ",c)
      hk=(index($0,"hook") && index($0,"PreToolUse"))?"mentions-hook":"-"; res[id]=e "\t" k "\t" hk "\t" c } } }
END { for(i=1;i<=n;i++){ id=ids[i]; print meta[id] "\t" ((id in res)?res[id]:"none\t0\t-\t") } }
```

**Result. 118 of 118 timed-out PreToolUse calls were followed by a normal
tool result.** Each of the 118 has a distinct `toolUseID`; each result line
carries one result, no `"is_error":true`, and no mention of a hook.

| Project | Timed-out PreToolUse calls | Followed by a normal result |
|---|---|---|
| `D--clean-calendar` | 74 | 74 |
| `D--agentic-dev-harness` | 34 | 34 |
| `D--trump-crime-family-TCF-022` | 10 | 10 |

- 117 are `PreToolUse:Bash` and 1 is `PreToolUse:Edit`. All have
  `timeoutMs` 15000. 33 are in main session files and 85 in subagent files.
- By day: 11-30: 1; 12-01: 53; 12-02: 36; 12-03: 3; 12-04: 9; 12-05: 16.
- Read by hand: nine results, three per project. Each is the command's own
  output (a process listing, a background-task notice, test output, a
  `mutate.sh` report, story text).
- In the same window 5 UserPromptSubmit and 4 Stop hooks also timed out.
  They were not followed up.

**What the evidence cannot show.** The time a timed-out guard would have
needed is not in the evidence. Each record's `durationMs` is the time until
the client had given up on the hook and cancelled it, not the time the hook
would have taken. Contract C-5 expected every duration to equal the timeout.
Measured, they do not: they run from 15,075 ms to 150,629 ms, with a median
of 19,708 ms and two above 60 s. All that says is that cancelling took
between 0.1 and 136 seconds beyond the 15. It is a floor on the guard's run
time and nothing more. No timeout value is recommended, because none of
these numbers supports one.

## What would have to be true for this to be wrong

- The client writes a `hook_non_blocking_error` record for every hook that
  exits 127. If it drops some, the counts are low.
- A hook that succeeds and prints nothing leaves no record of its own. The
  on-and-off pattern therefore rests on `stop_hook_summary` records and on
  the absence of failure records, not on recorded successes.
- `hookCount` minus the `callback` entries is the number of command hooks.
  If the client can list a command hook under another label, the "no command
  hook" window is wrong.
- The transcript's Bash commands are everything that added or removed a
  worktree. A removal by the user, by another session or by the file
  manager would not be in it. TCF-046 was emptied between 12-01T05:17 and
  14:00 by something the transcript does not show.
- The hook process sees the `bash` this investigation's shell sees. If the
  client resolved a different one, lead 5's verdict is weaker.
- For the timeouts: a `tool_result` with no `is_error` whose text is the
  command's output means the command ran. A client that ran nothing and
  still wrote such a result would break that.

## What was not checked

- **The probes cover only some cases.**
  - The UserPromptSubmit and Stop rows were not probed.
  - The probes ran on the desktop client only; the CLI was not probed.
  - Whether a failing hook with `onFailure: block` refuses a Write or Edit
    the way it refuses Bash was not probed. Only Bash was probed.
  - No subagent's own hook input was captured.
- **The value `CLAUDE_PROJECT_DIR` actually held.** No record has it. The
  cause is a reproduction of the shell's half plus an inference from timing.
- **Why the client held another folder, and whether 2.1.335 still does.**
  Replaying it needs a desktop session that moves between worktrees and then
  removes one, which is a change to the user's setup.
- **The desktop app's own session storage.** Not read. It may hold the
  folder the app starts the session in.
- **The two guarded calls inside the failing window with no exit-127
  record** (main file, lines 23537 and 23953). The second has a timed-out
  hook of 140,204 ms. The first was not explained.
- **What the model was shown** when a hook exited 127.
- **Subagent files during the "no command hook" window**, beyond a count of
  2 guarded calls by the same rule as the main file.
- **Sessions of other projects** for the same exit-127 pattern. Out of
  scope; only the timeout census crossed projects.
- **The 5 UserPromptSubmit and 4 Stop timeouts.**

## Spike code

It is in
`C:/Users/ryanc/AppData/Local/Temp/claude/s/848713530168/scratchpad/h161/`
(`extract.sh`, `stops.awk`, `runs.awk`, `timeline.awk`, `show.awk`,
`c5.awk`, their `.tsv` outputs, and the scratch clone `repro/`). It is
**unreviewed, not production code, and the folder can be cleared at any
time**; that is why the three scripts the numbers depend on are pasted above.

- A later story may take the counting rule, the `hookCount`-minus-callbacks
  rule and the shape of the reproduction.
- It must re-derive every number, and it must not reuse the awk as a
  parser: it reads JSON with regular expressions, takes the last `cwd` and
  `timestamp` on a line as the record's own, and was checked only against
  these transcripts.
- Known wrong and left: `runs.awk` calls a guarded call "ran" when it has no
  exit-127 record, which also covers a timed-out guard and a hook that was
  never configured.

## Stories filed

None new.

- HARNESS-162 and HARNESS-163, already cut, are both confirmed: see
  `## Decided`.
- Not cut: a check that the folder a hook was started from is the tree the
  session is working in. It comes from Evidence 2 (the hooks that did run on
  2026-12-03 and 12-04 were, by inference, another worktree's copy).
