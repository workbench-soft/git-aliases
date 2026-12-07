#!/usr/bin/env bash
# basics checks, sourced by test.sh.
# --- one alias at a time ----------------------------------------------------

expect_eq 'git b names the branch' main "$(git b)"

git cb 'Feature X!' >/dev/null 2>&1
expect_eq 'git cb turns the name into a slug' feature-x "$(git b)"
git checkout -q main
git cb '--Odd..Name/.x.' >/dev/null 2>&1
expect_eq 'git cb drops the dots git refuses' odd.name/x "$(git b)"
git checkout -q main
git cb 'Update yarn.lock.' >/dev/null 2>&1
expect_eq 'git cb renames a .lock ending git refuses' update-yarn-lock "$(git b)"
git checkout -q main
git cb 'docs/./fix' >/dev/null 2>&1
expect_eq 'git cb drops a dot folder between slashes' docs/fix "$(git b)"
git checkout -q feature-x

expect_refusal 'git c refuses an empty message' 'usage: git c' git c

for alias_name in c cb co cp r; do
	expect_refusal "git $alias_name -h prints the usage" "usage: git $alias_name" git "$alias_name" -h
done

for alias_name in cb co cp; do
	expect_refusal "git $alias_name with no arguments prints the usage" "usage: git $alias_name" git "$alias_name"
done

git init -q "$tmp/no-remote"
expect_refusal 'an alias in a repo with no remote says so' 'no remote set up' git -C "$tmp/no-remote" master
expect_refusal 'git r -h works in a repo with no remote' 'usage: git r' git -C "$tmp/no-remote" r -h
expect_eq 'git p stops at the missing remote' 'error: no remote set up, add one with: git remote add origin <url>' "$(git -C "$tmp/no-remote" p 2>&1 || true)"
expect_eq 'git cp stops at the missing remote' '' "$(git -C "$tmp/no-remote" cp -s msg 2>&1 | grep -F '+ git push' || true)"
git -C "$tmp/no-remote" commit -q --allow-empty -m 'first'
git -C "$tmp/no-remote" remote add origin "$tmp/origin.git"
expect_eq 'git srmb stops at the missing origin/HEAD' '' "$(git -C "$tmp/no-remote" srmb 2>&1 | grep -F 'fatal:' || true)"

# A fetch from git 2.48 on sets upstream/HEAD, so the fallback needs it gone.
git init -q "$tmp/other-remote"
git -C "$tmp/other-remote" remote add upstream "$tmp/origin.git"
git -C "$tmp/other-remote" fetch -q upstream
git -C "$tmp/other-remote" remote set-head upstream -d >/dev/null 2>&1 || true
# shellcheck source=bin/_shared.sh
helper_out=$(cd "$tmp/other-remote" && . "$repo/bin/_shared.sh" && pick_remote && remote_head_branch upstream)
expect_eq 'the single remote counts when none is called origin' upstream "${helper_out%%$'\n'*}"
expect_eq 'without upstream/HEAD the default branch falls back to main' main "${helper_out#*$'\n'}"
git -C "$tmp/other-remote" remote add fork "$tmp/origin.git"
expect_refusal 'two remotes and no origin get an error' 'more than one to choose from' git -C "$tmp/other-remote" srmb

expect_in 'the usage lists each flag' '-f  push with --force-with-lease' "$(git cp -h 2>&1 || true)"

echo two >>file.txt
git add -A
git c fixed the file >/dev/null 2>&1
expect_eq 'git c joins its words into the message' 'fixed the file' "$(git log -1 --format=%s)"

echo three >>file.txt
git add -A
git c -- -fixed with a dash >/dev/null 2>&1
expect_eq 'git c keeps a leading dash after --' '-fixed with a dash' "$(git log -1 --format=%s)"
git reset -q --soft HEAD~1

git c '--author=Other Person <other@example.com>' by someone else >/dev/null 2>&1
expect_eq 'git c hands a flag to git commit' 'Other Person|by someone else' "$(git log -1 --format='%an|%s')"
git reset -q --soft HEAD~1

git c --author 'Other Person <other@example.com>' separate author >/dev/null 2>&1
expect_eq 'git c keeps a separate author out of the message' 'Other Person|separate author' "$(git log -1 --format='%an|%s')"
git reset -q --soft HEAD~1

git c --author 'Other Person <other@example.com>' -- -leading dash >/dev/null 2>&1
expect_eq 'git c preserves the delimiter after an author' 'Other Person|-leading dash' "$(git log -1 --format='%an|%s')"
git reset -q --soft HEAD~1

head_before=$(git rev-parse HEAD)
expect_refusal 'git c refuses a missing author' '--author needs a value' git c message --author
expect_refusal 'git c refuses the delimiter as author' '--author needs a value' git c --author -- message
expect_refusal 'git c refuses an empty author' '--author needs a value' git c --author '' message
expect_eq 'git c leaves HEAD unchanged on missing author' "$head_before" "$(git rev-parse HEAD)"
expect_eq 'git c leaves the change staged' 'file.txt' "$(git diff --cached --name-only)"

expect_in 'git last prints the last commit' 'fixed the file' "$(git last)"

git sr1 >/dev/null 2>&1
expect_eq 'git sr1 removes the last commit' 'init' "$(git log -1 --format=%s)"
expect_eq 'git sr1 leaves its change staged' 'file.txt' "$(git diff --cached --name-only)"

git cp -s second commit >/dev/null 2>&1
expect_eq 'git cp makes the commit' 'second commit' "$(git log -1 --format=%s)"
expect_eq 'git cp pushes the commit' 'second commit' "$(git -C "$tmp/origin.git" log -1 --format=%s feature-x)"

echo junk >junk.txt
git hr --force >/dev/null 2>&1
expect_eq 'git hr removes untracked files' no "$(exists junk.txt)"
