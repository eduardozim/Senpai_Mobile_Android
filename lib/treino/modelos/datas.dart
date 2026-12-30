import 'comum.dart';

const _diasCurtos = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

/// Rótulo curto do dia da semana (`DateTime.weekday`: 1 = segunda).
String diaSemanaCurto(int weekday) => _diasCurtos[weekday - 1];

/// "Seg, 21/12" (com o ano se for diferente de [hoje]).
String formatarData(DateTime d, {DateTime? hoje}) {
  final ref = hoje ?? DateTime.now();
  final dia = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  final ano = d.year == ref.year ? '' : '/${d.year}';
  return '${diaSemanaCurto(d.weekday)}, $dia$ano';
}

/// "20/01/2027".
String formatarDataCompleta(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Datas da repetição semanal: a partir de [inicio] (inclusive), durante
/// [semanas] semanas, nos [diasSemana] marcados (1 = segunda ... 7 = domingo).
List<DateTime> datasRepeticao(DateTime inicio, Set<int> diasSemana, int semanas) {
  final primeiro = soData(inicio);
  return [
    for (var i = 0; i < semanas * 7; i++)
      if (diasSemana.contains(DateTime(primeiro.year, primeiro.month, primeiro.day + i).weekday))
        DateTime(primeiro.year, primeiro.month, primeiro.day + i),
  ];
}

/// Formata número sem ",0" desnecessário: 20 -> "20", 22.5 -> "22,5".
String formatarNumero(double v) {
  final texto = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  return texto.replaceAll('.', ',');
}

/// Lê número digitado com vírgula ou ponto; null se vazio ou inválido.
double? lerNumero(String texto) {
  final t = texto.trim().replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}
