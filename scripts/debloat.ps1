#requires -Version 5.1
<#
.SYNOPSIS
    Remove pacotes Appx de baixo risco declarados em config/removals.json, por perfil.

.DESCRIPTION
    Nunca usa curingas amplos (Get-AppxPackage *xbox* | Remove-AppxPackage). Cada pacote
    e resolvido pelo nome exato (Package Identity Name), testado quanto a existencia,
    e comparado contra a allowlist 'neverRemove' antes de qualquer remocao. Pacotes
    ausentes nao causam falha. Idempotente.

.PARAMETER Profile
    Perfil de configuração: safe, minimal, developer ou gaming.

.PARAMETER RemoveOneDrive
    Exigido explicitamente para remover o OneDrive no perfil minimal (nunca automatico).

.PARAMETER AllUsers
    Remove tambem o provisionamento (Get-AppxProvisionedPackage), afetando novos usuarios.
    Sem esta flag, a remocao afeta apenas o usuario atual.

.PARAMETER WhatIf
    Mostra o que seria removido, sem aplicar nada.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('safe', 'minimal', 'developer', 'gaming')]
    [string] $Profile = 'safe',

    [switch] $RemoveOneDrive,

    [switch] $AllUsers
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'debloat'
Assert-OnerbAdmin

$RepoRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $RepoRoot 'config\removals.json'
if (-not (Test-Path -LiteralPath $configPath)) {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'LoadConfig' -Target $configPath -Result FAILED -Message 'config/removals.json nao encontrado.'
    throw "Arquivo de configuracao nao encontrado: $configPath"
}

$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
$neverRemove = @($config.neverRemove)
$profileDef = $config.profiles.$Profile
if ($null -eq $profileDef) {
    throw "Perfil '$Profile' nao definido em config/removals.json."
}

$results = @()

function Test-OnerbNeverRemove {
    param([Parameter(Mandatory)][string] $Name)
    return $neverRemove -contains $Name
}

foreach ($key in $profileDef.appx) {
    $pkg = $config.packages.$key
    if ($null -eq $pkg) {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation "Remove:$key" -Result SKIPPED -Message 'Chave nao encontrada em config/removals.json packages.'
        $results += [pscustomobject]@{ Operation = $key; Result = 'SKIPPED' }
        continue
    }

    $exactName = $pkg.name

    if (Test-OnerbNeverRemove -Name $exactName) {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Remove:$key" -Target $exactName -Result FAILED -Message 'BLOQUEADO: pacote esta na allowlist neverRemove.'
        $results += [pscustomobject]@{ Operation = $key; Result = 'FAILED' }
        continue
    }

    if ($pkg.confidence -ne 'high') {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation "Remove:$key" -Target $exactName -Result SKIPPED -Message 'Confidence nao-alta: requer confirmacao manual (Get-AppxPackage) antes de habilitar. Ver docs/RESEARCH.md.'
        $results += [pscustomobject]@{ Operation = $key; Result = 'SKIPPED' }
        continue
    }

    # Resolucao em tempo real do pacote pelo nome EXATO (nao curinga).
    $userPkg = Get-AppxPackage -Name $exactName -ErrorAction SilentlyContinue
    if ($null -eq $userPkg) {
        Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Remove:$key" -Target $exactName -Result NOOP -Message 'Pacote nao instalado para o usuario atual (ja ausente).'
    } else {
        try {
            if ($PSCmdlet.ShouldProcess($userPkg.PackageFullName, 'Remove-AppxPackage')) {
                Remove-AppxPackage -Package $userPkg.PackageFullName -ErrorAction Stop
                Save-OnerbState -Category 'Debloat' -Record ([pscustomobject]@{
                    Key = $key; Name = $exactName; PackageFullName = $userPkg.PackageFullName; Scope = 'User'
                })
                Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "Remove:$key" -Target $userPkg.PackageFamilyName -Result OK -Message $pkg.purpose
            } else {
                Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Remove:$key" -Target $exactName -Result WHATIF -Message 'Seria removido para o usuario atual.'
            }
        } catch {
            Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Remove:$key" -Target $exactName -Result FAILED -Message $_.Exception.Message
        }
    }

    if ($AllUsers) {
        $provisioned = Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $exactName }
        if ($null -eq $provisioned) {
            Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "RemoveProvisioned:$key" -Target $exactName -Result NOOP -Message 'Nao provisionado (ja ausente para novos usuarios).'
        } else {
            try {
                if ($PSCmdlet.ShouldProcess($provisioned.PackageName, 'Remove-AppxProvisionedPackage')) {
                    Remove-AppxProvisionedPackage -Online -PackageName $provisioned.PackageName -ErrorAction Stop | Out-Null
                    Save-OnerbState -Category 'Debloat' -Record ([pscustomobject]@{
                        Key = $key; Name = $exactName; PackageName = $provisioned.PackageName; Scope = 'Provisioned'
                    })
                    Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "RemoveProvisioned:$key" -Target $provisioned.PackageName -Result OK -Message 'Removido do provisionamento (afeta novos usuarios).'
                } else {
                    Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "RemoveProvisioned:$key" -Target $exactName -Result WHATIF -Message 'Seria removido do provisionamento.'
                }
            } catch {
                Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "RemoveProvisioned:$key" -Target $exactName -Result FAILED -Message $_.Exception.Message
            }
        }
    }

    $results += [pscustomobject]@{ Operation = $key; Result = 'OK' }
}

foreach ($key in $profileDef.win32) {
    $entry = $config.win32Uninstalls.$key
    if ($null -eq $entry) { continue }

    if ($key -eq 'OneDrive' -and $entry.requiresConfirmation -and -not $RemoveOneDrive) {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation "Remove:$key" -Result SKIPPED -Message 'OneDrive nao removido: requer -RemoveOneDrive explicito (CLAUDE.md secao 9: nao remover OneDrive sem confirmacao).'
        $results += [pscustomobject]@{ Operation = $key; Result = 'SKIPPED' }
        continue
    }

    $oneDrivePaths = @(
        (Join-Path $env:SystemRoot 'SysWOW64\OneDriveSetup.exe'),
        (Join-Path $env:SystemRoot 'System32\OneDriveSetup.exe')
    )
    $setupExe = $oneDrivePaths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

    if ($null -eq $setupExe) {
        Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Remove:$key" -Result NOOP -Message 'OneDriveSetup.exe nao encontrado (ja ausente).'
        $results += [pscustomobject]@{ Operation = $key; Result = 'NOOP' }
        continue
    }

    try {
        if ($PSCmdlet.ShouldProcess($setupExe, 'Uninstall OneDrive')) {
            $outcome = Invoke-OnerbExternalCommand -FilePath $setupExe -ArgumentList @('/uninstall')
            Save-OnerbState -Category 'Debloat' -Record ([pscustomobject]@{ Key = $key; SetupExe = $setupExe; ExitCode = $outcome.ExitCode })
            Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "Remove:$key" -Target $setupExe -Result OK -ExitCode $outcome.ExitCode -Message 'OneDrive desinstalado.'
            $results += [pscustomobject]@{ Operation = $key; Result = 'OK' }
        } else {
            Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation "Remove:$key" -Target $setupExe -Result WHATIF -Message 'Seria desinstalado.'
            $results += [pscustomobject]@{ Operation = $key; Result = 'WHATIF' }
        }
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Remove:$key" -Target $setupExe -Result FAILED -Message $_.Exception.Message
        $results += [pscustomobject]@{ Operation = $key; Result = 'FAILED' }
    }
}

Write-OnerbSummary -Results $results -Title "debloat.ps1 (perfil: $Profile)"
