---
id: HARNESS-160
title: The Stop hook says rather than blocks in the shape HARNESS-159 found was never owed
slug: the-stop-hook-says-rather-than-blocks-in
epic: 
type: feature
status: in-review
phase: REVIEW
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
  *Amended in RED (2026-12-08, test-developer):* "no story active" for the
  control is a state file that exists and declares no story (empty, so
  `load_state` gives `IDLE`), not an absent one, and the no-story baseline
  is pinned at 3 for both. Reason: C-5 makes a missing state file a doubt,
  and a function that tests `[ -f "$STATE_FILE" ]` before it reads
  `transcript_path` is legal under C-5 but would start nothing with no
  state file, so the control would stop discriminating for a reason that
  has nothing to do with where the call sits. With the file present the
  function has a clock to read and must reach its `stat`. The control's
  input sends a POSIX `transcript_path`, so the `stat` is the cost it
  measures, not `json_get_string`'s `awk`.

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

**DV-1 result (GATES, 2026-12-09, orchestrator).** Mutation: the first
line of `developer_still_running` made `{ DEV_ID=mutant;
DEV_DESCRIPTION=mutant; return 0` (the names set, so `set -u` does not
kill `warn` for the wrong reason). 57 of 160 red. Every GREEN owed case
of AC-1 went red (rows 8, 29, 77, 91, 145, 158, 185; rows 15, 43), and so
did AC-5's replay (owed rows said). AC-1's GATES owed cases stayed green,
as they must: the branch is reached only in GREEN with the before-phase
text, so this mutation cannot reach them; AC-4 and AC-6 pin that half.
Restored, verified byte for byte; `mutate.sh --check` clean.

    $ bash scripts/mutate.sh .claude/hooks/gate-reminder.sh 's/^developer_still_running() {$/developer_still_running() { DEV_ID=mutant; DEV_DESCRIPTION=mutant; return 0/' -- bash scripts/selftest.sh gate-reminder
        FAIL AC-1: GREEN, stamp older than the phase, the only developer finished, blocks (rows 8, 29, 77, 91, 145, 158, 185)
        FAIL AC-1: GREEN, stamp older, the only unfinished subagent silent for days, blocks (rows 15, 43)
        FAIL AC-2 control: the same state with "finished":true put back blocks
        FAIL AC-3: the meta holds "finished":true blocks
        FAIL AC-3: the transcript last modified 120 s ago blocks
        FAIL AC-5: every owed row blocks, every GREEN before present row is said, every other row blocks
        FAIL AC-5: and replay_table exits 0 over the real table
        (... 50 more FAIL lines, every "said" case naming `mutant`; full log kept locally)
    gate-reminder: 103 passed, 57 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .../.claude_hooks_gate-reminder.sh.20261209T033155Z.1622111.bak) ===
      114: developer_still_running() {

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

**DV-2 result (GATES, 2026-12-09, orchestrator).** Both rebuilt from
session `e902d1c0` (`D--clean-calendar`) into a `make_fixture` repo, GREEN,
a passing full stamp older than the state file, no `run.lock`. REAL,
copied: each meta line (row 190's with `,"finished":true` taken out, its
state at the stop; row 185's developer `a90efc8f`, the latest
`feature-developer` before that stop, finished at 01:16:45Z, kept as is),
each `.jsonl`'s first record, and the state file's time = the transcript
time of the story's last `phase.sh set` before the block (CAL-125 GREEN
02:45:09Z; CAL-121 GREEN 15:47:42Z). Row 185's `.jsonl` mtime is its real
one. MADE UP: row 190's `.jsonl` mtime, set 1 s before the run. Row 185
blocks; row 190 is said, naming the real developer. A first run while
DV-1's mutant was in the tree said for both and was discarded.

    == row 185 (owed, CAL-125, block 2026-12-08T02:45:33Z)
    state mtime (UTC): 2026-12-08T02:45:09Z; meta: {"agentType":"feature-developer",...,"description":"CAL-125 GATES: diff review finding 2",...,"finished":true}
    first record: "timestamp":"2026-12-08T01:15:57.377Z"; jsonl mtime (UTC): 2026-12-08T01:16:45Z
    {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, ...
    == row 190 (unowed, CAL-121, block 2026-12-08T15:47:55Z)
    state mtime (UTC): 2026-12-08T15:47:42Z; meta: {"agentType":"feature-developer",...,"description":"CAL-121 GREEN return 3 (R-3 fix)",...,"pickedEffortModel":"claude-opus-5-5"}
    first record: "timestamp":"2026-12-08T15:47:52.796Z"; jsonl mtime (UTC): 2026-12-09T03:38:22Z
    {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GREEN, ...
    Said rather than enforced: feature-developer a637ac1a157f2d511 (CAL-121 GREEN return 3 (R-3 fix)) is still running in this session, launched after story T-1 entered GREEN, and the record of its closing gate run lands in the story when it ends.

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

**DV-3 result (GATES, 2026-12-09, orchestrator).** Holds. This session's
own directory (`D--agentic-dev-harness-HARNESS-159/049bd074-.../subagents/`)
holds the GREEN developer's meta, one line, `agentType` and `finished`
present, beside a `.jsonl` whose first line carries `"timestamp":"`
(`toolUseId` cut):

    $ grep -l HARNESS-160 ~/.claude/projects/*/*/subagents/agent-*.meta.json
    D--agentic-dev-harness-HARNESS-159/049bd074-87d3-4d68-ba50-9cf341c7032c/subagents/agent-a1414459e6f6683f9.meta.json
    {"agentType":"feature-developer","isBuiltIn":false,"description":"HARNESS-160 GREEN implementation","spawnDepth":1,"requestShape":"background","requestNonInteractive":true,"model":"opus","pickedEffortModel":"claude-opus-5-5","finished":true}
    "timestamp":"2026-12-08T23:38:48.389Z"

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
- RED (2026-12-08): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief. The orchestrator checked both runs with `attest.sh check`: `fresh` for each, the suite `exit: 1` with 28 failures all of the "still blocks where it should say" kind, `--fast` `exit: 0` with every gate unconfigured.
- GREEN (2026-12-08): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief. Orchestrator check: `attest.sh check` `fresh` with `exit: 0` for `selftest.sh gate-reminder` (158 passed) and for `gates.sh` (every gate unconfigured), on tree `168715c3`.
- GREEN after R-2 (2026-12-09): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; carried diff review round 1, finding 1, and the finding-3 limit sentence. Orchestrator check: `fresh`, `exit: 0` for `selftest.sh gate-reminder` (166 passed) and `gates.sh`, tree `9d5abaf2`; test files untouched.
- DIFF-REVIEW round 1 (2026-12-09): `lead-po`, planned on `fable`, resolved `claude-fable-5-2`, as the dispatch reports.
- DIFF-REVIEW round 2 (2026-12-09): `lead-po`, planned on `fable`, resolved `claude-fable-5-2`, as the dispatch reports.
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

One level: the hook run as a process on a Stop input, exactly as the
runtime runs it, in `.claude/tests/gate-reminder.test.sh` (the suite that
already judges the hook). 79 new assertions in six describes appended
before `summary`, every one unconditional; the 79 existing assertions are
untouched. Inputs are fixture transcripts under `$TX` (a temp directory
outside the fixture repository), built with C-1's real meta shape and C-5's
rules: ages 30 s (fresh), 120 s (stale) and three days (silent), never
59/61; the TZ pair under `TZ=XXX6`; an escaped-slash `transcript_path`;
no `run.lock` anywhere in the HARNESS-160 block. Every AC-1, AC-2, AC-3 and
AC-4 assertion compares the hook's **whole output line** with a literal
written in the suite (C-6), not with text taken from the hook.

| Describe | Assertions | AC | What |
|---|---|---|---|
| AC-1 | 6 | AC-1 | C-2's six owed cases, one each, whole-line block |
| AC-2 | 13 | AC-2, C-3, C-5, C-6 | the said line; its control; three "no description" cases; glob order; escaped slashes; CRLF and LF meta endings; `...SSZ` timestamp; the UTC pair; the same second |
| AC-3 | 33 | AC-3, C-5 | every AC-3 doubt blocks, each followed by its repaired fixture said (13 doubt/repair pairs), plus C-5's extra doubts (space or `false` after `"finished"`, a future mtime, no / escaped-only / other-shaped timestamp, a path not ending `.jsonl`) |
| AC-4 | 4 | AC-4 | signal present in GATES (before, partial) and in GREEN "at all" all block; control said |
| AC-5 | 7 | AC-5, C-7 | tallies = C-7's 13 lines; owed rows = C-2's 18; 9 states; `replay_table` over the real table (output and status); its flipped-copy control (status, and exactly the count line) |
| AC-6 | 16 | AC-6, C-4 | traced counts: no story (absent and empty state file), PLANNED, RED, REVIEW, DONE exactly 3; GATES' four states exactly 6/8/7/7; GREEN's four states at most 9; one pair = three pairs; the variant control |

The replay table `.claude/tests/gate-reminder-blocks.tsv` was read out of
`docs/wiki/audits/stop-hook-blocks-2026-12-08.md`'s full table by C-7's
rule (cells parsed by `|`, class first word, `signal` by first match, the
six `a9b887cc` rows from the prose); its tallies came out equal to C-7's
thirteen lines with no row re-classified.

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

Written by the test-developer, 2026-12-08, planned on `opus`, resolved
Opus 5.5 (`claude-opus-5-5`); no override in the brief.

**Command.** `bash scripts/selftest.sh gate-reminder` (about 3.5 minutes
on the Windows host; CI runs every suite). Attested runs, this tree with
the `.tsv` staged:

    bash scripts/attest.sh -- bash scripts/selftest.sh gate-reminder    (exit 1)
    tree:     adab7e09aae5bbd2ecb039158114dd8bee3accf3
    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261208T232019Z.1238253.log

    bash scripts/attest.sh -- bash scripts/gates.sh --fast              (exit 0)
    tree:     adab7e09aae5bbd2ecb039158114dd8bee3accf3
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261208T232249Z.1244069.log

`attest.sh check -- bash scripts/selftest.sh gate-reminder` reads `fresh`.
`--fast`'s shape: lint, typecheck, unit and coverage UNCONFIGURED in this
repository's `project.conf`, so it judges nothing here; the suite above is
the judge. Also run: `bash scripts/selftest.sh floors` (`9 assertions
executed, 9 declared`, passed), `bash scripts/check-sigpipe.sh` (0
findings over 70 files) and `bash scripts/check-grep-count.sh
.claude/tests/gate-reminder.test.sh` (0 findings). Timings are all from
this Windows host, local; none from CI.

**Files touched.** `.claude/tests/gate-reminder.test.sh` (79 assertions
appended before `summary`, and one `trap` line re-set to also remove `$TX`;
nothing existing edited), `.claude/tests/gate-reminder-blocks.tsv` (new,
staged with `git add` so the attested tree holds it; not committed),
`.claude/tests/floors.conf` (gate-reminder 79 -> 158, with a comment block
at the end), `.claude/tests/floors.test.sh` (`COUNTS`: gate-reminder 158),
this story (`## Contract` C-4 amended, `## Test plan`, this section). Not
touched: `.claude/hooks/gate-reminder.sh`, `.claude/harness/VERSION`.

**The failure, verbatim** (the FAIL lines of the log above; each is
followed in the log by `expected: {"continue":true,"systemMessage":...` and
`actual: {"decision":"block","reason":"The last gate run for story T-1
happened before the story entered GREEN, ...`):

    FAIL AC-2: GREEN, stamp older, a fresh unfinished feature-developer: said, naming it, and no decision
    FAIL AC-2 (C-6): a meta with no description is said with '(no description)'
    FAIL AC-2 (C-6): an empty description is said with '(no description)'
    FAIL AC-2 (C-6): a description holding a backslash is said with '(no description)'
    FAIL AC-2 (C-3): with two fresh developers, the first agent-<id> in glob order is named
    FAIL AC-2 (C-5): a transcript_path sent with escaped slashes is read and said
    FAIL AC-2 (C-5): a meta line ending CRLF is still one line of JSON, and said
    FAIL AC-2 (C-5): a meta line with a trailing newline is said
    FAIL AC-2 (C-5): a first record stamped ...SSZ with no fraction is said
    FAIL AC-2 (C-5): TZ=XXX6, a first record 30 s after the phase change in UTC is said
    FAIL AC-3 control: the meta holds "finished":true, repaired, is said
    FAIL AC-3 control: the transcript last modified 120 s ago, repaired, is said
    FAIL AC-3 control: the first record older than the phase change, repaired, is said
    FAIL AC-3 control: the meta's agentType is test-developer, repaired, is said
    FAIL AC-3 control: the meta has no agentType, repaired, is said
    FAIL AC-3 control: an empty meta file, repaired, is said
    FAIL AC-3 control: a meta path that is a directory, repaired, is said
    FAIL AC-3 control: a meta line with no braces (not JSON), repaired, is said
    FAIL AC-3 control: a meta of more than one line (not one line of JSON), repaired, is said
    FAIL AC-3 control: the developer's transcript missing, repaired, is said
    FAIL AC-3 control: an input with no transcript_path, repaired, is said
    FAIL AC-3 control: a transcript_path whose subagents/ does not exist, repaired, is said
    FAIL AC-3 control: an unfinished developer in another session's subagents/, repaired, is said
    FAIL AC-4 control: the same subagent fixture in GREEN, stamp older than the phase, is said
    FAIL AC-5: every owed row blocks, every GREEN before present row is said, every other row blocks
             (51 lines: "row N (GREEN before older present unowed): want said, the hook gave blocked before")
    FAIL AC-5: and replay_table exits 0 over the real table
    FAIL AC-5 control: and it fails on the 18 and 172, and on nothing else
             (the same 51 lines, then "count: 17 owed and 173 unowed, want 18 and 172")
    FAIL AC-6 control: a variant that reads the signal before the phase test starts more than 3 with no story active, and the baseline assertion fails on it
             the variant started exactly the baseline's 3 (developer_still_running extracted: 0 bytes)

    gate-reminder: 130 passed, 28 failed
    FAIL gate-reminder  did 130 units of work, below the floor of 158 in .claude/tests/floors.conf

**Why it is the right failure.** All 28 are one fact: the hook has no
signal reader, so every state that must be SAID still prints the "before"
block (the 51 replay rows are exactly C-7's 51 `GREEN before older
present`), and the AC-6 variant has no `developer_still_running` to insert,
so it costs the baseline's 3. Nothing failed on a fixture, a parse error, a
timeout or a missing file. All 79 pre-existing assertions pass. `gates.sh
--fast`: every gate here is unconfigured, so it passes vacuously (shape
recorded below); it is not the gate that judges this story.

**Passing on arrival, and what earns them (130 = 79 old + 51 new).** Every
new assertion that expects a BLOCK, or an exact baseline count, pins today's
behaviour and passes now: AC-1's 6, AC-2's control and the two UTC/same-second
blocks, AC-3's 20 doubt assertions, AC-4's 3 blocks, AC-5's tallies, owed
list, 9 states and the control's non-zero status, AC-6's 15 count
assertions. They are earned by **DV-1 (GATES)** - the relaxation made
unconditional must turn them red - and, before that, by the scratch
mutation table below. I did not run DV-1: the function does not exist in
RED. **I decline DV-1, DV-2 and DV-3 in writing: none is runnable in RED;
each is GATES'.**

**Per-AC test names (the describes are `HARNESS-160 AC-n: ...`).**
- AC-1: `AC-1: GREEN, no gate stamp, no subagents/ directory blocks with
  the 'at all' text`; `... the only developer finished, blocks (rows 8,
  29, 77, 91, 145, 158, 185)`; `... the only unfinished subagent silent for
  days, blocks (rows 15, 43)`; `AC-1: GATES, stamp older, the tree moved,
  nothing in flight, blocks (rows 14, 32, 116, 127, 134, 135, 149)`; `...
  only a partial run called and no run.lock, blocks (row 19)`; `AC-1:
  GATES, the last run partial, nothing in flight, blocks with the partial
  text (row 188)`. Plus every pre-existing assertion, unchanged.
- AC-2: the main said line; `AC-2 control: the same state with
  "finished":true put back blocks`; C-6's three "(no description)"; C-3's
  glob order; C-5's escaped slashes, CRLF, LF, `...SSZ`, the UTC pair and
  the same second.
- AC-3: `AC-3: <doubt> blocks` then `AC-3 control: <doubt>, repaired, is
  said` for: finished; 120 s; first record older; agentType test-developer;
  no agentType; empty meta; meta a directory; no braces; more than one
  line; transcript missing; no transcript_path; no subagents/; another
  session's. C-5 extras (doubt only): `"finished": true` with a space,
  `"finished":false`, mtime 120 s in the future, no timestamp, only an
  escaped timestamp, a timestamp of another shape, a path not ending
  `.jsonl` (whose `subagents/` does exist).
- AC-4: GATES before, GATES partial, GREEN "at all" with the signal, all
  block; `AC-4 control: the same subagent fixture in GREEN, stamp older
  than the phase, is said`.
- AC-5: tallies, owed rows, 9 states, `replay_table` output and status,
  control status and control output.
- AC-6: exactly 3 for no story (no state file; an empty state file),
  PLANNED, RED, REVIEW, DONE; exactly 6, 8, 7, 7 for GATES no stamp /
  older FULL=yes no TREE / older FULL=no / newer FULL=no; at most 9 for
  GREEN no stamp, said, said with an escaped path, finished (doubt); one
  pair = three pairs; the variant control.

**The shape the tests pin (stated as fact).** The suite runs the hook as a
process; it imports nothing. What it constrains:
- Input: `transcript_path` read from the Stop JSON, POSIX or with `\/`
  escapes; no `cwd` is sent.
- Output: the three block lines **byte for byte as today** (literals
  `H160_BLOCK_ATALL`, `h160_block_before <PHASE>`, `H160_BLOCK_PARTIAL`),
  and the said line exactly `{"continue":true,"systemMessage":"<before
  GREEN text>\n\nSaid rather than enforced: feature-developer <id>
  (<description>) is still running in this session, launched after story
  T-1 entered GREEN, and the record of its closing gate run lands in the
  story when it ends."}` - i.e. C-6, through `warn`.
- `<id>` is the whole `<id>` of `agent-<id>.meta.json`; with two
  qualifying pairs `a000...1` and `b000...2`, `a000...1` is named.
- **`developer_still_running() {` must start a line at column 0, and its
  body end at the first `}` at column 0**: AC-6's control extracts it with
  `awk '/^developer_still_running\(\)[[:space:]]*\{/ ... /^}/'`. A one-line
  definition or a different name makes the control fail.
- The `case "$PHASE" in` line must stay a line starting at column 0 (the
  variant inserts before it).
- Process counts (C-4): exactly 3 outside GREEN/GATES, exactly 6/8/7/7 in
  GATES, at most 9 in GREEN, equal for one and three pairs. A function
  that runs in GATES fails four AC-6 assertions (M6 below).
Not constrained: how the facts are read inside the function (C-5 says
"GREEN may reach the same answers another way inside C-4's bound"),
variable names other than the function's, its position in the file beyond
being a column-0 definition, and the cost in GREEN up to 9.

**Negative controls: expected values.** Measured outside the tree against a
scratch candidate written to C-5 (a copy of `.claude/` and `scripts/` under
the session scratchpad, the candidate function inserted after
`gate_run_in_flight`, `block` given its `before-phase` argument and the
branch of C-3; never in this tree, not handed over). With it the suite
read `gate-reminder: 158 passed, 0 failed`, so every criterion as pinned is
satisfiable. These are claims about a candidate until GREEN measures them
against the shipped hook:

| Control | Threshold | RED (measured, this tree) | Candidate (measured, scratch) |
|---|---|---|---|
| AC-2: "finished":true put back | whole block line | block (passes) | block |
| AC-3: each doubt repaired | whole said line | block (13 red) | said, all 13 |
| AC-4: GREEN, stamp older | whole said line | block (red) | said |
| AC-5: row 8 flipped | output exactly `count: 17 owed and 173 unowed, want 18 and 172`, status 1 | 51 row lines + the count line, status 1 | the count line only, status 1 |
| AC-6: variant, no story (empty state file) | TOTAL > 3 | 3 (`cat dirname grep`) | 4 (`+ stat`); 4 also with no state file |
| AC-6: GREEN said | TOTAL <= 9 | 6 | 7 (`+ stat`) |
| AC-6: GREEN said, escaped path | <= 9 | 6 | 8 (`+ stat`, `+ awk` of `json_get_string`) |
| AC-6: GREEN finished (doubt) | <= 9 | 6 | 6 (no candidate, no `stat`) |
| AC-6: one pair vs three | equal | 6 = 6 | 7 = 7 |
| AC-6: baselines | exactly | 3; GATES 6/8/7/7; GREEN 6 - C-4's numbers, re-measured on this tree | same |

**Mutation table (scratch candidate, one suite run each; the orchestrator
will run its own).** Each row is a defect GREEN could ship, and the count of
assertions it turns red:

| # | Defect in the candidate | Red | Which |
|---|---|---|---|
| M1 | the function returns 0 always (DV-1's defect; `DEV_ID`/`DEV_DESCRIPTION` set so `set -u` does not kill the hook) | 55 | both pre-existing GREEN "before" blocks, AC-1's 2 GREEN cases, every AC-2/AC-3 assertion, AC-4 control, AC-5's 3, AC-6 control |
| M2 | the `"finished"` test removed | 8 | AC-1 rows 8..185, AC-2 control, AC-3's 3 finished doubts, AC-5's 3 |
| M3 | the 0..60 s age test removed | 6 | AC-1 rows 15/43, 120 s, future mtime, AC-5's 3 |
| M4 | the state file rendered in local time (`TZ=UTC0` dropped) | 2 | UTC pair's block, the same second |
| M5 | the agentType test removed | 5 | two agentType doubts, AC-5's 3 |
| M6 | the `$PHASE = GREEN` test removed from the branch | 6 | AC-4 GATES before, AC-5's 3, AC-6 GATES older 8 and 7 |
| M7 | the `before-phase` kind test removed | 1 | AC-4 GREEN "at all" |
| M8 | `-gt` to `-ge` (same second accepted) | 1 | the same second |
| M9 | the `{...}` shape test removed | 2 | no braces, more than one line |
| M10 | the `.jsonl` suffix test removed | 1 | path not ending `.jsonl` |

For DV-1 in GATES: an expression that only inserts `return 0` leaves
`DEV_ID` unset, and the hook's `set -u` then kills `warn` - that turns the
same assertions red for the wrong reason. Make the mutant set both globals
before returning, as M1 did.

**C-9 checked against the tree as RED found it** (`grep -n 'block "'` and
`grep -rn gate-reminder` over `.claude` and `scripts`): `block` callers are
lines 135, 172, 179 of the hook, as listed; no suite calls `block`;
`attest.test.sh` runs the hook as `hook134` (line 2370, GATES only, so the
new branch is never reached there); `sigpipe.test.sh` (line 1084) pins only
`stamp_value`; `settings.json` line 64 and `doctor.sh` line 122 name the
file. No caller missing from C-9.

**Contract amended in place:** C-4's control bullet - "no story active"
for the variant is an existing state file that declares no story, not an
absent one; reason written beside it. No criterion is wrong; no claim
otherwise.

**Discovered, for GREEN.**
- Git Bash 5.3 (cygwin) fails to parse `"$(...)"$'\r\n' "$(...)"` on one
  line ("unexpected EOF while looking for matching `)'"); the suite holds
  the CR in a variable. If the hook ever builds such a line, the same.
- In bash 5.3, `"${TP//\//\\/}"` inside `$(...)` gives no backslash; the
  suite uses a variable holding `\`.
- The suite now takes about 3.5 minutes on this host (the baseline was not
  timed; the replay alone is 18 hook runs, AC-6 17 traced runs); there is no per-suite timeout
  in `selftest.sh`.
- No real Stop input was captured; every `transcript_path` here is one the
  suite made (DV-3 is GATES').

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

### R-1 (the AC-4 control's fixture ages past 60 s on a slow host)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-08, UPHELD: with the unchanged hook and the suite's own fixture helpers, the pair `h160_good` writes (transcript mtime = now - 30 s) is said when the hook runs at once and blocks when 35 s pass first, and the AC-4 block puts three hook runs and four fixture rewrites between `h160_good` and its control - 10.5 s on this host in one run, about 27 s of the 30 s budget in a second run minutes later.

**The claim, and the verdict.** The GREEN feature-developer reported that
`AC-4 control: the same subagent fixture in GREEN, stamp older than the phase,
is said` (`.claude/tests/gate-reminder.test.sh`, line 942) failed once in an
unattested run on a loaded host and passed in the attested run on the same
code, and that the test, not the hook, is at fault. Upheld. The hook is
correct under C-1 and C-5 (`age <= 60`); the test lets wall-clock time into a
fixture whose margin C-5 fixes at "20 seconds or more on each side of 60".

**The window, from the test's code.** Line 931 calls `h160_good s160`, which
sets the transcript's mtime to `date +%s` minus 30. Nothing re-touches it
(the transcripts live in `$TX`, which `stamp_run`'s `find $FIX` does not
reach). Before the control's hook run at line 943 come, in order:
`h160_gates_older` (`set_phase`, `stamp_run` = a `find -exec touch` over the
fixture, `phase_moved`), hook run 1 (GATES, before text), `h160_gates_partial`,
hook run 2 (GATES, partial text), `set_phase` + `rm` + `touch`, hook run 3
(GREEN, no stamp), `h160_green_older`. The control therefore passes only if
all of that takes 30 s or less: the margin the contract asks for is spent on
three unrelated hook runs. The interval depends on nothing but process-start
cost on the host (each hook run is a bash that sources `lib.sh` and starts
git; each `stamp_run` a `find` plus `touch`), which on this machine moves
with the other sessions' load.

**The reproduction** (the adjudicator's own script, in the scratchpad: the
suite's setup and `h160_*` helpers extracted unchanged, then a sequence of
its own; neither the claimant's probe nor the full suite was run). Part A
holds everything fixed but elapsed time: `h160_good`, `sleep <d>`,
`h160_green_older`, the hook. Part B is the AC-4 block's sequence, lines
931-943, timed, with no delay added:

```
A delay=0s  transcript age at hook run=30s  hook: SAID
A delay=20s  transcript age at hook run=51s  hook: SAID
A delay=35s  transcript age at hook run=67s  hook: BLOCK-before-GREEN
B AC-4 window: h160_good -> control's hook start = 10.5s; transcript age=39s; control hook took 0.5s; hook: SAID
```

The same steps timed one at a time a few minutes later, same host, same
code, nothing inserted (hook runs took 0.5 s in the run above and 6 to 7 s
here):

```
files in FIX: 43
h160_gates_older: 2.6s  hook(GATES before): 6.3s
h160_gates_partial: 2.4s  hook(GATES partial): 5.7s
set_phase GREEN: 0.7s
h160_green_older: 3.4s  hook(GREEN): 6.9s
```

Summed over the AC-4 window (three hook runs, the three fixture steps and
the `set_phase`), that is about 27 s against a budget of 30 s. The
claimant's one red run needs no more than that to be explained, and a
correct hook produces it.

**Which assertions share the hazard.** Every "said" expectation whose fresh
pair is not written immediately before its own hook run:

- line 942, the AC-4 control: three hook runs and four fixture rewrites
  after `h160_good` (line 931). The one observed to fail.
- line 913, `AC-3 control: an input with no transcript_path, repaired, is
  said`: one hook run (line 912) between `h160_good` (line 911) and the
  control. Same shape, one hook run of exposure instead of three; it fails
  when that single run takes more than 30 s.
- lines 1119 and 1121, `AC-6: GREEN, stamp older, the signal present (said)`
  and `... transcript_path escaped`: their pair is written at line 1094, and
  eleven traced hook runs (lines 1097-1117) come first. These cannot go red
  from it - `atmost 9` holds on the block path too - so the hazard is
  silent: once the pair is older than 60 s they measure the block path
  while their labels say "said". The traces were not timed here; whether
  they are already past 60 s in an ordinary run is not known.

Not affected: every other "said" assertion in AC-2, AC-3 and AC-5 writes its
pair (`h160_good` or `h160_pair ... 30`) on the line before its hook run, so
its exposure is one process start. The stale cases (120 s, three days) only
get staler. The future case (line 865, -120 s) needs 120 s to drift into
range. The `"finished":true`, wrong-type and other-session blocks do not
read the age.

**What a correct test does.** Re-establish the fresh pair immediately before
each "said" hook run: `h160_good s160` after `h160_green_older` and before
line 942's hook; `h160_good s160` between lines 912 and 913; `h160_good
cost` before each of lines 1119 and 1121 (and for those two, an assertion
or control that the traced run took the said path, since the count alone
cannot tell). The three AC-4 block assertions before the control want the
same care in the other direction: they claim "the signal present", so the
pair should be fresh when each of them runs, or they too drift into testing
a stale pair. No assertion is weakened, no age or tolerance changes, and
the hook is not touched.

**Left for the test-developer (RED):** what each corrected test asserts now,
the probe that earns each (the implementation exists, so each corrected
assertion needs one mutation through `scripts/mutate.sh` - for the AC-4
control, one that makes `developer_still_running` return 1 and turns it
red), and whether GREEN was a no-op.

**R-1, RED (test-developer, resolved claude-opus-5-5, 2026-12-08).**

*How it was found.* The GREEN feature-developer's unattested run on a loaded
host failed the AC-4 control once; the adjudication above reproduced the
window with the unchanged hook and upheld the claim that the test is wrong.

*Which tests, what they asserted, what was wrong, and what they assert now.*
All in `.claude/tests/gate-reminder.test.sh`. The fix is the same throughout:
the fixture re-writes the 30 s pair (`h160_good`) immediately before the hook
run that claims "the signal present". No assertion's expected value, no
age, no tolerance and no count changed. The hook was not touched.

- `AC-4 control: the same subagent fixture in GREEN, stamp older than the
  phase, is said`. It asserted, and still asserts, that the hook's whole
  output is AC-2's said line. What was wrong: its pair was written before
  three hook runs and four fixture steps, so it was 30 s plus all of that
  old. Now `h160_good s160` follows `h160_green_older`, directly before the
  hook run.
- `AC-3 control: an input with no transcript_path, repaired, is said`. Same
  assertion as before. What was wrong: one doubt hook run sat between its
  `h160_good` and its own run. Now `h160_good s160` is re-run between the
  doubt and the control.
- The three AC-4 block assertions, `the signal present in GATES, the before
  text`, `... the partial text` and `... in GREEN with the 'at all' text (no
  stamp)`. Each still asserts the exact block line. What was wrong: they
  claim a signal that is present, but the one pair written at the top of the
  block aged through each earlier run. A stale pair also blocks, so they
  would still pass and test nothing. Now each fixture step (`h160_gates_older`,
  `h160_gates_partial`, the GREEN no-stamp setup) is followed by
  `h160_good s160` before its hook run. In the first, `h160_good` used to
  come before `h160_gates_older` and now comes after it. `stamp_run`'s
  `find $FIX` does not reach `$TX`, so moving it changes nothing else.
- `AC-6: GREEN, stamp older, the signal present (said): at most 6 + 3` and
  `... transcript_path escaped: at most 6 + 3`. Same `atmost 9`. What was
  wrong: their pair was written before eleven traced runs, and `atmost 9`
  holds on the block path too, so a stale pair passed silently under a
  "said" label. Now `h160_good cost` runs directly before each traced run.
  `h160_count` keeps the traced run's stdout in `$TX/<prefix>.out` instead
  of `/dev/null`. The redirection belongs to the calling shell and is not
  traced, so the counts do not change. **Two new assertions** follow,
  `AC-6: the traced run counted as 'the signal present (said)' was said` and
  `AC-6: the traced run counted as 'transcript_path escaped' was said`. Each
  asserts that that traced run's own output equals `$H160_SAID`.

Floor: gate-reminder 158 -> 160 (`.claude/tests/floors.conf`, line 49 and
a dated comment at the end; `.claude/tests/floors.test.sh`, the COUNTS
table). Unchanged hook, local Windows host: `gate-reminder: 160 passed, 0
failed`.

Out of remit and left as it was: `AC-6: GREEN, no stamp, the signal present:
at most 6 + 3` (c-green-nostamp) also runs well after the pair is written.
It is a block expectation either way and its count holds on both paths, so a
stale pair cannot turn it red. It can only measure a different path than its
label says. The adjudication did not list it.

*What earns them.* The hook exists, so every corrected assertion passed on its
first run. Three mutations of `.claude/hooks/gate-reminder.sh`, each through
`scripts/mutate.sh` and run with `bash scripts/selftest.sh gate-reminder`, one
at a time. FAIL lines, summary and restore are pasted below; the expected and
actual JSON is cut except where it shows which path was taken.
`bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation;
nothing of a previous run is in the tree.`

Probe (a): `developer_still_running` returns 1 at once, so the hook never says.
The AC-4 control, the AC-3 no-transcript_path control and both new AC-6
said-path assertions go red. The two AC-6 cost assertions stay green, which
shows that the count alone could not tell the paths apart. The other reds are
every "said" case in the suite, plus AC-6's variant control, which copies the
function body:

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/^developer_still_running() {$/developer_still_running() { return 1/) ===
  114 - developer_still_running() {
  114 + developer_still_running() { return 1
    FAIL AC-2: GREEN, stamp older, a fresh unfinished feature-developer: said, naming it, and no decision
    FAIL AC-2 (C-6): a meta with no description is said with '(no description)'
    FAIL AC-2 (C-6): an empty description is said with '(no description)'
    FAIL AC-2 (C-6): a description holding a backslash is said with '(no description)'
    FAIL AC-2 (C-3): with two fresh developers, the first agent-<id> in glob order is named
    FAIL AC-2 (C-5): a transcript_path sent with escaped slashes is read and said
    FAIL AC-2 (C-5): a meta line ending CRLF is still one line of JSON, and said
    FAIL AC-2 (C-5): a meta line with a trailing newline is said
    FAIL AC-2 (C-5): a first record stamped ...SSZ with no fraction is said
    FAIL AC-2 (C-5): TZ=XXX6, a first record 30 s after the phase change in UTC is said
    FAIL AC-3 control: the meta holds "finished":true, repaired, is said
    FAIL AC-3 control: the transcript last modified 120 s ago, repaired, is said
    FAIL AC-3 control: the first record older than the phase change, repaired, is said
    FAIL AC-3 control: the meta's agentType is test-developer, repaired, is said
    FAIL AC-3 control: the meta has no agentType, repaired, is said
    FAIL AC-3 control: an empty meta file, repaired, is said
    FAIL AC-3 control: a meta path that is a directory, repaired, is said
    FAIL AC-3 control: a meta line with no braces (not JSON), repaired, is said
    FAIL AC-3 control: a meta of more than one line (not one line of JSON), repaired, is said
    FAIL AC-3 control: the developer's transcript missing, repaired, is said
    FAIL AC-3 control: an input with no transcript_path, repaired, is said
    FAIL AC-3 control: a transcript_path whose subagents/ does not exist, repaired, is said
    FAIL AC-3 control: an unfinished developer in another session's subagents/, repaired, is said
    FAIL AC-4 control: the same subagent fixture in GREEN, stamp older than the phase, is said
         expected: {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GREEN, ...
         actual:   {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, ...
    FAIL AC-5: every owed row blocks, every GREEN before present row is said, every other row blocks
    FAIL AC-5: and replay_table exits 0 over the real table
    FAIL AC-5 control: and it fails on the 18 and 172, and on nothing else
    FAIL AC-6: the traced run counted as 'the signal present (said)' was said
         expected: {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GREEN, ...
         actual:   {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, ...
    FAIL AC-6: the traced run counted as 'transcript_path escaped' was said
         expected: {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GREEN, ...
         actual:   {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, ...
    FAIL AC-6 control: a variant that reads the signal before the phase test starts more than 3 with no story active, and the baseline assertion fails on it
gate-reminder: 130 passed, 30 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness-HARNESS-159/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T030925Z.1579443.bak) ===
  114: developer_still_running() {
```

Probe (b): the phase test `[ "$PHASE" = GREEN ] &&` is dropped from
`block()`. Of the three AC-4 block assertions, only the GATES before-text one
goes red. That is correct and not a gap: the partial and "at all" texts are
not `before-phase`, so the text test still stops them. Probe (c) covers
those two.

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/\[ "\$PHASE" = GREEN \] && //) ===
  188 -   if [ "$PHASE" = GREEN ] && [ "${2:-}" = before-phase ] && developer_still_running; then
  188 +   if [ "${2:-}" = before-phase ] && developer_still_running; then
    FAIL AC-4: the signal present in GATES, the before text, blocks
         expected: {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GATES, ...
         actual:   {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GATES, ...
    FAIL AC-5: every owed row blocks, every GREEN before present row is said, every other row blocks
    FAIL AC-5: and replay_table exits 0 over the real table
    FAIL AC-5 control: and it fails on the 18 and 172, and on nothing else
    FAIL AC-6 (C-4): GATES, stamp older, FULL=yes, no TREE, exactly the baseline's 8
    FAIL AC-6 (C-4): GATES, stamp older, FULL=no, exactly the baseline's 7
gate-reminder: 154 passed, 6 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness-HARNESS-159/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T031445Z.1591736.bak) ===
  188:   if [ "$PHASE" = GREEN ] && [ "${2:-}" = before-phase ] && developer_still_running; then
```

Probe (c): both the phase test and the text test are dropped, so the signal
alone decides. All three AC-4 block assertions go red, each with
`"continue":true` where the block line was expected. That shows the pair is
fresh, so the signal really is present at each of the three runs: a stale
pair would have blocked here and passed.

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/\[ "\$PHASE" = GREEN \] \&\& \[ "\${2:-}" = before-phase \] \&\& //) ===
  188 -   if [ "$PHASE" = GREEN ] && [ "${2:-}" = before-phase ] && developer_still_running; then
  188 +   if developer_still_running; then
    FAIL AC-4: the signal present in GATES, the before text, blocks
         expected: {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GATES, ...
         actual:   {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GATES, ...
    FAIL AC-4: the signal present in GATES, the partial text, blocks
         expected: {"decision":"block","reason":"The last gate run for story T-1 was a partial one - ...
         actual:   {"continue":true,"systemMessage":"The last gate run for story T-1 was a partial one - ...
    FAIL AC-4: the signal present in GREEN with the 'at all' text (no stamp) blocks
         expected: {"decision":"block","reason":"The gate suite has not been run for story T-1 at all. ...
         actual:   {"continue":true,"systemMessage":"The gate suite has not been run for story T-1 at all. ...
    FAIL AC-5: every owed row blocks, every GREEN before present row is said, every other row blocks
    FAIL AC-5: and replay_table exits 0 over the real table
    FAIL AC-5 control: and it fails on the 18 and 172, and on nothing else
    FAIL AC-6 (C-4): GATES, no stamp, exactly the baseline's 6
    FAIL AC-6 (C-4): GATES, stamp older, FULL=yes, no TREE, exactly the baseline's 8
    FAIL AC-6 (C-4): GATES, stamp older, FULL=no, exactly the baseline's 7
    FAIL AC-6 (C-4): GATES, stamp newer, FULL=no (the partial block), exactly the baseline's 7
gate-reminder: 150 passed, 10 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness-HARNESS-159/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T032016Z.1600809.bak) ===
  188:   if [ "$PHASE" = GREEN ] && [ "${2:-}" = before-phase ] && developer_still_running; then
```

Final runs on this tree, with the hook unchanged: see the attest records in the
orchestrator's report. Whether GREEN was a no-op is left to the orchestrator.

- **GREEN after R-1 was a no-op, verified by the orchestrator.** The hook
  and VERSION are untouched since GREEN's commit, and the corrected suite
  passes against them (attested, `fresh`):

      $ git diff --quiet 5281a8f -- .claude/hooks .claude/harness/VERSION && echo hook-unchanged
      hook-unchanged
      $ bash scripts/attest.sh check -- bash scripts/selftest.sh gate-reminder
      exit:     0
      last:     1 harness suite(s) passed.
      fresh

  The full gate run that closes GREEN follows, through `attest.sh`.

### R-2 (two C-5 doubts no test could fail; one doubt the hook lets through)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-09, diff review round 1, finding 2
- Carried to GREEN: round 1, findings 1

**R-2, RED (test-developer, resolved claude-opus-5-5, 2026-12-09).**

*How it was found.* Diff review round 1, finding 2. In a copy of the tree,
the reviewer deleted hook line 141 (the stamp must end `Z` or `.digits Z`)
and then line 127 (the second-line check). Each deletion left the suite at
`160 passed, 0 failed`. The existing "another shape" doubt is stopped first
by line 140, the 19-character shape test. The existing "more than one line"
doubt is stopped first by line 129, the brace test, because its first line
is `{...,`. So no test reached either check. Finding 1 (a blank second line
then text, said rather than blocked) is the third case, and the hook still
has it.

*What was missing, and what the suite asserts now.* No existing test
changed. Three AC-3 doubts were added, all in
`.claude/tests/gate-reminder.test.sh` and in the existing AC-3 shape. Each
has a `h160_doubt` that expects AC-3's exact block line and an
`h160_repaired` control that expects AC-2's exact said line. The pair is
written on the line directly before each hook run (R-1's rule):

- `AC-3: (C-5) a first record stamped ...T00:47:12+02:00, an offset and not
  Z blocks`. The fixture is otherwise valid: a fresh, unfinished
  feature-developer whose first 19 characters are after the 2021 phase
  change. Its control has the same stamp with `Z`
  (`2026-11-27T00:47:12Z`) and is said. It pins line 141.
- `AC-3: (C-5) a meta whose first line is a complete {...} and whose second
  line is not empty blocks`. Line 1 is the valid meta and line 2 is
  `{"finished":true}`. Its control is `h160_good` and is said. It pins line
  127.
- `AC-3: (C-5) a meta whose first line is a complete {...}, the second
  empty, the third not blocks`. Line 1 is the valid meta, line 2 is empty
  and line 3 is `"finished":true}`. Its control is `h160_good` and is said.
  This is finding 1. It is **red against today's hook**, and GREEN makes it
  pass by reading the rest of the file (finding 1's fix).

Floor: gate-reminder 160 -> 166 (`.claude/tests/floors.conf`, the floor
line and a dated comment appended at the end; `.claude/tests/floors.test.sh`,
the COUNTS table). HARNESS-148's procedure 551 is untouched. The floor counts
*passing* assertions, so until GREEN lands finding 1 the suite also prints
`did 165 units of work, below the floor of 166`. That clears when (c)
passes.

*What earns (a) and (b).* The hook exists, so both passed on their first
run. Each was earned with one mutation of `.claude/hooks/gate-reminder.sh`
through `scripts/mutate.sh`, run with `bash scripts/selftest.sh
gate-reminder`, one at a time. Line numbers were confirmed by reading the
hook first: 127 is `[ -z "${extra%$'\r'}" ] || continue` and 141 is the
`case "$rest" in Z) ...` line. In both runs (c) is also red. It is red on
the unchanged hook (below), so it is not caused by either mutation.

Probe 1: line 141 deleted. (a) goes red, and nothing else does except (c).

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by 141d) ===
  141 -     case "$rest" in Z) ;; .*Z) case "${rest:1:${#rest}-2}" in ''|*[!0-9]*) continue ;; esac ;; *) continue ;; esac
=== mutate: running bash scripts/selftest.sh gate-reminder ===
    FAIL AC-3: (C-5) a first record stamped ...T00:47:12+02:00, an offset and not Z blocks
         expected: {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, ...
         actual:   {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GREEN, ...
    FAIL AC-3: (C-5) a meta whose first line is a complete {...}, the second empty, the third not blocks
gate-reminder: 164 passed, 2 failed
FAIL gate-reminder  did 164 units of work, below the floor of 166 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness-HARNESS-159/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T063925Z.1948196.bak) ===
  141:     case "$rest" in Z) ;; .*Z) case "${rest:1:${#rest}-2}" in ''|*[!0-9]*) continue ;; esac ;; *) continue ;; esac
```

Probe 2: line 127 deleted. (b) goes red, and nothing else does except (c).

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by 127d) ===
  127 -     [ -z "${extra%$'\r'}" ] || continue
=== mutate: running bash scripts/selftest.sh gate-reminder ===
    FAIL AC-3: (C-5) a meta whose first line is a complete {...} and whose second line is not empty blocks
    FAIL AC-3: (C-5) a meta whose first line is a complete {...}, the second empty, the third not blocks
gate-reminder: 164 passed, 2 failed
FAIL gate-reminder  did 164 units of work, below the floor of 166 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness-HARNESS-159/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T064556Z.1982251.bak) ===
  127:     [ -z "${extra%$'\r'}" ] || continue
```

Afterwards:

    $ bash scripts/mutate.sh --check
    mutate: no stranded mutation; nothing of a previous run is in the tree.
    $ git diff --quiet -- .claude/hooks && echo hook-unchanged
    hook-unchanged

*The attested red for (c)*, with the hook unchanged. Exactly one assertion
fails, and it is (c). The hook says where it should block:

```
$ bash scripts/attest.sh -- bash scripts/selftest.sh gate-reminder
tree:     a13b091062db693ac0823a4a72b5125ef8ed89fc
status:   ok
exit:     1
last:     1 of 1 harness suite(s) FAILED.
log:      .claude/state/attest-logs/20261209T065119Z.2012574.log
  HARNESS-160 AC-3: any doubt blocks, and each doubt repaired is said
    FAIL AC-3: (C-5) a meta whose first line is a complete {...}, the second empty, the third not blocks
         expected: {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, ...
         actual:   {"continue":true,"systemMessage":"... Said rather than enforced: feature-developer a1b2c3d4e5f6a7b8c (T-1 GREEN: make the tests pass) is still running in this session, ..."}
gate-reminder: 165 passed, 1 failed
FAIL gate-reminder  did 165 units of work, below the floor of 166 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
```

```
$ bash scripts/attest.sh -- bash scripts/gates.sh --fast
status:   ok
exit:     0
last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
log:      .claude/state/attest-logs/20261209T065419Z.2033767.log
```

(On this harness repo every gate is unconfigured, so `--fast` runs nothing.
`selftest.sh` is what judges the suite.) `check-sigpipe.sh`: 0 findings.
`check-grep-count.sh`: 0 findings.

**Left for GREEN:** finding 1 only. The second read takes the rest of the
file (`IFS= read -r -d '' extra`), and anything other than CR/LF in it is a
doubt. After that, `gate-reminder: 166 passed, 0 failed` is expected, and
the floor is met. The tests are frozen.

## Diff review

### Round 1 (2026-12-09)

Fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved
`claude-fable-5-2`, as the dispatch reports. It wrote nothing in the
worktree; its experiments ran in a `git archive HEAD` copy outside it.

**Must fix:**

1. **A meta file with a blank second line and more text after it is said,
   not blocked** (`.claude/hooks/gate-reminder.sh:126-127`). The hook reads
   only lines one and two; `{...feature-developer...}`, an empty line, then
   `"finished":true}` passes, and the real hook printed
   `{"continue":true,...}`. C-5 makes more than one line a doubt. *Fix:*
   the second read takes the rest of the file (`IFS= read -r -d '' extra`),
   anything but CR/LF in it a doubt; builtins only. *If skipped:* "any doubt
   blocks" has a known hole; no real meta file has this shape today.
   **Route: GATES.**
2. **Two of C-5's doubts have no test that fails when the check is
   removed** (`.claude/tests/gate-reminder.test.sh:873-879, 901-903`).
   Deleting hook line 141 (the timestamp's `Z`/`.digits Z` ending) or line
   127 (the second-line check) in a copy left the suite at `160 passed, 0
   failed`: the "another shape" fixture is stopped by line 140, the "more
   than one line" fixture by line 129. With 141 gone, `...T00:47:12+02:00`
   would be read as UTC. *Fix:* three AC-3 doubts - a first record stamped
   `+02:00`; a meta whose first line is a complete `{...}` with a non-empty
   second line; the same with a blank second line and text on the third
   (red until finding 1 lands); floor raised; the first two earned by
   deleting line 141 and line 127 through `mutate.sh`. **Route: RED.**

**Should fix:**

3. **A developer working on a different story satisfies the signal**
   (`gate-reminder.sh:130-131, 188-191`). One session orchestrating two
   worktrees: story X in GREEN, owed; a fresh `feature-developer` the same
   session dispatched for story Y is running; the hook says and names Y's
   developer. The block is deferred, not lost: it returns at the first stop
   after Y's developer ends or goes quiet for 60 s. AC-2's definition of the
   signal (C-1, settled by HARNESS-159), so a question for the user: a
   recorded limit, or a condition tying the developer to the story - the
   reviewer would not add one without evidence the runtime records
   something the hook can trust (a description is text an agent writes).
   **Route: AMEND.**

Found sound: every early exit is `return 1`/`continue`; `DEV_*` read only
after `return 0`; Windows backslash `transcript_path` said with the right
agent (Git Bash 5.3.15); `+02:00` blocks on the real hook; no other state
reaches the call; the directory comes only from this stop's
`transcript_path`; callers (`hook134`, `sigpipe`, `settings.json`,
`doctor.sh`) unaffected; R-1's fix holds. Not checked: the real Stop
input's `transcript_path`; Linux `printf '%()T'`/`stat -c`. Timing: 370
unfinished stale `feature-developer` pairs took 17.9 s against the 20 s
hook timeout on a loaded host (one pair 3-5 s); 370 finished pairs cost
nothing; locally 12 unfinished metas in 2,039; not made a finding.

Verdict: fix 1 and 2 first.

### Round 2 (2026-12-09)

Fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved
`claude-fable-5-2`, as the dispatch reports. It wrote nothing in the
worktree; experiments ran in `git archive HEAD` copies outside it. It
reviewed the round-1 fixes (`5a39c82..HEAD`).

**Should fix:**

1. **The NUL doubt has no test that fails when it is removed**
   (`gate-reminder.sh:136`, `gate-reminder.test.sh:911-922`). With
   `&& extra+=x` deleted in a copy the suite stayed `166 passed, 0 failed`;
   a meta of the valid line, LF, NUL, `"finished":true}` would then be
   said. *Fix:* one AC-3 doubt with that meta (appended by `printf`) and
   its control; floor 168; earned by deleting `&& extra+=x` through
   `mutate.sh`. *If skipped:* correct today; a later edit can reopen it
   unnoticed; no real meta holds a NUL. **Route: RED.**

**Nice to have:**

2. **A NUL on the first line is not a doubt** (`gate-reminder.sh:132-136`).
   Bash drops NULs from what `read` stores, so the valid line followed by
   one NUL and no newline is said. Nothing can hide that way: text after
   the NUL joins the line and is still tested. *Fix:* one `read -r -d ''`
   of the whole file, status 0 a doubt, split at the first newline; or
   narrow the comment. **Route: GATES.**

Found sound, by running: finding 1's hole is closed (with the old second
read put back, exactly the "second empty, the third not" test went red,
165/1); through the real hook, meta+CRLF, +LF, +three CRLFs still said;
CRLF-CRLF-text, text on a fifth line with no newline, LF-NUL, LF-NUL-text,
LF-LF-NUL-LF, LF-tab all block; `[$'\r\n']` behaves under C, C.UTF-8 and
en_US.UTF-8; a BOM, empty file, blank first line are doubts; one case moved
from blocked to said (valid line, LF, bare CRs only - no text, not a
finding); AC-6 holds (builtins only); the new tests assert what their
names say. Not a finding: 3 MB of newlines after the first line took 11
min on a loaded host (a real meta is ~300 bytes on one line). Not checked:
Linux bash; a real Stop input; DV-1..3 not re-run.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-09T07:05:03Z
    commit: dce01b0 (working tree had uncommitted changes)
    tree:   9af45eb1cef821c3c6c414b347e1d74ba1bb0b93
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
- **One mutation from RED's table, run by the orchestrator after GREEN**
  (M8: the first-record check `-gt` changed to `-ge`; predicted 1
  assertion). It turned exactly that one red and the hook was restored:

      $ bash scripts/mutate.sh .claude/hooks/gate-reminder.sh 's/.../-ge/' -- bash scripts/selftest.sh gate-reminder
          FAIL AC-2 (C-5): a first record in the same second as the phase change is a doubt, and blocks
      gate-reminder: 157 passed, 1 failed
      === mutate: command exited 1; restored (verified byte-for-byte against .../.claude_hooks_gate-reminder.sh.20261209T013355Z.1443397.bak) ===
        162:     if [ "$age" -ge 0 ] && [ "$age" -le 60 ] && [ "${stamps[i]}" -gt "$sn" ]; then

- **Open: the AC-4 control can fail under host load.** GREEN's first,
  unattested run (25 min, the machine busy with HARNESS-148's self-test)
  failed `AC-4 control: the same subagent fixture in GREEN, stamp older
  than the phase, is said` once (157/1); the attested run on the same code
  passed it. The developer's reading, not yet verified: the fixture
  `h160_good s160` sets the transcript 30 s old, and the hook runs between
  it and the control can push it past 60 s on a loaded host. Not a code
  defect as far as the evidence shows; whether it is a test defect (a
  return to RED, adjudicated) is for the orchestrator and the user before
  GATES.
- **Before the PR (from the session coordinating the group, 2026-12-09):**
  HARNESS-148 merged as #241 and took release 167. At GATES, rebase onto
  `origin/main`, bump `VERSION` to 168, and merge `floors.conf` /
  `floors.test.sh` by hand, keeping both stories' floors; then the full
  gates run again on the rebased tree.
- GATES (2026-12-09): on the tree rebased onto release 167 (`000eecba`),
  the orchestrator ran the full gates (`exit: 0`, every gate
  unconfigured), `selftest.sh gate-reminder` (160 passed) and
  `selftest.sh floors`, each through `attest.sh`, each `fresh`.
- Self-test at GATES → REVIEW (2026-12-09), before the round-1 fixes:
  `selftest: --changed` selected every suite (`.claude/tests/gate-reminder-blocks.tsv`
  is mapped by no rule), so it was the full run.

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     000eecba21bfe85f584261cfba15c27e2364bb64
      exit:     0
      duration: 7140s
      last:     38 harness suite(s) passed.

  The round-1 fixes move the tree, so it runs again after them.
- **Diff review round 1, finding 3 (AMEND), decided by the user on
  2026-12-09: recorded as a limit, no criterion changed.** One session
  orchestrating two worktrees can have story Y's fresh developer satisfy
  the signal for story X; X's block is deferred to the first stop after
  Y's developer ends or goes quiet for 60 s, never lost, and the message
  names Y's developer. Nothing the runtime records ties a developer to a
  story without trusting text an agent writes. The same sentence goes in
  the hook's header, carried to GREEN with finding 1.
- GATES (2026-12-09, after R-2): GREEN's full gate run stands, tree 9d5abaf2; not run again. DV-1 to DV-3 were run against the round-0 code; the round-1 fix only adds a doubt, which DV-1's mutation bypasses the same way.
- Self-test at GATES → REVIEW (2026-12-09), after the round-1 fixes:
  `selftest: --changed` again selected every suite (the `.tsv` is mapped
  by no rule), so it was the full run.

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     9d5abaf2a3f9d2aa578f7d0d14b1cf3face5a342
      exit:     0
      duration: 2600s
      last:     38 harness suite(s) passed.

- **Diff review round 2 ended `Verdict: Ship.`; its two findings were not
  fixed in this story.** Should-fix 1 (RED): the NUL doubt
  (`&& extra+=x`) has no test that fails when it is removed; the hook is
  correct today and no real meta holds a NUL. Nice-to-have 2 (GATES): a
  NUL on the meta's first line is dropped by `read`, so it is not a doubt;
  nothing can hide that way. Both are left open for a follow-up story.
