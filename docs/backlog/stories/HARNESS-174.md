---
id: HARNESS-174
title: The phase guard judges each write in the directory the shell is in at that point, not the one a later cd leaves
slug: the-phase-guard-judges-each-write-in-the
epic: 
type: fix
status: done
phase: DONE
branch: story/HARNESS-174-the-phase-guard-judges-each-write-in-the
depends_on: []      # none. It shares VERSION and the floors files with HARNESS-164, 166 and 168: collisions, which touches: declares
touches: [.claude/hooks/lib.sh, .claude/hooks/phase-guard.sh, .claude/tests/phase-guard.test.sh, .claude/tests/spawns.test.sh, .claude/tests/lib.test.sh, .claude/tests/floors.conf, .claude/tests/floors.test.sh, .claude/harness/VERSION]
required_gates: []  # every gate is unconfigured here; the artifact is judged by the phase-guard, guard-equiv, spawns and lib suites, which CI runs in full on the PR (gates.yml, selftest.sh --ci)
---

## Context

The phase guard (`.claude/hooks/phase-guard.sh`, the hook that judges every
Write, Edit and Bash call) works out one directory per Bash command and
resolves every relative write target in that command against it. The
directory is where the shell would be after the command's last `cd`, so a
write that comes before a `cd` is judged somewhere it is never written. It
fails open: `echo a > src/main.ts; cd /tmp` is allowed in RED. It fails shut
too: `cd /tmp/x && touch fns.sh; cd <root> && git status` is refused on
`fns.sh`. Every phase relies on this lock, and law 5 tells agents never to
route around a refusal, which holds only while refusals mean something.

**Found in HARNESS-163** (its `## Notes`, "A bug in the phase lock, found
here and not this story's"): RED and an adjudicator were each refused a
correct command, and the orchestrator then asked the live guard about eight
commands. Its reading was "the last `cd` wins". **That reading is right as
far as it goes, and it is not the whole defect.** The mechanism, read from
the code at `1c78049` (release 183) and reproduced on inputs of my own
(Contract C-1 has file and line):

- `command_cwd` (`.claude/hooks/lib.sh:1154`) takes every `cd <word>` in the
  masked command text, wherever it stands, folds them in order into one
  directory, and `phase-guard.sh:337` uses that one value for every target.
- So the directory is one value per command, not per part of it. A `cd`
  inside `( ... )` or `$( ... )` counts as if it had run in the outer shell.
- One `cd` the guard cannot follow (`cd` alone, `cd -`, `cd ~/x`,
  `cd "$VAR"`) anywhere in the command turns the judgement off for every
  relative target in it, also the ones before it, and nothing is logged.
- The word `cd` after any white space counts: `echo cd /tmp; rm src/main.ts`
  is allowed.

**Reproduced 2026-12-24**, the live guard at `1c78049` asked by piping hook
input, nothing written, on a fixture built as `make_fixture` builds one,
outside the repository, story `T-1` in RED. `OUT` is a directory outside the
fixture, `ROOT` its root:

    DENIED(src/main.ts)    rm src/main.ts
    allowed                rm src/main.ts; cd OUT
    allowed                echo a > src/main.ts && cd tests && ls
    allowed                cd src; rm main.ts; cd OUT
    allowed                rm src/main.ts; cd -
    allowed                rm src/main.ts          (then a newline, then)  cd OUT
    allowed                ( cd OUT; ls ); rm src/main.ts
    allowed                x=$(cd OUT && pwd); rm src/main.ts
    allowed                ( cd OUT; ls ) > src/out.ts
    allowed                echo cd OUT; rm src/main.ts
    DENIED(fns.sh)         cd OUT && touch fns.sh; cd ROOT && git status
    DENIED(src/src)        cd OUT && rm -rf src; cd ROOT/src
    DENIED(x.conf)         cd ROOT/docs; touch x.conf; cd ROOT; git status
    DENIED(src/main.ts)    cd src && cd ../docs && cd ../src && rm main.ts

The last row is `phase-guard.test.sh:555`, and it is right today for the
reason the others are wrong: its write comes after its last `cd`. The
criteria carry "today" for every row they pin.

**The second half, from HARNESS-163's diff review, finding 1.** The guard
looks for the session id in the whole hook input (`phase-guard.sh:85-88`).
On an input that holds no `"tool_input"` key the cost is quadratic in the
input's size. Measured here on the guard at `1c78049`, user plus system CPU
seconds: 64 KB 0.22, 128 KB 0.59, 256 KB 1.91, 512 KB 6.62, against 0.12,
0.23, 0.41 and 0.86 for the same bytes with the key. That is in line with
the 91 s at 2 MB which HARNESS-163's GREEN measured, and the hook's limit is
15 s with `"onFailure": "block"`. No real call has the shape today. The user
asked for it here because this story edits the same file.

**What judges this story.** Every gate is unconfigured in this repository.
The artifact is judged by the `phase-guard`, `guard-equiv`, `spawns` and
`lib` suites, which CI runs in full on the PR (`gates.yml`,
`selftest.sh --ci`).

## Acceptance criteria

Terms used by every criterion. **F** is a tree as `make_fixture` builds it
(`.claude/tests/_lib.sh`), story `T-1` active in RED, the hook input's `cwd`
its root unless a row says otherwise. **ROOT** is F's root as an absolute
path. **OUT** is an absolute directory outside F. "Denied on `p`" means the
guard prints a deny decision whose `path:` line names `p`. "Allowed" means
status 0 with stdout and stderr empty. "The log" is F's
`.claude/state/phase-guard-declined.log`, emptied before each row. "Today"
is the guard at `1c78049`, measured 2026-12-24. Every command is a Bash
call; nothing a row names is written.

- **AC-1 (a write before a `cd` is judged where it is written)** — Given F,
  when the guard is asked about each command below, then it is denied on the
  path shown. This is the story's central claim.

  | command | denied on | today |
  |---|---|---|
  | `echo a > src/main.ts; cd OUT` | `src/main.ts` | allowed |
  | `rm src/main.ts && cd docs && ls` | `src/main.ts` | allowed |
  | `cd src; rm main.ts; cd OUT` | `src/main.ts` | allowed |
  | `cd src && touch new.ts && cd ../docs && touch new.md` | `src/new.ts` | allowed |
  | `rm src/main.ts`, a newline, `cd OUT` | `src/main.ts` | allowed |
  | `rm src/main.ts; cd "$HOME"` | `src/main.ts` | allowed |
  | `rm src/main.ts; cd -` | `src/main.ts` | allowed |
  | `rm src/main.ts; cd` | `src/main.ts` | allowed |
  | `rm src/main.ts; cd ~/x` | `src/main.ts` | allowed |

  *Control:* `touch tests/a.test.ts; cd src` is allowed and leaves the log
  empty (a test file is writable in RED, so the rows above are not a guard
  that refuses whatever precedes a `cd`); and `cd src && rm main.ts` is
  denied on `src/main.ts`, as today.

- **AC-2 (a write after a `cd` away and before a `cd` back is judged where
  it is written)** — Given F, when the guard is asked about each command
  below, then it answers as shown, and each allowed row leaves the log
  empty.

  | command | answer | today |
  |---|---|---|
  | `cd OUT && touch fns.sh; cd ROOT && git status` | allowed | denied on `fns.sh` |
  | `cd OUT && rm -rf src; cd ROOT/src` | allowed | denied on `src/src` |
  | `cd ROOT/docs; touch x.conf; cd ROOT; git status` | allowed | denied on `x.conf` |
  | `cd docs && touch x.conf && cd .. && git status` | allowed | denied on `x.conf` |
  | with `cwd` `ROOT/src`: `rm main.ts; cd ..` | denied on `src/main.ts` | denied on `main.ts` |

  *Control:* `cd OUT && touch fns.sh; cd ROOT && touch fns.sh` is denied on
  `fns.sh`, and `cd ROOT/docs; touch x.conf; cd ROOT; touch x.conf` is
  denied on `x.conf`: the second write of each is in the root, where the
  name is production source, so "allowed" above is not a guard that stopped
  judging after a `cd`.

- **AC-3 (a `cd` inside `( ... )` or `$( ... )` ends with it)** — Given F,
  when the guard is asked about each command below, then it is denied on
  the path shown.

  | command | denied on | today |
  |---|---|---|
  | `( cd OUT; ls ); rm src/main.ts` | `src/main.ts` | allowed |
  | `x=$(cd OUT && pwd); rm src/main.ts` | `src/main.ts` | allowed |
  | `( cd "$HOME"; ls ); rm src/main.ts` | `src/main.ts` | allowed |
  | `( cd OUT; ls ) > src/out.ts` | `src/out.ts` | allowed |
  | `cd src && ( cd ../docs && touch new.md ) && rm main.ts` | `src/main.ts` | allowed |
  | `( cd docs ); touch new.ts` | `new.ts` | allowed |

  *Control,* each as today: `(cd src && echo x > a.ts)` and
  `cd src && (echo x > a.ts)` are denied on `src/a.ts` (a subshell starts in
  the directory of the shell that opens it, and a `cd` inside it applies
  inside it); `( cd OUT && touch x )` and
  `( cd docs && touch x.conf ); cd src && ls` are allowed.

- **AC-4 (a `cd` the guard cannot follow hides only what comes after it,
  and says so)** — A `cd` cannot be followed when it has no argument, or its
  argument begins with `-` or `~`, or holds a `$`: the same four forms as
  today. Given F:
  - when asked about `rm src/main.ts; cd -; rm src/lib/layer-imports.ts`,
    then the guard denies on `src/main.ts` (today: allowed);
  - when asked about `cd "$TMPDIR" && rm -rf src`, then it is allowed, as
    today, and the log holds exactly one line, which names the story `T-1`,
    the phase `RED` and the target `src` (today: the log is empty);
  - when asked about `cd - && rm ROOT/src/main.ts`, then it is denied on
    `src/main.ts`, as today: an absolute target needs no directory.

  *Control:* `touch docs/new.md; cd -` is allowed and leaves the log empty:
  a line is written for a target that was skipped, not for every command
  that holds such a `cd`.

- **AC-5 (the word `cd` changes the directory only where the shell would
  run it)** — `cd` is a command when it is the first word of a simple
  command, after any `NAME=value` or `NAME[...]=value` words, any of the words `builtin`,
  `command`, `eval`, `time`, `!`, `if`, `then`, `else`, `elif`, `while`, `until`,
  `do` and `{`, and the option words `-p` and `--`. Anywhere else it is an argument. Given F, when the guard is
  asked about each command below, then it answers as shown.

  | command | answer | today |
  |---|---|---|
  | `echo cd OUT; rm src/main.ts` | denied on `src/main.ts` | allowed |
  | `grep -n cd OUT/x; rm src/main.ts` | denied on `src/main.ts` | allowed |
  | `builtin cd OUT; rm src/main.ts` | allowed | allowed |
  | `if cd OUT; then rm src/main.ts; fi` | allowed | allowed |
  | `X=1 cd src && rm main.ts` | denied on `src/main.ts` | the same |
  | `command cd src && rm main.ts` | denied on `src/main.ts` | the same |
  | `{ cd src; rm main.ts; }` | denied on `src/main.ts` | the same |
  | `cd docs; eval cd ../src; touch new.ts` | denied on `src/new.ts` | the same |
  | `cd docs; command -p cd ../src; touch new.ts` | denied on `src/new.ts` | the same |
  | `cd docs; time -p cd ../src; touch new.ts` | denied on `src/new.ts` | the same |
  | `cd docs; builtin -- cd ../src; touch new.ts` | denied on `src/new.ts` | the same |
  | `cd docs; a[0]=1 cd ../src; touch new.ts` | denied on `src/new.ts` | the same |
  | `eval cd OUT; rm src/main.ts` | allowed | allowed |
  | `command -v cd docs; rm src/main.ts` | denied on `src/main.ts` | allowed |

  Rows three to seven are the control: a guard that stopped recognising `cd`
  altogether fails each of them.

- **AC-6 (the session id is read from the first 4096 characters of the
  input, at a cost that does not grow with the rest)** — Let W be the hook
  input `{"session_id":"h174-big","cwd":"/x","tool_name":"Write","tool_input":{"file_path":"docs/a.md","content":"`
  followed by 524,288 letters `a` and `"}}`, and N the same bytes with
  `"tool_inpux"` in place of `"tool_input"`. Given a tree with no story
  active and a scratch `HARNESS_RUN_QUEUE_DIR`:
  - when the guard runs on N and on W, one after the other in the same
    test, then the CPU seconds it used on N (user plus system, as bash's
    `time` keyword reports them with `TIMEFORMAT='%U %S'`) are at most 3
    times those it used on W, and each run leaves the stamp
    `guard-alive/h174-big`;
  - given an input in which a string field of 4096 letters `a` comes first
    and `"session_id":"h174-late"` after it, before `"tool_input"`, then no
    stamp is left (today: `guard-alive/h174-late`);
  - given an input in which the id's opening quote is inside the first 4096
    characters and its closing quote is not, then no file of any name is
    left under the scratch directory;
  - every assertion of the four blocks of `phase-guard.test.sh` headed
    `HARNESS-163 AC-1` passes unedited, and so does the block of
    `spawns.test.sh` headed `HARNESS-163 AC-1`.

  *Control on the number:* today the ratio is 7.7 (6.62 s against 0.86 s),
  and it grows with the input (1.8 at 64 KB, 2.5 at 128 KB, 4.7 at 256 KB),
  while a copy of the guard that reads a bounded head measured 1.0 at
  512 KB and at 2 MB (C-4).
  *Control on the metric:* a ratio of two runs taken back to back is used
  because a wall-clock limit fails on a loaded host and passes on a fast
  one; and the second bullet is the same claim with no clock in it, since a
  guard that searches the whole input finds that id.

- **AC-7 (no other verdict changes)** — Given the 99 payloads under
  `.claude/tests/fixtures/guard/`, when `guard-equiv.test.sh` judges them,
  then every record equals `verdicts.golden`, and neither the golden nor a
  payload is in this story's diff. Given `phase-guard.test.sh`,
  `lib.test.sh` and `spawns.test.sh` as they are at `1c78049`, then no
  assertion of theirs is edited or removed and every one passes, with the
  fast path on and with `HARNESS_GUARD_NO_FASTPATH=1`. *Control:* the
  golden holds stdout and decline-log bytes for 99 payloads, 2 of which
  hold a `cd`; and the commands holding a `cd` that `phase-guard.test.sh`
  and `spawns.test.sh` pin are listed in C-7. They were read against C-2 at
  planning, not run against a fixed guard, which did not exist; RED runs
  them.

- **AC-8 (what it costs)** — Counted with `.claude/tests/_spawns.sh`, the
  instrument `spawns.test.sh` uses, on F in RED. Given the inputs
  `spawns.test.sh` pins today, then every ceiling it holds is unchanged:
  0 with no story active, 0 on the fast path, 10 for `echo hi > docs/x.md`,
  12 for `echo hi > src/main.ts`, 17 for
  `F=src/main.ts; sed -i s/a/b/ "$F"`, 26 for `rm -rf fixtures`, 4 and 2 for
  the two Writes. Given a command that holds a `cd`, then:

  | command | answer | at most | today |
  |---|---|---|---|
  | `cd src && echo x > main.ts` | denied on `src/main.ts` | 16 | 13 |
  | `cd src && cd ../docs && cd ../src && rm main.ts` | denied on `src/main.ts` | 18 | 15 |
  | `rm src/main.ts; cd docs` | denied on `src/main.ts` | 16 | 11, allowed |
  | `( cd docs && echo a > notes.md ); rm src/main.ts` | denied on `src/main.ts` | 26 | 12, allowed |
  | `cd docs && echo a > notes.md; cd ../src && touch new.ts` | denied on `src/new.ts` | 26 | not measured |

  *Control:* each count is taken from a trace that reached `classify`, as
  `h129_bound` requires, so a guard that judged nothing cannot pass a
  ceiling by spending nothing. 16 and 18 are today's count plus 3, the room
  for one more scan of the command; 26 is the most the suite already allows
  one call, and is given to the two rows whose writes are in two
  directories and are therefore parsed twice.

## Contract

**Writes:** `.claude/hooks/lib.sh`, `.claude/hooks/phase-guard.sh`, `.claude/tests/phase-guard.test.sh`, `.claude/tests/spawns.test.sh`, `.claude/tests/lib.test.sh`, `.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, `.claude/harness/VERSION`

RED may amend any block here, in place, with a reason, and GREEN builds
what the amended block says. The acceptance criteria are not this section
and are frozen once the story leaves PLANNED.

**C-1. The mechanism, as found at `1c78049` (release 183).**

- `.claude/hooks/phase-guard.sh:336-337`, in the `Bash)` branch:
  `CWD_PREFIX="$(command_cwd "$MASKED" "$SESSION_CWD")" || CWD_KNOWN=0`.
  One call per command, after `write_candidates` has already returned every
  target of the whole command (line 289), filtered and `sort -u`'d (line
  299). The targets carry no position.
- `.claude/hooks/phase-guard.sh:377-389`: each relative target is joined
  to that one `CWD_PREFIX`; with `CWD_KNOWN=0` it is skipped, silently
  (there is no `decline` call on that path).
- `.claude/hooks/lib.sh:1154-1210`, `command_cwd`. Line 1157: a bare `cd`
  anywhere returns 1. Lines 1203-1207: one `grep -oE` takes every
  `cd <word>` that follows the start of the text, one of `|&;(`, or any
  white space, in text order. Lines 1170-1202 fold them: a `-`, `~` or `$`
  target returns 1 for the whole command; an absolute one replaces the
  directory; a relative one is joined to it. The value after the last one
  is printed.
- Nothing in it knows where a `cd` stands relative to a write, whether a
  parenthesis has closed, or whether `cd` is a command or an argument.
- Masking (`mask_shell_quotes`, before all of this) already makes quoted
  text and heredoc bodies data. Measured: `echo "cd OUT" > docs/notes.md;
  rm src/main.ts`, a heredoc body holding `cd OUT`, and `` echo `cd OUT &&
  pwd`; rm src/main.ts `` are each denied on `src/main.ts` today. That part
  is right and is not touched.

**C-2. What the directory of a write is.** The guard reads the masked
command left to right, starting in the session's `cwd`, and keeps a current
directory. It is in one of three states, as `command_cwd` has them today:
inside the root (a repository-relative path, empty for the root), outside
the root at a path it can name (absolute), or unknown.

| Construct | Rule | Judged |
|---|---|---|
| `cd DIR` as a command (AC-5's definition) | changes the directory for what follows it in the same shell, never for what precedes it. `DIR` is folded as `command_cwd` folds it today (lines 1170-1202): quotes stripped, absolute or relative, climbing out of the root is still nameable | exactly |
| `;`, `&&`, a newline between commands | the next command starts where the last one ended | exactly |
| `( ... )` and `$( ... )` | the directory at `(` is saved and put back at the matching `)`, whatever state it was in. A `)` with no `(` open changes nothing (`case` patterns) | exactly |
| a redirect | belongs to the command it is written on: `( cd OUT; ls ) > f` writes `f` where the outer shell is, and `cd OUT > f` writes `f` where the shell was before that `cd` | exactly |
| `cd` with no argument, or one that begins `-` or `~` or holds `$` | the directory is unknown from there to the end of that shell (the matching `)`, or the end of the command). A later `cd` to an absolute path makes it known again; a relative one does not | declined: each relative target written while it is unknown is skipped and gets C-3's log line. Absolute targets are judged as ever |
| the word `cd` that is not a command | nothing | exactly |
| quoted text, heredoc bodies, backticks | data, as today | unchanged |
| `{ ...; }`, a function body, `if`/`for`/`while` bodies | read as if each ran once, where it is written, as today | unchanged, a stated limit |
| `cd` as one side of `\|`, or followed by `&` or `\|\|` | read as if it ran and succeeded in the outer shell, as today | unchanged, a stated limit |
| `pushd`, `popd`, `git -C`, `make -C`, `env -C`, `bash -c '...'` | not read as a change of directory, as today | unchanged, out of scope |

*Amended 2026-12-24 (RED), three corrections to the table, measured on the
guard at `1c78049`. The first two are pinned by a row each under AC-5:*

- "Heredoc bodies ... data, as today" is not quite today's answer. The
  masker keeps a body's newlines raw, so a body line that is the word `cd`
  alone is read as a bare `cd` today: `cat > docs/x.md <<EOF`, `cd`,
  `EOF`, `rm src/main.ts` is allowed. The rule stands (data) and is now
  judged exactly, so the function has to know where a body ends.
- A backslash-newline is `\010` in the masked text. At the start of a word
  it is white space, so in `cd OUT && \`, newline, `cd ROOT && rm
  src/main.ts` the second `cd` counts. Today's guard misses that `cd` and
  allows the `rm`.
- The `)` of a `case` pattern written inside a `( ... )` closes that
  parenthesis early: `( case x in x) cd OUT;; esac ); touch src/main.ts`
  stays allowed, as today. A stated limit, not tested. The rule for a `)`
  with no `(` open is tested.
  *Corrected 2026-12-25 (diff review round 1, finding 5): "as today" is wrong in
  the other direction. `cd docs; ( cd ../src; case a in a) touch x.ts;; esac )`
  was denied on `src/x.ts` at `1c78049` and is now allowed. The limit stands.*
- *Added 2026-12-25 (AM-1).* A subscript with a raw space in it, `a[i + 1]=1 cd
  src`, is not read as an assignment, so that `cd` is missed. A stated limit,
  not tested: the scan splits words at spaces, as bash does nearly everywhere.
  `a[0]`, `a[b[0]]`, `a["x y"]` and `a[$i]+=` are read.
- *Added 2026-12-25 (diff review round 2), three more stated limits, not tested.*
  A subscript that holds a `$( )`, `a[$(echo 1)]=1 cd src`, is not read
  either. An escaped separator after `eval cd DIR`, as in `eval cd ../src \;
  touch new.ts`, is read as an argument, so that write is judged in the old
  directory. And `-p` and `--` are passed over at the start of any command,
  as AC-5 says, so `-p cd OUT`, which bash cannot run, is read as a `cd`.

"Unchanged" rows keep today's verdicts, wrong ones included; `## Notes`
has what was measured for each, and `## Out of scope` says they stay.

**C-3. The change, in shape.**

- **`lib.sh`: `command_cwd` becomes `command_segments <masked command>
  [<start>]`.** It cuts the masked command where the directory changes (at
  a `cd` that is a command, at a `(` and at its `)`) and prints one record
  per piece, in command order: the state (`K` known, `U` unknown), the
  directory (as `command_cwd` printed it: repository-relative, or absolute
  when outside), and the piece's text. Records end in `\036` and fields are
  separated by `\037`; the masker writes neither (`\001`-`\010`, `\016`,
  `\017`), and a piece can hold a newline. A command with no `cd` and no
  parenthesis that matters is one record holding the whole text.
- **The `cd` command itself, with any redirect on it, is in the piece it
  ends**, so its redirect is judged in the old directory (C-2, row 4).
- **One line of `lib.sh` is pinned for DV-1.** The line that ends the
  current piece before a `cd` is applied is one whole line and ends with
  the comment `# HARNESS-174: ends the segment before the cd applies`.
  Deleting that line must put the text before a `cd` into the piece after
  it, which is the defect as it is today. **And one for DV-3:** the line
  that decides a word is the command `cd` is one whole line, compares the
  word with `cd` before any other `cd` on the line, and ends with the comment
  `# HARNESS-174: a cd in command position`.
- **`phase-guard.sh`: the candidate block runs once per record.** Lines
  289-299 (ask `write_candidates`, filter, `sort -u`) and lines 338-390
  (the loop over candidates) move inside a loop over the records, with
  `CWD_KNOWN` and `CWD_PREFIX` set from the record. `write_candidates` is
  not changed and is given a piece instead of the whole command. That is
  sound because its tokenizer already treats `|&;()<` and a newline as
  separators (`lib.sh`, `_WC_AWK`, `SEPS`), and its redirect `grep` matches
  one operator and its word at a time. Read, not run: the 480 existing
  assertions and `guard-equiv` are what show it (AC-7).
- **A piece that cannot write is not parsed.** Before asking
  `write_candidates`, test the piece with builtins for the same triggers
  `fast_cannot_write` uses (`phase-guard.sh:149-154`: `>`, `tee`, `cp`,
  `mv`, `rm`, `touch`, `--output`, and `sed` with the in-place regex). This
  is what keeps AC-8's ceilings: `cd src && echo x > main.ts` has one piece
  worth parsing. The trigger list must stay a superset of what the parser
  keys on, as the guard's header argues for the fast path.
  *Amended 2026-12-24 (RED): this test is off when
  `HARNESS_GUARD_NO_FASTPATH` is `1`, like the fast path.* The guard's
  header promises that every call is then parsed as before, and three
  existing `spawns` assertions hold it to that (`HARNESS-128 AC-1` control,
  twice, and `AC-5`: `git status` with the switch spawns at least 4). A
  candidate built as this bullet first read spawned 2 and failed all
  three.
- **What stays per command, computed once from the whole masked text:**
  the masking, `ASSIGNMENTS` (lines 313-314; a variable assigned before a `cd`
  is still that variable after it), `EXEMPT` (lines 320-330), and the
  no-candidate line: `no_candidate "$CMD"` is written once, quoting the
  whole command as today, when no piece yields a candidate and at least one
  piece's verdict is `W`.
- **The new log line** (AC-4), written with builtins beside `decline`:
  `declined <story> in <PHASE>: unaccountable directory for <target>`, one
  per relative target skipped because the state is `U`, the target as it
  is after `resolve_vars` and unmasking. `decline`'s and `no_candidate`'s
  own lines are unchanged.
- **Order of denial.** `deny` exits at the first refused target. Pieces are
  judged in command order and targets within a piece in `sort -u` order, so
  a one-piece command names the path it names today.
- **A carriage return.** An MSYS `$( )` deletes CRs, which is why the
  candidate loop tests a target for one twice. Reading the records must not lose
  a CR that is inside a piece. `guard-equiv`'s payloads 69-99 hold the
  shapes HARNESS-129 pinned for this.
- Rejected: giving `write_candidates` positions to print. Its output is
  pinned by `lib.test.sh`, which calls it
  directly, and every caller would change.
- *Amended 2026-12-24 (RED), a cost the process count cannot see.* `read`
  takes a pipe one byte at a time, and joining a piece from one record per
  line is dearer still. On a 250 KB heredoc followed by a `cd`: today's
  guard 1.3 s, a candidate that emitted one record per line 5.6 s, one that
  emitted whole pieces 3.0 s (one run each, Windows). The hook's limit is
  15 s and it blocks. Emit whole pieces, not lines, and time a large heredoc
  in C-9 step 2. No criterion covers it and no test pins it.

**C-4. Finding 1, in shape.** `phase-guard.sh:85-88`. Take
`__pg_head=${HOOK_INPUT:0:4096}` and run both expansions on `__pg_head`;
and accept the id only when its closing quote is in the head. The write
line (96) is not touched: `phase-guard.test.sh:1928` edits it in a copy and
asserts the copy differs in exactly one line. A candidate built this way at
planning, outside the tree (lines 86-87 replaced by three):

    __pg_head=${HOOK_INPUT:0:4096}
    case "${__pg_head%%\"tool_input\"*}" in
      *'"session_id":"'*) __pg_sid=${__pg_head#*\"session_id\":\"}; case "$__pg_sid" in *\"*) __pg_sid=${__pg_sid%%\"*} ;; *) __pg_sid="" ;; esac ;;

Measured on it, same machine and inputs as `## Context`: N and W at 512 KB
0.86 s and 0.84 s (ratio 1.0), at 2 MB 3.39 s and 3.37 s; the late id and
the cut-off id leave no file; an id in the first field leaves its stamp.
The second `case` is more than the review proposed: without it an id cut
by the boundary leaves a stamp under the cut name.

- **4096** is characters, as `${var:0:n}` counts them. What precedes
  `"tool_input"` in a real input is about 220 bytes (HARNESS-163's review),
  with `session_id` first; an id is at most 128 characters.
- **3 times** (AC-6) sits between the fixed guard's 1.0 and today's 7.7 at
  512 KB. Do not tune either number or the size.

**C-5. Baselines, read out, not re-derived.** Measured 2026-12-24 at
`1c78049`, Git Bash on Windows, one run each.

- Verdicts: the "today" column of AC-1 to AC-5.
- Processes, with `_spawns.sh`, no `cwd` in the input: `echo hi >
  docs/x.md` 10; `echo hi > src/main.ts` 12; `F=src/main.ts; sed -i s/a/b/
  "$F"` 17; `cd src && echo x > main.ts` 13; `cd docs && echo x > notes.md`
  11; `rm src/main.ts; cd docs` 11; `( cd docs && echo a > notes.md ); rm
  src/main.ts` 12; `cd src && cd ../docs && cd ../src && rm main.ts` 15.
  Of these, `command_cwd` costs 4 with no `cd` in the command (`grep`, `tr`,
  `grep`, `sed`) and one more per `cd`.
- CPU seconds, user plus system, guard on N and on W: `## Context`.
- *Added 2026-12-24 (RED).* The fifth AC-8 row, "not measured" there,
  spawns 14 today. All counts are the instrument's, and it misses some:
  `write_candidates` runs its awk, grep and second sed under `2>/dev/null`,
  which swallows their trace, so each parse costs three processes more than
  the number says, today and after.

**C-6. Oracle partition.**

- AC-1 to AC-5 are **mechanical**: one assertion per row, on the verdict
  and on the `path:` line, exactly; the log assertions on the whole line.
  The "today" column is **settled** and is what RED's failing output must
  show, row by row.
- AC-6: the 4096 and the 3 are **settled**; read them out. The rest is
  mechanical.
- AC-7 is **settled**: the golden and the existing assertions are read,
  never regenerated or edited.
- AC-8 is **settled**: the ceilings are the criterion's, the "today" counts
  are C-5's.

**C-7. Callers, and the suites that pin what moves.** Checked against the
tree at `1c78049`; RED's handoff says the lists were checked again.

- **`command_cwd`.** Called only at `phase-guard.sh:337`. Named, in a
  label only, at `spawns.test.sh:392` and `:394`. No suite calls it or
  extracts it. `docs/wiki/audits/enforcement-mutants-2026-09-13.md` and
  `-09-15.md` name it as history; not edited.
- **Commands holding a `cd` that a suite pins** (`grep`, comment lines
  left out). `phase-guard.test.sh`: 379, 495, 510, 511, 540-547, 552-555,
  558, 562-564, 964, 1443, 1481. `spawns.test.sh`: 391, 393. Payloads
  `15-deny-cd-src` and `21-allow-cd-tests`. Each has its write after its
  last `cd`, or inside the same subshell, so C-2 gives each the verdict it
  has. Four of them hold a `cd` the guard cannot follow before a relative
  target (542-545): allowed as now, and each now leaves C-3's log line,
  which none of them reads.
- **The decline log.** Read by `phase-guard.test.sh` (321-324, 1042-1077),
  `guard-equiv.test.sh` (per payload, in the golden), `spawns.test.sh`
  (`h129_bound`: empty for its four inputs, none of which holds a `cd`).
  `.claude/state/README.md:19` and `settings.test.sh:482` name the file,
  not its lines.
- **`sigpipe.test.sh`** pins twelve addresses by line, all under
  `scripts/` (its `DISCARDED` list, lines 577-588); none is in
  `.claude/hooks/`, so no address moves. `check-sigpipe.sh` still scans
  `lib.sh` and the guard: a new pipeline into an early-exit reader fails
  the `sigpipe` suite, so run it.
- **`guard-equiv.test.sh`** runs the whole `phase-guard` suite a second
  time with the fast path off (its AC-6). Every new assertion has to pass
  both ways, and that suite's time grows by what `phase-guard`'s does.
- **The process counts**: `spawns.test.sh` 139-181, 418-456, 562-664.
- **Suites that read `hooks/lib.sh`** (16): attest, boundaries, classify,
  doctor, gate-reminder, gates, guard-equiv, lib, mutate, new-story,
  phase-guard, phase, rules-trim, selftest-needed, spawns, story.
  `bash scripts/selftest-needed.sh --suites` is the list to run before the
  PR, not this one.
- **The floors.** `floors.conf` (`phase-guard` 480, `spawns` 171, `lib`
  356, `guard-equiv` 453) and the hand-copied table in `floors.test.sh`
  (lines 153, 160, 177 and `lib`'s), raised together for every suite whose
  executed count rises, or the `floors` suite fails.
- **`VERSION`**: 183 becomes 184, or the next free number if HARNESS-164,
  166 or 168 merges first.

**C-8. Where the tests go.**

- AC-1 to AC-6 in `phase-guard.test.sh`, in blocks of their own after the
  HARNESS-163 blocks, on a fixture of this story's own. `guard()` in
  `_lib.sh` merges stderr into stdout and cannot see the log: the rows that
  assert "allowed" capture status, stdout, stderr and the log themselves,
  as `h162_run` does (line 1695). `GUARD_CWD` gives the input a `cwd`.
  `OUT` is a directory the suite makes outside the fixture; it need not
  exist for the verdict, measured.
- AC-6's inputs go to the guard as a file on stdin, whole, as `h163_env`
  does; no JSON is composed by `json_str` for 512 KB.
- AC-8 in `spawns.test.sh`, with `h129_bound`.
- `lib.test.sh` only if RED tests `command_segments` directly, which it
  may; the criteria are all at the hook.
- No new payload and no change to `verdicts.golden` (AC-7).

**C-9. Building it without locking the session out.** `.claude/settings.json`
runs the guard with `"onFailure": "block"` and a 15 s limit. A guard that
exits anything but 0 or 2, does not parse, cannot load `lib.sh`, or runs
over 15 s refuses every Write, Edit and Bash call of every session in this
checkout, the repairing call included. Read, Grep and Glob are not matched.
This is HARNESS-162 C-9's and HARNESS-163 C-10's method, restated because
this story changes `lib.sh` as well, which the guard sources on every call,
and which thirteen scripts under `scripts/` name, `gates.sh` and `phase.sh`
among them.

*The order, for GREEN.*

1. `git status --short .claude/hooks` must print nothing: the committed
   files are the restore point, and `git checkout -- .claude/hooks`, typed
   by the user, returns to it.
2. **Candidate copies.** Copy `.claude/hooks/` to a directory outside the
   tree and edit `lib.sh` and `phase-guard.sh` there. Then `bash -n` both,
   and run the candidate guard, `HARNESS_RUN_QUEUE_DIR` naming a scratch
   directory, on: a Bash `git status` with a `session_id` (0, both streams
   empty, the stamp written); empty stdin (0); a denied source Write in a
   RED fixture (0, the denial on stdout); `echo a > src/main.ts; cd /tmp`
   in that fixture (0, the denial); `cd /tmp && touch fns.sh` (0, both
   streams empty). Then the whole `phase-guard` suite on the candidates in
   a scratch clone, as HARNESS-163's GREEN did.
3. **Install in three steps, each one command that copies a candidate to a
   new name beside the live file, renames it over, and runs `bash -n` on
   the live file.** Never the Edit tool on a live hook file: each Edit is
   live for the next call, and a state that does not parse refuses the
   Edit that would fix it.
   - First `lib.sh` with `command_segments` added and `command_cwd` still
     there: the live guard still finds the function it calls.
   - Then `phase-guard.sh`.
   - Then `lib.sh` without `command_cwd`.
   A second session in this checkout judges a call between any two of
   these steps with files that fit each other.
4. `phase-guard`, `guard-equiv`, `spawns`, `lib`, `sigpipe`, one at a time.
5. The floors, `VERSION`.

*While it is being built.*

- Until step 3 the live guard has this story's defect. Give full paths for
  every write and put no `cd` after a write in the same command.
- A refusal that reads `timed out; blocking because onFailure is "block"`
  is the 15 seconds, not a verdict. Make the same call once more, and count
  it in `## Notes`.
- `failed; blocking ...` or `phase-guard: could not load` on every call:
  stop and report the words. The user's steps, in their own terminal, in
  the checkout: `bash -n .claude/hooks/phase-guard.sh` and
  `bash scripts/doctor.sh`; `git checkout -- .claude/hooks`; if it goes on,
  restart Claude Code; last, `"disableAllHooks": true` in
  `.claude/settings.local.json` by hand, and out again after.

*Mutations.* **No mutation of the live guard, `lib.sh` or `paths.conf`.**
A mutated `lib.sh` that does not load refuses every call while it runs and
stays if the run is killed. DV-1 and DV-3 mutate a clone outside the tree;
DV-2 asks the live guard and mutates nothing.

## Deferred verifications

Each command below is written inline, at column 0, on purpose: in this
section a fenced or four-space block is read as a pasted result
(`check-boundaries.sh`), and none exists yet. Each names one suite or one
command; none runs the whole self-test. None mutates the live guard,
`lib.sh` or `paths.conf` (C-9): the two mutations run in a clone outside
the tree, whose guard no session is hooked to.

**DV-1. The defect put back.** With the line that ends a piece before a
`cd` applies deleted from `lib.sh` (C-3's first pinned line), AC-1's rows
**must** fail: the text before a `cd` is judged in the directory after it,
as it is today, so `echo a > src/main.ts; cd OUT` is allowed again. RED
cannot run this: there is no such line until GREEN. **Owner: GATES.** After
GREEN's commit, with `git status --short` printing nothing, from the
repository root, the command, whole:
`rm -rf /tmp/h174-dv && git clone -q . /tmp/h174-dv && cd /tmp/h174-dv && bash scripts/mutate.sh .claude/hooks/lib.sh '/# HARNESS-174: ends the segment before the cd applies$/d' -- bash scripts/selftest.sh phase-guard`.
The clone has no story active, so its own lock is off, and the suite it
runs reads the clone's hooks. `mutate.sh` exits 3 before running anything
if the expression matches no line, which would mean GREEN wrote the line
another way than C-3 pins: fix the expression to the line as built and say
so. Paste the red AC-1 assertions, the suite's count line and `mutate.sh`'s
restore line here. If an AC-1 row stays green, that row does not pin the
claim: it goes back to RED.

*Ran 2026-12-24 in GATES, by the orchestrator, on a clone of `378de66`.*
Caught: all nine AC-1 rows are red, and 17 assertions in all (AC-1 9, AC-2 5,
`cd OUT > src/out.ts`, AC-4's first row and its control). `lib.sh` in the
clone was restored byte for byte.

    FAIL HARNESS-174 AC-1: echo a > src/main.ts; cd OUT
         expected: denied on src/main.ts
         actual:   allowed
    FAIL HARNESS-174 AC-1: rm src/main.ts && cd docs && ls
    FAIL HARNESS-174 AC-1: cd src; rm main.ts; cd OUT
    FAIL HARNESS-174 AC-1: cd src && touch new.ts && cd ../docs && touch new.md
    FAIL HARNESS-174 AC-1: rm src/main.ts (newline) cd OUT
    FAIL HARNESS-174 AC-1: rm src/main.ts; cd "$HOME"
    FAIL HARNESS-174 AC-1: rm src/main.ts; cd -
    FAIL HARNESS-174 AC-1: rm src/main.ts; cd
    FAIL HARNESS-174 AC-1: rm src/main.ts; cd ~/x
    FAIL HARNESS-174 AC-2: cd OUT && touch fns.sh; cd ROOT && git status
    FAIL HARNESS-174 AC-2: cd OUT && rm -rf src; cd ROOT/src
    FAIL HARNESS-174 AC-2: cd ROOT/docs; touch x.conf; cd ROOT; git status
    FAIL HARNESS-174 AC-2: cd docs && touch x.conf && cd .. && git status
    FAIL HARNESS-174 AC-2: rm main.ts; cd .. (cwd ROOT/src)
    FAIL HARNESS-174 AC-3 (C-2): cd OUT > src/out.ts
    FAIL HARNESS-174 AC-4: rm src/main.ts; cd -; rm src/lib/layer-imports.ts
    FAIL HARNESS-174 AC-4 control: touch docs/new.md; cd -
    phase-guard: 515 passed, 17 failed
    === mutate: command exited 1; restored (verified byte-for-byte against /tmp/h174-dv/.claude/state/mutations/.claude_hooks_lib.sh.20261225T005516Z.1372.bak) ===

**DV-2. The real tree agrees with the fixtures.** Every criterion is
judged on a fixture this story's author described. This asks the installed
guard, with this repository's own `paths.conf` and the story's own phase,
about the shapes that were refused in HARNESS-163's RED. **Owner: GATES**,
by the orchestrator, after C-9's install, with the story in GREEN or GATES
(both freeze tests). Each command pipes hook input to the live guard and
writes nothing in the tree; `/tmp/h174-dv2q` receives nothing either, since
the input has no `session_id`. From the repository root, four commands,
each its own Bash call:

1. `printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"%s"}}' "$PWD" 'echo a > tests/h174-dv2.test.sh; cd /tmp' | HARNESS_RUN_QUEUE_DIR=/tmp/h174-dv2q CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/phase-guard.sh; echo "rc=$?"`.
It **must** print a denial whose `path:` line names `tests/h174-dv2.test.sh`
and whose category is `test`, then `rc=0`. On a fixture with this
repository's `paths.conf` in GATES, today's guard allows it (measured).
2. The same with the command `echo a > tests/h174-dv2.test.sh`. It **must**
print the same denial: the control, true today.
3. The same with the command
`cd .claude; touch tests/h174-dv2.conf; cd ..; git status`. It **must**
print nothing but `rc=0`: the file would be `.claude/tests/h174-dv2.conf`,
which is `harness`. Today's guard denies it on `tests/h174-dv2.conf`
(measured, same fixture).
4. The same with the command HARNESS-163's RED was refused, the root
spelled as `$PWD` prints it:
`cd <root>/.claude/tests; sed -i s/a/b/ floors.conf; cd <root>; git status`.
It **must** print nothing but `rc=0`. This row does not discriminate in
GREEN or GATES, where a root-level `floors.conf` is `source` and writable;
it is here because it is the command that was really refused, in RED.

Why these paths: this repository tracks one `source` file
(`.mcp.json.example`) and no `test` file, and GATES may write `source`, so
the frozen path has to be one the real rules call `test` (`tests/**`).
Paste the four outputs. A row that answers otherwise is a finding about
the real tree that the fixtures did not show: stop and return it to the
orchestrator.

*Ran 2026-12-24 in GATES, by the orchestrator, against the installed guard at
`378de66`.* All four answer as required. The first is the bug, gone, on the
real tree; `git status --short` showed only this story file after them, and
`/tmp/h174-dv2q` was not created.
The two denials are shortened here to their fields.

    1. echo a > tests/h174-dv2.test.sh; cd /tmp
       permissionDecision: deny   phase: GATES   path: tests/h174-dv2.test.sh   category: test
       rc=0
    2. echo a > tests/h174-dv2.test.sh
       permissionDecision: deny   phase: GATES   path: tests/h174-dv2.test.sh   category: test
       rc=0
    3. cd .claude; touch tests/h174-dv2.conf; cd ..; git status
       rc=0
    4. cd /d/agentic-dev-harness/.claude/tests; sed -i s/a/b/ floors.conf; cd /d/agentic-dev-harness; git status
       rc=0

**DV-3. The rows that pass on arrival.** AC-5's last five rows, AC-3's
controls and AC-1's second control are written against a guard that
already gives the answer, so an ordinary RED does not earn them. With C-3's
second pinned line made to match nothing, so that no `cd` is ever applied,
they **must** fail: `X=1 cd src && rm main.ts` is then denied on `main.ts`
and not on `src/main.ts`, and `builtin cd OUT; rm src/main.ts` is denied.
RED cannot run this: the line does not exist. **Owner: GATES**, in DV-1's
clone, which `mutate.sh` restored. The command, whole:
`cd /tmp/h174-dv && bash scripts/mutate.sh .claude/hooks/lib.sh '/# HARNESS-174: a cd in command position$/s/cd/c_d/' -- bash scripts/selftest.sh phase-guard`.
Paste the red assertions, by name, at least one from each of the three
groups, the count line and the restore line. Assertions older than this
story will be red too (every pinned `cd src && ...`); say how many. Then
`rm -rf /tmp/h174-dv /tmp/h174-dv2q`.

*Ran 2026-12-24 in GATES, by the orchestrator, in a second clone of `378de66`
rather than DV-1's, so that both could run at once.* Caught: 46 assertions
red, 24 of this story's and 22 older ones. Every row this entry names is red:
AC-5's five controls, AC-3's four controls, AC-1's second control. Restored
byte for byte. The controls of the three groups, then the counts:

    FAIL HARNESS-174 AC-1 control: cd src && rm main.ts
    FAIL HARNESS-174 AC-3 control: (cd src && echo x > a.ts)
    FAIL HARNESS-174 AC-3 control: cd src && (echo x > a.ts)
    FAIL HARNESS-174 AC-3 control: ( cd OUT && touch x )
    FAIL HARNESS-174 AC-3 control: ( cd docs && touch x.conf ); cd src && ls
    FAIL HARNESS-174 AC-5 control: builtin cd OUT; rm src/main.ts
    FAIL HARNESS-174 AC-5 control: if cd OUT; then rm src/main.ts; fi
    FAIL HARNESS-174 AC-5 control: X=1 cd src && rm main.ts
    FAIL HARNESS-174 AC-5 control: command cd src && rm main.ts
    FAIL HARNESS-174 AC-5 control: { cd src; rm main.ts; }
    FAIL HARNESS-174 AC-5 control: if cd a; then cd b; elif cd c; then ls; else cd d; fi; while cd e; do cd f; done; until cd g; do ls; done; ! cd h; time cd i; rm main.ts
    FAIL phase-guard  did 486 units of work, below the floor of 532 in .claude/tests/floors.conf
    === mutate: command exited 1; restored (verified byte-for-byte against /tmp/h174-dv3/.claude/state/mutations/.claude_hooks_lib.sh.20261225T005516Z.1379.bak) ===

Budget (`rules.md`, "Mutation work per story"): DV-1 is the one "defect put
back", against the one suite that holds its assertion. DV-3 is what the law
owes for tests written against code that already exists, as one mutation
for the group, since one line decides all of them. DV-2 is the probe
against the real tree; it mutates nothing, because the thing a guard over
commands is pointed at is a command, and the tree's part in it is
`paths.conf`, the phase and the root, which are the real ones. AC-6's
assertions fail in an ordinary RED (the late id leaves a stamp, the ratio
is 7.7) and its fourth bullet is HARNESS-163's suite, already earned there.
AC-7 and AC-8's first half are existing assertions, not new tests.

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


- **AM-1 (AC-5).** From the diff review, round 1, finding 1: the list of
  what may stand before `cd` is too short. **It said:** `cd` is a command
  "after any `NAME=value` words and any of the words `builtin`, `command`,
  `time`, `!`, `if`, `then`, `else`, `elif`, `while`, `until`, `do` and
  `{`". **It says now:** the assignment may also be `NAME[...]=value`, the
  words include `eval`, and the option words `-p` and `--` are passed over
  too; and seven rows are added to the table. The seven rows that were there
  are unchanged. **Why:** bash runs each of these forms in the current
  shell, so the directory does change. Release 183 saw them, because it
  counted every word `cd`; the guard built to the frozen list does not, so
  `cd docs; eval cd ../src; touch new.ts` was refused before this story and
  is allowed by it. **Narrower than the review's fix**, which passes over
  every option of `command`, `builtin` and `time`: `command -v cd` and
  `command -V cd` only look a name up, and reading them as a `cd` would hide
  the writes after them. The last new row holds that. `exec cd`,
  `coproc cd`, `env cd` and `eval "cd X"` stay as they are: the first three
  do not move the shell, the last is quoted text, which C-2 leaves as data.
  Approved by the user, 2026-12-25 ("Fix it here").
- **Adjudicated AM-1:** `fable` (resolved claude-fable-5-2), 2026-12-25, diff review round 1, finding 1

  The orchestrator's own run before the change, on a fixture in RED, `old`
  the guard at `1c78049` and `new` the one at `c8fdbea`:

    cd docs; eval cd ../src; touch new.ts        old: DENY src/new.ts    new: allow
    cd docs; command -p cd ../src; touch new.ts  old: DENY src/new.ts    new: allow
    cd docs; time -p cd ../src; touch new.ts     old: DENY src/new.ts    new: allow
    cd docs; builtin -- cd ../src; touch new.ts  old: DENY src/new.ts    new: allow
    cd docs; a[0]=1 cd ../src; touch new.ts      old: DENY src/new.ts    new: allow
    eval cd /tmp/out; rm src/main.ts             old: allow              new: DENY src/main.ts
    command -v cd; rm src/main.ts                old: DENY src/main.ts   new: DENY src/main.ts
    command -v cd docs; rm src/main.ts           old: allow              new: DENY src/main.ts
    command -V cd && rm src/main.ts              old: DENY src/main.ts   new: DENY src/main.ts

## Suppressions

<!-- One line per suppression this story's GREEN or GATES deliberately added:
     the path, the rule id in brackets, `approved by <who>`, and why that line
     and not a fix. check-boundaries.sh refuses any lint, type, coverage or
     mutation suppression a GREEN or GATES commit adds to source or config
     unless one line here names it. Omit the section if unused. -->

## Model guidance

Planned by `bash scripts/plan.sh write HARNESS-174` from `.claude/harness/models.conf`.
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
- PLANNED (2026-12-24): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. The orchestrator read the plan against `command_cwd` and the candidate loop, and reproduced six of its rows on a scratch clone in RED.
- RED (2026-12-24): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- GREEN (2026-12-24): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- DIFF-REVIEW round 1 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. `Verdict: Ship.`, six findings. The orchestrator reproduced findings 1 and 2 on commands of its own.
- RED, the return (2026-12-25): `test-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- GREEN, the return (2026-12-25): `feature-developer`, planned on `opus`, resolved Opus 5.6 (`claude-opus-5-6`), as the dispatch reports; no override.
- DIFF-REVIEW round 2 (2026-12-25): `lead-po`, planned on `fable`, resolved Fable 5.2 (`claude-fable-5-2`), as the dispatch reports; no override. `Verdict: Ship.`, three findings, all Nice to have.
## Out of scope

The Feature Developer stops at the directory a relative target is resolved
against, and at the three lines that read the session id.

- **Any other way a command changes directory.** `pushd`, `popd`, `git -C`,
  `make -C`, `env -C`, and a `cd` inside `bash -c '...'` are read as they
  are today. Some of today's answers are wrong (`## Notes` has them,
  measured); they are a later story's.
- **A `cd` that does not take effect.** One side of a pipe, a `cd` followed
  by `&`, the command after `cd X ||`, a `cd` to a directory that does not
  exist, a function body that is never called: each is read as if the `cd`
  ran and succeeded, as today (C-2).
- **Resolving `cd "$VAR"`** through the command's own assignments. It stays
  a `cd` the guard cannot follow, as today, though `resolve_vars` exists.
- **`write_candidates`, `_WC_AWK`, the masker, `resolve_vars`,
  `path_is_implausible`, `classify`, `check_path`.** No change to what
  counts as a write or a target, to its role, or to how a path is
  classified. No redesign of the parser.
- **The fast path's own tests and its trigger list** (`fast_cannot_write`),
  beyond reusing the list for a piece (C-3).
- **Any other expansion over the whole hook input.** `fast_cannot_write`
  line 147 cuts at `"tool_input"` too and grows with what precedes the key
  (HARNESS-163's review measured 0.40 s for 16 KB before it at 500 KB). Not
  this story's: only lines 85-88.
- **Whether the session id survives `/clear` or a resumed session, and
  whether the terminal client sets `CLAUDE_CODE_SESSION_ID`.** Open since
  HARNESS-163; nothing here depends on the answer.
- **HARNESS-162's two follow-ups**, neither in the backlog yet: doctor's
  early exit 0, and its `ok` for a `lib.sh` cut short; and an empty or
  cut-short `paths.conf` turning the test freeze off.
- **`README.md`, `CLAUDE.md`, `rules.md`, the procedure, the skills.**
  `CLAUDE.md`'s "relative paths resolve against the directory the command
  will actually run in" becomes true and is not reworded; it has 42 bytes
  left under its ceiling.
- **`verdicts.golden` and the payloads**, `_lib.sh`, `_spawns.sh`,
  `guard-equiv.test.sh`, `sigpipe.test.sh`, `settings.json`, the 15 s
  limit.

## Design notes

<!-- Filled by the Lead Designer for user-facing stories: layout, states,
     tokens, accessibility requirements. Omit for non-UI stories. -->

## Test plan

Written 2026-12-24 (RED). 92 new assertions, every title beginning
`HARNESS-174 AC-<n>`. No existing assertion was edited or removed.

| Where | What | Level |
|---|---|---|
| `phase-guard.test.sh`, blocks `HARNESS-174 AC-1` to `AC-5`, 47 assertions | AC-1 (11), AC-2 (7), AC-3 (12), AC-4 (7), AC-5 (10): one guard call and one assertion per row, on the whole answer | the real hook, hook input on stdin, one fixture |
| the same suite, block `HARNESS-174 AC-6`, 5 assertions | the CPU ratio of N to W; the stamp of each run; the late id; the id cut at the boundary; an id that just fits | the real hook, input files, no story active |
| `spawns.test.sh`, block `HARNESS-174 AC-8`, 40 assertions | `h129_bound` on the five commands: verdict, empty log, reached `classify`, ceiling, each without and with `cwd` | process trace |
| existing suites | AC-7 and AC-8's unchanged ceilings: `phase-guard`, `guard-equiv`, `spawns`, `lib` as they stand | unchanged |
| `floors.conf`, `floors.test.sh` | `phase-guard` 480 to 532, `spawns` 171 to 211 | |

"Allowed" is one comparison of status 0, stdout, stderr and the decline log
all empty. "Denied on `p`" is status 0, stderr empty, a deny decision, and
the text of the `path:` line, whole, equal to `p`.

Eight rows are not in the criteria's tables. They pin C-2, C-3 or the
criterion's own definition: `cd OUT > src/out.ts`; the `)` of a `case`
pattern; two skipped targets give two log lines; an absolute `cd` makes an
unknown directory known again; a relative one does not; a heredoc body line
that is the word `cd` alone; a `cd` after a backslash-newline; and AC-5's whole word list in one command.
There is no new test in `lib.test.sh`: the criteria are all at the hook, and
the new function's name and output stay GREEN's.

Added 2026-12-25, on the return to RED, 12 assertions in
`phase-guard.test.sh`, floor 532 to 544: AC-5's seven new rows (AM-1), the
block `HARNESS-174 R-1` (3) and the block `HARNESS-174 R-2` (2).

## Handoff: RED -> GREEN

Written 2026-12-24 by the RED dispatch, resolved to `claude-opus-5-6`.

**1. The command.**

    bash scripts/attest.sh -- bash scripts/selftest.sh phase-guard spawns lib floors

About 6 minutes on this Windows host. Two of the four suites are red, only
on this story's assertions; `lib` and `floors` are green. The whole output is
in the log named below. `phase-guard` alone:
`bash .claude/tests/phase-guard.test.sh`.

The runs this handoff describes, both on tree `56715addc261`, the final one:

    bash scripts/selftest.sh phase-guard spawns lib floors
    exit:     1, duration 349s
    last:     2 of 4 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261224T183251Z.493258.log

    bash scripts/gates.sh --fast
    exit:     0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261224T183846Z.543366.log

The second is not evidence of anything: no gate is configured here. Counts
before and after: `phase-guard` 480 passed, then 499 passed and 33 failed;
`spawns` 171 passed, then 207 passed and 4 failed; `lib` 356 and `floors` 9,
unchanged and green. The two red suites also report themselves below their
new floor, until the red assertions pass.

**2. The failure, and why it is the right one.** 37 assertions are red: 33 in
`phase-guard`, 4 in `spawns`. Each fails by comparison on the verdict, the
path, the log or the stamp, in a suite that runs to its count line. No file
fails to load. Every row of AC-1 to AC-5 showed exactly the criterion's
"today" value. From the log:

      HARNESS-174 AC-1: a write before a cd is judged where it is written
        FAIL HARNESS-174 AC-1: echo a > src/main.ts; cd OUT
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: rm src/main.ts && cd docs && ls
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: cd src; rm main.ts; cd OUT
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: cd src && touch new.ts && cd ../docs && touch new.md
             expected: denied on src/new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: rm src/main.ts (newline) cd OUT
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: rm src/main.ts; cd "$HOME"
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: rm src/main.ts; cd -
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: rm src/main.ts; cd
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-1: rm src/main.ts; cd ~/x
             expected: denied on src/main.ts
             actual:   allowed
      HARNESS-174 AC-2: a write between a cd away and a cd back is judged where it is written
        FAIL HARNESS-174 AC-2: cd OUT && touch fns.sh; cd ROOT && git status
             expected: allowed
             actual:   denied on fns.sh
        FAIL HARNESS-174 AC-2: cd OUT && rm -rf src; cd ROOT/src
             expected: allowed
             actual:   denied on src/src
        FAIL HARNESS-174 AC-2: cd ROOT/docs; touch x.conf; cd ROOT; git status
             expected: allowed
             actual:   denied on x.conf
        FAIL HARNESS-174 AC-2: cd docs && touch x.conf && cd .. && git status
             expected: allowed
             actual:   denied on x.conf
        FAIL HARNESS-174 AC-2: rm main.ts; cd .. (cwd ROOT/src)
             expected: denied on src/main.ts
             actual:   denied on main.ts
      HARNESS-174 AC-3: a cd inside ( ) or $( ) ends with it
        FAIL HARNESS-174 AC-3: ( cd OUT; ls ); rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-3: x=$(cd OUT && pwd); rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-3: ( cd "$HOME"; ls ); rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-3: ( cd OUT; ls ) > src/out.ts
             expected: denied on src/out.ts
             actual:   allowed
        FAIL HARNESS-174 AC-3: cd src && ( cd ../docs && touch new.md ) && rm main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-3: ( cd docs ); touch new.ts
             expected: denied on new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-3 (C-2): cd OUT > src/out.ts
             expected: denied on src/out.ts
             actual:   allowed
      HARNESS-174 AC-4: a cd the guard cannot follow hides only what comes after it, and says so
        FAIL HARNESS-174 AC-4: rm src/main.ts; cd -; rm src/lib/layer-imports.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-4: cd "$TMPDIR" && rm -rf src: allowed, and the log names each target skipped: src
             expected: exit 0
             stdout []
             stderr [], log [declined T-1 in RED: unaccountable directory for src
             ]
             actual:   exit 0
             stdout []
             stderr [], log []
        FAIL HARNESS-174 AC-4: cd - && rm src/a.ts src/b.ts: allowed, and the log names each target skipped: src/a.ts src/b.ts
             expected: exit 0
             stdout []
             stderr [], log [declined T-1 in RED: unaccountable directory for src/a.ts
             declined T-1 in RED: unaccountable directory for src/b.ts
             ]
             actual:   exit 0
             stdout []
             stderr [], log []
        FAIL HARNESS-174 AC-4 (C-2): cd -; cd ROOT/src; rm main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-4: cd -; cd src; rm main.ts: allowed, and the log names each target skipped: main.ts
             expected: exit 0
             stdout []
             stderr [], log [declined T-1 in RED: unaccountable directory for main.ts
             ]
             actual:   exit 0
             stdout []
             stderr [], log []
      HARNESS-174 AC-5: the word cd changes the directory only where the shell would run it
        FAIL HARNESS-174 AC-5: echo cd OUT; rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5: grep -n cd OUT/x; rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5: cat > docs/x.md <<EOF (newline) cd (newline) EOF (newline) rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5: cd OUT && \ (newline) cd ROOT && rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
      HARNESS-174 AC-6: the session id is read from the first 4096 characters of the input
        FAIL HARNESS-174 AC-6: 512 KB with no tool_input key costs at most 3 times the CPU of the same bytes with it
             expected: at most 3 times
             actual:   more than 3 times: 6483 ms without the key, 748 ms with it
        FAIL HARNESS-174 AC-6: an id after a field of 4096 characters leaves no stamp
             expected:
             actual:   guard-alive/h174-late
        FAIL HARNESS-174 AC-6: an id whose closing quote is character 4097 leaves no file of any name
             expected:
             actual:   guard-alive/h174-cut
    phase-guard: 499 passed, 33 failed
      HARNESS-174 AC-8  a command that changes directory costs a bounded number of processes
        FAIL HARNESS-174 AC-8: rm src/main.ts; cd docs: denies src/main.ts
             expected to contain: path:     src/main.ts\n  category:
             actual:
        FAIL HARNESS-174 AC-8: rm src/main.ts; cd docs, cwd in the input: denies src/main.ts
             expected to contain: path:     src/main.ts\n  category:
             actual:
        FAIL HARNESS-174 AC-8: ( cd docs && echo a > notes.md ); rm src/main.ts: denies src/main.ts
             expected to contain: path:     src/main.ts\n  category:
             actual:
        FAIL HARNESS-174 AC-8: ( cd docs && echo a > notes.md ); rm src/main.ts, cwd in the input: denies src/main.ts
             expected to contain: path:     src/main.ts\n  category:
             actual:
    spawns: 207 passed, 4 failed

- AC-1, AC-3: "allowed" where the write lands in frozen source, because the
  one directory is the one the command ends in.
- AC-2: refused on a path the command never writes, for the same reason.
- AC-4: the log is empty where a target was skipped.
- AC-5: the word `cd` as an argument, or as data, moved the directory.
- AC-6: the ratio, and two ids found outside the head.
- AC-8: two of the five commands are allowed today, so their denial fails, in
  both input shapes. The ceilings themselves hold today.

**3. Files touched.** `.claude/tests/phase-guard.test.sh` (AC-1 to AC-6, 52
assertions), `.claude/tests/spawns.test.sh` (AC-8, 40),
`.claude/tests/floors.conf` and `floors.test.sh` (532 and 211), this story.
`_lib.sh`, `_spawns.sh`, `guard-equiv`, the payloads and the golden are not
touched, and the diff of the two suites removes no line except where the
`floors` table and conf change their two numbers.

**4. What the tests pin, and what they leave to you.** They call no function
of `lib.sh`; everything goes through the hook.

- Pinned: the verdict; the `path:` line, whole; status 0 and an empty stderr
  on every row; an empty log on an "allowed" row; the log line
  `declined T-1 in RED: unaccountable directory for <target>`, whole, one per
  skipped target and in the order the targets are judged (`sort -u` within a
  piece); 4096 to the character (a closing quote at 4096 leaves the stamp, at
  4097 no file); the five ceilings.
- Pinned by the deferred verifications, not by a test: C-3's two marked lines
  of `lib.sh`, spelled as C-3 has them. `mutate.sh` finds them by comment.
- Free: the name `command_segments`, its record format, whether it is awk or
  bash, whether pieces are merged, the helper names, and how the guard's loop
  is laid out.

**5. Passed on arrival, and what earns each.** 19 in `phase-guard`, 36 in
`spawns`. RED built a candidate of the two hooks in a clone outside the tree
and broke it on purpose; each mutant below ran against the new blocks only.
All 92 new assertions pass on the candidate. The mutants of the shipped code
are DV-1 and DV-3, which are GATES'. RED does not claim them.

| Mutant of the candidate | Arrival-green assertions it turned red |
|---|---|
| no `cd` is recognised (DV-3's expression) | AC-1 control 2; AC-3 controls, all 4; the `case` row; AC-5 controls, all 6; the denials of AC-8 rows 1, 2 and 5 |
| the directory is always unknown | AC-1 control 1; AC-4 control; AC-8, every "leaves the decline log empty" |
| only the first `cd` is applied | AC-2 controls, both |
| a `)` with no `(` open resets the directory | the `case` row, alone |
| absolute targets are skipped too while the directory is unknown | AC-4, `cd - && rm ROOT/src/main.ts`, alone |
| `until` left out of the word list | AC-5's word-list row, alone |
| head of 10 characters | AC-6, the two stamps; the id that just fits |
| head of 4095 characters | AC-6, the id that just fits, alone |
| no piece is judged | AC-8, every "reached classify"; every denial |
| 18 extra processes per parsed piece | AC-8, all ten ceilings (27, 27, 27, 49, 49) |

Mutants ran against the first candidate and 51 of the 52 `phase-guard`
assertions; the backslash-newline row was added after, with its own mutant on
the second candidate.

Red on arrival, checked the same way: DV-1's expression turned red all nine
AC-1 rows, all five AC-2 rows, `cd OUT > src/out.ts`, AC-4's first row, its
control, and AC-8's third row. Leaving out the closing-quote test turned red
the cut-off id alone; leaving out heredoc bodies the heredoc row alone;
leaving out `\010` the backslash-newline row alone.

DV-3 does not reach AC-1's first control, AC-2's two controls or AC-4's
control: rows 2 and 3 of the table do, on the candidate only.

**6. Expected value of each negative control.** Measured on today's guard and
on the candidate. GREEN confirms them on the shipped code.

| Control | Limit | Today | Candidate |
|---|---|---|---|
| CPU, N over W at 512 KB, Windows | 3 | 7.2 to 9.5 (4 runs) | 0.96 to 1.07 (10 pairs, other suites running) |
| the same, Linux (bash 5.2, WSL) | 3 | 42 to 49 (8 pairs) | 1.00 to 1.16 (8 pairs) |
| id closing at character 4096 | leaves its stamp | yes | yes |
| id closing at 4097; id after 4096 letters | no file | a stamp each | none |
| `cd src && echo x > main.ts` | 16 | 13 | 9 |
| `cd src && cd ../docs && cd ../src && rm main.ts` | 18 | 15 | 9 |
| `rm src/main.ts; cd docs` | 16 | 11, allowed | 9 |
| `( cd docs && echo a > notes.md ); rm src/main.ts` | 26 | 12, allowed | 13 |
| `cd docs && echo a > notes.md; cd ../src && touch new.ts` | 26 | 14 | 13 |
| `echo hi > docs/x.md`; `echo hi > src/main.ts`; the variable `sed` | 10; 12; 17 | 10; 12; 17 | 6; 8; 13 |

Counts are the same with and without `cwd`, and the candidate's are the same
on Linux. 3 times is safe on both hosts. The ceilings are met with room: they
do not notice a guard that parses every piece (12, 18, 9, 16, 16), which is also
what these commands cost with `HARNESS_GUARD_NO_FASTPATH=1`: the second is then
exactly at its ceiling. A tighter
number is the product owner's to set.

**7. C-7's lists, checked again on this tree.** `command_cwd` has one caller,
`phase-guard.sh:337`, and two labels, `spawns.test.sh:392` and `:394`. The
pinned `cd` commands are the ones listed. The 16 suites that read
`hooks/lib.sh` are the 16 listed. `sigpipe`'s twelve addresses are all under
`scripts/`. The decline log is also named in `.claude/harness/rules.md` and
`.claude/tests/rules-corpus.txt`, by file name only.

**8. What the candidate taught.** It confirmed what the plan had only read:
every "denied on" answer; all 480 older `phase-guard` assertions, the 171 of
`spawns` (after the C-3 correction below), `lib`, and
`guard-equiv` with the golden unedited, fast path on and off; and
`write_candidates` giving the same targets for the pieces as for the whole
(18 harmless commands, 55 pieces, no difference). The new blocks also pass on
Linux (bash 5.2), with gawk and with mawk. It refuted three things,
each now an amendment above: the piece test has to be off under
`HARNESS_GUARD_NO_FASTPATH=1` (C-3), heredoc bodies are not wholly data
today, and a backslash-newline hides a `cd` (C-2). Traps:

- **Time.** C-3's last amendment. A 250 KB heredoc went from 1.3 s to 5.6 s
  in the first version. A command with no `cd` needs no scan and no pipe.
- **A redirect on the `cd` itself**, in all its spellings: `cd X 2>/dev/null`,
  `cd 2>/dev/null X` (today's guard reads `2` as the directory), `2>&1`,
  `&>`, `>|`. The `&` and `|` in them end no command.
- **After `f()` the next word is in command position**, or the `cd` in
  `f() { cd X; }` stops counting and a stated "unchanged" row moves.
- **A `$( )` in the middle of a word or of a `cd`'s argument**: save and put
  back the word, the position and the pending `cd`, not only the directory.
- **`write_candidates` splits at `(` and `)` already**, so
  `touch $(cd a; ls) src/main.ts` loses its last operand today and still
  does. Not this story's.
- **No record at all reads as "nothing to judge"**, which allows. If the
  function's awk cannot run, the guard fails open, as the masker's does now.
- `st[0]` unset under `set -u` ends the hook with status 1, which the client
  reads as a refusal of every call.

**9. Declined.** DV-1, DV-2 and DV-3 are GATES'. DV-1's and DV-3's
expressions were tried on RED's candidate and did what the block says; that
is not the shipped code, and DV-2 was not run at all.

### Return to RED, 2026-12-25

Written by the RED dispatch, resolved to `claude-opus-5-6`. It adds
assertions only; no existing one is edited or removed, and no hook is
touched.

**The command**, as before:

    bash scripts/attest.sh -- bash scripts/selftest.sh phase-guard spawns lib floors

The runs this describes, both on tree `ec102b2f7bad`:

    bash scripts/selftest.sh phase-guard spawns lib floors
    exit:     1, duration 291s
    last:     1 of 4 harness suite(s) FAILED.
    log:      .claude/state/attest-logs/20261225T013636Z.1352.log
    floors: 9 passed, 0 failed
    lib: 356 passed, 0 failed
    phase-guard: 538 passed, 6 failed
    spawns: 211 passed, 0 failed

    bash scripts/gates.sh --fast
    exit:     0
    last:     All required gates passed (0 ran, 5 unconfigured, 0 known).
    log:      .claude/state/attest-logs/20261225T014127Z.24219.log

The second shows nothing: no gate is configured here.

**What is red, and why.** Six assertions, all titled `HARNESS-174 AC-5
(AM-1)`, all in `phase-guard`; the output is under `## Regressions`, R-3.
In the first five the guard does not see the second `cd`, so it judges
`new.ts` in `docs`, where it is allowed. In the sixth it does not see the only
`cd`, so it judges `src/main.ts` in the root and refuses it. The suite also
reports itself below its floor until these pass.

**What was added**: 12 assertions, floor 532 to 544. AC-5's seven rows; R-1's
premise and two rows; R-2's two rows. `guard-equiv` runs them again without
the fast path; the slice below holds that way too, on both hosts.

**Expected values of the new controls.** Each was measured on the shipped
guard and on the candidate, with the same answer. GREEN confirms them on the
changed one.

| Control | Expected | Under its mutation |
|---|---|---|
| R-1 premise | `found` (`C.UTF-8` on Git Bash and on Ubuntu) | `none of: ...` where no listed locale works |
| R-1 row 1 | allowed | denied on `a.ts` |
| R-1 row 2 | denied on `src/b.ts` | denied on `a.ts` |
| R-2, `echo trm` | allowed, log empty | one false no-candidate line |
| R-2, `rm -rf` | allowed, exactly one no-candidate line | log empty |
| AC-5 row 14, `command -v cd docs` | denied on `src/main.ts` | allowed |

**What the candidate taught.** These two lines of `_SEG_AWK` turn all seven
rows green, with nothing else in the slice moving. They are one way, not the
required one:

    if (w ~ /^[A-Za-z_][A-Za-z0-9_]*(\[.*\])?[+]?=/ || index(PREFIX, " " w " ") > 0) return
    PREFIX = " builtin command eval -p -- time ! if then else elif while until do { "

- **Portability.** The slice passes on that candidate with gawk on Git Bash,
  and on Ubuntu 24.04 (bash 5.2) with gawk and with mawk 1.3.4. The escaped
  brackets are safe in both. macOS and bash 3.2 were not run.
- **`.*` and not `[^]]*` between the brackets**, so that `a[b[0]]=1 cd` is
  read too. `a["x y"]=1` and `a[$i]+=1` are read as well: a quoted space is
  masked.
- **A raw space in the subscript is not read**: `a[i + 1]=1 cd src` reaches
  `word()` as three words, and the `cd` is missed. AM-1's `NAME[...]=value`
  can be read as covering it. No row pins it; the two lines above do not do
  it. Whether to is a question for the orchestrator, not settled here.
- **The option words are passed over anywhere in front of a command**, not
  only after `command`, `builtin` and `time`, which is how AC-5 words it.
  `command -p -v cd` and `command -pv cd` stay lookups.
- **`cd -- src`** is unchanged: the directory is unknown after it.
- **Finding 2 (the slow line)** is GREEN's and was not tried here. It is in
  the same awk program.

**Files touched**: `.claude/tests/phase-guard.test.sh`,
`.claude/tests/floors.conf`, `.claude/tests/floors.test.sh`, and this story
(`## Test plan`, this sub-section, `## Regressions`).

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


Return to RED from GATES, 2026-12-25, routed by the diff review's round 1.
No existing assertion is wrong or changes; assertions are missing.

### R-1 (non-ASCII text in front of a `cd`)

- **Adjudicated R-1:** `fable` (resolved claude-fable-5-2), 2026-12-25, diff review round 1, finding 3

Nothing fails when `command_segments` loses its `LC_ALL=C` switch: under a
UTF-8 locale every cut after a non-ASCII character is then misplaced, and
the suite stays at 532 passed. It is to assert finding 3's two rows, with
the guard run under a UTF-8 locale. Earned by finding 3's mutation, in a
copy outside the tree.

Written 2026-12-25 (RED), three assertions in the block `HARNESS-174 R-1`:
the two rows, and a premise in front of them. The guard runs through a
wrapper that sets `LC_ALL`, so the suite's own shell keeps its locale. The
locale is the first of `C.UTF-8`, `C.utf8`, `en_US.UTF-8`, `en_US.utf8` in
which bash counts e-acute as one character and prints no warning. A host with
none fails the premise; nothing is skipped. All three pass on arrival.

What earns the rows, in a clone outside the tree, against the slice of the
suite that runs the `HARNESS-174` blocks AC-1 to AC-5, R-1 and R-2 (59
assertions: 53 passed, 6 failed before any mutation, the six of R-3). The
address keeps the expression to the one line inside `command_segments`.

    === mutate: .claude/hooks/lib.sh (1 line(s) changed by /^command_segments()/,/^}/s/^  LC_ALL=C$/  :/) ===
      1279 -   LC_ALL=C
      1279 +   :
        FAIL HARNESS-174 R-1: echo "ééééééééééééé"; cd docs; touch a.ts
             expected: allowed
             actual:   denied on a.ts
        FAIL HARNESS-174 R-1: echo "ééééééééééééé"; cd docs; touch a.ts; cd ../src; touch b.ts
             expected: denied on src/b.ts
             actual:   denied on a.ts
    phase-guard slice: 51 passed, 8 failed
    === mutate: command exited 1; restored (verified byte-for-byte)

The same two rows, and no others, go red for that mutation on Linux (bash
5.2, `C.UTF-8`), on R-3's candidate: `57 passed, 2 failed`. The premise, in a
copy of the slice whose list holds only `xx_YY.UTF-8` and `C`:

        FAIL HARNESS-174 R-1 premise: this host has a UTF-8 locale in which bash counts characters
             expected: found
             actual:   none of: xx_YY.UTF-8 C
    phase-guard slice: 58 passed, 1 failed

### R-2 (the second verdict question)

- **Adjudicated R-2:** `fable` (resolved claude-fable-5-2), 2026-12-25, diff review round 1, finding 4

Nothing fails when the guard stops asking for the verdict again without the
marks: `cd docs; echo trm; cd ..` then leaves a false `no-candidate` line.
It is to assert finding 4's two rows. The first is earned by finding 4's
mutation, in a copy outside the tree.

Written 2026-12-25 (RED), two assertions in the block `HARNESS-174 R-2`. Both
pass on arrival. Each has its own mutation, same clone and same slice, and
each mutation turns red that row and nothing else besides R-3's six. The
second is the call to `no_candidate` replaced by `:`, the cheapest that
reaches it.

    === mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/^        VERDICT="\$(write_candidates "\$MASKED")".*$/        :/) ===
      335 -         VERDICT="$(write_candidates "$MASKED")"; VERDICT=${VERDICT%%$'\n'*}
      335 +         :
        FAIL HARNESS-174 R-2: cd docs; echo trm; cd ..
             expected: allowed
             actual:   exit 0
             stdout []
             stderr [], log [declined T-1 in RED: no-candidate write command: cd docs; echo trm; cd ..
             ]
    phase-guard slice: 52 passed, 7 failed
    === mutate: command exited 1; restored (verified byte-for-byte)

    === mutate: .claude/hooks/phase-guard.sh (1 line(s) changed by s/^      \[ "\$VERDICT" = "W" \] && no_candidate "\$CMD"$/      :/) ===
      337 -       [ "$VERDICT" = "W" ] && no_candidate "$CMD"
      337 +       :
        FAIL HARNESS-174 R-2: cd docs; rm -rf; cd ..: allowed, and the log is the one no-candidate line
             expected: exit 0
             stdout []
             stderr [], log [declined T-1 in RED: no-candidate write command: cd docs; rm -rf; cd ..
             ]
             actual:   exit 0
             stdout []
             stderr [], log []
    phase-guard slice: 52 passed, 7 failed
    === mutate: command exited 1; restored (verified byte-for-byte)

### R-3 (AM-1's rows)

- **Adjudicated R-3:** `fable` (resolved claude-fable-5-2), 2026-12-25, diff review round 1, finding 1

AC-5's seven new rows. The first six fail on the guard at `c8fdbea`, an
ordinary red. The seventh passes on arrival: it is earned by the guard that
passes over every option word, in a copy outside the tree.

Written 2026-12-25 (RED), seven rows at the end of the block `HARNESS-174
AC-5`. The ordinary red of the first six, on the shipped guard:

        FAIL HARNESS-174 AC-5 (AM-1): cd docs; eval cd ../src; touch new.ts
             expected: denied on src/new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5 (AM-1): cd docs; command -p cd ../src; touch new.ts
             expected: denied on src/new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5 (AM-1): cd docs; time -p cd ../src; touch new.ts
             expected: denied on src/new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5 (AM-1): cd docs; builtin -- cd ../src; touch new.ts
             expected: denied on src/new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5 (AM-1): cd docs; a[0]=1 cd ../src; touch new.ts
             expected: denied on src/new.ts
             actual:   allowed
        FAIL HARNESS-174 AC-5 (AM-1): eval cd OUT; rm src/main.ts
             expected: allowed
             actual:   denied on src/main.ts
    phase-guard: 538 passed, 6 failed

What earns the seventh. A candidate of AM-1 in a second clone, two lines of
`_SEG_AWK`, turns the slice green (`59 passed, 0 failed`). Widened to pass
over any word that begins with `-`, it fails the seventh row and no other:

    === mutate: .claude/hooks/lib.sh (1 line(s) changed by s/^      if (first) {$/      if (first) { if (w ~ \/^-\/) return/) ===
      1146 -       if (first) {
      1146 +       if (first) { if (w ~ /^-/) return
        FAIL HARNESS-174 AC-5 (AM-1) control: command -v cd docs; rm src/main.ts
             expected: denied on src/main.ts
             actual:   allowed
    phase-guard slice: 58 passed, 1 failed
    === mutate: command exited 1; restored (verified byte-for-byte)

Not taken from the review: finding 5 (Nice to have), a limit C-2 states, now
corrected there; finding 6 (Nice to have), two labels of existing
assertions, which AC-7 says are not edited in this story.

Carried to GREEN: round 1, findings 2

## Diff review

### Round 1 (2026-12-25)

Reviewer: `lead-po` on the DIFF-REVIEW row, resolved to `claude-fable-5-2` (Fable 5.2). No override was visible to me.

What this change does: The phase guard used to judge every relative write in one directory, the one the command's last `cd` leaves. It now cuts the command where the directory changes (`command_segments`, an awk scan of the masked text), marks each piece, parses once, and judges each target in its own piece's directory. It also reads the session id from the first 4096 characters only.

Nothing has to be fixed before this ships. I found four things worth fixing and two small ones. Finding 1 is the only family where the old guard refused correctly and the new one allows, outside a limit the contract already states (finding 5).

How I checked: old hooks (`1c78049`) and new hooks (`c8fdbea`) extracted with `git archive` into the scratchpad, about 190 command shapes run through both on a `make_fixture` tree in RED outside the repository. In the pasted results, "old" and "new" are the two guards unless a header says otherwise.

**Should fix:**

1. **A `cd` run through `eval`, `command -p`, `time -p` or after `NAME[i]=v` is no longer seen** (`.claude/hooks/lib.sh:1147`, `:1188`, `_SEG_AWK`)
   - **What this is:** The list of words that may stand before `cd` and still leave it a command. It is AC-5's list, word for word.
   - **Problem:** Bash runs all four forms in the current shell, so the directory really changes, and the guard keeps judging in the old one. Measured, fixture in RED, cwd the root:

         cd docs; eval cd ..; touch main.ts                    old: DENY(main.ts)      new: allow
         cd docs; command -p cd ..; touch main.ts              old: DENY(main.ts)      new: allow
         cd docs; time -p cd ..; touch main.ts                 old: DENY(main.ts)      new: allow
         cd docs; a[0]=1 cd ..; touch main.ts                  old: DENY(main.ts)      new: allow
         cd docs && touch a.md && eval cd .. && rm src/main.ts old: DENY(src/main.ts)  new: allow
         eval cd OUT; touch src/main.ts                        old: allow              new: DENY(src/main.ts)

     The story's notes record only the last direction ("errs towards a refusal"). The first five go the other way.
   - **Fix:** Put AC-5 to the user: add `eval` to the word list, skip option words after `command`, `builtin` and `time`, and accept `NAME[...]=`. That is two lines in `.claude/hooks/lib.sh` and rows in `.claude/tests/phase-guard.test.sh`. AC-5 says "anywhere else it is an argument", so nobody can make this change without an amendment.
   - **If we skip it:** A write to frozen source after one of these four forms passes the lock where release 183 refused it. The shapes are rare, which is why this is not a must-fix.
   - **Route:** AMEND

2. **The new scan slows sharply on one very long line** (`.claude/hooks/lib.sh:1202`, also `:1207`, `:1208`, `:1221`)
   - **What this is:** The awk loop that walks each line of the masked command word by word, reading the separator with `substr($0, p, 1)`.
   - **Problem:** On gawk 5.4.1 that read costs time in proportion to the line's length, once per word. Measured on `echo line N of some text ...;` repeated on one line, then ` cd src; touch a.ts`:

         111 KB, one line     segment scan 225 ms
         447 KB, one line     segment scan 12715 ms
         1.13 MB, one line    segment scan 69576 ms   whole guard: old 4440 ms, new 73475 ms
         1.13 MB, 20000 lines segment scan 523 ms

     Isolated on the 447 KB line: `split` plus `substr($0,p,1)` 10125 ms; the same with `s = $0` once and `substr(s,p,1)` 101 ms. The hook's limit is 15 s and it blocks. Times are upper bounds on a loaded host; the old-to-new ratio was taken back to back.
   - **Fix:** In `.claude/hooks/lib.sh`, copy `$0` to a variable at the top of the main rule and use it in the four `substr` calls. No behaviour changes.
   - **If we skip it:** A command with about 450 KB of unquoted words on one logical line that also holds `cd` times out and is refused. A backslash-continued line counts as one line. Ordinary commands and large heredocs are unaffected (300 KB heredoc then a `cd`: old 1.8 s, new 1.8 s).
   - **Route:** GATES

3. **No test has a non-ASCII byte in front of a `cd`** (`.claude/hooks/lib.sh:1276-1285`)
   - **What this is:** The guard switches to `LC_ALL=C` while it slices the command, because awk reports byte offsets and bash would otherwise count characters.
   - **Problem:** Nothing fails if that switch is removed. With line 1279 replaced by `:` in a scratch copy and the guard run under `LC_ALL=C.UTF-8`:

         echo "ééééééééééééé"; cd docs; touch a.ts                       new: allow              mutant: DENY(a.ts)
         echo "ééééééééééééé"; cd docs; touch a.ts; cd ../src; touch b.ts  new: DENY(src/b.ts)   mutant: DENY(a.ts)

     With no locale set, as on this host, bash counts bytes anyway and the mutant is invisible. The `phase-guard` suite on a clone carrying this mutation and finding 4's: `532 passed, 0 failed`.
   - **Fix:** Add the two rows above to `.claude/tests/phase-guard.test.sh`, with the guard run under a UTF-8 locale. Earn them with `s/^  LC_ALL=C$/  :/` on line 1279 of a clone's `lib.sh`.
   - **If we skip it:** A later edit that loses the switch misplaces every cut after a non-ASCII character, on any machine with a UTF-8 locale, and the suite stays green.
   - **Route:** RED

4. **Nothing pins the second verdict question for a command with more than one piece** (`.claude/hooks/phase-guard.sh:333-336`)
   - **What this is:** The mark lines are `touch` commands, so with marks every command looks like a write. When no target is found, the guard asks again without the marks before logging "no-candidate write command".
   - **Problem:** With line 335 replaced by `:` in a scratch copy:

         cd docs; echo trm; cd ..                       new: allow, log empty   mutant: allow, LOG{no-candidate write command: cd docs; echo trm; cd ..}
         cd docs && git commit -m "confirm it" && cd .. new: allow, log empty   mutant: allow, LOG{no-candidate write command: ...}
         cd docs; rm -rf; cd ..                         both: allow, one no-candidate line

     The suite stayed at `532 passed, 0 failed` (same run as finding 3). Every "allowed" row of this story has a real target, so none reaches this branch.
   - **Fix:** Two rows in `.claude/tests/phase-guard.test.sh`: `cd docs; echo trm; cd ..` allowed with the log empty, and `cd docs; rm -rf; cd ..` allowed with exactly the one no-candidate line. Earn the first with the mutation above.
   - **If we skip it:** A later edit can make every multi-`cd` command that holds `rm`, `cp`, `mv`, `tee` or `touch` as a substring write a false line to the decline log, which is the record people read to find a bypass.
   - **Route:** RED

**Nice to have:**

5. **A `case` pattern inside a subshell that has changed directory** (`.claude/hooks/lib.sh`, `close_paren` in `_SEG_AWK`)
   - **What this is:** The `)` of a case pattern closes the open `(` early. Contract C-2 states this as a limit and says its example "stays allowed, as today".
   - **Problem:** In the other direction it is not as today:

         cd docs; ( cd ../src; case a in a) touch x.ts;; esac )     old: DENY(src/x.ts)  new: allow
         cd docs; x=$(cd ../src; case a in a) touch x.ts;; esac)    old: DENY(src/x.ts)  new: allow

   - **Fix:** A row for it in `.claude/tests/phase-guard.test.sh`, then count `case` to `esac` in `_SEG_AWK` (`.claude/hooks/lib.sh`) so a pattern's `)` closes nothing. Or leave it and correct C-2's "as today".
   - **If we skip it:** A rare shape passes the lock where it was refused. The contract already accepts the limit.
   - **Route:** RED

6. **Two test labels still name the removed function** (`.claude/tests/spawns.test.sh:392`, `:394`)
   - **What this is:** Assertion labels reading `command_cwd strips a ... cd target`.
   - **Problem:** `command_cwd` no longer exists; a failure would print a name nobody can grep for in the hooks.
   - **Fix:** Rename the two labels in `.claude/tests/spawns.test.sh` to `command_segments`.
   - **If we skip it:** A confusing label, nothing else.
   - **Route:** RED

**The eight questions**

1. **Marks in the text: sound.** Every cut is at `;`, `|`, `&`, `)` or a newline, right after a `cd` command or at a subshell's close. All of those already end an operand list in `write_candidates` and cannot sit between `>` and its target. Checked through heredocs (seven opener spellings, opener on the `cd` line, body holding `cd`), comments holding `(`, `)` and `cd`, `case` patterns, array assignments, `[[ ]]`, `(( ))`, `$(( ))`, process substitution, `>&`, `&>`, `>|`, `|&`: no wrong answer from the marks. Byte offsets held with é, CJK, CR LF line ends and invalid UTF-8, with `LC_ALL` unset, `C`, `C.UTF-8` and `en_US.UTF-8`. The restore handles set, set-empty and unset by reading. Exported-then-restored was not run.
2. **Raw byte 035: sound.** Reproduced: `cd docs; touch <035>7 src/main.ts` as a raw byte gives status 1 and `__lib_seg_known[SEG]: unbound variable`. Sent as `\u001d` it is status 0 and silent, because `json_get_string` turns any `\u` escape into a space. The hook's stdin is the only way in, and a JSON writer must escape that byte.
3. **`eval cd` and `command -p cd`: a finding.** It goes both ways, not only towards refusal. Finding 1.
4. **`cd ROOT/../sibling`: right by HARNESS-035.** With the sibling worktree in RED, `cd ROOT/../sib && touch src/a.ts` is old allow, new DENY(src/a.ts). `cd ../sib` and `cd ROOT-sib` were already denied by both. Sibling idle, or a plain directory: allowed by both.
5. **Old refused correctly, new allows:** finding 1 and finding 5, nothing else. The other old-deny, new-allow rows are the old guard being wrong: `echo a >&2 cd ..`, a `cd` inside `<( )` or `$( )`, `exec cd`, `coproc cd`, and `cd /; touch x; cd ROOT`.
6. **Exit status, stderr, time:** no status other than 0 across all shapes, apart from the raw byte in 2, and no new stderr. Invalid UTF-8 under a UTF-8 locale prints the same two gawk warnings from both guards, status 0. The one slowdown is finding 2. The new guard was faster on 200 × `cd OUT; touch b; cd ROOT` (old 39 to 44 s, new 4.2 to 4.6 s) and slower on 4000 `cd`s with no write (old 0.5 s, new 2.2 s).
7. **The log line and the judge-once shortcut: sound.** The shortcut applies only in a known directory, keyed on directory plus the whole candidate, so it cannot hide a denial. An unknown directory always logs: 200 skipped targets gave 200 lines. An absolute target after an unfollowable `cd` is still judged.
8. **Tests and comments:** each AC-1 to AC-5 row asserts the whole answer and the `path:` line exactly, and the "allowed" rows require an empty log. The gaps are findings 3 and 4, the stale labels finding 6. One comment is slightly off: `lib.sh:1290` says `_seg_cd` uses no subshell unless the root is spelled another way, but any `cd` to a directory outside the root goes through `$(to_rel ...)`.

Not checked: Linux, macOS and bash 3.2; `guard-equiv` and `spawns` under the two mutations (only `phase-guard` was run); AC-6's CPU ratio, which I did not re-measure on a loaded host; whether the client can ever send a raw control byte.

Left behind, all outside the worktree: my scripts and the two mutated hook copies in `C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h174rev` (`cmp.sh` plus `b1.sh` to `b9.sh` rerun the comparisons, `suite-mut.log` is the mutated suite run). The `/tmp` fixtures and the scratch clone are removed. The worktree is clean at `c8fdbea`; no auto-mode denial occurred.

Verdict: Ship.

### Round 2 (review of the fix `c8fdbea..af26c60`)

Reviewer: `lead-po` on the DIFF-REVIEW row, resolved to `claude-fable-5-2` (Fable 5.2). No override was visible to me.

What this change does: The fix adds `eval`, `-p` and `--` to the words that may stand before `cd`, and accepts `NAME[...]=value` as an assignment in front of it (AM-1). It makes the scan read a copy of the line, so one very long line no longer slows it. It adds 12 assertions: 7 rows for AM-1, 3 for non-ASCII text in front of a `cd`, 2 for the second verdict question.

Nothing has to be fixed before this ships. Findings 1 to 4 of round 1 are fixed as described. I found three small things, all Nice to have, all in shapes that are rare or not valid shell.

How I checked: the hooks at `1c78049`, `c8fdbea` and `af26c60` taken with `git archive` into one scratch directory, 104 command shapes of my own through all three on a `make_fixture` tree in RED, on Git Bash (gawk 5.4.1). The AM-1 rows, the R-1 rows and ten probes were run again on Linux (WSL Ubuntu 24.04, bash 5.2.21) under gawk and under mawk 1.3.4.

**Nice to have:**

1. **`eval cd DIR \; write`: the write is judged in the directory before the `cd`** (`.claude/hooks/lib.sh`, `word()` and `endcmd()` in `_SEG_AWK`)
   - **What this is:** `eval` joins its words and runs them as a new command, so an escaped `\;` or `\&\&` becomes a real separator. The scan takes everything after `eval cd DIR` as arguments of one command.
   - **Problem:** The `cd` is applied only at the end of the `eval`, so a write inside it is judged where the shell was before. Measured, fixture in RED, cwd the root:

         cd docs; eval cd ../src \; touch new.ts     1c78049: DENY(src/new.ts)   c8fdbea: allow   af26c60: allow
         eval cd docs \&\& touch new.ts              1c78049: allow              c8fdbea: DENY(new.ts)   af26c60: DENY(new.ts)

     The first is the only shape I found, besides finding 2, that `1c78049` refused correctly and `af26c60` allows outside C-2's stated limits. Bash writes `src/new.ts` there.
   - **Fix:** State it as a limit in C-2, in `docs/backlog/stories/HARNESS-174.md`, beside the `eval "cd X"` note. Or add a row in `.claude/tests/phase-guard.test.sh` and, in `.claude/hooks/lib.sh`, make a `cd` reached through `eval` that has a second argument word one nobody can follow (`?`).
   - **If we skip it:** A write to frozen source passes the lock in a shape that is very rare. AM-1 already leaves `eval "cd X"` as data; this is the same family spelled with a backslash.
   - **Route:** RED

2. **`a[$(...)]=v cd DIR` is not read as an assignment** (`.claude/hooks/lib.sh:1147`)
   - **What this is:** The new pattern for `NAME[...]=`. The scan splits words at `(`, so a subscript holding `$( )` reaches it as `a[$`, with no `=`.
   - **Problem:** That word is taken as the command, and the `cd` after it is missed:

         cd docs; a[$(echo 1)]=1 cd ../src; touch new.ts    1c78049: DENY(src/new.ts)   c8fdbea: allow   af26c60: allow
         cd docs; a[i + 1]=1 cd ../src; touch new.ts        1c78049: DENY(src/new.ts)   c8fdbea: allow   af26c60: allow

     The second is C-2's stated limit. The first is not stated; C-2 names only a raw space.
   - **Fix:** Widen C-2's note in `docs/backlog/stories/HARNESS-174.md` to "a raw space or a `$( )`". A code fix would need a row in `.claude/tests/phase-guard.test.sh` first and is not worth it.
   - **If we skip it:** The contract's list of what is read is one case short. Nothing else.
   - **Route:** RED

3. **`-p` and `--` are passed over at the start of any command, not only after `command`, `builtin`, `time` or `eval`** (`.claude/hooks/lib.sh:1190`, AC-5)
   - **What this is:** The two option words are in the same list as `builtin` and `if`, so a command that begins with one is read as if the next word were its command. AC-5 as amended says exactly this.
   - **Problem:** A line that begins `-p cd DIR` or `-- cd DIR` is not valid shell (bash prints `command not found` and moves nowhere), and the guard now takes it as a `cd`. `c8fdbea` judged these right; `1c78049` did not either:

         -p cd OUT; rm src/main.ts                    1c78049: allow   c8fdbea: DENY(src/main.ts)   af26c60: allow
         builtin -p cd OUT; rm src/main.ts            1c78049: allow   c8fdbea: DENY(src/main.ts)   af26c60: allow
         git add(newline)  -- cd OUT; rm src/main.ts  1c78049: allow   c8fdbea: DENY(src/main.ts)   af26c60: allow

     With the backslash present (`git add \`, newline, `-- cd OUT; rm src/main.ts`) all is right: `af26c60` denies on `src/main.ts`.
   - **Fix:** Pass `-p` and `--` over only when the word before them was `command`, `builtin`, `time` or `eval`: one flag in `word()` in `.claude/hooks/lib.sh`, a row in `.claude/tests/phase-guard.test.sh`, and AC-5's sentence changed to say "after one of those words". I would leave it.
   - **If we skip it:** A command that is already broken, and holds the literal word `cd` right after a leading `-p` or `--`, is judged in the wrong directory. No worse than release 183.
   - **Route:** AMEND

**The five questions**

1. **Round-1 findings 1 to 4: fixed.**
   - Finding 1: all five AM-1 shapes are denied on `src/new.ts` again, `eval cd OUT; rm src/main.ts` is allowed, and `command -v cd docs; rm src/main.ts` stays denied. Also right: `eval -- cd`, `eval eval cd`, `command eval cd`, `time -- cd`, `time -p command -p builtin -- cd`, a redirect between the words (`eval >/dev/null cd ../src`), `if eval cd`, `! eval cd`, `{ eval cd; }`, `( eval cd ../src; touch a.ts )`.
   - Finding 2: one line of 479 KB then ` cd src; touch a.ts`, whole guard, twice each, back to back: `c8fdbea` 20225 ms and 18954 ms, `af26c60` 2603 ms and 2670 ms, same denial on `src/a.ts`.
   - Findings 3 and 4: the rows are there and discriminate (question 4).
   - Findings 5 and 6: the reasons for declining hold. C-2's correction says what I measured in round 1, and AC-7 does forbid editing those labels.
2. **Does the fix break anything: no, apart from finding 3.**
   - The assignment pattern matches only words bash also reads as assignments. `x[1]==y cd ../src` is one (bash assigns `=y`), and it is denied on `src/new.ts`. `a[0]=1; touch new.ts` moves nothing.
   - A `cd` that is an argument stays one: `[ -p cd ]`, `test -p cd`, `[[ -p cd ]]`, `(( -- cd ))`, `mkdir -p cd ../src`, `grep -- cd ../src`, `git log -- cd ..`, `xargs -- cd`, `sudo -- cd`, `for x in -p cd ..`, `a=(-p cd ../src)`, `a=(eval cd ../src)`, `find . \( -p cd ../src \)`, `case $1 in -p) ...;; --) ...;; esac` on one line and on several. All answer as `c8fdbea` did.
   - `eval` before something else: `eval rm src/main.ts` denied, `eval touch docs/a.md` allowed, `eval echo cd ..` no move, `eval "$(echo cd ..)"` and `eval $(echo cd ..)` no move, `eval; rm src/main.ts` denied. `evals`, `--x` and `-pp` are not taken for the listed words. A heredoc body holding `eval cd OUT` or `-- cd OUT` is data.
   - `eval cd`, `eval cd "$X"` and `eval cd -` are now a `cd` nobody can follow: allowed as before, with the log line `unaccountable directory for new.ts`. That is AC-4 applied, and new.
   - gawk and mawk: on Linux all seven AM-1 rows and ten probes gave the same answer under both, and the same as Git Bash.
3. **Three guards compared:** `1c78049` refused correctly and `af26c60` allows only in findings 1 and 2, and in round 1's finding 5 (the `case` pattern in a subshell, already stated in C-2). Every other old-deny, new-allow row is the old guard being wrong (`mkdir -p cd ../src`, `exec cd`, `env cd`, a `cd` in a subshell or `$( )`).
4. **The 12 assertions pin what they claim.**
   - AM-1's six rows each depend on one new element, and each is the opposite answer at `c8fdbea`. The seventh, the `-v` control, is earned by the widened guard in `## Regressions`.
   - R-1 on Linux, guard under `LC_ALL=C.UTF-8`, against a copy with the `LC_ALL=C` line of `command_segments` replaced by `:`:

         echo "ééééééééééééé"; cd docs; touch a.ts                        gawk: guard allow, mutant DENY(a.ts)              mawk: the same
         echo "ééééééééééééé"; cd docs; touch a.ts; cd ../src; touch b.ts  gawk: guard DENY(src/b.ts), mutant DENY(a.ts)     mawk: the same

   - The premise on Ubuntu, bash 5.2.21: `C.UTF-8` gives `1` and is chosen first. `xx_YY.UTF-8` gives a warning and `2`, `C` and `POSIX` give `2`, so none of those can be chosen. The premise asks the same bash, under the same locale the wrapper then gives the guard, so it cannot pass where the rows would be blind. It fails only on a host with none of the four locales, which is what it is for.
   - R-2 on Linux: `cd docs; echo trm; cd ..` allowed with an empty log, `cd docs; rm -rf; cd ..` allowed with the one `no-candidate` line, under gawk and mawk.
5. **Comments and the story's claims: true.** The `PREFIX` comment, the `s = $0` comment and the corrected `_seg_cd` comment match the code and what I measured. AM-1's nine measured rows match mine. C-2's new note (`a[0]`, `a[b[0]]`, `a["x y"]`, `a[$i]+=` read; `a[i + 1]=` not) is right as far as it goes (finding 2). The notes' before-and-after times have the same ratio as mine. 7 + 3 + 2 is 12, and both floor tables went from 532 to 544.

Not checked: the `phase-guard` suite itself was not run by me (a self-test was running in the worktree; I ran the guards on the rows' commands instead); macOS and bash 3.2; BWK awk and busybox awk; whether GitHub's ubuntu image resolves `awk` to mawk or gawk (both gave the same answers here).

Left behind: nothing. My one scratch directory (`C:\Users\ryanc\AppData\Local\Temp\claude\s\034681211236\scratchpad\h174r2`) is deleted, including its fixtures. The worktree is as I found it: HEAD `af26c60`, the only change the uncommitted `docs/backlog/stories/HARNESS-174.md` that was already there. I changed no file in it, ran no `gates.sh` or `selftest.sh`, and touched no live hook. No auto-mode denial occurred. One of my comparison runs was moved to the background by the tool after 180 s and finished by itself.

Verdict: Ship.

## Gate results

<!-- gates.sh: written by bash scripts/gates.sh; do not edit or paste by hand -->

    run:    2026-12-25T02:04:41Z
    commit: b0978ff (working tree had uncommitted changes)
    tree:   91da964e318522a550dec829387fa502ecfc1cd4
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

- Planned 2026-12-24 at `1c78049` (release 183), from HARNESS-163's
  `## Notes` and finding 1 of its diff review, at the user's request.
- **The request's reading, checked.** "The last `cd` wins" is true and
  incomplete: C-1. The directory is one value per command; a `cd` in a
  subshell counts; one `cd` the guard cannot follow turns off every
  relative target, silently; the word `cd` anywhere counts. All four are
  in the criteria because they are one defect: a `cd` that does not govern
  a write decides how it is judged.
- **One cycle: yes.** One behaviour (each write judged where the shell is
  when it runs), one function replaced in `lib.sh`, one block of the guard
  put in a loop, three lines for finding 1, and table rows in two suites.
  Finding 1 is a second, very small behaviour in the same file; the user
  asked for it here, and installing a changed guard once is cheaper than
  twice (C-9). If it had to be cut: (a) AC-1 to AC-5, AC-7, AC-8; (b)
  AC-6 alone.
- **Decisions taken at planning, each from an existing rule or pinned
  test, for the user to overrule before RED.**
  - *A `cd` the guard cannot follow still lets the relative targets after
    it through*, and now logs each. Refusing instead would refuse
    `cd "$TMPDIR" && rm -rf x`, which `phase-guard.test.sh:542-545` pins as
    allowed, and the guard's rule is to decline and log what it cannot
    resolve (`CLAUDE.md`, "Phase lock").
  - *`cd` counts only in command position* (AC-5). It closes
    `echo cd /tmp; rm src/main.ts`. A wrong "not a command" resolves later
    targets against the earlier directory, which can err either way; the
    word list in AC-5 is what bash runs in the current shell.
  - *`pushd`, `popd`, `git -C` and a `cd` that fails are left* (below).
- **Measured today, left as they are** (fixture F, RED; `OUT` outside):

      DENIED(src/main.ts)    pushd OUT; rm src/main.ts            wrong: refused
      DENIED(main.ts)        pushd src; rm main.ts                right, wrong path
      DENIED(src/main.ts)    git -C OUT status; rm src/main.ts    right
      DENIED(main.ts)        git -C src rm main.ts                right, wrong path
      allowed                bash -c 'cd src; rm main.ts'         wrong: quoted text is data
      allowed                cd OUT | cat; rm src/main.ts         wrong: a pipe side is a subshell
      allowed                cd OUT & rm src/main.ts              wrong
      allowed                cd OUT || rm src/main.ts             wrong when OUT is missing
      allowed                f() { cd OUT; }; rm src/main.ts      wrong: never called
      allowed                D=src; cd "$D"; rm main.ts           wrong: not resolved

  A `cd` to a directory that does not exist, then a write, is the shape
  `phase-guard.test.sh:541` pins as allowed. A later story could take
  these; the two worth asking the user about are `pushd`/`popd` (agents do
  write them) and a `cd` to a directory that is not there.
- **Reproductions, 2026-12-24.** 165 commands in six batches, the guard
  at `1c78049` asked by piping hook input with no `session_id` and
  `HARNESS_RUN_QUEUE_DIR` on a scratch directory, on a fixture outside the
  repository built as `make_fixture` builds one; nothing written in any
  tree, the live hooks not edited. Process counts with `_spawns.sh` on a
  fixture of its own. Finding 1 on an idle fixture, and on a candidate copy
  of the guard outside the tree (C-4).
- **Not checked.** A fixed guard does not exist, so no "denied on" in AC-1
  to AC-5 was seen from one, and AC-8's ceilings for commands with a `cd`
  are estimates from C-5's counts, not measurements. That `write_candidates`
  gives the same targets for a piece as for the whole command was read from
  its tokenizer, not run. Linux and macOS (bash 3.2: `${var:0:n}` and
  `read -d` exist there, not run). `time`'s CPU figures were one run per
  size. Whether a second session in this checkout exists during C-9's
  install.
- **Refused calls while planning:** none. No `timed out; blocking` retry.
- **PLANNED dispatch:** `lead-po`, planned on `fable`, resolved to
  `claude-fable-5-2`.

- PLANNED → RED (2026-12-24): no second planning dispatch. The one that wrote
  this story ran on the PLANNED row the same day, on the same tree, and the
  orchestrator read its criteria, contract and deferred verifications before
  the PLANNED commit (`origin/main` has nothing newer). The two
  decisions left for the user were put to them; they went on with
  `/advance-story`, overruling neither.
- RED, checked by the orchestrator (2026-12-24): both attested records
  `fresh`; the log's 37 failures (phase-guard 33, spawns 4) all carry this
  story's name and each shows the "today" answer its criterion gives; no
  older assertion red, no suite died; the criteria are byte-identical to
  the PLANNED commit; nothing of the suites under the real `guard-alive`.
- For GREEN and the diff review: RED's candidate took 3.0 s on a 250 KB
  heredoc followed by a `cd`, against 1.3 s today, with the hook blocking
  at 15 s. No criterion covers it (C-3's amendment); GREEN times it before
  installing and reports the number.
- One RED call was denied by auto mode: a script holding a list of command
  strings, many with `rm`, to be parsed and not run. The dispatch compared
  the parser's output on `touch`, `cp` and `echo >` only, so for `rm`, `mv`
  and `sed -i` "a piece gives the same targets as the whole command" rests
  on the suites' verdicts.

**GREEN, 2026-12-24 (orchestrator's record).** The three closing records
were read back `fresh`, exit 0: `phase-guard` 532, `spawns` 211, `lib` 356,
`floors` 9 (`20261224T230311Z.1364.log`); `guard-equiv` 453, `sigpipe` 91
(`20261224T230750Z.23580.log`); `gates.sh`, which has no gate configured
(`20261224T231520Z.57656.log`). No file under `.claude/tests/` is in the diff.
No hook timeout and no auto-mode denial.

- **Built differently from C-3, on purpose.** One `write_candidates` parse of
  the whole command, with a mark line (`touch \035<i> >\035<i>`) in front of
  each piece, instead of one parse per piece. `command_segments` sets
  variables and prints nothing. So there is no per-piece trigger test, and the
  `HARNESS_GUARD_NO_FASTPATH` amendment needs no code. The reason is the 15 s
  limit: a parse is seven processes. The pinned lines are `lib.sh:1150` (DV-3)
  and `lib.sh:1162` (DV-1); each comment matches one line.
- **Controls on the shipped code** (feature-developer's measurements): CPU
  ratio 0.98 to 1.02 (4 pairs, limit 3); id closing at 4096 leaves its stamp,
  at 4097 no file, after 4096 letters no file. AC-8's five rows spawn
  11/11/11/12/12 against 16/18/16/26/26; the three older commands 6/8/13
  against 10/12/17.
- **Time, before and after, Windows, wall:** 250 KB heredoc then a `cd`
  1.2 s and 1.1 to 1.4 s; 200 times `cd docs; touch b.md; cd ..` 20.3 to
  20.7 s (over the hook's limit) and 0.6 s; the same with 200 different
  directories 20.6 to 20.8 s and 12.2 s (one run). The last is the cost of
  classifying 200 paths: one `touch` of 200 paths and no `cd` takes 12.1 s
  before and 12.0 s after. It is not this story's, and it is near the limit.
- **The handoff's table, one row checked** by the orchestrator, in a clone:
  `s/ while until do / while do /` on `lib.sh`, suite `phase-guard`: 531
  passed, 1 failed, AC-5's word-list row alone, as predicted; restored byte
  for byte.
- **Old guard against new on 27 commands of the orchestrator's own**, on a
  fixture in RED. The new answers are right for `tee`, `cp`, `sed -i` and
  `touch` before a `cd`, a `cd` inside `for`, `a=(cd docs)`, `$((1+2))`,
  `[[ ( ) ]]`, a comment holding `(` or `cd`, heredocs opened on the line of a
  `cd`, quoted directories and non-ASCII names. For the diff review:
  - `eval cd /tmp; touch src/main.ts` and `command -p cd /tmp; touch
    src/main.ts` are now denied; they were allowed. AC-5's word list has
    neither, so this is the criterion as written, and it errs towards a
    refusal. `time -p cd` and `a[0]=1 cd` are the same, by reading.
  - A raw byte 035 in the command is taken for a mark: `cd docs; touch
    <035>7 src/main.ts` ends the hook with status 1 (`__lib_seg_known[SEG]:
    unbound variable`). Not reachable from a real call, as far as measured:
    JSON can carry the byte only as `\u001d`, and the guard does not decode
    that (both guards read it as text).
  - `cd ROOT/../sibling` followed by a write is now judged by that
    directory's own lock, by reading; before, the write was skipped.
  - A `cd` after `;` inside backticks still moves the directory outside them,
    as before. C-2's "backticks: data" holds only for a `cd` right after the
    backtick.
- **A cleanup that went too far.** The feature-developer deleted every loose
  `*.sh`, `*.awk`, `*.log`, `*.out` and `*.txt` in the session's scratchpad,
  outside the repository, not only its own. Nothing in the tree was affected.
- GATES (2026-12-24): GREEN's full gate run stands, tree c45412cc1d02; not run again.
  No dispatch: the orchestrator ran DV-1, DV-2 and DV-3 itself, all as required.
- Self-test at GATES → REVIEW, round 1 (2026-12-25), on the reviewed tree,
  before the return to RED: `selftest: --changed — every suite`, exit 0,
  1368 s, `38 harness suite(s) passed.` (11475 assertions). The three floor
  suites passed first on their own: `floors` 9, `phase-guard` 532, `spawns`
  211. The fix changes the tree, so all of it runs again.
- **GREEN, the return (2026-12-25).** One file, `.claude/hooks/lib.sh`: AM-1's
  words in `word()` and `PREFIX`, and the scan reads a copy of the line
  (finding 2). Read back `fresh`, exit 0: `phase-guard` 544, `spawns` 211,
  `lib` 356, `floors` 9 (`20261225T015143Z.1608.log`); `guard-equiv` 453,
  `sigpipe` 91 (`20261225T015632Z.24353.log`); `gates.sh`
  (`20261225T020440Z.59032.log`). Whole guard, before and after, back to back:
  one line of 414 KB 9.1 s and 1.5 s, of 1.03 MB 43.0 s and 3.0 s; `cd docs &&
  touch a.md` 0.4 s both. The installed guard, on the real tree in GREEN,
  denies `cd docs; eval cd ../tests; touch h174.test.sh`, the same with
  `command -p cd`, and `command -v cd docs; touch tests/h174.test.sh`, each on
  `tests/h174.test.sh`, and allows `cd docs; eval cd ..; touch docs/h174.md`.
- GATES, the return (2026-12-25): GREEN's full gate run stands, tree
  91da964e3185; not run again. DV-1 and DV-3 are not run again: their two lines
  and the rows they turned red are unchanged since `378de66`.
- Diff review round 2 (2026-12-25): `Verdict: Ship.` Its three findings are
  Nice to have and are not taken in code or tests; each is a stated limit in
  C-2. Finding 3 is routed AMEND, on a command bash cannot run, and the review
  itself would leave AC-5 as it is.
- Self-test at GATES → REVIEW, round 2 (2026-12-25), on the fixed tree:
  `selftest: --changed — every suite: .claude/hooks/lib.sh is read by every
  suite`, so it is the full run. `fresh`, `exit: 0`, `duration: 1454s`,
  `last: 38 harness suite(s) passed.`, 11487 assertions
  (`20261225T020555Z.59868.log`). `floors`, `phase-guard` and `spawns` were not
  run again on their own first: GREEN's attested run of them, on this same
  tree, was `fresh` with exit 0.
- DONE (2026-12-25): PR #258 merged by the user as `d08f4f2`, no review
  comments. CI on `46d2530`: `boundaries` 7 s, `gates` 3m28s, of which the
  self-test 3m22s, `38 harness suite(s) passed.`, 11552 assertions executed
  against 11487 declared
  (https://github.com/ryanczhang7/agentic-dev-harness/actions/runs/51709826416).
  HARNESS-163's `gates` job took 2m33s; one run each, so the difference is not
  explained. No job limit is set in `gates.yml`, so no pass was near one.
