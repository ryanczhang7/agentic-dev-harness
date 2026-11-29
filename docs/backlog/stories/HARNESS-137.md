---
id: HARNESS-137
title: A gate whose tests another gate already ran is not run again when that gate passed
slug: a-gate-whose-tests-another-gate-already
epic: 
type: feature
status: todo
phase: PLANNED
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

**DV-2. Earning what passes on arrival: S still runs when P did not pass or
did not run.** In RED the `repeated-by` kind is unknown and dropped, so S
always runs, and the assertions of AC-2 and AC-3 that say "S's own command
ran" pass before any code exists. With C-2's condition on P forced true, so
that S is reported as not run separately whatever P did, AC-2's second
counter entry and AC-3's `--gate unit` case must go red. One mutation earns
both groups, against `bash scripts/selftest.sh gates`. **Owner: GATES.**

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
