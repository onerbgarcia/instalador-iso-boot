#requires -Version 5.1
<#
.SYNOPSIS
    Valida autounattend.xml quanto a boas praticas de seguranca e schema (CLAUDE.md secao 16).

.DESCRIPTION
    - Faz parse do arquivo como XML.
    - Verifica namespace correto.
    - Detecta caracteres invalidos (o parse XML ja garante isso).
    - Detecta presenca de senha/segredo em texto plano suspeito.
    - Detecta automacao destrutiva de disco (DiskConfiguration, DiskID, WillWipeDisk,
      InstallTo, diskpart).
    - Detecta bypass de TPM/Secure Boot.

.OUTPUTS
    Escreve resultados no console e sai com codigo 0 (tudo ok) ou 1 (falha).
#>
[CmdletBinding()]
param(
    [string] $Path = (Join-Path (Split-Path -Parent $PSScriptRoot) 'autounattend.xml')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$failures = New-Object System.Collections.Generic.List[string]
$passes = New-Object System.Collections.Generic.List[string]

if (-not (Test-Path -LiteralPath $Path)) {
    Write-Error "Arquivo nao encontrado: $Path"
    exit 1
}

try {
    [xml]$xml = Get-Content -LiteralPath $Path -Raw
    $passes.Add('XML bem formado (parse OK).')
} catch {
    Write-Host "FALHA: XML invalido - $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

if ($xml.DocumentElement.NamespaceURI -eq 'urn:schemas-microsoft-com:unattend') {
    $passes.Add('Namespace raiz correto (urn:schemas-microsoft-com:unattend).')
} else {
    $failures.Add("Namespace raiz inesperado: $($xml.DocumentElement.NamespaceURI)")
}

$rawContentWithComments = Get-Content -LiteralPath $Path -Raw
# Remove comentarios XML antes de procurar padroes perigosos: este proprio arquivo
# documenta em comentarios o que NAO faz (ex.: "sem DiskConfiguration"), o que geraria
# falsos positivos se comentarios fossem escaneados.
$rawContent = [regex]::Replace($rawContentWithComments, '<!--[\s\S]*?-->', '')

$dangerousPatterns = @(
    'DiskConfiguration',
    'WillWipeDisk',
    '<InstallTo>',
    'diskpart',
    'DiskID',
    'Clear-Disk',
    'Remove-Partition',
    'Format-Volume'
)
foreach ($pattern in $dangerousPatterns) {
    if ($rawContent -match [regex]::Escape($pattern)) {
        $failures.Add("Padrao de automacao destrutiva de disco encontrado: '$pattern'")
    } else {
        $passes.Add("Sem '$pattern' (automacao de disco permanece manual).")
    }
}

$bypassPatterns = @('BypassTPMCheck', 'BypassSecureBootCheck', 'BypassRAMCheck', 'BypassStorageCheck')
foreach ($pattern in $bypassPatterns) {
    if ($rawContent -match [regex]::Escape($pattern)) {
        $failures.Add("Bypass de requisito encontrado: '$pattern'")
    } else {
        $passes.Add("Sem bypass '$pattern'.")
    }
}

# Deteccao de segredo: qualquer <Value> nao vazio dentro de um elemento Password,
# ou qualquer ProductKey nao vazio.
$passwordNodes = $xml.SelectNodes('//*[local-name()="Password"]/*[local-name()="Value"]')
foreach ($node in $passwordNodes) {
    if (-not [string]::IsNullOrWhiteSpace($node.InnerText)) {
        $failures.Add('Elemento Password/Value contem conteudo nao vazio (possivel senha gravada).')
    } else {
        $passes.Add('Elemento Password/Value esta vazio (nenhuma senha gravada).')
    }
}

$productKeyNodes = $xml.SelectNodes('//*[local-name()="ProductKey"]/*[local-name()="Key"] | //*[local-name()="ProductKey"]')
foreach ($node in $productKeyNodes) {
    $text = $node.InnerText
    if (-not [string]::IsNullOrWhiteSpace($text)) {
        $failures.Add('ProductKey nao vazio encontrado no unattend.')
    }
}
if ($productKeyNodes.Count -eq 0) {
    $passes.Add('Nenhum ProductKey presente (selecao de edicao/ativacao permanece manual).')
}

$secretKeywordPattern = '(?i)\b(token|apikey|api_key|cookie|secret)\b'
if ($rawContent -match $secretKeywordPattern) {
    $failures.Add('Palavra-chave suspeita de segredo encontrada no arquivo (token/apikey/cookie/secret).')
} else {
    $passes.Add('Nenhuma palavra-chave suspeita de segredo encontrada.')
}

Write-Host ''
Write-Host "=== Test-Autounattend.ps1 ===" -ForegroundColor Cyan
foreach ($p in $passes) { Write-Host "  OK   $p" -ForegroundColor Green }
foreach ($f in $failures) { Write-Host "  FAIL $f" -ForegroundColor Red }
Write-Host ''
Write-Host ("Resumo: {0} OK / {1} FALHA" -f $passes.Count, $failures.Count)

if ($failures.Count -gt 0) { exit 1 }
exit 0
