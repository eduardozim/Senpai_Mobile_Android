import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/progressao.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';
import 'package:senpaimobile/treino/progressao/regras_progressao.dart';

final hoje = DateTime(2026, 12, 21); // segunda-feira

ItemFicha item(
  ObjetivoItem objetivo, {
  int series = 3,
  int alvo = 10,
  int? faixaMin,
  int? faixaMax,
  double? carga,
  int descanso = 60,
}) =>
    ItemFicha(
      id: 'i1',
      fichaId: 'f1',
      exercicioId: 'e1',
      ordem: 0,
      objetivo: objetivo,
      series: series,
      alvo: alvo,
      faixaMin: faixaMin,
      faixaMax: faixaMax,
      cargaKg: carga,
      descansoS: descanso,
    );

/// Sessão do item com o planejado de [i]. [feitos] define o realizado de cada
/// série (padrão: o planejado); null numa posição = série não feita.
SessaoDoItem sessao(
  ItemFicha i, {
  int diasAtras = 0,
  List<int?>? feitos,
  int? rpe = 7,
  bool? rapida,
  double? cargaFeita,
}) {
  final valores = feitos ?? List<int?>.filled(i.series, i.alvo);
  return SessaoDoItem(
    data: DateTime(hoje.year, hoje.month, hoje.day - diasAtras),
    rpeSessao: rpe,
    series: [
      for (var n = 0; n < i.series; n++)
        RegistroSerie(
          id: 's$n',
          sessaoId: 'x',
          itemFichaId: i.id,
          exercicioId: i.exercicioId,
          ordemItem: 0,
          numero: n + 1,
          objetivo: i.objetivo,
          alvoPlanejado: i.alvo,
          cargaPlanejadaKg: i.cargaKg,
          descansoS: i.descansoS,
          alvoFeito: valores[n],
          cargaFeitaKg: valores[n] == null ? null : (cargaFeita ?? i.cargaKg),
          concluida: valores[n] != null,
          rapida: rapida,
        ),
    ],
  );
}

ResultadoRegra avaliar(
  ItemFicha i,
  List<SessaoDoItem> historico, {
  CategoriaExercicio categoria = CategoriaExercicio.ombro,
  List<RegistroDor> dores = const [],
}) =>
    RegrasProgressao.avaliar(item: i, categoria: categoria, historico: historico, dores: dores, hoje: hoje);

ValoresItem? para(ResultadoRegra r) => (r as Propor).para;

void main() {
  group('força', () {
    final base = item(ObjetivoItem.forca, alvo: 8, faixaMin: 8, faixaMax: 12, carga: 20);

    test('meta cumprida abaixo do topo sobe uma repetição', () {
      final r = avaliar(base, [sessao(base)]);
      expect(r, isA<Propor>());
      expect((r as Propor).regra, 'forca.reps');
      expect(r.para!.alvo, 9);
      expect(r.para!.cargaKg, 20);
    });

    test('sobe direto para o menor realizado, sem passar do topo', () {
      expect(para(avaliar(base, [sessao(base, feitos: [11, 10, 10])]))!.alvo, 10);
      expect(para(avaliar(base, [sessao(base, feitos: [15, 14, 13])]))!.alvo, 12);
    });

    test('no topo sobe a carga (+2,5 kg) e volta ao início da faixa', () {
      final topo = base.copyWith(alvo: 12);
      final r = avaliar(topo, [sessao(topo)]) as Propor;
      expect(r.tipo, TipoSugestao.carga);
      expect(r.para, const ValoresItem(series: 3, alvo: 8, cargaKg: 22.5, descansoS: 60));
    });

    test('membros inferiores sobem 5 kg', () {
      final topo = base.copyWith(alvo: 12);
      final r = avaliar(topo, [sessao(topo)], categoria: CategoriaExercicio.membrosInferiores);
      expect(para(r)!.cargaKg, 25);
    });

    test('RPE acima de 8 mantém', () {
      expect(avaliar(base, [sessao(base, rpe: 9)]), isA<Manter>());
    });

    test('RPE da série tem prioridade sobre o da sessão', () {
      final s = sessao(base, rpe: 6);
      final comRpe = SessaoDoItem(
        data: s.data,
        rpeSessao: 6,
        series: [for (final r in s.series) r.concluir(rpe: 9)],
      );
      expect(avaliar(base, [comRpe]), isA<Manter>());
    });

    test('no topo sem carga sugere variação, sem mudar valores', () {
      final semCarga = item(ObjetivoItem.forca, alvo: 12, faixaMin: 8, faixaMax: 12);
      final r = avaliar(semCarga, [sessao(semCarga)]) as Propor;
      expect(r.tipo, TipoSugestao.variacao);
      expect(r.para, ValoresItem.deItem(semCarga));
    });
  });

  group('falha', () {
    final base = item(ObjetivoItem.forca, alvo: 10, faixaMin: 8, faixaMax: 12, carga: 40);
    SessaoDoItem falhou(int dias) => sessao(base, diasAtras: dias, feitos: [10, 10, 7]);

    test('1 e 2 falhas mantêm', () {
      expect(avaliar(base, [falhou(0)]), isA<Manter>());
      final r = avaliar(base, [falhou(0), falhou(3)]);
      expect(r, isA<Manter>());
      expect(r.motivo, contains('2 sessões'));
    });

    test('3 falhas seguidas reduzem a carga em 10%', () {
      final r = avaliar(base, [falhou(0), falhou(3), falhou(6)]) as Propor;
      expect(r.regra, 'falha.reducao');
      expect(r.para!.cargaKg, 36);
    });

    test('série não feita conta como falha', () {
      final r = avaliar(base, [
        sessao(base, feitos: [10, 10, null]),
        falhou(3),
        falhou(6),
      ]);
      expect(r, isA<Propor>());
    });

    test('carga feita abaixo da planejada conta como falha', () {
      expect(avaliar(base, [sessao(base, cargaFeita: 35)]), isA<Manter>());
    });

    test('sem carga reduz o alvo', () {
      final semCarga = item(ObjetivoItem.resistencia, alvo: 20);
      SessaoDoItem f(int d) => sessao(semCarga, diasAtras: d, feitos: [20, 20, 10]);
      expect(para(avaliar(semCarga, [f(0), f(2), f(4)]))!.alvo, 18);
    });

    test('um sucesso no meio zera a contagem', () {
      expect(avaliar(base, [falhou(0), falhou(3), sessao(base, diasAtras: 6), falhou(9)]), isA<Manter>());
    });
  });

  group('histórico', () {
    final base = item(ObjetivoItem.forca, alvo: 8, faixaMin: 8, faixaMax: 12, carga: 20);

    test('sem sessões mantém', () {
      expect(avaliar(base, []), isA<Manter>());
    });

    test('sessão com planejado diferente do atual não conta', () {
      final antigo = base.copyWith(cargaKg: 17.5);
      expect(avaliar(base, [sessao(antigo)]), isA<Manter>());
    });

    test('ignora sessões em que o item não foi feito', () {
      final r = avaliar(base, [
        sessao(base, feitos: [null, null, null]),
        sessao(base, diasAtras: 3),
      ]);
      expect(r, isA<Propor>());
    });
  });

  group('velocidade', () {
    final base = item(ObjetivoItem.velocidade, series: 4, alvo: 5, faixaMin: 3, faixaMax: 6, carga: 10, descanso: 150);

    test('precisa de 2 sessões seguidas com execução rápida', () {
      expect(avaliar(base, [sessao(base, rapida: true)]), isA<Manter>());
      expect(avaliar(base, [sessao(base, rapida: true), sessao(base, diasAtras: 3)]), isA<Manter>());
    });

    test('2 sessões rápidas sobem 2,5 kg sem mudar as repetições', () {
      final r = avaliar(base, [sessao(base, rapida: true), sessao(base, diasAtras: 3, rapida: true)]) as Propor;
      expect(r.regra, 'velocidade.carga');
      expect(r.para!.cargaKg, 12.5);
      expect(r.para!.alvo, 5);
    });

    test('faixa de academia (12-15): repetições até o topo, depois a carga', () {
      final academia = item(ObjetivoItem.velocidade, series: 3, alvo: 14, faixaMin: 12, faixaMax: 15, carga: 4);
      ResultadoRegra rapida(ItemFicha i) =>
          avaliar(i, [sessao(i, rapida: true), sessao(i, diasAtras: 3, rapida: true)]);
      expect(avaliar(academia, [sessao(academia), sessao(academia, diasAtras: 3)]), isA<Manter>());
      final reps = rapida(academia) as Propor;
      expect((reps.regra, reps.para!.alvo, reps.para!.cargaKg), ('velocidade.reps', 15, 4));
      final carga = rapida(reps.para!.aplicarEm(academia)) as Propor;
      expect((carga.regra, carga.para!.alvo, carga.para!.cargaKg), ('velocidade.carga', 12, 6.5));
    });

    test('sem carga sugere variação mais difícil', () {
      final semCarga = item(ObjetivoItem.velocidade, alvo: 6);
      final r = avaliar(semCarga, [sessao(semCarga, rapida: true), sessao(semCarga, diasAtras: 2, rapida: true)]);
      expect((r as Propor).tipo, TipoSugestao.variacao);
    });
  });

  group('resistência', () {
    test('ordem: reps, séries, descanso e carga', () {
      var i = item(ObjetivoItem.resistencia, series: 3, alvo: 19, faixaMin: 12, faixaMax: 20, carga: 10, descanso: 45);
      final passos = <String>[];
      for (var k = 0; k < 6; k++) {
        final r = avaliar(i, [sessao(i)]) as Propor;
        passos.add(r.regra);
        i = r.para!.aplicarEm(i);
      }
      expect(passos, [
        'resistencia.reps', // 19 -> 20
        'resistencia.series', // 3 -> 4
        'resistencia.series', // 4 -> 5
        'resistencia.descanso', // 45 -> 30
        'resistencia.carga', // 10 -> 12,5 kg, volta a 12 reps
        'resistencia.reps',
      ]);
      expect(i.series, 5);
      expect(i.descansoS, 30);
      expect(i.cargaKg, 12.5);
      expect(i.alvo, 13);
    });

    test('sem faixa sobe o alvo em 10%', () {
      final prancha = item(ObjetivoItem.resistencia, alvo: 30);
      expect(para(avaliar(prancha, [sessao(prancha)]))!.alvo, 33);
    });
  });

  group('prevenção', () {
    final base = item(ObjetivoItem.prevencao, alvo: 12);

    test('só progride depois de 2 semanas cumprindo a meta', () {
      expect(avaliar(base, [sessao(base), sessao(base, diasAtras: 7)]), isA<Manter>());
      final r = avaliar(base, [sessao(base), sessao(base, diasAtras: 7), sessao(base, diasAtras: 14)]);
      expect(para(r)!.alvo, 13);
    });
  });

  group('dor', () {
    final base = item(ObjetivoItem.forca, alvo: 8, faixaMin: 8, faixaMax: 12, carga: 20);
    RegistroDor dor(int diasAtras, {String? exercicio = 'e1'}) => RegistroDor(
          id: 'd',
          exercicioId: exercicio,
          regiao: 'Ombro',
          intensidade: 5,
          data: DateTime(hoje.year, hoje.month, hoje.day - diasAtras, 18),
        );

    test('dor no exercício nos últimos 14 dias bloqueia', () {
      expect(avaliar(base, [sessao(base)], dores: [dor(14)]), isA<Bloqueado>());
    });

    test('dor mais antiga ou em outro exercício não bloqueia', () {
      expect(avaliar(base, [sessao(base)], dores: [dor(15)]), isA<Propor>());
      expect(avaliar(base, [sessao(base)], dores: [dor(1, exercicio: 'outro')]), isA<Propor>());
      expect(avaliar(base, [sessao(base)], dores: [dor(1, exercicio: null)]), isA<Propor>());
    });
  });

  group('semana leve', () {
    List<DateTime> semanas(int n) => [for (var k = 0; k < n; k++) DateTime(hoje.year, hoje.month, hoje.day - 7 * k)];

    test('sugere depois de 5 semanas seguidas', () {
      expect(RegrasProgressao.avaliarDeload(datasTreinos: semanas(4), hoje: hoje), isNull);
      final r = RegrasProgressao.avaliarDeload(datasTreinos: semanas(5), hoje: hoje);
      expect(r!.tipo, TipoSugestao.deload);
      expect(r.para, isNull);
    });

    test('semana sem treino quebra a sequência', () {
      final datas = semanas(6)..removeAt(2);
      expect(RegrasProgressao.avaliarDeload(datasTreinos: datas, hoje: hoje), isNull);
    });

    test('conta só as semanas depois da última semana leve', () {
      final r = RegrasProgressao.avaliarDeload(
        datasTreinos: semanas(8),
        ultimaSemanaLeve: DateTime(2026, 11, 30),
        hoje: hoje,
      );
      expect(r, isNull);
    });

    test('não repete em menos de 7 dias', () {
      expect(
        RegrasProgressao.avaliarDeload(
            datasTreinos: semanas(6), ultimaSugestao: DateTime(2026, 12, 18), hoje: hoje),
        isNull,
      );
    });

    test('reduz 40% das séries, com mínimo de 1', () {
      expect([1, 2, 3, 4, 5].map(RegrasProgressao.seriesSemanaLeve), [1, 1, 2, 2, 3]);
    });
  });

  group('modelos', () {
    test('descreve as mudanças', () {
      const de = ValoresItem(series: 3, alvo: 12, cargaKg: 20, descansoS: 60);
      const para = ValoresItem(series: 3, alvo: 8, cargaKg: 22.5, descansoS: 60);
      expect(descreverMudancas(de, para, TipoMedida.repeticoes), [
        'Repetições: 12 → 8 reps',
        'Carga: 20 kg → 22,5 kg',
      ]);
    });

    test('sugestão e dor fazem ida e volta em JSON', () {
      final s = SugestaoProgressao(
        id: 's1',
        fichaId: 'f1',
        itemFichaId: 'i1',
        exercicioId: 'e1',
        tipo: TipoSugestao.carga,
        regra: 'forca.carga',
        motivo: 'm',
        de: const ValoresItem(series: 3, alvo: 12, cargaKg: 20, descansoS: 60),
        para: const ValoresItem(series: 3, alvo: 8, cargaKg: 22.5, descansoS: 60),
        criadaEm: DateTime(2026, 12, 21, 10),
      );
      final lida = SugestaoProgressao.fromJson(s.toJson())!;
      expect(lida.toJson(), s.toJson());

      final d = RegistroDor(id: 'd1', regiao: 'Joelho', intensidade: 4, data: DateTime(2026, 12, 20, 9));
      expect(RegistroDor.fromJson(d.toJson())!.toJson(), d.toJson());
      expect(d.validar(), isNull);
      expect(RegistroDor(id: 'd2', regiao: ' ', intensidade: 4, data: hoje).validar(), isNotNull);
      expect(RegistroDor(id: 'd3', regiao: 'Joelho', intensidade: 11, data: hoje).validar(), isNotNull);
    });
  });
}
