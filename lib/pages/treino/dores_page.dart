import 'package:flutter/material.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(title: tituloAppBar('Registro de dor'), centerTitle: true),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        shape: bordaReta,
        tooltip: 'Registrar dor',
        onPressed: _novo,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<DorDetalhada>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
          final lista = snap.data!;
          if (lista.isEmpty) {
            return const ListaVazia(
              icone: Icons.healing_outlined,
              mensagem: 'Nenhuma dor registrada.\nRegistre qualquer dor ou desconforto: '
                  'com exercício informado, a progressão dele é suspensa.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final d = lista[i];
              final forte = d.dor.intensidade >= 7;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: forte ? Colors.red.shade800 : Colors.black,
                  foregroundColor: Colors.white,
                  child: Text('${d.dor.intensidade}'),
                ),
                title: Text(d.dor.regiao),
                subtitle: Text(
                  [
                    formatarData(d.dor.data),
                    if (d.nomeExercicio != null) d.nomeExercicio!,
                    if (d.dor.observacao != null) d.dor.observacao!,
                  ].join(' · '),
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Excluir',
                  onPressed: () => _excluir(d),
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
      shape: bordaReta,
      title: const Text('Registrar dor'),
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
                border: OutlineInputBorder(borderRadius: BorderRadius.zero),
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
                    shape: bordaReta,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _regiao.text = r),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Intensidade: ${_intensidade.round()}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Slider(
              value: _intensidade,
              min: RegistroDor.intensidadeMin.toDouble(),
              max: RegistroDor.intensidadeMax.toDouble(),
              divisions: RegistroDor.intensidadeMax - RegistroDor.intensidadeMin,
              activeColor: Colors.black,
              label: '${_intensidade.round()}',
              onChanged: (v) => setState(() => _intensidade = v),
            ),
            Text('1 = leve · 10 = máxima', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            if (!fixo && widget.exercicios.isNotEmpty) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _exercicioId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Exercício (opcional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.zero),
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
                border: OutlineInputBorder(borderRadius: BorderRadius.zero),
              ),
            ),
            if (_intensidade >= 7) ...[
              const SizedBox(height: 12),
              Text(
                'Dor forte: pare o exercício e procure avaliação de um profissional.',
                style: TextStyle(fontSize: 12, color: Colors.red.shade800, fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
        TextButton(onPressed: _ok, child: const Text('REGISTRAR')),
      ],
    );
  }
}
