---
id: HARNESS-180
title: check-boundaries.sh names the Notes section in its two refusals for a BLOCKED gate, complete-story.md says what is quoted at DONE, and the refusal for a section that could not be split is pinned
slug: check-boundaries-sh-names-the-notes-sect
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-180-check-boundaries-sh-names-the-notes-sect
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/check-boundaries.sh, .claude/commands/complete-story.md, .claude/tests/boundaries.test.sh, .claude/tests/phase.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION] # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: like HARNESS-177, 178 and 179, this is harness maintenance. It closes
three follow-ups those stories proposed and left out of their own scope. Each
was read at its source for this plan, on `main` at `456513c`, release 194.

- **HARNESS-178 F-2.** `scripts/check-boundaries.sh`, block 3e, lines 459 and
  463: the two refusals for a required gate that `gates.sh` recorded as
  BLOCKED. Each tells the reader to write a line "in the story" and names no
  section. `gates.sh` (lines 1453 to 1462, since HARNESS-178), `phase.sh` (line
  218, since HARNESS-177) and `procedure.md` (lines 311 and 323) all say
  `## Notes`, and say why: `gates.sh` rewrites `## Gate results` on every full
  run, so a line put there is lost. The two messages are not wrong (the
  reading, `blocked_gate_verdicts`, takes the line from any section); they say
  less than everything else that sends a reader down this path.
- **HARNESS-178 F-1.** `.claude/commands/complete-story.md`, lines 145 and 146:
  "a PO decision recorded in the story, REVIEW with the gate *pending CI*, DONE
  only once the PR's CI log for it is quoted". What is read for at DONE is one
  line carrying the gate id and the CI run's URL, in `## Notes`. "Log" is the
  word HARNESS-178 took out of `gates.sh`.
- **HARNESS-179 F-1.** `scripts/check-boundaries.sh`, block 3h, line 577:
  `unsplit) problem "story $sid: could not split ## Deferred verifications into
  its entries"`. No suite pins that line (`grep -n 'could not split'
  .claude/tests/*.sh` is empty). `phase.test.sh` pins the sentence `phase.sh`
  prints for the same verdict, which is different text in a different script.

**How `unsplit` is still reached from `check-boundaries.sh`.** Worked out from
`dv_verdicts` (`.claude/hooks/lib.sh`, lines 2046 to 2136) and measured; the
detail is Contract C-4. There are three places the function prints it. Two are
the `awk` calls that read the section and its shape (lines 2050 and 2066),
which fail only if `awk` itself cannot run or the story file cannot be read,
and block 1 has read the file long before. The third (line 2115) is the
splitter: it writes each entry to `.claude/state/check-boundaries/dv-<pid>.<id>`
and prints `unsplit` when that `awk` exits non-zero. Since release 194 a
scratch folder that cannot be made is no longer a verdict by itself, and
`check-boundaries.sh` never gets that far with one anyway: its own line 32
exits when the folder cannot be made. So on a pull request the line is reached
by an entry that cannot be written into a folder that exists. The portable
case is an entry id too long to be a file name: `**DV-` and 300 digits. That
is HARNESS-179's AC-4 fixture, and this plan ran it through
`check-boundaries.sh`: the line is printed once and the run exits 1.

**The required gate that would fail if this broke.** `unit`, which runs the
harness's own suites: `boundaries` holds AC-1 to AC-3 and `phase` holds AC-4.
Nothing here rests on an optional gate, so `required_gates` stays empty.

## Acceptance criteria

Terms. **The run** is `bash scripts/check-boundaries.sh main` in the
`boundaries` suite's fixture project, on the story branch `story/T-1-fixture`,
with stdout and stderr read together and the exit status read beside them (the
suite's `run_boundaries`). **A FAIL line** is a line of that output that begins
`FAIL` and two spaces. **Whole** means the line equals the text from its first
character to its last; no criterion below is a substring match. **The blocked
story** is the suite's `story_blocked` fixture: a `feature` story `T-1` whose
`## Gate results` was written by the real `gates.sh` with the required gate
`types` BLOCKED, and whose `## Notes` holds the lines the criterion gives. The
exact texts are in the Contract, C-2 and C-3; the criteria quote them in full
so that each can be read alone.

All four criteria are mechanical: the text is settled here, RED reads it out
and pins it exactly, and nothing is calibrated. Each control is what the same
assertion gives on `456513c`, measured at planning (Contract C-6).

- **AC-1 (at REVIEW, the refusal says where the decision is written)** — Given
  the blocked story at REVIEW whose `## Notes` holds the one line `Ran the
  gates. One of them did not work on this machine.`, when the run is made,
  then the exit status is 1, the output has exactly one FAIL line, and that
  line is, whole,
  `FAIL  story T-1: gate 'types' was BLOCKED - the environment would not launch it - and nothing in the story says so. Record the PO decision in ## Notes, on one line naming the gate and 'pending CI': which gate, the log line quoted, and what makes this the environment rather than the code. See /advance-story, GATES.`
  *Control:* the same story with a `## Notes` line that carries `types` and
  `pending CI` exits 0 with no FAIL line. On `456513c` the refused story also
  exits 1 with exactly one FAIL line, and that line is the old text (`Record
  the PO decision on one line naming`), so the status and the count are true
  of the defect and the line's whole text is what is compared.
- **AC-2 (at DONE, the refusal says where the CI run is quoted)** — Given the
  blocked story at DONE whose `## Notes` records the decision and quotes no CI
  run (no line of it carries `types` and a URL), when the run is
  made, then the exit status is 1, the output has exactly one FAIL line, and
  that line is, whole,
  `FAIL  story T-1: gate 'types' was BLOCKED locally and has not been verified on CI, so this story is not DONE. Quote the PR's CI run for it in ## Notes - one line carrying the gate id and the run URL - or re-run the gates somewhere they are not blocked.`
  *Control:* the same story at DONE with a `## Notes` line that carries
  `types` and `https://github.com/o/r/actions/runs/412` exits 0 with no FAIL
  line. On `456513c` the refused story exits 1 with exactly one FAIL line,
  the old text (`Quote the PR's CI run for it in the story`).
- **AC-3 (the refusal for a section that could not be split is printed, once,
  in its words)** — Given a `spike` story `T-1` at REVIEW whose `## Deferred
  verifications` has two entries, each with `Owner: GATES` and a four-space
  block: `**DV-1` and a second headed `**DV-` followed by 300 nines, when the
  run is made, then the exit status is 1 and exactly one line of the output
  is, whole,
  `FAIL  story T-1: could not split ## Deferred verifications into its entries`
  Nothing else in the output is compared: what follows that line differs with
  the `awk` that ran (Contract C-4).
  *Control:* the same story with the second entry headed `**DV-2` exits 0 and
  that line is in the output zero times. This shows the fixture is refused for
  the long name and for nothing else about it. Both halves pass on `456513c`:
  this criterion pins code that exists, and DV-2 earns it.
- **AC-4 (`complete-story.md` says what is quoted at DONE, and where)** — Given
  `.claude/commands/complete-story.md` as it is in the repository, when the
  bullet that begins ``- **A required gate that reports `BLOCKED` (exit 3)``
  is read up to the next line that begins `- **`, with every run of
  whitespace read as one space, then it holds exactly once the text
  ``The path — a PO decision recorded in the story's `## Notes`, REVIEW with the gate *pending CI*, DONE only once the PR's CI run for it is quoted there, on one line carrying the gate id and the run URL — is in `/advance-story`.``
  and the whole file holds the text `CI log` zero times.
  *Control:* on `456513c` the bullet holds the new text 0 times and the file
  holds `CI log` once (line 146).

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `scripts/check-boundaries.sh`, `.claude/commands/complete-story.md`, `.claude/tests/boundaries.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

Not written: `.claude/hooks/lib.sh`, `scripts/phase.sh`, `scripts/gates.sh`,
`.claude/harness/procedure.md`, `.claude/tests/sigpipe.test.sh`. Every path
above classifies as `harness`, so the phase lock permits each in every phase;
the split below is the role split, which nothing enforces but the agents.

All line numbers are as of `456513c`.

**C-1. Who writes what.**

| Phase | Agent | Files |
|---|---|---|
| RED | test-developer | `boundaries.test.sh` (AC-1, AC-2, AC-3), `phase.test.sh` (AC-4), `floors.conf` and `floors.test.sh` (C-7) |
| GREEN | feature-developer | `check-boundaries.sh` (C-2), `complete-story.md` (C-3), `VERSION` (C-8) |

**C-2. The two messages (GREEN).** One phrase changes in each. Everything
else on each line stays byte for byte, and each message stays on its one line,
so `check-boundaries.sh` has 1339 lines before and after.

Line 459, the `gate:REVIEW:*)` arm. Old:

    problem "story $sid: gate '$g' was BLOCKED - the environment would not launch it - and nothing in the story says so. Record the PO decision on one line naming the gate and 'pending CI': which gate, the log line quoted, and what makes this the environment rather than the code. See /advance-story, GATES." ;;

New (after `Record the PO decision` comes `in ## Notes, `, and nothing else
changes):

    problem "story $sid: gate '$g' was BLOCKED - the environment would not launch it - and nothing in the story says so. Record the PO decision in ## Notes, on one line naming the gate and 'pending CI': which gate, the log line quoted, and what makes this the environment rather than the code. See /advance-story, GATES." ;;

Line 463, the `gate:DONE:*)` arm. Old:

    problem "story $sid: gate '$g' was BLOCKED locally and has not been verified on CI, so this story is not DONE. Quote the PR's CI run for it in the story - one line carrying the gate id and the run URL - or re-run the gates somewhere they are not blocked." ;;

New (`for it in the story -` becomes `for it in ## Notes -`):

    problem "story $sid: gate '$g' was BLOCKED locally and has not been verified on CI, so this story is not DONE. Quote the PR's CI run for it in ## Notes - one line carrying the gate id and the run URL - or re-run the gates somewhere they are not blocked." ;;

- *Why so little.* The request is that the message names the section. The
  rest of each sentence is pinned by nothing today and is not this story's to
  reword. "Nothing in the story says so" stays: it is about what was read, and
  the reading takes the line from any section; the new phrase is about where
  to write it.
- *What `problem` prints.* `FAIL`, two spaces, the text. `story_blocked` names
  its story `T-1` and its blocked gate `types`.
- *Line 577 is not written.* AC-3 pins it as it stands.

**C-3. `complete-story.md` (GREEN).** Lines 144 to 146 today:

    do not retry it on a hunch, and do not treat it as a code defect. The path —
    a PO decision recorded in the story, REVIEW with the gate *pending CI*, DONE
    only once the PR's CI log for it is quoted — is in `/advance-story`.

After (each line begins with two spaces, as the bullet's other lines do; four
lines for three, so the file goes from 197 lines to 198):

    do not retry it on a hunch, and do not treat it as a code defect. The path —
    a PO decision recorded in the story's `## Notes`, REVIEW with the gate
    *pending CI*, DONE only once the PR's CI run for it is quoted there, on one
    line carrying the gate id and the run URL — is in `/advance-story`.

- *How it is verified.* AC-4 reads the real file. No suite pins the old
  sentence today: `grep -n 'CI log' .claude/tests/*.sh` finds only
  `dispatch.test.sh` (lines 2391 and 2398, a different sentence about CI
  timings, in a fixture) and `gates.test.sh` (lines 650 to 687, HARNESS-178's
  pins on `gates.sh`'s own output). So nothing has to be un-pinned.
- *Where the line breaks fall is free.* AC-4 collapses whitespace, so the
  developer may wrap differently; the words and the punctuation are fixed. The
  dash is the em dash the file already uses on lines 144 and 146.
- *The added line.* Two comments in other suites mention addresses in this
  file (`dispatch.test.sh` line 624, "complete-story.md 45-69";
  `policy.test.sh` line 327, "complete-story.md:75"). Both are above line 144
  and neither is read by an assertion. Five suites name the file (`attest`,
  `dispatch`, `phase`, `policy`, `procedure`); none was run at planning with
  the new text in place, so GREEN's `--suites` run (C-9) is what says none of
  them counts lines or words of this bullet.

**C-4. How `unsplit` is reached, and AC-3's fixture.**

`dv_verdicts` prints `unsplit` in three places. Lines 2050 and 2066 are the
`awk` that extracts the section and the `awk` that reads its shape; neither
writes a file, so each fails only if `awk` cannot run or the story file cannot
be read. Line 2115 is the splitter, which writes one scratch file per entry
and prints `unsplit` when its `awk` exits non-zero. Line 2070, the `mkdir` for
the scratch folder, no longer prints it (release 194).

From `check-boundaries.sh` the scratch folder always exists by block 3h: line
32 makes it and exits 1 with its own FAIL line when it cannot (pinned by
`boundaries.test.sh` lines 816 to 838, HARNESS-097). So the plain file that
`phase.test.sh` puts at the scratch path does not reach line 577 here. What
does is an entry the splitter cannot write into a folder that exists: an id
that makes `dv-<pid>.<id>` longer than the 255 bytes a file name may be on
NTFS, ext4 and APFS. 300 digits pass that with any pid.

The fixture, through `story_on_branch spike` (a spike needs no gate record, so
exit 0 is reachable for the control). The nines are generated (`printf '%0300d'
0 | tr 0 9`), never typed:

    ## Deferred verifications

    **DV-1. First.** Owner: GATES.

        1 failed, 27 passed

    **DV-<300 nines>. A name too long to be a file.** Owner: GATES.

        1 failed, 27 passed

The control heads the second entry `**DV-2. A name short enough.**` and
changes nothing else.

Measured at planning, Git Bash on Windows, gawk 5.4.1, in a throwaway project
made by `make_project_fixture`:

- The fixture: exit 1. `FAIL  story T-1: could not split ## Deferred
  verifications into its entries` once. Before it, five lines on stderr (one
  from `awk`, `fatal: cannot redirect to ... File name too long`, and four
  from bash at `lib.sh` lines 2121 to 2124). After it, two more FAIL lines:
  the 300-digit entry "does not declare an owner" and "has no result and no
  waiver". Both are false of the fixture, which declares an owner and carries
  a block; they come from `dv_verdicts` judging an entry whose scratch file
  was never written. The scratch folder is empty after the run.
- The control: exit 0, `ok    ## Deferred verifications carries a result or a
  waiver for each of its 2 entries`, no FAIL line.

*Why AC-3 compares one line and the status, and not the suite's `dv_says`.*
`dv_says` compares every output line that holds `## Deferred verifications`.
The two lines after the refusal exist because gawk flushed the ids it had
printed before it died. mawk (CI's `awk` on Linux) and macOS's `awk` were not
run here and may print no id, in which case those two lines are absent and
the refusal is the only FAIL line. Pinning them would pin an accident of one
`awk`. The exit status is 1 either way: `problem` sets it. Whether those two
lines should be printed at all is Q-1 in `## Notes` and is not this story's.

*Not measured.* mawk and macOS's `awk`, for the splitter's exit status on a
file it cannot open. HARNESS-179's AC-4 (`phase.test.sh` lines 985 to 994)
rests on the same exit status and that story merged through CI; this plan did
not read that run. If AC-3's refusal fails on CI and passes here, that is
where to look, and RED or GATES says so in the story before changing
anything.

**C-5. Where each assertion goes.**

- *AC-1 and AC-2: `.claude/tests/boundaries.test.sh`*, in the describe "a
  BLOCKED gate can reach REVIEW, but only with the decision written down"
  (line 866). Its four fixtures already exist and each is followed by a
  `run_boundaries`, so no new `story_blocked` is needed, and `story_blocked`
  runs the real `gates.sh`, which is the slow part of this suite:
  - AC-1's control reads the run at line 907 (REVIEW, decision recorded).
  - AC-1 reads the run at line 920 (REVIEW, "Ran the gates. One of them did
    not work on this machine.").
  - AC-2 reads the run at line 927 (DONE, pending only).
  - AC-2's control reads the run at line 934 (DONE, the run quoted).
  Each new assertion goes directly after the existing ones for its run. One
  `assert_eq` per run over a single value, "exit status, number of FAIL
  lines, number of lines equal to the text", in the form of `unnamed_said`
  (lines 956 to 959): `exit 1, 1 FAIL line(s), 1 whole` for a refusal, `exit
  0, 0 FAIL line(s), 0 whole` for a control.
- *AC-3: `.claude/tests/boundaries.test.sh`*, in the describe "each deferred
  verification is judged by itself (HARNESS-175)" (line 2018), whose fixtures
  are all spikes, or in a describe of its own directly after it. One
  `assert_eq` each for the fixture (`exit 1, 1`) and the control (`exit 0,
  0`), over "exit status, number of lines equal to the text".
- *AC-4: `.claude/tests/phase.test.sh`*, after the describe "HARNESS-177
  AC-6: the three sentences name what refuses at DONE" (line 1331) and before
  `summary "phase"` (line 1348). That suite already reads this file (line 222),
  already pins the neighbouring sentences of `procedure.md` and the
  `quality-gates` skill (lines 1338 to 1346), and has the helper:
  `h176_times <needle>` (line 1020) counts how often stdin holds the needle
  with runs of whitespace collapsed. The bullet is cut with `awk`: on from the
  line that begins ``- **A required gate that reports `BLOCKED` (exit 3)``,
  off at the next line that begins `- **`. Two `assert_eq`: the new text 1
  time in the bullet; `CI log` 0 times in the whole file. Not in
  `boundaries.test.sh`: that suite does not name `complete-story.md`, and
  naming it there would make a fifteen-minute suite run for every edit to a
  command file (`selftest-needed.sh --suites` maps a path to every suite that
  names it).
- *Needles.* Every text is compared whole (an `awk` `$0 ==` count, or `grep
  -cxF` on a here-string with no fallback that prints; `check-grep-count.sh`
  reads the suites) or, for AC-4, counted as a fixed string by `h176_times`.
  The suite's `refused` matches a substring of a FAIL line and is not used
  for any new assertion: the old and the new text of each message share
  every word `refused` is given today.
- *The new texts in the test are typed from C-2 and C-3, not read out of
  `check-boundaries.sh` or `complete-story.md`.* A needle computed from the
  file it checks cannot fail.

**C-6. Existing assertions that hold the old text, and what happens to them.**
Found with one `grep` over `.claude/tests/` for each phrase of the two old
messages and of line 146, and read by hand. None is edited by this story.

| Where | Needle | After C-2 |
|---|---|---|
| `boundaries.test.sh` line 921 | `refused ... "pending CI"` | still matches: the new REVIEW text holds `'pending CI'` |
| `boundaries.test.sh` line 928 | `refused ... "has not been verified on CI"` | still matches |
| `boundaries.test.sh` line 1838 | `refused ... "gate 'types' was BLOCKED - the environment would not launch it - and nothing in the story says so"` | still matches: the changed phrase comes after it |
| `boundaries.test.sh` line 1847 | `refused ... "gate 'types' was BLOCKED locally and has not been verified on CI"` | still matches |

No suite holds `Record the PO decision`, `Quote the PR's CI run`, `could not
split` or `CI log for it`. `boundaries.test.sh` line 931 holds `was BLOCKED
locally` inside a fixture's `## Notes`, not as a needle. Outside the tests and
the story files, the only holders of the old texts are the three lines this
story changes.

Baselines, measured at planning on `456513c` with the suite's own
`story_blocked` and `run_boundaries` copied into a scratch script (10 lines of
output each):

| Run | Exit | FAIL lines |
|---|---|---|
| REVIEW, nothing written (line 920) | 1 | 1, the old text of line 459 |
| REVIEW, decision recorded (line 907) | 0 | 0 |
| DONE, pending only (line 927) | 1 | 1, the old text of line 463 |
| DONE, run quoted (line 934) | 0 | 0 |

**C-7. Floors and pinned numbers.**

- `boundaries` 805 -> 811 if RED writes the six assertions C-5 implies (AC-1:
  1 and 1; AC-2: 1 and 1; AC-3: 1 and 1). `phase` 284 -> 286 (AC-4: 2). The
  floor is the count RED measures executed, so RED writes its own numbers if
  it writes more or fewer, in both files: `floors.conf` lines 42 and 57 with a
  paragraph at the end in the form of HARNESS-179's (line 2285), and
  `floors.test.sh` lines 144 and 159.
- Expected in RED: `boundaries: 809 passed, 2 failed` (AC-1's refusal and
  AC-2's refusal; both controls and both halves of AC-3 pass on arrival) and
  `phase: 284 passed, 2 failed` (both of AC-4's). So each suite sits two below
  its new floor until GREEN.
- No address another suite holds moves. `sigpipe.test.sh` holds
  `check-boundaries.sh` at 272, 429, 432, 468, 503 and 705, and C-2 adds and
  removes no line of that script; if GREEN finds it must, it stops and says
  so, because that is a return to RED for `sigpipe.test.sh`. No suite holds a
  line number of `boundaries.test.sh`, `phase.test.sh` or `complete-story.md`
  in an assertion (`grep -n 'boundaries.test.sh:[0-9]\|phase.test.sh:[0-9]\|complete-story\.md:[0-9]' .claude/tests/*.sh scripts/*.sh`
  finds one comment, `policy.test.sh` line 327). `gates.sh` is not written.

**C-8. VERSION.** `.claude/harness/VERSION` goes from `194 (2026-12-28)` to
`195 (<the date of GREEN>)`, in GREEN. `check-boundaries.sh` does not ask for
it on a story branch (block 3a-bis runs only when no story claims the branch);
every story that changed a harness script has bumped it (releases 188 to 194),
and a vendored copy has no other date.

**C-9. What RED and GREEN run.** RED: `bash scripts/attest.sh -- bash
scripts/selftest.sh boundaries`, the same for `phase` and `floors`, and `bash
scripts/attest.sh -- bash scripts/gates.sh --fast`. GREEN: `boundaries` to 811
passed and `phase` to 286 passed, then what `bash scripts/selftest-needed.sh
--suites` names for the diff (`check-boundaries.sh` and `complete-story.md`
are each named by several suites; CI runs every suite whatever is selected),
and the full `bash scripts/gates.sh`. `boundaries` takes about fifteen minutes
on this machine.

**C-10. Oracle partition.** Every criterion is mechanical: exit statuses,
whole lines, a fixed string counted, all read out of C-2 and C-3. Nothing is
oracle-free and no metric is invented.

**C-11. What passes on arrival, and what RED says about it.** AC-3's two
assertions (code that exists; earned by DV-2) and the controls of AC-1 and
AC-2 (the twin of a refusal that is red in RED). RED flags each in the handoff
as passing on arrival, names what earns it, and declines to claim DV-2 as
done. RED may run DV-2's mutation through `scripts/mutate.sh` to check its own
needle; the record is GATES'. AC-1's refusal, AC-2's refusal and both of
AC-4's assertions are ordinary RED: watched to fail against today's text, with
the failure pasted in the handoff.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect put
back" for the central claim, that the refusal names the section. DV-2 is the
one mutation the law owes a test written against code that already exists
(AC-3). AC-1, AC-2 and AC-4 are watched to fail in RED and owe nothing more.
No rule over the tree is added or changed (two message texts and one sentence
of a command file), so no probe against a real line of the tree is owed beyond
these two, which both mutate real lines of `scripts/check-boundaries.sh`, and
`## Gate probes` is omitted. This paragraph is above the first entry on
purpose. The section holds no fence and no line indented by four spaces until
a result is pasted, and each result goes inside its own entry, below its own
heading: block 3h judges each entry by itself on the pull request, and
`phase.sh set HARNESS-180 DONE` reads them again at the close.

**DV-1. The defect put back: the REVIEW refusal without its section.** With
`in ## Notes, ` taken back out of line 459 of `scripts/check-boundaries.sh`,
AC-1's refusal **must** fail, with one FAIL line counted and zero lines equal
to the text. RED cannot run this: before GREEN the phrase is not there to
take out, and `mutate.sh` exits 3 and runs nothing when an expression changes
nothing. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/Record the PO decision in ## Notes, on one line/Record the PO decision on one line/' -- bash scripts/selftest.sh boundaries`
Expected: 1 failed, AC-1's refusal, and no other; the suite then sits one
below its floor and says so. AC-2 is not mutated: it is the same change to
the next arm, and it was watched red in RED. Paste the failing assertion, the
suite's last line and the restore line directly below this paragraph.

Ran at GATES (2026-12-29) by the orchestrator, in a clone of `4657202` so that
the diff review could read an unmutated worktree. As predicted: 1 failed, no other.

    FAIL HARNESS-180 AC-1: at REVIEW the one refusal says the PO decision is recorded in ## Notes, in those words
         expected: exit 1, 1 FAIL line(s), 1 whole
         actual:   exit 1, 1 FAIL line(s), 0 whole
    boundaries: 810 passed, 1 failed
    FAIL boundaries  did 810 units of work, below the floor of 811 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_check-boundaries.sh.20261229T064053Z.1819.bak) ===

**DV-2. The `unsplit` arm earns AC-3.** With the arm's label changed so that
no verdict matches it, AC-3's refusal **must** fail: the line is then printed
zero times. This is the reachability half; a change to the words would fail
the same count. RED can run this to check its needle and the record is still
GATES', taken on the tree GREEN leaves. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/^    unsplit) problem /    unsplit-off) problem /' -- bash scripts/selftest.sh boundaries`
Expected: 1 failed, AC-3's refusal, and no other. With gawk the status stays 1
under the mutant, because of the two lines C-4 describes, so the count is what
goes red; say which was seen. AC-3's control is not expected to fail. Paste
the failing assertion, the suite's last line and the restore line directly
below this paragraph.

Ran at GATES (2026-12-29) by the orchestrator, in a second clone of `4657202`,
beside DV-1. As predicted: 1 failed, no other; the status stayed 1 (gawk).

    FAIL HARNESS-180 AC-3: with a second entry whose name is too long to be a file, the story is refused in that one line
         expected: exit 1, 1
         actual:   exit 1, 0
    boundaries: 810 passed, 1 failed
    FAIL boundaries  did 810 units of work, below the floor of 811 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_check-boundaries.sh.20261229T064053Z.1889.bak) ===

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

Planned by `bash scripts/plan.sh write HARNESS-180` from `.claude/harness/models.conf`.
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

- PLANNED, `lead-po` (dispatched by `/plan-story`), 2026-12-28: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`). No override was stated in the dispatch. The oracle partition is Contract C-10: all four criteria mechanical.
- RED (2026-12-28): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; dispatched with `opus` stated, as planned.
- GREEN (2026-12-28): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; dispatched with `opus` stated, as planned.
- DIFF-REVIEW (2026-12-29), round 1, first dispatch: `lead-po`, planned on `fable`; stopped on the account's Fable usage limit (HTTP 429) before returning a report. Nothing of it was used.
- DIFF-REVIEW (2026-12-29), round 1, second dispatch: `lead-po` on `opus` by explicit override, a departure from the plan. The user chose it in chat on 2026-12-29 rather than wait for the limit to reset (2026-12-30). What it changes: the reviewer is the model that wrote the code. It holds if CI and the user's reading of the PR find no defect this review missed; a defect found there that the diff shows counts against it.
  Resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports. Verdict: Ship.

## Out of scope

- **Any other message of `check-boundaries.sh`.** Two phrases change, on
  lines 459 and 463. No other refusal, note or `ok` line is reworded, and the
  rest of those two sentences stays as it is, including "nothing in the story
  says so" and "See /advance-story, GATES."
- **The text of line 577.** AC-3 pins it as it stands. Whether it should say
  what to do about a section that could not be split is Q-2.
- **The two FAIL lines that follow the refusal for a section that could not
  be split** (C-4: an entry "does not declare an owner" and "has no result"
  when its scratch file was never written). Observed at planning, not fixed
  and not pinned. `phase.sh` stops at `unsplit` with a `break`; block 3h does
  not. Follow-up F-1, and Q-1.
- **Where the pending-CI line and the run URL are read from.**
  `blocked_gate_verdicts` takes them from any section. The messages now say
  where to write them; the reading is not narrowed to `## Notes`.
- **`.claude/hooks/lib.sh`, `scripts/phase.sh`, `scripts/gates.sh`,
  `.claude/harness/procedure.md`.** None is written. `phase.sh` line 218 and
  `gates.sh` lines 1453 to 1462 already name `## Notes`.
- **Any other sentence of `complete-story.md`**, and any other command, skill
  or agent file. "CI log" in `procedure.md` line 582, `quality-gates` and
  `test-developer.md` is about CI timings, a different subject, and stays.
- **Editing an existing assertion.** The four `refused` needles in C-6 are
  left as they are, weak as the one on line 921 is (`pending CI` is in the
  refusal and in the `ok` line both; `refused` reads FAIL lines only, which
  is what keeps it honest). Sharpening them is `/audit-mutations`' work.
- **HARNESS-178 F-3** (one stderr line from `gates.test.sh`, `c137.count: No
  such file or directory`, cause not known), **HARNESS-177 F-1**,
  **HARNESS-176 F-2**, and the older leftovers. Not here.
- **Earning the assertions of HARNESS-175 to HARNESS-179 that passed on
  arrival.** That is `/audit-mutations`' work, not a story's.
- **mawk and macOS's `awk` on this machine.** Not installed; CI is the
  evidence (C-4).

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Suite level throughout: each criterion is what a script prints and exits with,
or what a shipped file says. Eight assertions, every value read out of C-2 to
C-5; no existing assertion was edited and no `gates.sh` fixture was added.

| AC | Suite | Assertion | In RED |
|---|---|---|---|
| AC-1 | `boundaries` | `HARNESS-180 AC-1: at REVIEW the one refusal says the PO decision is recorded in ## Notes, in those words` | red |
| AC-1 | `boundaries` | `HARNESS-180 AC-1 control: with the decision recorded in ## Notes the run exits 0 and refuses nothing` | passes |
| AC-2 | `boundaries` | `HARNESS-180 AC-2: at DONE the one refusal says the CI run is quoted in ## Notes, in those words` | red |
| AC-2 | `boundaries` | `HARNESS-180 AC-2 control: with the CI run quoted in ## Notes the run exits 0 and refuses nothing` | passes |
| AC-3 | `boundaries` | `HARNESS-180 AC-3: with a second entry whose name is too long to be a file, the story is refused in that one line` | passes |
| AC-3 | `boundaries` | `HARNESS-180 AC-3 control: with the second entry named DV-2 the story merges and is not told so` | passes |
| AC-4 | `phase` | `HARNESS-180 AC-4: the bullet on a BLOCKED gate holds C-3's text once, whole` | red |
| AC-4 | `phase` | `HARNESS-180 AC-4: complete-story.md no longer sends anyone to a CI log` | red |

Floors (C-7): `boundaries` 805 -> 811, `phase` 284 -> 286, in `floors.conf`
and `floors.test.sh`.

## Handoff: RED -> GREEN

**RED (2026-12-28)** by `test-developer`, resolved Opus 5.6
(`claude-opus-5-6`). The dispatch did not say whether that is an override.
No Contract block was amended.

**Run the tests** (about 16 and 12 minutes here):

    bash scripts/selftest.sh boundaries
    bash scripts/selftest.sh phase

**The failures**, verbatim from the attested logs:

    FAIL HARNESS-180 AC-1: at REVIEW the one refusal says the PO decision is recorded in ## Notes, in those words
         expected: exit 1, 1 FAIL line(s), 1 whole
         actual:   exit 1, 1 FAIL line(s), 0 whole
    FAIL HARNESS-180 AC-2: at DONE the one refusal says the CI run is quoted in ## Notes, in those words
         expected: exit 1, 1 FAIL line(s), 1 whole
         actual:   exit 1, 1 FAIL line(s), 0 whole
    boundaries: 809 passed, 2 failed

    FAIL HARNESS-180 AC-4: the bullet on a BLOCKED gate holds C-3's text once, whole
         expected: 1
         actual:   0
    FAIL HARNESS-180 AC-4: complete-story.md no longer sends anyone to a CI log
         expected: 0
         actual:   1
    phase: 284 passed, 2 failed

*Why they are the right failures.* The status and the count of FAIL lines are
already as expected; only the text differs. The one FAIL line of each run,
printed in a scratch clone, is the old text of C-2: `... Record the PO decision
on one line naming ...` and `... Quote the PR's CI run for it in the story - one
line ...`. Each suite also reports itself two below its floor, as C-7 expects.

**Attested runs**, all on tree `81dd715ede83a9e93fc4dbb9be91d06012d87583`, logs
under `.claude/state/attest-logs/`, one at a time in this worktree:

| Command | Exit | `last:` | Log |
|---|---|---|---|
| `bash scripts/selftest.sh boundaries` | 1 | `1 of 1 harness suite(s) FAILED.` | `20261229T044508Z.10590.log` |
| `bash scripts/selftest.sh phase` | 1 | `1 of 1 harness suite(s) FAILED.` | `20261229T050103Z.86174.log` |
| `bash scripts/selftest.sh floors` | 0 | `1 harness suite(s) passed.` | `20261229T051307Z.111478.log` |
| `bash scripts/gates.sh --fast` | 0 | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20261229T051326Z.112370.log` |

`gates.sh --fast` ran no gate (none is configured here), so its exit 0 says
nothing about these tests. Also run, not attested: `check-sigpipe.sh` and
`check-grep-count.sh` (0 findings each), and the three other suites
`selftest-needed.sh --suites` selects because they scan the changed suites:
`sigpipe` 91, `grep-count` 38, `shipped-docs` 27, all passed.

**Passed on arrival, and what earns each.**

- AC-3's refusal: code that exists. DV-2 earns it; that record is GATES'.
- AC-3's control, and the controls of AC-1 and AC-2: each is the twin of a
  refusal in the same helper, and shows the fixture is refused for its one
  difference. None is mutated by this story.

| Control | Expected | Measured in RED |
|---|---|---|
| AC-1, decision recorded | `exit 0, 0 FAIL line(s), 0 whole` | the same |
| AC-2, run quoted | `exit 0, 0 FAIL line(s), 0 whole` | the same |
| AC-3, second entry `DV-2` | `exit 0, 0` | the same |

No suite failed at import, so every assertion has executed.

**Declined: DV-1 and DV-2.** Neither is claimed as done; both stay with GATES.
What RED did was a check of its own needles in a scratch clone outside the
repository, with C-2 and C-3 built there and only the affected describes of
`boundaries` run: 16 passed, 0 failed, and the whole of `phase` 286 passed, 0
failed. With DV-1's edit, only AC-1's refusal failed (`exit 1, 1 FAIL line(s),
0 whole`). With DV-2's, only AC-3's refusal failed (`exit 1, 0`: gawk, so the
status stays 1 as DV-2 predicts). Not run there: the whole `boundaries` suite.

**What GREEN does.** C-2 (one phrase on each of lines 459 and 463 of
`scripts/check-boundaries.sh`, still 1339 lines), C-3 (the sentence in
`.claude/commands/complete-story.md`, 197 -> 198 lines), C-8 (`VERSION` to 195).
Then `boundaries: 811 passed, 0 failed` and `phase: 286 passed, 0 failed`, what
`selftest-needed.sh --suites` names, and the full `gates.sh`.

**What the tests pin.** Output text and exit status only: no function, no
export, no signature changes, so there are no callers to list. Free: where the
lines of the `complete-story.md` sentence break. The words, the em dashes and
the backticks are fixed.

**Files touched:** `.claude/tests/boundaries.test.sh` (AC-1 to AC-3),
`.claude/tests/phase.test.sh` (AC-4), `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh`, and this story.

**Discovered.** Nothing that changes the approach. mawk and macOS's `awk` were
not run (C-4 says where to look if AC-3 fails on CI).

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

**Diff review, round 1, HARNESS-180.** Ran on Opus 5.6 (`claude-opus-5-6`). The DIFF-REVIEW row plans `fable`; this was an explicit override, chosen by the user on 2026-12-29 because the Fable limit was reached. Reviewed `git diff 456513c...HEAD` at head `4657202`.

What this change does: two refusals of `scripts/check-boundaries.sh`, for a gate the machine would not start, now say to write the decision (at REVIEW) and the CI run (at DONE) in `## Notes`. One sentence of `.claude/commands/complete-story.md` now says the same. Six new assertions in the `boundaries` suite and two in `phase` pin those texts whole, and also pin the existing refusal for a `## Deferred verifications` section that could not be split.

No findings.

What was checked:

- **The advice works.** `blocked_gate_verdicts` (`.claude/hooks/lib.sh:2154`) greps the whole story file, one line at a time, for the gate id with `pending CI`, or the gate id with a URL. A line written in `## Notes` as either message asks is therefore accepted. The controls show this through the real `gates.sh` record.
- **The other descriptions agree.** These all name `## Notes` and the same one-line shapes:
  - `procedure.md`, steps 2 to 4 of the BLOCKED list
  - `quality-gates/SKILL.md`, steps 3 to 5
  - the closing text of `gates.sh`
  - `pending_ci_check` in `phase.sh`
  - `gate-reminder.sh`

  `README.md:328` is a summary that names no section and contradicts nothing.
- **Nothing connected moved.** Only message text changed: no arm, exit status or signature. `check-boundaries.sh` still has 1339 lines, so the line numbers `sigpipe.test.sh` holds still fit. `check-sigpipe.sh` and `check-grep-count.sh` report 0 findings.
- **The assertions can fail, for the right reason.** I ran only the BLOCKED describe's first four runs and the new AC-3 describe, in a scratch clone: 13 passed, 0 failed. With the old phrase put back on line 463 (AC-2, which neither DV-1 nor DV-2 mutates), only AC-2's refusal failed (`0 whole`). AC-3's control differs from its fixture only in the second heading and exits 0, so the long name is what causes the refusal. AC-3's exit status alone would prove little, because two other FAIL lines also set it under gawk; the count of the whole line is what discriminates.
- **Portability.** The same 13 assertions pass on Linux too (WSL Ubuntu 24.04, bash 5.2.21, gawk 5.2.1). The `awk -v` values hold no backslash, so awk rewrites nothing in them. The em dashes are in AC-4's needle only, which goes through the environment and a fixed-string `index`. By reading, I found nothing in the quoting or the here-strings that bash 3.2 should refuse.
- **The attested runs match each other.** `boundaries` 811/0, `phase` 286/0 and `floors` 9/0 are all recorded with exit 0 on one tree, `58985ab8`.

Not checked: mawk, macOS's awk and bash 3.2 were not run, as none is on this machine. HARNESS-179's test of the same 300-digit name through the same splitter is in `phase`, and PR 269's `gates` check on `ubuntu-latest` passed; I did not read that log to confirm `phase` ran there. I ran no whole suite, and neither DV-1 nor DV-2, as instructed. Fourteen of the 18 suites `selftest-needed.sh --suites` selects have no result that I looked at on the GREEN tree (I saw results for `boundaries`, `phase` and `floors`, and ran the `sigpipe` and `grep-count` scanners but not their suites); the PR's CI covers them.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-29T06:39:55Z
    commit: 5979213 (working tree had uncommitted changes)
    tree:   5aa94652cbfd28e8065a4817388223248caf2dfe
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

- GATES (2026-12-29): GREEN's full gate run stands, tree 5aa94652cbfd28e8065a4817388223248caf2dfe; not run again.
- GATES (2026-12-29): DV-1 and DV-2 ran in two clones, since removed; `mutate.sh --check` clean in both and in the worktree.
- Self-test left to CI at GATES → REVIEW (2026-12-29): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- selftest-windows (2026-12-29): success on a459ecc, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52479817841, 30m11s, `18 harness suite(s) passed.` (18 of 38 selected)
- Other jobs on a459ecc: `gates` success, run 52479817973, 2m47s, `38 harness suite(s) passed.` on Linux, `boundaries: 811 passed, 0 failed`, `phase: 286 passed, 0 failed`, so AC-3 holds there too; `boundaries` success, run 52479817964, 5s.

**Start (2026-12-28), `/complete-story`.** The PLANNED dispatch is the one below,
made by `/plan-story` on this tree (`456513c`), and was not made again.
- **Q-1 and Q-2 settled as assumed.** Both were put to the user in the planning
  report as left out of the story, Q-2 with "tell me before the story starts";
  the user started the story without asking for either. Line 577 keeps its
  text and block 3h keeps judging after `unsplit` (F-1).
- **The gate that would fail if this broke:** every gate in this repository is
  unconfigured, so no gate reads it. The `boundaries` and `phase` suites do,
  and CI runs both on the pull request. `required_gates` stays empty.
- No epic, so no done-when to check; no export changes signature, so no
  callers to list.

**Planning record (2026-12-28).** Planned by `lead-po` on the PLANNED row,
dispatched by `/plan-story`: `fable` (resolved Fable 5.2, `claude-fable-5-2`),
no override stated in the dispatch. The checkout was `main` at `456513c`,
clean, no active story. `HARNESS-180` was free: `HARNESS-179.md` was the
highest file in `docs/backlog/stories/` and no branch held the number.

**Type: `fix`.** Two refusals and one sentence of a command file say less
than the procedure does, and the criteria reproduce that as failing tests
before anything is changed. Not a `chore`: the output of
`check-boundaries.sh` changes, and it goes RED then GREEN, not SCAFFOLD.

**One cycle.** Three in-place text changes (two lines of one script, one
sentence of one command file), eight assertions in two suites, two floors.
The three follow-ups share `check-boundaries.sh` and `boundaries.test.sh`, so
as separate stories they would be a queue on the same two files.

**What was measured at planning, and how.** Two scratch scripts outside the
repository, each sourcing `.claude/tests/_lib.sh` and making its own project
with `make_project_fixture`; nothing in the repository was written but this
file.

- The 300-digit fixture and its control through `check-boundaries.sh main`:
  C-4.
- The four `story_blocked` runs of the BLOCKED describe: the table in C-6.
- `dv_verdicts` called directly on the 300-digit section: `unsplit` first,
  then `entry DV-1 owned block other`, then an `entry` line for the long id
  as `unowned none other`.
- *Not measured.* Any suite with the new texts in place: no prototype of C-2
  or C-3 was built. The `boundaries` and `phase` suites were not run whole.
  mawk, macOS. HARNESS-179's CI run was not read.

**Questions for the user, each with the answer this plan assumes.** Neither
blocks RED: the criteria stand under either answer to both.

- **Q-1. Should block 3h stop judging entries once the section could not be
  split, as `phase.sh` does?** Today (gawk) the refusal is followed by two
  FAIL lines that are false of the story: the entry whose file could not be
  written is reported as declaring no owner and having no result. Assumed
  answer: not in this story. It is a change to what block 3h prints, it is in
  none of the three follow-ups asked for, and AC-3 is written so that it
  holds before and after such a change. Proposed as F-1.
- **Q-2. Should line 577 say what to do?** It names the section and nothing
  else, where `phase.sh` adds a second sentence ("The entries are written to
  .claude/state/check-boundaries while they are judged: check that it is a
  directory and can be written to", which would be the wrong advice for a
  long id). Assumed answer: no, pin it as it stands; the request was to test
  this line, and to add the section name to the others. If the answer is
  yes, AC-3's text changes, so it has to be said before the story leaves
  PLANNED.

**Follow-ups, proposals only.**

- **F-1.** Block 3h prints an owner refusal and a result refusal for an entry
  it has just said it could not split (C-4). One `break`, or a flag, after
  the `unsplit` arm of both loops, and `dv_says` over the whole output of
  AC-3's fixture.
- **F-2.** `boundaries.test.sh` line 921, `refused "a blocked gate with
  nothing written down is refused" "pending CI"`: the needle is in the
  refusal and would be in any refusal that mentions the path. AC-1 now pins
  the same run whole, so the line is redundant and not wrong.

