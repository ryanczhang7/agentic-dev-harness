# Stop-hook blocks since 2026-11-30: owed or unowed

Spike HARNESS-159. The Stop hook (`.claude/hooks/gate-reminder.sh`) blocked
190 stops in GREEN and GATES between 2026-11-30 and 2026-12-08. This
document counts them, says for each whether the gate run it demanded was
still owed, and decides whether the hook may say rather than block in any
of them (runtime audit round 2, decided item 11; evidence CY2-2, HK2-6).

**State of this document:** written 2026-12-08 by one `lead-po` dispatch,
planned on `fable`, resolved `claude-fable-5-2` (every assistant record in
the dispatch's own transcript names that model; no override was stated in
its brief). Nothing here was reviewed by a second reader. The spike's
scripts were not committed and are not tested.

## Scope

- **Read:** every main-session transcript under
  `C:/Users/ryanc/.claude/projects/` (38 project folders, 87 session
  files), the subagent transcripts and `.meta.json` files beside the six
  sessions that hold a block, and, read-only, the git history and story
  files of the five repositories those sessions worked in.
- **Window:** block rows timestamped from 2026-11-30T00:00:00Z up to
  2026-12-08T16:00:00Z. The end is fixed because blocks kept arriving
  while the spike ran (three more by 16:34Z, in the fantasy-world-builder
  session); they are not in any count here. All times are UTC.
- **Harness commit:** `acb53e9`, release 165.
- **Tools:** bash, awk, grep, coreutils. No python. JSON was read with
  anchored regular expressions, not a parser.
- **Left out:** no hook setting was changed and no real Stop-hook input
  was captured. Nothing was run to reproduce a block. The lock files
  (`run.lock`, `run.queued`) as they stood at each stop are gone; what is
  said about them is inferred from the transcripts.

## Decided

**(B). One shape is unowed and has a signal the hook can read.**

**The shape.** The story is in GREEN; the hook's text is "The last gate
run for story <ID> happened before the story entered GREEN"; a
`feature-developer` subagent that this session launched in the background
after the story entered GREEN has not finished and is still writing.
This is shape A below, where the developer has not yet called a gate
run. Shape C (4 rows) is the same state a little later, after the
developer has called its run; the hook cannot tell the two apart except
by `run.lock`, and need not, since both are unowed.

**The signal.** In the directory `<transcript_path minus .jsonl>/subagents/`
there is a pair `agent-<id>.meta.json` / `agent-<id>.jsonl` where all of
these hold:

1. the `.meta.json` says `"agentType":"feature-developer"`;
2. the `.meta.json` does not hold `"finished":true`;
3. the `.jsonl` was last modified no more than 60 seconds ago;
4. the `.jsonl`'s first record is timestamped after the story entered
   GREEN.

**The numbers.** 49 blocks had shape A. Conditions 1 to 3 held in 47 of
them and failed in 2 (the developer had written nothing for over two
hours; those two keep blocking). Condition 4 held in all 49. The signal
was present in 0 of the 18 owed blocks, and no block was undetermined.
Saying rather than blocking would have removed 47 of the 190 blocks in
the window, and 7 of the 15 that happened on a harness of release 152 or
later. Shape C's 4 rows have conditions 1 to 3 as well (condition 4 was
not checked for them); they are all from hooks older than release 136
and would be said too, which makes at most 51.

**Not named, and why.**

- **GATES with a developer running** (shapes B, E and G below, 100 rows)
  passes the same test by the letter: the signal is in 99 of 100 and in
  no owed row. It is not named, for three reasons the user can overrule.
  The audit item proposed GREEN only. None of the 34 rows with no run yet
  called (shape B) happened on release 152 or later, where GREEN closes
  with the full run and the hook already lets a standing full run
  through. And in the other 66 a gate run had already been called, which
  the hook reads from `run.lock` today; they are the seconds before the
  lock is written: 12 rows in nine days on the hooks that read it. This
  was put to the user, who decided on 2026-12-08: GREEN only. GATES stays as it is.
- **A gate run the main session itself started in the background** (shapes
  D and F, 19 rows) has no candidate signal: the block came 0 to 5 seconds
  after the call on every hook that reads `run.lock`, before the lock
  existed. A queued run does not help, because a queued run already holds
  its tree's `run.lock`.
- **Every owed shape** blocks as today. They are listed under "The owed
  rows" below.

## Evidence

Not settled. A story that depends on a number here re-runs the command
first. The transcripts keep growing, and the scripts that produced these
numbers live outside the repository (see "Spike code").

### The counting rule

Contract C-1, as amended by this spike (the amendment and its reasons are
in HARNESS-159's Contract and `## Notes`):

- **Files:** `C:/Users/ryanc/.claude/projects/<project>/<session>.jsonl`.
  Not the `subagents/` directories, and not the `agent-*.jsonl` files that
  two `ssh-*` folders hold beside the session file (those folders are
  mirrors of sessions run on another machine and have no `subagents/`
  directory).
- **A block** is a line that starts `{"parentUuid"`, holds
  `"type":"user","message":{"role":"user","content":"Stop hook feedback:`
  and one of the hook's three block texts. `api-request-blob` lines repeat
  the text and are not counted.
- **Dropped from C-1 as planned:** the requirement that `"rowSource"` be
  `"hook"`. Only client 2.1.335 writes that field: 79 of the 190 rows
  have it, and the 111 rows written by client 2.1.330 do not. With the
  requirement the count would have been 79.
- **Time:** the line's own `timestamp`.

Each row was checked against a record the rule does not read. A block
also leaves an attachment line,
`"attachment":{"type":"hook_blocking_error","hookName":"Stop"`, and a
`stop_hook_summary` line with a non-empty `hookErrors`. In all six
sessions the rule's count equals the count of blocking-error attachments:
71, 17, 7, 5, 67, 23.

### Per-project counts

| Project folder | Repository | Sessions | Blocks | GREEN | GATES |
|---|---|---|---|---|---|
| `D--agentic-dev-harness` | this harness | `2cc4fec6` | 7 | 3 | 4 |
| `D--clean-calendar` | clean-calendar | `94e26ef2` (71), `e902d1c0` (17) | 88 | 36 | 52 |
| `D--trump-crime-family-TCF-022` | trump-crime-family (worktrees TCF-035, TCF-045) | `81111dbb` | 5 | 2 | 3 |
| `ssh-16d2d80b-55f9-45eb-b350-8504fc9f8ab3` | manga-translator, on another machine | `16d2d80b` | 67 | 27 | 40 |
| `ssh-744a5d77-2078-452a-baa7-92ca48a55c43` | fantasy-world-builder, on another machine | `744a5d77` | 23 | 12 | 11 |
| **Total** | | 6 | **190** | **80** | **110** |

By text: "happened before the story entered GREEN" 80; "happened before
the story entered GATES" 107; "was a partial one" 3 (all GATES); "has not
been run ... at all" 0. That last text does not appear in any of the
1,107 block rows on this machine, 917 of which are from before the window.

**Against the audit's two numbers.**

- **HK2-6 said 97.** As of 2026-12-08T14:10Z the rule gives 187. The three
  folders whose names begin `D--` hold 97 of them (clean-calendar 85,
  harness 7, TCF 5): exactly the audit's number. The audit's count left
  out the two `ssh-*` folders, which hold the other 90.
- **CY2-2 said 108.** The rule gives 108 from 2026-12-04T00:00Z to that
  same moment, across all five folders (48 GREEN, 60 GATES): exactly the
  audit's number, over a shorter window.
- Three later rows (clean-calendar, 12-08 at 14:10:55, 15:07:31 and
  15:47:55) make 190.

So the two numbers do not disagree with each other or with this count;
they answer different questions. Neither is the number of blocks since
11-30 on this machine. That is 190.

**The hand-checked session.** Session
`e902d1c0-e624-40e3-baa1-5afcab7f587d` (`D--clean-calendar`). The rule
gives **17**. By hand: **17** - the session has 17 Stop
`hook_blocking_error` attachments and 17 `stop_hook_summary` lines with
errors, and each of the 17 was read in its context. A plain `grep -c` for
the block text gives 24: the 17 and 7 `api-request-blob` copies.

### The classification rule

Contract C-2, as amended by this spike. C-2 as planned said an owed block
is one where the run "was started in or after the forced turn, by the
forced turn". The transcripts show two more cases, so the test was put on
the other side:

- **Unowed:** at the block, something this session had already started
  was in flight - a background subagent launched before the block and not
  finished, or a gate run the main session had already called - and that
  same thing later completed a qualifying gate run before the story's
  next `phase.sh set`. Qualifying means a full `gates.sh` in GATES, and
  any `gates.sh` run in GREEN (GREEN's text asks for `--fast`).
  - **U1:** the gate run had not yet been called at the block.
  - **U2:** it had.
- **Owed:** nothing in flight did that.
  - **O1:** the forced turn ran the gates itself, or dispatched the agent
    that did.
  - **O2:** the forced turn did neither; a later turn did.
- **Undetermined:** the transcript does not show which. Counted as owed.

For each row the evidence is: the subagents and background commands
launched before the block and not yet returned (from the launch result
and from the "finished" notification or the hand-back record), the forced
turn's tool calls and text, the first qualifying run after the block with
who made it and when, and the `run:` line the story's committed
`## Gate results` carries.

**Result: 172 unowed, 18 owed, 0 undetermined.**

| Project | Unowed | Owed |
|---|---|---|
| harness | 4 | 3 |
| clean-calendar | 80 | 8 |
| trump-crime-family | 5 | 0 |
| manga-translator | 61 | 6 |
| fantasy-world-builder | 22 | 1 |

| | U1 | U2 | O1 | O2 |
|---|---|---|---|---|
| GREEN, before-phase text | 49 | 22 | 9 | 0 |
| GATES, before-phase text | 34 | 65 | 2 | 6 |
| GATES, partial text | 0 | 2 | 1 | 0 |

In all 153 unowed rows where a subagent made the run, it was a
`feature-developer`. In the other 19 the main session had called the run
itself, in the background.

**What the forced turn did in the 172 unowed rows.** Wrote text and
stopped: 120. Ran process checks or a wait loop and stopped: 48. Ran the
gates: 3 (a redundant `--fast` each time, 1 to 3 seconds after launching
the developer that later made the full run: HARNESS-138 at 12-04
23:22:56, HARNESS-140 at 12-06 00:45:06, HARNESS-141 at 12-06 06:29:25).
Sent the developer a message: 1 (MT-175, 12-03 04:40:46).

**The story's record.** For GATES rows the first full run after the block
was matched to a committed `run:` line: found for 97 unowed and 9 owed
rows. Not found for 4 manga-translator rows (MT-176 twice, MT-177 twice)
in the clone read. `--fast` runs are never recorded, so GREEN rows have
no record to match.

### The owed rows

**The control row (AC-2).** Row 188: session `e902d1c0`,
2026-12-08T14:10:55.541Z, CAL-121, GATES, the "partial" text, harness
release 165. Nothing was in flight: the last subagent, `afa507bd`
("CAL-121 GATES: review finding 2"), had finished at 14:10:30. The forced
turn wrote "The source changed in this step, so the full gate run is owed
here too. Running it." and ran
`bash scripts/attest.sh -- bash scripts/gates.sh`, 14:10:58 to 14:13:34,
exit 0. The story's `## Gate results` carries `run: 2026-12-08T14:11:01Z`
at commit `ffa2f90`. The block demanded a run nobody had started, and the
forced turn made it.

All 18, by what the hook could see:

| Owed shape | Rows | Which |
|---|---|---|
| GREEN, before-phase text, no subagent in flight; the forced turn ran `--fast` | 9 | 8, 15, 29, 43, 77, 91, 145, 158, 185 |
| GATES, before-phase text, no subagent in flight, no run called; the forced turn dispatched the developer that ran the full gates | 2 | 14, 32 |
| GATES, before-phase text, nothing in flight; the forced turn ran nothing, and a later turn ran the full gates or dispatched the developer that did | 5 | 116, 127, 134, 135, 149 |
| GATES, before-phase text, only a partial run in flight | 1 | 19 |
| GATES, partial text, nothing in flight | 1 | 188 |

- Rows 116, 134 and 149 (HARNESS-138, -140, -141) stopped while a
  mutation was active; `gates.sh` refuses to run then. The main session
  ran the full gates later; the stories carry `run:` 00:25:54Z, 01:04:15Z
  and 06:55:10Z.
- Row 19 (MT-168, 2026-12-01T04:28:29Z): `gates.sh --gate integration`
  had been called 7 seconds earlier. A full run was still owed.
- Six of the 18 (rows 14, 15, 32, 43, 127, 135; session `94e26ef2`) had a
  subagent that had never finished, `a9b887cc`, silent since 2026-11-28.
  It matters for the signal: see below.

Not in HARNESS-160's remit, but seen: in 8 of the 9 GREEN owed rows the
orchestrator's own text says the code had not changed since the previous
run. That was not checked against a tree hash. In manga-translator the
`--fast` run the block forced took 42 to 57 minutes each time (rows 8,
29, 77, 145, 158).

### The full table

One row per block, in time order. Times are UTC, month-day of 2026.
`text`: `before` is "happened before the story entered <phase>",
`partial` is "was a partial one". `hook` is the harness release of the
story branch's own commits at the time, which is what decided which hook
ran; a consumer's `main` being refreshed does not reach a story branch
already cut. Agent ids and session ids are their first eight characters.

| # | time (UTC) | project | session | story | phase | text | hook | in flight at the stop | forced turn | first run that cleared it; record | class |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 11-30 00:13:49 | clean-calendar | `94e26ef2` | CAL-100 | GATES | before | 130 | `a6c6050b` feature-developer, launched 3s before, last record 3s before | `ps` check x1; wait loop x1 | agent `a6c6050b`, full, 11-30 00:13:53 to 11-30 00:16:27; story `run: 2026-11-30T00:13:55Z` | unowed U1 |
| 2 | 11-30 00:14:17 | clean-calendar | `94e26ef2` | CAL-100 | GATES | before | 130 | `a6c6050b` feature-developer, launched 31s before, last record 24s before; full run called 24s before by `a6c6050b` | wait loop x1 | agent `a6c6050b`, full, 11-30 00:13:53 to 11-30 00:16:27; story `run: 2026-11-30T00:13:55Z` | unowed U2 |
| 3 | 11-30 00:33:54 | clean-calendar | `94e26ef2` | CAL-100 | GREEN | before | 130 | `aaf3a93c` feature-developer, launched 3s before, last record 3s before | wait loop x1 | agent `aaf3a93c`, fast, 11-30 00:34:56 to 11-30 00:36:38; not recorded (`--fast`) | unowed U1 |
| 4 | 11-30 00:40:10 | clean-calendar | `94e26ef2` | CAL-100 | GATES | before | 130 | `ad917855` feature-developer, launched 3s before, last record 3s before | wait loop x1 | agent `ad917855`, full, 11-30 00:40:10 to 11-30 00:42:09; story `run: 2026-11-30T00:40:13Z` | unowed U1 |
| 5 | 11-30 07:30:46 | clean-calendar | `94e26ef2` | CAL-099 | GREEN | before | 130 | fast run called 5s before by the main session | text only | main session, fast, 11-30 07:30:41 to 11-30 07:33:02; not recorded (`--fast`) | unowed U2 |
| 6 | 11-30 07:33:37 | clean-calendar | `94e26ef2` | CAL-099 | GATES | before | 130 | `a9fd71fa` feature-developer, launched 4s before, last record 4s before | wait loop x1 | agent `a9fd71fa`, full, 11-30 07:33:39 to 11-30 07:35:58; story `run: 2026-11-30T07:33:41Z` | unowed U1 |
| 7 | 11-30 07:33:51 | clean-calendar | `94e26ef2` | CAL-099 | GATES | before | 130 | `a9fd71fa` feature-developer, launched 18s before, last record 12s before; full run called 12s before by `a9fd71fa` | text only | agent `a9fd71fa`, full, 11-30 07:33:39 to 11-30 07:35:58; story `run: 2026-11-30T07:33:41Z` | unowed U2 |
| 8 | 11-30 08:06:58 | ssh-16d2d80b | `16d2d80b` | MT-165 | GREEN | before | 130 | nothing | ran `gates.sh` (fast) | main session, fast, 11-30 08:07:04 to 11-30 08:49:11; not recorded (`--fast`) | owed O1 |
| 9 | 11-30 13:47:01 | ssh-16d2d80b | `16d2d80b` | MT-165 | GATES | before | 130 | `a9671244` feature-developer, launched 2s before, last record 2s before | text only | agent `a9671244`, full, 11-30 13:47:06 to 11-30 14:31:51; story `run: 2026-11-30T13:47:10Z` | unowed U1 |
| 10 | 11-30 13:47:16 | ssh-16d2d80b | `16d2d80b` | MT-165 | GATES | before | 130 | `a9671244` feature-developer, launched 17s before, last record 7s before; full run called 10s before by `a9671244` | text only | agent `a9671244`, full, 11-30 13:47:06 to 11-30 14:31:51; story `run: 2026-11-30T13:47:10Z` | unowed U2 |
| 11 | 11-30 16:25:18 | clean-calendar | `94e26ef2` | CAL-101 | GATES | before | 130 | `a39851c8` feature-developer, launched 4s before, last record 1s before; full run called 1s before by `a39851c8` | wait loop x1 | agent `a39851c8`, full, 11-30 16:25:17 to 11-30 16:28:51; story `run: 2026-11-30T16:25:25Z` | unowed U2 |
| 12 | 11-30 16:25:29 | clean-calendar | `94e26ef2` | CAL-101 | GATES | before | 130 | `a39851c8` feature-developer, launched 15s before, last record 8s before; full run called 12s before by `a39851c8` | `ps` check x1 | agent `a39851c8`, full, 11-30 16:25:17 to 11-30 16:28:51; story `run: 2026-11-30T16:25:25Z` | unowed U2 |
| 13 | 11-30 16:26:59 | clean-calendar | `94e26ef2` | CAL-101 | GATES | before | 130 | `a39851c8` feature-developer, launched 105s before, last record 98s before; full run called 102s before by `a39851c8` | dispatched an agent; wait loop x1; other tool x3 | agent `a39851c8`, full, 11-30 16:25:17 to 11-30 16:28:51; story `run: 2026-11-30T16:25:25Z` | unowed U2 |
| 14 | 11-30 22:02:06 | clean-calendar | `94e26ef2` | CAL-104 | GATES | before | 130 | nothing | dispatched an agent; wait loop x2; other tool x2 | agent `a76adfe1`, full, 11-30 22:03:18 to 11-30 22:06:28; story `run: 2026-11-30T22:03:28Z` | owed O1 |
| 15 | 11-30 23:03:51 | clean-calendar | `94e26ef2` | CAL-105 | GREEN | before | 130 | nothing | ran `gates.sh` (fast); other tool x1 | main session, fast, 11-30 23:03:54 to 11-30 23:06:09; not recorded (`--fast`) | owed O1 |
| 16 | 12-01 00:55:41 | ssh-16d2d80b | `16d2d80b` | MT-168 | GREEN | before | 130 | `aa642f07` feature-developer, launched 5s before, last record 3s before | text only | agent `aa642f07`, fast, 12-01 01:25:07 to 12-01 02:26:19; not recorded (`--fast`) | unowed U1 |
| 17 | 12-01 01:12:06 | ssh-16d2d80b | `16d2d80b` | MT-168 | GREEN | before | 130 | `aa642f07` feature-developer, launched 990s before, last record 8s before | text only | agent `aa642f07`, fast, 12-01 01:25:07 to 12-01 02:26:19; not recorded (`--fast`) | unowed U1 |
| 18 | 12-01 04:23:15 | clean-calendar | `94e26ef2` | CAL-106 | GREEN | before | 130 | `a6c50685` feature-developer, launched 2s before, last record 0s before | other tool x1 (ended by a user message) | agent `a6c50685`, fast, 12-01 04:30:43 to 12-01 04:38:23; not recorded (`--fast`) | unowed U1 |
| 19 | 12-01 04:28:29 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | before | 130 | partial run called 7s before by the main session | text only | agent `a3830702`, full, 12-01 04:35:50 to 12-01 05:32:38; story `run: 2026-12-01T04:36:05Z` | owed O2 |
| 20 | 12-01 04:34:29 | clean-calendar | `94e26ef2` | CAL-106 | GREEN | before | 130 | `a6c50685` feature-developer, launched 676s before, last record 22s before; fast run called 226s before by `a6c50685` | wait loop x1 | agent `a6c50685`, fast, 12-01 04:30:43 to 12-01 04:38:23; not recorded (`--fast`) | unowed U2 |
| 21 | 12-01 04:35:54 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | partial | 130 | `a3830702` feature-developer, launched 9s before, last record 3s before; full run called 4s before by `a3830702` | text only | agent `a3830702`, full, 12-01 04:35:50 to 12-01 05:32:38; story `run: 2026-12-01T04:36:05Z` | unowed U2 |
| 22 | 12-01 04:36:13 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | partial | 130 | `a3830702` feature-developer, launched 28s before, last record 9s before; full run called 23s before by `a3830702` | `ps` check x1 | agent `a3830702`, full, 12-01 04:35:50 to 12-01 05:32:38; story `run: 2026-12-01T04:36:05Z` | unowed U2 |
| 23 | 12-01 05:46:38 | ssh-16d2d80b | `16d2d80b` | MT-168 | GREEN | before | 130 | fast run called 14s before by the main session | text only | main session, fast, 12-01 05:46:24 to 12-01 06:38:00; not recorded (`--fast`) | unowed U2 |
| 24 | 12-01 06:38:34 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | before | 130 | `a1a4e318` feature-developer, launched 5s before, last record 2s before; full run called 3s before by `a1a4e318` | text only | agent `a1a4e318`, full, 12-01 06:38:31 to 12-01 07:37:21; story `run: 2026-12-01T06:52:26Z` | unowed U2 |
| 25 | 12-01 06:38:40 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | before | 130 | `a1a4e318` feature-developer, launched 11s before, last record 6s before; full run called 9s before by `a1a4e318` | `ps` check x2; wait loop x1 | agent `a1a4e318`, full, 12-01 06:38:31 to 12-01 07:37:21; story `run: 2026-12-01T06:52:26Z` | unowed U2 |
| 26 | 12-01 08:04:17 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | before | 130 | `a04c9dfb` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `a04c9dfb` | text only | agent `a04c9dfb`, full, 12-01 08:04:16 to 12-01 08:49:04; story `run: 2026-12-01T08:04:20Z` | unowed U2 |
| 27 | 12-01 08:04:25 | ssh-16d2d80b | `16d2d80b` | MT-168 | GATES | before | 130 | `a04c9dfb` feature-developer, launched 11s before, last record 3s before; full run called 9s before by `a04c9dfb` | `ps` check x1; wait loop x1; other tool x1 | agent `a04c9dfb`, full, 12-01 08:04:16 to 12-01 08:49:04; story `run: 2026-12-01T08:04:20Z` | unowed U2 |
| 28 | 12-01 13:53:46 | clean-calendar | `94e26ef2` | CAL-107 | GREEN | before | 130 | `a6ce323e` feature-developer, launched 3s before, last record 1s before | other tool x1 | agent `a6ce323e`, fast, 12-01 14:02:21 to 12-01 14:05:02; not recorded (`--fast`) | unowed U1 |
| 29 | 12-01 15:39:54 | ssh-16d2d80b | `16d2d80b` | MT-169 | GREEN | before | 130 | nothing | ran `gates.sh` (fast) | main session, fast, 12-01 15:39:59 to 12-01 16:23:03; not recorded (`--fast`) | owed O1 |
| 30 | 12-01 16:34:43 | ssh-16d2d80b | `16d2d80b` | MT-169 | GATES | before | 130 | `a1fe58c0` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `a1fe58c0` | text only | agent `a1fe58c0`, full, 12-01 16:34:42 to 12-01 17:21:40; story `run: 2026-12-01T16:34:46Z` | unowed U2 |
| 31 | 12-01 16:34:52 | ssh-16d2d80b | `16d2d80b` | MT-169 | GATES | before | 130 | `a1fe58c0` feature-developer, launched 12s before, last record 8s before; full run called 10s before by `a1fe58c0` | `ps` check x1 | agent `a1fe58c0`, full, 12-01 16:34:42 to 12-01 17:21:40; story `run: 2026-12-01T16:34:46Z` | unowed U2 |
| 32 | 12-01 17:08:37 | clean-calendar | `94e26ef2` | CAL-107 | GATES | before | 130 | nothing | dispatched an agent; wait loop x2; other tool x4 | agent `aa45797f`, full, 12-01 17:14:57 to 12-01 17:18:31; story `run: 2026-12-01T17:14:59Z` | owed O1 |
| 33 | 12-01 20:23:20 | ssh-16d2d80b | `16d2d80b` | MT-170 | GREEN | before | 130 | fast run called 4s before by the main session | text only | main session, fast, 12-01 20:23:16 to 12-01 21:14:49; not recorded (`--fast`) | unowed U2 |
| 34 | 12-01 21:16:07 | ssh-16d2d80b | `16d2d80b` | MT-170 | GATES | before | 130 | `ae38cc7e` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `ae38cc7e` | `ps` check x1 | agent `ae38cc7e`, full, 12-01 21:16:06 to 12-01 22:03:59; story `run: 2026-12-01T21:16:10Z` | unowed U2 |
| 35 | 12-01 21:16:17 | ssh-16d2d80b | `16d2d80b` | MT-170 | GATES | before | 130 | `ae38cc7e` feature-developer, launched 13s before, last record 7s before; full run called 11s before by `ae38cc7e` | text only | agent `ae38cc7e`, full, 12-01 21:16:06 to 12-01 22:03:59; story `run: 2026-12-01T21:16:10Z` | unowed U2 |
| 36 | 12-02 00:38:35 | ssh-16d2d80b | `16d2d80b` | MT-171 | GREEN | before | 130 | `a4d839ad` test-developer, launched 4763s before, last record 162s before; fast run called 3s before by the main session | text only | main session, fast, 12-02 00:38:32 to 12-02 01:21:48; not recorded (`--fast`) | unowed U2 |
| 37 | 12-02 01:30:03 | ssh-16d2d80b | `16d2d80b` | MT-171 | GATES | before | 130 | `a4d839ad` test-developer, unfinished, silent for 3250s; `a623a506` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `a623a506` | text only | agent `a623a506`, full, 12-02 01:30:02 to 12-02 02:16:12; story `run: 2026-12-02T01:30:06Z` | unowed U2 |
| 38 | 12-02 16:01:13 | ssh-16d2d80b | `16d2d80b` | MT-172 | GREEN | before | 130 | `a4d839ad` test-developer, unfinished, silent for 55520s; `a4b1dc30` test-developer, unfinished, silent for 27468s; fast run called 4s before by the main session | text only | main session, fast, 12-02 16:01:09 to 12-02 16:56:05; not recorded (`--fast`) | unowed U2 |
| 39 | 12-02 17:33:46 | ssh-16d2d80b | `16d2d80b` | MT-172 | GATES | before | 130 | `a4d839ad` test-developer, unfinished, silent for 61073s; `a4b1dc30` test-developer, unfinished, silent for 33021s; `aaf369d3` feature-developer, launched 3s before, last record 3s before | `ps` check x2 | agent `aaf369d3`, full, 12-02 17:36:52 to 12-02 18:50:23; story `run: 2026-12-02T17:36:56Z` | unowed U1 |
| 40 | 12-02 17:37:04 | ssh-16d2d80b | `16d2d80b` | MT-172 | GATES | before | 130 | `a4d839ad` test-developer, unfinished, silent for 61271s; `a4b1dc30` test-developer, unfinished, silent for 33219s; `aaf369d3` feature-developer, launched 201s before, last record 10s before; full run called 12s before by `aaf369d3` | text only | agent `aaf369d3`, full, 12-02 17:36:52 to 12-02 18:50:23; story `run: 2026-12-02T17:36:56Z` | unowed U2 |
| 41 | 12-02 19:18:48 | clean-calendar | `94e26ef2` | CAL-109 | GATES | before | 130 | `a2cac1e4` feature-developer, launched 2s before, last record 0s before; full run called 0s before by `a2cac1e4` | text only | agent `a2cac1e4`, full, 12-02 19:18:48 to 12-02 19:20:54; story `run: 2026-12-02T19:18:50Z` | unowed U2 |
| 42 | 12-02 19:18:53 | clean-calendar | `94e26ef2` | CAL-109 | GATES | before | 130 | `a2cac1e4` feature-developer, launched 7s before, last record 5s before; full run called 5s before by `a2cac1e4` | `ps` check x1 | agent `a2cac1e4`, full, 12-02 19:18:48 to 12-02 19:20:54; story `run: 2026-12-02T19:18:50Z` | unowed U2 |
| 43 | 12-02 19:58:44 | clean-calendar | `94e26ef2` | CAL-110 | GREEN | before | 130 | nothing | ran `gates.sh` (fast) | main session, fast, 12-02 19:58:48 to 12-02 20:00:53; not recorded (`--fast`) | owed O1 |
| 44 | 12-02 20:05:51 | clean-calendar | `94e26ef2` | CAL-110 | GATES | before | 130 | `ad709f62` feature-developer, launched 5s before, last record 1s before | text only | agent `ad709f62`, full, 12-02 20:55:16 to 12-02 20:57:52; story `run: 2026-12-02T20:55:22Z` | unowed U1 |
| 45 | 12-02 20:12:06 | clean-calendar | `94e26ef2` | CAL-110 | GATES | before | 130 | `ad709f62` feature-developer, launched 380s before, last record 6s before | `ps` check x1 | agent `ad709f62`, full, 12-02 20:55:16 to 12-02 20:57:52; story `run: 2026-12-02T20:55:22Z` | unowed U1 |
| 46 | 12-02 21:33:27 | ssh-16d2d80b | `16d2d80b` | MT-174 | GREEN | before | 130 | `a926dfaa` feature-developer, launched 4s before, last record 2s before | text only | agent `a926dfaa`, fast, 12-02 21:51:10 to 12-02 22:34:57; not recorded (`--fast`) | unowed U1 |
| 47 | 12-02 21:33:52 | ssh-16d2d80b | `16d2d80b` | MT-174 | GREEN | before | 130 | `a926dfaa` feature-developer, launched 29s before, last record 7s before | `ps` check x1 | agent `a926dfaa`, fast, 12-02 21:51:10 to 12-02 22:34:57; not recorded (`--fast`) | unowed U1 |
| 48 | 12-02 22:26:02 | clean-calendar | `94e26ef2` | CAL-110 | GREEN | before | 130 | fast run called 10s before by the main session | text only | main session, fast, 12-02 22:25:52 to 12-02 23:35:02; not recorded (`--fast`) | unowed U2 |
| 49 | 12-02 22:40:38 | ssh-16d2d80b | `16d2d80b` | MT-174 | GATES | before | 130 | `a3e487d3` feature-developer, launched 5s before, last record 2s before; full run called 2s before by `a3e487d3` | `ps` check x1 | agent `a3e487d3`, full, 12-02 22:40:36 to 12-02 23:44:47; story `run: 2026-12-02T22:40:40Z` | unowed U2 |
| 50 | 12-02 22:40:46 | ssh-16d2d80b | `16d2d80b` | MT-174 | GATES | before | 130 | `a3e487d3` feature-developer, launched 13s before, last record 6s before; full run called 10s before by `a3e487d3` | text only | agent `a3e487d3`, full, 12-02 22:40:36 to 12-02 23:44:47; story `run: 2026-12-02T22:40:40Z` | unowed U2 |
| 51 | 12-02 23:37:58 | clean-calendar | `94e26ef2` | CAL-110 | GATES | before | 130 | `a13ad8b1` feature-developer, launched 2s before, last record 2s before | text only | agent `a13ad8b1`, full, 12-02 23:38:03 to 12-02 23:41:16; story `run: 2026-12-02T23:38:09Z` | unowed U1 |
| 52 | 12-03 03:15:48 | clean-calendar | `94e26ef2` | CAL-111 | GREEN | before | 130 | fast run called 10s before by the main session | text only | main session, fast, 12-03 03:15:38 to 12-03 03:24:30; not recorded (`--fast`) | unowed U2 |
| 53 | 12-03 03:24:50 | clean-calendar | `94e26ef2` | CAL-111 | GATES | before | 130 | `ad48327b` feature-developer, launched 2s before, last record 2s before | text only | agent `ad48327b`, full, 12-03 03:24:50 to 12-03 03:26:55; story `run: 2026-12-03T03:24:53Z` | unowed U1 |
| 54 | 12-03 04:09:57 | tcf-TCF-022 | `81111dbb` | TCF-035 | GREEN | before | 151 | `a84ebb54` feature-developer, launched 7s before, last record 3s before | text only | agent `a84ebb54`, fast, 12-03 04:14:47 to 12-03 04:16:23; not recorded (`--fast`) | unowed U1 |
| 55 | 12-03 04:38:54 | ssh-16d2d80b | `16d2d80b` | MT-175 | GREEN | before | 130 | `a68f335b` feature-developer, launched 5s before, last record 2s before | text only | agent `a68f335b`, fast, 12-03 04:58:24 to 12-03 05:41:55; not recorded (`--fast`) | unowed U1 |
| 56 | 12-03 04:40:46 | ssh-16d2d80b | `16d2d80b` | MT-175 | GREEN | before | 130 | `a68f335b` feature-developer, launched 117s before, last record 9s before | messaged the agent; `ps` check x2 | agent `a68f335b`, fast, 12-03 04:58:24 to 12-03 05:41:55; not recorded (`--fast`) | unowed U1 |
| 57 | 12-03 04:40:58 | tcf-TCF-022 | `81111dbb` | TCF-035 | GATES | before | 151 | `aef40279` feature-developer, launched 5s before, last record 1s before; full run called 2s before by `aef40279` | text only | agent `aef40279`, full, 12-03 04:40:56 to 12-03 04:45:04; story `run: 2026-12-03T04:41:03Z` | unowed U2 |
| 58 | 12-03 04:41:12 | ssh-16d2d80b | `16d2d80b` | MT-175 | GREEN | before | 130 | `a68f335b` feature-developer, launched 143s before, last record 9s before | text only | agent `a68f335b`, fast, 12-03 04:58:24 to 12-03 05:41:55; not recorded (`--fast`) | unowed U1 |
| 59 | 12-03 04:56:04 | clean-calendar | `94e26ef2` | CAL-111 | GREEN | before | 130 | fast run called 6s before by the main session | text only | main session, fast, 12-03 04:55:58 to 12-03 04:58:02; not recorded (`--fast`) | unowed U2 |
| 60 | 12-03 04:58:27 | clean-calendar | `94e26ef2` | CAL-111 | GATES | before | 130 | `ad81d05d` feature-developer, launched 5s before, last record 1s before | text only | agent `ad81d05d`, full, 12-03 04:58:27 to 12-03 05:00:52; story `run: 2026-12-03T04:58:30Z` | unowed U1 |
| 61 | 12-03 05:11:11 | tcf-TCF-022 | `81111dbb` | TCF-035 | GATES | before | 151 | `a1ff1541` feature-developer, launched 5s before, last record 2s before | text only | agent `a1ff1541`, full, 12-03 05:12:43 to 12-03 05:16:34; story `run: 2026-12-03T05:12:47Z` | unowed U1 |
| 62 | 12-03 05:49:47 | ssh-16d2d80b | `16d2d80b` | MT-175 | GATES | before | 130 | `aeff5995` feature-developer, launched 6s before, last record 3s before | `ps` check x1 | agent `aeff5995`, full, 12-03 05:49:54 to 12-03 06:36:49; story `run: 2026-12-03T05:49:58Z` | unowed U1 |
| 63 | 12-03 05:50:05 | ssh-16d2d80b | `16d2d80b` | MT-175 | GATES | before | 130 | `aeff5995` feature-developer, launched 24s before, last record 10s before; full run called 11s before by `aeff5995` | text only | agent `aeff5995`, full, 12-03 05:49:54 to 12-03 06:36:49; story `run: 2026-12-03T05:49:58Z` | unowed U2 |
| 64 | 12-03 08:17:07 | tcf-TCF-022 | `81111dbb` | TCF-045 | GREEN | before | 151 | `a6e7da5e` feature-developer, launched 4s before, last record 1s before | text only | agent `a6e7da5e`, fast, 12-03 08:17:58 to 12-03 08:18:51; not recorded (`--fast`) | unowed U1 |
| 65 | 12-03 08:36:30 | tcf-TCF-022 | `81111dbb` | TCF-045 | GATES | before | 151 | `a4efddbe` feature-developer, launched 6s before, last record 0s before; full run called 3s before by `a4efddbe` | text only | agent `a4efddbe`, full, 12-03 08:36:27 to 12-03 09:14:13; story `run: 2026-12-03T09:11:45Z` | unowed U2 |
| 66 | 12-03 09:18:34 | clean-calendar | `94e26ef2` | CAL-112 | GATES | before | 130 | `a44eaab6` feature-developer, launched 3s before, last record 0s before | text only | agent `a44eaab6`, full, 12-03 09:18:35 to 12-03 09:20:41; story `run: 2026-12-03T09:18:38Z` | unowed U1 |
| 67 | 12-03 13:53:02 | ssh-16d2d80b | `16d2d80b` | MT-176 | GREEN | before | 130 | `aca5f31c` test-developer, unfinished, silent for 15037s; `aadcb7c7` feature-developer, launched 3s before, last record 1s before | text only | agent `aadcb7c7`, fast, 12-03 14:11:40 to 12-03 14:56:36; not recorded (`--fast`) | unowed U1 |
| 68 | 12-03 13:54:11 | ssh-16d2d80b | `16d2d80b` | MT-176 | GREEN | before | 130 | `aca5f31c` test-developer, unfinished, silent for 15106s; `aadcb7c7` feature-developer, launched 72s before, last record 6s before | `ps` check x1 | agent `aadcb7c7`, fast, 12-03 14:11:40 to 12-03 14:56:36; not recorded (`--fast`) | unowed U1 |
| 69 | 12-03 14:02:43 | clean-calendar | `94e26ef2` | CAL-113 | GATES | before | 130 | `a05402ca` feature-developer, launched 3s before, last record 1s before | text only | agent `a05402ca`, full, 12-03 14:02:45 to 12-03 14:04:53; story `run: 2026-12-03T14:02:47Z` | unowed U1 |
| 70 | 12-03 16:08:47 | ssh-16d2d80b | `16d2d80b` | MT-176 | GATES | before | 130 | `aecffad2` feature-developer, launched 3s before, last record 0s before | `ps` check x1 | agent `aecffad2`, full, 12-03 16:08:49 to 12-03 17:01:21; no matching `run:` found | unowed U1 |
| 71 | 12-03 16:09:01 | ssh-16d2d80b | `16d2d80b` | MT-176 | GATES | before | 130 | `aecffad2` feature-developer, launched 17s before, last record 8s before; full run called 12s before by `aecffad2` | `ps` check x1 | agent `aecffad2`, full, 12-03 16:08:49 to 12-03 17:01:21; no matching `run:` found | unowed U2 |
| 72 | 12-03 19:28:30 | clean-calendar | `94e26ef2` | CAL-114 | GREEN | before | 130 | `acf38786` test-developer, launched 4119s before, last record 35s before; `ae3470e0` feature-developer, launched 3s before, last record 0s before | text only | agent `ae3470e0`, fast, 12-03 19:28:48 to 12-03 19:30:34; not recorded (`--fast`) | unowed U1 |
| 73 | 12-03 19:28:48 | clean-calendar | `94e26ef2` | CAL-114 | GREEN | before | 130 | `ae3470e0` feature-developer, launched 21s before, last record 2s before | `ps` check x1 | agent `ae3470e0`, fast, 12-03 19:28:48 to 12-03 19:30:34; not recorded (`--fast`) | unowed U1 |
| 74 | 12-03 19:31:27 | clean-calendar | `94e26ef2` | CAL-114 | GATES | before | 130 | `a0835de7` feature-developer, launched 3s before, last record 1s before | text only | agent `a0835de7`, full, 12-03 19:31:29 to 12-03 19:33:33; story `run: 2026-12-03T19:31:31Z` | unowed U1 |
| 75 | 12-03 19:31:36 | clean-calendar | `94e26ef2` | CAL-114 | GATES | before | 130 | `a0835de7` feature-developer, launched 12s before, last record 4s before; full run called 7s before by `a0835de7` | `ps` check x1 | agent `a0835de7`, full, 12-03 19:31:29 to 12-03 19:33:33; story `run: 2026-12-03T19:31:31Z` | unowed U2 |
| 76 | 12-03 20:02:08 | ssh-16d2d80b | `16d2d80b` | MT-176 | GATES | before | 130 | `af89bd1e` feature-developer, launched 5s before, last record 2s before; full run called 3s before by `af89bd1e` | `ps` check x1; other tool x1 | agent `af89bd1e`, full, 12-03 20:02:05 to 12-03 20:48:25; story `run: 2026-12-03T20:02:09Z` | unowed U2 |
| 77 | 12-03 22:57:06 | ssh-16d2d80b | `16d2d80b` | MT-173 | GREEN | before | 130 | nothing | ran `gates.sh` (fast) | main session, fast, 12-03 22:57:11 to 12-03 23:47:52; not recorded (`--fast`) | owed O1 |
| 78 | 12-03 23:57:03 | ssh-16d2d80b | `16d2d80b` | MT-173 | GATES | before | 130 | `ac730e64` feature-developer, launched 2s before, last record 1s before; full run called 1s before by `ac730e64` | `ps` check x1 | agent `ac730e64`, full, 12-03 23:57:02 to 12-04 00:43:54; story `run: 2026-12-03T23:57:07Z` | unowed U2 |
| 79 | 12-03 23:57:14 | ssh-16d2d80b | `16d2d80b` | MT-173 | GATES | before | 130 | `ac730e64` feature-developer, launched 13s before, last record 8s before; full run called 12s before by `ac730e64` | text only | agent `ac730e64`, full, 12-03 23:57:02 to 12-04 00:43:54; story `run: 2026-12-03T23:57:07Z` | unowed U2 |
| 80 | 12-04 00:52:12 | clean-calendar | `94e26ef2` | CAL-115 | GREEN | before | 130 | `a896516b` feature-developer, launched 5s before, last record 3s before | text only | agent `a896516b`, fast, 12-04 00:53:38 to 12-04 00:55:35; not recorded (`--fast`) | unowed U1 |
| 81 | 12-04 01:00:11 | clean-calendar | `94e26ef2` | CAL-115 | GATES | before | 130 | `ab3f11c5` feature-developer, launched 7s before, last record 2s before | text only | agent `ab3f11c5`, full, 12-04 01:00:13 to 12-04 01:03:51; story `run: 2026-12-04T01:00:19Z` | unowed U1 |
| 82 | 12-04 04:15:10 | clean-calendar | `94e26ef2` | CAL-116 | GREEN | before | 130 | `a3719438` feature-developer, launched 3s before, last record 1s before | text only | agent `a3719438`, fast, 12-04 04:16:00 to 12-04 04:17:44; not recorded (`--fast`) | unowed U1 |
| 83 | 12-04 04:19:03 | clean-calendar | `94e26ef2` | CAL-116 | GATES | before | 130 | `ad55d9c2` feature-developer, launched 3s before, last record 1s before | text only | agent `ad55d9c2`, full, 12-04 04:19:03 to 12-04 04:21:28; story `run: 2026-12-04T04:19:06Z` | unowed U1 |
| 84 | 12-04 05:37:44 | ssh-16d2d80b | `16d2d80b` | MT-177 | GREEN | before | 130 | `a7228497` feature-developer, launched 3s before, last record 1s before | text only | agent `a7228497`, fast, 12-04 05:39:50 to 12-04 06:23:48; not recorded (`--fast`) | unowed U1 |
| 85 | 12-04 05:39:59 | ssh-16d2d80b | `16d2d80b` | MT-177 | GREEN | before | 130 | `a7228497` feature-developer, launched 138s before, last record 6s before; fast run called 9s before by `a7228497` | `ps` check x1 | agent `a7228497`, fast, 12-04 05:39:50 to 12-04 06:23:48; not recorded (`--fast`) | unowed U2 |
| 86 | 12-04 06:26:50 | ssh-16d2d80b | `16d2d80b` | MT-177 | GATES | before | 130 | `af121e79` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `af121e79` | `ps` check x1 | agent `af121e79`, full, 12-04 06:26:49 to 12-04 07:14:29; no matching `run:` found | unowed U2 |
| 87 | 12-04 06:26:59 | ssh-16d2d80b | `16d2d80b` | MT-177 | GATES | before | 130 | `af121e79` feature-developer, launched 12s before, last record 7s before; full run called 10s before by `af121e79` | `ps` check x1 | agent `af121e79`, full, 12-04 06:26:49 to 12-04 07:14:29; no matching `run:` found | unowed U2 |
| 88 | 12-04 14:04:36 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | `a908e1e5` feature-developer, launched 2s before, last record 0s before | text only | agent `a908e1e5`, fast, 12-04 16:53:19 to 12-04 16:55:27; not recorded (`--fast`) | unowed U1 |
| 89 | 12-04 14:06:04 | ssh-16d2d80b | `16d2d80b` | MT-177 | GREEN | before | 130 | fast run called 5s before by the main session | text only | main session, fast, 12-04 14:05:59 to 12-04 15:04:02; not recorded (`--fast`) | unowed U2 |
| 90 | 12-04 14:11:04 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | `a908e1e5` feature-developer, launched 390s before, last record 9s before | text only | agent `a908e1e5`, fast, 12-04 16:53:19 to 12-04 16:55:27; not recorded (`--fast`) | unowed U1 |
| 91 | 12-04 15:28:13 | ssh-744a5d77 | `744a5d77` | WORLD-104 | GREEN | before | 151 | nothing | ran `gates.sh` (fast) | main session, fast, 12-04 15:28:16 to 12-04 15:42:50; not recorded (`--fast`) | owed O1 |
| 92 | 12-04 15:29:12 | ssh-16d2d80b | `16d2d80b` | MT-177 | GATES | before | 130 | `ab90c998` feature-developer, launched 6s before, last record 1s before; full run called 4s before by `ab90c998` | `ps` check x1 | agent `ab90c998`, full, 12-04 15:29:08 to 12-04 16:21:28; story `run: 2026-12-04T15:29:23Z` | unowed U2 |
| 93 | 12-04 15:50:24 | ssh-744a5d77 | `744a5d77` | WORLD-104 | GATES | before | 151 | `aeebe40a` feature-developer, launched 5s before, last record 0s before; full run called 3s before by `aeebe40a` | text only | agent `aeebe40a`, full, 12-04 15:50:21 to 12-04 16:37:15; story `run: 2026-12-04T16:21:26Z` | unowed U2 |
| 94 | 12-04 16:30:47 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | `a908e1e5` feature-developer, unfinished, silent for 7943s | text only | agent `a908e1e5`, fast, 12-04 16:53:19 to 12-04 16:55:27; not recorded (`--fast`) | unowed U1 |
| 95 | 12-04 16:31:41 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | `a908e1e5` feature-developer, unfinished, silent for 7997s | text only | agent `a908e1e5`, fast, 12-04 16:53:19 to 12-04 16:55:27; not recorded (`--fast`) | unowed U1 |
| 96 | 12-04 19:28:10 | ssh-744a5d77 | `744a5d77` | WORLD-115 | GREEN | before | 151 | fast run called 3s before by the main session | text only | main session, fast, 12-04 19:28:07 to 12-04 19:42:51; not recorded (`--fast`) | unowed U2 |
| 97 | 12-04 19:28:21 | ssh-16d2d80b | `16d2d80b` | MT-178 | GREEN | before | 130 | `a2228fc4` feature-developer, launched 5s before, last record 3s before | text only | agent `a2228fc4`, fast, 12-04 19:30:55 to 12-04 20:24:53; not recorded (`--fast`) | unowed U1 |
| 98 | 12-04 19:31:05 | ssh-16d2d80b | `16d2d80b` | MT-178 | GREEN | before | 130 | `a2228fc4` feature-developer, launched 169s before, last record 7s before; fast run called 10s before by `a2228fc4` | `ps` check x1 | agent `a2228fc4`, fast, 12-04 19:30:55 to 12-04 20:24:53; not recorded (`--fast`) | unowed U2 |
| 99 | 12-04 19:43:42 | ssh-744a5d77 | `744a5d77` | WORLD-115 | GATES | before | 151 | `a2fd62da` feature-developer, launched 4s before, last record 0s before; full run called 3s before by `a2fd62da` | text only | agent `a2fd62da`, full, 12-04 19:43:39 to 12-04 20:00:07; story `run: 2026-12-04T19:43:44Z` | unowed U2 |
| 100 | 12-04 20:22:37 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | fast run called 5s before by the main session | text only | main session, fast, 12-04 20:22:32 to 12-04 20:25:58; not recorded (`--fast`) | unowed U2 |
| 101 | 12-04 20:50:31 | ssh-16d2d80b | `16d2d80b` | MT-178 | GATES | before | 130 | `a6422240` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `a6422240` | `ps` check x1 | agent `a6422240`, full, 12-04 20:50:30 to 12-04 21:35:57; story `run: 2026-12-04T20:50:34Z` | unowed U2 |
| 102 | 12-04 20:50:41 | ssh-16d2d80b | `16d2d80b` | MT-178 | GATES | before | 130 | `a6422240` feature-developer, launched 13s before, last record 7s before; full run called 11s before by `a6422240` | `ps` check x1 | agent `a6422240`, full, 12-04 20:50:30 to 12-04 21:35:57; story `run: 2026-12-04T20:50:34Z` | unowed U2 |
| 103 | 12-04 20:53:57 | clean-calendar | `94e26ef2` | CAL-117 | GATES | before | 130 | `a940e58d` feature-developer, launched 5s before, last record 2s before | text only | agent `a940e58d`, full, 12-04 20:53:57 to 12-04 20:58:23; story `run: 2026-12-04T20:54:00Z` | unowed U1 |
| 104 | 12-04 20:54:07 | clean-calendar | `94e26ef2` | CAL-117 | GATES | before | 130 | `a940e58d` feature-developer, launched 15s before, last record 8s before; full run called 10s before by `a940e58d` | text only | agent `a940e58d`, full, 12-04 20:53:57 to 12-04 20:58:23; story `run: 2026-12-04T20:54:00Z` | unowed U2 |
| 105 | 12-04 22:12:47 | ssh-16d2d80b | `16d2d80b` | MT-178 | GREEN | before | 130 | fast run called 4s before by the main session | text only | main session, fast, 12-04 22:12:43 to 12-04 23:06:37; not recorded (`--fast`) | unowed U2 |
| 106 | 12-04 23:04:11 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | `a9352dde` feature-developer, launched 4s before, last record 2s before | text only | agent `a9352dde`, fast, 12-04 23:06:26 to 12-04 23:08:33; not recorded (`--fast`) | unowed U1 |
| 107 | 12-04 23:09:43 | clean-calendar | `94e26ef2` | CAL-117 | GATES | before | 130 | `abdc2112` feature-developer, launched 5s before, last record 2s before; full run called 2s before by `abdc2112` | text only | agent `abdc2112`, full, 12-04 23:09:41 to 12-04 23:14:00; story `run: 2026-12-04T23:09:47Z` | unowed U2 |
| 108 | 12-04 23:12:05 | ssh-744a5d77 | `744a5d77` | WORLD-117 | GREEN | before | 151 | fast run called 4s before by the main session | text only | main session, fast, 12-04 23:12:01 to 12-04 23:26:51; not recorded (`--fast`) | unowed U2 |
| 109 | 12-04 23:13:01 | clean-calendar | `94e26ef2` | CAL-117 | GATES | before | 130 | `abdc2112` feature-developer, launched 203s before, last record 8s before; full run called 200s before by `abdc2112` | text only | agent `abdc2112`, full, 12-04 23:09:41 to 12-04 23:14:00; story `run: 2026-12-04T23:09:47Z` | unowed U2 |
| 110 | 12-04 23:14:37 | ssh-16d2d80b | `16d2d80b` | MT-178 | GATES | before | 130 | `ab5fe780` feature-developer, launched 5s before, last record 0s before; full run called 3s before by `ab5fe780` | `ps` check x1 | agent `ab5fe780`, full, 12-04 23:14:34 to 12-05 00:04:57; story `run: 2026-12-04T23:14:45Z` | unowed U2 |
| 111 | 12-04 23:14:53 | ssh-16d2d80b | `16d2d80b` | MT-178 | GATES | before | 130 | `ab5fe780` feature-developer, launched 21s before, last record 9s before; full run called 19s before by `ab5fe780` | `ps` check x1 | agent `ab5fe780`, full, 12-04 23:14:34 to 12-05 00:04:57; story `run: 2026-12-04T23:14:45Z` | unowed U2 |
| 112 | 12-04 23:22:56 | harness | `2cc4fec6` | HARNESS-138 | GREEN | before | 156 | `ad076fee` feature-developer, launched 3s before, last record 1s before | ran `gates.sh` (fast) | agent `ad076fee`, full, 12-04 23:59:03 to 12-04 23:59:09; story `run: 2026-12-04T23:59:05Z` | unowed U1 |
| 113 | 12-04 23:30:24 | ssh-744a5d77 | `744a5d77` | WORLD-117 | GATES | before | 151 | `ac877dd2` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `ac877dd2` | text only | agent `ac877dd2`, full, 12-04 23:30:23 to 12-05 00:20:32; story `run: 2026-12-05T00:04:59Z` | unowed U2 |
| 114 | 12-04 23:31:18 | clean-calendar | `94e26ef2` | CAL-117 | GREEN | before | 130 | `ae513595` feature-developer, launched 6s before, last record 3s before | text only | agent `ae513595`, fast, 12-04 23:34:58 to 12-04 23:37:34; not recorded (`--fast`) | unowed U1 |
| 115 | 12-04 23:38:50 | clean-calendar | `94e26ef2` | CAL-117 | GATES | before | 130 | `a0ee70ed` feature-developer, launched 2s before, last record 2s before | text only | agent `a0ee70ed`, full, 12-04 23:59:10 to 12-05 00:03:11; story `run: 2026-12-04T23:59:14Z` | unowed U1 |
| 116 | 12-05 00:10:15 | harness | `2cc4fec6` | HARNESS-138 | GATES | before | 156 | nothing | text only | main session, full, 12-05 00:25:51 to 12-05 00:25:59; story `run: 2026-12-05T00:25:54Z` | owed O2 |
| 117 | 12-05 02:20:26 | clean-calendar | `94e26ef2` | CAL-118 | GREEN | before | 130 | `a1d212fc` feature-developer, launched 7s before, last record 3s before | text only | agent `a1d212fc`, fast, 12-05 02:24:45 to 12-05 02:27:45; not recorded (`--fast`) | unowed U1 |
| 118 | 12-05 02:34:20 | clean-calendar | `94e26ef2` | CAL-118 | GATES | before | 130 | `a86601c0` feature-developer, launched 10s before, last record 5s before | text only | agent `a86601c0`, full, 12-05 03:46:02 to 12-05 03:48:17; story `run: 2026-12-05T03:46:05Z` | unowed U1 |
| 119 | 12-05 02:37:53 | clean-calendar | `94e26ef2` | CAL-118 | GATES | before | 130 | `a86601c0` feature-developer, launched 223s before, last record 12s before | text only | agent `a86601c0`, full, 12-05 03:46:02 to 12-05 03:48:17; story `run: 2026-12-05T03:46:05Z` | unowed U1 |
| 120 | 12-05 04:01:37 | ssh-744a5d77 | `744a5d77` | WORLD-118 | GREEN | before | 151 | fast run called 3s before by the main session | text only | main session, fast, 12-05 04:01:34 to 12-05 04:15:34; not recorded (`--fast`) | unowed U2 |
| 121 | 12-05 04:40:53 | ssh-744a5d77 | `744a5d77` | WORLD-118 | GATES | before | 151 | `aac612bf` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `aac612bf` | text only | agent `aac612bf`, full, 12-05 04:40:52 to 12-05 04:57:20; story `run: 2026-12-05T04:40:57Z` | unowed U2 |
| 122 | 12-05 06:38:15 | ssh-16d2d80b | `16d2d80b` | MT-180 | GREEN | before | 130 | `a6599379` feature-developer, launched 4s before, last record 2s before | `ps` check x1 | agent `a6599379`, fast, 12-05 06:39:28 to 12-05 07:22:25; not recorded (`--fast`) | unowed U1 |
| 123 | 12-05 06:39:41 | ssh-16d2d80b | `16d2d80b` | MT-180 | GREEN | before | 130 | `a6599379` feature-developer, launched 90s before, last record 7s before; fast run called 13s before by `a6599379` | `ps` check x1 | agent `a6599379`, fast, 12-05 06:39:28 to 12-05 07:22:25; not recorded (`--fast`) | unowed U2 |
| 124 | 12-05 23:31:36 | ssh-16d2d80b | `16d2d80b` | MT-180 | GATES | before | 130 | `a7a113bb` feature-developer, launched 6s before, last record 3s before; full run called 3s before by `a7a113bb` | `ps` check x1 | agent `a7a113bb`, full, 12-05 23:31:33 to 12-06 00:32:18; story `run: 2026-12-05T23:31:45Z` | unowed U2 |
| 125 | 12-05 23:31:54 | ssh-16d2d80b | `16d2d80b` | MT-180 | GATES | before | 130 | `a7a113bb` feature-developer, launched 24s before, last record 8s before; full run called 21s before by `a7a113bb` | `ps` check x1 | agent `a7a113bb`, full, 12-05 23:31:33 to 12-06 00:32:18; story `run: 2026-12-05T23:31:45Z` | unowed U2 |
| 126 | 12-05 23:38:00 | clean-calendar | `94e26ef2` | CAL-119 | GREEN | before | 130 | `a71f5d3d` feature-developer, launched 2s before, last record 1s before | text only | agent `a71f5d3d`, fast, 12-05 23:43:40 to 12-05 23:46:35; not recorded (`--fast`) | unowed U1 |
| 127 | 12-05 23:47:56 | clean-calendar | `94e26ef2` | CAL-119 | GATES | before | 130 | nothing | text only | agent `a329b8dc`, full, 12-06 00:25:18 to 12-06 00:27:25; story `run: 2026-12-06T00:25:19Z` | owed O2 |
| 128 | 12-05 23:49:05 | clean-calendar | `94e26ef2` | CAL-119 | GATES | before | 130 | `a329b8dc` feature-developer, launched 2s before, last record 2s before | text only | agent `a329b8dc`, full, 12-06 00:25:18 to 12-06 00:27:25; story `run: 2026-12-06T00:25:19Z` | unowed U1 |
| 129 | 12-05 23:49:24 | clean-calendar | `94e26ef2` | CAL-119 | GATES | before | 130 | `a329b8dc` feature-developer, launched 21s before, last record 7s before | `ps` check x1 | agent `a329b8dc`, full, 12-06 00:25:18 to 12-06 00:27:25; story `run: 2026-12-06T00:25:19Z` | unowed U1 |
| 130 | 12-06 00:08:37 | ssh-744a5d77 | `744a5d77` | WORLD-119 | GREEN | before | 151 | fast run called 4s before by the main session | text only | main session, fast, 12-06 00:08:33 to 12-06 00:22:54; not recorded (`--fast`) | unowed U2 |
| 131 | 12-06 00:44:24 | ssh-744a5d77 | `744a5d77` | WORLD-119 | GATES | before | 151 | `a253e16b` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `a253e16b` | text only | agent `a253e16b`, full, 12-06 00:44:23 to 12-06 01:00:51; story `run: 2026-12-06T00:44:27Z` | unowed U2 |
| 132 | 12-06 00:45:06 | harness | `2cc4fec6` | HARNESS-140 | GREEN | before | 157 | `aae6416d` feature-developer, launched 2s before, last record 2s before | ran `gates.sh` (fast) | agent `aae6416d`, full, 12-06 00:55:05 to 12-06 00:55:07; story `run: 2026-12-06T00:55:06Z` | unowed U1 |
| 133 | 12-06 00:56:30 | clean-calendar | `94e26ef2` | CAL-119 | GREEN | before | 130 | `aedb6993` feature-developer, launched 3s before, last record 2s before | text only | agent `aedb6993`, fast, 12-06 00:57:20 to 12-06 00:59:01; not recorded (`--fast`) | unowed U1 |
| 134 | 12-06 00:59:22 | harness | `2cc4fec6` | HARNESS-140 | GATES | before | 157 | nothing | text only | main session, full, 12-06 01:04:14 to 12-06 01:04:16; story `run: 2026-12-06T01:04:15Z` | owed O2 |
| 135 | 12-06 01:01:42 | clean-calendar | `94e26ef2` | CAL-119 | GATES | before | 130 | nothing | text only | agent `aef78194`, full, 12-06 01:04:33 to 12-06 01:06:34; story `run: 2026-12-06T01:04:34Z` | owed O2 |
| 136 | 12-06 01:04:31 | clean-calendar | `94e26ef2` | CAL-119 | GATES | before | 130 | `aef78194` feature-developer, launched 2s before, last record 0s before | text only | agent `aef78194`, full, 12-06 01:04:33 to 12-06 01:06:34; story `run: 2026-12-06T01:04:34Z` | unowed U1 |
| 137 | 12-06 04:41:07 | clean-calendar | `94e26ef2` | CAL-122 | GREEN | before | 130 | `a6b39306` feature-developer, launched 3s before, last record 1s before | text only | agent `a6b39306`, fast, 12-06 04:42:24 to 12-06 04:44:04; not recorded (`--fast`) | unowed U1 |
| 138 | 12-06 04:47:18 | clean-calendar | `94e26ef2` | CAL-122 | GATES | before | 130 | `ab1086ad` feature-developer, launched 3s before, last record 1s before | text only | agent `ab1086ad`, full, 12-06 04:47:19 to 12-06 04:49:16; story `run: 2026-12-06T04:47:20Z` | unowed U1 |
| 139 | 12-06 04:47:27 | clean-calendar | `94e26ef2` | CAL-122 | GATES | before | 130 | `ab1086ad` feature-developer, launched 12s before, last record 5s before; full run called 8s before by `ab1086ad` | text only | agent `ab1086ad`, full, 12-06 04:47:19 to 12-06 04:49:16; story `run: 2026-12-06T04:47:20Z` | unowed U2 |
| 140 | 12-06 05:22:33 | clean-calendar | `94e26ef2` | CAL-122 | GREEN | before | 130 | `ad7993b9` feature-developer, launched 2s before, last record 0s before | text only | agent `ad7993b9`, fast, 12-06 05:24:14 to 12-06 05:26:01; not recorded (`--fast`) | unowed U1 |
| 141 | 12-06 05:27:05 | clean-calendar | `94e26ef2` | CAL-122 | GATES | before | 130 | `a0935be8` feature-developer, launched 1s before, last record 1s before | text only | agent `a0935be8`, full, 12-06 05:33:30 to 12-06 05:35:30; story `run: 2026-12-06T05:33:32Z` | unowed U1 |
| 142 | 12-06 05:27:16 | clean-calendar | `94e26ef2` | CAL-122 | GATES | before | 130 | `a0935be8` feature-developer, launched 12s before, last record 4s before | text only | agent `a0935be8`, full, 12-06 05:33:30 to 12-06 05:35:30; story `run: 2026-12-06T05:33:32Z` | unowed U1 |
| 143 | 12-06 06:29:25 | harness | `2cc4fec6` | HARNESS-141 | GREEN | before | 158 | `a3d54798` feature-developer, launched 1s before, last record 1s before | ran `gates.sh` (fast) | agent `a3d54798`, full, 12-06 06:40:25 to 12-06 06:40:29; story `run: 2026-12-06T06:40:27Z` | unowed U1 |
| 144 | 12-06 06:29:34 | ssh-744a5d77 | `744a5d77` | WORLD-120 | GREEN | before | 151 | `a31906a2` feature-developer, launched 3s before, last record 0s before | text only | agent `a31906a2`, fast, 12-06 06:31:12 to 12-06 06:45:57; not recorded (`--fast`) | unowed U1 |
| 145 | 12-06 06:30:01 | ssh-16d2d80b | `16d2d80b` | MT-179 | GREEN | before | 130 | nothing | ran `gates.sh` (fast) | main session, fast, 12-06 06:30:05 to 12-06 07:25:06; not recorded (`--fast`) | owed O1 |
| 146 | 12-06 06:37:24 | clean-calendar | `94e26ef2` | CAL-122 | GREEN | before | 130 | `a7fd638c` feature-developer, launched 3s before, last record 0s before | text only | agent `a7fd638c`, fast, 12-06 06:40:31 to 12-06 06:42:13; not recorded (`--fast`) | unowed U1 |
| 147 | 12-06 06:47:08 | clean-calendar | `94e26ef2` | CAL-122 | GATES | before | 130 | `abdd6d51` feature-developer, launched 1s before, last record 1s before | text only | agent `abdd6d51`, full, 12-06 06:47:12 to 12-06 06:49:10; story `run: 2026-12-06T06:47:14Z` | unowed U1 |
| 148 | 12-06 06:47:19 | clean-calendar | `94e26ef2` | CAL-122 | GATES | before | 130 | `abdd6d51` feature-developer, launched 12s before, last record 5s before; full run called 7s before by `abdd6d51` | text only | agent `abdd6d51`, full, 12-06 06:47:12 to 12-06 06:49:10; story `run: 2026-12-06T06:47:14Z` | unowed U2 |
| 149 | 12-06 06:50:06 | harness | `2cc4fec6` | HARNESS-141 | GATES | before | 158 | nothing | text only | main session, full, 12-06 06:55:09 to 12-06 06:55:11; story `run: 2026-12-06T06:55:10Z` | owed O2 |
| 150 | 12-06 06:50:39 | ssh-744a5d77 | `744a5d77` | WORLD-120 | GATES | before | 151 | `a5e54213` feature-developer, launched 4s before, last record 0s before; full run called 2s before by `a5e54213` | text only | agent `a5e54213`, full, 12-06 06:50:37 to 12-06 07:07:22; story `run: 2026-12-06T06:50:42Z` | unowed U2 |
| 151 | 12-06 06:55:11 | harness | `2cc4fec6` | HARNESS-141 | GATES | before | 158 | full run called 2s before by the main session | text only | main session, full, 12-06 06:55:09 to 12-06 06:55:11; story `run: 2026-12-06T06:55:10Z` | unowed U2 |
| 152 | 12-06 07:41:36 | ssh-16d2d80b | `16d2d80b` | MT-179 | GATES | before | 130 | `a9dad469` feature-developer, launched 3s before, last record 1s before; full run called 1s before by `a9dad469` | `ps` check x1 | agent `a9dad469`, full, 12-06 07:41:35 to 12-06 08:27:52; story `run: 2026-12-06T07:41:39Z` | unowed U2 |
| 153 | 12-06 07:41:46 | ssh-16d2d80b | `16d2d80b` | MT-179 | GATES | before | 130 | `a9dad469` feature-developer, launched 13s before, last record 8s before; full run called 11s before by `a9dad469` | `ps` check x1 | agent `a9dad469`, full, 12-06 07:41:35 to 12-06 08:27:52; story `run: 2026-12-06T07:41:39Z` | unowed U2 |
| 154 | 12-06 09:17:28 | ssh-744a5d77 | `744a5d77` | WORLD-120 | GATES | before | 151 | `a035231b` feature-developer, launched 3s before, last record 0s before; full run called 1s before by `a035231b` | text only | agent `a035231b`, full, 12-06 09:17:27 to 12-06 09:33:20; story `run: 2026-12-06T09:17:31Z` | unowed U2 |
| 155 | 12-06 09:17:51 | clean-calendar | `94e26ef2` | CAL-120 | GREEN | before | 130 | `a6de0501` feature-developer, launched 2s before, last record 0s before | text only | agent `a6de0501`, fast, 12-06 09:19:53 to 12-06 09:21:37; not recorded (`--fast`) | unowed U1 |
| 156 | 12-06 09:30:37 | clean-calendar | `94e26ef2` | CAL-120 | GATES | before | 130 | `a5742921` feature-developer, launched 3s before, last record 1s before | text only | agent `a5742921`, full, 12-06 09:30:40 to 12-06 09:32:51; story `run: 2026-12-06T09:30:41Z` | unowed U1 |
| 157 | 12-06 09:30:47 | clean-calendar | `94e26ef2` | CAL-120 | GATES | before | 130 | `a5742921` feature-developer, launched 13s before, last record 5s before; full run called 7s before by `a5742921` | text only | agent `a5742921`, full, 12-06 09:30:40 to 12-06 09:32:51; story `run: 2026-12-06T09:30:41Z` | unowed U2 |
| 158 | 12-06 22:13:43 | ssh-16d2d80b | `16d2d80b` | MT-182 | GREEN | before | 130 | nothing | ran `gates.sh` (fast); `ps` check x1 | main session, fast, 12-06 22:13:53 to 12-06 23:10:33; not recorded (`--fast`) | owed O1 |
| 159 | 12-06 23:07:09 | ssh-744a5d77 | `744a5d77` | WORLD-122 | GREEN | before | 151 | `ae5c95fb` feature-developer, launched 6s before, last record 3s before | text only | agent `ae5c95fb`, fast, 12-06 23:12:01 to 12-06 23:25:58; not recorded (`--fast`) | unowed U1 |
| 160 | 12-07 02:33:25 | ssh-16d2d80b | `16d2d80b` | MT-182 | GATES | before | 130 | `a041e4dd` feature-developer, launched 3s before, last record 0s before; full run called 0s before by `a041e4dd` | `ps` check x1 | agent `a041e4dd`, full, 12-07 02:33:25 to 12-07 03:39:57; story `run: 2026-12-07T02:33:29Z` | unowed U2 |
| 161 | 12-07 02:33:42 | ssh-16d2d80b | `16d2d80b` | MT-182 | GATES | before | 130 | `a041e4dd` feature-developer, launched 20s before, last record 13s before; full run called 17s before by `a041e4dd` | text only | agent `a041e4dd`, full, 12-07 02:33:25 to 12-07 03:39:57; story `run: 2026-12-07T02:33:29Z` | unowed U2 |
| 162 | 12-07 02:51:15 | ssh-744a5d77 | `744a5d77` | WORLD-122 | GREEN | before | 151 | `aa6ff346` feature-developer, launched 5s before, last record 1s before | text only | agent `aa6ff346`, fast, 12-07 02:53:12 to 12-07 03:07:45; not recorded (`--fast`) | unowed U1 |
| 163 | 12-07 03:32:27 | ssh-744a5d77 | `744a5d77` | WORLD-122 | GREEN | before | 151 | fast run called 5s before by the main session | text only | main session, fast, 12-07 03:32:22 to 12-07 03:46:45; not recorded (`--fast`) | unowed U2 |
| 164 | 12-07 03:49:53 | ssh-744a5d77 | `744a5d77` | WORLD-122 | GATES | before | 151 | `ac359198` feature-developer, launched 5s before, last record 0s before | text only | agent `ac359198`, full, 12-07 03:50:23 to 12-07 04:06:25; story `run: 2026-12-07T03:50:27Z` | unowed U1 |
| 165 | 12-07 04:03:14 | clean-calendar | `e902d1c0` | CAL-120 | GREEN | before | 130 | `a7aa3d77` feature-developer, launched 3s before, last record 1s before | text only | agent `a7aa3d77`, fast, 12-07 04:06:35 to 12-07 04:09:36; not recorded (`--fast`) | unowed U1 |
| 166 | 12-07 04:13:39 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `abd90747` feature-developer, launched 1s before, last record 1s before | text only | agent `abd90747`, full, 12-07 04:13:40 to 12-07 04:17:00; story `run: 2026-12-07T04:14:29Z` | unowed U1 |
| 167 | 12-07 04:13:48 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `abd90747` feature-developer, launched 10s before, last record 6s before; full run called 8s before by `abd90747` | text only | agent `abd90747`, full, 12-07 04:13:40 to 12-07 04:17:00; story `run: 2026-12-07T04:14:29Z` | unowed U2 |
| 168 | 12-07 05:31:44 | clean-calendar | `e902d1c0` | CAL-120 | GREEN | before | 130 | `a438364a` feature-developer, launched 3s before, last record 1s before | text only | agent `a438364a`, fast, 12-07 05:33:10 to 12-07 05:34:57; not recorded (`--fast`) | unowed U1 |
| 169 | 12-07 06:25:43 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `a41913df` feature-developer, launched 2s before, last record 2s before | text only | agent `a41913df`, full, 12-07 06:25:43 to 12-07 06:30:16; story `run: 2026-12-07T06:28:15Z` | unowed U1 |
| 170 | 12-07 06:25:51 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `a41913df` feature-developer, launched 10s before, last record 5s before; full run called 8s before by `a41913df` | text only | agent `a41913df`, full, 12-07 06:25:43 to 12-07 06:30:16; story `run: 2026-12-07T06:28:15Z` | unowed U2 |
| 171 | 12-07 07:35:25 | ssh-744a5d77 | `744a5d77` | WORLD-123 | GREEN | before | 151 | `ac9a68fd` feature-developer, launched 4s before, last record 4s before | text only | agent `ac9a68fd`, fast, 12-07 07:37:50 to 12-07 07:51:42; not recorded (`--fast`) | unowed U1 |
| 172 | 12-07 07:53:22 | ssh-744a5d77 | `744a5d77` | WORLD-123 | GATES | before | 151 | `ab58a64e` feature-developer, launched 6s before, last record 0s before; full run called 0s before by `ab58a64e` | text only | agent `ab58a64e`, full, 12-07 07:53:22 to 12-07 08:09:10; story `run: 2026-12-07T07:53:26Z` | unowed U2 |
| 173 | 12-07 16:26:08 | ssh-16d2d80b | `16d2d80b` | MT-181 | GREEN | before | 130 | fast run called 3s before by the main session | text only | main session, fast, 12-07 16:26:05 to 12-07 17:33:22; not recorded (`--fast`) | unowed U2 |
| 174 | 12-07 16:43:11 | ssh-744a5d77 | `744a5d77` | WORLD-123 | GREEN | before | 151 | `aff4024b` feature-developer, launched 5s before, last record 3s before | text only | agent `aff4024b`, fast, 12-07 16:43:30 to 12-07 16:57:59; not recorded (`--fast`) | unowed U1 |
| 175 | 12-07 16:43:57 | clean-calendar | `e902d1c0` | CAL-120 | GREEN | before | 130 | `a73e9c33` feature-developer, launched 2s before, last record 0s before | text only | agent `a73e9c33`, fast, 12-07 16:45:29 to 12-07 16:47:47; not recorded (`--fast`) | unowed U1 |
| 176 | 12-07 16:58:01 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `aa8b93a8` feature-developer, launched 1s before, last record 1s before | text only | agent `aa8b93a8`, full, 12-07 16:58:01 to 12-07 17:39:12; story `run: 2026-12-07T17:36:40Z` | unowed U1 |
| 177 | 12-07 16:58:09 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `aa8b93a8` feature-developer, launched 9s before, last record 5s before; full run called 8s before by `aa8b93a8` | text only | agent `aa8b93a8`, full, 12-07 16:58:01 to 12-07 17:39:12; story `run: 2026-12-07T17:36:40Z` | unowed U2 |
| 178 | 12-07 17:14:00 | ssh-744a5d77 | `744a5d77` | WORLD-123 | GATES | before | 151 | `a9003f6c` feature-developer, launched 4s before, last record 1s before; `a26c4059` lead-po, launched 4s before, last record 0s before; full run called 1s before by `a9003f6c` | text only | agent `a9003f6c`, full, 12-07 17:13:59 to 12-07 17:30:49; story `run: 2026-12-07T17:14:04Z` | unowed U2 |
| 179 | 12-07 17:35:34 | ssh-16d2d80b | `16d2d80b` | MT-181 | GATES | before | 130 | `a562d991` feature-developer, launched 2s before, last record 0s before; full run called 1s before by `a562d991` | `ps` check x1 | agent `a562d991`, full, 12-07 17:35:33 to 12-07 18:21:26; story `run: 2026-12-07T17:35:37Z` | unowed U2 |
| 180 | 12-07 17:35:48 | ssh-16d2d80b | `16d2d80b` | MT-181 | GATES | before | 130 | `a562d991` feature-developer, launched 16s before, last record 6s before; full run called 15s before by `a562d991` | text only | agent `a562d991`, full, 12-07 17:35:33 to 12-07 18:21:26; story `run: 2026-12-07T17:35:37Z` | unowed U2 |
| 181 | 12-07 19:20:48 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `abe6181a` feature-developer, launched 4s before, last record 1s before; full run called 2s before by `abe6181a` | text only | agent `abe6181a`, full, 12-07 19:20:46 to 12-07 19:23:12; story `run: 2026-12-07T19:20:49Z` | unowed U2 |
| 182 | 12-07 19:20:52 | clean-calendar | `e902d1c0` | CAL-120 | GATES | before | 130 | `abe6181a` feature-developer, launched 8s before, last record 5s before; full run called 6s before by `abe6181a` | `ps` check x1 | agent `abe6181a`, full, 12-07 19:20:46 to 12-07 19:23:12; story `run: 2026-12-07T19:20:49Z` | unowed U2 |
| 183 | 12-07 21:59:04 | ssh-744a5d77 | `744a5d77` | WORLD-125 | GATES | before | 161 | `a8b9c9ad` feature-developer, launched 4s before, last record 0s before; full run called 1s before by `a8b9c9ad` | text only | agent `a8b9c9ad`, full, 12-07 21:59:03 to 12-07 22:15:07; story `run: 2026-12-07T21:59:08Z` | unowed U2 |
| 184 | 12-08 00:56:40 | clean-calendar | `e902d1c0` | CAL-125 | GREEN | before | 161 | `aefd4a3c` feature-developer, launched 3s before, last record 1s before | text only | agent `aefd4a3c`, full, 12-08 01:00:58 to 12-08 01:03:08; story `run: 2026-12-08T01:01:01Z` | unowed U1 |
| 185 | 12-08 02:45:33 | clean-calendar | `e902d1c0` | CAL-125 | GREEN | before | 161 | nothing | ran `gates.sh` (fast); other tool x1 | main session, fast, 12-08 02:45:35 to 12-08 02:47:36; not recorded (`--fast`) | owed O1 |
| 186 | 12-08 04:17:28 | clean-calendar | `e902d1c0` | CAL-121 | GREEN | before | 161 | `a0baf725` feature-developer, launched 2s before, last record 0s before | text only | agent `a0baf725`, partial, 12-08 04:31:31 to 12-08 04:34:41; not recorded (partial run) | unowed U1 |
| 187 | 12-08 04:56:49 | ssh-744a5d77 | `744a5d77` | WORLD-127 | GREEN | before | 161 | full run called 5s before by the main session | text only | main session, full, 12-08 04:56:44 to 12-08 05:12:24; story `run: 2026-12-08T04:56:50Z` | unowed U2 |
| 188 | 12-08 14:10:55 | clean-calendar | `e902d1c0` | CAL-121 | GATES | partial | 165 | nothing | ran `gates.sh` (full) | main session, full, 12-08 14:10:58 to 12-08 14:13:34; story `run: 2026-12-08T14:11:01Z` | owed O1 |
| 189 | 12-08 15:07:31 | clean-calendar | `e902d1c0` | CAL-121 | GREEN | before | 165 | `a4c19538` feature-developer, launched 2s before, last record 2s before | text only | agent `a4c19538`, full, 12-08 15:08:27 to 12-08 15:10:50; story `run: 2026-12-08T15:08:30Z` | unowed U1 |
| 190 | 12-08 15:47:55 | clean-calendar | `e902d1c0` | CAL-121 | GREEN | before | 165 | `a637ac1a` feature-developer, launched 3s before, last record 1s before | text only | agent `a637ac1a`, full, 12-08 15:48:53 to 12-08 15:51:39; story `run: 2026-12-08T15:48:56Z` | unowed U1 |

### The unowed shapes

A shape is the phase, the text, and what was in flight. "Hook" columns
split the rows by the release the story branch was on: before 136 the
hook had no `run.lock` branch at all; from 136 it says when `run.lock`
names a live `gates.sh` (HARNESS-118); from 152 a standing full run
clears GATES (HARNESS-134) and GREEN closes with the full run.

| Shape | Phase | Text | In flight at the stop | Rows | hook <136 | 136-151 | >=152 |
|---|---|---|---|---|---|---|---|
| A | GREEN | before | a background `feature-developer` not finished; no gate run called yet | 49 | 35 | 7 | 7 |
| B | GATES | before | a background `feature-developer` not finished; no gate run called yet | 34 | 32 | 2 | 0 |
| C | GREEN | before | a gate run already called by a running `feature-developer` | 4 | 4 | 0 | 0 |
| D | GREEN | before | a gate run already called by the main session, in the background | 18 | 12 | 5 | 1 |
| E | GATES | before | a gate run already called by a running `feature-developer` | 64 | 52 | 11 | 1 |
| F | GATES | before | a gate run already called by the main session, in the background | 1 | 0 | 0 | 1 |
| G | GATES | partial | a full run already called by a running `feature-developer` | 2 | 2 | 0 | 0 |
| | | | **Total** | **172** | 137 | 25 | 10 |

The 190 rows by hook: 149 before release 136, 26 on 136 to 151, 15 on 152
or later. The 15 are 7 of shape A, one each of D, E and F, and 5 owed.

**Shape A in detail,** because it is the one named.

- By project: clean-calendar 27, manga-translator 12, fantasy-world-builder
  5, harness 3, trump-crime-family 2.
- The developer was launched after the story's last `phase.sh set` in all
  49.
- The developer's last transcript record was at most 9 seconds before the
  block in 47. In the other 2 (rows 94 and 95, CAL-117, 12-04 at 16:30:47 and
  16:31:41) the developer `a908e1e5` had written nothing for 7,943 and
  7,997 seconds: it was waiting on other repositories' runs. It did make
  the run in the end, so the rows are unowed, but nothing a hook reads
  could have told that developer from a dead one.
- From the block to the developer's first gate call: least 0 seconds,
  median 220, most 10,123. The first run it made was `--fast` in 42, full
  in 6, partial in 1.
- The forced turn: text only 38, process checks or a wait loop 7, a
  message to the developer 1, a redundant `--fast` 3.

### The signals

Contract C-3's four candidates. A signal is usable for a shape only if it
is in every unowed row of the shape and in no owed or undetermined row.

**1. A live `gates.sh` holding `.claude/state/run.lock`** (already read).

- Not in the transcripts; inferred. The hook's own "a gate run is in
  flight" messages (28 in the window) give the lock's `started` time: 1 to
  5 seconds after the tool call in 26, 10 seconds once, 45 seconds once.
- Shapes A and B: absent by definition; no run had been called.
- Shapes C to G, 89 rows. On hooks that read the lock (136 and later) all
  19 blocks came 0 to 5 seconds after the call, before the lock was
  written; the hook then said, not blocked, at the next stop. On hooks
  before 136, 70 rows: 30 at 0 to 5 seconds, 20 at 6 to 10, 14 at 11 to
  20, 3 at 21 to 60, 3 later. Those hooks had no branch to read the lock
  with: the clean-calendar story commits at release 130 hold no
  `gate_run_in_flight`. For example the CAL-120 row at 12-07 19:20:52
  blocked with `gates.sh` running since 19:20:47 and a record
  `run: 19:20:49Z`.
- **Present in one owed row:** row 19, MT-168, 2026-12-01T04:28:29Z. A
  `gates.sh --gate integration` had been called 7 seconds before, and a
  full run was still owed. The current hook handles this: it says, and
  adds that the run is partial and a full run is still owed.
- **Verdict.** Contract C-3 said a block in this shape "should not
  exist; if one does, that is a finding". The finding: none exists on a
  hook that reads the lock, outside the first 5 seconds after the call.
  The signal is already used and adds no new shape. The 19 pre-lock rows
  have no signal.

**2. A live queued run, `.claude/state/run.queued`.**

- Not in the transcripts. By the scripts it cannot add a row:
  `scripts/run-queue.sh` takes the tree's `run.lock` first and the
  machine queue second, so a queued run already holds `run.lock`, and
  `scripts/run-status.sh` believes `run.queued` only for the pid
  `run.lock` records.
- **Verdict.** A strict subset of signal 1. Not a new signal.

**3. A subagent of this session still writing.**

Which fact says "still running" was the open question. What the files
show:

- `agent-<id>.meta.json` gains `"finished":true` when the agent ends, and
  the file's modification time is then the finish time. 681 of the 684
  meta files in the four local sessions have it. The 3 without: one agent
  running at the time of reading (`a781d7e3`, session `e902d1c0`), and two
  that never finished (`a9b887cc`, "Full gates CAL-080", last record
  2026-11-28T17:42:16Z; `aef78194`, "CAL-119 full gates (round 2)", hung
  on a wait loop from 12-06 01:08Z and stopped by the main session on
  12-07 at 03:12Z, still without the flag). The spike's own dispatch,
  running, also lacked it.
- `agent-<id>.jsonl`'s modification time is the time of its last record
  (checked on two agents against the record timestamps).
- `agent-<id>.prefix.json` is not a finish marker.
- The `ssh-*` folders' meta files hold only `toolUseId`: no `agentType`
  and no `finished`. They are mirrors; what the files look like on the
  machine the session ran on was not seen.

So the flag alone is unusable, and the row that shows it is owed row 14
(session `94e26ef2`, 2026-11-30T22:02:06Z, CAL-104): `a9b887cc` had been
unfinished for two days, so "an unfinished subagent exists" was true
there, and in the session's other 5 owed rows. It is also true, from
`aef78194`, in 12 unowed rows where that agent had been silent for 3.5 to
8 hours.

With freshness added - **a `feature-developer` with no finish record and
a record no more than 60 seconds old** - evaluated from transcript
records:

| Shape | Unowed rows with the signal |
|---|---|
| A | 47 of 49 |
| B | 34 of 34 |
| C | 4 of 4 |
| D | 0 of 18 |
| E | 63 of 64 |
| F | 0 of 1 |
| G | 2 of 2 |
| **Owed, any shape** | **0 of 18** |
| **Undetermined** | **0 of 0** |

No owed row had any subagent in flight at all, of any type, by the
transcript. In the rows that have the signal, the largest gap between the
developer's last record and the block was 24 seconds (9 in shape A); 60 is a margin, not
a measurement.

- **Verdict.** Usable for the rows of A that have it (47), and by the
  same test for B (34), C (4), G (2) and E's 63. `## Decided` names the
  GREEN rows: A's, and C's, which the hook cannot tell from A's. The
  GATES rows are not named.
- **What an agent can do to it.** It cannot be set by writing a sentence.
  An orchestrator can make it true by dispatching a developer in the
  background, which is the thing the shape describes; the flag is then
  written when that developer ends, and the hook blocks at the first stop
  after. A session that kept launching developers to stay unblocked would
  leave that in its transcript.

**4. A field of the Stop hook's own input.**

- No real Stop input was captured, and no hook setting was changed.
  Relied on: `session_id`, `transcript_path`, `cwd`, `hook_event_name`
  and `stop_hook_active`. The hook already reads `stop_hook_active`
  (`gate-reminder.sh` line 36), and HARNESS-161's probe G captured a
  `PreToolUse` input carrying `session_id`, `cwd` and `transcript_path`.
  `permission_mode` and `last_assistant_message` are recollection only.
- None of those fields describes background work.
- **Verdict.** No signal of its own. `transcript_path` is what locates
  signal 3's directory.

## What would have to be true

For the decision to be wrong:

- **An owed stop with the signal present exists and the window did not
  hold one.** It would be a GREEN stop where a fresh, unfinished
  `feature-developer` is running and is not going to run the gates: a
  developer dispatched in GREEN for something whose brief does not end
  with a gate run. There were only 18 owed rows, 9 of them in GREEN, and
  none had a subagent in flight; that is thin. The hook cannot read a
  brief. What bounds the damage is that the block returns at the first
  stop after that developer finishes; this follows from the flag being
  written at finish, and was not observed.
- **`"finished":true` does not mean what it appears to.** It is not a
  documented field. If a client stops writing it, every developer looks
  unfinished and the 60-second bound is the only guard; if a client
  writes it early, the signal is absent and the hook blocks as today.
- **The files did not look, at the stop, the way the transcripts imply.**
  The signal was computed from transcript records (launch result, finish
  notification, last record time), not from the files as they stood. If
  the client writes a subagent's records late, a running developer could
  look older than 60 seconds; that errs toward blocking.
- **The classification rule is wrong.** "Unowed" rests on the in-flight
  thing later making a qualifying run. A reader who holds that a GREEN
  stop is owed a run by the main session, whatever a developer does
  later, would call shape A owed.
- **The sessions on the other machine behave differently.** 90 of the 190
  rows, and 17 of shape A's 49, come from mirrored sessions whose
  on-machine subagent layout was not seen. If their meta files there lack
  `agentType` as the mirrors do, the hook finds no signal and blocks as
  today in those sessions.

## What was not checked

- A real Stop-hook input. The field list above is from the hook's own
  code, one captured `PreToolUse` input and recollection.
- The state of `run.lock` and `run.queued` at any stop.
- Whether the tree had changed between the previous gate run and an owed
  GREEN block (no tree hash was computed).
- The developer's brief in each shape-A row. Whether it "ends with the
  full gate run" was read from what the developer did, not from what it
  was asked.
- The `run:` record for four manga-translator rows (MT-176, MT-177); none
  was found in the clone read.
- Three of the 437 gate runs in the window have no end in the
  transcripts (`--fast`, made by agents in session `94e26ef2`: 11-30
  00:26, 12-03 19:24, 12-06 05:19). None is near an owed row.
- Blocks before 2026-11-30 (917 on this machine) and after
  2026-12-08T16:00Z.
- Blocks of a subagent's own stop. Only main-session rows were counted.
- What reading the signal costs the hook in processes. HARNESS-160's AC-6
  bounds it; the largest `subagents/` directory read holds 369 agents.
- The JSON was matched with regular expressions. A field moved or
  reordered by a client version would be missed; the cross-check against
  blocking-error attachments covers the count, not the classification.
- Nothing here had a second reader.

## Spike code

Not committed, not tested, not reviewed. At the time of writing it is in
`C:/Users/ryanc/AppData/Local/Temp/claude/s/856790151217/scratchpad/h159/`,
a session scratch directory that routine cleanup may remove:
`extract.awk` (the counting rule), `events6.awk` and `runkind.awk`
(transcript to events, and full / fast / partial for a gate command),
`table5.awk` (the classification), `md.awk` (the table above),
`rerun6.sh`, `blocks.tsv` and `rows.tsv`. The method above is enough to
write them again.

## Stories filed

None. HARNESS-160 already exists and now carries the shape and the
signal (its Contract C-1 and C-2, and criteria AC-1 to AC-5).

Seen and not cut into stories; each is the user's call:

- The forced `--fast` in GREEN when the code has not changed since the
  last run: 8 of the 9 GREEN owed rows by the orchestrator's own account,
  42 to 57 minutes each in manga-translator.
- The first 5 seconds after a gate run is called, before `run.lock`
  exists: 19 blocks on hooks that read the lock.
- Subagents that never get `"finished":true` (2 of 684).
