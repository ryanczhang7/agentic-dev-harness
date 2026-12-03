---
id: HARNESS-135
title: The orchestrator runs the full gates and the self-test itself, and reviews the diff while the self-test runs
slug: the-orchestrator-runs-the-full-gates-and
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-135-the-orchestrator-runs-the-full-gates-and
depends_on: [HARNESS-134]      # it rewrites the GREEN → GATES steps HARNESS-134 writes: 134 decides WHEN the full gates run again at GATES, this story decides WHO runs them then
touches: [.claude/commands/advance-story.md, .claude/commands/complete-story.md, .claude/agents/lead-po.md, .claude/tests/dispatch.test.sh, .claude/tests/procedure.test.sh, .claude/tests/attest.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the dispatch, procedure and attest suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, decided items 12 and 13,
findings **CY-6** and **CY-7**: the orchestrator runs the single-command gate
and self-test runs itself, attested and in the background, and the diff
review runs while the self-test runs. The decisions are settled and this
story implements them. The audit's `## Evidence` has no paragraph for either
finding, so everything this story depends on was measured at PLANNED
(2026-11-25, main at `d495ae7`, release 142) and is in Contract C-7.

**Planned twice.** First on 2026-11-25, in a batch, before HARNESS-134 and
HARNESS-137 merged. HARNESS-134 rewrote the GREEN → GATES steps this story
edits, so the criteria, the contract and every pin were read again on
2026-12-03 against main at `196bacf`, release 154. `## Notes` lists what
moved.

**Today (release 154).** GREEN closes with the full gate run, made by the
GREEN developer through `bash scripts/attest.sh -- bash scripts/gates.sh`
(HARNESS-134). At GREEN → GATES the orchestrator checks that record (step 4)
and only when it is not `fresh` with `exit: 0`, or the story has no passing
`## Gate results` on that tree, does step 5 dispatch a `feature-developer`
on the GATES row whose whole job is that one command again. At GATES →
REVIEW step 2 a second such dispatch runs
`bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`.
Each dispatch runs its command, waits, and returns four fields; the
orchestrator then runs `attest.sh check` and reads the log itself. The diff
review (step 1) finishes before the self-test (step 2) starts.

**After.** The orchestrator runs each of those two commands itself, through
`attest.sh`, with the Bash tool's `run_in_background`, and checks the record
when the run exits. A failure still goes to a `feature-developer` dispatch,
as now. At GATES → REVIEW it starts the self-test first and dispatches the
diff review while it runs.

**GREEN's own closing run is not moved** (PO decision D-3 in `## Notes`). It
is made by the developer that built the change, inside a dispatch that
exists anyway, and a failing gate there is fixed in the context that wrote
the code. This story removes the dispatches whose whole job is one command;
that run is not one.

**HARNESS-084 and HARNESS-085 chose the opposite on purpose.** (The request
for this story named HARNESS-097 and 098; those are a `check-boundaries`
fix and a `CLAUDE.md` wording fix. The dispatch was introduced by HARNESS-085,
commit `3de1a48`, and the rule that the orchestrator runs only `attest.sh
check` by HARNESS-084 amendment A-1.) Their reasons, and what the measurement
says to each:

1. *085: "a multi-hour wait outlasts the prompt cache, so the next turn
   re-reads everything uncached", so the wait moves to a small context.* The
   orchestrator waits for the dispatch exactly as long as it would wait for
   the command. Of 225 run-only dispatches since 2026-11-01, the
   orchestrator's first turn after the dispatch returned was read from cache
   in 213. Of the 15 whose wait passed an hour, 6 were uncached with the
   dispatch in place. The dispatch did not protect the cache; it cannot,
   because it does not shorten the wait.
2. *085: the orchestrator was on `fable`, the dispatch on `opus`.* Since
   HARNESS-101 the orchestrating commands declare `opus`. The run is watched
   by the same model either way.
3. *085: the dispatch "returns a verdict".* The verdict the orchestrator
   acts on is the attest record, which it reads itself in both arrangements.
   The dispatch's report is a second copy.
4. *085: a gate failure is fixed by "the same feature-developer, already
   dispatched in GATES".* True, and kept as a route: 9 of the 195 gate
   dispatches made an edit. The other 186 had nothing to fix. A failure now
   costs one dispatch when it happens, not one per story.
5. *084 A-1: `Bash(bash scripts/attest.sh:*)` in `allowed-tools`
   "auto-approves `attest.sh -- <any command>`"; the orchestrator needs only
   `check`.* Still true of the prefix entry, and that entry stays refused by
   `attest.test.sh`. This story adds two entries that each name one whole
   command (Contract C-4). Neither runs arbitrary words.

What the dispatches cost: 195 for the gates at a median of 5 model turns and
about 175 k tokens, 30 for the self-test at 6 turns and about 197 k; 51 M
tokens in all between 2026-11-01 and 2026-11-25. The audit's "about 0.4 M
each" was not reproduced; these are the sums of each turn's input,
cache-write, cache-read and output tokens. The gate figure is from before
HARNESS-134: since release 153 the gates dispatch happens only when GREEN's
record no longer describes the tree (after a fix at GATES, a return to RED,
a merge of `main` at REVIEW), so fewer of those remain to save. The
self-test dispatch is unchanged by 134 and happens once per round of every
story that touches a harness path.

**CY-7 has a cost the audit did not state.** A diff review that asks for a
fix makes a self-test that ran beside it worthless: the tree it tested is
about to change. Of the 23 stories HARNESS-101 to 123 that carry a
`## Diff review`, 9 mention a second round. The median self-test wall time in
the 30 dispatches above was 46 minutes. So the reorder only pays if a
self-test made worthless is stopped, not waited for, and AC-6 says so. The
user was asked and kept the reorder with that stop rule (D-1 in `## Notes`).

**No verdict is lost.** Each run is still made through `attest.sh` on the
tree that reaches REVIEW, and `attest.sh check` is still what the orchestrator
requires: `fresh`, `exit: 0`. A reviewer or a fix that changes the tree while
the self-test runs makes that record `void` or `stale`, and it runs again.
`## Gate results` is still written by `gates.sh`. `check-boundaries.sh` is
unchanged.

**Sizing.** Two findings, one behaviour each, in the same two numbered steps
of one file; splitting them would have two stories rewrite the same
paragraph. Three prose files and three suites, the footprint HARNESS-134
had: one RED → GREEN cycle.

**The gate that fails if this story breaks:** every gate in this repository's
`project.conf` is unconfigured (`bash scripts/gates.sh --list`, 2026-12-03:
all eight `<unconfigured>`). The artifact is judged by
`bash scripts/selftest.sh dispatch`, `procedure` and `attest`, which CI runs
with every other suite on the PR. `required_gates: []` is right.

## Acceptance criteria

In these criteria a **block** is a numbered step with its continuation
lines, or a paragraph: text that ends at a blank line or where a list item
starts. A span written with its backticks ends at the closing backtick.

- **AC-1** — Given `.claude/commands/advance-story.md`, when its
  `**GREEN → GATES.**` region (to the `**GATES → REVIEW.**` line) is read,
  then one block holds `` `bash scripts/attest.sh -- bash scripts/gates.sh` ``
  together with `run_in_background` and does not name `feature-developer`;
  `` `bash scripts/attest.sh check -- bash scripts/gates.sh` `` is named
  again in that block or after it; every block that names `feature-developer`
  is about a failure (it holds `fail`); and the region holds neither
  `exit status` nor `last line`, the report of the run-only dispatch. The
  order HARNESS-134 fixed is kept: the deferred verifications, then
  `` `bash scripts/mutate.sh --check` ``, then the record check, then the run,
  reached only when the record is not `fresh` with `exit: 0`. *Controls, one
  line each:* the region as it is at release 154 (the run is dispatched); a
  region that runs it itself with no `run_in_background`; a region whose
  block holding the run and `run_in_background` is a `feature-developer`
  dispatch.
- **AC-2** — Given the same file's GATES → REVIEW numbered steps, when the
  step holding `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` is
  read, then it tells the orchestrator to run
  `` `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``
  itself, names `run_in_background` and `detached`, names the check
  `` `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``,
  and does not hold `GATES row`: a `feature-developer` is named only as the
  route a failure takes. It still carries every word `procedure.test.sh` and
  `selftest-needed.test.sh` pin (Contract C-5) and is still step 2.
  *Controls:* the step as it is at release 154 is reported with exactly one
  line; so is a step that runs it itself with no `run_in_background`.
- **AC-3** — Given both commands' frontmatter, when `allowed-tools` is read,
  then each carries an entry equal to
  `Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)` and one equal to
  `Bash(bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh:*)`,
  still carries `Bash(bash scripts/attest.sh check:*)`, and still carries no
  entry equal to `Bash(bash scripts/attest.sh:*)`. *Controls:* a file lacking
  either new entry is reported with one line naming it; a file with the
  prefix entry beside them is still reported as
  `permits attest.sh to run any command`.
- **AC-4** — Given `complete-story.md` and `lead-po.md`, when they are read,
  then complete-story's GATES → REVIEW bullet and one paragraph of lead-po's
  `## Orchestrating` each say the orchestrator runs the full gates and the
  `--changed` self-test itself through `bash scripts/attest.sh --` with
  `run_in_background`, name the `--changed` check, and keep a
  `feature-developer` only for a failure; complete-story's bullet no longer
  holds `returns a verdict`; lead-po's `are not yours to wait on` is gone
  from `## Orchestrating`; and lead-po's `## More than one worktree` no
  longer holds `` Dispatch `bash scripts/gates.sh` there ``. lead-po's
  paragraph still says what HARNESS-134 AC-8 pins: GREEN closes with the
  attested full run, and GATES runs it again only when the record is not
  `fresh`. *Control:* each file as it is at release 154 is reported with
  exactly one line.
- **AC-5** — Given advance-story's GATES → REVIEW steps, when step 1 (the
  `diff-review` step) is read, then it says the self-test of step 2 is
  started before the review is dispatched when `selftest-needed` answers
  `run`; it does not contain the span
  `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``, so the review
  is still step 1 and the self-test still step 2; the sentence `It comes
  before the self-test because` is gone; and the reviewer's brief says it
  `writes nothing in the worktree` and starts no `gates.sh` or `selftest.sh`
  run beyond `one named suite`. complete-story's bullet says the self-test
  is started first too, no longer holds `so it comes before the self-test`,
  and still names `diff-review` before the self-test command. *Control:*
  step 1 as it is at release 154 is reported with exactly one line.
- **AC-6** — Given the same steps, when step 2 is read, then it says the
  story goes on to step 3 only with both `Verdict: Ship.` and a `fresh`
  record with `exit: 0`; and that when the review routes a fix, the running
  self-test is stopped, `bash scripts/run-status.sh` is asked until it shows
  no run of this tree, and only then is the fix dispatched, after which
  `bash scripts/gates.sh` runs again and the steps start over. *Control:* a
  step 2 that satisfies AC-2 and has no stop rule is reported with exactly
  one line.

Every criterion is structural: the sites are prose, nothing executes them,
and the suites pin that the instruction is where the orchestrator reads it.
DV-3 and DV-4 are the two observations of the mechanism itself.

## Contract

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says. Every line number below is of main at `196bacf`
(release 154) and is a pointer, not a pin: the names are what count.

**Writes:** `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/agents/lead-po.md`, `.claude/tests/dispatch.test.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. GREEN → GATES (`advance-story.md` 188-259), the run.** Steps 1 to 4
are HARNESS-134's and do not change: set the phase, the deferred
verifications, `bash scripts/mutate.sh --check`, the record check and its
"stands" line. Step 5, and the paragraphs after it, change:

- *Step 5.* Otherwise (`stale`, `void`, `none`, a non-zero `exit:`, or no
  passing `## Gate results` on that tree) run
  `bash scripts/attest.sh -- bash scripts/gates.sh` yourself with the Bash
  tool's `run_in_background`. Run nothing else in the worktree while it
  runs; `bash scripts/run-status.sh` only reads and is the one exception.
  The session is told when the command exits; do not poll for it. The step
  keeps the words `not `fresh` with `exit: 0`` (HARNESS-134's needle) and
  does not name `feature-developer`.
- *The paragraph "The dispatch: a **feature-developer** on the GATES row"
  (222-233)* becomes the check of your own run: then
  `bash scripts/attest.sh check -- bash scripts/gates.sh`: require `fresh`,
  read `exit:` (0 passed, 1 failed or not recorded, 3 BLOCKED) and the
  verdict line in the log. The sentence about `last:` being the
  check-boundaries tip stays. "It ... returns its verdict: the exit status,
  last line, duration and log path" goes: nothing returns a report.
- *A required gate that failed* (`exit: 1`, `N required gate(s) failed.`):
  dispatch a `feature-developer` on the GATES row with the log path and the
  failing gate. It fixes under its GATES rules and runs
  `bash scripts/attest.sh -- bash scripts/gates.sh` again, as its
  `## Run and report` says; check its record the same way and record the
  model it resolved to. A failure that means a test is wrong is the return
  to RED, unchanged.
- *The paragraph beginning "The brief, here and for the self-test"
  (235-240)* becomes the brief of that failure dispatch only: the worktree's
  absolute path, the command, the failing gate and log, "run nothing else in
  this worktree while it runs".
- *The queue paragraph (242-251)* stays, addressed to the orchestrator: its
  own run may be `run-queue: queued:`; say `queued behind <tree> since
  <time>`; `Never stop a queued run to requeue it`, never start a second
  beside it. `run-queue.test.sh` pins `bash scripts/run-status.sh`, that
  sentence and `queued behind` in this region.
- "`gates.sh` writes its own summary" (253-259), the stamp paragraph and
  `BLOCKED` with its four steps are unchanged, except that "A failure the
  dispatch could not fix" names the failure dispatch.

A fix at GATES → REVIEW says "`bash scripts/gates.sh` runs again and these
steps start over". That means these steps: the record check, then your own
run when it is not fresh. No sentence there changes for it.

**C-2. GATES → REVIEW, steps 1 and 2 (`advance-story.md` 304-399).** The
numbers do not change; what happens first does.

*Step 1.* Opens: before the review is dispatched, do step 2 as far as
starting its run (ask `selftest-needed`; on `run`, start the self-test). It
names step 2 by number and never by the command span, so
`procedure.test.sh`'s `first_step` still finds the self-test command first in
step 2; it does not hold the token `run_in_background` (DV-1 counts lines)
and does not hold `GATES row` (`dispatch.test.sh`, `STEP1_NOT`, HARNESS-101).
Then the review dispatch as today, with two sentences added to its brief: a
self-test may be running in this worktree, so it writes nothing in the
worktree, not a scratch file (an untracked file outside `docs/` and the
ignored paths moves the work hash and voids that run's record); and it starts
no `gates.sh` or `selftest.sh` run beyond one named suite. Everything from
"Paste that report" to "Go on only once the report's last line is
`Verdict: Ship.`" is unchanged, and so are HARNESS-101's needles in this
step: `lead-po`, `DIFF-REVIEW row`, `bash scripts/plan.sh models`, `Route`,
`bash scripts/classify.sh`. The paste goes into the story file, a `docs`
path the work hash leaves out (`work_gated_stdin`, `.claude/hooks/lib.sh`),
so the orchestrator's own paste does not void the run. The closing sentence
"It comes before the self-test because a fix changes the tree, and a fix
found after the self-test wastes that run." is replaced by a pointer to
step 2's stop rule.

*Step 2.* Its first line stays byte for byte,
`` 2. `bash scripts/selftest-needed.sh` — it answers `run` (exit 0) when the ``
(`selftest-needed.test.sh` finds the step by it), and the `skip` line is
unchanged. On `run`: run
`bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
yourself with `run_in_background`, detached, so a tool timeout cannot kill
it; `gates.sh`, a second self-test and anything that writes do not run in the
worktree until it exits; the diff review of step 1 may. When it exits, check
with `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`,
requiring `fresh` and `exit: 0`. "Dispatch it to a `feature-developer` on
the GATES row, with the GREEN → GATES brief" and "It returns the verdict"
go. The expectation paragraph (durations, host load, orphans), the
`## Notes` paste, and the three full-run cases (a), (b), (c) are unchanged,
with "dispatched, attested and checked the same way" reading "run, attested
and checked the same way". The stop rule: if step 1's review routes a fix
while this run is going, stop the run (the session's own tool for stopping a
background command), ask `bash scripts/run-status.sh` until it answers
`idle` for this tree, then follow the route; the gates run again and these
steps start over. A run that is still `queued` is stopped the same way: it
is being abandoned, not requeued, which is what GREEN → GATES' "never stop a
queued run" is about. Go on to step 3 only with `Verdict: Ship.` and a fresh
record with `exit: 0`. A self-test failure takes GATES' own routes, the
feature-developer or RED, as today.

**C-3. `complete-story.md` and `lead-po.md`.**

- complete-story, the GATES → REVIEW bullet (45-70): "The full gates and the
  self-test each run in a `feature-developer` dispatch on the GATES row that
  returns a verdict you check with" becomes: you run each yourself, through
  `bash scripts/attest.sh --` with `run_in_background`, and check it with
  `bash scripts/attest.sh check`; a failing gate or suite goes to a
  `feature-developer` on the GATES row. The bullet says the self-test is
  started before the review is dispatched and the review runs beside it;
  "a fix it asks for changes the tree, so it comes before the self-test"
  becomes the stop rule in a clause; and it keeps `diff-review` and
  `bash scripts/selftest-needed.sh` named before the self-test command, and
  `lead-po` and `DIFF-REVIEW row` (`procedure.test.sh`, `dispatch.test.sh`
  `CB_GR_NEEDLES`). The line begins `- **GATES → REVIEW` as now.
- complete-story, the bullet "The subagent runs them; you check the record"
  (36-44): "You run only `check`" is about a dispatch's runs and gains
  "except the two runs GATES makes yours". Not pinned by a suite.
- lead-po, `## Orchestrating`, the paragraph beginning "The two long runs"
  (166-181): they are yours to start and not to sit on. Each runs through
  `attest.sh` with `run_in_background`; the wait costs the same whoever
  waits; check with `attest.sh check`, for the self-test
  `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`.
  It keeps the span `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``
  and its last two sentences' substance, which HARNESS-134 AC-8 pins in
  `attest.test.sh` (`close_story_problem`): one block holding
  `` bash scripts/attest.sh -- bash scripts/gates.sh` `` and `GREEN`, one
  holding `` bash scripts/attest.sh check -- bash scripts/gates.sh` `` and
  `` not `fresh` ``. "at GATES it goes to the GATES row only when" becomes
  "at GATES you run it again only when".
- lead-po, the verification-ladder bullet "you run only `check`, never
  `attest.sh --` yourself" (192-193) gains the exception: the full gates at
  GATES and the self-test. Not pinned by a suite.
- lead-po, `## More than one worktree`, "Dispatch `bash scripts/gates.sh`
  there, as above" (281-282) becomes "Run ... there, as above".
- advance-story's PLANNED → RED sentence "directly rather than through
  `attest.sh` (you run only its `check`)" (133-135) is about RED's and
  GREEN's short re-runs and stays.

**C-4. `allowed-tools`, both commands.** Add, as whole entries:

    Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)
    Bash(bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh:*)

The second covers the `--changed` run and the full run. Neither is the prefix
entry HARNESS-084 A-1 removed; that one stays refused. No change to
`.claude/settings.json` is needed: `attest.sh check` is permitted the same
way, by the command's frontmatter alone, and has been since HARNESS-084. If a
user's permission mode still prompts for a background run, the two entries
above are what they would add to `permissions.allow` themselves; no agent
edits that file, and this story does not ask for it. The user agreed to the
two entries on 2026-12-03 (D-2 in `## Notes`).

**C-5. Callers: every suite that pins text in the sites this story
rewrites.** Found by searching `.claude/tests/` for the three file names and
for each span; RED re-checks the list against the tree and states it in the
handoff.

*Superseded: RED rewrites these assertions.* All are in `dispatch.test.sh`,
in `dispatch_problems` (302-398) and its needles (58-131).

| Pin | What it holds today | What RED does |
|---|---|---|
| `GG_NEEDLES`, `L_GG`; describe "AC-1" (620-662) | the region carries `feature-developer`, `GATES row`, both attest spans, `exit status`, `last line`, `duration`, `log`; reason `GREEN → GATES does not dispatch the full gate run` | Replaced by C-6 site S-1. The describe keeps its HARNESS-085 name with a comment naming this story, as HARNESS-098 did for HARNESS-096 |
| `SELFTEST_NEEDLES`, `L_SELFTEST`; describes "AC-2" (663-699) and "HARNESS-095 AC-4" (877-899) | the self-test step carries `feature-developer`, `detached`, `alone`, `verdict`, the run and check spans; reason `the self-test step does not dispatch the run` | Replaced by S-2. `alone` and `verdict` are dropped. `L_NOCHANGED` (a step naming only the full run) is kept |
| `BULLET_NEEDLES`, `L_BULLET`; describes "AC-4" (734-816), "HARNESS-095 AC-3" (900-937) | complete-story's bullet: `feature-developer`, `verdict`, `GATES row`, the `--changed` check | Replaced by S-4 |
| `LONG_NEEDLES`, `L_LONG`, `L_LONG_CHANGED` (same describes) | lead-po's long-run paragraph: the `--changed` span, `feature-developer`, `GATES row`, the check | Replaced by S-5. `L_RUNG` and `L_CHECK` stay as they are |
| "HARNESS-095 AC-4: the lines the tree at HARNESS-094 prints" (938-1023), "missing files, and the order of the lines" (852-876) | whole outputs of `dispatch_problems` over an old tree, reason by reason | The expected lines follow the new reasons; the old-tree fixtures stay |
| the fixtures `GG_GOOD`, `S2_GOOD`, `write_complete`, `write_leadpo` (400-560) | compliant by construction for HARNESS-085 | Rewritten to be compliant for this story; the release-154 texts become the "today" controls |

*Kept: GREEN's prose must still satisfy these, and RED does not edit them.*

| Suite | Pin |
|---|---|
| `dispatch.test.sh` "AC-3" (700-733) | the check-boundaries step names no `feature-developer` and follows the commit step |
| `dispatch.test.sh` "AC-5" (817-851) | `feature-developer.md` `## Run and report`; that file is not edited and now serves the failure dispatch |
| `dispatch.test.sh` HARNESS-101 (996-1015, 1156-1245, 1461 on) | step 1 holds `lead-po`, `DIFF-REVIEW row`, `bash scripts/plan.sh models`, `Route`, `bash scripts/classify.sh` and not `GATES row`; complete-story's bullet holds `lead-po`, `DIFF-REVIEW row` and not `fresh feature-developer`; lead-po holds `DIFF-REVIEW row` |
| `dispatch.test.sh` HARNESS-102 (2078 on), HARNESS-133 (2463 on) | adjudication; agent `tools:` lines. Not near the sites |
| `procedure.test.sh` 340-360 | the self-test command is first named in step 2, before `` `bash scripts/phase.sh set $1 REVIEW` ``, before check-boundaries |
| `procedure.test.sh` 362-368 | step 2 says `detached`, `Windows`, `## Notes`, `other test runs`, `skip`, `selftest: --changed —` |
| `procedure.test.sh` 369-383 | `` `bash scripts/selftest-needed.sh` `` is named in step 2 before the self-test command |
| `procedure.test.sh` 288-311 | step 2's full-run option, `` `every suite` ``, `cannot name the suite`, `had not selected`, `` `bash scripts/phase.sh set $1 GATES` `` |
| `procedure.test.sh` 385-400 | the step holding ``the `diff-review` skill`` has a lower number than the self-test's and says `## Diff review`, `Must fix`, `bash scripts/gates.sh`, `Verdict: Ship.`; the review and the self-test command in one step count as out of order |
| `procedure.test.sh` 406-437 | complete-story's bullet names the `--changed` command, `` `diff-review` `` before it, and `` `bash scripts/selftest-needed.sh` `` before it |
| `procedure.test.sh` HARNESS-101 AC-5 (1936 on) | step 1 follows the `Route` label |
| `attest.test.sh` `attest_problems` (1008-1073) | PLANNED → RED and RED → GREEN check the record and do not say `run the tests yourself`; complete-story's body and lead-po's `## Orchestrating` hold `bash scripts/attest.sh check` |
| `attest.test.sh` `green_close_problems` (1420-1489), HARNESS-134 AC-7 | in GREEN → GATES: `## Deferred verifications`, then `` `bash scripts/mutate.sh --check` ``, then the check span, in that order; the first `feature-developer` after all three; `` not `fresh` with `exit: 0` `` |
| `attest.test.sh` `close_story_problem` (1405-1418), HARNESS-134 AC-8 | complete-story's body and lead-po's `## Orchestrating`: the two blocks C-3 names |
| `run-queue.test.sh` 1855-1860 (HARNESS-120 AC-6 b) | GREEN → GATES names `bash scripts/run-status.sh`, `Never stop a queued run to requeue it`, `queued behind` |
| `run-queue.test.sh` 1867-1871 (120 AC-6 d) | `Bash(bash scripts/run-status.sh:*)` exactly once in each command |
| `selftest-needed.test.sh` 1461-1489, 1776-1807 | step 2's first line, byte for byte and once; in step 2 `a suite that mentions a changed path and does not declare it `fixture-only`,` once, `` `fixture-only` `` once, no `CI runs the self-test on the PR`, the word `schedule` |
| `story.test.sh`, `reporting.test.sh`, `phase.test.sh`, `policy.test.sh` | `bash scripts/story.sh section`, the next-action reference, `bash scripts/plan.sh after`, the mutation-audit rule: all in sentences this story does not touch |

*Extended.*

| Suite | Pin | What RED adds |
|---|---|---|
| `procedure.test.sh` `check_tools` (260-275) | `allowed-tools` membership, one `allowed-tools lacks` line per missing entry | C-4's two entries, both commands (AC-3) |
| `attest.test.sh` `check_attest_tool` (993-1003), its cases (1272-1297) | no entry equal to `Bash(bash scripts/attest.sh:*)`; an entry equal to `Bash(bash scripts/attest.sh check:*)` | a case with C-4's entries beside the check entry prints nothing; a case with the prefix entry beside all three still prints `permits attest.sh to run any command` |

HARNESS-085, 095, 101 and 134 are DONE and their story files are not edited.

**C-6. Oracle partition, and the needles.** All six criteria are
mechanical: pin code spans closed by their backtick, whole `allowed-tools`
entries compared after trimming, and a region, step or block cut as
`dispatch.test.sh`, `procedure.test.sh` and `attest.test.sh` already cut
them. Nothing is settled-by-number and nothing is oracle-free.

One line per site at most, `<path>: <reason>`, the first reason that
applies, so that "reported with exactly one line" is a fact about the guard.
In `dispatch.test.sh` unless said otherwise:

| Site | In order | Reason |
|---|---|---|
| **S-1** advance-story, GREEN → GATES, cut to the `**GATES → REVIEW.**` line | no block holds `` bash scripts/attest.sh -- bash scripts/gates.sh` `` and `run_in_background` without `feature-developer` | `GREEN → GATES does not run the full gate run itself` |
| | the region holds `exit status` or `last line` | `GREEN → GATES still dispatches the full gate run` |
| | a block names `feature-developer` and does not hold `fail` | `GREEN → GATES dispatches a feature-developer for something other than a failure` |
| | no `` bash scripts/attest.sh check -- bash scripts/gates.sh` `` in or after that block | `GREEN → GATES does not check its own run` |
| **S-2** advance-story, the first step holding the `--changed` span | lacks the attested run span, `run_in_background`, `detached` or the check span, or holds `GATES row` | `the self-test step does not run the self-test itself` |
| | lacks `bash scripts/run-status.sh` or `stop the run` | `the self-test step does not say when a running self-test is stopped` |
| | lacks `Verdict: Ship.` or `` `exit: 0` `` | `the self-test step does not require both the verdict and the record` |
| **S-3** advance-story, the step numbered 1 | lacks `step 2` or `before the review is dispatched` | `GATES → REVIEW step 1 does not start the self-test before the review` |
| | holds `It comes before the self-test because` | `GATES → REVIEW step 1 still says the review comes before the self-test` |
| | lacks `writes nothing in the worktree` or `one named suite` | `GATES → REVIEW step 1 does not tell the reviewer a self-test may be running` |
| **S-4** complete-story, the GATES → REVIEW bullet | lacks `run_in_background`, `bash scripts/attest.sh --` or the `--changed` check span, or holds `returns a verdict` | `its GATES → REVIEW bullet does not say you run the long runs yourself` |
| | lacks `before the review is dispatched`, or holds `so it comes before the self-test` | `its GATES → REVIEW bullet does not start the self-test before the review` |
| **S-5** lead-po | no paragraph of `## Orchestrating` holds the `--changed` span, `run_in_background` and the `--changed` check span | `does not run the long runs itself` |
| | a paragraph of `## Orchestrating` holds `are not yours to wait on` | `still says the long runs are not yours to wait on` |
| | `## More than one worktree` holds `` Dispatch `bash scripts/gates.sh` there `` | `still dispatches the joint gate run` |
| **S-6** both commands' `allowed-tools`, in `procedure.test.sh` | an entry of C-4 is missing | ``allowed-tools lacks `<entry>` ``, one line per entry, as HARNESS-095's are |

Needles that need care, because the word alone cannot fail:

- `feature-developer` survives in the failure block, so "does not dispatch
  the run" is judged by the block the run span is in, never by the word's
  absence from the region.
- Release 154's step 2 already holds the attested run span,
  `run_in_background`, `detached` and the check span: the dispatch runs it
  that way. Those four pass on today's text. What tells today's step from the
  new one is `GATES row`, and S-2's first row needs it.
- Release 154's dispatch paragraph in GREEN → GATES holds `failed`, so S-1's
  third row does not fire on it; the first two rows do.
- `bash scripts/attest.sh --` is not a substring of
  `bash scripts/attest.sh check --`, so S-4's run needle is not satisfied by
  the check.
- A needle is matched against the block flattened to one line, as `flat` and
  `flat_lines` do, so a span wrapped across a line break is still one span.

RED's new assertions over the real tree fail in RED, since the prose is not
yet written. Any that pass on arrival are listed in the handoff with what
earns each; DV-2 is the one this plan already knows of.

**C-7. Baseline measurements (2026-11-25; every transcript since 2026-11-01
under the harness and its consuming projects; a run-only dispatch is a
`feature-developer` whose brief names `attest.sh --` with the full gates or
the self-test and "change nothing"). Not re-measured on 2026-12-03; the
gates column predates HARNESS-134.**

| | Gates | Self-test |
|---|---|---|
| Dispatches | 195 | 30 |
| Model turns, median | 5 | 6 |
| Tokens per dispatch, median | 174,532 | 197,468 |
| Tokens, sum | 43.8 M | 7.4 M |
| Wall time, median | 296 s | 2,750 s |
| Made an edit | 9 | 0 |
| Orchestrator's next turn uncached | 7 | 5 |
| ...of those whose wait passed an hour | 1 of 5 | 5 of 10 |

Diff reviews: 9 of the 23 stories HARNESS-101 to 123 with a `## Diff review`
mention a second round. Read from the story files by a word search, so an
upper bound.

**C-8. Floors.** Read from `.claude/tests/floors.conf` on 2026-12-03:
`dispatch` 248, `procedure` 183, `attest` 222. The second copy is the table
in `.claude/tests/floors.test.sh` (lines 143, 148, 163), not
`selftest.test.sh`, which stopped reading the real floors at HARNESS-131. A
floor changed in one is changed in the other in the same commit. A
superseded assertion that is removed lowers a count: if a floor has to go
down, RED says which assertions went and why, in the handoff, as
`floors.conf` requires. The count to compare with is the `N` of
`bash scripts/selftest.sh <suite>`, never a count of call sites.

**C-9. Release.** `.claude/harness/VERSION` goes from 154 to 155, with the
real date of the change. If another story takes 155 first, this one takes
the next free number.

**No existing export changes signature.** Prose and suites only.

## Deferred verifications

Two mutations, which is the budget in `rules.md`, "Mutation work per story":
the defect put back, and one for an assertion that passes on arrival. Then
two observations of the runtime that no suite can make.

**DV-1. The defect put back, on the real file.** With `run_in_background`
replaced by another word in the real `.claude/commands/advance-story.md`,
the dispatch suite's guard over the real tree must print exactly the two
lines `GREEN → GATES does not run the full gate run itself` and `the
self-test step does not run the self-test itself`, each after the file's
path, and nothing else. This is the story's central claim and its probe
against a real line. RED cannot run it: in RED the real file still
dispatches. **Owner: GATES.**

    bash scripts/mutate.sh .claude/commands/advance-story.md 's/run_in_background/run_in_the_foreground/g' -- bash scripts/selftest.sh dispatch

**DV-2. The prefix entry is still refused beside the new ones, on the real
file.** AC-3's "still" half passes on arrival and on every run after. With
`, Bash(bash scripts/attest.sh:*)` appended to the real `allowed-tools`
line of `.claude/commands/advance-story.md`, the attest suite's guard over
the real tree must print
`.claude/commands/advance-story.md: permits attest.sh to run any command`.
RED could run this against today's file, but the claim is about the line
with C-4's entries on it, which GREEN writes. **Owner: GATES.**

    bash scripts/mutate.sh .claude/commands/advance-story.md 's|^allowed-tools: .*|&, Bash(bash scripts/attest.sh:*)|' -- bash scripts/selftest.sh attest

**DV-3. The mechanism, once: a background attested run announces its own
exit.** This story is the first to follow its own procedure. At GATES →
REVIEW the orchestrator starts
`bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
with `run_in_background` and dispatches the diff review beside it. Paste the
attest record, and one line saying whether the session was told of the exit
without polling and whether the run needed a permission prompt. If the
session loaded the command file before GREEN edited it, the new
`allowed-tools` entries are not in force: say so. The suites cannot check
this: it is the runtime's behaviour, not the file's. **Owner: GATES.**

**DV-4. Stopping a self-test leaves nothing behind.** AC-6's stop rule names
a mechanism nobody has measured on this host. Start the same command in the
background, wait until `bash scripts/run-status.sh` shows it running (not
queued), stop it, and paste: `run-status.sh` answering `idle` for this tree,
and `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
not answering `fresh` with `exit: 0`. If the lock or a suite process outlives
the stop, that is a finding for the user and AC-6 goes to `## Amendments`;
do not paper over it. RED cannot run this: it writes tests only. Nothing
this story builds is needed for it, so the orchestrator may make this
observation before the story leaves PLANNED and paste it here; a result in
hand then lets AC-6 change without an Amendment. **Owner: GATES.**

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

Planned by `bash scripts/plan.sh write HARNESS-135` from `.claude/harness/models.conf`.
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
- PLANNED (second pass, after HARNESS-134 and 137 merged), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported.

## Out of scope

- GREEN's closing full gate run (HARNESS-134), and RED's and GREEN's other
  developer-run attested commands. They are made by the developer that
  built the change, in a dispatch that exists for that work, and a failure
  is fixed there (D-3 in `## Notes`). RED → GREEN in `advance-story.md` is
  not edited.
- `scripts/attest.sh`, `gates.sh`, `selftest.sh`, `run-status.sh`, the run
  queue and the Stop hook: none changes. A gate run in flight is already
  visible to the hook (HARNESS-118).
- `.claude/settings.json`. C-4 says why nothing there is needed, and who
  would change it if it were.
- `.claude/agents/feature-developer.md`. `## Run and report` and "When you
  are dispatched for GATES" stay as they are and serve the failure dispatch.
- `.claude/skills/diff-review/SKILL.md`. The reviewer already changes no
  file; what is new is in the brief step 1 gives it, which is what the
  dispatch reads.
- `bash scripts/check-boundaries.sh` at step 5: already the orchestrator's
  own run.
- When the full gates run at GATES at all: HARNESS-134.
- The PLANNED, DIFF-REVIEW, REVIEW and ADJUDICATE dispatches, `models.conf`
  and its GATES row, which now describes the failure dispatch.
- `plan.sh`'s recommendation (audit CY-1) and CI's `unit` gate (CI-5), both
  held for the user.
- Running the self-test and the full gates at the same time, or two
  self-tests: the machine-wide queue still serialises them.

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
  (resolved `claude-fable-5-2`), from audit `runtime-cut-2026-11-25`, CY-6
  and CY-7.
- The request named HARNESS-097 and 098 as the stories that chose the
  dispatch. They are not; HARNESS-084 (amendment A-1) and HARNESS-085 are,
  and Context answers those.
- PO decisions:
  1. **D-1 (CY-7), the user, 2026-12-03.** Keep the reorder: the self-test
     starts beside the diff review, with AC-6's stop rule (stop the
     self-test when the review routes a fix, wait for `run-status.sh` to
     show no run of this tree, then dispatch the fix). AC-5 and AC-6 stay.
  2. **D-2 (C-4), the user, 2026-12-03.** Agreed: the two new
     `allowed-tools` entries pre-approve the two attested runs in both
     commands. No `settings.json` change.
  3. **D-3, the PO at the second PLANNED pass, 2026-12-03.** GREEN's closing
     full gate run stays with the GREEN developer and is out of scope. It
     did not exist when this story was first planned (HARNESS-134 added it).
     It is not a run-only dispatch: the developer is dispatched to build,
     the run is how it knows it is done, and a failing gate is fixed in the
     context that wrote the code. Moving it to the orchestrator would save no
     dispatch and would add one for every GREEN that fails a gate. The user
     may overrule this before RED.
- Second PLANNED pass, 2026-12-03, a `lead-po` dispatch on the PLANNED row,
  against main at `196bacf` (release 154), after HARNESS-134 (PR 224) and
  HARNESS-137 (PR 225) merged. The story had not left PLANNED, so the
  criteria changed without an Amendment. What changed, and why:
  - **AC-1.** It named "the sentence that runs the full gates" and "the only
    sentence that dispatches a `feature-developer`". The suites cut blocks,
    not sentences, and HARNESS-134 turned the region into five numbered
    steps and four paragraphs, so the criterion is now stated over blocks.
    It gains two things the first cut could not fail on: the block holding
    the run must not itself be a dispatch, and the run-only report
    (`exit status`, `last line`) must be gone, since release 154's dispatch
    paragraph already holds the word `failed`. It also says HARNESS-134's
    order is kept. Control "as HARNESS-134 leaves it" now reads "as it is at
    release 154".
  - **AC-2.** Its four positive needles (the attested run span,
    `run_in_background`, `detached`, the check span) are all in release
    154's step already, because the dispatch runs it that way: the criterion
    as written passed on today's text. It now also requires that the step
    does not hold `GATES row`, which is what today's step fails on. It names
    `selftest-needed.test.sh` beside `procedure.test.sh` as a suite whose
    pins the step keeps.
  - **AC-4.** The "long-run paragraph" is now "one paragraph of
    `## Orchestrating`", as the suite cuts it. Added: complete-story's
    bullet drops `returns a verdict`; lead-po's `## More than one worktree`
    drops "Dispatch `bash scripts/gates.sh` there", which would otherwise
    contradict the paragraph above it; lead-po keeps HARNESS-134 AC-8's two
    sentences, which sit in the paragraph this story rewrites.
  - **AC-5.** `one named suite` is now a quoted span. complete-story's
    bullet must drop `so it comes before the self-test`, its copy of the
    sentence step 1 drops.
  - **AC-6.** The control now says the step otherwise satisfies AC-2, so
    that "exactly one line" is about the stop rule.
  - **AC-3.** Unchanged. Checked against today's frontmatter: both commands
    carry the `check` entry, neither carries the prefix entry or either new
    one.
  - **Contract.** C-1 re-pinned to HARNESS-134's five steps: steps 1 to 4 do
    not change, step 5 is the run. C-5 rebuilt from a search of
    `.claude/tests/` at `196bacf`: every line number moved, and four callers
    were missing (`attest.test.sh`'s `green_close_problems` and
    `close_story_problem` from HARNESS-134, `selftest-needed.test.sh`'s
    byte-exact first line of step 2, `dispatch.test.sh`'s `STEP1_NOT`
    refusing `GATES row` in step 1). C-6 gained the site and reason table.
    C-8: floors are 248, 183, 222 (were 205, 183, 179), and the second copy
    is `floors.test.sh`, not `selftest.test.sh` (HARNESS-131). C-9 added:
    VERSION 154 to 155.
  - **`touches:` and `**Writes:**`.** `.claude/tests/selftest.test.sh`
    replaced by `.claude/tests/floors.test.sh`.
  - **Deferred verifications.** DV-2 added (the prefix entry, on the real
    line); the two runtime observations are now DV-3 and DV-4. DV-4 may be
    made before RED.
  - HARNESS-137 changed `scripts/gates.sh`, the `gates` floor and
    `sigpipe`'s pins. This story writes none of them; nothing here moved
    for it.
- `bash scripts/plan.sh conflicts` on 2026-12-03 reports a CONFLICT between
  this story and HARNESS-138 on `.claude/harness/VERSION`,
  `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`. They do
  not run side by side.

