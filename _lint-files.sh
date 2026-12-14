#!/usr/bin/env bash
# Sourced by lint.sh: tracked file modes and script contract.
chmod_hint='run chmod +x, or on Windows git update-index --chmod=+x'
# Each process start costs tens of milliseconds on Windows, and this runs
# before each commit, so the checks read files with bash and call git once.
tracked=$'\n'$(git ls-files)$'\n'
tracked_executables=$'\n'$(git ls-files --stage | awk -F'\t' '$1 ~ /^100755 / {print $2}')$'\n'

# NTFS has no exec bit, so a tracked file goes by the mode git stored for it.
is_executable() {
	if [[ $tracked == *$'\n'"$1"$'\n'* ]]; then
		[[ $tracked_executables == *$'\n'"$1"$'\n'* ]]
	else
		[[ -x $1 ]]
	fi
}

count_scripts() {
	local scripts=(bin/git-*)
	printf '%d\n' "${#scripts[@]}"
}

check_scripts() {
	local index=$1 script helper entry first second text
	for script in bin/git-*; do
		is_executable "$script" || problem "$script: not executable, $chmod_hint"
		{
			IFS= read -r first || true
			IFS= read -r second || true
		} <"$script"
		IFS= read -r -d '' text <"$script" || true
		[[ $first == '#!/usr/bin/env bash' ]] || problem "$script: first line must be #!/usr/bin/env bash"
		[[ $second == '# '?* ]] || problem "$script: line 2 must be a '# ' description comment"
		[[ $'\n'$text == *$'\nset -euo pipefail\n'* ]] || problem "$script: missing 'set -euo pipefail'"
		is_aliased "${script#bin/}" || problem "$script: no alias in $index runs it"
	done

	for helper in bin/_*.sh; do
		! is_executable "$helper" || problem "$helper: sourced, not run, so it should not be executable"
	done

	for entry in install.sh lint.sh test.sh hooks/pre-commit hooks/pre-push; do
		is_executable "$entry" || problem "$entry: not executable, $chmod_hint"
	done
}
