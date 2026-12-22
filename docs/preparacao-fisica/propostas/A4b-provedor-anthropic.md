# Proposta A4b: provedor real da IA (`anthropic`) no Senpai-MS

**Situação:** aprovada pelo usuário em 2026-12-22, com as recomendações. Issue [Senpai_Mobile_Android#4](https://github.com/eduardozim/Senpai_Mobile_Android/issues/4). Implementada no Senpai-MS no commit `cabdfd2` da branch `feat/mobile-a4b-anthropic` (ADR 0013 de lá, decisão 9).

## O que muda

- **Só o Senpai-MS.** O app continua igual: as rotas, o contrato v1 (seções 5 e 6 do [CONTRATO](../CONTRATO_SENPAI_MS.md)) e as mensagens de erro são as mesmas da A3 + A4. Com `SENPAI_LLM_PROVEDOR=anthropic`, as tarefas de IA passam a chamar o Claude em vez do provedor `falso`.
- **A chave fica só no servidor** (D-002): `ant auth login` no PC de desenvolvimento ou `ANTHROPIC_API_KEY` no `.env` de lá.
- **Bedrock e Foundry** continuam para a F12.

## Decisões aprovadas

| # | Decisão |
|---|---|
| 1 | SDK oficial `anthropic` (Python, Apache-2.0) como extra opcional `[ia]` do backend, também nos lockfiles com hash. Sem o SDK, o servidor recusa subir com `anthropic` |
| 2 | Modelo `claude-opus-5-5`, trocável em `SENPAI_LLM_MODELO`; esforço `medium` explícito (`SENPAI_LLM_ESFORCO`) |
| 3 | Fallback no servidor em caso de recusa (`fallbacks: "default"`); recusa final vira `ia-resposta-invalida` |
| 4 | Credencial em desenvolvimento por `ant auth login` (conta do Claude Console, separada do claude.ai) |
| 5 | Teto global diário `SENPAI_LLM_LIMITE_GLOBAL_DIA` (padrão 30 tarefas de IA por dia, somando todas as pessoas) até a A5; acima dele, `503 ia-indisponivel` |
| 6 | Medição de custo com a API real (cerca de 10 casos, teto de US$ 2) só depois dos testes com o cliente simulado, com aprovação própria |

## Como funciona no servidor

- **Saída estruturada** com um esquema JSON que espelha a resposta do contrato v1; a validação de sempre (catálogo, limites, no máximo 12 itens) continua depois.
- **Prompt de sistema:** só exercícios do catálogo, regiões sensíveis, restrições, equipamentos, duração da sessão e semana de shiai; sem diagnóstico. O texto do pedido e a foto são tratados como dados, não como instruções. O catálogo vai para o cache do provedor, para baratear pedidos seguidos.
- **Falhas:** sem conexão, sobrecarga ou limite de requisições voltam à fila (até 3 tentativas). Credencial ou configuração errada também voltam à fila, com log de erro, e terminam em `tentativas-esgotadas` se não forem corrigidas.
- **Reserva da tarefa:** 6 min por tentativa, porque cada chamada dura até 240 s.
- **Privacidade:** o pedido não leva nome, e-mail nem id; o log guarda só tokens, tempo e o id da requisição.
- **`SENPAI_AMBIENTE=producao`** recusa o provedor `falso`.

## Custo estimado (antes da medição)

- Opus 5.5: US$ 4 por milhão de tokens de entrada e US$ 20 por milhão de saída.
- Cerca de US$ 0,06 a 0,12 por ficha gerada e US$ 0,04 a 0,08 por leitura de foto.

## Fora desta etapa

- Limites por pessoa e `GET /me/preparacao/ia/uso` (A5).
- Bedrock e Foundry (F12).
- Texto do termo `preparacao-ia`: hoje diz "um modelo de IA de um fornecedor", sem nomear a Anthropic. Nomeá-la sobe a versão do termo e pede aceite de novo; fica para decisão do usuário.
