#!/usr/bin/env bash
# Installer file backups and zsh profile changes; sourced by install.sh.

keep_copy() {
	[[ -f $1 ]] || return 0
	local copy
	copy="$1.bak.$(date +%Y%m%d%H%M%S)"
	cp "$1" "$copy"
	echo "  backup: $copy"
}

# Quote the checkout path as one literal shell word, including metacharacters.
zsh_source_line() {
	printf 'source %q\n' "$1"
}

# git sb prints "__cd__ <path>", and the zsh function turns it into a cd.
install_zsh_wrapper() {
	local zshrc=$1 zsh_line=$2 line_no
	if [[ -f $zshrc ]] && grep -qF 'shell/git-sb.zsh' "$zshrc"; then
		echo 'zsh: already sources shell/git-sb.zsh'
	elif [[ -f $zshrc ]] && grep -qF '__cd__' "$zshrc"; then
		line_no=$(grep -nF '__cd__' "$zshrc" | head -1 | cut -d: -f1)
		echo "zsh: ~/.zshrc has its own copy of the wrapper, around line $line_no."
		if ask_yes '     Append the repo version, so the repo becomes the single source?'; then
			keep_copy "$zshrc"
			printf '\n# git-aliases, replaces the older git() wrapper above\n%s\n' "$zsh_line" >>"$zshrc"
			echo '  appended, the old block is now dead code you can delete'
			echo '  pick it up with: exec zsh'
		else
			echo '  left as is'
		fi
	elif ask_yes 'zsh: let git sb change directory by sourcing it from ~/.zshrc?'; then
		keep_copy "$zshrc"
		printf '\n# git-aliases\n%s\n' "$zsh_line" >>"$zshrc"
		echo '  added, pick it up with: exec zsh'
	else
		echo "zsh: skipped, add this to ~/.zshrc yourself: $zsh_line"
	fi
}
