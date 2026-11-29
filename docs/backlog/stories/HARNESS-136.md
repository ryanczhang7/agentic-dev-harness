---
id: HARNESS-136
title: Advance-story injects only the current phase's procedure
slug: advance-story-injects-only-the-current-p
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-136-advance-story-injects-only-the-current-p
depends_on: [HARNESS-135]      # 135 (and 134 before it) rewrite paragraphs of advance-story.md and pin them at that path; this story moves that text, so it lands last and moves what they leave
touches: [scripts/procedure.sh, .claude/harness/procedure.md, .claude/commands/advance-story.md, .claude/commands/complete-story.md, .claude/agents/lead-po.md, CLAUDE.md, scripts/refresh-harness.sh, .claude/tests/_lib.sh, .claude/tests/procedure.test.sh, .claude/tests/attest.test.sh, .claude/tests/boundaries.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/phase.test.sh, .claude/tests/policy.test.sh, .claude/tests/reporting.test.sh, .claude/tests/run-queue.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/story.test.sh, .claude/tests/refresh.test.sh, .claude/tests/floors.conf, .claude/tests/selftest.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite and the ten suites that pin the procedure's text, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, finding **CY-4**, decided
item 14: `/advance-story` injects only the current phase's procedure. The
decision is settled and this story implements it. The audit gives CY-4 no
`## Evidence` paragraph; its figure (the procedure is 38% of all text added
to the orchestrator's context in projects driven by slash commands) was not
re-derived and is not a criterion. What this story depends on is the size of
the file and of its parts, measured at PLANNED and in Contract C-8.

**Today.** `.claude/commands/advance-story.md` is 37,324 bytes, and the
runtime injects all of it on every `/advance-story`: the procedure for all
five transitions, when the invocation performs one. Since 2026-11-01 the
command was invoked 505 times (the audit's count). `/complete-story` injects
none of it: its file says "follow exactly the same per-phase procedure as
`/advance-story`" and leaves the orchestrator to go and read all 37 KB.

**After.** The procedure's text lives in one file,
`.claude/harness/procedure.md`, unchanged byte for byte. A script,
`scripts/procedure.sh`, prints the parts an invocation needs: the header, the
block for the phase the story is in, the two return-to-RED sections, the
orchestrator rules and the closing paragraph. `advance-story.md` becomes a
short command file that calls it, as it already calls
`bash scripts/phase.sh show`. `complete-story.md` calls it too, and reads the
next block as it enters each phase.

**No instruction is lost.** Three things make that true, and each is a
criterion or a verification:

- The script fails open. Any doubt (a phase with no block of its own, a
  marker missing or doubled, a story it cannot read) prints every block,
  with a first line saying why. It never prints less than today (AC-3).
- A block the orchestrator needs later in the same turn (a return to RED, a
  route back to GATES) is one command away, and the always-printed text says
  so (Contract C-3).
- Every sentence a suite pins today is still pinned, in the file that now
  holds it (AC-5, DV-1), and the move is checked byte for byte (DV-2).

**One file with markers, not a file per phase.** The procedure's paragraphs
already begin with unique lines (`**PLANNED → RED.**` and so on), and ten
suites already cut regions by them. One file keeps those cuts working and
keeps the text readable in one place; a directory of fragments would have
every suite reassemble it. The path is `.claude/harness/`, beside `rules.md`
and `models.conf`, because `.claude/commands/` would turn it into a command.

**Sizing, and a question for the user before RED.** This is one behaviour,
but its RED is wide: a new script, and ten suites whose readings of the real
tree move to a helper. The seam is clean: AC-1 to AC-3 (the script, cutting
the text from the command file where it is today, which already lets
`/complete-story` read one block at a time) can ship first, and AC-4 to AC-7
(the move, the short command file, the suites, the refresh list) second. The
planner's recommendation is to split there, which needs one more story id;
this file is written as the whole so that nothing is lost if the user
prefers one story.

**The gate that fails if this story breaks:** every gate in this repository's
`project.conf` is unconfigured. The artifact is judged by
`bash scripts/selftest.sh procedure`, and by the nine other suites of
Contract C-6, all of which CI runs on the PR.

## Acceptance criteria

- **AC-1** — Given `.claude/harness/procedure.md` and a story whose
  frontmatter says `phase: <P>`, for each `<P>` of PLANNED, RED, GREEN, GATES
  and REVIEW, when `bash scripts/procedure.sh <id>` runs, then it exits 0 and
  its output is, byte for byte, the parts `head`, `<P>`'s block, `returns`,
  `rules` and `finish` of that file, in that order, as Contract C-2's markers
  cut them, with every `$1` replaced by `<id>`. The test cuts the parts with
  its own code, not the script's. *Control:* the first line of each of the
  other four phase blocks is absent from the output.
- **AC-2** — Given the same file, when `bash scripts/procedure.sh <id>
  --parts <list>` runs, then the output is exactly the named parts in the
  order given: `--parts phase` is the story's phase block alone,
  `--parts phase,returns,rules` those three, and `--parts all` the whole
  file. An unknown part name exits 2, prints one `usage` line on stderr and
  nothing on stdout.
- **AC-3** — Given a story whose phase is DONE or SCAFFOLD, or an id with no
  story file, or a procedure file in which one of C-2's nine marker lines is
  missing or appears twice, when `bash scripts/procedure.sh <id>` runs, then
  it exits 0 and prints one first line
  `procedure: printing every block: <reason>` followed by the whole file. It
  never prints fewer blocks than the whole. With the procedure file itself
  absent it exits 1 and prints one line naming
  `.claude/harness/procedure.md`. *Control:* a story at GREEN in the same
  fixture gets no such first line.
- **AC-4** — Given `.claude/commands/advance-story.md`, when it is read, then
  its frontmatter is today's with one entry added,
  `Bash(bash scripts/procedure.sh:*)`; its body carries the lines
  `` !`bash scripts/phase.sh show` `` and
  `` !`bash scripts/procedure.sh $1` ``, each once; it contains none of C-2's
  nine marker lines; and the body is at most 1,200 bytes. For each of the
  five phases, the byte count of `bash scripts/procedure.sh <id>` is at most
  60% of that of `--parts all`. *Control:* `--parts all` is 100% of itself,
  and today's command file fails every clause.
- **AC-5** — Given the ten suites of Contract C-6, when each reads the
  procedure through `procedure_view` in `.claude/tests/_lib.sh`, then its
  guard over the real tree still prints nothing and every one of its existing
  fixtures still reports what it reported, with no assertion removed and no
  needle changed. `procedure_view <root>` prints `<root>`'s
  `.claude/commands/advance-story.md` followed by its
  `.claude/harness/procedure.md` when that file exists. *Control:* in a
  fixture holding the short command file and no procedure file, the
  procedure suite's guard reports the `**GATES → REVIEW.**` paragraph as
  missing.
- **AC-6** — Given `.claude/commands/complete-story.md` and
  `.claude/agents/lead-po.md`, when they are read, then complete-story's
  `allowed-tools` has the same new entry, its body carries
  `` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` `` once and
  tells the orchestrator to run `bash scripts/procedure.sh $1 --parts phase`
  on entering each phase; and lead-po's `## Orchestrating` names
  `bash scripts/procedure.sh` as where the per-phase procedure is read.
  *Control:* each file as it is today is reported with exactly one line.
- **AC-7** — Given an upstream tree that has `.claude/harness/procedure.md`
  and a consuming project that does not, when
  `bash scripts/refresh-harness.sh <upstream>` runs in the project, then the
  project has the file, equal to upstream's; and a project copy that differs
  from every upstream version is reported as a local change, as the other
  single files of that list are. *Control:* with the path taken out of the
  script's list, the project is left with the short command file and no
  procedure.

## Contract

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `scripts/procedure.sh`, `.claude/harness/procedure.md`, `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/agents/lead-po.md`, `CLAUDE.md`, `scripts/refresh-harness.sh`, `.claude/tests/_lib.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/policy.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/story.test.sh`, `.claude/tests/refresh.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/selftest.test.sh`, `.claude/harness/VERSION`

**C-1. `scripts/procedure.sh`.** Bash, awk and coreutils only.

    bash scripts/procedure.sh <story-id>                    head, the story's phase block, returns, rules, finish
    bash scripts/procedure.sh <story-id> --parts <list>     the named parts, comma-separated, in the order given

Part names: `head`, `PLANNED`, `RED`, `GREEN`, `GATES`, `REVIEW`, `returns`,
`rules`, `finish`, plus `phase` (the block of the story's current phase) and
`all` (the whole file; not combinable). The phase is the `phase:` of the
story's frontmatter, read as `scripts/story.sh frontmatter` reads it, never
the lock: the id on the command line is the story being advanced. A story in
phase `<P>` gets the block named `<P>`, which is the transition out of it
(`GATES` is `**GATES → REVIEW.**`). Every literal `$1` in what is printed
becomes the id; in today's text every `$1` is the story id. The id is checked
with `valid_story_id` (`.claude/hooks/lib.sh`) before it is used in a path;
an invalid id is AC-3's "no story file" case. Exit 0 on every fail-open
path, 1 when the procedure file is absent, 2 on a usage error. It reads; it
writes nothing.

**C-2. The parts and their markers.** A part runs from its marker line to the
line before the next marker in this table, `finish` to the end of the file.
A marker is matched as a prefix at column 0 and must occur exactly once.

| Part | Marker (line begins) |
|---|---|
| `head` | the first line of the file, `Act as the **lead-po** orchestrator` |
| `PLANNED` | `**PLANNED → RED.**` |
| `RED` | `**RED → GREEN.**` |
| `GREEN` | `**GREEN → GATES.**` |
| `GATES` | `**GATES → REVIEW.**` |
| `REVIEW` | `**REVIEW → DONE.**` |
| `returns` | `**Returning to RED from GREEN or GATES.**` (the part includes the "Returning to RED from REVIEW" paragraph) |
| `rules` | `Rules for you as orchestrator:` |
| `finish` | `Finish by reporting` |

Other lines of the text begin with `**` (`**Unless the runner did not
start`, `**Pin the`, `**The stamp covers`, `**A required gate reported`):
they are not markers and end no part. That is why the table is a closed list
and not "any line beginning `**`".

**C-3. `.claude/harness/procedure.md`.** The body of
`.claude/commands/advance-story.md` as HARNESS-135 leaves it, from the line
beginning `Act as the **lead-po** orchestrator` to the end, byte for byte
(DV-2), with one sentence added at the end of `head`, directly above the
`**PLANNED → RED.**` line's blank line: *Only the block for this story's
phase is printed here. When the phase changes inside this turn, a return to
RED or a route back to GATES, read the new phase's block with
`bash scripts/procedure.sh $1 --parts phase` before acting in it; a block
this text refers to and does not show is
`bash scripts/procedure.sh $1 --parts <PHASE>`.* DV-2's comparison leaves
that sentence out. No other word changes: this story moves text, it does not
edit procedure.

**C-4. The two command files.**

`advance-story.md`, whole body after the frontmatter:

    Story: $1

    Current harness state:
    !`bash scripts/phase.sh show`

    The procedure for the phase this story is in:
    !`bash scripts/procedure.sh $1`

`complete-story.md`: frontmatter gains the entry; below the existing
`` !`bash scripts/phase.sh show` `` line it gains
`` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` ``; the
paragraph "Follow exactly the same per-phase procedure as `/advance-story`"
gains: that procedure's block for the current phase is printed above, and on
entering each later phase, after `bash scripts/phase.sh set`, you read its
block with `bash scripts/procedure.sh $1 --parts phase`. Its bullets, stop
conditions and closing paragraphs are unchanged, including the three places
that say "advance-story's" step or checklist.

Whether the runtime expands `$1` inside a `` !` ` `` line is assumed from the
argument substitution it already does in the body; DV-3 observes it. If it
does not, the fallback is the script's own fail-open (the argument is the
literal `$1`, no such story, every block printed), which is today's
behaviour, and that is a finding for the user.

**C-5. Other prose.** `lead-po.md`, `## Orchestrating`: "The per-phase
procedure ... lives in `/advance-story` and is not repeated here. Read it
there every time" becomes: it lives in `.claude/harness/procedure.md`, and
`bash scripts/procedure.sh <id>` prints the part for the story's phase; read
it every time. `CLAUDE.md`: one line in the `## Running things` command
block, directly below the `bash scripts/story.sh section` line,
`bash scripts/procedure.sh ID           # the procedure for the phase ID is in`,
and one row in "Where things live". The `--suites` lines (160-162) and the
block's close into the paragraph beginning `` `mutate.sh` exists because ``
are pinned by `selftest-needed.test.sh` (HARNESS-094 AC-8, HARNESS-098 AC-3)
and must not move. `scripts/refresh-harness.sh`: `.claude/harness/procedure.md`
joins both single-file lists (lines 307-309 and 436-438 today) and the
summary text that names them.

**C-6. Every suite that reads the procedure's text from the real tree, and
what changes in it.** Found with
`grep -n 'advance-story' .claude/tests/*.sh` at PLANNED. Each reads
`.claude/commands/advance-story.md`; after the move its frontmatter is there
and its body is in `procedure.md`. One helper in `.claude/tests/_lib.sh`,
`procedure_view <root>`, prints the command file followed by the procedure
file when it exists. A fixture that writes one self-contained command file is
read exactly as before, so no fixture changes; in the real tree the view is
the frontmatter, the short body, then the procedure. Reported lines keep
naming `.claude/commands/advance-story.md`.

| Suite | Where it reads the file | What it pins there |
|---|---|---|
| `procedure.test.sh` | `ADVANCE` (line 62), `procedure_problems`, 333-400; 1810 | `allowed-tools`; the GATES → REVIEW steps, their order and words; the route labels |
| `dispatch.test.sh` | `ADVANCE` (line 50), `dispatch_problems` and the HARNESS-101 and 102 guards | GREEN → GATES, the self-test step, PLANNED → RED, REVIEW feedback, adjudication |
| `attest.test.sh` | `attest_problems`, 970-981 | `allowed-tools`; PLANNED → RED and RED → GREEN regions |
| `story.test.sh` | `ADVANCE` (line 287), 378-386 | the per-phase section table, reading by section, `allowed-tools` |
| `policy.test.sh` | `SITES`, `ADVANCE` (32, 40), 95-110 | the mutation-budget deferral; REVIEW → DONE recommends `/audit-mutations` |
| `reporting.test.sh` | line 60 and 405 | the last paragraph names `bash scripts/plan.sh $1` and `plan.sh after $1` |
| `run-queue.test.sh` | 1616-1621, 1629-1633 | GREEN → GATES names `run-status.sh`; `allowed-tools` |
| `selftest-needed.test.sh` | 1457-1472, 1632 on | step 2's declaration sentences |
| `boundaries.test.sh` | 508-517 | PLANNED → RED says to commit while still PLANNED |
| `phase.test.sh` | 212-215 | the file names `bash scripts/plan.sh after` |

Five more suites name the path only as a fixture file they write themselves
(`gate-reminder` 281, `lib` 537-541, `refresh` 36-817, `security-audit`
483-508, `plan` in expected output). They read nothing from the real file
and do not change, except `refresh.test.sh`, which gains AC-7.

New assertions for AC-1 to AC-4 and AC-6 go in `procedure.test.sh`; no new
suite, so no pinned suite list changes.

**C-7. Oracle partition.** All seven criteria are mechanical: byte equality
against parts the test cuts itself, exact first lines, exit statuses, whole
`allowed-tools` entries. AC-4's two numbers are settled, read out of C-8:
1,200 bytes is the body of C-4 with room for wording, and 60% is above the
largest part measured today (51.6%) with room for what HARNESS-134 and 135
add to GREEN → GATES. Their control is the whole file, at 100%.

**C-8. Baseline (main at `d495ae7`, bytes, `wc -c` over line ranges of
`.claude/commands/advance-story.md`; HARNESS-134 and 135 will move these, so
RED measures again).**

| Part | Lines | Bytes |
|---|---|---|
| frontmatter | 1-6 | 625 |
| `head` (from line 13) with the `Story:` and state lines above it | 7-41 | 1,899 |
| `PLANNED` | 43-167 | 8,625 |
| `RED` | 168-182 | 1,097 |
| `GREEN` | 183-271 | 5,720 |
| `GATES` | 272-392 | 7,987 |
| `REVIEW` | 393-435 | 2,953 |
| `returns` | 436-485 | 3,291 |
| `rules` + `finish` | 486-559 | 5,126 |
| whole file | | 37,324 |

Printed per phase, as a share of the 36,699 bytes below the frontmatter:
PLANNED 18,941 (51.6%), RED 11,413 (31.1%), GREEN 16,036 (43.7%), GATES
18,303 (49.9%), REVIEW 13,269 (36.2%). The always-printed parts are 10,316.

**C-9. Floors.** `procedure` 183; the nine other suites keep their counts,
since AC-5 removes no assertion. `refresh` 215 rises with AC-7. RED reads the
executed counts; GREEN raises `floors.conf` and the copy in
`selftest.test.sh` in the same commit. `_lib.sh` changes, so
`selftest.sh --changed` selects every suite for this story.

**No existing export changes signature.** `procedure_view` and
`scripts/procedure.sh` are new. `scripts/plan.sh:705` mentions
`advance-story.md` in a comment only.

## Deferred verifications

**DV-1. The pins read the file that now holds the text (a real line, and the
story's "defect put back").** With the `**GATES → REVIEW.**` marker line
removed from the real `.claude/harness/procedure.md`, the procedure suite
must fail in two ways: its guard over the real tree reports
`.claude/commands/advance-story.md: has no `**GATES → REVIEW.**` paragraph`,
which shows the pins follow the moved text, and AC-3's reading of the real
file prints `procedure: printing every block:` for a story at GATES, which
shows the script fails open on the real file. RED cannot run it: the file
does not exist in RED. **Owner: GATES.**

    bash scripts/mutate.sh .claude/harness/procedure.md '/^\*\*GATES → REVIEW\.\*\*/s/^\*\*GATES/**GATE/' -- bash scripts/selftest.sh procedure

**DV-2. The move lost nothing.** The body of the command file on the base
branch, from the `Act as` line to the end, must equal
`.claude/harness/procedure.md` with C-3's one added sentence taken out. Paste
the command and its empty output, or the diff if there is one. A suite
cannot hold this: the base branch's file is not in the tree under test.
**Owner: GATES.**

**DV-3. The runtime does what C-4 assumes.** The first `/advance-story` of
this story's own run after GREEN (the GREEN → GATES invocation) shows whether
the short command file works where it is used: paste the first and last line
of the procedure text that invocation carried, and say whether it held the
`**GREEN → GATES.**` block and no `**PLANNED → RED.**` block, whether `$1`
arrived as the story id, and whether the `` !` ` `` line needed a permission
prompt. If the session had loaded the old command file and still injected
everything, write `WAIVED` with that reason and a `## Notes` line saying the
next story's first invocation records it. No suite can observe what the
runtime injects. **Owner: GATES.**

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

Planned by `bash scripts/plan.sh write HARNESS-136` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of four (HARNESS-133 to 136).
## Out of scope

- Any change to what the procedure says. HARNESS-134 and 135 change it; this
  story moves it and adds C-3's one sentence.
- A file per phase, or generating the command file from fragments.
- The other commands (`plan-story`, `plan-product`, `status`, `audit-mutations`,
  `security-audit`), the agents' own files, `rules.md` and `CLAUDE.md`'s
  per-turn size. The audit measured those separately.
- `scripts/phase.sh`: it does not print the next block when the phase is
  set. The orchestrator asks for it.
- Shortening the always-printed parts, or dropping `returns` from phases
  that cannot return. The request for this story keeps them.
- Editing the fixtures of the ten suites, or renaming the path their
  reported lines print.
- `plan.sh`'s recommendation (audit CY-1), which decides how often
  `/advance-story` is invoked at all, and CI's `unit` gate (CI-5). Both are
  held for the user.
- Session length as a cost (the audit's last "not checked" item).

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

- Planned 2026-11-25 by a `lead-po` dispatch on the PLANNED row, `fable`
  (resolved `claude-fable-5-2`), from audit `runtime-cut-2026-11-25`, CY-4.
- Open questions for the user, to settle before RED:
  1. One story, or split at the seam Context names (the script first, the
     move second)? The planner recommends the split; it needs one more
     story id.
  2. The procedure's home is `.claude/harness/procedure.md`, one file cut by
     its existing paragraph markers, not a file per phase. Agreed?
- Interaction, not planned here: audit CY-1 would cut how often
  `/advance-story` is invoked, and with it how much this story saves;
  `/complete-story` gains from the per-phase read either way.

