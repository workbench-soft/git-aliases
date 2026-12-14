#!/usr/bin/env bash
# Fails when the repo drifts from its rules: each alias runs a bin/ script, each
# script describes itself and has an alias and a README row, and the shell is clean.
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
cd "$repo"

problems=0

# shellcheck source=./_lint-index.sh
. "$repo/_lint-index.sh"
# shellcheck source=./_lint-files.sh
. "$repo/_lint-files.sh"

main() {
	check_index
	check_scripts "$index"
	check_readme
	run_shellcheck
	run_shfmt
	parse_powershell

	if ((problems)); then
		printf '\n%d problem(s)\n' "$problems" >&2
		exit 1
	fi
	printf 'ok: %d aliases, %d scripts\n' "${#alias_names[@]}" "$(count_scripts)"
}

problem() {
	printf 'FAIL %s\n' "$*" >&2
	problems=$((problems + 1))
}

run_shellcheck() {
	if ! command -v shellcheck >/dev/null 2>&1; then
		echo 'skipped shellcheck (not installed: brew install shellcheck)'
		return 0
	fi
	shellcheck --external-sources bin/* ./*.sh .github/scripts/*.sh hooks/* || problem 'shellcheck reported problems'
}

run_shfmt() {
	if ! command -v shfmt >/dev/null 2>&1; then
		echo 'skipped shfmt (not installed: brew install shfmt)'
		return 0
	fi
	shfmt --diff --case-indent bin/* ./*.sh .github/scripts/*.sh hooks/* ||
		problem 'shfmt reported formatting problems, run: shfmt --write --case-indent bin/* ./*.sh .github/scripts/*.sh hooks/*'
}

# PowerShell 7 comes first, then Windows PowerShell.
parse_powershell() {
	local shell_exe='' candidate files
	for candidate in pwsh powershell; do
		command -v "$candidate" >/dev/null 2>&1 || continue
		shell_exe=$candidate
		break
	done
	if [[ -z $shell_exe ]]; then
		echo 'skipped the PowerShell parse (not installed: brew install powershell)'
		return 0
	fi
	# One PowerShell start for all the files, since each start takes a second or so.
	files=$(printf '%s\n' ./*.ps1 shell/*.ps1)
	# shellcheck disable=SC2016  # PowerShell expands these, bash must not
	ps1_files=$files "$shell_exe" -NoProfile -Command '$failed = 0
		foreach ($file in $env:ps1_files -split "`n") {
			$errors = $null
			$path = (Resolve-Path -LiteralPath $file).Path
			[void][System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$errors)
			if ($errors.Count) {
				$failed++
				$errors | ForEach-Object { "${file}:$($_.Extent.StartLineNumber): $($_.Message)" }
			}
		}
		exit $failed' || problem "PowerShell can't parse the files above"
}

main
