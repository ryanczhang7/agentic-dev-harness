---
id: HARNESS-127
title: A push run is skipped only when a passing pull request run proved its tree
slug: a-push-run-is-skipped-only-when-a-passin
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-127-a-push-run-is-skipped-only-when-a-passin
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/proven-tree.sh, .claude/tests/proven-tree.test.sh, .claude/tests/floors.conf, .claude/tests/selftest.test.sh, .github/workflows/gates.yml, CLAUDE.md, .claude/state/README.md, .claude/harness/VERSION]  # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

The audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, finding CI-1 and
`## Decided` item 4. A project that cannot require pull request checks
keeps `push: branches: [main]` on its gates workflow, because main is
otherwise a tree nothing has judged; the upstream `gates.yml` header says
so. The consumer read for this story is that case: a private repository on
a plan without branch protection, whose gates workflow runs two
`windows-latest` jobs (75 and 60 minute caps) on every pull request and
again on every push to main. The audit puts those push runs at 44% of its
billed minutes, and most of them re-test a tree a pull request run had
just passed.

The decision this story implements: a push run may be skipped **only on
proof** that its tree is one a successful pull request run of the same
workflow already judged. Upstream delivers the mechanism, tested, and the
documentation in the `gates.yml` header. It does not edit any consumer's
workflow, and the harness repository's own workflows do not use it: they
have no push trigger.

**The decision is the audit's; its evidence is not settled, and this story
does not depend on it.** The audit's "79 of 84 merge commits" was inferred
from timestamps, not tree hashes, and was not re-measured here: the tree a
pull request run judged is the tree of GitHub's merge ref at that moment,
which is recorded nowhere after the fact. That is the reason the mechanism
needs a marker, and it means the mechanism itself is the measurement: the
consumer that adopts it counts `proven` answers against `full` ones. The
saving is carried here as a deterministic criterion on fixtures (AC-1: the
answer is `proven` and nothing else needs to run), not as a number of
minutes.

**What a skip gives up, said plainly.** The audit found 9 of those 79 push
runs failing where the pull request run had passed on what it took to be
the same tree, cause not known. A skipped push run cannot show that. Two
things keep the sampling: a scheduled full run, which the documented
pattern includes, and the always-full rule for lockfile, toolchain and
workflow changes, which is also what keeps main's build cache seeded.

The required gate that fails if this breaks is `selftest`: the cases are a
new suite, `.claude/tests/proven-tree.test.sh`, with `gh` stubbed and
`git` real.

## Acceptance criteria

- **AC-1 (proof)** — Given a fixture repository whose `HEAD` is a merge
  commit with tree `T`, changing only a source file against its first
  parent, and a stubbed `gh` that reports: a merged pull request whose
  merge commit is `HEAD` and whose head is `H`; an unexpired artifact named
  `proven-tree-T` belonging to run `R`; and run `R` as event
  `pull_request`, conclusion `success`, head `H`, on this workflow's file;
  when `bash scripts/proven-tree.sh check` runs with
  `GITHUB_EVENT_NAME=push`, then it prints one line beginning
  `proven-tree: proven`, naming `T` and run `R`, writes `proven=true` to
  the file `GITHUB_OUTPUT` names, and exits 0.
- **AC-2 (anything else runs in full)** — Given the fixture of AC-1
  changed in exactly one respect, when `check` runs, then it prints one
  line beginning `proven-tree: full`, giving that respect as the reason,
  writes `proven=false`, and exits 0. Each of these, one at a time:
  1. no artifact named for `T` (a moved base: the pull request run judged
     a different tree);
  2. the artifact is expired;
  3. run `R` concluded anything but `success`, or is still in progress;
  4. run `R`'s event is not `pull_request`;
  5. run `R` belongs to a different workflow file;
  6. run `R`'s head is not `H` (a marker planted by another pull request);
  7. no merged pull request has `HEAD` as its merge commit (a direct push);
  8. the diff against the first parent names a path under `.github/`;
  9. it names a lockfile or manifest (`classify` calls it `manifest`);
  10. it names a toolchain file of Contract C-4, or a path matching
      `PROVEN_TREE_FULL_ON`;
  11. `HEAD` has no parent in the checkout (a shallow clone);
  12. `GITHUB_EVENT_NAME` is not `push`;
  13. `gh` is not on `PATH`, or any `gh` call exits non-zero, or prints
      something that is not the shape C-3 expects;
  14. `GITHUB_REPOSITORY`, `GITHUB_SHA` or `GITHUB_WORKFLOW_REF` is unset,
      or `GITHUB_SHA` is not `HEAD`.
  *Control:* AC-1's fixture is the same fixture with none of these, so
  each case shows one condition deciding the answer, and AC-1 shows the
  answer is not `full` for every input.
- **AC-3 (a squash merge is proven the same way)** — Given a fixture whose
  `HEAD` has one parent, tree `T`, and the same three `gh` answers as
  AC-1, when `check` runs, then the answer is `proven`: the proof is the
  tree and the pull request the API ties to the commit, not the number of
  parents.
- **AC-4 (record)** — Given a checkout with tree `T` and
  `GITHUB_EVENT_NAME=pull_request`, when
  `bash scripts/proven-tree.sh record` runs, then it writes `name=proven-tree-T`
  and `path=<file>` to `GITHUB_OUTPUT`, creates that file holding `T` and
  a newline, prints one line saying so, and exits 0; and given any other
  event it writes nothing, prints one line saying it records only on
  `pull_request`, and exits 0.
- **AC-5 (it never fails the job, and never proves by accident)** — Given
  `check` or `record` with `GITHUB_OUTPUT` unset or unwritable, when it
  runs, then `check` prints `proven-tree: full` with that reason and both
  exit 0; and given an unknown subcommand or a stray argument, it exits 2
  with a usage line and writes nothing.
- **AC-6 (the documentation)** — Given `.github/workflows/gates.yml` after
  this story, when its header is read, then the paragraph on projects that
  need a push trigger describes the pattern of Contract C-5 in comments
  only, with a complete commented example, names what a skip gives up,
  and says the scheduled full run is part of the pattern; no trigger, job
  or step of the workflow itself changes, and `CLAUDE.md`'s command list
  has a line for the script.

## Contract

**Writes:** `scripts/proven-tree.sh`, `.claude/tests/proven-tree.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/selftest.test.sh`, `.github/workflows/gates.yml`, `CLAUDE.md`, `.claude/state/README.md`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason; GREEN builds what
the amended block says. The acceptance criteria are not amendable this way.

**C-1. Where the logic lives.** One new script, bash, awk, git and `gh`
only (no python, no `jq` binary: `gh api --jq` is built into `gh`):

    bash scripts/proven-tree.sh record     # in a pull_request run
    bash scripts/proven-tree.sh check      # in a push run

Workflow YAML alone cannot be tested by a suite; this can, with `gh`
replaced by a stub on `PATH` and `git` real. Both subcommands always exit
0 except on usage (2): the script's answer is an output a later step or
job reads, and an error in it must cost a full run, never a failed job and
never a skip. `check` writes `proven=true` only on the one path where
every condition of C-3 held; every other path, including every error,
writes `proven=false`.

**C-2. The tree and the marker.** The tree is
`git rev-parse 'HEAD^{tree}'`, 40 hex characters, of whatever the job
checked out. In a `pull_request` run that is GitHub's merge of the head
into the base, which is the tree the gates of that run judge. `record`
writes the file `.claude/state/proven-tree/proven-tree-<T>` (the tree and
a newline) and the two outputs of AC-4; the workflow uploads it as an
artifact named `proven-tree-<T>`. The file is under `.claude/state/`, so
it is ignored and does not change the tree; it gets a row in
`.claude/state/README.md`, whose table `settings.test.sh` checks. The
marker says only "a pull request run saw this tree". That the run PASSED
is never read from the marker: `check` asks the API for the run's
conclusion, which covers every job of the run, whichever job uploaded.

**C-3. `check`: the proof, in this order.** The first condition that does
not hold ends it with `proven-tree: full — <reason>` and `proven=false`.

1. `GITHUB_EVENT_NAME` is `push`; `GITHUB_REPOSITORY`, `GITHUB_SHA` and
   `GITHUB_WORKFLOW_REF` are set; `git rev-parse HEAD` equals
   `GITHUB_SHA`; `GITHUB_OUTPUT` is writable.
2. `HEAD^1` resolves (the checkout has `fetch-depth: 2` or more), and no
   path of `git diff -z --no-renames --name-only HEAD^1 HEAD` is an
   always-full path (C-4).
3. `gh` is on `PATH`. Then three calls, each `gh api <endpoint> --jq
   <filter>`, each required to exit 0 and to print exactly the shape
   named:
   - the pull request: endpoint
     `repos/$GITHUB_REPOSITORY/commits/$GITHUB_SHA/pulls`, filter
     `.[] | select(.merged_at != null and .merge_commit_sha == "<GITHUB_SHA>") | .head.sha`.
     Exactly one line of 40 hex: `H`. None, or more than one: full.
   - the marker: endpoint
     `repos/$GITHUB_REPOSITORY/actions/artifacts?name=proven-tree-<T>&per_page=100`,
     filter `.artifacts[] | select(.expired == false) | .workflow_run.id`.
     One run id (digits) per line; none: full. At most the first ten are
     examined.
   - each run, until one qualifies: endpoint
     `repos/$GITHUB_REPOSITORY/actions/runs/<id>`, filter
     `[.event, .status, .conclusion, .head_sha, .path] | @tsv`. One line
     of five tab-separated fields. It qualifies when they are
     `pull_request`, `completed`, `success`, `H`, and the workflow path:
     `GITHUB_WORKFLOW_REF` with the leading `$GITHUB_REPOSITORY/` and the
     trailing `@<ref>` removed (`.github/workflows/gates.yml`).
4. A run qualified: `proven-tree: proven — tree <T>, pull_request run
   <id>` and `proven=true`.

The semantics behind each condition: the artifact name ties a run to the
tree; the run's `head_sha` equal to the merged pull request's head ties
the run to the pull request that produced this commit, so a marker another
pull request uploaded under the same name proves nothing; `conclusion`
`success` on a `completed` run is the verdict of every job in it; `path`
keeps a different workflow's green run from vouching for this one. A
squash or rebase merge has one parent and is proven the same way (AC-3),
because nothing here reads the second parent.

**C-4. Always-full paths.** A changed path is always-full when any of
these holds: it is under `.github/`; `classify` calls it `manifest`
(asked through `.claude/hooks/lib.sh`'s `classify_stdin`, loaded the way
`selftest-needed.sh` loads it, and a library or `paths.conf` that cannot
be read is itself a reason for `full`); its basename is one of
`rust-toolchain`, `rust-toolchain.toml`, `.nvmrc`, `.node-version`,
`.python-version`, `.tool-versions`, `go.mod`, `go.sum`, or matches
`requirements*.txt`; or it matches one of the space-separated bash `case`
patterns in `PROVEN_TREE_FULL_ON`, matched against the whole
repository-relative path. Why the rule exists although tree equality
already holds for these: the push run on main is what seeds the caches a
later pull request restores, and a change to the workflow is a change to
what "the same workflow" means. The reason printed names the first such
path.

**C-5. The documented pattern.** In the `gates.yml` header, replacing
nothing and following the paragraph that begins "A project that merges
without required checks", a commented block that a consumer can copy:
`push: branches: [main]` and a weekly `schedule:` beside `pull_request`;
`permissions:` of `contents: read`, `actions: read` and
`pull-requests: read`; one small `ubuntu-latest` job with
`fetch-depth: 2` that runs `record`, uploads the file under the name
`record` gave (a short `retention-days`), and runs `check` with
`GH_TOKEN: ${{ github.token }}`, exposing `proven` as a job output; and
the expensive jobs gated by `needs:` and
`if: needs.<job>.outputs.proven != 'true'`. The prose states: what is
proven and what is not; the always-full rule and `PROVEN_TREE_FULL_ON`;
that the extra job is one billed minute per run on a private repository;
that a skipped push run no longer samples flakiness or runner drift on
main and the scheduled run is what does; and that `ci-local.sh` replays
both commands harmlessly (`record` records nothing outside a pull request
run, `check` answers `full`).

**C-6. The `gh` stub, and what it cannot test.** The suite puts a `gh`
script first on `PATH` that appends its arguments to a log and prints a
canned answer chosen by the endpoint. The suite pins, from that log, the
three endpoints and the three filter strings of C-3 exactly. The stub
does not execute a filter, so nothing in the suite shows that a filter
selects the right fields of a real response: DV-2 owns that.

**Oracle partition.**

| AC | Kind | Instruction to RED |
|---|---|---|
| AC-1, AC-3 | mechanical | Real `git` fixtures (a merge commit; a one-parent commit), stubbed `gh`. Pin the whole stdout line and the `GITHUB_OUTPUT` file's content. |
| AC-2 | mechanical | One case per numbered state, each differing from AC-1's fixture in that one respect; pin `proven=false` and the reason. Precision over invention: do not add states, and do not merge two into one case. |
| AC-4, AC-5 | mechanical | Exact outputs, exit statuses, and that nothing is written on the usage path. |
| AC-6 | mechanical, read at REVIEW | No upstream suite can pin this repository's workflow text without failing in a consumer. The diff review reads it; `ci-local.sh --dry-run` must print the same lines as before, since only comments change. |

No existing export changes. No test-only dependency: `gh` is stubbed, and
`git` is already required by every suite.

## Deferred verifications

The budget is `rules.md`, "Mutation work per story". DV-1 is the defect put
back for the central claim. DV-2 is not a mutation: it is the instrument
check C-6 says the suite cannot make. Neither runs the self-test beyond
the one suite named.

**DV-1. A run that did not pass is accepted.** With the `success`
comparison of C-3 removed from `scripts/proven-tree.sh` (one
`scripts/mutate.sh` expression, so that any conclusion qualifies), AC-2's
case 3 **must** fail, reading `proven=true` where it expects `false`, and
AC-1 must still pass. Run against
`bash .claude/tests/proven-tree.test.sh` only. RED cannot run it: the
script does not exist until GREEN. **Owner: GATES.**

**DV-2. The three filters against the real API.** The stub never runs a
`--jq` filter, so a filter that selected the wrong field would pass every
case. Against this repository's real API, read-only, with the filter
strings copied from the script: (a) the pull-request filter, for the
merge commit of a real merged pull request, **must** print exactly one
line, that pull request's head commit; (b) the run filter, for a real
`pull_request` run of that head, **must** print five tab-separated fields
reading `pull_request`, `completed`, `success`, the same head, and
`.github/workflows/gates.yml`; (c) the artifact filter **must** print
nothing and exit 0 for a name no artifact has, and, with only the name
changed to that of an artifact this repository does hold, a run id made
of digits. If the repository holds no artifact at all, say so and record
(c)'s second half as not run, with that reason; do not create one. Paste
the three commands and their output. RED and GREEN cannot run it as a
test: no suite may depend on the network or on `gh` being installed.
**Owner: GATES.**

Not verified by this story, and said here so that nobody reads the green
suite as covering it: the commented workflow of C-5 is never executed
upstream, because this repository has no push trigger. Its first real run
is in the consumer that adopts it.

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

Planned by `bash scripts/plan.sh write HARNESS-127` from `.claude/harness/models.conf`.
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

- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of four (HARNESS-124 to 127). The oracle partition is in `## Contract`: AC-1 to AC-5 mechanical, AC-6 read at REVIEW.

<!-- One line per dispatch, as it happened: phase, agent, the model that
     actually ran, and — if a phase was planned for one model and ran on
     another — what that changed. A choice with no verdict is folklore. -->
## Out of scope

- Any consumer's workflow, fantasy-world-builder's included. It adopts the
  pattern in its own repository, in its own story, after a refresh brings
  the script.
- Using the mechanism in this repository's workflows. They have no push
  trigger and get none here; only the header comment of `gates.yml`
  changes.
- Re-measuring the audit's "79 of 84". It needs the tree each pull
  request run judged, which only the marker records.
- Any other marker store: a cache (a pull request's cache is not visible
  to main), a commit status or a check run (needs a write permission), a
  git note or tag (needs `contents: write`).
- Skipping part of a push run. The answer is one bit for the workflow:
  proven, or run everything.
- Finding out why a push run sometimes fails where the pull request run
  passed (the audit's 9 of 79). A skip hides that on the proven trees and
  the documentation says so; the cause is a separate investigation.
- `scripts/ci-local.sh`, `scripts/doctor.sh`, and the skill and command
  documents. `doctor.sh` does not learn to check a consumer's use of the
  pattern in this story.
- Deleting or expiring markers. `retention-days` on the upload step is
  the whole policy.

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

