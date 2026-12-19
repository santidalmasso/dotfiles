#!/usr/bin/env bash
# Clone a repository into the .bare worktree layout.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: clone.sh <url> [dir]

Creates <dir>/.bare (the git database), <dir>/.git (a pointer file) and a
worktree <dir>/<default-branch> tracking origin. <dir> defaults to the
repository name. Only the default branch becomes a local branch.
EOF
}

die() {
  printf 'clone: %s\n' "$1" >&2
  exit "${2:-1}"
}

case ${1:-} in -h | --help) usage; exit 0 ;; esac
if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage >&2
  exit 2
fi

url=$1
dir=${2:-$(basename "${url%/}" .git)}
[[ ! -e $dir ]] || die "already exists: $dir"

mkdir -p "$dir"
cd "$dir"
trap 'printf "clone: failed; delete %s before retrying\n" "$PWD" >&2' ERR

git init --quiet --bare .bare
printf 'gitdir: ./.bare\n' >.git
git remote add origin "$url"
git config worktree.useRelativePaths true
git config push.autoSetupRemote true
git fetch origin
git remote set-head origin --auto >/dev/null

default=$(git symbolic-ref --short refs/remotes/origin/HEAD)
default=${default#origin/}
git symbolic-ref HEAD "refs/heads/$default"
git worktree add --quiet --track -b "$default" -- "$default" "origin/$default"
git worktree list
