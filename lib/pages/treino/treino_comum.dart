import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/senpai_theme.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/ficha.dart';

/// Título da AppBar no padrão SenpAI: caixa alta limpa e espaçada.
Text tituloAppBar(String texto) => Text(
      texto.toUpperCase(),
      style: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 1.5, fontSize: 15),
    );

/// Texto do alvo que vale para um lado e depois para o outro.
const textoCadaLado = 'cada lado: direito, depois esquerdo';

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

/// Mensagem centralizada para listas vazias com selo visual suave.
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
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: SenpAiColors.indigoAizome.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(color: SenpAiColors.bordaHairline),
                ),
                child: Icon(icone, size: 34, color: SenpAiColors.indigoAizome.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: 16),
              Text(
                mensagem,
                textAlign: TextAlign.center,
                style: const TextStyle(color: SenpAiColors.textoSecundario, height: 1.5),
              ),
            ],
          ),
        ),
      );
}

/// Cabeçalho de seção em listas no padrão editorial SenpAI (Bambu Escuro WCAG AA).
/// A partir de quantos dias antes do fim a validade da ficha vira aviso.
const diasAvisoValidade = 7;

/// Validade da ficha em texto e se ela pede atenção; null sem fim.
(String, {bool vencida, bool vencendo})? textoValidade(FichaTreino f, DateTime hoje) {
  final faltam = f.diasParaVencer(hoje);
  if (faltam == null) return null;
  return (
    switch (faltam) {
      < 0 => 'vencida em ${formatarDataCompleta(f.fim!)}',
      0 => 'vence hoje',
      1 => 'vence amanhã',
      <= diasAvisoValidade => 'vence em $faltam dias',
      _ => 'válida até ${formatarDataCompleta(f.fim!)}',
    },
    vencida: faltam < 0,
    vencendo: faltam >= 0 && faltam <= diasAvisoValidade,
  );
}

class CabecalhoSecao extends StatelessWidget {
  final String texto;
  final Color? cor;
  const CabecalhoSecao(this.texto, {super.key, this.cor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 13,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: cor ?? SenpAiColors.bambuShinai,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Text(
                texto.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: cor ?? SenpAiColors.bambuEscuro,
                ),
              ),
            ),
          ],
        ),
      );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String acao = 'CONFIRMAR',
  String recusa = 'CANCELAR',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: SenpAiRadius.dialogShape,
      backgroundColor: SenpAiColors.superficieClara,
      title: Text(titulo, style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
      content: Text(mensagem, style: const TextStyle(color: SenpAiColors.textoPrincipal, height: 1.45)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          style: TextButton.styleFrom(foregroundColor: SenpAiColors.textoSecundario),
          child: Text(recusa),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: TextButton.styleFrom(foregroundColor: SenpAiColors.indigoAizome),
          child: Text(acao, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(mensagem, style: const TextStyle(color: SenpAiColors.washi)),
      backgroundColor: SenpAiColors.indigoAizome,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: SenpAiRadius.borderMd),
    ));
}

/// Campo numérico (inteiro ou decimal com vírgula), com números tabulares.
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
        style: const TextStyle(fontFeatures: senpAiTabularFigures),
        inputFormatters: [
          FilteringTextInputFormatter.allow(decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]')),
        ],
        decoration: InputDecoration(
          labelText: rotulo,
          suffixText: sufixo,
          hintText: dica,
          filled: true,
          fillColor: SenpAiColors.superficieClara,
          border: OutlineInputBorder(
            borderRadius: SenpAiRadius.borderSm,
            borderSide: const BorderSide(color: SenpAiColors.bordaHairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: SenpAiRadius.borderSm,
            borderSide: const BorderSide(color: SenpAiColors.bordaHairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: SenpAiRadius.borderSm,
            borderSide: const BorderSide(color: SenpAiColors.indigoAizome, width: 1.8),
          ),
          isDense: true,
        ),
      );
}

/// Forma padrão para botões, chips e modais do módulo Preparação Física.
const bordaReta = SenpAiRadius.buttonShape;

/// Borda padrão para inputs de texto.
const bordaCampo = OutlineInputBorder(
  borderRadius: SenpAiRadius.borderSm,
  borderSide: BorderSide(color: SenpAiColors.bordaHairline),
);

/// Borda de foco para inputs de texto.
const bordaCampoFoco = OutlineInputBorder(
  borderRadius: SenpAiRadius.borderSm,
  borderSide: BorderSide(color: SenpAiColors.indigoAizome, width: 1.8),
);

/// Estilo padrão de AppBar para telas que podem ser abertas isoladamente.
AppBar appBarSenpai({
  required String titulo,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) =>
    AppBar(
      title: tituloAppBar(titulo),
      centerTitle: true,
      backgroundColor: SenpAiColors.indigoAizome,
      foregroundColor: SenpAiColors.washi,
      elevation: 0,
      actions: actions,
      bottom: bottom,
    );
