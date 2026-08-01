#requires -Version 5.1
<#
.SYNOPSIS
    Valida config/removals.json quanto a seguranca (CLAUDE.md secao 16/9).

.DESCRIPTION
    - Bloqueia qualquer pacote da allowlist neverRemove aparecendo em um perfil.
    - Confirma que Store, App Installer, WebView2, Windows Security e Windows Terminal
      nao aparecem na lista de remocao.
    - Confirma que o perfil gaming nao remove nada relacionado a Xbox/Gaming Services.
    - Detecta curingas (*) em nomes de pacote.
    - Confirma que remocoes de baixa confianca (confidence != high) nao estao habilitadas
      em nenhum perfil sem checagem em tempo de execucao (o proprio debloat.ps1 barra isso;
      aqui validamos que o dado de confidence existe e e coerente).
#>
[CmdletBinding()]
param(
    [string] $ConfigPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'config\removals.json')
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
$neverRemove = @($config.neverRemove)

$requiredNeverRemove = @(
    'Microsoft.WindowsStore',
    'Microsoft.DesktopAppInstaller',
    'Microsoft.WebViewRuntime',
    'Microsoft.SecHealthUI',
    'Microsoft.XboxGamingOverlay',
    'Microsoft.GamingApp',
    'Microsoft.XboxIdentityProvider',
    'Microsoft.WindowsTerminal'
)
foreach ($req in $requiredNeverRemove) {
    if ($neverRemove -contains $req) {
        $passes.Add("'$req' presente em neverRemove.")
    } else {
        $failures.Add("'$req' AUSENTE de neverRemove (componente essencial).")
    }
}

foreach ($profileProp in $config.profiles.PSObject.Properties) {
    $profileName = $profileProp.Name
    foreach ($key in $profileProp.Value.appx) {
        $pkg = $config.packages.$key
        if ($null -eq $pkg) {
            $failures.Add("Perfil '$profileName' referencia chave inexistente '$key'.")
            continue
        }
        if ($neverRemove -contains $pkg.name) {
            $failures.Add("Perfil '$profileName' tenta remover '$($pkg.name)', que esta em neverRemove.")
        }
        if ($pkg.name -match '\*') {
            $failures.Add("Pacote '$key' usa curinga '*' no nome, proibido (CLAUDE.md secao 9).")
        }
        if ($pkg.PSObject.Properties.Name -notcontains 'confidence') {
            $failures.Add("Pacote '$key' nao declara 'confidence'.")
        }
        if ($profileName -eq 'gaming' -and $pkg.name -match '(?i)xbox|gaming') {
            $failures.Add("Perfil gaming nao deve remover pacotes relacionados a Xbox/Gaming ('$($pkg.name)').")
        }
    }
}

if ($passes.Count -eq $requiredNeverRemove.Count) {
    $passes.Add('Nenhum pacote critico em risco de remocao em nenhum perfil.')
}

Write-Host ''
Write-Host '=== Test-AppxSafety.ps1 ===' -ForegroundColor Cyan
foreach ($f in $failures) { Write-Host "  FAIL $f" -ForegroundColor Red }
Write-Host ("Resumo: {0} OK / {1} FALHA" -f $passes.Count, $failures.Count)

if ($failures.Count -gt 0) { exit 1 }
exit 0
