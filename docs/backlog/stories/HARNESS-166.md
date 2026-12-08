---
id: HARNESS-166
title: The changed-suites self-test runs on windows-latest in CI, on the Git for Windows the user has
slug: the-changed-suites-self-test-runs-on-win
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-166-the-changed-suites-self-test-runs-on-win
depends_on: []      # none. HARNESS-167 depends on this one. It shares doctor.sh and doctor.test.sh with HARNESS-162, 163 and 168, and the floors files and VERSION with the rest: collisions, which touches: declares
touches: [.github/workflows/selftest-windows.yml, .claude/harness/git-bash.conf, scripts/doctor.sh, scripts/ci-local.sh, .claude/tests/ci-local.test.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the ci-local and doctor suites, which CI runs in full on the PR, and by the new job on the PR itself
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 8
(evidence ST2-1, CY2-6), approved for planning on 2026-12-08. Before a
harness PR opens, the orchestrator runs `SELFTEST_JOBS=4 bash
scripts/selftest.sh --changed` on the user's machine. It is the only run
of the suites under Windows and Git Bash before the PR, and Windows-only
failures are real: HARNESS-038 fixed two suites that failed on
`windows-latest` and passed on Ubuntu. Measured since 2026-11-15, that
local run took 249 to 11,601 seconds, and other projects' gate runs
queued about 700 minutes behind it.

This story adds the same run as a CI job on `windows-latest`. The harness
repository is public, so the job's minutes are free. HARNESS-167 then
makes the local run optional; it depends on this story and on this
story's proofs.

**The risk:** the runner's Git Bash is not the user's. Measured at
planning on the user's machine: `git version 2.55.0.windows.5`, `GNU
bash, version 5.3.15(2)-release`, MSYS runtime `3.6.10`. The runner image
ships whichever Git for Windows GitHub last installed.

**How this story makes that safe.**

1. **The version is pinned, not hoped for.** The job installs the Git for
   Windows the user has, from a recorded version and checksum, and a step
   fails the job unless the shell that will run the suites reports
   exactly the recorded versions (AC-3). `doctor.sh` says when the user's
   machine has moved away from the record (AC-4).
2. **A known Windows-only failure is shown to be caught**, once, on a
   probe pull request that is never merged (DV-1).
3. **The Ubuntu full run stays**, untouched (AC-2).
4. **The job trusts `selftest-needed.sh` exactly as the local run does**:
   it runs the same command (AC-1).
5. **This story's own pull request runs both**, the local run and the
   job, and their verdicts are compared (DV-3).

**What it costs, said plainly.** The first round cut harness PR wall time
from 5.2 to 2.7 minutes, and that is the Ubuntu job, which this story
does not touch. But a PR is not ready until its slowest check ends, and
`gates.yml` records the self-test at 21 to 27 minutes on `windows-latest`
against 31 seconds on Ubuntu, one suite at a time. The audit estimates 60
to 90 minutes for a selection of every suite at four at a time. So PR
wall time goes up, to the Windows job's duration, in exchange for 4 to
190 minutes of local run and the queue behind it. The job's duration is
bounded by a number (AC-1) and measured on this story's own PR (DV-3).

**"Required" is not something this story can make true.** Read at
planning: `main` has no branch protection and one ruleset, "Do not
delete". No check is required to merge today, `gates` and `boundaries`
included. Making the job required is a repository setting only the user
can change, and it interacts with pushing the REVIEW → DONE commit
straight to `main`. HARNESS-167 carries that question; this story builds
the job and proves it.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged
by `bash scripts/selftest.sh ci-local doctor`, by the job itself on the
PR, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (the job)** — Given `.github/workflows/selftest-windows.yml`,
  when the `ci-local` suite reads it, then it holds exactly Contract
  C-1's shape: triggers `pull_request` and `workflow_dispatch` with no
  `paths:` or `branches:` filter; one job, `selftest-windows`, on
  `windows-latest`, with `timeout-minutes: 150`, the public-repository
  `if`, the per-pull-request concurrency group of `gates.yml`, and
  `fetch-depth: 0`; and its self-test step runs, in `bash`, with
  `SELFTEST_JOBS: 4`, the one line `bash scripts/selftest.sh --changed
  "origin/$GITHUB_BASE_REF"` on a pull request and `bash
  scripts/selftest.sh` when there is no base ref. *Control:* the suite
  fails on a copy of the file with `--ci` in place of `--changed`, and on
  one with a `paths:` filter, since a filtered check never reports and a
  check that never reports cannot be waited for.
- **AC-2 (the Ubuntu run stays)** — Given `.github/workflows/gates.yml`
  and `.github/workflows/boundaries.yml`, then each is byte for byte the
  file on the story's base. *Control:* `git diff --exit-code <base> --
  .github/workflows/gates.yml .github/workflows/boundaries.yml` exits 0,
  and its output is pasted in `## Notes` at GATES.
- **AC-3 (the pin, and the check that it held)** — Given
  `.claude/harness/git-bash.conf` with C-2's four lines, when
  `bash scripts/doctor.sh --git-bash` runs in a shell whose `git
  --version`, `bash --version` and `uname -r` report the recorded
  versions, then it exits 0 and prints C-3's `ok` line. Given a shell
  reporting any other version of any of the three, then it exits 1 and
  prints C-3's line with both the recorded and the found value. The job
  runs that command after its install step and before the self-test
  step, so a runner on the wrong Git Bash fails before a suite runs.
  *Control:* a fixture reporting bash `5.2.37` against a record of
  `5.3.15` exits 1 and names both; the same fixture with the record
  changed to `5.2.37` exits 0.
- **AC-4 (the user's machine against the record)** — Given a Windows
  Git Bash shell and the file, when plain `bash scripts/doctor.sh` runs,
  then it prints C-3's `ok` row or its `STALE` row, and `STALE` is
  counted as missing. Given a shell that is not MSYS, or no file, then it
  prints neither. Given the install step, then it verifies the
  installer's SHA-256 against the recorded one and fails before running
  it on a mismatch. *Control:* the `STALE` fixture of AC-3 under plain
  `doctor.sh`; and a wrong checksum in a fixture fails C-4's verify
  function.
- **AC-5 (the local replay does not grow)** — Given
  `scripts/ci-local.sh`, when it lists the workflows it will replay, then
  `selftest-windows.yml` is not among them and it prints C-5's note. The
  `ci-local` suite, which derives the expected step list from the
  workflow files, applies the same rule, and fails if any other workflow
  carries C-5's marker. `bash scripts/ci-local.sh` runs the same steps,
  in the same order, as on the base. *Control:* with the marker removed
  from the file, the suite's derived list gains the job's steps and the
  comparison fails; with the marker added to a copy of `gates.yml`, the
  suite fails naming it.

## Contract

**Writes:** `.github/workflows/selftest-windows.yml`, `.claude/harness/git-bash.conf`, `scripts/doctor.sh`, `scripts/ci-local.sh`, `.claude/tests/ci-local.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen; this
section is not.

**C-1. The workflow.** Its own file, so `gates.yml` (the file a new
project copies) does not carry a Windows job into a private repository,
where Windows minutes bill at twice the rate.

    # ci-local: not replayed (a subset of the gates.yml self-test, on another OS)
    name: selftest-windows
    on:
      pull_request:
      workflow_dispatch:
    concurrency:
      group: selftest-windows-${{ github.event.pull_request.number || github.ref }}
      cancel-in-progress: ${{ github.event_name == 'pull_request' }}
    jobs:
      selftest-windows:
        if: github.event.repository.private == false
        runs-on: windows-latest
        timeout-minutes: 150
        defaults:
          run:
            shell: bash
        steps:
          - uses: actions/checkout@v5
            with:
              fetch-depth: 0
          - name: Install the recorded Git for Windows
            ...
          - name: The shell is the recorded one
            run: bash scripts/doctor.sh --git-bash
          - name: Harness self-test, the suites this change can break
            env:
              SELFTEST_JOBS: 4
            run: if [ -n "${GITHUB_BASE_REF:-}" ]; then bash scripts/selftest.sh --changed "origin/$GITHUB_BASE_REF"; else bash scripts/selftest.sh; fi

`--changed` and not `--ci`: `--ci` is the Ubuntu job's skip rule and
never skips in this repository anyway; `--changed <base>` is the local
run's own selection, which is the run this job stands in for. When
`selftest-needed.sh` selects nothing, the step exits 0 in seconds and
the check still reports. 150 minutes is the audit's 90-minute upper
estimate plus the install and two-thirds again; a job that reaches it is
a finding, not a number to raise. The header comment says what the job
is for, that it is free only on a public repository, and that a consumer
should not copy it.

**C-2. The record,** `.claude/harness/git-bash.conf`, `project.conf`'s
grammar (`#` comments, `|`-separated, trimmed):

    git    | 2.55.0.windows.5
    bash   | 5.3.15
    msys   | 3.6.10
    sha256 | <the SHA-256 of the installer the job downloads>

`git` is the third word of `git --version`; `bash` is `bash --version`'s
version up to the first `(`; `msys` is `uname -r` up to the first `-`.
All three measured on the user's machine at planning. GREEN fills
`sha256` from the release the job downloads and says in `## Notes` where
the value came from.

**C-3. doctor's lines.**

    ok       git-bash: git 2.55.0.windows.5, bash 5.3.15, msys 3.6.10 - as recorded
    STALE    git-bash     recorded <name> <recorded>, found <found>. The Windows CI job runs the recorded one: update .claude/harness/git-bash.conf, or run the self-test locally before a PR

`--git-bash` prints only these and exits 0 or 1. It runs the comparison
on any shell; plain `doctor.sh` prints the row only where `uname -s`
begins `MINGW` or `MSYS` and the file exists.

**C-4. The install step.** The implementer's choice of mechanism: the
Git for Windows release asset for the recorded version from
`github.com/git-for-windows/git/releases`, or a package manager pinned to
that version. Fixed here: the download is verified against `sha256`
before it is run, by a function in `scripts/doctor.sh` (`--verify-sha256
<file>`) so the check has a test; the recorded Git's `bash` is first on
`PATH` for every later step; and C-3's step, not this one, is what proves
it worked. The step may cache the download keyed on `sha256`.

**C-5. ci-local's rule.** A workflow whose first line is exactly

    # ci-local: not replayed (<reason>)

is dropped by `workflow_files`, with

    note: not running selftest-windows.yml: not replayed (<reason>)

on stderr, as the pull-request rule already drops a workflow.
`.claude/tests/ci-local.test.sh` derives its expected steps with the same
rule, and asserts that the set of workflows carrying the marker is
exactly `selftest-windows.yml`. Replaying the job locally would run a
subset of what the `gates.yml` step already runs, and the installer.

**C-6. Oracle partition.** AC-1, AC-2 and AC-5 are **mechanical**. The
versions of AC-3 and AC-4 are **settled**: read them out of C-2; do not
re-measure them in a test.

**C-7. Callers.** `workflow_files` in `scripts/ci-local.sh` is read by
`ci-local.test.sh` only. `doctor.sh` gains two options and one row;
`.claude/tests/doctor.test.sh` and `refresh.test.sh` read its output, and
RED says in the handoff that it ran both.

## Deferred verifications

**DV-1. A known Windows-only failure is caught.** On a branch
`probe/HARNESS-166-038` cut from this story's branch, the HARNESS-038
fix is put back out: its commit's changes to
`.claude/tests/phase-guard.test.sh` and `.claude/tests/worktree.test.sh`
are reverse-applied, or, where they no longer apply, one premise in each
suite is made to compare a directory by its spelling again. A draft pull
request is opened for it. `selftest-windows` **must** fail, naming those
suites, and the Ubuntu `gates` job **must** pass on the same commit. If
the Windows job passes, it does not stand in for the local run:
HARNESS-167 is not started, and that is put to the user. The pull
request is closed unmerged and the branch deleted. RED and GREEN cannot
run this: it needs the workflow on a pushed branch. **Owner: REVIEW.**
Paste both jobs' conclusions with their run URLs, the failing assertion
lines, and the line showing the pull request closed.

**DV-2. The defect put back.** With the comparison in `doctor.sh
--git-bash` made to succeed whatever it finds, AC-3's control (the
`5.2.37` fixture) **must** fail. **Owner: GATES.**
`bash scripts/mutate.sh scripts/doctor.sh '<expression>' -- bash scripts/selftest.sh doctor`.
Paste the failing assertion and the restore line here.

**DV-3. The job and the local run agree, and what the job costs.** This
story still makes the local run (`SELFTEST_JOBS=4 bash scripts/selftest.sh
--changed`), as the procedure says today. On its own pull request the
job's per-suite results **must** equal the local run's, suite for suite,
and the `The shell is the recorded one` step **must** print C-3's `ok`
line. **Owner: REVIEW.** Paste the two suite summaries, the `ok` line,
and the job's wall time beside the Ubuntu job's and the local run's.

Budget (`rules.md`, "Mutation work per story"): DV-2 is the one "defect
put back". DV-1 is the probe against the real thing that the brief for
this story requires, run once. DV-3 costs nothing the story does not run
anyway.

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

Planned by `bash scripts/plan.sh write HARNESS-166` from `.claude/harness/models.conf`.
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

- **Making the local run optional.** HARNESS-167, after DV-1 and DV-3.
- **Making the check required to merge.** A repository setting; see
  Context and HARNESS-167.
- **`gates.yml` and `boundaries.yml`.** Not touched (AC-2).
- **Consumers.** Their Windows minutes are billed. The job runs only on
  a public repository, and a refresh leaves `.github/workflows/` alone.
- **The colour-forced run, `--list`, `--audit` and `gates.sh`** on
  Windows. The job is the self-test and nothing else.
- **Making the suites faster on Windows.**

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
  decided item 8). Per-run cost added: nothing on the user's machine;
  nothing in the Ubuntu job; one Windows job per harness PR, bounded at
  150 minutes, free on a public repository. PR wall time rises to that
  job's duration; DV-3 measures it.
- Whether `2.55.0.windows.5` can be installed on the runner from a
  release asset was not checked at planning. If it cannot, C-4 falls
  back to its second mechanism; if neither works, stop and say so rather
  than comparing loosely.
