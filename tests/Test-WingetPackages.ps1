#requires -Version 5.1
<#
.SYNOPSIS
    Valida config/apps.json quanto a formato de IDs, duplicidade e regras do CLAUDE.md.

.DESCRIPTION
    Nao substitui a validacao "ao vivo" contra o winget (que exige Windows + winget
    instalado). Confirma: formato Publisher.Package dos IDs, ausencia de duplicatas,
    Docker Desktop desabilitado por padrao, e ausencia de Windhawk/MyDockFinder/temas
    na lista de instalacao automatica.
#>
[CmdletBinding()]
param(
    [string] $ConfigPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'config\apps.json')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$failures = New-Object System.Collections.Generic.List[string]
$passes = New-Object System.Collections.Generic.List[string]

if (-not (Test-Path -LiteralPath $ConfigPath)) {
    Write-Error "Arquivo nao encontrado: $ConfigPath"
    exit 1
}

$config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json

$allIds = New-Object System.Collections.Generic.List[string]
$idPattern = '^[A-Za-z0-9][A-Za-z0-9\.\-]*\.[A-Za-z0-9][A-Za-z0-9\.\-]*$'

foreach ($groupProp in $config.groups.PSObject.Properties) {
    $groupName = $groupProp.Name
    foreach ($app in $groupProp.Value.apps) {
        if ($app.id -notmatch $idPattern) {
            $failures.Add("Grupo '$groupName': ID com formato inesperado (esperado Publisher.Package): '$($app.id)'")
        } else {
            $passes.Add("Grupo '$groupName': ID '$($app.id)' com formato valido.")
        }
        $allIds.Add($app.id)

        if ($app.id -eq 'Docker.DockerDesktop') {
            $enabled = $true
            if ($app.PSObject.Properties.Name -contains 'enabled') { $enabled = [bool]$app.enabled }
            if ($enabled) {
                $failures.Add('Docker.DockerDesktop deve estar "enabled": false por padrao (CLAUDE.md secao 11).')
            } else {
                $passes.Add('Docker.DockerDesktop esta desabilitado por padrao.')
            }
        }
    }
}

$dupes = $allIds | Group-Object | Where-Object { $_.Count -gt 1 }
if ($dupes) {
    foreach ($d in $dupes) { $failures.Add("ID duplicado entre grupos: $($d.Name)") }
} else {
    $passes.Add('Nenhum ID duplicado entre grupos.')
}

$blockedNames = @('Windhawk', 'MyDockFinder')
$allNames = $config.groups.PSObject.Properties.Value.apps.name
foreach ($blocked in $blockedNames) {
    if ($allNames -contains $blocked) {
        $failures.Add("'$blocked' nao deve estar na instalacao automatica (CLAUDE.md secao 11).")
    } else {
        $passes.Add("'$blocked' ausente da instalacao automatica, como esperado.")
    }
}

if (-not $config.PSObject.Properties.Name -contains 'neverInstallAutomatically') {
    $failures.Add('Falta a lista neverInstallAutomatically em apps.json.')
} else {
    $passes.Add('Lista neverInstallAutomatically presente.')
}

Write-Host ''
Write-Host '=== Test-WingetPackages.ps1 ===' -ForegroundColor Cyan
Write-Host 'AVISO: esta e uma validacao ESTATICA de config/apps.json. A confirmacao "ao vivo"' -ForegroundColor Yellow
Write-Host '       de cada ID contra o catalogo winget requer Windows + winget e esta documentada' -ForegroundColor Yellow
Write-Host '       em docs/SOURCES.md (S25-S30), nao executada neste ambiente.' -ForegroundColor Yellow
foreach ($f in $failures) { Write-Host "  FAIL $f" -ForegroundColor Red }
Write-Host ("Resumo: {0} OK / {1} FALHA" -f $passes.Count, $failures.Count)

if ($failures.Count -gt 0) { exit 1 }
exit 0
