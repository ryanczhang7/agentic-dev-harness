---
id: HARNESS-169
title: A NUL anywhere in a subagent meta is a doubt for the Stop hook
slug: a-nul-anywhere-in-a-subagent-meta-is-a-d
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-169-a-nul-anywhere-in-a-subagent-meta-is-a-d
depends_on: [HARNESS-160]      # true ordering: HARNESS-160 built developer_still_running and the AC-3 block this story extends; its diff review round 2 left the two findings this story closes
touches: [.claude/hooks/gate-reminder.sh, .claude/tests/gate-reminder.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the gate-reminder suite, which CI runs in full on the PR
---

## Context

HARNESS-160 taught the Stop hook to say, rather than block, while a fresh
`feature-developer` of this session is still running in GREEN. The function
that reads that signal, `developer_still_running` in
`.claude/hooks/gate-reminder.sh`, reads each `agent-*.meta.json` and must
treat any doubt about the meta as "not running", which blocks. HARNESS-160's
diff review round 2 ended `Verdict: Ship.` with two findings left open for a
follow-up (`docs/backlog/stories/HARNESS-160.md`, `## Diff review`, Round 2,
and the last bullet of its `## Notes`). This story closes both.

1. **A doubt nothing pins.** Today's read is

       { IFS= read -r meta; IFS= read -r -d '' extra && extra+=x; } < "$m" 2>/dev/null

   and `&& extra+=x` is what makes a NUL after the first line a doubt: the
   second read stops at the NUL with status 0 and whatever it stored may be
   empty. With `&& extra+=x` deleted the suite stays `166 passed, 0 failed`,
   and a meta of the valid line, LF, NUL, `"finished":true}` is said.
2. **A doubt the hook does not have.** Bash drops a NUL from what `read`
   stores, so a NUL on the meta's FIRST line vanishes: the valid line
   followed by one NUL and no newline is said, and so is the valid line with
   a NUL inside it. Decided when this story was cut (2026-12-09): fix the
   code, do not narrow the comment. The meta is read whole with one
   `read -r -d ''`, whose zero status means it stopped at a NUL, and is then
   split at the first newline.

Both were reproduced at PLANNED on inputs written for this story, outside
the suite and without the hook, on bash 5.3.15 (Git Bash, Windows). The old
read, the old read without `&& extra+=x`, and the read of Contract C-2:

    file                    old    old, no +=x   C-2
    valid                   said   said          said
    valid LF NUL text       doubt  said          doubt   (AC-1)
    valid NUL               said   said          doubt   (AC-2)
    NUL before closing }    said   said          doubt   (AC-3)
    valid CRLF              said   said          said
    valid LF {...}          doubt  doubt         doubt   (HARNESS-160 R-2)
    valid LF LF text        doubt  doubt         doubt   (HARNESS-160 R-2)
    empty file              doubt  doubt         doubt
    a directory             doubt  doubt         doubt

No real meta holds a NUL: the runtime writes one line of JSON of about 300
bytes. The hook is correct on every meta seen so far. What this story buys
is that "any doubt blocks" is true of a NUL wherever it sits, and that the
line which makes it true cannot be edited away with the suite still green.

**The required gate that would fail if this broke:** none is configured in
this repository (`required_gates: []`). The artifact is judged by the
`gate-reminder` suite, `bash .claude/tests/gate-reminder.test.sh`, which CI
runs in full on the PR, and by its floor in `.claude/tests/floors.conf`.

## Acceptance criteria

In each criterion "the state of HARNESS-160's AC-2" is: a story in GREEN,
the gate stamp older than the phase, no `run.lock`, and one
`agent-<id>.meta.json` / `agent-<id>.jsonl` pair whose transcript was
modified 30 seconds ago and begun after the story entered GREEN. "The valid
line" is the meta `h160_meta feature-developer no` prints: one line of JSON,
`"agentType":"feature-developer"`, no `"finished"`. "Blocks as today" is the
whole line `{"decision":"block","reason":"The last gate run for story T-1
happened before the story entered GREEN, ..."}`, byte for byte; "is said" is
HARNESS-160 AC-2's whole `{"continue":true,"systemMessage":...}` line. Every
case runs the real hook.

- **AC-1 (a NUL after the first line is a doubt, and a test says so)** —
  Given the state of HARNESS-160's AC-2 where the meta file holds the valid
  line, one LF, one NUL byte, then `"finished":true}`, when the hook runs,
  then it blocks as today. *Control:* the same fixture with the meta
  rewritten as the valid line alone is said. This passes against the code
  as it is; it is earned by DV-1, which deletes `&& extra+=x` and must turn
  exactly this assertion red.
- **AC-2 (a NUL ending the first line is a doubt)** — Given that state where
  the meta file holds the valid line followed by one NUL byte and no
  newline, when the hook runs, then it blocks as today. *Control:* the same
  fixture with the meta rewritten as the valid line alone is said. Against
  the code as it is, the hook says: this is the defect, reproduced.
- **AC-3 (a NUL inside the first line is a doubt)** — Given that state where
  the meta file holds the valid line with one NUL byte inserted immediately
  before its closing `}`, and no newline, when the hook runs, then it blocks
  as today. *Control:* the same fixture with the meta rewritten as the valid
  line alone is said. Against the code as it is, the hook says.
- **AC-4 (nothing else moves)** — Given the `gate-reminder` suite as it
  stands on `main` (166 assertions), when the suite runs after this story,
  then every one of those assertions still runs and passes, unchanged in
  name and in what it compares, the suite executes 172, and
  `.claude/tests/floors.conf` and the COUNTS list of
  `.claude/tests/floors.test.sh` both say 172 for `gate-reminder`. That
  includes HARNESS-160's AC-6 cost assertions, which count the processes a
  stop starts. *Control:* DV-3, which removes the rest-of-file check from
  the new read and must turn the two HARNESS-160 R-2 doubts red.

## Contract

**Writes:** `.claude/hooks/gate-reminder.sh`, `.claude/tests/gate-reminder.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen once the story
leaves PLANNED; this section is not.

**C-1. Who writes what.** All five paths classify as `harness`, so the phase
lock permits each in every phase; the split is by role.

- RED (`test-developer`): `.claude/tests/gate-reminder.test.sh`,
  `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`. **The floor
  raise is RED's work**, in the same commit as the assertions it counts.
- GREEN (`feature-developer`): `.claude/hooks/gate-reminder.sh`,
  `.claude/harness/VERSION`. No test file.

**C-2. The read (GREEN).** In `developer_still_running`, the two reads and
their comment (today lines 130 to 139, from `meta=""; extra=""` to
`meta="${meta%$'\r'}"`) become one read of the whole file and a split. The
shape reproduced at PLANNED, which GREEN may restate but not weaken:

    meta=""; extra=""; all=""
    { IFS= read -r -d '' all && continue; } < "$m" 2>/dev/null
    meta="${all%%$'\n'*}"; extra="${all:${#meta}}"
    extra="${extra//[$'\r\n']/}"
    [ -z "$extra" ] || continue
    meta="${meta%$'\r'}"

What each part means:

- `read -r -d '' all` reads to a NUL or to end of file. **Status 0 means it
  stopped at a NUL: a doubt, wherever in the file the NUL is.** Non-zero is
  the ordinary case, end of file, with the whole content in `all`. A real
  meta has no trailing newline and no NUL, so non-zero is what every real
  meta gives.
- A redirect that fails (the path is a directory, or unreadable) leaves
  `all` empty, and the existing `'{'*'}'` shape test declines it, as today.
- The first line, up to and not including the first LF, is the meta. One
  trailing CR is dropped from it, as today.
- Everything from the first LF on must hold nothing but CR and LF. Anything
  else is a doubt, as today.
- `all` joins the function's `local` list. `extra` may be renamed; DV-3
  names the check by what it does, not by the variable.
- Every line after `meta="${meta%$'\r'}"` is untouched.

**C-3. The comment says what the code does (GREEN).** The five-line comment
above the read is rewritten to describe C-2: the file is read whole; a zero
status is a NUL and a doubt; the first line is the meta; the rest may hold
only CR and LF. It no longer says that `read`'s status "says nothing". The
function's header comment (lines 97 to 120) changes only if a sentence in
it becomes false; "Any doubt is "not running"" stays true.

**C-4. No new process per stop (HARNESS-160 AC-6, kept).** The read uses
shell builtins and parameter expansion only: no `tr`, `od`, `wc`, `cat`,
`head`, no pipeline, no subshell, no command substitution. HARNESS-160's
AC-6 assertions run unchanged and are the test; their bounds are "at most",
so the diff review also reads the new lines for this, by eye.

**C-5. The three fixtures (RED).** Added to
`describe "HARNESS-160 AC-3: any doubt blocks, and each doubt repaired is
said"`, section `# (5) the meta unreadable, or not JSON.`, after the pair
labelled "the second empty, the third not" and before `# (6)`. Each is one
`h160_doubt` and one `h160_repaired`, under a comment naming HARNESS-169.

A bash string cannot hold a NUL, so `h160_pair`'s `printf '%s' "$3"` cannot
write these. Call `h160_pair s160 "$H160_ID" "$(h160_meta feature-developer
no)" "$(h160_first)" 30` first, then overwrite the meta file with `printf`,
the NUL written as `\0` in the FORMAT. Writing the meta does not move the
transcript's clock. A helper of a few lines (`h169_meta <printf format>
[args...]`, writing `$TX/s160/subagents/agent-$H160_ID.meta.json`) is
welcome. With `V="$(h160_meta feature-developer no)"`:

| | bytes of the meta file | `printf` | label (the assertion is `AC-3: <label> blocks`) |
|---|---|---|---|
| AC-1 | V, LF, NUL, `"finished":true}` | `printf '%s\n\0"finished":true}' "$V"` | `(HARNESS-169) a meta whose first line is a complete {...}, then LF, a NUL and text` |
| AC-2 | V, NUL | `printf '%s\0' "$V"` | `(HARNESS-169) a meta that is a complete {...} followed by one NUL and no newline` |
| AC-3 | V without its last `}`, NUL, `}` | `printf '%s\0}' "${V%\}}"` | `(HARNESS-169) a meta with a NUL inside its first line, before the closing brace` |

Each control is `h160_good s160; h160_repaired "<the same label>" "$TP"`.
`h160_good` re-writes the pair 30 s old immediately before the hook runs,
which is what HARNESS-160 R-1 requires of every such fixture. The
assertions compare whole output with `H160_BLOCK_GREEN` and `H160_SAID`,
literals the suite already holds; no needle is introduced.

**That the fixture really holds a NUL is not assumed.** For AC-2 and AC-3
the doubt assertion is red in RED and green after GREEN, and nothing but
the NUL distinguishes the fixture from its control. For AC-1 it is DV-1.

**C-6. The RED shape (mechanical; read these out, then confirm by running).**
Baseline, `main` at 450c997: `gate-reminder: 166 passed, 0 failed`. After
RED's commit, against the unchanged hook: **172 executed, 170 passed, 2
failed**, the two being the AC-2 and AC-3 doubt assertions, each printing
the said line where the block is expected. AC-1's doubt and all three
controls pass on arrival. Nothing is conditional: RED and GREEN execute the
same 172. After GREEN: `172 passed, 0 failed`. The RED line was measured at PLANNED
through the real hook, in a `git archive HEAD` copy holding the six
assertions of C-5 (`## Notes`).

**C-7. The floor (RED).** `.claude/tests/floors.conf` line 49,
`floor | gate-reminder | 166`, becomes 172. The `gate-reminder 166` line in
the COUNTS heredoc of `.claude/tests/floors.test.sh` becomes 172. A dated
comment paragraph goes in `floors.conf` after the `HARNESS-160 R-2`
paragraph, in its style: story id, phase and date, 166 -> 172, the six
assertions (three AC-3 doubts, each with its control), that no existing
assertion was added, removed or changed, the measured RED line of C-6, and
"No other floor moves." 172 is 166 plus the six of C-5; if RED adds or drops
an assertion, the number follows the count and RED says so here.

**C-8. VERSION (GREEN).** `.claude/harness/VERSION` on `main` holds
`168 (2026-12-09)`. This story bumps it past whatever `main` holds when the
PR opens: `169 (<the date of the bump>)` today. If `main` has moved to 169
or later by then, take the next free number after merging `main` in.

**C-9. The oracle partition.** Every criterion is **mechanical**: a byte
sequence in, one of two whole literal lines out. Nothing to invent and
nothing to calibrate. The numbers (166, 172, 170/2) are **settled**: read
them out of C-6 and confirm by running.

**C-10. Signatures.** No function is added to or removed from the hook, and
none changes its name, arguments or exit status. `developer_still_running`
keeps its one call site in `block()`. No caller list is owed.

**C-11. Test-only dependencies.** None.

## Deferred verifications

Three entries. `rules.md`, "Mutation work per story", requires two of them:
DV-1 earns the one test this story writes against code that already exists,
and DV-2 is the "defect put back" for the story's central claim. DV-3 is one
more, and the reason is written in it. Each runs through
`scripts/mutate.sh` against the one suite that holds its assertions, with
the narrow command `bash .claude/tests/gate-reminder.test.sh`; never the
full self-test per mutation. The predictions below were measured at PLANNED through the real hook, in
`git archive HEAD` copies outside the worktree holding the six assertions
of C-5 and, for DV-2 and DV-3, the read of C-2 as written (`## Notes`). They
are still predictions: the count each owner measures on the story's own
tree is the evidence, and a count that differs is a finding to report, not
to explain away.

**DV-1. AC-1's test, earned against the OLD code.** AC-1's doubt assertion
passes on arrival: the hook already blocks that meta. With `&& extra+=x`
deleted from the old read, that assertion **must** fail, printing the said
line where the block is expected, and no other assertion may change. It can
only run before GREEN, because GREEN removes the line it mutates. **Owner:
RED.** After RED's assertions are written:

`bash scripts/mutate.sh .claude/hooks/gate-reminder.sh 's/ && extra+=x; }/; }/' -- bash .claude/tests/gate-reminder.test.sh`

The expression matches exactly one line of the hook at 450c997. Predicted:
`169 passed, 3 failed` of 172: AC-1's doubt, newly red, and the AC-2 and
AC-3 doubts, red already in RED (C-6). Paste the three `FAIL` lines, the
summary line and `mutate.sh`'s restore line here, as an indented block.

*Run by RED (test-developer), 2026-12-09, Windows host, local, on this
story's tree with the six assertions of C-5 in place, the suite run alone.
Measured as predicted: `169 passed, 3 failed`, AC-1's doubt newly red, no
other assertion changed. `bash scripts/mutate.sh --check` afterwards: clean.*

    === mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/ && extra+=x; }/; }/) ===
      136 -     { IFS= read -r meta; IFS= read -r -d '' extra && extra+=x; } < "$m" 2>/dev/null
      136 +     { IFS= read -r meta; IFS= read -r -d '' extra; } < "$m" 2>/dev/null
    === mutate: running bash .claude/tests/gate-reminder.test.sh ===
        FAIL AC-3: (HARNESS-169) a meta whose first line is a complete {...}, then LF, a NUL and text blocks
        FAIL AC-3: (HARNESS-169) a meta that is a complete {...} followed by one NUL and no newline blocks
        FAIL AC-3: (HARNESS-169) a meta with a NUL inside its first line, before the closing brace blocks
    gate-reminder: 169 passed, 3 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-169/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T172839Z.103.bak) ===
    $ bash scripts/mutate.sh --check
    mutate: no stranded mutation; nothing of a previous run is in the tree.

**DV-2. The defect put back: a NUL stops being a doubt in the NEW code.**
With the zero status of the whole-file read no longer a doubt (the
`&& continue` of C-2 removed, the read kept), the hook **must** say where
it has to block. RED cannot run this: the line does not exist until GREEN.
**Owner: GREEN**, after its implementation passes and before its closing
gate run; `mutate.sh` restores the file and proves it, so the tree the
gates judge is the unmutated one. For C-2 as written:

`bash scripts/mutate.sh .claude/hooks/gate-reminder.sh "s/ all && continue; }/ all; }/" -- bash .claude/tests/gate-reminder.test.sh`

If GREEN restated the line, the expression follows it and the mutation is
the same one. Predicted: `170 passed, 2 failed` of 172, the two being the
**AC-1** and **AC-2** doubts. That is also the evidence that AC-1's test,
earned in RED against a line GREEN deletes, is still pinned by the new
code: there, the status is what stops LF-NUL-text. **AC-3's doubt is
predicted to stay green under this mutation**, and that is not a vacuous
test: the read stops at the NUL, so the meta is the valid line without its
closing `}` and the existing `'{'*'}'` test declines it. AC-3 is red
against the old code, which is where it was watched to fail (C-6). Paste
the `FAIL` lines, the summary line and the restore line.

*Run by GREEN (feature-developer), 2026-12-09, Windows host, local, on this
story's tree with C-2's read in place (written as C-2 gives it, so the
expression ran unchanged), the suite run alone. Measured as predicted:
`170 passed, 2 failed`, the AC-1 and AC-2 doubts; AC-3's doubt stayed
green.*

    === mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/ all && continue; }/ all; }/) ===
      136 -     { IFS= read -r -d '' all && continue; } < "$m" 2>/dev/null
      136 +     { IFS= read -r -d '' all; } < "$m" 2>/dev/null
    === mutate: running bash .claude/tests/gate-reminder.test.sh ===
        FAIL AC-3: (HARNESS-169) a meta whose first line is a complete {...}, then LF, a NUL and text blocks
        FAIL AC-3: (HARNESS-169) a meta that is a complete {...} followed by one NUL and no newline blocks
    gate-reminder: 170 passed, 2 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-169/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T173456Z.16020.bak) ===

**DV-3. The rest-of-file check, rewritten, is still pinned.** One mutation
beyond the required two. GREEN rewrites the lines that two HARNESS-160 R-2
assertions pin (a complete first line with a non-empty second line; the
same with an empty second line and text on the third). Those were earned
against the two-read form, which this story deletes, so the evidence that
earned them describes code that no longer exists. With the check that the
rest of the file holds only CR and LF removed from the new read (in C-2,
the line `[ -z "$extra" ] || continue`), those two assertions **must** fail.
RED cannot run it, for DV-2's reason. **Owner: GREEN**, with DV-2. For C-2
as written:

`bash scripts/mutate.sh .claude/hooks/gate-reminder.sh 's/^    \[ -z "\$extra" \] || continue$/    :/' -- bash .claude/tests/gate-reminder.test.sh`

Predicted: `170 passed, 2 failed` of 172, exactly the two R-2 doubts,
"(C-5) a meta whose first line is a complete {...} and whose second line is
not empty" and "(C-5) a meta whose first line is a complete {...}, the
second empty, the third not". "a meta of more than one line" stays green
(its first line has no closing brace), and so does AC-1's doubt (the status
stops it: DV-2). Paste the `FAIL` lines, the summary line and the restore
line.

*Run by GREEN (feature-developer), 2026-12-09, Windows host, local, on this
story's tree with C-2's read in place (written as C-2 gives it, so the
expression ran unchanged), the suite run alone. Measured as predicted:
`170 passed, 2 failed`, exactly the two R-2 doubts.*

    === mutate: .claude/hooks/gate-reminder.sh (1 line(s) changed by s/^    \[ -z "\$extra" \] || continue$/    :/) ===
      139 -     [ -z "$extra" ] || continue
      139 +     :
    === mutate: running bash .claude/tests/gate-reminder.test.sh ===
        FAIL AC-3: (C-5) a meta whose first line is a complete {...} and whose second line is not empty blocks
        FAIL AC-3: (C-5) a meta whose first line is a complete {...}, the second empty, the third not blocks
    gate-reminder: 170 passed, 2 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/adh-HARNESS-169/.claude/state/mutations/.claude_hooks_gate-reminder.sh.20261209T173741Z.27447.bak) ===
    $ bash scripts/mutate.sh --check
    mutate: no stranded mutation; nothing of a previous run is in the tree.

Not owed, and not to be added: earning the three controls (each is the
already-earned `H160_SAID` case of HARNESS-160 AC-2), re-running
HARNESS-160's DV-1 to DV-3, or a mutation per remaining AC-3 doubt. Those
are `/audit-mutations` work.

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

Planned by `bash scripts/plan.sh write HARNESS-169` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override was stated in its brief. It created the story, wrote Context, the criteria, the Contract, the deferred verifications and Out of scope, measured C-6 and the three DV predictions in copies outside the worktree, and ran `plan.sh write`.
- RED (2026-12-09): `test-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. Wrote C-5's six assertions, the floor raise to 172, DV-1 (169/3, as predicted), Test plan and Handoff. Its test-command record went stale when it then wrote the story and floors comment; the orchestrator re-ran `bash .claude/tests/gate-reminder.test.sh` directly on the final RED tree (see `## Notes`).
- GREEN (2026-12-09): `feature-developer`, planned on `opus`, resolved Opus 5.5 (`claude-opus-5-5`), as the dispatch reports; no override. C-2 as written, 172/0, DV-2 and DV-3 as predicted, full gate run recorded.
- DIFF-REVIEW (2026-12-09): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. Round 1, `Verdict: Ship.`

## Out of scope

- **Any other change to `gate-reminder.sh`.** The transcript's first-record
  read, the timestamp tests, the `stat`, the block texts, the said message
  and every other function stay as they are.
- **Any other hook.** `phase-guard.sh`, `inject-state` and the rest are not
  touched.
- **The meta format.** No new key is read and no existing test of the meta's
  content (`agentType`, `"finished"`, `description`) changes.
- **The slowness on a very large meta.** Diff review round 2 measured 3 MB of
  newlines after the first line at 11 minutes on a loaded host. A real meta
  is about 300 bytes on one line. This story does not bound the file's size
  or make the read faster, and must not start a process to do so (C-4).
- **Linux bash, and a real Stop input.** Round 2 listed both as not checked.
  CI runs the suite on Linux, which is the check this story gets; nothing is
  added for either.
- **Existing assertions.** None is renamed, reworded, re-ordered or removed.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

All six are integration tests through the real hook, in
`.claude/tests/gate-reminder.test.sh`, inside `describe "HARNESS-160 AC-3:
any doubt blocks, and each doubt repaired is said"`, section `# (5)`, after
the pair "the second empty, the third not" and before `# (6)` (C-5). Each
compares the hook's whole output with an existing literal (`H160_BLOCK_GREEN`
for a doubt, `H160_SAID` for a control); no new needle. A helper
`h169_meta <printf format> [args...]` writes the valid 30 s pair with
`h160_pair`, then overwrites only the meta with `printf`, the NUL as `\0` in
the format. `H169_V` is `$(h160_meta feature-developer no)`.

| Assertion | Meta bytes | AC | RED |
|---|---|---|---|
| `AC-3: (HARNESS-169) a meta whose first line is a complete {...}, then LF, a NUL and text blocks` | V, LF, NUL, `"finished":true}` | AC-1 | green on arrival; earned by DV-1 |
| `AC-3 control: ... then LF, a NUL and text, repaired, is said` | V | AC-1 control | green |
| `AC-3: (HARNESS-169) a meta that is a complete {...} followed by one NUL and no newline blocks` | V, NUL | AC-2 | **red** |
| `AC-3 control: ... followed by one NUL and no newline, repaired, is said` | V | AC-2 control | green |
| `AC-3: (HARNESS-169) a meta with a NUL inside its first line, before the closing brace blocks` | V minus `}`, NUL, `}` | AC-3 | **red** |
| `AC-3 control: ... before the closing brace, repaired, is said` | V | AC-3 control | green |

AC-4: the 166 existing assertions are untouched (diff adds lines only); the
floor goes to 172 in `floors.conf` line 49 and in `floors.test.sh`'s COUNTS
heredoc, with a dated paragraph at the end of `floors.conf` (C-7). The fixture
bytes were checked outside the suite with `od -c` on a stand-in V
(`{"a":1}`): `{"a":1}\n\0"finished":true}`, `{"a":1}\0`, `{"a":1\0}`.

## Handoff: RED -> GREEN

**Command:** `bash .claude/tests/gate-reminder.test.sh` (run it alone; see
the note at the end).

**Measured in RED** (Windows host, local, the suite run alone, against the
unchanged hook), via `bash scripts/attest.sh --`:

- `last: gate-reminder: 170 passed, 2 failed` - log
  `.claude/state/attest-logs/20261209T172535Z.71416.log`. Exactly C-6.
- `last: floors: 9 passed, 0 failed` - log
  `.claude/state/attest-logs/20261209T172723Z.61.log`.
- `last: All required gates passed (0 ran, 5 unconfigured, 0 known).` - log
  `.claude/state/attest-logs/20261209T172732Z.58.log` (`gates.sh --fast`).
  This repository's project.conf is not bootstrapped, so no gate ran; nothing
  in it judges the suite differently from the test command. The suite's other
  judge is `selftest.sh` (the same command). `check-sigpipe.sh` and
  `check-grep-count.sh` over the tree: 0 findings each.

**Verbatim failure (from the log):**

    HARNESS-160 AC-3: any doubt blocks, and each doubt repaired is said
      FAIL AC-3: (HARNESS-169) a meta that is a complete {...} followed by one NUL and no newline blocks
           expected: {"decision":"block","reason":"The last gate run for story T-1 happened before the story entered GREEN, so nothing has judged the code this phase produced. Run the gates:\n\n  bash scripts/gates.sh                             in GATES: the full run, recorded in the story\n  bash scripts/attest.sh -- bash scripts/gates.sh   in GREEN: the one full run that closes it"}
           actual:   {"continue":true,"systemMessage":"The last gate run for story T-1 happened before the story entered GREEN, so nothing has judged the code this phase produced. Run the gates:\n\n  bash scripts/gates.sh                             in GATES: the full run, recorded in the story\n  bash scripts/attest.sh -- bash scripts/gates.sh   in GREEN: the one full run that closes it\n\nSaid rather than enforced: feature-developer a1b2c3d4e5f6a7b8c (T-1 GREEN: make the tests pass) is still running in this session, launched after story T-1 entered GREEN, and the record of its closing gate run lands in the story when it ends."}
      FAIL AC-3: (HARNESS-169) a meta with a NUL inside its first line, before the closing brace blocks
           expected: {"decision":"block",...same block line...}
           actual:   {"continue":true,"systemMessage":...same said line...}
    gate-reminder: 170 passed, 2 failed

**Why it is the right failure.** Both reds print the whole said line where
the whole block line is expected - the defect itself: today's
`IFS= read -r meta` drops the NUL silently (bash cannot hold it) and, with no
LF in the file, the second read finds nothing, so the meta reads as the valid
line and the developer as running. Each red's control, the same pair with the
meta rewritten as V alone, passes, so nothing but the NUL distinguishes the
fixture from a said case. Not an error, not a timeout, not a fixture fault.

**Files touched:** `.claude/tests/gate-reminder.test.sh` (helper + six
assertions), `.claude/tests/floors.conf` (line 49 166 -> 172; paragraph at
end), `.claude/tests/floors.test.sh` (COUNTS `gate-reminder 172`), this
story (DV-1 result, Test plan, Handoff). Hook and VERSION untouched.

**Shape pinned.** No function, name or signature: the tests drive the hook
as a process with a Stop input and compare its whole stdout. What they pin is
behaviour: any NUL anywhere in `agent-<id>.meta.json` makes that meta "not
running" (block). What they do NOT pin: the exact form of the read (C-2's is
the planned shape; C-4 forbids a new process), variable names, the comment
wording (C-3).

**Passed on arrival:** the AC-1 doubt and all three controls. AC-1's doubt
is earned by DV-1 (above, in `## Deferred verifications`): deleting
`&& extra+=x` turned exactly it red, 169/3. The controls are the
already-earned `H160_SAID` case of HARNESS-160 AC-2 (not owed, per DV block).

**Controls - expected values** (all ran in RED, unlike an import-failing
suite: the hook exists, so these are measured, not claimed):

| Case | Expected | Measured in RED (old hook) | Predicted after GREEN |
|---|---|---|---|
| AC-1 doubt | block | block (pass) | block |
| AC-2 doubt | block | **said (fail)** | block |
| AC-3 doubt | block | **said (fail)** | block |
| each of 3 controls | said | said (pass) | said |
| DV-1 (old hook, `&& extra+=x` deleted) | 169/3, AC-1 newly red | 169/3, the three HARNESS-169 doubts | n/a: the line is gone after GREEN |

**Declined to GREEN, in these words: RED cannot run DV-2 or DV-3**, because
each mutates a line of C-2's new read that does not exist until GREEN writes
it. Predictions (from PLANNED, not re-measured by RED):

- **DV-2** (`s/ all && continue; }/ all; }/`): `170 passed, 2 failed`, the
  AC-1 and AC-2 doubts; AC-3's doubt stays green (the read stops at the NUL,
  the meta loses its `}` and the `'{'*'}'` test declines it).
- **DV-3** (`s/^    \[ -z "\$extra" \] || continue$/    :/`):
  `170 passed, 2 failed`, the two HARNESS-160 R-2 doubts "(C-5) ... second
  line is not empty" and "(C-5) ... the second empty, the third not".

**After GREEN:** `gate-reminder: 172 passed, 0 failed`.

**Notes for GREEN.** The suite takes about 96 s locally. Run it alone: the
PLANNED note says an unrelated HARNESS-134 R-1 GATES case sometimes failed
when several gate-reminder runs ran at once on this host. RED's run was
alone and did not see it. If the expression for DV-2/DV-3 does not match
your restated line, `mutate.sh` refuses a no-op; follow the line, keep the
mutation the same one.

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

## Diff review

### Round 1 (2026-12-09, fresh `lead-po` on the DIFF-REVIEW row; ran as Fable 5.2, `claude-fable-5-2`; reviewed `git diff origin/main...HEAD` at 77fe01a, base b8d6f18, which is also the remote's `main` today)

What this change does: The Stop hook decides whether a GREEN developer is
still running by reading a small file the runtime writes for each subagent
(its "meta"). It used to read that file in two steps, and a NUL byte on the
first line was silently dropped, so a damaged file could pass as a good one.
Now the file is read once, whole: a NUL anywhere means "in doubt", and the
hook blocks as it did before. Six assertions and the suite's floor (166 to
172) go with it, and the release number moves to 169.

What I checked, by running, in `git archive HEAD` copies and scratch files
outside the worktree:

- **Old read against new read, 33 byte sequences, four locales** (`LC_ALL`
  unset, `C`, `C.UTF-8`, `en_US.UTF-8`; bash 5.3.15). The two reads were
  lifted out as written and their verdict and the meta they keep compared
  byte for byte. 30 agree in every locale: the valid line alone, with LF,
  CRLF, a lone CR, several LFs, CRLF CRLF, LF CR; text after one or two
  blank lines; a space or a tab after the LF; an empty file; a lone LF; a
  leading LF or CRLF; CR CR LF; LF NUL; LF NUL text; a description with
  two-, three-byte and symbol characters; invalid UTF-8 (`\xff\xfe`, a cut
  `\xc3`, a cut `\xe6\x97`) inside the line, after it, and before an LF;
  `\x01` and `\x7f`. Exactly 3 differ, and they are the story's three: a NUL
  ending the first line, a NUL before the closing brace, and a NUL as the
  very first byte. All three were "said" and are now a doubt. A directory as
  the path is a doubt under both.
- **Locale and `${#meta}` / `${all:${#meta}}`.** Length and offset are both
  counted in the same unit by the same shell, so they agree with each other
  in every locale tried, including on invalid bytes; no case split a
  character or left a stray byte in the rest.
- **The real files.** 2457 real `agent-*.meta.json` files under this
  machine's `~/.claude/projects`: old and new agree on every one, none is a
  doubt under the new read, the longest is 352 characters.
- **`continue` inside the redirected group.** 1500 files holding a NUL in one
  loop: every one skipped, 5 descriptors open afterwards, none leaked.
- **No new process per stop (HARNESS-160 AC-6, C-4).** Read by eye: the new
  lines are `read`, `continue` and parameter expansion; no command
  substitution, pipeline or subshell. The AC-6 cost assertions pass
  unchanged.
- **The suite, once, in the copy:** `gate-reminder: 172 passed, 0 failed`
  (1 m 33 s). The test diff is 22 added lines and no changed one, so the 166
  earlier assertions are as they were; both floors files say 172.
- **The new assertions against their names.** Each fixture's bytes are what
  its label says (C-5's table), each compares the whole output line with a
  literal the suite already held, and each control re-writes the good pair
  first. DV-1, DV-2 and DV-3 in `## Deferred verifications` show the doubts
  go red when the behaviour they name is taken away. The said cases for a
  trailing LF and for CRLF (HARNESS-160, lines 814 and 817 of the suite) pin
  the split and the dropped CR.
- **Size.** A 600 KB single-line meta takes 2.5 s to read the new way against
  0.4 s the old way. Not a finding at the load this repository has: the
  runtime's metas are a few hundred bytes.

**Nice to have:**

1. **Two initialisations nothing reads** (`.claude/hooks/gate-reminder.sh:130`)
   - **What this is:** The line `meta=""; extra=""; all=""` at the top of the
     loop over meta files.
   - **Problem:** `meta` and `extra` are both assigned on line 137 on every
     path that goes on to use them, so only `all=""` does anything (it covers
     a redirect that fails). Case: any meta file at all; delete the two and
     no output changes.
   - **Fix:** Shorten the line to `all=""`, in
     `.claude/hooks/gate-reminder.sh`. C-2 gives the longer form, so this is
     a restatement the contract allows, not a correction.
   - **If we skip it:** Nothing breaks. Two assignments per meta file that a
     reader has to work out are unused.
   - **Route:** GATES

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-09T17:40:42Z
    commit: 9307980 (working tree had uncommitted changes)
    tree:   e8759c94fab38b6fc0c52f05dbd7e61645bb2ca1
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

- **PLANNED (2026-12-09): both findings reproduced before the criteria were
  written, and the contract's numbers measured through the real hook.** The
  six assertions of C-5 were added to `git archive HEAD` copies (450c997)
  outside the worktree and `bash .claude/tests/gate-reminder.test.sh` run in
  each; nothing in the worktree but this file was written. Bash 5.3.15, Git
  Bash, Windows.

  | copy | hook | result | red |
  |---|---|---|---|
  | 1, run alone | as on `main` | 170 passed, 2 failed | the AC-2 and AC-3 doubts |
  | 2, run alone | the read of C-2 | 172 passed, 0 failed | none |
  | 3 | `main`, `&& extra+=x` deleted (DV-1) | the AC-1, AC-2 and AC-3 doubts red | plus one, below |
  | 4 | C-2, `&& continue` removed (DV-2) | the AC-1 and AC-2 doubts red; AC-3 green | plus one, below |
  | 5 | C-2, the rest-of-file check removed (DV-3) | the two HARNESS-160 R-2 doubts red | plus one, below |

  Copies 2 to 5 were first run four at once. Each of those four runs showed
  one more failure, in the HARNESS-134 R-1 GATES cases (`warns: R-1: GATES,
  a matching full run made before the phase change that was BLOCKED` in
  three, `R-1: and the BLOCKED note is said as it is today, not hidden by
  the stamp standing` in one), which blocked with the "before the story
  entered GATES" text. Copy 2 run again alone gave `172 passed, 0 failed`,
  and copy 1, run alone, did not show it. Cause not established; it was not
  investigated. `developer_still_running` is not reached in GATES. If RED
  or GREEN sees it on a solo run, that is a finding to report against the
  suite, not something this story's change explains.
- **Two places where the planning brief's expectation did not survive the
  reproduction, and what the story says instead.** (1) Removing the status
  test from the new read (DV-2) turns the AC-1 and AC-2 doubts red, not AC-2
  and AC-3: with the NUL before the closing brace the read stops there and
  the brace test declines what is left, so AC-3 holds by two mechanisms in
  the new code. AC-3 is still red against today's code, which is where it
  is watched to fail. (2) Under the new read, AC-1's fixture is stopped by
  the status, not by the rest-of-file check, so DV-2 is what shows AC-1's
  test is still pinned after GREEN; DV-3, the mutation of the rest-of-file
  check, shows instead that the two HARNESS-160 R-2 doubts still pin the
  lines GREEN rewrites.
- **Before `phase.sh set HARNESS-169 RED`:** this worktree was cut at
  450c997, where the committed `HARNESS-160.md` says `phase: REVIEW`.
  `origin/main` is at b8d6f18, the DONE commit. `depends_on: [HARNESS-160]`
  makes `phase.sh set` refuse until the branch holds that commit.

- RED verification (2026-12-09, orchestrator): `attest.sh check` on the test command said `stale` (the dispatch wrote the story and the floors comment after its run), so the orchestrator ran `bash .claude/tests/gate-reminder.test.sh` directly on the final RED tree: `gate-reminder: 170 passed, 2 failed`, the two being the AC-2 and AC-3 doubts, as C-6 predicts. `--fast` was fresh: 0 gates ran, 5 unconfigured (this repository has no configured gates; the suite is judged by `selftest.sh`).

- GREEN (2026-12-09, feature-developer, resolved model claude-opus-5-5): the hook's read is C-2 as written, the comment rewritten per C-3, `all` added to the `local` list; builtins and parameter expansion only (C-4). VERSION 168 -> 169 (C-8). The test command, alone, via `attest.sh`: `gate-reminder: 172 passed, 0 failed` (log `.claude/state/attest-logs/20261209T173311Z.3602.log`); `floors: 9 passed, 0 failed` (log `.claude/state/attest-logs/20261209T173447Z.15138.log`). Controls confirmed against the shipped hook: the three HARNESS-169 doubts block and the three controls are said (all six among the 172 passed; the suite prints only failures), matching the handoff's "Predicted after GREEN" column with no divergence. The HARNESS-134 R-1 GATES flake did not appear on the solo runs. DV-2 and DV-3 measured as predicted, results under `## Deferred verifications`. No gate added or changed, so no `## Gate probes` entry.
- GATES (2026-12-09): GREEN's full gate run stands (`attest.sh check` fresh on tree ac32a985, exit 0; no gate is configured in this repository); not run again. No Deferred verification is owned by GATES; `mutate.sh --check` clean.
- Self-test at GATES → REVIEW (2026-12-09): `selftest-needed: run`, 9 of 38 suites selected; run beside the diff review.

      command:  SELFTEST_JOBS=4 bash scripts/selftest.sh --changed
      tree:     ac32a985acd37d1652de3845a557fd887824a71e
      exit:     0
      duration: 163s
      last:     9 harness suite(s) passed.

- Diff review round 1 ended `Verdict: Ship.` Its one Nice-to-have (`meta=""; extra=""` are dead initialisations; C-2's form) is left as listed: the line is the contract's shape, and changing it would re-open GATES for no behaviour.
- REVIEW → DONE (2026-12-09): PR #243 merged as e8c0bc6, no review feedback. CI timings read from the first run: `gates` 2m57s (full self-test, `38 harness suite(s) passed`, 10171 assertions; `gate-reminder: 172 passed, 0 failed`) against `timeout-minutes: 45`; `boundaries` 5s. Nothing near a limit.
