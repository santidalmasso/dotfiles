#!/usr/bin/env bash
# Create a detached worktree at origin/<branch> for reviewing it.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: review-worktree.sh <branch> [name]

Fetches origin/<branch> and creates <repo>/<name> detached at it, so no
local branch is made. <name> defaults to <branch> with "/" replaced by "-".
Prints the worktree path on stdout. Run it from the repository root or
from any worktree in it.
EOF
}

die() {
  printf 'review-worktree: %s\n' "$1" >&2
  exit "${2:-1}"
}

case ${1:-} in -h | --help) usage; exit 0 ;; esac
if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage >&2
  exit 2
fi

branch=$1
name=${2:-${branch//\//-}}

if [[ ! $name =~ ^[A-Za-z0-9._-]+$ || $name == . || $name == .. || $name == .bare || $name == .git ]]; then
  die "name must be a single folder name: $name" 2
fi

common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || die "not inside a git repository"
[[ ${common##*/} == .bare ]] || die "$common is not a .bare repository; clone with the worktrees skill's clone.sh"
root=${common%/.bare}
dest=$root/$name
[[ ! -e $dest ]] || die "already exists: $dest"

git -C "$root" fetch --quiet origin "refs/heads/$branch:refs/remotes/origin/$branch" >&2 ||
  die "branch not found on origin: $branch"
git -C "$root" worktree add --quiet --detach -- "$name" "origin/$branch" >&2

printf '%s\n' "$dest"
