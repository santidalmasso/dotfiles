#!/usr/bin/env bash
# Create a worktree at <repo>/<name> in a .bare repository root.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: new-worktree.sh <name> <branch> [base]

Creates the worktree <repo>/<name> and prints its path on stdout.
Run it from the repository root or from any worktree in it.

Picks the branch in this order:
  1. <branch> exists locally: check it out.
  2. origin/<branch> exists: create <branch> tracking it.
  3. Otherwise: create <branch> from [base] with no upstream.
     [base] defaults to origin/HEAD, the remote's default branch.
EOF
}

die() {
  printf 'new-worktree: %s\n' "$1" >&2
  exit "${2:-1}"
}

case ${1:-} in -h | --help) usage; exit 0 ;; esac
if [[ $# -lt 2 || $# -gt 3 ]]; then
  usage >&2
  exit 2
fi

name=$1
branch=$2
base=${3:-origin/HEAD}

if [[ ! $name =~ ^[A-Za-z0-9._-]+$ || $name == . || $name == .. || $name == .bare || $name == .git ]]; then
  die "name must be a single folder name: $name" 2
fi
git check-ref-format --branch "$branch" >/dev/null 2>&1 || die "invalid branch name: $branch" 2

common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || die "not inside a git repository"
[[ ${common##*/} == .bare ]] || die "$common is not a .bare repository; clone with the worktrees skill's clone.sh"
root=${common%/.bare}
dest=$root/$name
[[ ! -e $dest ]] || die "already exists: $dest"

git -C "$root" fetch --prune --quiet origin >&2 || printf 'new-worktree: fetch failed, using refs from the last fetch\n' >&2

if git -C "$root" show-ref --verify --quiet "refs/heads/$branch"; then
  printf 'new-worktree: checking out local branch %s\n' "$branch" >&2
  git -C "$root" worktree add --quiet -- "$name" "$branch" >&2
elif git -C "$root" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
  printf 'new-worktree: creating %s tracking origin/%s\n' "$branch" "$branch" >&2
  git -C "$root" worktree add --quiet --track -b "$branch" -- "$name" "origin/$branch" >&2
else
  git -C "$root" rev-parse --verify --quiet "$base^{commit}" >/dev/null ||
    die "base not found: $base (if it is origin/HEAD, run: git -C $root remote set-head origin --auto)"
  printf 'new-worktree: creating %s from %s\n' "$branch" "$base" >&2
  git -C "$root" worktree add --quiet --no-track -b "$branch" -- "$name" "$base" >&2
fi

printf '%s\n' "$dest"
