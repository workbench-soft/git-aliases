#!/usr/bin/env bash
# installer checks, sourced by test.sh.
# --- the installer ----------------------------------------------------------

# Git Bash spells HOME as /c/Users/..., so the scratch HOME does too.
install_home="$tmp/install-home"
mkdir -p "$install_home"
if [[ $on_windows == yes ]]; then
	install_home=$(cygpath -u "$install_home")
fi
printf '[alias]\n\tco = checkout\n' >"$install_home/.gitconfig"
install_out=$(
	export GIT_CONFIG_GLOBAL="$install_home/.gitconfig"
	export HOME="$install_home/first-home"
	mkdir -p "$HOME"
	# shellcheck source=/dev/null  # its repo and index stay inside this subshell
	. "$repo/install.sh"
	# shellcheck disable=SC2329  # offer_alias_cleanup calls it
	ask_yes() { printf 'asked: %s\n' "$*"; }
	offer_alias_cleanup
	link_aliases >/dev/null
	link_aliases >/dev/null
	printf 'include.path count: %s\n' "$(git config --global --get-all include.path | grep -c .)"
)
expect_in 'install.sh names the selected config in the prompt' "asked: Remove the [alias] section from $install_home/.gitconfig?" "$install_out"
expect_in 'a second install.sh run keeps one include.path' 'include.path count: 1' "$install_out"

# Exercise both answers against disposable config and profile files.
acceptance_out=$(
	export GIT_CONFIG_GLOBAL="$install_home/acceptance.gitconfig"
	export HOME="$install_home/ordinary-home"
	mkdir -p "$HOME"
	printf '[user]\n\tname = Ordinary Home\n' >"$HOME/.gitconfig"
	cp "$HOME/.gitconfig" "$HOME/.gitconfig.before"
	# shellcheck source=/dev/null
	. "$repo/install.sh"
	zshrc="$install_home/acceptance.zshrc"
	printf '[alias]\n\tco = checkout\n[user]\n\tname = Keep Me\n' >"$GIT_CONFIG_GLOBAL"
	printf '# existing profile\n' >"$zshrc"
	cp "$GIT_CONFIG_GLOBAL" "$GIT_CONFIG_GLOBAL.before"
	cp "$zshrc" "$zshrc.before"
	shopt -s nullglob
	# shellcheck disable=SC2329
	ask_yes() { return 1; }
	offer_alias_cleanup >/dev/null
	offer_zsh_wrapper >/dev/null
	cmp -s "$GIT_CONFIG_GLOBAL" "$GIT_CONFIG_GLOBAL.before" && echo 'declined config unchanged'
	cmp -s "$zshrc" "$zshrc.before" && echo 'declined profile unchanged'
	set -- "$GIT_CONFIG_GLOBAL".bak.* "$HOME/.gitconfig".bak.* "$zshrc".bak.*
	printf 'declined backups: %s\n' "$#"
	# shellcheck disable=SC2329
	ask_yes() { return 0; }
	offer_alias_cleanup >/dev/null
	offer_zsh_wrapper >/dev/null
	set -- "$GIT_CONFIG_GLOBAL".bak.*
	[[ $# == 1 ]] && cmp -s "$1" "$GIT_CONFIG_GLOBAL.before" && echo 'config backup exact'
	set -- "$HOME/.gitconfig".bak.*
	[[ $# == 0 ]] && cmp -s "$HOME/.gitconfig" "$HOME/.gitconfig.before" && echo 'ordinary home untouched'
	set -- "$zshrc".bak.*
	[[ $# == 1 ]] && cmp -s "$1" "$zshrc.before" && echo 'profile backup exact'
	if ! git config --global --get alias.co >/dev/null; then echo 'alias removed'; fi
	printf 'preserved user: %s\n' "$(git config --global --get user.name)"
	grep -qxF "$zsh_line" "$zshrc" && echo 'wrapper installed'
	cp "$zshrc" "$zshrc.after"
	offer_zsh_wrapper >/dev/null
	cmp -s "$zshrc" "$zshrc.after" && echo 'profile rerun unchanged'
)
expect_in 'declining cleanup preserves config' 'declined config unchanged' "$acceptance_out"
expect_in 'declining wrapper preserves profile' 'declined profile unchanged' "$acceptance_out"
expect_in 'declining creates no backups' 'declined backups: 0' "$acceptance_out"
expect_in 'cleanup saves the selected config' 'config backup exact' "$acceptance_out"
expect_in 'cleanup leaves the ordinary home config and its backups alone' 'ordinary home untouched' "$acceptance_out"
expect_in 'wrapper saves the original profile' 'profile backup exact' "$acceptance_out"
expect_in 'accepting cleanup removes the alias' 'alias removed' "$acceptance_out"
expect_in 'cleanup preserves unrelated config' 'preserved user: Keep Me' "$acceptance_out"
expect_in 'accepting wrapper installs the source line' 'wrapper installed' "$acceptance_out"
expect_in 'rerunning wrapper preserves profile' 'profile rerun unchanged' "$acceptance_out"

# git 2.35 lacks `git worktree list -z`, which git db and git dbm read.
old_git_out=$(
	# shellcheck source=/dev/null
	. "$repo/install.sh"
	# shellcheck disable=SC2329  # warn_old_git calls it
	git() { echo 'git version 2.35.1'; }
	warn_old_git
	printf 'min_git=%s\n' "$min_git"
)
expect_in 'install.sh warns about a git without worktree list -z' 'warning: git 2.35 is old' "$old_git_out"
min_git=${old_git_out##*min_git=}
expect_in 'install.ps1 warns at the git version install.sh names' "[version]'$min_git'" "$(<"$repo/install.ps1")"

alias_total=$(git config --file "$repo/aliases.gitconfig" --name-only --get-regexp '^alias\.' | grep -c .)
# Both assertions inspect the same noninteractive listing; run the alias once.
alias_listing=$(git a)
expect_eq 'git a lists each alias' "$alias_total" "$(grep -c 'bin/git-' <<<"$alias_listing")"
expect_in 'git a prints the description under each alias' $'b        bin/git-b\n  Print the current branch name.\n\nc ' "$alias_listing"
