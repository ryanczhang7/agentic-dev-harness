---
id: HARNESS-187
title: Small fixes travel on a quick branch without a story
slug: small-fixes-travel-on-a-quick-branch-wit
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-187-small-fixes-travel-on-a-quick-branch-wit
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/check-boundaries.sh, scripts/proven-tree.sh, scripts/plan.sh, .claude/commands/quick-fix.md, .claude/commands/plan-story.md, .claude/skills/diff-review/SKILL.md, .claude/harness/procedure.md, .claude/harness/docs-shipped.conf, .claude/harness/VERSION, .github/workflows/gates.yml, README.md, .claude/tests/boundaries.test.sh, .claude/tests/proven-tree.test.sh, .claude/tests/plan.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/reporting.test.sh]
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

**Writes:** `scripts/check-boundaries.sh`, `scripts/proven-tree.sh`, `scripts/plan.sh`, `.claude/commands/quick-fix.md`, `.claude/commands/plan-story.md`, `.claude/skills/diff-review/SKILL.md`, `.claude/harness/procedure.md`, `.claude/harness/docs-shipped.conf`, `.claude/harness/VERSION`, `.github/workflows/gates.yml`, `README.md`, `.claude/tests/boundaries.test.sh`, `.claude/tests/proven-tree.test.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/tests/sigpipe.test.sh`

RED writes the six files under `.claude/tests/`; GREEN writes the rest. All but
`README.md` classify as `harness`, so the lock will not hold either side to it.

*RED, added:* GREEN also writes `.claude/tests/sigpipe.test.sh`, only the three line
numbers in its `DISCARDED` list that point into `check-boundaries.sh` (439, 475, 712).
Reason: moving the two functions above the exit moves those lines, and the suite then
fails on its freshness check. RED cannot know the new numbers. HARNESS-175 and
HARNESS-177 did the same in GREEN.

*RED, added (return 2):* `.claude/tests/reporting.test.sh`, one row in `NEXT_TABLE`.
Reason: that suite wants a row for every file in `.claude/commands/`, and this story adds one.

**Oracle partition.** Settled: the limit 20 (the user) and the definition of a
document (Context). Everything else is mechanical: pin it exactly. Nothing is
oracle-free.

**C-1. The quick rules** run in `check-boundaries.sh` where `sid` is empty and `$br`
matches `quick/*`, after 3a and 3a-bis, which stay as they are, and before that
branch's exit. They read `git diff --no-renames "$BASE"...HEAD`. Counted lines are
added plus deleted (`--numstat`) over every changed path except tests (category
`test`, and `.claude/tests/*`), documents (category `docs`) and
`.claude/harness/VERSION`. All findings are reported, not only the first.
*RED, added (return 1):* with `--ignore-submodules=none`, so the diff lists a submodule
even where its `ignore` setting hides it.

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
  *RED, added:* no rule is needed for `ignored`: `classify_stdin` never answers it. A
  file forced in past `.gitignore` is judged by its `paths.conf` category.
  *RED, added (return 1):* a submodule (mode 160000) is refused whatever its category,
  because its counted lines say nothing about how much code it brings in. That is
  AC-2's reason for refusing a file git cannot count.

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
*RED, added (return 1):* this diff lists a submodule even where its `ignore` setting hides it.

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
*RED, added:* step 1 of GATES → REVIEW carries one sentence with both `Nice-to-have` and
`docs/backlog/follow-ups.md`. That part of `procedure.md` is 15,331 bytes and
`rules-trim` allows 15,400, so it has 69: `File each Nice-to-have in
`docs/backlog/follow-ups.md`.` fits. The rest (the declined Should-fix, the line's form)
goes in `diff-review` section 5, whose Nice-to-have bullet names the list and says
`not offered as a story`.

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
*RED, added:* the tests look for these words in it: `20 counted lines`, `quick/`,
`/plan-story`, `security`, `docs/backlog/follow-ups.md`, `Seen to fail:`,
`No behaviour change:`, `bash scripts/check-boundaries.sh`; and in `/plan-story`, one
paragraph above the `new-story.sh` line with `/quick-fix` and `instead of writing a
story`. Reason: AC-10 is about prose, so the test needs agreed words.

## Deferred verifications

**DV-1. The defect put back.** With the `quick/*` pattern in `check-boundaries.sh`
changed so it never matches, the refusals of AC-2 to AC-5 in `boundaries` **must** go
red and AC-6's rows **must not**. RED cannot run it: there is no pattern yet.
Through `scripts/mutate.sh`, against that one suite. **Owner: GATES.**

*Result, 2027-01-01, on `d0bcbe0`: passed.* Line 565 of `check-boundaries.sh` changed by
`mutate.sh` from `quick/*` to `quick-never/*`, suite `boundaries`. Red: AC-1's one, AC-2's
two, AC-3's one, AC-4's one and AC-5's five, as the handoff predicted. AC-6 stayed green.

    FAIL HARNESS-187 AC-2: 21 counted lines are refused, the line naming 21 and 20
         expected: exit non-zero
         names 21|20
         actual:   exit 0
    FAIL HARNESS-187 AC-5: Seen to fail: on a branch that changes no test file is refused
         expected: exit non-zero
         names No behaviour change:
         actual:   exit 0
    boundaries: 834 passed, 10 failed
    === mutate: command exited 1; restored (verified byte-for-byte against ...scripts_check-boundaries.sh.20270101T233125Z.1884.bak) ===

**DV-2. Real lines of the tree.** In a throwaway clone of the GREEN commit, two
branches cut from it, each with one comment line changed, VERSION bumped and a
`No behaviour change:` line: `quick/a` editing `scripts/gates.sh` **must** be refused
naming that path, and `quick/b` editing `scripts/plan.sh` **must** exit 0. RED cannot
run it: no rule exists. **Owner: GATES.**

*Result, 2027-01-01, in a scratch clone of `d0bcbe0`: passed.* Each branch changes the
script's second line, a comment, bumps VERSION and says `No behaviour change:`.

    --- quick/a   scripts/gates.sh
    ok    harness version bumped alongside the change
    FAIL  quick branch: 'scripts/gates.sh' may not change without a story (a harness path that is not on the list)
    exit 1
    --- quick/b   scripts/plan.sh
    ok    harness version bumped alongside the change
    ok    quick branch: 2 counted line(s), limit 20
    exit 0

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
- RED, 2027-01-01: `test-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`). Four additions to the Contract, none changing a rule: the PLANNED draft held.
- GREEN, 2027-01-01: `feature-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`). Every count RED predicted was met on the first closing run; no test and no Contract block changed.
- DIFF-REVIEW round 1, 2027-01-01: `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`). One Must fix, a wrong `proven=true` that RED, GREEN and two orchestrator reads had missed.
- RED return 1, 2027-01-01: `test-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`). Found that the review's fix for the quick branch was not enough by itself.
- GREEN return 1, 2027-01-01: `feature-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`). Both new tests passed on the first closing run.
- DIFF-REVIEW round 2, 2027-01-01: `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`). Ship, no findings.
- REVIEW, PR feedback, 2027-01-01: `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`).
- RED return 2, 2027-01-01: `test-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`).
- GREEN return 2, 2027-01-01: `feature-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`).
- DIFF-REVIEW round 4, 2027-01-01: `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`). Ship, no findings.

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

Each script is run whole in a fixture repository with real commits; the instructions
are read as text. 53 new assertions, one per run of a script, each comparing the whole
verdict (exit status, what a `FAIL` line names, and any other `FAIL` line).

| Criterion | Suite, assertions | What they pin |
|---|---|---|
| AC-1 | boundaries 1 | every allowed class on one branch: exit 0, one `ok` line with 17 and 20 |
| AC-2 | boundaries 3 | 20 passes (the control's 200 and 200 beside it); 21 refused; a binary file refused by name |
| AC-3 | boundaries 3 | 28 refused paths on one branch, edited, added, deleted and moved: each named, nothing else refused; a name git has to quote; a submodule its `ignore` setting hides |
| AC-4 | boundaries 1 | `eslint-disable` and the two-line `empty-handler`, each by path and rule id |
| AC-5 | boundaries 7 | no evidence; no block; block above the line; empty or mid-line reason; no test changed; the line with its block passes; documents alone need none |
| AC-6 | boundaries 2 | one change that breaks every rule passes on `harness/quick/x` and on a claimed `quick/claimed` |
| AC-7 | proven-tree 13 | one proven; ten answers of full, one for a hidden submodule, today's words; `PROVEN_TREE_FULL_ON`; `record` |
| C-1 | boundaries 1 | source with no test change: 3a still refuses a quick branch, and nothing else does |
| AC-8 | proven-tree 9 | a merge and a single commit proven with an empty `gh` log; seven others answered as today |
| AC-9 | plan 4 | no file, no item, one item, three items: the whole output |
| AC-10 | dispatch 9 | the real files 1; controls 8, one thing gone each |

Setup that discriminates without a case of its own: main moves on by 30 lines in a refused
file after the branches are cut, and both commits on main carry evidence; AC-1's branch
adds a suppression and removes it again, keeps two in a test, and changes a binary document.

## Handoff: RED -> GREEN

**1. Commands.** One after the other:

    bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh boundaries proven-tree plan dispatch floors
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

**2. The runs,** Windows, local. Logs are under `.claude/state/attest-logs/`.

Both on tree `1434b8c4761d74f59045de8ced0cc2745812b852`:

| Run | `exit:` | `last:` | Log |
|---|---|---|---|
| the five suites | 1 (895 s) | `4 of 5 harness suite(s) FAILED.` | `20270101T211125Z.5894.log` |
| `gates.sh --fast` | 0 (1 s) | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20270101T212621Z.123255.log` |

`gates.sh --fast` ran nothing: every gate here is unconfigured. It is no evidence.
`sigpipe`, `grep-count` and `selftest-needed` on the same tree: 141, 88 and 2053 passed, 0 failed.

| Suite | Now | GREEN must reach |
|---|---|---|
| boundaries | 834 passed, 10 failed | 844, 0 |
| proven-tree | 266 passed, 4 failed | 270, 0 |
| plan | 369 passed, 2 failed | 371, 0 |
| dispatch | 378 passed, 1 failed | 379, 0 |
| floors | 9 passed, 0 failed | 9, 0 |

**3. The failures,** from the first log. In `boundaries` today's script says `no story
claims branch` and exits 0, so every refusal reads `exit 0` and names nothing:

    FAIL HARNESS-187 AC-1: a quick branch that keeps every rule exits 0, and one ok line gives its 17 counted lines and the limit of 20
         expected: exit 0
         1 such line
         actual:   exit 0
         0 such line
    FAIL HARNESS-187 AC-2: a counted file git cannot count is refused by name
         expected: exit non-zero
         names src/qk.bin
         actual:   exit 0
    FAIL HARNESS-187 AC-2: 21 counted lines are refused, the line naming 21 and 20
         expected: exit non-zero
         names 21|20
         actual:   exit 0
    FAIL HARNESS-187 AC-3: the phase lock, gate scripts, settings, workflows, a story, manifests, tool settings, a moved hook and two deleted tests are each refused by name
         expected: exit non-zero
         names .claude/hooks/phase-guard.sh
         (27 more `names` lines, then)
         actual:   exit 0
    FAIL HARNESS-187 AC-4: a directive, and a two-line empty handler, added to source are each refused by path and rule id
         expected: exit non-zero
         names src/main.ts|eslint-disable
         names src/qk.ts|empty-handler
         actual:   exit 0
    FAIL HARNESS-187 AC-5: no evidence in any message is refused, saying both lines that would do
         expected: exit non-zero
         names Seen to fail:|No behaviour change:
         actual:   exit 0
    FAIL HARNESS-187 AC-5: a Seen to fail: line with no output block in its own message is refused
         expected: exit non-zero
         names Seen to fail:|No behaviour change:
         actual:   exit 0
    FAIL HARNESS-187 AC-5: an output block above the Seen to fail: line is not under it
         expected: exit non-zero
         names Seen to fail:|No behaviour change:
         actual:   exit 0
    FAIL HARNESS-187 AC-5: No behaviour change: with no reason, or not at the start of a line, is refused
         expected: exit non-zero
         names Seen to fail:|No behaviour change:
         actual:   exit 0
    FAIL HARNESS-187 AC-5: Seen to fail: on a branch that changes no test file is refused
         expected: exit non-zero
         names No behaviour change:
         actual:   exit 0

`proven-tree`: today's answer is full on a pull request, the API's on a push, and `record` makes a marker:

    FAIL HARNESS-187 AC-7: a story edited, one added under a non-ASCII name and one deleted: proven, three paths, no API call
         expected: exit 0
         proven-tree: proven — only backlog documents changed (3 path(s))
         proven=true

         actual:   exit 0
         proven-tree: full — GITHUB_EVENT_NAME is pull_request, not push
         proven=false
    FAIL HARNESS-187 AC-7: record records nothing for it, even where PROVEN_TREE_FULL_ON names those paths
         expected: exit 0, output [], marker absent, said recorded: no
         actual:   exit 0, output [name=proven-tree-41e612fa8085f90ae6162e0aab4695723f1b89a2
         path=.claude/state/proven-tree/proven-tree-41e612fa8085f90ae6162e0aab4695723f1b89a2
         ], marker present, said recorded: yes

    FAIL HARNESS-187 AC-8: a push of one merge is proven with no API call
         expected: exit 0
         proven-tree: proven — only backlog documents changed (3 path(s))
         proven=true

         actual:   exit 0
         proven-tree: proven — tree 41e612fa8085f90ae6162e0aab4695723f1b89a2, pull_request run 4242
         proven=true
    FAIL HARNESS-187 AC-8: a push of one commit is proven with no API call
         expected: exit 0
         proven-tree: proven — only backlog documents changed (3 path(s))
         proven=true

         actual:   exit 0
         proven-tree: full — the pull request lookup failed: gh exited 1
         proven=false

`plan`: in both, the actual output is the expected one without its last block, `Follow-ups: 1 in ...` and `Follow-ups: 3 in ...`:

    FAIL HARNESS-187 AC-9: with one item the last block says 1
    FAIL HARNESS-187 AC-9: with three items the last block says 3

`dispatch`, each thing the four files do not say yet:

    FAIL HARNESS-187 AC-10: /quick-fix is there, on opus, with its limits; the review skill, the review step and /plan-story send small work to it
         expected:
         actual:   .claude/commands/quick-fix.md: is missing
         .claude/skills/diff-review/SKILL.md: section 5's Nice-to-have bullet does not say `docs/backlog/follow-ups.md`
         .claude/skills/diff-review/SKILL.md: section 5's Nice-to-have bullet does not say `not offered as a story`
         .claude/harness/procedure.md: one sentence of the review step does not hold both `Nice-to-have` and `docs/backlog/follow-ups.md`
         .claude/commands/plan-story.md: one paragraph above new-story.sh does not hold both `/quick-fix` and `instead of writing a story`

**4. What the tests pin.** Nothing is sourced; the scripts' output is the interface.

- `check-boundaries.sh`: the words of its lines are free. A `FAIL` line must name, as
  whole words: the path (AC-3, AC-4, the binary file), the rule id as 3j prints it, `21` and
  `20`, and for missing evidence both `Seen to fail:` and `No behaviour change:` (with no
  test changed, at least the second). One `ok` line holds both `17` and `20`. Every `FAIL`
  line of a case must be about what the case names, so do not print a summary `FAIL`.
- `proven-tree.sh`: the lines in C-4, whole. Free: the reason when `PROVEN_TREE_FULL_ON`
  wins on `pull_request`, and what `record` prints, as long as it is not `proven-tree: recorded`.
- `plan.sh after`: C-5's line, whole, after one empty line, last.
- The instructions: the words C-5 and C-6 now list.

Not tested: that findings of two different rules are all reported in one run (each refused
branch breaks one rule); a payload with no space after `"before":`; C-6's prose beyond the
listed words (one agent, stops when a story is active); README's row, VERSION,
`docs-shipped.conf` and the `gates.yml` header.

**5. Passed on arrival: 32 of the 49.** They are right to pass: each says something stays as
it is, or is a control, and DV-1 is GATES' to run.

- boundaries 5: exactly 20 passes; evidence with its block passes; documents alone pass;
  AC-6's two.
- proven-tree 17: AC-7's nine answers of full and `PROVEN_TREE_FULL_ON`; AC-8's `PROVEN_TREE_FULL_ON`
  and six that go to the API.
- plan 2: no file, no item. dispatch 8: the controls, over text of their own.

**6. The fixtures can be satisfied.** Scratch only, not in the repository: a rough build of
C-1 to C-6 on a clone of `8a9c35d` with these test files gave 
`boundaries: 844 passed, 0 failed`, `proven-tree: 270 passed, 0 failed`, `plan: 371 passed, 0 failed` and `dispatch: 379 passed, 0 failed`.
Since that `boundaries` run two paths in its block were respelled; the 15 new ones passed again.
Faults put into that build, and what failed:

| Fault | Failed |
|---|---|
| the diff against main's tip, not the merge base | 13 of boundaries' 15 |
| `.claude/tests/*` not counted as tests | 6: AC-1, AC-2 (3), AC-3, AC-5's passing line |
| all messages read as one text | 2: no block in its own message, block above |
| evidence looked for in all history | the 5 evidence refusals |
| `proven-tree.sh` lets git pair renames | 1: a source file renamed into `docs/backlog/` |
| `before` not compared | 3: older, none, two |

**7. Callers checked.** `suppression_needles` and `suppression_hits` are called only in
`check-boundaries.sh`, block 3j; no suite extracts them by name. `proven-tree.sh` is run by no
workflow here (the `gates.yml` header shows it in comments), and `ci-local.sh` does not name it.

**8. Traps.**

- Moving the two functions breaks three line numbers in `sigpipe.test.sh` (see Contract):
  `bash scripts/selftest.sh sigpipe` prints the stale ones.
- `procedure.md` has 69 bytes to spare in its GATES part; `bash scripts/selftest.sh rules-trim procedure`.
- `suppression_hits` reads a `--unified=0 --no-color` diff, and the needle table first.
- A `problem` called in a pipeline or `$( )` sets `fail` in a subshell, and the run exits 0.
- 3a's `$changed` pairs renames; the quick rules need their own `--no-renames` list.
- `classify_stdin` calls `.claude/tests/*` `harness`, so `$tst` does not count it.
- `git log` over the range joins messages; read each commit by itself.
- A file added empty is changed and has `0 0` in `--numstat`.
- `shipped-docs` fails until `docs-shipped.conf` lists `docs/backlog/follow-ups.md`.
- `proven-tree.sh check` must not write where GITHUB_OUTPUT cannot be written (AC-5 of HARNESS-127).

**9. Declined.** DV-1 (the pattern that never matches) and DV-2 (two branches in a clone of
the GREEN commit): RED cannot run them, there is no pattern and no rule yet. Owner: GATES.
The faults in point 6 were in a scratch build and discharge neither.
DV-1 should read as today: `boundaries: 834 passed, 10 failed`, AC-1 red too, AC-6 green.

**10. Files touched:** `boundaries`, `proven-tree`, `plan` and `dispatch` `.test.sh`, `floors.conf`
(four floors and a dated note), `floors.test.sh` (the same four), all under `.claude/tests/`, and
this story. One existing line changed: `proven-tree`'s runner now unsets `GITHUB_EVENT_PATH`.
`boundaries` declares two more paths `fixture-only`, and spells `floors.conf` in two pieces:
`selftest-needed.test.sh` pins which suites name that path and `CLAUDE.md`. So name neither whole there.

**11. Contract amended,** four places marked *RED, added*: `sigpipe.test.sh` in Writes; `ignored` in
C-2; the sentence and its size in C-5; the agreed words in C-6. No criterion touched.

### Return 1

Four new assertions, for R-1 (two), R-2 and R-3; nothing else in the suites changed. Two
fail, for R-1. Both runs are on tree `9b976a8aec03bf8d9f91851c95c2ba8ad0f7428b`, Windows, local:

| Run | `exit:` | `last:` | Log |
|---|---|---|---|
| `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh boundaries proven-tree floors` | 1 (908 s) | `2 of 3 harness suite(s) FAILED.` | `20270102T015741Z.56.log` |
| `bash scripts/attest.sh -- bash scripts/gates.sh --fast` | 0 (1 s) | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20270102T021250Z.62179.log` |

| Suite | Now | GREEN must reach |
|---|---|---|
| boundaries | 846 passed, 1 failed | 847, 0 |
| proven-tree | 270 passed, 1 failed | 271, 0 |
| floors | 9 passed, 0 failed | 9, 0 |

The failures, from the first log:

    FAIL HARNESS-187 AC-3: a submodule moved to another commit is refused by name, where its ignore setting hides it
         expected: exit non-zero
         names lib/engine
         actual:   exit 0
    FAIL HARNESS-187 AC-7: with a story and a submodule marked ignore = all changed the answer is full
         expected: exit 0
         proven-tree: full — GITHUB_EVENT_NAME is pull_request, not push
         proven=false
         actual:   exit 0
         proven-tree: proven — only backlog documents changed (1 path(s))
         proven=true

For GREEN:

- Build the *return 1* amendments in C-1, C-2 and C-4. The flag alone is not enough in
  `quick_diff`: a moved submodule then counts 2 lines of `source` and passes. The refusal needs
  the mode, which `--numstat` does not print and `--raw` does, on both sides of the change.
- A rough build in a scratch clone gave `proven-tree: 271 passed, 0 failed` and, for the part of
  `boundaries` described under R-2, `19 passed, 0 failed`.
- `proven-tree.sh` has a second `git diff` with the same gap: the `changed=` list that
  `PROVEN_TREE_FULL_ON` and the always-full paths are matched against on a push. No test holds it.
- So has block 3a's `changed=` in `check-boundaries.sh`, for story branches too. C-1 says 3a stays
  as it is, so it is not part of this.
- Lines added to `check-boundaries.sh` above its later blocks move the numbers in
  `sigpipe.test.sh` again: run `bash scripts/selftest.sh sigpipe`.

Not tested: a submodule added or removed on a quick branch; one under a documents or test path;
`PROVEN_TREE_FULL_ON` naming a submodule.

### Return 2

One row in `NEXT_TABLE` of `reporting.test.sh`, for R-4; no floor changed. Both runs are on tree
`c5ac8472346e5ea9f4f11544f42da1b8ff9ed396`, Windows, local:

| Run | `exit:` | `last:` | Log |
|---|---|---|---|
| `bash scripts/attest.sh -- bash scripts/selftest.sh reporting` | 1 (6 s) | `1 of 1 harness suite(s) FAILED.` | `20270102T024822Z.939.log` |
| `bash scripts/attest.sh -- bash scripts/gates.sh --fast` | 0 (0 s) | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20270102T024829Z.1375.log` |

`reporting: 52 passed, 1 failed`. The failure, from the first log:

    FAIL reporting_problems over the real tree prints nothing: every site that speaks to the user carries the reporting rule
         expected:
         actual:   .claude/commands/quick-fix.md: its last paragraph does not name `bash scripts/plan.sh after`

GREEN must reach `reporting: 53 passed, 0 failed`, which also meets its floor of 53. Diff review
round 3, finding 2 has the exact paragraph for `quick-fix.md`.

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

### R-1 (a submodule git is told to ignore)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2027-01-01, diff review round 1, finding 1
- What was missing: no fixture has a submodule, so nothing noticed that `git diff` omits one marked `ignore = all`. No existing assertion is wrong. AC-3 ("one path C-2 does not allow") and AC-7 ("one changed path outside that") already cover it.
- How it was found: the review moved such a submodule in a clone; `check` answered proven.
- What it must assert: `check` answers full, and a quick branch is refused, naming the path.
- What it asserts now, one assertion in each suite, both over a submodule `lib/engine` with `ignore = all`, on the base already:
  - `proven-tree`: a pull request's merge that moves it and edits a story gives the full answer and `proven=false`.
  - `boundaries`: a quick branch that moves it, and keeps every other rule (a test changed, evidence given), exits non-zero, and the only `FAIL` names `lib/engine`.
- What earns it: both are red against today's scripts, for that reason:

    FAIL HARNESS-187 AC-3: a submodule moved to another commit is refused by name, where its ignore setting hides it
         expected: exit non-zero
         names lib/engine
         actual:   exit 0
    FAIL HARNESS-187 AC-7: with a story and a submodule marked ignore = all changed the answer is full
         expected: exit 0
         proven-tree: full — GITHUB_EVENT_NAME is pull_request, not push
         proven=false
         actual:   exit 0
         proven-tree: proven — only backlog documents changed (1 path(s))
         proven=true

- The fixture is real. In `boundaries`, `git diff --name-only main...HEAD` lists `tests/main.test.ts` alone; with `--ignore-submodules=none`, `lib/engine` too. In `proven-tree`, the same for `HEAD^1` to HEAD: `A.md` alone, then `lib/engine` too. `git add -A` keeps the entry, since its directory is there and empty.

### R-2 (an earlier failure on a quick branch)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2027-01-01, diff review round 1, finding 2
- What was missing: no case has a 3a failure with every quick rule passing, so the line that keeps the earlier failure can go unnoticed. No existing assertion is wrong.
- How it was found: the review deleted that line; the `FAIL` still printed and the exit became 0.
- What it must assert: source changed, no test changed, `No behaviour change:` given: exit non-zero, the 3a `FAIL`, and no other.
- What it asserts now: that, in one assertion. The run prints 3a's `FAIL`, then `ok    quick branch: 1 counted line(s), limit 20`, and exits 1.
- What earns it: it passes on arrival. With line 562 deleted it is the only assertion to go red besides R-1's:

    bash scripts/mutate.sh scripts/check-boundaries.sh '/^  \[ "\$was" -eq 0 \] || fail=\$was$/d' -- bash .claude/tests/cut.test.sh
      562 -   [ "$was" -eq 0 ] || fail=$was
    FAIL HARNESS-187 C-1: source changed with no test change is refused on a quick branch too, and by nothing else
         expected: exit non-zero
         names 1 source file(s) changed with no test changes
         actual:   exit 0
         names 1 source file(s) changed with no test changes
    boundaries: 17 passed, 2 failed
    mutate: command exited 1; restored (verified byte-for-byte)

- Where it ran, and R-3's: a scratch clone. `cut.test.sh` is `boundaries.test.sh` with its setup and its HARNESS-187 part, every assertion unchanged, 19 in all. Without a mutation it gives `18 passed, 1 failed`; the 1 is R-1's.

### R-3 (a name git has to quote)

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2027-01-01, diff review round 1, finding 3
- What was missing: the refusal of such a name had no case. No existing assertion is wrong.
- How it was found: the review deleted the refusal; an added suppression in `src/a"b.ts` passed.
- What it must assert: the branch is refused, naming the path.
- What it asserts now: a quick branch that adds `src/a"b.ts` holding `f() // eslint-disable-line no-console`, with a test changed and evidence given, exits non-zero, and the only `FAIL` names the path as git prints it, `src/a\"b.ts`. The entry is in the index only, never a file, and the next case starts from a clean `main`.
- What earns it: it passes on arrival. With line 523 deleted it is the only assertion to go red besides R-1's:

    bash scripts/mutate.sh scripts/check-boundaries.sh '/no="a name git has to quote"/d' -- bash .claude/tests/cut.test.sh
      523 -     case "$p" in \"*) no="a name git has to quote" ;; esac
    FAIL HARNESS-187 AC-3: a name git has to quote, which the suppression rule cannot read, is refused by name
         expected: exit non-zero
         names src/a\"b.ts
         actual:   exit 0
    boundaries: 17 passed, 2 failed
    mutate: command exited 1; restored (verified byte-for-byte)

Carried to GREEN: round 1, findings 1, 4, 5

### R-4 (the next-action table)

- **Adjudicated R-4:** `fable` (resolved claude-fable-5-2), 2027-01-01, diff review round 3 (PR feedback), finding 1
- What was missing: `reporting.test.sh` lists every command with the next step it must name, and RED added `/quick-fix` without a row. The Contract's Writes did not name the suite.
- How it was found: CI on the pull request. RED, GREEN and the orchestrator ran named suites and left the rest to CI; `selftest-needed.sh --suites` does select `reporting`.
- What it must assert: the last paragraph of `quick-fix.md` names `bash scripts/plan.sh after`.
- What it asserts now: that, through the new row `quick-fix|bash scripts/plan.sh after` in `NEXT_TABLE`. Nothing else in the suite changed.
- What earns it: it is red against today's `quick-fix.md`, for that reason, so no mutation is needed. Before the row, the same assertion said `has no row in the next-action table`:

    FAIL reporting_problems over the real tree prints nothing: every site that speaks to the user carries the reporting rule
         expected:
         actual:   .claude/commands/quick-fix.md: its last paragraph does not name `bash scripts/plan.sh after`
    reporting: 52 passed, 1 failed

Carried to GREEN: round 3, findings 2

## Diff review

### Round 1 (2027-01-01)

Resolved model: `claude-fable-5-2` (Fable 5.2), the `fable` the DIFF-REVIEW row plans.
Reviewed `git diff origin/main...HEAD` at `e250b86`, 19 files. All experiments ran in a clone; the worktree was not touched.

What this change does: A branch named `quick/...` that no story claims is now held to four rules by `quick_rules` in `scripts/check-boundaries.sh`: 20 counted lines, an allow-list of paths, no added suppression, and evidence in a commit message. `scripts/proven-tree.sh check` answers `proven=true` without the API when only `docs/backlog/**/*.md` changed, on a pull request or a one-commit push. `plan.sh after` counts `docs/backlog/follow-ups.md`, and `/quick-fix` plus three instruction files send small work there.

Load assumed: one developer's machine and one CI run per pull request, across four consumer projects. Nothing here is hot.

**Must fix:**

1. **A submodule bump is proven as "only backlog documents"** (`scripts/proven-tree.sh:89-97`, `docs_only`; same gap in `quick_diff`, `scripts/check-boundaries.sh:490`)
   - **What this is:** The function that lists what changed between `HEAD^1` and HEAD, to decide whether CI may be skipped.
   - **Problem:** `git diff` leaves out a submodule whose `.gitmodules` entry says `ignore = all`. Reproduced: a pull-request merge that moves `lib/engine` to a new commit and edits `docs/backlog/a.md` printed `proven-tree: proven — only backlog documents changed (1 path(s))` and wrote `proven=true`. With `--ignore-submodules=none` the same diff lists `lib/engine`. `quick_diff --numstat` hides the bump too, so a quick branch neither counts nor lists it.
   - **Fix:** Add `--ignore-submodules=none` to the `git diff` in `docs_only` (`scripts/proven-tree.sh`) and to `quick_diff` (`scripts/check-boundaries.sh`). Add one case each to `.claude/tests/proven-tree.test.sh` (answer is full) and `.claude/tests/boundaries.test.sh` (the gitlink path is refused or counted). The fixture needs a gitlink via `git update-index --cacheinfo 160000,...` and a `.gitmodules` with `ignore = all` already on the base.
   - **If we skip it:** In a project with such a submodule, a code change passes its required check with no gate run, which is the one wrong answer this script must never give.
   - **Route:** RED

**Should fix:**

2. **Nothing tests that a quick branch still fails on "source without tests"** (`scripts/check-boundaries.sh:562`)
   - **What this is:** `quick_rules` sets `fail=0` at its start and restores an earlier failure with `[ "$was" -eq 0 ] || fail=$was` at its end.
   - **Problem:** This line alone keeps the user's decision that a source change with no test change is refused on a quick branch. Reproduced on a quick branch with one comment line in `src/x.ts` and a `No behaviour change:` message: the real script prints the 3a `FAIL` and exits 1; with line 562 deleted it prints the same `FAIL` and exits 0. No case in `boundaries.test.sh` has an earlier-block failure together with passing quick rules, so the suite stays green.
   - **Fix:** One case in `.claude/tests/boundaries.test.sh`: a quick branch changing only `src/main.ts`, with `No behaviour change:`, must exit non-zero with the 3a line and no quick-rule `FAIL`. Earn it by deleting line 562 through `mutate.sh`.
   - **If we skip it:** A later edit to `quick_rules` can drop the rule silently, and the `FAIL` line would still print while CI goes green.
   - **Route:** RED

3. **The refusal of a name git has to quote has no test** (`scripts/check-boundaries.sh:523`)
   - **What this is:** The line that refuses a path containing a quote, backslash or control character, because no other rule can read it.
   - **Problem:** The GREEN note says no test holds it. Reproduced with `src/a"b.ts` holding `f() // eslint-disable-line no-console`: the real script refuses it by name; with line 523 deleted the run says `ok quick branch: 3 counted line(s)` and exits 0, the suppression unseen because the quoted name matches no file in the per-file diff.
   - **Fix:** One case in `.claude/tests/boundaries.test.sh`, the entry added with `git -c core.protectNTFS=false update-index --add --cacheinfo` so it also works on Windows.
   - **If we skip it:** Removing one line lets a suppression through the quick rules with nothing going red.
   - **Route:** RED

4. **`/quick-fix` does not say that a source change needs a test change** (`.claude/commands/quick-fix.md:13-31`)
   - **What this is:** The command's stop list and its step 4, which offers `No behaviour change: <reason>` as evidence "unless only documents changed".
   - **Problem:** In a set-up project a comment fix in source, committed as the command describes, is refused by block 3a (the run in finding 2). The stop list does not name this case, so the agent reaches step 5 with a failure the command never mentioned and no instruction but "never rename the branch".
   - **Fix:** One bullet in the stop list of `.claude/commands/quick-fix.md`: a change to project source with no test change is refused, a comment fix included. The file is 37 lines, under its limit of 50.
   - **If we skip it:** The first consumer comment fix ends in a stuck run or a pointless test written to get past 3a.
   - **Route:** GATES

5. **Follow-ups on paths a quick branch may not change are parked with no way out** (`.claude/skills/diff-review/SKILL.md:182-186`, `.claude/commands/quick-fix.md:9-10`)
   - **What this is:** Section 5 sends every Nice-to-have to the list and says it is not offered as a story; `/quick-fix` takes "as many items as fit the limits".
   - **Problem:** In this repository most review findings concern files the allow-list refuses. Findings 6 and 7 below are on `scripts/check-boundaries.sh` and `CLAUDE.md`, both refused. Such an item is skipped by `/quick-fix` forever, and `plan.sh after` keeps saying "none needs a story".
   - **Fix:** One sentence in `.claude/commands/quick-fix.md`: when taking from the list, name each item skipped because a limit refuses it and say it needs `/plan-story`. No acceptance criterion or pinned string changes.
   - **If we skip it:** The list only grows with items nothing will ever do or offer.
   - **Route:** GATES

**Nice to have:**

6. **Settings names match case-sensitively** (`scripts/check-boundaries.sh:518-520`)
   - **What this is:** The `case "$name"` that refuses `Makefile`, `justfile`, `package.json` and the like under a source or test path.
   - **Problem:** Reproduced: `app/makefile` on a quick branch passes as source (`ok quick branch: 2 counted line(s)`). GNU make reads `makefile` before `Makefile`, so on Linux it replaces what `make -C app` runs. `classify_stdin` itself matches case-insensitively.
   - **Fix:** Lower-case `$name` with `tr` before that `case` in `scripts/check-boundaries.sh`, and add `app/makefile` to `QK_ADDED` in `.claude/tests/boundaries.test.sh`.
   - **If we skip it:** A nested build file can change on a quick branch unrefused; the pull-request reader still sees it.
   - **Route:** RED

7. **`CLAUDE.md` still describes `proven-tree.sh` as about push runs only** (`CLAUDE.md:134`)
   - **What this is:** The one-line description in "Running things".
   - **Problem:** It reads "may a push run skip a tree a passing PR run proved?", and `check` now also answers on a pull request.
   - **Fix:** Reword that comment in `CLAUDE.md` to "may a run be skipped?". The file is outside the story's Writes, so it is a follow-up line, not this PR.
   - **If we skip it:** A reader is sent to the `gates.yml` header, which is correct, so little is lost.
   - **Route:** GATES

Weighed and not raised: the empty fence as evidence (the contract accepts what `has_pasted_output` accepts, and an empty fence is no weaker than an invented one); the moved suppression functions (byte-identical to `origin/main`, block 3j still their only other caller); other ways past the allow-list or into `proven=true` (renames both ways, letter case of harness paths, shallow checkouts, a `before` forged in a commit message, two `before` fields, force or multi-commit pushes, a checked-out head instead of the merge, symlink and mode changes: none found).

Not checked: a quick branch whose diff cannot be read; a `quick/` branch two stories claim; whether any consumer has a submodule with `ignore = all`; no full suite was re-run.

Verdict: fix 1 first.

**What was done (orchestrator):** every path the fixes name classifies as `harness`, so
each label can be followed. Findings 1, 2 and 3 go back to RED as R-1, R-2 and R-3.
Findings 4 and 5, and the code half of 1, go to the GREEN that follows. Findings 6 and 7
are in `docs/backlog/follow-ups.md`.

### Round 2 (2027-01-01)

Resolved model: `claude-fable-5-2` (Fable 5.2), the `fable` the DIFF-REVIEW row plans. No override.
Reviewed `git diff e250b86..HEAD` at `662c4f4` (10 files) in the context of `git diff origin/main...HEAD` (20 files). All experiments ran in a clone.

What this change does: Since round 1, `docs_only` in `scripts/proven-tree.sh` and `quick_diff` in `scripts/check-boundaries.sh` pass `--ignore-submodules=none`, so a submodule is listed even where its `ignore` setting hides it. `quick_rules` also reads file modes from a third diff (`--raw`) and refuses any path whose old or new mode is 160000. `/quick-fix` gained one stop bullet and one sentence, and four assertions were added across `boundaries` and `proven-tree`.

Load assumed: one developer's machine and one CI run per pull request, four consumer projects, none with a submodule today.

No findings. What was checked:

- **Findings 1 to 5 are resolved.** The flags are at `proven-tree.sh:93` and `check-boundaries.sh:494`, the refusal at line 529. Findings 2 and 3 each have their case, with mutation output in R-2 and R-3. The bullet and the sentence in `quick-fix.md` agree with block 3a, the user's decision and the rest of the file.
- **The `--raw` match cannot miss a submodule or refuse an ordinary file.** It is applied only before the first tab, and both name lists are quoted by the same flags. Reproduced in the suite's fixture: a submodule deleted, added, turned into a file, or moved with `diff.submodule=log` and `diff.ignoreSubmodules=all` set is refused by name, exit 1; an ordinary source and test change there passes.
- **The new assertions can fail and disturb no other case.** On a cut of `boundaries.test.sh` (19 assertions), deleting the `no="a submodule"` line turns only the submodule assertion red, and so does taking the flag out of `quick_diff`.
- **The records match the code:** the three pins, both floors, the Contract amendments and the follow-ups list. R-2 and R-3 quote lines 562 and 523, the numbers when those mutations ran; they are 568 and 529 now.

Weighed and not raised: a submodule whose own path ends `.md` under `docs/backlog/`; the two older `git diff` calls, outside C-1 and C-4, with no submodule in any consumer (3a's gap cannot let a quick branch through, since `quick_rules` refuses the submodule itself); only a moved submodule has a test, the others were run by hand.

Not checked: the quoted-name case on Linux (CI will be its first run there); the full suites were not re-run, and the recorded passes stand.

Verdict: Ship.

### Round 3 (2027-01-01), PR feedback

Resolved model: `fable` planned (REVIEW row), resolved Fable 5.2 (`claude-fable-5-2`). Feedback: CI's `gates` job on ryanczhang7/agentic-dev-harness#278, `reporting: 52 passed, 1 failed`, 1 of 38 suites.

What this feedback is: the `reporting` suite reads every file in `.claude/commands/` and wants each to have a row in its next-action table (`NEXT_TABLE`) and a last paragraph that carries the reporting reference and the row's needle. HARNESS-187 added `quick-fix.md` with neither. The CI failure is correct; no acceptance criterion is in question.

**Must fix:**

1. **`/quick-fix` has no row in the next-action table** (`.claude/tests/reporting.test.sh:65-75`)
   - **What this is:** The table that says, per command, which next-action command its last paragraph must name.
   - **Problem:** The guard reads the command set from the directory, so the new `quick-fix.md` gives `has no row in the next-action table`, and the suite ends at 52 passed, 1 failed, below its floor of 53.
   - **Fix:** In `.claude/tests/reporting.test.sh`, add the row `quick-fix|bash scripts/plan.sh after` directly after the `plan-story` row, and the file to the Contract's Writes. Nothing else in the suite changes; `floors.conf` needs no edit.
   - **If we skip it:** CI's `gates` job stays red.
   - **Route:** RED

2. **`/quick-fix` does not end by naming the next action** (`.claude/commands/quick-fix.md:38-39`)
   - **What this is:** The command's closing instruction on how to report to the user.
   - **Problem:** Its last paragraph is the whole numbered list, so with finding 1's row in place the guard will print that the last paragraph does not name `bash scripts/plan.sh after`.
   - **Fix:** In `.claude/commands/quick-fix.md`, end step 6 at `lines.` and add, after one blank line, as the last paragraph with these line breaks:

         Report as `rules.md`, "Reporting to the user" says: the pull request, that the
         user merges it once CI passes, and last, what to run next from
         `bash scripts/plan.sh after`.

     43 lines then, under 50; none of C-6's eight phrases is touched.
   - **If we skip it:** The suite fails on a different line after finding 1 is fixed.
   - **Route:** GATES

Settled: `plan.sh after` works with no id (run here, exit 0, and it prints the follow-ups block). No count, fixture case or floor changes. No other suite lists commands by name.

Verdict: fix 1 and 2 first.

### Round 4 (2027-01-01)

Resolved model: `fable` planned (DIFF-REVIEW row), resolved Fable 5.2 (`claude-fable-5-2`). Reviewed what was added since the pull request was opened, at `65ba419`.

What this change does: it answers Round 3. The `reporting` suite's next-action table gets the row `quick-fix|bash scripts/plan.sh after`, and `/quick-fix` ends with its own report paragraph naming that command.

- **Round 3, findings 1 and 2: resolved.** The row is directly after `plan-story`; the paragraph is the one Round 3 gave, and the file is 43 lines. `reporting.test.sh` run alone by the reviewer: 53 passed, 0 failed.
- **`quick-fix.md` reads consistently** from start to end: CI runs the gates, the user merges once CI passes. All eight C-6 phrases are still there. No test or script reads the sentence that was removed.
- **The records match the code.** Not a finding: `touches:` did not name `reporting.test.sh` (added with this round).

No findings. Not checked: the other seven suites, which stand as recorded; Linux, where CI runs first.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2027-01-02T02:52:01Z
    commit: c8ea687 (working tree had uncommitted changes)
    tree:   611acaf354de3dfc52977f6822e731b6c03be2e5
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


- 2027-01-01, user decisions before RED, both as planned: CI skips only markdown
  under `docs/backlog/`, not every document; and a `source` change with no test
  change stays refused on a quick branch, a comment fix included.
- 2027-01-01, RED checked by the orchestrator: both attested runs `fresh` (five
  suites exit 1, `--fast` exit 0), neither re-run. From the log: 17 failures, each on
  an assertion of this story and for a missing rule, file or block; no timeout or
  shell error. All four test diffs read. `touches:` gained `sigpipe.test.sh`, as the
  amended Contract has GREEN write it.
- 2027-01-01, GREEN. Built C-1 to C-6 as written; no mechanism in the contract failed
  to hold. In `check-boundaries.sh` the two suppression functions moved with text
  unchanged and no other line was removed; `sigpipe.test.sh` got its three new line
  numbers (688, 724, 961) and nothing else.
  Three choices the contract leaves open. A `quick/` branch that two stories claim does
  not run the quick rules, because a story claims it. A path git has to quote (a quote,
  backslash or control character in the name) is refused. A quick branch whose diff
  cannot be read (no merge base) is refused, where other branches read as empty.
  Checked by hand in a scratch clone, no test holds these: a harness file, a deleted
  test, a settings file, two suppressions, 29 lines and no evidence on one branch are
  all reported in one run; paths with a space, `é`, `ü` and `[id]` are judged by name;
  an empty diff passes with 0 lines; a payload with no space after `"before":` is read,
  and a `before` quoted inside a commit message is not taken for the field.
  Limits by the letter of C-2 and C-3: names are matched case-sensitively, so a nested
  `makefile` passes as source; an opening fence with nothing in it counts as output,
  since `has_pasted_output` says so.
- 2027-01-01, GREEN checked by the orchestrator: both attested runs `fresh`, exit 0
  (`11 harness suite(s) passed.`; `All required gates passed`, 0 ran), neither re-run.
  Whole diff read: every line taken out of `check-boundaries.sh` is there again, and the
  quick rules are called only for an unclaimed `quick/*` branch. README row, VERSION,
  `docs-shipped.conf` and the `gates.yml` header read against C-4 to C-6. For the diff
  review to weigh: `CLAUDE.md` still describes `proven-tree.sh` as about push runs only.
- GATES (2027-01-01): GREEN's full gate run stands, tree 1fb12a52461fd67e430484705f8c784c39ef1286; not run again.
- GATES (2027-01-01), one row of the handoff's fault table, the one with a single
  predicted catch: `--no-renames` taken out of `docs_only` in `proven-tree.sh` (line 92),
  suite `proven-tree`. Predicted 1, got 1: `AC-7: with a source file renamed into
  docs/backlog/ the answer is full`, `269 passed, 1 failed`; restored and verified.
  `mutate.sh --check` is clean and both scripts equal the commit whose 11 suites passed.
  DV-1 and DV-2 passed.
- 2027-01-01, RED return 1 checked by the orchestrator: both attested runs `fresh` (three
  suites exit 1, `--fast` exit 0), neither re-run; the log's only two failures are R-1's.
  Test diff read. Two older `git diff` calls have the same submodule gap and are outside
  this story: `proven-tree.sh` line 193 (a push, `PROVEN_TREE_FULL_ON`) and block 3a's
  `changed=` in `check-boundaries.sh`, which C-1 keeps as it is. The test-developer read
  them, nobody has reproduced them.
- 2027-01-01, GREEN return 1 (feature-developer, Opus 5.6): findings 1, 4 and 5 of diff
  review round 1. `docs_only` and `quick_diff` pass `--ignore-submodules=none`.
  `quick_rules` reads modes from a third diff, `--raw`, matches them only before the
  first tab, and refuses a submodule whatever its category. `quick-fix.md` (39 lines) got
  one bullet and one sentence. Six lines added to `check-boundaries.sh`, so its three pins
  in `sigpipe.test.sh` are now 694, 730 and 967. The two older `git diff` calls are left.
  Results: 8 suites pass (`boundaries` 847, `proven-tree` 271); the full gate run exits 0
  with 0 gates run, since none is configured here.
  Checked by hand in a scratch clone, no test holds these: a submodule added, removed,
  turned into a file or made from one, under `docs/` and `tests/`, and with a space, an
  accent, a tab, a newline or a byte that is not UTF-8 in its name, is refused by name. A
  document named `:160000 160000 x.md` passes. One removed under `tests/` is refused as a
  deleted test, not as a submodule. Limit: `docs_only` reads names, not modes, so a
  submodule at a path like `docs/backlog/x.md` would still be proven as a document.
- 2027-01-01, GREEN return 1 checked by the orchestrator: both attested runs `fresh`, exit 0
  (`8 harness suite(s) passed.`), neither re-run; diff read.
- GATES (2027-01-01), return 1: GREEN's full gate run stands, tree 0bac955489f2638dc8e20f3216303e77ec90da03; not run again.
  DV-1 and DV-2 keep their results: no rule they switch off was changed, one was added.
  `mutate.sh --check` clean.
- Self-test left to CI at GATES → REVIEW (2027-01-01): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- 2027-01-01, RED return 2 checked by the orchestrator: `reporting` run `fresh`, exit 1, 52 passed, 1 failed, the failure R-4 names; not re-run.
- 2027-01-01, GREEN return 2 (feature-developer, Opus 5.6): finding 2 of diff review
  round 3. `quick-fix.md` (43 lines) now ends with its own report paragraph, which names
  `bash scripts/plan.sh after`; step 6 ends at `lines.`. Nothing else changed, VERSION
  stays 202. Results: `reporting` 53 passed, 0 failed, and the other seven suites run with
  it have 0 failures; the full gate run exits 0 with 0 gates run, since none is configured
  here.
- 2027-01-01, GREEN return 2 checked by the orchestrator: both attested runs `fresh`, exit 0 (`8 harness suite(s) passed.`), neither re-run; diff read.
- GATES (2027-01-01), return 2: GREEN's full gate run stands, tree 611acaf354de3dfc52977f6822e731b6c03be2e5; not run again. `mutate.sh --check` clean.
- Self-test left to CI at GATES → REVIEW (2027-01-01): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- selftest-windows (2027-01-02): success on b26264a, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/53238495758, 35m33s, 26 harness suite(s) passed.
- 2027-01-02: PR 278 merged as 68b7da6; `gates` (2m40s) and `boundaries` passed on b26264a too.
