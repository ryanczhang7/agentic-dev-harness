---
id: HARNESS-130
title: check-boundaries validates every story file in one pass
slug: check-boundaries-validates-every-story-f
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-130-check-boundaries-validates-every-story-f
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/check-boundaries.sh, .claude/tests/boundaries.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/selftest.test.sh, .claude/tests/floors.test.sh, .claude/harness/VERSION]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

`scripts/check-boundaries.sh` opens by checking that every story file in
`docs/backlog/stories/` is well formed (block 1, `:146-160` at main
`d495ae7`). It does so one file at a time, with a separate program for each
question: `basename`, an `awk` for the first line, five `grep`s for the
frontmatter keys, two `awk`s for `id` and `phase`, a `grep` against
`phases.conf`, a `grep` for the criteria heading. Later, when the branch name
carries no story id, a second loop (`:206-210`) asks every story file for
its `branch:` with one more `awk` each.

The audit `docs/wiki/audits/runtime-cut-2026-11-25.md` (finding **ST-5**,
decision 7) proposes one `awk` over all the story files. **The decision is
settled; the numbers are not**, so they were re-measured at PLANNED with
`trace_script` from `.claude/tests/_lib.sh` on a project fixture, with a
base ref that does not exist so the run ends after block 2:

| Story files | External processes | Of which per story |
|---|---|---|
| 3 | 38 | 11 (`grep` 7, `awk` 3, `basename` 1) |
| 6 | 71 | 11 |

So block 1 costs 11 programs per story file plus 5 fixed (the audit says
"about 14", counting forks), and this repository had 127 story files at
PLANNED: about 1,400 programs before the first real check, on every
`check-boundaries.sh` run, local and CI. The audit's 198.5 s for one local
run was not re-measured; the criteria use process counts, which do not
depend on the host.

The checks do not change. The same five questions are asked of every file,
the same lines are printed in the same order, and the exit status is the
same. The one behaviour that looks like a defect is kept and named (Contract
C-4): a `phase:` value is matched against `phases.conf` as a regular
expression, so `R.D` is accepted today.

**The gate that judges it.** Every gate is unconfigured in this repository.
The artifact is judged by the `boundaries` suite under its floor in
`.claude/tests/floors.conf`; `sigpipe` and `grep-count` scan the script as
tree guards. CI runs the full self-test and `check-boundaries.sh` itself on
the PR.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->


Every case is a `make_project_fixture` tree. "A block-1 run" is
`bash scripts/check-boundaries.sh no-such-base` in it: the base ref does not
exist, so the script runs block 1 and block 2, prints the note
`base ref 'no-such-base' not available; skipped diff checks` and exits with
block 1's status. "The count" is `trace_script`'s TOTAL of external
processes for that run. A "well-formed story" is what `story <fixture> <id>
PLANNED` in `_lib.sh` writes. Output is compared whole, line for line.

- **AC-1 (the cost does not grow with the story count)** — Given a fixture
  holding 3 well-formed stories and the same fixture holding 6, when a
  block-1 run is traced in each, then the two counts are equal, the count
  is at most 6, and neither trace shows a `basename` or a `grep`.
  *Control:* today the counts are 38 and 71. The trace's `.out` holds
  `ok    story files validated`, so a run that died before block 1 does not
  pass.

- **AC-2 (a clean tree says what it said)** — Given only well-formed
  stories, when a block-1 run is made, then its whole output is the three
  lines `ok    story files validated`, `ok    harness state not tracked`
  and the base-ref note, and it exits 0.

- **AC-3 (each fault, alone, gets today's line)** — Given two well-formed
  stories `T-1` and `T-3` and a story `T-2` carrying exactly one fault, when
  a block-1 run is made, then its whole output is the `FAIL` line or lines
  below for `docs/backlog/stories/T-2.md`, then `ok    harness state not
  tracked`, then the note; there is no `story files validated` line; and it
  exits 1. One case per fault:
  1. the first line does not begin `---`: `FAIL  <file>: missing YAML
     frontmatter`, and no other line for that file even though it also lacks
     every key and the criteria heading;
  2. the file is empty (0 bytes): the same single line;
  3. no line begins `title:`: `FAIL  <file>: frontmatter missing 'title'`;
     likewise `type` and `status`;
  4. no line begins `id:`: `frontmatter missing 'id'`, then
     `frontmatter id '' does not match filename 'T-2'`;
  5. no line begins `phase:`: `frontmatter missing 'phase'`, then
     `unknown phase ''`;
  6. `id: T-9`: `frontmatter id 'T-9' does not match filename 'T-2'`;
  7. `phase: BOGUS`: `unknown phase 'BOGUS'`; and `phase: RE`, a prefix of
     a real phase: `unknown phase 'RE'`;
  8. no line begins `## Acceptance criteria`: `no '## Acceptance criteria'
     section`.
  *Control:* `T-1` and `T-3` are in every case and are never named, so a
  script that reports every file, or the wrong file, fails.

- **AC-4 (several faults keep their order)** — Given `T-2` with no `id`,
  `title`, `type`, `status` or `phase` line and no criteria heading, and
  `T-3` with `phase: BOGUS`, beside a well-formed `T-1`, when a block-1 run
  is made, then the output is, in this order: for `T-2`, the five
  `frontmatter missing` lines in the order id, title, type, status, phase,
  then the id-mismatch line, the unknown-phase line and the
  no-criteria line; then `T-3`'s unknown-phase line; then the two closing
  lines. Exit 1.

- **AC-5 (what counts as present stays what it was)** — Given a story whose
  frontmatter has no `title:` line and whose body has a line beginning
  `title:`, then no `frontmatter missing 'title'` line is printed (the key
  test reads the whole file). Given `phase: RED   # a comment`, then the
  phase is accepted (the value's trailing comment is stripped). Given an
  `id:` line only in the body, below the closing `---`, then the
  id-mismatch line is printed with an empty id (values are read from the
  frontmatter only). Given `phase: R.D`, then no unknown-phase line is
  printed (Contract C-4).
  *Control:* each of the four is beside AC-3's case 7, where a wrong phase
  is refused, so "accepts everything" does not pass.

- **AC-6 (finding the story that claims a branch does not grow either)** —
  Given a fixture on a branch named `bug/none` that no story claims, with
  `main` as the base, holding 3 well-formed stories, and the same holding
  6, when `bash scripts/check-boundaries.sh main` is traced in each, then
  the two counts are equal and both outputs hold `no story claims branch
  'bug/none'`. Given the branch claimed by one story's `branch:`, the run
  goes on to that story's checks as today (`ok    story T-1 is in ...`);
  given two stories claiming it, the output holds the existing line naming
  both ids in file order, `(T-1 T-2)`.
  *Control:* today the first pair of counts differ by 36 (11 per story in
  block 1 and one more `awk` per story in the lookup).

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

**Writes:** `scripts/check-boundaries.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/selftest.test.sh`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason; GREEN builds what
the amended block says. The acceptance criteria are not amendable this way.
No function changes signature, so there is no caller list.

**C-1. Who writes which.** Every path above classifies as `harness`. RED
(test-developer) writes `boundaries.test.sh`, the suite's raised floor and
the hand-copied floor table (in `selftest.test.sh` today; in
`floors.test.sh` if HARNESS-131 has merged). GREEN (feature-developer)
writes `scripts/check-boundaries.sh` and nothing else. GATES writes
`VERSION`. **Not written: `.claude/hooks/lib.sh`** (`frontmatter_value`
stays as it is, for its other callers; a change there selects every suite),
`.claude/tests/_lib.sh`, `.claude/harness/phases.conf`.

**C-2. Block 1 as one pass.** One `awk` reads `.claude/harness/phases.conf`
first and then every `docs/backlog/stories/*.md` the shell's glob gives, in
the glob's order, and prints what block 1 has to say. The shell replays
those lines through `problem` in the order printed (so `fail` is set in the
script's own shell, not in a pipeline's subshell), and prints `ok    story
files validated` when there were none. No per-file program: no `basename`,
no per-key `grep`, no per-file `frontmatter_value`. When the glob matches
nothing the block prints only the `ok` line, as today.

Per file, the same five checks, in today's order, with today's text
(`<f>` is the path as globbed, `<base>` its name without directory and
`.md`):

1. first line does not begin `---`, or the file has no line at all, or it
   cannot be read: `<f>: missing YAML frontmatter`, and nothing else for
   that file;
2. for each of `id title type status phase`, in that order: no line of the
   WHOLE file begins with the key and a colon: `<f>: frontmatter missing
   '<key>'`;
3. the frontmatter's `id` value is not `<base>`: `<f>: frontmatter id
   '<value>' does not match filename '<base>'`;
4. the frontmatter's `phase` value names no row of `phases.conf`: `<f>:
   unknown phase '<value>'`;
5. no line of the whole file begins `## Acceptance criteria`: `<f>: no '##
   Acceptance criteria' section`.

**C-3. A frontmatter value is `frontmatter_value`'s** (`lib.sh:1486`),
restated because the awk must agree with it without calling it: the
frontmatter is from line 2 to the line before the next line beginning
`---`, and only if line 1 begins `---`; the value is taken from the FIRST
line that begins with the key and a colon; everything up to and including
the first colon and the whitespace after it is removed, then a trailing
comment (optional whitespace, `#`, the rest). A file with an empty
frontmatter value and a file with no such line both give the empty string.
A file with no line at all never reaches a per-line rule, so it has to be
found from the argument list at the end, and its line printed in its place
in the order, not after everything else.

**C-4. The phase test keeps today's answer for every value.** Today it is
`grep -qE` of `^[[:space:]]*<value>[[:space:]]*\|` against `phases.conf`,
with the value pasted into the expression. For a value made only of
letters, digits, `_` and `-` that is exactly "the text before the first `|`
of some line, trimmed, equals the value", and the awk answers it from the
table it loaded. For any other value (empty, a dot, a space, a bracket, a
trailing CR) the awk does not guess and does not build a regular expression
from it (a malformed one would kill the awk and silence block 1): it hands
the file and value back, and the shell asks the same `grep` as today for
that one file, in that file's place in the order. So `R.D` is still
accepted and `[` is still refused, and a clean tree never takes that path.
Tightening the test to an exact match is a behaviour change and is not this
story (Out of scope).

**C-5. The claimant lookup as one pass** (`:204-217`). When the branch name
carries no story id, one `awk` over the same glob prints the `<base>` of
every story whose frontmatter `branch` value (C-3) equals the branch, in
glob order; the `case` on how many there are is unchanged, and so are its
three outcomes. The branch is passed through the environment, not `-v`,
which would read backslash escapes in it.

**C-6. The assertions.** A new `describe` in `boundaries.test.sh`, for
HARNESS-130. Whole output compared with `assert_eq` against text spelled in
the suite from C-2's formats, not captured from the script; exit status
asserted separately (`run_boundaries`' reason, in that suite's header). The
counts use `trace_script` and `ext_count` from `_lib.sh`, as
`gates.test.sh` and `doctor.test.sh` do. In RED, AC-1 and AC-6's count
assertions fail (38 against 71; 51 against 87) and every output assertion
passes, because the script already prints these lines; Deferred
verifications says what earns them.

**C-7. The script's own guards, and the planned return to RED.**
`bash scripts/check-sigpipe.sh` and `bash scripts/check-grep-count.sh` stay
clean over the new lines: no pipeline into an early-exit reader, no printing
`grep -c` fallback.

`.claude/tests/sigpipe.test.sh` pins three lines of this script by number,
in its `DISCARDED` list (`:574-576`: script lines 399, 438 and 630, each
with the text the line must begin with), and asserts first that each
numbered line still holds that text. Block 1 sits above all three, so when
its length changes those assertions fail as stale, which is what they are
for. Nobody can know the new numbers before GREEN, and tests are frozen
during GREEN. So this is planned, not discovered: GREEN reports the three
new line numbers in the story; the orchestrator sets the phase back to RED;
the test-developer changes those three numbers and nothing else in that
suite; the entry goes under `## Regressions` with the stale failure and the
passing run pasted, and the story returns to GATES. Two more places in that
suite name script lines 323 and 382 in comments (`:1127`, `:1174`); they
are updated in the same edit so the comments stay true. GREEN does not pad
block 1 to keep the old numbers.
*Amended in RED (R-1), by the test-developer:* two further comments in that
suite (`:1205` and `:1235`) are updated in the same edit, because the R-1
adjudication found their numbers stale too (the scaffold-inventory matcher
is at 326, not 234; line 144 no longer holds a frontmatter reader, block 1's
being replaced by this story's awk) and a comment naming the wrong line is
what this clause exists to prevent; no code line changes.

**C-8. Oracle partition.** Settled, read out: the counts 38, 71, 51 and 87
as today's controls, and the bound 6 (five fixed programs measured at
PLANNED, `rm`, `dirname`, `mkdir` and two `git`, plus the one `awk`).
Mechanical, pinned exactly: every output line and exit status in AC-2 to
AC-6. Nothing is oracle-free.

**C-9. Portability.** awk as POSIX specifies it (the CI runner's and Git
Bash's both run the script): no `BEGINFILE`, no `gensub`, no arrays of
arrays. A story path holding `=` after a `/` is a file to awk, not an
assignment, because the text before the `=` is not a variable name.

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

The budget is `rules.md`, "Mutation work per story". Three entries: the
"defect put back", one mutation for the output assertions (they are written
against a script that already prints those lines, so they pass on arrival),
and the probe against a real line of the tree, because block 1 is a rule
over `docs/backlog/stories/` and its fixtures were written from the same
reading as the rule. Each runs through `scripts/mutate.sh`; the first two
against `bash scripts/selftest.sh boundaries`, never the full self-test.
Paste the expression, the failing assertions with expected and actual, the
summary line and `mutate.sh`'s restore line.

- **DV-1 (defect put back: a program per story file).** With one line
  inserted before the block-2 comment of `scripts/check-boundaries.sh`,
  `for f in docs/backlog/stories/*.md; do basename "$f" >/dev/null; done`,
  AC-1 **must** fail on all three of its claims (the counts at 3 and 6
  stories differ by 3, the count exceeds 6, a `basename` is traced) and
  AC-6's equality **must** fail; every output assertion still passes. RED
  cannot run it against the new block: it does not exist yet. **Owner:
  GATES.**

  Result (GATES, 2026-11-30): as predicted. Four failures, exactly AC-1's
  three claims and AC-6's equality; every output assertion passed.

```
$ bash scripts/mutate.sh scripts/check-boundaries.sh \
    '/^# --- 2\. Runtime state must never be committed/i for f in docs/backlog/stories/*.md; do basename "$f" >/dev/null; done' \
    -- bash scripts/selftest.sh boundaries
    FAIL HARNESS-130 AC-1: a block-1 run spawns as many external processes over 6 story files as over 3
         3 story files: 9 processes; 6 story files: 12
         (by command: 1 rm, 1 dirname, 2 git, 1 awk, 3|6 basename, 1 mkdir)
    FAIL HARNESS-130 AC-1: a block-1 run spawns at most 6 external processes (five fixed and one awk), over 3 story files and over 6
         expected: yes yes
         actual:   no (9) no (12)
    FAIL HARNESS-130 AC-1: no basename is run by a block-1 run, over 3 story files or over 6
         expected: 0 0
         actual:   3 6
    FAIL HARNESS-130 AC-6: looking for the story that claims the branch spawns as many external processes over 6 story files as over 3
         3 story files: 20 processes; 6 story files: 23
         (by command: 1 rm, 1 dirname, 4 grep, 4 git, 1 sed, 5 awk, 3|6 basename, 1 mkdir)

boundaries: 745 passed, 4 failed
FAIL boundaries  did 745 units of work, below the floor of 749 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-130/.claude/state/mutations/scripts_check-boundaries.sh.20261130T161253Z.163.bak) ===
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

- **DV-2 (AC-3 to AC-5: a check dropped).** With `status` removed from the
  key list of the new awk, AC-3's missing-`status` case and AC-4's ordered
  output **must** fail, and the missing-`title` and missing-`type` cases
  still pass. **Owner: GATES.**

  Result (GATES, 2026-11-30): as predicted. Three failures: AC-3.3
  missing-`status` (output and exit status) and AC-4's ordered output; the
  AC-3.3 missing-`title` and missing-`type` cases are among the 746 passed.

```
$ bash scripts/mutate.sh scripts/check-boundaries.sh \
    's/split("id title type status phase"/split("id title type phase"/' \
    -- bash scripts/selftest.sh boundaries
    FAIL HARNESS-130 AC-3.3: a story with no status: line is told the status is missing: the whole output, line for line
         expected: FAIL  docs/backlog/stories/T-2.md: frontmatter missing 'status'
         ok    harness state not tracked
           base ref 'no-such-base' not available; skipped diff checks
         actual:   ok    story files validated
         ok    harness state not tracked
           base ref 'no-such-base' not available; skipped diff checks
    FAIL HARNESS-130 AC-3.3: a story with no status: line is told the status is missing: the exit status
         expected: 1
         actual:   0
    FAIL HARNESS-130 AC-4: T-2's five missing keys (id, title, type, status, phase), its id, phase and criteria lines, then T-3's phase, in that order: the whole output, line for line
         expected: ... frontmatter missing 'type'
                       FAIL  docs/backlog/stories/T-2.md: frontmatter missing 'status'
                       FAIL  docs/backlog/stories/T-2.md: frontmatter missing 'phase' ...
         actual:   ... frontmatter missing 'type'
                       FAIL  docs/backlog/stories/T-2.md: frontmatter missing 'phase' ...
         (every other line identical)

boundaries: 746 passed, 3 failed
FAIL boundaries  did 746 units of work, below the floor of 749 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-130/.claude/state/mutations/scripts_check-boundaries.sh.20261130T170635Z.63002.bak) ===
  194:     BEGIN { nk = split("id title type status phase", key, " ") }
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

- **DV-3 (the rule against the tree it judges).** Through `bash
  scripts/mutate.sh docs/backlog/stories/HARNESS-001.md '<expression that
  turns its frontmatter phase line into phase: BOGUS>' -- bash
  scripts/check-boundaries.sh no-such-base`, the run **must** print `FAIL
  docs/backlog/stories/HARNESS-001.md: unknown phase 'BOGUS'` and no other
  `FAIL` line, and exit 1; and without the mutation the same command prints
  `ok    story files validated`. Paste both outputs' first lines and the
  restore line. This is the only run of the new block over the real story
  files, of which there are more than a hundred, written over three months
  by hand and by script. **Owner: GATES.**

  Result (GATES, 2026-11-30): as predicted. Mutated: the one FAIL line,
  exit 1. Unmutated: `ok    story files validated`, exit 0.

```
$ bash scripts/mutate.sh docs/backlog/stories/HARNESS-001.md 's/^phase: DONE$/phase: BOGUS/' \
    -- bash scripts/check-boundaries.sh no-such-base
=== mutate: docs/backlog/stories/HARNESS-001.md (1 line(s) changed by s/^phase: DONE$/phase: BOGUS/) ===
  8 - phase: DONE
  8 + phase: BOGUS

=== mutate: running bash scripts/check-boundaries.sh no-such-base ===
FAIL  docs/backlog/stories/HARNESS-001.md: unknown phase 'BOGUS'
ok    harness state not tracked
  base ref 'no-such-base' not available; skipped diff checks

=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-130/.claude/state/mutations/docs_backlog_stories_HARNESS-001.md.20261130T173814Z.1552.bak) ===
  8: phase: DONE

$ bash scripts/check-boundaries.sh no-such-base; echo "exit=$?"
ok    story files validated
ok    harness state not tracked
  base ref 'no-such-base' not available; skipped diff checks
exit=0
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

Planned by `bash scripts/plan.sh write HARNESS-130` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of five (HARNESS-128 to 132).
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- ADJUDICATE R-1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-30; UPHELD; no override reported.
- RED return R-1, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- GATES, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported. DV-1..3 as predicted; gates exit 0 (nothing configured, BOOTSTRAPPED=no).
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-30; no override reported. Verdict Ship, two Should fix (user: fix both).
- RED return R-2, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- GATES fix (round 1 finding 1), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-30; no override reported.
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-30; no override reported. Verdict Ship, no findings.
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **Per-section re-reads** (audit **ST-6**): `section`, `has_content`,
  `has_pasted_output` and the other helpers that read the one active story
  several times. A later story.
- **Tightening any check.** The phase test stays a regular-expression match
  (`R.D` accepted), the key test stays a whole-file test (a `title:` line
  in the body counts), and nothing new is validated. `phase.sh` refuses a
  regex-shaped phase name already; whether `check-boundaries.sh` should is
  a separate decision.
- **Blocks 2 onward**, apart from the claimant lookup of C-5.
- **`frontmatter_value` and `frontmatter_list` in `lib.sh`.** Not edited,
  and still used by the rest of the script for the one active story.
- **Wall-time claims.** The audit's 198.5 s local run is not a criterion;
  the criteria are process counts.
- **Message text, the `ok` / `FAIL` prefixes, and exit statuses.**

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level: the whole script, run as a process in a `make_project_fixture`
tree, in one new describe of `.claude/tests/boundaries.test.sh`,
"HARNESS-130: block 1 validates every story file in one pass, and says what
it said", placed after HARNESS-103's block and before HARNESS-107's exit-trap
assertion. It owns one fixture, `H130F`, and rewrites its story files per
case. Cost is read from `trace_script`'s TOTAL (process counts, so identical
on any host); output is compared WHOLE with `assert_eq` against lines spelled
in the suite from C-2's formats, exit status asserted separately (C-6). 46
assertions, all unconditional and loop-free.

| Assertions | AC | What |
|---|---|---|
| 1 | AC-1 control | both traced block-1 runs' `.out` holds `ok    story files validated` exactly once |
| 1 | AC-1 | TOTAL over 6 stories equals TOTAL over 3 |
| 1 | AC-1 | both TOTALs at most 6 |
| 1 | AC-1 | `basename` count 0 in both traces |
| 1 | AC-1 | `grep` count 0 in both traces |
| 2 | AC-2 | 3 clean stories: whole output = the three lines; exit 0 |
| 22 | AC-3 | 11 cases (no `---`; 0-byte; no title / type / status; no id; no phase; `id: T-9`; `phase: BOGUS`; `phase: RE`; no criteria heading), each whole output + exit 1, T-1 and T-3 beside it |
| 2 | AC-4 | T-2 with five keys and heading gone + T-3 `BOGUS`: the nine FAIL lines in order, then closing lines; exit 1 |
| 8 | AC-5 | `title:` only in body (clean, 0); `phase: RED   # a comment` (clean, 0); `id:` only in body (id-mismatch with `''`, 1); `phase: R.D` (clean, 0) |
| 2 | C-2 rule 1 | a DIRECTORY named `T-2.md`: the only `FAIL` line is its missing-frontmatter line; exit 1 (stderr not pinned: gawk warns, mawk may differ) |
| 1 | AC-6 | on `bug/none`, base `main`, empty diff: TOTAL over 6 stories equals TOTAL over 3 |
| 1 | AC-6 | both `.out`s hold `  no story claims branch 'bug/none'; the story checks below did not run` exactly once |
| 1 | AC-6 | T-1 (REVIEW) claims the branch: `ok    story T-1 is in REVIEW` once |
| 2 | AC-6 | T-1 and T-2 claim it: the whole `FAIL  branch 'bug/none' is claimed by more than one story (T-1 T-2). ...` line once; exit non-zero |

The HARNESS-107 AC-4 exit-trap assertion's expected text gains
`"${H130F:-}"`, matching the trap line at the top of the suite (the new
fixture is removed by the trap if the suite dies mid-block, and by an
explicit `rm -rf` at the block's end). It adds no assertion.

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

Written by the test-developer, RED, 2026-11-30, model `claude-opus-5-5`
(Opus 5.5; dispatched on `opus`, no override).

### Commands

    bash scripts/selftest.sh boundaries     # the suite holding the new describe (~26 min here)
    bash scripts/selftest.sh floors         # the hand-copied floor table
    bash scripts/gates.sh --fast

Attested runs on this tree (tree `8769454dd05e0aa001476fae3c2d434b6db574e3`):

    bash scripts/attest.sh -- bash scripts/selftest.sh boundaries
      status: ok  exit: 1  duration: 1584s
      last:   1 of 1 harness suite(s) FAILED.
      log:    .claude/state/attest-logs/20261130T071742Z.1424.log
    bash scripts/attest.sh -- bash scripts/gates.sh --fast
      status: ok  exit: 0  duration: 1s
      last:   All required gates passed (0 ran, 5 unconfigured, 0 known).
      log:    .claude/state/attest-logs/20261130T074426Z.68031.log

Plain `bash scripts/selftest.sh floors`: `floors: 9 passed, 0 failed`.
`check-sigpipe.sh` and `check-grep-count.sh` over the tree: 0 findings.
`gates.sh --fast` is green because every gate is unconfigured in this
repository; the suite's floor is what judges it.

### The failure (verbatim, from the boundaries log)

```
  HARNESS-130: block 1 validates every story file in one pass, and says what it said
    FAIL HARNESS-130 AC-1: a block-1 run spawns as many external processes over 6 story files as over 3
         3 story files: 38 processes; 6 story files: 71
         by command, 3 story files:
         1 rm
         1 dirname
         2 git
         21 grep
         9 awk
         3 basename
         1 mkdir
         38 TOTAL
         by command, 6 story files:
         1 rm
         1 dirname
         2 git
         42 grep
         18 awk
         6 basename
         1 mkdir
         71 TOTAL
    FAIL HARNESS-130 AC-1: a block-1 run spawns at most 6 external processes (five fixed and one awk), over 3 story files and over 6
         expected: yes yes
         actual:   no (38) no (71)
    FAIL HARNESS-130 AC-1: no basename is run by a block-1 run, over 3 story files or over 6
         expected: 0 0
         actual:   3 6
    FAIL HARNESS-130 AC-1: no grep is run by a block-1 run, over 3 story files or over 6
         expected: 0 0
         actual:   21 42
    FAIL HARNESS-130 AC-6: looking for the story that claims the branch spawns as many external processes over 6 story files as over 3
         3 story files: 51 processes; 6 story files: 87
         by command, 3 story files:
         1 rm
         1 dirname
         4 git
         25 grep
         1 sed
         15 awk
         3 basename
         1 mkdir
         51 TOTAL
         by command, 6 story files:
         1 rm
         1 dirname
         4 git
         46 grep
         1 sed
         27 awk
         6 basename
         1 mkdir
         87 TOTAL

boundaries: 744 passed, 5 failed
FAIL boundaries  did 744 units of work, below the floor of 749 in .claude/tests/floors.conf
```

**Why it is the right failure.** Exactly the five cost assertions C-6
predicts, and nothing else: the four of AC-1 and AC-6's equality. Each
fails on the measured per-story programs (11 per story in block 1:
`basename` 1, `grep` 7, `awk` 3; one more `awk` per story in the claimant
lookup), and the AC-1 control in the same run passed, so both traced runs
reached the end of block 1 rather than dying before it. Every other
HARNESS-130 assertion passed, and so did all 703 pre-existing ones (744 =
703 + 41). No failure is a fixture, timeout or harness error.

### Measured baselines (this tree, Windows host, Git Bash, gawk 5.4.1, local)

| Run | Story files | TOTAL | C-8's figure (main `d495ae7`) |
|---|---|---|---|
| block-1 run (`no-such-base`) | 3 | 38 | 38 |
| block-1 run | 6 | 71 | 71 |
| `bug/none` against `main`, no claimant | 3 | 51 | 51 |
| `bug/none` against `main`, no claimant | 6 | 87 | 87 |

All four read out unchanged. The AC-6 pair here differs from the PLANNED
measurement in one respect that does not move the numbers: both fixtures
commit their stories on `main` and cut `bug/none` from it (`checkout -B`),
so the diff is empty in both and only the story count differs. The fixed
part of a block-1 run is `rm`, `dirname`, `mkdir` and two `git` = 5, as C-8
says, so AC-1's bound of 6 leaves exactly the one `awk`.

### Files touched

- `.claude/tests/boundaries.test.sh` - the new describe (AC-1..AC-6, C-2);
  the suite's EXIT trap gains `"${H130F:-}"`, and HARNESS-107 AC-4's
  expected trap text with it.
- `.claude/tests/floors.conf` - `boundaries` 703 -> 749 (+46), with a dated
  note.
- `.claude/tests/floors.test.sh` - the hand-copied table, `boundaries 749`.
- this story: `## Test plan`, this handoff.

Not touched: `scripts/check-boundaries.sh`, `.claude/hooks/lib.sh`,
`.claude/tests/_lib.sh`, `phases.conf`, and `.claude/tests/sigpipe.test.sh`
(its re-pin is C-7's planned return to RED after GREEN).
`.claude/tests/selftest.test.sh` is on the Writes line but no longer holds
the floor table (HARNESS-131 moved it to `floors.test.sh`) and was not
written.

### Export shape the tests pin

No module, no function. The interface is the script's stdout+stderr and its
exit status, for `bash scripts/check-boundaries.sh <base>` run from the
repository root with `GITHUB_HEAD_REF` and `PR_HEAD_SHA` empty or unset:

- lines `ok    <text>` (four spaces), `FAIL  <text>` (two spaces), notes
  `  <text>` (two leading spaces), exactly as C-2 and today's script spell
  them; block 1's lines before `ok    harness state not tracked`;
- the process count of a `bash -x` trace (`trace_externals`): a block-1 run
  at most 6, the same at 3 and at 6 story files, no `basename`, no `grep`;
  the claimant lookup the same at 3 and 6;
- for a block-1 run on a tree with any story fault, stderr is part of the
  compared output, so the new block must print nothing on stderr for an
  ordinary file (an empty file included).

Not constrained: how the awk program is written or where it lives in the
script, whether the phase table is read via a file argument or `-v`, the
record format the awk hands back to the shell, how `problem` is replayed
(provided `fail` is set in the script's own shell), and the count of the
claimant run's fixed part (only equality is asserted).

### Passed on arrival, and what earns them

Every output and exit assertion (41 of the 46: AC-1's control, AC-2, AC-3,
AC-4, AC-5, C-2's directory case, AC-6's four output/exit assertions) passes
on arrival, because today's script already prints those lines. That is by
design (C-6): they pin behaviour the rewrite must keep. Nothing in RED earns
them; **DV-2 (owner GATES)** is the mutation that does, and **DV-3 (owner
GATES)** runs the new block over the real story files. DV-1 (owner GATES)
puts the per-story program back and must turn AC-1's three claims and
AC-6's equality red. **I did not run DV-1, DV-2 or DV-3**: they mutate the
new block, which does not exist in RED. They stay with GATES.

The edited HARNESS-107 AC-4 assertion also passes on arrival; it is a
string compare of `trap -p EXIT` against the trap line at the top of the
file, which this edit changed in the same step.

### Expected value of every control

The suite does not fail at import; every assertion executed in this run, so
the measured column is from the attested run itself. GREEN confirms the
same numbers against the shipped block.

| Control | Threshold | Today (measured) | After GREEN (expected) |
|---|---|---|---|
| AC-1 `.out` holds `ok    story files validated` | 1 and 1 | 1 1 | 1 1 |
| AC-1 TOTAL, 3 / 6 stories | equal, each <= 6 | 38 / 71 | 6 / 6 (5 fixed + 1 awk) |
| AC-1 `basename` | 0 0 | 3 6 | 0 0 |
| AC-1 `grep` | 0 0 | 21 42 | 0 0 |
| AC-6 TOTAL, 3 / 6 stories | equal | 51 / 87 (differ by 36 = 3 x 11 + 3) | equal (value not pinned; about 51 - 33 - 3 + 2 = 17 if only block 1 and the lookup change) |
| AC-3 T-1/T-3 never named | no FAIL line for them | none | none |
| AC-3.7 `BOGUS` / `RE` refused (AC-5's control) | the unknown-phase line | printed | printed |

### For GREEN: what changes the approach

- **CI's awk is mawk** (ubuntu runner); here it is gawk 5.4.1. Keep to
  POSIX (C-9): no `BEGINFILE`/`ENDFILE`, no `gensub`, no `length(arr)` if
  you can avoid it, no `nextfile` reliance for correctness. POSIX classes
  like `[[:space:]]` work in mawk 1.3.4 but check any regex you build.
- **A directory named `*.md` in the stories dir** (pinned by the C-2 case):
  today `[ -e ]` passes it and the per-file awk prints `missing YAML
  frontmatter` (gawk also warns on stderr: `awk: warning: command line
  argument ... is a directory: skipped`). With one awk over all files, gawk
  skips it and carries on; mawk may treat it as a read error and stop,
  which would silence every file after it. Do not pass a non-regular file to
  the awk: test `[ -f "$f" ] && [ -r "$f" ]` in the shell while building the
  argument list (no extra process: builtins), report the rest as missing
  frontmatter in order. The test pins only the FAIL lines and exit status,
  so stderr from this case is free.
- **The empty file** (AC-3.2) produces no record, so FNR never reaches 1;
  find it from ARGV at END (C-3) and emit its line at its place in order -
  i.e. buffer per-file output and emit in ARGV order at END, or emit at each
  file boundary and backfill empty files when the next file starts (and at
  END).
- **C-3 details that today's helpers fix:** the key test is
  `grep -qE "^$key:"` over the whole file (a body line counts); the value is
  `frontmatter_value`'s: line 1 must begin `---`, frontmatter ends at the
  next line beginning `---` (or EOF if none), the FIRST line beginning
  `key:` wins, `sub(/^[^:]*:[[:space:]]*/, "")` then
  `sub(/[[:space:]]*#.*/, "")` - that removes from the FIRST `#`, not only
  a trailing comment (`id: A#B` gives `A`). A frontmatter key line counts
  for the key test too, so a story whose `id:` is only in the body gets no
  `missing 'id'` but an empty-id mismatch (AC-5).
- **Empty phase** (AC-3.5, AC-4) falls outside C-4's safe character set,
  so it goes back to the shell's `grep`, which refuses it today (no line of
  `phases.conf` begins with optional space then `|`; the header comment
  `# Format:  <PHASE> | ...` begins with `#`). That is one `grep` per such
  file - acceptable, since AC-1's clean tree never takes that path. If you
  instead decide it in the awk, the answer must still be "unknown".
- **The criteria heading test** is a prefix match (`## Acceptance criteria
  (frozen)` counts).
- Lines are compared whole, so the awk's records must not carry a trailing
  space or CR into the message.

### Contract amendments

None. C-6's predicted RED (38 against 71; 51 against 87, every output
assertion passing) is what was measured.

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

### R-1 (sigpipe.test.sh line pins, the planned C-7 re-pin)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-11-30, upheld: applied the suite's own freshness rule to the current `scripts/check-boundaries.sh` and found the three needles absent at 399, 438 and 630 and present exactly once at 486, 525 and 717, with each line's text identical to the RED commit's

**Which test, and what was wrong.** `.claude/tests/sigpipe.test.sh`, the
"C-5 freshness" assertion (`:577-579` of the suite, the first three entries
of its `DISCARDED` list). It asserts that line 399 of
`scripts/check-boundaries.sh` holds `res=$(printf`, line 438 holds
`rec=$(printf` and line 630 holds `ph_at="$(git show`, each on exactly one
line, before it asserts the guard does not flag them. GREEN (`8c09744`)
added 87 lines net above all three: 75 in the hunk that rewrites block 1
(`@@ -141,22 +141,97 @@`) and 12 in the claimant lookup at the head of
block 3 (`@@ -202,12 +277,24 @@`). Those are the only two hunks in
`git diff 964b205 -- scripts/check-boundaries.sh`, so the three lines moved
down by 87 with their text unchanged. The pins are stale; there is no
defect in the script. On this tree the freshness assertion will report
three stale lines, which is what it is for, and what C-7 planned.

Two comments in the same suite name script lines that were already wrong
before this story: `:1130` says "check-boundaries.sh:323, the gate-marker
matcher" and `:1177` says "check-boundaries.sh:382, the required-gate PASS
matcher". At the RED commit those matchers sat at 396 and 473; they sit now
at 483 and 560.

**How it was found.** Planned in Contract C-7, reported by the GREEN
feature-developer, and reproduced here without its commands.

**What it asserts now.** The same three needles at 486, 525 and 717, and
nothing else in the list changes. The two comments name 483 and 560 (and
the body of the `:1177` comment, which calls the first matcher "the 323
matcher", follows the same number).

**Not in C-7, for the orchestrator to decide.** Two further comments in
that suite carry numbers that are also stale: `:1205`,
"check-boundaries.sh:234, the scaffold-inventory matcher" (that matcher is
at 326 now, and 234 was already a different line at the RED commit), and
`:1235`, "check-boundaries.sh:144, the frontmatter matcher" (144 was block
1's header at the RED commit, and block 1's `head -1` reader is one of the
things this story's awk replaced). C-7 says the test-developer changes the
three numbers and the two named comments only, so these are reported and
left alone here.

**What earns it.** Filled by the test-developer (`opus`, resolved
claude-opus-5-5). The edit to `.claude/tests/sigpipe.test.sh` changes the
three `DISCARDED` numbers (399/438/630 to 486/525/717) and four comment
lines, no code line, needle, assertion or count: `:1130` 323 to 483,
`:1177` 382 to 560 and its body's "the 323 matcher" to "the 483 matcher",
and, by the C-7 amendment recorded in place, the two comments the
adjudication reported: `:1205` 234 to 326 (the scaffold-inventory `awk`
is at `scripts/check-boundaries.sh:326`, verified) and `:1235`, which named
line 144 and now says the shape came from block 1's old reader, replaced in
this story. The comment edit keeps one line, so no line of the suite moves.

1. The stale failure, before the edit (unmodified suite, tree as GREEN left it):

```
command:  bash .claude/tests/sigpipe.test.sh
tree:     331c411a221a8569b269701dee049919d736c93d
exit:     1
duration: 368s
last:     sigpipe: 90 passed, 1 failed
log:      .claude/state/attest-logs/20261130T154416Z.1046.log

  C-5: the twelve status-discarded lines in this tree are excluded by the rule, not by markers
    FAIL C-5 freshness: all twelve status-discarded lines are still where this suite says they are
         expected: 12 lines, none stale
         actual:   12 lines,
           scripts/check-boundaries.sh:399 no longer holds [res=$(printf] - it holds: #   planned <sha>   the last committed PLANNED state on the branch
           scripts/check-boundaries.sh:438 no longer holds [rec=$(printf] - it holds:   done
           scripts/check-boundaries.sh:630 no longer holds [ph_at="$(git show] - it holds:   if printf '%s\n' "$dv" | has_pasted_output; then
```

2. The passing run, after the edit (91 meets the `sigpipe 91` floor in
`.claude/tests/floors.test.sh:175`):

```
command:  bash .claude/tests/sigpipe.test.sh
tree:     d0c9f08b131ce615aa95690366691699f4113cc6
exit:     0
duration: 497s
last:     sigpipe: 91 passed, 0 failed
log:      .claude/state/attest-logs/20261130T155102Z.1873.log
```

3. The probe: line 486's needle broken by one space, the suite run, the file
restored. Only the C-5 freshness assertion goes red, naming :486:

```
$ bash scripts/mutate.sh scripts/check-boundaries.sh '486s/res=\$(printf/res=$( printf/' -- bash .claude/tests/sigpipe.test.sh
=== mutate: scripts/check-boundaries.sh (1 line(s) changed by 486s/res=\$(printf/res=$( printf/) ===
  486 -       res=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
  486 +       res=$( printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
=== mutate: running bash .claude/tests/sigpipe.test.sh ===
    FAIL C-5 freshness: all twelve status-discarded lines are still where this suite says they are
         expected: 12 lines, none stale
         actual:   12 lines,
           scripts/check-boundaries.sh:486 no longer holds [res=$(printf] - it holds:       res=$( printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
sigpipe: 90 passed, 1 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-130/.claude/state/mutations/scripts_check-boundaries.sh.20261130T155941Z.10205.bak) ===
  486:       res=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

`bash scripts/gates.sh --fast` on the edited tree: exit 0, "All required
gates passed (0 ran, 5 unconfigured, 0 known)", log
`.claude/state/attest-logs/20261130T160745Z.688.log` (this repository is not
bootstrapped, so the fast gates have nothing configured to run; the suite
above is the evidence).

**GREEN no-op** (verified by the orchestrator, 2026-11-30). After the R-1 RED commit `1e3e459`, no source, hook or harness-config file differs from the GREEN commit `8c09744`; the only changes are the test file and this story. `sigpipe.test.sh` passes on that tree (attest record ok, exit 0):

```
$ git diff --quiet 8c09744 HEAD -- scripts/ .claude/hooks .claude/harness && echo identical
identical
$ git diff --stat 8c09744 HEAD
 .claude/tests/sigpipe.test.sh       |  16 ++--
 docs/backlog/stories/HARNESS-130.md | 161 +++++++++++++++++++++++++++++++++++-
$ bash scripts/attest.sh check -- bash .claude/tests/sigpipe.test.sh
status:   ok
exit:     0
last:     sigpipe: 91 passed, 0 failed
```

The reproduction, run in this worktree at `8c09744` with
`scripts/check-boundaries.sh` and `.claude/tests/sigpipe.test.sh` both
unmodified. `xN` is the number of times the needle occurs on that line:

```
== old numbers, current tree
scripts/check-boundaries.sh:399 holds [res=$(printf] x0 | #   planned <sha>   the last committed PLANNED state on the branch
scripts/check-boundaries.sh:438 holds [rec=$(printf] x0 |   done
scripts/check-boundaries.sh:630 holds [ph_at="$(git show] x0 |   if printf '%s\n' "$dv" | has_pasted_output; then
== claimed new numbers, current tree
scripts/check-boundaries.sh:486 holds [res=$(printf] x1 |       res=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
scripts/check-boundaries.sh:525 holds [rec=$(printf] x1 |       rec=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*tree:[[:space:]]*([0-9a-f]+).*/\1/p' | head -1)
scripts/check-boundaries.sh:717 holds [ph_at="$(git show] x1 |   ph_at="$(git show "$c:$sfile" 2>/dev/null | sed -nE 's/^phase:[[:space:]]*//p' | head -1 | tr -d '[:space:]')"
== every line holding each needle, current tree (grep -nF)
486:      res=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
525:      rec=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*tree:[[:space:]]*([0-9a-f]+).*/\1/p' | head -1)
717:  ph_at="$(git show "$c:$sfile" 2>/dev/null | sed -nE 's/^phase:[[:space:]]*//p' | head -1 | tr -d '[:space:]')"
== the same three at the RED commit 964b205
399:      res=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*result:[[:space:]]*//p' | head -1)
438:      rec=$(printf '%s\n' "$gr" | sed -nE 's/^[[:space:]]*tree:[[:space:]]*([0-9a-f]+).*/\1/p' | head -1)
630:  ph_at="$(git show "$c:$sfile" 2>/dev/null | sed -nE 's/^phase:[[:space:]]*//p' | head -1 | tr -d '[:space:]')"
== git diff 964b205 -- scripts/check-boundaries.sh, hunk headers and numstat
@@ -141,22 +141,97 @@ has_pasted_output() {
@@ -202,12 +277,24 @@ br="${GITHUB_HEAD_REF:-$(git rev-parse --abbrev-ref HEAD 2>/dev/null)}"
105	18	scripts/check-boundaries.sh
== whole-line comparison, RED commit against worktree
964b205:399 == worktree:486 identical
964b205:438 == worktree:525 identical
964b205:630 == worktree:717 identical
== the two matchers the comments name
964b205:396:     if ! awk 'BEGIN{n=ARGV[1];ARGV[1]=""} index($0,n){h=1} END{exit !h}' "$GATE_MARKER" <<< "$gr"; then
964b205:473:       elif awk 'BEGIN{r=ARGV[1];ARGV[1]=""} $0~r{h=1} END{exit !h}' "^[[:space:]]*PASS[[:space:]]+$g( |\(|$)" <<< "$gr"; then
worktree:483:     if ! awk 'BEGIN{n=ARGV[1];ARGV[1]=""} index($0,n){h=1} END{exit !h}' "$GATE_MARKER" <<< "$gr"; then
worktree:560:       elif awk 'BEGIN{r=ARGV[1];ARGV[1]=""} $0~r{h=1} END{exit !h}' "^[[:space:]]*PASS[[:space:]]+$g( |\(|$)" <<< "$gr"; then
worktree:323:         missing=""
worktree:382:   *) problem "story $sid is in phase '$ph'; a PR should be opened from REVIEW or DONE" ;;
```

### R-2 (no test for block 1's fail-closed line)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-11-30, diff review round 1, finding 2

Which test: none existed. GREEN added a line beyond the contract to `scripts/check-boundaries.sh` (block 1): when the single awk exits non-zero, `problem "could not validate the story files: awk exited N"`. The diff review found that deleting it leaves `boundaries` at 749 passed, so a crashed awk could read as a clean tree with every suite green. The user chose to fix it (2026-11-30). The test-developer adds one case to the HARNESS-130 describe and earns it below.

What the test asserts now (`.claude/tests/boundaries.test.sh`, HARNESS-130 describe, right after C-2's unreadable-story-file case, before AC-6): three well-formed stories T-1..T-3, and a directory first on `PATH` (under the fixture's `.claude/state/awk3`, removed with `$H130F` by the existing exit trap) holding an `awk` wrapper that runs the real awk (`command -v awk`, resolved before `PATH` changes) and then exits 3. A block-1 run spawns exactly one awk (AC-1), so no other awk meets the wrapper; `PATH` is restored right after the run. Two assertions through `h130_whole`: the whole output is exactly `FAIL  could not validate the story files: awk exited 3`, `ok    harness state not tracked`, the skip note - so the fail-closed line is anchored as a whole line and `ok    story files validated` cannot appear - and the exit status is 1. `boundaries` floor 749 -> 751 in `.claude/tests/floors.conf` (with a note) and its mirror in `.claude/tests/floors.test.sh`; `selftest.test.sh` carries no copy. A wrapper directory whose path held a `:` would split `PATH` and the wrapper would not be found; that fails red (the run prints `story files validated`), never green.

What earns it: one `mutate.sh` run deleting the fail-closed line (233). Exactly the two new assertions go red, nothing else, and the restore is verified:

```
$ bash scripts/mutate.sh scripts/check-boundaries.sh '/could not validate the story files: awk exited/d' -- bash .claude/tests/boundaries.test.sh
=== mutate: scripts/check-boundaries.sh (1 line(s) changed by /could not validate the story files: awk exited/d) ===
  233 -   [ "$srec_rc" -eq 0 ] || problem "could not validate the story files: awk exited $srec_rc"
=== mutate: running bash .claude/tests/boundaries.test.sh ===
    FAIL HARNESS-130 R-2: when block 1's awk exits 3 after reading every story, the run says it could not validate the story files, never that they validated: the whole output, line for line
         expected: FAIL  could not validate the story files: awk exited 3
         ok    harness state not tracked
           base ref 'no-such-base' not available; skipped diff checks
         actual:   ok    story files validated
         ok    harness state not tracked
           base ref 'no-such-base' not available; skipped diff checks
    FAIL HARNESS-130 R-2: when block 1's awk exits 3 after reading every story, the run says it could not validate the story files, never that they validated: the exit status
         expected: 1
         actual:   0
boundaries: 749 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-130/.claude/state/mutations/scripts_check-boundaries.sh.20261130T182716Z.1537.bak) ===
  233:   [ "$srec_rc" -eq 0 ] || problem "could not validate the story files: awk exited $srec_rc"
$ bash scripts/mutate.sh --check
mutate: no stranded mutation; nothing of a previous run is in the tree.
```

The passing run on the unmutated tree (Windows host, local):

```
$ bash scripts/attest.sh check -- bash .claude/tests/boundaries.test.sh
command:  bash .claude/tests/boundaries.test.sh
tree:     5dcfe579b7831ebe595a9ade2bb42bb40c91bdb5
status:   ok
exit:     0
duration: 1713s
last:     boundaries: 751 passed, 0 failed
log:      .claude/state/attest-logs/20261130T175826Z.68200.log
$ bash scripts/attest.sh check -- bash .claude/tests/floors.test.sh
status:   ok
exit:     0
last:     floors: 9 passed, 0 failed
log:      .claude/state/attest-logs/20261130T175704Z.66155.log
$ bash scripts/attest.sh check -- bash scripts/gates.sh --fast
status:   ok
exit:     0
last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
log:      .claude/state/attest-logs/20261130T184809Z.1482.log
```

**GREEN no-op** (verified by the orchestrator, 2026-11-30). After the R-2 RED commit `29532be`, no source, hook or harness-config file differs from the GATES commit `19726b6`; the only changes are the boundaries test, the floors and this story. The suite passes on that tree:

```
$ git diff --quiet 19726b6 29532be -- scripts/ .claude/hooks .claude/harness && echo identical
identical
$ bash scripts/attest.sh check -- bash .claude/tests/boundaries.test.sh
status:   ok
exit:     0
last:     boundaries: 751 passed, 0 failed
```

## Diff review

### Round 1 (2026-11-30)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file and ran no suite. One of its scratch commands (an `rm -f $D/*.md` inside its own scratch repo) was refused by the permission check; it stopped running commands there rather than reissue it, so the claimant lookup was compared with the old code by reading only. Its scratch fixture is in the session scratchpad, not the tree.

What it checked: the whole diff; `frontmatter_value` (`lib.sh:1555`), `phases.conf`, the exit trap, block 2 and the code after the claimant lookup. In a scratch copy it ran the base script (`9b7ad85`) and the new one side by side over 27 awkward story files (CRLF, trailing spaces on `id` and `phase`, a tab in the id, phases `[`, `RED GREEN`, empty, `-`, `0`, `red`, `IDLE#x`, non-ASCII, a phase equal to a comment line's text in `phases.conf`, a file of only `---` with and without a newline, a 0-byte file, a blank first line, a UTF-8 BOM, `--- junk` delimiters, a second `---` block, duplicate keys, no trailing newline, names with a space, `=`, a leading `-`, numeric names `10.md`/`1e1.md`, a directory `W-1.md`) with `no-such-base`: stdout byte-identical (38 lines), both exit 1; the only stderr difference is gawk's "is a directory: skipped" warning, which the new script no longer triggers. Identical again with both awks forced to `gawk --posix` and `gawk --traditional`. The scratch directory `.claude/state/check-boundaries` was empty after each run. By reading: POSIX-only awk; `[[:space:]]` already used in awk on the same CI; the ARGV walk correct with repeated `/dev/null` and with an empty or missing `phases.conf`; every comparison forced to string; the G record carries tabs, backslashes and trailing spaces unchanged through `IFS= read -r`; a failed redirect gives the fail-closed line; `set -- $claimants` splits and globs as the old line did.

**Should fix:**

1. **On bash older than 4.4 the script dies when there are no story files** (`scripts/check-boundaries.sh:287`)
   - **What this is:** the loop that builds the list of readable story files for the claimant lookup, `for f in "${story_args[@]}"; do ...`.
   - **Problem:** the script runs under `set -u`, and before bash 4.4 expanding an empty array with `[@]` under `set -u` is an "unbound variable" error. Case: no `docs/backlog/stories/*.md` yet, a branch with no story id (or a `story/X-1-...` branch whose file is missing), base ref present, bash 3.2 to 4.3. The base script printed `no story claims branch '...'` and exited 0; this one stops with `story_args[@]: unbound variable`. Block 1's uses at `:221` and `:296` are behind a count guard; this line is not. The repository treats bash 3.2 as supported (`lib.sh:793`, `gates.sh:166`) and uses the guard idiom elsewhere (`attest.sh:182`, `plan.sh:694`, `tidy.sh:238`). Not reproduced: this host has bash 5.3 only.
   - **Fix:** in `scripts/check-boundaries.sh`, write the loop list as `${story_args[@]+"${story_args[@]}"}`. One line, so no pinned line number in `sigpipe.test.sh` moves.
   - **If we skip it:** a new consumer on macOS's stock bash gets a shell error from the boundaries check before its first story exists, where it used to get a note.
   - **Route:** GATES

2. **Nothing fails if the "awk died" refusal is removed** (`scripts/check-boundaries.sh:232-233`)
   - **What this is:** the line that reports `could not validate the story files: awk exited N` when block 1's awk exits non-zero.
   - **Problem:** no assertion reaches it; delete line 233 and `boundaries` is still 749 passed. One awk now stands where 11 programs per file stood, so one fatal error leaves the scratch file short, and without this line the run prints `ok    story files validated` over files nobody read.
   - **Fix:** in `.claude/tests/boundaries.test.sh`, one case in the HARNESS-130 describe: a block-1 run with a directory first on `PATH` holding an `awk` wrapper that runs the real awk and then exits 3; assert the output holds `FAIL  could not validate the story files: awk exited 3`, holds no `story files validated` line, and exits 1. Raise the `boundaries` floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh`. Earn it with one `mutate.sh` run that deletes line 233.
   - **If we skip it:** a later edit can drop or invert the status check with every suite green, while a crashed awk reads as a clean tree.
   - **Route:** RED

Not checked: mawk itself (gawk `--posix`/`--traditional` stood in for block 1); the claimant lookup's old-vs-new run (refused, see above; parity holds on reading); a literal backslash in an `id` value (by reading, `read -r` keeps it); the `sigpipe.test.sh` pins 486/525/717 were not re-read (R-1 verified them at `8c09744`; the script is unchanged since).

Route labels checked by the orchestrator with `classify.sh`: `scripts/check-boundaries.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` all classify `harness`, which the lock permits in both phases, so both labels can be followed.

Verdict: Ship.

### Round 2 (2026-11-30)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved `claude-fable-5-2`; no override reported. It changed no file and ran no suite. It reviewed round 1's two fixes: `5f7efab` (finding 1, the empty-array guard at `scripts/check-boundaries.sh:287`) and `29532be` (finding 2, R-2: the awk-exits-3 case in `boundaries.test.sh`, floors 749 -> 751).

- **The guard.** Under `set -u` on bash 5.3.15 in scratch, an empty array gives zero iterations and no error; elements `x y`, `*`, `/dev/null` and an empty string come through as four intact words, with no splitting or globbing. Same form as `attest.sh`, `plan.sh`, `tidy.sh`. The other array uses are a length or sit behind count guards. One line for one line: the pinned lines 486, 525, 717 still hold their needles.
- **The test.** The real awk is resolved before `PATH` changes and quoted in the wrapper; `PATH` is restored on the next line. A block-1 run with `no-such-base` reaches exactly one awk; the wrapper runs it to completion, so the only FAIL line can come from line 233, which R-2's mutation shows. The wrapper lives under the fixture's `.claude/state/awk3`, is never committed, and goes with `$H130F`. On CI's Ubuntu runner it is plain bash passing `"$@"` to mawk, with no implementation dependence. Floors are 751 in both files; the two new assertions are unconditional.

Not checked: the guard on a real bash 3.2 to 4.3, the wrapper on a real mawk host (judged by reading and the scratch run).

No findings.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-11-30T18:50:59Z
    commit: 179d2d2 (working tree had uncommitted changes)
    tree:   652256ff0b087480e8143f03322064749e544264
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


**Measured at PLANNED** (2026-11-25, main `d495ae7`, Windows host, a
`make_project_fixture` tree in scratch, `trace_script`).

- `check-boundaries.sh no-such-base`: 3 stories, 38 (`grep` 21, `awk` 9,
  `basename` 3, `git` 2, `rm`, `dirname`, `mkdir`); 6 stories, 71 (`grep`
  42, `awk` 18, `basename` 6, the same five fixed).
- `check-boundaries.sh main` on an unclaimed branch `bug/none`: 3 stories,
  51; 6 stories, 87.
- Today's output was run, not only read, for: an empty story file (one
  `missing YAML frontmatter` line); a file with no keys and no heading
  beside one with `phase: BOGUS` (the nine lines of AC-4, in that order);
  `phase: RED   # a comment` with `title:` only in the body (accepted, no
  line); `phase: R.D` (accepted); `phase: RE` with `id:` only in the body
  (`frontmatter id ''` mismatch, then `unknown phase 'RE'`).
- There is no prototype for this story. The audit measured the cost and did
  not write the awk.

**Planning.** Planned by a `lead-po` dispatch on `fable`, resolved
`claude-fable-5-2`, 2026-11-25; no override.


- **RED verified by the orchestrator (2026-11-30).** `attest.sh check` answered ok on tree `8769454d`: `selftest.sh boundaries` exit 1 with exactly the five cost assertions failing (AC-1 equality 38/71, at most 6, no `basename` 3/6, no `grep` 21/42; AC-6 equality 51/87), 744 passed; `gates.sh --fast` exit 0 (nothing configured). Not re-run. `scripts/`, `.claude/hooks`, `_lib.sh`, `phases.conf` and `sigpipe.test.sh` identical to the branch base. The `boundaries` suite took 1584 s on this host.
- **GREEN verified by the orchestrator (2026-11-30).** `attest.sh check` answered ok on tree `331c411a` for all four runs, none re-run: `bash .claude/tests/boundaries.test.sh` exit 0, `boundaries: 749 passed, 0 failed` (1187 s); `check-sigpipe.sh` exit 0, 0 findings; `check-grep-count.sh` exit 0, 0 findings; `gates.sh --fast` exit 0. Only `scripts/check-boundaries.sh` changed (+106/-19). Controls measured by the developer against the shipped script: AC-1 6/6 programs at 3/6 stories (`rm`, `dirname`, `git` 2, `awk`, `mkdir`), `basename` 0/0, `grep` 0/0; AC-6 17/17. Old-vs-new output compared over about 20 awkward story files: identical, stderr included, except gawk's "is a directory: skipped" warning, which the new script no longer prints; identical again under `gawk --posix`. mawk is not on this host, so CI's awk is not exercised locally. One addition beyond the contract: a non-zero exit of block 1's awk reports `could not validate the story files: awk exited N` (fails closed).
- **For the C-7 re-pin (RED return).** Block 1 grew by 87 lines. `sigpipe.test.sh`'s `DISCARDED` pins move 399 → **486** (`res=$(printf ... result: ... | head -1)`), 438 → **525** (`rec=$(printf ... tree: ... | head -1)`), 630 → **717** (`ph_at="$(git show "$c:$sfile" ... | tr -d ...)"`). Its comment references were already stale before this story: `:1127` says `check-boundaries.sh:323` for the gate-marker matcher, now line **483**; `:1174` says `:382` for the required-gate PASS matcher, now line **560**.
- **Self-test before REVIEW (2026-11-30).** `selftest-needed.sh --suites` selected 14 of 37 suites. A `feature-developer` on the GATES row (planned `opus`, resolved `claude-opus-5-5`, no override) ran `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` through attest on tree `095c680e`: exit 0, `14 harness suite(s) passed.`, 1666 s, floors met (3157 assertions executed, 3157 declared); `attest.sh check` answered ok, not re-run. An earlier run of the same command, started alongside diff review round 1, was voided by the round 1 fixes and stopped by the user. CI runs every suite on the PR.
- **Merged 2026-11-30** as PR #220 (merge commit f4cf77c). CI on the PR: boundaries passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46494105744), gates passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46494105655).
