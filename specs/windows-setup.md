# A Windows setup, and both setups in the README

## What it does for the person

`install.sh` hooks into zsh, so `git sb` can't change folder in PowerShell on
Windows. The aliases already run there: Git for Windows runs each `bin/`
script in its bash.

## User flows

- **Install on macOS or Linux** works as before, under its own README heading.
- **Install on Windows** a new `install.ps1` runs the same git config steps
- **Update and uninstall** the README covers both systems.

## How it works: modules, files, data

Each entry below names the files it changed.

## Limits

None written down yet.

## Changes

### 2025-10-29 A Windows setup, and both setups in the README

#### Why

`install.sh` hooks into zsh, so `git sb` can't change folder in PowerShell on
Windows. The aliases already run there: Git for Windows runs each `bin/`
script in its bash.

#### User flows it touches

- **Install on macOS or Linux** works as before, under its own README heading.
- **Install on Windows** a new `install.ps1` runs the same git config steps
  and adds `git sb` to the PowerShell profile.
- **Update and uninstall** the README covers both systems.

Git for Windows defaults to `core.autocrlf=true` and checks the scripts out
with CRLF endings. Bash then stops on `set -euo pipefail\r`.

#### Changes

- **`.gitattributes`** added. It keeps LF endings in the checkout on each
  system.
- **`install.ps1`** added. It checks the git version and offers to remove a
  clashing `[alias]` section. It sets `gitaliases.dir` and `include.path`,
  offers to source `shell/git-sb.ps1` from `$PROFILE`, sets `core.hooksPath`
  and runs `git a`. Each change waits for a yes, and each edited file gets a
  copy first.
- **`shell/git-sb.ps1`** added. A PowerShell `git` function turns
  `__cd__ <path>` into `Set-Location`, then moves the VS Code window.
- **`lint.sh`** parses the `.ps1` files when `pwsh` is installed.
- **`README.md`** install, update and uninstall split into macOS and Linux,
  then Windows.
- **`CHANGELOG.md`** one entry.

#### Steps, in commit order

1. This plan.
2. `.gitattributes`.
3. `shell/git-sb.ps1`, `install.ps1` and the lint check.
4. README and changelog.

#### Docs to update

- `README.md` install, `git sb`, checks, uninstall.
- `CHANGELOG.md`.

### 2026-12-08 Respect the selected global Git config

- **Why** when `GIT_CONFIG_GLOBAL` selects another file, alias cleanup can inspect or back up the wrong config before Git edits the selected one.
- **Changes** both installers MUST use a nonempty `GIT_CONFIG_GLOBAL` for the optional alias cleanup and its backup, and name the selected file in the confirmation. Refusal MUST leave both files unchanged and create no backup. Acceptance MUST back up the selected file byte for byte, remove its aliases, and preserve unrelated configuration and the ordinary home config.
- **Checks** the isolated Bash acceptance fixture MUST exercise the actual selected config without overriding the installer's resolved path. The Windows `test.sh` suite MUST run `tests/installer.ps1` against the actual installer setup and cleanup functions, with disposable home and selected config files and controlled confirmation responses. It MUST verify the named path, refusal, byte-exact backup, alias removal, unrelated config preservation and a harmless cleanup rerun. Interactive console behavior remains a separate check.

### 2026-12-11 Document keyboard access to the cleanup launcher

- The README MUST describe keyboard activation of the Windows shortcut and a
  PowerShell invocation with the explicit `-Repository` parameter.
- Both paths MUST retain the existing cleanup preview and confirmation prompts.
  This documentation change does not alter the launcher or its safety checks.

### 2026-12-14 Preserve literal Windows checkout paths in new profiles

- **Why** PowerShell parses the generated profile on every startup. A double-quoted
  checkout path can expand dollar expressions or consume backticks when parsed again.
- **Changes** New profile entries MUST use a single-quoted literal path and double
  embedded apostrophes. Existing profile entries are not automatically rewritten.
- **Checks** The Windows installer fixture MUST use a checkout path containing
  spaces, a dollar sign, apostrophes and a backtick, write a disposable profile
  through the actual installer function, and source it to verify the wrapper loads.
  A rerun MUST leave the saved entry unchanged.
