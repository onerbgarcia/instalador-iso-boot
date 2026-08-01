#requires -Version 5.1
<#
.SYNOPSIS
    Orquestrador de pos-instalacao do kit Onerb Windows 11 Clean Install.

.DESCRIPTION
    Cria ponto de restauracao (quando disponivel), e executa privacy.ps1, debloat.ps1,
    features.ps1 e apps.ps1 para o perfil escolhido, seguido de validate.ps1.
    Idempotente: pode ser executado quantas vezes forem necessarias.

.PARAMETER Profile
    Perfil de configuracao: safe (padrao), minimal, developer ou gaming.
    Ver CLAUDE.md secao 10 e config/removals.json / config/privacy.json.

.PARAMETER SkipRestorePoint
    Pula a criacao do ponto de restauracao (nao recomendado).

.PARAMETER WhatIf
    Mostra o que seria alterado, sem aplicar nada.

.EXAMPLE
    .\post-install.ps1 -Profile safe

.EXAMPLE
    .\post-install.ps1 -Profile developer -WhatIf
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('safe', 'minimal', 'developer', 'gaming')]
    [string] $Profile = 'safe',

    [switch] $SkipRestorePoint
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $RepoRoot 'config'))) {
    # Quando executado a partir de C:\OnerbSetup\scripts\post-install.ps1, $PSScriptRoot
    # ja aponta para C:\OnerbSetup\scripts e $RepoRoot para C:\OnerbSetup.
    $RepoRoot = $PSScriptRoot
}

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'post-install'

try {
    Assert-OnerbAdmin
} catch {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'AssertAdmin' -Result FAILED -Message $_.Exception.Message
    throw
}

Write-Host "Onerb Windows 11 Clean Install - post-install.ps1" -ForegroundColor Cyan
Write-Host "Perfil selecionado: $Profile" -ForegroundColor Cyan
if ($WhatIfPreference) { Write-Host '(-WhatIf ativo: nenhuma alteracao sera aplicada)' -ForegroundColor Yellow }

function New-OnerbRestorePoint {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param()
    try {
        $srService = Get-Service -Name 'VSS' -ErrorAction SilentlyContinue
        if ($null -eq $srService) {
            Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation 'RestorePoint' -Result SKIPPED -Message 'Servico VSS indisponivel.'
            return
        }
        if (-not $PSCmdlet.ShouldProcess('Ponto de restauracao do sistema', 'Criar')) {
            Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'RestorePoint' -Result WHATIF -Message 'Criaria ponto de restauracao.'
            return
        }
        Enable-ComputerRestore -Drive 'C:\' -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'Onerb post-install.ps1' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation 'RestorePoint' -Result OK -Message 'Ponto de restauracao criado.'
    } catch {
        Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation 'RestorePoint' -Result FAILED -Message $_.Exception.Message
        Write-Host 'AVISO: nao foi possivel criar um ponto de restauracao automaticamente. Um ponto de restauracao NAO e o unico backup recomendado (CLAUDE.md secao 15).' -ForegroundColor Yellow
    }
}

if (-not $SkipRestorePoint) {
    New-OnerbRestorePoint
} else {
    Write-OnerbLog -Level WARN -ScriptName $ScriptName -Operation 'RestorePoint' -Result SKIPPED -Message '-SkipRestorePoint informado pelo usuario.'
}

$steps = @(
    @{ Name = 'privacy.ps1';  Path = Join-Path $PSScriptRoot 'privacy.ps1' },
    @{ Name = 'debloat.ps1';  Path = Join-Path $PSScriptRoot 'debloat.ps1' },
    @{ Name = 'features.ps1'; Path = Join-Path $PSScriptRoot 'features.ps1' },
    @{ Name = 'apps.ps1';     Path = Join-Path $PSScriptRoot 'apps.ps1' }
)

$overallResults = @()

foreach ($step in $steps) {
    if (-not (Test-Path -LiteralPath $step.Path)) {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Invoke:$($step.Name)" -Result FAILED -Message 'Arquivo nao encontrado.'
        $overallResults += [pscustomobject]@{ Operation = $step.Name; Result = 'FAILED' }
        continue
    }
    try {
        Write-Host ''
        Write-Host "--- Executando $($step.Name) ---" -ForegroundColor Cyan
        & $step.Path -Profile $Profile -WhatIf:$WhatIfPreference
        Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation "Invoke:$($step.Name)" -Result OK -Message 'Concluido.'
        $overallResults += [pscustomobject]@{ Operation = $step.Name; Result = 'OK' }
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation "Invoke:$($step.Name)" -Result FAILED -Message $_.Exception.Message
        $overallResults += [pscustomobject]@{ Operation = $step.Name; Result = 'FAILED' }
        Write-Host "ERRO em $($step.Name): $($_.Exception.Message)" -ForegroundColor Red
        Write-Host 'Continuando para as proximas etapas (uma falha individual nao interrompe o restante).' -ForegroundColor Yellow
    }
}

$validatePath = Join-Path $PSScriptRoot 'validate.ps1'
if (Test-Path -LiteralPath $validatePath) {
    try {
        Write-Host ''
        Write-Host '--- Executando validate.ps1 ---' -ForegroundColor Cyan
        & $validatePath -Profile $Profile
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'Invoke:validate.ps1' -Result FAILED -Message $_.Exception.Message
    }
}

Write-OnerbSummary -Results $overallResults -Title "post-install.ps1 (perfil: $Profile)"

$failedCount = @($overallResults | Where-Object { $_.Result -eq 'FAILED' }).Count
if ($failedCount -gt 0) {
    Write-Host "$failedCount etapa(s) falharam. Consulte C:\OnerbSetup\Logs para detalhes." -ForegroundColor Red
    exit 1
}
exit 0
