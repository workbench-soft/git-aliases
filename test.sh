#!/usr/bin/env bash
# Runs each alias in scratch repositories with an isolated Git configuration.
# All of it happens inside one temp directory, which goes away at exit.
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
on_windows=no
case $(uname -s) in
	MINGW* | MSYS* | CYGWIN*) on_windows=yes ;;
esac

tmp=$(mktemp -d)
# Git for Windows prints C:/... paths, so the expected values use that form too.
if [[ $on_windows == yes ]]; then
	tmp=$(cd "$tmp" && pwd -W)
else
	tmp=$(cd "$tmp" && pwd -P)
fi
trap 'rm -rf "$tmp"' EXIT

# shellcheck source=tests/assertions.sh
. "$repo/tests/assertions.sh"
# shellcheck source=tests/setup.sh
. "$repo/tests/setup.sh"
# shellcheck source=tests/basics.sh
. "$repo/tests/basics.sh"
# shellcheck source=tests/commit-push.sh
. "$repo/tests/commit-push.sh"
# shellcheck source=tests/commit-date.sh
. "$repo/tests/commit-date.sh"
# shellcheck source=tests/hard-reset.sh
. "$repo/tests/hard-reset.sh"
# shellcheck source=tests/branches.sh
. "$repo/tests/branches.sh"
# shellcheck source=tests/branch-picker-errors.sh
. "$repo/tests/branch-picker-errors.sh"
# shellcheck source=tests/remotes.sh
. "$repo/tests/remotes.sh"
# shellcheck source=tests/master-status.sh
. "$repo/tests/master-status.sh"
# shellcheck source=tests/pick-remote.sh
. "$repo/tests/pick-remote.sh"
# shellcheck source=tests/prune-menu.sh
. "$repo/tests/prune-menu.sh"
# shellcheck source=tests/prune-dirty.sh
. "$repo/tests/prune-dirty.sh"
# shellcheck source=tests/prune-scope.sh
. "$repo/tests/prune-scope.sh"
# shellcheck source=tests/prune-remotes.sh
. "$repo/tests/prune-remotes.sh"
# shellcheck source=tests/powershell.sh
. "$repo/tests/powershell.sh"
# shellcheck source=tests/installer.sh
. "$repo/tests/installer.sh"
# shellcheck source=tests/alias-list.sh
. "$repo/tests/alias-list.sh"
# shellcheck source=tests/installer-legacy-profile.sh
. "$repo/tests/installer-legacy-profile.sh"
# shellcheck source=tests/pre-commit.sh
. "$repo/tests/pre-commit.sh"

# ----------------------------------------------------------------------------

if ((failures)); then
	printf '\n%d of %d checks failed\n' "$failures" "$total" >&2
	exit 1
fi

printf 'ok: %d checks\n' "$total"
