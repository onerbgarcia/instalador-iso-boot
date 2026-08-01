#requires -Version 5.1
<#
.SYNOPSIS
    Instala aplicativos via winget a partir de config/apps.json, por grupo e perfil.

.DESCRIPTION
    - Valida que o winget esta disponivel.
    - Atualiza as fontes oficiais (winget source update).
    - Para cada app do(s) grupo(s) selecionado(s): verifica se ja esta instalado
      (winget list --id <id> --exact), instala com --id --exact caso contrario.
    - Continua apos falha individual e resume sucesso/ja instalado/pulado/falha ao final.
    - Idempotente. Suporta -WhatIf.

.PARAMETER Profile
    Perfil de configuração: safe, minimal, developer ou gaming. Define os grupos padrao:
    safe/minimal/gaming -> base; developer -> base + dev.

.PARAMETER Groups
    Sobrescreve os grupos padrao do perfil (ex.: -Groups base,dev,security).

.PARAMETER IncludeDisabledApps
    Inclui apps marcados como "enabled: false" no apps.json (ex.: Docker Desktop).

.PARAMETER WhatIf
    Mostra o que seria instalado, sem aplicar nada.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('safe', 'minimal', 'developer', 'gaming')]
    [string] $Profile = 'safe',

    [string[]] $Groups,

    [switch] $IncludeDisabledApps
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'apps'
Assert-OnerbAdmin

$RepoRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $RepoRoot 'config\apps.json'
if (-not (Test-Path -LiteralPath $configPath)) {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'LoadConfig' -Target $configPath -Result FAILED -Message 'config/apps.json nao encontrado.'
    throw "Arquivo de configuracao nao encontrado: $configPath"
}
$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json

if (-not $Groups -or $Groups.Count -eq 0) {
    $Groups = switch ($Profile) {
        'developer' { @('base', 'dev') }
        default     { @('base') }
    }
}

$results = @()

$winget = Get-Command 'winget' -ErrorAction SilentlyContinue
if ($null -eq $winget) {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'ValidateWinget' -Result FAILED -Message 'winget nao encontrado no PATH. Instale o "App Installer" pela Microsoft Store e execute novamente.'
    Write-OnerbSummary -Results @([pscustomobject]@{ Operation = 'ValidateWinget'; Result = 'FAILED' }) -Title "apps.ps1 (perfil: $Profile)"
    exit 1
}
Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation 'ValidateWinget' -Result OK -Message $winget.Source

try {
    $update = Invoke-OnerbExternalCommand -FilePath 'winget.exe' -ArgumentList @('source', 'update')
    Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'UpdateSources' -Result OK -ExitCode $update.ExitCode -Message 'winget source update executado.'
} catch {
    Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation 'UpdateSources' -Result FAILED -Message $_.Exception.Message
}

function Test-OnerbAppInstalled {
    param([Parameter(Mandatory)][string] $Id)
    $list = Invoke-OnerbExternalCommand -FilePath 'winget.exe' -ArgumentList @('list', '--id', $Id, '--exact', '--accept-source-agreements')
    return ($list.ExitCode -eq 0 -and $list.StdOut -match [regex]::Escape($Id))
}

foreach ($groupName in $Groups) {
    $group = $config.groups.$groupName
    if ($null -eq $group) {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation "Group:$groupName" -Result SKIPPED -Message 'Grupo nao existe em config/apps.json.'
        continue
    }

    foreach ($app in $group.apps) {
        $enabled = $true
        if ($app.PSObject.Properties.Name -contains 'enabled') { $enabled = [bool]$app.enabled }

        if (-not $enabled -and -not $IncludeDisabledApps) {
            Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Install:$($app.id)" -Result SKIPPED -Message 'Desabilitado por padrao em apps.json (use -IncludeDisabledApps para instalar).'
            $results += [pscustomobject]@{ Operation = $app.id; Result = 'SKIPPED' }
            continue
        }

        try {
            if (Test-OnerbAppInstalled -Id $app.id) {
                Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Install:$($app.id)" -Target $app.id -Result ALREADY_CONFIGURED -Message "$($app.name) ja instalado."
                $results += [pscustomobject]@{ Operation = $app.id; Result = 'ALREADY_CONFIGURED' }
                continue
            }

            if (-not $PSCmdlet.ShouldProcess($app.id, 'winget install')) {
                Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Install:$($app.id)" -Target $app.id -Result WHATIF -Message "Seria instalado: $($app.name)."
                $results += [pscustomobject]@{ Operation = $app.id; Result = 'WHATIF' }
                continue
            }

            $installArgs = @('install', '--id', $app.id, '--exact', '--silent', '--accept-package-agreements', '--accept-source-agreements')
            $install = Invoke-OnerbExternalCommand -FilePath 'winget.exe' -ArgumentList $installArgs

            if ($install.ExitCode -eq 0) {
                Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "Install:$($app.id)" -Target $app.id -Result OK -ExitCode $install.ExitCode -Message "$($app.name) instalado."
                $results += [pscustomobject]@{ Operation = $app.id; Result = 'OK' }
            } else {
                Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Install:$($app.id)" -Target $app.id -Result FAILED -ExitCode $install.ExitCode -Message ($install.StdErr + ' ' + $install.StdOut).Trim()
                $results += [pscustomobject]@{ Operation = $app.id; Result = 'FAILED' }
            }
        } catch {
            Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Install:$($app.id)" -Target $app.id -Result FAILED -Message $_.Exception.Message
            $results += [pscustomobject]@{ Operation = $app.id; Result = 'FAILED' }
        }
    }
}

Write-OnerbSummary -Results $results -Title "apps.ps1 (perfil: $Profile, grupos: $($Groups -join ', '))"

$failedCount = @($results | Where-Object { $_.Result -eq 'FAILED' }).Count
if ($failedCount -gt 0) { exit 1 }
exit 0
