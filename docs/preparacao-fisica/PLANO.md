# Preparação Física do Kendoca: Plano da Funcionalidade

> Documento de planejamento. O andamento de cada item fica em [ACOMPANHAMENTO.md](ACOMPANHAMENTO.md).
> Criado em 2026-12-19. Status geral: **F1 concluída** (MVP com telas), próxima etapa F2.

## 1. Objetivo

Acompanhar o treino de musculação e condicionamento que complementa o Kendo. O kendoca monta fichas de exercícios, marca sessões no calendário e as executa como checklist. O app sugere progressões voltadas às exigências do Kendo (explosão no fumikomi, ashisabaki, resistência de shiai, controle de punho e antebraço) e mostra a evolução ao longo do tempo.

Nome provisório no menu: **Preparação Física**. Código em `lib/treino/` e páginas em `lib/pages/treino_*.dart`, no mesmo padrão de `lib/tabata/`.

## 2. Princípios

1. **Funciona sem internet.** Tudo que é essencial (fichas, sessões, histórico, progressão) roda no aparelho. IA, SenpaiAI e wearables são extras.
2. **Sugestão explicada, decisão do kendoca.** Toda sugestão de progressão diz por que foi feita ("3 séries completas de 12 com esforço 7 → +2,5 kg") e precisa ser aceita.
3. **Regras antes de IA.** A progressão começa com regras fixas e testáveis. A IA entra para montar planos personalizados, nunca para alterar carga sem o kendoca ver.
4. **Específico para Kendo.** O catálogo, os focos e as regras consideram a assimetria do kamae (perna esquerda impulsiona), o risco de lesão no tendão de Aquiles e a agenda de keiko e shiai.
5. **Dados de saúde são sensíveis (LGPD).** Nada sai do aparelho sem consentimento explícito: IA, SenpaiAI e exportação pedem permissão.
6. **Não substitui profissional.** O app avisa que as sugestões não são prescrição e permite registrar dor e lesão, o que bloqueia a progressão do exercício afetado.

## 3. Funcionalidades

Cada item tem um código (R1 a R7) usado no acompanhamento. Os itens marcados **[sugestão]** são complementos propostos aqui, além do que foi pedido.

### R1. Cadastro de exercícios e fichas

Pedido: configurar exercício, repetições, séries e carga.

- **Catálogo de exercícios** com itens pré-cadastrados voltados ao Kendo, e o kendoca pode criar os seus.
  - Campos: nome, categoria (membros inferiores, core, ombro, antebraço e punho, pliometria, condicionamento, mobilidade e prevenção), tipo de medida (**repetições, tempo ou distância**: prancha é medida em segundos, sprint em metros), unilateral (sim/não), equipamento, instruções curtas e tags de foco (ashisabaki, velocidade, resistência, shiai, prevenção).
  - Exemplos para o catálogo inicial **[sugestão]**: agachamento búlgaro, elevação de panturrilha unilateral (excêntrica), saltos laterais, skipping, afundo lateral, levantamento terra romeno, farmer walk, rosca de punho e extensão de punho, pronação e supinação com martelo, suburi com suburito, remada, desenvolvimento, face pull, prancha e prancha lateral, pallof press, sprints curtos, corda.
- **Item da ficha**: exercício, séries, repetições (ou tempo/distância), carga em kg, **descanso entre séries** e **faixa alvo de repetições** (ex.: 8 a 12) **[sugestão]**. A faixa alvo alimenta a progressão (R3).
- **Ficha de treino** (ex.: "Treino A: pernas e explosão"): lista ordenada de itens, foco principal e origem (manual, modelo pronto ou IA).
- Duplicar ficha, reordenar itens e arquivar ficha antiga sem perder o histórico.

### R2. Sessões de treino com checklist

Pedido: marcar uma sessão com data e o sistema transformar a ficha em checklist.

- Agendar uma sessão escolhendo **ficha e data**. A lista vira um checklist **por série**, não só por exercício.
- Em cada série, o kendoca confirma ou ajusta as **repetições e a carga realizadas**. O planejado e o realizado ficam guardados separadamente, porque a progressão depende dessa diferença.
- **Esforço percebido (RPE 1 a 10)** por exercício ou pela sessão, e campo de observação **[sugestão]**.
- **Timer de descanso** que começa sozinho ao marcar uma série, reaproveitando os bipes de `lib/tabata/tabata_sound.dart` **[sugestão]**.
- Estados da sessão: planejada, em andamento, concluída, parcial, pulada. Sessões atrasadas aparecem destacadas.
- **Repetir semanalmente** (ex.: Treino A toda segunda e quinta) **[sugestão]**.
- **Agenda de Kendo** **[sugestão]**: marcar dias de keiko e datas de shiai. Isso evita perna pesada na véspera de keiko e ativa a redução de volume antes de competição (R3).
- Lembretes por notificação **[sugestão, fase posterior]**.

### R3. Sugestão de progressão

Pedido: sugerir progressão de carga, repetições e séries para melhorar velocidade e resistência.

A regra depende do **objetivo do item**. Velocidade e resistência pedem progressões diferentes:

| Objetivo do item | Faixa típica | Como progride | Quando progride |
|---|---|---|---|
| **Força** | 6 a 10 reps, 3 a 4 séries | Dupla progressão: sobe as reps até o topo da faixa e depois sobe a carga (+2,5 kg em membros superiores, +5 kg em inferiores) e volta ao início da faixa | Todas as séries no topo da faixa com RPE ≤ 8 |
| **Velocidade e potência** | 3 a 6 reps, sem chegar à falha, descanso de 2 a 3 min | Não aumenta reps. Aumenta pouco a carga ou a dificuldade (salto mais alto, variação mais difícil), mantendo a execução rápida | Kendoca marca a execução como "rápida/explosiva" em 2 sessões seguidas |
| **Resistência** | 12 a 20+ reps ou tempo | Ordem: +reps (até o teto) → +1 série (até 5) → −15 s de descanso (mínimo 30 s) → +carga | Todas as séries completas com RPE ≤ 8 |
| **Prevenção e mobilidade** | Conforme o exercício | Progressão lenta, priorizando o controle (ex.: excêntrica de panturrilha) | A cada 2 semanas sem dor registrada |

Regras gerais:

- **Falha**: errou a meta 2 sessões seguidas → mantém. 3 sessões → sugere reduzir a carga em 10%.
- **Semana leve (deload)** a cada 4 a 6 semanas: volume −40% **[sugestão]**.
- **Antes de shiai** (7 a 10 dias): reduz o volume em 40% a 50%, mantém a intensidade e não introduz exercício novo. Sem treino pesado de pernas nas 48 h antes de keiko forte ou shiai **[sugestão]**.
- **Dor registrada** no exercício → bloqueia a progressão dele e sugere procurar avaliação.
- Cada sugestão fica registrada com estado (pendente, aceita, recusada) e motivo, o que permite medir se as regras estão boas.

Os números da tabela são valores iniciais e devem ser revisados com um sensei ou preparador físico (ver seção 8).

### R4. Treino personalizado com IA

Pedido: montar um treino conforme a necessidade (ashisabaki, velocidade do golpe, resistência, shiai etc.) com ajuda de IA.

- **Perfil do kendoca** **[sugestão]**: graduação (kyu/dan), dias de keiko por semana, dias disponíveis para musculação, duração da sessão, equipamentos disponíveis (academia, halteres, só peso corporal), lesões e restrições, próximo shiai.
- **Focos**: ashisabaki, velocidade do datotsu, explosão do fumikomi, resistência de shiai, controle de punho e antebraço (tenouchi), prevenção de lesões (Aquiles, panturrilha, ombro, punho, lombar), postura e core.
- **Primeiro passo, sem IA**: modelos prontos por foco, montados a partir do catálogo. Funcionam sem internet e servem de reserva quando a IA não estiver disponível.
- **Com IA**: o kendoca descreve a necessidade ("quero chegar mais rápido no men e cansar menos no terceiro shiai"). A IA devolve uma ficha em **formato estruturado (JSON)** usando **apenas exercícios do catálogo**. O app valida, mostra para revisão e o kendoca aceita ou edita antes de salvar.
- **Arquitetura**: a chamada à IA passa por um **backend**: o Senpai-MS (D-007; contrato em [CONTRATO_SENPAI_MS.md](CONTRATO_SENPAI_MS.md)). **Nenhuma chave de API fica dentro do app**, porque um APK pode ser descompilado.
  - Recomendação: Claude API (`claude-opus-5-5`) com saída estruturada (`output_config.format`), validação do JSON no backend e no app, e um modelo de reserva configurado no servidor. O modelo e o custo ficam isolados no backend e podem ser trocados sem atualizar o app.
- Enviar o perfil para a IA exige consentimento. Mandar só o necessário: sem nome nem dados de identificação.

### R5. Evolução e resultados

Pedido: acompanhar a evolução do kendoca e o resultado dos treinos.

- **Por exercício**: carga máxima, melhor série, **1RM estimado** (fórmula de Epley) e volume (séries × reps × carga) ao longo do tempo.
- **Geral**: sessões concluídas por semana, **aderência** (concluídas / planejadas), sequência de semanas ativas, volume semanal por categoria, RPE médio.
- **Testes periódicos de desempenho** **[sugestão]**: alguns testes simples para medir o que importa no Kendo, repetidos a cada 4 a 8 semanas:
  - salto horizontal e salto vertical (explosão);
  - teste de agilidade lateral, como o hexágono ou o T-test (ashisabaki);
  - número de suburi em 1 minuto (resistência e velocidade);
  - prancha em segundos (core).
- Linha do tempo com sugestões aceitas e marcos (PR, shiai). Implementada na F3-B, junto com os testes (salto horizontal, salto vertical, hexágono, suburi em 1 minuto e prancha; o T-test ficou de fora, D-024).
- Gráficos com `fl_chart` (D-005). Implementado na F2-B: aba Painel e evolução por exercício.

### R6. Integração com smartwatch e gadgets

Pedido: se possível, conectar a gadgets como smartwatch para acompanhar o ritmo.

É possível, em duas etapas de complexidade diferente:

1. **Health Connect (Android)**: depois da sessão, o app lê a frequência cardíaca e as calorias do período e grava o treino. Funciona com relógios que sincronizam com o Health Connect (Galaxy Watch, Pixel Watch e, via apps parceiros, Garmin, Amazfit e outros). Pacote candidato: `health` (pub.dev). **Menor esforço, sem tempo real.**
2. **Frequência cardíaca ao vivo via Bluetooth LE**: conecta direto a cintas peitorais (Polar H10, Garmin HRM) e a relógios que transmitem no perfil padrão de frequência cardíaca (GATT 0x180D). Mostra zonas de FC durante o descanso e pode liberar a próxima série quando a FC baixar. Pacote candidato: `flutter_blue_plus`. **Esforço médio.**
3. App companheiro para Wear OS: **fora do escopo** por enquanto (projeto separado e custo alto).

Fica para depois do MVP, e a escolha depende de qual relógio o usuário tem (ver seção 9).

**Situação (2026-12-22):** a etapa 1 (Health Connect) está pronta no app (F5-A, D-033 a D-036): depois da sessão, o app lê a FC e as calorias ativas, guarda só o resumo e mostra o tempo em cada zona. A etapa 2 (BLE) espera o teste com o aparelho real.

### R7. Exportação e integração com o SenpaiAI

Pedido: exportar dados ou conectar com o SenpaiAI, que está em desenvolvimento.

- **Formato de troca versionado** (`schemaVersion`) definido desde o início. O mesmo JSON serve para backup, exportação e futura sincronização.
- **Exportar** para arquivo JSON (completo) e CSV (sessões e séries, para planilha), com compartilhamento pelo Android. **Importar** o JSON (backup e restauração ao trocar de celular).
- **Senpai-MS**: login com MFA (sessão por Bearer) e backup na nuvem do documento `senpai.treino` inteiro, com controle de versão e escolha do kendoca em caso de conflito (D-028, D-031). O Senpai-MS também é o backend da IA (R4). Proposta de implementação do lado de lá: [PROPOSTA_SENPAI_MS.md](PROPOSTA_SENPAI_MS.md).

### R8. Ler ficha impressa pela câmera

Pedido (2026-12-19): ao cadastrar um novo plano de treino, dar a opção de ler um plano impresso com a câmera do celular.

- **Onde entra**: ao criar uma ficha, três opções: **manual**, **a partir de modelo** e **ler ficha impressa**. A foto pode vir da câmera ou da galeria **[sugestão]**: ficha recebida por WhatsApp, print, foto tirada antes.
- **Etapas**: foto → extração do texto → identificação dos exercícios no catálogo → **tela de revisão obrigatória** → ficha salva com origem `foto`.
- **Extração**, duas formas que se complementam:
  - **A. Leitura no aparelho (OCR)**: reconhecimento de texto do Google ML Kit (pacote candidato `google_mlkit_text_recognition`) e um leitor de padrões comuns de academia ("Agachamento 4x10 40kg", "3 x 12", "desc. 60s"). Funciona sem internet, sem custo e a foto não sai do celular. É fraca com letra de mão, tabelas complexas e abreviações.
  - **B. Leitura com IA (visão)**: a foto vai para o backend de IA (o mesmo do R4), que devolve a ficha em JSON estruturado com os IDs do catálogo. Lê letra de mão, tabelas e abreviações ("RDL", "supino 4x8-10"), mas precisa de internet, do backend e de consentimento.
  - Recomendação: **A primeiro** (F3, funciona já) e **B depois** (F4, junto com a IA). As duas produzem o mesmo resultado intermediário, então a tela de revisão é uma só.
- **Identificação dos exercícios**: compara o nome lido com o catálogo, incluindo **sinônimos** (ex.: "stiff" e "RDL" para o terra romeno, "búlgaro" para o agachamento búlgaro). Para isso, o exercício ganha um campo de sinônimos numa migração do banco. Linha sem correspondência: o kendoca escolhe no catálogo ou cria um exercício personalizado na hora.
- **Tela de revisão**: mostra cada linha lida ao lado do texto original, com séries, alvo, carga e descanso editáveis, e destaca as linhas de baixa confiança. Nada é salvo sem confirmação. Campos que a ficha impressa não traz (objetivo, faixa alvo) recebem um valor padrão sugerido pela categoria do exercício.
- **Privacidade**: na forma A a foto não sai do aparelho. Na forma B, pede consentimento, e a foto não é guardada no servidor depois da leitura.
- **Câmera**: o projeto já usa o pacote `camera` (na SenpAI Camera). Para esta tela, `image_picker` é mais simples, porque abre a câmera ou a galeria do próprio sistema (decisão D-008).
- **Implementado na F3-C (forma A)**: além da câmera e da galeria, **colar texto** (ficha recebida como mensagem). O leitor entende séries × repetições, faixas, carga, descanso, tempo e distância, tabelas e **bi-set/tri-set** ("Bi-set:", "Tri-set", "conjugado", "A + B", rótulos A1/A2), que viram um grupo no item da ficha e mudam o descanso na sessão (D-026, D-027). A revisão segue para o editor da ficha, onde a ficha é salva.

## 4. Modelo de dados (rascunho)

```text
PerfilKendoca     graduacao?, diasKeiko[], diasKeikoForte[], diasTreino[], duracaoSessaoMin, equipamentos[], regioesSensiveis[], restricoes
                  (o próximo shiai vem dos eventos)
Exercicio         id, nome, categoria, tipoMedida(reps|tempo|distancia), unilateral, equipamento, instrucoes, focos[], personalizado, arquivado,
                  sinonimos[] (R8, banco versão 5)
FichaTreino       id, nome, foco?, origem(manual|modelo|ia|foto), arquivada, criadaEm, itens[]
ItemFicha         id, fichaId, exercicioId, ordem, objetivo(forca|velocidade|resistencia|prevencao),
                  series, alvo (reps, segundos ou metros, conforme o tipoMedida do exercício), faixaMin?, faixaMax?, cargaKg?, descansoS,
                  grupo? (bi-set/tri-set: itens seguidos com o mesmo grupo; banco versão 5)
Sessao            id, fichaId, data, status(planejada|andamento|concluida|parcial|pulada),
                  iniciadaEm?, concluidaEm?, rpeSessao?, observacao?, fcMedia?, fcMax?, fonteWearable?
RegistroSerie     id, sessaoId, itemFichaId, exercicioId, ordemItem, numero, objetivo,
                  alvoPlanejado, cargaPlanejadaKg?, descansoS        <- copiados da ficha ao agendar
                  alvoFeito?, cargaFeitaKg?, concluida, rpe?, rapida? <- preenchidos na execução
SugestaoProgressao id, fichaId?, itemFichaId?, exercicioId?, sessaoId?, eventoId?, tipo(reps|carga|series|descanso|reducaoCarga|variacao|deload|shiai),
                  de?, para? (séries, alvo, carga, descanso), motivo, regra, status(pendente|aceita|recusada|obsoleta), criadaEm, respondidaEm?
EventoKendo       id, tipo(keiko|shiai|exame|seminario), data, intensidade(leve|normal|forte), observacao?
RegistroDor       id, exercicioId?, regiao, intensidade(1-10), data, observacao
TesteDesempenho   id, tipo(saltoHorizontal|saltoVertical|hexagono|suburi1min|prancha), valor, data, observacao?
                  (a unidade e a direção vêm do tipo)
```

Ao agendar uma sessão, o planejado de cada série é **copiado** da ficha para o `RegistroSerie`. Assim, alterar a ficha depois não reescreve o histórico nem as sessões já agendadas. Implementado na F0 em `lib/treino/`. `SugestaoProgressao` e `RegistroDor` entraram na versão 2 do banco (F2-A); `PerfilKendoca`, `EventoKendo` e `SugestaoProgressao.eventoId`, na versão 3 (F3-A); `TesteDesempenho`, na versão 4 (F3-B); `Exercicio.sinonimos` e `ItemFicha.grupo`, na versão 5 (F3-C).

## 5. Arquitetura proposta

```text
lib/treino/
  modelos/          classes puras + toJson/fromJson (como tabata_config.dart)
  dados/            banco local (repositórios), catálogo inicial, export/import
  progressao/       motor de regras de progressão (Dart puro, 100% testado)
  evolucao/         cálculos de evolução e do painel (Dart puro)
  ia/               contrato da IA (pedido e validação da resposta) e serviço (sem chave no app)
  wearable/         adaptadores Health Connect / BLE (atrás de uma interface)
lib/senpai/                cliente do Senpai-MS: ambientes, HTTP, erros RFC 9457, conta com MFA, tarefas, backup na nuvem
lib/pages/treino/         telas
test/treino_*_test.dart   testes
```

- **Armazenamento**: `shared_preferences` (usado no Tabata) não serve para o histórico, que cresce com consultas por data e exercício. Recomendação: SQLite com **drift** (consultas tipadas, migrações versionadas, fácil de testar). Alternativa mais simples: `sqflite`. Decisão D-004.
- O motor de progressão é **Dart puro, sem Flutter**, para ser testado em detalhe e, se fizer sentido, reaproveitado no SenpaiAI.
- O padrão visual segue o resto do app: monocromático, cantos retos, AppBar com título em caixa alta e espaçamento entre letras.

## 6. Fases

| Fase | Entrega | Itens | Depende de |
|---|---|---|---|
| **F0: Fundação** | Decisões abertas resolvidas, banco local, modelos, catálogo inicial | base | respostas da seção 9 |
| **F1: MVP** | Fichas e exercícios, agendamento, sessão em checklist por série, timer de descanso, card no menu | R1, R2 | F0 |
| **F2: Evolução e progressão** | Motor de regras + tela de sugestões, gráficos por exercício, aderência, exportação/importação JSON e CSV | R3, R5, R7 (arquivo) | F1 |
| **F3: Treino por foco** | Perfil do kendoca, agenda de keiko/shiai, modelos prontos por foco, redução antes de shiai, testes de desempenho, leitura de ficha impressa no aparelho (OCR) | R4 (sem IA), R2, R3, R5, R8 (A) | F2 |
| **F4: IA e Senpai-MS** | F4-A (app): conta SenpAI, montar e ler ficha com IA, backup na nuvem. F4-B (Senpai-MS): autenticação móvel, domínio `preparacao`, IA por adaptador (Claude, Bedrock, Foundry). F4-C: metas do professor e compartilhamento | R4, R7, R8 (B) | aprovação no Senpai-MS |
| **F5: Wearables** | Health Connect (pós-sessão) e depois FC ao vivo via BLE | R6 | F1; aparelho para teste |

O MVP (F1) já é útil sozinho: substitui a ficha de papel e o caderno. A exportação entra cedo (F2) porque também é o backup dos dados.

## 7. Riscos

| Risco | Mitigação |
|---|---|
| Sugestão de progressão causar lesão | Regras conservadoras, sempre com aceite, bloqueio por dor registrada, aviso de que não é prescrição, revisão por profissional |
| Perda do histórico (celular trocado ou app desinstalado) | Exportação/importação em F2, e sincronização com o SenpaiAI em F4 |
| IA devolver exercício inexistente ou volume absurdo | Saída estruturada, só IDs do catálogo, limites validados no backend e no app, revisão obrigatória antes de salvar |
| Chave de API vazar pelo APK | IA só via backend, nunca chamada direta do app |
| SenpaiAI mudar de contrato durante o desenvolvimento | JSON versionado e um adaptador isolado em `lib/treino/ia` e na sincronização |
| Wearables com comportamento diferente por marca | Interface única, começando por Health Connect, e testes com o aparelho real do usuário |
| Leitura da foto errar exercício, série ou carga | Revisão obrigatória antes de salvar, linhas de baixa confiança destacadas, texto original visível ao lado |
| Escopo grande | Fases independentes. Cada fase entrega valor e é registrada no acompanhamento |

## 8. Validação de conteúdo

O catálogo de exercícios, as faixas de repetição e as regras de progressão devem ser revisados por um sensei ou preparador físico antes de ir para usuários além do próprio desenvolvedor. Os valores atuais são uma base inicial razoável, não uma prescrição.

## 9. Perguntas em aberto

1. ~~**SenpaiAI**: já existe API?~~ Respondida: o Senpai-MS (FastAPI, PostgreSQL, AWS na F12 e Azure por adaptadores) é o backend da IA e da nuvem (D-007).
2. ~~**Contas**~~ Respondida: login opcional com a conta do Senpai-MS, com MFA, em "Conta SenpAI" (D-028). O app continua funcionando sem conta.
3. **Smartwatch**: qual relógio ou cinta você usa? Isso decide entre Health Connect e BLE primeiro.
4. **Plataforma**: só Android, ou iOS também (afeta wearables: Apple Health em vez de Health Connect)?
5. **Usuários**: o app é para você, para um dojo (sensei acompanhando alunos) ou público? Acompanhamento pelo sensei muda bastante o modelo de dados.
6. **Unidades e idioma**: só kg e português?
7. **Revisão**: tem um sensei ou preparador físico que possa validar o catálogo e as regras (seção 8)?
8. **Fichas impressas (R8)**: as fichas que você quer ler costumam ser digitadas ou escritas à mão? Se tiver uma foto de exemplo, ela ajuda a testar o leitor.
