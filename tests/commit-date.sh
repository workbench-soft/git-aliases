#!/usr/bin/env bash
# commit date checks, sourced by test.sh.

date_repo="$tmp/commit-date"
git init -q "$date_repo"
git -C "$date_repo" commit -q --allow-empty -m init
date_value='2001-02-03T04:05:06+00:00'
date_epoch=981173106

git -C "$date_repo" c --allow-empty --date "$date_value" dated commit >/dev/null 2>&1 || true
expect_eq 'git c forwards a separate date' "$date_epoch|dated commit" "$(git -C "$date_repo" log -1 --format='%at|%s')"
git -C "$date_repo" c --allow-empty "--date=$date_value" attached date >/dev/null 2>&1 || true
expect_eq 'git c preserves an attached date' "$date_epoch|attached date" "$(git -C "$date_repo" log -1 --format='%at|%s')"
git -C "$date_repo" c --allow-empty --date "$date_value" -- -dated >/dev/null 2>&1 || true
expect_eq 'git c preserves the delimiter after the date' "$date_epoch|-dated" "$(git -C "$date_repo" log -1 --format='%at|%s')"
git -C "$date_repo" c --allow-empty --author 'Other Person <other@example.com>' --date "$date_value" combined >/dev/null 2>&1 || true
expect_eq 'git c combines author and date' "Other Person|$date_epoch|combined" "$(git -C "$date_repo" log -1 --format='%an|%at|%s')"

date_head=$(git -C "$date_repo" rev-parse HEAD)
expect_refusal 'git c refuses a missing date' '--date needs a value' git -C "$date_repo" c --allow-empty message --date
expect_refusal 'git c refuses an empty date' '--date needs a value' git -C "$date_repo" c --allow-empty --date '' message
expect_refusal 'git c refuses the delimiter as date' '--date needs a value' git -C "$date_repo" c --allow-empty --date -- message
expect_eq 'git c leaves HEAD unchanged on missing dates' "$date_head" "$(git -C "$date_repo" rev-parse HEAD)"
