#!/usr/bin/env bash
# Set up a machine for the agent-skills library. Safe to re-run.
#
#   bash bootstrap.sh <github-user>
#
# Expects private repos <github-user>/agent-skills and <github-user>/skills-archive.
# Authentication: uses the GitHub CLI (`gh auth login`) so background pulls work
# without an SSH passphrase.
set -euo pipefail

USER_GH="${1:-}"
[ -n "$USER_GH" ] || { echo "usage: bootstrap.sh <github-user>"; exit 1; }

LIB="$HOME/skills"
ARCHIVE="$HOME/skills-archive"

step() { printf '\n==> %s\n' "$1"; }

step "Checking tools"
for t in git python3; do command -v "$t" >/dev/null || { echo "missing: $t"; exit 1; }; done
python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' || { echo "need python 3.9+"; exit 1; }
if command -v gh >/dev/null; then
  gh auth status >/dev/null 2>&1 || gh auth login
  gh auth setup-git
else
  echo "warning: GitHub CLI (gh) not found; background pulls need working git credentials."
fi
command -v notify-send >/dev/null || echo "note: notify-send not found; sync problems only go to the log."

step "Library at $LIB"
if [ -d "$LIB/.git" ]; then
  git -C "$LIB" pull --ff-only --quiet || echo "warning: couldn't fast-forward $LIB; resolve by hand"
else
  git clone --quiet "https://github.com/$USER_GH/agent-skills.git" "$LIB"
fi
chmod +x "$LIB/bin/skills" "$LIB/scripts/"*.sh "$LIB/scripts/hooks/"*
git -C "$LIB" config core.hooksPath scripts/hooks   # secret scan before every commit

step "Archive at $ARCHIVE"
if [ -d "$ARCHIVE/.git" ]; then
  git -C "$ARCHIVE" pull --ff-only --quiet || true
else
  git clone --quiet "https://github.com/$USER_GH/skills-archive.git" "$ARCHIVE" \
    || echo "warning: couldn't clone skills-archive (create the repo on GitHub first)"
fi

step "skills command on PATH"
mkdir -p "$HOME/.local/bin"
ln -sfn "$LIB/bin/skills" "$HOME/.local/bin/skills"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "add ~/.local/bin to your PATH";; esac

step "Global opencode config → ~/skills/config/opencode.json"
# Merges this machine's existing settings in first, refuses if that would store secrets,
# backs up the old file, then links it.
"$LIB/bin/skills" setup-global
if [ -n "$(git -C "$LIB" status --porcelain config/)" ]; then
  echo "config/opencode.json gained settings from this machine: review, commit and push them."
fi

step "Background sync timer"
if command -v systemctl >/dev/null && systemctl --user show-environment >/dev/null 2>&1; then
  mkdir -p "$HOME/.config/systemd/user"
  cp "$LIB/systemd/agent-skills-sync."{service,timer} "$HOME/.config/systemd/user/"
  systemctl --user daemon-reload
  systemctl --user enable --now agent-skills-sync.timer
  echo "timer enabled: systemctl --user list-timers agent-skills-sync.timer"
else
  echo "warning: systemd user session not available; run $LIB/scripts/sync.sh from cron instead"
fi

step "Old skills"
"$LIB/bin/skills" archive   # dry run: shows what would be archived
echo
echo "If anything is listed above, review it and run:  skills archive --apply"
echo
echo "Done. Next: run the checks in ~/skills/docs/SETUP-TESTS.md (first machine only)."
