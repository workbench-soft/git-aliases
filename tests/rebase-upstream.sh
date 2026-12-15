#!/usr/bin/env bash
# Current-upstream rebase checks, sourced by tests/remotes.sh.

# A fork: origin is the copy, and the branch tracks main of the original.
git init -q --bare "$tmp/fork.git"
git clone -q "$tmp/origin.git" "$tmp/fork" 2>/dev/null
git -C "$tmp/fork" remote rename origin upstream
git -C "$tmp/fork" remote add origin "$tmp/fork.git"
git -C "$tmp/fork" checkout -q -b fork-work --track upstream/main
git -C "$tmp/fork" commit -q --allow-empty -m 'fork work'
push_upstream_commit 'upstream for git r -c'
git -C "$tmp/fork" r -c >/dev/null 2>&1 || true
expect_eq 'git r -c fetches the remote of the upstream' 'upstream for git r -c' "$(git -C "$tmp/fork" log -1 --skip=1 --format=%s)"

# A deleted remote branch must not leave a successful stale rebase.
git -C "$tmp/elsewhere" push -q origin main:refs/heads/gone-for-r
git -C "$tmp/fork" config fetch.prune false
git -C "$tmp/fork" fetch -q upstream
git -C "$tmp/fork" checkout -q -b gone-work --track upstream/gone-for-r
git -C "$tmp/fork" commit -q --allow-empty -m 'gone work'
git -C "$tmp/elsewhere" push -q origin :refs/heads/gone-for-r
gone_head=$(git -C "$tmp/fork" rev-parse HEAD)
expect_refusal 'git r -c refuses a deleted upstream' "couldn't find remote ref" git -C "$tmp/fork" r -c
expect_eq 'git r -c preserves HEAD after the upstream disappears' "$gone_head" "$(git -C "$tmp/fork" rev-parse HEAD)"

# A local branch can also be an upstream; no network fetch is needed.
git -C "$tmp/fork" checkout -q -b local-work --track fork-work
git -C "$tmp/fork" checkout -q fork-work
git -C "$tmp/fork" commit -q --allow-empty -m 'local upstream for git r -c'
git -C "$tmp/fork" checkout -q local-work
git -C "$tmp/fork" r -c >/dev/null 2>&1
expect_eq 'git r -c uses a local upstream' 'local upstream for git r -c' "$(git -C "$tmp/fork" log -1 --format=%s)"

# An untracked branch has no upstream fields; fail without moving HEAD.
git -C "$tmp/fork" checkout -q --no-track -b untracked-work
untracked_head=$(git -C "$tmp/fork" rev-parse HEAD)
expect_refusal 'git r -c refuses a branch without upstream' 'no upstream configured' git -C "$tmp/fork" r -c
expect_eq 'git r -c preserves HEAD without upstream' "$untracked_head" "$(git -C "$tmp/fork" rev-parse HEAD)"
