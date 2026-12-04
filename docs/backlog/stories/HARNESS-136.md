---
id: HARNESS-136
title: Advance-story injects only the current phase's procedure
slug: advance-story-injects-only-the-current-p
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-136-advance-story-injects-only-the-current-p
depends_on: [HARNESS-135]      # 135 (and 134 before it) rewrite paragraphs of advance-story.md and pin them at that path; this story moves that text, so it lands last and moves what they leave
touches: [scripts/procedure.sh, .claude/harness/procedure.md, .claude/commands/advance-story.md, .claude/commands/complete-story.md, .claude/agents/lead-po.md, CLAUDE.md, scripts/refresh-harness.sh, .claude/harness/docs-shipped.conf, .claude/tests/_lib.sh, .claude/tests/procedure.test.sh, .claude/tests/attest.test.sh, .claude/tests/boundaries.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/phase.test.sh, .claude/tests/policy.test.sh, .claude/tests/reporting.test.sh, .claude/tests/run-queue.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/shipped-docs.test.sh, .claude/tests/story.test.sh, .claude/tests/refresh.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the procedure suite and the ten other suites that read the procedure's text, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, decided item 14:
"`/advance-story` injects only the current phase's procedure (CY-4)". The
decision is settled and this story implements it. The audit has no
`## Evidence` paragraph for CY-4 and states no figure for it; its totals
table gives one line for the procedure items together ("procedure ~12 min"
of agent wall per harness story), which this story neither re-derives nor
depends on. The audit asks that each item land "with the measured saving as
an acceptance criterion": that is AC-4, in bytes of injected text, measured
on this tree in Contract C-8.

**Today (main at `a655175`, release 155).**
`.claude/commands/advance-story.md` is 42,094 bytes, and the runtime injects
all of it on every `/advance-story`: the procedure for all five transitions,
when the invocation performs one. The audit's CY-1 evidence counts 505
invocations since 2026-11-01. `/complete-story` injects none of it: its file
says "Follow exactly the same per-phase procedure as `/advance-story`" and
leaves the orchestrator to go and read all 42 KB.

**After.** The procedure's text lives in one file,
`.claude/harness/procedure.md`, unchanged byte for byte apart from one added
paragraph. A script, `scripts/procedure.sh`, prints the parts an invocation
needs: the header, the block for the phase the story is in, the two
return-to-RED sections, the orchestrator rules and the closing paragraph.
`advance-story.md` becomes a short command file that calls it, as it already
calls `bash scripts/phase.sh show`. `complete-story.md` calls it too, and
reads the next block as it enters each phase.

**No instruction is lost.** Four things make that true, and each is a
criterion or a verification:

- The script fails open. Any doubt (no id, a phase with no block of its own,
  a story that is not a `feature` or a `fix`, a marker missing or doubled, a
  story it cannot read) prints every block, with a first line saying why. It
  never prints less than today (AC-3).
- A block the orchestrator needs later in the same turn (a return to RED, a
  route back to GATES, a step another block refers to) is one command away,
  and the always-printed text says so (Contract C-3).
- Every suite that reads the procedure's text today still reads it, in the
  file that now holds it (AC-5, DV-1, DV-4), and the move is checked byte for
  byte (DV-2).
- A later edit to the moved text still selects the suites that pin it
  (AC-8). `selftest-needed.sh --suites` maps a changed path to the suites
  whose source names it; a suite that read the text only through a shared
  helper would name nothing and drop out of the selection.

**One file with markers, not a file per phase.** The procedure's paragraphs
already begin with unique lines (`**PLANNED → RED.**` and so on), and eleven
suites already cut regions by them or scan the text. One file keeps those
cuts working and keeps the text readable in one place; a directory of
fragments would have every suite reassemble it. The path is
`.claude/harness/`, beside `rules.md` and `models.conf`, because
`.claude/commands/` would turn it into a command. It keeps the `.md`
extension, so it stays outside the gate hash as the command file is today
(`gated_stdin` in `.claude/hooks/lib.sh` drops harness markdown).

**Sizing (second pass, 2026-12-04).** One behaviour: the command injects the
block for the story's phase. Eight criteria and twenty-four files, and the
width is all in RED: one read site swapped for a helper in each of eleven
suites (sixteen sites, listed in C-6), plus the new assertions. The first
pass recommended splitting at "the script first, the move second". The
second pass does not: the first half would ship a script that cuts the
command file where it is, which the second half then repoints, so
`scripts/procedure.sh` and `procedure.test.sh` are written twice and nothing
is injected differently until the second half lands. And the move cannot be
cut smaller: a short command file without the refresh list (AC-7), the
`/complete-story` pointer (AC-6) or the suites' new reading (AC-5, AC-8) is
a release that loses an instruction or a pin. It stays one story, and the
user can still say otherwise (`## Notes`, question 1).

**The gate that fails if this story breaks:** every gate in this repository's
`project.conf` has an empty command, so `gates.sh` judges nothing here. The
artifact is judged by `bash scripts/selftest.sh procedure`, and by the ten
other suites of Contract C-6, all of which CI runs on the PR.

## Acceptance criteria

- **AC-1** — Given the real tree's `.claude/harness/procedure.md` and a
  `feature` story whose frontmatter says `phase: <P>`, for each `<P>` of
  PLANNED, RED, GREEN, GATES and REVIEW, when `bash scripts/procedure.sh <id>`
  runs, then it exits 0 and its output is, byte for byte, the parts `head`,
  `<P>`'s block, `returns`, `rules` and `finish` of that file, in that order,
  as Contract C-2's markers cut them, with every `$1` replaced by `<id>`. The
  test cuts the parts with its own code, not the script's. *Control:* the
  first line of each of the other four phase blocks is absent from the
  output, and the first line of the output does not begin `procedure:`.
- **AC-2** — Given the same file, when `bash scripts/procedure.sh <id>
  --parts <list>` runs, then the output is exactly the named parts in the
  order given: `--parts phase` is the story's phase block alone,
  `--parts phase,returns,rules` those three, `--parts GATES` that block
  whatever the story's phase, and `--parts all` the whole file. An unknown
  part name exits 2, prints one line beginning `usage:` on stderr and nothing
  on stdout.
- **AC-3** — Given no id argument or an empty one, or an id that is not one
  path component, or an id with no story file, or a story whose phase is
  DONE or SCAFFOLD, or a story whose `type:` is `bootstrap`, `chore` or
  `spike`, or a procedure file in which one of C-2's nine marker lines is
  missing or appears twice, when `bash scripts/procedure.sh` runs for it,
  with or without `--parts` (other than `--parts all`), then it exits 0 and
  prints one first line `procedure: printing every block: <reason>`, the
  reason as Contract C-1 words it, followed by the whole file. It never
  prints fewer blocks than the whole. With the procedure file itself absent
  it exits 1, prints nothing on stdout and one line on stderr naming
  `.claude/harness/procedure.md`. *Control:* a `feature` story at GREEN in
  the same fixture gets no such first line.
- **AC-4** — Given `.claude/commands/advance-story.md`, when it is read, then
  its frontmatter is the one on `a655175` with one `allowed-tools` entry
  added, `Bash(bash scripts/procedure.sh:*)`; its body carries the lines
  `` !`bash scripts/phase.sh show` `` and
  `` !`bash scripts/procedure.sh $1` ``, each once; it contains none of C-2's
  nine marker lines; and the body is at most 1,200 bytes. For each of the
  five phases, the byte count of `bash scripts/procedure.sh <id>` over the
  real procedure file is at most 60% of that of `--parts all`. *Control:*
  `--parts all` is 100% of itself, and the command file on `a655175` fails
  the procedure-line, marker and size clauses.
- **AC-5** — Given the eleven suites of Contract C-6, when each reads the
  procedure through `procedure_view` in `.claude/tests/_lib.sh`, then its
  guard over the real tree still prints nothing and every one of its existing
  fixtures still reports what it reported, with no assertion removed and no
  needle changed. `procedure_view <root>` prints `<root>`'s
  `.claude/commands/advance-story.md` and, when `<root>`'s
  `.claude/harness/procedure.md` exists, one empty line and then that file.
  `shipped-docs.test.sh`'s `scanned_files` lists
  `.claude/harness/procedure.md` when it exists, so a literal `docs/`
  reference in the moved text is judged as it is in a command file.
  *Control:* in a fixture holding the short command file and no procedure
  file, the procedure suite's guard reports the `**GATES → REVIEW.**`
  paragraph as missing; and in a fixture whose procedure file names a
  `docs/` path no `docs-shipped.conf` row covers, the shipped-docs guard
  reports that file and path.
- **AC-6** — Given `.claude/commands/complete-story.md` and
  `.claude/agents/lead-po.md`, when they are read, then complete-story's
  `allowed-tools` has the same new entry, its body carries
  `` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` `` once and
  tells the orchestrator to run `bash scripts/procedure.sh $1 --parts phase`
  on entering each phase; and lead-po's `## Orchestrating` names
  `bash scripts/procedure.sh` as where the per-phase procedure is read.
  *Control:* each file as it is on `a655175` is reported, one line per
  missing clause (complete-story three, lead-po one).
- **AC-7** — Given an upstream tree that has `.claude/harness/procedure.md`
  and a consuming project that does not, when
  `bash scripts/refresh-harness.sh <upstream>` runs in the project, then the
  project has the file, equal to upstream's; and a project copy that differs
  from every upstream version is reported as a local change, as the other
  single files of that list are. *Control:* with the path taken out of the
  script's list, the project is left with the short command file and no
  procedure.
- **AC-8** — Given a copy of the real suites in which the only path changed
  against the base is `.claude/harness/procedure.md`, when
  `bash scripts/selftest-needed.sh --suites` runs, then it prints exactly
  `attest`, `boundaries`, `dispatch`, `phase`, `policy`, `procedure`,
  `reporting`, `run-queue`, `selftest-needed`, `shipped-docs` and `story`,
  one per line, and names `refresh` as not selected (fixture-only).
  *Control:* over the suites as they stand on `a655175`, the same change
  prints `all`, because no suite names the path.

## Contract

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says.

**Writes:** `scripts/procedure.sh`, `.claude/harness/procedure.md`, `.claude/commands/advance-story.md`, `.claude/commands/complete-story.md`, `.claude/agents/lead-po.md`, `CLAUDE.md`, `scripts/refresh-harness.sh`, `.claude/harness/docs-shipped.conf`, `.claude/tests/_lib.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/phase.test.sh`, `.claude/tests/policy.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/shipped-docs.test.sh`, `.claude/tests/story.test.sh`, `.claude/tests/refresh.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

Everything measured below was measured on main at `a655175` (release 155,
after HARNESS-134, 137 and 135), on 2026-12-04.

**C-1. `scripts/procedure.sh`.** Bash, awk and coreutils only.

    bash scripts/procedure.sh <story-id>                    head, the story's phase block, returns, rules, finish
    bash scripts/procedure.sh <story-id> --parts <list>     the named parts, comma-separated, in the order given

Part names: `head`, `PLANNED`, `RED`, `GREEN`, `GATES`, `REVIEW`, `returns`,
`rules`, `finish`, plus `phase` (the block of the story's current phase) and
`all` (the whole file; not combinable). The tree is the one the script sits
in, found as `scripts/story.sh` finds it. The phase and the type are the
`phase:` and `type:` of the story's frontmatter, read as
`scripts/story.sh frontmatter` reads it, never the lock: the id on the
command line is the story being advanced. A story in phase `<P>` gets the
block named `<P>`, which is the transition out of it (`GATES` is
`**GATES → REVIEW.**`). The id is checked with `valid_story_id`
(`.claude/hooks/lib.sh`) before it is used in a path. Every literal `$1` in
what is printed becomes the id when the id is valid, and is left as it is
when there is none or it is invalid; in the text on `a655175` all 17 `$1`
below the `Act as` line are the story id. It reads; it writes nothing.

Exit and output, checked in this order:

1. An unknown part name, `all` combined with another part, or an unknown
   option: exit 2, one line beginning `usage:` on stderr, nothing on stdout.
2. The procedure file absent: exit 1, nothing on stdout, one line on stderr
   naming `.claude/harness/procedure.md`.
3. `--parts all`: the whole file, exit 0, no reason line, whatever the story
   or the markers are.
4. A fail-open case: exit 0, the first line
   `procedure: printing every block: <reason>` on stdout, then the whole
   file. The reasons, first match wins:

   | Case | `<reason>` |
   |---|---|
   | no id argument, or an empty one | `no story id was given` |
   | id fails `valid_story_id` | `the id is not one path component` |
   | no story file | `<id> has no story file` |
   | `type:` is `bootstrap`, `chore` or `spike` | `<id> is a <type> story` |
   | `phase:` is not one of the five | `<id> is in phase <phase>, which has no block of its own` (`<phase>` is `(none)` when the key is absent or empty) |
   | a marker absent | ``the line beginning `<marker>` is missing`` |
   | a marker more than once | ``the line beginning `<marker>` appears <n> times`` |
   | a marker whose first line is not after the previous marker's, in C-2's order | ``the line beginning `<marker>` is out of order`` |

   No id matters most: C-4's command line is `bash scripts/procedure.sh $1`,
   and where the runtime does not substitute `$1` the shell expands it to
   nothing. That must print everything, not a usage error and an empty
   procedure.

   *Amended in RED, 2026-12-04 (test-developer):* an argument list whose
   first argument is `--parts` has no id, and is the `no story id was given`
   case, not an unknown option. Reason: complete-story's line
   `` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` `` (C-4)
   reaches the script as `procedure.sh --parts phase,returns,rules` when `$1`
   expands to nothing, and the paragraph above requires that shape to print
   everything too. `procedure.test.sh` pins it (AC-3, "--parts first").
   `procedure.sh "" --parts <list>` (an empty first argument) is the same
   case. Two marker problems at once are not pinned: the tests build files
   with one problem each, so the order between the two marker rows is
   GREEN's choice.

   *Amended in RED on the return R-1, 2026-12-04 (test-developer):* the
   `is out of order` row. Reason: diff review round 1, finding 1 - counting
   each marker does not make the cut safe, because a part runs to the line
   before the NEXT marker in C-2's order. With `Rules for you as
   orchestrator:` moved above `**Returning to RED from GREEN or GATES.**`,
   `--parts returns` printed nothing and `--parts rules` printed rules plus
   returns, both with exit 0 and no reason line, against AC-3's "never
   prints fewer blocks than the whole". The check: take each marker's FIRST
   line; walking C-2's order from the second marker, the first marker whose
   line is not greater than the previous marker's line is `<marker>`. So when
   a block moves UP it is the moved block's own marker (rules above returns
   names `Rules for you as orchestrator:`; GATES above GREEN names
   `**GATES → REVIEW.**`; PLANNED above the head names `**PLANNED → RED.**`),
   and when a block moves DOWN it is the marker that followed its old place
   (GREEN moved below REVIEW names `**GATES → REVIEW.**`, not GREEN's). The
   row sits after the two count rows and the same "one problem per file"
   limit applies: a file with a missing or repeated marker AND a reordering
   is not pinned, so how the order check interleaves with the count checks
   is GREEN's choice, provided a file with every marker exactly once in
   C-2's order still prints its parts. `--parts all` (step 3) is unchanged:
   the whole file, no reason line, whatever the order. `procedure.test.sh`
   pins it ("HARNESS-136 AC-3 (R-1)").
5. Otherwise the requested parts, exit 0.

The `bootstrap`, `chore` and `spike` row is new in the second pass. The
procedure text names no SCAFFOLD path and no spike path (`grep -c SCAFFOLD`
on the command file is 0), so for those stories today's orchestrator works
from the whole text; it keeps the whole text.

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
| `returns` | `**Returning to RED from GREEN or GATES.**` (the part includes the `**Returning to RED from REVIEW is the same return` paragraph) |
| `rules` | `Rules for you as orchestrator:` |
| `finish` | `Finish by reporting` |

Each of the nine occurs exactly once at column 0 on `a655175`. Nine other
lines of the text begin with `**` and are not markers and end no part:
`**Pin the`, `**List the callers`, `**Name the verifications`,
`**Check the epic's`, `**test-developer** subagent` (a wrapped line),
`**Unless the runner did not start`, `**The stamp covers`,
`**A required gate reported` and `**Returning to RED from REVIEW`. That is
why the table is a closed list and not "any line beginning `**`".

**C-3. `.claude/harness/procedure.md`.** The body of
`.claude/commands/advance-story.md` on `a655175`, from the line beginning
`Act as the **lead-po** orchestrator` (line 13) to the end, byte for byte
(DV-2), with one block inserted between the line `section by line range.`
and the line `Then, based on the story's current phase:` (lines 40 and 41):
one empty line, this paragraph wrapped at 80 columns with its first line
beginning `This text may show only`, and one empty line.

> This text may show only the block for the story's current phase. When the
> phase changes inside this turn (a return to RED, a route back to GATES),
> read the new phase's block with `bash scripts/procedure.sh $1 --parts phase`
> before acting in it. A block or a step this text refers to and does not
> show is `bash scripts/procedure.sh $1 --parts <PHASE>`, where `<PHASE>` is
> PLANNED, RED, GREEN, GATES or REVIEW.

It says "may" because the same text is printed whole by `--parts all` and on
every fail-open path. No other word changes: this story moves text, it does
not edit procedure. The paragraph must not contain a phrase a whole-text
guard forbids or counts (C-6: `story.test.sh`'s `OLD_READ`,
`policy.test.sh`'s `COUNT_RE` and `mutation-tester`, `selftest-needed`'s
"exactly once" step-2 line); as worded it contains none.

The references that cross a block boundary on `a655175`, which is what the
paragraph's last sentence is for: GREEN → GATES refers to "GATES → REVIEW
step 2" (line 225) and to what "GATES → REVIEW is about" (255); REVIEW → DONE
refers to "GATES → REVIEW step 1" (498) and leaves REVIEW with
`phase.sh set $1 GATES` or RED (501); `returns` refers to "the ordering rule
from GATES → REVIEW" (551) and re-enters RED, whose test-developer dispatch
brief is in the `PLANNED` block (125) and whose exit is the `RED` block.
`returns` is always printed; the blocks it and the others point at are not,
and the paragraph is the only thing that says where they are (question 3 in
`## Notes`).

**C-4. The two command files.**

`advance-story.md`, whole body after the frontmatter:

    Story: $1

    Current harness state:
    !`bash scripts/phase.sh show`

    The procedure for the phase this story is in:
    !`bash scripts/procedure.sh $1`

Its frontmatter keeps every key and every `allowed-tools` entry it has on
`a655175`, HARNESS-135's two `bash scripts/attest.sh --` entries and
HARNESS-120's `Bash(bash scripts/run-status.sh:*)` included, and gains
`Bash(bash scripts/procedure.sh:*)`.

`complete-story.md`: frontmatter gains the entry; below the existing
`` !`bash scripts/phase.sh show` `` line it gains
`` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` ``; the
paragraph "Follow exactly the same per-phase procedure as `/advance-story`"
gains: that procedure's block for the current phase is printed above, and on
entering each later phase, after `bash scripts/phase.sh set`, you read its
block with `bash scripts/procedure.sh $1 --parts phase`. Its bullets, stop
conditions and closing paragraphs are unchanged, including the seven other
places that say `/advance-story` or "advance-story's" (lines 18, 51, 62, 84,
92, 117, 119 on `a655175`): "advance-story's GATES → REVIEW" still names the
block, wherever its text is kept.

Whether the runtime expands `$1` inside a `` !` ` `` line is assumed from the
argument substitution it already does in the body; DV-3 observes it. If it
does not, the script is run with no id and prints every block (C-1, step 4),
which is today's behaviour, and that is a finding for the user.

**C-5. Other prose.** `lead-po.md`, `## Orchestrating` (lines 155-158): "The
per-phase procedure ... lives in `/advance-story` and is not repeated here.
Read it there every time" becomes: it lives in
`.claude/harness/procedure.md`, and `bash scripts/procedure.sh <id>` prints
the part for the story's phase; read it every time. Its nine other mentions
of `/advance-story` stay; several are quoted in `attest.test.sh` and
`dispatch.test.sh` fixtures. No suite pins the sentence that changes
(`grep -rn 'Read it there' .claude/tests` is empty).

`CLAUDE.md`: one line in the `## Running things` command block, directly
below the `bash scripts/story.sh section` line (line 178),
`bash scripts/procedure.sh ID           # the procedure for the phase ID is in`,
and one row in "Where things live". Two pins there must not move:
`selftest-needed.test.sh` (872-888) requires the `--suites` and `--changed`
lines (161-162) to be the two lines directly after the `selftest-needed.sh`
line (160), each exactly once; `run-queue.test.sh` (1848-1853) reads the
section's first fenced block for one `bash scripts/run-status.sh` line. No
criterion covers the `CLAUDE.md` line, so no suite gains a mention of
`CLAUDE.md`: `selftest-needed.test.sh` (1685-1702) pins the real selection
for a `CLAUDE.md` edit at five suites and nine fixture-only declarations,
and a tenth mention breaks it.

`scripts/refresh-harness.sh`: `.claude/harness/procedure.md` joins both
single-file lists (lines 307-309 and 436-439) and the summary text that
names them. `.claude/harness/docs-shipped.conf`: the comment at line 23,
"Every literal docs/ path in .claude/commands, .claude/agents and", gains
the procedure file.

**C-6. Every reader of the procedure's text in the real tree, and what
changes in it.** Found on `a655175` with
`git grep -n 'advance-story' -- . ':!docs'`, with
`git grep -n 'claude/commands' -- scripts .claude/hooks .github .claude/harness .claude/tests`
for readers by glob, and by reading each guard's `load` line. Each reads
`.claude/commands/advance-story.md`; after the move its frontmatter is there
and its body is in `procedure.md`. One helper in `.claude/tests/_lib.sh`,
`procedure_view <root>`, prints the command file and, when the procedure
file exists, one empty line and the procedure file. A fixture that writes
one self-contained command file is read exactly as before, so no fixture
changes: every fixture below is built from a heredoc or `printf` in the
suite, none from a copy of the real file (`regress` and `gc_regress` in
`attest.test.sh` run awk over `good_tree` and `gc_tree`, which are
heredocs). In the real tree the view is the frontmatter, the short body, an
empty line, then the procedure. Reported lines keep naming
`.claude/commands/advance-story.md`.

| Suite | Read sites that move to the view (line on `a655175`) | What it pins there |
|---|---|---|
| `procedure.test.sh` | `ADVANCE` (70); `procedure_problems` `load` (352); `route_problems` `load` (1905); real-tree calls 679, 2032 | `allowed-tools`; the GATES → REVIEW steps, their order and words; the route labels of step 1 |
| `dispatch.test.sh` | `ADVANCE` (71); `dispatch_problems` `load` (527); `row_problems` `load` (2077); `adj_problems` `load` (2812); real-tree calls 1151, 2380, 2387, 2997 | HARNESS-135's S-1 to S-3 over GREEN → GATES and GATES → REVIEW steps 1 and 2, the check-boundaries step; PLANNED → RED, step 1 and REVIEW → DONE row needles; the contract-claim bullet in `rules` |
| `attest.test.sh` | `ADVANCE` (827); `attest_problems` `load` (1043); `green_close_problems` `load` (1444); real-tree calls 1195, 1747 | `allowed-tools`; PLANNED → RED, RED → GREEN and GREEN → GATES regions |
| `story.test.sh` | `ADVANCE` (287); `story_problems` `load` (381); real-tree call 491 | the per-phase section table in `head`, reading by section, `allowed-tools` |
| `policy.test.sh` | `SITES` (32), `ADVANCE` (40); the two `grep`s of the `SITES` loop (67, 69); the two `grep`s of the `mutation-tester` / `--gate mutation` loop (96, 98; added in RED, see below); `review_done_section` (104); real-tree call 163 | the mutation-budget deferral, no per-story count; no `mutation-tester` dispatch and no `--gate mutation`; REVIEW → DONE recommends `/audit-mutations` |
| `reporting.test.sh` | the next-action table (60); the `load "$f"` of the command-directory loop (261), for `advance-story` only; real-tree call 411 | the last paragraph (`finish`) names `bash scripts/plan.sh $1` and `plan.sh after $1` and the reporting reference |
| `run-queue.test.sh` | `md_between` (1855). `tool_entries` (1868) reads the frontmatter and stays on the command file | GREEN → GATES names `run-status.sh`, the never-stop sentence and "queued behind"; `allowed-tools` |
| `selftest-needed.test.sh` | `AS_TEXT` (1465), used at 1472, 1482, the HARNESS-117 block (1640 on) and the HARNESS-126 block (1776-1806) | GATES → REVIEW step 2's declaration sentences, its first line exactly once, the scheduled full run |
| `boundaries.test.sh` | `adv` (508), used to 517 | PLANNED → RED says to commit while still PLANNED |
| `phase.test.sh` | the `grep` of the three-document loop (212-215), for `advance-story.md` only | the text names `bash scripts/plan.sh after` |
| `shipped-docs.test.sh` | `scanned_files` (53-63), which globs `.claude/commands/*.md`; real-tree call 290 | every literal `docs/` path in the text has a `docs-shipped.conf` row. The text holds two today, `docs/` and `docs/wiki/`, both directory references the rule skips; the point is the next one |

*Amended in RED, 2026-12-04 (test-developer):* the `policy.test.sh` row
gains the second loop over `ADVANCE` and `COMPLETE` (lines 96-99 on
`a655175`), which greps for `mutation-tester` and `--gate mutation`. C-3
already names `mutation-tester` as a whole-text guard over the moved
paragraph; a guard left on the command file alone would read a five-line
body after GREEN and could not fail. Both loops now read advance-story
through `site_text`, which is `procedure_view` for that one file. With that
row there are seventeen read sites, not sixteen.

`shipped-docs.test.sh` reads by glob, so the first pass's grep for the file
name did not find it. It does not use `procedure_view`: its change is that
`scanned_files` also lists `.claude/harness/procedure.md` when that file
exists, as its own scanned file (AC-5).

**Every one of the eleven names `.claude/harness/procedure.md` in its own
source** (a variable, an argument or a comment; RED chooses), ending where
the path ends, because that is what `selftest-needed.sh --suites` (R3) maps
by. `_lib.sh` is not a suite and its mention selects nothing. AC-8 pins the
result. RED writes AC-8's assertion before it adds the mentions and records
the first run (`all`) in the handoff: `selftest-needed.sh` already exists,
so this is the one new assertion whose failure RED can watch only in that
order. `refresh.test.sh` writes the path into its fixtures and reads no
real copy, so it adds the path to its `# fixture-only:` line (line 19).
`scripts/selftest-needed.sh` does not change: the `SCANS` map row for
`shipped-docs` (line 208) stays, and the new path is mapped by name.

Six more suites name the command file only as a fixture file they write, or
in expected output or a comment, read nothing of the procedure from the real
tree and do not change: `gate-reminder` (281), `lib` (540, 544),
`security-audit` (483, 508), `phase-guard` (461-469, a commit message),
`plan` (expected output; its `cmd_model` at 203 reads the real `model:`
line, which stays in the command file), and `refresh` (36-817), which gains
AC-7 and the declaration above.

Outside the suites, nothing reads the file's text. Mentions only, no
change: `scripts/plan.sh` (282-300 and 822 print the command name; 705 is a
comment), `scripts/check-boundaries.sh` (496, 513, comment and message),
`.claude/hooks/lib.sh` (1431) and `.claude/hooks/gate-reminder.sh` (10),
comments; `.claude/harness/models.conf` (31) and `rules.md` (85, 325);
`README.md` (110, 118, 132); `.claude/commands/audit-mutations.md` (15) and
`plan-story.md` (39); `.claude/skills/tdd-cycle/SKILL.md` (117);
`.claude/tests/fixtures/boundaries/HARNESS-095.md`, test data;
`.claude/tests/floors.conf` (275, 277, 609), history comments. No workflow
under `.github/` and no entry of `.claude/settings.json` names it.

New assertions: AC-1 to AC-4 and AC-6 in `procedure.test.sh`; AC-5's two
controls in `procedure.test.sh` and `shipped-docs.test.sh`; AC-7 in
`refresh.test.sh`; AC-8 in `selftest-needed.test.sh`, on its `h115_real`
fixture (a copy of the real suites, defined at line 1190). No new suite, so no pinned
suite list changes.

**C-7. Oracle partition.** All eight criteria are mechanical: byte equality
against parts the test cuts itself, exact first lines, exit statuses, whole
`allowed-tools` entries, a whole list of suite names. Pin them exactly and
leave nothing open-ended. AC-4's two numbers are settled, read out of C-8
and not to be tuned: 1,200 bytes is the body of C-4 (about 150 bytes) with
room for wording, and 60% is above the largest share measured (GATES, 50.9%,
about 51.4% once C-3's paragraph is in both counts). Their control is the
whole file, at 100%. The 60% line stays in the suite after this story: a
later story that grows the GATES block by about 9 KB trips it, and then trims
the block or raises the number on purpose.

**C-8. Baseline (main at `a655175`, bytes, counted by an awk over C-2's
markers on `.claude/commands/advance-story.md`, LF line ends; the whole
agrees with `wc -c`).**

| Part | Lines | Bytes |
|---|---|---|
| frontmatter | 1-6 | 758 |
| the `Story:` and state lines | 7-12 | 66 |
| `head` | 13-42 | 1,834 |
| `PLANNED` | 43-167 | 8,625 |
| `RED` | 168-187 | 1,405 |
| `GREEN` | 188-301 | 7,297 |
| `GATES` | 302-462 | 10,739 |
| `REVIEW` | 463-505 | 2,953 |
| `returns` | 506-555 | 3,291 |
| `rules` | 556-625 | 4,803 |
| `finish` | 626-629 | 323 |
| whole file | 1-629 | 42,094 |

Printed per phase, as a share of the 41,270 bytes from line 13 on: PLANNED
18,876 (45.7%), RED 11,656 (28.2%), GREEN 17,548 (42.5%), GATES 20,990
(50.9%), REVIEW 13,204 (32.0%). The always-printed parts are 10,251. C-3's
paragraph adds its own bytes (about 450 with its two empty lines) to every
count and to the whole. Against the first pass (`d495ae7`): the whole grew
from 37,324, GREEN from 5,720 and GATES from 7,987, RED from 1,097;
PLANNED, REVIEW and `returns` are unchanged.

**C-9. Floors (executed counts on `a655175`, from `floors.conf`).**
`procedure` 193, `refresh` 215, `selftest-needed` 1,171 and `shipped-docs`
24 rise with the new assertions; `attest` 226, `boundaries` 751, `dispatch`
312, `phase` 73, `policy` 17, `reporting` 27, `run-queue` 934 and `story` 97
keep their counts, since AC-5 removes no assertion. RED reads the executed
counts; GREEN raises `floors.conf` and the copy of each count in
`floors.test.sh` (its `COUNTS` table, from line 141) in the same commit.

*Amended in RED, 2026-12-04 (test-developer):* RED raises them, as every
earlier story's RED has (HARNESS-135's three entries at the foot of
`floors.conf`), because every new assertion is unconditional and the
executed count is the same in RED and GREEN. The values are in
`## Handoff: RED -> GREEN`. GREEN leaves both files alone unless a count it
measures differs, and then says why.
`selftest.test.sh` holds no copy since HARNESS-131 and is not written.
`_lib.sh` changes, so `selftest.sh --changed` selects every suite for this
story. `.claude/harness/VERSION` goes from 155 to the next free number.

**C-10. Shared files.** HARNESS-138 (PLANNED, runs after this story) also
writes `.claude/tests/run-queue.test.sh`, `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh` and `.claude/harness/VERSION`. It is two
waves, not a dependency: this story changes one line of the run-queue suite
(1855) and no count of it.

**No existing export changes signature.** `procedure_view` and
`scripts/procedure.sh` are new. What changes is where pinned text is kept,
and C-6 is the list of everything that reads it.

## Deferred verifications

The budget is `rules.md`, "Mutation work per story": DV-1 is the central
claim's "defect put back" and its real-line probe in one, DV-4 is the
real-line probe the one changed rule over the tree owes. DV-2 and DV-3 are
observations, not mutations. The ten suites whose read site moves need no
mutation each: a suite RED did not move to the view fails by itself on the
real tree as soon as GREEN empties the command file.

**DV-1. The pins read the file that now holds the text (a real line, and the
story's "defect put back").** With the `**GATES → REVIEW.**` marker line
changed in the real `.claude/harness/procedure.md`, the procedure suite
must fail in two ways: its guard over the real tree reports
`.claude/commands/advance-story.md: has no `**GATES → REVIEW.**` paragraph`,
which shows the pins follow the moved text, and AC-1's run over the real
file for a story at GATES begins `procedure: printing every block:`, which
shows the script fails open on the real file. RED cannot run it: the file
does not exist in RED. **Owner: GATES.**

    bash scripts/mutate.sh .claude/harness/procedure.md 's/^\*\*GATES → REVIEW\./**GATE → REVIEW./' -- bash scripts/selftest.sh procedure

Result, GATES 2026-12-04, on 8a10771: the mutation changed line 298
(`**GATES → REVIEW.**` to `**GATE → REVIEW.**`); the suite went red both
ways, then the file was restored and verified byte for byte.

    procedure: 400 passed, 32 failed
    FAIL procedure_problems over the real tree prints nothing: ...
         actual:   .claude/commands/advance-story.md: has no `**GATES → REVIEW.**` paragraph
    FAIL AC-1 a feature story at GATES: stdout is, byte for byte, the parts head,GATES,returns,rules,finish as this suite cuts them
         actual:   differs: expected 10717 bytes, got 41867; first lines: procedure: printing every block: the line beginning `**GATES → REVIEW.**` is missing|...
    === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_harness_procedure.md.20261204T135851Z.742.bak) ===

**DV-2. The move lost nothing.** The body of the command file on the merge
base, from the `Act as` line to the end, must equal
`.claude/harness/procedure.md` with C-3's inserted block taken out. Paste
the command and its empty output, or the diff if there is one. A suite
cannot hold this: the base branch's file is not in the tree under test.
**Owner: GATES.** The second awk was run at PLANNED against a scratch copy
with a block inserted as C-3 says, and gave no difference:

    diff <(git show "$(git merge-base main HEAD)":.claude/commands/advance-story.md | awk 'f || index($0, "Act as the **lead-po** orchestrator") == 1 { f = 1; print }') <(awk 'index($0, "This text may show only") == 1 { skip = 1; held = 0; next } skip { if ($0 == "") skip = 0; next } held { print prev } { prev = $0; held = 1 } END { if (held) print prev }' .claude/harness/procedure.md)

Result, GATES 2026-12-04, on 8a10771: the command printed nothing and
exited 0.

    $ diff <(git show "$(git merge-base main HEAD)":.claude/commands/advance-story.md | awk ...) <(awk ... .claude/harness/procedure.md)
    dv2 exit=0

**DV-3. The runtime does what C-4 assumes.** The first `/advance-story` of
this story's own run after GREEN (the GREEN → GATES invocation) shows whether
the short command file works where it is used: paste the first and last line
of the procedure text that invocation carried, and say whether it held the
`**GREEN → GATES.**` block and no `**PLANNED → RED.**` block, whether `$1`
arrived as the story id (a first line `procedure: printing every block: no
story id was given` means it did not), and whether the `` !` ` `` line
needed a permission prompt. If the session had loaded the old command file
and still injected everything, write `WAIVED` with that reason and a
`## Notes` line saying the next story's first invocation records it. No
suite can observe what the runtime injects. **Owner: GATES.**

Result, GATES 2026-12-04: WAIVED. The GREEN → GATES step ran in a session
that had loaded the old command file at its first `/advance-story` (before
this story's GREEN), and the procedure text it carried was the old whole
file, so this invocation observed nothing about the short one. The next
story's first `/advance-story` invocation records it (`## Notes`).

**DV-4. The shipped-docs rule sees the real procedure file.** With a
`docs/` path no `docs-shipped.conf` row covers appended to the first line of
the real `.claude/harness/procedure.md`, the shipped-docs suite's guard over
the real tree must report `.claude/harness/procedure.md` and that path. RED
cannot run it: the file does not exist in RED, and the fixture control of
AC-5 passes on arrival because the rule lives in the suite. **Owner:
GATES.**

    bash scripts/mutate.sh .claude/harness/procedure.md '1s|$| See docs/wiki/h136-not-shipped.md|' -- bash scripts/selftest.sh shipped-docs

Result, GATES 2026-12-04, on 8a10771: the guard over the real tree named
the procedure file and the path; the file was restored and verified.

    1 + Act as the **lead-po** orchestrator and advance this story by **one phase only**, See docs/wiki/h136-not-shipped.md
    FAIL shipped_docs_problems over the real tree prints nothing: every docs/ path a command, agent or skill names is shipped or declared written
         actual:   .claude/harness/procedure.md: names docs/wiki/h136-not-shipped.md, which docs-shipped.conf neither ships nor declares written
    shipped-docs: 26 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_harness_procedure.md.20261204T140301Z.4378.bak) ===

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
- PLANNED (second pass, after HARNESS-134, 137 and 135 merged), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-04; no override reported.
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-04; none.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-04; no override.
- RED (R-1, second dispatch: the attested runs), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-04; no override.
- GREEN (after diff review round 1), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-04; no override.

## Out of scope

- Any change to what the procedure says. HARNESS-134 and 135 change it; this
  story moves it and adds C-3's one paragraph.
- A file per phase, or generating the command file from fragments.
- The other commands (`plan-story`, `plan-product`, `status`, `audit-mutations`,
  `security-audit`), the agents' own files, `rules.md` and `CLAUDE.md`'s
  per-turn size. The audit measured those separately.
- `scripts/phase.sh`: it does not print the next block when the phase is
  set. The orchestrator asks for it.
- Shortening the always-printed parts, or dropping `returns` from phases
  that cannot return. The request for this story keeps them.
- Editing the fixtures of the eleven suites, or renaming the path their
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

All harness suites, bash only, one fixture tree per case. Every new
assertion runs unconditionally, so each suite's executed count is the same
in RED and GREEN.

| AC | Where | Level | What falsifies it |
|---|---|---|---|
| AC-1 | `procedure.test.sh`, "HARNESS-136 AC-1" | script, run in a fixture tree holding copies of the real `scripts/` and `.claude/hooks/` and a copy of the real `.claude/harness/procedure.md` | stdout compared with `cmp` against `head,<P>,returns,rules,finish` cut by the suite's own awk (`h136_cut`) over C-2's nine markers, every `$1` made the id; one story per phase; controls: the other four blocks' first lines absent, the first line not `procedure:`; a `fix` story gets its block |
| AC-2 | same file, "HARNESS-136 AC-2" | script | `--parts phase` for each phase, `phase,returns,rules`, `GATES` for a RED story, `finish,head` (order given), `all`; `all` over a DONE story and over a file missing a marker (no reason line); usage: unknown part, unknown beside known, wrong case, `all` combined, unknown option, unknown part with no id and with no procedure file (exit 2, empty stdout, one `usage:` line) |
| AC-3 | same file, "HARNESS-136 AC-3" | script, over a synthetic procedure file | every C-1 reason, each with no `--parts` and with `--parts phase,returns,rules`: empty id, `../x`, `a/b`, no story file, DONE, SCAFFOLD, no `phase:`, empty `phase:`, bootstrap (at SCAFFOLD, so the type wins), chore, spike; no argument; `--parts` first; each of the nine markers moved off column 0 and repeated; no procedure file (exit 1, empty stdout, one stderr line naming the path) with an id, without, and with `--parts all`; control: a feature story at GREEN |
| AC-4 | same file, "HARNESS-136 AC-4" | file read, and script byte counts | `h136_cmd_problems` over the real command file (a655175's frontmatter, read out, plus the one entry; each `!` line once; no marker line; body at most 1,200 bytes); each phase's print at most 60% of `--parts all`; controls: 100% of itself, an empty print, a655175's command file (four lines), C-4's file (silent), and one regression per clause |
| AC-5 | the eleven suites' read sites; `procedure.test.sh` "HARNESS-136 AC-5"; `shipped-docs.test.sh` | guard over fixtures | a compliant fixture moved apart into the short command file and a procedure file stays silent for `procedure_problems` and `route_problems`; a regression inside the moved text and a missing tool are still reported; controls: the short file alone reports the GATES → REVIEW paragraph (and step 1) missing; the procedure file is scanned for `docs/` paths and listed by `scanned_files` |
| AC-6 | `procedure.test.sh`, "HARNESS-136 AC-6" | file read | `h136_ac6_problems` over the real tree: the tool entry, the `!` line once, a paragraph holding `` `bash scripts/procedure.sh $1 --parts phase` `` and `bash scripts/phase.sh set`, lead-po's `## Orchestrating` naming `bash scripts/procedure.sh`; control: the real files with `procedure.sh` made `nothing.sh` give exactly four lines |
| AC-7 | `refresh.test.sh`, "HARNESS-136 AC-7" | script, two fixture upstream repositories | the project gains the file equal to upstream's, one `REPLACED` line; a never-shipped copy is `LOCAL`; previous-release and current copies are not; control: the script with the path removed (shipped by upstream too, so no hand-over) leaves the short command file and no procedure |
| AC-8 | `selftest-needed.test.sh`, "HARNESS-136 AC-8" | script over `h115_real` | `--suites` for the one changed path prints the eleven names, the header, one `mentioned` reason line each, and `not selected (fixture-only): refresh`; control: the same suites with every whole mention made a longer path print `all`, mapped by no rule |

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

Written by the RED `test-developer` dispatch, 2026-12-04 (resolved Opus 5.5,
`claude-opus-5-5`, no override). Timings are a local Windows run; none is
from CI.

### Commands

    bash scripts/attest.sh -- bash scripts/selftest.sh procedure
    bash scripts/attest.sh -- bash scripts/selftest.sh refresh

Those two are red, and are the ones GREEN turns green. Each of these must
stay green, with its count unchanged (AC-5):

    bash scripts/attest.sh -- bash scripts/selftest.sh <suite>
      attest boundaries dispatch phase policy reporting run-queue story
      selftest-needed shipped-docs floors

`_lib.sh` changes, so `selftest.sh --changed` selects every suite for this
story. Run them one at a time; `boundaries` took 35 minutes and `run-queue`
20 here, `selftest-needed` 9, `procedure` 1.5.

### What GREEN writes, and what it does not

GREEN writes (Contract C-1 to C-5, C-9's VERSION):

- `scripts/procedure.sh`, new (C-1, as amended: an argument list whose first
  argument is `--parts` has no id).
- `.claude/harness/procedure.md`, new: line 13 of the command file on
  `a655175` to the end, byte for byte, plus C-3's paragraph between
  `section by line range.` and `Then, based on the story's current phase:`.
- `.claude/commands/advance-story.md`: a655175's frontmatter with
  `Bash(bash scripts/procedure.sh:*)` added once (anywhere in the list), and
  C-4's five-line body.
- `.claude/commands/complete-story.md`: the entry; the line
  `` !`bash scripts/procedure.sh $1 --parts phase,returns,rules` `` once; one
  paragraph holding both `` `bash scripts/procedure.sh $1 --parts phase` ``
  (backticks included, wrapping allowed) and `bash scripts/phase.sh set`.
- `.claude/agents/lead-po.md`: `## Orchestrating` names
  `bash scripts/procedure.sh` (C-5's sentence).
- `scripts/refresh-harness.sh`: the path in the LOCAL list (line 307 on) and
  the REPLACED list (line 436 on); the summary text (C-5).
- `CLAUDE.md` (C-5; no test reads the new line), `.claude/harness/docs-shipped.conf`
  (the comment only; no row), `.claude/harness/VERSION`.

GREEN does not write: any file under `.claude/tests/` (`_lib.sh`'s
`procedure_view`, the eleven read sites, the new assertions, `floors.conf`
and `floors.test.sh` are all done; C-9 amended).

### The shape the tests already pin

**`scripts/procedure.sh`** is run as `bash scripts/procedure.sh [args]` from
the root of a fixture tree that holds only copies of the real `scripts/` and
`.claude/hooks/`, `.claude/harness/procedure.md` (swapped per case, or
absent), and `docs/backlog/stories/<id>.md`. No `paths.conf`, no
`phases.conf`, no git repository. It must find its tree from its own path and
need nothing else.

- stdout is compared **byte for byte** (`cmp`) with the suite's own cut: each
  printed line is the file's line unchanged (a CR kept if the file has one)
  followed by `\n`, every `$1` made the id. A part is its marker line to the
  line before the next marker in C-2's order; `finish` to the end.
- `--parts all` with a valid id: the whole file with `$1` replaced. A
  fail-open case: the reason line, then the whole file, `$1` replaced when the
  id is valid (so `NOPE-1 has no story file` prints `NOPE-1` for `$1`), left as
  `$1` when there is none or it is invalid.
- Exit 2: stdout empty, stderr exactly one line, beginning `usage:`. Exit 1
  (no procedure file): stdout empty, stderr exactly one line containing
  `.claude/harness/procedure.md`. Stderr is not constrained on exit 0.
- Fixture story frontmatter: `id`, `title`, `type`, `status`, `phase`,
  `branch`; one case has no `phase:` line, one has `phase: ` empty; both are
  `(none)`.

Not constrained, so GREEN's choice: the usage text after `usage:`; the
missing-file message's words beyond the path; stderr on fail-open; the
order between two marker problems in one file; whether `--parts` with no
list is a usage error; a story with no `type:`; how the script reads the
frontmatter, as long as `phase:` and `type:` are read as
`scripts/story.sh frontmatter` reads them.

**`procedure_view <root>`** (`_lib.sh`, a test helper, written): `cat` of
the command file, then, if the procedure file exists, `printf '\n'` and
`cat` of it.

### The red, from the attested logs

`procedure`, tree `b4d9c29`, `last: 1 of 1 harness suite(s) FAILED.`, log
`.claude/state/attest-logs/20261204T031655Z.15654.log`:

    procedure: 230 passed, 202 failed
    FAIL procedure  did 230 units of work, below the floor of 432 in .claude/tests/floors.conf

    FAIL HARNESS-136: the real tree has .claude/harness/procedure.md
         expected: yes
         actual:   no
    FAIL HARNESS-136: the real tree has scripts/procedure.sh
    FAIL HARNESS-136 C-2: each of the nine marker lines begins exactly one line of the real procedure file
         expected: 111111111
         actual:   000000000
    FAIL AC-1 a feature story at PLANNED: exits 0
         expected: 0
         actual:   127
    FAIL AC-1 a feature story at PLANNED: stdout is, byte for byte, the parts head,PLANNED,returns,rules,finish as this suite cuts them
         expected: same
         actual:   the expected text is empty (no procedure file to cut)
    FAIL AC-3 [no --parts] an empty id: the first line is the reason, exactly
         expected: procedure: printing every block: no story id was given
         actual:
    FAIL AC-3 [no --parts] an empty id: then the whole file, byte for byte
         expected: same
         actual:   differs: expected 842 bytes, got 0; first lines:
    FAIL AC-3 no procedure file [F-GREEN]: exits 1
         expected: 1
         actual:   127
    FAIL AC-4 h136_cmd_problems over the real advance-story.md prints nothing: ...
         actual:   .claude/commands/advance-story.md: its frontmatter is not the one on a655175 with `Bash(bash scripts/procedure.sh:*)` added
         .claude/commands/advance-story.md: its body does not carry `!`bash scripts/procedure.sh $1`` exactly once
         .claude/commands/advance-story.md: carries a marker line of the procedure
         .claude/commands/advance-story.md: its body is over 1,200 bytes
    FAIL AC-4 the print for a story at GATES (0 bytes) is at most 60% of --parts all (0 bytes)
    FAIL AC-6 h136_ac6_problems over the real tree prints nothing: ...
         actual:   .claude/commands/complete-story.md: allowed-tools lacks `Bash(bash scripts/procedure.sh:*)`
         .claude/commands/complete-story.md: its body does not carry `!`bash scripts/procedure.sh $1 --parts phase,returns,rules`` exactly once
         .claude/commands/complete-story.md: does not say to read each phase's block with `bash scripts/procedure.sh $1 --parts phase` on entering it, after `bash scripts/phase.sh set`
         .claude/agents/lead-po.md: its `## Orchestrating` does not name `bash scripts/procedure.sh`

Why it is the right red: 73 of the 202 are `exit 127`, the script not
existing; the byte comparisons fail on no output (and the AC-1/AC-2 ones on
an empty expectation, which `h136_same` refuses rather than passing two empty
files as equal); AC-4 and AC-6 fail on exactly the clauses the old command
files lack. No failure is a syntax error, a missing helper or a fixture
fault: the same suite, run against a scratch prototype of the script and the
moved files outside the repository, gave `procedure: 432 passed, 0 failed`.

`refresh` (red output from the run at tree `841b5c0`; the run on the final
tree is recorded below in the per-suite table):

    FAIL AC-7: the project, which had none, now has the procedure file, equal to upstream's
         expected: same
         actual:   differs or absent
    FAIL AC-7: and it is REPLACED as an upstream-owned single file, once
         expected: 1
         actual:   0
    FAIL AC-7: a project procedure file upstream never shipped is named LOCAL, once
         expected: 1
         actual:   0
    FAIL AC-7 precondition: the script names the procedure file, so taking it out changes the script
         expected: yes
         actual:   no
    refresh: 221 passed, 4 failed

### Watched red before the fix, for the assertions RED itself turned green

Three groups go green in RED, because RED owns what satisfies them. Each was
run red first, in that order:

1. **AC-8** (`selftest-needed`). Written with the path built from two halves,
   run before any suite named the file; tree `fedc01b`, `last: 1 of 1 harness
   suite(s) FAILED.`, log `.claude/state/attest-logs/20261204T014828Z.1151.log`:

       FAIL AC-8: ... [from root]: stdout is exactly the pinned list
            expected: attest
            boundaries
            ...
            story
            actual:   all
       FAIL AC-8: ... [from root]: stderr's first line is exactly the pinned header
            expected: selftest-needed: suites — 11 of 38 selected from 1 harness path(s) changed against main (merge-base 15d1469)
            actual:   selftest-needed: suites — all: .claude/harness/procedure.md is mapped by no rule; defaulting to every suite
       selftest-needed: 1181 passed, 32 failed

   Then the eleven mentions and refresh's `# fixture-only:` entry were added:
   `selftest-needed: 1213 passed, 0 failed`, log
   `.claude/state/attest-logs/20261204T031009Z.1722.log`. That first red is
   also AC-8's control observed on the real suites: with no suite naming the
   path the change prints `all`.
2. **AC-5 in `procedure.test.sh`** (the moved-apart fixtures). Written while
   `procedure_problems` and `route_problems` still loaded the command file;
   tree `765fd78`, log `.claude/state/attest-logs/20261204T020008Z.1618.log`:

       FAIL AC-5: the compliant fixture moved apart (short command file, procedure file) is still silent
            expected:
            actual:   .claude/commands/advance-story.md: has no `**GATES → REVIEW.**` paragraph
       FAIL AC-5: the HARNESS-101 fixture moved apart is still silent for route_problems
            expected:
            actual:   .claude/commands/advance-story.md: GATES → REVIEW has no step 1

   Then both loads became `load <(procedure_view "$root")`, and all four pass.
3. **AC-5 in `shipped-docs.test.sh`**. Before `scanned_files` listed the
   file; tree `841b5c0`, log
   `.claude/state/attest-logs/20261204T020341Z.1666.log`:

       FAIL HARNESS-136 AC-5: the procedure file is scanned when it exists, and a docs/ path it names that no row covers is reported, naming that file and that path
            expected: .claude/harness/procedure.md: names docs/wiki/h136-not-shipped.md, which docs-shipped.conf neither ships nor declares written
            actual:

The ten other read-site moves are behaviour-preserving on today's tree (the
view of a tree with no procedure file is the command file) and have no
assertion of their own: per Deferred verifications, a suite whose site was
not moved fails on the real tree as soon as GREEN empties the command file.
RED checked that against the scratch prototype: with the moved files in
place, `dispatch` 312/0, `attest` 224/2 (the two are the prototype copy's
missing `.claude/state/README.md`, not this story), `story` 97/0, `policy`
17/0, `reporting` 27/0, `phase` 73/0, `shipped-docs` 27/0, `refresh` 225/0;
and for `boundaries`, `run-queue` and `selftest-needed`, their read
expressions over the prototype's view found the anchor, the three GREEN →
GATES needles, and step 2's first line exactly once.

### Assertions that pass on arrival, and what earns each

| Suite | Assertions | Why green now | Earned by |
|---|---|---|---|
| procedure | AC-1 controls: the other four blocks' first lines absent (5), the first line not `procedure:` (5) | the script prints nothing | prototype mutations: printing `all` for every phase made all five "absent" controls red; failing open for every phase made all five first-line controls red (outputs kept outside the repo; one run each, prototype restored and checked with `cmp`) |
| procedure | AC-2 usage "prints nothing on stdout" (7); AC-3 no-procedure-file "prints nothing on stdout" (3) | no script, no stdout | the paired exit-status and stderr assertions are red now |
| procedure | AC-4 controls (8): 100% of itself, an empty print, a655175's command file (four lines), C-4's file silent, one regression per clause | they exercise `h136_cmd_problems` and `h136_share_ok` on built inputs | each is itself the control for the real-tree assertion, which is red |
| procedure | AC-5 controls (2): the short command file alone reports the GATES → REVIEW paragraph, and step 1, missing | true before and after the move | they are the criterion's named controls |
| procedure | AC-6 control (1) and its two fixtures (2) | the real files on this tree are a655175's | the real-tree assertion is red with exactly the control's four lines |
| refresh | AC-7 exit 0, the command file replaced, the two not-LOCAL controls, the path-removed control (exit 0; short file, no procedure) | the script's list does not name the path yet, so removing it changes nothing | the precondition beside it is red now and goes green with GREEN's edit; prototype run: 225/0 |
| shipped-docs | a procedure file naming only a declared path is silent | control | its sibling assertions were watched red |
| selftest-needed | AC-8 control (8) | the copies name no clean hit | the first AC-8 run, above, is the same observation over the unaltered suites |

### Negative controls: expected and measured

In RED the script does not exist, so the AC-1 to AC-4 controls ran against
nothing. The "prototype" column is a scratch implementation RED wrote outside
the repository to check the suite could be satisfied and that its controls
fire; GREEN confirms each number against the shipped script and file.

| Control | Threshold | Expected after GREEN | Measured in RED (repo) | Measured on the prototype |
|---|---|---|---|---|
| AC-4 share, PLANNED | at most 60% of `--parts all` | about 46% | 0 / 0, refused | 19,385 of 41,741 bytes, 46.4% |
| AC-4 share, RED | 60% | about 29% | refused | 12,100, 29.0% |
| AC-4 share, GREEN | 60% | about 43% | refused | 18,014, 43.2% |
| AC-4 share, GATES | 60% | about 51% | refused | 21,471, 51.4% |
| AC-4 share, REVIEW | 60% | about 33% | refused | 13,699, 32.8% |
| AC-4 `--parts all` against itself | over 60% | 100%, `no` | `no` (0 bytes refused) | 100%, `no` |
| AC-4 command body | at most 1,200 bytes | about 144 | 41,336 (a655175's body: 42,094 less the 758-byte frontmatter) | 144 |
| AC-4 a655175's command file | four lines | four lines | four lines | four lines |
| procedure file size | none | 41,681 bytes (41,270 + C-3's 411) | absent | 41,681 |
| AC-1 other blocks' first lines | none present | none | none (vacuous: no output) | none; 5 of 5 red under "print all" |
| AC-1 first line `procedure:` | absent | absent | absent (vacuous) | absent; 5 of 5 red under "always fail open" |
| AC-5 short command file, no procedure file | exactly one line | `has no **GATES → REVIEW.** paragraph`; route: `has no step 1` | the same | the same |
| AC-6 a655175's files | four lines | four | four | four |
| AC-7 path removed from the script | short command file, no procedure | `short absent` | `short absent` | `short absent` |
| AC-8 no suite names the path | `all`, mapped by no rule | `all` | `all` (the first run) | not run |

The prototype's byte counts use story ids of five characters; the suite's
ids are `F-<PHASE>`, so its counts differ by a few bytes per `$1`, well
inside the line.

### The attested runs on the final RED tree

Every record below is on tree `b4d9c29` (the work hash after the last test
change; story edits do not move it) and is `fresh` under
`bash scripts/attest.sh check -- bash scripts/selftest.sh <suite>`. Logs
are under `.claude/state/attest-logs/`.

| Suite | exit | `last:` | Count | Log |
|---|---|---|---|---|
| procedure | 1 | `1 of 1 harness suite(s) FAILED.` | 230 passed, 202 failed | `20261204T031655Z.15654.log` |
| refresh | 1 | `1 of 1 harness suite(s) FAILED.` | 221 passed, 4 failed | `20261204T032237Z.4712.log` |
| selftest-needed | 0 | `1 harness suite(s) passed.` | 1,213, 0 | `20261204T031009Z.1722.log` |
| shipped-docs | 0 | `1 harness suite(s) passed.` | 27, 0 | `20261204T032217Z.4009.log` |
| attest | 0 | `1 harness suite(s) passed.` | 226, 0 | `20261204T032546Z.10661.log` |
| boundaries | 0 | `1 harness suite(s) passed.` | 751, 0 | `20261204T033703Z.33368.log` |
| dispatch | 0 | `1 harness suite(s) passed.` | 312, 0 | `20261204T032809Z.15894.log` |
| phase | 0 | `1 harness suite(s) passed.` | 73, 0 | `20261204T032121Z.1956.log` |
| policy | 0 | `1 harness suite(s) passed.` | 17, 0 | `20261204T032043Z.398.log` |
| reporting | 0 | `1 harness suite(s) passed.` | 27, 0 | `20261204T032112Z.1649.log` |
| run-queue | 0 | `1 harness suite(s) passed.` | 934, 0 | `20261204T032908Z.18005.log` |
| story | 0 | `1 harness suite(s) passed.` | 97, 0 | `20261204T032205Z.3573.log` |
| floors | 0 | `1 harness suite(s) passed.` | 9, 0 | `20261204T031802Z.18231.log` |

`bash scripts/attest.sh -- bash scripts/gates.sh --fast`: exit 0,
`last: All required gates passed (0 ran, 5 unconfigured, 0 known).`, log
`20261204T031903Z.1030.log`. Every gate in this repository's `project.conf`
is unconfigured, so the shape check here is the suites above;
`bash scripts/check-sigpipe.sh` and `bash scripts/check-grep-count.sh` both
report 0 findings over the 69 shell files.

### Expected counts per suite after GREEN

| Suite | Floor before | Floor now (RED) | RED run on the final tree | After GREEN |
|---|---|---|---|---|
| procedure | 193 | 432 | 230 passed, 202 failed | 432, 0 |
| refresh | 215 | 225 | 221 passed, 4 failed | 225, 0 |
| selftest-needed | 1,171 | 1,213 | 1,213, 0 | 1,213, 0 |
| shipped-docs | 24 | 27 | 27, 0 | 27, 0 |
| attest, boundaries, dispatch, phase, policy, reporting, run-queue, story | 226, 751, 312, 73, 17, 27, 934, 97 | unchanged | each at its floor, 0 failed | the same |
| floors | 9 | 9 | 9, 0 | 9, 0 |

### C-6's callers, checked against the tree

`git grep -n 'advance-story' a655175 -- .claude/tests` and
`git grep -n 'claude/commands' a655175 -- scripts .claude/hooks .github .claude/harness .claude/tests`
were re-run in RED. Every suite they return is either one of C-6's eleven or
one of its six non-readers, plus `gates.test.sh`, which C-6 does not list:
it writes `.claude/commands/x.md` into its own fixture (lines 866-991) and
reads no command file, so it does not change. No other glob reader of
`.claude/commands/*.md` exists beyond `shipped-docs` and `reporting`'s
command-directory loop. One read site C-6 missed is now moved and recorded in
C-6 (amended): `policy.test.sh`'s `mutation-tester` / `--gate mutation`
loop.

### Deferred verifications

DV-1, DV-2, DV-3 and DV-4 are GATES-owned and RED declines all four:
`.claude/harness/procedure.md` does not exist in RED, so neither mutation
(DV-1, DV-4) has a line to mutate, the DV-2 diff has no second file, and
DV-3 observes a runtime injection that only GREEN's command file produces.
None was run.

### Discovered, for GREEN

- `$1` is replaced in every printed line when the id is valid, `--parts all`
  and fail-open output included (C-1 says so; the tests pin it).
- The C-3 paragraph as worded holds none of `OLD_READ`, `COUNT_RE`,
  `mutation-tester` or step 2's first line; the prototype passed every suite
  that guards those.
- `complete-story`'s paragraph that carries the span must also carry
  `bash scripts/phase.sh set`, as C-4's wording does; the tests read the
  paragraph with its lines joined, so it may wrap.
- Do not add a `$REPO_ROOT/.claude/harness/procedure.md` read to any suite:
  AC-8's list counts on `refresh` staying fixture-only, and on the eleven
  naming the path as they do now.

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


### R-1 (procedure.sh does not detect markers out of order)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-04, diff review round 1, finding 1

The user chose to fix all three round-1 findings (2026-12-04). This return
adds tests; it corrects none. The test-developer fills in below which test,
what it asserts, and the red it was watched to give.

- **Which test.** `.claude/tests/procedure.test.sh`, new describe
  "HARNESS-136 AC-3 (R-1): markers present once but out of order print every
  block, with the reason first", one new assertion in "HARNESS-136 the real
  tree", and two new helpers beside `h136_variant`: `h136_move <i> <j>`
  (the synthetic file with part `<i>` taken out and put back before marker
  `<j>`, every marker still once at column 0) and `h136_order <file>` (`in
  order`, or the first marker in C-2's order not after its predecessor).
  No existing assertion changed; none was wrong. The defect is in
  `scripts/procedure.sh`, which the tests did not exercise.
- **What it asserts.** Over four reordered files - the rules part above the
  returns part, the GATES block above the GREEN block, the GREEN block below
  the REVIEW block, the PLANNED block above the head - with no `--parts`,
  `--parts phase` and `--parts phase,returns,rules`, plus `--parts returns`
  and `--parts rules` (the reviewer's two observations) and `--parts GATES`:
  exit 0, the first line exactly
  ``procedure: printing every block: the line beginning `<marker>` is out of order``
  with the marker C-1's amended row names, then the whole file byte for byte.
  15 fail-open cases, 45 assertions. Beside them `h136_order`'s controls (in
  order over the synthetic file; out of order, at the expected marker, over
  each of the four), and over the real `.claude/harness/procedure.md` that
  the nine markers occur in C-2's order. +51 executed; procedure's floor
  432 -> 483 in `floors.conf` and `floors.test.sh`.
- **How found.** Diff review round 1, finding 1 (above): a scratch copy with
  the rules part moved above returns printed 0 bytes for `--parts returns`
  and rules plus returns for `--parts rules`, exit 0, no reason line.
- **What earns it.** These are new tests against code that lacks the
  behaviour, so the ordinary RED applies: the 30 reason-line and whole-file
  assertions must be red for the right reason - the script prints parts, or
  nothing, where the reason line belongs. A run of the new section alone, on
  a scratch copy against the GATES tree's `scripts/procedure.sh`, gave 54
  executed (3 of them the existing real-tree assertions), 30 failed, and each
  failure was a first line that is a part's line (or empty) and a byte count
  short of the whole file; e.g. `[--parts phase] the GREEN block moved below
  the REVIEW block` got 0 bytes. That scratch run is not the evidence: the
  attested run of the suite in this worktree, and its red, are pasted below
  by the second R-1 dispatch, which owns the runs. Passing on arrival, and
  why that is acceptable: the 15 `exits 0` assertions (the script already
  exits 0; they pin the fail-open exit, not the new check), the real-tree
  order assertion (the real file is in order) and the five `h136_order`
  controls, which are what earn the real-tree assertion - the same helper
  reads each reordered file as out of order inside the suite.
- **GREEN.** Adds the order check to the `bad` awk in `scripts/procedure.sh`
  (each marker's first line; fail open when one is not after the previous),
  and touches no test.

**The attested red (second R-1 dispatch, 2026-12-04).** These are new tests
against code that lacks the behaviour, so this red *is* the earning failure:
each assertion below ran against a `scripts/procedure.sh` that has no order
check and failed on exactly the property it pins. No `mutate.sh` probe is
needed, since there is no implementation of the behaviour to mutate. Run as
`bash scripts/attest.sh -- bash scripts/selftest.sh procedure`, record
`exit: 1`, `last: 1 of 1 harness suite(s) FAILED.`, tree
`eaa11328cd6acc18afdf124b67528cef5653ab5f` (the GATES tree plus the
uncommitted R-1 test and story edits). 483 units executed (453 + 30), which
is the new floor; 31 FAIL lines, and every one is an R-1 case except the
floor line, which follows from them (it counts passes, and all 483 pass once
GREEN lands). All 30 are the reason-line and whole-file assertions, two for
each of the 15 fail-open cases; no other procedure assertion failed. Excerpt
from the log, verbatim:

    procedure: 453 passed, 30 failed
    FAIL procedure  did 453 units of work, below the floor of 483 in .claude/tests/floors.conf
    1 of 1 harness suite(s) FAILED.

    FAIL AC-3 (R-1) [no --parts] the rules part moved above the returns part: the first line is the reason, exactly
         expected: procedure: printing every block: the line beginning `Rules for you as orchestrator:` is out of order
         actual:   Act as the **lead-po** orchestrator for F-GREEN, one phase only.
    FAIL AC-3 (R-1) [no --parts] the rules part moved above the returns part: then the whole file, byte for byte
         expected: same
         actual:   differs: expected 953 bytes, got 528; first lines: Act as the **lead-po** orchestrator for F-GREEN, one phase only.|Read `bash scripts/story.sh frontmatter F-GREEN` first.|
    FAIL AC-3 (R-1) [--parts phase] the PLANNED block moved above the head: the first line is the reason, exactly
         expected: procedure: printing every block: the line beginning `**PLANNED → RED.**` is out of order
         actual:   **PLANNED → RED.** Dispatch the test-developer for F-PLANNED.
    FAIL AC-3 (R-1) [--parts rules] the rules part above the returns part: the first line is the reason, exactly
         expected: procedure: printing every block: the line beginning `Rules for you as orchestrator:` is out of order
         actual:   Rules for you as orchestrator:
    FAIL AC-3 (R-1) [--parts GATES] the GATES block above the GREEN block: the first line is the reason, exactly
         expected: procedure: printing every block: the line beginning `**GATES → REVIEW.**` is out of order
         actual:   **GATES → REVIEW.** Then, in this order:
    FAIL AC-3 (R-1) [--parts GATES] the GATES block above the GREEN block: then the whole file, byte for byte
         expected: same
         actual:   differs: expected 944 bytes, got 235; first lines: **GATES → REVIEW.** Then, in this order:||

    log: .claude/state/attest-logs/20261204T163136Z.232270.log

The 30 by case (each case: "the first line is the reason, exactly" and "then
the whole file, byte for byte"): the rules part moved above the returns part,
the GATES block moved above the GREEN block, the GREEN block moved below the
REVIEW block, the PLANNED block moved above the head, each under no
`--parts`, `--parts phase` and `--parts phase,returns,rules` (24); the rules
part above the returns part under `--parts returns` and `--parts rules` (4);
the GATES block above the GREEN block under `--parts GATES` (2). The same
tree's `bash scripts/selftest.sh floors` exited 0 (9 passed; log
`.claude/state/attest-logs/20261204T163450Z.234934.log`) and
`bash scripts/gates.sh --fast` exited 0 (log
`.claude/state/attest-logs/20261204T163512Z.235554.log`; this project has no
configured stack gates, so it ran none).

**For GREEN.** Build the order check into the marker awk in
`scripts/procedure.sh` (the `bad` pass that already detects a marker missing
or repeated): record each marker's first line, and when a marker's line is not
after its predecessor's in C-2's order, fail open exactly as the other `bad`
reasons do - print every block, exit 0, first line
``procedure: printing every block: the line beginning `<marker>` is out of order``,
where `<marker>` is the first marker, walking C-2's order, whose first line
is not after the first line of the marker before it in C-2's order (amended
C-1). That walk is in C-2's order, not file order, and the tests pin the
difference: with the GREEN block moved below the REVIEW block, GREEN is still
after RED, so the named marker is `**GATES → REVIEW.**` (GATES now precedes
GREEN), not GREEN. Done when `bash scripts/attest.sh -- bash
scripts/selftest.sh procedure` reports 483 passed, 0 failed. Touch no test.

## Diff review

### Round 1 (2026-12-04)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file and started no run in the worktree; it ran beside the `--changed` self-test.

Scope: `git diff a655175 HEAD` at head `dd4d35a`, and the code it touches. Load assumed: one orchestrating session per worktree invoking `/advance-story` or `/complete-story` once per phase; 138 stories in this repository, 33 of them `chore`.

Read: story Acceptance criteria, Contract (C-1 to C-8), Amendments, Deferred verifications, Notes (not the RED → GREEN handoff); in full `scripts/procedure.sh`, the new `advance-story.md`, the head and `returns` parts of `.claude/harness/procedure.md`, and the diffs of `complete-story.md`, `lead-po.md`, `CLAUDE.md`, `docs-shipped.conf`, `refresh-harness.sh`, `_lib.sh`, `floors.conf`, `floors.test.sh` and the nine moved-read-site suites; `procedure.test.sh` 2164-2400; `refresh-harness.sh`'s hand-off to upstream's copy, `gated_stdin` in `.claude/hooks/lib.sh`, `doctor.sh`'s harness file check, and every `advance-story` mention outside `docs/` and the tests. Experiments in a scratch copy only: a reordered procedure file, odd argument shapes, a CRLF story, a quoted `phase:`.

What this change does: the per-phase procedure text moves out of the `/advance-story` command file into `.claude/harness/procedure.md`. `scripts/procedure.sh` prints only the block for the story's current phase plus four shared parts, and the whole file with a reason line whenever it is unsure. The two story commands inject its output, and eleven suites read the moved text through one helper.

**Should fix:**

1. **Markers out of order print an empty or mislabelled part, silently** (`scripts/procedure.sh:77-79`, `115-125`)
   - **What this is:** the check that decides whether the file can be cut safely, and the cut itself. A part runs from its marker to the line before the next marker in the fixed list.
   - **Problem:** the check counts each marker but never compares positions. With `Rules for you as orchestrator:` moved above `**Returning to RED from GREEN or GATES.**` in a scratch copy, `--parts returns` printed 0 bytes with exit 0 and no reason line, and `--parts rules` printed 8,096 bytes (rules plus returns) against 4,805 on the real file. A phase block moved the same way makes `--parts phase` print nothing. AC-3 says "It never prints fewer blocks than the whole."
   - **Fix:** in the `bad` awk of `scripts/procedure.sh`, record each marker's first line number and fail open when one is not after the previous one (``the line beginning `<marker>` is out of order``). Add the case to `.claude/tests/procedure.test.sh`, plus an order assertion on the real file. C-1's reason table gains a row.
   - **If we skip it:** a later edit that reorders `procedure.md` gives an orchestrator a phase with no procedure, or the wrong text under the right name, with every suite green.
   - **Route:** RED

2. **`/complete-story` points at a table it no longer receives** (`.claude/commands/complete-story.md:12`, `21-23`)
   - **What this is:** the command injects `--parts phase,returns,rules`, then says to read story sections "per `/advance-story`'s table".
   - **Problem:** that table is in the `head` part, which is not injected, and `advance-story.md` is now a 144-byte body. The paragraph saying how to fetch a block not shown is also in `head`, so on a return to RED nothing tells this orchestrator that the test-developer brief is in the `PLANNED` block.
   - **Fix:** in `.claude/commands/complete-story.md`, reword the pointer to "per the table `bash scripts/procedure.sh $1 --parts head` prints", and add one clause that a block not shown is `--parts <PHASE>`. AC-6's injected line stays; no suite pins the reworded sentence.
   - **If we skip it:** a `/complete-story` run guesses section names, reads the whole story, or reads the whole procedure file, the cost this story exists to remove.
   - **Route:** GATES

**Nice to have:**

3. **Three pointers still name the command file as where the text lives** (`README.md:491`, `.claude/skills/tdd-cycle/SKILL.md:117`, `scripts/doctor.sh:133`)
   - **What this is:** the README's manual-copy table of upstream-owned files, a skill's citation of a rule "in `/advance-story`", and doctor's check that the harness files exist.
   - **Problem:** copying by the README row gets the short command and the script but no procedure file, so `/advance-story` gets exit 1 and no procedure. The skill reader opens a five-line file. Doctor does not report a missing `procedure.md`.
   - **Fix:** add `procedure.md` to the `README.md` row and to the file loop in `scripts/doctor.sh`; change the citation in `.claude/skills/tdd-cycle/SKILL.md` to `.claude/harness/procedure.md`.
   - **If we skip it:** a hand-refreshed consumer finds the gap at its first `/advance-story`. `refresh-harness.sh` itself is safe: it hands over to upstream's copy of itself.
   - **Route:** GATES

On the five points the brief raised: (1) is finding 2; (2) the CLAUDE.md row is not a finding (no criterion covers it, the deviation is recorded in Notes, the pin predates this story); (3) is finding 1; (4) nothing else that reads the text finds nothing beyond finding 3, and `gated_stdin` drops harness markdown so the gate stamp is unaffected; (5) an empty `$1`, `''`, and `--parts ...` as the first argument each fail open with `no story id was given`, exit 0.

Not checked: what the runtime does with the `!` lines (DV-3 waived): `$1` substitution, a permission prompt, and any cap on injected output. The fail-open output is 41,867 bytes, what every `chore`, `bootstrap` and `spike` story gets; the next story's first `/advance-story` should record the byte count it received. No mutation or suite was run by the reviewer.

Verdict: Ship.

Route labels checked by the orchestrator: `scripts/procedure.sh`, `.claude/tests/procedure.test.sh`, `.claude/commands/complete-story.md`, `.claude/skills/tdd-cycle/SKILL.md` and `scripts/doctor.sh` classify `harness`, `README.md` `docs`; every label can be followed.

### Round 2 (2026-12-04)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file in the worktree and started no run there; experiments ran in a scratch copy only. It ran beside the `--changed` self-test on b8034ed.

Scope: `git diff dd4d35a HEAD` at head `b8034ed` (6795c82 RED R-1, cc19efd GREEN, b8034ed GATES), and the code it touches.

Read: round 1's report, `Regressions` R-1, AC-3, C-1 with its amended reason table, C-10, the end of `Notes`; in full `scripts/procedure.sh`, the diffs of `procedure.test.sh`, `floors.conf`, `floors.test.sh`, `complete-story.md` (1-45), `README.md` and `tdd-cycle/SKILL.md`; `scripts/doctor.sh`'s harness-file loop, `make_fixture` in `.claude/tests/_lib.sh`, `HARNESS-138.md`'s frontmatter and context, and the real output of `--parts head` and `--parts returns`.

**Round 1's findings:** 1 resolved (the check runs after the missing and repeated checks and compares all eight pairs; `emit` cuts on the same first lines; finish moved above rules gave ``the line beginning `Finish by reporting` is out of order``; the R-1 rows pin the wording, the whole-file output, C-2 order rather than file order, and the loop's lower bound, not its upper bound: finding 4). 2 resolved (`--parts head` prints the table; the test-developer brief is in the `PLANNED → RED` block; AC-6's line unchanged; no other suite pins the reworded sentence). 3: README and skill parts resolved (the cited rule is at `procedure.md:594`); the doctor deferral's reason holds, but its destination does not carry it (finding 5).

**Should fix:**

4. **Nothing fails if the order check stops one marker short** (`scripts/procedure.sh:125`, `.claude/tests/procedure.test.sh:2577-2582`)
   - **What this is:** the loop comparing each marker's line with the previous one's, and the four reordered files that test it.
   - **Problem:** no row makes `Finish by reporting` the first marker out of order, and `h136_move` cannot move the last part. With the loop changed to `i < n` in a scratch copy and finish above rules, `--parts rules` printed 0 bytes, exit 0, no reason line. (That the suite stays green on this mutant is read from the rows, not run.)
   - **Fix:** in `.claude/tests/procedure.test.sh`, add a reordered file with finish above rules expecting ``the line beginning `Finish by reporting` is out of order``; `h136_move` must handle the last part; floors move; earned with the `i < n` mutation through `scripts/mutate.sh`.
   - **If we skip it:** a later edit that shortens the loop, or adds a tenth marker without extending it, brings back round 1's defect for the last part with every suite green. The shipped code is correct today.
   - **Route:** RED

**Nice to have:**

5. **The doctor part is deferred to a story that does not carry it** (`docs/backlog/stories/HARNESS-136.md` Notes, `docs/backlog/stories/HARNESS-138.md`)
   - **What this is:** the note sending round 1 finding 3's `scripts/doctor.sh` part to HARNESS-138.
   - **Problem:** HARNESS-138 mentions neither `doctor.sh` nor `procedure.md`, and its `touches:` lists neither `scripts/doctor.sh` nor `.claude/tests/_lib.sh`.
   - **Fix:** record the item where it will be read (a line in HARNESS-138 with both paths in its `touches:`, or a story of its own), and say which in HARNESS-136; or say dropped, not deferred.
   - **If we skip it:** doctor keeps reporting a tree with no `procedure.md` as healthy; the gap shows at the first `/advance-story`, where `procedure.sh` exits 1 naming the file.
   - **Route:** GATES

Nothing the fixes broke was found. Exit codes and other reasons untouched; the floor moved 432 to 483 in both files.

Not checked: no suite run by the reviewer; the records were not re-checked with `attest.sh check`; the running self-test's result; finding 4's mutant run against the script, not the suite; the runtime's handling of the `!` lines (DV-3 waived).

Verdict: Ship.

Route labels checked by the orchestrator: `.claude/tests/procedure.test.sh` and `scripts/procedure.sh` classify `harness`, the story files `docs`; both labels can be followed.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-04T17:01:10Z
    commit: cc19efd
    tree:   9c1faa7ada4555a3e65eba3ade2151552690512c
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

- Planned 2026-11-25 by a `lead-po` dispatch on the PLANNED row, `fable`
  (resolved `claude-fable-5-2`), from audit `runtime-cut-2026-11-25`, CY-4.
- Second PLANNED pass, 2026-12-04, by a `lead-po` dispatch on the PLANNED
  row, `fable` (resolved `claude-fable-5-2`), after HARNESS-134, 137 and 135
  merged; everything re-measured on main at `a655175` (release 155). What
  changed, so that nobody diffs the two passes to find out:
  - Sizes: the command file is 42,094 bytes, not 37,324; C-8 is re-measured
    and AC-4's 60% still holds with room (largest share 50.9%, GATES).
  - AC-3 gained three fail-open cases: no id (the shell expands an
    unsubstituted `$1` to nothing, which the first pass would have answered
    with a usage error and an empty procedure), an invalid id, and a
    `bootstrap`, `chore` or `spike` story (the text has no SCAFFOLD or spike
    path, so those keep the whole text). C-1 words every reason.
  - AC-5 names eleven suites, not ten: `shipped-docs.test.sh` reads the
    command file by glob and the first pass's grep by name missed it.
    `procedure_view` puts one empty line between the two files.
  - AC-8 is new: each of the eleven names the procedure file in its own
    source, or a later edit to the procedure would select only the suites
    that happen to name it, and the others would not run before the PR.
  - C-3's added text is a paragraph of its own with an exact position, and
    says "may show", because the same text is printed whole on fail-open.
  - C-9: the floor copies are in `floors.test.sh` since HARNESS-131, not
    `selftest.test.sh`; `touches:` follows. `shipped-docs.test.sh` and
    `docs-shipped.conf` joined `touches:`.
  - DV-4 is new, the real-line probe AC-5's shipped-docs clause owes.
- Open questions for the user, to settle before RED:
  1. One story, or a split? The second pass recommends one story (Context,
     "Sizing"): the first pass's seam writes the script twice and changes
     nothing the runtime injects until its second half. Eight criteria,
     twenty-four files, the width in RED.
  2. The procedure's home is `.claude/harness/procedure.md`, one file cut by
     its existing paragraph markers, not a file per phase. Agreed?
  3. Item 14 says "only the current phase's procedure". This story prints
     the phase's block plus four parts on every invocation (`head`,
     `returns`, `rules`, `finish`, 10,251 bytes), so an invocation carries
     28% to 51% of today's text, not the 3% to 26% the phase block alone
     would be. And five places in the text refer to a block that is no
     longer shown (C-3 lists them); one added paragraph says how to read
     it. Is that the cut wanted, or should `returns` be printed only on
     request as well?
  4. `shipped-docs` scanning the procedure file (AC-5's second clause,
     DV-4, two more files) keeps a check the text has today. It can be
     struck, at the cost that a `docs/` path named in the procedure is no
     longer checked for being shipped.
- Interaction, not planned here: audit CY-1 would cut how often
  `/advance-story` is invoked, and with it how much this story saves;
  `/complete-story` gains from the per-phase read either way.
- HARNESS-138 shares four files with this story and runs after it (C-10).

- **2026-12-04, the user's answers to the second pass's questions.** One story, not split ("One story"). Each `/advance-story` prints the phase block plus the header, the two return-to-RED sections, the orchestrator rules and the closing paragraph ("As planned"). One file, `.claude/harness/procedure.md`, cut by its existing bold lines, and the shipped-docs check follows the text ("One file, keep check"). PO decisions 1 to 5 stand as written.

- **GREEN, 2026-12-04 (feature-developer, `claude-opus-5-5`).** Written:
  `scripts/procedure.sh` (new, mode 100755), `.claude/harness/procedure.md`
  (new, 41,681 bytes: line 13 of `a655175`'s command file to the end plus
  C-3's 411-byte block), the short `advance-story.md` (body 144 bytes),
  `complete-story.md`, `lead-po.md` `## Orchestrating`,
  `scripts/refresh-harness.sh` (both single-file lists and a comment above
  the REPLACED loop), `CLAUDE.md`, `docs-shipped.conf` (comment),
  `VERSION` 155 to 156. No file under `.claude/tests/`; `floors.conf` and
  `floors.test.sh` left alone, every count matched RED's.
  - **Deviation from C-5, `CLAUDE.md`.** C-5 asks for one new row in "Where
    things live". A new row there moves every later line down by one, and
    `selftest-needed.test.sh` line 1086 pins `CLAUDE.md` lines 160-162 by
    absolute number (C-5 lists the relative pins at 872-888, not this one).
    With the row added the suite gave 1,212 passed, 1 failed:

        FAIL CLAUDE.md lines 160-162 are still the selftest-needed.sh, --suites and --changed lines, byte for byte
             expected: bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
             ...
             actual:   bash scripts/selftest.sh         # the harness's own tests (bash + git only)

    So the procedure file joins the existing `.claude/agents/`,
    `.claude/commands/`, `.claude/skills/` row instead, with no line added
    above line 160. The command-block line below `story.sh section` is as
    C-5 words it (it is below line 162, so it moves nothing pinned).
  - **Measured on the shipped script, against RED's prototype.** Shares,
    with id `HARNESS-136` (11 characters for each of the 20 `$1`s, so a few
    bytes above the suite's `F-<PHASE>` counts): `--parts all` 41,861;
    PLANNED 19,413 (46.4%), RED 12,166 (29.1%), GREEN 18,058 (43.1%),
    GATES 21,527 (51.4%), REVIEW 13,741 (32.8%). RED's prototype: 46.4,
    29.0, 43.2, 51.4, 32.8; same within rounding. Parts alone: head 2,308,
    PLANNED 8,652, RED 1,405, GREEN 7,297, GATES 10,766, REVIEW 2,980,
    returns 3,291, rules 4,821, finish 341 (head, PLANNED, GATES, REVIEW,
    rules and finish carry `$1`s, hence the difference from C-8). The
    procedure file is 41,681 bytes, as the handoff expected; the command
    body is 144 bytes (a655175's: 41,336). Every AC-1 to AC-6 control in
    the handoff's table ran and passed in `procedure: 432 passed, 0
    failed` against the shipped script, so each control measured what RED
    expected: the four a655175 lines (AC-4), the four AC-6 lines, the two
    AC-5 "missing" lines, the five absent other-block first lines and five
    non-`procedure:` first lines (AC-1). AC-7's control gave `short
    absent` (`refresh: 225 passed, 0 failed`). AC-8's control ran green in
    `selftest-needed`.
  - **DV-2, run early as a check of the move (GATES still owns the
    record):** the merge-base diff command in DV-2 printed nothing, exit 0.
  - Not constrained by the tests, chosen here: `--parts` with no list, or a
    list with an empty item, is a usage error; two marker problems report
    the first marker in C-2's order, missing before twice for that marker;
    `phase:` and `type:` are `frontmatter_value` with whitespace stripped,
    as `check-boundaries.sh` reads `phase:`; a story with no `type:` is not
    a fail-open case.

- 2026-12-04 GATES: DV-3 WAIVED (this session loaded the old command file); the next story's first `/advance-story` records whether the short command file injects the phase block, `$1` arrives, and the `!` line needs no prompt.

- 2026-12-04 GATES → REVIEW: the `--changed` self-test started beside round 1 (14:05 UTC) was stopped at 16:30 UTC on the user's instruction, with 1 of 20 suites reported, after finding 1 sent the story back to RED; its record is not read. Only this worktree's processes were stopped.

- 2026-12-04 GREEN after diff review round 1 (all three findings fixed, on the user's choice):
  - **Finding 1 (R-1).** `scripts/procedure.sh`'s `bad` awk now records each
    marker's first line and, after the missing/repeated checks, walks C-2's
    order (MARKS) from the second marker: the first whose first line is not
    after its predecessor's gives ``the line beginning `<marker>` is out of
    order``, failing open like the other reasons. Header comment updated.
    `procedure: 483 passed, 0 failed` (attested, exit 0).
  - **Finding 2.** `complete-story.md` now says "per the table
    `bash scripts/procedure.sh $1 --parts head` prints" and adds that a block
    not shown is `bash scripts/procedure.sh $1 --parts <PHASE>` (on a return
    to RED the test-developer brief is in `PLANNED`). The injected
    `--parts phase,returns,rules` line, the `--parts phase` / `phase.sh set`
    sentence and `bash scripts/story.sh section $1 <name>` are unchanged.
  - **Finding 3, two of three parts.** `README.md`'s upstream-owned row gains
    `procedure.md`; `tdd-cycle/SKILL.md`'s citation now names
    `.claude/harness/procedure.md`. **`scripts/doctor.sh` is NOT changed:**
    adding `procedure.md` to its harness-file loop makes doctor count it
    MISSING in every `make_project_fixture` tree (`.claude/tests/_lib.sh`
    copies only paths, phases and models conf), so it exits 1 where frozen
    assertions require 0. Probed with `bash scripts/mutate.sh scripts/doctor.sh
    's/models.conf project.conf; do/models.conf project.conf procedure.md; do/'
    -- bash scripts/selftest.sh doctor` (restored; `mutate.sh --check` clean).
    First of the failures, verbatim:

        FAIL and a set without the guards exits 0
        FAIL and a complete set exits 0
        FAIL AC-5 control: a stdin-reading discovery line alone exits 0 in this fixture
        FAIL AC-6 scalar `on: pull_request`: it is counted: one thing missing
        FAIL AC-6 scalar `on: schedule`: and doctor exits 0

    Doing that part needs `make_fixture` to copy `procedure.md` (a test file:
    RED), or the orchestrator to drop it; it is a nice-to-have.
  - Suites run, attested, each exit 0, 0 failed: procedure 483, story 97,
    shipped-docs 27, attest 226, dispatch 312, policy 17, reporting 27,
    phase 73, briefs 31, rules-trim 50 (the suites that read
    `complete-story.md` or `tdd-cycle/SKILL.md`; `README.md` is read by no
    suite from the real tree, `doctor.sh` is unchanged). `README.md` and
    `.claude/skills/tdd-cycle/SKILL.md` are not in `touches:`.

- 2026-12-04 orchestrator: round 1 finding 3's `scripts/doctor.sh` part is deferred to HARNESS-138; it needs `_lib.sh`'s `make_fixture` to copy `procedure.md` (a test change) or doctor's frozen fixtures exit 1. README and the tdd-cycle skill parts are done.

- 2026-12-04 orchestrator: round 2 Ship. On the user's decision, finding 4 (a test for the last marker out of order) and finding 5 (the doctor.sh part, now actually recorded) are written into HARNESS-138's Notes, with `scripts/doctor.sh`, `.claude/tests/_lib.sh` and `.claude/tests/procedure.test.sh` added to its `touches:`.
- 2026-12-04 orchestrator: the `--changed` self-test on b8034ed ran 38 suites, 9596 assertions, all passed (attested `fresh`, `exit: 0`, 11564 s; selftest-needed answered `all` because `.claude/tests/_lib.sh` changed). Run alongside nothing else; the machine queue was free.

- 2026-12-04 orchestrator: Merged as #227 (merge commit a3c21cb). PR checks: boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47416904208 , gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47416903811 , both pass.
