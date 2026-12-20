import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/evolucao/estatisticas.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/exercicio.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';

final hoje = DateTime(2026, 12, 23); // quarta-feira

Sessao sessao(String id, DateTime data, StatusSessao status, {int? rpe}) =>
    Sessao(id: id, fichaId: 'f1', data: data, status: status, rpeSessao: rpe);

RegistroSerie serie(String sessaoId, int n, {String ex = 'e1', int alvo = 10, int? feito, double? carga, bool feita = true}) =>
    RegistroSerie(
      id: '$sessaoId-$ex-$n',
      sessaoId: sessaoId,
      itemFichaId: 'i-$ex',
      exercicioId: ex,
      ordemItem: 0,
      numero: n,
      objetivo: ObjetivoItem.forca,
      alvoPlanejado: alvo,
      cargaPlanejadaKg: carga,
      descansoS: 60,
      alvoFeito: feita ? (feito ?? alvo) : null,
      cargaFeitaKg: feita ? carga : null,
      concluida: feita,
    );

void main() {
  test('Epley', () {
    expect(umRmEpley(100, 1), 100);
    expect(umRmEpley(60, 10), closeTo(80, 0.001));
  });

  group('evolução do exercício', () {
    final s1 = SessaoCompleta(sessao('a', DateTime(2026, 12, 1), StatusSessao.concluida), [
      serie('a', 1, carga: 20),
      serie('a', 2, carga: 20, feito: 8),
      serie('a', 3, carga: 20, feita: false),
      serie('a', 1, ex: 'outro', carga: 50),
    ]);
    final s2 = SessaoCompleta(sessao('b', DateTime(2026, 12, 8), StatusSessao.parcial), [
      serie('b', 1, carga: 25, feito: 6),
    ]);
    final pulada = SessaoCompleta(sessao('c', DateTime(2026, 12, 10), StatusSessao.pulada), [
      serie('c', 1, carga: 99),
    ]);

    test('um ponto por sessão feita, só com séries concluídas', () {
      final pontos = evolucaoExercicio('e1', TipoMedida.repeticoes, [s2, s1, pulada]);
      expect(pontos.map((p) => p.sessaoId), ['a', 'b']);
      final a = pontos.first;
      expect(a.series, 2);
      expect(a.melhorSerie, 10);
      expect(a.total, 18);
      expect(a.cargaMax, 20);
      expect(a.volumeKg, 360);
      expect(a.umRm, closeTo(20 * (1 + 10 / 30), 0.001));
    });

    test('recordes e métricas disponíveis', () {
      final pontos = evolucaoExercicio('e1', TipoMedida.repeticoes, [s1, s2]);
      expect(recorde(pontos, MetricaExercicio.cargaMax)!.valor, 25);
      expect(recorde(pontos, MetricaExercicio.cargaMax)!.data, DateTime(2026, 12, 8));
      expect(recorde(pontos, MetricaExercicio.melhorSerie)!.data, DateTime(2026, 12, 1));
      expect(metricasDisponiveis(pontos), MetricaExercicio.values);
    });

    test('sem carga ou medido em tempo: só melhor série', () {
      final prancha = SessaoCompleta(sessao('p', DateTime(2026, 12, 2), StatusSessao.concluida), [
        serie('p', 1, alvo: 45),
        serie('p', 2, alvo: 45, feito: 50),
      ]);
      final pontos = evolucaoExercicio('e1', TipoMedida.tempo, [prancha]);
      expect(pontos.single.cargaMax, isNull);
      expect(pontos.single.umRm, isNull);
      expect(metricasDisponiveis(pontos), [MetricaExercicio.melhorSerie]);
      expect(recorde(pontos, MetricaExercicio.melhorSerie)!.valor, 50);
    });
  });

  group('painel', () {
    final sessoes = [
      sessao('1', DateTime(2026, 12, 21), StatusSessao.concluida, rpe: 8), // semana atual
      sessao('2', DateTime(2026, 12, 23), StatusSessao.parcial, rpe: 6), // hoje, feita
      sessao('3', DateTime(2026, 12, 23), StatusSessao.planejada), // hoje, ainda não
      sessao('4', DateTime(2026, 12, 16), StatusSessao.pulada),
      sessao('5', DateTime(2026, 12, 15), StatusSessao.concluida, rpe: 7),
      sessao('6', DateTime(2026, 12, 2), StatusSessao.concluida),
      sessao('7', DateTime(2026, 12, 22), StatusSessao.planejada), // atrasada
      sessao('8', DateTime(2026, 12, 28), StatusSessao.planejada), // futura
    ];

    test('sessões por semana', () {
      final semanas = sessoesPorSemana(sessoes, hoje: hoje, semanas: 4);
      expect(semanas.map((s) => s.$1), [
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 21),
      ]);
      expect(semanas.map((s) => s.$2), [1, 0, 1, 2]);
    });

    test('aderência conta o que já deveria ter acontecido', () {
      // Previstas: 1, 2, 4, 5, 6, 7 (a 3 é de hoje e ainda não foi feita;
      // a 8 é futura). Feitas: 1, 2, 5, 6.
      expect(aderencia(sessoes, hoje: hoje), closeTo(4 / 6, 0.001));
      expect(aderencia(sessoes, hoje: hoje, desde: DateTime(2026, 12, 20)), closeTo(2 / 3, 0.001));
      expect(aderencia(const [], hoje: hoje), isNull);
    });

    test('semanas seguidas', () {
      expect(semanasSeguidas(sessoes, hoje: hoje), 2);
      // Semana atual ainda sem treino: conta a partir da anterior.
      expect(semanasSeguidas(sessoes.where((s) => s.id != '1' && s.id != '2'), hoje: hoje), 1);
    });

    test('RPE médio', () {
      expect(rpeMedio(sessoes, desde: DateTime(2026, 12, 14)), 7);
      expect(rpeMedio(sessoes, desde: DateTime(2026, 12, 24)), isNull);
    });

    test('séries por categoria e exercícios com histórico', () {
      const exercicios = {
        'e1': Exercicio(id: 'e1', nome: 'Remada', categoria: CategoriaExercicio.ombro, tipoMedida: TipoMedida.repeticoes),
        'e2': Exercicio(id: 'e2', nome: 'Prancha', categoria: CategoriaExercicio.core, tipoMedida: TipoMedida.tempo),
      };
      final completas = [
        SessaoCompleta(sessoes[0], [serie('1', 1), serie('1', 2), serie('1', 1, ex: 'e2'), serie('1', 2, ex: 'e2', feita: false)]),
        SessaoCompleta(sessoes[5], [serie('6', 1, ex: 'e2')]),
      ];
      expect(seriesPorCategoria(completas, exercicios, desde: DateTime(2026, 12, 14)), {
        CategoriaExercicio.ombro: 2,
        CategoriaExercicio.core: 1,
      });
      final lista = exerciciosComHistorico(completas, exercicios);
      expect(lista.map((r) => (r.exercicio.id, r.sessoes)), [('e2', 2), ('e1', 1)]); // mesmo dia: por nome
      expect(lista.first.ultima, DateTime(2026, 12, 21));
    });
  });
}
