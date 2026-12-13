#!/usr/bin/env bash
# Protect branches with commits not on a remote. Source _shared.sh first.

# shellcheck source=bin/_prune-inventory.sh
. "${BASH_SOURCE[0]%/*}/_prune-inventory.sh"

# Prints how many commits of branch $1 sit on no remote: those ahead of its
# upstream, or all of them when it never had one. A gone upstream counts as
# pushed, since a merged PR deletes its branch.
unpushed_count() {
	local up track
	IFS='|' read -r up track < <(git for-each-ref --format='%(upstream)|%(upstream:track)' "refs/heads/$1")
	if [[ -n $up ]]; then
		[[ $track =~ ahead\ ([0-9]+) ]] && echo "${BASH_REMATCH[1]}" || echo 0
		return
	fi
	git rev-list --count "refs/heads/$1" --not --remotes 2>/dev/null || echo 0
}

# Prints the picked lines again, minus the branches with unpushed commits when
# the one question about them gets a no. Returns 1 when it kept any.
keep_unpushed() {
	local picked=$1 branch slot rest n names='' kept=$'\n'
	while IFS=$'\t' read -r branch slot rest; do
		[[ -n $branch ]] || continue
		[[ $slot == branch || -n ${wt_branch[slot]:-} ]] || continue
		n=$(unpushed_count "$branch")
		((n > 0)) && names+=" $branch ($n)," && kept+=$branch$'\n'
	done <<<"$picked"
	if [[ -z $names ]] || ask_yes "Commits on no remote:${names%,}. Delete these branches anyway?"; then
		printf '%s\n' "$picked"
		return 0
	fi
	while IFS=$'\t' read -r branch slot rest; do
		if [[ $kept == *$'\n'"$branch"$'\n'* ]]; then
			report_warning "branch retained: $branch"
		elif [[ -n $branch ]]; then
			printf '%s\t%s\t%s\n' "$branch" "$slot" "$rest"
		fi
	done <<<"$picked"
	return 1
}
