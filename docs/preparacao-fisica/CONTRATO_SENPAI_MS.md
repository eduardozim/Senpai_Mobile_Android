# Contrato v1: app SenpAI Mobile ↔ Senpai-MS (Preparação Física)

> Situação: **proposto** (F4-A, 2026-12-20). O app já segue este contrato, testado contra um servidor falso (`test/apoio/servidor_falso.dart`). O Senpai-MS só o implementa depois da aprovação da [proposta](PROPOSTA_SENPAI_MS.md), seguindo o AGENTS.md de lá.
> Rotas usadas pelo app: `lib/senpai/rotas_senpai.dart`, onde cada uma está marcada como `existente` ou `proposta`. Um teste confere a lista com uma cópia das rotas do OpenAPI do Senpai-MS (`contratos/senpai-ms/rotas-openapi.json`).

## 1. Convenções (as mesmas do Senpai-MS)

- Base: `{endereço}/api/v1`. O endereço vem da configuração do ambiente (D-030), nunca fixo no código.
- JSON em `snake_case`. Datas em ISO 8601 UTC.
- **Erros no padrão RFC 9457** (`application/problem+json`), com `codigo` estável e `request_id`. Um 503 ou 429 traz `Retry-After` em segundos.
- **Identificação do cliente:** todo pedido do app leva `X-Senpai-Cliente: senpai-mobile`.
- **Credencial:** `Authorization: Bearer <token da sessão>`. Não há cookie, e por isso não há conferência de `Origin` (proposta A1).
- Pedidos que criam tarefas exigem `Idempotency-Key` (UUID), como as análises de vídeo de lá.

## 2. Identidade (rotas existentes, ajuste proposto em A1)

| Passo | Rota | Corpo | Resposta |
|---|---|---|---|
| 1 | `POST /auth/login` | `{"email","senha"}` | `{"etapa":"verificar_mfa","token":"<pré-sessão>"}` ou `{"etapa":"configurar_mfa"}` |
| 2 | `POST /auth/mfa/verificar` com `Bearer <pré-sessão>` | `{"codigo":"123456"}` (TOTP ou de recuperação) | `{"status":"autenticado","token":"<sessão>"}` |
| 3 | `GET /me` | | perfil existente (`email`, `nome`, ...) |
| sair | `POST /auth/logout` | | 204 |

- **Ajuste proposto:** o campo `token` só aparece quando o pedido traz `X-Senpai-Cliente: senpai-mobile`. Para o navegador, nada muda: continua o cookie.
- Se `etapa` = `configurar_mfa`, o app pede para ativar o MFA pelo site, onde está o QR code.
- 401 numa chamada autenticada faz o app apagar a credencial local.

## 3. Consentimento (proposta A2)

| Rota | Corpo/Resposta |
|---|---|
| `GET /me/consentimentos` | `[{"id","finalidade","versao_termo","concedido_em","revogado_em"}]` |
| `POST /me/consentimentos` | `{"finalidade":"preparacao-ia","versao_termo":"preparacao-ia-v1"}` → 201 |
| `DELETE /me/consentimentos/{id}` | 204 (revoga; o registro fica) |

- O consentimento é do próprio usuário: os dados de preparação física não pertencem a um dojo.
- Sem consentimento ativo na versão vigente, as rotas de IA respondem `403 consentimento-ausente` (ou `termo-desatualizado`).
- O texto do termo fica em `lib/treino/ia/contrato_ia.dart` (`termoIa`). Se o texto mudar, a versão muda também.

## 4. Tarefas (proposta A3)

- `POST` de IA → `202 {"id","situacao":"pendente"}`.
- `GET /me/tarefas/{id}` → `{"id","situacao","resultado"?,"erro"?}`:
  - `situacao` ∈ `pendente | executando | concluida | falhou | cancelada`, os mesmos valores do `TarefaSaida` de lá;
  - `resultado` só aparece quando a tarefa está concluída;
  - `erro` é `{"codigo"}` quando a tarefa falhou: `ia-indisponivel`, `ia-resposta-invalida` ou `limite-ia`.
- `POST /me/tarefas/{id}/cancelar` → 204.
- O app consulta a cada 2 s, por no máximo 3 min.

## 5. Gerar ficha com IA (proposta A3/A4)

`POST /me/preparacao/ia/fichas`

```json
{
  "versao": 1,
  "pedido": "texto livre, até 500 caracteres",
  "foco": "explosao | null",
  "perfil": {
    "graduacao": "2º dan", "dias_keiko": [2,4], "dias_keiko_forte": [4], "dias_treino": [1,3,5],
    "duracao_sessao_min": 45, "equipamentos": ["halteres"], "regioes_sensiveis": ["aquiles"],
    "restricoes": "texto livre ou null", "dias_ate_shiai": 12
  },
  "catalogo": [{"id":"cat-salto-caixa","nome":"Salto na caixa","sinonimos":["box jump"],
                "categoria":"pliometria","medida":"repeticoes","unilateral":false}]
}
```

Resultado (`resultado` da tarefa; é o esquema da saída estruturada do modelo):

```json
{
  "nome": "até 60 caracteres",
  "explicacao": "até 1000 caracteres, por que esta ficha",
  "avisos": ["até 10 avisos curtos"],
  "itens": [{
    "exercicio_id": "id do catálogo enviado",
    "objetivo": "forca | velocidade | resistencia | prevencao",
    "series": 3, "alvo": 8, "faixa_min": 6, "faixa_max": 8,
    "carga_kg": null, "descanso_s": 90, "grupo": null
  }]
}
```

- No máximo 12 itens. `grupo` marca bi-set/tri-set (D-027).
- **O app valida tudo de novo** (D-032):
  - item fora do catálogo ou fora dos limites sai, com aviso;
  - valores ausentes usam o padrão do objetivo;
  - a ficha abre no editor (origem `ia`) e só é salva quando o kendoca confirma.

## 6. Ler ficha com IA (proposta A3/A4)

1. `POST /me/preparacao/fotos` com `{"sha256","tamanho_bytes","tipo_midia":"image/jpeg"}` → `201 {"foto":{"id",...},"envio":{"url","metodo":"PUT","expira_em"}}`. É o mesmo `UrlSaida` dos vídeos.
2. `PUT {envio.url}` com os bytes da foto, sem credencial → 204. Em dev, a URL é relativa ao servidor da API; na nuvem, pode ser uma URL pré-assinada de S3 ou de Blob, e o app não muda.
3. `POST /me/preparacao/fotos/{id}/concluir` → 200. O servidor confere o tamanho e o SHA-256 (`objeto-divergente`).
4. `POST /me/preparacao/ia/leituras` com `{"versao":1,"foto_id","catalogo":[...]}` → 202 e uma tarefa.

Resultado:

```json
{
  "titulo": "texto ou null",
  "itens": [{
    "texto_original": "Remada curvada 3x10 20kg", "nome_lido": "Remada curvada",
    "exercicio_id": "cat-remada ou null", "series": 3, "alvo": 10, "faixa_min": null, "faixa_max": null,
    "carga_kg": 20, "descanso_s": 60, "cada_lado": false, "grupo": null, "confianca": 0.95
  }],
  "ignoradas": ["linhas que não são exercício"],
  "varias_fichas": false
}
```

- A foto é apagada depois da leitura: ao concluir a tarefa ou em até 24 h.
- O resultado cai na mesma tela de revisão da leitura no aparelho, com as dúvidas destacadas.

## 7. Uso da IA (proposta A5)

`GET /me/preparacao/ia/uso` → `{"fichas":{"usadas":1,"limite":10},"leituras":{"usadas":0,"limite":10},"renova_em":"..."}`

Acima do limite, a tarefa responde `429 limite-ia` com `Retry-After`.

## 8. Backup na nuvem (proposta A2)

| Rota | Cabeçalhos | Resposta |
|---|---|---|
| `GET /me/preparacao/backup/versao` | | `{"versao","atualizado_em"}` ou 404 |
| `GET /me/preparacao/backup` | | `{"versao","atualizado_em","documento":{...senpai.treino v1...}}` |
| `PUT /me/preparacao/backup` | `If-None-Match: *` (primeiro envio) ou `If-Match: "<versao>"` | `{"versao","atualizado_em"}`. Versão diferente → `412 versao-divergente`; sem cabeçalho → `428` |

- O `documento` é o mesmo backup `senpai.treino` (schemaVersion 1) da exportação em arquivo. O servidor guarda o documento inteiro e não interpreta o conteúdo; o tamanho máximo proposto é 5 MB.
- **Conflito:** outro celular enviou depois. O kendoca escolhe entre substituir o que está na nuvem e baixar primeiro. Baixar **junta** o backup com os dados do celular e não apaga nada (D-018).

## 9. Versionamento

- `versao` no corpo dos pedidos de IA. Mudança incompatível = versão 2, e o servidor aceita as duas durante a transição.
- Campos novos opcionais não mudam a versão. O app ignora campos que não conhece.
