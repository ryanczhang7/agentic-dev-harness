---
id: HARNESS-177
title: phase.sh set DONE refuses a blocked gate with no CI run quoted
slug: phase-sh-set-done-refuses-a-blocked-gate
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-177-phase-sh-set-done-refuses-a-blocked-gate
depends_on: [HARNESS-176]      # true ordering: the refusal this one stands beside in cmd_set, and its test helpers, were built there; it is DONE
touches: [scripts/phase.sh, scripts/check-boundaries.sh, .claude/hooks/lib.sh, .claude/tests/phase.test.sh, .claude/harness/procedure.md, .claude/skills/quality-gates/SKILL.md, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the phase and boundaries suites, which CI runs in full on the PR
---

## Context

Follow-up F-1 of HARNESS-176 (DONE, `8e3157d`, release 191), asked for
by the user on 2026-12-27: "phase.sh set DONE should refuse a gate left
pending CI with no CI run recorded".

A required gate the environment would not start is recorded by
`scripts/gates.sh` as `BLOCKED`, and the run's `result:` as `blocked`.
The story may reach REVIEW when one line of it names the gate and says
`pending CI`. It may not reach DONE until one line of it names the gate
and carries the URL of the CI run. Block 3e of
`scripts/check-boundaries.sh` (lines 436 to 468) holds both halves, and
`.claude/harness/procedure.md` says of the second
"`check-boundaries.sh` enforces this at DONE" (line 325, and line 590).
Nothing runs that second half. The script runs on a pull request, where
the story is at REVIEW; the REVIEW → DONE commit goes to main with no
pull request, on main the script stops at `no story claims branch
'main'`, and `bash scripts/phase.sh set <id> DONE` reads nothing of the
gate record. So a gate that never ran anywhere can close with its story.
HARNESS-176 closed the same gap for `## Deferred verifications`; this
is the other rule that binds at DONE only.

**After this story** `bash scripts/phase.sh set <id> DONE` reads the
story's `## Gate results` itself, through the same reading block 3e
uses, and refuses to close a story whose recorded run left a gate
BLOCKED while no line of the story carries that gate's id and a URL. It
names the gates, changes nothing, and `--force` overrides it in the
open. The decisions the user made for HARNESS-176 carry over unchanged:
one shared reading and not a second copy; the story file is read as it
is on disk; nothing is written before a refusal; a story already DONE
and set to DONE again is judged too.

Two smaller things ride with it:

- the reading leaves `check-boundaries.sh` for `.claude/hooks/lib.sh`,
  where both scripts can call it;
- the three sentences that name `check-boundaries.sh` as what enforces
  the rule at DONE (`procedure.md` twice, the `quality-gates` skill
  once) name `phase.sh` instead.

**The required check that fails if this breaks.** Every gate is
unconfigured in this repository; the artifact is judged by the `phase`
suite (the refusal, the one reading, the three sentences) and the
`boundaries` suite (the pull request's lines, unchanged), which CI runs
in full on the pull request (`selftest.yml`, `selftest-windows.yml`).
`required_gates` stays empty.

**Measured on 2026-12-27, main at `8e3157d`** (how, and the limits, in
`## Notes`):

- Of the 176 story files, 166 hold a record `gates.sh` wrote and all
  166 say `result: pass`; 10 hold none. No story has a `blocked`
  record, so with the rule of this story `phase.sh set <id> DONE`
  refuses none of the 176 and the reading prints nothing for any of
  them. Nine story files hold the words `pending CI`, all in prose
  about the rule.
- A prototype (Contract C-1 to C-3) in scratch clones: `phase` 217
  passed, 0 failed, with no assertion edited; `check-sigpipe.sh` and
  `check-grep-count.sh` 0 findings; `sigpipe` 90 of 91, the one failure
  being the addresses C-7 lists; `boundaries` with block 3e rewritten
  over the shared reading 803 passed, 0 failed, none edited.

## Acceptance criteria

In every criterion the command is `bash scripts/phase.sh set <id> DONE`,
run in a project fixture as the `phase` suite runs it (outside Claude
Code, so HARNESS-163's check does not apply unless the criterion says
so). Unless the criterion says otherwise the story is of type
`feature`, is at REVIEW, has no `## Deferred verifications`, and its
`## Gate results` holds **the blocked record**: the section as
`bash scripts/gates.sh` wrote it for a run in which the required gate
`types` could not start (Contract C-6). **A pending line** is a line of
`## Notes` that names `types` and says `pending CI`. **A run line** is
a line of `## Notes` that holds `types` and a URL, such as
`2. types passed on CI: https://github.com/o/r/actions/runs/412`.

**"Refused"** means all of: exit status 1; the three lines Contract C-3
gives for that case, whole, on stderr and nothing else there; no line
`<id> -> DONE` on stdout; the story file byte for byte what it was; and
`.claude/state/current-story.env` byte for byte what it was, or still
absent. **"Moves"** means all of: exit status 0; the first line of
stdout is `<id> -> DONE`; the frontmatter says `phase: DONE`; and no
line of the output begins `warning: --force overrides the pending CI`.
"Today" is main at `8e3157d`.

- **AC-1 (a blocked gate with no run line stops the close, by name)** —
  Given a pending line and no run line, then it is refused and the
  first line names `types`. Given no pending line and no run line, then
  the same refusal: the pending line is REVIEW's question, not DONE's.
  Given a record in which `types` and `build` were both BLOCKED, in
  that order, and a run line for neither, then it is refused naming
  `build, types`, once. Given that record and a run line for `build`
  only, then it is refused naming `types` and not `build`. Given a lock
  that is active on another story when the command is run, then that
  lock file is unchanged too. *Control:* the first fixture with a run
  line added moves. Today every refused fixture here moves (measured:
  `phase.sh` reads nothing of the record); DV-1 puts that back.
- **AC-2 (the run line does not have to be committed)** — Given AC-1's
  first fixture committed as it is, and a run line then added in the
  working tree and not committed (`git status --short` lists the story
  file), then it moves. *Control:* the committed file alone is AC-1's
  refusal, asserted in the same fixture before the line is added.
- **AC-3 (`--force` overrides it and says so)** — Given AC-1's first
  fixture and `--force`, then exit status 0, the story is DONE, and
  stdout holds C-3's warning line, whole, naming `types`, on a line
  before `<id> -> DONE`. Given AC-1's two-gate fixture and `--force`,
  then the warning names `build, types`. *Control:* a story with the
  blocked record and a run line, with `--force`, moves and prints no
  line that begins `warning: --force overrides the pending CI`.
- **AC-4 (what is judged, and what is not)** — Each of these, alone:
  1. no `## Gate results` heading at all: moves;
  2. the section as `scripts/new-story.sh` writes it, a comment and
     nothing else, and the section with nothing under its heading:
     each moves;
  3. a record that says `result: pass`, with a pending line and no run
     line: moves (the words `pending CI` alone ask for nothing);
  4. the blocked record in a story of type `spike`, no run line: moves
     (a spike is not asked for a gate record, as on the pull request);
  5. the blocked record with its `BLOCKED` line taken out, so the
     result says blocked and no gate is named: refused, with C-3's
     lines for that case; with `--force` it moves and the warning
     carries that case's words;
  6. the blocked record without the line that marks it as written by
     `gates.sh`, no run line: moves (it is not a record; the pull
     request refuses it at REVIEW for that);
  7. the blocked record with its result line reading `fail (1 required
     gate(s) failed, 1 blocked)`, no run line: moves (a failed run is
     the pull request's refusal at REVIEW, and never reaches the rule
     about a run line);
  8. AC-1's first fixture set to RED, GREEN, GATES, REVIEW or PLANNED
     instead of DONE, on its own branch: the phase is set and no line
     of the output holds `CI run`: only DONE is judged;
  9. AC-1's first fixture whose frontmatter already says `phase:
     DONE`: refused, as at REVIEW;
  10. where the run line may stand, as on the pull request: a line
      with the URL before the gate id (`https://github.com/o/r/actions/runs/412
      ran types`) moves, and so does such a line in `## Context`; the
      gate id alone on one line and the URL alone on the next is
      refused;
  11. AC-1's first fixture which also has a `## Deferred
      verifications` entry with neither a result nor a waiver: it is
      refused with HARNESS-176's three lines and nothing of this
      story's; with `--force` it moves, and stdout holds HARNESS-176's
      warning on a line before this story's warning.
  *Control:* clauses 5, 9 and 10's last each have a twin in the list
  that moves (AC-1's control, and 10's own first half), and clauses 3,
  4, 6 and 7 are each the twin of AC-1's first refusal with one thing
  changed, so no verdict here is the only thing its fixture can do.
- **AC-5 (one reading, two callers)** — `.claude/hooks/lib.sh` defines
  `blocked_gate_verdicts` exactly once; neither
  `scripts/check-boundaries.sh` nor `scripts/phase.sh` defines it, and
  neither holds the text `https?://` or the text `BLOCKED[[:space:]]+`
  (the two expressions of the reading). `bash scripts/check-boundaries.sh`
  prints for every blocked-record fixture the lines it prints today:
  the `boundaries` suite passes with no assertion of it edited, added
  or removed (803 today). *Control:* today `lib.sh` defines the name
  nowhere and `check-boundaries.sh` holds each expression once (lines
  462 and 450), so the first half is red until the move.
- **AC-6 (the three sentences name what refuses at DONE)** —
  `.claude/harness/procedure.md` holds C-5's two new sentences, each
  once and whole, runs of whitespace collapsed, and neither of its two
  old ones; `.claude/skills/quality-gates/SKILL.md` holds C-5's new
  sentence once and not its old one. Every size bound
  `.claude/tests/rules-trim.test.sh` puts on `procedure.md` still
  holds with no bound raised, and the `procedure` suite passes with no
  assertion of it edited. *Control:* today each file holds its old
  sentences once each and the new ones nowhere.

## Contract

**Writes:** `scripts/phase.sh`, `scripts/check-boundaries.sh`, `.claude/hooks/lib.sh`, `.claude/tests/phase.test.sh`, `.claude/harness/procedure.md`, `.claude/skills/quality-gates/SKILL.md`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are frozen once the
story leaves PLANNED; this section is not.

Pinned at PLANNED on 2026-12-27 against main at `8e3157d` (release
191). A line is shown without its trailing newline. A clause marked
**[Q-1]** is written for the recommended answer to a question returned
to the user (`## Notes`, which says what the other answer changes).

**C-1. One reading, in `.claude/hooks/lib.sh`.** Both scripts source
that file already and every project fixture copies `.claude/hooks/`
(`make_project_fixture`, `_lib.sh` line 171), so nothing new is
shipped, copied or classified. `GATE_MARKER` is defined there (line 38).

*New:* `blocked_gate_verdicts <story file>`. It reads the file at that
path as it is on disk, never through git, and nothing else: not
`.claude/state/last-gate-run`, not a gate log, not the tree, not the
network. It writes nothing, anywhere. It takes the body of the heading
that begins `## Gate results` as `check-boundaries.sh`'s `section` does
(a prefix, to the next column-0 `## `) and prints, fields separated by
one tab:

    unnamed
    gate	<id>	<pending|unsaid>	<run|norun>

- Nothing at all unless the section holds the text of `GATE_MARKER`
  on some line and the first line of it that matches
  `^[[:space:]]*result:[[:space:]]*` goes on with `blocked`. So nothing
  for no section, an empty one, a `pass` record, a `fail` record, and a
  section with no marker. Those are the conditions under which block
  3e reaches its `blocked*)` arm today.
- Otherwise the gate ids are what block 3e takes today: from each line
  of the section, `s/^[[:space:]]*BLOCKED[[:space:]]+([^ (]+).*/\1/`,
  through `sort -u`. No id: the one line `unnamed`. Else one `gate`
  line per id, in that sorted order.
- Third field: `pending` where `grep -qiE "<id>.*pending CI|pending
  CI.*<id>"` matches a line of the **whole file**, else `unsaid`.
  Fourth field: `run` where `grep -qiE "<id>.*https?://|https?://.*<id>"`
  matches a line of the whole file, else `norun`. Both are block 3e's
  expressions, moved and not edited **[Q-1]**: the id is used as an
  expression and may be part of a longer word, the line may stand in
  any section, in a comment or in a fence, and one line may serve as
  both. `## Notes` has what that lets through, measured.
- It always returns 0. The verdict lines are short, so a caller may
  read them back with a here-string; the section itself never goes
  through one (HARNESS-089: 65,536 to 65,566 bytes blocks Cygwin bash).
- `check-sigpipe.sh` and `check-grep-count.sh` judge `lib.sh` as they
  judge the script. The prototype passed both where it went (0
  findings each); it piped the section into a `sed` that reads to the
  end, and took the first result line with `sed -n 1p`, not `head -1`.

**C-2. `scripts/check-boundaries.sh`, block 3e: the same lines from the
same inputs.** The `blocked*)` arm (lines 436 to 468) keeps its comment
and its `ok "recorded gate result: $res"`, then calls
`blocked_gate_verdicts "$sfile"` and prints from its lines what it
prints today, byte for byte, in today's order: for `unnamed`, the
`the record says blocked but no BLOCKED line names a gate` problem; for
each `gate` line, at REVIEW the `is recorded as pending CI` ok
(`pending`) or the `was BLOCKED - the environment would not launch it`
problem (`unsaid`), and at DONE the `was verified on CI` ok (`run`) or
the `was BLOCKED locally and has not been verified on CI` problem
(`norun`). No message changes, and the texts stay in
`check-boundaries.sh`. `bgates` is still set by this arm and only by
it, to the ids one per line, because block 3e-i (lines 498 to 510)
reads it with `grep -qx`; outside this arm it stays empty, as today.
The marker test, the `pass*)` arm, the `*)` arm and the tree comparison
are untouched. The suite is the oracle: 803 assertions, none edited
(AC-5).

**C-3. `scripts/phase.sh set <id> DONE`: the refusal.** A new function
`pending_ci_check <id> <file> <phase> <force> <type>`, called in
`cmd_set` on the line after `deferred_check "$id" "$file" "$phase"
"$force"` (line 261) and before the first write (`mkdir -p "$(dirname
"$STATE")"`, line 263), with `cmd_set`'s own `$type` (the frontmatter's
`type:`, `feature` where it is empty). It returns at once unless the
target phase is `DONE`, and at once for type `spike`. It is asked
whatever phase the story is in, `DONE` included. It reads
`blocked_gate_verdicts "$file"` and nothing else: no git, no
`check-boundaries.sh`, no state file.

What stops the close, first match wins; `<what>` and `<how>` per case:

| Verdicts | `<what>` | `<how>` |
|---|---|---|
| `unnamed` | `## Gate results says blocked and no BLOCKED line in it names a gate, so no gate was judged` | `That record is written by bash scripts/gates.sh and never by hand: run it again on the story's branch.` |
| one or more `gate` lines with `norun` | `the story quotes no CI run for <gates>, which its recorded gate run left BLOCKED` | `Quote the pull request's CI run in ## Notes: for each gate, one line that carries the gate id and the run's URL.` |

`<gates>` is every such gate's id, in the order the lines come (sorted),
joined by a comma and a space: `types`, or `build, types`. Anything
else stops nothing: no line, `run` in every `gate` line, and `pending`
or `unsaid` in any line (the third field is REVIEW's, AC-1).

Refused, through `die`, so on stderr with exit status 1, three lines
and nothing else on stderr:

    error: <id> cannot be set to DONE: <what>. Nothing was changed.
    <how> The story file is read as it is on disk, so nothing has to be committed first.
    If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set <id> DONE --force

The third line is `deferred_check`'s third line, character for
character, with two spaces before `bash`. With `--force`, one line on
stdout, where the other overrides print theirs, and the command goes
on as if nothing had stopped it:

    warning: --force overrides the pending CI check (<what>)

Order, as a caller sees it: usage and unknown-id errors, HARNESS-163's
guard check, `guard_transition`, HARNESS-176's check, this. Where an
earlier check refuses, its lines are the only ones printed; with
`--force`, each check that would have refused prints its warning, in
that order (AC-4, 11).

The header comment of `phase.sh` (lines 11 to 18) gains one sentence:
`set <id> DONE` also refuses a story whose recorded gate run left a
gate BLOCKED while no line of the story carries that gate's id and a
URL.

**What `phase.sh set <id> DONE` can and cannot read where it usually
runs, on main after the merge.**

- *It can read the record.* `gates.sh` writes `## Gate results` into
  the story file and refuses to record when the checkout is not on the
  story's branch (measured: `(not recorded: the checkout is on
  'master' but story A-1 belongs on 'story/A-1-fixture'; ...)`, exit
  1). So the record on main is the one the pull request carried, which
  block 3e judged at REVIEW with the same reading. Lines added to
  `## Notes` since, committed or not, are read too.
- *It does not read `.claude/state/last-gate-run`.* That stamp is
  machine-local and gitignored: absent on a machine that only merged,
  and where present it describes the last run in that worktree, which
  on main may be another story's or a run with no story. The story
  file is the only record that travels with the story.
- *It does not compare the record's tree with the tree.* After a merge
  the tree is main's. That comparison is the pull request's.
- *It does not open the URL.* A run line is taken as on the pull
  request: any `http://` or `https://` on a line with the gate id. It
  is not checked to be a run of this pull request, of that gate, or a
  passing one. No network, no `gh`.

**C-4. Callers, checked against the tree at `8e3157d` on 2026-12-27.**
RED's handoff states it checked this list against the tree. No existing
function changes its signature; `cmd_set` gains one call.

- *`phase.sh set <id> DONE`.* The procedure's REVIEW → DONE part, which
  an orchestrator follows, and `.claude/tests/phase.test.sh`: the four
  closes HARNESS-176's C-4 lists, HARNESS-163's loop over every phase,
  and HARNESS-176's own fixtures. Every one of those stories is written
  by the suite's `story` helper (`_lib.sh` line 189), whose
  `## Gate results` is a heading with nothing under it, so each still
  does what it did: with the prototype in place the suite is 217
  passed, 0 failed, unedited. No workflow runs the command.
- *The reading.* Block 3e only. Block 3e-i reads `bgates` and none of
  the expressions. `scripts/gates.sh` writes the lines that are read
  (`record_in_story`, line 510; the `BLOCKED` lines at 1017 and 1031)
  and is not edited.
- *Holders of the three sentences C-5 replaces.* `procedure.md` lines
  325 and 590 and `.claude/skills/quality-gates/SKILL.md` line 521,
  each once (counted). `.claude/tests/procedure.test.sh` line 4347
  pins the words `refuses to call the story DONE.` as the end of a
  paragraph (`H167_READ_AFTER`); C-5's new sentence ends in the same
  words, so that suite is not edited. No suite pins `enforces this at
  DONE` or `enforces it` (read: no test file and neither
  `rules-corpus.txt` nor `rules-map.conf` holds either beside this
  rule). `README.md` line 329, `.claude/commands/complete-story.md`
  line 145 and `scripts/gates.sh` line 1456 describe the path without
  naming what enforces it; not edited. *RED, 2026-12-27:* so does the
  note `.claude/hooks/gate-reminder.sh` prints after a blocked run (line
  286), which this list left out; true as it stands, not edited. And the
  sentence in `SKILL.md` ends on line 520, not 521.
- *Which suites a changed file selects* (the suites whose source names
  the path): `scripts/phase.sh` 12, `scripts/check-boundaries.sh` 14,
  `.claude/hooks/lib.sh` 16, `.claude/harness/procedure.md` 13,
  `quality-gates/SKILL.md` 2 (`attest`, `gates`). `phase.test.sh` will
  name `quality-gates/SKILL.md` once AC-6's assertion is in it. CI runs
  every suite on the pull request whatever is selected.

**C-5. The three sentences.** Each replaces the old text in place,
wrapped to the file's width. Each new text is shorter than its old one
or three bytes longer, as shown, so no size bound can be reached.

| File, where | Old, to be absent | New, once |
|---|---|---|
| `procedure.md`, step 4 of the BLOCKED list (line 325) | `` `check-boundaries.sh` enforces this at DONE. `` | `` path exists rather than a waiver. `phase.sh set <id> DONE` enforces this. `` (5 bytes shorter) |
| `procedure.md`, the paragraph about CI timings in REVIEW → DONE (line 590) | `` or `check-boundaries.sh` refuses to call the story DONE. `` | `` and the run URL, or `phase.sh` refuses to call the story DONE. `` (11 bytes shorter) |
| `quality-gates/SKILL.md`, step 5 of its BLOCKED list (line 521) | `` and `check-boundaries.sh` enforces it. `` | `` path exists rather than a waiver, and `phase.sh set <id> DONE` enforces it. `` (3 bytes longer; no bound is put on that file) |

RED pins each as HARNESS-176's AC-6 does (`h176_times` in
`phase.test.sh`): the file's text with runs of whitespace collapsed,
the new text as one needle counted once, the old needle counted zero.
`check-boundaries.sh` still judges a DONE story when one is in a pull
request; the sentences name what runs every time. GREEN runs `bash
scripts/selftest.sh rules-trim` and `bash scripts/selftest.sh
procedure` to see the bounds and H167 hold.

**C-6. The fixtures' record is one `gates.sh` wrote.** A record typed
into a test is the test author's idea of what `gates.sh` writes, and
the reading is three expressions over that text. So the suite makes
its records by running the real script in its fixture, as
`boundaries.test.sh`'s `story_blocked` does (lines 877 to 900): a
`project.conf` written with `write_conf`, committed, the checkout on
the story's branch, then `bash scripts/gates.sh --story <id>` (exit
status 3 for a blocked run). `_lib.sh` sets `HARNESS_RUN_QUEUE=off`,
so the run does not wait in the machine queue.

    gate     | unit  | required | . | printf 'Tests  47 passed (47)\n'
    gate     | types | required | . | printf 'error: could not execute process (never executed)\n'; exit 101
    evidence | unit  | Tests +[1-9][0-9]* passed
    evidence | types | Tests +[1-9][0-9]* passed

What that wrote on 2026-12-27 (the run, commit and tree lines differ
per run):

    (the marker line: the text of GATE_MARKER, an HTML comment)

        run:    2026-12-28T02:47:21Z
        commit: d62a8f5 (working tree had uncommitted changes)
        tree:   84d89955ec5b206744441c25dc386287e5651b52
        result: blocked (1 required gate(s) could not run; 2 ran, 0 unconfigured, 0 known)

        PASS         unit (0s, observed 47)
        BLOCKED      types (0s, exit 101, could not launch: could not execute process) -> .claude/state/gate-logs/types.log

- Three records are needed: that one; one with `types` then `build`
  both blocked, in that order in `project.conf`, so that the sorted
  order `build, types` is not the record's order (AC-1); and one that
  says `pass` (AC-4, 3). RED may make each once and reuse its section
  text across fixtures, and asserts as a premise, once per record, the
  marker line, the result line's first word and the `BLOCKED` ids, so
  a record that silently was not written fails there and not as a
  story that "moves".
- AC-4's clauses 5, 6 and 7 are the first record with one line taken
  out or one line's text replaced. Those are hand edits on purpose:
  `gates.sh` cannot be made to write them.
- The suite's helpers `h176_set`, `h176_changed`, `h176_lines` and
  `h176_holding` (lines 684 to 701) do what AC-1 to AC-4 need; RED may
  call them or write its own beside them, and edits none of
  HARNESS-176's assertions. The `trap` at line 670 names every fixture
  directory; a new one is added to it.

**C-7. Line numbers another suite pins.**
`.claude/tests/sigpipe.test.sh`, `DISCARDED` (lines 577 to 579), holds
`scripts/check-boundaries.sh:432`, `:471` and `:708`, and its comments
(lines 1130, 1177, 1205) name `:429`, `:506` and `:272`. Three of the
six are below the arm C-2 rewrites (471, 708 and 506) and move by
however many lines the arm gains or loses (in the prototype, four:
475, 712 and 510; GREEN's are its own). GREEN changes those numbers,
and only those, in the commit that changes `check-boundaries.sh`; `bash
scripts/selftest.sh sigpipe` says whether they are right, in its "C-5
freshness" assertion. The suite pins no line of `lib.sh` or of
`phase.sh`.

**C-8. Floors and VERSION.** `.claude/tests/floors.conf` (line 57) and
the copy in `.claude/tests/floors.test.sh` say `phase` 217; RED raises
it in both to the count it measures, in the commit that adds the
assertions, with the comment `floors.conf` asks for. `boundaries` (803)
and every other floor stay. `.claude/harness/VERSION` is 191; GREEN
sets 192, with the date of that day. No other story is open, so nothing
else wants the number.

**C-9. Oracle partition.** Every criterion is **mechanical**: pin each
line whole (`assert_eq` on the line, or the three lines), never a
substring that an `ok` or another refusal could also hold. **Settled**,
read out and not re-derived: C-3's texts; the two expressions and the
id expression of C-1 (block 3e's, in the code as it stands); block 3e's
lines; C-5's texts; the record of C-6 as `gates.sh` writes it.

**C-10. Needles, exit status, and what passes on arrival.**

- *Exit status beside a twin.* "Exit status 1" says something only
  where the same fixture, completed, exits 0 in the same test; every
  refusal has that twin (each criterion's *Control*).
- *"Nothing was changed" is compared, not read.* The story file with
  `cmp` against a copy taken before the command; the lock file with
  `cmp` against a copy, or by its absence.
- *Needles.* `types` is also in `prototypes`, and `build` in
  `rebuild`: where a criterion says a gate is not named, compare the
  whole first line. AC-4, 8's "no line holds `CI run`" has a twin that
  does hold it (the same fixture set to DONE). `https?://` in AC-5 is
  those nine characters as text, found with `index`, not an
  expression.
- *stderr and stdout.* The refusal is asserted on stderr and the
  warning on stdout, captured apart.
- *Pass on arrival, because today nothing is judged and everything
  moves:* AC-1's control, AC-2's second half, AC-3's control, AC-4's
  clauses 1 to 4, 6, 7, 8 and the first half of 10, the `--force` half
  of 11 in part (HARNESS-176's warning is there today; this story's is
  not), AC-5's second half (the suite as it is), and AC-6's bounds.
  None is earned one by one (`rules.md`, "Mutation work per story"):
  they are the moving twins of refusals that are red in RED, and DV-1
  takes the whole check back out. AC-5's first half and AC-6's three
  texts are red in RED.
- *The suite does not fail at import.* Every assertion runs, and the
  refusing ones fail on `-> DONE` where a refusal was expected. Paste
  those.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect
put back". DV-2 is the probe the law owes a story that adds a rule over
the tree, against a real story of it; it is owned here and `## Gate
probes` is omitted. No test is corrected against code that exists, so
nothing else is owed: the criteria that pass on arrival are the moving
twins of refusals that are red in RED (C-10). This paragraph is above
the first entry on purpose. The section holds no fence and no line
indented by four spaces until a result is pasted, and each result goes
inside its own entry, below its own heading: block 3h judges each entry
by itself on this story's pull request, and `phase.sh set HARNESS-177
DONE` reads them again at the close.

**DV-1. The defect put back.** With `scripts/phase.sh` no longer asking
about the gate record when the target phase is DONE, AC-1's first
assertion **must** fail: the story whose record left `types` BLOCKED,
with a pending line and no run line, is moved to DONE again. RED cannot
run this: in RED that is what the script does, so there is nothing to
take out. **Owner: GATES.**
`bash scripts/mutate.sh scripts/phase.sh '<expression>' -- bash scripts/selftest.sh phase`.
The line does not exist until GREEN writes it, so GATES writes the
expression: one that removes the call C-3 adds to `cmd_set`, or makes
its test for the target phase false, and changes nothing else.
`mutate.sh` exits 3 and runs nothing when an expression changes
nothing. The suite takes about two minutes here. Paste the failing
assertions and the restore line directly below this paragraph.

*Result, GATES, 2026-12-28.* The call out of `cmd_set`, against
`selftest.sh phase` in the working tree: 23 assertions failed, AC-1's first
first, as RED's prototype predicted, and no older assertion. The file was
restored.

    === mutate: scripts/phase.sh (1 line(s) changed by /^  pending_ci_check "\$id"/d) ===
      294 -   pending_ci_check "$id" "$file" "$phase" "$force" "$type"
    FAIL HARNESS-177 AC-1: types is pending CI and no run is quoted: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    expected: exit 1, 0 line(s) say E-1 -> DONE
    error: E-1 cannot be set to DONE: the story quotes no CI run for types, which its recorded gate run left BLOCKED. Nothing was changed.
    Quote the pull request's CI run in ## Notes: for each gate, one line that carries the gate id and the run's URL. The story file is read as it is on disk, so nothing has to be committed first.
    If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set E-1 DONE --force
    actual:   exit 0, 1 line(s) say E-1 -> DONE
    FAIL HARNESS-177 AC-1: types is pending CI and no run is quoted: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: neither a pending line nor a run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: neither a pending line nor a run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: types and then build are blocked, and neither has a run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: types and then build are blocked, and neither has a run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: of the two, build has a run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: of the two, build has a run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: with the lock on another story: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: with the lock on another story: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-2 control: committed with no run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-2 control: committed with no run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-3: types has no run line: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 AC-3: build and types have no run line: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 AC-4, 5: the record says blocked and names no gate: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-4, 5: the record says blocked and names no gate: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-4, 5: the record says blocked and names no gate: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 AC-4, 8 control: the same story set to DONE is told of the CI run, in two lines
    FAIL HARNESS-177 AC-4, 9: a story that already says phase: DONE: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-4, 9: a story that already says phase: DONE: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-4, 10: the gate id on one line and the URL on the next: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-4, 10: the gate id on one line and the URL on the next: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-4, 11: both checks, HARNESS-176's first: --force moves it after the warning, whole, on stdout
    phase: 253 passed, 23 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/scripts_phase.sh.20261228T055633Z.1185.bak) ===
      294:   pending_ci_check "$id" "$file" "$phase" "$force" "$type"

**DV-2. The rule, against a real story of this tree.** The fixtures'
records are written by `gates.sh` in a fixture project of four lines.
`docs/backlog/stories/HARNESS-176.md` is a real DONE story of this
tree: its record is one `gates.sh` wrote here (`result: pass (0 ran, 7
unconfigured, 0 known)`, eight gate lines), its 1,300 lines hold the
ids of seven gates in prose, and its `## Notes` ends with a real CI
line of this repository, `- selftest-windows (2026-12-28): success on
2e1f65a, https://github.com/...`. No story of this tree has a blocked
record (measured, Context), so the probe makes one from that real
record by changing two of its lines, and nothing else in the file.
Three runs, in a throwaway clone of the story branch's HEAD made
outside the repository (`git clone . <directory>`), not in the working
tree: runs (a) and (c) move a story and write a lock, and in the
working tree that would replace this story's own lock.
(a) `bash scripts/phase.sh set HARNESS-176 DONE` on the clone as it is:
the first line is `HARNESS-176 -> DONE` and the exit status is 0.
(b) the same command with the record's result line made `blocked` and
its `UNCONFIGURED typecheck` line made a `BLOCKED typecheck` line: it
**must** be refused, exit status 1, with C-3's first line naming
`typecheck` and no other gate.
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-176.md 's/^    result: pass (0 ran, 7 unconfigured, 0 known)$/    result: blocked (1 required gate(s) could not run; 0 ran, 6 unconfigured, 0 known)/; s/^    UNCONFIGURED typecheck$/    BLOCKED      typecheck (0s, exit 126, could not launch: command not found) -> .claude\/state\/gate-logs\/typecheck.log/' -- bash scripts/phase.sh set HARNESS-176 DONE`,
run inside the clone; `mutate.sh` reports 2 lines changed (1050 and
1054 on 2026-12-27).
(c) the same command with the gate left BLOCKED named as that real CI
line names its check, `selftest-windows`: it **must** move, first line
`HARNESS-176 -> DONE`, because line 1340 of the real file carries that
id and a URL.
`bash scripts/mutate.sh docs/backlog/stories/HARNESS-176.md 's/^    result: pass (0 ran, 7 unconfigured, 0 known)$/    result: blocked (1 required gate(s) could not run; 0 ran, 6 unconfigured, 0 known)/; s/^    UNCONFIGURED typecheck$/    BLOCKED      selftest-windows (0s, exit 126, could not launch: command not found) -> .claude\/state\/gate-logs\/typecheck.log/' -- bash scripts/phase.sh set HARNESS-176 DONE`.
Checked on 2026-12-27 with a prototype: (a) moved, (b) was refused
naming `typecheck`, (c) moved, and the file was restored each time; no
line of that story holds `typecheck` (or any of the other six gate
ids) together with a URL. If the first line of any run is HARNESS-163's
refusal (no sign that the phase guard ran), the probe did not run: say
so and run it again, do not read it as (b). Between runs `git status
--short` in the clone should list nothing under `docs/`; if it does,
`git checkout -- docs` first. RED and GREEN cannot run this: (b) needs
the refusal built, and before it is built (b) moves the story like
(a). **Owner: GATES.** Paste the three runs, the clone's HEAD, and the
restore lines directly below this paragraph.

*Result, GATES, 2026-12-28.* In a throwaway clone outside the repository, at
`5bc8c8f`: (a) moved, (b) was refused naming `typecheck` and no other gate,
(c) moved. After each run `git status --short` listed nothing.

    (a) $ bash scripts/phase.sh set HARNESS-176 DONE
    HARNESS-176 -> DONE
    exit 0

    (b) mutate: docs/backlog/stories/HARNESS-176.md (2 line(s) changed)
      1050 +     result: blocked (1 required gate(s) could not run; 0 ran, 6 unconfigured, 0 known)
      1054 +     BLOCKED      typecheck (0s, exit 126, could not launch: command not found) -> .claude/state/gate-logs/typecheck.log
    error: HARNESS-176 cannot be set to DONE: the story quotes no CI run for typecheck, which its recorded gate run left BLOCKED. Nothing was changed.
    Quote the pull request's CI run in ## Notes: for each gate, one line that carries the gate id and the run's URL. The story file is read as it is on disk, so nothing has to be committed first.
    If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set HARNESS-176 DONE --force
    === mutate: command exited 1; restored (verified byte-for-byte)
      1050:     result: pass (0 ran, 7 unconfigured, 0 known)
      1054:     UNCONFIGURED typecheck

    (c) mutate: docs/backlog/stories/HARNESS-176.md (2 line(s) changed)
      1050 +     result: blocked (1 required gate(s) could not run; 0 ran, 6 unconfigured, 0 known)
      1054 +     BLOCKED      selftest-windows (0s, exit 126, could not launch: command not found) -> .claude/state/gate-logs/typecheck.log
    HARNESS-176 -> DONE
    === mutate: command exited 0; restored (verified byte-for-byte)
      1050:     result: pass (0 ran, 7 unconfigured, 0 known)
      1054:     UNCONFIGURED typecheck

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

Planned by `bash scripts/plan.sh write HARNESS-177` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-27): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override.
- RED (2026-12-27): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; no override.
- GREEN (2026-12-27): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch itself reports; no override.
- DIFF-REVIEW round 1 (2026-12-28): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override.

## Out of scope

- **What counts as a run line.** The two expressions are block 3e's,
  moved and not edited: the gate id anywhere on a line with any URL,
  in any section, comment or fence (Q-1; `## Notes` has what that lets
  through). Tightening it changes what a pull request accepts too, and
  is proposed as a follow-up (F-1).
- **Opening the URL, or asking GitHub.** No network and no `gh`:
  whether the run is this pull request's, ran that gate, or passed is
  not checked, here or on the pull request.
- **The other things block 3e asks of a gate record**: that `gates.sh`
  wrote it, that it says `pass`, that its tree is the tree. A pull
  request refuses each at REVIEW, so none binds at DONE only, and after
  a merge the tree is main's. `phase.sh` asks none of them (AC-4, 6
  and 7).
- **The pending line at DONE.** Block 3e does not ask for it there and
  neither does this (AC-1).
- **Block 3e-i** (`required_gates` against the record) and a spike's
  blocked gate. Unchanged; a spike is not judged here (AC-4, 4).
- **`.claude/state/last-gate-run`, the gate logs and
  `scripts/gates.sh`.** Not read, not edited. The text `gates.sh`
  prints for a blocked run says the CI log is quoted "in ## Gate
  results", which the procedure contradicts; proposed as a follow-up
  (F-2).
- **Running `check-boundaries.sh` on the commit that sets DONE**, in CI
  or from `phase.sh`. As in HARNESS-176: the script judges a branch
  against a base, and on main it stops at `no story claims branch
  'main'`.
- **`README.md` and `.claude/commands/complete-story.md`.** Each
  describes the path without naming what enforces it; still true.
- **Converging `check-boundaries.sh`'s `section` onto `lib.sh`'s
  `story_section`.** A recorded follow-up of HARNESS-086.
  `blocked_gate_verdicts` reads the section by prefix, as `section`
  does, so both callers get the same body.
- **HARNESS-176's diff-review findings 1 to 3** (its `## Notes`). A
  follow-up of that story, not this one.
- **A way to close a story whose gate CI never runs.** `--force` is
  that way, with the reason in `## Notes`, as for the other refusals.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

At the level of the command: `phase.sh set` is run in a project fixture and
judged by its exit status, its two streams, the story file and the lock. Three
assertions call `blocked_gate_verdicts` directly; AC-5 and AC-6 read the real
tree. 59 assertions, all in `.claude/tests/phase.test.sh`, in one block headed
`# HARNESS-177.`; titles begin `HARNESS-177 AC-<n>`, or `HARNESS-177 (C-<n>)`
for a Contract clause with no criterion.

"Refused" is two assertions (`h177_refused`): exit 1, no `<id> -> DONE` line on
stdout and stderr equal to C-3's three lines; then `cmp` of the story file and
the lock with copies taken before, or the lock's absence. "Moves" is one
(`h177_moves`): exit 0, the first line, the frontmatter, no override line.
"Forced" is one (`h177_forced`): exit 0, `phase: DONE`, and stdout from its
first line to `<id> -> DONE` whole, so the warnings and their order.

| Criterion | What is asserted | Count |
|---|---|---|
| C-6 | premise per record `gates.sh` wrote: its exit status, the marker line, the result's first word, the BLOCKED ids in order | 3 |
| AC-1 | refused: a pending line only; neither line; two gates (`build, types`); two gates and a run line for `build` (`types`); the lock on another story. Control: a run line added moves | 11 |
| AC-2 | committed and refused; `git status --short` lists the file; it moves | 4 |
| AC-3 | forced for `types`; forced for `build, types`; control: a run line and `--force` moves with no override line | 3 |
| AC-4, 1 to 4 | no section; the section cut from a story `new-story.sh` wrote (with a premise on its shape); the bare heading; a `pass` record; a spike: each moves | 6 |
| AC-4, 5 | refused with that case's words; forced with them | 3 |
| AC-4, 6 and 7 | no marker; `result: fail`: each moves | 2 |
| AC-4, 8 | RED, GREEN, GATES, REVIEW, PLANNED: set, 0 lines hold `CI run`; the twin set to DONE holds 2 | 6 |
| AC-4, 9 | refused | 2 |
| AC-4, 10 | the URL first moves; the same line in `## Context` moves; id and URL on two lines refused | 4 |
| AC-4, 11 | refused with HARNESS-176's three lines alone; forced: its warning, then this one | 3 |
| C-1 | the verdict lines and exit 0: two gates with every value of fields 3 and 4, in capitals; `unnamed` under a heading with words after it; nothing for `pass` | 3 |
| AC-5 | `lib.sh` defines the name once; each script defines it nowhere and holds neither expression | 3 |
| AC-6 | each of the three places: the new text once and whole, the old one nowhere | 6 |

AC-5's second half is the `boundaries` suite and AC-6's bounds are
`rules-trim` and `procedure`, none edited. Every fixture ends in a
`## Regressions` that quotes a second blocked record, of a gate `lint` with no
run line: a reading that ran past the section, or over the whole file, refuses
where it must not or names `lint` where it must not.

## Handoff: RED -> GREEN

**State.** Only tests, floors and this story changed. `phase` has 59 new
assertions: 34 fail, 25 pass on arrival; no existing assertion changed. RED ran
as Opus 5.6 (`claude-opus-5-6`); the dispatch stated no override.

**Files.** `.claude/tests/phase.test.sh` (one block, before `summary`),
`.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` (`phase` 217 to
276, in both).

**Commands.** The gates are unconfigured here, so the suites are the tests:

    bash scripts/selftest.sh phase
    bash scripts/selftest.sh boundaries
    bash scripts/selftest.sh sigpipe rules-trim procedure lib floors

`phase` takes about 2 to 3 minutes here (local, Windows). No test has a
timeout.

**The attested runs**, all on tree `427f2e0b7af6`, all `fresh` by `attest.sh
check` afterwards:

    phase        exit 1  last: 1 of 1 harness suite(s) FAILED.   .claude/state/attest-logs/20261228T033527Z.93247.log
                 phase: 242 passed, 34 failed
                 FAIL phase  did 242 units of work, below the floor of 276 in .claude/tests/floors.conf
    floors       exit 0  last: 1 harness suite(s) passed.        .claude/state/attest-logs/20261228T033907Z.124635.log
                 floors: 9 passed, 0 failed
    gates --fast exit 0  last: All required gates passed (0 ran, 5 unconfigured, 0 known).   .claude/state/attest-logs/20261228T033912Z.125369.log

`gates.sh --fast` ran nothing: every gate is unconfigured, so it is no evidence
about this story. `check-sigpipe.sh` and `check-grep-count.sh`: 70 files each,
0 findings.

**The failures.** All 34 are this story's. The titles, from the attested log:

    FAIL HARNESS-177 AC-1: types is pending CI and no run is quoted: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: types is pending CI and no run is quoted: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: neither a pending line nor a run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: neither a pending line nor a run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: types and then build are blocked, and neither has a run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: types and then build are blocked, and neither has a run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: of the two, build has a run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: of the two, build has a run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-1: with the lock on another story: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-1: with the lock on another story: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-2 control: committed with no run line: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-2 control: committed with no run line: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-3: types has no run line: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 AC-3: build and types have no run line: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 AC-4, 5: the record says blocked and names no gate: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-4, 5: the record says blocked and names no gate: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-4, 5: the record says blocked and names no gate: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 AC-4, 8 control: the same story set to DONE is told of the CI run, in two lines
    FAIL HARNESS-177 AC-4, 9: a story that already says phase: DONE: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-4, 9: a story that already says phase: DONE: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-4, 10: the gate id on one line and the URL on the next: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
    FAIL HARNESS-177 AC-4, 10: the gate id on one line and the URL on the next: and the refusal changed neither the story file nor current-story.env
    FAIL HARNESS-177 AC-4, 11: both checks, HARNESS-176's first: --force moves it after the warning, whole, on stdout
    FAIL HARNESS-177 (C-1): one line per gate, sorted, with what the story says of each
    FAIL HARNESS-177 (C-1): the heading is read by its beginning, and a record that names no gate is unnamed
    FAIL HARNESS-177 (C-1): nothing for a record that passes, and still status 0
    FAIL HARNESS-177 AC-5: lib.sh defines blocked_gate_verdicts, once
    FAIL HARNESS-177 AC-5: scripts/check-boundaries.sh neither defines the reading nor holds its two expressions
    FAIL HARNESS-177 AC-6: procedure.md, step 4 of the BLOCKED list, holds C-5's new text once, whole
    FAIL HARNESS-177 AC-6: procedure.md, step 4 of the BLOCKED list, no longer holds the old text
    FAIL HARNESS-177 AC-6: procedure.md, the paragraph on CI timings, holds C-5's new text once, whole
    FAIL HARNESS-177 AC-6: procedure.md, the paragraph on CI timings, no longer holds the old text
    FAIL HARNESS-177 AC-6: quality-gates's SKILL.md holds C-5's new text once, whole
    FAIL HARNESS-177 AC-6: quality-gates's SKILL.md no longer holds the old text

By reason: 23 because `phase.sh` reads nothing of the record, so the story
closed or no warning was printed (AC-1 10, AC-2 2, AC-3 2, AC-4 9); 4 because
`blocked_gate_verdicts` does not exist (C-1 3, AC-5's first); 1 because
`check-boundaries.sh` still holds the two expressions; 6 because the three
sentences are the old ones. One of each, whole:

    FAIL HARNESS-177 AC-1: types is pending CI and no run is quoted: phase.sh set DONE refuses, exit 1 and C-3's three lines on stderr
         expected: exit 1, 0 line(s) say E-1 -> DONE
         error: E-1 cannot be set to DONE: the story quotes no CI run for types, which its recorded gate run left BLOCKED. Nothing was changed.
         Quote the pull request's CI run in ## Notes: for each gate, one line that carries the gate id and the run's URL. The story file is read as it is on disk, so nothing has to be committed first.
         If closing the story anyway is a deliberate decision, record why in its ## Notes. The user may decide to go on:  bash scripts/phase.sh set E-1 DONE --force
         actual:   exit 0, 1 line(s) say E-1 -> DONE
    FAIL HARNESS-177 AC-1: types is pending CI and no run is quoted: and the refusal changed neither the story file nor current-story.env
         expected: nothing
         actual:   the story file, current-story.env, which was not there
    FAIL HARNESS-177 AC-3: types has no run line: --force moves it after the warning, whole, on stdout
         expected: exit 0, phase: DONE, 1 line(s) override the pending CI check
         warning: --force overrides the pending CI check (the story quotes no CI run for types, which its recorded gate run left BLOCKED)
         E-5 -> DONE
         actual:   exit 0, phase: DONE, 0 line(s) override the pending CI check
         E-5 -> DONE
    FAIL HARNESS-177 AC-4, 11: both checks, HARNESS-176's first: --force moves it after the warning, whole, on stdout
         expected: exit 0, phase: DONE, 1 line(s) override the pending CI check
         warning: --force overrides the deferred verifications check (## Deferred verifications has no result and no waiver for DV-2)
         warning: --force overrides the pending CI check (the story quotes no CI run for types, which its recorded gate run left BLOCKED)
         E-11 -> DONE
         actual:   exit 0, phase: DONE, 0 line(s) override the pending CI check
         warning: --force overrides the deferred verifications check (## Deferred verifications has no result and no waiver for DV-2)
         E-11 -> DONE
    FAIL HARNESS-177 (C-1): one line per gate, sorted, with what the story says of each
         expected: gate,build,pending,norun
         gate,types,unsaid,run
         exit 0
         actual:   .claude/tests/phase.test.sh: line 1256: blocked_gate_verdicts: command not found
         exit 127
    FAIL HARNESS-177 AC-5: lib.sh defines blocked_gate_verdicts, once
         expected: defined 1
         actual:   defined 0
    FAIL HARNESS-177 AC-5: scripts/check-boundaries.sh neither defines the reading nor holds its two expressions
         expected: defined 0, https?:// 0, BLOCKED[[:space:]]+ 0
         actual:   defined 0, https?:// 1, BLOCKED[[:space:]]+ 1
    FAIL HARNESS-177 AC-6: procedure.md, step 4 of the BLOCKED list, holds C-5's new text once, whole
         expected: 1
         actual:   0

**What the tests pin.** `.claude/hooks/lib.sh` is sourced by the suite; the
scripts are run or read as text.

- `blocked_gate_verdicts <story file>`: one definition, `name() {` at a line's
  start, C-1's tab-separated lines on stdout, nothing on stderr, status 0. Both
  the pending and the run expression ignore case, and the heading is matched by
  its beginning.
- `scripts/check-boundaries.sh` and `scripts/phase.sh` hold neither
  `https?://` nor `BLOCKED[[:space:]]+`, in a comment either.
- C-3's refusal is stderr whole, so a stray complaint of a tool fails it. The
  warning is on stdout, directly after HARNESS-176's where both print and
  directly before `<id> -> DONE`.
- C-5's texts whole; only runs of whitespace are free.
- *Not pinned here:* where in `lib.sh` the function sits and how a caller reads
  it, the name `pending_ci_check`, the header sentence of `phase.sh`,
  `VERSION`, and C-1's rule that the section never goes through a here-string.
  They are GREEN's from the Contract. C-2's lines are pinned by `boundaries`.

**Passing on arrival (25), and why.** Today nothing is judged, so everything
moves. The moving twins: AC-1's control, AC-2's last, AC-3's control, AC-4's 1,
2 (two), 3, 4, 6, 7 and 10 (two): 12. AC-4, 8's five phases: nothing is said of
a CI run at all. Five premises: the three records, AC-2's `git status`, AC-4,
2's template. AC-4, 11's refusal (two): HARNESS-176's check already stops it,
and C-3 wants that unchanged. AC-5 for `phase.sh`, which has never held any of
it. None is earned one by one (C-10); the table of mutations shows which have
been seen to fail.

**It can go green.** In a scratch clone outside the repository, with C-1 to C-3
and C-5 built: `phase` 276 passed, 0 failed; `boundaries` 803, `rules-trim` 261,
`procedure` 830, `lib` 356, all with 0 failed and unedited; `sigpipe` 90 passed,
1 failed, the C-5 freshness assertion (C-7, GREEN's); `check-sigpipe.sh` and
`check-grep-count.sh` 0 findings. The clone kept `VERSION` and the header
sentence of `phase.sh` as they are.

**Controls, their expected values.** Measured in RED, and on the prototype.

| Control | In RED | With the contract built |
|---|---|---|
| the three records, by `gates.sh` | exit 3 `blocked` [types]; exit 3 `blocked` [types build]; exit 0 `pass` [] | the same |
| AC-1: a run line added | moves, exit 0 | the same |
| AC-2: committed with no run line | moves (red) | refused, exit 1, `types` |
| AC-3: a run line and `--force` | 0 override lines | 0 |
| AC-4, 8: the same story set to DONE | 0 lines hold `CI run` (red) | 2 |
| AC-5: `check-boundaries.sh` | defined 0, expressions 1 and 1 (red) | 0, 0 and 0 |
| AC-6: old text, new text, each place | 1 and 0 (red) | 0 and 1 |

**Mutations, and what catches them.** Measured on the prototype, outside the
repository, against this story's 59 assertions; predictions for GREEN's code,
whose lines will differ. DV-1 is the one the story owes.

| Mutation | Caught by |
|---|---|
| the call out of `cmd_set` (DV-1) | 23 assertions, AC-1's first among them |
| a spike judged | one assertion: AC-4, 4 |
| the marker not asked for | one assertion: AC-4, 6 |
| the heading matched whole, not by its beginning | one assertion: (C-1)'s `unnamed` |
| the expressions made to mind case | one assertion: (C-1)'s two gates |
| the section read to the end of the file | 23, AC-1's control among them |
| ids joined with `,` | 2: AC-1's two gates, AC-3's second |
| ids not sorted | 3: the same two and (C-1)'s two gates |
| a story already DONE not judged | 2: AC-4, 9 |
| judged at every phase but PLANNED | 4: AC-4, 8 for RED, GREEN, GATES, REVIEW |
| the URL accepted only after the gate id | 3: AC-4, 10's two moves, (C-1)'s two gates |
| called before `deferred_check` | 2: AC-4, 11's first refusal line and its warnings |
| a pending line taken as enough | 15, AC-1's first among them |
| `unnamed` not said | 4: AC-4, 5 and (C-1)'s `unnamed` |

**Traps.**

- The suite's records are made in the order one gate, two gates, `pass`, so the
  fixture's `.claude/state/last-gate-run` says `pass` while every refusal is
  decided. Reading that stamp gives the wrong answer.
- `bgates` in `check-boundaries.sh` needs one id per line (block 3e-i reads it
  with `grep -qx`), and only this arm sets it.
- A tab in `IFS` collapses empty fields: C-1 leaves none empty, so keep it so.

**DV-1 and DV-2 are declined.** Both need the refusal in the tree, and in RED it
is not there. They belong to GATES. The figure for DV-1 above is from the
prototype and is not its result.

**C-4 checked against the tree** (2026-12-27): the list of callers holds, and
the counts of suites per changed file too (12, 14, 16, 13, 2). Two corrections
are added there, dated; neither needs an edit anywhere.

**What GREEN writes.** C-1 in `.claude/hooks/lib.sh`; C-2 in
`scripts/check-boundaries.sh`; C-3 with the header sentence in
`scripts/phase.sh`; C-5's two texts in `.claude/harness/procedure.md` and one in
`.claude/skills/quality-gates/SKILL.md`; C-7's numbers in
`.claude/tests/sigpipe.test.sh`; `.claude/harness/VERSION` 192. Not the floors:
they are at the final counts.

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

### Round 1 (2026-12-28, HEAD `639b87c`, base `8e3157d`)

What this change does: `phase.sh set <id> DONE` now refuses to close a story whose recorded gate run left a required gate BLOCKED while no line of the story holds that gate's id and a URL; `--force` turns the refusal into a warning. The reading of the record moved out of `check-boundaries.sh` block 3e into one function in `lib.sh`, `blocked_gate_verdicts`, which both scripts call. Three sentences in the procedure and the `quality-gates` skill now name `phase.sh` as what enforces the rule.

Load assumed: one person or agent closing one story at a time, and one pull request per CI run. Nothing here runs in a loop or under contention.

**Should fix:**

1. **The rewritten "blocked, but no gate named" arm of block 3e has no test** (`scripts/check-boundaries.sh:454-455`)
   - **What this is:** The `unnamed:*)` case in block 3e. It refuses a pull request whose gate record says `blocked` while no `BLOCKED` line in it names a gate.
   - **Problem:** No suite pins its message, and no `boundaries` fixture produces such a record. In a scratch fixture (a real `gates.sh` blocked record, its `BLOCKED` line removed, story at REVIEW) the script prints `FAIL  story T-1: the record says blocked but no BLOCKED line names a gate. Re-run 'bash scripts/gates.sh'.`. With the arm's pattern changed to `unnamedX:*)` that line is gone, and only the `ok    recorded gate result: blocked ...` line is left for the record. I did not run the 15-minute `boundaries` suite against that mutant. The claim that all 803 stay green rests on two greps: `names a gate` appears in no test file except `phase.test.sh` (which pins `phase.sh`'s own text), and `boundaries.test.sh` never removes a `BLOCKED` line.
   - **Fix:** Add one fixture and one whole-line assertion of that FAIL line to `.claude/tests/phase.test.sh`, running `scripts/check-boundaries.sh` in the fixture, and raise the `phase` floor by one in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`. It cannot go in `boundaries.test.sh`, because AC-5 says no assertion is added there. Earn it with `mutate.sh` on the `unnamed:*)` line.
   - **If we skip it:** A later edit that breaks this arm lets a pull request through with a blocked record that names no gate, and every suite stays green. The arm was just as untested before this story; the story rewrote it, and AC-5's "the lines it prints today" is not held for this one line.
   - **Route:** RED

What I checked, with no finding:

- **Block 3e equivalence.** I ran the old arm and the new arm side by side over 45 story files at REVIEW and at DONE (90 cases).
  - *Inputs:* plain, pending, run, two gates, duplicate ids, CRLF files, a prefixed heading, two sections, no trailing newline, a `###` inside the section, marker absent, `pass`, `fail`, two `result:` lines in both orders, a missing file, and ids holding `.`, `+`, `[`, `*`, `?`, `|`, `$`, `/`, a backslash, a leading `-`, a tab and non-ASCII.
  - *Result:* the `ok` and `problem` lines were the same in all 90.
  - *Differences, 14 cases over 7 files, none a line the script prints:* for an id with a tab or a glob character, `bgates` now holds the split or expanded ids where it held the raw text, and block 3e-i reads it. `gates.sh` writes ids followed by a space, so no real record reaches this. For an id that is an invalid expression (`[x`, `-v`), `grep`'s error appears on stderr twice, not once.
- **Shell behaviour.** Both scripts run `set -uo pipefail` without `-e`. `bgates` is initialised before the arm, and the loop runs in the current shell, so `problem` still counts. The names `kind`, `said` and `ran` are not read elsewhere in `check-boundaries.sh`. `check-sigpipe.sh` and `check-grep-count.sh` report 70 files and 0 findings.
- **GREEN's question about discarded stderr.** A story file that cannot be read is not reachable at that point: `cmd_set` has already died on `[ -f "$file" ]` and read the frontmatter from it. `deferred_check` has the same shape. An invalid-expression id fails closed (`unsaid`, `norun`, refused).
- **Mixed copies.** A new `phase.sh` with the `lib.sh` of `8e3157d` closes a blocked story silently, because "command not found" is discarded (reproduced: `ZZ-1 -> DONE`). `refresh-harness.sh` replaces `scripts/` and `.claude/hooks/` together, so only a hand copy gets there. I do not count it as a finding.
- **`phase.sh` on hand fixtures.** Refused as C-3 words it for a plain record, a CRLF story file, type `chore`, a `(required by story ...)` record and lowercase `done`.
- **Callers.** No workflow and no other script runs `set <id> DONE`. `plan.test.sh` and `refresh.test.sh` each do once, with no blocked record. No other text says `check-boundaries.sh` refuses DONE for this rule.
- **Real tree.** `blocked_gate_verdicts` over all 177 story files prints nothing. `check-boundaries.sh 8e3157d` in the clone fails only on the story being at GATES.
- **The three sentences.** Each is true of the code as built.
- **PO-1 to PO-10.** None produces an outcome the notes do not already state.

Everything above was run in a scratch clone under `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h177-review`; nothing was written, run or set in `D:\agentic-dev-harness`, and nothing I started is still running. The two scripts behind the measurements are `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h177-review\eq\eq.sh` (the 90-case comparison) and `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h177-review\unnamed.sh` (finding 1's fixture).

Not checked: the `boundaries` suite against the mutant in finding 1 (grep evidence only, as stated); `phase.sh` on macOS or Linux.

Verdict: Ship.

**Outcome, orchestrator:** finding 1 (a Should fix, route RED) is declined for
this story and proposed as a follow-up (`## Notes`, F-3): the arm was as
untested before, the reviewer compared old and new arm over 90 cases and every
printed line was the same, and the verdict is Ship. No `GATES` or `AMEND`
finding. `classify.sh` on the paths of its Fix: all three `harness`.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-28T05:45:24Z
    commit: 9c6c6e5 (working tree had uncommitted changes)
    tree:   76e6420406b95dd335d8a36d198ff14c2964f86e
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

- Planned 2026-12-27 by a `lead-po` dispatch on the PLANNED row
  (planned model `fable`; resolved Fable 5.2, `claude-fable-5-2`; no
  override was stated in the dispatch), against main at `8e3157d`
  (release 191), with no story active and HARNESS-177 checked free
  twice (no file, no branch). It is HARNESS-176's follow-up F-1, asked
  for by the user on 2026-12-27.
- **`depends_on: [HARNESS-176]`** is true ordering, not a collision:
  the check this one stands beside in `cmd_set`, the order of the two
  (AC-4, 11) and the suite's helpers were built there. It is DONE.
- **Type `feature`.** `phase.sh` gains a refusal it never had; nothing
  that worked is broken. HARNESS-163 and HARNESS-176, the two refusals
  added to `phase.sh set` before it, were typed the same way. Not a
  `fix`: the rule itself judges a pull request as it always did, and
  what is wrong today is a sentence in the procedure about who runs it.
- **One cycle, not two.** One behaviour: closing a story is refused
  while a gate of it has run nowhere. The move to `lib.sh` is about
  twenty lines with no behaviour of its own, held by 803 assertions
  nobody edits; the three sentences are one clause each. Ten files are
  written, of which four are bookkeeping (two floors files, `VERSION`,
  three addresses in `sigpipe.test.sh`). It is smaller than
  HARNESS-176, which fitted one cycle. If RED finds otherwise, the cut
  is the move first, as a `chore`, and the refusal after; I do not
  expect it.

**PO decisions, each for the user to overrule.**

- **PO-1. One reading, in `.claude/hooks/lib.sh`, printing verdicts;
  each caller words its own lines.** The user's decision for
  HARNESS-176 (one shared reading, not a second copy), applied to the
  second rule. `check-boundaries.sh`'s lines are written for a pull
  request and stay there; `phase.sh` has its own three.
- **PO-2. The reading is moved, not tightened.** What counts as a run
  line is exactly what block 3e counts today (Q-1 puts the other
  choice to the user).
- **PO-3. Only the story file is read.** Not the machine-local gate
  stamp, which on main after a merge is absent or describes another
  run; not the tree; not the network. The Contract says what that
  leaves unchecked.
- **PO-4. Only the rule that binds at DONE alone.** A record with no
  marker, or one that says `fail`, is refused on the pull request at
  REVIEW and could not have merged through it; `phase.sh` does not
  repeat those, and such a story moves (AC-4, 6 and 7).
- **PO-5. A record that says blocked and names no gate stops the
  close.** No gate was judged, so closing would be closing it unread;
  block 3e refuses the same record. As HARNESS-176's PO-4. `--force`
  remains.
- **PO-6. The pending line is not asked for at DONE.** It is the
  decision that let the story reach REVIEW; block 3e asks for it there
  and only there.
- **PO-7. A spike is not judged**, as in block 3e, which asks no spike
  for a gate record.
- **PO-8. After HARNESS-176's check, one refusal at a time.** Where
  both would stop the close the deferred-verifications refusal is
  printed alone and this one is met on the next run; with `--force`
  both warnings print, in that order. Printing both refusals at once
  would need the two checks to stop being two `die`s.
- **PO-9. The three sentences name `phase.sh`, inside the size
  bounds.** The procedure loses 16 bytes in all and the skill gains 3.
  The REVIEW → DONE sentence keeps its last five words because the
  `procedure` suite finds a paragraph by them.
- **PO-10. The fixtures' records are written by `gates.sh`**, not
  typed (C-6): the reading is three expressions over that script's
  output, and a typed record would agree with the test's author.

**Question returned to the user (2026-12-27).** The criteria and the
Contract are written for the recommended answer. Record the answer
here before the story leaves PLANNED.

- **Q-1 (answered below). Should what counts as "the CI run quoted" be tightened
  in this story?** Today, on the pull request and so here: any line of
  the file holding the gate id and `http://` or `https://`. Measured
  with real blocked records, each of these alone closes the story:
  the pending line itself when it has a link in it (`types pending CI,
  see https://example.com/policy for why`); a line where the id is
  part of another word (`the prototypes page is at
  https://example.com`); a line inside an HTML comment. (i) Keep the
  reading as it is and move it. Recommended: this story's subject is
  who runs the rule, the user's decision for HARNESS-176 was one shared
  reading, and a tighter rule changes what every consumer's pull
  request accepts, which deserves criteria and controls of its own
  (F-1). (ii) Tighten it here. **Under (ii):** C-1's fourth field gets
  a new definition (for example: a line of `## Notes`, outside a
  comment, the id as a whole word, a URL, and not the pending line),
  AC-4 gains a refused clause per case above, `boundaries.test.sh`
  joins the files written with new assertions and a raised floor,
  AC-5's "no assertion edited" stays but its count moves, and block
  3e's DONE message is reworded to say where the line must be.

**Follow-ups proposed, not created (this dispatch writes one file).**

- **F-1. Tighten what counts as a run line, and as a pending line.**
  The three cases under Q-1, for both expressions of the reading. One
  function to change once this story has moved it.
- **F-2. `scripts/gates.sh` tells the reader to quote the CI log "in
  ## Gate results"** (lines 1456 to 1457, printed after a blocked
  run). The procedure and the `quality-gates` skill say `## Notes`,
  and `gates.sh` rewrites `## Gate results` on every full run, so a
  line put there is lost. The reading accepts a line anywhere, which
  is why nothing fails. Not measured further: `gates.test.sh` may pin
  the text, and `sigpipe.test.sh` pins line numbers of `gates.sh`.

**What was measured at planning, and how (2026-12-27).** All of it in
three scratch clones of `8e3157d` outside the repository; in the tree
nothing was written but this file, and no gate and no self-test was
run in it.

- *The rule as it stands.* Read from `scripts/check-boundaries.sh`
  lines 425 to 483: the arm is reached only for a story that is not a `spike`,
  at REVIEW or DONE, whose `## Gate
  results` holds the marker and whose first `result:` begins
  `blocked`; the two `grep -qiE` are over the whole story file.
- *The reading over every story.* A prototype of C-1 over all 176
  story files: no line for any. 166 hold the marker, and the first
  `result:` of all 166 begins `pass (`.
- *Hand fixtures, each with a record the real `gates.sh` wrote* (C-6's
  `project.conf`, on the story's branch), against a prototype of C-3:

  | Fixture | Verdict line | `set <id> DONE` |
  |---|---|---|
  | a pending line only | `gate types pending norun` | refused, exit 1 |
  | the same, set to REVIEW | | `-> REVIEW` |
  | the same, `--force` | | the warning, then `-> DONE` |
  | a pending line and a run line | `gate types pending run` | `-> DONE` |
  | type `spike`, a pending line only | `gate types pending norun` | `-> DONE` |
  | the pending line has a link in it | `gate types pending run` | `-> DONE` |
  | `the prototypes page is at https://example.com` | `gate types unsaid run` | `-> DONE` |
  | `<!-- types https://x -->` | `gate types unsaid run` | `-> DONE` |
  | the `BLOCKED` line taken out | `unnamed` | refused, exit 1 |
  | the marker line taken out | (nothing) | `-> DONE` |

- *`gates.sh` records on the story's branch only.* The first attempt
  ran it on the fixture's default branch: exit 1, `(not recorded: the
  checkout is on 'master' but story A-1 belongs on
  'story/A-1-fixture'; check out 'story/A-1-fixture' and run again)`,
  and an empty section.
- *The suites, in clones with the prototype.* `phase`: 217 passed, 0
  failed, 2 m 13 s, no assertion edited. `sigpipe`: 90 passed, 1
  failed, the "C-5 freshness" assertion. `check-sigpipe.sh` and
  `check-grep-count.sh`: 70 files, 0 findings. `boundaries` with the
  arm rewritten over `blocked_gate_verdicts`: 803 passed, 0 failed, no
  assertion edited.
- *DV-2's three runs*, with the prototype, in a clone: the results in
  that entry's last paragraph.
- *The sentences.* Counted with `grep -c`: each old needle once in its
  file. Byte counts with `wc -c` on the old and new clause.
- **The prototype is not the implementation.** Its `<how>` texts were
  placeholders and its `<what>` an earlier wording; GREEN writes its
  own from the Contract.
- **The numbers are a snapshot.** Nothing asserts them; a suite that
  counted the real backlog would go stale with the next story.

**This story's own close.** Its record will say `pass` (every gate is
unconfigured here), so the new refusal prints nothing for it; DV-1 and
DV-2 each need their own result under their own heading before
`bash scripts/phase.sh set HARNESS-177 DONE`, which HARNESS-176's
check reads.

**The answer to Q-1 (2026-12-27): (i), by the user** ("Keep it as is"). The reading is moved and not tightened: every clause marked **[Q-1]** stands as written, and the texts for (ii) are not used. F-1 stays a proposal. No question is open.

**PLANNED → RED (2026-12-27).** No second PLANNED dispatch: the one above was made the same day against `8e3157d`, which is still main's tip, and covered the checklist (criteria, contract, callers, deferred verifications). The gate that would fail: none is configured in this repository, so the `phase` and `boundaries` suites are the evidence and CI runs both on the pull request. No epic, so no done-when.

**RED checked by the orchestrator (2026-12-27).** All three attested runs `fresh` on tree 427f2e0b7af69d53c90640f62366264265d24bb9, none run again: `phase` exit 1, 242 passed, 34 failed (below its floor of 276 until GREEN); `floors` exit 0; `gates.sh --fast` exit 0 with nothing configured. The whole test diff was read, and the log: 23 fail because the story closes or no warning is printed, 4 for the function not yet in `lib.sh`, 1 for the expressions still in `check-boundaries.sh`, 6 for the old texts. No older assertion fails. `check-sigpipe.sh` and `check-grep-count.sh` 0 findings; `mutate.sh --check` clean.

**GREEN, checked by the orchestrator (2026-12-27).** I read the whole diff
against C-1 to C-5, C-7 and C-8. The five messages of block 3e are unchanged,
`bgates` is still set only by its blocked arm, and the section goes through
pipes only. `attest.sh check` is `fresh` with `exit: 0` for all four runs, on
tree `2d226038597c`, so none was run again by me: `phase` 276, `boundaries`
803, `sigpipe` 91, `rules-trim` 261, `procedure` 830, `lib` 356, `floors` 9, 0
failed; `gates.sh` passes with nothing configured, so the suites are the
evidence. `check-sigpipe.sh` and `check-grep-count.sh`: 70 files, 0 findings.
Block 3e's arm is 3 lines shorter, so C-7's numbers are 468, 705 and 503.
Every control in the handoff's table has its expected value.

- For the diff review: `pending_ci_check` discards the reading's stderr, as
  `deferred_check` does. A story file that cannot be read gives no verdict, so
  this check would not stop that close. C-1 fixes the status at 0 and names no
  verdict for that case.
- `.claude/tests/sigpipe.test.sh` line 1178 still says "the 483 matcher"; it is
  at 429. Old, outside C-7, left (HARNESS-176's review, finding 3).

**GATES (2026-12-28).** DV-1 and DV-2 passed; their output is in
`## Deferred verifications`. One mutation of the handoff's table, the
predicted single catch, in a throwaway clone at `5bc8c8f`: with the line that
exempts a spike out of `pending_ci_check`, `phase` went to 275 passed, 1
failed, `HARNESS-177 AC-4, 4: a spike with the blocked record: it moves`, and
the file was restored. `mutate.sh --check` is clean. The working tree is back on
the tree of GREEN's `phase` run (276 passed), whose record is `fresh`.

- GATES (2026-12-28): GREEN's full gate run stands, tree 76e6420406b9; not run again.

- Self-test left to CI at GATES → REVIEW (2026-12-28): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- **F-3 (follow-up, from the diff review, round 1, finding 1).** No suite pins
  block 3e's line for a record that says blocked and names no gate
  (`the record says blocked but no BLOCKED line names a gate`). One fixture and
  one whole-line assertion, earned with one mutation; it sits well with
  HARNESS-176's two review findings on untested cases of the same kind.
- selftest-windows (2026-12-28): success on ce7cf72, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52242486029, 33m25s, `38 harness suite(s) passed.`
