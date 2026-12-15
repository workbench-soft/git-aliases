#!/usr/bin/env bash
# Protect branches with commits not on a remote. Source _shared.sh first.

# shellcheck source=bin/_prune-inventory.sh
. "${BASH_SOURCE[0]%/*}/_prune-inventory.sh"

# Prints how many commits of branch $1 sit on no remote: those ahead of its
# upstream, or all of them when it never had one. A gone upstream counts as
# pushed, since a merged PR deletes its branch.
unpushed_count() {
	local refs up track
	refs=$(git for-each-ref --format='%(upstream)|%(upstream:track)' "refs/heads/$1") || return
	IFS='|' read -r up track <<<"$refs"
	if [[ -n $up ]]; then
		[[ $track =~ ahead\ ([0-9]+) ]] && echo "${BASH_REMATCH[1]}" || echo 0
		return
	fi
	git rev-list --count "refs/heads/$1" --not --remotes
}

# Exclude branches whose history cannot be read. Ask once about confirmed
# unpushed work and pass safe selections back to prune_selected.
keep_unpushed() {
	local picked=$1 branch slot rest n names='' retained=$'\n' eligible='' status=0
	while IFS=$'\t' read -r branch slot rest; do
		[[ -n $branch ]] || continue
		if [[ $slot == branch || -n ${wt_branch[slot]:-} ]]; then
			if ! n=$(unpushed_count "$branch"); then
				report_warning "branch retained: $branch (could not check for unpushed commits)"
				status=1
				continue
			fi
			((n > 0)) && names+=" $branch ($n)," && retained+=$branch$'\n'
		fi
		eligible+="$branch"$'\t'"$slot"$'\t'"$rest"$'\n'
	done <<<"$picked"
	if [[ -z $names ]] || ask_yes "Commits on no remote:${names%,}. Delete these branches anyway?"; then
		printf '%s' "$eligible"
		return "$status"
	fi
	while IFS=$'\t' read -r branch slot rest; do
		if [[ $retained == *$'\n'"$branch"$'\n'* ]]; then
			report_warning "branch retained: $branch"
		elif [[ -n $branch ]]; then
			printf '%s\t%s\t%s\n' "$branch" "$slot" "$rest"
		fi
	done <<<"${eligible%$'\n'}"
	return 1
}
