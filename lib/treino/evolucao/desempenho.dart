import '../modelos/comum.dart';
import '../modelos/desempenho.dart';
import '../modelos/kendo.dart';
import '../progressao/regras_kendo.dart';

/// Intervalo entre baterias de testes (PLANO.md pede 4 a 8 semanas; D-024).
const semanasEntreTestes = 6;

/// Variação de [atual] em relação a [anterior], positiva quando melhorou
/// (no hexágono, tempo menor é melhora). Ex.: 0.08 = 8% melhor.
double variacao(TipoTeste tipo, double atual, double anterior) {
  if (anterior == 0) return 0;
  final bruta = (atual - anterior) / anterior;
  return tipo.maiorMelhor ? bruta : -bruta;
}

/// Situação de um tipo de teste.
class ResumoTeste {
  final TipoTeste tipo;
  final TesteDesempenho ultimo;
  final TesteDesempenho? anterior;
  final TesteDesempenho recorde;

  /// Todos os resultados, do mais antigo ao mais recente.
  final List<TesteDesempenho> historico;

  const ResumoTeste(this.tipo, this.ultimo, this.anterior, this.recorde, this.historico);

  double? get variacaoUltima => anterior == null ? null : variacao(tipo, ultimo.valor, anterior!.valor);
}

/// "10% melhor", "5% pior" ou "igual", já considerando a direção do teste.
String descreverVariacao(double v) {
  final pct = (v * 100).round();
  if (pct == 0) return 'igual';
  return '${pct.abs()}% ${pct > 0 ? 'melhor' : 'pior'}';
}

/// Ordena por data (e pelo id, para empates estáveis).
List<TesteDesempenho> ordenarTestes(Iterable<TesteDesempenho> testes) => testes.toList()
  ..sort((a, b) {
    final c = a.data.compareTo(b.data);
    return c != 0 ? c : a.id.compareTo(b.id);
  });

/// Resumo por tipo, só dos tipos com resultado.
Map<TipoTeste, ResumoTeste> resumirTestes(Iterable<TesteDesempenho> testes) {
  final resumo = <TipoTeste, ResumoTeste>{};
  for (final tipo in TipoTeste.values) {
    final lista = ordenarTestes(testes.where((t) => t.tipo == tipo));
    if (lista.isEmpty) continue;
    var recorde = lista.first;
    for (final t in lista) {
      if (tipo.melhor(t.valor, recorde.valor)) recorde = t;
    }
    resumo[tipo] = ResumoTeste(tipo, lista.last, lista.length > 1 ? lista[lista.length - 2] : null, recorde, lista);
  }
  return resumo;
}

/// Hora de fazer os testes: nunca feitos ou o último há [semanasEntreTestes]
/// semanas ou mais. Na janela de shiai, não (para não somar desgaste).
bool horaDosTestes(Iterable<TesteDesempenho> testes, List<EventoKendo> eventos, DateTime hoje) {
  final dia = soData(hoje);
  if (RegrasKendo.shiaiDaJanela(eventos, dia) != null) return false;
  if (testes.isEmpty) return true;
  final ultimo = testes.map((t) => t.data).reduce((a, b) => a.isAfter(b) ? a : b);
  return dia.difference(ultimo).inDays >= semanasEntreTestes * 7;
}
