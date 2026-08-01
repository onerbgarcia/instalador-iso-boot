# SECURITY.md

## Postura geral

Este kit segue a hierarquia de conflito do `CLAUDE.md` seção 20: segurança e não-destruição > documentação oficial > preservação de atualizações/componentes essenciais > reversibilidade > privacidade > conveniência > estética.

## Componentes que nunca são tocados

Garantido por `config/removals.json` (`neverRemove`) e verificado por `tests/Test-AppxSafety.ps1`: Microsoft Store, App Installer (winget), WebView2 Runtime, Windows Security/Defender, Firewall, SmartScreen, UAC, Windows Update, Gaming Services, Xbox Identity Provider, Windows Terminal, Notepad, Calculadora, Fotos, Ferramenta de Captura.

Nenhum script deste repositório contém os comandos listados como proibidos/alta-restrição no `CLAUDE.md` seção 19 (`diskpart clean`, `Clear-Disk`, `Remove-Partition`, `Format-Volume`, `bcdedit`, `Set-MpPreference -DisableRealtimeMonitoring`, `netsh advfirewall set allprofiles state off`, `irm|iwr ... | iex`, curingas amplos de Appx etc.) — confirmado por `tests/Test-PowerShell.ps1`.

## Senha da conta local

Ver `README.md` e `docs/RESEARCH.md` seção 2.2. Resumo: nenhuma senha é gravada no `autounattend.xml`; a conta `breno` é criada com senha em branco e configurada (via `net user breno "" /logonpasswordchg:yes`, comando oficial do Windows) para exigir definição de uma senha real no primeiro logon. Isso é um workaround construído sobre primitivas oficiais, documentado como tal — não existe, na documentação da Microsoft, um elemento único de unattend chamado "sem senha, força troca imediata".

## Virtualização (VBS/HVCI, Hyper-V, WSL2)

- **VBS/HVCI (Memory Integrity)** permanece **ativado por padrão** em todos os perfis. O Ryzen 9 5900X (Zen 3) suporta aceleração de hardware para HVCI (Guest Mode Execute Trap), então o overhead é baixo (`docs/SOURCES.md` S32).
- Alguns anti-cheats em nível de kernel podem ter incompatibilidades pontuais com VBS/HVCI dependendo da versão do driver do anti-cheat, mas os fornecedores lançam patches de compatibilidade. **Este kit não desativa VBS automaticamente no perfil `gaming`** — se for necessário para um jogo específico, a decisão é manual e documentada aqui, nunca aplicada por padrão via script.
- **Hyper-V, WSL2 e Virtual Machine Platform são opcionais**, mesmo no perfil `developer`: exigem as flags explícitas `-EnableWSL` / `-EnableVirtualMachinePlatform` em `features.ps1`, e ambos requerem reinicialização manual (não é feita automaticamente).
- **Core Isolation / Credential Guard**: não são desativados por nenhum script deste kit.

## BIOS recomendada (referência, aplicação manual)

- UEFI (CSM desativado), Secure Boot ativado.
- AMD fTPM ativado (requisito de TPM 2.0 do Windows 11).
- SVM (AMD-V) ativado para virtualização de hardware.
- IOMMU: opcional, necessário apenas para passthrough de dispositivos (não usado por padrão).
- Above 4G Decoding ativado antes de Resizable BAR/Smart Access Memory.

Nenhum desses ajustes é aplicado por script — são configurações de firmware, fora do escopo de automação do Windows.

## Logging e segredos

`scripts/lib/Logging.psm1` redige automaticamente qualquer campo de log que contenha `password`, `senha`, `token`, `cookie`, `secret` ou `chave` antes de gravar em `C:\OnerbSetup\Logs`. Nenhum script grava saída bruta de comandos que possam conter credenciais.

## Restauração e backup

Ver `docs/ROLLBACK.md`. Um ponto de restauração do sistema é criado por `post-install.ps1` antes de qualquer alteração em massa, mas **não é considerado o único backup** — recomenda-se uma imagem completa do disco antes de rodar este kit em um sistema com dados importantes.
