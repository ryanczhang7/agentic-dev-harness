---
id: HARNESS-150
title: The story commands name their first argument with a placeholder the client substitutes
slug: the-story-commands-name-their-first-argu
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-150-the-story-commands-name-their-first-argu
depends_on: []      # none. It shares complete-story.md, procedure.test.sh, the floors files and VERSION with HARNESS-147, 148 and the rest of this group: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/commands/advance-story.md, .claude/commands/complete-story.md, .claude/tests/procedure.test.sh, .claude/tests/reporting.test.sh, .claude/tests/story.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/refresh.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite and the suites that read the two command files, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 7: "Fix
the procedure injection" (evidence CX-4). The audit's decision is that the
two story commands stop naming their argument with `$1`; the audit lists it
as proposed, and the user's approval of item 7 is `## Notes`, question 3.
Which placeholder replaces it, and what that buys, was **not** settled by
the audit; it was measured for this story on 2026-12-08, from the
main-session transcripts under `C:/Users/ryanc/.claude/projects/D--*/`
(Contract C-7), and one part of it is still open (`## Notes`, question 1).
Everything below was re-checked against `cad3ff1` (release 170) on
2026-12-09, when the story's planning was closed; the story had been cut on
`4986995` (release 165).

**What the client does with `$1` (measured; desktop client, version
2.1.335, every invocation in the corpus).**

- **`$1` is the second word, not the first.** In the four invocations typed
  with more than one word, `Story: $1` arrived as the second word:
  `/advance-story MT-114, yes skip if ...` gave `Story: yes`, and
  `CAL-060, make sure ...`, `HARNESS-081, can we ...` and
  `MT-138, skip harness ...` gave `make`, `can` and `skip`. A
  `/complete-story` typed with a second word `(worktree` arrived with every
  `$1` in its body replaced by `(worktree`, so its text read
  `bash scripts/procedure.sh (worktree --parts phase` and
  `bash scripts/story.sh section (worktree <name>`. This is the reading
  Claude Code documents for skills: `$N` is `$ARGUMENTS[N]`, counted from 0.
- **With one word, `$1` is left as it is.** Nearly every invocation of the
  two commands was typed with one word (1,620 of 1,628 `<command-args>`
  records). Those arrived with a literal `Story: $1`, and with
  `ARGUMENTS: <id>` appended, which is what the client does when a command
  names no placeholder it can fill.
- **The procedure line has never run inline.** All 85 arrivals of
  `` !`bash scripts/procedure.sh $1` `` came as
  ``[run this first, exactly as written, and use its output: `bash scripts/procedure.sh $1`]``,
  with the command handed to the model (`promptShellHandOff` in the
  transcript). The line above it, `` !`bash scripts/phase.sh show` ``, ran
  inline every time. The model then ran `procedure.sh <id>` by hand, with
  the right id each time it was sampled, which is the extra call the audit
  counts.

So the command files are wrong in two ways: the usual invocation gets a
placeholder nobody fills, and an invocation with trailing words gets the
wrong word, in the header and through the whole body.

**After.** Both files name the first argument as `$ARGUMENTS[0]`, in the
`Story:` line, in the `!` line and everywhere the body builds a command.
`$ARGUMENTS` alone would be wrong here: it is every word the user typed,
the five invocations above carried trailing words, and
`bash scripts/procedure.sh HARNESS-081, can we ...` is a usage error that
prints no procedure at all (checked: `bash scripts/procedure.sh HARNESS-146 yes`
prints the usage line and nothing on stdout).

**What is not known, and how this story handles it.** Whether the client
runs the `!` line inline once it holds no unfilled placeholder is not
established: the corpus holds no arrival of the procedure line with a clean,
substituted argument. The one substituted arrival, `(worktree`, was handed
off too, and an unbalanced `(` may be the reason. So:

- the criteria below are about the files, and are true or false without the
  client;
- the saved call is a deferred verification with an outcome that can go
  either way (DV-2), run in the desktop client and, if the user can, the
  CLI, which the audit lists under "What was not checked";
- question 1 in `## Notes` is a two-minute probe that answers it **before**
  RED, on today's `main`, with no file changed. If the probe says a clean
  command is still handed off, the story still lands, because the wrong-word
  defect is real either way, and the audit's item 7 stays open with that
  evidence.

**If the client leaves `$ARGUMENTS[0]` unfilled, nothing is lost.**
`procedure.sh` fails open on an id that is not one path component
(HARNESS-136 AC-3). Checked on `4986995` and again on `cad3ff1`:
`HARNESS-139[0]`, `[0]` and `CAL-060,` each print `procedure: printing every
block: the id is not one path component` and then the whole file. `[0]` is
what a shell makes of an unfilled `$ARGUMENTS[0]`, so a handed-off line
still prints the procedure.

**The gate that fails if this story breaks:** none of `gates.sh`'s. Every
gate in this repository's `project.conf` is unconfigured (`bash
scripts/gates.sh --list`, 2026-12-09: eight gates, each `<unconfigured>`),
so `required_gates` stays empty: there is no optional gate to promote. The
artifact is judged by `bash scripts/selftest.sh procedure`, which pins the
two command files' lines (HARNESS-136 AC-4, AC-6, and this story's block),
and by `bash scripts/selftest.sh reporting` (Contract C-3). Both are run
locally before the PR, and CI's `Harness self-test` step
(`bash scripts/selftest.sh --ci`, `.github/workflows/gates.yml`) runs every
suite on a pull request that changes a harness path, which this one does.

## Acceptance criteria

- **AC-1** — Given `.claude/commands/advance-story.md`, when it is read,
  then its body carries the lines `Story: $ARGUMENTS[0]` and
  `` !`bash scripts/procedure.sh $ARGUMENTS[0]` ``, each exactly once as a
  whole line, and `` !`bash scripts/phase.sh show` `` exactly once; no `$1`
  occurs anywhere in the file; and HARNESS-136 AC-4's other clauses still
  hold over it with their needles unchanged: its frontmatter is the one that
  clause pins (this story changes no frontmatter line), it carries no marker
  line of the procedure, and its body is at most 1,200 bytes. *Control:* the
  file as it stands before this story (the same bytes on `4986995` and on
  `cad3ff1`), built as a fixture, fails the two placeholder lines and the
  no-`$1` clause.
- **AC-2** — Given `.claude/commands/complete-story.md`, when it is read,
  then its body carries the lines `Story: $ARGUMENTS[0]` and
  `` !`bash scripts/procedure.sh $ARGUMENTS[0] --parts phase,returns,rules` ``,
  each exactly once as a whole line; no `$1` occurs anywhere in the file;
  and it holds `$ARGUMENTS[0]` exactly 8 times: those two lines, and once in
  each of the six spans
  `` `bash scripts/procedure.sh $ARGUMENTS[0] --parts phase` ``,
  `` `bash scripts/procedure.sh $ARGUMENTS[0] --parts head` ``,
  `` `bash scripts/story.sh section $ARGUMENTS[0] <name>` ``,
  `` `bash scripts/procedure.sh $ARGUMENTS[0] --parts <PHASE>` ``,
  `` `bash scripts/plan.sh models $ARGUMENTS[0]` `` and
  `` `bash scripts/plan.sh after $ARGUMENTS[0]` ``, each span read with its
  two backticks. *Control:* the file as it stands before this story (8
  `$1`, on `4986995` and on `cad3ff1` alike), as a fixture, fails the two
  placeholder lines, the no-`$1` clause, the count and each of the six
  spans.
- **AC-3** — Given either command file, when the guard reads it, then a
  `$` followed by a digit anywhere in the file gives exactly one line for
  that file, however many times it occurs,
  `<path>: names an argument by position ($<n>), which the client counts from 0`,
  where `$<n>` is the first occurrence in the file, the `$` and the run of
  digits after it; and a `$ARGUMENTS` not followed by `[` anywhere in the
  file gives exactly one line for that file,
  `<path>: passes every word the user typed where one story id is wanted`.
  A file with both gives both lines, in that order; `$ARGUMENTS[0]` gives
  neither. The real tree gives neither. *Control:* a fixture whose `!` line
  is `` !`bash scripts/procedure.sh $ARGUMENTS` `` gives the second line
  only; one whose `Story:` line is `Story: $0` gives the first only, with
  `($0)`; and the two real files as they stand before this story give the
  first line each, with `($1)`.
- **AC-4** — Given `.claude/harness/procedure.md` and `scripts/procedure.sh`,
  which this story does not write, when the suites run, then HARNESS-136's
  AC-1 to AC-3 assertions pass with their needles unchanged, and so do the
  needles other suites read from `procedure.md` through `procedure_view`
  (`bash scripts/plan.sh $1` and `bash scripts/plan.sh after $1` in
  `reporting.test.sh`, `` `bash scripts/phase.sh set $1 GATES` `` in
  `procedure.test.sh`): the procedure's own `$1`, which `procedure.sh`
  replaces with the id it is given, stays.

## Contract

**Writes:** `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not. Three things are **not** RED's to amend, because they are criteria text:
the placeholder (`$ARGUMENTS[0]`), AC-2's six spans and count, and AC-3's two
reason lines. **If question 2's probe shows `$ARGUMENTS[0]` is not filled by
the desktop client, stop and return it to the orchestrator.**

Every line number below was read on `cad3ff1` (release 170), 2026-12-09.
`advance-story.md` is byte for byte the file on `4986995`; `complete-story.md`
gained one line from HARNESS-147 (at 46 to 47), which holds no `$1`; and none of
the test lines C-3 cites moved between the two commits.

**C-1. The placeholder is `$ARGUMENTS[0]`.** Not `$0` (the same thing in the
documented reading, but it is also the shell's own name inside a `!` line, so
an unfilled one would run `procedure.sh bash`), and not `$ARGUMENTS` (every
word typed). The six other commands under `.claude/commands/` use
`$ARGUMENTS` for free text ("Extra guidance from the user: $ARGUMENTS") and
are not touched: they want every word.

**C-2. The sites, and the whole of GREEN's change.** GREEN turns each `$1`
below into `$ARGUMENTS[0]` and changes nothing else: no other character on
the line, no reflow of the paragraph around it (each line grows by 11
characters a site and is not rewrapped), no frontmatter line, no other
file under `.claude/commands/`. It also bumps `.claude/harness/VERSION` to
the next free release number, at GATES.

| File | Line | What the line holds |
|---|---|---|
| `advance-story.md` | 8 | `Story: $1` |
| `advance-story.md` | 14 | `` !`bash scripts/procedure.sh $1` `` |
| `complete-story.md` | 8 | `Story: $1` |
| `complete-story.md` | 12 | `` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` `` |
| `complete-story.md` | 20 | `` `bash scripts/procedure.sh $1 --parts phase` `` |
| `complete-story.md` | 23 | `` `bash scripts/procedure.sh $1 --parts head` `` |
| `complete-story.md` | 24 | `` `bash scripts/story.sh section $1 <name>` `` |
| `complete-story.md` | 25 | `` `bash scripts/procedure.sh $1 --parts <PHASE>` `` |
| `complete-story.md` | 56 | `` `bash scripts/plan.sh models $1` `` |
| `complete-story.md` | 158 | `` `bash scripts/plan.sh after $1` `` |

Two of each file's sites are whole lines and the six others are spans inside
a line; every span sits on one line, backticks included, so a fixed-string
match per line finds it and no joining is needed. The span on line 20 ends
at its closing backtick, which is what keeps it from being met by line 12
(`--parts phase,returns,rules`).

Baselines, measured on `cad3ff1`: `advance-story.md` is 937 bytes with a
body of 144; after the change the body is 166 bytes, against the limit of
1,200 that `h136_cmd_problems` already enforces (`procedure.test.sh:2658`).
`complete-story.md` holds `$1` 8 times and `$ARGUMENTS` nowhere; neither
file holds any other `$` followed by a digit. `procedure.md` holds `$1` on
20 lines and keeps every one.

**C-3. The callers: every test that pins these lines, and what moves.**
Found with `grep -n -F` for `Story: $1` and for `scripts/<name>.sh ... $1`
over `.claude/tests/`, and confirmed by a run: on a scratch clone of
`cad3ff1` with only the two command files changed as C-2 says, the suites
that read the real files were run unchanged (`## Notes` has the result).
**RED's handoff states that it re-ran the grep on its own tree and names
anything this table lacks.**

*Moves* (a needle read against the real command files, or the fixture that
needle is read against):

| Where | What it is | What it becomes |
|---|---|---|
| `procedure.test.sh:2196` | `H136_PROC_LINE`, read against the real `advance-story.md` by `h136_cmd_problems` | `` !`bash scripts/procedure.sh $ARGUMENTS[0]` `` |
| `procedure.test.sh:2197` | `H136_CS_LINE`, read against the real `complete-story.md` by `h136_ac6_problems` | `` !`bash scripts/procedure.sh $ARGUMENTS[0] --parts phase,returns,rules` `` |
| `procedure.test.sh:2198` | `H136_CS_SPAN`, the same reader | `` `bash scripts/procedure.sh $ARGUMENTS[0] --parts phase` `` |
| `procedure.test.sh:2214, 2220` | `H136_SHORT_BODY`, C-4's body of HARNESS-136, the compliant short command file | both lines take `$ARGUMENTS[0]` |
| `procedure.test.sh:2828, 2831` | the compliant `complete-story.md` fixture of HARNESS-136 AC-6 (`Story:` line, and the span wrapped over two lines) | both take `$ARGUMENTS[0]`; the wrap stays |
| `reporting.test.sh:61` | `NEXT_TABLE`'s `complete-story` row, read against the real file's last paragraph | `complete-story\|bash scripts/plan.sh after $ARGUMENTS[0]` |
| `reporting.test.sh:579, 580, 582` | the regression that moves that needle to an earlier paragraph, and its expected line | follow the row |

A needle that changes keeps its strength: `$1` becomes `$ARGUMENTS[0]` in it
and nothing is shortened or unanchored. The messages that quote these
needles do so through the variable, so they follow.

*Stays* (and why; a `$1` left in a test after this story is one of these):

| Where | Why it keeps `$1` |
|---|---|
| `reporting.test.sh:60, 595 to 597` | the `advance-story` row is read through `procedure_view`, and its last paragraph is `procedure.md`'s (AC-4) |
| `procedure.test.sh:96, 104, 531 to 547, 764 to 1691, 1576, 2017, 2349 to 2374, 3056, 3071, 3092`; `dispatch.test.sh:668, 757, 1002, 2198, 2229, 2250, 2484`; `story.test.sh:420, 429`; `.claude/tests/fixtures/boundaries/HARNESS-095.md:47, 67, 89` | procedure text (`phase.sh set $1 ...`, `plan.sh models $1`, `story.sh section $1`), which lives in `procedure.md`. `h136_cut` (2229) fills `$1` the way `procedure.sh` does, and stays |
| `procedure.test.sh:2710` | `H136_OLD`, the command file as on `a655175`: history, and that file said `$1` |
| `dispatch.test.sh:770` | `R154_BULLET`, `complete-story`'s bullet as on release 154: history |
| `procedure.test.sh:612, 627`; `dispatch.test.sh:1010, 2247`; `story.test.sh:434, 444, 612`; `selftest-needed.test.sh:2407` | a `Story: $1` header in a fixture command file that no assertion reads |
| `story.test.sh:446, 630` | fixture `complete-story` bodies whose needle is `bash scripts/story.sh section`, with no placeholder in it; the suite passes unchanged against the changed real file |
| `refresh.test.sh:1357` | a fixture `advance-story.md` that the refresh is asked to deliver; it is compared with `cmp`, never read for its lines |

`touches:` still names `story.test.sh`, `dispatch.test.sh` and
`refresh.test.sh`, which the first cut of this contract meant to edit. The
re-check found no assertion that needs them, so `**Writes:**` drops them;
`touches:` keeps them as the wider declaration, which costs no pair (every
story in this group already collides on `VERSION` and the floors files). If
RED finds a reason to move one of the *Stays* rows, it amends this block and
says so in the handoff.

Not a caller: `selftest-needed.sh --suites` selects 13 suites for a change
to the two command files, and `reporting` is not one of them (it builds the
path from `$CMD_DIR`). It runs for this story anyway because the story edits
`reporting.test.sh`. That gap is not this story's (`## Out of scope`).

**C-4. The guard for AC-3** lives in `.claude/tests/procedure.test.sh`, in a
`HARNESS-150` block after HARNESS-136's command-file assertions.

- `h150_arg_problems <root>` reads exactly `<root>/.claude/commands/advance-story.md`
  then `<root>/.claude/commands/complete-story.md`, never every file under
  `.claude/commands/`: a consuming project's own commands are its own, and
  the six others here use `$ARGUMENTS` on purpose.
- `<path>` in a reason line is the repo-relative path (`$ADVANCE`,
  `$COMPLETE`), as every other guard in the suite prints it.
- Per file, at most one line per reason, the position line before the
  every-word line; `advance-story.md`'s lines before `complete-story.md`'s.
- The position reason: the first `$` in the file that is directly followed
  by a digit; `<n>` is the whole run of digits (`$10` reports `($10)`). The
  whole file is read, frontmatter included. `$ARGUMENTS[0]` holds no `$`
  followed by a digit and is not reported.
- The every-word reason: any `$ARGUMENTS` whose next character is not `[`,
  the end of a line included. `$ARGUMENTS[1]` is not reported: it names one
  word, and whether it is the right one is AC-1's and AC-2's business.
- A missing file gives `<path>: file is missing`, once, and no other line
  for that file.
- Fixtures: one compliant by construction (both files, never copied from the
  real tree, which in RED is not compliant); AC-3's two controls; a file
  holding `$1` three times and `$2` once (one line, `($1)`); a file holding
  both reasons (two lines, in order); and the real files as they stand
  before this story, built the way HARNESS-136's AC-6 control builds its
  old files: from the real ones, with every `$ARGUMENTS[0]` turned into
  `$1`, which in RED changes nothing and after GREEN takes out exactly what
  the story put in.

**C-5. Where AC-1 and AC-2 are asserted.**

- AC-1's procedure line, `phase.sh show` line, frontmatter, marker and size
  clauses are `h136_cmd_problems` over the real file, with `H136_PROC_LINE`
  moved (C-3). That assertion exists; in RED it goes red on the procedure
  line clause alone, which is its being watched to fail. Its frontmatter
  clause is `h136_fm_ok`, unchanged: `a655175`'s frontmatter with
  `Bash(bash scripts/procedure.sh:*)` added. The story adds no second pin of
  the `allowed-tools` line.
- AC-2's `!` line and its first span are `h136_ac6_problems` over the real
  tree, with `H136_CS_LINE` and `H136_CS_SPAN` moved.
- New, `h150_placeholder_problems <root>`, one line per clause it finds
  broken: the `Story: $ARGUMENTS[0]` line exactly once in each file's body
  (the body is what follows the frontmatter's closing `---`); in
  `complete-story.md`, `$ARGUMENTS[0]` exactly 8 times, counted by
  occurrence and not by line; and each of AC-2's six spans at least once.
  Its wording is RED's to choose.
- The no-`$1` clause of AC-1 and AC-2 is AC-3's guard over the real tree
  printing nothing: `$1` is a `$` followed by a digit. No separate
  assertion.
- AC-4 gets no new assertion. It is carried by the ones it names, which
  exist, were earned by HARNESS-136 and its successors, and go red if
  `procedure.md` loses a `$1` they read. That this story's diff holds
  neither `procedure.md` nor `procedure.sh` is read off the diff at the
  diff review, not by a suite.

Every new assertion is red in RED for the right reason, because the real
files still hold `$1`; the fixture cases cannot run red in RED only where
the helper does not exist yet. No assertion this story adds passes on
arrival against the real tree, so nothing is owed for one (`rules.md`,
"Mutation work per story"). If RED finds one that does, it says so in the
handoff and names the mutation that earns it.

**C-6. What RED should see fail, so that a different picture is a finding.**
With the tests written and the command files untouched: in `procedure`, the
real-tree assertions of `h136_cmd_problems` (one line, the procedure line
clause), of `h136_ac6_problems` (two lines: the `!` line and the span), of
`h150_placeholder_problems` and of `h150_arg_problems` (two lines, one per
file, each `($1)`); in `reporting`, the one real-tree assertion, with
`.claude/commands/complete-story.md: its last paragraph does not name` and
the new needle. The controls built from the real files pass in RED and must
still pass after GREEN. RED raises the floors of the suites whose count it
raises, in `floors.conf` and in `floors.test.sh`'s `COUNTS` table alike
(on `cad3ff1`: `procedure` 551, `reporting` 31).

**C-7. Measurements this story may read out** (2026-12-08, main-session
transcripts of the five projects under `C:/Users/ryanc/.claude/projects/`,
all `"entrypoint":"claude-desktop"`, version 2.1.335 in the sessions
sampled):

- 1,628 `<command-args>` records for the two commands: 1,620 with one word,
  8 with more. These are transcript records, and one invocation can be
  stored more than once, so read them as proportions.
- `Story: $1` literal in 1,730 message texts; `Story: <second word>` in the
  five multi-word invocations quoted in Context (each stored twice).
- 85 arrivals of the procedure line, all as `[run this first, ...]`; 40
  `promptShellHandOff` records for `bash scripts/procedure.sh $1` and one
  for `bash scripts/procedure.sh (worktree --parts phase,returns,rules`.
- No session in the corpus has `"entrypoint":"cli"`. The CLI is unmeasured.
- 2026-12-09, the session that planned this story (desktop client): every
  one-word `/advance-story HARNESS-1xx` it received carried a literal
  `Story: $1`, the procedure line as
  ``[run this first, exactly as written, and use its output: `bash scripts/procedure.sh $1`]``,
  and `ARGUMENTS: HARNESS-1xx` appended. Reported by the orchestrator, not
  re-read from a transcript here.

**C-8. Oracle partition.** Every criterion is **mechanical**: pin the lines,
the counts and the two reasons exactly. Nothing here is calibrated, and
C-7's numbers are context, not thresholds: no assertion reads them.

## Deferred verifications

**DV-1. The defect put back, against the real file.** With `$ARGUMENTS[0]`
in `.claude/commands/advance-story.md`'s `!` line turned back into `$1`,
AC-1's assertion over the real tree **must** fail on its procedure line
clause, and AC-3's guard over the real tree **must** print exactly
`.claude/commands/advance-story.md: names an argument by position ($1), which the client counts from 0`.
RED cannot run this: in RED the file still holds `$1`, so both assertions
are already red and the mutation would change nothing. It is the story's
"defect put back" and, with the same run, the probe against a real line of
the tree that AC-3's new rule over the tree owes. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/commands/advance-story.md 's/procedure\.sh \$ARGUMENTS\[0\]/procedure.sh $1/' -- bash scripts/selftest.sh procedure ``

RED's handoff predicts how many assertions this turns red and names them;
the orchestrator compares the count. Paste the failing assertions and
`mutate.sh`'s restore line here, as a fenced block.

**Result (GATES, 2026-12-09): caught, as RED predicted** (2 red,
`583 passed, 2 failed`; predicted 2, the same two):

```
=== mutate: .claude/commands/advance-story.md (1 line(s) changed by s/procedure\.sh \$ARGUMENTS\[0\]/procedure.sh $1/) ===
  14 - !`bash scripts/procedure.sh $ARGUMENTS[0]`
  14 + !`bash scripts/procedure.sh $1`
    FAIL AC-4 h136_cmd_problems over the real advance-story.md prints nothing: ...
         actual:   .claude/commands/advance-story.md: its body does not carry `!`bash scripts/procedure.sh $ARGUMENTS[0]`` exactly once
    FAIL HARNESS-150 AC-3: h150_arg_problems over the real tree prints nothing: ...
         actual:   .claude/commands/advance-story.md: names an argument by position ($1), which the client counts from 0
procedure: 583 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-150/.claude/state/mutations/.claude_commands_advance-story.md.20261209T221316Z.1787.bak) ===
  14: !`bash scripts/procedure.sh $ARGUMENTS[0]`
```

**DV-2. What the client does with the new line.** This is the audit's
saving, and it can come out either way. A slash command is read from the
project the session was opened in, so a session opened on the main checkout
keeps getting `main`'s command files until this story merges: the
observation needs a desktop session **opened in this story's worktree**,
with the new command files in its tree. There the user types
`/advance-story HARNESS-146` (a DONE story, so there is nothing to advance;
the session stops after reporting what it received). The message that
session receives **must** show `Story: HARNESS-146`, and shows one of:

- the procedure's text inline, beginning `procedure: printing every block:
  HARNESS-146 is in phase DONE` or `Act as the **lead-po** orchestrator`
  (the saving is delivered); or
- ``[run this first, exactly as written, and use its output: `bash scripts/procedure.sh HARNESS-146`]``
  (the id is now right, the call is not saved, and the audit's item 7 stays
  open with this as its evidence).

A third outcome fails the story's premise and stops it: `Story:
$ARGUMENTS[0]` literal, or `Story: HARNESS-146[0]`. That is an
`## Amendments` question for the user, since AC-1 and AC-2 name the
placeholder.

RED and GREEN cannot run this: a suite cannot type a slash command into a
client, and neither can the orchestrator. **Owner: GATES**, with one step
that is the user's. Paste, as a fenced block, the first lines of the
message as that session received it, and the `promptShellHandOff` record or
its absence from that session's transcript
(`grep -o 'promptShellHandOff[^]]*' <session>.jsonl | tail -1`, the newest
file under `C:/Users/ryanc/.claude/projects/D--adh-HARNESS-150/`). If the
user does not open that session before REVIEW, write `WAIVED`, with the
reason that the orchestrating session cannot load the worktree's command
files, and record the first `/advance-story` typed on `main` after the
merge in the audit's item 7 at REVIEW → DONE instead. For the CLI, paste
the same from one invocation there, or write `WAIVED` with the reason if
the user has no CLI session to give; the audit already lists the CLI as
unchecked.

**Result (GATES, 2026-12-09): the saving is delivered.** The user opened a
desktop session (client 2.1.335) in `D:/adh-HARNESS-150` and typed
`/advance-story HARNESS-146`. Its transcript,
`C:/Users/ryanc/.claude/projects/D--adh-HARNESS-150/955f61ea-a9db-490b-8505-bff097b27c22.jsonl`,
shows the message as received (first lines; `\n` rendered):

```
Story: HARNESS-146

Current harness state:
Active story
------------
  # Written by scripts/phase.sh — do not edit by hand.
  STORY_ID=HARNESS-150
  ...
The procedure for the phase this story is in:
<persisted-output>
Output too large (43.8KB). Full output saved to: ...\tool-results\...
```

and the procedure's own first line inline in the same transcript:

```
procedure: printing every block: HARNESS-146 is in phase DONE, which has no block of its own
```

`grep -o 'promptShellHandOff[^]]*'` over that transcript prints nothing: the
`!` line ran inline, with no hand-off. `Story:` is the first word, not a
literal placeholder. (The 43.8 KB output was persisted to a file because a
DONE story prints every block; a story in flight prints one phase's block.)
The CLI: **WAIVED** - only the desktop client was probed in this story; the audit already
lists the CLI as unchecked.

Budget (`rules.md`, "Mutation work per story"): DV-1 only, one mutation
and one run of the `procedure` suite. It is both the defect put back and
the real-line probe. DV-2 is an observation, not a mutation. No assertion
this story adds passes on arrival (Contract C-5), so none is owed a
mutation of its own.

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

Planned by `bash scripts/plan.sh write HARNESS-150` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-09, second pass): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; dispatched from `/advance-story HARNESS-150` on `cad3ff1`. No override.
- RED (2026-12-09): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override.
- GREEN (2026-12-09): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports. No override.
- DIFF-REVIEW round 1 (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`). No override.
## Out of scope

- **Trimming `complete-story.md`'s body.** The audit's CX-4 is about the
  placeholder only. The body's size belongs to its item 10 (CX-1), which is
  not in this group.
- **`procedure.md` and `procedure.sh`.** The procedure keeps its `$1`, which
  the script fills. A trailing `.` or `,` on a typed id (`HARNESS-139.` and
  `CAL-060,` are both in the corpus) still fails open to the whole file;
  stripping it is a possible later story for `procedure.sh`.
- **The six other command files**, which use `$ARGUMENTS` for free text.
- **Why the client hands a `!` command to the model.** This story records
  what it observes (DV-2) and changes nothing to steer it.
- **`allowed-tools`.** Unchanged in both files.
- **The comment at `scripts/procedure.sh:41`**, which says what
  `bash scripts/procedure.sh $1 --parts ...` becomes when `$1` expands to
  nothing. It will describe the old spelling; AC-4 keeps the script
  untouched, and the behaviour it describes is the same for an unfilled
  `$ARGUMENTS[0]`.
- **Test fixtures that say `$1` and are read by no assertion** (Contract
  C-3, *Stays*).
- **`selftest-needed.sh --suites` not selecting `reporting`** for a change
  to a command file (Contract C-3). `reporting.test.sh` reads all nine
  command files through `$CMD_DIR`, so the path-name mapping does not see
  it. A possible later story; this one runs the suite because it edits it.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Level: shell guards over the two command files, in `.claude/tests/procedure.test.sh`
(new block `HARNESS-150`, after HARNESS-136's AC-6 and before HARNESS-148) and
`.claude/tests/reporting.test.sh`. The artefact is prose read by a client, so a
guard over its lines is the only instrument a suite has (`tdd-cycle`, "code no
machine you have can execute"); the client's behaviour is DV-2's. Every
criterion is mechanical (C-8): the placeholder, the two `Story:`/`!` lines,
AC-2's six spans and count of 8, and AC-3's two reason lines are read out of
the criteria into variables (`H150_STORY`, `H150_ARG`, `H150_COUNT`,
`H150_SPANS`, `H150_POS_TAIL`, `H150_EVERY`), never re-derived.

| AC | Where it is asserted |
|---|---|
| AC-1 `!` procedure line, `phase.sh show` once, frontmatter, no marker, body <= 1,200 | `h136_cmd_problems` over the real file, `H136_PROC_LINE` moved to `$ARGUMENTS[0]` (C-3). Red in RED on the procedure-line clause alone. |
| AC-1 `Story: $ARGUMENTS[0]` once | `h150_placeholder_problems` over the real tree |
| AC-1 / AC-2 no `$1` | `h150_arg_problems` over the real tree printing nothing |
| AC-2 `!` line once, first span | `h136_ac6_problems` over the real tree, `H136_CS_LINE` / `H136_CS_SPAN` moved |
| AC-2 `Story:` line, count 8, six spans | `h150_placeholder_problems` over the real tree |
| AC-2 last paragraph names `bash scripts/plan.sh after $ARGUMENTS[0]` | `reporting.test.sh` real-tree `reporting_problems`, `NEXT_TABLE` row moved (C-3) |
| AC-3 | `h150_arg_problems`: real tree, AC-3's three controls, 9 more fixture cases |
| AC-4 | no new assertion (C-5); HARNESS-136 AC-1..3 and the `procedure_view` needles (`STEP_BACK`, reporting's advance-story row) are untouched and pass |

Controls (all built from fixtures, all pass in RED, all must pass after GREEN):
the real files "as before this story" (`h150_old`: every `$ARGUMENTS[0]` in the
real files turned into `$1`) give AC-3's `($1)` line for each file, fail
`h136_cmd_problems` on the procedure line only, fail `h136_ac6_problems` on the
`!` line and the span only, and fail `h150_placeholder_problems` on both
`Story:` lines, the count (0 of 8) and each of the six spans. A compliant
fixture built by construction (`h150_good`, never copied from the real tree)
is silent for all three guards; each AC-3 / placeholder case changes one thing
in it.

## Handoff: RED -> GREEN

Written by the test-developer (RED dispatch, resolved model: Opus 5.5,
`claude-opus-5-5`; the definition's `model: opus`, no override), 2026-12-09.

**Commands** (run one after the other; procedure took 50-60 s here):

    bash scripts/attest.sh -- bash scripts/selftest.sh procedure
    bash scripts/attest.sh -- bash scripts/selftest.sh reporting
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

Records, all on tree `25e4415f5f3837193752a19e6d08dec4b686075a` (`attest.sh check` says `fresh` for each):

    procedure : last: 1 of 1 harness suite(s) FAILED.   log: .claude/state/attest-logs/20261209T215357Z.1168.log   (exit 1, 50 s)
    reporting : last: 1 of 1 harness suite(s) FAILED.   log: .claude/state/attest-logs/20261209T215458Z.1379.log   (exit 1)
    gates --fast : last: All required gates passed (0 ran, 5 unconfigured, 0 known).   log: .claude/state/attest-logs/20261209T215510Z.327.log

(reporting was attested twice in a row by mistake, same tree; the record is the
second run, `20261209T215458Z.1379.log`, identical result.) `gates --fast` has
nothing to judge here: every gate in this repository's `project.conf` is
unconfigured (Context). `check-sigpipe.sh`: 70 files, 0 findings;
`check-grep-count.sh`: 70 files, 0 findings.

**The failure, verbatim from the procedure log** (exactly C-6's picture: four
real-tree assertions, nothing else red):

    FAIL AC-4 h136_cmd_problems over the real advance-story.md prints nothing: a655175's frontmatter plus `Bash(bash scripts/procedure.sh:*)`, the two `!` lines once each, no marker line, a body of at most 1,200 bytes
         expected: 
         actual:   .claude/commands/advance-story.md: its body does not carry `!`bash scripts/procedure.sh $ARGUMENTS[0]`` exactly once
    FAIL AC-6 h136_ac6_problems over the real tree prints nothing: complete-story permits `Bash(bash scripts/procedure.sh:*)`, carries `!`bash scripts/procedure.sh $ARGUMENTS[0] --parts phase,returns,rules`` once and says to read each phase's block with `bash scripts/procedure.sh $ARGUMENTS[0] --parts phase` after `bash scripts/phase.sh set`; lead-po's `## Orchestrating` names `bash scripts/procedure.sh`
         expected: 
         actual:   .claude/commands/complete-story.md: its body does not carry `!`bash scripts/procedure.sh $ARGUMENTS[0] --parts phase,returns,rules`` exactly once
         .claude/commands/complete-story.md: does not say to read each phase's block with `bash scripts/procedure.sh $ARGUMENTS[0] --parts phase` on entering it, after `bash scripts/phase.sh set`
    FAIL HARNESS-150 AC-3: h150_arg_problems over the real tree prints nothing: neither command file names an argument by position ($1 is the client's second word) or passes every word typed
         expected: 
         actual:   .claude/commands/advance-story.md: names an argument by position ($1), which the client counts from 0
         .claude/commands/complete-story.md: names an argument by position ($1), which the client counts from 0
    FAIL HARNESS-150 AC-1, AC-2: h150_placeholder_problems over the real tree prints nothing: `Story: $ARGUMENTS[0]` once in each body, complete-story holds `$ARGUMENTS[0]` exactly 8 times and carries each of AC-2's six spans
         expected: 
         actual:   .claude/commands/advance-story.md: its body does not carry `Story: $ARGUMENTS[0]` exactly once
         .claude/commands/complete-story.md: its body does not carry `Story: $ARGUMENTS[0]` exactly once
         .claude/commands/complete-story.md: holds `$ARGUMENTS[0]` 0 times, wants exactly 8
         .claude/commands/complete-story.md: does not carry the span `bash scripts/procedure.sh $ARGUMENTS[0] --parts phase`
         .claude/commands/complete-story.md: does not carry the span `bash scripts/procedure.sh $ARGUMENTS[0] --parts head`
         .claude/commands/complete-story.md: does not carry the span `bash scripts/story.sh section $ARGUMENTS[0] <name>`
         .claude/commands/complete-story.md: does not carry the span `bash scripts/procedure.sh $ARGUMENTS[0] --parts <PHASE>`
         .claude/commands/complete-story.md: does not carry the span `bash scripts/plan.sh models $ARGUMENTS[0]`
         .claude/commands/complete-story.md: does not carry the span `bash scripts/plan.sh after $ARGUMENTS[0]`
    procedure: 581 passed, 4 failed
    FAIL procedure  did 581 units of work, below the floor of 585 in .claude/tests/floors.conf

and from the reporting log:

    FAIL reporting_problems over the real tree prints nothing: every site that speaks to the user carries the reporting rule
         expected: 
         actual:   .claude/commands/complete-story.md: its last paragraph does not name `bash scripts/plan.sh after $ARGUMENTS[0]`
    reporting: 30 passed, 1 failed
    FAIL reporting  did 30 units of work, below the floor of 31 in .claude/tests/floors.conf

Why it is the right failure: every red line names a `$1` site of C-2's table
still in the real files (the procedure line, the `!` line and span, both
`Story:` lines, the six spans, the last paragraph), and nothing else is red:
no syntax error, no fixture error, every control passes.

**What GREEN does** is exactly Contract C-2 and nothing else: each `$1` in the
two command files becomes `$ARGUMENTS[0]` (2 sites in `advance-story.md`, 8 in
`complete-story.md`), no reflow, no frontmatter change; VERSION at GATES.
Verified on a scratch clone (outside this worktree, thrown away): the RED base
plus these test files plus `sed 's/\$1/$ARGUMENTS[0]/g'` over the two command
files gave `procedure: 585 passed, 0 failed` and `reporting: 31 passed, 0
failed`; `advance-story.md` became 959 bytes (body 166, as C-2 says). There is
no other `$` followed by a digit in either file, so the global substitution and
C-2's ten sites are the same change.

**Shape the tests pin** (no module is imported; the "interface" is lines):

- `.claude/commands/advance-story.md` body: the whole line `Story: $ARGUMENTS[0]`
  once, `` !`bash scripts/phase.sh show` `` once, `` !`bash scripts/procedure.sh $ARGUMENTS[0]` ``
  once; no `$<digit>` anywhere; no `$ARGUMENTS` not followed by `[`;
  frontmatter unchanged (`h136_fm_ok`).
- `.claude/commands/complete-story.md`: the whole line `Story: $ARGUMENTS[0]`
  once in the body; `` !`bash scripts/procedure.sh $ARGUMENTS[0] --parts phase,returns,rules` ``
  once as a line; `$ARGUMENTS[0]` exactly 8 times by occurrence; each of the six
  spans on one line, backticks included; the span
  `` `bash scripts/procedure.sh $ARGUMENTS[0] --parts phase` `` in the same
  paragraph as `bash scripts/phase.sh set`; the last paragraph naming
  `bash scripts/plan.sh after $ARGUMENTS[0]`; no `$<digit>`, no bare `$ARGUMENTS`.
- Not constrained: anything else in either file; the other six command files.

**Each test, one line** (procedure.test.sh, HARNESS-150 block unless noted):

| Test | Asserts | AC |
|---|---|---|
| HARNESS-136 AC-4 real-tree (moved needle) | real advance-story carries `!`...procedure.sh $ARGUMENTS[0]`` once etc. | AC-1 |
| HARNESS-136 AC-6 real-tree (moved needles) | real complete-story carries the `!` line once and the first span after `phase.sh set` | AC-2 |
| HARNESS-136 AC-4 / AC-5 / AC-6 fixtures with `H136_SHORT_BODY` and the AC-6 compliant file (moved) | compliant fixtures still silent with the new needles | AC-1, AC-2 |
| real tree: `h150_arg_problems` prints nothing | no `$<digit>`, no bare `$ARGUMENTS` in either file | AC-1, AC-2, AC-3 |
| real tree: `h150_placeholder_problems` prints nothing | both `Story:` lines, count 8, six spans | AC-1, AC-2 |
| controls: before-story files, arg guard | `($1)` line each, advance first | AC-3 control |
| controls: before-story advance, `h136_cmd_problems` | procedure-line clause only | AC-1 control |
| controls: before-story complete, `h136_ac6_problems` | `!` line and span only | AC-2 control |
| controls: before-story files, placeholder guard | 2 Story lines, count 0, six spans, in that order | AC-1, AC-2 control |
| compliant fixture x3 | silent for both h150 guards and `h136_cmd_problems` | fixture validity |
| every-word | `!` line with `$ARGUMENTS` gives the second reason only | AC-3 control |
| dollar-zero | `Story: $0` gives the first reason only, `($0)` | AC-3 control |
| many | `$1` x3 and `$2` x1 give one line, `($1)` | AC-3 |
| first-wins | `$2` before `$1` gives `($2)` | AC-3 (first occurrence) |
| digits | `$10` gives `($10)` | AC-3 / C-4 |
| both | both reasons, position line first even though `$ARGUMENTS` comes first | AC-3 |
| eol | `$ARGUMENTS` at end of line is the every-word reason | C-4 |
| index-one | `$ARGUMENTS[1]` not reported | C-4 |
| frontmatter | `$1` in the frontmatter is reported | C-4 |
| two-files | advance's lines, in reason order, before complete's | AC-3 / C-4 |
| missing | `file is missing` once; the other file still read | C-4 |
| other-commands | a `$1` in another command file is not read | C-4 |
| story-twice / story-not-whole / story-in-frontmatter | the `Story:` line must be whole, once, in the body | AC-1, AC-2 |
| count-nine / count-two-on-a-line | count is exact and by occurrence | AC-2 |
| span-0 .. span-5 | each span missing alone, count kept at 8, reported alone | AC-2 |
| span-placeholder-lost | count 7 and that span, in order | AC-2 |
| missing-both | `file is missing` per file, nothing else | C-4 |
| reporting.test.sh real tree (moved `NEXT_TABLE` row) | complete-story's last paragraph names `bash scripts/plan.sh after $ARGUMENTS[0]` | AC-2 |
| reporting.test.sh `ac4-needle-earlier` (moved) | that needle only in an earlier paragraph is reported | AC-2 |

**Passed on arrival.** No assertion over the real tree passes on arrival: the
four in procedure and the one in reporting are all red. Every fixture case and
control passes in RED by design (C-5, C-6); they read only files the suite
builds, and the before-story controls read the real files through a
transformation that in RED is the identity. No real-tree assertion this story
adds is green, so nothing is owed a mutation of its own (`rules.md`, "Mutation
work per story").

**Negative controls, expected values** (no threshold: every value is an exact
line set; measured in RED by the suite itself, since nothing here fails at
import, and again after a simulated GREEN on the scratch clone):

| Control | Expected | Measured in RED | Measured on simulated GREEN |
|---|---|---|---|
| before-story files, `h150_arg_problems` | 2 lines, `($1)` each | 2 lines, pass | pass |
| before-story advance, `h136_cmd_problems` | 1 line (procedure line) | pass | pass |
| before-story complete, `h136_ac6_problems` | 2 lines (`!` line, span) | pass | pass |
| before-story files, `h150_placeholder_problems` | 9 lines (2 Story, count 0, 6 spans) | pass | pass |
| `!` line with `$ARGUMENTS` | 1 line, every-word | pass | pass |
| `Story: $0` | 1 line, `($0)` | pass | pass |

**DV-1 and DV-2: declined, both GATES-owned.** RED cannot run DV-1: the real
file still holds `$1`, so the mutation `s/procedure\.sh \$ARGUMENTS\[0\]/procedure.sh $1/`
matches nothing (mutate.sh would refuse it). RED cannot run DV-2: a suite
cannot type a slash command into a client. **DV-1 prediction: 2 assertions
red**, `procedure: 583 passed, 2 failed`: (1) HARNESS-136 AC-4's real-tree
`h136_cmd_problems`, one line, `.claude/commands/advance-story.md: its body does not carry `` `!`bash scripts/procedure.sh $ARGUMENTS[0]`` `` exactly once`;
(2) HARNESS-150 AC-3's real-tree `h150_arg_problems`, exactly
`.claude/commands/advance-story.md: names an argument by position ($1), which the client counts from 0`.
Not red: `h150_placeholder_problems` (the `Story:` line keeps
`$ARGUMENTS[0]`; advance-story has no count clause) and every before-story
control (the transformation turns the remaining `$ARGUMENTS[0]` into `$1` and
gives the same file). I ran that mutation on the scratch clone after the
simulated GREEN, not on this tree: `procedure: 583 passed, 2 failed`, those
two. That is a prediction for GATES to confirm, not DV-1's evidence.

**Floors.** `procedure` 551 -> 585 in `.claude/tests/floors.conf` and in
`floors.test.sh`'s `COUNTS`. Derived: the RED base measured on a clean clone,
`procedure: 551 passed, 0 failed`; this tree executes 585 (`581 passed, 4
failed`), 34 new unconditional assertions (real tree 2, before-story controls
4, compliant fixture 3, AC-3 cases 12, placeholder cases 13); the simulated
GREEN passed all 585. `reporting` stays 31: two needles moved, no assertion
added (base `31 passed, 0 failed`, RED `30 passed, 1 failed`). selftest counts
passes, so both suites sit below their floors until GREEN; that is the RED.
The history comment is at the end of `floors.conf`.

**Callers (C-3) re-checked on this tree.** `grep -rn -F 'Story: $1' .claude/tests/`
and `grep -rnE 'scripts/[a-z-]+\.sh[^`]*\$1' .claude/tests/`. Everything C-3's
*Moves* table names was moved and nothing else. Every remaining hit is either in
C-3's *Stays* table (procedure-text lines in procedure/dispatch/story suites and
the boundaries fixture, `H136_OLD`, `R154_BULLET`, the fixture headers,
`refresh.test.sh:1357`) or a hit the table does not list because it is not a
placeholder at all: a shell function's own `"$1"` (`run-queue.test.sh:503,
1872, 2535-2536`, `boundaries.test.sh:374, 582`, `sigpipe.test.sh:954`,
`gates.test.sh:2680`, `plan.test.sh:2453`, `security-audit.test.sh:495`,
`proven-tree.test.sh:203, 505`, `selftest-needed.test.sh:286, 388`), procedure
text in `dispatch.test.sh:1316, 1384` (`phase.sh set \$1 REVIEW`, read from
procedure.md), and the label of `procedure.test.sh` HARNESS-136 AC-3
(`as \`bash scripts/procedure.sh \$1 --parts ...\` runs when \$1 expands to
nothing`), which describes procedure.sh's fail-open case and reads no file.
Line numbers in `procedure.test.sh` after 2196 moved by this story's edits.
Not re-run here: the other 11 suites the planning run cleared; this story
changes none of their files.

**Files touched:** `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, this story
(`## Test plan`, this section). Not touched: the two command files, VERSION,
`procedure.md`, `procedure.sh`. Nothing committed.

**For GREEN.** Nothing changes the approach. The contract was not amended.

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

## Diff review

### Round 1 (2026-12-09)

Dispatch: `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved
Fable 5.2 (`claude-fable-5-2`), no override. It ran beside the attested
`--changed` run on `860eed7` and changed no file. Report, pasted whole (the
harness neutralised two quoted transcript tags in it, written here as
`command-args`):

Reviewer: fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved to **Fable 5.2** (`claude-fable-5-2`). No override was visible to me. I changed no file and started no gate or self-test run; `git status --short` in the worktree was empty after my last command.

What this change does: The two story commands (`/advance-story`, `/complete-story`) stop naming the story id as `$1` and name it `$ARGUMENTS[0]`, at ten places. The client counts `$N` from 0, so `$1` was the second word typed, was left unfilled for a one-word invocation, and the line that prints the procedure was handed to the model instead of being run. The tests move the needles that pin those lines and add two guards over the two files.

What I checked:
- The diff against `origin/main` (merge base `cad3ff1`), all nine files. The command-file change is exactly ten `$1` → `$ARGUMENTS[0]`, with no frontmatter line and no other character touched. Neither `.claude/harness/procedure.md` nor `scripts/procedure.sh` is in the diff, as AC-4 requires.
- The floors: 2 + 4 + 3 + 12 + 13 = 34 new assertions, counted by hand in the new block; 551 + 34 = 585 in both `floors.conf` and `floors.test.sh`.
- The two new guards, read line by line: the `Story:` line count starts after the frontmatter's closing `---`, the count of 8 is by occurrence, the first span cannot be satisfied by the `--parts phase,returns,rules` line because it ends at its backtick, and each span case keeps the count at 8 so only the span is reported.
- Other places that still say `$1`: the 20 lines in `procedure.md` are the procedure's own, which `procedure.sh` fills (AC-4, correct to keep). `CLAUDE.md`, `README`, the skills and the agent definitions hold no claim that the commands use `$1`. The only stale one is finding 1.
- Other copies of the command files: `git ls-files` shows only the two under `.claude/commands/`. No template or shipped-doc copy exists, so the refresh delivers these two files and nothing else needs the change.
- Trailing words, run read-only from the worktree: `bash scripts/procedure.sh 'HARNESS-150,'`, `'[0]'` and `'"HARNESS-150"'` each print `procedure: printing every block: the id is not one path component`, and no argument prints `no story id was given`. All exit with the whole file, never a usage error.
- Whether trailing words still reach the model: the DV-2 transcript (`C:/Users/ryanc/.claude/projects/D--adh-HARNESS-150/955f61ea-a9db-490b-8505-bff097b27c22.jsonl`) still carries the `command-args` tag with `HARNESS-146` beside the message, holds no appended `ARGUMENTS:` line and no `promptShellHandOff` record. So what the user typed is still delivered through that tag.

**Nice to have:**

1. **A comment still says the command files pass `$1`** (`scripts/procedure.sh:40-42`)
   - **What this is:** The comment explaining why a first argument of `--parts` means "no id was given".
   - **Problem:** It says that is what `bash scripts/procedure.sh $1 --parts ...` becomes when `$1` expands to nothing. After this story the command file's line reads `$ARGUMENTS[0]`, so the comment describes a line that no longer exists.
   - **Fix:** Reword the comment to name `$ARGUMENTS[0]`, in `scripts/procedure.sh`. AC-4 says this story does not write that file, so it belongs in a later story, not this one.
   - **If we skip it:** Nothing breaks; a reader of the script is pointed at the old placeholder.
   - **Route:** GATES

2. **An id typed with a trailing comma gets the whole procedure, not its phase** (`.claude/commands/advance-story.md:14`, `scripts/procedure.sh`)
   - **What this is:** The line that prints the procedure for the story's phase, now given the first word typed.
   - **Problem:** `/advance-story HARNESS-150, please` gives `Story: HARNESS-150,` and `procedure.sh HARNESS-150,`, which prints every block: 44,588 bytes against 20,975 for the clean id, with `$1` left unfilled on 20 lines. Four of the five multi-word invocations the story quotes had that comma. It is safe, and better than before, when the same invocation passed the word `please`.
   - **Fix:** Have `scripts/procedure.sh` drop trailing punctuation from the id before judging it. That changes HARNESS-136's fail-open rule, so it is a story of its own.
   - **If we skip it:** Those invocations cost about 24 KB of extra context each and the model has to work out the id itself, as it does today.
   - **Route:** GATES

Not checked: the CLI (DV-2 waives it; only the desktop client 2.1.335 was observed), an invocation with no argument at all, and the size at which the client stores a `!` line's output in a file instead of inlining it. The 43.8 KB output in DV-2 was stored that way; the largest in-flight output I measured is 23,624 bytes (`/advance-story` at GATES), and no transcript shows whether that arrives inline.

Verdict: Ship.

**Orchestrator, round 1.** Both findings are Nice to have and both name
`scripts/procedure.sh`, which AC-4 says this story leaves unchanged; neither
is taken here. They are offered to the user as a follow-up story.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-09T22:14:30Z
    commit: f4bd360
    tree:   717794d2c9572392006d80e4a081a6b2e70d42d1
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
  changes two placeholders and weakens nothing; whether it saves the call
  the audit counted is open (DV-2).
- **Question 1, for the user, before RED.** A probe on today's `main`, no
  file changed, in a new desktop session: type
  `/advance-story HARNESS-146 HARNESS-146`. With two words, today's `$1` is
  filled with the second, so the `!` line becomes a clean
  `bash scripts/procedure.sh HARNESS-146`. Does the procedure arrive inline
  (its first line will be `procedure: printing every block: HARNESS-146 is
  in phase DONE, which has no block of its own`), or as `[run this first,
  ...]`? HARNESS-146 is DONE, so there is nothing for that session to
  advance; stop it there. Inline means the saving is real and this story
  delivers it. Handed off means the client hands off any `!` line that
  carries an argument, and this story then fixes the wrong word only.
- **Question 2, for the user, before RED.** `$ARGUMENTS[0]` itself has not
  been seen in this client: it is the documented spelling, and `$1` behaving
  as "the second word" is consistent with it. Confirming it needs a command
  file, which planning may not write. A scratch command outside the
  repository would do (`~/.claude/commands/args-probe.md`, body
  `all=[$ARGUMENTS] first=[$ARGUMENTS[0]] second=[$1]`, typed as
  `/args-probe AAA BBB`), in the desktop client and in the CLI if there is
  one. If it is not confirmed before RED, DV-2 is where it shows.
  **Still unanswered on 2026-12-09.** RED can start without question 1:
  either answer leaves the criteria as they are. RED can start without
  question 2 as well, at a known price: if the client does not fill
  `$ARGUMENTS[0]`, that shows at DV-2 in GATES, after the criteria are
  frozen, and AC-1 and AC-2 then need an `## Amendments` entry and a second
  cycle. One scratch command answers both in a minute, so the planning
  dispatch recommends it before RED. `~/.claude/commands/args-probe.md`:

      ---
      allowed-tools: Bash(echo:*)
      ---
      all=[$ARGUMENTS] first=[$ARGUMENTS[0]] second=[$1]
      !`echo ran-inline $ARGUMENTS[0]`

  typed as `/args-probe AAA BBB` and as `/args-probe AAA`. `first=[AAA]`
  answers question 2. `ran-inline AAA` in place of the `!` line answers
  question 1 with yes; a `[run this first, ...]` line answers it with no.
- **Question 3, for the user.** The audit's `## Decided` says nothing in it
  is settled until the user approves it, and records approval for item 6
  only (2026-12-09, HARNESS-149). Is item 7 approved? This story is item 7;
  its approval belongs on the audit's `**Approved:**` line before the PR.
- **Question 4, for the user, by GATES.** DV-2 needs one thing typed by the
  user in a desktop session opened in the worktree `D:/adh-HARNESS-150`
  (`/advance-story HARNESS-146`), because the orchestrating session loads
  its commands from the main checkout. Will the user do that at GATES, or
  is DV-2 waived there and read off the first invocation after the merge?
- **Planning closed 2026-12-09 on `cad3ff1`.** What the re-check changed:
  the criteria no longer need a commit to be read (a suite cannot read
  `4986995` in a shallow clone or a consumer's copy), AC-2 names its six
  spans itself, AC-3 says what one line means when a file offends more than
  once, and AC-4 names the assertions that carry it. `**Writes:**` lost
  `story.test.sh`, `dispatch.test.sh` and `refresh.test.sh` (Contract C-3).
- **The callers, checked by a run** (2026-12-09). A scratch clone of
  `cad3ff1`, the two command files changed as Contract C-2 says, no test
  changed, each suite run on its own: `procedure` 549 passed, 2 failed (the
  real-tree assertions of `h136_cmd_problems` and `h136_ac6_problems`, three
  reason lines between them); `reporting` 30 passed, 1 failed (the
  real-tree assertion: `complete-story.md` no longer names
  `bash scripts/plan.sh after $1` in its last paragraph); `story` 100, `dispatch` 312,
  `attest` 260, `phase` 73, `policy` 17 and `shipped-docs` 27 passed with
  none failed. Not run there: `boundaries`, `gate-reminder`, `lib`,
  `refresh`, `security-audit` and `selftest-needed`, which name
  `advance-story.md` only as a fixture path they write. The clone was
  thrown away; nothing in this tree was changed by it.
- **Other stories that write `complete-story.md`.** `plan.sh conflicts`
  reports HARNESS-164 against this story on it, on `procedure.test.sh` and
  on `reporting.test.sh`. If HARNESS-164 lands first and adds or removes a
  `$1` site, AC-2's count of 8 is wrong and is an `## Amendments` question.
- The audit named `$ARGUMENTS` as the likely placeholder. This story does
  not use it, for the reason in Context: it carries every word typed, and
  `procedure.sh` prints nothing when given a second word it does not know.
- **User answers, 2026-12-09.** Yes to all four: audit item 7 approved
  (recorded under the audit's `## Decided`); the AC-1 frontmatter rewording
  to HARNESS-136 AC-4's existing clause accepted; at GATES the user opens a
  desktop session in `D:/adh-HARNESS-150` and types `/advance-story
  HARNESS-146` for DV-2; and the orchestrator creates the scratch command
  `~/.claude/commands/args-probe.md` for the user to type before RED
  (questions 1 and 2).
- **Probe result (questions 1 and 2), 2026-12-09, desktop client.** The
  orchestrator created `~/.claude/commands/args-probe.md` (body
  `all=[$ARGUMENTS] first=[$ARGUMENTS[0]] second=[$1]` and
  `` !`echo ran-inline $ARGUMENTS[0]` ``, `allowed-tools: Bash(echo:*)`);
  the user typed it in a new session and reported:
  - `/args-probe AAA BBB`: `$ARGUMENTS` = `AAA BBB`, `$ARGUMENTS[0]` = `AAA`,
    `$1` = `BBB`; the `!` line ran inline and printed `ran-inline AAA`.
  - `/args-probe AAA`: `$ARGUMENTS` = `AAA`, `$ARGUMENTS[0]` = `AAA`, `$1`
    left as the literal `$1`; the `!` line again printed `ran-inline AAA`.
  So the client fills `$ARGUMENTS[0]` with the first word, counts `$N` from
  0, leaves an unfilled `$N` as literal text, and runs a `!` line inline
  once its placeholder is filled. That supports the story's reading that
  today's `procedure.sh` line is handed off because its `$1` is left
  unfilled, and that `$ARGUMENTS[0]` will both name the right word and let
  the line run inline. DV-2 at GATES still checks it on the real command.
  The scratch command was deleted afterwards.
- RED verified by the orchestrator with `attest.sh check` (all three `fresh`,
  tree `25e4415`, not re-run): `selftest.sh procedure` exit 1, `581 passed, 4
  failed` - the four real-tree assertions C-6 names (`h136_cmd_problems`,
  `h136_ac6_problems`, `h150_arg_problems`, `h150_placeholder_problems`);
  `selftest.sh reporting` exit 1, `30 passed, 1 failed` - the real-tree
  `reporting_problems` on `plan.sh after $ARGUMENTS[0]`; `gates.sh --fast`
  exit 0 with every gate unconfigured. The lines the diff removes from the two
  suites are exactly C-3's moves, nothing else.
- GREEN verified by the orchestrator with `attest.sh check` (all three
  `fresh`, tree `4af6924`, not re-run): `selftest.sh procedure` exit 0, `585
  passed, 0 failed`; `selftest.sh reporting` exit 0, `31 passed, 0 failed`;
  `gates.sh` exit 0, `All required gates passed` with every gate
  unconfigured. The word diff is exactly ten `$1` -> `$ARGUMENTS[0]` tokens
  over the two command files and nothing else; no test file in the diff.
  Unattested by the developer: `story` 100/0, `dispatch` 312/0.
- GATES (2026-12-09): DV-1 caught exactly the two assertions RED predicted.
  Release 171 (main is at 170; no other worktree claims 171). The VERSION
  bump moved the tree, so the full gates ran again, attested: `fresh`, exit 0,
  `All required gates passed (0 ran, 7 unconfigured, 0 known)`. DV-2 waits on
  the user's session in this worktree.
- GATES → REVIEW (2026-12-09): `--floors` named `floors` and `procedure`; run
  on their own, one after another: `floors` - `1 harness suite(s) passed.`;
  `procedure` - `1 harness suite(s) passed.`
- Self-test at GATES → REVIEW (2026-12-09), log
  `attest-logs/20261209T225834Z.1005.log`:

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     027249297846e4b4b38b5a70df63b5105527ce0c
      exit:     0
      duration: 851s
      last:     19 harness suite(s) passed.

  Header: `selftest: --changed — 19 of 38 suite(s) selected`. Diff review
  round 1: `Verdict: Ship.`
- DONE (2026-12-09): merged as #245 (`c29d683`). CI on the PR, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48428352657: `gates` 2 m 39 s, `38 harness suite(s) passed.`, `procedure: 585 passed, 0 failed`, `reporting: 31 passed, 0 failed`, floors `10518 assertions executed, 10452 declared`; `boundaries` (run 48428352701) 5 s, passed. The first `/advance-story HARNESS-150` typed on `main` after the merge arrived with `Story: HARNESS-150` and the procedure inline (no hand-off), in the orchestrating session.
