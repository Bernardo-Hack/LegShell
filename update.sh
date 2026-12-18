#!/usr/bin/env bash
# Updates LegShell: pulls the repo, then runs install.sh again (new packages,
# new user/ models, services, login screen), reloads Hyprland and restarts the
# shell. Your files in ~/.config/hypr/user are never touched.
#
#   ~/.local/share/legshell/update.sh [--dry-run] [--yes] [--branch <name>]
#
# --branch moves to another branch of the repo first (e.g. development, to try
# what isn't released yet; --branch main goes back). Without it, it updates the
# branch you're on.
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DRY=0 BRANCH=""
args=()
while [ $# -gt 0 ]; do
    case "$1" in
        --branch) BRANCH="${2:-}"; [ -n "$BRANCH" ] || { echo "error: --branch needs a name (e.g. --branch development)" >&2; exit 1; }; shift ;;
        --branch=*) BRANCH="${1#*=}" ;;
        *) [ "$1" = --dry-run ] && DRY=1; args+=("$1") ;;
    esac
    shift
done

die() { echo "error: $*" >&2; exit 1; }
g() { git -C "$REPO" "$@"; }

g rev-parse --git-dir >/dev/null 2>&1 || die "$REPO isn't a git clone: update it by hand, then run install.sh"

branch="$(g symbolic-ref --short HEAD 2>/dev/null)" \
    || die "the repo isn't on a branch (detached HEAD): $0 --branch main"

echo "==> Fetching"
g fetch --quiet origin

# Another branch: switch to it (a branch only on GitHub becomes a local one
# that follows it). Local changes would go along or block it: stop instead.
if [ -n "$BRANCH" ] && [ "$BRANCH" != "$branch" ]; then
    g rev-parse --verify --quiet "refs/remotes/origin/$BRANCH" >/dev/null \
        || die "there's no branch $BRANCH on GitHub (git -C $REPO branch -r lists them)"
    [ -z "$(g status --porcelain --untracked-files=no)" ] \
        || die "you have local changes in $REPO (git status): commit or stash them before changing branches"
    echo "  $branch → $BRANCH"
    if [ "$DRY" = 1 ]; then
        echo "  would run: git -C $REPO switch $BRANCH"
    else
        g switch --quiet "$BRANCH"
    fi
    branch="$BRANCH"
fi
before="$(g rev-parse HEAD)"

# A local branch that follows nothing (made with git switch -c / checkout -b)
# but exists on GitHub: make it follow that one.
# (Dry run with --branch: not switched, so the local branch may not exist yet.)
if ! upstream="$(g rev-parse --verify --quiet "$branch@{upstream}" 2>/dev/null)"; then
    upstream="$(g rev-parse --verify --quiet "refs/remotes/origin/$branch")" \
        || die "$branch isn't on GitHub, so there's nothing to update it from: $0 --branch main"
    if g rev-parse --verify --quiet "refs/heads/$branch" >/dev/null; then
        echo "  $branch now follows origin/$branch"
        [ "$DRY" = 1 ] || g branch --quiet --set-upstream-to="origin/$branch" "$branch"
    fi
fi
echo "  branch: $branch"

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
exec "$REPO/install.sh" --update "${args[@]}"
