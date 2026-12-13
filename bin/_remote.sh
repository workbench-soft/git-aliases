#!/usr/bin/env bash
# Sourced remote and remote HEAD selection helpers.

# Prints origin, or the single remote when origin is missing.
pick_remote() {
	git remote get-url origin >/dev/null 2>&1 && {
		printf 'origin\n'
		return 0
	}
	local all_remotes
	all_remotes=$(git remote)
	# Git prints one valid remote name per line. Avoid a grep process and pipe.
	case $all_remotes in
		'') abort 'no remote set up, add one with: git remote add origin <url>' ;;
		*$'\n'*) abort 'no remote called origin, and more than one to choose from' ;;
		*) printf '%s\n' "$all_remotes" ;;
	esac
}

# Prints the branch <remote>/HEAD names. Without it, master, then main.
remote_head_branch() {
	local remote=$1 head_ref fallback
	if head_ref=$(git symbolic-ref --quiet "refs/remotes/$remote/HEAD" 2>/dev/null); then
		printf '%s\n' "${head_ref#refs/remotes/"$remote"/}"
		return 0
	fi
	for fallback in master main; do
		git show-ref --verify --quiet "refs/remotes/$remote/$fallback" || continue
		printf '%s\n' "$fallback"
		return 0
	done
	abort "no $remote/HEAD, $remote/master or $remote/main found, run: git remote set-head $remote --auto"
}

# Fetch an exact branch into its full tracking ref, even in single-branch clones.
# A tag of the same name cannot replace the branch; remote rewinds are tracked.
fetch_remote_branch() {
	local remote=$1 branch=$2
	trace_run git fetch "$remote" "+refs/heads/$branch:refs/remotes/$remote/$branch"
}
