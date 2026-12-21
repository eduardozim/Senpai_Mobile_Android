# Proposta A2: dados de preparação física do usuário (consentimento pessoal e backup na nuvem)

> **Situação:** aprovada em 2026-12-21 com as recomendações (D1 = (a) tabela que já existe; D2 e D3 = menor bloqueado nesta issue; D4 = 5 MB). Implementada no Senpai-MS: issue #2 deste repositório, ADR 0012, migração `4e8a1c7d2b95`, commits `a9ed2d5` e `4d3f8be` na branch `feat/mobile-a2-preparacao` (sobre a da A1), enviada ao GitHub; falta PR e merge. Ajustes feitos na implementação, todos dentro do escopo aprovado:
> - o downgrade **recusa** enquanto houver backups ou consentimentos pessoais, em vez de apagá-los (mesmo padrão da migração de administração do Senpai-MS);
> - revogar de novo um consentimento já revogado dá 409 `consentimento-encerrado`, como nas rotas por dojo (e não 404);
> - a versão do backup sai como texto opaco (`"1"`, `"2"`...), que é o que o app espera; o `ETag` é `"<versao>"`;
> - o primeiro `PUT` responde 201, os seguintes 200; `GET .../versao` traz também `tamanho_bytes`;
> - a configuração ficou em `api/config.py` e as 6 rotas em `api/rotas/preparacao.py` (sem `preparacao/config.py` nem `rotas/conta.py`).
> Formato do AGENTS.md de lá: issue, objetivo, arquivos e comandos, diff ou descrição precisa, impactos, riscos, testes e rollback.
> Código lido: Senpai-MS `main` em `1e7e385` mais a branch `feat/mobile-a1-autenticacao` (`d2511f6`), só leitura.
> Depende da A1 (#1): o app usa estas rotas com `Authorization: Bearer`. A branch da A2 sai do `main` depois do merge da A1, ou da branch da A1 se ela ainda estiver aberta.
> Contrato do app: [../CONTRATO_SENPAI_MS.md](../CONTRATO_SENPAI_MS.md), seções 3 e 8.

## 1. Issue

- **ID:** nova; o número vem quando a issue for criada pelo site.
- **Título:** "Preparação física do usuário: consentimento pessoal e backup na nuvem (SenpAI Mobile A2)"
- **Rótulos:** `tipo:melhoria`, `seguranca`, `dados`, `fase:F04+`
- **Rastreabilidade:**
  - app: D-029 (consentimento) e D-031 (backup);
  - Senpai-MS: ADR nova **0012, dados pessoais fora do dojo**;
  - também se apoia em PR-05 (consentimento) e na LGPD (exportação e exclusão).

## 2. Objetivo

1. **Consentimento pessoal**, fora de dojo, para a finalidade nova `preparacao-ia`. O termo é servido pelo `/termos` que já existe. Esta issue só registra a autorização: o uso real é da A4.
2. **Backup na nuvem** do documento `senpai.treino` do app, um por usuário, com controle de versão (`If-Match`).
3. **LGPD:** o backup e o consentimento pessoal entram na exportação de dados e na exclusão da conta que já existem.

**Fora do escopo:**
- tarefas, fotos e IA (A3 e A4);
- limites de uso (A5);
- consentimento dado pelo responsável de um menor (D2).

## 3. Situação atual (observado no código)

- **`app.consentimento`:**
  - `dojo_id` é obrigatório;
  - finalidades `servico` e `treino` (`CONSENT_PURPOSES`);
  - índice único "vigente" em `(titular_id, dojo_id, finalidade)`;
  - RLS de conteúdo de dojo (`dojo_id = app.dojo_atual()`).
- **Termos:** `privacidade/termos.py` traz o texto e a versão (`2026-12-16-rascunho`, sem validação jurídica, N8). `GET /api/v1/termos` lista todos. O site só usa as chaves `servico`, `treino` e `terceiros`, a partir de uma lista fixa (`FINALIDADES`).
- **Exportação** (`privacidade/trabalho.py`, `coletar`): grava um `dados/<tabela>.json` por tabela. **Exclusão:** a função `app.excluir_titular` apaga tudo do titular, inclusive `consentimento WHERE titular_id = titular`.
- **Matriz de autorização** (`tests/matriz_autorizacao.py`): toda operação nova precisa de uma linha, senão o teste falha.
- **Cabeça das migrações:** `9d4b2f7a6c18` (administração).

## 4. Proposta (resumo da ADR 0012)

### 4.1 Consentimento pessoal (na tabela que já existe)

- **`dojo_id` passa a aceitar nulo**, só para finalidades pessoais. Uma regra no banco impede o nulo nas outras:
  - `finalidade IN ('servico','treino')` exige `dojo_id` preenchido;
  - `finalidade = 'preparacao-ia'` exige `dojo_id` nulo.
- **Vigente único:** índice único parcial `(titular_id, finalidade) WHERE dojo_id IS NULL AND revogado_em IS NULL`. O índice que já existe não cobre o caso, porque no PostgreSQL dois nulos não colidem num índice único.
- **RLS:** nova política, que se soma à atual: `dojo_id IS NULL AND titular_id = app.usuario_atual()`. Só o próprio titular lê, grava e revoga os consentimentos pessoais dele.
- **Termo novo** em `termos.py`: `Termo("preparacao-ia", "titular", VERSAO_PREPARACAO, ...)`, com versão própria (`2026-12-21-rascunho`), para não forçar quem aceitou os outros termos a aceitar de novo.
- **Rotas:**
  - `GET /api/v1/me/consentimentos`: só os pessoais;
  - `POST /api/v1/me/consentimentos` com `{finalidade, versao_termo}`: 201 novo, 200 se já vigente na mesma versão; `versao_termo` diferente da versão atual do termo no servidor → 409 `termo-desatualizado`;
  - `DELETE /api/v1/me/consentimentos/{id}`: 204; inexistente ou de outra pessoa → 404 `nao-encontrado`.
  - O comportamento é o mesmo das rotas por dojo (T6): se o vigente é de uma versão antiga, conceder na versão atual revoga o antigo e cria outro.
- **Menor de idade:** a recusa é 403 `consentimento-do-responsavel` (decisão D2).
- **Auditoria:** `privacidade.consentimento_concedido` e `privacidade.consentimento_revogado`, só com IDs.

### 4.2 Backup na nuvem

- **Tabela `app.preparacao_backup`:**
  - `usuario_id` (PK, FK `usuario`), `versao` (inteiro, começa em 1);
  - `documento` (JSONB), `tamanho_bytes`, `sha256`, `atualizado_em`.
- **RLS:** `usuario_id = app.usuario_atual()`, para leitura e escrita.
- **Rotas** (`api/rotas/preparacao.py`, tag `preparacao`, `/api/v1/me/preparacao`):
  - `GET /backup/versao` → `{versao, atualizado_em, tamanho_bytes}`, ou 404 `nao-encontrado`;
  - `GET /backup` → `{versao, atualizado_em, documento}`, com `ETag: "<versao>"` e `Cache-Control: no-store`;
  - `PUT /backup` com `{documento}` e uma condição:
    - `If-None-Match: *` (primeiro envio) ou `If-Match: "<versao>"`;
    - a versão não confere → 412 `versao-divergente`;
    - sem condição → 428 `versao-ausente`;
    - acima de 5 MB → 413 `objeto-grande`;
    - formato errado → 422 `documento-invalido`.
- **Validação mínima do documento:** objeto com `formato = "senpai.treino"` e `schemaVersion = 1`. O servidor não interpreta o resto (o app valida ao importar, D-018).
- **Controle de concorrência:** `UPDATE ... WHERE usuario_id = :u AND versao = :v`. Nenhuma linha alterada → 412. Dois celulares ao mesmo tempo não se sobrescrevem.
- **Tamanho:** o limite vem de `SENPAI_PREPARACAO_BACKUP_MAX_MB`, padrão 5, de 1 a 20. O corpo é lido com limite, sem confiar no `Content-Length`.
- **Auditoria:** `preparacao.backup_gravado` (versão e tamanho, sem conteúdo).

### 4.3 LGPD

- **Exportação:** `coletar` inclui `dados/consentimento.json` (já inclui; agora com os pessoais) e `dados/preparacao_backup.json`.
- **Exclusão:** a migração troca `app.excluir_titular` (com `CREATE OR REPLACE`, como na migração de administração) para apagar também `preparacao_backup`. Os consentimentos pessoais já são apagados por `titular_id`.

### 4.4 Quem pode (matriz)

| Operação | anônimo | todas as personas autenticadas |
|---|---|---|
| `GET /me/consentimentos` | 401 | permitido (só os próprios) |
| `POST /me/consentimentos` | 401 | permitido |
| `DELETE /me/consentimentos/{id}` | 401 | 404 para o de outra pessoa; permitido para o próprio |
| `GET /me/preparacao/backup/versao` | 401 | permitido (404 sem backup é "nada encontrado", não recusa) |
| `GET /me/preparacao/backup` | 401 | idem |
| `PUT /me/preparacao/backup` | 401 | permitido |

- Nenhum administrador, gestor ou professor lê os dados de outra pessoa: não existe rota para isso.
- O compartilhamento com o professor fica para a F4-C.
- **Nuvem:** o JSONB funciona igual no RDS e no Azure Database for PostgreSQL. Não há objeto em armazenamento nem SDK de nuvem.

## 5. Arquivos e comandos

| Arquivo | Mudança |
|---|---|
| `apps/backend/src/senpai_backend/models/dominio.py` | `CONSENT_PURPOSES` + `preparacao-ia`; `PERSONAL_PURPOSES`; `dojo_id` opcional com a regra; novo índice; modelo `PreparacaoBackup` |
| `apps/backend/src/senpai_backend/migrations/versions/20261221_xxxx-<rev>_preparacao_pessoal.py` | migração nova (seção 6.1), com `downgrade` |
| `apps/backend/src/senpai_backend/privacidade/termos.py` | termo `preparacao-ia` (titular), com versão própria; `Chave` ganha o valor |
| `apps/backend/src/senpai_backend/privacidade/pessoal.py` | casos de uso dos consentimentos pessoais (novo) |
| `apps/backend/src/senpai_backend/preparacao/__init__.py`, `servico.py`, `erros.py`, `config.py` | backup (novo) |
| `apps/backend/src/senpai_backend/api/rotas/conta.py` ou um novo `api/rotas/consentimentos_pessoais.py` | rotas `/me/consentimentos` |
| `apps/backend/src/senpai_backend/api/rotas/preparacao.py` | rotas do backup (novo) |
| `apps/backend/src/senpai_backend/api/app.py`, `api/dependencias.py`, `api/config.py`, `api/erros.py` | registrar o router, as dependências, a configuração e os títulos de `versao-divergente`, `versao-ausente` e `documento-invalido` |
| `apps/backend/src/senpai_backend/privacidade/trabalho.py` | exportação com `preparacao_backup` |
| `apps/backend/tests/test_api_preparacao.py`, `test_api_privacidade.py`, `test_rls.py`, `test_migracao.py`, `matriz_autorizacao.py` | testes (seção 8) e 6 linhas na matriz |
| `apps/backend/openapi.json`, `apps/frontend/src/api/esquema.d.ts` | regenerados |
| `apps/frontend/src/locales/{pt-BR,en,ja}/sistema.json` | textos dos 3 códigos novos (AA8) |
| `docs/F06-matriz-autorizacao.md` | regenerado da matriz |
| `docs/adr/0012-dados-pessoais-fora-do-dojo.md`, `.env.example`, `CHANGELOG.md`, `docs/backlog/BACKLOG.md` | documentação |

**Comandos:**
- migração: `alembic upgrade head`, `downgrade -1` e `upgrade head` de novo, num banco temporário;
- verificação: `alembic check`, `ruff`, `mypy`, `pytest --cov` (100%) e `npm run check`, como no CI.

## 6. Diff proposto (partes principais)

### 6.1 Migração

```python
"""Preparação física pessoal: consentimento fora de dojo e backup (SenpAI Mobile A2, ADR 0012)."""

revision = "<nova>"
down_revision = "9d4b2f7a6c18"

_FINALIDADES = "finalidade IN ('servico', 'treino', 'preparacao-ia')"
_DOJO = "(finalidade IN ('servico', 'treino')) = (dojo_id IS NOT NULL)"
_PESSOAL = "dojo_id IS NULL AND titular_id = (SELECT app.usuario_atual())"


def upgrade() -> None:
    op.alter_column("consentimento", "dojo_id", nullable=True, schema=APP)
    _trocar_check("consentimento", "finalidade", _FINALIDADES)
    op.create_check_constraint(op.f("ck_consentimento_dojo"), "consentimento", _DOJO, schema=APP)
    op.create_index(
        "uq_consentimento_pessoal_vigente", "consentimento", ["titular_id", "finalidade"], unique=True, schema=APP,
        postgresql_where=sa.text("dojo_id IS NULL AND revogado_em IS NULL"),
    )
    op.execute(f"CREATE POLICY consentimento_pessoal ON app.consentimento USING ({_PESSOAL}) WITH CHECK ({_PESSOAL})")

    op.create_table(
        "preparacao_backup",
        sa.Column("usuario_id", sa.Uuid(), sa.ForeignKey("app.usuario.id"), primary_key=True),
        sa.Column("versao", sa.Integer(), nullable=False),
        sa.Column("documento", postgresql.JSONB(), nullable=False),
        sa.Column("tamanho_bytes", sa.Integer(), nullable=False),
        sa.Column("sha256", sa.Text(), nullable=False),
        sa.Column("atualizado_em", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("versao >= 1", name=op.f("ck_preparacao_backup_versao")),
        sa.CheckConstraint("tamanho_bytes > 0", name=op.f("ck_preparacao_backup_tamanho")),
        sha256_check("sha256"),
        schema=APP,
    )
    op.execute("ALTER TABLE app.preparacao_backup ENABLE ROW LEVEL SECURITY")
    op.execute("ALTER TABLE app.preparacao_backup FORCE ROW LEVEL SECURITY")
    _dono = "usuario_id = (SELECT app.usuario_atual())"
    op.execute(f"CREATE POLICY preparacao_backup_dono ON app.preparacao_backup USING ({_dono}) WITH CHECK ({_dono})")
    op.execute("GRANT SELECT, INSERT, UPDATE ON app.preparacao_backup TO senpai_app")  # papel, como nas outras

    _trocar_funcao("app.excluir_titular(uuid, timestamptz)", _SQL_EXCLUIR_COM_PREPARACAO)  # + DELETE do backup


def downgrade() -> None:
    _trocar_funcao("app.excluir_titular(uuid, timestamptz)", _SQL_EXCLUIR_ANTERIOR)
    op.drop_table("preparacao_backup", schema=APP)
    op.execute("DROP POLICY consentimento_pessoal ON app.consentimento")
    op.drop_index("uq_consentimento_pessoal_vigente", "consentimento", schema=APP)
    # Os consentimentos pessoais não têm dojo: o downgrade os apaga antes de voltar a exigir o dojo.
    op.execute("DELETE FROM app.consentimento WHERE dojo_id IS NULL")
    op.drop_constraint(op.f("ck_consentimento_dojo"), "consentimento", schema=APP, type_="check")
    _trocar_check("consentimento", "finalidade", "finalidade IN ('servico', 'treino')")
    op.alter_column("consentimento", "dojo_id", nullable=False, schema=APP)
```

- O nome do papel, os `GRANT` e as funções auxiliares (`_trocar_check`, `_trocar_funcao`) seguem as migrações de lá. Na implementação, copio o padrão exato de `dojos_e_rls` e `administracao`.
- **O `downgrade` é destrutivo para os dados novos:** apaga os backups e os consentimentos pessoais. Só pode ser rodado com aprovação, como diz o SETUP, seção 13.

### 6.2 Serviço do backup (núcleo)

```python
def gravar(self, documento: dict[str, Any], bruto: int, se_versao: int | None, primeiro: bool) -> Versao:
    _validar(documento)  # formato e schemaVersion, senão ErroPreparacao("documento-invalido")
    if bruto > self._config.max_bytes:
        raise ErroPreparacao("objeto-grande")
    agora, resumo = self._agora(), hashlib.sha256(_canonico(documento)).hexdigest()
    if primeiro:  # If-None-Match: *
        linha = PreparacaoBackup(usuario_id=self._auth.usuario.id, versao=1, documento=documento,
                                 tamanho_bytes=bruto, sha256=resumo, atualizado_em=agora)
        try:
            with self._db.begin_nested():
                self._db.add(linha)
        except IntegrityError:
            raise ErroPreparacao("versao-divergente") from None
        nova = 1
    else:
        r = self._db.execute(
            update(PreparacaoBackup)
            .where(PreparacaoBackup.usuario_id == self._auth.usuario.id, PreparacaoBackup.versao == se_versao)
            .values(versao=PreparacaoBackup.versao + 1, documento=documento, tamanho_bytes=bruto,
                    sha256=resumo, atualizado_em=agora)
            .returning(PreparacaoBackup.versao)
        ).scalar_one_or_none()
        if r is None:
            raise ErroPreparacao("versao-divergente")
        nova = r
    auditoria.registrar(self._db, "preparacao.backup_gravado", usuario_id=self._auth.usuario.id, versao=nova)
    return Versao(nova, agora, bruto)
```

### 6.3 Rotas (esboço)

```python
router = APIRouter(prefix=f"{PREFIXO}/me/preparacao", tags=["preparacao"], dependencies=[Depends(conferir_origem)])

@router.put("/backup", summary="Grava o backup do app com controle de versão (If-Match ou If-None-Match: *)",
            responses=erros_preparacao(documentar(412, "versao-divergente"), documentar(428, "versao-ausente"),
                                       documentar(413, "objeto-grande"), documentar(422, "documento-invalido")))
def gravar(request: Request, servico: ServicoPreparacao,
           if_match: Annotated[str | None, Header()] = None,
           if_none_match: Annotated[str | None, Header()] = None) -> VersaoSaida:
    corpo, bruto = ler_json_limitado(request, servico.max_bytes)  # 413 antes de carregar tudo
    ...
```

## 7. Impactos

- **Site:**
  - os tipos gerados ganham `preparacao-ia` em `Chave` e as rotas novas;
  - a tela de consentimentos do site usa a lista fixa `FINALIDADES`, então não muda;
  - as rotas por dojo continuam só com `servico` e `treino`.
- **Banco:**
  - a migração mexe numa tabela com dados (`consentimento`): `ALTER ... DROP NOT NULL` e regras novas, que valem para todas as linhas atuais (todas têm dojo);
  - a tabela nova é pequena (uma linha por usuário).
- **Matriz:** 6 operações novas, com 9 personas cada.
- **App:** o texto do termo passa a vir do servidor (`GET /termos`, chave `preparacao-ia`), com a versão de lá. É um ajuste pequeno no app, feito depois desta issue.

## 8. Testes propostos

1. **Migração:**
   - upgrade, downgrade e upgrade de novo num banco temporário;
   - `alembic check`;
   - uma linha de `consentimento` antiga continua válida;
   - consentimento pessoal com `dojo_id` → violação da regra; `servico` sem `dojo_id` → violação.
2. **RLS** (`test_rls.py`):
   - usuário A não lê, não altera e não revoga o consentimento pessoal nem o backup de B, nem com SQL direto pelo papel da aplicação;
   - sem `usuario_atual`, não vê nada.
3. **Consentimentos pessoais:**
   - conceder (201), conceder de novo na mesma versão (200, sem linha nova), versão antiga (409 `termo-desatualizado`);
   - revogar (204), revogar de novo (404), revogar o de outra pessoa (404);
   - menor → 403 `consentimento-do-responsavel`;
   - auditoria sem e-mail.
4. **Backup:**
   - primeiro envio (`If-None-Match: *`) → versão 1; envio com `If-Match: "1"` → 2;
   - `If-Match` antigo → 412; sem cabeçalho → 428; `If-None-Match: *` com backup já existente → 412;
   - 5 MB + 1 byte → 413 (com e sem `Content-Length`); formato ou `schemaVersion` errados → 422; JSON inválido → 422 `entrada-invalida`;
   - dois PUT concorrentes com o mesmo `If-Match` → um 200 e um 412;
   - GET sem backup → 404; GET → `ETag` e `no-store`.
5. **Com Bearer (A1):** o fluxo completo com `X-Senpai-Cliente: senpai-mobile`.
6. **LGPD:**
   - a exportação traz `dados/preparacao_backup.json` e o consentimento pessoal;
   - a exclusão da conta apaga os dois;
   - os logs não trazem o documento.
7. **Matriz** (`test_autorizacao.py`): as 6 operações × 9 personas.
8. **Contrato:** o `openapi.json` e os tipos do frontend iguais aos gerados; os dicionários do frontend com os 3 códigos novos.

## 9. Riscos

| Risco | Mitigação |
|---|---|
| Alterar `consentimento`, que tem dados de produção futura | A regra no banco garante que só `preparacao-ia` fica sem dojo; teste de migração com linhas existentes |
| Política de RLS nova abrir mais do que devia | As políticas permissivas se somam (OR): a nova só vale para `dojo_id IS NULL` e o próprio titular; testes de RLS com SQL direto |
| Documento grande pesar no banco | Limite de 5 MB configurável, uma linha por usuário, leitura com limite |
| Dados de saúde (restrições, dores) no backup | Só o titular lê (RLS); entra na exportação e na exclusão; não vai para os logs; o banco da nuvem é cifrado em repouso (RDS ou Azure) |
| Termo sem validação jurídica | Igual aos outros (N8), marcado como rascunho |

## 10. Rollback

1. **Código:** `git revert` do commit.
2. **Banco:** `alembic downgrade -1`. **Destrutivo para os dados novos** (backups e consentimentos pessoais); só com backup do banco e aprovação.
3. **Alternativa sem perda:** reverter só as rotas e manter as tabelas, para refazer depois.

## 11. Decisões em aberto para você

- **D1. Onde guardar o consentimento pessoal:**
  - **(a) Na tabela `consentimento`, com `dojo_id` opcional (recomendado).** Aproveita a exportação, a exclusão e a auditoria que já existem; exige mexer numa tabela com dados.
  - **(b) Tabela nova `consentimento_pessoal`.** Não toca no que existe, mas duplica as regras e precisa entrar à parte na exportação e na exclusão.
- **D2. Menores de idade:**
  - **(a) Nesta issue, o menor não concede `preparacao-ia` nem grava backup (recomendado).** As duas rotas respondem 403 `consentimento-do-responsavel` até existir o fluxo do responsável (A2b).
  - **(b) Fazer já o fluxo do responsável** para `preparacao-ia`, como nas rotas de menor. A issue fica maior.
- **D3. Backup de menor:** recomendo bloquear junto com a IA, por (a), porque o documento tem dados de saúde do menor.
- **D4. Limite do backup:** 5 MB por padrão (recomendado). Um ano de uso diário no app gera bem menos que isso.
