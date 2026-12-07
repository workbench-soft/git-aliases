#!/usr/bin/env bash
# Safe help, exact previews, cancellation and explicit application in disposable repos.
mkdir -p "$tmp/hr-bin"
export HR_TEST_CALLS="$tmp/hr-calls"
cat >"$tmp/hr-bin/git" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$HR_TEST_CALLS"
exit 99
EOF
chmod +x "$tmp/hr-bin/git"
for flag in -h --help; do
	out=$(PATH="$tmp/hr-bin:$PATH" "$repo/bin/git-hr" "$flag")
	expect_in "git hr $flag explains safe use" 'usage: git hr' "$out"
done
expect_refusal 'git hr rejects unknown options before Git' 'unknown option: --typo' \
	env PATH="$tmp/hr-bin:$PATH" "$repo/bin/git-hr" --typo
expect_refusal 'git hr rejects conflicting flags before Git' 'cannot be combined' \
	env PATH="$tmp/hr-bin:$PATH" "$repo/bin/git-hr" --force --dry-run
expect_eq 'help and invalid arguments call no Git command' no "$(exists "$HR_TEST_CALLS")"

hr_repo="$tmp/hr-repo"
git init -q "$hr_repo"
printf 'original\n' >"$hr_repo/tracked.txt"
printf '*.cache\n' >"$hr_repo/.gitignore"
git -C "$hr_repo" add -A
git -C "$hr_repo" commit -qm 'reset fixture'
hr_head=$(git -C "$hr_repo" rev-parse HEAD)
printf 'staged\n' >"$hr_repo/tracked.txt"
git -C "$hr_repo" add tracked.txt
printf 'unstaged\n' >>"$hr_repo/tracked.txt"
printf 'scratch\n' >"$hr_repo/untracked file.txt"
printf 'keep\n' >"$hr_repo/ignored.cache"
out=$(git -C "$hr_repo" hr --dry-run)
expect_in 'preview names tracked edits' tracked.txt "$out"
expect_in 'preview names untracked files' 'untracked file.txt' "$out"
expect_in 'preview names the affected worktree' "$hr_repo" "$out"
expect_eq 'preview preserves unstaged text' $'staged\nunstaged' "$(<"$hr_repo/tracked.txt")"
expect_eq 'preview preserves staged text' staged "$(git -C "$hr_repo" show :tracked.txt)"
expect_eq 'preview preserves untracked files' yes "$(exists "$hr_repo/untracked file.txt")"
if command -v setsid >/dev/null 2>&1; then
	expect_refusal 'without a terminal the real prompt cancels' 'cancelled; nothing changed' \
		setsid --wait git -C "$hr_repo" hr </dev/null
	expect_eq 'no-terminal cancellation keeps untracked files' yes "$(exists "$hr_repo/untracked file.txt")"
fi

mkdir -p "$tmp/hr-cancel/bin"
cp "$repo/bin/git-hr" "$repo/bin/_shared.sh" "$tmp/hr-cancel/bin/"
printf '\nask_yes() { return 1; }\n' >>"$tmp/hr-cancel/bin/_shared.sh"
expect_refusal 'a declined confirmation does not apply' 'cancelled; nothing changed' \
	git -C "$hr_repo" -c gitaliases.dir="$tmp/hr-cancel" hr
expect_eq 'cancel preserves tracked edits' $'staged\nunstaged' "$(<"$hr_repo/tracked.txt")"
expect_eq 'cancel preserves untracked files' yes "$(exists "$hr_repo/untracked file.txt")"

printf '\nask_yes() { touch added-after-preview; return 0; }\n' >>"$tmp/hr-cancel/bin/_shared.sh"
expect_refusal 'a changed preview cancels before applying' 'changed after the preview' \
	git -C "$hr_repo" -c gitaliases.dir="$tmp/hr-cancel" hr
expect_eq 'changed-preview cancellation preserves edits' 
# Changing only the index or only the worktree list must cancel independently.
printf '\nask_yes() { echo late >staged-after-preview; git add -- staged-after-preview; return 0; }\n' >>"$tmp/hr-cancel/bin/_shared.sh"
expect_refusal 'a changed staged list cancels before applying' 'changed after the preview' \
	git -C "$hr_repo" -c gitaliases.dir="$tmp/hr-cancel" hr
expect_eq 'late staged file remains in the index' late "$(git -C "$hr_repo" show :staged-after-preview)"
expect_eq 'staged-list cancellation preserves original staged text' staged "$(git -C "$hr_repo" show :tracked.txt)"

printf '\nask_yes() { echo late >>.gitignore; return 0; }\n' >>"$tmp/hr-cancel/bin/_shared.sh"
expect_refusal 'a changed unstaged list cancels before applying' 'changed after the preview' \
	git -C "$hr_repo" -c gitaliases.dir="$tmp/hr-cancel" hr
expect_eq 'late unstaged change remains in the worktree' $'*.cache\nlate' "$(<"$hr_repo/.gitignore")"
expect_eq 'both cancellations preserve original unstaged edits' $'staged\nunstaged' "$(<"$hr_repo/tracked.txt")"
expect_eq 'both cancellations preserve the commit' "$hr_head" "$(git -C "$hr_repo" rev-parse HEAD)"

git -C "$hr_repo" hr --force >/dev/null 2>&1
expect_eq 'explicit apply restores tracked text' original "$(<"$hr_repo/tracked.txt")"
expect_eq 'explicit apply clears staged changes' '' "$(git -C "$hr_repo" diff --cached --name-only)"
expect_eq 'explicit apply removes untracked files' no "$(exists "$hr_repo/untracked file.txt")"
expect_eq 'explicit apply keeps ignored files' keep "$(<"$hr_repo/ignored.cache")"
expect_eq 'explicit apply keeps the commit' "$hr_head" "$(git -C "$hr_repo" rev-parse HEAD)"
expect_in 'a clean worktree has a clear outcome' 'Nothing to discard' "$(git -C "$hr_repo" hr)"

# An unstaged restoration to HEAD must not hide the staged modification.
printf 'hidden staged edit\n' >"$hr_repo/tracked.txt"
git -C "$hr_repo" add tracked.txt
printf 'original\n' >"$hr_repo/tracked.txt"
out=$(git -C "$hr_repo" hr --dry-run)
expect_in 'preview exposes hidden staged edits' $'Staged changes to discard:\nM\ttracked.txt' "$out"
expect_in 'preview exposes the unstaged restoration' $'Unstaged changes to discard:\nM\ttracked.txt' "$out"
expect_eq 'preview preserves hidden staged content' 'hidden staged edit' "$(git -C "$hr_repo" show :tracked.txt)"
git -C "$hr_repo" hr --force >/dev/null 2>&1
expect_eq 'explicit apply clears hidden staged changes' '' "$(git -C "$hr_repo" diff --cached --name-only)"
expect_eq 'explicit apply preserves HEAD text' original "$(<"$hr_repo/tracked.txt")"
staged\nunstaged' "$(<"$hr_repo/tracked.txt")"
expect_eq 'late untracked file remains after cancellation' yes "$(exists "$hr_repo/added-after-preview")"
expect_eq 'untracked-list cancellation preserves the index' staged "$(git -C "$hr_repo" show :tracked.txt)"
expect_eq 'untracked-list cancellation preserves the commit' "$hr_head" "$(git -C "$hr_repo" rev-parse HEAD)"

# Changing only the index or only the worktree list must cancel independently.
printf '\nask_yes() { echo late >staged-after-preview; git add -- staged-after-preview; return 0; }\n' >>"$tmp/hr-cancel/bin/_shared.sh"
expect_refusal 'a changed staged list cancels before applying' 'changed after the preview' \
	git -C "$hr_repo" -c gitaliases.dir="$tmp/hr-cancel" hr
expect_eq 'late staged file remains in the index' late "$(git -C "$hr_repo" show :staged-after-preview)"
expect_eq 'staged-list cancellation preserves original staged text' staged "$(git -C "$hr_repo" show :tracked.txt)"

printf '\nask_yes() { echo late >>.gitignore; return 0; }\n' >>"$tmp/hr-cancel/bin/_shared.sh"
expect_refusal 'a changed unstaged list cancels before applying' 'changed after the preview' \
	git -C "$hr_repo" -c gitaliases.dir="$tmp/hr-cancel" hr
expect_eq 'late unstaged change remains in the worktree' $'*.cache\nlate' "$(<"$hr_repo/.gitignore")"
expect_eq 'both cancellations preserve original unstaged edits' $'staged\nunstaged' "$(<"$hr_repo/tracked.txt")"
expect_eq 'both cancellations preserve the commit' "$hr_head" "$(git -C "$hr_repo" rev-parse HEAD)"

git -C "$hr_repo" hr --force >/dev/null 2>&1
expect_eq 'explicit apply restores tracked text' original "$(<"$hr_repo/tracked.txt")"
expect_eq 'explicit apply clears staged changes' '' "$(git -C "$hr_repo" diff --cached --name-only)"
expect_eq 'explicit apply removes untracked files' no "$(exists "$hr_repo/untracked file.txt")"
expect_eq 'explicit apply keeps ignored files' keep "$(<"$hr_repo/ignored.cache")"
expect_eq 'explicit apply keeps the commit' "$hr_head" "$(git -C "$hr_repo" rev-parse HEAD)"
expect_in 'a clean worktree has a clear outcome' 'Nothing to discard' "$(git -C "$hr_repo" hr)"

# An unstaged restoration to HEAD must not hide the staged modification.
printf 'hidden staged edit\n' >"$hr_repo/tracked.txt"
git -C "$hr_repo" add tracked.txt
printf 'original\n' >"$hr_repo/tracked.txt"
out=$(git -C "$hr_repo" hr --dry-run)
expect_in 'preview exposes hidden staged edits' $'Staged changes to discard:\nM\ttracked.txt' "$out"
expect_in 'preview exposes the unstaged restoration' $'Unstaged changes to discard:\nM\ttracked.txt' "$out"
expect_eq 'preview preserves hidden staged content' 'hidden staged edit' "$(git -C "$hr_repo" show :tracked.txt)"
git -C "$hr_repo" hr --force >/dev/null 2>&1
expect_eq 'explicit apply clears hidden staged changes' '' "$(git -C "$hr_repo" diff --cached --name-only)"
expect_eq 'explicit apply preserves HEAD text' original "$(<"$hr_repo/tracked.txt")"
