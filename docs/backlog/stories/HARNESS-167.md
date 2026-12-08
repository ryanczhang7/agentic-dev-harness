---
id: HARNESS-167
title: The local self-test before a PR is optional once the Windows job has passed on that PR
slug: the-local-self-test-before-a-pr-is-optio
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-167-the-local-self-test-before-a-pr-is-optio
depends_on: [HARNESS-166]      # true ordering: the local run may become optional only once the Windows job exists and HARNESS-166's DV-1 and DV-3 have shown it catches what the local run catches. It shares procedure.md, complete-story.md, lead-po.md and selftest-needed.sh with much of the group: collisions, which touches: declares
touches: [scripts/selftest-needed.sh, .claude/harness/procedure.md, .claude/commands/complete-story.md, .claude/agents/lead-po.md, .claude/tests/selftest-needed.test.sh, .claude/tests/procedure.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the selftest-needed, procedure and dispatch suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 8
(evidence ST2-1), approved for planning on 2026-12-08. HARNESS-166 runs
the changed-suites self-test on `windows-latest`, on the Git for Windows
the user has, and proves once that it catches a known Windows-only
failure. This story is the other half: at GATES → REVIEW the local run
stops being a step and becomes a fallback, and the orchestrator waits for
the job before it calls the PR ready.

**Today (`.claude/harness/procedure.md`, GATES → REVIEW, step 2).**
`bash scripts/selftest-needed.sh` answers `run` or `skip`. On `run`, the
orchestrator starts `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`
through `attest.sh` in the background, beside the diff review, and does
not open the PR until it has passed. Measured: 249 to 11,601 seconds,
and about 700 minutes of other projects' runs queued behind it since
2026-11-15.

**After.** On `run`, the orchestrator asks one more question,
`bash scripts/selftest-needed.sh --where`, which answers `ci` or `local`
with its reason. On `ci` it writes a line in `## Notes`, opens the PR
after the diff review, and then waits for the `selftest-windows` check on
the PR's head before reporting the PR ready. On `local`, the step is
today's.

**The decision is a script's, not prose.** `--where` answers `local`
unless all of these hold, and each has a test with a control:

- the tree has `.github/workflows/selftest-windows.yml` (a consumer does
  not, so nothing changes for a consumer);
- the story's diff does not touch that workflow or
  `.claude/harness/git-bash.conf` (a change to the job is not judged by
  the job alone);
- `bash scripts/doctor.sh --git-bash` exits 0 on this machine (the CI
  job runs the recorded Git Bash; if the user's has moved on, CI no
  longer stands for the machine every hook runs on).

**What "required" means here, and what it does not.** Read at planning:
`main` has no branch protection and one ruleset ("Do not delete"), so no
check is required by GitHub to merge, `gates` and `boundaries` included.
This story makes the job required **by the procedure**: the orchestrator
does not report a PR ready until the check has concluded `success` on the
PR's head, and records that. It does not stop a person merging a red PR.
Only a ruleset with required status checks does that, it is a repository
setting the user owns, and it would also refuse the direct push of the
REVIEW → DONE commit to `main` unless the user is given a bypass. That
question goes to the user in the planning report. AC-5 records the
answer either way.

**Not to be started unless HARNESS-166's DV-1 showed the Windows job
failing on the HARNESS-038 case, and its DV-3 showed the job and the
local run agreeing.** `depends_on` enforces the order; the two results
are in that story.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh selftest-needed procedure dispatch`, and CI
runs every suite on the PR.

## Acceptance criteria

- **AC-1 (`--where` answers `ci` only when all three hold)** — Given a
  fixture tree with the workflow file, a diff that touches neither it nor
  `git-bash.conf`, and a `doctor.sh --git-bash` that exits 0, when
  `bash scripts/selftest-needed.sh --where [base]` runs, then it prints
  Contract C-1's `ci` line and exits 1. Given the same tree with any one
  of the three made false, then it prints C-1's `local` line naming that
  reason and exits 0. Given no `doctor.sh`, an unreadable file or any
  error, then `local`. *Control:* the three single-fault fixtures, each
  differing from the `ci` fixture in one thing.
- **AC-2 (the other answers do not move)** — Given every fixture of the
  `selftest-needed` suite, when `selftest-needed.sh` runs with no option
  and with `--suites`, then stdout, stderr and exit status are byte for
  byte what the story's base gives. `--where` never changes which suites
  are selected or whether the answer is `run` or `skip`. *Control:* the
  suite's existing assertions, none edited, and its floor not lowered.
- **AC-3 (the procedure's step)** — Given `bash scripts/procedure.sh
  <id> --parts phase` for a story at GATES, when it prints step 2 of
  GATES → REVIEW, then it holds C-2's paragraph as whole lines: on `run`
  ask `--where`; on `local` do as today; on `ci` write C-2's `## Notes`
  line, do not start the local run, and go on. The existing text of the
  step for the `local` case, the three cases that call for the full
  self-test, and the `skip` case are byte for byte the base's.
  *Control:* with the `--where` line removed from `procedure.md`, the
  assertion fails; and the `procedure` suite's existing needles into
  step 2 pass unedited or are listed in C-5.
- **AC-4 (the PR is not called ready on a check nobody read)** — Given
  the same block, then it holds C-3's paragraph as whole lines: after
  the PR opens, where the `## Notes` line says the self-test was left to
  CI, the orchestrator reads the `selftest-windows` check for the PR's
  head commit, reports the PR ready only on `success`, writes C-3's
  result line in `## Notes`, and treats any other conclusion as a CI
  failure on the open PR, which has its route today. A check that has
  not reported is not `success`. *Control:* the assertion fails with the
  paragraph's `only on` line removed.
- **AC-5 (the commands and the agent say the same, and the claim is no
  larger than the mechanism)** — Given `.claude/commands/complete-story.md`
  and `.claude/agents/lead-po.md`, then where each says the changed-suites
  self-test runs before the PR, it says it runs locally when `--where`
  answers `local`, in C-4's words. Given `procedure.md`, then it holds
  C-4's sentence saying that the check is required by this procedure and
  by GitHub only if the repository has a rule requiring it. The story's
  `## Notes` records the user's answer on that rule. *Control:* the
  `dispatch` and `procedure` suites' existing needles into those
  sentences are listed in C-5 and none is deleted.

## Contract

**Writes:** `scripts/selftest-needed.sh`, `.claude/harness/procedure.md`, `.claude/commands/complete-story.md`, `.claude/agents/lead-po.md`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. `--where`.** One line on stdout. Exit 0 means "run it locally",
exit 1 means "CI runs it", matching the script's own `run` 0 / `skip` 1.

    selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
    selftest-where: local — this tree has no .github/workflows/selftest-windows.yml
    selftest-where: local — the diff changes <path>, which the Windows job itself depends on
    selftest-where: local — <doctor's STALE line>

The reasons are tested in that order and the first that applies is
printed. `[base]` is the base ref the script already takes. It does not
ask whether a self-test is needed at all; the procedure asks that first.

**C-2. Step 2, the added paragraph and the `## Notes` line.**

    On `run`, ask where: `bash scripts/selftest-needed.sh --where`. On
    `local` (exit 0), the rest of this step is as written. On `ci`
    (exit 1), do not start the local run. Write its line in `## Notes`:
    `- Self-test left to CI at GATES → REVIEW (<date>): <the line it printed>`
    and go on to the review. The suites run on the pull request, in the
    `selftest-windows` job, and step <n> reads the result.

**C-3. After the PR opens.**

    Where `## Notes` says the self-test was left to CI: read the
    `selftest-windows` check for the pull request's head commit.
    Report the pull request ready only on `success`, and write
    `- selftest-windows (<date>): success, <run URL>, <duration>` in
    `## Notes`. Any other conclusion is a CI failure on the open pull
    request. A check that has not reported yet is not a success: wait
    for it, with one command that returns when it concludes, not a poll.

How the check is read is the tool the PR was opened with (`gh pr checks
<n> --watch`, or the API). The procedure names the check and the
conclusion, not a path to a binary.

**C-4. The words.** In `complete-story.md` and `lead-po.md`, after the
existing sentence naming `SELFTEST_JOBS=4 bash scripts/selftest.sh
--changed`:

    It runs on this machine only when `bash scripts/selftest-needed.sh --where` answers `local`; otherwise the `selftest-windows` job runs it on the pull request, and the pull request is not ready until that check has succeeded.

In `procedure.md`, once:

    This procedure requires the check; GitHub requires it only if the repository has a rule that does.

**C-5. Existing assertions that hold these texts.** RED greps
`procedure.test.sh`, `dispatch.test.sh`, `attest.test.sh`,
`reporting.test.sh`, `story.test.sh` and `run-queue.test.sh` for needles
into step 2 and into the two restating sentences, lists each in the
handoff with the criterion that touches it, and edits only a needle
whose line this story rewrote. HARNESS-147, 148, 149, 150, 154, 155 and
156 also write `procedure.md` or these two files: collisions, which
`touches:` declares.

**C-6. Oracle partition.** AC-1 and AC-2 are **mechanical**, with
fixtures. AC-3, AC-4 and AC-5 are **mechanical** text, pinned as whole
lines; no suite can show an orchestrator obeys them, and DV-2 is the one
observation of that.

**C-7. Baseline the story may read out, not re-derive** (audit ST2-1):
local `--changed` runs since 2026-11-15 took 249 to 11,601 seconds;
about 700 minutes of consumer runs queued behind them. No criterion
depends on either.

## Deferred verifications

**DV-1. The defect put back.** With `--where` made to answer `ci`
whatever it finds, the "no workflow file" fixture of AC-1 **must** fail.
RED cannot run this: there is no `--where` in RED. **Owner: GATES.**
`bash scripts/mutate.sh scripts/selftest-needed.sh '<expression>' -- bash scripts/selftest.sh selftest-needed`.
Paste the failing assertion and the restore line here.

**DV-2. The new step, run on this story.** At its own GATES → REVIEW,
this story's diff touches neither the workflow nor `git-bash.conf`, so
`--where` on the real tree **must** answer `ci`; the orchestrator
follows C-2 and C-3 from the files in the tree, does not start the local
run, and after the PR opens `selftest-windows` **must** conclude
`success` before the PR is reported ready. If `--where` answers `local`
here, that is a finding about the real tree: run the local step and say
which reason it gave. **Owner: REVIEW.** Paste `--where`'s line, the two
`## Notes` lines, and the check's conclusion with its duration.

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is the first real use, observed, and is also the
measurement of what the change saves: its duration against C-7's range.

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

Planned by `bash scripts/plan.sh write HARNESS-167` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-161 to 168 from the runtime audit, round 2 (group A, hook failures; group B, the small-risk items), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.

## Out of scope

- **The job itself.** HARNESS-166.
- **Creating a ruleset or branch protection.** The user's setting and
  the user's decision.
- **Removing the local run.** It stays as the `local` branch and as
  anyone's option.
- **Consumers.** No workflow file, so `--where` answers `local` and
  their step is unchanged.
- **The full `gates.sh` run and `check-boundaries.sh` at GATES →
  REVIEW.** Unchanged, and still local.
- **The full self-test in the three cases the procedure names.** Still
  local, and still the full run.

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


- Planned 2026-12-08 from the runtime audit, round 2, group B (ST2-1,
  decided item 8). Per-run cost added: one `selftest-needed.sh --where`
  call per harness story at GATES → REVIEW, which runs `doctor.sh
  --git-bash` once (three version commands). Removed on `ci`: the local
  run, 249 to 11,601 seconds measured.
- A question for the user, carried in the planning report: whether
  `main` gets a rule that requires `selftest-windows` (and `gates`,
  `boundaries`), and if so whether the user bypasses it for the REVIEW →
  DONE push. Record the answer here before this story leaves PLANNED.
- It shares `selftest-needed.sh` and its suite with HARNESS-149 and
  HARNESS-158, and `procedure.md` with most of the group: collisions,
  which `touches:` declares.
