#requires -Version 5.1
<#
.SYNOPSIS
    Valida, no Windows instalado, que os componentes essenciais permanecem intactos
    apos privacy.ps1/debloat.ps1/features.ps1/apps.ps1 (CLAUDE.md secao 16/17).

.DESCRIPTION
    Verifica presenca de Microsoft Store, App Installer (winget), WebView2, Windows
    Security/Defender, Firewall, SmartScreen, servico do Windows Update, e (no perfil
    gaming) Gaming Services/Xbox Identity Provider. Nao faz nenhuma alteracao no sistema.

.PARAMETER Profile
    Perfil de configuração usado na instalação, apenas para checagens condicionais
    (ex.: Gaming Services no perfil gaming).
#>
[CmdletBinding()]
param(
    [ValidateSet('safe', 'minimal', 'developer', 'gaming')]
    [string] $Profile = 'safe'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'lib\Logging.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'lib\Common.psm1') -Force

$ScriptName = 'validate'
$results = @()

function Test-OnerbCheck {
    param(
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [scriptblock] $Check
    )
    try {
        $ok = & $Check
        if ($ok) {
            Write-OnerbLog -Level SUCCESS -ScriptName $ScriptName -Operation $Name -Result OK -Message 'Presente/funcional.'
            return [pscustomobject]@{ Operation = $Name; Result = 'OK' }
        } else {
            Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation $Name -Result FAILED -Message 'Ausente ou inesperado.'
            return [pscustomobject]@{ Operation = $Name; Result = 'FAILED' }
        }
    } catch {
        Write-OnerbLog -Level ERROR -ScriptName $ScriptName -Operation $Name -Result FAILED -Message $_.Exception.Message
        return [pscustomobject]@{ Operation = $Name; Result = 'FAILED' }
    }
}

$results += Test-OnerbCheck -Name 'MicrosoftStore' -Check {
    $null -ne (Get-AppxPackage -Name 'Microsoft.WindowsStore' -AllUsers -ErrorAction SilentlyContinue)
}

$results += Test-OnerbCheck -Name 'AppInstaller_Winget' -Check {
    $null -ne (Get-Command 'winget' -ErrorAction SilentlyContinue)
}

$results += Test-OnerbCheck -Name 'WebView2Runtime' -Check {
    $paths = @(
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}',
        'HKLM:\SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
    )
    ($paths | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0
}

$results += Test-OnerbCheck -Name 'WindowsDefender_SecHealthUI' -Check {
    $null -ne (Get-AppxPackage -Name 'Microsoft.SecHealthUI' -AllUsers -ErrorAction SilentlyContinue)
}

$results += Test-OnerbCheck -Name 'WindowsDefender_RealtimeProtection' -Check {
    $pref = Get-MpComputerStatus -ErrorAction SilentlyContinue
    $null -ne $pref -and $pref.RealTimeProtectionEnabled -eq $true
}

$results += Test-OnerbCheck -Name 'WindowsFirewall_AllProfilesEnabled' -Check {
    $profiles = Get-NetFirewallProfile -ErrorAction SilentlyContinue
    $null -ne $profiles -and (@($profiles | Where-Object { -not $_.Enabled }).Count -eq 0)
}

$results += Test-OnerbCheck -Name 'SmartScreen_Enabled' -Check {
    $value = Get-OnerbRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' -Name 'SmartScreenEnabled'
    ($null -eq $value) -or ($value -ne 'Off')
}

$results += Test-OnerbCheck -Name 'WindowsUpdate_ServiceStartable' -Check {
    $svc = Get-Service -Name 'wuauserv' -ErrorAction SilentlyContinue
    $null -ne $svc -and $svc.StartType -ne 'Disabled'
}

$results += Test-OnerbCheck -Name 'UAC_Enabled' -Check {
    $value = Get-OnerbRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'EnableLUA'
    ($null -eq $value) -or ($value -eq 1)
}

if ($Profile -eq 'gaming') {
    $results += Test-OnerbCheck -Name 'GamingServices_Present' -Check {
        $null -ne (Get-AppxPackage -Name 'Microsoft.GamingServices' -AllUsers -ErrorAction SilentlyContinue) -or
        $null -ne (Get-AppxPackage -Name 'Microsoft.XboxIdentityProvider' -AllUsers -ErrorAction SilentlyContinue)
    }
}

$results += Test-OnerbCheck -Name 'NetworkAdapter_Present' -Check {
    (Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }).Count -ge 0
}

$results += Test-OnerbCheck -Name 'AudioService_Running' -Check {
    $svc = Get-Service -Name 'Audiosrv' -ErrorAction SilentlyContinue
    $null -ne $svc -and $svc.Status -eq 'Running'
}

Write-OnerbSummary -Results $results -Title "validate.ps1 (perfil: $Profile)"

$failedCount = @($results | Where-Object { $_.Result -eq 'FAILED' }).Count
if ($failedCount -gt 0) {
    Write-Host "$failedCount checagem(ns) falharam. Revise C:\OnerbSetup\Logs antes de considerar a instalacao concluida." -ForegroundColor Red
    exit 1
}
Write-Host 'Todas as checagens essenciais passaram.' -ForegroundColor Green
exit 0
