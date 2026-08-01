# ROLLBACK.md

## O que `rollback.ps1` faz

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\rollback.ps1
```

1. Lê `C:\OnerbSetup\State\Privacy.json`, `Features.json`, `Registry.json` e `Debloat.json` — gravados por `privacy.ps1`, `features.ps1` e `debloat.ps1` antes de cada alteração.
2. Para cada chave de registro alterada: restaura o **valor anterior exato** se ele existia, ou **remove o valor** se ele não existia antes (ou seja, restaura a ausência original — não deixa um valor "zero" onde antes não havia nada).
3. Para cada pacote Appx removido: tenta reregistrar a partir dos arquivos ainda presentes em `C:\Program Files\WindowsApps` (melhor esforço, via `Add-AppxPackage -Register`). Se os arquivos já foram completamente removidos do disco, reporta `MANUAL_STORE_REQUIRED` — a reinstalação precisa ser feita manualmente pela Microsoft Store (ver a coluna "Restauração" de cada pacote em `config/removals.json`), pois este kit nunca baixa/executa binários fora do winget/Store.
4. Imprime um relatório final: quantos itens foram `RESTORED`, quantos precisam de ação manual (`MANUAL_STORE_REQUIRED`), e quantos falharam (`FAILED`).

## O que `rollback.ps1` NÃO faz

- **Não é um backup completo do sistema.** Ele reverte apenas o que este kit alterou, registrado em `C:\OnerbSetup\State`.
- Não reinstala aplicativos Win32 removidos (ex. OneDrive) — apenas informa como reinstalar (`config/removals.json` → `win32Uninstalls.OneDrive.restoreMethod`).
- Não desfaz recursos opcionais habilitados por `features.ps1` (Developer Mode, caminhos longos, OpenSSH Client, WSL2, Virtual Machine Platform) automaticamente — esses são de baixo risco e reversíveis manualmente pelas mesmas telas/cmdlets usados para habilitá-los, mas o script atual foca em registro e Appx. Para desativar um recurso opcional:
  ```powershell
  Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart
  Disable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart
  ```
- Não reverte um ponto de restauração automaticamente (isso é uma decisão separada e mais ampla — use `rstrui.exe` se quiser voltar a um ponto de restauração completo em vez de uma reversão seletiva).

## Ponto de restauração do sistema

`post-install.ps1` tenta criar um ponto de restauração (`Checkpoint-Computer`) antes de aplicar qualquer perfil, desde que a Proteção do Sistema esteja disponível. Isso é complementar ao `rollback.ps1`, não um substituto — se algo além do escopo deste kit precisar ser revertido, use:

```powershell
rstrui.exe
```

## Recomendação

Antes de rodar este kit em uma máquina com dados importantes, faça uma imagem completa do disco (backup de nível de bloco), não apenas confie no ponto de restauração ou no `rollback.ps1`.
