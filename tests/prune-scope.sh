#!/usr/bin/env bash
# prune scope checks, sourced by test.sh.
git worktree add -q -b order-dirty "$tmp/order-dirty"
echo untracked >"$tmp/order-dirty/untracked.txt"
git worktree add -q -b order-clean "$tmp/order-clean"
git branch order-plain
read_worktrees
picked=$'no-such-branch\tbranch\t[branch]\n'$(prune_candidates all | awk -F'\t' '$1 ~ /^order-/')
code=0
(
	ask_yes() {
		printf 'clean=%s plain=%s\n' "$(exists "$tmp/order-clean")" "$(git branch --list order-plain)" >"$tmp/order-state"
	}
	prune_selected "$picked"
) >"$tmp/out" 2>&1 || code=$?
expect_eq 'the questions wait until the rest is deleted' 'clean=no plain=' "$(<"$tmp/order-state")"
expect_eq 'one failed entry leaves the rest deleted' '' "$(git branch --list 'order-*')"
expect_eq 'one failed entry makes the exit code 1' 1 "$code"
expect_in 'the failed entry is named' 'branch retained: no-such-branch' "$(<"$tmp/out")"

git branch unpushed-work
local_only=$(git commit-tree -p unpushed-work -m 'local only' 'unpushed-work^{tree}')
git update-ref refs/heads/unpushed-work "$local_only"
git branch pushed-plain
: >"$tmp/questions"
answer_yes=no
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "unpushed-work" || $1 == "pushed-plain"')
prune_selected "$picked" >"$tmp/out" 2>&1 || true
expect_in 'a branch with commits on no remote gets one question' 'unpushed-work (1)' "$(<"$tmp/questions")"
expect_eq 'a no keeps the branch with unpushed commits' 'unpushed-work' "$(git branch --list unpushed-work | tr -d ' *+')"
expect_eq 'a no still deletes the pushed branch' '' "$(git branch --list pushed-plain)"
answer_yes=yes
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "unpushed-work"')
prune_selected "$picked" >"$tmp/out" 2>&1
expect_eq 'a yes deletes the branch with unpushed commits' '' "$(git branch --list unpushed-work)"

git branch unreadable-history
git branch safe-to-delete
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "unreadable-history" || $1 == "safe-to-delete"')
code=0
(
	git() {
		if [[ $1 == rev-list && ${3:-} == refs/heads/unreadable-history ]]; then
			return 128
		fi
		command git "$@"
	}
	prune_selected "$picked"
) >"$tmp/out" 2>&1 || code=$?
expect_in 'a failed history read names the retained branch' 'branch retained: unreadable-history' "$(<"$tmp/out")"
expect_eq 'a failed history read returns a failure' 1 "$code"
expect_eq 'a failed history read keeps the branch' 'unreadable-history' "$(git branch --list unreadable-history | tr -d ' *+')"
expect_eq 'a failed history read still deletes other safe branches' '' "$(git branch --list safe-to-delete)"

read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$3 ~ /^\[worktree detached\]/ || $1 == "delete-odd"')
prune_selected "$picked" >"$tmp/out" 2>&1
expect_eq 'the detached worktree folder is deleted' no "$(exists "$tmp/detached")"
if [[ $on_windows == no ]]; then
	expect_eq 'a path with a tab and a newline is deleted' no "$(exists "$tmp/odd"$'\t\n'"path")"
fi
expect_eq 'deleting a detached worktree leaves the current branch' main "$(git b)"

command rm "$tmp/missing/file.txt" "$tmp/missing/.git"
rmdir "$tmp/missing"
export pick=delete-missing
git db >"$tmp/out" 2>&1
expect_eq 'git db clears a worktree whose folder is gone, and its branch' '' "$(git branch --list delete-missing)"

git worktree add -q -b delete-shared "$tmp/shared-a"
git worktree add -q --force "$tmp/shared-b" delete-shared
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "delete-shared" && !seen++')
prune_selected "$picked" >"$tmp/out" 2>&1
expect_in 'a branch another worktree holds survives' 'delete-shared' "$(git branch --list delete-shared)"
read_worktrees
picked=$(prune_candidates all | awk -F'\t' '$1 == "delete-shared"')
prune_selected "$picked" >"$tmp/out" 2>&1
expect_eq 'the branch goes with its last worktree' '' "$(git branch --list delete-shared)"

git worktree add -q -b delete-parent "$tmp/parent"
git worktree add -q -b delete-child "$tmp/parent/child"
read_worktrees
menu=$(prune_candidates all)
expect_eq 'the menu leaves out a folder with a worktree inside' '' "$(awk -F'\t' '$1 == "delete-parent"' <<<"$menu")"
expect_in 'the menu offers the inner worktree' 'delete-child' "$menu"
