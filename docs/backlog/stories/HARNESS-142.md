---
id: HARNESS-142
title: plan.sh write's marker rule is pinned, and the template says the record is kept
slug: plan-sh-write-s-marker-rule-is-pinned-an
epic: 
type: fix
status: in-review
phase: REVIEW
branch: story/HARNESS-142-resolved-marker-pinned
depends_on: []      # none. HARNESS-139, whose diff review this closes, is DONE (merged as #231)
touches: [.claude/tests/plan.test.sh, .claude/tests/new-story.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, scripts/new-story.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the plan and new-story suites, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

HARNESS-139 (merged as #231, `57f3e5f`) made `bash scripts/plan.sh write <id>`
keep the lines recorded under `**Resolved:**` in a story's `## Model
guidance`. Its diff review, round 1, shipped it with two findings left open
(`docs/backlog/stories/HARNESS-139.md`, `## Diff review`). This story closes
both, and changes no behaviour of `plan.sh`.

**Finding 1: a rule of the record reader that no test holds.** HARNESS-139's
Contract C-2 says only the FIRST whole line `**Resolved:**` in the section is
the marker, and a later identical line is part of the record. In
`scripts/plan.sh` that is the `!marked &&` on line 393, inside `cmd_write`'s
`record_awk`:

    on && !marked && $0 == "**Resolved:**" { marked = 1; next }

Without `!marked &&`, a record of `- a`, `**Resolved:**`, `- b` loses its
middle line on every write, exit 0, success line printed. Re-measured for
this story, 2026-12-06, on this branch at `f111d6d`, Windows host: with those
ten characters removed the `plan` suite does not notice.

    $ bash scripts/mutate.sh scripts/plan.sh 's/!marked && //' -- bash scripts/selftest.sh plan
    plan: 311 passed, 0 failed
    === mutate: command exited 0; restored (verified byte-for-byte against /d/adh-HARNESS-142/.claude/state/mutations/scripts_plan.sh.20261207T053328Z.1214.bak) ===

So the code is right today and nothing stops a later edit to the reader from
deleting a recorded line again, silently.

**Finding 2: the story template still describes the old write.** The comment
`scripts/new-story.sh` puts under `## Model guidance` in every new story
(lines 176 to 180) says of the write "it replaces the section rather than
appending to it", and (lines 186 to 187) tells the author to add the resolved
models by hand without saying where. Since HARNESS-139 the plan above the
marker is replaced and the lines under it are kept, and text written by hand
ABOVE the marker is still replaced (HARNESS-139, Out of scope). A reader of
the template today may back a record up and restore it needlessly, or write a
departure where the next run deletes it.

**The gate that judges it.** No gate in `project.conf` is configured in this
repository. The artifact is judged by two harness suites,
`bash scripts/selftest.sh plan` and `bash scripts/selftest.sh new-story`,
which CI runs with every other suite on the PR; `required_gates` is empty for
that reason, as it was for HARNESS-139.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

The **marker**, the **placeholder** and the **record** mean what HARNESS-139's
Contract C-2 says, restated in Contract C-1 below: the marker is the first
line of the story's `## Model guidance` section that is exactly
`**Resolved:**`; the placeholder is the three-line HTML comment
`plan.sh write` renders beneath it; the record is what the section holds
after the marker and the placeholder, to the end of the section.

- **AC-1** — Given a story whose `## Model guidance` was rendered by
  `plan.sh write` and whose record then holds, in this order, a dispatch
  line, a line that is exactly `**Resolved:**`, and a second dispatch line,
  when `bash scripts/plan.sh write <id>` runs, then it exits 0 and the story
  file is byte-identical to the file before the write: both whole-line
  `**Resolved:**` lines are still there, and the second is still between the
  two dispatch lines.
  *Control:* the record reader with its first-marker-only rule removed (the
  `!marked &&` of `scripts/plan.sh` line 393) drops the second
  `**Resolved:**` line, so the file differs and this criterion's assertion
  must go red. It passes on arrival, because the code is already right;
  Deferred verifications DV-1 is where it is seen red.
  *Judged by:* `bash scripts/selftest.sh plan`.
- **AC-2** — Given a story just created by `bash scripts/new-story.sh`, when
  its `## Model guidance` comment is read, then (a) it says that on every run
  of `plan.sh write` the plan above `**Resolved:**` is replaced and the lines
  under `**Resolved:**` are kept; (b) it says that what the author adds by
  hand goes under `**Resolved:**`; and (c) no line of the generated story
  contains the words `it replaces the section`. The exact lines are Contract
  C-3.
  *Judged by:* `bash scripts/selftest.sh new-story`.

## Contract

<!-- Written by the Lead PO BEFORE RED, and AMENDABLE BY RED IN PLACE with a
     reason - GREEN then builds what the amended block says. This is where "RED
     tested one shape and GREEN built another" is prevented, and it is not the
     acceptance criteria: the criteria are frozen and change only through
     ## Amendments; this is a working agreement RED is expected to sharpen.
     One block per thing the story touches:
       * the files it WRITES, on one line at column 0 that starts
         `**Writes:**`, each path backticked and repository-relative:
           **Writes:** `src/core/world.ts`, `tests/world.test.ts`
         `bash scripts/plan.sh conflicts` compares it with `touches:` and prints
         DRIFT for a written file `touches:` does not cover. Without the line
         there is no DRIFT at all, and files the prose merely cites never count
       * module paths and exported names, exactly
       * exact signatures, and the types the assertions will destructure
       * THE SEMANTICS BEHIND EACH NUMBER - not clamp(latitude) but "latitude
         clamps at +/-85, and dragging DOWN brings the north into view". One
         sentence per number settles a sign error in one line
       * the accessible markup for anything user-facing: roles, labels, what is
         a sibling of what
       * the oracle partition of the criteria (settled / oracle-free /
         mechanical - see story-authoring)
       * baseline measurements the story may read out rather than re-derive,
         each with what it was measured on
       * TEST-ONLY DEPENDENCIES this story is likely to need, by name. RED
         may add them itself, but only inside the dev block - so a library
         production will ALSO use is a GREEN change and is better decided
         here than discovered mid-phase. Where the ecosystem has no dev
         block at all (go.mod, requirements.txt, *.csproj), RED cannot
         declare one and the phase round trip is yours to plan for
       * FOR EVERY EXISTING EXPORT WHOSE SIGNATURE THIS STORY CHANGES: every
         caller, source and test, grep-listed here before dispatch. RED cannot
         find these itself - the old signature still exists during RED, so a
         caller of it still compiles and is absent from RED's typecheck. One
         such file went missing and took 25 tests with it, silently, at GREEN. -->

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says. The acceptance criteria are not amendable this way.

**Writes:** `.claude/tests/plan.test.sh`, `.claude/tests/new-story.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `scripts/new-story.sh`, `.claude/harness/VERSION`

**C-1. The terms, and what does not change.** Read from the story file as it
is before the write, inside the section from the first whole line
`## Model guidance` to the line before the next line beginning `## `, or the
end of the file (HARNESS-139 C-2, unchanged):

- **The marker**: the first line in that section that is exactly
  `**Resolved:**`. Whole line, column 0, nothing after it. A later line with
  the same text is not a second marker; it is part of the record.
- **The placeholder**: the three comment lines `cmd_write` renders after the
  marker.
- **The record**: the lines after the marker, less the blank lines at the
  front, the placeholder and the blank lines after it; every line left,
  through the last line of the section.

**`scripts/plan.sh` is not written by this story.** It is mutated once,
through `scripts/mutate.sh`, which restores it and verifies the restore
(DV-1), and that is all. It is therefore absent from `**Writes:**` and from
`touches:`. No function, signature, exit code or message of `plan.sh`
changes, so there is no caller list.

**C-2. The `plan` assertion (AC-1). RED writes it.** Exactly ONE `assert_eq`,
in `.claude/tests/plan.test.sh`, at the end of the describe
`"HARNESS-139: write keeps the lines already recorded under Resolved"` (after
the AC-5 assertion on T-64, line 1070-1071 at `f111d6d`, and before the rule
line that opens the HARNESS-051 describe). It uses that describe's helpers
and variables as they are (`H139`, `REC_1`, `REC_2`, `rendered_with_record`,
`identical`); none of them is changed.

- **The fixture.** A record file of four lines: `$REC_1`, the line
  `**Resolved:**`, `$REC_2`, and the blank line the orchestrator leaves
  before the next heading. `rendered_with_record <id> middle <record-file>
  <before-file>` builds the story the way the orchestrator does (a stale
  section, one write, the record put directly after the placeholder's last
  line) and keeps a copy of it. The id is the next free fixture id; `T-65`
  is free at `f111d6d` (the file uses T-1 to T-64 and T-99).
- **The assertion.** After `plan write <id>`, one value of three parts
  joined with `/`, expected `identical/0/2`: the story compared with the
  copy taken before the write (`identical`), the write's exit status, and
  the number of whole lines of the story that are exactly `**Resolved:**`
  (`grep -cxF`).
- **What each part is for.** `identical` is the criterion. `0` is its exit
  status. `2` is the fixture's own precondition, carried in the same
  assertion so the count stays at one: if the fixture were built without the
  second `**Resolved:**` line, `identical` would hold for nothing, and `2`
  would not.
- **What the mutant gives.** With `!marked &&` removed the second
  `**Resolved:**` line is dropped: `differs/0/1`.
- The assertion's name starts `HARNESS-142 AC-1:`.

**C-3. The template text (AC-2). GREEN writes it.** In `scripts/new-story.sh`,
inside the quoted `TEMPLATE` heredoc, the comment under `## Model guidance`.
Two places change and nothing else in the file does.

Lines 179 to 180 today:

         again after amending the contract; it replaces the section rather than
         appending to it.

become (same indent of five spaces, shown here with four more):

         again after amending the contract: the plan above `**Resolved:**` is
         replaced on every run, and the lines under `**Resolved:**` are kept.

Lines 186 to 188 today:

         What you add BY HAND is the other half - a departure from the plan, and
         the model each dispatch RESOLVED to. Make a departure falsifiable rather
         than folklore:

become:

         What you add BY HAND is the other half, and it goes UNDER `**Resolved:**`,
         where a later run keeps it - a departure from the plan, and the model each
         dispatch RESOLVED to. Make a departure falsifiable rather than folklore:

Two constraints on any amendment of this wording:

- **No line of the template may be exactly `**Resolved:**`.** Every mention
  is inline, inside a longer line. A whole-line `**Resolved:**` in the
  template would be the marker (C-1) the first time `plan.sh write` runs on a
  new story, and everything in the comment after it would be carried across
  as a record.
- **Every backtick span stays inside the quoted heredoc.** The existing
  assertion "every backtick span in the template survives into the story"
  reads the new spans too.

**C-4. The `new-story` assertion (AC-2). RED writes it.** Exactly ONE
`assert_eq`, in `.claude/tests/new-story.test.sh`, in a new describe placed
directly before `summary "new-story"`, reading the story the suite already
generates (`$STORY`). One value of four counts joined with `/`, expected
`1/1/1/0`:

1. whole lines of `$STORY` that are exactly the first new line of C-3's
   first pair (`grep -cxF`, leading spaces included);
2. whole lines that are exactly the second new line of that pair;
3. whole lines that are exactly the first new line of C-3's second group
   (the `UNDER` line);
4. lines that contain `it replaces the section` (`grep -cF`). Not `rather
   than appending`: in the template those words are split across lines 179
   and 180, so no line holds them and that count is 0 before and after.

Today's template gives `0/0/0/1`, so the assertion is red in RED for the
reason the criterion names, and nothing has to earn it. The first three
are whole lines, anchored, so a reflowed or half-written sentence does not
count. The fourth is an absence, which any text at all satisfies on its
own; it rides with three counts that only the new text satisfies. The
assertion's name starts `HARNESS-142 AC-2:`.

**C-5. The floors. RED writes them.** Two floors go up by exactly one each,
in the RED commit, in both files that hold them:

| Suite | Today | After | `floors.conf` | `floors.test.sh` |
|---|---|---|---|---|
| `plan` | 311 | 312 | line 59, `floor \| plan          \| 311` | line 161, `plan 311` |
| `new-story` | 79 | 80 | line 56, `floor \| new-story     \| 79` | line 158, `new-story 79` |

Both numbers of the "today" column were measured for this story, 2026-12-06,
at `f111d6d`, Windows host: `new-story: 79 passed, 0 failed` on the tree as
it is, and `plan: 311 passed, 0 failed` under the DV-1 mutant, which executes
the same assertions. RED adds a dated comment at the end of `floors.conf`,
as HARNESS-139 left its own, with the counts it measured. Expected in RED:
`plan: 312 passed, 0 failed` and `new-story: 79 passed, 1 failed` (80
executed). `selftest.sh` counts passes against the floor, so `new-story`
sits one below its floor until GREEN lands; that is the RED, not a
regression. No other floor moves.

**C-6. The release. GREEN writes it.** `.claude/harness/VERSION` is
`160 (2026-12-06)` on `main` at `f111d6d`. This story makes it one above
whatever `main` holds when the PR merges, with the real calendar date of the
bump in brackets: `161 (<date>)` if nothing else lands first. Other sessions
bump the same line, so the number is re-read from `main` at GREEN and again
if `main` is merged in before REVIEW.

**C-7. What CI's commit check asks of this diff.** Read off
`scripts/check-boundaries.sh` and `scripts/classify.sh` at `f111d6d`: every
path in `**Writes:**` classifies as `harness`, none as `source` or `test`.

- Block 3a (source arrives with tests, or with a scaffold inventory) counts
  0 source files and passes; no `## Scaffold inventory` is owed, for a `fix`
  or for any other type.
- Block 3a-bis (a harness change bumps VERSION) does not run on a story
  branch. C-6 is the harness's own convention and HARNESS-139's precedent,
  not something CI enforces here.
- The lock permits `harness` paths in every phase, so nothing about the
  phase forces the order below. The roles do: tests and floors in RED by the
  Test Developer, `new-story.sh` and VERSION in GREEN by the Feature
  Developer.
- What CI does hold this story to: the criteria unchanged since PLANNED,
  DV-1 carrying a pasted result at REVIEW, and the gate record matching the
  tree.

**The reword gets a test even though CI would not demand one.** What
`new-story.sh` prints into every new story is that script's behaviour, and
the law is no change to it without a failing test that asked for it. It also
gives RED one assertion that is red on its own, beside one that has to be
earned.

**C-8. The oracle partition.** Both criteria are **mechanical**: bytes in a
file and whole lines counted. Pin them exactly as C-2 and C-4 say; there is
no metric to invent and no number to calibrate.

**C-9. No new dependency.** bash, awk, grep, cmp and coreutils, as
`rules.md`, "Portability" requires.

## Deferred verifications

<!-- REQUIRED when a verification this story depends on provably cannot run in
     the phase that wants it; omit the section otherwise. Written by the Lead PO
     at PLANNED, and the phase that owns it pastes the result in.
     The case this exists for: a negative control for a round trip, a threshold
     or a codec has to break the real implementation to mean anything, and in
     RED there is no implementation to break. RED naming the control and saying
     it could not run it is the honest answer; RED claiming a verification it
     did not do is the failure. One block per entry:
       * what it verifies, as a falsifiable condition - "with one field dropped
         from the encoder, AC-1's property test MUST fail"
       * why the phase that wants it cannot run it
       * THE PHASE THAT OWNS IT, declared as `Owner: GATES` (or RED, GREEN,
         REVIEW). check-boundaries.sh refuses a PR
         whose block names no phase
       * the RESULT, pasted, once that phase runs it: what was mutated, what
         failed, and that the file was restored - or the word WAIVED with the
         reason. check-boundaries.sh refuses a PR that has neither. A result
         counts only as a block: a line beginning with three backticks or
         three tildes (a fence), or a line indented by exactly four spaces.
         Prose does not count, nor inline code in backticks, nor a tab, nor
         anything inside an HTML comment
     Schedule it into GATES rather than RED where you can: source is writable
     there, and a story that bounced back to RED mid-cycle gets its corrected
     assertions earned by the same mutation, for free. How many entries is the
     budget in rules.md, `Mutation work per story`: by default ONE
     "defect put back" entry for the story's central claim, run against the one
     suite that holds its assertion. A format or codec story may add one wrong VALUE
     mutation - a codec that is uniformly wrong round-trips through itself
     perfectly. Exhaustive earning of assertions that passed on arrival is not
     an entry here; it goes to `/audit-mutations`. -->

The budget is `rules.md`, "Mutation work per story". This story owes exactly
one mutation, and it is two of the budget's lines at once: it earns the one
assertion written against code that already exists (AC-1's), and it is the
story's "defect put back", because the defect this story exists to make
impossible is the reader losing its first-marker-only rule. Nothing more is
owed: AC-2's assertion is red in RED by itself (C-4), and no rule over the
tree changes, so there is no probe against a real line of it.

**DV-1. The marker rule removed.** With `!marked && ` deleted from
`scripts/plan.sh` line 393, so that every whole-line `**Resolved:**` in the
section is treated as a marker and dropped, the `HARNESS-142 AC-1`
assertion **must** go red, with `differs/0/1` where `identical/0/2` is
expected, and no other assertion of the suite may. The run, verbatim, is
`bash scripts/mutate.sh scripts/plan.sh 's/!marked && //' -- bash scripts/selftest.sh plan`.

The expression matches exactly one line of `scripts/plan.sh` at `f111d6d`
(`grep -c '!marked && ' scripts/plan.sh` prints 1; line 393), and was run
once at PLANNED, before the assertion existed, to measure the gap: 1 line
changed, `plan: 311 passed, 0 failed`, restore verified (Context). Expected
once the assertion exists: `plan: 311 passed, 1 failed`, the one failure
being `HARNESS-142 AC-1`, and the suite one below its new floor of 312.

This section is normally for a control the phase that wants it cannot run.
This one can run in RED: the code it mutates has existed since HARNESS-139,
and `mutate.sh` is allowed in every phase. It is written here because this
is the section whose pasted result `check-boundaries.sh` demands at REVIEW;
`## Regressions` is for a return to RED, which this is not (Notes). What is
pasted under this entry: the `=== mutate:` header with the changed line, the
`FAIL` line, the suite's count line and `mutate.sh`'s restore line, in a
fenced block. If the run shows anything else - no failure, or a second one -
RED stops and reports it rather than adjusting the assertion. **Owner: RED.**

**Result** (RED, 2026-12-07, Windows host, local, `test-developer` on Opus
5.5; tree with the AC-1 assertion and the raised floors). Exactly the
expected run: one line changed, one failure, the AC-1 assertion, with
`differs/0/1`; `plan: 311 passed, 1 failed`; restore verified. The other
two `FAIL` lines of the run are the floor check and the suite verdict,
both consequences of the one failure. `bash scripts/mutate.sh --check`
afterwards: `mutate: no stranded mutation; nothing of a previous run is in
the tree.`

```
=== mutate: scripts/plan.sh (1 line(s) changed by s/!marked && //) ===
  393 -     on && !marked && $0 == "**Resolved:**" { marked = 1; next }
  393 +     on && $0 == "**Resolved:**" { marked = 1; next }

=== mutate: running bash scripts/selftest.sh plan ===
...
  HARNESS-139: write keeps the lines already recorded under Resolved
    FAIL HARNESS-142 AC-1: a second whole-line Resolved in the record is kept - the write leaves the story byte-identical, exit 0, both Resolved lines there
         expected: identical/0/2
         actual:   differs/0/1
...
plan: 311 passed, 1 failed
FAIL plan  did 311 units of work, below the floor of 312 in .claude/tests/floors.conf

assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-142/.claude/state/mutations/scripts_plan.sh.20261207T055137Z.1489.bak) ===
  393:     on && !marked && $0 == "**Resolved:**" { marked = 1; next }
```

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

Planned by `bash scripts/plan.sh write HARNESS-142` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-06; no override reported. Planned by `/plan-story` as a single story. Oracle partition for RED's brief: both criteria are mechanical (Contract C-8).
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-07; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-07; no override reported.
- DIFF-REVIEW, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-07; no override reported. Round 1, Ship, no findings.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **Any change to `scripts/plan.sh`.** Its behaviour is right and stays as
  it is: not the reader, not the comment above `cmd_write`, not a message.
  If DV-1 shows the code is wrong after all, that is a finding to report,
  not a line to fix here.
- **The template comment already in existing stories.** The first
  `plan.sh write` on a story replaces the comment, so of the 141 earlier
  stories one still holds the old sentence as template text (HARNESS-064,
  closed; `grep -l` 2026-12-06) and HARNESS-139 quotes it as evidence.
  Neither is edited.
- **The rest of the template.** Only the five lines C-3 names. No other
  section's comment, and no other sentence of this one.
- **More assertions on the record reader.** One fixture, one assertion. A
  marker with trailing spaces, a marker inside a fence, CRLF stories and
  other awks were looked at by HARNESS-139's diff review and are not pinned
  here; exhaustive earning belongs to `/audit-mutations`.
- **Other follow-ups from HARNESS-139.** Its review left two findings and
  this closes those two. Text written by hand above the marker is still
  replaced, as HARNESS-139's own Out of scope says.
- **`rules.md`, `CLAUDE.md`, the commands, the agents and the skills.**
  None of them says the write replaces the record (`grep -rn "replaces the
  section" .claude scripts`, 2026-12-06: `scripts/new-story.sh` line 179 and
  one comment in `.claude/tests/plan.test.sh`, line 551, about the splice
  when the heading is absent, which is still true).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Two assertions, both mechanical (C-8), both at the suite level the
behaviour already lives at (the harness's bash suites run the real scripts in
a fixture tree; there is nothing lower to test).

| Test | File | Level | AC | Red how |
|---|---|---|---|---|
| `HARNESS-142 AC-1: a second whole-line Resolved in the record is kept - the write leaves the story byte-identical, exit 0, both Resolved lines there` | `.claude/tests/plan.test.sh`, end of the HARNESS-139 describe, fixture T-65 | suite (real `plan.sh write` on a fixture story) | AC-1 | passes on arrival; earned by DV-1 (`differs/0/1`) |
| `HARNESS-142 AC-2: a new story's Model guidance comment says the plan above Resolved is replaced, the lines under it kept, hand-written lines go under it - and no line says the write replaces the section` | `.claude/tests/new-story.test.sh`, new describe before `summary "new-story"` | suite (real `new-story.sh` output, `$STORY`) | AC-2 (a), (b), (c) | red today, `0/0/0/1` |

AC-1's value is C-2's three parts: `cmp` of the story against its copy from
before the write, the exit status, and `grep -cxF '**Resolved:**'`. AC-2's is
C-4's four counts: three anchored whole lines of C-3 (five-space indent
included) and `grep -cF 'it replaces the section'`. Floors per C-5. Nothing
else is pinned (Out of scope).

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

Written by `test-developer`, dispatched as Opus 5.5 (`claude-opus-5-5`), no
override reported, 2026-12-07. All timings and runs below are local, Windows
host; none from CI.

**Commands.** `bash scripts/selftest.sh new-story` (AC-2, the red one) and
`bash scripts/selftest.sh plan` (AC-1, green and earned). Floors:
`bash scripts/selftest.sh floors`. No gate is configured in this repository
(`BOOTSTRAPPED=no`); the suites are the tests.

**Attested runs**, all on tree `2a737d75a982ee5b0d0b532ea8e7aeae33b786eb`
(`attest.sh check -- <words>` should report each fresh):

| Command | `last:` | Count line | Log |
|---|---|---|---|
| `bash scripts/selftest.sh plan` | `1 harness suite(s) passed.` | `plan: 312 passed, 0 failed` (363 s) | `.claude/state/attest-logs/20261207T055753Z.34244.log` |
| `bash scripts/selftest.sh new-story` | `1 of 1 harness suite(s) FAILED.` | `new-story: 79 passed, 1 failed` | `.claude/state/attest-logs/20261207T060358Z.66996.log` |
| `bash scripts/selftest.sh floors` | `1 harness suite(s) passed.` | `floors: 9 passed, 0 failed` | `.claude/state/attest-logs/20261207T060403Z.67373.log` |
| `bash scripts/gates.sh --fast` | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | - | `.claude/state/attest-logs/20261207T060408Z.67748.log` |

**The failure, verbatim** (from the new-story log):

```
  HARNESS-142 AC-2: the Model guidance comment says the record under Resolved is kept
    FAIL HARNESS-142 AC-2: a new story's Model guidance comment says the plan above Resolved is replaced, the lines under it kept, hand-written lines go under it - and no line says the write replaces the section
         expected: 1/1/1/0
         actual:   0/0/0/1

new-story: 79 passed, 1 failed
FAIL new-story  did 79 units of work, below the floor of 80 in .claude/tests/floors.conf
```

It is the right failure: the suite ran to the end (80 executed, every other
assertion green), and the actual value is exactly today's template - none of
the three new lines present, the old `it replaces the section` line present.
The floor line is the same one failure seen by the floor check.

**Tests, one line each.**

- `HARNESS-142 AC-1` (`plan.test.sh`, T-65): a record of dispatch line,
  whole-line `**Resolved:**`, dispatch line; after `plan write T-65` the story
  is byte-identical to before, exit 0, two whole `**Resolved:**` lines -
  `identical/0/2`. AC-1. **Passed on arrival**; earned by DV-1 (Result
  pasted there): with `!marked && ` removed it gave `differs/0/1`, the only
  failing assertion of the suite.
- `HARNESS-142 AC-2` (`new-story.test.sh`): counts in the generated story -
  first C-3 line, second C-3 line, the `UNDER` line (each `grep -cxF`, whole
  line with the five-space indent), and lines containing `it replaces the
  section` (`grep -cF`) - `1/1/1/0`. AC-2 (a), (b), (c). Red today.

**Files touched in RED:** `.claude/tests/plan.test.sh`,
`.claude/tests/new-story.test.sh`, `.claude/tests/floors.conf` (plan 312,
new-story 80, dated comment at the end), `.claude/tests/floors.test.sh`
(plan 312, new-story 80), this story (Test plan, DV-1 Result, Handoff).

**What GREEN must write - the shape the tests pin, as fact.**

1. `scripts/new-story.sh`, inside the quoted `TEMPLATE` heredoc, the
   `## Model guidance` comment, exactly C-3. These three lines must each
   appear as a whole line of the generated story, byte for byte (five leading
   spaces, backticks literal):

   ```
        again after amending the contract: the plan above `**Resolved:**` is
        replaced on every run, and the lines under `**Resolved:**` are kept.
        What you add BY HAND is the other half, and it goes UNDER `**Resolved:**`,
   ```

   (Each line above starts with exactly five spaces in new-story.sh; here they
   carry three more, the list item's indent.) The C-3 line after the `UNDER` line (`where a later run keeps
   it - a departure from the plan, and the model each`) and the unchanged
   `dispatch RESOLVED to. ...` line are C-3's text but are not asserted:
   write them as C-3 says. And no line of the template may contain `it
   replaces the section`. C-3's two constraints hold: no template line
   exactly `**Resolved:**` (it would become the marker), and every backtick
   span inside the quoted heredoc (the existing "every backtick span
   survives" assertion reads the new spans).
2. `.claude/harness/VERSION`: `161 (<date of the bump>)` - `origin/main`
   holds `160 (2026-12-06)` as of 2026-12-07; re-read it at GREEN (C-6).

Not constrained by the tests: the VERSION line (no suite reads it), and the
wording of every line of the comment outside the three above. Nothing in
`scripts/plan.sh` changes (C-1, Out of scope).

**Negative controls.** There is one, and it was run against the real code,
not a stand-in:

| Control | Threshold | Expected | Measured (RED, local) |
|---|---|---|---|
| DV-1: `!marked && ` removed from `scripts/plan.sh` line 393 | AC-1 value must differ from `identical/0/2` | `differs/0/1`, the only failure, `plan: 311 passed, 1 failed` | `differs/0/1`, the only failing assertion, `plan: 311 passed, 1 failed`, restore verified |

AC-2 has no control of its own: its fourth count (an absence) rides with
three anchored presence counts that only the new text satisfies (C-4).

**Expected after GREEN:** `new-story: 80 passed, 0 failed`, `plan: 312
passed, 0 failed`, floors met. Nothing discovered changes the approach.

## Handoff: GREEN -> GATES

Written by `feature-developer`, running as Opus 5.5 (`claude-opus-5-5`), no
override, 2026-12-07. Local, Windows host.

**What changed.** `scripts/new-story.sh`: the two C-3 replacements in the
`## Model guidance` comment of the `TEMPLATE` heredoc, byte for byte, five-space
indent; nothing else. No template line is exactly `**Resolved:**` and none
holds `it replaces the section` (both `grep -c` 0). `.claude/harness/VERSION`:
`161 (2026-12-07)`; `origin/main` read `160 (2026-12-06)` at GREEN (C-6).
`scripts/plan.sh` untouched.

**Runs**, all on tree `50bdb0656af53be51d827b7fec93186d2ce4ce2a`, each
`attest.sh check` fresh:

| Command | exit | Count / verdict | Log |
|---|---|---|---|
| `bash scripts/selftest.sh new-story` | 0 | `new-story: 80 passed, 0 failed` (4 s) | `.claude/state/attest-logs/20261207T060540Z.328.log` |
| `bash scripts/selftest.sh plan` | 0 | `plan: 312 passed, 0 failed` (385 s) | `.claude/state/attest-logs/20261207T060549Z.1591.log` |
| `bash scripts/gates.sh` | 0 | `All required gates passed (0 ran, 7 unconfigured, 0 known).` | `.claude/state/attest-logs/20261207T061219Z.1214.log` |

`bash scripts/mutate.sh --check`: no stranded mutation.

**Negative control.** DV-1 was measured in RED against the real
`scripts/plan.sh`, which GREEN did not change, so RED's `differs/0/1` is a
measurement of the shipped module; not re-run here (rules.md mutation budget).
No gate added or changed, so `## Gate probes` owes nothing.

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

### Round 1 (2026-12-07)

Reviewer: fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. It wrote nothing in `D:/adh-HARNESS-142` and started no gates or self-test run there; every experiment ran in `git archive HEAD` copies under the session scratchpad. Pasted by the orchestrator as returned.

What this change does: it adds one test to `.claude/tests/plan.test.sh` pinning a rule `scripts/plan.sh write` already follows: only the first whole line `**Resolved:**` in a story's `## Model guidance` is the marker, and a later identical line is kept as part of the record. It rewords two places in the comment `scripts/new-story.sh` prints under `## Model guidance`, so a new story says the plan above `**Resolved:**` is replaced and the lines under it are kept, with one test in `.claude/tests/new-story.test.sh`. Two floors go up by one each and VERSION goes 160 to 161.

No findings.

What was checked, each by running it:

- **The new wording is true of `cmd_write`** (`scripts/plan.sh:373-456`), on stories built with `new-story.sh` in the copy: a record containing a second whole-line `**Resolved:**` is byte-identical after a re-write, exit 0; hand text above the marker after a write is gone after the next write ("the plan above is replaced" holds); a marker typed by hand into a never-written story keeps the text under it across the first write and the template comment is replaced; hand text under the template comment in a story with no marker yet is lost on the first write - as before this story, and the new comment tells the author to put it under `**Resolved:**`, so the wording is not false there.
- **No line of the template is exactly `**Resolved:**`**: `grep -cx` on `scripts/new-story.sh` and on a fresh story both print 0; the three mentions (lines 179, 180, 186) are inline.
- **Both new needles can fail.** AC-2 through `scripts/mutate.sh` in the copy: dropping the full stop on line 180 gives `1/0/1/0`; adding `it replaces the section` on line 181 gives `1/1/1/1`; each `new-story: 79 passed, 1 failed`, restore verified. AC-1 on a fixture of the reviewer's own with `!marked && ` removed: exit 0, file differs, one `**Resolved:**` left - the `differs/0/1` DV-1 records.
- **Suites at HEAD in the copy:** `plan: 312 passed, 0 failed`, `new-story: 80 passed, 0 failed`, `floors: 9 passed, 0 failed`, `grep-count: 38 passed, 0 failed`, `shipped-docs: 27 passed, 0 failed`; `check-grep-count.sh` and `check-sigpipe.sh` 0 findings over 70 shell files.
- **Floors agree:** both files say `new-story 80` and `plan 312`, matching executed counts.
- **Nothing pins what moved:** `scripts/new-story.sh` is 317 lines before and after, no suite pins a `new-story.sh:<line>`, no other test names the reworded sentences; `replaces the section` remains only at `.claude/tests/plan.test.sh:551`, about a different case (Out of scope).
- **Diff against the Contract:** changed files are exactly `**Writes:**` plus the story; `scripts/plan.sh` untouched; template lines are C-3's character for character; one `assert_eq` per test where C-2 and C-4 place it; VERSION one above 160 at `f111d6d`.

Noted, outside this diff and not a finding against it: hand text typed directly under the marker and above the placeholder is kept, but the next write leaves two copies of the three-line placeholder comment, one above the text and one below. It is stable after that and nothing is lost. That is `plan.sh`'s behaviour since HARNESS-139, out of scope here; the new comment makes that position a little more likely, so it is a candidate follow-up story.

Not checked: the full self-test and full gates (the orchestrator's), and whether remote `main` moved past VERSION 160 (no fetch).

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-07T06:12:20Z
    commit: 375813d (working tree had uncommitted changes)
    tree:   bfda0cffc7fbea9f5ccff2d08ca126008e49d936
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


- 2026-12-06, PLANNED. Planned by `/plan-story` as a single story, in the
  worktree `D:/adh-HARNESS-142` on `story/HARNESS-142-resolved-marker-pinned`
  (cut from `origin/main` at `f111d6d`; the `branch:` above was set by hand to
  that name, `new-story.sh` derived a longer one from the title). The id was
  checked free first: no `HARNESS-142` story on `origin/main` and no remote
  branch of that name.
- 2026-12-06, PLANNED. **Not already delivered.** The gap was re-measured
  before the criteria were written rather than taken from HARNESS-139's
  review: DV-1's command, on this tree, `plan: 311 passed, 0 failed` under
  the mutant, restore verified, `mutate.sh --check` clean afterwards. The
  same run gives the `plan` baseline of 311; `bash scripts/selftest.sh
  new-story` gave 79.
- 2026-12-06, PLANNED. **Why `fix` and not `chore`.** A `chore` is tooling
  with no behaviour change and may run under SCAFFOLD, with no RED. This
  story needs RED: one assertion has to be watched red against today's
  template (AC-2), and one has to be earned by a mutation (AC-1), and both
  are the Test Developer's work. What `new-story.sh` prints is wrong today
  and a test reproduces it, which is what `fix` means here. The `plan.sh`
  half fixes no behaviour; it is the regression test a fix would have left.
- 2026-12-06, PLANNED. **Why the reword has a test, and what that adds.**
  The dispatch brief left it to this plan. CI would pass without one (C-7).
  It has one because the template is a script's output and the suite for it
  already exists; the cost is one more file in `touches:`
  (`.claude/tests/new-story.test.sh`) and a second floor, `new-story` 79 to
  80.
- 2026-12-06, PLANNED. **Where the earning is recorded.** `rules.md` says a
  test written against existing code is earned by one mutation and the
  output pasted into `## Regressions`. That section's entries are returns to
  RED, each headed `R-<n>` with an adjudication record that
  `check-boundaries.sh` demands, and this story makes no return. So the
  result goes under DV-1, as HARNESS-139 did with its own on-arrival
  assertion (its DV-2), and RED's handoff names it. `## Regressions` stays
  empty unless the story really does come back to RED.
- 2026-12-06, PLANNED. Dates here are the host's local date (`date +%F`);
  `mutate.sh` stamps its backups in UTC, which is why the backup named in
  Context reads `20261207`.
- 2026-12-06, PLANNED. **A needle that could not fail, caught while
  planning.** The dispatch brief and HARNESS-139's review both quote the old
  sentence as "rather than appending". In `scripts/new-story.sh` those words
  break across lines 179 and 180, so a per-line count of them in a generated
  story is 0 today and 0 after the reword. AC-2 (c) and C-4 use
  `it replaces the section`, which is on line 179 alone (count 1 today).
- 2026-12-06, PLANNED. DV-1's command is written as inline code on a line of
  its own, not as an indented block: `check-boundaries.sh` counts any
  four-space block in `## Deferred verifications` as a pasted result, and an
  indented command there discharged the check before anything had run.
- 2026-12-07, RED (orchestrator). `attest.sh check` was `fresh` for all three of RED's runs on tree `2a737d7`: plan exit 0 (312 passed), new-story exit 1 (the one failure HARNESS-142 AC-2, `0/0/0/1`), `gates.sh --fast` exit 0. DV-1 is the handoff's one mutation and is pasted under it; no further mutation run.
- GATES (2026-12-07): GREEN's full gate run stands, tree bfda0cffc7fbea9f5ccff2d08ca126008e49d936; not run again. `attest.sh check -- bash scripts/gates.sh`: fresh, exit 0; `mutate.sh --check` clean; no DV is owned by GATES (DV-1 is RED's, result pasted).
- Self-test at GATES -> REVIEW (2026-12-07), `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, check `fresh`, tree `50bdb06`:

      selftest: --changed — 16 of 38 suite(s) selected: boundaries doctor floors grep-count host-load lib new-story phase plan policy security-audit selftest selftest-needed shipped-docs sigpipe worktree
      exit:     0
      duration: 899s
      last:     16 harness suite(s) passed.
