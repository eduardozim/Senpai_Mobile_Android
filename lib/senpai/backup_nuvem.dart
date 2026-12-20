import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../treino/dados/backup.dart';
import '../treino/dados/exportacao_repositorio.dart';
import 'cliente_senpai.dart';
import 'erros_senpai.dart';
import 'rotas_senpai.dart';

class VersaoNuvem {
  final String versao;
  final DateTime? atualizadoEm;
  const VersaoNuvem(this.versao, this.atualizadoEm);

  static VersaoNuvem deJson(Map<String, dynamic> j) {
    final v = j['versao'];
    if (v is! String) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    return VersaoNuvem(v, DateTime.tryParse('${j['atualizado_em']}'));
  }
}

/// Backup na nuvem do Senpai-MS: o documento `senpai.treino` inteiro, com
/// controle de versão (If-Match). Se outro celular enviou depois do último
/// envio ou download deste, o servidor responde 412 e o kendoca escolhe
/// (D-028, proposta A2).
class BackupNuvem {
  final ClienteSenpai _cliente;
  final ExportacaoRepositorio Function() _exportacao;
  BackupNuvem(this._cliente, this._exportacao);

  static const _chaveVersao = 'senpai.backup.versao';
  static const _chaveData = 'senpai.backup.sincronizadoEm';

  /// Última versão que este celular enviou ou baixou.
  Future<String?> versaoLocal() async => (await SharedPreferences.getInstance()).getString(_chaveVersao);

  Future<DateTime?> sincronizadoEm() async =>
      DateTime.tryParse((await SharedPreferences.getInstance()).getString(_chaveData) ?? '');

  Future<void> _lembrar(String versao, DateTime quando) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_chaveVersao, versao);
    await p.setString(_chaveData, quando.toIso8601String());
  }

  Future<void> esquecer() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_chaveVersao);
    await p.remove(_chaveData);
  }

  /// Versão na nuvem, ou null se ainda não há backup.
  Future<VersaoNuvem?> versaoNaNuvem() async {
    try {
      return VersaoNuvem.deJson((await _cliente.chamar(RotasSenpai.versaoBackup)).json);
    } on ErroSenpai catch (e) {
      if (e.tipo == TipoErroSenpai.naoEncontrado) return null;
      rethrow;
    }
  }

  /// Envia o backup deste celular. Sem [substituir], só grava se a nuvem
  /// ainda estiver na versão que este celular conhece (senão, [ErroSenpai]
  /// do tipo conflito). Com [substituir], grava por cima da versão atual.
  Future<VersaoNuvem> enviar({bool substituir = false, DateTime? agora}) async {
    final momento = agora ?? DateTime.now();
    final documento = jsonDecode((await _exportacao().gerarBackup(agora: momento)).paraTexto());
    String? base = await versaoLocal();
    if (substituir) base = (await versaoNaNuvem())?.versao;
    final r = await _cliente.chamar(
      RotasSenpai.enviarBackup,
      json: {'documento': documento},
      cabecalhos: base == null ? {'If-None-Match': '*'} : {'If-Match': '"$base"'},
    );
    final v = VersaoNuvem.deJson(r.json);
    await _lembrar(v.versao, momento);
    return v;
  }

  /// Baixa o backup da nuvem e mescla com o deste celular (nada daqui é
  /// apagado, D-018).
  Future<ResumoImportacao> baixar({DateTime? agora}) async {
    final j = (await _cliente.chamar(RotasSenpai.baixarBackup)).json;
    final v = VersaoNuvem.deJson(j);
    final (:backup, :erro) = BackupTreino.ler(jsonEncode(j['documento']));
    if (backup == null) throw ErroSenpai(TipoErroSenpai.respostaInvalida, detalhe: erro);
    final resumo = await _exportacao().importar(backup);
    await _lembrar(v.versao, agora ?? DateTime.now());
    return resumo;
  }
}
