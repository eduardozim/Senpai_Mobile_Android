import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dados/banco.dart';
import '../dados/kendo_repositorio.dart';
import '../dados/sessao_repositorio.dart';
import '../modelos/comum.dart';
import '../progressao/regras_kendo.dart';
import 'agendador_avisos.dart';
import 'plano_avisos.dart';

/// Mantém os avisos de treino iguais à agenda (D-049). Não faz nada antes de
/// [iniciar], chamado só na abertura do app.
class ServicoAvisos {
  final AgendadorAvisos _agendador;
  final BancoTreino _banco;
  final SessaoRepositorio _sessoes;
  final KendoRepositorio _kendo;
  final DateTime Function() _agora;

  ServicoAvisos(this._agendador, this._banco, this._sessoes, this._kendo, {DateTime Function()? agora})
      : _agora = agora ?? DateTime.now;

  static const _chavePerguntado = 'avisos.permissaoPedida';
  static const _espera = Duration(seconds: 1);

  /// Um aviso foi tocado e a Agenda ainda não abriu.
  final abrirAgenda = ValueNotifier(false);

  bool _iniciado = false;
  StreamSubscription<void>? _mudancas;
  Timer? _timer;
  Future<void> _ultima = Future.value();

  Future<void> iniciar() async {
    try {
      await _agendador.iniciar(() => abrirAgenda.value = true);
      _iniciado = true;
      _mudancas = _banco.tableUpdates().listen((_) => _depois());
      await sincronizar();
    } catch (e) {
      debugPrint('Avisos: ${e.runtimeType}');
    }
  }

  /// O Android só mostra avisos com permissão. Pergunta uma vez.
  Future<void> pedirPermissao() async {
    if (!_iniciado) return;
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_chavePerguntado) ?? false) return;
      await _agendador.pedirPermissao();
      await p.setBool(_chavePerguntado, true);
    } catch (e) {
      debugPrint('Avisos: ${e.runtimeType}');
    }
  }

  /// Ao voltar para o app: o dia pode ter mudado.
  void aoVoltar() {
    if (_iniciado) _depois();
  }

  /// Várias gravações seguidas viram uma sincronização só.
  void _depois() {
    _timer?.cancel();
    _timer = Timer(_espera, sincronizar);
  }

  /// Uma de cada vez, na ordem.
  Future<void> sincronizar() => _ultima = _ultima.then((_) => _sincronizar()).catchError((Object e) {
        debugPrint('Avisos: ${e.runtimeType}');
      });

  Future<void> _sincronizar() async {
    final agora = _agora();
    final hoje = soData(agora);
    final presencas = {for (final p in await _kendo.presencas()) p.data};
    final compromissos = await _kendo.compromissos(hoje, DateTime(hoje.year, hoje.month, hoje.day + diasAvisos - 1));
    final plano = planejarAvisos(
      hoje: hoje,
      treinos: await _sessoes.proximosTreinos(hoje, diasAvisos),
      // Keiko já respondido não precisa mais de aviso.
      compromissos: RegrasKendo.semKeikoRepetido(compromissos)
          .where((c) => c.data != hoje || !presencas.contains(hoje))
          .toList(),
    );
    // O de hoje pode estar atrasado pelo Android: continua, se ainda vale.
    final validos = {for (final a in plano) a.id};
    for (final id in await _agendador.agendados()) {
      if (!validos.contains(id)) await _agendador.cancelar(id);
    }
    for (final a in plano) {
      if (a.quando.isAfter(agora)) await _agendador.agendar(a);
    }
  }

  @visibleForTesting
  Future<void> encerrar() async {
    _timer?.cancel();
    await _mudancas?.cancel();
  }
}
