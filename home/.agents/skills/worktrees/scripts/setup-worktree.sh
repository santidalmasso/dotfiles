#!/usr/bin/env bash
# Prepare a new worktree: copy local config, mirror Doppler scopes, install dependencies.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: setup-worktree.sh [--no-install] <worktree> [source]

Prepares <worktree> from [source], which defaults to the worktree of the
remote's default branch (<repo>/<default-branch>).

  1. Copies git-ignored local config from source to the same relative path:
     .env, .env.*, *.local.env and .clasp*.json, plus one glob per line from
     <repo>/.worktree-copy. A pattern with a slash matches the whole path,
     one without matches the file name. A .worktree-copy line may also name
     a git-ignored folder, such as apps/web/certs, to copy it whole. Files
     and folders already present are kept.
  2. Copies every Doppler scope under source to the same path in worktree.
     With no scope under source, runs `doppler setup --no-interactive` when
     the worktree has a doppler.yaml.
  3. Installs dependencies with the package manager whose lockfile is at the
     worktree root (pnpm, bun, yarn or npm). --no-install skips this.
EOF
}

die() {
  printf 'setup-worktree: %s\n' "$1" >&2
  exit "${2:-1}"
}

say() {
  printf 'setup-worktree: %s\n' "$1" >&2
}

install=1
case ${1:-} in
  -h | --help) usage; exit 0 ;;
  --no-install) install=0; shift ;;
esac
if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage >&2
  exit 2
fi

dest=$(cd "$1" && pwd -P) || die "not a directory: $1"
common=$(git -C "$dest" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || die "not inside a git repository: $dest"
[[ ${common##*/} == .bare ]] || die "$common is not a .bare repository"
root=${common%/.bare}

if [[ -n ${2:-} ]]; then
  src=$(cd "$2" && pwd -P) || die "not a directory: $2"
else
  default=$(git -C "$root" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null) ||
    die "origin/HEAD is not set; run: git -C $root remote set-head origin --auto"
  src=$root/${default#origin/}
fi

copy_config() {
  local default_patterns=('.env' '.env.*' '*.local.env' '.clasp*.json')
  local listed_patterns=()
  local line
  if [[ -f $root/.worktree-copy ]]; then
    while IFS= read -r line || [[ -n $line ]]; do
      [[ -z $line || $line == \#* ]] || listed_patterns+=("${line%/}")
    done <"$root/.worktree-copy"
  fi

  local path pattern copied=0
  local patterns=()
  while IFS= read -r -d '' path; do
    if [[ $path == */ ]]; then
      path=${path%/}
      patterns=(${listed_patterns[@]+"${listed_patterns[@]}"})
    else
      patterns=("${default_patterns[@]}" ${listed_patterns[@]+"${listed_patterns[@]}"})
    fi
    for pattern in ${patterns[@]+"${patterns[@]}"}; do
      if [[ $pattern == */* ]]; then
        [[ $path == $pattern ]] || continue
      else
        [[ ${path##*/} == $pattern ]] || continue
      fi
      if [[ ! -e $dest/$path ]]; then
        mkdir -p "$(dirname "$dest/$path")"
        cp -Rp "$src/$path" "$dest/$path"
        say "copied $path"
        copied=$((copied + 1))
      fi
      break
    done
  done < <(git -C "$src" ls-files -z --others --ignored --exclude-standard --directory --no-empty-directory)
  ((copied > 0)) || say "no new local config to copy from $src"
}

mirror_doppler() {
  command -v doppler >/dev/null || return 0
  command -v jq >/dev/null || { say "jq not found; skipping Doppler"; return 0; }

  local scopes
  scopes=$(doppler configure --all --json --no-check-version | jq -r --arg src "$src" '
    to_entries[]
    | select(.key == $src or (.key | startswith($src + "/")))
    | select(.value["enclave.project"] != null)
    | [.key, .value["enclave.project"], (.value["enclave.config"] // "")]
    | @tsv')

  if [[ -z $scopes ]]; then
    if [[ -f $dest/doppler.yaml ]]; then
      say "no Doppler scopes under $src; running doppler setup from doppler.yaml"
      (cd "$dest" && doppler setup --no-interactive --no-check-version >/dev/null) ||
        say "doppler setup failed; run it in $dest"
    fi
    return 0
  fi

  local scope project config target
  while IFS=$'\t' read -r scope project config; do
    target=$dest${scope#"$src"}
    if [[ -n $config ]]; then
      doppler configure set "project=$project" "config=$config" --scope "$target" --no-check-version >/dev/null
    else
      doppler configure set "project=$project" --scope "$target" --no-check-version >/dev/null
    fi
    say "doppler ${target#"$dest"/}: $project/$config"
  done <<<"$scopes"
}

install_deps() {
  local cmd
  if [[ -f $dest/pnpm-lock.yaml ]]; then cmd=(pnpm install)
  elif [[ -f $dest/bun.lock || -f $dest/bun.lockb ]]; then cmd=(bun install)
  elif [[ -f $dest/yarn.lock ]]; then cmd=(yarn install)
  elif [[ -f $dest/package-lock.json ]]; then cmd=(npm install)
  else return 0
  fi
  say "running ${cmd[*]}"
  (cd "$dest" && "${cmd[@]}")
}

if [[ $src == "$dest" ]]; then
  say "worktree is the source; skipping config and Doppler"
elif [[ ! -d $src ]]; then
  say "source not found: $src; skipping config and Doppler"
else
  copy_config
  mirror_doppler
fi

((install)) && install_deps
say "ready: $dest"
