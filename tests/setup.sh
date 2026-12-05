#!/usr/bin/env bash
# setup checks, sourced by test.sh.
# --- a git that knows these aliases and nothing else ------------------------

export GIT_CONFIG_GLOBAL="$tmp/test.gitconfig"
export GIT_CONFIG_NOSYSTEM=1
export NO_COLOR=1

git config --global gitaliases.dir "$repo"
git config --global include.path "$repo/aliases.gitconfig"
git config --global user.name 'Test User'
git config --global user.email 'test@example.com'
git config --global commit.gpgsign false
git config --global init.defaultBranch main

git init -q --bare "$tmp/origin.git"
git clone -q "$tmp/origin.git" "$tmp/work" 2>/dev/null
cd "$tmp/work"

echo one >file.txt
git add -A
git commit -qm 'init'
git push -q -u origin main
git remote set-head origin --auto >/dev/null
