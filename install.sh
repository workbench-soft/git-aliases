#!/usr/bin/env bash
# Hooks this checkout into the global git config on macOS and Linux. A rerun is
# safe: each change waits for a yes, each edited file gets a copy first, and
# ~/.zshrc only grows.
set -euo pipefail

# Git Bash turns /c/... into C:/... on the way to git, so the path takes the
# form git stores and a rerun finds it. Other shells have no pwd -W.
repo=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && { pwd -W 2>/dev/null || pwd; })
# shellcheck source=bin/_shared.sh
. "$repo/bin/_shared.sh"
# shellcheck source=_install-files.sh
. "$repo/_install-files.sh"
index="$repo/aliases.gitconfig"
user_gitconfig="${GIT_CONFIG_GLOBAL:-$HOME/.gitconfig}"
zshrc="$HOME/.zshrc"
zsh_line=$(zsh_source_line "$repo/shell/git-sb.zsh")

main() {
	echo "Installing from $repo"
	echo
	warn_old_git
	chmod +x "$repo"/bin/git-* "$repo/lint.sh" "$repo/hooks/pre-commit" "$repo/hooks/pre-push"
	offer_alias_cleanup
	link_aliases
	offer_zsh_wrapper
	command -v fzf >/dev/null 2>&1 || echo 'note: git sb and git db need fzf: brew install fzf'
	echo
	git -C "$repo" config core.hooksPath hooks
	prove_install
}

# git db and git dbm read `git worktree list -z`, added in git 2.36.
# install.ps1 warns at the same version, and test.sh keeps the two in step.
min_git=2.36
warn_old_git() {
	local major minor
	read -r major minor <<<"$(git version | sed -E 's/[^0-9]*([0-9]+)\.([0-9]+).*/\1 \2/')"
	if ((major < ${min_git%.*} || (major == ${min_git%.*} && minor < ${min_git#*.}))); then
		echo "warning: git $major.$minor is old, git db and git dbm need $min_git for worktree list -z"
		echo
	fi
}

# An alias set in ~/.gitconfig itself beats the same alias from an include.
# --file reads that one file and skips its includes.
offer_alias_cleanup() {
	local ours theirs clashes alias_name
	ours=$(git config --file "$index" --name-only --get-regexp '^alias\.' | sed 's/^alias\.//' | LC_ALL=C sort)
	theirs=$(git config --file "$user_gitconfig" --name-only --get-regexp '^alias\.' 2>/dev/null |
		sed 's/^alias\.//' | LC_ALL=C sort -u || true)
	clashes=$(comm -12 <(printf '%s\n' "$ours") <(printf '%s\n' "$theirs") || true)
	[[ -n $clashes ]] || return 0

	printf 'Your %s defines these aliases itself, so they would shadow the repo:\n' "$user_gitconfig"
	while IFS= read -r alias_name; do
		echo "  $alias_name"
	done <<<"$clashes"
	if ask_yes "Remove the [alias] section from $user_gitconfig?"; then
		keep_copy "$user_gitconfig"
		git config --global --remove-section alias
		echo '  removed'
	else
		echo '  left as is, so the repo aliases stay shadowed'
	fi
	echo
}

link_aliases() {
	git config --global gitaliases.dir "$repo"
	echo "gitaliases.dir = $repo"
	if git config --global --get-all include.path 2>/dev/null | grep -qxF "$index"; then
		echo "include.path already has $index"
	else
		git config --global --add include.path "$index"
		echo "include.path += $index"
	fi
	echo
}

offer_zsh_wrapper() {
	install_zsh_wrapper "$zshrc" "$zsh_line"
}

prove_install() {
	if git -C "$repo" a >/dev/null 2>&1; then
		echo 'Done. Run: git a'
	else
		echo 'Something is off: git a does not run. Check include.path in ~/.gitconfig.' >&2
		exit 1
	fi
}

# test.sh sources this file to run one step at a time. Read from stdin, as in
# bash <install.sh, it has no BASH_SOURCE and runs main.
[[ ${BASH_SOURCE[0]:-$0} != "$0" ]] || main
