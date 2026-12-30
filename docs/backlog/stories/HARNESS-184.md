---
id: HARNESS-184
title: check-sigpipe.sh and check-grep-count.sh must not pass over 0 files when paths.conf is damaged
slug: check-sigpipe-sh-and-check-grep-count-sh
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-184-check-sigpipe-sh-and-check-grep-count-sh
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/check-sigpipe.sh, scripts/check-grep-count.sh, .claude/harness/VERSION, .claude/tests/sigpipe.test.sh, .claude/tests/grep-count.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh] # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance. It closes HARNESS-183's follow-up F-1, asked for
by the user on 2026-12-29: "check-sigpipe.sh and check-grep-count.sh must not
pass over 0 files when paths.conf is damaged". Third of its line, after
HARNESS-182 (the phase guard, doctor) and HARNESS-183 (the two CI skip scripts).

Both guards ask `scripts/classify.sh --list harness` which files to read. That
answer comes from `.claude/harness/paths.conf`. With its rules gone the list is
empty or short, the guards read less or nothing, find nothing, and pass.

**Reproduced 2026-12-29 at `3e89f66`, release 198**, Git Bash on Windows, in a
small repository holding both guards, `classify.sh`, `lib.sh` and one script,
`scripts/probes/bad.sh`, with one real finding for each guard. No argument given;
both guards answered alike:

| `paths.conf` | Files scanned | Finding | Exit |
|---|---|---|---|
| as shipped; with CRLF; docs rule above the `test` rules | 5 | reported | 1 |
| zero bytes; cut before the first `harness` rule; UTF-16; missing | **0** | **missed** | **0** |
| cut after the first `harness` rule | **1** | **missed** | **0** |
| not cut, `harness` rules removed (so still "whole") | **0** | **missed** | **0** |
| cut inside the last rule; `test` rules removed | 5 | reported | 1 |

In a clone of this repository the cut after the first `harness` rule gives
`scanned 45 shell file(s)` of 70, exit 0. That is a clean answer over a partial
scan, and nothing in the output says so.

**Who is exposed.** fantasy-world-builder and manga-translator run both guards as
steps of their own in `boundaries.yml`, and there the step passes. In this
repository CI reaches them through the self-test, which since release 198 runs in
full on such a file and fails in other suites. A person running one by hand, as
`CLAUDE.md` lists them, is told the tree is clean.

**What fails if this breaks:** no gate; all of them are unconfigured here. The
suites `sigpipe` and `grep-count` are the evidence, and CI runs both on the pull
request. `required_gates` stays empty.

## Acceptance criteria

Terms. **Whole** and **damaged** as in HARNESS-182: whole holds at least one
rule of category `test` and the rule `docs | **/*.md`; anything else is damaged,
a missing file included. **Each guard** is `scripts/check-sigpipe.sh` and
`scripts/check-grep-count.sh`, and `<guard>` is `check-sigpipe` or
`check-grep-count`. **The tree** is a repository with a script under `scripts/`
that each guard reports when `paths.conf` is whole.

- **AC-1 (a damaged file is refused, not scanned)** — Given the tree and a
  damaged `paths.conf`, when each guard runs with no argument, then it exits 2,
  stdout is empty and stderr is the one line
  ``<guard>: cannot judge: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md` ``.
  Damaged is each of: missing; zero bytes; cut before the first `harness` rule;
  cut after the first `harness` rule; as UTF-16; without its `test` rules; cut
  inside its last rule (`docs | **/*.m`). The zero-byte file is refused the same
  way when the script's folder is given as an argument.
  *Today:* exit 0 and no finding for the first five and for the argument case;
  exit 1 with the finding for the last two.
- **AC-2 (a scan of nothing is refused)** — Given the tree and a whole
  `paths.conf` without any `harness` rule, when each guard runs with no argument,
  then it exits 2, stdout is empty and stderr is the one line
  ``<guard>: cannot judge: no harness shell file found, not even this script: look at the `harness` rules in .claude/harness/paths.conf, and at whether git can list this tree``.
  *Today:* `scanned 0 shell file(s)`, exit 0.
- **AC-3 (control: everything else answers as before)** — Given a whole
  `paths.conf`, when each guard runs, then stderr is empty and: with no argument,
  it prints its finding line and its census line and exits 1, for the shipped
  file, the shipped file with CRLF line endings, and `docs | **/*.md` standing
  above the `test` rules; and with an argument that names a folder holding no
  harness shell file, it prints its census line with 0 files and exits 0.

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says. Line numbers are as of `3e89f66`.

**Writes:** `scripts/check-sigpipe.sh`, `scripts/check-grep-count.sh`, `.claude/harness/VERSION`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/grep-count.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`

Not written: `.claude/hooks/lib.sh`, `scripts/classify.sh`, `scripts/selftest.sh`,
any workflow, `README.md`, `CLAUDE.md`. No live hook file is touched, so the
order of the edits does not matter.

**C-1. Who writes what.** RED (test-developer): the four files under
`.claude/tests/`. GREEN (feature-developer): the other three.

**C-2. The two checks (GREEN).** In each guard, around the loop that fills
`FILES` (`check-sigpipe.sh` 361-365, `check-grep-count.sh` 318-322), the same
text with the guard's own name:

    cannot() { printf 'check-sigpipe: cannot judge: %s\n' "$1" >&2; exit 2; }
    rules_whole "$HARNESS_DIR/paths.conf" \
      || cannot '.claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`'
    FILES=()
    ... the loop, unchanged ...
    [ "$#" -gt 0 ] || [ "${#FILES[@]}" -gt 0 ] \
      || cannot 'no harness shell file found, not even this script: look at the `harness` rules in .claude/harness/paths.conf, and at whether git can list this tree'

`rules_whole` and `HARNESS_DIR` come from `lib.sh`, which both guards load. The
lines `rules_whole ...` and `[ "$#" ...` begin a line, as DV-1's `sed` needs.

**C-3. Why both checks.** Each catches what the other cannot (Context's table):

- *Whole, only:* misses the file whose `harness` rules are gone but whose `test`
  and docs rules stand. It scans 0 files and passes.
- *0 files, only:* misses the partial scan, 45 of 70, which is just as silent.
- *A 0 that is right* exists only with an argument: a folder with no harness
  shell file. With none, the guard is itself a harness shell file, so 0 is
  always wrong. Hence the `$#` half. All five projects here have whole files by
  the function itself.
- *Is `rules_whole` enough against a cut, though it does not ask for a `harness`
  rule?* Yes: in all six real files the `harness` rules stand above both rules it
  asks for (HARNESS-183 C-4: 0 accepted cuts lost one).
- *Also refused now:* a tree git cannot list. Measured with `.git` moved away:
  `scanned 0`, exit 0 today; exit 2 with the prototype.
- *Not caught:* some `harness` rules lost from the middle of a whole file.
  Measured without `harness | scripts/**`: 1 file of 5 scanned, exit 0.
- *Two damaged kinds are judged correctly today* (`test` rules removed, cut in the
  last rule) and are refused after this. One definition of damaged for every
  reader is worth more than those two answers.

**C-4. Why in each guard and not in `harness_shell_files`.** That function runs
inside `<<< "$(...)"`, where its exit status is lost and an `exit` ends only the
subshell, so each guard would need a line to read the status anyway. `lib.sh`
is also a live hook file that every suite reads. The check itself is not copied:
`rules_whole` stays one function.

**C-5. Exit status and output.** Today 0 is clean and 1 is a finding; "could not
judge" does not exist. It becomes 2, as in `doctor.sh`'s `cannot`, on stderr,
with no census line, so a refusal cannot be read as a count. Add to each header
a short paragraph: `EXIT STATUS. 0 no finding, 1 a finding, 2 could not judge
(HARNESS-184)`, with the reason for the second check.

| Caller | Reads | Effect |
|---|---|---|
| `selftest.sh --ci`, 407-408 | zero or not | none; 2 fails the step like 1 |
| `boundaries.yml` in fantasy-world-builder and manga-translator | zero or not | the step fails, with the reason |
| suites `sigpipe` and `grep-count`, on the real tree | the status and census | fail on a damaged file, C-6 |
| `selftest.test.sh` | stubs of both guards | none |

`gates.yml`, `ci-local.sh`, `refresh-harness.sh` and `doctor.sh` do not run the
guards. No signature changes.

**C-6. The tests (RED).**

- *The tree:* a small repository with only the guard, `classify.sh`, `lib.sh`,
  `paths.conf` and the script with the finding. `make_project_fixture` copies all
  of `scripts/`, and a scan of that with no argument is slow. The offending
  script is generated, as the suites do today, never committed here.
- *Build each `paths.conf` from the shipped one by content, never by line
  number,* starting from a copy with the docs rule moved last: the suites ship to
  projects in the older layout. Some of those also have `test` rules below their
  `manifest` rules, which broke HARNESS-183's R-1. "Cut after the first `harness`
  rule" ends after `harness | .claude/**`, first in all six files.
- *Check each premise* (which of the `harness`, `test` and docs rules each file
  holds). Each condition decides alone in a named case:

| Condition | The case where only it decides |
|---|---|
| a `test` rule | "without its `test` rules": every `harness` rule and the docs rule stand |
| the docs rule | "cut inside its last rule": every `harness` and `test` rule stands |
| `rules_whole`, not the count | "cut after the first `harness` rule", and zero bytes with an argument |
| the count, not `rules_whole` | AC-2 |
| `$#` | AC-3's folder with no harness shell file |

- Compare stdout and stderr whole and apart. Both suites' `run_guard` merges
  them, so the new cases need their own runner.
- *One needle in each suite's existing failure detail:* `sigpipe.test.sh` 544 and
  `grep-count.test.sh` 288 drop every line that starts `<guard>: `, which would
  hide the refusal from the CI log. Make it `<guard>: scanned `. It only changes
  what a failure prints. No other existing assertion changes.
- Both guards scan these suites and their own source. Keep the new text clean of
  both shapes outside quoted heredocs.
- Never touch the live `paths.conf`, guards or `lib.sh`.

**C-7. Pins.** No suite pins a line number of either guard; `sigpipe`'s C-5 list
names other files. Its case at 957-976 writes a damaged `paths.conf` but runs
only `classify.sh`. The two suites' `classify.sh` stubs keep the whole file and
pass an argument, so they are not affected.

**C-8. Oracle partition.** All three criteria are mechanical. The two messages
and the exit status are settled by the criteria and C-2. Invent nothing.

**C-9. What passes on arrival.** All of AC-3. RED says so and names DV-1 and
DV-3 as what earns it.

**C-10. Floors and VERSION.** `sigpipe` 91 and `grep-count` 38 rise by what RED
adds, in `floors.conf` (with a paragraph in HARNESS-183's form) and in
`floors.test.sh`. Both sit below their floor until GREEN. `VERSION` goes from
`198 (2026-12-29)` to `199 (<date of GREEN>)` in GREEN.

**C-11. What to run.** RED: `sigpipe`, `grep-count` and `floors` through
`scripts/attest.sh`, one at a time, then `bash scripts/gates.sh --fast`. GREEN:
those three, then the full `bash scripts/gates.sh`. Left to CI, from
`selftest-needed.sh --suites` on these seven paths: `doctor`, `lib`,
`phase-guard`, `refresh`, `selftest`, `shipped-docs`, `worktree`, which match by
mention or by a glob; `--where` answered `ci`.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the defect put back, once
per guard because each has its own lines; DV-2 is the probe against a real line of
the tree; DV-3 earns what passes on arrival. **All run in a throwaway clone,
never in the working tree.** Each result goes inside its own entry as a fence or
a four-space block.

**DV-1. The defect put back.** With `rules_whole` replaced by `true` and the `$#`
half removed, in (a) `check-sigpipe.sh` and (b) `check-grep-count.sh`: every AC-1
assertion on the message **must** fail, and AC-3's folder with no harness shell
file **must** fail (it is refused). AC-2 and AC-3's three whole files **must**
still pass. RED cannot run it: the lines do not exist yet. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-sigpipe.sh 's/^rules_whole "\$HARNESS_DIR/true "$HARNESS_DIR/; s/^\[ "\$#" -gt 0 \] || //' -- bash scripts/selftest.sh sigpipe`
`bash scripts/mutate.sh scripts/check-grep-count.sh 's/^rules_whole "\$HARNESS_DIR/true "$HARNESS_DIR/; s/^\[ "\$#" -gt 0 \] || //' -- bash scripts/selftest.sh grep-count`

**DV-2. A real line of the tree.** With the real `paths.conf` cut from its
`harness | scripts/**` line on, the shipped `check-grep-count.sh` **must** exit 2
with AC-1's message. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/paths.conf '/^harness | scripts\/\*\*$/,$d' -- bash scripts/check-grep-count.sh`
Run at planning: release 198 on a file cut at that place answers `scanned 45
shell file(s), 0 finding(s)`, exit 0. The prototype of `check-sigpipe.sh` answers
the message, exit 2.

**DV-3. The controls earned.** With `lib.sh`'s `rules_whole` answering no to
everything, every AC-3 assertion on output or status **must** fail, in both
suites. RED cannot run it: no guard asks yet. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/lib.sh 's/^rules_whole() {$/rules_whole() { return 1/' -- bash scripts/selftest.sh sigpipe grep-count`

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

Planned by `bash scripts/plan.sh write HARNESS-184` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-29): `lead-po` on `opus`, a departure from the plan (`fable`): the user asked for it for this story, "use opus 5.6". Resolved Opus 5.6 (`claude-opus-5-6`), as this dispatch itself reports. What it changes: the contract comes from the same model that writes and tests the code, so a wrong call in C-2 or C-3 is less likely to be caught by a different reader.
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion, C-2, C-3 or C-4 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way.
- DIFF-REVIEW, REVIEW and ADJUDICATE are to run on `opus` too, by the same request, which names this story, against the table's `fable`. Not run yet; each dispatch records what it resolved to.
- Oracle partition, for the RED brief: all three criteria mechanical (Contract C-8).

## Out of scope

- **HARNESS-183's F-2:** `classify.sh` itself, `check-boundaries.sh`, `gates.sh`
  and `plan.sh` on a damaged file.
- **HARNESS-183's F-3 and F-4:** the stale comment and the load check in
  `phase-guard.sh`.
- **A different definition of "damaged"**, and `harness` rules lost from the middle
  of a whole file (C-3).
- **What the guards look for**, and the `--ci` skip path.
- **Workflows**, here or in the projects.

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

**Planning record (2026-12-29).** `main` at `3e89f66`, clean, no active story;
`HARNESS-184` was free. Type `fix`: AC-1 and AC-2 reproduce the bug. One cycle,
not split: two checks, the same in two scripts, and their two suites.

**What was measured, and how.** Throwaway clones outside the repository, one with
C-2 built as a prototype. Git Bash on Windows, with other runs beside it.

- *Today and on the prototype, both guards:* twelve kinds of `paths.conf`, each
  with no argument and with `scripts/probes`, in the small repository of Context;
  a folder with no shell file; `.git` moved away. The prototype gives AC-1, AC-2
  and AC-3's answers.
- *In a clone of this repository, today:* whole (70 files), zero bytes, cut before
  the first `harness` rule (0) and after it (45), both guards. The other kinds
  were tried only in the small repository.
- *DV-1's and DV-3's expressions* change the lines they should, and with each the
  guard refuses a folder with no shell file, tried by hand (DV-3's on
  `check-grep-count.sh` only). DV-2 was run on the prototype of
  `check-sigpipe.sh`. The suites were not run under a mutation.
- *The projects:* all five `paths.conf` files are whole, and in the four that
  carry the guards the guard's own path is `harness`, so neither check stops them.
- *Suites on the prototype:* `grep-count` 38 passed, 0 failed, 3 min 2 s.
  `sigpipe` 91 passed, 0 failed, 5m30.618s.

*Not measured.* bash 3.2, macOS, Linux; a real CI run; the full self-test.

**Decided in planning, open to the user.** The second check (AC-2) goes a little
past "a damaged file": it also refuses a tree git cannot list. It is one
condition per guard, and without it a whole file with no `harness` rules still
passes over 0 files. No question blocks RED.

**A slip in planning.** One command meant for a clone ran in this working tree,
because its `cd` failed. It made a branch `t`, added a line to seven tracked files
(those in `touches:`) and at once restored them with `git checkout HEAD -- .`.
`t` had no commit and is deleted; the tree matches `3e89f66`, plus this story.

