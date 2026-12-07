---
id: HARNESS-145
title: Suites stop pinning a consumer's CLAUDE.md prose
slug: suites-stop-pinning-a-consumer-s-claude
epic: 
type: fix
status: in-review
phase: REVIEW
branch: story/HARNESS-145-left-file-pins-stand-down
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/tests/_lib.sh, .claude/tests/lib.test.sh, .claude/tests/mutate.test.sh, .claude/tests/run-queue.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/reporting.test.sh, .claude/tests/story.test.sh, .claude/tests/attest.test.sh, .claude/tests/gates.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by eight named suites and the floors suite, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

Six of the harness's own suites assert the prose of the real `CLAUDE.md`.
`scripts/refresh-harness.sh` REPLACES every one of those suites in a consuming
project and LEAVES `CLAUDE.md` for the project to merge by hand (header line
30; the printed advice at lines 507 to 510: "Read it before keeping a row
that is about the harness repository rather than about you"). So a project
that trims or rewrites its own `CLAUDE.md`, as that advice tells it to, fails
its CI on an upstream suite, about a file that is its own.

This is the defect HARNESS-143 fixed for one assertion over `project.conf`,
in the other LEFT file. HARNESS-143 listed three of the sites below under Out
of scope and its diff review carried a second question here ("Nice to have
1"). This story takes both.

**The rule it breaks is already written down**, in
`.claude/tests/gates.test.sh` lines 3816 to 3826 (HARNESS-070, HARNESS-099):
a suite may read the real tree, but an assertion over a file
`refresh-harness.sh` LEAVES must execute the same number of assertions
whatever that file says, and may not be about the template's text when the
tree is not the template. "Is this the template" is decided as
`scripts/gates.sh` reads `BOOTSTRAPPED` (lines 103 to 105): the first
`^BOOTSTRAPPED=` line of `.claude/harness/project.conf`, the text after `=`,
all whitespace removed, empty meaning no. Every real project sets `yes`; the
template never does. `ship69` (HARNESS-099) and `path143` (HARNESS-143) are
the two readers that exist, both private to `gates.test.sh`.

**The sites** (swept 2026-12-07 on `b99a126`: every `.claude/tests/*.sh` for
`CLAUDE.md`, `CLAUDE_MD`, `CLAUDEMD`, `$CM`, `CM_TEXT`, and every
`*_problems "$REPO_ROOT"` call, its function read for the files it opens).
Thirty-six assertions in six suites read the real file:

| Suite | Lines at `b99a126` | What is pinned | Assertions |
|---|---|---|---|
| `mutate.test.sh` | 952 to 953 | HARNESS-030 AC-7: the `bash scripts/mutate.sh --check` line | 1 |
| `run-queue.test.sh` | 1973 to 1978 | HARNESS-120 AC-6 (a): the `run-status.sh` line, `run-queue.lock`, the "never stop a queued run" sentence, all in `## Running things` | 3 |
| `run-queue.test.sh` | 2480 to 2485 | HARNESS-121 AC-6: the `run-status.sh --all` line, read from the same `$W/rt.fence` | 2 |
| `selftest-needed.test.sh` | 872 to 889 | HARNESS-094 AC-8: the `--suites` and `--changed` lines after their anchor | 4 |
| `selftest-needed.test.sh` | 1044 to 1090 | HARNESS-096 AC-4 (with HARNESS-098's and HARNESS-115's lines): the `--suites` paragraph, where it sits, and that lines 160 to 162 of the file are three given lines | 9 |
| `selftest-needed.test.sh` | 1457 to 1459 | HARNESS-115 AC-8: the `# fixture-only:` paragraph's three lines | 3 |
| `reporting.test.sh` | 408 to 415 | the four files exist, and `reporting_problems "$REPO_ROOT"`: `## Reporting to the user` once, at most six lines, carrying the reference | 2 |
| `story.test.sh` | 492 to 493 | `story_problems "$REPO_ROOT"`: `## Running things` lists `story.sh section` | 1 |
| `attest.test.sh` | 1753 | HARNESS-134 AC-8, `green_close_problems "$REPO_ROOT"`: the file does not still say GREEN ends with `--fast` | 1 |

The last three run one guard function over the real tree, and that function
reads `CLAUDE.md` beside files the refresh REPLACES (`rules.md`, the command
files, `lead-po.md`, two skills). Those files are upstream's in every tree
and stay judged in every tree; only the `CLAUDE.md` lines of the verdict are
the project's.

**Not swept in, and why.** `briefs`, `dispatch`, `policy`, `procedure`,
`rules-trim` and `attest_problems` run their real-tree guards over
`.claude/agents`, `.claude/commands`, `.claude/skills`, `rules.md`,
`models.conf` and `procedure.md` only, all REPLACED. `shipped-docs` reads
`docs/wiki/audits/TEMPLATE.md` for existence, and the refresh ADDS that file
when it is missing. `_lib.sh:123` and `lib.test.sh:1208` copy `paths.conf`
into a fixture and assert nothing about its text. `ci-local.test.sh` reads
the project's workflows by design. `gates.test.sh` reads `project.conf`
through `ship69` and `doc143`, which obey the rule already. Two neighbouring
hazards were seen and are listed under Out of scope: guards that glob a
REPLACED directory also read the files a project KEEPS there.

**No field failure yet.** clean_calendar's refresh run (HARNESS-143,
Context) had exactly one failure, in `gates`. The class is the same and the
advice the refresh prints is what produces the failing tree, so this is
fixed before a project follows that advice.

**The second question: a consumer that has not bootstrapped.** A project
that copied the harness (README, "Starting a new project": the whole
repository, `docs/backlog/stories/HARNESS-*.md` included) and has not run
its bootstrap story still says `BOOTSTRAPPED=no`. It reads as the template,
and its `CLAUDE.md` and `project.conf` are the template's as they were on the
day of the copy. After a refresh that brings a newer pin, the pin fails
there: the HARNESS-143 diff review measured it for `doc143`. `BOOTSTRAPPED`
cannot tell that tree from this repository, `VERSION` is REPLACED so it
cannot either, and a git remote is not there in CI. What can: `docs/**` is
never overwritten, so the tree holds the story files that existed on the day
of the copy and no later one. **The rule this story adds** (AC-3): a tree
that is not bootstrapped is read as the template only when it also holds the
story file that last changed what the pins expect; otherwise it is
**adopted**, and the pins stand down there exactly as in a bootstrapped
project. This repository always holds that file, so nothing changes here.
The decision, the alternatives weighed and what it leaves open are in Notes.

**How it refines HARNESS-143's AC-2.** That criterion says a template
`project.conf` without the format line must give `0 0`, with "template"
meaning `BOOTSTRAPPED` is not `yes`. Under this story's rule "template"
means that and the story file. HARNESS-143 is DONE and its criteria are not
edited; the rule is this story's own (AC-3). It is applied to the
`CLAUDE.md` pins and, through AC-7, to the real-tree call of `doc143`, which
is the case that review measured: there an adopted tree is no longer asked
for the format line. `path143`, `obs143` and HARNESS-143's seven fixture
pins stay as merged, and a tree that holds `HARNESS-137.md` and has no
format line still gives `0 0`, so AC-2 of HARNESS-143 holds for every tree
it was written about that could have the line. `ship69` is not moved (Out
of scope).

**The gate that judges it.** No gate in `project.conf` is configured in this
repository. The artifact is judged by
`bash scripts/selftest.sh lib mutate run-queue selftest-needed reporting story attest gates`
and the floors by `bash scripts/selftest.sh floors`, all of which CI runs
with every other suite on the PR; `required_gates` is empty for that reason,
as it was for HARNESS-143.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

**A pin** below is one of the thirty-six assertions of Context's table. **A
block** is the pins of one row of that table. **The reading** of a tree is
one word, decided by the shared reader (Contract C-1) from the tree's
`.claude/harness/project.conf` and one story file:

- **bootstrapped**: the `BOOTSTRAPPED` line, read as `gates.sh` reads it, is
  `yes`;
- **template**: it is not `yes`, and the tree holds
  `docs/backlog/stories/<the story id the pins name>.md`;
- **adopted**: it is not `yes`, and the tree does not hold that file.

**Stands down** means the pin still executes exactly one assertion, that
assertion passes, and nothing of the file's text is compared or printed.

- **AC-1** — Given a tree shaped like a bootstrapped consumer
  (`BOOTSTRAPPED=yes`, and a `CLAUDE.md` that holds none of the pinned text:
  the one line `# house rules`, or no file at all, or the wording of an
  older release, as Contract C-3 gives per suite), when each of the nine
  blocks runs over it, then (a) every pin stands down, so the block passes;
  and (b) in the three blocks that run a guard function (`reporting`,
  `story`, `attest`), a fault in a file the refresh REPLACES is still
  reported in that same tree: the verdict is that file's line, and no
  `CLAUDE.md` line.
  *Control:* with the reader made to answer `template` for every tree, which
  is the suites as they stand today, the consumer fixtures go red in every
  one of the six suites, 33 failures in all, by the counts of Deferred
  verifications DV-1.
  *Judged by:* `bash scripts/selftest.sh mutate run-queue selftest-needed reporting story attest`.
- **AC-2** — Given this repository, whose reading is template, when the
  nine blocks run, then each pin is the assertion it was before this story:
  the same title byte for byte, the same expected value, the same value read
  from the real `CLAUDE.md`.
  *Control:* with six pinned places of this repository's real `CLAUDE.md`
  altered in one mutation, each of the six suites goes red on its own pins,
  10 failures in all, and no other assertion does. Deferred verifications
  DV-2.
  *Judged by:* the same six suites.
- **AC-3** — Given a tree that is not bootstrapped (a) and does not hold the
  story file, when the reader reads it, then the reading is `adopted` and a
  pin given that reading stands down as in AC-1; (b) given the same tree
  with the story file added and nothing else changed, the reading is
  `template`; (c) given a bootstrapped tree, the reading is `bootstrapped`
  whether or not it holds the story file.
  *Control:* a pin given the reading `template` and a value that differs
  from the expected one fails (one assertion executed, one failed), so (a)
  is not the reader answering "stand down" for everything; and with the
  reader made to answer `template` for every tree, (a) reads `template`
  (DV-1).
  *Judged by:* `bash scripts/selftest.sh lib`.
- **AC-4** — Given a `project.conf`, when the reader reads it, then
  `BOOTSTRAPPED` is read as `gates.sh` reads it: `BOOTSTRAPPED=  yes  ` and a
  CRLF `BOOTSTRAPPED=yes` are bootstrapped; of two `BOOTSTRAPPED=` lines the
  first decides; `BOOTSTRAPPED=YES`, a line that only appears in a comment,
  and no `project.conf` at all are not bootstrapped, and the last prints
  nothing on stderr. And a reading that is none of the three words is never
  a stand-down: a pin given one fails, and a filtered verdict given one is
  passed through whole.
  *Judged by:* `bash scripts/selftest.sh lib`.
- **AC-5** — Given any reading, when a block runs, then it executes the
  number of assertions it executes on the template: 1, 3, 2, 4, 9, 3, 2, 1
  and 1, in the order of Context's table. Each suite pins that number on its
  consumer fixture against the number its real-tree call executed, so both
  paths execute in every tree. Each suite's floor is its new count, in
  `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` alike
  (Contract C-6). `gates` is the eighth: its one real-tree assertion stays
  one on every reading (AC-7).
  *Judged by:* the eight suites and `bash scripts/selftest.sh floors`.
- **AC-6** — Given a change to `CLAUDE.md`, when
  `scripts/selftest-needed.sh --suites` is asked over the real suites, then
  it prints six suites, `attest` among them, and names eight that declare
  the file `fixture-only`: `attest.test.sh` reads the real `CLAUDE.md`
  through `green_close_problems` (since HARNESS-134) and no longer declares
  that it does not.
  *Control:* against the suites as they stand before this story, the same
  question prints five names and lists `attest` among the nine declaring
  suites. RED sees that run fail before it edits `attest.test.sh` (Contract
  C-4).
  *Judged by:* `bash scripts/selftest.sh selftest-needed`.
- **AC-7** — Given HARNESS-137's AC-8 (a) check in `gates.test.sh`
  (`doc143`) run as the real-tree call runs it, with the tree's root, when
  the tree's reading for `project.conf` is (a) `adopted`, then the check
  passes when the audit exited 0 and no format line is looked for, counted
  or printed; (b) `adopted` and the audit exited 1, then it fails; (c)
  `template`, then it is HARNESS-143's template check unchanged, title
  included: `1 0` passes, and a tree that holds the story file and has no
  format line fails; (d) `bootstrapped`, then it is HARNESS-143's
  bootstrapped check unchanged. On every reading it executes exactly one
  assertion. The story file for `project.conf` is `HARNESS-137.md`, the
  story that added the format line. On this repository the real-tree call
  takes the template path and passes.
  *Control:* with the reader made to answer `template` for every tree, the
  adopted fixture goes red with `0 0` where `1 0` is expected, which is the
  failure HARNESS-143's diff review measured (DV-1). With the format line
  deleted from this repository's real `project.conf`, the real-tree
  assertion goes red with `0 0` (DV-3).
  *Judged by:* `bash scripts/selftest.sh gates`.

## Contract

<!-- Written by the Lead PO BEFORE RED, and AMENDABLE BY RED IN PLACE with a
     reason - GREEN then builds what the amended block says. This is where "RED
     tested one shape and GREEN built another" is prevented, and it is not the
     acceptance criteria: the criteria are frozen and change only through
     ## Amendments; this is a working agreement RED is expected to sharpen.
     One block per thing the story touches:
       * the files it WRITES, on one line at column 0 that starts
         `**Writes:**`, each path backticked and repository-relative:
           **Writes:** `src/core/world.ts`, `tests/world.test.ts`
         `bash scripts/plan.sh conflicts` compares it with `touches:` and prints
         DRIFT for a written file `touches:` does not cover. Without the line
         there is no DRIFT at all, and files the prose merely cites never count
       * module paths and exported names, exactly
       * exact signatures, and the types the assertions will destructure
       * THE SEMANTICS BEHIND EACH NUMBER - not clamp(latitude) but "latitude
         clamps at +/-85, and dragging DOWN brings the north into view". One
         sentence per number settles a sign error in one line
       * the accessible markup for anything user-facing: roles, labels, what is
         a sibling of what
       * the oracle partition of the criteria (settled / oracle-free /
         mechanical - see story-authoring)
       * baseline measurements the story may read out rather than re-derive,
         each with what it was measured on
       * TEST-ONLY DEPENDENCIES this story is likely to need, by name. RED
         may add them itself, but only inside the dev block - so a library
         production will ALSO use is a GREEN change and is better decided
         here than discovered mid-phase. Where the ecosystem has no dev
         block at all (go.mod, requirements.txt, *.csproj), RED cannot
         declare one and the phase round trip is yours to plan for
       * FOR EVERY EXISTING EXPORT WHOSE SIGNATURE THIS STORY CHANGES: every
         caller, source and test, grep-listed here before dispatch. RED cannot
         find these itself - the old signature still exists during RED, so a
         caller of it still compiles and is absent from RED's typecheck. One
         such file went missing and took 25 tests with it, silently, at GREEN. -->

RED may amend any block below, in place, with a reason; GREEN builds what the
amended block says. The acceptance criteria are not amendable this way.

**Writes:** `.claude/tests/_lib.sh`, `.claude/tests/lib.test.sh`, `.claude/tests/mutate.test.sh`, `.claude/tests/run-queue.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/story.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/gates.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. One reader, in `.claude/tests/_lib.sh`. RED writes it.** One shared
reader and not six private copies, for the reason `rules.md` gives under
"Path ownership": a test that needs a classification asks for it. `_lib.sh`
is REPLACED by the refresh with the suites, so a consumer gets the reader and
its callers together. It goes at the end of the file, after `same_count`,
under a comment that states the rule in the words of `gates.test.sh` lines
3816 to 3826, names this story, and says the two things a later story must
know: a story that adds a `CLAUDE.md` pin, or changes the text one expects,
sets `LEFT_SINCE_CLAUDE_MD` to its own id in the same commit; and a pin over
another LEFT file names its own story the same way.

- `LEFT_SINCE_CLAUDE_MD="HARNESS-145"`. The story whose file marks a tree's
  `CLAUDE.md` as current enough to be judged. It is this story because this
  story is the newest that fixes what the pins expect: a tree copied from
  this repository after it merges holds `HARNESS-145.md` and every pinned
  line; a tree copied before holds neither the file nor, necessarily, the
  lines. One id for the file and not one per pin, so there is one place to
  get it wrong.
- `LEFT_SINCE_PROJECT_CONF="HARNESS-137"`. The same marker for the
  template's `project.conf`, read by `doc143` (C-10). Its own constant and
  not `HARNESS-145` again, because the one line pinned there has a known
  birth: HARNESS-137 added the `# Format:  repeated-by` line and nothing
  has changed it since, so a copy holds `HARNESS-137.md` exactly when its
  `project.conf` was copied with the line. `HARNESS-145` would be right too
  and coarser, standing down in copies taken between the two that pass
  today. `docs/backlog/stories/HARNESS-137.md` is in this tree (checked,
  `b99a126`); DV-3 is what shows the id resolves.
- `left_reading <root> <story id>` prints `bootstrapped`, `template` or
  `adopted` and nothing else, on stdout, with nothing on stderr and exit 0
  whatever the tree holds. It reads `<root>/.claude/harness/project.conf` as
  `gates.sh` lines 103 to 105 do and as `path143` does: CRs removed, the
  first line matching `^BOOTSTRAPPED=`, the text after the first `=`, all
  whitespace removed, empty (or no file) meaning `no`; `yes` and only `yes`
  is bootstrapped. Otherwise it is `template` when
  `<root>/docs/backlog/stories/<story id>.md` is a regular file and `adopted`
  when it is not. The decision is ONE line, written exactly so, because
  DV-1's expression matches it:

      if [ "$_b" = yes ]; then printf bootstrapped; elif [ -f "$1/docs/backlog/stories/$2.md" ]; then printf template; else printf adopted; fi

- `left_pin <reading> <what> <expected> <actual>` executes EXACTLY ONE
  assertion on every reading. `template`: `assert_eq "<what>" "<expected>"
  "<actual>"`, nothing added to the title. `bootstrapped` or `adopted`: one
  pass (`_ok`), titled `<what> [not judged: <reading> tree, the file is the
  project's own]`; `<expected>` and `<actual>` are neither compared nor
  printed. Any other word: one failure (`_bad`), saying the reading is not
  one of the three.
- `left_drop <reading> <relative path>` is a filter for a guard's verdict,
  whose lines are `<relative path>: <reason>`. `bootstrapped` or `adopted`:
  it drops every line that BEGINS `<relative path>: ` (fixed string, at
  column 0) and passes every other line unchanged, in order. `template`, or
  any other word: it passes everything. It reads all of stdin, so it is safe
  after a pipe under `pipefail`.

**What each word means.** `bootstrapped` is "this is a real project, the
file is its own". `adopted` is "a copy of the harness that has not
bootstrapped and was taken before the pins it now carries: the file is the
template's as it was then, and nobody here is wrong". `template` is "this
repository, or a copy fresh enough that the file must still say what the
pins say".

**C-2. The three suites with direct pins. RED rewrites each block as a
function, and calls it twice.** `mutate`, `run-queue`, `selftest-needed`.

- Signature: `cm<story number> <label> <root> <CLAUDE.md file>`, one
  function per row of Context's table: `cm030`, `cm120`, `cm121`, `cm094`,
  `cm096`, `cm115`. The function computes the reading itself, once, as
  `left_reading "<root>" "$LEFT_SINCE_CLAUDE_MD"`, and every pin in it goes
  through `left_pin` with that reading. The reading is computed INSIDE and
  never passed in, so the real-tree call cannot be handed a word.
- With an empty label the titles are today's, byte for byte. With a label
  each title is prefixed `[<label>] `.
- Whatever the block reads from the file today (`CM_TEXT` and `cm_count` in
  `selftest-needed`; `$W/rt.sect` and `$W/rt.fence` in `run-queue`) it reads
  from `<CLAUDE.md file>`, inside the function or in a helper that takes the
  file. Callers of `cm_count` today, all inside the three blocks: lines 882,
  888, 889, 1044 to 1047, 1457 to 1459. Readers of `$W/rt.fence` and
  `$W/rt.sect`: lines 1976 to 1978, 2481, 2485. Nothing outside the blocks
  uses any of them (`grep`, `b99a126`).
- The real-tree call stays where the block is today:
  `cm030 "" "$REPO_ROOT" "$REPO_ROOT/CLAUDE.md"`, and the same shape for the
  other five. **The literal `$REPO_ROOT/CLAUDE.md` stays in each of the
  three files.** It is what makes `selftest-needed.sh` select a suite for a
  `CLAUDE.md` change whatever the suite declares, and HARNESS-131 AC-3
  (`selftest-needed.test.sh`, the copy of the real `mutate.test.sh`) pins
  that for `mutate`.
- The non-`CLAUDE.md` assertions interleaved with the blocks (the
  `selftest-needed.sh` header pins, `SNH_*`; the `.claude/state/README.md`
  and `rules.md` pins of HARNESS-030 AC-7; HARNESS-120 AC-6 (b) onward) are
  not moved, not wrapped and not changed: those files are REPLACED.
- **The consumer fixture, once per suite, after the suite's last block.** A
  directory under the suite's own work directory holding
  `.claude/harness/project.conf` (`BOOTSTRAPPED=yes`,
  `gate | unit | required | . | printf ok`, `evidence | unit | -`) and
  `CLAUDE.md` (the one line `# house rules`), and no `docs/`. Each of the
  suite's functions is called on it with the label `consumer-fixture`, the
  counts taken as `gates.test.sh` takes them (`_pass + _fail` before and
  after). Then ONE assertion, named `HARNESS-145 AC-5: ...`, comparing one
  value: the real-tree counts, the fixture counts, and the failures the
  fixture calls added.

  | Suite | Expected value | Assertions added |
  |---|---|---|
  | `mutate` | `1 \| 1 \| 0` | 1 + 1 |
  | `run-queue` | `3 2 \| 3 2 \| 0` | 5 + 1 |
  | `selftest-needed` | `4 9 3 \| 4 9 3 \| 0` | 16 + 1 |

**C-3. The three suites that run a guard. RED wraps the real-tree
assertion, and calls it twice.** `reporting`, `story`, `attest`. The guard
functions (`reporting_problems`, `story_problems`, `green_close_problems`)
are NOT changed: they are also run over fixtures, where a missing or wrong
`CLAUDE.md` must still be reported, and those assertions stay as they are.
No signature changes, so there is no caller list.

- A function `<label> <root>` per suite (RED names it) holding what is
  today the real-tree assertion, with the verdict piped through
  `left_drop "$(left_reading "<root>" "$LEFT_SINCE_CLAUDE_MD")" CLAUDE.md`.
  Expected value `""`, as today; titles as in C-2. Called once with
  `"" "$REPO_ROOT"` where the assertion is today.
- `reporting` has two assertions in its block. The existence check (lines
  408 to 412) leaves `CLAUDE.md` out of the list it tests when the reading
  is not `template`, and still tests `rules.md`, `lead-po.md` and
  `advance-story.md`.
- **The consumer fixture, once per suite**: the suite's own
  compliant-by-construction tree (`fresh_case` in `reporting` and `story`,
  `gc_tree` in `attest`), given a `project.conf` as in C-2 and a `CLAUDE.md`
  the guard objects to:

  | Suite | The fixture's `CLAUDE.md` | The guard's line for it, which must be dropped |
  |---|---|---|
  | `reporting` | no file | `CLAUDE.md: file is missing` |
  | `story` | `# house rules` | `CLAUDE.md: Running things does not list story.sh` |
  | `attest` | the pre-HARNESS-134 wording, `$WORK/cm.today`, as `gc_replace` installs it | `CLAUDE.md: still says GREEN ends with --fast` |

  Three shapes on purpose: a project with no `CLAUDE.md`, one that rewrote
  it, and one that last merged it before a release changed the wording.
- Per suite: (1) the wrapped function called on the fixture with the label
  `consumer-fixture`; (2) `HARNESS-145 AC-1 (b)`: one REPLACED file of that
  same fixture is then made non-compliant, by a regression the suite
  already has a fixture case for, and the filtered verdict is asserted to
  be exactly that file's line: not empty, and no `CLAUDE.md` line; (3)
  `HARNESS-145 AC-5`: the count value, as in C-2, taken around (1).

  | Suite | Count value | Assertions added |
  |---|---|---|
  | `reporting` | `2 \| 2 \| 0` | 2 + 1 + 1 |
  | `story` | `1 \| 1 \| 0` | 1 + 1 + 1 |
  | `attest` | `1 \| 1 \| 0` | 1 + 1 + 1 |

**C-4. `attest.test.sh`'s declaration, and HARNESS-131's lists (AC-6).**
`attest.test.sh` lines 42 to 43 declare `# fixture-only: CLAUDE.md` ("never
reads the real one"). That stopped being true with HARNESS-134, whose guard
reads `$root/CLAUDE.md` through a variable, where `selftest-needed.sh`
cannot see it. So a `CLAUDE.md` edit does not select `attest`, the one suite
of the six `--changed` would skip. RED, in this order:

1. In `selftest-needed.test.sh`, HARNESS-131's describes (lines 1687 to
   1735): the selected list becomes `attest`, `mutate`, `reporting`,
   `run-queue`, `selftest-needed`, `story` (six, `hdr 6`), each with its
   `|CLAUDE.md|mentioned` reason line (`mutate`'s stays `$H115_DESPITE` in
   AC-3); `H131_NS_CM` loses `attest` (eight names); the AC-1 describe and
   title say six. Mechanical, compared whole by `h115_expect` as today.
2. Run `bash scripts/selftest.sh selftest-needed` and keep the failing
   output for the handoff: it prints five and lists `attest` as declaring.
   This is the watched failure for AC-6.
3. Remove the declaration from `attest.test.sh` (both lines) and correct
   the sentence of its header that says the real file is never read. Run
   again: green.

~~No assertion is added or removed, so no count moves for this.~~
**Amended by RED, 2026-12-07:** four assertions are added. `h115_expect`
asserts one reason line per selected suite, and runs each expectation twice
(`[from root]`, `[from subdir]`), so `attest` joining the two CLAUDE.md
selections adds 2 x 2 = 4 (measured: the step-2 run executed 1234, against
1213 + 17 = 1230). The `selftest-needed` floor in C-6 is raised to match.

**C-5. `lib.test.sh`: the reader's own assertions. RED writes them**, in
one describe at the end of the file, before `summary`, named
`HARNESS-145 ...`. Twenty-four assertions, all unconditional. The trees are
directories under the suite's fixture or a `mktemp -d` of its own, each
holding only what its row says; "story" below means
`docs/backlog/stories/HARNESS-900.md`, and every `left_reading` call names
`HARNESS-900`, so no row depends on which story the real constant names.

| # | Tree, or call | Expected | AC |
|---|---|---|---|
| 1 | `BOOTSTRAPPED=yes`, no story | `bootstrapped` | AC-3 (c) |
| 2 | `BOOTSTRAPPED=yes`, story | `bootstrapped` | AC-3 (c) |
| 3 | `BOOTSTRAPPED=no`, story | `template` | AC-3 (b) |
| 4 | `BOOTSTRAPPED=no`, no story, but `HARNESS-001.md` beside where it would be | `adopted` | AC-3 (a) |
| 5 | `BOOTSTRAPPED=  yes  `, story | `bootstrapped` | AC-4 |
| 6 | `BOOTSTRAPPED=yes` with CRLF line ends, story | `bootstrapped` | AC-4 |
| 7 | `BOOTSTRAPPED=no` then `BOOTSTRAPPED=yes`, story | `template` | AC-4 |
| 8 | `BOOTSTRAPPED=YES`, story | `template` | AC-4 |
| 9 | only `# BOOTSTRAPPED=yes`, story | `template` | AC-4 |
| 10 | no `project.conf`, story; stdout and stderr compared together | `template` and nothing else | AC-4 |
| 11 | `$LEFT_SINCE_CLAUDE_MD` | matches `^HARNESS-[0-9]+$` | C-1 |
| 11b | `$LEFT_SINCE_PROJECT_CONF` | matches `^HARNESS-[0-9]+$` | C-1 |
| 12 | `left_pin template t 1 1` | executed 1, failed 0 | AC-3 |
| 13 | `left_pin template t 1 0` | executed 1, failed 1 | AC-3 control |
| 14 | `left_pin bootstrapped t 1 0` | executed 1, failed 0 | AC-1 |
| 15 | `left_pin adopted t 1 0` | executed 1, failed 0 | AC-3 (a) |
| 16 | `left_pin templte t 1 1` | executed 1, failed 1 | AC-4 |
| 17 | `VERBOSE=1 left_pin bootstrapped t e SENTINEL-ACTUAL`, its output | holds `not judged: bootstrapped tree` | AC-1 |
| 18 | the same output | does not hold `SENTINEL-ACTUAL` | AC-1 |
| 19 | `left_drop template CLAUDE.md` over the five lines below | all five | AC-2 |
| 20 | `left_drop bootstrapped CLAUDE.md` | the five without line 2 | AC-1 |
| 21 | `left_drop adopted CLAUDE.md` | the five without line 2 | AC-3 |
| 22 | `left_drop templte CLAUDE.md` | all five | AC-4 |
| 23 | `left_drop bootstrapped CLAUDE.md` over empty input | empty | AC-1 |

Rows 12 to 18 call `left_pin` in a subshell with `_pass` and `_fail` set to
0 and its output captured, and compare what the subshell prints, so a pin
that is meant to fail registers no failure in the suite. The five lines of
rows 19 to 22, in order:

    .claude/harness/rules.md: a
    CLAUDE.md: b
    docs/CLAUDE.md: c
    xCLAUDE.md: d
    other.md: mentions CLAUDE.md: e

Lines 3 to 5 are why the filter matches a prefix at column 0 and not a
substring.

**C-6. The floors. RED writes them**, in `.claude/tests/floors.conf` and
`.claude/tests/floors.test.sh` alike, with one dated comment at the end of
`floors.conf` as HARNESS-143 left its own.

| Suite | Floor on `b99a126` | Added | New floor |
|---|---|---|---|
| `lib` | 332 | 24 (C-5) | 356 |
| `mutate` | 328 | 2 | 330 |
| `run-queue` | 1021 | 6 | 1027 |
| `selftest-needed` | 1213 | ~~17~~ 21 | ~~1230~~ 1234 |
| `reporting` | 27 | 4 | 31 |
| `story` | 97 | 3 | 100 |
| `attest` | 226 | 3 | 229 |
| `gates` | 1230 | 6 (C-10) | 1236 |

Every real-tree pin is replaced one for one, so only the added column moves
a count. The left column is the declared floor, and a suite may execute more
than its floor; the measured baselines are in Notes where PLANNED measured
them. RED measures each suite before its change and, where the tree executes
a different number, says so and raises that floor by the added column from
what it measured. HARNESS-139 and HARNESS-144 are at REVIEW and both touch
the two floor files and `VERSION`; whichever merges first, RED or GREEN
merges `main` in and re-reads all three. No other floor moves.
**Amended by RED, 2026-12-07:** `selftest-needed` adds 21, not 17: C-2's
16 + 1, and C-4's four reason-line assertions (C-4, amended). Baselines:
the other seven were measured at PLANNED on `b99a126` (Notes), each at its
left-column floor, and RED did not re-run them; `gates` was measured by RED on the untouched tree (`git stash`,
Windows host, local, 9 min 27 s): `gates: 1230 passed, 0 failed`.

**C-7. Which phase writes what, and what is red.** Every path in
`**Writes:**` classifies as `harness` (`bash scripts/classify.sh`,
2026-12-07, `b99a126`), so the lock permits each in every phase and the
roles decide:

- **RED, Test Developer:** `_lib.sh`, the eight suites, both floor files.
  That is the whole fix, because the defect is in the suites.
- **GREEN, Feature Developer:** `.claude/harness/VERSION` and nothing else.
  It is `162 (2026-12-07)` on `main` at `b99a126`; it becomes one above
  whatever `main` holds when the PR merges, with the real date of the bump:
  `163 (<date>)` if nothing lands first. Re-read it at GREEN and again if
  `main` is merged in before REVIEW.
- **Nothing in this story is red on the template by itself, except AC-6's
  step 2.** The defect only shows in a tree this repository is not, so the
  new assertions pass on arrival and the suites end RED green. The red the
  law asks for is DV-1's: the reader's decision removed, which is the suites
  as they stand today, seen failing on the consumer fixtures. RED does not
  leave RED without DV-1, DV-2 and DV-3 pasted.
- No source file changes, so `check-boundaries.sh` block 3a counts none and
  no `## Scaffold inventory` is owed. No gate, command or evidence line
  changes, so `## Gate probes` owes nothing; DV-2 and DV-3 hold the
  real-tree probes.
- `_lib.sh` is sourced by every suite, so `selftest-needed.sh --suites`
  answers `all` for this diff and the self-test before the PR is the full
  run.

**C-10. `gates.test.sh`: `doc143` takes the tree's root. RED writes it.**
(Numbered last because it was added last; it is used by C-6 and DV-1.) The
smallest change the seven merged pins allow: `path143` and `obs143` are not
touched, and no existing fixture call changes.

- **Signature, before:** `doc143 <label> <conf> <audit exit status>`.
  **After:** `doc143 <label> <conf> <audit exit status> [<root>]`.
- **Without `<root>`** it is HARNESS-143's function, line for line:
  `DOC143_PATH` is `path143 <conf>`, two paths, the same two titles.
- **With `<root>`** `DOC143_PATH` is
  `left_reading "<root>" "$LEFT_SINCE_PROJECT_CONF"`. `bootstrapped` and
  `template` then run exactly the assertion they run today, through
  `obs143`, with today's titles. `adopted` is the new branch: EXACTLY ONE
  `assert_eq`, expected `0`, actual the audit exit status alone, `<conf>`
  not read. Its title starts `AC-8 (a)${label:+ (<label>)}:` as the others
  do and says what is checked and why nothing else is: `--audit` exits 0 on
  a copy's `project.conf` taken before the format line existed. Any other
  word from the reader takes the template branch, so it is judged.
- **Every caller of `doc143`** (`grep`, `b99a126`): line 5069, the real-tree
  call; lines 5077 and 5079, HARNESS-143's two fixture calls. Only 5069
  changes, to `doc143 "" "$PC137" "$ra" "$REPO_ROOT"`. `path143` is called
  at 5052, 5060 and 5083 and `obs143` at 5062, 5064, 5081 and 5082; none
  changes. HARNESS-143's seven fixture assertions (5077 to 5083) stay byte
  for byte.
- **Six new assertions, directly after line 5083 and before `CFG137=`**,
  unconditional, named `HARNESS-145 AC-7 ...` except the two `doc143`
  executes itself. Two roots under `$H143`, each with
  `.claude/harness/project.conf`: **adopted** (`BOOTSTRAPPED=no`, one
  unrelated comment, no format line, no `docs/`) and **current** (the
  format line, `BOOTSTRAPPED=no`, and an empty
  `docs/backlog/stories/$LEFT_SINCE_PROJECT_CONF.md`). The audit is not run
  on them; the status is a literal, as in HARNESS-143 C-3.

  | # | What runs | Expected | AC |
  |---|---|---|---|
  | 1 | `doc143 adopted-fixture <adopted conf> 0 <adopted root>` (its own one assertion) | passes: `0` against `0` | AC-7 (a) |
  | 2 | the count around call 1 and `$DOC143_PATH`, as one value | `1 adopted` | AC-7, AC-5 |
  | 3 | `doc143 current-fixture <current conf> 0 <current root>` (its own one assertion) | passes: `1 0` against `1 0` | AC-7 (c) |
  | 4 | the same count and path for call 3 | `1 template` | AC-7, AC-5 |
  | 5 | `doc143 x <adopted conf> 1 <adopted root>`, in a subshell with `_pass` and `_fail` at 0 and its output discarded; what the subshell counted | executed 1, failed 1 | AC-7 (b) |
  | 6 | the current root with the format line removed from its conf, `doc143 x <that conf> 0 <current root>`, in a subshell the same way | executed 1, failed 1 | AC-7 (c) |

  Rows 5 and 6 are the two controls: the adopted path still reports a
  failing audit, and holding the story file means being judged. AC-7 (d)
  has no new row: with a root, `bootstrapped` runs the branch HARNESS-143's
  consumer fixture already pins, and C-5 rows 1, 2, 5 and 6 pin the word.
- The comment above `path143` gains two lines naming this story and the
  third reading. The rule comment at lines 3816 to 3826 is not edited.

**C-8. The oracle partition.** All seven criteria are **mechanical**: a word,
a count of assertions, a list of suite names, a title. Pin them exactly as
C-1 to C-6 say; there is no metric to invent and nothing to calibrate. The
numbers of DV-1 and DV-2 are predictions derived by reading the pins against
the mutated input, not measurements; where a run disagrees, RED reports the
difference and does not adjust an assertion to fit the prediction or the
prediction to fit silently.

**C-9. No new dependency.** bash, awk, grep and coreutils (`rules.md`,
"Portability"). The new code is read by `check-sigpipe.sh` and
`check-grep-count.sh` like every other shell file; `left_reading` may spell
the read as `path143` does (which both checks pass today) or as one `awk`
that exits on the first match, with the file as its argument. Measured at
PLANNED in a scratch file, 2026-12-07: `path143`'s spelling, `tr -d '\r' <
"$conf" 2>/dev/null | ...`, prints the shell's `No such file or directory`
when the file is missing, because the failed redirect is the shell's and
not `tr`'s. So the reader tests for the file first, or reads it in a way
that cannot print; C-5 row 10 is the assertion that says which. The same
scratch run confirmed the decision line of C-1 and DV-1's expression: one
line changed, and `bootstrapped`, `template`, `adopted` all become
`template`.

## Deferred verifications

<!-- REQUIRED when a verification this story depends on provably cannot run in
     the phase that wants it; omit the section otherwise. Written by the Lead PO
     at PLANNED, and the phase that owns it pastes the result in.
     The case this exists for: a negative control for a round trip, a threshold
     or a codec has to break the real implementation to mean anything, and in
     RED there is no implementation to break. RED naming the control and saying
     it could not run it is the honest answer; RED claiming a verification it
     did not do is the failure. One block per entry:
       * what it verifies, as a falsifiable condition - "with one field dropped
         from the encoder, AC-1's property test MUST fail"
       * why the phase that wants it cannot run it
       * THE PHASE THAT OWNS IT, declared as `Owner: GATES` (or RED, GREEN,
         REVIEW). check-boundaries.sh refuses a PR
         whose block names no phase
       * the RESULT, pasted, once that phase runs it: what was mutated, what
         failed, and that the file was restored - or the word WAIVED with the
         reason. check-boundaries.sh refuses a PR that has neither. A result
         counts only as a block: a line beginning with three backticks or
         three tildes (a fence), or a line indented by exactly four spaces.
         Prose does not count, nor inline code in backticks, nor a tab, nor
         anything inside an HTML comment
     Schedule it into GATES rather than RED where you can: source is writable
     there, and a story that bounced back to RED mid-cycle gets its corrected
     assertions earned by the same mutation, for free. How many entries is the
     budget in rules.md, `Mutation work per story`: by default ONE
     "defect put back" entry for the story's central claim, run against the one
     suite that holds its assertion. A format or codec story may add one wrong VALUE
     mutation - a codec that is uniformly wrong round-trips through itself
     perfectly. Exhaustive earning of assertions that passed on arrival is not
     an entry here; it goes to `/audit-mutations`. -->

The budget is `rules.md`, "Mutation work per story". This story takes
three mutations: the "defect put back", which also earns every assertion
that passes on arrival, and a probe against real lines of each of the two
LEFT files the pins read, because a rule over a real file is probed on that
file and `mutate.sh` changes one file per run. That is one more than the
default, and DV-3 says why it is not folded into DV-2. Each is ONE mutation
of ONE file. DV-1 and DV-2 are run against more than one suite, which is the
other departure, with its reason: the defect and its fix are the same line
seen from seven suites, so one mutation has seven places to be caught and a
run against one of them would leave the other sets of new assertions
unearned. AC-6 needs no entry: RED watches it fail in the ordinary way
(Contract C-4, step 2).

**DV-1. The reader's decision removed.** With `left_reading` made to answer
`template` for every tree, which is the suites as they stood before this
story, the consumer fixtures **must** go red in every suite. Exactly these
fail and no other, 40 in all:

| Suite | Fails | Which |
|---|---|---|
| `lib` | 5 | C-5 rows 1, 2, 4, 5, 6 |
| `mutate` | 2 | the fixture's pin (0 where 1 is expected), and the AC-5 value (`1 \| 1 \| 1`) |
| `run-queue` | 6 | the fixture's five pins, and the AC-5 value |
| `selftest-needed` | 15 | fourteen of the fixture's sixteen pins, and the AC-5 value. The two that pass are the "is gone" pins of HARNESS-096, whose expected value is 0 and which a `CLAUDE.md` of one line satisfies |
| `reporting` | 4 | the fixture's two assertions, AC-1 (b), and the AC-5 value |
| `story` | 3 | the fixture's assertion, AC-1 (b), and the AC-5 value |
| `attest` | 3 | the fixture's assertion, AC-1 (b), and the AC-5 value |
| `gates` | 2 | C-10 rows 1 and 2: `0 0` where `1 0` is expected, and `1 template` where `1 adopted` is expected |

No real-tree assertion may fail: this repository reads `template` with or
without the mutation. The run, verbatim, is
`bash scripts/mutate.sh .claude/tests/_lib.sh 's/then printf bootstrapped; elif/then printf template; elif/;s/else printf adopted; fi/else printf template; fi/' -- env SELFTEST_JOBS=4 bash scripts/selftest.sh lib mutate run-queue selftest-needed reporting story attest gates`.

The expression must change exactly one line, the one C-1 fixes; if RED
amends that line it amends this expression with it. `_lib.sh` is a test
file, which RED may write anyway, but the mutation still goes through
`mutate.sh`: it restores the file and proves it. This can run in RED, since
RED writes the code it mutates; it is recorded here because this is the
section whose pasted result `check-boundaries.sh` demands. Pasted under this
entry: the `=== mutate:` header with the changed line, every `FAIL` line
with its expected and actual, the eight count lines and the restore line, in
a fenced block. If a suite's count differs from the table, or a real-tree
assertion fails, RED stops and reports it rather than adjusting an
assertion. **Owner: RED.**

**Result, RED, 2026-12-07** (Windows host, local, on the RED tree; `bash scripts/mutate.sh --check` clean before and after). As predicted: 40 failures, per suite exactly the table's counts, every one a fixture assertion, no real-tree assertion red. Verbatim, the header, every FAIL with expected and actual (grouped by suite), the eight count lines and the restore line:

```
=== mutate: .claude/tests/_lib.sh (1 line(s) changed by s/then printf bootstrapped; elif/then printf template; elif/;s/else printf adopted; fi/else printf template; fi/) ===
  601 -   if [ "$_b" = yes ]; then printf bootstrapped; elif [ -f "$1/docs/backlog/stories/$2.md" ]; then printf template; else printf adopted; fi
  601 +   if [ "$_b" = yes ]; then printf template; elif [ -f "$1/docs/backlog/stories/$2.md" ]; then printf template; else printf template; fi

=== attest ===
    FAIL [consumer-fixture] green_close_problems over REPO_ROOT prints nothing
         expected: 
         actual:   CLAUDE.md: still says GREEN ends with --fast
    FAIL HARNESS-145 AC-5: the real-tree assertion executes as many assertions on a consumer's tree as on this one, and fails none there (real | consumer | failed)
         expected: 1 | 1 | 0
         actual:   1 | 1 | 1
    FAIL HARNESS-145 AC-1 (b): in that consumer, tdd-cycle's SKILL.md (REPLACED) as it read before HARNESS-134 is still reported, and is the only line: no CLAUDE.md line
         expected: .claude/skills/tdd-cycle/SKILL.md: still says GREEN ends with --fast
         actual:   CLAUDE.md: still says GREEN ends with --fast
         .claude/skills/tdd-cycle/SKILL.md: still says GREEN ends with --fast
=== gates ===
    FAIL AC-8 (a) (adopted-fixture): project.conf has the # Format:  repeated-by comment line, and --audit still exits 0 on it
         expected: 1 0
         actual:   0 0
    FAIL HARNESS-145 AC-7 (a): a copy that has not bootstrapped and does not hold the story file takes the adopted path and (a) executes exactly one assertion there
         expected: 1 adopted
         actual:   1 template
=== lib ===
    FAIL HARNESS-145 AC-3 (c): BOOTSTRAPPED=yes and no story file reads bootstrapped
         expected: bootstrapped
         actual:   template
    FAIL HARNESS-145 AC-3 (c): BOOTSTRAPPED=yes and the story file reads bootstrapped
         expected: bootstrapped
         actual:   template
    FAIL HARNESS-145 AC-3 (a): BOOTSTRAPPED=no and no story file (another story beside it) reads adopted
         expected: adopted
         actual:   template
    FAIL HARNESS-145 AC-4: BOOTSTRAPPED=  yes  , read as gates.sh reads it, is bootstrapped
         expected: bootstrapped
         actual:   template
    FAIL HARNESS-145 AC-4: a CRLF BOOTSTRAPPED=yes is bootstrapped
         expected: bootstrapped
         actual:   template
=== mutate ===
    FAIL [consumer-fixture] AC-7: CLAUDE.md's Running things block lists bash scripts/mutate.sh --check
         expected: 1
         actual:   0
    FAIL HARNESS-145 AC-5: the CLAUDE.md block executes as many assertions on a consumer's tree as on this one, and fails none there (real | consumer | failed)
         expected: 1 | 1 | 0
         actual:   1 | 1 | 1
=== reporting ===
    FAIL [consumer-fixture] every file the guard reads exists in this repository
         expected: 
         actual:    CLAUDE.md
    FAIL [consumer-fixture] reporting_problems over the real tree prints nothing: every site that speaks to the user carries the reporting rule
         expected: 
         actual:   CLAUDE.md: file is missing
    FAIL HARNESS-145 AC-5: the real-tree block executes as many assertions on a consumer's tree as on this one, and fails none there (real | consumer | failed)
         expected: 2 | 2 | 0
         actual:   2 | 2 | 2
    FAIL HARNESS-145 AC-1 (b): in that consumer, a label deleted from rules.md (REPLACED) is still reported, and is the only line: no CLAUDE.md line
         expected: .claude/harness/rules.md: `# Reporting to the user` has 0 bullets beginning `- **Plain words.**`, wants exactly 1
         actual:   .claude/harness/rules.md: `# Reporting to the user` has 0 bullets beginning `- **Plain words.**`, wants exactly 1
         CLAUDE.md: file is missing
=== run-queue ===
    FAIL [consumer-fixture] HARNESS-120 AC-6 (a): CLAUDE.md's Running things command block has one line beginning bash scripts/run-status.sh, then a # comment
         expected: 1
         actual:   0
    FAIL [consumer-fixture] HARNESS-120 AC-6 (a): CLAUDE.md's Running things section names run-queue.lock
         expected: yes
         actual:   no
    FAIL [consumer-fixture] HARNESS-120 AC-6 (a): CLAUDE.md's Running things section carries: Never stop a queued run to requeue it
         expected: yes
         actual:   no
    FAIL [consumer-fixture] HARNESS-121 AC-6: the Running things command block has one line beginning bash scripts/run-status.sh --all, then a # comment
         expected: 1
         actual:   0
    FAIL [consumer-fixture] HARNESS-121 AC-6: it and HARNESS-120's no-argument line are two different lines of that block
         expected: 2
         actual:   0
    FAIL HARNESS-145 AC-5: the two CLAUDE.md blocks execute as many assertions on a consumer's tree as on this one, and fail none there (real | consumer | failed)
         expected: 3 2 | 3 2 | 0
         actual:   3 2 | 3 2 | 5
=== selftest-needed ===
    FAIL [consumer-fixture] precondition: CLAUDE.md holds the existing selftest-needed.sh line exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] the two lines directly after it are the --suites line, then the --changed line
         expected: bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         actual:   
    FAIL [consumer-fixture] the --suites line appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] the --changed line appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] CLAUDE.md's declaration line 1 appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] CLAUDE.md's declaration line 2 appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] CLAUDE.md's declaration line 3 appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] the declaration is its own paragraph directly before the one beginning `gates.sh` judges the **code**
         expected: []
         [`--suites` maps a changed path to every suite whose source names it, ending]
         [where the path ends, comments and test data included. A path a suite names]
         [only as test data counts as mentioned, never as unmapped (which gives `all`).]
         [A suite's `# fixture-only: <path>` line says it only writes its own copy of]
         [that path: the suite is then not selected for it, unless its source also]
         [names the path under `$REPO_ROOT/`.]
         []
         actual:   
    FAIL [consumer-fixture] the declaration sits in ## Running things
         expected: ## Running things
         actual:   
    FAIL [consumer-fixture] the code block holding --suites still closes directly into the `mutate.sh` exists paragraph
         expected: 
         `mutate.sh` exists because
         actual:   
    FAIL [consumer-fixture] CLAUDE.md lines 160-162 are still the selftest-needed.sh, --suites and --changed lines, byte for byte
         expected: bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
         bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         actual:   
    FAIL [consumer-fixture] CLAUDE.md's declaration line 4 (the fixture-only rule) appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] CLAUDE.md's declaration line 5 appears exactly once
         expected: 1
         actual:   0
    FAIL [consumer-fixture] CLAUDE.md's declaration line 6 appears exactly once
         expected: 1
         actual:   0
    FAIL HARNESS-145 AC-5: the three CLAUDE.md blocks execute as many assertions on a consumer's tree as on this one, and fail none there (real | consumer | failed)
         expected: 4 9 3 | 4 9 3 | 0
         actual:   4 9 3 | 4 9 3 | 14
=== story ===
    FAIL [consumer-fixture] story_problems over the real tree prints nothing: advance-story reads by section through a per-phase table and no longer reads the whole file first, complete-story and lead-po name `bash scripts/story.sh section`, both commands permit story.sh, and CLAUDE.md's Running things block lists it
         expected: 
         actual:   CLAUDE.md: Running things does not list story.sh
    FAIL HARNESS-145 AC-5: the real-tree assertion executes as many assertions on a consumer's tree as on this one, and fails none there (real | consumer | failed)
         expected: 1 | 1 | 0
         actual:   1 | 1 | 1
    FAIL HARNESS-145 AC-1 (b): in that consumer, complete-story.md (REPLACED) without the story.sh entry is still reported, and is the only line: no CLAUDE.md line
         expected: .claude/commands/complete-story.md: does not permit story.sh
         actual:   .claude/commands/complete-story.md: does not permit story.sh
         CLAUDE.md: Running things does not list story.sh

attest: 226 passed, 3 failed
gates: 1234 passed, 2 failed
lib: 351 passed, 5 failed
mutate: 328 passed, 2 failed
reporting: 27 passed, 4 failed
run-queue: 1021 passed, 6 failed
selftest-needed: 1219 passed, 15 failed
story: 97 passed, 3 failed
8 of 8 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-145/.claude/state/mutations/.claude_tests__lib.sh.20261207T202623Z.274903.bak) ===
```

**DV-2. Six pinned places of the real `CLAUDE.md` altered.** With this
repository's `CLAUDE.md` changed in six places by one expression, the
real-tree pins **must** go red in each of the six suites, on the template
path, 10 in all, and no fixture assertion may:

| Change to `CLAUDE.md` | Suite | Fails | Which |
|---|---|---|---|
| the `bash scripts/mutate.sh --check` line deleted | `mutate` | 1 | HARNESS-030 AC-7 |
| the `bash scripts/run-status.sh` line without `--all` deleted | `run-queue` | 2 | HARNESS-120 AC-6 (a), the first; HARNESS-121 AC-6, "two different lines" |
| the `bash scripts/selftest-needed.sh --suites` line deleted | `selftest-needed` | 4 | HARNESS-094: "the two lines directly after it", "the --suites line appears exactly once"; HARNESS-096: "the code block holding --suites", "lines 160-162" |
| the `bash scripts/story.sh section` line deleted | `story` | 1 | `story_problems` over the real tree |
| `## Reporting to the user` made a `###` heading | `reporting` | 1 | `reporting_problems` over the real tree |
| "`--fast` exists because RED otherwise only ever runs" reworded to "RED and GREEN otherwise only ever run" | `attest` | 1 | `green_close_problems` over REPO_ROOT |

The run, verbatim, is
`bash scripts/mutate.sh CLAUDE.md '/^bash scripts\/mutate\.sh --check /d;/^bash scripts\/run-status\.sh  /d;/^bash scripts\/selftest-needed\.sh --suites /d;/^bash scripts\/story\.sh section /d;s/^## Reporting to the user$/### Reporting to the user/;s/exists because RED otherwise only ever runs/exists because RED and GREEN otherwise only ever run/' -- env SELFTEST_JOBS=4 bash scripts/selftest.sh mutate run-queue selftest-needed reporting story attest`.

It shows that every one of the six suites still judges the tree it is
pointed at after being taught to stand down elsewhere, and that the story
id each one hands the reader names a file this tree holds: a wrong id would
read `adopted` here and the pins would pass in silence, which is the one
failure of this design no fixture can see. Six places and one mutation,
because one place would probe one suite. The other direction, this tree
made a consumer, is the fixtures' to show (DV-1): `mutate.sh` changes one
file, and a consumer differs from this tree in two (`project.conf` and
`CLAUDE.md`). Pasted under this entry: the `=== mutate:` header, the ten
`FAIL` lines with expected and actual, the six count lines and the restore
line, in a fenced block, and `bash scripts/mutate.sh --check` clean
afterwards. If an assertion outside the table goes red, RED reports which
and does not touch it. **Owner: RED.**

**Result, RED, 2026-12-07** (Windows host, local, on the RED tree). As predicted: the ten titles of the table, on the template path, no fixture assertion red; each suite's new count behind them. `selftest-needed` reads `1230 passed, 4 failed`, not Notes' predicted 1226/4, because of the four HARNESS-131 reason-line assertions C-4 (amended) adds. Verbatim:

```
=== mutate: CLAUDE.md (6 line(s) changed by /^bash scripts\/mutate\.sh --check /d;/^bash scripts\/run-status\.sh  /d;/^bash scripts\/selftest-needed\.sh --suites /d;/^bash scripts\/story\.sh section /d;s/^## Reporting to the user$/### Reporting to the user/;s/exists because RED otherwise only ever runs/exists because RED and GREEN otherwise only ever run/) ===
  161 - bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
  167 - bash scripts/run-status.sh       # is this tree's run running or queued, and behind what?
  178 - bash scripts/story.sh section ID NAME   # one section of a story, as check-boundaries reads it
  185 - bash scripts/mutate.sh --check   # is a killed mutation still in the tree? gates.sh asks first
  218 - `--fast` exists because RED otherwise only ever runs the test command, while
  214 + `--fast` exists because RED and GREEN otherwise only ever run the test command, while
  241 - ## Reporting to the user
  237 + ### Reporting to the user

=== attest ===
    FAIL green_close_problems over REPO_ROOT prints nothing
         expected: 
         actual:   CLAUDE.md: still says GREEN ends with --fast
=== mutate ===
    FAIL AC-7: CLAUDE.md's Running things block lists bash scripts/mutate.sh --check
         expected: 1
         actual:   0
=== reporting ===
    FAIL reporting_problems over the real tree prints nothing: every site that speaks to the user carries the reporting rule
         expected: 
         actual:   CLAUDE.md: has 0 lines exactly `## Reporting to the user`, wants exactly 1
=== run-queue ===
    FAIL HARNESS-120 AC-6 (a): CLAUDE.md's Running things command block has one line beginning bash scripts/run-status.sh, then a # comment
         expected: 1
         actual:   0
    FAIL HARNESS-121 AC-6: it and HARNESS-120's no-argument line are two different lines of that block
         expected: 2
         actual:   1
=== selftest-needed ===
    FAIL the two lines directly after it are the --suites line, then the --changed line
         expected: bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         actual:   SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         bash scripts/gates.sh            # all gates
    FAIL the --suites line appears exactly once
         expected: 1
         actual:   0
    FAIL the code block holding --suites still closes directly into the `mutate.sh` exists paragraph
         expected: 
         `mutate.sh` exists because
         actual:   
    FAIL CLAUDE.md lines 160-162 are still the selftest-needed.sh, --suites and --changed lines, byte for byte
         expected: bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
         bash scripts/selftest-needed.sh --suites   # which suites that diff can break, one per line, or `all`
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         actual:   bash scripts/selftest-needed.sh  # does this story's diff touch a harness path? exit 0 run / 1 skip
         SELFTEST_JOBS=4 bash scripts/selftest.sh --changed   # run exactly those; the local self-test before a PR (HARNESS-095 switches the procedure to it)
         bash scripts/gates.sh            # all gates
=== story ===
    FAIL story_problems over the real tree prints nothing: advance-story reads by section through a per-phase table and no longer reads the whole file first, complete-story and lead-po name `bash scripts/story.sh section`, both commands permit story.sh, and CLAUDE.md's Running things block lists it
         expected: 
         actual:   CLAUDE.md: Running things does not list story.sh

attest: 228 passed, 1 failed
mutate: 329 passed, 1 failed
reporting: 30 passed, 1 failed
run-queue: 1025 passed, 2 failed
selftest-needed: 1230 passed, 4 failed
story: 99 passed, 1 failed
6 of 6 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-145/.claude/state/mutations/CLAUDE.md.20261207T203951Z.352803.bak) ===
```

```
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

**DV-3. The format line deleted from the real `project.conf`.** With the
`# Format:  repeated-by` line of this repository's
`.claude/harness/project.conf` deleted, the real-tree call of `doc143`
(C-10) **must** go red with `0 0` where `1 0` is expected, under
HARNESS-137's unchanged title, and no other assertion of the suite may.
Expected count line: `gates: 1235 passed, 1 failed`. The run, verbatim, is
`bash scripts/mutate.sh .claude/harness/project.conf '/^# Format:  repeated-by /d' -- bash scripts/selftest.sh gates`.

It is HARNESS-143's DV-2 run again, and it is owed again: that call now
decides its path through `left_reading` and `LEFT_SINCE_PROJECT_CONF`, and
an id that names no file in this tree would read `adopted` here and pass
this very mutation in silence. It is its own entry and not a seventh place
in DV-2 because it mutates a different file. HARNESS-143 measured this
expression on the same line (`gates: 1229 passed, 1 failed` on a floor of
1230); it was not re-run at PLANNED. Pasted under this entry: the
`=== mutate:` header, the `FAIL` line with expected and actual, the count
line and the restore line, in a fenced block. If a second assertion goes
red, RED reports which and does not touch it. **Owner: RED.**

**Result, RED, 2026-12-07** (Windows host, local, on the RED tree). As predicted: the one real-tree assertion, HARNESS-137's unchanged title, `0 0` against `1 0`; count line `gates: 1235 passed, 1 failed`. Verbatim:

```
=== mutate: .claude/harness/project.conf (1 line(s) changed by /^# Format:  repeated-by /d) ===
  151 - # Format:  repeated-by | <gate id> | <gate id that repeats it>

=== gates ===
    FAIL AC-8 (a): project.conf has the # Format:  repeated-by comment line, and --audit still exits 0 on it
         expected: 1 0
         actual:   0 0
gates: 1235 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-145/.claude/state/mutations/.claude_harness_project.conf.20261207T204836Z.397045.bak) ===
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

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

Planned by `bash scripts/plan.sh write HARNESS-145` from `.claude/harness/models.conf`.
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

- PLANNED: lead-po, resolved `claude-fable-5-2` (Fable 5.2), as planned; no
  override was given with the dispatch.
- RED: test-developer, resolved `claude-opus-5-5` (Opus 5.5), as planned
  (`opus`); no override was given with the dispatch.
- GREEN: done inline by the orchestrator (Opus 5.5, `claude-opus-5-5`), not a
  feature-developer dispatch: the whole of GREEN is the VERSION bump, 163 ->
  164 (HARNESS-144 had already taken 163 when `main` was merged in after RED;
  the floor rows it moved, refresh 226, were kept beside this story's).
- DIFF-REVIEW: lead-po, resolved `claude-fable-5-2` (Fable 5.2), as planned
  (`fable`); round 1, verdict Ship, finding 1 declined to a follow-up.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **`ship69`, and the rest of `gates.test.sh`.** Only `doc143` gains an
  argument and only its real-tree call changes (C-10). `path143`, `obs143`
  and HARNESS-143's seven fixture pins stay as merged. `ship69` keeps its
  private reader and its two paths: its three template assertions are about
  the `keep-when` and `skipped-when` format lines of HARNESS-069, each
  would need an adopted counterpart decided and its four pinned counts
  (lines 3941 to 3958) redone, and no tree that fails them has been
  measured or reported, where `doc143`'s was measured by HARNESS-143's
  review. Proposed as a follow-up in Notes. The rule comment at lines 3816
  to 3826 is not edited; the reader's own comment in `_lib.sh` carries the
  rule.
- **`CLAUDE.md`, `project.conf`, `scripts/**`, `README.md`.** No script
  changes. `scripts/refresh-harness.sh` does not start writing, stamping or
  merging `CLAUDE.md`. `CLAUDE.md` is mutated once through `mutate.sh`
  (DV-2) and written never.
- **The guard functions.** `reporting_problems`, `story_problems` and
  `green_close_problems` report a missing or wrong `CLAUDE.md` exactly as
  today, and every fixture assertion over them stays. Only the real-tree
  call is filtered.
- **What the pins say.** No pin's needle, expected value or title changes
  on the template, including the pin on line numbers 160 to 162, which is
  brittle and stays brittle.
- **Guards that read files a project KEEPS.** Seen in the sweep, same family,
  not this story: `reporting_problems` reads every `.claude/commands/*.md`
  and reports one with no row in its table, and `shipped-docs` scans every
  `.md` under `.claude/skills`; the refresh KEEPS a project's own command
  and skill files in those directories. Proposed as a follow-up in Notes.
- **Other LEFT files.** `.gitignore`, `.github/workflows/**` and `docs/**`:
  no assertion over their text was found (Context). `paths.conf` had none
  when this story was planned; HARNESS-144, merged in after RED, added one
  (`classify.test.sh:382-386`, diff review finding 1), which is left to a
  follow-up story. No `LEFT_SINCE_*` constant is added for a file this story
  does not pin.
- **Telling a consumer its `CLAUDE.md` is behind.** A note, a doctor row, a
  refresh message, a diff against upstream's copy: none of it.
- **A check that a later story bumps `LEFT_SINCE_CLAUDE_MD`.** The rule is
  written beside the constant (C-1) and nothing enforces it. Notes says what
  that costs.
- **Any other false `# fixture-only:` declaration.** C-4 corrects
  `attest.test.sh`'s for `CLAUDE.md`, found because this story reads that
  call. The other eight declaring suites were read for a real-tree
  `CLAUDE.md` read and have none; declarations for other paths were not
  audited.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

All tests are bash suites under `.claude/tests/`, run by `bash scripts/selftest.sh <suite>`.
The level is the suite that owns each pin; the reader is unit-tested in `lib`.
Every assertion below is unconditional, so each suite executes the same count
on every tree (AC-5).

| Suite | Test (title prefix) | Level | AC |
|---|---|---|---|
| `lib` | C-5 rows 1 to 10: `left_reading` over ten one-purpose trees (`HARNESS-145 AC-3 (a)/(b)/(c)`, `AC-4`) | unit | AC-3, AC-4 |
| `lib` | C-5 rows 11, 11b: both `LEFT_SINCE_*` constants are `HARNESS-<n>` | unit | C-1 |
| `lib` | C-5 rows 12 to 18: `left_pin` on each reading, counted in a subshell; the bootstrapped output says `not judged` and never prints the actual | unit | AC-1, AC-3, AC-4 |
| `lib` | C-5 rows 19 to 23: `left_drop` over the five-line verdict (prefix at column 0 only) and empty input | unit | AC-1..AC-4 |
| `mutate` | `cm030` real-tree call (today's title), consumer fixture `[consumer-fixture] AC-7: ...`, `HARNESS-145 AC-5` count `1 \| 1 \| 0` | integration over the real tree + fixture | AC-1, AC-2, AC-5 |
| `run-queue` | `cm120`, `cm121` real-tree calls, consumer fixture, `HARNESS-145 AC-5` count `3 2 \| 3 2 \| 0` | same | AC-1, AC-2, AC-5 |
| `selftest-needed` | `cm094`, `cm096`, `cm115` real-tree calls, consumer fixture, `HARNESS-145 AC-5` count `4 9 3 \| 4 9 3 \| 0` | same | AC-1, AC-2, AC-5 |
| `selftest-needed` | HARNESS-131 AC-1 and AC-3: a `CLAUDE.md` change selects six suites, `attest` among them, and names eight declaring | integration (`selftest-needed.sh --suites` over copies of the real suites) | AC-6 |
| `reporting` | `rp145` real-tree block (two assertions), consumer fixture with no `CLAUDE.md`, `HARNESS-145 AC-5` `2 \| 2 \| 0`, `HARNESS-145 AC-1 (b)` (rules.md label deleted) | same | AC-1, AC-2, AC-5 |
| `story` | `st145` real-tree assertion, consumer fixture with `# house rules`, `AC-5` `1 \| 1 \| 0`, `AC-1 (b)` (complete-story without the story.sh entry) | same | AC-1, AC-2, AC-5 |
| `attest` | `gc145` real-tree assertion, consumer fixture with `$WORK/cm.today`, `AC-5` `1 \| 1 \| 0`, `AC-1 (b)` (tdd-cycle as `$WORK/td.today`) | same | AC-1, AC-2, AC-5 |
| `gates` | `doc143` with `<root>`: real-tree call; C-10 rows 1 to 6 (adopted and current roots, counts, two controls) | integration | AC-7, AC-5 |
| `floors` | the eight floors, in `floors.conf` and `floors.test.sh` alike | mechanical | AC-5 |

What is not tested, by design: that a later story bumps `LEFT_SINCE_CLAUDE_MD`
(Out of scope); that the story file a constant names stays in this repository
(DV-2 and DV-3 show it does today; Notes (a) says what a prune would cost).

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

**State at the end of RED.** By design (Contract C-7) the suites end RED
green on this tree: the defect only shows in a tree this repository is not.
The red the law asks for is DV-1's (the reader's decision removed: 40 fixture
failures, every one predicted) and AC-6's watched failure below. GREEN is the
`VERSION` bump only.

**The command that runs these tests** (run by RED through attest):

    SELFTEST_JOBS=4 bash scripts/attest.sh -- env SELFTEST_JOBS=4 bash scripts/selftest.sh lib mutate run-queue selftest-needed reporting story attest gates floors

    run:      2026-12-07T20:13:59Z
    command:  env SELFTEST_JOBS=4 bash scripts/selftest.sh lib mutate run-queue selftest-needed reporting story attest gates floors
    tree:     702c95f731ecf3a2325edb50afafcf4352e31f6d
    status:   ok
    exit:     0
    duration: 730s
    last:     9 harness suite(s) passed.
    log:      .claude/state/attest-logs/20261207T201359Z.201461.log

    attest: 229 passed, 0 failed
    floors: 9 passed, 0 failed
    gates: 1236 passed, 0 failed
    lib: 356 passed, 0 failed
    mutate: 330 passed, 0 failed
    reporting: 31 passed, 0 failed
    run-queue: 1027 passed, 0 failed
    selftest-needed: 1234 passed, 0 failed
    story: 100 passed, 0 failed
    assertion floors: all 9 suite(s) met their declared floor (4552 assertions executed, 4552 declared).

(The tree hash above predates only the story-file edits that recorded these
results; no test file changed after that run. The DV runs below ran on the same
test files.)

`bash scripts/attest.sh -- bash scripts/gates.sh --fast`:
`last: All required gates passed (0 ran, 5 unconfigured, 0 known).`, log
`.claude/state/attest-logs/20261207T205618Z.427337.log`. Every gate is
unconfigured in this repository, so `--fast` judges nothing here; the suites
above are the judge (story frontmatter, `required_gates: []`).
`bash scripts/check-sigpipe.sh`: `scanned 70 shell file(s), 63 with pipefail,
0 finding(s)`. `bash scripts/check-grep-count.sh`: `scanned 70 shell file(s),
0 finding(s)`.

**AC-6, the watched failure (Contract C-4 step 2).** With HARNESS-131's two
lists rewritten and `attest.test.sh` still declaring `# fixture-only:
CLAUDE.md`, `bash scripts/attest.sh -- bash scripts/selftest.sh
selftest-needed` (`last: 1 of 1 harness suite(s) FAILED.`, log
`.claude/state/attest-logs/20261207T200633Z.182235.log`, exit 1) printed five
names and listed `attest` as declaring; 20 failures, all in the two HARNESS-131
describes (5 per expectation x root/subdir x AC-1/AC-3). The first of them,
verbatim:

    FAIL AC-1: CLAUDE.md changed over the real suites prints attest, mutate, reporting, run-queue, selftest-needed and story, and names the eight that declare it [from root]: stdout has exactly 6 line(s)
         expected: 6
         actual:   5
    FAIL AC-1: ... [from root]: stderr's first line is exactly the pinned header
         expected: selftest-needed: suites — 6 of 38 selected from 1 harness path(s) changed against main (merge-base d332296)
         actual:   selftest-needed: suites — 5 of 38 selected from 1 harness path(s) changed against main (merge-base d332296)
    FAIL AC-1: ... [from root]: stderr's last line is exactly the not-selected line
         expected:   not selected (fixture-only): lib phase-guard plan refresh rules-trim shipped-docs sigpipe worktree
         actual:     not selected (fixture-only): attest lib phase-guard plan refresh rules-trim shipped-docs sigpipe worktree
    FAIL AC-1: ... [from root]: stderr's reason line for attest is exactly `CLAUDE.md (mentioned)`, once
         expected: 1
         actual:   0
    selftest-needed: 1214 passed, 20 failed

Step 3 (declaration removed, header sentence corrected) turned it green: the
run above.

**Tests, one line each** (titles abbreviated; `[consumer-fixture]` is the
label C-2/C-3 give a fixture call):

- `lib` C-5 rows 1-10: `left_reading` answers bootstrapped / template /
  adopted per row (AC-3 (a)(b)(c), AC-4: whitespace, CRLF, first line wins,
  `YES`, comment-only, no `project.conf` with nothing on stderr).
- `lib` rows 11, 11b: `LEFT_SINCE_CLAUDE_MD`, `LEFT_SINCE_PROJECT_CONF` are
  `HARNESS-<n>` (C-1).
- `lib` rows 12-16: `left_pin` executes exactly one assertion on each reading;
  template judges (row 13 is the AC-3 control: fails), bootstrapped and adopted
  pass, a misspelt reading fails (AC-1, AC-3, AC-4).
- `lib` rows 17-18: a bootstrapped pin says `not judged: bootstrapped tree` and
  never prints the actual value (AC-1).
- `lib` rows 19-23: `left_drop` drops only lines beginning `CLAUDE.md: ` on
  bootstrapped/adopted, passes everything on template or a misspelt reading,
  and prints nothing for empty input (AC-1..AC-4).
- `mutate`: `cm030` over the real tree (HARNESS-030 AC-7's title, unchanged),
  over the consumer fixture, and `HARNESS-145 AC-5` = `1 | 1 | 0` (AC-1, AC-2,
  AC-5).
- `run-queue`: `cm120` (3) and `cm121` (2) over the real tree and the fixture,
  `HARNESS-145 AC-5` = `3 2 | 3 2 | 0` (AC-1, AC-2, AC-5).
- `selftest-needed`: `cm094` (4), `cm096` (9), `cm115` (3) likewise,
  `HARNESS-145 AC-5` = `4 9 3 | 4 9 3 | 0`; HARNESS-131 AC-1 and AC-3 now
  expect six selected, `attest` first, eight declaring (AC-1, AC-2, AC-5,
  AC-6).
- `reporting`: `rp145` (existence + guard verdict) over the real tree and over
  a consumer with no `CLAUDE.md`; `AC-5` = `2 | 2 | 0`; `AC-1 (b)`: a rules.md
  label deleted in that consumer is the only line (AC-1, AC-2, AC-5).
- `story`: `st145` over the real tree and a consumer with `# house rules`;
  `AC-5` = `1 | 1 | 0`; `AC-1 (b)`: complete-story without the story.sh entry
  is the only line.
- `attest`: `gc145` over the real tree and a consumer with `$WORK/cm.today`;
  `AC-5` = `1 | 1 | 0`; `AC-1 (b)`: tdd-cycle as `$WORK/td.today` is the only
  line.
- `gates`: `doc143 "" "$PC137" "$ra" "$REPO_ROOT"` (real tree, template path,
  HARNESS-137's title); C-10 rows 1-6 (adopted and current roots, `1 adopted`,
  `1 template`, and the two controls) (AC-5, AC-7).
- `floors`: `lib is floored at its 356 ...` and the COUNTS table (AC-5).

**Files touched:** `.claude/tests/_lib.sh`, `.claude/tests/lib.test.sh`,
`.claude/tests/mutate.test.sh`, `.claude/tests/run-queue.test.sh`,
`.claude/tests/selftest-needed.test.sh`, `.claude/tests/reporting.test.sh`,
`.claude/tests/story.test.sh`, `.claude/tests/attest.test.sh`,
`.claude/tests/gates.test.sh`, `.claude/tests/floors.conf`,
`.claude/tests/floors.test.sh`, and this story (Contract C-4 and C-6 amended
in place, the three DV results, Test plan, this handoff, Model guidance).
`CLAUDE.md` and `.claude/harness/project.conf` were mutated only through
`mutate.sh` and are byte-identical (`git status` shows neither).

**Export shape the tests pin** (all in `.claude/tests/_lib.sh`, written by
RED; GREEN writes none of it):

- `LEFT_SINCE_CLAUDE_MD="HARNESS-145"`, `LEFT_SINCE_PROJECT_CONF="HARNESS-137"`.
- `left_reading <root> <story id>` -> stdout one of `bootstrapped`,
  `template`, `adopted`; no stderr; returns 0. Reads
  `<root>/.claude/harness/project.conf` with `awk '/^BOOTSTRAPPED=/ { print;
  exit }' FILE` after an `[ -f ]` test (C-9's permitted spelling; no
  redirect from a missing file). The decision line is C-1's, byte for byte;
  DV-1's expression matched it (`1 line(s) changed`).
- `left_pin <reading> <what> <expected> <actual>`; `left_drop <reading>
  <relative path>` (stdin filter, `awk index(...) != 1`).
- Per-suite functions: `cm030`, `cm120`, `cm121`, `cm094`, `cm096`, `cm115`
  (`<label> <root> <CLAUDE.md file>`); `rt_files` (run-queue) and `cm_text`
  plus a two-argument `cm_count <line> <text>` (selftest-needed) are the
  helpers that take the file; `rp145`, `st145`, `gc145` (`<label> <root>`);
  `doc143 <label> <conf> <status> [<root>]`.

**Passed on arrival, and what earns them.** Every new assertion passes on
this tree. DV-1 (the "defect put back") earns the fixture and reader
assertions: 40 red, exactly the table. DV-2 earns the template path of the six
CLAUDE.md suites against real lines (10 red, the same titles PLANNED measured)
and shows `LEFT_SINCE_CLAUDE_MD` names a file this tree holds. DV-3 earns
`doc143`'s real-tree call and shows `LEFT_SINCE_PROJECT_CONF` resolves. All
three ran in RED, through `mutate.sh`; results pasted under Deferred
verifications; `bash scripts/mutate.sh --check` clean after each.

**Negative controls, expected and measured** (all measured in RED by the
suites themselves; the suites load, so these are not import-blocked claims):

| Control | Where | Expected | Measured in RED |
|---|---|---|---|
| `left_pin template t 1 0` | `lib` row 13 | executed 1, failed 1 | `1 1` (passes) |
| `left_pin templte t 1 1` | `lib` row 16 | executed 1, failed 1 | `1 1` |
| `left_drop templte` | `lib` row 22 | all five lines | all five |
| `doc143 x <adopted> 1 <root>` | `gates` C-10 row 5 | executed 1, failed 1 | `1 1` |
| current root, format line removed | `gates` C-10 row 6 | executed 1, failed 1 | `1 1` |
| reader forced to `template` (DV-1) | eight suites | 40 fixture failures: 5/2/6/15/4/3/3/2 | 40: lib 5, mutate 2, run-queue 6, selftest-needed 15, reporting 4, story 3, attest 3, gates 2 |
| six CLAUDE.md lines altered (DV-2) | six suites | 10 real-tree failures, counts 228/1, 329/1, 30/1, 1025/2, 1230/4, 99/1 | exactly that |
| format line deleted (DV-3) | `gates` | `gates: 1235 passed, 1 failed`, `0 0` vs `1 0` | exactly that |
| `attest` still declaring (AC-6) | `selftest-needed` | five printed, `attest` among the declaring | five printed, `attest` declaring, 20 failures |

GREEN has nothing to confirm against a shipped module here: there is none.
GREEN's job is to re-run the suites after its `VERSION` bump and see the nine
count lines above.

**Discovered, and changes the approach:**

1. **`main` has moved.** `origin/main` is now `648e4f5` (HARNESS-144 DONE,
   PR #233) and its `VERSION` reads `163 (2026-12-07)`. So GREEN's bump is
   **163 -> 164**, not 162 -> 163, unless more lands first. Re-read
   `origin/main` at GREEN. HARNESS-144 also changed `floors.conf` (classify,
   refresh rows and an end-of-file comment) and `floors.test.sh`; this branch
   has not merged `main` (RED commits nothing), so the merge, expected to
   conflict only textually at the end-of-file comment of `floors.conf`, is
   the orchestrator's or GREEN's, with the floor rows re-read after it (C-6,
   C-7).
2. **C-4 and C-6 amended:** `selftest-needed` adds 21, floor 1234 (see C-4).
3. `run-queue`'s `cm121` now builds its own section and fence from the file it
   is given (`rt_files`) instead of reusing `$W/rt.fence` from the 120 block;
   per-label files, so the fixture call does not overwrite the real tree's.
4. `_lib.sh` is sourced by every suite, so `selftest-needed.sh --suites` says
   `all` for this diff: the pre-PR self-test is the full run (C-7).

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

**Round 1, 2026-12-07.** Fresh `lead-po` dispatch on the DIFF-REVIEW row,
planned `fable`, resolved `claude-fable-5-2` (Fable 5.2); no override was given
with the dispatch. Diff read: `git diff 648e4f5..HEAD` at `7c23697`. No file
was changed but this section; every experiment ran in scratch clones of
`7c23697` outside the worktree.

What this change does: The self-test's 36 pins on the template's `CLAUDE.md`
wording, and the one pin on `project.conf`'s format comment, now ask one shared
reader in `.claude/tests/_lib.sh` whether the tree is the template. Where it is
not (a bootstrapped project, or an unbootstrapped copy without the marker story
file) each pin still executes one assertion and passes without reading the
file, so counts and floors are the same everywhere. `attest` also stops
declaring that it never reads the real `CLAUDE.md`, so a `CLAUDE.md` change
now selects it.

What was checked, and how:

- **Nothing stands down in this repository.** `left_reading` over the worktree
  prints `template` for both constants (`HARNESS-145`, `HARNESS-137`; both
  story files are in the tree, `BOOTSTRAPPED=no` at `project.conf:329`). On a
  clone with DV-2's six-place mutation applied to `CLAUDE.md`, the six suites
  went red on exactly ten pins after the merge of `main`: `attest 228/1`,
  `mutate 329/1`, `reporting 30/1`, `run-queue 1025/2`,
  `selftest-needed 1230/4`, `story 99/1`. The real-tree calls compute the
  reading inside the function, so no call can be handed a word.
- **A bootstrapped consumer passes.** Clone with `project.conf` replaced by
  three lines (`BOOTSTRAPPED=yes`, one gate, one evidence line) and `CLAUDE.md`
  replaced by `# house rules`: `attest 229`, `classify 77`, `floors 9`,
  `gates 1236`, `lib 356`, `mutate 330`, `reporting 31`, `run-queue 1027`,
  `selftest-needed 1234`, `story 100`, all `0 failed`, every floor met
  (4629 executed, 4629 declared). The HARNESS-131 selection lists are in that
  `selftest-needed` count.
- **An adopted copy passes.** Clone with `BOOTSTRAPPED=no`, `HARNESS-145.md`
  and `HARNESS-137.md` deleted, `CLAUDE.md` replaced by `# house rules` and the
  format line removed from `project.conf`: the same nine suites, the same
  counts, `0 failed`, every floor met (4552 of 4552).
- **The floors** are what the suites execute on the merged tree, in all three
  shapes above; `floors.conf` and `floors.test.sh` agree (the `floors` suite
  passes).
- **BOOTSTRAPPED spellings and CRLF.** `left_reading` takes the first
  `^BOOTSTRAPPED=` line, the text after the first `=`, all whitespace removed,
  as `gates.sh:103-105` does; rows 5 to 10 of `lib.test.sh` pin padding, CRLF,
  first-of-two, `YES`, a commented line and no file. A missing `CLAUDE.md`
  cannot abort a suite: the suites run without `set -e`, and each reader
  silences its own stderr.
- **SIGPIPE and `grep -c`.** `bash scripts/check-sigpipe.sh` and
  `bash scripts/check-grep-count.sh` both exit 0 on the worktree. The one new
  `printf | grep -q` (`lib.test.sh`, rows 11 and 11b) writes a single line
  that `grep` must read whole before it can exit.
- **Other real-tree reads of a LEFT file.** Every suite was searched for reads
  of `CLAUDE.md`, `project.conf`, `paths.conf`, `docs/**`, `.gitignore` and
  `.github/workflows` under `$REPO_ROOT`, and the eight suites that still
  declare `fixture-only: CLAUDE.md` were read for a read through a variable.
  One was found, and it is finding 1.

**Should fix:**

1. **`classify` pins the text of a consumer's own `paths.conf`** (`.claude/tests/classify.test.sh:382-386`)
   - **What this is:** HARNESS-144's AC-2(a) assertion, which came in with the
     merge of `main`. It reads the real `.claude/harness/paths.conf` and
     expects `docs | **/*.md` exactly once and as the last rule line.
   - **Problem:** `paths.conf` is a file the refresh leaves for a hand merge.
     A project that keeps its own rule last, which is what the refresh told
     projects to do until HARNESS-144, reads `1/test | e2e/**` where
     `1/docs | **/*.md` is expected (measured on the pre-144 file with one
     appended rule). So `classify` fails in that project after a refresh, on
     the same kind of pin this story removes. The story's Out of scope line
     "`paths.conf` ... no assertion over their text was found" was true when
     written and is not true of the merged tree.
   - **Fix:** In `.claude/tests/classify.test.sh`, put that one assertion
     through `left_pin` with
     `left_reading "$REPO_ROOT" "$LEFT_SINCE_PATHS_CONF"`, and add
     `LEFT_SINCE_PATHS_CONF="HARNESS-144"` to `.claude/tests/_lib.sh`. One
     assertion in, one out, so no floor moves. `classify.test.sh` is outside
     this story's `**Writes:**` line, so cutting it as a follow-up story and
     correcting the Out of scope sentence in
     `docs/backlog/stories/HARNESS-145.md` is an equally sound way to take it.
   - **If we skip it:** The next refresh of a project whose `paths.conf` has
     not been re-merged turns its self-test red in `classify`, with nothing in
     this story's record saying the case is known.
   - **Route:** RED

Not checked: the full self-test and the full gate run on the worktree (one is
running there now, started by the orchestrator); `ship69` in `gates.test.sh`,
which the story leaves on the two-word reader and lists as follow-up 1; and
whether HARNESS-144 meant its `paths.conf` pin to fail a consumer on purpose,
which that story does not say. The residual the story's Notes already put to
the user stands: if the story file a `LEFT_SINCE_*` constant names is deleted
or the constant is misspelt, this repository reads `adopted` and the pins pass
without judging anything, with no count moving.

**Finding 1, orchestrator decision (2026-12-07): declined here, carried to a
follow-up story.** The assertion arrived with HARNESS-144, outside this
story's `**Writes:**` and criteria, and whether HARNESS-144 meant it to hold
in a consumer is that story's question; Out of scope now says so.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-07T22:09:39Z
    commit: 7c23697
    tree:   a55aa6b17e20881cba37c9ba825385af846c7517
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


- 2026-12-07, PLANNED. **Not already delivered.** The nine blocks read the
  real `CLAUDE.md` on `main` at `b99a126`, at the lines Context's table
  gives; each was read, not inferred from the brief. The brief's list was
  three sites; its sweep added five; this one confirmed all eight, split
  `selftest-needed` into its three blocks, and found the false
  `# fixture-only:` declaration in `attest.test.sh` (C-4).
- 2026-12-07, PLANNED. **The decision on the unbootstrapped consumer
  (AC-3), taken by the PO, not put to the user as a blocker.** Options
  weighed:
  1. *The story file as the marker* (taken, in one-id-per-file form). A tree
     copied from this repository holds exactly the story files that existed
     when it was copied, because `docs/**` is never overwritten and the
     refresh ADDS only `docs-shipped.conf`'s `ship` paths. So "holds
     `HARNESS-145.md`" is "its `CLAUDE.md` was copied after the pins were
     what they are now". No new file, no script change, nothing for the
     refresh to maintain.
  2. *One story id per pin* (rejected). Exact per pin, but nine ids to get
     wrong, each a silent stand-down here if misspelt, and the pin on line
     numbers 160 to 162 belongs to whichever story last added a line above
     it. One id for the file is coarser only in the safe direction: a tree
     copied before HARNESS-145 stands down on pins it would have passed.
  3. *"Holds that story or any later one"* (rejected). It survives one
     story file being pruned upstream, but story numbers are not merge
     order (HARNESS-139 and HARNESS-144 are open beside this one), so a
     copy taken between two merges would read as template and fail.
  4. *A release stamp in a LEFT file, compared with `VERSION`* (rejected
     for this story). It needs a second file bumped on every release and
     `check-boundaries.sh` to enforce the bump, which is a script change
     and its own story.
  5. *Accept the residual* (not taken; it is the user's to choose, and
     dropping AC-3 before RED is how). The case for it: no such project has
     been reported, an unbootstrapped copy has no text of its own in
     `CLAUDE.md` yet, and the failure is loud and fixed by copying one
     file. The case against, which decided it: the rule of HARNESS-099 is
     that a consumer cannot be failed by a file the refresh leaves it, the
     marker costs one `-f` test in a reader this story writes anyway, and
     HARNESS-143's review routed the same case here.
- 2026-12-07, PLANNED. **What the marker leaves open; the user should know
  all three.** (a) *Silent in this repository if the story file goes.* If
  `docs/backlog/stories/HARNESS-145.md` (or whichever file the constant
  names later) is deleted or archived upstream, this repository reads
  `adopted` and all thirty-six pins pass without judging anything; the
  counts and floors do not move. Upstream without the file is the same
  shape as an old copy, so no assertion can tell them apart. Old story
  files are not pruned today; a prune must leave that one. (b) *A later
  story that changes a pin and does not bump the constant* leaves a copy
  taken between the two stories failing, loudly, as every such copy does
  today. (c) *An unbootstrapped copy that edited its `CLAUDE.md` and kept
  upstream's story files* still fails. Narrower than today, not closed.
- 2026-12-07, PLANNED. **Proposed follow-ups, not cut as stories here**
  (the next free id is checked when one is planned; other sessions are
  cutting stories):
  1. `gates.test.sh`: `ship69` onto `left_reading`. `doc143` is done here
     (AC-7, C-10), which closes HARNESS-143's "Nice to have 1". `ship69` is
     left for the reasons Out of scope gives; if it moves, the constant it
     shares with `doc143` must then name the newest story that changed
     either pinned text.
  2. Guards over KEPT files (`reporting`'s command table, `shipped-docs`'
     skill scan): Out of scope has the two seen.
- 2026-12-07, PLANNED. **One cycle, twelve files.** More files than a
  story usually writes, and still one behaviour: one reader, and the same
  three-line change applied at ten call sites. Split by suite, each half
  would write `_lib.sh` and the two floor files; split reader from call
  sites, the first half would deliver a function nothing calls. The cost is
  run time, not judgement: RED runs eight suites, and again under
  `mutate.sh`.
- 2026-12-07, PLANNED. **RED ends green, by design** (C-7). The
  orchestrator should expect eight passing count lines from RED with DV-1
  to DV-3 pasted, AC-6's failing run in the handoff, and a GREEN that only
  bumps `VERSION`. If the procedure for leaving RED wants a failing run,
  DV-1's is it.
- 2026-12-07, PLANNED. **The brief's real-tree consumer probe, not taken as
  written.** It suggested mutating `CLAUDE.md` with `BOOTSTRAPPED` flipped.
  `mutate.sh` changes one file per run, and a consumer differs from this
  tree in two; flipping `BOOTSTRAPPED` alone leaves `CLAUDE.md` whole, so
  every pin would pass whether it judged or stood down. The consumer shape
  is the fixtures', earned by DV-1; the real-tree probe is DV-2's, on the
  template path. HARNESS-143 C-6 measured the other reason not to flip the
  real file: `gates.sh --audit` then fails on the template's unconfigured
  gates.
- 2026-12-07, PLANNED. The commands of DV-1 and DV-2 are inline code on a
  line of their own, not indented blocks: `check-boundaries.sh` counts any
  four-space block in `## Deferred verifications` as a pasted result
  (HARNESS-142, Notes).
- 2026-12-07, PLANNED. **Open collisions.** HARNESS-139 and HARNESS-144 are
  at REVIEW in their own worktrees and both write `floors.conf`,
  `floors.test.sh` and `VERSION`. Their rows differ from this story's
  seven, so the merges should be textual, not semantic; whichever lands
  first, this branch merges `main` in and re-reads all three (C-6, C-7).
- 2026-12-07, PLANNED. **Baselines measured** on `b99a126`, Windows host,
  local, `SELFTEST_JOBS=4 bash scripts/selftest.sh lib mutate run-queue
  selftest-needed reporting story attest`, 10 min 25 s: `attest: 226
  passed, 0 failed`, `lib: 332`, `mutate: 328`, `reporting: 27`,
  `run-queue: 1021`, `selftest-needed: 1213`, `story: 97`; `all 7 suite(s)
  met their declared floor (3244 assertions executed, 3244 declared)`. Each
  suite executes exactly its floor, so C-6's left column is also the
  measured count. Expected at the end of RED: 356, 330, 1027, 1230, 31, 100
  and 229, in C-6's order.
- 2026-12-07, PLANNED. **DV-2 measured ahead of RED, on the suites as they
  stand** (`b99a126`, Windows host, local, through `scripts/mutate.sh`,
  about 10 minutes). The pins read the real tree today, so the template
  path's prediction could be run before any of it is rewritten. It came out
  as DV-2's table says: `6 line(s) changed`, `attest: 225 passed, 1
  failed`, `mutate: 327 passed, 1 failed`, `reporting: 26 passed, 1
  failed`, `run-queue: 1019 passed, 2 failed`, `selftest-needed: 1209
  passed, 4 failed`, `story: 96 passed, 1 failed`, the ten `FAIL` titles
  being the ten the table names, then `restored (verified byte-for-byte
  ...)` and `mutate.sh --check` clean. Two things follow. RED may read the
  expression out rather than re-derive it; and after RED's change the same
  run must fail the same ten titles with each suite's new count behind
  them (329/1, 1025/2, 1226/4, 30/1, 99/1, 228/1), which is AC-2 seen from
  outside: a title or a count that moved is a pin that changed. This
  measurement is not DV-2's result; RED still runs DV-2 on its own tree and
  pastes that. It also showed the `mutate` suite runs clean under an outer
  `mutate.sh` (its one failure is the pin), and that `mutate.sh`'s command
  needs `env` before `SELFTEST_JOBS=4`, which is how DV-1 and DV-2 spell it.
- 2026-12-07, PLANNED, amended before RED at the orchestrator's request.
  **`doc143` brought in scope** (AC-7, C-10, DV-3, `gates` floor 1230 to
  1236, `lib` 355 to 356 for row 11b, DV-1 38 to 40). The first cut left it
  as a follow-up; the brief had it in scope, and without it the story
  shipped the rule and left the one measured case failing. `gates` was not
  in PLANNED's baseline run: 1230 is its floor and the count HARNESS-143
  recorded today (`gates: 1230 passed, 0 failed`), so RED measures it.
  DV-2's pre-measurement is unaffected: it does not run `gates`. The
  pre-RED baselines line above gives seven suites; with `gates` the
  expected counts at the end of RED are 356, 330, 1027, 1230, 31, 100, 229
  and 1236.
- Self-test at GATES → REVIEW (2026-12-07): full run, `SELFTEST_JOBS=4 bash scripts/selftest.sh` through attest.sh, in `D:/adh-HARNESS-145` after the merge of main: `38 harness suite(s) passed`, `assertion floors: all 38 suite(s) met their declared floor (9925 assertions executed, 9924 declared)`.
- Follow-up (not this story): diff review finding 1, `classify.test.sh:382-386` (HARNESS-144) pins a consumer's own `paths.conf` text.
