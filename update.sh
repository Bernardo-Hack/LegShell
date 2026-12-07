#!/usr/bin/env bash
# Updates LegShell: pulls the repo, then runs install.sh again (new packages,
# new user/ models, services, login screen), reloads Hyprland and restarts the
# shell. Your files in ~/.config/hypr/user are never touched.
#
#   ~/.local/share/legshell/update.sh [--dry-run] [--yes]
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DRY=0
for arg in "$@"; do [ "$arg" = --dry-run ] && DRY=1; done

git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1 || { echo "error: $REPO isn't a git clone: update it by hand, then run install.sh" >&2; exit 1; }

branch="$(git -C "$REPO" symbolic-ref --short HEAD 2>/dev/null)" \
    || { echo "error: the repo isn't on a branch (detached HEAD): git -C $REPO switch main" >&2; exit 1; }
before="$(git -C "$REPO" rev-parse HEAD)"

echo "==> Fetching ($branch)"
git -C "$REPO" fetch --quiet
upstream="$(git -C "$REPO" rev-parse '@{upstream}' 2>/dev/null)" || { echo "error: $branch follows no remote branch" >&2; exit 1; }

if [ "$before" = "$upstream" ]; then
    echo "  already up to date ($(git -C "$REPO" describe --always --tags))"
else
    echo "  new:"
    git -C "$REPO" log --oneline --no-decorate "$before..$upstream" | sed 's/^/    /'
    if [ -n "$(git -C "$REPO" status --porcelain --untracked-files=no)" ]; then
        echo "  ! you have local changes in $REPO (git status): they stay, unless they clash with the update"
    fi
    if [ "$DRY" = 1 ]; then
        echo "  would run: git -C $REPO merge --ff-only $upstream"
    else
        # Fast-forward only: never a merge commit or a rebase of your own commits
        git -C "$REPO" merge --ff-only --quiet "$upstream" \
            || { echo "error: can't fast-forward (your own commits or changes in the way): sort it out with git in $REPO" >&2; exit 1; }
    fi
fi

# The rest with the new install.sh (the mode from the install record)
exec "$REPO/install.sh" --update "$@"
