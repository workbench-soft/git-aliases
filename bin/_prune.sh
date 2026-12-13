#!/usr/bin/env bash
# Coordinate branch and worktree removal behind git db and git dbm.
# Source _shared.sh first.

# shellcheck source=bin/_prune-unpushed.sh
. "${BASH_SOURCE[0]%/*}/_prune-unpushed.sh"

# shellcheck source=bin/_prune-worktrees.sh
. "${BASH_SOURCE[0]%/*}/_prune-worktrees.sh"

# Takes picker lines and removes each one. Clean worktrees and plain branches go
# first. Worktrees with changes wait until the end, then get a question each.
# One failure doesn't stop the rest, and the return code is 1 when anything stays.
prune_selected() {
	local picked=$1 branch slot folder status=0 n
	local -a held_branches=() held_slots=() plain=()
	local prune_err
	prune_err=$(mktemp) || return
	picked=$(keep_unpushed "$picked") || status=1
	while IFS=$'\t' read -r branch slot _; do
		[[ -n $branch ]] || continue
		if [[ $slot == branch ]]; then
			plain+=("$branch")
			continue
		fi
		folder=${wt_path[slot]}
		if try_remove_worktree "$folder"; then
			drop_worktree_branch "$branch" "$slot" || status=1
		else
			held_branches+=("$branch")
			held_slots+=("$slot")
		fi
	done <<<"$picked"

	# One call deletes the plain branches: 50 take 1.6 s, against 14.5 s one by one.
	# Git deletes the rest when one fails, so a branch still there afterwards, or one
	# git didn't know, gets named.
	if ((${#plain[@]})) && ! trace_run git branch -D -- "${plain[@]}" 2>"$prune_err"; then
		cat -- "$prune_err" >&2
		for branch in "${plain[@]}"; do
			if git show-ref --verify --quiet "refs/heads/$branch" ||
				grep -qF "'$branch'" -- "$prune_err"; then
				report_warning "branch retained: $branch"
				status=1
			fi
		done
	fi

	for n in "${!held_slots[@]}"; do
		slot=${held_slots[n]}
		folder=${wt_path[slot]}
		if ask_yes "Force-remove worktree '$folder', including uncommitted and untracked files?" &&
			remove_worktree_forced "$folder"; then
			drop_worktree_branch "${held_branches[n]}" "$slot" || status=1
		else
			report_warning "worktree retained: $folder"
			status=1
		fi
	done
	rm -f -- "$prune_err"
	return "$status"
}

# Another worktree may still have the branch checked out, and then it stays.
drop_worktree_branch() {
	local branch=$1 slot=$2 still_at
	[[ -n ${wt_branch[slot]} ]] || return 0
	still_at=$(worktree_of "$branch")
	if [[ -n $still_at ]]; then
		trace "Keeping branch '$branch': still used by worktree '$still_at'"
		return 0
	fi
	trace_run git branch -D -- "$branch" || {
		report_warning "branch retained: $branch"
		return 1
	}
}
