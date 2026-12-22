import 'package:shared_preferences/shared_preferences.dart';

import '../dados/fc_repositorio.dart';
import '../dados/kendo_repositorio.dart';
import '../modelos/sessao.dart';
import '../modelos/wearable.dart';
import 'fonte_wearable.dart';

/// Liga a fonte de wearable às sessões: lê a FC do período da sessão, resume
/// e grava (T5.2).
class ServicoFc {
  final FonteWearable fonte;
  final FcRepositorio _repo;
  final KendoRepositorio _kendo;
  ServicoFc(this.fonte, this._repo, this._kendo);

  /// Preferência do aparelho, não do kendoca: não vai no backup (cada celular
  /// pede a própria permissão).
  static const _chaveLigado = 'treino.wearable.healthConnect';

  Future<bool> ligado() async => (await SharedPreferences.getInstance()).getBool(_chaveLigado) ?? false;

  Future<void> definirLigado(bool ligado) async =>
      (await SharedPreferences.getInstance()).setBool(_chaveLigado, ligado);

  /// Só a sessão com início e fim registrados tem um período para ler.
  static bool temPeriodo(Sessao s) =>
      s.iniciadaEm != null && s.concluidaEm != null && s.concluidaEm!.isAfter(s.iniciadaEm!);

  /// Lê, resume e grava (substituindo o resumo anterior). Null se a fonte não
  /// tiver nenhuma amostra no período: o relógio pode ainda não ter
  /// sincronizado. Lança [ErroWearable].
  Future<ResumoFc?> buscar(Sessao sessao, {DateTime? agora}) async {
    if (!temPeriodo(sessao)) return null;
    final inicio = sessao.iniciadaEm!, fim = sessao.concluidaEm!;
    final leitura = await fonte.ler(inicio, fim);
    final perfil = await _kendo.perfil();
    final resumo = ResumoFc.calcular(
      sessaoId: sessao.id,
      inicio: inicio,
      fim: fim,
      leitura: leitura,
      fcReferencia: perfil.fcMaxima,
      fonte: fonte.id,
      lidoEm: agora ?? DateTime.now(),
    );
    if (resumo != null) await _repo.salvar(resumo);
    return resumo;
  }
}
