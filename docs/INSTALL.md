# INSTALL.md — Passo a passo completo

## 1. Baixar a ISO oficial

1. Em qualquer computador, acesse `https://www.microsoft.com/software-download/windows11`.
2. Baixe **Windows 11 (multi-edition ISO for x64 devices)** — nunca a versão ARM64.
3. Confirme que o arquivo tem extensão `.iso`. Não há um hash SHA-256 fixo publicado pela Microsoft para essa página (o link é assinado por sessão); registre o SHA-256 do arquivo baixado para conferência futura:
   ```bash
   shasum -a 256 Win11_25H2_Portuguese_Brazilian_x64.iso
   ```

## 2. Criar o pendrive no Mac Apple Silicon

A Microsoft não oferece uma ferramenta oficial para macOS. Use o **WinDiskWriter** (open source, `https://github.com/TechUnRestricted/WinDiskWriter`):

1. Baixe o `.dmg` mais recente na página de Releases do projeto.
2. Conecte um pendrive de pelo menos 16 GB (será apagado).
3. Abra o WinDiskWriter, selecione a ISO baixada e o pendrive.
4. **Não marque "Patch Installer Requirements"** — o hardware-alvo tem TPM 2.0 e Secure Boot reais; usar o patch de bypass violaria a política deste projeto de nunca contornar esses requisitos.
5. Escolha o modo de partição **GPT (UEFI)**.
6. Grave. Se o `install.wim` for maior que 4 GB, o WinDiskWriter divide automaticamente em arquivos `.swm` para caber no FAT32 mantendo o boot UEFI.

## 3. Copiar o kit para o pendrive

Com o pendrive já gravado pelo WinDiskWriter (que usa FAT32), copie na **raiz** do pendrive:

```text
E:\autounattend.xml          <- este arquivo, sem renomear
E:\OnerbSetup\scripts\...    <- pasta scripts/ deste repositório
E:\OnerbSetup\config\...     <- pasta config/ deste repositório
E:\OnerbSetup\docs\...       <- pasta docs/ deste repositório (opcional, mas recomendado)
```

Isso é necessário porque o `autounattend.xml` (pass `specialize`) procura uma pasta `OnerbSetup` na raiz de cada letra de unidade removível e copia para `C:\OnerbSetup` (ver `docs/RESEARCH.md` seção 2.2).

## 4. Primeiro boot — UEFI, disco e partições (manual)

1. Ligue o ONERB-WS01, entre na BIOS/UEFI e confirme: modo **UEFI** (CSM desativado), **Secure Boot** ativado, **AMD fTPM** ativado. Boot pelo pendrive.
2. O instalador detecta `autounattend.xml` automaticamente e pula EULA, tela de OEM, tela de conta online e a maior parte do "Vamos configurar rapidamente".
3. Na tela **"Onde você deseja instalar o Windows?"** (não automatizada — decisão manual obrigatória):
   - Selecione manualmente o disco NVMe correto.
   - Exclua manualmente as partições existentes, se for uma instalação limpa.
   - Crie a partição de instalação manualmente. O Windows criará automaticamente a partição de sistema EFI/MSR.
4. Quando solicitado, escolha a edição **Windows 11 Pro** e clique em **"Não tenho uma chave de produto"** (ative depois pelas Configurações, se aplicável).
5. A instalação prossegue e reinicia sozinha.

## 5. Após o primeiro logon

1. O Windows exibirá o prompt padrão de **troca de senha obrigatória** para o usuário `breno` (a conta foi criada sem senha e configurada para exigir definição imediata). Defina uma senha forte.
2. Alguns segundos depois de chegar à área de trabalho, uma janela do PowerShell abrirá automaticamente (`bootstrap.cmd` via `RunOnce`), pedindo elevação (UAC) — aprove.
3. `post-install.ps1 -Profile safe` roda automaticamente. Acompanhe o resumo no console; os logs completos ficam em `C:\OnerbSetup\Logs`.
4. Se `C:\OnerbSetup\scripts\post-install.ps1` não existir (o kit não foi copiado corretamente no passo 3), o `bootstrap.cmd` avisa e não trava — copie manualmente a pasta do repositório para `C:\OnerbSetup` e rode:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\post-install.ps1 -Profile safe
   ```

## 6. Confirmar Windows Update

Antes de instalar drivers, abra **Configurações → Windows Update** e instale todas as atualizações pendentes, reiniciando quantas vezes forem necessárias.

## 7. Instalar drivers — ordem recomendada

Somente pelos sites oficiais. Nunca use agregadores, mirrors ou "driver boosters" (`docs/RESEARCH.md` seção 6, `docs/SOURCES.md` S31/S35):

1. Windows Update completo (passo 6).
2. **AMD Chipset Driver**: `https://www.amd.com/en/support` → busque pelo Ryzen 9 5900X / chipset da placa-mãe. Reinicie.
3. **NVIDIA Driver**: `https://www.nvidia.com/Download/index.aspx` → RTX 3070 Ti, driver Game Ready ou Studio conforme preferência. Reinicie.
4. Na BIOS, confirme (se ainda não tiver feito): **Above 4G Decoding** habilitado antes de **Resizable BAR/Smart Access Memory**. Verifique no Painel de Controle NVIDIA (Informações do Sistema) se "Resizable BAR" aparece como "Sim".

## 8. Executar a validação

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\validate.ps1 -Profile safe
```

Confirma Store, winget, WebView2, Defender, Firewall, SmartScreen, serviço do Windows Update, UAC, rede e áudio.

## 9. Testes pós-instalação recomendados (manuais)

- Abrir a Microsoft Store e instalar/atualizar um app qualquer (confirma Store + winget funcionando).
- `winget --version` no Terminal.
- Abrir o Windows Security e confirmar "Nenhuma ação necessária".
- Testar rede (navegador), áudio (tocar um som) e vídeo (abrir um jogo ou benchmark leve para confirmar a GPU).
- Rodar `post-install.ps1` uma segunda vez e confirmar que tudo aparece como `ALREADY_CONFIGURED`/`NOOP` (idempotência).

## 10. Interface inspirada no macOS (opcional)

Nenhuma dessas ferramentas é instalada automaticamente por este kit.

| Ferramenta | Substitui | Origem oficial | Risco/observação |
|---|---|---|---|
| PowerToys Run | Spotlight | `https://github.com/microsoft/PowerToys` | Baixo; parte do PowerToys já incluído no grupo `base` de `apps.json`. |
| PowerToys QuickLook (Alt+Espaço) / Peek | QuickLook | idem | Baixo. |
| LocalSend | AirDrop | `https://github.com/localsend/localsend` | Baixo; funciona só na rede local, sem nuvem. |
| Files / OneCommander | Finder alternativo | `https://github.com/files-community/Files` | Baixo a médio; app de terceiros com acesso amplo ao sistema de arquivos. |
| Windhawk (mods reversíveis) | Customização visual | `https://windhawk.eu` | Médio; mods de terceiros podem quebrar em atualizações do Windows. Sempre reversível (desative o mod). |
| MyDockFinder | Dock estilo macOS | `https://mydockfinder.com` | Médio; app de terceiros rodando continuamente; desinstale para reverter. |

Nenhuma delas modifica arquivos protegidos do sistema, substitui o Explorer ou aplica patch de UXTheme.

## 11. Reverter

Ver `docs/ROLLBACK.md`.
