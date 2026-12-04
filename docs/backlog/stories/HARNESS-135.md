---
id: HARNESS-135
title: The orchestrator runs the full gates and the self-test itself, and reviews the diff while the self-test runs
slug: the-orchestrator-runs-the-full-gates-and
epic: 
type: feature
status: done
phase: DONE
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
  `writes nothing in the worktree`, starts no `gates.sh` or `selftest.sh`
  run in it, and makes any experiment `in a copy outside the worktree`, and
  step 1 no longer holds `one named suite` (AM-3). complete-story's bullet says the self-test
  is started first too, no longer holds `so it comes before the self-test`,
  and still names `diff-review` before the self-test command. *Control:*
  step 1 as it is at release 154 is reported with exactly one line.
- **AC-6** — Given the same steps, when step 2 is read, then it says the
  story goes on to step 3 only with both `Verdict: Ship.` and a `fresh`
  record with `exit: 0`; and that when the review routes a fix while the
  self-test runs, the running self-test `is not stopped`, the fix is
  `dispatched at once`, the running run's record is `not read`
  (`bash scripts/attest.sh check` answers `void` or `stale` for a run whose
  tree moved during or after it), and no `gates.sh` or `selftest.sh` run
  that checks the fix - not the fix dispatch's own, not
  `bash scripts/gates.sh`, not the new self-test - starts while the old
  self-test runs: each is `refused, not queued` by `this worktree's run lock`
  until the old run exits. The orchestrator starts `bash scripts/gates.sh`
  `when the session is told the old run exited`, with `no retry loop` and no
  polling, and the steps start over with a new self-test. Step 2 no longer
  holds `stop the run`, `not a fix` or `waits in the machine queue`; step 1
  no longer holds `stops that run first`; and complete-story's GATES →
  REVIEW bullet no longer holds `stops it first` and says the fix is
  `dispatched at once` and that the runs that check it
  `start when the old self-test exits`. *Controls, one line each:* a step 2
  that satisfies AC-2 and says nothing of a fix routed while the self-test
  runs; a step 2 that satisfies AC-2 and still holds the release-155 stop
  rule (`stop the run`); a step 2 that says the new self-test
  `waits in the machine queue`; a step 2 that still holds `not a fix`.
  (Amended, AM-1, AM-2.)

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
no `gates.sh` or `selftest.sh` run in it, and makes any experiment
`in a copy outside the worktree`. Step 1 does not hold `one named suite`.
*(Amended in RED on return R-2, naming AM-3: it was "and it starts no
`gates.sh` or `selftest.sh` run beyond one named suite". A named suite takes
this worktree's run lock like any other run and is refused, exit 2, while
the self-test holds it, so the permission could never be used.)* Everything from
"Paste that report" to "Go on only once the report's last line is
`Verdict: Ship.`" is unchanged, and so are HARNESS-101's needles in this
step: `lead-po`, `DIFF-REVIEW row`, `bash scripts/plan.sh models`, `Route`,
`bash scripts/classify.sh`. The paste goes into the story file, a `docs`
path the work hash leaves out (`work_gated_stdin`, `.claude/hooks/lib.sh`),
so the orchestrator's own paste does not void the run. The closing sentence
"It comes before the self-test because a fix changes the tree, and a fix
found after the self-test wastes that run." is replaced by a pointer to
step 2's fix rule. *(Amended in RED on return R-1, AM-1 and AM-2: it was "a
pointer to step 2's stop rule", and release 155 wrote "A fix the review
routes while the self-test runs stops that run first; step 2 says how." The
pointer stays; the words `stops that run first` go - say, for instance, that
step 2 says what happens to a running self-test when a fix is routed.)*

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
and checked the same way". ~~The stop rule~~ *(superseded in RED on return
R-1 by AM-1 and AM-2; release 155 wrote it as "stop the run (the session's
own tool for stopping a background command), ask `bash scripts/run-status.sh`
until it answers `idle` for this tree, and only then follow the route", and
DV-4 measured that the stop does not stop the run on this host.)* The fix
rule, which replaces it: if step 1's review routes a fix while this run is
going, the running self-test `is not stopped`; the fix is `dispatched at
once`, and the running run's record is `not read` - `bash scripts/attest.sh
check` answers `` `void` `` or `` `stale` `` for a run whose tree moved during
or after it. No `gates.sh` or `selftest.sh` run that checks the fix - the fix
dispatch's own, `bash scripts/gates.sh`, the new self-test - starts while the
old self-test runs: each is `refused, not queued` by `this worktree's run
lock` until the old run exits (`scripts/run-lock.sh` refuses a live holder
with exit 2 and never waits; the machine queue is joined only after the lock
is taken). The orchestrator starts `bash scripts/gates.sh` `when the session
is told the old run exited`, with `no retry loop` and no polling, and these
steps start over with a new self-test. The fix dispatch's brief tells it to
start no `gates.sh` or `selftest.sh` run while the old run holds the lock and
to return after its edits; a subagent is never told the old run exited, so
the check of its fix is the orchestrator's gates run. (Contract only, for
GREEN; not an AC needle.) The sentence "Until it exits, nothing that runs
tests or writes runs in this worktree: not `gates.sh`, not a second
self-test, not a fix." loses `not a fix`, which contradicts the fix being
dispatched at once. Step 2 then holds none of `stop the run`, `not a fix` or
`waits in the machine queue`: each is matched as written, so "do not stop
the running self-test" and "is not a fix" hold them too. Go on to step 3
only with `Verdict: Ship.` and a fresh record with `exit: 0`. A self-test
failure takes GATES' own routes, the feature-developer or RED, as today.

**C-3. `complete-story.md` and `lead-po.md`.**

- complete-story, the GATES → REVIEW bullet (45-70): "The full gates and the
  self-test each run in a `feature-developer` dispatch on the GATES row that
  returns a verdict you check with" becomes: you run each yourself, through
  `bash scripts/attest.sh --` with `run_in_background`, and check it with
  `bash scripts/attest.sh check`; a failing gate or suite goes to a
  `feature-developer` on the GATES row. The bullet says the self-test is
  started before the review is dispatched and the review runs beside it;
  "a fix it asks for changes the tree, so it comes before the self-test"
  becomes the fix rule in a clause *(amended in RED on return R-1, AM-1 and
  AM-2: it was "the stop rule", which release 155 wrote as "a fix the review
  routes stops it first, and the fix waits until `bash scripts/run-status.sh`
  shows no run of this tree"; now the clause says the fix is `dispatched at
  once` and the runs that check it `start when the old self-test exits`, and
  does not hold `stops it first`)*; and it keeps `diff-review` and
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
| | *(added in RED)* no `` bash scripts/attest.sh check -- bash scripts/gates.sh` `` before the run: in an earlier block, or earlier in the run's own block | `GREEN → GATES runs the full gate run before it checks GREEN's record` |
| **S-2** advance-story, the first step holding the `--changed` span | lacks the attested run span, `run_in_background`, `detached` or the check span, or holds `GATES row` | `the self-test step does not run the self-test itself` |
| | ~~lacks `bash scripts/run-status.sh` or `stop the run`~~ *(superseded on return R-1, AM-1 and AM-2, by the four rows below)* | ~~`the self-test step does not say when a running self-test is stopped`~~ |
| | *(R-1)* holds `stop the run` | `the self-test step still stops a running self-test for a fix` |
| | *(R-1)* holds `not a fix` | `the self-test step still says no fix runs beside a running self-test` |
| | *(R-1)* holds `waits in the machine queue` | `the self-test step says a second run in this worktree waits in the machine queue` |
| | *(R-1)* lacks `is not stopped`, `dispatched at once`, `not read`, `` `void` ``, `` `stale` ``, `refused, not queued`, `this worktree's run lock`, `when the session is told the old run exited` or `no retry loop` | `the self-test step does not say a running self-test is left to finish` |
| | lacks `Verdict: Ship.` or `` `exit: 0` `` | `the self-test step does not require both the verdict and the record` |
| **S-3** advance-story, the step numbered 1 | lacks `step 2` or `before the review is dispatched` | `GATES → REVIEW step 1 does not start the self-test before the review` |
| | holds `It comes before the self-test because` | `GATES → REVIEW step 1 still says the review comes before the self-test` |
| | *(R-2, AM-3)* holds `one named suite` | `GATES → REVIEW step 1 still lets the reviewer run one named suite` |
| | lacks `writes nothing in the worktree` or ~~`one named suite`~~ `in a copy outside the worktree` *(R-2, AM-3)* | `GATES → REVIEW step 1 does not tell the reviewer a self-test may be running` |
| | *(R-1)* holds `stops that run first` | `GATES → REVIEW step 1 still says a fix stops the running self-test` |
| **S-4** complete-story, the GATES → REVIEW bullet | lacks `run_in_background`, `bash scripts/attest.sh --` or the `--changed` check span, or holds `returns a verdict` | `its GATES → REVIEW bullet does not say you run the long runs yourself` |
| | lacks `before the review is dispatched`, or holds `so it comes before the self-test` | `its GATES → REVIEW bullet does not start the self-test before the review` |
| | *(R-1)* holds `stops it first`, or lacks `dispatched at once` or `start when the old self-test exits` | `its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits` |
| **S-5** lead-po | no paragraph of `## Orchestrating` holds the `--changed` span, `run_in_background` and the `--changed` check span | `does not run the long runs itself` |
| | a paragraph of `## Orchestrating` holds `are not yours to wait on` | `still says the long runs are not yours to wait on` |
| | `## More than one worktree` holds `` Dispatch `bash scripts/gates.sh` there `` | `still dispatches the joint gate run` |
| **S-6** both commands' `allowed-tools`, in `procedure.test.sh` | an entry of C-4 is missing | ``allowed-tools lacks `<entry>` ``, one line per entry, as HARNESS-095's are |

*RED amendment to S-1 (2026-12-03, test-developer).* The fifth S-1 row was
added. AC-1 says "the order HARNESS-134 fixed is kept: ..., then the record
check, then the run", and no row and no kept pin could fail on that last
step: `attest.test.sh` `green_close_problems` orders the deferred
verifications, `mutate.sh --check` and the record check against the first
`feature-developer`, never against the run, which since this story names no
`feature-developer`. A region with the run as step 4 and the record check as
step 5 satisfies all four rows as written (the run's block is found, no
`exit status`, the failure block says `failed`, a check follows the run). The row is checked
last, so the release-154 region and DV-1 still print exactly the lines the
criteria and DV-1 name. The criterion is unchanged; this is the one row it
was missing. Case `gg-run-before-check` in `dispatch.test.sh`.

*RED amendment on return R-1 (2026-12-03, test-developer), naming AM-1 and
AM-2.* AC-6 was amended twice after GREEN: AM-1 (DV-4: the session's stop
does not stop a background self-test on this host) replaced the stop rule
with "leave it running", and AM-2 (the worktree run lock refuses a second
run rather than queueing it) corrected AM-1's "waits in the machine queue".
So S-2's second row, which required the stop rule, is superseded by four
rows: three refusals, in the order `stop the run`, `not a fix`,
`waits in the machine queue`, each its own line so a control names its own
defect, then the amended criterion's nine spans, all required. The refusals
come first because the release-155 text both holds the stop rule and lacks
the new words, and "still stops" is the truer description of it. S-3 gains
a last row for `stops that run first`, and S-4 one for `stops it first` and
its two required spans; each comes last, so the release-154 controls and
DV-1 still print the lines they printed. `do not poll` and "The session is
told when the run exits" are deliberately not needles: step 2 already holds
both for the original run, so they cannot fail (AM-2 adjudication). Every
other row's output is unchanged.

*RED amendment on return R-2 (2026-12-03, test-developer), naming AM-3.*
AC-5 was amended after diff review round 1, finding 1: the reviewer's brief
no longer allows `one named suite`, and says any experiment is made
`in a copy outside the worktree`. S-3 gains a refusal row for
`one named suite`, checked after `It comes before the self-test because` and
BEFORE the brief row, so release 155's brief - which both holds the span and
lacks the copy clause - is reported as the refusal, "still lets the reviewer
run one named suite", the truer description, with one line. The brief row
now requires `writes nothing in the worktree` and
`in a copy outside the worktree`. The release-154 controls and DV-1 are
unchanged (they fail S-3's first row before either is read), and so is every
other row's output.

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

**Result (GATES, 2026-12-03):** run by the orchestrator, exactly the command
above. The guard printed exactly the two predicted lines and nothing else;
restore verified, `mutate.sh --check` clean.

```
=== mutate: .claude/commands/advance-story.md (2 line(s) changed by s/run_in_background/run_in_the_foreground/g) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
    FAIL dispatch_problems over the real tree prints nothing: ...
         expected: 
         actual:   .claude/commands/advance-story.md: GREEN → GATES does not run the full gate run itself
         .claude/commands/advance-story.md: the self-test step does not run the self-test itself
dispatch: 276 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_advance-story.md.20261203T173708Z.114.bak) ===
```

**Re-run after R-1 (GATES, 2026-12-03):** the same command on the GREEN
tree (9f593dd), by the orchestrator. Still exactly the two predicted lines
and nothing else, now against the 309-unit suite; restore verified,
`mutate.sh --check` clean.

```
=== mutate: .claude/commands/advance-story.md (2 line(s) changed by s/run_in_background/run_in_the_foreground/g) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
    FAIL dispatch_problems over the real tree prints nothing: ...
         actual:   .claude/commands/advance-story.md: GREEN → GATES does not run the full gate run itself
         .claude/commands/advance-story.md: the self-test step does not run the self-test itself
dispatch: 308 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_advance-story.md.20261203T203127Z.2013.bak) ===
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

**Re-run after review round 1 (GATES, 2026-12-03):** the same command on
2aff52c (R-2 and the round-1 fixes), by the orchestrator. Still exactly
the two predicted lines, now against the 312-unit suite; restore verified,
`mutate.sh --check` clean. DV-2 was not re-run: the round-1 fixes leave
`advance-story.md`'s `allowed-tools` line, the only line it reads,
unchanged since its last run (`git diff 9f593dd HEAD` shows no change to it).

```
=== mutate: .claude/commands/advance-story.md (2 line(s) changed by s/run_in_background/run_in_the_foreground/g) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
         actual:   .claude/commands/advance-story.md: GREEN → GATES does not run the full gate run itself
         .claude/commands/advance-story.md: the self-test step does not run the self-test itself
dispatch: 311 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_advance-story.md.20261203T223718Z.1063.bak) ===
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

**DV-2. The prefix entry is still refused beside the new ones, on the real
file.** AC-3's "still" half passes on arrival and on every run after. With
`, Bash(bash scripts/attest.sh:*)` appended to the real `allowed-tools`
line of `.claude/commands/advance-story.md`, the attest suite's guard over
the real tree must print
`.claude/commands/advance-story.md: permits attest.sh to run any command`.
RED could run this against today's file, but the claim is about the line
with C-4's entries on it, which GREEN writes. **Owner: GATES.**

    bash scripts/mutate.sh .claude/commands/advance-story.md 's|^allowed-tools: .*|&, Bash(bash scripts/attest.sh:*)|' -- bash scripts/selftest.sh attest

**Result (GATES, 2026-12-03):** run by the orchestrator, exactly the command
above. The prefix entry beside C-4's two entries is refused with the
predicted line; restore verified, `mutate.sh --check` clean.

```
=== mutate: .claude/commands/advance-story.md (1 line(s) changed by s|^allowed-tools: .*|&, Bash(bash scripts/attest.sh:*)|) ===
=== mutate: running bash scripts/selftest.sh attest ===
    FAIL attest_problems over REPO_ROOT prints nothing
         expected: 
         actual:   .claude/commands/advance-story.md: permits attest.sh to run any command
attest: 225 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_advance-story.md.20261203T173815Z.1759.bak) ===
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

**Re-run after R-1 (GATES, 2026-12-03):** the same command on the GREEN
tree (9f593dd), by the orchestrator. Same refusal; restore verified,
`mutate.sh --check` clean.

```
=== mutate: .claude/commands/advance-story.md (1 line(s) changed by s|^allowed-tools: .*|&, Bash(bash scripts/attest.sh:*)|) ===
=== mutate: running bash scripts/selftest.sh attest ===
    FAIL attest_problems over REPO_ROOT prints nothing
         actual:   .claude/commands/advance-story.md: permits attest.sh to run any command
attest: 225 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_advance-story.md.20261203T203339Z.1063.bak) ===
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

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

**Result (GATES → REVIEW round 1, 2026-12-03): the session was told of
the exit, without polling and without a permission prompt.** The
orchestrator started the command below with the Bash tool's
`run_in_background` at 20:57:07Z and dispatched the round-1 diff review
beside it. It made no poll; the session received the tool's
completion notice when the run exited (`failed with exit code 1`), about
82 minutes later, and only then read the record. No permission prompt
appeared at the start, but the session runs in auto mode and loaded the
command file before GREEN added the two `allowed-tools` entries, so
whether those entries alone would spare a prompt was not observed. The
record is `void`, as step 2 now predicts: the review routed a fix (AM-3,
R-2) and the tree moved under the run, so it was not read for a verdict.

```
run:      2026-12-03T20:57:07Z
command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
tree:     9b09e1d9f78d4023477f3b5028739f9eecb1f48c
after:    9218dc918fe9890de03715607c8a42debb73e2b2
status:   void: tree changed during the run
exit:     1
duration: 4945s
last:     1 of 20 harness suite(s) FAILED.
log:      .claude/state/attest-logs/20261203T205707Z.437.log
void: tree changed during the run
```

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

**Result (GATES, 2026-12-03): the stop did not stop the run. Finding, put
to the user.** The orchestrator started
`SELFTEST_JOBS=4 bash scripts/attest.sh -- bash scripts/selftest.sh --changed`
with the Bash tool's `run_in_background`, waited until `run-status.sh`
answered `running`, then stopped that background task with the session's
task-stop tool, which reported success at about 17:42:50Z. On this host (Git
Bash on Windows) the attest wrapper, `selftest.sh` and every suite process
went on running and the machine queue stayed held:

```
$ bash scripts/run-status.sh          # 17:42:4xZ, before the stop
run-status: running: pid 7597, started 2026-12-03T17:42:16Z: scripts/selftest.sh --changed

  (task stop reported: Successfully stopped task)

$ bash scripts/run-status.sh          # 17:45:04Z, two minutes after it
run-status: running: pid 7597, started 2026-12-03T17:42:16Z: scripts/selftest.sh --changed
run-status: machine queue: held by pid 7597, started 2026-12-03T17:42:44Z, in <this worktree>: scripts/selftest.sh --changed

$ ps -ef | grep -E 'selftest|test\.sh|attest'
   ryanc    7532    7516  11:42:11 bash scripts/attest.sh -- bash scripts/selftest.sh --changed
   ryanc    7597    7532  11:42:14 bash scripts/selftest.sh --changed
   ryanc    8160    7597  11:42:45 bash .claude/tests/boundaries.test.sh
   ryanc    8165    7597  11:42:45 bash .claude/tests/dispatch.test.sh
   ryanc    8172    7597  11:42:46 bash .claude/tests/run-queue.test.sh
   ryanc    8178    7597  11:42:47 bash .claude/tests/procedure.test.sh
   (and their children)
```

So AC-6's stop rule, as written, names a mechanism that does not work here:
"stop the run, ask `run-status.sh` until `idle`" would wait for the whole run
to finish on its own. Per this block, AC-6 goes to `## Amendments` for the
user's decision. The run was left to finish rather than killed by other
means.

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


- **AM-1 (AC-6).** It said that when the review routes a fix while the
  self-test runs, "the running self-test is stopped, `bash scripts/run-status.sh`
  is asked until it shows no run of this tree, and only then is the fix
  dispatched", with the control "a step 2 that satisfies AC-2 and has no stop
  rule". It now says the running self-test is not stopped, the fix is
  dispatched at once, the running run's record is not read, and after the fix
  `bash scripts/gates.sh` runs again and the steps start over with a new
  self-test, which waits in the machine queue behind the old one; step 1 and
  complete-story's bullet no longer say the fix stops the run; the controls
  are a step 2 silent about a fix routed mid-run and a step 2 still holding
  `stop the run`. Approved by the user, 2026-12-03 ("Let it run out"). Why:
  DV-4 measured the stop on this host (Git Bash on Windows) and it does not
  stop the run - the session's task-stop reported success and `attest.sh`,
  `selftest.sh`, every suite process and the machine queue lock were alive two
  and three minutes later - so the rule as written waits out the whole run
  while claiming to have stopped it. The replacement needs no stop:
  `attest.sh` records a run whose tree moved while it ran as `void` and
  `check` answers `stale` for one whose tree moved after, so the abandoned
  run's record cannot check `fresh` for the fixed tree.
- **Adjudicated AM-1:** `fable` (resolved claude-fable-5-2), 2026-12-03, upheld. On a scratch script of its own (parent bash, three `bash -c` children, three `sleep 300`, started with `run_in_background`) the parent was terminated; 12 s later all six descendants were alive and the session had already reported the background task ended (exit 143); the survivors were then killed by recorded pid. The dispatch had no task-stop tool, so the stop itself was not repeated and rests on DV-4's pasted output. `scripts/attest.sh` read: lines 186-191 record `void: tree changed during the run`, lines 133-142 make `check` answer that or `stale`, never `fresh`, when the work hash moved; a fix touching only `docs` paths does not move the hash.
- **AM-2 (AC-6).** After AM-1 it said that once the fix is dispatched
  "`bash scripts/gates.sh` runs again and the steps start over with a new
  self-test, which waits in the machine queue behind the old one while that
  is still running", and that complete-story's bullet "says the fix does not
  wait for the running self-test". It now says no `gates.sh` or `selftest.sh`
  run that checks the fix - the fix dispatch's own, `bash scripts/gates.sh`,
  the new self-test - starts while the old self-test runs: each is refused,
  not queued, by this worktree's run lock until the old run exits, and the
  orchestrator starts `bash scripts/gates.sh` when the session is told the
  old run exited, with no retry loop and no polling, after which the steps
  start over with a new self-test. Step 2 also no longer holds `not a fix`
  or `waits in the machine queue`; complete-story's bullet says the fix is
  dispatched at once and the runs that check it start when the old self-test
  exits; two controls are added, a step 2 that says the new self-test waits
  in the machine queue and a step 2 that still holds `not a fix`. AM-1's
  other parts stand: the run is not stopped, the fix is dispatched at once,
  the old record is not read, `stop the run`, `stops that run first` and
  `stops it first` are gone. Approved by the user, 2026-12-03 ("Keep
  overlap, reword"). Why: the machine queue is joined only by a run that has
  already taken its own worktree's run lock, and that lock refuses rather
  than waits, so a second run in the worktree of the old self-test exits 2
  and never queues; the RED test-developer met it as `gates.sh --fast` and
  `selftest.sh dispatch` refused beside DV-4's run. Release 155's step 2
  also says "not a fix" may run beside the self-test, which contradicts the
  fix being dispatched at once.
- **Adjudicated AM-2:** `fable` (resolved claude-fable-5-2), 2026-12-03, upheld. With DV-4's `scripts/selftest.sh --changed` holding this worktree's lock, four commands of its own were each refused with exit 2 and `run-lock: refusing to start ...: another harness run holds this worktree's lock.`, none printing a queued line: `bash scripts/selftest.sh floors`, `bash scripts/gates.sh --gate unit`, `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` and `bash scripts/gates.sh`; `run-status.sh` named the same run before and after. `scripts/run-lock.sh` read: lines 180-189 refuse on a live holder, and lines 169, 174 and 199 join the machine queue only after the lock is taken; `scripts/gates.sh` line 310 and `scripts/selftest.sh` line 629 exit 2 on the refusal. That the session is told when a `run_in_background` command exits is the Bash tool's documented behaviour, not re-measured here.
- **AM-3 (AC-5).** It said the reviewer's brief says it `writes nothing in
  the worktree` and starts no `gates.sh` or `selftest.sh` run beyond
  `one named suite`. It now says the brief says it `writes nothing in the
  worktree`, starts no `gates.sh` or `selftest.sh` run in it, and makes any
  experiment `in a copy outside the worktree`, and that step 1 no longer
  holds `one named suite`. Why: a single named suite takes this worktree's
  run lock like any other run and is refused with exit 2 while the
  self-test holds it, so the permission can never be used, and it
  contradicted step 2's "no other `gates.sh` or `selftest.sh` run starts in
  this worktree". Approved by the user, 2026-12-03 ("Amend AC-5").
- **Adjudicated AM-3:** `fable` (resolved claude-fable-5-2), 2026-12-03, diff review round 1, finding 1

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
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported.
- ADJUDICATE (AM-1), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Upheld.
- RED (R-1, partial), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported. Stopped on the run-lock finding (AM-2).
- ADJUDICATE (AM-2), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Upheld.
- RED (R-1, finished), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported. Same dispatch resumed after AM-2; red run, five mutations, floors and `--fast` recorded.
- GREEN (after R-1), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported. dispatch 309/0, procedure 193/0, attest 226/0, `--fast` exit 0, all records `fresh`.
- DIFF-REVIEW (round 1), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Four findings (1 AMEND on AC-5, 3 GATES).
- RED (R-2), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported. Edits made while the round-1 self-test held the lock; the runs made after it exited.
- GREEN (after R-2, round-1 findings 1 to 4), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported. dispatch 312/0, procedure 193/0, attest 226/0, `--fast` exit 0, all `fresh`.
- DIFF-REVIEW (round 2), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Ship; one nice-to-have.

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

Every criterion is structural (C-6: mechanical, no metric invented, nothing
settled-by-number). One level only: a pure-bash guard over the prose, run
over REPO_ROOT, where it must be silent, and over fixtures compliant by
construction with one thing regressed, where it must print exactly the one
line C-6 pins. Unlike a source RED, the guards live in the test files, so
every fixture assertion and control below EXECUTES in RED; only the
real-tree assertions are red, because the prose is not rewritten yet. The
"today" controls are the release-154 sites copied verbatim into the suites
(`R154_*` in `dispatch.test.sh`, `R154_TOOLS_A` in `procedure.test.sh`), not
read from the tree, so they stay controls after GREEN.

**`dispatch.test.sh`** (guard `dispatch_problems`, one function per site,
`s1_problem` .. `s5_problem`; 277 executed at the first RED, 309 after
return R-1):

| AC | Site | Assertions |
|---|---|---|
| all | real tree | `dispatch_problems "$REPO_ROOT"` prints nothing (RED: five lines, one per site) |
| AC-1 | S-1, GREEN → GATES cut to the `**GATES → REVIEW.**` line, in blocks | controls: release-154 region (one line `does not run the full gate run itself`); run itself with no `run_in_background` (same); the run+`run_in_background` block is a `feature-developer` dispatch that says `failed` (same). Rows: bare `gates.sh`; `--fast` run; `run_in_background` in another block; no heading; run only after `**GATES → REVIEW.**`; a bold paragraph inside the region does not end it (silent); `exit status`; `last line`, wrapped, in a later paragraph; `feature-developer` without `fail` in a paragraph, a numbered step, a list item; no check in or after the run block; check inside the run block (silent); `--fast` check; check only outside the region; run before the record check (the row RED added to C-6); check earlier in the run's own block (silent) |
| AC-2 | S-2, the first step holding the `--changed` span | controls: release-154 step 2 (one line `does not run the self-test itself`); run itself, no `run_in_background` (same). Rows: each of the run span, `detached`, the check span removed; `GATES row` present; check without `SELFTEST_JOBS=4`; targeted check; the words in another step; no step; no `Verdict: Ship.`; no `` `exit: 0` ``; bare `exit: 0` |
| AC-6 (as amended by AM-1, AM-2; rewritten on return R-1) | S-2, the fix rule | controls, one line each: a step satisfying AC-2 silent about a mid-run fix (`does not say a running self-test is left to finish`); release 155's stop paragraph, verbatim, in place of the fix rule (`still stops a running self-test for a fix`); release 155's "not a fix" sentence, verbatim, beside the fix rule (`still says no fix runs beside a running self-test`); AM-1's "waits in the machine queue" beside it (`says a second run in this worktree waits in the machine queue`). Rows: `stop the run` beside the fix rule, wrapped, and as "stop the running"; `not a fix` wrapped; `waits in the machine queue` wrapped; all three refused spans at once give only the stop line; both refused spans in step 3 instead (silent); each of the nine required spans removed (9 cases); "is stopped", "queued, not refused", "a retry loop", bare `void` (negations and near-misses); the fix rule in step 1 instead of step 2 |
| AC-6 | S-3, step 1 | control: step 1 plus release 155's closing sentence, verbatim (`step 1 still says a fix stops the running self-test`); wrapped; the span in step 2 instead (silent) |
| AC-6 | S-4, complete-story's bullet | control: release 155's clause, verbatim, in place of the amended one (`does not say a fix is dispatched at once and checked when the old self-test exits`); `stops it first` beside the amended clause, and wrapped; each of `dispatched at once` and `start when the old self-test exits` removed; AM-1's wording "does not wait for the running self-test" |
| AC-6 | whole tree | release 155's stop rule at its three sites in an otherwise compliant tree prints exactly the S-2, S-3, S-4 stop lines, in that order (what the real tree prints in R-1's RED, kept as a fixture) |
| AC-5 | S-3, the step numbered 1 | control: release-154 step 1 (one line `does not start the self-test before the review`). Rows: no `step 2`; no `before the review is dispatched`; `It comes before the self-test because`, also wrapped; no `writes nothing in the worktree`; ~~no `one named suite`~~ *(R-2, AM-3)* no `in a copy outside the worktree`; the amended brief wrapped (silent); control: release 155's brief (one line, `still lets the reviewer run one named suite`); `one named suite` wrapped and negated (the same line); the words in step 2 instead; no step numbered 1 |
| AC-4, AC-5 | S-4, complete-story's bullet | control: release-154 bullet (one line). Rows: each of `run_in_background`, `bash scripts/attest.sh --`, the `--changed` check removed; `returns a verdict`; the words only in the next bullet; no bullet; no `before the review is dispatched`; `so it comes before the self-test` |
| AC-4 | S-5, lead-po | control: release-154 long-run paragraph, ladder sentence and Two-PRs paragraph (one line). Rows: each of the bare `--changed` span, `run_in_background`, the check span removed; needles split across paragraphs; paragraph only in a later section; `are not yours to wait on` in another paragraph, wrapped, and only in another section (silent); `Dispatch `bash scripts/gates.sh` there` wrapped, and only in another section (silent); kept L_RUNG/L_CHECK cases |
| kept | HARNESS-085 AC-3, AC-5, missing files | unchanged; old-tree fixtures (pre-085, HARNESS-094) re-expected with the new reasons; the release-154 tree prints the five lines S-1..S-5 in order |

**`procedure.test.sh`** (`check_tools`, S-6; 193 executed): real tree
silent (RED: four `allowed-tools lacks` lines); AC-3 controls, each command
lacking each C-4 entry gives one line naming it (4 cases); the prefix entry in
their place gives both lines; an entry narrowed to `--changed`; no `:*`; the
entry only in the body; spaced entries (silent); the release-154 tools line,
verbatim, in both commands gives the four lines in order.

**`attest.test.sh`** (`check_attest_tool`, unchanged; +4): C-4's two entries
beside the check entry print nothing, in each command; the prefix entry
beside all three still prints `permits attest.sh to run any command`, in
each command. AC-3's "still carries the check, still no prefix" over the
real tree is the existing `attest_problems over REPO_ROOT prints nothing`,
which passes on arrival and is earned by DV-2 at GATES.

**`floors`**: the three floors raised, both copies (C-8).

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

RED by `test-developer`, 2026-12-03. Model: `opus` per the agent definition
and `## Model guidance`, no override in the brief (the dispatch resolved to
Opus 5.5, `claude-opus-5-5`; the orchestrator records it under
`## Model guidance`). Nothing committed.

**Commands** (from the worktree, one suite at a time):

    bash scripts/attest.sh -- bash scripts/selftest.sh dispatch
    bash scripts/attest.sh -- bash scripts/selftest.sh procedure
    bash scripts/attest.sh -- bash scripts/selftest.sh attest
    bash scripts/attest.sh -- bash scripts/selftest.sh floors
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

All on tree `594548ba6757965008e6747c0c083a6265ea1094` (Windows host, local):

| Suite | Record `last:` | exit | Result | Log |
|---|---|---|---|---|
| dispatch | `1 of 1 harness suite(s) FAILED.` | 1 | 276 passed, 1 failed (277 executed) | `.claude/state/attest-logs/20261203T164208Z.40670.log` |
| procedure | `1 of 1 harness suite(s) FAILED.` | 1 | 192 passed, 1 failed (193 executed) | `.claude/state/attest-logs/20261203T164242Z.42102.log` |
| attest | `1 harness suite(s) passed.` | 0 | 226 passed, 0 failed | `.claude/state/attest-logs/20261203T163729Z.31058.log` |
| floors | `1 harness suite(s) passed.` | 0 | 9 passed | `.claude/state/attest-logs/20261203T164302Z.42786.log` |
| gates --fast | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | 0 | every gate unconfigured in this repo | `.claude/state/attest-logs/20261203T164326Z.1399.log` |

**The red, verbatim** (dispatch log, then procedure log):

```
    FAIL dispatch_problems over the real tree prints nothing: GREEN → GATES runs `bash scripts/attest.sh -- bash scripts/gates.sh` itself with `run_in_background`, after the record check, checks its own run, and names a feature-developer only for a failure; [...]
         expected: 
         actual:   .claude/commands/advance-story.md: GREEN → GATES does not run the full gate run itself
         .claude/commands/advance-story.md: the self-test step does not run the self-test itself
         .claude/commands/advance-story.md: GATES → REVIEW step 1 does not start the self-test before the review
         .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say you run the long runs yourself
         .claude/agents/lead-po.md: does not run the long runs itself
dispatch: 276 passed, 1 failed
FAIL dispatch  did 276 units of work, below the floor of 277 in .claude/tests/floors.conf
```

```
    FAIL procedure_problems over the real tree prints nothing: [...]
         expected: 
         actual:   .claude/commands/advance-story.md: allowed-tools lacks `Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)`
         .claude/commands/advance-story.md: allowed-tools lacks `Bash(bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh:*)`
         .claude/commands/complete-story.md: allowed-tools lacks `Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)`
         .claude/commands/complete-story.md: allowed-tools lacks `Bash(bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh:*)`
procedure: 192 passed, 1 failed
FAIL procedure  did 192 units of work, below the floor of 193 in .claude/tests/floors.conf
```

**Why this is the right red.** In each suite exactly one assertion fails, the
real-tree guard, and it prints one line per site, the first C-6 reason for
that site. That output is byte for byte what the `r154` fixture case
(release-154 text of all five sites) expects, so the real tree is reported for
the reason the criteria name and nothing else. Every fixture case and control
ran and passed: the guards live in the test files, so unlike a source RED
nothing here fails at import. The `below the floor` line is the floor
raised to the green count (C-8). attest is green in RED, as planned: its
guard does not change, and the AC-3 "still" half is earned below.

**One line per assertion, by AC** (full table in `## Test plan`):

- AC-1, `dispatch.test.sh` "AC-1: the GREEN → GATES region": 3 controls
  (release 154; no `run_in_background`; run block is a `feature-developer`
  dispatch) plus 18 row and near-miss cases, all S-1.
- AC-2, AC-6, "AC-2: the self-test step": 2 AC-2 controls, AC-6's
  no-stop-rule control, 13 cases on S-2. Kept: HARNESS-095's four
  full-spelling cases, re-expected.
- AC-5, "HARNESS-135 AC-5: step 1": control plus 8 cases on S-3. Bullet
  half: the S-4 cases `bullet-no-before`, `bullet-so-it-comes`.
- AC-4, "AC-4: complete-story's bullet and lead-po": S-4 control and 8
  cases; S-5 control and 10 cases; 6 kept L_RUNG and L_CHECK cases.
- AC-3, `procedure.test.sh` "HARNESS-135 AC-3": 4 one-line controls, the
  prefix-instead, narrowed, no-`:*`, in-body, spaced and release-154 cases.
  `attest.test.sh`: 4 cases (C-4 entries silent; prefix beside them refused),
  both commands.
- Whole-tree cases: pre-HARNESS-085 tree (7 lines), HARNESS-094 tree
  (5 lines), release-154 tree (5 lines, S-1..S-5).

**Files touched:** `.claude/tests/dispatch.test.sh` (HARNESS-085/095
block rewritten, lines 1-949 of the old file; HARNESS-101 on unchanged),
`.claude/tests/procedure.test.sh`, `.claude/tests/attest.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, and this story
(`## Contract` C-6 amended, `## Test plan`, this section). Not the three
prose sites, not VERSION (GREEN's, C-9).

**What GREEN's prose must satisfy (the "export shape" of a prose story).**
Every needle is matched as a fixed string against the block, step, bullet or
paragraph flattened to one line, so wrapping is free; the code spans carry
their closing backtick.

- *advance-story, GREEN → GATES*, from `**GREEN → GATES.**` to the line
  beginning `**GATES → REVIEW.**`, split into blocks (blank line, or a line
  starting `- ` or `N. `, indented or not):
  - one block holds `` bash scripts/attest.sh -- bash scripts/gates.sh` ``
    and `run_in_background` and not `feature-developer`;
  - nowhere in the region `exit status` or `last line`, the stamp and
    BLOCKED paragraphs included;
  - every block naming `feature-developer` holds lowercase `fail`
    (`failed`, `failure`); `Failed` alone does not count;
  - `` bash scripts/attest.sh check -- bash scripts/gates.sh` `` in or after
    the run's block, and also before the run (step 4 does that already);
  - kept: `attest.test.sh` `green_close_problems` wants
    `## Deferred verifications` < `` `bash scripts/mutate.sh --check` `` <
    the check span < the region's first `feature-developer`, and
    `` not `fresh` with `exit: 0` ``; `run-queue.test.sh` wants
    `bash scripts/run-status.sh`, `Never stop a queued run to requeue it`
    and `queued behind` in this region.
- *GATES → REVIEW step 1*, the step numbered 1 (its continuation lines must
  stay indented and unbroken by a blank line): `step 2`,
  `before the review is dispatched`, `writes nothing in the worktree`,
  `one named suite`; not `It comes before the self-test because`. Kept: no
  `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` span and no
  `GATES row` in it; `lead-po`, `DIFF-REVIEW row`,
  `bash scripts/plan.sh models`, `Route`, `bash scripts/classify.sh`,
  the `` `diff-review` `` skill, `## Diff review`, `Must fix`,
  `bash scripts/gates.sh`, `Verdict: Ship.`.
- *Step 2*, the first step holding the `--changed` span: the attested run
  span, `run_in_background`, `detached`, the check span; no `GATES row`;
  `bash scripts/run-status.sh` and `stop the run`; `Verdict: Ship.` and
  `` `exit: 0` `` (with backticks). Kept: the byte-exact first line, every
  `procedure.test.sh` and `selftest-needed.test.sh` word C-5 lists.
- *complete-story's bullet* (from `- **GATES → REVIEW` to the next `- ` line
  or blank line, so no blank line inside it): `run_in_background`,
  `bash scripts/attest.sh --`, the `--changed` check span,
  `before the review is dispatched`; not `returns a verdict`, not
  `so it comes before the self-test`. Kept: `` `diff-review` `` and
  `` `bash scripts/selftest-needed.sh` `` before the first `--changed` span,
  so say "started before the review is dispatched" after naming the review;
  `lead-po`, `DIFF-REVIEW row`, not `fresh feature-developer`.
- *lead-po*: one blank-line paragraph of `## Orchestrating` holding the
  `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` span (opening
  backtick too), `run_in_background` and the `--changed` check span; no
  paragraph there with `are not yours to wait on`; `## More than one
  worktree` without `` Dispatch `bash scripts/gates.sh` there ``. Kept
  (`close_story_problem`): a block with
  `` bash scripts/attest.sh -- bash scripts/gates.sh` `` and `GREEN`, and a
  block with the gates check span and `` not `fresh` ``.
- *allowed-tools*, both commands: whole entries
  `Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)` and
  `Bash(bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh:*)`;
  keep `Bash(bash scripts/attest.sh check:*)`; never `Bash(bash scripts/attest.sh:*)`.

Not constrained: wording, order and placement beyond the above; how the
failure dispatch's brief is worded; complete-story's other bullet (C-3,
"except the two runs GATES makes yours") and lead-po's ladder exception, which
C-3 says no suite pins.

**Passed on arrival, and what earns each.**

| Assertion | Earned by |
|---|---|
| attest: `attest_problems over REPO_ROOT prints nothing` (AC-3 "still check, still no prefix") | DV-2 at GATES, on the real line with C-4's entries on it |
| attest: prefix beside all three is reported, each command (2) | DV-2 at GATES (the same claim on the real line) |
| attest: C-4's two entries beside the check entry are silent, each command (2) | the mutation below, run now |
| dispatch/procedure kept pins (AC-3 boundaries, AC-5 `## Run and report`, rung, check, HARNESS-101 on) | unchanged assertions earned by their own stories; the real-tree assertion that holds them is red |

The mutation makes `check_attest_tool` refuse C-4's gates entry as if it were
the prefix. Both new "silent" cases go red with the line naming the file,
which is what they exist to catch (the three older A-1 cases go red too,
since the prefix is no longer what the guard looks for):

```
=== mutate: .claude/tests/attest.test.sh (1 line(s) changed by s|^TOOL_ANY=.Bash(bash scripts/attest.sh:\*).|TOOL_ANY="Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)"|) ===
  836 - TOOL_ANY='Bash(bash scripts/attest.sh:*)'           # refused (A-1): runs any words
  836 + TOOL_ANY="Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)"           # refused (A-1): runs any words
=== mutate: running bash scripts/selftest.sh attest ===
    FAIL advance-story: the old prefix entry back beside the check entry (A-1)
    FAIL advance-story: the pre-A-1 entry alone is wrong both ways, one line each
    FAIL complete-story: the old prefix entry back beside the check entry (A-1)
    FAIL HARNESS-135 AC-3 advance-story: C-4's two attested-run entries beside the check entry are not the prefix: silent
         expected: 
         actual:   .claude/commands/advance-story.md: permits attest.sh to run any command
    FAIL HARNESS-135 AC-3 complete-story: C-4's two attested-run entries beside the check entry are not the prefix: silent
         expected: 
         actual:   .claude/commands/complete-story.md: permits attest.sh to run any command
attest: 221 passed, 5 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_attest.test.sh.20261203T164329Z.1550.bak) ===
```

`bash scripts/mutate.sh --check` afterwards: `no stranded mutation`.

**Controls.** No metric, so no thresholds: each control is a fixture whose
expected value is an exact line, and every one EXECUTED in RED and passed
(the counts above). These are measured, not claims:

| Control | Expected | Measured in RED |
|---|---|---|
| AC-1 release-154 region / no `run_in_background` / dispatched run block | one line each, `GREEN → GATES does not run the full gate run itself` | pass, pass, pass |
| AC-2 release-154 step 2 / no `run_in_background` | one line each, `the self-test step does not run the self-test itself` | pass, pass |
| AC-3 each command lacking each entry | one `allowed-tools lacks` line naming it | 4 pass |
| AC-3 prefix beside the C-4 entries | `permits attest.sh to run any command` | 2 pass |
| AC-4 release-154 bullet / lead-po | one line each | pass, pass |
| AC-5 release-154 step 1 | one line, `GATES → REVIEW step 1 does not start the self-test before the review` | pass |
| AC-6 step 2 with AC-2 met and no stop rule | one line, `does not say when a running self-test is stopped` | pass |

What is not yet observed: that GREEN's real prose is silent under them, and
DV-1's two-line claim on the real file. Both are GREEN's and GATES'.

**Callers (C-5), re-checked against this tree.** `grep -l` of
`.claude/tests/` for the three file names gives attest, boundaries, dispatch,
gate-reminder, lib, phase, plan, policy, procedure, refresh, reporting,
run-queue, security-audit, selftest-needed, shipped-docs, story. C-5's list
holds. The ones not in it touch no rewritten sentence: `boundaries.test.sh`
reads advance-story's PLANNED → RED branch anchor; `gate-reminder`, `lib`,
`refresh`, `security-audit`, `shipped-docs` write their own fixture copies;
`plan.test.sh` names the file only in a comment. Superseded and rewritten,
all in `dispatch.test.sh`: `GG_NEEDLES`/`L_GG`, `SELFTEST_NEEDLES`/`L_SELFTEST`
(`alone` and `verdict` dropped), `BULLET_NEEDLES`/`L_BULLET`,
`LONG_NEEDLES`/`L_LONG`/`L_LONG_CHANGED`, the old fixtures and the two
old-tree describes, as C-5 says. `L_NOCHANGED`, `L_RUNG`, `L_CHECK`, AC-3 and
AC-5 are kept unchanged. The describes keep their HARNESS-085 names, each
with a comment naming this story.

**Floors (C-8), both copies:** dispatch 248 to 277, procedure 183 to 193,
attest 222 to 226, with a dated paragraph in `floors.conf`. Net counts, not
call sites. dispatch's removed assertions (the per-needle loops and the
`L_LONG_CHANGED` cases) are named there; the floor still goes up. All
assertions are unconditional, so these are also the green counts.

**Contract amended in place:** C-6 S-1 gains a fifth row,
`GREEN → GATES runs the full gate run before it checks GREEN's record`.
AC-1 states the order and nothing could fail on "the record check, then the
run". The reason is under the table. No criterion changed.

**Deferred verifications: declined.** DV-1 to DV-4 are owned by GATES and I
cannot run them. DV-1 and DV-2 mutate the real prose that GREEN has not
written yet. DV-3 and DV-4 observe the runtime. None was performed.

**For GREEN.**
- `fail` is case-sensitive. A failure block written "Failed gates go to a
  `feature-developer`" fires S-1's third row. Use "fails" or "failure".
- `exit status` and `last line` must be gone from the WHOLE region to the
  `**GATES → REVIEW.**` line, the BLOCKED paragraph included. Today they
  appear only in the dispatch paragraph C-1 removes.
- Keep `run_in_background` out of step 1, as C-2 says. S-3 does not need it,
  and DV-1 counts on step 1 not firing.
- Run dispatch, procedure, attest, run-queue and selftest-needed after the
  edit. The last two hold kept pins on the same paragraphs.

### Addendum, return R-1 (AC-6 amended by AM-1 and AM-2), 2026-12-03

Only `dispatch.test.sh` changed (and the dispatch floor, 277 -> 309, both
copies). Command: `bash scripts/selftest.sh dispatch`. Red now: `dispatch:
308 passed, 1 failed`, the real-tree guard, with exactly these three lines
(verbatim output in `## Regressions`, R-1):

    .claude/commands/advance-story.md: the self-test step still stops a running self-test for a fix
    .claude/commands/advance-story.md: GATES → REVIEW step 1 still says a fix stops the running self-test
    .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits

GREEN rewrites three passages of release 155 and nothing else (Contract
C-2 step 1, C-2 step 2's fix rule, C-3's bullet clause, all amended in place):

- **advance-story, GATES → REVIEW step 1.** Remove the closing span
  `A fix the review routes while the self-test runs stops that run first; step 2 says how.`
  Keep a pointer to step 2 if you like, but no `stops that run first`.
- **advance-story, step 2.** Remove the stop paragraph, from
  `If step 1's review routes a fix while this run is going` to
  `GATES forbids only stopping a queued run to requeue it.`, and remove
  `not a fix` from "Until it exits, nothing that runs tests or writes runs in
  this worktree: not `gates.sh`, not a second self-test, not a fix." Add the
  fix rule, holding each of these spans as written (wrapping is fine, the
  guard flattens; keep `refused, not queued` on one line for readability):
  `is not stopped`, `dispatched at once`, `not read`, `` `void` ``,
  `` `stale` `` (with backticks), `refused, not queued`,
  `this worktree's run lock`, `when the session is told the old run exited`,
  `no retry loop`. Step 2 must hold NONE of `stop the run`, `not a fix`,
  `waits in the machine queue`, and they are matched as written:
  "do not stop the running self-test" holds `stop the run`, and "is not a
  fix" holds `not a fix`. Say "is not stopped" instead. Also in the Contract,
  but not pinned: the fix dispatch's brief says it starts no `gates.sh` or
  `selftest.sh` run while the old run holds the lock, and returns after its
  edits.
- **complete-story, the GATES → REVIEW bullet.** Remove
  `a fix the review routes stops it first, and the fix waits until`
  `` `bash scripts/run-status.sh` shows no run of this tree. `` and say instead
  that a fix is `dispatched at once` and the runs that check it
  `start when the old self-test exits`. No `stops it first`.

The order the guard reports in: S-2 refuses `stop the run`, then `not a fix`,
then `waits in the machine queue`, then requires the nine spans; S-3 and
S-4's new rows come last in their sites, so the release-154 controls and
DV-1 are unchanged. A reason to keep in mind while writing: the reviewer's
brief in step 1 still lets it run `one named suite` (AC-5). With a self-test
holding this worktree's run lock, that run is refused too. AC-5 did not
change and the guard still requires the span, so leave it. It is in the
report to the orchestrator as a question, not a defect to fix in GREEN.

### Addendum, return R-2 (AC-5 amended by AM-3), 2026-12-03

This supersedes the R-1 addendum's last paragraph: AC-5 did change (AM-3),
and the guard now refuses `one named suite`. Only `dispatch.test.sh`
changed (and the dispatch floor, 309 -> 312, both copies). Command:
`bash scripts/selftest.sh dispatch`. Expected red: `dispatch: 311 passed,
1 failed`, the real-tree guard, with exactly this one line:

    .claude/commands/advance-story.md: GATES → REVIEW step 1 still lets the reviewer run one named suite

GREEN changes ONE sentence of `.claude/commands/advance-story.md`, GATES →
REVIEW step 1, the end of the reviewer's brief (Contract C-2 step 1, as
amended on R-2): replace

    and starts no
       `gates.sh` or `selftest.sh` run beyond one named suite.

with a clause saying the reviewer starts no `gates.sh` or `selftest.sh` run
in the worktree and makes any experiment in a copy outside it. Step 1 must
then hold `writes nothing in the worktree` (already there) and
`in a copy outside the worktree`, as written (wrapping is fine, the guard
flattens whitespace), and must hold `one named suite` NOWHERE - matched as
written, so "not even one named suite" is refused too (it says the opposite
of the criterion while holding the span; diff review round 1 named it as no
way round). Nothing else in step 1, step 2 or complete-story changes.
complete-story's bullet holds no `one named suite` today and is not pinned
for it.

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

### R-1 (AC-6 amended by AM-1: the self-test is left to finish)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-03, the AM-1 and AM-2 adjudications (DV-4's finding, upheld on a scratch process tree; the worktree run lock, upheld on four refused runs)

**Which tests, and what was wrong.** `dispatch.test.sh`, site S-2's second
row and its three cases (`st-no-stop-rule`, `st-no-run-status`,
`st-no-stop`). They required step 2 to hold `bash scripts/run-status.sh` and
`stop the run`, the stop rule of the original AC-6. Nothing was wrong with
them against that criterion; the criterion changed. DV-4 measured at GATES
that stopping a background self-test does not stop it on this host, so AM-1
replaced the rule with "leave it running". In R-1's first RED pass the
test-developer then found that AM-1's "the new self-test waits in the
machine queue behind the old one" is false: `scripts/run-lock.sh` refuses a
second run in the same worktree (exit 2) and never waits, so `gates.sh
--fast` and `selftest.sh dispatch` were refused beside DV-4's run. AM-2
corrected the wording.

**How found.** DV-4 (GATES), then a refused run during this return.

**What they assert now.** S-2 refuses, each with its own line and in this
order, `stop the run`, `not a fix` and `waits in the machine queue`, then
requires `is not stopped`, `dispatched at once`, `not read`, `` `void` ``,
`` `stale` ``, `refused, not queued`, `this worktree's run lock`,
`when the session is told the old run exited` and `no retry loop`. S-3 gains
a last row refusing `stops that run first`. S-4 gains a last row refusing
`stops it first` and requiring `dispatched at once` and
`start when the old self-test exits`. Release 155's three stop passages are
copied verbatim (`R155_*`) as controls. Removed 3, added 35, so the dispatch
floor goes 277 -> 309 (`floors.conf`, dated, and `floors.test.sh`). Every
other row's output is unchanged; the release-154 controls still print what
they printed.

**Red, for the right reason** (`bash scripts/attest.sh -- bash
scripts/selftest.sh dispatch`, record `fresh`, `exit: 1`, `last: 1 of 1
harness suite(s) FAILED.`, log
`.claude/state/attest-logs/20261203T192146Z.166115.log`). The one red is the
real-tree guard, and only the three release-155 stop passages fire; every
fixture case and control passes:

```
    FAIL dispatch_problems over the real tree prints nothing: GREEN → GATES runs `bash scripts/attest.sh -- bash scripts/gates.sh` itself with ...
         expected: 
         actual:   .claude/commands/advance-story.md: the self-test step still stops a running self-test for a fix
         .claude/commands/advance-story.md: GATES → REVIEW step 1 still says a fix stops the running self-test
         .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits
dispatch: 308 passed, 1 failed
FAIL dispatch  did 308 units of work, below the floor of 309 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
```

**What earns the assertions that pass on arrival.** The fixture cases and
controls run green on their first execution, so each group was mutated
once through `scripts/mutate.sh` and watched go red; every restore verified.
Absolute paths are stripped to the repository root.

M-1, `not a fix` against a REAL line. With release 155's `stop the run`
taken out of the real step 2, the guard's next refusal fires on the real
"not a fix":

```
=== mutate: .claude/commands/advance-story.md (1 line(s) changed by s/stop the run (the session/halt the run (the session/) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
    FAIL dispatch_problems over the real tree prints nothing: ...
         actual:   .claude/commands/advance-story.md: the self-test step still says no fix runs beside a running self-test
         .claude/commands/advance-story.md: GATES → REVIEW step 1 still says a fix stops the running self-test
         .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits
dispatch: 308 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_commands_advance-story.md.20261203T192300Z.167806.bak) ===
```

M-2, the `waits in the machine queue` refusal (its control and wrapped case):

```
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/^S2_QUEUE='waits in the machine queue'/S2_QUEUE='waits in the queue'/) ===
    FAIL control (AC-6 as amended by AM-2): a step that satisfies AC-2 and says the new self-test `waits in the machine queue` (AM-1's wording) gives exactly one line
         expected: .claude/commands/advance-story.md: the self-test step says a second run in this worktree waits in the machine queue
         actual:   
    FAIL `waits in the machine queue` wrapped across a line break is the same span: one line
         expected: .claude/commands/advance-story.md: the self-test step says a second run in this worktree waits in the machine queue
         actual:   
dispatch: 306 passed, 3 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_dispatch.test.sh.20261203T192400Z.169537.bak) ===
```

M-3, S-4's `stops it first` refusal:

```
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/^S4_FIX_NOT='stops it first'/S4_FIX_NOT='stops it at once'/) ===
    FAIL `stops it first` beside the amended clause is still refused: one line
         expected: .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits
         actual:   
    FAIL `stops it first` wrapped across a line break is the same span: one line
         expected: .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits
         actual:   
dispatch: 306 passed, 3 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_dispatch.test.sh.20261203T192458Z.171774.bak) ===
```

M-4, S-3's `stops that run first` refusal (its control, the wrapped case and
the release-155 tree, plus the real-tree line it removes):

```
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/^S3_STOPS='stops that run first'/S3_STOPS='stops the run first'/) ===
         actual:   .claude/commands/advance-story.md: the self-test step still stops a running self-test for a fix
         .claude/commands/complete-story.md: its GATES → REVIEW bullet does not say a fix is dispatched at once and checked when the old self-test exits
    FAIL control (AM-1): step 1 still holding release 155's `stops that run first` gives exactly one line
         expected: .claude/commands/advance-story.md: GATES → REVIEW step 1 still says a fix stops the running self-test
         actual:   
    FAIL `stops that run first` wrapped across a line break is the same span: one line
    FAIL HARNESS-135 AM-1: the release-155 stop rule at step 2, step 1 and complete-story's bullet prints three lines, in order: S-2, S-3, S-4
dispatch: 305 passed, 4 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_dispatch.test.sh.20261203T192629Z.173821.bak) ===
```

M-5, a required span of S-2's fix rule (`no retry loop` dropped from the
list; its near-miss case goes silent):

```
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/ 'no retry loop')$/)/) ===
    FAIL "a retry loop" in place of `no retry loop` gives exactly one line
         expected: .claude/commands/advance-story.md: the self-test step does not say a running self-test is left to finish
         actual:   
dispatch: 306 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_dispatch.test.sh.20261203T192717Z.175724.bak) ===
```

`bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation;
nothing of a previous run is in the tree.` The `stop the run` refusal is
earned by the real-tree red above, where it is the line that fires.

**Floors:** `bash scripts/attest.sh -- bash scripts/selftest.sh floors`,
`fresh`, `exit: 0`, `last: 1 harness suite(s) passed.`, log
`.claude/state/attest-logs/20261203T192812Z.178004.log`. **Fast gates:**
`bash scripts/attest.sh -- bash scripts/gates.sh --fast`, `fresh`,
`exit: 0`, `last: All required gates passed (0 ran, 5 unconfigured, 0
known).`, log `.claude/state/attest-logs/20261203T192832Z.178697.log`. This
repository's gates are unconfigured, so that run judges nothing; the suite
is the evidence.

**GREEN owes:** step 1, step 2 and complete-story's bullet rewritten per AM-1
(and AM-2), as the Handoff addendum spells out. Source otherwise untouched.

### R-2 (AC-5 amended by AM-3: the reviewer runs nothing in the worktree)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-03, diff review round 1, finding 1

**Which test, and what was wrong.** `dispatch.test.sh`, site S-3's brief
row: needle `S3_BRIEF=('writes nothing in the worktree' 'one named suite')`
and its case `s1-no-one-suite` ("a brief without `one named suite` gives
exactly one line"). It required the reviewer's brief in advance-story's
GATES → REVIEW step 1 to allow the reviewer `one named suite` while the
self-test runs. That matched AC-5 as written; the criterion was wrong. A
named suite takes this worktree's run lock like any other run and is
refused with exit 2 while the self-test holds it (`scripts/run-lock.sh`,
AM-2's adjudication), so the permission can never be used, and it
contradicted step 2's "no other `gates.sh` or `selftest.sh` run starts in
this worktree". AM-3 amended AC-5, approved by the user.

**How found.** Diff review round 1, finding 1 (routed AMEND, AC-5).

**What it asserts now.** S-3 refuses `one named suite` with its own line,
`GATES → REVIEW step 1 still lets the reviewer run one named suite`,
checked after `It comes before the self-test because` and before the brief
row; the brief row requires `writes nothing in the worktree` and
`in a copy outside the worktree` (`S3_BRIEF`). The compliant fixture `S1`
was rewritten to the amended brief with both required spans wrapped.
Release 155's brief is copied verbatim (`R155_S1_BRIEF`) as the control.
Cases: removed `s1-no-one-suite`; added `s1-brief-wrapped` (silent),
`s1-no-copy-outside` (`L_S3_BRIEF`), `s1-r155-brief` (`L_S3_SUITE`) and
`s1-suite-wrapped` (`one named\n suite`, negated, beside the amended brief:
`L_S3_SUITE`). Net +3, dispatch floor 309 -> 312 (`floors.conf`, dated,
and `floors.test.sh`). The real-tree guard's name now says the brief makes
any experiment in a copy outside the worktree and no longer holds the span.
Every other case's expected output is unchanged: the release-154 and
HARNESS-094 trees fail S-3's first row first, and the release-155 tree
fixture builds on `S1`, so it still prints S-2, S-3 (`stops that run
first`), S-4.

**Red, for the right reason** (`bash scripts/attest.sh -- bash
scripts/selftest.sh dispatch`, record `fresh`, `exit: 1`, `last: 1 of 1
harness suite(s) FAILED.`, log
`.claude/state/attest-logs/20261203T222031Z.140230.log`, tree
`9218dc918fe9890de03715607c8a42debb73e2b2`). The one red is the real-tree
guard, and only release 155's `one named suite` fires; every fixture case
and control passes:

```
    FAIL dispatch_problems over the real tree prints nothing: GREEN → GATES runs `bash scripts/attest.sh -- bash scripts/gates.sh` itself with ...
         expected: 
         actual:   .claude/commands/advance-story.md: GATES → REVIEW step 1 still lets the reviewer run one named suite
dispatch: 311 passed, 1 failed
FAIL dispatch  did 311 units of work, below the floor of 312 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
```

**What earns the assertions that pass on arrival.** Each group was mutated
once through `scripts/mutate.sh` against `bash scripts/selftest.sh
dispatch` and watched go red; every restore verified. Absolute paths are
stripped to the repository root.

M-6, the required `in a copy outside the worktree` span, dropped from
`S3_BRIEF`. Only its near-miss case goes silent; the real-tree line is
unchanged, because the refusal fires first. That the needle is live is what
makes the silent `s1-brief-wrapped` (both spans wrapped) mean the wrap is
read through. This is narrower than either mutation proposed in the first
R-2 pass. Changing the needle, or `S1`'s wrapped text, turns every silent
`S1`-built case red and does not touch `s1-no-copy-outside`:

```
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/ 'in a copy outside the worktree')$/)/) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
    FAIL dispatch_problems over the real tree prints nothing: ...
         actual:   .claude/commands/advance-story.md: GATES → REVIEW step 1 still lets the reviewer run one named suite
    FAIL a brief without `in a copy outside the worktree` gives exactly one line
         expected: .claude/commands/advance-story.md: GATES → REVIEW step 1 does not tell the reviewer a self-test may be running
         actual:   
dispatch: 310 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_dispatch.test.sh.20261203T222224Z.142001.bak) ===
```

M-7, the `one named suite` refusal (its control, the wrapped and negated
case, and the real-tree line, which falls through to the brief row):

```
=== mutate: .claude/tests/dispatch.test.sh (1 line(s) changed by s/^S3_SUITE='one named suite'/S3_SUITE='one named suites'/) ===
=== mutate: running bash scripts/selftest.sh dispatch ===
    FAIL dispatch_problems over the real tree prints nothing: ...
         actual:   .claude/commands/advance-story.md: GATES → REVIEW step 1 does not tell the reviewer a self-test may be running
    FAIL control (AM-3): release 155's brief, which lets the reviewer run `one named suite` and has no copy clause, gives exactly one line, the refusal
         expected: .claude/commands/advance-story.md: GATES → REVIEW step 1 still lets the reviewer run one named suite
         actual:   .claude/commands/advance-story.md: GATES → REVIEW step 1 does not tell the reviewer a self-test may be running
    FAIL `one named suite` wrapped across a line break, beside the amended brief and even negated, is still refused: one line
         expected: .claude/commands/advance-story.md: GATES → REVIEW step 1 still lets the reviewer run one named suite
         actual:   
dispatch: 309 passed, 3 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_tests_dispatch.test.sh.20261203T222401Z.143967.bak) ===
```

The real-tree refusal is earned by the attested red above, where it is the
line that fires on the real release-155 sentence.

`bash scripts/mutate.sh --check` afterwards:

    mutate: no stranded mutation; nothing of a previous run is in the tree.

**Floors:** `bash scripts/attest.sh -- bash scripts/selftest.sh floors`,
`fresh`, `exit: 0`, `last: 1 harness suite(s) passed.`, log
`.claude/state/attest-logs/20261203T222541Z.605.log`. **Fast gates:**
`bash scripts/attest.sh -- bash scripts/gates.sh --fast`, `fresh`,
`exit: 0`, `last: All required gates passed (0 ran, 5 unconfigured, 0
known).`, log `.claude/state/attest-logs/20261203T222559Z.1222.log`. This
repository's gates are unconfigured, so that run judges nothing; the suite
is the evidence. All four records are on tree
`9218dc918fe9890de03715607c8a42debb73e2b2`.

**GREEN owes:** the one sentence of step 1's brief, as the Handoff addendum
for R-2 spells out. Source otherwise untouched.

## Diff review

### Round 1 (2026-12-03)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. It changed no file, started no run in the worktree and made no scratch directory. It ran beside the `--changed` self-test, as step 1 now says (the first time this story followed its own procedure).

Scope: `git diff 196bacf HEAD` (head c0148cb) and the code it touches. Load assumed: one orchestrating session per worktree, one self-test of about 46 minutes (C-7), Windows / Git Bash.

What this change does: the orchestrator runs the full gates (GREEN → GATES step 5) and the `--changed` self-test (GATES → REVIEW step 2) itself, in the background through `attest.sh`, and checks the record itself. The self-test starts before the diff review. A `feature-developer` is dispatched only for a failure. After AM-1 and AM-2, a fix routed while the self-test runs leaves that run alone, and the runs that check the fix start when it exits.

Read: `advance-story.md` 186-445, all of `complete-story.md`, the diffs of `lead-po.md`, `VERSION`, `floors.conf`, `floors.test.sh`, `attest.test.sh`; `dispatch.test.sh` needle definitions (78-151); `run-lock.sh` 150-205; `selftest.sh` 610-640; `advance-story.md` 500-525 (return to RED); `feature-developer.md` "Run and report"; `test-developer.md` steps 4 and 7.

What was checked, with no finding: the old self-test passing after a fix is handled (its record is not read; see finding 4); a `GATES` fix dispatch running a suite is forbidden by the brief and refused by the lock; the old run exiting while the fix dispatch is still out cannot start gates on a moving tree, because the orchestrator is blocked in the dispatch.

**Must fix:**

1. **The reviewer's brief permits a run the lock refuses** (`.claude/commands/advance-story.md:315-319`; needle `S3_BRIEF` at `.claude/tests/dispatch.test.sh:130`; AC-5)
   - **What this is:** step 1's sentence telling the diff reviewer it writes nothing and starts no `gates.sh` or `selftest.sh` run "beyond one named suite".
   - **Problem:** a single named suite takes this worktree's run lock like any other run (`scripts/selftest.sh:629` calls `run_lock_acquire`; `scripts/run-lock.sh:180-189` exits 2 when a live run holds it). AM-2's adjudication saw `bash scripts/selftest.sh floors` refused. The sentence also contradicts step 2 (lines 363-365): "no other `gates.sh` or `selftest.sh` run starts in this worktree". This round's own brief had to depart from the text.
   - **Fix:** AC-5 is what is wrong: it requires `one named suite` as a permission. Amend AC-5 so the reviewer starts no `gates.sh` or `selftest.sh` run in the worktree at all and makes any experiment in a copy outside it; then the `S3_BRIEF` needle in `.claude/tests/dispatch.test.sh`, the sentence in `.claude/commands/advance-story.md` step 1, and Contract C-2 and C-6 (S-3) follow. Rewording to "not even one named suite" keeps the needle green but says the opposite of the criterion, so it is not a way round the amendment.
   - **If we skip it:** every reviewer is told it may do something that fails; at worst it reads the refusal as a suite failure, or runs the suite file directly to get past the lock.
   - **Route:** AMEND

2. **A fix routed `RED` has no way through step 2** (`.claude/commands/advance-story.md:390-403`, against `:509-520` and `.claude/agents/test-developer.md:41-56`)
   - **What this is:** step 2's rule for a fix routed while the self-test runs: dispatch at once, the dispatch starts no `gates.sh` or `selftest.sh` run and returns after its edits, then the orchestrator starts `bash scripts/gates.sh` when the old run exits.
   - **Problem:** that fits a `GATES` fix only. A `RED` return owes a `mutate.sh -- selftest.sh <suite>` probe with its red in `## Regressions`, the attested test run and `gates.sh --fast`, all refused by the lock. A subagent is never told the old run exited (C-2). The orchestrator's one instruction is then "start `bash scripts/gates.sh`", on a story at RED with an unearned test. R-1 of this story met exactly this.
   - **Fix:** two or three sentences in step 2 of `.claude/commands/advance-story.md`: for a `RED` route the test-developer makes its edits and returns; when the session is told the old run exited, the orchestrator dispatches the test-developer again for the runs the return owes (the red, the probe, `--fast`); `bash scripts/gates.sh` comes only after GREEN. All AC-6 spans stay; no needle changes.
   - **If we skip it:** the first `RED` finding beside a running self-test leaves the orchestrator to improvise: no pasted red, and `check-boundaries.sh` refuses the PR, or the test-developer works around the refusal.
   - **Route:** GATES

**Should fix:**

3. **A session that did not start the run is never told it exited** (`.claude/commands/advance-story.md:223`, `:366-367`, `:401-403`; `.claude/agents/lead-po.md:171`)
   - **What this is:** every wait ends on "the session is told when the run exits", with "do not poll" and "no retry loop".
   - **Problem:** only the session that started a background command is told. DV-4 showed the run outlives its session's stop, so it outlives a closed, crashed or restarted session too. A new `/advance-story` at GATES is then refused with exit 2 and has no next move.
   - **Fix:** one sentence in step 2 of `.claude/commands/advance-story.md`, pointed at from step 5: "told" covers only a run this session started; when a start is refused by the lock, or the session resumes with a run in flight, ask `bash scripts/run-status.sh` once, tell the user `running since <time>`, and stop; `idle` on a later ask is the exit, and the record is checked as usual. One ask is not a loop, so `no retry loop` stands.
   - **If we skip it:** a resumed session waits for a notice that cannot come, or reads the lock refusal as a failed self-test.
   - **Route:** GATES

**Nice to have:**

4. **"never `fresh`" is not true of a docs-only fix** (`.claude/commands/advance-story.md:392-395`)
   - **What this is:** the reason for not reading the old run's record.
   - **Problem:** the work hash leaves `docs/` out (AM-1's adjudication notes it), so a docs-only fix leaves the old record `fresh` and valid; the text discards it and costs about 46 more minutes.
   - **Fix:** in `.claude/commands/advance-story.md`, "never `fresh`" becomes "`fresh` only if the fix moved no gated path, and then the record stands". The `void` and `stale` needles stay.
   - **If we skip it:** one wasted self-test in a rare case.
   - **Route:** GATES

Not checked: DV-3 (whether this session is told of the exit, without a permission prompt) was still in flight, and the wait rule rests on it. The roughly 1,500 changed fixture lines were not read case by case. No suite was run, because the lock was held.

Verdict: fix 1 and 2 first.

Route labels checked by the orchestrator: `.claude/commands/advance-story.md`, `.claude/agents/lead-po.md` and `.claude/tests/dispatch.test.sh` classify `harness`; finding 1's `AMEND` names AC-5; every label can be followed.

### Round 2 (2026-12-03)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. It changed no file, started no run in the worktree and made no scratch directory. It ran beside the second `--changed` self-test.

Scope: `git diff c0148cb HEAD` (9839501, 2aff52c, a31cec4) and the code it touches. Load assumed: one orchestrating session per worktree, one self-test of 46 to 82 minutes, Windows / Git Bash.

What this change does: it answers round 1. Step 1's reviewer brief no longer allows "one named suite" and sends any experiment to a copy outside the worktree (AC-5 amended by AM-3, tests in R-2). Step 2 gains how a fix routed `RED` gets its runs, what a session does about a run it did not start, and that a docs-only fix leaves the old record standing.

Read: the whole diff outside the story; `advance-story.md` 186-262 and 300-450; `complete-story.md` 30-75; the story's AC-5, AC-6, AM-1 to AM-3, Contract, R-2, round 1 and DV-3; `work_gated_stdin` and `work_tree_hash` in `.claude/hooks/lib.sh` (1745-1804); `scripts/run-status.sh` output lines; the region cuts in `dispatch.test.sh` and `attest.test.sh`.

**Round 1's findings:** 1 resolved (step 1's new brief; `S3_SUITE` refuses the old span before `S3_BRIEF` is required; AC-5, AM-3, R-2, Contract C-2 and C-6 agree; no `one named suite` left in any command, agent or skill file; both floor copies 312; dispatch record `fresh`, `exit: 0`). 2 resolved (a `RED` fix gets two dispatches). 3 resolved (`run-status.sh` prints `started <time>` and `idle`, so the one-ask rule can be followed). 4 resolved in substance, one loose end (finding 1 below).

**The GREEN developer's three doubts:** 1, a standing record against "start over with a new self-test": yes, they disagree for the docs-only case (finding 1). 2, "gated path" undefined: fair; `gated_stdin` leaves harness markdown out while `work_gated_stdin`, the one the record uses, keeps it; small harm, because `attest.sh check` gives the answer whatever the reader thinks the term means (folded into finding 1). 3, the RED sentence not repeating the refusal: not a finding; it says the fix "goes the same way" and returns "with no runs", and the refusal is stated two sentences earlier.

Checked with no finding: step 5's new sentence names "GATES → REVIEW step 2" in plain text and every region cut is anchored on the bold `**GATES → REVIEW.**` line, so the GREEN → GATES region is not cut short; step 2 holds none of `stop the run`, `not a fix`, `waits in the machine queue` or `GATES row`, and still holds `not read`, `` `void` `` and `` `stale` ``; the four new fixture cases each differ from the compliant text in the one span they name.

**Nice to have:**

1. **A docs-only fix is told both that the record stands and to start over** (`.claude/commands/advance-story.md:396-409`)
   - **What this is:** step 2's rule for a fix routed while the self-test runs, after round 1's finding 4.
   - **Problem:** for a fix that touches only `docs/`, the old run exits `fresh` with `exit: 0` and the text says "the record stands", but the next sentences, with no "otherwise", still say to start `bash scripts/gates.sh` and "start over with a new self-test". The rule also turns on "gated path", which step 2 does not define and the library uses in two senses.
   - **Fix:** in `.claude/commands/advance-story.md` step 2, let the check decide: when the old run exits, ask `bash scripts/attest.sh check`; `fresh` with `exit: 0` means the fix moved nothing the record covers (a fix to `docs/` alone), the record stands and no new run starts; "Otherwise" start `bash scripts/gates.sh` and the new self-test as now. Every AC-6 span stays; no needle changes.
   - **If we skip it:** one wasted self-test in a rare case, the same cost as before round 1; no wrong verdict, because a `void` or `stale` record is never read as a pass.
   - **Route:** GATES

Not checked: the `--changed` self-test was still running, so no result for the other suites that read these files; step 2's requirement of a fresh record with `exit: 0` covers that. The new step-2 sentences from findings 2 to 4 are pinned by no suite, as round 1 accepted.

Verdict: Ship.

Route labels checked by the orchestrator: `.claude/commands/advance-story.md` classifies `harness`; the label can be followed.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-03T22:39:07Z
    commit: 2aff52c
    tree:   3b88c85ba422427fd6d6d324cde98216abe43306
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


**RED verified (2026-12-03, orchestrator).** `attest.sh check` answers
`fresh` for all five runs, so none was re-run: `selftest.sh dispatch` exit 1
(276/1: the one real-tree assertion, its five site lines S-1 to S-5),
`selftest.sh procedure` exit 1 (192/1: the four `allowed-tools lacks` lines),
`selftest.sh attest` exit 0 (226/0, as planned), `selftest.sh floors` exit 0,
`gates.sh --fast` exit 0. Each failing suite also reports itself below its new
floor, the floor being the green count. Read from the logs the records name;
the failures are the ones the criteria name. `mutate.sh --check` clean.

**GREEN verified (2026-12-03, orchestrator).** `attest.sh check` answers
`fresh`, exit 0, for `selftest.sh` dispatch (277/0), procedure (193/0),
attest (226/0), selftest-needed (1171/0) and run-queue (934/0, run because the
queue paragraph its needles read was rewritten), for `gates.sh --fast` and for
the full `gates.sh` (GREEN's closing run, D-3). The stamp's `TREE=` equals
`## Gate results` `tree:` (4e2b3fed1ff8694848db3624a4292865237a46b8),
`result: pass`. None was re-run. Diff read: the three prose sites, the two
`allowed-tools` lines and VERSION 155 only.

- **2026-12-03, the void round-1 self-test's one red suite.** The `--changed` run beside review round 1 (record `void`, not read for a verdict) had 19 of 20 suites green and `run-queue: 932 passed, 2 failed`, both in `HARNESS-121 AC-4 (c)`'s precondition: "with the queue lock a directory, B prints the cannot-use line once" (`expected: 1 yes`, `actual: 0 yes`), and run-status showing a normal holder instead of the unreadable-lock line. This story does not change `run-lock.sh`, `run-status.sh` or `run-queue.test.sh`; the suite was selected only because `advance-story.md` mentions it. Cause not established. Another tree's `gates.sh` held the machine queue at the time. The next self-test runs the suite again; if it repeats there, it goes to the user before REVIEW.

- **2026-12-03, review round 2, nice-to-have 1 not made.** The user chose "Ship without it": a docs-only fix routed while the self-test runs may cost one unneeded self-test, never a wrong verdict. Left for a later story.

- **2026-12-04, the round-2 `--changed` self-test: 19 of 20, `run-queue` red again on the same setup step.** Record `fresh`, `exit: 1`, `last: 1 of 20 harness suite(s) FAILED.`, log `.claude/state/attest-logs/20261203T223930Z.959.log`; the one failure, `run-queue: 933 passed, 1 failed`:

      FAIL HARNESS-120 C-1 R-1: precondition: with the queue lock a directory, B prints the cannot-use line once and starts its work
           expected: 1 yes
           actual:   0 yes

  Round 1's void run failed the same setup (`rm -f "$QL"; mkdir "$QL"`, then wait for B's cannot-use line) in HARNESS-121 AC-4 (c), and there `run-status` showed B holding the queue normally. Cause not established; it is consistent with B taking the queue lock between the `rm` and the `mkdir`. This story changes no script and not `run-queue.test.sh`. Run alone on the same tree it passes: `bash scripts/attest.sh -- bash scripts/selftest.sh run-queue`, record `fresh`, `exit: 0`, `run-queue: 934 passed, 0 failed`, log `.claude/state/attest-logs/20261204T001125Z.150952.log`.

- **2026-12-04, PO decision: REVIEW without a passing local `--changed` record.** The user chose "Open the PR": the one red is the intermittent `run-queue` setup step above, which passes alone on this tree; CI's full self-test on the PR is the verdict. The race goes to HARNESS-138 with the other `run-queue` follow-ups.

- **2026-12-04, merged.** PR 226 merged as 8d13354. CI on 8049b74: boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47236724859 (success), gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47236724871 (success, the full self-test included). The local `run-queue` red did not appear in CI.
