---
id: HARNESS-129
title: Phase guard judges a write with fewer processes
slug: phase-guard-judges-a-write-with-fewer-pr
epic: 
type: feature
status: done
phase: DONE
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
   **Not built (decided by the user, 2026-11-29, at GREEN).** With it, HARNESS-128's
   frozen controls that a fast-path-off `git status` starts at least 4
   programs fail (it starts 3). No acceptance criterion needs it; see `## Notes`.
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

*Amended by RED (2026-11-29), with the reason.* What RED added is payloads
69..99 in `.claude/tests/fixtures/guard/`, each with its golden record
captured from the guard before GREEN (records 01..68 byte-identical). Three
changes against the list above:

- **The non-ASCII name is judged outside the corpus, against grep's own
  answer, not against a byte golden.** Its verdict today is whatever
  `grep '[[:alnum:]]'` says for the byte, and that is locale-dependent:
  measured on this host, `printf '\303\251' | grep -q '[[:alnum:]]'` exits 1
  under the inherited locale and under `LC_ALL=C`, and 0 under
  `LC_ALL=C.UTF-8`. A golden captured here would encode this host's locale
  and fail on a runner with another. `guard-equiv.test.sh` builds the payload
  (`echo x > ` and the two bytes), asks grep in the environment the hook
  inherits, and requires the hook's verdict and decline-log line to be
  grep's answer, fast path on and off. That is step 9's claim exactly: a
  token holding a byte above 0x7F gets grep's answer, whatever it is.
- **The step 7 spellings are expanded by placeholders** that `judge` now
  understands: `@ROOT_UPPER@`, `@ROOT_LOWER@`, `@ROOT_BS@`, `@ROOT_POSIX@`,
  `@ROOT_WIN@`. Where the fixture root has no drive (a Linux runner's
  `/tmp/...`) both drive placeholders expand to the root's own spelling, so
  their golden (a denial on `src/main.ts`) is the same bytes on every host and
  the assertion count does not depend on the host. Under Git Bash the root is
  `/c/Users/...` (TMPDIR is on a drive) and both drive forms are exercised.
- **The Write with `"notebook_path"` in its content is allowed today**, and
  that is its golden (`70-allow-write-content-names-notebook-path`): the JSON
  carries the key as `\"notebook_path\"`, whose escaped quotes neither
  today's `json_get_string` nor step 1's key test reads as a key.
- `--` is a `touch --` (`96-allow-touch-dashdash-no-candidate`): a lone `--`
  starts with `-`, the candidate filter drops it, and the guard logs a
  no-candidate write command - the candidate never reaches
  `path_is_implausible`. `=`, `[^` and `_` do reach it and are declined as
  implausible targets.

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

**DV-1 result (GATES, 2026-11-29): the count rose to 17 and only the bound assertions failed.** `bash scripts/mutate.sh .claude/hooks/phase-guard.sh 's/case "$MASKED" in \*'\$'\*) ASSIGNMENTS=/case "$MASKED" in *) ASSIGNMENTS=/' -- bash scripts/selftest.sh spawns`. Every verdict assertion still passed; AC-3's bound fails too, the same helper running on the allowed redirect.

```
=== mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/case "$MASKED" in \*'\$'\*) ASSIGNMENTS=/case "$MASKED" in *) ASSIGNMENTS=/) ===
  278 -     case "$MASKED" in *'$'*) ASSIGNMENTS="$(shell_assignments "$MASKED")" ;; esac
  278 +     case "$MASKED" in *) ASSIGNMENTS="$(shell_assignments "$MASKED")" ;; esac
=== mutate: running bash scripts/selftest.sh spawns ===
    FAIL AC-1: echo hi > src/main.ts spawns at most 12 external processes
         spawned 17
    FAIL HARNESS-035 AC-6: with cwd in the input, echo hi > src/main.ts spawns at most 12
         spawned 17
    FAIL AC-3: echo hi > docs/x.md: spawns at most 10 external processes
         spawned 15
    FAIL AC-3: echo hi > docs/x.md, cwd in the input: spawns at most 10 external processes
         spawned 15
spawns: 149 passed, 4 failed
FAIL spawns  did 149 units of work, below the floor of 153 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_phase-guard.sh.20261129T195246Z.4077956.bak) ===
  278:     case "$MASKED" in *'$'*) ASSIGNMENTS="$(shell_assignments "$MASKED")" ;; esac
```

- **DV-2 (AC-5: a skip that is wrong).** With the unmask condition made
  never true, so that no target is unmasked, the corpus payload for the
  quoted target with a space **must** differ from its golden, and the
  unquoted payload beside it still match. Suite: `guard-equiv`. **Owner:
  GATES.**

**DV-2 result (GATES, 2026-11-29): the quoted-space payload differs from its golden; the unquoted one still matches.** `bash scripts/mutate.sh .claude/hooks/phase-guard.sh 's/target="$(printf '%s' "$target" | unmask_shell_quotes)" ;;/: ;;/' -- bash scripts/selftest.sh guard-equiv`. Payload 80 (quoted space) and 81 (`>` in a quoted name) fail in both modes; 82 (unquoted plain) is not among the failures. The two AC-6 failures are the nested `phase-guard.test.sh`, which also unmasks. A first attempt was cut off when the session ended; `mutate.sh --check` reported it, the file was restored by its printed `cp`/`cmp` recipe, and this is the re-run.

```
=== mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/target="$(printf '%s' "$target" | unmask_shell_quotes)" ;;/: ;;/) ===
  331 -           target="$(printf '%s' "$target" | unmask_shell_quotes)" ;;
  331 +           : ;;
=== mutate: running bash scripts/selftest.sh guard-equiv ===
    FAIL AC-3 (shipped): 80-deny-quoted-space.payload - stdout and decline log equal the golden
    FAIL AC-3 (shipped): 81-deny-quoted-gt-in-name.payload - stdout and decline log equal the golden
    FAIL AC-3 (shipped): the whole run is byte-identical to verdicts.golden
    FAIL AC-3 (switched): 80-deny-quoted-space.payload - stdout and decline log equal the golden
    FAIL AC-3 (switched): 81-deny-quoted-gt-in-name.payload - stdout and decline log equal the golden
    FAIL AC-3 (switched): the whole run is byte-identical to verdicts.golden
    FAIL AC-6: with HARNESS_GUARD_NO_FASTPATH=1, phase-guard.test.sh exits 0
    FAIL AC-6: with HARNESS_GUARD_NO_FASTPATH=1, its summary line reports 0 failed
guard-equiv: 341 passed, 8 failed
FAIL guard-equiv  did 341 units of work, below the floor of 349 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_phase-guard.sh.20261129T205719Z.770.bak) ===
  331:           target="$(printf '%s' "$target" | unmask_shell_quotes)" ;;
```

- **DV-3 (AC-7: the restore).** With the line that turns `nocasematch` back
  off removed from `to_rel`, AC-7's "still off afterwards" assertion
  **must** fail. Suite: whichever holds AC-7 (`spawns`, beside the
  HARNESS-025 AC-4 helper cases). **Owner: GATES.**

**DV-3 result (GATES, 2026-11-29): AC-7's "still off" assertions failed.** `bash scripts/mutate.sh .claude/hooks/lib.sh '/\[ "$nc" = 1 \] || shopt -u nocasematch/d' -- bash scripts/selftest.sh spawns`; nothing else failed.

```
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by /\[ "$nc" = 1 \] || shopt -u nocasematch/d) ===
  1001 -       [ "$nc" = 1 ] || shopt -u nocasematch
=== mutate: running bash scripts/selftest.sh spawns ===
    FAIL AC-7: after that call nocasematch is still off
         expected: off
         actual:   on
    FAIL AC-7: after that call a case test of A against the pattern a does not match
         expected: no match
         actual:   match
    FAIL AC-7: after the outside-the-root return nocasematch is still off
         expected: off
         actual:   on
    FAIL AC-7: after the relative-path return nocasematch is still off
         expected: off
         actual:   on
spawns: 149 passed, 4 failed
FAIL spawns  did 149 units of work, below the floor of 153 in .claude/tests/floors.conf
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_lib.sh.20261129T195524Z.4081912.bak) ===
  1001:       [ "$nc" = 1 ] || shopt -u nocasematch
```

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
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override reported.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override reported.
- GATES, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override reported. `gates.sh` exit 0, 0 ran, 7 unconfigured (BOOTSTRAPPED=no); the self-test is the evidence.
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-29; no override seen.
- SELF-TEST round 1, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; 36 of 37 suites, `sigpipe` failed (R-2).
- ADJUDICATE R-2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-29; a first dispatch was stopped before it reported and was re-run.
- RED return (R-1, R-2), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override. It tried a `sed -i` on the floor files, which the permission check refused; the edits were then made with the Edit tool.
- GATES return (finding 3), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override. Restore warnings with an uninstalled LC_ALL: 28 to 0 (bash's own startup warning remains); spawns 158/0, lib 332/0, gates exit 0 (0 ran).
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-29; no override seen. Verdict: Ship, one Should fix routed RED.
- SELF-TEST round 2, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; 37/37 passed but void (R-3 edits landed during the run, as planned); superseded.
- RED return (R-3), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override.
- DIFF-REVIEW round 3, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-29; no override seen. Verdict: Ship, no findings.
- GATES and SELF-TEST round 3, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; gates exit 0 (0 ran); self-test 37/37 on tree `9d658484`, floors 8366/8336.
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

Two suites, both at the level of the real hook: the bounds are counts of
programs one run of `.claude/hooks/phase-guard.sh` executes (the instrument,
`.claude/tests/_spawns.sh`, unchanged), and the equivalence is the hook's
stdout and decline-log bytes against a golden. `to_rel`'s AC-7 is a unit
check in the suite's own shell, because a shell-option leak is only visible
in the shell that called the function.

| AC | Suite | What | Assertions |
|---|---|---|---|
| AC-1 | `spawns` | `HARNESS-025 AC-1` and `HARNESS-035 AC-6`: the bound on `echo hi > src/main.ts` lowered 27 -> 12 in place, without and with `cwd`. Their existing vacuity controls (denial in the output, `classify` reached, cwd and no-cwd counts equal) unchanged | 0 new (2 edited) |
| AC-2 | `spawns` | `F=src/main.ts; sed -i s/a/b/ "$F"`: denied on `src/main.ts` (needle `path:     src/main.ts\n  category:`), decline log empty, `classify` reached, at most 17; without and with `cwd` | 8 |
| AC-3 | `spawns` | `echo hi > docs/x.md`: prints nothing, decline log empty, `classify` reached, at most 10; without and with `cwd` | 8 |
| AC-4 | `spawns` | Write `file_path` `src/main.ts`: denied on it, log empty, `classify` reached, at most 4. Write `docs/x.md`: prints nothing, log empty, `classify` reached, at most 2. Without and with `cwd` | 16 |
| AC-5 | `guard-equiv` | 31 payloads added (69..99, C-4 as amended), golden captured with `H128_CAPTURE_GOLDEN` and the switch on; the existing loop judges each fast path on and off against it (2 each) and checks its name against its verdict (1 each) | 93 |
| AC-5 control | `guard-equiv` | one denial per C-3 step, by payload (9); 74's log line is exactly `implausible target $OUT_H129` and 83's exactly `no-candidate write command: rm -rf` (2) | 11 |
| AC-5 / C-4 step 9 | `guard-equiv` | a target named only by a non-ASCII letter gets grep's own answer (verdict, log line), fast path on and off | 2 |
| AC-6 | `phase-guard`, `lib`, `spawns` | not written: `phase-guard.test.sh` and `lib.test.sh` untouched; `spawns`' HARNESS-025 AC-2, AC-4, AC-5 and HARNESS-031 AC-6 blocks untouched (`git diff` shows edits only in the AC-1 block, the header comment and the appended HARNESS-129 blocks) | 0 |
| AC-7 | `spawns` | `to_rel` on the root upper-cased prints `src/main.ts`; afterwards nocasematch off and `case A in a)` does not match; outside-the-root and sibling-extends-root print nothing (controls); every return path leaves nocasematch off when off, on when on; LC_ALL unset stays unset, POSIX stays POSIX | 14 |

Floors: `spawns` 107 -> 153 (+46), `guard-equiv` 243 -> 349 (+106), in
`floors.conf` and the `floors.test.sh` table.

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

Written by `test-developer`, RED, 2026-11-29, model Opus 5.5
(`claude-opus-5-5`), as declared in the agent definition; no override was
given in the dispatch.

### Commands

    bash scripts/attest.sh -- bash scripts/selftest.sh spawns
    bash scripts/attest.sh -- bash scripts/selftest.sh guard-equiv

Both must exit 0 with `0 failed` after GREEN, and `floors`, `phase-guard` and
`lib` must still pass. On this host (Windows, Git Bash) `spawns` took
151 s to 742 s depending on load and `guard-equiv` 3442 s: run one at a time - a
second suite in the same worktree is refused by `run-lock` while one runs.
Neither suite has a per-test timeout; nothing here is budgeted.

### Measured baselines (C-2), this tree

Main at `a9d9ea4` plus the PLANNED commit `093edef`, HARNESS-128 merged,
`make_fixture` tree, story active in RED, Windows host, local, instrument
`_spawns.sh` unchanged. Every count is the same with and without `cwd`.

| Call | Context's "after 128" | Measured here | Bound | Measured tally |
|---|---|---|---|---|
| Bash `echo hi > src/main.ts` (denied) | 24 | **24** | 12 | awk 7, cut 1, git check-ignore 1, grep 6, sed 3, sort 2, tr:lower 3, tr (unmask) 1 |
| Bash `echo hi > docs/x.md` (allowed) | 22 | **22** | 10 | awk 6, cut 1, grep 6, sed 3, sort 2, tr:lower 3, tr (unmask) 1 |
| Bash `F=src/main.ts; sed -i s/a/b/ "$F"` (denied) | 24 | **24** | 17 | as the denied redirect |
| Bash `grep -n confirm docs/notes.md` (no candidate) | 5 | **5** | none | awk 2, grep 1, sed 1, sort 1 |
| Write `src/main.ts` (denied) | 9 | **7** | 4 | awk 4, git check-ignore 1, tr:lower 2 |
| Write `docs/x.md` (allowed) | 8 | **6** | 2 | awk 4, tr:lower 2 |

The Write rows are two lower than Context expected (HARNESS-128's plain
reader already took `tool_name`'s awk). The bounds are unchanged by that:
read out, not tuned (C-6). Write measured the same with `file_path` relative
and absolute; the suite asserts the relative spelling AC-4 names. The
counts are from `bash .../h129-red/measure.sh` (scratch, the suite's own
`spawn_trace`/`spawn_tally`) and are confirmed by the RED run below, whose
failure details print the same tallies.

### The failure, and why it is the right one

`spawns` (153 executed = the new floor; 143 passed, 10 failed). Exactly the
ten count assertions fail, each "spawned N" over its bound with the tally
attached; every verdict, decline-log and `classify`-reached control beside
them passes, so the traces judged what they claim to:

```
FAIL AC-1: echo hi > src/main.ts spawns at most 12 external processes
     spawned 24
FAIL HARNESS-035 AC-6: with cwd in the input, echo hi > src/main.ts spawns at most 12
     spawned 24
FAIL AC-2: F=src/main.ts; sed -i s/a/b/ "$F": spawns at most 17 external processes
     spawned 24
FAIL AC-2: F=src/main.ts; sed -i s/a/b/ "$F", cwd in the input: spawns at most 17 external processes
     spawned 24
FAIL AC-3: echo hi > docs/x.md: spawns at most 10 external processes
     spawned 22
FAIL AC-3: echo hi > docs/x.md, cwd in the input: spawns at most 10 external processes
     spawned 22
FAIL AC-4: Write src/main.ts: spawns at most 4 external processes
     spawned 7
FAIL AC-4: Write src/main.ts, cwd in the input: spawns at most 4 external processes
     spawned 7
FAIL AC-4: Write docs/x.md: spawns at most 2 external processes
     spawned 6
     measured, one line per tool (count, key):
     4	awk
     2	tr:lower
     6	TOTAL
FAIL AC-4: Write docs/x.md, cwd in the input: spawns at most 2 external processes
     spawned 6
spawns: 143 passed, 10 failed
```

That output is from the attested run on the final tree (log
`.claude/state/attest-logs/20261129T170142Z.3950263.log`); an earlier run
(`20261129T153847Z.3868570.log`) gave the same ten failures and was void
because floors.conf changed while it ran. selftest.sh adds
`FAIL spawns  did 143 units of work, below the floor of 153` - its floor
counts passes, so spawns sits 10 below its new floor until GREEN, as
floors.conf says.

### Attested runs (final tree, `tree: f721abd9118737236ae6210344a78617ae0234a1`)

    bash scripts/attest.sh -- bash scripts/selftest.sh spawns
      status: ok  exit: 1  duration: 151s
      last:     1 of 1 harness suite(s) FAILED.
      log:      .claude/state/attest-logs/20261129T170142Z.3950263.log
      (spawns: 143 passed, 10 failed - the ten bounds above)

    bash scripts/attest.sh -- bash scripts/selftest.sh guard-equiv
      status: ok  exit: 0  duration: 3442s
      last:     1 harness suite(s) passed.
      log:      .claude/state/attest-logs/20261129T160406Z.3884493.log
      (guard-equiv: 349 passed, 0 failed; floor 349 met)

    bash scripts/attest.sh -- bash scripts/gates.sh --fast
      status: ok  exit: 0  duration: 2s
      last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
      log:      .claude/state/attest-logs/20261129T170430Z.3953933.log

Every gate is unconfigured in this repository, so `--fast` ran nothing and
says so; the shape to read is the suites above. It also lists the 31 new
payloads as UNTRACKED: they belong to the story and are to be staged with
the RED commit.

    bash scripts/selftest.sh floors      (not attested)
      floors: all 1 suite(s) met their declared floor (9 assertions executed, 9 declared).
      1 harness suite(s) passed.

`lib` ran once before the orchestrator withdrew the request (`lib: 332
passed, 0 failed`, not attested). The standalone `phase-guard` run was
stopped by the orchestrator (exit 137) and not repeated: in RED neither the
hook, `lib.sh` nor those suites differ from main (`git diff main` is empty
for `.claude/hooks`, `phase-guard.test.sh`, `lib.test.sh`, `_spawns.sh`,
`fixtures/classify`), so AC-6 is GREEN's to check. guard-equiv's nested
AC-6 run of `phase-guard.test.sh` with the switch on did pass inside the
attested guard-equiv run above.

`guard-equiv` passes on arrival, by construction: the 31 added records were
captured from today's guard (see below).

### Files touched

| File | What | AC |
|---|---|---|
| `.claude/tests/spawns.test.sh` | AC-1's two `27` bounds lowered to `12` in place (no-cwd and HARNESS-035's cwd run), with the describe line and comment; `h129_bound` and four bound pairs; AC-7's block; header note | AC-1..AC-4, AC-7 |
| `.claude/tests/guard-equiv.test.sh` | `root_spellings` and the `@ROOT_*@` expansion in `judge`; the HARNESS-129 AC-5 block (step controls, log controls, the non-ASCII name); header note | AC-5 |
| `.claude/tests/fixtures/guard/69-*.payload` .. `99-*.payload` | 31 payloads, C-4 as amended | AC-5 |
| `.claude/tests/fixtures/guard/verdicts.golden` | records 69..99 appended; 01..68 byte-identical (`head -c <old size>` of the new file `cmp`s equal to the old) | AC-5 |
| `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh` | spawns 107 -> 153, guard-equiv 243 -> 349, with the derivation | - |
| this story | C-4 amended in place (below the C-4 list), `## Test plan`, this handoff | - |

Not touched: `.claude/hooks/*`, `phase-guard.test.sh`, `lib.test.sh`,
`_spawns.sh`, `fixtures/classify/*`, `selftest.test.sh`.

### One line per test

spawns, HARNESS-129 (per run: no cwd, then cwd):

- `AC-1: echo hi > src/main.ts spawns at most 12` / `HARNESS-035 AC-6: ... at most 12` - AC-1's bound, in place.
- `AC-2: F=src/main.ts; sed -i s/a/b/ "$F"[, cwd in the input]: denies src/main.ts` - verdict on the RESOLVED path (AC-2's control).
- `...: leaves the decline log empty` - no decline (all four calls; AC-3's "logs nothing").
- `...: the trace reached classify (instrument control)` - vacuity control.
- `...: spawns at most 17 / 10 / 4 / 2 external processes` - the bounds of AC-2, AC-3, AC-4.
- `AC-3: echo hi > docs/x.md...: is allowed - prints nothing`, `AC-4: Write docs/x.md...: is allowed - prints nothing`.
- `AC-4: Write src/main.ts...: denies src/main.ts`.
- `AC-7 precondition: the root spelled in upper case differs from its own spelling`.
- `AC-7: to_rel on a path under the root spelled in upper case prints the repo-relative path` (`src/main.ts`).
- `AC-7: after that call nocasematch is still off` / `... a case test of A against the pattern a does not match`.
- `AC-7 control: to_rel on a path outside the root prints nothing` / `... on a sibling whose name only extends the root's prints nothing`.
- `AC-7: after the outside-the-root return ... still off`, `AC-7: to_rel on a relative path prints it`, `... after the relative-path return ... still off`.
- `AC-7: with nocasematch on before, it is still on after` a path under the root / outside / relative.
- `C-3 step 7: LC_ALL unset before to_rel is still unset after` / `LC_ALL=POSIX ... is still POSIX after`.

guard-equiv, HARNESS-129:

- `C-5: <payload> is a <verdict> in the golden, as its name says` and `AC-3 (shipped|switched): <payload> - stdout and decline log equal the golden`, for each of 69..99 (the existing loops; AC-5).
- `AC-5 control: step N (...) - <payload> is a denial in the golden`, N = 1..9.
- `AC-5 control: 74-... is declined in the golden as an implausible target`, `83-... is logged ... as a no-candidate write command` (exact lines).
- `C-4 step 9: a target named only by a non-ASCII letter gets grep's answer, fast path on and off` and `... its decline log is grep's answer too`.

### The added payloads and their goldens

Captured twice with
`H128_CAPTURE_GOLDEN=<scratch file> bash .claude/tests/guard-equiv.test.sh`
(the switch on, the parser's own answer); the two captures agree byte for
byte except for the two things fixed between them (91's expansion, 96's
name). The committed golden's sha256 is
`3a87ac1df979bdc7b907406ac9e986173f2979118943c6194659322fda6cab2f`
(it was `da3ecbdf...ea0` with 68 records).

| # | Payload | Step | Golden |
|---|---|---|---|
| 69 | MultiEdit, only `file_path` | 1 | deny `src/main.ts` |
| 70 | Write docs/x.md, content holds `\"notebook_path\": \"<root>/src/main.ts\"` | 1 | **allow, no log** (recorded, per C-4) |
| 71 | `F=src/main.ts; rm "${F}"` | 2, 4 | deny `src/main.ts` |
| 72 | `F=docs/x.md; FILE=src/main.ts; rm "$FILE"` | 2, 4 | deny `src/main.ts` |
| 73 | `FILE=docs/x.md; F=src/main.ts; rm "$F"` | 2, 4 | deny `src/main.ts` |
| 74 | `echo hi > "$OUT_H129"` | 2, 4 | allow, log `implausible target $OUT_H129` |
| 75 | `F=src/main.ts; echo hi > $F` | 2, 4 | deny `src/main.ts` |
| 76 | `bash scripts/mutate.sh src/main.ts 's/a/b/' -- true` | 3 | allow |
| 77 | the same with the file in `"$F"` | 3 | allow |
| 78 | `mutate.sh src/main.ts ... -- cp docs/notes.md src/main.ts` | 3 | allow (exempt) |
| 79 | `mutate.sh docs/notes.md ... -- cp docs/notes.md src/main.ts` | 3 | deny `src/main.ts` (operand: destination) |
| 80 | `echo x > "src/my file.ts"` | 5 | deny `src/my file.ts` |
| 81 | `echo x > "src/a>b.ts"` | 5 | deny `src/a>b.ts` |
| 82 | `echo x > src/plain.ts` | 5, 8 | deny `src/plain.ts` |
| 83 | `rm -rf` | 6 | allow, log `no-candidate write command: rm -rf` |
| 84 | `echo x > /dev/null` | 6 | allow |
| 85 | `echo x >/dev/stderr` | 6 | allow |
| 86 | `echo a > /dev/null; echo b > src/main.ts` | 6 | deny `src/main.ts` |
| 87 | `echo x > <root>/src/main.ts` | 7 | deny `src/main.ts` |
| 88 | the same, root upper-cased | 7 | deny `src/main.ts` |
| 89, 90 | Write, root upper-cased / lower-cased | 7 | deny `src/main.ts` |
| 91 | Write, root with backslashes | 7 | deny `src/main.ts` |
| 92, 93 | Write, root as `/c/...` / `C:/...` | 7 | deny `src/main.ts` |
| 94 | Write `<root>-sib/src/main.ts` | 7 | allow, no log |
| 95 | `echo x > =` | 9 | allow, log `implausible target =` |
| 96 | `touch --` | 6, 9 | allow, log `no-candidate write command: touch --` |
| 97 | `echo x > '[^'` | 9 | allow, log `implausible target [^` |
| 98 | `echo x > _` | 9 | allow, log `implausible target _` |
| 99 | `echo x > 9` | 9 | deny `9` |

### The expected value of every control

None of these is behind a missing import: this is bash, both suites load and
every assertion executed in RED. So the measured column is the RED run's.
GREEN confirms the same values hold against its guard.

| Control | Threshold / expected | Measured in RED (this host) |
|---|---|---|
| AC-1 denial in output, `classify` reached (existing) | deny; >= 1 | deny; 1 |
| AC-2 verdict on resolved path, both shapes | `path:     src/main.ts\n  category:` present | present |
| AC-3 / AC-4-docs prints nothing; all four calls log nothing | `""`; 0 bytes | `""`; 0 |
| `classify` reached, all eight runs | >= 1 | 1 each |
| AC-7 precondition | upper-cased root differs | differs |
| AC-7 outside / sibling controls | `""` | `""` |
| AC-5 step controls 1..9 | `deny` in the golden | deny, all nine |
| AC-5 log controls | exact lines for 74 and 83 | as in the table |
| C-4 step 9 non-ASCII name | grep's answer: on this host grep says NOT alnum, so `allow allow` and log `declined T-1 in RED: implausible target ` + the two bytes, both modes | allow, allow; that log line, bytes `303 251` before the newline (read from the suite's work files) |
| DV-1 (GATES) | `$` test removed: AC-1 count above 12 (story expects 17), verdicts still pass | not run - see below |

### Passing on arrival, and what earns them

- **guard-equiv, all 106 new assertions.** The golden was captured from this
  guard, so equality is by construction. Earned at GATES by **DV-2**.
- **spawns AC-7, all 14.** Today's `to_rel` folds case with `tr` in a
  subshell and touches no option or locale. Earned at GATES by **DV-3**
  (restore line removed, "still off" must fail). The test calls `to_rel ...
  > file`, never `$( )`, precisely so that a leak is visible.
- **spawns' new verdict/log/classify controls (24 of the 32).** They pin
  what must not move, and are exercised against GREEN's guard; DV-1 is the
  bound's earning.

**Declined, in those words: I cannot run DV-1, DV-2 or DV-3.** Each breaks
an implementation that does not exist in RED (the `$` test, the unmask
condition, the `nocasematch` restore are all GREEN's). They are owned by
GATES and left there.

### Export shape the tests pin

No new export. The tests call, unchanged in signature (C-5):
`to_rel <path>` - prints the repo-relative path or nothing, in the caller's
shell, leaving `nocasematch` and `LC_ALL` (set or unset) as they were;
`classify` and `path_is_implausible` only through the hook. The hook is
judged as a program: stdout bytes, decline-log bytes, the processes it
executes. Not constrained: how any of C-3's steps is written, their order,
local names, whether `to_rel` uses `local LC_ALL` or saves and restores.

C-5 re-grepped (`git grep` over the tree, 2026-11-29): callers are as C-5
lists - `to_rel`/`path_is_implausible` in `phase-guard.sh` (`judge_path`),
`lib.sh`, `lib.test.sh`, `spawns.test.sh`; `classify` also in
`scripts/classify.sh`, `scripts/check-boundaries.sh`, `scripts/plan.sh`. New
caller from this story: `spawns.test.sh`'s AC-7 block (`to_rel` in-process).

### Discovered - for GREEN

- **bash 5.2 strips backslashes from an unquoted `${x//pat/$rep}`
  replacement.** It bit this suite's own `@ROOT_BS@` expansion (fixed by
  quoting). If GREEN writes a new pattern substitution whose replacement can
  hold a backslash, quote it: `"${x//pat/"$rep"}"`.
- **The step 7 spellings exist only where the root has a drive.** Under Git
  Bash the fixture root is `/c/Users/...` (TMPDIR is on a drive), so 92/93
  exercise both drive forms; on a Linux runner they expand to the root's own
  spelling. On a case-insensitive filesystem 88..90 also reach `check_path`'s
  worktree walk with an existing path; their goldens show no `worktree:`
  line, so `is_root` already treats the case-folded root as the root.
- `nocasematch` plus `LC_ALL=C` must not be left on by any return path -
  `classify`'s globs run in the same shell right after `to_rel`.

### Return to RED, R-1 and R-2 (2026-11-29)

Test Developer dispatch, planned `opus`, resolved `claude-opus-5-5`, no override.
Writes only test and harness paths plus this story; `lib.sh` changed only
inside `mutate.sh` runs, each restore verified (`mutate.sh --check` clean).

- **Files:** `.claude/tests/spawns.test.sh` (5 assertions after AC-7's
  `LC_ALL` pair), `.claude/tests/guard-equiv.test.sh` (line 319 only, the
  here-string), `.claude/tests/floors.conf` (spawns 153 -> 158, note at foot),
  `.claude/tests/floors.test.sh` (copied table, spawns 158).
- **New assertions** (all pass on arrival; each earned by a mutation pasted in
  `## Regressions`):
  - `C-3 step 9: LC_ALL unset before path_is_implausible is still unset after` - finding 1
  - `C-3 step 9: LC_ALL=POSIX before path_is_implausible is still POSIX after` - finding 1
  - `C-3 step 7 control: under <locale> bash's nocasematch folds E-acute and e-acute` - finding 2's control
  - `C-3 step 7: under <locale> to_rel does not treat the e-acute spelling as under an E-acute root` - finding 2 (pinned by `LC_ALL=C; ` at lib.sh:999)
  - `C-3 step 7: under <locale> to_rel still folds A-Z beside the E-acute and prints the path` - finding 2, positive side
  The locale is the first of `C.UTF-8 C.utf8 en_US.UTF-8` whose fold control
  holds; on this host `C.UTF-8`. With none, a `SKIP` line is printed and three
  `skipped` assertions are recorded, so the count is 158 on every host.
- **Control expected value:** under `C.UTF-8`, `[[ é == É ]]` with
  `nocasematch` matches (measured: folds, on bash 5.3.15 cygwin, for
  `C.UTF-8`, `C.utf8`, `en_US.UTF-8`). Without `LC_ALL=C` in `to_rel`, the
  `é` spelling prints `q` (measured by the mutation), against `""` shipped.
- **Final runs on tree `c8f10ea0e22939c7a3f5fc3a8ca2cc32e851afdd`, local:**

```
bash scripts/attest.sh -- bash scripts/selftest.sh spawns
status: ok  exit: 0  last: 1 harness suite(s) passed.   (spawns: 158 passed, 0 failed)
log: .claude/state/attest-logs/20261129T222018Z.11507.log
bash scripts/attest.sh -- bash scripts/selftest.sh guard-equiv
status: ok  exit: 0  last: 1 harness suite(s) passed.   (guard-equiv: 349 passed, 0 failed, 495s)
log: .claude/state/attest-logs/20261129T222109Z.13730.log
bash scripts/attest.sh -- bash scripts/gates.sh --fast
status: ok  exit: 0  last: All required gates passed (0 ran, 5 unconfigured, 0 known).
log: .claude/state/attest-logs/20261129T222932Z.39670.log
```

  Also run, not attested: `check-sigpipe.sh` 0 findings (exit 0);
  `selftest.sh sigpipe` 91 passed, 0 failed; `selftest.sh floors` 9 passed,
  0 failed.
- **For GREEN:** nothing to build; re-entry is a no-op. Finding 3 (the
  setlocale warning on restore) remains a GATES fix in `lib.sh`.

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

### R-1 (2026-11-29): two restores in the new helpers have no test

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-11-29, diff review round 1, findings 1 and 2
- **What was wrong:** the suites pass with the `LC_ALL` restore in `path_is_implausible` deleted (finding 1), and with `LC_ALL=C` dropped from `to_rel`'s prefix test (finding 2). Neither is a wrong test: both are tests that were not written. No existing assertion changes.
- **What RED adds** (`.claude/tests/spawns.test.sh`, `floors.conf`, `floors.test.sh`): `path_is_implausible` called in-process with `LC_ALL` unset and with `LC_ALL=POSIX`, each unchanged afterwards; `to_rel` under a UTF-8 locale with a root holding `É`, the `é` spelling printing nothing and the `É` spelling the relative path, with a control that bash folds the pair in that locale.
- **Earned by:** one `mutate.sh` run per finding against the real line, each against `spawns` alone; only the new assertions go red, and each restore is verified. 5 assertions added, `spawns` floor 153 -> 158 (`floors.conf`, `floors.test.sh`). On this host the UTF-8 case ran under `C.UTF-8` (the control held; no SKIP line). Finding 1, the restore in `path_is_implausible` deleted (line 1087; `to_rel`'s restore at 1002 untouched):

```
$ bash scripts/mutate.sh .claude/hooks/lib.sh '1087d' -- bash scripts/selftest.sh spawns
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by 1087d) ===
  1087 -   if [ -n "$lc" ]; then LC_ALL=${lc#x}; else unset LC_ALL; fi
=== mutate: running bash scripts/selftest.sh spawns ===
=== spawns ===
    FAIL C-3 step 9: LC_ALL unset before path_is_implausible is still unset after
         expected: <unset>
         actual:   C
    FAIL C-3 step 9: LC_ALL=POSIX before path_is_implausible is still POSIX after
         expected: POSIX
         actual:   C
spawns: 156 passed, 2 failed
FAIL spawns  did 156 units of work, below the floor of 158 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_lib.sh.20261129T220759Z.1152.bak) ===
  1087:   if [ -n "$lc" ]; then LC_ALL=${lc#x}; else unset LC_ALL; fi
```

  Finding 2, `LC_ALL=C; ` removed from `to_rel`'s prefix test (line 999):

```
$ bash scripts/mutate.sh .claude/hooks/lib.sh '999s/LC_ALL=C; //' -- bash scripts/selftest.sh spawns
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by 999s/LC_ALL=C; //) ===
  999 -       LC_ALL=C; shopt -s nocasematch
  999 +       shopt -s nocasematch
=== mutate: running bash scripts/selftest.sh spawns ===
=== spawns ===
    FAIL C-3 step 7: under C.UTF-8 to_rel does not treat the e-acute spelling as under an E-acute root
         expected: 
         actual:   q
spawns: 157 passed, 1 failed
FAIL spawns  did 157 units of work, below the floor of 158 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_lib.sh.20261129T220846Z.5682.bak) ===
  999:       LC_ALL=C; shopt -s nocasematch
```
- The user chose "All 3" (2026-11-29); finding 3 is a GATES fix in `lib.sh` and is not part of this return.

### R-2 (2026-11-29): a RED line the sigpipe guard refuses

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-11-29, reproduced check-sigpipe.sh's single finding at .claude/tests/guard-equiv.test.sh:319 and the sigpipe suite's two C-3 failures (89 passed, 2 failed) in the worktree; under pipefail the line gave no 141 in 3000 runs with the non-ASCII token and none in 3000 with a matching one, against 200 of 200 for a large-writer control, so the test's outcome was never wrong and the finding is the guard's rule, which stands because C-3 requires a clean tree; on a scratch copy the here-string form `grep -q '[[:alnum:]]' <<< "$_na"` scores 0 findings and gives grep's same answer as the pipe for 5 tokens under 5 locales
- **What was wrong:** RED's line 319, `if printf '%s' "$_na" | grep -q '[[:alnum:]]'; then`, is a pipeline into an early-exit reader under the inherited `set -uo pipefail` (`_lib.sh:14`). Found by the changed-suite self-test on tree `1eb9b61a`: 36 of 37 suites passed, `sigpipe` 89 passed, 2 failed (log `.claude/state/attest-logs/20261129T212321Z.1274.log`).
- **The change:** `if grep -q '[[:alnum:]]' <<< "$_na"; then`. Nothing else in the block.
- **Earned by:** one `mutate.sh` run against `guard-equiv`, `.claude/hooks/lib.sh`'s `printf '%s' "$t" | grep -q '[[:alnum:]]' || return 0` changed to `|| return 1`; on a host whose inherited locale says `é` is not alnum (this one), both "C-4 step 9" assertions must fail. They did, as predicted (line 1092, the only line changed):

```
$ bash scripts/mutate.sh .claude/hooks/lib.sh '1092s/|| return 0/|| return 1/' -- bash scripts/selftest.sh guard-equiv
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by 1092s/|| return 0/|| return 1/) ===
  1092 -   printf '%s' "$t" | grep -q '[[:alnum:]]' || return 0
  1092 +   printf '%s' "$t" | grep -q '[[:alnum:]]' || return 1
=== mutate: running bash scripts/selftest.sh guard-equiv ===
=== guard-equiv ===
    FAIL C-4 step 9: a target named only by a non-ASCII letter gets grep's answer, fast path on and off (grep says allow)
         expected: allow allow
         actual:   deny deny
    FAIL C-4 step 9: and its decline log is grep's answer too, fast path on and off
         expected: declined T-1 in RED: implausible target é|declined T-1 in RED: implausible target é
         actual:   |
guard-equiv: 347 passed, 2 failed
FAIL guard-equiv  did 347 units of work, below the floor of 349 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_lib.sh.20261129T220936Z.1273.bak) ===
  1092:   printf '%s' "$t" | grep -q '[[:alnum:]]' || return 0
```

- **GREEN on re-entry is a no-op** for R-1 and R-2: no source change is needed, and the final RED runs below pass against the untouched `lib.sh` (`spawns` 158, `guard-equiv` 349; records in `## Handoff: RED -> GREEN`).
- **Outside R-2, for the user:** `lib.sh`'s own `printf | grep -q` line has the same shape and is not reported, because the guard follows pipefail from a file to what it sources and not back from `phase-guard.sh` into `lib.sh`. Same single short write, no live defect seen; a possible later story.

### R-3 (2026-11-29): the non-ASCII hand-off to grep is pinned only on a UTF-8 host

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2026-11-29, diff review round 2, finding 1
- **What was wrong:** `path_is_implausible`'s ASCII test (`lib.sh`, the `*[$'\200'-$'\377']*` line) can be replaced by `ascii=1` with every suite green on this host: the "C-4 step 9" test asks grep in the inherited locale only, and here that locale says `é` is not alnum, as the mutant does.
- **What RED adds** (`.claude/tests/guard-equiv.test.sh`, `floors.conf`, `floors.test.sh`): the same payload judged a second time with `LC_ALL=C.UTF-8` passed to `judge`, the oracle asked as `LC_ALL=C.UTF-8 grep -q '[[:alnum:]]' <<< "$_na"`; two unconditional assertions; `guard-equiv` floor 349 to 351.
- **Earned by:** one `mutate.sh` run against `guard-equiv`, the ASCII test line replaced by `ascii=1`. RED, 2026-11-29: exactly the two new C.UTF-8 assertions went red (grep under C.UTF-8 says alnum, so deny; the mutant never asks grep and allows), and nothing else in the suite failed. Local paths stripped:

```
$ bash scripts/mutate.sh .claude/hooks/lib.sh '1085s/.*/  ascii=1/' -- bash scripts/selftest.sh guard-equiv
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by 1085s/.*/  ascii=1/) ===
  1085 -   case "$t" in *[$'\200'-$'\377']*) ;; *) ascii=1 ;; esac
  1085 +   ascii=1
    FAIL C-4 step 9: under LC_ALL=C.UTF-8 a target named only by a non-ASCII letter gets grep's C.UTF-8 answer, fast path on and off (grep says deny)
         expected: deny deny
         actual:   allow allow
    FAIL C-4 step 9: under LC_ALL=C.UTF-8 its decline log is grep's C.UTF-8 answer too, fast path on and off
         expected: |
         actual:   declined T-1 in RED: implausible target é|declined T-1 in RED: implausible target é
guard-equiv: 349 passed, 2 failed
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_lib.sh.20261129T231332Z.318422.bak) ===
  1085:   case "$t" in *[$'\200'-$'\377']*) ;; *) ascii=1 ;; esac
```

- **Same count on every host:** both assertions are unconditional. Where C.UTF-8 is not installed, `setlocale` fails in the oracle's grep and in the hook's grep alike, both fall back to C, and both say not alnum (allow, declined as implausible), so the pair still runs and agrees. Checked here with a locale that does not exist: `LC_ALL=xx_YY.UTF-8 grep -q '[[:alnum:]]'` on `é` says not alnum.
- **GREEN on re-entry is a no-op:** R-3 changes test files and floors only; `lib.sh` is already correct and passes the new pair unmutated.
- The user chose "Fix it first" (2026-11-29). The round 2 self-test was running when this return began, on tree `1e10cbce`; it is superseded.

## Diff review

Round 1, 2026-11-29. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), no override seen. It ran
alongside the self-test and changed no file. Report, verbatim from "What this
change does", scratch paths shortened to `h129-review/`:

What this change does: The phase guard (the hook that refuses a write the current phase forbids) now skips helper programs whose answer is already known, and three helpers in `lib.sh` (`to_rel`, `classify`, `path_is_implausible`) answer in bash instead of starting `tr`, `awk` or `grep`. A denied redirect drops from 27 programs to 12, and a Write from 10 to 4. No verdict or log line is meant to change.

What I checked: I ran the old and new `lib.sh` and `phase-guard.sh` side by side from the scratchpad, on inputs of my own.
- **Helpers:** 414 answers per locale, under `LC_ALL` unset, empty, `C`, `C.UTF-8`, `en_US.UTF-8` and an uninstalled name. This covered every single byte 1..255 through `path_is_implausible`, 24 `to_rel` paths plus 6 unusual roots, and 21 `classify` inputs (empty output, several lines, a leading empty line). Every answer was identical, and `nocasematch` and `LC_ALL` (the empty-string case included) were as found after every call.
- **Whole hook:** 73 Bash commands, each with the fast path on and off, and 23 Write/Edit/NotebookEdit payloads, in a scratch fixture in RED. Stdout, decline log and stderr were byte-identical in all 169 runs. The commands covered variables, `mutate.sh` spellings, quoted and masked targets, CR targets, `cd`, heredocs and absolute paths in other letter case.
- **The CR conditions GREEN added** send a CR-holding target down the old code unchanged, so they keep old answers by construction. On this host (bash 5.3.15) `$( )` keeps a mid-line CR, so they never matter here.
- **Callers outside the hook:** only `classify` is called from `scripts/classify.sh`, `check-boundaries.sh` and `plan.sh`, and it touches no shell option or locale. None of those scripts uses `set -e`, so the here-string's exit status changes nothing.

**Should fix:**

1. **Nothing fails if `path_is_implausible` leaves the locale switched to C** (`.claude/hooks/lib.sh:1083-1087`)
   - **What this is:** The function sets `LC_ALL=C` for two bash pattern tests, then puts the caller's `LC_ALL` back on line 1087. Unlike `to_rel`, the hook calls it directly in its main shell, so a leak stays for the rest of the run.
   - **Problem:** With line 1087 deleted and `LC_ALL=C.UTF-8` (or `en_US.UTF-8`) exported, `echo x > é` in RED goes from denied to allowed with an `implausible target é` log line. With `LC_ALL` unset, or only `LANG=C.UTF-8`, the mutant matches the real code on everything I ran, and no suite sets `LC_ALL`. The two `LC_ALL` assertions in `spawns.test.sh` call `to_rel` only.
   - **Fix:** In `.claude/tests/spawns.test.sh`, beside the two `to_rel` locale assertions, call `path_is_implausible` in-process with `LC_ALL` unset and with `LC_ALL=POSIX`, and assert each is unchanged afterwards. Earn it with one `mutate.sh` run deleting line 1087, raise the `spawns` floor in `.claude/tests/floors.conf` and the copied table in `.claude/tests/floors.test.sh`.
   - **If we skip it:** A later edit can drop the restore and every suite stays green, while the lock opens for names made only of non-ASCII letters in sessions that export a UTF-8 `LC_ALL`.
   - **Route:** RED

2. **Nothing fails if `to_rel` starts folding non-ASCII letters** (`.claude/hooks/lib.sh:999`)
   - **What this is:** `to_rel` decides whether a path lies under the repository root, ignoring letter case. Contract C-3 step 7 says it folds A-Z and nothing else, as the old `tr 'A-Z' 'a-z'` did, and `LC_ALL=C` on this line is what makes that true.
   - **Problem:** With `LC_ALL=C; ` removed, root `D:/Tmp/É` and path `D:/tmp/é/q` give `q` under `LC_ALL=C.UTF-8`, `en_US.UTF-8` and plain `LANG=C.UTF-8`. The old code and the shipped code both give nothing. Every fixture root in the suites is ASCII, so no assertion sees it.
   - **Fix:** In `.claude/tests/spawns.test.sh`, one in-process case: under a UTF-8 locale, with `HARNESS_ROOT` holding `É`, `to_rel` on the `é` spelling prints nothing and on the `É` spelling prints the relative path. Add a control showing bash does fold the pair in that locale, so the case is not vacuous on a host without it. Earn it by a mutation removing `LC_ALL=C; `, and move the same two floor entries as finding 1.
   - **If we skip it:** The "A-Z only" half of step 7 rests on a comment. A later edit could change which paths count as inside the root on UTF-8 hosts, CI included, with nothing red.
   - **Route:** RED

**Nice to have:**

3. **An uninstalled `LC_ALL` now prints a warning per judged path** (`.claude/hooks/lib.sh:1002`, `:1087`)
   - **What this is:** The two lines that put the caller's `LC_ALL` back.
   - **Problem:** With `LC_ALL=xx_YY.bogus`, bash prints `warning: setlocale: LC_ALL: cannot change locale` on each restore. My helper probe produced 124 such lines against 1 for the old code (92 from line 1002, 32 from line 1087). The answers stayed identical.
   - **Fix:** In `.claude/hooks/lib.sh`, send the two restore assignments' stderr to `/dev/null`, as `{ LC_ALL=${lc#x}; } 2>/dev/null`.
   - **If we skip it:** A container that names a locale it has not generated gets stderr noise from the hook. No verdict changes, and the hook's stdout is untouched.
   - **Route:** GATES

Not checked: bash 3.2 (stock macOS) and a Linux runner. The `[$'\200'-$'\377']` range, `nocasematch` inside `[[ ]]`, and the here-string in `classify` (a temp file before bash 5.1) were exercised only on this host's bash 5.3.15 (`x86_64-pc-cygwin`). I ran no suite and no gate, as instructed.

Load assumed: one hook process per tool call, on one machine.

Scratch evidence is in `h129-review/` (`drv.sh`, `d3.sh`, `run.sh`, `mut.sh`, `cmds.out`). Nothing in the worktree was changed.

Finding 2 is not in the verdict, but it touches the same test file and the same two floor entries as finding 1, so it fits in the same return to RED.

Verdict: fix 1 first.

**Orchestrator, on the routes.** `classify.sh` calls every path the fixes
name `harness` (`spawns.test.sh`, `floors.conf`, `floors.test.sh`,
`lib.sh`), which the lock permits in both phases, so each label stands as
written. The verdict is not Ship, so the story does not go on; the findings
are put to the user.


Round 2, 2026-11-29. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), no override seen. It ran
alongside the round 2 self-test and changed no file. Report, verbatim from
"What this change does", scratch paths shortened to `h129-review2/`:

What this change does: The phase guard (the hook that refuses a write the current phase forbids) skips helper programs whose answer is already known, and `to_rel`, `classify` and `path_is_implausible` in `lib.sh` answer in bash instead of starting `tr`, `awk` or `grep`. A denied redirect drops from 27 programs to 12 and a Write from 10 to 4, with no verdict or log line meant to change. Since round 1 it also has five tests for the locale handling, a here-string in place of one pipe in a test, and silent `LC_ALL` restores.

What I checked: the whole diff against `a9d9ea4` again, and old against new `lib.sh` and `phase-guard.sh` side by side from the scratchpad.
- **Finding 3's fix is right and hides nothing else.** With `LC_ALL=xx_YY.bogus`, old and new both print one startup warning and nothing more, at helper level (46 answers) and through the whole hook (5 payloads). A later unrelated error still reaches stderr. The redirect wraps only the assignment, and starts no program.
- **Answers are still identical.** Helpers: 324 answers each under `LC_ALL` unset and empty (every byte 1..255 through `path_is_implausible`, 56 `to_rel` cases), and 46 each under `C.UTF-8`, `en_US.UTF-8` and the bogus locale. `nocasematch` and `LC_ALL` were as found after every call. Whole hook: 5 payloads under the inherited locale, `C.UTF-8` and the bogus one gave the same stdout, decline log and stderr.
- **The R-1 tests can fail.** The pasted mutations show each going red alone. The two `path_is_implausible` assertions between them catch a restore that always unsets and one that always assigns. The `to_rel` case has a fold control and a positive case (`É` spelling prints `q`), so "prints nothing" is not satisfied by a broken `to_rel`.
- **The skip path counts the same.** Three assertions run, or three are recorded as skipped; the floor of 158 holds either way. On Linux the `D:/…` paths stay absolute (`?:/*`), so the "prints nothing" case does not turn into a relative-path echo there.
- **R-2's here-string gives grep's same answer as the pipe** for `é` under the inherited locale, `C`, `C.UTF-8` and `en_US.UTF-8` on this host.
- **The skips in `phase-guard.sh`** (steps 1 to 5) I re-read against `json_get_string`, `resolve_vars`, `mutate_targets` and `unmask_shell_quotes`: each skipped call could only have returned its input or nothing.

**Should fix:**

1. **On this host nothing fails if a non-ASCII name stops going to `grep`** (`.claude/hooks/lib.sh:1085`, `.claude/tests/guard-equiv.test.sh:317-329`)
   - **What this is:** Line 1085 decides whether a token is plain ASCII. ASCII tokens are answered in bash; any other is handed to `grep`, as Contract C-3 step 9 requires. The "C-4 step 9" test in `guard-equiv.test.sh` is the only test of that second half.
   - **Problem:** I replaced line 1085 with `ascii=1` in a scratch copy. Under `LC_ALL=C.UTF-8`, `path_is_implausible é` went from 1 (plausible, so `echo x > é` is denied in RED) to 0 (allowed, logged as implausible). Under this host's inherited locale (no `LANG`, no `LC_ALL`) the mutant and the real code both answer 0. The test asks `grep` in the inherited locale only, so here it expects `allow` and the mutant passes. It goes red only on a host whose inherited locale counts `é` as a letter.
   - **Fix:** In `.claude/tests/guard-equiv.test.sh`, judge the same payload a second time with `LC_ALL=C.UTF-8` passed to `judge` (it already takes `NAME=value`), and ask the oracle with `LC_ALL=C.UTF-8 grep -q '[[:alnum:]]' <<< "$_na"`. Two more unconditional assertions; where the locale is missing, `grep` and the hook still agree, so the count is the same on every host. Earn it with one `mutate.sh` run, `1085s/.*/  ascii=1/`, against `guard-equiv`. Raise the `guard-equiv` floor 349 to 351 in `.claude/tests/floors.conf` and the copied table in `.claude/tests/floors.test.sh`.
   - **If we skip it:** The local gate run cannot see a broken ASCII test; only CI can, and only if its runner inherits a UTF-8 locale. If it does not, the lock can open for names made only of non-ASCII letters with every suite green.
   - **Route:** RED

Not checked:
- Whether ubuntu-latest inherits a UTF-8 locale. No workflow file sets `LANG` or `LC_ALL`. This decides whether CI covers finding 1 today.
- Whether bash on ubuntu-latest folds `é`/`É` under `C.UTF-8`. If it does not and `en_US.UTF-8` is absent, the three R-1 `to_rel` assertions are skipped on CI (a `SKIP` line in the log, same count), and that case is then pinned only on this Windows host.
- bash 3.2 and any Linux bash: everything ran on bash 5.3.15 (`x86_64-pc-cygwin`).
- The full byte sweep under `C`, `C.UTF-8`, `en_US.UTF-8` and the bogus locale was still running when I reported (it is slow beside the self-test). The 46-answer subset under the last three is complete and identical. The sweep writes only into the scratch directory.

Load assumed: one hook process per tool call, on one machine.

Finding 1 is not in the verdict: a test exists and should go red on CI, so it is the orchestrator's to take or decline with a reason. It is the same kind of gap round 1 sent back (a branch only a UTF-8 host can see), and costs one more return to RED.

Scratch evidence: `h129-review2/`.

Verdict: Ship.


Round 3, 2026-11-29. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), no override seen, scoped to
what changed since round 2 (R-3, commit `da325dd`). It ran alongside the
round 3 gates and self-test and changed no file. Report, verbatim from "What
this change does", scratch paths shortened:

What this change does: The phase guard (the hook that refuses a write the current phase forbids) skips helper programs whose answer is already known, and `to_rel`, `classify` and `path_is_implausible` in `lib.sh` answer in bash instead of starting `tr`, `awk` or `grep`. Since round 2, commit `da325dd` adds two assertions to `.claude/tests/guard-equiv.test.sh`: the non-ASCII name `é` is judged a second time with `LC_ALL=C.UTF-8` given to the hook and to the `grep` it is compared against. The `guard-equiv` floor goes from 349 to 351 in `floors.conf` and `floors.test.sh`.

What I checked: `git diff 68fcdab HEAD -- .claude`, `### R-3`, round 2's report, `judge` and `decision_of` in the test, and `path_is_implausible` in `lib.sh`. I also ran my own probe of the real and mutated `lib.sh` from the scratchpad. No findings.

- **Round 2's finding is fixed, and the new assertions can fail.** I rebuilt the mutant (`1085s/.*/  ascii=1/`) in a scratch copy and called `path_is_implausible é` under five locales:

  | Locale | Real code | Mutant | Oracle `grep` |
  |---|---|---|---|
  | inherited (no `LANG`, no `LC_ALL`) | implausible | implausible | not alnum |
  | `C` | implausible | implausible | not alnum |
  | `C.UTF-8` | plausible | implausible | alnum |
  | `en_US.UTF-8` | plausible | implausible | alnum |
  | `xx_YY.UTF-8` (not installed) | implausible | implausible | not alnum |

  Under `C.UTF-8` the real code agrees with `grep` and the mutant does not, which matches the pasted `mutate.sh` run in R-3: exactly the two new assertions go red, 349 others pass.
- **The count is the same on every host.** Both assertions sit outside any `if`; only the expected value is chosen by one. With a locale that is not installed, the real code and the oracle agree (last row), so the pair runs and passes there.
- **`LC_ALL` reaches the hook.** `judge` passes its extra arguments to `env` ahead of `bash …/phase-guard.sh`. Nothing in `phase-guard.sh` sets a locale, and `lib.sh` only sets `LC_ALL=C` inside two helpers and puts it back. The mutation run confirms it: the verdict is `deny` under `C.UTF-8`, where the inherited locale gives `allow`.
- **The oracle reads the same thing the hook does.** The oracle's here-string adds a newline that the hook's `printf '%s' | grep` does not, which cannot change a "contains an alnum" answer. The second `if` reassigns `_want` and `_wlog` only after the first pair has been asserted, so the first pair is untouched.
- **Floors agree.** `floors.conf` and the copied table in `floors.test.sh` both say 351; two attested logs show `guard-equiv: 351 passed, 0 failed`.
- **Nothing else in the diff needs revisiting.** The change touches no source. `check-sigpipe.sh` exits 0 on the tree, and the new oracle line uses a here-string, not a pipe. Nothing pins `guard-equiv.test.sh` line numbers.

One limit, not a finding: on a host without `C.UTF-8` the new pair runs but cannot tell the mutant from the real code (last row), the same as the first pair there. That is the price of an unconditional count, and it matches what round 2 asked for. This host has the locale.

Not checked:
- Whether ubuntu-latest has `C.UTF-8` and how its bash, awk and grep treat `é` under it. Everything ran on this Windows host (Git Bash); the first CI run of the PR is the evidence.
- `scripts/check-grep-count.sh`: it did not finish within two minutes beside the running gates and self-test. The added lines hold no `grep -c`.
- I ran no suite and no gate, as instructed; the 351 count is read from the attested logs and R-3's pasted run.

Load assumed: one hook process per tool call, on one machine.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-11-29T23:31:17Z
    commit: f9b9293
    tree:   c6670cd9be5f9bc44d914a8597873d62173db846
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


- **RED verified by the orchestrator (2026-11-29).** `attest.sh check` answered ok on tree `f721abd9` for all three: `selftest.sh spawns` exit 1 with exactly the ten count bounds failing (AC-1..AC-4, with and without cwd) and the floor line; `selftest.sh guard-equiv` exit 0, 349/0; `gates.sh --fast` exit 0 (nothing configured). None was re-run. Frozen paths (`.claude/hooks`, `phase-guard.test.sh`, `lib.test.sh`, `_spawns.sh`, `fixtures/classify`) are identical to main; golden records 01..68 unchanged. The standalone `phase-guard` suite run was stopped by the orchestrator after 54 minutes: nothing it reads changed in RED, so it could only pass; AC-6 is checked from GREEN on.
- **C-4 amendments accepted (orchestrator, 2026-11-29):** the step-9 non-ASCII name is checked against grep's own answer in the same environment rather than as a byte golden (grep's answer is locale-dependent); the step-7 drive forms expand to the root's own spelling on a host without drives; payload 70's golden is allow; `--` reaches the no-candidate path, not `path_is_implausible` (payload 96).

- **GREEN verified by the orchestrator (2026-11-29).** `attest.sh check` answered ok, exit 0, on tree `ef2dd895` for `selftest.sh spawns` (153/0), `lib` (332/0), `phase-guard` (388/0), `guard-equiv` (349/0) and `gates.sh --fast`; none re-run. Only `.claude/hooks/phase-guard.sh` and `.claude/hooks/lib.sh` changed. Counts after: denied redirect 12, allowed redirect 10, variable sed 17, Write denied 4, Write allowed 2 (each exactly its bound), the same with and without cwd. `guard-equiv` took 417 s against 3442 s in RED, on the same host. Steps 4 and 5 also take the old path for a target holding a CR (an MSYS `$( )` deletes CRs, so the old value is kept exactly); `to_rel` does the same for a CR in the path or root.
- **C-3 step 6 not built, pending the user's decision (2026-11-29).** With it, HARNESS-128's frozen controls `AC-1 control: with HARNESS_GUARD_NO_FASTPATH=1, git status spawns at least 4` (and its cwd and AC-5 twins) fail: `spawned 3, wanted at least 4 - the trace did not reach the parser` (log `.claude/state/attest-logs/20261129T184936Z.4024896.log`). No acceptance criterion needs step 6: every call AC-1..AC-4 bounds has a candidate, so the filter runs in all of them.
- **Step 6 decision (user, 2026-11-29):** "Leave it out, GATES". C-3 step 6 is marked not built in place; no test changes, no return to RED.
- **GREEN on re-entry after R-1/R-2 (2026-11-29): a no-op**, verified by the orchestrator: `git diff --quiet HEAD -- .claude/hooks` exits 0, and `attest.sh check` answers ok, exit 0, for `selftest.sh spawns` (158/0) and `guard-equiv` (349/0) on tree `c8f10ea0`.
- **GREEN on re-entry after R-3 (2026-11-29): a no-op**, verified by the orchestrator: `git diff --quiet HEAD -- .claude/hooks` exits 0; `attest.sh check` answers ok, exit 0, for `selftest.sh guard-equiv` (351/0) on tree `9d658484`.
- **Merged 2026-11-30** as PR #219 (merge commit ab868b3). CI on the PR: boundaries passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46327916681), gates passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46327916752); spawns 158/0 and guard-equiv 351/0 on ubuntu-latest, with no SKIP line, so the three `to_rel` UTF-8 assertions ran there.
