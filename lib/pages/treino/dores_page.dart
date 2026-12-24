import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/dados/dor_repositorio.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/modelos/progressao.dart';
import '../../treino/progressao/regras_progressao.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

const _regioesComuns = [
  'Tendão de Aquiles',
  'Panturrilha',
  'Joelho',
  'Lombar',
  'Ombro',
  'Cotovelo',
  'Punho',
];

/// Abre o diálogo de registro de dor e grava. [exercicios] são as opções de
/// exercício; [exercicioId] já vem escolhido. Devolve true se registrou.
Future<bool> registrarDor(
  BuildContext context, {
  List<Exercicio> exercicios = const [],
  String? exercicioId,
}) async {
  final dor = await showDialog<RegistroDor>(
    context: context,
    builder: (_) => _DialogoDor(exercicios: exercicios, exercicioId: exercicioId),
  );
  if (dor == null) return false;
  await TreinoServicos.instancia.dores.registrar(dor);
  if (context.mounted) {
    avisar(
      context,
      dor.exercicioId == null
          ? 'Dor registrada.'
          : 'Dor registrada. A progressão deste exercício fica suspensa por '
              '${RegrasProgressao.diasBloqueioDor} dias.',
    );
  }
  return true;
}

/// Lista dos registros de dor, com registro novo e exclusão.
class DoresPage extends StatefulWidget {
  const DoresPage({super.key});

  @override
  State<DoresPage> createState() => _DoresPageState();
}

class _DoresPageState extends State<DoresPage> {
  final _stream = TreinoServicos.instancia.dores.observar();

  Future<void> _novo() async {
    final exercicios = await TreinoServicos.instancia.exercicios.listar();
    if (mounted) await registrarDor(context, exercicios: exercicios);
  }

  Future<void> _excluir(DorDetalhada d) async {
    final ok = await confirmar(context,
        titulo: 'Excluir registro?',
        mensagem: '${d.dor.regiao}, ${formatarData(d.dor.data)}. O registro será apagado.',
        acao: 'EXCLUIR');
    if (ok) await TreinoServicos.instancia.dores.excluir(d.dor.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Registro de dor'),
      floatingActionButton: FloatingActionButton(
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tooltip: 'Registrar dor',
        onPressed: _novo,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<DorDetalhada>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
          final lista = snap.data!;
          if (lista.isEmpty) {
            return const ListaVazia(
              icone: Icons.healing_outlined,
              mensagem: 'Nenhuma dor registrada.\nRegistre qualquer dor ou desconforto: '
                  'com exercício informado, a progressão dele é suspensa.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 88),
            itemCount: lista.length,
            itemBuilder: (context, i) {
              final d = lista[i];
              final forte = d.dor.intensidade >= 7;
              final moderada = d.dor.intensidade >= 4;
              final badgeColor = forte
                  ? SenpAiColors.hanko
                  : moderada
                      ? SenpAiColors.atencao
                      : SenpAiColors.indigoAizome;
              return SenpAiCard(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                borderColor: forte ? SenpAiColors.hanko.withValues(alpha: 0.45) : SenpAiColors.bordaHairline,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: badgeColor,
                    foregroundColor: SenpAiColors.washi,
                    child: Text(
                      '${d.dor.intensidade}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: senpAiTabularFigures),
                    ),
                  ),
                  title: Text(
                    d.dor.regiao,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                  ),
                  subtitle: Text(
                    [
                      formatarData(d.dor.data),
                      if (d.nomeExercicio != null) d.nomeExercicio!,
                      if (d.dor.observacao != null) d.dor.observacao!,
                    ].join(' · '),
                    style: const TextStyle(color: SenpAiColors.textoSecundario),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: SenpAiColors.neutro),
                    tooltip: 'Excluir',
                    onPressed: () => _excluir(d),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DialogoDor extends StatefulWidget {
  final List<Exercicio> exercicios;
  final String? exercicioId;
  const _DialogoDor({required this.exercicios, this.exercicioId});

  @override
  State<_DialogoDor> createState() => _DialogoDorState();
}

class _DialogoDorState extends State<_DialogoDor> {
  final _regiao = TextEditingController();
  final _obs = TextEditingController();
  late String? _exercicioId = widget.exercicioId;
  double _intensidade = 3;

  @override
  void dispose() {
    _regiao.dispose();
    _obs.dispose();
    super.dispose();
  }

  void _ok() {
    final dor = RegistroDor(
      id: novoId(),
      exercicioId: _exercicioId,
      regiao: _regiao.text.trim(),
      intensidade: _intensidade.round(),
      data: DateTime.now(),
      observacao: _obs.text,
    );
    final erro = dor.validar();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    Navigator.of(context).pop(dor);
  }

  @override
  Widget build(BuildContext context) {
    final fixo = widget.exercicioId != null && widget.exercicios.isEmpty;
    return AlertDialog(
      shape: SenpAiRadius.dialogShape,
      backgroundColor: SenpAiColors.superficieClara,
      title: const Text('Registrar dor',
          style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _regiao,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Onde dói',
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in _regioesComuns)
                  ActionChip(
                    label: Text(r, style: const TextStyle(fontSize: 12)),
                    shape: SenpAiRadius.chipShape,
                    backgroundColor: SenpAiColors.superficieSuave,
                    side: const BorderSide(color: SenpAiColors.bordaHairline),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _regiao.text = r),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Intensidade: ${_intensidade.round()}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: SenpAiColors.indigoAizome,
                fontFeatures: senpAiTabularFigures,
              ),
            ),
            Slider(
              value: _intensidade,
              min: RegistroDor.intensidadeMin.toDouble(),
              max: RegistroDor.intensidadeMax.toDouble(),
              divisions: RegistroDor.intensidadeMax - RegistroDor.intensidadeMin,
              activeColor: _intensidade >= 7 ? SenpAiColors.hanko : SenpAiColors.indigoAizome,
              label: '${_intensidade.round()}',
              onChanged: (v) => setState(() => _intensidade = v),
            ),
            const Text('1 = leve · 10 = máxima', style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario)),
            if (!fixo && widget.exercicios.isNotEmpty) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _exercicioId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Exercício (opcional)',
                  border: bordaCampo,
                  enabledBorder: bordaCampo,
                  focusedBorder: bordaCampoFoco,
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Nenhum')),
                  for (final e in widget.exercicios)
                    DropdownMenuItem<String?>(value: e.id, child: Text(e.nome, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _exercicioId = v),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _obs,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
              ),
            ),
            if (_intensidade >= 7) ...[
              const SizedBox(height: 12),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 1, right: 6),
                    child: Icon(Icons.warning_amber_rounded, size: 16, color: SenpAiColors.hanko),
                  ),
                  Expanded(
                    child: Text(
                      'Dor forte: pare o exercício e procure avaliação de um profissional.',
                      style: TextStyle(fontSize: 12, color: SenpAiColors.hanko, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
        TextButton(
          onPressed: _ok,
          child: const Text('REGISTRAR', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
