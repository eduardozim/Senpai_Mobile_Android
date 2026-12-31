import '../modelos/comum.dart';
import '../modelos/kendo.dart';
import 'mensagens_aviso.dart';

/// Um aviso por dia de treino, no começo do dia (D-049). Dart puro.
class AvisoTreino {
  final DateTime quando;
  final MensagemAviso mensagem;
  const AvisoTreino(this.quando, this.mensagem);

  /// Um por dia: reagendar o mesmo dia troca o aviso em vez de repetir.
  int get id =>
      DateTime.utc(quando.year, quando.month, quando.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
}

/// Antes de quem treina bem cedo sair de casa.
const horaAviso = (hora: 5, minuto: 30);

/// Dias agendados de cada vez. Renovam quando o app é usado.
const diasAvisos = 14;

/// [treinos]: ficha de academia por dia. [compromissos]: os de Kendo, já com o
/// mais importante primeiro em cada dia (`RegrasKendo.semKeikoRepetido`).
List<AvisoTreino> planejarAvisos({
  required DateTime hoje,
  required Map<DateTime, String> treinos,
  required List<CompromissoKendo> compromissos,
}) {
  final h = soData(hoje);
  return [
    for (var i = 0; i < diasAvisos; i++)
      if (DateTime(h.year, h.month, h.day + i) case final dia)
        if (_tipo(treinos[dia], compromissos.where((c) => c.data == dia).firstOrNull) case final tipo?)
          AvisoTreino(
            DateTime(dia.year, dia.month, dia.day, horaAviso.hora, horaAviso.minuto),
            mensagemDoDia(tipo, dia, treino: treinos[dia] ?? ''),
          ),
  ];
}

TipoAviso? _tipo(String? treino, CompromissoKendo? kendo) => switch (kendo?.tipo) {
      TipoEventoKendo.shiai => TipoAviso.shiai,
      TipoEventoKendo.exame => TipoAviso.exame,
      TipoEventoKendo.seminario => TipoAviso.seminario,
      TipoEventoKendo.keiko => treino == null ? TipoAviso.keiko : TipoAviso.academiaEKeiko,
      null => treino == null ? null : TipoAviso.academia,
    };
