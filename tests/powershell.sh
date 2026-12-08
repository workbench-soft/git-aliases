#!/usr/bin/env bash
# powershell checks, sourced by test.sh.
# --- the PowerShell function ------------------------------------------------

if [[ $on_windows == yes ]] && command -v powershell >/dev/null 2>&1; then
	ps_installer=$(cygpath -w "$repo/tests/installer.ps1")
	ps_scratch=$(cygpath -w "$tmp/ps-installer")
	ps_acceptance=$(powershell -NoProfile -ExecutionPolicy Bypass -File "$ps_installer" -Scratch "$ps_scratch" 2>&1) || {
		printf '%s\n' "$ps_acceptance" >&2
		exit 1
	}
	expect_in 'Windows installer preserves the selected config and backup' 'installer cleanup acceptance passed' "$ps_acceptance"

	ps1_wrapper=$(cygpath -w "$repo/shell/git-sb.ps1")
	# The function wraps every git call, so a pipe into git has to reach git.
	ps_out=$(powershell -NoProfile -Command ". '$ps1_wrapper'; \$direct = 'piped' | git.exe hash-object --stdin; \$wrapped = 'piped' | git hash-object --stdin; \"\$direct \$wrapped\"")
	expect_eq 'the PowerShell git function hands a pipe on to git' "${ps_out%% *} ${ps_out%% *}" "${ps_out//$'\r'/}"

	# bin/git-sb writes the "__cd__ <path>" line and this function reads it, so
	# the two get checked together. A stub fzf on PATH picks kept-worktree.
	mkdir -p "$tmp/fzf-bin"
	printf '#!/bin/sh\ngrep -m 1 "^kept-worktree "\n' >"$tmp/fzf-bin/fzf"
	chmod +x "$tmp/fzf-bin/fzf"
	ps_cd=$(
		PATH=$(cd "$tmp/fzf-bin" && pwd):$PATH
		powershell -NoProfile -Command ". '$ps1_wrapper'; git sb 2>\$null; (Get-Location).Path.Replace([char]92, '/')"
	)
	expect_eq 'the PowerShell function moves to the folder git sb names' "$tmp/kept" "${ps_cd//$'\r'/}"

	# Windows PowerShell reads git output in the console code page unless told otherwise.
	git worktree add -q -b far-away "$tmp/Папка"
	: >"$tmp/Папка/ps-marker.txt"
	mkdir -p "$tmp/fzf-bin"
	printf '#!/bin/sh\ngrep -m 1 "^far-away "\n' >"$tmp/fzf-bin/fzf"
	chmod +x "$tmp/fzf-bin/fzf"
	cat >"$tmp/sb.ps1" <<EOF
\$env:PATH = '$(cygpath -w "$tmp/fzf-bin");' + \$env:PATH
. '$(cygpath -w "$repo/shell/git-sb.ps1")'
git sb *> \$null
Test-Path -LiteralPath ps-marker.txt
EOF
	ps_out=$(
		powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$tmp/sb.ps1")" 2>&1
	)
	expect_eq 'git sb in PowerShell goes to a folder with a non-ASCII name' True "${ps_out//$'\r'/}"
	git worktree remove --force "$tmp/Папка"
	git branch -q -D far-away
fi
