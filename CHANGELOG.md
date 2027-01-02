# Changelog

## Unreleased

- **CI** run Linux and Windows checks before merging verified Dependabot updates.

- **Worktree cleanup safety** Keep changed files when Git cannot list its worktrees.

- **Branch cleanup safety** Keep a branch and its worktree when Git cannot check for unpushed commits. The other selected branches can still be cleaned up.

- **Installer safety** Quote newly generated zsh profile source paths literally so shell metacharacters in the checkout directory are not interpreted.

- **Rebase architecture** Resolve the upstream remote name and ref together in `git r -c`, retaining local, missing and deleted upstream handling.

- **Commit and push reliability** `git cp` stops before committing or pushing when the staged comparison fails, preserving Git's error status.

- **Safe default-branch reset** `git master` stops before checkout or reset when Git cannot inspect local changes, preserving staged and unstaged edits.

- **Branch picker reliability** `git sb` now reports branch enumeration and fzf failures instead of treating them as successful cancellation.

- Expose the disposable Git repository and installer tests as `mise run e2e` on Windows and Linux.

- **Current-upstream rebase** Stop when the configured remote upstream has been deleted instead of silently rebasing onto a stale tracking ref. Preserve local upstream support.

- **Safe rebase** `git r` refuses extra arguments before fetching or rebasing.

- Separate alias-index and script-contract lint checks from the lint entry point without changing diagnostics or tool checks.

- **Alias listing reliability** Report a malformed alias index as a failed command rather than a successful empty listing.

- **Rebase architecture** Share the fetch-and-rebase path between explicit and default branch targets, with regression coverage for a failed fetch leaving HEAD unchanged.

- **Installer architecture** Separate file backups and zsh profile migration from Bash installation orchestration. Keep prompts and existing behavior, with regression coverage for declining, accepting and rerunning legacy wrapper migration.

- **CI pre-commit tests** Resolve the fixture tools directory once and read fixture files with Bash instead of launching `cat`, retaining all staged-content and working-copy assertions.

- **Safe checkout** `git co` prints usage for extra arguments before switching or fetching a branch.

- **Remote fetch architecture** Share the exact branch refspec across checkout, rebase and default-branch reset; keep tag collision, single-branch clone and remote rewind coverage.

- **CI PowerShell tests** Reuse the executable picker fixture and native wrapper path for the second worktree selection, avoiding three redundant process starts while retaining the Unicode path check.

- **Prune menu performance** Find gone-upstream branches in one sorted Git ref enumeration instead of scanning the local branches twice; keep menu ordering and worktree safeguards unchanged.

- **CI installer tests** Capture the alias listing once for both its count and description assertions instead of launching the same command twice.

- **CI test startup** Write constant settings in the isolated test Git configuration without four extra Git processes; keep Git's path quoting for dynamic values.

- **Release workflow** Pin the shared change-detection action to a reviewed commit and keep the checkout token out of the local Git config.

- **Prune architecture** Separate read-only picker inventory, unpushed-commit protection and worktree removal operations while keeping the existing deletion flow.

- Explain which remote branch `git p` and `git r -c` use.

- **Release queue** Keep skipped Release runs from displacing a pending publish job. Eligible releases still publish one at a time.

- **Remote selection checks** Keep remote helpers in their own module so the Linux source-line gate can run the existing regression checks and timing comparison.

- **Remote selection** Avoid starting `grep` to count remote names when `origin` is missing. Preserve the single-remote fallback, ambiguity refusal and origin preference.

- `git db` shows Esc as the cancel key; regression coverage checks that cancellation preserves branches and worktrees.

- **Branch picker accessibility** Use the configured fzf text colours for worktree paths and the current-worktree label instead of fixed grey.

- **Windows cleanup accessibility** Document keyboard activation and a direct repository path without bypassing confirmation.

- **Windows installer tests** Exercise the selected global config, refusal, exact backup, accepted cleanup and rerun through the PowerShell installer functions in disposable files.

- **Windows installer compatibility** Quote new PowerShell profile paths literally, including dollar signs, apostrophes and backticks; exercise the saved profile in a disposable checkout.

- **Installer backup** Respect `GIT_CONFIG_GLOBAL` in both installers when asking about and backing up clashing aliases.

- **Safe commit and push** `git cp` checks the push destination before staging or committing when the branch has no upstream.

- **Safe commit and push** `git cp` refuses a detached HEAD before staging or committing changes.

- **Commit date** `git c --date` forwards a separate date value instead of adding it to the message.

- **Fresh rebase target** `git r` fetches the default branch even when a single-branch clone excludes it from its configured fetch refspec.

- **Installer tests** Cover refusal, exact backups, accepted alias cleanup and idempotent zsh profile updates in isolated fixtures.

- **Safe reset tests** Independently cover staged and unstaged list changes during confirmation, including preservation of HEAD, the index and worktree.

- **Commit author** `git c --author` forwards a separate author value instead of adding it to the commit message.

- **Safe checkout** `git co` rejects dash-prefixed branch names without changing HEAD.

- **Safe reset** Preview staged and unstaged changes separately so an unstaged restoration cannot hide changes in the index.

- **Staged commit checks** The pre-commit hook validates the Git index snapshot instead of the working copy, preserving unstaged edits and rejecting errors in the actual commit.

- **Unambiguous remote branches** `git co`, `git r`, `git master` and `git srmb` select the actual remote-tracking branch even when a tag has the same name. Checkout, rebase and reset use the intended revision.

- **Safe reset** Help never changes files. git hr previews and asks before discarding work; --dry-run only previews and --force explicitly applies for automation.

- **Clean checkout** `cleanup-worktrees.cmd` sat in git with CRLF ends while `.gitattributes` stores LF, so every clone showed it as changed and blocked the workspace pull. It now sits in git with LF and checks out with CRLF as before.
- **No release for docs** Release runs the shared `affected` step of `workbench-soft/ci` with `since: release`, so a push that changed only Markdown or `docs/` since the last tag cuts no release. Proof with `affected.ts --since release`: code commit `e85cebb` gives `run=true`, docs commit `b101951` gives `run=false`.
- **Safer, faster db and dbm** they ask once before deleting branches with commits on no remote, and delete plain branches in one call.
- **Readable grey** faint text uses colour 244, about 5:1 on black.
- **Release notes** plain subjects that start with Add, Fix, Faster or Speed up land under New, Fixes and Faster, and `Co-Authored-By` lines stay out.

- **Tests on Linux** `test.sh` runs on the Ubuntu runner too: it stubs fzf as a script on `PATH`, since dash drops an exported bash function.

- **Older runs stop on GitHub** a newer push to `main` cancels the Checks and the release build of the older commit through `concurrency`, with the local-ci page off too.

- **Push hook** a clone without mise pushes with a note, as the commit hook skips its missing tools.
- **git a** the list stays on the screen after `q`, and a list that fits the screen prints without a pager, as `git log` does.
- **git r** `-c` fetches the remote the upstream sits on, so a fork branch that tracks the original rebases onto its newest commits. `git r <branch>` works in a `--single-branch` clone.

- **Lint before the push** `hooks/pre-push` runs `mise run lint`, so a lint or format error stays on the PC instead of failing Checks on `main`.

- **Docs** the features, flows and README describe the detached HEAD question of `git master`, the prune per remote of `git dbm`, the hook checks and the `workflow_run` release.

- **CI** Release starts on `workflow_run` once lint passes on `main`, one at a time. No job holds a runner while it waits.

- **Parallel release builds** releases build beside checks after a push. Only publication waits for matching checks; open PRs hold no build.
- **CI** the Release workflow follows the `repo-ci` template: `gh release create` makes the tag, so a failed publish leaves no stray tag. Stale comments and the agent rules pasted into the docs are gone.

- **git p, git co, git master** fetch the branch even when a tag has the same name, and git co works in a `--single-branch` clone.
- **git dbm** prunes every remote, so a branch gone from a fork remote shows up too. A remote out of reach gets a warning, and the rest go on.
- **PowerShell** the `git` function passes piped input on to git, so `Get-Content x.patch | git apply` works.
- **git sb** in PowerShell moves to a worktree folder with a non-ASCII name.
- **git p** looks up the remote once.
- **CI** the pre-commit hook runs oxfmt and markdownlint on the staged files, as CI does. The lint job pins mise and node, keeps its token out of `.git/config`, and Dependabot bumps the pinned actions.

- **CI** spec entries may repeat their Changes heading, and mise installs npm tools with npm, so oxfmt runs on Windows.
- **CI** Release waits while a PR of an agent session is open, so the last merge of a batch releases them all.
- **Docs** each heading of `docs/features.md` links its spec, and each feature that had no spec got one.
- **Markdown** markdownlint-cli2 lints the docs in `mise run lint`.

- **CI** the Windows lint job uses a fresh mise cache. The old one held an oxfmt install that failed with a missing tinypool package.
- Specs: one file per feature under `specs/`, with each dated spec moved in as an entry under `## Changes`.
- **Agent docs** `AGENTS.md` states each rule with MUST, SHOULD or MAY.
- **Architecture decisions** `docs/architecture.md` gets a Decisions section. Each big choice names its reason, its cost and the rivals it beat.

- **Format** oxfmt formats the Markdown, and CI checks it next to `lint.sh`.

- **Lint tools** the README installs shellcheck and shfmt through `mise install`, on Windows and macOS both.
- **Releases** each push to `main` that passes `lint` gets a GitHub release such as `v2026.10.30.1`. Its notes list the commits since the release before.
- **Public** the repo is open source. CI runs on GitHub runners, Linux and Windows, in place of the Windows PC. `mise.toml` pins shellcheck and shfmt.
- **Docs** `docs/user-flows.md` walks through each flow. `docs/architecture.md` says bash and shows the path of one call.
- **CI** stops a job after 20 minutes. A normal run takes about 1 minute.
- **CI** pins `actions/checkout` to the v5.1.0 commit, so a moved tag can't run new code on the Windows PC runner.
- **Lint** runs in about 7 s in place of 17 s on Windows, best of 4 runs, so the pre-commit hook waits less.
- **install.sh** in Git Bash finds its own `include.path` on a second run, and adds no copy.
- **install.sh** in Git Bash finds the aliases `~/.gitconfig` sets itself, and offers to remove them.
- **Questions** with no terminal attached, each question gets a no without the "/dev/tty: No such device or address" error.
- **git sb** in zsh and PowerShell prints what `git checkout` says, such as "Your branch is up to date".
- **git sb** leaves colour out of its menu when `NO_COLOR` is set.
- **git cb** turns a name part ending in `.lock`, which git refuses, into `-lock`: `git cb "Update yarn.lock"` makes `update-yarn-lock`.
- **git master** lists the local commits the remote lacks and asks before it drops them.
- **git master** stops before any change when another worktree holds the default branch, and names that folder.
- **Docs** `docs/features.md` and `docs/architecture.md` give a high level view with a diagram.

- **CI** runs on pushes to main only. PR runs are off, and the workflow says how to turn them back on.
- **CI** a new push to main or to a PR stops the checks and deploys still running for the commit before it.
