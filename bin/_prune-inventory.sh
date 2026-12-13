#!/usr/bin/env bash
# Read-only worktree inventory and branch picker candidates.
# read_worktrees fills wt_path, wt_branch, wt_head and wt_locked by worktree slot.
# Slot 0 is the main worktree; an empty branch denotes detached HEAD.

# Prints one picker line per branch or worktree that may go:
#   <branch>  TAB  branch  TAB  [branch]
#   <branch>  TAB  <slot>  TAB  [worktree] <path>
# Mode "gone" keeps branches whose upstream was deleted. Mode "all" keeps every
# branch and adds detached worktrees, with their commit in the first column.
prune_candidates() {
	local mode=$1 here current all_branches gone_list='' held=$'\n' branch slot label
	here=$(git rev-parse --show-toplevel) || return
	current=$(git branch --show-current) || return
	all_branches=$(git for-each-ref --sort=-committerdate --format='%(refname:lstrip=2)' refs/heads/) || return
	if [[ $mode == gone ]]; then
		gone_list=$'\n'$(branches_with_gone_upstream)$'\n' || return
	fi
	# Only a branch that a worktree holds needs the loop over the worktrees.
	for slot in "${!wt_path[@]}"; do
		held+=${wt_branch[slot]}$'\n'
	done

	while IFS= read -r branch; do
		[[ -n $branch && $branch != "$current" ]] || continue
		if [[ $mode == gone && $gone_list != *$'\n'"$branch"$'\n'* ]]; then
			continue
		fi
		if [[ $held != *$'\n'"$branch"$'\n'* ]]; then
			printf '%s\tbranch\t[branch]\n' "$branch"
			continue
		fi
		for slot in "${!wt_path[@]}"; do
			[[ ${wt_branch[slot]} == "$branch" ]] || continue
			worktree_removable "$slot" "$here" || continue
			one_line label "${wt_path[slot]}"
			printf '%s\t%s\t[worktree] %s\n' "$branch" "$slot" "$label"
		done
	done <<<"$all_branches"

	[[ $mode == all ]] || return 0
	for slot in "${!wt_path[@]}"; do
		[[ -z ${wt_branch[slot]} ]] || continue
		worktree_removable "$slot" "$here" || continue
		one_line label "${wt_path[slot]}"
		printf '%s\t%s\t[worktree detached] %s\n' "${wt_head[slot]}" "$slot" "$label"
	done
}

# A temp file, unlike a pipe, keeps the exit code of `git worktree list`, and -z
# keeps paths that hold a tab or a newline whole.
read_worktrees() {
	local listing field slot=-1
	listing=$(mktemp) || return
	if ! git worktree list --porcelain -z >"$listing"; then
		rm -f -- "$listing"
		return 1
	fi
	wt_path=() wt_branch=() wt_head=() wt_locked=()
	while IFS= read -r -d '' field; do
		case $field in
			'worktree '*)
				slot=$((slot + 1))
				wt_path[slot]=${field#worktree }
				wt_branch[slot]=''
				wt_head[slot]=''
				wt_locked[slot]=0
				;;
			'branch refs/heads/'*) wt_branch[slot]=${field#branch refs/heads/} ;;
			'HEAD '*) wt_head[slot]=${field#HEAD } ;;
			locked*) wt_locked[slot]=1 ;;
		esac
	done <"$listing"
	rm -f -- "$listing"
}

branches_with_gone_upstream() {
	git for-each-ref --format='%(refname:lstrip=2) %(upstream:track)' refs/heads/ |
		awk '/\[gone\]/ {print $1}'
}

# The main worktree, the one in use, a locked one and one that holds another
# worktree inside its folder all stay.
worktree_removable() {
	local slot=$1 here=$2 other folder=${wt_path[$1]}
	[[ $slot != 0 && $folder != "$here" && ${wt_locked[slot]} == 0 ]] || return 1
	for other in "${!wt_path[@]}"; do
		[[ $other != "$slot" && ${wt_path[other]} == "$folder"/* ]] && return 1
	done
	return 0
}

# The picker splits on tabs and lines, so the label shows both as spaces. It
# sets the variable named in $1, since a "$(...)" per worktree costs a fork.
one_line() {
	local text=${2//$'\t'/ }
	printf -v "$1" '%s' "${text//$'\n'/ }"
}
