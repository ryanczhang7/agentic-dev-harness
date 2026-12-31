---
id: HARNESS-186
title: The harness's own suites pass in a set-up project
slug: the-harness-s-own-suites-pass-in-a-set-u
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-186-the-harness-s-own-suites-pass-in-a-set-u
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/tests/_lib.sh, .claude/tests/lib.test.sh, .claude/tests/rules-trim.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance, asked for by the user on 2026-12-31 ("Build
HARNESS-186") after the refresh of two set-up projects from release 165 to 200
failed its self-test.

**The defect, measured 2026-12-31 at release 200.** In both projects
(`BOOTSTRAPPED=yes` in `.claude/harness/project.conf`) the shipped suite
`rules-trim` fails, on GitHub CI (Linux) and locally:

    FAIL AC-7, C-7: LEFT_SINCE_CLAUDE_MD is HARNESS-154, and this tree reads template by it
         expected: HARNESS-154 template
         actual:   HARNESS-154 bootstrapped
    rules-trim: 260 passed, 1 failed
    FAIL rules-trim  did 260 units of work, below the floor of 261 in .claude/tests/floors.conf

The assertion is `.claude/tests/rules-trim.test.sh:2598-2599`. It compares
`left_reading "$REPO_ROOT" "$LEFT_SINCE_CLAUDE_MD"` with the literal word
`template`. `left_reading` (`.claude/tests/_lib.sh`) prints `bootstrapped`,
`template` or `adopted`, and a set-up project rightly reads `bootstrapped`.
HARNESS-154's own AC-7 says assertions over a file a refresh leaves stand down on
that reading; this one was written to guard the harness's own tree and was never
run anywhere else. In that CI run every one of the 38 suites ran and this was the
only failing assertion.

**Why the assertion exists, and must keep working here.** `_lib.sh` says it: "the
story file a constant names must never be pruned from this repository: without it
this tree reads adopted and every pin stands down in silence". So the fix cannot
be `left_pin`: that stands down on `adopted`, which is exactly the reading the
assertion is there to catch in this repository.

**Survey of the class, 2026-12-31 at `368c88b`.** `grep -n left_reading
.claude/tests/*.test.sh` gives 35 lines in 13 suites. Every other use of the
real tree's reading goes through `left_pin` or `left_drop`, or branches on the
word and executes the same count either way (`doctor.test.sh:1157`). Line 2599 is
the only one that compares the real tree's reading with a literal word.

**Not measured.** A tree that reads `adopted` (not set up, copied before
HARNESS-154) has never run release 200's suites. Planning ran `rules-trim` alone
on a simulated one (Contract C-6); the other 37 suites on such a tree stay
unmeasured (Out of scope).

**What fails if this breaks:** no gate; `gates.sh --list` shows all of them
unconfigured here. The `lib` and `rules-trim` suites are the evidence, CI runs
them on the pull request through `scripts/selftest.sh`, and the floor in
`floors.conf` fails a run where the pin stops executing. `required_gates` stays
empty. This repository's CI cannot see a set-up tree at all, so AC-6 is owned by
DV-1 and DV-4, not by a suite.

## Acceptance criteria

"The pin" is `left_since_pin` (Contract C-2), the one assertion that replaces
`rules-trim.test.sh:2598-2599`. "The constant's story" is the story a
`LEFT_SINCE_*` constant names.

- **AC-1** — Given a tree whose `project.conf` says `BOOTSTRAPPED=yes`, with or
  without the constant's story file, when the pin runs over it, then exactly one
  assertion executes and it passes.
- **AC-2** — Given a tree that is not bootstrapped and holds no story file of the
  constant's prefix numbered at or above the constant's story (no stories
  directory included), when the pin runs over it, then exactly one assertion
  executes and it passes.
- **AC-3** — Given a tree that is not bootstrapped and holds the constant's story
  file, when the pin runs over it, then exactly one assertion executes and it
  passes.
- **AC-4** — Given a tree that is not bootstrapped, does not hold the constant's
  story file and does hold a later story file of the same prefix, when the pin
  runs over it, then exactly one assertion executes and it fails, and the output
  holds `expected: <id> template` and `actual:   <id> adopted`. The same when the
  constant's value differs from the id the pin was given: one assertion, failed,
  both ids printed.
  *Control:* a pin built by passing the reading through `left_pin` executes one
  assertion on this tree and passes; that is the vacuous fix this criterion
  refuses.
- **AC-5** — Given any of the ten `project.conf` spellings of HARNESS-145's table
  (`lib.test.sh`, rows r1 to r10: yes, no, padded with spaces, CRLF, two lines,
  `YES`, inside a comment, no file), when `left_witness` and `left_reading` are
  asked about the same tree for the same story, then both print the same word,
  and `left_witness` prints nothing else on stdout or stderr and exits 0.
- **AC-6** — Given this repository's tree, a set-up project's tree refreshed to
  this release, and a tree that reads `adopted`, when `rules-trim` runs in each,
  then each prints `rules-trim: 261 passed, 0 failed`.

## Contract

RED may amend any block here, in place, with a reason; GREEN then builds what the
amended block says. The acceptance criteria are not amended this way.

**Writes:** `.claude/tests/_lib.sh`, `.claude/tests/lib.test.sh`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

Who writes what: RED writes `lib.test.sh`, `rules-trim.test.sh`, `floors.conf`
and `floors.test.sh`. GREEN writes `_lib.sh` and `VERSION`, and nothing else. All
six classify as `harness`, so the phase lock will not hold either side to this;
the split is the agreement.

**C-1. `left_witness <root> <story id>`**, new, in `_lib.sh` beside
`left_reading`. It prints what the tree's reading OUGHT to be, from evidence
`left_reading` does not use, and it must not call `left_reading` or share its
`BOOTSTRAPPED` reader (a shared reader drifts with it, and the pin goes blind).

- `<story id>` must be `<prefix>-<digits>`; otherwise it prints nothing, so a pin
  given a malformed id fails.
- `BOOTSTRAPPED` is read by gates.sh's rule, written again here: the first line
  that begins `BOOTSTRAPPED=`, the text after that first `=`, all whitespace
  removed (a CR included); `yes` exactly means bootstrapped. No file means no.
- If bootstrapped: prints `bootstrapped`.
- Else it takes the highest number among the files
  `<root>/docs/backlog/stories/<prefix>-<digits>.md`. A name whose part after the
  prefix is not all digits is skipped. Numbers are decimal: `HARNESS-089` is 89,
  and must not reach `$(( ))` as an octal literal (`10#`).
- That number at or above the id's number: prints `template`. Otherwise, or with
  no such file or no directory: `adopted`.
- One word, no newline, nothing on stderr, exit 0, whatever the tree holds.

Why the highest number and not the file itself: docs are never overwritten by a
refresh, so the story files a tree holds date its copy (`_lib.sh`'s own
argument). A tree that holds HARNESS-186 was copied after HARNESS-154 existed,
whether or not `HARNESS-154.md` is still there. That is the question
`left_reading` cannot ask.

**C-2. `left_since_pin <what> <root> <constant value> <pinned id>`**, new, in
`_lib.sh`. Exactly one assertion on every tree:

    assert_eq "<what>" "<pinned id> $(left_witness <root> <pinned id>)" \
                       "<constant value> $(left_reading <root> <constant value>)"

`<pinned id>` is a literal at the call site, as `HARNESS-154` is in line 2599
today, so a constant that drifts is still caught. The failure text is
`assert_eq`'s own: `expected:` then `actual:`.

**C-3. The call in `rules-trim.test.sh`.** Lines 2598-2599 become one call,
`left_since_pin "<title>" "$REPO_ROOT" "$LEFT_SINCE_CLAUDE_MD" HARNESS-154`. One
assertion replaces one, so the suite still executes 261 and its floor does not
move. The title stops saying "reads template"; RED words it. Nothing else in the
suite changes. `LEFT_SINCE_CLAUDE_MD` stays `HARNESS-154`: this story changes no
CLAUDE.md pin.

**C-4. Tests, in `lib.test.sh`**, after the HARNESS-145 block, on trees the
suite builds (`h145_tree` already builds them; story ids there are HARNESS-900).
A pin that is meant to fail runs in a subshell with its own counters, as
`h145_pin` does, and reports `<executed> <failed>`.

| Tree | witness | reading | pin |
|---|---|---|---|
| `BOOTSTRAPPED=yes`, no stories | bootstrapped | bootstrapped | `1 0` |
| `BOOTSTRAPPED=yes`, HARNESS-900 and HARNESS-950 | bootstrapped | bootstrapped | `1 0` |
| no, HARNESS-900 | template | template | `1 0` |
| no, HARNESS-900 gone, HARNESS-901 there | template | adopted | `1 1` |
| no, only HARNESS-899 | adopted | adopted | `1 0` |
| no, no stories directory | adopted | adopted | `1 0` |
| no, only `CAL-950.md` | adopted | adopted | `1 0` |
| no, only `HARNESS-950-draft.md` and `HARNESS-abc.md` | adopted | adopted | `1 0` |
| no, only `HARNESS-089.md`, asked for HARNESS-090 | adopted | adopted | `1 0` |
| no, only `HARNESS-099.md`, asked for HARNESS-090 | template | adopted | `1 1` |
| no, HARNESS-900; constant HARNESS-901, pinned HARNESS-900 | template | adopted | `1 1` |
| pinned id `HARNESS-` or `HARNESS-9x` | (nothing) | | `1 1` |

Plus AC-5's ten spellings, each asserting the two words are equal and what the
word is, with stdout and stderr read together on the no-file row. Plus AC-4's
texts on the fourth row (`expected: HARNESS-900 template`, `actual:
HARNESS-900 adopted`) and AC-4's control (`left_pin adopted ...` gives `1 0`).

*Amended in RED, 2026-12-31, two additions.* (1) One more tree: not set up,
`HARNESS-200.md` and `HARNESS-1000.md`, asked for HARNESS-900: witness `template`,
reading `adopted`, pin `1 1`. Without it a witness that takes the last file listed,
not the highest number, passes every row. (2) With `left_reading` redefined to
answer `adopted`, the witness of a set-up tree is still `bootstrapped`: C-1's "must
not call `left_reading`" had no row. For the malformed ids the constant is the same
id, so only the missing word can fail the pin. The texts are pinned for the
HARNESS-901 constant too, as AC-4 asks.

**C-5. Floors.** `rules-trim` stays 261 in `floors.conf` and in the COUNTS table
of `floors.test.sh`. `lib` rises from 356 by the number of assertions C-4 adds;
RED measures it and writes the same number in both files in the same commit,
with a history line in `floors.conf` like its neighbours. In RED `lib` sits below
its new floor by what fails, and `rules-trim` executes 260 (the call's function
is not defined, so its one assertion does not run): both expected until GREEN.

**C-6. Baselines, measured at planning** (2026-12-31, `368c88b`, release 200,
Git Bash on Windows; a prototype of C-1 appended to `_lib.sh` and line 2599
replaced, in copies made with `git archive`, and in clones of the two refreshed
projects' branch `harness/refresh-165-to-200`). `bash .claude/tests/rules-trim.test.sh` alone:

    harness copy, unchanged                      witness template      reading template      261 passed, 0 failed
    harness copy, BOOTSTRAPPED=yes               witness bootstrapped  reading bootstrapped  261 passed, 0 failed
    harness copy, every story file removed       witness adopted       reading adopted       261 passed, 0 failed
    harness copy, HARNESS-154.md removed         witness template      reading adopted       260 passed, 1 failed
    clone of the first refreshed project         witness bootstrapped  reading bootstrapped  261 passed, 0 failed
    clone of the second refreshed project        witness bootstrapped  reading bootstrapped  261 passed, 0 failed

The one failure is the pin, `expected: HARNESS-154 template`, `actual:
HARNESS-154 adopted`. The first project holds HARNESS-001 to HARNESS-052 (highest
52, under 154) and the second holds none. The "every story file removed" copy has
today's CLAUDE.md, so it is a simulation of an adopted tree and not a real one.
`lib` alone takes 37 s here and `rules-trim` about 95 s; this story adds
assertions only to `lib`.

**C-7. `VERSION`.** GREEN sets the last line of `.claude/harness/VERSION` to
`201 (2026-12-31)`. It is `200 (2026-12-30)` today.

**C-8. The comment in `_lib.sh`.** GREEN adds to the LEFT block's header what the
witness is, and that a story which adds a `LEFT_SINCE_*` constant can pin it the
same way. "Nothing enforces either" stays true of the two duties above it.

**C-9. Oracle partition.** All six criteria are mechanical: the words, counts and
texts are pinned above, and nothing is to be calibrated. AC-6 has no suite that
can hold it (a suite cannot run `rules-trim` on another tree inside the per-run
budget), so DV-1 and DV-4 own it and RED says so in the handoff.

**C-10. Callers.** No existing signature changes. `left_reading`, `left_pin`,
`left_drop` and both existing constants are untouched; the two functions are new,
and the one caller of `left_since_pin` is C-3's.

**C-11. Test-only dependencies.** None. Bash, awk and coreutils.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-2 is the defect put back and
DV-3 the probe against a real line of the tree. DV-1 and DV-4 are AC-6, which no
suite can hold. **All run in throwaway clones or copies, never in the working
tree, and never inside the two projects' own directories** (clone from them).
Each result goes inside its own entry as a fence or a four-space block.

**DV-1. The full self-test in a real refreshed project.** In a scratch clone of
one refreshed project's branch `harness/refresh-165-to-200`, with this story's
six written files laid over it, `bash scripts/selftest.sh` **must** pass every
suite, the 38 shipped ones included, with `rules-trim: 261 passed, 0 failed` and
`lib` at its new floor. Any `FAIL` line refutes it. At release 200 the same clone
fails with the three lines quoted in Context. RED cannot run it: the two
functions do not exist. It waits in the machine queue like any full run.
**Owner: GATES.**

**Result (GATES, 2026-12-31), as predicted:** a scratch clone of clean_calendar's refresh branch (8e45e2b) with the six files of the GREEN commit laid in, `SELFTEST_JOBS=4 bash scripts/selftest.sh`. No `FAIL` line.

    gates: 1288 passed, 0 failed
    lib: 398 passed, 0 failed
    rules-trim: 261 passed, 0 failed
    assertion floors: all 38 suite(s) met their declared floor (12757 assertions executed, 12746 declared).
    38 harness suite(s) passed.
    exit 0

**DV-2. The defect put back.** With the witness in the pin replaced by the
literal word, which is release 200's assertion, AC-1's and AC-2's rows **must**
fail in `lib` (`1 1` where `1 0` is expected) and AC-3's must not. RED cannot run
it: there is no pin to mutate. **Owner: GATES.**
`bash scripts/mutate.sh .claude/tests/_lib.sh '<the left_witness call inside left_since_pin, replaced by: template>' -- bash .claude/tests/lib.test.sh`
(the expression is written against the line GREEN wrote, and recorded here).

**Result (GATES, 2026-12-31), as predicted:** in a throwaway clone of the GREEN commit, with the expression `s/\$(left_witness "\$2" "\$4")/template/`. Seven pin rows red, AC-1 (2) and AC-2 (5), none of AC-3; file restored.

    FAIL HARNESS-186 AC-1: set up, no story file: the pin's assertions, executed and failed
         expected: 1 0
         actual:   1 1
    FAIL HARNESS-186 AC-2: not set up, no stories directory: the pin's assertions, executed and failed
         expected: 1 0
         actual:   1 1
    lib: 391 passed, 7 failed
    === mutate: command exited 1; restored (verified byte-for-byte ...) ===

**DV-3. A real line of the tree.** With the real constant pointed at a story this
repository does not hold, so that this tree reads `adopted` and every CLAUDE.md
pin stands down, `rules-trim` **must** go red on the pin and on nothing else:
`260 passed, 1 failed`, `expected: HARNESS-154 template`, `actual:   HARNESS-999
adopted`. A pin made through `left_pin` would pass here. It needs GREEN's
functions. **Owner: GATES.**
`bash scripts/mutate.sh .claude/tests/_lib.sh 's/^LEFT_SINCE_CLAUDE_MD="HARNESS-154"/LEFT_SINCE_CLAUDE_MD="HARNESS-999"/' -- bash .claude/tests/rules-trim.test.sh`

**Result (GATES, 2026-12-31), as predicted:** same clone, the command above. The pin and nothing else; file restored, `mutate.sh --check` clean.

    FAIL AC-7, C-7: LEFT_SINCE_CLAUDE_MD is HARNESS-154, and this tree reads by it what its project.conf and story files say it should
         expected: HARNESS-154 template
         actual:   HARNESS-999 adopted
    rules-trim: 260 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte ...) ===

**DV-4. An adopted tree.** In a copy of the story's tree with every file under
`docs/backlog/stories/` removed, `bash .claude/tests/rules-trim.test.sh` **must**
print `rules-trim: 261 passed, 0 failed`. RED cannot run it for the same reason
as DV-1. One suite, not a full run: the other 37 on such a tree are out of scope.
**Owner: GATES.**

**Result (GATES, 2026-12-31), as predicted:** a second clone of the GREEN commit, no story file left in it.

    rules-trim: 261 passed, 0 failed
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

Planned by `bash scripts/plan.sh write HARNESS-186` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-31): `lead-po` on `fable`, as planned; resolved Fable 5.2 (`claude-fable-5-2`), as its report says. The orchestrator read the Contract and the deferred verifications; no question it returned blocks the build.
- RED (2026-12-31): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`), as its report says. The orchestrator read the test diff and checked both attested runs: `fresh`, not run again; the 41 failures in the log name the two missing functions.
- GREEN (2026-12-31): `feature-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`), as its report says. The orchestrator read the diff (the witness shares no reader with `left_reading`) and checked both attested runs: `fresh`, exit 0, not run again.
- DIFF-REVIEW round 1 (2026-12-31): `lead-po` on `fable`, as planned; resolved Fable 5.2 (`claude-fable-5-2`), as its report says. `Verdict: Ship.`; one Should-fix and one Nice-to-have, both declined with a reason.
  Verdict at the close (2026-12-31): the review's `Ship` holds; all three CI checks passed first time and the merge turned up nothing.

## Out of scope

- **A guard for the class** (a shipped suite asserting over `$REPO_ROOT` what is
  only true of the template). Considered and left out. No scan of the suites'
  text decides it: the one offender is an `assert_eq` on one line and its
  `left_reading` on the next, and a legitimate use (`doctor.test.sh:1157`)
  branches on the same word. What does decide it is running the suites in a
  set-up copy, which is a full self-test, minutes per run, and a workflow and
  `ci-local.sh` change besides. That is a story of its own. Here DV-1 does it
  once by hand.
- **The other 37 suites on an adopted tree.** Never measured; no such project is
  at hand. DV-4 measures `rules-trim` only.
- **The harness's own `project.conf` saying `BOOTSTRAPPED=yes`.** The witness
  reads `bootstrapped` there too, so the pin passes. Nothing else tells this
  repository from a set-up copy of it.
- **The whole stories directory pruned here.** Both then say `adopted`. The pin
  catches the constant's story going missing while later ones remain.
- **A project that is not set up, numbers its own stories `HARNESS-<n>` past the
  constant's, and lacks the constant's story.** It gets AC-4's failure. Accepted:
  such a tree cannot be told from this repository with the file pruned.
- **Pinning the other `LEFT_SINCE_*` constants** (`ci-local`, `doctor`,
  `dispatch`, `settings`, `gates`) with `left_since_pin`. They have no such
  assertion today and none fails in a set-up project.
- **`scripts/refresh-harness.sh`.** Not changed.
- **GitHub issue 276** (the restore command after a killed `paths.conf`
  mutation; an empty `.claude/hooks/lib.sh`). Neither is touched.
- **The two refreshed projects.** Their refresh branches are not written by this
  story; they pick the fix up from release 201.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

One suite, `.claude/tests/lib.test.sh`, on trees it builds with `h145_tree`: the
functions are shell functions in `_lib.sh`, so that is the cheapest level. 42
assertions, plus one call in `rules-trim.test.sh`.

| Criterion | Assertions in `lib` | What they pin |
|---|---|---|
| AC-1 | 4 | two set-up trees: witness, exit status and reading; the pin's `1 0` |
| AC-2 | 10 | five trees holding no story numbered at or above the constant's, the same two each |
| AC-3 | 2 | the tree with the constant's story, the same two |
| AC-4 | 11 | three trees where the story is gone and a later one is there (6); the constant differs from the pinned id (2); the failing pin's whole output on both kinds (2); the control, a pin made with `left_pin` (1) |
| AC-5 | 10 | the ten spellings: both words in one assertion, with the witness's exit status and its stderr |
| C-1 | 5 | malformed ids `HARNESS-` and `HARNESS-9x` (4); the witness does not go through `left_reading` (1) |
| AC-6 | none | declined, see the handoff. `rules-trim`'s one call is the template half only |

`h186_words` and `h186_pin` first ask whether the function exists and answer with a
sentence if not, so no row can pass by comparing two empty strings.

## Handoff: RED -> GREEN

**1. Commands.** One after the other:

    bash scripts/attest.sh -- bash scripts/selftest.sh lib rules-trim floors
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

**2. The runs,** both on tree `1eb6a34aa6abcc0cc40e28840d00a6014e9aa603`, Windows,
local. Logs are under `.claude/state/attest-logs/`.

| Run | `exit:` | `last:` | Log |
|---|---|---|---|
| the three suites | 1 (142 s) | `2 of 3 harness suite(s) FAILED.` | `20261231T194610Z.163909.log` |
| `gates.sh --fast` | 0 (1 s) | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20261231T194833Z.170591.log` |

`gates.sh --fast` ran nothing: every gate here is unconfigured. It is no evidence.

| Suite | Now | GREEN must reach |
|---|---|---|
| lib | 357 passed, 41 failed | 398, 0 |
| rules-trim | 260 passed, 0 failed, below its floor | 261, 0 |
| floors | 9 passed, 0 failed | 9, 0 |

**3. The failures,** from the first log. All 41 in `lib` are of these two kinds, and
each says which function is missing:

    FAIL HARNESS-186 AC-1: set up, no story file: the witness, its exit status, and the reading
         expected: bootstrapped exit 0 | bootstrapped
         actual:   left_witness is not defined in _lib.sh
    FAIL HARNESS-186 AC-1: set up, no story file: the pin's assertions, executed and failed
         expected: 1 0
         actual:   left_since_pin is not defined in _lib.sh
    FAIL HARNESS-186 AC-4: HARNESS-900 gone and HARNESS-901 there: the pin prints its title, then template against adopted
         expected: FAIL the title
         expected: HARNESS-900 template
         actual:   HARNESS-900 adopted
         actual:   left_since_pin is not defined in _lib.sh
    FAIL HARNESS-186 AC-5: no project.conf: the witness prints template and nothing else, exits 0, and the reading is the same word
         expected: template exit 0 | template
         actual:   left_witness is not defined in _lib.sh
    lib: 357 passed, 41 failed
    FAIL lib  did 357 units of work, below the floor of 398 in .claude/tests/floors.conf
    rules-trim: 260 passed, 0 failed
    FAIL rules-trim  did 260 units of work, below the floor of 261 in .claude/tests/floors.conf
    /d/agentic-dev-harness/.claude/tests/rules-trim.test.sh: line 2598: left_since_pin: command not found

In `rules-trim` the call names a function that does not exist, so its assertion does
not run and nothing is printed as FAIL; the floor is what goes red, as C-5 says.

**4. What the tests pin.** `_lib.sh` must define, as shell functions:

- `left_witness <root> <story id>`: C-1. The word with no newline, nothing else on
  stdout or stderr, exit 0. For a malformed id, nothing on either.
- `left_since_pin <what> <root> <constant value> <pinned id>`: C-2, in that argument
  order. A failing pin prints exactly `FAIL <what>`, `expected: <pinned id>
  <witness>`, `actual:   <constant value> <reading>` (indent ignored).

Not constrained: helper names, how `BOOTSTRAPPED` is read (awk, sed or `read`), how
the numbers are compared, and the exit status for a malformed id. C-1's ban on
sharing the reader is tested only as "does not call `left_reading`"; a third function
that both call would pass the tests and still break C-1.

**5. Passed on arrival: one,** AC-4's control (`left_pin` on the tree whose story is
gone gives `1 0`). It uses only functions HARNESS-145 built and is right to pass: it
shows the fix this criterion refuses. With `adopted` taken out of `left_pin`'s
stand-down, in the scratch copy, it fails.

**6. Expected values, measured** on a scratch copy of `0ad3f85` with these four
files and a prototype of C-1 and C-2: `lib: 398 passed, 0 failed`, `rules-trim: 261
passed, 0 failed`. GREEN confirms them against its own functions. Each fault below was
put into that prototype and `lib`'s HARNESS-145 and HARNESS-186 blocks were run (66
assertions, 0 failing without a fault):

| Fault | Failed | Which |
|---|---|---|
| the witness in the pin replaced by `template` (DV-2) | 7 | the pin rows of AC-1 (2) and AC-2 (5); none of AC-3 |
| the pin made with `left_pin` | 8 | AC-4's pin rows and texts (6), malformed-id pins (2) |
| the pin compares words without the ids | 2 | the two texts |
| no `10#` | 3 | the HARNESS-089 rows (2) and the HARNESS-099 witness |
| the last file listed instead of the highest | 2 | the HARNESS-1000 rows |
| `BOOTSTRAPPED` taken from `left_reading` | 1 | the independence row |
| a malformed id answers `adopted` | 3 | the malformed-id rows |
| `left_pin` judges `adopted` | 2 | AC-4's control, and HARNESS-145's own row |

So DV-2 on the whole suite should read `lib: 391 passed, 7 failed`.

**7. Declined.** AC-6 has no suite: DV-1 and DV-4 own it, at GATES. The 261 above is
this repository's tree with a prototype, not evidence for a set-up or an adopted
tree. DV-1 to DV-4 were not run; the first row of the table is a rehearsal of DV-2.

**8. Files touched:** `.claude/tests/lib.test.sh`, `.claude/tests/rules-trim.test.sh`
(the one call and its title), `.claude/tests/floors.conf` (`lib` 356 -> 398 and a
history line), `.claude/tests/floors.test.sh` (the same number, three places), and
this story. Still GREEN's: `_lib.sh` (C-1, C-2, C-8) and `VERSION` (C-7).

**9. Contract amended:** C-4, two additions, marked there. No criterion touched.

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

**Diff review, round 1** (2026-12-31, `git diff origin/main...HEAD` at `b805b99`)

What this change does: The one assertion in `rules-trim` that compared this tree's reading with the literal word `template` is now `left_since_pin`. It compares `left_reading` (by the constant) with a new second reader, `left_witness` (by the id written at the call), so it passes in a set-up project and in an adopted copy, and still fails when the constant's story file is gone while a later one remains. `lib` gains 42 assertions for the two new functions, its floor goes from 356 to 398, and `VERSION` goes to 201.

What I checked: I read the diff and `left_reading`, `left_pin`, `left_drop`, `assert_eq`, `h145_tree`, line 103-105 of `scripts/gates.sh`, and the shell options every suite sets. Then, in a clone of `b805b99`, I ran the two readers side by side over about 60 trees and settings.

- **`project.conf` spellings:** no trailing newline, tab and CRLF padding, `yes # comment`, `"yes"`, a BOM, an empty file, an empty value followed by `yes`, a backslash before the line, a NUL, a no-break space, CR-only endings, a directory in place of the file, and a missing root.
- **Roots and ids:** spaces and `[ ] *` in the root, a trailing slash, a relative root, a multi-hyphen prefix, a prefix that is the start of another, and a directory named `HARNESS-200.md`.
- **Shell settings:** `nullglob`, `nocaseglob`, `dotglob`, `extglob`, `set -e`, `IFS` set to `-` and to `/`, and a Turkish locale.

The two readers gave the same word in every one of those, except where the tree was built to hold a later story without the constant's own, which is the failure the pin exists for. Three settings make the pin fail loudly rather than go blind:

- `failglob`, on a tree with no matching story file: the witness prints the shell's `no match` error and no word.
- `set -f`: the witness says `adopted` of this tree.
- `nocasematch`: a `bootstrapped=yes` line would be read by the witness and not by `left_reading`.

No suite sets any of the three where the pin runs. `spawns.test.sh` sets `nocasematch` and restores it.

**Should fix:**

1. **The first id check in `left_witness` has no test that fails when it is removed** (`.claude/tests/_lib.sh:693`)
   - **What this is:** The line `case "$2" in ?*-*) ;; *) return 0 ;; esac`, which makes the witness print nothing for an id with no prefix, as Contract C-1 says.
   - **Problem:** The two malformed ids the tests use, `HARNESS-` and `HARNESS-9x`, are both stopped by the next line. With line 693 deleted through `scripts/mutate.sh`, `bash .claude/tests/lib.test.sh` printed `lib: 398 passed, 0 failed`. With the line gone, the id `900` gives the witness `adopted`, and a pin given `900 900` on this tree passes as `900 adopted` on both sides. With the line, the same pin fails with `expected: 900 ` and `actual:   900 adopted`.
   - **Fix:** Add `900` (digits, no prefix) to the malformed-id loop in `.claude/tests/lib.test.sh`, on a tree that is not set up. That is two assertions, so `lib` goes from 398 to 400 in `.claude/tests/floors.conf` and in the three places of `.claude/tests/floors.test.sh`. Earn it with the mutation above.
   - **If we skip it:** Someone tidying the two `case` lines into one can drop the prefix check with the suite still green. A later `left_since_pin` call written with a bare number would then pass without checking anything.
   - **Route:** RED
   - **Declined by the orchestrator (2026-12-31):** the code is right today and the one call passes the literal `HARNESS-154`; harm needs a later edit that drops the line and a later call with a bare number. It goes with the next story that touches `left_witness`.

**Nice to have:**

2. **The pin no longer catches a constant and a call that both name an id above every story here** (`.claude/tests/_lib.sh:652-657`, `:711-715`)
   - **What this is:** The header comment and the `left_since_pin` comment, which say what the pin catches.
   - **Problem:** With the constant and the call both at `HARNESS-910`, both readers say `adopted` of this repository and the pin passes, while every CLAUDE.md pin stands down. Release 200's assertion failed there (`HARNESS-910 template` against `HARNESS-910 adopted`). It takes the same wrong id written in two places. No reader can tell that tree from a consumer's copy taken before the story existed, so there is no code fix. DV-3's case, where only the constant moves, is caught.
   - **Fix:** One sentence in the `left_since_pin` comment in `.claude/tests/_lib.sh`: an id above every story file in the tree reads `adopted` on both sides and passes. It belongs beside the two limits already listed under Out of scope.
   - **If we skip it:** The limit stays real and unrecorded; the comment reads as if any wrong constant is caught.
   - **Route:** GATES
   - **Declined by the orchestrator (2026-12-31):** a comment only, and this entry records the limit. It goes with finding 1.

Not checked: bash 3.2 and bash 4 (only bash 5.3.15 on this Windows host was run; the nested quoting in `"${_f##*/"$_pre"-}"` is the line to watch on an old bash); the full self-test in a consuming project (DV-1, running elsewhere); the other 37 suites on an adopted tree (out of scope).

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-31T19:59:33Z
    commit: 200c333 (working tree had uncommitted changes)
    tree:   3f9aa065718d7ef54f22bda551462b1c496e5749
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

- PLANNED, 2026-12-31: planned by a `lead-po` dispatch on the PLANNED row,
  `fable` (resolved Fable 5.2, `claude-fable-5-2`). The mechanism in C-1 was
  chosen by running it: the six rows of C-6.
- The floor is why the fix is one assertion for one. A consumer cannot lower
  `floors.conf`, so a pin that did not execute on a set-up tree would fail there
  by count.

- GREEN, 2026-12-31: built by a `feature-developer` dispatch, resolved Opus 5.6
  (`claude-opus-5-6`). `_lib.sh` holds C-1, C-2 and C-8, `VERSION` is 201. The
  handoff's expected values are confirmed against these functions, on tree
  `c17ce9ecd03bf308fabda552957669d496fe13f2`, exit 0 in 303 s, log
  `20261231T195425Z.4535.log`:

      lib: 398 passed, 0 failed
      floors: 9 passed, 0 failed
      rules-trim: 261 passed, 0 failed

  AC-4's control (`left_pin` on the tree whose story is gone) measures `1 0`, as
  RED recorded. RED's fault table was not rerun; DV-1 to DV-4 are GATES'.
  `gates.sh` exited 0 with every gate unconfigured: no evidence about the code.
- GREEN decisions. A malformed id prints nothing and exits 0. The witness stops at
  the first numbered story file at or above the id instead of computing the
  highest: "the highest is at or above" and "any is" are the same statement. It
  reads `project.conf` with bash's `read`, so it starts no process and shares no
  code with `left_reading`'s awk. A directory named like a story file does not
  count, as in `left_reading`.
- GATES (2026-12-31): GREEN's full gate run stands, tree 3f9aa065718d7ef54f22bda551462b1c496e5749; not run again.
- Self-test left to CI at GATES → REVIEW (2026-12-31): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- selftest-windows (2026-12-31): success on 0b61c81, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/53038027216/job/164230344810, 26m23s, 38 harness suite(s) passed.
- PR 277 merged 2026-12-31.
