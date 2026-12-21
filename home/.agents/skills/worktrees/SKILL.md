---
name: worktrees
description: Git worktrees in a `.bare` repository root, one folder per branch. Use when cloning a repo for worktrees, creating, reviewing a branch in, or removing a worktree, or fixing broken worktree links.
---

# Worktrees

Each repository is one root folder. Git's database lives in `.bare`, and every branch in progress is a worktree folder beside it.

```text
<repo>/
  .bare/    git database, shared by every worktree
  .git      a file containing "gitdir: ./.bare"
  main/     worktree for the default branch
  <name>/   one worktree per branch in progress
```

Run worktree commands (`git worktree add`, `list`, `remove`, `git fetch`) from `<repo>`. Run everything else (edit, install, build, commit, push) inside a worktree. `<repo>` holds no source files, so `git status` there fails.

The scripts below live in this skill's `scripts/` folder. Call them by absolute path.

## Clone a repository

```bash
scripts/clone.sh <url> [dir]
```

`dir` defaults to the repository name. Done when `git -C <dir> worktree list` shows `<dir>/main` (or the remote's default branch) and `git -C <dir>/main status --short --branch` shows it tracking `origin`.

Use `clone.sh` for this layout, not `git clone --bare`. A bare clone copies every remote branch as a local branch with no upstream, and those copies go stale on the next fetch. `clone.sh` keeps only the default branch local, so every other branch comes fresh from `origin`. It also sets `push.autoSetupRemote`, so the first `git push` of a new branch creates it on `origin`.

To move an existing normal clone into this layout, read [`references/recovery.md`](references/recovery.md).

## Create a worktree

```bash
scripts/new-worktree.sh <name> <branch> [base]
```

Run it from `<repo>` or from any worktree in it. It fetches, picks the branch (`--help` gives the order), creates `<repo>/<name>`, and prints that path on stdout. The base defaults to `origin/HEAD`, the remote's default branch as of this fetch.

A new worktree has only tracked files. Prepare it before running anything in it:

```bash
scripts/setup-worktree.sh <repo>/<name>
```

It copies git-ignored local config (`.env*`, `.clasp*.json`, globs listed in `<repo>/.worktree-copy`) and the Doppler scopes from the default branch's worktree, then installs dependencies by lockfile. `--help` gives the details.

Done when `git -C <repo>/<name> status --short --branch` shows the expected branch and `setup-worktree.sh` ends with `ready:`.

A branch can be checked out in only one worktree. When `git` reports the branch is already used by another worktree, work in that one (`git worktree list` shows where).

## Review a branch

```bash
scripts/review-worktree.sh <branch> [name]
```

It creates `<repo>/<name>` detached at `origin/<branch>`, with no local branch, and prints the path. Prepare it with `setup-worktree.sh` as above.

## Remove a worktree

Commit or push every change `git -C <repo>/<name> status --short` lists, and ask the user before discarding any. Then, from `<repo>` or another worktree:

```bash
scripts/remove-worktree.sh <name>
```

It refuses a dirty worktree or one containing the current directory, unsets the worktree's Doppler scopes, runs `git worktree remove`, and deletes the branch with `git branch -d`. An unmerged branch stays. After a squash merge, confirm with `gh pr view <branch>` and use `git branch -D`. Keep an unmerged branch unless the user says to drop it.

Done when `<repo>/<name>` is gone and `git -C <repo> worktree list` no longer shows it.

## Recovery

Read [`references/recovery.md`](references/recovery.md) when converting a normal clone, when `git worktree list` shows a path that no longer exists, or when a worktree or the root has moved.
