#!/usr/bin/env bash
# compact-memory — PreCompact hook.
# Runs just before a conversation is compacted (manual /compact or auto).
# Saves a snapshot into <project>/.claude/compact-history/<timestamp>/ :
#   - pending.md  : the semantic note written by the /checkpoint skill (if any)
#   - snapshot.md : a deterministic tail of the transcript (raw recent context)
# A hook is a plain shell command and cannot "summarise" work itself — the
# semantic capture comes from /checkpoint; this just preserves it + raw context.
# Always exits 0 so it never blocks compaction.

INPUT="$(cat)"

field() {
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "$INPUT" | jq -r --arg k "$1" '.[$k] // empty' 2>/dev/null
  elif command -v python3 >/dev/null 2>&1; then
    printf '%s' "$INPUT" | python3 -c "import sys,json;print(json.load(sys.stdin).get('$1',''))" 2>/dev/null
  else
    printf '%s' "$INPUT" | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -1
  fi
}

CWD="$(field cwd)";              [ -n "$CWD" ] || CWD="$PWD"
TRANSCRIPT="$(field transcript_path)"
TRIGGER="$(field trigger)";     [ -n "$TRIGGER" ] || TRIGGER="manual"

TS="$(date +%Y%m%d-%H%M%S)"
HIST="$CWD/.claude/compact-history"
SNAP="$HIST/$TS"
mkdir -p "$SNAP" 2>/dev/null || exit 0

# 1) carry over the semantic pending note from /checkpoint, if present.
# Prefer this project's history dir; if the note isn't there, walk up a few
# parent dirs — the /checkpoint skill may have written it to an ancestor
# project root when cwd is a subfolder (stop at $HOME and the filesystem root).
find_pending() {
  local dir="$CWD" i=0
  while [ -n "$dir" ] && [ "$i" -lt 6 ]; do
    if [ -f "$dir/.claude/compact-history/PENDING.md" ]; then
      printf '%s\n' "$dir/.claude/compact-history/PENDING.md"
      return 0
    fi
    [ "$dir" = "/" ] && break
    [ "$dir" = "$HOME" ] && break
    dir="$(dirname "$dir")"
    i=$((i+1))
  done
  return 1
}
PENDING_SRC="$(find_pending)"
if [ -n "$PENDING_SRC" ] && [ -f "$PENDING_SRC" ]; then
  mv "$PENDING_SRC" "$SNAP/pending.md" 2>/dev/null
fi

# 2) deterministic raw context: a readable tail of the transcript
{
  echo "# Pre-compact snapshot"
  echo
  echo "- time: $TS"
  echo "- trigger: $TRIGGER"
  echo "- cwd: $CWD"
  echo
  echo "## Recent transcript (raw tail)"
  echo
} > "$SNAP/snapshot.md" 2>/dev/null

if [ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ]; then
  if command -v jq >/dev/null 2>&1; then
    tail -n 500 "$TRANSCRIPT" 2>/dev/null \
      | jq -r 'select(.message.role? != null)
               | "### " + (.message.role)
                 + "\n" + ((.message.content)
                            | if type=="array" then (map(.text? // "") | join("")) else (.//"" | tostring) end)' \
        2>/dev/null \
      | tail -c 80000 >> "$SNAP/snapshot.md" \
      || tail -n 200 "$TRANSCRIPT" >> "$SNAP/snapshot.md" 2>/dev/null
  else
    tail -n 200 "$TRANSCRIPT" >> "$SNAP/snapshot.md" 2>/dev/null
  fi
fi

# 3) pointer to the newest snapshot (used by session-start.sh)
printf '%s\n' "$SNAP" > "$HIST/LATEST" 2>/dev/null

exit 0
