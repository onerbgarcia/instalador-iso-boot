# SOURCES.md — Registro de Fontes Consultadas

Este documento registra, para cada decisão dependente de versão do projeto, a URL consultada, a data da consulta, a versão/build a que a fonte se refere, e se o comportamento é oficialmente suportado ou um workaround. Todas as consultas abaixo foram feitas em **2026-08-01**.

Legenda da coluna "Tipo":

- **Oficial** — documentação primária da Microsoft, AMD ou NVIDIA.
- **Comunidade** — fórum, blog técnico ou repositório de terceiros usado apenas para confirmar comportamento observado ou como referência cruzada de valor técnico (ex.: KLID), nunca como autoridade de schema.
- **Workaround** — técnica não documentada oficialmente como suportada, usada por não existir alternativa oficial confiável.

## 1. Windows 11 — versão e mídia

| # | URL | Data | Versão/Build referenciada | Tipo | Uso no projeto |
|---|---|---|---|---|---|
| S1 | https://learn.microsoft.com/pt-br/windows/release-health/windows11-release-information | 2026-08-01 | Windows 11 25H2 (build base 26200.6584, RTM 2025-09-30), 24H2 (build 26100) | Oficial | Confirmar versão estável atual para `docs/RESEARCH.md` |
| S2 | https://support.microsoft.com/pt-br/topic/windows-11-vers%C3%A3o-25h2-do-hist%C3%B3rico-de-atualiza%C3%A7%C3%B5es-99c7f493-df2a-4832-bd2d-6706baa0dec0 | 2026-08-01 | 25H2, atualizações cumulativas até KB5121767 (26200.8894/26100.8894, 2026-07-18) | Oficial | Confirmar build corrente em julho/2026 |
| S3 | https://www.microsoft.com/software-download/windows11 | 2026-08-01 | 25H2 (ISO oficial x64/ARM64) | Oficial | Página oficial de download da ISO |
| S4 | https://pureinfotech.com/windows-11-25h2-enablement-package-iso-direct-download/ | 2026-08-01 | 25H2 | Comunidade | Apenas cross-check de que 25H2 é entregue como enablement package sobre a base 24H2 |

## 2. Windows Setup / Unattend

| # | URL | Data | Versão/Build | Tipo | Uso no projeto |
|---|---|---|---|---|---|
| S5 | https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-automation-overview?view=windows-11 | 2026-08-01 | Windows 10/11 (documentação vigente) | Oficial | Ordem de busca de `Autounattend.xml`, passes, cache em `%WINDIR%\Panther`, remoção de dados sensíveis |
| S6 | https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/automate-oobe | 2026-08-01 | Windows 10/11 | Oficial | Tabela oficial de settings válidos para automatizar OOBE (aviso explícito: não usar `SkipMachineOOBE`) |
| S7 | https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-shell-setup-oobe-hideonlineaccountscreens | 2026-08-01 | Componente `Microsoft-Windows-Shell-Setup` vigente | Oficial | Valores e pass (`oobeSystem`) de `HideOnlineAccountScreens` |
| S8 | https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-shell-setup-oobe-protectyourpc | 2026-08-01 | idem | Oficial | Valores 1/2/3 de `ProtectYourPC` e efeito exato (Express settings) |
| S9 | https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-shell-setup-useraccounts-localaccounts-localaccount | 2026-08-01 | idem | Oficial | Elementos filhos de `LocalAccount`, passes válidos (`auditSystem`, `oobeSystem`) |
| S10 | https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-shell-setup-useraccounts-localaccounts-localaccount-password | 2026-08-01 | idem | Oficial | Estrutura `Value`/`PlainText` de `Password` |
| S11 | https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-international-core-inputlocale | 2026-08-01 | idem | Oficial | Formato `LCID:KLID` de `InputLocale`, passes válidos (`specialize`, `oobeSystem`) |
| S12 | https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-8.1-and-8/hh825682(v=win.10) | 2026-08-01 | Tabela histórica (Windows 8/8.1, ainda referenciada pela doc atual de `InputLocale` como fonte de LCIDs/KLIDs padrão) | Oficial (arquivada, mas referenciada pela doc vigente) | Confirmar LCID `0416` = `pt-BR` e time zone padrão do Brasil = `E. South America Standard Time` |
| S13 | https://kbdlayout.info/kbdbr2 | 2026-08-01 | N/A (layout keyboard estável) | Comunidade | Confirmar KLID `00010416` = Portuguese (Brazil ABNT2), cruzado com S14 |
| S14 | https://github.com/neutrinolabs/xrdp/pull/3447 e /issues/3448 | 2026-08-01 | N/A | Comunidade | Segunda referência independente confirmando `0x00010416` como identificador ABNT2 |
| S15 | https://www.elevenforum.com/t/integrate-new-oobe-bypass-ms-cxh-localonly-in-a-autounattend-xml-script.34826/ e https://woshub.com/install-windows-local-user-account/ | 2026-08-01 | 24H2/25H2 | Comunidade | Confirmar que, a partir da 24H2, o fluxo "sem conta Microsoft" mudou e passou a depender de `HideOnlineAccountScreens` + `LocalAccount` explícito em vez do antigo comportamento de fallback automático |
| S16 | https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/net-user | 2026-08-01 | Comando `net user` vigente | Oficial | Sintaxe de `/logonpasswordchg:yes` usada para forçar troca de senha em branco no primeiro logon local |

## 3. Criação de mídia no macOS Apple Silicon

| # | URL | Data | Versão/Build | Tipo | Uso no projeto |
|---|---|---|---|---|---|
| S17 | https://github.com/TechUnRestricted/WinDiskWriter | 2026-08-01 | WinDiskWriter (releases mais recentes, ex. v1.3) | Comunidade (ferramenta open source, não Microsoft/Apple) | Ferramenta recomendada no README para criar o pendrive no Mac Apple Silicon; suporta UEFI/Legacy e patch opcional de requisitos (não usado neste projeto, pois TPM/Secure Boot são exigidos) |
| S18 | https://github.com/TechUnRestricted/WinDiskWriter/blob/main/README.md | 2026-08-01 | idem | Comunidade | Confirmar suporte a Apple Silicon e tratamento de `install.wim` grande via divisão automática (split WIM) para FAT32 |

## 4. Privacidade e telemetria

| # | URL | Data | Versão/Build | Tipo | Uso no projeto |
|---|---|---|---|---|---|
| S19 | https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization | 2026-08-01 | Documentação vigente | Oficial | Nível de diagnóstico disponível no Pro (Required/Optional), política `AllowTelemetry` |
| S20 | https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-8.1-and-8/hh825682(v=win.10) (seção de mudanças de coleta) e https://support.microsoft.com/en-us/windows/privacy-settings-for-recommendations-offers-in-windows-11-807608ee-3de2-4498-8e7c-eb10d655567f | 2026-08-01 | 24H2/25H2 | Oficial (Support) | Confirmar que "Tailored experiences" foi renomeado para "Recommendations and offers/Personalized offers" |
| S21 | https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-newsandinterests | 2026-08-01 | CSP vigente | Oficial | Política `AllowNewsAndInterests` / Widgets |
| S22 | Registro `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection` (documentado nas páginas S19/S21 e nas ADMX oficiais Data Collection and Preview Builds) | 2026-08-01 | vigente | Oficial | Base para `privacy.ps1` (chaves de política, não hacks de registro não documentados) |

## 5. Aplicativos e componentes (Appx)

| # | URL | Data | Versão/Build | Tipo | Uso no projeto |
|---|---|---|---|---|---|
| S23 | https://techcommunity.microsoft.com/blog/windows-itpro-blog/dynamically-remove-apps-from-managed-windows-11-devices/4516291 | 2026-08-01 | Atualização não relacionada a segurança de abril/2026, 24H2/25H2 | Oficial | Confirma que a remoção de apps in-box por política (`RemoveDefaultMicrosoftStorePackages`) é recurso Enterprise/Education — **não se aplica ao Pro**, por isso `debloat.ps1` usa `Remove-AppxPackage`/`Remove-AppxProvisionedPackage` por usuário/máquina, com allowlist exata, e não a política MDM |
| S24 | PackageFamilyName conhecidos e estáveis desde Windows 10/11 (`Get-AppxPackage`/`Get-AppxProvisionedPackage` documentados em https://learn.microsoft.com/en-us/powershell/module/appx/) | 2026-08-01 | 24H2/25H2 | Oficial (cmdlets) + verificação em `validate.ps1` no runtime | `removals.json` usa `Name`/`PackageFamilyName` exatos e o script valida a existência real do pacote antes de remover, em vez de confiar cegamente em uma lista fixa |

## 6. Winget

| # | URL | Data | Tipo | Uso no projeto |
|---|---|---|---|---|
| S25 | https://winget.run/pkg/Microsoft/PowerToys | 2026-08-01 | Oficial (winget-pkgs, espelhado por winget.run) | `Microsoft.PowerToys` |
| S26 | https://github.com/microsoft/winget-pkgs/tree/master/manifests/m/Microsoft/PowerToys | 2026-08-01 | Oficial | Confirmação cruzada do ID `Microsoft.PowerToys` |
| S27 | https://winget.run/pkg/Google/Chrome | 2026-08-01 | Oficial | `Google.Chrome` |
| S28 | https://winget.run/pkg/WiresharkFoundation/Wireshark e https://github.com/microsoft/winget-pkgs/issues/173054 | 2026-08-01 | Oficial | `WiresharkFoundation.Wireshark` (publisher mudou de `WiresharkFoundation`; confirmado no manifesto atual) |
| S29 | https://github.com/microsoft/winget-pkgs/blob/master/manifests/p/Python/Python/3/13/3.13.2/Python.Python.3.13.installer.yaml | 2026-08-01 | Oficial | Não existe ID genérico `Python.Python.3`; o ID correto e vigente é versionado (`Python.Python.3.13`). `apps.json` usa `Python.Python.3.13` e documenta a divergência com o nome citado no CLAUDE.md |
| S30 | Documentação de instalação via `winget install -e --id <id>` para `Git.Git`, `Microsoft.VisualStudioCode`, `7zip.7zip`, `VideoLAN.VLC`, `LocalSend.LocalSend`, `Mozilla.Firefox`, `Obsidian.Obsidian`, `Microsoft.WindowsTerminal`, `Microsoft.Sysinternals`, `OpenJS.NodeJS.LTS`, `GitHub.cli`, `Docker.DockerDesktop` (winget.run, páginas individuais) | 2026-08-01 | Oficial (winget-pkgs) | IDs confirmados exatamente como usados em `config/apps.json` |

## 7. BIOS, drivers e virtualização

| # | URL | Data | Tipo | Uso no projeto |
|---|---|---|---|---|
| S31 | https://www.amd.com/en/support | 2026-08-01 | Oficial | Ponto de download oficial de drivers/chipset AMD (não existe página única da AMD detalhando ordem fTPM→chipset→GPU; ordem documentada em `docs/RESEARCH.md` como prática amplamente recomendada e não uma política formal da AMD) |
| S32 | https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/oem-hvci-enablement | 2026-08-01 | Oficial | Requisitos de hardware para HVCI/Memory Integrity com baixo overhead (CPUs AMD Zen 2+ com Guest Mode Execute Trap — Ryzen 9 5900X é Zen 3, portanto compatível) |
| S33 | https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/oem-vbs | 2026-08-01 | Oficial | Conceito e requisitos de VBS |
| S34 | Comunidade (Corsair Explorer, Huntress) sobre impacto de VBS/HVCI em anti-cheat (Vanguard/FACEIT) | 2026-08-01 | Comunidade | Usado apenas para justificar por que `gaming.ps1`/perfil `gaming` não desativa VBS automaticamente — decisão documentada, não desativação silenciosa |
| S35 | Documentação de motherboard/GPU sobre Above 4G Decoding + Resizable BAR (ordem: desabilitar CSM → habilitar Above 4G Decoding → habilitar Resizable BAR) | 2026-08-01 | Comunidade (prática consolidada, sem uma única página oficial da AMD/NVIDIA que documente a ordem) | Documentado em `docs/RESEARCH.md` como recomendação prática, não como requisito Microsoft |

## Observação sobre fontes de comunidade

Nenhuma fonte de comunidade foi usada para definir schema XML, nome de pacote winget, `PackageFamilyName` ou política de segurança. Fontes de comunidade foram usadas apenas para: (a) cross-checar um identificador técnico estável (KLID ABNT2) que não está descrito em uma tabela oficial atual, (b) descrever práticas de BIOS amplamente consolidadas sem uma página oficial única, e (c) confirmar comportamento observado de ferramentas de terceiros (WinDiskWriter).
