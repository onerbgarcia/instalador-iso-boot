# Onerb Windows 11 Clean Install

Kit reproduzível para instalar e configurar o Windows 11 Pro x64 (pt-BR) em um desktop da Onerb Labs (`ONERB-WS01`, usuário local `breno`), reduzindo telemetria, anúncios e bloatware sem quebrar segurança, atualizações, drivers, jogos ou desenvolvimento.

Hardware-alvo: AMD Ryzen 9 5900X, NVIDIA RTX 3070 Ti, 64 GB RAM, NVMe, UEFI, TPM 2.0, Secure Boot. Mídia criada a partir de um Mac Apple Silicon.

> Leia `CLAUDE.md` para o escopo completo do projeto, `docs/RESEARCH.md` para as decisões técnicas e fontes, e `docs/SOURCES.md` para a tabela completa de URLs/datas consultadas.

## ⚠️ Avisos de segurança importantes

- **`autounattend.xml` é texto legível.** Qualquer pessoa com acesso ao pendrive pode abri-lo em um editor de texto. Por isso ele **não contém** senha, chave de produto, token ou qualquer segredo. A conta local `breno` é criada **sem senha gravada** e o Windows **exige a definição de uma senha real no primeiro logon** (via `net user breno "" /logonpasswordchg:yes`, executado automaticamente). Defina uma senha forte assim que solicitado.
- A seleção de disco, criação/exclusão de partições e formatação são **sempre manuais**. Nada neste kit apaga ou formata discos automaticamente.
- Nenhum script deste kit desativa Defender, Firewall, SmartScreen, UAC, Windows Update, TPM ou Secure Boot.

## Estrutura do repositório

```text
.
├── autounattend.xml        # Resposta de instalação (locale, conta local, OOBE, cópia do kit)
├── config/                 # apps.json, removals.json, privacy.json (declarativo)
├── scripts/                # bootstrap.cmd + *.ps1 + scripts/lib (módulos compartilhados)
├── tests/                  # Validação estática (XML, PowerShell, winget, Appx, idempotência)
├── docs/                   # RESEARCH, SOURCES, INSTALL, PRIVACY, SECURITY, ROLLBACK, VALIDATION
└── logs/                   # (vazio no repositório; logs reais ficam em C:\OnerbSetup\Logs)
```

## Visão geral do fluxo

1. Baixar a ISO oficial do Windows 11 Pro x64 (25H2) diretamente da Microsoft.
2. Criar o pendrive de instalação em um Mac Apple Silicon com **WinDiskWriter**.
3. Copiar `autounattend.xml` para a **raiz** do pendrive e uma pasta `OnerbSetup/` (contendo `scripts/`, `config/`, `docs/`) também na raiz do pendrive.
4. Instalar o Windows manualmente selecionando o disco/partições — o resto (idioma, teclado, fuso horário, nome do computador, conta local, redução de telas do OOBE) é automatizado.
5. No primeiro logon, o Windows pede para definir a senha da conta `breno` e, em seguida, `bootstrap.cmd` roda automaticamente (via `RunOnce`) chamando `post-install.ps1 -Profile safe`.
6. Instalar os drivers oficiais AMD e NVIDIA (nessa ordem, depois do Windows Update).
7. Rodar `validate.ps1` para conferir que tudo essencial permanece funcional.

Instruções completas e literais em `docs/INSTALL.md`.

## Perfis disponíveis

| Perfil | Uso |
|---|---|
| `safe` (padrão) | Remove bloat de baixo risco, reduz coleta opcional, preserva tudo. |
| `minimal` | Mais agressivo: permite remover OneDrive (com `-RemoveOneDrive` explícito) e o app Copilot, desativa Widgets. |
| `developer` | `safe` + Developer Mode, caminhos longos, OpenSSH Client, WSL2/Virtual Machine Platform opcionais. |
| `gaming` | `safe`, preservando explicitamente Gaming Services e Xbox Identity Provider. |

```powershell
# Executar manualmente depois da primeira vez, ou para trocar de perfil:
powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\post-install.ps1 -Profile developer

# Ver o que seria alterado sem aplicar nada:
powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\post-install.ps1 -Profile safe -WhatIf
```

## Interface inspirada no macOS (opcional, manual)

Este kit **não** substitui o Explorer, não aplica patch de DLL/UXTheme e não instala temas/cursores de origem desconhecida. Para quem quiser uma experiência mais próxima do macOS, o `docs/INSTALL.md` documenta, com origem oficial e risco de cada um: PowerToys Run (Spotlight), PowerToys QuickLook (barra de espaço), LocalSend (AirDrop), Files/OneCommander, e — como opção avançada e reversível — Windhawk/MyDockFinder.

## Testes

```powershell
pwsh ./tests/Test-Autounattend.ps1
pwsh ./tests/Test-PowerShell.ps1
pwsh ./tests/Test-WingetPackages.ps1
pwsh ./tests/Test-AppxSafety.ps1
pwsh ./tests/Test-Idempotency.ps1
```

Todos os cinco passam neste repositório (validação estática — ver `docs/VALIDATION.md` para o que ainda precisa ser confirmado em VM/hardware Windows real).

## Rollback

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\rollback.ps1
```

Reverte as chaves de registro e reinstala (melhor esforço) os pacotes Appx alterados por este kit. **Não é um backup completo do sistema** — ver `docs/ROLLBACK.md`.

## Limitações conhecidas

- Validado **estaticamente** neste repositório (parse de XML, análise de sintaxe/PSScriptAnalyzer, verificação de padrões proibidos). **Não foi testado em uma VM Windows nem no hardware físico ONERB-WS01** — ver `docs/VALIDATION.md`.
- O Windows 11 Pro não permite "zero telemetria"; `docs/PRIVACY.md` documenta exatamente o que permanece obrigatório.
- Alguns nomes de pacote Appx (ex. Family Safety) têm confiança "média" e exigem confirmação manual antes de serem habilitados em qualquer perfil (ver `docs/RESEARCH.md` seção 4).
- `Python.Python.3` (citado no `CLAUDE.md`) não existe como ID no winget-pkgs; foi usado `Python.Python.3.13` (documentado em `docs/RESEARCH.md`).
