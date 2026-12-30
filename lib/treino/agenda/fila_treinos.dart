import '../modelos/comum.dart';
import '../modelos/sessao.dart';

/// Fila única dos treinos de academia (D-047). Dart puro.
///
/// Os treinos pendentes seguem na ordem da data, um por dia. Quem ficou para
/// trás toma o próximo dia de treino e empurra os seguintes; nenhum sai da
/// fila. Se hoje não é dia de treino, só o primeiro fica atrasado, à espera.

DateTime _diaSeguinte(DateTime d) => DateTime(d.year, d.month, d.day + 1);

/// Novas datas, por id de sessão, só das que mudam.
///
/// [diasSemana]: dias programados (1 = segunda ... 7 = domingo). [ocupados]:
/// dias que já têm um treino finalizado.
Map<String, DateTime> organizarFila(
  Iterable<Sessao> pendentes, {
  required Set<int> diasSemana,
  required DateTime hoje,
  Set<DateTime> ocupados = const {},
}) {
  final dia = soData(hoje);
  final fila = [...pendentes]..sort((a, b) {
      final c = a.data.compareTo(b.data);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  if (fila.isEmpty) return const {};
  final dias = diasSemana.isEmpty ? {for (final s in fila) s.data.weekday} : diasSemana;
  final datas = {for (final s in fila) s.data};
  bool livre(DateTime d) => !ocupados.contains(d) && (dias.contains(d.weekday) || datas.contains(d));

  final mudancas = <String, DateTime>{};
  // Último dia já usado: o próximo treino vem depois dele.
  var ultimo = DateTime(dia.year, dia.month, dia.day - 1);
  for (final (i, s) in fila.indexed) {
    if (i == 0 && s.data.isBefore(dia) && !livre(dia)) {
      ultimo = dia;
      continue;
    }
    if (s.data.isAfter(ultimo)) {
      ultimo = s.data;
      continue;
    }
    var d = _diaSeguinte(ultimo);
    while (!livre(d)) {
      d = _diaSeguinte(d);
    }
    mudancas[s.id] = ultimo = d;
  }
  return mudancas;
}

/// O que a última organização da fila mudou.
class AjusteFila {
  /// O primeiro treino que mudou de dia, com a data de antes e a de agora.
  final String nomeFicha;
  final DateTime de, para;

  /// Quantos treinos mudaram de dia, contando o primeiro.
  final int total;

  const AjusteFila({required this.nomeFicha, required this.de, required this.para, required this.total});
}
