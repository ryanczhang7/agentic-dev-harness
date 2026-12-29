---
id: HARNESS-182
title: An empty or cut-short paths.conf must not silently turn off the test freeze
slug: an-empty-or-cut-short-paths-conf-must-no
epic: 
type: fix
status: in-progress
phase: GREEN
branch: story/HARNESS-182-an-empty-or-cut-short-paths-conf-must-no
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/hooks/phase-guard.sh, scripts/doctor.sh, README.md, .claude/harness/VERSION, .claude/tests/phase-guard.test.sh, .claude/tests/doctor.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh] # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance. It closes HARNESS-162's follow-up (b), diff
review finding 3, which the user asked for on 2026-12-29: "An empty or
cut-short paths.conf must not silently turn off the test freeze".

`.claude/harness/paths.conf` says which paths are tests. The phase guard checks
only that the file is there (`.claude/hooks/phase-guard.sh`, lines 139 and
190). `classify` (`.claude/hooks/lib.sh`) answers `source` for a path no rule
matches, so with the rules gone every test file is `source`, and in GREEN and
GATES, the phases that freeze tests, it may be written. Nothing says so, and
`scripts/doctor.sh` (line 332) prints `ok` for the damaged file.

**Reproduced 2026-12-29, at `25bcaa1`, release 196**, live guard, a fixture
from `_lib.sh` with a story in GREEN. The write is to `tests/a.test.ts`, by
Write and by a Bash redirect; both gave the same answer in every row.

| `paths.conf` | Test write |
|---|---|
| as shipped | denied |
| zero bytes | allowed, silent |
| first 300 bytes | allowed, silent |
| garbage | allowed, silent |
| cut just before the first `test` rule | allowed, silent |
| cut after the second `test` rule | denied, but 19 of 21 `test` rules are gone |
| every `test` rule removed | allowed, silent |

**What fails if this breaks:** no gate; all of them are unconfigured here. The
`phase-guard` and `doctor` suites are the evidence, and CI runs both on the
pull request. `required_gates` stays empty.

## Acceptance criteria

Terms. **Refused** is HARNESS-162's answer, unchanged: exit 2, stdout empty,
stderr the one line `phase-guard: could not load <file>, so this call was not
judged and is refused. ...` (the suite's `h162_refused`). **Denied** is the
ordinary phase-lock denial (`h162_denied`). **Silent** is exit 0 with both
streams empty (`h162_silent`). **Whole** means the file holds at least one rule
of category `test` and the rule `docs | **/*.md`; anything else is **damaged**.

- **AC-1 (a damaged file is refused)** — Given a story in GREEN and a damaged
  `.claude/harness/paths.conf`, when a Write to `tests/a.test.ts` or a Bash
  redirect to it is judged, then it is refused, naming
  `.claude/harness/paths.conf`. Damaged is each of: zero bytes; the shipped
  file's first 300 bytes; text that holds no rule; the shipped file cut just
  before its first `test` rule; cut after its second `test` rule; cut inside
  its last rule (`docs | **/*.m`); without its `test` rules; as UTF-16. A Write
  to `src/a.ts`, legal in GREEN, is refused too with the zero-byte file.
  *Today:* silent, or an ordinary denial where a surviving rule still matches.
- **AC-2 (control: a whole file is judged as before)** — Given the same story
  and each of these, when the same two writes are judged, then the write to
  `tests/a.test.ts` is denied and a Write to `src/a.ts` is silent: the shipped
  file; the shipped file with CRLF line endings; cut directly after the last
  character of its last rule; with a rule appended below its last one; with
  that rule spelled `docs|**/*.md`; and with `docs | **/*.md` standing above
  the `test` rules instead of last, which is the layout before release 162.
- **AC-3 (control: nothing else is newly refused)** — Given a zero-byte
  `paths.conf`, then each of these is silent, with `HARNESS_GUARD_NO_FASTPATH`
  unset and set to 1: a Write to `tests/a.test.ts` with no story active in any
  worktree; the same Write with this tree idle and a story active in another
  worktree; with a story in GREEN here, a Bash `git status`, a Bash
  `git checkout -- .claude/harness/paths.conf`, and a Write to a path outside
  the repository.
- **AC-4 (another worktree's file)** — Given a linked worktree B with a story
  in GREEN and a zero-byte `paths.conf`, when a Write to B's `tests/a.test.ts`
  is judged from this tree, then it is refused, naming B's file by its full
  path. *Control:* with B idle, the same Write is silent; and with B's file
  whole and this tree idle with a zero-byte file, it is denied by B's story.
- **AC-5 (doctor names it)** — Given a project with one configured gate, when
  `bash scripts/doctor.sh` runs, then for a zero-byte, 300-byte or UTF-16
  `paths.conf` it prints C-4's `BROKEN` row and its two lines in place of the
  `ok` row, counts it (`1 thing(s) missing.`) and exits 1. For a whole file
  whose last rule is not `docs | **/*.md` it prints the `ok` row with C-4's
  note under it and exits 0. *Control:* for the shipped file, also with CRLF,
  it prints the `ok` row with no note, and exits 0.

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says. Line numbers are as of `25bcaa1`.

**Writes:** `.claude/hooks/phase-guard.sh`, `scripts/doctor.sh`, `README.md`, `.claude/harness/VERSION`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`

Not written: `.claude/harness/paths.conf`, `.claude/hooks/lib.sh`,
`scripts/refresh-harness.sh`, `CLAUDE.md`, `.claude/tests/_lib.sh`.

**C-1. Who writes what.** RED (test-developer): the four files under
`.claude/tests/`. GREEN (feature-developer): the other four.

**C-2. How a cut is recognised, and what that misses.** The end marker is one
the file already has. Since release 162 (HARNESS-144) `docs | **/*.md` is its
last rule, and the refresh tells consumers to keep their own rules above it.
A file cut short in that layout has lost it. No new line is asked of anyone.

The rule must be *present*, not last, and a `test` rule must be present too.
Measured, cutting each file after every one of its bytes:

| File | Cuts | Refused | Accepted, a `test` rule lost | Accepted, only other rules lost | Accepted, no rule lost |
|---|---|---|---|---|---|
| shipped | 9370 | 9325 | 0 | 0 | 45 |
| a consumer's, new layout | 10345 | 10300 | 0 | 0 | 45 |
| four consumers', older layout | 32319 | 18357 | 10456 | 3370 | 136 |

- *Caught:* in today's layout, every cut that loses any rule, mid-line or at a
  line boundary; empty and garbled files; UTF-16; and in every layout, a file
  with no `test` rule at all.
- *Not caught:* in the older layout, a cut that keeps the first `test` rule. The
  freeze is then partly on. Doctor's note (C-4) says so and says what to move.
  In any layout: rules lost from the middle, a wrong glob, or rules appended
  below the last one and then cut off.
- *Why not "it must be the last rule".* That closes the older layout too, but
  four of the five consumer copies on this machine have 44 to 57 rules below
  it. Each would have every write refused in its first story after a refresh.
  A new end marker, a count or a checksum would refuse all five. Q-1.

**C-3. The guard (GREEN).** A function in `phase-guard.sh`, builtins only,
bash 3.2-safe, and one call in `judge_path`, after its `rel` tests and before
`classify`. The version measured:

    rules_whole() {
      local s="" b=$'(^|\n)[ \t]*' e=$'[ \t\r]*(\n|$)' t d
      { IFS= read -r -d '' s < "$1"; } 2>/dev/null
      t="${b}test"$'[ \t]*\\|[ \t]*[^ \t\r\n]'
      d="${b}docs"$'[ \t]*\\|[ \t]*\\*\\*/\\*\\.md'"$e"
      [[ $s =~ $t ]] && [[ $s =~ $d ]]
    }

    [ "$PHASE" = IDLE ] || rules_whole "$HARNESS_DIR/paths.conf" \
      || could_not_load "${JUDGED_IN:+$JUDGED_IN/}.claude/harness/paths.conf"

- *Why there and not at lines 139 and 190.* Those run before the fast path, so
  every Bash call would pay for the read and `git status` would be refused. In
  `judge_path` only a call with a target inside a repository and a story active
  asks. That covers both sites with one call, gives one answer with the fast
  path on or off, and leaves `git checkout -- .claude/harness/paths.conf` and
  `bash scripts/doctor.sh` working inside the session. Lines 139 and 190 stay:
  a *missing* file is refused for every call, as HARNESS-162 pins.
- *`could_not_load`'s text is not changed.* It names the file and sends the user
  to doctor, which now says what is wrong. A Write or Edit of `paths.conf`
  itself is refused like any other; the way out is `git checkout`, the user's
  own editor, or HARNESS-162's `disableAllHooks`.
- *`could_not_load` must run in the main shell.* `judge_path` does today: its
  loop reads a here-string. Keep it so.
- *`read -d ''`, not `$(<file)` or `read -N`.* Those are faster but drop NULs,
  so a UTF-16 file (what `>` writes in Windows PowerShell 5.1) reads as whole
  while `classify`'s `awk` matches none of its rules. `read -d ''` stops at the
  first NUL.
- *Cost.* No process. About 13 ms per judged target on this host, where such a
  call takes about 400 ms; 0 on the fast path. No need to cache it.
- *Another mechanism is free to the developer* if the criteria hold, no process
  is added (`spawns`) and no `guard-equiv` golden changes.

**C-4. Doctor (GREEN).** In the loop at line 332, for `paths.conf` only. The
damaged file, counted once, in place of the `ok` row:

      BROKEN   .claude/harness/paths.conf is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
                   until it does, the phase guard refuses every write while a story is active; restore it with
                   git checkout -- .claude/harness/paths.conf, or add the missing rule

The whole file whose last rule is another one, under the `ok` row, not counted:

      ok       .claude/harness/paths.conf
                   its last rule is not `docs | **/*.md`, so a cut among the rules below that one is not noticed: move that rule to the end

Each row starts with two spaces and each continuation line with fifteen, as the
settings row does. `MISSING` is unchanged. Doctor cannot load `lib.sh` and must
not depend on the guard, so it carries a copy of `rules_whole`, as it does of
`guard_alive_reading`; a comment on each says to change both. The new lines go
below line 159: `sigpipe.test.sh` pins `doctor.sh:139` and `:159`. With no
command in `project.conf` doctor exits 0 whatever it counted (HARNESS-162,
DV-4); that is why AC-5's fixture has a gate.

**C-5. README (GREEN).** "When the guard cannot run", the last bullet, becomes:

    - `phase-guard: could not load ...`: the message names the file, in the tree
      it belongs to. Restore that file; the rest is the same. A `paths.conf` that
      is there but empty or cut short is refused with the same words, for writes
      only and only while a story is active;
      `git checkout -- .claude/harness/paths.conf` puts the committed copy back.

`settings.test.sh` pins phrases of that passage, none of them removed here.
`CLAUDE.md` already covers the refusal by its first words.

**C-6. Existing consumers.** `paths.conf` is a file the refresh leaves to the
project. All five copies on this machine are whole by this rule, so none is
refused after a refresh. A project that deleted `docs | **/*.md`, or has no
`test` rule, is refused at the first write of its next story, and doctor, which
the refresh tells the user to run, names it first. The refresh script is not
changed: the copy that runs is the project's *old* one, so a warning added to it
would first be printed one refresh too late.

**C-7. Callers.** No export changes its signature. Fixtures that write a
`paths.conf` of their own, each checked against C-2:

| Suite | What it writes | Effect |
|---|---|---|
| `_lib.sh` `make_fixture` | a copy of the shipped file | whole |
| `phase-guard` 1278, `classify` 152, 252, 268, 287, `spawns` 427, `lib` 1210 | the shipped file with lines appended | whole |
| `proven-tree` 502 | the shipped file with a rule put first | whole |
| `sigpipe` 958, 970 | two rules, and 75,001 | damaged, read by `classify.sh` only |
| `refresh` 44, 90 | one word | damaged, no guard or doctor runs on it |
| `phase-guard`, `proven-tree`, `selftest-needed` | the file removed | the existing missing-file path |
| `classify` 431, `attest` 389 | the shipped file with a rule put above its last one; a plain copy | whole |

Amended in RED: the last row was missing. The other rows' line numbers and
effects were checked against the tree and hold.

**C-8. The tests (RED).** In `phase-guard.test.sh`, after HARNESS-162's block,
in fixtures of this story's own, with its helpers (`h162_run`, `h162_refused`,
`h162_denied`, `h162_silent`). In `doctor.test.sh`, a `make_project_fixture`
with a gate. Build the cuts from the shipped file by content, not by line
number, and check each premise (that the cut file does or does not hold the
rule). Never touch the live `paths.conf`, guard or doctor.
AC-3's other-worktree case needs a story active in that worktree: without one
the guard exits at line 138 and the case shows nothing.

**C-9. Oracle partition.** All five criteria are mechanical. The refusal's text
is settled by HARNESS-162: read it out of the suite's helper. Doctor's three
texts are settled by C-4. Invent nothing.

**C-10. What passes on arrival.** All of AC-2 and AC-3, AC-4's controls, and
AC-5's control. RED says so in the handoff and names DV-3 as what earns them.

**C-11. Floors and VERSION.** `phase-guard` 544 and `doctor` 316 rise by what
RED adds, in `floors.conf` (with a paragraph in HARNESS-181's form) and in
`floors.test.sh`. Both suites sit below their floor until GREEN. `VERSION` goes
from `196 (2026-12-29)` to `197 (<date of GREEN>)` in GREEN.

**C-12. What to run.** RED: `phase-guard`, `doctor` and `floors` through
`scripts/attest.sh`, then `bash scripts/gates.sh --fast`. GREEN: those, plus
`guard-equiv`, `spawns`, `settings` and `sigpipe`, then what
`bash scripts/selftest-needed.sh --suites` names, and the full
`bash scripts/gates.sh`.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the defect put back,
DV-2 the probe against a real line of the tree, DV-3 earns what passes on
arrival. **All three run in a throwaway clone, never in the working tree:** a
mutated guard or `paths.conf` there would judge the session that runs it. Each
result goes inside its own entry as a fence or a four-space block.

**DV-1. The defect put back.** With `rules_whole` answering yes to everything,
every AC-1 assertion on a damaged file and AC-4's refusal **must** fail, and no
control of AC-2, AC-3 or AC-4. RED cannot run it: the function does not exist
yet. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/phase-guard.sh 's/^rules_whole() {$/rules_whole() { return 0/' -- bash scripts/selftest.sh phase-guard`

**DV-2. A real line of the tree.** With the real `docs | **/*.md` line deleted
from the clone's own `paths.conf` and a story in GREEN there, the clone's guard
**must** refuse a Write to `tests/a.test.ts` with exit 2, and deny it with exit 0
when the line is back. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/paths.conf '/^docs | \*\*\/\*\.md$/d' -- <the clone's guard on that Write, its exit status printed>`
Run at planning on the prototype: exit 2 with the line gone, the ordinary denial
with it there.

**DV-3. The controls earned.** (a) With the guard refusing every call that gets
past `lib.sh`, every assertion of AC-2 and AC-3 and both controls of AC-4
**must** fail. (b) With doctor's `rules_whole` answering no to everything,
AC-5's control **must** fail. Many older assertions fail with them; paste only
this story's. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/phase-guard.sh 's/^load_state$/load_state; could_not_load .claude\/harness\/paths.conf/' -- bash scripts/selftest.sh phase-guard`
`bash scripts/mutate.sh scripts/doctor.sh 's/^rules_whole() {$/rules_whole() { return 1/' -- bash scripts/selftest.sh doctor`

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

Planned by `bash scripts/plan.sh write HARNESS-182` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-29): `lead-po` on `opus` by explicit override, at the user's request ("use opus"), a departure from the plan (`fable`). Resolved Opus 5.6 (`claude-opus-5-6`), as this dispatch itself reports. What it changes: the contract comes from the same model that is planned for RED, GREEN and GATES, so a wrong call in C-2 or C-3 is less likely to be caught by a different reader before DIFF-REVIEW. The request names this dispatch only; the DIFF-REVIEW, REVIEW and ADJUDICATE rows stay on `fable` unless the user says otherwise.
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion, C-2 or C-3 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way. Verdict: open.
- RED (2026-12-29): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the test diff and checked its four attested runs: all `fresh`, none run again.
- GREEN (2026-12-29): `feature-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the diff and checked its five attested runs: all `fresh`, exit 0, none run again.
- Oracle partition, for the RED brief: all five criteria mechanical (Contract C-9).

## Out of scope

- **The other readers of `paths.conf`** (F-1): `selftest-needed.sh`,
  `proven-tree.sh`, `check-boundaries.sh`, `gates.sh`, `plan.sh`, `classify.sh`.
- **A missing `paths.conf`.** HARNESS-162's behaviour and words stay.
- **Damage that keeps both rules** (C-2, "Not caught"), and any check that a
  rule's glob is right.
- **Moving a consumer's rules, or any change to the refresh** (C-6).
- **Doctor's exit 0 when `project.conf` has no command**, and the rest of
  HARNESS-162's follow-up (a).
- **`phases.conf` and `project.conf`** cut short.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All mechanical (C-9), at the level of the script: the live guard and doctor run
on fixtures whose `paths.conf` is made from the shipped one by content.

| Suite | Assertions | What they judge | Covers |
|---|---|---|---|
| `phase-guard` | 2 | what each made file holds, read by a parser of the test's own | premises |
| `phase-guard` | 17 | eight damaged files, a Write and a Bash redirect to `tests/a.test.ts`; a Write to `src/a.ts` with zero bytes | AC-1 |
| `phase-guard` | 18 | six whole files, the same two writes denied, a Write to `src/a.ts` silent | AC-2 |
| `phase-guard` | 10 | five calls with a zero-byte file, `HARNESS_GUARD_NO_FASTPATH` unset and 1 | AC-3 |
| `phase-guard` | 3 | a write into worktree B: refused by B's file, and the two controls | AC-4 |
| `doctor` | 1 | sizes, NULs and last rules of the made files | premise |
| `doctor` | 7 | the whole of `paths.conf`'s place in the output, the count and the exit status: three damaged files, two whole ones with another last rule, two controls | AC-5 |

## Handoff: RED -> GREEN

**Commands.** The first two are red now and must be green; the others are green
and must stay so.

    bash scripts/attest.sh -- bash scripts/selftest.sh phase-guard
    bash scripts/attest.sh -- bash scripts/selftest.sh doctor
    bash scripts/attest.sh -- bash scripts/selftest.sh floors
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

**Records (RED, one tree, `c25faaeb`), Windows, local.** Logs are under
`.claude/state/attest-logs/`.

| Run | Exit | Counts | `last:` | Log |
|---|---|---|---|---|
| `phase-guard` | 1 | 576 passed, 18 failed | `1 of 1 harness suite(s) FAILED.` | `20261229T220737Z.310.log` |
| `doctor` | 1 | 319 passed, 5 failed | `1 of 1 harness suite(s) FAILED.` | `20261229T221137Z.18799.log` |
| `floors` | 0 | 9 passed, 0 failed | `1 harness suite(s) passed.` | `20261229T221344Z.26773.log` |
| `gates.sh --fast` | 0 | 0 ran, 5 unconfigured | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20261229T221350Z.27150.log` |

No gate is configured here, so the green `--fast` says nothing about the tests.
Also run plainly on that tree: `sigpipe` 91, `grep-count` 38, `shipped-docs` 27,
none failed.

**The failures.** `phase-guard`, every one of them, by title (the text after the
prefix `HARNESS-182 `):

    AC-1: zero bytes: a Write to tests/a.test.ts is refused, naming the file
    AC-1: zero bytes: a Bash redirect to tests/a.test.ts is refused, naming the file
      (the same two for each of: the first 300 bytes; text that holds no rule;
       cut just before the first test rule; cut after the second test rule;
       cut inside the last rule; without its test rules; as UTF-16)
    AC-1: zero bytes: a Write to src/a.ts, legal in GREEN, is refused too
    AC-4: B in GREEN with a zero-byte paths.conf: a Write to B's test is refused, naming B's file

One whole (the refusal's line cut here):

    FAIL HARNESS-182 AC-1: zero bytes: a Write to tests/a.test.ts is refused, naming the file
         expected: exit 2
         stdout []
         stderr [phase-guard: could not load .claude/harness/paths.conf, so this call was not judged and is refused. Do not retry it ...
         ]
         actual:   exit 0
         stdout []
         stderr []

`doctor`, all five:

    AC-5: zero bytes: the BROKEN row and its two lines, no ok row, counted, exit 1
    AC-5: the first 300 bytes: the BROKEN row and its two lines, no ok row, counted, exit 1
    AC-5: as UTF-16: the BROKEN row and its two lines, no ok row, counted, exit 1
    AC-5: a rule appended below the last one: the ok row and the note, not counted, exit 0
    AC-5: the last rule standing above the test rules: the ok row and the note, not counted, exit 0

    FAIL HARNESS-182 AC-5: zero bytes: the BROKEN row and its two lines, no ok row, counted, exit 1
         expected:   BROKEN   .claude/harness/paths.conf is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
                        until it does, the phase guard refuses every write while a story is active; restore it with
                        git checkout -- .claude/harness/paths.conf, or add the missing rule
         counted 1, exit 1
         actual:     ok       .claude/harness/paths.conf
         counted 0, exit 0

**Why this is the right failure.** The guard lets the write to a frozen test go
ahead without a word, and doctor says `ok`: the defect in Context. For the files
cut after the second `test` rule and inside the last rule the guard gives an
ordinary denial instead (exit 0, the decision on stdout), as AC-1's *Today* says.
Nothing older fails; the two `below the floor` lines are C-11's.

**Files touched:** `.claude/tests/phase-guard.test.sh` (one block at the end),
`.claude/tests/doctor.test.sh` (the same), `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh` (`phase-guard` 594, `doctor` 324), and this story.

**What the tests pin.** Nothing is imported. The guard: exit status, stdout and
stderr whole, with HARNESS-162's line, naming `.claude/harness/paths.conf` for
this tree and `<B>/.claude/harness/paths.conf` for a linked one. Doctor: C-4's
texts whole, with their leading spaces; `paths.conf`'s rows between the
`.claude/hooks/lib.sh` row and the `.claude/harness/phases.conf` row; exactly one
`1 thing(s) missing.` line or none; the exit status.

**What they do not.** The function, its name and its place, subject to C-3; but
DV-1 and DV-3 (b) need a line that is exactly `rules_whole() {` in each script,
and DV-3 (a) the guard's line `load_state`. No test covers: the cost (`spawns`
does); a missing file (HARNESS-162's tests); doctor's note when the last rule is
spelled `docs|**/*.md`. AC-2 calls that the same rule, so no note is the
consistent answer, but AC-5 does not ask for it.

**What passed on arrival**, 32 of this story's 50 in `phase-guard` and 3 of 8 in
`doctor`:

- all 18 of AC-2, all 10 of AC-3, AC-4's two controls and AC-5's two controls.
  They pin behaviour that must not change. DV-3 earns them.
- the three premises. They judge the fixtures and not the scripts, so no
  mutation of a script reaches them. The UTF-16 line of the first was seen red
  while it was written, when the test's parser took a word with NULs for a rule.

**Control values expected.** Claims until GATES measures them, but for the first
row, which was run in RED on a scratch clone with C-3 and C-4 built:

| Run | Expected |
|---|---|
| the contract built | `phase-guard: 594 passed, 0 failed`; `doctor: 324 passed, 0 failed` (both measured) |
| DV-1 | of this story's, 18 fail: AC-1's 17 and AC-4's refusal. No control |
| DV-3 (a) | of this story's, 31 fail: AC-2's 18, AC-3's 10, AC-4's 2 controls, and AC-4's refusal too, since the mutant names this tree's file and not B's. AC-1's 17 pass |
| DV-3 (b) | of this story's, 4 fail: AC-5's 2 controls and its 2 note cases. The 3 damaged files pass |

**DV-1, DV-2 and DV-3 are declined here.** GATES owns all three; none was run,
and no mutation was made in RED.

**For the implementer.**

- C-7's list was checked against the tree. Every row holds; two callers were
  missing (`classify` 431, `attest` 389), both whole, and a row was added.
- C-3's and C-4's mechanisms hold as written: the clone above used C-3's function
  and call word for word. `guard-equiv`, `spawns`, `settings` and `sigpipe` were
  not run on it; C-12 has GREEN run them.
- AC-4's idle control runs with this tree in GREEN. With both trees idle the
  guard leaves at line 138 and the case would show nothing.
- The suites ship to consumers, whose `paths.conf` may be in the older layout.
  There the tests' `shipped` file is that file with the rule moved last; here it
  is the shipped file unchanged.
- Timings, local, Windows: `phase-guard` 238 s and `doctor` 126 s for the whole
  suites; this story's blocks alone took about 16 s and 5 s. None from CI.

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

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-29T22:37:25Z
    commit: 9a5f876 (working tree had uncommitted changes)
    tree:   d40b4c2593d11c27b6b195a0ded6400799cc6242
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

**Planning record (2026-12-29).** `main` at `25bcaa1`, clean, no active story;
`HARNESS-182` was free. Type `fix`: AC-1, AC-4 and AC-5 reproduce the bug. One
cycle: one check, asked in two scripts, two suites. Not split.

**What was measured, and how.** Two throwaway clones of `25bcaa1` outside the
repository, one with C-3 and C-4 built as a prototype. Git Bash, bash 5.3.15,
Windows. The live files were not touched.

- *The defect:* Context's table. The same fixture with the prototype: every
  damaged row refused, `git status` silent, and the whole files of AC-2 judged
  as before.
- *Two worktrees:* on the prototype, every row of AC-4, and AC-3's idle cases.
- *Doctor:* release 196 prints a bare `ok` for zero bytes, 300 bytes and UTF-16;
  the prototype prints C-4's rows. On a fixture with one gate, the zero-byte
  file gives `1 thing(s) missing.` and exit 1; the shipped and older files, 0.
- *The cut table in C-2:* an `awk` model of the rule over every byte offset. The
  real function was run on the shipped file at every 37th byte and at each of
  the last 90, and accepts exactly the cuts from 9325 on, as the model does.
- *Existing suites on the prototype, no failure:* `phase-guard` 544,
  `guard-equiv` 453, `spawns` 211, `doctor` 316, `settings` 111, `sigpipe` 91.
- *DV-1, DV-2 and DV-3 (a)* did what they should on the prototype, against a
  probe script rather than a suite. *DV-3 (b)* was not run.

*Not measured.* bash 3.2, macOS, Linux; any other suite; the full self-test.

**Questions for the user, each with the answer this plan assumes.** Neither
blocks RED.

- **Q-1. What does a project's existing, older-layout `paths.conf` do?** Assumed:
  it goes on working, and doctor says its protection is partial and which line
  to move. The alternative, requiring `docs | **/*.md` to be last, catches every
  cut everywhere, but four of the five projects on this machine would have every
  write refused after a refresh until that one line is moved.
- **Q-2. With a damaged file, what is refused: writes, or everything?** Assumed:
  writes only, so Claude can still run doctor and `git checkout` the file. The
  alternative matches a missing file, where every call is refused: more
  uniform, and the repair is then possible only from the user's own terminal.

Both were put to the user in chat (2026-12-29) with their alternatives; the user
started the story without changing either, so both stand as assumed.

**Follow-ups, proposals only.**

- **F-1.** The other readers trust a damaged file too. Measured in a clone: with
  `lib.sh` changed, `selftest-needed.sh` answers `run`; with `paths.conf` also
  emptied and committed it answers `skip — no harness path among 2 changed
  path(s)`. `proven-tree.sh` has the same `[ -r ]` check and by reading would
  miss a changed manifest. Different scripts, different suites, and not the
  test freeze, so not here. If taken, `rules_whole` moves to `lib.sh`.

**GREEN record (2026-12-29).** C-3's function and call are built word for word,
C-4's texts and C-5's bullet as written, `VERSION` 197. No departure.

- *Handoff's "contract built" row confirmed on the shipped scripts:*
  `phase-guard` 594 passed, 0 failed; `doctor` 324 passed, 0 failed. This
  confirms the controls pass, not that they can fail: that is DV-1 and DV-3's,
  not run here.
- *Attested on tree `807c2260`, exit 0:* those two, `floors` 9, `guard-equiv`
  453, and the full `gates.sh` (0 ran, 7 unconfigured: it says nothing about the
  code). *Plain, same files:* `spawns` 211, `settings` 111, `sigpipe` 91,
  `grep-count` 38, `shipped-docs` 27, none failed.
- *Not run locally, left to CI on the pull request:* the rest of
  `selftest-needed.sh --suites`: `ci-local`, `gates`, `lib`, `phase`, `refresh`,
  `security-audit`, `selftest-needed`, `story`, `worktree`.
- *Doctor's last rule* is read by a second function, `docs_rule_last`, as
  `classify` reads a rule: comments and lines with no `|` do not count, spacing
  does not matter. So `docs|**/*.md` last gives no note. Tried by hand in a
  clone, with a trailing comment and with Latin-1 bytes in a comment too (UTF-8
  locale, `ok`, no note); no test pins these three.
- *Cost:* `rules_whole` on the shipped file, ten calls in 88 ms, about 9 ms each
  (C-3 says about 13).
- *For GATES:* `rules_whole() {` stands once, as a whole line, in each script,
  the two bodies are identical, and the guard keeps its line `load_state`, so
  the `sed` expressions of DV-1 and DV-3 have their lines to match.
- *Not measured:* bash 3.2, macOS, Linux.
