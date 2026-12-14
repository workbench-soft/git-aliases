#!/usr/bin/env bash
# Sourced by lint.sh: alias index and README consistency.
index='aliases.gitconfig'
readme='README.md'
# shellcheck disable=SC2016  # the alias text itself, which git expands later
alias_prefix='!"$(git config gitaliases.dir)"/bin/'
alias_names=()
alias_scripts=()

# Reads each alias, checks it runs bin/git-<script>, and keeps the name and the
# script for the later checks.
check_index() {
	local entry alias_name command script line
	while IFS= read -r -d '' entry; do
		alias_name=${entry%%$'\n'*}
		alias_name=${alias_name#alias.}
		command=${entry#*$'\n'}

		if [[ $command != "$alias_prefix"* ]]; then
			problem "$index: alias '$alias_name' does not run a bin/ script: $command"
			continue
		fi
		script=${command#"$alias_prefix"}
		if [[ ! $script =~ ^git-[a-z0-9-]+$ ]]; then
			problem "$index: alias '$alias_name' has an odd script name: $script"
			continue
		fi
		[[ -f bin/$script ]] || problem "$index: alias '$alias_name' points at missing bin/$script"

		alias_names+=("$alias_name")
		alias_scripts+=("$script")
	done < <(git config --file "$index" --null --get-regexp '^alias\.')

	((${#alias_names[@]})) || problem "$index: no aliases found"

	local listed
	listed=$(printf '%s\n' ${alias_names[@]+"${alias_names[@]}"})
	[[ $listed == "$(LC_ALL=C sort <<<"$listed")" ]] || problem "$index: aliases are not sorted alphabetically"

	while IFS= read -r line; do
		case $line in
			'' | '#'* | '[alias]' | $'\t'*' = "!'*'"') ;;
			*) problem "$index: line is not <tab>name = \"!...\": $line" ;;
		esac
	done <"$index"
}

is_aliased() {
	local used
	for used in ${alias_scripts[@]+"${alias_scripts[@]}"}; do
		[[ $used == "$1" ]] && return 0
	done
	return 1
}

check_readme() {
	local alias_name text
	IFS= read -r -d '' text <"$readme" || true
	for alias_name in ${alias_names[@]+"${alias_names[@]}"}; do
		[[ $text == *"\`$alias_name\`"* ]] || problem "$readme: alias '$alias_name' is not documented"
	done
}
