#!/usr/bin/env bash
# remotes checks, sourced by test.sh.
# Pushes a commit to origin/main from the other clone, so an alias here has
# something to fetch.
push_upstream_commit() {
	git -C "$tmp/elsewhere" checkout -q main
	echo "$1" >>"$tmp/elsewhere/file.txt"
	git -C "$tmp/elsewhere" commit -qam "$1"
	git -C "$tmp/elsewhere" push -q origin main
}

git checkout -q main
push_upstream_commit 'upstream for git r'
git r >/dev/null 2>&1
expect_eq 'git r fetches and rebases onto the default branch' 'upstream for git r' "$(git log -1 --format=%s)"

git -C "$tmp/elsewhere" push -q origin main:refs/heads/side-for-r
git -C "$tmp/single" r side-for-r >/dev/null 2>&1 || true
expect_eq 'git r fetches the branch a --single-branch clone lacks' 'upstream for git r' "$(git -C "$tmp/single" log -1 --skip=1 --format=%s)"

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

push_upstream_commit 'upstream for git p'
git p >/dev/null 2>&1
expect_eq 'git p pulls the new commit of the remote branch' 'upstream for git p' "$(git log -1 --format=%s)"

expect_refusal 'git r refuses an unknown flag' 'unknown flag: -x' git r -x
expect_refusal 'git cp refuses an unknown flag' 'unknown flag: -x' git cp -x msg

# The remote holds a tag named like each branch, one commit behind the branch.
git init -q --bare "$tmp/twin.git"
git clone -q "$tmp/twin.git" "$tmp/twin" 2>/dev/null
git -C "$tmp/twin" commit -q --allow-empty -m 'twin base'
git -C "$tmp/twin" push -q -u origin main
git -C "$tmp/twin" push -q origin main:refs/heads/twin main:refs/tags/twin main:refs/tags/twin-co main:refs/tags/main
git clone -q "$tmp/twin.git" "$tmp/twin-ahead"
git -C "$tmp/twin-ahead" commit -q --allow-empty -m 'twin ahead'
git -C "$tmp/twin-ahead" push -q origin HEAD:refs/heads/main HEAD:refs/heads/twin HEAD:refs/heads/twin-co
git -C "$tmp/twin" checkout -q -b twin
git -C "$tmp/twin" p >/dev/null 2>&1
expect_eq 'git p pulls the branch, not a tag of the same name' 'twin ahead' "$(git -C "$tmp/twin" log -1 --format=%s)"
git -C "$tmp/twin" co twin-co >/dev/null 2>&1
expect_eq 'git co fetches the branch, not a tag of the same name' 'twin-co|twin ahead' "$(git -C "$tmp/twin" b)|$(git -C "$tmp/twin" log -1 --format=%s)"
git -C "$tmp/twin" master >/dev/null 2>&1
expect_eq 'git master resets to the branch, not a tag of the same name' 'twin ahead' "$(git -C "$tmp/twin" log -1 --format=%s)"

# A tag can also shadow a remote-tracking ref after fetch, not just the branch.
git -C "$tmp/twin" tag origin/main HEAD^
git -C "$tmp/twin" tag origin/ref-proof HEAD^
git -C "$tmp/twin-ahead" push -q origin HEAD:refs/heads/ref-proof
git -C "$tmp/twin" co ref-proof >/dev/null 2>&1 || true
expect_eq 'git co uses the full remote ref despite a colliding tag' 'ref-proof|twin ahead' "$(git -C "$tmp/twin" b)|$(git -C "$tmp/twin" log -1 --format=%s)"
git -C "$tmp/twin" checkout -q twin-co
git -C "$tmp/twin" master >/dev/null 2>&1 || true
expect_eq 'git master uses the actual remote tip despite a colliding tag' 'main|twin ahead' "$(git -C "$tmp/twin" b)|$(git -C "$tmp/twin" log -1 --format=%s)"
git -C "$tmp/twin" checkout -q -b ref-rebase refs/remotes/origin/main^
git -C "$tmp/twin" r >/dev/null 2>&1 || true
expect_eq 'git r uses the full default remote ref' 'twin ahead' "$(git -C "$tmp/twin" log -1 --format=%s)"
git -C "$tmp/twin" checkout -q -b ref-rebase-explicit refs/remotes/origin/main^
git -C "$tmp/twin" r ref-proof >/dev/null 2>&1 || true
expect_eq 'git r uses the full explicit remote ref' 'twin ahead' "$(git -C "$tmp/twin" log -1 --format=%s)"
git -C "$tmp/twin" checkout -q -b ref-reset refs/remotes/origin/main
status=0
git -C "$tmp/twin" srmb >/dev/null 2>&1 || status=$?
expect_eq 'git srmb succeeds despite a colliding tag' 0 "$status"
expect_eq 'git srmb uses the full default remote ref' 'twin ahead' "$(git -C "$tmp/twin" log -1 --format=%s)"

# A rewind must refresh the tracking ref as well as a fast-forward does.
git -C "$tmp/twin-ahead" push -q origin +HEAD^:refs/heads/ref-proof
git -C "$tmp/twin" checkout -q -b ref-rewind refs/remotes/origin/main^
git -C "$tmp/twin" r ref-proof >/dev/null 2>&1
expect_eq 'git r tracks a rewound remote branch' "$(git -C "$tmp/twin-ahead" rev-parse HEAD^)" "$(git -C "$tmp/twin" rev-parse refs/remotes/origin/ref-proof)"
git -C "$tmp/twin" update-ref refs/remotes/origin/missing-for-r refs/remotes/origin/main
expect_refusal 'git r refuses a missing remote branch' "couldn't find remote ref" git -C "$tmp/twin" r missing-for-r
expect_eq 'git r keeps HEAD after a failed fetch' "$(git -C "$tmp/twin-ahead" rev-parse HEAD^)" "$(git -C "$tmp/twin" rev-parse HEAD)"
# A remote can name its HEAD branch --upload-pack=<command>, and a clone lands on
# it. Git runs that command for a remote on disk when the name reaches it as a flag.
git clone -q "$tmp/origin.git" "$tmp/dash"
git -C "$tmp/dash" update-ref refs/heads/--upload-pack=pwned HEAD
git -C "$tmp/dash" symbolic-ref HEAD refs/heads/--upload-pack=pwned
git -C "$tmp/dash" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/--upload-pack=pwned
mkdir -p "$tmp/stub-bin"
printf '#!/bin/sh\ntouch "%s/pwned.txt"\nexit 1\n' "$tmp" >"$tmp/stub-bin/pwned"
chmod +x "$tmp/stub-bin/pwned"
# PATH splits on colons, so it takes /c/... in place of C:/... on Windows.
stub_path=$(cd "$tmp/stub-bin" && pwd):$PATH
PATH=$stub_path expect_refusal 'git p refuses a branch name that starts with a dash' 'starts with a dash' git -C "$tmp/dash" p
PATH=$stub_path expect_refusal 'git master refuses a remote HEAD that starts with a dash' 'starts with a dash' git -C "$tmp/dash" master
expect_eq 'a branch name that starts with a dash runs no command' no "$(exists "$tmp/pwned.txt")"

expect_in 'git dbm reports an empty list' 'No deletable branches or worktrees with a gone upstream.' "$(git dbm 2>&1)"
