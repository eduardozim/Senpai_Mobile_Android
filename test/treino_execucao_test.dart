import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/ficha_repositorio.dart';
import 'package:senpaimobile/treino/dados/sessao_repositorio.dart';
import 'package:senpaimobile/treino/execucao/descanso_timer.dart';
import 'package:senpaimobile/treino/modelos/datas.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/padroes.dart';

void main() {
  group('DescansoTimer', () {
    test('conta, bipa em 3-2-1 e avisa no fim', () {
      var contagens = 0, fins = 0;
      final t = DescansoTimer(onContagem: () => contagens++, onFim: () => fins++);
      t.iniciar(5);
      expect((t.ativo, t.restante, t.progresso), (true, 5, 0.0));
      for (var i = 0; i < 5; i++) {
        t.tick();
      }
      expect((t.ativo, contagens, fins), (false, 3, 1));
      t.tick();
      expect(fins, 1, reason: 'parado não conta mais');
      t.dispose();
    });

    test('+15 s soma ao restante e ao total; pular não chama o fim', () {
      var fins = 0;
      final t = DescansoTimer(onFim: () => fins++);
      t.iniciar(10);
      t.tick();
      t.adicionar(15);
      expect((t.restante, t.total), (24, 25));
      t.pular();
      expect((t.ativo, fins), (false, 0));
      t.adicionar(15);
      expect(t.ativo, isFalse, reason: 'não reativa depois de pular');
      t.dispose();
    });

    test('iniciar com zero não liga', () {
      final t = DescansoTimer()..iniciar(0);
      expect(t.ativo, isFalse);
      t.dispose();
    });
  });

  group('datas', () {
    test('repetição semanal nos dias marcados', () {
      // 2026-12-21 é segunda-feira.
      final datas = datasRepeticao(DateTime(2026, 12, 21, 15), {1, 4}, 2);
      expect(datas, [
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 28),
        DateTime(2026, 12, 31),
      ]);
      expect(datasRepeticao(DateTime(2026, 12, 21), {}, 4), isEmpty);
    });

    test('formatação e leitura de números e datas', () {
      expect(formatarData(DateTime(2026, 12, 21), hoje: DateTime(2026, 1, 1)), 'Seg, 21/12');
      expect(formatarData(DateTime(2027, 1, 4), hoje: DateTime(2026, 1, 1)), 'Seg, 04/01/2027');
      expect(formatarNumero(20), '20');
      expect(formatarNumero(22.5), '22,5');
      expect(lerNumero('22,5'), 22.5);
      expect(lerNumero(' '), isNull);
      expect(lerNumero('abc'), isNull);
    });
  });

  test('valores iniciais por objetivo são válidos e sem faixa fora de repetições', () {
    for (final o in ObjetivoItem.values) {
      for (final m in TipoMedida.values) {
        final p = PadraoItem.para(o, m);
        final item = ItemFicha(
          id: 'i',
          fichaId: 'f',
          exercicioId: 'e',
          ordem: 0,
          objetivo: o,
          series: p.series,
          alvo: p.alvo,
          faixaMin: p.faixaMin,
          faixaMax: p.faixaMax,
          descansoS: p.descansoS,
        );
        expect(item.validar(), isNull, reason: '$o/$m');
        if (m != TipoMedida.repeticoes) expect(p.faixaMin, isNull, reason: '$o/$m');
      }
    }
    expect(PadraoItem.para(ObjetivoItem.forca, TipoMedida.repeticoes).series, 3);
    expect(PadraoItem.para(ObjetivoItem.velocidade, TipoMedida.repeticoes).descansoS, 150);
  });

  group('sessões: ações da F1', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late BancoTreino db;
    late SessaoRepositorio sessoes;

    setUp(() async {
      db = BancoTreino(NativeDatabase.memory());
      sessoes = SessaoRepositorio(db);
      await FichaRepositorio(db).salvar(FichaCompleta(
        FichaTreino(id: 'f1', nome: 'Treino A', criadaEm: DateTime(2026)),
        const [
          ItemFicha(
            id: 'i1',
            fichaId: 'f1',
            exercicioId: 'cat-remada',
            ordem: 0,
            objetivo: ObjetivoItem.forca,
            series: 2,
            alvo: 10,
          ),
        ],
      ));
    });
    tearDown(() => db.close());

    test('agendarVarias cria uma sessão por data', () async {
      final criadas = await sessoes.agendarVarias(
        fichaId: 'f1',
        datas: datasRepeticao(DateTime(2026, 12, 21), {1, 3, 5}, 2),
      );
      expect(criadas.length, 6);
      expect((await sessoes.listar()).length, 6);
      await expectLater(sessoes.agendarVarias(fichaId: 'f1', datas: const []), throwsA(isA<ArgumentError>()));
    });

    test('iniciar só muda sessão planejada; finalizar define o status pelo que foi feito', () async {
      final s = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      await sessoes.iniciar(s.sessao.id);
      var lida = (await sessoes.obter(s.sessao.id))!;
      expect(lida.sessao.status, StatusSessao.andamento);
      expect(lida.sessao.iniciadaEm, isNotNull);

      await sessoes.atualizarRegistro(lida.registros.first.concluir());
      final parcial = await sessoes.finalizar(s.sessao.id, rpe: 8, observacao: '  cansado  ');
      expect((parcial.status, parcial.rpeSessao, parcial.observacao), (StatusSessao.parcial, 8, 'cansado'));

      await sessoes.iniciar(s.sessao.id);
      expect((await sessoes.obter(s.sessao.id))!.sessao.status, StatusSessao.parcial,
          reason: 'iniciar não reabre sessão finalizada');

      final s2 = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 22));
      for (final r in s2.registros) {
        await sessoes.atualizarRegistro(r.concluir());
      }
      expect((await sessoes.finalizar(s2.sessao.id)).status, StatusSessao.concluida);

      final s3 = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 23));
      expect((await sessoes.finalizar(s3.sessao.id, observacao: ' ')).status, StatusSessao.pulada);
      expect((await sessoes.obter(s3.sessao.id))!.sessao.observacao, isNull);
    });

    test('pular e reagendar (pulada volta a planejada)', () async {
      final s = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      await sessoes.pular(s.sessao.id);
      expect((await sessoes.obter(s.sessao.id))!.sessao.status, StatusSessao.pulada);
      await sessoes.reagendar(s.sessao.id, DateTime(2026, 12, 23, 10));
      final lida = (await sessoes.obter(s.sessao.id))!.sessao;
      expect((lida.status, lida.data), (StatusSessao.planejada, DateTime(2026, 12, 23)));
    });

    test('resumos trazem nome da ficha e progresso, e se atualizam', () async {
      final s = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      final stream = sessoes.observarResumos();
      var resumo = (await stream.first).single;
      expect((resumo.nomeFicha, resumo.totalSeries, resumo.seriesConcluidas), ('Treino A', 2, 0));

      await sessoes.atualizarRegistro(s.registros.first.concluir());
      resumo = (await stream.first).single;
      expect(resumo.seriesConcluidas, 1);
    });
  });
}
