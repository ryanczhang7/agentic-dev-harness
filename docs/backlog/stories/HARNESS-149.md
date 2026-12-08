---
id: HARNESS-149
title: A harness story runs each suite whose floor it changed before the --changed self-test
slug: a-harness-story-runs-each-suite-whose-fl
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-149-a-harness-story-runs-each-suite-whose-fl
depends_on: []      # none. It shares procedure.md, the floors files and VERSION with HARNESS-147, 148 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [scripts/selftest-needed.sh, .claude/harness/procedure.md, .claude/tests/selftest-needed.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the selftest-needed suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 6:
"Harness stories: run the suites whose floor changed before `--changed`"
(evidence CY2-6). The decision is settled and this story implements it. It
adds a run and removes none.

**Today (main at `4986995`, release 165).** A story that adds assertions to
a harness suite raises that suite's line in `.claude/tests/floors.conf`, and
the copy of it in `.claude/tests/floors.test.sh`'s table. The number is read
off one run of the suite, and the tree usually moves again before the story
reaches GATES → REVIEW. Nothing runs that suite against its new floor until
`SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, which waits in the
machine-wide queue and takes minutes to hours on the Windows host. The
audit's case: on 2026-12-05 a `--changed` run that selected all 38 suites
took 192 minutes and failed on one line, `attest did 224 … floor of 226`
(`attest-logs/20261205T003049Z.1846.log`). The audit counts 11 of 19 failed
harness self-tests as failing only on a floor.

**After.** A new mode, `bash scripts/selftest-needed.sh --floors`, names the
suites whose floor line the story's diff changed, plus `floors` (the suite
that checks the copied table) when `floors.conf` is among them. GATES →
REVIEW step 2 asks it on `run`, and runs each named suite on its own,
`bash scripts/selftest.sh <suite>`, before the `--changed` run starts. A
single-suite run enforces that suite's own floor (`selftest.sh`, "assertion
floors") and does not wait in the machine queue (`CLAUDE.md`, "Running
things"). A floor that is wrong is found in that run, and the `--changed`
run is not started on a tree already known to fail it.

**What stays exactly as it is.** The `--changed` run: its selection, its
floors audit, its record and its check. It still runs every suite it
selects, the ones just run included. `--floors` is an early look, and it
takes nothing out of the run that judges.

**It fails closed, and that loses nothing.** When `--floors` cannot make its
comparison it names no suite and says why, and the procedure goes straight
on to the `--changed` run, which is today's behaviour. "When in doubt, run"
belongs to the mode that decides whether the judging run happens at all;
this mode only decides whether an extra, earlier run happens.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh selftest-needed`, and CI runs every suite on the
PR.

## Acceptance criteria

- **AC-1** — Given a checkout whose working tree changes the value of
  `floor | alpha | <n>` in `.claude/tests/floors.conf` against the merge
  base, or adds that line, and `.claude/tests/alpha.test.sh` exists, when
  `bash scripts/selftest-needed.sh --floors` runs, then it exits 0 and
  stdout is the changed suites' names, one per line, sorted, followed by
  nothing else; `floors` is among them exactly when
  `.claude/tests/floors.test.sh` exists. The change counts whether it is
  committed, staged or only in the working tree. *Control:* a suite whose
  line is byte-identical on both sides is not named, and a line whose only
  change is its padding is not named.
- **AC-2** — Given the same checkout with a changed line in
  `.claude/tests/project-floors.conf` for `project-mine`, when `--floors`
  runs, then `project-mine` is named, and `floors` is not named on account
  of that file. A changed line whose `.claude/tests/<suite>.test.sh` does
  not exist names nothing.
- **AC-3** — Given no changed floor line, when `--floors` runs, then stdout
  is empty, the exit status is 1, and stderr carries one line that begins
  `selftest-needed: --floors: no floor changed`. Given a checkout where the
  comparison cannot be made (no base ref resolves, no merge base, or git
  fails), then stdout is empty, the exit status is 1, and stderr carries one
  line that begins `selftest-needed: --floors: cannot compare`, with the
  reason. `--floors` with two or more further arguments, or with an option
  after it, exits 2 with the usage text. *Control:* the run/skip mode and
  `--suites` answer exactly as before on the same checkouts.
- **AC-4** — Given a fixture checkout in which a suite `alpha` executes 3
  assertions and the story's diff changes its floor from 3 to 5, when
  `--floors` runs and then `bash scripts/selftest.sh alpha` runs in that
  checkout, then `--floors` names `alpha`, and the single-suite run exits
  non-zero with the floor line for `alpha` (`FAIL alpha  did 3 units of work, below the floor of 5 in ...`, in
  `selftest.sh`'s own words). This is the 2026-12-05 failure, found by one
  suite instead of by the whole selection. *Control:* with the floor changed
  from 3 to 3 padded differently, `--floors` names nothing; with it changed
  from 2 to 3, `alpha` is named and its run passes.
- **AC-5** — Given `.claude/harness/procedure.md`, when the suite's guard
  reads GATES → REVIEW step 2, then the step tells the orchestrator, on
  `run`, to ask `bash scripts/selftest-needed.sh --floors` and to run each
  suite it names with `bash scripts/selftest.sh <suite>`, one at a time,
  before the `--changed` run starts; that a suite failing there takes GATES'
  own routes and the `--changed` run is not started on that tree; and that
  the `--changed` run still runs afterwards and still selects those suites
  (Contract C-3). The `--floors` code span comes before the step's first
  `--changed` code span that starts a run. *Control:* step 2 as it is on
  `4986995` gives exactly one line,
  `.claude/harness/procedure.md: step 2 does not run the suites whose floor changed before the --changed run`;
  a fixture that names `--floors` only after the attested `--changed`
  command gives exactly one line,
  `.claude/harness/procedure.md: step 2 asks --floors after the --changed run has started`.

## Contract

**Writes:** `scripts/selftest-needed.sh`, `.claude/harness/procedure.md`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The mode.**

    bash scripts/selftest-needed.sh --floors [base-ref]

    stdout  the names of the suites whose floor the diff changed, sorted
            (LC_ALL=C), one per line; nothing otherwise
    exit 0  at least one name
    exit 1  no name: no floor changed, or the comparison cannot be made
            (one line on stderr says which, as AC-3 words it)
    exit 2  usage
    stderr  on exit 0, one line per name saying which file and which
            values selected it (`<suite>: floors.conf 229 -> 231`), in the
            way `--suites` explains its selection

It is a third value of `MODE`, parsed where `--suites` is
(`scripts/selftest-needed.sh`, lines 100 to 103 on `4986995`), and the usage
text gains its line. It reads; it writes nothing and takes no lock.

**C-2. What "changed" means.**

- The two files are `.claude/tests/floors.conf` and
  `.claude/tests/project-floors.conf`.
- The base is the one the other modes use: the first of `origin/main` and
  `main` that resolves, or `[base-ref]`; the comparison is the file at
  `git merge-base <base> HEAD` against the file in the working tree. A file
  absent on either side is an empty file.
- A floor line is read as `selftest.sh`'s `load_floors` reads it: `#`
  comments and blank lines ignored, fields split on `|`, each trimmed, kind
  `floor`; a suite repeated inside one file takes its last line.
- A suite is changed when its value, as trimmed text, differs between the
  two sides, or when it has a line in the working tree and none at the merge
  base. A line removed in the working tree names nothing: there is no suite
  left to run, or the full run's audit reports it. A value that is not a
  number still counts as text: the suite is named, and `selftest.sh` says
  what is wrong with the line.
- A name is printed only when `.claude/tests/<name>.test.sh` exists in the
  working tree (the rule `--suites` applies, amendment A-1 of HARNESS-094).
- `floors` is added when at least one name came from
  `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` exists.
  That suite compares `floors.conf` with its hand-copied table, which is the
  other half of every floor change (`floors.conf`'s own header).

**C-3. `procedure.md`, GATES → REVIEW step 2.** One passage is inserted in
the sentence that begins "On `run`,", before
`` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` ``; nothing is
removed from the step. Wording is RED's to sharpen; the clauses are AC-5's:

    On `run`, first ask `bash scripts/selftest-needed.sh --floors`. For each
    suite it names, run `bash scripts/selftest.sh <suite>` on its own, one
    after another, before the `--changed` run starts: these are the suites
    whose floor line this story changed, and `floors` for the copy of the
    table. A single suite does not wait in the machine queue, and it
    enforces its own floor. A suite that fails there would fail the
    `--changed` run too, much later: take GATES' own routes now (the
    feature-developer, or RED if a test is wrong) and do not start the
    `--changed` run on that tree. Paste each run's last line into
    `## Notes`. When it names none (exit 1), go straight on. The `--changed`
    run still selects and runs these suites; nothing is taken out of it.
    Then `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` — ...

Step 1's opening ("Start step 2's self-test before the review is
dispatched ... on `run` start the run as step 2 says") is not edited: "as
step 2 says" now includes the floor suites, so they run before the
self-test starts and the review is dispatched after that, as today. A
single-suite run takes this worktree's run lock like any `selftest.sh` run,
which is why the suites run one after another and before `--changed`.
`procedure.sh`'s nine marker lines are untouched. Both commands are already
in `allowed-tools` of `advance-story.md` and `complete-story.md`
(`Bash(bash scripts/selftest-needed.sh:*)`, `Bash(bash scripts/selftest.sh:*)`).

**C-4. The guard for AC-5** lives in `.claude/tests/selftest-needed.test.sh`,
which already reads step 2 through `procedure_view` (HARNESS-136 C-6), in
the shape of that suite's existing step guards: one line `<path>: <reason>`,
silent on a compliant tree, a compliant-by-construction fixture and one
regression per reason. The two reasons are AC-5's, byte for byte.

**C-5. Oracle partition.** AC-1 to AC-3 and AC-5 are **mechanical**: pin
stdout, stderr's first words and the exit status exactly. AC-4 is
**settled**: the failure it reproduces is the audit's, and the floor line is
`selftest.sh`'s existing output, read out rather than reworded.

**C-6. Fixtures.** AC-1 to AC-4 need a real git checkout with a merge base;
the suite already builds such fixtures for `--suites` (its `new_fixture`, `put`, `commit_all` and `story_branch`
helpers). AC-4 runs the real `scripts/selftest.sh`, copied into the fixture
with whatever of `.claude/tests/_lib.sh` and `.claude/hooks/lib.sh` it sources. No new dependency.

**C-7. Baselines the story may read out, not re-derive** (audit CY2-6 and
ST2-1): local `--changed` runs since 2026-11-15 took 249 s to 11,601 s; two
runs on 2026-12-05 took 192 and 193 minutes and the first failed only on
`attest did 224 … floor of 226`; 11 of 19 failed harness self-tests failed
only on a floor. On CI the `attest` suite alone takes about 6 s and `gates`
about 30 s (the audit's `suitedur` table); on the loaded Windows host a
single suite is slower by a factor nobody has measured, and this story
records the first such timings (`## Notes`). No criterion depends on these
numbers.

**C-8. This story is its own first user.** It raises `selftest-needed`'s
floor, so at its own GATES → REVIEW `--floors` must name `selftest-needed`
and `floors`. That is DV-2.

## Deferred verifications

**DV-1. The defect put back.** With the comparison in
`scripts/selftest-needed.sh` made blind to a changed value (the two sides
compared as equal), AC-1's assertion **must** fail: `--floors` prints
nothing where the fixture changed `alpha`'s floor. RED cannot run this:
there is no `--floors` mode to mutate in RED. **Owner: GATES.** Run it with
`bash scripts/mutate.sh scripts/selftest-needed.sh '<expression>' -- bash scripts/selftest.sh selftest-needed`,
the expression chosen against the code GREEN wrote. Paste the failing
assertion and the restore line here.

**DV-2. The probe against a real line of the tree.** The mode is a rule over
the real `floors.conf`, so it is probed there and not only on fixtures
(`rules.md`, non-negotiables). With the real line `floor | attest | <n>`
changed to another number, `bash scripts/selftest-needed.sh --floors` run in
this repository **must** print `attest` and `floors` (beside whatever this
story's own diff already names). RED cannot run this: the mode does not
exist. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/tests/floors.conf 's/^\(floor | attest  *| \)[0-9][0-9]*$/\19999/' -- bash scripts/selftest-needed.sh --floors ``

Paste the output, the same command's output without the mutation, and the
restore line here.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the central claim's
"defect put back"; DV-2 is the real-tree probe the law owes a rule over the
tree. AC-4's second half runs existing `selftest.sh` behaviour, the
single-suite floor check, which HARNESS-020 and the selftest suite already
earn; it is asserted here inside a fixture that is red in RED for want of
`--floors`, so it owes no mutation of its own.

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

Planned by `bash scripts/plan.sh write HARNESS-149` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-147 to 152 from the runtime audit, round 2 ("no-risk" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
## Out of scope

- **Changing `--changed`.** Its selection, order, audit and queueing are
  untouched. Making it run floor-changed suites first, or stop early, is a
  different story.
- **Who writes the floor.** The feature-developer still reads the count off
  a run and writes both copies; this story does not move that.
- **`CLAUDE.md`'s "Running things" list.** The mode is documented in the
  script's header and in the step that uses it. `CLAUDE.md` is sent on every
  call, and the audit's item 10 wants it smaller.
- **A consumer's own suites beyond AC-2.** `project-floors.conf` is read;
  nothing else about a consumer's self-test changes.
- **Harness CI.** The audit's item 8 (the `--changed` run as a required
  Windows CI job) is a separate decision.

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

- Planned 2026-12-08 from the runtime audit, round 2, "no-risk" group. The
  group's rule: remove only work whose result is already known, or add a
  check; no test, gate, check or phase-lock verdict gets weaker. This story
  adds a run and removes none.
- To record at GATES → REVIEW, for the next audit round: the duration of
  each single-suite run this story's own `--floors` answer leads to, on the
  Windows host, beside the `--changed` run's duration.
- Order: this story edits GATES → REVIEW step 2 of `procedure.md`;
  HARNESS-147 edits the RED → GREEN block and HARNESS-148 edits step 1. The
  three run one after another, in id order.
