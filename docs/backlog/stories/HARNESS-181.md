---
id: HARNESS-181
title: check-boundaries.sh judges no deferred verification once it has said it could not split the section
slug: check-boundaries-sh-judges-no-deferred-v
epic: 
type: fix
status: done
phase: DONE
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

*Result (GATES, 2026-12-29), run by the orchestrator in a throwaway clone at
`99563ff`: as predicted, those three and no other.*

    mutate: scripts/check-boundaries.sh (1 line changed by s/; dv=""; break ;;$/ ;;/)
    FAIL HARNESS-181 AC-1: a section that could not be split gets the split refusal and no verdict on any entry
    FAIL HARNESS-181 AC-2 (a): the splitter's awk writes every entry, prints every id and exits 2: the split refusal and nothing else
    FAIL HARNESS-181 AC-2 (b): the splitter's awk writes and prints nothing and exits 2: the split refusal and nothing else
    boundaries: 816 passed, 3 failed
    mutate: command exited 1; restored (verified byte-for-byte)

**DV-2. The reading itself taken away.** With block 3h given no verdicts at
all, the five assertions that passed on arrival **must** fail: the two status
assertions of AC-2, its control, and both of AC-3's. This is the wrong fix that
silences too much. RED has the code to run it on, and may, to check its
needles; the record is taken on the tree GREEN leaves. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/^dv="$(dv_verdicts "$sfile")"$/dv=""/' -- bash scripts/selftest.sh boundaries`
Expected: all eight of this story's assertions fail, and many of HARNESS-175's
and HARNESS-180's with them; only the five named are the condition. Paste
those, not the whole list.

*Result (GATES, 2026-12-29), run by the orchestrator in a second clone at
`99563ff`: as predicted. All eight of this story's assertions fail; the five
the condition names are below. The other 58 failures are older assertions on
the same section.*

    mutate: scripts/check-boundaries.sh (1 line changed by s/^dv="$(dv_verdicts "$sfile")"$/dv=""/)
    FAIL HARNESS-181 AC-2 control: with the stand-in awk doing the splitter's work and exiting 0, both entries are judged and complete
    FAIL HARNESS-181 AC-2 (a): and that is what fails the run
    FAIL HARNESS-181 AC-2 (b): and that is what fails the run
    FAIL HARNESS-181 AC-3: in a section that can be split, an entry with no owner and no result is refused for both, and the complete one for neither
    FAIL HARNESS-181 AC-3: and that is what fails the run
    boundaries: 753 passed, 66 failed
    mutate: command exited 1; restored (verified byte-for-byte)

**DV-3. A real story file.** On this story's own branch, with the heading of
DV-2 in this file given a 300-digit number, `check-boundaries.sh` **must**
print the split refusal for HARNESS-181 and no other line that holds
`## Deferred verifications`. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-181.md "s/^\*\*DV-2\./**DV-$(printf '%0300d' 0 | tr 0 9)./" -- bash scripts/check-boundaries.sh main`
Other refusals may stand beside it while the story is unfinished; they are not
the condition. The same probe on HARNESS-180's file was run at planning, in a
clone: three such lines on today's script, one with C-3 in place (Notes).

*Result (GATES, 2026-12-29), run by the orchestrator in a clone at `99563ff`:
as predicted. One line of the output holds the section's name. The refusal of
the phase is there because the commit said GREEN. The 300 nines and the paths
are shortened.*

    mutate: docs/backlog/stories/HARNESS-181.md (1 line changed by s/^\*\*DV-2\./**DV-<300 nines>./)
    FAIL  story HARNESS-181 is in phase 'GREEN'; a PR should be opened from REVIEW or DONE
    ok    ## Handoff is filled in
    awk: fatal: cannot redirect to `.../check-boundaries/dv-1363.DV-<300 nines>
    FAIL  story HARNESS-181: could not split ## Deferred verifications into its entries
    mutate: command exited 1; restored (verified byte-for-byte)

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
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion or C-2 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way. Verdict (2026-12-29): holds. No amendment, no return to RED, and the one DIFF-REVIEW finding was a nice-to-have about a test file, not a criterion or C-2.
- RED (2026-12-29): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the test diff and checked its three attested runs: all `fresh`, none run again.
- GREEN (2026-12-29): `feature-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the diff and checked its three attested runs: all `fresh`, exit 0, none run again.
- DIFF-REVIEW round 1 (2026-12-29): `lead-po` on `opus` by explicit override, a departure from the plan (`fable`): the account's Fable limit was reached and the user, asked, chose Opus. Resolved Opus 5.6 (`claude-opus-5-6`). What it changes: plan, code and review all come from one model. Success condition: it holds if CI and the user's review of the pull request find no defect in the change; one found there counts against it. Verdict (2026-12-29): holds. CI passed on e897c58 and the user merged PR 271 with no comment or review.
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

Suite level: each criterion is what one script prints and how it exits. Eight
assertions in `boundaries`, every expected line read out of the suite's own
helpers (`DV_OWNED`, `dv_done`, `dv_no_owner`, `dv_no_result`) or, for the split
refusal, the line HARNESS-180 already pins. No existing assertion was changed.

| AC | Assertion | In RED |
|---|---|---|
| AC-1 | `HARNESS-181 AC-1: a section that could not be split gets the split refusal and no verdict on any entry` | red |
| AC-2 control | `HARNESS-181 AC-2 control: with the stand-in awk doing the splitter's work and exiting 0, both entries are judged and complete` | passes |
| AC-2 (a) | `HARNESS-181 AC-2 (a): the splitter's awk writes every entry, prints every id and exits 2: the split refusal and nothing else` | red |
| AC-2 (a) | `HARNESS-181 AC-2 (a): and that is what fails the run` | passes |
| AC-2 (b) | `HARNESS-181 AC-2 (b): the splitter's awk writes and prints nothing and exits 2: the split refusal and nothing else` | red |
| AC-2 (b) | `HARNESS-181 AC-2 (b): and that is what fails the run` | passes |
| AC-3 | `HARNESS-181 AC-3: in a section that can be split, an entry with no owner and no result is refused for both, and the complete one for neither` | passes |
| AC-3 | `HARNESS-181 AC-3: and that is what fails the run` | passes |

AC-1 reads the run HARNESS-180's AC-3 already makes; the others add four runs.
Floor (C-5): `boundaries` 811 -> 819, in `floors.conf` and `floors.test.sh`.

## Handoff: RED -> GREEN

**RED (2026-12-29)** by `test-developer`, dispatched on `opus`, resolved Opus
5.6 (`claude-opus-5-6`). No Contract block was amended: every mechanism C-2 to
C-4 names was observed to hold.

**Run the tests:**

    bash scripts/selftest.sh boundaries
    bash scripts/selftest.sh floors

`boundaries` took 17 minutes here, `floors` 5 seconds.

**The failures**, from the attested log. The 300 nines are shortened to
`<300 nines>` and the two long FAIL lines are cut at `[...]`; the rest is
verbatim.

    FAIL HARNESS-181 AC-1: a section that could not be split gets the split refusal and no verdict on any entry
         expected: FAIL  story T-1: could not split ## Deferred verifications into its entries
         actual:   FAIL  story T-1: could not split ## Deferred verifications into its entries
         FAIL  story T-1: ## Deferred verifications: DV-<300 nines> does not declare an owner. Write 'Owner: GATES' (or RED, GREEN, REVIEW) in that en [...]
         FAIL  story T-1: ## Deferred verifications: DV-<300 nines> has no result and no waiver. What counts as a result is the shape, not the words:  [...]
    FAIL HARNESS-181 AC-2 (a): the splitter's awk writes every entry, prints every id and exits 2: the split refusal and nothing else
         expected: FAIL  story T-1: could not split ## Deferred verifications into its entries
         actual:   FAIL  story T-1: could not split ## Deferred verifications into its entries
         ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries a result or a waiver for each of its 2 entries
    FAIL HARNESS-181 AC-2 (b): the splitter's awk writes and prints nothing and exits 2: the split refusal and nothing else
         expected: FAIL  story T-1: could not split ## Deferred verifications into its entries
         actual:   FAIL  story T-1: could not split ## Deferred verifications into its entries
         ok    ## Deferred verifications names the phase that owns each entry
         ok    ## Deferred verifications carries its result
    boundaries: 816 passed, 3 failed
    FAIL boundaries  did 816 units of work, below the floor of 819 in .claude/tests/floors.conf
    assertion floors: 0 of 1 suite(s) met their declared floor.
    1 of 1 harness suite(s) FAILED.

**Why this is the right failure.** Each of the three expects one line, gets that
line, and then gets the two lines the criterion says must not be there: two
false refusals for AC-1, two `ok` lines for AC-2 (a) and (b). The stand-in `awk`
did its work, since the split refusal is there in (a) and (b) and absent in the
control. Nothing failed at a helper, a fixture or an exit status.

**Attested runs**, all on one tree:

    command:  bash scripts/selftest.sh boundaries
    tree:     2256ba1cc5ad908c8987dc53b31a8c35010c76c4
    exit:     1
    duration: 1015s
    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261229T182614Z.1656.log

    command:  bash scripts/selftest.sh floors
    tree:     2256ba1cc5ad908c8987dc53b31a8c35010c76c4
    exit:     0
    duration: 5s
    last:     1 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261229T182600Z.17899.log

    command:  bash scripts/gates.sh --fast
    tree:     2256ba1cc5ad908c8987dc53b31a8c35010c76c4
    exit:     0
    duration: 1s
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261229T182606Z.18324.log


`gates.sh --fast` is green because every gate here is unconfigured; it judges
nothing in this story. Run once each, not attested, on the same tree: `sigpipe`
91 passed, `grep-count` 38 passed, `shipped-docs` 27 passed, none failed.

**Files touched**

| File | What | AC |
|---|---|---|
| `.claude/tests/boundaries.test.sh` | eight assertions, `UNSPLIT`, `h181_run`; the comment over `unsplit_said` reworded (C-4) | AC-1, AC-2, AC-3 |
| `.claude/tests/floors.conf` | `boundaries` 811 -> 819, and a paragraph | floor, C-5 |
| `.claude/tests/floors.test.sh` | the same number in its table | floor, C-5 |

**What the tests pin.** The lines of `bash scripts/check-boundaries.sh main` that
hold `## Deferred verifications`, whole and in order, and the exit status with no
other FAIL line beside it. The stand-in recognises the splitter's call by an
argument `out=<path>/dv-<pid>`: rename that variable or that file in `lib.sh` and
it no longer intercepts. `lib.sh` is not written by this story.

**What they do not pin.** How block 3h stops: C-3's `dv=""; break` or anything
else. `check-boundaries.sh` must keep its 1339 lines whatever is chosen, because
`sigpipe.test.sh` line 579 holds `check-boundaries.sh:705`. Stderr is not
pinned, so the "File name too long" lines may stay.

**Passing on arrival: five.** The AC-2 control, the two AC-2 status assertions,
and both of AC-3's. DV-2 is what earns them, and it is owned by GATES. **RED
declines DV-1, DV-2 and DV-3**: none was run as the section words it, and no
result is claimed for any. DV-1 and DV-3 need GREEN's change.

**Control values, a claim until GATES measures them.** Taken in a scratch script
outside the repository: the suite's preamble, HARNESS-180's block and this
story's, over a fixture given a scratch copy of `check-boundaries.sh`.

| Assertion | Today | With C-3 | With C-3 and DV-2's expression |
|---|---|---|---|
| AC-1, lines | 3 lines, red | 1 line, passes | no line, red |
| AC-2 control, lines | the 2 `ok` lines, passes | the same, passes | no line, red |
| AC-2 (a), lines | 3 lines, red | 1 line, passes | no line, red |
| AC-2 (a), status | 1, passes | 1, passes | 0, red |
| AC-2 (b), lines | 3 lines, red | 1 line, passes | no line, red |
| AC-2 (b), status | 1, passes | 1, passes | 0, red |
| AC-3, lines | the 2 refusals, passes | the same, passes | no line, red |
| AC-3, status | 1, passes | 1, passes | 0, red |

HARNESS-180's two assertions on the split pass in the first two columns.

**For GREEN**

- Expect `boundaries: 819 passed, 0 failed`. Until then `boundaries` passes 816
  and sits 3 below its floor, so the runner's floor check complains too.
- Lines were added to `boundaries.test.sh` from line 2597 on. No suite, script or
  doc that is still live names a line of that file; `sigpipe`'s pinned numbers
  are all in `scripts/` and none moved.
- Editing any gated file voids the attested runs above; `docs/` does not count.
- mawk was not run here. CI's Linux job is the first run on it.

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

### Round 1

Resolved model: Opus 5.6 (`claude-opus-5-6`), by explicit override. The DIFF-REVIEW row plans `fable`. Reviewed `c24c239...99563ff`.

What this change does: when the entries under `## Deferred verifications` cannot be separated, `check-boundaries.sh` now prints only that refusal and still exits 1. Before, it also printed verdicts, false refusals or false `ok` lines, about entries it had not read properly. The rest of the diff is eight assertions, the raised test floor and release 196.

**Nice to have**

1. **The same refusal text is written twice, three lines apart** (`.claude/tests/boundaries.test.sh:2599-2601`)
   - **What this is:** `UNSPLIT` is the new variable that holds the refusal line. `unsplit_said`, just below it, is HARNESS-180's helper that counts that same line.
   - **Problem:** The helper still spells the line out instead of using the variable. Rewording the refusal and updating only one copy leaves the other tests red until the second copy is found.
   - **Fix:** In `unsplit_said`, write `-v l="$UNSPLIT"`, in `.claude/tests/boundaries.test.sh`. No assertion changes.
   - **If we skip it:** Nothing breaks. It is one extra edit if the words ever change.
   - **Route:** RED

What was checked, with no finding:

- **Nothing after `unsplit` is reachable.** All three places in `dv_verdicts` that print `unsplit` print it before any other record. So `break` leaves `dv_n` at 0 and the second loop is not entered. `dv=""` gives the third loop one empty line, which it skips. Both halves are needed: with `break` alone AC-2 (b) fails, and with `dv=""` alone AC-1 and AC-2 (a) fail (run on mawk).
- **No refusal is hidden in a run that exits 0.** `problem` sets `fail=1` before the `break`. The loop reads a here-string, so it is not a subshell and the value survives to `exit $fail`. An omission hidden by the stop is in a run that is already refused.
- **Nothing later reads the variables.** Every use of `dv`, `dv_n`, `dv_ok` and `dv_owner_ok` in the script is between lines 573 and 625.
- **C-2 holds, checked against `lib.sh` and by running `dv_verdicts` under mawk.**
  - With a 300-digit second entry that had an owner and a result, it was reported `unowned none`, and an unowned DV-3 below it was missing altogether.
  - With the scratch path replaced by a plain file, a complete DV-1 came back `unowned none`.
  - C-2 is slightly too broad in one respect: a single entry's "has a result" would still be true from a file cut short. The script prints no such per-entry line, so the conclusion stands: no refusal and no `ok` line after `unsplit` can be relied on.
- **The tests hold the criteria.** The assertions compare every line of the section, whole and in order, plus the exit status. With the defect put back, exactly AC-1, AC-2 (a) and AC-2 (b) went red, on both gawk and mawk.
- **The stand-in `awk`.** `-v out=` appears once in `scripts/` and `.claude/hooks/`, on the splitter's call, so only that call is intercepted. After the block, `PATH` resolves to the real `awk`, the stand-in directory is gone, the fixture's `git status` is clean and no scratch files are left. A run cut short is covered by the exit trap, because the stand-in is inside `$FIX/.git`.
- **Comments and docs.** Line 572 and the reworded test comment match what the script does. The `lib.sh` header ("what could still be read follows it") is still true of that function. `phase.sh` already stops at `unsplit`. The other mentions of the failed split are in earlier stories' files. `check-boundaries.sh` still has 1339 lines.

How it was run: the suite's preamble with only the HARNESS-180 AC-3 and HARNESS-181 blocks (10 assertions), in a copy outside the worktree.

| Where | awk | Result |
|---|---|---|
| Git Bash on Windows | its own `/usr/bin/awk` | 10 passed |
| WSL Ubuntu 24.04, bash 5.2.21 | gawk | 10 passed |
| WSL Ubuntu 24.04, bash 5.2.21 | mawk 1.3.4 20240123 | 10 passed |

WSL was stopped and I started it for this. The copy is deleted, and nothing was written in the worktree.

Not checked: bash 3.2 and macOS's own `awk` were not run; reading the new lines found nothing bash 3.2 lacks. The whole `boundaries` suite and the other suites were not run, as instructed.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-29T19:03:33Z
    commit: 9d0faf0 (working tree had uncommitted changes)
    tree:   1f2c980201f84a1f35eeccff2a4b98867b375bad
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

**Orchestrator's record, GATES (2026-12-29).**

- GATES (2026-12-29): GREEN's full gate run stands, tree 1f2c980201f84a1f35eeccff2a4b98867b375bad; not run again.
- Self-test left to CI at GATES → REVIEW (2026-12-29): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- Diff review round 1: `Verdict: Ship.` Its one nice-to-have (the refusal text spelled twice in `boundaries.test.sh`, lines 2599 and 2601) was not taken: it would cost a return to RED and a new `boundaries` run, and changes no assertion. Listed as F-2.
- **F-2 (proposal only).** `unsplit_said` could read `$UNSPLIT` instead of spelling the line again.
- CI on `e897c58` (2026-12-29): `selftest-windows` pass, 29m7s, `17 harness suite(s) passed.`, 17 of 38 selected, `boundaries: 819 passed, 0 failed` (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52597928079).
- CI on `e897c58`: `gates` pass, 3m47s, Linux, `38 harness suite(s) passed.` (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52597928072); `boundaries` pass, 6s (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52597928028).
