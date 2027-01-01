---
id: HARNESS-187
title: Small fixes travel on a quick branch without a story
slug: small-fixes-travel-on-a-quick-branch-wit
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-187-small-fixes-travel-on-a-quick-branch-wit
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/check-boundaries.sh, scripts/proven-tree.sh, scripts/plan.sh, .claude/commands/quick-fix.md, .claude/commands/plan-story.md, .claude/skills/diff-review/SKILL.md, .claude/harness/procedure.md, .claude/harness/docs-shipped.conf, .claude/harness/VERSION, .github/workflows/gates.yml, README.md, .claude/tests/boundaries.test.sh, .claude/tests/proven-tree.test.sh, .claude/tests/plan.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh]
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance. Approved by the user on 2027-01-01 ("yes, plan the
/quick-fix story") after an audit of all 186 stories: 32 changed 10 lines or
fewer outside tests, at a median of 192 minutes from first commit to merge. The
aim is a smaller, cheaper process, so this story reuses what exists: one new
command, no new script, nothing added to CLAUDE.md or `rules.md`.

**The light path already exists, unnamed and unlimited** (read at `e1e9cb1`). With
no active story the phase lock is off. On a branch no story claims,
`check-boundaries.sh` runs 3a and the VERSION rule, prints `no story claims
branch` and exits. Nothing there limits size or paths: such a branch may edit
`gates.sh` today. Harness rounds and consumers' `harness/refresh-*` and `plan/*`
branches rely on that, so it stays, and only `quick/*` gets limits.

**The limit, measured** over the HARNESS merges on main, added plus deleted lines
outside `docs/`, `.claude/tests/`, VERSION and floors: 59 non-empty ones changed 20
or fewer, and 40 of those touched only paths C-2 allows.

**CI.** In the four set-up projects, 240 of 291 documents-only landings on main
changed only `docs/backlog/**/*.md`. The other 51 changed wiki pages, and every one of
the four has tests that read files under `docs/wiki/`. So "document" here means
backlog markdown, not all of `docs/`.

**What fails if this breaks:** no gate; all are unconfigured in this repository.
The `boundaries`, `proven-tree`, `plan` and `dispatch` suites are the evidence, and
CI runs them through `scripts/selftest.sh`. `required_gates` stays empty.

## Acceptance criteria

"A quick branch" is a branch named `quick/...` that no story claims. "Judged" means
`check-boundaries.sh` run against the base. "Counted lines" are C-1's.

- **AC-1** — Given a quick branch that keeps every rule below, when it is judged,
  then it exits 0 and one `ok` line gives the counted lines and the limit.
- **AC-2** — Given a quick branch with 21 counted lines, when it is judged, then it
  exits non-zero and a `FAIL` line names 21 and 20. With exactly 20 it passes. A
  counted file git cannot count (binary) is refused by name.
  *Control:* 20 counted lines plus 200 in tests and 200 in documents pass.
- **AC-3** — Given a quick branch that changes, adds or deletes one path C-2 does not
  allow, or deletes a test file, when it is judged, then it exits non-zero and a
  `FAIL` line names that path. This covers the phase lock, the gate scripts and
  settings, the workflows, story files, dependency manifests and tool settings.
- **AC-4** — Given a quick branch whose diff adds to a `source` path a line that block
  3j calls a suppression, when it is judged, then it exits non-zero and a `FAIL`
  line names the path and the rule id.
- **AC-5** — Given a quick branch that changes any path outside documents, when no
  commit message on it carries the evidence of C-3, then it is refused, and the
  `FAIL` line says what to write. A `Seen to fail:` line with no output block under it
  is refused, and so is one on a branch that changes no test file.
- **AC-6** — Given a branch that no story claims and that is not named `quick/...`,
  or a `quick/...` branch that a story claims, when it is judged, then none of the
  rules of AC-1 to AC-5 runs: a 500-line change to `scripts/gates.sh` with VERSION
  bumped on `harness/x` still exits 0.
- **AC-7** — Given a pull request whose every changed path is a `.md` file under
  `docs/backlog/`, when `proven-tree.sh check` runs, then it writes `proven=true`
  and calls no API, and `record` records nothing. One changed path outside that
  (`docs/wiki/a.md`, `README.md`, `docs/backlog/x.png`, a story renamed to
  `src/x.ts`), an empty diff, or a checkout that cannot tell, gives `proven=false`.
- **AC-8** — Given a push of one commit, or one merge, changing only such paths, when
  `check` runs, then it writes `proven=true` and calls no API. When the push's
  `before` is not HEAD's first parent, or cannot be read, the document rule does not
  apply and `check` answers as it does today.
- **AC-9** — Given `docs/backlog/follow-ups.md` with N lines that begin `- `, N at
  least 1, when `plan.sh after` runs, then its last block is the one in C-5, naming
  N. With no such file, or no such line, the output is byte for byte today's.
- **AC-10** — Given the shipped instructions, when they are read, then `/quick-fix`
  exists, runs on `opus` and states the limits; `diff-review` section 5 sends a
  Nice-to-have to the list and says it is not offered as a story, and step 1 of GATES →
  REVIEW in `procedure.md` tells the orchestrator to file them there; and `/plan-story`
  sends a request that fits the limits to `/quick-fix` instead of writing a story.

## Contract

RED may amend any block here, in place, with a reason; GREEN then builds what the
amended block says. The acceptance criteria are not amended this way.

**Writes:** `scripts/check-boundaries.sh`, `scripts/proven-tree.sh`, `scripts/plan.sh`, `.claude/commands/quick-fix.md`, `.claude/commands/plan-story.md`, `.claude/skills/diff-review/SKILL.md`, `.claude/harness/procedure.md`, `.claude/harness/docs-shipped.conf`, `.claude/harness/VERSION`, `.github/workflows/gates.yml`, `README.md`, `.claude/tests/boundaries.test.sh`, `.claude/tests/proven-tree.test.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`

RED writes the six files under `.claude/tests/`; GREEN writes the rest. All but
`README.md` classify as `harness`, so the lock will not hold either side to it.

**Oracle partition.** Settled: the limit 20 (the user) and the definition of a
document (Context). Everything else is mechanical: pin it exactly. Nothing is
oracle-free.

**C-1. The quick rules** run in `check-boundaries.sh` where `sid` is empty and `$br`
matches `quick/*`, after 3a and 3a-bis, which stay as they are, and before that
branch's exit. They read `git diff --no-renames "$BASE"...HEAD`. Counted lines are
added plus deleted (`--numstat`) over every changed path except tests (category
`test`, and `.claude/tests/*`), documents (category `docs`) and
`.claude/harness/VERSION`. All findings are reported, not only the first.

**C-2. Paths allowed; everything else is refused**, so a gate script added later is
refused until somebody allows it.

- `harness`: `.claude/agents/*`, `.claude/commands/*`, `.claude/skills/*`,
  `.claude/harness/procedure.md`, `.claude/harness/VERSION`, `.claude/tests/*.sh`, and
  `scripts/` `plan` `new-story` `story` `procedure` `tidy` `task` `dev` `doctor`
  `host-load` `run-status` `refresh-harness` (`.sh`). `floors.conf` is not allowed.
- `docs`: all but `docs/backlog/stories/*`, where acceptance criteria live.
- `source` and `test`: allowed, except a path with a component that begins with `.`,
  and a file named `*.config.*`, `*.toml`, `*.ini`, `*.cfg`, `*.lock`, `biome.json*`,
  `package.json`, `Makefile` or `justfile`: these set lint, type, coverage or test
  rules. A settings file under any other name passes as source.
- `config`, `manifest`, `vendor`, `ignored`: refused.

3j's `suppression_needles` and `suppression_hits` move, text unchanged, above the
exit so that AC-4 can call them; 3j stays their only other caller. AC-4 reads the
branch's net diff and has no exemption: a needed suppression is a story.

**C-3. Evidence** lives in a commit message, which git can read locally and in CI;
the PR description repeats it for the reader. One commit in `$BASE..HEAD` has either

- a line beginning `Seen to fail:` with, below it, a block `has_pasted_output`
  (`lib.sh`) accepts, and the diff changes a test file; or
- a line `No behaviour change: <reason>`, the reason not empty.

**What no script can check:** that the pasted output is real, that it came from this
test, or that "no behaviour change" is true. The reader of the PR judges that. Nor
can a script see that project code is security code; `/quick-fix` tells the agent to
stop there. And a pull request runs its own copy of `check-boundaries.sh`, so one
that edits the rules judges itself, as it can with every rule in that file.

**C-4. `proven-tree.sh`.** One function answers "documents only": at least one
changed path between `HEAD^1` and HEAD (`-z --no-renames`), and each begins
`docs/backlog/` and ends `.md`.

- `check` on `pull_request`: HEAD is GITHUB_SHA and has two parents, and documents
  only: `proven=true`. Otherwise today's answer, text unchanged.
- `check` on `push`: after the always-full rules, before the API. Documents only, and
  the one `"before": "<40 hex>"` in `$GITHUB_EVENT_PATH` equals `HEAD^1`:
  `proven=true`. Otherwise go on to the API as today.
- Both print `proven-tree: proven — only backlog documents changed (<n> path(s))`.
- `PROVEN_TREE_FULL_ON` still wins in `check`, on both events.
- `record` records nothing for documents only, whatever `PROVEN_TREE_FULL_ON` says:
  a marker would claim the gates passed on a tree they never saw.

A job skipped by its `if:` reports success to a required check; a workflow skipped by
`paths-ignore` leaves it pending. That is why this is an answer inside the run and
not a path filter. `boundaries.yml` is not touched: it always runs, and it is what
reads story files. Callers: consumers' workflows, and `ci-local.sh`, where `check`
still answers full.

**What reaches consumers.** The refresh replaces scripts and leaves
`.github/workflows/`. Two projects (fantasy-world-builder, manga-translator)
already run the `proven` job and gain this from a refresh alone. The other two
(clean_calendar, trump-crime-family) have a single job and need a hand edit: a
`check` step first, and `if: steps.check.outputs.proven != 'true'` on each later
step. The `gates.yml` header gets that as a short example, and its text on `check`
is corrected. The header is a comment and no suite reads it.

**C-5. The list** is `docs/backlog/follow-ups.md`, created by its first writer, one
line per item: `- <path>: <what is wrong>; <the fix>. (<story id>, round <n>, finding
<m>)`. The orchestrator, told by one sentence in `procedure.md`, adds lines on the
story's branch while acting on a diff
review: each Nice-to-have, and each declined Should-fix still worth doing. The quick
fix that does an item deletes its line in the same PR. A merge conflict keeps both
sides. `docs-shipped.conf` lists it `written`. A wrong result, crash or data loss
outside the story's own work is a real defect and goes to `/plan-story`.
`plan.sh after` appends, as its last block (count with awk, not `grep -c`):

    Follow-ups: <N> in docs/backlog/follow-ups.md. /quick-fix does a batch on one branch; none needs a story.

**C-6. `/quick-fix [what]`**, `model: opus`, under 50 lines, one agent, no dispatch.
With no argument it takes as many items from the list as fit. It stops and names
`/plan-story` when a story is active in this checkout, the change passes a limit, or
it touches security (sign-in, permissions, secrets, checks on input). Otherwise:
branch `quick/<slug>` from main; for a behaviour change write the test, watch it
fail, then fix; run that one test; bump VERSION when this is the harness's own
repository; commit with C-3's evidence; run `check-boundaries.sh`; push; open a PR
saying what, why and the evidence in a few lines. CI runs the gates; no full local
run. README's command table gets one row.

## Deferred verifications

**DV-1. The defect put back.** With the `quick/*` pattern in `check-boundaries.sh`
changed so it never matches, the refusals of AC-2 to AC-5 in `boundaries` **must** go
red and AC-6's rows **must not**. RED cannot run it: there is no pattern yet.
Through `scripts/mutate.sh`, against that one suite. **Owner: GATES.**

**DV-2. Real lines of the tree.** In a throwaway clone of the GREEN commit, two
branches cut from it, each with one comment line changed, VERSION bumped and a
`No behaviour change:` line: `quick/a` editing `scripts/gates.sh` **must** be refused
naming that path, and `quick/b` editing `scripts/plan.sh` **must** exit 0. RED cannot
run it: no rule exists. **Owner: GATES.**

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

Planned by `bash scripts/plan.sh write HARNESS-187` from `.claude/harness/models.conf`.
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

- PLANNED, 2027-01-01: `lead-po`, planned `fable`, resolved Opus 5.6 (`claude-opus-5-6`). No verdict yet: it comes from how much of the Contract RED has to amend.

<!-- One line per dispatch, as it happened: phase, agent, the model that
     actually ran, and — if a phase was planned for one model and ran on
     another — what that changed. A choice with no verdict is folklore. -->
## Out of scope

- Limits on any other unclaimed branch. A large change on a branch not named
  `quick/` is judged as today; enforcing more would stop refreshes.
- Relaxing 3a. In a set-up project a `source` change with no test change is refused on
  a quick branch too, a comment fix included.
- Skipping CI for wiki pages, README or any markdown outside `docs/backlog/`.
- Editing any consumer's workflow, or refreshing one. Whether a real pull request
  skips its jobs is seen on the first backlog-only one after a refresh, not here.
  fantasy-world-builder has a test that reads its own story files; a break there
  shows on the next code pull request or the weekly run, or that project sets
  `PROVEN_TREE_FULL_ON`.
- Filling the list from the 186 past stories.
- A project-defined list of off-limits paths.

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


- 2027-01-01, user decisions before RED, both as planned: CI skips only markdown
  under `docs/backlog/`, not every document; and a `source` change with no test
  change stays refused on a quick branch, a comment fix included.
