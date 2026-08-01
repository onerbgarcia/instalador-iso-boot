#requires -Version 5.1
<#
    Common.psm1 - Onerb Labs
    Funcoes compartilhadas: verificacao de admin, estado idempotente (C:\OnerbSetup\State),
    e manipulacao segura de registro (ler/gravar com captura de estado anterior).
#>

Set-StrictMode -Version Latest

$script:OnerbStateRoot = 'C:\OnerbSetup\State'

function Test-OnerbAdmin {
    [CmdletBinding()]
    param()
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Assert-OnerbAdmin {
    <#
        Interrompe o script com mensagem clara se nao estiver elevado.
        Nao tenta se autoelevar silenciosamente (isso e responsabilidade do chamador,
        ex. scripts/bootstrap.cmd, de forma visivel via UAC).
    #>
    [CmdletBinding()]
    param()
    if (-not (Test-OnerbAdmin)) {
        throw 'Este script precisa ser executado como Administrador. Reabra o PowerShell/Terminal com "Executar como administrador".'
    }
}

function Get-OnerbStatePath {
    [CmdletBinding()]
    param()
    if (-not (Test-Path -LiteralPath $script:OnerbStateRoot)) {
        New-Item -ItemType Directory -Path $script:OnerbStateRoot -Force | Out-Null
    }
    return $script:OnerbStateRoot
}

function Save-OnerbState {
    <#
        Acrescenta um registro de estado anterior/aplicado a um arquivo JSON de backup,
        usado por rollback.ps1. Nunca grava segredos (o chamador deve redigir antes).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Category,
        [Parameter(Mandatory)] [pscustomobject] $Record
    )
    $stateDir = Get-OnerbStatePath
    $stateFile = Join-Path $stateDir "$Category.json"

    $existing = @()
    if (Test-Path -LiteralPath $stateFile) {
        try {
            $raw = Get-Content -LiteralPath $stateFile -Raw -ErrorAction Stop
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                $existing = @(ConvertFrom-Json -InputObject $raw -ErrorAction Stop)
            }
        } catch {
            $existing = @()
        }
    }

    $Record | Add-Member -NotePropertyName 'RecordedAt' -NotePropertyValue (Get-Date).ToString('o') -Force
    $existing += $Record
    ($existing | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $stateFile -Encoding UTF8
}

function Get-OnerbRegistryValue {
    <#
        Le um valor de registro sem lancar excecao se a chave/valor nao existir.
        Retorna $null quando ausente (usado para tratar "chave/politica nao existente"
        conforme CLAUDE.md secao 8).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [string] $Name
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $item = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $item) { return $null }
    return $item.$Name
}

function Set-OnerbRegistryValue {
    <#
        Define um valor de registro de forma idempotente, capturando o estado anterior
        (incluindo "nao existia") antes de aplicar, e reportando se ja estava configurado.
        Suporta -WhatIf via SupportsShouldProcess.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory)] [string] $Id,
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [ValidateSet('DWord', 'String', 'ExpandString', 'QWord')] [string] $Type,
        [Parameter(Mandatory)] $Value,
        [string] $StateCategory = 'Registry'
    )

    $previous = Get-OnerbRegistryValue -Path $Path -Name $Name
    $previousExisted = $null -ne $previous

    if ($previousExisted -and "$previous" -eq "$Value") {
        return [pscustomobject]@{
            Id       = $Id
            Path     = $Path
            Name     = $Name
            Previous = $previous
            Desired  = $Value
            Result   = 'ALREADY_CONFIGURED'
        }
    }

    $target = "$Path\$Name"
    if (-not $PSCmdlet.ShouldProcess($target, "Set to $Value")) {
        return [pscustomobject]@{
            Id       = $Id
            Path     = $Path
            Name     = $Name
            Previous = $previous
            Desired  = $Value
            Result   = 'WHATIF'
        }
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }
    New-ItemProperty -LiteralPath $Path -Name $Name -PropertyType $Type -Value $Value -Force | Out-Null

    Save-OnerbState -Category $StateCategory -Record ([pscustomobject]@{
        Id              = $Id
        Path            = $Path
        Name            = $Name
        PreviousValue   = $previous
        PreviousExisted = $previousExisted
        AppliedValue    = $Value
        Type            = $Type
    })

    return [pscustomobject]@{
        Id       = $Id
        Path     = $Path
        Name     = $Name
        Previous = $previous
        Desired  = $Value
        Result   = 'OK'
    }
}

function Invoke-OnerbExternalCommand {
    <#
        Executa um comando externo (ex. winget) capturando exit code e saida,
        sem usar Invoke-Expression e sem baixar/executar nada via pipe.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $FilePath,
        [string[]] $ArgumentList = @()
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FilePath
    foreach ($a in $ArgumentList) { $psi.ArgumentList.Add($a) }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()

    return [pscustomobject]@{
        ExitCode = $proc.ExitCode
        StdOut   = $stdout
        StdErr   = $stderr
    }
}

Export-ModuleMember -Function Test-OnerbAdmin, Assert-OnerbAdmin, Get-OnerbStatePath, Save-OnerbState, Get-OnerbRegistryValue, Set-OnerbRegistryValue, Invoke-OnerbExternalCommand
