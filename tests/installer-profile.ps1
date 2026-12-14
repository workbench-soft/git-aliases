# Reuse the real installer fixture, with a checkout path that must stay literal.
$profileRoot = Join-Path $Scratch 'clone $dollar ''quote'' `tick'
$profileShell = New-Item -ItemType Directory -Path (Join-Path $profileRoot 'shell') -Force
$profileFixture = Join-Path $profileRoot 'installer-functions.ps1'
Copy-Item -LiteralPath $fixture -Destination $profileFixture
Copy-Item -LiteralPath (Join-Path $root 'shell/install-git-config.ps1') -Destination $profileShell.FullName
Copy-Item -LiteralPath (Join-Path $root 'aliases.gitconfig') -Destination $profileRoot
. $profileFixture

# Accept only the disposable profile change; never source the real user profile.
function Confirm-Step([string]$Question) { return $true }
$profileFile = Join-Path $Scratch 'test-profile.ps1'
Set-Content -LiteralPath (Join-Path $profileShell.FullName 'git-sb.ps1') -Encoding Ascii -Value '$script:literalProfileLoaded = $true'
$script:literalProfileLoaded = $false
Add-ProfileWrapper
. $profileFile
Assert-True $script:literalProfileLoaded 'profile must load the literal checkout path'
$profileHash = File-Hash $profileFile
Add-ProfileWrapper
Assert-True ((File-Hash $profileFile) -eq $profileHash) 'profile rerun must leave the saved entry unchanged'
Write-Output 'installer cleanup acceptance passed'
