---
id: HARNESS-129
title: Phase guard judges a write with fewer processes
slug: phase-guard-judges-a-write-with-fewer-pr
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-129-phase-guard-judges-a-write-with-fewer-pr
depends_on: [HARNESS-128]      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/hooks/phase-guard.sh, .claude/hooks/lib.sh, .claude/tests/spawns.test.sh, .claude/tests/guard-equiv.test.sh, .claude/tests/fixtures/guard/*, .claude/tests/floors.conf, .claude/tests/selftest.test.sh, .claude/tests/floors.test.sh, .claude/harness/VERSION]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

HARNESS-128 makes the phase guard free for a call that cannot write. This
story is the other half of the audit's decision 6
(`docs/wiki/audits/runtime-cut-2026-11-25.md`, findings **HK-3** and
**HK-4**): a call that does reach the parser, and every Write or Edit, still
runs helpers whose answer is already known. `shell_assignments` runs five
programs for a command with no `$` in it. `mutate_targets` runs two for a
command that never names `mutate.sh`. Each candidate is unmasked through `tr`
whether or not it holds a masked character. `to_rel` lower-cases two strings
through `tr`, `classify` pipes one line through `awk` to cut a field,
`path_is_implausible` asks `grep` whether a token has a letter, and a Write
asks `awk` for a `notebook_path` its input does not have.

**The decision is settled; the numbers are not.** Re-measured at PLANNED
with the suite's instrument (`.claude/tests/_spawns.sh`), main `d495ae7`,
phase RED, against the audit's second prototype. The audit's "54-88 for a
write-shaped call, 22 for a Write" counts forks; the instrument counts
programs executed, which is what `spawns.test.sh` bounds.

| Call | Today | After HARNESS-128 (expected) | Prototype |
|---|---|---|---|
| Bash `echo hi > src/main.ts` (denied) | 27 | 24 | 12 |
| Bash `echo hi > docs/x.md` (allowed) | 25 | 22 | 10 |
| Bash `F=src/main.ts; sed -i s/a/b/ "$F"` (denied) | 27 | 24 | 17 |
| Bash `grep -n confirm docs/notes.md` (falls through, no candidate) | 8 | 5 | 3 |
| Write `src/main.ts` (denied) | 10 | 9 | 4 |
| Write `docs/x.md` (allowed) | 9 | 8 | 2 |

The prototype's numbers are the criteria's bounds. The prototype itself is a
design reference: HARNESS-128's planning found two inputs where it disagrees
with today's guard, so nothing in it is taken on trust, and every change
here is held to the same corpus, with the fast path on and off.

**What a wrong shortcut costs.** Each lazy step skips a helper on the claim
that its answer would have been "nothing". If the claim is wrong the guard
judges an unresolved or still-masked path, which classifies wrongly or is
declined, and a write goes unjudged. So each condition in the Contract is
stated with the reason the skipped helper would have returned its input
unchanged.

**The gate that judges it.** Every gate is unconfigured in this repository.
The artifact is judged by the `spawns`, `guard-equiv`, `phase-guard` and
`lib` suites under their floors in `.claude/tests/floors.conf`.
`.claude/hooks/lib.sh` changes, so the changed-suite self-test selects every
suite, and CI runs the full self-test on the PR.

## Acceptance criteria

<!-- Each AC is independently testable and phrased as observable behaviour.
     The Test Developer writes at least one failing test per AC.
     An AC that names a statistic, a metric or a threshold names a NEGATIVE
     CONTROL too: the deliberately broken input the metric must reject, and
     roughly what it should score. A criterion can be perfectly testable and
     still be blind to the defect it exists to catch, and that is more
     dangerous than a vague one - it survives review and goes green. -->


"The instrument" is `spawn_tally` over a `bash -x` trace of the real hook.
"The corpus" is HARNESS-128's `.claude/tests/fixtures/guard/` with the
payloads Contract C-4 adds. Every bound is in a `make_fixture` tree with a
story active in RED, and holds with and without `cwd` in the input.

- **AC-1 (a denied redirect costs at most 12)** — Given the Bash command
  `echo hi > src/main.ts`, when the real hook judges it, then it denies
  `src/main.ts` and the instrument counts at most 12 external processes.
  The existing bound in `spawns.test.sh` (at most 27) is lowered to this
  one, in place.
  *Control:* the trace shows `classify` called at least once and the denial
  in the hook's output (the suite's existing vacuity controls), so a trace
  that stopped early does not pass. Today the count is 27.

- **AC-2 (a variable target costs at most 17)** — Given
  `F=src/main.ts; sed -i s/a/b/ "$F"`, then the hook denies `src/main.ts`
  and the count is at most 17 (today 27).
  *Control:* this is the call that needs `shell_assignments`; it is denied
  on the resolved path, so a guard that skipped the resolution fails here
  rather than passing a lower bound.

- **AC-3 (an allowed redirect costs at most 10)** — Given
  `echo hi > docs/x.md`, then the hook allows it, logs nothing, and the
  count is at most 10 (today 25).

- **AC-4 (a Write costs at most 4 denied, 2 allowed)** — Given Write with
  `file_path` `src/main.ts`, then it is denied and the count is at most 4
  (today 10). Given Write with `file_path` `docs/x.md`, then it is allowed
  and the count is at most 2 (today 9).

- **AC-5 (same verdict and same log on every guard case)** — Given the
  corpus, when each payload is judged with the fast path on and with
  `HARNESS_GUARD_NO_FASTPATH=1`, then the hook's stdout and the decline
  log's bytes equal the golden for that payload. The golden lines for the
  payloads this story adds are captured from the guard as it stands before
  this story's GREEN.
  *Control:* the added payloads include at least one denial that depends on
  each skipped step (C-4), and at least two whose decline-log line is not
  empty, one `implausible target` and one `no-candidate write command`.

- **AC-6 (the existing suites pass, with nothing loosened)** — Given
  `.claude/tests/phase-guard.test.sh` and `.claude/tests/lib.test.sh`
  byte-identical to main, then both pass with `0 failed`; and
  `spawns.test.sh` passes with its HARNESS-025 AC-2, AC-4 and AC-5 and
  HARNESS-031 AC-6 assertions unedited (at most one `git check-ignore` per
  classified candidate; the rewritten helpers agree with the forms they
  replace; `classify`'s golden over `fixtures/classify/paths.txt`).

- **AC-7 (`to_rel` leaves the shell as it found it)** — Given a shell with
  `lib.sh` sourced and `nocasematch` off, when `to_rel` is called on a path
  under the root spelled in another letter case, then it prints the
  repo-relative path, and afterwards `nocasematch` is still off and a
  `case` test of `A` against the pattern `a` does not match. Given
  `nocasematch` on before the call, it is still on after.
  *Control:* the same call on a path outside the root prints nothing, so
  the first half is not satisfied by a `to_rel` that echoes its argument.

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

**Writes:** `.claude/hooks/phase-guard.sh`, `.claude/hooks/lib.sh`, `.claude/tests/spawns.test.sh`, `.claude/tests/guard-equiv.test.sh`, `.claude/tests/fixtures/guard/*`, `.claude/tests/floors.conf`, `.claude/tests/selftest.test.sh`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason; GREEN builds what
the amended block says. The acceptance criteria are not amendable this way.
No existing export changes signature (C-5), so there is no caller list.

**C-1. Who writes which.** Every path above classifies as `harness`. RED
(test-developer) writes `spawns.test.sh`, `guard-equiv.test.sh`, the added
payloads and golden lines, the floors and the hand-copied floor table (in
`selftest.test.sh` today; in `floors.test.sh` if HARNESS-131 has merged).
GREEN (feature-developer) writes `phase-guard.sh` and `lib.sh` and nothing
else. GATES writes `VERSION`. **Not written:
`.claude/tests/phase-guard.test.sh`, `.claude/tests/lib.test.sh`,
`.claude/tests/_spawns.sh`, `.claude/tests/fixtures/classify/*`.**

**C-2. Starts from HARNESS-128.** `depends_on: [HARNESS-128]` is a real
ordering: this story's corpus, golden format, off switch and `guard-equiv`
suite are that story's, and both edit the same lines of `phase-guard.sh`.
Every count in this story is re-measured by RED on the tree HARNESS-128
merged, before any assertion is written; the "After HARNESS-128" column in
Context is an expectation, not a baseline.

**C-3. The steps, and why each skip is safe.** In `phase-guard.sh` unless
`lib.sh` is named.

1. *Key-present checks.* `json_get_string file_path` and
   `json_get_string notebook_path` are called only when `HOOK_INPUT`
   contains `"file_path"` or `"notebook_path"` respectively. Without the
   quoted key the awk cannot match, prints nothing, and `check_path ""`
   returns at once.
2. *`shell_assignments` only when the masked command contains `$`.* Its
   result is used only by `resolve_vars`, which returns its text unchanged
   when the text holds no `$`; and every candidate and every `mutate.sh`
   argument is a piece of the masked command.
3. *`mutate_targets` only when the masked command contains `mutate.sh`.*
   Its `grep` needs that literal.
4. *`resolve_vars` only for a target that contains `$`.* That is the first
   line of the function itself, moved to the caller so the command
   substitution is not forked.
5. *Unmask only a target that holds a mask character* (the ten control
   characters `mask_shell_quotes` writes: octal 001 to 010, 016, 017).
   `unmask_shell_quotes` maps those ten and nothing else.
6. *The candidate filter (`grep -vE ... | sort -u`) only when the candidate
   list holds a non-blank character.* On an all-blank list the filter
   prints nothing.
7. *`to_rel` (`lib.sh`) without `tr`.* The case-insensitive prefix test is
   done by bash with `nocasematch` under `LC_ALL=C`, which folds A-Z and
   nothing else, as `tr 'A-Z' 'a-z'` does. `nocasematch` and the locale are
   restored to what they were before `to_rel` returns, on every return path
   (AC-7): a `nocasematch` left on makes every later `case` and `[[ == ]]`
   in the guard case-insensitive, `classify`'s globs included. bash 3.2
   has `nocasematch`; the bash 4 case-conversion expansion stays banned
   (`lower`'s comment says why). `lower` itself stays: `command_cwd` uses
   it, and it is not on this story's list.
8. *`classify` (`lib.sh`) without the `awk`.* `classify_stdin` is fed by a
   here-string and its first field is cut with parameter expansion: the
   first line, up to the first tab.
9. *`path_is_implausible` (`lib.sh`) without `grep`, for an ASCII token.*
   A token made only of bytes 0x01 to 0x7F is tested by bash for a
   character of `[A-Za-z0-9]`, which is what `grep '[[:alnum:]]'` answers
   for such a token in every locale. A token holding any other byte is
   handed to `grep` as today, so no non-ASCII name changes its answer.

Not constrained: how `json_get_string` is fed, the order of the steps,
names of locals. Not allowed: changing what any helper returns for an input
it is still called on.

**C-4. The payloads this story adds to the corpus.** Each with the guard's
verdict before GREEN as its golden. At least:

- for step 1: Write and Edit with only `file_path`; NotebookEdit with only
  `notebook_path`; a Write whose `content` holds the text `"notebook_path"`
  followed by a colon and a quoted source path (its golden is whatever
  today's guard answers; RED records which);
- for steps 2 and 4: a variable assigned and used (denied on the resolved
  path), a variable used and never assigned (allowed, with an `implausible
  target` log line), `${F}` braces, two variables where one name is a
  prefix of the other;
- for step 3: `bash scripts/mutate.sh src/main.ts ... -- true` (allowed),
  the same with the file in a variable (allowed), and a `mutate.sh` whose
  payload after `--` writes a frozen path (denied);
- for step 5: a quoted target with a space (`> "src/my file.ts"`, denied on
  that path), a quoted target with `>` in its name, an unquoted plain
  target;
- for step 6: a write command with no parseable target (`rm -rf` with only
  flags: allowed, with a `no-candidate write command` log line), and a
  redirect to `/dev/null` alone;
- for step 7: an absolute target under the root in the root's own spelling,
  in upper case, in lower case, with backslashes, in `/d/...` and `D:/...`
  drive forms where the host has drives, and one in a sibling directory
  whose name only extends the root's (allowed);
- for step 9: targets `=`, `--`, `[^`, `_` and a name with a non-ASCII
  letter and no ASCII letter or digit.

**C-5. Signatures.** `to_rel <path>`, `classify <rel>` and
`path_is_implausible <token>` keep their arguments, their output and their
exit status. Callers, checked at PLANNED: all three in
`.claude/hooks/phase-guard.sh` (`judge_path`); `classify` also in
`scripts/classify.sh`, `scripts/check-boundaries.sh` and `scripts/plan.sh`;
all three in `.claude/tests/lib.test.sh`; `to_rel` and `classify` in
`.claude/tests/spawns.test.sh` (`classify_paths`); `to_rel` and
`path_is_implausible` are named in `.claude/tests/phase-guard.test.sh`.
RED re-greps before writing and says so in the handoff.

**C-6. The bounds.** 12, 17, 10, 4 and 2 are the prototype's counts,
measured at PLANNED, and are read out, not tuned. The 12 is: `awk` 4, `git
check-ignore` 1, `grep` 3, `sed` 2, `sort` 1, `tr` 1 (the one `lower` call
left in `command_cwd`). If GREEN lands below a bound the bound stays; a
later story may lower it.

**C-7. Oracle partition.** Settled, read out: the five bounds. Mechanical,
pinned exactly: AC-5 (bytes against the golden), AC-6, AC-7. Nothing is
oracle-free.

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

The budget is `rules.md`, "Mutation work per story": one "defect put back"
for the central claim, and one mutation for each group of assertions that
passes on arrival. AC-5's added payloads and AC-7 are written against a
guard that already gives the right answer, so there are three entries. Each
runs through `bash scripts/mutate.sh <file> '<expression>' -- bash
scripts/selftest.sh <suite>`, against the one suite named, never the full
self-test. GATES picks each expression against the real line and pastes the
expression, the failing assertions, the suite's summary line and
`mutate.sh`'s restore line.

- **DV-1 (defect put back: a helper made unconditional again).** With the
  `$` test in front of `shell_assignments` removed, so that it runs on every
  parsed command, AC-1's count **must** rise above 12 (expected 17) and its
  assertion fail; the verdict assertions still pass. Suite: `spawns`. RED
  cannot run it: the test it removes does not exist yet. **Owner: GATES.**

- **DV-2 (AC-5: a skip that is wrong).** With the unmask condition made
  never true, so that no target is unmasked, the corpus payload for the
  quoted target with a space **must** differ from its golden, and the
  unquoted payload beside it still match. Suite: `guard-equiv`. **Owner:
  GATES.**

- **DV-3 (AC-7: the restore).** With the line that turns `nocasematch` back
  off removed from `to_rel`, AC-7's "still off afterwards" assertion
  **must** fail. Suite: whichever holds AC-7 (`spawns`, beside the
  HARNESS-025 AC-4 helper cases). **Owner: GATES.**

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

Planned by `bash scripts/plan.sh write HARNESS-129` from `.claude/harness/models.conf`.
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
- PLANNED, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-25; no override reported. Planned by `/plan-story` in a batch of five (HARNESS-128 to 132).
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **The fast path and the preamble.** HARNESS-128. This story does not
  change which calls exit early.
- **`command_cwd`'s `lower` calls**, the masker, `write_candidates`, the
  redirect `grep` and `sed`, `is_ignored` and `git check-ignore`. They are
  what the 12 is made of. A later story may take them; this one does not.
- **What the parser recognises.** No new tool, no new redirect form, no
  change to a verdict, in either direction.
- **`statusline.sh`, `inject-state.sh`, `gate-reminder.sh`** (audit HK-6,
  HK-7).
- **Fork counts.** The criteria bound programs executed. Command
  substitutions that run only builtins are not counted by the instrument
  and are not a criterion, though step 4 removes one.
- Any change to `.claude/tests/phase-guard.test.sh`, `lib.test.sh` or the
  `classify` golden.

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


**Measured at PLANNED** (2026-11-25, main `d495ae7`, Windows host, scratch
copies only). The instrument's tally for `echo hi > src/main.ts`:

- today, 27: `awk` 8, `cat` 1, `cut` 1, `dirname` 1, `git check-ignore` 1,
  `grep` 6, `sed` 3, `sort` 2, `tr` 4 (three `lower`, one unmask);
- prototype, 12: `awk` 4, `git check-ignore` 1, `grep` 3, `sed` 2, `sort` 1,
  `tr` 1.

The difference of 15 is HARNESS-128's three (`cat`, `dirname`, the
`tool_name` awk) and this story's twelve: `shell_assignments` five,
`mutate_targets` two, unmask one, `path_is_implausible` one, `classify`'s
awk one, `to_rel`'s `tr` two.

The prototype sets `nocasematch` in `to_rel` and never turns it off. Its
corpus run did not notice because `judge_path` calls `to_rel` in a command
substitution; a direct caller would. C-3 step 7 and AC-7 are for that.

**Planning.** Planned by a `lead-po` dispatch on `fable`, resolved
`claude-fable-5-2`, 2026-11-25; no override.

