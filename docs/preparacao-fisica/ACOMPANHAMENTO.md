# Preparação Física do Kendoca: Acompanhamento

> Rastreamento da evolução da funcionalidade descrita em [PLANO.md](PLANO.md).
> Atualize este arquivo a cada entrega, decisão ou mudança de escopo (ver "Como atualizar" no fim).

**Fase atual:** F4-A concluída no app (conta SenpAI, IA e backup na nuvem, testados contra um servidor falso). Próximo: aprovar a proposta F4-B no Senpai-MS ([PROPOSTA_SENPAI_MS.md](PROPOSTA_SENPAI_MS.md)). Pendente também: T3.9 (foto real no aparelho). F5-A (Health Connect) pronta no app; falta testar com o relógio do usuário (T5.4, pergunta 3)
**Última atualização:** 2026-12-25

Legenda: 📋 planejado · 🔄 em andamento · ✅ concluído · ⏸️ bloqueado · ❌ cancelado

## 1. Situação por funcionalidade

| Código | Funcionalidade | Fase | Status | Observação |
|---|---|---|---|---|
| R1 | Cadastro de exercícios e fichas | F1 | ✅ | Catálogo com busca e filtro, exercício próprio, editor de ficha com itens reordenáveis |
| R2 | Sessões com checklist por série | F1 (agenda de Kendo em F3) | ✅ | F1: agenda, repetição semanal, checklist, descanso, RPE. F3-A: keiko semanal, shiai e eventos na Agenda |
| R3 | Sugestão de progressão | F2 (redução antes de shiai em F3) | ✅ | Regras, semana leve, bloqueio por dor e tela de sugestões (F2-A); semana de shiai e aviso de 48 h (F3-A). Valores iniciais precisam de revisão profissional |
| R4 | Treino personalizado por foco com IA | F3 (modelos) / F4 (IA) | 🔄 | Perfil e modelos prontos por foco feitos (F3-A). "Montar com IA" pronto no app (F4-A) e no Senpai-MS com o provedor `falso` (A3 + A4); falta o provedor real (A4b) e os limites (A5) |
| R5 | Evolução e resultados | F2 (testes de desempenho em F3) | ✅ | Painel e evolução por exercício (F2-B); testes de desempenho e linha do tempo (F3-B) |
| R6 | Smartwatch e gadgets | F5 | 🔄 | F5-A pronta: FC e calorias ativas do Health Connect depois da sessão, resumo e zonas na sessão, "Relógio e saúde". Falta testar com o aparelho real (pergunta 3) e decidir a F5-B (FC ao vivo por BLE) |
| R7 | Exportação e Senpai-MS | F2 (arquivo) / F4 (nuvem) | 🔄 | Arquivo pronto na F2-B. F4-A: login com MFA e backup na nuvem (documento inteiro com controle de versão) prontos no app e no Senpai-MS desde a A2 |
| R8 | Ler ficha impressa pela câmera | F3 (OCR no aparelho) / F4 (IA) | 🔄 | Forma A pronta (F3-C): câmera, galeria ou texto colado, leitor de padrões com bi-set/tri-set, sinônimos e revisão. Forma B ("Ler com IA") pronta no app (F4-A) e no Senpai-MS com o provedor `falso` (A3 + A4); falta o provedor real (A4b) |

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

- [x] T1.1 Card "Preparação Física" no menu (abas Agenda, Fichas, Exercícios)
- [x] T1.2 Tela do catálogo: listar, buscar sem acento, filtrar por categoria, detalhe, criar/editar exercício próprio, arquivar
- [x] T1.3 Tela de fichas: criar, editar, reordenar arrastando, duplicar, arquivar, excluir (só sem histórico)
- [x] T1.4 Editor de item: objetivo com valores iniciais, séries, alvo (reps/s/m), faixa (só repetições), carga, descanso
- [x] T1.5 Agendar sessão (ficha + data) e repetição semanal por dias da semana e número de semanas
- [x] T1.6 Agenda: atrasadas, hoje, próximas e histórico (últimas 30), com reagendar, pular e excluir
- [x] T1.7 Execução em checklist por série com planejado × realizado, ajuste por série e marcação "rápida" em velocidade
- [x] T1.8 Timer de descanso automático com bipes do Tabata, +15 s e pular; tela acesa durante a sessão
- [x] T1.9 RPE e observação ao finalizar; status automático concluída/parcial/pulada; sessão em andamento pode ser retomada
- [x] T1.10 Testes: `test/treino_execucao_test.dart` (timer, datas, valores iniciais, ações de sessão) e `test/treino_telas_test.dart` (criar ficha, agenda, executar sessão)
- [x] T1.11 Teste pelo usuário (no emulador), aprovado em 2026-12-20

### F2: Evolução e progressão (R3, R5, R7 arquivo)

Dividida em duas entregas: **F2-A** (T2.1 a T2.4, progressão e dor) e **F2-B** (T2.5 a T2.8, gráficos, painel e arquivo).

- [x] T2.1 Motor de regras de progressão (Dart puro) para força, velocidade, resistência e prevenção (`lib/treino/progressao/regras_progressao.dart`) (ac1ffd7)
- [x] T2.2 Regras de falha, semana leve (deload) e bloqueio por dor (ac1ffd7)
- [x] T2.3 Tela de sugestões: aceitar ou recusar, com o motivo explicado; aviso na Agenda e resumo ao finalizar a sessão (ac1ffd7)
- [x] T2.4 Registro de dor: tela própria, botão na sessão e no detalhe do exercício (ac1ffd7)
- [x] T2.4a Banco versão 2 (tabelas de sugestões e de dor, migração da v1) e testes (`test/treino_progressao_test.dart`, `test/treino_sugestoes_test.dart`, telas em `test/treino_telas_test.dart`) (ac1ffd7)
- [x] T2.5 Evolução por exercício: gráfico de 1RM estimado, carga máxima, volume e melhor série, recordes e últimas sessões (`lib/treino/evolucao/estatisticas.dart`, `evolucao_exercicio_page.dart`) (b70359f)
- [x] T2.6 Aba Painel: aderência (30 dias e total), semanas seguidas, RPE médio, sessões por semana, séries por categoria e exercícios com histórico (b70359f)
- [x] T2.7 Exportação: backup JSON (`formato: senpai.treino`, `schemaVersion: 1`) e planilha CSV, compartilhados pelo Android (`lib/treino/dados/backup.dart`, `exportacao_repositorio.dart`) (b70359f)
- [x] T2.8 Importação do backup: validação completa antes de gravar, resumo para confirmar e mesclagem pelo id (b70359f)
- [x] T2.9 Testes: `test/treino_evolucao_test.dart`, `test/treino_backup_test.dart` e painel em `test/treino_telas_test.dart` (b70359f)

### F3: Treino por foco (R4 sem IA, R2, R3, R5)

Dividida em três entregas: **F3-A** (T3.1 a T3.4), **F3-B** (T3.5 e a linha do tempo do R5) e **F3-C** (T3.6 a T3.8, ficha impressa).

- [x] T3.1 Perfil do kendoca: graduação, dias de keiko (e quais são fortes), dias de musculação, duração, equipamentos, regiões sensíveis e restrições (`perfil_page.dart`) (bc3edb4)
- [x] T3.2 Agenda de Kendo: keiko semanal do perfil e eventos (shiai, exame, keiko extra, seminário) na aba Agenda e em página própria (`eventos_page.dart`) (bc3edb4)
- [x] T3.3 Modelos prontos para os 7 focos, ajustados por equipamento e duração; "Nova ficha" com Manual ou A partir de modelo (`lib/treino/dados/modelos_prontos.dart`, `modelos_page.dart`) (bc3edb4)
- [x] T3.4 Semana de shiai (sugestão que reduz 50% das séries até a véspera, progressão suspensa na janela) e aviso de pernas pesadas a até 48 h de shiai ou keiko forte (`lib/treino/progressao/regras_kendo.dart`) (bc3edb4)
- [x] T3.4a Banco versão 3 (perfil, eventos, `eventoId` nas sugestões), perfil e eventos no backup, testes (`test/treino_kendo_test.dart` e telas) (bc3edb4)
- [x] T3.5 Testes de desempenho (salto horizontal, salto vertical, hexágono, suburi em 1 min, prancha): registro em bateria, seção no Painel com variação, lembrete a cada 6 semanas, página com gráfico, recorde e instruções (`lib/treino/evolucao/desempenho.dart`, `testes_page.dart`) (a04d111)
- [x] T3.5a Linha do tempo (pendência do R5): recordes, progressões aceitas, semanas leves e de shiai, shiai e exames, testes, dores e marcos de constância, por mês (`lib/treino/evolucao/linha_do_tempo.dart`, `linha_do_tempo_page.dart`) (a04d111)
- [x] T3.5b Banco versão 4 (testes), testes no backup e testes automatizados (`test/treino_desempenho_test.dart` e telas) (a04d111)
- [x] T3.6 Sinônimos nos exercícios (catálogo com sinônimos prontos, campo "Outros nomes" no formulário) e busca por nome aproximado no catálogo (`lib/treino/leitura/busca_exercicio.dart`)
- [x] T3.7 Ler ficha impressa no aparelho (R8-A): câmera, galeria ou texto colado; OCR com ML Kit (alfabeto latino); leitor de padrões ("4x10 40kg", "3x8-12", "desc. 1'30\"", tabelas em colunas ou em duas linhas) (`lib/treino/leitura/leitor_ficha.dart`, `leitor_texto.dart`)
- [x] T3.7a Bi-set e tri-set: lidos da ficha ("Bi-set:", "Tri-set", "conjugado", "superset", "A + B" na mesma linha, rótulos A1/A2), guardados no item da ficha, editáveis no editor (juntar/separar) e mostrados na sessão, sem descanso entre os exercícios do grupo
- [x] T3.8 Tela de revisão: texto original, exercício (parecidos, catálogo ou criar na hora), séries, alvo, carga e descanso editáveis, dúvidas em destaque, texto ignorado; continua no editor da ficha, onde ela é salva com origem `foto` (`ler_ficha_page.dart`)
- [x] T3.8a Banco versão 5 (sinônimos e grupo), regras do R8 para o ML Kit no release e testes (`test/treino_leitura_test.dart` e telas)
- [ ] T3.9 Testar no aparelho a leitura com foto de uma ficha real

### F4: IA e Senpai-MS (R4, R7, R8-B)

F4-A (app), F4-B (Senpai-MS, com aprovação lá pelo AGENTS.md de lá) e F4-C (metas do professor e compartilhamento, depois).

- [x] T4.1 Contrato v1 proposto ([CONTRATO_SENPAI_MS.md](CONTRATO_SENPAI_MS.md)) e proposta de issues/ADRs ([PROPOSTA_SENPAI_MS.md](PROPOSTA_SENPAI_MS.md)); cópia das rotas do OpenAPI e teste de conferência
- [ ] T4.2 Senpai-MS: implementar A1 a A5 da proposta (autenticação móvel, domínio `preparacao`, tarefas e fotos, IA por adaptador, limites)
  - [x] A1 autenticação móvel ([proposta](propostas/A1-autenticacao-movel.md), issue #1 deste repositório, ADR 0011): implementada no commits `5d5fc0d` e `8030717` da branch `feat/mobile-a1-autenticacao` do Senpai-MS, enviada ao GitHub. PR Senpai-MS #159, merge no `main` em `d987ecb`. Decisões: sessão com a mesma duração do navegador (A1b fica para depois); `credencial-ambigua` documentado só nas rotas de sessão e na ADR
  - [x] A2 consentimento pessoal e backup na nuvem ([proposta](propostas/A2-preparacao-consentimento-backup.md), issue #2 deste repositório, ADR 0012): implementada no commits `a9ed2d5` e `4d3f8be` da branch `feat/mobile-a2-preparacao` (sobre a da A1), enviada ao GitHub, com 469 testes do backend (100% de cobertura) e os do frontend. PR Senpai-MS #160, merge no `main` em `3280867`. Decisões: D1 tabela `consentimento` com dojo opcional; D2/D3 menor bloqueado (A2b fica para depois); D4 5 MB. No app, depois do merge: buscar o termo `preparacao-ia` em `GET /termos` em vez do texto local e marcar as rotas como `existente`
  - [x] A3 + A4 tarefas, fotos e IA por adaptador com o provedor `falso` ([proposta](propostas/A3-A4-tarefas-fotos-ia.md), issue #3 deste repositório, ADR 0013): commit `ebee3d8` da branch `feat/mobile-a3a4-ia` do Senpai-MS, com 490 testes do backend (100% de cobertura de linhas e ramos) e os do frontend. PR Senpai-MS #165, merge no `main` em `f11d8a3`. Decisões D1 a D6 (resultado na tarefa, provedor falso agora e `anthropic` na A4b, só tarefas de IA em `/me/tarefas`, IA desligada sem provedor, consentimento conferido de novo no trabalhador, `erro` em texto). No app: rotas marcadas como `existente`, `erro` da tarefa em texto e mensagens dos códigos novos
  - [x] A4b provedor real `anthropic` ([proposta](propostas/A4b-provedor-anthropic.md), issue #4 deste repositório, ADR 0013 decisão 9): commit `cabdfd2` da branch `feat/mobile-a4b-anthropic` do Senpai-MS (100% de cobertura de linhas e ramos e CI verde; sem mudança no OpenAPI). PR Senpai-MS #168, merge no `main` em `7717bd8`. Ajuste no PR #170 (merge `79c6ca2`): o SDK fica só no extra `[ia]` e no lockfile da imagem da API, fora do ambiente de testes (o `httpx2` dele trocava o cliente do `TestClient`); o provedor real roda fora do contêiner num ambiente separado (`.venv-ia`). Desligado por padrão. Depois: medição de custo com a API real (até US$ 2, aprovação própria)
- [x] T4.3 Tela "Montar com IA": consentimento, pedido e foco, progresso com cancelar, explicação e avisos, revisão no editor antes de salvar
- [x] T4.4 Conta SenpAI (servidor por ambiente, login com MFA, token no cofre do Android) e backup na nuvem com conflito
- [x] T4.5 "Ler com IA" (R8-B): foto em três passos, mesma tela de revisão
- [ ] T4.6 Senpai-MS: aprovar e registrar a trilha "SenpAI Mobile" no roadmap de lá
- [ ] T4.7 Teste de ponta a ponta do app com o Senpai-MS real (dev), depois em homologação

### F5: Wearables (R6)

- [x] T5.1 Interface única de wearable em `lib/treino/wearable` (`FonteWearable`; fonte falsa nos testes)
- [x] T5.2 Health Connect: permissões e leitura de FC e calorias da sessão (pacote `health` 14; resumo por sessão no banco v6, zonas por FC máxima, "Relógio e saúde", tela de privacidade aberta pelo Health Connect, backup e CSV)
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
| D-005 | 2026-12-20 | Gráficos com `fl_chart` (1.3) | Mais usada no Flutter, Dart puro sem código nativo, tem linha e barras | Aceita |
| D-006 | — | Wearable inicial: Health Connect ou BLE | Depende do aparelho do usuário | Aberta |
| D-007 | 2026-12-20 | Backend da IA e da nuvem: o Senpai-MS (`D:\Projetos\Senpai-MS`), como trilha nova aprovada lá. O app fala só com a API dele | Já tem identidade com MFA, fila, armazenamento, consentimento e plano de nuvem; evita um segundo servidor | Aceita |
| D-028 | 2026-12-20 | Contrato v1 com o Senpai-MS: convenções de lá (RFC 9457, `snake_case`, `Idempotency-Key`, tarefas com consulta), cliente identificado por `X-Senpai-Cliente: senpai-mobile` e sessão por `Authorization: Bearer` (mesma sessão opaca do site, MFA obrigatório; ativação do MFA pelo site). Token no Keystore (`flutter_secure_storage`); 401 apaga a credencial | Reaproveita a identidade de lá sem criar outro tipo de token | Aceita (lado do app) |
| D-029 | 2026-12-20 | Consentimento `preparacao-ia` antes do primeiro uso da IA (texto e versão do termo servidos pelo Senpai-MS em `GET /termos`, desde 2026-12-21; antes, termo local `preparacao-ia-v1`), registrado no servidor e revogável. Enviado: pedido, perfil de treino sem identificação (inclui restrições) e catálogo; na leitura, a foto. Não enviado: nome, histórico, dores, testes. A foto é apagada após a leitura | LGPD: dado de saúde, mínimo necessário | Aceita |
| D-030 | 2026-12-20 | Pronto para AWS ou Azure: o app só conhece o endereço base, por ambiente (dev, test, homologação, prod, iguais aos do Senpai-MS), via `--dart-define`; em dev e test o endereço é editável no app. HTTPS obrigatório em homologação e prod; `http://` só no build de depuração. Fotos por URL temporária (S3 ou Blob sem mudar o app). IA atrás de adaptador no servidor (Claude direto, Bedrock ou Foundry) | Trocar de nuvem não pode exigir nova versão do app | Aceita |
| D-031 | 2026-12-20 | Backup na nuvem = documento `senpai.treino` v1 inteiro com `If-Match`. Conflito (outro celular enviou depois): o kendoca escolhe substituir ou baixar antes. Baixar junta, nunca apaga (D-018). Sincronização registro a registro só se fizer falta | Simples, reaproveita o backup da F2-B | Aceita |
| D-032 | 2026-12-20 | Resposta da IA validada no app: no máximo 12 itens; exercício fora do catálogo ou valor fora dos limites sai com aviso; ausentes usam o padrão do objetivo; grupos normalizados. A ficha abre no editor (origem `ia`) e só é salva com confirmação. A leitura com IA cai na mesma revisão da F3-C | A IA nunca grava nada sozinha | Aceita |
| D-009 | 2026-12-19 | Repetição semanal cria todas as sessões de uma vez (dias da semana × número de semanas, até 12) | Simples e visível na agenda; regra de repetição sem fim fica para depois, se fizer falta | Aceita |
| D-010 | 2026-12-19 | Valores iniciais por objetivo: força 3×8 (8–12) 90 s; velocidade 4×5 (3–6) 150 s; resistência 3×15 (12–20) 45 s; prevenção 3×12 60 s | Ponto de partida editável, alinhado às regras do R3 | Aceita |
| D-011 | 2026-12-19 | Listas das telas observam o banco (streams do drift); acesso ao banco por `TreinoServicos`, trocado por banco em memória nos testes | Abas se atualizam sozinhas sem gerenciador de estado extra | Aceita |
| D-012 | 2026-12-20 | Aceitar uma sugestão muda o item da ficha e também as sessões ainda planejadas dessa ficha (inclusive o número de séries) | A repetição semanal agenda até 12 semanas de uma vez; sem isso, a progressão só apareceria semanas depois. Histórico e sessões em andamento não mudam | Aceita |
| D-013 | 2026-12-20 | Dor registrada em um exercício bloqueia a progressão dele por 14 dias desde o último registro. Dor sem exercício não bloqueia | Conservador e simples. Revisar com profissional | Aceita |
| D-014 | 2026-12-20 | Semana leve sugerida depois de 5 semanas seguidas com treino (contadas depois da última semana leve aceita, sem repetir em menos de 7 dias). Ao aceitar, as sessões planejadas dos próximos 7 dias ficam com 40% menos séries (mínimo 1), sem mudar a ficha | PLANO, R3 (4 a 6 semanas, −40%). Revisar com profissional | Aceita |
| D-015 | 2026-12-20 | As regras só contam sessões com o planejado igual ao atual do item; sessões em que o item não foi feito são ignoradas. Sem RPE por série, vale o RPE da sessão | Depois de uma mudança na ficha a contagem recomeça, o que evita sugerir duas vezes a mesma progressão | Aceita |
| D-016 | 2026-12-20 | Detalhes das regras: força e resistência sobem +1 repetição (ou direto ao menor realizado) até o topo da faixa; sem faixa, +10% no alvo; prevenção +1 repetição ou +10% e +1 kg no topo; velocidade +2,5 kg ou troca de variação; falha 3× reduz 10% da carga (arredondado a 0,5 kg) ou do alvo. Sugestão de um item que mudou antes da resposta vira "obsoleta" | Complementa o R3 onde o PLANO não define. Valores iniciais, para revisão profissional | Aceita |
| D-017 | 2026-12-20 | Volume semanal por categoria contado em séries feitas, não em kg. Volume em kg e 1RM estimado (Epley) só para exercícios medidos em repetições com carga. Aderência = feitas (concluídas ou parciais) ÷ sessões com data antes de hoje mais as de hoje já finalizadas | Séries valem para qualquer exercício (prancha, corda, saltos). Sessão de hoje ainda não feita não conta como falta | Aceita |
| D-018 | 2026-12-20 | Importação mescla pelo id: o registro com o mesmo id fica igual ao do backup (ficha com os itens dele, sessão com as séries dele) e nada que exista só no aparelho é apagado. Tudo é validado antes de gravar (tudo ou nada). Backup de versão de formato mais nova é recusado | Atende a troca de celular sem risco de apagar dados | Aceita |
| D-019 | 2026-12-20 | Backup exporta só exercícios criados pelo kendoca e os ids do catálogo arquivados. CSV com uma linha por série das sessões não planejadas, separador `;`, vírgula decimal, BOM UTF-8 e data dd/mm/aaaa | O catálogo vem com o app. O CSV abre direto no Excel em português | Aceita |
| D-020 | 2026-12-20 | Um perfil por aparelho, guardado como JSON numa linha do banco. Keiko semanal vem do perfil (calculado, não gravado); eventos avulsos são gravados | Simples para um usuário; o keiko recorrente não precisa de registros por dia | Aceita |
| D-021 | 2026-12-20 | Semana de shiai: de 1 a 10 dias antes do shiai, sugestão que corta 50% das séries (mínimo 1) das sessões planejadas até a véspera; na janela, progressão e semana leve ficam suspensas. Uma sugestão por shiai; shiai removido ou passado deixa a sugestão obsoleta | PLANO, R3 (redução de 40% a 50%, sem exercício novo). Escolhido o lado conservador. Revisar com profissional | Aceita |
| D-022 | 2026-12-20 | Aviso (sem mudança automática) para sessão com pernas pesadas no dia ou até 2 dias antes de shiai ou keiko forte. Pernas pesadas = membros inferiores ou pliometria com objetivo força ou velocidade. Shiai sempre conta como forte | PLANO, R3 (48 h). O kendoca decide se reagenda | Aceita |
| D-023 | 2026-12-20 | Modelos: exercícios por duração (30 min = 4, 45 = 5, 60 = 6, 90 = 7); sem o equipamento, troca por substituto ou retira; academia inclui halteres, elástico e caixa; perfil sem equipamento marcado não restringe. Backup ganhou `perfil` e `eventos` opcionais sem mudar o `schemaVersion` | Ficha pronta que cabe na sessão e no que o kendoca tem. Campos opcionais mantêm backups antigos válidos | Aceita |
| D-024 | 2026-12-20 | Testes fixos: salto horizontal (cm), salto vertical (cm), hexágono (s, menor é melhor), suburi em 1 min (reps) e prancha (s). Registro em bateria, tudo ou nada. Lembrete quando nunca feitos ou o último tem 6 semanas ou mais, exceto na janela de shiai. Variação mostrada como "x% melhor/pior". Fora por enquanto: T-test e testes criados pelo kendoca | Testes que só pedem fita, parede e cronômetro. PLANO pede 4 a 8 semanas | Aceita |
| D-025 | 2026-12-20 | Linha do tempo: recorde quando carga máxima, 1RM estimado ou melhor série supera todas as sessões anteriores (a primeira é referência; volume não conta). Entram sugestões aceitas, shiai, exame e seminário passados (keiko não), baterias de testes, dores e a 10ª, 25ª, 50ª, 100ª... sessão | Marcos que explicam a evolução sem poluir a lista | Aceita |
| D-008 | 2026-12-20 | Leitura de ficha impressa: OCR no aparelho (ML Kit, `google_mlkit_text_recognition`, modelo latino embutido) primeiro e IA depois; foto por `image_picker`, com a permissão de câmera pedida antes (o app já declara `CAMERA`). Também aceita texto colado. Custo medido no APK release: +12,4 MB por arquitetura (biblioteca nativa de 11 MB e 1,3 MB de modelos); o APK universal passou de 22,3 MB para 52,3 MB | Funciona sem internet e a foto não sai do aparelho. Alternativa, se o tamanho pesar: modelo pelo Google Play Services (APK cerca de 1 MB maior, modelo baixado uma vez) ou APK por arquitetura. Escolhido em 2026-12-20: manter o modelo embutido e instalar APK por arquitetura (`flutter build apk --release --split-per-abi`): arm64 com 34,4 MB, armeabi-v7a com 28,0 MB, x86_64 (emulador) com 36,4 MB | Aceita |
| D-026 | 2026-12-20 | Leitor de ficha: exercício aceito sem destaque com nota a partir de 0,8 (nome ou sinônimo; acentos, ordem das palavras, abreviações e erros de OCR considerados). Linha destacada quando: exercício não reconhecido ou empatado com outro, séries ou alvo ausentes (usa o padrão do objetivo sugerido pela categoria), valor fora dos limites (ignorado), valores lidos por colunas, unidade diferente da do exercício ou confiança do OCR abaixo de 0,7. Descanso sem unidade: até 10 é minuto, acima é segundo. Nada é salvo antes do editor da ficha | Revisão obrigatória com o que pode estar errado à vista | Aceita |
| D-027 | 2026-12-20 | Bi-set e tri-set: campo `grupo` no item da ficha; itens seguidos com o mesmo grupo são feitos juntos (2 ou 3; maior é partido, um só deixa de ser grupo). Na sessão, o descanso só começa depois do último exercício do grupo. Pedido do usuário ao aprovar a F3-C | Comum em fichas de academia; sem o campo, a informação se perderia na leitura | Aceita |
| D-033 | 2026-12-22 | Wearables por uma interface única (`FonteWearable`); a primeira fonte é o Health Connect, só leitura (FC e calorias ativas do período da sessão), sem gravar nada nele. A leitura é ligada por celular (preferência, fora do backup) e tentada ao finalizar a sessão; a sessão finalizada oferece "Buscar dados do relógio", porque o relógio costuma sincronizar depois | Maior número de relógios com o menor esforço; trocar ou somar fontes (BLE na F5-B) sem mudar as telas | Aceita |
| D-034 | 2026-12-22 | Do relógio, só o resumo por sessão fica guardado (FC média e máxima, calorias ativas, segundos em cada zona, FC de referência), sem as amostras. Vai no backup (arquivo e nuvem da Conta SenpAI, como os registros de dor) e no CSV; não vai para a IA | Dado de saúde: guardar o mínimo útil | Aceita |
| D-035 | 2026-12-22 | Zonas de FC por % da FC máxima (50, 60, 70, 80 e 90%), mais "abaixo da zona 1" para o descanso. A FC máxima fica no perfil; sem teste, a estimativa 220 − idade, marcada como estimada (a idade não é guardada). Uma amostra conta até a seguinte, no máximo 60 s | Simples e conhecido; o aviso deixa claro que não é orientação médica | Aceita |
| D-036 | 2026-12-22 | `minSdk` 26 (era 24, o padrão do Flutter) e `MainActivity` como `FlutterFragmentActivity`, exigidos pelo pacote `health`. O Android 7 deixa de ser atendido | Requisito do Health Connect no app | Aceita |
| D-037 | 2026-12-24 | SenpAI Camera (F08-08 do Senpai-MS, issue #231 de lá, M1 a M5): usuário e senha novos a cada transmissão, com Digest para todos; só o próprio aparelho publica; só vídeo, sem microfone; H.264 Baseline; RTSP só por TCP. O codificador é autenticado no ANNOUNCE, e a conexão dele segue valendo | O vídeo ficava aberto a qualquer aparelho do Wi-Fi, e o WebRTC do navegador não aceita quadros B nem AAC. A RootEncoder 2.4.3 repete no SETUP e no RECORD o Digest do ANNOUNCE, que ali já não confere | Aceita; usuário e senha revistos na D-038 |
| D-038 | 2026-12-25 | SenpAI Camera sem usuário e senha, a pedido do responsável (F08-08e do Senpai-MS, issue #244 de lá). Revê a D-037 só nisso: publicar continua restrito ao próprio aparelho, e uma conexão que não assiste nem transmite cai depois de 10 s parada | Digitar usuário e senha novos a cada transmissão era complicado demais no uso. Risco aceito: qualquer aparelho no mesmo Wi-Fi pode ver a câmera enquanto ela transmite; a tela avisa | Aceita |
| D-039 | 2026-12-25 | Conta SenpAI, Relógio e saúde, exportar (JSON e CSV) e importar saem do menu ⋮ da Preparação Física e vão para a tela Configurações do menu principal. O ⋮ fica com Perfil do kendoca, Agenda de Kendo e Registro de dor. A FC máxima continua na tela do relógio | São ajustes do aparelho e da conta, não do treino, e o cartão Configurações ainda não abria nada | Aceita |
| D-040 | 2026-12-25 | SenpAI Camera (F08-08 do Senpai-MS, M6): sair da tela pausa a transmissão (câmera e codificador param, o servidor continua na 8554), e voltar recomeça no mesmo servidor. A pausa é no `onStop`, não no `onPause`. Falha na volta encerra tudo | Sem isso a tela dizia "ativa" sem enviar imagem. Transmitir em segundo plano foi descartado: poderia filmar sem a pessoa perceber. Aceito: numa pausa longa o Android congela o app, e o cliente recebe tempo esgotado em vez de 503 | Aceita |
| D-041 | 2026-12-26 | SenpAI Camera (F08-08f do Senpai-MS, M7 a M9): com a conta aberta, o celular se anuncia como câmera. O lado Flutter, que guarda a sessão, fala com o servidor; a tela nativa só avisa o que mudou. O identificador é um UUID da instalação, fora do backup do Android | Dispensa digitar IP e porta no computador. O vídeo nunca depende do servidor. Restaurar o identificador em outro celular faria os dois aparecerem como a mesma câmera | Aceita |
| D-042 | 2026-12-26 | SenpAI Camera: o vídeo sai na posição em que o celular está ao dar Play (1280x720 deitado, 720x1280 em pé), e a posição fica travada até parar. O botão de girar adota a posição física. Parar também fecha a câmera | O vídeo saía sempre como se o celular estivesse deitado, e em pé a cena ficava tombada 90°. Acompanhar o sensor durante a luta cortaria o vídeo a cada movimento | Aceita |
## 4. Histórico de mudanças

| Data | Mudança |
|---|---|
| 2026-12-26 | SenpAI Camera: imagem tombada corrigida (D-042). Conferido no emulador, na tela e no vídeo recebido: em pé, deitado para os dois lados, câmeras traseira e frontal, e pausa. Conferido no celular real (Motorola Edge 50 Pro) pelo usuário: imagem correta |
| 2026-12-26 | SenpAI Camera na conta (M7 a M9, D-041): anúncio, situação na tela e nome do celular em Configurações. 11 testes Flutter novos (225 passam) e os 18 do `RtspServer` passam. No emulador, com servidor falso: a renovação de 15 s continua com a tela nativa por cima, e pausa, volta, troca de IP, parar e fechar são anunciados. Corrigido: aberto pelo instalador do APK, o app criava outra tela inicial por cima da câmera ao voltar pelo ícone. No celular real (Motorola Edge 50 Pro, Android 16, cabo USB) com o Senpai-MS local: renovação a cada 15 s com a câmera aberta, pausa, volta, bloqueio, troca de Wi-Fi, parar e fechar passaram. Corrigido no teste: sem Wi-Fi, o app anunciava o IP da rede móvel. Cópia das rotas atualizada para o `main` `753fe5f` (107 rotas) e `android/build/` no `.gitignore`. Teste 08h, informado pela trilha Senpai-MS: duas lutas com o celular real, 6 quedas, todas com volta sozinha, e os 35 anúncios aceitos |
| 2026-12-25 | SenpAI Camera: pausa e volta da câmera (M6, D-040). 18 testes unitários passam (3 novos). No celular real (Motorola Edge 50 Pro, Android 16), a versão anterior continuava "ativa" sem enviar imagem, nem depois de voltar ao app. Agora a imagem reaparece cerca de 1,5 s depois da volta, no mesmo endereço, com pausa de 5 s ou de 1 min; na de 1 min, o 503 virou tempo esgotado (com a tela bloqueada, já em poucos segundos). Sair e voltar 5 vezes, barra de notificações, girar, lanterna, parar e fechar também passaram. Câmera bloqueada e permissão retirada foram testadas só no emulador. Bloquear e desbloquear a tela também passou: 1,6 s entre a volta do app e o vídeo |
| 2026-12-25 | Tela Configurações (`lib/pages/configuracoes_page.dart`) criada e aberta pelo menu principal, com os itens de conta, relógio e backup (D-039). Ordem do menu principal: Preparação Física, Timer de Treino, SenpAI Camera e Configurações. 4 testes novos |
| 2026-12-25 | SenpAI Camera sem usuário e senha (D-038): Digest e credenciais retirados do `RtspServer.kt`, endereço `rtsp://IP:8554/live` e aviso na tela. 15 testes unitários passam. Teste no celular real (Motorola Edge 50 Pro, Android 16) concluído com sucesso pelo usuário |
| 2026-12-24 | SenpAI Camera ajustada para a F08-08 do Senpai-MS (D-037): servidor RTSP separado em `RtspServer.kt`, com 17 testes unitários; permissão do microfone retirada do app; SDP provisório (`a=rtrmap`) removido, com 503 até o ANNOUNCE; endereço completo na tela, com o IP lido a cada início e cópia sensível. Validado no emulador (Android 17) com `ffprobe`, VLC 3.0.21 e MediaMTX 1.23.0: Constrained Baseline, sem quadros B e sem áudio; 401 sem senha ou com a senha anterior, 403 para ANNOUNCE de fora do loopback, 461 para UDP. **Falta o teste no celular real.** O retrato das rotas não mudou: espera o merge da F08-08b |
| 2026-12-23 | Build no Windows, correção do registro de 2026-12-22: quem deixa as pastas somente leitura é a sincronização do Google Drive em `D:\Projetos`, não o AGP. O erro voltou em `packageDebugResources` (`AccessDeniedException`). Com o Drive pausado, a marcação parou; sem o atributo nas pastas de `build`, duas builds de debug seguidas e a tarefa `packageDebugResources` forçada passaram. Pendente: tirar o projeto do Drive, senão o erro pode voltar |
| 2026-12-22 | Build no Windows: a mesclagem de assets do AGP 9.1 deixava as pastas de `build/app/intermediates/assets` somente leitura, e a build seguinte falhava em `cleanMergeDebugAssets` ("Unable to delete directory"). O `android/app/build.gradle.kts` tira esse atributo antes das tarefas de assets; três builds seguidas e o `flutter run` no emulador passaram |
| 2026-12-22 | A4b ajustada no Senpai-MS (PR #170, merge `79c6ca2`) a pedido da revisão de arquitetura: SDK da Anthropic fora do ambiente de testes e do lockfile do CI, só na imagem da API; o `.venv-baseline` compartilhado voltou ao que era (os 6 pacotes instalados sem aprovação foram removidos) e o provedor real usa o `.venv-ia`. Nenhuma chamada à API real |
| 2026-12-22 | A4b no `main` do Senpai-MS (PR #168, merge `7717bd8`): provedor `anthropic` pronto, desligado por padrão. Falta a medição de custo com a API real (até US$ 2, aprovação própria) e a decisão sobre nomear a Anthropic no termo `preparacao-ia` |
| 2026-12-22 | Proposta A4b (provedor real `anthropic` no Senpai-MS) aprovada com as recomendações: SDK `anthropic` como extra opcional, `claude-opus-5-5` com esforço `medium`, fallback em caso de recusa, teto global de 30 tarefas de IA por dia até a A5 e medição de custo de até US$ 2 depois dos testes. Issue #4. O app não muda |
| 2026-12-22 | A3 + A4 no `main` do Senpai-MS (PR #165, merge `f11d8a3`). App ajustado: tarefas, fotos, gerar e ler ficha marcadas como `existente` (o uso da IA continua proposta); retrato das rotas atualizado para `f11d8a3` (92 rotas); `erro` da tarefa aceito em texto (D6), com o objeto antigo ainda aceito; mensagens para `foto-indisponivel`, `foto-nao-enviada`, `objeto-divergente` e `tentativas-esgotadas`; CONTRATO seções 4 a 6 atualizadas |
| 2026-12-22 | F5-A (R6) feita no app com as recomendações aprovadas: interface `FonteWearable`, Health Connect (pacote `health` 14, só leitura de FC e calorias ativas), resumo por sessão (banco v6, tabela `resumos_fc`), zonas pela FC máxima do perfil, tela "Relógio e saúde" e de privacidade, resumo na sessão finalizada, backup e CSV. `minSdk` 26. Decisões D-033 a D-036. 209 testes passam (falha só o `widget_test.dart`) e o APK de depuração compila. Falta o teste com o relógio real (T5.4) |
| 2026-12-19 | Criados PLANO.md e ACOMPANHAMENTO.md com requisitos R1 a R7, fases F0 a F5 e decisões D-001 a D-003 |
| 2026-12-19 | F0 concluída: drift adicionado, modelos, banco versão 1, repositórios, catálogo inicial e 27 testes. Modelo de dados ajustado (`alvo` único no item; planejado copiado para o registro de série) |
| 2026-12-19 | Incluído R8 (ler ficha impressa pela câmera) nas fases F3 e F4, com tarefas T3.6 a T3.8 e T4.5 e decisão D-008 |
| 2026-12-19 | F1 concluída: telas do módulo (`lib/pages/treino/`), card no menu, ações de sessão no repositório e 13 testes novos. Falta o teste no aparelho (T1.11) |
| 2026-12-20 | T1.11 aprovado pelo usuário no emulador. F2 dividida em F2-A e F2-B |
| 2026-12-20 | F2-A concluída: motor de regras, sugestões (gerar, aceitar, recusar), semana leve, registro de dor, banco versão 2 e 42 testes novos. Decisões D-012 a D-016 |
| 2026-12-20 | F2-B aprovada pelo usuário; F3 dividida em F3-A, F3-B e F3-C |
| 2026-12-20 | Distribuição por APK por arquitetura (D-008); comando no README |
| 2026-12-22 | Proposta A3 + A4 (tarefas, fotos e IA por adaptador com provedor `falso`, sem custo) em `propostas/A3-A4-tarefas-fotos-ia.md`, aguardando aprovação; seis decisões em aberto (D1 a D6). Teste de ponta a ponta da A1/A2 adiado |
| 2026-12-21 | App ajustado à A1 e à A2: o termo da IA vem de `GET /termos` (sai o texto local e a versão `preparacao-ia-v1`); autorizar usa a versão do servidor; termo novo exige autorizar de novo; "Retirar" revoga todas as versões; rotas de identidade, consentimento e backup marcadas como `existente`; retrato das rotas do Senpai-MS atualizado para o `main` em `3280867` (86 rotas). Issues #1 e #2 fechadas. 190 testes passam (falha só o `widget_test.dart`, que já falhava) |
| 2026-12-21 | A1 e A2 no `main` do Senpai-MS: PR #159 (merge `d987ecb`) e PR #160 (merge `3280867`), com os 5 checks do CI verdes; a A2 recebeu antes um merge do `main` para resolver um conflito no BACKLOG (linha #144). Próximo no app: termo `preparacao-ia` vindo de `GET /termos`, rotas A1 e A2 marcadas como `existente` e o retrato do contrato atualizado |
| 2026-12-21 | Issues da trilha criadas neste repositório (`Senpai_Mobile_Android`): #1 (A1) e #2 (A2). Os "#158" e "#159" usados antes não eram desta trilha (#158 é um PR do Senpai-MS); as referências foram corrigidas nas branches do Senpai-MS (commits `8030717` e `4d3f8be`, enviados) e aqui |
| 2026-12-21 | A2 aprovada com as recomendações e implementada no Senpai-MS (issue #2 deste repositório, ADR 0012, commits `a9ed2d5` e `4d3f8be` na branch `feat/mobile-a2-preparacao`, enviada). A branch da A1 foi corrigida: o commit tinha ido para a `f07-07c-painel` local por engano e foi aplicado de novo como `5d5fc0d` na `feat/mobile-a1-autenticacao`, também enviada |
| 2026-12-21 | Proposta A2 (consentimento pessoal e backup na nuvem no Senpai-MS) escrita; nada alterado lá |
| 2026-12-21 | A1 aprovada e implementada no Senpai-MS (issue #1 deste repositório, ADR 0011, commit `d2511f6` na branch `feat/mobile-a1-autenticacao`, sem push); inclui, com aprovação à parte, o texto de `credencial-ambigua` nos dicionários do frontend e o CHANGELOG |
| 2026-12-21 | Proposta A1 (autenticação móvel no Senpai-MS) escrita no formato do AGENTS.md de lá, com diff sobre o commit `c79f2e4`; nada alterado no Senpai-MS |
| 2026-12-20 | F4 replanejada com o Senpai-MS como servidor e preparada para AWS/Azure; dividida em F4-A (app), F4-B (Senpai-MS) e F4-C. F4-A concluída: `lib/senpai/` (configuração, cliente, erros, conta com MFA, tarefas, backup na nuvem), `lib/treino/ia/` (contrato e serviço), telas Conta SenpAI, Montar com IA e Ler com IA; pacotes `http`, `flutter_secure_storage` e `crypto`; 26 testes novos com servidor falso. Decisões D-007 (aceita) e D-028 a D-032. Perguntas 1 e 2 do PLANO respondidas |
| 2026-12-20 | F3-C concluída: leitura de ficha impressa (câmera, galeria ou texto), sinônimos, busca aproximada, bi-set/tri-set, banco versão 5 e 19 testes novos. Decisões D-008 (aceita), D-026 e D-027 |
| 2026-12-20 | F3-B concluída: testes de desempenho, linha do tempo, banco versão 4 e 11 testes novos. Decisões D-024 e D-025 |
| 2026-12-20 | F3-A concluída: perfil, agenda de Kendo, 7 modelos prontos, semana de shiai, aviso de 48 h, banco versão 3 e 19 testes novos. Decisões D-020 a D-023 |
| 2026-12-20 | F2-B concluída: aba Painel, evolução por exercício, backup JSON, planilha CSV e importação; pacotes `fl_chart`, `share_plus`, `path_provider` e `file_picker`; 16 testes novos. Decisões D-005 e D-017 a D-019. "Registro de dor" foi para o menu ⋮ junto com exportar e importar. Linha do tempo com sugestões aceitas e marcos (R5) fica para a F3 |

## Como atualizar

1. Ao começar uma tarefa, mude a funcionalidade dela para 🔄 na seção 1 e atualize "Fase atual".
2. Ao concluir, marque `[x]` na tarefa e cite o commit ou PR ao lado, por exemplo: `- [x] T1.2 ... (b9a2cd8)`.
3. Toda decisão nova ou alterada vira uma linha na seção 3. Uma decisão revertida não é apagada: muda para "Substituída por D-xxx".
4. Mudança de escopo (item novo, removido ou adiado) vira uma linha no histórico da seção 4, e o PLANO.md é ajustado.
5. Atualize "Última atualização" no topo.
