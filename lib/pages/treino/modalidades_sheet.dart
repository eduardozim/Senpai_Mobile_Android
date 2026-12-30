import 'package:flutter/material.dart';

import '../../theme/senpai_theme.dart';
import '../../treino/modelos/kendo.dart';

/// Pergunta o que foi treinado no keiko (D-048). Devolve null se fechar sem
/// salvar. [anteriores]: modalidades do keiko anterior, para repetir.
Future<Set<ModalidadeKendo>?> escolherModalidades(
  BuildContext context, {
  required String quando,
  Set<ModalidadeKendo> atuais = const {},
  Set<ModalidadeKendo> anteriores = const {},
}) =>
    showModalBottomSheet<Set<ModalidadeKendo>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SenpAiColors.superficieClara,
      shape: SenpAiRadius.sheetShape,
      builder: (_) => _Modalidades(quando: quando, atuais: atuais, anteriores: anteriores),
    );

class _Modalidades extends StatefulWidget {
  final String quando;
  final Set<ModalidadeKendo> atuais, anteriores;
  const _Modalidades({required this.quando, required this.atuais, required this.anteriores});

  @override
  State<_Modalidades> createState() => _ModalidadesState();
}

class _ModalidadesState extends State<_Modalidades> {
  late final Set<ModalidadeKendo> _marcadas = {...widget.atuais};

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'O que você treinou?',
                          style:
                              TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: SenpAiColors.indigoAizome),
                        ),
                        Text('Keiko de ${widget.quando}', style: const TextStyle(color: SenpAiColors.textoSecundario)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: SenpAiColors.neutro),
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.anteriores.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: SenpAiColors.bambuEscuro,
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(Icons.replay_rounded, size: 18),
                        label: const Text('Repetir o último keiko', style: TextStyle(fontWeight: FontWeight.w600)),
                        onPressed: () => setState(() => _marcadas.addAll(widget.anteriores)),
                      ),
                    for (final g in GrupoModalidade.values) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 6),
                        child: Text(
                          g.rotulo.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.3,
                            color: SenpAiColors.bambuEscuro,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final m in ModalidadeKendo.values)
                            if (m.grupo == g) _chip(m),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SenpAiColors.indigoAizome,
                  foregroundColor: SenpAiColors.washi,
                  shape: SenpAiRadius.pillShape,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => Navigator.of(context).pop(_marcadas),
                child: Text(
                  _marcadas.isEmpty ? 'SALVAR' : 'SALVAR (${_marcadas.length})',
                  style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _chip(ModalidadeKendo m) {
    final marcada = _marcadas.contains(m);
    return FilterChip(
      label: Text(m.detalhe == null ? m.rotulo : '${m.rotulo} (${m.detalhe})'),
      selected: marcada,
      shape: SenpAiRadius.chipShape,
      showCheckmark: false,
      backgroundColor: SenpAiColors.superficieClara,
      selectedColor: SenpAiColors.indigoAizome,
      side: BorderSide(color: marcada ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
      labelStyle: TextStyle(color: marcada ? SenpAiColors.washi : SenpAiColors.textoPrincipal),
      onSelected: (v) => setState(() => v ? _marcadas.add(m) : _marcadas.remove(m)),
    );
  }
}
