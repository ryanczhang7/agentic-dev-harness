# Follow-ups

Small fixes waiting for `/quick-fix`, one line each. The fix deletes its line in the same PR.

- scripts/check-boundaries.sh: settings file names match by letter case on a quick branch, so a nested `makefile` passes as source; lower-case the name before the `case` and add `app/makefile` to the boundaries suite. (HARNESS-187, round 1, finding 6)
- CLAUDE.md: `proven-tree.sh` is described as about push runs only; say "may a run be skipped?". (HARNESS-187, round 1, finding 7)
