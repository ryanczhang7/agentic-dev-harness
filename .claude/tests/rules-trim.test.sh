#!/usr/bin/env bash
# rules.md keeps every rule and moves its worked cases out (HARNESS-087).
#
# rules.md is imported into every turn by CLAUDE.md, so every line of it is
# paid for on every turn. The worked cases - the anecdotes that are the
# evidence for a rule, not the rule - move to
# .claude/skills/tdd-cycle/reference/cases.md, which is loaded by the phase it
# is about, and the rule that cited each one points at it by path.
#
# The sites are prose, so nothing executes them: the shape `tdd-cycle` calls
# "code no machine you have can execute: grep for the shape". It pins that the
# rules are PRESENT (by their opening lines, read out of the file - C-1), that
# the cases MOVED (by needle - C-2), and that the line count is under the cap
# (a number settled by decision - C-5). It cannot pin that a reflowed rule kept
# every sentence; the reviewer judges that half (C-1).
#
# `rules_trim_problems <root>` prints one line per violation, in the story's
# C-4 shapes, and is silent on a compliant tree. It runs over REPO_ROOT, which
# is what is red until GREEN moves the text, and over fixtures built compliant
# by construction with one site regressed at a time, where it must print
# exactly the one line naming that site. The fixtures are what make the
# real-tree assertions mean anything. DV-1 in the story is the same probe
# against a REAL line of rules.md, owned by GATES.
#
# Pure bash over the files (mapfile, whole-line and prefix compares, as
# reporting.test.sh does): no fork per check.
#
# Matching semantics, each pinned by a control below:
#   - a heading or table header is a WHOLE line; every other C-1 entry is a
#     PREFIX at column 0 (an indented copy does not count);
#   - "still carries" is judged over rules.md JOINED (each line trimmed, joined
#     with one space), so a needle reflowed across two lines is still seen;
#   - "present in cases.md" is judged PER LINE, and only after a line starting
#     `## ` outside a ``` fence (a `### ` heading does not count);
#   - a `# ` section runs to the next column-0 `# ` line outside a ``` fence;
#     its pointer is the fixed string `reference/cases.md` anywhere in it. A
#     section whose heading is missing is reported once, as the missing
#     heading, not again as a missing pointer;
#   - SKILL.md's entry is a line beginning "- `reference/cases.md`" inside its
#     `## Details` section (to the next `## ` line), the shape of the three
#     entries already there.
#
# HARNESS-092: every pointer NAMES a heading. The fixed string above says a
# section points at cases.md; it never read WHICH case, so a renamed heading
# or a mistyped pointer resolved to nothing and nothing said so.
#   - a pointer is read from rules.md JOINED (the same J as "still carries"):
#     each occurrence of "`reference/cases.md`, \"" opens one, and its text
#     runs to the first `")` after it, exclusive. Inner `"` and `$` are
#     ordinary characters of the text; the terminator is two characters
#     because no heading contains `")`. An opener with no `")` after it ends
#     the scan (nothing on the real tree is shaped so; AC-6 would see it);
#   - a pointer written in any other shape is not a pointer to this check
#     (story C-4: the syntax is not changed, and that is accepted);
#   - a text RESOLVES when some line of cases.md outside a ``` fence is exactly
#     `## ` and the text: a whole-line compare, so a prefix, a suffix and a
#     case difference all fail. A failing pointer is reported once per
#     occurrence, after the rules.md lines and before the cases.md ones;
#   - POINTERS below is the settled list of the real tree (story C-1), and the
#     real-tree extraction must equal it, so the "resolves" assertion cannot
#     pass by finding nothing. Pure bash string ops over J, no grep or sed.
#
# HARNESS-153: every always-loaded rule has an id, its consumers and a home.
# The corpus (.claude/tests/rules-corpus.txt) is every paragraph unit of
# CLAUDE.md and .claude/harness/rules.md at 7591d0f, one per line under a
# stable unit id; the registry (.claude/tests/rules-map.conf) gives each rule
# its consumers and homes. `rules_map_problems <root> [<reading>]` prints one
# line per violation and is silent on a compliant tree:
#   - nothing lost: every unit is in a home its rule declares (or a `changed`
#     row's needle is);
#   - nothing unreachable: for every consumer, one declared home that delivers
#     to it holds every unit of the rule; a pointer home is named by a line of
#     the always-loaded text;
#   - the registry is closed (known tokens, one row per rule) and its `rule`
#     rows equal RULE_ROWS below, so a consumer dropped is an edit in two files;
#     its other rows equal OTHER_ROWS, so a `changed` row added is one too.
# It reads CLAUDE.md, rules.md, the agent files, and a part of
# .claude/harness/procedure.md by asking scripts/procedure.sh in a scratch root
# with a stub story (story Contract C-5): it re-implements no marker. On a
# bootstrapped or adopted tree CLAUDE.md is the project's own and is not read
# (C-6, "The reading"). At most ten processes per call, whatever the corpus
# holds (AC-6, counted with _spawns.sh). The suite no longer declares CLAUDE.md
# fixture-only: it reads it.

. "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"
. "$(dirname "${BASH_SOURCE[0]}")/_spawns.sh"

WORK="$(mktemp -d 2>/dev/null || mktemp -d -t harness.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

# --- the settled values (story Contract: read out, not re-derived) -----------

# AC-1 / C-5. Settled by decision, not measured: rules.md was 399 lines on
# 2026-10-31 (release 101), and still 399 on 2026-11-03 (release 105). The
# planner's estimate of 280 was wrong: GREEN measured 369 on 2026-11-03 with
# every C-2 case moved, and the user set 370 (Amendments, A-1). Raising it
# later is this one line.
CAP=370

RULES=".claude/harness/rules.md"
CASES=".claude/skills/tdd-cycle/reference/cases.md"
SKILL=".claude/skills/tdd-cycle/SKILL.md"
POINTER='reference/cases.md'
SKILL_ENTRY='- `reference/cases.md`'
DETAILS='## Details'

# C-1, whole lines: the six headings and the two table header lines.
WHOLE='# Path ownership
# The model each agent runs on
# Phase permissions
# Non-negotiables
# Mutation work per story
# Reporting to the user
| Agent | Writes | Never writes |
| Phase | May write | Meaning |'

# C-1, line prefixes at column 0. Each was read out of rules.md at release 105
# and begins exactly one line of it there.
PREFIXES='**The bootstrap exception.**
**`.gitignore` has no single owner.**
**Portability.**
**A test that needs this answer asks for it; it does not reimplement it.**
**The per-phase plan is `.claude/harness/models.conf`, not a judgement made
**RED may declare a test dependency, and only a test dependency.**
**When RED needs something the manifest cannot carry, it stops and says so.**
**A gate failure whose only legal fix is a write the current phase forbids is a
- **Lockfiles are permitted unchecked.**
- **Some ecosystems have no in-file split at all**
- **That is a property of the assertion, not of the phase or the run.**
- **An assertion'"'"'s needle is part of the assertion, and a needle that cannot
- **A rule is probed against the tree it judges, not only against fixtures you
- **Narrowing an input domain can be correct; loosening a comparison is always a
- **Required per story.**
- **How a mutation runs.**
- **Not per story.**
- **Lead with the outcome.**
- **One next action, last.**
- **Plain words.**
- **Working notes stay in the story.**
- **Evidence, not a diagnosis.**
- **Five items, then offer the rest.**
- **Agent-to-agent artefacts are exempt.**
- A test that has never been observed to fail is not a test.
- A gate that has never been observed to fail is not a gate.
- Do not weaken an assertion, add a `skip`, widen a tolerance, or delete a
- Acceptance criteria are frozen once a story leaves PLANNED, for the same
- `## Gate results` is written by `scripts/gates.sh`, never by hand.
- `depends_on` and `branch` in a story'"'"'s frontmatter are enforced by
- Do not commit `.claude/state/**`.
- Agentic scaffolding (`.claude/`, `docs/`, `scripts/`, `.github/`) never ships'

# C-2, the case needles. Each occurs exactly once in rules.md at release 105.
NEEDLES='four private copies in one project drifted apart
compared "the default model" against a stronger one
"a lockfile is permitted unchecked"
IMPLAUSIBLE: sed -i option
ci-local: 15 passed, 0 failed
`check-grep-count.sh` was probed with
read a here-string as a heredoc opener
written into `lib.sh` in release 38
keeping `-0` out of the coordinate generator
on HARNESS-014 the
The backup path is explicit rather than `$TMPDIR`'

# AC-3: the sections a case moved out of, and the budget section.
POINTED='Path ownership
The model each agent runs on
Non-negotiables
Mutation work per story'

# HARNESS-092 C-1: the eight pointer texts of rules.md, in file order, read out
# of it at release 113 (lines 67-68, 101, 208, 226-227, 246-247, 269-270,
# 299-300, 308). 4 and 5 name one heading twice.
OPEN='`reference/cases.md`, "'
CLOSE='")'
POINTERS='Four private copies of "a source module"
"The default model" against itself
Four needles that could not fail
Three guards green over a tree they could not see
Three guards green over a tree they could not see
Negative zero: narrow the generator, not the comparison
A backup that went to an unset $TMPDIR
HARNESS-014: eighteen mutations, no defect'

# --- reading -----------------------------------------------------------------

# load <file>   LN := the file's lines, a trailing CR dropped from each; empty
# when the file does not exist.
load() {
  local i
  LN=()
  [ -f "$1" ] || return 0
  mapfile -t LN < "$1"
  for i in "${!LN[@]}"; do LN[i]="${LN[i]%$'\r'}"; done
}

# has <needle> <text>   Fixed-string containment; nothing in the needle is a
# glob.
has() {
  case "$2" in *"$1"*) return 0 ;; esac
  return 1
}

# is_fence <line>   Its first non-blank characters are three backticks.
is_fence() {
  local t="${1#"${1%%[![:space:]]*}"}" tick='```'
  [ "${t:0:3}" = "$tick" ]
}

# whole_count <line>   N := how many lines of LN are exactly <line>.
whole_count() {
  local l
  N=0
  for l in "${LN[@]}"; do [ "$l" = "$1" ] && N=$((N + 1)); done
  return 0
}

# prefix_count <prefix>   N := how many lines of LN begin with <prefix>, at
# column 0.
prefix_count() {
  local l
  N=0
  for l in "${LN[@]}"; do [ "${l:0:${#1}}" = "$1" ] && N=$((N + 1)); done
  return 0
}

# joined   J := LN, each line trimmed of leading and trailing white space,
# joined with one space.
joined() {
  local l t
  J=""
  for l in "${LN[@]}"; do
    t="${l#"${l%%[![:space:]]*}"}"
    t="${t%"${t##*[![:space:]]}"}"
    J="$J $t"
  done
}

# h1_section <heading>   R := from the line of LN exactly <heading> up to, not
# including, the next column-0 line starting `# ` outside a ``` fence, or EOF.
h1_section() {
  local l on=0 fence=0
  R=""
  for l in "${LN[@]}"; do
    if [ "$on" = 0 ]; then
      [ "$l" = "$1" ] && { on=1; R="$l"; }
      continue
    fi
    if is_fence "$l"; then fence=$((1 - fence)); R="$R"$'\n'"$l"; continue; fi
    if [ "$fence" = 0 ] && [ "${l:0:2}" = "# " ]; then break; fi
    R="$R"$'\n'"$l"
  done
  return 0
}

# h2_section <heading>   R := from the line of LN exactly <heading> up to, not
# including, the next line starting `## `.
h2_section() {
  local l on=0
  R=""
  for l in "${LN[@]}"; do
    if [ "$on" = 0 ]; then
      [ "$l" = "$1" ] && { on=1; R="$l"; }
      continue
    fi
    [ "${l:0:3}" = "## " ] && break
    R="$R"$'\n'"$l"
  done
  return 0
}

# placed <needle>   S := where <needle> stands in LN: `under` when some line
# holding it follows a `## ` line outside a ``` fence, `above` when it occurs
# only before any such line, `missing` when no line holds it.
placed() {
  local l h2=0 fence=0
  S=missing
  for l in "${LN[@]}"; do
    if is_fence "$l"; then fence=$((1 - fence)); fi
    if [ "$fence" = 0 ] && [ "${l:0:3}" = "## " ]; then h2=1; fi
    if has "$1" "$l"; then
      if [ "$h2" = 1 ]; then S=under; return 0; fi
      S=above
    fi
  done
  return 0
}

# pointer_texts   P := the pointer texts of J, in order (HARNESS-092 C-1).
pointer_texts() {
  local rest="$J"
  P=()
  while has "$OPEN" "$rest"; do
    rest="${rest#*"$OPEN"}"
    has "$CLOSE" "$rest" || break
    P+=("${rest%%'")'*}")
    rest="${rest#*'")'}"
  done
  return 0
}

# h2_headings   H := the text after `## ` of every line of LN that starts `## `
# outside a ``` fence (the toggle `placed` uses).
h2_headings() {
  local l fence=0
  H=()
  for l in "${LN[@]}"; do
    if is_fence "$l"; then fence=$((1 - fence)); fi
    if [ "$fence" = 0 ] && [ "${l:0:3}" = "## " ]; then H+=("${l:3}"); fi
  done
  return 0
}

# resolves <text>   Some entry of H is exactly <text>.
resolves() {
  local h
  for h in "${H[@]}"; do [ "$h" = "$1" ] && return 0; done
  return 1
}

# pointer_list <root>   The pointer texts of <root>'s rules.md, one per line.
pointer_list() {
  local p out=""
  load "$1/$RULES"; joined; pointer_texts
  for p in "${P[@]}"; do out="$out${out:+$'\n'}$p"; done
  printf '%s' "$out"
}

# --- the guard ---------------------------------------------------------------

# rules_trim_problems <root>   One line per violation, in the C-4 shapes;
# silent when the tree under <root> is compliant. Always returns 0: the output
# is the verdict, so a caller compares it against the empty string.
rules_trim_problems() {
  local root="$1" line needle sec
  # AC-1, AC-2, AC-3 (rules.md half)
  load "$root/$RULES"
  [ "${#LN[@]}" -gt "$CAP" ] && printf 'rules.md: %d lines, the cap is %d\n' "${#LN[@]}" "$CAP"
  while IFS= read -r line; do
    whole_count "$line"
    [ "$N" -ge 1 ] || printf 'rules.md: missing line "%s"\n' "$line"
  done <<LIST
$WHOLE
LIST
  while IFS= read -r line; do
    prefix_count "$line"
    [ "$N" -ge 1 ] || printf 'rules.md: missing line "%s"\n' "$line"
  done <<LIST
$PREFIXES
LIST
  joined
  while IFS= read -r needle; do
    has "$needle" "$J" && printf 'rules.md: still carries "%s"\n' "$needle"
  done <<LIST
$NEEDLES
LIST
  while IFS= read -r sec; do
    whole_count "# $sec"
    [ "$N" -ge 1 ] || continue           # reported above as a missing line
    h1_section "# $sec"
    has "$POINTER" "$R" || printf 'rules.md: %s does not point at %s\n' "$sec" "$POINTER"
  done <<LIST
$POINTED
LIST
  # HARNESS-092: every pointer's text is a ## heading of cases.md
  pointer_texts
  load "$root/$CASES"
  h2_headings
  local p
  for p in "${P[@]}"; do
    resolves "$p" || printf 'rules.md: points at "%s", not a ## heading of cases.md\n' "$p"
  done

  # AC-3 (cases.md half)
  load "$root/$CASES"
  while IFS= read -r needle; do
    placed "$needle"
    case "$S" in
      missing) printf 'cases.md: missing "%s"\n' "$needle" ;;
      above)   printf 'cases.md: "%s" is not under a ## heading\n' "$needle" ;;
    esac
  done <<LIST
$NEEDLES
LIST

  # AC-4
  load "$root/$SKILL"
  h2_section "$DETAILS"
  local found=0
  while IFS= read -r line; do
    [ "${line:0:${#SKILL_ENTRY}}" = "$SKILL_ENTRY" ] && found=1
  done <<REGION
$R
REGION
  [ "$found" = 1 ] || printf 'SKILL.md: does not list %s\n' "$POINTER"
  return 0
}

# only <prefix> <text>   The lines of <text> beginning <prefix>.
only() {
  local l out=""
  while IFS= read -r l; do
    [ "${l:0:${#1}}" = "$1" ] && out="$out${out:+$'\n'}$l"
  done <<TEXT
$2
TEXT
  printf '%s' "$out"
}

# count_lines <text>   How many non-empty lines.
count_lines() {
  local l n=0
  while IFS= read -r l; do [ -n "$l" ] && n=$((n + 1)); done <<TEXT
$1
TEXT
  printf '%d' "$n"
}

# --- a compliant fixture, by construction ------------------------------------
# Minimal files that satisfy every rule above, written out literally rather
# than generated from the lists, so a typo in a list makes the compliant
# fixture report it. Their wording is nobody's contract: GREEN writes the real
# files. Built, not copied: in RED the real tree is what is not compliant.
#
# Deliberate shapes, each pinning a region rule:
#   - `# Path ownership` holds a ``` fence with a `# ` shell comment BEFORE its
#     pointer: the section ends at the next heading, not at the comment;
#   - the needles in cases.md sit under `## ` headings, after a preamble that
#     names none of them, with a fence holding a `## ` comment in one section.
compliant_fixture() { # <dir>
  local d="$1"
  mkdir -p "$d/.claude/harness" "$d/.claude/skills/tdd-cycle/reference"
  cat > "$d/$RULES" <<'EOF'
# Path ownership

| Agent | Writes | Never writes |
|---|---|---|
| **Lead PO** | docs | source |

**The bootstrap exception.** A bootstrap story writes everything.

**`.gitignore` has no single owner.** Whoever adds a tool.

**Portability.** Bash, awk and coreutils.

```bash
# a shell comment inside a fence, not a heading
bash scripts/classify.sh --list source src
```

**A test that needs this answer asks for it; it does not reimplement it.**
Ask classify.sh (the case: `tdd-cycle`, `reference/cases.md`, "Four private
copies of "a source module"").

# The model each agent runs on

**The per-phase plan is `.claude/harness/models.conf`, not a judgement made
fresh each story.** Record what each dispatch resolved to (the case:
`tdd-cycle`, `reference/cases.md`, ""The default model" against itself").

# Phase permissions

| Phase | May write | Meaning |
|---|---|---|
| `RED` | test | failing tests only |

**RED may declare a test dependency, and only a test dependency.** Dev block
(the case: `reference/cases.md`, ""The default model" against itself").

- **Lockfiles are permitted unchecked.** No split to read.
- **Some ecosystems have no in-file split at all** - go.mod.

**When RED needs something the manifest cannot carry, it stops and says so.**

**A gate failure whose only legal fix is a write the current phase forbids is a
return to RED.**

# Non-negotiables

- A test that has never been observed to fail is not a test.
- **That is a property of the assertion, not of the phase or the run.** Earn it.
- A gate that has never been observed to fail is not a gate.
- **An assertion's needle is part of the assertion, and a needle that cannot
  fail is a test that cannot fail.** Anchor it (the case: `tdd-cycle`,
  `reference/cases.md`, "Four needles that could not fail").
- **A rule is probed against the tree it judges, not only against fixtures you
  wrote.** Mutate a real line.
- Do not weaken an assertion, add a `skip`, widen a tolerance, or delete a
  case to reach green.
- **Narrowing an input domain can be correct; loosening a comparison is always a
  weakening.** Name the design clause.
- Acceptance criteria are frozen once a story leaves PLANNED, for the same
  reason tests are frozen.
- `## Gate results` is written by `scripts/gates.sh`, never by hand.
- `depends_on` and `branch` in a story's frontmatter are enforced by
  `phase.sh set`.
- Do not commit `.claude/state/**`. A `.bak` means a failed restore (the
  case: `tdd-cycle`, `reference/cases.md`,
  "A backup that went to an unset $TMPDIR").
- Agentic scaffolding (`.claude/`, `docs/`, `scripts/`, `.github/`) never ships
  in a production image.

# Mutation work per story

The budget (the case: `tdd-cycle`, `reference/cases.md`, "HARNESS-014: eighteen mutations, no defect").

- **Required per story.** One earning mutation.
- **How a mutation runs.** Through mutate.sh.
- **Not per story.** Exhaustive earning.

# Reporting to the user

- **Lead with the outcome.** What is now true.
- **One next action, last.** One thing.
- **Plain words.** Say it plainly.
- **Working notes stay in the story.** Not in chat.
- **Evidence, not a diagnosis.** Point at it.
- **Five items, then offer the rest.** About five.
- **Agent-to-agent artefacts are exempt.** Complete, not short.
EOF
  cat > "$d/$CASES" <<'EOF'
# Cases

The evidence behind rules in rules.md, moved here.

## Four private copies of "a source module"

Four private copies in one project... four private copies in one project drifted apart.

## "The default model" against itself

Two stories once
compared "the default model" against a stronger one, and neither could say.

## Four needles that could not fail

- `"a lockfile is permitted unchecked"` asserted an absence.
- `IMPLAUSIBLE: sed -i option` satisfied the needle.

```bash
## a fenced comment, not a heading
grep '^ci-local:'
```

- matched `ci-local: 15 passed, 0 failed` - the suite's line.

## Three guards green over a tree they could not see

- `check-grep-count.sh` was probed with one shape.
- `check-sigpipe.sh` read a here-string as a heredoc opener and went blind.
- The warning was written into `lib.sh` in release 38.

## Negative zero: narrow the generator, not the comparison

Fixed by keeping `-0` out of the coordinate generator.

## HARNESS-014: eighteen mutations, no defect

Nothing bounded it: on HARNESS-014 the mutation work was 18 mutations.

## A backup that went to an unset $TMPDIR

The backup path is explicit rather than `$TMPDIR` because that variable is unset.
EOF
  cat > "$d/$SKILL" <<'EOF'
# The RED to GREEN cycle

## Details

- `reference/red-phase.md` - choosing the test level
- `reference/cases.md` - the worked cases behind rules.md
- `reference/handoff.md` - what crosses the context boundary

## Why the lock exists

Because.
EOF
}

# HARNESS-092 C-3: the compliant fixture's six pointers, in file order. Each
# quotes a fixture heading whole: the first wraps at column 0, the fifth wraps
# twice and indented (its opener ends one line, the way rules.md 299-300
# does), the second and third name one heading twice, and three of them carry
# an inner `"` or a `$`.
FIX_POINTERS='Four private copies of "a source module"
"The default model" against itself
"The default model" against itself
Four needles that could not fail
A backup that went to an unset $TMPDIR
HARNESS-014: eighteen mutations, no defect'

# fresh_case <name>   A new compliant fixture; echoes its path.
fresh_case() { local d="$WORK/$1"; rm -rf "$d"; compliant_fixture "$d"; printf '%s' "$d"; }

# subst <file> <from> <to>   Replace every fixed-string occurrence, line by
# line. <to> may hold a newline, to split a line. No `sed -i` (GNU-only).
subst() {
  local l out=""
  load "$1"
  for l in "${LN[@]}"; do out="$out${l//"$2"/"$3"}"$'\n'; done
  printf '%s' "$out" > "$1"
}

# drop <file> <fixed>   Delete every line containing <fixed>.
drop() {
  local l out=""
  load "$1"
  for l in "${LN[@]}"; do has "$2" "$l" || out="$out$l"$'\n'; done
  printf '%s' "$out" > "$1"
}

# pad_to <file> <n>   Append filler lines until the file has exactly <n>.
pad_to() {
  local have
  load "$1"; have=${#LN[@]}
  while [ "$have" -lt "$2" ]; do printf 'filler\n' >> "$1"; have=$((have + 1)); done
}

# ---------------------------------------------------------------------------
describe "the pinned lists are the Contract's, whole"

n_whole="$(count_lines "$WHOLE")"; n_pref="$(count_lines "$PREFIXES")"
n_need="$(count_lines "$NEEDLES")"; n_ptr="$(count_lines "$POINTED")"; n_ptrs="$(count_lines "$POINTERS")"
assert_eq "C-1: 8 whole lines (6 headings, 2 table headers) and 32 prefixes; C-2: 11 needles; AC-3: 4 pointed sections; HARNESS-092 C-1: 8 pointer texts" \
  "8 32 11 4 8" "$n_whole $n_pref $n_need $n_ptr $n_ptrs"

# ---------------------------------------------------------------------------
describe "the real tree (red until GREEN moves the cases)"

OUT="$(rules_trim_problems "$REPO_ROOT")"
assert_eq "AC-1: rules.md is at most $CAP lines" \
  "" "$(while IFS= read -r l; do case "$l" in 'rules.md: '*' lines, the cap is '*) printf '%s\n' "$l" ;; esac; done <<< "$OUT")"
assert_eq "AC-2: rules.md keeps every C-1 heading, table header and rule opener" \
  "" "$(only 'rules.md: missing line ' "$OUT")"
assert_eq "AC-3: rules.md no longer carries any C-2 case needle" \
  "" "$(only 'rules.md: still carries ' "$OUT")"
assert_eq "AC-3: cases.md carries every C-2 case needle, each under a ## heading" \
  "" "$(only 'cases.md: ' "$OUT")"
assert_eq "AC-3: each of the four sections a case left points at reference/cases.md" \
  "" "$(while IFS= read -r l; do case "$l" in *' does not point at '*) printf '%s\n' "$l" ;; esac; done <<< "$OUT")"
assert_eq "AC-4: tdd-cycle's SKILL.md lists reference/cases.md under ## Details" \
  "" "$(only 'SKILL.md: ' "$OUT")"
assert_eq "HARNESS-092 AC-6: the pointer texts of rules.md are exactly C-1's eight, in file order" \
  "$POINTERS" "$(pointer_list "$REPO_ROOT")"
assert_eq "HARNESS-092 AC-1: every pointer in rules.md names a ## heading of cases.md" \
  "" "$(only 'rules.md: points at ' "$OUT")"
assert_eq "rules_trim_problems over the real tree prints nothing: every rule kept, every case moved and pointed at" \
  "" "$OUT"

# ---------------------------------------------------------------------------
describe "the fixture: compliant by construction"

d="$(fresh_case compliant)"
assert_eq "the compliant fixture is silent (a fence holding a # comment inside a section, needles under ## headings after a preamble)" \
  "" "$(rules_trim_problems "$d")"
assert_eq "HARNESS-092 C-3: the compliant fixture's six pointers are extracted whole, in order, the wrapped ones joined by one space" \
  "$FIX_POINTERS" "$(pointer_list "$d")"

# ---------------------------------------------------------------------------
describe "AC-1  the cap"

d="$(fresh_case at-cap)"; pad_to "$d/$RULES" "$CAP"
assert_eq "a rules.md of exactly $CAP lines is within the cap" "" "$(rules_trim_problems "$d")"
d="$(fresh_case over-cap)"; pad_to "$d/$RULES" "$((CAP + 1))"
assert_eq "a rules.md one line over the cap is reported with its count" \
  "rules.md: $((CAP + 1)) lines, the cap is $CAP" "$(rules_trim_problems "$d")"

# ---------------------------------------------------------------------------
describe "AC-2  every rule opener stays, exactly"

d="$(fresh_case h-demoted)"; subst "$d/$RULES" '# Phase permissions' '## Phase permissions'
assert_eq "a heading demoted to ## is a missing heading" \
  'rules.md: missing line "# Phase permissions"' "$(rules_trim_problems "$d")"

d="$(fresh_case h-suffixed)"; subst "$d/$RULES" '# Non-negotiables' '# Non-negotiables, and more'
assert_eq "a heading is a whole line: a longer line beginning with it does not count, and its pointer is not reported twice" \
  'rules.md: missing line "# Non-negotiables"' "$(rules_trim_problems "$d")"

d="$(fresh_case bold)"; subst "$d/$RULES" '**Portability.**' '**Portable.**'
assert_eq "a reworded bold paragraph opener is reported, naming it" \
  'rules.md: missing line "**Portability.**"' "$(rules_trim_problems "$d")"

d="$(fresh_case bold-rewrapped)"
subst "$d/$RULES" 'not a judgement made' 'not a'$'\n''judgement made'
assert_eq "a wrapped opener whose first line is broken differently is reported: GREEN keeps today's break" \
  'rules.md: missing line "**The per-phase plan is `.claude/harness/models.conf`, not a judgement made"' \
  "$(rules_trim_problems "$d")"

d="$(fresh_case labelled-indented)"; subst "$d/$RULES" '- **Plain words.**' '  - **Plain words.**'
assert_eq "a labelled bullet opener is pinned at column 0: an indented copy does not count" \
  'rules.md: missing line "- **Plain words.**"' "$(rules_trim_problems "$d")"

d="$(fresh_case unlabelled)"; drop "$d/$RULES" '- Do not commit `.claude/state/**`.'
assert_eq "a deleted unlabelled bullet is reported, naming its first line" \
  'rules.md: missing line "- Do not commit `.claude/state/**`."' "$(rules_trim_problems "$d")"

d="$(fresh_case table)"; subst "$d/$RULES" '| Agent | Writes | Never writes |' '| Agent | Writes | Never writes | Notes |'
assert_eq "a table header is a whole line: a changed header is reported" \
  'rules.md: missing line "| Agent | Writes | Never writes |"' "$(rules_trim_problems "$d")"

# ---------------------------------------------------------------------------
describe "AC-3  every case moves to cases.md, under a heading, and is pointed at"

d="$(fresh_case still-carries)"
subst "$d/$RULES" '  weakening.** Name the design clause.' '  weakening.** IMPLAUSIBLE: sed -i option is the opposite.'
assert_eq "a rules.md still carrying one needle is reported with exactly one line" \
  'rules.md: still carries "IMPLAUSIBLE: sed -i option"' "$(rules_trim_problems "$d")"

d="$(fresh_case still-carries-wrapped)"
subst "$d/$RULES" '- **How a mutation runs.** Through mutate.sh.' '- **How a mutation runs.** As on HARNESS-014'$'\n''  the work was large.'
assert_eq "a needle reflowed across two lines of rules.md is still seen" \
  'rules.md: still carries "on HARNESS-014 the"' "$(rules_trim_problems "$d")"

d="$(fresh_case cases-missing-one)"; drop "$d/$CASES" 'keeping `-0` out of the coordinate generator'
assert_eq "a needle missing from cases.md is reported, naming it" \
  'cases.md: missing "keeping `-0` out of the coordinate generator"' "$(rules_trim_problems "$d")"

d="$(fresh_case cases-preamble)"
drop "$d/$CASES" 'The backup path is explicit rather than'
subst "$d/$CASES" 'The evidence behind rules in rules.md, moved here.' \
  'The evidence behind rules. The backup path is explicit rather than `$TMPDIR` here.'
assert_eq "a needle only in the preamble, before any ## heading, is reported as not under one" \
  'cases.md: "The backup path is explicit rather than `$TMPDIR`" is not under a ## heading' "$(rules_trim_problems "$d")"

d="$(fresh_case cases-h3)"
{ printf '# Cases\n\n### A sub-heading only\n\nfour private copies in one project drifted apart.\n\n'; cat "$d/$CASES"; } > "$WORK/cases-h3.md"
drop "$WORK/cases-h3.md" 'Four private copies in one project...'
cp "$WORK/cases-h3.md" "$d/$CASES"
assert_eq "a ### heading is not a ## heading" \
  'cases.md: "four private copies in one project drifted apart" is not under a ## heading' "$(rules_trim_problems "$d")"

d="$(fresh_case cases-fenced-h2)"
{ printf '# Cases\n\n```bash\n## a comment, not a heading\n```\n\nfour private copies in one project drifted apart.\n\n'; cat "$d/$CASES"; } > "$WORK/cases-f.md"
drop "$WORK/cases-f.md" 'Four private copies in one project...'
cp "$WORK/cases-f.md" "$d/$CASES"
assert_eq "a ## line inside a fence is not a heading" \
  'cases.md: "four private copies in one project drifted apart" is not under a ## heading' "$(rules_trim_problems "$d")"

d="$(fresh_case cases-absent)"; rm -f "$d/$CASES"
want=""
while IFS= read -r nd; do want="$want${want:+$'\n'}rules.md: points at \"$nd\", not a ## heading of cases.md"; done <<LIST
$FIX_POINTERS
LIST
while IFS= read -r nd; do want="$want${want:+$'\n'}cases.md: missing \"$nd\""; done <<LIST
$NEEDLES
LIST
assert_eq "with no cases.md, each of the fixture's 6 pointers is reported, then each of the 11 needles missing, in Contract order" \
  "$want" "$(rules_trim_problems "$d")"

d="$(fresh_case pointer-moved)"
subst "$d/$RULES" '`tdd-cycle`, `reference/cases.md`, ""The default model" against itself").' '`tdd-cycle`).'
subst "$d/$RULES" '- **Some ecosystems have no in-file split at all** - go.mod.' \
  '- **Some ecosystems have no in-file split at all** - go.mod (`reference/cases.md`).'
assert_eq "a section whose pointer moved to the next section is reported, naming the section" \
  'rules.md: The model each agent runs on does not point at reference/cases.md' "$(rules_trim_problems "$d")"

d="$(fresh_case pointer-bare)"
subst "$d/$RULES" 'The budget (the case: `tdd-cycle`, `reference/cases.md`, "HARNESS-014: eighteen mutations, no defect").' 'The budget (the case: `cases.md`).'
assert_eq "a pointer that names cases.md without reference/ is not the path" \
  'rules.md: Mutation work per story does not point at reference/cases.md' "$(rules_trim_problems "$d")"

# ---------------------------------------------------------------------------
describe "AC-4  SKILL.md lists cases.md under ## Details"

d="$(fresh_case skill-elsewhere)"
drop "$d/$SKILL" '- `reference/cases.md`'
printf -- '- `reference/cases.md` - listed in the wrong section\n' >> "$d/$SKILL"
assert_eq "an entry outside ## Details does not count" \
  'SKILL.md: does not list reference/cases.md' "$(rules_trim_problems "$d")"

d="$(fresh_case skill-prose)"
subst "$d/$SKILL" '- `reference/cases.md` - the worked cases behind rules.md' 'See reference/cases.md for the cases.'
assert_eq "a mention in ## Details that is not a list entry does not count" \
  'SKILL.md: does not list reference/cases.md' "$(rules_trim_problems "$d")"

d="$(fresh_case skill-absent)"; rm -f "$d/$SKILL"
assert_eq "a missing SKILL.md is reported once" \
  'SKILL.md: does not list reference/cases.md' "$(rules_trim_problems "$d")"

# ---------------------------------------------------------------------------
# HARNESS-092: every pointer names a heading. Each case is the compliant
# fixture with one site changed, one fault, and the whole report compared.

# pt <text>   The one line the guard prints for a pointer that does not resolve.
pt() { printf 'rules.md: points at "%s", not a ## heading of cases.md' "$1"; }

describe "HARNESS-092 AC-2  a pointer's text is exactly a ## heading"

d="$(fresh_case ptr-typo)"
subst "$d/$RULES" '"Four needles that could not fail")' '"Four needles that could not fial")'
assert_eq "AC-2: a mistyped pointer is reported as one line, quoting its text verbatim" \
  "$(pt 'Four needles that could not fial')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-prefix)"
subst "$d/$RULES" '"Four needles that could not fail")' '"Four needles")'
assert_eq "AC-2: a pointer quoting a strict prefix of a heading does not resolve" \
  "$(pt 'Four needles')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-suffix)"
subst "$d/$RULES" '"Four needles that could not fail")' '"needles that could not fail")'
assert_eq "AC-2: a pointer quoting a strict suffix of a heading does not resolve" \
  "$(pt 'needles that could not fail')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-case)"
subst "$d/$RULES" '"Four needles that could not fail")' '"four needles that could not fail")'
assert_eq "AC-2: a pointer differing from its heading in case only does not resolve" \
  "$(pt 'four needles that could not fail')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-twice)"
subst "$d/$RULES" '"The default model" against itself")' '"The default model" against itselves")'
assert_eq "AC-2: a failing text pointed at twice is reported once per occurrence" \
  "$(pt '"The default model" against itselves')"$'\n'"$(pt '"The default model" against itselves')" \
  "$(rules_trim_problems "$d")"

d="$(fresh_case heading-renamed)"
subst "$d/$CASES" '## Four needles that could not fail' '## Four needles that could not fall'
assert_eq "AC-2: a heading renamed in cases.md leaves its pointer reported, and the needles under it still placed" \
  "$(pt 'Four needles that could not fail')" "$(rules_trim_problems "$d")"

describe "HARNESS-092 AC-3  a wrapped pointer is read joined"

d="$(fresh_case ptr-unwrapped)"
drop "$d/$RULES" 'copies of "a source module"").'
subst "$d/$RULES" '`reference/cases.md`, "Four private' '`reference/cases.md`, "Four private copies of "a source module"").'
assert_eq "AC-3 control: the wrapped pointer's text on one line resolves too" \
  "" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-wrapped-indented)"
subst "$d/$RULES" 'copies of "a source module"").' '    copies of "a source module"").'
assert_eq "AC-3: a wrapped pointer whose second line is indented resolves: lines are trimmed before they are joined" \
  "" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-wrapped-bad)"
subst "$d/$RULES" 'copies of "a source module"").' 'copies of "a source modules"").'
assert_eq "AC-3: a wrapped pointer that does not resolve is one line, its text joined by a single space" \
  "$(pt 'Four private copies of "a source modules"')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-oneline-bad)"
drop "$d/$RULES" 'copies of "a source module"").'
subst "$d/$RULES" '`reference/cases.md`, "Four private' '`reference/cases.md`, "Four private copies of "a source modules"").'
assert_eq "AC-3 control: the same failing text on one line is reported identically" \
  "$(pt 'Four private copies of "a source modules"')" "$(rules_trim_problems "$d")"

describe "HARNESS-092 AC-4  inner quotes and \$ are part of the text"

d="$(fresh_case ptr-inner-open)"
subst "$d/$RULES" '`tdd-cycle`, `reference/cases.md`, ""The default model" against itself")' \
  '`tdd-cycle`, `reference/cases.md`, "The default model" against itself")'
assert_eq "AC-4 control: a pointer that drops the inner opening quote is reported with that exact text" \
  "$(pt 'The default model" against itself')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-inner-close)"
subst "$d/$RULES" 'copies of "a source module"").' 'copies of "a source module").'
assert_eq "AC-4 control: a pointer that drops the inner closing quote ends at the first \") and is reported" \
  "$(pt 'Four private copies of "a source module')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-dollar)"
subst "$d/$RULES" '"A backup that went to an unset $TMPDIR")' '"A backup that went to an unset TMPDIR")'
assert_eq "AC-4 control: the \$ is a character of the heading: a pointer without it does not resolve" \
  "$(pt 'A backup that went to an unset TMPDIR')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-other-var)"
subst "$d/$RULES" '"A backup that went to an unset $TMPDIR")' '"A backup that went to an unset $HOME")'
assert_eq "AC-4 control: a \$ in a pointer is never expanded: \$HOME is reported as written" \
  "$(pt 'A backup that went to an unset $HOME')" "$(rules_trim_problems "$d")"

describe "HARNESS-092 AC-5  a ## line inside a fence is not a heading"

d="$(fresh_case ptr-fenced)"
subst "$d/$RULES" '"Four needles that could not fail")' '"a fenced comment, not a heading")'
assert_eq "AC-5: a pointer naming a ## line inside a fence of cases.md is reported" \
  "$(pt 'a fenced comment, not a heading')" "$(rules_trim_problems "$d")"

d="$(fresh_case ptr-unfenced)"
subst "$d/$RULES" '"Four needles that could not fail")' '"a fenced comment, not a heading")'
subst "$d/$CASES" '```bash' ''
subst "$d/$CASES" '```' ''
assert_eq "AC-5 control: the same ## line with the fence removed resolves" \
  "" "$(rules_trim_problems "$d")"

describe "HARNESS-092 C-2  where the pointer lines stand in a report"

d="$(fresh_case ptr-order)"
subst "$d/$RULES" '  weakening.** Name the design clause.' '  weakening.** IMPLAUSIBLE: sed -i option is the opposite.'
subst "$d/$RULES" '"Four needles that could not fail")' '"Four needles")'
drop "$d/$CASES" 'keeping `-0` out of the coordinate generator'
assert_eq "C-2: a pointer line comes after the rules.md lines and before the cases.md ones" \
  'rules.md: still carries "IMPLAUSIBLE: sed -i option"'$'\n'"$(pt 'Four needles')"$'\n''cases.md: missing "keeping `-0` out of the coordinate generator"' \
  "$(rules_trim_problems "$d")"

# ===========================================================================
# HARNESS-153. Every always-loaded rule has an id, its consumers and a home,
# and a check fails when one is lost or unreachable. The constants are the
# story's Contract (C-2, C-3, C-6), read out, not re-derived; every message is
# C-6's, compared as a whole line.
# ===========================================================================

RM_CORPUS=".claude/tests/rules-corpus.txt"
RM_MAP=".claude/tests/rules-map.conf"
RM_PROC_SH="scripts/procedure.sh"
RM_PROC_LIB=".claude/hooks/lib.sh"
RM_PROC_MD=".claude/harness/procedure.md"

# C-2: the corpus's unit count, cut by RED's own script from 7591d0f's
# CLAUDE.md (36) and rules.md (48, plus the seven sentence cuts: 55). A fixture
# assigns its own around the call.
RULES_MAP_UNITS=91

# C-3: the registry's `rule` rows, in rules_map_rows' shape and order. AC-5:
# the real registry must equal this, row for row.
RULE_ROWS='cm.intro | all | CLAUDE.md
cm.loop | all | CLAUDE.md
cm.law | all | CLAUDE.md
cm.phase-lock | all | CLAUDE.md
cm.two-stories | on-event:second-worktree | CLAUDE.md
cm.where | all | CLAUDE.md
cm.run | all | CLAUDE.md
cm.run.mutate | unclear | CLAUDE.md
cm.run.suites | orchestrator:GATES, role:test-developer, role:lead-po | CLAUDE.md
cm.run.code-vs-commit | unclear | CLAUDE.md
cm.run.ci-local | unclear | CLAUDE.md
cm.run.fast | role:test-developer, role:feature-developer, orchestrator:RED, orchestrator:GREEN | CLAUDE.md
cm.run.queue | unclear | CLAUDE.md
cm.context | all | CLAUDE.md
cm.reporting | all | CLAUDE.md
ru.path-ownership | all | rules.md
ru.bootstrap | role:lead-po | rules.md
ru.portability | unclear | rules.md
ru.classify | role:test-developer | rules.md
ru.models.why | all | rules.md
ru.models | orchestrator:PLANNED, orchestrator:RED, orchestrator:GREEN, orchestrator:GATES, orchestrator:REVIEW, role:lead-po | rules.md
ru.phase-permissions | all | rules.md
ru.red-manifest | role:test-developer | rules.md
ru.red-manifest.stop | role:test-developer, orchestrator:RED | rules.md
ru.non-negotiables | all | rules.md
ru.history | reference | rules.md
ru.mutation-budget | unclear | rules.md
ru.reporting | all | rules.md'

# C-4: every row of the registry that is not a `rule` row, in
# rules_map_other_rows' shape and order. "The real registry has the 28 `rule`
# rows of C-3 and nothing else", so empty. A later story that adds a `changed`
# or `pointer` row adds it here too, in the same commit: a `changed` row with
# a one-word needle drops a paragraph, and without this it would be an edit in
# one file (diff review round 1, finding 1).
OTHER_ROWS=''

# C-3's Units column, per rule, in RULE_ROWS's order.
RULE_UNITS='cm.intro 2
cm.loop 2
cm.law 6
cm.phase-lock 2
cm.two-stories 12
cm.where 1
cm.run 3
cm.run.mutate 1
cm.run.suites 1
cm.run.code-vs-commit 1
cm.run.ci-local 1
cm.run.fast 1
cm.run.queue 1
cm.context 1
cm.reporting 1
ru.path-ownership 4
ru.bootstrap 1
ru.portability 1
ru.classify 6
ru.models.why 1
ru.models 3
ru.phase-permissions 3
ru.red-manifest 5
ru.red-manifest.stop 1
ru.non-negotiables 14
ru.history 3
ru.mutation-budget 5
ru.reporting 8'

# C-2, C-3: the 91 unit ids of the real corpus, in file order (CLAUDE.md
# first). A rule's units need not be adjacent: cm.run/3, ru.bootstrap/1,
# ru.phase-permissions/3 and the three ru.history units sit between others.
RULES_MAP_IDS='cm.intro/1
cm.intro/2
cm.loop/1
cm.loop/2
cm.law/1
cm.law/2
cm.law/3
cm.law/4
cm.law/5
cm.law/6
cm.phase-lock/1
cm.phase-lock/2
cm.two-stories/1
cm.two-stories/2
cm.two-stories/3
cm.two-stories/4
cm.two-stories/5
cm.two-stories/6
cm.two-stories/7
cm.two-stories/8
cm.two-stories/9
cm.two-stories/10
cm.two-stories/11
cm.two-stories/12
cm.where/1
cm.run/1
cm.run/2
cm.run.mutate/1
cm.run.suites/1
cm.run.code-vs-commit/1
cm.run.ci-local/1
cm.run.fast/1
cm.run.queue/1
cm.run/3
cm.context/1
cm.reporting/1
ru.path-ownership/1
ru.path-ownership/2
ru.path-ownership/3
ru.bootstrap/1
ru.path-ownership/4
ru.portability/1
ru.classify/1
ru.classify/2
ru.classify/3
ru.classify/4
ru.classify/5
ru.classify/6
ru.models.why/1
ru.models/1
ru.models/2
ru.models/3
ru.phase-permissions/1
ru.phase-permissions/2
ru.red-manifest/1
ru.red-manifest/2
ru.red-manifest/3
ru.red-manifest/4
ru.red-manifest/5
ru.red-manifest.stop/1
ru.phase-permissions/3
ru.non-negotiables/1
ru.non-negotiables/2
ru.non-negotiables/3
ru.non-negotiables/4
ru.history/1
ru.non-negotiables/5
ru.non-negotiables/6
ru.history/2
ru.non-negotiables/7
ru.history/3
ru.non-negotiables/8
ru.non-negotiables/9
ru.non-negotiables/10
ru.non-negotiables/11
ru.non-negotiables/12
ru.non-negotiables/13
ru.non-negotiables/14
ru.mutation-budget/1
ru.mutation-budget/2
ru.mutation-budget/3
ru.mutation-budget/4
ru.mutation-budget/5
ru.reporting/1
ru.reporting/2
ru.reporting/3
ru.reporting/4
ru.reporting/5
ru.reporting/6
ru.reporting/7
ru.reporting/8'

# --- HARNESS-153: the check --------------------------------------------------
#
# rules_map_problems <root> [<reading>]   One line per violation, in C-6's
# shapes and order: the `corpus:` lines, then registry lines in registry
# order (then a `procedure:<part>:` line for a part procedure.sh would not
# print), then unit lines in corpus order, then `is not given` and pointer
# lines in registry order. Silent on a compliant tree; always returns 0.
# <reading> is template (the default), bootstrapped or adopted, and the caller
# asks left_reading for it: on the last two CLAUDE.md is not read and is taken
# to hold every unit, needle and trigger line.
#
# Pure bash over the files. The only processes it starts are one mkdir and one
# bash per procedure part the registry names, so at most ten (AC-6).
#
# rules_map_rows <root>   The registry's `rule` rows, `<rule id> | <consumers>
# | <homes>`, each list joined with `, ` in the order written. AC-5 compares it
# against RULE_ROWS.

RM_AGENTS=" lead-po lead-designer test-developer feature-developer mutation-tester "
RM_PHASES=" PLANNED RED GREEN GATES REVIEW "
RM_PARTS=" head PLANNED RED GREEN GATES REVIEW returns rules finish "
RM_STUB="RULESMAP-1"
RM_OPEN="procedure: printing every block:"

# rm_norm <text>   RM_T := <text> with every run of space, tab, CR and newline
# made one space, leading and trailing space removed.
rm_norm() {
  local IFS=$' \t\n'
  local -a w=()
  read -r -d '' -a w <<<"${1//$'\r'/ }"
  IFS=' '
  RM_T="${w[*]}"
  return 0
}

# rm_words <file>   RM_T := the file's normalised text; empty when it is
# missing (C-5: a known home whose file is missing reads as empty).
rm_words() {
  local -a a=()
  local s
  RM_T=""
  [ -f "$1" ] || return 0
  mapfile -t a < "$1"
  printf -v s '%s\n' "${a[@]}"
  rm_norm "$s"
}

# rm_trim <text>   RM_T := <text> without leading and trailing white space.
rm_trim() {
  RM_T="${1#"${1%%[![:space:]]*}"}"
  RM_T="${RM_T%"${RM_T##*[![:space:]]}"}"
}

# rm_split <list>   RM_L := the comma-separated <list>, each item trimmed.
rm_split() {
  local -a raw=()
  local x
  RM_L=()
  IFS=',' read -r -a raw <<<"$1"
  for x in "${raw[@]}"; do rm_trim "$x"; RM_L+=("$RM_T"); done
  return 0
}

# rm_join <item>...   RM_T := the items joined with `, `.
rm_join() { local s; printf -v s '%s, ' "$@"; RM_T="${s%, }"; }

# rm_parse <root>   The registry into the caller's RR_ID, RR_CONS, RR_HOMES
# (one entry per `rule` row, each list trimmed and joined with `, `), PTR
# (`<rule id>|<path>` -> trigger line) and CHG (`<unit id>|<home>` -> needle),
# with CHG_KEYS in the order written.
rm_parse() {
  local -a rows=() f=()
  local l i x
  mapfile -t rows < "$1/$RM_MAP"
  for l in "${rows[@]}"; do
    l="${l%$'\r'}"
    rm_trim "$l"
    [ -n "$RM_T" ] || continue
    [ "${RM_T:0:1}" = "#" ] && continue
    f=()
    IFS='|' read -r -a f <<<"$l"
    for i in "${!f[@]}"; do rm_trim "${f[i]}"; f[i]="$RM_T"; done
    case "${f[0]-}" in
      rule)
        RR_ID+=("${f[1]-}")
        rm_split "${f[2]-}"; rm_join "${RM_L[@]}"; RR_CONS+=("$RM_T")
        rm_split "${f[3]-}"; rm_join "${RM_L[@]}"; RR_HOMES+=("$RM_T") ;;
      pointer)
        x="${f[1]-}|${f[2]-}"; PTR[$x]="${f[3]-}" ;;
      changed)
        x="${f[1]-}|${f[2]-}"
        [ -n "${CHG[$x]+x}" ] || CHG_KEYS+=("$x")
        CHG[$x]="${f[3]-}" ;;
    esac
  done
  return 0
}

# rm_consumer_ok <token>   One of C-5's consumer tokens.
rm_consumer_ok() {
  local n
  case "$1" in
    all|unclear|reference) return 0 ;;
    role:?*) case "$RM_AGENTS" in *" ${1#role:} "*) return 0 ;; esac ;;
    orchestrator:?*) case "$RM_PHASES" in *" ${1#orchestrator:} "*) return 0 ;; esac ;;
    on-event:?*)
      n="${1#on-event:}"
      [ -z "${n//[abcdefghijklmnopqrstuvwxyz0123456789-]/}" ] && return 0 ;;
  esac
  return 1
}

# rm_kind <root> <token>   RM_T := claude, rules, agent, part, pointer, or
# unknown (C-5's home tokens).
rm_kind() {
  local a
  RM_T=unknown
  case "$2" in
    CLAUDE.md) RM_T=claude; return 0 ;;
    rules.md) RM_T=rules; return 0 ;;
    procedure:*)
      case "$RM_PARTS" in *" ${2#procedure:} "*) RM_T=part ;; esac
      return 0 ;;
    .claude/agents/*.md)
      a="${2#.claude/agents/}"; a="${a%.md}"
      case "$RM_AGENTS" in *" $a "*) RM_T=agent; return 0 ;; esac ;;
  esac
  case "$2" in ""|*:*|/*) return 0 ;; esac
  [ -f "$1/$2" ] && RM_T=pointer
  return 0
}

# rm_delivers <consumer> <home>   Whether C-5's table has <home> deliver to
# <consumer>. DV-3 (owner GATES) makes this answer yes for every home.
rm_delivers() {
  case "$2" in CLAUDE.md|rules.md) return 0 ;; esac
  case "$1" in
    role:*) [ "$2" = ".claude/agents/${1#role:}.md" ] && return 0 ;;
    orchestrator:*)
      case "$2" in "procedure:${1#orchestrator:}"|procedure:returns|procedure:rules) return 0 ;; esac ;;
    on-event:*) [ "${KIND[$2]-}" = pointer ] && return 0 ;;
    reference) case "$2" in .claude/*|procedure:*) return 0 ;; esac ;;
  esac
  return 1
}

# rm_holds <home> <unit index>   Whether <home> holds the unit: the needle of
# a changed row for that unit and home when there is one, else the unit's
# text, is in the home's normalised text. An empty needle is never found. On a
# bootstrapped or adopted reading CLAUDE.md holds everything.
rm_holds() {
  local n key="${U_ID[$2]}|$1"
  [ "$1" = CLAUDE.md ] && [ "$SKIP_CM" = 1 ] && return 0
  if [ -n "${CHG[$key]+x}" ]; then n="${CHG[$key]}"; else n="${U_TX[$2]}"; fi
  [ -n "$n" ] || return 1
  case "${HT[$1]-}" in *"$n"*) return 0 ;; esac
  return 1
}

# rm_copy <from> <to>   A copy made with builtins; an absent <from> gives an
# empty <to>.
rm_copy() {
  local -a a=()
  [ -f "$1" ] && mapfile -t a < "$1"
  if [ "${#a[@]}" -gt 0 ]; then printf '%s\n' "${a[@]}" > "$2"; else : > "$2"; fi
}

# rm_read_parts <root>   HT[procedure:<part>] for each of the caller's PARTS,
# asked of procedure.sh (C-5): the root's script, lib.sh and procedure file
# copied into a scratch root under WORK with one stub story, RULESMAP-1, a
# PLANNED feature, so the script cannot fail open for want of a story. One
# mkdir, then one bash per part. Output that is the fail-open print is never
# taken as a part.
rm_read_parts() {
  local s="$WORK/rules-map-procedure" p out
  mkdir -p "$s/scripts" "$s/.claude/hooks" "$s/.claude/harness" "$s/docs/backlog/stories"
  rm_copy "$1/$RM_PROC_SH" "$s/$RM_PROC_SH"
  rm_copy "$1/$RM_PROC_LIB" "$s/$RM_PROC_LIB"
  rm_copy "$1/$RM_PROC_MD" "$s/$RM_PROC_MD"
  printf -- '---\nid: %s\ntype: feature\nphase: PLANNED\n---\n' "$RM_STUB" > "$s/docs/backlog/stories/$RM_STUB.md"
  for p in "${PARTS[@]}"; do
    out="$(bash "$s/$RM_PROC_SH" "$RM_STUB" --parts "$p" 2>/dev/null)"
    if [ "${out:0:${#RM_OPEN}}" = "$RM_OPEN" ]; then
      printf 'procedure:%s: procedure.sh printed every block\n' "$p"
      HT[procedure:$p]=""
    else
      rm_norm "$out"; HT[procedure:$p]="$RM_T"
    fi
  done
  return 0
}

rules_map_rows() { # <root>
  local -a RR_ID=() RR_CONS=() RR_HOMES=() CHG_KEYS=()
  local -A PTR=() CHG=()
  local i
  [ -f "$1/$RM_MAP" ] || return 0
  rm_parse "$1"
  for i in "${!RR_ID[@]}"; do
    printf '%s | %s | %s\n' "${RR_ID[i]}" "${RR_CONS[i]}" "${RR_HOMES[i]}"
  done
  return 0
}

# rules_map_other_rows <root>   Every row of the registry whose first field is
# not `rule` - `pointer`, `changed`, or a kind misspelt, which rm_parse would
# skip - in the order written, each field trimmed and the fields joined with
# ` | `. Comments and blank lines are not rows. Compared against OTHER_ROWS
# (diff review round 1, finding 1).
rules_map_other_rows() { # <root>
  local -a rows=() f=()
  local l i out raw
  [ -f "$1/$RM_MAP" ] || return 0
  mapfile -t rows < "$1/$RM_MAP"
  for l in "${rows[@]}"; do
    l="${l%$'\r'}"
    rm_trim "$l"
    [ -n "$RM_T" ] || continue
    [ "${RM_T:0:1}" = "#" ] && continue
    raw="$RM_T"
    f=()
    IFS='|' read -r -a f <<<"$l"
    rm_trim "${f[0]-}"
    [ "$RM_T" = rule ] && continue
    out=""
    for i in "${!f[@]}"; do
      rm_trim "${f[i]}"
      if [ "$i" = 0 ]; then out="$RM_T"; else out="$out | $RM_T"; fi
    done
    # A row that joins to nothing (a bare `|`) is still a row: print it as
    # written, so it cannot vanish from the comparison.
    [ -n "$out" ] || out="$raw"
    printf '%s\n' "$out"
  done
  return 0
}

rules_map_problems() { # <root> [<reading>]
  local root="$1" reading="${2:-template}" SKIP_CM=0 miss=0
  case "$reading" in
    template) ;;
    bootstrapped|adopted) SKIP_CM=1 ;;
    *) printf 'reading: %s is not bootstrapped, template or adopted\n' "$reading"; return 0 ;;
  esac
  [ -f "$root/$RM_CORPUS" ] || { printf '%s: file is missing\n' "$RM_CORPUS"; miss=1; }
  [ -f "$root/$RM_MAP" ] || { printf '%s: file is missing\n' "$RM_MAP"; miss=1; }
  [ "$miss" = 0 ] || return 0

  local -a CL=() U_ID=() U_TX=() U_RULE=() U_DUP=() RR_ID=() RR_CONS=() RR_HOMES=() CHG_KEYS=() PARTS=() hs=() cs=()
  local -A PTR=() CHG=() HT=() KIND=() SEEN=() BAD=() ROWS=() TWICE=() UNITS=() REP=() NEED=()
  local i j k l id tx r h c p ok all key ALWAYS="" have_always=0

  # The corpus (AC-1).
  mapfile -t CL < "$root/$RM_CORPUS"
  [ "${#CL[@]}" = "$RULES_MAP_UNITS" ] \
    || printf 'corpus: %d units, expected %s\n' "${#CL[@]}" "$RULES_MAP_UNITS"
  for i in "${!CL[@]}"; do
    l="${CL[i]%$'\r'}"
    id="${l%%$'\t'*}"; tx="${l#*$'\t'}"
    if [ "$id" = "$l" ] || [ -z "$id" ] || [ -z "$tx" ]; then
      printf 'corpus: line %d is not <unit id><TAB><text>\n' "$((i + 1))"
      continue
    fi
    j="${#U_ID[@]}"
    U_ID+=("$id"); U_TX+=("$tx"); U_RULE+=("${id%/*}")
    case "${SEEN[$id]-}" in
      "") SEEN[$id]=1; U_DUP+=(0); r="${id%/*}"; UNITS[$r]="${UNITS[$r]-} $j" ;;
      1) SEEN[$id]=2; U_DUP+=(1) ;;
      *) U_DUP+=(2) ;;
    esac
  done

  # The registry (AC-5): one row per rule, known tokens, at least one unit.
  rm_parse "$root"
  for i in "${!RR_ID[@]}"; do
    r="${RR_ID[i]}"
    if [ -n "${ROWS[$r]+x}" ]; then
      [ -n "${TWICE[$r]+x}" ] || printf '%s: listed twice\n' "$r"
      TWICE[$r]=1; BAD[$r]=1
      continue
    fi
    ROWS[$r]="$i"
    rm_split "${RR_CONS[i]}"
    for c in "${RM_L[@]}"; do
      rm_consumer_ok "$c" || { printf '%s: unknown consumer %s\n' "$r" "$c"; BAD[$r]=1; }
    done
    rm_split "${RR_HOMES[i]}"
    for h in "${RM_L[@]}"; do
      rm_kind "$root" "$h"
      if [ "$RM_T" = unknown ]; then printf '%s: unknown home %s\n' "$r" "$h"; BAD[$r]=1; else KIND[$h]="$RM_T"; fi
    done
    [ -z "${BAD[$r]+x}" ] || continue
    [ -n "${UNITS[$r]+x}" ] || printf '%s: no unit in the corpus\n' "$r"
  done

  # Every home of a rule still judged, read once.
  for i in "${!RR_ID[@]}"; do
    r="${RR_ID[i]}"
    [ "${ROWS[$r]}" = "$i" ] && [ -z "${BAD[$r]+x}" ] || continue
    rm_split "${RR_HOMES[i]}"
    for h in "${RM_L[@]}"; do
      [ -z "${HT[$h]+x}" ] || continue
      case "${KIND[$h]}" in
        claude) HT[$h]=""; [ "$SKIP_CM" = 1 ] || { rm_words "$root/CLAUDE.md"; HT[$h]="$RM_T"; } ;;
        rules) rm_words "$root/$RULES"; HT[$h]="$RM_T" ;;
        agent|pointer) rm_words "$root/$h"; HT[$h]="$RM_T" ;;
        part) [ -n "${NEED[$h]+x}" ] || { NEED[$h]=1; PARTS+=("${h#procedure:}"); } ;;
      esac
    done
  done
  [ "${#PARTS[@]}" -eq 0 ] || rm_read_parts "$root"

  # Every unit in a declared home (AC-2).
  for j in "${!U_ID[@]}"; do
    id="${U_ID[j]}"; r="${U_RULE[j]}"
    case "${U_DUP[j]}" in
      1) printf '%s: listed twice\n' "$id"; continue ;;
      2) continue ;;
    esac
    [ -z "${BAD[$r]+x}" ] || continue
    if [ -z "${ROWS[$r]+x}" ]; then
      printf '%s: no rule row for %s\n' "$id" "$r"; REP[$j]=1
      continue
    fi
    rm_split "${RR_HOMES[${ROWS[$r]}]}"; hs=("${RM_L[@]}")
    for k in "${CHG_KEYS[@]}"; do
      [ "${k%%|*}" = "$id" ] || continue
      h="${k#*|}"; ok=0
      for c in "${hs[@]}"; do [ "$c" = "$h" ] && ok=1; done
      if [ "$ok" = 0 ]; then
        printf '%s: changed row names %s, which is not a home of %s\n' "$id" "$h" "$r"; REP[$j]=1
      elif ! rm_holds "$h" "$j"; then
        printf '%s: its changed text is not in %s\n' "$id" "$h"; REP[$j]=1
      fi
    done
    [ -z "${REP[$j]+x}" ] || continue
    ok=0
    for h in "${hs[@]}"; do rm_holds "$h" "$j" && { ok=1; break; }; done
    [ "$ok" = 1 ] || { rm_join "${hs[@]}"; printf '%s: not in %s\n' "$id" "$RM_T"; REP[$j]=1; }
  done

  # Every consumer given the rule, every pointer pointed at (AC-3, AC-4).
  for i in "${!RR_ID[@]}"; do
    r="${RR_ID[i]}"
    [ "${ROWS[$r]}" = "$i" ] && [ -z "${BAD[$r]+x}" ] && [ -n "${UNITS[$r]+x}" ] || continue
    rm_split "${RR_HOMES[i]}"; hs=("${RM_L[@]}")
    rm_split "${RR_CONS[i]}"; cs=("${RM_L[@]}")
    rm_join "${hs[@]}"; all="$RM_T"
    for c in "${cs[@]}"; do
      ok=0
      for h in "${hs[@]}"; do
        rm_delivers "$c" "$h" || continue
        ok=1
        for j in ${UNITS[$r]}; do
          [ -z "${REP[$j]+x}" ] || continue
          rm_holds "$h" "$j" || { ok=0; break; }
        done
        [ "$ok" = 0 ] || break
      done
      [ "$ok" = 1 ] || printf '%s: %s is not given %s\n' "$r" "$c" "$all"
    done
    for h in "${hs[@]}"; do
      [ "${KIND[$h]}" = pointer ] || continue
      key="$r|$h"; rm_norm "${PTR[$key]-}"; p="$RM_T"; ok=0
      if [ -n "$p" ]; then
        case "$p" in
          *"$h"*)
            if [ "$SKIP_CM" = 1 ]; then ok=1
            else
              if [ "$have_always" = 0 ]; then
                rm_words "$root/CLAUDE.md"; ALWAYS="$RM_T"
                rm_words "$root/$RULES"; ALWAYS="$ALWAYS $RM_T"; have_always=1
              fi
              case "$ALWAYS" in *"$p"*) ok=1 ;; esac
            fi ;;
        esac
      fi
      [ "$ok" = 1 ] || printf '%s: no line in the always-loaded text points at %s\n' "$r" "$h"
    done
  done
  return 0
}

# --- HARNESS-153: reading the pinned data (the suite's side) ----------------

# rm_ids <corpus file>   The unit ids of a corpus, one per line, in order: the
# text before each line's first TAB.
rm_ids() {
  local a=() l out=""
  mapfile -t a < "$1"
  for l in "${a[@]}"; do out="$out${out:+$'\n'}${l%%$'\t'*}"; done
  printf '%s' "$out"
}

# rm_unit_counts <ids>   "<rule id> <n>" per rule, in the order of each rule's
# first unit. A unit id is `<rule id>/<k>`.
rm_unit_counts() {
  local l r c out="" order=()
  local -A n=()
  while IFS= read -r l; do
    [ -n "$l" ] || continue
    r="${l%/*}"
    if [ -z "${n[$r]+x}" ]; then order+=("$r"); n[$r]=0; fi
    c="${n[$r]}"; n[$r]=$((c + 1))
  done <<IDS
$1
IDS
  for r in "${order[@]}"; do out="$out${out:+$'\n'}$r ${n[$r]}"; done
  printf '%s' "$out"
}

# rm_first <text>   The first word of every line: a rule id out of RULE_ROWS
# or RULE_UNITS.
rm_first() {
  local l out=""
  while IFS= read -r l; do out="$out${out:+$'\n'}${l%% *}"; done <<TEXT
$1
TEXT
  printf '%s' "$out"
}

# rm_swap <from> <to> <text>   <text> with every fixed-string <from> made <to>.
rm_swap() {
  local l out=""
  while IFS= read -r l; do out="$out${out:+$'\n'}${l//"$1"/"$2"}"; done <<TEXT
$3
TEXT
  printf '%s' "$out"
}

# --- HARNESS-153: a compliant fixture, by construction -----------------------
# Three units in two rules. fx.a's one unit is in CLAUDE.md, wrapped and
# indented differently from the corpus line; fx.b's two are in rules.md, one
# of them holding a TAB and a run of spaces. The registry's second row is
# padded and spaced oddly, so trimming is exercised. Nothing here is anybody's
# contract but the suite's.
FX_A='Alpha rule: every story is one cycle, and a story that is not is split.'
FX_B1='Beta rule: tests are frozen in GREEN, and a wrong test goes back to RED.'
FX_B2='- Gamma: one story, one lock.'
FX_TD=".claude/agents/test-developer.md"
FX_FD=".claude/agents/feature-developer.md"
FX_PO=".claude/agents/lead-po.md"
FX_SKILL=".claude/skills/fx/SKILL.md"
FX_TRIGGER="Before you open a second worktree, read $FX_SKILL first."

rm_fixture() { # <dir>
  local d="$1"
  rm -rf "$d"
  mkdir -p "$d/.claude/harness" "$d/.claude/tests" "$d/.claude/agents" "$d/.claude/skills/fx"
  cat > "$d/CLAUDE.md" <<'EOF'
# House rules

Alpha rule: every story is
one cycle, and a story that is not
   is split.

@.claude/harness/rules.md
EOF
  cat > "$d/$RULES" <<'EOF'
# Rules

Beta rule: tests are frozen in GREEN,
  and a wrong test goes back to RED.

- Gamma: one	story,   one lock.
EOF
  printf '%s\t%s\n' fx.a/1 "$FX_A" fx.b/1 "$FX_B1" fx.b/2 "$FX_B2" > "$d/$RM_CORPUS"
  cat > "$d/$RM_MAP" <<'EOF'
# a fixture registry

rule | fx.a | all | CLAUDE.md
  rule    |  fx.b |role:test-developer ,  orchestrator:RED|rules.md
EOF
}

# rm_case <name>   A fresh compliant fixture; echoes its path.
rm_case() { local d="$WORK/rm-$1"; rm_fixture "$d"; printf '%s' "$d"; }

# rm_map <dir> <line>...   Replace the fixture's registry with these lines.
rm_map() { local d="$1"; shift; printf '%s\n' "$@" > "$d/$RM_MAP"; }

# rm_put <dir> <relative path> <line>...   Write a file of the fixture.
rm_put() { local d="$1" f="$2"; shift 2; printf '%s\n' "$@" > "$d/$f"; }

# rm_run <dir> [<reading>]   The check over a fixture, with its three units.
rm_run() { RULES_MAP_UNITS=3 rules_map_problems "$@"; }

# rm_procedure <dir>   The fixture gets the real procedure.sh and lib.sh and a
# small procedure.md with all nine markers, in order: the GATES block and the
# returns block hold fx.b's two units, no other block does.
rm_procedure() {
  local d="$1"
  mkdir -p "$d/scripts" "$d/.claude/hooks"
  cp "$REPO_ROOT/$RM_PROC_SH" "$d/$RM_PROC_SH"
  cp "$REPO_ROOT/$RM_PROC_LIB" "$d/$RM_PROC_LIB"
  cat > "$d/$RM_PROC_MD" <<'EOF'
Act as the **lead-po** orchestrator for $1.

**PLANNED → RED.** Plan the story.

**RED → GREEN.** Write the tests.

**GREEN → GATES.** Make them pass.

**GATES → REVIEW.** Beta rule: tests are frozen in GREEN, and a wrong
test goes back to RED.

- Gamma: one story, one lock.

**REVIEW → DONE.** Merge it.

**Returning to RED from GREEN or GATES.** Beta rule: tests are frozen in
GREEN, and a wrong test goes back to RED. - Gamma: one story, one lock.

Rules for you as orchestrator:

- Change phase only with phase.sh.

Finish by reporting what is now true.
EOF
}

# rm_pointer <dir>   fx.b moves to a pointer home: a skill file holding both
# its units, an on-event consumer, a `pointer` row, and the trigger line
# appended to CLAUDE.md.
rm_pointer() {
  local d="$1"
  rm_put "$d" "$FX_SKILL" "$FX_B1" "$FX_B2"
  printf '\n%s\n' "$FX_TRIGGER" >> "$d/CLAUDE.md"
  rm_map "$d" 'rule | fx.a | all | CLAUDE.md' \
    "rule | fx.b | on-event:second-worktree | $FX_SKILL" \
    "pointer | fx.b | $FX_SKILL | $FX_TRIGGER"
}

# rm_trace <trace file> <root> <units>   One call of the check under set -x,
# with _spawns.sh's PS4 set inside the traced shell; its stdout is dropped.
rm_trace() {
  ( PS4="$SPAWN_PS4"; set -x; RULES_MAP_UNITS="$3" rules_map_problems "$2" > /dev/null ) 2> "$1"
}

# rm_total <trace file>   spawn_tally's TOTAL for it.
rm_total() { spawn_count "$(spawn_tally "$1")" TOTAL; }

# ---------------------------------------------------------------------------
describe "HARNESS-153: the pinned values are the Contract's, whole"

assert_eq "C-3: 28 rule rows and 91 unit ids are pinned, and RULES_MAP_UNITS is 91" \
  "28 91 91" "$(count_lines "$RULE_ROWS") $(count_lines "$RULES_MAP_IDS") $RULES_MAP_UNITS"
assert_eq "C-3: the pinned unit ids give every rule C-3's unit count, rules in the order of their first unit" \
  "$RULE_UNITS" "$(rm_unit_counts "$RULES_MAP_IDS")"
assert_eq "C-3: RULE_ROWS and the unit counts name the same 28 rules, in the same order" \
  "$(rm_first "$RULE_UNITS")" "$(rm_first "$RULE_ROWS")"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-1: the corpus is today's text"

mapfile -t RM_REAL < "$REPO_ROOT/$RM_CORPUS"
assert_eq "AC-1: the real corpus has exactly $RULES_MAP_UNITS lines, the number the suite pins" \
  "$RULES_MAP_UNITS" "${#RM_REAL[@]}"
assert_eq "AC-1: the real corpus's unit ids are C-3's, in file order, CLAUDE.md first" \
  "$RULES_MAP_IDS" "$(rm_ids "$REPO_ROOT/$RM_CORPUS")"

d="$(rm_case compliant)"
assert_eq "AC-1..AC-5: the compliant fixture is silent (a paragraph re-wrapped, re-indented and with a TAB and a run of spaces is still found)" \
  "" "$(rm_run "$d")"
assert_eq "AC-5: rules_map_rows gives the fixture's rule rows trimmed, each list joined with ', ' in the order written" \
  "fx.a | all | CLAUDE.md
fx.b | role:test-developer, orchestrator:RED | rules.md" "$(rules_map_rows "$d")"

d="$(rm_case corpus-short)"; drop "$d/$RM_CORPUS" "$FX_B2"
assert_eq "AC-1 control: a corpus with one line removed gives exactly one line, its count against the pinned one" \
  "corpus: 2 units, expected 3" "$(rm_run "$d")"

d="$(rm_case corpus-twice)"; subst "$d/$RM_CORPUS" 'fx.b/2' 'fx.b/1'
assert_eq "AC-1 control: a repeated unit id gives exactly one line naming it" \
  "fx.b/1: listed twice" "$(rm_run "$d")"

d="$(rm_case corpus-no-tab)"; subst "$d/$RM_CORPUS" $'fx.b/1\t' 'fx.b/1 '
assert_eq "AC-1: a corpus line with no TAB is reported by its line number" \
  "corpus: line 2 is not <unit id><TAB><text>" "$(rm_run "$d")"

d="$(rm_case corpus-missing)"; rm -f "$d/$RM_CORPUS"
assert_eq "C-6: a missing corpus is one line and nothing else" \
  "$RM_CORPUS: file is missing" "$(rm_run "$d")"

d="$(rm_case map-missing)"; rm -f "$d/$RM_MAP"
assert_eq "C-6: a missing registry is one line and nothing else" \
  "$RM_MAP: file is missing" "$(rm_run "$d")"

d="$(rm_case crlf)"
for f in CLAUDE.md "$RULES" "$RM_CORPUS" "$RM_MAP"; do crlf_copy "$d/$f" "$d/$f.crlf"; mv "$d/$f.crlf" "$d/$f"; done
assert_eq "C-6 line endings: the compliant fixture with CLAUDE.md, rules.md, the corpus and the registry all CRLF is still silent" \
  "" "$(rm_run "$d")"

d="$(rm_case reading-bad)"
assert_eq "C-6: a reading that is none of the three words is one line and nothing else" \
  "reading: maybe is not bootstrapped, template or adopted" "$(rm_run "$d" maybe)"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-2: nothing is lost"

d="$(rm_case lost)"; drop "$d/$RULES" 'Gamma'
assert_eq "AC-2 control: a unit's paragraph deleted from its home is one line, naming the unit and its homes" \
  "fx.b/2: not in rules.md" "$(rm_run "$d")"

d="$(rm_case lost-elsewhere)"; drop "$d/$RULES" 'Gamma'; printf '\n%s\n' "$FX_B2" >> "$d/CLAUDE.md"
assert_eq "AC-2 control: the paragraph present only in a file that is not a declared home - even an always-loaded one - is the same line" \
  "fx.b/2: not in rules.md" "$(rm_run "$d")"

d="$(rm_case lost-claude)"; drop "$d/CLAUDE.md" 'one cycle'
assert_eq "AC-2, AC-7: with no reading given the tree is read as the template, and a unit lost from CLAUDE.md is reported" \
  "fx.a/1: not in CLAUDE.md" "$(rm_run "$d")"

d="$(rm_case changed-absent)"
printf '%s\n' 'changed | fx.b/2 | rules.md | one story, two locks | reworded' >> "$d/$RM_MAP"
assert_eq "AC-2 control: a changed row whose needle is absent from its home is one line, and not also a lost line" \
  "fx.b/2: its changed text is not in rules.md" "$(rm_run "$d")"

d="$(rm_case changed-present)"
subst "$d/$RULES" '- Gamma: one	story,   one lock.' '- Gamma: each story holds a single lock.'
printf '%s\n' 'changed | fx.b/2 | rules.md | each story holds a single lock | reworded at its home' >> "$d/$RM_MAP"
assert_eq "AC-2: a unit reworded at its home, with a changed row whose needle is there, is silent" \
  "" "$(rm_run "$d")"

d="$(rm_case changed-reworded-no-row)"
subst "$d/$RULES" '- Gamma: one	story,   one lock.' '- Gamma: each story holds a single lock.'
assert_eq "AC-2: the same rewording with no changed row is the unit lost" \
  "fx.b/2: not in rules.md" "$(rm_run "$d")"

d="$(rm_case changed-not-home)"
printf '%s\n' 'changed | fx.b/2 | CLAUDE.md | one cycle | moved' >> "$d/$RM_MAP"
assert_eq "C-6: a changed row naming a file that is not a home of the unit's rule is one line" \
  "fx.b/2: changed row names CLAUDE.md, which is not a home of fx.b" "$(rm_run "$d")"

d="$(rm_case second-home)"; drop "$d/$RULES" 'Gamma'
rm_put "$d" "$FX_TD" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | role:test-developer | rules.md, $FX_TD"
assert_eq "AC-2: a unit found in the second of its rule's homes is not lost, and the home holding every unit delivers" \
  "" "$(rm_run "$d")"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-3: nothing is unreachable"

d="$(rm_case role-other)"; rm_put "$d" "$FX_FD" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | role:test-developer | $FX_FD"
assert_eq "AC-3 control: consumer role:test-developer whose only home is the feature-developer's file is one line" \
  "fx.b: role:test-developer is not given $FX_FD" "$(rm_run "$d")"

d="$(rm_case role-own)"; rm_put "$d" "$FX_TD" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | role:test-developer | $FX_TD"
assert_eq "AC-3: consumer role:test-developer homed in its own agent file is given it" \
  "" "$(rm_run "$d")"

d="$(rm_case role-two)"; rm_put "$d" "$FX_TD" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | role:test-developer, role:lead-po | $FX_TD"
assert_eq "AC-3: one line per consumer not given the rule, the given one silent" \
  "fx.b: role:lead-po is not given $FX_TD" "$(rm_run "$d")"

d="$(rm_case reference)"; rm_put "$d" "$FX_PO" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | reference | $FX_PO"
assert_eq "AC-3: consumer reference is given any home under .claude/" \
  "" "$(rm_run "$d")"

d="$(rm_case all-gates)"; rm_procedure "$d"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' 'rule | fx.b | all | procedure:GATES'
assert_eq "AC-3 control: consumer all whose only home is procedure:GATES is one line (the part holds both units, so nothing is lost)" \
  "fx.b: all is not given procedure:GATES" "$(rm_run "$d")"

d="$(rm_case orch-gates)"; rm_procedure "$d"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' 'rule | fx.b | orchestrator:GATES | procedure:GATES'
assert_eq "AC-3, C-5: consumer orchestrator:GATES is given procedure:GATES, read through procedure.sh" \
  "" "$(rm_run "$d")"

d="$(rm_case orch-returns)"; rm_procedure "$d"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' 'rule | fx.b | orchestrator:RED | procedure:returns'
assert_eq "AC-3, C-5: consumer orchestrator:RED is given procedure:returns, which both story commands print" \
  "" "$(rm_run "$d")"

d="$(rm_case orch-open)"; rm_procedure "$d"; drop "$d/$RM_PROC_MD" 'Finish by reporting'
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' 'rule | fx.b | orchestrator:GATES | rules.md, procedure:GATES'
assert_eq "C-5: when procedure.sh fails open its output is never taken as a part: one line, and the part reads empty" \
  "procedure:GATES: procedure.sh printed every block" "$(rm_run "$d")"

d="$(rm_case unclear)"; rm_put "$d" "$FX_TD" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | unclear | $FX_TD"
assert_eq "AC-3 control: consumer unclear homed anywhere but CLAUDE.md or rules.md is one line" \
  "fx.b: unclear is not given $FX_TD" "$(rm_run "$d")"

d="$(rm_case split)"; rm_put "$d" "$FX_TD" "$FX_B1"; rm_put "$d" "$FX_FD" "$FX_B1" "$FX_B2"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | role:test-developer | $FX_TD, $FX_FD"
assert_eq "AC-3 control: a rule split so one unit is in a delivering home and the other only in a home that does not deliver is one line" \
  "fx.b: role:test-developer is not given $FX_TD, $FX_FD" "$(rm_run "$d")"

d="$(rm_case spread)"; drop "$d/$RULES" 'Beta rule'; drop "$d/$RULES" 'and a wrong test'
rm_put "$d" "$FX_TD" "$FX_B1"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' "rule | fx.b | role:test-developer | $FX_TD, rules.md"
assert_eq "AC-3: two delivering homes holding one unit each are not enough - one home must hold every unit of the rule" \
  "fx.b: role:test-developer is not given $FX_TD, rules.md" "$(rm_run "$d")"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-4: a pointer is a line that names the file"

d="$(rm_case pointer)"; rm_pointer "$d"
assert_eq "AC-4: an on-event rule in a pointer home, its trigger line in the always-loaded text naming the path, is silent" \
  "" "$(rm_run "$d")"

d="$(rm_case pointer-absent)"; rm_pointer "$d"; drop "$d/CLAUDE.md" 'Before you open a second worktree'
assert_eq "AC-4 control: the trigger line absent from the always-loaded text is one line" \
  "fx.b: no line in the always-loaded text points at $FX_SKILL" "$(rm_run "$d")"

d="$(rm_case pointer-other)"; rm_pointer "$d"
subst "$d/CLAUDE.md" "$FX_SKILL" '.claude/skills/other/SKILL.md'
subst "$d/$RM_MAP" "| $FX_TRIGGER" '| Before you open a second worktree, read .claude/skills/other/SKILL.md first.'
assert_eq "AC-4 control: the trigger line present but naming another path is the same line" \
  "fx.b: no line in the always-loaded text points at $FX_SKILL" "$(rm_run "$d")"

d="$(rm_case pointer-no-row)"; rm_pointer "$d"; drop "$d/$RM_MAP" 'pointer |'
assert_eq "C-6: a pointer home with no pointer row is the same line" \
  "fx.b: no line in the always-loaded text points at $FX_SKILL" "$(rm_run "$d")"

d="$(rm_case pointer-all)"; rm_pointer "$d"; subst "$d/$RM_MAP" 'on-event:second-worktree' 'all'
assert_eq "AC-4 control: a pointer home declared for a rule whose consumers include all is one line" \
  "fx.b: all is not given $FX_SKILL" "$(rm_run "$d")"

d="$(rm_case pointer-unclear)"; rm_pointer "$d"; subst "$d/$RM_MAP" 'on-event:second-worktree' 'on-event:second-worktree, unclear'
assert_eq "AC-4 control: a pointer home declared for a rule whose consumers include unclear is one line" \
  "fx.b: unclear is not given $FX_SKILL" "$(rm_run "$d")"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-5: the registry is closed and recorded twice"

assert_eq "AC-5: the real registry's rule rows equal RULE_ROWS, row for row" \
  "$RULE_ROWS" "$(rules_map_rows "$REPO_ROOT")"

# C-4, "the 28 rule rows of C-3 and nothing else". The rule-row count is in
# the actual value so that a registry that is missing or reads as nothing is
# "0 rule rows", not an empty list that equals an empty OTHER_ROWS.
assert_eq "AC-5 (C-4): the real registry is RULE_ROWS' rule rows and, besides them, exactly OTHER_ROWS (no changed or pointer row today): a changed row is an edit in two files" \
  "$(count_lines "$RULE_ROWS") rule rows; other rows: [$OTHER_ROWS]" \
  "$(count_lines "$(rules_map_rows "$REPO_ROOT")") rule rows; other rows: [$(rules_map_other_rows "$REPO_ROOT")]"

d="$WORK/rm-real-registry"; rm -rf "$d"; mkdir -p "$d/.claude/tests"
cp "$REPO_ROOT/$RM_MAP" "$d/$RM_MAP"
subst "$d/$RM_MAP" 'orchestrator:GATES, role:test-developer, role:lead-po' 'orchestrator:GATES, role:lead-po'
want="$(rm_swap 'cm.run.suites | orchestrator:GATES, role:test-developer, role:lead-po |' 'cm.run.suites | orchestrator:GATES, role:lead-po |' "$RULE_ROWS")"
assert_eq "AC-5 control: the expectation itself differs from RULE_ROWS" "differs" "$([ "$want" != "$RULE_ROWS" ] && printf differs)"
assert_eq "AC-5 control: the real registry with one rule's role: consumer deleted no longer equals RULE_ROWS - it differs in exactly that row" \
  "$want" "$(rules_map_rows "$d")"

d="$(rm_case unknown-consumer)"; subst "$d/$RM_MAP" 'role:test-developer' 'role:reviewer'
assert_eq "AC-5 control: an unknown consumer token is one line, and its rule is judged no further" \
  "fx.b: unknown consumer role:reviewer" "$(rm_run "$d")"

d="$(rm_case unknown-event)"; subst "$d/$RM_MAP" 'role:test-developer' 'on-event:Second_Tree'
assert_eq "C-5: an on-event name outside lower-case letters, digits and - is an unknown consumer" \
  "fx.b: unknown consumer on-event:Second_Tree" "$(rm_run "$d")"

d="$(rm_case unknown-home)"; subst "$d/$RM_MAP" '|rules.md' '|.claude/agents/reviewer.md'
assert_eq "AC-5 control: an unknown home token is one line, and its rule is judged no further" \
  "fx.b: unknown home .claude/agents/reviewer.md" "$(rm_run "$d")"

d="$(rm_case unknown-part)"; subst "$d/$RM_MAP" '|rules.md' '|procedure:LATER'
assert_eq "C-5: a procedure part outside the nine is an unknown home" \
  "fx.b: unknown home procedure:LATER" "$(rm_run "$d")"

d="$(rm_case no-row)"; subst "$d/$RM_CORPUS" 'fx.b/2' 'fx.c/1'
assert_eq "AC-5 control: a unit whose rule has no rule row is one line" \
  "fx.c/1: no rule row for fx.c" "$(rm_run "$d")"

d="$(rm_case no-unit)"; printf '%s\n' 'rule | fx.d | all | rules.md' >> "$d/$RM_MAP"
assert_eq "AC-5: a rule row no unit belongs to is one line" \
  "fx.d: no unit in the corpus" "$(rm_run "$d")"

d="$(rm_case rule-twice)"; printf '%s\n' 'rule | fx.a | all | CLAUDE.md' >> "$d/$RM_MAP"
assert_eq "AC-5: two rule rows for one rule are one line" \
  "fx.a: listed twice" "$(rm_run "$d")"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-6: it costs processes, not time, and few"

tf="$WORK/rm-real.trace"; rm_trace "$tf" "$REPO_ROOT" "$RULES_MAP_UNITS"
n_real="$(rm_total "$tf")"
assert_eq "AC-6: the real-tree trace reached the check's body (it read a home through rm_words)" \
  "yes" "$([ "$(spawn_traced_calls "$tf" rm_words)" -ge 1 ] && printf yes || printf no)"
assert_eq "AC-6: the check over the real tree starts at most 10 external processes" \
  "yes" "$([ "$n_real" -le 10 ] && printf yes || printf 'no: %s' "$n_real")"

d="$(rm_case trace-small)"; tf="$WORK/rm-small.trace"; rm_trace "$tf" "$d" 3
n_small="$(rm_total "$tf")"
assert_eq "AC-6: the count does not grow with the corpus: 0 over the 91-unit real tree, 0 over the three-unit fixture" \
  "0 0" "$n_real $n_small"

d="$(rm_case trace-one-part)"; rm_procedure "$d"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' 'rule | fx.b | orchestrator:GATES | procedure:GATES'
tf="$WORK/rm-one.trace"; rm_trace "$tf" "$d" 3
tally="$(spawn_tally "$tf")"
assert_eq "AC-6, C-5: a registry naming one procedure part costs one mkdir and one bash, 2 in all" \
  "mkdir 1, bash 1, total 2" \
  "mkdir $(spawn_count "$tally" mkdir), bash $(spawn_count "$tally" bash), total $(spawn_count "$tally" TOTAL)"

d="$(rm_case trace-nine-parts)"; rm_procedure "$d"
rm_map "$d" 'rule | fx.a | all | CLAUDE.md' \
  'rule | fx.b | reference | procedure:head, procedure:PLANNED, procedure:RED, procedure:GREEN, procedure:GATES, procedure:REVIEW, procedure:returns, procedure:rules, procedure:finish'
assert_eq "AC-6: a rule homed in all nine procedure parts is silent (reference is given a part under .claude/)" \
  "" "$(rm_run "$d")"
tf="$WORK/rm-nine.trace"; rm_trace "$tf" "$d" 3
assert_eq "AC-6, C-8: all nine parts cost the bound exactly, one mkdir and nine bash: 10" \
  "10" "$(rm_total "$tf")"

tf="$WORK/rm-grep.trace"
( PS4="$SPAWN_PS4"; set -x
  while IFS= read -r l; do grep -F -- "${l%%$'\t'*}" "$REPO_ROOT/$RM_CORPUS" > /dev/null; done < "$REPO_ROOT/$RM_CORPUS" ) 2> "$tf"
n_grep="$(spawn_count "$(spawn_tally "$tf")" grep)"
assert_eq "AC-6 control: the same counter over a loop running grep once per unit reports at least the unit count ($RULES_MAP_UNITS)" \
  "yes" "$([ "$n_grep" -ge "$RULES_MAP_UNITS" ] && printf yes || printf 'no: %s' "$n_grep")"

# ---------------------------------------------------------------------------
describe "HARNESS-153 AC-7: a consumer's own CLAUDE.md is not judged"

# C-6, "The reading": exactly two assertions see the real tree's whole verdict,
# and both execute on every reading. DV-1 (owner GATES) deletes one real
# paragraph of rules.md and expects exactly these two red.
assert_eq "AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as adopted (the files a refresh replaces, judged everywhere), prints nothing" \
  "" "$(rules_map_problems "$REPO_ROOT" adopted)"
left_pin "$(left_reading "$REPO_ROOT" "$LEFT_SINCE_CLAUDE_MD")" \
  "AC-2, AC-3, AC-4, AC-7: rules_map_problems over the real tree, read as the template (CLAUDE.md included), prints nothing" \
  "" "$(rules_map_problems "$REPO_ROOT" template)"

d="$(rm_case bootstrapped)"; drop "$d/CLAUDE.md" 'one cycle'
printf 'BOOTSTRAPPED=yes\n' > "$d/.claude/harness/project.conf"
assert_eq "AC-7 control: on a bootstrapped tree (left_reading's word) a unit missing from CLAUDE.md is not judged" \
  "" "$(rm_run "$d" "$(left_reading "$d" "$LEFT_SINCE_CLAUDE_MD")")"
drop "$d/$RULES" 'Gamma'
assert_eq "AC-7 control: the same bootstrapped tree with a unit deleted from rules.md prints that unit's line" \
  "fx.b/2: not in rules.md" "$(rm_run "$d" "$(left_reading "$d" "$LEFT_SINCE_CLAUDE_MD")")"

d="$(rm_case adopted)"; rm -f "$d/CLAUDE.md"
assert_eq "AC-7: on an adopted tree (no BOOTSTRAPPED, no $LEFT_SINCE_CLAUDE_MD story file) CLAUDE.md is not read, even when it is absent" \
  "" "$(rm_run "$d" "$(left_reading "$d" "$LEFT_SINCE_CLAUDE_MD")")"

d="$(rm_case bootstrapped-pointer)"; rm_pointer "$d"; drop "$d/CLAUDE.md" 'Before you open a second worktree'
assert_eq "AC-7, C-6: on a bootstrapped reading CLAUDE.md is taken to hold every trigger line" \
  "" "$(rm_run "$d" bootstrapped)"
subst "$d/$RM_MAP" "| $FX_TRIGGER" '| Before you open a second worktree, read .claude/skills/other/SKILL.md first.'
assert_eq "AC-7, AC-4: a trigger line that names another path is still reported on a bootstrapped reading" \
  "fx.b: no line in the always-loaded text points at $FX_SKILL" "$(rm_run "$d" bootstrapped)"

summary "rules-trim"
