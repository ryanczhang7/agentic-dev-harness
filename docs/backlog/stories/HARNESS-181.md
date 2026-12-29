---
id: HARNESS-181
title: check-boundaries.sh judges no deferred verification once it has said it could not split the section
slug: check-boundaries-sh-judges-no-deferred-v
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-181-check-boundaries-sh-judges-no-deferred-v
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/check-boundaries.sh, .claude/tests/boundaries.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION] # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance, like HARNESS-177 to 180. It closes HARNESS-180's
follow-up F-1, which the user asked for on 2026-12-29. Read at its source on
`main` at `c24c239`, release 195.

`scripts/check-boundaries.sh`, block 3h, refuses a pull request whose
`## Deferred verifications` has an entry with no owner, or with neither a
result nor a waiver. `dv_verdicts` (`.claude/hooks/lib.sh`, line 2046) reads the
section and prints one verdict a line. When the splitter fails it prints
`unsplit` first and then whatever it can still say about entries it could not
read soundly. Block 3h reports the `unsplit`, and then reports the rest as if
it were sound. So after `could not split ## Deferred verifications into its
entries` the author is told either of these:

- that an entry has no owner and no result, when it has both (the defect F-1
  names);
- that every entry has an owner and a result, in two `ok` lines, by a run that
  has just said it could not tell the entries apart (found while planning, same
  cause).

`phase.sh` reads the same verdicts when a story is set to DONE and already
stops at `unsplit`. This story makes block 3h do the same.

**The bug, reproduced at planning** in the `boundaries` suite's own fixture
project, outside the repository, on the unmodified script. DV-1 and the
300-digit entry each declare `Owner: GATES` and carry a four-space block. The
two long FAIL lines are cut here at 150 characters, the digits are abbreviated,
and five stderr lines (one from `awk`, four from bash, all "File name too
long") are left out:

```
FAIL  story T-1: could not split ## Deferred verifications into its entries
FAIL  story T-1: ## Deferred verifications: DV-<300 nines> does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that en
FAIL  story T-1: ## Deferred verifications: DV-<300 nines> has no result and no waiver. What counts as a result is the shape, not the words:
[exit 1]
```

With two ordinary entries and a splitter `awk` that prints nothing and exits 2:

```
FAIL  story T-1: could not split ## Deferred verifications into its entries
ok    ## Deferred verifications names the phase that owns each entry
ok    ## Deferred verifications carries its result
[exit 1]
```

With the same entries and a splitter `awk` that does all its work and then
exits 2:

```
FAIL  story T-1: could not split ## Deferred verifications into its entries
ok    ## Deferred verifications names the phase that owns each entry
ok    ## Deferred verifications carries a result or a waiver for each of its 2 entries
[exit 1]
```

**What would fail if this broke:** no gate; every gate in this repository is
unconfigured. The `boundaries` suite would, and CI runs it on the pull
request. `required_gates` stays empty.

## Acceptance criteria

Terms. **The run** is `bash scripts/check-boundaries.sh main` in the
`boundaries` suite's fixture project, on `story/T-1-fixture`, stdout and stderr
together, the exit status beside them (the suite's `run_boundaries`). **The
section's lines** are the lines of that output that hold the text
`## Deferred verifications`, in order, each compared whole (the suite's
`dv_says`). **The split refusal** is the line
`FAIL  story T-1: could not split ## Deferred verifications into its entries`
Every story here is a `spike` `T-1` at REVIEW, so the run can exit 0.

All criteria are mechanical: every text is one the script prints today, and
none is reworded.

- **AC-1 (no false refusal)** — Given a section with two entries, each with
  `Owner: GATES` and a four-space block, the first headed `**DV-1` and the
  second headed `**DV-` and 300 nines, when the run is made, then the section's
  lines are the split refusal and nothing else.
  *Today:* three lines; the long entry is also refused for no owner and for no
  result. That the status is 1 is HARNESS-180's AC-3, which holds before and
  after.
- **AC-2 (no `ok` line in their place)** — Given two entries headed `**DV-1`
  and `**DV-2`, each with `Owner: GATES` and a four-space block, when the run
  is made while the splitter's `awk` exits 2, then the section's lines are the
  split refusal and nothing else, and the exit status is 1, both (a) when that
  `awk` first wrote every entry and printed every id, and (b) when it wrote and
  printed nothing.
  *Today:* in each case two `ok` lines follow the refusal (Context).
  *Control:* the same section and the same stand-in `awk`, writing everything
  and exiting 0: the section's lines are the two `ok` lines
  `ok    ## Deferred verifications names the phase that owns each entry` and
  `ok    ## Deferred verifications carries a result or a waiver for each of its 2 entries`.
- **AC-3 (control: a section that can be split is still judged)** — Given an
  entry headed `**DV-1` with no owner and no result or waiver, and an entry
  headed `**DV-2` with `Owner: GATES` and a four-space block, when the run is
  made, then the section's lines are the owner refusal for DV-1 and the result
  refusal for DV-1, in that order and in today's words, and the exit status
  is 1. This passes today and must go on passing; DV-2 below earns it.

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says. Line numbers are as of `c24c239`.

**Writes:** `scripts/check-boundaries.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

Not written: `.claude/hooks/lib.sh`, `scripts/phase.sh`,
`.claude/tests/phase.test.sh`, `.claude/tests/sigpipe.test.sh`.

**C-1. Who writes what.** RED (test-developer): `boundaries.test.sh`,
`floors.conf`, `floors.test.sh`. GREEN (feature-developer):
`check-boundaries.sh`, `VERSION`.

**C-2. What `dv_verdicts` says when a split fails.** Read in `lib.sh`, lines
2034 to 2137, and observed.

- *Three places print `unsplit`, always as the first record.* Lines 2050 and
  2066 (the `awk` that extracts the section, the `awk` that reads its shape)
  return at once: nothing follows. Line 2115 (the splitter's `awk` exited
  non-zero) goes on, and prints whatever the ids it got back lead to.
- *Ids came back:* one `entry` record for each id printed before the `awk`
  died. The entry whose file could not be written is `unowned`, `none`, because
  the predicates read a file that is not there. Any other file may be cut short
  (a full disk, a killed `awk`), so its verdict is not to be trusted either.
- *An entry after the failure is missing altogether.* With a third entry,
  `**DV-3`, that has no owner and no result, below the 300-digit one, today's
  output does not mention DV-3 at all. So today's list is not complete even
  where it is right.
- *No id came back:* the section falls through to `whole` and is judged as one
  text, where one entry's owner and result discharge every other's. That is
  AC-2 (b).

So after `unsplit` no later record is sound, in either direction, and none is
to be reported: no owner refusal, no result refusal, no note for an entry owned
by REVIEW, no `ok` line. Only the split refusal stays, and `problem` makes the
run exit 1. A real omission in another entry is reported by the next run, once
the section can be split. Nothing slips through: this run is already refused.
`phase.sh` and the `fence` verdict treat an unreadable section the same way.

**C-3. The change (GREEN).** Line 577. Old:

    unsplit) problem "story $sid: could not split ## Deferred verifications into its entries" ;;

New:

    unsplit) problem "story $sid: could not split ## Deferred verifications into its entries"; dv=""; break ;;

- *Why both halves.* Three loops read `$dv`. `break` stops the first, so
  `dv_n` stays 0 and the `if` around the second is not entered. The third
  (line 610, `whole`) reads `$dv` again and needs it empty. Measured: with
  `break` alone AC-2 (b) fails; with `dv=""` alone AC-1 and AC-2 (a) fail.
- *Another mechanism is free to the developer* if the criteria hold and the
  next point does.
- *The script keeps its 1339 lines.* `sigpipe.test.sh` line 579 holds
  `check-boundaries.sh:705`, which is below this. A comment, if one is wanted,
  goes on the end of an existing line of the block's header: line 572 may read
  `# story is set to DONE. What is printed about each verdict is here; after
  unsplit, nothing.` on its one line.
- *Alternative considered:* making line 2115 of `lib.sh` return, as the other
  two places do. Not taken: it changes a contract its header states ("what
  could still be read follows it"), it changes the reader `phase.sh` shares for a
  fault only this caller has, and it would have to clean the scratch files
  on a second path. F-1 in Notes.

**C-4. The tests (RED).** In `boundaries.test.sh`, `spike` fixtures through
`story_on_branch`, compared with `dv_says` and `dv_exit`, the expected lines
from `DV_OWNED`, `dv_done`, `dv_no_owner` and `dv_no_result`. Eight assertions:

| Assertion | Run | Today |
|---|---|---|
| AC-1, lines | the existing one at line 2617; no new run | red |
| AC-2 (a), lines | stand-in `awk`, writes all, exits 2 | red |
| AC-2 (a), status 1 | same run | passes |
| AC-2 (b), lines | stand-in `awk`, writes nothing, exits 2 | red |
| AC-2 (b), status 1 | same run | passes |
| AC-2 control, lines | stand-in `awk`, writes all, exits 0 | passes |
| AC-3, lines | new fixture, no stand-in | passes |
| AC-3, status 1 | same run | passes |

- *AC-1* goes directly after HARNESS-180's assertion on that run (line 2618),
  before the control overwrites `$out`. HARNESS-180's two assertions are not
  changed; both hold before and after.
- *The comment at lines 2597 to 2598* ("what follows the line differs with the
  awk that ran") stops being true. RED rewords the comment, not the assertion.
- *The stand-in `awk`* is an executable first on `PATH` for the one run, as
  HARNESS-130's is (lines 5511 to 5522). Only the splitter's call has an
  argument of the form `out=<path>/dv-<pid>`; every other call goes to the real
  one, whose path is taken before `PATH` changes. The one measured, with
  `<real>` for that path:

      #!/usr/bin/env bash
      for a in "$@"; do case "$a" in out=*/dv-*)
      "<real>" "$@"
      exit 2 ;; esac; done
      exec "<real>" "$@"

  (b) leaves out the third line; the control exits 0. Put it in a directory
  outside the fixture's committed tree and remove it when done. The control is
  what shows the refusal comes from the exit status and not from the stand-in.
- *Portability.* The comparison does not depend on which `awk` runs: after the
  change nothing follows the refusal whatever ids came back, and the stderr
  noise does not hold `## Deferred verifications`. Measured with gawk 5.4.1 on
  Git Bash only. mawk was not run here; HARNESS-180's Notes record its AC-3,
  the same fixture, passing in CI's Linux job.

**C-5. Floors and VERSION.** `boundaries` 811 -> 819 if RED writes the eight:
`floors.conf` line 42 with a paragraph at the end in HARNESS-180's form, and
`floors.test.sh` line 144. RED writes the number it measures. No other floor
moves. Expected in RED: `boundaries: 816 passed, 3 failed`, so the suite sits
three below its floor until GREEN. `VERSION` goes from `195 (2026-12-28)` to
`196 (<date of GREEN>)` in GREEN.

**C-6. Oracle partition.** Every criterion is mechanical. Read the texts out
of the suite's helpers; invent nothing.

**C-7. What passes on arrival.** The five marked above. RED flags them in the
handoff, says DV-2 earns them, and does not claim DV-2 as done.

**C-8. What to run.** RED: `bash scripts/selftest.sh boundaries` and `floors`
through `scripts/attest.sh`, then `bash scripts/gates.sh --fast`. GREEN:
`boundaries`, what `bash scripts/selftest-needed.sh --suites` names, and the
full `bash scripts/gates.sh`. `boundaries` can take over an hour here.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the defect put back.
DV-2 is the one mutation that earns the five assertions that pass on arrival.
DV-3 is the probe against a real line of the tree, owed because block 3h is a
rule over story files; it takes seconds. This paragraph is above the first
entry on purpose. Each result goes inside its own entry as a fence or a
four-space block.

**DV-1. The defect put back.** With `dv=""; break` taken out of the `unsplit`
arm again, AC-1's assertion and both of AC-2's line assertions, (a) and (b),
**must** fail, and no other. RED cannot run this as a mutation: before GREEN
there is nothing to take out, and what RED sees fail is today's code.
**Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/; dv=""; break ;;$/ ;;/' -- bash scripts/selftest.sh boundaries`
Expected: `boundaries: 816 passed, 3 failed`. If GREEN built another mechanism,
take that one out instead and say so.

**DV-2. The reading itself taken away.** With block 3h given no verdicts at
all, the five assertions that passed on arrival **must** fail: the two status
assertions of AC-2, its control, and both of AC-3's. This is the wrong fix that
silences too much. RED has the code to run it on, and may, to check its
needles; the record is taken on the tree GREEN leaves. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/^dv="$(dv_verdicts "$sfile")"$/dv=""/' -- bash scripts/selftest.sh boundaries`
Expected: all eight of this story's assertions fail, and many of HARNESS-175's
and HARNESS-180's with them; only the five named are the condition. Paste
those, not the whole list.

**DV-3. A real story file.** On this story's own branch, with the heading of
DV-2 in this file given a 300-digit number, `check-boundaries.sh` **must**
print the split refusal for HARNESS-181 and no other line that holds
`## Deferred verifications`. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-181.md "s/^\*\*DV-2\./**DV-$(printf '%0300d' 0 | tr 0 9)./" -- bash scripts/check-boundaries.sh main`
Other refusals may stand beside it while the story is unfinished; they are not
the condition. The same probe on HARNESS-180's file was run at planning, in a
clone: three such lines on today's script, one with C-3 in place (Notes).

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

Planned by `bash scripts/plan.sh write HARNESS-181` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-29), first dispatch: `lead-po` (dispatched by `/plan-story`), planned on `fable`, Fable 5.2 as the orchestrator reports it; stopped on the account's Fable usage limit (HTTP 429) before writing anything. Nothing of it was used.
- PLANNED (2026-12-29), second dispatch: `lead-po` on `opus` by explicit override, a departure from the plan. The user was asked and chose "Use Opus now" rather than wait for the limit to reset. Resolved Opus 5.6 (`claude-opus-5-6`), as this dispatch itself reports. What it changes: the plan comes from the model planned for RED, GREEN and GATES, so a misreading of `dv_verdicts` is less likely to be caught by a second kind of reader before DIFF-REVIEW.
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion or C-2 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way. Verdict: to be written at the close.
- Oracle partition, for the RED brief: all three criteria mechanical (Contract C-6).
## Out of scope

- **`scripts/phase.sh`.** Read, and it has no double report: `deferred_check`
  (line 173) sets its message at `unsplit` and breaks out of its only loop, so
  it prints one refusal that says none was judged. HARNESS-179's AC-4 in
  `phase.test.sh` pins it on the 300-digit fixture.
- **`dv_verdicts` and the rest of `lib.sh`** (C-3, F-1), the five "File name
  too long" lines on stderr included.
- **The words of the split refusal**, or advice added to it (Q-2).
- **The `fence` verdict.** It is always the only record, so nothing follows it.
- **How an entry is recognised, or a limit on its number.** 300 digits is a way
  to reach the failure, not a case anybody writes.
- **HARNESS-180's F-2**, and any existing assertion.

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

**Planning record (2026-12-29).** `main` at `c24c239`, clean, no active story.
`HARNESS-181` was free: no file, no branch. Type `fix`: AC-1 and AC-2 reproduce
the bug. One cycle: one line of one script, eight assertions in one suite, one
floor.

**What was measured, and how.** Scratch scripts outside the repository, built
on the suite's own preamble and helpers, gawk 5.4.1, Git Bash on Windows. The
eight assertions of C-4 were written as a draft and run against five versions
of the fixture's `check-boundaries.sh`:

| Version | Passed | Failed |
|---|---|---|
| today | 5 | 3: AC-1, AC-2 (a) lines, AC-2 (b) lines |
| C-3 | 8 | 0 |
| `break` only | 7 | 1: AC-2 (b) lines |
| `dv=""` only | 6 | 2: AC-1, AC-2 (a) lines |
| C-3 with DV-2's mutation | 0 | 8 |

DV-3's probe on `HARNESS-180.md`, in a throwaway clone at `a459ecc`, lines
holding `## Deferred verifications`: today three (the split refusal, no owner,
no result, the last two false); with C-3, the split refusal alone.

*Not measured.* The whole `boundaries` suite, any other suite, mawk, macOS.

**Questions for the user, each with the answer this plan assumes.** Neither
blocks RED.

- **Q-1. When the section cannot be split, should a real omission in another
  entry still be reported in the same run?** Reading A: no, one refusal, and
  the rest on the next run. Reading B: keep the refusals for entries read
  before the failure. Assumed: A. The verdicts are not reliable after a failed
  split, entries after the failure are missing from them anyway (C-2), and
  `phase.sh` does the same.
- **Q-2. Should the split refusal say what to do?** Assumed: no, as settled in
  HARNESS-180 (its Q-2). HARNESS-180's AC-3 pins the line as it is.

**Follow-ups, proposals only.**

- **F-1.** `dv_verdicts` could stop at its third `unsplit` as it does at the
  other two. That would also remove the four bash errors on stderr (`lib.sh`
  lines 2121 to 2124). Cosmetic once this story is in.

**Checklist items, settled by the orchestrator (2026-12-29).**

- **The gate that would fail if this broke:** every gate in this repository is
  unconfigured, so no gate reads it. The `boundaries` suite does, and CI runs
  it on the pull request. `required_gates` stays empty.
- No epic, so no done-when to check; no export changes signature, so no
  callers to list.
- Q-1 and Q-2 were reported to the user with the assumed answers on
  2026-12-29; the user started the story without objecting, so both stand.
