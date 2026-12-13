#!/usr/bin/env bash
# Worktree folder removal operations. Source _shared.sh first.

worktree_listed() {
	local field
	while IFS= read -r -d '' field; do
		[[ $field == "worktree $1" ]] && return 0
	done < <(git worktree list --porcelain -z)
	return 1
}

# `git worktree remove` refuses a worktree with changes and leaves it listed.
# When the listing lost it, git found no changes, and only the folder is left.
try_remove_worktree() {
	local folder=$1
	trace_run git worktree remove -- "$folder" && return 0
	worktree_listed "$folder" && return 1
	remove_stale_folder "$folder"
}

remove_worktree_forced() {
	local folder=$1
	trace_run git worktree remove --force -- "$folder" && return 0
	remove_stale_folder "$folder"
	worktree_listed "$folder" || return 0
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
