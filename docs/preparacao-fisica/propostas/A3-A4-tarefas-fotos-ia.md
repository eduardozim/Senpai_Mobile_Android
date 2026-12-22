# Proposta A3 + A4: tarefas, fotos e IA por adaptador (provedor `falso`)

> **Situação:** aprovada com as recomendações D1 a D6 (2026-12-22); issue #3; implementada no Senpai-MS (commit `ebee3d8`, ADR 0013 de lá), PR #165, merge no `main` em `f11d8a3`.
> Formato do AGENTS.md de lá: issue, objetivo, arquivos e comandos, diff ou descrição precisa, impactos, riscos, testes e rollback.
> Código lido: Senpai-MS `main` em `4366555` (só leitura).
> Depende da A1 (#1) e da A2 (#2), já no `main`: autenticação móvel, consentimento pessoal `preparacao-ia` e o domínio `preparacao`.
> Contrato do app: [../CONTRATO_SENPAI_MS.md](../CONTRATO_SENPAI_MS.md), seções 4, 5 e 6. Resumo da trilha: [../PROPOSTA_SENPAI_MS.md](../PROPOSTA_SENPAI_MS.md), A3 e A4.

## 1. Issue

- **ID:** #3 deste repositório (Senpai_Mobile_Android), criada depois da aprovação.
- **Título:** "Preparação física: tarefas, fotos e IA por adaptador com provedor falso (SenpAI Mobile A3 + A4)"
- **Rótulos:** `tipo:melhoria`, `seguranca`, `dados`, `fase:F04+`
- **Rastreabilidade:**
  - app: D-028 (contrato v1 da IA), D-029 (consentimento), D-030 (URLs na nuvem), D-032 (o app revalida tudo);
  - Senpai-MS: ADR nova **0013, IA (LLM) por adaptador**; reaproveita S1 a S5 (fila), S4 (idempotência), R3 e R9 (envio em três passos e limpeza) e a ADR 0012 (dados pessoais fora do dojo).

## 2. Objetivo

Fluxo completo de "montar ficha com IA" e "ler foto de ficha" de ponta a ponta, **sem custo e sem dependência nova**:

1. **Tarefas pessoais de IA** na fila que já existe, com idempotência, cancelamento e resultado guardado por 24 h.
2. **Fotos de ficha** com o mesmo envio em três passos dos vídeos e o mesmo armazenamento cifrado, apagadas depois da leitura.
3. **IA por adaptador** (`ProvedorLlm`): o domínio não conhece SDK. Nesta issue entra só o provedor `falso`, com respostas determinísticas. O provedor `anthropic` fica para a A4b, porque traz dependência nova e custo e exige aprovação própria.

**Fora do escopo:**
- provedores `anthropic`, `bedrock` e `foundry` (A4b e F12);
- limites diários e `GET /me/preparacao/ia/uso` (A5);
- menor de idade (continua `403 consentimento-do-responsavel`, como na A2).

## 3. Situação atual (observado no código)

- **Fila** (`analises/fila.py`, migração `1dbbb6926ea1`):
  - `app.reservar_tarefa` com `SKIP LOCKED`, reserva de 60 s renovada a cada lote e até 3 tentativas com espera de 30 s, 2 min e 8 min;
  - `TASK_KINDS = ("analise", "exportacao", "exclusao")`;
  - as tarefas da conta (exportação e exclusão) já têm `dojo_id` nulo e `titular_id` preenchido. O trabalhador declara o titular como usuário do RLS e chama o módulo de lá (`_da_conta`). A política `tarefa_dojo` já mostra a tarefa da conta a quem pediu e ao titular;
  - checks `ck_tarefa_dojo` e `ck_tarefa_titular` amarram `tipo = 'analise'` a dojo preenchido e titular nulo.
- **Idempotência** (`analises/servico.py`): `Idempotency-Key` única por solicitante; `pedido_sha256` do JSON canônico; mesma chave com outro corpo → `409 idempotencia-conflito`; sem chave → `428 chave-idempotencia-ausente`; no máximo 3 tarefas abertas por pessoa → `fila-cheia`.
- **Envio de vídeo** (`midia/servico.py`): `criar_video` devolve `UrlTemporaria` assinada (`Permissao` com tipo, tamanho e SHA-256); `PUT /api/v1/objetos/{token}` grava o temporário cifrado conferindo tudo; `concluir_video` confere de novo e move para o lugar definitivo. `objetos limpar` (linha de comando) expira pendentes em 24 h e apaga temporários em 1 h.
- **Saída da tarefa** (`TarefaSaida`): `erro` é **texto** (o código), não objeto.
- **Admissão:** `503 servidor-ocupado` com `Retry-After` já existe no middleware (#131).
- **Dependências:** não há `anthropic` nos lockfiles. Cabeça das migrações: `4e8a1c7d2b95` (A2).

## 4. Proposta

### 4.1 Tarefas pessoais de IA (A3)

- **Tipos novos:** `ia-ficha` e `ia-leitura` em `TASK_KINDS`. Como a exportação: `dojo_id` nulo, `titular_id = solicitante_id`. Os checks `ck_tarefa_dojo` e `ck_tarefa_titular` continuam valendo sem mudança (só `analise` tem dojo).
- **Resultado:** coluna nova `tarefa.resultado JSONB`, nula, com check `resultado IS NULL OR (tipo IN ('ia-ficha','ia-leitura') AND situacao = 'concluida')`. O `objetos limpar` passa a apagar o resultado (vira nulo) 24 h depois de `concluida_em` (D1).
- **Parâmetros** (`tarefa.parametros`): o pedido validado (versão, texto, perfil sem identificação, catálogo) e, na leitura, o `foto_id`. O pedido é dado de saúde do próprio usuário: fica só enquanto a tarefa existir e também é apagado pela limpeza junto com o resultado (fica `{}`).
- **Rotas** (só as tarefas de IA; exportação e exclusão continuam nas rotas de lá, D3):
  - `GET /api/v1/me/tarefas/{tarefa_id}` → `{id, tipo, situacao, erro, resultado, criada_em, concluida_em}`; `resultado` só quando concluída e ainda guardada;
  - `POST /api/v1/me/tarefas/{tarefa_id}/cancelar` → 204 (pede o cancelamento; o trabalhador confere antes de chamar o provedor e antes de gravar). Já encerrada → `409 tarefa-encerrada`.
- **Consentimento:** conferido ao criar a tarefa **e de novo no trabalhador**, antes de chamar o provedor. Revogou no meio → a tarefa falha com `consentimento-ausente` e nada é enviado (D5).
- **Falhas:** `ia-indisponivel` (provedor desligado ou fora do ar; passageira, volta à fila como erro de banco), `ia-resposta-invalida` (resposta fora do esquema ou recusa do modelo; definitiva), `foto-indisponivel` (foto apagada ou expirada), `consentimento-ausente`.

### 4.2 Fotos de ficha (A3)

- **Tabela nova `app.preparacao_foto`:** `id`, `usuario_id` (FK, RLS do dono como no `preparacao_backup`), `sha256`, `tamanho_bytes`, `tipo_midia`, `situacao` (`pendente | enviada | apagada | expirada`), `storage_ref`, `criada_em`, `enviada_em`, `apagada_em`. GRANT `SELECT, INSERT, UPDATE` ao `senpai_app`; sem `DELETE` (a linha fica, o arquivo sai).
- **Rotas:**
  - `POST /api/v1/me/preparacao/fotos` com `{sha256, tamanho_bytes, tipo_midia}` → `201 {foto: {id, situacao}, envio: {url, metodo: "PUT", expira_em}}`. Exige o consentimento `preparacao-ia` vigente. Limite de 8 MB (`SENPAI_PREPARACAO_FOTO_MAX_MB`, padrão 8, de 1 a 20) e `image/jpeg | image/png | image/webp`;
  - `PUT /api/v1/objetos/{token}`: **a mesma rota dos vídeos**, com a `Permissao` da foto e conferência da assinatura do arquivo (`assinatura_confere`, estendida para os três tipos de imagem);
  - `POST /api/v1/me/preparacao/fotos/{foto_id}/concluir` → `200 {id, situacao: "enviada"}`. Confere tamanho e SHA-256 (`objeto-divergente`); sem arquivo → `409 foto-nao-enviada`.
- **Chave e cifra:** `chave_foto(usuario_id, foto_id)` e `contexto_foto(foto_id)`, no mesmo `ArmazenamentoLocal` cifrado.
- **Apagar:** o trabalhador apaga o arquivo e marca `apagada` quando a tarefa de leitura termina, com qualquer situação final. O `objetos limpar` expira as pendentes em 24 h e apaga as enviadas que não foram lidas em 24 h. Uma foto só serve para uma leitura.

### 4.3 IA por adaptador (A4, só o provedor `falso`)

- **Módulo novo `preparacao/ia/`**, sem SDK de nuvem no domínio:

```python
class ProvedorLlm(Protocol):
    def gerar_ficha(self, pedido: PedidoFicha) -> RespostaFicha: ...
    def ler_ficha(self, foto: bytes, tipo_midia: str, catalogo: list[ItemCatalogo]) -> RespostaLeitura: ...
```

- **Esquemas Pydantic v2** (`PedidoFicha`, `RespostaFicha`, `PedidoLeitura`, `RespostaLeitura`) iguais ao contrato v1 do app (seções 5 e 6), com `versao = 1`, pedido até 500 caracteres, catálogo até 400 itens e no máximo 12 itens na resposta. Os mesmos esquemas servirão de saída estruturada para o modelo real na A4b.
- **Validação no servidor, depois do provedor:** `exercicio_id` precisa estar no catálogo enviado; números dentro dos limites do app; senão, `ia-resposta-invalida`. O app revalida tudo de novo (D-032).
- **Escolha do provedor:** `SENPAI_LLM_PROVEDOR` = vazio (padrão: IA desligada, as rotas de IA respondem `503 ia-indisponivel`) ou `falso`. Valores de outros provedores são recusados na partida até a A4b (D4).
- **Provedor `falso`:** determinístico e sem rede.
  - ficha: até 4 exercícios do catálogo, na ordem, evitando os que citam as regiões sensíveis do perfil, com séries e alvos padrão do objetivo e um aviso "Ficha de teste (provedor falso)";
  - leitura: até 3 itens a partir dos primeiros exercícios do catálogo, com `confianca` 0,5, para exercitar a tela de revisão do app;
  - um pedido com o texto `#falhar` responde `ia-resposta-invalida` (para testes de ponta a ponta).
- **Privacidade:** sem nome, e-mail ou id no conteúdo enviado ao provedor; pedido, foto e resposta nunca vão para o log (só tipo, situação, código, duração).
- **Rotas de IA:**
  - `POST /api/v1/me/preparacao/ia/fichas` com o pedido → `202 {id, situacao: "pendente"}`;
  - `POST /api/v1/me/preparacao/ia/leituras` com `{versao, foto_id, catalogo}` → 202; a foto precisa estar `enviada` e ser do próprio usuário;
  - ambas exigem `Idempotency-Key` e o consentimento vigente, e seguem `fila-cheia` e `idempotencia-conflito` como as análises.

### 4.4 Quem pode (matriz)

Todas as rotas novas: só o próprio usuário adulto com sessão completa (MFA), como as da A2. Menor → `403 consentimento-do-responsavel`. Nenhum papel de dojo nem o administrador da plataforma lê tarefas, fotos ou resultados de outra pessoa (RLS + 404). São 7 linhas novas na `tests/matriz_autorizacao.py`.

### 4.5 LGPD

- A exportação de dados inclui as tarefas de IA (sem o resultado apagado) e as linhas de `preparacao_foto` (sem o arquivo). A exclusão da conta apaga as duas tabelas do titular e os arquivos de foto ainda guardados (`excluir_titular` e `trabalho.excluir`).
- A ADR 0013 registra que o provedor `falso` não envia nada para fora; o envio real a um provedor de IA só começa na A4b, com o termo `preparacao-ia` já dizendo o que é enviado.

## 5. Arquivos e comandos

**Novos:**
- `migrations/versions/20261222_1000-<rev>_preparacao_ia.py` (down `4e8a1c7d2b95`);
- `preparacao/fotos.py` (declarar, concluir, apagar);
- `preparacao/tarefas.py` (criar com idempotência, ver, cancelar);
- `preparacao/ia/__init__.py`, `esquemas.py`, `provedor.py` (Protocol e escolha), `falso.py`, `execucao.py` (o que o trabalhador chama);
- `api/rotas/preparacao_ia.py` (as 7 rotas);
- `docs/adr/0013-ia-por-adaptador.md`;
- `tests/test_api_preparacao_ia.py`, `tests/test_preparacao_ia_falso.py`.

**Alterados:**
- `models/dominio.py` (`TASK_KINDS`, `Tarefa.resultado`, `PreparacaoFoto`);
- `analises/fila.py` (`_executar` encaminha `ia-*` para `preparacao.ia.execucao`);
- `midia/servico.py` (`assinatura_confere` para imagens), `midia/limpeza.py` (fotos e resultados vencidos), `armazenamento/local.py` (`chave_foto`, `contexto_foto`);
- `api/app.py`, `api/config.py` (`SENPAI_LLM_PROVEDOR`, `SENPAI_PREPARACAO_FOTO_MAX_MB`), `api/dependencias.py`, `api/erros.py` (títulos dos códigos novos);
- `privacidade/trabalho.py` (exportação e exclusão);
- `tests/matriz_autorizacao.py`, `tests/test_autorizacao.py`, `tests/test_rls.py`, `tests/test_migracao.py`, `tests/test_esquema.py`, `tests/test_fila.py`, `tests/test_limpeza.py`;
- `apps/backend/openapi.json` e `apps/frontend/src/api/esquema.d.ts` (regerados), locales `sistema.json` (pt-BR, en, ja) com os códigos novos;
- `docs/F06-matriz-autorizacao.md`, `docs/SETUP.md` (variáveis e o provedor falso), `.env.example`, `CHANGELOG.md`, linha MOB-A3A4 no `BACKLOG.md`.

**Comandos de verificação** (os mesmos da A2): `pytest` com PostgreSQL e 100% de cobertura, `ruff`, `mypy`, `senpai_backend openapi --conferir`, `npm run check -w apps/frontend`, `tests/matriz_autorizacao.py`.

## 6. Diff proposto (partes principais)

### 6.1 Migração

```python
TIPOS = "('analise','exportacao','exclusao','ia-ficha','ia-leitura')"

def upgrade() -> None:
    op.drop_constraint("ck_tarefa_tipo", "tarefa", schema=APP)
    op.create_check_constraint("ck_tarefa_tipo", "tarefa", f"tipo IN {TIPOS}", schema=APP)
    op.add_column("tarefa", sa.Column("resultado", JSONB), schema=APP)
    op.create_check_constraint(
        "ck_tarefa_resultado_ia", "tarefa",
        "resultado IS NULL OR (tipo IN ('ia-ficha','ia-leitura') AND situacao = 'concluida')", schema=APP)
    op.create_table(
        "preparacao_foto",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column("usuario_id", sa.Uuid(), sa.ForeignKey("app.usuario.id"), nullable=False, index=True),
        sa.Column("sha256", sa.Text(), nullable=False),
        sa.Column("tamanho_bytes", sa.BigInteger(), nullable=False),
        sa.Column("tipo_midia", sa.Text(), nullable=False),
        sa.Column("situacao", sa.Text(), nullable=False, server_default="pendente"),
        sa.Column("storage_ref", sa.Text()),
        sa.Column("criada_em", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("enviada_em", sa.DateTime(timezone=True)),
        sa.Column("apagada_em", sa.DateTime(timezone=True)),
        # checks: situacao, tipo_midia, sha256, tamanho > 0
        schema=APP)
    op.execute("ALTER TABLE app.preparacao_foto ENABLE ROW LEVEL SECURITY")
    op.execute("ALTER TABLE app.preparacao_foto FORCE ROW LEVEL SECURITY")
    op.execute("CREATE POLICY preparacao_foto_dono ON app.preparacao_foto "
               "USING (usuario_id = app.usuario_atual()) WITH CHECK (usuario_id = app.usuario_atual())")
    op.execute("GRANT SELECT, INSERT, UPDATE ON app.preparacao_foto TO senpai_app")
    # excluir_titular: também apaga preparacao_foto (sobre a versão da A2)

def downgrade() -> None:
    # Recusa se houver tarefas ia-* ou fotos (mesmo padrão da A2); só então desfaz.
```

### 6.2 Execução no trabalhador (núcleo)

```python
def executar(db, armazenamento, provedor, tarefa, controle, concluir, agora) -> None:
    if pessoal.vigente_pessoal(db, tarefa.titular_id, "preparacao-ia") is None:
        raise ErroAnalise("consentimento-ausente")
    controle.raise_if_cancelled()
    if tarefa.tipo == "ia-ficha":
        resposta = provedor.gerar_ficha(PedidoFicha.model_validate(tarefa.parametros))
        resultado = validar_ficha(resposta, tarefa.parametros["catalogo"])
    else:
        foto = fotos.abrir_para_leitura(db, armazenamento, uuid.UUID(tarefa.parametros["foto_id"]))
        try:
            resposta = provedor.ler_ficha(foto.bytes, foto.tipo_midia, catalogo(tarefa.parametros))
        finally:
            fotos.apagar(db, armazenamento, foto)   # apaga com qualquer final
        resultado = validar_leitura(resposta, tarefa.parametros["catalogo"])
    controle.raise_if_cancelled()
    concluir(resultado=resultado.model_dump(mode="json"))
```

`ProvedorIndisponivel` vira `OSError`-equivalente (passageiro, volta à fila); `RespostaInvalida` vira `ErroAnalise("ia-resposta-invalida")` (definitivo).

### 6.3 Rotas (esboço)

```python
@router.post("/me/preparacao/ia/fichas", status_code=202, responses=...)
def gerar_ficha(pedido: PedidoFicha, tarefas: ServicoTarefasIa,
                chave: Annotated[Chave | None, Header(alias="Idempotency-Key")] = None) -> TarefaCriada:
    if chave is None:
        raise ErroAnalise("chave-idempotencia-ausente")
    return tarefas.criar("ia-ficha", pedido.model_dump(mode="json"), chave)
```

## 7. Impactos

- **Banco:** 1 coluna nova em `tarefa`, 1 tabela nova, check de tipo ampliado. Nenhuma linha existente muda.
- **API:** 7 rotas novas; nenhuma rota existente muda. O `PUT /objetos/{token}` passa a aceitar imagens com a `Permissao` de foto.
- **Trabalhador:** os tipos `ia-*` passam pelo mesmo laço, com as mesmas regras de reserva, tentativas e log.
- **App:**
  - rotas `tarefa`, `cancelarTarefa`, `declararFoto`, `concluirFoto`, `gerarFicha` e `lerFicha` passam a `existente`; `usoIa` continua `proposta` (A5);
  - `tarefas_senpai.dart` passa a aceitar `erro` como texto (formato do servidor), mantendo o objeto `{codigo}` por compatibilidade com o servidor falso dos testes, que também muda para texto;
  - a tela Conta SenpAI já trata a falta de `uso` (ajuste da A2).
- **Custo:** zero. Nenhuma chamada externa e nenhum recurso pago.

## 8. Testes propostos

- **Tarefas:** criar ficha e leitura (202), mesma chave e mesmo corpo devolvem a mesma tarefa, mesma chave e outro corpo → 409, sem chave → 428, 4ª tarefa aberta → `fila-cheia`, ver a própria, a de outra pessoa → 404, cancelar pendente e encerrada.
- **Trabalhador com o `falso`:** ficha concluída com resultado válido; `#falhar` → `ia-resposta-invalida`; consentimento revogado entre o pedido e a execução → `consentimento-ausente` sem chamar o provedor; provedor indisponível → volta à fila e depois `tentativas-esgotadas`; cancelamento antes de gravar.
- **Fotos:** declarar, enviar e concluir; tamanho ou SHA-256 errados → `objeto-divergente`; tipo fora da lista ou assinatura que não confere → recusa; acima do limite → 413; foto apagada depois da leitura em todos os finais; foto de outra pessoa → 404; usar a mesma foto duas vezes → `foto-indisponivel`.
- **Limpeza:** foto pendente expira em 24 h; foto enviada e não lida é apagada; resultado e parâmetros somem 24 h depois de concluída.
- **IA desligada:** sem `SENPAI_LLM_PROVEDOR`, as rotas de IA → `503 ia-indisponivel`; provedor desconhecido → a configuração recusa na partida.
- **RLS e matriz:** nenhum outro usuário, papel de dojo ou administrador lê tarefa, foto ou resultado; `senpai_app` não apaga linhas de `preparacao_foto`.
- **Migração:** upgrade e downgrade vazios; downgrade com dados recusa.
- **LGPD:** exportação inclui tarefas e fotos (sem arquivo); exclusão apaga tudo do titular, inclusive arquivos.
- **App** (aqui, depois do merge): testes do servidor falso ajustados ao `erro` em texto, retrato das rotas atualizado e T4.7 com o provedor `falso` real.

## 9. Riscos

- **Dado de saúde no banco:** o pedido (restrições) fica em `tarefa.parametros` até 24 h depois do fim. Mitigação: RLS do dono, limpeza obrigatória, nada no log. Se a limpeza não rodar, os dados ficam mais tempo: o `SETUP.md` passa a pedir o `objetos limpar` agendado.
- **Foto com dados de terceiros** (nome de outra pessoa na ficha): só o provedor `falso` lê nesta issue; a A4b trata do envio real.
- **Fila compartilhada:** tarefas de IA concorrem com as análises de vídeo pelo mesmo trabalhador. Com o `falso`, cada uma leva milissegundos; na A4b, medir e, se preciso, separar trabalhadores por tipo.
- **`falso` em produção:** mitigado pelo padrão desligado e pela recusa de valores desconhecidos; a A4b pode recusar `falso` quando o ambiente for produção.

## 10. Rollback

- Reverter o merge e rodar o downgrade para `4e8a1c7d2b95`, que recusa se houver tarefas `ia-*` ou fotos. Apagá-las antes exige aprovação.
- No app, voltar as rotas para `proposta` no `rotas_senpai.dart` e o retrato do OpenAPI para `3280867`.

## 11. Decisões em aberto para você

- **D1. Onde guardar o resultado:**
  - (a) coluna `resultado` na `tarefa`, apagada em 24 h **(recomendado: menos código, a tarefa já tem dono, RLS e ciclo de vida)**;
  - (b) tabela própria `preparacao_resultado`.
- **D2. Uma issue ou duas:**
  - (a) A3 + A4 com o `falso` numa issue só (#3), e o provedor `anthropic` na A4b **(recomendado: o `falso` só faz sentido junto com as tarefas, e a dependência nova fica isolada)**;
  - (b) A3 sozinha e A4 inteira depois.
- **D3. Alcance de `GET /me/tarefas/{id}`:**
  - (a) só as tarefas de IA **(recomendado: exportação e exclusão já têm rotas próprias)**;
  - (b) todas as tarefas pessoais.
- **D4. Provedor padrão:**
  - (a) vazio = IA desligada (`503 ia-indisponivel`), `falso` só quando configurado **(recomendado)**;
  - (b) `falso` como padrão em dev.
- **D5. Revogação no meio da tarefa:**
  - (a) o trabalhador confere de novo o consentimento antes de chamar o provedor **(recomendado: revogar vale na hora)**;
  - (b) vale o consentimento do momento do pedido.
- **D6. Formato do `erro` da tarefa:**
  - (a) texto, como o `TarefaSaida` de lá, e o app se ajusta **(recomendado: uma convenção só no servidor)**;
  - (b) objeto `{codigo}`, como o contrato do app diz hoje.
