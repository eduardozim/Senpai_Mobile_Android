import 'package:flutter/material.dart';

import '../../senpai/erros_senpai.dart';
import '../../senpai/senpai_servicos.dart';
import '../../senpai/tarefas_senpai.dart';
import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/ia/contrato_ia.dart';
import '../../treino/ia/servico_ia.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/treino_servicos.dart';
import 'conta_senpai_page.dart';
import 'ficha_editor_page.dart';
import 'treino_comum.dart';

/// Confere servidor, login e autorização antes de usar a IA. Devolve o
/// serviço pronto ou null (já avisou o kendoca).
Future<ServicoIa?> prepararIa(BuildContext context) async {
  final s = SenpaiServicos.instancia;
  await s.carregar();
  if (!context.mounted) return null;
  if (s.usuario.value == null) {
    final ir = await confirmar(context,
        titulo: 'Conta SenpAI',
        mensagem: 'A IA roda no servidor SenpAI. Entre na sua conta para usar.',
        acao: 'ENTRAR');
    if (ir && context.mounted) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContaSenpaiPage()));
    }
    return null;
  }
  try {
    if (!await s.ia.temConsentimento()) {
      final termo = await s.ia.termo();
      if (!context.mounted || !await mostrarTermoIa(context, termo)) return null;
      await s.ia.consentir();
    }
  } on ErroSenpai catch (e) {
    if (context.mounted) avisar(context, e.mensagem);
    return null;
  }
  return s.ia;
}

/// Roda [acao] com um diálogo de progresso que pode ser cancelado.
Future<T?> comProgresso<T>(
  BuildContext context,
  Future<T> Function(AoMudarEtapa aoMudar, ValueNotifier<bool> cancelado) acao,
) async {
  final etapa = ValueNotifier('Enviando...');
  final cancelado = ValueNotifier(false);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        content: Row(children: [
          const CircularProgressIndicator(color: SenpAiColors.processamento),
          const SizedBox(width: 20),
          Expanded(child: ValueListenableBuilder(valueListenable: etapa, builder: (_, t, _) => Text(t))),
        ]),
        actions: [
          ValueListenableBuilder(
            valueListenable: cancelado,
            builder: (_, c, _) => TextButton(
              onPressed: c ? null : () => cancelado.value = true,
              child: const Text('CANCELAR'),
            ),
          ),
        ],
      ),
    ),
  );
  try {
    return await acao((t) => etapa.value = t, cancelado);
  } on ErroSenpai catch (e) {
    if (context.mounted && e.tipo != TipoErroSenpai.cancelado) avisar(context, e.mensagem);
    return null;
  } finally {
    if (context.mounted) Navigator.of(context).pop();
    etapa.dispose();
    cancelado.dispose();
  }
}

/// Montar treino com IA (R7): pedido livre e foco, resposta validada e
/// aberta no editor. Nada é salvo antes da confirmação.
Future<void> montarComIa(BuildContext context) async {
  final ia = await prepararIa(context);
  if (ia == null || !context.mounted) return;
  final pedido = await showDialog<(String, FocoKendo?)>(context: context, builder: (_) => const _DialogoPedido());
  if (pedido == null || !context.mounted) return;

  final t = TreinoServicos.instancia;
  final exercicios = await t.exercicios.listar();
  final perfil = await t.kendo.perfil();
  final hoje = DateTime.now();
  final shiai = (await t.kendo.agenda(hoje)).proximoShiai;
  final catalogo = {for (final e in exercicios) e.id: e};
  if (!context.mounted) return;

  final resposta = await comProgresso(
    context,
    (aoMudar, cancelado) => ia.gerarFicha(
      pedidoFicha(
        pedido: pedido.$1,
        foco: pedido.$2,
        perfil: perfilParaIa(
          perfil,
          diasAteShiai: shiai == null ? null : soData(shiai.data).difference(soData(hoje)).inDays,
        ),
        catalogo: catalogoParaIa(exercicios),
      ),
      aoMudar: aoMudar,
      cancelado: cancelado,
    ),
  );
  if (resposta == null || !context.mounted) return;
  final FichaGerada gerada;
  try {
    gerada = fichaDaResposta(resposta, catalogo, foco: pedido.$2);
  } on FormatException catch (e) {
    avisar(context, e.message);
    return;
  }
  await _mostrarExplicacao(context, gerada, catalogo);
  if (!context.mounted) return;
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => FichaEditorPage(original: gerada.ficha, nova: true)));
}

Future<void> _mostrarExplicacao(BuildContext context, FichaGerada g, Map<String, Exercicio> catalogo) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: Row(
          children: [
            Expanded(
              child: Text(
                g.ficha.ficha.nome,
                style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600),
              ),
            ),
            const SenpAiHanko(size: 24),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (g.explicacao != null) Text(g.explicacao!, style: const TextStyle(height: 1.45)),
              const SizedBox(height: 12),
              for (final i in g.ficha.itens)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• ${catalogo[i.exercicioId]?.nome ?? '?'}: ${i.series} séries'),
                ),
              if (g.avisos.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final a in g.avisos)
                  Text(
                    '⚠ $a',
                    style: const TextStyle(color: SenpAiColors.atencao, fontWeight: FontWeight.w600),
                  ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Revise no editor antes de salvar. Sugestão gerada por IA: '
                'se sentir dor, pare e procure orientação.',
                style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('REVISAR', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

class _DialogoPedido extends StatefulWidget {
  const _DialogoPedido();

  @override
  State<_DialogoPedido> createState() => _DialogoPedidoState();
}

class _DialogoPedidoState extends State<_DialogoPedido> {
  final _texto = TextEditingController();
  FocoKendo? _foco;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Text('Montar com IA',
            style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              key: const Key('pedido'),
              controller: _texto,
              minLines: 3,
              maxLines: 6,
              maxLength: maxPedidoIa,
              decoration: const InputDecoration(
                hintText: 'Ex.: 40 minutos, só halteres, foco em explosão para o fumikomi',
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<FocoKendo?>(
              initialValue: _foco,
              decoration: const InputDecoration(
                labelText: 'Foco (opcional)',
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Sem foco definido')),
                for (final f in FocoKendo.values) DropdownMenuItem(value: f, child: Text(f.rotulo)),
              ],
              onChanged: (f) => setState(() => _foco = f),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () {
              if (_texto.text.trim().isEmpty && _foco == null) return;
              Navigator.of(context).pop(
                (_texto.text.trim().isEmpty ? 'Monte uma ficha para o foco escolhido.' : _texto.text, _foco),
              );
            },
            child: const Text('MONTAR', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      );
}
