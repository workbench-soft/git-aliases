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
	# shellcheck source=/dev/null  # its repo and index stay inside this subshell
	. "$repo/install.sh"
	user_gitconfig="$install_home/.gitconfig"
	# shellcheck disable=SC2329  # offer_alias_cleanup calls it
	ask_yes() { printf 'asked: %s\n' "$*"; }
	offer_alias_cleanup
	link_aliases >/dev/null
	link_aliases >/dev/null
	printf 'include.path count: %s\n' "$(git config --global --get-all include.path | grep -c .)"
)
expect_in 'install.sh offers to remove an alias ~/.gitconfig sets itself' 'asked: Remove the [alias] section' "$install_out"
expect_in 'a second install.sh run keeps one include.path' 'include.path count: 1' "$install_out"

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
expect_eq 'git a lists each alias' "$alias_total" "$(git a | grep -c 'bin/git-')"
expect_in 'git a prints the description under each alias' $'b        bin/git-b\n  Print the current branch name.\n\nc ' "$(git a)"
