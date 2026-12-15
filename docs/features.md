# Features

Short git aliases, ready for any machine.

## Aliases

- **What it gives** short commands for common git work, such as `git co`, `git cp` and `git last`.
- **Where** run `git a` to list each alias with what it does. A malformed alias index returns a nonzero status.
- **Commit metadata** `git c` accepts separate or attached `--author` and `--date` values without adding them to the message.
- **Safe commit and push** `git cp` refuses detached HEAD and missing or ambiguous push destinations without staging or committing changes.
- **Safe checkout** `git co` refuses dash-prefixed branch names and extra arguments before checkout or fetch.
- **Safe rebase** `git r` refuses extra arguments before fetching or rebasing.
- **Remote branches** checkout, rebase and reset select the full remote-tracking reference when a tag shares its name. `git r` refreshes the default branch even when the configured fetch refspec excludes it. Current-upstream rebase (`git r -c`) stops when the remote branch has been deleted and supports local upstreams.
- **Limits** each alias starts bash, so it takes about 0.3 s on Windows.

Spec: [git-aliases](../specs/git-aliases.md).

## Preview a hard reset

- **What it gives** `git hr` shows staged and unstaged changes separately, including changes hidden by an unstaged restoration to HEAD, and lists untracked files before asking.
- **Limits** `--dry-run` changes nothing. `--force` deliberately skips confirmation.

Spec: [git-aliases](../specs/git-aliases.md).

## Reset to the default branch

- **What it gives** `git master` (also `git m`, `git main`) fetches and hard resets to the default branch of the remote.
- **Where** run it in any worktree.
- **Limits** it asks before it drops local changes, commits the remote lacks, or commits on a detached HEAD that no branch holds. It stops when another worktree holds the default branch, or when the branch name starts with a dash.

Spec: [git-aliases](../specs/git-aliases.md).

## Switch branch folders

- **What it gives** `git sb` moves the shell into another worktree.
- **Limits** needs the shell function the installer offers, for zsh or PowerShell, and fzf.

Spec: [git-aliases](../specs/git-aliases.md).

## Delete branches and worktrees

- **What it gives** `git db` picks branches and worktrees in fzf and deletes them. `git dbm` prunes each remote, then deletes the ones whose remote branch is gone.
- **Where** the [README section](../README.md#deleting-branches-and-worktrees) lists what stays.
- **Limits** a worktree with changes gets a question first. The main worktree, the current one and locked ones stay. A remote out of reach keeps its own gone branches, with a warning.

Spec: [delete-branches-and-worktrees](../specs/delete-branches-and-worktrees.md).

## Installer

- **What it gives** sets up git config and asks before each change. A second run is safe.
- **Where** `install.sh` on macOS and Linux, `install.ps1` on Windows.
- **Alias cleanup** when `GIT_CONFIG_GLOBAL` selects a config, both installers name it and back it up before removing its aliases.
- **Zsh profiles** newly generated source lines preserve shell metacharacters in the checkout path literally.
- **Windows profiles** new PowerShell profile entries preserve spaces, dollar signs,
  apostrophes and backticks in the checkout path literally.
- **Limits** with no terminal, each question gets a no.

Spec: [git-aliases](../specs/git-aliases.md), [windows-setup](../specs/windows-setup.md).

## Commit checks

- **What it gives** validates the staged snapshot with repo lint and staged formatting checks; unstaged edits and untracked files do not affect the result.
- **Limits** tools that do not run in the original checkout retain the existing skip notice. CI still runs the full checks.

Spec: [git-aliases](../specs/git-aliases.md).

## Releases

- **What it gives** a tagged release such as `v2026.10.30.1` for each push to `main` that passes `lint`. Its notes list the commits since the release before.
- **Where** the [Releases page](https://github.com/workbench-soft/git-aliases/releases).
- **Limits** notes only, with no files to download.

Spec: [releases](../specs/releases.md).
