# Recovery and conversion

## Convert a normal clone

1. List what exists only in the old clone:

   ```bash
   git -C <old> for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads
   git -C <old> status --short
   git -C <old> stash list
   ```

   A branch with no upstream, or one marked `ahead`, has unpushed commits. Commit uncommitted changes and stashes to a branch first, because neither moves across.
2. Run `scripts/clone.sh <url> <new>` with a `<new>` that does not exist yet.
3. Bring each branch from step 1 across without pushing it:

   ```bash
   git -C <new> fetch <old> <branch>:<branch>
   ```

   If `origin/<branch>` exists, also run `git -C <new> branch --set-upstream-to=origin/<branch> <branch>`.
4. Copy untracked config, such as `.env`, from `<old>` into `<new>/main`.
5. Leave `<old>` in place. Deleting it is the user's call.

Done when every branch from step 1 appears in `git -C <new> branch` at the same commit as in `<old>`.

## Check the layout

From `<repo>`:

```bash
git rev-parse --is-bare-repository        # true
git config --get remote.origin.fetch      # +refs/heads/*:refs/remotes/origin/*
git config --get worktree.useRelativePaths  # true
git symbolic-ref refs/remotes/origin/HEAD # refs/remotes/origin/<default>
```

When `origin/HEAD` is missing, run `git remote set-head origin --auto`. `new-worktree.sh` needs it for its default base.

## Stale entries

`git worktree list` shows a path whose folder is gone. Inspect first:

```bash
git -C <repo> worktree prune --dry-run --verbose
```

Confirm each listed folder is really deleted, not on a disk that is unmounted. Then run `git -C <repo> worktree prune --verbose`.

## Moved folders

With `worktree.useRelativePaths`, moving the whole `<repo>` folder needs no fix. After moving a single worktree, or on a root made without relative paths, run `git -C <repo> worktree repair <new-path>...`. Done when `git worktree list --verbose` shows each worktree at its real path and `git -C <path> status` works in each.
