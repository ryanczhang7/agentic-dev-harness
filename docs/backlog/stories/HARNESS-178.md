---
id: HARNESS-178
title: gates.sh tells the reader to quote a blocked gate's CI run in Notes
slug: gates-sh-tells-the-reader-to-quote-a-blo
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-178-gates-sh-tells-the-reader-to-quote-a-blo
depends_on: []      # none: HARNESS-177, where the finding was written, is DONE, and nothing here builds on an open decision
touches: [scripts/gates.sh, .claude/tests/gates.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gates suite, which CI runs in full on the PR
---

## Context

Follow-up F-2 of HARNESS-177 (DONE, `39f4db2`, release 192), asked for by
the user on 2026-12-28: "gates.sh should tell the reader to quote a
blocked gate's CI run in ## Notes, not ## Gate results".

A required gate the environment would not start is reported by
`scripts/gates.sh` as `BLOCKED`, and the run ends by printing a path in
three numbered steps (lines 1449 to 1460 at `39f4db2`). Step 3 of it
says:

    3. It may not reach DONE until the PR CI log for that gate is quoted in
       ## Gate results. CI is a different machine; that is the whole point.

That instruction is wrong in two ways, and both were measured at
planning (`## Notes`, "What was measured"):

- **The section.** `gates.sh` rewrites `## Gate results` on every full
  run that records. A line put there by hand was gone after the next
  run; the same line in `## Notes` was still there.
- **What is quoted.** `bash scripts/phase.sh set <id> DONE` (HARNESS-177)
  and block 3e of `scripts/check-boundaries.sh` accept one thing: a line
  of the story that carries the gate id and a URL
  (`blocked_gate_verdicts`, `.claude/hooks/lib.sh`). "The PR CI log,
  quoted" with no URL on the gate's line is refused.

Four texts already say it correctly, and `gates.sh` is the one that
does not: `.claude/harness/procedure.md` (the BLOCKED list, step 4),
`.claude/skills/quality-gates/SKILL.md` (step 5 of its list),
`.claude/hooks/gate-reminder.sh` (the `blocked` note), and the refusal
`phase.sh` prints. Nothing fails today because the reading accepts a
line anywhere in the file, so a reader who obeys `gates.sh` passes
until the next full run takes the line away.

Step 1 has the smaller half of the same fault: "Record it in the story
as a PO decision" names no section and not the one-line form
`check-boundaries.sh` looks for at REVIEW (the gate id and the words
`pending CI` on one line). A reader sent to `## Gate results` by step 3
has no reason to put the decision anywhere else. Whether step 1 is in
this story is question Q-1 in `## Notes`; the criteria are written for
the recommended answer, and AC-3 is the clause the other answer drops.

**Type: `fix`.** The script prints an instruction that loses the
reader's evidence, and the criteria reproduce it from a real blocked
run. No behaviour of a gate, of a record or of an exit status changes.

**What would fail if this artifact broke.** No gate is configured in
this repository (`required_gates: []`); the evidence is the `gates`
suite (`.claude/tests/gates.test.sh`), which runs the real
`scripts/gates.sh` in a fixture and which CI runs in full on the pull
request.

## Acceptance criteria

Terms. **The blocked run** is `bash scripts/gates.sh` in the suite's
fixture, with no active story, over the `project.conf` of Contract C-2:
one required gate, `unit`, that the environment would not start. **The
path** is the run's output from the line that ends `could not run: the
environment refused to launch them.` to its last line. **Once** means
exactly one line of the path equals the text, compared whole (`grep
-cxF`, the suite's `count_line`); a floating match is not used anywhere
below. The exact texts are Contract C-1.

All four criteria are mechanical: the text is settled in C-1, and RED
reads it out and pins it exactly. Each control is the value the same
assertion gives on `39f4db2`, measured at planning; RED watches it
there, and DV-1 puts the defect back in GATES.

- **AC-1 (step 3 names `## Notes`, the gate id and the run URL)** —
  Given the blocked run, when its output is read, then each of the
  three lines of step 3 in C-1 is in the path once, and the line
  `     ## Gate results. CI is a different machine; that is the whole point.`
  and the line
  `  3. It may not reach DONE until the PR CI log for that gate is quoted in`
  are each in it zero times.
  *Control:* on `39f4db2` the three new lines count 0, 0, 0 and the two
  old lines 1 and 1.
- **AC-2 (nothing in the path sends the reader to `## Gate results`)** —
  Given the blocked run, then exactly one line of the path holds the
  text `## Gate results`, and it is the line
  `Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section`,
  followed directly by the line
  `on every full run, and a line put there is lost.`
  *Control:* on `39f4db2` exactly one line of the path holds
  `## Gate results` and it is step 3's second line, so "exactly one
  line holds it" is true of the defect and cannot be the assertion by
  itself: the line's whole text is what is compared.
- **AC-3 (step 1 names `## Notes` and the one-line form)** *[Q-1: this
  is the clause the narrow answer drops]* — Given the blocked run, then
  each of the four lines of step 1 in C-1 is in the path once, and the
  line
  `  1. Record it in the story as a PO decision: which gate, the quoted log line,`
  is in it zero times.
  *Control:* on `39f4db2` the four new lines count 0 each and the old
  line 1.
- **AC-4 (the path is C-1, whole, and nothing else about the run
  moves)** — Given the blocked run, then the exit status is 3 and the
  path is, line for line and in order, the fifteen lines of C-1 with
  the count 1, with nothing after them. Given the run of C-2's second
  `project.conf`, where two required gates are blocked, then the exit
  status is 3 and the path is the same fifteen lines with the count 2.
  Compared as one value (the status and the path together), so that a
  line added, dropped, reordered or reworded anywhere in the path
  fails it.
  *Control:* on `39f4db2` the path is ten lines and differs from C-1 at
  its fourth; the status is 3 in both, which is why the status is not
  asserted by itself.

## Contract

The PO's working agreement for RED. **RED may amend any block, in
place, with a reason**, and GREEN then builds what the amended block
says. The criteria above are frozen once the story leaves PLANNED; this
section is not.

**Writes:** `scripts/gates.sh`, `.claude/tests/gates.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. The path, exactly.** What the blocked run prints after its
summary, from GREEN on. Fifteen lines after one empty line; each line
below is shown indented by four spaces that are not part of it, so
steps begin with two spaces and their continuation lines with five. `N`
is the number of blocked required gates, as `%d` prints it.

    N required gate(s) could not run: the environment refused to launch them.
    This is not a failure and not a pass. Do not retry on a hunch and do not
    treat it as a code defect - read the log, then take the third path:
      1. Record it in the story as a PO decision, in ## Notes: which gate, the
         quoted log line, and what makes this the environment rather than the
         code. For each such gate, one line of it carries the gate id and the
         words "pending CI".
      2. The story may reach REVIEW with that gate marked *pending CI*.
      3. It may not reach DONE until the CI run of the pull request is quoted in
         ## Notes: for each such gate, one line carrying the gate id and the run
         URL. CI is a different machine; that is the whole point.
    Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section
    on every full run, and a line put there is lost.
    If the block is a missing tool rather than a policy, bash scripts/doctor.sh
    and docs/wiki/environment.md are where that gets fixed and written down.

Lines 1 to 3, 8, 14 and 15 are today's, byte for byte. Lines 4 to 7
replace today's two lines of step 1 (AC-3), lines 9 to 11 today's two
of step 3 (AC-1), and lines 12 and 13 are new (AC-2). The longest line
is 77 characters. Three choices in the wording, each for a reason:

- *"the CI run of the pull request ... the gate id and the run URL"*,
  not "the PR CI log ... quoted": what refuses the close reads for a
  URL on the gate's line, and the procedure, the skill, the reminder
  and `phase.sh` all say "run" and "URL".
- *"for each such gate"*: the count line allows more than one, and both
  readings judge each blocked gate by itself.
- *No apostrophe and no backtick anywhere in the text.* The lines are
  `printf` formats in single quotes today; an apostrophe ends such a
  string and a backtick inside double quotes is a command substitution.
  `"pending CI"` is in double quotes for that reason. How GREEN quotes
  the lines is GREEN's choice; the printed bytes are not.

**C-2. The fixtures.** Both `project.conf` bodies go through
`write_conf` in the suite's own fixture (`make_project_fixture`, which
copies the real `scripts/` and hooks), with no active story, so the run
records nothing and the line `recorded in ... (## Gate results)` is not
in the output. The first is the one the suite already uses at lines 637
to 640, unchanged:

    gate     | unit | required | . | printf 'error: could not execute process (never executed)\nCaused by: An Application Control policy has blocked this file. (os error 4551)\n'; exit 101
    evidence | unit | Tests +[1-9][0-9]* passed

The second, for AC-4's count of 2:

    gate     | types | required | . | printf 'error: could not execute process (never executed)\n'; exit 101
    gate     | build | required | . | printf 'error: could not execute process (never executed)\n'; exit 101
    evidence | types | Tests +[1-9][0-9]* passed
    evidence | build | Tests +[1-9][0-9]* passed

Measured at planning on `39f4db2`: the first exits 3 and its path is
ten lines; the second exits 3 and its path is ten lines beginning `2
required gate(s) could not run`. Nothing follows the path in either.

**C-3. Where the change is, and what it may not move.** One block of
`scripts/gates.sh`: the `printf` lines inside `if [ "$blocked" -gt 0 ]`
(lines 1450 to 1459 at `39f4db2`). Ten lines become fifteen, so the
file goes from 1483 lines to 1488 and every line after 1459 moves down
by five. Nothing else in the script changes: not the condition, not the
count, not the exit statuses below it, and not the line `recorded in
docs/backlog/stories/<id>.md (## Gate results)`, which is true and
stays.

**C-4. Line numbers other suites pin.** Measured: every `gates.sh:<n>`
in `.claude/tests/` and in `floors.conf` is above the block.
`.claude/tests/sigpipe.test.sh` asserts `scripts/gates.sh:103` and
`scripts/gates.sh:949` in its `DISCARDED` list (lines 583 and 584) and
cites 428 and 432 in comments; `gates.test.sh` cites 233 and 331 in
comments, `selftest.test.sh` 112, `floors.conf` 640. The lowest line
this story changes is 1453. So `sigpipe.test.sh` is not written, and
with the prototype of this story in a scratch clone `sigpipe` ran `91
passed, 0 failed`. If RED or GREEN finds a pin below line 1449, that is
an amendment to this block and to `**Writes:**`.

**C-5. What the suite holds today, and what RED adds.** Two assertions
of `gates.test.sh` read the path, both floating and both still true of
C-1: line 643 (`1 required gate(s) could not run`) and line 645
(`pending CI`). RED leaves them as they are; a test edited into a
different assertion is a correction, and none is owed. No other suite
holds a word of the path (one `grep` over `.claude/tests`, `scripts`,
`.claude/hooks` and `.github`, read by hand).

RED adds its assertions to `gates.test.sh`, in or directly after the
`BLOCKED: the environment would not let the gate run` block (line 622),
labelled `HARNESS-178 AC-<n>`. `count_line` is defined at line 843,
below that block: define what is needed before first use rather than
moving the helper. The path is cut out of the output by its first
line's ending, as the criteria define it, not by a line count.

**No new assertion may pass on arrival.** Each criterion is written so
that its assertions are red on `39f4db2`: the new lines count 0, the
old lines count 1, and AC-4 compares the status and the path as one
value. If RED finds one that passes on arrival, it says so in the
handoff and names the mutation that earns it.

**C-6. Floors.** `gates` is 1242 in `.claude/tests/floors.conf` (line
50) and in the copy in `.claude/tests/floors.test.sh` (line 152).
Measured at planning in a scratch clone of `39f4db2`: `gates: 1242
passed, 0 failed`, before and with the prototype. RED raises both by
the number of assertions it adds, all unconditional, and writes the
paragraph in `floors.conf` as HARNESS-177's does. An estimate, not a
number to hit: AC-1 5, AC-2 2, AC-3 5, AC-4 2, so about 14 and `gates`
about 1256. Until GREEN lands `gates` sits below its floor by the
number of red assertions; that is expected in RED.

**C-7. Release.** `.claude/harness/VERSION` goes from `192
(2026-12-27)` to `193 (<the date of the commit>)`. GREEN writes it:
`check-boundaries.sh` refuses a harness change that does not bump it.

**C-8. Holders checked, and left alone.** One `grep` over the tree for
the instruction, read by hand (`## Notes`, "Other holders"). Nothing
else tells the reader to quote in `## Gate results`. `procedure.md`,
`quality-gates/SKILL.md`, `gate-reminder.sh`, `phase.sh`, `README.md`
and `check-boundaries.sh` are not written by this story.

**C-9. Which suites the change selects.** `bash
scripts/selftest-needed.sh --suites` on a branch that changes only
`scripts/gates.sh`: 23 of 38 suites, all `mentioned` except
`grep-count` (`scans *.sh`). With the test file and the two floors
files in the diff the list may grow; the orchestrator asks the script,
and the memory rule for this repository is the full self-test before
REVIEW.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". No probe against a real line of the tree is owed: the story
adds and changes no rule over the tree, only what one script prints,
and its assertions run the real `scripts/gates.sh` rather than a copy
typed into a test. No test is corrected against code that exists, and
C-5 has no new assertion pass on arrival, so nothing else is owed. This
paragraph is above the first entry on purpose. The section holds no
fence and no line indented by four spaces until a result is pasted, and
the result goes inside its entry, below its heading.

**DV-1. The defect put back.** With step 3 of the path in
`scripts/gates.sh` sending the reader to `## Gate results` again, AC-1
**must** fail (the second line of step 3 counts 0), and with it AC-2
(two lines of the path hold `## Gate results`) and AC-4 (the path
differs from C-1 at its tenth line). RED cannot run this: in RED the
defect is what the script prints, so there is nothing to put back.
**Owner: GATES.**
`bash scripts/mutate.sh scripts/gates.sh '<expression>' -- bash scripts/selftest.sh gates`.
The line does not exist until GREEN writes it, so GATES writes the
expression: one `s` command that turns `## Notes: for each such gate`
into `## Gate results: for each such gate` on the one `printf` line
that holds it, and changes nothing else. `mutate.sh` exits 3 and runs
nothing when an expression changes nothing. The suite took 6 minutes 20
seconds here at planning, beside two other suites. Paste the failing
assertions and the restore line directly below this paragraph.

*Result, GATES, 2026-12-28.* Against `selftest.sh gates` in the working tree: five
assertions failed, AC-1, AC-2 and AC-4 as this entry says, and no older one. The
file was restored.

    === mutate: scripts/gates.sh (1 line(s) changed by s/## Notes: for each such gate/## Gate results: for each such gate/) ===
      1459 -   printf '     ## Notes: for each such gate, one line carrying the gate id and the run\n'
      1459 +   printf '     ## Gate results: for each such gate, one line carrying the gate id and the run\n'
    FAIL HARNESS-178 AC-1: step 3 sends it to ## Notes, one line with the gate id and the run
         expected: 1
         actual:   0
    FAIL HARNESS-178 AC-2: the only line that names ## Gate results says never to write there
         expected: Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section
         actual:        ## Gate results: for each such gate, one line carrying the gate id and the run
         Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section
    FAIL HARNESS-178 AC-2: and the line directly after it says why
         expected: on every full run, and a line put there is lost.
         actual:        URL. CI is a different machine; that is the whole point.
         on every full run, and a line put there is lost.
    FAIL HARNESS-178 AC-4: one blocked gate: the whole path, nothing after it, exit 3
    FAIL HARNESS-178 AC-4: two blocked gates: the same path with the count 2, exit 3
    gates: 1251 passed, 5 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_gates.sh.20261228T203908Z.1461.bak) ===
      1459:   printf '     ## Notes: for each such gate, one line carrying the gate id and the run\n'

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

Planned by `bash scripts/plan.sh write HARNESS-178` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-28): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override.
- RED (2026-12-28): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; no override.
- GREEN (2026-12-28): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; no override.
- DIFF-REVIEW round 1 (2026-12-28): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override.

## Out of scope

- **Any other text.** `procedure.md`, `quality-gates/SKILL.md`,
  `gate-reminder.sh` and the refusal in `phase.sh` already say `##
  Notes`, the gate id and the URL. Follow-ups F-1 and F-2 in `## Notes`
  name two texts that are true and say less; neither is written here.
- **What the readings accept.** `blocked_gate_verdicts` takes a line
  anywhere in the story file, `## Gate results` included. Narrowing it
  to `## Notes` is a different story with its own criteria; this one
  changes what is printed, not what is accepted.
- **Naming the blocked gates in the path.** The path says "that gate"
  and the summary above it names each one. Printing the ids again, or
  the line to paste, is not asked for.
- **A test that `gates.sh` rewrites `## Gate results`.** It is the
  premise of line 12 of the path and was measured at planning; a new
  assertion of behaviour that exists would pass on arrival and owe a
  mutation of its own.
- **The condition, the count and the exit statuses** around the block,
  and the path's lines 1 to 3, 8, 14 and 15.
- **`scripts/check-sigpipe.sh` markers and `sigpipe.test.sh`.** No
  pinned line moves (C-4).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Level: the real `scripts/gates.sh`, run in the suite's fixture. All 14
assertions are in `.claude/tests/gates.test.sh`, at the end of the
`BLOCKED: the environment would not let the gate run` block, each titled
`HARNESS-178 AC-<n>: ...`, all unconditional.

| Criterion | What is asserted | Assertions |
|---|---|---|
| AC-1 | the three new lines of step 3 are in the path once each; the two old lines zero times (whole line, `grep -cxF`) | 5 |
| AC-2 | every line of the path holding `## Gate results`, whole, equals the one C-1 line (so "exactly one" and "which one" are one value); the line directly after it equals the next C-1 line | 2 |
| AC-3 | the four new lines of step 1 once each; the old first line zero times | 5 |
| AC-4 | path and exit status as one value, equal to C-1 with count 1 (C-2's first conf) and with count 2 (C-2's second) | 2 |

`gates` goes 1242 -> 1256 in `floors.conf` and in the copy in
`floors.test.sh`.

## Handoff: RED -> GREEN

**What GREEN writes.** In `scripts/gates.sh`, the `printf` lines inside
`if [ "$blocked" -gt 0 ]` (1450 to 1459) so that they print C-1's fifteen
lines, and `.claude/harness/VERSION` 192 -> 193 (C-7). Nothing else.

**Command** (about 6.5 minutes here):

    bash scripts/attest.sh -- bash scripts/selftest.sh gates

**Files touched in RED:** `.claude/tests/gates.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, and these two
sections. None created. The contract is not amended and no existing
assertion is edited.

**Attested runs**, all on tree `d6f24d765fbce280c690229bb5a97361e9f8cc7b`,
`status: ok`:

| Command | exit | last | log |
|---|---|---|---|
| `bash scripts/selftest.sh gates` | 1 | `1 of 1 harness suite(s) FAILED.` (`gates: 1242 passed, 14 failed`, 385 s) | `.claude/state/attest-logs/20261228T201951Z.2182.log` |
| `bash scripts/selftest.sh floors` | 0 | `1 harness suite(s) passed.` (`floors: 9 passed, 0 failed`) | `.claude/state/attest-logs/20261228T201828Z.136.log` |
| `bash scripts/gates.sh --fast` | 0 | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261228T201933Z.4876.log` |

An earlier attested `gates` run on the same tree (log
`20261228T201828Z.129.log`, exit 2) ran nothing: `run-lock` refused it
because the `floors` run held this worktree's lock. Two self-tests in one
worktree cannot run side by side; use a second clone. `--fast` proves
nothing here, since no gate is configured. `check-sigpipe.sh` and
`check-grep-count.sh`: 0 findings each.

**The failure**, lines 43 to 134 of the `gates` log:

        FAIL HARNESS-178 AC-1: step 3 asks for the CI run of the pull request
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-1: step 3 sends it to ## Notes, one line with the gate id and the run
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-1: step 3 asks for the run's URL
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-1: step 3 no longer asks for the PR CI log
             expected: 0
             actual:   1
        FAIL HARNESS-178 AC-1: step 3 no longer sends it to ## Gate results
             expected: 0
             actual:   1
        FAIL HARNESS-178 AC-2: the only line that names ## Gate results says never to write there
             expected: Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section
             actual:        ## Gate results. CI is a different machine; that is the whole point.
        FAIL HARNESS-178 AC-2: and the line directly after it says why
             expected: on every full run, and a line put there is lost.
             actual:   If the block is a missing tool rather than a policy, bash scripts/doctor.sh
        FAIL HARNESS-178 AC-3: step 1 sends the PO decision to ## Notes
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-3: step 1 asks for the quoted log line and the reason
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-3: step 1 asks for one line per gate with its id
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-3: step 1 names the words that line carries
             expected: 1
             actual:   0
        FAIL HARNESS-178 AC-3: step 1 no longer leaves the section out
             expected: 0
             actual:   1
        FAIL HARNESS-178 AC-4: one blocked gate: the whole path, nothing after it, exit 3
             expected: 1 required gate(s) could not run: the environment refused to launch them.
             This is not a failure and not a pass. Do not retry on a hunch and do not
             treat it as a code defect - read the log, then take the third path:
               1. Record it in the story as a PO decision, in ## Notes: which gate, the
                  quoted log line, and what makes this the environment rather than the
                  code. For each such gate, one line of it carries the gate id and the
                  words "pending CI".
               2. The story may reach REVIEW with that gate marked *pending CI*.
               3. It may not reach DONE until the CI run of the pull request is quoted in
                  ## Notes: for each such gate, one line carrying the gate id and the run
                  URL. CI is a different machine; that is the whole point.
             Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section
             on every full run, and a line put there is lost.
             If the block is a missing tool rather than a policy, bash scripts/doctor.sh
             and docs/wiki/environment.md are where that gets fixed and written down.
             rc=3
             actual:   1 required gate(s) could not run: the environment refused to launch them.
             This is not a failure and not a pass. Do not retry on a hunch and do not
             treat it as a code defect - read the log, then take the third path:
               1. Record it in the story as a PO decision: which gate, the quoted log line,
                  and what makes this the environment rather than the code.
               2. The story may reach REVIEW with that gate marked *pending CI*.
               3. It may not reach DONE until the PR CI log for that gate is quoted in
                  ## Gate results. CI is a different machine; that is the whole point.
             If the block is a missing tool rather than a policy, bash scripts/doctor.sh
             and docs/wiki/environment.md are where that gets fixed and written down.
             rc=3
        FAIL HARNESS-178 AC-4: two blocked gates: the same path with the count 2, exit 3
             expected: 2 required gate(s) could not run: the environment refused to launch them.
             This is not a failure and not a pass. Do not retry on a hunch and do not
             treat it as a code defect - read the log, then take the third path:
               1. Record it in the story as a PO decision, in ## Notes: which gate, the
                  quoted log line, and what makes this the environment rather than the
                  code. For each such gate, one line of it carries the gate id and the
                  words "pending CI".
               2. The story may reach REVIEW with that gate marked *pending CI*.
               3. It may not reach DONE until the CI run of the pull request is quoted in
                  ## Notes: for each such gate, one line carrying the gate id and the run
                  URL. CI is a different machine; that is the whole point.
             Both go in ## Notes, never in ## Gate results: gates.sh rewrites that section
             on every full run, and a line put there is lost.
             If the block is a missing tool rather than a policy, bash scripts/doctor.sh
             and docs/wiki/environment.md are where that gets fixed and written down.
             rc=3
             actual:   2 required gate(s) could not run: the environment refused to launch them.
             This is not a failure and not a pass. Do not retry on a hunch and do not
             treat it as a code defect - read the log, then take the third path:
               1. Record it in the story as a PO decision: which gate, the quoted log line,
                  and what makes this the environment rather than the code.
               2. The story may reach REVIEW with that gate marked *pending CI*.
               3. It may not reach DONE until the PR CI log for that gate is quoted in
                  ## Gate results. CI is a different machine; that is the whole point.
             If the block is a missing tool rather than a policy, bash scripts/doctor.sh
             and docs/wiki/environment.md are where that gets fixed and written down.
             rc=3

After the last line, the suite's end:

    gates: 1242 passed, 14 failed
    FAIL gates  did 1242 units of work, below the floor of 1256 in .claude/tests/floors.conf

**Why it is the right failure.** The run is real, the path is found and its
status is 3; each assertion fails on the text alone. The new lines are
absent, the old ones present, and the `actual` of AC-4 is today's ten-line
path. The other 1242 pass.

**Controls, watched on the frozen script and on a scratch clone with C-1
built:**

| Assertion | expected | RED measured | built |
|---|---|---|---|
| AC-1, three new lines | 1, 1, 1 | 0, 0, 0 | 1, 1, 1 |
| AC-1, two old lines | 0, 0 | 1, 1 | 0, 0 |
| AC-2, the line holding `## Gate results` | `Both go in ...` | step 3's second line | as expected |
| AC-2, the line after it | `on every full run, ...` | `If the block is a missing tool ...` | as expected |
| AC-3, four new lines | 1, 1, 1, 1 | 0, 0, 0, 0 | 1, 1, 1, 1 |
| AC-3, the old line | 0 | 1 | 0 |
| AC-4, both | C-1 and `rc=3` | ten lines and `rc=3` | as expected |

**It can go green.** Scratch clone of `7185ee7` with these three test files
and C-1's text, taken from this story's Contract, in `scripts/gates.sh`:
`gates: 1256 passed, 0 failed` (exit 0, floor 1256 met);
`sigpipe: 91 passed, 0 failed` with the suite unedited; `floors` 9 of 9;
both checkers 0 findings.

**Mutations**, each one `sed` expression on the built script in the clone,
run against an extract of the suite (its setup and the BLOCKED block, 20
assertions), not the whole suite:

| Mutation | What goes red |
|---|---|
| DV-1's: `## Notes: for each such gate` -> `## Gate results: for each such gate` | 5: AC-1 "sends it to ## Notes", both AC-2, both AC-4 |
| step 3 `the CI run of` -> `the CI log of` | 3: AC-1 "asks for the CI run", both AC-4 |
| step 1 loses `, in ## Notes` | 3: AC-3 "sends the PO decision to ## Notes", both AC-4 |
| `"pending CI"` loses its quotes | 3: AC-3 "names the words", both AC-4 |
| the line `on every full run, ...` dropped | 3: AC-2 "the line directly after", both AC-4 |
| step 2 reworded | 2: both AC-4 |
| an empty line printed after the path | 2: both AC-4 |
| `exit 3` -> `exit 4` | 3: both AC-4 and the older `and exits 3, distinct from a failure` |
| the count printed as a literal 1 | **1: AC-4 "two blocked gates"** |

Every change to the wording turns both AC-4 assertions red, so no wording
mutation is caught by exactly one. The hard-coded count is the only one
measured that is; as an expression on the built file:
`/refused to launch them/s/"[$]blocked"$/1/` (checked to change that one
line). DV-1 as written changes one line and should give the five above.

**DV-1 is declined by RED.** It puts the defect back, and in RED the defect
is what the script prints. The first row of the table is a scratch-clone
measurement on my own build, not the verification: GATES owns that.

**Passes on arrival:** none of the 14.

**What the tests pin, and what they do not.** Pinned: the printed bytes from
the count line to the end of the output, and the status. Not pinned: how the
lines are quoted or how many `printf` calls there are, and the empty line
before the count line (C-1 states it; the criteria's path starts after it,
so keep it).

**Traps.**

- The path's capture ends in `rc=<status>`, so an empty line after the last
  line fails AC-4 too.
- The lines are `printf` formats: `"pending CI"` is safe in single quotes,
  and an apostrophe or a `%` in the text would not be.
- Keep `pending CI` on step 2's line; an older assertion reads it (floating).
- F-3's stderr line about `c137.count` appears in these runs too, now at
  line 4714 of the suite. It is not a failure and not this story's.

**C-4 checked against the tree.** Every `gates.sh:<n>` under `.claude/tests/`
is as listed (103, 949, 428, 432, 233, 331, 112, 640), all above 1449, and
`scripts/`, `.claude/hooks/` and `.github/` hold none. `sigpipe.test.sh`
needs no edit.

**Model:** `claude-opus-5-6`; the plan's row for RED is `opus`, and the
dispatch named no override that I could see.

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

### Round 1 (HARNESS-178, `git diff 39f4db2...HEAD`, tip 02ea375)

What this change does: After a run in which a required gate could not start, `scripts/gates.sh` prints a short set of steps. Those steps now send both the "pending CI" line and the CI run URL to `## Notes`, one line per gate with the gate id, and say never to put them in `## Gate results`, which the script rewrites. Ten printed lines become fifteen; the condition, the count and the exit statuses are untouched.

No findings. What I checked:

- **A reader who follows the text line for line passes both checks.** I ran this in a fixture built with the suite's own helpers from a scratch clone: one required gate `unit` blocked, story `T-1` active on its branch, and the real `gates.sh --story T-1`.
  - Nothing written: `blocked_gate_verdicts` gives `gate unit unsaid norun`.
  - Step 1 followed (`- unit: pending CI` in `## Notes`): `gate unit pending norun`, the value block 3e of `check-boundaries.sh` accepts at REVIEW.
  - Step 3 followed (`- unit: https://github.com/o/r/actions/runs/123456` in `## Notes`): `gate unit pending run`.
  - Both lines survived a further full run, and `phase.sh set T-1 REVIEW` then `phase.sh set T-1 DONE` both went through.
- **The new warning is true.** In the same fixture, a line carrying the id, "pending CI" and a URL placed in `## Gate results` (the old instruction) read `pending run`. After the next full run the verdict was back to `unsaid norun` and the line was gone from the file.
- **The wording agrees with the other holders.** `blocked_gate_verdicts` in `.claude/hooks/lib.sh`, block 3e's two refusals, `pending_ci_check` in `scripts/phase.sh`, steps 3 to 5 of the quality-gates skill and `gate-reminder.sh` line 286 all say `## Notes`, one line, gate id plus "pending CI" or the run URL.
- **No active story, or a run refused a record.** The block is unconditional and printed after the "(not recorded: ...)" line, as before. It still says "record it in the story", which predates this change; nothing new in it is false there.
- **Nothing reads the path.** A grep over `.claude/tests`, `.claude/hooks`, `.claude/skills`, `.claude/harness`, `scripts`, `.github`, `README.md` and `CLAUDE.md` for the old and new phrases finds only `gates.sh` and the new block of `gates.test.sh`. No `gates.sh:<n>` pin at or below line 1450 exists in the tree.
- **The printed bytes match C-1.** No line is over 77 characters, and there is no apostrophe or backtick inside the single-quoted formats.
- **The new tests.** There are 14 assertions labelled `HARNESS-178 AC-`, matching the floor rise from 1242 to 1256 in `floors.conf` and in the copy in `floors.test.sh`. The block uses its own variable (`path_178`) and leaves `out` and `rc` alone, and the test that follows writes its own `project.conf`. The whole-path comparison in AC-4 closes with `rc=3`, so a line added, dropped, reordered or reworded anywhere in the path fails it.
- **Tree checks.** `check-sigpipe.sh` and `check-grep-count.sh` both exit 0 on a clone of the tip.

Load assumed: one person or agent at a terminal reading the output of one run; the change is fixed text with no scaling concern.

Not checked: I did not re-run the `gates` suite or any other suite, and relied on the attested counts for those. I did not run `check-boundaries.sh` on the fixture itself, only the shared reading it calls and its case table by reading.

The worktree is unchanged (`git status` clean) and nothing I started is still running. The scratch clone and experiment script are in `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h178-review` (`clone\` and `exp1.sh`); the temporary fixture is removed.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-28T20:38:38Z
    commit: f76e90b (working tree had uncommitted changes)
    tree:   64f7de9c2c4f28e10883ba381e5e91dfc257f5af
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

**PO decisions (planning, 2026-12-28).**

1. *Type `fix`, no epic, no `depends_on`.* The criteria reproduce a
   wrong instruction from a real run. HARNESS-177 is where the finding
   was written and it is DONE; nothing here builds on a decision still
   open, so there is no ordering to declare. HARNESS-176 and 177 carry
   no epic either.
2. *The wording follows the four texts that are right*: "CI run", "the
   gate id and the run URL", `## Notes`. The reason is not taste: a
   quoted log line with no URL on the gate's line is refused at DONE
   (read from `blocked_gate_verdicts`, `.claude/hooks/lib.sh`, lines
   2154 to 2172: `grep -qiE "$id.*https?://|https?://.*$id"`).
3. *The path says why, in one sentence* (lines 12 and 13 of C-1). The
   user's words are "in ## Notes, not ## Gate results", and the reason
   is what stops the next reader from tidying the line back beside the
   record. It is the one place the path still names `## Gate results`,
   which is why AC-2 compares that line whole.
4. *Step 1 is in, as AC-3, pending Q-1.* Reason in Q-1.
5. *The line count is not kept.* Keeping ten lines would have moved no
   line number, and none needed protecting: every pinned line of
   `gates.sh` is above the block (C-4). The text is five lines longer
   because it now says two things it did not.

**Q-1, for the user (returned by the planning dispatch; it could not
ask).** Does this story also correct step 1 of the path?

- *Recommended, and what the criteria are written for: yes.* Step 1
  today says "Record it in the story" and names no section and no
  form. `check-boundaries.sh` refuses the pull request at REVIEW unless
  one line carries the gate id and the words `pending CI`, and the
  procedure asks for that line in `## Notes`. It is the same printed
  path, the same block of the same script and the same suite; leaving
  it out ships a path whose step 3 is exact and whose step 1 is not.
- *The other answer: step 3 only.* Then AC-3 is struck, lines 4 to 7 of
  C-1 go back to today's two lines of step 1, line 12 begins `That line
  goes in ## Notes, never in ## Gate results:` (wording to settle), the
  path is thirteen lines, and AC-4 and DV-1's line numbers follow. That
  is a change to the criteria, so it is made while the story is still
  PLANNED, or under `## Amendments` after.

**Follow-ups proposed, not scope.**

- **F-1. `.claude/commands/complete-story.md`, line 145**, says "DONE
  only once the PR's CI log for it is quoted". It names no section, so
  it is not the wrong instruction, but "log" is the word this story
  takes out of `gates.sh`: what is read for is the run's URL.
- **F-2. `scripts/check-boundaries.sh`, lines 459 and 463**, tell the
  reader to record the decision and to quote the run "in the story",
  with the one-line form and no section. True, since the reading takes
  a line anywhere; less than the procedure says. Changing them moves
  assertions in `boundaries.test.sh`.
- **F-3. Observed, cause not known.** `gates.test.sh` printed one line
  on stderr in the scratch clone and still ended `1242 passed, 0
  failed`, exit 0: `line 4641: <fixture>/.claude/state/c137.count: No
  such file or directory`. Seen once with the prototype applied and
  once on the unchanged clone of `39f4db2`, so it is not this story's.
  Not looked into.

**Other holders of the instruction (one `grep`, read by hand).** Over
the whole tree outside `.git`, `.claude/state` and the story files, for
"in ## Gate results" with and without backticks, and for the path's own
phrases. `scripts/gates.sh` lines 1456 and 1457 are the only place that
tells a reader to quote anything in `## Gate results`. The other hits
are true statements that `gates.sh` records itself there
(`.claude/agents/feature-developer.md` line 77, a copy of it in
`attest.test.sh`, `gates.test.sh` line 2276). `README.md` line 329 says
"DONE only once the PR's CI run for it is quoted", with no section.
`docs/wiki/audits/world007-brief-2026-09-10.md` is a dated record and
says the gate id and the URL.

**What was measured at planning, and how (2026-12-28).** In a scratch
clone of `39f4db2` outside the repository and in fixtures the clone's
`_lib.sh` made; in the tree nothing was written but this file, and no
gate and no self-test was run in it.

- *The defect, from a real run.* C-2's first `project.conf` in a
  `make_project_fixture` fixture, `bash scripts/gates.sh`: exit 3, and
  the ten-line path of `## Context`, step 3 ending `quoted in` / `##
  Gate results.` One line of the path holds `## Gate results`, none
  holds `## Notes`.
- *The premise.* A fixture story on its branch with C-6 of
  HARNESS-177's `project.conf`, `bash scripts/gates.sh --story T-1`
  (exit 3, recorded); one line with `types` and a URL added by hand
  inside `## Gate results` and one in `## Notes`; committed; the same
  command again. After the second run the first line was gone and the
  second was there.
- *The brief's line numbers.* The block is lines 1449 to 1460 (the
  `if` and its `fi`); the two lines of step 3 are 1456 and 1457, as F-2
  of HARNESS-177 says. `gate-reminder.sh` says "## Notes, never ## Gate
  results" in a comment at line 281 and the note itself is line 286.
- *Which suites hold the words.* `gates.test.sh` lines 643 and 645, and
  no other (C-5).
- *Pinned line numbers.* C-4.
- *The prototype.* C-1's fifteen lines put into the clone's `gates.sh`
  in place of lines 1450 to 1459 (1488 lines in the file). The blocked
  run's path then equals the block in C-1 as this file holds it, byte
  for byte (`cmp`, with `N` set to 1), and the two-gate run prints
  fifteen lines beginning `2 required gate(s)`; both exit 3. With it:
  `gates: 1242 passed, 0 failed` (6 min 12 s) and `sigpipe: 91 passed,
  0 failed` (2 min 4 s), side by side; `check-sigpipe.sh` and
  `check-grep-count.sh`, 0 findings each. An earlier wording of
  fourteen lines gave the same two results and `gate-reminder: 172
  passed, 0 failed`. No assertion for this story was written; that is
  RED's.
- *DV-1's expression.* `s/## Notes: for each such gate/## Gate results:
  for each such gate/` through `mutate.sh` on the prototype, with `true`
  as the command: one line changed, line 1459. The suite was not run
  against it, since there is no assertion yet for it to turn red.
- *The id.* HARNESS-178 was free right before the file was created: no
  story file, no local or remote branch after `git fetch`, and `gh pr
  list --state open` returned an empty list.


**Q-1 answered by the user (2026-12-28): yes, fix both.** AC-3 stands and C-1 is
the fifteen-line path as written; no other clause changes.

**PLANNED → RED (2026-12-28).** No second PLANNED dispatch: the one above was made
the same day against `39f4db2`, still the tip of main, and covered the checklist
(criteria, contract, holders, deferred verification). No gate is configured in this
repository, so the `gates` suite is the evidence and CI runs it on the pull request.
No epic, so no done-when.

**RED checked by the orchestrator (2026-12-28).** All three attested runs `fresh` on
tree d6f24d765fbc, none run again: `gates` exit 1, 1242 passed, 14 failed; `floors`
exit 0; `gates.sh --fast` exit 0 with nothing configured. I read the whole test diff
and the log: each of the 14 fails on the printed text, none on the status, and no
older assertion fails. `mutate.sh --check` clean.

**GREEN checked by the orchestrator (2026-12-28).** I read the whole diff: only the
`printf` lines of the block and `VERSION`. Both attested runs `fresh`, `exit: 0`, on
tree 638b854a6b75, none run again: `gates` 1256, `sigpipe` 91, `gate-reminder` 172,
`floors` 9, 0 failed; `gates.sh` passes with nothing configured. Every control in
the handoff has its built value; the developer also compared both paths with C-1
byte for byte (`cmp`) outside the suite.

**GATES (2026-12-28).** DV-1 passed; its output is in `## Deferred verifications`. The
one mutation of the handoff's table with a single predicted catch, in a throwaway
clone at `ffdb426`: with the count printed as a literal 1, `gates` went to 1255
passed, 1 failed, `HARNESS-178 AC-4: two blocked gates: the same path with the count
2, exit 3`, and the file was restored. `mutate.sh --check` clean; the tree is back on
the one GREEN's `gates` run (1256 passed) judged, and that record is `fresh`.

- GATES (2026-12-28): GREEN's full gate run stands, tree 64f7de9c2c4f; not run again.
- Self-test left to CI at GATES → REVIEW (2026-12-28): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- selftest-windows (2026-12-28): success on 1cc9dcb, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52382757782, 16m8s, `25 harness suite(s) passed.`
