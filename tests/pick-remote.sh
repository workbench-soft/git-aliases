#!/usr/bin/env bash
# Remote picker regression checks and a non-gating timing comparison.
remote_pick() (
	cd "$tmp/remote-pick"
	# shellcheck source=bin/_shared.sh
	. "$repo/bin/_shared.sh"
	pick_remote
)

# The previous picker, retained only for the timing comparison.
baseline_remote_pick() {
	git remote get-url origin >/dev/null 2>&1 && {
		printf 'origin\n'
		return 0
	}
	local all_remotes count
	all_remotes=$(git remote)
	count=$(printf '%s' "$all_remotes" | grep -c . || true)
	case $count in
		0) abort 'no remote set up, add one with: git remote add origin <url>' ;;
		1) printf '%s\n' "$all_remotes" ;;
		*) abort 'no remote called origin, and more than one to choose from' ;;
	esac
}

repeat_remote_pick() {
	local i
	for ((i = 0; i < 20; i++)); do
		"$1" >/dev/null
	done
}

measure_remote_pick() (
	cd "$tmp/remote-pick"
	# shellcheck source=bin/_shared.sh
	. "$repo/bin/_shared.sh"
	TIMEFORMAT='remote picker baseline (20 calls): %3R s'
	time repeat_remote_pick baseline_remote_pick
	TIMEFORMAT='remote picker candidate (20 calls): %3R s'
	time repeat_remote_pick pick_remote
)

git init -q "$tmp/remote-pick"
expect_refusal 'remote picker refuses no remotes' 'no remote set up' remote_pick
git -C "$tmp/remote-pick" remote add upstream "$tmp/origin.git"
expect_eq 'remote picker chooses a single non-origin remote' upstream "$(remote_pick)"
measure_remote_pick
git -C "$tmp/remote-pick" remote add other "$tmp/origin.git"
expect_refusal 'remote picker refuses ambiguous remotes' 'more than one to choose from' remote_pick
git -C "$tmp/remote-pick" remote add origin "$tmp/origin.git"
expect_eq 'remote picker prefers origin among multiple remotes' origin "$(remote_pick)"

remote_head_pick() (
	cd "$tmp/remote-pick"
	# shellcheck source=bin/_shared.sh
	. "$repo/bin/_shared.sh"
	remote_head_branch origin
)

expect_refusal 'remote HEAD refuses missing default refs' 'no origin/HEAD' remote_head_pick
git -C "$tmp/remote-pick" commit -q --allow-empty -m 'remote head fixture'
git -C "$tmp/remote-pick" update-ref refs/remotes/origin/main HEAD
expect_eq 'remote HEAD falls back to main' main "$(remote_head_pick)"
git -C "$tmp/remote-pick" update-ref refs/remotes/origin/master HEAD
expect_eq 'remote HEAD prefers master without a symbolic HEAD' master "$(remote_head_pick)"
git -C "$tmp/remote-pick" update-ref refs/remotes/origin/release/stable HEAD
git -C "$tmp/remote-pick" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/release/stable
expect_eq 'remote HEAD honors a nested symbolic branch' release/stable "$(remote_head_pick)"
