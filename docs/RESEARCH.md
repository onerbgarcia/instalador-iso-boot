# RESEARCH.md — Pesquisa e decisões de implementação

Consultado em **2026-08-01**. Todas as URLs, datas e versões estão detalhadas em `docs/SOURCES.md` (referências `S1`–`S35`). Este documento explica **o que foi decidido e por quê**, distinguindo suporte oficial de workaround, conforme exigido pelo `CLAUDE.md`.

## 1. Windows e mídia

- **Versão-alvo**: Windows 11 Pro x64, versão **25H2** (build base 26200.6584, RTM 2025-09-30), que em 2026-08-01 é a versão estável mais recente com atualizações cumulativas até KB5121767 (26200.8894/26100.8894, 2026-07-18). [S1][S2]
  25H2 é entregue como *enablement package* sobre a base 24H2 — o kernel e a maior parte dos componentes são idênticos aos da 24H2; por isso todo o `autounattend.xml` e os scripts foram validados contra a documentação vigente do `Microsoft-Windows-Shell-Setup`, que cobre ambas as versões sem diferenças de schema relevantes para este projeto. [S1][S4]
- **ISO oficial**: baixar exclusivamente em `https://www.microsoft.com/software-download/windows11` (Windows 11 Disc Image / ISO), escolhendo explicitamente **Windows 11 (multi-edition ISO for x64 devices)** — nunca a opção ARM64. [S3]
- **Verificação da ISO**: a Microsoft não publica um hash SHA-256 fixo por download nessa página (o link é assinado/gerado por sessão), então a verificação prática é: (a) conferir que o arquivo baixado tem extensão `.iso` e tamanho consistente com o anunciado na página no momento do download, (b) verificar a assinatura digital dos arquivos `setup.exe`/`bootmgr` extraídos (Propriedades → Assinaturas Digitais → Microsoft Windows), e (c) manter o arquivo baixado como a "fonte da verdade" para comparação de checksum entre o Mac e o pendrive gerado, documentando o SHA-256 obtido localmente com `shasum -a 256` no macOS. Isso está documentado no `docs/INSTALL.md` como validação disponível, sem alegar existir um hash oficial publicado que não foi encontrado.
- **Criação do pendrive no macOS Apple Silicon**: a Microsoft não oferece Boot Camp Assistant nem ferramenta oficial para gravar mídia de instalação do Windows a partir de macOS Apple Silicon. A ferramenta recomendada é o **WinDiskWriter** (open source, TechUnRestricted), que suporta Apple Silicon nativamente, cria mídia UEFI, e sabe dividir automaticamente um `install.wim` maior que 4 GB (limite do FAT32) em múltiplos arquivos `.swm` via `Dism`, mantendo o boot UEFI funcional. [S17][S18] Isso é um **workaround de terceiros necessário**, não uma ferramenta Microsoft — documentado como tal no README. O projeto **não usa** a opção de "Patch Installer Requirements" do WinDiskWriter (bypass de TPM/Secure Boot), pois o hardware-alvo possui TPM 2.0 e Secure Boot reais e o `CLAUDE.md` proíbe bypass desses requisitos.
- **install.wim > 4 GB / FAT32 / split WIM**: confirmado que o mecanismo padrão (usado também pelo Windows 7 USB/DVD Tool e pelo próprio Rufus) é dividir a imagem com `Dism /Split-Image` em arquivos `.swm` de ~4000 MB quando o volume de destino é FAT32, requisito para boot UEFI em firmware que só lê FAT32. O WinDiskWriter automatiza essa etapa. [S18]

## 2. Windows Setup e Unattend

### 2.1 O que é oficialmente suportado

- O único arquivo de resposta relevante para instalação limpa via mídia é **`Autounattend.xml`**, colocado na **raiz** de uma mídia removível (o pendrive). Windows Setup o localiza automaticamamente durante os passes `windowsPE` e `offlineServicing`. [S5]
- Passes usados neste projeto: `windowsPE` (idioma da interface de setup), `specialize` (nome do computador, fuso horário, idioma do sistema) e `oobeSystem` (idioma do usuário, criação da conta local, telas do OOBE, primeiro logon). Os passes `offlineServicing`, `generalize`, `auditSystem` e `auditUser` não são usados porque este projeto não gera uma imagem de referência (não há sysprep/captura). [S5]
- **OOBE**: a Microsoft documenta oficialmente os elementos `HideEULAPage`, `HideOEMRegistrationScreen`, `HideOnlineAccountScreens`, `HideWirelessSetupInOOBE` e `ProtectYourPC` como a forma correta de reduzir telas do OOBE — com um aviso explícito para **não usar `SkipMachineOOBE`**. [S6]
- **Conta local sem conta Microsoft**: a partir do Windows 11 24H2, o fluxo antigo (deixar o Setup pedir uma conta e simplesmente não fornecer credenciais online) deixou de funcionar de forma confiável — a Microsoft reforçou a exigência de conectividade/conta online na tela padrão. [S15] O caminho **oficialmente documentado** e usado aqui é: `HideOnlineAccountScreens=true` (nunca mostra a tela de login online) combinado com uma conta local definida explicitamente via `Microsoft-Windows-Shell-Setup/UserAccounts/LocalAccounts/LocalAccount` no pass `oobeSystem`. [S6][S7][S9]
- **`ProtectYourPC`**: valor `3` "desliga" as Express Settings — ou seja, não personaliza fala/digitação enviando contatos, não usa o Advertising ID para personalizar experiências, não faz pré-carregamento de páginas (que envia histórico de navegação à Microsoft), não conecta automaticamente a redes abertas sugeridas, e não envia relatórios de problemas automaticamente. Isso é o valor oficial mais alinhado ao objetivo de privacidade do projeto. [S8]
- **Idioma e teclado**: `InputLocale` aceita o formato `LCID:KLID` (ex.: `0409:00000409` para en-US). Para pt-BR, o LCID oficial é `0416`. O teclado padrão documentado pela Microsoft para `pt-BR` é o layout **ABNT** (`0416:00000416`), não o ABNT2. [S12] Como o hardware-alvo usa teclado **ABNT2** explicitamente (requisito do `CLAUDE.md`), usamos o KLID `00010416`, confirmado de forma independente em duas fontes de comunidade técnica (kbdlayout.info e o projeto xrdp, que usa o mesmo valor para mapear teclados `br-abnt2`). [S13][S14] Isso é documentado como uma extrapolação segura sobre um valor de KLID estável do Windows (não é uma política de segurança nem um comportamento novo — é apenas o identificador correto de um layout de teclado já existente no Windows), portanto de baixo risco mesmo vindo de fonte cruzada de comunidade.
- **Fuso horário**: `E. South America Standard Time` é literalmente o valor oficial listado pela Microsoft para o fuso horário padrão do Brasil, confirmando exatamente o que o `CLAUDE.md` já especificava. [S12]
- **`ComputerName`**: elemento padrão de `Microsoft-Windows-Shell-Setup` no pass `specialize`, sem restrições especiais para `ONERB-WS01` (nome válido de NetBIOS/DNS, ≤ 15 caracteres, sem caracteres especiais).

### 2.2 Onde não há automação oficial confiável (deixado manual)

- **Seleção e formatação de disco**: propositalmente **não** incluímos `Microsoft-Windows-Setup/DiskConfiguration` nem `ImageInstall/OSImage/InstallTo` no XML. Sem esses elementos, o Windows Setup continua exibindo normalmente a tela "Onde você deseja instalar o Windows?", exigindo que a pessoa escolha o disco e exclua/crie partições manualmente. Isso é uma escolha deliberada de segurança exigida pelo `CLAUDE.md` (seção 6), não uma limitação técnica — seria tecnicamente possível automatizar a limpeza de disco, mas isso está listado como proibido.
- **Senha da conta local**: não existe, na documentação oficial, um mecanismo de "conta local sem senha que força definição seguraimediatamente" nativo do elemento `LocalAccount`. A prática usada aqui — deixar `Password/Value` vazio (technique amplamente usada por geradores de unattend da comunidade, como o gerador de Schneegans) combinada com o comando oficial `net user breno "" /logonpasswordchg:yes` (documentado na referência de comandos do Windows Server/Windows) executado no primeiro logon — é um **workaround built on official primitives**: o elemento `Password` e o comando `net user` são ambos oficiais, mas a combinação específica para "senha em branco + troca obrigatória imediata" não é um cenário descrito literalmenteno como tal pela Microsoft. Isso é documentado explicitamente no `README.md` e no `docs/SECURITY.md`, com aviso de que a pessoa **deve** definir uma senha real assim que o Windows solicitar no primeiro logon. [S9][S10][S16]
- **Cópia de scripts para `C:\OnerbSetup`**: não existe um elemento de unattend oficial "copiar pasta X da mídia para C:\Y". A técnica usada — um `RunSynchronousCommand` no pass `specialize` que percorre letras de unidade (D: a Z:) procurando uma pasta `OnerbSetup` na mídia removível e copiando com `robocopy` — é uma técnica consolidada na comunidade de implantação Windows (a letra de unidade do pendrive não é previsível), construída inteiramente sobre primitivas oficiais (`RunSynchronous`, `cmd.exe`, `robocopy.exe`). É documentada como workaround, não como recurso nativo.
- **Execução do pós-instalação**: em vez de rodar `bootstrap.cmd` diretamente em `FirstLogonCommands` (que roda de forma síncrona *antes* de o usuário chegar à área de trabalho, com risco de travar o OOBE se algo falhar), o XML apenas grava uma chave `RunOnce` apontando para `C:\OnerbSetup\scripts\bootstrap.cmd`. Isso garante que uma falha do pós-instalação **nunca** invalida ou trava a instalação do Windows em si (requisito explícito do `CLAUDE.md` seção 6), pois o `RunOnce` só executa depois que o usuário já completou o OOBE e chegou ao Explorer.

## 3. Privacidade e telemetria (Windows 11 Pro)

- **Diagnóstico obrigatório vs. opcional**: no Windows 11 Pro, o nível mínimo de dados de diagnóstico é **"Obrigatório" (Required)** — não pode ser desligado por completo via interface, GPO local ou registro documentado; apenas a coleta **opcional** pode ser desativada (`AllowTelemetry=0` reduz para o mínimo, mas em edições não-Enterprise/Education o valor 0 é tratado como 1/Required). Isso é documentado oficialmente. [S19] O `privacy.ps1` aplica `AllowTelemetry=1` (Required apenas) via a chave de política `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection`, não uma chave não documentada.
- **Tailored experiences / Recommendations and offers**: a Microsoft renomeou este recurso ao longo do tempo; em builds atuais aparece como "Recommendations and offers"/"Personalized offers" dentro de Configurações. O comportamento (usar dados de diagnóstico para sugerir apps/conteúdo) é o mesmo; desativado via chave de política `DisableTailoredExperiencesWithDiagnosticData=1`, documentada oficialmente. [S20]
- **Advertising ID**: controlado por `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo\Enabled=0` (chave por usuário, documentada). Desligar reduz a personalização de anúncios entre apps, mas **não reduz a quantidade de anúncios exibidos** — isso é documentado claramente no `docs/PRIVACY.md` para não prometer algo que a própria Microsoft não promete. [S20]
- **Widgets**: política oficial `AllowNewsAndInterests` (CSP) / GPO "Allow widgets", chave `HKLM\SOFTWARE\Policies\Microsoft\Dsh\AllowNewsAndInterests=0`. Aplicada apenas nos perfis `minimal` (opcional) — não no perfil `safe`, conforme `CLAUDE.md` seção 10. [S21]
- **Escopo por usuário vs. máquina**: cada ajuste em `config/privacy.json` indica explicitamente `Scope: "Machine"` ou `Scope: "User"`, permitindo ao script aplicar corretamente em `HKLM` ou `HKCU` e documentar isso no relatório final.
- **O que permanece obrigatório no Pro** (documentado para não prometer "zero telemetria"): dados de diagnóstico "Required", telemetria de segurança do Defender (necessária para proteção baseada em nuvem), verificação de licença/ativação, e Windows Update de metadados. Nenhum script deste projeto tenta bloquear esses fluxos.

## 4. Aplicativos e componentes (Appx)

- A partir de abril/2026, existe uma política MDM nova (`RemoveDefaultMicrosoftStorePackages`) que permite remoção dinâmica de apps in-box por `PackageFamilyName` — mas essa política é **exclusiva de Enterprise/Education**, não se aplica ao Windows 11 **Pro** usado neste projeto. [S23] Por isso, `debloat.ps1` continua usando os cmdlets padrão (`Get-AppxPackage`, `Remove-AppxPackage`, `Get-AppxProvisionedPackage`, `Remove-AppxProvisionedPackage`), com allowlist exata vinda de `config/removals.json`, exatamente como o `CLAUDE.md` exige.
- Os `PackageFamilyName`/nomes provisionados usados em `config/removals.json` são os identificadores estáveis e amplamente documentados via `Get-AppxPackage` desde o Windows 10 (`Clipchamp.Clipchamp`, `Microsoft.BingNews`, `Microsoft.BingWeather`, `Microsoft.GetHelp`, `Microsoft.Getstarted`, `Microsoft.MicrosoftSolitaireCollection`, `Microsoft.People`, `Microsoft.YourPhone` etc.). Como o nome exato do sufixo do `PackageFamilyName` (`_8wekyb3d8bbwe`) é constante para pacotes da própria Microsoft, mas pode variar de build para build, **`validate.ps1` e `debloat.ps1` sempre resolvem o pacote em tempo real por nome/prefixo exato e confirmam existência antes de remover** — nunca removem "às cegas" por um PFN fixo hardcoded sem checagem.
- **Store, App Installer, WebView2, Windows Security, Gaming Services** nunca aparecem em `removals.json` — confirmado manualmente linha por linha e também via `tests/Test-AppxSafety.ps1`.

## 5. Winget

Todos os 16 IDs pedidos no `CLAUDE.md` foram verificados contra o repositório oficial `microsoft/winget-pkgs` (diretamente ou via o espelho de leitura `winget.run`), com uma exceção relevante:

| App | ID usado | Observação |
|---|---|---|
| PowerToys | `Microsoft.PowerToys` | confirmado [S25][S26] |
| Git | `Git.Git` | confirmado |
| VS Code | `Microsoft.VisualStudioCode` | confirmado |
| 7-Zip | `7zip.7zip` | confirmado |
| VLC | `VideoLAN.VLC` | confirmado |
| LocalSend | `LocalSend.LocalSend` | confirmado |
| Chrome | `Google.Chrome` | confirmado [S27] |
| Firefox | `Mozilla.Firefox` | confirmado |
| Obsidian | `Obsidian.Obsidian` | confirmado |
| Windows Terminal | `Microsoft.WindowsTerminal` | confirmado (já pré-instalado no 24H2/25H2; mantido no grupo `base` como no-op idempotente) |
| Sysinternals | `Microsoft.Sysinternals` | confirmado |
| Wireshark | `WiresharkFoundation.Wireshark` | confirmado [S28] |
| Python 3 | `Python.Python.3.13` | **divergência**: não existe ID genérico `Python.Python.3` no winget-pkgs — os pacotes são versionados (`Python.Python.3.12`, `Python.Python.3.13`, ...). Usamos a versão estável mais recente confirmada no repositório, `Python.Python.3.13` [S29] |
| Node.js LTS | `OpenJS.NodeJS.LTS` | confirmado |
| GitHub CLI | `GitHub.cli` | confirmado |
| Docker Desktop | `Docker.DockerDesktop` | confirmado, mas **desabilitado por padrão** em `apps.json` conforme `CLAUDE.md` seção 11 |

Nenhum ID foi assumido de memória sem confirmação: os IDs que não retornaram uma página dedicada com 100% de certeza (`GitHub.cli`, `OpenJS.NodeJS.LTS`) foram cruzados com o comando de instalação exibido na própria página do pacote, que reproduz o ID literal usado pelo `winget-pkgs`.

## 6. Virtualização e segurança

- **VBS/HVCI (Memory Integrity)**: hardware com CPUs AMD Zen 2 ou superior (Guest Mode Execute Trap) roda HVCI com baixo overhead via aceleração de hardware, em vez do modo de emulação por software ("Restricted User Mode") usado em CPUs mais antigas. O **Ryzen 9 5900X é Zen 3**, portanto plenamente compatível com HVCI acelerado por hardware. [S32] Por isso, o perfil `safe` **não desativa** VBS/HVCI — não há motivo técnico para isso neste hardware, e desativar reduziria a superfície de segurança sem ganho relevante de desempenho.
- **VBS/HVCI vs. anti-cheat**: alguns anti-cheats em nível de kernel (ex. Vanguard, FACEIT AC) podem ter incompatibilidades pontuais com VBS/HVCI dependendo da versão do driver do anti-cheat — mas os próprios fornecedores lançam patches de compatibilidade. [S34] Por isso o `CLAUDE.md` (e este projeto) **não desativa VBS automaticamente no perfil `gaming`**; a decisão de desativar, se necessário para um jogo específico, é documentada como manual e opcional em `docs/SECURITY.md`, nunca aplicada por padrão.
- **fTPM, SVM, IOMMU (BIOS AMD)**: fTPM deve estar habilitado na BIOS para satisfazer o requisito de TPM 2.0 do Windows 11; SVM (AMD-V) habilita virtualização de hardware para Hyper-V/WSL2/VirtualBox/VMware; IOMMU é necessário para passthrough de dispositivos (não usado por padrão, mas documentado como opcional). Não existe uma única página oficial da AMD detalhando "ordem de instalação"; a AMD apenas disponibiliza os drivers via `https://www.amd.com/en/support`. [S31] A recomendação de habilitar Above 4G Decoding antes de Resizable BAR é uma prática consolidada de fabricantes de placa-mãe/GPU, documentada aqui como recomendação prática, não como exigência formal da AMD/NVIDIA. [S35]
- **Resizable BAR**: suportado oficialmente pela NVIDIA em GPUs RTX 30 séries em diante (inclui a RTX 3070 Ti do hardware-alvo), exigindo Windows em modo UEFI (não CSM/Legacy) e driver Game Ready atualizado. [S35]
- **Ordem de instalação recomendada**: Windows Update completo → AMD Chipset Driver (site oficial AMD) → reiniciar → NVIDIA Driver (site oficial NVIDIA) → reiniciar. Esta é a prática consolidada de mercado (chipset controla PCIe, do qual a GPU depende), documentada como tal (não uma exigência formal única). [S31]

## 7. Diferenciação suportado vs. workaround (resumo para entrega final)

**Oficialmente suportado e usado sem ressalvas:**
`HideEULAPage`, `HideOEMRegistrationScreen`, `HideOnlineAccountScreens`, `HideWirelessSetupInOOBE`, `ProtectYourPC`, `UserAccounts/LocalAccounts/LocalAccount`, `ComputerName`, `TimeZone`, `InputLocale`/`SystemLocale`/`UserLocale`/`UILanguage`, `RunSynchronous`, `FirstLogonCommands`, cmdlets `Appx*`, políticas de `DataCollection`/`NewsAndInterests`, IDs winget confirmados no `winget-pkgs`.

**Workaround documentado (construído sobre primitivas oficiais, mas sem uma página que descreva o cenário composto exato):**
KLID ABNT2 por cruzamento de fontes de comunidade; senha em branco + `net user /logonpasswordchg:yes` para forçar definição imediata; busca por letra de unidade + `robocopy` para copiar scripts da mídia; `RunOnce` para desacoplar o pós-instalação da instalação do Windows; WinDiskWriter para criar mídia no Apple Silicon.

**Deixado manual (sem automação, por decisão de segurança do `CLAUDE.md`, não por limitação técnica):**
Seleção de disco, criação/exclusão de partições, formatação, instalação de drivers AMD/NVIDIA (devem vir dos sites oficiais, não pelo Windows Update automaticamente aceito sem revisão), decisão de desativar VBS para um jogo específico.

## 8. Nível de validação declarado

Este projeto foi **validado estaticamente** (parsing de XML, análise de sintaxe PowerShell, verificação de ausência de comandos proibidos/segredos, verificação idempotente por leitura de código) neste ambiente de desenvolvimento, que **não é Windows** e não tem acesso a hardware AMD/NVIDIA real nem ao Windows System Image Manager. Não foi testado em VM Windows nem no hardware físico ONERB-WS01. Isso é reportado explicitamente em `docs/VALIDATION.md` e na entrega final — nenhuma alegação de "testado em VM" ou "testado no hardware" é feita.
