#!/usr/bin/env bash
# compact-memory — SessionStart hook (matcher: compact).
# Runs after a compaction, when the session continues. Reads the newest
# pre-compact snapshot and injects it back as additionalContext so the
# assistant resumes aware of the in-progress work. Only acts when the
# session source is "compact". Always exits 0.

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

SOURCE="$(field source)"
[ "$SOURCE" = "compact" ] || exit 0     # only after a real compaction

CWD="$(field cwd)"; [ -n "$CWD" ] || CWD="$PWD"
HIST="$CWD/.claude/compact-history"

LATEST=""
[ -f "$HIST/LATEST" ] && LATEST="$(cat "$HIST/LATEST" 2>/dev/null)"
if [ -z "$LATEST" ] || [ ! -d "$LATEST" ]; then
  LATEST="$(ls -dt "$HIST"/*/ 2>/dev/null | head -1)"
fi
[ -n "$LATEST" ] && [ -d "$LATEST" ] || exit 0

CTX="[compact-memory] A compaction just occurred and your pre-compact context was restored from:
$LATEST

Begin your next reply with a brief one-line note telling the user their pending work was restored by compact-memory, then continue the task."

if [ -f "$LATEST/pending.md" ]; then
  CTX="$CTX

Pending work captured before compaction (full detail in $LATEST/pending.md):

$(head -c 6000 "$LATEST/pending.md" 2>/dev/null)"
else
  CTX="$CTX
It contains snapshot.md (a tail of the recent conversation). Read $LATEST/snapshot.md to recover the in-progress work before continuing."
fi

# Emit additionalContext as valid JSON (jq/python3 handle escaping of quotes/newlines).
if command -v jq >/dev/null 2>&1; then
  jq -n --arg c "$CTX" \
    '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:$c}}'
elif command -v python3 >/dev/null 2>&1; then
  CTX="$CTX" python3 -c 'import os,json;print(json.dumps({"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":os.environ["CTX"]}}))'
fi

exit 0
