#!/usr/bin/env bash
# assertions checks, sourced by test.sh.
total=0
failures=0

record_pass() { total=$((total + 1)); }

record_failure() {
	total=$((total + 1))
	failures=$((failures + 1))
	printf 'FAIL %s\n' "$1" >&2
	printf '  expected: %s\n' "$2" >&2
	printf '  actual:   %s\n' "$3" >&2
}

expect_eq() {
	if [[ $2 == "$3" ]]; then record_pass; else record_failure "$1" "$2" "$3"; fi
}

expect_in() {
	if [[ $3 == *"$2"* ]]; then record_pass; else record_failure "$1" "output containing '$2'" "$3"; fi
}

# Runs the command after the label and the fragment. It passes when the command
# exits non-zero and its output holds the fragment.
expect_refusal() {
	local label=$1 fragment=$2 output code=0
	shift 2
	output=$("$@" 2>&1) || code=$?
	if ((code == 0)); then
		record_failure "$label" 'a non-zero exit' 'exit 0'
	else
		expect_in "$label" "$fragment" "$output"
	fi
}

exists() {
	if [[ -e $1 ]]; then echo yes; else echo no; fi
}
