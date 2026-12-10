---
id: HARNESS-152
title: plan.sh after recommends a new session for the next story
slug: plan-sh-after-recommends-a-new-session-f
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-152-plan-sh-after-recommends-a-new-session-f
depends_on: []      # none. It shares the floors files and VERSION with every other open harness story (HARNESS-153, 157, 162 to 164, 166, 168 on ea4c87d): collisions, which touches: declares. Run them one after another
touches: [scripts/plan.sh, .claude/tests/plan.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the plan suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, item 15: "A fresh
session per story" (evidence CY2-8). The audit lists it under "Needs the
user's decision", and the user decided: the harness suggests it and never
enforces it. This story is that suggestion, one line in the report
`bash scripts/plan.sh after <id>` prints when a story closes.

**Why.** An orchestrating session re-sends everything it has read on every
turn. A session that goes straight on to the next story carries the closed
story's procedure, reports and logs into every call of the new one. The
audit found one clean_calendar session that carried 60 stories, and
estimates 10 to 12% of tokens for the habit. That estimate is evidence, not
a measurement, and no criterion depends on it.

**Today (main at `ea4c87d`, release 174; `scripts/plan.sh` is byte-identical to
`4986995`, release 165, where this story was first planned).** `cmd_after` in `scripts/plan.sh`
prints `After <id>:`, then a `Next:` block (the command and the reason
`cmd_next` gives), then `Alongside:`, `In flight:`, `Blocked:` and `Epic:`
when they have something to say. `phase.sh set <id> DONE` prints it, and the
orchestrator relays it to the user as printed (`procedure.md`, REVIEW →
DONE). Nothing in it mentions the session.

**After.** When the report is for a story that has just closed and names a
next story to start, the `Next:` block ends with one more line recommending
a new session for it. It is a recommendation: the report still exits 0,
nothing reads the line, and nothing refuses a story started in the same
session.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh plan`, and CI runs every suite on the PR
(`selftest.sh --ci` skips nothing when the diff changes a harness path, and
`scripts/plan.sh` is one). `bash scripts/gates.sh --list` on `ea4c87d`: all
eight gates `<unconfigured>`, so `required_gates` stays empty.

## Acceptance criteria

- **AC-1** — Given a backlog in which story `A` is DONE and story `C` is
  startable, when `bash scripts/plan.sh after A` runs, then the `Next:`
  block is three lines: `Next:      /<command> C`, the reason line as
  today, and Contract C-1's line with `A` in it, byte for byte, as a whole
  line. The line occurs exactly once in the output, directly after the
  reason line and before the blank line that ends the block. *Control:* the
  same call on `4986995` prints a two-line block and no line containing
  `new session`.
- **AC-2** — Given the same backlog, when `bash scripts/plan.sh after` runs
  with no id, or with an id that names no story file, then the output holds
  no line containing `new session`: with no story just closed there is no
  session to leave. Given a backlog with nothing startable, when
  `bash scripts/plan.sh after A` runs, then the `Next:` block is
  `Next:      no new story is startable.` as today and holds no such line.
- **AC-3** — Given any of those calls, when it runs, then it exits 0, prints
  nothing on stderr, and every other line of its output is byte for byte
  what `4986995` prints: the header, the command and reason, `Alongside:`,
  `In flight:`, `Blocked:` and `Epic:`. Given `bash scripts/phase.sh set A DONE`
  in a fixture, then it still succeeds and still prints the report, the new
  line included. The line is never a refusal: no script reads it.

## Contract

**Writes:** `scripts/plan.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

Every line number below was read on `ea4c87d` (release 174), 2026-12-10.
`scripts/plan.sh`, `scripts/phase.sh`, `.claude/tests/plan.test.sh` and
`.claude/tests/phase.test.sh` are byte-identical there to `4986995` (release
165), the commit the criteria name: `git diff 4986995 ea4c87d` over those four
files prints nothing. So "what `4986995` prints" and "what today's tree
prints" are the same thing, and a test that pins today's output pins the
criteria's baseline.

**C-1. The line.** Eleven spaces of indent (`cmd_after`'s `IND`, line 762,
the column the reason line starts in), then:

    Start it in a new session: this one re-sends what it read for <closed> on every turn. A recommendation; nothing checks it.

`<closed>` is the id given to `after`, as given. One line, no wrapping, ASCII
only: 125 bytes plus the id (136 with `HARNESS-171`, measured).

**C-2. When it prints.** Both must hold:

- the id given names a story file: `cfile` is set (line 760), the condition
  that already prints the `After <id>:` header (line 890) and runs the epic
  check (line 876);
- at least one story is startable: `start_ids` is not empty (line 789), the
  condition that already builds `Next:      /<command> <id>` (line 792).

It is the last line of that block (`blocks[0]`), so it sits directly after
the reason line. An `Alongside:` block always follows when a story is
startable (lines 800 to 851 add one in every branch), so the blank line AC-1
names is always there.

It does not depend on the closed story's phase: `after` already prints its
header for any id that names a story, and `/complete-story` relays the report
with the story at REVIEW. There is no special case either for an id that is
itself the `Next:` story (`after <id>` typed by hand for a PLANNED story): the
line prints, naming that id. No criterion covers that call, no test pins it,
and it stays GREEN's by default, not a behaviour anyone may rely on.

**The reference shape**, measured on a scratch copy of `ea4c87d`; GREEN may
write it another way if the output is the same. One statement after line 792:

```bash
    [ -n "$cfile" ] && blocks[0]="${blocks[0]}"$'\n'"${IND}Start it in a new session: this one re-sends what it read for $closed on every turn. A recommendation; nothing checks it."
```

`plan.sh` runs under `set -uo pipefail` with no `-e` (line 22), so a false
`[ -n "$cfile" ]` there ends nothing. `cmd_after`'s header comment (lines 737
to 757) may gain a sentence about the line; "ALWAYS EXITS 0, STDOUT ONLY"
stays true and stays written.

**C-3. What does not change.** `cmd_next`, `story_walk`, the `Alongside:`
judgement, the exit status (always 0, `return 0` on line 897) and stdout-only
output. Measured on `ea4c87d`: `after HARNESS-171`, `after` and
`after NOPE-1` each exit 0 with an empty stderr. `scripts/phase.sh` is not
written: line 208 runs `bash "$ROOT/scripts/plan.sh" after "$id" || true`
after tidy's census (lines 199 to 206) and one blank line (207), and prints
whatever it prints. No `Tidy:` or `tidy:` line is part of `after`'s own
output; the census is `phase.sh`'s and comes before the report.
`procedure.md`'s REVIEW → DONE block (lines 498 to 503) says the report is
relayed "as printed", so the line reaches the user with no edit there.

**C-4. Existing assertions that hold whole outputs, in
`.claude/tests/plan.test.sh`.** The `after` describe starts at line 2415;
`after_run` is lines 2437 to 2440 and captures stdout, stderr and the status
separately. Exactly **one** existing expectation gains the line:

- lines 2540 to 2543, `AC-1..AC-4: after A prints exactly the Contract's
  report for this backlog` (`after_run A`, line 2518): A names a story file
  and C is startable.

The others must not change, and each is one of AC-2's cases:

| Lines | Call | Why no line |
|---|---|---|
| 2596 to 2598 | `after_run`, compared with `AFTER_A_BODY` | no id |
| 2599 to 2601 | `after_run NOPE`, compared with `AFTER_A_BODY` | the id names no story file |
| 2616 to 2623 | `after_run`, fixture N, O, P | no id |
| 2634 to 2639 | `after_run`, lone N | no id |
| 2697 to 2706 | `after_run X1` | nothing startable |
| 2742 to 2747 | `after_run Q1` | nothing startable |
| 2753 to 2756 | `after_run`, empty backlog | no id, nothing startable |

So `AFTER_A_BODY` (lines 2522 to 2539) is **not** edited: two of the calls
that compare against it must stay without the line. RED adds a second body
for the `after A` call and points line 2543 at it. The other `after_run`
calls (2660, 2673, 2714, 2724) are read by whole-line needles (`aline`,
`grep -cxF`) and prefix counts, none of which the line can match or move.

Measured, the reference shape against the **unedited** suite:
`plan: 311 passed, 1 failed`, the one red being line 2540's assertion. That
is the whole of what the change does to the suite as it stands.

`.claude/tests/phase.test.sh` is not written. Lines 148 to 205 read the
report `phase.sh set K-1 DONE` prints: line 170 captures
`plan.sh after K-1` live, lines 172 to 177 require the DONE output to end
with a blank line and exactly that capture (K-2 is startable there, so after
GREEN the capture holds the line), and lines 178 to 184 read by whole line
and order. Lines 270 to 339 (HARNESS-066) compare the same way against live
`after Q-1` and `after Q-2`. That suffix equality is AC-3's `phase.sh`
clause: it fails if `phase.sh` drops or alters any line of the report, the
new one included, and the plan suite is what says the report holds the line.
RED's handoff says it ran `bash scripts/selftest.sh phase` and what it
printed. Baseline floor: `phase 73`.

**C-5. Oracle partition.** Every criterion is **mechanical**: pin the line
and its position exactly. Nothing is settled-by-document or oracle-free, and
nothing is to be invented or tuned.

**C-6. Baseline the story may read out, not re-derive** (audit CY2-8): one
clean_calendar session carried 60 stories; the estimate is 10 to 12% of
tokens. No criterion depends on it.

**C-7. The tests.** All in the existing `after` describe, with its helpers
(`after_run`, `aline`, `acount`, `IND`, `C_REASON`). The shape below was run
on a scratch copy, and the counts in C-8 and under `## Deferred
verifications` are its counts. RED may reword labels and restructure; if the
number of assertions changes, RED restates every count that follows from it.

After `AFTER_A_BODY` (line 2539), and replacing the expectation on line 2543:

```bash
h152_line() { printf '%sStart it in a new session: this one re-sends what it read for %s on every turn. A recommendation; nothing checks it.' "$IND" "$1"; }
H152_NEXT_A="Next:      /complete-story C
${IND}$C_REASON
$(h152_line A)"
AFTER_A_CLOSED_BODY="$H152_NEXT_A
${AFTER_A_BODY#*$'\n'*$'\n'}"
assert_eq "AC-1..AC-4: after A prints exactly the Contract's report for this backlog" \
  "After A:

$AFTER_A_CLOSED_BODY" "$a_out"
assert_eq "HARNESS-152 AC-1: the Next block of after A is three lines" \
  "$H152_NEXT_A" "$(awk 'p && $0 == "" { exit } index($0, "Next:") == 1 { p = 1 } p { print }' <<<"$a_out")"
assert_eq "HARNESS-152 AC-1: the line occurs exactly once" "1|1" \
  "$(aline "$(h152_line A)")|$(acount 'new session')"
```

Before line 2596 (`a_out` is overwritten, so after every `after A`
assertion), and after each of the two existing equalities there:

```bash
after_run D
assert_eq "HARNESS-152 AC-1: the line names the id given" "1|1|0|1|0|" \
  "$(aline 'After D:')|$(aline "$(h152_line D)")|$(aline "$(h152_line A)")|$(acount 'new session')|$a_rc|$a_err"
after_run
# ... the existing no-id equality, unchanged ...
assert_eq "HARNESS-152 AC-2: no id, no line" "0|1|0|" \
  "$(acount 'new session')|$(aline 'Next:      /complete-story C')|$a_rc|$a_err"
after_run NOPE
# ... the existing NOPE equality, unchanged ...
assert_eq "HARNESS-152 AC-2: an id that names no story, no line" "0|1|0|" \
  "$(acount 'new session')|$(aline 'Next:      /complete-story C')|$a_rc|$a_err"
```

After line 2707 (`after_run X1`, nothing startable):

```bash
assert_eq "HARNESS-152 AC-2: nothing startable, no line" "0|1|1|0|" \
  "$(acount 'new session')|$(aline 'After X1:')|$(aline 'Next:      no new story is startable.')|$a_rc|$a_err"
```

What each is for:

| Assertion | Criterion | In RED |
|---|---|---|
| line 2540, new expectation | AC-1 (the whole report), AC-3 (every other line unchanged) | red |
| the Next block is three lines | AC-1 (three lines, the position, the blank line after) | red |
| the line occurs exactly once | AC-1 (once; whole line) | red |
| `after D` names D | AC-1 (`<closed>` is the argument, not a constant and not the Next id), C-2 (any phase: D is at RED), AC-3 (exit, stderr) | red |
| no id, no line | AC-2, AC-3 | green on arrival |
| an id that names no story, no line | AC-2, AC-3 | green on arrival |
| nothing startable, no line | AC-2, AC-3 | green on arrival |

Needles: every presence is a whole line (`aline`, `grep -cxF`); every
absence (`acount 'new session'` is 0) travels in the same `assert_eq` as a
presence from the same run, so an empty output cannot pass it. The three
that are green on arrival say nothing in RED, where no line exists anywhere:
DV-2 earns the first two, and the third rests on the existing equality at
lines 2698 to 2706, which any added line breaks. The handoff lists all
three as passed on arrival and says so.

**C-8. Floors.** The story adds **6** assertions, all unconditional, and
changes the expectation of one. `plan` goes 312 → **318** in both places, in
the RED commit: `.claude/tests/floors.conf` line 59 (`floor | plan | 312`)
and the hand-copied table in `.claude/tests/floors.test.sh` line 161
(`plan 312`). RED adds its paragraph to the history at the foot of
`floors.conf`, in the form the HARNESS-171 one has. No other floor moves.

Measured for this story, 2026-12-10, Windows host, local, on scratch copies
of `ea4c87d` (`git archive`, outside the worktree):

| Tree | `bash scripts/selftest.sh plan` |
|---|---|
| `ea4c87d` as it is | `plan: 312 passed, 0 failed` |
| reference shape, suite unedited | `plan: 311 passed, 1 failed` |
| C-7's tests, `plan.sh` unedited (what RED sees) | `plan: 314 passed, 4 failed` |
| C-7's tests and the reference shape (what GREEN sees) | `plan: 318 passed, 0 failed` |
| reference shape, suite unedited, `phase` suite | `phase: 73 passed, 0 failed` |

`selftest.sh`'s floor counts passes, so until GREEN lands a `plan` run also
prints `FAIL plan  did 314 units of work, below the floor of 318`: expected
in RED. The suite takes about seven minutes on this host under load.

**C-9. VERSION.** GREEN bumps `.claude/harness/VERSION` to the next free
release with the real date of the commit: **175** on `ea4c87d`, where the
file reads `174 (2026-12-10)`. If `main` has taken 175 by the time GREEN
commits, take the next free number; `check-boundaries.sh` asks only that the
file changed.

**C-10. Callers.** No exported signature changes. `cmd_after [<closed-id>]`
keeps its argument, its exit status and its stream, and `plan.sh after` has
one call site in code: `scripts/phase.sh` line 208, which prints the report
unread. Everything else that names it is prose telling an agent to relay it
as printed, and none describes the report line by line:
`.claude/harness/procedure.md` (lines 500, 503, 540, 666),
`.claude/commands/complete-story.md` (158), `audit-mutations.md` (43),
`security-audit.md` (54), `setup-environment.md` (76),
`.claude/agents/lead-po.md` (162), `.claude/harness/rules.md` (344) and
`CLAUDE.md` (21, 177). None is edited. No script parses the report's text.

## Deferred verifications

Two entries, each one run of the one suite that holds the assertions
(`rules.md`, "Mutation work per story"). DV-1 is the required "defect put
back". DV-2 is one more than the default, for a stated reason: AC-2 is a
criterion about an absence, so in RED, where the line exists nowhere, every
assertion for it passes, the existing equalities included. Without DV-2
nothing about AC-2 has been seen to fail against the code GREEN wrote.
`plan.sh after` is a report, not a rule over the tree, so no real-tree probe
is owed. Nothing else is earned per story: the exit and stderr fields ride
in assertions these two turn red, and the nothing-startable assertion rests
on an existing equality (Contract C-7).

Both expressions below are written for Contract C-2's reference shape. If
GREEN wrote another shape, the orchestrator chooses the expression against
GREEN's code, keeps what the mutation means, and the expected counts stand.

**DV-1. The defect put back.** With the recommendation removed from
`cmd_after` in `scripts/plan.sh`, the `Next:` block is two lines again and
AC-1's assertions **must** fail. RED cannot run this: in RED there is no
line to remove. **Owner: GATES.**

`` bash scripts/mutate.sh scripts/plan.sh '/Start it in a new session: this one re-sends/d' -- bash scripts/selftest.sh plan ``

In the reference shape the statement is a line of its own, so deleting it
leaves today's `cmd_after`. If GREEN put the text on a line that holds
anything else, use `'s/Start it in a new session/Start it in a session/'`
instead: the same four assertions are whole-line or `new session` needles.

**Expected: exactly 4 assertions red, `plan: 314 passed, 4 failed`**,
measured (it is RED's own run, Contract C-8): line 2540's
`AC-1..AC-4: after A prints exactly the Contract's report for this backlog`,
and the three labelled `HARNESS-152 AC-1` (the Next block is three lines,
the line occurs exactly once, the line names the id given). The three
`HARNESS-152 AC-2` assertions stay green. Paste the failing assertions and
the restore line here.

**DV-1 result (GATES, 2026-12-10): caught, as predicted.** Run by the orchestrator in `D:/adh-HARNESS-152` on the GREEN commit; 4 red, exactly the four named, the three `HARNESS-152 AC-2` green; file restored and verified.

```
=== mutate: scripts/plan.sh (1 line(s) changed by /Start it in a new session: this one re-sends/d) ===
=== mutate: running bash scripts/selftest.sh plan ===
    FAIL AC-1..AC-4: after A prints exactly the Contract's report for this backlog
    FAIL HARNESS-152 AC-1: the Next block of after A is three lines, the new-session line last, before the blank line
    FAIL HARNESS-152 AC-1: the new-session line occurs exactly once, as a whole line
    FAIL HARNESS-152 AC-1: the new-session line names the id given (D, at RED), exit 0, empty stderr
plan: 314 passed, 4 failed
FAIL plan  did 314 units of work, below the floor of 318 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-152/.claude/state/mutations/scripts_plan.sh.20261210T205222Z.550.bak) ===
```

**DV-2. Earns AC-2.** With the `cfile` condition dropped, so that the line
prints whenever a story is startable, a call with no id or with an id that
names no story file prints it, and AC-2's assertions **must** fail. RED
cannot run this either. **Owner: GATES.**

`` bash scripts/mutate.sh scripts/plan.sh 's/\[ -n "\$cfile" \] && blocks\[0\]=/blocks[0]=/' -- bash scripts/selftest.sh plan ``

Dry-run for this story, 2026-12-10: that expression, with `sed`, on a copy
of the reference shape changed exactly the one line, and the result ran.
`mutate.sh` itself was not run and the worktree was not touched.

**Expected: exactly 6 assertions red, `plan: 312 passed, 6 failed`**,
measured on a scratch copy with C-7's tests: the two labelled
`HARNESS-152 AC-2` for no id and for an id that names no story, and four
existing equalities, `after with no id prints the same report without the
header, exit 0`, `after with an id that names no story prints the report
without a header, exit 0`, `AC-3: with nothing able to join, ...` and
`AC-3: a lone startable story gets Next and run-one-at-a-time, and nothing
else`. Every `HARNESS-152 AC-1` assertion and `HARNESS-152 AC-2: nothing
startable, no line` stay green. Paste the failing assertions and the restore
line here.

**DV-2 result (GATES, 2026-12-10): caught, as predicted.** Same run order, after DV-1; 6 red, exactly the six named, every `HARNESS-152 AC-1` and the nothing-startable assertion green; file restored and verified. `bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation; nothing of a previous run is in the tree.`

```
=== mutate: scripts/plan.sh (1 line(s) changed by s/\[ -n "\$cfile" \] && blocks\[0\]=/blocks[0]=/) ===
=== mutate: running bash scripts/selftest.sh plan ===
    FAIL after with no id prints the same report without the header, exit 0
    FAIL HARNESS-152 AC-2: no id, no new-session line, exit 0, empty stderr
    FAIL after with an id that names no story prints the report without a header, exit 0
    FAIL HARNESS-152 AC-2: an id that names no story, no new-session line, exit 0, empty stderr
    FAIL AC-3: with nothing able to join, Alongside says run one at a time and still names why each was left out
    FAIL AC-3: a lone startable story gets Next and run-one-at-a-time, and nothing else
plan: 312 passed, 6 failed
FAIL plan  did 312 units of work, below the floor of 318 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-152/.claude/state/mutations/scripts_plan.sh.20261210T205847Z.38264.bak) ===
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

Planned by `bash scripts/plan.sh write HARNESS-152` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-147 to 152 from the runtime audit, round 2 ("no-risk" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
- PLANNED re-check (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; dispatched from `/advance-story` in `D:/adh-HARNESS-152` at `ea4c87d`, no override in its brief.
- RED (2026-12-10): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- GREEN (2026-12-10): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- DIFF-REVIEW (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; round 1, no findings, `Verdict: Ship.`
## Out of scope

- **Enforcing it.** No hook, lock or script reads the session, and none may
  refuse a story because of it. The user asked for a suggestion.
- **Detecting whether the session is long.** The line prints whenever a
  story has closed and another can start. `plan.sh` cannot see a session.
- **`plan.sh <id>`, `plan.sh next` and `phase.sh board`.** Only `after`
  changes.
- **The audit's item 12** (`plan.sh` recommending `/complete-story` for
  stories in flight). That needs the user's decision and is not in this
  group.
- **`CLAUDE.md`, `rules.md` and the commands.** None describes the report
  line by line.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

One level: the existing integration suite `.claude/tests/plan.test.sh`, inside
its `after` describe (HARNESS-018's), which runs the real `scripts/plan.sh
after` against a fixture backlog and captures stdout, stderr and the exit
status separately (`after_run`). Every criterion is mechanical (Contract
C-5), so every assertion is a byte comparison or a whole-line count. New
helper: `h152_line <id>` prints Contract C-1's line exactly (11-space `IND`,
then the sentence with `<id>`). New values: `H152_NEXT_A` (the expected
three-line `Next:` block for `after A`) and `AFTER_A_CLOSED_BODY`
(`AFTER_A_BODY` with its first two lines replaced by `H152_NEXT_A`).
`AFTER_A_BODY` itself is not edited (Contract C-4).

| Assertion (label) | Fixture / call | AC | In RED |
|---|---|---|---|
| `AC-1..AC-4: after A prints exactly the Contract's report for this backlog` (existing, expectation now `AFTER_A_CLOSED_BODY`) | A DONE, C startable; `after A` | AC-1 (whole report, line once, its position), AC-3 (every other line byte for byte) | red |
| `HARNESS-152 AC-1: the Next block of after A is three lines, the new-session line last, before the blank line` | `after A`; awk extracts from `Next:` to the first blank line | AC-1 (three lines, order, the blank line ending the block) | red |
| `HARNESS-152 AC-1: the new-session line occurs exactly once, as a whole line` | `after A`; `aline` (whole line) and `acount 'new session'` | AC-1 (once, whole line, no other line holds `new session`) | red |
| `HARNESS-152 AC-1: the new-session line names the id given (D, at RED), exit 0, empty stderr` | `after D` (D in flight at RED) | AC-1 (`<closed>` is the argument, not A and not C), Contract C-2 (any phase), AC-3 (exit 0, empty stderr) | red |
| `HARNESS-152 AC-2: no id, no new-session line, exit 0, empty stderr` | `after` | AC-2, AC-3 | green on arrival (earned by DV-2) |
| `HARNESS-152 AC-2: an id that names no story, no new-session line, exit 0, empty stderr` | `after NOPE` | AC-2, AC-3 | green on arrival (earned by DV-2) |
| `HARNESS-152 AC-2: nothing startable, no new-session line, exit 0, empty stderr` | `after X1`, nothing startable | AC-2, AC-3 | green on arrival (rests on the existing whole-report equality for `after X1`, which any added line breaks) |

Unchanged and still holding AC-2/AC-3 cases (Contract C-4's table): the
no-id and `NOPE` equalities against `AFTER_A_BODY`, the N/O/P, lone-N,
`X1`, `Q1` and empty-backlog whole-output equalities. AC-3's `phase.sh set A
DONE` clause is held by `.claude/tests/phase.test.sh` (not edited): its
suffix equality against a live `plan.sh after K-1` capture, where K-2 is
startable, so after GREEN the capture holds the line and `phase.sh` must
print it.

Out of scope pinned cheaply: none beyond the above; `plan.sh <id>`, `next`
and `board` are covered by their existing whole-output assertions, which
this story does not touch.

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

Written by `test-developer`, 2026-12-10, in `D:/adh-HARNESS-152`, tree as
`ea4c87d` plus this RED's edits. Resolved model: Opus 5.5
(`claude-opus-5-5`), as the dispatch itself reports; no override in the brief.

**Commands.**

- the tests: `bash scripts/selftest.sh plan` (about seven minutes on this
  host; 436 s this run). Recorded with `bash scripts/attest.sh -- bash
  scripts/selftest.sh plan`.
- `phase.sh`'s side of AC-3: `bash scripts/selftest.sh phase`.
- the floor table's own check: `bash scripts/selftest.sh floors`.

**Runs, all local, Windows host, 2026-12-10, tree `1c51f59d`:**

| Command | `last:` | Log | Result |
|---|---|---|---|
| `bash scripts/attest.sh -- bash scripts/selftest.sh plan` | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261210T190605Z.796.log` | `plan: 314 passed, 4 failed`, plus the floor FAIL (expected in RED) |
| `bash scripts/attest.sh -- bash scripts/selftest.sh phase` | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261210T191335Z.35836.log` | `phase: 73 passed, 0 failed` (unchanged, floor 73) |
| `bash scripts/attest.sh -- bash scripts/selftest.sh floors` | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261210T191522Z.44002.log` | `floors: 9 passed, 0 failed` (both copies of the `plan` floor agree at 318) |
| `bash scripts/attest.sh -- bash scripts/gates.sh --fast` | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261210T191531Z.44380.log` | admissible: every gate unconfigured, nothing a test file trips |

**The failure, verbatim from the plan log** (the long whole-report
expectation is abbreviated to its differing region; the log has it whole):

```
    FAIL AC-1..AC-4: after A prints exactly the Contract's report for this backlog
         expected: After A:
         
         Next:      /complete-story C
                    C is an ordinary cycle: a contract to work from, 1 criteria, nothing deferred, no dependency waiting. Run it end to end.
                    Start it in a new session: this one re-sends what it read for A on every turn. A recommendation; nothing checks it.
         
         Alongside: can start now, in parallel with C - no two of these, and no story in flight, declare a shared path:
         ...
         actual:   After A:
         
         Next:      /complete-story C
                    C is an ordinary cycle: a contract to work from, 1 criteria, nothing deferred, no dependency waiting. Run it end to end.
         
         Alongside: can start now, in parallel with C - no two of these, and no story in flight, declare a shared path:
         ...
    FAIL HARNESS-152 AC-1: the Next block of after A is three lines, the new-session line last, before the blank line
         expected: Next:      /complete-story C
                    C is an ordinary cycle: a contract to work from, 1 criteria, nothing deferred, no dependency waiting. Run it end to end.
                    Start it in a new session: this one re-sends what it read for A on every turn. A recommendation; nothing checks it.
         actual:   Next:      /complete-story C
                    C is an ordinary cycle: a contract to work from, 1 criteria, nothing deferred, no dependency waiting. Run it end to end.
    FAIL HARNESS-152 AC-1: the new-session line occurs exactly once, as a whole line
         expected: 1|1
         actual:   0|0
    FAIL HARNESS-152 AC-1: the new-session line names the id given (D, at RED), exit 0, empty stderr
         expected: 1|1|0|1|0|
         actual:   1|0|0|0|0|

plan: 314 passed, 4 failed
FAIL plan  did 314 units of work, below the floor of 318 in .claude/tests/floors.conf
```

**Why it is the right failure.** The suite loads and runs to the end (318
assertions executed), so nothing is red for want of a helper or a fixture.
Each of the four is red only for the missing line: the whole-report diff is
exactly one line, the Contract's, between the reason line and the blank line;
the block extract is the two-line block today's `cmd_after` prints; the
counts are 0 where 1 is required; and in the `after D` field list the
`After D:` header (1), the absence of A's line (0), exit 0 and empty stderr
all already hold - only D's line (0, want 1) and the `new session` count (0,
want 1) differ. No other assertion in the suite went red, so AC-3's "every
other line unchanged" holds today as the baseline it is meant to be. Counts
match Contract C-8's prediction exactly.

**Files touched.**

- `.claude/tests/plan.test.sh` - the `after` describe only: helper
  `h152_line`, values `H152_NEXT_A` and `AFTER_A_CLOSED_BODY` after
  `AFTER_A_BODY`; the `after A` whole-report expectation now
  `AFTER_A_CLOSED_BODY`; six new assertions (see `## Test plan` for AC per
  assertion). `AFTER_A_BODY` itself is unedited, as Contract C-4 requires.
- `.claude/tests/floors.conf` - `plan` 312 -> 318, and a HARNESS-152
  history paragraph at the foot.
- `.claude/tests/floors.test.sh` - its hand-copied table, `plan 318`.
- this story: `## Test plan`, this handoff.

Not touched: `scripts/plan.sh`, `scripts/phase.sh`,
`.claude/tests/phase.test.sh`, `.claude/harness/VERSION`.

**Export shape.** None to pin: the tests drive `bash scripts/plan.sh after
[<id>]` as a process. What they fix is the output, byte for byte: GREEN adds
Contract C-1's line, eleven spaces then the sentence with the given id, as
the last line of the `Next:` block (`blocks[0]`), only when `cfile` is set
and `start_ids` is non-empty - one statement per Contract C-2's reference
shape. Not constrained: how it is written (one statement or more, where in
`cmd_after`), whether the header comment gains a sentence, and what prints
for `after <id>` where `<id>` is itself the Next story (C-2 says no test pins
it; none does).

**Passed on arrival, and what earns each.**

| Assertion | Why it says nothing yet | What earns it |
|---|---|---|
| `HARNESS-152 AC-2: no id, no new-session line, exit 0, empty stderr` | no line exists anywhere in RED | DV-2 (owner GATES), which drops the `cfile` condition and must turn it red |
| `HARNESS-152 AC-2: an id that names no story, no new-session line, exit 0, empty stderr` | same | DV-2 |
| `HARNESS-152 AC-2: nothing startable, no new-session line, exit 0, empty stderr` | same | the existing whole-output equality for `after X1` (`AC-5: no startable story - Next says so ...`), directly above it, which any added line breaks; not separately mutated (Contract C-7) |

Each absence (`acount 'new session'` is 0) rides in one `assert_eq` with a
whole-line presence from the same run, so an empty output fails it.

**Negative controls and deferred verifications: declined in RED.** I could
not run DV-1 or DV-2: both mutate the line GREEN has not yet written, and in
RED there is nothing to remove or unguard. Owner: GATES. Expected values,
as claims until GATES measures them against the shipped `cmd_after`:

| Control | Mutation | Expected | Measured in RED |
|---|---|---|---|
| DV-1, defect put back | delete the new-session statement | `plan: 314 passed, 4 failed`, the same four FAILs as above; the three `HARNESS-152 AC-2` green | the equivalent state is today's `plan.sh`, which gave exactly `314 passed, 4 failed` with those four (this RED's run) |
| DV-2, earns AC-2 | drop `[ -n "$cfile" ] &&` | `plan: 312 passed, 6 failed`: `HARNESS-152 AC-2` no id and NOPE, plus the existing `after with no id ...`, `after with an id that names no story ...`, `AC-3: with nothing able to join, ...`, `AC-3: a lone startable story gets Next and run-one-at-a-time, and nothing else` | not measurable in RED; the planner's scratch-copy measurement stands as the prediction |

**Checked against the tree.** Contract C-10's caller list: `grep` for
`plan.sh after` / `cmd_after` over `scripts`, `.claude/hooks`, `.github`,
`.claude/{agents,commands,harness}` and `CLAUDE.md` finds one code call site,
`scripts/phase.sh:208` (prints the report unread), plus the prose lines C-10
lists (procedure.md 500, 503, 540, 666; complete-story.md 158;
audit-mutations.md 43; security-audit.md 54; setup-environment.md 76;
lead-po.md 162; rules.md 344; CLAUDE.md 21, 177) and nothing else. No
script parses the report. Contract C-4's line numbers and helpers
(`after_run`, `aline`, `acount`, `IND`, `C_REASON`, D at RED, X1 with
nothing startable) matched the tree as described; no Contract block was
amended.

**For GREEN.** Nothing changes the approach. After writing the line, the
expected result is `plan: 318 passed, 0 failed` with the floor met, and
`phase: 73 passed, 0 failed` (its suffix equality against a live `after
K-1` capture then carries the line through `phase.sh set K-1 DONE`).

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

Dispatched at GATES → REVIEW, 2026-12-10, as a fresh `lead-po` on the
DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`),
as the dispatch reports; no override in its brief. It ran beside the
`--changed` self-test and wrote nothing in the worktree. Its report, as
returned:

**Summary.** `plan.sh after <id>` now ends its `Next:` block with one line
recommending the next story be started in a new session, naming the id it was
given, printed only when the id names a story file and some story is
startable. The rest of the diff is six new assertions and one changed
expectation in the plan suite, the `plan` floor 312 → 318 in both places, and
VERSION 174 → 175.

**Findings.** None.

**What was checked.**

- The statement (`scripts/plan.sh:798`): `blocks` is declared empty above and
  the `Next:` block is the first one added, so `blocks[0]` is always it. The id
  is concatenated as text, never used as a `printf` format, so a `%` or a
  backslash in it cannot change the output. `plan.sh` runs without `set -e`, so
  a false `[ -n "$cfile" ]` ends nothing.
- Callers: `scripts/phase.sh:208` is the one code call site and prints the
  report unread. Nothing in `scripts/`, `.claude/hooks/` or `.github/` reads
  `after`'s `Next:` block; the `Next:` at `phase.sh:124` and `doctor.sh:261`
  are separate printers.
- Relay prose: `procedure.md` (498-503, 540, 666), `complete-story.md:158`,
  `lead-po.md:162` and `rules.md:344` say to relay the report as printed and
  none describes it line by line. `audit-mutations.md`, `security-audit.md` and
  `setup-environment.md` call `after` with no id, so they never get the line.
- Odd ids, on a scratch copy of HEAD outside the worktree, against the real
  backlog:

  | Id given | Line printed? |
  |---|---|
  | `HARNESS-171` | yes, naming it |
  | `harness-171` (matches on the Windows filesystem) | yes, naming it as typed |
  | `../stories/HARNESS-171` | yes, naming it as typed |
  | `"HARNESS-171 "` (trailing space) | no |
  | `HARNESS-171.md/../HARNESS-171` | no |
  | empty | no |
  | `NOPE-1` | no |
  | `HARNESS-17*` | run did not finish in the reviewer's time limit; by reading, the path is quoted, no glob expands, no line |

  The two odd spellings that print the line already printed the
  `After <id>:` header with the same spelling before this story, and Contract
  C-1 says "as given", so this is not new behaviour.
- Tests: every presence is a whole-line needle and every absence rides in one
  `assert_eq` with a presence from the same run, so an empty output cannot
  pass. The `after D` assertion separates "the argument" from a constant and
  from the Next id. The floor table in `floors.test.sh` agrees with
  `floors.conf`.
- Load assumed: one user running a CLI report; the change adds one string
  join.

**Not checked:** exit status and stderr on the reviewer's own inputs (its runs
piped through `head`, which killed the script; it relies on the suite's
assertions and the Contract's measurements), and the `HARNESS-17*` run.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-10T20:33:27Z
    commit: 1e84a17 (working tree had uncommitted changes)
    tree:   f1e1a09b4e16e069244153bb31f8fd4900c56292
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

- Planned 2026-12-08 from the runtime audit, round 2, "no-risk" group. The
  group's rule: remove only work whose result is already known, or add a
  check; no test, gate, check or phase-lock verdict gets weaker. This story
  adds one line to a report.
- The wording in Contract C-1 is the PO's. If the user wants other words,
  that is a change to C-1 before RED and to nothing else.
- Re-planned 2026-12-10 on `ea4c87d` (release 174), by a `lead-po` dispatch
  on the PLANNED row. Re-verified there: `git diff 4986995 ea4c87d` is empty
  for `scripts/plan.sh`, `scripts/phase.sh`, `.claude/tests/plan.test.sh` and
  `.claude/tests/phase.test.sh`, so the criteria's baseline is today's tree
  and no criterion changed; every line number in the Contract was re-read;
  `after` exits 0 with an empty stderr with an id, without one and with an id
  that names no story; `plan.sh after` has one call site in code
  (`phase.sh` line 208). Corrected in the Contract: only one existing
  whole-output expectation gains the line (line 2540), not several, and
  `AFTER_A_BODY` itself must not, because the no-id and missing-id calls
  compare against it. Added: the reference shape, the tests and their
  counts (C-7, C-8), VERSION 175 (C-9), the callers (C-10) and DV-2.
  Measured on scratch copies outside the worktree; the table is in C-8.
- No epic (`epic:` is empty), so there is no epic done-when to check and
  closing this story prints no `Epic:` line.
- The line also prints for `after <id>` when `<id>` is itself the `Next:`
  story (typed by hand for a PLANNED story). Contract C-2 leaves that as it
  falls, unpinned. Put to the user in the PLANNED report as a note, not a
  blocker.
- PLANNED -> RED (2026-12-10, `/advance-story`): the re-check dispatch above
  re-pinned the Contract on `ea4c87d` and added DV-2. Its two open points for
  the user, neither blocking RED, are taken at the PO's defaults and put to
  the user in the report: the line also prints for `after X` typed by hand
  for the startable `X` itself (left unpinned, C-2); C-1's wording stands.
  Either can still change by amending the Contract block in RED.
- RED (2026-12-10), orchestrator check: staged diff is C-7's tests in
  `plan.test.sh` (the after A expectation repointed to
  `AFTER_A_CLOSED_BODY`, `AFTER_A_BODY` unedited, 6 assertions added), plan
  floor 312 -> 318 in both files; `scripts/` has no diff. `attest.sh check`
  on `bash scripts/selftest.sh plan`: `fresh`, `exit: 1`, log
  `20261210T190605Z.796.log` reads `plan: 314 passed, 4 failed`, the four
  FAILs being line 2540's whole report and the three `HARNESS-152 AC-1`
  assertions, each for want of C-1's line: the right failure. `phase`:
  `fresh`, `exit: 0`, 73/0. `gates.sh --fast`: `fresh`, `exit: 0`, `All
  required gates passed (0 ran, 5 unconfigured, 0 known).`
- GREEN (2026-12-10), orchestrator check: staged diff is C-2's reference
  shape word for word on its own line (798) plus a header-comment paragraph,
  and VERSION 174 -> 175 (origin/main still at 174). `attest.sh check` on
  tree `56cd6abb`, all three `fresh`, `exit: 0`: `selftest.sh plan` log
  `20261210T202506Z.986.log` reads `plan: 318 passed, 0 failed`, floor met;
  `selftest.sh phase` log `20261210T203139Z.384.log` reads 73/0;
  `gates.sh` log `20261210T203326Z.10421.log` reads `All required gates
  passed (0 ran, 7 unconfigured, 0 known).` I ran nothing myself.
- GATES (2026-12-10): GREEN's full gate run stands, tree f1e1a09b4e16e069244153bb31f8fd4900c56292; not run again. DV-1 and DV-2 run by the orchestrator through `mutate.sh`, results under `## Deferred verifications`; `mutate.sh --check` clean.
- Self-test at GATES → REVIEW (2026-12-10): `selftest-needed: run` (5 harness paths). `--floors` named `floors` and `plan`, run alone first: `floors: 9 passed, 0 failed` / `1 harness suite(s) passed.`; `plan: 318 passed, 0 failed` / `1 harness suite(s) passed.` Then `bash scripts/attest.sh -- SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`, header `selftest: --changed — 16 of 38 suite(s) selected: dispatch doctor floors grep-count host-load lib phase phase-guard plan procedure refresh reporting security-audit shipped-docs sigpipe worktree`; `attest.sh check`: `fresh` on tree `56cd6abb`, `exit: 0`, `duration: 442s`, `last: 16 harness suite(s) passed.` (floors audit: 3025 executed, 3025 declared).
- Diff review round 1 (2026-12-10): `lead-po` on `fable`, resolved Fable 5.2; no findings, `Verdict: Ship.`
- DONE (2026-12-10): merged as #249 (merge `781c753`). CI on `fbe8089`: gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48650980582 (2 m 41 s; `38 harness suite(s) passed.`, floors 10714 executed / 10648 declared), boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48650980502 (11 s). No limit near. The DONE report printed by `phase.sh set HARNESS-152 DONE` carried the new line, naming HARNESS-152.
