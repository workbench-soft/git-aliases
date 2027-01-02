# git-aliases

Short git aliases in one repo, ready for any machine. Run `git a` to list each
alias with what it does.

Each alias is a shell script in [bin/](bin).
[aliases.gitconfig](aliases.gitconfig) maps each alias name to its script, one
line per alias.

## Install

Clone the repo to any folder and run the installer for your system. The
installer stores the folder path, so the aliases run from the clone itself.

The installers ask before each change. A file they edit first gets a copy at
`<file>.bak.<timestamp>`. Answer no to each question and only the git config
steps run. A second run is safe.

Both installers do these steps:

- **Git config** set `gitaliases.dir` and `include.path` in `~/.gitconfig`.
- **Old aliases** offer to remove an `[alias]` section from `~/.gitconfig`.
  Aliases there beat the ones from the repo. If `GIT_CONFIG_GLOBAL` names another
  file, both installers inspect, name and back up that file instead.
- **`git sb`** offer to load a shell function so `git sb` can change folder.
  [The reason](#why-git-sb-needs-a-shell-function).
- **Hooks** set `core.hooksPath` to [hooks/](hooks), so each commit here runs
  lint on a temporary snapshot of the Git index. Unstaged edits and untracked
  files stay outside the checks.
- **Check** warn when git is older than 2.36, then run `git a` to prove the
  install worked.

### macOS and Linux

```sh
git clone git@github.com:workbench-soft/git-aliases.git ~/.git-aliases && ~/.git-aliases/install.sh
```

- **Shell** `install.sh` adds a line to `~/.zshrc` that sources
  [shell/git-sb.zsh](shell/git-sb.zsh).
- **Old wrapper** when `~/.zshrc` holds its own `git()` wrapper, the installer
  prints its line number. The old block stays, and you can delete it.
- **fzf** `git sb` and `git db` need it: `brew install fzf`.

### Windows

Install [Git for Windows](https://gitforwindows.org) first:
`winget install Git.Git`. The aliases run in its bash. In PowerShell, run:

```powershell
git clone git@github.com:workbench-soft/git-aliases.git "$HOME\.git-aliases"; powershell -ExecutionPolicy Bypass -File "$HOME\.git-aliases\install.ps1"
```

- **Shell** `install.ps1` adds a line to `$PROFILE` that dot-sources
  [shell/git-sb.ps1](shell/git-sb.ps1). Windows PowerShell and PowerShell 7
  each have a profile, so run it from each one you use.
  New profile entries preserve spaces, dollar signs, apostrophes and backticks
  in the checkout path literally.
- **Execution policy** `Restricted`, the Windows default, skips `$PROFILE`.
  The installer warns about it. To allow the profile:
  `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.
- **fzf** `git sb` and `git db` need it: `winget install junegunn.fzf`.
- **Line endings** [.gitattributes](.gitattributes) keeps the scripts on LF.
  Git for Windows checks files out with CRLF by default, and bash fails on CRLF.

### Windows cleanup launcher

In File Explorer, select `Clean up worktrees.lnk` in this clone and press Enter
(or double-click it). You can also open
[cleanup-worktrees.cmd](cleanup-worktrees.cmd) directly. The installer and the
first launcher run create the local shortcut with a custom Git cleanup icon.
Run the launcher again to recreate the shortcut after moving the clone.

Choose a Git repository in the folder picker with the keyboard or mouse.
You can also drag its folder onto `cleanup-worktrees.cmd`.

To skip the folder picker, run the launcher from PowerShell with the repository
path (replace the example paths with your own):

```powershell
& 'C:\path\to\git-aliases\cleanup-worktrees.ps1' -Repository 'C:\path\to\repo'
```

This still runs the interactive cleanup and confirmation prompts. The launcher runs this clone's `git dbm` in that
repository and keeps its confirmation prompts and output visible.
A deleted upstream is not proof of a merged PR; review the candidates before
confirming deletion.

### Update

```sh
git -C ~/.git-aliases pull
```

PowerShell takes the same command. The installer doesn't need a second run.

## Why `git sb` needs a shell function

`git sb` can pick a branch that sits in another worktree. A git alias runs as a
child process and can't change the folder of the shell above it. So the alias
prints `__cd__ <path>`, and a shell function runs the `cd`:

- **zsh** [shell/git-sb.zsh](shell/git-sb.zsh).
- **PowerShell** [shell/git-sb.ps1](shell/git-sb.ps1).

The function also moves the VS Code window there. That needs the `code` CLI on
PATH: in the VS Code palette, run "Shell Command: Install 'code'". With
`"git.detectWorktrees": true` VS Code lists worktrees as well.

`git sb` works without the function too. It then prints the path and stays put.

The branch picker uses the configured fzf text colours for branch names and
worktree paths, with a text label for the current worktree.

## The aliases

`git a` prints this list, taken from the comments in the scripts. An alias that
needs arguments prints them when you call it with none:

```console
$ git cp
usage: git cp [-f] [-p] [-s] [--] <message>

  -f  push with --force-with-lease
  -p  skip the commit and push hooks
  -s  skip staging, commit whatever is staged already
  --  makes everything after it message, even if it starts with a dash
```

`-h` prints the same text. Git adds a line about the alias above it. That line
comes from git, and the script doesn't print it.

| Alias                 | What it does                                                                                                    |
| --------------------- | --------------------------------------------------------------------------------------------------------------- |
| `a`                   | List each alias with its description                                                                            |
| `b`                   | Print the current branch name                                                                                   |
| `c`                   | Commit, with the arguments joined into the message. Flags go to `git commit`, and `--` makes the rest message   |
| `cb`                  | Create a branch, the name turned into lowercase-with-hyphens                                                    |
| `co`                  | Check out a branch, and fetch it from origin when it isn't local yet                                            |
| `cp`                  | Stage all, commit, push. `-f` force-with-lease, `-p` skip hooks, `-s` skip staging, `--` makes the rest message |
| `db`                  | Pick branches and worktrees in fzf (TAB for several), then delete them                                          |
| `dbm`                 | Prune the remotes, then offer to delete branches and worktrees whose upstream is gone                           |
| `hr`                  | Preview a hard reset and untracked cleanup, then confirm; --force applies without asking                        |
| `last`                | Show the last commit with its diff                                                                              |
| `m`, `main`, `master` | Drop local changes and unpushed commits (after a question), fetch, hard reset to the default branch             |
| `p`                   | Pull with rebase from the remote branch of the same name                                                        |
| `r`                   | Fetch and rebase onto the default branch. `-c` uses the upstream, or pass a branch                              |
| `sb`                  | Pick a local branch in fzf and switch to it, worktrees included                                                 |
| `sr1`                 | Undo the last commit, and keep its changes staged                                                               |
| `srmb`                | Soft reset to the merge base with the default branch, and keep the changes staged                               |

`git cp` needs a branch. On a detached HEAD it stops before staging or
committing, so switching to a branch and trying again keeps the changes intact.
If the branch has no upstream, `git cp` also checks that it can select a remote
before staging or committing. Add a remote or configure an upstream and retry.

### Pull from a branch or rebase onto its upstream

`git p` pulls the branch with your current branch's name and rebases onto it.
It uses `origin` if present, or the only remote if `origin` is missing. It works
without an upstream configured. If multiple remotes exist without `origin`,
it stops and reports that the choice is ambiguous.

Use `git r -c` to fetch and rebase onto the upstream configured for your current
branch. This follows a different branch name or a different remote if that is
what the branch tracks.
A deleted remote upstream stops the rebase instead of using a stale tracking ref.

### Specify a commit author

`git c --author "Other Person <other@example.com>" message` passes the author
value to Git. The `--author=...` form works too. Put `--` before a message
that starts with a dash. A separate `--date` value or `--date=...` sets the
commit author date without adding it to the message.

### Discarding local work safely

Use git hr --help before a reset: help and invalid options change nothing.
Run git hr --dry-run to see the worktree, staged and unstaged changes and untracked
files/folders affected. Plain git hr shows the same preview and asks in the
terminal. Declining, or running without a terminal, keeps the work unchanged.

Automation can deliberately use git hr --force. This skips the question but
still prints the preview. The reset discards staged and unstaged changes and
deletes untracked files. Ignored files and nested repositories stay unless they
block a tracked path. Commit or copy work first; this command has no undo for
discarded files.

### Deleting branches and worktrees

`db` and `dbm` label each entry `[branch]` or `[worktree]`. A worktree entry
shows its folder. `db` also offers detached worktrees, which have no branch.
`dbm` lists only branches whose upstream was deleted.
The `db` picker shows its keyboard controls: Tab to select multiple entries,
Enter to delete the selected entries and Esc to cancel without deleting them.

- **Cleanup** git deletes the worktree folder and its metadata, then the
  branch. The branch takes its reflog and config with it. A dev server that
  writes into the folder can leave the folder behind. The alias then deletes
  it, or warns with the ids of the processes that hold it.
- **Questions** the alias first deletes each entry git allows without
  `--force`. At the end it asks once per worktree git refused. Yes retries with
  `--force` and loses uncommitted changes and untracked or ignored files. No
  keeps that worktree and its branch.
- **Unpushed work** before it deletes, the alias names each branch with
  commits on no remote, such as `feature-x (2)`, and asks once. No keeps
  those branches. A branch whose upstream is gone counts as pushed.
- **One call** the plain branches go in one `git branch -D`, so 50 take
  about 1.6 s.
- **Failures** a failed entry prints a warning, and the rest still go. The
  alias then exits with 1.
- **Protected** the main worktree, the current one and locked ones stay, and
  their branches too. A worktree whose folder holds another worktree stays. A
  branch stays while another worktree has it checked out.
- **Shared data** the stash, remote branches and git objects stay in the repo.
  Git's garbage collection deals with unreachable objects. Outside caches and
  editor sessions stay as they are.

`dbm` took over from the old `dwm` alias.

The remote is `origin`, or the single remote when it has another name. The
default branch comes from `<remote>/HEAD`, then `master`, then `main`. When
`<remote>/HEAD` is missing, run `git remote set-head origin --auto`.
The checkout, rebase and reset aliases use full remote-tracking refs so a tag
such as `origin/main` cannot stand in for the branch.
`git r` also refreshes the default branch when a single-branch clone excludes it
from its usual fetch refspec.
`git co` refuses branch names beginning with a dash rather than passing them
as checkout options. It accepts exactly one branch name. Extra arguments
print usage without switching branches or fetching a remote branch.

## Adding or changing an alias

1. Write `bin/git-<name>`: `#!/usr/bin/env bash`, then a `#` comment on what
   it does, then `set -euo pipefail`.
2. Source `bin/_shared.sh` for the helpers: `trace_run` (print a command, then
   run it), `trace`, `ask_yes`, `abort`, `need_command`, `pick_remote`,
   `remote_head_branch`. The delete aliases also source `bin/_prune.sh`.
3. Run `chmod +x bin/git-<name>`. On Windows:
   `git update-index --add --chmod=+x bin/git-<name>`.
4. Add a line to `aliases.gitconfig`, in sorted order.
5. Add a row to the table above.
6. Add a check to `test.sh` when the alias does something worth pinning down.

## Checks

```sh
mise install     # the pinned shellcheck, shfmt, oxfmt and markdownlint-cli2
mise run lint    # lint.sh, oxfmt --check and markdownlint-cli2, as CI runs them
mise run e2e     # behaviour: every alias against a throwaway repo
```

On Windows, run them from Git Bash.

`lint.sh` fails when a script:

- **Comment** has no description comment on line 2.
- **Shape** isn't executable or lacks `set -euo pipefail`.
- **Links** has no alias, or its alias has no README row.
- **Alias lines** drift from their fixed shape.

NTFS has no exec bit, so on Windows `lint.sh` reads the mode git stored.

With [shellcheck](https://www.shellcheck.net) and
[shfmt](https://github.com/mvdan/sh) installed, `lint.sh` runs them too. With
PowerShell installed, it parses the `.ps1` files. To fix the formatting of the
shell scripts and the Markdown:

```sh
mise run format
```

`test.sh` builds disposable repos and an isolated Git config in a temp folder. It commits, pushes and
resets for real there, and your own files stay untouched. On Windows it skips
the folder name with a tab and a newline, since NTFS rejects it.

`install.sh` sets `core.hooksPath` to [hooks/](hooks), so `lint.sh`, oxfmt and
markdownlint-cli2 run before each commit, and `mise run lint` before each push. The commit hook skips a tool that doesn't
run in the clone yet, until `mise trust && mise install`. The push hook skips the lint when mise isn't installed. GitHub Actions runs
the same checks, including Linux and Windows E2E, on each push to main.
Dependabot PRs run those checks before the shared verified merge workflow.
Ordinary PRs keep the existing branch-check switch.
Release starts from main pushes independently of lint. It tags the commit as a release such as
`v2026.10.30.1`. Its notes on the [Releases page](https://github.com/workbench-soft/git-aliases/releases)
list the commits since the release before.

## Uninstall

```sh
git config --global --unset gitaliases.dir
git config --global --unset include.path 'git-aliases.*/aliases\.gitconfig$'
```

PowerShell takes the same commands. Then:

1. Remove the line that loads `git-sb.zsh` from `~/.zshrc`, or `git-sb.ps1`
   from `$PROFILE`.
2. Delete the clone.

## License

[MIT](LICENSE).
