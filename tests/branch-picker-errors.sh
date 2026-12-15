#!/usr/bin/env bash
# Branch picker failure checks, sourced by test.sh.
mkdir -p "$tmp/sb-errors/bin"
cp "$repo/bin/git-sb" "$repo/bin/_shared.sh" "$repo/bin/_remote.sh" "$tmp/sb-errors/bin/"
cat >>"$tmp/sb-errors/bin/_shared.sh" <<'EOF'
git() {
	if [[ $1 == for-each-ref && $SB_GIT_FAIL == yes ]]; then
		printf 'inventory unavailable\n' >&2
		return 7
	fi
	command git "$@"
}
fzf() {
	cat >/dev/null
	touch "$SB_CALLED"
	return "$SB_PICKER_CODE"
}
EOF

sb_error_before=$(git b)
sb_error_called="$tmp/sb-errors-called"
sb_error_code=0
sb_error_output=$(SB_GIT_FAIL=yes SB_PICKER_CODE=0 SB_CALLED="$sb_error_called" bash "$tmp/sb-errors/bin/git-sb" 2>&1) || sb_error_code=$?
expect_eq 'git sb preserves the branch enumeration failure' 7 "$sb_error_code"
expect_in 'git sb reports the enumeration failure' 'inventory unavailable' "$sb_error_output"
expect_eq 'git sb does not open fzf after failed enumeration' no "$(exists "$sb_error_called")"

sb_error_code=0
SB_GIT_FAIL=no SB_PICKER_CODE=2 SB_CALLED="$sb_error_called" bash "$tmp/sb-errors/bin/git-sb" || sb_error_code=$?
expect_eq 'git sb preserves fzf failure status' 2 "$sb_error_code"
expect_eq 'git sb opened the picker after successful enumeration' yes "$(exists "$sb_error_called")"

for sb_cancel_code in 1 130; do
	sb_error_code=0
	SB_GIT_FAIL=no SB_PICKER_CODE="$sb_cancel_code" SB_CALLED="$sb_error_called" bash "$tmp/sb-errors/bin/git-sb" || sb_error_code=$?
	expect_eq 'git sb cancellation is a successful no-op' 0 "$sb_error_code"
done
expect_eq 'git sb failures and cancellation keep the branch' "$sb_error_before" "$(git b)"
