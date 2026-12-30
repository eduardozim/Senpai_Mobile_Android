import 'dart:math';

import '../modelos/comum.dart';
import '../modelos/datas.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../modelos/kendo.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';
import 'regras_progressao.dart';

/// Regras ligadas à agenda de Kendo (PLANO.md, R3; decisões D-021 e D-022).
/// Dart puro. Valores iniciais, para revisão profissional.
abstract final class RegrasKendo {
  /// Dias antes do shiai em que o volume é reduzido.
  static const diasJanelaShiai = 10;
  static const reducaoShiai = 0.5;

  /// Treino pesado de pernas até este número de dias antes de shiai ou keiko
  /// forte gera aviso (0 = no mesmo dia).
  static const diasProtecao = 2;

  /// Compromissos entre [de] e [ate] (inclusive): eventos gravados e o keiko
  /// semanal do perfil. Num dia com keiko gravado, o semanal não se repete.
  static List<CompromissoKendo> compromissos({
    required PerfilKendoca perfil,
    required List<EventoKendo> eventos,
    required DateTime de,
    required DateTime ate,
  }) {
    final inicio = soData(de), fim = soData(ate);
    final lista = <CompromissoKendo>[
      for (final e in eventos)
        if (!e.data.isBefore(inicio) && !e.data.isAfter(fim))
          CompromissoKendo(data: e.data, tipo: e.tipo, intensidade: e.intensidade, evento: e),
    ];
    final keikoGravado = {for (final e in eventos) if (e.tipo == TipoEventoKendo.keiko) e.data};
    for (var d = inicio; !d.isAfter(fim); d = DateTime(d.year, d.month, d.day + 1)) {
      if (!perfil.diasKeiko.contains(d.weekday) || keikoGravado.contains(d)) continue;
      lista.add(CompromissoKendo(
        data: d,
        tipo: TipoEventoKendo.keiko,
        intensidade: perfil.diasKeikoForte.contains(d.weekday) ? IntensidadeKendo.forte : IntensidadeKendo.normal,
      ));
    }
    lista.sort((a, b) => a.data.compareTo(b.data));
    return lista;
  }

  /// Sem o keiko semanal nos dias que têm shiai, exame ou seminário, e com o
  /// compromisso mais importante primeiro em cada dia (D-047).
  static List<CompromissoKendo> semKeikoRepetido(List<CompromissoKendo> compromissos) {
    const ordem = [TipoEventoKendo.shiai, TipoEventoKendo.exame, TipoEventoKendo.seminario, TipoEventoKendo.keiko];
    final comEvento = {for (final c in compromissos) if (c.tipo != TipoEventoKendo.keiko) c.data};
    return [
      for (final c in compromissos)
        if (!c.recorrente || !comEvento.contains(c.data)) c,
    ]..sort((a, b) {
        final c = a.data.compareTo(b.data);
        return c != 0 ? c : ordem.indexOf(a.tipo).compareTo(ordem.indexOf(b.tipo));
      });
  }

  /// Keikos antes de [hoje]: o atrasado (o último, se for da última semana e
  /// não tiver resposta) e o histórico dos últimos [dias] dias. O keiko
  /// semanal não é gravado, então só conta como "sem resposta" depois da
  /// primeira resposta dada: antes disso o kendoca ainda não usava os botões.
  static ({CompromissoKendo? atrasado, List<({DateTime data, bool? foi})> historico}) keikosPassados({
    required PerfilKendoca perfil,
    required List<EventoKendo> eventos,
    required Map<DateTime, bool> respostas,
    required DateTime hoje,
    int dias = 30,
  }) {
    final h = soData(hoje);
    DateTime antes(int n) => DateTime(h.year, h.month, h.day - n);
    final passados = semKeikoRepetido(
      compromissos(perfil: perfil, eventos: eventos, de: antes(dias), ate: antes(1)),
    ).where((c) => c.tipo == TipoEventoKendo.keiko).toList();
    final ultimo = passados.lastOrNull;
    final atrasado =
        ultimo != null && !ultimo.data.isBefore(antes(7)) && !respostas.containsKey(ultimo.data) ? ultimo : null;
    final primeira = respostas.keys.fold<DateTime?>(null, (m, d) => m == null || d.isBefore(m) ? d : m);
    final datas = {
      for (final c in passados)
        if (c != atrasado && primeira != null && !c.data.isBefore(primeira)) c.data,
      // Respostas ficam mesmo se os dias de keiko do perfil mudarem.
      for (final d in respostas.keys)
        if (d.isBefore(h) && !d.isBefore(antes(dias))) d,
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    return (atrasado: atrasado, historico: [for (final d in datas) (data: d, foi: respostas[d])]);
  }

  /// Próximo shiai a partir de [hoje] (inclusive), ou null.
  static EventoKendo? proximoShiai(List<EventoKendo> eventos, DateTime hoje) {
    final dia = soData(hoje);
    final futuros = eventos.where((e) => e.tipo == TipoEventoKendo.shiai && !e.data.isBefore(dia)).toList()
      ..sort((a, b) => a.data.compareTo(b.data));
    return futuros.firstOrNull;
  }

  /// Shiai que coloca [dia] na janela de redução (de 1 a [diasJanelaShiai]
  /// dias antes dele), ou null.
  static EventoKendo? shiaiDaJanela(List<EventoKendo> eventos, DateTime dia) {
    final d = soData(dia);
    final candidatos = eventos.where((e) {
      if (e.tipo != TipoEventoKendo.shiai) return false;
      final faltam = e.data.difference(d).inDays;
      return faltam >= 1 && faltam <= diasJanelaShiai;
    }).toList()
      ..sort((a, b) => a.data.compareTo(b.data));
    return candidatos.firstOrNull;
  }

  /// Sugere a semana de shiai quando há shiai na janela e ainda não houve
  /// sugestão para ele ([shiaisComSugestao] são os ids já sugeridos).
  static Propor? avaliarShiai({
    required List<EventoKendo> eventos,
    required Set<String> shiaisComSugestao,
    required DateTime hoje,
  }) {
    final shiai = shiaiDaJanela(eventos, hoje);
    if (shiai == null || shiaisComSugestao.contains(shiai.id)) return null;
    final faltam = shiai.data.difference(soData(hoje)).inDays;
    return Propor(
      TipoSugestao.shiai,
      'shiai',
      'Shiai em $faltam ${faltam == 1 ? 'dia' : 'dias'} (${formatarData(shiai.data, hoje: hoje)}). '
          'Reduza o volume: as sessões planejadas até a véspera ficam com '
          '${(reducaoShiai * 100).round()}% menos séries. Mantenha a intensidade e não comece exercício novo.',
    );
  }

  /// Séries por item depois da redução de shiai (mínimo 1).
  static int seriesShiai(int series) => max(1, (series * (1 - reducaoShiai)).round());

  /// A sessão tem treino pesado de pernas? Membros inferiores ou pliometria
  /// com objetivo de força ou velocidade.
  static bool pernasPesadas(Iterable<RegistroSerie> registros, Map<String, Exercicio> exercicios) =>
      registros.any((r) {
        final categoria = exercicios[r.exercicioId]?.categoria;
        return (categoria == CategoriaExercicio.membrosInferiores || categoria == CategoriaExercicio.pliometria) &&
            (r.objetivo == ObjetivoItem.forca || r.objetivo == ObjetivoItem.velocidade);
      });

  /// Aviso para uma sessão de [dia] com pernas pesadas perto de shiai ou
  /// keiko forte (no mesmo dia ou até [diasProtecao] dias depois); null se não
  /// houver conflito.
  static String? avisoPernas(DateTime dia, List<CompromissoKendo> compromissos, {DateTime? hoje}) {
    final d = soData(dia);
    for (final c in compromissos) {
      if (!c.forte) continue;
      final dias = c.data.difference(d).inDays;
      if (dias < 0 || dias > diasProtecao) continue;
      final nome = c.tipo == TipoEventoKendo.shiai ? 'shiai' : '${c.tipo.rotulo.toLowerCase()} forte';
      final quando = dias == 0 ? 'no mesmo dia' : (dias == 1 ? 'no dia seguinte' : 'em 2 dias');
      return 'Pernas pesadas com $nome $quando (${formatarData(c.data, hoje: hoje)}). '
          'Evite treino pesado de pernas nas 48 h anteriores: considere reagendar.';
    }
    return null;
  }

  /// Usado pelas regras de progressão: progressão e semana leve ficam
  /// suspensas na janela de shiai.
  static String? motivoSuspensao(List<EventoKendo> eventos, DateTime hoje) {
    final shiai = shiaiDaJanela(eventos, hoje);
    if (shiai == null) return null;
    return 'Semana de shiai (${formatarData(shiai.data, hoje: hoje)}): progressão suspensa até lá.';
  }
}
