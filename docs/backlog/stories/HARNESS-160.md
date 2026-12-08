---
id: HARNESS-160
title: The Stop hook says rather than blocks in the shape HARNESS-159 found was never owed
slug: the-stop-hook-says-rather-than-blocks-in
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-160-the-stop-hook-says-rather-than-blocks-in
depends_on: [HARNESS-159]      # true ordering: HARNESS-159 decides whether this story exists and which shape it relaxes. It shares the floors files and VERSION with the rest of the group: collisions, which touches: declares
touches: [.claude/hooks/gate-reminder.sh, .claude/tests/gate-reminder.test.sh, .claude/tests/gate-reminder-blocks.tsv, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gate-reminder suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 11
(evidence CY2-2, HK2-6): the Stop hook says rather than blocks while the
orchestrator waits on its own background dispatch in GREEN.

**This story was conditional; HARNESS-159 came out (B).** The spike
(`docs/wiki/audits/stop-hook-blocks-2026-12-08.md`, `## Decided`) read
190 blocks from 2026-11-30 to 2026-12-08T16:00Z: 172 unowed, 18 owed, 0
undetermined. It named one shape and one signal, and the criteria below
now carry both:

- **The shape (the document's shapes A and C):** the story is in GREEN,
  the hook's text is "The last gate run for story <ID> happened before
  the story entered GREEN", and a `feature-developer` subagent this
  session launched in the background after the story entered GREEN has
  not finished and is still writing.
- **The signal ("a fresh unfinished developer"):** in
  `<transcript_path minus .jsonl>/subagents/` there is an
  `agent-<id>.meta.json` that says `"agentType":"feature-developer"` and
  does not hold `"finished":true`, whose `agent-<id>.jsonl` was last
  modified no more than 60 seconds ago and whose first record is
  timestamped after the story entered GREEN.

It was present in 47 of shape A's 49 blocks and in 0 of the 18 owed ones.
GATES is not relaxed: the spike found GATES rows that pass the same test
and did not name them, and put that to the user. **The user decided on
2026-12-08: GREEN only.** GATES blocks as it does today (AC-4), and "the
relaxed phase" in AC-6 is GREEN and no other.

**What the hook does today.** `.claude/hooks/gate-reminder.sh` blocks a
stop in GREEN or GATES when no gate run has been recorded since the story
entered the phase. A block forces one more main-session turn. Since
HARNESS-135 the orchestrator starts GREEN's developer in the background and
ends its turn to wait; the hook then blocks, although the dispatch it is
waiting for closes with the full gate run.

**What must not change.** The hook is a reminder; `check-boundaries.sh` and
GATES' own `attest.sh check` are the enforcement, and neither is touched.
But the reminder has caught real omissions, so "it is only a reminder" is
not the safety argument here. The argument is the criteria: every case
HARNESS-159 found owed still blocks, each pinned by a test (AC-1), and any
doubt about the signal blocks (AC-3).

**Per-call cost.** The Stop hook runs at the end of every turn. Outside
GREEN and GATES it must start exactly the processes it starts today, and
in the relaxed phase at most three more (AC-6).

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh gate-reminder`, and CI runs every suite on the
PR.

## Acceptance criteria

- **AC-1 (every owed case still blocks)** — Given each owed case of
  Contract C-2, one test per case, when the hook runs, then it prints
  `{"decision":"block",...}` with the reason text it prints today, byte for
  byte. The cases are at least: GREEN with no gate stamp and no
  `subagents/` directory; GREEN with a stamp older than the phase and no
  unfinished developer; GREEN with a stamp older than the phase where the
  only unfinished subagent stopped writing long ago; GATES with a stamp
  older than the phase and a tree that moved; GATES with a partial run.
  Every assertion the `gate-reminder` suite has today (floor 79) still
  runs and passes unchanged. *Control:* DV-1.
- **AC-2 (a fresh unfinished developer in GREEN is said, not blocked)** —
  Given a story in GREEN whose stamp is older than the phase, and the
  signal of Contract C-1 present (a `feature-developer` meta file without
  `"finished":true`, its transcript modified within 60 seconds and begun
  after the story entered GREEN), when the hook runs, then it prints
  `{"continue":true,"systemMessage":...}` and no `decision`, and the
  message is the block's own text followed by one sentence naming the
  developer still running (its agent id and description) and that its
  gate run's record lands in the story when it ends. *Control:* the same
  state with the meta file's `"finished":true` put back prints the block.
- **AC-3 (any doubt blocks)** — Given the state of AC-2 with one fact in
  doubt, when the hook runs, then it blocks exactly as today. One test
  per doubt: the meta file holds `"finished":true`; the transcript was
  last modified more than 60 seconds ago; the transcript's first record
  is older than the story's entry into GREEN; the meta file's `agentType`
  is not `feature-developer`, or is absent; the meta file is unreadable
  or is not JSON; the transcript file is missing; the hook's input
  carries no `transcript_path`, or one whose `subagents/` directory does
  not exist; the unfinished developer is in another session's
  `subagents/` directory. *Control:* each of those fixtures, with the one
  doubt repaired, prints the message of AC-2.
- **AC-4 (GREEN's "before the phase" text and nothing else)** — Given the
  signal present in GATES with either GATES text, or in GREEN with the
  "has not been run ... at all" text, when the hook runs, then it blocks
  as today. *Control:* the same subagent fixture in GREEN with a stamp
  older than the phase prints the message.
- **AC-5 (replay)** — Given `.claude/tests/gate-reminder-blocks.tsv`, one
  row per block HARNESS-159 classified (phase, text, stamp state, signal
  state, class), when the suite builds each row's state as a fixture with
  no `run.lock` and runs the hook, then every `owed` row blocks, every
  GREEN row whose signal state is present is said, and every other row
  blocks. The row count is 190: 18 `owed`, 172 `unowed`, no
  `undetermined`. No `owed` row has the signal present. *Control:* a row
  whose class is flipped from `owed` to `unowed` fails.
- **AC-6 (what it costs per stop)** — Given the hook traced with `set -x`,
  when no story is active, or the story is in PLANNED, RED, REVIEW or
  DONE, then it starts exactly the processes it starts on the baseline
  commit; in a relaxed phase it starts at most three more. *Control:* a
  variant that reads the signal before the phase test starts more
  processes with no story active, and the assertion fails.

## Contract

**Writes:** `.claude/hooks/gate-reminder.sh`, `.claude/tests/gate-reminder.test.sh`, `.claude/tests/gate-reminder-blocks.tsv`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen once the story
leaves PLANNED; this section is not.

**C-1. The shape and the signal.** From HARNESS-159's `## Decided`, in
its words. *Shape:* GREEN; the text "The last gate run for story <ID>
happened before the story entered GREEN"; a background
`feature-developer` of this session, launched after the story entered
GREEN, not finished and still writing. *Signal:* in
`<transcript_path minus .jsonl>/subagents/`, a pair
`agent-<id>.meta.json` / `agent-<id>.jsonl` where (1) the meta says
`"agentType":"feature-developer"`, (2) the meta does not hold
`"finished":true`, (3) the `.jsonl` was last modified no more than 60
seconds ago, (4) the `.jsonl`'s first record is timestamped after the
story entered GREEN. One such pair is enough.

What the spike found about those files, which RED builds fixtures from:
`"finished":true` is written into the meta when the agent ends (681 of
684 local meta files have it; the 3 without were one running agent and
two that never ended); the `.jsonl`'s modification time is the time of
its last record; a real meta file is one line of JSON, for example
`{"agentType":"feature-developer","isBuiltIn":false,"description":"CAL-121 GREEN: make tests pass","toolUseId":"toolu_...","spawnDepth":1,"requestShape":"background","requestNonInteractive":true,"model":"opus","pickedEffortModel":"claude-opus-5-5","finished":true}`;
each transcript record carries `"timestamp":"<ISO UTC>"`. `transcript_path`
comes from the hook's JSON input, beside the `stop_hook_active` the hook
already reads. 60 seconds is a margin: the largest gap measured in a
shape-A row was 9 seconds. Which time the hook takes as "the story
entered GREEN" is the one it already compares the gate stamp against. No
real Stop input was captured by the spike; RED says what it relied on.

Not acceptable, as before: a marker the orchestrator writes to say it is
waiting. The hook's header already records why a hook "cleared by prose
it cannot read" was removed, and a hook cleared by a file an agent writes
at will is the same thing. `run.queued` is not a signal either: a queued
run already holds `run.lock`, which the hook reads today.

**C-2. The owed cases.** From HARNESS-159's table (row numbers are that
table's); each line is one test of AC-1.

- GREEN, no gate stamp, no `subagents/` directory. No row in the window
  (the "not run at all" text never fired); kept because it is the hook's
  first block.
- GREEN, stamp older than the phase, no unfinished developer: rows 8, 29,
  77, 91, 145, 158, 185.
- GREEN, stamp older than the phase, the only unfinished subagent silent
  for days (`a9b887cc`, never finished): rows 15, 43.
- GATES, stamp older than the phase, tree moved, nothing in flight: rows
  14, 32, 116, 127, 134, 135, 149. Rows 116, 134 and 149 stopped with a
  mutation active; the hook's state is the same.
- GATES, stamp older than the phase, only a partial run called: row 19.
  With that run's `run.lock` present the existing in-flight branch says,
  with its partial-run sentence, and that is unchanged; with no lock it
  blocks.
- GATES, the last run partial, nothing in flight: row 188.

**C-3. Where the change goes, and its signatures.** All in
`.claude/hooks/gate-reminder.sh`; `lib.sh` is not touched.

- **New function `developer_still_running`** - no arguments, defined
  directly after `gate_run_in_flight` and in its form: returns 0 only when
  every fact of C-1 checks out for at least one pair, 1 on any doubt. On 0
  it has set two globals, as `gate_run_in_flight` sets `INFLIGHT_*`:
  `DEV_ID` (the `<id>` of `agent-<id>.meta.json`, whole) and
  `DEV_DESCRIPTION` (C-6). When several pairs qualify, the first in glob
  order is named. It does **not** test the phase or the text itself: the
  call site does (below), and AC-6's control depends on that - a variant
  that calls it before the phase test must start processes.
- **`block` gains an optional second argument:** `block <text> [<kind>]`.
  The only kind is `before-phase`, passed by the one call that prints "The
  last gate run for story ... happened before the story entered ${PHASE}"
  (line 172 today). The other two calls (lines 135 and 179) pass one
  argument, as now.
- **The new branch is third in `block()`**, after the `gate_run_in_flight`
  branch and the `OTHER_SESSION` branch and directly before the `printf`
  that blocks, so both existing "said" branches keep their precedence and
  their text:

      if [ "$PHASE" = GREEN ] && [ "${2:-}" = before-phase ] && developer_still_running; then
        warn "$1

      <the sentence of C-6>"
      fi

- The phase test on line 39 stays where it is, first. The three block
  texts do not change by a byte.
- The new function is builtins and at most three external commands, with
  no pipeline: `check-sigpipe.sh` and `check-grep-count.sh` judge this file
  (`sigpipe.test.sh` also pins `stamp_value` as defined exactly once at
  column 0; leave it so).

**C-4. Baselines (measured on `ad7e725`, release 166, 2026-12-08, Git Bash
on Windows, with `traced_bash` and `trace_externals` from
`.claude/tests/_lib.sh` over the hook, `lib.sh` and `scripts/run-lock.sh`).**
HARNESS-147 merged before this and changed neither number.

- `gate-reminder` floor: 79, `floors.conf` line 49; the same number in
  `floors.test.sh`'s `COUNTS` table, line 151. A raised floor is raised in
  both, in one commit, with a comment block at the end of `floors.conf` in
  the form of the ones there.
- External processes per stop:

  | State | Processes | Which |
  |---|---|---|
  | no story; PLANNED; RED; REVIEW; DONE | 3 | `cat`, `dirname`, `grep` |
  | GREEN, no stamp (blocks, "at all") | 6 | + `dirname`, `git`, `awk` |
  | GREEN, stamp older than the phase (blocks, "before") | 6 | the same |
  | GATES, no stamp | 6 | the same |
  | GATES, stamp older, `FULL=yes`, no `TREE` | 8 | + 2 `awk` |
  | GATES, stamp older, `FULL=no` | 7 | + 1 `awk` |
  | GATES, stamp newer, `FULL=no` (blocks, "partial") | 7 | + 1 `awk` |

  RED re-measures on the baseline and pins what it measures; if a number
  differs on Linux CI, RED pins per-state equality with a baseline copy of
  the hook rather than a literal.
- **What AC-6 binds, given GREEN only.** Exactly the baseline: no story,
  PLANNED, RED, REVIEW, DONE (AC-6's words) **and every GATES state above**
  (this Contract: the function is never reached in GATES). At most three
  more: every GREEN state, signal present or in doubt. The count in GREEN
  must not grow with the number of pairs in `subagents/`: one pair and
  three pairs cost the same.
- **AC-6's control runs in the suite.** It builds a variant of the hook in
  a temporary directory beside a copy of `lib.sh`: the text of
  `developer_still_running` (from its `name() {` line to the closing `}` at
  column 0) and a call to it, inserted directly before the `case "$PHASE"`
  line. With no story active and a signal-present fixture in the input's
  `transcript_path`, the variant's count is greater than 3, and the
  "exactly the baseline" assertion run over the variant fails. In RED the
  function does not exist, so the variant equals the baseline and the
  control is red; that is the RED.

**C-5. How each fact is read (the semantics behind every number).** GREEN
may reach the same answers another way inside C-4's bound; the answers
are fixed.

- **`transcript_path`,** in `phase-guard.sh`'s form (line 105):
  `if json_plain transcript_path; then tp=$__json_plain; else
  tp="$(json_get_string transcript_path || true)"; fi`. `json_plain` costs
  no process and declines a value holding a backslash, so a Windows path
  (`"C:\\Users\\..."`) costs the one `awk` of `json_get_string` and a POSIX
  path costs none. Measured: Git Bash accepts the decoded `C:\Users\...`
  form as it stands for `[ -d ]`, a glob, `read <` and `stat`; do not
  rewrite the separators. Empty, or not ending in `.jsonl`, is a doubt.
  The directory is `${tp%.jsonl}/subagents`; not a directory is a doubt.
- **The meta file** is read with the `read` builtin, first line only. A
  real one has **no trailing newline** (measured: `wc -l` gives 0), so
  `read` returns non-zero with the line filled: `IFS= read -r meta < "$m"
  || [ -n "$meta" ]`. It counts as readable JSON when that line, less a
  trailing CR, begins with `{` and ends with `}`; anything else (empty,
  a directory, more than one line, no braces) is a doubt. Condition 1 is
  the literal `"agentType":"feature-developer"` in it. Condition 2 is that
  the string `"finished"` occurs **nowhere** in it: measured over 2,039
  local meta files, the 12 without `"finished":true` have no `finished`
  key at all, so a `"finished": true` with a space, or a `false`, is a
  doubt and blocks.
- **"The story entered GREEN"** is the modification time of `$STATE_FILE`
  (`.claude/state/current-story.env`, written by `phase.sh set`), in whole
  seconds: the same file the hook already compares the stamp against with
  `[ ! "$GATE_STAMP" -nt "$STATE_FILE" ]`. No other clock.
- **Modification times** come from one `stat -c %Y -- "$STATE_FILE"
  <every candidate .jsonl>`: one process for all of them, epoch seconds,
  one per line in argument order. Not `date -r`, which takes one file per
  process. Only a `.jsonl` that exists (`[ -f ]`) is passed; a missing one
  is that pair's doubt. A non-zero status from `stat`, or a line count
  other than the argument count, is a doubt for every pair (BSD `stat` has
  no `-c`: stock macOS blocks as today).
- **Now** is `printf -v now '%(%s)T' -1`, a builtin (bash 4.2 or later;
  Git Bash here is 5.3). A result that is not all digits is a doubt.
- **Condition 3:** `age = now - mtime` of the `.jsonl`; the signal needs
  `0 <= age <= 60`. 60 is inclusive; a negative age is a doubt.
- **Condition 4:** the `.jsonl`'s first line, read with `read`, holds
  `"timestamp":"YYYY-MM-DDTHH:MM:SS` followed by `Z` or by `.` digits `Z`
  (a real first record: `"timestamp":"2026-11-27T00:47:12.117Z"`, after
  the prompt; an escaped `\"timestamp\":\"` inside the prompt does not
  match the literal). Its first 19 characters are compared, as UTC whole
  seconds, with the state file's time rendered by the builtin
  `TZ=UTC0 printf -v s '%(%Y-%m-%dT%H:%M:%S)T' "$state_epoch"` (measured
  equal to `date -u -r`). Compare as numbers with the non-digits removed,
  not with `[[ > ]]`, which follows the locale. The signal needs the
  record **strictly later**; the same second is a doubt (truncation: only
  strictly later proves the record followed the phase change). No
  timestamp, or one of another shape, is a doubt.
- **Order, for the cost:** conditions 1 and 2 and the first line of each
  `.jsonl` are read with builtins first; with no candidate left the
  function returns 1 having started nothing but the possible `awk`. Then
  one `stat`. That is at most 2 processes on Windows and 1 on Linux, inside
  AC-6's 3.
- **Fixtures, so the suite does not race the clock.** The existing cases
  put the state file at 2021-01-01 (`phase_moved`); a first record "after"
  can be any later date and the `.jsonl`'s own mtime is what must be
  recent. Use a margin of 20 seconds or more on each side of 60 (for
  example 30 and 120 seconds old), never 59 and 61. One pair of tests pins
  the UTC conversion: the state file set to a known UTC instant, a first
  record 30 seconds after it (said) and 30 seconds before it (blocks), the
  hook run with `TZ=XXX6` in its environment so the pair discriminates on
  a UTC CI runner too. One test sends `transcript_path` with JSON-escaped
  slashes (`"\/tmp\/...\/s.jsonl"`), which is valid JSON on both platforms
  and takes the `json_get_string` path. "Unreadable" in AC-3 is tested as
  an empty meta file and as a meta path that is a directory: `chmod 000`
  does not stop a read on Git Bash (measured) or for root.

**C-6. The message of AC-2.** `warn` with the block's text, a blank line,
and this one sentence, exactly:

    Said rather than enforced: feature-developer ${DEV_ID} (${DEV_DESCRIPTION}) is still running in this session, launched after story ${STORY_ID} entered GREEN, and the record of its closing gate run lands in the story when it ends.

`DEV_DESCRIPTION` is the meta's `"description":"` value up to the next
`"`. With no such key, an empty value, or a backslash in the value, it is
the two words `no description`. `warn` escapes it. The output is
`{"continue":true,"systemMessage":"..."}` and holds no `decision`. AC-1
and AC-2 compare the hook's whole output line with a literal written in
the suite, not with text the suite takes from the hook.

**C-7. The replay table, `.claude/tests/gate-reminder-blocks.tsv`.**
Tab-separated, LF line ends, one header line and then 190 rows in the
document's order:

    row	phase	text	stamp	signal	class

| Column | Values | From the document's full table |
|---|---|---|
| `row` | 1 to 190 | `#` |
| `phase` | `GREEN`, `GATES` | `phase` |
| `text` | `before`, `partial` | `text` |
| `stamp` | `older`, `partial` | **not a column there; derived from `text`**: `before` gives `older`, `partial` gives `partial` |
| `signal` | `present`, `stale`, `other`, `none` | `in flight at the stop`, by the rule below |
| `class` | `owed`, `unowed` | `class`, first word (`O1`, `U2` dropped) |

The `signal` rule, first match wins. `present`: an item "`<id>`
feature-developer, launched Ns before, last record Ms before" with M of 60
or less. `stale`: a `feature-developer` item with M over 60 or "unfinished,
silent for"; **and rows 14, 15, 32, 43, 127 and 135**, whose table cell
says "nothing" but which "The owed rows" says had `a9b887cc` unfinished
and silent since 2026-11-28. `other`: an item for any other agent type.
`none`: the rest ("nothing", or only a run the main session called).

What the fixture is for each value, built in the `subagents/` directory of
the `transcript_path` the suite sends, with no `run.lock`:

| Value | Fixture |
|---|---|
| `stamp` `older` | a stamp older than the state file, `FULL=yes`, no `TREE=` line (the existing `stamp_run pass` then `phase_moved`) |
| `stamp` `partial` | a stamp newer than the state file, `FULL=no` |
| `signal` `present` | one unfinished `feature-developer` pair, `.jsonl` modified now, first record after the state file |
| `signal` `stale` | the same pair with the `.jsonl` last modified long ago |
| `signal` `other` | one unfinished `test-developer` pair, `.jsonl` modified now |
| `signal` `none` | one `feature-developer` pair whose meta holds `"finished":true`, `.jsonl` modified now |

Derived from the document at PLANNED with that rule, and the tallies the
suite must find (13 lines, 190 rows):

| Rows | phase | text | stamp | signal | class | hook |
|---|---|---|---|---|---|---|
| 51 | GREEN | before | older | present | unowed | says |
| 16 | GREEN | before | older | none | unowed | blocks |
| 2 | GREEN | before | older | other | unowed | blocks (36, 38) |
| 2 | GREEN | before | older | stale | unowed | blocks (94, 95) |
| 7 | GREEN | before | older | none | owed | blocks |
| 2 | GREEN | before | older | stale | owed | blocks (15, 43) |
| 97 | GATES | before | older | present | unowed | blocks |
| 1 | GATES | before | older | stale | unowed | blocks (13) |
| 1 | GATES | before | older | none | unowed | blocks |
| 4 | GATES | before | older | none | owed | blocks |
| 4 | GATES | before | older | stale | owed | blocks (14, 32, 127, 135) |
| 2 | GATES | partial | partial | present | unowed | blocks |
| 1 | GATES | partial | partial | none | owed | blocks (188) |

So: 190 rows, 18 `owed`, 172 `unowed`, 51 said, 139 blocked, no `owed`
row `present`. The 51 are shape A's 47 and shape C's 4.

How the suite reads it. A function `replay_table <tsv>` does the whole
check on the file it is given and reports each failure: the header; 190
rows; every value one of those above; `stamp` agreeing with `text`; 18 and
172; no `owed` row `present`; and each row's outcome - said if and only
if `GREEN`, `before` and `present`, blocked otherwise, with the text its
`text` column names. The four columns fix the fixture, so the hook is run
**once per distinct `(phase, text, stamp, signal)`**, 9 states here, and
each row is judged against its state's output: 190 runs of the same 9
fixtures would be the same 9 tests. AC-5's control is `replay_table` on a
copy with one `owed` row's class changed to `unowed`: it must fail, on
the 18 and 172 (the row's outcome does not change, so the count is what
catches it).

**What the document cannot give, said plainly.** (1) There is no stamp
column; it follows from the text. (2) Condition 4 per row: the table has
"launched Ns before" but not when the story entered GREEN. The document
says it held in all 49 of shape A and was **not checked** for shape C's 4
rows; the fixture gives every `present` row a first record after the
state file, so those 4 are said on the document's reading that they are
"the same state a little later". (3) A never-finished agent is not in the
per-row cell: `a9b887cc` is recovered from the prose for six owed rows,
and `aef78194`, silent in "12 unowed rows", is not recoverable because the
document does not number them. Those rows are `present`, `other` or
`none` here; none of the three outcomes changes with a silent pair added.
(4) `a9b887cc`'s agent type is not stated; `stale` treats it as a
`feature-developer`, the case nearest to being said.

**C-8. Oracle partition.** Every criterion is **mechanical**: pin the JSON
and the texts exactly. C-1, C-2 and the replay table's classes are
**settled** by HARNESS-159: read them out, do not re-classify. C-4's
numbers and C-7's tallies are **measured** here and re-read by RED.

**C-9. Callers of every changed signature.** One existing function
changes: `block`, from `block <text>` to `block <text> [<kind>]`. Its
callers, all in `.claude/hooks/gate-reminder.sh` (`grep -n 'block "'`):
line 135 ("at all", unchanged), line 172 ("before", gains `before-phase`),
line 179 ("partial", unchanged). No suite calls it: the suites run the
hook as a process (`gate-reminder.test.sh`'s `hook`, `attest.test.sh`'s
`hook134`, line 2370), and `sigpipe.test.sh` extracts only `stamp_value`.
`warn`, `gate_run_in_flight`, `stamp_value` and `full_run_stands` keep
their signatures. The hook's interface is its stdin, which gains one field
it reads (`transcript_path`) and loses none: `settings.json` line 64 and
`doctor.sh` line 122 name the file and need no change. **RED's handoff
states that this list was checked against the tree as RED found it.**

## Deferred verifications

**DV-1. The relaxation made unconditional.** With the new function made to
return 0 always (the signal check skipped), AC-1's owed-case tests and
AC-5's `owed` rows **must** fail: the hook says where it must block. RED
cannot run this: the function does not exist in RED. It is the defect this
story could introduce, put back. **Owner: GATES.** Through `bash
scripts/mutate.sh .claude/hooks/gate-reminder.sh '<expression>' -- bash
scripts/selftest.sh gate-reminder`. Paste the failing assertions and the
restore line.

**DV-2. A real block, replayed.** Take one `owed` and one `unowed` block
from HARNESS-159's table, rebuild each state by hand from its transcript
(not from the `.tsv`), and run the real hook on it: the first **must**
block and the second must be said. RED cannot run this: the hook is
unchanged in RED. **Owner: GATES.** Paste both outputs. Not a mutation. The rows: owed row
185 (CAL-125, 2026-12-08T02:45:33Z, nothing in flight) and unowed row 190
(CAL-121, 2026-12-08T15:47:55Z, developer `a637ac1a`), both session
`e902d1c0`, a local session whose meta files carry `agentType` (the
`ssh-*` mirrors do not). Real, copied: the developer's meta line with
`"finished":true` taken out (its state at the stop), its `.jsonl`'s first
record, and the time of the story's last `phase.sh set` before the block,
put on the state file. Necessarily made up: the `.jsonl`'s modification
time, set 1 second before the run, because the hook reads the clock. Say
in the paste which was which. If row 190 blocks, the signal as C-5 reads
it does not match a real file, and that goes back to RED.

**DV-3. The files exist where the hook looks, on this runtime.** No real
Stop input was captured, so every test here feeds the hook a
`transcript_path` the suite made up. In the session that ran this story,
`<its own transcript minus .jsonl>/subagents/` **must** hold the meta file
of the GREEN developer it dispatched, one line, with
`"agentType":"feature-developer"` and `"finished":true`, beside a `.jsonl`
whose first line holds `"timestamp":"`. Found with `grep -l HARNESS-160`
over `~/.claude/projects/*/*/subagents/agent-*.meta.json`. RED cannot run
this: the developer has not been dispatched. **Owner: GATES** (the
orchestrator, which is the session in question). Paste the meta line with
the description left in and the `toolUseId` cut. If the file is missing,
or has no `agentType`, the hook can never say on this runtime and blocks
as today: no block is lost, but the story delivers nothing, and that goes
to the user before REVIEW. What this does not show is that the Stop
input's `transcript_path` names that session file; that rests on the
runtime's documentation and on HARNESS-161's probe G, which captured the
field on a `PreToolUse` input, and its failure is the same safe one.

Budget (`rules.md`, "Mutation work per story"): DV-1 only. DV-2 and DV-3
are not mutations.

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

Planned by `bash scripts/plan.sh write HARNESS-160` from `.claude/harness/models.conf`.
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
- PLANNED, the checklist (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; dispatched by the session running the story, and no override was stated in its brief. It pinned the Contract (C-3 to C-9), added DV-3 and ran `plan.sh write`.
## Out of scope

- **Anything on outcome (A).** Then this story is deleted, not narrowed.
- **The three block texts, the two existing "said" branches, the notes the
  hook says without blocking.**
- **`check-boundaries.sh` and the procedure's own checks.** Unchanged.
- **The `inject-state` hook.**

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
- **The criteria were completed on 2026-12-08 from HARNESS-159's
  `## Decided` (outcome B)**, by the spike's own `lead-po` dispatch
  (planned on `fable`, resolved `claude-fable-5-2`), while this story was
  PLANNED with no `## Amendments` entry. AC-1 to AC-5, Contract C-1 and
  C-2 and the Context now name the shape and the signal. AC-6 is as it
  was. `depends_on` makes `phase.sh` refuse the start until HARNESS-159 is
  DONE.
- **GATES: decided by the user on 2026-12-08, GREEN only.** The spike
  found the same signal in 99 of 100 unowed GATES rows with a developer
  running and in no owed row; the user chose not to name them, so AC-4
  (GATES blocks as today) stands.
- **The saving.** 47 of the 190 blocks in the window had the shape with
  the signal, 7 of the 15 on release 152 or later. The audit's estimate
  was about 1.6 forced turns per story at most (HK2-6). Three of the 47
  forced turns ran a redundant `--fast`. Whether that is worth the story
  is the user's call.
- The replay table's rows come from the document's full table. Its
  "in flight at the stop" column gives each developer's last-record age;
  the signal state is present when that is 60 seconds or less and the
  agent is a `feature-developer`.
- **PLANNED, 2026-12-08 (the checklist, before RED).** No criterion
  changed. The Context now says the user decided GREEN only. The
  Contract gained: the function name, `block`'s second argument and
  the branch's place (C-3); baselines re-measured on `ad7e725` after
  HARNESS-147 - floor 79 on line 49 and 3 and 6 processes all hold,
  and GATES is 6 to 8 by state (C-4); how each fact is read and why
  (C-5); the AC-2 sentence (C-6); the `.tsv` format, the derivation
  rule, the 13 tallies and what the document cannot give (C-7); the
  callers of `block` (C-9). DV-2 names its rows; DV-3 is new.
- **Readings pinned in the Contract rather than in the criteria,
  reported to the orchestrator for the user:** AC-6 does not name
  GATES, and C-4 holds it at the baseline; AC-3's "unreadable" is
  an empty file or a directory, and "not JSON" is a first line
  without `{` ... `}`; AC-5 runs the hook once per distinct state, 9,
  not 190 times, and its control fails on the 18 and 172.
- **The gate.** Every gate in `project.conf` is unconfigured
  (`gates.sh --list`), so none can be put in `required_gates`. The
  suite `gate-reminder` judges the artifact; CI runs every suite
  (`gates.yml`, `bash scripts/selftest.sh`). `floors`, `attest` and
  `sigpipe` also name the hook or the floors file. Every path this
  story writes classifies as `harness`, so the phase lock permits
  them in every phase: RED writing only the suite and the `.tsv`, and
  GREEN only the hook, is kept by the agents, not by the lock.
- No epic, so no done-when to check.
- **The user approved the three readings the PLANNED checklist pinned,
  2026-12-08, before RED:** AC-6 holds GATES at exactly the baseline
  (C-4); AC-3's "unreadable or not JSON" is an empty meta file or a
  directory, a first line not `{...}`, and any `"finished"` key is a
  doubt (C-5); AC-5 runs the hook once per distinct state, 9 runs, and
  judges all 190 rows against them (C-7). No criterion text changed.
