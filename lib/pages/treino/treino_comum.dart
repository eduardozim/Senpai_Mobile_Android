import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';

/// Título da AppBar no padrão do app: caixa alta, fino e espaçado.
Text tituloAppBar(String texto) => Text(
      texto.toUpperCase(),
      style: const TextStyle(fontWeight: FontWeight.w300, letterSpacing: 2),
    );

/// "3 × 10 reps · 20 kg · 90 s" (partes ausentes são omitidas).
String resumoPlanejado({
  int? series,
  required int alvo,
  required TipoMedida medida,
  double? cargaKg,
  int? descansoS,
}) {
  final partes = <String>[
    series == null ? '$alvo ${medida.unidade}' : '$series × $alvo ${medida.unidade}',
    if (cargaKg != null) '${formatarNumero(cargaKg)} kg',
    if (descansoS != null && descansoS > 0) '$descansoS s',
  ];
  return partes.join(' · ');
}

/// Mensagem centralizada para listas vazias.
class ListaVazia extends StatelessWidget {
  final IconData icone;
  final String mensagem;
  const ListaVazia({super.key, required this.icone, required this.mensagem});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 48, color: Colors.black26),
              const SizedBox(height: 12),
              Text(mensagem, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
            ],
          ),
        ),
      );
}

/// Cabeçalho de seção em listas.
class CabecalhoSecao extends StatelessWidget {
  final String texto;
  final Color? cor;
  const CabecalhoSecao(this.texto, {super.key, this.cor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
        child: Text(
          texto.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: cor ?? Colors.grey.shade700,
          ),
        ),
      );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String acao = 'CONFIRMAR',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('CANCELAR')),
        TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(acao)),
      ],
    ),
  );
  return ok ?? false;
}

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(mensagem),
      backgroundColor: Colors.black,
      behavior: SnackBarBehavior.floating,
    ));
}

/// Campo numérico (inteiro ou decimal com vírgula).
class CampoNumero extends StatelessWidget {
  final TextEditingController controller;
  final String rotulo;
  final String? sufixo;
  final bool decimal;
  final String? dica;

  const CampoNumero({
    super.key,
    required this.controller,
    required this.rotulo,
    this.sufixo,
    this.decimal = false,
    this.dica,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]')),
        ],
        decoration: InputDecoration(
          labelText: rotulo,
          suffixText: sufixo,
          hintText: dica,
          border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
          isDense: true,
        ),
      );
}

const bordaReta = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
