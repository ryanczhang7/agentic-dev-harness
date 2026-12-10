---
id: HARNESS-170
title: A story id typed with trailing punctuation gets its phase's procedure, not every block
slug: a-story-id-typed-with-trailing-punctuati
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-170-a-story-id-typed-with-trailing-punctuati
depends_on: []      # none. It shares procedure.test.sh, the floors files and VERSION with nearly every open harness story: collisions, which touches: declares. Run it one at a time, never beside another
touches: [scripts/procedure.sh, .claude/tests/procedure.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite, which CI runs in full on the PR
---

## Context

HARNESS-150's diff review, round 1 (`docs/backlog/stories/HARNESS-150.md`,
`## Diff review`), left two Nice-to-have findings in `scripts/procedure.sh`.
HARNESS-150 could not take either: its AC-4 kept that script unchanged. This
story takes both. No epic; no wiki page constrains it (`docs/wiki/` has no
`architecture.md` in this repository).

**Finding 2, the bug.** Since HARNESS-150 the two story commands hand
`procedure.sh` the first word the user typed (`$ARGUMENTS[0]`). People type
`/advance-story HARNESS-150, please`, and the first word is then
`HARNESS-150,`. A comma is not an id character, so `procedure.sh` takes its
fail-open path (HARNESS-136 AC-3) and prints every phase block with `$1`
left unfilled. HARNESS-150's `## Context` quotes five multi-word invocations
from the transcript corpus, four of them with that comma, and its
`## Out of scope` names `HARNESS-139.` and `CAL-060,` as both in the corpus.

**Measured for this story**, 2026-12-09, on `c29d683` (release 171), Windows
host, read-only, with `HARNESS-168` (a `feature` story at PLANNED):

| Invocation | Exit | Bytes | Lines | Lines holding `$1` | First line |
|---|---|---|---|---|---|
| `bash scripts/procedure.sh HARNESS-168` | 0 | 19,413 | 287 | 0 | `Act as the **lead-po** orchestrator and advance this story by **one phase only**,` |
| `... 'HARNESS-168,'` | 0 | 44,588 | 667 | 20 | `procedure: printing every block: the id is not one path component` |
| `... 'HARNESS-168;'` and `'HARNESS-168:'` | 0 | 44,588 | 667 | 20 | the same |
| `... 'HARNESS-168.'` | 0 | 44,796 | 667 | 0 | `procedure: printing every block: HARNESS-168. has no story file` |

So a trailing comma costs 2.3 times the text (44,588 against 19,413 bytes)
and leaves 20 lines telling the orchestrator to run commands on a literal
`$1`. A trailing `.` is a different path to the same cost: `.` *is* an id
character (`valid_story_id` in `.claude/hooks/lib.sh` admits letters, digits,
`.`, `_` and `-`), so the id passes, no story file is found, and all 20
lines are filled with the wrong id, `HARNESS-168.`.

**A trap in the measurement, which the tests must not fall into.** The
comparison first asked for was `HARNESS-150,` against `HARNESS-150`. Today
both print the whole file: 44,588 bytes for the comma, and 44,804 for the
bare id, because HARNESS-150 is now at DONE and DONE has no block
(`procedure: printing every block: HARNESS-150 is in phase DONE, which has
no block of its own`). The diff review's 20,975 bytes for the clean id was
measured while that story was at GATES and cannot be reproduced now. Two
fail-open prints of the same file are nearly equal, so "the punctuated id
prints what the bare id prints" proves nothing unless the bare print is
shown to be a phase print. AC-1's control is that.

**Finding 1, the comment.** `scripts/procedure.sh` lines 40 to 42 say that a
first argument of `--parts` is what `bash scripts/procedure.sh $1 --parts
...` becomes when `$1` expands to nothing. The command files have said
`$ARGUMENTS[0]` since HARNESS-150 (`.claude/commands/advance-story.md:14`,
`.claude/commands/complete-story.md:12`). The behaviour is right; the
comment describes a line that no longer exists.

**The gate that would fail if this broke.** Every gate is unconfigured in
this repository; the artifact is judged by the `procedure` suite
(`bash scripts/selftest.sh procedure`), which CI runs in full on the PR.

**Shares files with its siblings.** This story writes
`.claude/tests/procedure.test.sh`, the two floors files and
`.claude/harness/VERSION`, as nearly every open harness story does. Those
are collisions, declared in `touches:`, not dependencies: run it one at a
time, after whatever story is in flight, never beside one.

## Acceptance criteria

Throughout: "the set" is the four characters `,` `.` `;` `:`. "Fails open"
means exit 0, a first line `procedure: printing every block: <reason>`, then
the whole procedure file. Every criterion holds both with no `--parts` and
with `--parts phase,returns,rules` (what `/complete-story` passes) unless it
says otherwise.

- **AC-1** — Given a `feature` story `<id>` at a phase that has a block, and
  no story file named `<id><c>`, for each `<c>` in the set, when
  `bash scripts/procedure.sh '<id><c>'` runs, then it exits 0 and its output
  is byte for byte the output of `bash scripts/procedure.sh <id>`; and
  `'<id><c>' --parts all` is byte for byte `<id> --parts all`. *Control:* the
  bare id's output does not begin `procedure:`, holds the first line of that
  phase's block and the first line of none of the other four, and holds no
  `$1`; so the equality is with a phase print and not between two fail-open
  prints. On the script before this story, `'<id>,'` fails open with the
  reason `the id is not one path component` and `$1` unfilled.
- **AC-2** — Given the same story, when the id is followed by a run of more
  than one character of the set (`<id>,,`, `<id>.,`, `<id>...`, `<id>,.;:`),
  then the whole run is removed and the output is byte for byte the bare
  id's.
- **AC-3** — Given two stories with files, `<id>.` and `<id>`, at different
  phases, when `bash scripts/procedure.sh '<id>.'` runs, then it prints the
  parts for `<id>.`'s phase with every `$1` replaced by `<id>.`: an id that
  is valid as typed and has a story file is used unchanged, and nothing is
  removed from it. *Control:* with `<id>.`'s story file taken away, the same
  invocation prints the parts for `<id>`'s phase with `$1` replaced by
  `<id>`.
- **AC-4** — Given an id that still cannot be served once its trailing run
  is removed, when `procedure.sh` runs for it, then it fails open, never
  printing fewer blocks than the whole, with the reason and the fill judged
  on what is left:
  - what is left is not one path component (`../x,`, `a/b.`), or nothing is
    left (`,`, `...`): the reason is `the id is not one path component` and
    `$1` is left unfilled;
  - what is left is a valid id with no story file (`NOPE-1,`): the reason is
    `NOPE-1 has no story file` and `$1` becomes `NOPE-1`;
  - what is left names a story at DONE, or a `chore` story (`<done>,`,
    `<chore>;`): the reason is the one the bare id gets, word for word, and
    `$1` becomes the bare id.

  *Control:* a `feature` story at GREEN in the same fixture, typed with a
  trailing comma, gets no reason line.
- **AC-5** — Given an id made unservable by anything other than a trailing
  run of the set, when `procedure.sh` runs for it, then it fails open with
  the reason `the id is not one path component` and `$1` unfilled, exactly
  as before this story: a character of the set at the front (`,<id>`) or in
  the middle (`<id>,x`), and a trailing character outside the set (`<id>!`,
  `<id>?`, `<id>)`, `"<id>"`). Nothing is removed from the front or the
  middle of an id, and no other character is removed from its end.
  *Control:* `<id>,` for the same story is served (AC-1).
- **AC-6** — Given `.claude/tests/procedure.test.sh` as it is on `c29d683`,
  when the suite runs after this story, then every assertion in it still
  passes with no assertion removed and no needle changed: an id that carries
  no trailing character of the set behaves exactly as it did, including the
  usage errors (an unknown part, or `all` combined with another, still exits
  2 whatever the id).

## Contract

**Writes:** `scripts/procedure.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not. Three things are **not** RED's to amend, because they are criteria
text: the set (`,` `.` `;` `:`), the rule that an id valid as typed with a
story file is used unchanged, and AC-4's reason lines.

Every line number below was read on `c29d683` (release 171), 2026-12-09.

**C-1. The normalisation, in `scripts/procedure.sh`.** One step, placed
after the argument loop (line 51) and before step 1 (line 53), so that
step 3 (`--parts all`) and step 4 (the fail-open cases) both see the id it
leaves. Nothing else in the script changes: no reason line is reworded, no
step is reordered, `emit` and `open` are untouched, and
`valid_story_id` in `.claude/hooks/lib.sh` is not written (C-5). Bash, awk
and coreutils only, and it must run on bash 3.2: no `extglob`, no
`${var//[...]}` with a range. The shape, which GREEN may spell differently
as long as it is one removal loop and one guard, because C-4's mutations
are written against it:

```bash
# An id typed with sentence punctuation after it (HARNESS-170).
if [ -n "$id" ] && ! { valid_story_id "$id" && [ -f "$ROOT/docs/backlog/stories/$id.md" ]; }; then
  bare="$id"
  while :; do case "$bare" in *[,.\;:]) bare="${bare%?}" ;; *) break ;; esac; done
  [ -z "$bare" ] || id="$bare"
fi
```

The semantics, one sentence each:

- **The guard.** An id that is valid as typed *and* has a story file is
  never touched. This is what makes `.` safe to remove: `.` is an id
  character, `new-story.sh` would create `X..md` for the id `X.`, and that
  story must stay reachable (AC-3). It also gives the invariant the story
  rests on: no invocation that is served a phase print today is served
  anything different.
- **The whole trailing run goes**, not one character: `HARNESS-139...` and
  `HARNESS-139.,` both become `HARNESS-139` (AC-2). The loop does not stop
  at the longest prefix that has a story file: `X.,` becomes `X`, never
  `X.`, even when `X..md` exists. Reaching a dotted id requires typing it
  exactly.
- **Trailing only.** `${bare%?}` removes from the end; nothing is removed
  from the front or the middle (AC-5).
- **Nothing left means the id stays as typed.** `,` and `...` are not valid
  ids (an id starts with a letter or digit), so step 4 reports
  `the id is not one path component`, not `no story id was given`: an id
  *was* given (AC-4, first bullet).
- **Everything after the step judges the id it leaves.** So the reason line
  and the `$1` fill name the bare id: `NOPE-1,` reports
  `NOPE-1 has no story file` and fills `NOPE-1` (AC-4). That is one change
  to a case that already failed open and still does: today `NOPE-1.`
  reports `NOPE-1. has no story file` and fills `NOPE-1.`; after this story
  it reports and fills `NOPE-1`.
- **Usage errors are not affected.** The `--parts` list is checked in the
  argument loop and in step 1, neither of which reads the id (AC-6).

**C-2. The comments, in `scripts/procedure.sh`. Contract, not a criterion.**
GREEN makes two comment changes:

- lines 40 to 42: `` `bash scripts/procedure.sh $1 --parts ...` becomes when
  `$1` expands to nothing `` names `$ARGUMENTS[0]` instead of `$1`, in both
  places, since that is what the command files pass. The sentence's meaning
  is unchanged.
- the header (lines 17 to 21, "It FAILS OPEN: ...") gains the rule: a
  trailing run of `,` `.` `;` `:` is removed from the id first, unless the
  id as typed has a story file.

The header's line 14 to 15, "Every literal `$1` printed becomes the id when
the id is valid", stays as it is: that `$1` is the procedure file's own, not
the command files'.

There is **no acceptance criterion for the comments, deliberately.** A
comment has no behaviour: the only test available is a `grep` for a string
in the script's own source, which passes when the words are present and the
sentence is wrong, and which the next rewording breaks for no defect. That
is a needle that pins prose, not a behaviour. The comments are checked
where prose is checked: the diff review reads C-2 against the diff. RED
writes no assertion for them.

**C-3. The tests, in `.claude/tests/procedure.test.sh`.** New describes,
headed `HARNESS-170 AC-<n>: ...`, placed after HARNESS-138's AC-6 describe
(line 2611) and before HARNESS-136's AC-4 (line 2643), beside the fail-open
cases they extend. They use the existing helpers and fixture, which RED
reads rather than rebuilds: `h136_use "$H136_SYN"` (the synthetic procedure
file and its stories, among them `F-GREEN`, `F-DONE`, `C-CHORE`, with
`NOPE-1` having no file), `h136_run`, `h136_expect_open <label> <file>
<reason> <fill-id> <args...>` and `h136_expect_parts`. AC-3 needs two
stories the fixture does not have, an id ending in `.` and its bare twin at
a different phase; RED adds them to the fixture for its own describes and
removes or isolates them so no HARNESS-136 assertion sees a changed fixture
(AC-6).

Byte equality (AC-1, AC-2) compares two runs of the script. That alone is
blind, as `## Context` shows: assert the control on the bare run first, in
the same describe.

No existing assertion uses an id that ends in a character of the set (the
HARNESS-136 AC-3 block uses `""`, `../x`, `a/b`, `NOPE-1` and the fixture
ids; read at lines 2497 to 2540). RED confirms that against the tree and
says so in the handoff; if one does, stop and return it, because AC-6 would
then be unsatisfiable. The label at line 2523, which quotes
`` `bash scripts/procedure.sh $1 --parts ...` ``, is a label and not a
needle; it stays.

**Floors.** RED raises `procedure` from 585 by the number of assertions it
adds, in `.claude/tests/floors.conf` (line 61, and a history comment at the
end of the file in the form the HARNESS-150 and HARNESS-169 entries use) and
in `floors.test.sh`'s `COUNTS` table (line 163) alike. Baseline, CI on PR
#245: `procedure: 585 passed, 0 failed`. No other floor moves.

**C-4. Which assertions are red in RED, and which pass on arrival.** Read
out of the measurements in `## Context` and the script; RED confirms each.

| Criterion | Before this story | In RED |
|---|---|---|
| AC-1 `,` `;` `:` | fails open, `the id is not one path component` | red |
| AC-1 `.` | fails open, `<id>. has no story file` | red |
| AC-2 | fails open | red |
| AC-3 | `<id>.` with a file is already served as itself | **passes on arrival**; its control is red |
| AC-4 first bullet | already this reason, `$1` unfilled | **passes on arrival** |
| AC-4 second and third bullets | `the id is not one path component` | red |
| AC-5 | already this reason, `$1` unfilled | **passes on arrival** |
| AC-6 | green | green |

The three that pass on arrival are tests written against code that already
exists. Each is earned by one mutation in `## Deferred verifications`,
which RED cannot run because the code they mutate is GREEN's.

**C-5. Callers and shared code.** No export changes signature.
`valid_story_id` is shared with `new-story.sh`, `phase.sh`, `gates.sh` and
the hooks, and this story calls it and does not change it; those scripts
refuse a bad id with an error and exit non-zero, which is the right answer
for a command an agent typed, and none of them is reached with the user's
raw first word. `procedure.sh` is run from four places, all with the id as
its first argument and none needing a change:
`.claude/commands/advance-story.md:14`,
`.claude/commands/complete-story.md:12` (and lines 20, 23, 25, as
instructions), `.claude/agents/lead-po.md:158` and `CLAUDE.md:179`.

**C-6. The oracle partition.** Every criterion is **mechanical**: an exit
code, a reason line, a byte comparison. Pin each exactly and leave nothing
open-ended. Nothing is oracle-free. Two things are **settled** and read
out, not re-derived: the reason lines, which are HARNESS-136's Contract C-1
wording as the script prints it today, and the set.

**C-7. VERSION.** GREEN or GATES bumps `.claude/harness/VERSION` to the
next free release number (172 if no other story has taken it by then; main
is at 171), with the real date.

**C-8. Test-only dependencies.** None.

## Deferred verifications

Four entries, each one mutation of `scripts/procedure.sh` run against the
one suite that holds its assertion. DV-1 is the story's "defect put back".
DV-2 to DV-4 are what the law owes for the three groups of assertions that
pass on arrival (Contract C-4); that is the reason there are more than one.
The `sed` expressions are written against Contract C-1's shape: if GREEN
spelled the line differently, the owner rewrites the expression to the same
effect and says so beside the result. RED's handoff predicts, for each, how
many assertions go red and names them; the orchestrator compares the count.
Each result is pasted as a fenced block: the failing assertions and
`mutate.sh`'s restore line.

**DV-1. The defect put back.** With the stripped id never used, AC-1's and
AC-2's equalities **must** fail (a trailing comma fails open again), and so
must AC-4's second and third bullets. RED cannot run this: in RED there is
no strip to remove, and those assertions are already red. **Owner: GATES.**

`` bash scripts/mutate.sh scripts/procedure.sh 's/\[ -z "\$bare" \] || id="\$bare"/:/' -- bash scripts/selftest.sh procedure ``

**Result DV-1 (GATES, 2026-12-10), against `6d4c2ea`:** caught; the file was restored and verified.

```
=== mutate: scripts/procedure.sh (1 line(s) changed by s/\[ -z "\$bare" \] || id="\$bare"/:/) ===
FAIL HARNESS-170 AC-1 [no --parts] 'F-GREEN,': stdout is, byte for byte, the bare id's
FAIL HARNESS-170 AC-1 [no --parts] 'F-GREEN.': stdout is, byte for byte, the bare id's
FAIL HARNESS-170 AC-1 [no --parts] 'F-GREEN;': stdout is, byte for byte, the bare id's
FAIL HARNESS-170 AC-1 [no --parts] 'F-GREEN:': stdout is, byte for byte, the bare id's
... (42 HARNESS-170 assertions red in all)
procedure: 698 passed, 42 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-170/.claude/state/mutations/scripts_procedure.sh.20261210T004744Z.1894.bak) ===
```

**DV-2. Earns AC-3 (an exact id with a file is used unchanged).** With the
guard's file test made always false, so that every id is stripped, AC-3's
assertion **must** fail: `<id>.` is served as `<id>`. RED cannot run this:
the guard does not exist yet, and the assertion passes on the script as it
is. **Owner: GATES.**

`` bash scripts/mutate.sh scripts/procedure.sh 's/&& \[ -f "\$ROOT\/docs\/backlog\/stories\/\$id\.md" \]; }/\&\& false; }/' -- bash scripts/selftest.sh procedure ``

**Result DV-2 (GATES, 2026-12-10), against `6d4c2ea`:** caught; the file was restored and verified.

```
=== mutate: scripts/procedure.sh (1 line(s) changed by s/&& \[ -f "\$ROOT\/docs\/backlog\/stories\/\$id\.md" \]; }/\&\& false; }/) ===
FAIL HARNESS-170 AC-3 [no --parts] 'TWIN-1.', with its own story file at RED, gets the RED parts with $1 as TWIN-1., not its twin TWIN-1's at GATES: stdout is, byte for byte, the parts head,RED,returns,rules,finish as this suite cuts them
FAIL HARNESS-170 AC-3 [--parts phase,returns,rules] 'TWIN-1.', with its own story file at RED, gets the RED parts with $1 as TWIN-1., not its twin TWIN-1's at GATES: stdout is, byte for byte, the parts RED,returns,rules as this suite cuts them
procedure: 738 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-170/.claude/state/mutations/scripts_procedure.sh.20261210T004851Z.5647.bak) ===
```

**DV-3. Earns AC-5 (the set only).** With `!` added to the set, AC-5's
`<id>!` assertion **must** fail: the id is served instead of failing open.
RED cannot run this: there is no set to widen. **Owner: GATES.**

`` bash scripts/mutate.sh scripts/procedure.sh 's/;:\])/;:!])/' -- bash scripts/selftest.sh procedure ``

**Result DV-3 (GATES, 2026-12-10), against `6d4c2ea`:** caught; the file was restored and verified.

```
=== mutate: scripts/procedure.sh (1 line(s) changed by s/;:\])/;:!])/) ===
FAIL HARNESS-170 AC-5 [no --parts] 'F-GREEN!' is not one path component, and $1 is left as it is: the first line is the reason, exactly
FAIL HARNESS-170 AC-5 [no --parts] 'F-GREEN!' is not one path component, and $1 is left as it is: then the whole file, byte for byte
FAIL HARNESS-170 AC-5 [--parts phase,returns,rules] 'F-GREEN!' is not one path component, and $1 is left as it is: the first line is the reason, exactly
FAIL HARNESS-170 AC-5 [--parts phase,returns,rules] 'F-GREEN!' is not one path component, and $1 is left as it is: then the whole file, byte for byte
procedure: 736 passed, 4 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-170/.claude/state/mutations/scripts_procedure.sh.20261210T004950Z.9144.bak) ===
```

*Amended in RED (2026-12-09, test-developer).* The expression first written
here, `'s/\*\[,\.\;:\])/*[,.\;:!])/'`, changes nothing against C-1's own
shape: C-1's line is `*[,.\;:])`, with a backslash before the `;` (bash
needs it: an unescaped `;` inside a `case` pattern is a syntax error,
checked), and in GNU sed `\;` in the pattern matches a bare `;`, so the
pattern never meets the backslash. `mutate.sh` refuses it ("the expression
changed nothing", measured on a scratch clone with C-1 applied). Its
replacement would also have dropped the backslash. The expression above
touches only `;:]` → `;:!]`, which occurs once in C-1's script, and leaves
the escape alone. Measured on that clone: it makes the line `*[,.\;:!])`
and turns exactly the four `F-GREEN!` assertions red (see the handoff).

**DV-4. Earns AC-4's first bullet (still not one path component).** With
step 4's validity check turned off, AC-4's `../x,` assertion **must** fail:
the reason becomes `../x has no story file` and `$1` is filled. HARNESS-136's
own `../x` and `a/b` assertions go red with it, which is expected and is
not the point; the entry is earned by the HARNESS-170 assertion being among
them. RED cannot run this meaningfully: without the strip, `../x,` is
refused by the same line whatever the assertion says about stripping.
**Owner: GATES.**

`` bash scripts/mutate.sh scripts/procedure.sh 's/^valid_story_id "\$id" || open/true || open/' -- bash scripts/selftest.sh procedure ``

**Result DV-4 (GATES, 2026-12-10), against `6d4c2ea`:** caught; the file was restored and verified.

```
=== mutate: scripts/procedure.sh (1 line(s) changed by s/^valid_story_id "\$id" || open/true || open/) ===
FAIL HARNESS-170 AC-4 [no --parts] '../x,': what is left is not one path component, or nothing is, and $1 is left as it is: the first line is the reason, exactly
FAIL HARNESS-170 AC-4 [no --parts] '../x,': what is left is not one path component, or nothing is, and $1 is left as it is: then the whole file, byte for byte
FAIL HARNESS-170 AC-4 [no --parts] 'a/b.': what is left is not one path component, or nothing is, and $1 is left as it is: the first line is the reason, exactly
FAIL HARNESS-170 AC-4 [no --parts] 'a/b.': what is left is not one path component, or nothing is, and $1 is left as it is: then the whole file, byte for byte
... (40 HARNESS-170 assertions red in all)
FAIL AC-3 [no --parts] an id that is not one path component (../x), $1 left as it is: the first line is the reason, exactly
FAIL AC-3 [no --parts] an id that is not one path component (../x), $1 left as it is: then the whole file, byte for byte
... (8 HARNESS-136 AC-3 assertions red as well, which the entry expects)
procedure: 692 passed, 48 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-170/.claude/state/mutations/scripts_procedure.sh.20261210T005050Z.12651.bak) ===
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

Planned by `bash scripts/plan.sh write HARNESS-170` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. Dispatched by `/plan-story` on `main` at `c29d683`, with no story active; not from inside `/advance-story`. No override was stated in its brief.
- RED (2026-12-10): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override. The orchestrator's `attest.sh check` on both RED records was `fresh` (procedure exit 1, 698/42; `gates.sh --fast` exit 0, nothing configured).
- GREEN (2026-12-10): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override. The orchestrator's `attest.sh check` on `gates.sh` and on `selftest.sh procedure` was `fresh`, both exit 0 (740 passed, 0 failed; `All required gates passed (0 ran, 7 unconfigured, 0 known)`).
- GATES (2026-12-10): no dispatch; the orchestrator ran DV-1..DV-4 and GREEN's gate record stood.
- DIFF-REVIEW round 1 (2026-12-10): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. No override.

## Out of scope

- **The two command files.** `.claude/commands/advance-story.md` and
  `complete-story.md` are not written. Their `Story: $ARGUMENTS[0]` line
  still shows the model the id with its comma; the `!` line and the
  instruction lines are what this story serves. Changing what the command
  files pass is HARNESS-150's ground.
- **Other characters.** `!`, `?`, quotes, brackets and anything else after
  an id still fail open (AC-5). Only `,` and `.` are in the transcript
  corpus; `;` and `:` are in the set because the finding asked for them and
  neither is an id character. A wider set is a later story with evidence.
- **Punctuation before or inside an id.** Not removed, by decision (AC-5):
  a leading or internal character is not a typing habit, it is a different
  word, and guessing at it is how a wrong story gets advanced.
- **`valid_story_id` and every other script that reads an id**
  (`phase.sh`, `plan.sh`, `gates.sh`, `new-story.sh`, `story.sh`). They do
  not share this code path beyond calling `valid_story_id`, which is
  unchanged (Contract C-5), and they keep refusing a bad id.
- **`.claude/harness/procedure.md`.** Its `$1` lines are the script's to
  fill and stay.
- **HARNESS-136's story file.** Its AC-3 is the record of what that story
  shipped and is not edited; `## Notes` here says how the rule changes.
- **What the client's shell does with `HARNESS-150;` on the `!` line.** Not
  measured. The script's behaviour for that argument is pinned here
  whatever reaches it.
- **Any other fail-open case.** No story file, DONE, SCAFFOLD, `bootstrap`,
  `chore`, `spike`, a marker missing, repeated or out of order: all
  unchanged.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

One level: the script run as a process from a fixture tree, which is where
the contract lives (argument in, exit code and stdout out). Everything is in
`.claude/tests/procedure.test.sh`, in five describes placed after
HARNESS-138's AC-6 and before HARNESS-136's AC-4 (Contract C-3), over
HARNESS-136's fixture: `h136_use "$H136_SYN"`, `h136_run`,
`h136_expect_open`, `h136_expect_parts`, `h136_cut`, `h136_has_line`. The
bare id is `F-GREEN` (a `feature` story at GREEN). Every describe runs in both
modes, no `--parts` and `--parts phase,returns,rules`. 155 assertions, all
unconditional (no assertion sits behind a branch that can skip it).

| Describe | Assertions | What it pins | AC |
|---|---|---|---|
| `HARNESS-170 AC-1: an id typed with one trailing ...` | 33 | precondition: no story file `F-GREEN<c>` exists (1); per mode, the bare id's control - not a `procedure:` line, holds the GREEN block's first line and no other phase's, holds no `$1` (3) - then `F-GREEN<c>` for each of `,` `.` `;` `:` exits 0 and is byte for byte the bare print (8); `--parts all`: the bare id's whole file is the suite's cut with `$1` as `F-GREEN` (2, its control), then each `F-GREEN<c> --parts all` is byte for byte that (8) | AC-1 |
| `HARNESS-170 AC-2: a trailing run of more than one ...` | 22 | per mode, the bare control again (3, Contract C-3: in the same describe), then `F-GREEN,,` `F-GREEN.,` `F-GREEN...` `F-GREEN,.;:` exit 0 and byte for byte the bare print (8) | AC-2 |
| `HARNESS-170 AC-3: an id valid as typed with a story file ...` | 8 | twin fixture `TWIN-1.` (RED) and `TWIN-1` (GATES), written per pass and both removed at the end of the describe; per mode, `TWIN-1.` prints the RED parts with `$1` as `TWIN-1.` (2); control: with `TWIN-1..md` removed, `TWIN-1.` prints the GATES parts with `$1` as `TWIN-1` (2) | AC-3 |
| `HARNESS-170 AC-4: an id still unservable ...` | 52 | per mode, fail-open (exit, reason line, whole file byte for byte) for `../x,` `a/b.` `,` `...` with `the id is not one path component` and `$1` unfilled (12); `NOPE-1,` and `NOPE-1.` with `NOPE-1 has no story file`, `$1` = `NOPE-1` (6); `F-DONE,` with `F-DONE is in phase DONE, which has no block of its own`, `$1` = `F-DONE` (3); `C-CHORE;` with `C-CHORE is a chore story`, `$1` = `C-CHORE` (3); control: `F-GREEN,` gets its parts and no reason line (2) | AC-4 |
| `HARNESS-170 AC-5: anything but a trailing run ...` | 40 | per mode, fail-open with `the id is not one path component` and `$1` unfilled for `,F-GREEN` `F-GREEN,x` `F-GREEN!` `F-GREEN?` `F-GREEN)` `"F-GREEN"` (18); control: `F-GREEN,` is served (2) | AC-5 |
| (existing suite, unchanged) | 585 | every HARNESS-136/138/148/150 assertion, usage errors included | AC-6 |

`NOPE-1.` in AC-4 is beyond the AC's examples: it pins C-1's stated change
to that case (today `NOPE-1. has no story file`, after this story `NOPE-1`).
Contract C-2 (the comments) gets no test, deliberately.

AC-6 tree checks, done in RED: every id the existing suite hands the script
is `""`, `../x`, `a/b`, `NOPE-1`, `F-*`, `FIX-1` or `C-*` (read from every
`h136_run`/`h136_expect_*` call site, lines 2448 to 2640), so none ends in a
character of the set and AC-6 is satisfiable. The callers named in C-5
(`.claude/commands/advance-story.md:14`, `complete-story.md:12`,
`.claude/agents/lead-po.md:158`, `CLAUDE.md:179`) all pass the id as the
first argument; nothing about them changes.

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

Written by the test-developer, RED, 2026-12-09. Dispatched model: the agent
definition's `opus`; the session reports Opus 5.5 (`claude-opus-5-5`). No
override was stated in the brief.

**Commands.**

    bash scripts/attest.sh -- bash scripts/selftest.sh procedure
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

Records (Windows host, local, on the working tree with this phase's edits):

    selftest procedure   last: 1 of 1 harness suite(s) FAILED.
                         log:  .claude/state/attest-logs/20261210T002503Z.1897.log
                         tree: b7c67dba8f89ddc068bcf90fac25a4884d0829ce, exit 1, 59s
    gates.sh --fast      last: All required gates passed (0 ran, 5 unconfigured, 0 known).
                         log:  .claude/state/attest-logs/20261210T002605Z.2031.log

`gates.sh --fast` runs nothing here: every gate is unconfigured (as the
story's frontmatter says), so the suite above is the only judge.
`bash scripts/selftest.sh floors` run directly: `floors: 9 passed, 0
failed` (the new floor is accepted). `check-sigpipe.sh` and
`check-grep-count.sh`: 0 findings.

**The failure, verbatim** (from the log above; 42 FAIL lines, an excerpt):

```
  HARNESS-170 AC-1: an id typed with one trailing `,` `.` `;` or `:` gets the bare id's print
    FAIL HARNESS-170 AC-1 [no --parts] 'F-GREEN,': stdout is, byte for byte, the bare id's
         expected: same
         actual:   differs: expected 528 bytes, got 853; first line: procedure: printing every block: the id is not one path component
    FAIL HARNESS-170 AC-1 [no --parts] 'F-GREEN.': stdout is, byte for byte, the bare id's
         expected: same
         actual:   differs: expected 528 bytes, got 925; first line: procedure: printing every block: F-GREEN. has no story file
    FAIL HARNESS-170 AC-1 [--parts all] 'F-GREEN,' --parts all: stdout is, byte for byte, the bare id's
         expected: same
         actual:   differs: expected 852 bytes, got 787; first line: Act as the **lead-po** orchestrator for $1, one phase only.
  HARNESS-170 AC-2: a trailing run of more than one character of the set is removed whole
    FAIL HARNESS-170 AC-2 [no --parts] 'F-GREEN,,': stdout is, byte for byte, the bare id's
         expected: same
         actual:   differs: expected 528 bytes, got 853; first line: procedure: printing every block: the id is not one path component
  HARNESS-170 AC-3: an id valid as typed with a story file is used unchanged, its trailing `.` and all
    FAIL HARNESS-170 AC-3 [no --parts] control: with TWIN-1.'s story file taken away, 'TWIN-1.' gets TWIN-1's GATES parts with $1 as TWIN-1: stdout is, byte for byte, the parts head,GATES,returns,rules,finish as this suite cuts them
         expected: same
         actual:   differs: expected 504 bytes, got 911; first lines: procedure: printing every block: TWIN-1. has no story file|Act as the **lead-po** orchestrator for TWIN-1., one phase only.|
  HARNESS-170 AC-4: an id still unservable once its trailing run is removed fails open, judged on what is left
    FAIL HARNESS-170 AC-4 [no --parts] 'NOPE-1,': what is left, NOPE-1, has no story file, and $1 becomes NOPE-1: the first line is the reason, exactly
         expected: procedure: printing every block: NOPE-1 has no story file
         actual:   procedure: printing every block: the id is not one path component
    FAIL HARNESS-170 AC-4 [no --parts] 'F-DONE,': the bare id's DONE reason, word for word, and $1 becomes F-DONE: the first line is the reason, exactly
         expected: procedure: printing every block: F-DONE is in phase DONE, which has no block of its own
         actual:   procedure: printing every block: the id is not one path component
  HARNESS-170 AC-5: anything but a trailing run of the set still fails open, $1 unfilled, as before
    FAIL HARNESS-170 AC-5 [no --parts] control: 'F-GREEN,' for the same story is served (AC-1): stdout is, byte for byte, the parts head,GREEN,returns,rules,finish as this suite cuts them
         expected: same
         actual:   differs: expected 528 bytes, got 853; first lines: procedure: printing every block: the id is not one path component|Act as the **lead-po** orchestrator for $1, one phase only.|

procedure: 698 passed, 42 failed
FAIL procedure  did 698 units of work, below the floor of 740 in .claude/tests/floors.conf
```

**Why it is the right failure.** Every one of the 42 shows the unchanged
script taking its fail-open path on the id *as typed*: `the id is not one
path component` for `,` `;` `:` (not id characters), `<id>. has no story
file` for `.` (an id character), and for `--parts all` the whole file with
`$1` unfilled or filled with the dotted id. No fixture, syntax or
helper error: the 113 new assertions that should pass on arrival pass, the
three AC-1/AC-2 bare-run controls pass in every mode, and all 585 existing
assertions pass. The red set is exactly Contract C-4's table:

| C-4 row | Red in RED | Count |
|---|---|---|
| AC-1 `,` `;` `:` and `.`, both modes and `--parts all` | the 12 byte-equality assertions (exit 0 passes) | 12 |
| AC-2 | the 8 byte-equality assertions | 8 |
| AC-3 | main passes on arrival (4); its control red, one byte-equality per mode | 2 |
| AC-4 first bullet | passes on arrival (24) | 0 |
| AC-4 second and third bullets, and the control | `NOPE-1,` `NOPE-1.` `F-DONE,` `C-CHORE;` reason + whole file per mode (16), control byte-equality per mode (2) | 18 |
| AC-5 | passes on arrival (36); its control (`F-GREEN,` served) red per mode | 2 |
| AC-6 | the 585 existing all pass | 0 |

The 42 red labels, all prefixed `HARNESS-170`, `[m]` meaning each of
`[no --parts]` and `[--parts phase,returns,rules]`:

- AC-1 `[m] 'F-GREEN,'` / `'F-GREEN.'` / `'F-GREEN;'` / `'F-GREEN:'`: stdout is, byte for byte, the bare id's (8)
- AC-1 `[--parts all] 'F-GREEN<c>' --parts all`: stdout is, byte for byte, the bare id's, for the four `<c>` (4)
- AC-2 `[m] 'F-GREEN,,'` / `'F-GREEN.,'` / `'F-GREEN...'` / `'F-GREEN,.;:'`: stdout is, byte for byte, the bare id's (8)
- AC-3 `[m] control: with TWIN-1.'s story file taken away, ...`: stdout is, byte for byte, the parts ... (2)
- AC-4 `[m] 'NOPE-1,'` / `'NOPE-1.'` / `'F-DONE,'` / `'C-CHORE;'`: the first line is the reason, exactly; and: then the whole file, byte for byte (16)
- AC-4 `[m] control: 'F-GREEN,', a feature story at GREEN, gets its parts and no reason line`: stdout is, byte for byte, ... (2)
- AC-5 `[m] control: 'F-GREEN,' for the same story is served (AC-1)`: stdout is, byte for byte, ... (2)

**Shown satisfiable.** On a scratch clone of this worktree (outside the
repository, `git clone` plus this phase's test file), with Contract C-1's
block inserted verbatim before step 1: `procedure: 740 passed, 0 failed`.
That is evidence the tests and the contract agree, not an implementation:
nothing was written to `scripts/procedure.sh` in this tree.

**Files touched.**

- `.claude/tests/procedure.test.sh` - five describes and five helpers
  (`h170_dollar1`, `h170_blocks`, `h170_bare`, `h170_same_as`,
  `h170_parts`), inserted after HARNESS-138's AC-6, before HARNESS-136's AC-4.
  No existing line changed.
- `.claude/tests/floors.conf` - `procedure` 585 -> 740 (line 61) and a
  history entry at the end.
- `.claude/tests/floors.test.sh` - COUNTS `procedure 740` (line 163).
- `docs/backlog/stories/HARNESS-170.md` - this section, `## Test plan`, and
  DV-3's expression amended (below).

**Export shape the tests pin.** No module is imported: the tests run
`scripts/procedure.sh` as a process from a copy of `scripts/` and
`.claude/hooks/` in a fixture tree. They pin: the argument (the first
positional, as typed), exit 0 on every case here, stdout byte for byte
(the reason line `procedure: printing every block: <reason>` then the whole
file with `$1` filled or not, or the requested parts), and that usage errors
are unchanged (existing assertions). They do **not** constrain how the strip
is spelled, where in the script it sits (so long as step 3 and step 4 see
its result, which AC-1's `--parts all` rows and AC-4 check), or any variable
name. They do not read stderr on any new case.

**Passed on arrival, and what earns each** (the Deferred verifications;
GATES's to run):

- AC-3's main assertions (4): `TWIN-1.` with a file used unchanged. Earned by
  **DV-2**.
- AC-4 first bullet (24): `../x,` `a/b.` `,` `...`. Earned by **DV-4**.
- AC-5 (36): the six non-set shapes. `F-GREEN!` is earned by **DV-3**; all
  six are also turned red by **DV-4**.
- The AC-1/AC-2 bare-run controls (12) and AC-1's `--parts all` control (2)
  and precondition (1) are controls on the fixture, not on the change; they
  would read the same before and after. They are red under no DV, which is
  correct: what they guard is the equality's meaning, and their failure
  case (the bare print is itself a fail-open) is measured in `## Context`.

**Deferred verifications: predicted red sets.** I decline DV-1 to DV-4 as
verifications: they mutate code GREEN writes, and GATES owns them. I did
measure each on the scratch clone (C-1 applied), so these are measurements
of a candidate, not of the shipped script; GATES's run against the shipped
module is what counts.

Each run with the expression exactly as it stands in `## Deferred
verifications` (DV-3 as amended), through `scripts/mutate.sh` on the clone,
every restore verified by `cmp`.

| DV | Predicted red | Measured on the clone |
|---|---|---|
| DV-1 | the same 42 as RED, label for label | `procedure: 698 passed, 42 failed`; the FAIL lines byte-identical to RED's (`cmp`) |
| DV-2 | 2: `AC-3 [m] 'TWIN-1.', with its own story file at RED, ...: stdout is, byte for byte, ...` | `738 passed, 2 failed`, those two |
| DV-3 | 4: `AC-5 [m] 'F-GREEN!' ...: the first line is the reason, exactly` and `...: then the whole file, byte for byte` | `736 passed, 4 failed`, those four |
| DV-4 | 48: AC-4 first bullet, reason + whole file for the four ids in both modes (16); AC-5, reason + whole file for all six ids in both modes (24); HARNESS-136 AC-3's `../x` and `a/b`, reason + whole file in both modes (8) | `692 passed, 48 failed`, exactly those |

**Discovered, and changing the approach.**

- **DV-3's expression was wrong; amended in place** (reason beside it in
  `## Deferred verifications`). Against C-1's own line, `*[,.\;:])`, the
  original changed nothing - `mutate.sh` refused it - because sed's `\;`
  matches a bare `;`. The new one is `s/;:\])/;:!])/`.
- **The `\;` in C-1 is not optional.** An unescaped `;` inside the `case`
  pattern's brackets is a bash syntax error (`syntax error near unexpected
  token ';'`, checked on the clone); the whole script would then fail and
  every case would go red for the wrong reason. Keep C-1's spelling, or quote
  the `;` some other way; if the spelling changes, rewrite DV-3 to the same
  effect.
- `h170_same_as` refuses to call an empty saved print `same`, and
  `h170_blocks` requires the GREEN line, so an empty bare print cannot pass
  the control or the equality.
- The twin fixture writes `TWIN-1..md`; it is created and removed inside the
  AC-3 describe, so HARNESS-136 AC-4 and everything after see the fixture as
  before.

No Contract block was amended. No acceptance criterion was touched.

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

Dispatched on the DIFF-REVIEW row: `lead-po`, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports. It changed no file in the worktree and started no run; its experiments ran in a `git archive HEAD` copy. Report, as returned:

**What this change does:** `scripts/procedure.sh` now removes a trailing run of `,` `.` `;` `:` from the story id before anything judges it, unless the id as typed is a valid id with a story file. So `/advance-story HARNESS-170, please` gets the story's phase print instead of every block. The suite gains 155 assertions, the `procedure` floor goes 585 to 740, and VERSION goes to 172.

**What was checked, and what was found**

- **Ids the strip changes that it should not: none found.** A phase print needs a valid id with a story file, and that is exactly the guard's condition, so every id served a phase print before is untouched. The strip only changes ids that already failed open. Measured on the copy: `HARNESS-170`, `HARNESS-170,`, `HARNESS-170.` and `HARNESS-170,.;:` all give the same 23,623-byte phase print, with no line holding the comma id and no unfilled `$1`.
- **Still failing open, as the criteria say:** `,`, `.`, `..`, `..,`, `--parts,`, `*,`, `HARNESS-170\;`, a leading space, a trailing space, a trailing newline all give `the id is not one path component`. `HARNESS-17.` and `HARNESS-1700,` report the bare id as having no story file. `HARNESS-170.md.` becomes `HARNESS-170.md`, which has no story file.
- **`--parts` first, or no id:** no arguments, `""` and `--parts phase` all give `no story id was given`; `--parts all` prints the whole file; bare `--parts` exits 2. No stderr under `set -u`.
- **Usage errors with a punctuated id:** `HARNESS-170, --parts bogus`, `--parts all,head` and a stray extra argument all exit 2.
- **`$ROOT`:** set on line 30 and `lib.sh` sourced on line 31, both before the new step on lines 58-63. Running from another directory (`cd /`) gives the same print.
- **Contract C-2 against the diff:** both `$1` mentions in the argument comment now read `$ARGUMENTS[0]`; the header gains the rule; "Every literal `$1` printed becomes the id" on lines 14-15 is unchanged.
- **Callers:** `advance-story.md:14`, `complete-story.md:12/20/23/25`, `lead-po.md:158`, `CLAUDE.md:179` all pass the id first and need no change. `valid_story_id` in `.claude/hooks/lib.sh` is called, not changed.
- **`touches:` against the diff:** the five declared paths are exactly the five non-story files changed.
- **Needles:** the byte comparison requires a non-empty saved file and is preceded by a control on the bare run. The floors comment's arithmetic adds up (33 + 22 + 8 + 52 + 40 = 155). The four deferred verifications are pasted as fenced blocks with restore lines, at 42, 2, 4 and 48 red.
- **Acceptance criteria:** no criterion line was removed or changed since the PLANNED commit `7eddafe`.

**Should fix:**

1. **Nothing pins that a punctuated dotted id goes to the bare story** (`.claude/tests/procedure.test.sh`, the HARNESS-170 AC-3 describe)
   - **What this is:** Contract C-1 says the loop removes the whole trailing run and does not stop at a prefix that has a story file: `X.,` becomes `X`, never `X.`, even when `X..md` exists.
   - **Problem:** No assertion runs that input. With `TWIN-1.` at RED and `TWIN-1` at GATES both present, a later change that stops at the longest prefix with a story file would serve `TWIN-1.,` the RED block, and all 740 assertions would stay green. The code today is correct; the loop has no file test.
   - **Fix:** One `h136_expect_parts` call per mode in the AC-3 describe, while both twin files exist: `'TWIN-1.,'` gets `TWIN-1`'s GATES parts with `$1` as `TWIN-1`. The `procedure` floor moves with it.
   - **If we skip it:** The rule lives only in the Contract's prose. The cost of being wrong is the wrong story's phase procedure, and only in a repository that has a story id ending in `.`, which none has today. Declining it is reasonable; record the reason.
   - **Route:** RED

Not checked: bash 3.2 (the copy ran bash 5.3.15 only; the pattern uses no `extglob`, no range and no `[:` or `[.` opener). `check-boundaries.sh` (the orchestrator's step, after the commit). Whether release 172 is still free on the remote `main`.

Verdict: Ship.

**Orchestrator, on finding 1: declined, not fixed.** The code is correct today and the review says so; the gap is a future regression in a case no story id in this repository can reach (none ends in `.`). Following the route is a full return to RED, a second floor change and an earning mutation for a guard against a change nobody has proposed, on a story whose VERSION and floors files block every sibling story while it is open. Offered to the user as a follow-up instead.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-10T00:40:12Z
    commit: 7d585be (working tree had uncommitted changes)
    tree:   509ff3317d9ecbf5fdea4b7b27e404b86d6d6675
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

- **How HARNESS-136 AC-3 changes.** That criterion fails open for "an id
  that is not one path component" and "an id with no story file", judged on
  the id exactly as given. From this story, both are judged on the id with
  its trailing run of `,` `.` `;` `:` removed, unless the id as given is
  valid and has a story file, in which case it is used unchanged. Every
  other clause of HARNESS-136 AC-3 stands, and so does its last sentence:
  the script never prints fewer blocks than the whole when it cannot be
  sure which. This is a later story superseding one clause of a closed
  story's criterion, not an amendment of this story's own criteria, so it
  is recorded here and `## Amendments` stays unused; HARNESS-136's file is
  not edited.
- **Three decisions made in planning, for the user to overrule before RED
  if any is wrong** (the criteria freeze when the story leaves PLANNED):
  (1) the set is exactly `,` `.` `;` `:` and no more; (2) an id that is
  valid as typed and has a story file is never stripped, which costs one
  file test and keeps a dotted id reachable; (3) the whole trailing run is
  removed, not one character.
- **The measurement trap** is in `## Context`: `HARNESS-150` is at DONE, so
  the bare id fails open too (44,804 bytes against 44,588 for
  `HARNESS-150,`). The figures the story rests on are HARNESS-168's.
- Planned 2026-12-09 on `main` at `c29d683` (release 171), no story active,
  by `/plan-story`. The id was checked free immediately before creation:
  the highest story file and the highest `story/` branch were both
  HARNESS-169.

- GATES (2026-12-10): GREEN's full gate run stands, tree 509ff3317d9ecbf5fdea4b7b27e404b86d6d6675; not run again. DV-1..DV-4 all caught, at the counts the RED handoff predicted (42, 2, 4, 48); `mutate.sh --check` clean.
- Self-test at GATES -> REVIEW (2026-12-10), floor-changed suites on their own first: `floors` -> `1 harness suite(s) passed.`; `procedure` -> `1 harness suite(s) passed.`
- Self-test at GATES -> REVIEW (2026-12-10): `selftest: --changed — 9 of 38 suite(s) selected: doctor floors grep-count lib procedure refresh shipped-docs sigpipe worktree`; attest record `fresh`, exit: 0, duration: 144s, last: `9 harness suite(s) passed.`, tree 310d5f26d100b115372f9f2c3998a444af7b38b5.
- Diff review round 1 (2026-12-10): `Verdict: Ship.` with one Should-fix routed RED (a punctuated dotted id, `TWIN-1.,`, is not pinned); declined by the orchestrator with the reason under `## Diff review`, and offered to the user as a follow-up.
- REVIEW -> DONE (2026-12-10): merged as #246 (c24b373). CI on the PR: `boundaries` pass in 6s; `gates` pass in 3m30s, of which the harness self-test took 3m24s (`38 harness suite(s) passed.`), with no `timeout-minutes` on the job, so no timing sits near a limit. Run: https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48445147025
