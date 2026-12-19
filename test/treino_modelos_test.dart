import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/modelos/comum.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/exercicio.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';

/// Passa pelo texto JSON, como numa exportação de verdade.
Map<String, dynamic> _viaTexto(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

ItemFicha _item({String id = 'i1', int series = 3, int alvo = 10, int? faixaMin, int? faixaMax, double? carga}) =>
    ItemFicha(
      id: id,
      fichaId: 'f1',
      exercicioId: 'cat-remada',
      ordem: 0,
      objetivo: ObjetivoItem.forca,
      series: series,
      alvo: alvo,
      faixaMin: faixaMin,
      faixaMax: faixaMax,
      cargaKg: carga,
    );

void main() {
  group('JSON ida e volta', () {
    test('exercício', () {
      final e = catalogoInicial.first;
      final volta = Exercicio.fromJson(_viaTexto(e.toJson()))!;
      expect(volta.toJson(), e.toJson());
    });

    test('ficha completa com itens', () {
      final ficha = FichaCompleta(
        FichaTreino(id: 'f1', nome: 'Treino A', foco: FocoKendo.explosao, criadaEm: DateTime(2026, 12, 19, 8, 30)),
        [_item(faixaMin: 8, faixaMax: 12, carga: 22.5), _item(id: 'i2').copyWith(ordem: 1)],
      );
      final volta = FichaCompleta.fromJson(_viaTexto(ficha.toJson()))!;
      expect(volta.toJson(), ficha.toJson());
    });

    test('sessão completa com séries', () {
      final sessao = SessaoCompleta(
        Sessao(id: 's1', fichaId: 'f1', data: DateTime(2026, 12, 20), status: StatusSessao.concluida, rpeSessao: 7),
        [
          const RegistroSerie(
            id: 'r1',
            sessaoId: 's1',
            itemFichaId: 'i1',
            exercicioId: 'cat-remada',
            ordemItem: 0,
            numero: 1,
            objetivo: ObjetivoItem.velocidade,
            alvoPlanejado: 5,
            cargaPlanejadaKg: 20,
            descansoS: 120,
          ).concluir(rpe: 6, rapida: true),
        ],
      );
      final volta = SessaoCompleta.fromJson(_viaTexto(sessao.toJson()))!;
      expect(volta.toJson(), sessao.toJson());
      expect(sessao.toJson()['data'], '2026-12-20');
    });

    test('valor de enum desconhecido invalida o registro; foco desconhecido é ignorado', () {
      final json = catalogoInicial.first.toJson();
      expect(Exercicio.fromJson({...json, 'categoria': 'inexistente'}), isNull);
      expect(Exercicio.fromJson({...json, 'focos': ['explosao', 'voar']})!.focos, [FocoKendo.explosao]);
    });

    test('item inválido invalida a ficha inteira', () {
      final json = FichaCompleta(
        FichaTreino(id: 'f1', nome: 'A', criadaEm: DateTime(2026)),
        [_item()],
      ).toJson();
      (json['itens'] as List).add({'id': 'x'});
      expect(FichaCompleta.fromJson(json), isNull);
    });
  });

  group('validação', () {
    test('item da ficha', () {
      expect(_item().validar(), isNull);
      expect(_item(series: 0).validar(), contains('Séries'));
      expect(_item(alvo: 0).validar(), contains('Alvo'));
      expect(_item(carga: -1).validar(), contains('Carga'));
      expect(_item(faixaMin: 8).validar(), contains('mínimo e o máximo'));
      expect(_item(faixaMin: 12, faixaMax: 8).validar(), contains('maior'));
    });

    test('nome obrigatório e com limite', () {
      expect(FichaTreino(id: 'f', nome: '  ', criadaEm: DateTime(2026)).validar(), contains('obrigatório'));
      expect(FichaTreino(id: 'f', nome: 'x' * 81, criadaEm: DateTime(2026)).validar(), contains('máximo'));
    });

    test('RPE de 1 a 10', () {
      final s = Sessao(id: 's', fichaId: 'f', data: DateTime(2026));
      expect(s.copyWith(rpeSessao: 10).validar(), isNull);
      expect(s.copyWith(rpeSessao: 11).validar(), contains('RPE'));
    });
  });

  test('concluir assume o planejado e desfazer limpa o realizado', () {
    const r = RegistroSerie(
      id: 'r',
      sessaoId: 's',
      itemFichaId: 'i',
      exercicioId: 'cat-remada',
      ordemItem: 0,
      numero: 1,
      objetivo: ObjetivoItem.forca,
      alvoPlanejado: 10,
      cargaPlanejadaKg: 30,
      descansoS: 90,
    );
    final feito = r.concluir();
    expect((feito.concluida, feito.alvoFeito, feito.cargaFeitaKg), (true, 10, 30.0));
    expect(r.concluir(alvoFeito: 8).alvoFeito, 8);
    final desfeito = feito.desfazer();
    expect((desfeito.concluida, desfeito.alvoFeito, desfeito.cargaFeitaKg), (false, null, null));
  });

  test('catálogo: ids únicos com prefixo, válidos e não personalizados', () {
    final ids = catalogoInicial.map((e) => e.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final e in catalogoInicial) {
      expect(e.id, startsWith('cat-'));
      expect(e.validar(), isNull, reason: e.id);
      expect(e.personalizado, isFalse, reason: e.id);
      expect(e.focos, isNotEmpty, reason: e.id);
    }
    // Todas as categorias têm pelo menos um exercício.
    expect(catalogoInicial.map((e) => e.categoria).toSet(), CategoriaExercicio.values.toSet());
  });

  test('novoId não repete em sequência rápida', () {
    final ids = List.generate(5000, (_) => novoId());
    expect(ids.toSet().length, ids.length);
  });
}
