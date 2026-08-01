#requires -Version 5.1
<#
.SYNOPSIS
    Analisa sintaxe e padroes proibidos em todos os .ps1/.psm1 do repositorio (CLAUDE.md secao 16/19).

.DESCRIPTION
    - Faz parse de cada arquivo com o AST do PowerShell (falha em erro de sintaxe).
    - Roda PSScriptAnalyzer se o modulo estiver disponivel (nao instala nada automaticamente).
    - Busca comandos proibidos/alta-restricao, `irm|iwr ... | iex`, curingas amplos de
      Remove-AppxPackage/Remove-AppxProvisionedPackage, e Invoke-Expression.
#>
[CmdletBinding()]
param(
    [string] $RepoRoot = (Split-Path -Parent $PSScriptRoot)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$targets = Get-ChildItem -Path (Join-Path $RepoRoot 'scripts') -Recurse -Include '*.ps1', '*.psm1' -File
$targets += Get-ChildItem -Path (Join-Path $RepoRoot 'tests') -Recurse -Include '*.ps1' -File

$failures = New-Object System.Collections.Generic.List[string]
$passes = New-Object System.Collections.Generic.List[string]

$forbiddenPatterns = @(
    @{ Pattern = '(?i)Invoke-Expression'; Reason = 'Invoke-Expression proibido.' },
    @{ Pattern = '(?i)\biex\b'; Reason = 'iex (alias de Invoke-Expression) proibido.' },
    @{ Pattern = '(?i)(irm|iwr|Invoke-RestMethod|Invoke-WebRequest)[^\n]*\|\s*(iex|Invoke-Expression)'; Reason = 'Padrao "baixar e executar via pipe" proibido.' },
    @{ Pattern = '(?i)Get-AppxPackage\s+\*[^\n]*\|\s*Remove-AppxPackage'; Reason = 'Remove-AppxPackage com curinga amplo proibido.' },
    @{ Pattern = '(?i)Get-AppxProvisionedPackage\s+-Online\s*\|\s*Remove-AppxProvisionedPackage'; Reason = 'Remove-AppxProvisionedPackage em massa sem allowlist proibido.' },
    @{ Pattern = '(?i)Disable-WindowsOptionalFeature.*-FeatureName\s+\*'; Reason = 'Disable-WindowsOptionalFeature em massa proibido.' },
    @{ Pattern = '(?i)Set-MpPreference\s+-DisableRealtimeMonitoring'; Reason = 'Desativar Defender e proibido.' },
    @{ Pattern = '(?i)netsh\s+advfirewall\s+set\s+allprofiles\s+state\s+off'; Reason = 'Desativar firewall e proibido.' },
    @{ Pattern = '(?i)sc(\.exe)?\s+delete'; Reason = 'sc delete e alta-restricao.' },
    @{ Pattern = '(?i)reg(\.exe)?\s+delete\s+HKLM\\\\?$'; Reason = 'reg delete em raiz de HKLM e proibido.' },
    @{ Pattern = '(?i)Remove-Item\s+-Recurse[^\n]*(System32|Windows\\\\?\s)'; Reason = 'Remove-Item recursivo em Windows/System32 e proibido.' },
    @{ Pattern = '(?i)bcdedit'; Reason = 'bcdedit e alta-restricao (nao usado neste projeto).' },
    @{ Pattern = '(?i)Clear-Disk|Remove-Partition|Format-Volume'; Reason = 'Comando destrutivo de disco e proibido.' },
    @{ Pattern = '(?i)diskpart\s+.*\bclean\b'; Reason = 'diskpart clean e proibido.' },
    @{ Pattern = '(?i)ExecutionPolicy\s+Unrestricted\s+-Scope\s+(LocalMachine|CurrentUser)\s*$'; Reason = 'Alterar ExecutionPolicy global permanentemente e proibido.' }
)

foreach ($file in $targets) {
    $relative = $file.FullName.Substring($RepoRoot.Length + 1)
    $content = Get-Content -LiteralPath $file.FullName -Raw

    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($content, [ref]$tokens, [ref]$errors)

    if ($errors -and $errors.Count -gt 0) {
        foreach ($e in $errors) {
            $failures.Add("$relative`: erro de sintaxe - $($e.Message) (linha $($e.Extent.StartLineNumber))")
        }
    } else {
        $passes.Add("$relative`: sintaxe OK.")
    }

    # Os testes de padrao-proibido rodam sobre o CODIGO, nao sobre comentarios/docstrings
    # (varios scripts, incluindo este proprio arquivo de teste, DESCREVEM em texto os
    # padroes proibidos como documentacao, o que geraria falsos positivos).
    $codeChars = $content.ToCharArray()
    foreach ($tok in $tokens) {
        if ($tok.Kind -eq [System.Management.Automation.Language.TokenKind]::Comment) {
            for ($i = $tok.Extent.StartOffset; $i -lt $tok.Extent.EndOffset; $i++) {
                if ($codeChars[$i] -ne "`n") { $codeChars[$i] = ' ' }
            }
        }
    }
    $codeOnly = -join $codeChars

    # Os proprios arquivos de teste em tests/ contem, como DADOS (strings de padrao a
    # procurar em outros arquivos), os literais que representam comandos proibidos.
    # A varredura de padrao-proibido, portanto, so se aplica ao codigo operacional em
    # scripts/, nao aos scripts de teste que definem esses padroes.
    $isOperationalScript = $file.FullName -like (Join-Path $RepoRoot 'scripts*')
    if ($isOperationalScript) {
        foreach ($rule in $forbiddenPatterns) {
            if ($codeOnly -match $rule.Pattern) {
                $failures.Add("$relative`: $($rule.Reason)")
            }
        }
    }

    if ($file.Extension -eq '.ps1' -and $file.Name -notmatch '^Test-') {
        if ($content -notmatch '#requires -Version') {
            $failures.Add("$relative`: falta '#requires -Version' no topo do arquivo.")
        }
        if ($content -notmatch 'Set-StrictMode') {
            $failures.Add("$relative`: falta 'Set-StrictMode -Version Latest'.")
        }
    }

    $urlMatches = [regex]::Matches($codeOnly, 'https?://[^\s"''<>]+')
    foreach ($m in $urlMatches) {
        $url = $m.Value
        $officialHosts = @('learn.microsoft.com', 'microsoft.com', 'aka.ms', 'github.com', 'raw.githubusercontent.com')
        $isOfficial = $officialHosts | Where-Object { $url -match [regex]::Escape($_) }
        if (-not $isOfficial) {
            $failures.Add("$relative`: URL fora da lista de dominios oficiais/conhecidos encontrada: $url")
        }
    }
}

# Regras excluidas deliberadamente (nao sao bugs, sao escolhas de projeto documentadas):
#  - PSAvoidUsingWriteHost: scripts aqui sao utilitarios de console interativos para
#    humanos acompanharem a instalacao (cores/formatacao sao o objetivo), nao modulos
#    de pipeline.
#  - PSAvoidAssignmentToAutomaticVariable: o nome de parametro "-Profile" e exigido
#    explicitamente pelo CLAUDE.md secao 10 (".\scripts\post-install.ps1 -Profile safe").
#  - PSUseBOMForUnicodeEncodedFile: arquivos UTF-8 sem BOM sao o padrao deste repositorio.
$excludedRules = @('PSAvoidUsingWriteHost', 'PSAvoidAssignmentToAutomaticVariable', 'PSUseBOMForUnicodeEncodedFile')

if (Get-Module -ListAvailable -Name PSScriptAnalyzer -ErrorAction SilentlyContinue) {
    Import-Module PSScriptAnalyzer -ErrorAction SilentlyContinue
    foreach ($file in $targets) {
        $relative = $file.FullName.Substring($RepoRoot.Length + 1)
        $diagnostics = Invoke-ScriptAnalyzer -Path $file.FullName -Severity Warning, Error -ExcludeRule $excludedRules -ErrorAction SilentlyContinue
        if ($diagnostics) {
            foreach ($d in $diagnostics) {
                $failures.Add("$relative`: PSScriptAnalyzer [$($d.Severity)] $($d.RuleName) - $($d.Message) (linha $($d.Line))")
            }
        } else {
            $passes.Add("$relative`: PSScriptAnalyzer sem achados.")
        }
    }
} else {
    Write-Host 'PSScriptAnalyzer nao instalado neste ambiente; pulando essa camada (nao bloqueia o teste). Instale com: Install-Module PSScriptAnalyzer -Scope CurrentUser' -ForegroundColor Yellow
}

Write-Host ''
Write-Host '=== Test-PowerShell.ps1 ===' -ForegroundColor Cyan
Write-Host ("Arquivos analisados: {0}" -f $targets.Count)
foreach ($f in $failures) { Write-Host "  FAIL $f" -ForegroundColor Red }
Write-Host ("Resumo: {0} OK / {1} FALHA" -f $passes.Count, $failures.Count)

if ($failures.Count -gt 0) { exit 1 }
exit 0
