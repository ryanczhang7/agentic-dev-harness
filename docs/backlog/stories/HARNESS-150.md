---
id: HARNESS-150
title: The story commands name their first argument with a placeholder the client substitutes
slug: the-story-commands-name-their-first-argu
epic: 
type: fix
status: todo
phase: PLANNED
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
