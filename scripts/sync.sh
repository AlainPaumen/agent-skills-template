#!/usr/bin/env bash
# Run by the agent-skills-sync systemd user timer (every 15 min).
# - fast-forward pulls ~/skills (never merges, commits or pushes)
# - notifies when something needs you: conflicts, unpushed or uncommitted work
# - once a day runs `skills status -q` and notifies if it finds problems
set -uo pipefail

LIB="${SKILLS_LIB:-$HOME/skills}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-skills"
mkdir -p "$STATE"
LOG="$STATE/sync.log"

notify() {
  echo "$(date -Is) $1" >>"$LOG"
  # Only notify once per distinct message per day.
  local key; key="$(printf '%s' "$1" | sha1sum | cut -c1-12)"
  local mark="$STATE/notified-$key-$(date +%F)"
  [ -e "$mark" ] && return
  touch "$mark"
  command -v notify-send >/dev/null && notify-send -a "agent-skills" "Skills library" "$1"
}

cd "$LIB" || { notify "~/skills not found"; exit 1; }

if git fetch --quiet 2>>"$LOG"; then
  if ! git merge --ff-only --quiet '@{u}' 2>>"$LOG"; then
    notify "~/skills can't update: local commits or edits conflict with GitHub. Resolve by hand."
  fi
else
  echo "$(date -Is) fetch failed (offline?)" >>"$LOG"
fi

dirty="$(git status --porcelain)"
if [ -n "$dirty" ]; then
  oldest="$(git status --porcelain | cut -c4- | sed 's/.* -> //' | while read -r f; do
    [ -e "$f" ] && stat -c %Y "$f"; done | sort -n | head -1)"
  if [ -n "$oldest" ] && [ $(( $(date +%s) - oldest )) -gt 86400 ]; then
    notify "~/skills has uncommitted edits older than a day."
  fi
fi

oldest_unpushed="$(git log '@{u}..HEAD' --format=%ct 2>/dev/null | tail -1)"
if [ -n "$oldest_unpushed" ] && [ $(( $(date +%s) - oldest_unpushed )) -gt 3600 ]; then
  notify "~/skills has unpushed commits. Other machines won't see them until you push."
fi

# Daily health check
today="$(date +%F)"
if [ "$(cat "$STATE/last-status" 2>/dev/null)" != "$today" ]; then
  echo "$today" >"$STATE/last-status"
  if ! out="$("$LIB/bin/skills" status -q 2>&1)"; then
    echo "$out" >"$STATE/status.txt"
    n="$(grep -c '^ !' "$STATE/status.txt")"
    notify "Skills check found $n problem(s). Run: skills status"
  fi
fi
