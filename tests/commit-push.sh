#!/usr/bin/env bash
# Commit-and-push checks, sourced by test.sh.

cp_repo="$tmp/commit-push"
git clone -q "$tmp/origin.git" "$cp_repo"
git -C "$cp_repo" checkout -q --detach
echo staged >>"$cp_repo/file.txt"
git -C "$cp_repo" add file.txt
echo unstaged >>"$cp_repo/file.txt"
cp_head=$(git -C "$cp_repo" rev-parse HEAD)
cp_index=$(git -C "$cp_repo" write-tree)
cp_file=$(git -C "$cp_repo" hash-object file.txt)
cp_remote=$(git -C "$tmp/origin.git" rev-parse refs/heads/main)

expect_refusal 'git cp refuses detached HEAD' 'detached HEAD, switch to a branch' git -C "$cp_repo" cp detached
expect_refusal 'git cp -s refuses detached HEAD' 'detached HEAD, switch to a branch' git -C "$cp_repo" cp -s detached
expect_eq 'git cp keeps the detached HEAD' "$cp_head" "$(git -C "$cp_repo" rev-parse HEAD)"
expect_eq 'git cp keeps the index' "$cp_index" "$(git -C "$cp_repo" write-tree)"
expect_eq 'git cp keeps unstaged content' "$cp_file" "$(git -C "$cp_repo" hash-object file.txt)"
expect_eq 'git cp keeps the remote unchanged' "$cp_remote" "$(git -C "$tmp/origin.git" rev-parse refs/heads/main)"

git init -q --bare "$tmp/cp-empty.git"
git init -q "$tmp/cp-unborn"
git -C "$tmp/cp-unborn" remote add origin "$tmp/cp-empty.git"
echo first >"$tmp/cp-unborn/file.txt"
git -C "$tmp/cp-unborn" cp first commit >/dev/null 2>&1
expect_eq 'git cp pushes an unborn branch after its first commit' "$(git -C "$tmp/cp-unborn" rev-parse HEAD)" "$(git -C "$tmp/cp-empty.git" rev-parse refs/heads/main)"
