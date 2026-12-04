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

   No id matters most: C-4's command line is `bash scripts/procedure.sh $1`,
   and where the runtime does not substitute `$1` the shell expands it to
   nothing. That must print everything, not a usage error and an empty
   procedure.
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
| `policy.test.sh` | `SITES` (32), `ADVANCE` (40); the two `grep`s of the `SITES` loop (67, 69); `review_done_section` (104); real-tree call 163 | the mutation-budget deferral, no per-story count; REVIEW → DONE recommends `/audit-mutations` |
| `reporting.test.sh` | the next-action table (60); the `load "$f"` of the command-directory loop (261), for `advance-story` only; real-tree call 411 | the last paragraph (`finish`) names `bash scripts/plan.sh $1` and `plan.sh after $1` and the reporting reference |
| `run-queue.test.sh` | `md_between` (1855). `tool_entries` (1868) reads the frontmatter and stays on the command file | GREEN → GATES names `run-status.sh`, the never-stop sentence and "queued behind"; `allowed-tools` |
| `selftest-needed.test.sh` | `AS_TEXT` (1465), used at 1472, 1482, the HARNESS-117 block (1640 on) and the HARNESS-126 block (1776-1806) | GATES → REVIEW step 2's declaration sentences, its first line exactly once, the scheduled full run |
| `boundaries.test.sh` | `adv` (508), used to 517 | PLANNED → RED says to commit while still PLANNED |
| `phase.test.sh` | the `grep` of the three-document loop (212-215), for `advance-story.md` only | the text names `bash scripts/plan.sh after` |
| `shipped-docs.test.sh` | `scanned_files` (53-63), which globs `.claude/commands/*.md`; real-tree call 290 | every literal `docs/` path in the text has a `docs-shipped.conf` row. The text holds two today, `docs/` and `docs/wiki/`, both directory references the rule skips; the point is the next one |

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

**DV-2. The move lost nothing.** The body of the command file on the merge
base, from the `Act as` line to the end, must equal
`.claude/harness/procedure.md` with C-3's inserted block taken out. Paste
the command and its empty output, or the diff if there is one. A suite
cannot hold this: the base branch's file is not in the tree under test.
**Owner: GATES.** The second awk was run at PLANNED against a scratch copy
with a block inserted as C-3 says, and gave no difference:

    diff <(git show "$(git merge-base main HEAD)":.claude/commands/advance-story.md | awk 'f || index($0, "Act as the **lead-po** orchestrator") == 1 { f = 1; print }') <(awk 'index($0, "This text may show only") == 1 { skip = 1; held = 0; next } skip { if ($0 == "") skip = 0; next } held { print prev } { prev = $0; held = 1 } END { if (held) print prev }' .claude/harness/procedure.md)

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

**DV-4. The shipped-docs rule sees the real procedure file.** With a
`docs/` path no `docs-shipped.conf` row covers appended to the first line of
the real `.claude/harness/procedure.md`, the shipped-docs suite's guard over
the real tree must report `.claude/harness/procedure.md` and that path. RED
cannot run it: the file does not exist in RED, and the fixture control of
AC-5 passes on arrival because the rule lives in the suite. **Owner:
GATES.**

    bash scripts/mutate.sh .claude/harness/procedure.md '1s|$| See docs/wiki/h136-not-shipped.md|' -- bash scripts/selftest.sh shipped-docs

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
