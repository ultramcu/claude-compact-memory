# compact-memory — a Claude Code plugin

**Save your in-progress work before `/compact`, and get it back automatically
after.** Snapshots are kept in a per-project `.claude/compact-history/` folder.

When you compact a conversation (manually with `/compact` or when Claude Code
auto-compacts under context pressure), the volatile "what I was about to do"
context can be lost. This plugin:

- **PreCompact hook** — just before compaction, saves a snapshot to
  `<project>/.claude/compact-history/<timestamp>/` (a `pending.md` you wrote via
  the skill, plus a `snapshot.md` tail of the recent conversation).
- **SessionStart hook** (`source: compact`) — right after compaction, reads the
  newest snapshot and injects it back so Claude resumes aware of the pending work.
- **`/checkpoint` skill** — has Claude write a concise *semantic* pending-work
  note (goal / done / next step / key files) that the hook then preserves. A
  hook is a plain shell command and can't summarise work itself — this is that
  missing half.

## Install (from GitHub)

In Claude Code:

```
/plugin marketplace add ultramcu/claude-compact-memory
/plugin install compact-memory@ultramcu
```

Then restart the session (or start a new one) so the hooks register. Verify with
`/hooks` (you should see `PreCompact` and `SessionStart`).

> Prefer not to use the plugin system? See [Manual install](#manual-install).

## Usage

1. Before compacting (or anytime you want a safe point):

   ```
   /compact-memory:checkpoint
   ```

   Claude writes `<project>/.claude/compact-history/PENDING.md` with the goal,
   what's done, and the next step.

2. Run `/compact` as usual. The PreCompact hook folds `PENDING.md` into a
   timestamped snapshot.

3. Keep working. After compaction, the SessionStart hook injects the snapshot
   back automatically — Claude already knows where you left off.

Auto-compaction is handled too (the `auto` matcher), so you're covered even if
you forget to checkpoint — though a `/checkpoint` first gives the best result.

## What gets saved

```
<project>/.claude/compact-history/
├── LATEST                      # points at the newest snapshot
└── 20260525-141022/
    ├── pending.md              # your /checkpoint note (semantic)
    └── snapshot.md             # tail of the recent transcript (raw fallback)
```

Old snapshots are kept as history. Add `.claude/compact-history/` to your
`.gitignore` if you don't want them committed.

## How it works

- `hooks/hooks.json` registers `PreCompact` (`manual|auto`) →
  `scripts/pre-compact.sh`, and `SessionStart` (`compact`) →
  `scripts/session-start.sh`, via `${CLAUDE_PLUGIN_ROOT}`.
- The scripts are pure `bash` and use `jq` if available, else `python3`, else a
  `sed` fallback to read the hook JSON — no hard dependencies. They always exit 0
  and never block compaction.
- The SessionStart script only acts when `source == "compact"`.

## Manual install

If you don't want the plugin system, copy the pieces into `~/.claude/`:

```sh
git clone https://github.com/ultramcu/claude-compact-memory
cp -r claude-compact-memory/scripts ~/.claude/compact-memory-scripts
cp -r claude-compact-memory/skills/checkpoint ~/.claude/skills/checkpoint
```

Then add the two hooks to `~/.claude/settings.json` (point the commands at
`~/.claude/compact-memory-scripts/*.sh`). See `hooks/hooks.json` for the shape.

## License

MIT — see [LICENSE](LICENSE).
