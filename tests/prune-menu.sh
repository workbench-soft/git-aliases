#!/usr/bin/env bash
# prune menu checks, sourced by test.sh.
# --- deleting branches and worktrees ----------------------------------------

# shellcheck source=bin/_shared.sh
. "$repo/bin/_shared.sh"
# shellcheck source=bin/_prune.sh
. "$repo/bin/_prune.sh"

git branch file.txt
expect_in 'the fzf preview shows a branch named like a file' 'init' "$(eval "${log_preview//'{1}'/file.txt}" 2>&1)"
git branch -q -D file.txt

# The stubs read scratch, since an exported tmp clashes with TMP on Windows.
# ask_yes logs each question and answers with $answer_yes.
ask_yes() {
	printf '%s\n' "$*" >>"$scratch/questions"
	[[ ${answer_yes:-no} == yes ]]
}

# A stub fzf on PATH saves the menu it got, then picks the lines whose branch is in $pick.
# Git runs aliases through /bin/sh, and dash on Linux drops an exported bash function.
export scratch=$tmp
mkdir -p "$tmp/fzf-db"
cat >"$tmp/fzf-db/fzf" <<'EOF'
#!/usr/bin/env bash
menu=$(cat)
printf '%s\n' "$menu" >"$scratch/menu"
printf '%s\n' "$@" >"$scratch/menu-args"
[[ ${cancel_db:-no} != yes ]] || exit 130
printf '%s\n' "$menu" | awk -F'\t' 'index("\n" ENVIRON["pick"] "\n", "\n" $1 "\n")'
EOF
chmod +x "$tmp/fzf-db/fzf"
PATH=$(cd "$tmp/fzf-db" && pwd):$PATH

git branch delete-plain
# A tag of the same name makes git print the branch as heads/delete-plain.
git tag delete-plain
git worktree add -q -b delete-clean "$tmp/clean worktree"
git worktree add -q -b delete-dirty "$tmp/dirty"
git worktree add -q -b delete-locked "$tmp/locked"
git worktree lock "$tmp/locked"
git worktree add -q --detach "$tmp/detached"
git worktree add -q -b delete-missing "$tmp/missing"
# NTFS rejects a tab or a newline in a folder name.
if [[ $on_windows == no ]]; then
	git worktree add -q -b delete-odd "$tmp/odd"$'\t\n'"path"
fi
git config branch.delete-clean.description 'private branch setting'
clean_gitdir=$(git -C "$tmp/clean worktree" rev-parse --absolute-git-dir)
echo dirty >>"$tmp/dirty/file.txt"
echo untracked >"$tmp/dirty/untracked.txt"
echo ignored >"$tmp/dirty/ignored.cache"
echo '*.cache' >>.git/info/exclude
echo ignored >"$tmp/clean worktree/ignored.cache"
echo shared-stash >>file.txt
git stash push -qm shared-stash
stash_before=$(git rev-parse refs/stash)

read_worktrees
menu=$(prune_candidates all)
expect_in 'the menu marks a plain branch' $'delete-plain\tbranch\t[branch]' "$menu"
expect_in 'the menu marks a worktree and shows its path' "[worktree] $tmp/clean worktree" "$menu"
expect_in 'the menu offers detached worktrees' '[worktree detached]' "$menu"
expect_eq 'the menu leaves out locked worktrees' '' "$(grep -F delete-locked <<<"$menu" || true)"
expect_eq 'the menu leaves out the current branch' '' "$(awk -F'\t' '$1 == "main"' <<<"$menu")"
menu_from_linked=$(cd "$tmp/dirty" && read_worktrees && prune_candidates all)
expect_eq 'from a linked worktree the menu leaves out the main one' '' "$(awk -F'\t' '$1 == "main"' <<<"$menu_from_linked")"
expect_eq 'from a linked worktree the menu leaves out that worktree' '' "$(grep -F delete-dirty <<<"$menu_from_linked" || true)"
menu_from_detached=$(cd "$tmp/detached" && read_worktrees && prune_candidates all)
expect_eq 'from a detached worktree the menu leaves out that worktree' '' "$(grep -F '[worktree detached]' <<<"$menu_from_detached" || true)"

cancel_db=yes git db >"$tmp/out" 2>&1
expect_in 'git db advertises the cancel key' 'Esc to cancel' "$(<"$tmp/menu-args")"
expect_eq 'cancel keeps the plain branch' yes "$(git show-ref --verify --quiet refs/heads/delete-plain && echo yes || echo no)"
expect_eq 'cancel keeps the worktree folder' yes "$(exists "$tmp/clean worktree")"
expect_eq 'cancel keeps the worktree branch' yes "$(git show-ref --verify --quiet refs/heads/delete-clean && echo yes || echo no)"

export pick=
git db >"$tmp/out" 2>&1
expect_eq 'git db deletes the worktree folder' no "$(exists "$tmp/clean worktree")"
expect_eq 'git db deletes the worktree metadata in .git' no "$(exists "$clean_gitdir")"
expect_eq 'git db deletes the branch ref' '' "$(git branch --list delete-clean)"
expect_eq 'git db deletes the branch config' '' "$(git config --get branch.delete-clean.description || true)"
expect_eq 'git db deletes the branch reflog' no "$(git reflog exists refs/heads/delete-clean && echo yes || echo no)"
expect_in 'git db hands fzf the labelled lines' '[branch]' "$(<"$tmp/menu")"
expect_eq 'git db deletes a plain branch picked with the rest' '' "$(git branch --list delete-plain)"
delete-clean\ndelete-plain'
git db >"$tmp/out" 2>&1
expect_eq 'git db deletes the worktree folder' no "$(exists "$tmp/clean worktree")"
expect_eq 'git db deletes the worktree metadata in .git' no "$(exists "$clean_gitdir")"
expect_eq 'git db deletes the branch ref' '' "$(git branch --list delete-clean)"
expect_eq 'git db deletes the branch config' '' "$(git config --get branch.delete-clean.description || true)"
expect_eq 'git db deletes the branch reflog' no "$(git reflog exists refs/heads/delete-clean && echo yes || echo no)"
expect_in 'git db hands fzf the labelled lines' '[branch]' "$(<"$tmp/menu")"
expect_eq 'git db deletes a plain branch picked with the rest' '' "$(git branch --list delete-plain)"
