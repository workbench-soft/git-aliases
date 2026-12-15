#!/usr/bin/env bash
# Check the legacy zsh wrapper migration without touching the real profile.

legacy_profile_out=$(
	# shellcheck source=/dev/null
	. "$repo/install.sh"
	zshrc="$tmp/legacy.zshrc"
	printf '# old __cd__ wrapper\n' >"$zshrc"
	cp "$zshrc" "$zshrc.before"
	shopt -s nullglob
	# shellcheck disable=SC2329
	ask_yes() { return 1; }
	offer_zsh_wrapper >/dev/null
	cmp -s "$zshrc" "$zshrc.before" && echo 'legacy decline unchanged'
	set -- "$zshrc".bak.*
	printf 'legacy decline backups: %s\n' "$#"
	# shellcheck disable=SC2329
	ask_yes() { return 0; }
	offer_zsh_wrapper >/dev/null
	set -- "$zshrc".bak.*
	[[ $# == 1 ]] && cmp -s "$1" "$zshrc.before" && echo 'legacy backup exact'
	grep -qxF '# old __cd__ wrapper' "$zshrc" && echo 'legacy block preserved'
	grep -qxF "$zsh_line" "$zshrc" && echo 'legacy source installed'
	cp "$zshrc" "$zshrc.after"
	offer_zsh_wrapper >/dev/null
	cmp -s "$zshrc" "$zshrc.after" && echo 'legacy rerun unchanged'
)
expect_in 'declining legacy migration preserves profile' 'legacy decline unchanged' "$legacy_profile_out"
expect_in 'declining legacy migration creates no backups' 'legacy decline backups: 0' "$legacy_profile_out"
expect_in 'legacy migration backs up original profile' 'legacy backup exact' "$legacy_profile_out"
expect_in 'legacy migration keeps the old wrapper' 'legacy block preserved' "$legacy_profile_out"
expect_in 'legacy migration appends repo source' 'legacy source installed' "$legacy_profile_out"
expect_in 'legacy migration is idempotent' 'legacy rerun unchanged' "$legacy_profile_out"

# The generated line must preserve shell metacharacters without expanding them.
literal_source_path=$'checkout $HOME `printf wrong` \'single\' "double"/shell/git-sb.zsh'
literal_source_out=$(
	# shellcheck source=/dev/null
	. "$repo/install.sh"
	# shellcheck disable=SC2329  # eval invokes the stub, not the filesystem
	source() { printf '%s\n' "$1"; }
	eval "$(zsh_source_line "$literal_source_path")"
)
expect_eq 'zsh source line preserves a literal checkout path' "$literal_source_path" "$literal_source_out"
