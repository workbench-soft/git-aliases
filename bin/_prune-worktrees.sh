#!/usr/bin/env bash
# Worktree folder removal operations. Source _shared.sh first.

# Only a completed listing can confirm that Git dropped the worktree.
worktree_missing() {
	local field
	while IFS= read -r -d '' field; do
		case $field in
			"worktree $1") return 1 ;;
			'listing complete') return 0 ;;
		esac
	done < <(git worktree list --porcelain -z && printf 'listing complete\0')
	return 1
}

try_remove_worktree() {
	local folder=$1
	trace_run git worktree remove -- "$folder" && return 0
	worktree_missing "$folder" || return 1
	remove_stale_folder "$folder"
}

remove_worktree_forced() {
	local folder=$1
	trace_run git worktree remove --force -- "$folder" && return 0
	remove_stale_folder "$folder"
	worktree_missing "$folder" && return 0
	trace_run git worktree remove --force -- "$folder"
}

# A dev server can write into the folder while git deletes it. Git then drops
# the worktree from its list and leaves the folder, so this deletes it, with
# up to 3 tries a second apart.
remove_stale_folder() {
	local folder=$1 try holders=''
	for try in 1 2 3; do
		[[ -e $folder ]] || return 0
		((try == 1)) || sleep 1
		trace_run rm -rf -- "$folder" && return 0
	done
	if command -v lsof >/dev/null 2>&1; then
		holders=$(lsof -t +d "$folder" 2>/dev/null | sort -u | tr '\n' ' ') || true
	fi
	report_warning "could not delete '$folder'${holders:+, processes still using it: $holders}"
}
