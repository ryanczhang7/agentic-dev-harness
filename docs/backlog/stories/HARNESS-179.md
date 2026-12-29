---
id: HARNESS-179
title: phase.sh closes a story whose deferred section has no entry to split whatever the scratch path is, and three untested refusals of the closing checks are pinned
slug: phase-sh-closes-a-story-whose-deferred-s
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-179-phase-sh-closes-a-story-whose-deferred-s
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/hooks/lib.sh, .claude/tests/phase.test.sh, .claude/tests/boundaries.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION] # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

Two checks stand between a story and DONE: `bash scripts/phase.sh set <id>
DONE` (HARNESS-176 for `## Deferred verifications`, HARNESS-177 for a gate
left BLOCKED) and `scripts/check-boundaries.sh` on the pull request. Both
stories shipped with a diff review that found a refusal no suite pins, and
one that found a refusal given for the wrong reason. Each finding was declined
for its own story and left as a follow-up. This story takes the four:

| Finding | Where it was written | What it is |
|---|---|---|
| A | HARNESS-176 `## Diff review`, round 1, finding 1 | when the splitter of `## Deferred verifications` fails part-way, "could not be split" wins over the entries that did come out, and no test would notice if it stopped winning |
| B | the same review, finding 2 | a section with no entry to split is refused as "could not be split" when the scratch path cannot be made, although nothing is written there for it |
| C | the same review, finding 3 | a comment in `.claude/tests/sigpipe.test.sh` names a line number that moved |
| D | HARNESS-177 `## Diff review`, round 1, finding 1, and its `## Notes`, F-3 | block 3e of `check-boundaries.sh` refuses a record that says `blocked` and names no gate, and no suite pins that line |

B is the one change to production code, and the one part with a test that
fails first. A and D are tests written against code that already does the
right thing: they pass on arrival, so each is earned by one mutation
(`rules.md`, "Non-negotiables" and "Mutation work per story"), named in
`## Deferred verifications`. C is one word in a comment.

All four were measured again on 2026-12-28 against main at `1a8e86c`
(release 193), in two clones outside the repository; the numbers are in
`## Notes`, "Measured". The line numbers in both reviews have moved since;
the ones below are today's.

No gate is configured in this repository, so no required gate can fail on
this story. The suites that fail if its artifact breaks are `phase` (AC-1 to
AC-4) and `boundaries` (AC-5); CI runs every suite on the pull request.
No epic.

## Acceptance criteria

"The project" is a throwaway project made by the suites' own
`make_project_fixture`, which copies the real `scripts/` and
`.claude/hooks/` in. "The scratch path" is `.claude/state/check-boundaries`
in that project. "Closes" means: exit status 0, the first line of stdout is
`<id> -> DONE`, the story's frontmatter says `phase: DONE`, and no line of
either stream begins `warning: --force overrides the deferred`. "Refused
with <text>" means: exit status 1, stderr is exactly the three lines
`phase.sh` prints for that text and nothing else, no line of stdout is
`<id> -> DONE`, and the story file and `current-story.env` are byte for byte
what they were. The texts are in the Contract, C-5.

Clauses marked **[Q-1]** depend on the answer to the question in `## Notes`.

- **AC-1** — **[Q-1]** Given the scratch path is a plain file, and a story at
  REVIEW whose `## Deferred verifications` has no entry heading, one sentence
  that names an owner, and a pasted block, when `bash scripts/phase.sh set
  <id> DONE` runs, then the story closes.
  *Control:* the same story without the block, the plain file still in the
  way, is refused with the whole-section text ("has no result and no
  waiver"), not with "could not be split". This shows the section was
  judged and not skipped. Both halves fail today: each is answered "could not
  be split".
- **AC-2** — **[Q-1]** Given the scratch path is a plain file, and a story at
  REVIEW whose `## Deferred verifications` holds only an HTML comment that is
  never closed, when `bash scripts/phase.sh set <id> DONE` runs, then the
  story closes.
  *Control:* the same story in the project with nothing at the scratch path
  closes too. That half passes today; it is what says the plain file is the
  only difference.
- **AC-3** — Given the scratch path is a plain file, and a story at REVIEW
  whose `## Deferred verifications` has entries (HARNESS-176's first fixture:
  `DV-1` with its result, `DV-2` with neither), when `bash scripts/phase.sh
  set <id> DONE` runs, then it is still refused with the "could not be split"
  text. The assertion that holds this today, `HARNESS-176 AC-4, 10: a plain
  file where the entries are written`, is not edited and passes.
  *Control:* DV-1 in `## Deferred verifications`: with the `break` out of
  `deferred_check`, this assertion fails once AC-1's change is in.
- **AC-4** — Given nothing at the scratch path, and a story at REVIEW whose
  `## Deferred verifications` has `DV-1` with an owner and a pasted block and
  a second entry headed `**DV-` followed by 300 nines, with an owner and no
  block, when `bash scripts/phase.sh set <id> DONE` runs, then it is refused
  with the "could not be split" text. Stderr is compared whole, so the entry
  text and the 300-digit id are not in it.
  *Control:* the same story with the second entry headed `**DV-2` and
  carrying a block closes.
- **AC-5** — Given a story at REVIEW on its own branch whose `## Gate
  results` was written by `gates.sh` with one required gate BLOCKED, and
  whose committed file then has the record's `BLOCKED` line removed and
  nothing else changed, when `bash scripts/check-boundaries.sh main` runs,
  then exactly one line of its output is, whole,
  `FAIL  story T-1: the record says blocked but no BLOCKED line names a gate. Re-run 'bash scripts/gates.sh'.`
  and the exit status is 1.
  *Control:* the same story before the line is removed, with its one-line
  "pending CI" decision: that line is printed 0 times and the exit status is
  0.

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `.claude/hooks/lib.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

Not written: `scripts/phase.sh`, `scripts/check-boundaries.sh`. Every path
above classifies as `harness` (`bash scripts/classify.sh <path>`), so the
phase lock permits each in every phase; the split below is the role split,
which nothing enforces but the agents.

**C-1. Who writes what.**

| Phase | Agent | Files |
|---|---|---|
| RED | test-developer | `phase.test.sh` (AC-1, AC-2, AC-4), `boundaries.test.sh` (AC-5), `sigpipe.test.sh` (C-6), `floors.conf` and `floors.test.sh` (C-7) |
| GREEN | feature-developer | `lib.sh` (C-2), `VERSION` (C-8) |

**C-2. The one production change (GREEN). [Q-1]** In `dv_verdicts`,
`.claude/hooks/lib.sh` line 2070 today:

    mkdir -p "$dir" 2>/dev/null || { printf 'unsplit\n'; return 0; }

becomes

    mkdir -p "$dir" 2>/dev/null

- *What the number of lines means.* The edit stays on its line: `lib.sh` has
  as many lines after as before, so no address another suite holds can move.
  The function's header comment (line 2038, "the splitter could not run, or
  its awk failed") stays true and is not changed.
- *Why this is enough.* A failed `mkdir` is no longer a verdict by itself.
  The splitter's awk writes one scratch file per entry; with an entry to
  write and nowhere to put it, the redirect fails, awk exits non-zero, and
  the line after it already prints `unsplit`. With no entry there is no
  redirect and nothing fails, so the section is judged whole (AC-1) or gives
  no line (AC-2).
- *What changes in the output for AC-3's fixture.* Today: the one line
  `unsplit`. After: `unsplit`, then one `entry` line per id the awk printed
  before it died, each `unowned none other` because its file was never
  written. `deferred_check` in `scripts/phase.sh` (lines 173 to 176) stops at
  `unsplit` with `break`, so the user sees the same three lines. That `break`
  is what AC-3 rests on from GREEN on, and DV-1 shows it.
- *Callers.* `dv_verdicts` has two: `scripts/phase.sh` line 190 (stderr
  discarded) and `scripts/check-boundaries.sh` line 573. The second cannot
  reach this case: its own line 32 exits when the scratch directory cannot be
  made. The signature does not change. No suite names `unsplit` (`grep -n
  unsplit .claude/tests/*.sh` is empty).
- *awk.* The redirect's failure was measured with gawk (Git Bash). mawk, CI's
  awk on Linux, is expected to exit 2 on a file it cannot open and was not
  run here. AC-3's existing assertion is what says so on CI. If it fails
  there, the fix is not this deletion alone, and GREEN says so in the story
  before changing anything else: the criteria fix the outcome, not this line.

**C-3. Where each assertion goes, and why.**

- *AC-1, AC-2, AC-4: `.claude/tests/phase.test.sh`*, after the block that
  ends at line 954 (`rm -f "$H176_ENV" "$H176_SCRATCH"`) or in a describe of
  their own after HARNESS-176's, in HARNESS-176's fixture `$H176`, with its
  helpers: `h176_story`, `h176_set`, `h176_refused` (two assertions),
  `h176_moves` (one). Those helpers put `HARNESS-176 ` in front of the label;
  each new label carries `HARNESS-179 AC-<n>` after it, or RED writes thin
  helpers of its own. The suite that owns `phase.sh set DONE` is the place a
  reader of `deferred_check` looks.
- *AC-5: `.claude/tests/boundaries.test.sh`*, in the describe "a BLOCKED gate
  can reach REVIEW, but only with the decision written down" (line 865),
  after its last case (line 952). HARNESS-177's review put it in
  `phase.test.sh` only because that story's AC-5 forbade adding to
  `boundaries.test.sh`; the constraint was that story's. Decided afresh: the
  line is printed by `check-boundaries.sh`, every other line of block 3e is
  pinned in that describe, and `story_blocked` (lines 877 to 900), the
  fixture that makes a record with the real `gates.sh`, is there. The cost is
  that the suite takes about 15 minutes, which DV-2 pays once.
- *AC-3: no new assertion.* `phase.test.sh` lines 947 to 950 hold it. RED
  leaves those lines as they are.

**C-4. The fixtures.**

- *AC-1.* `rm -rf` the scratch path and make it an empty plain file, as line
  947 does. The section, with its heading:

      ## Deferred verifications

      The control ran against the encoder. Owner: GATES.

          1 failed, 27 passed

  The control's section is the same without the last line and the blank line
  above it. `h176_story` appends a `## Regressions` holding a block and the
  word WAIVED after every section, so a reading that ran past the section's
  end would find a result for the control.
- *AC-2.* The section is its heading, a blank line, and one line
  `<!-- a comment that is never closed`. The plain file is in the way for the
  criterion and removed for the control.
- *AC-4.* The scratch path is absent or a directory. The section is
  `$H176_DV1` (lines 749 to 755: `DV-1`, `Owner: GATES`, a four-space block)
  followed by one line: `**DV-<300 nines>. A name too long to be a file.**
  Owner: GATES.` The nines are generated (`printf '%0300d' 0 | tr 0 9`), not
  typed. *What 300 means:* the splitter writes each entry to
  `dv-<pid>.<id>`, and a file name longer than 255 bytes cannot be created
  on NTFS, ext4 or APFS; 300 digits pass that with any pid. Measured on
  Windows only; on Linux and macOS it is the same limit by documentation,
  and CI's two other jobs are the evidence.
  The control replaces that line with `**DV-2. A name short enough.** Owner:
  GATES.` and a four-space block under it.
- *AC-5.* A record `gates.sh` wrote, never one typed into the test (as
  HARNESS-177's C-6): `story_blocked REVIEW` with a body of one line that
  holds `types` and `pending CI`, then `run_boundaries` for the control.
  Then remove the record's `BLOCKED` line from
  `$FIX/docs/backlog/stories/T-1.md` (it begins with four spaces and
  `BLOCKED`; the body line begins `1.`, so a pattern anchored at the start
  of the line with leading whitespace removes one line; the test checks
  that it removed exactly one), `commit_all`, `run_boundaries`. What
  `gates.sh` wrote in the clone on 2026-12-28:

          result: blocked (1 required gate(s) could not run; 2 ran, 0 unconfigured, 0 known)
          BLOCKED      types (0s, exit 101, could not launch: could not execute process) -> .claude/state/gate-logs/types.log

  The story file is not in the gate hash, so the record still matches the
  tree after the line goes (`ok    gate record matches the working tree` was
  printed in the clone), and the only `FAIL` line of the run is AC-5's.
  REVIEW only: the arm is `unnamed:*`, with no phase in it, and the label of
  the `case` around it (`REVIEW:*|DONE:*`) is held by the DONE cases already
  in that describe.

**C-5. The expected texts, read out of the code as it stands. Do not
re-derive them.**

- "Could not be split": `$H176_WHAT_SPLIT` and `$H176_HOW_SPLIT`,
  `phase.test.sh` lines 711 and 712, which are `scripts/phase.sh` lines 174
  and 175.
- The whole-section text: `$H176_WHAT_WHOLE` and `$H176_HOW_WHOLE`, lines 707
  and 708, which are `scripts/phase.sh` lines 187 and 188.
- AC-5's line: `scripts/check-boundaries.sh` line 455, through `problem`,
  which prints `FAIL`, two spaces, and the text. `story_blocked` names its
  story `T-1`.
- *Needles.* AC-5 is a whole line counted, never a substring: `refused` in
  `boundaries.test.sh` matches a substring of a `FAIL` line, and `names a
  gate` is in two other texts. Count lines equal to the text (an awk `$0 ==`
  comparison, or `grep -cxF` with no fallback that prints;
  `check-grep-count.sh` reads the suite). Exit status is asserted beside the
  count, and the control gives it a twin that exits 0.

**C-6. The comment (finding C). No criterion, because nothing can fail on
it.** `.claude/tests/sigpipe.test.sh` line 1178 says `the 483 matcher above`;
the heading it points at is line 1130, `# --- check-boundaries.sh:429, the
gate-marker matcher ---`, and line 429 of `check-boundaries.sh` is that
matcher today. RED changes `483` to `429`, one word, in RED because the file
is a test. This story adds or removes no line of `check-boundaries.sh`, so
429 stays right. `sigpipe` executes 91 assertions before and after.

**C-7. Floors and pinned numbers.**

- `phase` 276 -> 284 if RED writes the eight assertions C-3 implies (AC-1:
  1 and 2; AC-2: 1 and 1; AC-4: 2 and 1). `boundaries` 803 -> 805 (AC-5: the
  control and the refusal, one `assert_eq` each over "exit status, count").
  The floor is the count RED measures executed, so RED writes its own
  numbers if it writes more or fewer assertions, in both files:
  `floors.conf` lines 42 and 57 with a paragraph at the end in the form of
  HARNESS-177's (line 2266), and `floors.test.sh` lines 144 and 159.
- Expected in RED: `phase: 281 passed, 3 failed` (AC-1's close, the first
  assertion of AC-1's control, AC-2's close), so `phase` sits three below
  its floor until GREEN. `boundaries: 805 passed, 0 failed`.
- No address moves: `scripts/phase.sh` and `scripts/check-boundaries.sh` are
  not written, and `lib.sh` keeps its line count (C-2). `sigpipe.test.sh`
  holds `check-boundaries.sh` at 272, 429, 432, 468, 503 and 705; no suite holds a
  line of `lib.sh` (`grep -rn 'lib\.sh:[0-9]' .claude/tests` finds only
  `_lib.sh:1` in `shipped-docs.test.sh`).

**C-8. VERSION.** `.claude/harness/VERSION` goes from `193 (2026-12-28)` to
`194 (<the date of GREEN>)`, in GREEN. `check-boundaries.sh` does not ask
for it on a story branch (block 3a-bis runs only when no story claims the
branch); every story that changed a harness script has bumped it (releases
188 to 193), and a vendored copy has no other date.

**C-9. Oracle partition.** Every criterion is mechanical or settled: exact
exit statuses, whole lines, texts read out of the code (C-5). Nothing is
oracle-free, and no metric is invented.

**C-10. What passes on arrival, and what RED says about it.** AC-4's three
assertions, AC-2's control, AC-5's two and the second assertion of AC-1's
control (nothing changed) pass the first time they run. (Amended in RED,
2026-12-28: that last one was left out; a refusal with the wrong text also
changes nothing, so it is green before C-2.) AC-2's
control is the twin of a close that is red in RED. AC-4's refusal and AC-5's
refusal are tests of code that exists and are earned by DV-1 and DV-2. RED
flags each in the handoff as passing on arrival, names the entry that earns
it, and declines to claim the mutation as done. RED may run either mutation
through `scripts/mutate.sh` to check its own needle; the record is GATES'.

**C-11. What RED and GREEN run.** RED: `bash scripts/attest.sh -- bash
scripts/selftest.sh phase`, the same for `boundaries` and `floors`, and `bash
scripts/attest.sh -- bash scripts/gates.sh --fast`. GREEN: `phase` to 284
passed, then what `bash scripts/selftest-needed.sh --suites` names for the
diff (`lib.sh` is sourced by most suites, so expect `all`, and CI runs every
suite whatever is selected), and the full `bash scripts/gates.sh`.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 and DV-2 are the one
mutation each that the law owes a test written against code that already
exists (AC-4's refusal, AC-5's refusal). DV-3 is the one "defect put back"
for the central claim, AC-1. No rule over the tree is added or changed, so
no probe against a real line of the tree is owed and `## Gate probes` is
omitted. This paragraph is above the first entry on purpose. The section
holds no fence and no line indented by four spaces until a result is pasted,
and each result goes inside its own entry, below its own heading: block 3h
judges each entry by itself on the pull request, and `phase.sh set
HARNESS-179 DONE` reads them again at the close.

**DV-1. The `break` earns AC-4, and AC-3 rests on it.** With the `break`
taken out of the `unsplit` arm of `deferred_check`, AC-4's refusal **must**
fail: the story is then refused for the 300-digit entry by name, which is
the wrong text. On the tree GREEN leaves, the older assertion `HARNESS-176
AC-4, 10: a plain file where the entries are written` **must** fail in the
same run, because after C-2 its fixture gives `unsplit` and an entry. RED
can run the first half and cannot run the second: before GREEN that
fixture gives `unsplit` alone and the `break` is never reached (measured:
see `## Notes`). **Owner: GATES.**
`bash scripts/mutate.sh scripts/phase.sh 's/^        break ;;$/        ;;/' -- bash scripts/selftest.sh phase`
`mutate.sh` exits 3 and runs nothing when an expression changes nothing.
The suite takes about three and a half minutes here. Expected: 2 failed,
both named above, and no other. Paste the failing assertions and the
restore line directly below this paragraph.

**Result (GATES, 2026-12-28), as predicted: 2 failed, the two named, no other.** Restored.

    === mutate: scripts/phase.sh (1 line(s) changed by the expression above) ===
    176 -         break ;;
    176 +         ;;
    FAIL HARNESS-176 AC-4, 10: a plain file where the entries are written: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    expected: exit 1, 0 line(s) say D-12 -> DONE
    error: D-12 cannot be set to DONE: ## Deferred verifications could not be split into its entries, so none was judged. Nothing was changed.
    actual:   exit 1, 0 line(s) say D-12 -> DONE
    error: D-12 cannot be set to DONE: ## Deferred verifications has no result and no waiver for DV-1. Nothing was changed.
    FAIL HARNESS-176 HARNESS-179 AC-4: an entry whose name is too long to be a file: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    expected: exit 1, 0 line(s) say D-15 -> DONE
    error: D-15 cannot be set to DONE: ## Deferred verifications could not be split into its entries, so none was judged. Nothing was changed.
    actual:   exit 1, 0 line(s) say D-15 -> DONE
    error: D-15 cannot be set to DONE: ## Deferred verifications has no result and no waiver for DV-<300 nines>. Nothing was changed.
    phase: 282 passed, 2 failed
    FAIL phase  did 282 units of work, below the floor of 284 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_phase.sh.20261229T012627Z.1909.bak) ===
    176:         break ;;

**DV-2. The arm earns AC-5.** With the `unnamed:*)` arm of block 3e made
unreachable, AC-5's refusal **must** fail: the line is printed 0 times and
`check-boundaries.sh` exits 0, so CI would merge a record that says blocked
and names no gate. RED could run this; it is owned here because GATES is
the step of the procedure that runs the entries, and so that the run is one
the test's author did not make. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/^              unnamed:\*)$/              unnamedX:*)/' -- bash scripts/selftest.sh boundaries`
The suite takes about fifteen minutes here and no narrower command holds
the assertion. Expected: 1 failed, AC-5's refusal; its control stays green.
Paste the failing assertion and the restore line directly below this
paragraph.

**Result (GATES, 2026-12-28), as predicted: 1 failed, AC-5's refusal; its control stayed green.**
Run in a clone of `8e1a652` outside the worktree, beside DV-1 and DV-3; restored there.

    === mutate: scripts/check-boundaries.sh (1 line(s) changed by s/^              unnamed:\*)$/              unnamedX:*)/) ===
    454 -               unnamed:*)
    454 +               unnamedX:*)
    FAIL HARNESS-179 AC-5: with its one BLOCKED line gone the record is refused, once, in those words
    expected: 1 line removed, exit 1, 1
    actual:   1 line removed, exit 0, 0
    boundaries: 804 passed, 1 failed
    FAIL boundaries  did 804 units of work, below the floor of 805 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /c/Users/ryanc/AppData/Local/Temp/claude/s/034681211236/scratchpad/h179-dv2/.claude/state/mutations/scripts_check-boundaries.sh.20261229T012627Z.1979.bak) ===
    454:               unnamed:*)

**DV-3. The defect put back.** With the fallback C-2 removes back on its
line in `dv_verdicts`, AC-1's close, the first assertion of AC-1's control
and AC-2's close **must** fail, each answered "could not be split" again.
RED cannot run this as a mutation: in RED that is what the function does,
so there is nothing to put back. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/lib.sh '<expression>' -- bash scripts/selftest.sh phase`
GATES writes the expression against the line GREEN left: one that appends
`|| { printf 'unsplit\n'; return 0; }` to the `mkdir -p "$dir"` line of
`dv_verdicts` and changes nothing else. Expected: 3 failed, those three.
Paste the failing assertions and the restore line directly below this
paragraph.


**Result (GATES, 2026-12-28), as predicted: 3 failed, those three.** The expression:
`"s#^  mkdir -p \"[\$]dir\" 2>/dev/null\$#& || { printf 'unsplit\\\\n'; return 0; }#"` (shell-quoted). Restored.

    === mutate: .claude/hooks/lib.sh (1 line(s) changed by the expression above) ===
    2070 -   mkdir -p "$dir" 2>/dev/null
    2070 +   mkdir -p "$dir" 2>/dev/null || { printf 'unsplit\n'; return 0; }
    FAIL HARNESS-176 HARNESS-179 AC-1: a plain file at the scratch path, no entry heading, an owner and a block: it moves
    expected: exit 0, first line [D-13 -> DONE], phase: DONE, 0 override line(s)
    actual:   exit 1, first line [], phase: REVIEW, 0 override line(s)
    FAIL HARNESS-176 HARNESS-179 AC-1 control: the same section without the block: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    expected: exit 1, 0 line(s) say D-13 -> DONE
    error: D-13 cannot be set to DONE: ## Deferred verifications has no result and no waiver. Nothing was changed.
    actual:   exit 1, 0 line(s) say D-13 -> DONE
    error: D-13 cannot be set to DONE: ## Deferred verifications could not be split into its entries, so none was judged. Nothing was changed.
    FAIL HARNESS-176 HARNESS-179 AC-2: a plain file at the scratch path, and only a comment that is never closed: it moves
    expected: exit 0, first line [D-14 -> DONE], phase: DONE, 0 override line(s)
    actual:   exit 1, first line [], phase: REVIEW, 0 override line(s)
    phase: 281 passed, 3 failed
    FAIL phase  did 281 units of work, below the floor of 284 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_hooks_lib.sh.20261229T013022Z.35640.bak) ===
    2070:   mkdir -p "$dir" 2>/dev/null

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

Planned by `bash scripts/plan.sh write HARNESS-179` from `.claude/harness/models.conf`.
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
- DIFF-REVIEW (2026-12-28), round 1: `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override. Verdict: Ship.
## Out of scope

- **`scripts/phase.sh` and `scripts/check-boundaries.sh`.** Neither is
  written. The `break` and the `unnamed:*)` arm are right as they stand; this
  story pins them.
- **Not making the scratch directory at all for a section with no entry.**
  C-2 stops a failed `mkdir` from being a verdict; the directory is still
  made when it can be. Whether it should not be made is Q-1's other answer.
- **Block 3h's own line for a section that could not be split**
  (`check-boundaries.sh` line 577, `could not split ## Deferred
  verifications into its entries`). No suite pins it either; it is not one
  of the four findings. Follow-up F-1.
- **The same refusals at other phases, with `--force`, or for a `chore` or a
  `spike`.** HARNESS-176 and HARNESS-177 hold those; nothing here changes
  them.
- **The refusal of AC-5 at DONE.** The arm has no phase in it (C-4).
- **Earning the assertions of HARNESS-176 and HARNESS-177 that passed on
  arrival.** That is `/audit-mutations`' work, not a story's.
- **mawk on this machine.** Not installed; CI's Linux job is the evidence
  (C-2).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All of it is at the suites' own level: the real scripts, run in a throwaway
project. Ten assertions, none existing changed or removed.

| AC | Suite | Fixture | Assertions |
|---|---|---|---|
| AC-1 | `phase` | D-13, plain file at the scratch path, no entry heading, owner and block | closes: 1 (red) |
| AC-1 control | `phase` | D-13 without the block | refused with the whole-section text: 1 (red); nothing changed: 1 |
| AC-2 | `phase` | D-14, plain file, only a comment never closed | closes: 1 (red) |
| AC-2 control | `phase` | D-14, nothing at the scratch path | closes: 1 |
| AC-3 | `phase` | D-12, HARNESS-176's | none added; the older assertion is not edited |
| AC-4 | `phase` | D-15, DV-1 good, second id of 300 nines | refused with the "could not be split" text: 1; nothing changed: 1 |
| AC-4 control | `phase` | D-15, second entry DV-2 with a block | closes: 1 |
| AC-5 control | `boundaries` | T-1, the record as `gates.sh` wrote it | exit 0, line printed 0 times: 1 |
| AC-5 | `boundaries` | T-1, its one BLOCKED line removed | 1 line removed, exit 1, line printed once: 1 |

## Handoff: RED -> GREEN

**What GREEN must do.** C-2, one edit on one line, `.claude/hooks/lib.sh` 2070,
in `dv_verdicts`: `mkdir -p "$dir" 2>/dev/null` with its `|| { ... }` gone and
the file's line count unchanged. Then C-8's VERSION. Nothing else; the tests
are frozen.

**Command:** `bash scripts/selftest.sh phase` (and `boundaries`, already green).

**The failure**, from `.claude/state/attest-logs/20261229T004213Z.1784.log`:

```
    FAIL HARNESS-176 HARNESS-179 AC-1: a plain file at the scratch path, no entry heading, an owner and a block: it moves
         expected: exit 0, first line [D-13 -> DONE], phase: DONE, 0 override line(s)
         actual:   exit 1, first line [], phase: REVIEW, 0 override line(s)
    FAIL HARNESS-176 HARNESS-179 AC-1 control: the same section without the block: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
         expected: exit 1, 0 line(s) say D-13 -> DONE
         error: D-13 cannot be set to DONE: ## Deferred verifications has no result and no waiver. Nothing was changed.
         Paste the result as a block in that section, or write WAIVED with the reason. A block is a line that begins with three backticks or three tildes, or a line indented by exactly four spaces. A story that deferred nothing leaves the section empty. The story file is read as it is on disk, so nothing has to be committed first.
         If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set D-13 DONE --force
         actual:   exit 1, 0 line(s) say D-13 -> DONE
         error: D-13 cannot be set to DONE: ## Deferred verifications could not be split into its entries, so none was judged. Nothing was changed.
         The entries are written to .claude/state/check-boundaries while they are judged: check that it is a directory and can be written to. The story file is read as it is on disk, so nothing has to be committed first.
         If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set D-13 DONE --force
    FAIL HARNESS-176 HARNESS-179 AC-2: a plain file at the scratch path, and only a comment that is never closed: it moves
         expected: exit 0, first line [D-14 -> DONE], phase: DONE, 0 override line(s)
         actual:   exit 1, first line [], phase: REVIEW, 0 override line(s)
phase: 281 passed, 3 failed
FAIL phase  did 281 units of work, below the floor of 284 in .claude/tests/floors.conf
```

It is the right failure: each story is told "could not be split" when it has no
entry to split. The labels begin `HARNESS-176 HARNESS-179` because HARNESS-176's
helpers put their own number first (C-3).

**Runs in RED**, Windows, Git Bash, local; all on tree `e3a97dad7b99`, each
`fresh` by `attest.sh check`. Logs are under `.claude/state/attest-logs/`.

| Command | Result | `last:` | Time | Log |
|---|---|---|---|---|
| `selftest.sh phase` | 281 passed, 3 failed | `1 of 1 harness suite(s) FAILED.` | 229s | `20261229T004213Z.1784.log` |
| `selftest.sh boundaries` | 805 passed, 0 failed | `1 harness suite(s) passed.` | 862s | `20261229T004622Z.538.log` |
| `selftest.sh floors` | 9 passed, 0 failed | `1 harness suite(s) passed.` | 4s | `20261229T010046Z.73483.log` |
| `selftest.sh sigpipe` | 91 passed, 0 failed | `1 harness suite(s) passed.` | 127s | `20261229T010051Z.73859.log` |
| `gates.sh --fast` | 0 ran, 5 unconfigured | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | 1s | `20261229T010258Z.82748.log` |

The `--fast` pass says nothing about these tests: this repository configures no
gate, so none ran.

**C-2 holds.** In a scratch clone with these tests and C-2's edit: `phase: 284
passed, 0 failed`, AC-3's older assertion among them. gawk only; mawk is still
CI's to say (C-2).

**C-2's caller list was checked against the tree** (`grep -rn dv_verdicts scripts
.claude --include=*.sh`): two calls, `scripts/phase.sh` 190 and
`scripts/check-boundaries.sh` 573, and line 32 of the second does exit first. No
suite names `unsplit`.

**Files touched:** `.claude/tests/phase.test.sh` (AC-1, AC-2, AC-4),
`.claude/tests/boundaries.test.sh` (AC-5), `.claude/tests/sigpipe.test.sh` (C-6),
`.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` (C-7), this story.

**What the tests pin:** command lines, exit statuses, whole texts and the
story's phase. They do not pin what `dv_verdicts` prints for these sections,
nor whether the scratch directory is made.

**Passed on arrival: seven.** RED ran none of DV-1, DV-2 and DV-3 and claims
none of them: they are GATES'.

| Assertion | Expected, and measured in RED | Earned by |
|---|---|---|
| AC-4, refused with the "could not be split" text | exit 1, stderr whole | DV-1 |
| AC-4, nothing changed | nothing | no entry: stays green under DV-1 |
| AC-4 control, closes | exit 0, `phase: DONE` | no entry: AC-4's twin, says only the second entry differs |
| AC-5, refused | 1 line removed, exit 1, 1 | DV-2 |
| AC-5 control | exit 0, 0 | no entry: AC-5's twin, stays green under DV-2 |
| AC-2 control, closes | exit 0, `phase: DONE` | no entry: twin of AC-2's close, which is red now |
| AC-1 control, nothing changed | nothing | no entry: its text half is red now (DV-3 after GREEN) |

**Differs from the contract:** C-10 counted six on arrival and left out the last
row; amended there. Everything else measured as written.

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


Reviewer: `lead-po` on the DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override was stated in the dispatch. Diff read: `git diff 1a8e86c...HEAD` at `8e1a652`. No file in the worktree was changed, and no gates or selftest run was started there.

What this change does: `dv_verdicts` (`.claude/hooks/lib.sh:2070`) no longer answers `unsplit` just because the scratch folder `.claude/state/check-boundaries` could not be made. A story whose `## Deferred verifications` has no entry to write there now closes, or is judged as a whole section, even with a plain file at that path. A story that has entries is still refused, because the awk that writes each entry to a file dies on the first one it cannot write. The rest is ten new assertions, their floors, a one-word comment fix and VERSION 194.

**No findings.** Nothing to fix first.

What I checked, with the cases I ran. All ran in my own clone at `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h179-review`, never in the worktree and never in `h179-dv2`.

**The instrument.** `drv/mini.sh` in that folder is HARNESS-176's fixture and helpers (`phase.test.sh` 668-766), the frozen block 947-995 (the old AC-3 assertion plus all eight new `phase` assertions), then cases of my own run through the real `phase.sh set <id> DONE`. It ran four times:

| Where | awk | uid | The 11 frozen assertions |
|---|---|---|---|
| Windows, Git Bash | gawk 5.4.1 | user | 11 passed, 0 failed |
| WSL Ubuntu 24.04, fixture on ext4 `/tmp` | gawk 5.2.1 | 1000 | 11 passed, 0 failed |
| the same | **mawk 1.3.4 20240123** | 1000 | 11 passed, 0 failed |
| the same | **mawk 1.3.4** | **0 (root)** | 11 passed, 0 failed |

This answers what the contract (C-2) left to CI:
- mawk exits 2 on a file it cannot open, so the old AC-3 assertion holds under mawk.
- The 300-digit id is refused on ext4 with the "could not be split" text.
- Neither the plain-file fixture nor the 300-digit fixture depends on not being root.

**Can a section with entries now get past the close when the scratch path is unusable? No, in every case I could build.** The fixture for these is DV-1 and DV-2 both carrying a pasted result, so the story closes when the folder is usable (case X6: exit 0, `X-28 -> DONE`).

| Case | Result | Where measured |
|---|---|---|
| X1: plain file at the path | exit 1, "could not be split", 3 stderr lines, phase stays REVIEW | all four runs |
| X3a: dangling symlink at the path | exit 1, "could not be split" | Linux, gawk and mawk, uid 1000 and 0 |
| X4a: directory with mode 555 | exit 1, "could not be split" | Linux, uid 1000, gawk and mawk |
| X5: plain file, `--force` | exit 0, the override warning on stdout, phase DONE | all four runs |
| X3b / X4b: dangling symlink or 555 directory, section with no entry heading and a block | closes, as AC-1 intends | Linux |

- **Symlink and read-only cases on Windows are not real.** `ln -s` made no link and `chmod 555` does not stop a write there, so those cases closed against a usable folder. As root on Linux, X4a also closes because root can write to a 555 directory. That case is unchanged by this diff: `mkdir -p` succeeds on an existing directory.
- **The plain file is not disturbed.** After three runs the scratch path was still a plain file, so AC-1's control and AC-2 really do run with it in the way. DV-3's pasted result says the same.
- **Why the diff opens no new route.** `mkdir -p` fails only when the path is not a directory, and then every open under it fails too. Every entry heading produces at least one write (`head[k]` is set only where `**DV-<digit>` matched, and the same line yields an id).
- **Stale `dv-<pid>.*` files** need the directory to exist, which is the case the diff does not touch. A stale `dv-stale.DV-2` left in a usable directory changed nothing (X6).

**What the per-entry readers do on a missing file.** Calling `dv_verdicts` directly with a plain file in the way, on both gawk (Windows) and mawk (Linux), prints:

    unsplit
    entry	DV-1	unowned	none	other

- The four `< "$dvf.$id"` redirects fail, the reader never runs, and the entry reads as unowned with no result.
- A missing or cut-short file can only remove evidence, never add it. So even an awk that did not die would leave the story refused, with the per-entry text.
- The id is printed before the awk dies in both awks, and `unsplit` comes first. `deferred_check` stops at it (`break`, `scripts/phase.sh:176`), which DV-1 earns.

**awk on failed writes, measured in WSL.**
- A failed redirect (`print > "/nonexistent-dir/f"`): mawk exit 2, gawk exit 2, each after printing the earlier id.
- A write to `/dev/full`: mawk exit 2, gawk exit 2. A full disk therefore ends in `unsplit`, not in a silent short file.

**Stderr a user would now see: none.**
- `deferred_check` discards `dv_verdicts`' stderr (`scripts/phase.sh:190`). Every refusal above had exactly the three expected stderr lines, and every close had none.
- Called directly, the function does emit the awk error and four bash "No such file" lines (`lib.sh` 2121-2124).
- The other caller, `check-boundaries.sh:573`, does not discard stderr but cannot reach the case: its line 32 exits when the folder cannot be made, and both scripts export `CLAUDE_PROJECT_DIR="$ROOT"` before sourcing `lib.sh`, so the two paths are the same.

**The fence case does answer differently, and that is still a refusal.** Case X2 is a plain file in the way, an unclosed fence, and two entries.
- Before (lib.sh at `1a8e86c`): `unsplit`.
- After: `fence`, and `phase.sh` exits 1 with the fence text on all four runs.
- The awk prints `FENCE` and exits before any write, so the unusable folder is never touched.
- No assertion holds this text. I do not raise it as a missing test: the only way back to the old answer is the early return on line 2070, and AC-1 and AC-2 go red on that (DV-3).
- Likewise, a section whose only `**DV-` line is inside a closed fence, with a plain file in the way, went from `unsplit` to `whole owned block`. That is the same judgement it gets with a usable folder.

**Do the tests assert what their labels claim? Yes.**
- **Counts.** `phase`: 1+2 (AC-1), 1+1 (AC-2), 2+1 (AC-4) = 8, matching 276 -> 284. `boundaries`: 2, matching 803 -> 805. Both floor files agree.
- **Whole-text comparisons.** `h176_refused` compares stderr whole, so the 300-digit id cannot be in it. `h176_moves` checks the exit status, the first stdout line, the frontmatter phase and zero override lines.
- **AC-4's precondition.** It runs with the scratch path as a directory, left by AC-2's control, as the criterion says.
- **AC-5 (read only, not run; DV-2 owns the run).** The line is counted whole with awk `$0 ==`, beside the exit status. `$rc` and `$out` are the names `run_boundaries` sets. The removal count is asserted to be 1. The control is a twin that exits 0.
- **Line addresses.** `lib.sh` is 2173 lines before and after, so no address moves. `sigpipe.test.sh:1178` now says 429, and `check-boundaries.sh:429` is the gate-marker matcher.
- **Mentions of `unsplit`.** Outside `lib.sh`, only the two callers name it, plus two older stories that use the word for something else. No suite and no shipped doc describes the old behaviour.

Not checked: macOS (BSD awk, APFS) for the old AC-3 assertion and the 300-digit name, which is CI's macOS job to say; and the `boundaries` suite with AC-5 in it, which DV-2 is running.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-29T01:25:39Z
    commit: ac389de (working tree had uncommitted changes)
    tree:   4ea2c1fb6046d4cb92fd2cc417acf3be1be4de4f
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

**PLANNED (2026-12-28), by `lead-po` on the PLANNED row: planned `fable`,
resolved Fable 5.2 (`claude-fable-5-2`); no override was stated in the
dispatch.** Planned against main at `1a8e86c` (release 193).

**Q-1, open, for the user.** Finding B's title is "the scratch directory is
made for sections that have nothing to split"; its Fix is to stop a failed
`mkdir` from being a verdict. Those lead to different code.

- (i), recommended, and what the clauses marked **[Q-1]** are written for:
  the directory is still made when it can be, and a story with nothing to
  split closes whether or not it could be. One clause deleted on one line
  (C-2).
- (ii): the directory is not made at all unless an entry is written. That
  needs `dv_verdicts` to know there is an entry heading before `mkdir`, so
  either a second pass over the section or the `mkdir` moved into the awk.
  It adds one criterion (after closing a story whose section has no entry,
  in a project with nothing at the scratch path, the path does not exist),
  changes C-2, and `lib.sh` no longer keeps its line count, so C-7's last
  point has to be checked again. AC-1 to AC-5 stand under either answer.

Nothing a user sees differs between the two except an empty directory under
the gitignored `.claude/state/`. The story can start under (i) and no
criterion changes if the answer is (i).

**PO decisions.**

- **PO-1. One story.** Four findings, one cycle: one production line, ten
  assertions in two suites, one word in a comment. Finding 2 was written to
  be taken "only together with 1", because after it AC-3 rests on the
  `break` that finding 1 pins.
- **PO-2. Type `fix`.** AC-1 and AC-2 reproduce a wrong refusal and fail
  first; a `fix` takes the ordinary path with a handoff. Not `chore`: there
  is a behaviour change, and SCAFFOLD is not needed.
- **PO-3. Finding B is in.** It has an outcome a test can demand first: the
  same command, the same story, closed where today it is refused (measured
  below).
- **PO-4. Finding C is in, as C-6, with no criterion.** One word in a test
  file's comment, in a file RED may write; a criterion for it would be an
  assertion over a comment.
- **PO-5. AC-5 goes in `boundaries.test.sh`** (C-3 has the reasons).
- **PO-6. Who earns what passes on arrival.** The precedent followed for
  the form is HARNESS-177: entries in `## Deferred verifications` owned by
  GATES, the command in the entry, the result pasted inside the entry; it
  passed block 3h on its pull request and the check at DONE. HARNESS-062, a
  `chore` of eleven assertions against code that existed, had RED run one
  mutant per criterion into `## Regressions` under "Not a return to RED".
  That worked, and is not followed for the place: `## Regressions` is now
  judged entry by entry with an adjudication record per `R-<n>` (block 3k),
  which a story that never returned does not have, and the procedure's
  GREEN -> GATES step 2 is what runs entries. DV-1 also has a half that
  cannot run before GREEN.
- **PO-7. `check-boundaries.sh` on this story's pull request.** Every path
  written is `harness`, so block 3a counts 0 source and 0 test and passes
  (the same line is in the clone's output below). `fix` needs `## Handoff`
  filled (3f). `## Regressions` and `## Gate probes` stay empty unless the
  story returns to RED, so 3g asks nothing. 3h asks an owner of each entry
  now and a result by REVIEW.

**Measured (2026-12-28, Windows, Git Bash, gawk), and how.** Two clones of
`1a8e86c` under the session's scratch directory, `h179-plan/a` and
`h179-plan/b`; nothing was run, set or committed in the repository. The
prototypes are not the tests: RED writes its own from the Contract.

- *`phase`, prototype.* The whole of `phase.test.sh` with nine prototype
  assertions appended, in HARNESS-176's fixture with its helpers (AC-1: 1
  and 2, AC-2: 1, AC-3's fixture again: 2, AC-4: 2 and 1; AC-2's control
  was not prototyped).
  - Unchanged code: 282 passed, 3 failed. The three: AC-1's close (exit 1),
    AC-2's close (exit 1), the first assertion of AC-1's control ("could not
    be split" where "has no result and no waiver" was expected).
  - Unchanged code, the `break` out (DV-1's expression, through
    `mutate.sh`): 281 passed, 4 failed. The fourth is AC-4's refusal, told
    `has no result and no waiver for DV-999...`. None of the 276 older
    assertions failed, which is finding A.
  - C-2's edit made in the clone: 285 passed, 0 failed, the 276 older ones
    among them.
  - C-2's edit and the `break` out: 282 passed, 3 failed: `HARNESS-176
    AC-4, 10: a plain file where the entries are written`, AC-4's refusal,
    and the prototype's copy of AC-3's fixture. DV-1 expects the first two
    of the real suite.
  - `mutate.sh --check` clean after each.
- *`boundaries`, an extract.* Lines 1 to 75 of `boundaries.test.sh` (the
  fixture and helpers), `story_blocked` (877 to 900) and AC-5's two
  assertions; not the suite, which was not run.
  - Unchanged code: 2 passed. The second run's only `FAIL` line was AC-5's,
    with `ok    source changes accompanied by test changes (0 source, 0
    test)` and `ok    gate record matches the working tree` beside it.
  - DV-2's expression through `mutate.sh`: 1 passed, 1 failed, `expected:
    exit 1, 1`, `actual: exit 0, 0`; restored. Under that mutant the pull
    request passes.
- *Not measured.* mawk. The full `boundaries` suite with AC-5 in it. Linux
  and macOS for the 300-digit name.

**Follow-ups, proposals only.**

- **F-1.** Block 3h's line for a section that could not be split
  (`check-boundaries.sh` line 577) is pinned by no suite: `grep -n 'could
  not split' .claude/tests/*.sh` is empty. AC-4's fixture reaches it on a
  pull request. One fixture and one whole-line assertion in
  `boundaries.test.sh`, earned by one mutation.

**Q-1 settled by the orchestrator (2026-12-28): (i), as recommended.** The criteria
stand under either answer and the only visible difference is an empty directory under
the gitignored `.claude/state/`, so it was not put to the user as a question; they
were told of it and may overrule it before the story leaves PLANNED.
The user started the story on 2026-12-28 with `/complete-story` after being told,
and did not ask for (ii). (i) stands.

- RED checked by the orchestrator (2026-12-28): the diff was read; `attest.sh check` said `fresh`
  for all five runs, on tree `e3a97dad7b99`; none was run again. The three failures in the
  `phase` log are the three C-7 names, each answered "could not be split".
- GREEN (2026-12-28), `feature-developer`, Opus 5.6 (`claude-opus-5-6`): C-2's one deletion on
  `lib.sh` 2070 (still 2173 lines) and VERSION 194. No `set -e` in the way: `phase.sh` 22 and
  `check-boundaries.sh` 19 set only `-uo pipefail`, `lib.sh` sets nothing, so the bare failing
  `mkdir` does not end the function. On tree `552e5f2d8762`: `phase` 284, `lib` 356, `sigpipe` 91,
  `floors` 9, `boundaries` 805, all 0 failed; `gates.sh` exit 0 with 0 gates run (none configured).
  mawk is still CI's to say.
- GATES (2026-12-28): GREEN's full gate run stands, tree `4ea2c1fb6046`; not run again.
- Self-test left to CI at GATES → REVIEW (2026-12-28): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- selftest-windows (2026-12-28): success on 5ceb6b9, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52427094961, 27m20s, `38 harness suite(s) passed.`
- CI's other two jobs (2026-12-28), same head: `boundaries` 6s, `gates` 3m50s with `38 harness suite(s) passed.` on Linux, `phase` 284 and `boundaries` 805 among them.
