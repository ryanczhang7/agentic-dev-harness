---
id: HARNESS-134
title: A full gate run at the end of GREEN is not run again when GATES starts on the same tree
slug: a-full-gate-run-at-the-end-of-green-is-n
epic: 
type: feature
status: todo
phase: PLANNED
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

**DV-2. Earning AC-2, which passes on arrival.** `gates.sh` already records
in GREEN, so AC-2's assertions are written against existing code and never
fail in RED. With `scripts/gates.sh` mutated so that a full run in the
fixture is not recorded (the `if [ -z "$STORY" ]` test of the record block
forced true), AC-2's `## Gate results` assertions must go red. One mutation,
against `bash scripts/selftest.sh gates`. **Owner: GATES.**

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
