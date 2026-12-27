---
id: HARNESS-167
title: The local self-test before a PR is optional once the Windows job has passed on that PR
slug: the-local-self-test-before-a-pr-is-optio
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-167-the-local-self-test-before-a-pr-is-optio
depends_on: [HARNESS-166]      # true ordering: the local run may become optional only once the Windows job exists and HARNESS-166's DV-1 and DV-3 have shown it catches what the local run catches (both passed, 2026-12-26). It shares procedure.md, complete-story.md, rules-trim.test.sh and selftest-needed.sh with other stories: collisions, which touches: declares
touches: [scripts/selftest-needed.sh, .claude/harness/procedure.md, .claude/commands/complete-story.md, README.md, .claude/tests/selftest-needed.test.sh, .claude/tests/procedure.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/rules-trim.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here (`gates.sh --list`, 2026-12-26); the artifact is judged by the selftest-needed, procedure, dispatch and rules-trim suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 8
(evidence ST2-1), approved for planning on 2026-12-08. The decision is
settled and this story implements it. HARNESS-166 (DONE, release 187)
runs the changed-suites self-test on `windows-latest`, on the Git for
Windows the user has, and proved once that it catches a known
Windows-only failure. This story is the other half: at GATES → REVIEW
the local run stops being a step and becomes a fallback, and the
orchestrator waits for the job before it calls the PR ready.

**Re-planned 2026-12-26** against main at `75746cc` (release 188), after
HARNESS-166 and HARNESS-168 landed. What the first plan (2026-12-08)
assumed and the tree does not hold is listed in `## Notes`, "What the
re-plan found".

**Today (`.claude/harness/procedure.md`, GATES → REVIEW).** Step 1 asks
`bash scripts/selftest-needed.sh` and, on `run`, starts step 2's run
before the diff review is dispatched. Step 2 is that run: first the
suites `--floors` names, one at a time, then
`SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` through `attest.sh`,
detached, and step 3 waits for both `Verdict: Ship.` and a `fresh`
record with `exit: 0`. Steps 3 to 6 set the phase, commit, run
`check-boundaries.sh`, push and open the PR. There is no step 7.
Measured by the audit: the local run took 249 to 11,601 seconds, with
about 700 minutes of other projects' runs queued behind it since
2026-11-15. The Windows job took 7 m 20 s on PR #263.

**After.** On `run`, the orchestrator asks one more question,
`bash scripts/selftest-needed.sh --where`, which answers `ci` or `local`
with its reason. On `ci` it starts nothing in the worktree, writes a
line in `## Notes`, opens the PR once the diff review says ship, and
then waits for the `selftest-windows` check on the PR's head commit
before reporting the PR ready. On `local`, the step is today's.

**The decision is a script's, not prose.** `--where` answers `local`
unless all of these hold, and each has a test with a control:

- the checkout has `.github/workflows/selftest-windows.yml` (a consumer
  deletes it in its bootstrap story, so nothing changes for a consumer);
- the story's diff does not touch that workflow or
  `.claude/harness/git-bash.conf` (a change to the job is not judged by
  the job alone);
- `bash scripts/doctor.sh --git-bash` exits 0 on this machine (the CI
  job runs the recorded Git Bash; if the user's has moved on, CI no
  longer stands for the machine every hook runs on).

**A green check can mean nothing ran.** Read from the workflow on
2026-12-26, the job concludes without a suite having run in three ways.
(1) Its last step passes when `selftest-needed.sh origin/<base>` answers
`skip`: conclusion `success`, no suite. The orchestrator asks `--where`
only after its own `selftest-needed.sh` answered `run`, so the two
should agree, but the job judges the merge of the PR into `main` as it
is then, and a `selftest-needed.sh` this story's diff broke could
answer `skip` there. (2) `if: github.event.repository.private == false`
skips the whole job on a private repository: conclusion `skipped`,
which GitHub and `gh pr checks` both treat as passing. (3) A newer push
cancels the run in flight: `cancelled`. And a PR that conflicts with
`main` gets no run at all, so the check never reports. So the
orchestrator does not read the conclusion alone: C-3 has it read
`success` **and** the line `N harness suite(s) passed.` in that run's
log. There is no path filter and no draft filter: the job runs on every
`pull_request` event, drafts included.

**What "required" means here, and what it does not.** Read at the first
planning: `main` had no branch protection and one ruleset ("Do not
delete"), so no check was required by GitHub to merge, `gates` and
`boundaries` included; the orchestrator re-reads the ruleset itself on
2026-12-26. This story makes the job required **by the procedure**: the
orchestrator does not report a PR ready until the check has concluded
`success` on the PR's head and its log shows the suites ran, and
records that. It does not stop a person merging a red PR. Only a
ruleset with required status checks does that, it is a repository
setting the user owns, and it would also refuse the direct push of the
REVIEW → DONE commit to `main` unless the user is given a bypass. That
question is Q-1 in `## Notes`. AC-5 records the answer either way.

**HARNESS-166's two results permit the start.** Its DV-1 (REVIEW,
2026-12-26) shows `selftest-windows` failing and the Ubuntu `gates` job
passing on the HARNESS-038 case, PR #262, closed unmerged. Its DV-3
shows the job and the local run printing the same `selftest: --changed`
header (16 of 38 suites) and the same 16 suite summaries on commit
`2d02906`. Those are evidence read out, not re-derived; DV-2 here is
this story's own observation of the same thing.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command (`bash scripts/gates.sh
--list`, 2026-12-26), so none can, required or optional, and
`required_gates` stays empty. The artifact is judged by
`bash scripts/selftest.sh selftest-needed procedure dispatch rules-trim`,
and CI runs every suite on the PR, on Ubuntu, and the selected ones on
Windows.

**No epic.** `epic:` is empty, so there is no epic done-when to check
and no `/audit-mutations` recommendation when it closes.

## Acceptance criteria

- **AC-1 (`--where` answers `ci` only when all three hold)** — Given a
  fixture checkout with the workflow file, a diff that touches neither
  it nor `git-bash.conf`, and a `scripts/doctor.sh` whose `--git-bash`
  exits 0, when `bash scripts/selftest-needed.sh --where [base]` runs,
  then it prints Contract C-1's `ci` line and exits 1. Given the same
  checkout with any one of the three made false, then it prints C-1's
  `local` line naming that reason and exits 0. Given no
  `scripts/doctor.sh`, a `doctor.sh --git-bash` that exits 2 or any
  other non-zero status, or a diff that cannot be computed, then C-1's
  `local` line for that case and exit 0. In every case stdout is that
  one line and stderr is empty. *Control:* the three single-fault
  fixtures, each differing from the `ci` fixture in one thing; and the
  diff fault made three ways (committed, uncommitted, untracked), since
  the step runs before the commit.
- **AC-2 (the other answers do not move)** — Given every fixture of the
  `selftest-needed` suite, when `selftest-needed.sh` runs with no
  option, with `--suites` and with `--floors`, then stdout, stderr and
  exit status are byte for byte what the story's base gives, except the
  usage text, which gains C-1's fourth line. `--where` never changes
  which suites are selected or whether the answer is `run` or `skip`.
  *Control:* the suite's existing assertions, none edited but the one
  constant that pins the usage text whole (C-5), and its floor not
  lowered.
- **AC-3 (the procedure's step)** — Given `bash scripts/procedure.sh
  <id> --parts phase` for a story at GATES, when it prints step 2 of
  GATES → REVIEW, then it holds C-2's paragraph as whole lines, in
  order: on `run` ask `--where`; on `ci` start no self-test in the
  worktree, write C-2's `## Notes` line, and go on to step 3 on the
  diff review's verdict alone; anything else is `local`, the step as
  written. Every line step 2 has at the base is still there, unchanged
  and in the same order, except the one line C-2 names, which is split
  in two with nothing added or removed. *Control:* with the `--where`
  line removed from `procedure.md`, the assertion fails; and the
  existing needles into step 2 pass unedited (C-5).
- **AC-4 (the PR is not called ready on a check nobody read)** — Given
  `bash scripts/procedure.sh <id> --parts REVIEW`, the block a story at
  REVIEW is shown, then it holds C-3's paragraph as whole lines: where
  the last self-test line in `## Notes` says the self-test was left to
  CI, the pull request is ready only when the `selftest-windows` check
  has concluded `success` on the PR's head commit **and** that run's
  log holds `N harness suite(s) passed.`; the orchestrator writes C-3's
  result line in `## Notes`; `skipped`, `cancelled`, a check that never
  reports and a `success` with no such log line are each a CI failure
  on the open PR, which has its route today. Given the GATES block,
  then it holds C-3's step 7 as whole lines, pointing at that
  paragraph. *Control:* the assertion fails with the paragraph's
  `success` line removed, and again with its `(the job ran no suite)`
  line removed.
- **AC-5 (the other texts say the same, and the claim is no larger than
  the mechanism)** — Given `.claude/commands/complete-story.md`, then
  its GATES → REVIEW bullet holds C-4's lines, between the sentence
  about `skip` and the sentence beginning `When it runs`. Given
  `README.md`, then its `selftest-windows.yml` bullet opens with C-4's
  line and no longer says `not a required job`. Given `procedure.md`,
  then it holds C-4's sentence, once, saying the check is required by
  this procedure and by GitHub only if the repository has a rule
  requiring it. The story's `## Notes` records the user's answer to
  Q-1. *Control:* the `dispatch` and `procedure` suites' existing
  needles into the bullet pass unedited (C-5), and each assertion fails
  with its line removed.
- **AC-6 (the procedure stays inside its size bounds, and only the
  bound this story needs moves)** — Given the tree after this story,
  when the `rules-trim` suite measures what `procedure.sh` prints, then
  the GATES part is within C-6's ceiling and the print for a story at
  GATES within C-6's bound; the REVIEW part and print are within the
  ceilings they have today, unraised; and no other row of either table
  changes. *Control:* a GATES part one byte over the new ceiling is
  reported `over`, by the suite's existing fixture for a ceiling; and
  DV-4 on the real file.

## Contract

**Writes:** `scripts/selftest-needed.sh`, `.claude/harness/procedure.md`, `.claude/commands/complete-story.md`, `README.md`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen once the
story leaves PLANNED; this section is not.

Pinned at PLANNED on 2026-12-26 against main at `75746cc`. A line is
shown without its trailing newline. `—` is the em dash the script
already prints (`D` in `selftest-needed.sh`).

**C-1. `--where`.** `bash scripts/selftest-needed.sh --where [base-ref]`.
One line on stdout, nothing on stderr. Exit 0 means "run it locally",
exit 1 means "CI runs it", matching the script's own `run` 0 / `skip` 1;
exit 2 is usage. The lines, in the order the reasons are tested; the
first that applies is printed:

    selftest-where: local — cannot compute the diff: <reason>; defaulting to local
    selftest-where: local — this tree has no .github/workflows/selftest-windows.yml
    selftest-where: local — the diff changes <path>, which the Windows job itself depends on
    selftest-where: local — this tree has no scripts/doctor.sh
    selftest-where: local — bash scripts/doctor.sh --git-bash exited <n>: <line>
    selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash

- `<reason>` is the text `fallback` is already given: every existing
  fail-toward-`run` case (not a git checkout, `lib.sh` or `paths.conf`
  not loading, no base, no merge base, `git diff` or `git ls-files`
  failing) answers `local` in this mode, exit 0.
- The workflow file is looked for on disk, in the checkout (`$TOP`),
  after the existing merge-base line.
- "The diff" is the script's existing enumeration, unchanged and not
  classified: `git diff -z --no-renames --name-only <merge-base>`,
  committed or not, plus `git ls-files -z --others --exclude-standard`,
  so a rename counts under both names and an untracked file counts.
  `[base-ref]` is the argument the other modes take, resolved the same
  way. `<path>` is `.claude/harness/git-bash.conf` when that is among
  the changed paths, else `.github/workflows/selftest-windows.yml`.
  Only those two paths: a change to `selftest-needed.sh` or
  `selftest.sh` is not a reason, because C-3's log line is what catches
  a job that selected nothing (PO-3).
- `doctor.sh` is the harness's own, `$SELF_ROOT/scripts/doctor.sh`, as
  `lib.sh` and `paths.conf` are; it is run once, as
  `bash <that path> --git-bash`, with both streams captured. `<n>` is
  its exit status. `<line>` is the first non-blank line of its stdout,
  or failing that of its stderr, with leading and trailing blanks and a
  CR removed and the blanks inside it kept; `no output` when both are
  empty.
- It does not ask whether a self-test is needed at all; the procedure
  asks that first. It reads; it writes nothing.

What `doctor.sh --git-bash` prints today, measured on this machine or
read from `scripts/doctor.sh` lines 74 to 101 (the Linux row is read,
not run; RED confirms it by stub or on the Ubuntu job):

| Case | stdout | stderr | exit |
|---|---|---|---|
| match (measured) | `  ok       git-bash     git 2.55.0.windows.5, bash 5.3.15, msys 3.6.10, as recorded` | empty | 0 |
| one to three names differ | one row per name, `  STALE    git-bash     recorded bash 5.3.15, found 5.2.37`, then the hint line beginning `               the Windows CI job installs the recorded one:` | empty | 1 |
| no `git-bash.conf`, or one lacking a `git`, `bash` or `msys` line | empty | `doctor.sh: cannot compare this shell: .claude/harness/git-bash.conf is missing or has no <name> line` | 2 |
| a `git-bash.conf` that cannot be read | empty | bash's own redirection error, then the exit-2 line above | 2 |
| a host that is not Git Bash | STALE rows as above: this mode has no `uname` check (only plain `doctor.sh` has), so Linux's `git`, `bash` and kernel versions are compared and differ | empty | 1 |

So the two `local` lines a real `doctor.sh` gives are, for example:

    selftest-where: local — bash scripts/doctor.sh --git-bash exited 1: STALE    git-bash     recorded bash 5.3.15, found 5.2.37
    selftest-where: local — bash scripts/doctor.sh --git-bash exited 2: doctor.sh: cannot compare this shell: .claude/harness/git-bash.conf is missing or has no git line

The suite cannot use the real `doctor.sh` for the `ci` fixture: CI's
`gates` job runs every suite on Ubuntu, where it exits 1. Each fixture
writes its own `scripts/doctor.sh` stub that prints a given line on a
given stream and exits a given status. An unreadable file cannot be
made portably on Windows, where `chmod` does not take read away, so
that row is covered by the stub exiting 2.

The usage text gains one line and is otherwise unchanged:

    usage: bash scripts/selftest-needed.sh [base-ref]
           bash scripts/selftest-needed.sh --suites [base-ref]
           bash scripts/selftest-needed.sh --floors [base-ref]
           bash scripts/selftest-needed.sh --where [base-ref]

`--where -x`, `--where main extra` and `main --where` are usage, exit 2,
stdout empty. The script's header gains a `--where` block in the form of
its `--floors` block; the header assertions that count phrases in it
(C-5) pass unedited, so the new block does not hold the phrase
`bash scripts/selftest-needed.sh [base-ref]`.

**C-2. Step 2 of GATES → REVIEW.** One base line is split, line 403
today, which reads (after its three spaces) "on the same answer. On
`run`, first ask". It is split after "answer.", and the paragraph goes
between the halves. The first and last lines below are the two halves;
the nine between are new:

       on the same answer.
       On `run`, ask where it runs before anything else:
       `bash scripts/selftest-needed.sh --where`. On `ci` (exit 1, a line
       beginning `selftest-where: ci`) start no self-test here, the `--floors`
       suites included: the `selftest-windows` job runs the selection on the
       pull request. Paste its line into `## Notes` as
       `- Self-test left to CI at GATES → REVIEW (<date>): selftest-where: ci — ...`
       and go on to step 3 on step 1's `Verdict: Ship.` alone; step 7 reads
       the job. Anything else is `local`: the rest of this step, as written.
       Cases (b) and (c) below stay local whatever it answers.
       On `run`, first ask

(Each line begins with three spaces in the file; the block above adds
four.) What the paragraph settles, a sentence each:

- Step 1 already says "on `run` start the run as step 2 says", so it
  needs no edit: on `ci` step 2 says to start nothing, and the diff
  review runs alone.
- Step 2's closing rule, "Go on to step 3 only with both `Verdict:
  Ship.` from step 1 and a `fresh` record with `exit: 0` from this
  run", is not edited. On `ci` there is no run and no record, and "on
  step 1's `Verdict: Ship.` alone" is the sentence that says so.
- `--where` is asked again every time "these steps start over", after
  a review fix at GATES or a return from REVIEW, because the fix may
  have touched one of the two paths. Each pass writes its own line, so
  the **last** self-test line in `## Notes` is the one in force; that
  is why C-3 says "the last self-test line".
- The full run's three cases. (a) `every suite`: on `ci` the job's
  `--changed` run is then the full one, and there is still nothing to
  decide. (b) a script other scripts invoke, with no suite you can
  name, and (c) CI's self-test failed in a suite the selection missed:
  both stay local and full, whatever `--where` answers.
- The paragraph must not hold the code span
  `` `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` `` or the
  span `` `bash scripts/selftest-needed.sh --floors` ``: the guard
  `floors_step_problems` reads the order of their first occurrences in
  step 2.

**C-3. After the PR opens.** Step 7, new, directly after step 6's
last line (`   acceptance criteria with the test that covers each.`):

    7. Where the last self-test line in `## Notes` says it was left to CI, the
       pull request is not ready until REVIEW → DONE's `selftest-windows`
       paragraph is done: `bash scripts/procedure.sh $1 --parts REVIEW` prints it.

And in the REVIEW → DONE block, a paragraph of its own directly after
the one that ends `refuses to call the story DONE.` and before the one
that begins `While the story is at REVIEW`:

    Where the last self-test line in `## Notes` says it was left to CI, the pull
    request is not ready until the `selftest-windows` check has concluded
    `success` on its head commit and that run's log holds
    `N harness suite(s) passed.`. Wait with one command that returns when the
    check concludes, not a poll. `skipped`, `cancelled`, a check that never
    reports, and a `success` whose log lacks that line (the job ran no suite)
    are not success: each is a CI failure on the open pull request, as below.
    Write
    `- selftest-windows (<date>): success on <head commit>, <run URL>, <duration>, <that line>`
    in `## Notes`, uncommitted until the story's next commit, a fix or the
    REVIEW → DONE commit: a commit of its own would start the job again. After
    a fix, read the check again on the new head. This procedure requires the
    check; GitHub requires it only if the repository has a rule that does.

Why it is in the REVIEW block and not only a step: `procedure.sh` shows
a story at REVIEW the REVIEW → DONE block alone, and a session that
resumes there, or the next `/advance-story`, would never see a step of
the GATES block. Step 7 is the pointer for the session that has just
opened the PR.

The sequence this pins, so that the record does not chase its own tail:

1. GATES. `--where` answers `ci`; the "left to CI" line is written; the
   review says ship; step 3 sets the phase to REVIEW; step 4's commit
   carries the line; step 5; step 6 pushes and opens the PR. The story
   file says `phase: REVIEW` while the suites run for the first time.
2. The job runs on the PR's head. The orchestrator waits, reads the
   conclusion and the log, and writes the result line in the working
   tree. `docs` is writable at REVIEW. It does **not** commit it: a
   commit moves the head, `cancel-in-progress` and a new run follow,
   and the line would describe a commit that is no longer the head.
   The line names the head commit it was read for, so it stays true
   after the head moves.
3. The line reaches `main` in the next commit the story makes anyway:
   a fix on the PR (then the job runs on the new head, is read again,
   and a second line is written the same way), or the REVIEW → DONE
   commit, which goes to `main` after the merge and starts no job.
4. A check that is not `success` with its log line is "a CI failure on
   the open PR": the existing REVIEW paragraph dispatches a `lead-po`
   on the REVIEW row, which labels a `Route`, and the story leaves
   REVIEW with `phase.sh set` as it does for any CI failure. Nothing
   new is routed here.

How the check is read is the tool the PR was opened with (`gh pr checks
<n> --watch`, `gh run watch <id> --exit-status`, `gh run view <id>
--log`, or the API). The procedure names the check, the conclusion and
the log line, not a path to a binary. Two things a tool can get wrong,
for whoever builds the dispatch: `gh pr checks` exits 0 on a `skipped`
check, and asked in the first seconds after the PR opens it can find no
check yet and return at once; neither is `success`. The check is the
one the `pull_request` event made, named `selftest-windows` (workflow
and job share the name; the job has no `name:` of its own).

**C-4. The other texts.** In `.claude/commands/complete-story.md`, the
GATES → REVIEW bullet: line 78 today,
`  its schedule. When it runs, it is started before the review is dispatched`,
is split after `schedule.`, and six lines go between the halves:

      its schedule.
      On `run`, `bash scripts/selftest-needed.sh --where` says where: on `ci`
      nothing is started here, its line goes into `## Notes`, the
      `selftest-windows` job runs the suites on the pull request, and the pull
      request is not ready until that check has succeeded on its head commit
      and its log shows the suites ran, as REVIEW → DONE says; on `local` the
      run is made here.
      When it runs, it is started before the review is dispatched

(Two spaces of indent in the file.) In `procedure.md`, once, the last
sentence of C-3's paragraph:

    This procedure requires the check; GitHub requires it only if the repository has a rule that does.

It wraps across two lines there, so its test joins the paragraph's lines
before it looks. In `README.md`, line 416 today,
which begins "- **`selftest-windows.yml`** is this repository's own and not
a required job: the", becomes, whatever Q-1's answer:

    - **`selftest-windows.yml`** is this repository's own, and the story procedure waits for it before a pull request is ready: the

`.claude/agents/lead-po.md` is **not** written: HARNESS-156 (release
179, commit `58f441d`) moved its orchestrating rules into
`procedure.md`, and it no longer names the self-test (`grep -c
'selftest\|self-test'` gives 0). `.claude/commands/advance-story.md`
holds only the `allowed-tools` line and the call to `procedure.sh`; its
`Bash(bash scripts/selftest-needed.sh:*)` entry already permits
`--where`, in both commands. `CLAUDE.md` line 123 calls `--changed`
"the local self-test before a PR", which it still is when it runs
locally; it is left as it is (PO-4).

**C-5. Existing assertions that hold these texts: measured.** On
2026-12-26 C-2, C-3 and C-4's procedure and command text was applied to
a clone of `75746cc` outside the worktree, and
`bash scripts/selftest.sh <suite>` run for each suite below. RED repeats
the grep, lists each needle in the handoff with the criterion that
touches it, and edits only a needle whose line this story rewrote.

- **Fail, and are this story's to change:** `rules-trim`, two
  assertions and nothing else, AC-6's (C-6).
- **Pass unedited:** `procedure` (786), `dispatch` (355), `reporting`
  (53), `story` (103), `policy` (44), `phase` (159), `shipped-docs`
  (27). The guards that read step 2 or the bullet by phrase or by order
  and were seen to hold: `floors_step_problems` and its `FSP_N1` to
  `FSP_N5` (`selftest-needed.test.sh`, from line 2465);
  `procedure_problems` with `STEP_NEEDED`, `STEP_SELFTEST`, `STEP_FULL`,
  the `CH_*` lines and the step-order check that names "step 7"
  (`procedure.test.sh`, lines 1380 to 1530), which is why step 7 must
  not hold the `--changed` code span; `dispatch.test.sh`'s `S2_*`
  fixtures and `SELFTEST_NEEDLES`, and its lines 745 to 746 and 815 to
  820, which are fixtures of its own text, not readings of the tree.
- **Also pass unedited, on the final wording:** `selftest-needed`
  (1581), `attest` (265), `run-queue` (1048), `refresh` (226).
  `boundaries` reads the procedure too and was not run, and no suite
  was run against the `README.md` line or a changed
  `selftest-needed.sh`: RED runs those.
- **The one existing needle AC-2 edits:** `H149_USAGE`
  (`selftest-needed.test.sh`, lines 2057 to 2059), the usage text
  pinned whole and compared at line 2318; it gains C-1's fourth line.
  The loose usage assertions at lines 245 to 255 and 847 to 852 ask
  only for exit 2, empty stdout and a non-empty stderr, and stand.
- **Header pins that must pass unedited:** `h126_occ
  'bash scripts/selftest-needed.sh [base-ref]'` = 1 (line 1945) and the
  header describes of HARNESS-096 AC-4, HARNESS-115 AC-8, HARNESS-117
  AC-5 and HARNESS-126 AC-7.
- **Real-tree selection counts that must pass unedited:** HARNESS-115
  AC-1 (8 suites), HARNESS-131 AC-1 (eight) and HARNESS-136 AC-8
  (twelve). The new fixtures write their own copies of
  `scripts/doctor.sh`, the workflow and `git-bash.conf`; a suite that
  spells a path whole is selected for it by rule R3. So RED either
  builds the three names from halves, as `H115_F` and `H149_PF` are, or
  declares them on a `# fixture-only:` line, and says which in the
  handoff.

`procedure.md`, `complete-story.md`, the two floors files and `VERSION`
are also written by other stories in the backlog: collisions, which
`touches:` declares.

**C-6. The size bounds (`rules-trim.test.sh`).** Measured the way the
suite measures (stub story `RULESMAP-1`, CRs removed), before and with
C-2 and C-3 applied:

| What | Today | With this story | Bound today | Bound after |
|---|---|---|---|---|
| GATES part (`H154_PART_CEILS`) | 14479 | 15327 | 14500 | **15400** |
| print for a story at GATES (`H156_PHASE_BASE` + `H156_PHASE_GROW`) | 28787 | 29635 | 28850 | **29700** |
| REVIEW part | 3471 | 4357 | 4602 | 4602, unchanged |
| print for a story at REVIEW | 17779 | 18665 | 18677 | 18677, unchanged |

Each new bound is the measured size rounded up to the next hundred,
which is how HARNESS-156 set the two it raised, and
`rules-trim.test.sh`'s own comment says a later story that adds past a
ceiling raises its row and says why. The why: step 2 gains the `ci`
branch and step 7, 848 bytes, and nothing in the GATES block can be cut to pay for
it without rewriting lines AC-3 holds still. Raising them is Q-2 in
`## Notes`: both bounds were the user's decisions (HARNESS-155 PO-2,
HARNESS-156 PO-5), and the Contract is written for the recommended
answer. The REVIEW print has 12 bytes to spare: if RED amends C-3's
paragraph, it stays within 18677; that bound is not raised. How the
GATES print bound is expressed is RED's (a per-phase allowance beside
`H156_PHASE_GROW`, or a raised base with its reason); the other four
phases' bounds and their assertion titles do not change, and the
assertion at line 2950 that prints the five bounds is edited for GATES
alone. Both raised rows pass on arrival in RED, before the text exists:
DV-4 earns them.

**C-7. Oracle partition.** AC-1 and AC-2 are **mechanical**, with
fixtures: pin every line whole, with the exit status and both streams.
AC-3, AC-4 and AC-5 are **mechanical** text, pinned as whole lines read
through `procedure.sh`; no suite can show an orchestrator obeys them,
and DV-2 is the one observation of that. AC-6 is **settled**: C-6's
numbers are read out, and re-measured only if RED amends C-2 or C-3.
Nothing here is oracle-free.

**C-8. Baselines the story may read out, not re-derive.** Audit ST2-1:
local `--changed` runs since 2026-11-15 took 249 to 11,601 seconds;
about 700 minutes of consumer runs queued behind them. HARNESS-166
DV-3: job and local run agreed suite for suite on `2d02906`. PR #263:
`selftest-windows` 7 m 20 s, `gates` 2 m 21 s. Floors at `75746cc`:
`selftest-needed` 1581, `procedure` 786, `dispatch` 355, `rules-trim`
259. No criterion depends on a duration.

**C-9. Callers of what changes.** `selftest-needed.sh` gains a mode; no
existing mode's output or status changes except the usage text. From
`grep -rn 'selftest-needed.sh' scripts .claude .github` on 2026-12-26:

- `scripts/selftest.sh` line 386 (`--ci`: `selftest-needed.sh
  "origin/$ci_base"`, reads exit 0, 1 or other) and line 425
  (`--changed`: `selftest-needed.sh --suites "${@:2}"`). Neither reads
  the usage text.
- `.github/workflows/selftest-windows.yml` line 73 and
  `.github/workflows/gates.yml` (through `selftest.sh --ci`): the
  run/skip mode, by exit status.
- `scripts/proven-tree.sh` line 128: a comment only.
- Tests that run or stub it: `selftest-needed.test.sh` (the suite),
  `selftest.test.sh` (a stub, lines 2338 to 2635), `ci-local.test.sh`
  (a stub, lines 819 to 848), `run-queue.test.sh` lines 1106 and 1436
  (the string `scripts/selftest-needed.sh --suites` in a table of
  commands that do not queue). Tests that only name it in text:
  `procedure.test.sh`, `dispatch.test.sh`, `doctor.test.sh`,
  `boundaries.test.sh`, `rules-corpus.txt`.
- The usage text is read whole by `H149_USAGE` alone (C-5).

`doctor.sh --git-bash` gains a caller and does not change. RED's
handoff states that this list was checked against the tree, and names
any caller it found that is not on it.

**C-10. Release and floors.** `.claude/harness/VERSION` becomes
`189 (<the date GREEN lands>)`; 188 is HARNESS-168's. If another story
takes 189 first, the next free number. RED raises the floors of the
suites it adds to, in `.claude/tests/floors.conf`, to the count each
executed, with a comment in the file's own form (the story, the phase
and date, each suite's old and new floor, what the new assertions are,
and the measured `<suite>: N passed, M failed` line), and copies the
new numbers into the table in `.claude/tests/floors.test.sh`. No floor
is lowered.

## Deferred verifications

No result is written in this section before its phase runs it. Until
then it holds no fenced block and no line indented by four spaces: block
3h of `check-boundaries.sh` reads either as a result.

**DV-1. The defect put back.** With `--where` made to answer `ci`
whatever it finds, AC-1's "no workflow file" fixture **must** fail, on
its line and on its exit status. RED cannot run this: there is no
`--where` in RED. **Owner: GATES.**
`bash scripts/mutate.sh scripts/selftest-needed.sh '<expression>' -- bash scripts/selftest.sh selftest-needed`,
the expression chosen against the shipped code so that it changes one
line (`mutate.sh` exits 3 if it matches nothing). Paste the failing
assertions and the restore line here.

**Result, DV-1 (GATES, 2026-12-26):** as predicted, on the line and on the
exit status, from both directories; 92 assertions red, the count the
handoff measured on its clone. Restored byte for byte.

    bash scripts/mutate.sh scripts/selftest-needed.sh 's/^  \[ -z "\$why" \] ||/  true ||/' -- bash scripts/selftest.sh selftest-needed
    FAIL AC-1 single fault: no workflow file [from root]: exits 0
         expected: 0
         actual:   1
    FAIL AC-1 single fault: no workflow file [from root]: the first line is exactly the pinned line
         expected: selftest-where: local — this tree has no .github/workflows/selftest-windows.yml
         actual:   selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
    selftest-needed: 1835 passed, 92 failed
    mutate: command exited 1; restored (verified byte-for-byte)
      322:   [ -z "$why" ] || { printf 'selftest-where: local %s %s\n' "$D" "$why"; exit 0; }

**DV-2. The new step, run on this story.** At its own GATES → REVIEW,
this story's diff touches neither the workflow nor `git-bash.conf`, so
`bash scripts/selftest-needed.sh --where` on the real tree **must**
answer `ci` (measured at planning: `doctor.sh --git-bash` exits 0 on
this machine); the orchestrator follows C-2 and C-3 from the files in
the tree, starts no local run, and after the PR opens `selftest-windows`
**must** conclude `success` on the PR's head with
`N harness suite(s) passed.` in its log before the PR is reported
ready. If `--where` answers `local` here, that is a finding about the
real tree: run the local step and say which reason it gave. No earlier
phase can run this: it needs the PR. **Owner: REVIEW.** Paste
`--where`'s line, the two `## Notes` lines, the job's
`selftest: --changed` header and last line, and its duration beside
C-8's range. The result is written in the working tree with C-3's
result line and committed with it, in the story's next commit; today
block 3h is satisfied at the REVIEW commit by DV-1's block, so nothing
forces a commit on the open PR. If `check-boundaries.sh` by then judges
each entry (HARNESS-175), see `## Notes`, "HARNESS-175".

**Result, DV-2 (REVIEW, 2026-12-26, PR #264):** as predicted. `--where`
answered `ci` on the real tree, no local self-test was started, and the job
concluded `success` on the PR's head with the suites' line in its log. The
job took 19 m 35 s for 20 of 38 suites, inside C-8's range (249 to 11,601 s
locally) and spent on CI, not on this machine. Asked right after `gh pr
create`, `gh pr checks` printed `no checks reported` and exited 1, so the
diff review's finding 2 is observed, not only argued: "not yet" and "never"
look the same on the first read.

    selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
    selftest: --changed — 20 of 38 suite(s) selected: attest boundaries ci-local dispatch doctor floors grep-count lib phase policy procedure reporting rules-trim run-queue selftest selftest-needed shipped-docs sigpipe story worktree
    20 harness suite(s) passed.
    selftest-windows success 2026-12-26T19:38:45Z 2026-12-26T19:58:20Z

The two `## Notes` lines are "Self-test left to CI at GATES → REVIEW
(2026-12-26)" and "selftest-windows (2026-12-26)".

**DV-3. The text guard, against the real file.** With the line holding
`bash scripts/selftest-needed.sh --where` deleted from the real
`.claude/harness/procedure.md`, AC-3's assertion over the real tree
**must** fail. RED cannot run this: the line is not in the file until
GREEN. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/procedure.md '/selftest-needed\.sh --where/d' -- bash scripts/selftest.sh procedure`
(the address matches one line of C-2 as written, counted on the clone of C-5; amend it
if RED amended the wrapping). Paste the failing
assertion and the restore line here.

**Result, DV-3 (GATES, 2026-12-26):** as predicted, that one assertion and
no other. Restored byte for byte.

    bash scripts/mutate.sh .claude/harness/procedure.md '/selftest-needed\.sh --where/d' -- bash scripts/selftest.sh procedure
    FAIL HARNESS-167 AC-3: step 2, as procedure.sh prints it for a story at GATES, holds C-2's eleven lines, each once, together, in order
         actual:   step 2: does not hold exactly once, as a whole line:    `bash scripts/selftest-needed.sh --where`. On `ci` (exit 1, a line
    procedure: 829 passed, 1 failed
    mutate: command exited 1; restored (verified byte-for-byte)
      405:    `bash scripts/selftest-needed.sh --where`. On `ci` (exit 1, a line

**DV-4. The raised ceilings, against the real file.** With one line of
100 bytes added inside step 2 of the real `procedure.md`, which takes
the GATES part past 15400 and the GATES print past 29700, AC-6's two
GATES assertions **must** fail and its REVIEW assertions **must** stay
green. RED cannot run this: both rows pass on arrival there, the text
that fills them not yet written. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/procedure.md '<an expression appending the line after C-2's last line>' -- bash scripts/selftest.sh rules-trim`.
Paste the two failing assertions and the restore line here.

**Result, DV-4 (GATES, 2026-12-26):** as predicted, the two GATES
assertions and no other; the REVIEW ones stayed green. The line went after
the one beginning "Cases (b) and (c)". Restored byte for byte.

    bash scripts/mutate.sh .claude/harness/procedure.md '/^   Cases (b) and (c) below stay local whatever/s/$/\n   <96 x>/' -- bash scripts/selftest.sh rules-trim
    FAIL AC-6: procedure part GATES grew by at most 2125 bytes over its 13275 at 6751f37 (ceiling 15400)
         actual:   15427 bytes, over 15400
    FAIL AC-5: what procedure.sh prints for a story at GATES grew by at most 3350 bytes over its 26350 when RED started (at most 29700)
         actual:   29735 bytes, over 29700
    rules-trim: 259 passed, 2 failed
    mutate: command exited 1; restored (verified byte-for-byte)

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-3 is the one probe against a real line of the tree, owed
because the story adds a rule over `procedure.md`. DV-4 is one more,
and the reason is the law's other clause: the two raised rows are tests
changed against a file that already satisfies them, and nothing else
would ever see them fail. DV-2 is not a mutation: it is the first real
use, observed, and the measurement of what the change saves. Each
mutation runs against the one suite that holds its assertion. Nothing
else is owed per story; the new assertions fail in RED for want of the
option and the text.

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
- PLANNED (2026-12-26): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. A re-plan against main at `75746cc` after HARNESS-166 and HARNESS-168 landed, dispatched from `/complete-story HARNESS-167` with no story active; it wrote this file only. No override was stated in its brief.
- RED (2026-12-26): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. No override was stated in its brief.
- GREEN (2026-12-26): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. No override was stated in its brief.
- DIFF-REVIEW (2026-12-26): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. Round 1, `Verdict: Ship.`, two Nice-to-haves.

## Out of scope

- **The job itself.** HARNESS-166. The workflow file and
  `git-bash.conf` are not written here; `doctor.sh` is called, not
  changed.
- **Creating a ruleset or branch protection.** The user's setting and
  the user's decision (Q-1). The story makes no call to GitHub.
- **Removing the local run.** It stays as the `local` branch and as
  anyone's option.
- **Consumers.** No workflow file, so `--where` answers `local` and
  their step is unchanged.
- **The full `gates.sh` run and `check-boundaries.sh` at GATES →
  REVIEW.** Unchanged, and still local.
- **The full self-test in cases (b) and (c) of step 2.** Still local,
  and still the full run, whatever `--where` answers. Case (a), `every
  suite`, is not a decision: on `ci` the job's run is then the full
  one.
- **The `gates` and `boundaries` checks.** Step 7 and C-3 read
  `selftest-windows` only. What the orchestrator reads of the other
  two before calling a PR green is the REVIEW block's existing text.
- **How the check is fetched.** No `gh` path, no `allowed-tools` entry
  for it: the procedure names the check, the conclusion and the log
  line.
- **`.claude/agents/lead-po.md`, `.claude/commands/advance-story.md`,
  `CLAUDE.md`.** None holds a statement this story makes false (C-4).
- **Whether the repository is public.** `--where` cannot know without
  the network. On a private repository the job is `skipped`, which C-3
  reads as not a success.
- **Trimming the GATES block to pay for the new text.** A different
  story, if Q-2 is answered that way.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All mechanical (C-7) but AC-6, whose numbers are C-6's, read out.

| AC | Suite | New | What |
|---|---|---|---|
| AC-1 | `selftest-needed` | 322 | 38 cases of `--where`, each from the root and from `src/`: exit status, whole line, one line, empty stderr (304). How doctor was asked, and that nothing was written (2). Five usage cases, 3 each (15). The header line (1) |
| AC-2 | `selftest-needed` | 24 | the run/skip mode on two of those checkouts and `--suites` on one. The control is every existing assertion, none edited but `H149_USAGE` |
| AC-3 | `procedure` | 19 | two over the real file: C-2's eleven lines together in step 2; all 114 base lines of step 2 in order. Two fixture assertions shared with AC-4, and 15 controls |
| AC-4 | `procedure` | 23 | two over the real file: step 7 in place; C-3's paragraph in place in the REVIEW block. 21 controls |
| AC-5 | `procedure`, `dispatch` | 2 + 15 | the sentence once (1), its controls (1). The bullet and the README line over the real tree (2), fixture and controls (13) |
| AC-6 | `rules-trim` | 2 | three existing expectations changed for GATES alone; one over/within control per raised bound |

Not tested by a suite: AC-5's clause that `## Notes` records the answer to
Q-1. Read by hand: it does ("The answers (2026-12-26)"). A suite may not
judge a story file, which a consumer does not have.

## Handoff: RED -> GREEN

RED ran as `claude-opus-5-6` (dispatched on the RED row, `opus`).

**Run them:** `bash scripts/selftest.sh selftest-needed procedure dispatch rules-trim floors`
(561 s here; `selftest-needed` alone about 330 s).

**Files touched:** `.claude/tests/selftest-needed.test.sh`,
`.claude/tests/procedure.test.sh`, `.claude/tests/dispatch.test.sh`,
`.claude/tests/rules-trim.test.sh`, `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh`, and this file. The Contract is not amended.

| Suite | Floor | Now | With the contract built |
|---|---|---|---|
| `selftest-needed` | 1581 → 1927 | 1611 passed, 316 failed | 1927, 0 |
| `procedure` | 786 → 830 | 825 passed, 5 failed | 830, 0 |
| `dispatch` | 355 → 370 | 368 passed, 2 failed | 370, 0 |
| `rules-trim` | 259 → 261 | 261 passed, 0 failed | 261, 0 |
| `floors` | 9 | 9 passed, 0 failed | not run there |

The last column was measured on a scratch clone outside the worktree, with
C-1 built in about 30 lines and C-2 to C-4 applied; nothing of it is in the
tree. The three `FAIL <suite> did N units of work` lines are the raised
floors and go with GREEN.

**The closing runs,** on one tree:

    bash scripts/selftest.sh selftest-needed procedure dispatch rules-trim floors   exit 1
    last:     3 of 5 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261226T183910Z.114587.log
    bash scripts/selftest.sh sigpipe grep-count shipped-docs boundaries             exit 0
    last:     4 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261226T184911Z.182689.log
    bash scripts/gates.sh --fast                                                    exit 0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261226T190508Z.256628.log

`--fast` is green because every gate here is unconfigured; it says nothing
about these tests.

**The failures.** Every failing title of the first log, its count in front
(8 is four assertions from the root and four from `src/`):

```
  1 FAIL HARNESS-167 AC-5: complete-story's GATES → REVIEW bullet holds C-4's eight lines, each once, together, in order
  1 FAIL HARNESS-167 AC-5: README.md's selftest-windows.yml bullet opens with C-4's line and no longer says `not a required job`
  1 FAIL HARNESS-167 AC-3: step 2, as procedure.sh prints it for a story at GATES, holds C-2's eleven lines, each once, together, in order
  1 FAIL HARNESS-167 AC-3: every line step 2 had is still there, unchanged and in the same order, the one line C-2 names in its two halves
  1 FAIL HARNESS-167 AC-4: the GATES block holds step 7 whole, directly after step 6
  1 FAIL HARNESS-167 AC-4: the block a story at REVIEW is shown holds C-3's paragraph whole: ready only on `success` and the log line, anything else a CI failure
  1 FAIL HARNESS-167 AC-5: the procedure says once that it requires the check, and GitHub only if the repository has a rule that does
  1 FAIL AC-3: `--floors main extra` prints exactly the three-line usage text on stderr
  1 FAIL AC-3: `--floors -x` prints exactly the three-line usage text on stderr
  1 FAIL AC-3: `--floors --suites` prints exactly the three-line usage text on stderr
  1 FAIL AC-3: `--suites --floors` prints exactly the three-line usage text on stderr
  1 FAIL AC-3: `main --floors` prints exactly the three-line usage text on stderr
  8 FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths
  1 FAIL C-1: doctor was asked once per run, with --git-bash and nothing else
  8 FAIL AC-1: a doctor that exits 0 and also writes to stderr is still ci, its stderr not passed on
  8 FAIL C-1: --where does not ask whether a self-test is needed: a source-only diff is ci too
  8 FAIL AC-1 single fault: no workflow file
  8 FAIL C-1 order: no workflow, a changed record and a failing doctor give the workflow's line
  8 FAIL C-1 order: a workflow the diff DELETES is looked for on disk: absent, not changed
  8 FAIL AC-1 single fault: selftest-windows.yml edited and not committed
  8 FAIL AC-1 single fault: selftest-windows.yml edited and staged
  8 FAIL AC-1 single fault: selftest-windows.yml edited and committed
  8 FAIL AC-1 single fault: git-bash.conf edited and not committed
  8 FAIL AC-1 single fault: git-bash.conf edited and staged
  8 FAIL AC-1 single fault: git-bash.conf edited and committed
  8 FAIL C-1: the record renamed counts under its old name
  8 FAIL C-1 order: both changed names the record
  8 FAIL C-1 order: a changed workflow and a failing doctor give the diff's line
  8 FAIL C-1 order: a changed workflow and no doctor give the diff's line
  8 FAIL AC-1 single fault: an UNTRACKED workflow
  8 FAIL control: the checkout the untracked record goes into is ci without it
  8 FAIL AC-1 single fault: an UNTRACKED record
  8 FAIL C-1: `--where release` compares against release, where the record is changed
  8 FAIL C-1 control: `--where main` on the same checkout is ci
  8 FAIL AC-1 single fault: doctor exits 1 with two STALE rows and the hint: the first row, trimmed, its inner blanks kept
  8 FAIL AC-1: doctor exits 2 with stderr alone: stderr's line
  8 FAIL AC-1: doctor exits 3 and prints nothing: no output
  8 FAIL C-1: blank lines first, a CR, tabs, a star, percents and a backslash: stdout's first non-blank line, literally, before stderr's
  8 FAIL C-1: a stdout of blank lines is not a line: stderr's first non-blank one
  8 FAIL C-1: both streams blank: no output
  8 FAIL AC-1: no doctor in the tree
  8 FAIL C-1: the script run from another tree asks that tree's doctor and looks for the workflow in the checkout
  8 FAIL C-1 order: no merge base and a failing doctor give the diff's reason
  8 FAIL AC-1: neither origin/main nor main resolves
  8 FAIL AC-1: git diff fails
  8 FAIL AC-1: git ls-files fails
  8 FAIL control: the same git refusing nothing is ci
  8 FAIL AC-1: an awk that fails, so the changed paths cannot be read
  8 FAIL AC-1: no paths.conf
  8 FAIL AC-1: a lib.sh that fails to load, its error kept off stderr
  8 FAIL AC-1: outside any git checkout
  1 FAIL C-1: `--where -x` prints exactly the usage text, its --where line last, on stderr
  1 FAIL C-1: `--where main extra` prints exactly the usage text, its --where line last, on stderr
  1 FAIL C-1: `main --where` prints exactly the usage text, its --where line last, on stderr
  1 FAIL C-1: `--where --suites` prints exactly the usage text, its --where line last, on stderr
  1 FAIL C-1: `--suites --where` prints exactly the usage text, its --where line last, on stderr
  1 FAIL C-1: the script's header has the line `#   bash scripts/selftest-needed.sh --where [base-ref]`, once
```

What `--where` gives today, on this tree:

```
$ bash scripts/selftest-needed.sh --where; echo "exit $?"
usage: bash scripts/selftest-needed.sh [base-ref]
       bash scripts/selftest-needed.sh --suites [base-ref]
       bash scripts/selftest-needed.sh --floors [base-ref]
exit 2
```

and the first case in the log:

```
    FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths [from root]: exits 1
         expected: 1
         actual:   2
    FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths [from root]: the first line is exactly the pinned line
         expected: selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
         actual:   
    FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths [from root]: stdout is exactly one line
         expected: 1
         actual:   0
    FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths [from root]: nothing on stderr
         expected: 
         actual:   usage: bash scripts/selftest-needed.sh [base-ref]
                bash scripts/selftest-needed.sh --suites [base-ref]
                bash scripts/selftest-needed.sh --floors [base-ref]
    FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths [from subdir]: exits 1
         expected: 1
         actual:   2
    FAIL AC-1: all three hold, the diff holding names that only begin or end like the two paths [from subdir]: the first line is exactly the pinned line
         expected: selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
```

**Why these are the right failures.** In all 304 of the option's cases the
script exits 2 with an empty stdout and the usage text on stderr, because
`--where` is an unknown `-` argument: the option is missing, and no fixture
fault is involved. The same fixtures answer correctly in the modes that exist
(24 assertions, green), and all 346 pass on the clone. The ten usage-text
failures (five of them HARNESS-149's titles) lack the fourth line; the header
line is absent; the seven text failures name C-2's, C-3's and C-4's lines as
not there. Every suite ran to its end.

**Which criterion each belongs to.** AC-1: every `--where` case, how doctor
was asked, the usage cases, the header line. AC-2: HARNESS-149's five, through
the edited `H149_USAGE`. AC-3, AC-4, AC-5: as their titles say. AC-6: none
fails, see below.

**What the tests pin.**

- The six lines of C-1 whole, their order, the exit status, and an empty
  stderr on all of them. `<reason>` exactly for: not a git checkout, `lib.sh`
  not loading, no `paths.conf`, no base, no merge base, `git diff` failing,
  `git ls-files` failing, and the classify step failing.
- Doctor is run once, as `--git-bash` and nothing else, from beside the script
  (`$SELF_ROOT`); the workflow is looked for in the checkout (`$TOP`).
- The usage text whole, and one header line exactly
  `#   bash scripts/selftest-needed.sh --where [base-ref]`.
- C-2, C-3 and C-4's lines byte for byte (paste them from the Contract), where
  C-2 to C-4 put them; step 7 with a blank line after it; every base line of
  step 2.

**What they do not pin.** Whether doctor is run when an earlier reason already
applies; the rest of the header block's words; where in the script the mode
lives; `VERSION` (C-10 is yours: 189).

**Three things that would go wrong quietly.**

1. The library's own error reaches stderr in the other modes, by design
   (HARNESS-077). `--where` must keep stderr empty there too. Silencing stderr
   before the arguments are judged also swallows the usage text: the first
   draft on the clone did that, and three usage cases caught it.
2. `changed=...` is computed by an `awk | sort` whose failure nothing checks.
   In the other modes the classify step fails after it and answers `run`. A
   `--where` that answers before that step says `ci` when `awk` fails, over a
   diff nobody read. Seen on the clone; it answers after the classify step now,
   and the case "an awk that fails" holds it.
3. C-4's new README line is long and is one line in the file. It is not wrapped.

**Passed on arrival:** 89 of the 407 new assertions, without the option or
the text.

- `selftest-needed`, 35: the 24 AC-2 readings of the modes that exist; exit 2
  and empty stdout of the five usage cases (10), true today because `--where`
  is itself a usage error; "--where wrote nothing" (1), true because it does
  nothing. DV-1 does not reach these. The 24 are AC-2's claim that nothing
  moves, and the existing suite is what discriminates there.
- `procedure`, 39, and `dispatch`, 13: the fixtures and controls. They run on
  files the suites write, so they are the same in RED and GREEN.
- `rules-trim`, 2 new and 3 changed: AC-6's rows pass because the text that
  fills them is absent (14479 and 28787 bytes today, under 15400 and 29700).
  **DV-4 earns them.** The two new controls make each bound fire at one byte
  over, on a GATES block of filler, whatever the real block's size.

**Control values,** measured on the scratch clone with the contract built.
GREEN confirms the first row on the shipped tree; the others are GATES':

| Tree | Expected | Measured |
|---|---|---|
| contract built | nothing red | the four suites pass whole, as in the first table |
| DV-1's shape: every `local` line but the diff-cannot-be-computed one answers `ci`, exit 1 | "no workflow file" red on its line and its exit status | 92 red: line and status, from both directories, of 23 cases, that one among them |
| DV-3: the line holding `selftest-needed.sh --where` deleted (one line) | AC-3's paragraph assertion red | `procedure: 829 passed, 1 failed`, that one, naming the line |
| DV-4: a 100-byte line after C-2's "Cases (b) and (c)" line | the two GATES assertions red, REVIEW green | `rules-trim: 259 passed, 2 failed`: `15427 bytes, over 15400` and `29735 bytes, over 29700` |
| a GATES part of 15401 and of 15400 bytes | over, within | `15401 bytes, over 15400`, `within` |
| a GATES print of 29701 and of 29700 bytes | over, within | `29701 bytes, over 29700`, `within` |

Also whole on the clone, with every text and the README line in: `boundaries`
751, `reporting` 53, `shipped-docs` 27, `policy` 44, `story` 103, all 0 failed.
C-5 had left `boundaries`, the README line and a changed script to RED.

So C-6's four sizes hold with the text applied (15327 and 29635, plus 100,
are DV-4's two numbers). DV-1's expression depends on how you write the
script; one place that prints every `local` line gives it one line to change.

**C-5, the needles repeated against the tree.** Needles that read a line this
story rewrites or the step or bullet it grows, and what became of each:

| Needle | Where | Criterion | Edited |
|---|---|---|---|
| `H149_USAGE` | `selftest-needed` | AC-2 | yes, the fourth line |
| `H154_PART_CEILS` row GATES, and the assertion that reads the table's sums | `rules-trim` | AC-6 | yes, GATES alone |
| the five bounds' assertion, the per-phase loop and its "over for every phase" control | `rules-trim` | AC-6 | yes, through `h156_grow`: GATES 850 more; the other four values and loop titles are as they were |
| `floors_step_problems`, `FSP_N1` to `FSP_N5` | `selftest-needed` | AC-3 | no |
| `procedure_problems`: `STEP_NEEDED`, `STEP_SELFTEST`, `STEP_FULL`, `STEP_WORDS`, `FULL_WHEN`, the `CH_*` lines, the step order | `procedure` | AC-3, AC-4 (step 7) | no |
| `S2_RUN`, `S2_RUN_NOT` and the rest of S-2 | `dispatch` | AC-3 | no |
| the bullet guards of `procedure` and `dispatch` (`BULLET_REVIEW`, `STEP_NEEDED`, `STEP_SELFTEST` in the bullet) | both | AC-5 | no |
| `H126_HDR`'s `bash scripts/selftest-needed.sh [base-ref]` = 1 | `selftest-needed` | AC-2 | no |

The lines at `dispatch.test.sh` 746 and 818 that hold "on the same answer"
and "its schedule", and `selftest-needed.test.sh`'s `FSP_BEFORE`, are fixtures
of their own text. No needle reads README.md's line, C-3's neighbours or
`not a required job`. All of the "no" rows pass on the clone with the text in.

**Path names (C-5).** `selftest-needed.test.sh` builds the three names from
halves (`H167_DOC`, `H167_WF`, `H167_CF`) and declares nothing; its pinned
real-tree selections (8, 8 and 12 suites) pass unedited. Each doctor there is
a stub the fixture writes, never the real one.

**C-9 was checked against the tree** with its own grep. The callers that run
the script are the ones it lists: `selftest.sh` lines 386 and 425,
`selftest-windows.yml` line 73, and `gates.yml` through `selftest.sh --ci`.
Not on the list, and none of them a caller: `selftest.sh` line 380, which only
checks that the file exists; the step's command as text in
`ci-local.test.sh` lines 631 and 782; comments in both workflows,
`selftest.sh`, `floors.conf` and `attest.test.sh`; and the text in
`procedure.md`, the two commands and `CLAUDE.md`. Nothing but `H149_USAGE`
reads the usage text whole.

**README.md** is a project's own after bootstrap, so its one reading of the
real tree goes through `left_pin`, with `LEFT_SINCE_README="HARNESS-167"` in
`dispatch.test.sh`. This story file must therefore never be pruned.

**Declined, in these words: RED did not run DV-1, DV-2, DV-3 or DV-4.** There
is no `--where` and no text here to break, and no pull request. The clone's
numbers above are expectations, not those verifications. Owners: GATES,
REVIEW, GATES, GATES.

**Two things to know.**

- Five existing titles say "the three-line usage text" and now compare four
  lines. AC-2 allows only the constant to be edited, so they stand.
- `h167_base_problems` holds step 2's 114 base lines as a literal. A later
  story may add lines freely; one that rewrites a line changes it there too.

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

## Diff review

What this change does: `bash scripts/selftest-needed.sh --where` now answers `ci` (exit 1) or `local` (exit 0), saying whether the Windows CI job can stand in for the local self-test. The procedure's step 2 asks it on `run`; on `ci` no local self-test starts, and a new step 7 plus a REVIEW paragraph hold the PR as not ready until the `selftest-windows` check is `success` on the head commit with `N harness suite(s) passed.` in its log. `complete-story.md` and `README.md` say the same, and the two GATES size bounds are raised as the user approved.

What I checked: the whole diff from `75746cc`, and the neighbours: `selftest-windows.yml`, `gates.yml`, `selftest.sh` (`--ci`, `--changed`), `doctor.sh --git-bash`, `procedure.sh`, `refresh-harness.sh`, and the story's criteria, Contract, Out of scope, Notes and DV results. Load assumed: one orchestrator, one worktree, one call per story.

I ran `--where` in a scratch clone at `88484c1` (now deleted). Its `origin/main` resolved to merge base `75746cc`, the same as the worktree.

- **Answered `ci`, exit 1, stderr 0 bytes:** from the root and from `docs/`; with stdin closed, fd 3 closed, fd 3 in use, and stdin a pipe; under `bash -x`; with untracked near-miss names (`x/.github/workflows/selftest-windows.yml`, `git-bash.conf.bak`).
- **Answered `local`, exit 0:** `git-bash.conf` edited and uncommitted; the workflow staged; the workflow renamed by case; base `nosuch`; a bad `GIT_DIR`; a `PATH` with no `bash` on it.
- **Usage, exit 2, four lines:** `--where -x` and `--where a b`.

**Answers to the brief's questions**

- **`ci` where the job would not run the same selection:** I found no case inside the story's scope. The private-repository case (job `skipped`) is declared in Out of scope and is read as a failure by the REVIEW paragraph. A consumer gets no workflow from `refresh-harness.sh` (it never touches `.github/workflows`), so it answers `local`.
- **Other modes:** unchanged apart from the fourth usage line. Every other edit to the script is guarded by `MODE = where` and exits inside the block. This is from reading the diff, not from running the two versions side by side.
- **Procedure texts:** step 2's unedited "only with both" sentence reads against the new "on step 1's `Verdict: Ship.` alone". The `ci` branch leaves the step before that sentence, and AC-3 holds the base lines still, so this is not a finding. Steps 1, 2, 3, 7, the three full-run cases, the REVIEW paragraph, the `complete-story.md` bullet and `CLAUDE.md` otherwise agree.
- **Tests passing for a wrong reason:** I found none.
  - Every `--where` assertion compares a whole line, the exit status, the line count and an empty stderr.
  - The fake `git` and `awk` cases expect messages only the fault can produce, and `expect` and `assert_eq` use no awk themselves.
  - `PATH=... expect` reaches the child `bash` because bash exports a pre-function assignment to the function's children.
  - The procedure and dispatch guards report "lacks" on an empty print, so a failing `procedure.sh` cannot read as silence.
- **README line:** see finding 1.

**Nice to have:**

1. **The README no longer says whether GitHub requires the Windows job** (`README.md:396-419`)
   - **What this is:** The CI section opens "Two required jobs" and then lists four bullets: `gates.yml`, `boundaries.yml`, `selftest-windows.yml` and the deploy template.
   - **Problem:** The removed words "not a required job" were the only thing telling a reader the third bullet is not one of the two. The new line says the procedure waits for it, and the user's answer to Q-1 was "no rule", so GitHub does not require it.
   - **Fix:** Add a clause later in the same bullet of `README.md`, such as "GitHub requires it only if the repository has a rule that does", without the phrase `not a required job`. The opening line and its test stay as they are. `README.md` classifies as `docs`.
   - **If we skip it:** A reader counts three jobs under a heading that says two. Nothing breaks.
   - **Route:** GATES

2. **The REVIEW paragraph does not separate "not reported yet" from "never reports"** (`.claude/harness/procedure.md:590-602`)
   - **What this is:** The paragraph a story at REVIEW is shown, which says to wait with one command and treats a check that never reports as a CI failure.
   - **Problem:** The Contract (C-3) itself records that `gh pr checks <n> --watch`, asked in the first seconds after the PR opens, finds no check and returns at once. The printed text carries no word of that, so an orchestrator reading only the block can take an empty first answer as "never reports" and dispatch a REVIEW-row `lead-po` for nothing.
   - **Fix:** One short clause in the paragraph in `.claude/harness/procedure.md`, with the pinned copy in `.claude/tests/procedure.test.sh` (`H167_READ`). The REVIEW print has 12 bytes to spare under its unraised bound, so other words must be cut to fit. Decide after DV-2, which is the designed observation of exactly this step.
   - **If we skip it:** At worst one wasted dispatch on a story's first read of the check; it fails safe, never to "ready".
   - **Route:** RED

Not checked: I ran no suite and no gate (read-only brief), so the test files are judged by reading plus the story's DV-1, DV-3 and DV-4 output; nothing was run on Ubuntu; and how `gh` actually behaves against the live check is DV-2's, at REVIEW.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-26T19:23:14Z
    commit: 2d52db8 (working tree had uncommitted changes)
    tree:   e658eac8340d9c1fa201e73d227baa99e35c06df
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
  decided item 8). Per-run cost added: one `selftest-needed.sh --where`
  call per harness story at GATES → REVIEW, which runs `doctor.sh
  --git-bash` once (three version commands). Removed on `ci`: the local
  run, 249 to 11,601 seconds measured.
- Re-planned 2026-12-26 by a `lead-po` dispatch on the PLANNED row,
  against main at `75746cc`, with no story active. The story was still
  at PLANNED, so the criteria changed without an `## Amendments` entry;
  each change is listed below.

**What the re-plan found (2026-12-26).** Each is a statement of the
first plan checked against the tree.

1. *`lead-po.md` restates the self-test sentence.* It does not: release
   179 (HARNESS-156) moved it into `procedure.md`. AC-5 and `touches:`
   drop the file.
2. *The `ci` paragraph and the read of the check are both in the GATES
   block.* `procedure.sh` shows a story at REVIEW only the REVIEW → DONE
   block, and the check is read at REVIEW. C-3's paragraph is in that
   block, with step 7 as a pointer (AC-4).
3. *`success` means the suites ran.* It does not: the job passes on
   `skip`, is `skipped` on a private repository, and never reports on a
   PR that conflicts with `main` (Context). C-3 reads the log line too.
4. *Step 2 can take a paragraph.* The GATES part was 21 bytes under its
   ceiling and the GATES print 63 under its bound, both in
   `rules-trim.test.sh`, which the first plan did not name. AC-6, C-6
   and Q-2 are new, and the suite joins `touches:`.
5. *`--where` leaves every other output byte for byte.* The usage text
   is pinned whole by one constant, and a fourth mode adds a line to it
   (AC-2, C-5).
6. *"`<doctor's STALE line>`".* `doctor.sh --git-bash` prints up to
   three STALE rows and a hint on exit 1, and on exit 2 nothing on
   stdout and one line on stderr. C-1 pins which line is quoted and the
   exit status beside it.
7. *"An unreadable file" as an AC-1 fixture.* Not portable on Windows.
   AC-1 names `doctor.sh` exiting 2, which is what an unreadable record
   gives.
8. *The `## Notes` result line is written when the check concludes.* On
   an open PR a commit of that line moves the head and starts the job
   again. C-3 keeps it uncommitted until the story's next commit and
   names the head commit it was read for.
9. *Step 3's "only with both" rule.* It would have refused every `ci`
   story. C-2's paragraph says step 3 goes on the verdict alone, and
   the old sentence is not edited.
10. *`README.md` says the job is "not a required job".* After this
   story the procedure waits for it. One line changes (AC-5, C-4).
11. *Nothing else demands the local run.* Checked: no hook, no
   `check-boundaries.sh` block and no `plan.sh` or `phase.sh` path
   reads a self-test record (`grep -n selftest` over `.claude/hooks`,
   `scripts/check-boundaries.sh`, `scripts/plan.sh`, `scripts/phase.sh`
   finds none). The only demand is step 2's own closing sentence, which
   item 9 covers, and `complete-story.md`'s bullet, which C-4 covers.

**Criteria changed at this re-plan (before / after).**

- AC-1. Before: "Given no `doctor.sh`, an unreadable file or any error,
  then `local`." After: no `scripts/doctor.sh`, a `doctor.sh --git-bash`
  that exits 2 or any other non-zero status, or a diff that cannot be
  computed; plus "stdout is that one line and stderr is empty", and the
  diff fault made committed, uncommitted and untracked.
- AC-2. Before: no option and `--suites`, byte for byte, no assertion
  edited. After: `--floors` too; the usage text gains one line and the
  one constant that pins it is edited.
- AC-3. Before: the step's existing text "byte for byte the base's",
  and "on `local` do as today; on `ci` ... go on". After: every base
  line unchanged and in order except one line split in two; on `ci` no
  self-test at all in the worktree and step 3 on the verdict alone;
  "anything else is `local`".
- AC-4. Before: C-3's paragraph in "the same block" (GATES), ready
  "only on `success`", control "the `only on` line removed". After: the
  paragraph in the REVIEW block and step 7 in the GATES block; ready
  needs `success` on the head commit **and** the log line; `skipped`,
  `cancelled`, never reporting and a `success` without the line are
  failures; two controls, on the `success` line and on the `(the job
  ran no suite)` line.
- AC-5. Before: `complete-story.md` and `lead-po.md`, "in C-4's words".
  After: `complete-story.md` and `README.md`; `lead-po.md` dropped.
- AC-6. New: the two GATES size bounds, and the REVIEW ones unraised.

**PO decisions.**

- **PO-1.** `lead-po.md` is out of scope (item 1).
- **PO-2.** The read of the check lives in the REVIEW → DONE block;
  step 7 points at it (item 2).
- **PO-3.** Ready means `success` and the log line `N harness suite(s)
  passed.`. Because that line catches a job that selected nothing,
  `--where` treats only the workflow and `git-bash.conf` as "the job's
  own": a change to `selftest-needed.sh` or `selftest.sh`, which this
  story itself makes, still answers `ci`.
- **PO-4.** `CLAUDE.md` and `advance-story.md` are not edited;
  `README.md` gets one line.
- **PO-5.** On `ci` nothing runs locally, the `--floors` suites
  included: the job enforces the same floors in the same suites.
  Cases (b) and (c) of the full run stay local; case (a) is the job's.
- **PO-6.** The result line is never a commit of its own on the open
  PR. It names the head commit and travels with the story's next
  commit, the REVIEW → DONE commit if there is no other.
- **PO-7.** The usage text gains a fourth line, as it gained a third in
  HARNESS-149.
- **PO-8.** The GATES part ceiling goes 14500 → 15400 and the GATES
  print bound 28850 → 29700, each the measured size rounded up to the
  next hundred. The REVIEW bounds are not raised. Subject to Q-2.
- **PO-9.** On a non-zero `doctor.sh`, the `local` line carries the
  exit status and doctor's first line, from stdout else stderr.

**Questions for the user.** The Contract is written for the recommended
answer to each. Record the answers here before the story leaves
PLANNED.

- **Q-1 (answered 2026-12-26, option (a): no rule). Does `main` get a GitHub rule requiring
  `selftest-windows` (and `gates`, `boundaries`)?**
  (a) No rule; the procedure alone requires the check. Recommended.
  (b) A ruleset requiring the three checks, with the user as a bypass
  actor so the REVIEW → DONE commit can still be pushed to `main`.
  (c) The same ruleset with no bypass; the DONE commit then needs a PR
  of its own each time.
  What differs: under (a) nothing stops a person merging a red PR, and
  the only reader of the check is the orchestrator. Under (b) and (c)
  GitHub refuses the merge until the checks pass, but it counts a
  `skipped` check as passing, so C-3's log line is needed either way.
  The story's text is the same under all three (C-4's sentence is
  conditional, and the README line does not say "required"); only this
  note changes. Why (a): the user merges every PR and reads the checks
  then, a rule can be added at any time without a story, and (b) adds
  a bypass that also lets a direct push skip the checks it requires.
- **Q-2 (answered 2026-12-26, option (a): raise them). May this story raise the two GATES size bounds in
  `rules-trim.test.sh`?** Both were the user's decisions (HARNESS-155
  PO-2, HARNESS-156 PO-5).
  (a) Raise them, 14500 → 15400 and 28850 → 29700. Recommended.
  (b) Hold them and cut about 850 bytes from the GATES block first,
  for example step 2's history of measured durations. That rewrites
  lines AC-3 holds still and several needles read (`Windows`, `other
  test runs`), so it is a story of its own before this one.
  (c) Hold them and do not add the text: the story cannot be built.
  What differs: under (a) an orchestrating session at GATES is sent
  848 more bytes each turn, and on `ci` stops making a run measured at
  249 to 11,601 seconds; under (b) the GATES block gets no longer, at
  the cost of a second story and a later start.
- **Q-3 (settled 2026-12-26: this one first). This story before HARNESS-175, or after?** They
  collide on `VERSION` and the two floors files, so they cannot run
  together. Recommended: this one first. See "HARNESS-175" below.

**The answers (2026-12-26).** The user, asked by the orchestrator: Q-1,
"No rule"; Q-2, "Raise them". `main` has one ruleset, "Do not delete"
(deletion, non-fast-forward), read the same day. Q-3 was not put to them as
a question: they started this story, and HARNESS-175 has not started. The
story is driven by `/complete-story`, as they typed it, though `plan.sh`
now recommends `/advance-story` for its six criteria.

**HARNESS-175.** That story makes `check-boundaries.sh` judge each
deferred verification on its own, and its Q-1 (open with the user)
recommends refusing an entry owned by REVIEW that holds no result
while the story is at REVIEW. DV-2 here cannot hold a result before
the PR exists: it observes the PR's own check, and step 5 runs
`check-boundaries.sh` before the push. Today block 3h judges the
section as a whole and DV-1's block satisfies it. If HARNESS-175 lands
first with that answer, step 5 refuses this story and the `boundaries`
check is red from the PR's first commit until a second, docs-only
commit pastes DV-2's result, which moves the head and runs
`selftest-windows` again, the loop PO-6 exists to avoid. So: this
story first; and whatever HARNESS-175 decides for a REVIEW-owned
entry has this case to answer. If it does land first, DV-2's result
and C-3's line go in one docs-only commit on the PR, the check is read
again on the new head, and that second line goes in the REVIEW → DONE
commit.

**C-5, how it was measured.** A clone of `75746cc` in a scratch directory
outside the worktree, with C-2, C-3 (step 7 and the paragraph) and
C-4's `complete-story.md` lines applied by `awk`, then
`bash scripts/selftest.sh <suite>` one suite at a time: `rules-trim`,
`procedure`, `dispatch`, `reporting`, `attest`, `selftest-needed`,
`run-queue`, `refresh` on the final wording, and `story`, `policy`,
`phase`, `shipped-docs` on a first draft that differed in step 7 and
C-3 by a few words. Only `rules-trim` failed, in the two assertions
C-6 names (`15327 bytes, over 14500` and `29635 bytes, over 28850`).
Nothing in the repository was written by it. It is evidence about the
text, not about `--where`, which does not exist yet.

- It shares `selftest-needed.sh` and its suite with HARNESS-149
  (DONE), and `procedure.md`, `VERSION` and the floors files with most
  of the backlog: collisions, which `touches:` declares.
- **RED verified (2026-12-26):** `attest.sh check` answered `fresh` for all three of the handoff's runs, so none was repeated. The first log ends `3 of 5 harness suite(s) FAILED.`: `selftest-needed` 316, `procedure` 5 and `dispatch` 2 failing, each for the missing option or text, and three floor lines that follow from them; no shell error in it. The test diff was read whole apart from `dispatch`'s controls.
- **GREEN verified (2026-12-26):** the diff was read whole; `attest.sh check` answered `fresh`, `exit: 0` for all three closing runs, so none was repeated. The logs: `selftest-needed` 1927, `procedure` 830, `dispatch` 370, `rules-trim` 261, `floors` 9, `sigpipe` 91, `grep-count` 38, `shipped-docs` 27, `lib` 356, all 0 failed. Every control value of the handoff that GREEN owned was measured as recorded, the four sizes included (15327, 29635, 4357, 18665).
- GATES (2026-12-26): GREEN's full gate run stands, tree e658eac8340d9c1fa201e73d227baa99e35c06df; not run again. `mutate.sh --check` clean after DV-1, DV-3 and DV-4. DV-3's lone assertion is also the one mutation of the handoff's table the procedure asks for. No GATES dispatch was needed.
- Self-test left to CI at GATES → REVIEW (2026-12-26): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- **Diff review round 1 (2026-12-26):** ship, two Nice-to-haves, neither fixed here. Finding 1: the README's CI section says "Two required jobs" and its Windows bullet no longer says GitHub does not require that job; one clause later in the bullet would say so. Finding 2: the REVIEW paragraph does not tell "not reported yet" from "never reports"; decide it from what DV-2 shows. Both are reported to the user.
- selftest-windows (2026-12-26): success on 329a1177012d575c0a3953ddcd197ad2c588865c, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51998368508, 19m35s, 20 harness suite(s) passed.
- CI on PR #264, same head: boundaries 4 s; gates 2m27s, `38 harness suite(s) passed.`, 12111 assertions against 12046 declared. No time is near a limit (selftest-windows' is 150 min). This line, the one above and DV-2's result stay uncommitted until the REVIEW → DONE commit (C-3).
- Count, for the record: of the 407 new assertions 318 failed in RED and 89 passed on arrival; the 323 failures of the RED commit's title include HARNESS-149's five existing usage-text assertions.
