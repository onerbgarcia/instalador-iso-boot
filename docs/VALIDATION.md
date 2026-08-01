# VALIDATION.md — O que foi validado, e como

## Nível de validação declarado (honestidade exigida pelo CLAUDE.md seção 21)

| Camada | Validado estaticamente neste repositório | Testado em VM Windows | Testado no hardware ONERB-WS01 |
|---|---|---|---|
| `autounattend.xml` (XML, ausência de automação destrutiva/segredos) | ✅ (`tests/Test-Autounattend.ps1`) | ❌ | ❌ |
| Sintaxe PowerShell + PSScriptAnalyzer + padrões proibidos | ✅ (`tests/Test-PowerShell.ps1`) | ❌ | ❌ |
| Formato/duplicidade de IDs winget | ✅ (`tests/Test-WingetPackages.ps1`) | ❌ | ❌ |
| Segurança da lista de remoção Appx (allowlist, sem curingas, sem componentes essenciais) | ✅ (`tests/Test-AppxSafety.ps1`) | ❌ | ❌ |
| Padrões de idempotência no código-fonte | ✅ (`tests/Test-Idempotency.ps1`, ESTÁTICO) | ❌ | ❌ |
| Instalação real do Windows via `autounattend.xml` | — | ❌ **não executado** | ❌ **não executado** |
| Execução real de `post-install.ps1` (todos os perfis) | — | ❌ **não executado** | ❌ **não executado** |
| Dupla execução real (idempotência ao vivo) | — | ❌ **não executado** | ❌ **não executado** |
| `rollback.ps1` ao vivo | — | ❌ **não executado** | ❌ **não executado** |
| Drivers AMD/NVIDIA, BIOS, Resizable BAR | — | N/A (VM não substitui hardware real) | ❌ **não executado** |

Este ambiente de desenvolvimento é Linux, sem Registro do Windows, Appx, DISM, winget ou hardware AMD/NVIDIA. **Nenhuma alegação de "testado em VM" ou "testado no hardware" é feita neste repositório.**

## O que foi efetivamente executado nesta entrega

```text
$ pwsh ./tests/Test-Autounattend.ps1     -> 17 OK / 0 FALHA
$ pwsh ./tests/Test-PowerShell.ps1       -> 28 OK / 0 FALHA (inclui PSScriptAnalyzer)
$ pwsh ./tests/Test-WingetPackages.ps1   -> 21 OK / 0 FALHA
$ pwsh ./tests/Test-AppxSafety.ps1       -> 9 OK / 0 FALHA
$ pwsh ./tests/Test-Idempotency.ps1      -> 12 OK / 0 FALHA (estático)
```

PowerShell 7.4.6 e PSScriptAnalyzer foram instalados neste ambiente Linux especificamente para permitir parse real de AST e análise estática — não é uma simulação de Windows, apenas o interpretador de linguagem.

## Procedimento de validação em VM (a ser executado pelo operador antes do hardware real)

Conforme `CLAUDE.md` seção 17:

1. Criar uma VM Windows 11 com firmware UEFI e TPM virtual (Hyper-V, VMware ou VirtualBox com essas opções habilitadas).
2. Tirar snapshot antes da instalação.
3. Anexar a ISO oficial + um "pendrive virtual" (pasta compartilhada ou segundo disco virtual) contendo `autounattend.xml` e `OnerbSetup/` na raiz.
4. Instalar, confirmando manualmente disco/partições.
5. Confirmar: locale pt-BR, teclado ABNT2, fuso `E. South America Standard Time`, nome `ONERB-WS01`, conta local `breno`, ausência de tela de conta Microsoft.
6. Tirar snapshot pós-instalação, antes de rodar os scripts.
7. Rodar `post-install.ps1 -Profile safe`, depois `-Profile developer`, depois `-Profile minimal`, depois `-Profile gaming`, cada um em um snapshot limpo.
8. Rodar `validate.ps1` após cada perfil.
9. Rodar `post-install.ps1` uma segunda vez no mesmo snapshot e confirmar idempotência real (tudo `ALREADY_CONFIGURED`/`NOOP`).
10. Testar com a rede desligada (offline) e confirmar que os scripts não travam, apenas registram falha em `apps.ps1` (que depende de rede) sem interromper os demais.
11. Testar com um pacote Appx da lista já ausente (remover manualmente antes) e confirmar `NOOP`, sem erro.
12. Testar rodando `post-install.ps1` sem privilégios de administrador e confirmar que o script para com mensagem clara (`Assert-OnerbAdmin`).
13. Testar interrupção no meio do script (fechar a janela) e rodar novamente — confirmar que não corrompe o estado em `C:\OnerbSetup\State`.
14. Rodar `rollback.ps1` e comparar o estado do registro antes/depois.

## Limitação final

VM não substitui a validação de driver AMD/NVIDIA e BIOS no hardware real (`CLAUDE.md` seção 17). Isso só pode ser confirmado no ONERB-WS01 físico.
