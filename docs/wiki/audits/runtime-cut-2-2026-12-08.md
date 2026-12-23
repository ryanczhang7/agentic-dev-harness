# Runtime and CI-cost cut, round 2, 2026-12-08

## Scope

This round covers the whole development loop as it ran after the first round's
cuts, at main `4986995` (release 165). It covers the harness and every
repository that consumes it:

- **GitHub Actions spend and wall time** in all of the user's repositories,
  from 2026-10-25 to 2026-12-08. Pirate-king had 6 runs and figure-ledger had
  none, so both are out of scope.
- **The harness scripts and self-test**, and each consumer's gate composition.
- **The story cycle as it ran.** Session transcripts and subagent transcripts
  of the five projects, attest records, and stories that went RED to REVIEW.
  - **B window:** 2026-11-12 to 11-25, 94 stories.
  - **A window:** since 2026-12-04, 38 stories. 13 of them ran on a release
    that carries every first-round cut ("A-new").
- **Per-call overhead.** The hooks, the always-loaded context, and the
  payload each dispatched agent receives.

The first round is `runtime-cut-2026-11-25.md`, delivered as HARNESS-124 to
137. This round asks two things: whether those cuts delivered, and where a
further cut of at least 10% in wall time and Actions spend can come from.
The rule is unchanged: same verdict, less work. No test, gate, check,
security property or phase-lock verdict may be weakened.

Four `opus` analyses measured the four slices (resolved `claude-opus-5-5`).
`fable` was at its usage limit, so the user chose to run them on `opus`. The
orchestrator then re-checked the claims that the decisions depend on. They
are listed at the end of Evidence.

## Decided

Proposed. Nothing here is settled until the user approves it. Each item lands
as its own story, tests first, with the measured saving as an acceptance
criterion. Items 1 to 3 are consumer `project.conf` and workflow changes and
land in that project. The ids refer to the Evidence section.

**Approved:** item 6, by the user on 2026-12-09 (HARNESS-149); item 7, by the
user on 2026-12-09 (HARNESS-150); item 10, its second sentence only (drop
TodoWrite and Glob from the developer agents), by the user on 2026-12-09
(HARNESS-151); item 10, its first sentence for `CLAUDE.md` only, by the user on
2026-12-10 (HARNESS-154: three paragraphs move; the four `unclear` ones stay,
and the shortfall against the item's figure is accepted and recorded when
HARNESS-154 to 156 close); item 10, its first sentence for `rules.md`, by the user on
2026-12-16 (HARNESS-155: five rules move, among them `ru.models` and `ru.classify`;
`ru.history` and the two `unclear` rules stay; HARNESS-154's ceilings on
`test-developer.md`, `lead-po.md` and the procedure's `rules` part are raised).
The other items are still proposed.

**Consumer gates and CI, one line each**
1. **Declare `repeated-by | unit | coverage` in all four consumers**
   (PG-1, CI2-1, CI2-5, CI2-7). HARNESS-137 built the mechanism, but no
   consumer declared the line, so none of its saving has reached anyone.
   In manga-translator CI, the `unit` job also becomes `needs: coverage` and
   runs only when coverage fails, with a weekly `gates.sh --separately`.
2. **Fantasy-world-builder: cache the Playwright browser on Windows**
   (CI2-3). The first round proposed this (CI-4) and it never landed.
3. **Fantasy-world-builder: split `integration` into a render job and an e2e
   job** (CI2-4). This trades about 3% more spend for 27% off PR wall.

**Story procedure (harness)**
4. **GREEN closes on one full run, with nothing in front of it on the same
   tree** (CY2-3, PG-5). Today GREEN still runs `--fast` and the test command
   on that tree first, because `feature-developer.md:85` still offers
   `--fast`. The full run contains both.
5. **One RED return and one re-review per diff-review round** (CY2-5). When a
   report carries both RED and GATES findings, the GATES fixes go into the
   same GREEN dispatch. One gate run and one review then cover all of them.
6. **Harness stories: run the suites whose floor changed before `--changed`**
   (CY2-6). 11 of 19 failed harness self-tests failed only on a floor.
7. **Fix the procedure injection** (CX-4). The desktop client never
   substitutes `$1` in `advance-story.md`'s `!` line, so every invocation
   costs an extra main-session call to run `procedure.sh` by hand. Use the
   placeholder the client does substitute, and verify it in both the CLI and
   the desktop client.

**Harness CI and the machine-wide queue**
8. **Run the harness's `--changed` self-test as a required `windows-latest`
   CI job** (ST2-1). The repo is public, so the job costs nothing, and the
   local run becomes optional. The local run takes 15 to 190 minutes, and
   consumer runs have queued about 700 minutes behind it since 11-15.
9. **Run-queue suite: halve its fixed sleeps and poll, then split it**
   (ST2-2). It is the floor of the four-at-a-time CI schedule.
   *2026-12-23: the split was not built (HARNESS-158, stopped): at four slots the
   total of all suites binds, not this one. CI now runs five at a time instead:
   `selftest-five-at-a-time-trial.md` (HARNESS-173).*

**Context and tokens**
10. **Move about 44% of `CLAUDE.md` plus `rules.md` to where each rule is
    used** (CX-1). That is 16.8 KB of 38 KB, re-sent on every call of every
    agent. Also drop TodoWrite and Glob from the developer agents' tool
    lists, since no agent has ever called them (CX-5).
11. **The Stop hook says rather than blocks while the orchestrator waits on
    its own background dispatch in GREEN** (CY2-2, HK2-6). There were 97
    blocks since 11-30, each forcing an extra turn of about 212k tokens.
    Whether each block was owed is not established, so the story starts by
    classifying them.

**Needs the user's decision**
12. **CY-1 again, now the largest single lever** (CY2-1). `plan.sh` still
    sends every in-flight story, and every story with a deferred
    verification, to `/advance-story`. Since 12-04 there were 120
    `/advance-story` invocations against 5 `/complete-story`. The proposed
    change:
    - `plan.sh` recommends `/complete-story` for in-flight stories as well;
    - "carries a Deferred verification" stops being a reason to stop;
    - `complete-story` accepts a story that is mid-cycle.

    Its stop conditions stay: a red gate, a RED or AMEND route, an
    adjudication, a BLOCKED gate. The estimated saving is 20-30 min per
    story, which alone clears the 10% target.
13. **Manga-translator coverage as two disjoint instrumented shards** (PG-2).
    It is the only same-verdict cut that moves that project's 35-minute
    critical path. It depends on `tests/ui` passing without `tests/core`
    having run first, which has never been tried. The first step is to try
    it.
14. **Proven-tree tolerates a base that moved only under `docs/`** (CI2-2).
    This is same-verdict only if no fantasy-world-builder gate reads
    `docs/`, which is unchecked.
    **Declined at planning (2026-12-08).** The precondition is false:
    - `src/core/camera/detail-bands.test.ts:104` reads `docs/wiki/architecture.md`;
    - `src/core/export/svg-style.test.ts:84` reads `docs/wiki/design/map-palette.md`;
    - `format` and `lint` run `biome` over the whole tree.

    `covers` lines declare the source a gate exercises, not the files it reads,
    and fantasy-world-builder has none.
15. **A fresh session per story** (CY2-8). This is a habit rather than a
    harness change, worth an estimated 10-12% of tokens. One clean_calendar
    session carried 60 stories. The harness can only suggest it, for example
    in `plan.sh after`.

**Defects found on the way, not speed-ups**
- **Hooks failed silently in one worktree for four days (HK2-5).** In
  `D:\trump-crime-family-TCF-022`, every hook call exited 127 from 12-01 to
  12-04. That is about 1,800 calls with the phase lock and the gate reminder
  not running. Re-checked: session `81111dbb` logs 585 `"exitCode":127` hook
  results. The same hook runs and exits 0 in that tree today. The cause is
  not known. This needs its own story: find the cause, and make `doctor.sh`,
  or a heartbeat the guard writes, notice a hook that cannot start.
- **A timed-out guard lets the call run (HK2-4).** All 15 sampled timeouts
  went through. Timeouts still happen on calls that spawn no process, so
  they come from host load. Guard timeouts fell from 5.5 to 2.0 per story,
  but every one is a write the lock did not judge.
- **Actions spending-limit block.** Every private-repo job from 11-25 to
  11-30 was refused with "recent account payments have failed or your
  spending limit needs to be increased" (FWB job 141548050101, 28 failed
  runs). Jobs have started normally since 12-01.
- **HARNESS-135 did not show in two consumer stories.** TCF-056 and
  WORLD-125, on release 161, still dispatched agents only to run gates. One
  suspect is that a session running across a refresh keeps the old agent
  definitions; this is unverified.

## Evidence

The numbers are measured unless marked [e]. Local timings come from a shared,
loaded host. Process counts are deterministic.

### Did the first round deliver?

| Cut | Delivered? | Measured |
|---|---|---|
| 125 four suites at a time | yes | harness CI self-test median 360 s to 140 s; PR wall 5.2 to 2.7 min |
| 126 `--ci` skip | yes | skipped on 33/46 FWB and 30/33 TCF PR runs; the full runs left are mostly story PRs that edit `project.conf` |
| 127 proven-tree | yes | FWB: 13 of 17 push runs skipped since 12-02; MT's first one skipped (47990301768) |
| cancel-in-progress | barely | fired twice (47003177178, 45673114269) |
| CI-4 Playwright cache | **never landed** | FWB browser install still 204-227 s on Windows |
| 128/129 phase guard | yes | 0 processes on 58.6% of Bash calls; denied redirect 27 to 12; hook time per story ~5.3 to ~2.2 min [e] |
| 130 check-boundaries | yes | CI suite 77 s to 47 s; 147 processes and 10 s on a story branch |
| 131 selection | partly | `selftest` suite selected on 3/12 narrow PRs (was 18/19); but PRs selecting every suite rose from 4/23 to 9/23 (`_lib.sh`, `selftest.sh`, `hooks/lib.sh`, `paths.conf`) |
| 132 run-queue polling | locally | still 94 s on CI: fixed sleeps and a 1 s poll |
| 133 tool lists | yes | lead-po first turn 66.7k to 36.2k tokens wherever refreshed |
| 134 GREEN record reused | half | GATES reuses it; GREEN still runs `--fast` and the test command before it (CAL 3/3 and 6/6 trees, TCF 2/2) |
| 135 orchestrator runs gates | harness yes, consumers not yet | none in HARNESS-138 to 146; TCF-056 and WORLD-125 still dispatched |
| 136 one phase's procedure | size yes, mechanism no | injected text 42 KB to 12-21 KB; `$1` never substituted (CX-4) |
| 137 `repeated-by` | **zero adoption** | no consumer `project.conf` declares the line (re-checked) |

**Per story, median (cycle slice).**

| Measure | B | A-old | A-new |
|---|---|---|---|
| Wall, PLANNED commit to REVIEW (min) | 321 | 245 | 121 |
| User wait in that window (min) | 138 | 76 | 15 |
| Go-aheads (mean) | 4.0 | 3.3 | 3.3 |
| Dispatches / gate-only dispatches | 5 / 1 | 4 / 1 | 3 / 0 |
| Input tokens, main + subagents (M) | 12.2 + 6.8 | 10.5 + 6.5 | 11.6 + 5.7 |

Wall time roughly halved, mostly through shorter waits. Tokens per story did
not fall. The main session is still 55-60% of input tokens, at about 212-222k
per call.

**Actions, weighted minutes per merge** (Windows 2x; no macOS runners).

| Repo | Before | After | PR wall, mean |
|---|---|---|---|
| fantasy-world-builder (private) | 242 | 181 (push 108 to 40) | 33.9 to 41.9 min: its own gates grew |
| trump-crime-family (private) | 12.5 | 11.3 | 7.5 to 7.3 min |
| harness (public) | 8.2 | 8.2 | 5.2 to 2.7 min |
| clean_calendar / manga-translator (public) | cuts arrived 12-07 | under a day of data | 13.3 / 42.9 min before |

FWB is 95% of private spend. Per merge is the fair unit, because merges after
12-01 ran at about four times the earlier rate.

### Findings behind the proposals

**PG-1 / CI2-1 / CI2-5 / CI2-7, `repeated-by`.** All four consumers qualify
under HARNESS-137's checks: same directory, `coverage` is the `unit` command
plus arguments, and both share the same evidence and floor. The FWB `gates`
job spends 477 s of Windows time per run on `unit` next to `coverage`.

| Repo | Local full run [e] | CI [e] |
|---|---|---|
| manga-translator | −1,035 of ~2,900 s (36%) | −1,670-1,966 s of runner time per run (~35%) |
| clean_calendar | −31% | −13-17% wall |
| trump-crime-family | −13% | −21% wall and spend (with CI2-6, ~−19% spend) |
| fantasy-world-builder | −13% | −11.0% of spend (~720 weighted min/30 d) |

What is given up was already accepted in HARNESS-137: a test that passes
only under instrumentation goes unseen on a green run. `--separately` and
`--gate unit` keep it reachable. No such case is recorded in the four
projects.

**CI2-3 / CI2-4, FWB `integration`.** 117 Playwright tests run on one worker
for 29.6 min, plus 204-227 s of browser install. That job is the critical
path: the job takes 43 min against 27.8 for `gates`.
- The cache saves 4.1% of spend and 6% of wall.
- Splitting render from e2e saves 27% of wall and costs 2.8% more spend.

**CY2-3 / PG-5, GREEN's closing tree.** After the refresh, every closing tree
in clean_calendar (3 of 3, CAL-125 and CAL-121) saw one or two test-command
runs and one or two `--fast` runs before the full run, 3-7 min each. In the A
window, CAL has 18 trees with a passing `--fast` followed by a full run (38
min of `--fast`) and TCF has 6 (11 min). MT's `--fast` took 22-48 min in B.
The estimated saving is 4-7 min per story, 3-5% [e], and more on MT.

**CY2-5, review rounds.** 12 of 38 A stories (32%) had a return to RED or a
second review round. CAL-125's three rounds and two RED returns took 137 of
its 301 min, because the GATES fix and the RED fix each went round
separately. The estimated saving is 10-15 min per story on average, 6-9% [e].

**CY2-6 / ST2-1, harness self-test.**
- Local `--changed` runs since 11-15 took 249 s to 11,601 s.
- On 12-05, two runs selected all 38 suites because `_lib.sh` changed. They
  took 192 and 193 min. The first failed only on `attest did 224 … floor of
  226` (`attest-logs/20261205T003049Z.1846.log`).
- Consumer runs queued about 700 min behind harness `--changed` runs since
  11-15, out of 949 min of total queue wait.
- The same selection runs in full on Ubuntu CI in about 140 s.
- The local run exists only as the pre-PR Windows/Git Bash check, and
  Windows-only failures are real (HARNESS-038).

**ST2-2, run-queue suite.** 94 s on CI, bound by its fixed sleeps. It is the
floor of the four-way schedule, which runs about 37% above the simulated
98-102 s optimum. Harness PR CI would fall 18-25% [e]. Wall time only: the
repo is public.

**CX-1 / CX-4 / CX-5, context.**
- The corpus is 59 stories since 11-30: 2,626 M input tokens, about 44.5 M
  per story.
- `CLAUDE.md` plus `rules.md` is about 9.5k tokens (bytes/4) on every call of
  every agent. About 44% of it serves one phase or one role.
- Re-checked CX-4: this session's own `/advance-story` invocation shows
  `procedure.sh $1` unsubstituted, followed by `ARGUMENTS: HARNESS-139`.
- Together these are about 7-8% of tokens [e] and about 2% of wall.

**CY2-1, go-aheads.** A stories had 3.3 go-aheads each, at a median wait of
8.5 min; waits under an hour sum to 35 min per story. TCF-056 needed three
`/advance-story` messages within ten minutes, each one only restarting the
orchestrator. HARNESS-142 to 146 ran without per-phase go-aheads and took 45
to 142 min, with 0-15 min of waits.

### Estimated totals

Each is the sum of the finding estimates, not yet a measurement.

| Measure | Now | Cut [e] |
|---|---|---|
| Local wall per story, all projects | A median ~168 min | ~20-30% with 4, 5 and 12; ~8-12% without 12 |
| Local wall per manga-translator story | | a further ~6-9% from 1; ~37% off each full run with 13 |
| Local wall per harness story | | 10-15% from 6; 15-60% from 8 |
| Private Actions spend, weighted | FWB ~6,500 min/30 d | ~18% (1: 11.0%, 2: 4.1%, 14: 4.3%) |
| FWB PR CI wall | 41.9 min | ~30% (2 and 3) |
| TCF PR CI wall and spend | 7.3 min | ~21% wall, ~19% spend |
| clean_calendar PR CI wall | ~13 min | ~17% |
| Harness PR CI wall | 2.7 min | 18-25% (9) |
| Tokens per story | ~44.5 M | ~10% from 5, 7, 10 and 11, plus 10-12% from 15 |

### Re-checked by the orchestrator

- No consumer declares `repeated-by`. In all four, the line appears only in
  the explanatory comment (`git show origin/main:.claude/harness/project.conf`).
- `plan.sh:279-296` still answers `advance-story` for any story past PLANNED,
  and for any story with deferred verifications.
- `feature-developer.md:85-86` still offers `--fast` as "a quick look along
  the way".
- FWB's `gates.yml` on main has no Playwright browser cache.
- The spending-limit annotation on FWB job 141548050101; 28 FWB runs failed
  from 11-25 to 11-30.
- 585 hook results with exit code 127 in session `81111dbb` of the TCF-022
  worktree.
- `$1` unsubstituted in this session's own `/advance-story` invocation.

## What would have to be true

- **1.** HARNESS-137's equivalence check (`gates.sh --audit`) accepts each
  consumer's line, and a red `coverage` still runs `unit`.
- **4.** A passing full `gates.sh` on a tree contains every verdict `--fast`
  and the test command would give on it. HARNESS-134 already relies on
  this.
- **5.** A GATES fix cannot change what a pending RED test asserts. If it
  can, the RED return re-opens GREEN as it does today.
- **8.** The Windows runner's Git Bash behaves like the user's. The story
  pins the version, or records both in `doctor.sh`.
- **12.** No check depends on stopping between phases. The first round found
  none, and HARNESS-142 to 146 ran that way.
- **13.** `tests/ui` passes in a process where `tests/core` has not run.
- **14.** No FWB gate reads `docs/`.

## What was not checked

- **FWB and MT local attest records after 11-25.** Those projects' recent
  local runs could not be read, so their local-run claims rest on gate logs
  and story records.
- **Consumer after-numbers.** They rest on four stories, because the cuts
  reached consumers only on 12-07.
- **The `$ARGUMENTS` hand-off in the CLI.** It is unchecked there; the
  desktop client is confirmed.
- **Old agent definitions after a refresh.** Whether a running session keeps
  them is unverified. It is the suspect for HARNESS-135 not showing in
  consumers.
- **The causes of the TCF-022 exit-127 run and of guard timeouts on
  zero-process calls.**
- **gates.sh's own overhead outside the gate commands.** It comes from CI
  logs only (3-4 s), because a local measurement was declined.
