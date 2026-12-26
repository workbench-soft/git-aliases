#!/usr/bin/env bash
# prune dirty checks, sourced by test.sh.
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "delete-dirty"')
# shellcheck disable=SC2016
expect_refusal 'a worktree with changes waits for a yes' 'worktree retained:' bash -c '
	. "$1/bin/_shared.sh"
	. "$1/bin/_prune.sh"
	ask_yes() { return 1; }
	read_worktrees
	prune_selected "$2"
' bash "$repo" "$picked"
expect_eq 'a no keeps the changed files' dirty "$(tail -n 1 "$tmp/dirty/file.txt")"
expect_in 'a no keeps the branch' 'delete-dirty' "$(git branch --list delete-dirty)"

code=0
(
	git() {
		if [[ "${1:-} ${2:-}" == 'worktree list' ]]; then
			return 128
		fi
		command git "$@"
	}
	try_remove_worktree "$tmp/dirty"
) >"$tmp/out" 2>&1 || code=$?
expect_eq 'a failed worktree listing stops automatic cleanup' 1 "$code"
expect_eq 'a failed worktree listing keeps the changed file' dirty "$(tail -n 1 "$tmp/dirty/file.txt")"

answer_yes=yes
prune_selected "$picked" >"$tmp/out" 2>&1
expect_in 'the force question warns that files go' 'including uncommitted and untracked files?' "$(<"$tmp/questions")"
expect_eq 'a yes deletes the folder, ignored files too' no "$(exists "$tmp/dirty")"
expect_eq 'a yes deletes the branch' '' "$(git branch --list delete-dirty)"

# Acts like a dev server: git drops the worktree, then a new file makes it fail.
git() {
	local last
	for last; do :; done
	if [[ "${1:-} ${2:-}" == 'worktree remove' && $last == "${busy:-}" ]]; then
		command git "$@" || return
		mkdir -p "$last/.vite"
		echo "error: failed to delete '$last': Directory not empty" >&2
		return 1
	fi
	command git "$@"
}
git worktree add -q -b delete-busy-clean "$tmp/busy-clean"
busy="$tmp/busy-clean"
: >"$tmp/questions"
answer_yes=no
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "delete-busy-clean"')
prune_selected "$picked" >"$tmp/out" 2>&1
expect_eq 'a clean folder that refills goes without a question' '' "$(<"$tmp/questions")"
expect_eq 'a clean folder that refills is deleted' no "$(exists "$tmp/busy-clean")"
expect_eq 'a clean folder that refills loses its branch' '' "$(git branch --list delete-busy-clean)"

git worktree add -q -b delete-busy "$tmp/busy"
git worktree add -q -b delete-after-busy "$tmp/after-busy"
echo untracked >"$tmp/busy/untracked.txt"
busy="$tmp/busy"
answer_yes=yes
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "delete-busy" || $1 == "delete-after-busy"')
prune_selected "$picked" >"$tmp/out" 2>&1
expect_eq 'a changed folder that refills is deleted' no "$(exists "$tmp/busy")"
expect_eq 'a changed folder that refills loses its branch' '' "$(git branch --list delete-busy)"
expect_eq 'the entry after a refilled folder still goes' '' "$(git branch --list delete-after-busy)"

git worktree add -q -b delete-stuck "$tmp/stuck"
echo untracked >"$tmp/stuck/untracked.txt"
busy="$tmp/stuck"
rm() {
	if [[ ${3:-} == "$tmp/stuck" ]]; then
		echo "rm: $3: Directory not empty" >&2
		return 1
	fi
	command rm "$@"
}
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "delete-stuck"')
prune_selected "$picked" >"$tmp/out" 2>&1
unset -f git rm
expect_in 'a folder that stays busy gets a warning' "warning: could not delete '$tmp/stuck'" "$(<"$tmp/out")"
expect_eq 'a folder that stays busy still loses its branch' '' "$(git branch --list delete-stuck)"
rm -rf "$tmp/stuck"
