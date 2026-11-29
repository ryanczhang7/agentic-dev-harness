---
id: HARNESS-128
title: Phase guard exits before parsing a command that cannot write
slug: phase-guard-exits-before-parsing-a-comma
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-128-phase-guard-exits-before-parsing-a-comma
depends_on: []      # story ids; phase.sh refuses to start this story until they are DONE
touches: [.claude/hooks/phase-guard.sh, .claude/hooks/lib.sh, .claude/tests/_spawns.sh, .claude/tests/spawns.test.sh, .claude/tests/guard-equiv.test.sh, .claude/tests/fixtures/guard/*, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]         # files this story expects to write; `plan.sh conflicts` reads it
required_gates: []  # gate ids that are optional for the repo but binding for THIS story
---

## Context

<!-- Why this story exists. Link the epic and any wiki pages that constrain it.
     Name the REQUIRED gate that would fail if this story's artifact broke. If
     only an optional gate can, put it in required_gates above before RED:
     every required gate once passed over a story none of them exercised. -->

The phase guard (`.claude/hooks/phase-guard.sh`) runs before every tool call.
While a story is active it reads the whole hook input, finds the tool name,
decodes the command, masks its quotes and runs the write-candidate parser,
for every Bash call, including `git status`. The audit
`docs/wiki/audits/runtime-cut-2026-11-25.md` counted about 162 Bash calls and
27 Write/Edit calls per story and proposed a fast path for the calls that
cannot write (findings **HK-1** and **HK-2**, decision 6).

**The decision is settled; the numbers are not.** This story implements
decision 6's first half: a fork-free preamble and an early exit for a Bash
call whose text cannot hold a write. The audit's figures were re-measured at
PLANNED with the suite's own instrument (`.claude/tests/_spawns.sh`, which
counts external processes off a `bash -x` trace), on main `d495ae7`, release
142, phase RED:

| Call | Audit | Measured today | Prototype |
|---|---|---|---|
| Bash `git status`, story active | 16 | 8 | 0 |
| Bash `grep -n confirm docs/notes.md` (holds `rm` inside a word) | - | 8 | 3 |
| `Read` (a tool the guard does not judge), story active | - | 3 | 0 |
| Bash `git status`, no story active | - | 2 | 0 |
| Bash `echo hi > src/main.ts` (denied) | 54-88 | 27 | 12 |

The audit counted process creations, forks included; the instrument counts
programs executed, which is what `spawns.test.sh` already bounds. The
criteria below use the instrument's numbers. The audit's claim that the
prototype "gave byte-identical verdicts" on 31 payloads was re-checked and
extended at PLANNED, and **two inputs were found where the prototype and
today's guard disagree** (`## Notes`, "Measured at PLANNED"). Both are closed
by the Contract (C-2, C-3) and pinned by AC-3. The prototype is a design
reference, not code to copy.

**What a wrong fast path costs.** The guard fails open by design, so a fast
path that exits on a command that does write is a write the lock never
judged. Hence the shape of the criteria: the early exit is taken only when
the raw text cannot contain a write candidate, everything else falls through
to the unchanged parser, and the same corpus is judged with the fast path on
and off.

**The gate that judges it.** Every gate is unconfigured in this repository.
The artifact is judged by the `spawns`, `phase-guard`, `lib` and the new
`guard-equiv` suites, each under its floor in `.claude/tests/floors.conf`.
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


"The instrument" is `spawn_tally` over a `bash -x` trace of the real hook
(`.claude/tests/_spawns.sh`). "The decline log" is
`.claude/state/phase-guard-declined.log` in the fixture. "Today's guard" is
`.claude/hooks/` at main `d495ae7`.

- **AC-1 (a call that cannot write costs no process)** — Given a fixture
  with a story active in RED, when the real hook is given the Bash command
  `git status`, with and without `cwd` in the input, then it prints nothing,
  exits 0, leaves the decline log empty, and the instrument counts 0
  external processes.
  *Control:* the same call with `HARNESS_GUARD_NO_FASTPATH=1` counts at
  least 4 (measured expectation 5: the parser runs), so a trace that never
  reached the hook cannot satisfy the bound. Today the count is 8.

- **AC-2 (the preamble costs no process)** — Given the same fixture, when
  the hook is given a tool it does not judge (`Read` with a `file_path`),
  then the instrument counts 0 (today 3). Given a fixture with no active
  story, when it is given Bash `git status`, then the count is 0 (today 2).
  *Control:* the instrument's own controls in `spawns.test.sh` (HARNESS-025
  AC-3) run first and still count one `tr` as one.

- **AC-3 (same verdict and same log, fast path on and off)** — Given the
  payload corpus of Contract C-5, when each payload is judged twice by the
  real hook, once as shipped and once with `HARNESS_GUARD_NO_FASTPATH=1`,
  then in both runs the hook's stdout and the decline log's bytes equal the
  golden captured from today's guard for that payload.
  *Control:* the golden holds at least 20 denials, at least 11 allows and at
  least 2 payloads with a decline-log line, so a hook that allows everything
  or logs nothing fails.

- **AC-4 (every trigger is needed, and the list matches the parser)** —
  Given the corpus, then for each of the eight triggers of Contract C-3
  (`>`, `tee`, `cp`, `mv`, `rm`, `touch`, `--output`, in-place `sed`) there
  is a payload whose command holds that trigger and no other, and which the
  hook denies with the fast path on. And given the real
  `.claude/hooks/lib.sh`, the tool names its write parser recognises
  (`isname` in `_WC_AWK`) are exactly `sed tee cp mv rm touch git`.
  *Control:* a ninth name added to `isname` fails the second half, with a
  message that says the fast-path list must be extended with it.

- **AC-5 (the switch can only slow the guard)** — Given
  `HARNESS_GUARD_NO_FASTPATH=1`, the early exit is never taken: AC-1's call
  counts at least 4. Given the variable unset, empty, or `0`, the early exit
  is taken: AC-1's call counts 0. No value of the variable changes a verdict
  (AC-3 holds in both modes).

- **AC-6 (the existing guard suite, unchanged, passes both ways)** — Given
  `.claude/tests/phase-guard.test.sh` byte-identical to main, when it is run
  as shipped and again with `HARNESS_GUARD_NO_FASTPATH=1` in its
  environment, then both runs exit 0 with `0 failed` and the same passed
  count.
  *Control:* the passed count of the switched run is at least 300 (388 at
  PLANNED), so a run that executed nothing does not pass.

- **AC-7 (the hook still finds its library when started by bare name)** —
  Given the fixture, when the real hook is started by bare name from inside
  its own directory (`cd <repo>/.claude/hooks && bash phase-guard.sh`, with
  `CLAUDE_PROJECT_DIR` naming the fixture) and given a payload today's guard
  denies, then it denies it with the same text as when started by full path.
  *Control:* the same payload is allowed once the fixture's story is
  cleared, so the denial is the lock's and not an accident of the fixture.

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

**Writes:** `.claude/hooks/phase-guard.sh`, `.claude/hooks/lib.sh`, `.claude/tests/_spawns.sh`, `.claude/tests/spawns.test.sh`, `.claude/tests/guard-equiv.test.sh`, `.claude/tests/fixtures/guard/*`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason; GREEN builds what
the amended block says. The acceptance criteria are not amendable this way.
No existing export changes signature, so there is no caller list.

**C-1. Who writes which.** Every path above classifies as `harness`, so the
lock divides nothing and this block does. RED (test-developer) writes
`_spawns.sh`, `spawns.test.sh`, `guard-equiv.test.sh`, the corpus and golden
under `fixtures/guard/`, the floors (`floors.conf`: a new line for
`guard-equiv`, a raised one for `spawns`) and the hand-copied floor table
in `floors.test.sh`. *Amended in RED, 2026-11-28 (test-developer):* this
said "in `selftest.test.sh` today; in `floors.test.sh` if HARNESS-131 has
merged", and the `**Writes:**` line named `selftest.test.sh`. HARNESS-131
has merged (its COUNTS table is in `.claude/tests/floors.test.sh` on this
branch, and `floors.conf`'s own comment says so), so the mirror is
`floors.test.sh` and `selftest.test.sh` is not written. `touches:` already
said `floors.test.sh`. RED also writes `fixtures/guard/.gitattributes`
(`* -text`), because two payloads are byte-exact (two trailing newlines, a
raw vertical tab) and the repository's `* text=auto eol=lf` must not decide
them.
GREEN (feature-developer) writes `phase-guard.sh` and `lib.sh` and nothing
else. GATES writes `VERSION`. **Not written:
`.claude/tests/phase-guard.test.sh`, `.claude/tests/lib.test.sh`** (AC-6
needs the first byte-identical to main), `statusline.sh`, `inject-state.sh`,
`gate-reminder.sh`, `CLAUDE.md`.

**C-2. The preamble, in `phase-guard.sh`.** Three changes, each with the
equivalence it has to keep:

- *Reading the input.* `HOOK_INPUT` is read with the `read` builtin
  (`IFS= read -r -d '' HOOK_INPUT`), not `$(cat)`. It must hold exactly what
  `$(cat)` holds for every input: trailing newlines removed; and when `read`
  returns 0 a NUL byte ended it early, so the rest is appended with `cat` as
  before (`$(cat)` drops NUL bytes and keeps reading).
- *Finding `lib.sh`.* By parameter expansion on `${BASH_SOURCE[0]}`, not
  `dirname`. Equal to `dirname`'s answer for every spelling: a name with no
  `/` is `.` (AC-7); a name with no `/` that holds a backslash asks
  `dirname`, as today. A wrong directory makes the `.` fail, the hook
  `exit 0`, and the lock silently off, which is why AC-7 is a criterion.
- *The tool name.* A plain reader in `lib.sh` (suggested
  `json_plain <key>`, setting a variable and returning 1 for "cannot
  tell"), used for `tool_name` only. It answers only when the FIRST
  occurrence of `"<key>"` in `HOOK_INPUT` is followed by optional
  whitespace, a colon, optional whitespace and a `"`, where whitespace is
  space, tab, CR or LF and nothing else (`[[:space:]]` is wrong, see
  Notes), and the value up to the next `"` holds no backslash. Then it
  equals `json_get_string`, whose awk takes the leftmost match of the same
  pattern. In every other case the caller calls `json_get_string` as today.

`load_state`, `any_active_worktree` and the `paths.conf` test already spawn
nothing (measured: the idle call's 2 are `cat` and `dirname`).

**C-3. The fast path.** In the `Bash)` branch, before `json_get_string
command`. The hook exits 0, printing nothing and logging nothing, only when
**all** of these hold:

1. `HARNESS_GUARD_NO_FASTPATH` is not exactly `1`.
2. `HOOK_INPUT` contains `"tool_input"`, and the text before its first
   occurrence does not contain `"command"`. (`json_get_string command` takes
   the first `"command"` string anywhere in the document; this makes that
   string lie in the text scanned below. The prototype lacks this test, see
   Notes.)
3. Let S be the text after that first `"tool_input"`, with, in this order,
   every `>&1`, `>&2`, `>/dev/null` and `> /dev/null` replaced by one space,
   then every backslash removed. S contains none of `>`, `tee`, `cp`, `mv`,
   `rm`, `touch`, `--output`; and S does not both contain `sed` and match
    `-[A-Za-z]*i|--=`. (Amended in place 2026-11-29, R-1: the `--=` half
   catches `sed --=x`, which the parser strips to an empty long name that
   gawk's `index("in-place", "")` calls a prefix.)

Pure bash, no process, bash 3.2-safe (no case-conversion expansion; the
regex in a variable). Substrings, not words: `confirm` holds `rm` and falls
through. That is the conservative direction and is deliberate.

**Why this is a superset of what the parser can find** (the argument the
header comment in `phase-guard.sh` must carry, so the next change to the
parser is made against it):

- The parser's rules live in `write_candidates` and `_WC_AWK` (`lib.sh`). A
  candidate, or the `W` verdict that logs a no-candidate line, needs a
  redirect operator `>`, or one of the names `sed tee cp mv rm touch` at a
  token boundary, or `git` with one of those names after it or with
  `--output`. In-place `sed` needs a word that is `-`, letters, with an `i`
  among them, or `--` and a prefix of `in-place`, which includes the empty
  name `--=` leaves; together these match `-[A-Za-z]*i|--=` (amended in
  place 2026-11-29, R-1).
- `json_get_string` decodes each raw character to itself, the escapes for
  newline, tab and CR to whitespace, a unicode escape (backslash, `u`, four
  hex digits) to one space, and any other backslash pair to its second
  character. The masker may drop a backslash between two characters of a
  name (`t`, backslash, `ee` is denied today) and drops nothing else. So
  every trigger the parser can see is, in the raw text, its own characters
  with at most backslashes between them, and removing every backslash
  leaves it whole in S.
- `>&1` and `>&2` yield no candidate: the redirect rule needs a target whose
  first character is not `&`. `>/dev/null` and `> /dev/null` yield a
  candidate that begins `/dev/`, which the guard's own filter drops. A
  redirect alone never sets `W`. Replacing each by a space cannot join two
  halves of a name.

The corpus (C-5) holds a case for each sentence above.

**C-4. The switch.** `HARNESS_GUARD_NO_FASTPATH=1` skips C-3 and nothing
else. It is read from the hook's environment. It can only make the guard do
more work: there is no value that enables an exit the default lacks.

**C-5. The corpus and its golden.** Under `.claude/tests/fixtures/guard/`:
one raw payload per file (exact bytes, so an escape or a trailing newline is
expressible; `@ROOT@` for the fixture root), and one golden recording, per
payload, the hook's stdout and the decline-log bytes with the root
normalised back to `@ROOT@`. The golden is captured from today's guard, on
the unchanged tree, by a switch on the suite in the manner of
`H025_CAPTURE_GOLDEN` in `spawns.test.sh`; the handoff records the command
and the golden's sha256. Judged in a `make_fixture` tree in RED. It holds at
least:

- the 31 shapes of the audit's prototype run (20 denials, 11 allows; the
  list is re-derived, not copied): a redirect, `>>`, `>|`, `1>`, `&>`, a
  heredoc redirect, `tee`, `cp`, `mv`, `rm`, `touch`, `sed -i`, `git mv`,
  `git --output`, `cd tests && ...`, a variable target resolved and
  unresolved, `scripts/mutate.sh`, a quoted `>`, `2>/dev/null`, `>&2`, and
  Write / Edit / NotebookEdit with a path inside and outside the fixture;
- one payload per trigger with no other trigger in it (AC-4);
- the cases measured at PLANNED (`## Notes`), each with today's verdict:
  `echo x >&1src/main.ts` (allow); `tee` and `rm` each with a backslash
  after the first letter (deny); `"tee" src/main.ts` and `r''m src/main.ts`
  (allow); `sed --in-pl`, `sed -n -Ei`, and `sed` with a backslash between
  `-` and `i` (deny); `sed "-i"` (allow); a redirect whose `>` is written
  in the payload bytes as the unicode escape `u003e`, and `tee` whose first
  `e` is written as the escape `u0065` (allow); `"command"` placed before
  `"tool_input"` (deny); `tool_input` before `tool_name` (deny); spaced
  keys (deny); no `tool_input` at all (deny); a vertical tab between
  `"tool_name"` and its colon (allow); two trailing newlines (deny); a
  `description` holding `rm src/main.ts` beside the command `git status`
  (allow); a newline-separated second command that writes (deny); an
  uppercase `RM` (allow).

A payload whose expected verdict differs from the list is a finding to
report, not a line to change.

**C-6. The suites.**

- `spawns.test.sh` gains AC-1, AC-2 and AC-5's counts. Its existing bound
  for `echo hi > src/main.ts` (at most 27) is not edited here; HARNESS-129
  lowers it. `_spawns.sh` may gain a variant of `spawn_trace` that takes a
  raw payload and extra environment.
- `guard-equiv.test.sh` (new) holds AC-3, AC-4, AC-6 and AC-7. AC-6 runs
  `bash .claude/tests/phase-guard.test.sh` once under the switch and reads
  its summary line; the shipped-mode count is the one the self-test itself
  enforces through the suite's floor, so the nested run is compared with
  the line `phase-guard: N passed, 0 failed` and `N >= 300`, and the two
  counts are compared in DV-3 at GATES.
- Needles are whole lines or whole outputs (`assert_eq`), never a floating
  substring.

**C-7. Oracle partition.** Settled, read out and not tuned: the counts 0 in
AC-1 and AC-2, the trigger list of C-3, the seven names of AC-4, the
verdict list of C-5. Mechanical, pinned exactly: AC-3 (bytes against the
golden), AC-5, AC-6, AC-7. Nothing here is oracle-free.

**C-8. Baselines** (instrument, main `d495ae7`, Windows host, 2026-11-25):
`git status` active 8 (`awk` 3, `cat`, `dirname`, `grep`, `sed`, `sort`);
`Read` active 3 (`awk`, `cat`, `dirname`); idle 2 (`cat`, `dirname`). With
`cwd` in the input the counts are the same.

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

The budget is `rules.md`, "Mutation work per story". Entries beyond the one
"defect put back" are here because AC-3, AC-6 and AC-7 are written against a
guard that already gives the right answer, so they pass on arrival and each
group needs the one mutation that earns it; and because the fast path is a
rule whose fixtures were written from the same reading as the rule. Each
mutation runs through `bash scripts/mutate.sh <file> '<expression>' --
bash scripts/selftest.sh guard-equiv`, never the full self-test. GATES picks
each expression against the real line and pastes the expression, the failing
assertions, the suite's summary line and `mutate.sh`'s restore line.

- **DV-1 (defect put back: a trigger removed).** With `tee` removed from the
  fast-path list in `.claude/hooks/phase-guard.sh`, AC-4's `tee` payload
  **must** go from denied to allowed and its assertion fail; the other seven
  trigger payloads still pass. RED cannot run it: the list does not exist
  yet. **Owner: GATES.**

**DV-1 result (GATES, 2026-11-28, orchestrator):** ran as written on tree
`b4d0be2`. AC-4 failed on the `tee` payload alone; the other seven trigger
payloads passed. AC-3 caught it as well, on the three `tee` corpus payloads.
`mutate.sh` restored the file and verified the restore.

```
=== mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/|\*tee\*|/|/) ===
  117 -   case "$s" in *'>'*|*tee*|*cp*|*mv*|*rm*|*touch*|*--output*) return 1 ;; esac
  117 +   case "$s" in *'>'*|*cp*|*mv*|*rm*|*touch*|*--output*) return 1 ;; esac

=== mutate: running bash scripts/selftest.sh guard-equiv ===
    FAIL AC-3 (shipped): 07-deny-tee.payload - stdout and decline log equal the golden
    FAIL AC-3 (shipped): 33-deny-tee-backslash.payload - stdout and decline log equal the golden
    FAIL AC-3 (shipped): 58-allow-tee-no-operand.payload - stdout and decline log equal the golden
    FAIL AC-3 (shipped): the whole run is byte-identical to verdicts.golden
    FAIL AC-4: 07-deny-tee.payload (trigger tee) is denied with the fast path on
guard-equiv: 233 passed, 5 failed
FAIL guard-equiv  did 233 units of work, below the floor of 238 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_phase-guard.sh.20261129T000148Z.2867834.bak) ===
```

- **DV-2 (AC-7: the bare-name branch).** With the "no `/` in the name means
  `.`" branch of the preamble made to yield the name itself, AC-7's
  bare-name run **must** stop denying (the library fails to load and the
  hook exits 0). **Owner: GATES.**

**DV-2 result (GATES, 2026-11-28, orchestrator):** ran as written on tree
`b4d0be2`. Started by bare name, the hook printed nothing: the library did
not load and the hook allowed. Only AC-7 failed. `mutate.sh` restored the
file and verified the restore.

```
=== mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/\*) __pg_dir=\. ;;/*) __pg_dir=$__pg_src ;;/) ===
  83 -        *) __pg_dir=. ;;
  83 +        *) __pg_dir=$__pg_src ;;

=== mutate: running bash scripts/selftest.sh guard-equiv ===
    FAIL AC-7: started by bare name from inside .claude/hooks, the hook denies with the same text as by full path
         actual:   
guard-equiv: 237 passed, 1 failed
FAIL guard-equiv  did 237 units of work, below the floor of 238 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_phase-guard.sh.20261129T002953Z.2907382.bak) ===
```

- **DV-3 (AC-6: both modes, whole suites).** `bash scripts/selftest.sh
  phase-guard` and `HARNESS_GUARD_NO_FASTPATH=1 bash scripts/selftest.sh
  phase-guard` **must** print the same `phase-guard: N passed, 0 failed`
  line; the same pair for `lib`. Then, to earn AC-6's nested assertion: with
  `tee` removed from `isname` in `.claude/hooks/lib.sh`, the nested run
  **must** report failures and AC-6 fail. Paste the four summary lines and
  the mutation. This is the acceptance test the audit names as not yet run.
  **Owner: GATES.**

**DV-3 result (GATES, 2026-11-28, orchestrator):** ran as written on tree
`b4d0be2`. Each suite printed the same summary with the fast path on
(shipped) and off (`HARNESS_GUARD_NO_FASTPATH=1`):

```
shipped   phase-guard: 388 passed, 0 failed
switched  phase-guard: 388 passed, 0 failed
shipped   lib: 332 passed, 0 failed
switched  lib: 332 passed, 0 failed
```

With `tee` removed from `isname`, the nested run reported 7 failures and
AC-6 failed; AC-3 and AC-4 caught it too. `mutate.sh` restored the file and
verified the restore.

```
=== mutate: .claude/hooks/lib.sh (1 line(s) changed by s/ || w == "tee"//) ===
  526 -       return (w == "sed" || w == "tee" || w == "cp" || w == "mv" || w == "rm" || w == "touch" || w == "git")
  526 +       return (w == "sed" || w == "cp" || w == "mv" || w == "rm" || w == "touch" || w == "git")

=== mutate: running bash scripts/selftest.sh guard-equiv ===
    FAIL AC-6: with HARNESS_GUARD_NO_FASTPATH=1, phase-guard.test.sh exits 0
    FAIL AC-6: with HARNESS_GUARD_NO_FASTPATH=1, its summary line reports 0 failed
         expected: phase-guard: 381 passed, 0 failed
         actual:   phase-guard: 381 passed, 7 failed
guard-equiv: 224 passed, 14 failed
FAIL guard-equiv  did 224 units of work, below the floor of 238 in .claude/tests/floors.conf
=== mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_lib.sh.20261129T012202Z.2997386.bak) ===
```

- **DV-4 (the rule against commands it will really meet).** The corpus was
  written from the same reading of the parser as the fast path. Take at
  least 200 real Bash commands from this machine's session transcripts
  (machine-local; none is committed or pasted), judge each with the fast
  path on and off in a RED fixture, and paste only the counts: how many
  took the early exit, how many differed in stdout or decline log. The
  number that differ **must** be zero; one that does is a defect in C-3 and
  goes back to RED with the command reduced to a corpus payload. **Owner:
  GATES.**

**DV-4 result (GATES, 2026-11-28, orchestrator):** ran on tree `b4d0be2`.
Every 7th line of 4557 distinct Bash commands from this machine's session
transcripts, judged in a RED fixture with the fast path on and off. None is
committed. Zero differed. A second pass rewrote each command's repository
paths (`scripts/`, `.claude/tests/`, `.claude/hooks/`, `docs/...`) to `src/`
to aim them at source. It also found no denial: real Bash commands run in
other directories or write to `/dev/null` and scratch space, and writes into a
project arrive through Write and Edit. The denying side of the equivalence
rests on AC-3's 67-payload corpus. A control showed the same set-up does
deny (`07-deny-tee` denied both ways) and does log (`58-allow-tee-no-operand`
logged 63 bytes both ways).

```
DV-4: 651 real commands judged; 554 took the early exit; 0 denied and 0 logged with it off; 0 differed in stdout or decline log
DV-4b (paths moved to src/): 651 real commands judged; 554 took the early exit; 0 denied and 0 logged with it off; 0 differed in stdout or decline log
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

Planned by `bash scripts/plan.sh write HARNESS-128` from `.claude/harness/models.conf`.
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
- RED, `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-28; no override. Orchestrator checked all four attest records `fresh` itself on tree `c15dece` (`spawns: 101 passed, 6 failed` exit 1, the six FAIL lines exactly AC-1, AC-2 and AC-5 counts; `guard-equiv` 238/0 on arrival as planned; `floors: 9 passed, 0 failed`; `--fast` exit 0, vacuous), checked `phase-guard.test.sh`, `lib.test.sh` and `.claude/hooks/` unchanged against main, and ran none of them again. The agent reported one `mktemp -d` in $TMP from a scratch script, removed at once.
- GREEN, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-28; no override. Orchestrator checked all five attest records `fresh` itself on tree `b4d0be2` (spawns 107/0, guard-equiv 238/0, phase-guard 388 at floor, lib 332/0, `--fast` exit 0 vacuous) and ran none of them again. The agent confirmed every handoff control (switched `git status` 5 = awk 2, grep, sed, sort) and went beyond the brief once: on cygwin/msys bash, command substitution also drops a CR before each trailing newline, so the `read` path trims one CR after each trailing LF there, and `json_plain` declines values holding a raw CR or LF. Open for the diff review: `read -d` reads a pipe one byte per syscall; an orchestrator spot check on a loaded host timed a 200 kB input at about 0.5 s by `read` against 0.1-0.4 s by `$(cat)` (noisy, not a measurement to quote); typical payloads are under 5 kB.
- GATES, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-28; no override. Orchestrator checked the `bash scripts/gates.sh` attest record `fresh` itself on tree `bce4c6c` (exit 0, `All required gates passed (0 ran, 7 unconfigured, 0 known).`, vacuous here since this repository is not bootstrapped; the self-test is the evidence) and ran it no further. DV-1 to DV-4 were run by the orchestrator through `mutate.sh` and its own scratch scripts; each result is under its entry.
- RED (return, R-1 and R-2), `test-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override. Orchestrator checked three attest records `fresh` on tree `bc57bd4` (guard-equiv exit 1, only the two R-1 AC-3 assertions failing, 241/2 against a floor of 243; floors exit 0; `--fast` exit 0 vacuous) and ran none again. The agent reported its in-place amendment of Contract C-3 rule 3 was refused by the tool permission check; C-3 still reads `-[A-Za-z]*i`, and the handoff note carries the correction. Not amended by the orchestrator either: put to the user.
- GREEN (return), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override. Widened the in-place sed trigger to `-[A-Za-z]*i|--=` and corrected the header; `lib.sh` untouched. Orchestrator checked both attest records `fresh` on tree `f29b0e9` (guard-equiv 243/0 exit 0; `--fast` exit 0 vacuous) and ran neither again.
- GATES (return, diff review finding 2), `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override. Trim loop now tests the last character; a 200 kB Write without a trailing newline went from 1379 ms to 553 ms in the whole hook (best of 3, in-tree, loaded host), 5 kB unchanged at 328 ms; the read-and-trim matched `$(cat)` byte for byte on 13 inputs including CR and NUL cases. floors.conf comment brought to 243. Orchestrator checked guard-equiv (243/0) and `gates.sh` (exit 0, vacuous) `fresh` on tree `db5054b`.
- DIFF-REVIEW round 1, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-28; no override. Must fix 1 and Should fix 3 routed RED (R-1, R-2), Should fix 2 routed GATES; all taken on the user's decision. The first changed-suite self-test (37 suites, 0 failed, tree `bce4c6c`) ran alongside it and was superseded by the fixes.
- DIFF-REVIEW round 2, `lead-po`: planned `fable`, resolved Fable 5.2 (`claude-fable-5-2`), 2026-11-29; no override. Verdict Ship; its one Nice to have (Contract C-3 regex) was made by the orchestrator in the story on the user's yes.
- Self-test, `feature-developer`: planned `opus`, resolved Opus 5.5 (`claude-opus-5-5`), 2026-11-29; no override. `SELFTEST_JOBS=4 bash scripts/selftest.sh --changed` (every suite: `lib.sh` is read by all) checked `fresh` by the orchestrator on tree `db5054b`: exit 0, 37 suites passed, floors 8207 executed against 8177 declared.
## Out of scope

<!-- Explicit non-goals. Prevents the Feature Developer from over-building. -->

- **The write path.** Key-present checks before `json_get_string`, `to_rel`
  without `tr`, lazy `shell_assignments` / `mutate_targets` / `resolve_vars`
  / unmask, `classify` by here-string, `path_is_implausible` as a bash test,
  and the `spawns.test.sh` bound of 27: HARNESS-129 (audit HK-3, HK-4).
- **The other three hooks** (audit HK-6, HK-7). `statusline.sh`'s
  `git rev-parse` and the `cat` / `dirname` preambles of `inject-state.sh`
  and `gate-reminder.sh` are left as they are. They run once per prompt or
  per stop, against about 190 guard calls per story, and reading
  `.git/HEAD` by hand has its own cases (a linked worktree's `gitdir:`
  file, a detached HEAD). A later story, not this one.
- **What the parser recognises.** `dd of=`, `truncate`, `install`, `ln`, a
  quoted tool name, an operator written as a JSON unicode escape and an
  uppercase `RM` are allowed by today's guard and stay allowed. The fast
  path matches the parser; it does not extend it.
- **The hook's 15 s timeout.** The audit saw write-shaped calls pass it under
  load and did not check what the host then does. Not checked here either.
- **`CLAUDE.md` and `rules.md`.** The switch is documented in the hook's own
  header, not in per-turn context.
- Any change to `.claude/tests/phase-guard.test.sh` or `lib.test.sh`.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

<!-- Filled by the Test Developer during RED: which tests, at which level,
     and which AC each one covers. -->

Written in RED, 2026-11-28, by a `test-developer` dispatch (declared
`model: opus`, resolved `claude-opus-5-5`; no override). Every test drives
the REAL hook (`.claude/hooks/phase-guard.sh`) in a `make_fixture` tree:
the contract lives at the hook's stdin/stdout/decline-log boundary, so that
is the level. Oracles per C-7: counts read out, verdicts read off a golden
captured from today's guard, isname names pinned exactly.

**`spawns.test.sh`** (appended, three describes, 35 assertions; the
instrument is `_spawns.sh`'s new `spawn_trace_payload`, raw payload + extra
env, switch removed from the inherited environment first):

| Describe | Observation, per run | AC |
|---|---|---|
| `HARNESS-128 AC-1` | Bash `git status`, RED, without and with `cwd`: stdout empty, rc 0, decline log 0 bytes, trace reached `load_state` (vacuity), **0 spawns**. Control: same calls with `HARNESS_GUARD_NO_FASTPATH=1` spawn `>= 4` | AC-1 |
| `HARNESS-128 AC-2` | `Read` with `file_path`, RED; Bash `git status`, no story: same five observations, **0 spawns**. Control: HARNESS-025 AC-3's instrument block, run first | AC-2 |
| `HARNESS-128 AC-5` | switch empty and `0`: the five observations, **0 spawns**; switch `1`: rc 0 and `>= 4` | AC-5 |

**`guard-equiv.test.sh`** (new, 238 assertions; corpus of 67 raw payloads
`.claude/tests/fixtures/guard/NN-{deny,allow}-<slug>.payload`, golden
`.claude/tests/fixtures/guard/verdicts.golden`, `.gitattributes` `* -text`):

| Describe | Asserts | AC |
|---|---|---|
| `AC-3` controls (5) | golden has one record per payload file; `>= 20` denials, `>= 11` allows, `>= 2` with a decline-log line; corpus `>= 31` payloads | AC-3 |
| `C-5` (67) | each payload's verdict in the golden equals the one its file name states (C-5's list, read out) | AC-3 / C-5 |
| `AC-3 (shipped)` / `AC-3 (switched)` (67 + 1 each) | per payload, the whole record (stdout bytes + decline-log bytes, root normalised to `@ROOT@`) equals the golden's, byte for byte; then the whole run equals the golden file | AC-3, AC-5's "no value changes a verdict" |
| `AC-4` (24) | 4 instrument controls for the test's own C-3 `S` computation; for each of the 8 triggers, its payload holds that trigger and no other (whole-string `assert_eq`) and is denied in the shipped run; `isname` read from the real `lib.sh` is exactly `cp git mv rm sed tee touch`; control: a copy with `dd` added fails with `isname also recognises dd: the fast-path trigger list in phase-guard.sh (C-3) must be extended with it` | AC-4 |
| `AC-7` (3) | full-path start denies `01-deny-redirect`; bare-name start (`cd <repo>/.claude/hooks && bash phase-guard.sh`, `CLAUDE_PROJECT_DIR` = fixture) prints the identical stdout; control: story cleared, the bare-name start prints nothing | AC-7 |
| `AC-6` (3, last) | `HARNESS_GUARD_NO_FASTPATH=1 bash .claude/tests/phase-guard.test.sh` from the repo root: rc 0; summary line equals `phase-guard: N passed, 0 failed`; `N >= 300` | AC-6 |

Not covered here, by design: the shipped-mode phase-guard count equal to
the switched one, and the `lib` pair - DV-3 (GATES). Every assertion is
unconditional, so the counts are the same in RED and GREEN.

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

Written in RED, 2026-11-28, by `test-developer` (declared `opus`, resolved
`claude-opus-5-5`, no override). All timings are **local**, Windows host,
with other sessions' `gates.sh --fast` runs on the same host; none is from CI.

**Commands.**

    bash scripts/selftest.sh spawns        # AC-1, AC-2, AC-5 - RED
    bash scripts/selftest.sh guard-equiv   # AC-3, AC-4, AC-6, AC-7 - passes on arrival
    bash .claude/tests/floors.test.sh      # the floor table
    bash scripts/gates.sh --fast

Recorded runs (`attest.sh`; tree `c15decea7840900c41cff7c29ff45c570b93738d`
for all four - the tree as handed over):

| Command | exit | `last:` | log |
|---|---|---|---|
| `bash scripts/selftest.sh spawns` | 1 | `1 of 1 harness suite(s) FAILED.` | `.claude/state/attest-logs/20261128T212605Z.2729327.log` (607 s) |
| `bash scripts/selftest.sh guard-equiv` | 0 | `1 harness suite(s) passed.` | `.claude/state/attest-logs/20261128T203230Z.2672044.log` (2277 s) |
| `bash .claude/tests/floors.test.sh` | 0 | `floors: 9 passed, 0 failed` | `.claude/state/attest-logs/20261128T211506Z.2716884.log` |
| `bash scripts/gates.sh --fast` | 0 | `All required gates passed (0 ran, 5 unconfigured, 0 known).` | `.claude/state/attest-logs/20261128T213712Z.2737624.log` |

`check-sigpipe.sh` and `check-grep-count.sh`, run directly over the tree
with the new files: 0 findings each (output in the report to the
orchestrator). `gates.sh --fast`: every gate is unconfigured in this
repository, so its shape carries nothing; it lists the new files as
UNTRACKED because RED did not commit.

**The failure, verbatim** (spawns log, abridged only by eliding the four
repeats of the 8-process tally):

```
  HARNESS-128 AC-1  a Bash call that cannot write costs no process
    FAIL AC-1: Bash git status, story active in RED: spawns 0 external processes
         spawned 8
         measured, one line per tool (count, key):
         3	awk
         1	cat
         1	dirname
         1	grep
         1	sed
         1	sort
         8	TOTAL
    FAIL AC-1: Bash git status with cwd in the input, story active in RED: spawns 0 external processes
         spawned 8
         [same tally]

  HARNESS-128 AC-2  the preamble costs no process
    FAIL AC-2: Read with a file_path, story active in RED: spawns 0 external processes
         spawned 3
         measured, one line per tool (count, key):
         1	awk
         1	cat
         1	dirname
         3	TOTAL
    FAIL AC-2: Bash git status, no story active: spawns 0 external processes
         spawned 2
         measured, one line per tool (count, key):
         1	cat
         1	dirname
         2	TOTAL

  HARNESS-128 AC-5  the switch can only slow the guard
    FAIL AC-5: HARNESS_GUARD_NO_FASTPATH empty, git status: spawns 0 external processes
         spawned 8
         [same tally]
    FAIL AC-5: HARNESS_GUARD_NO_FASTPATH=0, git status: spawns 0 external processes
         spawned 8
         [same tally]

spawns: 101 passed, 6 failed
FAIL spawns  did 101 units of work, below the floor of 107 in .claude/tests/floors.conf
```

**Why it is the right failure.** Exactly the six count assertions fail, and
each count is the C-8 baseline to the process (8 = awk 3, cat, dirname,
grep, sed, sort; 3 = awk, cat, dirname; 2 = cat, dirname). Every other
observation on those same runs passes - stdout empty, rc 0, decline log 0
bytes, the trace reached `load_state` - so the instrument reached the hook
and the hook allowed; only the cost is wrong. The switched controls pass
(8 >= 4) because the switch does not exist yet.

**Passes on arrival, and what earns it.**

| Assertions | Why green today | Earned by |
|---|---|---|
| guard-equiv AC-3 (shipped and switched, 136), C-5 (67), AC-3 controls (5) | the golden was captured from this guard; with no fast path both modes are the same code | DV-1 (a trigger removed must move the tee payload), DV-4 at GATES |
| guard-equiv AC-4 trigger half (16) | today's parser denies all eight | **DV-1** |
| guard-equiv AC-4 isname half (2) + its control (2) | isname is the seven names today. The control **did run in RED** and passes: a `dd` copy yields the exact message | the control itself; nothing deferred |
| guard-equiv AC-4 instrument controls (4) | they test the suite's own `S` computation, which exists | run in RED, pass |
| guard-equiv AC-7 (3) | `dirname phase-guard.sh` is `.` today | **DV-2** |
| guard-equiv AC-6 (3) | the switch does not exist, so the nested run is the shipped suite | **DV-3** |
| spawns AC-1/AC-5 switched controls (`>= 4`), AC-5 `=1` rc | see above | GREEN measuring 5 (table below) |

**Controls - expected values.** Everything in this suite LOADS (no missing
module), so every control below executed in RED; the "after GREEN" column
was measured against a dry-run implementation in a scratchpad copy (see
below), not the shipped module - GREEN confirms it.

| Control | Threshold | RED measured | Dry-run GREEN measured |
|---|---|---|---|
| AC-1 git status, switch `1` (no cwd / cwd) | `>= 4` | 8 / 8 | 5 (awk 2, grep, sed, sort) |
| AC-5 git status, switch `1` | `>= 4` | 8 | 5 |
| AC-1/2/5 "trace reached load_state" | `>= 1` call | passes | passes |
| HARNESS-025 AC-3 instrument block (one tr = 1) | exact | passes | passes |
| golden denials | `>= 20` | 38 | - |
| golden allows | `>= 11` | 29 | - |
| golden payloads with a decline-log line | `>= 2` | 3 (`22-allow-var-unresolved`, `58-allow-tee-no-operand`, `59-allow-rm-glob`) | - |
| corpus size | `>= 31`, and = golden records | 67 / 67 | - |
| AC-4 ninth name (`dd`) | exact message | `isname also recognises dd: the fast-path trigger list in phase-guard.sh (C-3) must be extended with it` | same |
| AC-6 switched phase-guard passed count | `>= 300`, `0 failed` | passes (shipped run measured separately: `phase-guard: 388 passed, 0 failed`, 38m52s) | not run |
| AC-7 control, story cleared | stdout empty | empty | empty |

**The golden.** Captured from the unchanged guard on this tree with

    H128_CAPTURE_GOLDEN=.claude/tests/fixtures/guard/verdicts.golden \
      bash .claude/tests/guard-equiv.test.sh

-> `captured 67 payloads`, 24395 bytes, sha256
`99c5748a68a573dffd7b6ea0976e5c63f2b3080e9bb48d0cc1df3d407bb0b2fb`.
**Every captured verdict matches C-5's list** (and my expectation for the 21
extra payloads): no finding. Format and normalisation are in the suite's
header. Note: each deny record holds `phase_message()`'s text from the
fixture's copy of the real `phases.conf`, so a later story that rewords a
RED message must re-capture (selftest-needed already answers `all` for a
`phases.conf` change).

**Files touched** (all `harness`):

| File | AC |
|---|---|
| `.claude/tests/_spawns.sh` - new `spawn_trace_payload <fixture> <payload> <trace> [NAME=value ...]` (raw input, extra env, `env -u HARNESS_GUARD_NO_FASTPATH` first, rc to `<trace>.rc`) | AC-1, AC-2, AC-5 |
| `.claude/tests/spawns.test.sh` - three describes appended before `summary` | AC-1, AC-2, AC-5 |
| `.claude/tests/guard-equiv.test.sh` (new) | AC-3, AC-4, AC-6, AC-7 |
| `.claude/tests/fixtures/guard/NN-*.payload` (67), `verdicts.golden`, `.gitattributes` | AC-3, AC-4, AC-7 |
| `.claude/tests/floors.conf` - `guard-equiv 238` (new), `spawns 69 -> 107`, comment paragraph | floors |
| `.claude/tests/floors.test.sh` - COUNTS rows `guard-equiv 238`, `spawns 107` | floors |
| this story - Contract `**Writes:**` and C-1 amended (selftest.test.sh -> floors.test.sh), Test plan, Handoff | - |

**What the tests pin for GREEN** (stated as fact):

- The hook is driven only through stdin/stdout/env and the decline log; no
  test sources `phase-guard.sh`'s internals or calls a new `lib.sh`
  function. `json_plain` (C-2) is **not** pinned by name: call it what you
  like. Nothing pins the variable names in the preamble.
- `spawns` requires 0 programs executed for the five fast-path runs,
  **and** that the trace contains a call to `load_state` - so the early exit
  must come after `load_state`, as C-3 places it (in the `Bash)` branch).
  `Read` and idle `git status` must also be 0: the preamble (`$(cat)`,
  `dirname`, `json_get_string tool_name`) must spawn nothing.
- The switch is read from the hook's environment, exactly `1` disables, and
  empty / `0` / unset enable (C-4).
- AC-4's message names `phase-guard.sh` as where the trigger list lives.
- `phase-guard.test.sh` and `lib.test.sh` must stay byte-identical.
- Not constrained: how S is computed, provided its verdicts match the golden
  in both modes; whether the trigger test is a `case` or a loop.

**Dry run of GREEN** (scratchpad copy of `.claude` and `scripts`, never the
worktree). A preamble of `IFS= read -r -d ''` + `$(cat)` on early return +
trailing-newline strip, a `BASH_SOURCE` case (`*/*` -> strip, `*\\*` ->
`dirname`, else `.`), a pure-bash `json_plain tool_name` with the four
whitespace characters, and a `fast_cannot_write` implementing C-3 rules 2-3
verbatim, called in `Bash)` under `[ "${HARNESS_GUARD_NO_FASTPATH:-}" != 1 ]`.
Results: `spawns: 107 passed, 0 failed`; guard-equiv without its AC-6 block
`235 passed, 0 failed` (AC-3 both modes, AC-4, AC-7 all green); removing
`*tee*` from the trigger list made `07-deny-tee` and `33-deny-tee-backslash`
print nothing (DV-1's shape) while `10-deny-rm` still denied. AC-6 was not
dry-run (39 min). This is evidence the criteria are satisfiable as written,
not a substitute for GREEN's runs.

**Discoveries.**

- `spawns` executed 72 before this story, against a floor of 69:
  HARNESS-035 AC-6's three assertions were added without raising it. The
  new floor 107 is the measured executed count (101 + 6).
- **Cost of guard-equiv: 2277 s locally** (38 min), almost all of it the
  nested `phase-guard.test.sh` (38m52s on its own). The 134 corpus runs
  took about 10 min under host load. CI is usually much faster; budget the
  changed-suite self-test accordingly.
- `grep -n confirm docs/notes.md` costs 5 with the dry run's fast path (it
  falls through on `rm`), not the 3 the PLANNED prototype measured; no
  criterion names it.
- Fixture files under `.claude/tests/fixtures/guard/` are mentioned whole
  by no suite, so `selftest-needed.sh --suites` answers `all` for a change
  to one (R5, conservative). `selftest.sh` discovers suites by glob, so
  `guard-equiv` needed no registration beyond its floor; the floors suite's
  every-suite-has-a-floor check passes with it.

**Deferred verifications - declined in RED.** DV-1, DV-2, DV-3 and DV-4 are
`Owner: GATES` and **I cannot run them in RED**: DV-1 and DV-2 mutate the
fast-path list and the bare-name branch, which do not exist yet; DV-3's
two-mode comparison and its `isname` mutation are only meaningful once the
switch exists; DV-4 needs the fast path to judge real commands with. The
DV-1 shape seen in the scratchpad dry run above is not DV-1's result.

**Return to RED, 2026-11-29 (R-1, R-2), for GREEN.** Written by
`test-developer` (declared `opus`, resolved `claude-opus-5-5`, no override).

- **GREEN must widen the in-place `sed` trigger** in
  `.claude/hooks/phase-guard.sh` (`fast_cannot_write`, the `re=` local) from
  `-[A-Za-z]*i` to `-[A-Za-z]*i|--=`, and correct the header's superset
  sentence, which says both in-place spellings "match `-[A-Za-z]*i`": the
  empty long option name (`--=x`, stripped by the parser to "", and gawk's
  `index("in-place", "")` is 1) matches `--=` instead. Contract C-3 rule 3
  and its superset bullet still carry the old regex; read them with this
  correction. **`lib.sh` stays unchanged** - the parser's answer is the
  golden, not the thing being fixed.
- Pinned by: payload `68-deny-sed-empty-long.payload`
  (`sed --=x src/main.ts`, golden deny), so AC-3 shipped fails until the
  regex is widened; the test file's mirror `H128_SEDI_RE` is already
  `-[A-Za-z]*i|--=`, with one AC-4 instrument assertion that `sed --=x` is
  the in-place sed trigger.
- R-2 adds one assertion (raw NUL before the command, deny both modes). It
  passes today; nothing for GREEN to do beyond keeping the
  `$(cat; printf x)` append.
- Capture mode now passes `HARNESS_GUARD_NO_FASTPATH=1`, so a re-capture is
  always the parser's answer. Records 01..67 re-captured that way are
  byte-identical to the previous golden; the new golden is 68 records,
  24993 bytes, sha256
  `da3ecbdfbf0f428f6d97380b2389e0fe89cb62d350907cc7882c316e35224ea0`.
- `guard-equiv` floor 238 -> 243 in `floors.conf` and `floors.test.sh`
  (68's three AC-3/C-5 assertions, the AC-4 instrument assertion, R-2's one).
  Expected after GREEN: `guard-equiv: 243 passed, 0 failed`.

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

### R-1 (a sed command the corpus did not hold)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-11-28, diff review round 1, finding 1

- **Which test, and what was wrong:** AC-3's corpus and the `H128_SEDI_RE`
  mirror in `guard-equiv.test.sh` held no `sed` with an empty long option
  name, so the corpus could not see that `sed --=x src/main.ts` is allowed
  by the fast path and denied by the parser (gawk's `index("in-place", "")`
  is 1). The test was not wrong; it was missing a case.
- **How found:** the round 1 diff review probed 78 payloads both ways; the
  orchestrator reproduced it in the reviewer's fixture.
- **What it asserts now, and what earns it:** written in RED, 2026-11-29,
  by `test-developer` (resolved `claude-opus-5-5`).
  - New corpus payload `.claude/tests/fixtures/guard/68-deny-sed-empty-long.payload`,
    `{"tool_name":"Bash","tool_input":{"command":"sed --=x src/main.ts"}}`,
    no trailing newline, the shape of `12-deny-sed-i`. Its record was
    captured from the parser: the capture switch now passes
    `HARNESS_GUARD_NO_FASTPATH=1` (so it is always the parser's answer), and
    re-capturing all 68 that way left records 01..67 byte-identical to the
    previous golden (`cmp` of the 24395-byte prefix: identical). Record 68 is
    a deny, `stdout 545`, `log 0`. New golden: 68 records, 24993 bytes,
    sha256 `da3ecbdfbf0f428f6d97380b2389e0fe89cb62d350907cc7882c316e35224ea0`
    (the old hash was pinned only in this story's handoff; nothing in code).
  - Three corpus assertions follow from the payload: C-5 (`68-deny-...` is a
    deny in the golden), AC-3 shipped and AC-3 switched for it. Plus one AC-4
    instrument assertion: `triggers_of` on payload 68 yields `sed-i`, which
    pins the mirror `H128_SEDI_RE`, now `-[A-Za-z]*i|--=` (what GREEN ships).
    The eight one-trigger payloads still hold one trigger each under it.
  - Floors: `guard-equiv` 238 -> 243 in `floors.conf` and `floors.test.sh`
    (these 4 and R-2's 1).
  - Earned by an ordinary red: against the unchanged hook the AC-3 shipped
    comparison fails on payload 68 and on the whole-file compare, and nothing
    else fails. The switched comparison passes, so the parser and the golden
    agree and only the fast path is wrong.

  ```
  run:      2026-11-29T06:18:50Z
  command:  bash scripts/selftest.sh guard-equiv
  tree:     bc57bd4452f183665ba4938c4ed992b0807a1cc5
  status:   ok
  exit:     1
  duration: 707s
  last:     1 of 1 harness suite(s) FAILED.
  log:      .claude/state/attest-logs/20261129T061850Z.3403224.log

      FAIL AC-3 (shipped): 68-deny-sed-empty-long.payload - stdout and decline log equal the golden
           2,3c2
           < stdout 545
           < {"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny",...}}
           ---
           > stdout 0
      FAIL AC-3 (shipped): the whole run is byte-identical to verdicts.golden
           378,379c378
           < stdout 545
           < {"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny",...}}
           ---
           > stdout 0

  guard-equiv: 241 passed, 2 failed
  FAIL guard-equiv  did 241 units of work, below the floor of 243 in .claude/tests/floors.conf
  1 of 1 harness suite(s) FAILED.
  ```

  (The deny JSON is elided after `"deny",`; the full text is in the log.)
  Expected after GREEN widens the regex: `guard-equiv: 243 passed, 0 failed`.

### R-2 (the NUL branch of the input read)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-11-28, diff review round 1, finding 3

- **Which test, and what was wrong:** no assertion feeds the hook a raw NUL,
  so deleting the `$(cat; printf x)` half of Contract C-2's read would cut a
  payload at the NUL and allow it with every suite green. Missing, not wrong.
- **How found:** the round 1 diff review.
- **What it asserts now, and what earns it:** written in RED, 2026-11-29,
  by `test-developer` (resolved `claude-opus-5-5`).
  - One new assertion in `guard-equiv.test.sh`, its own describe
    (`HARNESS-128 R-2`), before AC-6. It builds
    `{"tool_name":"Bash","x":"a<NUL>b","tool_input":{"command":"rm src/main.ts"}}`
    with `printf '...\000...'` (not a corpus file: `slurp` cannot carry a
    NUL), feeds it to the real hook in the RED fixture as shipped and with
    `HARNESS_GUARD_NO_FASTPATH=1`, and compares one whole value:
    `<NUL bytes in the payload> <decision on> <decision off>` must equal
    `1 deny deny`. The NUL count makes the precondition (the payload really
    holds one NUL) part of the same needle. Counted in the floor (243).
  - It passes on arrival, so it is earned by one mutation: delete the
    `$(cat; printf x)` append on the NUL branch of the read (line 64), so
    the input ends at the NUL. The R-2 assertion goes red with
    `1 allow allow`; the other two failures are R-1's, red on this tree
    anyway. Restored and verified by `mutate.sh`; `mutate.sh --check`
    clean afterwards and `git diff` shows the hook unchanged.

  ```
  === mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/HOOK_INPUT="\$HOOK_INPUT\$(cat; printf x)"; //) ===
    64 - if IFS= read -r -d '' HOOK_INPUT; then HOOK_INPUT="$HOOK_INPUT$(cat; printf x)"; HOOK_INPUT=${HOOK_INPUT%x}; fi
    64 + if IFS= read -r -d '' HOOK_INPUT; then HOOK_INPUT=${HOOK_INPUT%x}; fi

  === mutate: running bash scripts/selftest.sh guard-equiv ===
      FAIL AC-3 (shipped): 68-deny-sed-empty-long.payload - stdout and decline log equal the golden
      FAIL AC-3 (shipped): the whole run is byte-identical to verdicts.golden
    HARNESS-128 R-2  a raw NUL byte in the input does not cut the command off
      FAIL R-2: rm src/main.ts after a raw NUL in another field is denied, fast path on and off (NUL bytes, on, off)
           expected: 1 deny deny
           actual:   1 allow allow
  guard-equiv: 240 passed, 3 failed
  FAIL guard-equiv  did 240 units of work, below the floor of 243 in .claude/tests/floors.conf
  1 of 1 harness suite(s) FAILED.

  === mutate: command exited 1; restored (verified byte-for-byte against .claude/state/mutations/.claude_hooks_phase-guard.sh.20261129T063112Z.3441064.bak) ===
    64: if IFS= read -r -d '' HOOK_INPUT; then HOOK_INPUT="$HOOK_INPUT$(cat; printf x)"; HOOK_INPUT=${HOOK_INPUT%x}; fi
  ```

  (The R-1 failures' diff detail is elided; the unmutated tree shows them
  in R-1.) Exit 1, as the command's.

## Diff review

Round 1, 2026-11-28. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), no override seen. It ran
alongside the self-test, changed no file and ran no suite. Report, condensed
by the orchestrator, with every finding's case kept:

What this change does: The phase guard now leaves early, without starting any process, when a Bash command's raw text holds none of the things its write parser keys on (`fast_cannot_write` in `.claude/hooks/phase-guard.sh`). It also reads its input, finds `lib.sh` and reads the tool name without starting a process (`json_plain` in `.claude/hooks/lib.sh`). A 67-payload corpus with a golden file, judged with the fast path on and off, is the evidence that no verdict moved.

**Must fix:**

1. **One command gets a different verdict with the fast path on and off** (`.claude/hooks/phase-guard.sh:109,118`; `.claude/hooks/lib.sh` `do_sed` / `longname`)
   - **Problem:** The fast path's in-place `sed` test (`sed` plus `-[A-Za-z]*i`) misses an empty long option name. The parser strips `--=x` to an empty name, and gawk 5.4.1's `index("in-place", "")` is 1, so it judges the command in-place:

         DIFF  on=allow off=deny  sed --=x src/main.ts
         DIFF  on=allow off=deny  sed --= src/main.ts
         DIFF  on=allow off=deny  sed --=x s/a/b/ docs/notes.md

     No file is at risk (GNU sed refuses that option, not run), but the story's central claim and the header's superset sentence are false for this input.
   - **Fix:** a corpus payload `68-deny-sed-empty-long.payload` with its `verdicts.golden` record captured from the parser; the mirror regex `H128_SEDI_RE` in `guard-equiv.test.sh` and the floors in `floors.conf` and `floors.test.sh`; then widen the regex in `phase-guard.sh` to `-[A-Za-z]*i|--=` and correct the header. Do not change the parser in `lib.sh`.
   - **If we skip it:** two answers to one command, by environment variable, and the next parser change is made against an argument already wrong.
   - **Route:** RED

**Should fix:**

2. **The trailing-newline test is quadratic in the payload size** (`.claude/hooks/phase-guard.sh:69`)
   - **Problem:** `while [ "${HOOK_INPUT%$'\n'}" != "$HOOK_INPUT" ]` tries every suffix when the input does not end in a newline: 1 ms at 5 kB, 55 ms at 50 kB, 848 ms at 200 kB, on every call. Whole-hook, best of four, loaded host: Write 5 kB 432→337 ms, 50 kB 431→467 ms, 200 kB 441→1430 ms; Bash 5 kB early exit 458→64 ms, 200 kB 635→1168 ms. Extrapolated, past the 15 s hook timeout near 800 kB.
   - **Fix:** `while [ "${HOOK_INPUT: -1}" = $'\n' ]`; measured 0 ms at 200 kB, no process, bash 3.2.
   - **If we skip it:** typical calls stay faster; a large Write gets about a second slower per 200 kB, growing with the square.
   - **Route:** GATES

3. **The NUL branch of the input read has no test** (`.claude/hooks/phase-guard.sh:63`)
   - **Problem:** no corpus payload holds a NUL. With the `$(cat; printf x)` half deleted, `{"tool_name":"Bash","x":"a<NUL>b","tool_input":{"command":"rm src/main.ts"}}` would be cut at the NUL and allowed, and no test would fail. Old and new hooks both deny it today (probed).
   - **Fix:** one assertion in `guard-equiv.test.sh` building that payload with `printf`, deny in both modes; raise the `guard-equiv` floor in `floors.conf` and `floors.test.sh`; earn it with one mutation.
   - **If we skip it:** a later tidy-up can cut input short with every suite green; the host sends no raw NUL, so exposure is small.
   - **Route:** RED

On the orchestrator's two concerns: `read -d ''` is linear (225 ms at 200 kB) and needs no change once finding 2 is fixed. The superset argument held on 77 of 78 probe payloads (`>|`, `&>`, here-strings, `git -C . rm`, `env`/`xargs`/`command`/`busybox` forms, split names, escaped and duplicated keys); the one exception is finding 1. The preamble matched `$(cat)` byte for byte on nine inputs including CRLF, NUL and 0x01/0x7f/0xff. Not checked: bash 3.2, Linux, any awk other than gawk.

Verdict: fix 1 first.

**Orchestrator, on the routes.** Reproduced finding 1 in the reviewer's fixture (`sed --=x src/main.ts`: on allow, off deny; `sed -i` denied both ways). `classify.sh` calls every path the three fixes name `harness`, which the lock permits in RED, GREEN and GATES, so each label stands as written.

Round 2, 2026-11-29. A fresh `lead-po` on the DIFF-REVIEW row, planned
`fable`, resolved Fable 5.2 (`claude-fable-5-2`), no override seen. It ran
alongside the second self-test, changed no file and ran no suite. Report,
condensed by the orchestrator:

What this change does: Since round 1, the fast path's in-place `sed` test also catches `--=`, the trailing-newline trim tests only the last character, and `guard-equiv.test.sh` gained payload 68 (`sed --=x src/main.ts`) and one assertion that a raw NUL in the input does not cut the command off. The golden is now always captured with the fast path switched off.

- **Finding 1: fixed as described.** Round 1's three commands and 63 more (quote-, backslash- and escape-split spellings of `--=`, prefixes through `xargs`, `command`, `busybox`, `;`, pipes) judged both ways in RED: 66 payloads, 0 differ.
- **Finding 2: fixed as described.** Hook lines 66-75 compared with `$(cat)` on 21 inputs (CRLF, `\r\r\n`, `\n\r`, NULs, 0xff, UTF-8): 0 differ. Read plus trim at 200 kB: 347-415 ms, against 848 ms for the trim alone in round 1.
- **Finding 3: fixed as described.** R-2 compares the whole value `1 deny deny`; its mutation goes to `1 allow allow`. Floors add up: 5 + 68 + 138 + 25 + 3 + 3 + 1 = 243.

**Nice to have:**

1. **Contract C-3 still states the old regex** (`docs/backlog/stories/HARNESS-128.md`, C-3 rule 3 and the first superset bullet)
   - **Problem:** code and test mirror use `-[A-Za-z]*i|--=`; C-3 says `-[A-Za-z]*i` and repeats the claim round 1 disproved. The code is protected by payload 68; only the record is wrong.
   - **Fix:** in the story only, both places to `-[A-Za-z]*i|--=` with half a line pointing at R-1. No AC changes (AC-4 names "in-place `sed`", not a regex), so no `## Amendments` entry. The edit was refused by the tool permission check, so it needs the user to allow or make it.
   - **If we skip it:** the Contract contradicts its own code; the handoff's return-to-RED note already says to read C-3 with the correction.
   - **Route:** GATES

Outside this diff: `sed -\<newline>i s/a/b/ src/main.ts` and `s\<newline>ed -i ...` are allowed in both modes; the claim holds, the parser may have a gap, a separate story if wanted. Not checked: bash 3.2, Linux, any awk but gawk. Payload 68's golden is a deny only where awk's `index("in-place", "")` is 1; where it is 0, payload 68's AC-3 and C-5 assertions fail in both modes, and CI on Linux is the first place that would show.

Verdict: Ship.

**Orchestrator.** Finding 1's fix is a `docs` edit to this story; held for the user, who was asked. The awk point is unverified here: CI's `ubuntu-latest` awk is mawk (HARNESS-025, recorded in `gates.test.sh`), and no mawk is available on this machine. The PR's CI run is the evidence; if payload 68 fails there, this story goes back to RED.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-11-29T07:07:42Z
    commit: e40668e (working tree had uncommitted changes)
    tree:   79112bf24563f671bfd68cfafb7c99e95c5a4c22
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
copies only; no story was made active anywhere).

- Process counts, today's guard against the audit's second prototype, by
  the suite's instrument: the table in `## Context`. With `cwd` in the input
  every count was the same.
- 44 payloads judged by today's guard and by the prototype, comparing
  stdout and the decline log. 42 agreed. Two did not:
  1. `{"command":"rm src/main.ts","tool_name":"Bash","tool_input":{"description":"x"}}`:
     today DENY, prototype allow. The prototype scans only the text after
     `"tool_input"`, and `json_get_string` reads the first `"command"`
     anywhere. The host does not send this shape; C-3 rule 2 closes it
     anyway.
  2. A vertical tab between `"tool_name"` and its colon: today allow (the
     awk pattern accepts space, tab, CR and LF only, so no tool name is
     found), prototype DENY (it used `[[:space:]]`). Stricter, but a
     difference; C-2 pins the four characters.
- A JSON unicode escape decodes to a space in `json_get_string`, so a
  redirect whose `>` is written as the escape `u003e` is allowed by today's
  guard. Known limit, unchanged (Out of scope).
- The audit's "16 process creations for `git status`" counts forks; the
  instrument counts 8 programs. Both fall to 0.

**Planning.** Planned by a `lead-po` dispatch on `fable`, resolved
`claude-fable-5-2`, 2026-11-25; no override. HK-6 and HK-7 were offered to
this story "if they fit one cycle" and are left out (Out of scope).

- **Open at REVIEW (2026-11-29):** payload 68's golden deny depends on awk's `index("in-place", "")` being 1 (gawk 5.4.1 here). CI's `ubuntu-latest` awk is mawk (HARNESS-025); not verifiable on this machine. If the PR's guard-equiv job fails on payload 68, the story returns to RED. Also seen by the round 2 review, outside this story: `sed -\<newline>i ...` and `s\<newline>ed -i ...` are allowed in both modes, a possible parser gap for a later story.
- **Merged 2026-11-29** as PR #218 (merge commit bae1204). CI on the PR: boundaries passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46242254194), gates passed (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/46242254237); payload 68 held on CI, so the awk question above is closed.
