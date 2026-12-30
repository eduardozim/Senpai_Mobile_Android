import 'dart:math';

/// Limites aceitos nos valores do módulo. Servem para validar entrada manual,
/// importação e, no futuro, fichas geradas por IA.
abstract final class LimitesTreino {
  static const nomeMax = 80;
  static const seriesMin = 1, seriesMax = 20;
  static const alvoMin = 1, alvoMax = 10000;
  static const cargaMaxKg = 1000.0;
  static const descansoMaxS = 1800;
  static const rpeMin = 1, rpeMax = 10;
}

final _random = Random();
var _contador = 0;

/// Id único local: tempo + contador + aleatório, para não colidir quando
/// muitos registros são criados no mesmo microssegundo.
String novoId() {
  _contador = (_contador + 1) & 0xFFFF;
  final aleatorio = _random.nextInt(1 << 32).toRadixString(36);
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '-${_contador.toRadixString(36)}-$aleatorio';
}

/// Remove a hora: sessões são agendadas por dia.
DateTime soData(DateTime d) => DateTime(d.year, d.month, d.day);

String dataParaJson(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? dataDeJson(Object? v) {
  if (v is! String) return null;
  final d = DateTime.tryParse(v);
  return d == null ? null : soData(d);
}

/// Datas válidas de uma lista JSON.
List<DateTime> datasDeJson(Object? v) => v is List ? v.map(dataDeJson).whereType<DateTime>().toList() : const [];

DateTime? dataHoraDeJson(Object? v) => v is String ? DateTime.tryParse(v) : null;

int? intDeJson(Object? v) => v is num && v == v.roundToDouble() ? v.toInt() : null;

/// Dias da semana válidos (1 a 7) de uma lista JSON.
Set<int> diasDeJson(Object? v) =>
    v is List ? v.map(intDeJson).whereType<int>().where((d) => d >= 1 && d <= 7).toSet() : <int>{};

double? doubleDeJson(Object? v) => v is num ? v.toDouble() : null;

/// Retorna a mensagem de erro de um campo inteiro fora da faixa, ou null.
String? validarFaixa(String campo, int? valor, int min, int max) {
  if (valor == null) return null;
  if (valor < min || valor > max) return '$campo deve estar entre $min e $max';
  return null;
}

String? validarNome(String campo, String nome) {
  final n = nome.trim();
  if (n.isEmpty) return '$campo é obrigatório';
  if (n.length > LimitesTreino.nomeMax) {
    return '$campo deve ter no máximo ${LimitesTreino.nomeMax} caracteres';
  }
  return null;
}

String? validarCarga(double? carga) {
  if (carga == null) return null;
  if (carga.isNaN || carga < 0 || carga > LimitesTreino.cargaMaxKg) {
    return 'Carga deve estar entre 0 e ${LimitesTreino.cargaMaxKg.toStringAsFixed(0)} kg';
  }
  return null;
}
