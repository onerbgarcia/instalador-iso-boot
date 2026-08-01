# CLAUDE.md — Onerb Windows 11 Clean Install

## 1. Missão

Este repositório deve produzir um kit completo, reproduzível, seguro e auditável para instalar e configurar o Windows 11 Pro x64 em um desktop da Onerb Labs.

O resultado deve reduzir telemetria, anúncios, sugestões e aplicativos desnecessários sem quebrar segurança, atualizações, drivers, jogos, desenvolvimento, virtualização ou componentes essenciais do Windows.

O trabalho só termina quando os artefatos forem gerados, validados e documentados de ponta a ponta. Não entregue apenas exemplos, trechos, pseudocódigo, listas de recomendações ou arquivos incompletos.

## 2. Ambiente-alvo

Hardware principal:

- CPU: AMD Ryzen 9 5900X
- GPU: NVIDIA GeForce RTX 3070 Ti
- RAM: 64 GB DDR4
- Armazenamento: NVMe
- Firmware: UEFI
- TPM 2.0: disponível
- Secure Boot: disponível
- Arquitetura da ISO: Windows 11 x64, nunca ARM64
- Mac usado para criar o pendrive: Apple Silicon

Identidade:

- Edição: Windows 11 Pro
- Idioma do sistema: Português do Brasil
- Locale: pt-BR
- Teclado: Português Brasil ABNT2
- Fuso horário: E. South America Standard Time
- Nome do computador: ONERB-WS01
- Usuário local: breno
- Nome completo: Breno Garcia
- Organização: Onerb Labs

Uso principal:

- Desenvolvimento
- Segurança ofensiva autorizada e pesquisa defensiva
- Cloud e infraestrutura
- Node.js, Python, Git e containers
- Jogos
- Uso profissional diário
- Interface posteriormente inspirada no macOS, sem substituir arquivos do sistema

## 3. Hierarquia das fontes

Antes de implementar qualquer configuração que dependa da versão atual do Windows, pesquise e valide.

Prioridade obrigatória:

1. Microsoft Learn e documentação oficial da Microsoft
2. Documentação oficial do Windows, Windows Setup, Unattend, PowerShell, winget e DISM
3. Documentação oficial da AMD
4. Documentação oficial da NVIDIA
5. Repositórios e documentação oficiais dos aplicativos
6. Código-fonte oficial de projetos open source
7. GitHub Issues, fóruns técnicos e Reddit apenas para identificar regressões e problemas reais

Nunca trate postagem comunitária como autoridade para schema XML, política de segurança, nome de pacote, ID do winget ou comportamento suportado.

Para toda decisão dependente de versão:

- registrar a URL consultada;
- registrar a data da consulta;
- registrar a versão/build a que a fonte se refere;
- distinguir comportamento oficialmente suportado de workaround;
- confirmar em fonte primária sempre que possível;
- não inventar nome de componente, propriedade de Unattend, chave de registro, política ou ID de pacote.

Crie `docs/RESEARCH.md` antes de gerar os artefatos finais.

## 4. Pesquisa obrigatória antes da implementação

Pesquise e documente:

### Windows e mídia

- versão estável atual do Windows 11 Pro x64;
- ISO oficial correta;
- hash ou forma oficial de verificar a ISO;
- mudanças recentes no Windows Setup e OOBE;
- comportamento atual de instalação offline;
- criação de conta local;
- suporte atual ao `autounattend.xml`;
- diferenças relevantes entre 24H2, 25H2 e a versão estável atual;
- compatibilidade do instalador com UEFI, GPT, TPM 2.0 e Secure Boot;
- criação do pendrive no macOS Apple Silicon;
- tratamento de `install.wim` maior que 4 GB;
- FAT32, NTFS, split WIM e boot UEFI;
- compatibilidade e limitações atuais do WinDiskWriter.

### Windows Unattend

Validar no schema da versão-alvo:

- `windowsPE`;
- `offlineServicing`;
- `specialize`;
- `oobeSystem`;
- `Microsoft-Windows-International-Core-WinPE`;
- `Microsoft-Windows-International-Core`;
- `Microsoft-Windows-Setup`;
- `Microsoft-Windows-Shell-Setup`;
- `UserAccounts`;
- `LocalAccounts`;
- `OOBE`;
- `RunSynchronous`;
- `FirstLogonCommands`;
- `ComputerName`;
- timezone;
- idioma e teclado;
- execução segura de scripts.

Confirmar:

- quais elementos ainda são válidos;
- em qual pass cada elemento é permitido;
- quais valores são aceitos;
- quais configurações foram depreciadas;
- quais opções do Schneegans são XML nativo;
- quais opções do Schneegans injetam scripts ou workarounds;
- riscos de loops no OOBE;
- risco de comandos rodarem antes de rede, winget ou perfil estarem prontos.

### Privacidade e telemetria

Verificar o que o Windows 11 Pro permite controlar oficialmente:

- dados diagnósticos opcionais;
- experiências personalizadas;
- Advertising ID;
- sugestões e conteúdo promocional;
- recomendações no menu Iniciar;
- dicas e tela de boas-vindas;
- histórico de atividades;
- frequência de feedback;
- reconhecimento de fala online;
- personalização de escrita e digitação;
- localização;
- Widgets;
- notícias;
- resultados web/Bing na pesquisa;
- rastreamento de inicialização de aplicativos;
- conteúdo sugerido;
- telemetria de aplicativos.

Separar no relatório:

- configuração oficial;
- Group Policy;
- CSP/MDM;
- registro documentado;
- registro não documentado;
- workaround;
- opção exclusiva de Enterprise/Education;
- opção que não pode ser totalmente desligada no Pro.

### Aplicativos e componentes

Listar os pacotes Appx/provisionados reais da build-alvo.

Para cada pacote candidato à remoção, documentar:

- nome amigável;
- `PackageFamilyName`;
- nome provisionado;
- finalidade;
- dependências conhecidas;
- impacto da remoção;
- método de restauração;
- se retorna após feature update;
- se a remoção afeta novos usuários.

Validar particularmente:

- Clipchamp;
- News;
- Weather;
- Tips/Get Started;
- Solitaire;
- People;
- Family;
- Feedback Hub;
- Mixed Reality;
- Microsoft 365/Office Hub;
- Outlook novo;
- Teams pessoal;
- Copilot app;
- Widgets;
- atalhos promocionais;
- OneDrive.

### Componentes que devem permanecer

Garantir que nenhum script remova, desative ou corrompa:

- Microsoft Store;
- App Installer;
- winget;
- Windows Terminal;
- Windows Security;
- Microsoft Defender;
- Windows Firewall;
- SmartScreen;
- UAC;
- WebView2 Runtime;
- Windows Update;
- Windows Installer;
- serviços criptográficos;
- certificados raiz;
- menu Iniciar;
- pesquisa local;
- notificações;
- rede;
- áudio;
- Bluetooth;
- instalação de drivers;
- Notepad;
- Calculator;
- Photos;
- Snipping Tool;
- .NET;
- Visual C++ runtimes;
- componentes de recuperação;
- suporte a gaming necessário.

### Winget

Confirmar no catálogo atual os IDs oficiais de:

- Microsoft.PowerToys
- Git.Git
- Microsoft.VisualStudioCode
- 7zip.7zip
- VideoLAN.VLC
- LocalSend.LocalSend
- Google.Chrome
- Mozilla.Firefox
- Obsidian.Obsidian
- Microsoft.WindowsTerminal
- Microsoft.Sysinternals
- WiresharkFoundation.Wireshark
- Python.Python.3
- OpenJS.NodeJS.LTS
- GitHub.cli
- Docker.DockerDesktop

Não confiar em IDs memorizados. Validar todos antes de gerar o script.

### Virtualização e segurança

Pesquisar o impacto atual de:

- Hyper-V;
- Virtual Machine Platform;
- Windows Hypervisor Platform;
- WSL 2;
- Windows Sandbox;
- VBS;
- HVCI/Memory Integrity;
- Credential Guard;
- Core Isolation.

Avaliar impacto em:

- VMware;
- VirtualBox;
- Docker Desktop;
- WSL;
- jogos;
- anti-cheats;
- ferramentas de segurança;
- desempenho;
- passthrough e acesso de baixo nível.

Não desativar proteções automaticamente para ganhar desempenho. Documentar escolhas e deixar opções explícitas.

### BIOS e drivers

Confirmar recomendações atuais para:

- UEFI;
- CSM desativado;
- Secure Boot;
- AMD fTPM;
- AHCI;
- Above 4G Decoding;
- Resizable BAR;
- SVM;
- IOMMU;
- ordem correta de instalação de Windows Update, AMD Chipset e NVIDIA.

Nunca baixar drivers de agregadores, mirrors desconhecidos ou “driver boosters”.

## 5. Artefatos obrigatórios

A árvore final deve conter, no mínimo:

```text
.
├── CLAUDE.md
├── README.md
├── autounattend.xml
├── config/
│   ├── apps.json
│   ├── removals.json
│   └── privacy.json
├── scripts/
│   ├── bootstrap.cmd
│   ├── post-install.ps1
│   ├── privacy.ps1
│   ├── apps.ps1
│   ├── debloat.ps1
│   ├── features.ps1
│   ├── validate.ps1
│   ├── rollback.ps1
│   └── lib/
│       ├── Common.psm1
│       └── Logging.psm1
├── tests/
│   ├── Test-Autounattend.ps1
│   ├── Test-PowerShell.ps1
│   ├── Test-WingetPackages.ps1
│   ├── Test-AppxSafety.ps1
│   └── Test-Idempotency.ps1
├── docs/
│   ├── RESEARCH.md
│   ├── INSTALL.md
│   ├── PRIVACY.md
│   ├── SECURITY.md
│   ├── ROLLBACK.md
│   ├── VALIDATION.md
│   └── SOURCES.md
└── logs/
    └── .gitkeep
```

Arquivos extras são permitidos quando melhorarem clareza, validação ou reversibilidade.

## 6. Regras do `autounattend.xml`

O arquivo deve:

- usar apenas componentes e propriedades válidos para a imagem-alvo;
- configurar pt-BR e ABNT2 corretamente;
- configurar o fuso `E. South America Standard Time`;
- definir `ONERB-WS01`;
- criar o usuário local `breno`;
- evitar conta Microsoft durante o OOBE quando isso puder ser feito de modo confiável;
- reduzir telas promocionais e perguntas desnecessárias;
- não conter senha pessoal;
- não conter token, chave, cookie ou segredo;
- não conter chave de produto genérica desnecessária;
- não desativar TPM ou Secure Boot;
- não aplicar bypass de requisitos;
- não selecionar automaticamente o disco;
- não excluir partições;
- não executar `diskpart clean`;
- não depender de `DiskID 0`;
- não formatar automaticamente nenhum NVMe;
- manter a seleção e exclusão das partições manual;
- não instalar aplicativos durante `windowsPE`;
- executar bootstrap apenas em uma fase segura;
- copiar scripts para `C:\OnerbSetup`;
- produzir logs;
- permitir que uma falha de pós-instalação não invalide a instalação do Windows.

Se não houver método confiável e atual para alguma automação do OOBE, documente e deixe essa etapa manual. Não force workaround frágil silenciosamente.

## 7. Política de senha e segredos

É proibido:

- gravar senha pessoal no XML;
- gravar senha em Base64 e chamar isso de proteção;
- incluir API key, token, cookie, serial ou credencial;
- salvar segredo em log;
- deixar senha temporária sem instrução explícita de troca;
- criar autologon permanente.

Preferência:

1. criar conta local sem senha e exigir definição imediata no primeiro login, se suportado de modo seguro;
2. ou usar placeholder explícito que obrigue edição manual;
3. ou solicitar senha durante a instalação.

O README deve alertar que `autounattend.xml` é texto legível.

## 8. Privacidade: objetivo e limites

Objetivo: reduzir coleta opcional, publicidade, sugestões e conteúdo promocional.

Não prometer “zero telemetria”. No Windows 11 Pro, documentar claramente o que permanece obrigatório.

As alterações devem:

- ser específicas;
- ser documentadas;
- ser reversíveis;
- indicar escopo por usuário ou máquina;
- evitar desativação em massa de serviços;
- evitar bloquear endpoints via arquivo `hosts`;
- evitar regras de firewall genéricas contra Microsoft;
- evitar desabilitar tarefas sem entender dependências;
- preservar Windows Update e segurança.

Cada ajuste em `privacy.ps1` deve ter:

- identificador;
- descrição;
- fonte;
- estado anterior;
- estado aplicado;
- comando de rollback;
- log;
- tratamento quando a chave ou política não existir.

## 9. Debloat seguro

A remoção deve ser declarativa por `config/removals.json`.

Nunca usar curingas amplos como:

```powershell
Get-AppxPackage *xbox* | Remove-AppxPackage
Get-AppxProvisionedPackage -Online | Remove-AppxProvisionedPackage
```

sem filtro exato, validação e justificativa.

Para cada pacote:

- testar existência;
- usar nome exato;
- registrar o pacote removido;
- não falhar caso não exista;
- não remover dependências;
- não remover para todos os usuários sem necessidade;
- não remover provisionamento global sem documentar impacto;
- fornecer restauração quando possível.

Aplicativos candidatos, sujeitos à pesquisa:

- Clipchamp;
- News;
- Weather;
- Tips/Get Started;
- Solitaire;
- People;
- Family;
- Feedback Hub;
- Mixed Reality;
- Microsoft 365 Hub;
- Outlook novo;
- Teams pessoal;
- Copilot app;
- Widgets;
- atalhos patrocinados;
- OneDrive.

Não remover automaticamente componentes de Xbox/Gaming Services se isso puder prejudicar jogos ou Game Pass. Deixar em perfil opcional.

## 10. Perfis de configuração

Implemente perfis explícitos:

### `safe`

Padrão recomendado.

- remove apenas bloat de baixo risco;
- reduz coleta opcional;
- preserva gaming;
- preserva Store, winget, WebView2 e segurança;
- não desativa VBS/HVCI;
- não remove OneDrive sem confirmação;
- não ativa Hyper-V automaticamente.

### `minimal`

Mais agressivo, mas ainda suportável.

- remove mais aplicativos opcionais;
- permite remover OneDrive;
- permite desativar Widgets;
- mantém componentes essenciais;
- exige confirmação e ponto de restauração.

### `developer`

Baseado em `safe`, adicionando:

- Developer Mode;
- caminhos longos;
- OpenSSH Client;
- WSL 2 opcional;
- Virtual Machine Platform opcional;
- ferramentas de desenvolvimento.

### `gaming`

Baseado em `safe`.

- mantém Gaming Services;
- mantém Xbox Identity Provider;
- mantém componentes necessários a Game Pass;
- não aplica “tweaks de latência” sem evidência;
- não desativa segurança silenciosamente.

O usuário deve poder escolher perfil por parâmetro, por exemplo:

```powershell
.\scripts\post-install.ps1 -Profile safe
```

## 11. Aplicativos

`apps.ps1` deve:

- ler `config/apps.json`;
- validar `winget`;
- atualizar fontes oficiais;
- verificar se o pacote já está instalado;
- usar `--id` e `--exact`;
- aceitar os termos apenas das fontes oficiais necessárias;
- não instalar fonte desconhecida;
- continuar após falha individual;
- registrar exit code;
- resumir sucesso, já instalado, pulado e falha;
- ser idempotente;
- oferecer `-WhatIf`;
- permitir grupos `base`, `dev`, `security`, `optional`;
- deixar Docker Desktop comentado/desabilitado por padrão;
- não instalar Windhawk, MyDockFinder ou temas automaticamente.

## 12. Interface inspirada no macOS

A automação principal não deve:

- substituir Explorer;
- modificar DLLs;
- aplicar UXTheme patch;
- instalar transformation packs;
- instalar cursores ou ícones de origem desconhecida;
- modificar arquivos protegidos do sistema.

A documentação pode recomendar opcionalmente:

- PowerToys Run como alternativa ao Spotlight;
- QuickLook para pré-visualização com barra de espaço;
- LocalSend como alternativa ao AirDrop;
- Files ou OneCommander como gerenciador opcional;
- Windhawk com mods reversíveis;
- MyDockFinder como opção visual.

Toda recomendação deve incluir origem oficial, impacto, desinstalação e risco após atualização.

## 13. PowerShell: padrão obrigatório

Todos os scripts devem:

- usar `#requires -Version 5.1` ou justificar PowerShell 7;
- verificar privilégios administrativos;
- habilitar `Set-StrictMode -Version Latest`;
- usar `$ErrorActionPreference = 'Stop'` dentro de operações controladas;
- tratar erros por operação;
- evitar `Invoke-Expression`;
- evitar download e execução direta por pipe;
- evitar `irm URL | iex`;
- validar hashes para downloads;
- usar TLS moderno;
- criar logs em `C:\OnerbSetup\Logs`;
- redigir segredos;
- aceitar `-WhatIf` quando fizer sentido;
- ser idempotentes;
- retornar exit code coerente;
- não reiniciar sem consentimento explícito;
- não alterar ExecutionPolicy global permanentemente;
- não desativar Defender;
- não criar exclusões amplas no Defender;
- não desativar firewall;
- não desativar SmartScreen;
- não desativar UAC;
- não desativar Windows Update;
- não desativar serviços em massa.

Funções compartilhadas devem ficar em módulos dentro de `scripts/lib`.

## 14. Logging

Formato mínimo:

```text
timestamp
level
script
operation
target
previous_state
desired_state
result
exit_code
message
```

Logs devem ser gravados em:

```text
C:\OnerbSetup\Logs
```

Também deve existir um resumo legível no console.

Não registrar:

- senha;
- token;
- cookie;
- chave;
- dados sensíveis desnecessários.

## 15. Ponto de restauração e rollback

Antes de mudanças em massa:

- verificar se a Proteção do Sistema está disponível;
- tentar habilitar no volume do sistema somente quando suportado e documentado;
- criar ponto de restauração;
- não considerar ponto de restauração como único backup.

Criar `rollback.ps1` capaz de:

- restaurar chaves de registro alteradas;
- reativar recursos desativados;
- reinstalar Appx suportados;
- reverter políticas aplicadas;
- restaurar configurações de pesquisa, Widgets e sugestões;
- produzir relatório do que pôde e não pôde ser restaurado.

Toda alteração deve registrar estado anterior em arquivo JSON de backup dentro de:

```text
C:\OnerbSetup\State
```

## 16. Validação obrigatória

Não declarar conclusão sem executar validações.

### XML

- parsear como XML;
- verificar namespace;
- detectar caracteres inválidos;
- detectar senha/segredo;
- detectar `DiskConfiguration`;
- detectar `DiskID`;
- detectar `WillWipeDisk`;
- detectar `InstallTo`;
- detectar `diskpart`;
- detectar bypass de TPM/Secure Boot;
- validar componentes e passes contra documentação/schema quando disponível;
- preferir validação adicional com Windows System Image Manager em ambiente Windows.

### PowerShell

Executar:

- análise sintática de todos os `.ps1` e `.psm1`;
- PSScriptAnalyzer quando disponível;
- busca por comandos proibidos;
- busca por URLs não oficiais;
- busca por curingas perigosos;
- busca por alterações irreversíveis;
- teste de parâmetros;
- teste de `-WhatIf`.

### Winget

- validar cada ID;
- confirmar publisher;
- confirmar fonte;
- evitar ambiguidade;
- registrar IDs indisponíveis sem substituí-los silenciosamente.

### Appx

- bloquear remoção de pacotes essenciais;
- detectar filtros amplos;
- confirmar que Store, App Installer, WebView2 e Windows Security não aparecem na lista;
- confirmar que Gaming Services permanece no perfil `gaming`.

### Idempotência

Simular ou executar duas vezes em ambiente de teste e garantir que a segunda execução:

- não replique alterações;
- não reinstale desnecessariamente;
- não gere erro por item ausente;
- não destrua estado;
- produza resultado “já configurado”.

## 17. Teste E2E

O fluxo E2E deve cobrir:

1. baixar a ISO oficial;
2. verificar arquitetura x64;
3. validar a ISO;
4. montar/extrair quando necessário;
5. inserir `autounattend.xml` na raiz da mídia;
6. copiar `scripts`, `config` e documentação;
7. criar o pendrive no macOS;
8. iniciar em UEFI;
9. selecionar manualmente o NVMe;
10. excluir manualmente as partições do disco-alvo;
11. instalar o Windows;
12. confirmar locale, teclado, timezone e hostname;
13. confirmar criação da conta local;
14. confirmar ausência de seleção automática de disco;
15. confirmar Windows Update;
16. instalar AMD Chipset pelo site oficial;
17. instalar NVIDIA pelo site oficial;
18. executar `post-install.ps1 -Profile safe`;
19. confirmar logs;
20. confirmar Store;
21. confirmar winget;
22. confirmar WebView2;
23. confirmar Defender;
24. confirmar Firewall;
25. confirmar SmartScreen;
26. confirmar Windows Update;
27. confirmar rede, áudio e GPU;
28. executar os scripts novamente;
29. confirmar idempotência;
30. testar rollback;
31. criar imagem/backup da instalação limpa.

### Ambiente de teste

Antes do hardware real, preferir:

- VM Windows 11 com UEFI e TPM virtual;
- snapshot antes da instalação;
- snapshot antes dos scripts;
- rede disponível;
- teste offline separado;
- teste de primeira inicialização;
- teste com winget indisponível;
- teste com pacote Appx ausente;
- teste com PowerShell sem privilégios;
- teste de interrupção no meio do script.

Limitação: VM não substitui validação final de driver AMD/NVIDIA e BIOS no hardware real.

## 18. Critérios de aceitação

O projeto só está pronto quando:

- todos os arquivos obrigatórios existem;
- `autounattend.xml` é XML válido;
- não há automação destrutiva de disco;
- não há senha ou segredo;
- conta local e identidade estão documentadas;
- scripts são idempotentes;
- existe modo `-WhatIf`;
- existem logs;
- existe rollback;
- todos os IDs do winget foram verificados;
- pacotes essenciais são preservados;
- Defender, Firewall, SmartScreen, Store, winget, WebView2 e Windows Update permanecem funcionais;
- README contém instruções de criação do pendrive no Mac;
- README contém instruções do primeiro boot;
- README contém ordem de drivers;
- README contém testes pós-instalação;
- README contém limitações;
- documentação distingue suporte oficial e workaround;
- testes automatizados passam;
- checklist E2E está completo;
- não há TODO, placeholder ou pseudocódigo nos arquivos finais, exceto campos que obrigatoriamente exigem intervenção humana e estejam claramente marcados.

## 19. Comandos proibidos ou altamente restritos

Não usar sem justificativa explícita, confirmação humana e rollback:

```text
diskpart clean
Clear-Disk
Remove-Partition
Format-Volume
bcdedit
takeown em diretórios do sistema
icacls em diretórios do sistema
Disable-WindowsOptionalFeature em massa
Set-Service ... Disabled em massa
sc.exe delete
Remove-AppxPackage com curingas amplos
Remove-AppxProvisionedPackage sem allowlist exata
reg delete em chaves amplas
Remove-Item recursivo em Windows/System32
netsh advfirewall set allprofiles state off
Set-MpPreference -DisableRealtimeMonitoring
Add-MpPreference com exclusões amplas
irm ... | iex
iwr ... | iex
```

É sempre proibido:

- desativar Defender;
- desativar firewall;
- desativar Windows Update;
- remover Store;
- remover App Installer;
- remover WebView2;
- remover Windows Security;
- bypassar TPM;
- bypassar Secure Boot;
- apagar disco automaticamente;
- baixar executável de fonte não oficial;
- executar binário sem validação.

## 20. Forma de trabalho do Claude

Ao iniciar:

1. leia este arquivo inteiro;
2. inspecione o repositório;
3. crie uma lista curta de lacunas;
4. pesquise os pontos dependentes de versão;
5. escreva `docs/RESEARCH.md` e `docs/SOURCES.md`;
6. implemente em etapas pequenas;
7. valide após cada etapa;
8. nunca esconda falhas;
9. não altere requisitos críticos sem autorização;
10. entregue arquivos completos.

Durante o trabalho:

- faça alterações diretamente nos arquivos;
- mantenha escopo;
- não reescreva tudo sem necessidade;
- use funções compartilhadas;
- evite duplicação;
- atualize documentação junto com o código;
- execute testes;
- corrija erros encontrados;
- registre decisões em `docs/RESEARCH.md`;
- não declare “deve funcionar” quando não testou;
- diferencie “validado estaticamente”, “testado em VM” e “testado no hardware”.

Quando houver conflito:

1. segurança e não destruição;
2. documentação oficial;
3. preservação de atualizações e componentes essenciais;
4. reversibilidade;
5. privacidade;
6. conveniência;
7. estética.

## 21. Entrega final

A resposta final deve informar:

- arquivos criados;
- pesquisas realizadas;
- versão do Windows usada como alvo;
- o que foi oficialmente suportado;
- workarounds usados;
- o que permaneceu manual;
- testes executados e resultados;
- limitações;
- instrução exata para criar a mídia;
- instrução exata para instalar;
- instrução exata para rodar o pós-instalação;
- instrução exata para reverter.

Não omitir falhas. Não afirmar validação em Windows SIM, VM ou hardware se ela não ocorreu.

## 22. Primeiro comando recomendado

Ao receber este repositório, comece com:

```text
Leia integralmente o CLAUDE.md. Faça primeiro a pesquisa atual em fontes oficiais e crie docs/RESEARCH.md e docs/SOURCES.md. Depois implemente todos os artefatos do kit, execute as validações estáticas e testes disponíveis, corrija os erros e entregue o projeto E2E sem placeholders. Não automatize seleção, limpeza ou formatação de disco.
```
