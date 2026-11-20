# Installs the PowerShell modules this machine needs, for the current user,
# from the PowerShell Gallery. A module that's already installed is left alone
# (no upgrades). Run by the module's [tasks.bootstrap] on every run.
$ErrorActionPreference = 'Stop'

$modules = @(
    'Microsoft.WinGet.Client'
    'Microsoft.Graph'
    'Az'
    'Pester'
    'PSScriptAnalyzer'
    'PassPushPosh'
)

foreach ($name in $modules) {
    if (Get-InstalledPSResource -Name $name -ErrorAction SilentlyContinue) { continue }
    Write-Output "installing PowerShell module $name"
    # PSGallery only: PowerShell 7.7 also registers Microsoft's container
    # registry (higher priority), where Microsoft.Graph's dependencies aren't found.
    Install-PSResource -Name $name -Repository PSGallery -Scope CurrentUser -TrustRepository -Quiet
}

$missing = @($modules | Where-Object { -not (Get-Module -ListAvailable -Name $_) })
if ($missing.Count -gt 0) {
    throw "PowerShell modules not available after install: $($missing -join ', ')"
}
Write-Output "PowerShell modules: $($modules -join ', ')"
