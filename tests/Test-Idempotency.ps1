#requires -Version 5.1
<#
.SYNOPSIS
    Verificacao ESTATICA de padroes de idempotencia nos scripts (CLAUDE.md secao 16).

.DESCRIPTION
    IMPORTANTE - LIMITACAO HONESTA: este ambiente de desenvolvimento e Linux, sem
    Registro do Windows, Appx ou winget reais. Portanto este teste NAO executa os
    scripts duas vezes contra um sistema real (o que exigiria uma VM/hardware Windows,
    conforme docs/VALIDATION.md). Em vez disso, valida estaticamente que cada script
    que aplica mudancas (privacy.ps1, debloat.ps1, apps.ps1, features.ps1) consulta o
    estado atual ANTES de escrever, o que e a condicao necessaria para idempotencia.
    O teste "ao vivo" (executar duas vezes em VM e comparar) deve ser feito conforme
    docs/VALIDATION.md antes de considerar o kit validado em ambiente real.
#>
[CmdletBinding()]
param(
    [string] $ScriptsRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$failures = New-Object System.Collections.Generic.List[string]
$passes = New-Object System.Collections.Generic.List[string]

$expectations = @{
    'privacy.ps1'  = @('Get-OnerbRegistryValue', 'ALREADY_CONFIGURED')
    'debloat.ps1'  = @('Get-AppxPackage', 'NOOP')
    'apps.ps1'     = @('Test-OnerbAppInstalled', 'ALREADY_CONFIGURED')
    'features.ps1' = @('Get-WindowsOptionalFeature', 'ALREADY_CONFIGURED')
}

foreach ($fileName in $expectations.Keys) {
    $path = Join-Path $ScriptsRoot $fileName
    if (-not (Test-Path -LiteralPath $path)) {
        $failures.Add("Arquivo esperado nao encontrado: $fileName")
        continue
    }
    $content = Get-Content -LiteralPath $path -Raw
    foreach ($token in $expectations[$fileName]) {
        if ($content -match [regex]::Escape($token)) {
            $passes.Add("$fileName contem '$token' (checagem de estado antes de aplicar).")
        } else {
            $failures.Add("$fileName NAO contem '$token' esperado para idempotencia.")
        }
    }
    if ($content -notmatch '(?i)WhatIf') {
        $failures.Add("$fileName nao parece suportar -WhatIf.")
    } else {
        $passes.Add("$fileName suporta -WhatIf.")
    }
}

Write-Host ''
Write-Host '=== Test-Idempotency.ps1 (ESTATICO) ===' -ForegroundColor Cyan
Write-Host 'Este teste NAO substitui a execucao dupla em VM/hardware Windows real.' -ForegroundColor Yellow
Write-Host 'Ver docs/VALIDATION.md para o procedimento de teste ao vivo.' -ForegroundColor Yellow
foreach ($f in $failures) { Write-Host "  FAIL $f" -ForegroundColor Red }
Write-Host ("Resumo: {0} OK / {1} FALHA" -f $passes.Count, $failures.Count)

if ($failures.Count -gt 0) { exit 1 }
exit 0
