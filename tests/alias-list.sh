#!/usr/bin/env bash
# Alias listing error checks, sourced by test.sh.

alias_fixture="$tmp/broken-alias-index"
mkdir -p "$alias_fixture/bin"
cp "$repo/bin/git-a" "$repo/bin/_shared.sh" "$repo/bin/_remote.sh" "$alias_fixture/bin/"
printf '[alias\n' >"$alias_fixture/aliases.gitconfig"
expect_refusal 'git a reports a malformed index' 'bad config line' bash "$alias_fixture/bin/git-a"
