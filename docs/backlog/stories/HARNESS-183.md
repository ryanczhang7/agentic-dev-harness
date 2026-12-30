---
id: HARNESS-183
title: selftest-needed.sh and proven-tree.sh must not trust a damaged paths.conf
slug: selftest-needed-sh-and-proven-tree-sh-mu
epic: 
type: fix
status: todo
phase: PLANNED
branch: story/HARNESS-183-selftest-needed-sh-and-proven-tree-sh-mu
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/hooks/lib.sh, .claude/hooks/phase-guard.sh, scripts/selftest-needed.sh, scripts/proven-tree.sh, scripts/doctor.sh, README.md, .claude/harness/VERSION, .claude/tests/selftest-needed.test.sh, .claude/tests/proven-tree.test.sh, .claude/tests/doctor.test.sh, .claude/tests/settings.test.sh, .claude/tests/phase-guard.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh] # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance. It closes HARNESS-182's follow-ups F-1 and F-2,
asked for by the user on 2026-12-29: "selftest-needed.sh and proven-tree.sh must
not trust a damaged paths.conf, and fix the README's restore command".

`.claude/harness/paths.conf` says what kind of file each path is. Two scripts
read it to decide whether CI may skip work, and both check only that it can be
read (`scripts/selftest-needed.sh` line 193, `scripts/proven-tree.sh` line 138).
With its rules gone every path is `source`, so neither sees the paths it is
looking for. HARNESS-182 taught the phase guard and `scripts/doctor.sh` to
recognise such a file; CI runs neither of those.

**Reproduced 2026-12-29 at `8fdfd7f`, release 197**, on fixtures with the damage
committed. First pair of columns: a branch that changes `lib.sh`. Last: a push
run of a merged, passing pull request that changed `package.json`.

| `paths.conf` | `selftest-needed.sh` | `--suites` | `proven-tree.sh check` |
|---|---|---|---|
| as shipped | run | `all` | full |
| zero bytes; first 300 bytes; no rule in it; UTF-16; cut before the first `harness` rule | **skip** | **nothing, exit 1** | **proven** |
| cut before the first `test` rule; after the second; before the first `manifest` rule | run | `all` | **proven** |
| cut inside the last rule; every `test` rule removed | run | `all` | full |

**Both are real, and not equally bad.**

- `selftest-needed.sh`: a pull request that empties `paths.conf` passes the
  self-test step. In a clone, `selftest.sh --ci` with that commit on a pull
  request answered `skip`, ran its two tree guards over `0 shell file(s)`, and
  exited 0. With the file empty the `classify` suite alone fails 46 of 77.
- `proven-tree.sh`: the tree it skips was still judged by a passing pull request
  run. What is lost is the full run on `main` after a manifest change, which is
  there to refill the dependency cache. And no workflow runs the script today,
  here or in the five projects on this machine: `gates.yml` offers it as a
  commented example. So this is a defect waiting for its first user.

**The restore command (F-2), also reproduced.** `README.md` line 212 says
`git checkout -- .claude/harness/paths.conf` "puts the committed copy back". It
restores from the staging area: with a zero-byte copy staged it left 0 bytes,
and `git checkout HEAD -- ...` brought back all 9370. `scripts/doctor.sh`
line 361 prints the same command.

**What fails if this breaks:** no gate; all of them are unconfigured here. The
suites `selftest-needed`, `proven-tree`, `doctor`, `settings` and `phase-guard`
are the evidence, and CI runs all of them on the pull request, because `lib.sh`
changes. `required_gates` stays empty.

## Acceptance criteria

Terms, from HARNESS-182. **Whole**: the file holds at least one rule of category
`test` and the rule `docs | **/*.md`. **Damaged**: it is there and is not whole.
**The reason** is this text, with the file's path as the script already prints
it for a missing file:

    cannot classify the changed paths: <path> is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`

- **AC-1 (selftest-needed does not trust a damaged file)** — Given a story
  branch that changes a harness path and a damaged `paths.conf`, when
  `selftest-needed.sh` runs, then stdout is the one line
  `selftest-needed: run — cannot compute the diff: <the reason>; defaulting to run`
  and it exits 0. Damaged is each of: zero bytes; the first 300 bytes; cut just
  before the first `harness` rule; as UTF-16; without its `test` rules; cut
  inside its last rule (`docs | **/*.m`). With the zero-byte file, `--suites`
  prints `all` and exits 0, `--where` answers `local` and exits 0, and
  `--floors` prints nothing on stdout and exits 1, each giving the reason in the
  line it already has for a missing file.
  *Today:* `skip` and exit 1 for the first four; a `run` line that says nothing
  of the file for the last two.
- **AC-2 (proven-tree does not trust a damaged file)** — Given a push run that
  every other condition would call proven, whose commit changes `package.json`,
  and a damaged `paths.conf`, when `proven-tree.sh check` runs, then it prints
  `proven-tree: full — <the reason>`, writes `proven=false`, exits 0 and makes no
  `gh` call. Damaged is each of: zero bytes; cut just before the first
  `manifest` rule; as UTF-16; without its `test` rules; cut inside its last rule.
  *Today:* `proven` for the first three; `full`, for another reason, for the
  last two.
- **AC-3 (control: a whole file changes nothing)** — Given each of these, when
  the two scripts run, then `selftest-needed.sh` answers its ordinary `run` line
  for a harness change and its ordinary `skip` line for a source-only change,
  and `proven-tree.sh check` answers `full` for the `package.json` commit,
  naming it a manifest, and `proven` for a source-only commit: the shipped file;
  the shipped file with CRLF line endings; and with `docs | **/*.md` standing
  above the `test` rules instead of last (the layout before release 162).
- **AC-4 (one check, not another copy)** — Given the shipped scripts, then
  `rules_whole()` is defined in `.claude/hooks/lib.sh` and in
  `scripts/doctor.sh`, byte-identically, and not in
  `.claude/hooks/phase-guard.sh`; and the guard answers as before: no existing
  assertion of the `phase-guard` suite is changed or removed.
- **AC-5 (the restore command restores)** — Given a damaged `paths.conf` that is
  also staged, when the `git checkout` command in doctor's `BROKEN` row is run
  as printed, then the file is byte for byte the committed one. *Control:* the
  same command without `HEAD` leaves it damaged. The README's "When the guard
  cannot run" gives that same command and no longer the one without `HEAD`. And
  given a story in GREEN and a zero-byte file, a Bash call of the command goes
  ahead: exit 0 and no output, with `HARNESS_GUARD_NO_FASTPATH` unset and 1.

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says. Line numbers are as of `8fdfd7f`.

**Writes:** `.claude/hooks/lib.sh`, `.claude/hooks/phase-guard.sh`, `scripts/selftest-needed.sh`, `scripts/proven-tree.sh`, `scripts/doctor.sh`, `README.md`, `.claude/harness/VERSION`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/proven-tree.test.sh`, `.claude/tests/doctor.test.sh`, `.claude/tests/settings.test.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`

Not written: `.claude/harness/paths.conf`, `.claude/harness/procedure.md` (its
"or its own library or `paths.conf` not loading" already covers this),
`CLAUDE.md`, `scripts/selftest.sh`, `.claude/tests/_lib.sh`.

**C-1. Who writes what.** RED (test-developer): the seven files under
`.claude/tests/`. GREEN (feature-developer): the other seven.

**C-2. `rules_whole` moves to `lib.sh` (GREEN).** The function leaves
`phase-guard.sh` (lines 202-215, with its comment) and stands in `lib.sh`
directly above `classify_stdin() {` (line 1430), its body unchanged and its
first line exactly `rules_whole() {`. Both scripts already load `lib.sh`; doctor
cannot, so its copy stays, and the comment on each names the other place.

- *Why there.* The guard takes a `lib.sh` that defines `story_section`
  (line 1951) as loaded, and the two scripts one that defines `classify_stdin`.
  Above both, a `lib.sh` cut short that still passes those checks has
  `rules_whole` too.
- *Order of the two edits, because the guard being edited is the live one.*
  First add the function to `lib.sh`, then take it out of `phase-guard.sh`.
  The other way round, `rules_whole` is not found in between and the guard
  refuses every write, the repair included.
- *The guard's call* (line 226) is unchanged. No process is added (`spawns`).
- *Keep the word `floor` out of what is added to `lib.sh`.* The
  `selftest-needed` suite relies on that file not holding it (its comment above
  "THE STUB", HARNESS-149 R-1).

**C-3. The two calls (GREEN).** Directly after the `[ -r "$RULES" ]` line in
each script, which stays: a file that is missing keeps its words, `no <path>`.
In `selftest-needed.sh`; in `proven-tree.sh` the same with `full` for `fallback`:

    rules_whole "$RULES" \
      || fallback "cannot classify the changed paths: $RULES is empty, cut short or unreadable: it must hold a \`test\` rule and the rule \`docs | **/*.md\`"

The words after the path are doctor's own (`scripts/doctor.sh` line 359). Each
script's call begins a line, as DV-1's `sed` expression needs.

| Mode | Answer on a damaged file | Why that way is safe |
|---|---|---|
| no option | `run`, exit 0 | runs a self-test that may not be needed |
| `--suites` | `all`, exit 0 | runs every suite |
| `--where` | `local`, exit 0 | does not leave it to CI |
| `--floors` | `cannot compare`, exit 1 | no early run; the `--changed` run then judges every suite |
| `proven-tree.sh check` | `full`, `proven=false`, exit 0 | the push run is not skipped |

- *`--where` and `--floors` do not use the rules for their own answer*, and
  `--floors` answers correctly today with a damaged file. They change because
  the check sits where the missing-file check is, before the modes part, and one
  rule for every mode is simpler than two exceptions. Nothing goes unrun.
- *`proven-tree.sh record`* does not read `paths.conf` and is unchanged.
- *Headers:* `selftest-needed.sh` line 33, "a missing `paths.conf`", becomes "a
  missing or damaged `paths.conf`"; `proven-tree.sh`, condition 2, gains "and
  `paths.conf` is whole (`rules_whole`, lib.sh)". The header lines the
  `selftest-needed` suite pins (R3, the declaration block, the fixture confs,
  `--where`'s usage line) are others.

**C-4. What "damaged" misses for these two readers.** The definition asks for a
`test` rule and the docs rule; these scripts live on `harness` and `manifest`
rules. An `awk` model of the rule, cutting each of the six real files on this
machine after every one of its bytes:

| File | Cuts | Accepted | of those, a `harness` rule lost | a `manifest` rule lost |
|---|---|---|---|---|
| shipped | 9370 | 45 | 0 | 0 |
| clean_calendar (today's layout) | 10345 | 45 | 0 | 0 |
| fantasy-world-builder (older layout) | 9409 | 4470 | 0 | 2803 |
| manga-translator (older layout) | 9640 | 4701 | 0 | 2803 |
| trump-crime-family (older layout) | 9151 | 3567 | 0 | 2863 |
| manhwa-cropper (older, no `manifest` rule) | 4119 | 1224 | 0 | none to lose |

- *`selftest-needed.sh`: sufficient against a cut, in both layouts.* The
  `harness` rules stand above both rules the check asks for.
- *`proven-tree.sh`: sufficient in today's layout only.* In the older one the
  `manifest` rules stand below the docs rule, so a cut between the first `test`
  rule and the last `manifest` rule is accepted and can still answer `proven`.
  Doctor already tells such a project to move the docs rule to the end, which
  closes it. Q-2.
- *In any layout:* rules lost from the middle, or a wrong glob, are not seen.

**C-5. Doctor and the README (GREEN).** Doctor changes with the README: it is
where the README sends the user, and `refresh-harness.sh` carries doctor to a
project and leaves the project's README alone. Doctor's third line becomes, with
its fifteen leading spaces:

                   git checkout HEAD -- .claude/harness/paths.conf, or add the missing rule

The README's last sentence of that bullet (line 211 on) becomes:

      only and only while a story is active;
      `git checkout HEAD -- .claude/harness/paths.conf` puts the committed copy
      back. If the damaged copy was itself committed, name the last good commit
      in place of `HEAD`.

The guard lets the command run, measured with a zero-byte file and a story in
GREEN, fast path on and off: exit 0, no output. No change to the guard is needed.
The `doctor.sh` edits stay below line 159: `sigpipe.test.sh` pins lines 139
and 159.

**C-6. Callers and pins.** No signature changes. Everything that names
`rules_whole` or its place:

| Where | What happens to it |
|---|---|
| `phase-guard.sh` 226, the guard's call | unchanged; reads the function from `lib.sh` |
| `doctor.sh` 332-343, its copy; 358, its call | the comment names `lib.sh`; the body and the call are unchanged |
| `doctor.test.sh` 1912-1920, the copies are identical | RED points it at `lib.sh` and adds that the guard holds none (AC-4) |
| `doctor.test.sh` 1856, `H182_BAD`'s third line | RED changes it to C-5's |

Those two are the only existing assertions this story changes; neither is
weakened. The `phase-guard` suite's `git checkout -- ...` case (HARNESS-182 AC-3)
stays beside the new one. No test or script pins a line number of `lib.sh`,
`phase-guard.sh` or either script. Fixtures that write a `paths.conf` were
listed in HARNESS-182's C-7; of those, only `proven-tree` 502 (whole) and the
removed files (`proven-tree` 484, `selftest-needed` 384, 740, 2800) are read by
these two scripts, and none changes its answer.

**C-7. Consumers.** All five copies on this machine are whole by the function
itself, run on each. A whole file costs one extra read, about 10 ms by
HARNESS-182's measurement, and no other change. A project whose file is damaged
runs its self-test, or its push run, in full, with the reason printed, until the
file is repaired. `selftest.sh --ci`, which asks `selftest-needed.sh`, is in the
workflows of clean_calendar and trump-crime-family; `proven-tree.sh` is live in
none.

**C-8. The tests (RED).** Build every file from the fixture's own `paths.conf`
by content, never by line number, and check each premise. The suites ship to
consumers whose file may be in the older layout, so start from a copy with the
docs rule moved last, as `doctor.test.sh` does (`H182_F/shipped`).

- *Each half of the check decides alone in a named case.* Without its `test`
  rules: only the `test` half. Cut inside the last rule: only the docs half,
  since every `test` rule is there. AC-1 and AC-2 each have both.
- `selftest-needed.test.sh`: whole stdout, stderr and status through `expect` and
  `expect_suites`. Do not spell the real doctor, workflow, record or floors
  paths whole there: that suite counts which suites mention them
  (`H167_DOC`, `H115_F` and others are built from halves for that reason).
- `proven-tree.test.sh`: `merge_of`, `stub_proven`, `pt` and `expect`, as the
  missing-file case at 484 does. The damage goes into a copy of the repository,
  beside the commit; it need not be part of it.
- `settings.test.sh`: beside HARNESS-162's README pin, through `left_pin` with
  this story's own id, since the README is a file the refresh leaves alone; read
  the paragraph with `part_of`, which joins its lines.
- AC-5's restore case runs the command cut out of doctor's own output, in a
  fixture with a commit. Never touch the live `paths.conf`, guard or doctor.

**C-9. Oracle partition.** All five criteria are mechanical. The reason, the
answers per mode and the two texts are settled by C-3 and C-5. Invent nothing.

**C-10. What passes on arrival.** All of AC-3, AC-5's control and its guard
case. RED says so in the handoff and names DV-3 as what earns AC-3 and the guard
case. AC-5's control judges git and not a script, so no mutation reaches it.

**C-11. Floors and VERSION.** Today `selftest-needed` 1927, `proven-tree` 202,
`doctor` 325, `settings` 111, `phase-guard` 596. Each rises by what RED adds, in
`floors.conf` (with a paragraph in HARNESS-182's form) and in `floors.test.sh`.
`phase-guard` stays at its new floor in RED; the other four sit below theirs
until GREEN. `VERSION` goes from `197 (2026-12-29)` to `198 (<date of GREEN>)`
in GREEN.

**C-12. What to run.** RED: `selftest-needed`, `proven-tree`, `doctor`,
`settings`, `phase-guard` and `floors` through `scripts/attest.sh`, then
`bash scripts/gates.sh --fast`. GREEN: those, plus `lib`, `spawns`,
`guard-equiv` and `sigpipe`, then the full `bash scripts/gates.sh`. `lib.sh`
changes, so `--suites` answers `all`: leave the other suites to CI, where the
three recent Windows runs of all 38 took 27 to 33 minutes. Local
times here, Windows, two to four suites side by side in planning, so read them
as upper bounds: `selftest-needed` 38 min (5 to 14 min alone, in older stories),
`phase-guard` 29 and `doctor` 20 (4 and 2 alone, HARNESS-182), `proven-tree` 4
to 6, `settings` 1 to 2, `spawns` 4 to 6, `lib` 3, `sigpipe` 16. Run one at a time.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the defect put back, once
per script because each has its own call; DV-2 is the probe against a real line
of the tree; DV-3 earns what passes on arrival. **All run in a throwaway clone,
never in the working tree:** a mutated `lib.sh`, guard or `paths.conf` there
would judge the session that runs it. Each result goes inside its own entry as a
fence or a four-space block.

**DV-1. The defect put back.** With a script's call to `rules_whole` replaced by
`true`, every AC-1 assertion (a) or AC-2 assertion (b) on the reason **must**
fail, and no AC-3 control. RED cannot run it: the calls do not exist yet.
**Owner: GATES.**
`bash scripts/mutate.sh scripts/selftest-needed.sh 's/^rules_whole "\$RULES"/true/' -- bash scripts/selftest.sh selftest-needed`
`bash scripts/mutate.sh scripts/proven-tree.sh 's/^rules_whole "\$RULES"/true/' -- bash scripts/selftest.sh proven-tree`

**DV-2. A real line of the tree.** In a clone whose only change against `main`
is one line added to `scripts/task.sh`, with the real `paths.conf` cut from its
first `harness` line on, the shipped `selftest-needed.sh` **must** answer `run`
with the reason and exit 0. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/paths.conf '/^harness | \.claude\/\*\*$/,$d' -- bash scripts/selftest-needed.sh`
Run at planning: release 197 answers `skip`, exit 1; the prototype answers `run`
with the reason, exit 0.

**DV-3. The controls earned.** (a) With `lib.sh`'s `rules_whole` answering no to
everything, every AC-3 assertion that reads the answer **must** fail in both
suites. (b) With the guard refusing every call that gets past `lib.sh`, AC-5's
two guard assertions **must** fail. Many older assertions fail with them; paste
only this story's. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/lib.sh 's/^rules_whole() {$/rules_whole() { return 1/' -- bash scripts/selftest.sh proven-tree selftest-needed`
`bash scripts/mutate.sh .claude/hooks/phase-guard.sh 's/^load_state$/load_state; could_not_load .claude\/harness\/paths.conf/' -- bash scripts/selftest.sh phase-guard`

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

Planned by `bash scripts/plan.sh write HARNESS-183` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-29): `lead-po` on `opus` by explicit override, a departure from the plan (`fable`): the account's Fable limit holds until 2026-12-30, 3am Chicago, and the user, asked, chose Opus. Resolved Opus 5.6 (`claude-opus-5-6`), as this dispatch itself reports. What it changes: the contract comes from the same model that is planned for RED, GREEN and GATES, so a wrong call in C-2, C-3 or C-4 is less likely to be caught by a different reader.
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion, C-2, C-3 or C-4 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way.
- DIFF-REVIEW is planned to run on `opus` too, by the same choice of the user's and against the table's `fable`. Not run yet: the orchestrator records the dispatch, its resolved model and its success condition here when it runs. The REVIEW and ADJUDICATE rows stay on `fable` unless the user says otherwise.
- Oracle partition, for the RED brief: all five criteria mechanical (Contract C-9).

## Out of scope

- **The other readers of `paths.conf`** (F-1, F-2): `check-boundaries.sh`,
  `gates.sh`, `plan.sh`, `classify.sh` and the two tree guards.
- **A different definition of "damaged"**, for the guard or for `proven-tree.sh`
  (C-4, Q-2), and any check that a rule's glob is right.
- **A missing `paths.conf`.** Its behaviour and words stay.
- **The guard's refusal text**, and when it asks.
- **Doctor in CI.** No workflow is changed.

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

**Planning record (2026-12-29).** `main` at `8fdfd7f`, clean, no active story;
`HARNESS-183` was free. Type `fix`: AC-1, AC-2 and AC-5 reproduce the bugs. One
cycle, not split: fourteen files, but one existing function moved and called in
two more places, and one command corrected in two texts. The restore command
could stand alone; it is one word in two files that this story opens anyway.

**What was measured, and how.** Throwaway clones of `8fdfd7f` outside the
repository, one with C-2, C-3 and C-5's command built as a prototype. Git Bash
on Windows, on a busy machine. The live files were not touched.

- *Both defects:* Context's table, sixteen kinds of file through every mode of
  `selftest-needed.sh`, and through `proven-tree.sh check` with `gh` stubbed by
  its suite's own helpers, for a `package.json` and a source-only commit.
- *The same on the prototype:* every damaged file gives C-3's answers; the
  shipped file, CRLF, a rule appended below the last, and the older layout
  answer as before. The older layout cut before its `manifest` rules still
  answers `proven`, as C-4 says.
- *`--where`*, in a clone that has the Windows workflow: `ci` today with a cut
  file, `local` on the prototype.
- *The restore command and the guard:* Context and C-5.
- *DV-2* was run on both; DV-1's two expressions were seen to change one line
  each. DV-1's and DV-3's suites were not run.
- *Existing suites on the prototype, no failure:* `selftest-needed` 1927,
  `proven-tree` 202, `phase-guard` 596, `lib` 356, `doctor` 325, `spawns` 211,
  `settings` 111, `sigpipe` 91, `classify` 77, `grep-count` 38, `shipped-docs`
  27. `doctor` ran with C-6's two assertions changed. `guard-equiv` was not run
  to its end.

*Not measured.* bash 3.2, macOS, Linux; a real push run on GitHub; the full
self-test.

**Questions for the user, each with the answer this plan assumes.** Neither
blocks RED.

- **Q-1. Does doctor's message change too, or only the README?** Assumed: both.
  Doctor prints the same command with the same flaw, and it is the only one of
  the two that reaches a project on a refresh. The alternative, the README only,
  is what was literally asked, and leaves the two giving different commands.
- **Q-2. Should `proven-tree.sh` be stricter for a project with the older
  layout?** Assumed: no; doctor already tells that project which line to move.
  The alternative, also asking for a `manifest` rule, would catch most of those
  cuts (all but 157 of trump-crime-family's 2863), but a project that has no
  `manifest` rule would never skip a push run again.

Both were put to the user in chat (2026-12-29) with their alternatives; the user
started the story without changing either, so both stand as assumed.

**Follow-ups, proposals only.** What the other readers do with a damaged file:

- **F-1. The two tree guards pass over nothing.** Measured: with an empty file
  `check-sigpipe.sh` and `check-grep-count.sh` each say `scanned 0 shell
  file(s)` and exit 0. After this story the self-test runs in full beside them
  and fails, so this no longer hides anything on its own in CI.
- **F-2. The rest.** `classify.sh` (measured) calls every path `source`, and
  `--list harness` an unknown category. `check-boundaries.sh`: measured on a
  branch that only empties the file, it refuses the pull request as source
  without tests; by reading, its check on manifests changed in RED (line 708)
  finds none. `gates.sh` (line 1224) and `plan.sh` (line 182), by reading, count
  more paths as source, so they warn or plan for more, not less.
- **F-3. A stale comment.** `phase-guard.sh` says `story_section` is the last
  function `lib.sh` defines. Several stand below it now. The guard does not use
  them, so nothing is wrong but the comment.
