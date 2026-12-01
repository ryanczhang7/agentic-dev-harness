---
id: HARNESS-127
title: A push run is skipped only when a passing pull request run proved its tree
slug: a-push-run-is-skipped-only-when-a-passin
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-127-a-push-run-is-skipped-only-when-a-passin
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/proven-tree.sh, .claude/tests/proven-tree.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .github/workflows/gates.yml, CLAUDE.md, .claude/state/README.md, .claude/harness/VERSION]  # files this story expects to write; `plan.sh conflicts` reads it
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

**Writes:** `scripts/proven-tree.sh`, `.claude/tests/proven-tree.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.github/workflows/gates.yml`, `CLAUDE.md`, `.claude/state/README.md`, `.claude/harness/VERSION`

*Amended in RED (2026-11-30):* `.claude/tests/selftest.test.sh` replaced by
`.claude/tests/floors.test.sh`, here and in `touches:`. Since HARNESS-131 the
hand-copied floor table a new suite must join lives in `floors.test.sh`;
`selftest.test.sh` holds no suite list and is not changed. The
`.claude/state/README.md` row was written in RED (the file classifies
`harness`), so GREEN does not need to touch it.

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

**Every line the script prints, exactly (amended in RED, 2026-11-30).**
The AC fixes only that the reason names the respect; the suite pins each
whole stdout line, so this table is what GREEN prints. `—` is U+2014, one
space either side. `<T>` is the 40-hex tree, `<id>` the run id as the
marker call printed it, `<H>` the pull request's head, `<p>` a changed
path, `<wf>` the workflow path derived from `GITHUB_WORKFLOW_REF`, `<rc>`
gh's exit status. Reason precedence is C-3's order; within 1, the order is
the order of the rows below.

| Where | stdout line (`check` writes `proven=false` unless it says proven) |
|---|---|
| 1, event | `proven-tree: full — GITHUB_EVENT_NAME is <event>, not push` |
| 1, unset | `proven-tree: full — GITHUB_REPOSITORY is unset` (likewise `GITHUB_SHA`, `GITHUB_WORKFLOW_REF`, checked in that order) |
| 1, sha | `proven-tree: full — GITHUB_SHA is not HEAD` |
| 1, output | `proven-tree: full — GITHUB_OUTPUT is unset` / `proven-tree: full — GITHUB_OUTPUT is not writable` (nothing is written anywhere) |
| 2, parent | `proven-tree: full — HEAD has no parent in this checkout` |
| 2, classify | before any path is judged, in this order: `proven-tree: full — cannot read HEAD's tree`; `proven-tree: full — cannot locate the harness this script belongs to`; `proven-tree: full — cannot load <root>/.claude/hooks/lib.sh`; `proven-tree: full — <root>/.claude/hooks/lib.sh defines no classify_stdin`; `proven-tree: full — cannot classify the changed paths: no <root>/.claude/harness/paths.conf`; `proven-tree: full — git diff against HEAD^1 failed`; `proven-tree: full — cannot classify the changed paths: classify_stdin failed`. `<root>` is the tree holding the script, as `pwd` spells it after `cd` into it. *Amended in RED (R-1, 2026-12-01):* the table had no row for these, and R-1's first case pins the `paths.conf` line whole; the text is what the shipped script prints, written down rather than changed. `paths.conf` is found under `<root>`, not through `HARNESS_DIR`: sourcing `lib.sh` resets `HARNESS_DIR` to `<root>/.claude/harness`, so an exported value never reaches the check |
| 2, C-4 | `proven-tree: full — always-full path <p>: under .github/` / `: a manifest` / `: a toolchain file` / `: matches PROVEN_TREE_FULL_ON`, the four tested in that order for each path, paths in `git diff` order, first hit wins |
| 3, gh | `proven-tree: full — gh is not on PATH` |
| 3, any call | `proven-tree: full — the <call> lookup failed: gh exited <rc>` / `proven-tree: full — the <call> lookup printed an unexpected answer`, where `<call>` is `pull request`, `marker` or `run` |
| 3, pull request | none: `proven-tree: full — no merged pull request has HEAD as its merge commit`; two or more lines, or a line not 40 lowercase hex: unexpected answer |
| 3, marker | none: `proven-tree: full — no unexpired artifact named proven-tree-<T>`; any line not all digits: unexpected answer |
| 3, run | not exactly one line of exactly five TAB-separated fields (a field may be empty: `@tsv` prints a null conclusion as nothing): unexpected answer. Otherwise the fields are tested in this order: `run <id> was a <event> run, not pull_request`; `run <id> is <status>, not completed`; `run <id> concluded <conclusion>, not success`; `run <id> ran on head <head>, not the pull request's head <H>`; `run <id> belongs to <path>, not <wf>` |
| 3, no run qualifies | the reason of the **last** run examined (at most ten) |
| 4 | `proven-tree: proven — tree <T>, pull_request run <id>` and `proven=true` |
| `record`, pull_request | `proven-tree: recorded — tree <T>, artifact proven-tree-<T>`; `GITHUB_OUTPUT` gets `name=proven-tree-<T>` and `path=.claude/state/proven-tree/proven-tree-<T>` (relative to the repository root, the job's working directory), in that order |
| `record`, other event | `proven-tree: not recorded — record runs only on pull_request, not <event>`; nothing written, no directory created |
| `record`, output | `proven-tree: not recorded — GITHUB_OUTPUT is unset` / `… is not writable`; no marker written |

Usage (no subcommand, an unknown one, or any argument after `record` or
`check`): stdout empty; stderr exactly the one line
`usage: bash scripts/proven-tree.sh record|check`; exit 2; nothing written
to `GITHUB_OUTPUT`, no marker, no `gh` call. stderr is otherwise not
constrained. Why amended: AC-2 asks for the
respect as the reason and the suite has to pin something; a token per
reason would leave two reasons free to collide, so the whole line is
pinned and written down here once.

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

Result (GATES, 2026-12-01): as predicted. AC-2 state 3 fails reading
`proven=true` where it expects `proven=false`; AC-1 has no failure (its
header prints with no FAIL beneath it). The two C-3 ordering cases also go
red, since every run now qualifies at the first one examined. 184 passed,
7 failed; restore verified by `cmp`; `mutate.sh --check` clean after.

```
=== mutate: scripts/proven-tree.sh (1 line(s) changed by s/elif \[ "\$f_concl" != success \]; then/elif false; then/) ===
  217 -   elif [ "$f_concl" != success ]; then
  217 +   elif false; then

=== mutate: running bash .claude/tests/proven-tree.test.sh ===

  fixture premises

  AC-1  a merge commit whose tree a passing pull request run judged is proven

  AC-2  the AC-1 fixture changed in exactly one respect runs in full
    FAIL AC-2 state 3 (run R concluded failure): prints exactly the one line
         expected: proven-tree: full — run 4242 concluded failure, not success
         actual:   proven-tree: proven — tree 03ac0abb24bcbe5497567af179493f614b2a6fd5, pull_request run 4242
    FAIL AC-2 state 3 (run R concluded failure): GITHUB_OUTPUT holds exactly what it should
         expected: proven=false

         actual:   proven=true

  C-3  the runs a marker names are examined in order, at most ten
    FAIL C-3 a later run qualifies where an earlier one did not: prints exactly the one line
    FAIL C-3 a later run qualifies where an earlier one did not: the gh calls are exactly these
    FAIL C-3 an eleventh run is never examined: prints exactly the one line
    FAIL C-3 an eleventh run is never examined: GITHUB_OUTPUT holds exactly what it should
    FAIL C-3 an eleventh run is never examined: the gh calls are exactly these
    (expected/actual detail of the C-3 failures elided)

  AC-3  a squash merge (one parent) is proven the same way

  AC-4  record writes the marker in a pull_request run, and nothing otherwise

  AC-5  GITHUB_OUTPUT unset or unwritable never fails the job and never proves

proven-tree: 184 passed, 7 failed

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-127/.claude/state/mutations/scripts_proven-tree.sh.20261201T013607Z.553689.bak) ===
  217:   elif [ "$f_concl" != success ]; then

$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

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

Result (GATES, 2026-12-01): as predicted, all three, including (c)'s second
half. Endpoints and `--jq` filters copied verbatim from
`scripts/proven-tree.sh` lines 179-186 and 202, with `$REPO`, `$SHA` and the
artifact name substituted. Merge commit `38c67faf…` is PR #221's; run
46544901713 is its `gates` pull_request run. `cat -A` on (b) shows the
separators as `^I` (TAB) and one line. The repository holds one artifact,
`gate-logs` (id 10278347043, expired false, expires 2026-12-10), so (c)'s
second half ran with only the name changed.

```
$ gh api "repos/ryanczhang7/agentic-dev-harness/commits/38c67faffcae7dbc881bd6eb5575a7141cabc2b2/pulls" \
    --jq '.[] | select(.merged_at != null and .merge_commit_sha == "38c67faffcae7dbc881bd6eb5575a7141cabc2b2") | .head.sha'
d107506a36aa6f35248ad4825dbdab67b51720f6
exit 0
$ gh api repos/ryanczhang7/agentic-dev-harness/pulls/221 --jq .head.sha
d107506a36aa6f35248ad4825dbdab67b51720f6
exit 0
$ gh api "repos/ryanczhang7/agentic-dev-harness/actions/runs/46544901713" \
    --jq '[.event, .status, .conclusion, .head_sha, .path] | @tsv' | cat -A
pull_request^Icompleted^Isuccess^Id107506a36aa6f35248ad4825dbdab67b51720f6^I.github/workflows/gates.yml$
exit 0
$ gh api "repos/ryanczhang7/agentic-dev-harness/actions/artifacts?name=proven-tree-0000000000000000000000000000000000000000&per_page=100" \
    --jq '.artifacts[] | select(.expired == false) | .workflow_run.id'
exit 0
$ gh api "repos/ryanczhang7/agentic-dev-harness/actions/artifacts?per_page=5" --jq '.artifacts[].name'
gate-logs
exit 0
$ gh api "repos/ryanczhang7/agentic-dev-harness/actions/artifacts?name=gate-logs&per_page=100" \
    --jq '.artifacts[] | select(.expired == false) | .workflow_run.id'
34636486562
exit 0
```

For the reviewer, on the C-5 example's `include-hidden-files: true`: checked
read-only against `actions/upload-artifact`'s `action.yml` at ref `v4` (tag
commit `ea165f8d`). It declares `include-hidden-files` with `default: 'false'`
("If false, hidden files will be excluded from the artifact"); the default
branch (latest release v7.0.2) declares the same input with the same default.
The marker sits under `.claude/`, so the setting is needed.

```
$ gh api 'repos/actions/upload-artifact/contents/action.yml?ref=v4' --jq .content | base64 -d | grep -n -A4 include-hidden-files
43:  include-hidden-files:
44-    description: >
45-      If true, hidden files will be included in the artifact.
46-      If false, hidden files will be excluded from the artifact.
47-    default: 'false'
```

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
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- GATES, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported. DV-1 and DV-2 as predicted (DV-2 read-only against the real API); `include-hidden-files` confirmed with default false in upload-artifact v4; gates exit 0 (nothing configured).
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override reported. Verdict fix 1 first: one Must fix (GATES), two Should fix (GATES, RED).
- RED return R-1, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported.
- GATES fix (round 1 findings 1 and 2), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported. Comments only; suite 202/0, dry run unchanged, gates exit 0.
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-01; no override reported. Verdict Ship; one Should fix (GATES, comments only).
- GATES fix (round 2 finding 1), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-01; no override reported. Comments only in `gates.yml`; list checked against `paths.conf` lines 185-191.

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

One new suite, `.claude/tests/proven-tree.test.sh`, at the only level that
can falsify these criteria: the script run as a process, `git` real, `gh` a
stub first on `PATH` (C-6). 191 executed assertions, none conditional, so
RED and GREEN execute the same count (floor 191).

**Fixture.** `make_project_fixture` (real `scripts/`, `.claude/hooks/`,
`paths.conf`), plus `.github/workflows/gates.yml` and `.claude/state/` in
`.gitignore`, committed as BASE. Merge commits on BASE (`--no-ff`) whose
pull request head changes `src/main.ts` and, per variant, one more file:
none (M_A, the AC-1 fixture), `.github/workflows/gates.yml`,
`package.json`, `.nvmrc`, `requirements-dev.txt`. A one-parent commit SQ
with M_A's change (AC-3; same tree as M_A). A local clone with M_A
written to `.git/shallow` (state 11). Each case checks out its commit
detached, removes inherited `GITHUB_*`, `PROVEN_TREE_FULL_ON`,
`CLAUDE_PROJECT_DIR`, `HARNESS_DIR`, `GH_TOKEN`, `GITHUB_TOKEN`, and sets
AC-1's environment with one override. The suite refuses to run any case
unless `gh` resolves to the stub (no case can reach the network).

**Per `check` case (four assertions):** exit 0; stdout is exactly the one
line of the C-3 table; `GITHUB_OUTPUT`'s bytes are exactly `proven=true\n`
or `proven=false\n` (or empty where it is unset/unwritable); the stub's log
is exactly the expected calls, TAB-joined, endpoint and filter strings
verbatim (empty for every state decided before step 3).

| Case | AC / state | Expected line (after `proven-tree: `) |
|---|---|---|
| 7 fixture premises | - | merge has 2 parents; diff is `src/main.ts` only; SQ has 1 parent; shallow copy has no `HEAD^1`; `package.json` classifies `manifest`; no-gh PATH has no gh and has git |
| AC-1 proof | AC-1 | `proven — tree <T>, pull_request run 4242`, 3 calls |
| AC-1 with non-matching `PROVEN_TREE_FULL_ON` | AC-1 (control for 10c) | proven, 3 calls |
| state 1 | AC-2.1 | `full — no unexpired artifact named proven-tree-<T>`, 2 calls |
| state 2 | AC-2.2 | same line, same input (see Handoff) |
| state 3a / 3b | AC-2.3 | `run 4242 concluded failure, not success` / `run 4242 is in_progress, not completed` |
| state 4 | AC-2.4 | `run 4242 was a push run, not pull_request` |
| state 5 | AC-2.5 | `run 4242 belongs to .github/workflows/nightly.yml, not .github/workflows/gates.yml` |
| state 6 | AC-2.6 | `run 4242 ran on head 1111…, not the pull request's head <H>` |
| state 7 | AC-2.7 | `no merged pull request has HEAD as its merge commit`, 1 call |
| state 8 | AC-2.8 | `always-full path .github/workflows/gates.yml: under .github/`, 0 calls |
| state 9 | AC-2.9 | `always-full path package.json: a manifest` |
| state 10a/10b/10c | AC-2.10 | `.nvmrc: a toolchain file` / `requirements-dev.txt: a toolchain file` / `src/main.ts: matches PROVEN_TREE_FULL_ON` (`'docs/* src/*'`) |
| state 11 | AC-2.11 | `HEAD has no parent in this checkout` |
| state 12 | AC-2.12 | `GITHUB_EVENT_NAME is pull_request, not push` |
| state 13 a-h | AC-2.13 | gh not on PATH; pull request call exits 1 / prints `not-a-sha` / prints two heads; marker call exits 4 / prints `run-4242`; run call exits 1 / prints four fields |
| state 14 a-d | AC-2.14 | `GITHUB_REPOSITORY` / `GITHUB_SHA` / `GITHUB_WORKFLOW_REF is unset`; `GITHUB_SHA is not HEAD` (stub answers for HEAD) |
| C-3 iteration | C-3 | run 101 failed then 4242 qualifies: proven, 4 calls; eleven ids, 1-10 failed, 11 qualifies: `run 10 concluded failure, not success`, exactly 10 run calls |
| AC-3 squash | AC-3 | proven, tree of SQ, calls name SQ's sha |
| AC-4 record on pull_request | AC-4 | `recorded — tree <T>, artifact proven-tree-<T>`; outputs `name=`/`path=`; marker file is `<T>\n`, the only file in its directory (6 assertions) |
| AC-4 record on push / workflow_dispatch | AC-4 | `not recorded — record runs only on pull_request, not <event>`; output empty; no marker directory (5 each) |
| AC-5 check, output unset / unwritable | AC-5 | `full — GITHUB_OUTPUT is unset` / `is not writable`; nothing created (4, 5) |
| AC-5 record, output unset / unwritable | AC-5 | `not recorded — GITHUB_OUTPUT is unset` / `is not writable`; no marker (5, 6) |
| AC-5 usage x4 | AC-5 | `frob`; `check extra`; `record extra`; no argument: exit 2, stdout empty, stderr the usage line, output empty, no marker and no gh call (5 each) |

AC-6 is read at REVIEW; no test.

## Handoff: RED -> GREEN

Written by the Test Developer, 2026-11-30. Dispatched on `opus`; resolved
Opus 5.5 (`claude-opus-5-5`), no override reported to me.

**Command.** `bash .claude/tests/proven-tree.test.sh` (or
`bash scripts/selftest.sh proven-tree`). About 2.5 minutes on this Windows
host in RED, where every run of the script fails at once; expect more in
GREEN, where each case sources `lib.sh` and classifies.

**Attested runs (local, Windows host, 2026-12-01 UTC):**

    bash .claude/tests/proven-tree.test.sh       exit 1  144s  last: proven-tree: 50 passed, 141 failed
      log: .claude/state/attest-logs/20261201T011023Z.537723.log
    bash .claude/tests/floors.test.sh            exit 0   17s  last: floors: 9 passed, 0 failed
      log: .claude/state/attest-logs/20261201T011302Z.539631.log
    bash .claude/tests/settings.test.sh          exit 0   57s  last: settings: 71 passed, 0 failed
      log: .claude/state/attest-logs/20261201T011326Z.539999.log
    bash scripts/check-sigpipe.sh .claude/tests/proven-tree.test.sh     exit 0  last: check-sigpipe: scanned 1 shell file(s), 1 with pipefail, 0 finding(s)
      log: .claude/state/attest-logs/20261201T011439Z.540869.log
    bash scripts/check-grep-count.sh .claude/tests/proven-tree.test.sh  exit 0  last: check-grep-count: scanned 1 shell file(s), 0 finding(s)
      log: .claude/state/attest-logs/20261201T011450Z.541003.log
    bash scripts/gates.sh --fast                 exit 0    4s  last: All required gates passed (0 ran, 5 unconfigured, 0 known).
      log: .claude/state/attest-logs/20261201T011500Z.541132.log

`gates.sh --fast` runs nothing here: this repository's project gates are
unconfigured (`BOOTSTRAPPED=no`) and the self-test is not in `--fast`. So the
shape of RED is read from the suite run alone. It also warned that
`.claude/tests/proven-tree.test.sh` is untracked; the commit stages it.
`settings` reports 71 against its floor of 70; the README row added no
assertion (the suite does not loop over rows), so that 71 is the tree's
existing count, not this story's.

**The failure, verbatim (head and tail of the log):**

```
  fixture premises

  AC-1  a merge commit whose tree a passing pull request run judged is proven
    FAIL AC-1 proof: exits 0
         expected: 0
         actual:   127
    FAIL AC-1 proof: prints exactly the one line
         expected: proven-tree: proven — tree 3a75dc90f115a39863e4e5be8e707460f0b8e4e5, pull_request run 4242
         actual:   
    FAIL AC-1 proof: GITHUB_OUTPUT holds exactly what it should
         expected: proven=true
         
         actual:   
    FAIL AC-1 proof: the gh calls are exactly these
         expected: api	repos/acme/widgets/commits/4ef02f0bd245eef141ddf8f63ae4e6045fe28e08/pulls	--jq	.[] | select(.merged_at != null and .merge_commit_sha == "4ef02f0bd245eef141ddf8f63ae4e6045fe28e08") | .head.sha
...
    FAIL AC-5 no subcommand at all: exits 2
         expected: 2
         actual:   127
    FAIL AC-5 no subcommand at all: prints the usage line on stderr
         expected: usage: bash scripts/proven-tree.sh record|check
         actual:   /usr/bin/bash: scripts/proven-tree.sh: No such file or directory

proven-tree: 50 passed, 141 failed
```

**Why it is the right failure.** Every one of the 141 is the script being
absent: exit 127 and `/usr/bin/bash: scripts/proven-tree.sh: No such file
or directory` on stderr, which C-1 names as the one new file. The seven
fixture premises pass (silent), so the fixture is what the cases say it
is; there is no syntax error (`bash -n` clean) and no fixture fault. The
merge sha differs per run (commit timestamps); the tree `3a75dc90…` does
not.

**Passed on arrival: 50, all of one kind.** The 7 premises, and 43
"nothing happened" assertions: the empty stub log of every case decided
before step 3 of C-3 (14), the empty log of every `record` case (5), empty
`GITHUB_OUTPUT` where nothing may be written (6), "no marker directory /
nothing created" (6), and the three nothing-assertions of each of the four
usage cases (12). Each is earned by a positive twin in the same suite that
goes red now: AC-1's log and `GITHUB_OUTPUT` assertions show the same
readers see calls and output when they exist; AC-4's pull_request case
shows the marker-directory reader sees the directory when it is written.
They are not regression guards for an earlier invariant; no probe owed.

**Export shape the suite pins** (stated as fact; a wrong guess is a red
case):
- File `scripts/proven-tree.sh`, run as `bash scripts/proven-tree.sh
  <args>` with the fixture repository root as the working directory. The
  fixture is `make_project_fixture`: the repository's real `scripts/` and
  `.claude/hooks/` copied in and committed, the real `paths.conf`. Resolve
  `lib.sh` and `paths.conf` from the script's own location (as
  `selftest-needed.sh` does) or from the git top level; both are the
  fixture root here. `CLAUDE_PROJECT_DIR` and `HARNESS_DIR` are UNSET in
  every case.
- Every stdout line, `GITHUB_OUTPUT` byte and usage line is the table in
  `## Contract` C-3, "Every line the script prints, exactly". Whole-line
  equality, so a trailing space or a second line is red.
- `gh` is invoked as exactly four arguments, `api <endpoint> --jq
  <filter>`, in that order; the stub exits 97 on anything else (no
  `--paginate`, no `-H`, no `--method`). Endpoints and filters are C-3's
  verbatim, with `$GITHUB_REPOSITORY` and `$GITHUB_SHA` substituted (not
  `git rev-parse HEAD`: state 14d's stub answers only for HEAD). Calls
  stop at the first condition that fails, so the log is pinned call by
  call.
- `GITHUB_OUTPUT` starts as an empty file; the suite compares its whole
  content, so append (`>>`) or write, either works, but exactly one
  `proven=` line.
- The marker is `.claude/state/proven-tree/proven-tree-<T>` under the
  repository root, content `<T>\n`, the only file `record` creates there.

Not constrained: stderr (except on usage), internal function names, how
the five run fields are split, whether `gh` stderr is shown, and the
reason when C-4's library or `paths.conf` cannot be read (no AC state;
untested).

**Expected value of every control** (no assertion has run against a real
script; these are the values the suite will demand, and GREEN confirms
them):

| Control | What it guards against | Threshold | Expected | Measured in RED |
|---|---|---|---|---|
| AC-1 proof | `full` for every input | stdout line, `proven=true` | proven, run 4242, 3 calls | script absent (127) |
| AC-1 with `PROVEN_TREE_FULL_ON='docs/* *.lock'` | "variable set" deciding state 10c instead of a match | `proven=true` | proven | script absent |
| state 14d, `GITHUB_SHA=BASE` | reading HEAD instead of `GITHUB_SHA` | `proven=false` | `GITHUB_SHA is not HEAD`, 0 calls | script absent |
| state 6, run head `1111…` | a marker another pull request planted | `proven=false` | `run 4242 ran on head 1111…, not the pull request's head <H>` | script absent |
| state 13d, two heads | "first line wins" on the pull request answer | `proven=false` | unexpected answer, 1 call | script absent |
| C-3, eleventh run qualifies | examining more than ten | `proven=false`, exactly 10 run calls | `run 10 concluded failure, not success` | script absent |
| usage `check extra` (proven env) / `record extra` (pull_request env) | ignoring a stray argument | exit 2, nothing written | usage line on stderr | script absent |

The instrument was measured outside the suite: the stub extracted from the
suite's heredoc and called directly printed the canned head with exit 0;
an empty marker answer as zero bytes with exit 0; an `in_progress` run
answer as 5 TAB fields with an empty third; exit 1 and `gh: Not Found
(HTTP 404)` for an endpoint with no answer; exit 97 for `api repos/x
--paginate`; and logged each call as TAB-joined arguments, one per line.

**States 1 and 2 present the same input.** The stub never runs a filter,
so "no artifact named for T" and "the artifact is expired" both reach the
script as an empty marker answer (the real API's expired artifact is
dropped by `select(.expired == false)` first). The two cases are written
separately as the AC requires and expect the same line; what tells them
apart is the filter string, pinned verbatim in both logs, and DV-2(c)
against the real API. The AC's "do not merge" is honoured; the
distinction is the filter's, not the script's.

**Deferred verifications: declined in RED.** DV-1 (remove the `success`
comparison with `mutate.sh`, watch state 3 go red and AC-1 stay green)
cannot run: `scripts/proven-tree.sh` does not exist yet. DV-2 (the three
filters against the real API) cannot run: no network and no `gh` in this
phase. Both are owned by GATES and left there.

**Files touched in RED.**
- `.claude/tests/proven-tree.test.sh` (new, 191 executed assertions)
- `.claude/tests/floors.conf` (`floor | proven-tree | 191`, and a note at
  the foot)
- `.claude/tests/floors.test.sh` (`proven-tree 191` in the COUNTS table;
  this suite's count stays 9)
- `.claude/state/README.md` (the `proven-tree/proven-tree-*` row, `yes`;
  settings stays green, 71/0)
- this story: `touches:` and `**Writes:**` (selftest.test.sh ->
  floors.test.sh), C-3's printed-lines table, Test plan, this handoff.

**For GREEN.**
- bash, awk (mawk/POSIX only: no `gensub`, no `--re-interval` reliance),
  git and `gh`; no python, no `jq` binary.
- Exit 0 on every path except usage (2). `proven=true` on exactly one path,
  C-3 step 4. An error anywhere (a failed `git`, a library that will not
  load) is `full`, never a non-zero exit.
- Check `GITHUB_OUTPUT` is writable without creating anything when it is
  not: the unwritable cases point it into a directory that does not exist
  and assert the directory is still absent afterwards.
- The shallow case is a clone with `.git/shallow` naming HEAD:
  `git rev-parse --verify -q 'HEAD^1'` fails there; that is the test to use.
- On Windows `gh` may resolve to `gh.exe`; the suite's no-gh case builds a
  PATH with neither, so `command -v gh` is the right probe.
- The suite takes minutes on a loaded Windows host. If GREEN needs a
  faster loop, run it alone; do not trim cases.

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

### R-1 (two always-full guards with no test)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-01, diff review round 1, finding 3

Which test: none existed. C-4 says a `paths.conf` or library that cannot be read is itself a reason for `full`, and the diff is read with `-z` so git does not quote unusual names; no case removed `paths.conf` and no case had a non-ASCII path, so deleting either guard kept `proven-tree` green while a manifest change could read as `proven`. The user chose to fix all three round 1 findings (2026-12-01). The test-developer adds the two cases and earns each below.

How it was found: diff review round 1, finding 3, by reading the suite against `scripts/proven-tree.sh:126-146` and `:138`.

What it asserts now: a new block in `.claude/tests/proven-tree.test.sh`, `describe "C-4  the always-full rule fails closed, and reads a name git would quote"`, between AC-2 state 14 and C-3. 11 assertions, all unconditional; proven-tree floor 191 -> 202 in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.

- **(a) `paths.conf` cannot be read.** A copy of the fixture (`$W/no-paths-conf`) with `.claude/harness/paths.conf` removed, run with `check` on the `package.json` merge (`M_PKG`), the stub answering as for a proven tree. One premise (the copy holds no `paths.conf`), then `expect`: exit 0; stdout exactly `proven-tree: full — cannot classify the changed paths: no <root>/.claude/harness/paths.conf` (`<root>` the copy as `pwd` spells it); `GITHUB_OUTPUT` exactly `proven=false\n`; no `gh` call. The finding suggested pointing `HARNESS_DIR` elsewhere; that cannot work, because sourcing `lib.sh` resets `HARNESS_DIR` to `<root>/.claude/harness` (`HARNESS_DIR=/nowhere ... . .claude/hooks/lib.sh; echo "$HARNESS_DIR"` prints `/d/adh-HARNESS-127/.claude/harness`), so the case removes the file from a copy instead. C-3's line table had no row for this reason; it was amended in RED (row `2, classify`) to the text the shipped script prints.
- **(b) a non-ASCII name.** A merge changing `café/package.json` (and `src/main.ts`), run in a copy (`$W/cafe`) with `core.quotepath true` pinned and `manifest | **/package.json` prepended to its `paths.conf`: the stock rules name only the root `package.json` (`café/package.json` classifies `source` under them), so no non-ASCII path can be a manifest without a consumer's workspace rule. Two premises (the copy classifies `café/package.json` as `manifest`; without `-z` git prints `"caf\303\251/package.json"` in that copy), then `expect`: exit 0; stdout exactly `proven-tree: full — always-full path café/package.json: a manifest`; `GITHUB_OUTPUT` exactly `proven=false\n`; no `gh` call.

What earns it: one `scripts/mutate.sh` run per case against `bash .claude/tests/proven-tree.test.sh`. In each, only the new case's three output assertions go red, and the mutant reaches `proven` on a manifest change, the outcome the finding named.

Probe (a), the `paths.conf` check at line 134 neutralised:

```
=== mutate: scripts/proven-tree.sh (1 line(s) changed by s/\[ -r "\$RULES" \] || full/true || full/) ===
  C-4  the always-full rule fails closed, and reads a name git would quote
    FAIL C-4 paths.conf cannot be read (the package.json merge): prints exactly the one line
         expected: proven-tree: full — cannot classify the changed paths: no /tmp/tmp.4HpjiFUG1z/no-paths-conf/.claude/harness/paths.conf
         actual:   proven-tree: proven — tree 825617c44ea4c7d7151620759e0662a38ce4acce, pull_request run 4242
    FAIL C-4 paths.conf cannot be read (the package.json merge): GITHUB_OUTPUT holds exactly what it should
         expected: proven=false
         
         actual:   proven=true
         
    FAIL C-4 paths.conf cannot be read (the package.json merge): the gh calls are exactly these
         expected: 
         actual:   api	repos/acme/widgets/commits/1ff7bca4ca6d33b9a3c8f31335eab68ca3fd8b8b/pulls	--jq	.[] | select(.merged_at != null and .merge_commit_sha == "1ff7bca4ca6d33b9a3c8f31335eab68ca3fd8b8b") | .head.sha
         api	repos/acme/widgets/actions/artifacts?name=proven-tree-825617c44ea4c7d7151620759e0662a38ce4acce&per_page=100	--jq	.artifacts[] | select(.expired == false) | .workflow_run.id
         api	repos/acme/widgets/actions/runs/4242	--jq	[.event, .status, .conclusion, .head_sha, .path] | @tsv
proven-tree: 199 passed, 3 failed

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-127/.claude/state/mutations/scripts_proven-tree.sh.20261201T021337Z.592382.bak) ===
  134: [ -r "$RULES" ] || full "cannot classify the changed paths: no $RULES"
```

Probe (b), `-z` dropped from the `git diff` at line 138 (the `tr` is then a no-op, so the one expression is the whole mutant):

```
=== mutate: scripts/proven-tree.sh (1 line(s) changed by s/git diff -z --no-renames/git diff --no-renames/) ===
  138 - changed="$(git diff -z --no-renames --name-only 'HEAD^1' HEAD 2>/dev/null | tr '\0' '\n')" \
  138 + changed="$(git diff --no-renames --name-only 'HEAD^1' HEAD 2>/dev/null | tr '\0' '\n')" \
    FAIL C-4 a manifest under a non-ASCII directory name: prints exactly the one line
         expected: proven-tree: full — always-full path café/package.json: a manifest
         actual:   proven-tree: proven — tree 2d34ab4fc952a4bef2a87b9dfa1feec5706bce0b, pull_request run 4242
    FAIL C-4 a manifest under a non-ASCII directory name: GITHUB_OUTPUT holds exactly what it should
         expected: proven=false
         
         actual:   proven=true
         
    FAIL C-4 a manifest under a non-ASCII directory name: the gh calls are exactly these
         expected: 
         actual:   api	repos/acme/widgets/commits/4877db3602ca53be784a0d0b70bdfb97689406a2/pulls	--jq	.[] | select(.merged_at != null and .merge_commit_sha == "4877db3602ca53be784a0d0b70bdfb97689406a2") | .head.sha
         api	repos/acme/widgets/actions/artifacts?name=proven-tree-2d34ab4fc952a4bef2a87b9dfa1feec5706bce0b&per_page=100	--jq	.artifacts[] | select(.expired == false) | .workflow_run.id
         api	repos/acme/widgets/actions/runs/4242	--jq	[.event, .status, .conclusion, .head_sha, .path] | @tsv
proven-tree: 199 passed, 3 failed

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-127/.claude/state/mutations/scripts_proven-tree.sh.20261201T021648Z.599196.bak) ===
  138: changed="$(git diff -z --no-renames --name-only 'HEAD^1' HEAD 2>/dev/null | tr '\0' '\n')" \
```

After both probes:

```
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

The unmutated suite, `bash scripts/attest.sh -- bash .claude/tests/proven-tree.test.sh`, tail:

```
  C-4  the always-full rule fails closed, and reads a name git would quote

  C-3  the runs a marker names are examined in order, at most ten

  AC-3  a squash merge (one parent) is proven the same way

  AC-4  record writes the marker in a pull_request run, and nothing otherwise

  AC-5  GITHUB_OUTPUT unset or unwritable never fails the job and never proves

proven-tree: 202 passed, 0 failed
```

**GREEN no-op** (verified by the orchestrator, 2026-12-01). After the R-1 RED commit `505d2f1`, no source, workflow, hook, harness-config or `CLAUDE.md` file differs from the GATES commit `50233ad`; the suite passes on that tree:

```
$ git diff --quiet 50233ad 505d2f1 -- scripts/ .github .claude/hooks .claude/harness CLAUDE.md && echo identical
identical
$ bash scripts/attest.sh check -- bash .claude/tests/proven-tree.test.sh
status:   ok
exit:     0
last:     proven-tree: 202 passed, 0 failed
```

## Diff review

### Round 1 (2026-12-01)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file and ran no suite; scratch fixture `dr127` in the session scratchpad. It made read-only `gh api` GETs only.

What it checked: every exit path of `check` and `record`, the three API calls, the commented example, and the suite. No path in the script writes `proven=true` without every C-3 condition holding.

**Must fix:**

1. **A failed `proven` job skips the expensive gates** (`.github/workflows/gates.yml`, the commented example, `gates:` job, `if: needs.proven.outputs.proven != 'true'`)
   - **What this is:** the condition that decides whether the consumer's expensive job runs.
   - **Problem:** GitHub skips a job whose `needs` job failed unless its `if` uses a status function (`always()`, `!cancelled()`). If checkout or the upload step in `proven` fails, `gates` is skipped on both pull request and push runs. The script never fails the job, but those two steps can. C-1 says an error must cost a full run, never a skip.
   - **Fix:** in the commented example in `.github/workflows/gates.yml`, change the line to `if: ${{ !cancelled() && needs.proven.outputs.proven != 'true' }}` and add one sentence saying why.
   - **If we skip it:** a transient upload or checkout failure leaves main unjudged; with required checks the skipped `gates` job even reports as passing.
   - **Route:** GATES

**Should fix:**

2. **A rebase merge is only checked on its last commit for always-full paths** (`scripts/proven-tree.sh:138`, and the header sentence "A squash or rebase merge is proven the same way")
   - **What this is:** the rule that forces a full run when a lockfile, toolchain file or `.github/` path changed, so main's caches get seeded.
   - **Problem:** the rule reads `git diff HEAD^1 HEAD`; a rebase merge lands several commits and the push run sees only the tip. Reproduced with a stub `gh`: commit 1 adds `package.json` and `.github/workflows/gates.yml`, commit 2 changes `src/a`, and `check` prints `proven`. The tree is still genuinely proven; what is lost is the cache-seeding run.
   - **Fix:** in the `.github/workflows/gates.yml` header and the `scripts/proven-tree.sh` header, say that for a rebase merge the always-full rule sees only the last commit. Covering all landed commits would change AC-2 states 8-10 and belongs in a follow-up story.
   - **If we skip it:** a consumer that rebase-merges gets cold caches after a lockfile change while the header says that case always runs in full.
   - **Route:** GATES

3. **Two always-full behaviours have no test that fails when they break** (`.claude/tests/proven-tree.test.sh`; behaviour at `scripts/proven-tree.sh:126-146` and `:138`)
   - **What this is:** the fail-closed handling when paths cannot be classified, and the `-z` flag that stops git quoting unusual file names.
   - **Problem:** (a) no case removes `paths.conf` or the library; deleting the checks at lines 134 and 146 keeps the suite green, and a manifest change would then read as `proven`. (b) no case has a non-ASCII path; without `-z`, git prints `"caf\303\251/package.json"` quoted, the manifest and `.github/` rules stop matching, and the suite still passes.
   - **Fix:** in `.claude/tests/proven-tree.test.sh`, one case with `HARNESS_DIR` pointing at a directory with no `paths.conf` on the `package.json` merge, expecting `full`; one case merging `café/package.json`, expecting `full ... a manifest`. Earn each with one `scripts/mutate.sh` run; raise the floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`.
   - **If we skip it:** a later edit can remove either guard and nothing goes red; the result is a skipped cache-seeding run, not a wrongly proven tree.
   - **Route:** RED

What held up: forgery (a fork's artifact still needs a successful `pull_request` run of the same workflow path whose `head_sha` is the merged PR's head; the workflow file is part of `T`); `pull_request_target`, `workflow_run`, `merge_group` fail the event test; cancelled and in-progress runs fail; `?name=` is exact and case-sensitive (read-only: `gate-log` 0, `gate-logs` 1, `GATE-LOGS` 0); every `gh` error or malformed answer ends in `full`; pagination and the ten-run cap can only lose a proof; earlier `GITHUB_OUTPUT` content without a final newline loses the `proven` line (reads as not proven); `lib.sh` sourcing has no side effects the script depends on; the example's permissions, output wiring, `steps.record.outputs.name != ''` guard and `include-hidden-files: true` are right; the suite's stub guard and whole-value equality assertions leave no needle that cannot fail.

Not checked: the commented workflow has never executed; whether upload-artifact v4 refuses the same artifact name on "Re-run all jobs" (finding 1 covers that failure too); no suite run.

Route labels checked by the orchestrator with `classify.sh`: harness .github/workflows/gates.yml;harness scripts/proven-tree.sh;harness .claude/tests/proven-tree.test.sh;harness .claude/tests/floors.conf;harness .claude/tests/floors.test.sh; every path classifies `harness`, which the lock permits in both phases; the labels can be followed.

Verdict: fix 1 first.

### Round 2 (2026-12-01)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file, ran no suite, made no `gh` call.

What it checked: round 1's three fixes. Finding 1: `if: ${{ !cancelled() && needs.proven.outputs.proven != 'true' }}` is valid (the `${{ }}` wrapper is needed, a bare leading `!` being a YAML tag); a `proven` job failing at checkout, `record` or upload leaves the output empty and the gates run; `proven=false` or empty runs them; `proven=true` skips; a cancelled run skips as by default, and a cancelled PR run can never serve as proof; `proven` has no `needs`/`if`, so it cannot be skipped; on PR runs `check` always answers `full`, so a required `gates` job really runs. Finding 2: both headers carry the rebase caveat; the proven/not-proven paragraph matches the script. Finding 3 (R-1): both cases compare whole values; each probe turned exactly its three assertions red with the mutant reaching `proven=true` on a manifest change; the fixture copies run the copy's script under the copy's root, so the real rules are not masked; the café copy prepends one rule and pins its premises. The R-1 line numbers 134 and 138 are now 138 and 142 after f9b06aa's header growth.

**Should fix:**

1. **The header says lockfiles always run in full, but the stock rules only cover seven root-level names** (`.github/workflows/gates.yml`, header paragraph "Always full, whatever the API says")
   - **What this is:** the sentence telling a consumer which changes always force a full push run.
   - **Problem:** it says "a dependency manifest or lockfile (`paths.conf` calls it `manifest`)". The stock `paths.conf` names only root-level `package.json`, `package-lock.json`, `pnpm-lock.yaml`, `pyproject.toml`, `uv.lock`, `Cargo.toml`, `Cargo.lock`; `classify.sh` answers `source` for `yarn.lock`, `poetry.lock`, `web/package.json`, `web/package-lock.json`, `crates/a/Cargo.toml`, `sub/Cargo.lock`. A merge changing only one of those reads as `proven`. The toolchain rule has no such gap (basename at any depth).
   - **Fix:** in the `.github/workflows/gates.yml` header, say the manifest rule is exactly what `paths.conf` classifies `manifest` (in the stock file, those root-level names), and that a workspace or another lockfile needs a `manifest` rule in `paths.conf` or a `PROVEN_TREE_FULL_ON` pattern, e.g. `'yarn.lock */package.json */Cargo.toml'`. Comments only.
   - **If we skip it:** a yarn, poetry or workspace consumer gets cold caches after a lockfile change until the weekly run; the tree is still genuinely proven.
   - **Route:** GATES

Not checked: the commented workflow has never executed on GitHub (the `!cancelled()` behaviour is from documented semantics); whether upload-artifact v4 refuses the same name on a re-run (finding 1's fix makes that cost a full run); no suite run.

Route label checked by the orchestrator: `.github/workflows/gates.yml` classifies `harness`; the label can be followed.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-01T03:03:24Z
    commit: f9b06aa (working tree had uncommitted changes)
    tree:   c3f60b950bd0486050110904900ce9a2c3211edb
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


- **RED verified by the orchestrator (2026-12-01).** `attest.sh check` ok, none re-run: `proven-tree` exit 1, 50 passed / 141 failed, every failure from the missing script (43 exit-127 statuses, 93 empty outputs, 4 `No such file or directory` stdout lines, 1 missing marker file); the 50 that pass are 7 fixture premises and 43 "nothing happened" assertions, each with a red positive twin. `floors` and `settings` exit 0; `gates.sh --fast` exit 0 (nothing configured). No source, workflow or `CLAUDE.md` change.
- **One real `gh` call during RED (2026-12-01).** While checking that a stub would shadow `gh` on Windows, the test-developer's scratch `PATH` held a `C:/...` entry whose colon split it, and the real `gh.exe` ran `gh api x`: read-only, answered 404, nothing written. The suite now refuses to run any case unless `command -v gh` resolves to its own stub.
- **GREEN verified by the orchestrator (2026-12-01).** `attest.sh check` ok on tree `e2ca585a` for every run, none re-run: `proven-tree` 191/0; both tree guards 0 findings over 69 files (the new script included); `ci-local.sh --dry-run` exit 0, identical before and after the `gates.yml` edit (the developer diffed the two captures); `ci-local` suite 52/0 (it reads the real `gates.yml`); `gates.sh --fast` exit 0. No test changed; every added line of `gates.yml` is a comment. Every negative control in the handoff measured as RED recorded it, against a stub `gh` on a colon-free path, no network. One addition beyond C-5, for the reviewer and DV-2: the example's upload step sets `include-hidden-files: true`, because upload-artifact v4 skips hidden paths by default and the marker is under `.claude/` (from the developer's knowledge, not checked against the network).
- **Self-test before REVIEW (2026-12-01).** `selftest-needed.sh --suites` selected 19 of 38. A `feature-developer` on the GATES row (planned `opus`, resolved `claude-opus-5-5`, no override) ran `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` through attest on tree `115a9141` (after round 1's fixes): exit 0, `19 harness suite(s) passed.`, 1730 s, floors met (4665 executed, 4664 declared); `attest.sh check` ok. An earlier run started alongside review round 1 was voided by its fixes and stopped by the user. **After that run**, round 2's one finding changed only comment lines of `.github/workflows/gates.yml` (tree `5ed883f7`), by the user's choice to fix it after the self-test: on that tree `ci-local.sh --dry-run` printed the same six lines, the `ci-local` suite (the one that reads `gates.yml`) passed 52/0, and `gates.sh` exit 0. The other 18 suites were not re-run on the comment change; CI runs every suite on the PR.
- **Merged 2026-12-01** as PR #222 (merge commit cfc6000). CI on the PR passed: boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46565820241, gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46565820369. The commented example workflow in `gates.yml` has still not executed on GitHub; its first run is in a consumer that adopts it.
