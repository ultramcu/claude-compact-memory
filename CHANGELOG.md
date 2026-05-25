# Changelog

## v1.0.1 — 2026-05-25

Fixes a case where the semantic `/checkpoint` note was not folded into the
snapshot, surfaced by a live test where the session's cwd was a subfolder.

- **PreCompact hook**: if `PENDING.md` isn't in the current project's
  `.claude/compact-history/`, the hook now walks up a few parent directories to
  find it (the `/checkpoint` skill may have written it to an ancestor project
  root when cwd is a subfolder). Stops at `$HOME` and the filesystem root.
- **`/checkpoint` skill**: instructs writing to the *actual* shell `pwd`, not a
  remembered/absolute project root, so the skill and hook always agree on the
  history dir.
- **SessionStart hook**: the restored context now asks the assistant to surface
  a one-line "pending work restored" note, so a successful restore is visible to
  the user instead of happening silently.

## v1.0.0 — 2026-05-25

Initial release: PreCompact + SessionStart hooks and a `/checkpoint` skill that
save in-progress work before `/compact` and auto-restore it after, into a
per-project `.claude/compact-history/` folder.
