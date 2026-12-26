# Contrato v1: app SenpAI Mobile ↔ Senpai-MS (Preparação Física)

> Situação: **identidade, consentimento e backup existem no Senpai-MS** (A1 e A2, no `main` desde 2026-12-21, PRs #159 e #160); **tarefas, fotos e IA existem com o provedor `falso`** (A3 + A4, issue #3, ADR 0013 de lá, no `main` desde 2026-12-22, PR #165); **o provedor real (A4b) e os limites de uso (A5) continuam propostos**. O app segue este contrato e é testado contra um servidor falso (`test/apoio/servidor_falso.dart`). O Senpai-MS só implementa cada parte depois da aprovação da [proposta](PROPOSTA_SENPAI_MS.md), seguindo o AGENTS.md de lá.
> Rotas usadas pelo app: `lib/senpai/rotas_senpai.dart`, onde cada uma está marcada como `existente` ou `proposta`. Um teste confere a lista com uma cópia das rotas do OpenAPI do Senpai-MS (`contratos/senpai-ms/rotas-openapi.json`).

## 1. Convenções (as mesmas do Senpai-MS)

- Base: `{endereço}/api/v1`. O endereço vem da configuração do ambiente (D-030), nunca fixo no código.
- JSON em `snake_case`. Datas em ISO 8601 UTC.
- **Erros no padrão RFC 9457** (`application/problem+json`), com `codigo` estável e `request_id`. Um 503 ou 429 traz `Retry-After` em segundos.
- **Identificação do cliente:** todo pedido do app leva `X-Senpai-Cliente: senpai-mobile`.
- **Credencial:** `Authorization: Bearer <token da sessão>`. Não há cookie, e por isso não há conferência de `Origin` (A1, ADR 0011 do Senpai-MS). No servidor, o modo precisa estar ligado: `SENPAI_API_CLIENTE_MOBILE=1`.
- Pedidos que criam tarefas exigem `Idempotency-Key` (UUID), como as análises de vídeo de lá.

## 2. Identidade (existente; token no corpo desde a A1)

| Passo | Rota | Corpo | Resposta |
|---|---|---|---|
| 1 | `POST /auth/login` | `{"email","senha"}` | `{"etapa":"verificar_mfa","token":"<pré-sessão>"}` ou `{"etapa":"configurar_mfa"}` |
| 2 | `POST /auth/mfa/verificar` com `Bearer <pré-sessão>` | `{"codigo":"123456"}` (TOTP ou de recuperação) | `{"status":"autenticado","token":"<sessão>"}` |
| 3 | `GET /me` | | perfil existente (`email`, `nome`, ...) |
| sair | `POST /auth/logout` | | 204 |

- **Cliente móvel (A1):** o campo `token` só aparece quando o pedido traz `X-Senpai-Cliente: senpai-mobile`. Para o navegador, nada muda: continua o cookie.
- Se `etapa` = `configurar_mfa`, o app pede para ativar o MFA pelo site, onde está o QR code.
- 401 numa chamada autenticada faz o app apagar a credencial local.

## 3. Consentimento (existente desde a A2, ADR 0012 do Senpai-MS)

| Rota | Corpo/Resposta |
|---|---|
| `GET /termos` (pública) | lista de termos; o da IA tem `"chave":"preparacao-ia","publico":"titular"`, com `versao`, `titulo` e `texto` |
| `GET /me/consentimentos` | `[{"id","finalidade","versao_termo","concedido_em","revogado_em"}]` (só os pessoais) |
| `POST /me/consentimentos` | `{"finalidade":"preparacao-ia","versao_termo":"<versão de /termos>"}` → 201, ou 200 se já havia um vigente nessa versão. Outra versão → `409 termo-desatualizado` |
| `DELETE /me/consentimentos/{id}` | 204 (revoga; o registro fica). Já revogado → `409 consentimento-encerrado`; de outra pessoa → 404 |

- O consentimento é do próprio usuário: os dados de preparação física não pertencem a um dojo.
- **O texto e a versão do termo vêm do servidor** (`GET /termos`). O app busca o termo uma vez por execução e o mostra antes de autorizar. Sem o termo, não autoriza.
- Se o termo mudar, o consentimento antigo deixa de valer: o app mostra o novo e pede para autorizar de novo. "Retirar" revoga todos os vigentes da IA.
- Menor de idade: `403 consentimento-do-responsavel` (o fluxo pelo responsável fica para a A2b).
- Sem consentimento ativo na versão vigente, as rotas de IA responderão `403 consentimento-ausente` (A4).

## 4. Tarefas (existente desde a A3, ADR 0013 do Senpai-MS)

- `POST` de IA, com `Idempotency-Key` → `202` e a tarefa; a mesma chave com o mesmo pedido devolve a tarefa com `200`, e com outro pedido, `409 idempotencia-conflito`. No máximo 3 abertas por pessoa (`429 fila-cheia`).
- `GET /me/tarefas/{id}` → `{"id","tipo","situacao","erro","resultado","criada_em","concluida_em"}`:
  - `tipo` ∈ `ia-ficha | ia-leitura`; as tarefas de dojo não aparecem aqui (404);
  - `situacao` ∈ `pendente | executando | concluida | falhou | cancelada`, os mesmos valores do `TarefaSaida` de lá;
  - `resultado` só vem preenchido quando a tarefa está concluída, e some 24 h depois;
  - `erro` é o código em texto quando a tarefa falhou: `ia-resposta-invalida`, `consentimento-ausente`, `termo-desatualizado`, `foto-indisponivel`, `tentativas-esgotadas` ou `erro-interno`. O app ainda aceita o objeto `{"codigo"}` da proposta antiga.
- `POST /me/tarefas/{id}/cancelar` → `200` e a tarefa: pendente vira `cancelada`; em execução, fica o pedido, e o trabalhador para antes de gravar o resultado. Tarefa encerrada: `409 tarefa-encerrada`.
- Com a IA desligada no servidor, o `POST` responde `503 ia-indisponivel`.
- O app consulta a cada 2 s, por no máximo 3 min.

## 5. Gerar ficha com IA (existente desde a A3 + A4, com o provedor `falso`)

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
- O servidor recusa campos a mais no pedido e no perfil (`422 entrada-invalida`), confere a resposta contra este esquema e tira os exercícios fora do catálogo, com o aviso "Exercícios fora do catálogo foram retirados.".
- O provedor `falso` (dev e testes) devolve "Ficha de teste" com até 4 itens do catálogo e evita os que citam uma região sensível; `#falhar` no pedido simula a resposta inválida.
- **O app valida tudo de novo** (D-032):
  - item fora do catálogo ou fora dos limites sai, com aviso;
  - valores ausentes usam o padrão do objetivo;
  - a ficha abre no editor (origem `ia`) e só é salva quando o kendoca confirma.

## 6. Ler ficha com IA (existente desde a A3 + A4, com o provedor `falso`)

1. `POST /me/preparacao/fotos` com `{"sha256","tamanho_bytes","tipo_midia"}` (`image/jpeg`, `image/png` ou `image/webp`; até 8 MB por padrão, `413 objeto-grande`) → `201 {"foto":{"id","situacao"},"envio":{"url","metodo":"PUT","expira_em"}}`. É o mesmo `UrlSaida` dos vídeos, válido por 15 min.
2. `PUT {envio.url}` com os bytes da foto, sem credencial → 204. Em dev, a URL é relativa ao servidor da API; na nuvem, pode ser uma URL pré-assinada de S3 ou de Blob, e o app não muda.
3. `POST /me/preparacao/fotos/{id}/concluir` → 200. O servidor confere o tamanho e o SHA-256 (`422 objeto-divergente`); antes do envio, `409 foto-nao-enviada`.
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

- A foto serve a uma leitura só (`409 foto-indisponivel` na segunda) e é apagada logo depois dela, com sucesso, falha ou cancelamento; a parada é apagada em até 24 h.
- O resultado cai na mesma tela de revisão da leitura no aparelho, com as dúvidas destacadas.

## 7. Uso da IA (proposta A5)

`GET /me/preparacao/ia/uso` → `{"fichas":{"usadas":1,"limite":10},"leituras":{"usadas":0,"limite":10},"renova_em":"..."}`

Acima do limite, a tarefa responde `429 limite-ia` com `Retry-After`.

## 8. Backup na nuvem (existente desde a A2)

| Rota | Cabeçalhos | Resposta |
|---|---|---|
| `GET /me/preparacao/backup/versao` | | `{"versao","atualizado_em","tamanho_bytes"}` ou 404 |
| `GET /me/preparacao/backup` | | `{"versao","atualizado_em","tamanho_bytes","documento":{...senpai.treino v1...}}` |
| `PUT /me/preparacao/backup` | `If-None-Match: *` (primeiro envio) ou `If-Match: "<versao>"` | `{"versao","atualizado_em","tamanho_bytes"}`: 201 no primeiro envio, 200 nos seguintes. Versão diferente → `412 versao-divergente`; sem cabeçalho → `428 versao-ausente`; formato errado → `422 documento-invalido`; grande demais → `413 objeto-grande` |

- A `versao` é um texto opaco (`"1"`, `"2"`...) e volta também no `ETag`. As respostas vêm com `Cache-Control: no-store`.
- O `documento` é o mesmo backup `senpai.treino` (schemaVersion 1) da exportação em arquivo. O servidor guarda o documento inteiro, confere só `formato` e `schemaVersion` e não interpreta o resto. O limite é `SENPAI_PREPARACAO_BACKUP_MAX_MB` (padrão 5 MB).
- Só a própria pessoa lê e grava. O backup entra na exportação de dados e sai na exclusão da conta. Menor de idade: `403 consentimento-do-responsavel`.
- **Conflito:** outro celular enviou depois. O kendoca escolhe entre substituir o que está na nuvem e baixar primeiro. Baixar **junta** o backup com os dados do celular e não apaga nada (D-018).

## 9. Celular na conta como câmera (F08-08f do Senpai-MS, issue #256, PR #257)

> No `main` do Senpai-MS desde 2026-12-26 (merge `c563586`). Exige `SENPAI_API_CLIENTE_MOBILE=1` e o gateway ligado.

| Rota | Corpo | Resposta |
|---|---|---|
| `PUT /me/cameras/{camera_id}` | `{"nome","estado","ip","porta"}`; `estado` ∈ `pronta \| pausada`; `nome` até 40 caracteres; `porta` de 1024 a 65535 | `{"renovar_em_s","expira_em","em_uso"}` |
| `DELETE /me/cameras/{camera_id}` | | 204 |

- `camera_id` é um UUID sorteado na instalação, fora do backup do Android.
- O app anuncia ao ligar (com o vídeo já saindo), pausar, voltar e trocar de IP, e renova a cada `renovar_em_s`. Sem renovação por 45 s, a câmera sai da lista.
- Um pedido por vez, sempre com o estado mais novo: o `DELETE` sai depois do último `PUT`.
- Erros: 401 para de tentar e pede login. `403 so-no-app`, `409 limite-cameras`, `422 endereco-recusado` e 503 mostram o motivo, e o app tenta de novo no prazo da renovação. Sem resposta, tenta de novo em 5 s.
- Numa pausa longa, o Android congela o app e a renovação para: a câmera sai da lista e reaparece na volta.

## 10. Versionamento

- `versao` no corpo dos pedidos de IA. Mudança incompatível = versão 2, e o servidor aceita as duas durante a transição.
- Campos novos opcionais não mudam a versão. O app ignora campos que não conhece.
