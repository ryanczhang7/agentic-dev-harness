---
id: HARNESS-171
title: A punctuated dotted id is pinned to the bare story, not the dotted one
slug: a-punctuated-dotted-id-is-pinned-to-the
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-171-a-punctuated-dotted-id-is-pinned-to-the
depends_on: [HARNESS-170]      # true ordering: HARNESS-170 built the strip loop and the AC-3 describe, with its twin fixture, that this story adds to; its diff review round 1 left the finding this story closes. It shares procedure.test.sh, the floors files and VERSION with nearly every open harness story: collisions, which touches: declares
touches: [.claude/tests/procedure.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite, which CI runs in full on the PR
---

## Context

HARNESS-170's diff review, round 1 (`docs/backlog/stories/HARNESS-170.md`,
`## Diff review`), left one Should-fix, routed RED, which the orchestrator
declined and offered as a follow-up. This story is that follow-up. No epic;
no wiki page constrains it (`docs/wiki/` has no `architecture.md` in this
repository).

**The rule that nothing pins.** HARNESS-170's Contract C-1 says of the strip
loop in `scripts/procedure.sh`: "The whole trailing run goes ... The loop
does not stop at the longest prefix that has a story file: `X.,` becomes
`X`, never `X.`, even when `X..md` exists. Reaching a dotted id requires
typing it exactly." The shipped loop (line 61 on `c24b373`) does that: it
has no file test. But no assertion runs that input. HARNESS-170's AC-2 runs
`F-GREEN.,` where no `F-GREEN..md` exists, and its AC-3 runs `TWIN-1.`
typed exactly. A later change that makes the loop stop at the longest
prefix with a story file would serve `TWIN-1.,` the dotted story's block,
and all 740 assertions of the suite would stay green.

**Why it is worth one small story.** The cost of the regression is the
wrong story's phase procedure, handed to an orchestrator that then acts on
it; and "stop when a story file is found" is exactly the change a
well-meaning later edit would make, because it reads as more helpful. The
rule is a decision the user was asked to overrule or accept (HARNESS-170
`## Notes`, decision 3). Today it lives only in a closed story's prose.

**This story changes no behaviour.** `scripts/procedure.sh` is not written.
The new assertions pass on arrival against the shipped script, so they are
tests written against code that already exists, and are earned by one
mutation (`## Deferred verifications`), which is also the story's "defect
put back".

**Measured for this story**, 2026-12-09, on a `git archive` copy of
`c24b373` (release 172) in a scratch directory, Windows host; nothing was
written to this tree's test or script files:

| Tree | `bash scripts/selftest.sh procedure` |
|---|---|
| the copy, unchanged | (CI on PR #246, and HARNESS-170's GREEN record) `procedure: 740 passed, 0 failed` |
| the copy, with Contract C-2's three lines added | `procedure: 744 passed, 0 failed` |
| that, with DV-1's expression applied to `scripts/procedure.sh` | `procedure: 742 passed, 2 failed`, the two byte-equality assertions of AC-1, one per mode |

**The gate that would fail if this broke.** Every gate is unconfigured in
this repository; the artifact is judged by the `procedure` suite
(`bash scripts/selftest.sh procedure`), which CI runs in full on the PR.

**Shares files with its siblings.** `.claude/tests/procedure.test.sh`, the
two floors files and `.claude/harness/VERSION` are written by nearly every
open harness story. Those are collisions, declared in `touches:`: run it
one at a time, never beside another.

## Acceptance criteria

"The set" is the four characters `,` `.` `;` `:`, as in HARNESS-170.

- **AC-1** — Given two stories with files, `<id>.` and `<id>`, at different
  phases that each have a block (in the suite's fixture, `TWIN-1.` at RED
  and `TWIN-1` at GATES, both files present), when
  `bash scripts/procedure.sh '<id>.,'` runs, then it exits 0 and its output
  is, byte for byte, the parts for `<id>`'s phase with every `$1` replaced
  by `<id>`: with no `--parts`, the parts `head`, that phase's block,
  `returns`, `rules`, `finish`; with `--parts phase,returns,rules`, that
  phase's block, `returns`, `rules`. The whole trailing run of the set is
  removed, and the removal does not stop at `<id>.` although `<id>.` has a
  story file. *Control:* in the same fixture state, `<id>.` typed exactly
  gets `<id>.`'s own phase parts with `$1` as `<id>.` (HARNESS-170 AC-3's
  existing assertion, which this story relies on and does not repeat), so
  the dotted story is reachable and its print is a different one. And on a
  script whose removal stops at the longest prefix that has a story file,
  the output for `'<id>.,'` is `<id>.`'s parts, and this criterion's byte
  comparison fails in both modes (DV-1).
- **AC-2** — Given `.claude/tests/procedure.test.sh` and
  `scripts/procedure.sh` as they are on `c24b373`, when the suite runs
  after this story, then every assertion that was in it still passes, with
  no assertion removed and no needle changed, and `scripts/procedure.sh` is
  byte for byte what it was: this story adds a guard and changes no
  behaviour.

## Contract

**Writes:** `.claude/tests/procedure.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason. The acceptance
criteria are frozen; this section is not. One thing is **not** RED's to
amend, because it is criterion text and HARNESS-170's settled rule: for
`'<id>.,'` with both files present, the answer is `<id>`'s parts, never
`<id>.`'s.

Every line number below was read on `c24b373` (release 172), 2026-12-09.

**C-1. What is under test, and that it is not written.** The step in
`scripts/procedure.sh`, lines 58 to 63, unchanged by this story:

```bash
# An id typed with sentence punctuation after it (HARNESS-170).
if [ -n "$id" ] && ! { valid_story_id "$id" && [ -f "$ROOT/docs/backlog/stories/$id.md" ]; }; then
  bare="$id"
  while :; do case "$bare" in *[,.\;:]) bare="${bare%?}" ;; *) break ;; esac; done
  [ -z "$bare" ] || id="$bare"
fi
```

For `TWIN-1.,`: the id as typed is not valid (`,` is not an id character),
so the guard on line 59 lets it in; the loop on line 61 removes `,` and then
`.` with no file test between them, leaving `TWIN-1`; step 4 finds
`TWIN-1.md` at GATES. The file test exists only in the guard, on the id as
typed. That is the property AC-1 pins: one file test, before the loop, none
inside it.

**C-2. The test, in `.claude/tests/procedure.test.sh`.** One
`h136_expect_parts` call per mode, inside the existing
`HARNESS-170 AC-3` describe (line 2735), in its `for a in
"${H170_MODES[@]}"` loop (lines 2738 to 2751), placed **after** the existing
`'TWIN-1.'` call (lines 2745 to 2746) and **before** the
`rm -f ".../TWIN-1..md"` on line 2747, which is the only point in the loop
where both twin files exist. No new describe, no new helper, no new
fixture, and no existing line changed. The shape, which RED may reword in
the label but not in the arguments:

```bash
  # shellcheck disable=SC2086
  h136_expect_parts "HARNESS-171 AC-1 [$w] 'TWIN-1.,', while TWIN-1. at RED and TWIN-1 at GATES both have story files, gets TWIN-1's GATES parts with \$1 as TWIN-1: the whole run goes, and the strip does not stop at TWIN-1." \
    "$H136_SYN" TWIN-1 "$pb" TWIN-1., $a
```

What each argument is, read from the helper (lines 2311 to 2319) and the
loop:

- `"$H136_SYN"`: the synthetic procedure file the describe already uses.
- `TWIN-1` (third): the id `h136_cut` fills `$1` with in the expected text.
- `"$pb"`: the bare twin's parts, already set on lines 2740 to 2741:
  `head,GATES,returns,rules,finish` with no `--parts`, and
  `GATES,returns,rules` with `--parts phase,returns,rules`.
- `TWIN-1.,` then `$a`: what the script is run with. `$a` is the mode from
  `H170_MODES` (line 2654): nothing, or `--parts phase,returns,rules`. These
  are the two modes every HARNESS-170 describe uses; `--parts all` is not
  one of AC-3's modes and is not added (with `all`, the phase does not
  matter, so it could not tell the two stories apart).

Each call makes two assertions (`exits 0`, and `stdout is, byte for byte,
the parts ... as this suite cuts them`), so the story adds **4** assertions,
all unconditional. The label begins `HARNESS-171 AC-1` although it sits in a
HARNESS-170 describe, so a red line names the story that owns it.

The placement is load-bearing in both directions. Before line 2745 would
also work; after line 2747 would not, because with `TWIN-1..md` removed the
new call is HARNESS-170's AC-3 control with a comma added, and passes on a
script that stops at a prefix with a file. The describe's last line (2752)
already removes both twin files, so the fixture every later describe sees
is unchanged (AC-2).

**The control, and why no standing assertion is added for it.** The needle
is a byte comparison against `TWIN-1`'s GATES cut. It could pass vacuously
only if that cut were byte-identical to `TWIN-1.`'s RED cut, the answer the
defect gives. Three things already rule that out, and a fourth assertion
would repeat them: (1) the existing call on lines 2745 to 2746 asserts, in
the same pass and the same fixture state, that `TWIN-1.` gets the RED cut
with `$1` as `TWIN-1.`; (2) `h136_same` (lines 2299 to 2305) refuses an
empty expectation; (3) DV-1, measured for this story, turns exactly the two
byte comparisons red, one per mode, which can only happen if the two cuts
differ in each mode. RED confirms (3)'s premise cheaply and says so in the
handoff: `h136_cut "$H136_SYN" TWIN-1. "$pd"` and `h136_cut "$H136_SYN"
TWIN-1 "$pb"` differ, in both modes.

**C-3. Floors.** RED raises `procedure` from **740 to 744** in
`.claude/tests/floors.conf` (line 61, and a history comment appended at the
end of the file, after line 2008, in the form the HARNESS-170 entry on
lines 1998 to 2008 uses: `# HARNESS-171 (RED, <date>) raised procedure 740
-> 744: 4 unconditional assertions ...`, with the baseline and the measured
counts) and in `floors.test.sh`'s `COUNTS` table (line 163, `procedure
740`) alike. Baseline: CI on PR #246, `procedure: 740 passed, 0 failed`.
No other floor moves. If RED's label or count differs from this block, RED
amends the block and the numbers follow the suite, never the other way.

**C-4. VERSION.** `.claude/harness/VERSION` goes to the next free release
number, with the real date. *Amended in RED, 2026-12-10:* that number is
**174**, not 173. Reason: HARNESS-151 (merged as #247, `b3ff3c0`) took 173,
and this branch was rebased onto it, so `VERSION` here already reads
`173 (2026-12-10)`; a second 173 would not be a bump. If another story takes
174 before GREEN, GREEN takes the next free number and says so. (Originally:
"173 if no other story has taken it by then; `main` is at `172
(2026-12-10)`".) `check-boundaries.sh` refuses a harness
change that does not bump it. The file classifies as `harness`
(`bash scripts/classify.sh .claude/harness/VERSION`), so any phase may write
it; GREEN does, since it is the only thing GREEN has to do (C-5).

**C-5. The phases, since nothing here is red.** The story is a `fix` whose
"bug" is a missing guard, so the usual shape bends in two places, both
stated here so nobody improvises:

| Phase | What happens |
|---|---|
| RED | adds C-2's two calls and C-3's floors. The suite is **green**: `procedure: 744 passed, 0 failed`, and `floors` passes. That is the expected RED for a test written against existing code, not a failed RED; the handoff says so and names DV-1 as what earns the assertions. RED does not edit `scripts/procedure.sh`, and does not invent a failing test to have something red |
| GREEN | a no-op for `scripts/procedure.sh`: bumps VERSION (C-4), runs the full gates, and shows `git diff c24b373 -- scripts/procedure.sh` empty |
| GATES | the orchestrator runs DV-1 and pastes the result |

**C-6. Callers and shared code.** No export changes signature and no
script is written. The four call sites of `procedure.sh`
(`.claude/commands/advance-story.md:14`,
`.claude/commands/complete-story.md:12`, `.claude/agents/lead-po.md:158`,
`CLAUDE.md:179`) are untouched.

**C-7. The oracle partition.** AC-1 is **mechanical**: an exit code and a
byte comparison, pinned exactly by C-2; nothing is open-ended. The expected
answer is **settled**, read out of HARNESS-170's Contract C-1 and not
re-derived or re-argued. AC-2 is mechanical: the existing suite, and an
empty `git diff` on the script. Nothing is oracle-free.

**C-8. Test-only dependencies.** None.

## Deferred verifications

One entry: the story's whole mutation budget (`rules.md`, "Mutation work per
story"). It is at once the mutation that **earns** AC-1's assertions, which
pass on arrival against code that already exists, and the story's **"defect
put back"**: the defect this story guards against is a strip that stops at
the longest prefix with a story file, and the mutation is that defect. They
are the same mutation, so there is one entry and not two. It runs against
the one suite that holds the assertion.

**DV-1. Earns AC-1, and is the defect put back.** With the strip loop made
to stop as soon as what is left has a story file, `'TWIN-1.,'` is served
`TWIN-1.`'s RED parts with `$1` as `TWIN-1.`, and AC-1's byte comparison
**must** fail in both modes. RED could run this, since the script exists,
and may measure it on a scratch clone to predict the count; but a
verification is something the orchestrator runs and watches, not a claim it
is handed, and GATES is where the orchestrator runs it, against the tree
the PR will carry. **Owner: GATES.**

`` bash scripts/mutate.sh scripts/procedure.sh 's/bare="\${bare%?}" ;;/bare="${bare%?}"; [ -f "$ROOT\/docs\/backlog\/stories\/$bare.md" ] \&\& break ;;/' -- bash scripts/selftest.sh procedure ``

What the expression does: on line 61 it puts a file test and a `break`
straight after the removal, so that
`` bare="${bare%?}" ;; `` becomes
`` bare="${bare%?}"; [ -f "$ROOT/docs/backlog/stories/$bare.md" ] && break ;; ``
and the rest of the line is as it was. (Written inline, not as a block,
deliberately: in this section a block is read as a pasted result.)

Dry-run for this story, 2026-12-09, with `sed --sandbox -e` (what
`mutate.sh` uses) on a copy of the script from `c24b373`: exactly one line
changed, the result passes `bash -n`, and the copy was restored and compared
equal to this tree's script. `mutate.sh` itself was not run and the real
file was not touched.

**Expected: exactly 2 assertions red, `procedure: 742 passed, 2 failed`**,
measured on the scratch copy with C-2's lines added, both labelled
`HARNESS-171 AC-1 [<mode>] 'TWIN-1.,', ...` and both the byte comparison:

- `[no --parts]`: `stdout is, byte for byte, the parts head,GATES,returns,rules,finish as this suite cuts them`
- `[--parts phase,returns,rules]`: `stdout is, byte for byte, the parts GATES,returns,rules as this suite cuts them`

The two `exits 0` assertions stay green (the mutated script still exits 0),
and no HARNESS-170 or HARNESS-136 assertion goes red: every other
punctuated id in the suite has no story file at any intermediate prefix, so
the mutated loop strips it exactly as far as before. That is itself the
finding the diff review made: 740 assertions cannot see this defect. A count
other than 2, or any red line not labelled `HARNESS-171 AC-1`, is a
mismatch to investigate, not to explain away. If RED reworded the label the
expected lines change with it; the count does not.

The measurement above is of a candidate on a copy, and is the prediction.
The result that counts is the owner's, pasted below as a fenced block: the
`=== mutate:` line, the FAIL lines, the count line and `mutate.sh`'s restore
line.

**Result DV-1:** run 2026-12-10 by the orchestrator in GATES, against the
tree GREEN closed on (`72ce802`), with the command above. Caught at exactly
the predicted count: the two AC-1 byte comparisons, one per mode, and
nothing else; both `exits 0` stayed green. The script was restored and
verified byte for byte, `bash scripts/mutate.sh --check` is clean, and
`git diff --exit-code HEAD -- scripts/procedure.sh` is empty.

```
=== mutate: scripts/procedure.sh (1 line(s) changed by s/bare="\${bare%?}" ;;/bare="${bare%?}"; [ -f "$ROOT\/docs\/backlog\/stories\/$bare.md" ] \&\& break ;;/) ===
=== mutate: running bash scripts/selftest.sh procedure ===
    FAIL HARNESS-171 AC-1 [no --parts] 'TWIN-1.,', while TWIN-1. at RED and TWIN-1 at GATES both have story files, gets TWIN-1's GATES parts with $1 as TWIN-1: the whole run goes, and the strip does not stop at TWIN-1.: stdout is, byte for byte, the parts head,GATES,returns,rules,finish as this suite cuts them
         actual:   differs: expected 504 bytes, got 453; first lines: Act as the **lead-po** orchestrator for TWIN-1., one phase only.|Read `bash scripts/story.sh frontmatter TWIN-1.` first.|
    FAIL HARNESS-171 AC-1 [--parts phase,returns,rules] 'TWIN-1.,', while TWIN-1. at RED and TWIN-1 at GATES both have story files, gets TWIN-1's GATES parts with $1 as TWIN-1: the whole run goes, and the strip does not stop at TWIN-1.: stdout is, byte for byte, the parts GATES,returns,rules as this suite cuts them
         actual:   differs: expected 304 bytes, got 249; first lines: **RED → GREEN.** Check the record for TWIN-1..||
procedure: 742 passed, 2 failed
FAIL procedure  did 742 units of work, below the floor of 744 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_procedure.sh.20261210T172530Z.32.bak) ===
  61:   while :; do case "$bare" in *[,.\;:]) bare="${bare%?}" ;; *) break ;; esac; done
```

The `actual:` byte counts, 453 and 249, are `TWIN-1.`'s RED cut: the
defect's answer, and the control premise RED measured.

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

Planned by `bash scripts/plan.sh write HARNESS-171` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. Dispatched by `/plan-story` on `main` at `c24b373`, with no story active; not from inside `/advance-story`. No override was stated in its brief.
- RED (2026-12-10): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief. A first RED dispatch in a side session, same model, was blocked by that session's sandbox and left nothing (see `## Notes`).
- GREEN (2026-12-10): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override in its brief.
- DIFF-REVIEW round 1 (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override in its brief. Verdict: Ship.

## Out of scope

- **`scripts/procedure.sh`.** Not written, not one byte (AC-2). No new
  behaviour, no reworded comment, no refactor of the loop "while we are
  here". If GREEN finds itself wanting to edit it, the story is wrong: stop
  and say so.
- **Changing the rule.** Whether `X.,` *should* reach `X.` when `X..md`
  exists was decided in HARNESS-170 (Contract C-1; `## Notes`, decision 3)
  and is not reopened. This story pins the decision as shipped.
- **Other runs and other shapes.** `TWIN-1..`, `TWIN-1.;:`, `TWIN-1.,` with
  `--parts all`, a twin whose dotted file is the only one present, three
  nested prefixes with files. One input in two modes kills the defect
  (DV-1); more is exhaustive earning and belongs to `/audit-mutations`.
- **A standing control assertion** that the RED cut and the GATES cut
  differ. Contract C-2 says why the existing assertions and DV-1 already
  cover it.
- **A new describe, helper or fixture story.** The two calls go inside
  HARNESS-170's AC-3 describe and use its twin fixture as it stands.
- **HARNESS-170's story file.** It is the record of what that story shipped
  and is not edited; its declined finding is closed by this story's
  existence, noted here in `## Notes`.
- **Any other suite, floor or script.** `valid_story_id`, the command files,
  `procedure.md`, and every floor but `procedure`.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Level: the existing shell integration suite (`procedure.test.sh` runs the
real `scripts/procedure.sh` in a scratch tree against the synthetic
procedure file). Nothing cheaper can see the strip loop's behaviour, and
nothing more expensive is needed.

- **AC-1** -> two `h136_expect_parts` calls (one per `H170_MODES` mode: no
  `--parts`, and `--parts phase,returns,rules`), labelled
  `HARNESS-171 AC-1 [<mode>] 'TWIN-1.,', ...`, inside the `HARNESS-170 AC-3`
  describe, between the existing `'TWIN-1.'` call and the
  `rm -f .../TWIN-1..md`, i.e. while both twin files exist. Each makes two
  assertions (`exits 0`, and the byte comparison), 4 in all. AC-1's control
  half (`TWIN-1.` typed exactly gets its own RED parts) is HARNESS-170 AC-3's
  existing call, not repeated; its mutation half is DV-1 (owner GATES).
- **AC-2** -> the existing suite, run whole: `procedure: 744 passed, 0
  failed` (740 old + 4 new, none removed or changed), plus
  `git diff c24b373 -- scripts/procedure.sh` empty, shown by GREEN.

## Handoff: RED -> GREEN

**This RED is green on arrival, as Contract C-5 says.** The story adds a
guard against code that already exists; nothing in `scripts/procedure.sh` is
to change. Do not read the green run as a failed RED.

**Command.**

    bash scripts/attest.sh -- bash scripts/selftest.sh procedure
    bash scripts/attest.sh -- bash scripts/selftest.sh floors

**Output (Windows host, local, 2026-12-10, after every RED edit).**

```
procedure: 744 passed, 0 failed

assertion floors: all 1 suite(s) met their declared floor (744 assertions executed, 744 declared).
1 harness suite(s) passed.
```
attest record: `last:     1 harness suite(s) passed.`, tree
`3ae37b1e656c706f6648ea18929b5d69201d7134`, log
`.claude/state/attest-logs/20261210T171443Z.442.log` (line 122 is the count
line).

```
floors: 9 passed, 0 failed

assertion floors: all 1 suite(s) met their declared floor (9 assertions executed, 9 declared).
1 harness suite(s) passed.
```
attest record: `last:     1 harness suite(s) passed.`, same tree, log
`.claude/state/attest-logs/20261210T171547Z.5702.log`.

`bash scripts/attest.sh -- bash scripts/gates.sh --fast`: `last:     All
required gates passed (0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261210T171556Z.6935.log`. This repository's
`project.conf` is unbootstrapped, so `--fast` runs no gate here; the harness
suites above are what judge this story.

The suite prints only FAIL lines, so the four new assertions do not appear by
name in a green log; their presence is the count, 740 -> 744 executed.

**Files touched.**

| File | Change | AC |
|---|---|---|
| `.claude/tests/procedure.test.sh` | 3 lines added after line 2746 (C-2's call, label and arguments verbatim); no other line changed | AC-1 (AC-2 by not changing anything else) |
| `.claude/tests/floors.conf` | line 61 `procedure` 740 -> 744; HARNESS-171 history comment appended at the end | floors for AC-1's 4 assertions |
| `.claude/tests/floors.test.sh` | line 163 `procedure 740` -> `procedure 744` | same |
| `docs/backlog/stories/HARNESS-171.md` | Contract C-4 amended (release 174, reason given there); this section and `## Test plan` | - |

`.claude/harness/VERSION` and `scripts/procedure.sh` untouched.

**Export shape.** None: no module, no import. The tests drive
`scripts/procedure.sh` as a command and compare its stdout byte for byte
with the suite's own `h136_cut` of the synthetic procedure file. They pin the
script's observable output for `'TWIN-1.,'` with both twin files present, and
nothing about how the strip loop is written.

**Passed on arrival, and what earns it.** All 4 new assertions. They are
earned by **DV-1**, owned by **GATES**, not run in RED (the orchestrator runs
it against the tree the PR carries; RED did not run `mutate.sh`). Expected:
exactly 2 red, `procedure: 742 passed, 2 failed`, both the byte comparison,
both labelled `HARNESS-171 AC-1 [<mode>] 'TWIN-1.,', ...`; the two `exits 0`
stay green. The label is C-2's verbatim, so DV-1's expected lines stand
unchanged.

**The control's premise, measured.** The byte comparison could pass
vacuously only if `TWIN-1.`'s RED cut equalled `TWIN-1`'s GATES cut. Measured
with the suite's own `h136_cut`, synthetic file and `H136_MARKS` extracted
into a scratch script (read-only; nothing in the tree written):

| Mode | `h136_cut … TWIN-1. <RED parts>` (defect's answer) | `h136_cut … TWIN-1 <GATES parts>` (expected) | Equal? |
|---|---|---|---|
| no `--parts` | 453 bytes | 504 bytes | differ |
| `--parts phase,returns,rules` | 249 bytes | 304 bytes | differ |

Same numbers the first, blocked RED dispatch measured. That they differ is a
precondition for DV-1's 2 red; confirming the 2 red is GATES's job.

**GREEN's job, all of it.** (1) `.claude/harness/VERSION` -> `174
(<real date>)` (C-4 as amended: 173 is HARNESS-151's); (2) the full gates,
`bash scripts/attest.sh -- bash scripts/gates.sh`; (3) show
`git diff c24b373 -- scripts/procedure.sh` empty (AC-2). No source change.

**Nothing discovered that changes the approach.** Every line number in
Contract C-2 and C-3 held on this tree (describe at 2735, `'TWIN-1.'` call
ending 2746, `rm` at 2747, floors line 61, `floors.test.sh` line 163).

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

### Round 1 (2026-12-10)

Dispatched fresh: `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override in its brief. It wrote nothing in the worktree while the `--changed` self-test ran; its experiments were in a scratch copy outside it.

What this change does: It adds one check, run in two modes, to the `procedure` test suite. The check types a story id with a dot and a comma after it (`TWIN-1.,`) while both `TWIN-1.md` and `TWIN-1..md` exist, and requires the output to be the bare story's (`TWIN-1`, at GATES), not the dotted one's. It raises the suite's assertion floor from 740 to 744 in both floor files and bumps the harness release from 173 to 174; `scripts/procedure.sh` is not changed.

What I checked: the whole diff against `origin/main` (merge base `b3ff3c0`, which is still the remote's `main`), the guarded lines 58-63 of `scripts/procedure.sh`, the `h136_cut` / `h136_same` / `h136_expect_parts` / `h136_story` / `h136_run` helpers, and the HARNESS-170 AC-3 describe the new call sits in. No findings.

- **The new assertion can fail.** I reproduced this on inputs of my own, in a scratch copy outside the worktree, with twin stories `ZED-9.` at RED and `ZED-9` at GATES and the real procedure file:
  - Unchanged script: `ZED-9.,` gives the same bytes as `ZED-9` in both modes (23540 and 20945 bytes), and `ZED-9.` gives different ones (12734 and 10130). So the dotted story is reachable and its print differs in both modes.
  - With the strip made to stop at a prefix that has a story file: `ZED-9.,` gives the dotted story's bytes in both modes. The byte comparison would go red; the exit code stays 0. This matches the DV-1 result pasted in the story (742 passed, 2 failed).
- **The placement before the `rm -f` is what makes it able to fail.** With the dotted file removed, the unchanged script and the defective one gave identical output for `ZED-9.,`. A call placed after the `rm -f` would pass on the defect.
- **No fixture leaks.** The new call creates no file: `h136_expect_parts` writes only the suite's expected and actual output files, which every call overwrites. Each loop pass rewrites both twin files, and the describe's last line still removes both.
- **No existing assertion changed.** The diff to `procedure.test.sh` is three added lines and no removed line. `git diff c24b373 HEAD -- scripts/procedure.sh` and `git diff origin/main...HEAD -- scripts/` are both empty, as AC-2 requires.
- **Floors and release number are consistent.**
  - `floors.conf` line 61 and `floors.test.sh`'s table both say 744, and nothing else in the tree pins 740 for this suite except the history comments.
  - Four new assertions is right: two per call, one call per mode, two modes.
  - `origin/main` reads `173 (2026-12-10)`, so 174 is the next free number.

Not checked: I did not run the full `procedure` suite myself, because a self-test is running in the worktree; the 744 count rests on DV-1's pasted count line (742 + 2) and on that run.

Resolved: Fable 5.2 (claude-fable-5-2), no override reported to me.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-10T17:24:03Z
    commit: 9284e04 (working tree had uncommitted changes)
    tree:   5e90f4fa798832c3b292fc8dd841bcd2b45301a1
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

- **Where this came from.** HARNESS-170, `## Diff review`, round 1, finding
  1 (Should fix, Route: RED): "Nothing pins that a punctuated dotted id goes
  to the bare story". Declined there by the orchestrator, with its reason,
  and offered to the user as a follow-up; this is the follow-up, asked for
  by the user through `/plan-story`.
- **`depends_on: [HARNESS-170]` and the DONE commit.** HARNESS-170 is merged
  (PR #246, merge commit `c24b373`). When this story was planned, the local
  `main` was at `c24b373`, where `docs/backlog/stories/HARNESS-170.md` still
  says `phase: REVIEW`. The DONE commit exists on the remote: `origin/main`
  was at `e350d64` ("HARNESS-170 DONE: merged as #246", the story file only)
  when fetched during planning. Until the local `main` has it,
  `bash scripts/phase.sh set HARNESS-171 RED` will refuse on the dependency.
  The answer is to bring `main` up to date and branch from there, not
  `--force`.
- **Type `fix`, with no bug.** The four story types do not have one for "a
  guard for behaviour that is already right". `fix` is the nearest: it runs
  the ordinary RED, GREEN, GATES path, which a test-file change with an
  earning mutation needs, and `chore` would make `procedure.sh` fail open
  for this story's own id. The cost is that RED has nothing red; Contract
  C-5 says what each phase does instead.
- **A green RED is the expected RED here.** The law's "watched to fail" is
  met by DV-1, per `rules.md` (a test written while the implementation
  already exists is earned by one mutation through `scripts/mutate.sh`).
  `check-boundaries.sh` wants DV-1's result pasted, or `WAIVED`, before
  REVIEW.
- **Every path this story writes classifies as `harness`** (measured with
  `bash scripts/classify.sh`: `.claude/tests/procedure.test.sh`,
  `.claude/tests/floors.conf`, `.claude/harness/VERSION`), so the phase lock
  permits them in every phase. The role split still holds: the Test
  Developer writes the test and the floors, in RED.
- **The scratch measurement.** `git archive HEAD` of `c24b373` into a
  session scratch directory, `git init`, Contract C-2's three lines inserted
  after line 2746, `bash scripts/selftest.sh procedure`: 744 passed, 0
  failed (the floor line read `744 assertions executed, 740 declared`). Then
  DV-1's expression applied with `sed --sandbox -e` to the copy's script:
  one line changed, `bash -n` clean, 742 passed, 2 failed, both labelled
  `HARNESS-171 AC-1`. The copy's script was restored and compared equal to
  this tree's. It is evidence that the criterion, the contract and the
  mutation agree; it is not the test, and nothing in this tree but this
  story file was written.
- Planned 2026-12-09 on `main` at `c24b373` (release 172), no story active,
  by `/plan-story`. The id was checked free immediately before creation:
  the highest story file was HARNESS-170 and no local or remote branch
  names HARNESS-171.
- PLANNED -> RED (2026-12-10, `/advance-story`): the PLANNED checklist was
  discharged by the `/plan-story` `lead-po` dispatch above (resolved Fable
  5.2), not re-dispatched. Orchestrator check: criteria mechanical and
  testable; no configured gate exists in this repository, so the artifact is
  judged by the `procedure` suite, which CI's selftest runs in full; Contract
  pinned (C-1..C-8); no signature changes, callers listed in C-6; DV-1 owned
  by GATES; no epic, so no done-when to check. `main` moved `c24b373` ->
  `e350d64` before RED; that commit touches only `HARNESS-170.md`, so every
  line number in the Contract still holds.
- RED, first dispatch (2026-12-10): `test-developer`, planned `opus`,
  resolved Opus 5.5 (`claude-opus-5-5`). Blocked: the side session it ran in
  may not edit files under `.claude/` (a session sandbox rule, not the phase
  lock). It wrote nothing that stayed: two `sed -i` floor edits made in the
  same batch as the refused Edit were undone with `git checkout`. It did
  confirm C-2's control premise read-only: `h136_cut` of `TWIN-1.` (RED) and
  `TWIN-1` (GATES) differ in both modes (453 vs 504 bytes full, 249 vs 304
  bytes with `--parts phase,returns,rules`). RED is to be re-run from the
  main session.
- RED, second dispatch (2026-12-10), from the main session after rebasing the
  branch onto `origin/main` at `b3ff3c0` (HARNESS-151 DONE; the rebase moved
  no Contract line number). Orchestrator check: the staged diff is C-2's three
  lines after line 2746 and nothing else in `procedure.test.sh`; floors 740 ->
  744 in both files; `scripts/procedure.sh` has no diff against `origin/main`.
  `attest.sh check` on `bash scripts/selftest.sh procedure` and on
  `bash scripts/selftest.sh floors`: both `fresh`, `exit: 0`, tree
  `3ae37b1e`; the procedure log reads `procedure: 744 passed, 0 failed` and
  `744 assertions executed, 744 declared`. Green on arrival, as C-5 says;
  DV-1 at GATES earns the four. C-4 amended by RED to release 174.
- GREEN (2026-12-10): VERSION 173 -> 174 (`174 (2026-12-10)`; 173 is
  HARNESS-151's, and no remote branch held 174). No source written.
  Orchestrator check: the staged diff is the VERSION line only;
  `git diff --exit-code c24b373 -- scripts/procedure.sh` empty (AC-2).
  `attest.sh check -- bash scripts/gates.sh`: `fresh`, `exit: 0`, tree
  `0e2fe39d`, log line 17 `All required gates passed (0 ran, 7 unconfigured,
  0 known).` `attest.sh check -- bash scripts/selftest.sh procedure`:
  `fresh`, `exit: 0`, `procedure: 744 passed, 0 failed`. The developer ran
  the full gates twice on the identical tree (the second by mistake, inside
  a listing command); the second is the record in `## Gate results`.
- GATES (2026-12-10): GREEN's full gate run stands, tree 5e90f4fa798832c3b292fc8dd841bcd2b45301a1; not run again. (`attest.sh check -- bash scripts/gates.sh`: `fresh`, `exit: 0`; `## Gate results` `result: pass` on the stamp's `TREE=`.) DV-1 run and caught, 742/2 as predicted; `mutate.sh --check` clean.
- GATES -> REVIEW (2026-12-10): `selftest-needed: run` (4 harness paths).
  `--floors` named `floors` and `procedure`, run one after another, alone:
  `floors`: `1 harness suite(s) passed.`; `procedure`: `procedure: 744
  passed, 0 failed`, `1 harness suite(s) passed.` Then the attested run,
  header `selftest: --changed — 8 of 38 suite(s) selected: doctor floors
  grep-count lib procedure shipped-docs sigpipe worktree`; record `fresh`,
  `exit: 0`, `duration: 140s`, `last: 8 harness suite(s) passed.`, tree
  `0e2fe39d`. Diff review round 1: Ship, no findings (pasted above
  `## Gate results`).
- DONE (2026-12-10): merged as #248 (merge commit `f4744b0`, 17:59:17Z). CI
  on the PR: gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48608159426
  (2 m 39 s; `procedure: 744 passed, 0 failed`, `38 harness suite(s)
  passed.`), boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48608159737
  (10 s). Closed from the `D:/adh-HARNESS-151` worktree, which holds `main`,
  since the main checkout was on this story's branch.
