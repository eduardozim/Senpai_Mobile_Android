# Proposta ao Senpai-MS: trilha "SenpAI Mobile, Preparação Física"

> Situação: **rascunho para o responsável** (F4-B, 2026-12-20). Nada foi alterado no Senpai-MS.
> Pelo AGENTS.md de lá, cada item abaixo vira uma issue com objetivo, arquivos, diff, riscos, testes e rollback, e precisa de aprovação explícita antes de qualquer escrita. Este documento é o texto de partida para essas issues e ADRs.
> Contrato detalhado: [CONTRATO_SENPAI_MS.md](CONTRATO_SENPAI_MS.md). Lado do app: pronto e testado contra um servidor falso (F4-A).

## Contexto

O app Flutter SenpAI Mobile tem um módulo de preparação física que funciona sem internet: fichas, sessões, progressão, testes e leitura de ficha impressa. Ele pede três recursos online opcionais:

1. montar uma ficha com IA;
2. ler uma ficha impressa com IA;
3. guardar um backup na nuvem.

A decisão D-002 do app impede que uma chave de IA fique no APK. Por isso o Senpai-MS passa a ser o servidor do app (D-007 do app).

**O que o Senpai-MS já tem e será reaproveitado:**
- identidade com argon2id e MFA obrigatório;
- erros RFC 9457 com `codigo`;
- fila no PostgreSQL com idempotência;
- envio de objetos em três passos (`UrlSaida`);
- consentimento com versão do termo;
- matriz de autorização testada por operação;
- logs JSON sem corpo;
- o plano AWS na F12, com o Azure por adaptadores.

**O que falta:**
- autenticação para um cliente que não é navegador;
- um domínio de preparação física do próprio usuário;
- um adaptador de LLM.

## A1. ADR: autenticação de cliente móvel

- **Problema:** a sessão vai hoje só no cookie `senpai_sessao` (HttpOnly, SameSite=Strict), e toda mutação exige `Origin` em `SENPAI_API_ORIGENS`. Um app nativo não tem `Origin` confiável nem um cookie jar seguro.
- **Proposta:**
  - **Mesma sessão opaca, sem tokens novos:**
    - quando o pedido traz `X-Senpai-Cliente: senpai-mobile`, o `login` e o `mfa/verificar` devolvem o token no corpo, além de não definirem o cookie;
    - o token é aceito em `Authorization: Bearer`;
    - expiração, revogação e a lista de sessões (`/me/sessoes`) continuam as mesmas;
    - a sessão aparece como "SenpAI Mobile".
  - **Sem conferência de `Origin` com Bearer:** a proteção de `Origin` existe contra CSRF, que depende de cookie enviado automaticamente. Um Bearer não é enviado automaticamente. Um pedido com cookie **e** Bearer é recusado (`credencial-ambigua`).
  - **MFA obrigatório**, sem mudança. A ativação do MFA continua pelo site; o app só verifica.
  - **Limite de tentativas:** o mesmo `muitas-tentativas`.
- **Riscos:**
  - token roubado do aparelho: fica no Keystore do Android; a sessão pode ser revogada no site e tem expiração;
  - log acidental do cabeçalho: os logs já não registram cabeçalhos.
- **Testes:**
  - matriz: Bearer válido, inválido, expirado, revogado;
  - cookie e Bearer juntos;
  - Bearer sem `Origin` numa mutação;
  - o navegador continua exigindo `Origin`.
- **Rollback:** desligar o modo `mobile` por configuração (`SENPAI_API_CLIENTE_MOBILE=false`).

## A2. ADR: domínio `preparacao` do próprio usuário

- **Dados por usuário, não por dojo:**
  - rotas em `/api/v1/me/...`;
  - RLS por `usuario_id`;
  - o professor não vê nada por padrão;
  - o compartilhamento com o professor reaproveita `compartilhamentos` numa etapa futura (F4-C do app).
- **Consentimento do próprio usuário:**
  - `GET/POST /me/consentimentos` e `DELETE /me/consentimentos/{id}`;
  - finalidade `preparacao-ia`, termo `preparacao-ia-v1`;
  - menores: segue a regra de responsáveis que já existe (o consentimento do menor exige o do responsável), e a aplicação da regra a esta finalidade precisa ser confirmada pelo responsável pelo produto.
- **Backup:**
  - tabela `preparacao_backup` (`usuario_id` PK, `versao`, `documento` JSONB até 5 MB, `atualizado_em`);
  - `GET`/`PUT /me/preparacao/backup` com `If-Match`/`If-None-Match` (412/428);
  - o servidor valida só `formato = "senpai.treino"` e `schemaVersion = 1`;
  - entra na exportação (`/me/exportacao`) e na exclusão de conta da LGPD que já existem.
- **Matriz de autorização:** uma linha por operação, só o próprio usuário. Um administrador **não** lê o conteúdo.
- **Rollback:** a migração alembic tem downgrade que remove as tabelas novas.

## A3. Tarefas e fotos do usuário

- **Tarefas:**
  - `GET /me/tarefas/{id}` e `POST /me/tarefas/{id}/cancelar`;
  - reaproveita a fila (SKIP LOCKED) com um tipo novo de tarefa (`ia-ficha`, `ia-leitura`);
  - o resultado fica guardado por 24 h.
- **Fotos:**
  - `POST /me/preparacao/fotos`, depois `PUT` na `UrlSaida` e `POST .../concluir`;
  - o mesmo armazenamento cifrado dos vídeos;
  - limite de 8 MB e `image/jpeg|png|webp`;
  - a foto é **apagada** quando a tarefa termina (ou em até 24 h).
- **Idempotência:** `Idempotency-Key` obrigatório nos POST de IA (`chave-idempotencia-ausente`, `idempotencia-conflito`).
- **Admissão:** `503 servidor-ocupado` com `Retry-After` quando a fila estiver cheia.

## A4. ADR: IA (LLM) por adaptador, preparada para AWS e Azure

- **Domínio sem SDK de nuvem**, como exige o TECH_STACK:

```python
class ProvedorLlm(Protocol):
    def gerar_ficha(self, pedido: PedidoFicha) -> RespostaFicha: ...     # Pydantic v2
    def ler_ficha(self, foto: bytes, tipo: str, catalogo: list[ItemCatalogo]) -> RespostaLeitura: ...
```

- **Implementações, escolhidas por `SENPAI_LLM_PROVEDOR`:**

| Valor | Onde | Cliente (SDK oficial `anthropic` em Python; confirmar classes e parâmetros na implementação) | Credencial |
|---|---|---|---|
| `anthropic` | dev, homologação | `anthropic.Anthropic()` | `ant auth login` no PC de dev; no servidor, chave em segredo |
| `bedrock` | prod AWS (F12) | cliente Bedrock do SDK (endpoint bedrock-mantle) | papel IAM da carga de trabalho, sem chave guardada |
| `foundry` | Azure (futuro) | cliente Foundry do SDK | identidade gerenciada ou segredo no Key Vault |
| `falso` | testes e CI | respostas fixas | nenhuma |

- **Modelo:** `claude-opus-5-5`, configurável em `SENPAI_LLM_MODELO`.
  - Pensamento adaptativo com `effort` explícito, a medir: `medium` para começar.
  - **Saída estruturada** com o esquema do contrato (seções 5 e 6) e validação Pydantic antes de gravar o resultado.
  - Visão (imagem em base64) para a leitura.
- **Recusa do modelo:**
  - na API direta, `fallbacks: "default"` (beta `server-side-fallback-2026-07-01`);
  - no Bedrock e no Foundry, o middleware de fallback do SDK, do lado do cliente;
  - a resposta inválida ou recusada vira `falhou` com `ia-resposta-invalida`.
- **Validação no servidor:**
  - `exercicio_id` precisa estar no catálogo enviado;
  - limites iguais aos do app;
  - no máximo 12 itens.
- **O prompt de sistema:**
  - pede só exercícios do catálogo e respeita regiões sensíveis, restrições e a semana de shiai;
  - não diagnostica;
  - usa *prompt caching* no trecho fixo (instruções e esquema).
- **Privacidade:**
  - sem nome, e-mail ou id no conteúdo enviado ao modelo;
  - o pedido e a resposta não vão para os logs (só tokens, latência e `codigo`);
  - os dados não são usados para treinamento (regra do AGENTS.md).
- **Custo estimado, a medir antes de liberar:**
  - ficha: cerca de 4 mil tokens de entrada e de 2 a 5 mil de saída e pensamento, ou seja, **US$ 0,05 a 0,12**;
  - leitura: **US$ 0,04 a 0,08**;
  - os preços do Bedrock são próprios da AWS.
- **Segredos:**
  - hoje, `.env` (ignorado pelo Git);
  - F12: AWS Secrets Manager ou papel IAM;
  - Azure: Key Vault ou identidade gerenciada (ADR 0007).
- **Nenhum recurso pago** é criado sem a aprovação do responsável.

## A5. Limites de uso (liga com a F10)

- `GET /me/preparacao/ia/uso`.
- Limites diários por usuário em configuração (`SENPAI_LLM_LIMITE_FICHAS_DIA=10`, `..._LEITURAS_DIA=10`), com `429 limite-ia`.
- Na F10, os limites passam para as cotas do plano.

## Prontidão para a nuvem (resumo)

| Peça | Dev hoje | AWS (F12) | Azure (futuro) |
|---|---|---|---|
| Endereço da API | IP do PC (configurável no app, build de depuração) | CloudFront ou ALB com HTTPS | Front Door ou App Gateway com HTTPS |
| Fotos | armazenamento local cifrado + `UrlSaida` | S3 + URL pré-assinada | Blob + SAS |
| Banco | PostgreSQL (Compose) | RDS | Azure Database for PostgreSQL |
| IA | API do Claude | Bedrock | Foundry |
| Segredos | `.env` | Secrets Manager e papel IAM | Key Vault e identidade gerenciada |
| Logs | JSON em stdout | CloudWatch | Azure Monitor |

O app não muda entre as colunas: só o endereço base (`--dart-define=SENPAI_AMBIENTE=prod --dart-define=SENPAI_URL=https://...`).

## Ordem sugerida das issues

1. A1 (autenticação móvel): destrava o resto e é pequena.
2. A2 (domínio, consentimento e backup): sem IA, sem custo.
3. A3 + A4 com o provedor `falso`: fluxo completo de ponta a ponta sem custo.
4. A4 com `anthropic` em dev, com medição de custo e aprovação.
5. A5 (limites), e depois Bedrock na F12.

Cada passo é testado com o app real (T4.7). A cópia das rotas do OpenAPI no app (`contratos/senpai-ms/rotas-openapi.json`) é atualizada, e as rotas mudam de `proposta` para `existente` em `lib/senpai/rotas_senpai.dart`.
