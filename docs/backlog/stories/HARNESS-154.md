---
id: HARNESS-154
title: CLAUDE.md keeps what every turn needs, and the rest is delivered where it is used
slug: claude-md-keeps-what-every-turn-needs-an
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-154-claude-md-keeps-what-every-turn-needs-an
depends_on: [HARNESS-153]      # true ordering: it moves text under the check HARNESS-153 builds. It shares procedure.md, the two developer agent files, the floors files and VERSION with HARNESS-147 to 152, 155 and 156: collisions, which touches: declares
touches: [CLAUDE.md, .claude/harness/procedure.md, .claude/agents/test-developer.md, .claude/agents/feature-developer.md, .claude/skills/parallel-stories/SKILL.md, .claude/tests/rules-map.conf, .claude/tests/rules-trim.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/attest.test.sh, .claude/tests/_lib.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the rules-trim suite and the suites that pin the moved paragraphs, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10
(evidence CX-1), first batch: `CLAUDE.md`. The decision to move text out of
the always-loaded context is settled. Which paragraphs, and to whom, is
HARNESS-153's Contract C-3, and this story implements its `CLAUDE.md` rows.

**Today (main at `6128275`).** `CLAUDE.md` is 14,085 bytes, sent on every
call of every agent. Five blocks of it serve one phase, one role or one
event:

| Rule (HARNESS-153 C-3) | Bytes | Acted on by | New home |
|---|---|---|---|
| `cm.two-stories` | 3,059 | a session starting a second story in a second worktree | `.claude/skills/parallel-stories/SKILL.md`, behind one line that stays |
| `cm.run.ci-local` | 659 | the orchestrator, before a PR opens | `procedure:GATES` |
| `cm.run.suites` | 390 | the orchestrator choosing the self-test; a test developer writing `# fixture-only:` | `procedure:GATES`, `test-developer.md` |
| `cm.run.code-vs-commit` | 350 | the orchestrator, before a PR opens | `procedure:GATES` |
| `cm.run.fast` | 330 | both developer roles, and the orchestrator in RED and GREEN | both agent files, `procedure:RED`, `procedure:GREEN` |

**After.** Those five are gone from `CLAUDE.md`, which is at most 10,400
bytes. Each is in every home its consumers are given, or the home already
said it and a `changed` row names the sentence that does.

**What stays, and why.** The law, the loop, the phase lock, the command
block, "Where things live", "Context discipline" and "Reporting to the
user" are `all`. The `mutate.sh` and machine-wide queue paragraphs are
`unclear` (HARNESS-153 C-3), so the check refuses to let them move.

**Is anything weaker? It must not be, and three criteria say so.** AC-1
holds every moved paragraph to a home its consumers are given. AC-3 holds
every existing assertion over the moved text to the same text at its new
home. AC-4 refuses a reference left pointing at the old place.

**Per-run cost: none added.** The check is HARNESS-153's, already in the
`rules-trim` suite. The saving is about 3,700 bytes off every call of every
agent; text added to an agent file or a procedure part is paid only by that
role or that phase.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh rules-trim selftest-needed attest`, and CI runs
every suite on the PR.

## Acceptance criteria

- **AC-1 (every moved paragraph is given to everyone who acts on it)** —
  Given the real tree after the move, when HARNESS-153's check runs, then it
  prints nothing: every unit of the five rules is in a home that delivers to
  each of its consumers, or has a `changed` row whose needle is there.
  *Control:* with `cm.run.fast`'s paragraph removed from
  `.claude/agents/feature-developer.md` alone, the check gives exactly one
  line, `cm.run.fast: role:feature-developer is not given <homes>`.
- **AC-2 (the consumers did not shrink)** — Given the registry, when the
  suite compares it with its own list, then the consumer column of all five
  rules is byte for byte HARNESS-153 C-3's, and the `unclear` rules
  `cm.run.mutate` and `cm.run.queue` still have `CLAUDE.md` as their only
  home. *Control:* a registry with `role:test-developer` removed from
  `cm.run.suites` fails the equality assertion.
- **AC-3 (no assertion was dropped to make room)** — Given the suites that
  pinned the moved paragraphs in `CLAUDE.md` (`selftest-needed` for
  `cm.run.suites` and `cm.run.code-vs-commit`, `attest` for `cm.run.fast`),
  when they run, then each such assertion still runs with its expected value
  unchanged and reads the paragraph at its new home, and no suite's floor is
  lower than before. *Control:* with the paragraph's wording changed at the
  new home, the assertion that pinned it in `CLAUDE.md` fails.
- **AC-4 (nothing points at the old place)** — Given every file under
  `.claude/` and `scripts/`, when the suite scans for the five moved
  paragraphs' old addresses (C-3's list of phrases), then none is found.
  *Control:* a fixture line "see `CLAUDE.md`, \"Two stories at once\""
  gives exactly one line, `<path>: points at text CLAUDE.md no longer
  holds`.
- **AC-5 (the pointer says when)** — Given `CLAUDE.md`, when the suite
  reads it, then one line names `.claude/skills/parallel-stories/SKILL.md`
  and says to read it before starting a second story in a second worktree,
  and the three rules an agent must hold before it has read the skill are
  still in `CLAUDE.md` word for word: "One worktree, one story, one lock",
  "`UNKNOWN` is not `clear`", and "Never read `UNKNOWN` as permission".
  *Control:* with the pointer line deleted, HARNESS-153's check gives
  `cm.two-stories: no line in the always-loaded text points at <path>`.
- **AC-6 (the saving)** — Given the tree after the move, when the suite
  measures `CLAUDE.md`, then it is at most 10,400 bytes. *Control:* the
  baseline file, 14,085 bytes, fails. The same assertion checks that no
  agent file grew by more than 1,200 bytes and no procedure part by more
  than 1,500, so the bytes were moved to their consumers and not copied to
  everyone.
- **AC-7 (a consumer's own `CLAUDE.md`)** — Given a `bootstrapped` or
  `adopted` tree, when the suites run, then every assertion on `CLAUDE.md`'s
  size or wording stands down through `left_pin`, exactly one assertion on
  every reading, and the assertions on the agent files, the procedure and
  the skill are judged. `LEFT_SINCE_CLAUDE_MD` names this story.

## Contract

**Writes:** `CLAUDE.md`, `.claude/harness/procedure.md`, `.claude/agents/test-developer.md`, `.claude/agents/feature-developer.md`, `.claude/skills/parallel-stories/SKILL.md`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/attest.test.sh`, `.claude/tests/_lib.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. What moves.** The five rules in Context, by HARNESS-153's unit ids.
A paragraph is moved whole. Where the home already says it, it is not
pasted a second time: a `changed` row names the sentence that says it, and
the reviewer reads each such row. Line numbers at `6128275`: 81-140,
194-199, 201-205, 207-216, 218-223.

**C-2. The pointer and what stays beside it.** `## Two stories at once`
keeps its heading and, under it, only:

- "**One worktree, one story, one lock.**" and the sentence after it;
- "**`UNKNOWN` is not `clear`.**" and "Never read `UNKNOWN` as permission."
  with the sentence that explains the exit status;
- the pointer line: before starting a second story in a second worktree,
  read `.claude/skills/parallel-stories/SKILL.md`.

Everything else in the section goes to the skill, verbatim. The skill's
frontmatter `description` says when to use it in the same words as the
pointer line. The command block under `## Running things` is unchanged,
including its `plan.sh conflicts` line.

**C-3. Old addresses AC-4 scans for.** The phrases
`"Two stories at once"`, `CLAUDE.md's "Running things"` followed by any of
`--suites`, `ci-local` or `--fast`, and any sentence of the five rules
quoted with `CLAUDE.md` named as its source. RED greps the tree for the
real referrers and lists them here; `lead-po.md` line 233's section is
HARNESS-156's.

**C-4. The pins that move (AC-3).** Found by grep at `6128275`:
`selftest-needed.test.sh` pins "maps a changed path" and "judges the
**code**"; `attest.test.sh` pins "exists because RED" and "GREEN closes
with the full run". RED lists every assertion title that reads one of the
five paragraphs, before and after, and the list is the evidence for DV-2.
`run-queue.test.sh`, `story.test.sh`, `mutate.test.sh`, `lib.test.sh` and
`reporting.test.sh` pin text that stays; they are not written.

**C-5. Sizes (settled).** 14,085 bytes today. The five rules are 4,788
bytes; the pointer and the three kept rules of C-2 are about 750. The bound
of 10,400 leaves about 350 bytes of slack. It is a floor on the saving, not
a target: if a paragraph turns out to have a consumer C-3 of HARNESS-153
did not list, it stays, and the bound is an `## Amendments` question for
the user. A rule is never moved to meet the number.

**C-6. Oracle partition.** Every criterion is **mechanical**. The consumer
table and the byte bounds are **settled**: read them out.

## Deferred verifications

**DV-1. A moved rule taken away from one consumer, on the real tree.**
With `cm.run.fast`'s paragraph deleted from the real
`.claude/agents/feature-developer.md`, AC-1's assertion over the real tree
**must** fail with `cm.run.fast: role:feature-developer is not given ...`.
RED cannot run this: in RED the paragraph is not in that file yet. It is
the defect this story could introduce, put back, and the probe against a
real line. **Owner: GATES.** Run it with `bash scripts/mutate.sh` against
`bash scripts/selftest.sh rules-trim`; the `sed` expression names the
paragraph's first and last line as GREEN wrote them. Paste the failing
assertion and the restore line here.

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh selftest-needed attest rules-trim` on
the baseline commit and on the story's tree, and compare the assertion
titles. Every baseline title **must** appear after, unchanged or with only
the file name in it changed, each passing. RED cannot run the "after" half.
**Owner: GATES.** Paste the two counts per suite and the list of titles
that changed. This is a comparison, not a mutation.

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

Planned by `bash scripts/plan.sh write HARNESS-154` from `.claude/harness/models.conf`.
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

- **`rules.md`** (HARNESS-155) and **`lead-po.md`** (HARNESS-156).
- **The `mutate.sh` and queue paragraphs, the command block, the law.**
  They stay.
- **Rewording a moved rule.** Moved whole, or shown as already said.
- **Consumer projects' `CLAUDE.md`.** A refresh leaves that file; the
  saving reaches a consumer when its copy is merged by hand.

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
- The skill is a pointer home, the weakest kind HARNESS-153 allows: the
  agent has to choose to read it. It is used here only for a capability
  `CLAUDE.md` itself calls "not the default", with the three rules that
  must hold before the skill is read kept always-loaded (AC-5).
- Follow-up for the next audit round, not a criterion: first-turn input
  tokens of a subagent dispatch before and after.
