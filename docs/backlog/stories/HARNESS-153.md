---
id: HARNESS-153
title: Every always-loaded rule has an id, its consumers and a home, and a check fails when one is lost or unreachable
slug: every-always-loaded-rule-has-an-id-its-c
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-153-every-always-loaded-rule-has-an-id-its-c
depends_on: []      # none. HARNESS-154, 155 and 156 depend on this one. It shares the floors files and VERSION with HARNESS-147 to 152 and 157 to 160: collisions, which touches: declares
touches: [.claude/tests/rules-map.conf, .claude/tests/rules-corpus.txt, .claude/tests/rules-trim.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the rules-trim suite, which CI runs in full on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10
(evidence CX-1): `CLAUDE.md` plus `rules.md` is 38,072 bytes, sent on every
call of every agent, and a large share of it serves one phase or one role.
The decision to move that share is settled. **This story moves nothing.** It
builds the check that makes the moves safe, and HARNESS-154, 155 and 156 make
the moves under it.

**The risk the moves carry.** A rule ends up in a file the agent acting under
it does not read, and nothing notices. No suite reads `CLAUDE.md` to decide a
verdict, so a lost or misplaced rule fails no test today.

**What this story adds.** Three things, all under `.claude/tests/`:

- a **corpus**: every paragraph of today's `CLAUDE.md` and `rules.md`, one
  per line, each under a stable unit id;
- a **registry**: for each rule, who acts under it (its consumers) and which
  file holds it (its home);
- a **check**, in the `rules-trim` suite that already reads `rules.md`:
  every corpus unit is still present in a declared home (nothing lost), and
  every home is one its consumers are given without choosing to read it, or
  one the always-loaded text points at by name (nothing unreachable).

A rule whose consumers are unclear is recorded as `unclear`, and the check
refuses to let it leave the always-loaded text.

**What counts as "given".** Measured, not assumed (audit CX-2, CX-3):

| Home | Who is given it | Evidence |
|---|---|---|
| `CLAUDE.md`, `rules.md` | every agent, every call | the first request of every subagent opens with both |
| `.claude/agents/<role>.md` | that role, every call | it is the subagent's system prompt |
| a part of `procedure.md` | the session running `/advance-story` or `/complete-story`, in that phase | `procedure.sh` prints it |
| a skill | whoever chooses to load it | 90 of 94 `test-developer` dispatches loaded `tdd-cycle`; 14 of 151 `feature-developer` dispatches did |

So a skill is never a sufficient home by itself. It counts only as a
**pointer** home: the always-loaded text keeps one line that names the file
and the event at which to read it.

**Is anything weaker? No.** No file an agent reads changes in this story.
The check is static text comparison in a suite that already runs.

**Per-run cost.** A few hundred substring tests in bash and at most ten
processes per `rules-trim` run, bounded by AC-6. Nothing is added to a gate
run, a hook call or a CI step.

**The gate that fails if this story breaks:** every gate in this
repository's `project.conf` has an empty command. The artifact is judged by
`bash scripts/selftest.sh rules-trim`, and CI runs every suite on the PR.

## Acceptance criteria

- **AC-1 (the corpus is today's text)** — Given the baseline commit named in
  Contract C-1, when the suite reads `.claude/tests/rules-corpus.txt`, then
  it holds exactly one line per paragraph unit (C-2) of the baseline's
  `CLAUDE.md` and `.claude/harness/rules.md`, in file order, each line
  `<unit id><TAB><normalised text>`, with no unit id repeated, and the count
  equals the number the suite pins. *Control:* a fixture corpus with one line
  removed gives exactly one line, `corpus: <n> units, expected <N>`; a
  fixture with a repeated unit id gives exactly one line,
  `<unit id>: listed twice`.
- **AC-2 (nothing is lost)** — Given a tree, when the check runs, then every
  corpus unit's normalised text is found in the normalised text of at least
  one home its rule declares, or the unit has a `changed` row (C-4) whose
  needle is found in a declared home. The real tree prints nothing.
  *Controls,* each over a fixture that is otherwise compliant and each giving
  exactly one line: a unit's paragraph deleted from its home
  (`<unit id>: not in <homes>`); the same paragraph present only in a file
  that is not a declared home (the same line: presence elsewhere does not
  count); a `changed` row whose needle is absent
  (`<unit id>: its changed text is not in <home>`).
- **AC-3 (nothing is unreachable)** — Given the registry, when the check
  runs, then for every rule and every consumer it names, at least one
  declared home that delivers to that consumer (C-5's table) holds every unit
  of the rule. The real tree prints nothing. *Controls,* one line each: a
  rule with consumer `role:test-developer` whose only home is
  `.claude/agents/feature-developer.md`
  (`<rule id>: role:test-developer is not given <homes>`); a rule with
  consumer `all` whose only home is `procedure:GATES`; a rule with consumer
  `unclear` whose home is anything but `CLAUDE.md` or `rules.md`; a rule
  split so that one of its units is in a delivering home and another is not.
- **AC-4 (a pointer is a line that names the file)** — Given a rule whose
  home is a pointer home, when the check runs, then the always-loaded text
  holds the rule's trigger line and that line contains the home's path.
  *Controls,* one line each: the trigger line absent
  (`<rule id>: no line in the always-loaded text points at <path>`); the
  trigger line present but naming another path; a pointer home declared for
  a rule whose consumers include `all` or `unclear`.
- **AC-5 (the registry is closed and recorded twice)** — Given the registry,
  when the check runs, then every unit's rule has exactly one `rule` row,
  every `rule` row has at least one unit, every consumer and home token is
  one C-5 lists, and the real tree's `rule` rows equal the list the suite
  itself carries, row for row. *Controls,* one line each: an unknown
  consumer token; an unknown home token; a unit whose rule has no row; and,
  over the real registry with one rule's `role:` consumer deleted, the
  equality assertion fails. A consumer dropped to make a move pass is then
  an edit in two files, as a lowered floor is.
- **AC-6 (it costs processes, not time, and few)** — Given the real tree,
  when the check function runs under `set -x`, then it starts at most 10
  external processes, and the number does not grow with the corpus.
  *Control:* the same counter over a loop that runs `grep` once per unit
  reports at least the unit count, so the counter can see a per-unit fork.
- **AC-7 (a consumer's own `CLAUDE.md` is not judged)** — Given a tree that
  `left_reading` calls `bootstrapped` or `adopted`, when the check runs,
  then a unit whose only home is `CLAUDE.md` is not judged, through
  `left_pin` (exactly one assertion on every reading), and a unit homed in a
  file a refresh replaces is judged as on the template. *Control:* a
  bootstrapped fixture whose `CLAUDE.md` lacks a unit prints nothing; the
  same fixture with a unit deleted from `rules.md` prints that unit's line.

## Contract

**Writes:** `.claude/tests/rules-map.conf`, `.claude/tests/rules-corpus.txt`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen; this section is
not.

**C-1. The baseline.** `main` as it is when RED starts; write the commit
here. Planned against `6128275` (release 165): `CLAUDE.md` 14,085 bytes,
`.claude/harness/rules.md` 23,987 bytes. HARNESS-147 to 152 do not touch
either file. If either file differs from `6128275` when RED starts, RED says
so and uses the newer text.

**C-2. A paragraph unit.** A maximal run of non-blank lines of the file.
A column-0 line beginning `#` outside a fence is a heading and is not a unit:
headings change when text moves. A fenced block is one unit per run of
non-blank lines inside it, fence lines included. Normalised text is the
unit's lines joined with one space, leading and trailing space removed, every
run of whitespace made one space. A home's normalised text is the whole file
treated the same way, so a paragraph re-wrapped or re-indented at its new
home is still found.

Some paragraphs hold sentences with different consumers, and their units
are cut at sentence ends. RED lists the exact cuts here. They are:

- the paragraphs that mix a rule with its case history (audit CX-1's
  last row), so the history sentences are units of their own: in
  `# Non-negotiables`, the needle paragraph from "Four in one day", and
  the "probed against the tree" paragraphs holding "Three in one round"
  and "This is law rather than a comment";
- `rules.md` 18-29: the first two sentences of the bootstrap exception,
  to "directly, under SCAFFOLD.", say that the exception exists and are
  `all`; the rest is its price and is the Lead PO's;
- `rules.md` 82-83: the first sentence of `# The model each agent runs
  on`, which all five agent files cite as "`rules.md` says why", is
  `all`; the rest of the section is the orchestrator's and the Lead PO's.

Unit ids are `<rule id>/<k>`, `k` from 1 in file order within the rule.

**C-3. Rules and consumers (settled: read out, do not re-derive).** Rule ids
are slugs. Every paragraph not in the table belongs to a rule whose consumer
is `all`, one rule per `#`/`##` section, named `cm.<section>` or
`ru.<section>`. Line numbers are `6128275`'s.

| Rule id | Text | Consumers |
|---|---|---|
| `cm.two-stories` | `CLAUDE.md` 81-140, `## Two stories at once` | `on-event:second-worktree` |
| `cm.run.suites` | `CLAUDE.md` 194-199, "`--suites` maps a changed path" | `orchestrator:GATES`, `role:test-developer` |
| `cm.run.code-vs-commit` | `CLAUDE.md` 201-205, "`gates.sh` judges the **code**" | `orchestrator:GATES` |
| `cm.run.ci-local` | `CLAUDE.md` 207-216, "`ci-local.sh` runs the whole CI sequence" | `orchestrator:GATES` |
| `cm.run.fast` | `CLAUDE.md` 218-223, "`--fast` exists because" | `role:test-developer`, `role:feature-developer`, `orchestrator:RED`, `orchestrator:GREEN` |
| `cm.run.mutate` | `CLAUDE.md` 188-192, "`mutate.sh` exists because" | `unclear` |
| `cm.run.queue` | `CLAUDE.md` 225-230, the machine-wide queue | `unclear` |
| `ru.bootstrap` | `rules.md` 18-29 after its first two sentences: the inventory and what refuses the PR | `role:lead-po` |
| `ru.portability` | `rules.md` 41-45 | `unclear` |
| `ru.classify` | `rules.md` 47-78, "A test that needs this answer" and the `__probe_` convention | `role:test-developer` |
| `ru.models` | `rules.md` 80-117 after its first sentence | `orchestrator:PLANNED`, `orchestrator:RED`, `orchestrator:GREEN`, `orchestrator:GATES`, `orchestrator:REVIEW`, `role:lead-po` |
| `ru.red-manifest` | `rules.md` 134-158, from "RED may declare a test dependency" through the two limits | `role:test-developer` |
| `ru.red-manifest.stop` | `rules.md` 160-163, "When RED needs something the manifest cannot carry" | `role:test-developer`, `orchestrator:RED` |
| `ru.mutation-budget` | `rules.md` 305-332, `# Mutation work per story` | `unclear` |
| `ru.history` | the history sentences C-2 cuts out | `reference` |

Why three candidates of the audit's table are `unclear`: the queue and
`mutate.sh` paragraphs are acted on by all three developer roles, by the
orchestrator and by a session driving a phase by hand; `# Mutation work per
story` calls itself "the one place the budget is stated" and is cited by
name from 23 lines in 17 files: commands, skills, the story template and
the agents. `unclear`
keeps them where they are.

**C-4. The two files.** Both use `floors.conf`'s grammar: `#` comments,
blank lines ignored, `|`-separated, trimmed.

    rule    | <rule id> | <consumer>[, <consumer>...] | <home>[, <home>...]
    pointer | <rule id> | <path> | <trigger line, normalised>
    changed | <unit id> | <home> | <needle now in that home> | <why>

`changed` is how a unit may differ from the corpus: reworded, or dropped
because the home already says it, in which case the needle is the text that
says it. There is no way to drop a unit with no needle. In this story the
real registry has `rule` rows only, every home `CLAUDE.md` or `rules.md`.

**C-5. Tokens, and what delivers to whom.**

| Consumer | Delivered by |
|---|---|
| `all`, `unclear` | `CLAUDE.md`, `rules.md` only |
| `role:<agent>` | those two, or `.claude/agents/<agent>.md` |
| `orchestrator:<PHASE>` | those two, or `procedure:<PHASE>`, or `procedure:<part>` for a part both story commands print on every invocation |
| `on-event:<name>` | those two, or a pointer home |
| `reference` | any file under `.claude/` |

Home tokens: `CLAUDE.md`, `rules.md`, `.claude/agents/<agent>.md` for the
five agents, `procedure:<part>` for `procedure.sh`'s nine parts, and any
other repo-relative path, which is a pointer home and needs a `pointer` row.

`procedure:<part>` is read by asking `bash scripts/procedure.sh --parts
<part>`, never by re-implementing its markers (`rules.md`: a test that needs
an answer asks for it). One call per part named in the registry, at most
nine. Which parts both commands always print is read out of
`.claude/commands/advance-story.md` and `complete-story.md` by RED and
written here; HARNESS-150 changes their placeholder, not their parts.

**C-6. Where it lives.** `rules_map_problems <root>` in
`.claude/tests/rules-trim.test.sh`, in the shape of `rules_trim_problems`
there: one line per violation, silent on a compliant tree, run over
`REPO_ROOT` and over fixtures built compliant with one site regressed at a
time. Pure bash over the files (`mapfile`, `[[ $J == *"$needle"* ]]`). The
`rules-trim` floor is 50 today; it rises by the count RED measures.
`CLAUDE.md` pins go through `left_pin` with `LEFT_SINCE_CLAUDE_MD`
(`_lib.sh`); this story adds no pin on `CLAUDE.md`'s wording, so the
constant does not change.

**C-7. Shipping.** Both data files live under `.claude/tests/` because a
refresh replaces that directory whole, as it does `floors.conf`. RED
confirms that with `refresh.test.sh`'s fixture; if a single file there needs
naming in `scripts/refresh-harness.sh`, RED says so, and `touches:` gains
that script.

**C-8. Oracle partition.** AC-1 to AC-5 and AC-7 are **mechanical**: pin
every message exactly. C-3 is **settled**: read it out. AC-6's bound of 10
is **settled** by this section (nine parts and one spare).

## Deferred verifications

**DV-1. A rule put back out of reach, on the real tree.** With one real
paragraph of `.claude/harness/rules.md` deleted, AC-2's assertion over the
real tree **must** fail with that unit's line. RED cannot earn this on the
real tree: in RED the check does not exist. It is also the probe against a
real line of the tree that a rule over the tree owes. **Owner: GATES.**

`` bash scripts/mutate.sh .claude/harness/rules.md '/^- Agentic scaffolding (/,/^  in a production image/d' -- bash scripts/selftest.sh rules-trim ``

Paste the failing assertion and `mutate.sh`'s restore line here.

**DV-2. The corpus regenerated by someone else.** The corpus is complete
only if it was cut from the whole baseline. The orchestrator regenerates it
from `git show <C-1 commit>:CLAUDE.md` and `:.claude/harness/rules.md` with
an awk written from C-2's text, not with RED's script, and compares. The two
**must** be identical, and the byte total of the corpus text must be within
5% of the two files' 38,072 bytes less headings and blank lines. RED cannot
run this: it is a check on RED's own output. **Owner: GATES.** Paste the
`cmp` result and both counts here. This is a comparison, not a mutation.

Budget (`rules.md`, "Mutation work per story"): DV-1 only. Every other
assertion is first run in RED against a check that does not exist yet.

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

Planned by `bash scripts/plan.sh write HARNESS-153` from `.claude/harness/models.conf`.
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

- **Moving any text.** `CLAUDE.md`, `rules.md`, the agent files and
  `procedure.md` are byte-identical before and after this story.
  HARNESS-154, 155 and 156 move text.
- **Rules written after the baseline.** A sentence added to `CLAUDE.md`
  later is not in the corpus. It is always-loaded, so it is reachable; a
  later story that moves it adds its unit first.
- **Skill bodies (audit CX-3).** Splitting `tdd-cycle` and
  `story-authoring` into per-phase cores is not planned in this round. A
  skill is loaded by choice, so this check cannot certify a rule that lives
  only in one.
- **Whether an agent obeys a rule it was given.** The check proves delivery,
  not compliance.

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

- Planned 2026-12-08 from the runtime audit, round 2, "careful" group: each
  item is a speed-up that is safe only if done carefully, so each story
  carries a check that it weakened nothing, and that check may not cost back
  what the audit saved. This story is that check for item 10.
- The consumer column in C-3 is the planner's judgement and the part a
  reviewer should read hardest. Moving a rule later means its row already
  says who must still be given it.
- In a consumer project `CLAUDE.md` is the project's own file and a refresh
  leaves it, so text moved out of it by HARNESS-154 stays in a consumer's
  copy until someone merges it by hand. That costs the saving there, never a
  rule: the new homes are files a refresh replaces.
