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

# A missing or ambiguous push destination must not change local work.
for kind in missing ambiguous; do
	cp_repo="$tmp/cp-$kind"
	git init -q "$cp_repo"
	echo base >"$cp_repo/file.txt"
	git -C "$cp_repo" add file.txt
	git -C "$cp_repo" commit -qm base
	if [[ $kind == ambiguous ]]; then
		git -C "$cp_repo" remote add one "$tmp/one.git"
		git -C "$cp_repo" remote add two "$tmp/two.git"
		error='more than one to choose from'
	else
		error='no remote set up'
	fi
	echo staged >>"$cp_repo/file.txt"
	git -C "$cp_repo" add file.txt
	echo unstaged >>"$cp_repo/file.txt"
	cp_head=$(git -C "$cp_repo" rev-parse HEAD)
	cp_index=$(git -C "$cp_repo" write-tree)
	cp_file=$(git -C "$cp_repo" hash-object file.txt)
	expect_refusal "git cp refuses a $kind remote" "$error" git -C "$cp_repo" cp message
	expect_refusal "git cp -s refuses a $kind remote" "$error" git -C "$cp_repo" cp -s message
	expect_eq "git cp keeps HEAD with a $kind remote" "$cp_head" "$(git -C "$cp_repo" rev-parse HEAD)"
	expect_eq "git cp keeps the index with a $kind remote" "$cp_index" "$(git -C "$cp_repo" write-tree)"
	expect_eq "git cp keeps the worktree with a $kind remote" "$cp_file" "$(git -C "$cp_repo" hash-object file.txt)"
done

# A failed index comparison is not evidence that there are staged changes.
mkdir -p "$tmp/cp-diff-error/bin"
cp "$repo/bin/git-cp" "$repo/bin/_shared.sh" "$repo/bin/_remote.sh" "$tmp/cp-diff-error/bin/"
cat >>"$tmp/cp-diff-error/bin/_shared.sh" <<'EOF'
git() {
	case $1 in
		symbolic-ref | rev-parse) return 0 ;;
		diff)
			printf 'index comparison failed\n' >&2
			return 7
			;;
		commit | push)
			touch "$CP_DIFF_WRITE"
			return 0
			;;
		*) return 99 ;;
	esac
}
EOF
cp_diff_write="$tmp/cp-diff-write"
cp_diff_status=0
cp_diff_output=$(CP_DIFF_WRITE="$cp_diff_write" bash "$tmp/cp-diff-error/bin/git-cp" -s message 2>&1) || cp_diff_status=$?
expect_eq 'git cp preserves the index comparison failure' 7 "$cp_diff_status"
expect_in 'git cp reports the index comparison failure' 'index comparison failed' "$cp_diff_output"
expect_eq 'git cp does not commit or push after a failed comparison' no "$(exists "$cp_diff_write")"
