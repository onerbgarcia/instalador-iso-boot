# PRIVACY.md — O que este kit muda, e o que não muda

Fontes completas em `docs/SOURCES.md` (S19-S22). Decisões técnicas em `docs/RESEARCH.md` seção 3.

## O que é reduzido (perfil `safe`, aplicado por `privacy.ps1`)

| Ajuste | Escopo | Tipo de controle |
|---|---|---|
| Dados de diagnóstico reduzidos ao mínimo obrigatório | Máquina | Group Policy documentada |
| Bloqueio de logs de diagnóstico adicionais | Máquina | Group Policy documentada |
| Nome do dispositivo fora da telemetria | Máquina | Group Policy documentada |
| "Recomendações e ofertas" / experiências sob medida desligadas | Máquina | Group Policy documentada |
| Apps sugeridos/patrocinados ("Windows Consumer Experiences") desligados | Máquina | Group Policy documentada |
| Advertising ID desligado | Usuário | Registro documentado (Suporte Microsoft) |
| Histórico de Atividades (linha do tempo) e upload desligados | Máquina | Group Policy documentada |
| Reconhecimento de fala online / personalização de digitação e escrita desligados | Máquina | Group Policy documentada |
| Resultados web/Bing na pesquisa do menu Iniciar removidos | Máquina | Group Policy documentada |
| Sugestões de apps no Start, dicas na tela de bloqueio, conteúdo sugerido em Configurações | Usuário | Registro conhecido, não publicado em uma única página oficial com esses nomes exatos |

## O que só é reduzido no perfil `minimal`

- **Localização em nível de sistema** desligada para todos os apps/serviços (pode afetar detecção automática de fuso horário e apps de clima/mapas — por isso fica fora do `safe`).
- **Widgets** desligados (Group Policy `AllowNewsAndInterests`).
- **App Copilot** removido (ver `docs/RESEARCH.md` seção 4).
- **OneDrive** removido — mas somente com a flag explícita `-RemoveOneDrive` em `debloat.ps1` (nunca automático, mesmo no perfil `minimal`).

## O que NÃO é prometido nem tentado

- **"Zero telemetria" não existe no Windows 11 Pro.** O nível "Required" de dados de diagnóstico não pode ser desligado por completo em edições fora de Enterprise/Education — isso é documentado oficialmente pela Microsoft (`docs/SOURCES.md` S19).
- Desligar o Advertising ID **não reduz a quantidade de anúncios exibidos**, apenas a personalização entre apps — a própria Microsoft não promete isso, e este projeto também não.
- Este kit **não** bloqueia domínios da Microsoft via `hosts`, **não** cria regras de firewall genéricas contra a Microsoft, e **não** desativa serviços em massa — todos proibidos pelo `CLAUDE.md` seção 8.
- Telemetria de segurança do Microsoft Defender (necessária para proteção baseada em nuvem/SmartScreen) e metadados do Windows Update não são bloqueados.

## Formato de cada ajuste em `config/privacy.json`

Cada entrada documenta: `id`, `description`, `source` (referência em `docs/SOURCES.md`), `controlType` (`GroupPolicy` | `CSP` | `RegistryDocumented` | `RegistryUndocumented` | `SettingsUIOnly` | `cannotFullyDisableOnPro`), `scope` (`Machine`/`User`), caminho e nome de valor de registro, valor desejado, e em quais perfis se aplica. O **estado anterior real** de cada chave é capturado em tempo de execução por `privacy.ps1` e salvo em `C:\OnerbSetup\State\Privacy.json` antes de qualquer alteração — não é um valor hardcoded, pois o estado de fábrica pode variar entre builds.

## Rollback

`rollback.ps1` restaura cada chave ao valor anterior exato (ou remove o valor se ele não existia antes da alteração). Ver `docs/ROLLBACK.md`.
