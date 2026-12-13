#!/usr/bin/env bash
# Pre-commit checks, sourced by test.sh.
hook_repo="$tmp/hook repo"
hook_bin="$tmp/hook-bin"
mkdir -p "$hook_repo" "$hook_bin"
hook_bin_path=$(cd "$hook_bin" && pwd)
git init -q "$hook_repo"
cat >"$hook_repo/lint.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ ! -e scratch.txt ]]
[[ $(git ls-files --stage -- lint.sh) == 100755* ]]
[[ $(<tracked.txt) == good ]]
SH
cat >"$hook_bin/oxfmt" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == --version ]] && exit 0
shift 2
for file in "$@"; do
	[[ $(<"$file") != bad ]] || exit 1
done
SH
cat >"$hook_bin/markdownlint-cli2" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
shift
for file in "$@"; do
	[[ $(<"$file") != bad ]] || exit 1
done
SH
# The fixture uses deterministic tools, including on hosts with mise installed.
printf '#!/bin/sh\nexit 1\n' >"$hook_bin/mise"
chmod +x "$hook_repo/lint.sh" "$hook_bin/"*
printf 'good\n' >"$hook_repo/tracked.txt"
printf 'good\n' >"$hook_repo/-note.md"
git -C "$hook_repo" add -A
git -C "$hook_repo" update-index --chmod=+x lint.sh
git -C "$hook_repo" commit -qm initial

run_hook() (
	cd "$hook_repo"
	PATH="$hook_bin_path:$PATH" bash "$repo/hooks/pre-commit"
)

printf 'bad\n' >"$hook_repo/-note.md"
git -C "$hook_repo" add -- -note.md
printf 'good\n' >"$hook_repo/-note.md"
status=0
run_hook >/dev/null 2>&1 || status=$?
expect_eq 'hook rejects a staged formatting error hidden by an unstaged edit' 1 "$status"

printf 'good\n' >"$hook_repo/-note.md"
git -C "$hook_repo" add -- -note.md
printf 'good\n\n' >"$hook_repo/-note.md"
git -C "$hook_repo" add -- -note.md
printf 'bad\n' >"$hook_repo/-note.md"
printf 'bad\n' >"$hook_repo/tracked.txt"
printf 'scratch\n' >"$hook_repo/scratch.txt"
index_before=$(git -C "$hook_repo" ls-files --stage)
status=0
run_hook >/dev/null 2>&1 || status=$?
expect_eq 'hook ignores unstaged and untracked content' 0 "$status"
expect_eq 'hook preserves the index' "$index_before" "$(git -C "$hook_repo" ls-files --stage)"
expect_eq 'hook preserves working copy edits' bad "$(<"$hook_repo/-note.md")"
expect_eq 'hook preserves untracked files' yes "$(exists "$hook_repo/scratch.txt")"

# The whole-repo lint must also see staged content, not unstaged repairs.
git -C "$hook_repo" add tracked.txt
printf 'good\n' >"$hook_repo/tracked.txt"
status=0
run_hook >/dev/null 2>&1 || status=$?
expect_eq 'hook rejects a staged whole-repo lint error' 1 "$status"

# Exercise the mise subprocess too; lint failures must propagate through bash.
cat >"$hook_bin/mise" <<'SH'
#!/bin/sh
shift 2
exec "$@"
SH
status=0
run_hook >/dev/null 2>&1 || status=$?
expect_eq 'hook propagates lint failures through mise' 1 "$status"

git -C "$hook_repo" add tracked.txt
status=0
run_hook >/dev/null 2>&1 || status=$?
expect_eq 'hook passes valid staged content through mise' 0 "$status"
