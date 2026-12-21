# Proposta A1: autenticação do cliente móvel no Senpai-MS

> **Situação:** aprovada em 2026-12-21 com D1 = (a) e D2 = só nas rotas de sessão e na ADR. Implementada no Senpai-MS: issue #1 deste repositório, ADR 0011, commits `5d5fc0d` e `8030717` na branch `feat/mobile-a1-autenticacao`, enviada ao GitHub; falta PR e merge. Mudança adicional aprovada: texto de `credencial-ambigua` nos dicionários do frontend e CHANGELOG.
> Formato do AGENTS.md de lá: issue, objetivo, arquivos e comandos, diff, impactos, riscos, testes e rollback.
> Código lido para esta proposta: Senpai-MS `Dev`, commit `c79f2e4`, só leitura.
> Visão geral das propostas A1 a A5: [../PROPOSTA_SENPAI_MS.md](../PROPOSTA_SENPAI_MS.md).

## 1. Issue

- **ID:** nova; o número sai quando a issue for criada no GitHub, com a sua autorização.
- **Título:** "Autenticação do cliente móvel (SenpAI Mobile): sessão por Authorization: Bearer"
- **Rótulos sugeridos:** `tipo:melhoria`, `seguranca`, `fase:F04+`
- **Rastreabilidade:**
  - requisito: integração com o app SenpAI Mobile (D-007 e D-028 do app);
  - ADR nova: **0011, autenticação de cliente móvel**;
  - o F07 já registra a intenção de um "aplicativo SenpAI Mobile".

## 2. Objetivo

Hoje a sessão só funciona por cookie, que é próprio do navegador. A proposta é que o app nativo use a **mesma sessão opaca**, levada no cabeçalho `Authorization: Bearer <token>`. Nada muda para o site.

**Fora do escopo desta issue:**
- rotas de preparação física (A2 a A5);
- WebSocket (`/ws`), que o app não usa;
- uma duração de sessão diferente para o app (ver a decisão em aberto D1).

## 3. Situação atual (observado no código)

- `api/dependencias.py`:
  - `autenticado`, `pre_sessao` e `qualquer_sessao` leem o token só de `request.cookies[COOKIE]`;
  - `conferir_origem` recusa mutações sem `Origin` válido **quando há cookie**; sem cookie e sem `Origin`, aceita. É isso que já permite o login de "outro cliente".
- `api/rotas/auth.py`: `login`, `mfa/ativar` e `mfa/verificar` chamam `gravar_cookie`. O token nunca vai no corpo.
- **Sessão:** 60 min de inatividade (`SENPAI_SESSAO_INATIVIDADE_MIN`) e 12 h no máximo (`SENPAI_SESSAO_MAXIMA_H`). O banco guarda só o SHA-256 do token.
- **Logs** (`api/logs.py`): não registram cabeçalhos, então o `Authorization` não aparece.

## 4. Proposta (resumo da ADR 0011)

1. **Modo móvel desligado por padrão:** `SENPAI_API_CLIENTE_MOBILE=1` liga o modo. Desligado, tudo funciona exatamente como hoje.
2. **Identificação do cliente:** o pedido traz `X-Senpai-Cliente: senpai-mobile`. Nesse caso, `login`, `mfa/ativar` e `mfa/verificar`:
   - **não gravam o cookie**;
   - devolvem o token no corpo (campo `token`, que só aparece nesse caso).
3. **Credencial:** `Authorization: Bearer <token>`, aceito só com o modo móvel ligado e o cabeçalho do cliente.
   - O token, os estados (`pendente_mfa`, `ativa`), a expiração, a inatividade, a revogação e `/auth/sessoes` são os mesmos de hoje.
4. **Cookie e Bearer juntos:** `400 credencial-ambigua`. Isso evita misturar uma credencial automática com uma explícita.
5. **`Origin`:** não muda. O Bearer não é enviado automaticamente pelo navegador, então a proteção contra CSRF continua valendo para o cookie. Se um pedido com Bearer trouxer `Origin`, ele continua sendo conferido.
6. **MFA continua obrigatório:** o app só verifica o código. Configurar e ativar o MFA também funcionam com Bearer, mas o app manda a pessoa fazer isso pelo site.
7. **Sem migração de banco e sem dependência nova.**

## 5. Arquivos e comandos

| Arquivo | Mudança |
|---|---|
| `apps/backend/src/senpai_backend/api/config.py` | variável `SENPAI_API_CLIENTE_MOBILE` (0 ou 1) e campo `cliente_mobile` |
| `apps/backend/src/senpai_backend/api/dependencias.py` | `cliente_mobile`, `token_sessao`, `entregar_sessao`; as três dependências usam `token_sessao` |
| `apps/backend/src/senpai_backend/api/rotas/auth.py` | campo opcional `token` em `EtapaLogin`, `CodigosRecuperacao` e `SessaoAberta`; `entregar_sessao` no lugar de `gravar_cookie` |
| `apps/backend/src/senpai_backend/api/erros.py` | título de `credencial-ambigua` |
| `apps/backend/tests/test_api_identidade.py` | testes da seção 8 |
| `apps/backend/tests/test_api_config.py` (ou o teste da configuração que já existe) | valores 0, 1 e inválido |
| `apps/backend/openapi.json` | regenerado: `python -m senpai_backend openapi` |
| `apps/frontend/src/api/esquema.d.ts` | regenerado: `npm run api:gerar -w apps/frontend` (o CI confere) |
| `.env.example` | `# SENPAI_API_CLIENTE_MOBILE=0`, com comentário |
| `docs/adr/0011-autenticacao-cliente-movel.md` | ADR nova |
| `docs/backlog/` | espelho da issue nova |

**Comandos de verificação:** os mesmos do CI.
- Backend: `ruff`, `mypy` e `pytest`, incluindo os testes marcados `postgres`, que criam bancos temporários de teste.
- Frontend: `npm run check`.

## 6. Diff proposto

### `api/config.py`

```diff
 CONEXOES_ENV = "SENPAI_API_CONEXOES_DB"
+MOBILE_ENV = "SENPAI_API_CLIENTE_MOBILE"
@@ class Configuracao:
     docs: bool = False
     conexoes_db: int = CONEXOES_PADRAO
+    cliente_mobile: bool = False  # ADR 0011: aceita Authorization: Bearer do app SenpAI Mobile
@@ def carregar(...)
     if docs not in ("", "0", "1"):
         raise ValueError(f"{DOCS_ENV} precisa ser 0 ou 1")
+    mobile = source.get(MOBILE_ENV, "").strip()
+    if mobile not in ("", "0", "1"):
+        raise ValueError(f"{MOBILE_ENV} precisa ser 0 ou 1")
     return Configuracao(
@@
         docs=docs == "1",
+        cliente_mobile=mobile == "1",
     )
```

### `api/dependencias.py`

```diff
 COOKIE = "senpai_sessao"
+CLIENTE = "x-senpai-cliente"
+CLIENTE_MOBILE = "senpai-mobile"
 _METODOS_SEGUROS = frozenset({"GET", "HEAD", "OPTIONS"})
@@
+def cliente_mobile(request: Request) -> bool:
+    """O app SenpAI Mobile (ADR 0011): só com SENPAI_API_CLIENTE_MOBILE=1 e o cabeçalho do cliente."""
+    return bool(request.app.state.config.cliente_mobile) and request.headers.get(CLIENTE) == CLIENTE_MOBILE
+
+
+def token_sessao(request: Request) -> str | None:
+    """O token da sessão: cookie (navegador) ou Authorization: Bearer (app; ADR 0011).
+
+    Os dois juntos: 400 `credencial-ambigua`. Bearer fora do modo móvel ou mal formado: 401 `nao-autenticado`.
+    """
+    cookie = request.cookies.get(COOKIE)
+    autorizacao = request.headers.get("authorization")
+    if autorizacao is None:
+        return cookie
+    if cookie is not None:
+        raise ProblemaHTTP(400, "credencial-ambigua")
+    esquema, _, token = autorizacao.partition(" ")
+    if esquema.lower() != "bearer" or not token.strip() or not cliente_mobile(request):
+        raise ProblemaHTTP(401, "nao-autenticado")
+    return token.strip()
+
+
 def autenticado(request: Request, identidade: Servico, db: SessaoDb) -> Autenticacao:
-    auth = identidade.autenticar(request.cookies.get(COOKIE))
+    auth = identidade.autenticar(token_sessao(request))
@@
 def pre_sessao(request: Request, identidade: Servico) -> Autenticacao:
-    return identidade.autenticar(request.cookies.get(COOKIE), ("pendente_mfa",))
+    return identidade.autenticar(token_sessao(request), ("pendente_mfa",))
@@
 def qualquer_sessao(request: Request, identidade: Servico) -> Autenticacao:
-    return identidade.autenticar(request.cookies.get(COOKIE), ("ativa", "pendente_mfa"))
+    return identidade.autenticar(token_sessao(request), ("ativa", "pendente_mfa"))
@@
+def entregar_sessao(request: Request, response: Response, sessao: SessaoEmitida, agora: datetime) -> str | None:
+    """Navegador: grava o cookie e devolve None. App (ADR 0011): devolve o token para ir no corpo, sem cookie."""
+    if cliente_mobile(request):
+        return sessao.token
+    gravar_cookie(response, sessao, agora)
+    return None
```

### `api/rotas/auth.py`

```diff
 from senpai_backend.api.dependencias import (
     Autenticado,
     PreSessao,
     QualquerSessao,
     Servico,
     apagar_cookie,
     conferir_origem,
-    gravar_cookie,
+    entregar_sessao,
     ip,
 )
@@
+_TOKEN_MOBILE = "Só para o app SenpAI Mobile (ADR 0011): o token vai aqui em vez do cookie"
+
 class EtapaLogin(BaseModel):
     etapa: Literal["configurar_mfa", "verificar_mfa"]
+    token: str | None = Field(default=None, description=_TOKEN_MOBILE)
@@
 class CodigosRecuperacao(BaseModel):
     codigos: list[str]
+    token: str | None = Field(default=None, description=_TOKEN_MOBILE)
@@
 class SessaoAberta(BaseModel):
     status: Literal["autenticado"]
+    token: str | None = Field(default=None, description=_TOKEN_MOBILE)
@@
 @router.post(
     "/login",
+    response_model_exclude_none=True,
@@
 def login(dados: Login, request: Request, response: Response, identidade: Servico) -> EtapaLogin:
     resultado = identidade.login(dados.email, dados.senha, ip(request))
-    gravar_cookie(response, resultado.sessao, _agora(request))
-    return EtapaLogin(etapa=resultado.etapa)
+    token = entregar_sessao(request, response, resultado.sessao, _agora(request))
+    return EtapaLogin(etapa=resultado.etapa, token=token)
@@  (mfa/ativar: mesmo padrão, com response_model_exclude_none=True)
-    gravar_cookie(response, sessao, _agora(request))
-    return CodigosRecuperacao(codigos=codigos)
+    token = entregar_sessao(request, response, sessao, _agora(request))
+    return CodigosRecuperacao(codigos=codigos, token=token)
@@  (mfa/verificar: mesmo padrão, com response_model_exclude_none=True)
-    gravar_cookie(response, identidade.verificar_mfa(auth, dados.codigo), _agora(request))
-    return SessaoAberta(status="autenticado")
+    token = entregar_sessao(request, response, identidade.verificar_mfa(auth, dados.codigo), _agora(request))
+    return SessaoAberta(status="autenticado", token=token)
```

- Os `responses=` de `login`, `mfa/*`, `logout` e `/sessoes` ganham `documentar(400, "credencial-ambigua")`.
- O `logout` continua apagando o cookie. Sem cookie, a resposta só leva um `Set-Cookie` de expiração, o que é inofensivo.

### `api/erros.py`

```diff
     "nao-autenticado": "Autenticação necessária",
+    "credencial-ambigua": "Envie a sessão pelo cookie ou pelo Authorization, não pelos dois",
```

**Observação:** `token_sessao` é usada por todas as rotas autenticadas, então o 400 `credencial-ambigua` pode aparecer em qualquer uma. Proponho documentá-lo só em `auth/*` e citar na ADR que ele vale para todas, em vez de mexer nos `responses=` de todos os routers. Se preferir que cada rota documente o código, o diff cresce em todos os arquivos de `rotas/`.

## 7. Impactos

- **Site (frontend F07):** nenhum, porque não manda `X-Senpai-Cliente` nem `Authorization`.
  - O `openapi.json` ganha o campo opcional `token` em três respostas. Os tipos gerados do frontend mudam (`token?: string`), mas o código do site não usa o campo.
- **Matriz de autorização:** nenhuma operação nova. A matriz continua igual; o que muda é só o meio de levar a credencial.
- **Desempenho:** nenhum; é a mesma consulta pelo SHA-256 do token.

## 8. Testes propostos (`test_api_identidade.py`, PostgreSQL)

1. **Fluxo móvel completo:**
   - login com o cabeçalho do cliente → `etapa` + `token`, sem `Set-Cookie`;
   - `mfa/verificar` com Bearer → `token` da sessão;
   - `GET /me` com Bearer → 200;
   - `logout` com Bearer → 204, e o token passa a dar 401.
2. **Modo desligado:** o mesmo login não traz `token` e grava o cookie (o comportamento de hoje); Bearer → 401.
3. **Sem o cabeçalho do cliente**, com o modo ligado: resposta igual à de hoje (cookie, sem `token`).
4. **Bearer inválido, mal formado** (`Basic`, vazio), **expirado** (relógio + 12 h), **inativo** (+60 min) e **revogado** por `DELETE /auth/sessoes/{id}` feito no site → 401.
5. **Pré-sessão com Bearer** não acessa `/me` (401), como acontece com o cookie.
6. **Cookie e Bearer juntos** → 400 `credencial-ambigua`.
7. **Mutação com Bearer e sem `Origin`** → aceita. Com `Origin` fora da lista → 403 `origem-recusada`. Com cookie e sem `Origin` → continua 403 (regressão do `test_origem`).
8. **Limites:** cinco códigos MFA errados com Bearer revogam a pré-sessão (o mesmo `test_mfa_cinco_erros_revogam_a_pre_sessao`); `muitas-tentativas` no login.
9. **Sessões:** a sessão do app aparece em `/auth/sessoes` (`atual: true` quando listada com o Bearer).
10. **Configuração:** `SENPAI_API_CLIENTE_MOBILE` vazio ou `0` → desligado; `1` → ligado; outro valor → `ValueError`.
11. **Contrato:** `test_openapi` e os tipos do frontend iguais aos gerados.

A cobertura das regras críticas fica completa: há caso positivo, negativo e limite para cada item.

## 9. Riscos

| Risco | Mitigação |
|---|---|
| Token roubado do celular | Fica no Keystore do Android (`flutter_secure_storage`); expira em 12 h, ou em 60 min sem uso; pode ser revogado no site; o banco guarda só o hash |
| Token em log | `logs.py` já não registra cabeçalhos; o app também não registra |
| Ligar o modo sem querer em produção | Desligado por padrão; ligar é uma decisão de ambiente (ADR 0007) |
| Página maliciosa usando Bearer | Não tem o token (não é automático como o cookie); se trouxer `Origin`, ele é conferido |
| Divergência entre o site e o app | Mesma tabela e mesmas regras de sessão; nenhum token novo |

## 10. Rollback

1. Operacional, imediato: `SENPAI_API_CLIENTE_MOBILE=0`. O app passa a receber 401 e pede login; o site não é afetado.
2. Código: `git revert` do commit da issue. Não há migração nem dado novo para desfazer.

## 11. Decisões em aberto para você

- **D1. Duração da sessão no app.** Com os valores de hoje (60 min sem uso, 12 h no máximo), o kendoca digita senha e código MFA quase toda vez que abre o app.
  - **(a) Manter os valores, recomendado para esta issue:** mais simples e mais seguro.
  - **(b) Issue seguinte (A1b), com duração própria para o app** (ex.: 14 dias sem uso, 30 dias no máximo): exige uma coluna `cliente` em `sessao_usuario` (migração) e variáveis novas.
- **D2. Onde documentar `credencial-ambigua`:** só em `auth/*` e na ADR (recomendado), ou em todas as rotas.
