---
id: HARNESS-156
title: The orchestrating rules in lead-po.md move to the procedure the orchestrator is given
slug: the-orchestrating-rules-in-lead-po-md-mo
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-156-the-orchestrating-rules-in-lead-po-md-mo
depends_on: [HARNESS-153, HARNESS-154]      # true ordering: it moves text under HARNESS-153's check, and its worktree rules go into the skill HARNESS-154 creates. It shares procedure.md, lead-po.md, the registry, the floors files and VERSION with HARNESS-147 to 150 and 155: collisions, which touches: declares
touches: [.claude/agents/lead-po.md, .claude/harness/procedure.md, .claude/skills/parallel-stories/SKILL.md, .claude/tests/rules-map.conf, .claude/tests/rules-corpus.txt, .claude/tests/rules-trim.test.sh, .claude/tests/attest.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/procedure.test.sh, .claude/tests/reporting.test.sh, .claude/tests/story.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the rules-trim suite and the five suites that pin the moved sections, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10,
evidence CX-2. The decision is settled: orchestrating text belongs where the
orchestrator is given it. The audit's two measurements under it are to be
verified by RED, not assumed (Contract C-1).

**Today (main at `6128275`).** `.claude/agents/lead-po.md` is 18,334 bytes.
Two of its sections tell an orchestrator how to dispatch and verify:
`## Orchestrating` (6,980 bytes, from line 125) and `## More than one
worktree` (4,124 bytes, from line 233). Together 11,104 bytes, 61% of the
file.

- **They are sent to a reader told not to use them.** A `lead-po` subagent
  gets the whole file on every call, and the same file tells it "you
  dispatch no agent, set no phase". 191 `lead-po` dispatches since 11-30,
  all on the PLANNED, DIFF-REVIEW, REVIEW and ADJUDICATE rows.
- **They are not sent to the reader they are for.** The orchestrator is the
  main session. The audit found no command, procedure or `CLAUDE.md` line
  that loads `lead-po.md` into it. So this is a reachability defect today,
  and HARNESS-153's check, pointed at these sections, is what shows it.

**After.** Every paragraph of the two sections is in the procedure part of
each phase that acts on it, or in the parallel-stories skill, or was already
there and a `changed` row names the sentence. `lead-po.md` keeps what a
`lead-po` subagent itself acts on.

**The cost that could cancel the saving.** Text added to the procedure is
sent to the main session, whose calls are the largest (about 212k tokens
each). So AC-5 bounds what any one phase's procedure may grow by. Most of
these paragraphs should already be in the procedure in other words; if the
remainder does not fit the bound, the story stops and says so.

**Is anything weaker? It must not be.** AC-1 and AC-2 hold every paragraph
to a home its consumer is given; AC-3 holds the existing assertions to the
text at its new home; AC-4 keeps in `lead-po.md` what a subagent acts on.

**Per-run cost: none added.** The check is HARNESS-153's.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh rules-trim attest dispatch procedure reporting
story`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (the two sections are in the corpus)** — Given `lead-po.md` as it
  is when RED starts, when the suite reads the corpus, then it holds one
  unit per paragraph of `## Orchestrating` and `## More than one worktree`
  under the rule ids of Contract C-2, cut by HARNESS-153 C-2's rule, and
  the pinned unit count rises by exactly that many. *Control:* HARNESS-153
  AC-1's, over the larger corpus.
- **AC-2 (every paragraph is given to the orchestrator that acts on it)** —
  Given the real tree after the move, when HARNESS-153's check runs, then
  it prints nothing: each unit is in a home that delivers to each consumer
  C-2 names, or has a `changed` row whose needle is there. *Control:* with
  the "report of success is a claim" unit removed from the procedure's
  GREEN part alone, the check gives exactly one line,
  `po.orch.claim: orchestrator:GREEN is not given <homes>`. *Control on
  today's defect:* run over the tree as it is when RED starts, with C-2's
  consumers and `lead-po.md` as the only home, the check gives one line per
  rule whose consumer is an orchestrator.
- **AC-3 (no assertion was dropped to make room)** — Given the five suites
  that pin text of the two sections (`attest`, `dispatch`, `procedure`,
  `reporting`, `story`), when they run, then each such assertion still runs
  with its expected value unchanged and reads the text at its new home, and
  no suite's floor is lower. *Control:* with the pinned wording changed at
  the new home, the assertion that pinned it in `lead-po.md` fails.
- **AC-4 (the subagent keeps what it acts on)** — Given `lead-po.md` after
  the move, when the suite reads it, then it still holds, unchanged, the
  sections `## You write`, `## Skills you rely on`, `## Interviewing`,
  `## Decomposing`, `## When you are dispatched inside a story` and
  `## When you are blocked`, and every unit C-2 gives the consumer
  `role:lead-po`. *Control:* a fixture with the `required_gates` paragraph
  removed from `lead-po.md` gives
  `po.orch.required-gates: role:lead-po is not given <homes>`.
- **AC-5 (the saving, net)** — Given the tree after the move, when the
  suite measures it, then `lead-po.md` is at least 9,500 bytes smaller than
  when RED started, and for each phase the text `procedure.sh` prints for a
  story in that phase is at most 2,500 bytes larger than when RED started.
  *Control:* a fixture procedure with both sections pasted whole into the
  common part fails the second half, for every phase.
- **AC-6 (nothing points at the old place)** — Given every file under
  `.claude/` and `scripts/`, when the suite scans for
  "`lead-po.md`" followed in the same sentence by "Orchestrating" or "More
  than one worktree", then none is found. *Control:* one fixture line gives
  one line of output.

## Contract

**Writes:** `.claude/agents/lead-po.md`, `.claude/harness/procedure.md`, `.claude/skills/parallel-stories/SKILL.md`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-corpus.txt`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/procedure.test.sh`, `.claude/tests/reporting.test.sh`, `.claude/tests/story.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. Two audit claims to verify, not assume.** (a) No command, procedure
or `CLAUDE.md` line loads `lead-po.md` into the main session: RED greps for
it and for an `agent:` key in the two story commands' frontmatter, and
writes what it found. If the main session does load the file, stop and
return to the orchestrator: the story's premise is wrong. (b) The byte
counts, re-measured on the tree RED starts from (HARNESS-155 adds to this
file first).

**C-2. Rules and consumers (settled: read out, do not re-derive).**

| Rule id | Text of `lead-po.md` at `6128275` | Consumers |
|---|---|---|
| `po.orch.dispatch` | "For each phase, dispatch the specialist" with its list, "Dispatch each one on the model", "**Record the resolved model of every dispatch in the story**" | `orchestrator:RED`, `orchestrator:GREEN`, `orchestrator:GATES`, `orchestrator:REVIEW`, `orchestrator:PLANNED` |
| `po.orch.lock` | "Between phases, move the lock" | the same five |
| `po.orch.close` | "When a story closes, and at the end of every run" | `orchestrator:REVIEW` |
| `po.orch.long-runs` | "The two long runs" | `orchestrator:GREEN`, `orchestrator:GATES` |
| `po.orch.claim` | "**A report of success is a claim.**" | `orchestrator:RED`, `orchestrator:GREEN`, `orchestrator:GATES` |
| `po.orch.adjudicate` | "**A claim that the contract is wrong is adjudicated by a fresh dispatch**" | the same five |
| `po.orch.mutation` | "**A claim that the suite is rigorous is checked by a mutation you run.**" | `orchestrator:GATES` |
| `po.orch.discovery` | "**A claim about what a runner discovers is checked by running the runner.**" | `role:lead-po`, `orchestrator:GATES` |
| `po.orch.required-gates` | "When a story's acceptance criteria can only be checked by a gate marked `optional`" | `role:lead-po`, `orchestrator:PLANNED` |
| `po.worktrees` | all of `## More than one worktree` | `on-event:second-worktree` |

A rule with `role:lead-po` stays in `lead-po.md` and is also given to the
orchestrator. `po.worktrees` goes to
`.claude/skills/parallel-stories/SKILL.md` (HARNESS-154), whose pointer
line in `CLAUDE.md` already names the event; its first paragraph,
"**Parallelism is a capability, not the default.**", is the orchestrator's
too and goes with it.

**C-3. Paste or `changed`.** `procedure.md` already carries the steps the
sections describe (GATES step 4's `attest.sh check`, the adjudication
dispatch, the mutation check). For each unit RED reads the phase's part
and decides: the part says it (a `changed` row with the sentence that
does), or it does not (the paragraph is pasted). HARNESS-147 and 148
rewrite parts of `procedure.md` first; read the file as it is then. The
reviewer reads every `changed` row: a needle that says less than the
paragraph did is a rule lost.

**C-4. What `lead-po.md` says in their place.** Two lines under "When you
are dispatched inside a story": the orchestrating rules are in the
procedure the orchestrator is given (`bash scripts/procedure.sh <id>`), and
the rules for more than one worktree are in the parallel-stories skill.
The system prompt line "`## Orchestrating` below is the orchestrator's
work" is reworded to match.

**C-5. The pins that move (AC-3).** By grep at `6128275`: `attest`,
`dispatch`, `procedure`, `reporting` and `story` name `## Orchestrating`;
`attest` and `dispatch` name "More than one worktree"; `dispatch` pins
"Verification is a ladder". RED lists every assertion title that reads
either section, before and after; the list is the evidence for DV-2.

**C-6. The bounds (settled).** 9,500 of 11,104 leaves room for C-4's lines
and the two `role:lead-po` rules that stay. 2,500 bytes per phase is about
625 tokens on each main-session call of that phase; the saving is about
2,400 tokens on each of about 47 `lead-po` calls per story (audit CX-2).
If the pasted remainder does not fit 2,500 for some phase, stop: that is a
finding about the procedure, and the bound is an `## Amendments` question
for the user.

**C-7. Oracle partition.** Every criterion is **mechanical**. C-2 and the
bounds are **settled**: read them out.

## Deferred verifications

**DV-1. A moved rule taken away from the orchestrator, on the real tree.**
With the paragraph that carries `po.orch.mutation` deleted from the real
`.claude/harness/procedure.md`, AC-2's assertion over the real tree
**must** fail with `po.orch.mutation: orchestrator:GATES is not given
...`. RED cannot run this: in RED the registry does not name the procedure
as that rule's home yet. It is the defect this story could introduce, put
back, and the probe against a real line. **Owner: GATES.** Run it with
`bash scripts/mutate.sh` against `bash scripts/selftest.sh rules-trim`.
Paste the failing assertion and the restore line here.

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh attest dispatch procedure reporting
story rules-trim` on the commit RED started from and on the story's tree,
and compare the assertion titles. Every earlier title **must** appear
after, unchanged or with only the file name in it changed, each passing.
RED cannot run the "after" half. **Owner: GATES.** Paste the two counts
per suite and the titles that changed. This is a comparison, not a
mutation.

Budget (`rules.md`, "Mutation work per story"): DV-1 only.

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

Planned by `bash scripts/plan.sh write HARNESS-156` from `.claude/harness/models.conf`.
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

- PLANNED (2026-12-08): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports. One planning dispatch wrote HARNESS-153 to 160 from the runtime audit, round 2 ("careful" group), with the session on `main` and no story active; it was not dispatched from inside `/advance-story`. No override was stated in its brief.
## Out of scope

- **The duplicated generator and needle material in `test-developer.md`
  and `tdd-cycle`** (audit CX-2's last paragraph). Removing a copy from a
  role's own definition needs a guarantee that every dispatch loads the
  skill, and 4 of 94 did not.
- **Splitting the skills** (audit CX-3). Not planned in this round.
- **Making the main session load `lead-po.md`.** That would send 18 KB to
  the largest calls there are.
- **Rewording a rule.** Moved whole, or shown as already said.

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

- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- The saving here is small (audit: about 0.3% of input tokens). The reason
  to do it is the second bullet of Context: these rules reach nobody who
  acts on them unless the procedure repeats them.
