#requires -Version 5.1
<#
.SYNOPSIS
    Aplica os ajustes de privacidade declarados em config/privacy.json para o perfil escolhido.

.DESCRIPTION
    Cada ajuste é aplicado via chave de registro documentada (Group Policy, CSP ou
    registro conhecido), com estado anterior capturado antes da alteração
    (C:\OnerbSetup\State\Registry.json) para permitir rollback.ps1.
    Idempotente: se o valor já está configurado, reporta ALREADY_CONFIGURED e não repete a escrita.

.PARAMETER Profile
    Perfil de configuração: safe, minimal, developer ou gaming.

.PARAMETER WhatIf
    Mostra o que seria alterado, sem aplicar nada.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('safe', 'minimal', 'developer', 'gaming')]
    [string] $Profile = 'safe'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'privacy'
Assert-OnerbAdmin

$RepoRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $RepoRoot 'config\privacy.json'
if (-not (Test-Path -LiteralPath $configPath)) {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'LoadConfig' -Target $configPath -Result FAILED -Message 'config/privacy.json nao encontrado.'
    throw "Arquivo de configuracao nao encontrado: $configPath"
}

$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
$results = @()

foreach ($setting in $config.settings) {
    $appliesToProfile = @($setting.profiles) -contains $Profile
    if (-not $appliesToProfile) {
        Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation $setting.id -Target $setting.path -Result SKIPPED -Message "Nao aplicavel ao perfil '$Profile'."
        $results += [pscustomobject]@{ Operation = $setting.id; Result = 'SKIPPED' }
        continue
    }

    $valueNames = @()
    if ($setting.PSObject.Properties.Name -contains 'valueName') { $valueNames += $setting.valueName }
    if ($setting.PSObject.Properties.Name -contains 'valueNameCandidates') { $valueNames += @($setting.valueNameCandidates) }

    foreach ($valueName in $valueNames) {
        try {
            $current = Get-OnerbRegistryValue -Path $setting.path -Name $valueName
            $currentlyExists = $null -ne $current

            if (-not $currentlyExists -and ($setting.controlType -in @('RegistryUndocumented', 'SettingsUIOnly'))) {
                # Chave especifica de build pode nao existir nesta versao do Windows;
                # tratado como "nao existente" sem falhar (CLAUDE.md secao 8).
            }

            $outcome = Set-OnerbRegistryValue -Id "$($setting.id):$valueName" -Path $setting.path -Name $valueName -Type $setting.valueType -Value $setting.desiredValue -StateCategory 'Privacy' -WhatIf:$WhatIfPreference

            $level = if ($outcome.Result -eq 'FAILED') { 'ERROR' } else { 'SUCCESS' }
            Write-OnerbLog -Level $level -ScriptName $ScriptName -Operation $setting.id -Target "$($setting.path)\$valueName" `
                -PreviousState ($outcome.Previous | Out-String).Trim() -DesiredState "$($setting.desiredValue)" `
                -Result $outcome.Result -Message $setting.description

            $results += [pscustomobject]@{ Operation = "$($setting.id):$valueName"; Result = $outcome.Result }
        } catch {
            Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation $setting.id -Target "$($setting.path)\$valueName" -Result FAILED -Message $_.Exception.Message
            $results += [pscustomobject]@{ Operation = "$($setting.id):$valueName"; Result = 'FAILED' }
        }
    }
}

Write-OnerbSummary -Results $results -Title "privacy.ps1 (perfil: $Profile)"
