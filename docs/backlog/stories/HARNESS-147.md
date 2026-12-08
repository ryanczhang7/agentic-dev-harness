---
id: HARNESS-147
title: GREEN closes on one full gate run, with nothing in front of it on that tree
slug: green-closes-on-one-full-gate-run-with-n
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-147-green-closes-on-one-full-gate-run-with-n
depends_on: []      # none. It shares procedure.md, complete-story.md, feature-developer.md, the floors files and VERSION with HARNESS-148 to 152: collisions, which touches: declares. Run them one after another, in id order
touches: [.claude/agents/feature-developer.md, .claude/harness/procedure.md, .claude/commands/complete-story.md, .claude/skills/quality-gates/SKILL.md, .claude/tests/attest.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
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

**Writes:** `.claude/agents/feature-developer.md`, `.claude/harness/procedure.md`, `.claude/commands/complete-story.md`, `.claude/skills/quality-gates/SKILL.md`, `.claude/tests/attest.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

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

    It runs nothing in front of that run on the tree it closes: no
    `bash scripts/gates.sh --fast`, and no whole-suite test command that a
    configured gate runs word for word.

The sentence that follows today ("It runs the test command through
`bash scripts/attest.sh --` as well unless that command is, word for word, a
configured gate's command ...") is unchanged. `procedure.sh`'s nine marker
lines (HARNESS-136 C-2) are untouched.

**C-3. `complete-story.md`.** In the bullet `- **The subagent runs them; you
check the record.**`, the sentence "GREEN runs the full gate run, and the
test command unless a configured gate already runs it word for word." gains:
"and nothing in front of the full run on the closing tree, `--fast`
included." No `$1` is added or removed (HARNESS-150 owns those).

**C-4. The `quick look` scan (AC-5).** Four files:
`.claude/agents/feature-developer.md`, `.claude/harness/procedure.md`,
`.claude/commands/complete-story.md`,
`.claude/skills/quality-gates/SKILL.md`. On `4986995` the words occur in two
of them: `feature-developer.md` line 85, and `quality-gates/SKILL.md` line 32
("the `--fast` runs that close RED and give GREEN its quick looks"). Line 67
of that skill ("lets RED, and GREEN while it works, ask the ... question") is
consistent with C-1 and may stay. Reword line 32 so that it says `--fast`
closes RED and serves GREEN while the code is still changing.

**C-5. The guard.** It lives in `.claude/tests/attest.test.sh`, beside
`fd_close_problem` (HARNESS-134 AC-5) and `green_close_problems` (AC-6 to
AC-8), and follows their shape: one line `<path>: <reason>` per site at most,
silent on a compliant tree, a compliant-by-construction fixture, and one
regression per reason. The reasons are the five quoted in AC-1 to AC-5, byte
for byte. Needles end where the code span ends, as `ATTEST_FULL` does, so
`gates.sh --fast` cannot satisfy a needle for the full run.
`FD_CLOSE_FAST_RE` and its reason `still closes GREEN with --fast` stay: a
step that *ends* GREEN with `--fast` is still the older defect.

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
