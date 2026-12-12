# Resolve the Git config edited by the Windows installer and back it up before alias cleanup.
$index = "$repo/aliases.gitconfig"
# Git reads HOME when it is set, and the user profile folder when it isn't.
$gitHome = if ($env:HOME) { $env:HOME } else { $HOME }
$userGitconfig = if ($env:GIT_CONFIG_GLOBAL) { $env:GIT_CONFIG_GLOBAL } else { Join-Path $gitHome '.gitconfig' }
$xdgHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $gitHome '.config' }
$xdgGitconfig = Join-Path $xdgHome 'git/config'
if (-not $env:GIT_CONFIG_GLOBAL -and -not (Test-Path -LiteralPath $userGitconfig) -and
    (Test-Path -LiteralPath $xdgGitconfig -PathType Leaf)) {
    $userGitconfig = $xdgGitconfig
}

# An alias set in the file itself beats the same alias from an include.
function Remove-ClashingAliases {
	if (-not (Test-Path -LiteralPath $userGitconfig -PathType Leaf)) { return }
	$ours = @(git config --file $index --name-only --get-regexp '^alias\.') -replace '^alias\.', ''
	$theirs = @(git config --file $userGitconfig --name-only --get-regexp '^alias\.') -replace '^alias\.', ''
	$clashes = @($ours | Where-Object { $theirs -contains $_ } | Sort-Object -Unique)
	if ($clashes.Count -eq 0) { return }

	Write-Host "Your $userGitconfig defines these aliases itself, so they would shadow the repo:"
	foreach ($name in $clashes) { Write-Host "  $name" }
	if (Confirm-Step "Remove the [alias] section from $userGitconfig?") {
		Save-Copy $userGitconfig
		git config --file $userGitconfig --remove-section alias
		Write-Host '  removed'
	} else {
		Write-Host '  left as is, so the repo aliases stay shadowed'
	}
	Write-Host
}

function Add-AliasInclude {
	git config --global gitaliases.dir $repo
	Write-Host "gitaliases.dir = $repo"
	if (@(git config --global --get-all include.path) -contains $index) {
		Write-Host "include.path already has $index"
	} else {
		git config --global --add include.path $index
		Write-Host "include.path += $index"
	}
	Write-Host
}
