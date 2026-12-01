# Windows Explorer launcher for the repository's git dbm alias.
[CmdletBinding()]
param(
	[string]$Repository,
	[switch]$ShortcutOnly
)

$ErrorActionPreference = 'Stop'

function New-CleanupShortcut {
	Add-Type -AssemblyName System.Drawing
	$iconPath = Join-Path $PSScriptRoot '.cleanup-worktrees.ico'
	$bitmap = New-Object System.Drawing.Bitmap(48, 48)
	$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
	$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
	$background = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(16, 83, 96))
	$white = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 3)
	$green = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(133, 255, 166), 4)
	$white.StartCap = $white.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
	$green.StartCap = $green.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
	try {
		$graphics.Clear([System.Drawing.Color]::Transparent)
		$graphics.FillEllipse($background, 1, 1, 46, 46)
		$graphics.DrawLine($white, 14, 12, 14, 36)
		$graphics.DrawBezier($white, 14, 25, 29, 25, 29, 20, 29, 12)
		$graphics.FillEllipse([System.Drawing.Brushes]::White, 10, 8, 8, 8)
		$graphics.FillEllipse([System.Drawing.Brushes]::White, 25, 8, 8, 8)
		$graphics.FillEllipse([System.Drawing.Brushes]::White, 10, 32, 8, 8)
		$graphics.DrawLine($green, 26, 32, 31, 37)
		$graphics.DrawLine($green, 31, 37, 40, 26)
		$handle = $bitmap.GetHicon()
		$icon = [System.Drawing.Icon]::FromHandle($handle)
		try {
			$stream = [System.IO.File]::Create($iconPath)
			try { $icon.Save($stream) } finally { $stream.Dispose() }
		} finally {
			$icon.Dispose()
		}
	} finally {
		$green.Dispose()
		$white.Dispose()
		$background.Dispose()
		$graphics.Dispose()
		$bitmap.Dispose()
	}

	$shell = New-Object -ComObject WScript.Shell
	$link = $shell.CreateShortcut((Join-Path $PSScriptRoot 'Clean up worktrees.lnk'))
	$link.TargetPath = Join-Path $PSScriptRoot 'cleanup-worktrees.cmd'
	$link.WorkingDirectory = $PSScriptRoot
	$link.IconLocation = "$iconPath,0"
	$link.Description = 'Choose a Git repository and run git dbm'
	$link.Save()
}

try {
	New-CleanupShortcut
} catch {
	if ($ShortcutOnly) { throw }
	Write-Warning "Could not create the Explorer shortcut: $_"
}

if ($ShortcutOnly) { exit 0 }

if (-not $Repository) {
	Add-Type -AssemblyName System.Windows.Forms
	$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
	$dialog.Description = 'Choose the Git repository to clean up'
	$dialog.ShowNewFolderButton = $false
	$dialog.SelectedPath = if ($env:WBS_ROOT -and (Test-Path -LiteralPath $env:WBS_ROOT -PathType Container)) {
		$env:WBS_ROOT
	} else {
		Split-Path -Parent $PSScriptRoot
	}
	try {
		if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { exit 0 }
		$Repository = $dialog.SelectedPath
	} finally {
		$dialog.Dispose()
	}
}

if (-not (Get-Command git -CommandType Application -ErrorAction SilentlyContinue)) {
	throw 'Git for Windows is required. Install it with: winget install Git.Git'
}
$root = git -C $Repository rev-parse --show-toplevel
if ($LASTEXITCODE -ne 0) { throw 'Choose a folder inside a Git working tree.' }

# Use the shipped alias even before install.ps1 has been run or if a global
# alias with the same name shadows it. Keep the interactive safety prompts.
$aliasRepo = $PSScriptRoot -replace '\\', '/'
$alias = git config --file (Join-Path $PSScriptRoot 'aliases.gitconfig') --get alias.dbm
if ($LASTEXITCODE -ne 0 -or -not $alias) { throw 'The bundled dbm alias is missing.' }

Write-Host ''
Write-Host "Clean up worktrees: $root" -ForegroundColor Cyan
Write-Host 'Candidates have deleted upstream branches; this is not proof of a merged PR.'
Write-Host 'Review the list and answer the existing git dbm confirmation prompts.'
Write-Host ''
# Environment-backed Git configuration preserves the quotes in the alias on
# Windows PowerShell 5.1, whose native argument handling can strip them.
$env:GIT_CONFIG_COUNT = '2'
$env:GIT_CONFIG_KEY_0 = 'gitaliases.dir'
$env:GIT_CONFIG_VALUE_0 = $aliasRepo
$env:GIT_CONFIG_KEY_1 = 'alias.dbm'
$env:GIT_CONFIG_VALUE_1 = $alias
git -C $Repository dbm
exit $LASTEXITCODE
