---
id: HARNESS-155
title: rules.md keeps what every agent needs, and role and phase rules move to that role or phase
slug: rules-md-keeps-what-every-agent-needs-an
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-155-rules-md-keeps-what-every-agent-needs-an
depends_on: [HARNESS-153]      # true ordering: it moves text under the check HARNESS-153 builds. It shares procedure.md, test-developer.md, lead-po.md, the registry, the floors files and VERSION with HARNESS-147 to 152, 154 and 156: collisions, which touches: declares
touches: [.claude/harness/rules.md, .claude/harness/procedure.md, .claude/agents/test-developer.md, .claude/agents/lead-po.md, .claude/skills/tdd-cycle/reference/cases.md, .claude/tests/rules-map.conf, .claude/tests/rules-trim.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the rules-trim suite and the suites that pin the moved paragraphs, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10
(evidence CX-1), second batch: `.claude/harness/rules.md`. The decision to
move text out of the always-loaded context is settled. Which paragraphs, and
to whom, is HARNESS-153's Contract C-3, and this story implements its
`rules.md` rows.

**Today (main at `6128275`).** `rules.md` is 23,987 bytes, imported into
`CLAUDE.md` and so sent on every call of every agent. Five blocks of it are
acted on by one role, or by the orchestrator, or by nobody:

| Rule (HARNESS-153 C-3) | Bytes | Acted on by | New home |
|---|---|---|---|
| `ru.models` | about 2,350 | the orchestrator when it dispatches; the Lead PO when it plans or adjudicates | a procedure part both story commands print; `lead-po.md` |
| `ru.red-manifest` | about 1,470 | the Test Developer, when a manifest or config write is needed in RED | `test-developer.md` |
| `ru.red-manifest.stop` | about 450 | the Test Developer; the orchestrator in RED | `test-developer.md`, `procedure:RED` |
| `ru.classify` | 1,592 | the Test Developer writing a guard over the tree | `test-developer.md` |
| `ru.bootstrap` | about 480 | the Lead PO under SCAFFOLD | `lead-po.md`, which already carries most of it |
| `ru.history` | about 1,500 (estimate) | nobody at the moment of acting: it is the evidence, not the rule | `.claude/skills/tdd-cycle/reference/cases.md`, where each case already is |

**After.** `rules.md` is at most 17,900 bytes. Each rule sentence that was
there is in every home its consumers are given. Each non-negotiable keeps
its rule sentence and its pointer to the case; the sentences that only
retell the case are in `cases.md`.

**What stays, and why.** Path ownership and its table, `.gitignore`, the
phase permission table, every non-negotiable's rule, "Reporting to the
user", the first sentence of the model section (all five agent files cite
it as "`rules.md` says why") and the first two sentences of the bootstrap
exception (they stop the ownership table contradicting SCAFFOLD) are `all`.
"Portability" and "Mutation work per story" are `unclear` (HARNESS-153
C-3), so the check refuses to let them move.

**Is anything weaker? It must not be, and four criteria say so.** AC-1
holds every moved paragraph to a home its consumers are given. AC-2 keeps
the consumer list from shrinking. AC-3 holds HARNESS-087's "every rule is
present" assertions to the new homes. AC-4 holds every non-negotiable's
rule sentence in `rules.md`.

**Per-run cost: none added.** The check is HARNESS-153's.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh rules-trim dispatch`, and CI runs every suite on
the PR.

## Acceptance criteria

- **AC-1 (every moved paragraph is given to everyone who acts on it)** —
  Given the real tree after the move, when HARNESS-153's check runs, then it
  prints nothing: every unit of the six rules is in a home that delivers to
  each of its consumers, or has a `changed` row whose needle is there.
  *Control:* with `ru.red-manifest.stop`'s paragraph removed from the
  procedure's RED part alone, the check gives exactly one line,
  `ru.red-manifest.stop: orchestrator:RED is not given <homes>`.
- **AC-2 (the consumers did not shrink)** — Given the registry, when the
  suite compares it with its own list, then the consumer column of the six
  rules is byte for byte HARNESS-153 C-3's, and `ru.portability` and
  `ru.mutation-budget` still have `rules.md` as their only home. *Control:*
  a registry with `role:lead-po` removed from `ru.models` fails the equality
  assertion.
- **AC-3 (HARNESS-087's presence assertions follow the text)** — Given
  `rules-trim`'s list of rule opening lines, when the suite runs, then each
  opening line it found at column 0 of `rules.md` before is found at column
  0 of `rules.md` or of a home the registry declares for that rule, the
  count of such assertions is unchanged, and no suite's floor is lower.
  *Control:* with "**RED may declare a test dependency, and only a test
  dependency.**" deleted from `test-developer.md`, exactly that assertion
  fails.
- **AC-4 (every non-negotiable keeps its rule)** — Given `rules.md` after
  the move, when the suite reads `# Non-negotiables`, then every unit of it
  whose rule is not `ru.history` is still there, unchanged, and every
  pointer `rules-trim` extracts (HARNESS-092's list) still resolves to a
  heading of `cases.md`. *Control:* a fixture in which a rule sentence of
  the needle paragraph was cut along with its history gives that unit's
  line from HARNESS-153's check.
- **AC-5 (history went to the cases, not to nowhere)** — Given each
  `ru.history` unit, when the check runs, then its text, or a `changed`
  row's needle saying the same thing, is in `cases.md` under the heading
  the rule's pointer names. *Control:* a `changed` row whose needle is not
  in `cases.md` gives one line.
- **AC-6 (nothing points at the old place)** — Given every file under
  `.claude/` and `scripts/`, when the suite scans for citations of the moved
  text in `rules.md` (C-3's list), then none is found, and the five agent
  files' "`.claude/harness/rules.md` says why" still has its sentence in
  `rules.md`. *Control:* a fixture line "`rules.md`, \"RED may declare a
  test dependency\"" gives exactly one line, `<path>: points at text
  rules.md no longer holds`.
- **AC-7 (the saving, and where the bytes went)** — Given the tree after
  the move, when the suite measures it, then `rules.md` is at most 17,900
  bytes and its line count is under `rules-trim`'s cap; `test-developer.md`
  grew by at most 3,700 bytes, `lead-po.md` by at most 3,000, the procedure
  part that takes `ru.models` by at most 2,500 and the RED part by at most
  600. *Control:* the baseline `rules.md`, 23,987 bytes, fails.

## Contract

**Writes:** `.claude/harness/rules.md`, `.claude/harness/procedure.md`, `.claude/agents/test-developer.md`, `.claude/agents/lead-po.md`, `.claude/skills/tdd-cycle/reference/cases.md`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. What moves.** The six rules in Context, by HARNESS-153's unit ids.
Line numbers at `6128275`: 18-29 after "directly, under SCAFFOLD.", 47-78,
82-117 after the first sentence, 134-158, 160-163, and the history
sentences HARNESS-153 C-2 cut out. A paragraph is moved whole. Where the
home already says it, a `changed` row names the sentence that does:
`lead-po.md` already has "**The bootstrap exception.**" (line 27) and
"**Record the resolved model of every dispatch in the story**";
`test-developer.md` and `tdd-cycle` already carry test-dependency material
(audit CX-2). RED reads each home and decides paste or `changed`, row by
row, and the reviewer reads every `changed` row.

**C-2. `ru.models` in the procedure.** It goes in a part both story
commands print on every invocation (HARNESS-153 C-5 names them). The
heading `# The model each agent runs on` and its first sentence stay in
`rules.md`, followed by one line saying the per-phase plan is
`models.conf` and the rest is in the procedure and in `lead-po.md`.
`dispatch.test.sh` pins the heading; it stays.

**C-3. Old addresses AC-6 scans for.** A citation of `rules.md` followed
within the same sentence by any of: "RED may declare", "test dependency",
"`__probe_`", "classify", "bootstrap exception" where the cited text is the
inventory rule, "GREEN and GATES never move", "per-phase plan". RED greps
the tree for the real referrers and lists them here. The procedure's and
the commands' citations of `rules.md`, "Mutation work per story" and
"Reporting to the user" are untouched: both stay.

**C-4. The pins that move (AC-3).** `rules-trim.test.sh` line 98 onward
holds `PREFIXES`, the rule opening lines HARNESS-087 found in `rules.md`.
For a rule that moves, the assertion's file becomes the registry's home for
that rule; the title keeps its wording apart from the file name. RED lists
each one here. `boundaries.test.sh` and `settings.test.sh` name
"bootstrap exception" and "Portability" in comments and fixtures only.

**C-5. History.** A sentence is history when it retells what happened
("Four in one day, across two repositories", "Three in one round, in this
repository, all in guards whose suites were green", "None of the three was
reachable from the fixtures") and its paragraph still states the rule
without it. A sentence that tells the reader what to do is a rule and
stays, whatever paragraph it is in: "mutate a REAL line of the tree with
`scripts/mutate.sh` and watch whether the guard fires" stays. HARNESS-153
C-2 has the cut list; if RED finds a sentence there that instructs, it
moves it back to its rule and says so.

**C-6. Sizes (settled).** 23,987 bytes today; the five blocks with a named
consumer are about 6,340, so 17,900 is met without counting history. It is
a floor on the saving, not a target. If a block turns out to have a
consumer HARNESS-153 C-3 did not list, it stays, and the bound is an
`## Amendments` question for the user. `rules-trim`'s `CAP` (370 lines)
may be lowered to the measured count in the same commit; never raised.

**C-7. Oracle partition.** Every criterion is **mechanical**. The consumer
table and the byte bounds are **settled**: read them out.

## Deferred verifications

**DV-1. A moved rule taken away from its role, on the real tree.** With
the paragraph beginning "**RED may declare a test dependency, and only a
test dependency.**" deleted from the real
`.claude/agents/test-developer.md`, AC-1's assertion over the real tree
**must** fail with `ru.red-manifest: role:test-developer is not given
...`, and AC-3's presence assertion for that opening line must fail too.
RED cannot run this: in RED the paragraph is not in that file yet. It is
the defect this story could introduce, put back, and the probe against a
real line. **Owner: GATES.** Run it with `bash scripts/mutate.sh` against
`bash scripts/selftest.sh rules-trim`. Paste both failing assertions and
the restore line here.

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh rules-trim dispatch` on the baseline
commit and on the story's tree, and compare the assertion titles. Every
baseline title **must** appear after, unchanged or with only the file name
in it changed, each passing. RED cannot run the "after" half. **Owner:
GATES.** Paste the two counts per suite and the titles that changed. This
is a comparison, not a mutation.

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

Planned by `bash scripts/plan.sh write HARNESS-155` from `.claude/harness/models.conf`.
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

- **`CLAUDE.md`** (HARNESS-154) and **`lead-po.md`'s orchestrating
  sections** (HARNESS-156).
- **"Portability" and "Mutation work per story".** They stay.
- **The phase guard's denial text** (audit CX-1 proposed it as a home for
  the RED-manifest rule). It would change a hook every Bash call runs; the
  Test Developer's own definition is given to it on every call already.
- **Rewording a rule.** Moved whole, or shown as already said.
- **Splitting `tdd-cycle`** (audit CX-3). Not planned in this round.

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
- The audit's 44% counted "Mutation work per story", "Portability" and the
  queue and `mutate.sh` paragraphs. HARNESS-153 records those as `unclear`,
  so the two move stories together take about 10,000 bytes of 38,072, about
  27%, and more once history is counted.
- `test-developer.md` grows by about 3,500 bytes, sent on every call of a
  Test Developer dispatch. That is the price of giving the rule to the role
  that acts on it, and it is paid by one role of five.
