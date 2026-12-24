import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../theme/senpai_theme.dart';
import '../../treino/dados/backup.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

/// Gera o backup completo (JSON) e abre o compartilhamento do Android.
Future<void> exportarBackup(BuildContext context) async {
  await _exportar(context, () async {
    final backup = await TreinoServicos.instancia.exportacao.gerarBackup();
    return (
      'senpai-treino-backup-${dataParaJson(DateTime.now())}.json',
      backup.paraTexto(),
      'application/json',
    );
  });
}

/// Gera a planilha (CSV) das séries e abre o compartilhamento do Android.
Future<void> exportarPlanilha(BuildContext context) async {
  await _exportar(context, () async {
    final csv = await TreinoServicos.instancia.exportacao.gerarCsv();
    return ('senpai-treino-series-${dataParaJson(DateTime.now())}.csv', csv, 'text/csv');
  });
}

Future<void> _exportar(BuildContext context, Future<(String, String, String)> Function() gerar) async {
  try {
    final (nome, conteudo, tipo) = await gerar();
    final pasta = await getTemporaryDirectory();
    final arquivo = File('${pasta.path}/$nome');
    await arquivo.writeAsString(conteudo, flush: true);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(arquivo.path, mimeType: tipo, name: nome)],
      subject: 'Preparação Física: $nome',
    ));
  } catch (e) {
    if (context.mounted) avisar(context, 'Não foi possível exportar: $e');
  }
}

/// Escolhe um arquivo de backup, confere tudo, mostra o resumo e importa
/// mesclando pelo id (D-018).
Future<void> importarBackup(BuildContext context) async {
  final PlatformFile? escolhido;
  try {
    escolhido = await FilePicker.pickFile(dialogTitle: 'Backup da Preparação Física');
  } catch (e) {
    if (context.mounted) avisar(context, 'Não foi possível abrir o arquivo: $e');
    return;
  }
  if (escolhido == null || !context.mounted) return;

  String texto;
  try {
    texto = utf8.decode(await escolhido.readAsBytes());
  } on FormatException {
    if (context.mounted) await _erro(context, 'O arquivo não é um texto UTF-8. Escolha o .json exportado pelo app.');
    return;
  }
  if (texto.startsWith('\uFEFF')) texto = texto.substring(1);
  final lido = BackupTreino.ler(texto);
  if (!context.mounted) return;
  if (lido.backup == null) {
    await _erro(context, lido.erro!);
    return;
  }
  final b = lido.backup!;
  final ok = await confirmar(
    context,
    titulo: 'Importar backup?',
    mensagem: [
      'Backup de ${_dataCompleta(b.exportadoEm)}:',
      '• ${b.fichas.length} fichas',
      '• ${b.sessoes.length} sessões (${b.totalSeries} séries)',
      '• ${b.exercicios.length} exercícios criados por você',
      '• ${b.sugestoes.length} sugestões e ${b.dores.length} registros de dor',
      '',
      'O que tiver o mesmo registro no aparelho fica igual ao backup. '
          'Nada que exista só neste aparelho é apagado.',
    ].join('\n'),
    acao: 'IMPORTAR',
  );
  if (!ok || !context.mounted) return;
  try {
    final r = await TreinoServicos.instancia.exportacao.importar(b);
    if (context.mounted) avisar(context, 'Backup importado: ${r.fichas} fichas e ${r.sessoes} sessões.');
  } on StateError catch (e) {
    if (context.mounted) await _erro(context, e.message);
  } catch (e) {
    if (context.mounted) await _erro(context, 'Não foi possível importar: $e');
  }
}

String _dataCompleta(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

Future<void> _erro(BuildContext context, String mensagem) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Text('Backup não importado',
            style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: Text('$mensagem\n\nNenhum dado foi alterado.'),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
      ),
    );
