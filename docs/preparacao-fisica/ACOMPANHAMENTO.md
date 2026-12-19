# Preparação Física do Kendoca: Acompanhamento

> Rastreamento da evolução da funcionalidade descrita em [PLANO.md](PLANO.md).
> Atualize este arquivo a cada entrega, decisão ou mudança de escopo (ver "Como atualizar" no fim).

**Fase atual:** F0 concluída (base técnica). Próxima: F1, MVP com as telas de fichas e sessões
**Última atualização:** 2026-12-19

Legenda: 📋 planejado · 🔄 em andamento · ✅ concluído · ⏸️ bloqueado · ❌ cancelado

## 1. Situação por funcionalidade

| Código | Funcionalidade | Fase | Status | Observação |
|---|---|---|---|---|
| R1 | Cadastro de exercícios e fichas | F1 | 🔄 | Modelos, banco e repositórios prontos (F0); faltam as telas |
| R2 | Sessões com checklist por série | F1 (agenda de Kendo em F3) | 🔄 | Agendamento com cópia do planejado pronto (F0); faltam as telas |
| R3 | Sugestão de progressão | F2 (redução antes de shiai em F3) | 📋 | Valores iniciais precisam de revisão profissional |
| R4 | Treino personalizado por foco com IA | F3 (modelos) / F4 (IA) | ⏸️ | IA depende de um backend (pergunta 1) |
| R5 | Evolução e resultados | F2 (testes de desempenho em F3) | 📋 | |
| R6 | Smartwatch e gadgets | F5 | ⏸️ | Depende de saber o aparelho (pergunta 3) |
| R7 | Exportação e SenpaiAI | F2 (arquivo) / F4 (sincronização) | ⏸️ | Sincronização depende do SenpaiAI (perguntas 1 e 2). Modelos já têm toJson/fromJson |
| R8 | Ler ficha impressa pela câmera | F3 (OCR no aparelho) / F4 (IA) | 📋 | Incluído em 2026-12-19 |

## 2. Tarefas por fase

### F0: Fundação

- [x] T0.1 Levantar requisitos e complementos (PLANO.md, seção 3)
- [x] T0.2 Definir princípios, fases, riscos e modelo de dados inicial
- [ ] T0.3 Responder as perguntas em aberto (PLANO.md, seção 9). Não bloqueia a F1: seguimos com só Android, um usuário, dados locais, kg e português
- [x] T0.4 Decidir o armazenamento local (D-004: drift)
- [x] T0.5 Criar `lib/treino/modelos` com toJson/fromJson, validação e testes (`test/treino_modelos_test.dart`)
- [x] T0.6 Criar o banco local (`lib/treino/dados/banco.dart`, esquema versão 1) e os repositórios de exercício, ficha e sessão (`test/treino_banco_test.dart`)
- [x] T0.7 Montar o catálogo inicial: 23 exercícios em 7 categorias (`lib/treino/dados/catalogo_inicial.dart`), pendente de revisão profissional

### F1: MVP (R1, R2)

- [ ] T1.1 Card "Preparação Física" no menu
- [ ] T1.2 Tela do catálogo: listar, buscar, filtrar por categoria, criar exercício próprio
- [ ] T1.3 Tela de fichas: criar, editar, reordenar, duplicar, arquivar
- [ ] T1.4 Editor de item: séries, reps/tempo/distância, carga, descanso, faixa alvo, objetivo
- [ ] T1.5 Agendar sessão (ficha + data) e repetição semanal
- [ ] T1.6 Lista de sessões: próximas, atrasadas, histórico
- [ ] T1.7 Execução em checklist por série com planejado × realizado
- [ ] T1.8 Timer de descanso automático com bipes do Tabata
- [ ] T1.9 RPE e observação na sessão; estados concluída/parcial/pulada
- [ ] T1.10 Testes de modelo, repositório e telas principais

### F2: Evolução e progressão (R3, R5, R7 arquivo)

- [ ] T2.1 Motor de regras de progressão (Dart puro) para força, velocidade, resistência e prevenção
- [ ] T2.2 Regras de falha, deload e bloqueio por dor
- [ ] T2.3 Tela de sugestões: aceitar ou recusar, com o motivo explicado
- [ ] T2.4 Registro de dor e lesão
- [ ] T2.5 Gráficos por exercício: carga, 1RM estimado, volume
- [ ] T2.6 Painel geral: aderência, sessões por semana, volume por categoria
- [ ] T2.7 Exportação JSON (com `schemaVersion`) e CSV, compartilhamento
- [ ] T2.8 Importação do JSON (restauração de backup)

### F3: Treino por foco (R4 sem IA, R2, R3, R5)

- [ ] T3.1 Perfil do kendoca
- [ ] T3.2 Agenda de keiko, shiai e exame
- [ ] T3.3 Modelos prontos por foco (ashisabaki, velocidade, resistência, shiai, prevenção)
- [ ] T3.4 Redução de volume antes de shiai e proteção da véspera de keiko
- [ ] T3.5 Testes de desempenho periódicos e gráfico de evolução
- [ ] T3.6 Campo de sinônimos nos exercícios (migração do banco) e busca por nome aproximado
- [ ] T3.7 Ler ficha impressa no aparelho (R8-A): foto pela câmera ou galeria, OCR, leitor de padrões ("4x10 40kg")
- [ ] T3.8 Tela de revisão da ficha lida, com texto original, linhas de baixa confiança e escolha de exercício

### F4: IA e SenpaiAI (R4, R7)

- [ ] T4.1 Combinar o contrato da API com o time do SenpaiAI
- [ ] T4.2 Endpoint de geração de ficha no backend (saída estruturada, validação, modelo de reserva)
- [ ] T4.3 Tela "Montar treino com IA" com consentimento, revisão e edição antes de salvar
- [ ] T4.4 Sincronização com o SenpaiAI (autenticação, envio e recebimento, conflitos)
- [ ] T4.5 Ler ficha impressa com IA (R8-B): envio da foto ao backend com consentimento, mesma tela de revisão

### F5: Wearables (R6)

- [ ] T5.1 Interface única de wearable em `lib/treino/wearable`
- [ ] T5.2 Health Connect: permissões e leitura de FC e calorias da sessão
- [ ] T5.3 FC ao vivo via BLE (perfil 0x180D): zonas durante o descanso
- [ ] T5.4 Testes com o aparelho real do usuário

## 3. Decisões

| ID | Data | Decisão | Motivo | Status |
|---|---|---|---|---|
| D-001 | 2026-12-19 | Funciona sem internet: dados no aparelho, recursos online opcionais | Uso na academia sem sinal; privacidade dos dados de saúde | Aceita |
| D-002 | 2026-12-19 | A IA é chamada só por um backend, nunca direto do app | Uma chave dentro do APK pode ser extraída; permite trocar modelo e controlar custo no servidor | Aceita |
| D-003 | 2026-12-19 | Progressão por regras fixas antes de qualquer IA, sempre com aceite do kendoca | Previsível, testável e explicável; reduz risco de lesão | Aceita |
| D-004 | 2026-12-19 | Armazenamento local com drift (SQLite); código gerado (`banco.g.dart`) versionado no git | Consultas tipadas e migrações versionadas; `shared_preferences` não atende o histórico | Aceita |
| D-004a | 2026-12-19 | Ao agendar, o planejado de cada série é copiado da ficha para a sessão | Editar a ficha não pode reescrever o histórico nem sessões já agendadas | Aceita |
| D-004b | 2026-12-19 | Ficha com sessões não é excluída, só arquivada; exercícios do catálogo só podem ser arquivados | Preservar o histórico; ids do catálogo são fixos e referenciados por fichas e pela IA | Aceita |
| D-005 | — | Biblioteca de gráficos | Escolher na F2 | Aberta |
| D-006 | — | Wearable inicial: Health Connect ou BLE | Depende do aparelho do usuário | Aberta |
| D-007 | — | Backend da IA: SenpaiAI ou serviço separado | Depende do estágio do SenpaiAI | Aberta |
| D-008 | — | Leitura de ficha impressa: OCR no aparelho (ML Kit) primeiro e IA depois; foto por `image_picker` | Recomendação no PLANO, R8. Confirmar ao iniciar a F3 | Aberta |

## 4. Histórico de mudanças

| Data | Mudança |
|---|---|
| 2026-12-19 | Criados PLANO.md e ACOMPANHAMENTO.md com requisitos R1 a R7, fases F0 a F5 e decisões D-001 a D-003 |
| 2026-12-19 | F0 concluída: drift adicionado, modelos, banco versão 1, repositórios, catálogo inicial e 27 testes. Modelo de dados ajustado (`alvo` único no item; planejado copiado para o registro de série) |
| 2026-12-19 | Incluído R8 (ler ficha impressa pela câmera) nas fases F3 e F4, com tarefas T3.6 a T3.8 e T4.5 e decisão D-008 |

## Como atualizar

1. Ao começar uma tarefa, mude a funcionalidade dela para 🔄 na seção 1 e atualize "Fase atual".
2. Ao concluir, marque `[x]` na tarefa e cite o commit ou PR ao lado, por exemplo: `- [x] T1.2 ... (b9a2cd8)`.
3. Toda decisão nova ou alterada vira uma linha na seção 3. Uma decisão revertida não é apagada: muda para "Substituída por D-xxx".
4. Mudança de escopo (item novo, removido ou adiado) vira uma linha no histórico da seção 4, e o PLANO.md é ajustado.
5. Atualize "Última atualização" no topo.
