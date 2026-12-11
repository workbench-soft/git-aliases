#!/usr/bin/env bash
# branches checks, sourced by test.sh.
git srmb >/dev/null 2>&1
expect_eq 'git srmb moves HEAD to the merge base' "$(git rev-parse origin/main)" "$(git rev-parse HEAD)"

git reset -q --hard
git master >/dev/null 2>&1
expect_eq 'git master lands on the default branch' main "$(git b)"

git worktree add -q -b master-elsewhere "$tmp/master-elsewhere"
echo keep >"$tmp/master-elsewhere/keep.txt"
expect_refusal 'git master names the worktree that holds the default branch' "main is checked out at $tmp/work" git -C "$tmp/master-elsewhere" master
expect_eq 'git master there keeps the local changes' yes "$(exists "$tmp/master-elsewhere/keep.txt")"
git worktree remove --force "$tmp/master-elsewhere"
git branch -q -D master-elsewhere

# A copy of the alias, with a stub in place of the terminal question.
mkdir -p "$tmp/master-alias/bin"
cp "$repo/bin/git-master" "$repo/bin/_shared.sh" "$tmp/master-alias/bin/"
# shellcheck disable=SC2016
echo 'ask_yes() { [[ ${answer_yes:-no} == yes ]]; }' >>"$tmp/master-alias/bin/_shared.sh"
git commit -q --allow-empty -m 'local only'
expect_refusal 'git master lists the commits it would drop' 'local only' git -c gitaliases.dir="$tmp/master-alias" master
expect_eq 'a no keeps the local commit' 'local only' "$(git log -1 --format=%s)"
answer_yes=yes git -c gitaliases.dir="$tmp/master-alias" master >/dev/null 2>&1
expect_eq 'a yes resets to the remote' "$(git rev-parse origin/main)" "$(git rev-parse HEAD)"
git checkout -q --detach
git commit -q --allow-empty -m 'detached only'
expect_refusal 'git master lists the detached commits it would drop' 'detached only' git -c gitaliases.dir="$tmp/master-alias" master
expect_eq 'a no keeps the detached commit' 'detached only' "$(git log -1 --format=%s)"
git checkout -q main 2>/dev/null

git co feature-x >/dev/null 2>&1
expect_eq 'git co switches to a local branch' feature-x "$(git b)"

# A plumbing-created local ref may start with a dash, but checkout reads it as a flag.
git update-ref refs/heads/--detach HEAD
expect_refusal 'git co refuses a dash-prefixed local branch' 'starts with a dash' git co --detach
expect_eq 'refusal leaves the current branch checked out' feature-x "$(git b)"
git update-ref -d refs/heads/--detach

git clone -q "$tmp/origin.git" "$tmp/elsewhere"
git -C "$tmp/elsewhere" checkout -q -b remote-only
git -C "$tmp/elsewhere" commit -q --allow-empty -m 'made elsewhere'
git -C "$tmp/elsewhere" push -q -u origin remote-only

git co remote-only >/dev/null 2>&1
expect_eq 'git co fetches a branch only the remote has' remote-only "$(git b)"
git clone -q --single-branch "$tmp/origin.git" "$tmp/single"
git -C "$tmp/single" co remote-only >/dev/null 2>&1
expect_eq 'git co fetches a branch a --single-branch clone lacks' remote-only "$(git -C "$tmp/single" b)"

# The default branch is outside the configured fetch refspec of this clone.
git clone -q --single-branch --branch remote-only "$tmp/origin.git" "$tmp/restricted"
git -C "$tmp/restricted" fetch -q origin '+refs/heads/main:refs/remotes/origin/main'
git -C "$tmp/restricted" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git -C "$tmp/elsewhere" checkout -q main
git -C "$tmp/elsewhere" commit -q --allow-empty -m 'new default tip'
git -C "$tmp/elsewhere" push -q origin main
new_default=$(git -C "$tmp/elsewhere" rev-parse HEAD)
git -C "$tmp/restricted" r >/dev/null 2>&1
expect_eq 'git r refreshes the excluded default ref' "$new_default" "$(git -C "$tmp/restricted" rev-parse refs/remotes/origin/main)"
expect_eq 'git r rebases onto the new default tip' "$new_default" "$(git -C "$tmp/restricted" merge-base HEAD "$new_default")"
expect_eq 'git r preserves the configured fetch refspec' '+refs/heads/remote-only:refs/remotes/origin/remote-only' "$(git -C "$tmp/restricted" config --get remote.origin.fetch)"

# Exercise the real branch-picker output with a canceling fzf stub. Force the
# shared palette even in non-terminal CI to catch regressions on light themes.
mkdir -p "$tmp/sb-alias/bin"
cp "$repo/bin/git-sb" "$repo/bin/_shared.sh" "$tmp/sb-alias/bin/"
# A shell function is visible to command -v on Git Bash as well as Linux.
cat >>"$tmp/sb-alias/bin/_shared.sh" <<'EOF'
CLR_FAINT=
git worktree add -q -b sb-picker-linked "$tmp/sb-picker-linked"
sb_before=$(git b)
SB_MENU="$tmp/sb-menu" bash "$tmp/sb-alias/bin/git-sb"
expect_in 'git sb labels the current worktree in plain text' '(this worktree)' "$(<"$tmp/sb-menu")"
expect_in 'git sb names the linked worktree' 'sb-picker-linked' "$(<"$tmp/sb-menu")"
expect_eq 'git sb does not override the picker text foreground' '' "$(grep -F $'\033' "$tmp/sb-menu" || true)"
expect_eq 'canceling git sb leaves the branch unchanged' "$sb_before" "$(git b)"
git worktree remove "$tmp/sb-picker-linked"
git branch -q -D sb-picker-linked
\033[38;5;244m'
CLR_OFF=
git worktree add -q -b sb-picker-linked "$tmp/sb-picker-linked"
sb_before=$(git b)
SB_MENU="$tmp/sb-menu" PATH="$tmp/fzf-sb:$PATH" bash "$tmp/sb-alias/bin/git-sb"
expect_in 'git sb labels the current worktree in plain text' '(this worktree)' "$(<"$tmp/sb-menu")"
expect_in 'git sb names the linked worktree' 'sb-picker-linked' "$(<"$tmp/sb-menu")"
expect_eq 'git sb does not override the picker text foreground' '' "$(grep -F $'\033' "$tmp/sb-menu" || true)"
expect_eq 'canceling git sb leaves the branch unchanged' "$sb_before" "$(git b)"
git worktree remove "$tmp/sb-picker-linked"
git branch -q -D sb-picker-linked
\033[0m'
fzf() {
	cat >"$SB_MENU"
	return 1
}
EOF
git worktree add -q -b sb-picker-linked "$tmp/sb-picker-linked"
sb_before=$(git b)
SB_MENU="$tmp/sb-menu" PATH="$tmp/fzf-sb:$PATH" bash "$tmp/sb-alias/bin/git-sb"
expect_in 'git sb labels the current worktree in plain text' '(this worktree)' "$(<"$tmp/sb-menu")"
expect_in 'git sb names the linked worktree' 'sb-picker-linked' "$(<"$tmp/sb-menu")"
expect_eq 'git sb does not override the picker text foreground' '' "$(grep -F $'\033' "$tmp/sb-menu" || true)"
expect_eq 'canceling git sb leaves the branch unchanged' "$sb_before" "$(git b)"
git worktree remove "$tmp/sb-picker-linked"
git branch -q -D sb-picker-linked
