---
id: HARNESS-155
title: rules.md keeps what every agent needs, and role and phase rules move to that role or phase
slug: rules-md-keeps-what-every-agent-needs-an
epic: 
type: feature
status: todo
phase: PLANNED
branch: story/HARNESS-155-rules-md-keeps-what-every-agent-needs-an
depends_on: [HARNESS-153, HARNESS-154]      # true ordering: it moves text under the check HARNESS-153 builds, and reuses the scan, the helpers and the size ceilings HARNESS-154 built. It shares procedure.md, test-developer.md, lead-po.md, the registry, the floors files and VERSION with HARNESS-156 and others: collisions, which touches: declares
touches: [.claude/harness/rules.md, .claude/harness/procedure.md, .claude/agents/test-developer.md, .claude/agents/lead-po.md, .claude/skills/tdd-cycle/reference/cases.md, .claude/hooks/lib.sh, .claude/hooks/phase-guard.sh, scripts/check-sigpipe.sh, .claude/tests/rules-map.conf, .claude/tests/rules-trim.test.sh, .claude/tests/dispatch.test.sh, .claude/tests/lib.test.sh, .claude/tests/phase-guard.test.sh, .claude/tests/sigpipe.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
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

**Writes:** `.claude/harness/rules.md`, `.claude/harness/procedure.md`, `.claude/agents/test-developer.md`, `.claude/agents/lead-po.md`, `.claude/skills/tdd-cycle/reference/cases.md`, `.claude/hooks/lib.sh`, `.claude/hooks/phase-guard.sh`, `scripts/check-sigpipe.sh`, `.claude/tests/rules-map.conf`, `.claude/tests/rules-trim.test.sh`, `.claude/tests/dispatch.test.sh`, `.claude/tests/lib.test.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/sigpipe.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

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
classifies as `harness` (`bash scripts/classify.sh <path>`, run for all 17),
so the lock lets any phase write any of them and the split is by decision.

| Phase | Who | Writes |
|---|---|---|
| RED | `test-developer` | `rules-trim.test.sh`, `dispatch.test.sh`, the comment lines of `lib.test.sh`, `phase-guard.test.sh` and `sigpipe.test.sh` (C-3), `floors.conf`, `floors.test.sh`. The suites load and run; the assertions over the real tree are red because nothing has moved. The handoff lists every new assertion that passed on arrival with the control that earns it |
| GREEN | `feature-developer` | `rules.md`, `procedure.md`, `test-developer.md`, `lead-po.md`, `cases.md`, the comment lines of `.claude/hooks/lib.sh`, `.claude/hooks/phase-guard.sh` and `scripts/check-sigpipe.sh` (C-3), `rules-map.conf`, `VERSION` (the next release number). It shows `git diff <RED commit> -- .claude/tests ':!.claude/tests/rules-map.conf'` empty |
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
| `.claude/tests/lib.test.sh:850` | "the rule rules.md already states for classify.sh" (comment) | RED, the same way |
| `.claude/tests/phase-guard.test.sh:1147` | the same phrase (comment) | RED |
| `.claude/tests/sigpipe.test.sh:645` | "rules.md requires: a test that needs this answer asks for it." (comment) | RED |
| the five agent files, lines 12-15 | "`.claude/harness/rules.md` says why, and says that the orchestrator records the model it actually resolved" | still true (C-2's first new paragraph); not written for this |
| `.claude/tests/plan.test.sh:531`, `860` | "rules.md wants the resolved model recorded", "the record `rules.md` requires" | still true (C-2); no needle matches; not written |
| `.claude/harness/procedure.md:349`, `.claude/tests/dispatch.test.sh:678`, `.claude/tests/procedure.test.sh:3574`, `.claude/skills/diff-review/SKILL.md:151` | "the phase table in `rules.md`" | stays; not written |
| `README.md:141` | "under SCAFFOLD, the bootstrap story's source and tests (see `rules.md`)" | still true (the first two sentences stay); not in the scan |
| `.claude/tests/settings.test.sh:140`, `172` | "rules.md, \"Portability\"" | stays |
| `scripts/plan.sh:12`, `351`, `.claude/harness/models.conf:6`, `38`, `.claude/tests/plan.test.sh:7` | "`rules.md` says a model choice with no recorded verdict is folklore", "the brief out-performed the model" | **already untrue at `3b20e2f`**: `rules.md` holds neither `folklore` nor `out-performed` (`grep -c` gives 0). Not made by this story and not fixed by it; Notes |

After RED's edits the scan over the real tree prints exactly

    .claude/hooks/lib.sh: points at text rules.md no longer holds
    .claude/hooks/phase-guard.sh: points at text rules.md no longer holds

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

**DV-2. Every old assertion is still there.** Run
`VERBOSE=1 bash scripts/selftest.sh rules-trim dispatch` on `3b20e2f` and on
the story's tree, and compare the assertion titles. Every baseline title
**must** appear after, passing, either unchanged, or with `rules.md`
replaced by a home's name, or as one of the titles C-4 marks as changing.
Any other difference fails. RED cannot run the "after" half. **Owner:
GATES.** Paste the two counts per suite (floors today: `rules-trim` 186,
`dispatch` 343) and the list of titles that changed. This is a comparison,
not a mutation.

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
