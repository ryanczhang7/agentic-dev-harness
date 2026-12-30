---
id: HARNESS-183
title: selftest-needed.sh and proven-tree.sh must not trust a damaged paths.conf
slug: selftest-needed-sh-and-proven-tree-sh-mu
epic: 
type: fix
status: done
phase: DONE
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

*Result (a) (GATES, 2026-12-29), in a clone: passed.* Exactly the 40 predicted
fail, all AC-1, and no AC-3 control. Restored byte for byte; `mutate.sh --check`
clean.

      195 - rules_whole "$RULES" \
      195 + true \
    selftest-needed: 2013 passed, 40 failed
        FAIL HARNESS-183 AC-1: zero bytes [from root]: exits 0
        FAIL HARNESS-183 AC-1: zero bytes [from root]: the first line is exactly the pinned line
        FAIL HARNESS-183 AC-1: without its test rules [from root]: the first line is exactly the pinned line
        FAIL HARNESS-183 AC-1: cut inside its last rule [from root]: the first line is exactly the pinned line
        (36 more: every damaged file, from the root and from src/, and --suites, --where and --floors)
    === mutate: command exited 1; restored (verified byte-for-byte ...)

*Result (b) (GATES, 2026-12-29), in a clone: passed.* Exactly the 11 predicted
fail, all AC-2, and no AC-3 control. Restored byte for byte; `mutate.sh --check`
clean.

      140 - rules_whole "$RULES" \
      140 + true \
    proven-tree: 238 passed, 11 failed
        FAIL HARNESS-183 AC-2: zero bytes: prints exactly the one line
        FAIL HARNESS-183 AC-2: zero bytes: GITHUB_OUTPUT holds exactly what it should
        FAIL HARNESS-183 AC-2: zero bytes: the gh calls are exactly these
        (the same three for the cut before the first manifest rule and for UTF-16)
        FAIL HARNESS-183 AC-2: without its test rules: prints exactly the one line
        FAIL HARNESS-183 AC-2: cut inside its last rule: prints exactly the one line
    === mutate: command exited 1; restored (verified byte-for-byte ...)

**DV-2. A real line of the tree.** In a clone whose only change against `main`
is one line added to `scripts/task.sh`, with the real `paths.conf` cut from its
first `harness` line on, the shipped `selftest-needed.sh` **must** answer `run`
with the reason and exit 0. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/paths.conf '/^harness | \.claude\/\*\*$/,$d' -- bash scripts/selftest-needed.sh`
Run at planning: release 197 answers `skip`, exit 1; the prototype answers `run`
with the reason, exit 0.

*Result (GATES, 2026-12-29), the shipped script in a clone: passed.* With the
whole file: `run — 1 harness path(s) changed ...: scripts/task.sh`. With the
rules cut away, exit 0 and:

    === mutate: .claude/harness/paths.conf (133 line(s) changed by /^harness | \.claude\/\*\*$/,$d) ===
      96 - harness | .claude/**
    selftest-needed: run — cannot compute the diff: cannot classify the changed paths: <clone>/.claude/harness/paths.conf is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`; defaulting to run
    === mutate: command exited 0; restored (verified byte-for-byte ...)

**DV-3. The controls earned.** (a) With `lib.sh`'s `rules_whole` answering no to
everything, every AC-3 assertion that reads the answer **must** fail in both
suites. (b) With the guard refusing every call that gets past `lib.sh`, AC-5's
two guard assertions **must** fail. Many older assertions fail with them; paste
only this story's. **Owner: GATES.**
`bash scripts/mutate.sh .claude/hooks/lib.sh 's/^rules_whole() {$/rules_whole() { return 1/' -- bash scripts/selftest.sh proven-tree selftest-needed`
`bash scripts/mutate.sh .claude/hooks/phase-guard.sh 's/^load_state$/load_state; could_not_load .claude\/harness\/paths.conf/' -- bash scripts/selftest.sh phase-guard`

*Result (GATES, 2026-12-29), in two clones: passed.* This story's failures are
the handoff's: (a) `proven-tree` 12 of AC-3; `selftest-needed` 18 of AC-3 and the
premise on what each mode answers; none of AC-1 or AC-2. (b) AC-5's two. Restored
byte for byte; `mutate.sh --check` clean in both.

    (a)  1439 + rules_whole() { return 1
    proven-tree: 186 passed, 63 failed
        FAIL HARNESS-183 AC-3: the shipped file: the package.json merge is full, a manifest: prints exactly the one line
        FAIL HARNESS-183 AC-3: the shipped file: the source-only merge is proven: prints exactly the one line
        (12 in all: these, GITHUB_OUTPUT and the gh calls, for each of the three whole files)
    selftest-needed: 1163 passed, 890 failed
        FAIL HARNESS-183 AC-3: the shipped file: a harness change answers its ordinary run line [from root]: the first line is exactly the pinned line
        FAIL HARNESS-183 AC-3: the shipped file: a source-only change answers its ordinary skip line [from root]: exits 1
        (18 in all, and the premise)
    (b)  133 + load_state; could_not_load .claude/harness/paths.conf
    phase-guard: 245 passed, 353 failed
        FAIL HARNESS-183 AC-5: NO_FASTPATH unset: a story in GREEN here: the git checkout from HEAD that restores the file goes ahead
        FAIL HARNESS-183 AC-5: NO_FASTPATH=1: a story in GREEN here: the git checkout from HEAD that restores the file goes ahead
    === mutate: command exited 1; restored (verified byte-for-byte ...)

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
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion, C-2, C-3 or C-4 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way. Verdict at the close (2026-12-29): holds; no amendment, and the one return to RED (R-1) was a slip in a test, not in the Contract.
- DIFF-REVIEW is planned to run on `opus` too, by the same choice of the user's and against the table's `fable`. Its two rounds are recorded below. The REVIEW and ADJUDICATE rows stay on `fable` unless the user says otherwise.
- RED (2026-12-29): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the test diff and checked its seven attested runs: all `fresh`, none run again.
- GREEN (2026-12-29): `feature-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the diff and checked its seven attested runs: all `fresh`, exit 0, none run again.
- DIFF-REVIEW round 1 (2026-12-29): `lead-po` on `opus` by the user's override, planned on `fable`; resolved Opus 5.6 (`claude-opus-5-6`). Verdict: fix 1 first.
  Success condition for the row: it holds if CI and the merge turn up no defect in this diff that a review should have caught. Verdict at the close (2026-12-29): holds; all three CI checks passed first time and the merge turned up nothing.
- RED, return R-1 (2026-12-29): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). Both attested runs `fresh`, exit 0.
- DIFF-REVIEW round 2 (2026-12-29): `lead-po` on `opus`, the same override; resolved Opus 5.6 (`claude-opus-5-6`). Verdict: Ship.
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

All five criteria are mechanical (C-9), so every answer is compared whole. All
new cases drive the shipped scripts, or the shipped guard, in throwaway
repositories. No case touches the live `paths.conf`, guard, `lib.sh` or doctor.

| Suite | Added | Covers |
|---|---|---|
| `selftest-needed` | 126 | AC-1: six damaged files, no option, from the root and from `src/` (48); `--suites`, `--where`, `--floors` with a zero-byte file (24). AC-3: three whole files, a harness change and a source-only one (48), and the file each was judged by (3). Premises (3) |
| `proven-tree` | 47 | AC-2: five damaged files (20). AC-3: three whole files, the `package.json` merge and the source-only one (24). Premises (3) |
| `doctor` | 3 | AC-5: premise, the printed command run, the control without `HEAD`. Two existing assertions changed as C-6 says: `H182_BAD`'s third line (read by three cases), and where `rules_whole()` is defined (AC-4) |
| `settings` | 5 | AC-5: the README's sentence (1), its controls (4) |
| `phase-guard` | 2 | AC-5: the guard lets the command run, `HARNESS_GUARD_NO_FASTPATH` unset and 1 |
| `floors` | 0 | the five new floors, a second time |

- *Each half of the check decides alone.* "without its test rules" still holds the
  docs rule; "cut inside its last rule" still holds every `test` rule. The premise
  assertions say so, read by a parser of the tests' own. AC-1 and AC-2 have both.
- *The three other modes have something else to say.* In the AC-1 checkout, with
  the whole file, `--suites` prints `alpha`, `floors`, `--where` says `ci` and
  `--floors` prints `alpha`, `floors`. One premise assertion pins that.
- AC-4's second half, no `phase-guard` assertion changed or removed, is read from
  the diff: that file only gained three lines.

## Handoff: RED -> GREEN

**Read first: the order of two edits.** The guard being edited is the live one.
Add `rules_whole` to `.claude/hooks/lib.sh` **first**, then take it out of
`.claude/hooks/phase-guard.sh`. The other way round the guard finds no
`rules_whole` and refuses every write, the repair included (C-2).

**1. Commands.** One at a time in this worktree:

    bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed
    bash scripts/attest.sh -- bash scripts/selftest.sh proven-tree
    bash scripts/attest.sh -- bash scripts/selftest.sh doctor
    bash scripts/attest.sh -- bash scripts/selftest.sh settings
    bash scripts/attest.sh -- bash scripts/selftest.sh phase-guard
    bash scripts/attest.sh -- bash scripts/selftest.sh floors

**2. The failures, and why they are the right ones.** One tree, one after
another, Windows, local:

| Run | Answer | `exit:`, `duration:` | `last:` | Log |
|---|---|---|---|---|
| selftest-needed | 2013 passed, 40 failed | 1, 393s | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261230T024507Z.114189.log` |
| proven-tree | 238 passed, 11 failed | 1, 55s | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261230T023755Z.80299.log` |
| doctor | 323 passed, 5 failed | 1, 133s | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261230T023852Z.83708.log` |
| settings | 115 passed, 1 failed | 1, 14s | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261230T023740Z.79228.log` |
| phase-guard | 598 passed, 0 failed | 0, 239s | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261230T024107Z.91708.log` |
| floors | 9 passed, 0 failed | 0, 5s | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261230T023734Z.78842.log` |
| `gates.sh --fast` | nothing to run | 0, 1s | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261230T025141Z.140282.log` |

57 failures: the 40, 11, 1 and 5 below, and no older assertion among them but
the three HARNESS-182 doctor cases that C-6 changes. Each suite below its floor
says so, which is expected until GREEN: the floor counts passes.

- *`selftest-needed`, 40, all AC-1.* No script fails to load; the answer is the
  wrong one: `skip`, a `run` line that does not mention the file, or the mode's
  ordinary answer.

      FAIL HARNESS-183 AC-1: cut just before the first harness rule [from root]: exits 0
           expected: 0
           actual:   1
      FAIL HARNESS-183 AC-1: cut just before the first harness rule [from root]: the first line is exactly the pinned line
           expected: selftest-needed: run — cannot compute the diff: cannot classify the changed paths: <fixture>/.claude/harness/paths.conf is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`; defaulting to run
           actual:   selftest-needed: skip — no harness path among 3 changed path(s) against main (merge-base cb3cba0); the full self-test still runs in CI: on the PR, or on its schedule where the workflow uses --ci
      FAIL HARNESS-183 AC-1: without its test rules [from root]: the first line is exactly the pinned line
           expected: (the same line)
           actual:   selftest-needed: run — 3 harness path(s) changed against main (merge-base cb3cba0): .claude/harness/paths.conf, .claude/tests/floors.conf, scripts/x.sh
      FAIL HARNESS-183 AC-1: zero bytes: --suites answers all, giving the reason [from root]: stdout is exactly the pinned list
           expected: all
           actual:
      FAIL HARNESS-183 AC-1: zero bytes: --where answers local, giving the reason [from root]: the first line is exactly the pinned line
           expected: selftest-where: local — cannot compute the diff: cannot classify the changed paths: <fixture>/.claude/harness/paths.conf is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`; defaulting to local
           actual:   selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
      FAIL HARNESS-183 AC-1: zero bytes: --floors cannot compare, giving the reason [from root]: stdout is exactly the pinned list
           expected:
           actual:   alpha
           floors

- *`proven-tree`, 11, all AC-2.* `proven` for three files (3 assertions each:
  the line, `GITHUB_OUTPUT`, the `gh` calls), another reason for two (1 each).

      FAIL HARNESS-183 AC-2: zero bytes: prints exactly the one line
           expected: proven-tree: full — cannot classify the changed paths: <fixture>/.claude/harness/paths.conf is empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
           actual:   proven-tree: proven — tree <T>, pull_request run 4242
      FAIL HARNESS-183 AC-2: without its test rules: prints exactly the one line
           expected: (the same line)
           actual:   proven-tree: full — always-full path package.json: a manifest

- *`settings`, 1, AC-5.*

      FAIL HARNESS-183 AC-5: README.md's paragraph on a guard that cannot run restores paths.conf from HEAD, and no longer from the staging area
           expected:
           actual:   README.md does not hold: `git checkout HEAD -- .claude/harness/paths.conf` puts the committed copy back. If the damaged copy was itself committed, name the last good commit in place of `HEAD`.
           README.md still gives: git checkout -- .claude/harness/paths.conf

- *`doctor`, 5: AC-5, AC-4, and the three `HARNESS-182 AC-5` cases that print
  the BROKEN row* (zero bytes, the first 300 bytes, UTF-16), which differ from
  what doctor prints in the word `HEAD` alone.

      FAIL HARNESS-183 AC-5: the command in the BROKEN row, run as printed, leaves the committed bytes
           expected: exit 0, the committed bytes
           actual:   exit 0, 0 bytes, not the committed ones
      FAIL HARNESS-183 AC-4: rules_whole() is defined in lib.sh and in doctor.sh, byte-identically, and not in phase-guard.sh
           expected: lib defined, doctor defined, same, guard has none
           actual:   lib missing, doctor defined, differs, guard has one too

**Satisfiable.** In a scratch clone with C-2, C-3 and C-5 built, this story's
blocks were run on their own: `selftest-needed` 126 of 126, `proven-tree` 47 of
47, `doctor`'s HARNESS-182 and 183 blocks 12 of 12, and the whole `settings`
suite 116 of 116. `phase-guard` was not run there.

**3. Files.** `.claude/tests/`: `selftest-needed.test.sh`, `proven-tree.test.sh`,
`doctor.test.sh`, `settings.test.sh`, `phase-guard.test.sh`, `floors.conf`,
`floors.test.sh`. What covers which AC is in `## Test plan`. In this story: that
section and this one. No contract block was amended.

**4. What the tests fix.**

- `selftest-needed.sh`: C-3's table and reason, whole, with an **empty stderr**
  for no option and `--where`, and stderr of exactly one line for the other two.
- `proven-tree.sh check`: the line, `proven=false`, no `gh` call, exit 0. Its
  stderr is not looked at.
- `rules_whole() {...}` in `lib.sh` and `doctor.sh`, the same bytes from the name
  to the closing brace, and no such function in `phase-guard.sh`.
- Doctor's third line and the README's sentence, both as C-5 words them (the
  README's line breaks are free).

*Not fixed by a test, but by the contract:* where in `lib.sh` the function stands
(above `classify_stdin`, C-2); the comments and headers; that each call begins a
line (DV-1's `sed` needs it) and that the definition's first line is exactly
`rules_whole() {` (DV-3 needs it); `VERSION`. *A trap:* the word `floor` in what
is added to `lib.sh` breaks an older `selftest-needed` case (C-2).

**5. Passed on arrival.**

| Assertions | What earns them |
|---|---|
| AC-3 in both suites: 48 and 24 | DV-3 (a) |
| `phase-guard`: AC-5's two | DV-3 (b) |
| `doctor`: AC-5's control without `HEAD` | nothing in this repository: it judges git (C-10). It shows the 0-byte outcome the main case must not have |
| `settings`: four controls | each is the check on a text of the suite's own; three of the four must name a fault, and do |
| premises: 3 + 3, 3, 1 | they read fixtures, not scripts |
| AC-1: 32 of 72 | parts of an answer that is already right, each beside a failing part of the same run: one line of stdout, empty stderr, exit 0 for the two files answered `run` |
| AC-2: 9 of 20 | the same: exit 0 for all five; `proven=false` and no `gh` call for the two files answered `full` |

**6. Expected values.** DV-1, DV-2 and DV-3 are **declined here**: GATES owns all
three, and DV-1 and DV-2 need GREEN's change. No mutation was run in RED. The
numbers are worked out from the assertions, except DV-1's, which are RED's own
measured failures, since that mutation puts the same defect back.

| Control | This story's assertions that must fail | that must not |
|---|---|---|
| DV-1 (a) `selftest-needed` | the 40 above: `2013 passed, 40 failed` | the 51 of AC-3 |
| DV-1 (b) `proven-tree` | the 11 above: `238 passed, 11 failed` | the 24 of AC-3 |
| DV-2 | no suite: stdout is AC-1's one line with `<clone>/.claude/harness/paths.conf` as the path, exit 0 | `skip`, exit 1 |
| DV-3 (a) `selftest-needed` | 18 of AC-3: the line in all 12 runs, and exit 1 in the 6 source-only ones; also the premise on what each mode answers | AC-1's 72 |
| DV-3 (a) `proven-tree` | 12 of AC-3: the line, `GITHUB_OUTPUT` and the calls in the 3 source-only runs, the line in the 3 `package.json` ones | AC-2's 20. In a `package.json` run `proven=false` and no call are right either way |
| DV-3 (b) `phase-guard` | AC-5's 2: `exit 2` and the refusal naming `.claude/harness/paths.conf`, in place of `exit 0` and nothing | |

**7. For the implementer.**

- C-6's list of callers and pins was checked against the tree with `git grep` for
  `rules_whole` and for `checkout -- `: nothing is missing from it. Its fixture
  list holds too: no other suite gives these two scripts a `paths.conf` that is
  not whole.
- `selftest-needed.test.sh` counts whole mentions of six paths in its own source.
  RED tripped that once (`floors.test.sh` spelled whole in the new fixture; 41
  failures in place of 40) and builds it from `$H131_FT` now. Every run above is
  from after that correction.
- `gates.sh --fast` passes with nothing run: every gate is unconfigured here, so
  the suites are the evidence.
- `sigpipe`, `grep-count` and `shipped-docs`, run plain because they judge test
  files: 91, 38 and 27 passed, 0 failed.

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

### R-1 (what the cut-before-manifest file holds)

- **Adjudicated R-1:** `opus` (resolved claude-opus-5-6), 2026-12-29, diff review round 1, finding 1; planned on `fable`, run on `opus` by the user's override
- **What was wrong:** the AC-2 premise "what each damaged file holds" in `proven-tree.test.sh` expects the file cut before its first `manifest` rule to hold `all test` rules. That is true only where no `test` rule stands below the `manifest` rules; fantasy-world-builder has five there and manga-translator one, so the suite fails in both on their next refresh (C-8).
- **How it was found:** by the diff review, running the suite with each project's own `paths.conf`. The orchestrator read both files and confirmed a `test` rule below the first `manifest` rule in each. The scripts are right; no criterion, C-2, C-3 or C-4 is in question.
- **What it should assert:** for that one file, that no `manifest` rule and at least one `test` rule is left.
- **What it asserts now:** `beforemanifest: no manifest, at least one test, docs rule gone, cut at [manifest]`. `h183_facts` gets the file's name and says `at least one test` for that file when a `test` rule is left, `no test` when none is. The other seven files' expected texts are unchanged, and so are the 249 assertions and the floor. Test Developer on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), 2026-12-29. All runs below: Windows, Git Bash, local, each in its own clone.
- **Before the edit,** the suite as committed at `a80648e`, with fantasy-world-builder's `paths.conf` in place:

    FAIL HARNESS-183 AC-2 premise: what each damaged file holds
         expected: zero: no manifest, no test, docs rule gone, 0 bytes
         beforemanifest: no manifest, all test, docs rule gone, cut at [manifest]
         utf16: no manifest, no test, docs rule gone, NULs
         notest: all manifest, no test, docs rule last
         insidelast: all manifest, all test, docs rule gone, ends in [docs | **/*.m] and no newline
         actual:   zero: no manifest, no test, docs rule gone, 0 bytes
         beforemanifest: no manifest, some test, docs rule gone, cut at [manifest]
         utf16: no manifest, no test, docs rule gone, NULs
         notest: all manifest, no test, docs rule last
         insidelast: all manifest, all test, docs rule gone, ends in [docs | **/*.m] and no newline
    proven-tree: 248 passed, 1 failed

- **After the edit:** the shipped file, fantasy-world-builder's and manga-translator's, the same answer from each:

    shipped
    proven-tree: 249 passed, 0 failed
    assertion floors: all 1 suite(s) met their declared floor (249 assertions executed, 249 declared).
    fantasy-world-builder
    proven-tree: 249 passed, 0 failed
    assertion floors: all 1 suite(s) met their declared floor (249 assertions executed, 249 declared).
    manga-translator
    proven-tree: 249 passed, 0 failed
    assertion floors: all 1 suite(s) met their declared floor (249 assertions executed, 249 declared).

- **Probe:** one mutation of the shipped `paths.conf` that moves every `test` rule below the last `manifest` rule, so the cut file holds none. This assertion fails and no other: the rules still classify the same paths the same way, and the cut file is refused for its missing docs rule either way.

    bash scripts/mutate.sh .claude/harness/paths.conf '/^test |/{H;d;}; /^manifest | Cargo\.lock/G' -- bash scripts/selftest.sh proven-tree

    FAIL HARNESS-183 AC-2 premise: what each damaged file holds
         expected: zero: no manifest, no test, docs rule gone, 0 bytes
         beforemanifest: no manifest, at least one test, docs rule gone, cut at [manifest]
         utf16: no manifest, no test, docs rule gone, NULs
         notest: all manifest, no test, docs rule last
         insidelast: all manifest, all test, docs rule gone, ends in [docs | **/*.m] and no newline
         actual:   zero: no manifest, no test, docs rule gone, 0 bytes
         beforemanifest: no manifest, no test, docs rule gone, cut at [manifest]
         utf16: no manifest, no test, docs rule gone, NULs
         notest: all manifest, no test, docs rule last
         insidelast: all manifest, all test, docs rule gone, ends in [docs | **/*.m] and no newline
    proven-tree: 248 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte against <clone>/.claude/state/mutations/.claude_harness_paths.conf.20261230T041539Z.659.bak) ===

- **GREEN is a no-op:** the only file changed outside this story is `.claude/tests/proven-tree.test.sh`.

## Diff review

### Round 1 (2026-12-29)

**Model:** `lead-po` on `opus` by explicit override (the row plans `fable`); resolved Opus 5.6 (`claude-opus-5-6`). Reviewed 2026-12-29: `git diff origin/main` at `a80648e`, base `8fdfd7f`, plus the uncommitted note in the story.

What this change does: `selftest-needed.sh` and `proven-tree.sh` now treat a `paths.conf` that is empty or cut short like a missing one. They run everything and say why, instead of answering `skip` or `proven`. The check (`rules_whole`) moves from the phase guard to `lib.sh` so all three share it. Doctor and the README now give a restore command that works when the damaged copy is staged.

**What I ran.** All of it was in clones outside the worktree, deleted since.

- *Linux (WSL, bash 5.2), once with gawk and once with mawk, 0 failed:* `proven-tree` 249, `settings` 116, `doctor` 328, `selftest-needed` 2107, `phase-guard` 598.
- *Consumers' own rules:* `proven-tree`, `selftest-needed` and `doctor` with the real `paths.conf` of clean_calendar, fantasy-world-builder, manga-translator and trump-crime-family (gawk). Two runs failed; see finding 1.
- *Git Bash, by hand:*
  - `selftest-needed.sh` in all four modes with a whole file and with a `lib.sh` from release 197. With a zero-byte file, and with a directory in the file's place, no option only. The zero-byte case also under `bash -e` and `-eu -o pipefail`. Each answered in the safe direction, exit status as in C-3.
  - `rules_whole` on a whole file with a Latin-1 byte in a comment: still whole.
- *`selftest.sh --ci` and `--changed`* on a branch that commits a zero-byte `paths.conf`, with one stub suite. Both ran every suite, and the backticks and `|` in the reason printed unchanged. With release 197's script, `--ci` skipped the suites and exited 0, so the defect is real and closed.
- *The guard from 197 with the new `lib.sh`:* a docs write is allowed as before.
- *The restore command:*

| Where | Result |
|---|---|
| root, damage staged | restores 9370 bytes |
| linked worktree, damage staged | restores 9370 bytes |
| subdirectory | git says the path matches nothing; the old command has the same limit, since the path is relative to the root |
| repository with no commit yet | `invalid reference: HEAD`; doctor's "or add the missing rule" is the way out there |

**Read, nothing found:**

- *Callers.* `selftest.sh`, both workflows, `procedure.md`, `complete-story.md`. None parses the reason. `--floors` exit 1 means "go straight on" in the procedure, and the `--changed` run then judges every suite, so nothing is lost.
- *Which file is read.* `RULES` and `classify_stdin` both take `HARNESS_DIR` as `lib.sh` sets it, so they read the same file.
- *A refresh.* It replaces the whole hooks folder before the scripts and refuses mid-story, so it does not leave a mixed set behind by itself.
- *Comments, headers and records.* I found no false statement except the one finding 1 names.

**Must fix**

1. **A new test fails in two of the projects that take this suite** (`.claude/tests/proven-tree.test.sh:714-719`, "HARNESS-183 AC-2 premise: what each damaged file holds")
   - **What this is:** A check on the test's own made-up files. It expects the `paths.conf` cut before its first `manifest` rule to hold `all test` rules.
   - **Problem:** That is true only when no `test` rule stands below the `manifest` rules. fantasy-world-builder (`test | stryker.config.*`, line 238) and manga-translator (`test | fixtures/**`, line 222) added theirs below. Moving the docs rule last does not change that. With either real file the suite gives `248 passed, 1 failed`:

             expected: beforemanifest: no manifest, all test, docs rule gone, cut at [manifest]
             actual:   beforemanifest: no manifest, some test, docs rule gone, cut at [manifest]

     The script is right and every AC-2 and AC-3 answer passes there. Only this premise is wrong. C-8 asks for these suites to hold in consumers with the older layout.
   - **Fix:** In `.claude/tests/proven-tree.test.sh`, have the premise ask of that one file only that a `test` rule is left, which is all the case needs. I tried it as three changed lines: pass the file's name to the awk in `h183_facts`, print `a test rule` for `beforemanifest` when `c["test"]` is not 0, and expect that text. Result: 249 passed, 0 failed with the shipped file and with both projects' files. The assertion count, and so the floor, does not change. The run above is the failure that shows the assertion can go red. Rerun the suite with those two files after the change.
   - **If we skip it:** The next refresh of either project turns its CI red, because both run the full `selftest.sh` in `boundaries.yml`. The failure names a file that is not damaged.
   - **Route:** RED

**Nice to have**

2. **With an older `lib.sh`, the refusal blames the wrong file** (`.claude/hooks/phase-guard.sh:138,211`)
   - **What this is:** The guard's check that `lib.sh` loaded. It asks for `story_section` only, and now also needs `rules_whole` from that file.
   - **Problem:** With release 197's `lib.sh` beside the new guard, every write in a story is refused with `could not load .claude/harness/paths.conf`, while doctor prints `ok` for both files. A refresh overwrites a project's own `lib.sh` fix, so a project that puts its old copy back lands here. It fails closed. `rules_whole: command not found` on stderr is the only true clue.
   - **Fix:** In `.claude/hooks/phase-guard.sh`, ask for both names in that check: `declare -F story_section rules_whole`. Bash returns 1 when either is missing (checked on Git Bash's bash). The message then names `lib.sh`. The two scripts give the same wrong reason in that state, but they still answer `run` or `full`.
   - **If we skip it:** Someone in that state repairs a file that is not broken. Nothing unsafe is allowed.
   - **Route:** GATES

For the orchestrator, if finding 1 goes back to RED, the record line to paste under `## Regressions`:

- **Adjudicated R-1:** `opus` (resolved Opus 5.6), 2026-12-29, diff review round 1, finding 1.

Finding 1 is a test-portability slip and does not say that a criterion, C-2, C-3 or C-4 is wrong, so it does not count against the PLANNED row's success condition.

Not checked: bash 3.2 and macOS (by reading only, nothing found); a real push run or pull request on GitHub; an actual refresh of a consumer (I swapped in its `paths.conf` only); mawk with the consumers' files; the other suites, which CI runs. DV-1 to DV-3 were read, not repeated.

Verdict: fix 1 first.

### Round 2 (2026-12-29)

**Model:** `lead-po` on `opus` by explicit override (the row plans `fable`); resolved Opus 5.6 (`claude-opus-5-6`). Reviewed 2026-12-29: the fix, `git diff a80648e HEAD` at `74bd4a8`, plus the two uncommitted lines in the story's Notes. Then `git diff origin/main` once more, base `8fdfd7f`.

What this change does: `selftest-needed.sh` and `proven-tree.sh` treat an empty or cut `paths.conf` like a missing one, and the restore command works when the damage is staged. The fix since round 1 changes one test premise. For the file cut before its first `manifest` rule, `h183_facts` now says `at least one test`, so a project may keep `test` rules below its `manifest` rules. No production file moved.

**What I ran.** All in clones outside the worktree, deleted since.

- *Linux (WSL, bash 5.2) with mawk 1.3.4 as `awk`, at `74bd4a8`, each project's own `paths.conf` swapped in, 0 failed:*

| `paths.conf` of | `proven-tree` | `doctor` | `selftest-needed` | `settings` |
|---|---|---|---|---|
| this repository | 249 | round 1 | round 1 | round 1 |
| fantasy-world-builder | 249 | 328 | 2107 | not run |
| manga-translator | 249 | 328 | 2107 | not run |
| clean_calendar | 249 | 328 | 2107 | 116 |
| trump-crime-family | 249 | 328 | 2107 | not run |

  This closes round 1's gap, mawk with the consumers' files, for these three suites. `settings` does not depend on that file.
- *Does `h183_facts` still tell a wrong fixture from a right one?* I took the function out of the committed suite and gave it wrong files (Git Bash, with the shipped rules and fantasy-world-builder's).
  - *The file cut before `manifest`, six wrong versions:* one `manifest` rule kept; cut one line early; cut before the first `test` rule; only the first `test` rule left; nothing cut; docs rule kept. Each gives a line different from the expected one. "No manifest" plus "cut at [manifest]" fixes the place of the cut, so the looser word hides no wrong cut.
  - *The other files, seven wrong versions:* `notest` with one `test` rule left; `insidelast` with a newline, and with nothing cut; `zero` with one byte; `utf16` and `crlf` not converted; `above` with a `test` rule missing and the docs rule last. Each differs too.
  - `shipped` is the reference the others are compared with, so it can only be wrong in where its docs rule stands, which its line states.
- *`check-boundaries.sh`* in a clone holding the story as it is now, with the phase set to REVIEW: exit 0. The R-1 record is accepted, the pasted output is found, and the gate record matches tree `10db4220cf02`. It prints one note, that R-1 names `opus` where the table plans `fable`; `## Model guidance` gives the reason.
- *`attest.sh check -- bash scripts/selftest.sh proven-tree`* in the worktree: `fresh`, exit 0.

**Read, nothing to fix:**

- *The same assumption in the other new tests.* `selftest-needed.test.sh` has a like premise, `beforeharness: no harness, no test`. It needs every `test` rule to stand below the first `harness` rule, which is true in all six `paths.conf` files on this machine. The `doctor` cases state sizes and the last rule only. The new `phase-guard` cases use a zero-byte file. `settings` reads the README.
- *R-1.* The counts are right: five `test` rules below the first `manifest` rule in fantasy-world-builder, one in manga-translator. So are the changed text, the 249 assertions and the unchanged floor. I did not repeat the probe.
- *Notes.* F-4 and the GATES record are true. One line in `## Model guidance` is out of date: "DIFF-REVIEW is planned to run on `opus` too ... Not run yet". The round 1 line below it supersedes it, and nothing reads it.
- *bash 3.2, by reading.* The fix adds one `-v` argument and one balanced condition inside the awk text. No new shell construct.
- *The whole diff again.* Nothing beyond round 1. I agree with leaving round 1's finding 2 as F-4: it fails closed.

**Not a finding, for whoever refreshes manhwa-cropper.** Its `paths.conf` has no `manifest` rule and calls `package.json` `config`. `proven-tree` fails there, 18 of 249 at this commit, but it already failed at `8fdfd7f`, 4 of 202, so this story did not cause it. With `manifest | package.json` added above its first `config` rule, all 249 pass.

Not checked: bash 3.2 and macOS (by reading only); a real push run or pull request on GitHub; an actual refresh of a consumer (I swapped in its `paths.conf` only); the fix on Git Bash with the consumers' files (R-1 records two of the four); the suites left to CI. DV-1 to DV-3 and R-1's probe were read, not repeated.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-30T04:19:57Z
    commit: 64a0372
    tree:   10db4220cf02e52f04d04ac5285424799a635292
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

**GREEN record (2026-12-29).** Built as C-2, C-3 and C-5 say, first in a scratch
clone, then live with `lib.sh` before `phase-guard.sh`. `rules_whole` is at
`lib.sh` 1439, directly above `classify_stdin`; the calls are at
`selftest-needed.sh` 195 and `proven-tree.sh` 140; doctor's third line is 361;
the README sentence starts at 212; `VERSION` is `198 (2026-12-29)`. No contract
block failed to hold. Two wordings are GREEN's own: the function's comment in
`lib.sh` also says why it stands there and names this story, and the
`selftest-needed.sh` header wraps to one more line, naming HARNESS-183.

Attested on the closing tree, one after another, all `exit: 0`, `status: ok`,
tree `127695a0f6542889e984ace6c25a8a6fd85de842` before and after:

| Run | Answer | `duration:` | Log in `.claude/state/attest-logs/` |
|---|---|---|---|
| settings | 116 passed, 0 failed | 13s | `20261230T025750Z.384.log` |
| proven-tree | 249 passed, 0 failed | 48s | `20261230T025803Z.1453.log` |
| doctor | 328 passed, 0 failed | 117s | `20261230T025857Z.2115.log` |
| phase-guard | 598 passed, 0 failed | 208s | `20261230T030055Z.19133.log` |
| floors | 9 passed, 0 failed | 4s | `20261230T030424Z.53561.log` |
| selftest-needed | 2053 passed, 0 failed | 377s | `20261230T030429Z.54355.log` |
| `gates.sh`, full | pass: 0 ran, 7 unconfigured | 1s | `20261230T031046Z.94138.log` |

Run plain, not attested, in the clone, one at a time beside the runs above; every
tracked file under `.claude/` and `scripts/`, and the README, was byte-identical
to the live one (`cmp`) before and after: `lib` 356 (34s), `spawns` 211 (47s),
`guard-equiv` 453 (333s), `sigpipe` 91 (122s), `grep-count` 38 (42s),
`shipped-docs` 27 (9s); 0 failed in each.

Tried by hand in the clone: a zero-byte file through all four modes of
`selftest-needed.sh`, and one cut before the first `harness` rule through no
option, give C-3's answers; doctor prints the new command; the guard refuses a
Write with the zero-byte file, and with the file restored allows a script and
denies a test in GREEN.

The handoff's controls pass, as parts of the totals above. That they can fail is
not shown yet: DV-1 to DV-3 were not run and belong to GATES. The other suites
are left to CI. Not checked: bash 3.2, macOS, Linux. F-3's stale comment in
`phase-guard.sh` is untouched.

**GATES record (2026-12-29).**

- GATES (2026-12-29): GREEN's full gate run stands, tree 6a1ef8a0ec91; not run again. After R-1 the full run was made again: tree 10db4220cf02, pass.
- DV-1, DV-2 and DV-3 all done, each with exactly the failures the handoff predicts. With the one probe of R-1 they are the only mutations of this story.
- Self-test left to CI at GATES → REVIEW (2026-12-29): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash (`--suites` answers all: lib.sh is read by every suite).
- Return R-1 (2026-12-29): GREEN was a no-op, checked by the orchestrator: no production file moved and `proven-tree` passes, 249, in the attested run on this tree. No feature-developer was dispatched. The full gate run below `## Gate results` is the one made in GATES after it.
- F-4, a proposal only (diff review round 1, finding 2, Nice to have, not taken here): with a `lib.sh` older than release 198 beside the new guard, a write is refused, as it should be, but the message blames `paths.conf`; asking `declare -F story_section rules_whole` in the guard's load check would name `lib.sh`.
- selftest-windows (2026-12-29): success on 60403a07b22ffe332acac8df1d6fb1128aa02d7e, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52678954849, 29m41s, 38 harness suite(s) passed.
- gates (2026-12-29): success on the same commit, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52678954844, 3m19s, 38 harness suite(s) passed. boundaries: success, 5s, run 52678954768.
- Merged by the user as PR 273, 468816263d79 (2026-12-30T04:56:55Z).
