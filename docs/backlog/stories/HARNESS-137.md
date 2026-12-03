---
id: HARNESS-137
title: A gate whose tests another gate already ran is not run again when that gate passed
slug: a-gate-whose-tests-another-gate-already
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-137-a-gate-whose-tests-another-gate-already
depends_on: []      # none. It shares scripts/gates.sh, gates.test.sh, floors.conf and VERSION with HARNESS-134, a collision that touches: declares; run it after HARNESS-134 (Context, "Ordering")
touches: [scripts/gates.sh, .claude/harness/project.conf, .claude/skills/quality-gates/SKILL.md, .claude/skills/quality-gates/reference/configuring.md, .claude/tests/gates.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gates and sigpipe suites, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2026-11-25.md`, finding **CI-5**,
item 16 under "Needs the user's decision". The user decided on 2026-11-29:
plan it. The decision is settled. The audit's numbers are not; they were
measured again for this story and are in Contract C-10.

**Today.** In all four consuming projects the `coverage` gate's command is
the `unit` gate's command with more arguments, in the same directory, with
the same evidence regex and the same floor:

| Project | `unit` | `coverage` adds |
|---|---|---|
| fantasy-world-builder | `pnpm exec vitest run --project core --project ui` | ` --coverage` |
| manga-translator | `uv run pytest -q tests/core tests/ui` | ` --cov=src/mangatl --cov-report=term-missing --cov-fail-under=90` |
| clean_calendar | `pnpm exec vitest run --project unit` | ` --coverage` |
| trump-crime-family | `pnpm exec vitest run` | ` --coverage` |

So every full `bash scripts/gates.sh`, on a developer's machine and on CI,
runs the same tests twice. When `coverage` passes, `unit` has told nobody
anything: the same tests passed, counted by the same regex against the same
floor.

**After.** A project may say so in `project.conf`:

    repeated-by | unit | coverage

`gates.sh` checks the claim it can check (same directory, the command is a
plain prefix, same evidence regex, same floor) and refuses the line
otherwise. In a run where both gates would run, `coverage` runs first. If it
passes, `unit`'s command is not run and `unit` is reported as passed, in
words that say it was not run separately. If `coverage` does not pass,
`unit` runs its own command straight after, as today. A green run pays for
the tests once; a red run still shows both verdicts.

**Why the second run on failure is kept.** Every divergence recorded in the
consuming projects goes one way: `coverage` fails and `unit` passes, a
timeout under the slower instrumented run (WORLD-070, CAL-073). That pair of
verdicts is how a slow test is told from a broken one, and it costs nothing
to keep: it is only paid for when `coverage` has already failed.

**What is given up, and how it stays visible.** A test that passes with
instrumentation on and fails with it off is not seen by a green run. No such
case is recorded in any of the four projects. The candidates are a race that
only shows at full speed (manga-translator's Qt tests) and code that behaves
differently under a tracer. Three things keep it in view: the summary line
says `not run separately` every time; `bash scripts/gates.sh --gate unit`
still runs the gate alone; and `bash scripts/gates.sh --separately` is a
full run in which every gate runs its own command, for a weekly scheduled
run to use.

**This story changes this repository only.** No consumer gets faster until
it adds the line to its own `project.conf`, which a refresh never writes.
That is one small follow-up per project, listed in Out of scope.
manga-translator's CI runs `unit` as a job of its own
(`bash scripts/gates.sh --gate unit`), so its CI saving needs a workflow
edit as well; its local full runs save the most of any project (C-10).

**Ordering.** HARNESS-134 (PLANNED) removes a different repeat: the same
command run again in a later phase on the same tree. This story removes the
second execution of the same tests inside one run. Neither overlaps the
other, but both write `scripts/gates.sh`, `.claude/tests/gates.test.sh`,
`.claude/tests/floors.conf` and `.claude/harness/VERSION`, so they cannot run
side by side. Run HARNESS-134 first: its contract promises that every edit to
`gates.sh` stays below line 801, and this story moves that line (C-8).
HARNESS-134's C-4 ("the test command is a configured gate's command, so the
full run already ran it") still holds for a repeated gate: its verdict is in
the record, taken from a run of the same command with more arguments.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` is unconfigured. The artifact is judged by
`bash scripts/selftest.sh gates sigpipe`, which CI runs with every other
suite on the PR.

## Acceptance criteria

In every criterion the fixture is a temporary repository with its own
`project.conf`: a gate `unit` whose command is `C`, a gate `coverage` whose
command is `C --coverage`, both in `.`, both with the evidence line
`Tests +[1-9][0-9]* passed` and `floor 10`, and `C` records each invocation
with its arguments in a counter file and prints `Tests 12 passed`.
"The line" is `repeated-by | unit | coverage`.

- **AC-1** — Given the fixture with the line, when `bash scripts/gates.sh`
  runs and `coverage` passes, then `C` was invoked exactly once, with
  `--coverage`; the summary holds `PASS         coverage (<n>s, observed 12,
  floor 10)` and, directly after it, exactly
  `PASS         unit (not run separately: coverage repeats it and passed, observed 12, floor 10)`;
  the last line counts one gate fewer as `ran` than the control;
  `.claude/state/gate-logs/unit.log` is the one line
  `not run separately: coverage repeats this command and passed`; exit 0.
  *Control:* the same fixture without the line invokes `C` twice, and
  `unit`'s summary line carries a duration.
- **AC-2** — Given the fixture with the line, when `coverage` does not pass,
  then `unit`'s own command runs after `coverage`'s (the counter's second
  entry has no `--coverage`), stdout says
  `coverage did not pass, so unit runs separately`, and `unit` gets the
  verdict and summary line it gets today. Held for each way of not passing:
  (a) a non-zero exit; (b) exit 0 with no evidence match; (c) exit 0 below
  the floor; (d) `coverage` optional with a waiver, reported `KNOWN`.
  With `unit` passing the summary holds `FAIL         coverage` and
  `PASS         unit (<n>s, observed 12, floor 10)` and the run exits 1; with
  `unit` failing too it holds both `FAIL` lines. *Control:* in none of these
  does the summary contain `not run separately`.
- **AC-3** — Given the fixture with the line, when `coverage`'s command is
  not run in this run, then `unit` runs its own command and is reported as
  today, with `not run separately` nowhere in the output. Held for: `--gate unit`; `--skip coverage`; `--fast` with a
  `slow` line on `coverage`; `coverage` made optional and `ondemand`;
  `--required` with `coverage` optional. And `--gate coverage` runs
  `coverage` only and does not mention `unit`.
- **AC-4** — Given the fixture with the line, when
  `bash scripts/gates.sh --separately` runs, then `C` is invoked twice,
  `unit` first and without `--coverage`; both summary lines carry a
  duration; the output holds the line
  `--separately: every gate ran its own command`; and the stamp says
  `FULL=yes`, as the same run without the flag does. `--separately` with no
  `repeated-by` line in the manifest runs as a plain full run and prints no
  such line.
- **AC-5** — Given a `repeated-by` line the manifest cannot support, when
  `bash scripts/gates.sh --audit` runs, then it exits 1 with
  `FAIL unit         <reason>` (the reasons, one per case, are Contract C-4);
  and when `bash scripts/gates.sh` runs, the summary holds
  `FAIL         unit (<reason>)`, `unit`'s command is not run, `coverage`
  runs as today, and the run exits 1. One case each: the repeating gate is
  not declared; the gate names itself; two lines for one gate; a chain; one
  of the two has no command; different directories; the second command is
  not the first followed by more arguments (including `C2`, where `C` is
  only a prefix of a longer word); a shell operator in the second command;
  different evidence regexes; an evidence line that is absent or `-`;
  different floors; a floor on one only. And a line whose first id names no
  gate fails the audit with
  ``FAIL ghost        a `repeated-by` line names no configured gate``.
  *Controls:* the fixture's own line passes the audit, exit 0, with a detail
  line `repeated-by: coverage` under `unit`; and each of the four real pairs
  in Context, written with its project's real commands, evidence and floor
  lines, passes it too. *Controls from real manifests that must be
  refused:* manga-translator's `unit` declared repeated by its
  `coverage-core` (`uv run pytest -q tests/core --cov=...` is not `unit`'s
  command followed by more arguments), and fantasy-world-builder's
  `rust-unit` declared repeated by `rust-coverage` (`cargo test --workspace`
  against `cargo llvm-cov ...`).
- **AC-6** — Given the fixture with the line, when
  `bash scripts/gates.sh --list` runs, then under `unit` it prints a line
  ending
  `repeated-by: coverage (not run separately when coverage runs and passes)`,
  and prints no `repeated-by` line under any other gate. *Control:* without
  the line, `--list` prints no `repeated-by` text at all.
- **AC-7** — Given a fixture story whose frontmatter says
  `required_gates: [unit]`, on its own branch, with `unit` optional in the
  manifest and the line present, when a full `bash scripts/gates.sh` passes,
  then `## Gate results` holds AC-1's `PASS         unit (not run
  separately: ...)` line, and, once the story is at REVIEW and committed,
  `bash scripts/check-boundaries.sh` prints the `ok` line
  `story-required gate 'unit' passed in the recorded run`. *Control:* with
  `coverage` failing and `unit` failing after it, the record has no `PASS`
  for `unit` and the same check reports
  `the recorded run has no PASS for it`.
- **AC-8** — Given this repository's files, when they are read, then
  (a) `.claude/harness/project.conf` has a comment line beginning
  `# Format:  repeated-by | <gate id> | <gate id that repeats it>` and
  `bash scripts/gates.sh --audit` still exits 0 on it;
  (b) `.claude/skills/quality-gates/reference/configuring.md` lists
  `repeated-by` among the line kinds and its count sentence says `Ten more
  kinds`;
  (c) `.claude/skills/quality-gates/SKILL.md` has a paragraph that names
  `repeated-by`, says what `coverage` failing with `unit` passing means and
  what both failing means, names the case a green run no longer sees (a test
  that passes only with instrumentation on), and names both
  `--separately` and `--gate`;
  (d) `bash scripts/gates.sh --help` prints a line for `--separately` and
  names `repeated-by`. *Control:* each of the four as it is today is
  reported with exactly one failing line.

AC-8 is structural: prose nothing executes. It pins that the instruction is
where a reader looks for it.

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
amended block says. Line numbers are `scripts/gates.sh` on `main` at
`a9d9ea4` (release 147, 1315 lines).

*Amended by RED, 2026-12-02, re-measured on `3768732` (release 153, after
HARNESS-134 merged; `gates.sh` 1322 lines):* every `gates.sh` line number
cited below still holds except `--fast skipped:`, now line 1255 (was 1246).
`check-boundaries.sh` moved: its `PASS` reader is line 560 (was 473),
`project_conf_loosenings` line 1024 (was 937). The sigpipe pins
`gates.sh:93` and `gates.sh:801` still hold the shapes they name, so C-8's
planned return to RED is unchanged. `gates.test.sh:3997` (the `Nine more
kinds` needle) and `:1559-1562` still hold. Every other amendment below is
marked *Amended by RED* where it stands.

**Writes:** `scripts/gates.sh`, `.claude/harness/project.conf`, `.claude/skills/quality-gates/SKILL.md`, `.claude/skills/quality-gates/reference/configuring.md`, `.claude/tests/gates.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

Below, **S** is the repeated gate (`unit`) and **P** the gate that repeats it
(`coverage`).

**C-1. The line.**

    repeated-by | <gate id> | <gate id that repeats it>

Field 2 is S and the rest, trimmed, is P. It joins the kinds `gates.sh`
keeps at line 182 and is stored like the other tables, `<S><TAB><P>`. It
carries no reason field: unlike `slow` or `ondemand` the claim is checked
(C-4), not explained. One P may repeat several gates; one S has one P.

**C-2. When S's command is not run.** Exactly when all of these hold:

- the line is valid (C-4);
- `--separately` was not given;
- S is a gate this run would run (it passed every filter: `--gate`,
  `--required`, `--skip`, `ondemand`, `--fast` and `slow`);
- P's command was executed **in this run**, before S's turn, and P's outcome
  was a pass: exit 0, evidence matched, floor met. A waiver on P does not
  change that; `KNOWN`, `WARN`, `FAIL` and `BLOCKED` are all not a pass.

Anything else, and S runs its own command and is judged as today. So S's
turn has to come after P's whenever both run: when S is declared above P in
the manifest (all four real projects), S's turn is taken **directly after
P's**, and its summary line follows P's. When S is declared below P it keeps
its place. Where S's turn falls when P does not run at all (AC-3) is the
implementer's choice between S's own place and the place after P; no test
pins it. How the turn is deferred (an ordered list of gate lines, a function
around the loop body) is the implementer's choice too. `--list` and `--audit`
keep manifest order.

The mode does not matter: the rule is the same in a full run, `--fast`,
`--required` and `--skip`. In RED, where the tests fail on purpose, P fails
and S runs after it: nothing saved, nothing lost.

**C-3. What is printed and written when S is not run.**

- At S's turn, on stdout: S's usual header, then one line.

      === gate: unit (required) ===
      not run separately: coverage repeats this command and passed

  *Amended by RED, 2026-12-02:* "S's usual header" is the `=== gate: ... ===`
  line alone. The usual header is followed by the gate's command on its own
  line; here the note takes that place, directly after the `===` line,
  because the command is not run. The test pins the line after
  `=== gate: unit (required) ===` to be the note.

- `.claude/state/gate-logs/unit.log` is replaced by that one line, so the log
  of an older run is not read as this run's. No `unit.failed.log` is written
  and nothing is kept for a signature.
- In the summary, with the same `observed`/`floor` text P's own line
  carries (both, `observed` alone, or neither) and no duration:

      PASS         unit (not run separately: coverage repeats it and passed, observed 12, floor 10)

  The line begins `PASS`, then spaces, then the id, so every reader of a
  `PASS` line still reads it (C-8). `-- waiver no longer needed` and the
  `no evidence line` note are not appended to it.
- S is not counted in `ran`, `known`, `unconfigured` or `noevidence`. It is
  reached, so "declared in project.conf but never accounted for" does not
  fire for it.

When P ran and did not pass, stdout carries, before S's header:

    coverage did not pass, so unit runs separately

and from there S is today's code path, unchanged: its own log, its own
verdict, its own `failed.log` and `keep-when` handling.

**C-4. A line the manifest cannot support.** The first reason that applies,
in this order. `--audit` prints `FAIL <S, %-12s> <reason>` and counts it; a
run prints `FAIL         <S> (<reason>)` in the summary, does not run S's
command, counts a failure and goes on to the other gates, as a broken floor
does (lines 669-692). It is judged whenever S's gate line is reached,
`--separately` included; `--list` judges nothing.

| # | Case | Reason |
|---|---|---|
| 1 | two `repeated-by` lines for S | `repeated-by is declared twice for this gate (<P1> and <P2>); keep one` |
| 2 | P is S | `repeated-by names the gate itself` |
| 3 | P is not a declared gate | `repeated-by names no configured gate: <P>` |
| 4 | P has a `repeated-by` line of its own | `repeated-by <P>, but <P> is itself repeated-by <Q>: a chain is not followed` |
| 5 | S or P has an empty command | `repeated-by <P>, but one of the two has no command` |
| 6 | the `cwd` fields differ (after the empty-means-`.` default) | `repeated-by <P>, but the two run in different directories (<cwd S> and <cwd P>)` |
| 7 | P's command is not S's command, one space, and at least one more character | `repeated-by <P>, but <P>'s command is not this gate's command followed by more arguments` |
| 8 | P's command contains any of `\|` `&` `;` `<` `>` `(` `)` `$` or a backtick | `repeated-by <P>, but <P>'s command contains a shell operator: only a plain command with more arguments can be judged a repeat` |
| 9 | the first `evidence` line of each is not the same text, or either is absent, empty or `-` | `repeated-by <P>, but the two do not share one evidence regex` |
| 10 | the first `floor` line of each is not the same text; both absent is the same | `repeated-by <P>, but the two do not have the same floor` |

And, with the other audit-only loops (lines 918-1014), a line whose S is not
a declared gate: ``FAIL <S> a `repeated-by` line names no configured gate``.

The semantics behind the rules:

- *7, the prefix.* Compared on the commands as `rest 5` returns them. The
  space is what makes `pytest tests2` not a repeat of `pytest tests`.
- *8, operators.* `C | tee log` followed by more arguments adds them to
  `tee`, and `C --x || true` cannot fail. S's command is a prefix of P's, so
  testing P's whole command covers both. Quotes are allowed.
- *9 and 10.* P's count is reported as S's, so it has to be the same
  measurement against the same minimum. trump-crime-family has no floor on
  either gate, which is allowed.
- *Not checked, because it cannot be:* that the added arguments only
  observe. `--coverage -t one_test` passes every rule here and runs one
  test. The equal floor is the only guard, and a floor far below the real
  count (clean_calendar: floor 2, 3,454 observed) guards little. The line is
  the project's claim; C-7's prose says so.
- *Not constrained:* which of the two is `required`, `slow`, `ondemand` or
  waived, and their `covers`, `keep-when`, `blocked-when` and
  `skipped-when` lines. C-2 already sends every such case to S's own run.
  The `covers` check reads severities, never what ran, and is unchanged.

A valid line is shown by `--audit` under S's `ok` line, in the shape of the
`floor:` detail (line 756): five spaces, `%-12s` of nothing, then
`repeated-by: <P>`.

*Amended by RED, 2026-12-02, to the byte:* the line is
`printf '     %-12s repeated-by: %s\n' "" "$P"`, that is eighteen spaces then
`repeated-by: coverage` (the `floor:` detail's shape, including its one
space after the `%-12s`). The test also requires it after S's `ok` line and
before the next gate's `ok` line. A valid line reaches `ok` only if nothing
else about S fails the audit; the controls are fixtures where nothing does.
The audit's `FAIL` line for a refused line is
`printf 'FAIL %-12s %s\n' "$S" "<reason>"`, and the refusal is the only
`FAIL` line in each fixture: no case may also trip another audit check.

**C-5. `--separately`.** A new option beside `--fast` in the option loop
(lines 99-112). It turns C-2 off and nothing else: every gate runs its own
command at its own place. It composes with every other option, does not make
a run partial (`FULLRUN`, the record and the stamp are as without it), and is
legal with no `repeated-by` line at all. When the manifest holds at least
one valid line and the flag was given, one line is printed after the summary,
where `--fast skipped:` is printed (line 1246):

    --separately: every gate ran its own command

**C-6. `--list`.** Under S, after the `keep-when` lines and before `slow`
(line 637), in the same column layout:

    repeated-by: coverage (not run separately when coverage runs and passes)

*Amended by RED, 2026-12-02, to the byte:* "the same column layout" is
`printf '%-12s %-9s %-6s repeated-by: %s (not run separately when %s runs and passes)\n' "" "" "" "$P" "$P"`,
thirty spaces before `repeated-by:`, as the `slow:` and `keep-when:` lines
have. The test pins the whole line, and that it is the only line of
`--list` output containing `repeated-by`, between S's row and the next
gate's row.

**C-7. The prose.**

- `scripts/gates.sh` header (lines 2-59, which is what `--help` prints): one
  usage line for `--separately` and a short paragraph for `repeated-by`. The
  `sed -n '2,59p'` at line 108 follows the header's new last line.
- `.claude/harness/project.conf`: a `# Format:  repeated-by | <gate id> |
  <gate id that repeats it>` block after the `slow` block, comments only. It
  says what is checked, what is not (C-4, "not checked"), that S still runs
  when P does not pass, and that `--gate <S>` and `--separately` run it
  regardless. No gate line changes; this repository declares no pair.
- `reference/configuring.md`: one more row in the kinds block (line 31
  today), `Nine more kinds` becomes `Ten more kinds`, and one paragraph.
- `quality-gates/SKILL.md`: one paragraph beside the existing text on the
  instrumented run (line 47 today), with what AC-8 (c) names: `coverage`
  failing and `unit` passing points at the instrumented run, a timeout or a
  threshold; both failing points at the tests; a test that passes only with
  instrumentation on is not seen by a green run; `--separately` and
  `--gate <id>` are how to look.

*Amended by RED, 2026-12-02: the needles AC-8 reads, exactly.*

- (a) a line of `project.conf` that **begins**
  `# Format:  repeated-by | <gate id> | <gate id that repeats it>` (two
  spaces after `Format:`, as the other `# Format:` lines), and
  `bash scripts/gates.sh --audit` on the real repository exits 0.
- (b) in `configuring.md`, the whole line
  `    repeated-by  | <gate id> | <gate id that repeats it>` (four spaces,
  the kind padded to the table's twelve columns plus one space) and the
  whole line ``Ten more kinds, each explained in the skill and in `project.conf`'s own``
  (today's sentence with `Nine` replaced, its line break where it is).
- (c) in `SKILL.md`, ONE paragraph (blank-line delimited; lines are joined
  with single spaces before matching, so a phrase may wrap) containing all
  of: `` `repeated-by` ``, `` `coverage` failing and `unit` passing ``,
  `both failing`, `passes only with instrumentation on`, `` `--separately` ``
  and `` `--gate <id>` `` (each code span with its backticks).
- (d) `--help` output has a line matching
  `^#   bash scripts/gates\.sh --separately +[^ ]` (the header's usage-line
  shape) and contains `` `repeated-by` `` with its backticks.

**C-8. Readers, pins, and the planned return to RED.** Checked against the
tree at PLANNED; RED re-checks and says so in the handoff.

| Where | What it reads | Effect |
|---|---|---|
| `check-boundaries.sh:473` | `^[[:space:]]*PASS[[:space:]]+<id>( \|\(\|$)` in `## Gate results`, for each `required_gates` id | C-3's line matches. AC-7 executes it |
| `check-boundaries.sh` block 3e | the marker, `result:` and `tree:` | Untouched |
| `check-boundaries.sh` `project_conf_loosenings` (line 937) | `gate`, `evidence`, `floor`, `covers`, `discovery`, `slow`, `ondemand`, `waiver` | An added `repeated-by` line is not a finding. Left so: Notes, decision 3 |
| `scripts/doctor.sh`, `scripts/task.sh` | `gate`, `task`, `discovery` lines | Another kind is skipped; RED confirms by running both on the fixture |
| `.claude/hooks/gate-reminder.sh` | the stamp | Untouched; the stamp gains nothing |
| `gates.test.sh:3997` (HARNESS-069) | the sentence `Nine more kinds, each explained ...` in `configuring.md` | **Superseded in place:** the needle becomes `Ten more kinds`, with a comment naming this story |
| `gates.test.sh:1559-1562` | `gates.sh:0 doctor.sh:0 task.sh:0`: parsing the manifest starts no process | The new table and C-4's checks use builtins only (`case` for the prefix and the operator test) |
| `gates.test.sh`, HARNESS-079 AC-7 | `--help` documents `--skip` | Still satisfied; the header grows, the `sed` range follows |
| the three byte-identical copies of `trim`, `from_field`, `rest`, `field` | `gates.sh`, `doctor.sh`, `task.sh` | Not edited |
| `sigpipe.test.sh:583-584` | `scripts/gates.sh:93:BOOTSTRAPPED="$(grep` and `scripts/gates.sh:801:why="could not launch: $(`, by line number, each asserted fresh first | See below |

No reader in `scripts/` or `.claude/hooks/` parses the `(<n>s` duration of a
summary line (grep at PLANNED), so a `PASS` line without one breaks nothing
here. No existing export changes signature.

*The planned return to RED.* The header grows (above line 93) and the loop
changes (above line 801), so both pinned numbers go stale, which is what the
freshness assertion is for. Nobody can know the new numbers before GREEN, and
tests are frozen during GREEN. So, as HARNESS-130 C-7 plans it: GREEN reports
the two new line numbers in the story and does not pad the script to keep the
old ones; the orchestrator sets the phase back to RED; the test-developer
changes those two numbers and nothing else in that suite; the entry goes
under `## Regressions` with the stale failure and the passing run pasted; the
story returns to GATES. The comments at `sigpipe.test.sh:999` and `:1019`
name `gates.sh:432` and `:428`, which are already stale on `main`; they are
not this story's.

**C-9. Oracle partition.** Every criterion is mechanical: pin exact lines,
exact messages, invocation counts and exit statuses. AC-1 to AC-7 run
`gates.sh` in a fixture repository, as `gates.test.sh` already does for
`ondemand` (line 996) and `--skip` (line 4043). AC-5's real commands are read
out of Context's table and C-10's sources, not invented. AC-8 is a prose pin;
each needle is a code span or a whole phrase, so that `repeated-by` in a
comment elsewhere cannot satisfy it. No criterion is oracle-free and none
carries a threshold.

**C-10. Baselines, measured 2026-11-29, not criteria.** The per-gate seconds
are the `PASS unit (<n>s` lines `gates.sh` printed in each CI log
(`gh run view <id> --log`); job times and run counts are from
`gh run view --json jobs` and `gh run list --workflow gates.yml`; local
seconds are the same lines in each project's recorded `## Gate results`.

| Project | `unit` on CI | Share of its job | Runs since 2026-10-30 | Per 30 days |
|---|---|---|---|---|
| fantasy-world-builder (private, Windows) | 284-482 s, mean 397 s, 11 runs | 29% of the `gates` job (mean 22.9 min) | 75 (43 PR, 32 push) | ~500 runner minutes, ~990 at the Windows multiplier: about 10% of the 5,043 billed minutes the audit counted |
| trump-crime-family (private, Linux) | 48-57 s, 4 runs | 8% of a ~10.5 min job | 45 | ~40 minutes |
| clean_calendar (public, Linux) | 78-108 s, 4 runs | 11% of a ~15 min job | 88 | ~145 minutes, unbilled |
| manga-translator (public, Windows) | a job of its own: 25.9-35.0 min, 3 runs | the whole `unit` job | 132 | ~4,000 runner minutes, unbilled, and only once its workflow drops that job |

Wall time of a pull request does not move on fantasy-world-builder (its
`integration` job, 26-44 min, outlasts `gates`) or on manga-translator (its
`coverage` job, 29-33 min, runs beside `unit`). It falls by the `unit`
seconds on the other two.

Local, per full `gates.sh`: manga-translator 466-955 s, mean 834 s over 12
recorded runs (about 14 minutes); fantasy-world-builder 51-72 s;
clean_calendar 41-81 s; trump-crime-family 6-23 s.

Runs sampled: fantasy-world-builder 45530389553, 45303388782, 45235627912
and the eight before them; manga-translator 45747918660, 45675617112,
45572059194; clean_calendar 46279785783, 46200670249, 46188732226,
45959748543; trump-crime-family 44237413641, 44210802561, 44209721015,
44017323060.

**C-11. Floors.** `gates` 1002 and `sigpipe` 91, in `.claude/tests/floors.conf`
and in the copy in `.claude/tests/floors.test.sh` (line 152). RED reads the
executed counts; GREEN raises both copies in the same commit.

*Amended by RED, 2026-12-02:* the `gates` floor was already 1051 on this
tree (HARNESS-134 raised it), not 1002. RED raised both copies itself, as
HARNESS-134's RED did and as the orchestrator directed: `gates` 1051 -> 1202,
every new assertion unconditional, so the count is the same in RED and
GREEN. `sigpipe` stays 91: RED does not touch `sigpipe.test.sh` (C-8's
planned return changes two numbers in it, not its count). GREEN does not
move a floor.

**C-12. Test-only dependencies.** None. Bash, awk and coreutils, as the
suite is.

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

**DV-1. The defect put back: both gates run again.** With the branch of
`scripts/gates.sh` that C-2 adds disabled, so that S always runs its own
command, AC-1's invocation count (`C` was invoked exactly once) must go red,
and AC-2's and AC-3's assertions must stay green. RED cannot run this: the
branch does not exist yet. **Owner: GATES.** The expression is the
feature-developer's to write against the line it added; the command is
`bash scripts/selftest.sh gates`.

**Result (GATES, 2026-12-03):** run by the orchestrator. Mutation: line 913
of `scripts/gates.sh`, `if table_get rbseen "$GATE_PASSED" "$RB_P"; then` →
`if false; then`. Exactly AC-1's group went red (8 assertions, every one of
them AC-1, its C-3 note and its AC-7 record); no AC-2 or AC-3 assertion
failed. Restore verified by `mutate.sh`; `mutate.sh --check` clean.

```
=== mutate: scripts/gates.sh (1 line(s) changed by 913s/if table_get rbseen "\$GATE_PASSED" "\$RB_P"; then/if false; then/) ===
=== mutate: running bash scripts/selftest.sh gates ===
    FAIL AC-1: with the line C was invoked exactly once, with --coverage
    FAIL AC-1: directly after it, exactly unit's not-run-separately PASS line
    FAIL AC-1: that line appears once
    FAIL AC-1: and unit has no summary line with a duration
    FAIL AC-1: the last line counts one gate fewer as ran than the control
    FAIL AC-1: unit.log is the one line saying it was not run separately
    FAIL C-3: at unit's turn its header is followed directly by the note
    FAIL AC-7: ## Gate results holds AC-1's not-run-separately PASS line for unit
gates: 1194 passed, 8 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261203T034049Z.469.bak) ===
```

**DV-2. Earning what passes on arrival: S still runs when P did not pass or
did not run.** In RED the `repeated-by` kind is unknown and dropped, so S
always runs, and the assertions of AC-2 and AC-3 that say "S's own command
ran" pass before any code exists. With C-2's condition on P forced true, so
that S is reported as not run separately whatever P did, AC-2's second
counter entry and AC-3's `--gate unit` case must go red. One mutation earns
both groups, against `bash scripts/selftest.sh gates`. **Owner: GATES.**

**Result (GATES, 2026-12-03):** run by the orchestrator. Mutation: line 913,
`if table_get rbseen "$GATE_PASSED" "$RB_P"; then` →
`if table_get rbseen "$GATE_PASSED" "$RB_P" || true; then`. 39 assertions went
red, every one in AC-2 (cases a-d and "unit failing too") or AC-3, including
AC-2's second counter entry and AC-3's `--gate unit` case; no AC-1 assertion
failed. Restore verified; `mutate.sh --check` clean. Excerpt (first and last
lines of the 39):

```
=== mutate: scripts/gates.sh (1 line(s) changed by 913s/if table_get rbseen "\$GATE_PASSED" "\$RB_P"; then/if table_get rbseen "$GATE_PASSED" "$RB_P" || true; then/) ===
=== mutate: running bash scripts/selftest.sh gates ===
    FAIL AC-2 (a, a non-zero exit): unit's own command runs after coverage's
    FAIL AC-2 (a): stdout says coverage did not pass, so unit runs separately, once
    ...
    FAIL AC-3 (--gate unit): unit's own command ran, and coverage's did not
    FAIL AC-3 (--gate unit): unit's PASS line as today, with a duration; exit 0
    ...
gates: 1163 passed, 39 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261203T042630Z.38217.bak) ===
```

**DV-3. A real line, not a fixture: this repository's manifest.** C-4 is a
rule over `project.conf`, and every fixture for it is written by whoever
wrote the rule. The real file declares `unit` and `coverage` with no
command. With the line `repeated-by | unit | coverage` appended to the real
`.claude/harness/project.conf`:

    bash scripts/mutate.sh .claude/harness/project.conf '$a repeated-by | unit | coverage' -- bash scripts/gates.sh --audit

the audit must exit 1 and print
`FAIL unit         repeated-by coverage, but one of the two has no command`;
after the restore, `bash scripts/gates.sh --audit` exits 0 again. RED cannot
run this: today the line is dropped as an unknown kind and the audit passes.
**Owner: GATES.**

**Result (GATES, 2026-12-03):** run by the orchestrator, exactly the command
above. The audit exited 1 with the pinned line; after the restore it exited 0.

```
=== mutate: .claude/harness/project.conf (1 line(s) changed by $a repeated-by | unit | coverage) ===
  366 + repeated-by | unit | coverage
=== mutate: running bash scripts/gates.sh --audit ===
FAIL unit         repeated-by coverage, but one of the two has no command
1 manifest problem(s).
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_harness_project.conf.20261203T034047Z.416.bak) ===
dv3 rc=1

$ bash scripts/gates.sh --audit
Manifest audit passed.
after rc=0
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

Planned by `bash scripts/plan.sh write HARNESS-137` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-29; no override reported. Planned by `/plan-story` as a single story.
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-02; no override reported.
- ADJUDICATE (R-1), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported.
- DIFF-REVIEW (round 1), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Verdict Ship, one Should fix routed RED.
- RED (R-2), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported.
- DIFF-REVIEW (round 2), `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-12-03; no override reported. Verdict Ship, no findings.
- GATES (self-test), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-12-03; no override reported.

## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **Any consuming project.** No `project.conf` outside this repository is
  edited, and a refresh never writes one. Adoption is one follow-up per
  project, after the release that carries this story reaches it:
  1. fantasy-world-builder: add the line. Its `gates` job then runs the
     tests once.
  2. clean_calendar and trump-crime-family: add the line.
  3. manga-translator: add the line (local full runs save about 14 minutes
     each), and change `gates.yml`, where `unit` is a job of its own that the
     line alone does not touch. Dropping the job, or running it only when the
     `coverage` job fails, is that project's decision.
  4. Each of them: a weekly scheduled `bash scripts/gates.sh --separately`,
     if the user wants the uninstrumented run sampled (Notes, question 2).
- **This repository's workflows.** `.github/workflows/*.yml` and
  `scripts/ci-local.sh` are not edited. No scheduled `--separately` run is
  wired here: this repository declares no pair, so it would run nothing new.
- **The stack profiles.** Whether a new project's `project.conf` carries the
  line from the start (`.claude/skills/stack-profiles/reference/*.md`) is a
  separate decision and a separate story.
- **`check-boundaries.sh`.** Read, not changed. Whether adding a
  `repeated-by` line in a GREEN or GATES commit should need an approval, as
  `slow` on a required gate does, is Notes, decision 3.
- **HARNESS-134's ground.** Which runs close GREEN and GATES, the Stop hook,
  the stamp, `attest.sh`, and every procedure file (`advance-story.md`,
  `complete-story.md`, the agent definitions, `CLAUDE.md`). None is edited
  here. `CLAUDE.md`'s command list does not gain `--separately`; `--help`
  and the skill carry it.
- **Inferring the relation.** `gates.sh` never decides by itself that two
  gates repeat each other. No line, no change in behaviour: a manifest
  without one runs exactly as today.
- **Any other pair.** A gate that runs a subset of another's tests
  (manga-translator's `coverage-core`), or the same tests through another
  tool (`cargo test` and `cargo llvm-cov`), is refused by C-4 and stays two
  runs.
- **Running S when only P was asked for.** `--gate coverage` failing does
  not start `unit`. The second run on failure belongs to runs that hold
  both.
- **Chains, and one gate repeated by two.** Refused, not supported.
- **`--fast`, `slow`, `ondemand`, `--skip`, `--required`:** their meaning is
  unchanged.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

One level: `gates.sh` driven end to end in a throwaway fixture repository
(`make_project_fixture`, the real scripts copied in), as `gates.test.sh`
already does for `ondemand` and `--skip`. Everything is in one block at the
end of `.claude/tests/gates.test.sh`, headed `HARNESS-137`, before
`summary "gates"`, plus one superseded needle (HARNESS-069 AC-11, `Nine` ->
`Ten more kinds`, C-8). 151 new assertions, all unconditional.

The fixture is the story's. `C` is `bash .claude/state/c137.sh`: it appends
`args:<its arguments>` to `.claude/state/c137.count` and prints
`Tests 12 passed`; a mode file (`c137.cov` for an invocation carrying
`--coverage`, `c137.unit` otherwise) makes it exit 1 (`fail`), print no
evidence (`noev`) or print `Tests 3 passed` (`low`). `unit` is `C`,
`coverage` is `C --coverage`, both in `.`, evidence
`Tests +[1-9][0-9]* passed`, floor 10. Whether a command ran is the counter
file, read as its lines joined by `|`, never the summary.

| AC | What is pinned | How |
|---|---|---|
| AC-1 | counter `args:--coverage` (control without the line: `args:\|args:--coverage`); coverage's `PASS ... (<n>s, observed 12, floor 10)` then directly the exact not-run-separately line; no unit line with a duration; `(1 ran, ...)` vs the control's `(2 ran, ...)`; `unit.log` one line, the note (an older log left by the control is replaced); exit 0; C-3: the note directly after `=== gate: unit (required) ===`, no `unit.failed.log`, no `did not pass` line; the stamp `FULL=yes` | whole lines, the line-after helper |
| AC-2 | for (a) exit 1, (b) no evidence, (c) below floor: counter `args:--coverage\|args:`; `coverage did not pass, so unit runs separately` once, between coverage's and unit's headers; `FAIL         coverage`; unit's PASS with a duration; exit 1; control: no `not run separately`. (d) coverage optional + waiver: same counter, the note, `KNOWN        coverage (`, unit PASS, exit 0. Unit failing too: both FAIL lines, exit 1 | as above |
| AC-3 | `--gate unit`, `--skip coverage`, `--fast` + `slow` on coverage, coverage optional + `ondemand`, `--required` with coverage optional: counter `args:`, unit's PASS with a duration, exit 0, neither `not run separately` nor the did-not-pass line. `--gate coverage`: counter `args:--coverage`, exit 0, no word `unit` in the output | |
| AC-4 | `--separately`: counter `args:\|args:--coverage`; both PASS lines with durations; the `--separately:` line once; stamp `FULL=yes`; `(2 ran, ...)`; exit 0; no `not run separately`. With no `repeated-by` line: both commands, exit 0, no `--separately:` line | |
| AC-5 | 14 refusal cases, each: `--audit` prints `FAIL unit         <C-4 reason>`, the only `FAIL`, exit 1; a run prints `FAIL         unit (<reason>)`, exit 1, and the counter shows unit's command not run and coverage's run as today. Plus each of the nine C-4 #8 operators under `--audit`; a quoted-arguments control (passes); the `ghost` line; the fixture's own line (exit 0, the detail line, between unit's and coverage's `ok` lines); the four real pairs (exit 0 + detail line); the two real must-refuse pairs | whole lines, exact reasons |
| AC-6 | `--list`: the exact line (C-6 as amended), the only `repeated-by` line, between unit's and coverage's rows; control: no `repeated-by` text without the line | |
| AC-7 | story `required_gates: [unit]`, unit optional, the line: the full run in GATES records, `## Gate results` holds `    PASS         unit (not run separately: ...)`; at REVIEW, committed, `check-boundaries.sh` (called `GITHUB_HEAD_REF= PR_HEAD_SHA=`) prints `ok    story-required gate 'unit' passed in the recorded run`. Control: coverage and unit both failing, the record has no `PASS unit`, the whole `FAIL  story T-1: frontmatter requires gate 'unit', but the recorded run has no PASS for it. ...` line | |
| AC-8 | one assertion per part (a)-(d), needles per C-7 as amended, so each part as it stands today is exactly one failing line | |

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

RED by the `test-developer` dispatch, 2026-12-02, resolved Opus 5.5
(`claude-opus-5-5`), no override reported. Tree: `3768732` (release 153,
after HARNESS-134 merged) plus this phase's test edits.

**Command for GREEN.** `bash scripts/selftest.sh gates` (the suite holding
every new assertion); then `bash scripts/selftest.sh floors`. GREEN should
expect `gates: 1202 passed, 0 failed` and must not move a floor. Then
C-8's planned return to RED for the two `sigpipe.test.sh` pins.

**Files touched in RED.**

- `.claude/tests/gates.test.sh`: the `HARNESS-137` block before
  `summary "gates"` (151 assertions), and HARNESS-069 AC-11's needle
  superseded in place, `Nine` -> `Ten more kinds`, with a comment (C-8).
- `.claude/tests/floors.conf`: `gates` 1051 -> 1202, with a dated note.
- `.claude/tests/floors.test.sh`: the copy, `gates 1202`.
- this story: `## Contract` amendments (each marked *Amended by RED,
  2026-12-02*: the intro line-number re-measure, C-3, C-4's audit lines,
  C-6, C-7's AC-8 needles, C-11), `## Test plan`, this handoff.
- Not touched: `sigpipe.test.sh` (C-8: its two pins change only on the
  planned return to RED, after GREEN reports the new line numbers).

**The verbatim failure** (`.claude/state/attest-logs/20261203T005201Z.1767.log`,
the run before the floor edit; the re-run on the final tree is recorded
below and fails identically in its assertions). The only red outside the
new block is the superseded needle:

    FAIL AC-11: and the count above the table says ten
             expected: 1
             actual:   0

Representative reds from the new block, each red because the feature is
absent (the line is dropped as an unknown kind; `--separately` is an
unknown option, exit 2), not because of a fixture error:

    FAIL AC-1: with the line C was invoked exactly once, with --coverage
         expected: args:--coverage
         actual:   args:|args:--coverage
    FAIL AC-1: directly after it, exactly unit's not-run-separately PASS line
         expected: PASS         unit (not run separately: coverage repeats it and passed, observed 12, floor 10)
         actual:
    FAIL AC-1: unit.log is the one line saying it was not run separately
         expected: 1|not run separately: coverage repeats this command and passed
         actual:   1|Tests 12 passed
    FAIL C-3: at unit's turn its header is followed directly by the note
         expected: not run separately: coverage repeats this command and passed
         actual:   bash .claude/state/c137.sh
    FAIL AC-2 (a, a non-zero exit): unit's own command runs after coverage's
         expected: args:--coverage|args:
         actual:   args:|args:--coverage
    FAIL AC-2 (a): after coverage's header and before unit's
         expected: yes
         actual:   no (coverage did not pass, so unit runs separately at 0)
    FAIL AC-4: with no repeated-by line --separately is a plain full run: both commands, exit 0
         expected: args:|args:--coverage 0
         actual:    2
    FAIL AC-5 (the repeating gate is not declared): --audit prints the whole FAIL line, it is the only FAIL, exit 1
         expected: 1 1 1
         actual:   0 0 0
    FAIL AC-5 control (fantasy-world-builder's real pair): the audit passes with the detail line
         expected: 0 1
         actual:   0 0
    FAIL AC-6: and it sits under unit, before coverage's row
         expected: yes
         actual:   no (                              repeated-by: coverage (not run separately when coverage runs and passes) at 0)
    FAIL AC-7: ## Gate results holds AC-1's not-run-separately PASS line for unit
         expected: 1
         actual:   0
    FAIL AC-8 (d): --help prints a usage line for --separately and names repeated-by
         expected: 1 yes
         actual:   0 no

    gates: 1107 passed, 95 failed
    assertion floors: all 1 suite(s) met their declared floor (1107 assertions executed, 1051 declared).
    1 of 1 harness suite(s) FAILED.

The AC-1 control, every AC-7 fixture precondition (the run records, exit 0;
`phase.sh set T-1 REVIEW` exits 0) and AC-1's coverage `PASS` line all ran
green in RED, which is what shows the fixture itself works.

**Attest records.**

    bash scripts/selftest.sh gates    exit 1  last: 1 of 1 harness suite(s) FAILED.   log: .claude/state/attest-logs/20261203T005201Z.1767.log  (before the floor edit; superseded)
    bash scripts/selftest.sh floors   exit 0  last: 1 harness suite(s) passed.         log: .claude/state/attest-logs/20261203T010342Z.2042.log
    bash scripts/selftest.sh gates    exit 1  last: 1 of 1 harness suite(s) FAILED.   log: .claude/state/attest-logs/20261203T010357Z.302.log   (final tree 1e0b6cae)
        gates: 1107 passed, 95 failed
        FAIL gates  did 1107 units of work, below the floor of 1202 in .claude/tests/floors.conf
    bash scripts/gates.sh --fast      exit 0  last: All required gates passed (0 ran, 5 unconfigured, 0 known).   log: .claude/state/attest-logs/20261203T011601Z.133.log

`gates.sh --fast` is green and empty by construction: every gate in this
repository's `project.conf` is unconfigured (Context: the artifact is
judged by the `gates` and `sigpipe` suites), so the shape check here is the
suite run above: its only reds are the story's assertions and the
superseded needle, none a timeout or a fixture error. `check-sigpipe.sh`
and `check-grep-count.sh` report 0 findings over the edited suite. Timings
are local (Windows host): the full `gates` suite took 682-712 s; the
HARNESS-137 block alone about 130 s.

**Assertions, one line each, by AC** (labels are the assertion names):

- AC-1 (17): control: two invocations unit first; unit's line has a
  duration; `(2 ran, ...)` + exit 0; stamp `FULL=yes`; the older unit.log is
  not the note. With the line: one invocation `args:--coverage`; coverage's
  PASS line; the exact NRS line directly after it; NRS once; no unit line
  with a duration; `(1 ran, ...)`; unit.log one line, the note; exit 0;
  C-3 note directly after `=== gate: unit (required) ===`; no
  `unit.failed.log`; no did-not-pass line; stamp `FULL=yes` (AC-4's "as
  the same run without the flag does").
- AC-2 (31): for (a) fail, (b) noev, (c) low, 7 each: counter
  `args:--coverage|args:`; the did-not-pass line once; its order between
  the two headers; `FAIL         coverage `; unit PASS with duration; exit 1;
  no `not run separately`. (d) optional + waiver, 6: counter; note; `KNOWN`;
  unit PASS; exit 0; no `not run separately`. Unit failing too, 4: counter;
  both FAIL lines; exit 1; no `not run separately`.
- AC-3 (18): five cases x3 (counter `args:`; unit PASS with duration + exit
  0; neither `not run separately` nor the did-not-pass line) and
  `--gate coverage` x3 (counter `args:--coverage`; PASS + exit 0; no word
  `unit` in the output).
- AC-4 (8): `--separately`: counter `args:|args:--coverage`; both durations;
  the `--separately:` line once; `FULL=yes`; `(2 ran, ...)` + exit 0; no
  `not run separately`. Without any line: both commands + exit 0; no
  `--separately:` line.
- AC-5 (62): 14 cases x3 (audit FAIL line + only FAIL + exit 1; run FAIL
  line + exit 1; counter); 9 operators under `--audit`; quoted arguments
  pass; `ghost`; own line exit 0, detail line, its position; four real
  pairs; two real must-refuse pairs.
- AC-6 (4): the exact line + exit 0; the only `repeated-by` line; its
  position; control without the line.
- AC-7 (7): precondition records + exit 0; Gate results line;
  precondition REVIEW; check-boundaries ok line; control precondition
  records + exit 1; no `PASS unit` in the record; the FAIL line.
- AC-8 (4): (a), (b), (c), (d), one assertion each.

**What the tests pin (the shape, as fact).** No module is imported: the
suite drives `scripts/gates.sh` and `scripts/check-boundaries.sh` as
processes. Every string below is matched as a whole line unless noted.

- Summary, P passed: `PASS         coverage (<n>s, observed 12, floor 10)`
  immediately followed by
  `PASS         unit (not run separately: coverage repeats it and passed, observed 12, floor 10)`.
- At S's turn: `=== gate: unit (required) ===` immediately followed by
  `not run separately: coverage repeats this command and passed` (C-3 as
  amended: no command line). `gate-logs/unit.log` is exactly that one line.
  No `unit.failed.log`.
- `ran` excludes S: `All required gates passed (1 ran, 0 unconfigured, 0 known).`
- P not passing: the line `coverage did not pass, so unit runs separately`,
  after `=== gate: coverage (required) ===` and before
  `=== gate: unit (required) ===` (with coverage optional the header is
  `(optional)`, and only the note's presence is pinned). S's turn comes after
  P's: the counter reads P's invocation first.
- `--separately`: accepted, exit 0, the line
  `--separately: every gate ran its own command` once when the manifest has
  a valid line, no line starting `--separately:` when it has none; stamp
  `FULL=yes`.
- `--audit` refusal: `printf 'FAIL %-12s %s\n' unit "<reason>"` with C-4's
  reasons verbatim (`(coverage and cov2)` in manifest order for #1;
  `(. and src)` for #6), the only `FAIL` line, exit 1. Run refusal:
  `FAIL         unit (<reason>)`, exit 1, S's command not run, P run.
  `ghost`: `printf 'FAIL %-12s %s\n' ghost 'a `repeated-by` line names no configured gate'`.
- `--audit` valid: exit 0 and `printf '     %-12s repeated-by: %s\n' "" coverage`
  after `ok   unit         evidence: ...` and before `ok   coverage ...`.
- `--list`: `printf '%-12s %-9s %-6s repeated-by: %s (not run separately when %s runs and passes)\n' "" "" "" coverage coverage`,
  the only line containing `repeated-by`, between unit's row and coverage's.
- AC-8 needles: Contract C-7, "Amended by RED".

**Not constrained** (implementer's choice): how the turn is deferred; where
S's turn falls when P does not run (AC-3 pins only the counter and S's
verdict); the order of the `repeated-by:` detail among S's other `--audit`
details; where in the loop the C-4 check sits relative to the existing
manifest checks, so long as each fixture produces only the one FAIL; the
summary order in AC-2 (only the run order is pinned); the content of the
`project.conf` comment block beyond its first line, the configuring.md
paragraph, and the gates.sh header paragraph beyond `` `repeated-by` ``.

**Consequences for GREEN worth knowing.**

- The chain case (AC-5, `repeated-by | unit | coverage` +
  `repeated-by | coverage | cov2`, cov2 = `C --coverage --more`) leaves
  coverage's own line valid, so under C-2 coverage is itself not run
  separately when cov2 passes. The test only pins that unit is refused and
  its command not run; it does not pin the counter there.
- The two-lines case declares `cov2` after `coverage`; both run in a
  GREEN run (`args:--coverage|args:--coverage --more`), since neither is the
  S of a valid line.
- "One of the two has no command" uses an OPTIONAL `coverage` with an empty
  command, so the audit's only FAIL is unit's (a required empty gate would
  add `no command`). Coverage is `UNCONFIGURED` in the run; the counter is
  empty.
- "Different directories" runs coverage in `src` as
  `bash ../.claude/state/c137.sh --coverage`; the reason reads
  `(. and src)`, S first.
- The real-pair manifests: commands are Context's table verbatim. Evidence
  and floors are the same on both gates of a pair, as Context says they
  are; the regexes and the floor 1000 for fantasy-world-builder and
  manga-translator are representative (the story does not quote them),
  clean_calendar's floor 2 and trump-crime-family's absent floor are C-10's
  and C-4's. coverage-core's tail after `--cov=` is elided in the story; the
  fixture uses `uv run pytest -q tests/core --cov=src/mangatl --cov-report=term-missing`,
  refused on its head. rust-coverage is `cargo llvm-cov --workspace`.
- C-8 row "doctor.sh, task.sh skip another kind": confirmed in RED by
  running both in a scratch fixture with and without the line:
  `doctor.sh` output identical (DOCTOR-SAME), `task.sh dev` output
  identical (TASK-SAME). Not added as assertions.
- C-8 line numbers re-measured: see the Contract intro amendment. Nothing
  else in C-8 changed.

**Passed on arrival** (the feature absent, so these say what today already
does). All are DV-2's (or DV-1's) to earn in GATES; RED did not earn them:

- AC-3: all 18 (unit runs its own command when coverage does not run; and
  `--gate coverage` alone).
- AC-2: the four "not run separately is nowhere" controls, the `FAIL
  coverage`, unit-PASS and exit assertions in (a)-(c), and in (d) KNOWN,
  unit PASS, exit 0; in the unit-failing case both FAIL lines and exit 1.
- AC-1: the five control assertions; coverage's PASS line; no
  `unit.failed.log`; no did-not-pass line; `FULL=yes`.
- AC-4: "no `--separately:` line" without a repeated-by line (today the
  option is refused, exit 2, so this one is vacuous in RED).
- AC-5: none of the 62 passes on arrival (exit-0 + detail-line pairs are
  combined into one assertion so the controls are red too).
- AC-6: the no-line control.
- AC-7: the four fixture preconditions, `check-boundaries.sh`'s ok line (in
  RED unit runs and records an ordinary PASS), the control's "no PASS unit"
  and its FAIL line.

**Counted and negative controls: expected values.** No import failure here:
every assertion executed in RED, controls included, against today's
`gates.sh`. The values below were MEASURED in RED; GREEN confirms the
with-the-line values against the shipped `gates.sh`.

| Control | Expected (GREEN) | Measured in RED |
|---|---|---|
| AC-1 counter, no line | `args:\|args:--coverage` (2 invocations) | `args:\|args:--coverage` |
| AC-1 counter, with the line | `args:--coverage` (1) | `args:\|args:--coverage` (red) |
| AC-1 `ran`, no line / with line | `(2 ran, ...)` / `(1 ran, ...)` | 2 / 2 (red) |
| AC-2 counter (a)-(d), unit-fail | `args:--coverage\|args:` | `args:\|args:--coverage` (red: order) |
| AC-2 `not run separately` count | 0 | 0 |
| AC-3 counter, five cases | `args:` | `args:` |
| AC-4 counter `--separately` | `args:\|args:--coverage` | empty, exit 2 (red) |
| AC-5 audit, 14 refusals + 9 operators + 2 real refusals + ghost | `1 1 1` (line, only FAIL, exit 1) | `0 0 0` |
| AC-5 valid controls (own, quotes, four real pairs) | exit 0 + detail line once | exit 0, detail 0 (red) |
| AC-6 `repeated-by` lines, no line | 0 | 0 |
| AC-7 control: `PASS unit` lines in the record | 0 | 0 |

**Deferred verifications, declined.** DV-1, DV-2 and DV-3 are all
**Owner: GATES**, and RED cannot run any of them: each mutates the branch
of `gates.sh` (or reads the audit of the real manifest) that C-2/C-4 add,
and that code does not exist yet. RED did not run them and claims none.

### GREEN: negative controls confirmed

GREEN by the `feature-developer` dispatch, 2026-12-02, resolved Opus 5.5
(`claude-opus-5-5`), no override. Each value below was measured against the
shipped `scripts/gates.sh` outside the suite, in a scratch copy of the
story's fixture (the same `c137.sh`, the same manifest lines, the scripts
copied from this worktree, `HARNESS_RUN_QUEUE=off`), and the suite run
(`gates: 1202 passed, 0 failed`) asserted the same values. No divergence from
the handoff's "Expected (GREEN)" column.

| Control | Expected (GREEN) | Measured in GREEN |
|---|---|---|
| AC-1 counter, no line | `args:\|args:--coverage` | `args:\|args:--coverage` |
| AC-1 counter, with the line | `args:--coverage` | `args:--coverage` |
| AC-1 `ran`, no line / with line | 2 / 1 | 2 / 1 (NRS line once) |
| AC-2 counter (a) fail, (b) noev, (c) low, (d) waiver, unit-fail | `args:--coverage\|args:` | `args:--coverage\|args:` in all five |
| AC-2 `not run separately` count | 0 | 0 in all five; (d) `KNOWN coverage` 1 |
| AC-3 counter, five cases | `args:` | `args:` in all five (`--gate unit`, `--skip coverage`, `--fast`+slow, ondemand, `--required`), `not run separately` 0 |
| AC-4 counter `--separately` | `args:\|args:--coverage` | `args:\|args:--coverage`, `(2 ran` |
| AC-5 audit, 14 refusals + 9 operators + 2 real refusals + ghost | `1 1 1` | the C-4 line, 1 FAIL, exit 1 in all 26 (the chain fixture also prints coverage's own valid `repeated-by: cov2` detail, as the handoff predicted) |
| AC-5 valid controls (own, quotes, four real pairs) | exit 0 + detail once | exit 0, 0 FAIL, detail 1 in all six |
| AC-6 `repeated-by` lines, no line / with line | 0 / 1 | 0 / 1 |
| AC-7 control: `PASS unit` lines in the record | 0 | 0 (measured by the suite's assertion only; not re-driven outside it, since it needs the story fixture and `check-boundaries.sh`) |

**C-8, the sigpipe pins.** Both texts are unchanged; both line numbers moved,
as C-8 planned: `BOOTSTRAPPED="$(grep` is now `scripts/gates.sh:103` (was
93; the header grew by ten lines), and `why="could not launch: $(` is now
`scripts/gates.sh:949` (was 801). GREEN did not pad the script. The
`sigpipe` suite fails only its freshness assertion, 90 passed, 1 failed:

    FAIL C-5 freshness: all twelve status-discarded lines are still where this suite says they are
         expected: 12 lines, none stale
         actual:   12 lines,
           scripts/gates.sh:93 no longer holds [BOOTSTRAPPED="$(grep] - it holds: # harness stays in coreutils.
           scripts/gates.sh:801 no longer holds [why="could not launch: $(] - it holds:       floor_broken="floor cannot be measured: $id is declared no-count ($nocountwhy)"

`bash scripts/check-sigpipe.sh` over the tree: 0 findings. The planned return
to RED changes `sigpipe.test.sh:583-584` to 103 and 949 and nothing else.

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

### R-1 (the sigpipe pins on gates.sh moved, as C-8 planned)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-03, upheld on an independent reading of `scripts/gates.sh` at 79e3723 against fee21c1 and main: the needles `BOOTSTRAPPED="$(grep` and `why="could not launch: $(` are absent at lines 93 and 801 (now a comment and a `floor_broken=` assignment) and each occurs exactly once in the file, at 103 and 949; both statements are byte-identical to RED and main (neither is an added or removed line in `git diff fee21c1 HEAD`), still assignments from a command substitution ending `| head -1`; the other ten C-5 pins are fresh and no other numeric pin in `sigpipe.test.sh` reads `gates.sh`; remedy as C-8 planned, 93 to 103 and 801 to 949 at `sigpipe.test.sh:583-584` and nothing else.

Which test: `.claude/tests/sigpipe.test.sh` lines 583-584, the C-5 table of status-discarded lines. GREEN grew `gates.sh`'s `--help` header (+10) and restructured the gate loop, so the two lines it pins by number moved, as Contract C-8 planned. Only the two numbers changed; no needle, assertion or expected value. Made by the orchestrator, as the two-number edit C-8 names.

**Watched red** (GREEN's tree, `bash scripts/selftest.sh sigpipe`):

```
    FAIL C-5 freshness: all twelve status-discarded lines are still where this suite says they are
         expected: 12 lines, none stale
         actual:   12 lines,
           scripts/gates.sh:93 no longer holds [BOOTSTRAPPED="$(grep] - it holds: # harness stays in coreutils.
           scripts/gates.sh:801 no longer holds [why="could not launch: $(] - it holds:       floor_broken="floor cannot be measured: $id is declared no-count ($nocountwhy)"
sigpipe: 90 passed, 1 failed
```

**The change, and green** (both C-5 assertions, freshness and "the guard reports none of them", pass; no FAIL under C-5):

```
-scripts/gates.sh:93:BOOTSTRAPPED="$(grep
-scripts/gates.sh:801:why="could not launch: $(
+scripts/gates.sh:103:BOOTSTRAPPED="$(grep
+scripts/gates.sh:949:why="could not launch: $(

  C-5: the twelve status-discarded lines in this tree are excluded by the rule, not by markers

  C-3: the heredoc rule, applied to this suite itself
sigpipe: 91 passed, 0 failed
1 harness suite(s) passed.
```

### R-2 (the hold-back was only tested in one manifest shape)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-03, diff review round 1, finding 1

Which tests: none was wrong. The gap was cases that did not exist. Every run
fixture in the HARNESS-137 block of `.claude/tests/gates.test.sh` was `unit`
directly above `coverage` with one valid `repeated-by | unit | coverage`
line. So four Contract behaviours of the hold-back (`scripts/gates.sh`
577-611) and of C-4 had no test that failed when they broke. The diff review
found this, and its concrete case was: drop the `case "$before_p "` guard and
`coverage` declared above `unit` fails with
`unit (declared in project.conf but never accounted for)`, while the suite
stays 1202/0.

What was added: one new describe, `HARNESS-137 C-1, C-2, C-4  the hold-back
in other manifest shapes (R-2)`, placed before AC-7. It reuses the block's
fixture (`c137.sh`, the `k137` invocation counter, `h137_conf`, `after137`,
`order137`) and adds one helper, `sum137`, which gives the ids of the summary
lines in order. It holds 21 assertions, all unconditional:

- **(a) `unit`, `lint`, `coverage`** (C-2: a gate declared between S and P,
  so the `hold_rest` branch runs with content). 5 assertions: the counter is
  exactly `args:--lint|args:--coverage`; the headers come in the order lint,
  coverage, unit; the summary ids are exactly `lint coverage unit`; the line
  directly after coverage's PASS line is unit's not-run-separately PASS line,
  whole; and `2 ran`, no `never accounted for`, exit 0.
- **(b) `coverage` declared above `unit`** (C-2: "when S is declared below P
  it keeps its place"). 5 assertions: the counter is `args:--coverage`; the
  summary ids are `coverage unit`; unit's not-run-separately line comes
  directly after coverage's PASS line; the line after unit's header is the
  note; and `1 ran`, no `never accounted for`, exit 0.
- **(c) `unit` and `u2` both repeated by `coverage`** (C-1: "one P may repeat
  several gates"; coverage's command is `c137.sh --u2 --coverage`, so it
  extends both). 7 assertions. Passing: the counter is `args:--u2 --coverage`;
  the summary ids are `coverage unit u2`; both not-run-separately lines appear
  whole, once each; the note follows u2's header; and `1 ran`, no
  `never accounted for`, exit 0. With coverage failing: the counter is
  `args:--u2 --coverage|args:|args:--u2`, there is one did-not-pass note for
  each of unit and u2, the summary ids are `coverage unit u2`, and the exit is 1.
- **(d) `--separately` with `repeated-by | unit | nope`** (C-4: "judged
  whenever S's gate line is reached, `--separately` included"). 4 assertions:
  the counter is `args:--coverage`, so unit's command is not run; the summary
  holds `FAIL         unit (repeated-by names no configured gate: nope)`
  whole and the exit is 1; the summary ids are `unit coverage`, in manifest
  order; and there is neither a `--separately:` line (no valid line) nor any
  `not run separately` text.

The needles are whole lines (`count_line`, `after137` against an exact
string), anchored regexes, or an exact counter or id list. The `gates` floor
went from 1202 to 1223 in both `.claude/tests/floors.conf` and
`.claude/tests/floors.test.sh`, with a dated comment in `floors.conf`.

**What earns them.** These assertions run against an implementation that
already exists, so they passed on arrival. I made four mutations, one per
case, each through `scripts/mutate.sh` against
`bash scripts/selftest.sh gates`. Each turned only its own case red, and the
restore was verified each time. Local paths have been removed from the output
below.

Mutation 1, the `case "$before_p "` guard (line 586), which defers every
valid S, even one declared below P. Case (b) goes red:

```
=== mutate: scripts/gates.sh (1 line(s) changed by s/case "$before_p " in/case " $rid " in/) ===
  586 -     case "$before_p " in *" $rid "*) DEFER="$DEFER$rid$TAB$RB_P$NL" ;; esac
  586 +     case " $rid " in *" $rid "*) DEFER="$DEFER$rid$TAB$RB_P$NL" ;; esac

  HARNESS-137 C-1, C-2, C-4  the hold-back in other manifest shapes (R-2)
    FAIL R-2 (b): directly after coverage's PASS line, exactly unit's not-run-separately PASS line
         expected: PASS         unit (not run separately: coverage repeats it and passed, observed 12, floor 10)
         actual:   FAIL         unit (declared in project.conf but never accounted for)
    FAIL R-2 (b): at unit's turn its header is followed directly by the note
         expected: not run separately: coverage repeats this command and passed
         actual:   
    FAIL R-2 (b): one gate ran, nothing is unaccounted for, exit 0
         expected: 1 0 0
         actual:   0 2 1

gates: 1220 passed, 3 failed
FAIL gates  did 1220 units of work, below the floor of 1223 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261203T054242Z.42773.bak) ===
  586:     case "$before_p " in *" $rid "*) DEFER="$DEFER$rid$TAB$RB_P$NL" ;; esac
```

Mutation 2, the `hold_rest` branch (line 607), so a held line is dropped at
any turn that is not its P's. Case (a) goes red:

```
=== mutate: scripts/gates.sh (1 line(s) changed by s/; else hold_rest="$hold_rest$hid$TAB$hline$NL"; fi/; fi/) ===
  607 -           if [ "$dp" = "$id" ]; then turn+=("$hline"); else hold_rest="$hold_rest$hid$TAB$hline$NL"; fi
  607 +           if [ "$dp" = "$id" ]; then turn+=("$hline"); fi

  HARNESS-137 C-1, C-2, C-4  the hold-back in other manifest shapes (R-2)
    FAIL R-2 (a): the headers run lint, coverage, then unit
         expected: yes
         actual:   no (=== gate: unit (required) === at 0)
    FAIL R-2 (a): directly after coverage's PASS line, exactly unit's not-run-separately PASS line
         expected: PASS         unit (not run separately: coverage repeats it and passed, observed 12, floor 10)
         actual:   FAIL         unit (declared in project.conf but never accounted for)
    FAIL R-2 (a): two gates ran, nothing is unaccounted for, exit 0
         expected: 1 0 0
         actual:   0 2 1

gates: 1220 passed, 3 failed
FAIL gates  did 1220 units of work, below the floor of 1223 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261203T060920Z.72572.bak) ===
  607:           if [ "$dp" = "$id" ]; then turn+=("$hline"); else hold_rest="$hold_rest$hid$TAB$hline$NL"; fi
```

Mutation 3, only the first held line released at P's turn (line 607). Case
(c) goes red:

```
=== mutate: scripts/gates.sh (1 line(s) changed by s/then turn+=("$hline");/then turn+=("$hline"); break;/) ===
  607 -           if [ "$dp" = "$id" ]; then turn+=("$hline"); else hold_rest="$hold_rest$hid$TAB$hline$NL"; fi
  607 +           if [ "$dp" = "$id" ]; then turn+=("$hline"); break; else hold_rest="$hold_rest$hid$TAB$hline$NL"; fi

  HARNESS-137 C-1, C-2, C-4  the hold-back in other manifest shapes (R-2)
    FAIL R-2 (c): unit's and u2's not-run-separately PASS lines, whole, once each
         expected: 1 1
         actual:   1 0
    FAIL R-2 (c): at u2's turn its header is followed directly by the note
         expected: not run separately: coverage repeats this command and passed
         actual:   
    FAIL R-2 (c): one gate ran, nothing is unaccounted for, exit 0
         expected: 1 0 0
         actual:   0 2 1
    FAIL R-2 (c, coverage failing): coverage's command, then unit's, then u2's
         expected: args:--u2 --coverage|args:|args:--u2
         actual:   args:--u2 --coverage|args:
    FAIL R-2 (c, coverage failing): one did-not-pass note for each, the summary coverage, unit, u2; exit 1
         expected: 1 1 coverage unit u2 1
         actual:   1 0 coverage unit u2 1

gates: 1218 passed, 5 failed
FAIL gates  did 1218 units of work, below the floor of 1223 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261203T064627Z.102353.bak) ===
  607:           if [ "$dp" = "$id" ]; then turn+=("$hline"); else hold_rest="$hold_rest$hid$TAB$hline$NL"; fi
```

Mutation 4, the refusal skipped under `--separately` (line 857). Case (d)
goes red:

```
=== mutate: scripts/gates.sh (1 line(s) changed by s/^  if \[ -n "$RB_WHY" \]; then$/  if [ -n "$RB_WHY" ] \&\& [ "$SEPARATELY" = 0 ]; then/) ===
  857 -   if [ -n "$RB_WHY" ]; then
  857 +   if [ -n "$RB_WHY" ] && [ "$SEPARATELY" = 0 ]; then

  HARNESS-137 C-1, C-2, C-4  the hold-back in other manifest shapes (R-2)
    FAIL R-2 (d, --separately, an invalid line): unit's command is not run; coverage's is
         expected: args:--coverage
         actual:   args:|args:--coverage
    FAIL R-2 (d): the summary holds FAIL unit (repeated-by names no configured gate: nope), whole line; exit 1
         expected: 1 1
         actual:   0 0

gates: 1221 passed, 2 failed
FAIL gates  did 1221 units of work, below the floor of 1223 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.

=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/scripts_gates.sh.20261203T072728Z.138822.bak) ===
  857:   if [ -n "$RB_WHY" ]; then
```

`bash scripts/mutate.sh --check` afterwards:
`mutate: no stranded mutation; nothing of a previous run is in the tree.`

**Green on the unmutated tree**
(`bash scripts/attest.sh -- bash scripts/selftest.sh gates`, Windows host,
local):

```
  HARNESS-137 C-1, C-2, C-4  the hold-back in other manifest shapes (R-2)

  HARNESS-137 AC-7  the record of a not-run-separately PASS satisfies a story's required_gates

  HARNESS-137 AC-8  the line is documented where a reader looks for it

gates: 1223 passed, 0 failed

assertion floors: all 1 suite(s) met their declared floor (1223 assertions executed, 1223 declared).
1 harness suite(s) passed.
```

The stderr line `gates.test.sh: line 4599: .../c137.count: No such file or
directory` printed during AC-5 is not new. It comes from the existing `'*'`
branch of `fail137` reading a counter file that no invocation created. It
appears in every run, mutated or not, and asserts nothing.

GREEN expected a no-op: no source change.

## Diff review

### Round 1 (2026-12-03)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. No file was changed; the worktree was clean at 65ea8ad.

What this change does: a `repeated-by | S | P` line in `project.conf` tells `gates.sh` that gate P's command is gate S's command with more arguments. In a run holding both, S's turn moves to directly after P's; if P ran and passed, S is reported `PASS ... (not run separately: ...)` with P's count and its command is not run; otherwise S runs its own command as before. `--separately` turns that off, and `--audit` and a run refuse a line the manifest cannot support.

What was checked, with no finding:

- **The whole diff of `scripts/gates.sh` against Contract C-1 to C-8:** the parse, `rb_judge` (the ten reasons, in order), the hold-back of S's line, the not-run branch, the `did not pass` note, `--list`, `--audit`, `--separately` and the `--help` range (`2,69p` ends on the header's last line).
- **Seventeen manifests through a scratch copy of the fixture** (queue off, nothing recorded), all as the Contract says: a gate between S and P; S declared below P; two gates repeated by one P, passing and failing; a CRLF manifest; indented lines; no spaces round the bars; P blocked (exit 127), P optional and failing, P refused by the manifest itself (S then runs its own command); P `no-count`; a duplicated P line; S optional with a waiver; `--fast`, `--skip unit`, `--required`; `--separately` with an invalid line; a ghost first id in a run.
- **A held gate cannot vanish silently:** a held line never released trips the existing "declared in project.conf but never accounted for" check.
- **Readers of what changed:** `check-boundaries.sh:560` matches the new `PASS` line; nothing else in `scripts/`, `.claude/hooks/`, the commands or the agents parses a summary line's duration or the gate logs. `run-lock.sh` treats `gates.sh --separately` as a full run (queues, stamps `FULL=yes`). The only other list of manifest kinds is `selftest.sh`'s, for `floors.conf`, a different file.
- **The prose** in `project.conf`, `SKILL.md`, `configuring.md` and the `gates.sh` header matches the code.
- **Pins and floors:** `gates.sh:103` and `:949` hold the two pinned shapes; `gates` is 1202 in both floor copies.
- **Quick checks:** `bash -n scripts/gates.sh` clean, `check-sigpipe.sh` exits 0, `gates.sh --audit` passes on the real manifest.
- **Records:** `attest.sh check -- bash scripts/gates.sh` is `fresh`, exit 0. The `selftest.sh gates` record is exit 0 but `stale` by tree; `scripts/` and `gates.test.sh` have no diff since the commit it ran on (79e3723).

**Should fix:**

1. **The hold-back is only ever tested with `unit` directly above `coverage` and one pair** (`scripts/gates.sh:577-611`, `.claude/tests/gates.test.sh` HARNESS-137 block)
   - **What this is:** the code that holds S's manifest line back, takes it after P's, and decides which gates to hold at all.
   - **Problem:** every run fixture is `unit`, then `coverage`, one valid line. Four Contract behaviours have no test that fails when they break: a gate between S and P (the `hold_rest` branch never executes with content); S declared below P "keeps its place" (C-2); one P repeating two gates (C-1); an invalid line still refused under `--separately` (C-4). Concrete case: drop the `case "$before_p "` guard at line 586, and a manifest with `coverage` above `unit` fails with `unit (declared in project.conf but never accounted for)` while the suite stays 1202/0.
   - **Fix:** in `.claude/tests/gates.test.sh`, four run cases in the HARNESS-137 block, each pinning the invocation counter and the summary order: `unit`, `lint`, `coverage`; `coverage`, then `unit`; `unit` and `u2` both repeated by `coverage`; `--separately` with `repeated-by | unit | nope`. Raise the `gates` floor in `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` by the count added. Earn them with one `mutate.sh` mutation of line 586 or of the `hold_rest` line.
   - **If we skip it:** all four behave correctly today (the reviewer ran each). A later edit to the hold-back could break any manifest not exactly the fixture's shape, seen first in a consumer's gate run, as a loud FAIL rather than a false pass.
   - **Route:** RED

Not checked: no suite and no full gate run (barred for this dispatch), so "the suite stays green" rests on reading every manifest the tests build, not on a run. `check-grep-count.sh` had not finished when the report was written. The nested-quote expansion at `gates.sh:585` was exercised on this machine's bash only, not bash 3.2. No consumer manifest was read.

Verdict: Ship.

Route labels checked by the orchestrator: `.claude/tests/gates.test.sh`, `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` classify `harness`; the label can be followed.


### Round 2 (2026-12-03)

Fresh `lead-po` on the DIFF-REVIEW row: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override reported. No file was changed; the worktree was clean at 3ac30e0, story in GATES. A built-in permission check refused one command, which ran the new describe's cases against a scratch copy of the fixture with mutations applied to the copy only; the reviewer stopped there, so the four R-2 mutations were checked by a hand trace, not re-run.

Scope: `git diff a10020d HEAD` (return R-2).

**Round-1 findings:** finding 1 resolved: all four shapes it named now have a case pinning the invocation counter and the summary order, and the floor was raised in both copies.

What was checked, with no finding:

- **Scope.** Only `gates.test.sh` (+80, nothing removed), `floors.conf`, `floors.test.sh` and the story changed; `scripts/` is byte-identical, so GREEN was the no-op the record says.
- **Floor arithmetic.** Exactly 21 unconditional `assert_eq` lines (5 + 5 + 7 + 4); 1202 + 21 = 1223 in `floors.conf:50` and `floors.test.sh:152`; the recorded run shows `gates: 1223 passed, 0 failed`, `1223 assertions executed, 1223 declared`.
- **Needles.** Every positive needle is a whole line (`count_line`, `grep -cxF`), a regex anchored both ends, or an exact compare of the counter (`k137`) or summary id list (`sum137`); none passes on empty output. The three zero-match needles share each case with an assertion on the same `$out` that cannot pass on empty.
- **`sum137`** reads summary lines only; a `never accounted for` FAIL line also yields its id, which is why order assertions stay green under mutations 1-3, as pasted; neighbouring assertions catch those mutations.
- **Fixtures against the Contract.** (a) C-2's gate between S and P; (b) C-2's "keeps its place"; (c) C-1's one P repeating several gates, both lines valid under C-4 rules 7, 9, 10; (d) C-4 reason 3, pinned text byte for byte; the no-`--separately:` control matches C-5.
- **Each pasted mutation, traced by hand through `scripts/gates.sh:577-611` and `:856-864`:** the failure counts (3, 3, 5, 2) match the trace.
- **The R-2 record:** its own Adjudicated line, each red in a fenced block with the verified-restore line, no local paths or addresses.
- **Records:** `attest.sh check` for `selftest.sh gates` and for `gates.sh` both `fresh`, exit 0.

No findings.

Not checked: the four mutations and the green run were not reproduced by execution (the refused command above); "each mutation turns its case red" rests on the hand trace agreeing with the pasted output. No suite, full gate run or `check-boundaries.sh`. The third and fourth assertions of case (d) stay green under mutation 4, so no pasted mutation earns them; they are a manifest-order pin and a control, within the per-story budget of one mutation per case.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-03T08:16:54Z
    commit: 758f140
    tree:   c344b3b7cf909ab27fed3bc2f5148ca0e071daf5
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


- Planned 2026-11-29 by a `lead-po` dispatch on the PLANNED row, `fable`
  (resolved `claude-fable-5-2`), from audit `runtime-cut-2026-11-25`, CI-5,
  after the user's decision to plan it. The planner read `scripts/gates.sh`,
  `scripts/check-boundaries.sh` and the four consumers' `project.conf` and
  `gates.yml`, and read CI timings with `gh` (C-10). It ran no gate and no
  suite, here or in any consumer.
- PO decisions, returned to the user with the recommendation taken here:
  1. *Where the cut lives.* A `project.conf` line that `gates.sh` checks and
     acts on (this story), not a CI-only skip and not each consumer deleting
     its `unit` gate. Reason: it cuts local full runs as well as CI, where
     manga-translator loses about 14 minutes a run; the `unit` gate keeps its
     name, its place in the record and its own run on failure; and the claim
     is checked instead of trusted.
  2. *What happens when the repeating gate fails.* The repeated gate then
     runs its own command. A green run costs nothing extra, and
     "`coverage` failed, `unit` passed", the only divergence the projects
     have recorded, is still shown.
  3. *No approval is required to add the line.* `check-boundaries.sh` does
     not treat an added `repeated-by` line as a loosened gate. Reason: the
     line cannot turn a failing run green (a failing P sends S to its own
     run, and C-4 refuses a P that is not S's command with more arguments),
     and requiring approval would add a second script and suite to this
     story. If the user wants it guarded like `slow` on a required gate, that
     is a small follow-up in `project_conf_loosenings`.
  4. *The name.* `repeated-by`, and `--separately` for the run that ignores
     it. Plain words for what the audit and the request called "subsumed".
- Questions for the user, to settle before RED:
  1. Is decision 3 acceptable, or should adding the line in a GREEN or GATES
     commit need a `## Suppressions` approval (a follow-up story)?
  2. Should each adopting project get a weekly scheduled
     `bash scripts/gates.sh --separately`, so the uninstrumented run is still
     sampled on CI? Recommended: yes, in the adoption follow-ups. It costs
     one `unit` run a week per project.
  3. manga-translator's CI: drop the `unit` job, or keep it and run it only
     when the `coverage` job fails? That is the adoption follow-up's
     question; it is listed here so it is not lost.
- The saving is not an acceptance criterion in seconds, because this
  repository has no configured gate to time. AC-1 is the measurable form:
  the command runs once where it ran twice. C-10's figures are re-measured
  by each adoption follow-up on its own CI.

- **User decisions, 2026-11-29** (on the planner's three questions, answered "Yes, all three"):
  1. Adding a `repeated-by` line needs no `## Suppressions` approval; `check-boundaries.sh` is not changed (PO decision 3 stands).
  2. Each adopting project's follow-up adds a weekly scheduled `bash scripts/gates.sh --separately` on CI, so the uninstrumented run is still sampled.
  3. manga-translator's separate `unit` CI job is decided in that project's adoption follow-up (drop it, or run it only when the `coverage` job fails); the user did not pick between the two.
- **GREEN verified (orchestrator, 2026-12-02).** Checked with `attest.sh check`, not re-run: `bash scripts/selftest.sh gates` `ok`, `exit: 0` (1202/0); `floors`, `grep-count`, `shipped-docs` and `attest` `ok`, `exit: 0`; the closing `bash scripts/gates.sh` `ok`, `exit: 0`, `All required gates passed (0 ran, 7 unconfigured, 0 known)`, stamp `TREE=` equal to `## Gate results`' `tree:` (`0f0dfeb0`). No test file changed (`git diff --cached -- .claude/tests/` empty). `selftest.sh sigpipe` is `exit: 1` (90/1) on its freshness pin only, the failure C-8 plans: the pinned lines are now `scripts/gates.sh:103` and `:949`. Next: the planned return to RED for that pin.
- **GREEN after R-1 (orchestrator, 2026-12-03): a verified no-op.** R-1 changed two numbers in `sigpipe.test.sh` only (`git diff --quiet` over `scripts/`, `.claude/hooks/`, `.claude/skills/`, `.claude/harness/`). `bash scripts/selftest.sh sigpipe` through `attest.sh`: `ok`, `exit: 0`, 91/0. GREEN's `gates` record stands (only a test outside `gates.test.sh` changed); GATES checks the full gates record per its step 4 and re-runs it if not `fresh`.

**GATES (2026-12-03, orchestrator).** DV-1, DV-2 and DV-3 run through
`mutate.sh` and pasted above, each as its block predicted, each restore
verified, `mutate.sh --check` clean. VERSION 153 → 154. The full gates were
run by the orchestrator directly through `attest.sh` rather than dispatched,
because in this repository they are vacuous (0 ran, 7 unconfigured, 3 s):
`attest.sh check` answers `fresh`, `exit: 0`, and the stamp's `TREE=` equals
`## Gate results` `tree:` (c43565953f75f5b2095a0144cfd7a5825464e075),
`result: pass`.

**GREEN after R-2 (2026-12-03, orchestrator): a no-op, verified.** R-2 added
tests only; `git diff HEAD~1 -- scripts/ .claude/harness/project.conf` is empty,
and `attest.sh check -- bash scripts/selftest.sh gates` answers `fresh`, exit 0,
`gates: 1223 passed, 0 failed` on this tree.

**Self-test (2026-12-03).** `selftest-needed.sh` answered `run` (9 harness
paths). `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` was run through
`attest.sh` by a `feature-developer` dispatch: 25 of 38 suites selected
(`selftest` not selected, fixture-only), all passed, `gates: 1223 passed, 0
failed`, `assertion floors: all 25 suite(s) met their declared floor (5607
assertions executed, 5606 declared)`, 2332 s, no queue wait. The orchestrator's
`attest.sh check` answers `fresh`, exit 0.

**Merged (2026-12-03).** PR 225 merged as 727f357. CI on dbf4709:
boundaries https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47073833243 (success),
gates https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/47073833229 (success).
