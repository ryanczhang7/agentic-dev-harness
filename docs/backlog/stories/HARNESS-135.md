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
touches: [.claude/commands/advance-story.md, .claude/commands/complete-story.md, .claude/agents/lead-po.md, .claude/tests/dispatch.test.sh, .claude/tests/procedure.test.sh, .claude/tests/attest.test.sh, .claude/tests/floors.conf, .claude/tests/selftest.test.sh, .claude/harness/VERSION]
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

**Today.** Two steps of a story dispatch a `feature-developer` on the GATES
row whose whole job is one command: `bash scripts/attest.sh -- bash
scripts/gates.sh` at GREEN → GATES, and `bash scripts/attest.sh --
SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` at GATES → REVIEW step 2.
The dispatch runs it, waits, and returns four fields; the orchestrator then
runs `attest.sh check` and reads the log itself. At GATES → REVIEW the diff
review (step 1) finishes before the self-test (step 2) starts.

**After.** The orchestrator runs each of those two commands itself, through
`attest.sh`, with the Bash tool's `run_in_background`, and checks the record
when the run exits. A failure still goes to a `feature-developer` dispatch,
as now. At GATES → REVIEW it starts the self-test first and dispatches the
diff review while it runs.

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
tokens in all since 2026-11-01. The audit's "about 0.4 M each" was not
reproduced; these are the sums of each turn's input, cache-write, cache-read
and output tokens.

**CY-7 has a cost the audit did not state.** A diff review that asks for a
fix makes a self-test that ran beside it worthless: the tree it tested is
about to change. Of the 23 stories HARNESS-101 to 123 that carry a
`## Diff review`, 9 mention a second round. The median self-test wall time in
the 30 dispatches above was 46 minutes. So the reorder only pays if a
self-test made worthless is stopped, not waited for, and AC-6 says so. This
is put to the user as an open question before RED.

**No verdict is lost.** Each run is still made through `attest.sh` on the
tree that reaches REVIEW, and `attest.sh check` is still what the orchestrator
requires: `fresh`, `exit: 0`. A reviewer or a fix that changes the tree while
the self-test runs makes that record `void` or `stale`, and it runs again.
`## Gate results` is still written by `gates.sh`. `check-boundaries.sh` is
unchanged.

**Sizing.** Two findings, one behaviour each, in the same two numbered steps
of one file; splitting them would have two stories rewrite the same
paragraph. If the user decides against CY-7, AC-5 and AC-6 are removed at
PLANNED and nothing else moves.

**The gate that fails if this story breaks:** every gate in this repository's
`project.conf` is unconfigured. The artifact is judged by
`bash scripts/selftest.sh dispatch procedure attest`, which CI runs with
every other suite on the PR.

## Acceptance criteria

- **AC-1** — Given `.claude/commands/advance-story.md`, when its
  `**GREEN → GATES.**` region is read, then the sentence that runs the full
  gates (reached only when HARNESS-134's record check is not `fresh` with
  `exit: 0`) tells the orchestrator to run
  `` `bash scripts/attest.sh -- bash scripts/gates.sh` `` itself, names
  `run_in_background`, and names
  `` `bash scripts/attest.sh check -- bash scripts/gates.sh` `` after it; the
  only sentence of the region that dispatches a `feature-developer` is one
  about a required gate that failed. *Controls, one line each:* the region as
  HARNESS-134 leaves it (the run is dispatched); a region that runs it with
  no `run_in_background`.
- **AC-2** — Given the same file's GATES → REVIEW numbered steps, when the
  step holding `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` is
  read, then it tells the orchestrator to run
  `` `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``
  itself, names `run_in_background` and `detached`, names the check
  `` `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``,
  and dispatches a `feature-developer` only in a sentence about a failure. It
  still carries every word `procedure.test.sh` pins (Contract C-5) and is
  still step 2. *Control:* today's step is reported with exactly one line.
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
  then complete-story's GATES → REVIEW bullet and lead-po's long-run
  paragraph in `## Orchestrating` each say the orchestrator runs the full
  gates and the `--changed` self-test itself through `attest.sh` with
  `run_in_background`, name the `--changed` check, and keep a
  `feature-developer` only for a failure; lead-po's sentence
  `are not yours to wait on` is gone. *Control:* each file as it is today is
  reported with exactly one line.
- **AC-5** — Given advance-story's GATES → REVIEW steps, when step 1 (the
  `diff-review` step) is read, then it says the self-test of step 2 is
  started before the review is dispatched when `selftest-needed` answers
  `run`; it does not contain the span
  `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``, so the review
  is still step 1 and the self-test still step 2; the sentence `It comes
  before the self-test because` is gone; and the reviewer's brief says it
  `writes nothing in the worktree` and starts no `gates.sh` or `selftest.sh`
  run beyond one named suite. complete-story's bullet says the same and still
  names `diff-review` before the self-test command. *Control:* today's step 1
  is reported with exactly one line.
- **AC-6** — Given the same steps, when step 2 is read, then it says the
  story goes on to step 3 only with both `Verdict: Ship.` and a `fresh`
  record with `exit: 0`; and that when the review routes a fix, the running
  self-test is stopped, `bash scripts/run-status.sh` is asked until it shows
  no run of this tree, and only then is the fix dispatched, after which
  `bash scripts/gates.sh` runs again and the steps start over. *Control:* a
  step 2 without the stop rule is reported with exactly one line.

Every criterion is structural: the sites are prose, nothing executes them,
and the suites pin that the instruction is where the orchestrator reads it.
DV-2 and DV-3 are the two observations of the mechanism itself.

## Contract

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/agents/lead-po.md`, `.claude/tests/dispatch.test.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/selftest.test.sh`, `.claude/harness/VERSION`

**C-1. GREEN → GATES, the run (builds on HARNESS-134's step 5).** When
`bash scripts/attest.sh check -- bash scripts/gates.sh` is not `fresh` with
`exit: 0`:

- Run `bash scripts/attest.sh -- bash scripts/gates.sh` yourself with the
  Bash tool's `run_in_background`. Run nothing else in the worktree while it
  runs; `bash scripts/run-status.sh` only reads and is the one exception. The
  session is told when the command exits; do not poll for it.
- Then `bash scripts/attest.sh check -- bash scripts/gates.sh`: require
  `fresh`, read `exit:` (0 passed, 1 failed or not recorded, 3 BLOCKED) and
  the verdict line in the log. The sentence about `last:` being the
  check-boundaries tip stays.
- `exit: 1` with `N required gate(s) failed.`: dispatch a `feature-developer`
  on the GATES row with the log path and the failing gate. It fixes under its
  GATES rules and runs `bash scripts/attest.sh -- bash scripts/gates.sh`
  again, as its `## Run and report` says; check its record the same way and
  record the model it resolved to. A failure that means a test is wrong is
  the return to RED, unchanged.
- The queue paragraph stays, addressed to the orchestrator: a run may be
  `run-queue: queued:`; say `queued behind <tree> since <time>`; never stop a
  queued run to requeue it, never start a second beside it.
- `BLOCKED` and its four steps, the stamp paragraph and "`gates.sh` writes
  its own summary" are unchanged.
- The paragraph beginning "The brief, here and for the self-test" becomes the
  brief of the failure dispatch only.

**C-2. GATES → REVIEW, steps 1 and 2.** The numbers do not change; what
happens first does.

*Step 1.* Opens: before dispatching the review, do step 2 as far as starting
its run (ask `selftest-needed`; on `run`, start the self-test in the
background). It names step 2 by number and never by the command span, so
`procedure.test.sh`'s `first_step` still finds the self-test command first in
step 2. Then the review dispatch as today, with two sentences added to its
brief: a self-test may be running in this worktree, so write nothing in it,
not a scratch file (an untracked file moves the work hash and voids that
run's record); and start no `gates.sh` or `selftest.sh` run beyond one named
suite. Everything from "Paste that report" to "Go on only once the report's
last line is `Verdict: Ship.`" is unchanged. The closing sentence "It comes
before the self-test because a fix changes the tree, and a fix found after
the self-test wastes that run." is replaced by the stop rule's pointer to
step 2.

*Step 2.* `selftest-needed.sh` and the `skip` line, unchanged. On `run`: run
`bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
yourself with `run_in_background`, detached, so a tool timeout cannot kill
it; `gates.sh`, a second self-test and anything that writes do not run in the
worktree until it exits; the diff review of step 1 may. When it exits, check
with `bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`,
requiring `fresh` and `exit: 0`. The expectation paragraph (durations, host
load, orphans), the `## Notes` paste, and the three full-run cases (a), (b),
(c) are unchanged, with "dispatched, attested and checked the same way"
reading "run, attested and checked the same way". The stop rule: if step 1's
review routes a fix while this run is going, stop the run (the session's own
tool for stopping a background command), ask `bash scripts/run-status.sh`
until it shows no run of this tree, then follow the route; the gates run
again and these steps start over. A run that is still `queued` is stopped the
same way: it is being abandoned, not requeued. Go on to step 3 only with
`Verdict: Ship.` and a fresh record with `exit: 0`. A self-test failure takes
GATES' own routes, the feature-developer or RED, as today.

**C-3. `complete-story.md` and `lead-po.md`.**

- complete-story, the GATES → REVIEW bullet: "The full gates and the
  self-test each run in a `feature-developer` dispatch on the GATES row that
  returns a verdict you check with" becomes: you run each yourself, through
  `bash scripts/attest.sh --` with `run_in_background`, and check it with
  `bash scripts/attest.sh check`; a failing gate or suite goes to a
  `feature-developer` on the GATES row. The bullet opens by saying the
  self-test is started first and the review runs beside it, and keeps
  `diff-review` named before the self-test command (`procedure.test.sh:424`).
- lead-po, `## Orchestrating`, the paragraph beginning "The two long runs":
  they are yours to start and not to sit on. Each runs through `attest.sh`
  with `run_in_background`; the wait costs nothing while it runs and the same
  whoever waits; check with `attest.sh check`. The verification-ladder bullet
  "you run only `check`, never `attest.sh --` yourself" gains the exception:
  the full gates and the self-test.
- advance-story's PLANNED → RED sentence "directly rather than through
  `attest.sh` (you run only its `check`)" is about RED's and GREEN's short
  re-runs and stays.

**C-4. `allowed-tools`, both commands.** Add, as whole entries:

    Bash(bash scripts/attest.sh -- bash scripts/gates.sh:*)
    Bash(bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh:*)

The second covers the `--changed` run and the full run. Neither is the prefix
entry HARNESS-084 A-1 removed; that one stays refused. No change to
`.claude/settings.json` is needed: `attest.sh check` is permitted the same
way, by the command's frontmatter alone, and has been since HARNESS-084. If a
user's permission mode still prompts for a background run, the two entries
above are what they would add to `permissions.allow` themselves; no agent
edits that file, and this story does not ask for it.

**C-5. Pins, and the ones this story supersedes.** Checked at PLANNED; RED
re-checks against the tree HARNESS-134 leaves and states it in the handoff.

| Suite | Pin | Effect |
|---|---|---|
| `dispatch.test.sh` 62-82, 620-662 (HARNESS-085 AC-1) | `GREEN → GATES` carries `feature-developer`, `GATES row`, both attest spans, `exit status`, `last line`, `duration`, `log`; reason `GREEN → GATES does not dispatch the full gate run` | **Superseded.** New needles: `run_in_background`, both attest spans in order, and `feature-developer` only in a sentence that also says `failed`. New reason `GREEN → GATES does not run the full gate run itself` |
| `dispatch.test.sh` 86-96, 663-699, 877-899 (085 AC-2, 095 AC-4) | the self-test step carries `feature-developer`, `detached`, `alone`, `verdict`, the run and check spans; reason `the self-test step does not dispatch the run` | **Superseded.** New needles: `run_in_background`, `detached`, the run and check spans. `alone` and `verdict` are dropped. New reason `the self-test step does not run the self-test itself` |
| `dispatch.test.sh` 97-99, 734-816, 900-937 (085 AC-4, 095 AC-3) | complete-story's bullet: `feature-developer`, `verdict`, `GATES row`, the `--changed` check; lead-po's long-run paragraph: the `--changed` span, `feature-developer`, `GATES row`, the check | **Superseded** per C-3. `bash scripts/attest.sh check` in `## Orchestrating` and the absence of `every rung is something you run, not` stay pinned |
| `dispatch.test.sh` 700-733 (085 AC-3) | the check-boundaries step names no `feature-developer` and follows the commit step | Unchanged |
| `dispatch.test.sh` 817-851 (085 AC-5) | feature-developer.md `## Run and report` | Unchanged; that file is not edited. It now serves the failure dispatch |
| `dispatch.test.sh` 1461-1819 (HARNESS-101), 2078-2216 (HARNESS-102) | who is dispatched on which row; adjudication | Unchanged: PLANNED, DIFF-REVIEW, REVIEW and ADJUDICATE dispatches are not touched |
| `procedure.test.sh` 340-360 | the self-test command is first named in step 2, before `phase.sh set $1 REVIEW`, before check-boundaries | Kept: C-2 keeps the span out of step 1 |
| `procedure.test.sh` 362-368 | step 2 says `detached`, `Windows`, `## Notes`, `other test runs`, `skip`, `selftest: --changed —` | Kept |
| `procedure.test.sh` 369-383 | `bash scripts/selftest-needed.sh` named in step 2 before the self-test | Kept |
| `procedure.test.sh` 290-311 | step 2's full-run option, its three conditions, `bash scripts/phase.sh set $1 GATES` | Kept |
| `procedure.test.sh` 385-400 | the `diff-review` step is a lower step number than the self-test's and says `## Diff review`, `Must fix`, `bash scripts/gates.sh`, `Verdict: Ship.` | Kept |
| `procedure.test.sh` 406-437 | complete-story's bullet names the `--changed` command, `diff-review` before it, and `selftest-needed.sh` | Kept |
| `procedure.test.sh` 260-275 | `allowed-tools` membership | Extended with C-4's two entries, both commands |
| `attest.test.sh` 936, 1167-1185 (084 A-1) | no entry equal to `Bash(bash scripts/attest.sh:*)`; an entry equal to `Bash(bash scripts/attest.sh check:*)` | Kept; one assertion added that C-4's entries beside them print nothing |
| `run-queue.test.sh` 1616-1621 (HARNESS-120 AC-6 b) | `GREEN → GATES` names `bash scripts/run-status.sh`, the never-stop sentence, `queued behind` | Kept by C-1; that suite is not edited |
| `run-queue.test.sh` 1629-1633 (120 AC-6 d) | `Bash(bash scripts/run-status.sh:*)` exactly once in each command | Kept |

HARNESS-085 and HARNESS-095 are DONE and their files are not edited. Their
describes keep their names with a comment naming this story, as HARNESS-098
did for HARNESS-096.

**C-6. Oracle partition.** All six criteria are mechanical: pin code spans
closed by their backtick, whole `allowed-tools` entries compared after
trimming, and a region or step cut exactly as `dispatch.test.sh` and
`procedure.test.sh` already cut it. Two needles need care, because the word
alone cannot fail: `feature-developer` survives in the failure sentence, so
"does not dispatch the run" must be judged by the sentence the run span is
in, not by the word's absence; and `run_in_background` must be in the same
step or region as the run span.

**C-7. Baseline measurements (2026-11-25; every transcript since 2026-11-01
under the harness and its consuming projects; a run-only dispatch is a
`feature-developer` whose brief names `attest.sh --` with the full gates or
the self-test and "change nothing").**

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

**C-8. Floors.** `dispatch` 205, `procedure` 183, `attest` 179 in
`floors.conf` and in the copy in `selftest.test.sh`. A superseded assertion
that is removed lowers a count: if a floor has to go down, RED says which
assertions went and why, in the handoff, as `floors.conf` requires.

**No existing export changes signature.** Prose and suites only.

## Deferred verifications

**DV-1. The defect put back, on the real file.** With `run_in_background`
replaced by another word in the real `.claude/commands/advance-story.md`,
the dispatch suite's guard over the real tree must print exactly the two
lines `GREEN → GATES does not run the full gate run itself` and `the
self-test step does not run the self-test itself`, and nothing else. This is
the story's central claim and its probe against a real line. RED cannot run
it: in RED the real file still dispatches. **Owner: GATES.**

    bash scripts/mutate.sh .claude/commands/advance-story.md 's/run_in_background/run_in_the_foreground/g' -- bash scripts/selftest.sh dispatch

**DV-2. The mechanism, once: a background attested run announces its own
exit.** This story is the first to follow its own procedure. At GATES →
REVIEW the orchestrator starts
`bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
with `run_in_background` and dispatches the diff review beside it. Paste the
attest record, and one line saying whether the session was told of the exit
without polling and whether the run needed a permission prompt. If the
session loaded the command file before GREEN edited it, the new
`allowed-tools` entries are not in force: say so. The suites cannot check
this: it is the runtime's behaviour, not the file's. **Owner: GATES.**

**DV-3. Stopping a self-test leaves nothing behind.** AC-6's stop rule names
a mechanism nobody has measured on this host. Start the same command in the
background, wait until `bash scripts/run-status.sh` shows it running (not
queued), stop it, and paste: `run-status.sh` showing no run of this tree, and
`bash scripts/attest.sh check -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
not answering `fresh` with `exit: 0`. If the lock or a suite process outlives
the stop, that is a finding for the user and AC-6 goes to `## Amendments`;
do not paper over it. RED cannot run this: it writes tests only.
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
## Out of scope

- `scripts/attest.sh`, `gates.sh`, `selftest.sh`, `run-status.sh`, the run
  queue and the Stop hook: none changes. A gate run in flight is already
  visible to the hook (HARNESS-118).
- `.claude/settings.json`. C-4 says why nothing there is needed, and who
  would change it if it were.
- `.claude/agents/feature-developer.md`. `## Run and report` and "When you
  are dispatched for GATES" stay as they are and serve the failure dispatch.
- `bash scripts/check-boundaries.sh` at step 5: already the orchestrator's
  own run.
- When the full gates run at GATES at all: HARNESS-134.
- The PLANNED, DIFF-REVIEW, REVIEW and ADJUDICATE dispatches, `models.conf`
  and its GATES row, which now describes the failure dispatch.
- RED's and GREEN's developer-run attested commands.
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
- Open questions for the user, to settle before RED:
  1. CY-7: about 9 of 23 recent diff reviews asked for a fix, and each of
     those would make a self-test started beside it worthless. Keep the
     reorder with AC-6's stop rule, or drop AC-5 and AC-6 and keep the
     review first?
  2. The two new `allowed-tools` entries (Contract C-4) pre-approve the two
     attested runs for the orchestrator. Agreed? No `settings.json` change
     is asked for.

