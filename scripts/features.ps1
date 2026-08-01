#requires -Version 5.1
<#
.SYNOPSIS
    Ativa recursos opcionais do perfil developer (CLAUDE.md secao 10), um de cada vez,
    nunca em massa.

.DESCRIPTION
    - Developer Mode (AllowDevelopmentWithoutDevLicense)
    - Caminhos longos (LongPathsEnabled)
    - OpenSSH Client (Windows Capability)
    - WSL 2 e Virtual Machine Platform: OPCIONAIS, exigem -EnableWSL / -EnableVirtualMachinePlatform
      explicitos mesmo dentro do perfil developer, pois ativam Hyper-V/virtualizacao.
    Nao ativa nada para os perfis safe, minimal ou gaming (apenas developer).

.PARAMETER Profile
    Perfil de configuração: safe, minimal, developer ou gaming.

.PARAMETER EnableWSL
    Ativa o recurso opcional WSL (Subsistema do Windows para Linux). Requer reinicializacao.

.PARAMETER EnableVirtualMachinePlatform
    Ativa o recurso opcional Virtual Machine Platform. Requer reinicializacao.

.PARAMETER WhatIf
    Mostra o que seria alterado, sem aplicar nada.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('safe', 'minimal', 'developer', 'gaming')]
    [string] $Profile = 'safe',

    [switch] $EnableWSL,

    [switch] $EnableVirtualMachinePlatform
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'features'
Assert-OnerbAdmin

$results = @()

if ($Profile -ne 'developer') {
    Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'FeaturesProfileGate' -Result SKIPPED -Message "Perfil '$Profile' nao ativa recursos de desenvolvedor."
    Write-OnerbSummary -Results @([pscustomobject]@{ Operation = 'FeaturesProfileGate'; Result = 'SKIPPED' }) -Title "features.ps1 (perfil: $Profile)"
    return
}

# --- Developer Mode ---
try {
    $outcome = Set-OnerbRegistryValue -Id 'DeveloperMode' -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -Name 'AllowDevelopmentWithoutDevLicense' -Type DWord -Value 1 -StateCategory 'Features' -WhatIf:$WhatIfPreference
    Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation 'DeveloperMode' -Result $outcome.Result -Message 'Developer Mode.'
    $results += [pscustomobject]@{ Operation = 'DeveloperMode'; Result = $outcome.Result }
} catch {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'DeveloperMode' -Result FAILED -Message $_.Exception.Message
    $results += [pscustomobject]@{ Operation = 'DeveloperMode'; Result = 'FAILED' }
}

# --- Caminhos longos ---
try {
    $outcome = Set-OnerbRegistryValue -Id 'LongPaths' -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name 'LongPathsEnabled' -Type DWord -Value 1 -StateCategory 'Features' -WhatIf:$WhatIfPreference
    Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation 'LongPaths' -Result $outcome.Result -Message 'Caminhos longos (>260 caracteres).'
    $results += [pscustomobject]@{ Operation = 'LongPaths'; Result = $outcome.Result }
} catch {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'LongPaths' -Result FAILED -Message $_.Exception.Message
    $results += [pscustomobject]@{ Operation = 'LongPaths'; Result = 'FAILED' }
}

# --- OpenSSH Client ---
try {
    $capability = Get-WindowsCapability -Online -Name 'OpenSSH.Client~~~~0.0.1.0' -ErrorAction Stop
    if ($capability.State -eq 'Installed') {
        Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'OpenSSHClient' -Result ALREADY_CONFIGURED -Message 'Ja instalado.'
        $results += [pscustomobject]@{ Operation = 'OpenSSHClient'; Result = 'ALREADY_CONFIGURED' }
    } elseif ($PSCmdlet.ShouldProcess('OpenSSH.Client', 'Add-WindowsCapability')) {
        Add-WindowsCapability -Online -Name 'OpenSSH.Client~~~~0.0.1.0' -ErrorAction Stop | Out-Null
        Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation 'OpenSSHClient' -Result OK -Message 'Instalado.'
        $results += [pscustomobject]@{ Operation = 'OpenSSHClient'; Result = 'OK' }
    } else {
        Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'OpenSSHClient' -Result WHATIF -Message 'Seria instalado.'
        $results += [pscustomobject]@{ Operation = 'OpenSSHClient'; Result = 'WHATIF' }
    }
} catch {
    Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation 'OpenSSHClient' -Result FAILED -Message $_.Exception.Message
    $results += [pscustomobject]@{ Operation = 'OpenSSHClient'; Result = 'FAILED' }
}

function Enable-OnerbOptionalFeature {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory)] [string] $FeatureName,
        [Parameter(Mandatory)] [string] $OperationName
    )
    try {
        $feature = Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop
        if ($feature.State -eq 'Enabled') {
            Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation $OperationName -Result ALREADY_CONFIGURED -Message 'Ja habilitado.'
            return [pscustomobject]@{ Operation = $OperationName; Result = 'ALREADY_CONFIGURED' }
        }
        if (-not $PSCmdlet.ShouldProcess($FeatureName, 'Enable-WindowsOptionalFeature')) {
            Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation $OperationName -Result WHATIF -Message 'Seria habilitado (requer reinicializacao).'
            return [pscustomobject]@{ Operation = $OperationName; Result = 'WHATIF' }
        }
        Enable-WindowsOptionalFeature -Online -FeatureName $FeatureName -NoRestart -ErrorAction Stop | Out-Null
        Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation $OperationName -Result OK -Message 'Habilitado (reinicializacao necessaria, nao aplicada automaticamente).'
        return [pscustomobject]@{ Operation = $OperationName; Result = 'OK' }
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation $OperationName -Result FAILED -Message $_.Exception.Message
        return [pscustomobject]@{ Operation = $OperationName; Result = 'FAILED' }
    }
}

if ($EnableVirtualMachinePlatform) {
    $results += Enable-OnerbOptionalFeature -FeatureName 'VirtualMachinePlatform' -OperationName 'VirtualMachinePlatform'
} else {
    Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'VirtualMachinePlatform' -Result SKIPPED -Message 'Opcional: use -EnableVirtualMachinePlatform.'
    $results += [pscustomobject]@{ Operation = 'VirtualMachinePlatform'; Result = 'SKIPPED' }
}

if ($EnableWSL) {
    $results += Enable-OnerbOptionalFeature -FeatureName 'Microsoft-Windows-Subsystem-Linux' -OperationName 'WSL'
} else {
    Write-OnerbLog -Level INFO -ScriptName $ScriptName -Operation 'WSL' -Result SKIPPED -Message 'Opcional: use -EnableWSL.'
    $results += [pscustomobject]@{ Operation = 'WSL'; Result = 'SKIPPED' }
}

Write-OnerbSummary -Results $results -Title "features.ps1 (perfil: $Profile)"
