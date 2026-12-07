---
id: HARNESS-144
title: Markdown under a test path classifies as docs: move the **/*.md catch-all to the last rule
slug: markdown-under-a-test-path-classifies-as
epic: 
type: fix
status: in-review
phase: REVIEW
branch: story/HARNESS-144-markdown-catch-all-last
depends_on: []      # none
touches: [.claude/harness/paths.conf, scripts/refresh-harness.sh, .claude/harness/VERSION, .claude/tests/classify.test.sh, .claude/tests/refresh.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the classify and refresh suites, and CI runs the full self-test on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

**The defect.** `.claude/harness/paths.conf` is first-match-wins, and its
markdown catch-all, `docs | **/*.md`, is line 124 (at `c159425`, release
161), in the docs block. Every rule that makes a path a test is below it:
`test | **/tests/**` on line 127, then `**/test/**`, `**/__tests__/**`,
`**/spec/**`, their bare twins and the name-shaped rules. So no markdown file
under a test directory can classify as `test`, while every other file beside
it does. Measured on this tree, 2026-12-07, Windows host:

    $ bash scripts/classify.sh tests/fixtures/a.md tests/unit/b.md src/__tests__/c.md lib/spec/d.md packages/core/test/e.md tests/fixtures/x.json
    docs	tests/fixtures/a.md
    docs	tests/unit/b.md
    docs	src/__tests__/c.md
    docs	lib/spec/d.md
    docs	packages/core/test/e.md
    test	tests/fixtures/x.json

**Three consequences.**

1. *The phase lock.* `phases.conf` makes `docs` writable in every phase and
   `test` writable in RED and SCAFFOLD only. A markdown fixture a frozen test
   reads can be edited in GREEN, GATES and REVIEW. Measured through the real
   hook in a fixture holding the real `paths.conf`: in GREEN, the Write tool
   and `echo x > tests/fixtures/a.md` are both allowed.
2. *The gate stamp.* `gated_stdin` in `.claude/hooks/lib.sh` keeps `source`,
   `test`, `config` and non-markdown `harness`, and drops `docs`. So a
   markdown fixture is not in the tree hash `gates.sh` records, and one can
   change after the gate run with the record still matching.
3. *A consuming project cannot fix it in its own rules.*
   `scripts/refresh-harness.sh` (lines 504 to 506) tells a consumer to take
   upstream's `paths.conf` as the base and append its own rules. Appended
   rules sit below line 124, so a project rule such as `test | e2e/**` never
   decides a `.md` path.

**Provenance: a port of a downstream fix.** fantasy-world-builder found this
in its own tree (six tracked markdown fixtures under `tests/fixtures/`, two of
them the text a frozen assertion compares against), fixed its copy as
WORLD-098 (its PR 163, fix commit `c1847d9`) and wrote the field report
`docs/wiki/harness-feedback-world-098.md` in that repository (at `b2fb67e`),
against release 151. The report offers two shapes. **The decision is settled,
by the user: port the shape WORLD-098 used.** `docs | **/*.md` leaves the docs
block and becomes the last rule of the file, so every rule above it wins,
upstream's and a project's. This story does not reopen that choice.

The report's evidence is not taken on trust. Re-measured for this story on a
scratch clone of this tree with the one line moved (2026-12-07, Windows
host); the numbers are in Contract C-7.

**Why upstream's suites did not see it.** `.claude/tests/classify.test.sh`
runs against a copy of the real `paths.conf`, so the rules are genuine, but
the paths it asks about are invented, and none is markdown under a test
path. With the fix in place and the defect then put back, the suite as it is
today does not notice (scratch clone, 2026-12-07):

    $ bash scripts/mutate.sh .claude/harness/paths.conf 's#^test | \*\*/tests/\*\*$#docs | **/*.md\n&#' -- bash scripts/selftest.sh classify
      127 + docs | **/*.md
    classify: 55 passed, 0 failed

And this repository's own tree has no subject either: of 442 tracked files at
`c159425`, the only `.md` outside `docs/**` and the harness paths is
`README.md`. The tree this rule judges is the consumers'. Deferred
verifications says how the story honours "a rule is probed against the tree
it judges" given that.

**An accepted consequence: the move widens by name.** With the catch-all
last, a markdown file whose NAME matches an earlier rule takes that rule's
category. The classifier lower-cases path and rule, so this reaches further
than it reads. Measured on the scratch clone:

| Path | Today | After | Rule that now wins |
|---|---|---|---|
| `src/latest.md` (also `contest.md`, `attest.md`) | docs | test | `**/*Test.*` |
| `tests.md` | docs | test | `**/*Tests.*` |
| `TEST_PLAN.md` | docs | test | `**/test_*.*` |
| `x.test.md` | docs | test | `**/*.test.*` |
| `Dockerfile.md`, `vite.config.md` (root only) | docs | config | `Dockerfile*`, `vite.config.*` |

This is accepted with the shape, not a goal. No criterion below pins any row
of that table as wanted behaviour, and no test may. The cause is the
case-insensitive `*Test.*` match, which is older than this story and is in
Out of scope as a follow-up.

**The gate that judges this.** Every gate in `project.conf` is unconfigured
here. The artifact is judged by `bash scripts/selftest.sh classify` and
`bash scripts/selftest.sh refresh`, and a change to `paths.conf` makes
`selftest-needed.sh --suites` answer `all`, so the full self-test runs
locally before REVIEW and in CI on the PR. `required_gates` is empty for
that reason.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

In every criterion, "classifies as X" means `bash scripts/classify.sh <path>`
prints `X<TAB><path>`, run in a tree whose `paths.conf` is a copy of the one
this repository ships. The classifier judges strings; none of the paths has
to exist. A **rule line** of `paths.conf` is a line that is not blank and
whose first non-space character is not `#`.

- **AC-1** — Given the shipped `paths.conf`, when each of
  `tests/fixtures/a.md`, `tests/unit/b.md`, `src/__tests__/c.md`,
  `lib/spec/d.md` and `packages/core/test/e.md` is classified, then each
  classifies as `test`.
  *Control:* with `docs | **/*.md` back above the test rules (the defect,
  DV-1) all five classify as `docs` and all five assertions must go red.
- **AC-2** — (a) The shipped `paths.conf` has exactly one rule line that is
  exactly `docs | **/*.md`, and it is the file's last rule line. (b) Given a
  copy of the shipped `paths.conf` with the project rule `test | e2e/**`
  inserted directly above its last rule line, `e2e/c.md` classifies as
  `test`.
  *Control:* in the same copy `e2e/c.json` classifies as `test` whether the
  fix is there or not, which shows the inserted rule is live and that only
  the markdown answer depended on the order. Today (b) gives `docs` for
  `e2e/c.md`, and (a) finds `config | justfile` as the last rule line.
- **AC-3** — Markdown that is not under a test path still classifies as
  `docs`: `docs/notes.md`, `docs/tests/e.md` (`docs/**` is above every test
  rule and still wins), `README.md`, and `NOTES.md` at the repository root.
  *Control:* `src/d.md`, markdown under a source path that matches no rule but
  the catch-all, classifies as `docs` and does not fall through to `source`.
- **AC-4** — Markdown under a vendor or harness path keeps its category:
  `node_modules/pkg/test/readme.md` classifies as `vendor` (it is also under
  a test rule; vendor is first), `.claude/tests/fixtures/y.md` and
  `scripts/README.md` classify as `harness`.
- **AC-5** — Given a story in GREEN, when the Write tool targets
  `tests/fixtures/a.md`, then the phase lock refuses it and the refusal names
  that path with `category: test`; and a shell redirect into the same path
  (`echo x > tests/fixtures/a.md`) is refused on that path. Given the story
  in RED, both writes are permitted.
  *Control:* in GREEN, the Write tool and a redirect into `docs/notes.md` are
  both still permitted.
- **AC-6** — Given the paths `tests/fixtures/a.md` and `docs/notes.md`, when
  they are classified and passed through the gate-stamp filter (`gated_stdin`
  in `.claude/hooks/lib.sh`), then `tests/fixtures/a.md` is kept, as `test`,
  and `docs/notes.md` is dropped.
- **AC-7** — When `scripts/refresh-harness.sh` reports the files it leaves to
  be merged by hand, its instruction for `.claude/harness/paths.conf` says to
  put the project's rules directly above upstream's last rule, names that
  rule as `docs | **/*.md`, and no line of the report says `append yours`.
  The exact lines are Contract C-5.

AC-3, AC-4, the control of AC-5 and the RED half of AC-5 describe behaviour
that is already right and must survive the fix. Their assertions pass on
arrival; DV-2 is where they are seen red.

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

**Writes:** `.claude/harness/paths.conf`, `scripts/refresh-harness.sh`, `.claude/harness/VERSION`, `.claude/tests/classify.test.sh`, `.claude/tests/refresh.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`

**C-1. Files, and who writes each.**

| File | Phase | What changes |
|---|---|---|
| `.claude/tests/classify.test.sh` | RED | one new describe, 22 assertions (C-3) |
| `.claude/tests/refresh.test.sh` | RED | one new assertion (C-5) |
| `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` | RED | two floors (C-6) |
| `.claude/harness/paths.conf` | GREEN | one rule line moved, comments (C-2) |
| `scripts/refresh-harness.sh` | GREEN | the `paths.conf` instruction (C-5) |
| `.claude/harness/VERSION` | GREEN | the release (C-8) |

Not written: `.claude/tests/_lib.sh` (the fixture corpus stays as it is; the
new block asks the classifier about strings and creates no file for them),
`.claude/tests/phase-guard.test.sh`, the golden corpus under
`.claude/tests/fixtures/classify/`, `scripts/classify.sh`,
`.claude/hooks/lib.sh`, `.claude/harness/phases.conf`. No export changes
signature, so there is no caller list.

**C-2. `paths.conf`. GREEN writes it.** Line numbers are at `c159425`.

- **The one rule change.** The rule line `docs | **/*.md` (line 124) is
  removed from the docs block and written once more, spelt exactly the same,
  as the last rule line of the file: after `config | justfile` (line 206)
  and before the closing comment `# Everything else falls through to:
  source` (line 208), which stays the file's last line. Directly above the
  moved line goes this header, as WORLD-098 has it:

      # --- Markdown catch-all: last, so every rule above wins over it ------------
      docs | **/*.md

  Comment lines between that header and the rule say, in GREEN's words: any
  markdown no rule above claimed is a document; a project's own rules go
  above this block, never below it; and a markdown file whose name matches a
  rule above takes that rule's category.
- **Where the line was**, a comment says the catch-all is not there, that it
  is the file's last rule, and why (there it matched first and shadowed
  every test rule below it). No line of the file other than the moved rule
  may be exactly `docs | **/*.md`.
- **No other rule line is added, removed, reordered or respelt.** The check
  a reviewer runs: the rule lines of the old and the new file, in order,
  differ by one deletion and one addition of the same text.

      diff <(git show main:.claude/harness/paths.conf | grep -vE '^[[:space:]]*(#|$)') <(grep -vE '^[[:space:]]*(#|$)' .claude/harness/paths.conf)

- **The header comment (lines 1 to 43) must tell the truth about the new
  order.** "A path is classified by the FIRST matching rule" stays true. It
  gains a short paragraph saying one rule is last on purpose, which and why,
  and lines 42 to 43 ("Edit the `test` and `config` sections during the
  bootstrap story") gain the rule for a project's own rules: above the
  markdown catch-all. No test reads these comments. They are a diff-review
  item, listed here so the reviewer looks.

**C-3. The `classify` block. RED writes it.** One new describe in
`.claude/tests/classify.test.sh`, placed directly before `summary
"classify"`, named `HARNESS-144: markdown under a test path is a test file`.
Every assertion's name starts `HARNESS-144 AC-<n>`.

*Amended in RED, 2026-12-07 (test-developer).* Three of AC-5's assertions go
through `assert_blocked` / `assert_allowed`, as this block asks, and those
helpers prefix their own name with `blocks: ` or `allows: `. So those three
names CONTAIN `HARNESS-144 AC-5` rather than start with it; every other name
starts with it. A grep for the tag finds all 22. Not worked around with a
private copy of the helpers' path matching, which would be a second
implementation of what the suite's helpers already judge. Also: assertion 1's
needle carries one trailing space, `... category: test ` (the hook's blank
line after `category:` reads as spaces), so a hypothetical `category: tests`
could not satisfy it.

- **The fixture.** Its own tree from `make_project_fixture`, holding the real
  `paths.conf` with no rule added, and added to the suite's `trap` list the
  way `H031_FIXES` is. Never the shared `FIX`: an earlier block appends
  `weird | src/weird/**` to it. One fixture is enough if AC-2(b)'s insertion
  is the block's last step; a second tree for AC-2(b) is also fine.
- **One classifier call for the 13 paths of AC-1, AC-3 and AC-4**, and one
  whole-line `assert_eq` per path (`<category><TAB><path>`), each line picked
  out of the output by its path field being exactly that path. A process
  spawn costs most of a second on the Windows host; WORLD-098's
  `project-classify.test.sh` (fantasy-world-builder, `b2fb67e`) has the
  shape, `line_for` and `assert_class`, and RED may take it.

| AC | Assertions | Expected | On today's `paths.conf` |
|---|---|---|---|
| AC-1 | 5, one per path | `test` | `docs`: red |
| AC-2(a) | 1 | `1/docs \| **/*.md` | `1/config \| justfile`: red |
| AC-2(b) | 1 | `test/test` | `docs/test`: red |
| AC-3 | 5: `docs/notes.md`, `docs/tests/e.md`, `README.md`, `NOTES.md`, `src/d.md` | `docs` | passes |
| AC-4 | 3 | `vendor`, `harness`, `harness` | passes |
| AC-5 | 6 | below | 2 red, 4 pass |
| AC-6 | 1 | `test<TAB>tests/fixtures/a.md` | empty output: red |

22 assertions: 10 red and 12 passing on today's file.

- **AC-2(a)** reads `$REPO_ROOT/.claude/harness/paths.conf`, the real file.
  One value of two parts joined with `/`: the number of whole lines that are
  exactly `docs | **/*.md` (`grep -cxF`), and the text of the last rule line
  (rule line as the criteria define it). Both parts are needed: the count
  alone is 1 today, and the last line alone would pass with a second copy
  left in the docs block.
- **AC-2(b)** inserts the one line `test | e2e/**` directly before the last
  rule line of the fixture's `paths.conf`. Not appended, and not placed by
  searching for `docs | **/*.md`: on today's file a search would insert it
  above line 124 and the assertion would pass over the defect. One value,
  the category of `e2e/c.md` and of `e2e/c.json` joined with `/`. The second
  part is the control that the inserted rule is live.
- **AC-5** drives the real hook with the helpers of `.claude/tests/_lib.sh`,
  `set_phase`, `guard`, `assert_blocked` and `assert_allowed`, on the
  fixture above. Six assertions:
  1. GREEN, `guard <fix> Write file_path tests/fixtures/a.md`: the reason
     contains `path:     tests/fixtures/a.md   category: test` (five spaces
     after `path:`, three before `category:`, as the hook prints it; an
     empty reason is a failure, not a skip).
  2. GREEN, `assert_blocked <fix> 'echo x > tests/fixtures/a.md' tests/fixtures/a.md`.
  3. GREEN, the Write tool on `docs/notes.md`: empty reason (control).
  4. GREEN, `assert_allowed <fix> 'echo x > docs/notes.md'` (control).
  5. RED, the Write tool on `tests/fixtures/a.md`: empty reason.
  6. RED, `assert_allowed <fix> 'echo x > tests/fixtures/a.md'`.
  Today 1 and 2 are red (the write is allowed) and 3 to 6 pass.
- **AC-6** sources the fixture's `.claude/hooks/lib.sh` with
  `CLAUDE_PROJECT_DIR` set to the fixture, as the HARNESS-031 AC-5 assertion
  in the same file does, and compares the whole output of
  `printf '%s\n' tests/fixtures/a.md docs/notes.md | classify_stdin | gated_stdin`.
- **No assertion on a name-widened path.** `src/latest.md`, `TEST_PLAN.md`,
  `x.test.md`, `Dockerfile.md` and the like are not asserted in either
  direction (Context, "An accepted consequence").
- **`LICENSE` is not in AC-3.** It is not markdown, and no placement of a
  `*.md` rule can change its answer, so an assertion on it could not fail.
- **Expected in RED:** `classify: 67 passed, 10 failed`, 77 executed.

**C-4. How the 12 that pass on arrival are earned.** Not in RED's run, where
they are green by construction. DV-2 applies one wrong fix through
`scripts/mutate.sh` and all 12 must go red. The 10 that are red in RED need
no earning there; DV-1 puts the defect back after GREEN and they must go red
again.

**C-5. The refresh instruction (AC-7).**

*GREEN writes the text.* `scripts/refresh-harness.sh` lines 504 to 506 today:

    say "    .claude/harness/paths.conf   upstream's rules PLUS your project's globs."
    say "                                 Take upstream as the base and append yours,"
    say "                                 so upstream wins on any overlap."

become (the first line unchanged, the others with the same 33-space indent):

    say "    .claude/harness/paths.conf   upstream's rules PLUS your project's globs."
    say "                                 Take upstream as the base and put yours"
    say "                                 directly ABOVE its last rule, docs | **/*.md"
    say "                                 (the markdown catch-all). Upstream's other"
    say "                                 rules then win on any overlap, and yours win"
    say "                                 over the catch-all: a rule below it never"
    say "                                 decides a .md path."

The edit is below line 148, so the lines `.claude/tests/sigpipe.test.sh`
pins in this script (134 to 148) do not move. Nothing else in the script
changes.

*RED writes the assertion.* Exactly ONE `assert_eq` in
`.claude/tests/refresh.test.sh`, in the describe `what it replaces, and what
it refuses to touch`, directly after `assert_contains "CLAUDE.md too"` (line
202), reading the `$out` of that describe's real refresh (line 152). One
value of three counts joined with `/`, expected `1/1/0`:

1. whole lines of `$out` that are exactly the second new line above, as
   printed, leading spaces included (`grep -cxF`);
2. whole lines that are exactly the third new line, the one naming
   `docs | **/*.md`;
3. lines containing `append yours` (`grep -cF`).

Today's script gives `0/0/1`, so it is red in RED for the reason the
criterion names and nothing has to earn it. The third count is an absence,
which any text satisfies; it rides with two anchored counts only the new
text satisfies. The name starts `HARNESS-144 AC-7:`. If RED amends the
wording, the two anchored lines must still say "above the last rule" and
name `docs | **/*.md`.

**C-6. The floors. RED writes them**, in the RED commit, in both files:

| Suite | Today | After | `floors.conf` | `floors.test.sh` |
|---|---|---|---|---|
| `classify` | 55 | 77 | line 45 | line 147, `classify 55` |
| `refresh` | 225 | 226 | line 64 | line 166, `refresh 225` |

`classify: 55 passed, 0 failed` was measured for this story, 2026-12-07,
Windows host, and so was `refresh: 225 passed, 0 failed`. Expected in RED:
`classify: 67 passed, 10 failed` and `refresh: 225 passed, 1 failed`. RED adds a dated comment at the end of `floors.conf`
with the counts it measured, as HARNESS-142 left its own. `selftest.sh`
counts passes against the floor, so both suites sit below their floors until
GREEN lands; that is the RED, not a regression. No other floor moves.

**C-7. Baselines, measured for this story (2026-12-07, Windows host, a
scratch clone of `c159425` with the one line moved as C-2 says).** Settled:
read them out, do not re-derive.

- The census, `git ls-files | bash scripts/classify.sh | cut -f1 | sort |
  uniq -c`, 442 tracked files: docs 168, harness 273, source 1, before and
  after. `diff` of the two full listings is empty. The fix changes no
  tracked file's category in this repository.
- The existing suites with the fix in place: `classify: 55 passed, 0
  failed`, `lib: 332 passed, 0 failed`, `spawns: 158 passed, 0 failed` (the
  golden corpus is unchanged). No other suite was run at PLANNED; the full
  self-test before REVIEW is what covers the rest.
- The five AC-1 paths: `docs` today, `test` with the fix. The AC-3 and AC-4
  paths: the same answer under both files. `e2e/c.md` with `test | e2e/**`
  directly above the last rule line: `docs` today, `test` with the fix;
  `e2e/c.json`: `test` under both.
- Through the hook, fixed file: GREEN Write and redirect to
  `tests/fixtures/a.md` refused, `category: test`; RED both allowed;
  `docs/notes.md` allowed in both. `gated_stdin` keeps
  `tests/fixtures/a.md` with the fix and drops it today.
- A category no phase lists is refused in every phase: with
  `weird | **/*.md` as the first rule, Write and redirect to both paths are
  refused in GREEN and in RED, `category: weird`. That is what DV-2 uses.
- The DV-2 mutation against the suite as it is today, fix in place:
  `classify: 53 passed, 2 failed`. The two are `a doc` and `stdin, one path
  per line`, both over `docs/notes.md`.

**C-8. The release. GREEN writes it.** `.claude/harness/VERSION` is
`161 (2026-12-07)` at `c159425`. This story makes it one above whatever
`main` holds when the PR merges, with the real date of the bump in brackets:
`162 (<date>)` if nothing lands first. Another story in flight on this
machine bumps the same line (Notes), so the number is re-read from `main` at
GREEN and again if `main` is merged in before REVIEW.

**C-9. What CI's commit check asks of this diff.** Every path in
`**Writes:**` classifies as `harness`, under today's file and under the
fixed one, so no `## Scaffold inventory` is owed and the lock permits each
in every phase. The roles set the order: tests and floors in RED by the Test
Developer, `paths.conf`, `refresh-harness.sh` and VERSION in GREEN by the
Feature Developer. CI holds the story to unchanged criteria, a pasted result
under each Deferred verification at REVIEW, and a gate record matching the
tree.

**C-10. The oracle partition.** All seven criteria are **mechanical**:
categories, a refusal and whole lines counted. Pin them exactly as C-3 and
C-5 say. The numbers in C-7 are **settled**. Nothing is oracle-free.

**C-11. No new dependency.** bash, awk, grep, sed and coreutils, as
`rules.md`, "Portability" requires.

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

The budget is `rules.md`, "Mutation work per story". This story owes two
mutations and runs two measurements that mutate nothing.

- DV-1 is the "defect put back" for the central claim, and it is also the
  probe against a real line of the tree this story's rule change owes: it
  edits the real `.claude/harness/paths.conf`, not a fixture.
- DV-2 earns the 12 assertions that pass on arrival (C-4), with one wrong
  fix, in one run.
- DV-3 and DV-4 are the rest of "probed against the tree it judges". This
  repository's tree holds no markdown under a test path (C-7), so
  WORLD-098's criterion "the real-tree enumeration is non-empty" cannot be
  ported: here it would be empty forever. DV-3 shows the fix moves nothing
  in this tree. DV-4 asks the fixed file about the six real paths the
  defect was found on downstream. Both are evidence, not tests: neither
  becomes an assertion in a suite.

All four run after GREEN, because each needs the fixed `paths.conf`. All
four go through `scripts/mutate.sh` or write nothing but an ignored file
under `.claude/state/`, so GATES can run them. If any shows something other
than what is written here, stop and report it; do not adjust an assertion.

**DV-1. The defect put back.** With `docs | **/*.md` inserted again directly
above `test | **/tests/**`, where it shadows every test rule as line 124
did, exactly the 10 assertions C-3 lists as red on today's file **must** go
red, and no other assertion of the suite may: `HARNESS-144 AC-1` (5), `AC-2`
(2, with `2/docs | **/*.md` and `docs/test`), `AC-5` (the two GREEN
refusals) and `AC-6`. Expected: `classify: 67 passed, 10 failed`. The run,
verbatim:

`bash scripts/mutate.sh .claude/harness/paths.conf 's#^test | \*\*/tests/\*\*$#docs | **/*.md\n&#' -- bash scripts/selftest.sh classify`

The expression matches one line of the file (the bare twin `test | **/tests`
has no `/**`), measured on the scratch clone: `1 line(s) changed`, restore
verified. RED cannot run this: there is no fix to undo. Pasted under this
entry: the `=== mutate:` header with the changed line, the `FAIL` lines, the
count line and the restore line. **Owner: GATES.**

**DV-2. A wrong fix: markdown given a category no phase may write.** With
`weird | **/*.md` inserted as the first rule of the file, every markdown
path classifies `weird`, and the 12 assertions that pass on arrival **must**
all go red: `HARNESS-144 AC-3` (5), `AC-4` (3), `AC-5` assertions 3 to 6 (the
GREEN control twice, the RED half twice). Expected for the whole suite:
`classify: 55 passed, 22 failed`. The other 10 are AC-1 (5), AC-2(b)
(`weird/test`), AC-5 assertion 1 (`category: weird`), AC-6, and the two
older assertions C-7 names. AC-2(a) and AC-5 assertion 2 stay green under
this mutant, correctly: the catch-all is still the last rule, and the
redirect is still refused on that path. The run, verbatim:

`bash scripts/mutate.sh .claude/harness/paths.conf 's#^vendor | \*\*/node_modules/\*\*$#weird | **/*.md\n&#' -- bash scripts/selftest.sh classify`

`weird` and not `test` or `source`, because one run has to turn red both
"docs is still writable in GREEN" and "the fixture is still writable in
RED", and no real category is frozen in both phases (C-7). RED cannot run
it usefully: without the fix the 10 red assertions are red already and the
run would not be read against a clean suite. **Owner: GATES.**

**DV-3. The fix changes no tracked file's category here.** The full census
of this tree under the defect and under the fix **must** be identical. The
defect side is produced by DV-1's expression, so both sides classify the
same file list:

`bash scripts/mutate.sh .claude/harness/paths.conf 's#^test | \*\*/tests/\*\*$#docs | **/*.md\n&#' -- bash -c 'git ls-files | bash scripts/classify.sh > .claude/state/h144-census.defect'`

`git ls-files | bash scripts/classify.sh > .claude/state/h144-census.fixed`

`diff .claude/state/h144-census.defect .claude/state/h144-census.fixed; echo "diff exit: $?"`

`cut -f1 .claude/state/h144-census.fixed | sort | uniq -c`

Expected: no line from `diff`, `diff exit: 0`, and counts of docs 168,
harness 273, source 1 plus whatever this story has added to the tree since
`c159425` (its own story file is one more `docs`). A line of `diff` is a
tracked file whose category the fix changed, which C-7 says does not exist.
Pasted: the `diff exit:` line and the counts. **Owner: GATES.**

**DV-4. The six real paths the defect was found on.** The fixed file, asked
about the six tracked markdown fixtures fantasy-world-builder's field report
lists in its section 1, **must** answer `test` for all six. They are path
strings here; the files live downstream.

`bash scripts/classify.sh tests/fixtures/licenses/packages/british-and-notice/NOTICE.md tests/fixtures/licenses/packages/no-licence-file/README.md tests/fixtures/licenses/packages/none/README.md tests/fixtures/licenses/packages/with-licence/README.md tests/fixtures/reopen/consistent/reopen-benchmark.md tests/fixtures/worlds/README.md`

Measured at PLANNED: six `docs` lines on today's file, six `test` lines on
the scratch clone's fixed one. Pasted: the six lines. **Owner: GATES.**

### Results, run at GATES on 2026-12-07 by the orchestrator

**DV-1 result** (as predicted: the ten C-3 assertions, no other):

```
=== mutate: .claude/harness/paths.conf (1 line(s) changed by s#^test | \*\*/tests/\*\*$#docs | **/*.md\n&#) ===
=== mutate: running bash scripts/selftest.sh classify ===
    FAIL HARNESS-144 AC-1: tests/fixtures/a.md classifies as test
    FAIL HARNESS-144 AC-1: tests/unit/b.md classifies as test
    FAIL HARNESS-144 AC-1: src/__tests__/c.md classifies as test
    FAIL HARNESS-144 AC-1: lib/spec/d.md classifies as test
    FAIL HARNESS-144 AC-1: packages/core/test/e.md classifies as test
    FAIL HARNESS-144 AC-2(a): the shipped paths.conf has the catch-all exactly once, as its last rule line
    FAIL HARNESS-144 AC-5: in GREEN the Write tool is refused on tests/fixtures/a.md as category test
    FAIL blocks: HARNESS-144 AC-5: in GREEN a redirect into tests/fixtures/a.md is refused on that path
    FAIL HARNESS-144 AC-6: the gate stamp keeps tests/fixtures/a.md as test and drops docs/notes.md
    FAIL HARNESS-144 AC-2(b): a project rule directly above the last rule decides e2e/c.md (test/test, md/json)
classify: 67 passed, 10 failed
FAIL classify  did 67 units of work, below the floor of 77 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-144/.claude/state/mutations/.claude_harness_paths.conf.20261207T174254Z.261558.bak) ===
```

**DV-2 result** (as predicted: 55/22, the 12 arrival-passers among them, plus `a doc` and `stdin, one path per line`):

```
=== mutate: .claude/harness/paths.conf (1 line(s) changed by s#^vendor | \*\*/node_modules/\*\*$#weird | **/*.md\n&#) ===
=== mutate: running bash scripts/selftest.sh classify ===
    FAIL a doc
    FAIL stdin, one path per line
    FAIL HARNESS-144 AC-1: tests/fixtures/a.md classifies as test
    FAIL HARNESS-144 AC-1: tests/unit/b.md classifies as test
    FAIL HARNESS-144 AC-1: src/__tests__/c.md classifies as test
    FAIL HARNESS-144 AC-1: lib/spec/d.md classifies as test
    FAIL HARNESS-144 AC-1: packages/core/test/e.md classifies as test
    FAIL HARNESS-144 AC-3: docs/notes.md classifies as docs
    FAIL HARNESS-144 AC-3: docs/tests/e.md classifies as docs
    FAIL HARNESS-144 AC-3: README.md classifies as docs
    FAIL HARNESS-144 AC-3: NOTES.md classifies as docs
    FAIL HARNESS-144 AC-3 control: src/d.md classifies as docs
    FAIL HARNESS-144 AC-4: node_modules/pkg/test/readme.md classifies as vendor
    FAIL HARNESS-144 AC-4: .claude/tests/fixtures/y.md classifies as harness
    FAIL HARNESS-144 AC-4: scripts/README.md classifies as harness
    FAIL HARNESS-144 AC-5: in GREEN the Write tool is refused on tests/fixtures/a.md as category test
    FAIL HARNESS-144 AC-5 control: in GREEN the Write tool may still write docs/notes.md
    FAIL allows: HARNESS-144 AC-5 control: in GREEN a redirect into docs/notes.md
    FAIL HARNESS-144 AC-5: in RED the Write tool may write tests/fixtures/a.md
    FAIL allows: HARNESS-144 AC-5: in RED a redirect into tests/fixtures/a.md
    FAIL HARNESS-144 AC-6: the gate stamp keeps tests/fixtures/a.md as test and drops docs/notes.md
    FAIL HARNESS-144 AC-2(b): a project rule directly above the last rule decides e2e/c.md (test/test, md/json)
classify: 55 passed, 22 failed
FAIL classify  did 55 units of work, below the floor of 77 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-144/.claude/state/mutations/.claude_harness_paths.conf.20261207T174331Z.266873.bak) ===
```

**DV-3 result** (no tracked file changes category; docs 169 = 168 + this story file):

```
=== mutate: .claude/harness/paths.conf (1 line(s) changed by s#^test | \*\*/tests/\*\*$#docs | **/*.md\n&#) ===
=== mutate: command exited 0; restored (verified byte-for-byte against /d/adh-HARNESS-144/.claude/state/mutations/.claude_harness_paths.conf.20261207T174403Z.271370.bak) ===
$ diff .claude/state/h144-census.defect .claude/state/h144-census.fixed; echo "diff exit: $?"
diff exit: 0
$ cut -f1 .claude/state/h144-census.fixed | sort | uniq -c
    169 docs
    273 harness
      1 source
```

**DV-4 result** (all six `test` on the fixed file):

```
test	tests/fixtures/licenses/packages/british-and-notice/NOTICE.md
test	tests/fixtures/licenses/packages/no-licence-file/README.md
test	tests/fixtures/licenses/packages/none/README.md
test	tests/fixtures/licenses/packages/with-licence/README.md
test	tests/fixtures/reopen/consistent/reopen-benchmark.md
test	tests/fixtures/worlds/README.md
```

`bash scripts/mutate.sh --check`: `mutate: no stranded mutation; nothing of a previous run is in the tree.`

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

Planned by `bash scripts/plan.sh write HARNESS-144` from `.claude/harness/models.conf`.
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
- PLANNED, 2026-12-07: `lead-po`, planned `fable`, resolved Fable 5.2
  (`claude-fable-5-2`). No override was reported to the dispatch. No
  departure from the plan: every row stands as rendered. The oracle
  partition RED is briefed with is Contract C-10 (all seven criteria
  mechanical; the numbers of C-7 settled, to be read out).
- RED, 2026-12-07: `test-developer`, planned `opus`, resolved per its
  definition (`model: opus`, Opus 5.5 in this session); no override passed on
  the dispatch. Orchestrator verified with `attest.sh check`: classify and
  refresh `fresh` on tree c9a885e, `classify: 67 passed, 10 failed` and
  `refresh: 225 passed, 1 failed`, every FAIL line a HARNESS-144 assertion.
- GREEN, 2026-12-07: `feature-developer`, planned `opus`, resolved Opus 5.5
  (`claude-opus-5-5`); no override. Orchestrator verified `attest.sh check`:
  classify 77/0 and refresh 226/0 `fresh`.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **The case-insensitive `*Test.*` overreach.** `**/*Test.*` and
  `**/*Tests.*` match any stem ending in "test" or "tests" because the
  classifier lower-cases path and rule, so after this story `latest.md`,
  `contest.md` and `attest.md` classify as `test` (Context). Narrowing those
  rules, or the matcher's case handling, is a candidate follow-up story of
  its own. It is not fixed here and not pinned here.
- **The other shape.** Explicit `test | **/tests/**/*.md` rules above the
  docs block, the field report's alternative. The user chose the moved line.
- **The matcher.** `scripts/classify.sh`, and `classify`, `classify_stdin`,
  `gated_stdin` and `glob_matches` in `.claude/hooks/lib.sh`, do not change.
  AC-6 follows from the rule order alone.
- **`phases.conf`.** Which category is writable in which phase stays as it
  is, including `docs` being writable everywhere.
- **An audit of other shadowed rules.** Whether any other rule of
  `paths.conf` is shadowed by an earlier one (`docs | docs/**` over
  `docs/tests/e.md` is deliberate and AC-3 keeps it) is not looked for.
- **Harness markdown in the gate stamp.** `gated_stdin` leaves `.md` files
  under harness paths out of the hash. Unchanged, and
  `.claude/tests/fixtures/y.md` stays `harness`.
- **`_lib.sh`'s fixture corpus and the golden corpus.** No markdown file is
  added to `make_fixture`, and `.claude/tests/fixtures/classify/` is not
  touched. Both are read by suites this story has no reason to move.
- **Consumers' copies.** fantasy-world-builder's `paths.conf` and its
  `project-classify` suite are its own; ending its divergence is its
  refresh, after this ships. Nothing is edited downstream from here.
- **Anything else in `refresh-harness.sh`.** Only the lines C-5 names. The
  script still leaves `paths.conf` to be merged by hand and does not check
  where a project put its rules.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Level: the harness's own bash suites, against throwaway fixture repositories
holding a copy of the real `paths.conf` (and, for AC-2(a), the real file
itself). 23 new assertions: 22 in `classify`, 1 in `refresh`.

`classify.test.sh`, describe `HARNESS-144: markdown under a test path is a
test file` (directly before `summary "classify"`), fixture `H144` of its own
(added to `H031_FIXES`, so the existing `trap` removes it):

| # | Assertion (name, abridged) | AC | Expected | Today |
|---|---|---|---|---|
| 1-5 | `AC-1: <path> classifies as test` for `tests/fixtures/a.md`, `tests/unit/b.md`, `src/__tests__/c.md`, `lib/spec/d.md`, `packages/core/test/e.md` | AC-1 | `test<TAB><path>` | red (`docs`) |
| 6-9 | `AC-3: <path> classifies as docs` for `docs/notes.md`, `docs/tests/e.md`, `README.md`, `NOTES.md` | AC-3 | `docs<TAB><path>` | passes |
| 10 | `AC-3 control: src/d.md classifies as docs` | AC-3 control | `docs	src/d.md` | passes |
| 11 | `AC-4: node_modules/pkg/test/readme.md classifies as vendor` | AC-4 | `vendor<TAB>...` | passes |
| 12-13 | `AC-4: .claude/tests/fixtures/y.md` / `scripts/README.md classifies as harness` | AC-4 | `harness<TAB>...` | passes |
| 14 | `AC-2(a): the shipped paths.conf has the catch-all exactly once, as its last rule line` | AC-2(a) | `1/docs \| **/*.md` | red (`1/config \| justfile`) |
| 15 | `AC-5: in GREEN the Write tool is refused on tests/fixtures/a.md as category test` | AC-5 | reason contains `path:     tests/fixtures/a.md   category: test ` | red (not blocked) |
| 16 | `blocks: HARNESS-144 AC-5: in GREEN a redirect into tests/fixtures/a.md is refused on that path` | AC-5 | refused on that path | red (not blocked) |
| 17 | `AC-5 control: in GREEN the Write tool may still write docs/notes.md` | AC-5 control | empty reason | passes |
| 18 | `allows: HARNESS-144 AC-5 control: in GREEN a redirect into docs/notes.md` | AC-5 control | allowed | passes |
| 19 | `AC-5: in RED the Write tool may write tests/fixtures/a.md` | AC-5 (RED half) | empty reason | passes |
| 20 | `allows: HARNESS-144 AC-5: in RED a redirect into tests/fixtures/a.md` | AC-5 (RED half) | allowed | passes |
| 21 | `AC-6: the gate stamp keeps tests/fixtures/a.md as test and drops docs/notes.md` | AC-6 | `test	tests/fixtures/a.md` (whole output) | red (empty) |
| 22 | `AC-2(b): a project rule directly above the last rule decides e2e/c.md (test/test, md/json)` | AC-2(b) + its control | `test/test` | red (`docs/test`) |

Assertions 1-13 come from ONE `classify.sh` call over 13 paths, each line
picked out by an exact match on its path field. 22 runs last: it inserts
`test | e2e/**` into the fixture's copy directly above its last rule line,
found by position, not by searching for the catch-all.

`refresh.test.sh`, describe `what it replaces, and what it refuses to touch`,
directly after `assert_contains "CLAUDE.md too"`:

| # | Assertion | AC | Expected | Today |
|---|---|---|---|---|
| 23 | `HARNESS-144 AC-7: the paths.conf instruction says put yours directly above the last rule, docs \| **/*.md, never append (put/above/append)` | AC-7 | `1/1/0` | red (`0/0/1`) |

Not asserted, by design (C-3): any name-widened path (`src/latest.md`,
`TEST_PLAN.md`, `x.test.md`, `Dockerfile.md`), and `LICENSE`.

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

Written by the test-developer dispatch, 2026-12-07, in `D:/adh-HARNESS-144`.
Declared model `opus`; dispatched without a stated override (the orchestrator
records what it resolved to). All timings and counts below are LOCAL, Windows
host; none is from CI.

**Commands** (each run through attest; check with `attest.sh check -- <words>`):

    bash scripts/attest.sh -- bash scripts/selftest.sh classify
    bash scripts/attest.sh -- bash scripts/selftest.sh refresh
    bash scripts/attest.sh -- bash scripts/selftest.sh floors
    bash scripts/attest.sh -- bash scripts/gates.sh --fast

Records, all on work tree `c9a885e2bce0b3951edf550c83da9d8f5b4d80c7` (the
final RED tree; story-file edits do not move it):

| Command | exit | last: | log |
|---|---|---|---|
| `selftest.sh classify` | 1 | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261207T172429Z.131144.log` |
| `selftest.sh refresh` | 1 | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261207T172454Z.134352.log` |
| `selftest.sh floors` | 0 | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261207T172418Z.130065.log` |
| `gates.sh --fast` | 0 | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261207T172717Z.149591.log` |

`gates.sh --fast` has nothing to say here: every gate in this repository's
`project.conf` is unconfigured, so it ran nothing (C-10, Context "The gate that
judges this"). The suites are the judges. Also run, not attested, all green:
`grep-count: 38 passed, 0 failed`, `shipped-docs: 27 passed, 0 failed`,
`sigpipe: 91 passed, 0 failed` (the suites `selftest-needed.sh --suites` maps
this diff to), and `check-sigpipe.sh` / `check-grep-count.sh`: 0 findings.

**The failure, verbatim** (from the two logs above):

```
    FAIL HARNESS-144 AC-1: tests/fixtures/a.md classifies as test
         expected: test	tests/fixtures/a.md
         actual:   docs	tests/fixtures/a.md
    FAIL HARNESS-144 AC-1: tests/unit/b.md classifies as test
         expected: test	tests/unit/b.md
         actual:   docs	tests/unit/b.md
    FAIL HARNESS-144 AC-1: src/__tests__/c.md classifies as test
         expected: test	src/__tests__/c.md
         actual:   docs	src/__tests__/c.md
    FAIL HARNESS-144 AC-1: lib/spec/d.md classifies as test
         expected: test	lib/spec/d.md
         actual:   docs	lib/spec/d.md
    FAIL HARNESS-144 AC-1: packages/core/test/e.md classifies as test
         expected: test	packages/core/test/e.md
         actual:   docs	packages/core/test/e.md
    FAIL HARNESS-144 AC-2(a): the shipped paths.conf has the catch-all exactly once, as its last rule line
         expected: 1/docs | **/*.md
         actual:   1/config | justfile
    FAIL HARNESS-144 AC-5: in GREEN the Write tool is refused on tests/fixtures/a.md as category test
         not blocked at all
    FAIL blocks: HARNESS-144 AC-5: in GREEN a redirect into tests/fixtures/a.md is refused on that path
         not blocked at all
    FAIL HARNESS-144 AC-6: the gate stamp keeps tests/fixtures/a.md as test and drops docs/notes.md
         expected: test	tests/fixtures/a.md
         actual:   
    FAIL HARNESS-144 AC-2(b): a project rule directly above the last rule decides e2e/c.md (test/test, md/json)
         expected: test/test
         actual:   docs/test

classify: 67 passed, 10 failed
FAIL classify  did 67 units of work, below the floor of 77 in .claude/tests/floors.conf
```

```
    FAIL HARNESS-144 AC-7: the paths.conf instruction says put yours directly above the last rule, docs | **/*.md, never append (put/above/append)
         expected: 1/1/0
         actual:   0/0/1

refresh: 225 passed, 1 failed
FAIL refresh  did 225 units of work, below the floor of 226 in .claude/tests/floors.conf
```

**Why it is the right failure.** Every red line is a HARNESS-144 assertion
and each fails on its own value, not on a syntax or fixture error: the five
AC-1 paths answer `docs` (the catch-all shadowing the test rules), the
shipped file's last rule is `config | justfile`, the GREEN writes are allowed
(not blocked at all), `gated_stdin` drops the fixture (empty output), and the
inserted project rule loses `e2e/c.md` to the catch-all while winning
`e2e/c.json` (`docs/test` - the json half is the control that the rule is
live). AC-7 is `0/0/1`: neither new line present, the old `append yours`
present. No pre-existing assertion of either suite changed state. Counts are
exactly C-3's and C-6's: `classify: 67 passed, 10 failed`, `refresh: 225
passed, 1 failed`. The floor lines are the expected RED (C-6), not a
regression.

**Files touched (RED):**
- `.claude/tests/classify.test.sh` - the new describe (22 assertions).
- `.claude/tests/refresh.test.sh` - one `assert_eq` (AC-7).
- `.claude/tests/floors.conf` - `classify 55 -> 77`, `refresh 225 -> 226`,
  and a dated HARNESS-144 comment at the end.
- `.claude/tests/floors.test.sh` - `classify 77`, `refresh 226` in COUNTS.
- this story: C-3 amendment (in place, dated), `## Test plan`, this handoff.

**What GREEN writes, as the tests already pin it.** No module, export or
signature: the tests read files and run scripts.
- `.claude/harness/paths.conf`: the tests require exactly ONE whole line
  `docs | **/*.md` (`grep -cxF`), and that it is the LAST rule line (last line
  that is not blank and whose first non-space character is not `#`). Comments
  after it are free; the closing `# Everything else falls through to: source`
  can stay. The tests do NOT read any comment, the header text, the new
  block's header, or where the old line was - those are C-2's diff-review
  items. Nothing else in the file may change answer for the 13 AC-1/3/4 paths.
- `scripts/refresh-harness.sh`: the report must contain, as WHOLE lines
  (33 leading spaces), exactly once each:
  `                                 Take upstream as the base and put yours`
  `                                 directly ABOVE its last rule, docs | **/*.md`
  and no line may contain `append yours`. The other four new lines of C-5 are
  not asserted; their wording is GREEN's, within C-5. The pinned two lines
  come from `say "..."`, which prints the string as is.
- `.claude/harness/VERSION`: not read by any of these tests (fixtures carry
  their own `1 (2000-01-01)`).

**Checked against the fix before handing off (a scratch clone outside the
repository, `git clone` of this worktree plus the RED test files; nothing in
the worktree written).** These are measurements on a candidate fix, not the
DVs, and not a substitute for them:
- `paths.conf` with the catch-all line moved after `config | justfile`:
  `classify: 77 passed, 0 failed`.
- `refresh-harness.sh` with C-5's seven lines: `refresh: 226 passed, 0 failed`.
- DV-1's expression on that clone: `classify: 67 passed, 10 failed`, exactly
  the ten above, `1 line(s) changed`, restore verified.
- DV-2's expression on that clone: `classify: 55 passed, 22 failed` - the 12
  that pass on arrival, the 10 red ones except AC-2(a) and AC-5 assertion 2
  (assertion 1 goes red, AC-2(b) and AC-6 go red), and the two older
  `a doc` and `stdin, one path per line`. Exactly as DV-2 predicts.

**Passing on arrival - 12, each a no-regression guard, earned by DV-2 at
GATES, not by this run:** AC-3 (5: `docs/notes.md`, `docs/tests/e.md`,
`README.md`, `NOTES.md`, and the control `src/d.md`), AC-4 (3), AC-5
assertions 3-6 (the GREEN control twice, the RED half twice). They are green
in RED by construction (the defect does not touch them). The scratch-clone
DV-2 run above turned all 12 red, but it ran on a clone, so it is a forecast;
DV-2 on the real tree is what earns them.

**Negative controls and their expected values** (no framework gap here: the
suite loads and every assertion ran in RED; the values below are from the RED
run and the scratch clone):

| Control | Asserts | Today (measured, RED run) | With fix (scratch clone) | Under DV-1 (clone) | Under DV-2 (clone) |
|---|---|---|---|---|---|
| AC-2(b) json half | `e2e/c.json` category | `test` | `test` | `test` | `test` |
| AC-3 control `src/d.md` | `docs` | `docs` | `docs` | `docs` | `weird` (red) |
| AC-5 control Write `docs/notes.md`, GREEN | empty reason | empty | empty | empty | refused (red) |
| AC-5 control redirect `docs/notes.md`, GREEN | allowed | allowed | allowed | allowed | refused (red) |
| AC-7 `append yours` count | `0` | `1` (red) | `0` | n/a | n/a |

**Deferred verifications - declined in RED, in these words.** DV-1, DV-2,
DV-3 and DV-4 all need the fixed `paths.conf`, which does not exist in RED; I
cannot run them and did not. Owner of all four: GATES. The scratch-clone
numbers above are forecasts for DV-1 and DV-2 and must not be pasted as their
results.

**Anything that changes the approach.** Nothing. One naming note, recorded
as a C-3 amendment: the three AC-5 assertions that go through
`assert_blocked` / `assert_allowed` are named `blocks: HARNESS-144 AC-5 ...` /
`allows: HARNESS-144 AC-5 ...` (the helpers' prefix), so a FAIL-line grep for
DV-1 / DV-2 should match `HARNESS-144 AC-` anywhere in the line, not at its
start. One environment note for whoever runs commands from this session:
a relative path in a Bash command is judged against the session's start
directory (`D:/agentic-dev-harness`), even after `cd` elsewhere - use
absolute paths.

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

Round 1, 2026-12-07. Fresh `lead-po` on the DIFF-REVIEW row, planned `fable`,
resolved Fable 5.2 (`claude-fable-5-2`); no override. Report pasted as returned,
condensed only in layout.

- **One move, no other rule touched.** C-2's rule-line diff prints only
  `57d56 < docs | **/*.md` and `100a100 > docs | **/*.md`.
- **Suites in a scratch export of `f7f5924`:** `classify: 77 passed, 0 failed`,
  `refresh: 226 passed, 0 failed`.
- **The comments tell the truth (measured):** `x.test.md`/`X.TEST.MD` -> test;
  `Dockerfile.md`, `vite.config.md` -> config at the root only (`sub/Dockerfile.md`,
  `src/vite.config.md` -> docs); `README.MD`, `CHANGELOG.md`, `TESTING.md`,
  `spec.md` -> docs; `docs/x.test.md` -> docs; `.github/x.md`, `CLAUDE.md` ->
  harness; `latest.md`, `test.md`, `tests.md` -> test (the accepted widening,
  out of scope). With `test | e2e/**` appended BELOW the catch-all, `e2e/c.md`
  is docs and `e2e/c.json` test: "a rule below it never decides a .md path" holds.
- **No other place says "append".** Stack profiles, `stack-profiles` skill,
  `plan-product.md`, the bootstrap reference say "the `test`/`config` section"
  (above the catch-all); `README.md` gives no position. `refresh-harness.sh` was
  the only one, and it is changed. `classify_stdin`, `gated_stdin`,
  `check-boundaries.sh`, `proven-tree.sh`, `selftest-needed.sh` only ask for a
  category; the classify golden corpus has only `docs/**` markdown.
- **A consumer with an appended project block, simulated.** Keeping the old file:
  the refreshed `classify` suite goes red on the ten DV-1 assertions, AC-2(a)
  reporting their last rule. Taking the new file and appending by habit:
  `e2e/c.md` stays docs and AC-2(a) catches it. Following the new instruction:
  all pass. So a refresh to 162 does not go green until `paths.conf` is merged
  the new way; worth one line in the PR description.
- **A limit, not a finding:** a project keeping real documents in a directory an
  upstream test rule claims (`spec/arch.md`, `test/README.md`) cannot reclaim them
  from "directly above the last rule"; upstream winning on overlap was already
  the rule under "append".

No findings.

Merge order (not a finding): HARNESS-143 also writes `162` to VERSION and edits
`floors.conf`/`floors.test.sh`; whichever merges second merges `main` in, takes
163, keeps both floor comments and re-runs its gates.

Not checked by the reviewer: the full self-test (running in the worktree).

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-07T19:35:20Z
    commit: 64ed711
    tree:   675f470c100091d7de3c3f770f31e2dabfadf23d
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

- 2026-12-07, PLANNED. Planned by a `lead-po` dispatch as a single story,
  in the worktree `D:/adh-HARNESS-144` on
  `story/HARNESS-144-markdown-catch-all-last` (cut from `origin/main` at
  `c159425`; the `branch:` above was set by hand, `new-story.sh` derived a
  longer one from the title).
- 2026-12-07, PLANNED. **The id.** Planning began as HARNESS-143, which was
  free on `origin/main` and had no remote branch. Another session on this
  machine had started a different HARNESS-143 that same hour, unpushed (the
  main checkout, branch `story/HARNESS-143-gates-suite-reads-template-only`,
  "The gates suite stops pinning a consumer's project.conf prose"). The
  orchestrator renumbered this story to HARNESS-144 and moved the worktree
  before anything was committed. A check of `origin` cannot see an id a
  local session holds; `git worktree list` and `git branch -a` did.
- 2026-12-07, PLANNED. **Files shared with that HARNESS-143.** Its
  `touches:` names `.claude/tests/floors.conf`,
  `.claude/tests/floors.test.sh` and `.claude/harness/VERSION`, all three
  also written here. The floors are different lines of the same files
  (`gates` there, `classify` and `refresh` here) plus one dated comment each
  at the end of `floors.conf`; VERSION is the same line, and both stories
  would write 162. Whichever PR merges second merges `main` in, takes the
  next number (C-8), keeps both floor comments, and re-runs its gates.
  `bash scripts/plan.sh conflicts`, run in this worktree at PLANNED:

      fewer than two startable stories; nothing to compare

  `plan.sh conflicts --pairs` printed nothing. That is not `clear`: this
  worktree holds one startable story, and the other story's file is
  untracked in another checkout, where `plan.sh` here cannot read it. The
  overlap above was read by hand from its frontmatter. Run `conflicts`
  again once HARNESS-143's story file is on `main`.
- 2026-12-07, PLANNED. **Not already delivered.** Measured before the
  criteria were written: the five AC-1 paths classify `docs` on this tree,
  and through the hook a GREEN write to `tests/fixtures/a.md` is allowed
  (Context, C-7).
- 2026-12-07, PLANNED. **Where the measurements were made.** A scratch clone
  of this worktree outside the repository, with the one line moved, and a
  throwaway fixture built by `_lib.sh`. Nothing in this worktree but this
  story file was written. `mutate.sh` on the clone verified its restores.
- 2026-12-07, PLANNED. **Decisions the dispatch brief left to this plan.**
  (1) The lock assertions (AC-5) go in `classify.test.sh`, not
  `phase-guard.test.sh`: one suite then holds every assertion DV-1 and DV-2
  target, so each mutation runs against one 20-second suite, and under DV-2
  `phase-guard` would go red in dozens of unrelated places. (2) AC-6, the
  gate stamp, was added: it is the second consequence Context claims, and
  one assertion covers it. (3) `LICENSE` was left out of AC-3 (C-3).
  (4) The refresh wording is pinned by a test (AC-7), because it is the
  instruction that keeps the fix alive downstream and nothing held it.
  (5) "Probed against the tree it judges" is DV-1, DV-3 and DV-4; the
  downstream criterion on a non-empty real-tree enumeration is not ported.
- 2026-12-07, PLANNED. **Why the earning is under Deferred verifications.**
  As in HARNESS-142: `## Regressions` is for a return to RED, which this is
  not, and this is the section whose pasted results CI demands at REVIEW.
- 2026-12-07, PLANNED. **Before REVIEW: the full self-test.** `paths.conf`
  is copied into every fixture, so `selftest-needed.sh --suites` answers
  `all`. Only `classify`, `lib`, `spawns` and `refresh` were run at PLANNED.

- 2026-12-07, PLANNED. **The DV commands are inline code on purpose.**
  `check-boundaries.sh` reads any four-space or fenced block in
  `## Deferred verifications` as a pasted result, for the whole section at
  once. With the commands indented the check passed at PLANNED with nothing
  run. Written inline, it fails until a result is pasted. It is still one
  check for four entries: the first pasted block satisfies it, so the
  orchestrator confirms each of DV-1 to DV-4 has its own block before
  REVIEW.
- 2026-12-07, GREEN (feature-developer, declared `opus`, no override stated
  in the brief). **What changed.** `paths.conf`: `docs | **/*.md` removed
  from the docs block (a comment there says it is the file's last rule and
  why) and written once more as the last rule line, under `# --- Markdown
  catch-all: last, so every rule above wins over it`, after
  `config | justfile`; the closing `# Everything else falls through to:
  source` is unchanged and still the last line. C-2's rule-line `diff`
  against `main` prints exactly `57d56 < docs | **/*.md` and
  `100a100 > docs | **/*.md`; `grep -cxF` finds the line once. The header
  gains a paragraph on the one rule that is last on purpose and the accepted
  name widening (checked: `Dockerfile.md` config, `X.TEST.md` and
  `x.test.md` test, `README.MD` docs - matching ignores case), and the
  bootstrap line says a project's rules go above the catch-all.
  `refresh-harness.sh`: C-5's lines, verbatim, below line 148. VERSION:
  `162 (2026-12-07)` (`origin/main` still held 161). **Counts** (attested,
  LOCAL Windows host): `classify: 77 passed, 0 failed`, `refresh: 226
  passed, 0 failed`, `sigpipe: 91 passed, 0 failed`, `floors: 9 passed, 0
  failed`. **Controls** against the shipped file, from the classify run:
  every HARNESS-144 assertion passed, so the AC-2(b) json half is `test`,
  `src/d.md` is `docs`, and the GREEN `docs/notes.md` Write and redirect are
  allowed - the handoff's "with fix" column, no divergence. AC-7's
  `append yours` count is 0. DV-1 to DV-4 not run (GATES owns them).
- Self-test at GATES → REVIEW (2026-12-07): `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed`,
  `selftest: --changed — every suite: .claude/harness/paths.conf is copied into every fixture make_fixture builds`;
  `exit: 0`, `last: 38 harness suite(s) passed.`, `duration: 2234s`, tree 63dcef7; `attest.sh check` fresh.
- GATES (2026-12-07): GREEN's full gate run stands, tree 28ad1eb; not run again (0 ran, 7 unconfigured).
- DIFF-REVIEW round 1: `Verdict: Ship.`, no findings (see `## Diff review`).
- REVIEW (2026-12-07): HARNESS-143 merged first (PR #234), also at VERSION 162 and
  with its own floors.conf comment. Merged `origin/main` (bbcd695) in: the only
  conflict was the two appended floors.conf comments, both kept; floors
  `classify 77`, `refresh 226`, `gates 1230` all present. VERSION rebumped to
  163. Suites and gates re-run on the merged tree, below.
  On the merged tree: `floors: 9`, `classify: 77 passed, 0 failed`,
  `refresh: 226 passed, 0 failed`, `gates: 1230 passed, 0 failed`, every suite at
  its floor; `gates.sh` re-recorded (0 ran, 7 unconfigured). Full self-test left
  to CI (the merge brought only HARNESS-143's already-reviewed suite change).
