---
id: HARNESS-134
title: A full gate run at the end of GREEN is not run again when GATES starts on the same tree
slug: a-full-gate-run-at-the-end-of-green-is-n
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-134-a-full-gate-run-at-the-end-of-green-is-n
depends_on: []      # none. HARNESS-135 and HARNESS-136 depend on this one; it shares lead-po.md and dispatch.test.sh with HARNESS-133, a collision that touches: declares
touches: [scripts/gates.sh, .claude/hooks/gate-reminder.sh, .claude/commands/advance-story.md, .claude/commands/complete-story.md, .claude/agents/feature-developer.md, .claude/agents/lead-po.md, CLAUDE.md, .claude/skills/tdd-cycle/SKILL.md, .claude/skills/quality-gates/SKILL.md, .claude/state/README.md, .claude/tests/gates.test.sh, .claude/tests/gate-reminder.test.sh, .claude/tests/attest.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gates, gate-reminder and attest suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, findings **CY-2** and
**CY-3**, decided item 11: GREEN ends with one attested full `gates.sh`, and
GATES runs it again only when that record is not fresh. The decision is
settled and this story implements it. The audit's evidence is not settled:
its own last section says the point everything rests on, "`gates.sh` records
normally while the phase is GREEN", was unverified. Findings 1 to 5 below are
that verification, made at PLANNED on main at `d495ae7` (release 142) by
reading the scripts. The planner was not allowed to run `gates.sh`, so AC-2
turns finding 1 into an executed test.

**Today.** GREEN's developer ends with two attested runs, the test command
and `bash scripts/gates.sh --fast`. The orchestrator checks both records,
sets the phase to GATES, runs the GATES-owned deferred verifications, and
dispatches a `feature-developer` to run the full `bash scripts/gates.sh`,
usually on the tree GREEN just left. In the consuming projects the test
command is word for word the `unit` gate's command, and `--fast` is every
gate the full run runs minus the ones marked `slow`. The audit counted 86
trees that had both a passing attested `--fast` and a full run on the same
hash.

**After.** GREEN's developer ends with one attested run, the full
`bash scripts/attest.sh -- bash scripts/gates.sh`. At GREEN → GATES the
orchestrator sets the phase, runs the GATES-owned deferred verifications,
runs `bash scripts/mutate.sh --check`, then asks
`bash scripts/attest.sh check -- bash scripts/gates.sh`. `fresh` with
`exit: 0` and the passing verdict line means the code GATES holds is the code
that run judged: no second run, no dispatch. Anything else is today's
dispatch. RED is unchanged: its runs are red on purpose and ask whether the
tests are admissible, which is a different question.

**Findings (read from the scripts; each names where).**

1. *`gates.sh` records in GREEN exactly as in GATES.* It reads no phase at
   all: the record block (`scripts/gates.sh` 1261-1280) asks only whether the
   run was full, whether a story is active, whether the checkout is on the
   story's branch, whether a mutation is in progress, and whether any gated
   file is untracked. `check-boundaries.sh` block 3e (385-450) accepts a
   record by its marker, a `result:` beginning `pass` and a `tree:` equal to
   the hash of the tree being merged. Neither asks when, or in which phase,
   the run was made.
2. *The untracked refusal moves into GREEN.* A full run with an active story
   refuses to record while a gated file is untracked. So GREEN's developer
   must `git add` the files it created before the closing run. That is the
   rule GREEN → GATES states today, met one phase earlier.
3. *The Stop hook would block the new procedure, so the hook changes.*
   `.claude/hooks/gate-reminder.sh` blocks in GREEN and GATES when the gate
   stamp `.claude/state/last-gate-run` is not newer than
   `current-story.env`, which `phase.sh set` rewrites. A full run made at the
   end of GREEN is older than the move to GATES, so every stop in GATES would
   be blocked with "happened before the story entered GATES". The phase
   change was a stand-in for "has this phase's code been judged". This story
   gives the hook the real thing: the stamp carries the hash of the tree the
   run judged, and in GATES a full run on the tree as it is now stands,
   whenever it was made.
4. *A deferred verification does not move the hash.* `work_tree_hash` and
   `gate_tree_hash` (`.claude/hooks/lib.sh`) hash file content, never
   modification times, and leave out `docs/` (the story file, where results
   are pasted) and `.claude/state/` (where `mutate.sh` keeps its backup and
   log). `mutate.sh` restores the file and verifies it with `cmp`. So a
   restored mutation leaves both hashes as they were; AC-4 executes this.
5. *One thing the full run does that a record check does not.* `gates.sh`
   and `attest.sh --` refuse to run while a mutation is stranded
   (`mutate.sh --check`); `attest.sh check` only compares a hash. A stranded
   marker beside a file whose content happens to be back would answer
   `fresh`. So the new procedure runs `bash scripts/mutate.sh --check`
   itself, before the record check.

**No verdict is lost.** The full run is a superset of `--fast`: `--fast` is
the full run minus the gates a `slow` line names, and the `covers` and
loosening checks run in both. `advance-story.md` warns that the coverage gate
runs the tests instrumented, slower than the plain command and slower again
on CI; the full run includes that gate, so GREEN still sees it. The
standalone test command is dropped only where it is word for word a
configured gate's command (Contract C-4); where it is not, as in this
repository, where every gate is unconfigured and the test command is a
self-test suite, it is attested as today. Every attested run, the gate stamp
and its record are still made on the tree that reaches REVIEW;
`check-boundaries.sh` is unchanged and still compares the record with the
commit.

**What GREEN pays.** A full run joins the machine-wide run queue, where
`--fast` does not, and includes the `slow` gates. GREEN's closing run is
therefore longer than today's two. The saving is the second full run and its
dispatch, on every story whose tree does not move between the two phases. In
this repository a harness story bumps `.claude/harness/VERSION` in GATES;
that moves the hash, the record is `stale`, and the full run is dispatched as
today. Nothing is lost there, and nothing is saved unless the bump is made in
GREEN.

**Sizing.** One behaviour: a full run made at the end of GREEN discharges
GATES when the tree has not moved. It needs a stamp line, a hook branch and
the procedure prose. If RED finds that too wide for one cycle, the seam is
between AC-1 to AC-4 (scripts, safe to ship alone because nothing reads the
new line until the prose changes) and AC-5 to AC-8 (prose).

**The gate that fails if this story breaks:** every gate in this repository's
`project.conf` is unconfigured. The artifact is judged by
`bash scripts/selftest.sh gates gate-reminder attest`, which CI runs with
every other suite on the PR.

## Acceptance criteria

- **AC-1** — Given a fixture repository with an active story, when any
  `bash scripts/gates.sh` run that writes `.claude/state/last-gate-run` has
  exited, then the stamp holds exactly one line `TREE=<hash>`, and `<hash>` is
  what `gate_tree_hash` prints for that tree; after a full recorded run it
  equals the `tree:` line the same run wrote into `## Gate results`.
  *Control:* after one byte of a tracked source file is changed,
  `gate_tree_hash` no longer equals the stamp's `TREE`.
- **AC-2** — Given a fixture story whose phase is GREEN, on its own branch,
  with every created file staged, when `bash scripts/gates.sh` runs and
  passes, then `## Gate results` holds the marker, `run:`, `commit:`, `tree:`
  and `result: pass`, the stamp says `FULL=yes`, and, after the phase is set
  to GATES and then REVIEW and the story committed with no gated file
  changed, `bash scripts/check-boundaries.sh` prints the `ok` line
  `gate record matches` for that story. *Twin:* the same run with one created
  gated file left untracked prints `(not recorded: ...untracked gated
  file(s)...)` and exits 1. This behaviour exists today, so the assertion
  passes on arrival; DV-2 earns it.
- **AC-3** — Given a story in GATES whose stamp says `FULL=yes` and whose
  `TREE` equals `gate_tree_hash` now, and whose stamp is older than
  `current-story.env` (the run was made before the phase changed), when the
  Stop hook runs, then it does not block. *Controls, each of which blocks
  with the existing "happened before the story entered" message:* (a) a
  tracked gated file edited since the run, so `TREE` differs; (b) the same
  stamp with `FULL=no`; (c) a stamp with no `TREE` line, as an older harness
  wrote it; (d) the same matching stamp while the phase is GREEN; (e) the
  hash unavailable (no git repository).
- **AC-4** — Given AC-3's state and an attested full run recorded on that
  tree, when `bash scripts/mutate.sh <a tracked source file> <expression> --
  <command>` has run and restored the file, then the Stop hook still does not
  block and `bash scripts/attest.sh check -- bash scripts/gates.sh` still
  answers `fresh`. *Control:* with the same edit left in the file instead of
  restored, the hook blocks and the check answers `stale`.
- **AC-5** — Given `.claude/agents/feature-developer.md`, when its
  `## Method` list is read, then one step runs
  `` `bash scripts/attest.sh -- bash scripts/gates.sh` `` (the closing
  backtick directly after `.sh`) as GREEN's closing run, says to `git add`
  the files the story created before it, and no step tells GREEN to end with
  `--fast`. *Control:* today's step 6 is reported with exactly one line,
  `does not close GREEN with the attested full run`. This supersedes two rows
  of HARNESS-084 AC-5 (Contract C-5).
- **AC-6** — Given `.claude/commands/advance-story.md`, when its
  `**RED → GREEN.**` region is read, then it names
  `` `bash scripts/attest.sh check -- bash scripts/gates.sh` `` with the
  closing backtick directly after `.sh`, requires `exit: 0`, and does not
  name `gates.sh --fast`; the `**PLANNED → RED.**` region still names
  `bash scripts/attest.sh check -- bash scripts/gates.sh --fast`.
  *Control:* today's region is reported with exactly one line.
- **AC-7** — Given the same file, when its `**GREEN → GATES.**` region is
  read, then, in this order, it names `## Deferred verifications`,
  `` `bash scripts/mutate.sh --check` `` and
  `` `bash scripts/attest.sh check -- bash scripts/gates.sh` ``, each before
  the first `feature-developer`; and it says the dispatch happens only when
  the answer is not `fresh` with `exit: 0`. *Controls, one line each:* a
  region that dispatches before it checks; a region with no
  `mutate.sh --check`.
- **AC-8** — Given `complete-story.md`, `lead-po.md`'s `## Orchestrating`,
  `CLAUDE.md`, `.claude/skills/tdd-cycle/SKILL.md` and
  `.claude/skills/quality-gates/SKILL.md`, when they are read, then none
  says that RED **and** GREEN each end with `--fast`, or that GREEN ends with
  `--fast`; `complete-story.md` and `lead-po.md` each say GREEN ends with the
  full run and that GATES runs it again only when the record is not fresh.
  *Control:* each file as it is today is reported with exactly one line.

AC-5 to AC-8 are structural: prose nothing executes. They pin that the
instruction is where the agent reads it, not that an agent follows it.

## Contract

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `scripts/gates.sh`, `.claude/hooks/gate-reminder.sh`, `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/agents/feature-developer.md`, `.claude/agents/lead-po.md`, `CLAUDE.md`, `.claude/skills/tdd-cycle/SKILL.md`, `.claude/skills/quality-gates/SKILL.md`, `.claude/state/README.md`, `.claude/tests/gates.test.sh`, `.claude/tests/gate-reminder.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. The stamp line (`scripts/gates.sh`).** Each of the three `printf`s
that write `$STAMP` (lines 1232-1243 today: fail, blocked, pass) adds one
line, `TREE=<hash>`, where `<hash>` is `gate_tree_hash`'s output at that
moment, computed once per run and reused by `record_in_story` so the stamp
and the record cannot disagree. When the hash is unavailable the line is
`TREE=unavailable`. Every stamp-writing run writes it, partial runs included;
`FULL=` already says which kind it was. Nothing else in `gates.sh` changes:
no phase is read, the refusals and exit statuses are as they are.
**All edits to `gates.sh` stay below line 801.** `sigpipe.test.sh:580-581`
pins `scripts/gates.sh:93` and `scripts/gates.sh:801` by line number; an edit
below both leaves that suite untouched, which is why it is not in `touches:`.
*Amended in RED (2026-12-02), test-developer:* `record_in_story` computes
`tree="$(gate_tree_hash)"` at line 446, above 801, so "reused by
`record_in_story`" cannot be met below 801. The rule is the line numbers, not
the region: an edit above line 801 is allowed when it replaces lines one for
one (`tree="$(gate_tree_hash)"` -> `tree="$RUN_TREE"`, say), adds and removes
no line, and leaves lines 93 and 801 byte for byte. Everything else goes below
801. AC-1's tests do not see which way GREEN does it; they see that the stamp's
`TREE` equals the record's `tree:` after the same run.

**C-2. The hook branch (`.claude/hooks/gate-reminder.sh`).** Today:

    if [ ! "$GATE_STAMP" -nt "$STATE_FILE" ]; then block "... before the story entered ${PHASE} ..."

After: that block is skipped when **all** of these hold, and only then:
`PHASE` is `GATES`; the stamp's `FULL` is `yes`; the stamp has a `TREE`
value that is not empty and not `unavailable`; and that value equals
`gate_tree_hash` computed now. Any doubt blocks as today. The hash is
computed only inside this branch (stamp older than the state file, phase
GATES, `FULL=yes`, `TREE` present), so no other stop pays for it; the Stop
hook's timeout is 20 s in `settings.json`, and a hash that does not come back
is "unavailable", which blocks. Everything below the branch is unchanged: the
`FULL=no` block cannot be reached with `FULL=yes`, and the `fail`, `blocked`
and changed-code notes are said as they are today, so a carried-over failing
run is reported, not hidden. GREEN is deliberately excluded (control d): on a
return from GATES to GREEN the code is about to change.

**C-3. `advance-story.md`, the two regions.**

*`**RED → GREEN.**`* The dispatch tells the feature-developer to confirm each
control value, to `git add` the files it created, and to end with
`bash scripts/attest.sh -- bash scripts/gates.sh`, running the test command
through `bash scripts/attest.sh --` as well only when C-4 says it is not
already inside the full run. On return the orchestrator reads the files, then
`bash scripts/attest.sh check -- bash scripts/gates.sh`: `fresh`, `exit: 0`
and the log's `All required gates passed` line. The existing sentences stay:
run a command yourself, directly, only when its answer is not `fresh`, and
say in the story which it was.

*`**GREEN → GATES.**`* New order, replacing "Set the phase, then, before
`gates.sh`, run every entry..." through "Then dispatch a feature-developer":

1. Set the phase.
2. Run every `## Deferred verifications` entry that names GATES, with
   `scripts/mutate.sh`, and paste the result (unchanged text, including the
   budget sentence and `WAIVED`).
3. `bash scripts/mutate.sh --check`. Not clean: stop, as `gates.sh` would
   have.
4. `bash scripts/attest.sh check -- bash scripts/gates.sh`. `fresh` with
   `exit: 0` and the passing verdict line in the log: the full run GREEN made
   stands. Write one line in `## Notes`:
   `- GATES (<date>): GREEN's full gate run stands, tree <hash>; not run again.`
5. Otherwise (`stale`, `void`, `none`, or a non-zero `exit:`): dispatch the
   feature-developer on the GATES row exactly as today. The brief, the queue
   paragraph, the stamp paragraph, `BLOCKED` and its four steps are unchanged.

A deferred verification that fails (the mutation was not caught) means a test
is wrong: that is the existing return to RED, the tree then changes, and the
record goes `stale` by itself. A mutation that could not be restored exits 90
and step 3 stops the phase.

**C-4. When the standalone test command may be dropped.** GREEN's developer
runs `bash scripts/gates.sh --list`. If the test command in its brief is,
word for word, the command of a configured gate that the full run runs (not
`ondemand`, not `<unconfigured>`), the full run already ran it and it is not
run again; the developer says so in its report, naming the gate id.
Otherwise it attests the test command as today and the orchestrator checks
that record as today. In this repository every gate is `<unconfigured>`, so
the test command is always attested.

**C-5. Pins, and the two this story supersedes.** Checked against the tree at
PLANNED; RED re-checks and states it in the handoff.

| Suite | Pin | Effect |
|---|---|---|
| `attest.test.sh` 953, 1131, 1134 (HARNESS-084 AC-5) | feature-developer `## Method`: no line contains `` `bash scripts/gates.sh` ``; reason `still runs the full gate run in GREEN` | **Superseded.** The rule inverts: a step must contain the attested full run; new reason `does not close GREEN with the attested full run`. A bare `` `bash scripts/gates.sh` `` not through `attest.sh` is still reported, as `runs the full gate run outside attest.sh` |
| `attest.test.sh` 954, 1137, 1140 (same) | feature-developer `## Method`: a line contains `bash scripts/attest.sh -- bash scripts/gates.sh --fast`; reason `does not run --fast through attest.sh` | **Superseded** for feature-developer only: the row is removed. The test-developer rows (968, 1147) are unchanged |
| `attest.test.sh` 975-979 | advance-story `PLANNED → RED` and `RED → GREEN` each contain `bash scripts/attest.sh check` and not `run the tests yourself` | Still satisfied; C-3 keeps both |
| `attest.test.sh` 936, 1167-1185 | no `allowed-tools` entry equal to `Bash(bash scripts/attest.sh:*)` | Untouched: this story changes no `allowed-tools` |
| `dispatch.test.sh` 62-82, 620-662 (HARNESS-085 AC-1) | `GREEN → GATES` region carries `feature-developer`, `GATES row`, both attest spans, `exit status`, `last line`, `duration`, `log` | Still satisfied: the dispatch stays, as step 5 |
| `run-queue.test.sh` 1616-1621 (HARNESS-120 AC-6 b) | same region names `bash scripts/run-status.sh`, the never-stop sentence, `queued behind` | Still satisfied: paragraph unchanged |
| `dispatch.test.sh` 734-816, 900-937 (HARNESS-085 AC-4, HARNESS-095 AC-3) | complete-story's GATES → REVIEW bullet and lead-po's long-run paragraph name `feature-developer`, `verdict`, `GATES row`, the `--changed` check | Still satisfied: AC-8 edits other bullets and adds a sentence |
| `gate-reminder.test.sh` 161, 166 | a stamp older than the phase blocks in GREEN and in GATES | Still satisfied: those stamps have no `TREE` line, which is control (c) |
| `gate-reminder.test.sh` 226, 438-446 | a `--fast` run in GREEN is what GREEN asked for | Still satisfied: the hook does not change in GREEN. The label text is RED's to judge |
| `dispatch.test.sh` 502, 1367; `procedure.test.sh` 607 | the string `RED and GREEN each end with ...--fast` | Fixture text those suites write themselves, not a reading of the real file. Unaffected |
| `selftest-needed.test.sh` 866-885, 1039-1068 | `CLAUDE.md`'s `--suites` lines and their placement in `## Running things` | Edit `CLAUDE.md` in place; add or remove no line above the `--suites` paragraph |
| `settings.test.sh` 250-396 | the `last-gate-run` row and its deny rule | Untouched; C-6 edits the paragraph below the table, not the row |

*Amended in RED (2026-12-02), test-developer: the pins as written.* Re-checked
against release 152; line numbers moved but every row above holds as stated,
and the two superseded rows are changed in RED, not left for GREEN. In
`attest.test.sh`, `attest_problems`' feature-developer rows are now one call,
`fd_close_problem`, judged over the `## Method` list flattened (a span wrapped
over a line break is one span), reporting at most one line, the first that
applies:

1. no `bash scripts/attest.sh -- bash scripts/gates.sh` + closing backtick:
   `.claude/agents/feature-developer.md: does not close GREEN with the attested full run`
2. a bare `` `bash scripts/gates.sh` ``:
   `...: runs the full gate run outside attest.sh`
3. no `git add` before the first closing span:
   `...: does not stage the created files before the closing run`
4. "end/close (GREEN) with" directly followed by a code span holding `--fast`
   (ERE ``([Ee]nds?|[Cc]loses?)( GREEN)? with `[^`]*--fast` ``):
   `...: still closes GREEN with --fast`

AC-6 to AC-8 are a new guard beside it, `green_close_problems <root>`, one line
per site at most, the first that applies (needles: `CHECK_FULL` =
`bash scripts/attest.sh check -- bash scripts/gates.sh` + closing backtick;
`ATTEST_FULL` as above):

- advance-story `**PLANNED → RED.**`: lacks
  `bash scripts/attest.sh check -- bash scripts/gates.sh --fast` ->
  `.claude/commands/advance-story.md: PLANNED → RED does not check --fast`.
- `**RED → GREEN.**` (to the next `**X → Y.**` line): no `CHECK_FULL` ->
  `...: RED → GREEN does not check GREEN's full gate run`; else names
  `gates.sh --fast` anywhere -> `...: RED → GREEN still checks --fast`; else
  no `` `exit: 0` `` -> ``...: RED → GREEN does not require `exit: 0` ``.
- `**GREEN → GATES.**` (to `**GATES → REVIEW.**`), first occurrences: no
  `` `bash scripts/mutate.sh --check` `` -> ``...: GREEN → GATES does not run
  `bash scripts/mutate.sh --check` ``; no `CHECK_FULL` -> `...: GREEN → GATES
  does not check GREEN's full gate run`; no `## Deferred verifications` ->
  ``...: GREEN → GATES does not name `## Deferred verifications` ``; the first
  `feature-developer` before any of the three -> `...: GREEN → GATES
  dispatches before it checks`; the three not in that order -> `...: GREEN →
  GATES checks out of order`; no `` not `fresh` with `exit: 0` `` (lines
  joined by one space) -> `...: GREEN → GATES does not say it dispatches only
  when the record is not fresh`.
- `complete-story.md` (body after frontmatter) and `lead-po.md`
  `## Orchestrating`: a "GREEN ends with --fast" saying (below) -> `<f>: still
  says GREEN ends with --fast`; else no block (a paragraph, or one list item)
  holding both `ATTEST_FULL` and `GREEN` -> `<f>: does not say GREEN ends with
  the attested full run`; else no block holding both `CHECK_FULL` and
  `` not `fresh` `` -> `<f>: does not say GATES runs the full gates again
  only when the record is not fresh`.
- `CLAUDE.md`, `tdd-cycle/SKILL.md`, `quality-gates/SKILL.md`, whole file:
  a saying -> `<f>: still says GREEN ends with --fast`.

The sayings, each the shape of a sentence the tree holds today, matched on the
file flattened: `RED and GREEN (each |both )?end with`; `[Ee]nd RED and GREEN
with`; ``GREEN (ends|closes) with `[^`]*--fast` ``; `— for RED and GREEN`;
`` `--fast` exists because RED and GREEN ``. "RED ends with `--fast`" matches
none of them.

The supersession is recorded here, as HARNESS-098 did for HARNESS-096: the
HARNESS-084 story file is DONE and is not edited, its describe keeps its name,
and a comment there names this story. HARNESS-084 kept the full run out of
GREEN because GATES was going to run it anyway; this story is the decision
that GATES does not, when GREEN's record is fresh.

**C-6. The other prose.**

- `complete-story.md`: the bullet "**RED and GREEN each end with
  `bash scripts/gates.sh --fast`.**" becomes RED ends with `--fast`, GREEN
  ends with the attested full run; the next bullet's "RED and GREEN run the
  test command and `--fast`" follows; one sentence says GATES runs the full
  gates again only when `attest.sh check` is not `fresh` with `exit: 0`.
- `lead-po.md`, `## Orchestrating`: "Its tests and `--fast` ran through" names
  GREEN's full run too; the long-runs paragraph says the full `gates.sh` is
  GREEN's closing run and is dispatched on the GATES row only when that
  record is not fresh.
- `feature-developer.md`: step 6 per AC-5 and C-4; the last sentence "The
  full gate run is not yours in GREEN: GATES runs it." goes. "When you are
  dispatched for GATES" is unchanged.
- `CLAUDE.md`: the `--fast` comment "for RED and GREEN" and the paragraph
  beginning "`--fast` exists because" say RED, and say GREEN closes with the
  full run.
- `tdd-cycle/SKILL.md` lines 38 and 468, `quality-gates/SKILL.md` line 338:
  the same correction, in place.
- `.claude/state/README.md`: the `last-gate-run` paragraph names `TREE=`
  beside `RESULT=` and `FULL=`.
- `gate-reminder.sh`'s two block messages still offer `--fast` "in GREEN".
  They stay: `--fast` in GREEN still satisfies the hook, and the messages are
  pinned.

**C-7. Oracle partition.** AC-1 to AC-4: mechanical; pin exact lines, exact
messages, exit statuses. Fixtures are the suites' own (`gates.test.sh` and
`gate-reminder.test.sh` already build stamped trees; `gate-reminder.test.sh`
128-135 sets stamp and state times with `touch -t`). AC-5 to AC-8: mechanical
prose pins, each needle a code span closed by its backtick, so that
`...gates.sh --fast` cannot satisfy `...gates.sh`. No criterion is
oracle-free and none carries a threshold.

**C-8. Baseline (the audit's, not re-measured here).** 86 trees with both a
passing attested `--fast` and a full run on the same hash; `--fast` minutes
on them: manga-translator 554, fantasy-world-builder 147, clean_calendar 64.
Not a criterion. Re-measured at PLANNED instead: the GATES-row dispatch whose
only job was the full gate run happened 195 times since 2026-11-01, at a
median of 5 model turns and about 175 k tokens each.

**C-9. Floors.** `gates` 1002, `gate-reminder` 32, `attest` 179 in
`floors.conf` and in the copy in `floors.test.sh` (HARNESS-131 moved it there). RED reads the executed
counts; GREEN raises both copies in the same commit.
*Amended in RED (2026-12-02), test-developer, on the orchestrator's brief:*
RED raised both copies itself, to the executed counts measured in RED -
`gates` 1051, `gate-reminder` 75, `attest` 222 - with the measurement in a
`floors.conf` comment, as earlier stories did. Every new assertion is
unconditional, so the counts do not move in GREEN. GREEN does not touch
either floor file.

**No existing export changes signature.** `gate_tree_hash` is called, not
changed. The stamp gains a line; its readers are `gate-reminder.sh`
(`stamp_value`, by key) and `gate-reminder.test.sh`, `gates.test.sh` and
`settings.test.sh` fixtures, none of which reads it by line position (RED
confirms with `grep -n last-gate-run .claude/tests/*.sh scripts/*.sh
.claude/hooks/*.sh`).

## Deferred verifications

**DV-1. The defect put back: the hook goes back to the clock.** With the new
branch of `.claude/hooks/gate-reminder.sh` disabled, so that a stamp older
than the phase change always blocks, AC-3's main assertion (a full run on the
unchanged tree does not block in GATES) must go red, and controls (a) to (e)
must stay green. RED cannot run this: the branch does not exist yet.
**Owner: GATES.** The expression is the feature-developer's to write against
the line it added; the command is `bash scripts/selftest.sh gate-reminder`.

Result (GATES, 2026-12-02, orchestrator): line 160's `&& ! full_run_stands` removed through `mutate.sh`. Exactly AC-3's two main assertions went red; controls (a) to (e) and every other case stayed green (73 passed, 2 failed). Restore verified.

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by 160s/ \&\& ! full_run_stands//) ===
    FAIL allows: AC-3: GATES, FULL=yes, TREE equal to gate_tree_hash now, the run made before the phase change
         blocked with: The last gate run for story T-1 happened before the story entered GATES, so nothing has judged the code this phase produced. Run the gates:    bash scripts/gates.sh          in GATES: the full run, recorded in the story   bash scripts/gates.sh --fast   in GREEN: are the tests admissible to the gates
    FAIL silent: AC-3 (C-2): and with a passing run and nothing changed since, it says nothing either
         it blocked: The last gate run for story T-1 happened before the story entered GATES, so nothing has judged the code this phase produced. Run the gates:    bash scripts/gates.sh          in GATES: the full run, recorded in the story   bash scripts/gates.sh --fast   in GREEN: are the tests admissible to the gates

gate-reminder: 73 passed, 2 failed
FAIL gate-reminder  did 73 units of work, below the floor of 75 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_gate-reminder.sh.20261202T185018Z.1758113.bak) ===
```

**DV-2. Earning AC-2, which passes on arrival.** `gates.sh` already records
in GREEN, so AC-2's assertions are written against existing code and never
fail in RED. With `scripts/gates.sh` mutated so that a full run in the
fixture is not recorded (the `if [ -z "$STORY" ]` test of the record block
forced true), AC-2's `## Gate results` assertions must go red. One mutation,
against `bash scripts/selftest.sh gates`. **Owner: GATES.**

Result (GATES, 2026-12-02, orchestrator): line 1273's `if [ -z "$STORY" ]; then` forced to `if true; then` through `mutate.sh`. Every AC-2 assertion went red, the twin included. The other 55 failures are older stories' recording assertions, which the same mutation disables (988 passed, 63 failed). Restore verified; `mutate.sh --check` clean afterwards.

```
=== mutate: scripts/gates.sh (1 line(s) changed by 1273s/if \[ -z "\$STORY" \]; then/if true; then/) ===
    FAIL AC-2: the run in GREEN says it recorded, whole line
         expected: 1
         actual:   0
    FAIL AC-2: ## Gate results holds the marker, whole line
         expected: 1
         actual:   0
    FAIL AC-2: and one run: line
         expected: 1
         actual:   0
    FAIL AC-2: and one commit: line
         expected: 1
         actual:   0
    FAIL AC-2: and one tree: line holding gate_tree_hash now
         expected: 1
         actual:   0
    FAIL AC-2: and result: pass
         expected: 1
         actual:   0
    FAIL AC-2: check-boundaries.sh prints the ok line: gate record matches the working tree, for that tree
         expected: 1
         actual:   0
    FAIL AC-2 twin: one line '(not recorded: 1 untracked gated file(s) ...)'
         expected: 1
gates: 988 passed, 63 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261202T185226Z.1761956.bak) ===
```

**DV-3. A real line, not a fixture: the stamp of this repository.** After
GREEN's closing `bash scripts/attest.sh -- bash scripts/gates.sh` on this
story's own branch, the real `.claude/state/last-gate-run` must hold a
`TREE=` line equal to the `tree:` in this story's `## Gate results`; and
after DV-1 and DV-2 have run and restored,
`bash scripts/attest.sh check -- bash scripts/gates.sh` must still answer
`fresh`, unless a gated file changed in between, in which case it says
`stale` and the story records which file. This is the first story to follow
its own procedure. RED cannot run it: nothing writes the line yet.
**Owner: GATES.**

Result (GATES, 2026-12-02, orchestrator): first half, after GREEN's closing run: the stamp held `TREE=cf10e6f257114c98fb17e5914ebf5d8f262d8ab0`, and `## Gate results` held the same `tree:`. Second half: after DV-1 and DV-2 restored, `attest.sh check -- bash scripts/gates.sh` still answered `status: ok`, `exit: 0` on tree 576c82f1, so the mutations left nothing behind. Then `.claude/harness/VERSION` was bumped to 153, a gated file, as Context predicts, and the full run was made again: stamp and record agree once more.

```
TREE=6d2d4d7b0751b05bf611c71060e98212fdbfac17          (.claude/state/last-gate-run)
    tree:   6d2d4d7b0751b05bf611c71060e98212fdbfac17   (## Gate results)
    result: pass (0 ran, 7 unconfigured, 0 known)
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

Planned by `bash scripts/plan.sh write HARNESS-134` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of four (HARNESS-133 to 136).
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- DIFF-REVIEW, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-02; no override reported. Round 1.
- RED (R-1), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- GATES (review fixes 1, 3, 4), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- DIFF-REVIEW, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-02; no override reported. Round 2.
- GATES (review round 2 fixes), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- DIFF-REVIEW, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-02; no override reported. Round 3.
- GATES (self-test), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
## Out of scope

- RED's runs. RED still ends with the test command and `--fast`, both
  attested, both red on purpose.
- Who runs the full gates when they do run at GATES, and the self-test:
  HARNESS-135.
- What `/advance-story` injects: HARNESS-136.
- `plan.sh`'s `advance-story` or `complete-story` recommendation (audit
  CY-1) and CI's `unit` gate (CI-5). Both are held for the user.
- `check-boundaries.sh`, `attest.sh`, `mutate.sh`, `phase.sh`, `lib.sh`: read,
  not changed. No new hash, no new record.
- Removing `--fast`, or changing what `slow` means. GREEN may still run
  `--fast` for a quick look; it is no longer the closing run and the
  orchestrator no longer checks for it.
- Making the Stop hook's changed-code note use the new `TREE` line instead of
  modification times.
- Moving this repository's `VERSION` bump from GATES into GREEN. Context says
  what it costs; it is a habit of this repository, not harness procedure.
- A helper script that decides C-4. It is one comparison against
  `gates.sh --list`, made by the developer and reported.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All in bash suites; every assertion runs unconditionally, so the executed
count is the same in RED and GREEN.

- **`gates.test.sh`, block `HARNESS-134 AC-1` / `AC-2`** (integration: the real
  `gates.sh` in a project fixture `F134` of its own). AC-1: after a full
  recorded run, `--fast`, `--gate unit`, `--required`, a failing run, a
  BLOCKED run and a run refused for an untracked file, the stamp has exactly
  one line beginning `TREE=` and it is the whole line `TREE=<gate_tree_hash>`
  (hash computed independently by the fixture's lib.sh, refused if not a
  hash); after the full run it equals the `tree:` the run wrote. Control: one
  byte of `src/main.ts` changed and the stamp's `TREE` no longer matches.
  C-1 pin: with no repository the stamp says `TREE=unavailable`. AC-2: a full
  run in GREEN with the created file staged records marker, `run:`,
  `commit:`, `tree:`, `result: pass`, stamp `FULL=yes`; after
  `phase.sh set` GATES then REVIEW and a commit, `check-boundaries.sh`
  prints `ok    gate record matches the working tree (tree <hash>)`. Twin:
  the created file left untracked gives the `(not recorded: 1 untracked
  gated file(s) ...)` line and exit 1. AC-2 passes on arrival (DV-2).
- **`gate-reminder.test.sh`, block `HARNESS-134 AC-3`** (the real hook over
  the suite's fixture). Main: GATES, `FULL=yes`, `TREE` = `gate_tree_hash`,
  stamp older than `current-story.env` -> allowed, and silent (C-2). Controls
  (a)-(e), each blocking with `before the story entered GATES|GREEN`: (a)
  tracked source edited; (b) `FULL=no`; (c) no `TREE` line, and `TREE=`
  empty; (d) phase GREEN; (e) no repository, with the real hash and with
  `TREE=unavailable` (equal to what the hash prints there); plus
  `TREE=unavailable` with the repository present.
- **`attest.test.sh`, block `HARNESS-134 AC-4`** (project fixture): GREEN's
  attested full run, phase to GATES, `mutate.sh src/main.ts ... -- true`
  restored -> hook allows, `attest.sh check -- bash scripts/gates.sh` is
  `fresh`, exit 0. Control: the edit left in -> hook blocks, check `stale`,
  exit 1.
- **`attest.test.sh`, `attest_problems` (AC-5)**: HARNESS-084's two
  feature-developer rows superseded by `fd_close_problem`; regressions in a
  compliant-by-construction tree, one line each.
- **`attest.test.sh`, `green_close_problems` (AC-6, AC-7, AC-8)**: a new
  structural guard with its own compliant tree (`gc_tree`), silent on the real
  tree once GREEN lands; regressions one line each, including today's text for
  every site the ACs name as a control.

## Handoff: RED -> GREEN

Written by the test-developer, 2026-12-02, dispatched on `opus`, resolved
Opus 5.5 (`claude-opus-5-5`); no override reported.

### Commands

    bash scripts/attest.sh -- bash scripts/selftest.sh gates          # AC-1, AC-2 (about 7 min here)
    bash scripts/attest.sh -- bash scripts/selftest.sh gate-reminder  # AC-3
    bash scripts/attest.sh -- bash scripts/selftest.sh attest         # AC-4..AC-8
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

Records, all on tree `b1a489b409f277295dbdd134a7a962eb229f8d71` (this file is
docs and does not move it):

| Command | `exit:` | `last:` | log |
|---|---|---|---|
| `selftest.sh gates` | 1 | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261202T074321Z.1510831.log` |
| `selftest.sh gate-reminder` | 1 | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261202T075015Z.1532623.log` |
| `selftest.sh attest` | 1 | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261202T074134Z.1505510.log` |
| `selftest.sh floors` | 0 | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261202T074309Z.1510449.log` |
| `gates.sh --fast` | 0 | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261202T075058Z.1534582.log` |

`--fast` is green because every gate in this repository is unconfigured: the
artifact is judged by the suites, not the gates (Context). No suite failed on
a timeout, a config error or a lint rule; every red is an assertion below.

### The failures, verbatim, and why each is the right one

`gates` - 17 reds, every one an assertion that reads a `TREE=` line, which
`gates.sh` does not write yet. Every AC-2 assertion passes (on arrival; DV-2).

```
  HARNESS-134 AC-1  every run that writes the gate stamp writes TREE=<gate_tree_hash>
    FAIL AC-1 full run: the stamp has exactly one line beginning TREE=
         expected: 1
         actual:   0
    FAIL AC-1 full run: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
         expected: 1
         actual:   0
    FAIL AC-1: after a full recorded run the stamp's TREE equals the tree: line the same run wrote into ## Gate results
         expected: 1
         actual:   0
    FAIL AC-1 --fast: the stamp has exactly one line beginning TREE=
    FAIL AC-1 --fast: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
    FAIL AC-1 --gate unit: the stamp has exactly one line beginning TREE=
    FAIL AC-1 --gate unit: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
    FAIL AC-1 --required: the stamp has exactly one line beginning TREE=
    FAIL AC-1 --required: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
    FAIL AC-1 a failing run: the stamp has exactly one line beginning TREE=
    FAIL AC-1 a failing run: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
    FAIL AC-1 a blocked run: the stamp has exactly one line beginning TREE=
    FAIL AC-1 a blocked run: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
    FAIL AC-1 a run refused for an untracked file: the stamp has exactly one line beginning TREE=
    FAIL AC-1 a run refused for an untracked file: and that line is TREE=<what gate_tree_hash prints for this tree>, whole
    FAIL AC-1 control: while the stamp's TREE is still a hash (it did not simply go missing)
         expected: yes
         actual:   no: []
    FAIL C-1: and the stamp says TREE=unavailable, once, whole
         expected: 1 1
         actual:   0 0

gates: 1034 passed, 17 failed
FAIL gates  did 1034 units of work, below the floor of 1051 in .claude/tests/floors.conf
```

(Each elided `expected: 1 / actual: 0` pair is in the log as shown for the
first three.)

`gate-reminder` - 2 reds: the main case and its silence; the hook still blocks
on the clock. Every control passes (they block today, as they must after).

```
  HARNESS-134 AC-3: in GATES a full run on the unchanged tree stands, whenever it was made
    FAIL allows: AC-3: GATES, FULL=yes, TREE equal to gate_tree_hash now, the run made before the phase change
         blocked with: The last gate run for story T-1 happened before the story entered GATES, so nothing has judged the code this phase produced. Run the gates:    bash scripts/gates.sh          in GATES: the full run, recorded in the story   bash scripts/gates.sh --fast   in GREEN: are the tests admissible to the gates
    FAIL silent: AC-3 (C-2): and with a passing run and nothing changed since, it says nothing either
         it blocked: The last gate run for story T-1 happened before the story entered GATES, so nothing has judged the code this phase produced. Run the gates:    bash scripts/gates.sh          in GATES: the full run, recorded in the story   bash scripts/gates.sh --fast   in GREEN: are the tests admissible to the gates

gate-reminder: 73 passed, 2 failed
FAIL gate-reminder  did 73 units of work, below the floor of 75 in .claude/tests/floors.conf
```

`attest` - 3 reds: both guards over the real tree (the prose is unchanged),
and AC-4's hook assertion (same cause as AC-3). Every regression fixture
passes, i.e. each fires exactly its one line; AC-4's `fresh` assertion and
its control pass.

```
  AC-5  the guard is silent on the real tree
    FAIL attest_problems over REPO_ROOT prints nothing
         expected: 
         actual:   .claude/agents/feature-developer.md: does not close GREEN with the attested full run

  HARNESS-134 AC-6..AC-8  the guard is silent on the real tree
    FAIL green_close_problems over REPO_ROOT prints nothing
         expected: 
         actual:   .claude/commands/advance-story.md: RED → GREEN does not check GREEN's full gate run
         .claude/commands/advance-story.md: GREEN → GATES does not run `bash scripts/mutate.sh --check`
         .claude/commands/complete-story.md: still says GREEN ends with --fast
         .claude/agents/lead-po.md: does not say GREEN ends with the attested full run
         CLAUDE.md: still says GREEN ends with --fast
         .claude/skills/tdd-cycle/SKILL.md: still says GREEN ends with --fast
         .claude/skills/quality-gates/SKILL.md: still says GREEN ends with --fast

  HARNESS-134 AC-4  a restored mutation leaves GREEN's full run standing
    FAIL AC-4: after a restored mutation the Stop hook does not block in GATES
         expected: allow
         actual:   block

attest: 219 passed, 3 failed
FAIL attest  did 219 units of work, below the floor of 222 in .claude/tests/floors.conf
```

The real-tree output above is also the evidence for each "today's file is
reported with exactly one line" control on the tree as it stands: one line per
site. The controls themselves are fixtures carrying today's text verbatim
(`$WORK/*.today` in `attest.test.sh`), so they keep meaning something after
GREEN rewrites the files.

### Tests, one line each

`gates.test.sh`, block `HARNESS-134` (fixture `F134`, story T-1 on its own branch):
- `tree134 "AC-1 <kind>"` x7 (full, `--fast`, `--gate unit`, `--required`, failing, BLOCKED, refused for an untracked file): hash precondition; exactly one `^TREE=` line; that line is `TREE=<gate_tree_hash>` whole. AC-1.
- stamp's `TREE` equals the record's `tree:` after the full run, and that `tree:` is a hash. AC-1.
- control: one byte of `src/main.ts` changed -> `gate_tree_hash` is a hash, is not the stamp's `TREE`, and the stamp's `TREE` is a hash. AC-1 control.
- with `.git` moved away, `gate_tree_hash` is `unavailable` and the stamp says `TREE=unavailable` once. C-1.
- GREEN full run with `src/created134.ts` staged: `recorded in ...` line, exit 0, marker, `run:`, `commit:`, `tree:` = hash now, `result: pass (`, stamp `FULL=yes`; `phase.sh set` GATES and REVIEW exit 0; the commit moves no gated file; `check-boundaries.sh` prints `ok    gate record matches the working tree (tree <hash>)` and no `gates were recorded against tree` FAIL. AC-2.
- twin: an untracked created file -> one `(not recorded: 1 untracked gated file(s) are not in the tree this run would stamp` line, exit 1, nothing recorded. AC-2 twin.

`gate-reminder.test.sh`, block `HARNESS-134 AC-3`:
- main: allowed; and silent (C-2: the notes below the branch say nothing for a passing run with nothing changed). AC-3.
- (a) `src/main.ts` edited -> blocks `before the story entered GATES`; restoring restores the hash. (b) `FULL=no` -> blocks. (c) no `TREE` line; `TREE=` empty -> block. (d) phase GREEN -> blocks `before the story entered GREEN`. (e) `.git` moved away: real hash in the stamp -> blocks; `TREE=unavailable` (equal to what the hash prints there) -> blocks. Plus `TREE=unavailable` with the repository present -> blocks. AC-3 controls.

`attest.test.sh`:
- AC-4 block: preconditions (attested full run exit 0, `FULL=yes`, stamp older than state, `mutate.sh` exit 0, file back as HEAD); hook allows after the restored mutation; `attest.sh check -- bash scripts/gates.sh` is `fresh 0`. Control: edit left in -> hook blocks, check `stale 1`. AC-4.
- `attest_problems` over the real tree silent; compliant tree silent; feature-developer regressions `fd-full`, `fd-full-cont` (bare run), `fd-today` (AC-5 control), `fd-fast-span` (backtick anchor), `fd-close-out`, `fd-no-add`, `fd-add-after`, `fd-end-fast`, `fd-ends-fast`, and `fd-wrapped` (silent). AC-5.
- `green_close_problems` over the real tree silent; `gc_tree` silent; `rg-today` (AC-6 control), `rg-span`, `rg-fast`, `rg-exit`, `pr-fast`; `gg-today`, `gg-no-mc` (AC-7 control b), `gg-dispatch-first` (AC-7 control a), `gg-no-check`, `gg-no-dv`, `gg-order`, `gg-ungated`; `cs-today`, `cs-no-full`, `cs-no-check`, `cs-green-fast`, `lp-today`, `lp-no-check`, `lp-out`, `cm-today`, `cm-comment`, `cm-para`, `td-today`, `td-end`, `qg-today` (AC-8 controls and pins); a missing site. AC-6, AC-7, AC-8.

### Files touched

- `.claude/tests/gates.test.sh`, `.claude/tests/gate-reminder.test.sh`, `.claude/tests/attest.test.sh` - the tests above.
- `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` - `gates` 1051, `gate-reminder` 75, `attest` 222 (C-9 as amended), with the measurement in a `floors.conf` comment.
- this story: `## Test plan`, this handoff, and amendments to C-1, C-5 and C-9 (each marked "Amended in RED").

No new file was created; nothing to `git add` beyond the modified files.

### What the tests pin (the "export shape")

- **The stamp** (`scripts/gates.sh`): every stamp-writing run writes exactly one line `TREE=<h>`, `<h>` = `gate_tree_hash` for the tree at that moment, `TREE=unavailable` with no repository; after a recorded full run `<h>` equals the record's `tree:`. Not pinned: the line's position in the stamp, the variable name, where the hash is computed (C-1 as amended: only lines 93 and 801 and the line count above 801 are fixed).
- **The hook** (`.claude/hooks/gate-reminder.sh`): in GATES with `FULL=yes` and a `TREE` that is neither empty nor `unavailable` and equals `gate_tree_hash` now, a stamp older than `current-story.env` does not block; everything else blocks with the existing text (`before the story entered <PHASE>`). Not pinned: how `TREE` is read (`stamp_value TREE` is the obvious one), or the order of the conditions; C-2 asks that the hash be computed only inside that branch.
- **The prose**: exactly the needles and reasons in C-5 as amended. GREEN's wording is free inside them. Things that trip the guards and are easy to write by accident:
  - in `**RED → GREEN.**`, any `gates.sh --fast` at all (even "may still run `bash scripts/gates.sh --fast`"); write `--fast` alone if it has to be mentioned;
  - in `**GREEN → GATES.**`, the word `feature-developer` before the record check (say "the developer" in steps 1-4); the needle `` not `fresh` with `exit: 0` `` must appear (lines are joined by one space, so a line break inside it is fine);
  - in `complete-story.md` and `lead-po.md`, the attested full run and the word `GREEN` must share one paragraph or one list item, and so must the full-run check and `` not `fresh` ``;
  - in feature-developer `## Method`, `git add` must appear before the closing span; "end/close with `...--fast`" anywhere in the list fires.

### Negative controls (all executed in RED; these suites do not fail at import)

| Control | Threshold / expectation | Measured in RED | GREEN confirms |
|---|---|---|---|
| AC-1: one byte of `src/main.ts` changed | `gate_tree_hash` != stamp `TREE` | passes (trivially: no `TREE` yet); "stamp's TREE is a hash" red | all three green |
| AC-2 twin: untracked created file | refusal line, exit 1 | refusal line 1, exit 1 | unchanged |
| AC-3 (a) source edited | blocks, `before the story entered GATES` | blocks | still blocks |
| AC-3 (b) `FULL=no` | blocks | blocks | still blocks |
| AC-3 (c) no `TREE`; `TREE=` | blocks | blocks | still blocks |
| AC-3 (d) GREEN | blocks, `...entered GREEN` | blocks | still blocks |
| AC-3 (e) no repo, real hash; no repo, `TREE=unavailable` | blocks | blocks; `gate_tree_hash` printed `unavailable` | still blocks |
| AC-3 `TREE=unavailable`, repo present | blocks | blocks | still blocks |
| AC-4 control: edit left in | hook blocks; check `stale`, exit 1 | `block`; `stale 1` | unchanged |
| AC-5 control: today's step 6 | exactly `...does not close GREEN with the attested full run` | that line, alone | unchanged (fixture text) |
| AC-6 control: today's `RED → GREEN` | exactly `...RED → GREEN does not check GREEN's full gate run` | that line, alone | unchanged |
| AC-7 control (a): dispatch before checks | `...dispatches before it checks` | that line, alone | unchanged |
| AC-7 control (b): no `mutate.sh --check` | `` ...does not run `bash scripts/mutate.sh --check` `` | that line, alone | unchanged |
| AC-8 controls: today's five files | one line each, as in the real-tree output above | one line each | unchanged |

The controls that block today pass for the right reason only if GREEN's branch
is narrow; DV-1 is what shows the main case depends on the branch.

### Callers and pins (C-5, re-checked on release 152)

- Superseded and changed here: `attest.test.sh` HARNESS-084 AC-5's two
  feature-developer rows (`still runs the full gate run in GREEN`, `does not
  run --fast through attest.sh`) and their four regressions (`fd-full`,
  `fd-full-cont` re-pointed; `fd-fast`, `fd-fast-out` removed). The
  test-developer rows are unchanged.
- Still satisfied after GREEN if GREEN keeps them (none of these suites is
  changed in RED; GREEN should run each after the prose, one at a time):
  `attest` (`bash scripts/attest.sh check` in PLANNED → RED, RED → GREEN,
  complete-story's body and lead-po's `## Orchestrating`; no `run the tests
  yourself` in either region); `dispatch` (GREEN → GATES still carries
  `feature-developer`, `GATES row`, both full-run attest spans, `exit
  status`, `last line`, `duration`, `log`; lead-po's long-run paragraph keeps
  the `--changed` span, `feature-developer`, `GATES row` and the `--changed`
  check; `every rung is something you run, not` stays out); `run-queue`
  (GREEN → GATES keeps `bash scripts/run-status.sh`, the never-stop sentence,
  `queued behind`); `procedure` (complete-story's GATES → REVIEW bullet);
  `story` (complete-story and lead-po name `bash scripts/story.sh section`);
  `briefs` (feature-developer step 2 points at the reuse ladder); `policy`
  (advance-story, complete-story and tdd-cycle keep deferring to `Mutation
  work per story`, name no `mutation-tester`, carry no "two/three
  mutations"); `selftest-needed` (CLAUDE.md's `--suites` lines, their
  paragraph and its position: edit lines 164 and 217-222 in place);
  `reporting` (CLAUDE.md's reporting section); `shipped-docs` (no
  `docs/wiki/` reference added to a skill).
- Fixture text, unaffected: `dispatch.test.sh` 502, 1367 and
  `procedure.test.sh` 607 write `RED and GREEN each end with ...` into their
  own fixtures.
- Stamp readers: none reads `last-gate-run` by line position
  (`grep -n last-gate-run` over tests, scripts and hooks); `settings.test.sh`
  reads only the README row, which C-6 does not touch.

### What GREEN changes, file by file

- `scripts/gates.sh` (C-1 as amended): one `TREE=<hash>` line in each of the
  three stamp `printf`s, the hash computed once and reused by
  `record_in_story`; `unavailable` when the hash is.
- `.claude/hooks/gate-reminder.sh` (C-2): the skip branch on the
  "before the story entered" block, GATES only.
- `.claude/commands/advance-story.md` (C-3): RED → GREEN and GREEN → GATES as
  pinned above.
- `.claude/agents/feature-developer.md` (C-4, C-6): step 6 per AC-5, the C-4
  `gates.sh --list` comparison, the "not yours in GREEN" sentence gone.
- `.claude/commands/complete-story.md`, `.claude/agents/lead-po.md`,
  `CLAUDE.md`, `.claude/skills/tdd-cycle/SKILL.md` (lines 38 and 468),
  `.claude/skills/quality-gates/SKILL.md` (line 338) (C-6, AC-8).
- `.claude/state/README.md`: `TREE=` beside `RESULT=` and `FULL=` in the
  `last-gate-run` paragraph (not pinned by a test).
- `.claude/harness/VERSION`: the release bump.
- Not GREEN's: the floor files (raised in RED), any test file.

### Deferred verifications: declined in RED

I cannot run DV-1, DV-2 or DV-3: each needs the production change, and in
RED it does not exist. I ran none of them. GATES owns all three; the lines to
mutate:

- **DV-1**: the condition GREEN adds in `.claude/hooks/gate-reminder.sh` that
  skips the `if [ ! "$GATE_STAMP" -nt "$STATE_FILE" ]` block, forced false
  (so a stamp older than the phase always blocks), against
  `bash scripts/selftest.sh gate-reminder`. Expected: exactly the two AC-3
  reds above (`allows: AC-3: GATES, FULL=yes, ...` and its `silent:`), every
  control green. `attest`'s AC-4 hook assertion would also go red under the
  same mutation if run, but DV-1 names one suite.
- **DV-2**: in `scripts/gates.sh`, the record block's
  `if [ -z "$STORY" ]; then` (today line 1266, just under `# --- record ---`)
  forced true, e.g. `s/  if \[ -z "\$STORY" \]; then/  if true; then/`,
  against `bash scripts/selftest.sh gates`. Expected red: AC-2's
  `the run in GREEN says it recorded`, `## Gate results holds the marker`,
  `run:`, `commit:`, `tree:`, `result: pass`, and the `check-boundaries.sh`
  ok line; AC-1's `TREE equals the tree: line` red too. Check that the
  expression matches only that line: `mutate.sh` prints the count.
- **DV-3**: after GREEN's closing `bash scripts/attest.sh -- bash
  scripts/gates.sh` on this branch, the real `.claude/state/last-gate-run`
  holds `TREE=` equal to this story's `## Gate results` `tree:`; after DV-1
  and DV-2 restore, `bash scripts/attest.sh check -- bash scripts/gates.sh`
  still `fresh` (or `stale` naming the file that changed).

### GREEN: negative controls confirmed (2026-12-02, feature-developer)

Every control in the table above was executed against the shipped code
(`scripts/gates.sh` with the `TREE=` line, `.claude/hooks/gate-reminder.sh`
with the `full_run_stands` branch) in the attested runs of
`selftest.sh gates` (1051 / 0), `selftest.sh gate-reminder` (75 / 0) and
`selftest.sh attest` (222 / 0). Measured values match RED's column; no
divergence:

- AC-1 control: `gate_tree_hash` after one changed byte is a hash and differs
  from the stamp's `TREE`, which is a hash - all three now green (in RED the
  "stamp's TREE is a hash" half was red because no `TREE` existed).
- AC-2 twin: the untracked-file refusal line, exit 1 - unchanged.
- AC-3 (a)-(e) and `TREE=unavailable` with a repository: each still blocks
  with `before the story entered GATES|GREEN`. The branch is reached only in
  GATES with `FULL=yes` and a `TREE` neither empty nor `unavailable`, so (b),
  (c), (d) and the unavailable cases never compute the hash; (a) and (e) with a
  real hash compute it and it differs (or is `unavailable`).
- AC-4 control: the edit left in - hook `block`, check `stale 1`; unchanged.
- AC-5 to AC-8 controls: the fixture texts each give their one line,
  unchanged; the real tree is now silent under both guards.

C-4 for this repository: every gate is `<unconfigured>`, so the test command
(each suite) was attested on its own as well as the closing full run.

### Discovered

- `gates.sh` runs and writes its stamp with no git repository (measured on a
  fixture with `.git` moved away and `GIT_CEILING_DIRECTORIES` set), so
  `TREE=unavailable` is reachable and pinned.
- `attest.sh check` already answers `fresh` after a restored `mutate.sh` run
  (measured in a fixture before writing AC-4): finding 4 holds. Only the hook
  is missing.
- The floor files classify `harness`, not `test`; C-9's "GREEN raises them"
  was possible under the lock. RED raised them on the orchestrator's brief.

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

### R-1 (a carried-over failing run was not pinned)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-02, diff review round 1, finding 2

* **Which test, and what was wrong.** Not a wrong assertion but a missing
  one, in `.claude/tests/gate-reminder.test.sh`'s HARNESS-134 block. Every
  fixture stamp the block wrote (`stamp134`) said `RESULT=pass`, and the
  existing fail and blocked note tests (H16, H17) use stamps newer than the
  phase change, so they never enter the new `full_run_stands` branch. C-2's
  promise that a full run carried into GATES with `RESULT=fail` or
  `RESULT=blocked` is still reported, not hidden, rested on code order alone:
  rewriting the hook's line 160 as "if `full_run_stands`, exit 0" kept every
  assertion green.
* **How it was found.** Diff review round 1, finding 2, by reading the test
  file against C-2; route RED.
* **What it asserts now.** `stamp134` takes an optional third argument, the
  result (default `pass`, so every earlier call is unchanged). Four new
  assertions at the end of the block, with GATES, a `FULL=yes` stamp older
  than `current-story.env` and `TREE` equal to `gate_tree_hash` now:
  `RESULT=fail` is allowed and warns `FAILED`, and the message *begins with*
  `The last gate run for story T-1 FAILED, and that result is recorded in the story.`;
  `RESULT=blocked` is allowed and warns `BLOCKED`, and the message begins with
  `The last gate run for story T-1 reported BLOCKED: the environment refused to launch a required gate`.
  The opening is anchored (a `case "$w" in "$prefix"*` match in a new
  `assert_note_opens` helper), because a floating `FAILED` would also match a
  later note that merely mentions the word.
* **What earns it.** They passed on arrival (`gate-reminder: 79 passed, 0
  failed`), so one probe: an early `exit 0` when the stamp predates the phase
  and `full_run_stands` is true, inserted before the block at line 160, through
  `scripts/mutate.sh`. Exactly the four new assertions go red; the other 75
  stay green; the file is restored and verified with `cmp`.

```
$ bash scripts/mutate.sh .claude/hooks/gate-reminder.sh 's/^if \[ ! "\$GATE_STAMP" -nt "\$STATE_FILE" \] && ! full_run_stands; then$/[ ! "$GATE_STAMP" -nt "$STATE_FILE" ] \&\& full_run_stands \&\& exit 0; &/' -- bash scripts/selftest.sh gate-reminder
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/^if \[ ! "\$GATE_STAMP" -nt "\$STATE_FILE" \] && ! full_run_stands; then$/[ ! "$GATE_STAMP" -nt "$STATE_FILE" ] \&\& full_run_stands \&\& exit 0; &/) ===
  160 - if [ ! "$GATE_STAMP" -nt "$STATE_FILE" ] && ! full_run_stands; then
  160 + [ ! "$GATE_STAMP" -nt "$STATE_FILE" ] && full_run_stands && exit 0; if [ ! "$GATE_STAMP" -nt "$STATE_FILE" ] && ! full_run_stands; then
=== mutate: running bash scripts/selftest.sh gate-reminder ===
=== gate-reminder ===
    FAIL warns: R-1: GATES, a matching full run made before the phase change that FAILED
         the hook said nothing at all
    FAIL R-1: and the FAILED note is said as it is today, not hidden by the stamp standing
         expected to begin with: The last gate run for story T-1 FAILED, and that result is recorded in the story.
         actual:                
    FAIL warns: R-1: GATES, a matching full run made before the phase change that was BLOCKED
         the hook said nothing at all
    FAIL R-1: and the BLOCKED note is said as it is today, not hidden by the stamp standing
         expected to begin with: The last gate run for story T-1 reported BLOCKED: the environment refused to launch a required gate
         actual:                
gate-reminder: 75 passed, 4 failed
assertion floors: all 1 suite(s) met their declared floor (75 assertions executed, 75 declared).
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_gate-reminder.sh.20261202T194736Z.516.bak) ===
  160: if [ ! "$GATE_STAMP" -nt "$STATE_FILE" ] && ! full_run_stands; then
```

  (The mutated run's floor line reads 75 because the floor was still 75 when
  it ran; it is now 79.)
* **Floors.** `gate-reminder` 75 -> 79 in `.claude/tests/floors.conf` (with a
  dated comment) and `.claude/tests/floors.test.sh`.
* **Source.** Untouched: `git status` shows only the test file, the two
  floor files and this story. After the change, through `attest.sh`:
  `bash scripts/selftest.sh gate-reminder` exit 0, `last: 1 harness suite(s)
  passed.` (`gate-reminder: 79 passed, 0 failed`, log
  `.claude/state/attest-logs/20261202T194936Z.940.log`), and
  `bash scripts/selftest.sh floors` exit 0, `last: 1 harness suite(s) passed.`
  (`floors: 9 passed, 0 failed`). GREEN has nothing to change for R-1.

### R-2 (the AC-2 check-boundaries call did not clear CI's branch variable)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-02, upheld by read-only trace, no code of the claimant's run: with GITHUB_HEAD_REF set to the PR branch, check-boundaries.sh:259 takes it as the branch, :277-278 find no HARNESS-134 story in fixture F134 (only T-1 on story/T-1-fixture), :279-306 find no claimant, and :366-373 exit before the gate-record check at :525-535, so the ok line gates.test.sh:4532 counts is never printed; gates.test.sh:4531 is the one fixture call of check-boundaries.sh that does not clear GITHUB_HEAD_REF/PR_HEAD_SHA (boundaries.test.sh:36,374,580,4639 and worktree.test.sh:93-117 do, the latter documenting this defect); CI run 46995840240 (1059/1) and the local repro with the variable set (1050/1) show that single assertion red, and the 9-assertion difference is the MINGW skip at gates.test.sh:557-574 (3 names x 3 assertions), unrelated; remedy is the test-only prefix `GITHUB_HEAD_REF= PR_HEAD_SHA=` at :4531, no production change

Which test: `.claude/tests/gates.test.sh` line 4531, the AC-2 call of `check-boundaries.sh` in fixture F134. PR 224's CI gates run (46995840240) failed `gates: 1059 passed, 1 failed` on the AC-2 ok-line assertion: on a pull_request run GitHub sets `GITHUB_HEAD_REF`, `check-boundaries.sh` takes the story from it, finds no such story in the fixture and exits before judging T-1's record. The companion assertion ("does not refuse the record") was green on CI for the wrong reason, since nothing was judged. The call now clears `GITHUB_HEAD_REF` and `PR_HEAD_SHA`, as every other fixture call does. No assertion, needle or expected value changed. Made by the orchestrator, as a one-line mechanical prefix.

**Watched red.** The unchanged tree, run locally with the CI variable set (`GITHUB_HEAD_REF=story/HARNESS-134-a-full-gate-run-at-the-end-of-green-is-n bash scripts/selftest.sh gates`), reproduces CI exactly:

```
    FAIL AC-2: check-boundaries.sh prints the ok line: gate record matches the working tree, for that tree
         expected: 1
         actual:   0

gates: 1050 passed, 1 failed
FAIL gates  did 1050 units of work, below the floor of 1051 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
```

The fix, and the same run on the fixed tree with the variable still set, is the green half. The assertion's own discrimination against the production behaviour it pins is DV-2's mutation (recording disabled turns it red), already pasted.

    gates: 1051 passed, 0 failed     (fixed tree, GITHUB_HEAD_REF still set, through attest.sh: ok, exit 0)
    1 harness suite(s) passed.


```
-out="$( cd "$F134" && bash scripts/check-boundaries.sh "$H134_BASE" 2>&1 )"
+out="$( cd "$F134" && GITHUB_HEAD_REF= PR_HEAD_SHA= bash scripts/check-boundaries.sh "$H134_BASE" 2>&1 )"
```

## Diff review

### Round 1 (2026-12-02)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. No file changed. One command wrote into the worktree: timing `gate_tree_hash` creates and removes its own temporary index under `.claude/state/`.

What this change does: `gates.sh` now writes a `TREE=<gate tree hash>` line into `.claude/state/last-gate-run`, computed once per run and reused for the story's `tree:` record. The Stop hook stops blocking in GATES when the stamp is a full run whose `TREE` equals the tree now, even if the run was made before the phase change. The procedure prose moves the full gate run to the end of GREEN, and GATES repeats it only when `attest.sh check` is not `fresh` with `exit: 0`.

What was checked, with no finding:

- **Readers of the stamp.** Only `scripts/gates.sh` (writer) and `.claude/hooks/gate-reminder.sh` through `stamp_value`, which reads by key. No reader depends on line position.
- **Pinned lines.** `scripts/gates.sh` lines 93 and 801 are byte for byte what `sigpipe.test.sh` pins. The one edit above 801 (line 446) is one for one.
- **`RUN_TREE` ordering.** It is assigned at line 1234, and its only reader, `record_in_story`, is called once at line 1280.
- **Refused runs.** A run refused for a mutation, a wrong branch or untracked gated files sets `FULL=no` before the stamp is written, so the hook's new branch cannot accept it.
- **Hash failure.** An empty or `unavailable` hash on either side never matches; the tests cover both sides.
- **Failing stamp.** A `FULL=yes` stamp with `RESULT=fail` and a matching tree falls through to the non-blocking "FAILED" note, as Contract C-2 says. See finding 2 for its test.
- **Untracked files.** One created after GREEN's run does not move the gate hash, so the hook does not block. `code_changed_since` still names it in a note, and procedure step 4 answers `stale`, because attest's hash counts untracked files. Same register as before the change.
- **Code that changed.** No path where GATES skips the gates on changed code. Every non-fresh answer (`stale`, `void`, `none`, non-zero exit) dispatches the run, and a return through RED or a GATES fix moves the hash.

**Should fix:**

1. **The hook's hash has no time limit, so a slow hash lets the stop through** (`.claude/hooks/gate-reminder.sh:151-158`)
   - **What this is:** the new `full_run_stands` function, which computes the gate tree hash inside the Stop hook to decide whether to block.
   - **Problem:** Contract C-2 says "a hash that does not come back is unavailable, which blocks", but nothing bounds the call. If it outlasts the hook's 20 s timeout in `settings.json`, the runner kills the hook before it prints a decision. Concrete case: GATES, an old `FULL=yes` stamp, a tracked file edited since (control a), and a hash slower than 20 s. Before this change that state blocked in milliseconds. Measured 2.1 s on this 436-file tree.
   - **Fix:** in `.claude/hooks/gate-reminder.sh`, run the hash under coreutils `timeout` (about 12 s) where the command exists, and treat expiry or empty output as no match.
   - **If we skip it:** on a large or heavily loaded tree the hook can go quiet in exactly the case it should block. Procedure step 4 and CI still catch the stale record.
   - **Route:** GATES

2. **No test fails if a carried-over failing run stops being reported** (`.claude/tests/gate-reminder.test.sh`, the HARNESS-134 block)
   - **What this is:** C-2's promise that a full run carried into GATES with `RESULT=fail` or `RESULT=blocked` is still said, not hidden.
   - **Problem:** every new fixture stamp (`stamp134`) is `RESULT=pass`. The existing fail and blocked note tests use stamps newer than the phase, so they never go through the new branch. Rewriting line 160 as "if `full_run_stands`, exit 0" would keep every assertion green and silence a failing run.
   - **Fix:** in `.claude/tests/gate-reminder.test.sh`, add two cases: a matching `FULL=yes` stamp older than the phase with `RESULT=fail`, then `RESULT=blocked`, each asserting no block and the existing note text. Earn them with one `mutate.sh` early-exit mutation of line 160. Raise the `gate-reminder` floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.
   - **If we skip it:** the safety property that made this hook change acceptable rests on code order alone.
   - **Route:** RED

**Nice to have:**

3. **Step 4 accepts a fresh record that this story's GREEN did not make** (`.claude/commands/advance-story.md`, GREEN → GATES step 4)
   - **What this is:** the rule that a `fresh`, `exit: 0` attest record means "GREEN's full run stands".
   - **Problem:** the attest record is keyed to the tree and the command, not to the story, and docs do not move its hash. A docs-only story in a checkout where an earlier story attested `gates.sh` on the same tree gets `fresh`, as does a run that exited 0 but printed "not recorded". The story then has no `## Gate results` of its own.
   - **Fix:** one clause in step 4 of `.claude/commands/advance-story.md`: the story's `## Gate results` must also show `result: pass` with that `tree:`; otherwise dispatch.
   - **If we skip it:** `check-boundaries.sh` refuses the story at REVIEW ("## Gate results was not written by scripts/gates.sh"), after the procedure said not to run the gates.
   - **Route:** GATES

4. **Three leftover sentences still tie `--fast` to GREEN, and one new reason does not follow** (`.claude/skills/quality-gates/SKILL.md:32,52,338`, `README.md:234`)
   - **What this is:** prose the story's guard patterns do not match.
   - **Problem:** line 338 now reads "because RED ends with `--fast` and GREEN is where the source first exists", which no longer explains why `--fast` runs the `covers` check. Lines 32 and 52 still say RED and GREEN rely on `--fast`. `README.md:234` still labels `--fast` "(RED, GREEN)" while `CLAUDE.md:164` says "for RED; GREEN closes with the full run".
   - **Fix:** reword those four lines in `.claude/skills/quality-gates/SKILL.md` and `README.md` to say `--fast` is RED's closing run and a quick look during GREEN.
   - **If we skip it:** a reader of the skill or the README gets the old rule.
   - **Route:** GATES

Not checked: no suite, `selftest.sh` or `gates.sh` was run, as instructed; the test files were read, not executed. What the Claude Code runner does when a Stop hook times out, and a hash slower than 20 s, were not observed, so finding 1 rests on the documented timeout and the missing bound.

Verdict: Ship.

Route labels checked by the orchestrator: `.claude/hooks/gate-reminder.sh`, `.claude/tests/gate-reminder.test.sh`, `.claude/commands/advance-story.md` and `.claude/skills/quality-gates/SKILL.md` classify `harness`, `README.md` classifies `docs`; every label can be followed.

### Round 2 (2026-12-02)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. No repository file changed. A built-in permission check refused one command, which tested a cleanup `trap` for finding 2 by running `rm -f` inside a `bash -c` script; the reviewer stopped there, so finding 2's fix is untested. Its kill test left one gitignored `.claude/state/.tree-index.<pid>`, removed by its literal path.

Scope: `git diff 3f86dfa HEAD` (R-1's tests and GATES' fixes for findings 1, 3, 4) and their callers.

**Round-1 findings:** 1 resolved where `timeout` exists (see finding 1 below); 2 resolved (the four R-1 assertions exist and the pasted mutation turns exactly those red); 3 resolved in `advance-story.md` steps 4 and 5, `complete-story.md` and `lead-po.md`, with one sentence left behind (finding 3 below); 4 resolved.

What was checked, with no finding:

- **The child computes the parent's hash.** Six forms (the fallback under `set -uo pipefail`; the child under `timeout` from the worktree; from the scratchpad with `CLAUDE_PROJECT_DIR` unset; root with backslashes; `lib.sh` under a path with a space; a relative `lib.sh` path) all gave `bc5b21bbc1c57e2929032453e0cfc6bc4e0e83bb`, the stamp's `TREE=` and the story's `tree:`. `HOOK_INPUT` is not exported, so the child takes `lib.sh`'s default root and `set_harness_root "$2"` sets the root the parent resolved.
- **A killed hash is refused.** Under a 0.3 s bound the child printed `e69de29b...` (the empty-input hash) with exit 124; `|| return 1` rejects it.
- **A killed hash does not move a later hash.** The real index is never written.
- **The kill returns in time** (0.3 s bound back in 0.38 s on Git Bash).
- **A wrong `timeout` fails closed** (Windows' `timeout.exe` or an old BusyBox one exits non-zero on these arguments, so the hook blocks).
- **R-1 needles** cannot pass on an empty message or on the in-flight and other-session notes.
- **Step 4 is checkable:** `## Gate results` carries `tree:` and `result: pass`, the stamp carries `TREE=`.

**Nice to have:**

1. **Without `timeout` the hash is still unbounded, and the comment says otherwise** (`.claude/hooks/gate-reminder.sh:156-164`)
   - **What this is:** the fallback branch of `full_run_stands`, taken when no `timeout` is on the PATH.
   - **Problem:** stock macOS ships no `timeout` (Homebrew installs `gtimeout`), so round 1's case is unchanged there, while the comment says such a hash "is unavailable, and blocks". The branch never runs in the suite on Windows or Linux.
   - **Fix:** in `.claude/hooks/gate-reminder.sh`, one comment line saying the call is unbounded without `timeout`.
   - **If we skip it:** on macOS a very slow hash can still let a stop through, and the comment says it cannot. Step 4 and CI still catch a stale record.
   - **Route:** GATES

2. **A hash killed by the bound leaves its temporary index behind** (`.claude/hooks/gate-reminder.sh:160-161`)
   - **What this is:** `gate_tree_hash` copies the git index to `.claude/state/.tree-index.<pid>` and removes it at the end.
   - **Problem:** a child killed by `timeout` never reaches the removal. Observed: one 48 KB file after a 0.3 s bound. Gitignored, does not change a later hash; litter only.
   - **Fix:** in `.claude/hooks/gate-reminder.sh`, a `trap` on TERM in the child that removes its own `.tree-index.$$`. Untested.
   - **If we skip it:** one index copy per timed-out stop collects in `.claude/state/`.
   - **Route:** GATES

3. **Step 5's last sentence now contradicts the clause before it** (`.claude/commands/advance-story.md`, GREEN → GATES step 5)
   - **What this is:** "The dispatch happens only when the answer is not `fresh` with `exit: 0`."
   - **Problem:** the step now also dispatches on a fresh, passing record when the story has no passing `## Gate results` on that tree.
   - **Fix:** end that sentence with "or the story has no passing `## Gate results` on that tree", keeping the pinned span `` not `fresh` with `exit: 0` `` intact.
   - **If we skip it:** a reader who trusts the last sentence skips the run, and `check-boundaries.sh` refuses the story at REVIEW.
   - **Route:** GATES

Not checked: no suite, `selftest.sh` or `gates.sh` was run, as instructed. No suite pins the new step-4 clause. macOS and Linux were not run.

Verdict: Ship.

Route labels checked by the orchestrator: `.claude/hooks/gate-reminder.sh` and `.claude/commands/advance-story.md` classify `harness`; every label can be followed.

### Round 3 (2026-12-02)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. No repository file changed; no permission check refused anything. Scope: `git diff 63b40fd HEAD -- .claude/` (commit `f986d04`) and the last `## Notes` entry.

**Round-2 findings:** 1 resolved (the comment says the fallback is unbounded without `timeout`); 2 reduced, not closed, as `## Notes` records, and accepting that is sound; 3 resolved.

What was checked, with no finding:

- **The quoting parses** (`bash -n` passes); the child receives `trap 'rm -f "${HARNESS_ROOT:?}/.claude/state/.tree-index.$$"; exit 143' TERM`.
- **`$$` expands in the child**, and a `( ... )` subshell inside it reports the same pid, which is the one `gate_tree_hash` names its index after (`lib.sh:1496`).
- **The child still computes the parent's hash:** `fb862487c2d7f780c26bc2e1a786239d676588bf`, the stamp's `TREE=`; `full_run_stands` returned 0 in 1.93 s, and 1 with a wrong stamp value.
- **`exit 143` cannot make a slow hash a match:** `timeout` returns 124 once it fires and `|| return 1` refuses any non-zero; six runs at a 0.3 s bound all returned 1, in 0.50 to 0.79 s, with no index left.
- **TERM before `set_harness_root`:** `:?` aborts the child, nothing printed, exit 124, stderr goes to `/dev/null`; nothing is removed and the stop blocks.
- **The trap cannot hang the kill:** both paths exit; `lib.sh` sets no trap of its own.
- **Step 5 against step 4:** both now name the `## Gate results` case; the pinned span `` not `fresh` with `exit: 0` `` (`attest.test.sh:846`) is intact.
- **The partial fix for finding 2:** what remains is a gitignored file that only appears when a hash takes more than 12 s, and changes no later hash; the full fix belongs in `lib.sh`, outside `touches:`, so a follow-up story is right.

No findings.

Not checked: no suite, `selftest.sh` or `gates.sh` was run, as instructed; Linux and macOS were not run; the Notes' leak rate was not reproduced (0 in 6 here). No test pins the trap; one would depend on timing, so none is asked for.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-03T00:25:15Z
    commit: 8682ace
    tree:   d720d7422198a53e9d797920b95d1c9ef047f472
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

### Finding 1 (diff review round 1): the bounded hash

GATES, feature-developer (2026-12-02). `full_run_stands` now computes the hash
under `timeout 12` in a child `bash -c` that re-sources `lib.sh`, and treats
expiry, a non-zero exit or empty output as no match. Checked first on this
tree: the bounded and the unbounded hash were identical
(`bc5b21bbc1c57e2929032453e0cfc6bc4e0e83bb` both), and `timeout 0.01` on the
same call exited 124. Probe: the bound set to 0.001 s through `mutate.sh`,
against the `gate-reminder` suite. Every case that relies on the stamp
standing goes red, the AC-3 main assertion first, so a hash that does not come
back blocks. The two R-1 cases go red too: there the hook now blocks where the
note should be said. Restored and verified by `mutate.sh`; the unmutated suite
passes 79/0. Passing describes, and the repeats of the first block message,
elided as `...`; local path prefix stripped.

```
=== mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/timeout 12 bash/timeout 0.001 bash/) ===
  160 -     now="$(timeout 12 bash -c '. "$1" && set_harness_root "$2" && gate_tree_hash' _ \
  160 +     now="$(timeout 0.001 bash -c '. "$1" && set_harness_root "$2" && gate_tree_hash' _ \

=== mutate: running bash scripts/selftest.sh gate-reminder ===

=== gate-reminder ===
  ...
  HARNESS-134 AC-3: in GATES a full run on the unchanged tree stands, whenever it was made
    FAIL allows: AC-3: GATES, FULL=yes, TREE equal to gate_tree_hash now, the run made before the phase change
         blocked with: The last gate run for story T-1 happened before the story entered GATES, so nothing has judged the code this phase produced. Run the gates:    bash scripts/gates.sh          in GATES: the full run, recorded in the story   bash scripts/gates.sh --fast   in GREEN: are the tests admissible to the gates
    FAIL silent: AC-3 (C-2): and with a passing run and nothing changed since, it says nothing either
         it blocked: The last gate run for story T-1 happened before the story entered GATES, ...
    FAIL warns: R-1: GATES, a matching full run made before the phase change that FAILED
         it blocked instead: The last gate run for story T-1 happened before the story entered GATES, ...
    FAIL R-1: and the FAILED note is said as it is today, not hidden by the stamp standing
         expected to begin with: The last gate run for story T-1 FAILED, and that result is recorded in the story.
         actual:
    FAIL warns: R-1: GATES, a matching full run made before the phase change that was BLOCKED
         it blocked instead: The last gate run for story T-1 happened before the story entered GATES, ...
    FAIL R-1: and the BLOCKED note is said as it is today, not hidden by the stamp standing
         expected to begin with: The last gate run for story T-1 reported BLOCKED: the environment refused to launch a required gate
         actual:

gate-reminder: 73 passed, 6 failed
FAIL gate-reminder  did 73 units of work, below the floor of 79 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_gate-reminder.sh.20261202T195657Z.559.bak) ===
  160:     now="$(timeout 12 bash -c '. "$1" && set_harness_root "$2" && gate_tree_hash' _ \
```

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

- Planned 2026-11-25 by a `lead-po` dispatch on the PLANNED row, `fable`
  (resolved `claude-fable-5-2`), from audit `runtime-cut-2026-11-25`, CY-2
  and CY-3. The planner read the scripts and ran neither `gates.sh` nor the
  self-test; findings 1 to 5 in Context are readings, and AC-1 to AC-4 are
  what executes them.
- PO decision 1: the Stop hook changes (Context, finding 3). Without it the
  new procedure is blocked at every stop in GATES. The request for this story
  did not name the hook; it is returned to the user for that reason.
- Open questions for the user, to settle before RED:
  1. One story, or split at the seam Context names (AC-1 to AC-4 first)? A
     split needs one more story id.
  2. GREEN's closing run is longer than today's two and waits in the
     machine-wide queue (Context, "What GREEN pays"). Accepted?
- Interaction, not planned here: audit CY-1 (recommend `/complete-story`)
  would remove the go-ahead between GREEN and GATES, which makes an unchanged
  tree at GATES entry the usual case rather than a common one.

- **The user's answers before RED (2026-12-02, "Accept all three").** PO decision 1 accepted: the Stop hook changes (Context, finding 3). Open question 1: one story, not split; the seam Context names stays available if RED finds the story too wide. Open question 2: GREEN's longer closing run, which waits in the machine-wide queue, is accepted.
- **Before RED (2026-12-02), orchestrator.** HARNESS-131 has merged, so the hand-copied floor table is `.claude/tests/floors.test.sh` (`attest 179`, `gate-reminder 32`, `gates 1002` at lines 143, 151, 152), not `selftest.test.sh`: `touches:`, the `**Writes:**` line and C-9 now name it. The Context's line numbers are from `d495ae7` (release 142); main is now release 152, and RED re-reads every cited line.
- **RED verified by the orchestrator (2026-12-02).** `attest.sh check` ok on tree `b1a489b4`, none re-run. `gates` exit 1, 1034 passed / 17 failed, every failure an AC-1 / C-1 assertion reading a `TREE=` line (AC-2 green on arrival, earned by DV-2). `gate-reminder` exit 1, 73 / 2, the AC-3 main case and its "says nothing" twin; controls (a) to (e) green. `attest` exit 1, 219 / 3: the real-tree `attest_problems` (feature-developer step), the real-tree `green_close_problems` (the prose sites) and AC-4's Stop-hook assertion. `floors` exit 0 at the raised floors (gates 1051, gate-reminder 75, attest 222); `gates.sh --fast` exit 0 (nothing configured). No production or prose file changed. The superseded HARNESS-084 AC-5 feature-developer rows are reworked in RED, as C-5 says.

- **GREEN verified (orchestrator, 2026-12-02).** Checked with `bash scripts/attest.sh check -- ...`, not re-run: `selftest.sh gate-reminder`, `attest`, `gates`, `floors` and `run-queue` each `ok`, `exit: 0`, `1 harness suite(s) passed.` on the final tree; the closing `bash scripts/gates.sh` is `ok`, `exit: 0`, and its log holds `All required gates passed (0 ran, 7 unconfigured, 0 known).` The developer also attested dispatch, procedure, story, briefs, policy, selftest-needed, reporting, shipped-docs, settings and sigpipe, all passing. `git diff HEAD -- .claude/tests/` is empty, so no test changed in GREEN. Every negative control matched RED's measured value (handoff, "GREEN: negative controls confirmed"). DV-3's first half: the stamp's `TREE=` equals `## Gate results`' `tree:` (`cf10e6f2...`). For GATES' Notes line, take the hash from the stamp or `## Gate results`, not from the attest record's `tree:`, which is a different hash. Left for later: `quality-gates/SKILL.md` line 32 still says GREEN relies on `--fast` (no pin reads it).
- **GATES (orchestrator, 2026-12-02).** DV-1..DV-3 were run by the orchestrator through `mutate.sh`, each against its one suite. The VERSION bump to 153 moved the tree, as Context predicts, so the full `bash scripts/gates.sh` was run again through `attest.sh` by the orchestrator directly (opus, `claude-opus-5-5`), not by a dispatch: in this repository it runs 0 gates and takes about 5 s. `attest.sh check` gives `ok`, `exit: 0`, log `.claude/state/attest-logs/20261202T191121Z.1807907.log`, verdict `All required gates passed (0 ran, 7 unconfigured, 0 known).`
- **GREEN after R-1 (orchestrator, 2026-12-02): a verified no-op.** R-1 added tests only (`git diff --quiet` over `scripts/` and `.claude/hooks/` between the R-1 commit and its parent), and its gate-reminder and floors records are `ok`, `exit: 0` on the R-1 tree, so the existing hook already satisfies them.
- **Round-2 finding 2 is reduced, not closed (orchestrator, 2026-12-02).** The TERM trap in `full_run_stands`' child removes the temporary index when it exists at the kill. Measured on Git Bash with a 0.3 s bound: without the trap 3 to 5 leftovers in 5 kills; with it 1 in 13 and 2 in 20. In every remaining leak the trap ran before the file existed and `gate_tree_hash`'s `( cd ... cp -p ... )` subshell wrote it afterwards under the same pid; closing that needs a trap inside `gate_tree_hash` in `.claude/hooks/lib.sh`, outside this story's `touches:`. The leftover is a gitignored file that changes no later hash, and only appears when a hash takes more than 12 s. Linux is expected not to race (bash runs the trap after the foreground job ends); not run. Kept the partial fix; the `lib.sh` trap is a follow-up.
- **Self-test (2026-12-02).** `selftest-needed.sh` answered `run` (16 harness paths); `--suites` selected 30 of 38 (`phase-guard` and `plan` fixture-only). `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, through `attest.sh`, on tree `1b5c932b`: `ok`, `exit: 0`, `30 harness suite(s) passed.`, 7275 assertions, 4756 s, did not queue. Checked by the orchestrator with `attest.sh check`. The full `gates.sh` record on the same tree is `ok`, `exit: 0`.
- **R-2 (orchestrator, 2026-12-02): GREEN a verified no-op, GATES re-run.** R-2 changed one test line only (`git diff --quiet` over `scripts/`, `.claude/hooks/`, `.claude/commands/`, `.claude/agents/`). `bash scripts/selftest.sh gates` with `GITHUB_HEAD_REF` set, through `attest.sh`: `ok`, `exit: 0`, `gates: 1051 passed, 0 failed`. The full `gates.sh` was run again on the new tree. No new diff review: the change is the adjudicated one-line prefix and touches no production path; the 30-suite self-test is not repeated, since only `gates.test.sh` changed and its suite passed under CI's variable.
- **Merged (2026-12-02).** PR 224 merged as de929f8. Final CI: boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47003310210 and gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47003310186, both success. The first gates run (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46995840240) failed on AC-2's fixture call of `check-boundaries.sh` (R-2). Open follow-up: a TERM trap inside `gate_tree_hash` in `.claude/hooks/lib.sh`, so a hash killed by the hook's bound leaves no temporary index.
