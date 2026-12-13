#!/usr/bin/env bash
# setup checks, sourced by test.sh.
# --- a git that knows these aliases and nothing else ------------------------

export GIT_CONFIG_GLOBAL="$tmp/test.gitconfig"
export GIT_CONFIG_NOSYSTEM=1
export NO_COLOR=1

# Write constant settings with a shell builtin; Git still quotes the two dynamic paths.
# Avoid four extra Git process launches on Windows for every test run.
printf '%s\n' '[user]' '  name = Test User' '  email = test@example.com' \
	'[commit]' '  gpgsign = false' '[init]' '  defaultBranch = main' >"$GIT_CONFIG_GLOBAL"
git config --global gitaliases.dir "$repo"
git config --global include.path "$repo/aliases.gitconfig"

git init -q --bare "$tmp/origin.git"
git clone -q "$tmp/origin.git" "$tmp/work" 2>/dev/null
cd "$tmp/work"

echo one >file.txt
git add -A
git commit -qm 'init'
git push -q -u origin main
git remote set-head origin --auto >/dev/null
