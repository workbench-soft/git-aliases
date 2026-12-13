#!/usr/bin/env bash
# prune remotes checks, sourced by test.sh.
git branch gone-plain
git worktree add -q -b gone-worktree "$tmp/gone"
git worktree add -q -b kept-worktree "$tmp/kept"
for branch in gone-plain gone-worktree delete-locked main; do
	git push -q origin "$branch:refs/heads/upstream-$branch"
	git branch --set-upstream-to="origin/upstream-$branch" "$branch" >/dev/null
	git push -q origin --delete "upstream-$branch"
done
git branch --set-upstream-to=origin/main kept-worktree >/dev/null
git tag gone-plain
# The previous two-scan branch discovery, retained for comparison.
baseline_gone_branches() {
	local all_branches gone_list branch
	all_branches=$(git for-each-ref --sort=-committerdate --format='%(refname:lstrip=2)' refs/heads/) || return
	gone_list=$'\n'$(git for-each-ref --format='%(refname:lstrip=2) %(upstream:track)' refs/heads/ | awk '/\[gone\]/ {print $1}')$'\n' || return
	while IFS= read -r branch; do
		if [[ -n $branch && $gone_list == *$'\n'"$branch"$'\n'* ]]; then
			printf '%s\n' "$branch"
		fi
	done <<<"$all_branches"
	return 0
}

repeat_gone_discovery() {
	local i
	for ((i = 0; i < 5; i++)); do
		"$1" >/dev/null
	done
}

expect_eq 'one scan retains the ordered gone branches' "$(baseline_gone_branches)" "$(branches_with_gone_upstream)"
(
	TIMEFORMAT='gone discovery baseline (5 calls): %3R s'
	time repeat_gone_discovery baseline_gone_branches
	TIMEFORMAT='gone discovery candidate (5 calls): %3R s'
	time repeat_gone_discovery branches_with_gone_upstream
)

read_worktrees
picked=$(prune_candidates gone)
expect_in 'the dbm list holds plain branches' $'gone-plain\tbranch\t[branch]' "$picked"
expect_in 'the dbm list holds worktrees' "[worktree] $tmp/gone" "$picked"
expect_eq 'the dbm list leaves out locked worktrees' '' "$(grep -F delete-locked <<<"$picked" || true)"
expect_eq 'the dbm list leaves out the current branch' '' "$(awk -F'\t' '$1 == "main"' <<<"$picked")"
expect_eq 'the dbm list leaves out branches whose upstream exists' '' "$(grep -F kept-worktree <<<"$picked" || true)"
git branch prune-only
git push -qu origin prune-only
git --git-dir="$tmp/origin.git" update-ref -d refs/heads/prune-only
git init -q --bare "$tmp/second.git"
git remote add second "$tmp/second.git"
git branch prune-second
git push -qu second prune-second
git --git-dir="$tmp/second.git" update-ref -d refs/heads/prune-second
git remote add dead "$tmp/no-such-remote.git"
# A copy of the alias, with the stub in place of the terminal question.
mkdir -p "$tmp/aliases/bin"
cp "$repo/bin/git-dbm" "$repo/bin/_shared.sh" "$repo/bin/_remote.sh" "$repo"/bin/_prune*.sh "$tmp/aliases/bin/"
declare -f ask_yes >>"$tmp/aliases/bin/_prune.sh"
export answer_yes=yes
if ! git -c gitaliases.dir="$tmp/aliases" dbm >"$tmp/out" 2>&1; then
	cat "$tmp/out" >&2
	exit 1
fi
expect_in 'git dbm prints the branch labels' 'gone-plain [branch]' "$(<"$tmp/out")"
expect_in 'git dbm prints the worktree labels' "gone-worktree [worktree] $tmp/gone" "$(<"$tmp/out")"
expect_eq 'git dbm deletes the gone branches' '' "$(git branch --list 'gone-*')"
expect_eq 'git dbm prunes before it builds the list' '' "$(git branch --list prune-only)"
expect_eq 'git dbm prunes each remote, not only origin' '' "$(git branch --list prune-second)"
expect_in "git dbm warns about a remote it can not fetch" "could not fetch dead" "$(<"$tmp/out")"
git remote remove second
git remote remove dead
expect_eq 'git dbm deletes the gone worktree folders' no "$(exists "$tmp/gone")"
expect_eq 'git dbm leaves the locked worktree files' yes "$(exists "$tmp/locked/file.txt")"
expect_eq 'git dbm leaves a worktree whose upstream exists' yes "$(exists "$tmp/kept/file.txt")"
expect_eq 'removing worktrees keeps the shared stash' "$stash_before" "$(git rev-parse refs/stash)"

git branch --set-upstream-to=origin/main main >/dev/null
git tag kept-worktree

# A stub fzf on PATH saves the menu it got, then picks the line that starts with $pick.
mkdir -p "$tmp/fzf-sb"
cat >"$tmp/fzf-sb/fzf" <<'EOF'
#!/usr/bin/env bash
menu=$(cat)
printf '%s\n' "$menu" >"$scratch/menu"
printf '%s\n' "$menu" | grep -m 1 "^$pick "
EOF
chmod +x "$tmp/fzf-sb/fzf"
sb_path=$(cd "$tmp/fzf-sb" && pwd):$PATH
sb_out=$(PATH=$sb_path pick=kept-worktree git sb 2>/dev/null)
expect_eq 'git sb prints the folder of a branch in another worktree' "__cd__ $tmp/kept" "$sb_out"
expect_in 'git sb marks the branch of this worktree' '(this worktree)' "$(<"$tmp/menu")"
expect_eq 'git sb leaves colour out of its menu under NO_COLOR' '' "$(grep -F $'\033' "$tmp/menu" || true)"
expect_eq 'the fzf preview leaves colour out under NO_COLOR' '' "$(bash -c "${log_preview//\{1\}/main}" | grep -F $'\033' || true)"
