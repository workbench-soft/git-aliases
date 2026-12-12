# Isolate the installer setup and functions without running its entry point.
param([Parameter(Mandatory)][string]$Scratch)
$ErrorActionPreference = 'Stop'

function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}

function File-Hash([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

$root = Split-Path -Parent $PSScriptRoot
New-Item -ItemType Directory -Path $Scratch | Out-Null
$ordinaryHome = Join-Path $Scratch 'ordinary home'
New-Item -ItemType Directory -Path $ordinaryHome | Out-Null
$ordinaryConfig = Join-Path $ordinaryHome '.gitconfig'
$selectedConfig = Join-Path $Scratch 'selected config.gitconfig'
Set-Content -LiteralPath $ordinaryConfig -Encoding Ascii -Value "[user]`n  name = Ordinary Home"
Set-Content -LiteralPath $selectedConfig -Encoding Ascii -Value "[alias]`n  co = checkout`n[user]`n  name = Keep Me"
$ordinaryHash = File-Hash $ordinaryConfig
$selectedHash = File-Hash $selectedConfig
$env:HOME = $ordinaryHome
$env:GIT_CONFIG_GLOBAL = $selectedConfig
$env:GIT_CONFIG_NOSYSTEM = '1'

# Preserve the real setup, including its resolved config path. A temporary
# script keeps PSScriptRoot meaningful and avoids touching the real clone.
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile(
    (Join-Path $root 'install.ps1'), [ref]$null, [ref]$parseErrors)
Assert-True ($parseErrors.Count -eq 0) 'installer must parse'
$lastFunction = $ast.EndBlock.Statements | Where-Object {
    $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $_.Name -eq 'Test-Install'
} | Select-Object -First 1
Assert-True ($null -ne $lastFunction) 'installer setup boundary missing'
$fixture = Join-Path $Scratch 'installer-functions.ps1'
$prefix = $ast.Extent.Text.Substring(0, $lastFunction.Extent.EndOffset - $ast.Extent.StartOffset)
Set-Content -LiteralPath $fixture -Encoding UTF8 -Value $prefix
Copy-Item -LiteralPath (Join-Path $root 'aliases.gitconfig') -Destination $Scratch
$fixtureShell = New-Item -ItemType Directory -Path (Join-Path $Scratch 'shell')
Copy-Item -LiteralPath (Join-Path $root 'shell/install-git-config.ps1') -Destination $fixtureShell.FullName
. $fixture

# Only the confirmation response is replaced; the real cleanup and backup run.
$script:answer = $false
$script:asked = ''
function Confirm-Step([string]$Question) {
    $script:asked = $Question
    return $script:answer
}

Assert-True ($userGitconfig -eq $selectedConfig) 'wrong selected config path'
Remove-ClashingAliases
Assert-True ($script:asked -eq "Remove the [alias] section from $selectedConfig?") 'wrong cleanup prompt'
Assert-True ((File-Hash $selectedConfig) -eq $selectedHash) 'declining changed selected config'
Assert-True ((File-Hash $ordinaryConfig) -eq $ordinaryHash) 'declining changed ordinary home'
Assert-True (@(Get-ChildItem -LiteralPath $Scratch -Recurse -Filter '*.bak.*').Count -eq 0) 'declining created a backup'

$script:answer = $true
$script:asked = ''
Remove-ClashingAliases
Assert-True ($script:asked -eq "Remove the [alias] section from $selectedConfig?") 'acceptance used wrong config'
$backups = @(Get-ChildItem -LiteralPath $Scratch -Filter 'selected config.gitconfig.bak.*')
Assert-True ($backups.Count -eq 1) 'selected config must have one backup'
Assert-True ((File-Hash $backups[0].FullName) -eq $selectedHash) 'backup must be byte exact'
Assert-True ((File-Hash $ordinaryConfig) -eq $ordinaryHash) 'accepting changed ordinary home'
Assert-True (@(Get-ChildItem -LiteralPath $ordinaryHome -Force -Filter '*.bak.*').Count -eq 0) 'ordinary home was backed up'
git config --global --get alias.co | Out-Null
Assert-True ($LASTEXITCODE -eq 1) 'accepted alias still present or config unreadable'
$keptName = git config --global --get user.name
Assert-True ($LASTEXITCODE -eq 0 -and $keptName -eq 'Keep Me') 'unrelated config lost'

$script:asked = ''
Remove-ClashingAliases
Assert-True ($script:asked -eq '') 'rerun asked to remove missing aliases'
Assert-True (@(Get-ChildItem -LiteralPath $Scratch -Filter 'selected config.gitconfig.bak.*').Count -eq 1) 'rerun created another backup'

# With no home config, Git uses the existing XDG config for global writes.
$env:HOME = Join-Path $Scratch 'xdg home'
$env:XDG_CONFIG_HOME = Join-Path $Scratch 'xdg config'
Remove-Item Env:GIT_CONFIG_GLOBAL
$xdgGitDir = Join-Path $env:XDG_CONFIG_HOME 'git'
New-Item -ItemType Directory -Path $env:HOME, $xdgGitDir -Force | Out-Null
$xdgConfig = Join-Path $xdgGitDir 'config'
Set-Content -LiteralPath $xdgConfig -Encoding Ascii -Value "[alias]`n  co = checkout`n[user]`n  name = XDG"
$xdgHash = File-Hash $xdgConfig
$confirmFixture = ${function:Confirm-Step}
. $fixture
Set-Item Function:Confirm-Step -Value $confirmFixture
Assert-True ($userGitconfig -eq $xdgConfig) 'wrong XDG config path'
Remove-ClashingAliases
$xdgBackups = @(Get-ChildItem -LiteralPath $xdgGitDir -Filter 'config.bak.*')
Assert-True ($xdgBackups.Count -eq 1) 'XDG config must have one backup'
Assert-True ((File-Hash $xdgBackups[0].FullName) -eq $xdgHash) 'XDG backup must be byte exact'
Assert-True (-not (Test-Path -LiteralPath (Join-Path $env:HOME '.gitconfig'))) 'home config unexpectedly created'
git config --file $xdgConfig --get alias.co | Out-Null
Assert-True ($LASTEXITCODE -eq 1) 'XDG alias was not removed'
Write-Output 'installer cleanup acceptance passed'
