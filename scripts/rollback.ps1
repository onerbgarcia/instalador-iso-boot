#requires -Version 5.1
<#
.SYNOPSIS
    Reverte, na medida do possivel, as alteracoes registradas em C:\OnerbSetup\State
    por privacy.ps1, features.ps1 e debloat.ps1 (CLAUDE.md secao 15).

.DESCRIPTION
    - Chaves de registro: restaura o valor anterior exato, ou remove o valor se ele
      nao existia antes da alteracao.
    - Appx removidos: tenta reregistrar o pacote a partir dos arquivos ainda presentes
      em C:\Program Files\WindowsApps (melhor esforco). Se os arquivos ja foram
      completamente removidos do disco, reporta que a reinstalacao manual pela
      Microsoft Store e necessaria (nao e possivel baixar automaticamente sem
      contornar a politica de nao baixar/executar binarios de fontes nao verificadas).
    - Produz um relatorio final do que pode e do que nao pode ser restaurado.
    - NAO substitui um backup completo do sistema (CLAUDE.md secao 15).

.PARAMETER WhatIf
    Mostra o que seria revertido, sem aplicar nada.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'rollback'
Assert-OnerbAdmin

$stateDir = Get-OnerbStatePath
$report = @()

function Get-OnerbStateRecord {
    param([Parameter(Mandatory)][string] $Category)
    $file = Join-Path $stateDir "$Category.json"
    if (-not (Test-Path -LiteralPath $file)) { return @() }
    $raw = Get-Content -LiteralPath $file -Raw
    if ([string]::IsNullOrWhiteSpace($raw)) { return @() }
    return @(ConvertFrom-Json -InputObject $raw)
}

function Restore-OnerbRegistryRecord {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param([Parameter(Mandatory)] $Record)

    $target = "$($Record.Path)\$($Record.Name)"
    try {
        if (-not $Record.PreviousExisted) {
            if (Test-Path -LiteralPath $Record.Path) {
                if (Get-ItemProperty -LiteralPath $Record.Path -Name $Record.Name -ErrorAction SilentlyContinue) {
                    if ($PSCmdlet.ShouldProcess($target, 'Remove-ItemProperty (restaurar ausencia original)')) {
                        Remove-ItemProperty -LiteralPath $Record.Path -Name $Record.Name -ErrorAction Stop
                    }
                }
            }
            Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "Restore:$($Record.Id)" -Target $target -Result OK -Message 'Valor removido (nao existia antes).'
            return [pscustomobject]@{ Operation = $Record.Id; Result = 'RESTORED' }
        } else {
            if ($PSCmdlet.ShouldProcess($target, "Restore to $($Record.PreviousValue)")) {
                New-ItemProperty -LiteralPath $Record.Path -Name $Record.Name -PropertyType $Record.Type -Value $Record.PreviousValue -Force | Out-Null
            }
            Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "Restore:$($Record.Id)" -Target $target -Result OK -Message "Restaurado para $($Record.PreviousValue)."
            return [pscustomobject]@{ Operation = $Record.Id; Result = 'RESTORED' }
        }
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Restore:$($Record.Id)" -Target $target -Result FAILED -Message $_.Exception.Message
        return [pscustomobject]@{ Operation = $Record.Id; Result = 'FAILED' }
    }
}

foreach ($category in @('Privacy', 'Features', 'Registry')) {
    foreach ($record in (Get-OnerbStateRecord -Category $category)) {
        $report += Restore-OnerbRegistryRecord -Record $record
    }
}

foreach ($record in (Get-OnerbStateRecord -Category 'Debloat')) {
    if ($record.PSObject.Properties.Name -notcontains 'PackageFullName') { continue }

    $searchRoot = Join-Path $env:SystemDrive 'Program Files\WindowsApps'
    $candidate = Get-ChildItem -LiteralPath $searchRoot -Directory -Filter "$($record.Name)_*" -ErrorAction SilentlyContinue | Select-Object -First 1

    if ($null -eq $candidate) {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation "RestoreAppx:$($record.Key)" -Target $record.Name -Result FAILED -Message 'Arquivos do pacote nao encontrados em disco. Reinstale manualmente pela Microsoft Store.'
        $report += [pscustomobject]@{ Operation = "RestoreAppx:$($record.Key)"; Result = 'MANUAL_STORE_REQUIRED' }
        continue
    }

    $manifest = Join-Path $candidate.FullName 'AppxManifest.xml'
    if (-not (Test-Path -LiteralPath $manifest)) {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation "RestoreAppx:$($record.Key)" -Target $record.Name -Result FAILED -Message 'AppxManifest.xml nao encontrado. Reinstale manualmente pela Microsoft Store.'
        $report += [pscustomobject]@{ Operation = "RestoreAppx:$($record.Key)"; Result = 'MANUAL_STORE_REQUIRED' }
        continue
    }

    try {
        if ($PSCmdlet.ShouldProcess($record.Name, 'Add-AppxPackage -Register')) {
            Add-AppxPackage -DisableDevelopmentMode -Register $manifest -ErrorAction Stop
        }
        Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "RestoreAppx:$($record.Key)" -Target $record.Name -Result OK -Message 'Reregistrado a partir dos arquivos existentes.'
        $report += [pscustomobject]@{ Operation = "RestoreAppx:$($record.Key)"; Result = 'RESTORED' }
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "RestoreAppx:$($record.Key)" -Target $record.Name -Result FAILED -Message $_.Exception.Message
        $report += [pscustomobject]@{ Operation = "RestoreAppx:$($record.Key)"; Result = 'FAILED' }
    }
}

Write-OnerbSummary -Results $report -Title 'rollback.ps1'

$manualCount = @($report | Where-Object { $_.Result -eq 'MANUAL_STORE_REQUIRED' }).Count
if ($manualCount -gt 0) {
    Write-Host "$manualCount item(ns) precisam ser reinstalados manualmente pela Microsoft Store (arquivos ja removidos do disco)." -ForegroundColor Yellow
}
Write-Host 'Lembrete: rollback.ps1 reverte configuracoes aplicadas por este kit; ele NAO é um backup completo do sistema (CLAUDE.md secao 15). Use um ponto de restauracao ou backup de imagem para reverter alteracoes fora do escopo deste kit.' -ForegroundColor Yellow
