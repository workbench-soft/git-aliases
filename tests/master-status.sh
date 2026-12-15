#!/usr/bin/env bash
# A failed status must never be interpreted as a clean worktree.
master_repo="$tmp/master-status"
git clone -q "$tmp/origin.git" "$master_repo"
git -C "$master_repo" remote set-head origin --auto >/dev/null
printf 'staged edit\n' >>"$master_repo/file.txt"
git -C "$master_repo" add file.txt
printf 'unstaged edit\n' >>"$master_repo/file.txt"
master_head=$(git -C "$master_repo" rev-parse HEAD)
master_index=$(git -C "$master_repo" write-tree)
master_content=$(git -C "$master_repo" hash-object file.txt)

mkdir -p "$tmp/master-status-bin"
cp "$repo/bin/git-master" "$repo/bin/_shared.sh" "$repo/bin/_remote.sh" "$tmp/master-status-bin/"
cat >>"$tmp/master-status-bin/_shared.sh" <<'EOF'

git() {
	if [[ $1 == status ]]; then
		echo 'simulated status failure' >&2
		return 42
	fi
	command git "$@"
}
EOF

master_status_run() (
	cd "$master_repo"
	bash "$tmp/master-status-bin/git-master"
)

expect_refusal 'git master refuses a failed status' 'cannot inspect local changes; nothing reset' master_status_run
expect_eq 'failed status preserves HEAD' "$master_head" "$(git -C "$master_repo" rev-parse HEAD)"
expect_eq 'failed status preserves the index' "$master_index" "$(git -C "$master_repo" write-tree)"
expect_eq 'failed status preserves unstaged edits' "$master_content" "$(git -C "$master_repo" hash-object file.txt)"
