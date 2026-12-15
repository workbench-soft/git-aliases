# Short git aliases, an installer and tests

## What it does for the person

Everyday git commands needed too much typing. Short aliases replace them, and a single command sets them up on a new machine.

## User flows

- **Install** a single command asks first, copies each file it edits, then sets up the aliases.
- **List** `git a` prints each alias.
- **Wrong call** an alias run without its arguments prints what it needs.

## How it works: modules, files, data

Each entry below names the files it changed.

## Limits

None written down yet.

## Changes

### 2026-12-14 Report alias index read failures

- **Why** A failed `git config` in process substitution can leave `git a` returning success with an empty list.
- **Changes** Keep the config read in the checked pipeline so failures propagate. Preserve normal alias formatting and paging.
- **Checks** Exercise a malformed disposable index and the existing successful listing assertions.

### 2025-09-16 Short git aliases, an installer and tests

Finished on 2025-09-16, before the history reset to one commit. The local backup mirror of `git-aliases` keeps the old commits under `refs/backup/main`.

#### Why

Everyday git commands needed too much typing. Short aliases replace them, and a single command sets them up on a new machine.

#### User flows it touches

- **Install** a single command asks first, copies each file it edits, then sets up the aliases.
- **List** `git a` prints each alias.
- **Wrong call** an alias run without its arguments prints what it needs.

#### Changes

- **`bin/_lib.sh`** added. Later split into `bin/_shared.sh` and `bin/_prune.sh`.
- **`bin/git-cp`** added.
- **`.github/workflows/lint.yml`** added.
- **`bin/git-c`** added.
- **`bin/git-co`** added.
- **`bin/git-r`** added.
- **`install.sh`** added.
- **`lint.sh`** added.
- **`test.sh`** added.
- **`aliases.gitconfig`** added.
- **Other files** 17 more.

#### Steps, in commit order

1. Add git aliases and README (af8ba5b, 2025-09-16)
2. Move aliases into shell scripts, add lint and installer (44fc648, 2025-09-16)
3. Say up front that git a lists the aliases (14cc0e9, 2025-09-16)
4. Install the git sb wrapper and cut the install to one command (826995c, 2025-09-16)
5. Make the installer ask first and keep a backup of every file it edits (12e7ba7, 2025-09-16)
6. Add behaviour tests and a license (ccec3e1, 2025-09-16)
7. Stop assuming the remote is called origin (f595c9e, 2025-09-16)
8. Let a commit message start with a dash, add editorconfig (390b9db, 2025-09-16)
9. Show the arguments when an alias is called without them (fb242a9, 2025-09-16)

#### Docs to update

- `README.md`

#### 2025-10-30 git master asks before it drops commits

- **Why** `git master` reset the default branch to the remote and lost the
  local commits the remote lacked, with no question. In a linked worktree it
  dropped the local changes first, then failed: another worktree held the
  default branch.
- **Changes** `bin/git-master` stops before any change when another worktree
  holds the default branch, and names that folder. It lists the commits the
  remote lacks and asks before the reset. `test.sh` checks both.
- **Steps** 1. this entry. 2. stop early when another worktree holds the
  branch. 3. ask before dropping commits.
- **Docs** the `master` row in `README.md`, `CHANGELOG.md`.

### 2026-11-10 Docs catch up with the app audits

The audits of 2026-11-02 and 2026-11-03 changed what `git master` asks and how the hook checks a commit. The docs still showed the old behaviour.

- **`git master`** on a detached HEAD it lists the commits no branch holds and asks before it drops them. A branch name that starts with a dash stops it, since git would read the name as an option. The fetch uses the full refspec, so a tag of the same name can't stand in for the branch.
- **Hook** `hooks/pre-commit` runs `lint.sh`, oxfmt and markdownlint-cli2, as CI does. A tool that doesn't run in the clone yet gets skipped with a hint.
- **Docs** `docs/features.md`, `docs/user-flows.md`, `docs/architecture.md` and `README.md`.

### 2026-12-06 Resolve remote branches by their full refs

- **Why** A tag named `origin/main` or `origin/feature` can shadow the remote-tracking branch after a successful fetch. Checkout can fail, rebase and reset can select the wrong commit, and the unpushed-commit check can compare against the wrong target.
- **Changes** `git co`, `git r`, `git master` and `git srmb` MUST use `refs/remotes/<remote>/<branch>` when selecting the remote-tracking revision. Existing confirmations and behavior MUST remain intact.
- **Checks** Regression tests MUST create colliding tags and verify checkout, both rebase modes, reset and merge-base selection against the actual remote branch.
- **Docs** Update `docs/features.md`, `README.md` and `CHANGELOG.md`.

### 2026-12-06 Validate the staged commit snapshot

- **Why** A working-copy check can miss an error in the index or reject a valid staged file because of an unstaged edit.
- **Changes** The pre-commit hook MUST validate a temporary snapshot of the Git index, preserve index modes, leave the working tree and index intact, and resolve available mise tools from the original checkout.
- **Checks** Regression tests MUST reject staged errors, accept valid staged content despite unstaged and untracked edits, preserve the index, and propagate lint failures through mise.
- **Docs** Update `README.md`, `docs/features.md`, `CHANGELOG.md` and the resolved TODO.

### 2026-12-07 Reject checkout option-like branch names

- **Why** A local ref starting with a dash can be mistaken for a checkout option.
- **Changes** `git co` MUST reject such names before checkout or fetch and leave HEAD unchanged. Help MUST retain its existing behavior.
- **Checks** A regression test MUST create a local `--detach` ref and verify refusal and unchanged HEAD.
- **Docs** `README.md`, `docs/features.md` and `CHANGELOG.md`.

### 2026-12-07 Commit with a separate author argument

- **Why** `git c --author "Other Person <other@example.com>" message` treats the author as message text, despite the documented flag forwarding.
- **Changes** `git c` MUST consume exactly one value after `--author` and forward both arguments unchanged. The `--author=...` form, ordinary message words and the `--` message delimiter MUST keep their behavior. A missing author value MUST stop before committing.
- **Checks** Test separate and attached values, the message delimiter and missing values in scratch repositories.
- **Docs** Update `README.md`, `docs/features.md`, `CHANGELOG.md` and the resolved TODO.

### Installer confirmation acceptance

- **Checks** The Bash alias-cleanup and zsh-wrapper prompts MUST preserve the original files and create no backups on refusal. On acceptance, each existing file MUST have a byte-identical backup, unrelated configuration MUST survive, and rerunning the wrapper MUST leave the profile unchanged.
- **Scope** These checks cover the optional prompts, not the separate global config linking step or PowerShell installer.

### 2026-12-07 Refresh the default rebase target in restricted clones

- **Why** A clone fetching only a topic branch can retain a stale default remote-tracking ref, so `git r` reports success without rebasing onto new default-branch commits.
- **Changes** `git r` MUST fetch the selected default branch by its full refspec before rebasing, even when the configured fetch refspec excludes it.
- **Checks** A scratch single-branch clone MUST rebase onto a newer default-branch commit without widening its configured fetch refspec.
- **Docs** Update `README.md`, `docs/features.md` and `CHANGELOG.md`.

### 2026-12-08 Commit with a separate date argument

- **Why** `git c --date <date> message` loses the date value when collecting message words.
- **Changes** `git c` MUST forward a separate `--date` value to Git, just as it does for `--author`. Attached values and the `--` message delimiter MUST remain supported. Missing values MUST stop before committing.
- **Checks** Verify the author date, commit message, attached form, delimiter and refusal of missing values in a scratch repository.
- **Docs** Update `README.md`, `docs/features.md` and `CHANGELOG.md`.

### 2026-12-08 Refuse commit-and-push on detached HEAD

- **Why** `git cp` stages and commits before its push fails on a detached HEAD, leaving an unexpected commit with no branch.
- **Changes** `git cp` MUST refuse detached HEAD before staging or committing. Help, normal branches and unborn branches MUST retain their behavior.
- **Checks** A scratch repository MUST verify unchanged HEAD, index and worktree on refusal and successful commit-and-push on a branch.
- **Docs** Update `README.md`, `docs/features.md`, `docs/user-flows.md` and `CHANGELOG.md`.

### 2026-12-07 Check the push destination before committing

- **Why** Without an upstream or a selectable remote, `git cp` can change HEAD and the index before reporting that it cannot push.
- **Changes** Resolve a missing upstream's remote before staging or committing. Refuse missing or ambiguous remotes without changing HEAD, the index or the worktree. Preserve normal upstream and first-push behavior.
- **Checks** Exercise missing and ambiguous remotes with staged and unstaged changes, and verify the normal first and subsequent pushes.
- **Docs** Update `README.md`, `docs/features.md`, `docs/user-flows.md` and `CHANGELOG.md`.

### 2026-12-08 Respect the selected global Git config

- **Why** when `GIT_CONFIG_GLOBAL` selects another file, alias cleanup can inspect or back up the wrong config before Git edits the selected one.
- **Changes** both installers MUST use a nonempty `GIT_CONFIG_GLOBAL` for the optional alias cleanup and its backup, and name the selected file in the confirmation. Refusal MUST leave both files unchanged and create no backup. Acceptance MUST back up the selected file byte for byte, remove its aliases, and preserve unrelated configuration and the ordinary home config.
- **Checks** the isolated Bash acceptance fixture MUST exercise the actual selected config without overriding the installer's resolved path. Windows execution remains a platform-specific acceptance check.

## Safe hard reset

- Help and invalid flags MUST exit before Git runs.
- The default hard reset MUST preview tracked and untracked changes and ask in the terminal; without a terminal it MUST cancel.
- --dry-run MUST make no changes. --force MAY skip the question for deliberate automation, with the same preview.
- The command MUST name the worktree, keep HEAD unchanged and explain that discarded content has no command-level undo.
- The preview MUST distinguish staged changes from unstaged changes, even when they cancel each other out relative to HEAD. A change in either list before reset MUST cancel the operation.
- Acceptance tests MUST independently change the staged, unstaged and untracked lists after the preview and verify refusal before reset or cleanup. They MUST preserve HEAD and the affected index and worktree content.

## Branch picker text contrast

- `git sb` MUST display worktree paths and the current-worktree label without hard-coded ANSI foreground colours, respecting the user's fzf palette.
- The picker MUST retain textual worktree identification and cancel without switching branches.
- Branch enumeration failures MUST exit nonzero before opening the picker. The picker MUST treat fzf statuses 1 (no match) and 130 (cancellation) as no-op success, but preserve other error statuses.
- Regression tests MUST cover enumeration failure, picker failure and cancellation without changing the checked-out branch.
- A regression test MUST capture the picker input with a forced shared palette and verify that no ANSI escapes appear.

### 2026-12-14 Refuse surplus checkout arguments

- **Why** `git co <branch> <extra>` silently switches to the first branch and discards the extra argument.
- **Changes** Accept exactly one branch name. Surplus arguments MUST print usage and exit before checkout or fetch. Keep existing help and dash-prefix rejection.
- **Checks** Test a local and remote branch with surplus arguments. Verify the current branch stays unchanged and the remote branch is not fetched.
- **Docs** Update `README.md`, `docs/features.md` and `CHANGELOG.md`.

### 2026-12-14 Share explicit and default rebase execution

- **Changes** `git r` MUST resolve its target before the shared exact-branch fetch and rebase path. Current-upstream mode (`-c`) MUST retain its existing behavior.
- **Checks** A missing remote branch MUST fail without rebasing onto a stale local tracking ref. Existing default and explicit branch checks MUST pass.

### 2026-12-15 Refuse rebasing onto a deleted upstream

- **Why** `git r -c` can successfully rebase onto a stale tracking ref after its remote branch is deleted because a normal fetch does not prune it.
- **Changes** Fetch the configured remote upstream by its exact ref and rebase onto the fetched commit only after a successful fetch. Preserve local upstream support; a failed fetch MUST leave HEAD unchanged.
- **Checks** Cover deleted remote upstreams, unchanged HEAD on failure, existing fork upstreams and local upstreams in scratch repositories.

### 2026-12-15 Preserve staged comparison errors

- **Why** `git cp` treats every nonzero staged diff status as a change, even when Git cannot compare the index.
- **Changes** Only status 1 means staged changes. Other failures MUST stop before commit or push and preserve Git's exit status.
- **Checks** Inject a failed staged comparison and verify its diagnostic, exit status and absence of commit or push. Preserve existing successful push behavior.

### 2026-12-15 Quote the zsh installer source path

- **Why** Double quotes in the generated profile line allow shell expansion of a literal checkout path when the profile loads.
- **Changes** Newly generated zsh source lines MUST quote the path as one literal shell word. Preserve confirmation, backups and idempotence; do not rewrite previously installed profiles silently.
- **Checks** Exercise a generated source command with spaces, dollar signs, backticks and both quote characters. Preserve the existing installer acceptance checks.
