import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../senpai/cliente_senpai.dart';
import '../../senpai/erros_senpai.dart';
import '../../senpai/rotas_senpai.dart';
import '../../senpai/tarefas_senpai.dart';
import 'contrato_ia.dart';

class UsoIa {
  final int fichasUsadas, fichasLimite, leiturasUsadas, leiturasLimite;
  final DateTime? renovaEm;
  const UsoIa(this.fichasUsadas, this.fichasLimite, this.leiturasUsadas, this.leiturasLimite, this.renovaEm);

  static UsoIa deJson(Map<String, dynamic> j) {
    int n(Object? m, String k) => m is Map && m[k] is int ? m[k] as int : 0;
    return UsoIa(n(j['fichas'], 'usadas'), n(j['fichas'], 'limite'), n(j['leituras'], 'usadas'),
        n(j['leituras'], 'limite'), DateTime.tryParse('${j['renova_em']}'));
  }
}

/// IA da preparação física. O app só conhece esta interface; quem fala com o
/// modelo (Claude direto, Bedrock na AWS ou Foundry na Azure) é o Senpai-MS
/// (proposta A4).
abstract interface class ServicoIa {
  /// O termo vigente no servidor (texto e versão).
  Future<TermoIa> termo();

  /// Se há consentimento vigente na versão atual do termo. Se o termo mudou,
  /// é preciso autorizar de novo.
  Future<bool> temConsentimento();

  /// Autoriza na versão atual do termo.
  Future<void> consentir();

  /// Retira todos os consentimentos vigentes da IA, de qualquer versão.
  Future<void> revogarConsentimento();
  Future<UsoIa> uso();

  /// Resposta crua (contrato v1); valide com `fichaDaResposta`.
  Future<Map<String, dynamic>> gerarFicha(Map<String, dynamic> pedido,
      {AoMudarEtapa? aoMudar, ValueListenable<bool>? cancelado});

  /// Envia a foto e devolve a leitura crua; valide com `leituraDaResposta`.
  Future<Map<String, dynamic>> lerFoto(List<int> bytes, List<Map<String, dynamic>> catalogo,
      {String tipo = 'image/jpeg', AoMudarEtapa? aoMudar, ValueListenable<bool>? cancelado});
}

class ServicoIaSenpai implements ServicoIa {
  final ClienteSenpai _cliente;
  final TarefasSenpai _tarefas;
  ServicoIaSenpai(this._cliente, this._tarefas);

  TermoIa? _termo;

  /// O termo, buscado uma vez por execução do app; `renovar` busca de novo
  /// (o servidor respondeu que a versão mudou).
  @override
  Future<TermoIa> termo({bool renovar = false}) async {
    if (_termo != null && !renovar) return _termo!;
    final r = await _cliente.chamar(RotasSenpai.termos, autenticar: false);
    return _termo = TermoIa.daLista(r.corpo) ?? (throw const ErroSenpai(TipoErroSenpai.respostaInvalida));
  }

  Future<List<Map<String, dynamic>>> _vigentes() async {
    final r = await _cliente.chamar(RotasSenpai.consentimentos);
    final lista = r.corpo is List ? r.corpo as List : const [];
    return lista
        .whereType<Map<String, dynamic>>()
        .where((c) => c['finalidade'] == finalidadeIa && c['revogado_em'] == null)
        .toList();
  }

  @override
  Future<bool> temConsentimento() async {
    final versao = (await termo()).versao;
    return (await _vigentes()).any((c) => c['versao_termo'] == versao);
  }

  @override
  Future<void> consentir() async {
    final t = await termo();
    try {
      await _cliente.chamar(RotasSenpai.consentir, json: {'finalidade': finalidadeIa, 'versao_termo': t.versao});
    } on ErroSenpai catch (e) {
      // O termo mudou no servidor depois que o app o buscou: guarda o novo
      // para a tela mostrá-lo antes de autorizar de novo.
      if (e.codigo == 'termo-desatualizado') await termo(renovar: true);
      rethrow;
    }
  }

  @override
  Future<void> revogarConsentimento() async {
    for (final c in await _vigentes()) {
      final id = c['id'];
      if (id is String) await _cliente.chamar(RotasSenpai.revogarConsentimento, parametros: {'consentimento_id': id});
    }
  }

  @override
  Future<UsoIa> uso() async => UsoIa.deJson((await _cliente.chamar(RotasSenpai.usoIa)).json);

  @override
  Future<Map<String, dynamic>> gerarFicha(Map<String, dynamic> pedido,
          {AoMudarEtapa? aoMudar, ValueListenable<bool>? cancelado}) =>
      _tarefas.executar(RotasSenpai.gerarFicha, pedido, aoMudar: aoMudar, cancelado: cancelado);

  /// Envio em três passos, como os vídeos do Senpai-MS: declarar, enviar pela
  /// URL temporária e concluir. Na nuvem, a URL vira S3 ou Blob sem mudar o
  /// app (D-030).
  @override
  Future<Map<String, dynamic>> lerFoto(List<int> bytes, List<Map<String, dynamic>> catalogo,
      {String tipo = 'image/jpeg', AoMudarEtapa? aoMudar, ValueListenable<bool>? cancelado}) async {
    aoMudar?.call('Enviando a foto...');
    final declarada = (await _cliente.chamar(RotasSenpai.declararFoto, json: {
      'sha256': sha256.convert(bytes).toString(),
      'tamanho_bytes': bytes.length,
      'tipo_midia': tipo,
    }))
        .json;
    final foto = declarada['foto'], envio = declarada['envio'];
    if (foto is! Map || foto['id'] is! String || envio is! Map || envio['url'] is! String) {
      throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    }
    final fotoId = foto['id'] as String;
    await _cliente.enviar((envio['metodo'] as String?) ?? 'PUT', envio['url'] as String,
        bytes: bytes, tipoBytes: tipo, autenticar: false);
    await _cliente.chamar(RotasSenpai.concluirFoto, parametros: {'foto_id': fotoId});
    if (cancelado?.value == true) throw const ErroSenpai(TipoErroSenpai.cancelado);
    return _tarefas.executar(RotasSenpai.lerFicha, pedidoLeitura(fotoId: fotoId, catalogo: catalogo),
        aoMudar: aoMudar, cancelado: cancelado);
  }
}
