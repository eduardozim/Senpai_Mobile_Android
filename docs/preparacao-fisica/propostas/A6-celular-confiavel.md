# Proposta A6: celular confiável (digital no lugar do código do MFA)

> **Situação:** aprovada pelo responsável em 2026-12-27, com as decisões da seção 9. Contrato fechado com a trilha Senpai-MS em 2026-12-27 (seção 10). Implementada nos dois lados: no Senpai-MS, PR #289 (`d84b02e`); no app, branch `feat/celular-confiavel`. Conferida no celular real.
> Código lido para esta proposta: Senpai-MS `Dev`, commit `31557b4`, só leitura.

## 1. Objetivo

Depois de 1 h sem uso, ou quando a sessão chega ao limite de 12 h, o app pede a senha e o código do autenticador. O kendoca precisa trocar de aplicativo para copiar o código. A proposta é que, num celular já confirmado com o código, a digital valha como segundo fator.

Continuam dois fatores: a senha e a posse do celular, provada por uma chave que só a digital libera.

**Fora do escopo:** entrar sem senha, passkeys, iOS, mudar a duração da sessão e usar a digital no site.

## 2. O que muda para o kendoca

| Situação | Hoje | Com a proposta |
|---|---|---|
| Primeiro login no celular | Senha + código | Igual; depois o app oferece "Usar a digital neste celular" |
| 15 min a 1 h sem uso | Senha | Igual |
| Mais de 1 h sem uso, ou 12 h de sessão | Senha + código | Senha + digital |
| Digital falhou, foi cancelada ou mudou | - | Senha + código |
| 30 dias desde o último registro | - | Senha + código; o app registra o celular de novo |
| Sem servidor | Senha, só o que é local | Igual |

## 3. Contrato

Todas as rotas ficam em `/api/v1`. As marcadas "só app" exigem o modo móvel ligado e `X-Senpai-Cliente: senpai-mobile`; fora disso, 403 `so-no-app`, como nas câmeras.

| Rota | Quem usa | Sessão |
|---|---|---|
| `POST /me/celulares` | só app | `ativa`, aberta com o código do autenticador há no máximo 10 min |
| `GET /me/celulares` | só o site | `ativa` |
| `DELETE /me/celulares/{celular_id}` | site e app | `ativa` |
| `POST /auth/mfa/celular/desafio` | só app | `pendente_mfa` |
| `POST /auth/mfa/celular/verificar` | só app | `pendente_mfa` |

### 3.1 Registrar: `POST /me/celulares`

```json
{"nome": "Motorola Edge 50 Pro", "chave_publica": "<base64>", "assinatura": "<base64>", "substitui_id": "<uuid>"}
```

- `chave_publica`: EC P-256, em SubjectPublicKeyInfo (DER): 91 bytes, 124 caracteres. Outra curva ou outro formato: 422 `entrada-invalida`.
- `chave_publica` e `assinatura`: base64 comum, com `=` e sem quebras de linha (`Base64.NO_WRAP`).
- `assinatura`: prova de que o app tem a chave (seção 3.4, texto de registro).
- `nome`: 1 a 60 caracteres, sem quebras de linha nem caracteres de controle; escolhido pela pessoa ou o modelo do aparelho.
- `substitui_id` (opcional): remove, na mesma operação, o registro anterior da mesma conta, que deixa de ocupar vaga. Se ele não existir, já tiver sido removido ou for de outra conta, o campo é ignorado.
- **Mesma chave de novo** (rede que caiu): valem as mesmas conferências, e a resposta é o registro válido que já existe, com 201, sem mudar a validade. Isso é visto antes do limite de 3. Se o registro dessa chave venceu ou foi removido, cria-se outro.
- **201:** `{"id": "<uuid>", "nome": "...", "criado_em": "...", "expira_em": "..."}`, com validade de 30 dias.

| Erro | Quando |
|---|---|
| 403 `confirmacao-antiga` | A sessão não foi aberta com o código do autenticador, ou foi há mais de 10 min |
| 409 `limite-de-celulares` | Já há 3 celulares válidos |
| 422 `entrada-invalida` | Chave ou assinatura inválida |

### 3.2 Listar e remover

- `GET`: lista de `{id, nome, criado_em, ultimo_uso_em, expira_em}`, só dos válidos. A chave pública não aparece.
- `DELETE`: 204. Celular de outra conta, removido ou inexistente: 404 `celular-nao-encontrado`.
- Remover ou substituir um celular também encerra as outras sessões ligadas a ele: as abertas pela digital e as que o registraram. A sessão que fez o pedido continua.
- Quem entra pelo código sem registrar o celular de novo tem uma sessão que não fica ligada a ele. Num roubo, é preciso remover o celular e encerrar as sessões; o site avisa.

### 3.3 Entrar

1. `POST /auth/login`, sem mudança: `{"etapa": "verificar_mfa", "token": "<pré-sessão>"}`.
2. `POST /auth/mfa/celular/desafio` com `{"celular_id": "<uuid>"}`.
   - **200:** `{"desafio": "<base64url de 32 bytes>", "expira_em": "..."}`, com validade de 2 min.
   - O desafio vai sem `=`: 43 caracteres. O app assina o texto recebido, sem decodificar.
   - Um desafio novo substitui o anterior da mesma pré-sessão.
   - Celular removido, vencido ou de outra conta: 404 `celular-nao-encontrado`. O app apaga a chave e pede o código.
3. A pessoa usa a digital, e o app assina.
4. `POST /auth/mfa/celular/verificar` com `{"celular_id": "<uuid>", "assinatura": "<base64>"}`.
   - **200:** `{"status": "autenticado", "token": "<sessão>"}`, igual a `mfa/verificar`.
   - 401 `assinatura-invalida`: assinatura errada ou malformada, ou `celular_id` diferente do usado no desafio. Conta como tentativa.
   - 401 `desafio-vencido`: desafio vencido, já usado ou não pedido. Não conta como tentativa.
   - 404 `celular-nao-encontrado`: o celular foi removido ou venceu depois do desafio. Não conta como tentativa.
   - 429 `muitas-tentativas`: os limites de hoje.

Regras:
- O desafio é gasto em qualquer resposta de `verificar`, certa ou errada.
- `assinatura-invalida` conta em `tentativas_mfa` e no limite da conta, como um código errado.
- `mfa/verificar` continua valendo na mesma pré-sessão: é o botão "Usar código".
- Ordem das conferências em `verificar`:
  1. MFA ativo na conta; senão, 409 `mfa-nao-configurado`;
  2. desafio pedido, não usado e no prazo; senão, 401 `desafio-vencido`;
  3. `celular_id` igual ao do desafio; senão, 401 `assinatura-invalida`, que conta como tentativa;
  4. celular ainda válido; senão, 404 `celular-nao-encontrado`;
  5. assinatura; se errada, 401 `assinatura-invalida`, que conta como tentativa.

### 3.4 Textos assinados

ECDSA P-256 com SHA-256, assinatura em DER. O texto é UTF-8, com as linhas separadas por `\n` e sem quebra no fim.

Entrar (`desafio` exatamente como veio na resposta; `celular_id` em minúsculas, com hífens):

```
senpai-celular-v1
entrar
<celular_id>
<desafio>
```

Registrar (`resumo` é o SHA-256 do texto do token da sessão atual em UTF-8, em hexadecimal minúsculo, como o servidor já guarda; `chave_publica` como vai no corpo):

```
senpai-celular-v1
registrar
<resumo>
<chave_publica>
```

O `resumo` prende a assinatura à sessão, então o registro dispensa um desafio próprio. A segunda linha impede que uma assinatura de registro sirva para entrar.

## 4. Senpai-MS

- **Migração:**
  - tabela `celular_confiavel`: `id`, `usuario_id`, `nome`, `chave_publica`, `criado_em`, `ultimo_uso_em`, `expira_em`, `removido_em`;
  - em `sessao_usuario`: `fator` (`codigo`, `recuperacao`, `celular`, ou nulo nas sessões antigas e sem MFA), `celular_id`, `desafio` e `desafio_expira_em`.
  - O desafio é guardado inteiro: o servidor precisa dele para remontar o texto assinado.
  - O desafio cabe na pré-sessão, que já é travada na leitura (X1); não precisa de tabela própria.
- **Registro só com `fator = codigo`:** `mfa/verificar` com TOTP e `mfa/ativar`. Um código de recuperação ou outro celular não autorizam um celular novo.
- **Remoção automática de todos os celulares:** redefinição da senha, reinício do MFA (pela pessoa ou pela administração) e exclusão da conta, o que muda também a função de exclusão do banco. Conta suspensa já é recusada no login.
- **Reautenticação** (exclusão da conta e reinício do MFA): sem mudança, só com o código.
- **Auditoria:** celular registrado, removido, entrada aceita e recusada, só com o ID do usuário, como hoje.
- **E-mail** a cada celular registrado, com o nome dele e como removê-lo.
- **Porta 8443** (`celular.conf`): incluir `POST /me/celulares`, `DELETE /me/celulares/{id}` e as duas rotas `/auth/mfa/celular/*`.
- **Site, em Conta:** lista de celulares confiáveis com "Remover".
- **Documentos:** adendo ao ADR 0011 (a decisão 6 prevê só o código), matriz de autorização, exportação dos dados da conta, `openapi.json` e tipos do frontend.
- **Dependência nova:** nenhuma; `cryptography` já está no projeto.

## 5. App

- **Chave:** Android Keystore, EC P-256, só para assinar, não exportável, no StrongBox quando houver. Exige biometria forte (Classe 3) a cada uso e é invalidada quando uma digital é cadastrada. PIN e padrão não a liberam.
- **Rosto:** só se o Android o classificar como biometria forte.
- **Entrada:** depois da senha, abre o pedido da digital quando há chave válida. "Usar código" fica sempre disponível.
- **Digital nova no Android:** a chave antiga é invalidada. Depois de entrar com o código, o app cria outra e registra com `substitui_id`.
- **Configurações:** ligar e desligar "Usar a digital neste celular". Desligar apaga a chave e remove o celular no servidor.
- **"Sair"** mantém a confiança. **"Usar outra conta"** apaga a chave; sem sessão, o registro no servidor vence sozinho ou é removido pelo site.
- **Servidor sem estas rotas:** o app continua pedindo o código.
- **Sem servidor:** nada muda. A digital não abre o app sozinha.

## 6. Riscos

| Risco | Mitigação |
|---|---|
| Celular roubado | Precisa da senha e da digital; a pessoa remove o celular pelo site |
| Ladrão que sabe o PIN cadastra a própria digital | A chave é invalidada; volta a senha + código |
| Token de sessão roubado registra outro celular | Registro só até 10 min depois do código, com aviso por e-mail |
| Assinatura repetida | Desafio de uso único, preso à pré-sessão, com 2 min |
| Chave fora do chip de segurança (app adulterado) | Não verificada nesta versão: exigiria a atestação de chave do Android. Risco aceito, porque o registro já exige senha e código |

## 7. Testes

**Servidor:**
1. Fluxo completo: login, código, registro, novo login com a assinatura e `GET /me`.
2. Registro recusado: sessão com mais de 10 min, aberta com código de recuperação, aberta com celular e sessão antiga com `fator` nulo.
3. Desafio vencido, repetido, de outra pré-sessão e substituído.
4. Assinatura de outra chave, de outro celular e do texto de registro.
5. Cinco assinaturas erradas revogam a pré-sessão; somam com códigos errados.
6. Celular vencido, removido e de outra conta; o quarto celular.
7. Redefinir a senha e reiniciar o MFA removem todos.
8. Reautenticação não aceita a assinatura.
9. Modo móvel desligado, sem o cabeçalho e pela porta 8443.

**App:** com servidor falso, todos os casos da seção 2, cada erro da seção 3 e servidor sem as rotas. No celular real: registrar, entrar pela digital, cancelar, usar o código, cadastrar uma nova digital e remover pelo site.

**Os dois lados:** um vetor fixo (chave pública, textos e assinaturas) nos testes do servidor e do app, para o formato não divergir. Ele serve para conferir a assinatura, não para comparar bytes: a ECDSA gera uma assinatura diferente a cada vez.

## 8. Ordem e rollback

1. O servidor entra primeiro. Sozinho, não muda nada para quem usa o app de hoje.
2. O app entra depois, testado contra o servidor real.
3. **Rollback:** no app, desligar a opção em Configurações. No servidor, `SENPAI_API_CLIENTE_MOBILE=0` desliga o app inteiro; para desligar só isto, reverter o código. As colunas e a tabela podem ficar sem uso.

## 9. Decisões do responsável (2026-12-27)

| | Decisão |
|---|---|
| C1 | O código do autenticador volta a ser pedido a cada 30 dias |
| C2 | Até 3 celulares por conta |
| C3 | Excluir a conta e reiniciar o MFA aceitam só o código, nunca a digital |
| C4 | "Sair" mantém a confiança; "Usar outra conta" a cancela |

## 10. Revisão com a trilha Senpai-MS (2026-12-27)

Contrato aprovado com 12 ajustes, todos aceitos e já incorporados acima. Os textos assinados (3.4) não mudaram. Acrescentado pelo app e confirmado por ela:

- `substitui_id` inválido é ignorado, para uma remoção anterior pelo site não impedir o registro;
- mesma chave com registro vencido ou removido cria outro registro;
- celular removido ou vencido entre o desafio e a assinatura responde 404, sem contar como tentativa;
- `GET /me/celulares` fica só para o site e fora da porta 8443: o app guarda o `id` e o `expira_em` do próprio registro.
