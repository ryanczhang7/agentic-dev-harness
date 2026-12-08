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
the procedure injection" (evidence CX-4). The decision is settled: the two
story commands stop naming their argument with `$1`. Which placeholder
replaces it, and what that buys, was **not** settled by the audit; it was
measured for this story on 2026-12-08, from the main-session transcripts
under `C:/Users/ryanc/.claude/projects/D--*/` (Contract C-5), and one part
of it is still open (`## Notes`, question 1).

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
(HARNESS-136 AC-3). Checked on `4986995`: `HARNESS-139[0]`, `[0]` and
`CAL-060,` each print `procedure: printing every block: the id is not one
path component` and then the whole file.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh procedure`, which pins the two command files'
lines (HARNESS-136 AC-4, AC-6), and by the other suites of Contract C-3. CI
runs every suite on the PR.

## Acceptance criteria

- **AC-1** — Given `.claude/commands/advance-story.md`, when it is read,
  then its body carries the lines `Story: $ARGUMENTS[0]` and
  `` !`bash scripts/procedure.sh $ARGUMENTS[0]` ``, each exactly once, and
  `` !`bash scripts/phase.sh show` `` exactly once; no `$1` occurs anywhere
  in the file; its frontmatter is byte for byte the one on `4986995`; and
  the body is still at most 1,200 bytes (HARNESS-136 AC-4). *Control:* the
  file on `4986995` fails the two placeholder lines and the no-`$1` clause.
- **AC-2** — Given `.claude/commands/complete-story.md`, when it is read,
  then its body carries the lines `Story: $ARGUMENTS[0]` and
  `` !`bash scripts/procedure.sh $ARGUMENTS[0] --parts phase,returns,rules` ``,
  each exactly once; no `$1` occurs anywhere in the file; and it holds
  `$ARGUMENTS[0]` exactly as many times as the file on `4986995` holds `$1`
  (8, Contract C-2), each in the span Contract C-2 lists. *Control:* the
  file on `4986995` fails the two placeholder lines and the no-`$1` clause.
- **AC-3** — Given either command file, when the guard reads it, then a
  `$` followed by a digit anywhere in the file gives exactly one line,
  `<path>: names an argument by position ($<n>), which the client counts from 0`,
  and a bare `$ARGUMENTS` not followed by `[` gives exactly one line,
  `<path>: passes every word the user typed where one story id is wanted`.
  The real tree gives neither. *Control:* a fixture whose `!` line is
  `` !`bash scripts/procedure.sh $ARGUMENTS` `` gives the second line only;
  one whose `Story:` line is `Story: $0` gives the first only.
- **AC-4** — Given `.claude/harness/procedure.md` and `scripts/procedure.sh`,
  when the suites run, then both are unchanged by this story: the
  procedure's own `$1`, which `procedure.sh` replaces with the id it was
  given, stays, and HARNESS-136's AC-1 to AC-3 hold with their needles
  unchanged.

## Contract

**Writes:** `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/story.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/refresh.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not. **If question 1's probe shows `$ARGUMENTS[0]` is not filled by the
desktop client, that is not RED's to amend: stop and return it to the
orchestrator, because AC-1 and AC-2 name the placeholder.**

**C-1. The placeholder is `$ARGUMENTS[0]`.** Not `$0` (the same thing in the
documented reading, but it is also the shell's own name inside a `!` line, so
an unfilled one would run `procedure.sh bash`), and not `$ARGUMENTS` (every
word typed). The six other commands under `.claude/commands/` use
`$ARGUMENTS` for free text ("Extra guidance from the user: $ARGUMENTS") and
are not touched: they want every word.

**C-2. The sites.** `advance-story.md` holds `$1` twice on `4986995` (line 8,
`Story: $1`; line 14, the `!` line). `complete-story.md` holds it eight
times: lines 8, 12, 20, 23, 24, 25, 55 and 157 (`Story:`, the `!` line,
three `procedure.sh ... --parts` spans, `story.sh section`, `plan.sh models`
and `plan.sh after`). Each becomes `$ARGUMENTS[0]` and nothing else on the
line changes. HARNESS-147 may have added a sentence to `complete-story.md`
by the time this story starts; it adds no `$1`, so the count stays 8.

**C-3. The suites that pin these lines, and what moves.** Listed by
`grep` on `4986995`; RED's handoff states it re-ran the grep on its tree.

| Suite | What it holds | What moves |
|---|---|---|
| `procedure.test.sh` | `H136_PROC_LINE`, `H136_CS_LINE`, `H136_CS_SPAN` (lines 2196 to 2198), the fixtures at 2214, 2220, 2710, 2828 and 2831, `Story: $1` in `write_advance`/`write_complete` (612, 627) | the three needles and the fixtures that stand for the real files |
| `reporting.test.sh` | line 61, `complete-story\|bash scripts/plan.sh after $1`; 579, 580 | the `complete-story` needle. Line 60's `advance-story` needles are met by `procedure.md`, which keeps `$1`: check, do not assume |
| `story.test.sh` | `GOOD_COMPLETE_BODY` and `write_complete` (444, 446), `ADV_INTRO`/`TABLE` (420, 429) | the `complete-story` side; the `advance-story` side reads `procedure.md` |
| `dispatch.test.sh` | fixtures at 668, 770, 1010, 2198, 2229, 2247, 2484 | 770 is `complete-story`'s bullet (`plan.sh models $1`); the others stand for `procedure.md` or a fixture header |
| `refresh.test.sh` | line 1357, a fixture `advance-story.md` | the fixture, so that it still stands for the shipped file |

A needle that changes keeps its strength: `$1` becomes `$ARGUMENTS[0]` in
it and nothing is shortened or unanchored. A fixture that stands for
`procedure.md` keeps `$1`.

**C-4. The guard for AC-3** lives in `.claude/tests/procedure.test.sh`,
beside HARNESS-136's command-file assertions. It reads exactly the two
files, never every file under `.claude/commands/`: a consuming project's own
commands are its own, and the six others here use `$ARGUMENTS` on purpose.
One line per file per reason at most; a compliant-by-construction fixture
and one regression per reason.

**C-5. Measurements this story may read out** (2026-12-08, main-session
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

**C-6. Oracle partition.** Every criterion is **mechanical**: pin the lines,
the counts and the two reasons exactly. Nothing here is calibrated.

## Deferred verifications

**DV-1. The defect put back, against the real file.** With `$ARGUMENTS[0]`
in `.claude/commands/advance-story.md`'s `!` line turned back into `$1`,
AC-1's assertion over the real tree **must** fail, and AC-3's guard **must**
print `.claude/commands/advance-story.md: names an argument by position ($1), which the client counts from 0`.
RED cannot run this: in RED the file still holds `$1`, so the assertion is
already red and the mutation would change nothing. It is also the probe
against a real line of the tree that a new rule over the tree owes.
**Owner: GATES.**

`` bash scripts/mutate.sh .claude/commands/advance-story.md 's/procedure\.sh \$ARGUMENTS\[0\]/procedure.sh $1/' -- bash scripts/selftest.sh procedure ``

Paste the failing assertions and `mutate.sh`'s restore line here.

**DV-2. What the client does with the new line.** This is the audit's
saving, and it can come out either way. On this story's branch, with the
new command files in the working tree, `/advance-story HARNESS-150` is
typed in the desktop client (the invocation that takes this story from
GATES to REVIEW is one). The message the session receives **must** show
`Story: HARNESS-150`, and shows one of:

- the procedure's text inline, first line `Act as the **lead-po**
  orchestrator` (the saving is delivered); or
- ``[run this first, exactly as written, and use its output: `bash scripts/procedure.sh HARNESS-150`]``
  (the id is now right, the call is not saved, and the audit's item 7 stays
  open with this as its evidence).

RED and GREEN cannot run this: a suite cannot type a slash command into a
client. **Owner: GATES.** Paste, as a fenced block, the first lines of the
message as the session received it, and the `promptShellHandOff` record or
its absence from the session's transcript
(`grep -o 'promptShellHandOff[^]]*' <session>.jsonl | tail -1`). For the
CLI, paste the same from one invocation there, or write `WAIVED` with the
reason if the user has no CLI session to give; the audit already lists the
CLI as unchecked.

Budget (`rules.md`, "Mutation work per story"): DV-1 only. DV-2 is an
observation, not a mutation. No test here is written against text that
already satisfies it.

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
- The audit named `$ARGUMENTS` as the likely placeholder. This story does
  not use it, for the reason in Context: it carries every word typed, and
  `procedure.sh` prints nothing when given a second word it does not know.
