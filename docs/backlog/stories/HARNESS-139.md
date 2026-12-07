---
id: HARNESS-139
title: plan.sh write keeps the lines already recorded under Resolved
slug: plan-sh-write-keeps-the-lines-already-re
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-139-plan-write-keeps-resolved
depends_on: []      # none. It shares .claude/tests/floors.conf and .claude/harness/VERSION with HARNESS-135 and HARNESS-138 (and floors.test.sh with HARNESS-138): a collision touches: declares, not a dependency
touches: [scripts/plan.sh, .claude/tests/plan.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the plan suite, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

`bash scripts/plan.sh write <id>` re-renders a story's `## Model guidance`
from `.claude/harness/models.conf`. It replaces the whole section, and the
whole section includes the lines the orchestrator appended under
`**Resolved:**` after each dispatch: the record, by name, of the model each
dispatch actually ran on. `rules.md`, "The model each agent runs on", requires
that record ("`lead-po` records the resolved model of every dispatch, by name,
in the story"), and the same tool that the procedure tells the PO to re-run
after amending the contract deletes it.

**Observed.** 2026-12-03, HARNESS-135's second PLANNED pass: re-running
`plan.sh write HARNESS-135` dropped the 2026-11-25 PLANNED line, which was
restored by hand.

**Reproduced for this story**, 2026-12-03, on this branch at `196bacf`, on a
real story and then restored with `git checkout`:

    $ bash scripts/plan.sh write HARNESS-137
    wrote the model plan into docs/backlog/stories/HARNESS-137.md
    $ git diff --stat
     docs/backlog/stories/HARNESS-137.md | 9 ---------
     1 file changed, 9 deletions(-)

The nine deleted lines are the eight dispatch lines under `**Resolved:**`
(PLANNED to GATES) and the blank line that followed them. Nothing else in the
file moved, and the tool exited 0 and printed its success line.

**Why it does that.** `cmd_write` in `scripts/plan.sh` renders the section to
a temp file, ending in `**Resolved:**` and a three-line placeholder comment,
and its awk splice prints that file at the heading and skips every existing
line up to the next `## ` heading. The comment above the function says the
replacing is deliberate ("It replaces the section rather than appending to
it"), and `.claude/tests/plan.test.sh` pins it: WORLD-097's AC-3 control
writes a fixture whose stale section carries a hand-written Resolved line
described as "replaced on purpose (see Out of scope)", and asserts the body
afterwards is the bare rendered plan. WORLD-097 decided that when the section
held nothing but the plan. Since then every dispatch appends to it, and the
decision now destroys a record the rules require. This story reverses it for
the lines under the marker, and for nothing else.

**What constrains the fix.** The plan above the marker is still the tool's:
it is replaced on every run, which is what makes a re-run after a contract
amendment mean anything. The record below the marker is the orchestrator's:
the tool carries it across and never edits it. And the success line stays a
claim about the file (WORLD-097, HARNESS-065): the post-condition in
`cmd_write` must go on refusing a candidate that does not hold what was
rendered.

**The gate that would fail if this broke.** No gate is configured in
`.claude/harness/project.conf`; the artifact is judged by the `plan` suite
(`bash scripts/selftest.sh plan`), which CI runs in full on the PR.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

Three words used below, each defined in Contract C-2: the **marker** is the
first line of the story's `## Model guidance` section that is exactly
`**Resolved:**`; the **placeholder** is the three-line HTML comment
`plan.sh write` renders beneath it; the **record** is what the section holds
after the marker and the placeholder, to the end of the section.

- **AC-1** — Given a story whose `## Model guidance` holds a rendered plan,
  the marker, the placeholder and then three dispatch lines, when
  `bash scripts/plan.sh write <id>` runs, then it exits 0, prints its success
  line once, and the three lines are still in the section, directly after the
  placeholder's last line, in the same order and byte for byte. This holds
  when another section follows `## Model guidance` and when it is the last
  section of the file.
- **AC-2** — Given a story whose section holds a stale plan above the marker
  (text that is not what `models.conf` renders now) and a record below it,
  when `plan.sh write` runs, then the stale text is gone, everything from the
  heading to the placeholder's last line is byte for byte what the same write
  produces for that story with no record, the record is kept as in AC-1, and
  no line outside the section changes.
  *Control:* this is what stops "keep the record" being met by leaving the
  section alone. A write that changes nothing passes AC-1 and fails here.
- **AC-3** — Given a story whose section was rendered by `plan.sh write` and
  then given a record the way the orchestrator appends one (lines directly
  after the placeholder, a blank line before the next heading), when
  `plan.sh write` runs again, once and then a second time, then after each
  run the file is byte-identical to the file before it: the section holds
  exactly one marker and one placeholder, and each record line exactly once.
- **AC-4** — Given a record that is more than one-line bullets (a bullet with
  an indented continuation line, a blank line inside the record, and a
  paragraph that is not a bullet, such as a departure from the plan and its
  verdict), when `plan.sh write` runs, then every one of those lines,
  including the blank one, is kept in place and byte for byte.
- **AC-5** — Given a story with nothing recorded, when `plan.sh write` runs,
  then the section's body is exactly the rendered plan, ending with the
  placeholder's last line, as it is today. "Nothing recorded" is each of:
  a section with no marker at all (whatever it holds is replaced), a marker
  followed only by the placeholder, and a marker followed by the placeholder
  and blank lines only.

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

**Writes:** `scripts/plan.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. Where the change goes.** One function, `cmd_write` in
`scripts/plan.sh` (lines 365 to 429 at `196bacf`), and the comment block above
it (lines 329 to 364), whose second paragraph ("It replaces the section rather
than appending to it ...") must say what is now true: the plan is replaced,
the record is carried across. No other function changes. `cmd_write` is not
called by any other function, and its command line, its exit codes, its
success line (`wrote the model plan into docs/backlog/stories/<id>.md`) and
its two refusal lines stay exactly as they are. No signature changes, so
there is no caller list.

**C-2. The three terms, exactly.** All are read from the story file as it is
before the write, inside the section that runs from the first whole line
`## Model guidance` to the line before the next line beginning `## `, or to
the end of the file.

- **The marker**: the first line in that section that is exactly
  `**Resolved:**`. Whole line, column 0, nothing after it. A later line with
  the same text is not a second marker; it is part of the record.
- **The placeholder**: the three lines `cmd_write` renders after the marker
  today, compared whole line by whole line:

      <!-- One line per dispatch, as it happened: phase, agent, the model that
           actually ran, and — if a phase was planned for one model and ran on
           another — what that changed. A choice with no verdict is folklore. -->

- **The record**: take the lines after the marker to the end of the section.
  Drop the blank lines at the front. If the next three lines are the
  placeholder, drop them, and the blank lines after them. If no non-blank
  line is left, the record is empty. Otherwise the record is every line that
  is left, through the last line of the section, blank lines inside it and at
  its end included.

Why the end of the record keeps its trailing blank lines: a real story has
one blank line between the last dispatch line and the next heading, and AC-3
asks for a byte-identical file. Why a comment that is not the placeholder is
kept rather than dropped: the tool never deletes a line under the marker it
did not render itself. A story rendered by an older release with a
differently worded comment keeps that comment once, below the new one, and is
stable from then on.

**C-3. What the written section is.** The rendered plan exactly as today
(heading, the five lines of prose, the table from `cmd_models`, a blank line,
the marker, a blank line, the placeholder), and then, when the record is not
empty, the record's lines starting on the line directly after the
placeholder's last line, with no blank line added between. Then the next
section's heading, as before. When the record is empty the output is today's
output, byte for byte.

**C-4. A section with no marker.** It has no record: everything in it is
replaced, as today. This is the WORLD-097 behaviour (`T-51`, the `middle`
fixture) and it does not change. Text written by hand above the marker is in
the same position: it is part of what the tool replaces (Out of scope).

**C-5. The post-condition keeps its teeth.** `cmd_write` checks the candidate
before it replaces the story: exactly one whole-line `## Model guidance`, and
the body beneath it is what was rendered. After this story "what was
rendered" is the plan followed by the record. The check must still refuse,
with the same line (`plan: refusing to report a write: docs/backlog/stories/<id>.md would not hold the rendered plan`),
exit non-zero, leave the story byte-identical and leave no `.new` or
`plan-write.*.md` file behind. Two existing describes pin this and must stay
green unchanged: "write says it wrote only when the file on disk says so
(WORLD-097)" and the HARNESS-065 AC-4 block, whose `tail` shim corrupts the
one `tail -n +2` read of the plan-write temp file and asserts the shim fired
exactly once. So `cmd_write` keeps exactly one `tail` call, reading that temp
file; a fix that adds a second `tail` on a `plan-write.*.md` path or removes
the first fails that fixture assertion.

**C-6. Existing assertions this story changes, all in
`.claude/tests/plan.test.sh`.** They pin the behaviour the story reverses, so
RED rewrites them and they are red until GREEN, for the right reason:

- line 589, `write_fixture`'s `last` layout: the stale section ends with
  `**Resolved:**` and the hand-written line
  `- RED - written by hand, and replaced on purpose (see Out of scope)`.
- lines 697 to 712, the `T-53` control (the only user of `last`): its comment
  says the hand-written line "is discarded: that is the replacing behaviour
  AC-3 pins, and preserving it is out of scope", and two assertions follow
  from that: "AC-3 control: with the rendered plan as its body" (body equals
  `rendered_plan T-53`) and "AC-3 control: and the file ends with the plan's
  last line, not short of it".

  After this story that line is a record in a last-section layout, which is
  AC-1's second clause. RED keeps the fixture's marker and line, rewords the
  line so it no longer says it is replaced, and changes the two expectations
  to the plan followed by that line, with the line as the file's last line.
  The other three `T-53` assertions (one heading, everything before the
  heading untouched, exit 0) stay as they are.

Every other assertion in the suite stays unchanged and green: `T-40`, `T-50`,
`T-51`, `T-52`, `T-54`, `T-55`, `T-56` use sections with no marker or the
rendered plan alone, which is AC-5.

**C-7. AC-5 is already pinned; do not write it twice.** `T-51` (`middle`: a
stale body with no marker is replaced, "the stale body is gone, not appended
to") covers the no-marker case, and "AC-3: writing twice leaves the file
identical to writing once" covers a marker followed only by the placeholder.
RED cites those for AC-5 in the test plan. The one case not pinned today is
the marker, the placeholder and blank lines only; an assertion for it passes
on arrival (today's write drops everything under the heading), so if RED
writes it, it is earned by DV-2. RED may instead leave that case to the
existing two and say so; the criterion's first two cases carry it.

**C-8. New fixtures.** RED adds its own describe after the HARNESS-065 block,
with its own fixture ids (`T-57` upward are free) and its own fixture writer.
Build the AC-3 fixture by running `plan write` on a story first and then
appending the record with `printf`, the way the orchestrator does, so the
plan above the marker is whatever the tool renders and the test does not
carry a copy of the table. AC-1's needles are whole lines (`grep -cxF`, or a
read of the lines after the placeholder compared with `assert_eq`), never a
floating substring: a record line contains `RED` and `opus`, and so does
every rendered table.

**C-9. The oracle partition.** Every criterion is **mechanical**: bytes in a
file before and after one command. Pin exactly; there is no metric to invent
and no threshold. The control that matters is AC-2's, and it is in the
criterion.

**C-10. The floor and the release.** `floor | plan | 287` in
`.claude/tests/floors.conf` (line 59) and the copy `plan 287` in
`.claude/tests/floors.test.sh` (line 161) go up to the count RED measures
with `bash scripts/selftest.sh plan`, in the RED commit, with a dated comment
in `floors.conf` as HARNESS-102 and HARNESS-137 left theirs. 287 is read from
`floors.conf`, not measured for this story: RED reads the number off its own
run. `.claude/harness/VERSION` (154 at `196bacf`) goes up by one in GREEN, to
one above whatever `main` holds then, because `check-boundaries.sh` refuses a
harness change that does not bump it.

**C-11. No new dependency.** bash, awk and coreutils, as `rules.md`,
"Portability" requires.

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

The budget is `rules.md`, "Mutation work per story": one "defect put back"
for the central claim (DV-1), and one mutation only if RED writes the
assertion Contract C-7 says passes on arrival (DV-2). Each runs through
`scripts/mutate.sh` against the one suite, `bash scripts/selftest.sh plan`.

**DV-1. The defect put back.** With the record dropped again in `cmd_write`
(one `sed` expression against the line GREEN wrote that carries the record
into the written section, so the section is once more the bare rendered
plan), AC-1's assertion that the three dispatch lines follow the placeholder
**must** go red, and the orchestrator watches it go red rather than taking
the claim. The run is
`bash scripts/mutate.sh scripts/plan.sh '<expr>' -- bash scripts/selftest.sh plan`,
and the result pasted here is the mutated line, the failing assertion's name
and `mutate.sh`'s restore line. RED cannot run this: the code that carries
the record does not exist until GREEN. **Owner: GATES.**

*Result (GATES, 2026-12-07, orchestrator).* The record append at
`scripts/plan.sh:422` redirected to `/dev/null`, so the section is the bare
plan again. Every AC-1..AC-4 record assertion and both rewritten T-53
assertions went red - the same 16 RED saw - and the file was restored:

```
=== mutate: scripts/plan.sh (1 line(s) changed by s|"\$file" 2>/dev/null >> "\$tmp"$|"$file" 2>/dev/null > /dev/null|) ===
  422 -   awk -v p1="$ph1" -v p2="$ph2" -v p3="$ph3" "$record_awk" "$file" 2>/dev/null >> "$tmp"
  422 +   awk -v p1="$ph1" -v p2="$ph2" -v p3="$ph3" "$record_awk" "$file" 2>/dev/null > /dev/null
=== mutate: running bash scripts/selftest.sh plan ===
    FAIL AC-3 control: with the rendered plan, then the line recorded under the marker, as its body
    FAIL AC-3 control: and the file ends with the recorded line, not short of it
    FAIL HARNESS-139 AC-1: the three dispatch lines still follow the placeholder's last line, in order, byte for byte (a section follows)
    FAIL HARNESS-139 AC-1: and each dispatch line is in the file exactly once
    FAIL HARNESS-139 AC-1: the three dispatch lines still follow the placeholder's last line, in order, byte for byte (last section)
    FAIL HARNESS-139 AC-1: and the file still ends with the last dispatch line
    FAIL HARNESS-139 AC-2 (with-placeholder): the story is the fresh render with the record after the placeholder - stale plan gone, record kept, nothing else moved
    FAIL HARNESS-139 AC-2 (no-placeholder): the story is the fresh render with the record after the placeholder - stale plan gone, record kept, nothing else moved
    FAIL HARNESS-139 AC-3 (middle): writing over a recorded section leaves the file byte-identical
    FAIL HARNESS-139 AC-3 (middle): and a second write leaves it byte-identical to the file before the first
    FAIL HARNESS-139 AC-3 (middle): one marker, one placeholder, each record line once
    FAIL HARNESS-139 AC-3 (last): writing over a recorded section leaves the file byte-identical
    FAIL HARNESS-139 AC-3 (last): and a second write leaves it byte-identical to the file before the first
    FAIL HARNESS-139 AC-3 (last): one marker, one placeholder, each record line once
    FAIL HARNESS-139 AC-4: a continuation line, a blank line and a paragraph in the record are all kept, in place, byte for byte
    FAIL HARNESS-139 AC-4: and the story is byte-identical to the file before the write, exit 0
plan: 295 passed, 16 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-139/.claude/state/mutations/scripts_plan.sh.20261207T032710Z.2172.bak) ===
```

**DV-2. Only if RED adds the blank-lines-only assertion (C-7).** That
assertion passes on arrival, so it has never been seen to fail. With
`cmd_write` mutated to treat blank lines after the placeholder as a record
(or, if GREEN's code offers no such single line, with a non-blank line
planted in the fixture by `mutate.sh` on `.claude/tests/plan.test.sh`), the
assertion **must** go red. RED cannot run the first form for the same reason
as DV-1. If RED does not write the assertion, the orchestrator closes this
entry at GATES with the waiver word the template names and this reason: the
assertion was not written, and AC-5 is carried by `T-51` and the write-twice
assertion. That word is deliberately not spelled in this entry:
`check-boundaries.sh` reads it anywhere in the section, outside a comment, as
a waiver for all of it, DV-1 included. **Owner: GATES.**

*Result (GATES, 2026-12-07, orchestrator).* RED wrote the assertion (T-64),
so the first form ran: the loop at `scripts/plan.sh:400` that drops the blank
lines after the placeholder made to stop at nothing, so they are carried as a
record. The blank-lines-only assertion went red, alone, and the file was
restored:

```
=== mutate: scripts/plan.sh (1 line(s) changed by s|rec\[i\] == ""; i++) ;|rec[i] == "x"; i++) ;|) ===
  400 -         for (; i <= n && rec[i] == ""; i++) ;
  400 +         for (; i <= n && rec[i] == "x"; i++) ;
=== mutate: running bash scripts/selftest.sh plan ===
    FAIL HARNESS-139 AC-5: a placeholder followed only by blank lines is nothing recorded - the write gives back the bare render
plan: 310 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-139/.claude/state/mutations/scripts_plan.sh.20261207T034007Z.725.bak) ===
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

Planned by `bash scripts/plan.sh write HARNESS-139` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Planned by `/plan-story` as a single story. Oracle partition for RED's brief: every criterion is mechanical (Contract C-9).
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-06; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-07; no override reported. Controls confirmed against the shipped code: AC-2 identical and 0/0, AC-3 identical and 1/1/1/1/1/1, AC-5 precondition differs/2; plan 311 passed, 0 failed. Orchestrator checked both records: `fresh`, exit 0 (not re-run). DV-1 line: plan.sh:422 (the `awk ... "$record_awk" "$file" ... >> "$tmp"` append); DV-2 line: plan.sh:400 (`for (; i <= n && rec[i] == ""; i++) ;`).
- GATES: no dispatch; the orchestrator (Opus 5.5, `claude-opus-5-5`) ran DV-1 and DV-2 and kept GREEN's gate record, 2026-12-07.
- DIFF-REVIEW, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-07; no override reported. Round 1, `Verdict: Ship.`

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **Text written by hand above the marker.** It is in the part of the section
  the tool owns and is replaced on every run, as today. Six stories hold such
  text, measured 2026-12-03 (HARNESS-001, 002, 004, 005, 010, 064); five of
  them have no marker at all, all are closed, and nobody re-runs the write on
  a closed story. A departure from the plan belongs under the marker, where
  AC-4 keeps it. Keeping text above the marker would mean telling an
  out-of-date plan from an authored note, which is a different story.
- **Restoring records already lost.** A story whose lines were deleted by an
  earlier run gets them back from `git log`, by hand. HARNESS-135's was
  restored that way.
- **Checking the record.** Nothing here reads what a record line says,
  whether a dispatch has one, or whether its model name is real.
- **The template comment in `scripts/new-story.sh`** ("it replaces the
  section rather than appending to it"). It stays true of the plan, and it is
  replaced by the first write. Rewording it touches `new-story.sh` and its
  suite and is not needed for the fix.
- **`rules.md`, the commands, the agents and the skills.** None of them says
  the write deletes the record or tells anyone to restore it, so none needs a
  change (`grep -rn "plan.sh write"` over them, 2026-12-03: six mentions, all
  "run it last").
- **A second marker, or a marker not at column 0.** The first whole-line
  marker is the marker (C-2); the tool does not repair a malformed section.
- **`plan.sh models`, `next`, `conflicts`, `waves`, `after`.** Unchanged.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level: the `plan` suite, `.claude/tests/plan.test.sh`, driving the real
`bash scripts/plan.sh write <id>` in a project fixture and reading the story
file afterwards. Every criterion is mechanical (C-9), so every needle is a
whole file (`cmp`, through the suite's `identical` helper) or a whole line
(`grep -cxF`, through the new `line_counts`). What follows the placeholder is
extracted to a FILE, never through `$(...)`, because trailing blank lines are
part of the record (C-2) and command substitution strips them.

New describe, after the HARNESS-065 AC-4 block: "HARNESS-139: write keeps the
lines already recorded under Resolved", fixtures `T-57` to `T-64`, its own
writer `rec_fixture` and helpers `put_record`, `after_placeholder`,
`line_counts`, `rendered_with_record`. Per C-8 each recorded fixture is built
by running `plan write` on a stale story and then putting the record directly
after the placeholder's last line (`printf >>`-style `cat >>` where the section
is last, an awk insert where a section follows), so no table is copied into
the test.

| AC | Fixture | What is asserted |
|---|---|---|
| AC-1 | `T-57` (section followed by `## Out of scope`), `T-58` (last section) | exit 0 and exactly one success line; the lines after the placeholder's last line `cmp`-equal the three dispatch lines (plus the blank line before the next heading in `T-57`); each line once (`T-57`); the file's last line is the third dispatch line (`T-58`) |
| AC-2 | `T-59` (stale plan, marker, an older placeholder, record), `T-60` (stale plan, marker, record, no placeholder) | exit 0 / one success line; the whole story `cmp`-equals the fresh no-record render of the same id with the record put after the placeholder - the criterion's control: a write that changes nothing fails it; neither stale line (`stale plan ...`, a stale `haiku` table row) survives as a whole line |
| AC-3 | `T-61` (middle), `T-62` (last) | after one write, and after a second, the story `cmp`-equals the file before the FIRST write; marker, both placeholder edge lines and each record line occur exactly once |
| AC-4 | `T-63` | the record - a bullet with a two-space continuation, a blank line, a two-line non-bullet paragraph, another bullet, then the trailing blank - `cmp`-equals what follows the placeholder; the whole story is byte-identical and the exit 0 |
| AC-5 | `T-64`; `T-51`; "AC-3: writing twice ..." | case 3 (placeholder then blank lines only) gives back the bare render, byte for byte - written per C-7 and owned by DV-2; cases 1 and 2 are cited, not rewritten: `T-51` "AC-3: and the stale body is gone, not appended to" (no marker) and "AC-3: writing twice leaves the file identical to writing once" (marker and placeholder only) |
| AC-1 (C-6) | `T-53` (`write_fixture`'s `last` layout) | the stale section's line under `**Resolved:**` is reworded to `- RED - recorded under the marker, and kept by the write (HARNESS-139)`; its body is now the rendered plan followed by that line, and the file's last line is that line. The other three `T-53` assertions are unchanged |

Unchanged and still required green: `T-40`, `T-50`, `T-51`, `T-52`, `T-54`,
`T-55`, `T-56`, including the HARNESS-065 AC-4 `tail` shim (C-5).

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

RED by `test-developer`, 2026-12-06, worktree `D:/adh-HARNESS-139`. Ran as
Opus 5.5 (`claude-opus-5-5`), the agent's declared `opus`; no override.

**Commands, from the worktree root.**

    bash scripts/selftest.sh plan          # the suite that holds every new assertion
    bash scripts/selftest.sh floors        # the floor copy in floors.test.sh

Attested runs (`bash scripts/attest.sh -- <cmd>`), on the final RED tree:
see "Attested runs" at the end of this section.

**The failure, verbatim** (first run, `plan: 295 passed, 16 failed` - 311
executed; log `.claude/state/attest-logs/20261206T092057Z.366381.log`,
`last: 1 of 1 harness suite(s) FAILED.`; the long expected/actual bodies of
the first T-53 assertion trimmed to their ends):

```
  write says it wrote only when the file on disk says so (WORLD-097)
    FAIL AC-3 control: with the rendered plan, then the line recorded under the marker, as its body
         expected:
         ...
              another — what that changed. A choice with no verdict is folklore. -->
         - RED - recorded under the marker, and kept by the write (HARNESS-139)
         actual:
         ...
              another — what that changed. A choice with no verdict is folklore. -->
    FAIL AC-3 control: and the file ends with the recorded line, not short of it
         expected: - RED - recorded under the marker, and kept by the write (HARNESS-139)
         actual:        another — what that changed. A choice with no verdict is folklore. -->

  HARNESS-139: write keeps the lines already recorded under Resolved
    FAIL HARNESS-139 AC-1: the three dispatch lines still follow the placeholder's last line, in order, byte for byte (a section follows)
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-1: and each dispatch line is in the file exactly once
         expected: 1/1/1
         actual:   0/0/0
    FAIL HARNESS-139 AC-1: the three dispatch lines still follow the placeholder's last line, in order, byte for byte (last section)
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-1: and the file still ends with the last dispatch line
         expected: - GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
         actual:        another — what that changed. A choice with no verdict is folklore. -->
    FAIL HARNESS-139 AC-2 (with-placeholder): the story is the fresh render with the record after the placeholder - stale plan gone, record kept, nothing else moved
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-2 (no-placeholder): the story is the fresh render with the record after the placeholder - stale plan gone, record kept, nothing else moved
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-3 (middle): writing over a recorded section leaves the file byte-identical
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-3 (middle): and a second write leaves it byte-identical to the file before the first
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-3 (middle): one marker, one placeholder, each record line once
         expected: 1/1/1/1/1/1
         actual:   1/1/1/0/0/0
    FAIL HARNESS-139 AC-3 (last): writing over a recorded section leaves the file byte-identical
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-3 (last): and a second write leaves it byte-identical to the file before the first
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-3 (last): one marker, one placeholder, each record line once
         expected: 1/1/1/1/1/1
         actual:   1/1/1/0/0/0
    FAIL HARNESS-139 AC-4: a continuation line, a blank line and a paragraph in the record are all kept, in place, byte for byte
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-4: and the story is byte-identical to the file before the write, exit 0
         expected: identical/0
         actual:   differs/0

plan: 295 passed, 16 failed
```

**Why it is the right failure.** Every one of the 16 is the record under
`**Resolved:**` missing after the write and nothing else: the plan is rendered
and the write succeeds (exit 0, one success line - those assertions pass), the
marker and the placeholder are there once each (`1/1/1/...`), and the record
lines are at `0` - the file now ends at the placeholder's last line, exactly
the Context's reproduction on HARNESS-137. No assertion failed on a fixture,
a helper or a syntax error; every other describe in the suite is green
(no other FAIL line in the log). On the post-floor-edit run selftest also
prints `FAIL plan did 295 units of work, below the floor of 311` - expected in
RED (selftest counts passes; 311 is the suite's full size), met by GREEN's 311.

**Tests, one line each** (all in `.claude/tests/plan.test.sh`):

| Assertion (name prefix `HARNESS-139 ...` unless noted) | Asserts | AC | Today |
|---|---|---|---|
| AC-1 precondition (T-57) | the fixture holds the record directly after the placeholder before the write | AC-1 (fixture) | pass |
| AC-1 exit 0 / success line once (T-57) | `0/1` | AC-1 | pass |
| AC-1 three lines follow the placeholder, a section follows (T-57) | lines after the placeholder `cmp` the 3 lines + blank | AC-1 | FAIL |
| AC-1 each dispatch line once (T-57) | `1/1/1` by `grep -cxF` | AC-1 | FAIL |
| AC-1 precondition (T-58) | the same, last section | AC-1 (fixture) | pass |
| AC-1 exit 0 / success line once (T-58) | `0/1` | AC-1 | pass |
| AC-1 three lines follow the placeholder, last section (T-58) | `cmp` the 3 lines | AC-1 | FAIL |
| AC-1 file ends with the last dispatch line (T-58) | `tail -n 1` = `REC_3` | AC-1 | FAIL |
| AC-2 (with-placeholder / no-placeholder) exit / success lines (T-59, T-60) | `0/1` | AC-2 | pass x2 |
| AC-2 the story is the fresh render with the record (T-59, T-60) | whole story `cmp` = no-record render of the same id + record put after the placeholder | AC-2 + its control | FAIL x2 |
| AC-2 neither stale line survives (T-59, T-60) | `0/0` for `stale plan from an earlier run` and the stale `haiku` row, whole line | AC-2 | pass x2 |
| AC-3 (middle / last) first write byte-identical (T-61, T-62) | `cmp` vs before | AC-3 | FAIL x2 |
| AC-3 second write byte-identical to the file before the FIRST (T-61, T-62) | `cmp` | AC-3 | FAIL x2 |
| AC-3 one marker, one placeholder, each record line once (T-61, T-62) | `1/1/1/1/1/1` | AC-3 | FAIL x2 |
| AC-4 rich record kept in place (T-63) | lines after placeholder `cmp` the record (continuation, inner blank, paragraph, trailing blank) | AC-4 | FAIL |
| AC-4 story byte-identical, exit 0 (T-63) | `identical/0` | AC-4 | FAIL |
| AC-5 precondition (T-64) | two blank lines after the placeholder, file differs from the bare render | AC-5 (fixture) | pass |
| AC-5 blank lines only is nothing recorded (T-64) | after the write the story `cmp` = the bare render | AC-5 case 3 | pass (DV-2) |
| `AC-3 control: with the rendered plan, then the line recorded under the marker, as its body` (T-53, rewritten per C-6) | body = rendered plan + the line | AC-1 (last section, no placeholder) | FAIL |
| `AC-3 control: and the file ends with the recorded line, not short of it` (T-53, rewritten per C-6) | `tail -n 1` = the line | AC-1 | FAIL |

AC-5 cases 1 and 2 are cited, not rewritten (C-7): `T-51`, "AC-3: and the
stale body is gone, not appended to" (no marker); "AC-3: writing twice leaves
the file identical to writing once" (marker and placeholder only). Both green.

**Files touched.**

- `.claude/tests/plan.test.sh` - `write_fixture`'s `last` line reworded to
  `- RED - recorded under the marker, and kept by the write (HARNESS-139)`;
  the T-53 comment and its two expectations (C-6); the new describe
  `HARNESS-139: write keeps the lines already recorded under Resolved`
  (T-57..T-64, 24 assertions) inserted before the HARNESS-051 describe.
- `.claude/tests/floors.conf` - `floor | plan | 311` (was 287) and a dated
  history paragraph at the end of the file.
- `.claude/tests/floors.test.sh` - line 161, `plan 311`.
- this story: `## Test plan`, this section.

**What GREEN writes, and what the tests pin.** No export, module or signature
- the interface is the command line, and it is unchanged (C-1). Pinned
exactly:

- the written section, byte for byte, is today's render followed directly
  (no added blank line) by the record as C-2 defines it, trailing blank lines
  included (T-57/T-61/T-63: a record ending in one blank line before the next
  heading must come back with that blank line; AC-3's `cmp` fails otherwise);
- the record is found after the FIRST whole-line `**Resolved:**`, front blank
  lines dropped, then the three placeholder lines if they are next (T-59),
  then the blank lines after them; with no placeholder (T-60, T-53) the record
  starts at the first non-blank line after the marker;
- an empty record (blank lines only, T-64) gives back today's output exactly:
  no blank line is added after the placeholder;
- the plan above the marker is replaced: no stale line survives (T-59/T-60);
- C-5: the post-condition must accept plan + record. T-56's `tail` shim must
  still corrupt exactly ONE read, of a `plan-write.*.md` path, via
  `tail -n +2 <that file>` - so if the record is carried through the temp file
  (render the plan into `$tmp`, then append the record to it, then the one
  `tail -n +2 "$tmp"` read) the existing check compares the right thing with
  no second `tail`. Note the existing comparison uses `$(...)` on both sides,
  which strips trailing newlines from both - harmless for equality, but the
  byte-exactness of trailing blanks is pinned by the suite's `cmp`s, not by
  the post-condition.

Not constrained: how the record is extracted (a first awk pass, a second
temp file, `getline` from the story), and the wording of the rewritten
comment paragraph above `cmd_write` (C-1 requires it to say the plan is
replaced and the record carried; no test reads it). `scripts/new-story.sh`'s
template comment is out of scope.

**Passed on arrival, and what earns it.** Ten new assertions pass today.

- Exit/success `0/1` (T-57, T-58, T-59, T-60) and "neither stale line
  survives" (T-59, T-60): earned in RED by one probe, `cmd_write`'s
  post-condition made to refuse every write. All six went red, and the record
  assertions with them; the file was restored and verified:

```
=== mutate: scripts/plan.sh (1 line(s) changed by s/"\$found" != 1/"$found" = 1/) ===
  421 -   if [ "$found" != 1 ] || [ "$body" != "$plan_body" ]; then
  421 +   if [ "$found" = 1 ] || [ "$body" != "$plan_body" ]; then
    FAIL HARNESS-139 AC-1 precondition: the fixture holds the three lines directly after the placeholder
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-1: a write over a recorded section exits 0 and prints the success line once
         expected: 0/1
         actual:   2/0
    FAIL HARNESS-139 AC-1 precondition: the last-section fixture holds the three lines directly after the placeholder
         expected: identical
         actual:   differs
    FAIL HARNESS-139 AC-1: a write over a recorded last section exits 0 and prints the success line once
         expected: 0/1
         actual:   2/0
    FAIL HARNESS-139 AC-2 (with-placeholder): exit / success lines
         expected: 0/1
         actual:   2/0
    FAIL HARNESS-139 AC-2 (with-placeholder): and neither stale line survives anywhere in the file
         expected: 0/0
         actual:   1/1
    FAIL HARNESS-139 AC-2 (no-placeholder): exit / success lines
         expected: 0/1
         actual:   2/0
    FAIL HARNESS-139 AC-2 (no-placeholder): and neither stale line survives anywhere in the file
         expected: 0/0
         actual:   1/1
    FAIL HARNESS-139 AC-5 precondition: the fixture has blank lines after the placeholder that the bare render does not
         expected: differs/2
         actual:   identical/0
plan: 264 passed, 47 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-139/.claude/state/mutations/scripts_plan.sh.20261206T092724Z.399441.bak) ===
  421:   if [ "$found" != 1 ] || [ "$body" != "$plan_body" ]; then
```

  (Excerpt of the HARNESS-139 lines; the run's other 31 failures are older
  describes whose writes were refused the same way. The floor line read 287
  because `floors.conf` was raised while the probe ran.)
  `bash scripts/mutate.sh --check` afterwards: `no stranded mutation`.
- The three fixture preconditions (T-57, T-58, T-64) check the fixture, not
  `plan.sh`; the same probe turned all three red (above), and the extractor
  they rely on is measured outside the framework below.
- AC-5's blank-lines-only assertion (T-64) did NOT go red under that probe
  (both sides refused, so the file stayed the bare render). It is the C-7
  assertion and is owned by **DV-2 at GATES**, which needs GREEN's code.

**Controls, expected values.** The suite loads and runs in RED (no import
step in bash), so unlike a missing-module RED these assertions did execute;
the table gives what each control measured today and what GREEN must show.

| Control | Threshold | Today (measured) | GREEN must measure |
|---|---|---|---|
| AC-2 whole-story `cmp` (a write that leaves the section alone must fail) | `identical` | `differs` (record dropped) | `identical`; under DV-1's defect put back, `differs` |
| AC-2 stale lines, whole-line count | `0/0` | `0/0`; `1/1` with the write refused (probe above) | `0/0` |
| AC-3 second write vs file before the FIRST | `identical` | `differs` | `identical` |
| AC-3 once-each counts | `1/1/1/1/1/1` | `1/1/1/0/0/0` | `1/1/1/1/1/1` |
| `after_placeholder` extractor, outside the framework, on this tree's `docs/backlog/stories/HARNESS-137.md` | - | 9 lines (8 dispatch lines + blank); 0 lines on a copy cut at the placeholder's last line | - |
| AC-5 precondition | `differs/2` | `differs/2`; `identical/0` with the write refused | `differs/2` |

**Discovered.**

- C-1's line numbers hold on this tree: comment 329-364, `cmd_write` 365-429,
  the one `tail -n +2 "$tmp"` at 396, the post-condition at 421. C-6's line
  numbers held before this phase (589, 697-712); after this phase the `last`
  layout is still line 589 and the T-53 block (comment to "and it exits 0")
  is now lines 697 to 719.
- C-10's numbers hold: `floors.conf` line 59, `floors.test.sh` line 161.
- The rendered section, where another section follows, ends at the
  placeholder's last line with the next heading directly after it - no blank
  line. A real orchestrator record therefore ends with the blank line it
  adds before the heading, and C-2's "trailing blank lines included" is what
  keeps AC-3 byte-identical. A GREEN that trims trailing blanks fails T-57,
  T-61 (middle) and T-63.
- No Contract amendment.

**Declined.** DV-1 (the defect put back) and DV-2 (the AC-5 blank-lines-only
assertion, which RED did write) both mutate the code that carries the record,
which does not exist until GREEN. RED cannot run them; they are GATES', as the
entries say. The plan-side probe above is not a substitute for either.

**Attested runs**, all on work tree `49c48596845fec9be0e01f3c367cefe524502d36`
(the final RED tree; this story file is `docs` and not in that hash), Windows
host, local, one at a time. Suites are `selftest-needed.sh --suites` for this
diff: floors, grep-count, host-load, plan, shipped-docs, sigpipe.

    bash scripts/selftest.sh plan          exit 1  last: 1 of 1 harness suite(s) FAILED.  log: .claude/state/attest-logs/20261206T093428Z.434061.log  (plan: 295 passed, 16 failed; FAIL plan did 295 units of work, below the floor of 311)
    bash scripts/selftest.sh floors        exit 0  last: 1 harness suite(s) passed.       log: .claude/state/attest-logs/20261206T094018Z.466126.log  (floors: 9 passed, 0 failed)
    bash scripts/selftest.sh grep-count    exit 0  last: 1 harness suite(s) passed.       log: .claude/state/attest-logs/20261206T094023Z.466505.log  (38 passed)
    bash scripts/selftest.sh host-load     exit 0  last: 1 harness suite(s) passed.       log: .claude/state/attest-logs/20261206T094104Z.469718.log  (72 passed)
    bash scripts/selftest.sh shipped-docs  exit 0  last: 1 harness suite(s) passed.       log: .claude/state/attest-logs/20261206T094114Z.470515.log  (27 passed)
    bash scripts/selftest.sh sigpipe       exit 0  last: 1 harness suite(s) passed.       log: .claude/state/attest-logs/20261206T094124Z.471217.log  (91 passed)
    bash scripts/gates.sh --fast           exit 0  last: All required gates passed (0 ran, 5 unconfigured, 0 known).  log: .claude/state/attest-logs/20261206T094321Z.479718.log

`gates.sh --fast` has nothing to judge here: this repository's `project.conf`
configures no gate (BOOTSTRAPPED=no), so the shape check is the `plan` run
above - 16 failures, all the dropped record, no timeout or config error. The
plan suite took 363 s locally under load (first run); timings are local only.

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

Reviewer: fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. It wrote nothing inside `D:/adh-HARNESS-139` and started no gates or self-test run there; every experiment ran in `git archive HEAD` exports under the session scratchpad. Pasted by the orchestrator as returned.

What this change does: `plan.sh write` used to replace the whole `## Model guidance` section, which deleted the dispatch lines the orchestrator had recorded under `**Resolved:**`. `cmd_write` now reads those lines off the story before writing, appends them to the rendered plan in the temp file, and the existing splice and post-condition carry and check them. The plan above the marker is still replaced on every run.

What was checked:

- **The real tree.** `plan.sh write` over all 141 stories in the export: all exited 0 and 120 files changed. An independent extractor (not the story's awk) found 107 stories with a non-empty record, and all 107 records were identical before and after. The 5 changed stories with no marker (HARNESS-001, 002, 004, 005, 064) lost only template comments, as C-4 says. A second write on HARNESS-135, 137 and 139 changed nothing.
- **Edge cases, each on a crafted story:** a second whole-line `**Resolved:**` inside the record is kept as record and is stable; a fenced `## ` line inside the record ends the section for both the reader and the splice, so lines stay in order and nothing is lost; backslashes, `&`, `%s`, `$HOME`, backticks and a tab in a record are carried byte for byte; a last section with no trailing newline keeps its record; under `LC_ALL=C` and `en_US.UTF-8` the em-dash placeholder is recognised and the file is byte-identical after a write; a CRLF story keeps its record (Git Bash gawk strips the `\r`, so the file comes out LF, as before this story); a marker with a trailing space is not a marker, so the section is replaced whole (C-2, C-4).
- **Failure paths, by reading:** two `## Model guidance` headings are still refused (`found` is 2); an unreadable story yields an empty candidate and is refused; the comment above `cmd_write` matches C-1 and C-2; `cmd_write` has no callers and still makes exactly one `tail` call (C-5); VERSION 159 to 160; the floor of 311 matches the count the suite executed in the copy.

**Should fix:**

1. **Nothing fails if a later `**Resolved:**` line in the record is deleted** (`scripts/plan.sh:393`, `.claude/tests/plan.test.sh`)
   - **What this is:** the `!marked` guard in the record reader, which makes only the first `**Resolved:**` line the marker, so a later identical line is part of the record (C-2).
   - **Problem:** no test covers it. In the copy, `!marked &&` removed from that line, `bash scripts/selftest.sh plan`: `plan: 311 passed, 0 failed`. With the guard gone, a record of `- a`, `**Resolved:**`, `- b` loses its middle line on every write, exit 0, success line printed.
   - **Fix:** one assertion in the HARNESS-139 describe: a record containing a whole-line `**Resolved:**` is byte-identical after a write; earned by that one-line mutation through `scripts/mutate.sh`; `plan` floor up by one in `floors.conf` and `floors.test.sh`.
   - **If we skip it:** a later edit to the reader can go back to silently deleting a recorded line and the suite stays green. Today's code is correct.
   - **Route:** RED

**Nice to have:**

2. **The story template still says the write replaces the section** (`scripts/new-story.sh:176-180`)
   - **What this is:** the comment `new-story.sh` puts under `## Model guidance` in every new story.
   - **Problem:** it says "it replaces the section rather than appending to it" and tells the author to add the resolved models by hand; after this story the plan is replaced and the lines under the marker are kept.
   - **Fix:** reword those lines; outside this story's `**Writes:**`, so a follow-up story is the cleaner home.
   - **If we skip it:** a reader may back up and restore a record by hand needlessly. Nothing breaks.
   - **Route:** GATES

Not checked: the full `plan` suite on the unmutated branch (run only on the mutant in the copy), and any awk other than gawk 5.4.1 on this Windows host (mawk, busybox, macOS awk).

Verdict: Ship.

**Orchestrator, on the findings.** The verdict is Ship, which by the `diff-review` skill means nothing must be fixed first; neither finding is fixed in this story. Finding 1 (RED) and finding 2 (template wording, outside `**Writes:**`) are offered to the user as one follow-up story; see `## Notes`.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-07T03:19:42Z
    commit: 22552c8 (working tree had uncommitted changes)
    tree:   04aef38c2ab4b27c23be7929f40b83726928ca0c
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


- 2026-12-03, PLANNED. Planned by `/plan-story` as a single story, in the
  worktree `D:/adh-HARNESS-139` on `story/HARNESS-139-plan-write-keeps-resolved`
  (the `branch:` above was set by hand to that name; `new-story.sh` derived a
  longer one from the title). The loss was reproduced on HARNESS-137 before
  the criteria were written (Context) and the file restored with
  `git checkout`. The `plan` suite's count was not re-measured at PLANNED: a
  run started for a baseline had not finished when the story was committed,
  with another session's full run on the machine. 287 is the floor on record.
- 2026-12-03, PLANNED. `bash scripts/plan.sh conflicts` reports CONFLICT with
  HARNESS-135 (`.claude/harness/VERSION`, `.claude/tests/floors.conf`) and
  with HARNESS-138 (those two and `.claude/tests/floors.test.sh`), and no
  DRIFT. No pair with this story is `clear`, so by the tool it does not run
  beside either. The shared files are the release number and the floor
  table, one line each per story; `scripts/plan.sh` and
  `.claude/tests/plan.test.sh` are shared with neither.

- **Main merged in (2026-12-06), before RED.** `origin/main` at `78fe948`
  (HARNESS-138, -140 and -141 done) merged into this branch, cleanly: the
  branch held only this story's PLANNED commit. Of `touches:`, main changed
  only the shared files (`VERSION`, `floors.conf`, `floors.test.sh`), not
  `scripts/plan.sh` or `.claude/tests/plan.test.sh`. C-10 re-read against
  the merged tree: `floor | plan | 287` is still `floors.conf` line 59 and
  `plan 287` still `floors.test.sh` line 161; `VERSION` on main is now 159,
  so GREEN's bump is to 160 unless main moves again. No criterion changed.

**RED verified by the orchestrator** (2026-12-06). `attest.sh check` answered
`fresh` for the handoff's commands; nothing was re-run. `selftest.sh plan`
`exit: 1`, 295 passed, 16 failed, every one the dropped record (the two
rewritten T-53 assertions, AC-1 x4, AC-2 x2, AC-3 x6, AC-4 x2); floors,
grep-count, host-load, shipped-docs, sigpipe and `gates.sh --fast` exit 0.
`mutate.sh --check` clean; no file under `scripts/` or `.claude/hooks/`
changed.

- GATES (2026-12-07): GREEN's full gate run stands, tree 04aef38c2ab4b27c23be7929f40b83726928ca0c; not run again. `attest.sh check -- bash scripts/gates.sh` `fresh`, `exit: 0`, `All required gates passed (0 ran, 7 unconfigured, 0 known)`; `## Gate results` `result: pass` on the stamp's `TREE=`. `mutate.sh --check` clean after DV-1 and DV-2.
- GATES (2026-12-07): DV-2's first run is not the pasted one. Its sed replacement held `\0` (GNU sed's whole match), so line 400 became `rec[i] == "rec[i] == ""; i++) ;01"; i++) ;` rather than the intended line; the same single AC-5 assertion went red and the file was restored, but a garbled mutant is not the experiment the entry names, so it was re-run with `"x"` and that run is the result recorded.
- GATES → REVIEW (2026-12-07): `selftest-needed.sh` said `run`. `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, attested, `fresh`: header `selftest: --changed — 16 of 38 suite(s) selected: dispatch doctor floors grep-count host-load lib phase phase-guard plan procedure refresh reporting security-audit shipped-docs sigpipe worktree`; `exit: 0`; `last: 16 harness suite(s) passed.`; `duration: 698s`; tree `bb53e279`. The `--changed` run, not the full one: none of the procedure's three cases applies (`cmd_write` has no callers; `plan.sh` itself is invoked by name and the suites that mention it were selected). CI runs every suite on the PR.
- GATES → REVIEW (2026-12-07): diff review round 1, `Verdict: Ship.` Follow-up offered to the user, not done here: the record-reader `!marked` guard has no assertion (finding 1, would route RED), and `scripts/new-story.sh`'s `## Model guidance` template comment still says the write replaces the section (finding 2).
- REVIEW (2026-12-07): CI on #231 green, read before merge: `gates` 2m26s, `38 harness suite(s) passed.` (`plan: 311 passed, 0 failed`), https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47749019332; `boundaries` 5s. No time limit to sit near. Merged as #231 (`57f3e5f`), 2026-12-07.
