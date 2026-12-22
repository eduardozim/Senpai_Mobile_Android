import 'dart:async';

import 'package:flutter/foundation.dart';

import '../treino/modelos/comum.dart';
import 'cliente_senpai.dart';
import 'erros_senpai.dart';
import 'rotas_senpai.dart';

/// Situação mostrada enquanto uma tarefa roda no Senpai-MS.
typedef AoMudarEtapa = void Function(String etapa);

/// Tarefas longas (IA) rodam na fila do Senpai-MS: o POST devolve 202 com a
/// tarefa, e o app consulta até terminar (A3, ADR 0013 do Senpai-MS). Assim a chamada à IA
/// não prende uma conexão do banco de lá.
class TarefasSenpai {
  final ClienteSenpai _cliente;
  final Duration intervalo;
  final Duration limite;
  TarefasSenpai(this._cliente, {this.intervalo = const Duration(seconds: 2), this.limite = const Duration(minutes: 3)});

  /// Cria a tarefa com [rota] e espera o resultado. [cancelado] é consultado
  /// a cada volta; se ficar true, a tarefa é cancelada no servidor.
  Future<Map<String, dynamic>> executar(
    RotaSenpai rota,
    Map<String, dynamic> corpo, {
    AoMudarEtapa? aoMudar,
    ValueListenable<bool>? cancelado,
  }) async {
    final criada = await _cliente.chamar(rota, json: corpo, cabecalhos: {'Idempotency-Key': novoId()});
    var tarefa = criada.json;
    final id = tarefa['id'];
    if (id is! String) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    final fim = DateTime.now().add(limite);
    while (true) {
      switch (tarefa['situacao']) {
        case 'concluida':
          final resultado = tarefa['resultado'];
          if (resultado is! Map<String, dynamic>) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
          return resultado;
        case 'falhou':
          // O Senpai-MS manda o código em texto (D6 da A3 + A4); o objeto
          // {codigo} da proposta antiga continua aceito.
          final erro = tarefa['erro'];
          final codigo = erro is String ? erro : (erro is Map && erro['codigo'] is String ? erro['codigo'] as String : null);
          throw ErroSenpai(TipoErroSenpai.servidor, codigo: codigo);
        case 'cancelada':
          throw const ErroSenpai(TipoErroSenpai.cancelado);
        case 'executando':
          aoMudar?.call('A IA está trabalhando...');
        default:
          aoMudar?.call('Na fila...');
      }
      if (cancelado?.value == true) {
        try {
          await _cliente.chamar(RotasSenpai.cancelarTarefa, parametros: {'tarefa_id': id});
        } on ErroSenpai {
          // Já terminou ou o servidor caiu: o app desiste do mesmo jeito.
        }
        throw const ErroSenpai(TipoErroSenpai.cancelado);
      }
      if (DateTime.now().isAfter(fim)) throw const ErroSenpai(TipoErroSenpai.tempoEsgotado);
      await Future<void>.delayed(intervalo);
      tarefa = (await _cliente.chamar(RotasSenpai.tarefa, parametros: {'tarefa_id': id})).json;
    }
  }
}
