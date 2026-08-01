#requires -Version 5.1
<#
    Logging.psm1 - Onerb Labs
    Log estruturado para C:\OnerbSetup\Logs, com redacao de segredos e resumo no console.
    Formato de cada linha (CLAUDE.md secao 14): timestamp, level, script, operation, target,
    previous_state, desired_state, result, exit_code, message.
#>

Set-StrictMode -Version Latest

$script:OnerbLogRoot = 'C:\OnerbSetup\Logs'
$script:OnerbSecretPattern = '(?i)(password|senha|token|cookie|secret|apikey|api_key|chave)\s*[:=]\s*\S+'

function Get-OnerbLogPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $ScriptName
    )
    if (-not (Test-Path -LiteralPath $script:OnerbLogRoot)) {
        New-Item -ItemType Directory -Path $script:OnerbLogRoot -Force | Out-Null
    }
    $dateStamp = (Get-Date).ToString('yyyy-MM-dd')
    return Join-Path $script:OnerbLogRoot "$ScriptName-$dateStamp.log"
}

function Protect-OnerbSecret {
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyString()][string] $Text)
    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    return [System.Text.RegularExpressions.Regex]::Replace($Text, $script:OnerbSecretPattern, '$1=[REDACTED]')
}

function Write-OnerbLog {
    <#
        Grava uma linha estruturada de log e espelha um resumo legivel no console.
        Nunca grava senha, token, cookie ou chave (redigidos automaticamente).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [ValidateSet('INFO', 'WARN', 'ERROR', 'SUCCESS')] [string] $Level,
        [Parameter(Mandatory)] [string] $ScriptName,
        [Parameter(Mandatory)] [string] $Operation,
        [string] $Target = '',
        [string] $PreviousState = '',
        [string] $DesiredState = '',
        [Parameter(Mandatory)] [ValidateSet('OK', 'SKIPPED', 'FAILED', 'ALREADY_CONFIGURED', 'NOOP', 'WHATIF')] [string] $Result,
        [int] $ExitCode = 0,
        [string] $Message = ''
    )

    $logPath = Get-OnerbLogPath -ScriptName $ScriptName
    $timestamp = (Get-Date).ToString('o')

    $safeTarget = Protect-OnerbSecret -Text $Target
    $safePrev = Protect-OnerbSecret -Text $PreviousState
    $safeDesired = Protect-OnerbSecret -Text $DesiredState
    $safeMessage = Protect-OnerbSecret -Text $Message

    $entry = [pscustomobject]@{
        timestamp      = $timestamp
        level          = $Level
        script         = $ScriptName
        operation      = $Operation
        target         = $safeTarget
        previous_state = $safePrev
        desired_state  = $safeDesired
        result         = $Result
        exit_code      = $ExitCode
        message        = $safeMessage
    }

    ($entry | ConvertTo-Json -Compress) | Add-Content -LiteralPath $logPath -Encoding UTF8

    $consoleColor = switch ($Level) {
        'ERROR'   { 'Red' }
        'WARN'    { 'Yellow' }
        'SUCCESS' { 'Green' }
        default   { 'Gray' }
    }
    Write-Host ("[{0}] {1} :: {2} -> {3} [{4}]" -f $Level, $Operation, $safeTarget, $Result, $safeMessage) -ForegroundColor $consoleColor
}

function Write-OnerbSummary {
    <#
        Imprime um resumo legivel no console a partir de uma lista de resultados
        (objetos com pelo menos as propriedades Operation e Result).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [System.Collections.IEnumerable] $Results,
        [Parameter(Mandatory)] [string] $Title
    )

    Write-Host ''
    Write-Host "==== $Title ====" -ForegroundColor Cyan
    $grouped = $Results | Group-Object -Property Result
    foreach ($group in $grouped) {
        Write-Host ("  {0,-20} {1}" -f $group.Name, $group.Count)
    }
    Write-Host ("  {0,-20} {1}" -f 'TOTAL', $Results.Count)
    Write-Host ''
}

Export-ModuleMember -Function Get-OnerbLogPath, Write-OnerbLog, Write-OnerbSummary, Protect-OnerbSecret
