---
id: HARNESS-143
title: The gates suite stops pinning a consumer's project.conf prose
slug: the-gates-suite-stops-pinning-a-consumer
epic: 
type: fix
status: in-review
phase: REVIEW
branch: story/HARNESS-143-gates-suite-reads-template-only
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/tests/gates.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gates and floors suites, which CI runs in full on the PR
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

One assertion of `.claude/tests/gates.test.sh` reads the comments of the real
`.claude/harness/project.conf`, and fails in every consuming project that
refreshes past release 137. It is HARNESS-137's AC-8 (a), lines 5030 to 5033
at `c159425`:

    PC137="$REPO_ROOT/.claude/harness/project.conf"
    ( cd "$REPO_ROOT" && bash scripts/gates.sh --audit >/dev/null 2>&1 ); ra=$?
    assert_eq "AC-8 (a): project.conf has the # Format:  repeated-by comment line, and --audit still exits 0 on it" "1 0" \
      "$(tr -d '\r' < "$PC137" | awk 'index($0, "# Format:  repeated-by | <gate id> | <gate id that repeats it>") == 1 { n++ } END { print n + 0 }') $ra"

Here `project.conf` is the template and carries that comment (line 151). In a
consuming project the file is the project's own: `scripts/refresh-harness.sh`
leaves it untouched (header lines 29 to 30, and the `LEFT untouched
(project-owned)` line it prints, line 512). So a consumer gets the new suite
and not the comment, and the count is 0.

**Field evidence, 2026-12-07.** clean_calendar PR #131, a refresh from release
130 to 161: `gates: 1231 passed, 1 failed`, `1 of 38 harness suite(s) FAILED`,
run https://github.com/ryanczhang7/clean_calendar/actions/runs/47870243172.
It was patched downstream by pasting the comment block into that project's
`project.conf`. Re-measured for this story on `c159425`, Windows host: the
assertion's own `awk` prints `0` on a three-line consumer manifest
(`BOOTSTRAPPED=yes`, one gate, its evidence line) and `1` on this
repository's `project.conf`, so the value there is `0 0` against `1 0`.

**The rule it breaks is already written down**, in the same file, lines 3816
to 3826 (HARNESS-070, HARNESS-099): a suite may read the real tree, but an
assertion over a file `refresh-harness.sh` LEAVES (`project.conf`,
`project-floors.conf`, `project-*.test.sh`) must execute the same number of
assertions whatever that file says, and may not be about the template's text
when the file is not the template. "Is this the template" is decided as
`scripts/gates.sh` reads `BOOTSTRAPPED`: the first `^BOOTSTRAPPED=` line, the
text after `=`, all whitespace removed, empty meaning no. Every real project
sets `yes`; the template never does. `ship69` (lines 3897 to 3918) is the
worked precedent, with its two paths' counts pinned on fixtures (lines 3941
to 3944). HARNESS-137 added AC-8 (a) after that rule existed and did not
follow it. This story makes it follow it, and changes nothing a gate or a
script does.

**The sweep for the same defect elsewhere** (`grep` over `.claude/tests/*.sh`
for a real-tree read of `project.conf`, `project-floors.conf`, `paths.conf`,
`CLAUDE.md`, `docs/`, `.gitignore` and `.github/workflows`, spelled
`$REPO_ROOT/`, `${REPO_ROOT}/` or `cd "$REPO_ROOT" &&`, 2026-12-07):

- `gates.test.sh:3827`, `SHIP69`: obeys the rule since HARNESS-099.
- `gates.test.sh:1304`, `--audit` run in the real tree: three assertions on
  either kind of tree, about the audit's verdict and not the file's prose.
- `_lib.sh:123` and `lib.test.sh:1208` copy `paths.conf` into a fixture; no
  assertion on its text.
- `ci-local.test.sh:17` reads `.github/workflows` by design: it derives the
  step list from the project's own workflows.
- `CLAUDE.md` prose is pinned in three places, listed under Out of scope.
  Same class of hazard, no failure seen, not this story.

`scripts/selftest-needed.sh`'s `SCANS` table (line 203) has no `gates` row,
and that is right by the table's own definition: it lists suites that read
the tree by glob, which the name-matching rule cannot see. `gates.test.sh`
names `project.conf` literally, so a change to it already selects `gates`.
What missed this was a refresh checklist kept outside the repository, not
the selection.

**The gate that judges it.** No gate in `project.conf` is configured in this
repository. The artifact is judged by `bash scripts/selftest.sh gates`, and
the floor by `bash scripts/selftest.sh floors`, both of which CI runs with
every other suite on the PR; `required_gates` is empty for that reason, as it
was for HARNESS-142.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->

**The check** below means HARNESS-137's AC-8 (a) assertion in
`.claude/tests/gates.test.sh`. **Template** and **bootstrapped** are the two
readings of a `project.conf`'s `BOOTSTRAPPED` line, decided as `gates.sh`
decides it (Contract C-1). **The format line** is a line beginning
`# Format:  repeated-by | <gate id> | <gate id that repeats it>`.

- **AC-1** — Given a bootstrapped `project.conf` shaped like a consumer's
  (`BOOTSTRAPPED=yes`, one configured gate with its evidence line, and no
  format line), when the check runs over it with an audit that exited 0,
  then (a) it passes, and what it compared holds no count of comment lines;
  (b) given the same file and an audit that exited 1, the value it compares
  is not the passing one; and (c) a file whose line is `BOOTSTRAPPED=  yes  `
  is read as bootstrapped.
  *Control:* with the path decision removed, so that every file is read as
  the template, (a) fails with `0 0` where `1 0` is expected: the failure
  clean_calendar saw. Deferred verifications DV-1.
  *Judged by:* `bash scripts/selftest.sh gates`.
- **AC-2** — Given a template `project.conf`, when the check runs over it,
  then it is the check HARNESS-137 wrote: it passes when the format line is
  there exactly once and the audit exited 0, and a template without the
  format line gives `0 0`, which is not the passing value. On this
  repository's own `project.conf` the check still runs on the template path
  and passes.
  *Control:* with the format line deleted from this repository's real
  `project.conf`, the real-tree assertion goes red with `0 0`. Deferred
  verifications DV-2.
  *Judged by:* `bash scripts/selftest.sh gates`.
- **AC-3** — Given either kind of `project.conf`, when the check runs over
  it, then it executes exactly one assertion, so the `gates` suite executes
  the same number of assertions in the template and in a consumer. Both
  counts are pinned on fixtures, so both paths execute in every tree
  whichever one the real file takes. The `gates` floor is that number, in
  `.claude/tests/floors.conf` and `.claude/tests/floors.test.sh` alike
  (Contract C-4).
  *Judged by:* `bash scripts/selftest.sh gates` and
  `bash scripts/selftest.sh floors`.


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

**Writes:** `.claude/tests/gates.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

**C-1. Three functions, in `.claude/tests/gates.test.sh`. RED writes them.**
They go in the describe `"HARNESS-137 AC-8  the line is documented where a
reader looks for it"`, in place of lines 5030 to 5033 at `c159425`. The
header comment above them says why, in the words of the rule at lines 3816
to 3826, and names this story.

- `path143 <conf>` prints `bootstrapped` or `template` and nothing else. The
  reading is `ship69`'s, lines 3905 to 3906: `tr -d '\r'`, the first line
  matching `^BOOTSTRAPPED=`, the text after the first `=`, all whitespace
  removed, empty meaning `no`; `yes` is bootstrapped and anything else is
  the template. The decision is ONE line, written exactly so, because DV-1's
  expression matches it:

      if [ "$_b" = yes ]; then printf bootstrapped; else printf template; fi

- `obs143 <conf> <audit exit status>` prints the value the check compares,
  and asserts nothing. Template: `<n> <status>`, where `<n>` is today's
  count, unchanged: lines of `<conf>`, CRs removed, that BEGIN with the
  format line's text (`awk`, `index(...) == 1`). Bootstrapped: `<status>`
  alone, and `<conf>` is not read past the `BOOTSTRAPPED` line's decision:
  no comment of a consumer's file is counted, matched or printed.
- `doc143 <label> <conf> <audit exit status>` executes EXACTLY ONE
  `assert_eq` on either path and leaves the path in `DOC143_PATH`. Template:
  expected `1 0`. Bootstrapped: expected `0`. Actual is `obs143`'s output.
  Titles start `AC-8 (a)${label:+ (<label>)}:`. With an empty label on the
  template path the title is today's, byte for byte: `AC-8 (a): project.conf
  has the # Format:  repeated-by comment line, and --audit still exits 0 on
  it`. The bootstrapped title says what is checked there and why nothing
  else is: `--audit` exits 0 on this project's own `project.conf`, whose
  comments are the project's.

**What each number means.** `1` is "the format line is there once": 0 is a
template that lost its documentation, 2 a pasted duplicate. The `0` beside
it, and the lone `0` of the bootstrapped path, is the exit status of
`gates.sh --audit`: the manifest has no problem. `0 0` is therefore "no
format line, audit clean", the value a consumer produced before this story.

**C-2. The real-tree call.** One `--audit` in the real tree, as today, and
one call: `doc143 "" "$PC137" "$ra"`. Nothing else reads `$PC137`. On this
repository it takes the template path and passes with `1 0`; in a consumer
it takes the bootstrapped path and passes when that project's audit does.

**C-3. The fixture assertions. RED writes them, directly after the
real-tree call and before `CFG137=`.** Three manifests, written with
`printf` into a directory under an existing fixture's `.claude/state`
(`$M69` or `$S137`; RED chooses), so no new fixture tree and no change to
the `trap`:

- **consumer**: `BOOTSTRAPPED=yes`, `gate | unit | required | . | printf ok`,
  `evidence | unit | -`. No format line.
- **template with the line**: the format line, then `BOOTSTRAPPED=no`.
- **template without the line**: `BOOTSTRAPPED=no` and one unrelated comment.

`$M69/ws.conf` (`BOOTSTRAPPED=  yes  `, line 3937) is reused as it is.

**The audit is not run on the fixtures.** The exit status is an argument, a
literal `0` or `1`. What is under test is the path decision and the read of
the comments; `--audit` over fixture manifests, bootstrapped ones included,
is already held by the HARNESS-080 and AC-7 assertions at lines 3966 to
3978. The consumer manifest still carries a real gate so that the fixture
is the shape that failed in the field and not a one-line stand-in.

Seven assertions, all unconditional, names starting `HARNESS-143 AC-<n>`
except the two `doc143` executes itself:

| # | What runs | Expected | AC |
|---|---|---|---|
| 1 | `doc143 consumer-fixture <consumer> 0` (its own one assertion) | passes: `0` against `0` | AC-1 (a) |
| 2 | `_pass + _fail` after minus before call 1, and `$DOC143_PATH`, as one value | `1 bootstrapped` | AC-3, AC-1 (a) |
| 3 | `doc143 template-fixture <template with the line> 0` (its own one assertion) | passes: `1 0` against `1 0` | AC-2 |
| 4 | the same count and path for call 3 | `1 template` | AC-3 |
| 5 | `obs143 <template without the line> 0` | `0 0` | AC-2 |
| 6 | `obs143 <consumer> 1` | `1` | AC-1 (b) |
| 7 | `path143 "$M69/ws.conf"` | `bootstrapped` | AC-1 (c) |

Rows 5 and 6 are why `obs143` exists apart from `doc143`: they are controls
on values that must NOT pass, and reading the value lets the suite assert
that without registering a failure. Row 5 shows the template path was not
made vacuous; row 6 shows the bootstrapped path still reports a failing
audit.

**C-4. The floor. RED writes it.** `gates` goes from 1223 to 1230 (the
seven of C-3; the real-tree assertion is replaced one for one) in
`.claude/tests/floors.conf` line 50 (`floor | gates         | 1223`) and
`.claude/tests/floors.test.sh` line 152 (`gates 1223`), with a dated comment
at the end of `floors.conf` as HARNESS-142 left its own. 1223 is the floor
on `main` and the count HARNESS-137's last recorded run executed
(`gates: 1223 passed, 0 failed`, 2026-12-03); it was not re-measured at
PLANNED, so RED measures it and, if the tree executes a different number
before its change, says so and raises the floor by seven from what it
measured. Expected at the end of RED: `gates: 1230 passed, 0 failed`. No
other floor moves.

**C-5. Which phase writes what, and what is red.** Every path in
`**Writes:**` classifies as `harness` (`bash scripts/classify.sh`,
2026-12-07), so the lock permits each in every phase and the roles decide:

- **RED, Test Developer:** `gates.test.sh`, both floor files. That is the
  whole fix, because the defect is in a suite.
- **GREEN, Feature Developer:** `.claude/harness/VERSION` and nothing else.
  It is `161 (2026-12-07)` on `main` at `c159425`; it becomes one above
  whatever `main` holds when the PR merges, with the real date of the bump:
  `162 (<date>)` if nothing lands first. Re-read it at GREEN and again if
  `main` is merged in before REVIEW.
- **Nothing in this story is red on the template by itself.** The defect
  only shows in a tree this repository is not, so every new assertion passes
  on arrival and the suite ends RED green. The red the law asks for is
  DV-1's: the path decision removed, which is the suite as it stands today,
  seen failing on the consumer fixture. RED does not leave RED without it
  pasted.
- No source file changes, so `check-boundaries.sh` block 3a counts none and
  no `## Scaffold inventory` is owed. No gate, command or evidence line
  changes, so `## Gate probes` owes nothing; DV-2 holds the real-tree probe.

**C-6. A measurement RED may read out rather than repeat** (PLANNED,
2026-12-07, `c159425`, Windows host, through `scripts/mutate.sh`, restore
verified): this repository's `project.conf` with `BOOTSTRAPPED=yes` and the
format line deleted does not audit clean, because the template configures
no gate.

    $ bash scripts/mutate.sh .claude/harness/project.conf 's/^BOOTSTRAPPED=no$/BOOTSTRAPPED=yes/;/^# Format:  repeated-by /d' -- bash scripts/gates.sh --audit
    FAIL lint         no command
    FAIL typecheck    no command
    FAIL unit         no command
    FAIL coverage     no command
    FAIL build        no command
    5 manifest problem(s).
    === mutate: command exited 1; restored (verified byte-for-byte ...) ===

So the real tree cannot be turned into a passing consumer by a mutation: the
bootstrapped path would read `1` against `0`, and `ship69` and the audit
trio would move with it. The consumer shape is the fixture's job (C-3), and
the real-tree probe is the template path's (DV-2).

**C-7. The oracle partition.** All three criteria are **mechanical**: a
word, a value of one or two fields, a count of assertions. Pin them exactly
as C-1 to C-4 say; there is no metric to invent and nothing to calibrate.

**C-8. No new dependency, and no export changes.** bash, awk, grep and
coreutils (`rules.md`, "Portability"). The new code is read by
`check-sigpipe.sh` and `check-grep-count.sh` like every other shell file.
No existing function's signature changes: `ship69` and its helpers are not
touched, so there is no caller list.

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
runs and takes no more: the "defect put back", which also earns the
assertions that pass on arrival (all of them, C-5), and one probe against a
real line of the tree, because the check is a rule over a real file.

**DV-1. The path decision removed.** With `path143` made to answer
`template` for every file, which is the check as it stood before this story,
the consumer fixture **must** go red. Exactly four assertions fail and no
other: C-3 row 1 with `0 0` where `1 0` is expected (the field failure), row
2 with `1 template`, row 6 with `0 1`, row 7 with `template`. Expected count
line: `gates: 1226 passed, 4 failed`. The run, verbatim, is
`bash scripts/mutate.sh .claude/tests/gates.test.sh 's/then printf bootstrapped; else printf template/then printf template; else printf template/' -- bash scripts/selftest.sh gates`.

The expression must change exactly one line, the one C-1 fixes; if RED
amends that line it amends this expression with it. `gates.test.sh` is a
test file, which RED may write anyway, but the mutation still goes through
`mutate.sh`: it restores the file and proves it. This can run in RED, since
RED writes the code it mutates; it is recorded here because this is the
section whose pasted result `check-boundaries.sh` demands. Pasted under
this entry: the `=== mutate:` header with the changed line, the four `FAIL`
lines with expected and actual, the count line and the restore line, in a
fenced block. If the run shows anything else, RED stops and reports it
rather than adjusting an assertion. **Owner: RED.**

Result, RED, 2026-12-07, Windows host, local, in `D:/adh-HARNESS-143`
(filtered to the `=== mutate`, `FAIL`, expected/actual and count lines).
As predicted: exactly the four, and the restore verified.

```
=== mutate: .claude/tests/gates.test.sh (1 line(s) changed by s/then printf bootstrapped; else printf template/then printf template; else printf template/) ===
=== mutate: running bash scripts/selftest.sh gates ===
    FAIL AC-8 (a) (consumer-fixture): project.conf has the # Format:  repeated-by comment line, and --audit still exits 0 on it
         expected: 1 0
         actual:   0 0
    FAIL HARNESS-143 AC-3: a consumer's project.conf takes the bootstrapped path and (a) executes exactly one assertion there
         expected: 1 bootstrapped
         actual:   1 template
    FAIL HARNESS-143 AC-1 (b): a consumer whose audit exited 1 reads 1, which is not the passing value
         expected: 1
         actual:   0 1
    FAIL HARNESS-143 AC-1 (c): BOOTSTRAPPED=  yes  , read as gates.sh reads it, is bootstrapped
         expected: bootstrapped
         actual:   template
gates: 1226 passed, 4 failed
FAIL gates  did 1226 units of work, below the floor of 1230 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-143/.claude/state/mutations/.claude_tests_gates.test.sh.20261207T172906Z.162827.bak) ===
```

**DV-2. The format line deleted from the real `project.conf`.** With line
151 of this repository's `.claude/harness/project.conf` deleted, the
real-tree assertion (C-2) **must** go red with `0 0` where `1 0` is
expected, on the template path, and no other assertion of the suite may.
Expected count line: `gates: 1229 passed, 1 failed`. The run, verbatim, is
`bash scripts/mutate.sh .claude/harness/project.conf '/^# Format:  repeated-by /d' -- bash scripts/selftest.sh gates`.

It shows the check still bites on the tree it is pointed at, after being
taught to stand down in a consumer. The other direction, the real file made
bootstrapped, cannot pass on this tree (C-6) and is the consumer fixture's
to show (DV-1). Pasted under this entry: the `=== mutate:` header, the
`FAIL` line with expected and actual, the count line and the restore line,
in a fenced block. If a second assertion goes red, RED reports which and
does not touch it. **Owner: RED.**

Result, RED, 2026-12-07, same host and tree. As predicted: the real-tree
assertion alone, and the restore verified; `mutate.sh --check` clean after
both runs (`mutate: no stranded mutation; nothing of a previous run is in
the tree.`).

```
=== mutate: .claude/harness/project.conf (1 line(s) changed by /^# Format:  repeated-by /d) ===
=== mutate: running bash scripts/selftest.sh gates ===
    FAIL AC-8 (a): project.conf has the # Format:  repeated-by comment line, and --audit still exits 0 on it
         expected: 1 0
         actual:   0 0
gates: 1229 passed, 1 failed
FAIL gates  did 1229 units of work, below the floor of 1230 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-143/.claude/state/mutations/.claude_harness_project.conf.20261207T173849Z.224923.bak) ===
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

Planned by `bash scripts/plan.sh write HARNESS-143` from `.claude/harness/models.conf`.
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

- PLANNED: lead-po, resolved `claude-fable-5-2` (Fable 5.2), as planned.
- RED: test-developer, resolved `claude-opus-5-5` (Opus 5.5), as planned. It
  wrote the block and checked it in a scratch driver, but the app refused its
  writes under `.claude/` in the shared main checkout (a side session may not
  edit another session's `.claude`). The story moved to the worktree
  `D:/adh-HARNESS-143`; the orchestrator (Opus 5.5) applied the agent's block
  verbatim, the floor change, and ran the suite and DV-1/DV-2 there.
- GREEN: done inline by the orchestrator (Opus 5.5, `claude-opus-5-5`), not a
  feature-developer dispatch: the whole of GREEN is the one-line VERSION bump
  161 -> 162 (C-5), re-read from origin/main first. Full gates.sh recorded.
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **`CLAUDE.md` prose pinned by three suites.** `refresh-harness.sh` leaves
  `CLAUDE.md` for the project to merge by hand, so these are the same class
  of hazard: `mutate.test.sh:953` (AC-7, the `bash scripts/mutate.sh
  --check` line), `run-queue.test.sh:1973` to `1978` (HARNESS-120 AC-6 (a),
  the `## Running things` section) and `selftest-needed.test.sh:872` to
  `891` (HARNESS-094 AC-8). They pass in every consumer seen so far
  (clean_calendar's run had exactly one failure). The orchestrator will
  propose a follow-up; nothing here touches them.
- **`ship69` and its helpers.** `path143` repeats two lines of `ship69`'s
  reading rather than lifting them into a shared function. `ship69`, its
  titles and its pinned counts stay as HARNESS-099 left them.
- **`scripts/selftest-needed.sh`.** No `gates` row in `SCANS` (Context).
- **`scripts/gates.sh`, `scripts/refresh-harness.sh` and `project.conf`.**
  No script changes, the refresh does not start copying comments into a
  consumer's manifest, and the template's comment block stays where it is.
  `project.conf` is mutated twice through `mutate.sh` (C-6, DV-2) and
  written never.
- **AC-8 (b), (c) and (d).** They read `configuring.md`, `SKILL.md` and
  `--help`, which the refresh replaces; they are right as they are.
- **Telling a consumer its `project.conf` lacks the `repeated-by`
  documentation.** A note, a doctor row, a refresh message: none of it.
- **Why clean_calendar executed 1232 assertions where the template's floor
  is 1223.** Seen in the field run, not measured here. The floor is a
  minimum, so a tree that executes more passes it.
- **Running the audit on the new fixtures** (C-3), and any further
  assertion on the path reader beyond the whitespace form.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

All in `.claude/tests/gates.test.sh`, describe "HARNESS-137 AC-8", in place
of the old AC-8 (a) (Contract C-1 to C-3). Suite-level bash tests, run by
`bash scripts/selftest.sh gates`.

| Assertion | Covers |
|---|---|
| `doc143 "" "$PC137" "$ra"` (real tree; template path here, title unchanged) | AC-2 (the template still demands the line), real-tree probe DV-2 |
| `doc143 consumer-fixture` + `1 bootstrapped` count/path pin | AC-1 (a), AC-3 |
| `doc143 template-fixture` + `1 template` count/path pin | AC-2, AC-3 |
| `obs143 bare.conf 0` = `0 0` (control: template without the line) | AC-2 |
| `obs143 consumer.conf 1` = `1` (control: failing audit in a consumer) | AC-1 (b) |
| `path143 ws.conf` = `bootstrapped` | AC-1 (c) |

Floor: `gates` 1223 -> 1230 in `floors.conf` and `floors.test.sh` (C-4).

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

**Command.** `bash scripts/selftest.sh gates floors` (run through
`bash scripts/attest.sh --`). No gate in `project.conf` is configured here.

**State at the end of RED: green by design (Contract C-5).** The defect only
shows in a tree this repository is not, so every new assertion passes on
arrival on the template; the red is DV-1's, pasted under Deferred
verifications, and DV-2 shows the real-tree check still bites. Baseline on
the untouched tree: `gates: 1223 passed, 0 failed`. After RED:

```
gates: 1230 passed, 0 failed

assertion floors: all 2 suite(s) met their declared floor (1239 assertions executed, 1239 declared).
2 harness suite(s) passed.
```

**Files touched in RED.** `.claude/tests/gates.test.sh` (path143, obs143,
doc143, the real-tree call, the seven fixture assertions; fixture manifests
under `$M69/h143`), `.claude/tests/floors.conf` (gates 1230, dated
comment), `.claude/tests/floors.test.sh` (gates 1230).

**Negative controls, measured** (no import failure here, so these ran):

| Control | Expected | Measured |
|---|---|---|
| template without the format line, `obs143 bare.conf 0` | `0 0` (not `1 0`) | `0 0` |
| consumer with audit exit 1, `obs143 consumer.conf 1` | `1` (not `0`) | `1` |
| DV-1, path decision removed | 4 failures, `1226 passed, 4 failed` | as expected |
| DV-2, real format line deleted | 1 failure, `1229 passed, 1 failed` | as expected |

**What GREEN does.** Only `.claude/harness/VERSION`: one above what `main`
holds when it runs (re-read `git show origin/main:.claude/harness/VERSION`;
`162 (2026-12-07)` if still 161). HARNESS-144 (`D:/adh-HARNESS-144`) also
bumps to 162; whichever merges second rebumps. Nothing in the tests may
change. One stray stderr line seen in the baseline and after,
`gates.test.sh: line 4599: .../c137.count: No such file or directory`, is
in HARNESS-137 AC-5's describe on `main`, untouched here, and passes.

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

Round 1, 2026-12-07. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved `claude-fable-5-2` (Fable 5.2). It changed no file in the
worktree; its one experiment ran in a scratch copy outside it.

Checked, against `git diff c159425..HEAD`: Contract C-1 to C-5 delivered as
written (the decision line byte-for-byte as DV-1 needs it; nothing else reads
`$PC137`; seven unconditional fixture assertions; floor in both files;
VERSION alone in GREEN). AC-8 (b), (c), (d) read `configuring.md`,
`SKILL.md` and `gates.sh --help`, all REPLACED by `refresh-harness.sh`
(`.claude/{agents,commands,skills,hooks,tests}`, `scripts/*.sh`), so after
this change the describe pins no project-owned text. The real-tree `--audit`
is unchanged: it ran before, the old assertion already required exit 0, and
`gates.test.sh:1304-1308` asserts the same. `$M69` is live (created 3343,
removed only by the EXIT trap). CRLF and BOOTSTRAPPED edge spellings
(`YES`, duplicate key, commented, indented, trailing comment, absent) read
the same as `gates.sh:103-105`. Template and consumer both execute 1230.
`check-sigpipe.sh` and `check-grep-count.sh`: 70 files, 0 findings.

**Nice to have 1. A consumer that has not bootstrapped yet still fails on
the template's prose** (`path143`, `doc143`). A project that took the
harness before release 137, has not run its bootstrap story
(`BOOTSTRAPPED=no`) and refreshes across 137 holds an old template copy
without the format line: the check reads `0 0` against `1 0`, the same
failure in a narrower set of trees (measured on a scratch file). No fix in
this story: AC-2 says a template without the line must give `0 0`, and
`ship69` (HARNESS-099) and `check-boundaries.sh:354` draw the same line, so
telling the two apart is a new rule and a change to AC-2. No such project
has been reported. **Route: AMEND** - not taken here; carried to the
follow-up with the `CLAUDE.md` pins (Out of scope).

Not checked by the review: the full self-test (running in parallel; see
Notes), and the VERSION race with HARNESS-144.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-07T18:23:09Z
    commit: dacb706 (working tree had uncommitted changes)
    tree:   088cd6cb449feb1732b9f28cb55db55167460c47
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


- 2026-12-07, PLANNED. **Not already delivered.** The defect is on `main` at
  `c159425`, lines 5030 to 5033, and its `awk` was re-run on a consumer-shaped
  manifest (`0`) and on this repository's (`1`) before the criteria were
  written (Context).
- 2026-12-07, PLANNED. **RED ends green, by design** (C-5). The orchestrator
  should expect `gates: 1230 passed, 0 failed` from RED with DV-1 and DV-2
  pasted, and a GREEN that only bumps VERSION. If the procedure for leaving
  RED wants a failing run, DV-1's is it.
- 2026-12-07, PLANNED. **The brief's real-tree probe, half of it dropped.**
  The brief suggested setting `BOOTSTRAPPED=yes` on the real `project.conf`
  with the format line deleted and seeing the bootstrapped path pass. It
  cannot pass here: the template configures no gate, so `--audit` exits 1
  with five problems (C-6, measured). DV-2 keeps the other half.
- 2026-12-07, PLANNED. The commands of DV-1 and DV-2 are inline code on a
  line of their own, not indented blocks: `check-boundaries.sh` counts any
  four-space block in `## Deferred verifications` as a pasted result
  (HARNESS-142, Notes).
- 2026-12-07, PLANNED. The `gates` suite's baseline count was not measured
  at PLANNED (C-4): 1223 is the floor and HARNESS-137's last recorded count.
  RED measures.
- Self-test at GATES → REVIEW (2026-12-07): full run, `SELFTEST_JOBS=4 bash scripts/selftest.sh` through attest.sh, in `D:/adh-HARNESS-143`: `38 harness suite(s) passed`, `assertion floors: all 38 suite(s) met their declared floor (9833 assertions executed, 9832 declared)`.
- Follow-up (not this story): the `CLAUDE.md` prose pins listed in Out of scope, and diff review Nice to have 1 (an unbootstrapped consumer refreshed across 137).
