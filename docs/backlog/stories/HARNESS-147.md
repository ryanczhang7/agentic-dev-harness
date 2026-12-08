---
id: HARNESS-147
title: GREEN closes on one full gate run, with nothing in front of it on that tree
slug: green-closes-on-one-full-gate-run-with-n
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-147-green-closes-on-one-full-gate-run-with-n
depends_on: []      # none. It shares procedure.md, complete-story.md, feature-developer.md, the floors files and VERSION with HARNESS-148 to 152: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/agents/feature-developer.md, .claude/harness/procedure.md, .claude/commands/complete-story.md, .claude/skills/quality-gates/SKILL.md, .claude/tests/attest.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION, .claude/skills/tdd-cycle/reference/green-phase.md, .claude/hooks/gate-reminder.sh, README.md]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the attest suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 4: "GREEN
closes on one full run, with nothing in front of it on the same tree"
(evidence CY2-3 and PG-5). The decision is settled and this story implements
it. The audit's figures are evidence, not part of the decision: this story
neither re-derives them nor depends on them (Contract C-5).

**Today (main at `4986995`, release 165).** HARNESS-134 made the full gate
run GREEN's closing run and let GATES reuse its record. It left two
invitations to run the same checks first, on the tree that run then judges:

- `.claude/agents/feature-developer.md`, `## Method` step 4: "When they pass,
  run the full suite". Step 8 then runs the full gate run, whose test gate is
  that suite.
- The same file, step 8's last sentence (lines 85-86): "`--fast` is still
  there for a quick look along the way; it is not GREEN's closing run."

The audit found the feature-developer taking both, on the closing tree, in
every clean_calendar closing tree it sampled after the refresh (3 of 3), 3 to
7 minutes each.

**After.** On the tree it is about to close, a feature-developer runs
nothing in front of the full gate run: not `bash scripts/gates.sh --fast`,
and not the whole-suite test command when a configured gate runs that command
word for word. The dispatch brief in `procedure.md`'s RED → GREEN block says
the same, and so does `/complete-story`'s bullet. While the code is still
changing, the narrow test command, `--fast` and `--gate <id>` stay available.

**What stays exactly as it is.**

- The full gate run, attested, on the final tree, with the created files
  staged first (HARNESS-134 AC-5).
- The test command through `attest.sh` when no configured gate runs it word
  for word. That is every harness story: this repository's gates are all
  unconfigured, so the suite named in the handoff is GREEN's only test run
  here, and this story takes nothing from it.
- RED's `--fast` run, GATES' reuse of the record, and the orchestrator's
  checks of both.

**Is anything weaker? No required check changes; one optional run goes.**
No step of the procedure ever required `--fast` in GREEN. It was offered,
not owed. One thing the offered run did that the full run does not: in a
project that declares `repeated-by | unit | coverage` (HARNESS-137), a
passing full run skips the uninstrumented `unit` gate, and a `--fast` run on
the same tree ran it. That trade was decided in HARNESS-137, and
`gates.sh --separately` and `--gate unit` still reach it. This story does
not change what a full run judges.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh attest`, which holds the guard over these files
(`green_close_problems`, `fd_close_problem`), and CI runs every suite on the
PR.

## Acceptance criteria

- **AC-1** — Given `.claude/agents/feature-developer.md`, when the attest
  suite's guard reads its `## Method` list, then step 8 says that nothing
  runs in front of the closing run on the tree it closes, naming both
  `bash scripts/gates.sh --fast` and the whole-suite test command when a
  configured gate runs it word for word (Contract C-1), and the guard prints
  nothing. *Control:* the file as it is on `4986995` gives exactly one line,
  `.claude/agents/feature-developer.md: still offers --fast in front of the closing run`;
  a fixture with C-1's sentence removed gives exactly one line,
  `.claude/agents/feature-developer.md: does not say nothing runs in front of the closing run`.
- **AC-2** — Given the same list, when the guard reads step 4, then the step
  no longer tells the developer to run the full suite unconditionally: it
  says the full gate run of step 8 is that run, and keeps the whole-suite
  test command only for the case where no configured gate runs it word for
  word (Contract C-1). *Control:* step 4 as it is on `4986995` gives exactly
  one line,
  `.claude/agents/feature-developer.md: still runs the whole suite before the closing run`.
- **AC-3** — Given `.claude/harness/procedure.md`, when the guard reads the
  RED → GREEN block, then the dispatch brief tells the feature-developer to
  run nothing in front of the closing run on the tree it closes (Contract
  C-2). *Control:* the block as it is on `4986995` gives exactly one line,
  `.claude/harness/procedure.md: RED → GREEN does not tell the dispatch that nothing runs in front of the closing run`.
- **AC-4** — Given `.claude/commands/complete-story.md`, when the guard
  reads the bullet that begins `- **The subagent runs them; you check the
  record.**`, then it says GREEN runs nothing in front of the full gate run
  on the closing tree (Contract C-3). *Control:* the bullet as it is on
  `4986995` gives exactly one line,
  `.claude/commands/complete-story.md: does not say nothing runs in front of GREEN's closing run`.
- **AC-5** — Given the four files of Contract C-4, when the guard scans
  them, then none holds the words `quick look` (either case, singular or
  plural). *Control:* `feature-developer.md` and
  `.claude/skills/quality-gates/SKILL.md` as they are on `4986995` each give
  exactly one line, `<path>: still offers GREEN a quick look with --fast`.
- **AC-6** — Given the attest suite before and after this story, when both
  run over the real tree, then every assertion of HARNESS-134's AC-5 to AC-8
  still holds with its needle unchanged: GREEN closes with the attested full
  run, stages what it created before that run, routes the test command
  through `attest.sh` unless a configured gate runs it word for word, and
  GATES runs the full gates again only when the record is not fresh. The one
  existing fixture line that must change is the compliant fixture's sentence
  "GREEN may still run `--fast` for a quick look" (`attest.test.sh`, line
  1546 on `4986995`), which this story makes non-compliant.

## Contract

**Writes:** `.claude/agents/feature-developer.md`, `.claude/harness/procedure.md`, `.claude/commands/complete-story.md`, `.claude/skills/quality-gates/SKILL.md`, `.claude/tests/attest.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`, `.claude/skills/tdd-cycle/reference/green-phase.md`, `.claude/hooks/gate-reminder.sh`, `README.md` (the last three added by diff review round 1)

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. `feature-developer.md`, `## Method`.** Two edits, and nothing else in
the file changes.

Step 4 today: "When they pass, run the full suite — you may have broken
something the story did not mention." It becomes:

    4. When they pass, the next run is step 8's full gate run, which runs the
       whole suite: you may have broken something the story did not mention,
       and that run is where it shows. Run the whole-suite test command
       yourself first only when `bash scripts/gates.sh --list` shows that no
       configured gate runs it word for word.

Step 8's last sentence today: "`--fast` is still there for a quick look along
the way; it is not GREEN's closing run." It becomes:

    Run nothing in front of that run on the tree it closes: not
    `bash scripts/gates.sh --fast`, whose gates the full run judges, and not
    the whole-suite test command when a configured gate runs it word for
    word. `--fast` and `--gate <id>` are for a tree you are still changing.

Steps 5 to 7 (control values, gate probes, refactoring) stay between them;
"the tree it closes" is the tree after step 7.

**C-2. `procedure.md`, the RED → GREEN block.** The sentence that tells the
orchestrator what to tell the dispatch ("... to `git add` every file it
created, and to end with the full gate run,
`bash scripts/attest.sh -- bash scripts/gates.sh`.") gains one clause after
it, in the same paragraph:

    It runs nothing in front of that run on the tree it closes: no `--fast`
    run, and no whole-suite test command that a configured gate runs word for
    word.

*Amended in RED (test-developer, 2026-12-08).* The sentence first read "no
`bash scripts/gates.sh --fast`, and no whole-suite ...". A RED → GREEN region
holding `gates.sh --fast` is exactly what `green_close_problems` reports as
`.claude/commands/advance-story.md: RED → GREEN still checks --fast`
(HARNESS-134 AC-6), and AC-6 here keeps that needle unchanged; so as written,
C-2 and AC-6 could not both hold. The amended sentence names a bare `--fast`,
which that guard does not read as a check. The attest suite pins both halves
(describe "HARNESS-147 AC-6 ..."): the amended sentence leaves the guard
silent, the original is reported. The guard's needle is the amended sentence,
whole, and it must follow the attested full run inside the region.

The sentence that follows today ("It runs the test command through
`bash scripts/attest.sh --` as well unless that command is, word for word, a
configured gate's command ...") is unchanged. `procedure.sh`'s nine marker
lines (HARNESS-136 C-2) are untouched.

**C-3. `complete-story.md`.** In the bullet `- **The subagent runs them; you
check the record.**`, the sentence "GREEN runs the full gate run, and the
test command unless a configured gate already runs it word for word." gains:
"and nothing in front of the full run on the closing tree, `--fast`
included." No `$1` is added or removed (HARNESS-150 owns those).
*Clarified in RED:* the sentence's closing period becomes that comma, so it
reads "... already runs it word for word, and nothing in front of the full run
on the closing tree, `--fast` included." The guard's needle is the clause from
"and nothing" to "included.", and it must be inside that bullet.

**C-4. The `quick look` scan (AC-5).** Four files:
`.claude/agents/feature-developer.md`, `.claude/harness/procedure.md`,
`.claude/commands/complete-story.md`,
`.claude/skills/quality-gates/SKILL.md`. On `4986995` the words occur in two
of them: `feature-developer.md` line 85, and `quality-gates/SKILL.md` line 32
("the `--fast` runs that close RED and give GREEN its quick looks"). Line 67
of that skill ("lets RED, and GREEN while it works, ask the ... question") is
consistent with C-1 and may stay. Reword line 32 so that it says `--fast`
closes RED and serves GREEN while the code is still changing.

*Amended in RED (test-developer, 2026-12-08).* The words occur a third time:
`quality-gates/SKILL.md` line 354, wrapped as "... because GREEN is where the
source first exists and its quick looks / are `--fast`, so a path no required
gate reads fails there ...". The scan reads the whole file, flattened, so AC-5
needs that one reworded too. Reword it so it keeps its meaning (a `--fast` run
in GREEN, made while the code is still changing, fails on an unclaimed path
before the closing full run does) without the words, and without any of
`green_close_problems`' FC_RES shapes - in particular not "GREEN ends with
`--fast`" or "GREEN closes with `...--fast`" (HARNESS-134 AC-8 reads this
file whole).

**C-5. The guard.** It lives in `.claude/tests/attest.test.sh`, beside
`fd_close_problem` (HARNESS-134 AC-5) and `green_close_problems` (AC-6 to
AC-8), and follows their shape: one line `<path>: <reason>` per site at most,
silent on a compliant tree, a compliant-by-construction fixture, and one
regression per reason. The reasons are the five quoted in AC-1 to AC-5, byte
for byte. Needles end where the code span ends, as `ATTEST_FULL` does, so
`gates.sh --fast` cannot satisfy a needle for the full run.
`FD_CLOSE_FAST_RE` and its reason `still closes GREEN with --fast` stay: a
step that *ends* GREEN with `--fast` is still the older defect.

*Amended in RED (test-developer, 2026-12-08): two guards, not one.* AC-1's
control and AC-5's control are the same file, `feature-developer.md` as on
`4986995`, and each must give exactly one line - a different one. A single
guard printing one line per file cannot do both. So the suite has
`front_run_problems <root>` (AC-1 to AC-4: one line per file at most, the
first reason that applies; in `feature-developer.md` the order is "still
offers --fast", then "does not say nothing runs", then "still runs the whole
suite") and `quick_look_problems <root>` (AC-5: one line per file at most).
Both must be silent over the real tree. The needles are C-1's step-8
sentence, C-1's two step-4 sentences, C-2's sentence (as amended) and C-3's
clause, each WHOLE and matched over the flattened text, so GREEN must write
them byte for byte as this Contract quotes them (wrapping is free). C-1's
step-8 sentence and C-2's sentence must come after the attested full run
`bash scripts/attest.sh -- bash scripts/gates.sh` in the flattened list or
region. Old shapes reported: "`--fast` is still there" or "may (still) run
`...--fast`" anywhere in the list; "run the full suite" / "run the whole
suite" anywhere in the list.

**C-6. Oracle partition.** Every criterion is **mechanical**: pin the
sentences and the reasons exactly. Nothing is oracle-free and nothing is
calibrated.

**C-7. Baselines the story may read out, not re-derive** (audit CY2-3; local
timings on a shared, loaded host): clean_calendar after the refresh, 3 of 3
closing trees saw one or two test-command runs and one or two `--fast` runs
before the full run, 3 to 7 minutes each; in the A window 18 clean_calendar
trees and 6 trump-crime-family trees have a passing `--fast` followed by a
full run (38 and 11 minutes of `--fast`). The audit's estimate is 4 to 7
minutes per story. No criterion depends on these numbers. Whether agents
then stop is not something a suite can assert; it is read from the
transcripts in the next audit round, with the same query (`## Notes`).

**C-8. Other readers of the changed text.** `.claude/tests/dispatch.test.sh`
and `.claude/tests/procedure.test.sh` also read the RED → GREEN block and
`feature-developer.md` (HARNESS-135, HARNESS-136). Their needles are not
expected to move, since C-1 to C-3 only add sentences and replace two.
RED's handoff states that it ran `bash scripts/selftest-needed.sh --suites`
on its tree and which of those suites it ran.

## Deferred verifications

**DV-1. The defect put back, against the real file.** With step 8's new
sentence replaced by the old offer in `.claude/agents/feature-developer.md`,
AC-1's assertion over the real tree **must** fail with the line
`.claude/agents/feature-developer.md: still offers --fast in front of the closing run`
(or AC-5's line, if that is the one the guard reports first; say which).
RED cannot run this: in RED the file still holds the old sentence, so the
real-tree assertion is red for the right reason already and the mutation
would change nothing. It is also this story's probe against a real line of
the tree (`rules.md`, non-negotiables), since the guard is a rule over the
tree. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/agents/feature-developer.md 's/Run nothing in front of that run on the tree it closes: not/`--fast` is still there for a quick look along the way; not/' -- bash scripts/selftest.sh attest ``

Adjust the expression to the sentence as GREEN wrote it. Paste the failing
assertion and `mutate.sh`'s restore line here.

Budget (`rules.md`, "Mutation work per story"): this one entry. The story
writes no test against code that already passes it: every new assertion is
red in RED because the sentences do not exist yet.

**Result, GATES, 2026-12-08 (orchestrator, `claude-opus-5-5`).** Run as
written, against GREEN's sentence at `feature-developer.md:88`:

    $ bash scripts/mutate.sh .claude/agents/feature-developer.md 's/Run nothing in front of that run on the tree it closes: not/`--fast` is still there for a quick look along the way; not/' -- bash scripts/selftest.sh attest
    === mutate: .claude/agents/feature-developer.md (1 line(s) changed by s/Run nothing in front of that run on the tree it closes: not/`--fast` is still there for a quick look along the way; not/) ===
    === mutate: running bash scripts/selftest.sh attest ===
      HARNESS-147 AC-1..AC-5  the guards are silent on the real tree
        FAIL HARNESS-147 AC-1..AC-4: front_run_problems over REPO_ROOT prints nothing
             expected: 
             actual:   .claude/agents/feature-developer.md: still offers --fast in front of the closing run
        FAIL HARNESS-147 AC-5: quick_look_problems over REPO_ROOT prints nothing
             expected: 
             actual:   .claude/agents/feature-developer.md: still offers GREEN a quick look with --fast
    attest: 258 passed, 2 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-147/.claude/state/mutations/.claude_agents_feature-developer.md.20261208T170417Z.704680.bak) ===

Both guards caught it, one line each, as RED predicted. No other assertion
moved. `bash scripts/mutate.sh --check` afterwards: `no stranded mutation`.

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

Planned by `bash scripts/plan.sh write HARNESS-147` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-147 to 152 from the runtime audit, round 2 ("no-risk" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
## Out of scope

- **The no-op GREEN after a return to RED.** The return section tells the
  orchestrator to verify a no-op GREEN "by running the suite and the fast
  gates", and GATES then runs the full gates on the same tree. That is the
  same duplicate, but the audit did not measure it. It is a candidate for a
  later story, not this one.
- **RED's `--fast` run**, and anything in `test-developer.md`.
- **`gates.sh` itself.** No flag, gate or record changes.
- **The `$1` placeholders** in `complete-story.md` (HARNESS-150).
- **Consumer projects' `project.conf`.** Whether a project's test command is
  a configured gate's command word for word is that project's fact; this
  story changes no configuration.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

One level: structural guards over prose (`tdd-cycle`, "grep for the shape" -
nothing executes these sentences), in `.claude/tests/attest.test.sh`, in a new
section after HARNESS-134's AC-8 block. Every criterion is mechanical (C-6):
the sentences of C-1 to C-3 and the five reasons are pinned byte for byte.

- `front_run_problems <root>` - AC-1, AC-2, AC-3, AC-4; one line per file at
  most, first reason that applies.
- `quick_look_problems <root>` - AC-5, over C-4's four files, whole and
  flattened.
- `fr_tree` - a compliant-by-construction tree (FD, procedure.md,
  complete-story.md, quality-gates SKILL.md) carrying the near-misses.
- The 4986995 texts are heredocs (`fd147.today`, `fd147.step4`,
  `rg147.today`, `cs147.today`, `qg147.today`) copied out of the tree at
  `acb53e9`, where those four files are byte-identical to `4986995`
  (`git diff --stat 4986995 HEAD -- <the four files>` is empty).
- AC-6: the existing HARNESS-134 assertions are untouched, needles included;
  the one fixture line (gc_tree, RED → GREEN, "GREEN may still run `--fast`
  for a quick look") now reads "It runs nothing in front of that run, not even
  `--fast`." - still a bare-`--fast` near-miss for "RED → GREEN still checks
  --fast". Five cross-guard assertions put C-1..C-3's sentences into
  HARNESS-134's own fixtures and pin that its guards stay silent, with C-2's
  unamended sentence as the control that fires.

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

Written by the test-developer (dispatched on `opus`; no override in the
brief), 2026-12-08, worktree `D:/adh-HARNESS-147`, Windows host, local.
Nothing committed.

**Command.** `bash scripts/attest.sh -- bash scripts/selftest.sh attest`
(a single suite; it does not queue). About 250 s locally.

**Record of the run this handoff describes** (tree after every RED edit
except this story file, which the hash does not cover):

    command:  bash scripts/selftest.sh attest
    tree:     a6ff1734c06c2ddb68c64d7b4433a02b6ba0ec11
    exit:     1
    duration: 247s
    last:     1 of 1 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261208T163452Z.632581.log

**Verbatim failure** (from that log):

    HARNESS-147 AC-1..AC-5  the guards are silent on the real tree
      FAIL HARNESS-147 AC-1..AC-4: front_run_problems over REPO_ROOT prints nothing
           expected: 
           actual:   .claude/agents/feature-developer.md: still offers --fast in front of the closing run
           .claude/harness/procedure.md: RED → GREEN does not tell the dispatch that nothing runs in front of the closing run
           .claude/commands/complete-story.md: does not say nothing runs in front of GREEN's closing run
      FAIL HARNESS-147 AC-5: quick_look_problems over REPO_ROOT prints nothing
           expected: 
           actual:   .claude/agents/feature-developer.md: still offers GREEN a quick look with --fast
           .claude/skills/quality-gates/SKILL.md: still offers GREEN a quick look with --fast

    HARNESS-147 AC-1..AC-5  ...and on a tree compliant by construction, and fire once per regression

    HARNESS-147 AC-6  C-1..C-3's sentences leave HARNESS-134's guards and needles standing
    ...
    attest: 258 passed, 2 failed
    FAIL attest  did 258 units of work, below the floor of 260 in .claude/tests/floors.conf

Why it is the right failure: the only two failing assertions are the
real-tree ones, and each prints exactly the reasons the ACs pin, for exactly
the files that still hold the old sentences (feature-developer's step-8 offer,
procedure's RED → GREEN without C-2, complete-story's bullet without C-3, and
`quick look` in feature-developer and quality-gates). Every fixture assertion
- 29 new ones, all 229 old ones - passes, so the guards themselves work and
every HARNESS-134 assertion still holds (AC-6). The floor line is the RED too:
`selftest` counts passes, 258 < 260 until GREEN.

**Unlike an import-failing RED, every assertion in the file ran.** The
controls below are observed, not claimed: each is an assertion that passed in
the run above.

**Tests** (all in `.claude/tests/attest.test.sh`, new section after HARNESS-134
AC-8's "a missing site is reported, once"):

| Test | Asserts | AC |
|---|---|---|
| `front_run_problems over REPO_ROOT prints nothing` | real tree silent (RED now) | AC-1..4 |
| `quick_look_problems over REPO_ROOT prints nothing` | real tree silent (RED now) | AC-5 |
| `a compliant tree: front_run_problems silent` / `quick_look_problems silent` | fr_tree, near-misses included | AC-1..5 |
| `AC-1 control: feature-developer.md as on 4986995 ...` | exactly `still offers --fast in front of the closing run` | AC-1 |
| `AC-1 control: C-1's step-8 sentence removed` | exactly `does not say nothing runs in front of the closing run` | AC-1 |
| `AC-1: C-1's step-8 sentence only BEFORE the attested full run` | same line | AC-1 |
| `AC-1: the sentence naming the full run where it should name --fast` | same line (the span anchors) | AC-1 |
| `AC-1: 4986995's offer put back beside C-1's sentence` | `still offers --fast ...` (DV-1's shape, on a fixture) | AC-1 |
| `AC-1: "may still run ... --fast" in the list` | `still offers --fast ...` | AC-1 |
| `AC-1: C-1's sentence wrapped at another place` | silent | AC-1 |
| `AC-2 control: step 4 as on 4986995` | exactly `still runs the whole suite before the closing run` | AC-2 |
| `AC-2: step 4 without its only-when sentence` | same line | AC-2 |
| `AC-2: C-1's step 4 with an unconditional whole-suite run added` | same line | AC-2 |
| `AC-3 control: procedure.md's RED → GREEN as on 4986995` | exactly AC-3's line | AC-3 |
| `AC-3: C-2's sentence only in the NEXT region` / `only BEFORE the attested full run` | AC-3's line | AC-3 |
| `AC-3: no RED → GREEN paragraph at all` | `has no \`**RED → GREEN.**\` paragraph` | AC-3 |
| `AC-4 control: complete-story's bullet as on 4986995` | exactly AC-4's line | AC-4 |
| `AC-4: C-3's clause only in ANOTHER bullet` | AC-4's line | AC-4 |
| `AC-5 control: feature-developer.md as on 4986995` | exactly `<FD>: still offers GREEN a quick look with --fast` | AC-5 |
| `AC-5 control: quality-gates/SKILL.md as on 4986995 (two occurrences)` | exactly one line for it | AC-5 |
| `AC-5: procedure.md, upper case and plural` / `complete-story.md, wrapped across a line break` | AC-5's line | AC-5 |
| `AC-5: a missing file` / `a missing feature-developer.md` | `file is missing`, once | AC-5, AC-1 |
| `AC-6: C-2's sentence (as amended) in RED → GREEN` | green_close_problems silent | AC-6 |
| `AC-6 control: C-2's sentence as first written` | `RED → GREEN still checks --fast` | AC-6 |
| `AC-6: C-3's clause in complete-story's bullet` | green_close_problems silent | AC-6 |
| `AC-6: C-1's sentences in feature-developer` | attest_problems silent | AC-6 |
| `AC-6: FD_CLOSE_FAST_RE and its reason stand beside the new guard` | `still closes GREEN with --fast` | AC-6 |

AC-6's other half is the unchanged 229 assertions: none edited, no needle
moved. The one fixture line changed is gc_tree's RED → GREEN "GREEN may still
run `--fast` for a quick look." -> "It runs nothing in front of that run, not
even `--fast`." (a bare `--fast`, so still the near-miss for "RED → GREEN still
checks --fast"), with the gc_tree header comment updated to say so.
`good_tree`'s feature-developer fixture (attest_problems', line ~1121) still
says "for a quick look"; AC-6 names one line only, and that fixture is read by
no HARNESS-147 guard, so it was left.

**Passed on arrival.** Every fixture assertion, by design: each runs a guard
over a fixture, and the guards are test code. What earns them is that each
reason is shown firing on a regression and silent on the compliant tree; the
AC-6 silent ones are earned by their control (C-2 unamended fires). The two
real-tree assertions are the ones watched to fail.

**Controls - expected and measured** (measured = the assertion passed in the
run above, so the guard printed exactly this):

| Control | Expected (= measured) |
|---|---|
| FD as on 4986995, front_run_problems | `.claude/agents/feature-developer.md: still offers --fast in front of the closing run` |
| FD without C-1's step-8 sentence | `.claude/agents/feature-developer.md: does not say nothing runs in front of the closing run` |
| FD step 4 as on 4986995 | `.claude/agents/feature-developer.md: still runs the whole suite before the closing run` |
| procedure RED → GREEN as on 4986995 | `.claude/harness/procedure.md: RED → GREEN does not tell the dispatch that nothing runs in front of the closing run` |
| complete-story bullet as on 4986995 | `.claude/commands/complete-story.md: does not say nothing runs in front of GREEN's closing run` |
| FD as on 4986995, quick_look_problems | `.claude/agents/feature-developer.md: still offers GREEN a quick look with --fast` |
| quality-gates as on 4986995 | `.claude/skills/quality-gates/SKILL.md: still offers GREEN a quick look with --fast` |
| C-2 unamended in gc_tree's RED → GREEN | `.claude/commands/advance-story.md: RED → GREEN still checks --fast` |

GREEN's job here is only the real tree: after the edits, both real-tree
assertions print nothing, and the 258 others still pass.

**What GREEN must write (the pinned shape - fact, not suggestion).** The
needles are whole sentences, matched over text whose lines are trimmed and
joined by one space, so wrap freely but change no word, backtick or comma:

- `feature-developer.md` `## Method`: C-1's step 4, both sentences, in this
  order and adjacent: "When they pass, the next run is step 8's full gate
  run, which runs the whole suite: you may have broken something the story
  did not mention, and that run is where it shows. Run the whole-suite test
  command yourself first only when `bash scripts/gates.sh --list` shows that
  no configured gate runs it word for word." And C-1's step-8 sentence AFTER
  `bash scripts/attest.sh -- bash scripts/gates.sh` in the list: "Run nothing
  in front of that run on the tree it closes: not `bash scripts/gates.sh
  --fast`, whose gates the full run judges, and not the whole-suite test
  command when a configured gate runs it word for word." (Write the code span
  unbroken: `bash scripts/gates.sh --fast`.) The list must no longer match
  "`...--fast` is still there", "may (still) run `...--fast`", or "run the
  full/whole suite".
- `procedure.md` RED → GREEN region, AFTER the attested full run: C-2 as
  AMENDED - "It runs nothing in front of that run on the tree it closes: no
  `--fast` run, and no whole-suite test command that a configured gate runs
  word for word." Do NOT write `bash scripts/gates.sh --fast` anywhere in that
  region: HARNESS-134's guard reports it.
- `complete-story.md`, inside the bullet beginning `- **The subagent runs
  them; you check the record.**`: "and nothing in front of the full run on the
  closing tree, `--fast` included." (C-3 as clarified.)
- No `quick look`/`quick looks` in any case in the four files, including
  quality-gates line 354, which C-4 originally missed (C-4 as amended). Keep
  quality-gates clear of HARNESS-134's FC_RES shapes ("GREEN ends with
  `--fast`", "RED and GREEN each end with", ...).

Not constrained: the rest of C-1's step-8 second sentence ("`--fast` and
`--gate <id>` are for a tree you are still changing." is C-1's wording but no
needle reads it, provided it does not trip the offer regex); where in step 8
the new sentence goes, as long as it follows the attested full run; the exact
rewording of quality-gates lines 32 and 354; VERSION.

**Files touched.** `.claude/tests/attest.test.sh` (new section, one fixture
line, one comment), `.claude/tests/floors.conf` (attest 229 -> 260, comment),
`.claude/tests/floors.test.sh` (attest 260), and this story: `## Contract`
(C-2, C-3, C-4, C-5 amended in place, each with its reason), `## Test plan`,
this section.

**Contract amendments, in short.** C-2: the sentence names a bare `--fast`,
because the original collides with HARNESS-134 AC-6's needle that this AC-6
keeps. C-3: punctuation spelled out. C-4: quality-gates line 354 also holds
"quick looks". C-5: two guards rather than one, because AC-1's and AC-5's
controls are the same file with different single lines.

**Other suites.** `bash scripts/selftest-needed.sh --suites` on this tree
selects attest, floors, grep-count, shipped-docs, sigpipe (and lists host-load
refresh run-lock run-queue selftest as not selected, fixture-only). Ran each
with `bash scripts/selftest.sh <suite>` on the final RED tree, plus C-8's two
readers of the changed text, all unchanged by RED:

    floors: 9 passed, 0 failed
    grep-count: 38 passed, 0 failed
    sigpipe: 91 passed, 0 failed
    shipped-docs: 27 passed, 0 failed
    dispatch: 312 passed, 0 failed
    procedure: 500 passed, 0 failed

dispatch and procedure read the CURRENT text; RED cannot run them against
GREEN's wording. GREEN should re-run both after editing (C-8): neither has a
needle on the two replaced sentences (`grep` for "full suite", "quick look",
"still there" found none in either), but they read the RED → GREEN block.

**RED close: `bash scripts/attest.sh -- bash scripts/gates.sh --fast`.**

    exit:     0
    duration: 2s
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261208T165034Z.678590.log

Every gate is unconfigured in this repository (BOOTSTRAPPED=no), so `--fast`
has nothing to judge; the suite's verdict is the attest run above. No timeout
budget applies: bash suite, no test-framework timeout, no GPU.

**DV-1** is GATES's, as the story says: in RED the real file still holds the
old sentence, so the mutation has nothing to put back. Not run here. Its
fixture-level shape is pinned by `AC-1: 4986995's offer put back beside C-1's
sentence`; if GREEN's wording differs, the `mutate.sh` expression in DV-1
needs adjusting to the sentence as written. Note the guard reports AC-1's
line (front_run_problems) and, separately, AC-5's line (quick_look_problems)
for that mutation - both, one per guard - since the old sentence carries
`quick look`.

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

Round 1, 2026-12-08. Dispatch: `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`). It changed no file; its
experiments ran in a clone of `8103b8d` under the scratchpad, where `floors`,
`dispatch`, `procedure`, `shipped-docs` and `attest` (260/260) all exited 0, and
probes of both guards against mutated copies of the real files gave exactly the
reason each criterion names.

**Must fix**

1. `.claude/skills/tdd-cycle/reference/green-phase.md:28` still said "When they
   pass, run the whole suite. The story did not mention what you broke." - the
   instruction AC-2 removed from step 4, in the GREEN-method page that
   `feature-developer.md:11` tells the developer to load. No guard reads it.
   Fix: replace the sentence with step 4's meaning, and add the path to
   `touches:` and the Contract's `**Writes:**`. Route: GATES.

**Should fix**

2. `.claude/hooks/gate-reminder.sh:138` and `:175`: both Stop-hook block
   messages named `bash scripts/gates.sh --fast` as GREEN's run, the wording
   from before HARNESS-134. Fix: name the closing run,
   `bash scripts/attest.sh -- bash scripts/gates.sh`; message text only, no
   behaviour change, no test reads it. HARNESS-160 also writes this file.
   Route: GATES.
3. `README.md:234` still offered "quick looks in GREEN" for `--fast`, a fifth
   file AC-5's scan does not read. Fix: reword to match `CLAUDE.md`. Route:
   GATES.

**Nice to have**

4. `.claude/agents/feature-developer.md:52-56`/`:81-87`: with no configured
   gate (this repository), step 4's own whole-suite run and step 8's attested
   run can be the same suite on the same tree. Pre-existing; the fix would add
   a sentence to step 4, against C-1's "nothing else in the file changes".
   Route: GATES.

Guard limits the reviewer confirmed by probe and did not raise, because the
criteria set them: `front_run_problems` reads only the `## Method` list of
`feature-developer.md`, and in `procedure.md` checks that the C-2 sentence is
present, not that no contrary sentence sits beside it.

Not checked by the reviewer: `check-boundaries.sh`, the full self-test.

Verdict: fix 1 first.

Disposition (orchestrator): 1, 2 and 3 are made in GATES by a
feature-developer dispatch; all three paths classify `harness` or `docs`, so
the GATES label stands. 4 is declined: it predates the story, the Contract's
C-1 rules out the added sentence, and the cost is one duplicate run in a
harness story, not a wrong result. HARNESS-160, which also writes
`gate-reminder.sh`, starts from a main that already carries finding 2's two
message lines.

Round 2, 2026-12-08, the review of the fix. Dispatch: `lead-po` on the
DIFF-REVIEW row, planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`). In a
clone of `8103b8d` with the fix applied: `gate-reminder` 79/79,
`shipped-docs` 27/27, `attest` 260/260, `sigpipe` 91/91, `check-sigpipe.sh` 0
findings. Findings 1-3 confirmed done; `touches:` and `**Writes:**` name the
same eleven paths and `plan.sh conflicts` prints no DRIFT; the decline of 4
judged sound. One nice-to-have, routed RED and left to HARNESS-160, which
already declares the file: `.claude/tests/gate-reminder.test.sh:226` and `:438`
still label a `--fast` run as what GREEN asks for; the assertions are right,
only the labels lag the new message.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-08T18:41:05Z
    commit: 8103b8d (working tree had uncommitted changes)
    tree:   e322a28e8e30d13227fd2c277dead71d28377882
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

- Planned 2026-12-08 from the runtime audit, round 2, "no-risk" group. The
  group's rule: remove only work whose result is already known, or add a
  check; no test, gate, check or phase-lock verdict gets weaker. Context
  says how this story was read against that rule, including the one optional
  run it stops offering.
- Follow-up for the next audit round, not a criterion: count closing trees
  with a `--fast` or whole-suite test run in front of the full run, per
  project, on releases that carry this story. Baseline in Contract C-7.
- Order: HARNESS-147 to 152 all write `.claude/tests/floors.conf`,
  `.claude/tests/floors.test.sh` and `.claude/harness/VERSION`, and several
  write `procedure.md`. They run one after another, in id order. That is a
  collision, declared in `touches:`, not a dependency.
- GATES (2026-12-08): GREEN's full run stood on its tree. GATES then
  reflowed one over-long line GREEN wrote in `quality-gates/SKILL.md`
  (line 355, text unchanged), which moved the tree, so the full gates ran
  again on the final tree: exit 0, `All required gates passed (0 ran, 7
  unconfigured, 0 known)`, log `20261208T170754Z.714536`. DV-1 run and
  pasted above.
- GATES → REVIEW, 2026-12-08. Diff review round 1 routed three wording fixes to GATES (`green-phase.md`, `gate-reminder.sh`, `README.md`), made by a feature-developer dispatch; round 2 reviewed the fix: `Verdict: Ship.` The `--changed` self-test started before the fix was voided by it (`void: tree changed during the run`; 19 suites had passed on the old tree, 4,721 s). Full `bash scripts/gates.sh` re-ran on the fixed tree: exit 0. The self-test then re-ran on it:
    selftest: --changed — 20 of 38 suite(s) selected: attest boundaries briefs dispatch doctor floors gate-reminder gates grep-count lib phase policy procedure reporting run-queue selftest-needed shipped-docs sigpipe story worktree
    status: ok / exit: 0 / duration: 3578s
    last: 20 harness suite(s) passed.
- CI on #240: gates run https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/48170895690 - 38 harness suites passed, job 2m49s; boundaries 8 s. Merged 2026-12-08 as 27a49f2.
