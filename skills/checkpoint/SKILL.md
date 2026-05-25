---
name: checkpoint
description: Save the current in-progress work to a checkpoint file so it survives a /compact. Use this when the user is about to compact the conversation, asks to "save pending work / checkpoint before compacting", or when an auto-compaction looks imminent.
allowed-tools: Write, Bash(mkdir:*)
---

# Checkpoint — save pending work before compaction

A `PreCompact` hook can only run a deterministic shell command; it cannot
summarise what you were doing. This skill is the *semantic* half: YOU write a
concise pending-work note now, then the hook folds it into the snapshot and the
`SessionStart` hook surfaces it after the compaction.

When invoked:

1. Write a file at `<cwd>/.claude/compact-history/PENDING.md` (create the
   directory if needed), where `<cwd>` is the **actual current working directory
   of this session** — run `pwd` to resolve it and use that exact path. Do NOT
   substitute a remembered or absolute "project root"; the PreCompact hook keys
   off the real cwd, so a mismatched path can leave the note unsaved. (As a
   safety net the hook also searches a few parent dirs, but writing to the real
   cwd is what guarantees a clean restore.)
2. Keep it short and high-signal — what a fresh session needs to continue:

   ```markdown
   # Pending work (checkpoint <timestamp>)

   ## Goal
   <the overall task in 1-2 lines>

   ## Done
   - <key things already completed this session>

   ## In progress / next step
   - <exactly what to do next, the very next action first>

   ## Key files / commands / branches
   - <paths, commands, PR/branch names needed to resume>

   ## Open questions / decisions pending
   - <anything awaiting the user, or undecided>
   ```

3. Overwrite any existing `PENDING.md` (only the latest matters; the PreCompact
   hook moves it into the timestamped snapshot at compaction time).
4. Confirm to the user: "Pending work saved — safe to /compact. It will be
   restored automatically after compaction."

Notes:
- Do NOT dump the whole conversation; capture decisions and the next action.
- If a persistent memory system already exists in the project, update that too —
  this checkpoint is for the volatile in-progress state, not durable facts.
