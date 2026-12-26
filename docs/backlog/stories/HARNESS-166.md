---
id: HARNESS-166
title: The changed-suites self-test runs on windows-latest in CI, on the Git for Windows the user has
slug: the-changed-suites-self-test-runs-on-win
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-166-the-changed-suites-self-test-runs-on-win
depends_on: []      # none. HARNESS-167 depends on this one. It shares doctor.sh and doctor.test.sh with HARNESS-168, VERSION and the two floors files with HARNESS-168 and 175, and sigpipe.test.sh with HARNESS-175: collisions, which touches: declares
touches: [.github/workflows/selftest-windows.yml, .claude/harness/git-bash.conf, scripts/doctor.sh, scripts/ci-local.sh, .claude/tests/ci-local.test.sh, .claude/tests/doctor.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION, README.md]
required_gates: []  # every gate is unconfigured here (gates.sh --list, 2026-12-25: all eight `<unconfigured>`); the artifact is judged by the ci-local and doctor suites, which CI runs in full on the PR, and by the new job on the PR itself
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 8
(evidence ST2-1, CY2-6), approved for planning on 2026-12-08. Before a
harness PR opens, the orchestrator runs `SELFTEST_JOBS=4 bash
scripts/selftest.sh --changed` on the user's machine. It is the only run
of the suites under Windows and Git Bash before the PR, and Windows-only
failures are real: HARNESS-038 fixed two suites that failed on
`windows-latest` and passed on Ubuntu and on the user's machine.

This story adds the same run as a CI job on `windows-latest`. The harness
repository is public, so the job's minutes are free. HARNESS-167 then
makes the local run optional; it depends on this story and on this
story's proofs.

**Re-checked on 2026-12-25, `main` at `38f5a34`, release 186.** The
story was planned on 2026-12-08 and releases up to 186 have landed since.
What changed, and what did not:

- **The local run is shorter than the audit measured.** The audit's
  249 to 11,601 seconds covers 2026-11-15 to 12-08. Since the machine-wide
  queue landed, `.claude/state/attest.log` records every run of all 38
  suites at `SELFTEST_JOBS=4` between 1,313 and 1,753 seconds (seven
  runs, 2026-12-11 to 12-25), and smaller selections between 140 and
  1,124 seconds. The audit's "about 700 minutes queued behind it" is
  from the earlier period and was not re-measured. See PO decision D-3.
- **The Ubuntu job** took 2m40s to 3m36s on the last five story pull
  requests (HARNESS-162, 163, 174, 164, 165), at five suites at a time.
- **`selftest.sh --changed [base-ref]` takes a base** and hands it to
  `selftest-needed.sh --suites` (`scripts/selftest.sh` line 425). When no
  harness path changed it prints `selftest: --changed selected no suite`
  and **exits 1** (line 441; `selftest.test.sh` line 2297 pins it). The
  2026-12-08 text said that case exits 0. It does not, so AC-1 asks
  `selftest-needed.sh` first (question Q-1).
- **`doctor.sh` takes no option today** and is 457 lines. In this
  repository it exits 0 whatever it counted: an unconfigured
  `project.conf` leaves by the `exit 0` at line 365 to 370, above the
  count of `MISSING` rows (measured: `rc=0`).
- **`ci-local.sh --dry-run` prints six lines today** (Contract C-8).
- **The user's machine still reports the versions recorded on
  2026-12-08**: `git version 2.55.0.windows.5`, `GNU bash, version
  5.3.15(2)-release`, `uname -r` `3.6.10-710e5275.x86_64`.

**The risk:** the runner's Git Bash is not the user's. The runner image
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
   it asks the same question and runs the same command (AC-1).
5. **This story's own pull request runs both**, the local run and the
   job, and their verdicts are compared (DV-3).

**What the pin does not make equal.** The version of Git, bash and the
MSYS runtime is pinned. The rest of the shell is the runner's: its
`PATH`, its `TEMP`, and whether `TMPDIR` is set. On the user's machine
`TMPDIR` is `/c/Users/<user>/AppData/Local/Temp`; HARNESS-038's failure
on the runner showed `mktemp` returning `/tmp/...` there. So the job can
fail where the local run passes, as it did for HARNESS-038, and that is
what it is for. DV-3 records the differences it can see.

**What it costs, said plainly.** A PR is not ready until its slowest
check ends. `gates.yml` records the self-test at 21 to 27 minutes on
`windows-latest` against 31 seconds on Ubuntu, one suite at a time, at
an early release with far fewer suites. The audit estimates 60 to 90
minutes for every suite at four at a time. The user's own Windows
machine now does that run in 22 to 29 minutes. Nobody has measured it on
the runner. So PR wall time goes up from about 3 minutes to the Windows
job's duration, in exchange for 2 to 29 minutes of local run and the
queue behind it. The job's duration is bounded by a number (AC-1) and
measured on this story's own PR (DV-3).

**"Required" is not something this story can make true.** Read at
planning: `main` has no branch protection and one ruleset, "Do not
delete". No check is required to merge today, `gates` and `boundaries`
included. Making the job required is a repository setting only the user
can change, and it interacts with pushing the REVIEW → DONE commit
straight to `main`. HARNESS-167 carries that question; this story builds
the job and proves it (PO decision D-1).

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command, so none can. The
artifact is judged by `bash scripts/selftest.sh ci-local doctor
sigpipe`, by the job itself on the PR, and CI runs every suite on the
PR. `required_gates: []` is right.

## Acceptance criteria

- **AC-1 (the job)** — Given `.github/workflows/selftest-windows.yml`,
  when the `ci-local` suite reads it, then it holds exactly Contract
  C-1's shape: triggers `pull_request` and `workflow_dispatch` with no
  `paths:` or `branches:` filter; one job, `selftest-windows`, on
  `windows-latest`, with `timeout-minutes: 150`, the public-repository
  `if`, the per-pull-request concurrency group of `gates.yml`, and
  `fetch-depth: 0`; and its self-test step runs, in `bash`, with
  `SELFTEST_JOBS: 4`, C-1's one line. That line runs `bash
  scripts/selftest.sh` when there is no base ref. On a pull request it
  first asks `bash scripts/selftest-needed.sh "origin/$GITHUB_BASE_REF"`.
  On `run` (exit 0) it runs `bash scripts/selftest.sh --changed
  "origin/$GITHUB_BASE_REF"` and the step's status is that run's. On
  `skip` (exit 1) the step passes and no suite runs. On any other status
  the step fails and no suite runs. *Control:* the suite fails on a copy
  of the file with `--ci` in place of `--changed`, and on one with a
  `paths:` filter, since a filtered check never reports and a check that
  never reports cannot be waited for; and the line, run against a
  `selftest-needed.sh` that exits 2, exits non-zero.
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
  Git Bash shell, the file, and a tree whose `project.conf` does not say
  `BOOTSTRAPPED=yes`, when plain `bash scripts/doctor.sh` runs, then it
  prints C-3's `ok` row or its `STALE` row, and `STALE` is counted as
  missing. Given a shell that is not MSYS, or no file, or a tree that
  says `BOOTSTRAPPED=yes`, then it prints neither and counts nothing.
  Given the install step, then it verifies the installer's SHA-256
  against the recorded one and fails before running it on a mismatch.
  *Control:* the `STALE` fixture of AC-3 under plain `doctor.sh`; the
  same fixture with `BOOTSTRAPPED=yes` prints no `git-bash` row and
  exits 0; and a wrong checksum in a fixture fails C-4's verify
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

AC-1's `selftest-needed.sh` clause and AC-4's `BOOTSTRAPPED` clause are
the user's answers to Q-1 and Q-2, 2026-12-25 (`## Notes`).

## Contract

**Writes:** `.github/workflows/selftest-windows.yml`, `.claude/harness/git-bash.conf`, `scripts/doctor.sh`, `scripts/ci-local.sh`, `.claude/tests/ci-local.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`, `README.md`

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

    permissions:
      contents: read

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
            run: |
              curl -fsSL --retry 3 -o "$RUNNER_TEMP/recorded-git.exe" https://github.com/git-for-windows/git/releases/download/v2.55.0.windows.5/PortableGit-2.55.0.5-64-bit.7z.exe
              bash scripts/doctor.sh --verify-sha256 "$RUNNER_TEMP/recorded-git.exe"
              "$RUNNER_TEMP/recorded-git.exe" -o"$(cygpath -w "$RUNNER_TEMP/portable-git")" -y
              cygpath -w "$RUNNER_TEMP/portable-git/cmd" >> "$GITHUB_PATH"
              cygpath -w "$RUNNER_TEMP/portable-git/bin" >> "$GITHUB_PATH"
          - name: The shell is the recorded one
            run: |
              command -v bash git; uname -s; git config --show-origin --get core.autocrlf || true
              bash scripts/doctor.sh --git-bash
          - name: Harness self-test, the suites this change can break
            env:
              SELFTEST_JOBS: 4
            run: if [ -z "${GITHUB_BASE_REF:-}" ]; then bash scripts/selftest.sh; elif bash scripts/selftest-needed.sh "origin/$GITHUB_BASE_REF"; then bash scripts/selftest.sh --changed "origin/$GITHUB_BASE_REF"; else [ "$?" = 1 ]; fi

Comment lines may stand anywhere after line 1. A header comment says what
the job is for, that it is free only on a public repository, and that a
project built on this harness deletes this file and
`.claude/harness/git-bash.conf` in its bootstrap story. What the shape
check reads, and nothing else:

- line 1 is C-5's marker, exactly;
- the top-level `on:` holds `pull_request:` and `workflow_dispatch:` and
  nothing else, and no line of the file that is not a comment begins,
  after blanks, with `paths:`, `paths-ignore:`, `branches:` or
  `branches-ignore:`;
- top-level `permissions:` holds `contents: read` and nothing else;
- the `concurrency:` block is `gates.yml`'s with `gates-` replaced by
  `selftest-windows-`;
- `jobs:` holds one job, `selftest-windows`, with the four lines `if:`,
  `runs-on:`, `timeout-minutes:` and the `shell: bash` default as above;
- every `uses:` is `actions/checkout@v5`, and it carries `fetch-depth: 0`;
- the three step names appear once each, in this order;
- in the install step, the `--verify-sha256` line is the line after the
  `curl` line and names the same file, and the line that runs that file
  comes after both;
- the second step holds the line `bash scripts/doctor.sh --git-bash`;
- the third step's `env:` is `SELFTEST_JOBS: 4` and its `run:` value is
  the one line above, compared as a whole string.
- no line begins with `continue-on-error`, the second step's only keys are
  `name:` and `run: |`, the third holds nothing but its `name:`, `env:` and
  `run:`, and the verify line holds nothing after the file name.
  *(Amended in RED, 2026-12-25: a step that may fail without failing the
  job, an `if:` on it, or `|| true` after the verify command would each
  pass the list above and break AC-1's "the step's status is that run's" or
  AC-4's "fails before running it".)*

How the check reads the blocks, also said in RED: `on:`, `permissions:`,
`concurrency:`, the job's lines before `steps:`, the checkout step and the
third step are compared as C-1's own lines, in C-1's order and indentation,
comments and blank lines dropped. "Runs that file" is a line after the
verify line, before the second step, that names the downloaded file. A step
besides the four is allowed. The URL is not read.

*Why each line is what it is.*

- **`--changed <base>` and not `--ci`.** `--ci` is the Ubuntu job's skip
  rule; `--changed <base>` is the local run's own selection, which is
  the run this job stands in for.
- **`selftest-needed.sh` first.** `selftest.sh --changed` exits 1 when
  nothing is selected, and a job that is red on every pull request with
  no harness path is a check nobody can require. `selftest-needed.sh
  <base>` answers 0 `run`, 1 `skip`, 2 usage, and every doubt answers
  `run`. Only its 1 is a pass. Measured on stubs at planning, under
  `bash --noprofile --norc -e -o pipefail -c`, which is how Actions runs
  a `bash` step:

  | `GITHUB_BASE_REF` | `selftest-needed.sh` exits | `selftest.sh` exits | the line exits | what ran |
  |---|---|---|---|---|
  | empty | not asked | 0 | 0 | `selftest.sh` |
  | `main` | 0 | 0 | 0 | `selftest-needed.sh origin/main`, then `selftest.sh --changed origin/main` |
  | `main` | 0 | 1 | 1 | the same two |
  | `main` | 1 | not run | 0 | `selftest-needed.sh origin/main` only |
  | `main` | 2 | not run | 1 | `selftest-needed.sh origin/main` only |
  | `main` | 141 | not run | 1 | `selftest-needed.sh origin/main` only |

  The suite runs the line taken from the real file against stubs of the
  two scripts and asserts these six rows (C-7).
- **`$GITHUB_BASE_REF`, the environment variable, and no `${{ }}` in a
  `run:` line.** A value the pull request's author influences never
  becomes shell text.
- **`origin/<base>` on a merge-ref checkout.** Actions checks out the
  merge of the head into the base. With `fetch-depth: 0` the base branch
  is fetched as `origin/<base>`, and `selftest-needed.sh` takes `git
  merge-base origin/<base> HEAD`, which is the base's tip: the diff it
  reads is the pull request's change. `gates.yml`'s `--ci` step already
  asks the same question the same way on every pull request.
- **Everything the install step writes goes under `$RUNNER_TEMP`.**
  `selftest-needed.sh` counts untracked files as changed paths, and one
  it cannot place selects every suite.
- **150 minutes** is the audit's 90-minute upper estimate, the install,
  and two-thirds again. A job that reaches it is a finding, not a number
  to raise.
- **`permissions: contents: read`.** This is a public repository and
  `pull_request` runs for forks. The job needs to read the repository
  and nothing else; it uses no secret. The two existing workflows set no
  `permissions:`, and AC-2 leaves them as they are. `actions/checkout@v5`
  is pinned by major tag, as both existing workflows pin it. No cache
  action: one download per run, checked every time.
- **Line endings.** `.gitattributes` says `* text=auto eol=lf` and names
  `*.sh`, `*.conf`, `*.md`, `*.yml` with `eol=lf`. An `eol` attribute
  outranks `core.autocrlf`, so the checkout is LF whatever the runner's
  Git is configured to. The second step prints the installed Git's
  `core.autocrlf` (the user's machine says `true`, from
  `C:/Program Files/Git/etc/gitconfig`) for DV-3 to compare, because
  fixture repositories the suites create have no `.gitattributes`.

**C-2. The record,** `.claude/harness/git-bash.conf`, `project.conf`'s
grammar (`#` comments, `|`-separated, trimmed):

    git    | 2.55.0.windows.5
    bash   | 5.3.15
    msys   | 3.6.10
    sha256 | 5aa8a20f6e9abb2c755f0e73c91c687701a46b309ad84a0ca6509380fa4ae290

`git` is the third word of `git --version`; `bash` is the fourth word of
the first line of `bash --version`, up to the first `(`; `msys` is
`uname -r` up to the first `-`. All three measured on the user's machine
on 2026-12-08 and again on 2026-12-25. `sha256` is the digest GitHub
publishes for the asset `PortableGit-2.55.0.5-64-bit.7z.exe`
(58,960,208 bytes) of release `v2.55.0.windows.5`, published
2026-08-20: the `digest` field of
`gh api repos/git-for-windows/git/releases/tags/v2.55.0.windows.5`,
read on 2026-12-25. Nothing was downloaded at planning and GREEN
downloads nothing either: the job's verify line is what checks the
bytes. The file's comment says that the URL in the workflow and these
four lines change together, and how to read the three versions and the
digest. The same release's installer, `Git-2.55.0.5-64-bit.exe`, has
digest `d065a4e23c3d9a6b5073d609b5be0830227ec3ca053c083ba385061ddfaf94c6`;
it is the fallback of C-4.

**C-3. doctor's two options and one row.** `scripts/doctor.sh` reads its
first argument. `--git-bash` and `--verify-sha256 <file>` are handled
after the four helpers are defined (line 44 today) and before the first
`printf` (line 55 today), and each prints only its own lines and exits.
Any other argument is ignored, as every argument is today.

The comparison is one function, on one line, at column 0, and it is the
only place a recorded value meets a found one:

    gb_same() { [ "$1" = "$2" ]; }

The rows, with `printf` formats, the columns of the existing rows:

    printf '  ok       %-12s git %s, bash %s, msys %s, as recorded\n' git-bash ...
    printf '  STALE    %-12s recorded %s %s, found %s\n' git-bash <name> <recorded> <found>
    printf '               the Windows CI job installs the recorded one: update .claude/harness/git-bash.conf to this machine, or run the self-test locally before a PR\n'

so, for the record of C-2:

      ok       git-bash     git 2.55.0.windows.5, bash 5.3.15, msys 3.6.10, as recorded
      STALE    git-bash     recorded bash 5.3.15, found 5.2.37

One `STALE` row per name that differs, in the order `git`, `bash`,
`msys`, then the one hint line. A tool that cannot be run, or prints
nothing to read, is found as `none`.

- `bash scripts/doctor.sh --git-bash`: on any shell, MSYS or not. Exit 0
  and the `ok` row; exit 1 and the `STALE` rows and the hint; exit 2 and
  one line on stderr when the file is absent or lacks one of `git`,
  `bash`, `msys` (it cannot compare, and that is never a pass).
- Plain `bash scripts/doctor.sh`: the same rows, directly under the
  `bash ver` row, only where `uname -s` begins `MINGW` or `MSYS`, the
  file exists, and `project.conf`'s `BOOTSTRAPPED`, read as line 248 to
  249 reads it, is not `yes`. `STALE` adds one to `missing`, once,
  however many names differ. A file that lacks a line prints one
  `STALE    git-bash     .claude/harness/git-bash.conf has no <name> line`
  row and counts once. In this repository the count does not change the
  exit status (Context); the fixture that shows the count has a
  configured gate command and `BOOTSTRAPPED=no`.
- `bash scripts/doctor.sh --verify-sha256 <file>`: exit 0 and
  `  ok       sha256       <file> is the recorded download`; exit 1 and
  `  MISMATCH sha256       recorded <recorded>, found <found>: <file> is not the recorded download`;
  exit 2 and one line on stderr for no file argument, an unreadable
  file, no `sha256` line, or no tool to hash with. It hashes with
  `sha256sum`, else `shasum -a 256`. Hex is compared without regard to
  case.
  *(Amended in RED, 2026-12-25: it hashes the file's bytes from standard
  input, `sha256sum < "$2"`, not `sha256sum "$2"`. GNU `sha256sum` puts a
  backslash before the digest of a file whose name holds one, and
  `$RUNNER_TEMP` is `D:\a\_temp` on a Windows runner, so the job's own
  verify line would call the right download a MISMATCH. Seen here: `sha256sum
  'dl\x.bin'` prints `\ba7816bf... *dl\\x.bin`. A test pins the outcome, not
  the spelling. The rows print `<file>` as it was given.)*

Constraints the tree already places on `doctor.sh`: no `cut -d'|'` and
no copy of the `sed` trim body (`gates.test.sh` 1596 to 1604); `trim`,
`from_field`, `field` and `rest` stay byte for byte as `gates.sh` and
`task.sh` have them (line 1606 on); no `| grep -q` and no printing
`grep -c` fallback (`check-sigpipe.sh`, `check-grep-count.sh`, which
scan it). Read the record with `field` and parameter expansion.

**C-4. The install step.** Planned mechanism: the self-extracting
PortableGit archive of the recorded release, unpacked under
`$RUNNER_TEMP`, with its `cmd` and then its `bin` directory written to
`$GITHUB_PATH`. Fixed, whatever the mechanism: the download is verified
by `doctor.sh --verify-sha256` on the line after it arrives and before
anything runs it; nothing is written into the checkout; and C-3's step,
not this one, is what proves it worked.

*How the recorded bash becomes the shell of the later steps, read from
the runner's source* (`actions/runner` at `55f52e5`,
`src/Runner.Worker/Handlers/ScriptHandler.cs`, 2026-12-25): for `shell:
bash` the runner calls `WhichUtil.Which("bash", ..., prependPath)`, and
`prependPath` is the list of directories earlier steps wrote to
`$GITHUB_PATH`, newest first, searched before the runner's own `PATH`
(`src/Runner.Sdk/Util/WhichUtil.cs`). So `bin` is written last, and the
next step's shell is `<unpacked>\bin\bash.exe`, the launcher that sets
`MSYSTEM` as the user's shell has it (`uname -s` begins `MINGW64_NT`).
`usr\bin` is not written there: found first, it would be started
without the launcher.

*What only the real run can show:* that the archive unpacks unattended
with `-y`, that the launcher puts its own `git` and `uname` ahead of the
image's, and the image's Git version. No phase before REVIEW can run the
job: `workflow_dispatch` needs the file on the default branch and
`pull_request` needs the pull request. The first run is the story's own
PR, and the `The shell is the recorded one` step is where a wrong guess
shows, before any suite runs. A failure there is PR feedback routed
GATES; the workflow file classifies `harness`, so the fix is legal in
any phase, and it changes the gated tree, so the gates run again. If
PortableGit cannot be made to work, the fallback is the release's
installer run silently from a step that is not `bash` (a running shell
cannot replace itself), with `sha256` changed to its digest (C-2) and
the reason in `## Notes`. If neither works, stop and say so rather than
comparing loosely.

**C-5. ci-local's rule.** A workflow whose first line is exactly

    # ci-local: not replayed (<reason>)

(`<reason>` one or more characters; one trailing carriage return
ignored) is dropped by `workflow_files` before the `pull_request` test,
with

    note: not running selftest-windows.yml: not replayed (<reason>)

on stderr, as the pull-request rule already drops a workflow. The marker
on any other line means nothing. Replaying the job locally would run a
subset of what the `gates.yml` step already runs, and a download.

**C-6. Oracle partition.** AC-1, AC-2 and AC-5 are **mechanical**: pin
them exactly. The versions and the digest of AC-3 and AC-4 are
**settled**: read them out of C-2; do not re-measure them in a test, and
do not pin the real file's values in an assertion, or the suite goes red
on the day the user updates Git and the record together.

**C-7. How the suites reach it.** Both suites ship to consumers, and CI
runs them on Ubuntu, so:

- **A "shell reporting a version" is a directory of stubs first on
  `PATH`**: `git` (answers `--version`), `uname` (answers `-s` and
  `-r`), `bash`. `HARNESS-163`'s block in `doctor.test.sh` (line 1017
  on) stubs `date` and `stat` the same way. The `bash` stub answers
  `--version` and hands every other call to the real shell, because
  plain `doctor.sh` runs `bash -n` on the hooks; and the suite starts
  `doctor.sh` by the real shell's path (`"$BASH"`), since `bash` on
  `PATH` is now the stub. `uname -s` is stubbed in every case, MSYS and
  not, so each case means the same on Ubuntu and on Windows.
- **The record in a fixture is the fixture's own file.** `make_fixture`
  copies `paths.conf`, `phases.conf` and `models.conf` and nothing else
  from `.claude/harness/`, so no existing fixture holds a
  `git-bash.conf` and no existing `doctor.sh` run in any suite gains a
  row.
- **An assertion over the real `selftest-windows.yml` or the real
  `git-bash.conf` goes through `left_pin`** (`_lib.sh` line 680), with
  the reading `left_reading "$REPO_ROOT" HARNESS-166`. A refresh ships
  neither file, a consumer's workflows are its own, and the floor is
  measured here: `left_pin` executes exactly one assertion on every
  reading and judges only the `template` one. The constant holding the
  id lives in the suite that uses it; `_lib.sh` is not written, because
  a change there selects every suite. What goes through it: C-1's shape
  check of the real file; C-1's six rows, run on the line taken from the
  real file; the real record's shape (the four names once each, a
  non-empty value, 64 hex digits for `sha256`); "the workflows whose
  first line is the marker are exactly `selftest-windows.yml`"; and
  "`ci-local.sh --dry-run` prints exactly the steps of `gates.yml` then
  `boundaries.yml`", derived as line 40 to 60 derives them and compared
  both ways, which is AC-5's "same steps, in the same order, as on the
  base".
- **The controls run on fixtures** and are plain assertions on every
  reading: a project fixture with a marked workflow beside `gates.yml`
  (dropped, and the note printed); the same with the marker deleted (its
  steps appear in `--dry-run`); with the marker on line 2 (not honoured);
  with the marker on a copy of `gates.yml` (the marked-set check names
  it). C-1's shape check is a function of a file path, so AC-1's two
  controls run it on fixture files the suite writes itself from C-1's
  text, not on copies of the real file, which a consumer does not have.
- `doctor.test.sh` holds the `--git-bash`, plain-row and
  `--verify-sha256` cases; `ci-local.test.sh` holds everything about the
  workflow file and the marker.

**C-8. Baselines RED reads out.**

- `bash scripts/ci-local.sh --dry-run` at `38f5a34`, stdout, six lines:
  `bash scripts/selftest.sh --ci`; `FORCE_COLOR=1 CLICOLOR_FORCE=1
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=color.ui GIT_CONFIG_VALUE_0=always
  bash scripts/selftest.sh`; `bash scripts/gates.sh --list`; `bash
  scripts/gates.sh --audit`; `bash scripts/gates.sh`; `bash
  scripts/check-boundaries.sh origin/main`.
- Floors today: `ci-local` 52, `doctor` 275 (`floors.conf` lines 44 and
  47, `floors.test.sh` lines 146 and 149). `sigpipe`'s count does not
  change.
- `sigpipe.test.sh` lines 580 to 582 pin three addresses this story
  moves: `scripts/ci-local.sh:208:dirty="$(git status`,
  `scripts/doctor.sh:68:v="$(grep` and
  `scripts/doctor.sh:248:BOOTSTRAPPED="$(grep`.
- `.claude/harness/VERSION` is `186 (2026-12-25)`.

**C-9. Callers, searched on 2026-12-25 across `scripts/`, `.claude/`,
`.github/`, `README.md` and `CLAUDE.md`.** RED's handoff states that it
checked this list against the tree.

*`doctor.sh`: two options, and one row on some machines.*

- No script reads `doctor.sh`'s output. `gates.sh` 1458 and
  `refresh-harness.sh` 530 print its name; `phase.sh` 77, `selftest.sh`
  114, `task.sh` 10 and `phase-guard.sh` 77 and 122 mention it.
- `.claude/settings.json` 7 allows `Bash(bash scripts/doctor.sh:*)`,
  which covers both options. `.claude/commands/setup-environment.md` 3
  and 7 run it plain and read the output: no change.
- `doctor.test.sh`: every existing run is in a fixture with no record
  (`doctor`, `run_doctor`, `run_doctor_eof`, `h138_doctor`,
  `h162_doctor`, `h163_doctor`).
- `_lib.sh` 395, `doctor_golden`: reads the `Project toolchain` and
  `Test discovery` sections only.
- `worktree.test.sh` 348 to 407: fixture runs that assert exit 0 or 1
  and the `worktree` row. No record in those fixtures.
- `gates.test.sh` 1596 to 1620: the text constraints in C-3.
- `sigpipe.test.sh` 581 and 582, and the two tree guards, which scan
  `doctor.sh` and `ci-local.sh`: **must change** (the two addresses).
- `settings.test.sh` 829 and 911 and `story.test.sh` 493 quote README
  and CLAUDE.md lines that name `doctor.sh`; those lines do not change.
- No suite runs `$REPO_ROOT/scripts/doctor.sh` against the real tree.
- Documents that describe it: `README.md` 33, 65, 84, 201, 289, 365,
  378, 498, 544; `CLAUDE.md` 119; `quality-gates/SKILL.md` 306, 314,
  509; `parallel-stories/SKILL.md` 20, 62; the stack-profile
  references. None lists its rows. No change.

*`workflow_files`, and the list of workflows.*

- `scripts/ci-local.sh`: defined at 89, called once, at 173. Its header
  (line 8, "The two workflows ... are five bash commands") is GREEN's to
  bring up to date. Line 208 is the pinned address: **`sigpipe.test.sh`
  580 must change.**
- `ci-local.test.sh`: 17 (`WF`), 40 to 60 (the derivation, from
  `gates.yml` and `boundaries.yml` by name), and fixtures from 69 on.
- `scripts/doctor.sh` 283 to 363 reads every `*.yml`: `wf_all`, and the
  `--ci` schedule rule. The new file names `scripts/selftest.sh` on
  lines that are not comments and has no `schedule:`; `gates.yml` has
  both, so the row stays `ok`. RED confirms it with `bash
  scripts/doctor.sh` once the file exists, or says who does.
- `scripts/selftest-needed.sh`: a workflow is a harness path. A new one
  is placed by the suite that names it, else it selects every suite.
- `scripts/refresh-harness.sh` 30 and 517 leave `.github/workflows/`
  alone; 307 and 441 list the single files it ships from
  `.claude/harness/`, and `git-bash.conf` is not added (decision D-6).
  `refresh.test.sh` 32 to 172 asserts workflows untouched.
- `proven-tree.test.sh` 35 and `lib.test.sh` 32 name `gates.yml` only.
  `sigpipe.test.sh` 527 and `grep-count.test.sh` 271 are comments.
- Documents: `README.md` 396 to 420 ("Two required jobs") and 447 ("the
  two CI jobs") **must change** (one bullet, one line). `README.md` 514,
  `tdd-cycle/SKILL.md` 172 and `gates.yml`'s own comments (180, "globs
  `*.yml`") do not. `CLAUDE.md` is not written (decision D-5).

*`.claude/harness/*.conf`.* `doctor.sh` 241 to 245 checks five named
files; `git-bash.conf` is not added, since a consumer has none.
`_lib.sh` 132 to 134 and `selftest-needed.sh`'s rule for the three
fixture confs name three files. `.claude/state/README.md` lists state
files only.

**C-10. What GREEN writes beyond the code, in the same commit.**

- `sigpipe.test.sh` 580 to 582: the three addresses, to wherever the
  three lines now are. `bash scripts/selftest.sh sigpipe` says whether
  they are right (`C-5 freshness: all twelve status-discarded lines are
  still where this suite says they are`). This is `HARNESS-163`'s
  arrangement: the suite classifies `harness`, and only GREEN knows the
  numbers.
- `floors.conf` and the table in `floors.test.sh`: `ci-local` and
  `doctor`, raised to the counts the suites execute, in both files.
  *(Amended in RED, 2026-12-25: RED raised both, `ci-local` 52 to 78 and
  `doctor` 275 to 303, the counts the suites execute. GREEN confirms them
  and changes neither.)*
- `.claude/harness/VERSION`: `187` with the date, or the next free
  number if another release landed first.
- `README.md`: under `## CI`, one bullet for `selftest-windows.yml`
  (this repository's own, public only, not a required job, delete it
  and `git-bash.conf` in your bootstrap story), and line 447.

**C-11. A marked workflow is not CI's self-test** (added on the return to
RED, R-1). In plain `doctor.sh`'s `Continuous integration` block, a workflow
whose first line is C-5's marker (same rule, trailing carriage return aside)
counts for nothing: it is left out of the text searched for the three script
names, and out of the files the `--ci` schedule check reads. So a
`gates.yml` without a self-test step beside a marked workflow naming
`scripts/selftest.sh` gives `  MISSING  ci           no workflow runs
scripts/selftest.sh` (one line). A marker that is not exactly line 1 has no
effect. If every workflow is marked, all three rows are `MISSING`, and
nothing waits on standard input. This repository's own row stays `ok`.

## Deferred verifications

No result is written in this section before its phase runs it. Until
then it holds no fenced block and no line indented by four spaces: block
3h of `check-boundaries.sh` reads either as a result.

**DV-1. A known Windows-only failure is caught.** After this story's
pull request is open, a branch `probe/HARNESS-166-038` is cut from the
story branch's head, and HARNESS-038's fix is taken out of
`.claude/tests/phase-guard.test.sh` and `.claude/tests/worktree.test.sh`:
`git diff 00f6a7e~1 00f6a7e -- .claude/tests/phase-guard.test.sh
.claude/tests/worktree.test.sh | git apply -R` (at `38f5a34`, `git apply
-R --check` on that diff exits 0). If it no longer applies, the one line
`_same_dir() { [ "$1" = "$2" ] || [ "$1" -ef "$2" ]; }` (line 1366 and
line 200 today) becomes `_same_dir() { [ "$1" = "$2" ]; }` in both. Either
way the two suites execute as many assertions as before, so no floor
moves. The branch is pushed and a draft pull request opened against
`main`. It has its own number, so its concurrency groups are its own and
the story's pull request is not disturbed. On that pull request
`selftest-windows` **must** fail, and its log **must** show `FAIL` lines
in `phase-guard` (`B shares A's .git`) and in `worktree` (`shares the
main checkout's .git`); the Ubuntu `gates` job **must** pass on the same
commit. Its `boundaries` check is not read: the branch changes test
files outside a cycle. If the Windows job passes, it does not stand in
for the local run: HARNESS-167 is not started, and that is put to the
user. The pull request is closed unmerged and the branch deleted. RED,
GREEN and GATES cannot run this: it needs the workflow on a pushed
branch with a pull request. **Owner: REVIEW.** Paste both jobs'
conclusions with their run URLs, the `FAIL` lines, and the line showing
the pull request closed.

*Result, REVIEW, 2026-12-26: passed.* On commit 341c3ef the Windows job failed and the Ubuntu job passed. `guard-equiv` failed too, because it runs the `phase-guard` suite. The branch is deleted.

```
selftest-windows  failure  https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51882227419
gates             success  https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51882227405
    FAIL B shares A's .git
         expected: /tmp/tmp.xDNfboFnWM/.git
         actual:   /c/Users/runneradmin/AppData/Local/Temp/tmp.xDNfboFnWM/.git
    FAIL W shares A's .git
         expected: /tmp/tmp.xDNfboFnWM/.git
         actual:   /c/Users/runneradmin/AppData/Local/Temp/tmp.xDNfboFnWM/.git
    FAIL a: shares the main checkout's .git
         expected: /tmp/tmp.ENcEKw4oKs/.git
         actual:   /c/Users/runneradmin/AppData/Local/Temp/tmp.ENcEKw4oKs/.git
    FAIL b: shares the main checkout's .git
         expected: /tmp/tmp.ENcEKw4oKs/.git
         actual:   /c/Users/runneradmin/AppData/Local/Temp/tmp.ENcEKw4oKs/.git
guard-equiv: 451 passed, 2 failed
phase-guard: 542 passed, 2 failed
worktree: 71 passed, 2 failed
3 of 17 harness suite(s) FAILED.
PR 262: CLOSED, mergedAt null, closed 2026-12-26T02:29:54Z
```

**DV-2. The defect put back.** With `gb_same` made to succeed whatever
it is given, AC-3's control (the bash `5.2.37` fixture) **must** fail in
two assertions, the one on exit 1 and the one on the `STALE` row naming
both values, and its other half (the record changed to `5.2.37`, exit
0) **must** stay green. The mutated script prints the `ok` row, which
holds neither `STALE` nor `found`, so the row assertion cannot be met by
the wording surviving. RED cannot run this: there is no comparison to
mutate. **Owner: GATES.**
`bash scripts/mutate.sh scripts/doctor.sh 's/^gb_same() { \[ "\$1" = "\$2" \]; }$/gb_same() { return 0; }/' -- bash scripts/selftest.sh doctor`
(the expression was run at planning on a file holding C-3's line and
changed it; `mutate.sh` exits 3 if it matches nothing). Paste the
failing assertions and the restore line here.

*Result, GATES, 2026-12-25: passed.* Both named assertions failed, and the control's other half (the record changed to 5.2.37) is not among the failures. Eight more failed because they rest on the same comparison.

```
=== mutate: scripts/doctor.sh (1 line(s) changed by s/^gb_same() { \[ "\$1" = "\$2" \]; }$/gb_same() { return 0; }/) ===
    FAIL HARNESS-166 AC-3: bash 5.2.37 against a record of 5.3.15 exits 1
    FAIL HARNESS-166 AC-3: bash 5.2.37 against a record of 5.3.15 prints the STALE row naming both, and the hint
    FAIL HARNESS-166 AC-3: another git: its STALE row, exit 1
    FAIL HARNESS-166 AC-3: another msys: its STALE row, exit 1
    FAIL HARNESS-166 AC-3: three tools that print nothing: found none, three rows in order, one hint, exit 1
    FAIL HARNESS-166 AC-4: two names differ: two STALE rows and the hint, counted once, exit 1
    FAIL HARNESS-166 AC-4: the same shell and record, but not MSYS: no row, nothing counted, exit 0
    FAIL HARNESS-166 AC-4: the same shell and record, but BOOTSTRAPPED=yes: no row, nothing counted, exit 0
    FAIL HARNESS-166 AC-4: the same shell and record, but no record: no row, nothing counted, exit 0
    FAIL HARNESS-166 AC-4: another file: the MISMATCH row naming both digests, exit 1
doctor: 293 passed, 10 failed
FAIL doctor  did 293 units of work, below the floor of 303 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_doctor.sh.20261225T234801Z.666.bak) ===

One of them in full:

    FAIL HARNESS-166 AC-3: bash 5.2.37 against a record of 5.3.15 prints the STALE row naming both, and the hint
         expected:   STALE    git-bash     recorded bash 5.3.15, found 5.2.37
                        the Windows CI job installs the recorded one: update .claude/harness/git-bash.conf to this machine, or run the self-test locally before a PR
         actual:     ok       git-bash     git 9.9.9.windows.9, bash 5.3.15, msys 8.8.8, as recorded
```

**DV-3. The job and the local run agree, and what the job costs.** This
story still makes the local run (`SELFTEST_JOBS=4 bash
scripts/selftest.sh --changed`), as the procedure says today. On the
first run of `selftest-windows` on this story's own pull request: the
`The shell is the recorded one` step **must** print C-3's `ok` row; the
job's `selftest: --changed` header **must** name the suites the local
run's header names; and each suite's `<name>: N passed, M failed` line
**must** equal the local run's, suite for suite. A difference in any of
the three is a finding put to the user before HARNESS-167 starts, not
something to explain away. Also recorded, with nothing required of
them: the `command -v`, `uname -s` and `core.autocrlf` lines of that
step beside the user's (`/usr/bin/bash`, `/mingw64/bin/git`,
`MINGW64_NT-10.0-26300`, `true`); and the job's wall time beside the
Ubuntu job's and the local run's. A wall time above 135 minutes, within
10% of the bound, is a finding. No earlier phase can run the job.
**Owner: REVIEW.** Paste the two headers, the two suite summaries, the
`ok` row and the three durations.

*Result, REVIEW, 2026-12-26: passed.* First run of the job on this story's pull request (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51882186864, commit 2d02906). The `ok` row is there, both headers are the same line, and the 16 suite summaries are the same, compared with `diff`. The shell lines differ from the user's only in the Windows build in `uname -s`.

```
job header:   selftest: --changed — 16 of 38 suite(s) selected: ci-local doctor floors grep-count host-load lib phase phase-guard procedure run-queue selftest-needed settings shipped-docs sigpipe story worktree
local header: selftest: --changed — 16 of 38 suite(s) selected: ci-local doctor floors grep-count host-load lib phase phase-guard procedure run-queue selftest-needed settings shipped-docs sigpipe story worktree

the shell step:
/usr/bin/bash
/mingw64/bin/git
MINGW64_NT-10.0-26100
file:D:/a/_temp/portable-git/etc/gitconfig	true
  ok       git-bash     git 2.55.0.windows.5, bash 5.3.15, msys 3.6.10, as recorded

job suites:
ci-local: 78 passed, 0 failed
doctor: 306 passed, 0 failed
floors: 9 passed, 0 failed
grep-count: 38 passed, 0 failed
host-load: 72 passed, 0 failed
lib: 356 passed, 0 failed
phase-guard: 544 passed, 0 failed
phase: 159 passed, 0 failed
procedure: 786 passed, 0 failed
run-queue: 1048 passed, 0 failed
selftest-needed: 1581 passed, 0 failed
settings: 111 passed, 0 failed
shipped-docs: 27 passed, 0 failed
sigpipe: 91 passed, 0 failed
story: 103 passed, 0 failed
worktree: 73 passed, 0 failed

local suites:
ci-local: 78 passed, 0 failed
doctor: 306 passed, 0 failed
floors: 9 passed, 0 failed
grep-count: 38 passed, 0 failed
host-load: 72 passed, 0 failed
lib: 356 passed, 0 failed
phase-guard: 544 passed, 0 failed
phase: 159 passed, 0 failed
procedure: 786 passed, 0 failed
run-queue: 1048 passed, 0 failed
selftest-needed: 1581 passed, 0 failed
settings: 111 passed, 0 failed
shipped-docs: 27 passed, 0 failed
sigpipe: 91 passed, 0 failed
story: 103 passed, 0 failed
worktree: 73 passed, 0 failed

durations: Windows job 603 s (its self-test step 580 s, the install 11 s); Ubuntu gates job 146 s, all 38 suites; local run 396 s
```

**DV-4. The marker rule, against the real file.** With line 1 deleted
from the real `.github/workflows/selftest-windows.yml`, the `ci-local`
suite **must** fail in the assertion that the marked workflows are
exactly `selftest-windows.yml` and in the assertion that `--dry-run`
prints exactly the steps of `gates.yml` and `boundaries.yml`. The suite
only ever runs the real tree's `ci-local.sh` with `--dry-run`, so the
mutated run starts no step. RED cannot run this: the file does not
exist. **Owner: GATES.**
`bash scripts/mutate.sh .github/workflows/selftest-windows.yml '1d' -- bash scripts/selftest.sh ci-local`.
Paste the failing assertions and the restore line here.

*Result, GATES, 2026-12-25: passed.* Both named assertions failed, and the workflow-shape one with them, since it reads line 1.

```
=== mutate: .github/workflows/selftest-windows.yml (1 line(s) changed by 1d) ===
    FAIL HARNESS-166 AC-1: selftest-windows.yml deviates from C-1 nowhere
    FAIL HARNESS-166 AC-5: the workflows whose first line is the marker are exactly selftest-windows.yml
    FAIL HARNESS-166 AC-5: ci-local.sh --dry-run prints exactly the steps of gates.yml then boundaries.yml, and the note for the marked one
ci-local: 75 passed, 3 failed
FAIL ci-local  did 75 units of work, below the floor of 78 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.github_workflows_selftest-windows.yml.20261225T234922Z.6275.bak) ===

One of them in full:

    FAIL HARNESS-166 AC-5: the workflows whose first line is the marker are exactly selftest-windows.yml
         expected: selftest-windows.yml
         actual:   
    FAIL HARNESS-166 AC-5: ci-local.sh --dry-run prints exactly the steps of gates.yml then boundaries.yml, and the note for the marked one
```

**Who runs the two REVIEW entries, and when.** `/complete-story` ends
its work at the open pull request. DV-1 and DV-3 start there: the
session that opened the pull request opens the probe and waits for both
Windows runs with one background `gh run watch` each, if it is still
running; otherwise the next session on this story does, with the story
at REVIEW. Both results go into this section in **one** commit to the
story's branch that changes this file only, made after the story's
first Windows run has ended, because a push cancels a run in flight and
starts all three workflows again. At the REVIEW commit block 3h is
satisfied by DV-2's and DV-4's pasted blocks, as it reads the section
as a whole, so the pull request opens green with DV-1 and DV-3 empty.
That is this story's to keep honest: REVIEW → DONE does not close it
while either holds no result, and the user is told the pull request is
not ready to merge until that commit is on it. If HARNESS-175 lands
first, `boundaries` is red on this pull request from the moment it
opens until that commit; that is the rule working, not a failure to
fix.

Budget (`rules.md`, "Mutation work per story"): DV-2 is the one "defect
put back". DV-4 is the probe against a real line of the tree that a
story changing a rule over the tree owes. DV-1 is the probe against the
real runner that the brief for this story requires, run once. DV-3
costs nothing the story does not run anyway. What RED owes for a test
that passes on arrival is RED's, by the law, and is not listed here.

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
- PLANNED (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. Re-planned against `38f5a34`. The user's answers matched what it had written, so the orchestrator (Opus 5.6, `claude-opus-5-6`) closed the open-question wording itself, with no second dispatch; no criterion's demand and no contract block changed.
- RED (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- GREEN (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW round 1 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.
- RED, return R-1 (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- GREEN after R-1 (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports.
- DIFF-REVIEW round 2 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.

## Out of scope

- **Making the local run optional.** HARNESS-167, after DV-1 and DV-3.
- **Making the check required to merge.** A repository setting; see
  Context and HARNESS-167.
- **`gates.yml` and `boundaries.yml`.** Not touched (AC-2), so neither
  gains a `permissions:` block here.
- **Consumers.** Their Windows minutes are billed. A refresh ships
  neither the workflow nor `git-bash.conf`. A project cloned from this
  repository after this release does carry both: the job runs only on a
  public repository, the `doctor` row stops at `BOOTSTRAPPED=yes`, and
  the README tells the bootstrap story to delete both.
- **`selftest.sh --changed`'s exit status when it selects nothing.** It
  stays 1; the job asks `selftest-needed.sh` first.
- **The colour-forced run, `--list`, `--audit` and `gates.sh`** on
  Windows. The job is the self-test and nothing else.
- **Making the suites faster on Windows.**
- **Caching the download.**

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All at the level of the script or file itself, on fixtures; nothing needs a
runner. Titles begin `HARNESS-166 AC-<n>`.

| AC | Suite | What is asserted | Assertions |
|---|---|---|---|
| AC-1 | `ci-local` | `h166_shape`, a function of a file path, finds no deviation from C-1 in the real workflow (`left_pin`) | 1 |
| AC-1 | `ci-local` | controls: the same check on C-1's text written by the suite, as it is and with one thing changed (`--ci`, a `paths:` filter, and eleven more) | 14 |
| AC-1 | `ci-local` | the `run:` line taken from the real workflow, against stubs: C-1's six rows, exit status and what ran in one comparison (`left_pin`) | 6 |
| AC-2 | none | a `git diff` at GATES; no test, by the story | 0 |
| AC-3 | `doctor` | `--git-bash`: the 5.2.37 control both ways (exit and row apart), each name differing, three tools printing nothing, a match off MSYS, exit 2 for each missing line and for no record | 11 |
| AC-3 | `doctor` | the real record's shape, never its values (`left_pin`) | 1 |
| AC-4 | `doctor` | the plain row: ok, STALE counted once, a missing line; and no row off MSYS, with `BOOTSTRAPPED=yes`, with no record | 6 |
| AC-4 | `doctor` | `--verify-sha256`: match, mismatch, capitals, a backslash in the path, `shasum` only, five exit-2 cases | 10 |
| AC-5 | `ci-local` | the real tree: the marked set, and `--dry-run` being `gates.yml` then `boundaries.yml` plus the note (`left_pin`) | 2 |
| AC-5 | `ci-local` | a fixture of eleven workflows, four marked and six near misses: whole stdout, whole stderr; then the marker on `gates.yml` | 3 |
| C-11 (R-1) | `doctor` | a marked workflow is not CI's self-test: the missing step, the `--ci` schedule check, every workflow marked | 3 |

Floors, in both files: `ci-local` 52 to 78, `doctor` 275 to 303, then 306 (R-1).

## Handoff: RED -> GREEN

**State.** 40 new assertions fail, 14 pass (all 14 are controls of a check
that lives in the suite). No existing assertion changed. RED ran on the model
Opus 5.6 (`claude-opus-5-6`).

**Commands**, run in this order on the final tree, each `fresh` under
`bash scripts/attest.sh check -- <same words>`:

| Command | Exit | `last:` | Log under `.claude/state/attest-logs/` |
|---|---|---|---|
| `bash scripts/selftest.sh ci-local doctor floors` | 1 | `2 of 3 harness suite(s) FAILED.` | `20261225T232035Z.16941.log` |
| `bash scripts/selftest.sh sigpipe grep-count shipped-docs` | 0 | `3 harness suite(s) passed.` | `20261225T232237Z.1936.log` |
| `bash scripts/gates.sh --fast` | 0 | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20261225T232532Z.14548.log` |

The gates cannot be red here: every gate in this repository is unconfigured.
`ci-local: 66 passed, 12 failed`, `doctor: 275 passed, 28 failed`,
`floors: 9 passed, 0 failed`. The runner also says both suites are below
their floors, which count passes; that ends with GREEN.

**Every failing assertion**, from the first log:

```
FAIL HARNESS-166 AC-1: selftest-windows.yml deviates from C-1 nowhere
FAIL HARNESS-166 AC-1: no base ref: every suite
FAIL HARNESS-166 AC-1: run: the changed suites against the base, and a pass passes
FAIL HARNESS-166 AC-1: run: a failing suite fails the step
FAIL HARNESS-166 AC-1: skip: the step passes and no suite runs
FAIL HARNESS-166 AC-1: a usage error (2) fails the step and no suite runs
FAIL HARNESS-166 AC-1: a killed selftest-needed.sh (141) fails the step and no suite runs
FAIL HARNESS-166 AC-5: the workflows whose first line is the marker are exactly selftest-windows.yml
FAIL HARNESS-166 AC-5: ci-local.sh --dry-run prints exactly the steps of gates.yml then boundaries.yml, and the note for the marked one
FAIL HARNESS-166 AC-5: the marked workflows' steps are not listed; with the marker deleted, on line 2, or not exactly it, they are
FAIL HARNESS-166 AC-5: each marked workflow is named on stderr with its reason, before its triggers are read, and nothing else is
FAIL HARNESS-166 AC-5 control: the marker on a copy of gates.yml: the marked-set check names it, and ci-local.sh drops the same files
FAIL HARNESS-166 AC-3: bash 5.2.37 against a record of 5.3.15 exits 1
FAIL HARNESS-166 AC-3: bash 5.2.37 against a record of 5.3.15 prints the STALE row naming both, and the hint
FAIL HARNESS-166 AC-3: the same shell with the record changed to 5.2.37: the ok row, exit 0
FAIL HARNESS-166 AC-3: a match off MSYS, the record CRLF and with no sha256 line: the ok row, exit 0
FAIL HARNESS-166 AC-3: another git: its STALE row, exit 1
FAIL HARNESS-166 AC-3: another msys: its STALE row, exit 1
FAIL HARNESS-166 AC-3: three tools that print nothing: found none, three rows in order, one hint, exit 1
FAIL HARNESS-166 AC-3: a record with no git line: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-3: a record with no bash line: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-3: a record with no msys line: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-3: no record: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-4: a match: the ok row under bash ver, nothing counted, exit 0
FAIL HARNESS-166 AC-4: a record with no bash line: one STALE row saying so, counted, exit 1
FAIL HARNESS-166 AC-4: two names differ: two STALE rows and the hint, counted once, exit 1
FAIL HARNESS-166 AC-4: the same shell and record, but not MSYS: no row, nothing counted, exit 0
FAIL HARNESS-166 AC-4: the same shell and record, but BOOTSTRAPPED=yes: no row, nothing counted, exit 0
FAIL HARNESS-166 AC-4: the same shell and record, but no record: no row, nothing counted, exit 0
FAIL HARNESS-166 AC-4: the recorded download: the ok row, exit 0
FAIL HARNESS-166 AC-4: another file: the MISMATCH row naming both digests, exit 1
FAIL HARNESS-166 AC-4: the digest recorded in capitals: the ok row, exit 0
FAIL HARNESS-166 AC-4: a path with a backslash in it: the ok row, exit 0
FAIL HARNESS-166 AC-4: --verify-sha256 with no file: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-4: --verify-sha256 of a file that is not there: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-4: a record with no sha256 line: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-4: --verify-sha256 and no record: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-4: nothing to hash with: exit 2, nothing on stdout, one line on stderr
FAIL HARNESS-166 AC-4: no sha256sum but a shasum: the ok row, exit 0
FAIL HARNESS-166 AC-3: the real git-bash.conf has git, bash, msys and sha256 once each, a value for each, 64 hex digits for the last
```

Why these are the right failures: the workflow and the record do not exist,
`ci-local.sh` has no marker rule, and `doctor.sh` ignores its arguments, so
`--git-bash` prints the ordinary report and exits 0. Verbatim, one of each:

```
    FAIL HARNESS-166 AC-1: selftest-windows.yml deviates from C-1 nowhere
         expected: 
         actual:   no such file
    FAIL HARNESS-166 AC-1: a usage error (2) fails the step and no suite runs
         expected: exit 1, ran [selftest-needed.sh origin/main]
         actual:   exit 0, ran
    FAIL HARNESS-166 AC-5: each marked workflow is named on stderr with its reason, before its triggers are read, and nothing else is
         expected: note: not running m-crlf.yml: not replayed (why)
         note: not running m-paren.yml: not replayed (why (and how))
         note: not running m-plain.yml: not replayed (why)
         note: not running m-push.yml: not replayed (why)
         actual:   note: not running m-push.yml: it does not trigger on pull_request
    FAIL HARNESS-166 AC-3: bash 5.2.37 against a record of 5.3.15 exits 1
         expected: 1
         actual:   0
    FAIL HARNESS-166 AC-3: no record: exit 2, nothing on stdout, one line on stderr
         expected: exit 2, stdout [], 1 line(s) on stderr
         actual:   exit 0, stdout [Harness prerequisites
           ok       git          /tmp/tmp.pSdxm], 0 line(s) on stderr
    FAIL HARNESS-166 AC-4: a match: the ok row under bash ver, nothing counted, exit 0
         expected:   ok       git-bash     git 9.9.9.windows.9, bash 5.3.15, msys 8.8.8, as recorded
         counted 0, exit 0
         actual:   counted 0, exit 0
    FAIL HARNESS-166 AC-4: a record with no bash line: one STALE row saying so, counted, exit 1
```

**What the tests pin.**

- `.github/workflows/selftest-windows.yml`: C-1, line 1 exactly, and the
  extra bullet RED added to C-1. The job's lines and the third step are
  compared with C-1's two-space indentation.
- `.claude/harness/git-bash.conf`: the four names in C-2's order, once each.
- `doctor.sh --git-bash`: whole stdout, empty stderr, exit 0 or 1; or exit
  2, empty stdout, exactly one line on stderr.
- Plain `doctor.sh`: the rows are the only lines between `bash ver` and
  `harness ver`; `1 thing(s) missing.` however many names differ.
- `doctor.sh --verify-sha256 <file>`: the same, with C-3's rows.
- `ci-local.sh`: whole stdout and whole stderr of `--dry-run`.

Not pinned: the wording of the exit-2 lines, a record with an empty value,
which name is given when two lines are missing, a workflow step besides the
four, the download URL, and how the code is arranged (but keep `gb_same` as
C-3 writes it: DV-2's expression matches that line).

**Passed on arrival: 14.** The `HARNESS-166 AC-1 control:` assertions. They
judge `h166_shape`, which is in the suite, so no production line exists to
mutate; they earn each other. C-1's own text gives no deviation, and each of
thirteen altered copies gives exactly the line expected of it, so a check
that always complained or never did would fail. GREEN has to see all 14 still
pass. No `mutate.sh` run was owed or made; `mutate.sh --check` is clean.

**Controls inside assertions that are red now, for GREEN to confirm.** The
"prints nothing" and "still replayed" cases hold today, so each is compared
together with something that does not. RED measured them on a throwaway clone
holding a reference implementation, since deleted: `ci-local: 78 passed, 0
failed`, `doctor: 303 passed, 0 failed`, and with one condition dropped:

| Dropped in the clone | Expected and measured to fail |
|---|---|
| the MSYS condition | `... but not MSYS: no row ...`, only that (`doctor` 302 passed, 1 failed) |
| the `BOOTSTRAPPED` condition | `... but BOOTSTRAPPED=yes: no row ...`, only that (302, 1) |
| hashing from stdin (`sha256sum "$2"` instead) | `a path with a backslash in it`, only that (302, 1) |
| "first line only" for the marker | the three AC-5 fixture assertions (`ci-local` 75, 3) |
| the exact `(<reason>)` form | the same three (75, 3) |

In the same clone `doctor.sh` on this tree kept its `ok ... ci` row with the
new workflow present, printed the `ok git-bash` row for C-2's record on this
machine, and `--git-bash` exited 0.

**Declined.** DV-1, DV-2, DV-3 and DV-4 were not run, here or in the clone.
DV-2 and DV-4 need the implementation and are GATES's; DV-1 and DV-3 need the
job on a pull request and are REVIEW's. By reading, DV-2 turns more than its
two assertions red: also `another git`, `another msys`, `three tools`, `two
names differ` and the three `no row` ones. AC-2 has no test; its diff is
pasted in `## Notes` at GATES.

**C-9 checked against the tree.** The list holds; nothing reads
`doctor.sh`'s output that it does not name. It leaves out four mentions, none
needing a change: `procedure.md` 307, `project.conf` 100 and 121,
`quality-gates/reference/configuring.md` 42, and `gates.yml`'s comments at
180 and 212. The three `sigpipe.test.sh` addresses (580 to 582) are right
today. C-8's six `--dry-run` lines were reproduced.

**Contract amended, in place:** C-1 (nothing may let a step's failure
through, and how the check reads the blocks), C-3 (hash the bytes from stdin:
a path with a backslash, which `$RUNNER_TEMP` is on a Windows runner, makes
`sha256sum FILE` print a digest beginning with a backslash, and the job would
have refused the right download), C-10 (RED raised the floors).

**For GREEN.**

1. Write the workflow from C-1 and the record from C-2, with their comments.
2. `doctor.sh`: the options before the first `printf`, the row under `bash
   ver`. `BOOTSTRAPPED` is read at line 248 and the row needs it earlier; a
   CRLF `BOOTSTRAPPED=yes` must count as yes.
3. `ci-local.sh`: the marker rule before the `pull_request` test in
   `workflow_files`; bring its header up to date.
4. `sigpipe.test.sh` 580 to 582, `VERSION`, `README.md`, as C-10 says. If
   the `BOOTSTRAPPED` read moves instead of being copied, its address moves
   with it.
5. `bash scripts/selftest.sh ci-local doctor floors sigpipe grep-count gates`:
   `gates` holds the text constraints on `doctor.sh`.

**Files RED touched:** `.claude/tests/ci-local.test.sh`,
`.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh`, and this file.

### GREEN

Run on the model Opus 5.6 (`claude-opus-5-6`), 2026-12-25. Both suites
execute what the floors say: `ci-local: 78 passed, 0 failed`, `doctor: 303
passed, 0 failed`. The closing runs are recorded by `attest.sh`; the dispatch
reported their words and results.

**One contract mechanism did not hold, and the workflow departs from C-1's
text there.** C-1 unpacks to `$RUNNER_TEMP/recorded-git`, beside the download
`$RUNNER_TEMP/recorded-git.exe`. MSYS `cygpath` answers a name with the `.exe`
on it when only that file exists, so the archive would have been told to
unpack into its own path. Measured here, the same call twice, `rt` standing in
for `$RUNNER_TEMP`:

```
with recorded-git.exe there:  ...\rt\recorded-git.exe
without it:                   ...\rt\recorded-git
```

The directory is now `portable-git`, in the three lines that name it. The
shape check reads the download's name and not the directory's, so no test
moves; C-1's block still shows the old name. The install step's own lines were
then run as Actions runs them (`bash --noprofile --norc -e -o pipefail`), with
a stand-in for `curl` that writes a small script, in a scratch copy of the
tree. Recorded bytes: verified, run with `-o...\rt\portable-git -y`, exit 0.
Wrong bytes: the `MISMATCH` row, exit 1, and the download never ran. The
archive itself has not been seen to unpack; that is still the first run's.

**Controls, against the shipped scripts.** This machine, this tree:

```
$ bash scripts/doctor.sh --git-bash            (exit 0)
  ok       git-bash     git 2.55.0.windows.5, bash 5.3.15, msys 3.6.10, as recorded
$ bash scripts/doctor.sh                       (exit 0; the rows in question)
  ok       bash ver     5.3.15
  ok       git-bash     git 2.55.0.windows.5, bash 5.3.15, msys 3.6.10, as recorded
  ok       harness ver  187 (2026-12-25)
  ok       ci           runs the self-test, the gates and the boundaries check
```

Plain `doctor.sh` in a scratch copy of the tree with one gate command
configured, one condition changed at a time:

```
MSYS, BOOTSTRAPPED=no, record says bash 5.2.37: exit 1, `1 thing(s) missing.`
  STALE    git-bash     recorded bash 5.2.37, found 5.3.15
               the Windows CI job installs the recorded one: update .claude/harness/git-bash.conf to this machine, or run the self-test locally before a PR
same, uname -s Linux: exit 0, 0 line(s) naming git-bash
same, BOOTSTRAPPED=yes: exit 0, 0 line(s) naming git-bash
same, no record: exit 0, 0 line(s) naming git-bash
```

The 14 workflow-shape controls, from `VERBOSE=1 bash
.claude/tests/ci-local.test.sh`:

```
ok   HARNESS-166 AC-1 control: C-1's own text deviates nowhere
ok   HARNESS-166 AC-1 control: --ci in place of --changed is named
ok   HARNESS-166 AC-1 control: a paths: filter is named
ok   HARNESS-166 AC-1 control: any status of selftest-needed.sh let through is named
ok   HARNESS-166 AC-1 control: a missing marker is named
ok   HARNESS-166 AC-1 control: another trigger is named
ok   HARNESS-166 AC-1 control: a wider token is named
ok   HARNESS-166 AC-1 control: another concurrency group is named
ok   HARNESS-166 AC-1 control: a job that also runs on a private repository is named
ok   HARNESS-166 AC-1 control: a shallow checkout is named
ok   HARNESS-166 AC-1 control: a verify line whose failure is swallowed is named
ok   HARNESS-166 AC-1 control: a download run before it is verified is named
ok   HARNESS-166 AC-1 control: a job that never checks its shell is named
ok   HARNESS-166 AC-1 control: a self-test step whose failure does not count is named
```

RED's table of dropped conditions was not repeated: it needs a mutated tree,
and the cases it names pass on the shipped scripts.

**For GATES.** DV-2 will turn one more assertion red than the handoff lists:
`AC-4: another file: the MISMATCH row`. `--verify-sha256` compares through
`gb_same` too, because C-3 makes it the only place a recorded value meets a
found one. `BOOTSTRAPPED` is read once, earlier, not copied; the
`sigpipe.test.sh` addresses are now `ci-local.sh:219`, `doctor.sh:159` and
`doctor.sh:139`. `settings` and `lib` were added to the closing suites: they
read the real `README.md` and `VERSION`.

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


### R-1 (doctor's CI check has no case for a marked workflow)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-25, diff review round 1, finding 1
- What was missing: no test asks what plain `doctor.sh` says when the only
  workflow naming `scripts/selftest.sh` is one marked as not replayed. This
  story adds such a workflow, so the `MISSING ci` row can no longer appear.
- How it was found: the review deleted the self-test lines from `gates.yml`
  in a scratch clone, and `doctor.sh` still printed the `ok ... ci` row.
- What it must assert: C-11.
- What it asserts now: three assertions in `.claude/tests/doctor.test.sh`,
  block `HARNESS-166 C-11: a marked workflow does not count as CI's
  self-test`, after the HARNESS-126 `--ci` cases. Each compares the exit
  status and every whole `ci` row of several runs:
  1. `HARNESS-166 C-11: gates.yml has no self-test step: a marked workflow
     naming scripts/selftest.sh leaves it MISSING, one whose line 1 is not
     the marker does not`: marker on line 1, the same with CRLF, marker on
     line 2, marker with an empty reason.
  2. `HARNESS-166 C-11: the --ci schedule check reads neither the schedule
     nor the --ci of a marked workflow`: with the marker on line 2 the
     schedule still counts.
  3. `HARNESS-166 C-11: every workflow marked: the three MISSING rows, and
     standard input is not read in their place`. Every run gets a line on
     standard input that names the three scripts, so a reader left with no
     file gives wrong rows instead of hanging.
- What earns it: the defect is in the tree, so all three were watched to
  fail. No mutation is owed. The runs that pass today (marker on line 2,
  empty reason) are folded into comparisons that are red. Command: `bash
  scripts/attest.sh -- bash scripts/selftest.sh doctor floors`, exit 1,
  `last:     1 of 2 harness suite(s) FAILED.`, log
  `.claude/state/attest-logs/20261226T015004Z.63.log`:

```
  HARNESS-166 C-11: a marked workflow does not count as CI's self-test
    FAIL HARNESS-166 C-11: gates.yml has no self-test step: a marked workflow naming scripts/selftest.sh leaves it MISSING, one whose line 1 is not the marker does not
         expected: marker on line 1: exit 1
           MISSING  ci           no workflow runs scripts/selftest.sh
         marker on line 1, CRLF: exit 1
           MISSING  ci           no workflow runs scripts/selftest.sh
         marker on line 2: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         marker with no reason: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         actual:   marker on line 1: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         marker on line 1, CRLF: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         marker on line 2: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         marker with no reason: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
    FAIL HARNESS-166 C-11: the --ci schedule check reads neither the schedule nor the --ci of a marked workflow
         expected: schedule in a marked workflow: exit 1
           MISSING  ci           scripts/selftest.sh --ci is used, and no workflow that runs the self-test has a schedule: trigger
         schedule, marker on line 2: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         --ci only in a marked workflow: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         actual:   schedule in a marked workflow: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         schedule, marker on line 2: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
         --ci only in a marked workflow: exit 1
           MISSING  ci           scripts/selftest.sh --ci is used, and no workflow that runs the self-test has a schedule: trigger
    FAIL HARNESS-166 C-11: every workflow marked: the three MISSING rows, and standard input is not read in their place
         expected: all marked: exit 1
           MISSING  ci           no workflow runs scripts/selftest.sh
           MISSING  ci           no workflow runs scripts/gates.sh
           MISSING  ci           no workflow runs scripts/check-boundaries.sh
         actual:   all marked: exit 0
           ok       ci           runs the self-test, the gates and the boundaries check
doctor: 303 passed, 3 failed
FAIL doctor  did 303 units of work, below the floor of 306 in .claude/tests/floors.conf
floors: 9 passed, 0 failed
```

- Tried in a scratch clone, since deleted: with C-11 built, `doctor: 306
  passed, 0 failed`. With the same change but no guard for an empty file
  list, `doctor: 305 passed, 1 failed`, the third assertion.
- Other closing runs, same tree: `selftest.sh sigpipe grep-count
  shipped-docs` exit 0, `last:     3 harness suite(s) passed.`, log
  `.claude/state/attest-logs/20261226T015134Z.6270.log`; `gates.sh --fast`
  exit 0, `last:     All required gates passed (0 ran, 5 unconfigured, 0
  known).`, log `.claude/state/attest-logs/20261226T015433Z.19359.log`. No
  gate is configured here, so that pass says nothing about these tests. A
  first `--fast` attempt was refused (exit 2) by the worktree's run lock
  while the self-test ran.
- Floors: `doctor` 303 to 306, in `floors.conf` and `floors.test.sh`.
- Unpinned: that this repository's own row stays `ok` (run `bash
  scripts/doctor.sh` in GREEN); that `doctor.sh` and `ci-local.sh` read the
  marker with the same rule beyond the four spellings above; a workflow file
  that cannot be read.
- For GREEN, in `scripts/doctor.sh`'s `Continuous integration` block: build
  the list of `*.yml` whose first line is not the marker (`ci-local.sh`'s
  `workflow_files` has the `case`), use `/dev/null` when it is empty, and
  give that list to both the `cat` behind `wf_all` and the `ci_sched` awk.
  Keep the files as awk arguments: HARNESS-126's failing-awk case needs it.
- GREEN is not a no-op: `scripts/doctor.sh` must change.
- GREEN after R-1, `opus` (resolved Opus 5.6, `claude-opus-5-6`),
- DIFF-REVIEW round 2 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports.
  2026-12-25: `scripts/doctor.sh`, `Continuous integration` block only. It
  builds `wf_files`, every `*.yml` whose first line (trailing carriage return
  aside) is not the marker, or `/dev/null` when none is left, and hands that
  list to both the `cat` behind `wf_all` and the `ci_sched` awk. No line
  above the block moved. `bash scripts/attest.sh -- bash scripts/selftest.sh
  doctor floors sigpipe grep-count` exit 0, log
  `.claude/state/attest-logs/20261226T015547Z.1886.log`; then plain `bash
  scripts/doctor.sh` on this repository, exit 0. The suite's line, then the
  real `ci` row:

```
doctor: 306 passed, 0 failed
  ok       ci           runs the self-test, the gates and the boundaries check
```


## Diff review

What this change does: It adds a Windows CI job (`.github/workflows/selftest-windows.yml`) that downloads a recorded PortableGit, checks its SHA-256, puts it first on the path, and runs the self-test suites a pull request can break. `scripts/doctor.sh` gains `--git-bash` (compare this shell with the record in `.claude/harness/git-bash.conf`), `--verify-sha256 FILE`, and a `git-bash` row in the plain report on Git Bash before bootstrap. `scripts/ci-local.sh` leaves out any workflow whose first line is the "not replayed" marker.

**Should fix:**

1. **The Windows workflow now satisfies doctor's "CI runs the self-test" check on its own** (`scripts/doctor.sh:372-384`, with `.github/workflows/selftest-windows.yml`)
   - **What this is:** The `Continuous integration` block of plain `doctor.sh`. It joins every `*.yml` under `.github/workflows` and reports `MISSING ci` when none names `scripts/selftest.sh`.
   - **Problem:** The new workflow names `scripts/selftest.sh`, so the check passes even when `gates.yml` no longer runs the self-test. Reproduced in a scratch clone: with every `scripts/selftest.sh` line deleted from `gates.yml`, `doctor.sh` at HEAD prints `ok ci runs the self-test, the gates and the boundaries check`; with the Windows workflow removed and the base's `doctor.sh`, the same tree prints `MISSING ci no workflow runs scripts/selftest.sh`. The Windows job runs only changed suites, only on a public repository, and is not required, so on a private clone that kept the file nothing runs the self-test and doctor says it does.
   - **Fix:** In `scripts/doctor.sh`, leave a workflow whose first line is the `# ci-local: not replayed (...)` marker out of `wf_all` and out of the file list of the `ci_sched` awk. Add one fixture case to `.claude/tests/doctor.test.sh`: a `gates.yml` with no self-test step beside a marked workflow that names it must give the `MISSING` row.
   - **If we skip it:** The case this check was written for (a project whose CI never ran the harness's own tests) goes unreported in any project cloned from this release that has not yet deleted the Windows workflow.
   - **Route:** RED

**Nice to have:**

2. **`--help` prints a hard-coded line range that this change had to move, and no test reads it** (`scripts/ci-local.sh:46`)
   - **What this is:** `ci-local.sh --help` prints lines 2 to 34 of its own header.
   - **Problem:** The header grew by one line here and the number was moved by hand from 33 to 34. It is right today (checked: the output ends with "story if the PR's own checks never ran."). The next header line added without moving the number cuts the last line off, and no assertion in `.claude/tests/ci-local.test.sh` runs `--help`.
   - **Fix:** One assertion in `.claude/tests/ci-local.test.sh` that the last line of `--help` is the header's last comment line.
   - **If we skip it:** A truncated help text, noticed by whoever reads it.
   - **Route:** RED

Checked and found sound, by reading and by short runs in a scratch clone (since deleted):
- The third step's `run:` value is a legal YAML plain scalar: no colon followed by a space, no space followed by `#`, first character `i`.
- Run as Actions runs it (`bash --noprofile --norc -e -o pipefail -c`), the second step's two lines exit 0 on this machine and print `/usr/bin/bash`, `/mingw64/bin/git`, `MINGW64_NT-10.0-26300`, the `core.autocrlf` origin and the `ok` row.
- `$GITHUB_PATH` order (`cmd`, then `bin`) puts `bin` first, so later steps get `portable-git\bin\bash.exe`, the launcher that prepends its own `mingw64\bin` and `usr\bin`; `cmd` holds no `bash`.
- Nothing runs the download before the verify line, and `-e` stops the step on its exit 1 or 2. Everything the install writes is under `$RUNNER_TEMP`.
- `.gitattributes` pins `eol=lf` for `*.sh`, `*.conf`, `*.yml`, `*.md`, which outranks `core.autocrlf`.
- `permissions: contents: read`, no secret, no `${{ }}` in a `run:` line; a fork's pull request gets a read-only token.
- `doctor.sh` is `set -uo pipefail` without `-e`, so `gb_rows; rc=$?` holds. `gb_want`, `gb_got`, `gb_lacks`, `GB_CONF`, `cannot` and `rc` collide with nothing later in the script. `BOOTSTRAPPED` is read once, earlier, and its later uses are unchanged.
- `--git-bash`: exit 0 on this machine; exit 2 with one stderr line for an empty value; the plain report then prints the single `has no bash line` row.
- `--verify-sha256` on a `C:\...\t/README.md` path gives a clean `MISMATCH` with exit 1; on a directory, exit 2.
- No script or command parses `doctor.sh`'s output or passes it an argument. The only suite that copies the whole `.claude/harness` directory into a fixture (`selftest-needed.test.sh`) does not run `doctor.sh` there.
- `ci-local.sh --dry-run origin/main` prints the base's six steps and the one note. An empty workflow file and a marker with no trailing newline are both handled, exit 0.
- `selftest-needed.sh --suites origin/main` selects 16 of 38 suites for this diff; both new files are named by a suite, so neither forces `all`.
- A refresh ships neither `git-bash.conf` nor the workflow: plain `doctor.sh` prints no row there, and the real-file assertions go through `left_pin`, so they are not judged in a consumer.

Not checked: the real runner (that the archive unpacks unattended with `-y`, that the image's Git checkout is readable by the recorded Git, the launcher's path order there), which is DV-1 and DV-3 at REVIEW; the two suites on Ubuntu or macOS, since every run so far was on this Windows machine and the Ubuntu job first runs on the pull request; the workflow through a YAML parser, as none is installed here.

Verdict: Ship.

### Round 2

What this change does: The fix (`85bb618..f696a4b`) makes plain `scripts/doctor.sh` ignore a workflow whose first line is the `# ci-local: not replayed (<reason>)` marker when it decides whether CI runs the self-test, the gates and the boundaries check. Such a workflow is left out of the text searched for the three script names and out of the files the `--ci` schedule check reads. Three new assertions in `.claude/tests/doctor.test.sh` pin that, and the `doctor` floor moves from 303 to 306.

No findings. Checked by reading the diff, C-5, C-11, `## Regressions` R-1 and round 1, and by short runs in a scratch copy of `f696a4b` (a `git archive` extract, since deleted):

- **Finding 1's reproduction now gives MISSING.** With both `scripts/selftest.sh` lines deleted from `gates.yml` and the real `selftest-windows.yml` beside it, `doctor.sh` prints `  MISSING  ci           no workflow runs scripts/selftest.sh`. On the untouched tree it prints the `ok ... ci` row.
- **Odd workflow files.** Next to that `gates.yml`: a file holding only the marker with no trailing newline is treated as marked; an empty file and a directory named `a.yml` are treated as unmarked and add nothing. All three give the one `MISSING` row, nothing on stderr, no hang. A file that cannot be opened leaves `wf_first` empty, so it is kept in the list and `cat` and `awk` skip it silently, as before the fix.
- **Every workflow marked, standard input open.** With a line naming all three scripts and `--ci` piped in, the output is exactly the three `MISSING` rows; the `/dev/null` stand-in works for both `cat` and `awk`.
- **bash 3.2, by reading (no 3.2 here; this host is bash 5.3.15).** `wf_files=()`, `+=(...)` and `"${x%$'\r'}"` are all already used on `main` (`scripts/check-boundaries.sh:152-153`, `scripts/gates.sh:182`, `.claude/hooks/lib.sh:901`). Under `set -u`, the only expansion of a possibly empty array is `${#wf_files[@]}`, which 3.2 accepts; `"${wf_files[@]}"` is expanded only after the `/dev/null` guard has made it non-empty.
- **Names.** `wf`, `wf_first` and `wf_files` appear nowhere else in `doctor.sh`. `wf_all` existed already and is used as before.
- **Same marker rule in both scripts.** `doctor.sh:381-384` and `ci-local.sh:100-102` use the same read (`IFS= read -r`, first line), the same carriage-return strip and the same `case` pattern. A file starting with a byte-order mark before the marker is unmarked in both: doctor counts it, and `ci-local.sh --dry-run` goes on to its pull-request test for it.
- **Could each new assertion pass for the wrong reason?** Four changes to the scratch copy of `doctor.sh`, one at a time, each run against the whole doctor suite (306 passed, 0 failed unmutated):
  - no carriage-return strip: assertion 1 fails (305 passed, 1 failed);
  - empty reason counts as a marker (`?*` to `*`): assertion 1 fails (305, 1);
  - the schedule `awk` reads every file again: assertion 2 fails (305, 1);
  - `cat` reads every file again: assertions 1 and 3 fail (304, 2).
  R-1 already records the fifth (no guard for an empty list: assertion 3 fails). Each assertion compares exit status and whole `ci` rows, and the runs where the marker has no effect sit in the same comparison as runs that do.
- **Floors.** `floors.conf` and `floors.test.sh` both say 306, matching the measured count.

Seen and not a finding: on this repository, whose `project.conf` has no commands, `doctor.sh` prints the `MISSING ci` row and still exits 0 through the "nothing configured yet" path. That path is unchanged by this story and is the same on `main`; the fixtures, which have commands, exit 1 as asserted.

Not checked: bash 3.2 by execution, and the doctor suite on Ubuntu or macOS; both first run on the pull request. Round 1's finding 2 (the `--help` line range) stays declined as recorded and was not re-read.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-26T02:00:09Z
    commit: 540cee5 (working tree had uncommitted changes)
    tree:   cc23ad2120f59cb23e72f5bcd781776d4827462c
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


- Planned 2026-12-08 from the runtime audit, round 2, group B (ST2-1,
  decided item 8). Per-run cost added: nothing on the user's machine;
  nothing in the Ubuntu job; one Windows job per harness PR, bounded at
  150 minutes, free on a public repository. PR wall time rises to that
  job's duration; DV-3 measures it.
- **Re-planned 2026-12-25 against `main` at `38f5a34`, release 186**, by
  the PLANNED dispatch of `/complete-story HARNESS-166`. Every line
  number, version and quoted line above was read from that tree. What
  the re-check changed: the self-test step asks `selftest-needed.sh`
  first (Q-1); the `doctor` row stops at `BOOTSTRAPPED=yes` (Q-2); the
  checksum is recorded now, from GitHub's published digest, and the
  download is the PortableGit archive (D-7); `sigpipe.test.sh` and
  `README.md` joined `touches`; the suites reach the two unshipped files
  through `left_pin`; DV-2 has a runnable expression and DV-4 is new.
- **The 2026-12-08 note, answered.** "Whether `2.55.0.windows.5` can be
  installed on the runner from a release asset was not checked." The
  release and its assets exist and GitHub publishes a SHA-256 for each
  (C-2). Whether it installs unattended on the runner is still unknown
  until the job runs (C-4).

**Questions for the user (2026-12-25), answered the same day: (a) to both,
as the criteria were already written.**

- **Q-1 (AC-1). A pull request that changes no harness path.**
  `selftest.sh --changed` exits 1 when it selects nothing, so the step
  as first planned is red on every such pull request (7 of the 100
  merges HARNESS-126 counted). (a) Recommended, and what AC-1 says: the
  step asks `selftest-needed.sh` first, passes on its `skip`, fails on
  anything but `run` or `skip`. In code: the one `run:` line of C-1 and
  the six-row assertion. (b) Leave the line as `selftest.sh --changed
  <base>`: the check is red on those pull requests and cannot be made
  required. In code: a shorter line, no six-row assertion. (c) Make
  `--changed` exit 0 on no selection: a change to `selftest.sh`, which
  selects every suite, moves two pinned assertions (`selftest.test.sh`
  2297, `run-queue.test.sh` 290) and changes what the procedure reads
  locally; a story of its own.
- **Q-2 (AC-4). What the record means outside this repository.** A
  refresh ships neither file, so an existing consumer sees nothing. A
  project cloned from this repository after this release carries
  `git-bash.conf`, and on a Windows machine with another Git its
  `doctor.sh` would print `STALE` and, once the project has gate
  commands, exit 1 over a record that is about this repository's CI.
  (a) Recommended, and what AC-4 says: plain `doctor.sh` prints the row
  only where `BOOTSTRAPPED` is not `yes`, which is this repository and a
  clone not yet bootstrapped; there the unconfigured tree exits 0
  anyway. In code: one more condition and one more fixture. (b) Print
  the row wherever the file exists and never count it: the exit status
  never moves, and a clone keeps a misleading line for good. In code:
  no `missing` increment, AC-4's "counted as missing" goes. (c) As
  planned on 2026-12-08: counted wherever the file exists. In code: no
  condition; a cloned project on Windows fails README step 6 until it
  deletes the file.

**PO decisions (2026-12-25), each a gap against decided item 8 or a
choice the criteria do not make. For the user to overrule.**

- **D-1. "Required" is not delivered.** Item 8 says "as a required
  `windows-latest` CI job". No check is required on `main` and the
  setting is the user's. HARNESS-167 carries it.
- **D-2. "The local run becomes optional" is not delivered.**
  HARNESS-167, only after DV-1 and DV-3.
- **D-3, put to the user 2026-12-25: build it.** The evidence under item 8 has moved. Item 8 says the local
  run takes 15 to 190 minutes. Since 2026-12-11 it takes 2 to 29 (the
  machine-wide queue landed in between). The job will not be shorter
  than that and may well be longer, so after HARNESS-167 a harness pull
  request waits longer on CI than it waits locally today; what is still
  bought is the user's machine and the queue behind it. The decision
  stands as approved and DV-3 measures the job. Whether the local run
  is then dropped is HARNESS-167's question, with that number in hand.
- **D-4. `permissions: contents: read` is contract, not a criterion.**
  C-1's shape check reads it; no acceptance criterion names it.
- **D-5. `CLAUDE.md` is not written.** Its `ci-local.sh` paragraph says
  "the whole CI sequence". `ci-local.sh` prints the note naming the
  workflow it does not replay and its header says why; `CLAUDE.md` is a
  file with text pins of its own (`LEFT_SINCE_CLAUDE_MD`), and one more
  sentence there is paid on every call of every agent.
- **D-6. `git-bash.conf` is not shipped by a refresh** and is not one
  of the files `doctor.sh` reports `MISSING`. It records this
  repository's CI and the user's machine.
- **D-7. The download is the PortableGit archive, not the installer.**
  The installer replaces the Git whose `bash` is running the step; the
  archive unpacks beside it. Same release, same binaries. C-4 has the
  fallback.
- **D-8. Still one cycle.** Eleven files, but one behaviour: the job.
  The marker rule exists because a third workflow would otherwise be
  replayed locally, and the `doctor` options exist because the job
  calls them. Cutting `doctor.sh --git-bash` into a story of its own
  would ship an option nothing calls.
- RED (2026-12-25), checked by the orchestrator: the whole test diff read; all three attested runs `fresh`, none re-run. From the log: `ci-local` 66 passed, 12 failed, `doctor` 275 passed, 28 failed, `floors` 9 passed; each failure is for a missing file, option or rule. `gates.sh --fast` exit 0 with 0 gates run, 5 unconfigured. `mutate.sh --check` clean. DV-4 will also turn the workflow-shape assertion red, since that reads line 1 (the dispatch's report; not in its handoff).
- GREEN (2026-12-25), checked by the orchestrator: every changed file read against the contract; both attested runs `fresh`, exit 0, none re-run (`ci-local` 78, `doctor` 303, `floors` 9, `gates` 1242, `grep-count` 38, `lib` 356, `settings` 111, `sigpipe` 91, 0 failed; `gates.sh` 0 ran, 7 unconfigured). One contract line was corrected in place: C-1 unpacked to `$RUNNER_TEMP/recorded-git`, and beside `recorded-git.exe` `cygpath -w` answers that name with `.exe` on it. Reproduced by the orchestrator on a fresh directory; `portable-git` does not have the problem. No criterion, threshold or test names the directory, so nothing else moved.
- GATES (2026-12-25): GREEN's full gate run stands, tree 7167061f1b66dd06122dddfeeb10e12bbb39327d; not run again. DV-2 and DV-4 caught. `mutate.sh --check` clean.
- AC-2, GATES (2026-12-25): `git diff --exit-code main -- .github/workflows/gates.yml .github/workflows/boundaries.yml` at 85bb618, main at 38f5a34: no output, exit 0.
- Self-test at GATES (2026-12-25), attested `fresh`, exit 0, 380 s: `selftest: --changed — 16 of 38 suite(s) selected: ci-local doctor floors grep-count host-load lib phase phase-guard procedure run-queue selftest-needed settings shipped-docs sigpipe story worktree`; `16 harness suite(s) passed.`, 5379 assertions. The three floor suites were not run apart first: GREEN's attested run of them was `fresh` on the same tree.
- Diff review round 1 (2026-12-25): `Verdict: Ship.`, two findings, both routed RED. The orchestrator chose to fix finding 1 before the PR, because this story causes it; finding 2 is declined (a nice-to-have). State when the session stopped on a usage limit: phase GATES, nothing of the fix started, nothing pushed, no PR. Finding 1's return to RED still has to be made: its `R-1` entry, the failing fixture case in `doctor.test.sh` with its floor in both places, then GREEN in `scripts/doctor.sh`, then the gates, the self-test and a review of the fix again.
- Return to RED, R-1 (2026-12-25), checked by the orchestrator: test diff read; the three attested runs `fresh`, none re-run; `doctor` 303 passed, 3 failed, only the C-11 assertions, `floors` 9 passed.
- GREEN and GATES after R-1 (2026-12-25), checked by the orchestrator: diff read (`scripts/doctor.sh`, the CI block only); both attested runs `fresh`, exit 0 (`doctor` 306, `floors` 9, `grep-count` 38, `sigpipe` 91, 0 failed). GREEN's full gate run stands, tree cc23ad2120f59cb23e72f5bcd781776d4827462c; not run again. DV-2 and DV-4 are not repeated: neither mutated line nor the suite assertions they turn red changed. `mutate.sh --check` clean.
- Self-test at GATES after R-1 (2026-12-25), attested `fresh`, exit 0, 396s: selftest: --changed — 16 of 38 suite(s) selected: ci-local doctor floors grep-count host-load lib phase phase-guard procedure run-queue selftest-needed settings shipped-docs sigpipe story worktree; `16 harness suite(s) passed.`, 5382 assertions. Diff review round 2: `Verdict: Ship.`, no findings. DV-3 compares the Windows job with this run.
- DONE (2026-12-26): PR https://github.com/ryanczhang7/agentic-dev-harness/pull/261 merged as 6e8601a. CI on ce77058: `boundaries` 6 s, `gates` 3m34s, all 38 suites, 11,694 assertions; `selftest-windows` 10m37s of its 150-minute limit, 16 suites, 5,382 assertions. No PR comment or review.
