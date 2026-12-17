---
id: HARNESS-155
title: rules.md keeps what every agent needs, and role and phase rules move to that role or phase
slug: rules-md-keeps-what-every-agent-needs-an
epic: 
type: feature
status: done
phase: DONE
branch: story/HARNESS-155-rules-md-keeps-what-every-agent-needs-an
depends_on: [HARNESS-153, HARNESS-154]      # true ordering: it moves text under the check HARNESS-153 builds, and reuses the scan, the helpers and the size ceilings HARNESS-154 built. It shares procedure.md, test-developer.md, lead-po.md, the registry, the floors files and VERSION with HARNESS-156 and others: collisions, which touches: declares
touches: [.claude/harness/rules.md, .claude/harness/procedure.md, .claude/agents/test-developer.md, .claude/agents/lead-po.md, .claude/skills/tdd-cycle/reference/cases.md, .claude/hooks/lib.sh, .claude/hooks/phase-guard.sh, scripts/check-sigpipe.sh, scripts/plan.sh, scripts/check-grep-count.sh, .claude/skills/tdd-cycle/SKILL.md, .claude/tests/rules-map.conf, .claude/tests/rules-trim.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/lib.test.sh, .claude/tests/phase-guard.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/policy.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # all eight gates are unconfigured here (gates.sh --list at 3b20e2f), so none can be required; the artifact is judged by the rules-trim and dispatch suites, which CI runs on the PR
---

## Context

Audit `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, decided item 10
(evidence CX-1), second batch: `.claude/harness/rules.md`. Which paragraphs
may move, and to whom, is the registry HARNESS-153 merged,
`.claude/tests/rules-map.conf`, checked by `rules_map_problems` in
`.claude/tests/rules-trim.test.sh`. This story makes the moves that registry
allows out of `rules.md`.

**Re-planned 2026-12-16 against HARNESS-153 and HARNESS-154 as merged
(`3b20e2f`, release 177).** The first plan (2026-12-08) predates both. Six
things in this plan are the product owner's to settle: Notes, PO-1 to PO-6,
each **decided by the user on 2026-12-16, option (a)**. Every criterion or number that depends on one carries
its tag, and is written to that option.

**Today (`3b20e2f`).** `rules.md` is 23,987 bytes and 370 lines, imported
into `CLAUDE.md` and so sent on every call of every agent. `git diff 6128275
3b20e2f -- .claude/harness/rules.md` is empty, so the first plan's line
numbers still hold. Bytes are `sed -n '<range>p' .claude/harness/rules.md |
wc -c`, each paragraph with its trailing blank line.

| Rule | Units | Lines | Bytes | Consumers (registry as merged) | This story |
|---|---|---|---|---|---|
| `ru.models` | 3 | 84 (from "The roles split") to 117 | 2,325 | `orchestrator:PLANNED`, `RED`, `GREEN`, `GATES`, `REVIEW`; `role:lead-po` | moves to `procedure:rules` and `lead-po.md` |
| `ru.classify` | 6 | 47-79 | 1,593 | `role:test-developer` | moves to `test-developer.md` (PO-6) |
| `ru.red-manifest` | 5 | 134-158 | 1,553 | `role:test-developer` | moves to `test-developer.md` |
| `ru.red-manifest.stop` | 1 | 159-164 | 368 | `role:test-developer`, `orchestrator:RED` | moves to `test-developer.md` and `procedure:RED` |
| `ru.bootstrap` | 1 | 22 (from "That is the only time") to 28 | 444 | `role:lead-po` | moves to `lead-po.md` |
| `ru.history` | 3 | 208-209, 226-228, 246-250 | 657 | `reference` | **stays** (PO-3) |
| `ru.portability` | 1 | 40-46 | 391 | `unclear` | stays: the check refuses the move |
| `ru.mutation-budget` | 5 | 307-332 | 1,636 | `unclear` | stays: the check refuses the move |

Four figures of the first plan's byte column were wrong (about 2,350, 1,470,
450, 480), and `ru.history` was estimated at 1,500 where it is 657. The
column above is measured.

**After.** `rules.md` is 18,171 bytes and 276 lines as C-2 writes it, and at
most 18,500 bytes (PO-4). The saving is 5,816 bytes off every call of every
agent. Each moved paragraph is, word for word, in every home its consumers
are given.

**What stays, and why.** Path ownership and its table, `.gitignore`, the
phase permission table, every non-negotiable, "Reporting to the user", the
first sentence of the model section (`ru.models.why`: all five agent files
cite it as "`rules.md` says why") and the first two sentences of the
bootstrap exception (they stop the ownership table contradicting SCAFFOLD)
are `all`. "Portability" and "Mutation work per story" are `unclear`, and
nothing but the always-loaded text delivers to `unclear`
(`rules-map.conf`, header). The three `ru.history` sentences stay because
each one is the pointer to its case: see PO-3.

**Is anything weaker? It must not be, and six criteria say so.** AC-1 holds
every moved paragraph to a home each of its consumers is given. AC-2 keeps
the consumer list from shrinking. AC-3 and AC-5 hold every existing
assertion over the moved text to the same text at its new home. AC-4 holds
every unit that stays to `rules.md`. AC-6 refuses a reference left pointing
at the old place.

**Per-run cost.** `rules_map_problems` reads one more procedure part
(`rules`) once the registry names it: 5 processes where it starts 4 today,
under HARNESS-153's bound of 10. Everything else added is bash over files
already read. The saving is paid back only where a consumer reads its own
copy: 3,514 bytes in `test-developer.md`, 2,770 in `lead-po.md`, 2,325 in the
procedure's `rules` part (printed by every `/advance-story` and once by
`/complete-story`), 368 in its RED part.

**A consumer project loses nothing.** Every prose file this story writes is
one a refresh replaces (`scripts/refresh-harness.sh` lines 356 and 442-445:
`.claude/agents/`, `.claude/skills/`, `rules.md`, `procedure.md`), so a
refreshed tree gets the shorter `rules.md` and the homes together. No
assertion here stands down on a `bootstrapped` or `adopted` tree (C-7).

**The gate that fails if this story breaks.** `bash scripts/gates.sh
--list`, read at `3b20e2f`: all eight gates are `<unconfigured>` with
`evidence: <none>`, so no gate in `project.conf` reads any path this story
writes and none can be named in `required_gates`. The artifact is judged by
the harness self-test: `bash scripts/selftest.sh rules-trim dispatch`, which
CI runs on every PR (`.github/workflows/gates.yml`, the `selftest.sh --ci`
step and the full `selftest.sh` job). HARNESS-153 and 154 were judged the
same way.

## Acceptance criteria

- **AC-1 (every moved paragraph is given to everyone who acts on it)** —
  Given the real tree after the move, when `rules_map_problems` runs over
  it, then it prints nothing on either reading: every unit of `ru.models`,
  `ru.classify` (PO-6: decided), `ru.red-manifest`,
  `ru.red-manifest.stop` and `ru.bootstrap` is in a home that delivers to
  each of its consumers. *Control:* on a copy of the real tree with
  `ru.red-manifest.stop`'s paragraph removed from
  `.claude/harness/procedure.md` alone, the check gives exactly one line,
  `ru.red-manifest.stop: orchestrator:RED is not given
  .claude/agents/test-developer.md, procedure:RED`.
- **AC-2 (the consumers did not shrink)** — Given the registry, when the
  suite compares it with its own lists, then the consumer column of all 28
  rules is HARNESS-153's as merged (`RULE_CONSUMERS`, unchanged by this
  story), and `ru.portability`, `ru.mutation-budget` and `ru.history`
  (PO-3: decided) still have `rules.md` as their only home.
  *Control:* a copy of the registry with `role:lead-po` removed from
  `ru.models` fails the equality assertion, differing in exactly that row.
- **AC-3 (the opening-line assertions follow the text)** — Given
  `rules-trim`'s 32 rule opening lines (HARNESS-087's `PREFIXES`), when the
  suite runs, then each one is found at column 0 of `rules.md` when its
  rule stays, and of every home the registry declares for its rule when it
  moved (a `procedure:` home is read as `procedure.md`); none of the 32 is
  dropped, and no suite's floor is lower. *Control:* on a copy of the real
  tree with the opening line "**RED may declare a test dependency, and only
  a test dependency.**" reworded in `test-developer.md`,
  `rules_trim_problems` gives exactly one line,
  `.claude/agents/test-developer.md: missing line "**RED may declare a test
  dependency, and only a test dependency.**"`.
- **AC-4 (everything that stays is still in `rules.md`)** — Given
  `rules.md` after the move, when `rules_map_problems` runs, then every
  unit of the eight rules that stay (`ru.path-ownership`, `ru.portability`,
  `ru.models.why`, `ru.phase-permissions`, `ru.non-negotiables`,
  `ru.history`, `ru.mutation-budget`, `ru.reporting`: 39 units; PO-3:
  decided) is still there, word for word. *Control:* on a copy of the
  real tree with the sentences from "Three defences, cheapest first" to
  "load-bearing whether or not it looks it." cut from `rules.md`, the check
  gives exactly one line, `ru.non-negotiables/5: not in rules.md`.
- **AC-5 (the pointer and needle assertions follow the text)** (PO-5:
  decided) — Given the assertions HARNESS-087, 092, 101 and 102 make
  over the text that moves, when the suites run, then: the eight case
  pointers are all still found and each resolves to a `##` heading of
  `cases.md`, six in `rules.md` in file order and two with their rules
  (C-4); and `dispatch`'s six must-say and two must-not needles over the
  model split are judged over the split's paragraphs in `lead-po.md` and in
  `procedure.md`. *Control:* on a copy of the real tree with `2026-11-11`
  removed from the split's paragraphs in `lead-po.md` alone, `row_problems`
  gives exactly one line, ``.claude/agents/lead-po.md: the model split does
  not say `2026-11-11` ``.
- **AC-6 (nothing points at the old place)** — Given every file under
  `.claude/` and `scripts/` but the ones C-3 excludes, when the suite scans
  for the moved paragraphs' old addresses (C-3's needles on a line that
  names `rules.md`), then none is found; and the sentence the five agent
  files cite, "`.claude/harness/rules.md` says why, and says that the
  orchestrator records the model it actually resolved", is still true of
  `rules.md`: it holds `ru.models.why`'s sentence and C-2's "records the
  model each dispatch resolved to". *Control:* a fixture file holding the
  line "`rules.md`, \"RED may declare a test dependency\"" gives exactly
  one line, `<path>: points at text rules.md no longer holds`.
- **AC-7 (the saving, and where the bytes went)** (PO-2, PO-4: decided)
  — Given the tree after the move, when the suite measures it, then
  `rules.md` is at most 18,500 bytes and at most 285 lines;
  `test-developer.md` is at most 17,385 bytes, `lead-po.md` at most 21,749,
  the procedure's `rules` part at most 7,319 and its RED part at most 3,031
  (C-6: the sizes at `3b20e2f` plus 3,700, 3,000, 2,500 and 600).
  *Control:* a file of 18,501 bytes fails and one of 18,500 passes.

## Contract

**Writes:** `.claude/harness/rules.md`, `.claude/harness/procedure.md`, `.claude/agents/test-developer.md`, `.claude/agents/lead-po.md`, `.claude/skills/tdd-cycle/reference/cases.md`, `.claude/hooks/lib.sh`, `.claude/hooks/phase-guard.sh`, `scripts/check-sigpipe.sh`, `scripts/plan.sh`, `scripts/check-grep-count.sh`, `.claude/skills/tdd-cycle/SKILL.md`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/lib.test.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/policy.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block below, in place, with a reason, and GREEN builds what
the amended block says. The acceptance criteria are frozen once the story
leaves PLANNED; this section is not. An amendment that changes how many
assertions see a verdict restates DV-1's expected count in the same edit.

Every line number and value below was read on `3b20e2f` (release 177),
2026-12-16, on `main`. If any Writes path differs from `3b20e2f` when RED
starts (HARNESS-156 writes eight of them), RED says so, uses the newer text
and re-measures C-6.

`.claude/tests/rules-corpus.txt` is **not** written: a paragraph moved word
for word is still that unit. `CLAUDE.md` is not written. `.claude/hooks/lib.sh`,
`.claude/hooks/phase-guard.sh`, `scripts/check-sigpipe.sh`,
`.claude/tests/lib.test.sh`, `.claude/tests/phase-guard.test.sh` and
`.claude/tests/sigpipe.test.sh` are written only under PO-6's option (a),
and each only in the comment lines C-3 names.

**C-0. The phases, since the checks live in suites.** Every Writes path
classifies as `harness` (`bash scripts/classify.sh <path>`, run for all 17; and for the two RED added, `scripts/plan.sh` and `.claude/tests/policy.test.sh`, both `harness`),
so the lock lets any phase write any of them and the split is by decision.

| Phase | Who | Writes |
|---|---|---|
| RED | `test-developer` | `rules-trim.test.sh`, `dispatch.test.sh`, the comment lines of `lib.test.sh`, `phase-guard.test.sh` and `sigpipe.test.sh` (C-3), `policy.test.sh` (C-10, PO-7; *amended in RED*), `floors.conf`, `floors.test.sh`. The suites load and run; the assertions over the real tree are red because nothing has moved. The handoff lists every new assertion that passed on arrival with the control that earns it |
| GREEN | `feature-developer` | `rules.md`, `procedure.md`, `test-developer.md`, `lead-po.md`, `cases.md`, the comment lines of `.claude/hooks/lib.sh`, `.claude/hooks/phase-guard.sh`, `scripts/check-sigpipe.sh`, `scripts/plan.sh` and `scripts/check-grep-count.sh` (C-3; the last, and `lib.sh` 140 and 376 and `plan.sh` 170, from diff review round 1, finding 3), line 494 of `.claude/skills/tdd-cycle/SKILL.md` (finding 4), `rules-map.conf`, `VERSION` (the next release number). It shows `git diff <RED commit> -- .claude/tests ':!.claude/tests/rules-map.conf'` empty |
| GATES | orchestrator | DV-1, DV-2 |

`rules-map.conf` sits under `.claude/tests/` and is GREEN's all the same, as
in HARNESS-154: it is the declaration the check judges, and its double in
the suite, `RULE_ROWS`, is the test and is RED's. GREEN rewrites lines 44-48
of its header to say what is now true.

**C-1. What moves, and the registry after it.** Five rules (PO-6), each
paragraph whole and word for word, pasted at column 0 with `rules.md`'s own
line breaks and a blank line before and after, in **every** home below. No
`changed` row is used: where a home already says something close
(`lead-po.md` lines 27-35 on the scaffold inventory, `tdd-cycle`'s
`SKILL.md` lines 300-320 on test dependencies), the paragraph is pasted all
the same, because C-4's line pins read it there and "moved whole" needs no
reviewer to judge a paraphrase.

```
rule | ru.bootstrap         | role:lead-po             | .claude/agents/lead-po.md
rule | ru.classify          | role:test-developer      | .claude/agents/test-developer.md
rule | ru.models            | orchestrator:PLANNED, orchestrator:RED, orchestrator:GREEN, orchestrator:GATES, orchestrator:REVIEW, role:lead-po | procedure:rules, .claude/agents/lead-po.md
rule | ru.red-manifest      | role:test-developer      | .claude/agents/test-developer.md
rule | ru.red-manifest.stop | role:test-developer, orchestrator:RED | .claude/agents/test-developer.md, procedure:RED
```

The other 23 `rule` rows and the one `pointer` row are unchanged;
`OTHER_ROWS` is unchanged. `RULE_ROWS` carries the five rows in
`rules_map_rows`' shape. The order of homes is the order above: AC-1's
control line and DV-1's print it.

Why each home delivers (`rm_delivers`, `rules-trim.test.sh` lines
1249-1260): a `role:<agent>` is given `.claude/agents/<agent>.md`; an
`orchestrator:<PHASE>` is given `procedure:<PHASE>`, `procedure:returns` and
`procedure:rules`. So the one home `procedure:rules` delivers `ru.models` to
all five orchestrator phases, and it is a part both story commands print
(`advance-story.md` line 14 prints `head, phase, returns, rules, finish`;
`complete-story.md` line 12 prints `phase,returns,rules`). For each consumer
one home that delivers to it must hold **every** unit of the rule (lines
1463-1474).

What is pasted, by source lines of `rules.md` at `3b20e2f`:

| Rule | Source lines | Pasted in |
|---|---|---|
| `ru.bootstrap` | 22 from "That is the only time" to 28, as one paragraph of its own | `lead-po.md`, directly after its own "**The bootstrap exception.**" paragraph (lines 27-35) |
| `ru.classify` | 47-78 | `test-developer.md` |
| `ru.models` | 84 from "The roles split by kind of work," to 116: three paragraphs, kept together and in order | `lead-po.md`; `procedure.md`, at the end of the `rules` part (the block that begins at line 614, before the `Finish by reporting` marker) |
| `ru.red-manifest` | 134-157 | `test-developer.md` |
| `ru.red-manifest.stop` | 159-163 | `test-developer.md`, directly after `ru.red-manifest`; `procedure.md`, at the end of the `**RED → GREEN.**` block (the RED part, which begins at line 164) |

A procedure part is read by `procedure.sh` through a stub story, which turns
every literal `$1` into the stub's id. No moved paragraph holds `$1`
(`grep -n '\$1' .claude/harness/rules.md` is empty). No moved paragraph
begins a line with one of `procedure.sh`'s markers, and none is a
`dispatch.test.sh` `marker_line` (none holds ` → `); but three begin `**`,
and `dispatch.test.sh`'s `para_region` ends a region at the next paragraph
that begins `**`. Pasting at the **end** of a part can only end a region
where the part's own text already ended. RED runs `dispatch` and `procedure`
after its fixture edits and says so.

**C-2. What `rules.md` holds afterwards.** Four edits, and nothing else in
the file changes:

1. Line 22 ends at "writes source, tests and config directly, under
   SCAFFOLD." and lines 23-28 go.
2. Lines 47-79 go (PO-6).
3. Lines 84-117 go from "The roles split by kind of work,", so the section
   is its heading, `ru.models.why`'s sentence (lines 82-83, ending
   "dispatched it."), a blank line, and this paragraph (266 bytes; shown
   indented by four spaces, at column 0 in the file):

       The per-phase plan is `.claude/harness/models.conf`, and the orchestrator
       records the model each dispatch resolved to, by name, in the story. How the
       roles split, and how a story departs from the plan, is in the procedure's
       rules and in `.claude/agents/lead-po.md`.

4. Lines 134-164 go, and in their place stands this paragraph (198 bytes),
   which is what the phase table's "see below" (line 124, in a unit that
   stays) now reaches:

       What RED may add to a dependency manifest is in
       `.claude/agents/test-developer.md`. What it does when the manifest cannot carry
       what a test needs is there too, and in the RED part of the procedure.

The two paragraphs are new text, in no unit of the corpus, and the check
does not read them. They are there for two readers the registry does not
model: the phase table's "see below", and the sentence in all five agent
files that says `rules.md` "says that the orchestrator records the model it
actually resolved" (AC-6). The criteria fix only "records the model each
dispatch resolved to"; the rest of the wording is the Contract's. If RED or
GREEN changes it, C-6 is re-measured in the same edit. Without them the
file would be 17,707 bytes (PO-4, option (b)).

`# The model each agent runs on` stays a heading of `rules.md`:
`dispatch.test.sh` pins it (`RU_HEAD`, line 1904) and `WHOLE` in
`rules-trim.test.sh` does.

`cases.md` (GREEN): lines 12 and 25 say which rule a case supports by its
`rules.md` section ("Supports `# Path ownership`, ...", "Supports `# The
model each agent runs on`: ..."). Each names the file the rule is now in.
Lines 3-8 say the rules are in `rules.md`; they say "in `rules.md` and the
agent files". No heading changes: `POINTERS` pins them.

**C-3. The old-address scan (AC-6).** HARNESS-154 built
`old_address_problems <root>` for `CLAUDE.md` (`rules-trim.test.sh` line
2039). This story gives it optional arguments and leaves its one-argument
behaviour as it is:

`old_address_problems <root> [<name> <needle>...]` prints one line per
file, `<path relative to root>: points at text <name> no longer holds`, in
`LC_ALL=C` path order, for every regular file under `<root>/.claude` and
`<root>/scripts` that has a line holding `<name>` and, on the same line, one
of the needles. With `<root>` alone, `<name>` is `CLAUDE.md` and the needles
are `H154_OLD_NEEDLES`: every existing caller (line 2125, and the eleven
calls from 2184 to 2218) passes one argument and keeps its expected value.
Fixed strings, case-sensitive, any number of needles. Silent on a compliant
tree; always returns 0. The same files are skipped (`H154_OLD_SKIP`,
`.claude/state/**`, `.claude/worktrees/**`), and the known limit stands: a
reference whose name and needle fall on different lines is not seen.

Needles for `rules.md`: `RED may declare`, `test dependency`,
`manifest cannot carry`, `Lockfiles are permitted`, `__probe_`,
`for classify.sh`, `test that needs`, `roles split by kind`,
`GREEN and GATES never move`, `**The per-phase plan`,
`only time the Lead PO`. The three classify needles (`__probe_`,
`for classify.sh`, `test that needs`) are dropped under PO-6 (b).

`rules.md` is a file a refresh replaces, so the real-tree assertion is a
plain one, judged on every reading (C-7).

Real referrers at `3b20e2f`, found with `grep -rn 'rules\.md'` over
`.claude`, `scripts`, `docs/wiki`, `README.md` and `.github`: 128 lines
outside the three data files, the audits, and the citations of "Mutation
work per story" and "Reporting to the user" (both stay). RED re-runs it and
states in the handoff that this list was checked against the tree:

| Referrer | What it says | Disposition |
|---|---|---|
| `.claude/hooks/lib.sh:434` | "rules.md, \"a test that needs this answer asks for it\"" (comment) | GREEN names `.claude/agents/test-developer.md`, changing words within the line and adding or removing no line (PO-6) |
| `.claude/hooks/lib.sh:742` | "the rule rules.md already states for classify.sh" (comment) | the same |
| `.claude/hooks/phase-guard.sh:249` | "the rule rules.md states for classify.sh" (comment) | the same |
| `scripts/check-sigpipe.sh:76-77` | "(rules.md, \"A test / that needs this answer asks for it\")" (comment, split over two lines: the scan does not see it) | the same |
| `scripts/plan.sh:104` | "to decide whether two stories would fight. rules.md: a test that needs this" (comment) | **added by RED, 2026-12-16**: the scan's real-tree run found it (the plan's grep missed it). GREEN names `.claude/agents/test-developer.md`, words within the line, no line added or removed; `scripts/plan.sh` joins Writes and `touches:` |
| `.claude/tests/lib.test.sh:850` | "the rule rules.md already states for classify.sh" (comment) | RED, named `agents/test-developer.md` (amended in RED, below) |
| `.claude/tests/phase-guard.test.sh:1147` | the same phrase (comment) | RED, the same |
| `.claude/tests/sigpipe.test.sh:645` | "rules.md requires: a test that needs this answer asks for it." (comment) | RED, the same |

*Amended in RED (2026-12-16): the three suite comments name
`agents/test-developer.md`, not `.claude/agents/test-developer.md`.* A suite
whose source holds a path is a `--suites` mention of it (`CLAUDE.md`,
"Running things"), so the full path in `lib.test.sh`, `phase-guard.test.sh`
and `sigpipe.test.sh` would have selected those three suites (lib 356 and
phase-guard 388 assertions among them) for every later change to the Test
Developer's file, for a comment. The partial path still says where the rule
is; the scan sees no `rules.md` on any of the three lines. The hooks and the
two scripts are not suites, so GREEN names the full path there.
| the five agent files, lines 12-15 | "`.claude/harness/rules.md` says why, and says that the orchestrator records the model it actually resolved" | still true (C-2's first new paragraph); not written for this |
| `.claude/tests/plan.test.sh:531`, `860` | "rules.md wants the resolved model recorded", "the record `rules.md` requires" | still true (C-2); no needle matches; not written |
| `.claude/harness/procedure.md:349`, `.claude/tests/dispatch.test.sh:678`, `.claude/tests/procedure.test.sh:3574`, `.claude/skills/diff-review/SKILL.md:151` | "the phase table in `rules.md`" | stays; not written |
| `README.md:141` | "under SCAFFOLD, the bootstrap story's source and tests (see `rules.md`)" | still true (the first two sentences stay); not in the scan |
| `.claude/tests/settings.test.sh:140`, `172` | "rules.md, \"Portability\"" | stays |
| `scripts/plan.sh:12`, `351`, `.claude/harness/models.conf:6`, `38`, `.claude/tests/plan.test.sh:7` | "`rules.md` says a model choice with no recorded verdict is folklore", "the brief out-performed the model" | **already untrue at `3b20e2f`**: `rules.md` holds neither `folklore` nor `out-performed` (`grep -c` gives 0). Not made by this story and not fixed by it; Notes |

After RED's edits the scan over the real tree prints exactly (*amended in
RED, 2026-12-16: a third line, `scripts/plan.sh`, the referrer the table
above gained*)

    .claude/hooks/lib.sh: points at text rules.md no longer holds
    .claude/hooks/phase-guard.sh: points at text rules.md no longer holds
    scripts/plan.sh: points at text rules.md no longer holds

which is GREEN's to clear, and is the scan's probe against the real tree
(Deferred verifications). No file under `.claude/agents`,
`.claude/commands` or `.claude/skills` names `rules.md` together with any
moved text. No file under `docs/wiki` outside `audits/` names `rules.md`.

**C-4. The pins that move, and the assertions whose value changes (AC-3,
AC-5).** RED lists every assertion title that reads a moved paragraph,
before and after; the list is the evidence for DV-2. Found at `3b20e2f`:

*`rules-trim.test.sh`, HARNESS-087 and 092.* `rules_trim_problems <root>`
(line 333) keeps its signature and reads, besides `rules.md`, the homes
below. A line about a home begins with the home's path where it began
`rules.md`: `.claude/agents/test-developer.md: missing line "<prefix>"`,
`.claude/harness/procedure.md: points at "<text>", not a ## heading of
cases.md`. A `procedure:` home is `.claude/harness/procedure.md`, read
whole; which part holds the paragraph is `rules_map_problems`' question.

`PREFIXES` (line 118, 32 lines) splits by where the rule lives:

| Opening line | Read at column 0 of |
|---|---|
| `**A test that needs this answer asks for it; it does not reimplement it.**` | `test-developer.md` (PO-6) |
| `**RED may declare a test dependency, and only a test dependency.**` | `test-developer.md` |
| `- **Lockfiles are permitted unchecked.**` | `test-developer.md` |
| `- **Some ecosystems have no in-file split at all**` | `test-developer.md` |
| `**When RED needs something the manifest cannot carry, it stops and says so.**` | `test-developer.md`, `procedure.md` |
| ``**The per-phase plan is `.claude/harness/models.conf`, not a judgement made`` | `lead-po.md`, `procedure.md` |
| the other 26, `**The bootstrap exception.**` among them | `rules.md`, as today |

That is 26 + 5 + 1 + 2 = 34 opener checks where there are 32.

| Assertion (title as it is, line) | After |
|---|---|
| "C-1: 8 whole lines ... and 32 prefixes; C-2: 11 needles; AC-3: 4 pointed sections; HARNESS-092 C-1: 8 pointer texts" `8 32 11 4 8` (623) | **title and value change**: RED writes the counts of the split lists and says how it counted; the openers still total 32 distinct lines and the pointers 8 |
| "AC-1: rules.md is at most $CAP lines" (630), and the two cap controls (661-665) | `CAP` is 285 (PO-4); the controls follow the constant |
| "AC-2: rules.md keeps every C-1 heading, table header and rule opener" (632) | title unchanged, over `rules.md`'s 26; **one new assertion** holds the 8 home checks, beside AC-3's control |
| "AC-3: each of the four sections a case left points at reference/cases.md" (638) | **title and value change** (PO-5): two sections, `Non-negotiables` and `Mutation work per story`. `Path ownership`'s only pointer is in `ru.classify` (line 67) and the model section's only one is in `ru.models` (line 101); both leave with their rule |
| "HARNESS-092 AC-6: the pointer texts of rules.md are exactly C-1's eight, in file order" (642) | **title and value change** (PO-5): `rules.md` holds six, in order (the last six of `POINTERS`); `Four private copies of "a source module"` is found in `test-developer.md`; `"The default model" against itself` in `lead-po.md` and in `procedure.md` |
| "HARNESS-092 AC-1: every pointer in rules.md names a ## heading of cases.md" (644) | title names the homes too; every pointer found in `rules.md` or a home resolves |
| "a wrapped opener whose first line is broken differently is reported" (683-686) | **the reported path changes**: the per-phase-plan opener is no longer `rules.md`'s; the control is made in the fixture's `lead-po.md` |
| "rules_trim_problems over the real tree prints nothing ..." (646) | unchanged |

`compliant_fixture` (line 429) gains the three home files, and its
`rules.md` loses what moved (its lines 450-472 hold the six openers).

*Amended in RED (2026-12-16), what RED found the table above missed or
under-said:*

- The fixture's `rules.md` loses the six **openers** but keeps all six
  **pointers**, as prose under the same sections, and the homes carry the
  openers and no pointer. Every HARNESS-092 extraction case (lines 821-864,
  all edits of the fixture's `rules.md` pointers) then runs unchanged, with
  `FIX_POINTERS` as it is. The fence holding a `# ` comment that pinned
  `h1_section`'s fence rule sat in `# Path ownership`, which is no longer a
  pointed section; a second one now sits in `# Non-negotiables` before its
  pointers, so the rule is still exercised.
- "a section whose pointer moved to the next section is reported, naming the
  section" (749-754): **value changes**, title unchanged. It moved the model
  section's pointer, and that section is no longer pointed; the case now
  moves `# Mutation work per story`'s pointer into `# Reporting to the user`
  and expects `rules.md: Mutation work per story does not point at
  reference/cases.md`.
- "a rules.md of exactly 370 lines is within the cap" (662): **title
  changes** with `CAP`, as row 2 above says of its value.
- "C-6: every agent ceiling is its baseline + 1200 and every part ceiling its
  baseline + 1500" (2141): **title and value change**. With four rows at
  HARNESS-155's ceilings it is no longer true; the rows gained a column
  (`<file> <baseline> <commit> <ceiling>`) and the assertion pins three agent
  rows and seven part rows at `fdaa67b` + 1200/1500, and the four at
  `3b20e2f` + 3700, 3000, 600, 2500. The ten HARNESS-154 loop titles are
  word for word as before; the AC-6 control reads the RED ceiling from the
  table.
- `pointer_list_file <file>` is added beside `pointer_list <root>` (which now
  calls it on `rules.md`); the home checks run after `rules.md`'s pointer
  lines and before `cases.md`'s, homes in the order test-developer,
  lead-po, procedure.

*`rules-trim.test.sh`, HARNESS-153 and 154.*

| Assertion | After |
|---|---|
| "AC-5: the real registry's rule rows equal RULE_ROWS, row for row" | title unchanged; `RULE_ROWS` (line 910) holds C-1's five rows |
| "AC-6: the count does not grow with the corpus: 4 over the 91-unit real tree (one mkdir, three bash for its three procedure parts), 0 over the three-unit fixture" (1906) | **title and value change**: `5 0`, four parts (`RED`, `GREEN`, `GATES`, `rules`) |
| "AC-6: .claude/agents/test-developer.md grew by at most 1200 bytes over its 12871 at fdaa67b (ceiling 14071)", the same for `lead-po.md` (18334, 19534), and "AC-6: procedure part rules grew by at most 1500 bytes over its 4819 at fdaa67b (ceiling 6319)" (2254, 2273) | **title and value change** (PO-2): the ceilings of C-6. The loop's title says 1200 and 1500 for every row, so RED carries the allowance per row. The RED part's ceiling tightens from 3,532 to 3,031. The other ten rows are unchanged |
| "AC-6 control: the RED part ... with 1,600 bytes added is over its ceiling" `3532` (2279) | follows the RED part's new ceiling |
| the two "rules_map_problems over the real tree, read as ..." assertions (1939, 1942) | unchanged; red in RED, green after the move |

*`dispatch.test.sh`, HARNESS-101 and 102.* `row_problems <root>` (line
2074) keeps its signature. Today it reads `rules.md`'s `# The model each
agent runs on` section (lines 2137-2145) and requires `RU_NEEDLES`
(`advance-story`, `complete-story`, `security-audit`, `DIFF-REVIEW`,
`2026-11-11`, `ADJUDICATE`) and refuses `RU_NOT` (`and the orchestrating
commands`, `PLANNED and REVIEW on`). All six needles are in `ru.models`,
which moves. After (PO-5):

- `rules.md`: the heading is still required, with `L_RU_NONE` as it is.
- For each of `.claude/agents/lead-po.md` and
  `.claude/harness/procedure.md`: the **model split** is the region from the
  line beginning `The roles split by kind of work,` to the end of the
  paragraph beginning `**The per-phase plan is`. The six needles and the
  two must-nots are judged over it, flattened, with the lines
  ``<path>: the model split does not say `<needle>` `` and
  ``<path>: the model split still says `<needle>` `` (`r_say` and
  `r_still` with that label), and `<path>: has no model split` when the
  first line is absent. A needle elsewhere in the file does not count:
  `lead-po.md` holds `2026-11-11` under "## When you are dispatched inside
  a story" too, which is why AC-5's control uses it.

| Assertion (line) | After |
|---|---|
| "HARNESS-102 AC-1: rules.md's # The model each agent runs on, over the real tree, names ADJUDICATE among the fable rows" (2396) | **title and needle change**: one per home, the home's line in place of `rules.md`'s. Its expected value is a count of 0 of an exact line, so a needle that names the wrong path passes for ever: RED shows the new needle red on a fixture first |
| "HARNESS-101 AC-7: rules.md, models.conf's header and lead-po.md state the split" block (2650-2676) and the block at 2730-2732 | the `rules.md` lines become the two homes' lines; `write_r_rules` (2322) and `R_RU_TODAY` (2316) write the split into the fixture's `lead-po.md` and `procedure.md`. RED lists each title |
| "HARNESS-101: row_problems over the real tree prints nothing ..." (2381) | title names where the split is read; value unchanged |

*Amended in RED (2026-12-16):*

- The region also ends before the next line beginning `#`, so a home that
  lost its per-phase paragraph does not read on into the next section of
  `lead-po.md` (whose later sections name `advance-story`, `DIFF-REVIEW` and
  more). In `procedure.md` no line begins `#`, so there it ends at the blank
  line after the per-phase paragraph, or at EOF.
- A missing `procedure.md` prints `.claude/harness/procedure.md: file is
  missing` in the `rules.md` slot; a missing `lead-po.md` prints nothing
  there, because the `lead-po.md` block already reports it. The
  missing-files loop gains `procedure.md` (one assertion more) and the CRLF
  loop converts it too.
- The ADJUDICATE assertion counts two exact lines per home, its
  does-not-say line and its `has no model split` line, expecting `0 0`: a
  count of 0 of the first alone is green in RED, where no split exists. The
  fixture shows both needles red (`1 0` per home on a split without
  ADJUDICATE, `0 1` on a home with no split).
- The fixture keeps the split in `.r-split` and the lead-po paragraph in
  `.r-lp`, inside the fixture directory, so `write_r_rules` and
  `write_r_leadpo` write `lead-po.md` whole in either order.
- Titles, before and after, are in `## Test plan`.

No other suite pins a moved paragraph (checked by phrase: `RED may
declare`, `manifest cannot carry`, `Lockfiles are permitted`, `no in-file
split`, `needs this answer asks`, `__probe_`, `per-phase plan is`, `Change
it deliberately`, `roles split by kind`, `only time the Lead PO`, over
`.claude/tests/*.sh`). `phase-guard.test.sh:174` and
`scripts/check-boundaries.sh:738` say "RED may declare what its tests need"
in their own words and cite no file. `selftest-needed.test.sh` carries
lists read off the real suites (`H131_NS_CM` and the expectations after
it): a suite that starts naming a path can change what `selftest-needed.sh
--suites` prints for it. RED runs `selftest-needed`; if a list moves, RED
stops and says so, because that file is not in Writes.

**C-5. The consumer column (AC-2), settled: read out.** `RULE_CONSUMERS`
(line 954) is unchanged. A new constant holds the rows of `rules.md` that
may not move, in `UNCLEAR_CM_ROWS`' shape (line 985):

```
ru.portability | unclear | rules.md
ru.history | reference | rules.md
ru.mutation-budget | unclear | rules.md
```

The equality passes on arrival; AC-2's control earns it.

**C-6. Sizes (settled: read out).** Bytes with CRs removed
(`h154_bytes`); a part's size is `h154_part_within`'s (the stub root of
HARNESS-153 C-5).

| What | At `fdaa67b` (154's baseline) | At `3b20e2f` | Expected after | Ceiling |
|---|---|---|---|---|
| `rules.md` | 23,987 | 23,987, 370 lines | 18,171, 276 lines | 18,500 bytes, 285 lines (PO-4) |
| `test-developer.md` | 12,871 | 13,685 | 17,199 (+1,593 +1,553 +368) | 17,385; 154's was 14,071 (PO-2) |
| `lead-po.md` | 18,334 | 18,749 | 21,519 (+2,325 +445) | 21,749; 154's was 19,534 (PO-2) |
| procedure part `rules` | 4,819 | 4,819 | 7,144 (+2,325) | 7,319; 154's was 6,319 (PO-2) |
| procedure part `RED` | 2,032 | 2,431 | 2,799 (+368) | 3,031; 154's was 3,532 |
| `feature-developer.md`, `lead-designer.md`, `mutation-tester.md`, and parts `head`, `PLANNED`, `GREEN`, `GATES`, `REVIEW`, `returns`, `finish` | 11,040; 2,675; 2,741; 2,301; 8,649; 7,297; 12,860; 3,102; 3,291; 339 | 11,439; 2,675; 2,741; 2,301; 8,649; 7,696; 13,275; 3,102; 3,291; 339 | unchanged | 154's, unchanged |

18,171 was measured on a copy of `rules.md` with C-2's four edits made:
5,816 bytes less than today, which is the 6,283 bytes of the five rules
less the 464 bytes of the two new paragraphs and 3 of blank lines. A bound
is a ceiling on the file, not a target: a rule is never moved to meet it,
and never reclassified to meet it. `CAP` goes down and is never raised by
this story. HARNESS-156 also adds to procedure parts and rewrites
`lead-po.md`; whichever of the two runs second re-measures and says so.

**C-7. The readings.** No `LEFT_SINCE_` constant is added and no assertion
of this story goes through `left_pin`. `rules.md`, `procedure.md` and
`.claude/agents/` are replaced by a refresh (`scripts/refresh-harness.sh`
lines 356, 442-445), so on a `bootstrapped` or `adopted` tree they are the
harness's and are judged. `LEFT_SINCE_CLAUDE_MD` stays `HARNESS-154`:
`CLAUDE.md` is not written and no pin on it changes.

**C-8. Callers of what changes.** One signature changes,
`old_address_problems`, by gaining optional arguments. Values and behaviour
that change, with every reader at `3b20e2f`; RED's handoff states that each
list was checked against the tree with `grep -n`:

- `old_address_problems`: `rules-trim.test.sh` 2125, 2184, 2196, 2198,
  2200, 2202, 2204, 2206, 2208, 2213, 2216, 2218, all with one argument.
- `rules_trim_problems`: `rules-trim.test.sh` 629 and 39 fixture calls from
  646 to 888. No other suite calls it, or reads `PREFIXES`, `POINTERS` or
  `pointer_list`.
- `pointer_list`: 643, 656. `PREFIXES`: 348, 621. `POINTED`: 362, 622.
  `POINTERS`: 622, 643. `CAP`: 337, 630, 661, 662, 665.
- `RULE_ROWS`: 950, 990, 1131, 1526, 1662-1666, 1846-1861, 1969, 2135,
  2138.
- `H154_FILE_CEILS`: 2142, 2254. `H154_PART_CEILS`: 2142, 2273. Line 2142
  is "the pinned values are the Contract's" and pins them whole.
- `row_problems`: `dispatch.test.sh` 2382, 2389 and its fixture calls from
  2403 to 2735. `RU_NEEDLES`, `RU_NOT`, `RU_HEAD`, `L_RU_NONE`: 2141-2145,
  2329, 2397, 2655-2676, 2730-2732. `write_r_rules`: 2322.

**C-9. Oracle partition.** Every criterion is **mechanical**: each expected
value is a literal of this section or a message of the checks
(`<rule>: <consumer> is not given <homes>`, `rules-trim.test.sh` line 1474;
`<unit>: not in <homes>`, line 1453), compared as a whole line. C-1's rows,
C-2's two paragraphs, C-5's list and C-6's numbers are **settled**: read
them out, do not re-derive them.

**C-10. The `policy` guard refuses every mention of `mutation-tester` but the one `ru.models` sentence (PO-8, superseding PO-7).**
*Amended in RED (2026-12-16), reason PO-7.* `ru.models` moves word for word
into `procedure:rules` (C-1). Its line "as do `test-developer`,
`feature-developer` and `mutation-tester`; the planning commands ..." names
the mutation tester in a list of agents and their models.
`policy.test.sh`'s `policy_problems` (HARNESS-015) refused the bare string
`mutation-tester` anywhere in the text `/advance-story` reads (its command
file plus `procedure.md`) and anywhere in `/complete-story`. So with GREEN's
moves made by hand on a scratch copy, it printed
``.claude/commands/advance-story.md: dispatches `mutation-tester`; only
/audit-mutations may``. The user chose to sharpen the guard (PO-7).
`policy.test.sh` is RED's, and it is in Writes, `touches:` and C-0's RED
row.

*Amended in R-3 (RED, 2026-12-17), reason PO-8 (the user's decision after
diff review round 2, findings 1 and 2).* The guard no longer tells a
dispatch from a mention. It is an **allow-list of one sentence**, and what
it refuses and passes is now exactly this:

- The check is `names_mutation_tester` in `policy.test.sh`. It reads the
  same text as before: `/advance-story`'s command file plus `procedure.md`
  (`procedure_view`), and `/complete-story`'s command file.
- It flattens that text: CR, LF and tab become a space, and runs of spaces
  become one. Case is kept.
- It removes every occurrence of each sentence in `ALLOWED_MENTIONS`, as a
  fixed string, compared byte for byte (case, backticks and punctuation
  included). Today the list holds one sentence, `ru.models`' list of agents
  and their models (`procedure.md:690-694`), flattened:
  "The user's split of 2026-11-11: `/advance-story`, `/complete-story` and
  `/security-audit` declare `opus`, as do `test-developer`,
  `feature-developer` and `mutation-tester`; the planning commands,
  `lead-po` and `lead-designer` declare `fable`."
- **Refused**: any `mutation-tester` (in any case) left after that. This is
  `main`'s rule (HARNESS-015) with one exception. A dispatch in any
  spelling, a negation, a conditional, a list and a near-copy of the allowed
  sentence with one word changed are all refused alike.
- **Passed**: the allowed sentence, however it is wrapped.
- A mention needed somewhere else later is added to `ALLOWED_MENTIONS`
  deliberately, by its exact flattened text, in a story that says why.
- The message is unchanged: ``<file>: dispatches `mutation-tester`; only
  /audit-mutations may``. So is the `--gate mutation` refusal.
- `DISPATCH_RES`, `dispatches_mutation_tester` and `negated` are removed.
  What PO-7 and R-1/R-2 said below about needles, negations and known
  limits no longer applies.
- The fixture cases: five that were silent now print the one line (the
  negations, the bold negation, the list, "hand it off to / send it to",
  "no ... dispatch"). Nine are new: the allowed sentence rewrapped is silent;
  a one-word near-copy is refused; round 2's three routing spellings and
  four negation sentences are refused. The `policy` floor goes from 35 to
  44. Probes against the real `procedure.md` are in `## Regressions` R-3.

*Superseded by the R-3 amendment above (kept for the record): the PO-7 and
R-1/R-2 design, from here to the end of C-10.*

The check is `dispatches_mutation_tester`. It flattens the site's text to
one lower-case line, so a dispatch wrapped across lines is still one, and
then applies three extended regexes (`DISPATCH_RES`). The guard
**refuses** a site in any of these cases:

- A dispatch verb is followed by the agent. The verbs are `dispatch`
  (with -es, -ed, -ing), `delegate to`, `spawn` and `hand off to`. Only
  articles and `fresh` (bold or in backticks) may stand between the verb
  and the agent. Examples: "dispatch the **mutation-tester**", "Delegate
  to the **mutation-tester** subagent", "Dispatch a **fresh**
  `mutation-tester`".
- The agent is followed by `subagent` or `dispatch`: "**mutation-tester**
  subagent", "a `mutation-tester` dispatch".
- `subagent_type: mutation-tester`.

*Amended in R-1/R-2 (RED, 2026-12-17), reason diff review round 1,
findings 1 and 2.* The three forms above were not all the forms the
harness uses: a failed gate is routed "goes to a **feature-developer** on
the GATES row" (`procedure.md:256-257`, `complete-story.md:75`), and a
window of four words let a negator that governs nothing drop a real
dispatch. What the guard refuses and passes is now:

- **Refused, needle 1** (the verb then the agent): as above, and the verb
  `dispatch`/`dispatches` may be followed by `,` or `:`: "a fresh `opus`
  dispatch, a `mutation-tester` on the GATES row", "in two dispatches: the
  mutation-tester makes its edits".
- **Refused, needle 2** (the agent then `subagent` or `dispatch`), as above;
  its match now opens with the one word before the agent and its articles.
- **Refused, needle 3**, `subagent_type: mutation-tester`, as above.
- **Refused, needle 4** (new): a word, then any of `back`, `off`, `over`,
  `on`, `it`, `them`, `this`, `that`, then `to`, then only articles or
  `fresh`, then the agent: "goes to a **mutation-tester** on the GATES
  row", "goes back to the **mutation-tester**", "dispatch it to a
  `mutation-tester`", also at the very start of the text.
- **Passed, a negated match**: a match is dropped only when its first word
  (the governing verb or word) or the one word directly before it, with
  `*`, `_` and backticks stripped, is exactly `not`, `never`, `no`, or ends
  in `n't`. Silent: "Never dispatch the ...", "do not delegate to the ...",
  "Do **not**\ndispatch the **mutation-tester** subagent", "Do not hand it
  off to the ...", "never send it to the ...", "no `mutation-tester`
  dispatch". Refused, because the negator governs something else: "If the
  record is not fresh, dispatch the **mutation-tester** subagent.", "A gate
  the failure dispatch could not fix goes back to the
  **mutation-tester**", "If not, dispatch the ..." (`not,` is not `not`).
- **Passed, a mention**: the name in a list with neither a verb or `to`
  before it nor `subagent` or `dispatch` after it, which is `ru.models`'
  sentence; and "into the X brief", which names a brief's content and is
  not a dispatch.
- **Known limit, on the refusing side**: a negator that reaches the verb
  through another word ("do not send the work to the X") is not seen, and
  the line is refused. A false refusal is visible and a human reads it; a
  false pass is not.

Superseded by the amendment above: The guard **lets pass** a match where one of the four
words before it, with `*`, `_` and backticks stripped, is `not`, `never`,
`no`, or a word ending in `n't`. Examples: "Never dispatch the ...", "do
not delegate to the ...", "Do **not**\ndispatch the **mutation-tester**
subagent". It also lets pass the name in a list with neither a verb before
it nor `subagent` or `dispatch` after it, which is `ru.models`' sentence.

The message is unchanged, and so is the `--gate mutation` refusal.
`policy.test.sh` gains nine fixture cases:

- `ru.models`' sentence alone in a fixture `procedure.md` is silent.
- A wrapped dispatch beside that sentence prints exactly the one
  `advance-story.md` line.
- Four spellings in `complete-story.md` each print exactly the one line.
- Two negations are silent, and so is a list.

The policy floor goes from 17 to 26. R-1/R-2 add nine more (five R-1
spellings refused, two R-2 conditionals refused, two negations silent),
and the floor goes from 26 to 35. The probe against a real line of the
tree is in `## Gate probes`.

## Deferred verifications

Two entries. `rules.md`, "Mutation work per story" asks for one "defect put
back" for the central claim and one probe against a real line for each rule
over the tree the story adds or changes. DV-1 is the first, and the probe
for the registry's five rows. The scan's new use (AC-6) owes a probe too,
and RED makes it, because the real tree is already the offending case: RED
corrects the three referrers in the suites and leaves the hooks to GREEN,
so in RED the real-tree assertion **must** be red with exactly the two
lines C-3 shows. RED pastes that failure in the handoff; any other line in
it is a referrer this section missed, and RED adds it to C-3. Under PO-6
(b) no real referrer is left, the assertion passes on arrival, and RED
earns it instead with one `mutate.sh` run that puts a needle on a real
comment line of `.claude/hooks/lib.sh` that names `rules.md`. DV-2 is a
comparison, not a mutation.

**DV-1. A moved rule taken away from one consumer, on the real tree.** With
`ru.red-manifest.stop`'s paragraph deleted from the real
`.claude/agents/test-developer.md`, the two assertions that see
`rules_map_problems`' whole verdict over the real tree (`adopted` and
`template`, `rules-trim.test.sh` lines 1939-1942 today) **must** fail, each
showing `ru.red-manifest.stop: role:test-developer is not given
.claude/agents/test-developer.md, procedure:RED`, and the opener check for
that paragraph must fail with `.claude/agents/test-developer.md: missing
line "**When RED needs something the manifest cannot carry, it stops and
says so.**"`. RED cannot run this: in RED the paragraph is not in that
file. It is the defect this story could introduce, put back. **Owner:
GATES.**

`` bash scripts/mutate.sh .claude/agents/test-developer.md '/^\*\*When RED needs something the manifest cannot carry, it stops and says so\.\*\*$/,/^exactly the condition under which an agent invents one\.$/d' -- bash scripts/selftest.sh rules-trim ``

The rule is the two-home one on purpose. The first plan deleted
`ru.red-manifest`'s opening paragraph and expected `ru.red-manifest:
role:test-developer is not given ...`; the check does not print that for a
one-home rule. A unit in none of its homes is reported once, as
`ru.red-manifest/1: not in .claude/agents/test-developer.md` (line 1453),
and is then left out of the consumer loop (line 1469).

**Expected count: RED states it.** More assertions than these three see a
copy of the real `test-developer.md` (HARNESS-154's AC-1 and AC-5 controls
through `h154_copy`, this story's AC-1 and AC-3 controls), and each goes
red when its copy prints one line more than it expects. RED measures the
count and the titles on a scratch copy of the tree with GREEN's moves made
by hand, as HARNESS-154's RED did, and restates this paragraph. The size
ceilings stay green (the file shrinks) and no other suite is run. Paste the
failing assertions and `mutate.sh`'s restore line here.

*Restated by RED (2026-12-16), measured on a scratch copy of the tree outside
the repository with GREEN's moves made by hand (the handoff's "What GREEN
must write", the RED suites copied in), running the command above there:*
**exactly 9 assertions red, `rules-trim: 217 passed, 9 failed`**, then the
floor line `FAIL rules-trim  did 217 units of work, below the floor of 226 in
.claude/tests/floors.conf`, and `mutate.sh`'s `restored (verified
byte-for-byte ...)`. The nine, in suite order:

1. "HARNESS-155 AC-3: every moved rule's opening line is at column 0 of each
   home its rule moved to ..." - `.claude/agents/test-developer.md: missing
   line "**When RED needs something the manifest cannot carry, it stops and
   says so.**"` (the opener check this paragraph names);
2. "rules_trim_problems over the real tree prints nothing ..." - the same
   line;
3. and 4. the two "rules_map_problems over the real tree, read as adopted /
   as the template ..." - each `ru.red-manifest.stop: role:test-developer is
   not given .claude/agents/test-developer.md, procedure:RED`;
5. HARNESS-154 "AC-1 control: the real tree with cm.run.fast's paragraph
   removed ..." - its line, then the ru.red-manifest.stop line;
6. HARNESS-154 "AC-5 control: a copy of the tree with the trigger line
   deleted from CLAUDE.md ..." - the same shape;
7. HARNESS-155 "AC-1 control: ... removed from procedure.md alone ..." -
   `ru.red-manifest.stop/1: not in .claude/agents/test-developer.md,
   procedure:RED` (the unit is now in no home);
8. HARNESS-155 "AC-3 control: ... reworded in test-developer.md ..." - its
   line, then the missing-opener line of 1.;
9. HARNESS-155 "AC-4 control: ... cut from rules.md ..." - its line, then the
   ru.red-manifest.stop line.

The rules-trim floor at RED's end is **226**; with nine red, the run is 9
below it.

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh rules-trim dispatch` on `3b20e2f` and on
the story's tree, and compare the assertion titles. Every baseline title
**must** appear after, passing, either unchanged, or with `rules.md`
replaced by a home's name, or as one of the titles C-4 marks as changing.
Any other difference fails. RED cannot run the "after" half. **Owner:
GATES.** Paste the two counts per suite (floors today: `rules-trim` 186 (226 after RED),
`dispatch` 343 (354 after RED)) and the list of titles that changed. This is a comparison,
not a mutation.

**DV-1 result (GATES, 2026-12-17, orchestrator, on commit 91f9f46):** caught, as RED restated. `rules-trim: 217 passed, 9 failed`, the nine titles listed above, in that order; the file restored and verified; `bash scripts/mutate.sh --check` clean afterwards.

    === mutate: .claude/agents/test-developer.md (5 line(s) changed by /^\*\*When RED needs something the manifest cannot carry, it stops and says so\.\*\*$/,/^exactly the condition under which an agent i
    === mutate: running bash scripts/selftest.sh rules-trim ===
        FAIL HARNESS-155 AC-3: every moved rule's opening line is at column 0 of each home its rule moved to (8 checks; a procedure: home is read as procedure.md)
        FAIL rules_trim_problems over the real tree prints nothing: every rule kept, every case moved and pointed at
        FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing
        FAIL AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing
        FAIL AC-1 control: the real tree with cm.run.fast's paragraph removed from .claude/agents/feature-developer.md alone gives exactly one line, its consumer not given the rule's homes
        FAIL AC-5 control: a copy of the tree with the trigger line deleted from CLAUDE.md gives exactly the pointer line
        FAIL AC-1 control: the real tree with ru.red-manifest.stop's paragraph removed from procedure.md alone gives exactly one line, orchestrator:RED not given the rule's homes
        FAIL AC-3 control: the real tree with the opener "**RED may declare a test dependency, and only a test dependency.**" reworded in test-developer.md gives exactly one line
        FAIL AC-4 control: the real tree with "Three defences, cheapest first" to "load-bearing whether or not it looks it." cut from rules.md gives exactly one line
    rules-trim: 217 passed, 9 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_agents_test-developer.md.20261217T040558Z.1508.bak) ===

**DV-2 result (GATES, 2026-12-17, orchestrator):** holds. `VERBOSE=1 bash scripts/selftest.sh rules-trim dispatch` on `3b20e2f` (a detached worktree, since removed) and on 91f9f46, both exit 0, no FAIL; titles compared as sorted `ok` lines with `comm -23`.

    before (3b20e2f): rules-trim 186/0, dispatch 343/0
    after  (91f9f46): rules-trim 226/0, dispatch 354/0
    baseline titles absent after: 24; titles new after: 75

Each of the 24 is a title the Test plan marks as changing, with its replacement present and passing after: the 370-line cap and its "exactly 370 lines" control (now 285); "four sections" a case left (now two); HARNESS-092 AC-1 and AC-6 (the homes named; six pointer texts); the C-1 count line; HARNESS-154's four ceiling titles for lead-po.md, test-developer.md, parts RED and rules, and the C-6 ceiling rule (raised under PO-2); the corpus count (4 to 5); HARNESS-101's AC-7 control, its six "the section without" and two "still saying" titles (now one line per home of the model split); HARNESS-101 row_problems and HARNESS-102 AC-1 (now over both homes). No baseline title is gone without a Test plan entry; no floor went down.

Budget (`rules.md`, "Mutation work per story"): DV-1, and RED's one probe
of the scan.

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
- PLANNED re-check (2026-12-16): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override was stated in its brief. It re-planned the story against HARNESS-153 and 154 as merged (`3b20e2f`) and left PO-1 to PO-6 for the user.
- RED (2026-12-16/17): `test-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`), as the dispatch itself reports; no override in its brief. One dispatch, resumed once with the user's PO-7 decision.
- GREEN (2026-12-17): `feature-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`), as the dispatch itself reports; no override in its brief. Orchestrator check: `attest.sh check` `fresh`, exit 0, for `gates.sh` (log line 17, All required gates passed), for the seven story suites (`7 harness suite(s) passed.`) and for the other 31 suites (`31 harness suite(s) passed.`), so none was re-run; `git diff beb7f30 -- .claude/tests ':!.claude/tests/rules-map.conf'` empty; the hook and script edits are five comment lines, one line each; rules.md 18,171 bytes, 276 lines. Three further stale comments (lib.sh 140, 376; plan.sh 170) are outside C-3 and left for the diff review.
- DIFF-REVIEW round 1 (2026-12-17): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`). RED return R-1/R-2 (2026-12-17): `test-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`), one dispatch resumed once for the runs after the old self-test released the lock; no override in either brief.
- GREEN after return R-1/R-2 (2026-12-17): `feature-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`); carried round 1 findings 3 and 4; no override. Orchestrator check: `git diff 96fbb4c -- .claude/tests` empty; five comment or index lines changed in place; `attest.sh check` `fresh`, exit 0, for the eight-suite run and `gates.sh` (All required gates passed).
- DIFF-REVIEW round 2 (2026-12-17): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override.
- RED return R-3 (2026-12-17): `test-developer`, planned on `opus`, resolved Claude Opus 5.5 (`claude-opus-5-5`); no override. GREEN after R-3: a no-op, not dispatched (source untouched; the suites and `gates.sh --fast` fresh and green, verified by the orchestrator).
- DIFF-REVIEW round 3 (2026-12-17): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override. Verdict: Ship.

## Out of scope

- **`CLAUDE.md`** (HARNESS-154) and **`lead-po.md`'s orchestrating
  sections** (HARNESS-156).
- **"Portability" and "Mutation work per story".** They stay: `unclear`.
- **The three history sentences** (`ru.history`). They stay (PO-3).
- **Reclassifying a rule.** The consumer column is HARNESS-153's as merged.
- **The five comments that already cite text `rules.md` does not hold**
  (Notes).
- **The phase guard's denial text** (audit CX-1 proposed it as a home for
  the RED-manifest rule). It would change a hook every Bash call runs; the
  Test Developer's own definition is given to it on every call already.
- **Rewording a rule.** Moved whole.
- **Splitting `tdd-cycle`** (audit CX-3). Not planned in this round.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Level: the harness self-test suites (bash), where every assertion over these
files already lives. No gate in `project.conf` reads them (Context, "The gate
that fails if this story breaks"). Everything is over prose, so the
instrument is "grep for the shape" (`tdd-cycle`): whole lines, column-0
prefixes, normalised text, byte counts, and the checks' own whole-line
messages. Every criterion is mechanical (C-9); every expected value is a
literal of the Contract or a message of a check.

**Floors** (executed counts; raised in `floors.conf` and `floors.test.sh`,
none lowered):

| Suite | Before (3b20e2f) | After (RED) | In RED, this tree | Scratch copy with GREEN's moves |
|---|---|---|---|---|
| `rules-trim` | 186 | 226 | 211 passed, 15 failed | 226 passed, 0 failed |
| `dispatch` | 343 | 354 | 350 passed, 4 failed | 354 passed, 0 failed |
| `lib` | 356 | 356 | 356 passed, 0 failed (one comment line) | - |
| `phase-guard` | 388 | 388 | 388 passed, 0 failed (one comment line) | - |
| `sigpipe` | 91 | 91 | 91 passed, 0 failed (one comment line) | - |
| `policy` | 17 | 26, then 35 in R-1/R-2, then 44 in R-3 | 26 passed, 0 failed (C-10, PO-7); 35 passed, 0 failed after R-1/R-2 (outside copy of f7aa910); 44 passed, 0 failed after R-3 (worktree) | 26 passed, 0 failed; 35 after R-1/R-2; 44 after R-3 |
| `floors` | 9 | 9 | 9 passed, 0 failed | 9 passed, 0 failed |

### `rules-trim.test.sh`

HARNESS-087/092 block (the moved openers and pointers are read in their
homes; `rules_trim_problems` gains the home loop, `pointer_list_file` is new):

| Assertion (title) | AC | In RED |
|---|---|---|
| "C-1: 8 whole lines (6 headings, 2 table headers); HARNESS-155 C-4: 26 prefixes read in rules.md and 8 opener checks in the homes, 32 distinct opening lines in all; C-2: 11 needles; AC-3: 2 pointed sections; HARNESS-092 C-1, HARNESS-155 PO-5: 6 pointer texts in rules.md and 3 in the homes, 8 pointers in all" `8 26 8 32 11 2 6 3 8` (was `8 32 11 4 8`) | AC-3, AC-5 | pass |
| "HARNESS-155 PO-5: HARNESS-092's eight pointer texts are the two that left with their rules, in their old order, then the six rules.md keeps" (new) | AC-5 | pass |
| "AC-1: rules.md is at most 285 lines" (was 370) | AC-7 | **red** (370 lines) |
| "AC-2: rules.md keeps every C-1 heading, table header and rule opener" (unchanged, over the 26) | AC-3, AC-4 | pass |
| "AC-3: each of the two sections of rules.md a case left, and that kept its rule, points at reference/cases.md" (was "four sections") | AC-5 | pass on arrival (both sections still point) |
| "HARNESS-092 AC-6, HARNESS-155 PO-5: the pointer texts of rules.md are the last six of C-1's eight, in file order" (was "exactly C-1's eight") | AC-5 | **red** (eight today) |
| "HARNESS-155 AC-5: <home> holds the pointer "<text>" its moved rule carried, and no other" x3 (test-developer.md, lead-po.md, procedure.md) | AC-5 | **red** x3 |
| "HARNESS-092 AC-1: every pointer in rules.md and in the homes of the moved rules names a ## heading of cases.md" (title names the homes) | AC-5 | pass on arrival (the homes hold no pointer yet; earned by "h155-ptr-bad" below) |
| "HARNESS-155 AC-3: every moved rule's opening line is at column 0 of each home its rule moved to (8 checks; ...)" (new) | AC-3 | **red** |
| "rules_trim_problems over the real tree prints nothing ..." (unchanged) | AC-3, AC-5, AC-7 | **red** |
| "a rules.md of exactly 285 lines is within the cap" (title follows CAP) | AC-7 | pass |
| "a wrapped opener whose first line is broken differently is reported: GREEN keeps today's break" (control now in the fixture's lead-po.md; expected line names it) | AC-3 | pass |
| "a section whose pointer moved to the next section is reported, naming the section" (value: `Mutation work per story`) | AC-5 | pass |
| "HARNESS-155 AC-3: an opener reworded in its home is reported once, with the home's path" | AC-3 | pass |
| "HARNESS-155 AC-3: an opener of a two-home rule missing from one home is reported for that home only" | AC-3 | pass |
| "HARNESS-155 AC-3: a home's opener is pinned at column 0: an indented copy does not count" | AC-3 | pass |
| "HARNESS-155 AC-3: an opener left in rules.md and not in its home is missing from the home: rules.md does not stand in for it" | AC-3 | pass |
| "HARNESS-155 AC-3: with no test-developer.md, each of its five openers is reported, in list order" | AC-3 | pass |
| "HARNESS-155 AC-5: a wrapped pointer in a home that names a ## heading of cases.md is silent, and is extracted whole" | AC-5 | pass |
| "HARNESS-155 AC-5: a pointer in a home that names no ## heading is reported once, with the home's path" | AC-5 | pass |
| "HARNESS-155 C-4: the home lines come after the rules.md lines and before cases.md's, homes in the order test-developer, lead-po, procedure, each its openers then its pointers" | AC-3, AC-5 | pass |

HARNESS-153/154 block:

| Assertion (title) | AC | In RED |
|---|---|---|
| "AC-5: the real registry's rule rows equal RULE_ROWS, row for row" (RULE_ROWS holds C-1's five rows) | AC-1 | **red** |
| "AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row" (unchanged; follows RULE_ROWS) | AC-2 | **red** (follows the real registry) |
| "AC-6: the count does not grow with the corpus: 5 over the 91-unit real tree (one mkdir, four bash for its four procedure parts), 0 over the three-unit fixture" (was 4) | C-4 | **red** (`4 0`) |
| the two "AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted / as the template ..." (unchanged) | AC-1, AC-4 | pass (old registry, old tree: consistent); DV-1 earns them |
| "C-6, HARNESS-155 C-6: three agent ceilings are their fdaa67b baseline + 1200 and seven part ceilings their fdaa67b baseline + 1500; test-developer.md, lead-po.md and parts RED and rules are their 3b20e2f size + 3700, 3000, 600 and 2500" (was "every agent ceiling ... + 1200 ...") | AC-7 | pass |
| "AC-6: .claude/agents/test-developer.md grew by at most 3700 bytes over its 13685 at 3b20e2f (ceiling 17385)", "... lead-po.md ... 3000 ... 18749 ... (ceiling 21749)", "AC-6: procedure part RED grew by at most 600 bytes over its 2431 at 3b20e2f (ceiling 3031)", "... part rules ... 2500 ... 4819 ... (ceiling 7319)" (titles follow the rows; the other ten are word for word) | AC-7 | pass on arrival (files are smaller today); earned by the AC-7 one-byte-over control and the RED-part 1,600-byte control |
| "AC-6 control: the RED part (the RED → GREEN block) with 1,600 bytes added is over its ceiling" (ceiling read from the table: 3031) | AC-7 | pass |

HARNESS-155 block (new):

| Assertion (title) | AC | In RED |
|---|---|---|
| "C-3: eleven old-address needles for rules.md; AC-4: the eight rules that stay are 39 units of RULE_UNITS" `11 \| 8 39` | AC-4, AC-6 | pass |
| "AC-4: in RULE_ROWS each of the eight rules that stay has rules.md as its only home" `8` | AC-4 | pass |
| "C-1: RULE_ROWS homes the five moved rules in C-1's homes, in C-1's order, and nothing of them in rules.md" | AC-1 | pass |
| "AC-1 control: the real tree with ru.red-manifest.stop's paragraph removed from procedure.md alone gives exactly one line, orchestrator:RED not given the rule's homes" | AC-1 | **red** (control over a copy of the real tree; nothing moved yet) |
| "AC-2 (PO-3): ru.portability, ru.history and ru.mutation-budget still have rules.md as their only home" | AC-2 | pass on arrival; earned by the second control below |
| "AC-2 control: the expectation differs from RULE_CONSUMERS in exactly the ru.models row" | AC-2 | pass |
| "AC-2 control: a copy of the registry with role:lead-po removed from ru.models no longer equals RULE_CONSUMERS: it differs in exactly that row" | AC-2 | pass |
| "AC-2 control: a copy of the registry giving ru.history a second home is no longer the three rows" | AC-2 | pass |
| "AC-3 control: the real tree with the opener "**RED may declare ...**" reworded in test-developer.md gives exactly one line" | AC-3 | **red** (control over a copy of the real tree) |
| "AC-4 control: the real tree with "Three defences, cheapest first" to "load-bearing whether or not it looks it." cut from rules.md gives exactly one line" | AC-4 | pass on arrival: the old registry and tree are consistent, so the cut gives exactly `ru.non-negotiables/5: not in rules.md` today too; it is itself the control for HARNESS-153's two real-tree verdicts |
| "AC-6: no file under .claude or scripts points at text rules.md no longer holds" | AC-6 | **red** with exactly C-3's three lines |
| "AC-6 control: a fixture file holding the line `rules.md`, "RED may declare a test dependency" gives exactly one line" | AC-6 | pass |
| "AC-6, C-3: each of the eleven needles, on a line with rules.md, is one line per file, in LC_ALL=C path order" | AC-6 | pass |
| "C-3: one argument is HARNESS-154's scan, unchanged; a name and needles scan for that name alone (one-argument \| rules.md)" | AC-6 | pass |
| "AC-6, C-3: a needle without rules.md, a needle in another case, a section that stays, a citation split over two lines (the known limit) and rules.md alone are not old addresses" | AC-6 | pass |
| "C-3: a name given with no needles finds nothing" | AC-6 | pass |
| "C-3: a needle is a fixed string: `**The per-phase plan` matches itself and not a line with one star" | AC-6 | pass |
| "AC-6: .claude/agents/<agent>.md still cites `.claude/harness/rules.md` says why, and says that the orchestrator records the model it actually resolved" x5 | AC-6 | pass on arrival (the citations are not written by this story; they are the claim AC-6 keeps true) |
| "AC-6: rules.md holds ru.models.why's sentence (...) and C-2's "records the model each dispatch resolved to", each exactly once" `1 1` | AC-6 | **red** (`1 0`) |
| "AC-6 control: C-2's words are found wrapped across lines, and ru.models.why's sentence is not found in a file without it" `1 0` | AC-6 | pass |
| "AC-7: rules.md is at most 18500 bytes (PO-4; C-2 gives 18171)" | AC-7 | **red** (23987) |
| "AC-7 control: a file of 18501 bytes is over 18500, one of 18500 is within" | AC-7 | pass |
| "AC-7 control: one byte over each raised agent-file ceiling is over it, the ceiling itself within" | AC-7 | pass |

### `dispatch.test.sh` (`row_problems` reads the split in two homes)

| Before (title) | After |
|---|---|
| "HARNESS-101: row_problems over the real tree prints nothing: ... rules.md's model section states the 2026-11-11 split; ... and rules.md's model section names ADJUDICATE" | the same title with "the model split in lead-po.md and in procedure.md states the 2026-11-11 split (HARNESS-155: it left rules.md, which keeps the section heading)" and "the model split in both homes names ADJUDICATE" - **red** in RED |
| "HARNESS-102 AC-1: rules.md's # The model each agent runs on, over the real tree, names ADJUDICATE among the fable rows" `0` | "HARNESS-102 AC-1: <home>'s model split, over the real tree, names ADJUDICATE among the fable rows (its does-not-say line \| its has-no-split line)" `0 0`, x2 homes - **red** x2 |
| (new) | "HARNESS-155 AC-5 control: the real tree with 2026-11-11 removed from the split's paragraphs in lead-po.md alone gives exactly one line" - **red** (control over a copy of the real tree) |
| "HARNESS-101: a CRLF checkout reads the same as an LF one: silent" | unchanged title; procedure.md converted too |
| "HARNESS-101 AC-7 control: the section as it reads today gives the five "does not say" lines and both old-split lines" | "HARNESS-101 AC-7 control, HARNESS-155: the model split as it read before 2026-11-11, in both homes, gives each home its six "does not say" lines and both old-split lines" |
| "HARNESS-101 AC-7: the section without `<w>` gives exactly the one line (the sections around it carry it)" x6 | "HARNESS-101 AC-7, HARNESS-155: the model split without `<w>` gives one line per home, lead-po.md then procedure.md (the text around it carries it)" x6 |
| "HARNESS-101 AC-7: the section still saying `<w>` gives exactly the one line" x2 | "HARNESS-101 AC-7, HARNESS-155: the model split still saying `<w>` gives one line per home" x2 |
| "HARNESS-101 AC-7: no line exactly `# The model each agent runs on` gives the one line" | unchanged |
| (new) | "HARNESS-155 AC-5: 2026-11-11 taken out of lead-po.md's split alone gives exactly that home's line: the same word before and after the split does not count" |
| (new) | "HARNESS-155 AC-5: <home> without a line beginning `The roles split by kind of work,` has no model split: one line, and its needles elsewhere do not count" x2 |
| (new) | "HARNESS-155 AC-5: the split's first line is pinned at column 0: an indented one is no split" |
| (new) | "HARNESS-155 AC-5: with no paragraph beginning `**The per-phase plan is` after it, lead-po.md's split still ends at the next heading, and the needles under that heading do not count" |
| (new) | "HARNESS-155 AC-5 control: the same lead-po.md with DIFF-REVIEW and ADJUDICATE taken out of the split gives those two lines: the heading's text was not read" |
| (new) | "HARNESS-155 (C-4): the real-tree ADJUDICATE needles are red on a fixture whose split lacks it, in each home (does-not-say \| has-no-split)" `1 0 1 0` |
| (new) | "HARNESS-155 (C-4): and a home with no split at all is red on the second count, not silently 0 0 (procedure.md: does-not-say \| has-no-split)" `0 1` |
| (new, in the loop) | "HARNESS-101: a missing .claude/harness/procedure.md gives only `file is missing`" |
| "HARNESS-101: a tree with today's wording in all six files prints all 34 lines (...)" | "HARNESS-101: a tree with today's wording in all seven files prints all 42 lines (31 at HARNESS-101, three more for HARNESS-102 AC-9, AC-10 and the ADJUDICATE needle, and eight more since HARNESS-155 reads the split in two homes), file by file in C-3's order" |

Every new or changed dispatch fixture case passes in RED: they are fixtures
built compliant by construction, with one site regressed.

### `lib.test.sh`, `phase-guard.test.sh`, `sigpipe.test.sh`

One comment line each (C-3, as amended): lines 850, 1147 and 645 name
`agents/test-developer.md` in place of `rules.md`; no line added or
removed, no assertion touched.

### `policy.test.sh` (C-10, PO-7; added in RED)

`policy_problems` now refuses a *dispatch* of the mutation tester, using
`dispatches_mutation_tester` and `DISPATCH_RES`, where before it refused
the bare name. The `--gate mutation` refusal and the message are unchanged.
The existing case "/advance-story dispatching mutation-tester" is unchanged
and still passes. New cases, all passing on this tree:

| Assertion (title) | Value |
|---|---|
| "HARNESS-155 PO-7: ru.models' list of agents and their models, in procedure.md, names mutation-tester and dispatches nothing: silent" | empty |
| "HARNESS-155 PO-7: a dispatch wrapped across lines in procedure.md, beside the mention, is refused: exactly one line, naming /advance-story" | the advance-story line |
| "HARNESS-155 PO-7: /complete-story saying "<spelling>" is a dispatch: exactly one line" x4 (`Delegate to the **mutation-tester** subagent.`, ``Dispatch a **fresh** `mutation-tester` ...``, ``Then a `mutation-tester` dispatch ...``, `... subagent_type: mutation-tester.`) | the complete-story line |
| "HARNESS-155 PO-7: a negated dispatch (`Never dispatch`, `do not delegate to`) is not a dispatch: silent" | empty |
| "HARNESS-155 PO-7: `Do **not**` wrapped before `dispatch the **mutation-tester** subagent` is a negation for both needles: silent" | empty |
| "HARNESS-155 PO-7: the name in a list, with no dispatch verb before it and no subagent after it, is silent" | empty |
| "HARNESS-155 R-1: /complete-story saying "<spelling>" is a dispatch: exactly one line" x4 (``A failing gate or suite goes to a `mutation-tester` on the GATES row.``, ``Then dispatch it to a `mutation-tester` on the GATES row.``, ``The claim is judged by a fresh `opus` dispatch, a `mutation-tester` on the GATES row.``, `A fix goes the same way in two\ndispatches: the mutation-tester makes its edits and returns.`) | the complete-story line |
| "HARNESS-155 R-1: procedure.md's `goes to` wrapped before `a **mutation-tester** on the GATES row`, beside the ru.models mention, is a dispatch: exactly one line, naming /advance-story" | the advance-story line |
| "HARNESS-155 R-2: `not` in a condition before the dispatch (`If the record is not fresh, dispatch the **mutation-tester** subagent.`) is still a dispatch: exactly one line" | the complete-story line |
| "HARNESS-155 R-2: procedure.md's `could not fix` then `goes back to the **mutation-tester**` is a dispatch: exactly one line, naming /advance-story" | the advance-story line |
| "HARNESS-155 R-2: `Do not hand it off to` and `never send it to` the mutation-tester are negated dispatches: silent" | empty |
| "HARNESS-155 R-2: `no `mutation-tester` dispatch` is a negated dispatch: silent" | empty |

The nine R-1/R-2 rows were added on the return to RED (2026-12-17); no
earlier title changed, so DV-2's comparison gains nine titles and loses
none. Count 26 -> 35, `policy: 35 passed, 0 failed` on a `git archive`
copy of f7aa910 outside the worktree. They are earned in `## Regressions`
R-1 and R-2: each refusing case goes red with its needle or the narrower
negation removed, and each new silent case goes red with what makes it
silent removed: `no ... dispatch` with the first-word check off (34/1),
`hand it off to` / `send it to` with needle 4's particles removed (34/1,
that case alone, on the outside copy), and
the two real-line probes are written there as `mutate.sh` commands for the
next dispatch.

How each is earned:

- **The silent cases are earned by probe 2 in `## Gate probes`.** With the
  old bare needle put back, all four go red.
- **The refusal on the real tree is earned by probe 1.** A real dispatch
  line in `procedure.md` was mutated, and the real-tree assertion went red.
- **The refusing fixture cases were watched red on first run.** They
  assert the line that the compliant fixture does not print.

#### R-3 (return to RED, 2026-12-17, PO-8): the allow-list

*The table above and the paragraph after it describe PO-7 and R-1/R-2; R-3
supersedes the rows marked below.* `policy_problems` now refuses every
`mutation-tester` in the text `/advance-story` and `/complete-story` read,
except the exact flattened `ru.models` sentence (`ALLOWED_MENTIONS`,
`names_mutation_tester`; C-10 as amended in R-3). `DISPATCH_RES`,
`dispatches_mutation_tester` and `negated` are gone. The message and the
`--gate mutation` refusal are unchanged; so is every row above that is
not listed here.

Rows whose expectation and title changed (silent before, now the
complete-story line):

| Title before | Title now | Value now |
|---|---|---|
| "HARNESS-155 PO-7: a negated dispatch (`Never dispatch`, `do not delegate to`) is not a dispatch: silent" | "HARNESS-155 R-3: a negated dispatch (`Never dispatch`, `do not delegate to`) is a mention outside the allow-list: exactly one line" | the complete-story line |
| "HARNESS-155 PO-7: `Do **not**` wrapped before `dispatch the **mutation-tester** subagent` is a negation for both needles: silent" | "HARNESS-155 R-3: `Do **not**` wrapped before `dispatch the **mutation-tester** subagent` is a mention outside the allow-list: exactly one line" | the complete-story line |
| "HARNESS-155 PO-7: the name in a list, with no dispatch verb before it and no subagent after it, is silent" | "HARNESS-155 R-3: the name in a list that is not the allowed ru.models sentence is refused: exactly one line" | the complete-story line |
| "HARNESS-155 R-2: `Do not hand it off to` and `never send it to` the mutation-tester are negated dispatches: silent" | "HARNESS-155 R-3: `Do not hand it off to` and `never send it to` the mutation-tester are mentions outside the allow-list: exactly one line" | the complete-story line |
| "HARNESS-155 R-2: `no `mutation-tester` dispatch` is a negated dispatch: silent" | "HARNESS-155 R-3: `no `mutation-tester` dispatch` is a mention outside the allow-list: exactly one line" | the complete-story line |

New rows:

| Assertion (title) | Value |
|---|---|
| "HARNESS-155 R-3: the allowed ru.models sentence wrapped differently (a tab, CRLF, other line breaks) is still the allowed sentence: silent" | empty |
| "HARNESS-155 R-3: a near-copy of the allowed sentence with one word changed (`declare `fable`, as do ... `mutation-tester``) is refused: exactly one line, naming /advance-story" | the advance-story line |
| "HARNESS-155 R-3: /complete-story saying "<spelling>" is refused: exactly one line" x3 (``GATES takes GATES' own routes: the mutation-tester, or RED.``, ``and takes its own routes now (the mutation-tester, or RED).``, ``the fresh `fable` dispatch that judged the claim, a `mutation-tester` on the ADJUDICATE row.``) | the complete-story line |
| "HARNESS-155 R-3: /complete-story saying "<spelling>" is refused: exactly one line" x4 (`When the audit has not run, a mutation-tester subagent is started.`, `Do not wait: the **mutation-tester** subagent runs next.`, `If the gate is not green the mutation-tester subagent takes it.`, ``What the failure dispatch could not fix, the `mutation-tester` subagent takes.``) | the complete-story line |

None of these titles is in the baseline (3b20e2f): every one renamed was
added by this story, so DV-2's comparison against the baseline is
unaffected; against f7aa910 it loses five titles and gains fourteen, each
listed here. Count 35 -> 44, `policy: 44 passed, 0 failed` in the worktree;
floor 35 -> 44 in `floors.conf` and `floors.test.sh`. Earned in
`## Regressions` R-3.

### Title comparison for DV-2 (preview, not the GATES run)

Measured on two scratch copies outside the repository with
`VERBOSE=1 bash .claude/tests/<suite>.test.sh`: one of `3b20e2f`
(`git archive`), one with GREEN's moves made by hand and RED's suites.
Baseline titles absent after: **rules-trim 12, dispatch 12**, every one of
them a title the two tables above list as changing (the five HARNESS-154
AC-6 titles count as four rows changed plus the control's unchanged title;
the C-1/C-6/CAP/AC-3/HARNESS-092 titles; the HARNESS-101 AC-7 titles, the
34-line title, the real-tree title and the ADJUDICATE title). No other
baseline title is missing. Counts: rules-trim 186 -> 226, dispatch 343 ->
354, all passing on the scratch copy.

## Handoff: RED -> GREEN

Written by the test-developer, 2026-12-16. Resolved model: Opus 5.5
(`claude-opus-5-5`); the definition declares `opus`, no override was given.
Nothing is committed and the phase is still RED.

### The policy conflict: found in RED and resolved by PO-7 (C-10)

GREEN's moves, made by hand on a scratch copy, turned the `policy` suite
red. `ru.models`, pasted into `procedure.md`, names `mutation-tester` in a
list of agents and their models, and the old guard refused that bare
string anywhere `/advance-story` reads. The user chose to sharpen the guard
(PO-7). RED changed `policy.test.sh` (C-10):

- It refuses a dispatch: a verb such as `dispatch` followed by the agent,
  the agent followed by `subagent` or `dispatch`, or `subagent_type:`.
- It lets a mention or a negated dispatch pass.
- Nine fixture cases were added, and the floor goes from 17 to 26.

Results:

- On this tree: `policy: 26 passed, 0 failed`.
- On the scratch copy with GREEN's moves, where `procedure.md` holds the
  sentence: `policy: 26 passed, 0 failed` and `floors: 9 passed, 0 failed`.
- `## Gate probes` holds the two probes. The first is a real dispatch line
  in `procedure.md` mutated with `mutate.sh`, which turns the real-tree
  assertion red. The second puts the old bare needle back, which turns the
  four silent cases red.

**GREEN writes nothing for this.** The ru.models paragraph is pasted word
for word, as C-1 says.

### Commands

    bash scripts/selftest.sh rules-trim dispatch lib phase-guard sigpipe policy floors

This tree's run, through attest (after PO-7):

    last:     2 of 7 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261217T031130Z.1253.log   (status: ok, exit 1, tree c7e23a6d72dfe378f73079652ef15ebff92d3e63; `attest.sh check` says fresh)

`bash scripts/attest.sh -- bash scripts/gates.sh --fast`, re-run on the same
tree:

    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261217T032226Z.56638.log

The earlier records, made before PO-7 on tree `c9bc10e6...`, are now stale:
`20261216T180952Z.3228.log` and `20261216T182037Z.177169.log`.

Only the two suites that judge the moved text are red: `rules-trim` (211
passed, 15 failed) and `dispatch` (350 passed, 4 failed). Each is also below
its raised floor, 211 against 226 and 350 against 354, because a failed
assertion does not count as a pass. The log has 19 `FAIL` lines in all.
`lib` 356/0, `phase-guard` 388/0, `sigpipe` 91/0, `policy` 26/0 and
`floors` 9/0 are green.

Every suite loads, so every assertion ran, including every control below.
Each control printed a value against this tree; none was skipped by a
suite failing at import.

Other suites, run without attest. On this tree, `selftest-needed` gave
1577 passed and 0 failed (run again after PO-7: the same), so its lists did not move, and `procedure` gave
744 passed and 0 failed. On the scratch copy, the 27 suites that
`--suites` can reach (it prints `all` for that diff, because of `lib.sh`)
were all 0 failed except `policy`, before PO-7; with C-10's guard it is 26/0 there too. That includes
`procedure` 744, `selftest-needed` 1577, `dispatch` 354 and `rules-trim`
226.

### Why these are the right failures (verbatim, from the log above)

Every red is over the real tree, or a copy of it, where nothing has moved yet:

    FAIL HARNESS-101: row_problems over the real tree prints nothing: advance-story's PLANNED → RED ...
         expected:
         actual:   .claude/agents/lead-po.md: has no model split
         .claude/harness/procedure.md: has no model split
    FAIL HARNESS-102 AC-1: .claude/agents/lead-po.md's model split, over the real tree, names ADJUDICATE among the fable rows (its does-not-say line | its has-no-split line)
         expected: 0 0
         actual:   0 1
    FAIL HARNESS-102 AC-1: .claude/harness/procedure.md's model split, over the real tree, names ADJUDICATE among the fable rows (its does-not-say line | its has-no-split line)
         expected: 0 0
         actual:   0 1
    FAIL HARNESS-155 AC-5 control: the real tree with 2026-11-11 removed from the split's paragraphs in lead-po.md alone gives exactly one line
         expected: .claude/agents/lead-po.md: the model split does not say `2026-11-11`
         actual:   .claude/agents/lead-po.md: has no model split
         .claude/harness/procedure.md: has no model split
    dispatch: 350 passed, 4 failed

    FAIL AC-1: rules.md is at most 285 lines
         actual:   rules.md: 370 lines, the cap is 285
    FAIL HARNESS-092 AC-6, HARNESS-155 PO-5: the pointer texts of rules.md are the last six of C-1's eight, in file order
         expected: Four needles that could not fail ... HARNESS-014: eighteen mutations, no defect   (six)
         actual:   Four private copies of "a source module"
         "The default model" against itself
         Four needles that could not fail ... HARNESS-014: eighteen mutations, no defect            (eight)
    FAIL HARNESS-155 AC-5: .claude/agents/test-developer.md holds the pointer "Four private copies of "a source module"" its moved rule carried, and no other
         expected: Four private copies of "a source module"
         actual:
    FAIL HARNESS-155 AC-5: .claude/agents/lead-po.md holds the pointer ""The default model" against itself" ...   (actual: empty)
    FAIL HARNESS-155 AC-5: .claude/harness/procedure.md holds the pointer ""The default model" against itself" ... (actual: empty)
    FAIL HARNESS-155 AC-3: every moved rule's opening line is at column 0 of each home its rule moved to (8 checks; ...)
         actual:   .claude/agents/test-developer.md: missing line "**A test that needs this answer asks for it; it does not reimplement it.**"
         .claude/agents/test-developer.md: missing line "**RED may declare a test dependency, and only a test dependency.**"
         .claude/agents/test-developer.md: missing line "- **Lockfiles are permitted unchecked.**"
         .claude/agents/test-developer.md: missing line "- **Some ecosystems have no in-file split at all**"
         .claude/agents/test-developer.md: missing line "**When RED needs something the manifest cannot carry, it stops and says so.**"
         .claude/agents/lead-po.md: missing line "**The per-phase plan is `.claude/harness/models.conf`, not a judgement made"
         .claude/harness/procedure.md: missing line "**When RED needs something the manifest cannot carry, it stops and says so.**"
         .claude/harness/procedure.md: missing line "**The per-phase plan is `.claude/harness/models.conf`, not a judgement made"
    FAIL rules_trim_problems over the real tree prints nothing: every rule kept, every case moved and pointed at
         actual:   rules.md: 370 lines, the cap is 285
         (then the eight missing-line lines above, then the three home pointer lines)
    FAIL AC-5: the real registry's rule rows equal RULE_ROWS, row for row
         expected: ... ru.bootstrap | role:lead-po | .claude/agents/lead-po.md ...
         actual:   ... ru.bootstrap | role:lead-po | rules.md ...   (the five C-1 rows differ, nothing else)
    FAIL AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row
         (follows RULE_ROWS: it is green when the registry is)
    FAIL AC-6: the count does not grow with the corpus: 5 over the 91-unit real tree (one mkdir, four bash for its four procedure parts), 0 over the three-unit fixture
         expected: 5 0
         actual:   4 0
    FAIL AC-1 control: the real tree with ru.red-manifest.stop's paragraph removed from procedure.md alone gives exactly one line, orchestrator:RED not given the rule's homes
         expected: ru.red-manifest.stop: orchestrator:RED is not given .claude/agents/test-developer.md, procedure:RED
         actual:
    FAIL AC-3 control: the real tree with the opener "**RED may declare a test dependency, and only a test dependency.**" reworded in test-developer.md gives exactly one line
         expected: .claude/agents/test-developer.md: missing line "**RED may declare a test dependency, and only a test dependency.**"
         actual:   rules.md: 370 lines, the cap is 285
         (then the eight missing-line lines)
    FAIL AC-6: no file under .claude or scripts points at text rules.md no longer holds
         expected:
         actual:   .claude/hooks/lib.sh: points at text rules.md no longer holds
         .claude/hooks/phase-guard.sh: points at text rules.md no longer holds
         scripts/plan.sh: points at text rules.md no longer holds
    FAIL AC-6: rules.md holds ru.models.why's sentence ("Every definition in .claude/agents/ declares model: ...") and C-2's "records the model each dispatch resolved to", each exactly once
         expected: 1 1
         actual:   1 0
    FAIL AC-7: rules.md is at most 18500 bytes (PO-4; C-2 gives 18171)
         expected: within
         actual:   23987 bytes, over 18500
    rules-trim: 211 passed, 15 failed

All of these are the criteria's own lines, and none is a load error.

**AC-6's real-tree scan prints exactly C-3's referrers, as amended.** These
are `lib.sh` (lines 434 and 742, one file line), `phase-guard.sh:249`, and
`scripts/plan.sh:104`. The last one is a referrer the plan missed; C-3,
Writes and `touches:` now list it. `scripts/check-sigpipe.sh:76-77` is
split over two lines, so the scan cannot see it (the known limit). GREEN
changes it all the same. RED's three suite comments are already changed.

### Files RED touched

- `.claude/tests/rules-trim.test.sh`
- `.claude/tests/dispatch.test.sh`
- `.claude/tests/lib.test.sh` (line 850, comment)
- `.claude/tests/phase-guard.test.sh` (line 1147, comment)
- `.claude/tests/sigpipe.test.sh` (line 645, comment)
- `.claude/tests/floors.conf` (rules-trim 186 -> 226, dispatch 343 -> 354, policy 17 -> 26, each with a comment paragraph)
- `.claude/tests/floors.test.sh` (the same two `COUNTS`, and policy 17 -> 26)
- `.claude/tests/policy.test.sh` (C-10, PO-7: the guard refuses a dispatch, not a mention; nine fixture cases)
- `docs/backlog/stories/HARNESS-155.md`: the Contract amendments marked
  "*Amended in RED*" in C-3 and C-4, `scripts/plan.sh` added to Writes,
  C-0's GREEN row and `touches:`, DV-1 restated, the DV-2 floors, `## Test
  plan`, this section, and for PO-7: C-10, `policy.test.sh` in Writes,
  `touches:`, C-0's RED row and the classify note, and `## Gate probes`

RED did not touch any of GREEN's files.

### The shape the tests pin (fact, not suggestion)

The tests import no module. They read files by path, and those paths are
the shape:

- `rules.md` must have at most 285 lines and at most 18,500 bytes. It must
  keep the 8 whole lines (`WHOLE`) and 26 column-0 openers (`PREFIXES`).
- It must hold `ru.models.why`'s sentence once, and the words "records the
  model each dispatch resolved to" once. These are compared after flattening
  whitespace, so a line break may fall anywhere.
- It must hold exactly six pointer texts, in this order: "Four needles that
  could not fail", "Three guards green over a tree they could not see"
  twice, "Negative zero: narrow the generator, not the comparison", "A
  backup that went to an unset $TMPDIR", and "HARNESS-014: eighteen
  mutations, no defect".
- `# Non-negotiables` and `# Mutation work per story` must still point at
  `reference/cases.md`.
- The heading `# The model each agent runs on` stays (`RU_HEAD`).

`.claude/agents/test-developer.md` must have these five openers at column 0,
spelled exactly as in `rules.md` today:

- `**A test that needs this answer asks for it; it does not reimplement it.**`
- `**RED may declare a test dependency, and only a test dependency.**`
- `- **Lockfiles are permitted unchecked.**`
- `- **Some ecosystems have no in-file split at all**`
- `**When RED needs something the manifest cannot carry, it stops and says so.**`

Its only cases.md pointer must be `` `reference/cases.md`, "Four private
copies of "a source module"" ``.

`.claude/agents/lead-po.md` must have the per-phase-plan opener at column 0
(`` **The per-phase plan is `.claude/harness/models.conf`, not a judgement
made ``, with today's line break) and the pointer `"The default model"
against itself` and no other. Its model split runs from the line beginning
`The roles split by kind of work,` to the blank line after the paragraph
beginning `**The per-phase plan is`. It stops early at any line beginning
`#`. The split must contain `advance-story`, `complete-story`,
`security-audit`, `DIFF-REVIEW`, `2026-11-11` and `ADJUDICATE`. It must not
contain `and the orchestrating commands` or `PLANNED and REVIEW on`.

`.claude/harness/procedure.md` has the same requirements as `lead-po.md`
(stop opener, plan opener, pointer, model split), and it is read whole. In
addition, `rules_map_problems` needs the stop paragraph inside part `RED`
and `ru.models` inside part `rules`. Those parts are judged by
`procedure.sh`'s markers.

`.claude/tests/rules-map.conf`'s five rows must be exactly C-1's block. The
test compares them through `rules_map_rows`, so the spacing is free.

Size ceilings, all measured with `wc -c`:

| File or part | Ceiling | Scratch measurement |
|---|---|---|
| `test-developer.md` | 17,385 | 17,199 |
| `lead-po.md` | 21,749 | 21,519 |
| part RED | 3,031 | 2,799 |
| part rules | 7,319 | 7,144 |
| other files and parts | HARNESS-154's ceilings | inside them |

In the scratch copy, the other parts measured: head 2301, PLANNED 8649,
GREEN 7696, GATES 13275, REVIEW 3102, returns 3291 and finish 339.

No line on the old-address scan's real-tree run may hold `rules.md`
together with any of the 11 needles in C-3. The five agent files' line
"`.claude/harness/rules.md` says why, and says that the orchestrator records
the model it actually resolved" must stay as it is.

The tests do **not** constrain:

- where inside a home a paragraph sits. The registry decides that only by
  part, for `procedure.md`.
- the wording of C-2's two new paragraphs, beyond "records the model each
  dispatch resolved to" and the byte and line caps.
- `cases.md`'s lines 3-8, 12 and 25, or `rules-map.conf`'s header lines
  44-48. C-2 and C-0 require GREEN to write them, but no assertion reads
  them.
- `VERSION`.

### What GREEN must write (proven on a scratch copy outside the repo)

`C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\green-moves.sh <root>`
makes exactly these moves on a copy of `3b20e2f`. With RED's suites copied
in, that copy gives `rules-trim: 226 passed, 0 failed` and `dispatch: 354
passed, 0 failed`. The moves:

1. **`rules.md` (C-2).** Keep lines 1-21. Write the line "writes source,
   tests and config directly, under SCAFFOLD." Keep 29-46 and 80-83. Add a
   blank line, P1 (C-2 item 3, verbatim) and another blank line. Keep
   118-133. Add P2 (C-2 item 4, verbatim) and a blank line. Keep 165 to the
   end. Result: 18,171 bytes and 276 lines.
2. **`lead-po.md`.** After line 36 (the blank line that ends its own
   bootstrap paragraph), paste "That is the only time" followed by
   `rules.md` 23-28, then a blank line. Before `## Orchestrating` (the end
   of "## When you are dispatched inside a story"), paste `rules.md` 84-116
   (the three `ru.models` paragraphs, starting at "The roles split by kind
   of work,"), then a blank line.
3. **`test-developer.md`.** Before `## Budget every timeout in the file,
   hooks included`, paste `rules.md` 47-78 (classify), then a blank line.
   Before `## A verification you cannot run, you decline in writing`, paste
   134-157 (manifest), a blank line, 159-163 (stop) and a blank line.
4. **`procedure.md`.** Before the line beginning `**GREEN → GATES.**`, paste
   159-163 and a blank line. Before the line beginning `Finish by
   reporting`, paste 84-116 and a blank line.
5. **`rules-map.conf`.** Replace the five rows with C-1's block. Rewrite
   header lines 44-48 to say what is now true (not tested).
6. **Comments (C-3).** Each change replaces words within a line; no line is
   added or removed.
   - `lib.sh:434`: `rules.md` becomes `.claude/agents/test-developer.md`.
   - `lib.sh:742`: "rules.md already states" becomes
     "`.claude/agents/test-developer.md` states".
   - `phase-guard.sh:249`: the same change as `lib.sh:742`.
   - `check-sigpipe.sh:76`: `(rules.md, "A test` becomes
     `(.claude/agents/test-developer.md, "A test`.
   - `scripts/plan.sh:104`: `would fight. rules.md: a test that needs this`
     becomes `would fight. .claude/agents/test-developer.md: a test that
     needs this`.
7. **`cases.md`.** Lines 3-8, 12 and 25, as C-2 says. No heading changes.
8. **`VERSION`.** 177 becomes 178.

**Line numbers are `rules.md`'s at `3b20e2f`, before it is cut.** Take the
paragraphs out of the original before writing the new file, as the script
does with a saved copy.

### Passed on arrival, and what earns each

- "AC-3: each of the two sections ... points at reference/cases.md" passes
  on arrival, because both sections still point. It is earned by the
  fixture case "a section whose pointer moved to the next section is
  reported", which goes red when `Mutation work per story` loses its
  pointer.
- "HARNESS-092 AC-1: every pointer in rules.md and in the homes ..." passes
  on arrival, because the homes hold no pointer yet. It is earned by
  "HARNESS-155 AC-5: a pointer in a home that names no ## heading is
  reported once, with the home's path".
- The two "rules_map_problems over the real tree" verdicts and the HARNESS-155
  AC-4 control pass on arrival, because the old registry and the old tree
  agree. They are earned by DV-1, measured: deleting the stop paragraph from
  the scratch `test-developer.md` turns both verdicts red.
- AC-2's stay rows pass on arrival, because those rows are unchanged. They
  are earned by "AC-2 control: a copy of the registry giving ru.history a
  second home is no longer the three rows".
- The five agent-file citations pass on arrival. This story does not write
  that line; the assertions hold it true across the move.
- The four raised size ceilings pass on arrival, because the files are
  smaller today. They are earned by "AC-7 control: one byte over each raised
  agent-file ceiling is over it", and by the HARNESS-154 RED-part control,
  which now reads 3031 from the table.
- In `dispatch`, every changed fixture case is compliant by construction
  with one site regressed, and each one is red on its own site. The
  ADJUDICATE needles are checked on a fixture (`1 0 1 0` and `0 1`). On the
  real tree they are red now (`0 1` in each home).

### Negative controls: expected and measured

Each control ran on this tree in RED. "Scratch" means the copy with GREEN's
moves applied.

| Control (suite) | Expected | RED, this tree | Scratch |
|---|---|---|---|
| H155 AC-1: stop paragraph cut from procedure.md (rules-trim) | the one line `ru.red-manifest.stop: orchestrator:RED is not given .claude/agents/test-developer.md, procedure:RED` | empty (nothing to cut): red | exactly the line: green |
| H155 AC-2: role:lead-po removed from ru.models in a registry copy | differs from RULE_CONSUMERS in exactly the ru.models row | exactly that row | the same |
| H155 AC-2: ru.history given a second home | not the three stay rows | not the three | the same |
| H155 AC-3: RED-may-declare opener reworded in test-developer.md | the one missing-line line for test-developer.md | 9 lines (the cap line, then the eight missing openers): red | exactly the line: green |
| H155 AC-4: "Three defences" through "load-bearing" cut from rules.md | the one line `ru.non-negotiables/5: not in rules.md` | exactly the line | exactly the line |
| H155 AC-6: fixture line `` `rules.md`, "RED may declare a test dependency" `` | one line | one | one |
| H155 AC-6: wrapped words / no ru.models.why | `1 0` | `1 0` | `1 0` |
| H155 AC-7: rules.md byte cap | 18501 over, 18500 within | as expected | as expected |
| H155 AC-7: agent ceilings | 17386 over and 17385 within; 21750 over and 21749 within | as expected | as expected |
| H154 AC-6: RED part + 1,600 bytes | over 3031 | 4031, over | 4399, over |
| dispatch H155 AC-5: 2026-11-11 cut from lead-po.md's split | the one line `` .claude/agents/lead-po.md: the model split does not say `2026-11-11` `` | `has no model split` x2: red | exactly the line: green |
| dispatch H155 (C-4): ADJUDICATE needles on a split without it / with no split | `1 0 1 0` / `0 1` | as expected | as expected |
| DV-1 (stop paragraph cut from scratch test-developer.md) | 9 red, floor 226 | (RED cannot run it) | `rules-trim: 217 passed, 9 failed`, restore verified |

GREEN confirms the scratch column on the real tree. A control that is green
on scratch and red on the repo after the move means the move differs from
the recipe above.

### C-8: the caller lists, checked against the tree

`grep -n` over `rules-trim.test.sh` at `3b20e2f` agrees with C-8:

- `old_address_problems`: called at 2125 and 2184-2218.
- `rules_trim_problems`: one real-tree call at 629 and 39 fixture calls from
  654 to 888. Line 646 is a title, not a call.
- `pointer_list`: 643 and 656.
- `PREFIXES`: 348 and 621.
- `POINTED`: 362 and 622.
- `POINTERS`: 622 and 643.
- `CAP`: 337, 630 and 661-665.
- `RULE_ROWS`: 74 (a comment), 910, and its uses.
- The H154 ceiling tables: 2142, 2254 and 2273.

In `dispatch.test.sh`, the uses of `row_problems` and `RU_*` agree with C-8.
`procedure.test.sh:1793` names `row_problems` only in a comment. No other
suite calls a rules-trim function.

The "No other suite pins a moved paragraph" phrase check in C-4 holds.

### Discovered, and what it changes

- `scripts/plan.sh:104` is a sixth referrer. It is now in C-3, Writes and
  `touches:`.
- The suite comments name `agents/test-developer.md`, not the full path, so
  that `--suites` does not select three large suites for every change to
  the Test Developer's file (C-3, amended).
- `selftest-needed --suites` on the scratch diff prints `all`, because
  `.claude/hooks/lib.sh` is read by every suite. A comment edit there still
  triggers the full self-test. CI runs all suites anyway, and so should the
  local run before the PR.
- The dispatch model-split region also stops at a line beginning `#` (C-4,
  amended). Without that, a `lead-po.md` that lost its per-phase paragraph
  would read on into later sections that hold the same needles.

**The shape of `gates.sh --fast`.** It ran no gate, because this repository's
`project.conf` is not bootstrapped (`BOOTSTRAPPED=no`). All five required
gates are UNCONFIGURED, and `mutation` runs on request only. No gate in
`project.conf` reads these files, as the Context says, so the self-test
suites above are the only judges and nothing here was hidden from a gate.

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


### R-1 (the policy guard passes a "goes to a <agent> on the <ROW> row" dispatch)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-17, diff review round 1, finding 1
- Which test: `.claude/tests/policy.test.sh`, `dispatches_mutation_tester` (`DISPATCH_RES`, lines 89-91), written in RED under PO-7. Its three patterns miss a dispatch spelled "goes to a `<agent>` on the GATES row", the spelling `procedure.md:256-257` and `complete-story.md:75` use for the feature-developer today; with the name swapped to `mutation-tester` both pass silently, as does "dispatch it to a `mutation-tester` on the GATES row". PO-7's condition was that the guard keeps refusing a real dispatch.
- Found by: diff review round 1, finding 1 (reviewer ran the suite's own function on the two real passages, name swapped).
- Asserts now (RED, 2026-12-17, test-developer, Opus 5.5 `claude-opus-5-5`): `DISPATCH_RES` has a fourth needle, the verb before `to` (with any of `back`, `off`, `over`, `on`, `it`, `them`, `this`, `that` between), `to`, optional articles or `fresh`, then the agent: "goes to a X", "goes back to the X", "dispatch it to a X", "hand it off to the X". A search of the commands, `procedure.md`, the agent briefs and the skills, flattened and read six words either side of every agent name, found two more spellings the three first needles miss, and needle 1 now takes them by allowing `,` or `:` after the dispatch verb: "a fresh `fable` dispatch, a `lead-po` on the ADJUDICATE row" (`tdd-cycle/SKILL.md`) and "in two dispatches: the test-developer makes its edits" (`procedure.md:464-465`). Five fixture cases, each the compliant fixture plus one sentence, each must print exactly the one line: `complete-story.md:75`'s "goes to a `mutation-tester` on the GATES row", "dispatch it to a `mutation-tester` on the GATES row", the apposition, the colon (wrapped), and `procedure.md:256-257`'s "goes to\na **mutation-tester** on the GATES row" wrapped beside `ru.models`' sentence (naming `/advance-story`). Not covered, and said in C-10: "into the X brief" (`procedure.md`, a brief's content, not a dispatch). `policy` floor 26 -> 35 in `floors.conf` and `floors.test.sh`.
- Earned by: a probe on the real `procedure.md:257` (line 256 ends `goes to`), with the GREEN-era guard silent on it and the corrected guard red with exactly the one line. Command:

      bash scripts/mutate.sh .claude/harness/procedure.md '257s/a \*\*feature-developer\*\* on the GATES/a **mutation-tester** on the GATES/' -- bash scripts/selftest.sh policy

  Expected: `policy: 34 passed, 1 failed`, the one failure "policy_problems over the real tree prints nothing ...", `actual:` exactly ``.claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may``; restore verified by `cmp`. The `mutate.sh` output is below.

  The probe, run in the worktree on 2026-12-17 after the old self-test exited (`mutate.sh` output, the suite's passing lines omitted):

```
$ bash scripts/mutate.sh .claude/harness/procedure.md '257s/a \*\*feature-developer\*\* on the GATES/a **mutation-tester** on the GATES/' -- bash scripts/selftest.sh policy
=== mutate: .claude/harness/procedure.md (1 line(s) changed by 257s/a \*\*feature-developer\*\* on the GATES/a **mutation-tester** on the GATES/) ===
  257 - a **feature-developer** on the GATES row of `models.conf`. Its brief: the
  257 + a **mutation-tester** on the GATES row of `models.conf`. Its brief: the
=== mutate: running bash scripts/selftest.sh policy ===
=== policy ===
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
policy: 34 passed, 1 failed
FAIL policy  did 34 units of work, below the floor of 35 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_procedure.md.20261217T051154Z.212.bak) ===
  257: a **feature-developer** on the GATES row of `models.conf`. Its brief: the
```

  The floor line is a consequence of the one failure (34 assertions passed against a floor of 35), not a second finding. `bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation; nothing of a previous run is in the tree.` For context, the earlier outside-copy run of the same edit:

```
== probe R-1 (line 257)
A required gate that failed (`exit: 1`, `N required gate(s) failed.`) goes to
a **mutation-tester** on the GATES row of `models.conf`. Its brief: the
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
policy: 34 passed, 1 failed
```

  And the fourth needle discriminates on the fixtures: with its agent name replaced by `zzzz-never` in the copy, `policy: 31 passed, 4 failed`, the four `to` cases (three R-1, one R-2) and no other; with needle 1's `[,:]?` removed, `policy: 33 passed, 2 failed`, the apposition and the colon cases and no other.

### R-2 (the four-word negation window drops true dispatches)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-17, diff review round 1, finding 2
- Which test: `.claude/tests/policy.test.sh`, `negated` (lines 97-106): a match is dropped when any of the four words before it is a negator, so "If the record is not fresh, dispatch the **mutation-tester** subagent." passes silently, and so does `procedure.md:279-280` ("A gate the failure dispatch could not fix goes back to the ...") with the name swapped, even after R-1's pattern.
- Found by: diff review round 1, finding 2.
- Asserts now (RED, 2026-12-17): every needle's match begins with the word that governs it (the dispatch verb; the word before the agent and its articles in "X subagent" / "X dispatch", which the second needle now takes as `([^ ]+ )?`; the verb before `to` in the fourth). A match is dropped only when that first word, or the one word directly before the match, is `not`, `never`, `no` or ends in `n't`, after `*`, `_` and backticks are stripped; a negator with a comma (`not,`) is not one. The reviewer's rule, verified: "Never dispatch", "do not delegate to", "Do **not**\ndispatch the ... subagent" all put the negator directly before the verb, and stay silent. Two fixture cases must print exactly the one line: "If the record is not fresh, dispatch the **mutation-tester** subagent." (in `complete-story.md`) and `procedure.md:279-280`'s "A gate the failure dispatch could not fix\ngoes back to the **mutation-tester**" beside `ru.models` (naming `/advance-story`). Two must stay silent: "Do not hand it off to the `mutation-tester`; never send it to the **mutation-tester** either." (a negator reaching `to` through particles) and "There is no `mutation-tester` dispatch" (the first-word check). The real `advance-story.md` + `procedure.md` and `complete-story.md` stay silent: `policy: 35 passed, 0 failed` on the outside copy of f7aa910, and in the worktree (`bash scripts/attest.sh -- bash scripts/selftest.sh policy floors rules-trim dispatch`, `last: 4 harness suite(s) passed.`, log `.claude/state/attest-logs/20261217T050931Z.975.log`: policy 35/0, floors 9/0, rules-trim 226/0, dispatch 354/0). Known limit, on the refusing side: a negator that reaches the verb through another word ("do not send the work to the X") is not seen and the line is refused.
- Earned by: a probe on the real `procedure.md:280`, which against the R-1 needle with the old four-word window is silent (`could not` is in the window) and against the corrected guard is red with exactly the one line. Command:

      bash scripts/mutate.sh .claude/harness/procedure.md '280s/goes back to the \*\*feature-developer\*\*/goes back to the **mutation-tester**/' -- bash scripts/selftest.sh policy

  Expected: `policy: 34 passed, 1 failed`, the one failure the real-tree assertion, `actual:` exactly ``.claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may``; restore verified by `cmp`. The `mutate.sh` output is below.

  The probe, run in the worktree on 2026-12-17 after the old self-test exited (`mutate.sh` output, the suite's passing lines omitted):

```
$ bash scripts/mutate.sh .claude/harness/procedure.md '280s/goes back to the \*\*feature-developer\*\*/goes back to the **mutation-tester**/' -- bash scripts/selftest.sh policy
=== mutate: .claude/harness/procedure.md (1 line(s) changed by 280s/goes back to the \*\*feature-developer\*\*/goes back to the **mutation-tester**/) ===
  280 - goes back to the **feature-developer**, unless the failure
  280 + goes back to the **mutation-tester**, unless the failure
=== mutate: running bash scripts/selftest.sh policy ===
=== policy ===
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
policy: 34 passed, 1 failed
FAIL policy  did 34 units of work, below the floor of 35 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_procedure.md.20261217T051227Z.2083.bak) ===
  280: goes back to the **feature-developer**, unless the failure
```

  The floor line is a consequence of the one failure (34 assertions passed against a floor of 35), not a second finding. `bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation; nothing of a previous run is in the tree.` For context, the earlier outside-copy run of the same edit:

```
== probe R-2 (line 280)
runs it; never paste or edit one. A gate the failure dispatch could not fix
goes back to the **mutation-tester**, unless the failure
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
policy: 34 passed, 1 failed
== probe R-2 against R-1-only (four-word window)
policy: 33 passed, 2 failed
```

  The last run is the same mutated line with `negated` put back to the four-word window: the real-tree assertion passes (silent, the defect) and the two failures are the two R-2 must-print fixtures. With the first-word check switched off instead, `policy: 34 passed, 1 failed`, the `no \`mutation-tester\` dispatch` case alone.

Carried to GREEN: round 1, findings 3, 4


### R-3 (the policy guard is an allow-list of one mention, not a set of dispatch patterns)

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2026-12-17, diff review round 2, findings 1, 2
- Which test: `.claude/tests/policy.test.sh`, `dispatches_mutation_tester` and `negated` as R-1 and R-2 left them. Round 2 found two more real dispatch spellings in `procedure.md` (446 and 406, "own routes: the feature-developer, or RED"; `story-authoring/reference/sections.md:169`, "a `lead-po` on the ADJUDICATE row") that pass with the name swapped, and a negation gap for the agent-then-noun pattern. Two rounds each found spellings the previous patterns missed.
- Decision: PO-8 (the user, 2026-12-17): replace the patterns with an allow-list. The guard refuses every `mutation-tester` in the text `/advance-story` and `/complete-story` read, as on `main`, except the exact `ru.models` sentence that lists agents and their models.
- Asserts now (RED, 2026-12-17, test-developer, Opus 5.5 `claude-opus-5-5`, no override): `policy_problems` refuses every `mutation-tester` (any case) in `procedure_view` (advance-story.md + procedure.md) and in complete-story.md, except the sentences in `ALLOWED_MENTIONS`, today one: `ru.models`' "The user's split of 2026-11-11: ... declare `fable`." (`procedure.md:690-694`). The text is flattened first (CR, LF, tab to a space; runs of spaces to one), then each allowed sentence is removed as an exact fixed string, then the remainder is searched. `DISPATCH_RES`, `dispatches_mutation_tester` and `negated` are deleted, not left dead; the check is `names_mutation_tester`. The message (``<file>: dispatches `mutation-tester`; only /audit-mutations may``) is unchanged. Fixture cases: every former must-print case still prints (PO-7's wrapped dispatch and four spellings, R-1's five, R-2's two, HARNESS-015's "/advance-story dispatching mutation-tester"). Five former must-stay-silent cases were mere mentions and now print exactly the one complete-story line, with their expectation and title rewritten (`Never dispatch` / `do not delegate to`; `Do **not**`\n`dispatch ... subagent`; the list `lead-po`, `mutation-tester` and `test-developer`; `Do not hand it off to` / `never send it to`; `no `mutation-tester` dispatch`). `ru.models`' paragraph in a fixture procedure.md stays silent, and a new case rewraps the sentence (tab, CRLF, different breaks) and stays silent. New must-print cases: round 2 finding 1's three spellings ("own routes: the mutation-tester, or RED", "own routes now (the mutation-tester, or RED", "a `mutation-tester` on the ADJUDICATE row"), finding 2's four negation sentences, and a near-copy of the allowed sentence with one word changed (`declare `opus`, as do` -> `declare `fable`, as do`), refused naming /advance-story. `policy` 35 -> 44, floor 35 -> 44 in `floors.conf` and `floors.test.sh`. Worktree run: `bash scripts/attest.sh -- bash scripts/selftest.sh policy floors rules-trim dispatch`, `last: 4 harness suite(s) passed.`, log `.claude/state/attest-logs/20261217T055311Z.296066.log`: policy 44/0, floors 9/0, rules-trim 226/0, dispatch 354/0.
- Earned by: two probes on the real `procedure.md`, each through `mutate.sh`, in the worktree on 2026-12-17. (a) Round 2's spelling on line 446, `feature-developer` swapped for `mutation-tester`: against the R-1/R-2 patterns this left `policy: 35 passed, 0 failed` (round 2, finding 1); against the allow-list the real-tree assertion goes red with exactly the one line. (b) One word changed inside the allowed `ru.models` sentence (line 692, `as do` -> `as does`): the real-tree assertion goes red with exactly the one line, so the allow-list is matched by exact text and is what keeps the real tree silent. In both, the floor line is a consequence of the one failure (43 passed against a floor of 44), not a second finding. The five rewritten fixture cases were not run separately against the R-1/R-2 guard in this return; what is observed is that the R-1/R-2 guard printed nothing for exactly those inputs (they asserted empty and passed, `policy: 35 passed, 0 failed`, R-2), so their new expectation, the one line, is one that guard did not meet. The nine new cases were written against the allow-list and passed on their first run; the near-copy case and probe (b) are what show the allowed sentence is matched exactly rather than vacuously.

```
$ bash scripts/mutate.sh .claude/harness/procedure.md "446s/own routes: the feature-developer, or RED/own routes: the mutation-tester, or RED/" -- bash scripts/selftest.sh policy
=== mutate: .claude/harness/procedure.md (1 line(s) changed by 446s/own routes: the feature-developer, or RED/own routes: the mutation-tester, or RED/) ===
  446 -    takes GATES' own routes: the feature-developer, or RED if a test is
  446 +    takes GATES' own routes: the mutation-tester, or RED if a test is
=== mutate: running bash scripts/selftest.sh policy ===
=== policy ===
  the real tree (AC-4, AC-6)
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
  the fixture: compliant by construction, then one site regressed (AC-4 control)
  each rule fires on its own file, and on nothing else
  the count rule's word boundaries are pinned
policy: 43 passed, 1 failed
FAIL policy  did 43 units of work, below the floor of 44 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_procedure.md.20261217T055539Z.1899.bak) ===
  446:    takes GATES' own routes: the feature-developer, or RED if a test is
```

```
$ bash scripts/mutate.sh .claude/harness/procedure.md '692s/declare `opus`, as do/declare `opus`, as does/' -- bash scripts/selftest.sh policy
=== mutate: .claude/harness/procedure.md (1 line(s) changed by 692s/declare `opus`, as do/declare `opus`, as does/) ===
  692 - declare `opus`, as do `test-developer`, `feature-developer` and
  692 + declare `opus`, as does `test-developer`, `feature-developer` and
=== mutate: running bash scripts/selftest.sh policy ===
=== policy ===
  the real tree (AC-4, AC-6)
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
  the fixture: compliant by construction, then one site regressed (AC-4 control)
  each rule fires on its own file, and on nothing else
  the count rule's word boundaries are pinned
policy: 43 passed, 1 failed
FAIL policy  did 43 units of work, below the floor of 44 in .claude/tests/floors.conf
assertion floors: 0 of 1 suite(s) met their declared floor.
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_procedure.md.20261217T055618Z.1760.bak) ===
  692: declare `opus`, as do `test-developer`, `feature-developer` and
```

  The suite's passing lines are omitted from both (filtered with `grep -v`). `bash scripts/mutate.sh --check` afterwards: `mutate: no stranded mutation; nothing of a previous run is in the tree.`

## Diff review

### Round 1 (2026-12-17), at f7aa910, `git diff origin/main...HEAD` (merge-base 3b20e2f)

Dispatched by the orchestrator: a fresh `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch itself reports; no override in its brief. It changed no file in the worktree and started no run; its scratch file was in its own session scratchpad, since removed.

**Must fix:**

1. **The sharpened guard passes a dispatch spelling the procedure itself uses** (`.claude/tests/policy.test.sh:89-91`, `DISPATCH_RES`)
   - **What this is:** The three patterns that decide whether `/advance-story` or `/complete-story` dispatches the mutation tester.
   - **Problem:** A dispatch written as "goes to a `<agent>` on the GATES row" matches none of them. That is how `procedure.md:256-257` and `complete-story.md:75` dispatch the feature-developer today. With the name swapped to `mutation-tester` both pass silently, and so does "dispatch it to a `mutation-tester` on the GATES row". On `main` the bare needle refused all of them. C-10's claim that the three forms are the forms the commands, `procedure.md` and the agent briefs use does not hold, and PO-7's condition was that the guard keeps its refusal of a real dispatch.
   - **Fix:** In `.claude/tests/policy.test.sh`, add a fourth pattern for `to` + optional articles + the agent, with one fixture case per spelling, earned by a mutation. Tried: `(^| )to( (a|an|the|one|another|fresh|new|[*`]+fresh[*`]+))* [*`"]*mutation-tester([^a-z0-9-]|$)`: it refuses the three cases and stays silent on the real `advance-story.md` + `procedure.md` and `complete-story.md`. Raise the `policy` floor in `.claude/tests/floors.conf` to match.
   - **If we skip it:** A later edit can route work to the mutation tester from the story loop, in the procedure's own wording, and the suite that exists to stop that stays green.
   - **Route:** RED

**Should fix:**

2. **The four-word negation window drops true dispatches** (`.claude/tests/policy.test.sh:97-106`, `negated`)
   - **What this is:** A match is dropped when any of the four words before it is `not`, `never`, `no` or ends in `n't`.
   - **Problem:** The negator need not govern the verb. "If the record is not fresh, dispatch the **mutation-tester** subagent." passes silently. A real line does too: `procedure.md:279-280`, "A gate the failure dispatch could not fix goes back to the **feature-developer**", with the name swapped, still passes after finding 1's pattern is added.
   - **Fix:** Drop a match only when the negator is the word directly before the dispatch verb (for the agent-then-`subagent` pattern, directly before a verb that precedes the agent). The three real negations ("Never dispatch", "do not delegate to", "Do **not**\ndispatch the") all have that shape. Add the two sentences above as fixture cases that must print the line.
   - **If we skip it:** Any conditional sentence containing "not" just before a dispatch is invisible to the guard.
   - **Route:** RED

3. **Four comments still send the reader to `rules.md` for a warning that left with `ru.classify`** (`.claude/hooks/lib.sh:140-141`, `.claude/hooks/lib.sh:376-377`, `scripts/plan.sh:170`, `scripts/check-grep-count.sh:70`)
   - **What this is:** Comments justifying a shared helper by citing `rules.md` on private copies.
   - **Problem:** On `main` that warning was `ru.classify`'s; after this story `rules.md` holds no word about copies, drift or reimplementing. All four became untrue here. GREEN reported three; `scripts/check-grep-count.sh:70` is a fourth. AC-6's scan cannot see them.
   - **Fix:** Name `.claude/agents/test-developer.md` in place of `rules.md` in those four comments, words within the line, no line added or removed (C-3's treatment). `scripts/check-grep-count.sh` joins Writes and `touches:`.
   - **If we skip it:** The story's claim that nothing points at the old place is false in four places.
   - **Route:** GATES

**Nice to have:**

4. **The skill's index still says the cases sit behind rules "in `rules.md`"** (`.claude/skills/tdd-cycle/SKILL.md:494`)
   - **Fix:** Add "and the agent files" on that line.
   - **Route:** GATES

**Checked and found sound:** each moved paragraph is whole in every home the registry names; "the documented excursion below" in `test-developer.md` still has the stop paragraph below it; the procedure pastes sit at the end of their parts and hold no `$1`; the phase table's "see below" reaches the new manifest paragraph; the five agent files' citation of `rules.md` on the resolved model still holds; no other referrer outside the four of finding 3, the one of finding 4 and the five pre-existing comments Notes lists; the policy probe was on a real line (`procedure.md:169`) but trips two patterns at once; `refresh-harness.sh` replaces `rules.md`, `procedure.md` and the agent files together.

Not checked: a real consumer refresh; the running self-test; the new fixtures line by line beyond `policy.test.sh`.

Verdict: fix 1 first.

**Routing (orchestrator).** `bash scripts/classify.sh` gives `harness` for every path the fixes name (`policy.test.sh`, `floors.conf`, `.claude/hooks/lib.sh`, `scripts/plan.sh`, `scripts/check-grep-count.sh`, `.claude/skills/tdd-cycle/SKILL.md`), so the lock permits both phases and the labels decide. Findings 1 and 2 (`RED`) return the story to RED as R-1 and R-2; findings 3 and 4 (`GATES`) are both fixed, carried to the GREEN that follows. The `--changed` self-test started at 2026-12-17T04:40:05Z at f7aa910 is left running; its record will not be read for a verdict, since R-1 and R-2 move a gated path.

### Round 2 (2026-12-17), at 5a0cd00, `git diff f7aa910 5a0cd00` (the fixes for round 1)

Dispatched by the orchestrator: a fresh `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override in its brief. It changed no file in the worktree and started no run; its experiments ran in a `git archive` copy in its own scratchpad, since removed.

**Must fix:**

1. **The guard still passes a routing spelling that `procedure.md` itself uses, twice** (`.claude/tests/policy.test.sh:106-109`, `DISPATCH_RES`)
   - **Problem:** `procedure.md:446` "takes GATES' own routes: the feature-developer, or RED" and `procedure.md:406` "own routes now (the feature-developer, or RED", with the name swapped to `mutation-tester` on either line of a copy's real `procedure.md`, leave the suite at `policy: 35 passed, 0 failed`. `story-authoring/reference/sections.md:169`, "the fresh `fable` dispatch that judged the claim, a `lead-po` on the ADJUDICATE row", also passes. R-1's search did not report these; C-10 lists only "into the X brief" as uncovered.
   - **Fix (as proposed):** two more patterns (`[:(] ?(articles )+mutation-tester`, `mutation-tester on the <word> row`), fixture cases, a probe on line 446 or 406, floor raised, C-10 amended.
   - **If we skip it:** an edit can route a failing suite to the mutation tester in the procedure's own words, and the guard stays green.
   - **Route:** RED

**Should fix:**

2. **For the agent-then-noun pattern, a negator two words back still drops a true dispatch** (`.claude/tests/policy.test.sh:121-129`, `negated`)
   - **Problem:** "When the audit has not run, a mutation-tester subagent is started.", "Do not wait: the **mutation-tester** subagent runs next.", "If the gate is not green the mutation-tester subagent takes it." and "What the failure dispatch could not fix, the `mutation-tester` subagent takes." all pass. Round 1's finding 2, still open for one pattern.
   - **Fix (as proposed):** count the word before the match only when the match opens with a dispatch verb; two must-print fixture cases; floor raised.
   - **Route:** RED

**Checked and found sound:** round 1's findings 1 and 2 as written are resolved (the seven named spellings and two conditionals are refused); no false trip on the real tree (35/0, the only `mutation-tester` in the three files being the `ru.models` list at `procedure.md:693`); of 58 agent-naming sentences across commands, procedure, agents and skills with the name swapped, 30 refused, the 28 passed read as mentions, frontmatter, the declared "into the X's brief" and one correctly negated line, beyond finding 1; the over-refusal ("do not send the work to the X", "belongs to the X") is acceptable for this guard; round 1's findings 3 and 4 are resolved (`test-developer.md:97` and :106-110 hold what the four comments cite; `SKILL.md:494` reads correctly); floors 35 in both files.

Not checked: the self-test running in the worktree; the story file's own diff beyond the sections named.

Verdict: fix 1 first.

**Routing (orchestrator).** Both findings are `RED` on `.claude/tests/policy.test.sh` (`harness`). Two rounds running each found dispatch spellings the patterns missed, so before following the label the orchestrator put the guard's design to the user: keep adding patterns, or go back to refusing every mention with an allow-list for the one `ru.models` sentence. The user chose the allow-list (PO-8, 2026-12-17). One return, R-3, covers both findings by replacing the patterns; it resolves finding 1 (no spelling can pass) and finding 2 (no negation rule remains). The `--changed` self-test started at 5a0cd00 is left running; its record will not be read for a verdict.

### Round 3 (2026-12-17), at 8a83ddc, `git diff 5a0cd00 8a83ddc -- .claude/tests` (the R-3 fix)

Dispatched by the orchestrator: a fresh `lead-po` on the DIFF-REVIEW row, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`); no override in its brief. It changed no file in the worktree and started no run; experiments in a `git archive` copy in its own scratchpad, since removed.

**Should fix:**

1. **Two behaviours C-10 now claims have no test that fails when they break** (`.claude/tests/policy.test.sh:89-108`, `names_mutation_tester`)
   - **Problem:** replacing `index(tolower($0), ...)` with `index($0, ...)` leaves `policy: 44 passed, 0 failed` (a `Mutation-Tester` would then pass); changing the removal loop from `while` to `if` also leaves 44/0 (a second copy of the allowed sentence would then be refused, the loud side).
   - **Fix (as proposed):** a must-print case with `Mutation-Tester`, a must-stay-silent case with the sentence twice, each earned by that mutation; floor 46.
   - **If we skip it:** a later edit can drop the case-folding and the suite stays green. `main` never refused a capitalised name either, so nothing is lost against `main`; only C-10's "in any case" is unpinned.
   - **Route:** RED

**Nice to have:**

2. **C-10's heading still states the superseded design** (story line 578: "The `policy` guard refuses a dispatch, not a mention (PO-7).")
   - **Fix:** reword the heading to name the allow-list and PO-8. No code or test change.
   - **Route:** GATES

**Checked and found sound:** the real tree is silent (44/0; with all three files converted to CRLF, still 44/0); the files read and the refusal message are byte-identical to `main`'s; a mention is refused in every spelling tried (before, after and between two copies of the sentence, near-copies, capitalised, upper-case, plural, `subagent_type: "mutation-tester"`, CRLF, no final newline, a 3 MB line); the allowed sentence is matched exactly (refused lower-cased, with a non-breaking space, without its period, with a clause appended, with a `>` inside; silent rewrapped with CR only, tabs, CRLF); the strip cannot hide a neighbouring mention; spellings `main` also passed (`mutation_tester`, "the Mutation Tester", the name split at its hyphen) are unchanged; the fixtures discriminate (dropping CR, tab or space-squeeze 43/1; never stripping 41/3; never refusing 18/26); no reference to the removed machinery remains; floors 44 in both files.

Not checked: `mawk` or BSD awk (GNU Awk 5.4.1 only; the one-liner uses `index`, `tolower`, `ENVIRON`, `substr`); the running self-test; the story's diff beyond C-10, R-3, PO-7/PO-8 and the Test plan's R-3 paragraph.

Verdict: Ship.

**Routing (orchestrator).** Verdict Ship. Finding 2 is made here, a story-file edit (docs), which moves no gated path. Finding 1 (`RED`, Should fix) is declined for this story: it pins behaviour `main` never had (case-folding goes beyond `main`'s `grep -F`), the reviewer found nothing lost against `main`, and a fourth return would cost another full cycle for two fixtures. C-10's "in any case" is therefore stated, not pinned; offered to the user as a follow-up.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-17T05:59:40Z
    commit: 26445a6
    tree:   c56c58e6eedac905f235e1abc8b133204b0d3ffa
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

### C-10 / PO-7: the sharpened `policy` guard, probed against a real line (RED, 2026-12-16)

**Probe 1: against the real tree.** The broken thing is a real dispatch in
`procedure.md`, which `/advance-story` reads. Line 169, "then dispatch the
**feature-developer** subagent", was changed to name the mutation tester.
The suite was `bash scripts/selftest.sh policy`, run through `mutate.sh`,
which restored the file:

```
=== mutate: .claude/harness/procedure.md (1 line(s) changed by 169s/then dispatch the \*\*feature-developer\*\*/then dispatch the **mutation-tester**/) ===
  169 - unverified claim. Set the phase, then dispatch the **feature-developer** subagent
  169 + unverified claim. Set the phase, then dispatch the **mutation-tester** subagent
=== mutate: running bash scripts/selftest.sh policy ===
    FAIL policy_problems over the real tree prints nothing: one budget, in rules.md, and every site defers to it
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
policy: 25 passed, 1 failed
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_harness_procedure.md.20261217T031000Z.542.bak) ===
```

**Probe 2: the instrument, with the old bare needle put back.** In
`policy.test.sh`, line 160 was changed back to `grep -qF --
'mutation-tester'`. The `ru.models` mention case goes red, and so do the
other three cases that must stay silent. This shows the sharpening is what
makes them silent:

```
=== mutate: .claude/tests/policy.test.sh (1 line(s) changed by s/^    site_text "\$root" "\$f" | dispatches_mutation_tester \\$/    grep -qF -- 'mutation-tester' <(site_text "$root" "$f") \\/) ===
  160 -     site_text "$root" "$f" | dispatches_mutation_tester \
  160 +     grep -qF -- 'mutation-tester' <(site_text "$root" "$f") \
=== mutate: running bash scripts/selftest.sh policy ===
    FAIL HARNESS-155 PO-7: ru.models' list of agents and their models, in procedure.md, names mutation-tester and dispatches nothing: silent
         expected: 
         actual:   .claude/commands/advance-story.md: dispatches `mutation-tester`; only /audit-mutations may
    FAIL HARNESS-155 PO-7: a negated dispatch (`Never dispatch`, `do not delegate to`) is not a dispatch: silent
         expected: 
         actual:   .claude/commands/complete-story.md: dispatches `mutation-tester`; only /audit-mutations may
    FAIL HARNESS-155 PO-7: `Do **not**` wrapped before `dispatch the **mutation-tester** subagent` is a negation for both needles: silent
         expected: 
         actual:   .claude/commands/complete-story.md: dispatches `mutation-tester`; only /audit-mutations may
    FAIL HARNESS-155 PO-7: the name in a list, with no dispatch verb before it and no subagent after it, is silent
         expected: 
         actual:   .claude/commands/complete-story.md: dispatches `mutation-tester`; only /audit-mutations may
policy: 22 passed, 4 failed
1 of 1 harness suite(s) FAILED.
=== mutate: command exited 1; restored (verified byte-for-byte against /d/agentic-dev-harness/.claude/state/mutations/.claude_tests_policy.test.sh.20261217T031025Z.844.bak) ===
```

`bash scripts/mutate.sh --check` reports: "no stranded mutation; nothing
of a previous run is in the tree."

The probe on line 601 is not used. That line reads "Do **not**\ndispatch
the feature-developer", so the first needle went red on a negated
dispatch. I changed the guard because of it, so that a negation in the
four words before a match covers both needles (fixture "negated-bold"),
and re-probed on line 169.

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

- REVIEW → DONE (2026-12-17): PR #252 merged by the user at 2026-12-17T07:39:01Z, merge commit 9488517. CI on the PR head: `boundaries` pass in 7s; `gates` pass in 2m54s, its self-test step 2m48s (`38 harness suite(s) passed.`), no `timeout-minutes` on the job, so no limit within reach. No PR feedback asked for a change; no REVIEW-row dispatch. Declined round-3 finding 1 (case-folding and duplicate-sentence fixtures) left to the user as a possible follow-up.
- Self-test at GATES → REVIEW (2026-12-17), at 8a83ddc: ``; `attest.sh check` `fresh`, `exit: 0`, `duration: 1318s`, `last: 38 harness suite(s) passed.` Floor suites (`--floors`: dispatch, floors, policy, rules-trim) passed in the fresh R-3 run (policy 44/0). Diff review round 3: Verdict: Ship.
- Return R-3 verified by the orchestrator (2026-12-17): `attest.sh check` `fresh`, exit 0, for `selftest.sh policy floors rules-trim dispatch` (policy 44/0) and `gates.sh --fast`; both probes' output pasted under R-3; `mutate.sh --check` clean; no source path in the return's diff. The `--changed` self-test at 5a0cd00 had passed (38 suites, 1358 s) but is superseded by R-3.
- PO-8 (the user, 2026-12-17): after diff review round 2 found two more dispatch spellings the pattern guard missed and one more negation gap, the user chose to replace the patterns with an allow-list: `policy` refuses every `mutation-tester` in the text `/advance-story` and `/complete-story` read, as on `main`, except the exact `ru.models` sentence that lists the agents and their models. This supersedes PO-7's dispatch-not-mention design; it is return R-3. The `--changed` self-test at 5a0cd00 (started before round 2 reported) is not read for a verdict, since R-3 moves a gated path.
- GATES after return R-1/R-2 (2026-12-17): GREEN's full gate run stands, tree 9c578004ffdcd1ae123a6212d7e8849110af7147; not run again. DV-1 and DV-2 stand: the return touched only `policy.test.sh`, the floors and five comment lines, none of which `rules-trim` or `dispatch` read for the verdicts DV-1 and DV-2 judged. `--floors` names dispatch, floors, policy, rules-trim; all four passed in the fresh eight-suite run (policy 35/0).
- GREEN after the return (2026-12-17, feature-developer, Claude Opus 5.5 `claude-opus-5-5`, no override): diff review round 1, findings 3 and 4 fixed, words within each line, no line added or removed. `rules.md` -> `.claude/agents/test-developer.md` in the comments at `.claude/hooks/lib.sh` 140 and 376, `scripts/plan.sh` 170 and `scripts/check-grep-count.sh` 70 (test-developer.md:97 holds the "asks for it; it does not reimplement it" rule they cite); `.claude/skills/tdd-cycle/SKILL.md` 494 now reads "rules in `rules.md` and the agent files". Both new paths joined `touches:`, `**Writes:**` and C-0's GREEN row. No suite pins any of the five lines (grep of `.claude/tests` and `scripts/*.sh`); `git diff 96fbb4c -- .claude/tests` empty.
- Return to RED R-1/R-2 verified by the orchestrator (2026-12-17): the `--changed` self-test started at f7aa910 exited 0 (38 passed) but its record is `void: tree changed during the run`, as expected, and is not used. `attest.sh check` `fresh`, exit 0, for `bash scripts/selftest.sh policy floors rules-trim dispatch` (`4 harness suite(s) passed.`, policy 35/0) and for `gates.sh --fast`; both probes' `mutate.sh` output pasted under R-1 and R-2; `mutate.sh --check` clean. Source untouched by the return.
- GATES (2026-12-17): GREEN's full gate run stands, tree 0ec3800f26ab6024ec3c633073171f6f995dc7b0; not run again.
- RED verified by the orchestrator (2026-12-17): `attest.sh check` `fresh` for `bash scripts/selftest.sh rules-trim dispatch lib phase-guard sigpipe policy floors` (tree c7e23a6d, exit 1, `2 of 7 harness suite(s) FAILED.`) and for `gates.sh --fast` (exit 0, all unconfigured), so neither was re-run. Log `.claude/state/attest-logs/20261217T031130Z.1253.log`: rules-trim 211/15, dispatch 350/4; lib, phase-guard, sigpipe, policy (26/0), floors green; no load error. All 19 FAIL titles read the real tree (or a copy) where nothing has moved: caps, registry rows, homes' openers and pointers, the AC-6 old-address scan, the model-split regions. `mutate.sh --check` clean.
- Planned 2026-12-08 from the runtime audit, round 2, "careful" group.
- **Re-planned 2026-12-16 against HARNESS-153 and HARNESS-154 as merged
  (`3b20e2f`, release 177).** The first plan predates both. What changed:
  six moving rules became five (`ru.history` stays, PO-3); the byte bound
  went from 17,900 to 18,500 and the line cap is stated (PO-4); the byte
  table was re-measured (four of six figures were wrong, and history was 657
  bytes, not 1,500); `ru.models`' home is named (`procedure:rules`, the one
  part that delivers to all five orchestrator phases); `rules.md` keeps two
  new short paragraphs so that the phase table's "see below" and the five
  agent files' citation stay true (C-2); AC-2 compares with the consumers as
  merged, through the constant HARNESS-154 built, not with "HARNESS-153
  C-3's"; AC-3 counts openers per home (34 checks for 32 lines) where it
  said the count is unchanged; AC-4 is every unit that stays, where it was
  the non-negotiables without history; AC-5 was "history went to the cases"
  and is now the pointer and needle assertions that follow the text (PO-5);
  AC-6's scan is HARNESS-154's, given a name and needles, with the real
  referrers listed; AC-7's control is a file one byte over, and its growth
  allowances are stated as ceilings that replace four of HARNESS-154's
  (PO-2); the Contract gained C-0 (phases), C-7 (readings), C-8 (callers)
  and the titles that change; DV-1 mutates the two-home rule, because the
  first plan's expected line is not one the check prints; `depends_on`
  gained HARNESS-154; `touches:` gained the six files whose comments cite
  the classify rule (PO-6). The text before this re-plan is `git show
  3b20e2f:docs/backlog/stories/HARNESS-155.md`.
- The registry as merged agrees with the brief's list of `ru.` rows, all
  thirteen. Disagreements between the first plan and the tree, each
  resolved above: `ru.history`'s units are the three pointer sentences
  themselves, so "each non-negotiable keeps its pointer and the retelling
  moves" could not be done by moving units; C-5's "HARNESS-153 C-2 has the
  cut list" is the corpus, which cut whole sentences; C-2's "a part both
  story commands print (HARNESS-153 C-5 names them)" is `procedure:rules`
  or `procedure:returns` by `rm_delivers`, and `rules` is the one both
  commands print; C-4's "line 98 onward holds `PREFIXES`" is line 118;
  `boundaries.test.sh` names "bootstrap exception" once, in a comment
  (line 2190), about text that stays (`settings.test.sh` names
  "Portability", which stays).

**PO decisions, all decided by the user on 2026-12-16, option (a) of each,** put to the user by the orchestrator. The criteria and Contract above are
written to option (a) of each. None was decided by the planning dispatch.

1. **PO-1 (decided 2026-12-16, option (a)): the audit does not record this move as
   approved.** `docs/wiki/audits/runtime-cut-2-2026-12-08.md`, "Decided",
   says item 10's first sentence is approved "for `CLAUDE.md` only"
   (2026-12-10, HARNESS-154). (a) *Recommended:* the user confirms it for
   `rules.md`, and the PLANNED commit records that in the audit, as
   HARNESS-154's did. (b) The user does not, and the story waits.
2. **PO-2 (decided 2026-12-16, option (a)): three of HARNESS-154's size ceilings are below
   what this story adds.** HARNESS-154's AC-6 holds `test-developer.md` to
   14,071 bytes, `lead-po.md` to 19,534 and the procedure's `rules` part to
   6,319. This story takes them to 17,199, 21,519 and 7,144. HARNESS-154's
   C-6 foresaw it ("a later story that adds to one of these files past its
   ceiling raises the constant and says why"), but raising another story's
   bound is the user's call. (a) *Recommended:* the three become 17,385,
   21,749 and 7,319 (the sizes at `3b20e2f` plus the first plan's 3,700,
   3,000 and 2,500), and the RED part's tightens from 3,532 to 3,031. (b)
   Keep HARNESS-154's ceilings: then only `ru.red-manifest.stop` and
   `ru.bootstrap` fit, about 800 bytes leave `rules.md`, and the story is
   not worth its cycle.
3. **PO-3 (decided 2026-12-16, option (a)): `ru.history` stays in `rules.md`.** The first
   plan moved "about 1,500 bytes" of history to `cases.md`. The three units
   HARNESS-153 cut are 657 bytes, and each is the sentence that carries the
   pointer to its case; the paragraph after the second one begins "None of
   the three", which reads off it. Moving them needs a reworded pointer
   left behind (three `changed` rows a reviewer must judge), a `pointer`
   row with a new trigger line in `rules.md` naming
   `.claude/skills/tdd-cycle/reference/cases.md` (a `reference` rule in a
   skill file is a pointer home to the check), and saves about 200 bytes
   net. (a) *Recommended:* it stays; the first plan's AC-5 is dropped and
   AC-2 holds the row to `rules.md`. (b) Move it as described: three
   `changed` rows, one `pointer` row, an AC for it, and `OTHER_ROWS`
   changes.
4. **PO-4 (decided 2026-12-16, option (a)): the byte bound.** 17,900 is not met: the five
   moves and the two paragraphs C-2 leaves behind give 18,171. (a)
   *Recommended:* 18,500 bytes (18,171 plus 329 of slack, about the slack
   HARNESS-154 had) and `rules-trim`'s line cap lowered from 370 to 285
   (276 expected); the saving is 5,816 bytes where the first plan claimed
   about 6,340 and more. (b) Drop the two paragraphs: 17,707 bytes, under
   the first bound, but the phase table's "see below" then reaches nothing
   and the five agent files say `rules.md` states a rule it no longer
   holds, which AC-6 would have to stop checking. (c) 20,100 bytes and 318
   lines if PO-6 is answered (b).
5. **PO-5 (decided 2026-12-16, option (a)): assertions of four earlier stories cannot keep
   their value.** C-4 lists them by title. HARNESS-087 requires a pointer
   to `cases.md` in four sections of `rules.md`, and two of those pointers
   leave with their rules; HARNESS-092 pins eight pointer texts in
   `rules.md`, and two leave; HARNESS-101 and 102 require six words in
   `rules.md`'s model section and forbid two, and all six leave with
   `ru.models`; HARNESS-153's process count goes from 4 to 5. (a)
   *Recommended:* each assertion follows the text: the same needles, read
   where the paragraph now is, in every home. (b) `ru.models` and
   `ru.classify` stay in `rules.md`, nothing is restated, and about 3,900
   bytes of the saving go.
6. **PO-6 (decided 2026-12-16, option (a)): seven comments cite the classify rule at its old
   address, four of them in production scripts.** `.claude/hooks/lib.sh`
   (two), `.claude/hooks/phase-guard.sh` and `scripts/check-sigpipe.sh`
   say their design follows "the rule rules.md states for classify.sh: a
   caller that needs this answer asks for it"; three suites say the same.
   The registry gives `ru.classify` one consumer, `role:test-developer`,
   which the user kept on 2026-12-10 (HARNESS-153, Notes). These comments
   are evidence that whoever writes a hook or a script acts on the rule
   too. (a) *Recommended, following the 2026-12-10 decision:* it moves, and
   the seven comments name `.claude/agents/test-developer.md`, a
   comment-only edit to two hooks and one script. (b) `ru.classify` stays
   in this story (1,593 bytes; the bound becomes 20,100), the six files
   drop out of `touches:`, and a later story settles who else acts on it.
   Not an option here: reclassifying it in this story.

7. **PO-7 (decided by the user, 2026-12-16): the `policy` guard is sharpened, not the rule reworded.** Found in RED: `ru.models` moved word for word into `procedure:rules` names `mutation-tester` in a list of agents and their models, and `policy.test.sh` (HARNESS-015, lines 104-107) refuses the bare string anywhere `/advance-story` reads, so the policy suite goes red. Put to the user with three options (sharpen the guard to refuse a dispatch rather than a mention; reword the rule; keep `ru.models` in `rules.md`); the user chose the first. RED changes `policy.test.sh`, adds it to Writes, `touches:` and C-0's RED row, keeps its refusal of a real dispatch and proves it with a probe against a real line, and lets a mention pass.

- The audit's figure: item 10 promises "about 44%" across both files. This
  story takes 5,816 of 23,987 bytes, 24%, from `rules.md`; with
  HARNESS-154's 3,092, 8,908 of 38,072, 23%. The user accepted the
  shortfall on 2026-12-10, to be recorded when HARNESS-154 to 156 close
  (the audit, "Decided").
- Five comments already point at text `rules.md` does not hold, from before
  this story: `scripts/plan.sh` 12 and 351, `.claude/harness/models.conf` 6
  and 38, `.claude/tests/plan.test.sh` 7 ("a model choice with no recorded
  verdict is folklore", "the brief out-performed the model"). The first
  phrase is in `lead-po.md`, the case in `cases.md`. Not fixed here; a
  follow-up for whoever next writes those files.
- `test-developer.md` grows by 3,514 bytes, sent on every call of a Test
  Developer dispatch, and `lead-po.md` by 2,770. That is the price of
  giving a rule to the role that acts on it, paid by two roles of five.
  HARNESS-156 then takes about 11,000 bytes out of `lead-po.md`.
- HARNESS-156 depends on HARNESS-154 and is startable; it shares eight
  files with this story (`plan.sh conflicts`: `CONFLICT`). They run one
  after the other. Whichever is second re-measures C-6 and re-reads the
  line numbers of `lead-po.md`, `procedure.md`, `rules-trim.test.sh` and
  `dispatch.test.sh`.
- Epic: `epic:` is empty and `docs/backlog/epics/` holds no epic for this
  round, so there is no done-when to check the criteria against; the
  source is the audit's item 10.
- GREEN (feature-developer, Opus 5.5 `claude-opus-5-5`, no override,
  2026-12-16): made the handoff's eight moves on the repo with RED's
  `green-moves.sh` (anchors and line numbers re-checked first; the GREEN
  files were unchanged from `3b20e2f` at `beb7f30`), then wrote by hand
  `cases.md` lines 3-8, 12 and 25, `rules-map.conf`'s header (a HARNESS-155
  sentence before "A move edits the home column") and `VERSION` 178.
  `rules.md` 18,171 bytes, 276 lines; `test-developer.md` 17,199;
  `lead-po.md` 21,519. Found and not fixed (outside C-3, no needle sees
  them): `.claude/hooks/lib.sh` 140 and 376 and `scripts/plan.sh` 170 say
  `rules.md` warns about a private copy per caller; that warning left with
  `ru.classify` and is now in `test-developer.md`. Follow-up, like the five
  comments above.
