---
id: HARNESS-139
title: plan.sh write keeps the lines already recorded under Resolved
slug: plan-sh-write-keeps-the-lines-already-re
epic: 
type: fix
status: todo
phase: PLANNED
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
