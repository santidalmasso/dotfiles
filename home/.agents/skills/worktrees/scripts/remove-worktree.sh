#!/usr/bin/env bash
# Remove a clean worktree, its Doppler scopes and, once merged, its branch.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: remove-worktree.sh [--keep-branch] <name>

Removes <repo>/<name>. Run it from the repository root or from any other
worktree in it. Refuses when:
  - <name> is the default branch's worktree
  - the current directory is inside <repo>/<name>
  - the worktree has uncommitted changes or untracked files

Then it removes the worktree, unsets every Doppler scope under it, and deletes its
branch with `git branch -d`, which keeps an unmerged branch. After a squash
merge, confirm with `gh pr view <branch>` and delete it with `git branch -D`.
--keep-branch keeps the branch.
EOF
}

die() {
  printf 'remove-worktree: %s\n' "$1" >&2
  exit "${2:-1}"
}

say() {
  printf 'remove-worktree: %s\n' "$1" >&2
}

keep_branch=0
case ${1:-} in
  -h | --help) usage; exit 0 ;;
  -k | --keep-branch) keep_branch=1; shift ;;
esac
if [[ $# -ne 1 ]]; then
  usage >&2
  exit 2
fi

name=${1%/}
[[ $name =~ ^[A-Za-z0-9._-]+$ && $name != .bare ]] || die "name must be a single folder name: $name" 2

common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || die "not inside a git repository"
[[ ${common##*/} == .bare ]] || die "$common is not a .bare repository"
root=${common%/.bare}
target=$root/$name
[[ -d $target ]] || die "no worktree at $target"

default=$(git -C "$root" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)
[[ -z $default || $target != "$root/${default#origin/}" ]] ||
  die "$target is the default branch's worktree, the source for new worktrees' config"

here=$(pwd -P)
[[ $here != "$target" && $here != "$target"/* ]] || die "the current directory is inside $target; cd out first"

changes=$(git -C "$target" status --porcelain)
[[ -z $changes ]] || die "uncommitted changes in $target:
$changes"

branch=$(git -C "$target" symbolic-ref --quiet --short HEAD 2>/dev/null || true)

git -C "$root" worktree remove -- "$target"
say "removed $target"

if command -v doppler >/dev/null && command -v jq >/dev/null; then
  while IFS= read -r scope; do
    [[ -n $scope ]] || continue
    doppler configure unset project config --scope "$scope" --no-check-version >/dev/null
    say "unset doppler scope ${scope#"$target"/}"
  done < <(doppler configure --all --json --no-check-version | jq -r --arg t "$target" '
    keys[] | select(. == $t or startswith($t + "/"))')
fi

if [[ -n $branch ]] && ((!keep_branch)); then
  if git -C "$root" branch -d -- "$branch" >/dev/null 2>&1; then
    say "deleted branch $branch"
  else
    say "kept branch $branch: not merged. If it was squash-merged, check gh pr view $branch, then git branch -D $branch"
  fi
fi
