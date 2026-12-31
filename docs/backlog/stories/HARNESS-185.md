---
id: HARNESS-185
title: classify.sh, check-boundaries.sh, gates.sh and plan.sh refuse a damaged paths.conf instead of answering from it
slug: classify-sh-check-boundaries-sh-gates-sh
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-185-classify-sh-check-boundaries-sh-gates-sh
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [scripts/classify.sh, scripts/check-boundaries.sh, scripts/gates.sh, scripts/plan.sh, scripts/check-sigpipe.sh, scripts/check-grep-count.sh, .claude/harness/VERSION, .claude/tests/classify.test.sh, .claude/tests/boundaries.test.sh, .claude/tests/gates.test.sh, .claude/tests/plan.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/grep-count.test.sh, .claude/tests/selftest-needed.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh]
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

No epic: harness maintenance. It closes HARNESS-183's follow-up F-2 and
HARNESS-184's F-1 and F-2, asked for by the user on 2026-12-30: "classify.sh,
check-boundaries.sh, gates.sh and plan.sh must not trust a damaged paths.conf
(HARNESS-183 F-2), plus HARNESS-184 F-1 and F-2, use opus 5.6". Fourth of its
line, after HARNESS-182 (the phase guard, doctor), HARNESS-183 (the two CI skip
scripts) and HARNESS-184 (the two tree guards).

All four scripts ask what a path is. The answer comes from
`.claude/harness/paths.conf`, and a path no rule matches is `source`. So with the
rules gone every path is `source`, and none of the four says that anything is
wrong.

**Reproduced 2026-12-30 at `39a6df1`, release 199**, Git Bash on Windows, in
throwaway clones and fixture projects, with ten kinds of `paths.conf`.

*`classify.sh`*, asked for `scripts/plan.sh tests/a.test.ts docs/x.md package.json src/a.ts`:

    whole               harness  test    docs    manifest  source   exit 0
    zero bytes          source   source  source  source    source   exit 0
    cut before `test`   harness  source  docs    source    source   exit 0

Missing, cut to 300 bytes and cut before the first `harness` rule answer like
zero bytes. In this repository `--list source` names 494 files instead of 1, and
`--list harness` says `classify: unknown category "harness"` and exits 2.

*`check-boundaries.sh`*, on a branch whose RED commit adds a production
dependency to `package.json`:

    whole                     FAIL  story T-1: commit fb5dc2b changed 'package.json' outside the test-dependency block ...
    cut before `manifest`     ok    source changes accompanied by test changes (2 source, 1 test)      and that FAIL is gone
    missing, zero bytes, 300 bytes, UTF-16, cut before `harness` or `test`
                              FAIL  4 source file(s) changed with no test changes ... (3 for the last)   and that FAIL is gone
    without its `test` rules  FAIL  2 source file(s) changed with no test changes ...                    and that FAIL is there
    cut in the last rule      as whole

The second row is the one that matters: a check in CI passes over what it exists
to refuse, and prints `ok`. HARNESS-183's follow-up had this by reading only.

*`gates.sh`*, a full run in a story with one passing gate:

    whole                  All required gates passed    tree: e1ead90f...   the committed tree's own hash
    zero bytes             All required gates passed    tree: dad82bc5...
    cut before `manifest`  All required gates passed    tree: 5ec664e1...
    missing                All required gates passed    tree: 7fec7828...

The run is recorded as a pass, against a hash that `check-boundaries.sh` cannot
match once the file is repaired. The whole run has to be made again. So F-2's "they
warn for more, not less" is right about the `covers` warnings and misses this.

*`plan.sh models`*, for a story that writes only `docs` and `harness` paths, under
a policy with the row `except | RED | unenforced | haiku | ...`: RED is on `haiku`
with a whole file and on `opus` with a missing, zero-byte or 300-byte one, exit 0,
no word why. The shipped `models.conf` has no such row, so here nothing changes
today; the row is a documented feature and the `plan` suite tests it.

*The two guards* (`check-sigpipe.sh`, `check-grep-count.sh`) with `lib.sh` missing,
or there and not valid bash: exit 1, which their header calls "a finding", and
`HARNESS_DIR: unbound variable` as the last line.

**What fails if this breaks:** no gate; `gates.sh --list` shows all of them
unconfigured here. The suites named in the Contract are the evidence, and CI runs
them on the pull request. `required_gates` stays empty.

## Acceptance criteria

Terms. **Whole** and **damaged** as in HARNESS-184: whole holds at least one
rule of category `test` and the rule `docs | **/*.md`; anything else is damaged,
a missing file included. **The reason** is this text:

    .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`

**The four kinds** are: missing; zero bytes; without its `test` rules; cut before
its first `manifest` rule, with every `test` rule still there.

- **AC-1 (classify.sh refuses)** — Given a damaged `paths.conf`, when
  `classify.sh` is given paths, then it exits 1, stdout is empty and stderr is
  the one line `classify: cannot classify: <the reason>`. Damaged is each of the
  four kinds; cut before the first `harness` rule; as UTF-16; cut inside its last
  rule (`docs | **/*.m`). With the zero-byte file the same holds for paths on
  stdin, `--only source PATH` and `--list harness`.
  *Today:* every path `source`, or some of them, exit 0; for `--list harness`,
  `unknown category`, exit 2.
- **AC-2 (check-boundaries.sh refuses)** — Given a story branch whose RED commit
  adds a production dependency to `package.json`, and each of the four kinds, when
  `check-boundaries.sh` runs against its base, then it exits 1 and its last line
  is `FAIL  cannot judge the diff: <the reason>`.
  *Today:* that commit is not named for three of the four, and with the
  `manifest` rules cut off the diff is called `ok`.
- **AC-3 (gates.sh refuses)** — Given an active story, a gate that passes, and each
  of the four kinds, when `gates.sh` runs in full, then it exits 2, stdout is
  empty, stderr is the one line `gates: refusing to run. <the reason>`, the
  gate's command has not run, and the story file and
  `.claude/state/last-gate-run` are unchanged. With the zero-byte file the same
  holds for `--fast` and `--gate <id>`, and `--list` and `--audit` answer as they
  do with a whole file.
  *Today:* the gate runs, and the full run is recorded as a pass.
- **AC-4 (plan.sh refuses to plan models)** — Given a story and each of the four
  kinds, when `plan.sh models <id>`, `plan.sh <id>` or `plan.sh write <id>` runs,
  then it exits 2, stdout is empty, stderr is the one line
  `plan: cannot plan the models: <the reason>`, and the story file is unchanged.
  With the zero-byte file, `plan.sh next <id>` answers as it does with a whole one.
  *Today:* exit 0 for all four; with the file missing or empty, RED is on the wrong
  model where the policy has an `unenforced` row.
- **AC-5 (control: a whole file is judged as before)** — Given each of the shipped
  file, the shipped file with CRLF line endings, and `docs | **/*.md` standing
  above the `test` rules, when `classify.sh` is given a `harness`, a `test`, a
  `docs`, a `manifest` and a `source` path, then it names those five categories,
  stderr is empty and it exits 0. And no existing assertion of the suites
  `boundaries`, `gates` and `plan` is changed.
- **AC-6 (the two guards without their library)** — Given `.claude/hooks/lib.sh`
  missing, and given one that is not valid bash, when `check-sigpipe.sh` and
  `check-grep-count.sh` run, then each exits 2, stdout is empty and the last line
  on stderr is `<guard>: cannot judge: cannot load .claude/hooks/lib.sh`.
  *Today:* exit 1, ending in `HARNESS_DIR: unbound variable`.

## Contract

RED may amend any block here, in place, with a reason; GREEN builds what the
amended block says. Line numbers are as of `39a6df1`.

**Writes:** `scripts/classify.sh`, `scripts/check-boundaries.sh`, `scripts/gates.sh`, `scripts/plan.sh`, `scripts/check-sigpipe.sh`, `scripts/check-grep-count.sh`, `.claude/harness/VERSION`, `.claude/tests/classify.test.sh`, `.claude/tests/boundaries.test.sh`, `.claude/tests/gates.test.sh`, `.claude/tests/plan.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/grep-count.test.sh`, `.claude/tests/selftest-needed.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`

Not written: `.claude/hooks/lib.sh`, `.claude/harness/paths.conf`,
`scripts/doctor.sh`, `scripts/phase.sh`, any workflow, `README.md`, `CLAUDE.md`.

**C-1. Who writes what.** RED (test-developer): the nine files under
`.claude/tests/`. GREEN (feature-developer): the other seven.

**C-2. The checks (GREEN).** `rules_whole` and `HARNESS_DIR` come from `lib.sh`,
which all four load. `<the reason>` is the criteria's text, in single quotes.

`classify.sh`, after the options loop, before the comment that starts "The
category has to be one the classifier" (line 71):

    # Without its rules every path is `source`, which reads like an answer
    # (HARNESS-185). 1, as for a lib.sh that does not load: 2 is a wrong call.
    rules_whole "$HARNESS_DIR/paths.conf" \
      || { printf 'classify: cannot classify: %s\n' '<the reason>' >&2; exit 1; }

`check-boundaries.sh`, directly above `changed=$(git diff --name-only` (line 199),
these seven lines, the last one empty:

    # Everything below reads the diff by category: with the `manifest` rules cut
    # off, 3i finds nothing to check and says nothing (HARNESS-185).
    if ! rules_whole "$HARNESS_DIR/paths.conf"; then
      problem 'cannot judge the diff: <the reason>'
      exit $fail
    fi

`gates.sh`, directly above the comment `# IS THE TREE THE CODE?` (line 276), these
seven lines, the last one empty:

    # The recorded tree hash and the `covers` check read every path by category
    # (HARNESS-185). --list and --audit read neither.
    if [ "$LIST" = 0 ] && [ "$AUDIT" = 0 ]; then
      rules_whole "$HARNESS_DIR/paths.conf" \
        || { printf 'gates: refusing to run. %s\n' '<the reason>' >&2; exit 2; }
    fi

`plan.sh`, directly below `die()` (line 32); then a line `  need_rules` directly
after the line that resolves the story in `cmd_models`, in `cmd_write`, and after
the `nxt=` line in `cmd_both`:

    # need_rules   Before anything that asks what a path is (HARNESS-185).
    need_rules() {
      rules_whole "$HARNESS_DIR/paths.conf" \
        || die 'cannot plan the models: <the reason>'
    }

`check-sigpipe.sh` and `check-grep-count.sh`: the `cannot()` line moves, unchanged,
to directly above the line that loads `lib.sh`, and that line gains a tail:

    . "$ROOT/.claude/hooks/lib.sh" || cannot 'cannot load .claude/hooks/lib.sh'

- **The number of lines added to `gates.sh` and `check-boundaries.sh` is binding:
  seven each, at those places.** The `sigpipe` suite pins lines below them (C-6).
- *Why three calls in `plan.sh`.* `cmd_write` and `cmd_both` run `cmd_models`
  inside a pipe, where `die` ends only the subshell. `cmd_write` would go on
  and write an empty table into the story.

**C-3. Exit codes.** Each refusal uses a code that already means the same thing.

| Script | Code | What that code means today | Codes not used |
|---|---|---|---|
| `classify.sh` | 1 | `lib.sh` did not load, so nothing was classified | 2 is a wrong call, with the usage text |
| `check-boundaries.sh` | 1 | a problem was found; it has no other failure | |
| `gates.sh` | 2 | refused, nothing was run | 1 a gate failed, 3 blocked |
| `plan.sh` | 2 | `die`: it could not answer | 1 is a real `CONFLICT` |
| the two guards | 2 | could not judge (HARNESS-184) | 1 a finding |

`classify.sh` is the only reader that says 1 where its siblings say 2. Its header
gains, after the paragraph on `--list` (above line 35): `EXIT STATUS. 0 answered,
1 could not classify (no lib.sh, or a damaged paths.conf: HARNESS-185), 2 a wrong
call.` The other three headers do not change: `gates.sh` prints its header by
line number (`-h`, lines 2-69), and a line there would move a third pin.

**C-4. Where each check sits, and what still works on a damaged file.**

- *`classify.sh`:* before the category check, so `--list harness` gives the reason
  and not "unknown category". `--help` and a wrong option still print the usage.
- *`check-boundaries.sh`:* after the checks on the story files and on runtime
  state, which read no categories, and after "base ref not available", which
  ends the script before it reads the diff. Then it stops, as it does for a branch
  whose story file does not exist (line 322): a later `ok` would rest on wrong
  categories, and the recorded gate hash cannot match.
- *`gates.sh`:* after the `--gate` and `--skip` names are checked, before
  the mutation check and the run lock. `--list` and `--audit` go on working; CI
  runs both as steps of their own.
- *`plan.sh`:* `next`, `after`, `conflicts` and `waves` never ask what a path is
  and are unchanged. So `phase.sh board` is unchanged too. `phase.sh show` asks
  `plan.sh models` with stderr thrown away, so its "Model for" line has no name in
  it on a damaged file.
- *Why not once, in `classify_stdin`.* It runs inside pipes and `$(...)`, where an
  exit ends only the subshell, and it is on the hook's hot path. HARNESS-184 C-4
  decided the same.

**C-5. A missing file is refused like a damaged one.** HARNESS-183 left missing
alone because its two scripts already said so in words of their own. These four
say nothing: measured, a missing file answers exactly like an empty one.
HARNESS-184 made the same choice for its two. *Assumption, told to the user (Q-2
in Notes).*

**C-6. Callers, pins and fixtures.** No signature changes. Found with the
prototype of C-2 or by `grep`:

| Where | What happens |
|---|---|
| `harness_shell_files` (`lib.sh` 440) runs `classify.sh --list harness`, stderr thrown away | its two callers have already refused |
| `boundaries.yml` 33, `gates.yml` 283 | the step fails, with the reason in the log |
| `phase.sh` 245, 249, 258, 334 | C-4 |
| `sigpipe.test.sh` 577-579, 584: the pinned lines | RED: `check-boundaries.sh` 432, 468, 705 become 439, 475, 712; `gates.sh` 949 becomes 956; `gates.sh` 103 stays |
| `sigpipe.test.sh` 958 and 966-970: two `paths.conf` of their own, 2 rules and 75,001, read by `classify.sh` | RED appends `test \| t/**` and `docs \| **/*.md` to both |
| `selftest-needed.test.sh` 387-389: a premise that `classify.sh` calls a harness path `source` with the file missing | RED asks `classify_stdin` through the fixture's `lib.sh` instead; the expected answer stays `source` |

- *The two `sigpipe` fixtures matter beyond their failing half.* Unchanged, the two
  controls fail, and the two assertions that a known category "is not called
  unknown" **pass for nothing**, because a refusal does not say "unknown category".
- With the two lines appended, `rules_whole` takes about 6 s on the 1.6 MB file on
  this busy machine, and calls it whole. The real file takes 0.04 s or less.
- `refresh.test.sh` 44 and 90 write a one-word `paths.conf`. None of the four scripts
  runs on it: the suite passes on the prototype.
- The other fixtures copy the shipped file, or append to it (HARNESS-182 C-7).
- The last three rows are the only existing assertions this story changes. None is
  weakened.

**C-7. HARNESS-184's F-2 (GREEN), words only, no test.** With a path argument the
two guards still answer `scanned 0`, exit 0, for a mistyped folder or a tree git
cannot list. HARNESS-184's AC-3 keeps 0 legal there. In both headers the
`EXIT STATUS` paragraph's last sentence, "with one it can be, for a folder that
holds no harness script.", gains: "It is then also the answer for a mistyped
folder or a tree git cannot list: with an argument, read the census line."

**C-8. The tests (RED).**

- *Build each `paths.conf` from the shipped one by content, never by line number,*
  and check each premise. The suites ship to projects in the older layout, where
  `test` rules stand below `manifest` rules (HARNESS-183's R-1). So start from a
  copy with the `manifest` rules moved below all `test` rules, and the docs rule
  last.
- *Each half of the check decides alone in a named case:* "without its `test`
  rules" for the `test` half; "cut before its first `manifest` rule" (and AC-1's
  "cut inside its last rule") for the docs half.
- Compare stdout, stderr and status apart and whole. The suites' own runners
  (`cls`, `plan`, `run_boundaries`) merge the streams.
- *AC-2:* `manifest_story` (`boundaries.test.sh` 1322) builds the branch. The
  damage goes into the checkout, beside the commit. Check as a premise that with
  the whole file the commit is named.
- *AC-3:* the gate's command writes a marker file, so "has not run" is seen and not
  inferred. Compare the story and `last-gate-run` before and after. A line in
  `project.conf` is `gate | <id> | required | . | <command>`, five fields.
- *AC-4:* one story of `docs` and `harness` paths under `MECHANISM_POLICY`.
  Premise: with the whole file, `models` gives RED the model of its `unenforced`
  row. Each of the three commands with each of the four kinds.
- *AC-6:* a small folder with only the guard and the broken `lib.sh`. Bash prints a
  line of its own first, with a path in it: compare the last line only.
- `sigpipe` and `grep-count` scan these suites. Keep both shapes out of the new
  text, outside quoted heredocs.
- Never touch the live `paths.conf`, scripts or `lib.sh`.

**C-9. Oracle partition.** All six criteria are mechanical. The texts, codes and
places are settled by the criteria, C-2 and C-3. Invent nothing.

**C-10. What passes on arrival.** AC-5; AC-3's `--list` and `--audit`; AC-4's
`next`; the changed `selftest-needed` premise; the changed `sigpipe` fixtures.
RED says so. DV-3 earns the first three. The two changed premises are earned as
RED makes them: the fixtures' controls by their existing pairs (`aaaa` known,
`qqqq` unknown), the `source` premise by watching it fail with the file in place.

**C-11. Floors and VERSION.** Today `classify` 77, `boundaries` 819, `gates` 1256,
`plan` 338, `sigpipe` 136, `grep-count` 83, `selftest-needed` 2053. The first six
rise by what RED adds, in `floors.conf` (with a paragraph in HARNESS-184's form)
and in `floors.test.sh`, and sit below their floor until GREEN. `VERSION` goes from
`199 (2026-12-30)` to `200 (<date of GREEN>)` in GREEN.

**C-12. What to run.** RED: `classify`, `boundaries`, `gates`, `plan`, `sigpipe`,
`grep-count`, `selftest-needed` and `floors` through `scripts/attest.sh`, then
`bash scripts/gates.sh --fast`. GREEN: those, plus `phase` and `refresh`, then the
full `bash scripts/gates.sh`. The rest is CI's.
Times in planning, Windows, two suites side by side, so upper bounds: `plan` 30
min, `boundaries` 22, `gates` 20, `sigpipe` 13, `selftest-needed` 11 (38 in
HARNESS-183), `classify` 2, `refresh` 2, `grep-count` 1. `phase` was not timed.
Run at most two at a time.

## Deferred verifications

Budget (`rules.md`, "Mutation work per story"): DV-1 is the defect put back, DV-2
the probe against a real line of the tree, DV-3 earns what passes on arrival.
**All run in a throwaway clone, never in the working tree.** Each result goes
inside its own entry as a fence or a four-space block.

**DV-1. The defect put back**, in `check-boundaries.sh`, the one of the four that
can call a bad change `ok`. With its `rules_whole` call replaced by `true`, AC-2's
last-line assertion **must** fail for all four kinds, and no older assertion of the
suite may. RED cannot run it: the line does not exist yet. The other three scripts
are seen in this state by RED itself. **Owner: GATES.**
`bash scripts/mutate.sh scripts/check-boundaries.sh 's/rules_whole "\$HARNESS_DIR\/paths.conf"/true/' -- bash scripts/selftest.sh boundaries`

**Result (GATES, 2026-12-31): caught, as predicted.** Clone of `eec9eb6`. All 8 of
AC-2's assertions failed, two for each of the four kinds, and no older one.
The mutated script judged the diff by wrong categories, as release 199 did. Restored.

    === mutate: scripts/check-boundaries.sh (1 line(s) changed by s/rules_whole "\$HARNESS_DIR\/paths.conf"/true/) ===
      201 - if ! rules_whole "$HARNESS_DIR/paths.conf"; then
      201 + if ! true; then
    FAIL HARNESS-185 AC-2: the file missing: exit 1, nothing on stderr, and the last line gives the reason
    FAIL HARNESS-185 AC-2: the file missing: that is the run's one FAIL line, so nothing was judged by wrong categories
    FAIL HARNESS-185 AC-2: zero bytes: exit 1, nothing on stderr, and the last line gives the reason
    FAIL HARNESS-185 AC-2: zero bytes: that is the run's one FAIL line, so nothing was judged by wrong categories
    FAIL HARNESS-185 AC-2: without its test rules: exit 1, nothing on stderr, and the last line gives the reason
    FAIL HARNESS-185 AC-2: without its test rules: that is the run's one FAIL line, so nothing was judged by wrong categories
    FAIL HARNESS-185 AC-2: cut before the first manifest rule: exit 1, nothing on stderr, and the last line gives the reason
    FAIL HARNESS-185 AC-2: cut before the first manifest rule: that is the run's one FAIL line, so nothing was judged by wrong categories
    boundaries: 821 passed, 8 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_check-boundaries.sh.20261231T013956Z.600.bak) ===

**DV-2. A real line of the tree.** With the real `paths.conf` cut from its first
`manifest` rule on, the shipped `check-boundaries.sh` **must** exit 1 with AC-2's
line last. It needs GREEN's change. **Owner: GATES.**
`bash scripts/mutate.sh .claude/harness/paths.conf '/^manifest  *|/,$d' -- bash scripts/check-boundaries.sh main`
Run at planning. Release 199 answers `ok    source changes accompanied by test
changes (0 source, 0 test)`, exit 0; the prototype of C-2 answers AC-2's line, exit 1.

**Result (GATES, 2026-12-31): as predicted.** Same clone; exit 1, AC-2's line last.
Restored.

    === mutate: .claude/harness/paths.conf (31 line(s) changed by /^manifest  *|/,$d) ===
    === mutate: running bash scripts/check-boundaries.sh main ===
    ok    story files validated
    ok    harness state not tracked
    FAIL  cannot judge the diff: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
    === mutate: command exited 1; restored (verified byte-for-byte against .../.claude_harness_paths.conf.20261231T013941Z.2044.bak) ===

**DV-3. What passes on arrival.** Three mutations, each against its one suite, each
of which **must** turn red the assertions it names and nothing else of this
story's that passed on arrival. RED cannot run them: the lines do not exist yet.
**Owner: GATES.**
(a) `classify.sh` refuses always: AC-5's three whole files fail.
`bash scripts/mutate.sh scripts/classify.sh 's/^rules_whole "\$HARNESS_DIR\/paths.conf"/false/' -- bash scripts/selftest.sh classify`
(b) `gates.sh` checks under `--list` and `--audit` too: AC-3's `--list` and `--audit` fail.
`bash scripts/mutate.sh scripts/gates.sh '/^# (HARNESS-185)/,/^fi$/s/^if .*/if true; then/' -- bash scripts/selftest.sh gates`
(c) `plan.sh next` asks for the rules too: AC-4's `next` fails.
`bash scripts/mutate.sh scripts/plan.sh 's/^cmd_next() {$/cmd_next() { need_rules;/' -- bash scripts/selftest.sh plan`
At planning all five expressions were seen to change the one line they should on the
prototype; the suites were not run under them.

**Result (GATES, 2026-12-31): all three caught.** A second clone of `eec9eb6`. (b) and
(c) give the handoff's totals. In (a), of this story's assertions only AC-5's 6
failed; the other 59 failures are older assertions that need an answer. Each file
restored; `mutate.sh --check` clean in both clones and in the working tree.

    (a) 76 - rules_whole "$HARNESS_DIR/paths.conf" \
        76 + false \
    FAIL HARNESS-185 AC-5: the shipped file: exit 0, and stdout whole
    FAIL HARNESS-185 AC-5: the shipped file: stderr, whole
    FAIL HARNESS-185 AC-5: the shipped file with CRLF endings: exit 0, and stdout whole
    FAIL HARNESS-185 AC-5: the shipped file with CRLF endings: stderr, whole
    FAIL HARNESS-185 AC-5: with the docs rule standing above the test rules: exit 0, and stdout whole
    FAIL HARNESS-185 AC-5: with the docs rule standing above the test rules: stderr, whole
    classify: 42 passed, 65 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_classify.sh.20261231T013957Z.674.bak) ===

    (b) 278 - if [ "$LIST" = 0 ] && [ "$AUDIT" = 0 ]; then
        278 + if true; then
    FAIL HARNESS-185 AC-3: zero bytes, --list: exit and stdout as with a whole file
    FAIL HARNESS-185 AC-3: zero bytes, --list: stderr as with a whole file
    FAIL HARNESS-185 AC-3: zero bytes, --audit: exit and stdout as with a whole file
    FAIL HARNESS-185 AC-3: zero bytes, --audit: stderr as with a whole file
    gates: 1284 passed, 4 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_gates.sh.20261231T014014Z.2760.bak) ===

    (c) 260 - cmd_next() {
        260 + cmd_next() { need_rules;
    FAIL HARNESS-185 AC-4: zero bytes, plan.sh next: exit and stdout as with a whole file
    FAIL HARNESS-185 AC-4: zero bytes, plan.sh next: stderr as with a whole file
    plan: 365 passed, 2 failed
    === mutate: command exited 1; restored (verified byte-for-byte against .../scripts_plan.sh.20261231T014713Z.59428.bak) ===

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

Planned by `bash scripts/plan.sh write HARNESS-185` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-30): `lead-po` on `opus`, a departure from the plan (`fable`): the user asked for it for this story, "use opus 5.6". Resolved Opus 5.6 (`claude-opus-5-6`), as this dispatch itself reports. What it changes: the contract comes from the same model that writes and tests the code, so a wrong call in C-2, C-3 or C-4 is less likely to be caught by a different reader.
  Success condition: it holds if the story closes with no entry in `## Amendments`, no return to RED caused by the Contract, and no DIFF-REVIEW finding that a criterion, C-2, C-3, C-4 or C-5 is wrong; any one of those counts against it. RED's own amendments of the Contract do not count either way.
  Verdict at the close (2026-12-31): does not hold, narrowly. No amendment and no return to RED, but diff review round 1, finding 1, says C-4 put the `gates.sh` check on the wrong side of the mutation check. Nice-to-have: `gates.sh` still refuses, and loses only the restore command.
- DIFF-REVIEW, REVIEW and ADJUDICATE are to run on `opus` too, by the same request, which names this story, against the table's `fable`. Each dispatch is recorded below.
- RED (2026-12-30): `test-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the test diff and checked its nine attested runs: all `fresh`, none run again; the 87 failures in the logs are the ones the handoff names.
- GREEN (2026-12-30): `feature-developer` on `opus`, as planned; resolved Opus 5.6 (`claude-opus-5-6`). The orchestrator read the diff and checked its eleven attested runs: all `fresh`, exit 0, none run again.
- DIFF-REVIEW round 1 (2026-12-31): `lead-po`, planned `fable`, run on `opus` by the user's request; resolved Opus 5.6 (`claude-opus-5-6`), as its report says. `Verdict: Ship.`, two Nice-to-have findings.
  Success condition: it holds if CI on the pull request and the user's reading of it turn up no defect in this diff that the review did not name; one that does counts against it.
  Verdict at the close (2026-12-31): holds; all three CI checks passed first time and the merge turned up nothing.
- Oracle partition, for the RED brief: all six criteria mechanical (Contract C-9).
## Out of scope

- **The other users of the classifier in `lib.sh`:** `attest.sh` and the Stop hook
  `gate-reminder.sh`. By reading, a damaged file makes them count more paths as
  code, so they ask for a run again and never skip one.
- **`lib.sh` missing for `check-boundaries.sh`, `gates.sh` and `plan.sh`.** Only the
  two guards were asked for. `classify.sh` already says so.
- **A different definition of "damaged"**, for instance one that asks for a
  `manifest` rule. In the older layout a cut can lose `manifest` rules and keep both
  rules the check asks for (HARNESS-183 C-4).
- **`phase.sh show`'s empty model name** (C-4).
- **A mistyped folder given to the two guards** stays exit 0; only the header says
  so (C-7).
- **Workflows and the projects built on the harness.**

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All at integration level: each script runs whole, as a person or a workflow runs
it. 111 new assertions, in one block at the end of each of six suites. The status
stands in one value with stdout (or with the last line), because each alone can be
right for another reason: `check-boundaries.sh` exits 1 here for want of a gate
record too, and `--list harness` has an empty stdout today.

| Criterion | Suite | Cases | Assertions |
|---|---|---|---|
| AC-1 | `classify` | seven kinds with five paths; zero bytes with paths on stdin, `--only source PATH`, `--list harness`, and started from a folder that holds a whole file | 11 x 2 = 22 |
| AC-5 | `classify` | the shipped file, CRLF, docs rule above the `test` rules | 3 x 2 = 6 |
| AC-2 | `boundaries` | four kinds: exit 1, empty stderr and the last line; that it is the run's one `FAIL` line | 4 x 2 = 8 |
| AC-3 | `gates` | four kinds, `--fast`, `--gate unit`: exit and stdout; stderr; the marker; the story and `last-gate-run` | 6 x 4 = 24 |
| AC-3 | `gates` | `--list` and `--audit`, zero bytes against a whole file | 2 x 2 = 4 |
| AC-4 | `plan` | `models`, `<id>`, `write` with four kinds: exit, stdout and the story; stderr | 12 x 2 = 24 |
| AC-4 | `plan` | `next`, zero bytes against a whole file | 2 |
| AC-6 | `sigpipe`, `grep-count` | `lib.sh` missing; not valid bash: exit and stdout; last line of stderr | 4 each |
| premises | all six | what the made files hold; with a whole file the commit is named, the run is recorded, `--list` and `--audit` name the gate, RED is on its `unenforced` row, `next` names a command; the second `lib.sh` is not valid bash | 2, 2, 4, 3, 1, 1 |

*Which half of the check decides alone.* `notest` holds the docs rule and every
`manifest` rule but no `test` rule; `nomanifest`, and in `classify` also
`insidelast`, holds every `test` rule but not the docs rule. A premise in each
suite shows it.

*The files* are made from the project's own `paths.conf` by content, in the older
layout: the `manifest` rules directly below the last `test` rule, the docs rule
last. AC-5's first two are the real file, not rearranged.

*Two additions to the criteria, both from the Contract.* The start from another
folder pins `$HARNESS_DIR` (HARNESS-184's R-1). The one `FAIL` line pins C-4's
"then it stops".

*Existing tests changed (C-6), none weakened:* the four pinned lines in `sigpipe`;
its two `paths.conf` fixtures, now whole; one premise in `selftest-needed`.

## Handoff: RED -> GREEN

**1. Commands.** One at a time: `selftest.sh` takes this worktree's run lock, and a
second run is refused.

    bash scripts/attest.sh -- bash scripts/selftest.sh classify
    bash scripts/attest.sh -- bash scripts/selftest.sh boundaries
    bash scripts/attest.sh -- bash scripts/selftest.sh gates
    bash scripts/attest.sh -- bash scripts/selftest.sh plan
    bash scripts/attest.sh -- bash scripts/selftest.sh sigpipe
    bash scripts/attest.sh -- bash scripts/selftest.sh grep-count
    bash scripts/attest.sh -- bash scripts/selftest.sh selftest-needed
    bash scripts/attest.sh -- bash scripts/selftest.sh floors

**2. The runs, all on tree `0bf6997f4fec88608e19fc2aee0ed9c8119acb25`,** Windows,
local, with another run beside most of them. Logs are under
`.claude/state/attest-logs/`.

| Run | Now | GREEN must reach | `exit:`, `duration:` | `last:` | Log |
|---|---|---|---|---|---|
| classify | 85 passed, 22 failed | 107, 0 | 1, 30s | `1 of 1 harness suite(s) FAILED.` | `20261230T211606Z.1055.log` |
| boundaries | 821 passed, 8 failed | 829, 0 | 1, 992s | `1 of 1 harness suite(s) FAILED.` | `20261230T213722Z.53187.log` |
| gates | 1264 passed, 24 failed | 1288, 0 | 1, 443s | `1 of 1 harness suite(s) FAILED.` | `20261230T215356Z.165604.log` |
| plan | 343 passed, 24 failed | 367, 0 | 1, 596s | `1 of 1 harness suite(s) FAILED.` | `20261230T220120Z.227184.log` |
| sigpipe | 136 passed, 5 failed | 141, 0 | 1, 152s | `1 of 1 harness suite(s) FAILED.` | `20261230T221118Z.296370.log` |
| grep-count | 84 passed, 4 failed | 88, 0 | 1, 124s | `1 of 1 harness suite(s) FAILED.` | `20261230T211637Z.4331.log` |
| selftest-needed | 2053 passed, 0 failed | 2053, 0 | 0, 1118s | `1 harness suite(s) passed.` | `20261230T211843Z.11080.log` |
| floors | 9 passed, 0 failed | 9, 0 | 0, 5s | `1 harness suite(s) passed.` | `20261230T211559Z.407.log` |
| `gates.sh --fast` | nothing to run, every gate is unconfigured | | 0, 1s | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `20261230T221350Z.305831.log` |

The third column is measured, not guessed: the same nine test files on a scratch
clone with C-2 built gave exactly those numbers, and `lib` 356 and `shipped-docs`
27, 0 failed. The six suites that fail also say they are below their floor, which is
expected until GREEN.

**The failures are the right ones.** 86 of the 87 are AC-1 to AC-4 and AC-6, and no
script fails for another reason: each runs and answers from the damaged file, or,
for the guards, dies of the unbound variable. The 87th is the older assertion on the
pinned lines, which now names where the lines will be.

    FAIL HARNESS-185 AC-1: cut before the first manifest rule: exit 1, and stdout whole
         expected: exit 1
         <end>
         actual:   exit 0
         harness	scripts/x.sh
         test	tests/a.test.ts
         docs	docs/x.md
         source	package.json
         source	src/a.ts
         <end>
    FAIL HARNESS-185 AC-1: cut before the first manifest rule: stderr, whole
         expected: classify: cannot classify: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
         <end>
         actual:   <end>
    FAIL HARNESS-185 AC-2: cut before the first manifest rule: exit 1, nothing on stderr, and the last line gives the reason
         expected: exit 1, stderr [], last line:
         FAIL  cannot judge the diff: .claude/harness/paths.conf is missing, empty, cut short or unreadable: it must hold a `test` rule and the rule `docs | **/*.md`
         actual:   exit 1, stderr [], last line:
         ok    ## Handoff is filled in
    FAIL HARNESS-185 AC-3: zero bytes: the gate's command has not run
         expected: not run
         actual:   ran
    FAIL HARNESS-185 AC-3: zero bytes: the story file and last-gate-run are unchanged
         expected: story as before, last-gate-run as before
         actual:   story changed, last-gate-run changed
    FAIL HARNESS-185 AC-4: the file missing, plan.sh write H185: exit 2, the story file unchanged, and nothing on stdout
         expected: exit 2, story as before
         <end>
         actual:   exit 0, story changed
         wrote the model plan into docs/backlog/stories/H185.md
         <end>
    FAIL HARNESS-185 AC-6: lib.sh missing: exit 2, and nothing on stdout
         expected: exit 2
         <end>
         actual:   exit 1
         <end>
    FAIL HARNESS-185 AC-6: lib.sh missing: the last line on stderr
         expected: check-grep-count: cannot judge: cannot load .claude/hooks/lib.sh
         actual:   scripts/check-grep-count.sh: line 325: HARNESS_DIR: unbound variable
    FAIL C-5 freshness: all twelve status-discarded lines are still where this suite says they are
         actual:   12 lines,
           scripts/check-boundaries.sh:439 no longer holds [res=$(printf] - it holds: ...

**3. Files.** `.claude/tests/`: `classify`, `boundaries`, `gates`, `plan`, `sigpipe`,
`grep-count` and `selftest-needed` `.test.sh`, `floors.conf`, `floors.test.sh`. New
floors: 107, 829, 1288, 367, 141, 88; `selftest-needed` stays 2053. In this story
`## Test plan` and this section. **No Contract block was amended.**

**4. What the tests fix.**

- the four refusal texts and the guards' line, byte for byte, one newline at the
  end; the exit codes of C-3; stdout empty, except for `check-boundaries.sh`, whose
  line is on stdout, is its last and its one `FAIL` line, with stderr empty;
- the file that counts is the script's own tree's, wherever it is started;
- `gates.sh` refuses before the gate, the story and `last-gate-run`;
- **the number of lines:** seven above the pinned lines in `check-boundaries.sh` and
  in `gates.sh` (439, 475, 712, 956; `gates.sh` 103 does not move).

*Not fixed by a test:* the spelling of the checks (DV-1's and DV-3's `sed` need it as
in C-2); that `--help` and a wrong option still print the usage (C-4); the header
texts of C-3 and C-7; `VERSION`.

**5. C-6 checked against the tree.** Every row holds as written: the callers in
`scripts/`, `.claude/hooks/` and `.github/`, the pinned lines, and every suite that
writes a `paths.conf` of its own. One more was looked at and is unaffected:
`proven-tree.test.sh` 503 puts a rule in front of the shipped file, which stays
whole. In `gates.sh` and `plan.sh` the lines printed by `--help` stand above the
additions.

**6. Passed on arrival: 25 of the 111, and three changed ones.**

| Assertions | What earns them |
|---|---|
| AC-5, 6 | DV-3 (a) |
| AC-3 `--list` and `--audit`, 4 | DV-3 (b) |
| AC-4 `next`, 2 | DV-3 (c) |
| premises, 13 | they judge the test's own files, or what the scripts do today with a whole file |
| `selftest-needed`, "misfiles scripts/x.sh as source" | seen by RED: the same expression answers `source` with the file missing and `harness` with it in place |
| `sigpipe`, the two whole fixtures | their pairs: `aaaa` known, `qqqq` unknown, both on the prototype |

**7. Expected values.** **DV-1, DV-2 and DV-3 are declined here: GATES owns them, and
all need GREEN's lines.** RED ran no mutation. The totals below are worked out from
the assertions and are claims until measured. The last three rows are not owed; they
say which assertion holds each of C-2's three calls in `plan.sh`.

| Mutation | Must fail | Total |
|---|---|---|
| DV-1 | AC-2, all 8 | `boundaries` 821 passed, 8 failed |
| DV-2 | no suite: exit 1, AC-2's line last | |
| DV-3 (a) | AC-5's 6, and older assertions that need an answer (not counted) | |
| DV-3 (b) | `--list` and `--audit` with zero bytes, 4 | `gates` 1284 passed, 4 failed |
| DV-3 (c) | `next` with zero bytes, 2 | `plan` 365 passed, 2 failed |
| `need_rules` out of `cmd_models` | `models`, 4 kinds, 8 | `plan` 359 passed, 8 failed |
| `need_rules` out of `cmd_both` | `plan.sh H185`, 4 kinds, exit and stdout, 4 | `plan` 363 passed, 4 failed |
| `need_rules` out of `cmd_write` | `write`, 4 kinds, exit, stdout and story, 4 | `plan` 363 passed, 4 failed |

**8. For the implementer.**

- *Consumer projects.* The new blocks of `classify`, `boundaries`, `gates` and `plan`
  were run on the prototype with the `paths.conf` of clean_calendar,
  fantasy-world-builder, manga-translator and trump-crime-family: all pass. A fifth
  copy on this machine, manhwa-cropper, is older than `VERSION` and has no `manifest`
  category; there 23 of the 101 fail. It holds neither these scripts' suites in
  this form nor a category the criteria ask for, so nothing was changed for it.
- Both guards over the tree with the new tests, on the prototype: 0 findings.
- Not run: bash 3.2, mawk, BSD tools, macOS, Linux. The blocks were written for them
  by reading.
- Model: `test-developer` on `opus`, resolved Opus 5.6 (`claude-opus-5-6`).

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

### Round 1 (2026-12-31)

Reviewer: fresh `lead-po` on the DIFF-REVIEW row, planned `fable`, run on `opus` at the user's request. Resolved: Opus 5.6 (`claude-opus-5-6`). Reviewed `main...HEAD`, 39a6df1 to f157eb0.

What this change does: `paths.conf` is the file that says which category every path has. When it is missing or damaged, `classify.sh`, `check-boundaries.sh`, `gates.sh` and `plan.sh` (the parts that plan models) now stop with one clear message instead of answering from it. The two tree guards say `cannot judge`, exit 2, when `lib.sh` does not load, and their headers now explain exit 0 on a mistyped folder.

I found no Must fix and no Should fix. The two items below are small, and neither lets a wrong answer through.

**Nice to have**

1. **After a killed mutation of `paths.conf`, `gates.sh` no longer says how to undo it** (`scripts/gates.sh:276-281`, above the mutation check at 283-303)
   - **What this is:** `mutate.sh` changes a file for one test run and then puts it back. If it is killed, a backup and a marker stay behind, and `gates.sh` used to print the exact command that restores the file.
   - **Problem:** The new check runs before that one. I killed `mutate.sh .claude/harness/paths.conf '1,$d'` with `kill -9` in a clone. Release 199's `gates.sh` named the file, the backup and the `cp` command. The new one prints only `gates: refusing to run. .claude/harness/paths.conf is missing, empty, cut short or unreadable ...`. Both exit 2 and run nothing. DV-2 of this story is exactly such a mutation.
   - **Fix:** Move the seven-line block below the mutation check, in `scripts/gates.sh`. No line is added, and the pinned lines 103 and 956 stay where they are. AC-3 still holds, because its fixture has no stranded mutation. Contract C-4 says "before the mutation check", so that sentence would need changing with it.
   - **If we skip it:** Someone may restore the file from git first, and only the next run points to the backup. The backup is not lost, and `mutate.sh --check` still shows it.
   - **Route:** GATES

2. **A zero-byte `lib.sh` still gives the old answer in the two guards** (`scripts/check-sigpipe.sh:96`, `scripts/check-grep-count.sh:100`)
   - **What this is:** The new `|| cannot ...` fires only when loading `lib.sh` fails.
   - **Problem:** An empty file loads without error. Both guards then end in `HARNESS_DIR: unbound variable`, exit 1, which their header calls a finding. I measured this in a folder that held only the scripts and an empty `lib.sh`. AC-6 asks only for "missing" and "not valid bash", so no criterion is broken.
   - **Fix:** Add one line after the load in `scripts/check-sigpipe.sh` and `scripts/check-grep-count.sh`: `declare -F rules_whole >/dev/null || cannot 'cannot load .claude/hooks/lib.sh'`. `proven-tree.sh` and `selftest-needed.sh` already test for a function this way. In `check-sigpipe.sh`, check whether a pinned line moves.
   - **If we skip it:** The run still fails, so nothing passes wrongly. Only the exit code and the message mislead.
   - **Route:** GATES

**What I checked, and how**

- *Callers.* I searched `scripts/`, `.claude/hooks/` and `.github/` for everything that runs the four scripts, and read the callers that use their output or exit code.
  - `harness_shell_files` throws away the stderr of `classify.sh`, but both of its callers have already refused by then.
  - Only `cmd_models`, `cmd_both` and `cmd_write` in `plan.sh` ask for categories, and all three are covered outside a pipe.
- *Commands that must keep working.* With `paths.conf` emptied through `mutate.sh`, these print byte for byte the same stdout as with a whole file, exit 0: `phase.sh board`, `plan.sh after`, `plan.sh conflicts`, `plan.sh waves` and `ci-local.sh --dry-run`. `check-sigpipe.sh` refuses, exit 2.
- *Header texts.* A mistyped folder given to `check-sigpipe.sh` prints `scanned 0`, exit 0, before and after the change, as the new header says. I read the other new comments against the code and found none that is wrong.
- *Consumer projects.* `rules_whole` calls the `paths.conf` of all five projects on this machine whole, `manhwa-cropper` included, so none is newly refused.
- *Linux, which had not been run.* I ran the six changed script suites whole, on WSL Ubuntu 24.04 (bash 5.2.21, gawk):

| Suite | Passed | Failed |
|---|---|---|
| `classify` | 107 | 0 |
| `grep-count` | 88 | 0 |
| `plan` | 367 | 0 |
| `gates` | 1297 | 0 |
| `sigpipe` | 141 | 0 |
| `boundaries` | 829 | 0 |

- *Suites not listed as run on this tree.* I ran 12 that can be affected by these scripts, in a clone on Windows. All passed with 0 failed:

| Suite | Passed | Suite | Passed |
|---|---|---|---|
| `rules-trim` | 261 | `run-lock` | 230 |
| `procedure` | 830 | `story` | 103 |
| `proven-tree` | 249 | `shipped-docs` | 27 |
| `security-audit` | 52 | `reporting` | 53 |
| `policy` | 44 | `settings` | 116 |
| `ci-local` | 78 | `profiles` | 132 |

- *The tests.* I read all the new assertions. Exit code, stdout and stderr are compared whole, or the last line where bash adds its own. Each half of the check decides alone in a named case, and each damaged file is checked as a premise. I found none that can pass for the wrong reason.
- *Looked at and not a finding.* `classify.sh` does not set `CLAUDE_PROJECT_DIR` itself, so if that variable names another folder, it judges and answers by that folder's `paths.conf`. It did so before this change too, and no caller in the repository runs it that way.
- *Load assumed.* One developer machine and one CI run per pull request. The new check starts no extra process.

Two of my own runs do not count, and I replaced both. The first suite loop shared a clone with the damaged-file probe, so I stopped it and reran it in a clone of its own. The first Linux loop ran no suite because of a quoting mistake, and I reran it from a script file. I changed nothing in the worktree. The clones are still in `C:/Users/ryanc/AppData/Local/Temp/claude/s/034681211236/scratchpad/h185-review`.

Not checked: macOS, bash 3.2, mawk and BSD tools, a real CI run, and these suites the diff can affect: `attest`, `dispatch`, `doctor`, `gate-reminder`, `host-load`, `lib`, `mutate`, `phase-guard`, `run-queue`, `selftest`, `worktree`. I took DV-1 to DV-3 and the other recorded Windows suite results as reported.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-30T23:09:16Z
    commit: 428c7b8 (working tree had uncommitted changes)
    tree:   2f647a7a499b1b8e47c38ebe67fe965841ca6726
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


**Planning record (2026-12-30).** `main` at `39a6df1`, clean, no active story;
`HARNESS-185` was free. Type `fix`: AC-1 to AC-4 and AC-6 reproduce the bugs.

**One cycle, not split.** The four scripts share one behaviour, one message and one
check, five to eight lines in each, and each has its own suite. Split by
script they would be up to five stories that all write `VERSION`, `floors.conf` and
`floors.test.sh`, so they would run one after the other, each with its own full CI
run. HARNESS-184's F-1 is a one-line change of the same kind (say "cannot judge"
rather than fail in passing) in a suite this story opens anyway, and its F-2 is a
sentence. What is wide is RED, nine test files; hence `/advance-story`.

**What was measured, and how.** Throwaway clones and fixture projects outside the
repository, one clone with C-2 built as a prototype. Git Bash on Windows.

- *Release 199:* the four scripts with ten kinds of `paths.conf` (Context); the two
  guards with `lib.sh` missing and with invalid bash in it.
- *The prototype:* every kind of AC-1, with stdin, `--only`, `--list` and `--help`
  on zero bytes; AC-2 with the four kinds; AC-3 with the four kinds, `--fast` and
  `--gate` on some of them, `--list` and `--audit` byte for byte the same on zero
  bytes; AC-4's three commands with the four kinds; AC-5's three files; AC-6. All
  as the criteria say.
- *Suites on the prototype, unchanged:* `boundaries` 819, `gates` 1256, `plan` 338,
  `classify` 77, `grep-count` 83, `phase` 286, `refresh` 226, `attest` 265, `spawns`
  211, `worktree` 73, all passed; `selftest` 538 with none failed. `sigpipe` 133
  passed, 3 failed and `selftest-needed` 2052 passed, 1 failed: exactly C-6's rows.
- *Kinds that already answered right* on release 199 and are refused after this: a
  file cut in its last rule, and for `plan.sh` some of the partly cut ones. One
  definition of damaged for every reader, as in HARNESS-184 C-3.
- *The five projects on this machine* have whole files, by the function itself.

*Not measured:* bash 3.2, macOS, Linux; a real CI run; the full self-test.

**Questions for the user.** Each is written into the story as an assumption, with
the recommended answer; an answer the other way changes the criteria before RED.

- **Q-1.** Should `check-boundaries.sh` fail the pull request on a damaged
  file, and stop there? *Assumed: yes.* The alternative reports the problem and runs
  the later checks too, with answers that may be wrong.
- **Q-2.** Should a missing file be refused like a damaged one, in all four?
  *Assumed: yes* (C-5). The alternative leaves a missing file as it is today,
  answered as if every path were `source`.
- **Q-3.** Should `plan.sh` refuse to plan models although the shipped policy has no
  row that a damaged file can change? *Assumed: yes*, since a project may have one
  and the request names it. The alternative refuses only when `models.conf` has an
  `unenforced` row.

All three were put to the user in chat (2026-12-30) with what they mean; the user
started the story without changing any, so all three stand as assumed.

**GREEN record (2026-12-30).** C-2, C-3, C-7 and the `VERSION` line (`200
(2026-12-30)`) were built as written, in the seven files of C-1; no difference from
C-2. `git diff --numstat`: `gates.sh` 7/0, `check-boundaries.sh` 7/0,
`classify.sh` 8/0, `plan.sh` 9/0, each guard 4/2, `VERSION` 1/1. C-7's sentence and
the `EXIT STATUS` paragraph are only wrapped to the header's width.

All runs through `scripts/attest.sh`, one at a time, on tree
`560b0102bc014c050d213d9fe699a4319b9938dc`; logs under `.claude/state/attest-logs/`.

| Run | Passed, failed | `exit:`, `duration:` | Log |
|---|---|---|---|
| classify | 107, 0 | 0, 27s | `20261230T222050Z.1622.log` |
| grep-count | 88, 0 | 0, 56s | `20261230T222118Z.3315.log` |
| floors | 9, 0 | 0, 4s | `20261230T222215Z.7229.log` |
| sigpipe | 141, 0 | 0, 157s | `20261230T222221Z.7604.log` |
| plan | 367, 0 | 0, 476s | `20261230T222459Z.17058.log` |
| gates | 1288, 0 | 0, 419s | `20261230T223255Z.51923.log` |
| boundaries | 829, 0 | 0, 970s | `20261230T223956Z.82531.log` |
| selftest-needed | 2053, 0 | 0, 408s | `20261230T225607Z.137791.log` |
| phase | 286, 0 | 0, 268s | `20261230T230256Z.158473.log` |
| refresh | 226, 0 | 0, 108s | `20261230T230726Z.176932.log` |
| full `gates.sh` | 0 ran, 7 unconfigured | 0, 1s | `20261230T230915Z.182831.log` |

*By hand, in a throwaway clone, against a clone of the RED commit:* on a zero-byte
`paths.conf`, `classify.sh --help` and `classify.sh --bogus` print the same bytes as
before, exit 2; `gates.sh -h` (68 lines) and `plan.sh --help` (6 lines) print the
same bytes as before, exit 0, with the whole file. Both guards over the real tree:
70 files, 0 findings. This branch against `main` with the real `paths.conf` cut at
its first `manifest` rule, missing, and empty: exit 1, AC-2's line last.

*Not checked:* DV-1 to DV-3 (GATES owns them), bash 3.2, macOS, Linux, CI, and the
suites not in the table. The full gate run ran no gate, since none is configured
here: the suites above are the evidence, not that pass.
Model: `feature-developer`, planned `opus`, resolved Opus 5.6 (`claude-opus-5-6`).

- GATES (2026-12-31): GREEN's full gate run stands, tree 560b0102bc01 (gate stamp `TREE=` 2f647a7a499b); not run again.
- GATES (2026-12-31): DV-1 to DV-3 run by the orchestrator in two throwaway clones of `eec9eb6`; every count is the predicted one. DV-3 (c), `plan` 365 passed and 2 failed, and (b), 1284 and 4, also stand for the handoff's mutation table. No dispatch was needed in this phase, so no model is recorded for it.
- Self-test left to CI at GATES → REVIEW (2026-12-31): selftest-where: ci — .github/workflows/selftest-windows.yml runs this selection on the recorded Git Bash
- Diff review round 1, acted on by the orchestrator: both findings are Nice-to-have, so listed and not fixed here. F-1 was checked by reading `gates.sh`: the `paths.conf` check does stand above the mutation check. It says C-4's "before the mutation check" is the worse order, so for PLANNED's success condition it is to be weighed at the close.
- selftest-windows (2026-12-31): success on e80401e, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52885924129, 20m53s, `33 harness suite(s) passed.`
- gates (2026-12-31): success on e80401e, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52885924153, 2m26s, Linux, `38 harness suite(s) passed.` boundaries: success, https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/52885924175.
- Merged (2026-12-31T06:45:59Z): PR 275 as 2895cfc0df1f, no comments or reviews. CI timings: `selftest-windows` 20m53s of its 150-minute limit; `gates` 2m26s.
