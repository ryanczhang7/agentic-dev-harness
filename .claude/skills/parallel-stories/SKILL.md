---
name: parallel-stories
description: How to run two stories at once, one worktree each, and how to ask which pairs are safe to run together. Read it before starting a second story in a second worktree.
---

# Two stories at once

**One worktree, one story, one lock.** The lock is already per-worktree:
`.claude/state/*` is gitignored and a git worktree has its own working
directory, so each gets its own `current-story.env`, its own gate stamp and its
own copy of the harness. Nothing is shared and nothing coordinates them.
The hooks follow the session rather than `CLAUDE_PROJECT_DIR`. They read the
tree holding the session's `cwd`, and a write into another worktree of the same
repository is judged by *that* worktree's lock, whether it comes by absolute
path, by `cd`, or into a nested `.claude/worktrees/<name>`. The denial then
carries a `worktree:` line.

```bash
git worktree add ../adh-WORLD-015 -b story/WORLD-015-slug   # a tree per story
bash scripts/doctor.sh          # says which worktree you are in, and whether
                                # its harness release matches the main checkout
```

**Before you pick the second story, ask which pairs are safe:**

```bash
bash scripts/plan.sh conflicts
```

It compares the file paths two stories declare and reports `CONFLICT`, `clear`
or `UNKNOWN`. **It reads each story's `touches:` frontmatter first**, and falls
back to the paths its `## Contract` mentions only when `touches:` is absent or
`[]`. `touches:` is written when the story is cut, so it is the one declaration
that exists before anyone has started — fill it (`story-authoring` says how).

**`UNKNOWN` is not `clear`.** A story with neither a filled `touches:` nor a
written `## Contract` declares nothing, and every pair involving it is
unjudgeable — the stories that predate the field, for a start. When you see it:

- fill `touches:` for both stories — one line of frontmatter, and the thing
  that makes the answer mechanical; or
- judge the pair by hand, and treat two stories that touch the same script as a
  conflict until you have read both.

A story that declares both gets a `DRIFT` line for each path on its Contract's
`**Writes:**` line that its `touches:` does not cover. It is a warning, never a
refusal. It reads only the `**Writes:**` line, not every path the prose
*mentions*, so a Contract with no `**Writes:**` line gets no DRIFT at all.

Never read `UNKNOWN` as permission. The command exits non-zero only on a real
`CONFLICT`, precisely so that the ordinary unjudgeable case does not train you
to ignore it.

**A conflict the tool cannot see.** `plan.sh conflicts` judges declarations,
not diffs, so a story that strays outside its own `## Contract` strays into the
other worktree's story with nothing reporting it. Nothing checks a declaration
against the diff it produced yet.

**Refreshing.** `bash scripts/refresh-harness.sh` updates the tree it is run
in and leaves the others alone — correct, but it means two worktrees can sit on
different harness releases, running different hooks and different gates. That is
what `doctor.sh`'s `worktree` row reports. Refresh each tree you intend to keep,
and remember a refresh inside a worktree lands as an uncommitted diff on that
worktree's story branch.
