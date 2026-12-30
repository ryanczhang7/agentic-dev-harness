---
id: HARNESS-184
title: check-sigpipe.sh and check-grep-count.sh must not pass over 0 files when paths.conf is damaged
slug: check-sigpipe-sh-and-check-grep-count-sh
epic: 
type: fix
status: done
phase: DONE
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

*Result (GATES, 2026-12-30), in two clones: passed.* Both totals and the 17
failures in each are the handoff's: AC-1's 14, among them all eight on the
message, and the 3 of AC-3's folder. AC-2, AC-3's three whole files and every
older assertion pass. Restored byte for byte; `mutate.sh --check` clean in both.

    (a)  368 + true "$HARNESS_DIR/paths.conf" \
         375 + [ "${#FILES[@]}" -gt 0 ] \
    sigpipe: 116 passed, 17 failed
    (b)  325 + true "$HARNESS_DIR/paths.conf" \
         332 + [ "${#FILES[@]}" -gt 0 ] \
    grep-count: 63 passed, 17 failed
        FAIL HARNESS-184 AC-1: zero bytes: stderr, whole
        FAIL HARNESS-184 AC-1: cut after the first harness rule: exits 2
        FAIL HARNESS-184 AC-1: cut after the first harness rule: stdout, whole
        FAIL HARNESS-184 AC-1: cut after the first harness rule: stderr, whole
        FAIL HARNESS-184 AC-3: a folder with no harness shell file as argument: exits 0
        (the same 17 in both)
    === mutate: command exited 1; restored (verified byte-for-byte ...)

**DV-2. A real line of the tree.** With the real `paths.conf` cut from its
`harness | scripts/**` line on, the shipped `check-grep-count.sh` **must** exit 2
with AC-1's message. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/paths.conf '/^harness | scripts\/\*\*$/,$d' -- bash scripts/check-grep-count.sh`
Run at planning: release 198 on a file cut at that place answers `scanned 45
shell file(s), 0 finding(s)`, exit 0. The prototype of `check-sigpipe.sh` answers
the message, exit 2.

*Result (GATES, 2026-12-30), the shipped script in a clone: passed.* Exit 2,
stdout empty, AC-1's message. Restored byte for byte; `mutate.sh --check` clean.
The command was wrapped to show the two streams apart.

    === mutate: .claude/harness/paths.conf (132 line(s) changed by /^harness | scripts\/\*\*$/,$d) ===
      97 - harness | scripts/**
    exit 2; stdout []; stderr [check-grep-count: cannot judge: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`]
    === mutate: command exited 2; restored (verified byte-for-byte ...)

**DV-3. The controls earned.** With `lib.sh`'s `rules_whole` answering no to
everything, every AC-3 assertion on output or status **must** fail, in both
suites. RED cannot run it: no guard asks yet. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/lib.sh 's/^rules_whole() {$/rules_whole() { return 1/' -- bash scripts/selftest.sh sigpipe grep-count`

*Result (GATES, 2026-12-30), in two clones, one per suite: passed.* All 12 AC-3
assertions fail in both, with AC-2's stderr and the older ones the handoff counts,
41 and 26. Restored byte for byte; `mutate.sh --check` clean in both.

      1439 + rules_whole() { return 1
    sigpipe: 79 passed, 54 failed
    grep-count: 41 passed, 39 failed
        FAIL HARNESS-184 AC-3: the shipped file: exits 1
        FAIL HARNESS-184 AC-3: the shipped file: stdout, whole
        FAIL HARNESS-184 AC-3: the shipped file with CRLF endings: stdout, whole
        FAIL HARNESS-184 AC-3: with the docs rule standing above the test rules: stderr, whole
        FAIL HARNESS-184 AC-3: a folder with no harness shell file as argument: exits 0
        (12 of AC-3 in all, the same in both)
    === mutate: command exited 1; restored (verified byte-for-byte ...)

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
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion, C-2, C-3 or C-4 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way. Verdict at the close (2026-12-30): holds; no amendment, and the one return to RED (R-1) added a missing test case, not a fix to the Contract.
- DIFF-REVIEW, REVIEW and ADJUDICATE are to run on `opus` too, by the same request, which names this story, against the table's `fable`. Each dispatch is recorded below.
- RED (2026-12-30): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the test diff and checked its four attested runs: all `fresh`, none run again.
- GREEN (2026-12-30): `feature-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the diff and checked its four attested runs: all `fresh`, exit 0, none run again.
- DIFF-REVIEW round 1 (2026-12-30): `lead-po` on `opus` by the user's request, planned on `fable`; resolved Opus 5.6 (`claude-opus-5-6`). Verdict: Ship, with one Should fix taken as R-1.
  Success condition for the row: it holds if CI and the merge turn up no defect in this diff that a review should have caught. Verdict at the close (2026-12-30): holds; all three CI checks passed first time and the merge turned up nothing.
- RED, return R-1 (2026-12-30): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). Four attested runs `fresh`, exit 0. R-1 was adjudicated by the diff review, which ran on `opus` at the user's request.
- DIFF-REVIEW round 2 (2026-12-30): `lead-po` on `opus`, the same request; resolved Opus 5.6 (`claude-opus-5-6`). Verdict: Ship.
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

All at integration level: each guard runs whole, as a person or a workflow runs
it, in a small repository made once per suite. The same block stands at the end of
`sigpipe.test.sh` and of `grep-count.test.sh`, 45 assertions in each. What differs
is the guard's name, the script with the finding, and the finding and census lines.

| Criterion | Cases (per suite) | Assertions |
|---|---|---|
| AC-1 | the seven damaged files with no argument; zero bytes with `scripts/probes`; `afterharness`, the guard called by absolute path from a folder that holds a whole file (R-1) | 9 x 3 = 27 |
| AC-2 | the whole file without `harness` rules, no argument | 3 |
| AC-3 | shipped, CRLF, docs rule above the `test` rules, no argument; `.claude/harness` as argument, a folder with no shell file | 4 x 3 = 12 |
| premises | what each damaged and each whole file holds; the file on disk in every run | 3 |

The three of a case are the exit status, the whole of stdout and the whole of
stderr, line ends included, from two files.

*Which case decides each condition alone,* as C-6 asks:

| Condition | Case | What the premise shows |
|---|---|---|
| a `test` rule | `notest` | `all harness, no test, docs rule last` |
| the docs rule | `insidelast` | `all harness, all test, docs rule gone, ends in [docs \| **/*.m]` |
| `rules_whole`, not the count | `afterharness` (1 file scanned today); `zero` with an argument | `some harness, docs rule gone` |
| the count, not `rules_whole` | `noharness` | `no harness, all test, docs rule last` |
| `$#` | `.claude/harness` as argument | 0 files, exit 0 |
| the guard's own tree's file, not the caller's | `afterharness`, started elsewhere (R-1) | the mutation in R-1: read from there, the guard answers `scanned 1`, exit 0 |

*Consumer projects.* The files are made from the project's own `paths.conf` by
content, with the docs rule moved last. The premise does not say which `test` rules
are left in the two files cut at a `harness` rule: that is rule order, HARNESS-183's
R-1. `sigpipe.test.sh` 544 and `grep-count.test.sh` 288, the failure detail, drop
only the census line now.

## Handoff: RED -> GREEN

*Note, 2026-12-30, after R-1.* This section records the first RED. R-1 added one
case, 3 assertions, to each suite, so three things below no longer hold: the
totals to reach are now `sigpipe` 136 and `grep-count` 83 (`floors` stays 9); the
floors are 136 and 83; the new block is 45 assertions, 18 of them passed on
arrival, the 3 new ones earned under `## Regressions`. The recorded runs, and the
DV totals in 6, are of the suites before R-1. By the assertions, not run: DV-1
would now fail 20 per suite, the 3 new ones among them, and DV-3 the same 54 and
39, with 3 more passes.

**1. Commands.** One at a time in this worktree:

    bash scripts/attest.sh -- bash scripts/selftest.sh sigpipe
    bash scripts/attest.sh -- bash scripts/selftest.sh grep-count
    bash scripts/attest.sh -- bash scripts/selftest.sh floors

GREEN must reach `sigpipe: 133 passed, 0 failed`, `grep-count: 80 passed, 0
failed` and `floors: 9 passed, 0 failed`.

**2. The failures, and why they are the right ones.** One tree
(`bc4a4b52bbf585e6e917537a1589b3421483e61b`), Windows, local, other runs beside:

| Run | Answer | `exit:`, `duration:` | `last:` | Log |
|---|---|---|---|---|
| sigpipe | 106 passed, 27 failed | 1, 401s | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261230T061240Z.816.log` |
| grep-count | 53 passed, 27 failed | 1, 167s | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261230T061924Z.18002.log` |
| floors | 9 passed, 0 failed | 0, 11s | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261230T062215Z.25352.log` |
| `gates.sh --fast` | nothing to run, every gate is unconfigured | 0, 2s | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261230T062229Z.25728.log` |

The 27 are the same in both suites: AC-1's 24 and AC-2's 3, no older assertion.
Every guard runs; it answers "clean", or judges a file it must refuse. Both suites
also say they are 27 below their floor, which is expected until GREEN.

    FAIL HARNESS-184 AC-1: cut after the first harness rule: exits 2
         expected: 2
         actual:   0
    FAIL HARNESS-184 AC-1: cut after the first harness rule: stdout, whole
         expected: <end>
         actual:   check-sigpipe: scanned 1 shell file(s), 0 with pipefail, 0 finding(s)
         <end>
    FAIL HARNESS-184 AC-1: cut after the first harness rule: stderr, whole
         expected: check-sigpipe: cannot judge: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
         <end>
         actual:   <end>
    FAIL HARNESS-184 AC-1: without its test rules: stdout, whole
         expected: <end>
         actual:   scripts/probes/bad.sh:3: pipeline into an early-exit reader under pipefail; the writer can be killed by SIGPIPE and 141 becomes the status this line is judged by
         check-sigpipe: scanned 4 shell file(s), 3 with pipefail, 1 finding(s)
         <end>
    FAIL HARNESS-184 AC-2: no harness rule: stderr, whole
         expected: check-sigpipe: cannot judge: no harness shell file found, not even this script: look at the `harness` rules in .claude/harness/paths.conf, and at whether git can list this tree
         <end>
         actual:   <end>

**Satisfiable.** With C-2 built in a scratch clone: `sigpipe` 133 passed,
`grep-count` 80 passed, `floors` 9, `shipped-docs` 27 and `lib` 356, 0 failed.
After that run RED put `LC_ALL=C` before four `tr` calls in the premises; the
new block of each suite was run again on the prototype, 42 of 42 each.

**Consumer projects.** The new block of both suites on the prototype, with the
`paths.conf` of fantasy-world-builder, manga-translator, clean_calendar and
trump-crime-family in turn: 42 passed, 0 failed, all eight times. The other parts
of the suites were not run with those files.

**3. Files.** `.claude/tests/`: `sigpipe.test.sh` (the block at the end; the needle
at 544), `grep-count.test.sh` (the block at the end; the needle at 288),
`floors.conf` (133, 80, a paragraph), `floors.test.sh` (133, 80). In this story:
`## Test plan` and this section. No Contract block was amended; every mechanism
it names that RED used held.

**4. What the tests fix.** Called as `bash scripts/check-sigpipe.sh [PATHSPEC]` and
`bash scripts/check-grep-count.sh [PATHSPEC]`:

- both messages, byte for byte with one newline at the end, on stderr, with
  nothing on stdout; exit 2;
- the check on the file comes before any scan and also with an argument; the
  check on the count only without one;
- on a whole file: today's finding and census lines, an empty stderr, and exit 1
  or 0.

*Not fixed by a test, but by the contract:* that the two checks begin a line and
are spelled as in C-2 (DV-1's `sed` needs it); the header paragraph (C-5);
`VERSION`. The suites count 4 files and, for `check-sigpipe`, 3 with pipefail in
the small tree: a `set -o pipefail` added to `lib.sh` would move that number.

**5. Passed on arrival, 15 per suite.**

| Assertions | What earns them |
|---|---|
| AC-3, 12 | DV-3 (all 12), and DV-1 for the 3 of the folder with no shell file |
| premises, 3 | they read the test's own files, not the guards |

The needle in each failure detail is not an assertion. It was seen to work: with
the clone's own `paths.conf` cut at `harness | scripts/**`, the prototype's
suites print the reason:

    FAIL AC-4: and the finding count in that census is zero
         expected: 0 findings
         actual:   <no census line>
         check-grep-count: cannot judge: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`

**6. Expected values.** DV-1, DV-2 and DV-3 are **declined here**: GATES owns all
three, and all need GREEN's change. RED ran no mutation. These totals are
predictions, worked out from the assertions:

| Control | Must fail | Total |
|---|---|---|
| DV-1 (a) `sigpipe` | 17: AC-1 14, AC-3's folder 3 | 116 passed, 17 failed |
| DV-1 (b) `grep-count` | the same 17 | 63 passed, 17 failed |
| DV-2 | no suite: stdout empty, stderr AC-1's line for `check-grep-count`, exit 2 | |
| DV-3 `sigpipe` | 54: 41 older ones that need the guard to report, AC-2's stderr, AC-3's 12 | 79 passed, 54 failed |
| DV-3 `grep-count` | 39: 26 older ones, AC-2's stderr, AC-3's 12 | 41 passed, 39 failed |

*DV-1's 14 of AC-1.* Missing, zero bytes, cut before the first `harness` rule,
UTF-16, and zero bytes with an argument are still refused with exit 2 by the count,
so only stderr fails: 5. The other three files are scanned, so all three
assertions fail: 9. AC-2 and AC-3's three whole files pass.

*DV-3's 41 and 26* were counted from the assertions and agree with the run on the
damaged clone in 5, where every guard call is refused too: 57 and 41 failures,
which are 41 and 26 older ones, 15 of the new block in each, and one
`check-boundaries` case in `sigpipe` that the damage itself breaks.

**7. For the implementer.**

- *Cost.* The block takes about 30 s per suite today and 20 s once GREEN lands,
  measured alone. Most of it is reading `lib.sh` in the whole-tree scans.
- Not run: bash 3.2, mawk, BSD tools, macOS, Linux. The block was written for them
  by reading.
- Both guards over both suites: 2 files, 0 findings.
- Model: `test-developer` on `opus`, resolved Opus 5.6 (`claude-opus-5-6`).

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

### R-1 (the guard reads its own tree's paths.conf)

- **Adjudicated R-1:** `opus` (resolved claude-opus-5-6), 2026-12-30, diff review round 1, finding 1; planned on `fable`, run on `opus` by the user's override
- **What was wrong:** a case is missing, no assertion is wrong. Every case starts the guard from its tree's root, where `$HARNESS_DIR/paths.conf` and the relative `.claude/harness/paths.conf` name one file, so no test fails when the guard reads the caller's file instead of its own.
- **How it was found:** by the diff review, which made that replacement in both guards and saw both whole suites stay green. The shipped code is right; no criterion, C-2, C-3 or C-4 is in question.
- **What it should assert:** a guard started by absolute path from another folder that holds a whole `.claude/harness/paths.conf`, while its own is cut after the first `harness` rule, gives AC-1's answer.
- **What the test asserts now:** the case the line above asks for, one per suite and 3 assertions each: `h184_case "AC-1: cut after the first harness rule, started from a folder with a whole one"`. Exit 2, stdout empty, stderr AC-1's line. `h184_case` takes an optional start folder, `H184_FROM`; unset, it runs as before, so no older case changed. Floors: `sigpipe` 133 -> 136, `grep-count` 80 -> 83.
- **What earns it:** one mutation per guard, each in its own clone with these tests committed there. Exactly the 3 new assertions fail and every older one passes. The mutated guard scans 1 file and answers "clean", so it did find a whole file in the folder it was started from; no premise is needed for that. Both restored byte for byte, `mutate.sh --check` clean.

    === mutate: scripts/check-sigpipe.sh (1 line(s) changed by s|^rules_whole "\$HARNESS_DIR/|rules_whole ".claude/harness/|) ===
      368 - rules_whole "$HARNESS_DIR/paths.conf" \
      368 + rules_whole ".claude/harness/paths.conf" \
    FAIL HARNESS-184 AC-1: cut after the first harness rule, started from a folder with a whole one: exits 2
         expected: 2
         actual:   0
    FAIL HARNESS-184 AC-1: cut after the first harness rule, started from a folder with a whole one: stdout, whole
         expected: <end>
         actual:   check-sigpipe: scanned 1 shell file(s), 0 with pipefail, 0 finding(s)
         <end>
    FAIL HARNESS-184 AC-1: cut after the first harness rule, started from a folder with a whole one: stderr, whole
         expected: check-sigpipe: cannot judge: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
         <end>
         actual:   <end>
    sigpipe: 133 passed, 3 failed
    === mutate: command exited 1; restored (verified byte-for-byte ...) ===

    === mutate: scripts/check-grep-count.sh (1 line(s) changed by s|^rules_whole "\$HARNESS_DIR/|rules_whole ".claude/harness/|) ===
      325 - rules_whole "$HARNESS_DIR/paths.conf" \
      325 + rules_whole ".claude/harness/paths.conf" \
    FAIL HARNESS-184 AC-1: cut after the first harness rule, started from a folder with a whole one: exits 2
         expected: 2
         actual:   0
    FAIL HARNESS-184 AC-1: cut after the first harness rule, started from a folder with a whole one: stdout, whole
         expected: <end>
         actual:   check-grep-count: scanned 1 shell file(s), 0 finding(s)
         <end>
    FAIL HARNESS-184 AC-1: cut after the first harness rule, started from a folder with a whole one: stderr, whole
         expected: check-grep-count: cannot judge: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
         <end>
         actual:   <end>
    grep-count: 80 passed, 3 failed
    === mutate: command exited 1; restored (verified byte-for-byte ...) ===

- **Consumer project:** the block alone, in a clone holding fantasy-world-builder's `paths.conf`: 45 passed, 0 failed, in both suites.
- **Source:** untouched by this return, so GREEN has nothing to build. Model: `test-developer` on `opus`, resolved Opus 5.6 (`claude-opus-5-6`). The whole suites on the unchanged guards, Windows, local:

    tree 761da1ab2ef80c21d7feb2cecd88178a921e074c, every exit 0
    sigpipe: 136 passed, 0 failed      134s  last: 1 harness suite(s) passed.  .claude/state/attest-logs/20261230T072222Z.10558.log
    grep-count: 83 passed, 0 failed     50s  last: 1 harness suite(s) passed.  .claude/state/attest-logs/20261230T072437Z.24971.log
    floors: 9 passed, 0 failed           4s  last: 1 harness suite(s) passed.  .claude/state/attest-logs/20261230T072528Z.28883.log
    gates.sh --fast                      1s  last: All required gates passed (0 ran, 5 unconfigured, 0 known).  .claude/state/attest-logs/20261230T072534Z.29262.log

## Diff review

### Round 1 (2026-12-30)

**Reviewer:** `lead-po` on `opus`, by explicit override of the `fable` row (the user asked for Opus 5.6). Resolved Opus 5.6 (`claude-opus-5-6`).

**Reviewed:** the whole diff against `origin/main`. Scripts and tests are as of `611e8a4`; `a9934fe`, committed during the review, changes only the story file. I also read `lib.sh` (`rules_whole`, `harness_shell_files`, `classify_stdin`), `classify.sh`, `selftest.sh --ci`, the relevant parts of `refresh-harness.sh`, the `boundaries.yml` steps of fantasy-world-builder and manga-translator, and every mention of the two guards outside `docs/`.

What this change does: The two tree guards now stop with exit 2 and one line on stderr when `paths.conf` is damaged, or when they are run with no argument and find no file at all. Before, both cases printed "0 findings" and exited 0. With a whole file they answer as before.

**What I ran** (clones only, under `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h184-review\`):

- *Whole suites on Linux* (WSL Ubuntu, bash 5.2.21): `grep-count` 80 passed and `sigpipe` 133 passed, 0 failed, on this branch with both gawk 5.2.1 and mawk 1.3.4.
- *Whole suites in the consumers:* four clones, each refreshed with the real `refresh-harness.sh` and keeping its own `paths.conf`. All gave 80 and 133 passed, 0 failed: clean_calendar and trump-crime-family with gawk, fantasy-world-builder and manga-translator with mawk. `floors` gave 9 passed in the two where I ran it, clean_calendar and fantasy-world-builder. So the pinned census of 4 files, 3 with pipefail, holds in all four.
- *Both real guards on those four refreshed trees* (Git Bash): 70, 77, 71 and 70 files scanned, 0 findings, exit 0. Neither new check stops a consumer.
- *Call styles, both guards, in a small repository:* all of these report the finding and exit 1:
  - from another directory, from `scripts/`, through `../`, and in a linked worktree;
  - with `CLAUDE_PROJECT_DIR`, `HARNESS_DIR` or `HARNESS_ROOT` pointing elsewhere;
  - under `bash -e`, `-eu`, `--posix`, `-O extglob`, `-O nocasematch`, `POSIXLY_CORRECT` and `sh`;
  - with `--`, and with two arguments of which one matches nothing.

  The fixed path in the message is true in each: the guard always reads its own tree's file.
- *A tree git cannot list:* a bad `GIT_DIR` and a `safe.directory` refusal (both guards), and a copy without `.git` (`check-grep-count.sh`), give exit 2 with the second message. A shallow clone, also with a sparse checkout that keeps `scripts` and `.claude`, still reports its finding (`check-sigpipe.sh`). I found no case where 0 files with no argument was a right answer.
- *A `lib.sh` from before release 198 beside the new guard:* exit 2. Stderr first says `rules_whole: command not found`, then blames `paths.conf`. It refuses, which is the safe side. A completed refresh cannot leave this state, and one interrupted after the hooks were copied leaves the harmless opposite, so it is not a finding.
- *Callers:* `selftest.sh --ci` and both workflows read only zero or not zero. Nothing outside the two guards' own suites parses the census. The stubs in `selftest.test.sh` are unaffected.

**Should fix**

1. **No test checks that the guard reads its own tree's `paths.conf`** (`.claude/tests/sigpipe.test.sh`, `.claude/tests/grep-count.test.sh`, `h184_case`)
   - **What this is:** The new check reads `$HARNESS_DIR/paths.conf`, the file of the tree the guard stands in. Every test starts the guard from that tree's root, where the relative path `.claude/harness/paths.conf` names the same file.
   - **Problem:** I replaced `$HARNESS_DIR/` with `.claude/harness/` in both guards and both whole suites stayed green (80 and 133 passed). With that change, a guard whose own `paths.conf` is cut after the first `harness` rule, started from another repository with a whole file, answers `scanned 1 shell file(s) ... 0 finding(s)`, exit 0. The shipped code answers correctly there, exit 2.
   - **Fix:** In each suite add one case that runs the guard by absolute path, with the `afterharness` file, from another folder that holds a whole `.claude/harness/paths.conf`, and expects AC-1's answer. Paths: `.claude/tests/sigpipe.test.sh`, `.claude/tests/grep-count.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`. Earn it with the replacement above.
   - **If we skip it:** Nothing is wrong today, and every caller I found starts from the root. A later edit to that line could bring the silent pass back for a run from elsewhere, with every test green.
   - **Route:** RED

**Nice to have**

2. **Without `lib.sh` the guards exit 1, which their header calls "a finding"** (`scripts/check-sigpipe.sh:93`, `scripts/check-grep-count.sh:97`)
   - **What this is:** The line that loads the shared functions. The new header says 1 is a finding and 2 is "could not judge".
   - **Problem:** With `.claude/hooks/lib.sh` missing, both guards print `HARNESS_DIR: unbound variable` and exit 1. `CDPATH=.` in the environment gives the same result, through a wrong root path. This is already better than before: release 198 without `lib.sh` printed "0 findings" and exited 0.
   - **Fix:** Move `cannot` above the load and end that line with `|| cannot 'cannot load .claude/hooks/lib.sh'`, in `scripts/check-sigpipe.sh` and `scripts/check-grep-count.sh`. `classify.sh` already guards its load this way.
   - **If we skip it:** The step still fails, as it should. Only the status and the wording are less clear.
   - **Route:** GATES

3. **With an argument, a tree git cannot list still passes** (`scripts/check-sigpipe.sh:375`, `scripts/check-grep-count.sh:332`)
   - **What this is:** The count check applies only when no argument is given, because a folder without harness scripts may rightly give 0 (AC-3).
   - **Problem:** `check-sigpipe.sh scripts` in a tree git refuses to read (`safe.directory`) prints `scanned 0 shell file(s) ... 0 finding(s)`, exit 0. So do a mistyped folder (`scripst`), an empty argument and `--help`. This was so before the change, and the contract keeps it on purpose. Of these, C-3 does not mention the git case.
   - **Fix:** One sentence in both headers, `scripts/check-sigpipe.sh` and `scripts/check-grep-count.sh`: with an argument, 0 files can also mean a mistyped path or a tree git cannot list. AC-3 stays as it is.
   - **If we skip it:** Only a person who passes a path by hand can be misled. No workflow or script does; only the suites pass one.
   - **Route:** GATES

**Records:** I found no false statement in the comments, the headers or the story. The line numbers in the GREEN record match, DV-1 to DV-3 now carry their results, and the test block is the same in both suites apart from the guard's name, its sample line and its expected output.

Not checked: bash 3.2, macOS and BSD tools were judged by reading only, and I saw nothing there that would break; there was no real CI run and no full self-test; the consumer suites ran on Linux, not on Git Bash; the consumers were taken at their currently checked-out story branches, not their `main`.

Verdict: Ship.

**Outcome, orchestrator (2026-12-30).** Finding 1 is taken as routed: return R-1.
Findings 2 and 3, both Nice to have, are declined here and stand in `## Notes`
as F-1 and F-2: neither lets a wrong answer through where a workflow or script
runs the guards.

### Round 2 (2026-12-30)

**Reviewer:** `lead-po` on `opus`, by explicit override of the `fable` row (the user's request). Resolved Opus 5.6 (`claude-opus-5-6`).

**Reviewed:** `git diff a9934fe HEAD` at `4ec9bd8` (the R-1 case, the floors, the story), plus one look over the script and test parts of `git diff origin/main`. No production file moved in this round.

What this change does: Each of the two suites gains one case. It starts the guard by absolute path from a folder that holds a whole `paths.conf`, while the guard's own is cut after the first `harness` rule, and expects AC-1's refusal. The helper `h184_case` takes an optional start folder for this, and the floors rise by 3 each.

**What I ran** (clones only, in `h184-review2`, now deleted; the worktree is clean and at the same commit):

- *Linux* (WSL Ubuntu, bash 5.2.21):
  - The HARNESS-184 block alone gives 45 passed, 0 failed in both suites, with gawk 5.2.1 and with mawk 1.3.4.
  - The whole `grep-count` suite gives 83 passed, 0 failed with both.
  - The whole `sigpipe` suite gives 136 passed, 0 failed with gawk.
- *Older cases:* with `H184_FROM` empty, both expansions reduce to the old command, `cd "$H184_D" && bash "scripts/..."`. The variable is set empty before the first case and again after the new one. An `H184_FROM=/` inherited from the environment changes nothing (45 passed).
- *`TMPDIR` with a space:* 45 passed in both blocks.
- *`TMPDIR` as a relative path:* the new case fails 2 of its 3 assertions, because the guard's path is then relative to the wrong folder. It is the only case in the block that does. The suites already cannot run that way: in the whole runs, 23 older assertions of `grep-count` and 37 of `sigpipe` fail too. So it breaks no setup that worked, and I do not count it as a finding.
- *`CDPATH`:*
  - `CDPATH=.` and `CDPATH=.:/tmp` fail 34 of the block's 45 assertions (`grep-count` block). Of those, 32 are in older cases or premises and 2 in the new one. This is the guard's own load problem, already recorded as F-1.
  - `CDPATH=/` passes whole.
- *`check-boundaries.sh`:* in a clone with the story's phase set to `REVIEW` and committed, exit 0 and no failure. The gate record matches the tree (`7acb55d34e6c`), and the R-1 adjudication record is accepted. It prints one note, that the record names `opus` where the policy plans `fable`; `## Model guidance` already gives the reason.

**Records:** I found nothing false.

- *Counts:* the Test plan adds up, 27 + 3 + 12 + 3 = 45. The floors match the measured 136 and 83, and `floors.test.sh` carries the same numbers.
- *R-1:* its three whole-suite logs exist and show the totals it quotes (136, 83, 9).
- *Handoff:* the older totals, 133, 80 and 42, remain only as dated records of the earlier runs, and the new note says so. By reading, its two estimates are right. DV-1 would fail 17 + 3 = 20, because without the check the guard scans one file and answers clean. DV-3 adds only passes, because the new case expects the refusal.
- *Notes:* F-1 and F-2 state findings 2 and 3 of round 1 correctly.

No findings, in the added case or in the look over the rest.

Not checked: bash 3.2 and macOS by reading only (the two new expansions, `${x:-y}` and `${x:+y/}` inside quotes, are old, plain forms and I saw nothing there that would break); whole `sigpipe` with mawk this round, only its new block; the fantasy-world-builder run quoted in R-1; real CI and the full self-test. R-1's mutations and the deferred verifications were not repeated, as asked.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-30T07:26:20Z
    commit: 25546d2
    tree:   7acb55d34e6c96b66c7693bbec931208afd13740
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


**GREEN record (2026-12-30).** C-2 is built as written: `check-sigpipe.sh`
367-369 and 375-376, `check-grep-count.sh` 324-326 and 332-333; the `EXIT STATUS`
paragraph is at 80 and 84; `VERSION` is `199 (2026-12-30)`. No departure from the
Contract, and every mechanism it names held.

- *Runs, all on tree `667ee5751e41057df9fd092f7bc4329cb4852af4`, exit 0:* `sigpipe`
  133 passed, 0 failed, 333 s; `grep-count` 80 and 0, 127 s; `floors` 9 and 0,
  11 s; `gates.sh` 3 s, 0 gates ran because all are unconfigured here.
- *The real tree:* both guards scan 70 files, 0 findings, exit 0, about 73 s each.
- *By hand, in a small repository in scratch, both guards:* whole, CRLF, a folder
  with no shell file, cut before and after the first `harness` rule, no `harness`
  rule, no `test` rule, UTF-16, zero bytes with and without an argument, missing,
  and `.git` moved away. All answer as AC-1 to AC-3 and C-3 say.
- *DV-1's `sed`* changes exactly its two lines in each guard, read through a pipe;
  no mutation was run.
- *Not run:* bash 3.2, macOS, Linux, and the suites C-11 leaves to CI.
- Model: `feature-developer`, resolved Opus 5.6 (`claude-opus-5-6`).

**GATES record (2026-12-30).**

- GATES (2026-12-30): GREEN's full gate run stands, tree e558b3deb251; not run again. After R-1 the full run was made again: see `## Gate results`.
- DV-1, DV-2 and DV-3 all done, each with exactly the result the handoff predicts. With the two of R-1, one per guard, they are the only mutations of this story.
- Self-test left to CI at GATES → REVIEW (2026-12-30): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- F-1, a proposal only (diff review round 1, finding 2): with `lib.sh` missing both guards exit 1, which their header calls a finding, and print `HARNESS_DIR: unbound variable`. `cannot` above the load would make it exit 2 with a reason.
- F-2, a proposal only (finding 3): with a path argument, a mistyped folder or a tree git cannot list still answers `scanned 0`, exit 0. AC-3 keeps 0 legal there; one sentence in both headers would say so.
- Return R-1 (2026-12-30): GREEN was a no-op, checked by the orchestrator: no production file moved, and `sigpipe` (136) and `grep-count` (83) pass in the attested runs on this tree. No feature-developer was dispatched.
- selftest-windows (2026-12-30): success on 771782f86a3307656ccd0640eb6b40f8ce7b994d, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52703553794, 6m29s, 10 harness suite(s) passed.
- gates (2026-12-30): success on the same commit, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52703553615, 2m23s, 38 harness suite(s) passed. boundaries: success, 5s, run 52703553820.
- Merged by the user as PR 274, ea8ae3f9589e (2026-12-30T19:37:05Z).
