import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/progressao.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TreinoServicos sv;
  final hoje = DateTime(2026, 12, 21);

  setUp(() => sv = TreinoServicos(BancoTreino(NativeDatabase.memory())));
  tearDown(() => sv.banco.close());

  /// Remada (ombro) 3 × 12 com 20 kg, faixa 8–12: no topo, sugere carga.
  Future<void> fichaA({int alvo = 12}) => sv.fichas.salvar(FichaCompleta(
        FichaTreino(id: 'f1', nome: 'Treino A', criadaEm: DateTime(2026)),
        [
          ItemFicha(
            id: 'i1',
            fichaId: 'f1',
            exercicioId: 'cat-remada',
            ordem: 0,
            objetivo: ObjetivoItem.forca,
            series: 3,
            alvo: alvo,
            faixaMin: 8,
            faixaMax: 12,
            cargaKg: 20,
            descansoS: 90,
          ),
        ],
      ));

  /// Agenda, faz todas as séries com o planejado e finaliza.
  Future<String> treinar(DateTime data, {int rpe = 7}) async {
    final s = await sv.sessoes.agendar(fichaId: 'f1', data: data);
    for (final r in s.registros) {
      await sv.sessoes.atualizarRegistro(r.concluir());
    }
    await sv.sessoes.finalizar(s.sessao.id, rpe: rpe);
    return s.sessao.id;
  }

  test('gera sugestão ao finalizar e não repete enquanto pendente', () async {
    await fichaA();
    final id = await treinar(hoje);
    final r = await sv.sugestoes.gerarParaSessao(id, hoje: hoje);
    expect(r.novas, hasLength(1));
    final s = r.novas.single;
    expect(s.regra, 'forca.carga');
    expect(s.de, const ValoresItem(series: 3, alvo: 12, cargaKg: 20, descansoS: 90));
    expect(s.para, const ValoresItem(series: 3, alvo: 8, cargaKg: 22.5, descansoS: 90));
    expect(await sv.sugestoes.observarPendentes().first, 1);

    final id2 = await treinar(hoje);
    expect((await sv.sugestoes.gerarParaSessao(id2, hoje: hoje)).novas, isEmpty);
  });

  test('sessão pulada não gera nada', () async {
    await fichaA();
    final s = await sv.sessoes.agendar(fichaId: 'f1', data: hoje);
    await sv.sessoes.finalizar(s.sessao.id, rpe: 5);
    expect((await sv.sugestoes.gerarParaSessao(s.sessao.id, hoje: hoje)).vazio, isTrue);
  });

  test('aceitar muda a ficha e as sessões planejadas, não o histórico', () async {
    await fichaA();
    final feita = await treinar(hoje);
    final futura = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 23));
    final s = (await sv.sugestoes.gerarParaSessao(feita, hoje: hoje)).novas.single;

    final res = await sv.sugestoes.aceitar(s.id, hoje: hoje);
    expect(res.aplicada, isTrue);
    expect(res.sessoesAtualizadas, 1);

    final item = (await sv.fichas.obter('f1'))!.itens.single;
    expect(item.cargaKg, 22.5);
    expect(item.alvo, 8);
    final f = (await sv.sessoes.obter(futura.sessao.id))!;
    expect(f.registros.map((r) => (r.alvoPlanejado, r.cargaPlanejadaKg)).toSet(), {(8, 22.5)});
    final h = (await sv.sessoes.obter(feita))!;
    expect(h.registros.map((r) => r.cargaPlanejadaKg).toSet(), {20});
    expect((await sv.sugestoes.obter(s.id))!.status, StatusSugestao.aceita);
    expect(() => sv.sugestoes.aceitar(s.id), throwsStateError);
  });

  test('aceitar mais séries acrescenta séries nas sessões planejadas', () async {
    await sv.fichas.salvar(FichaCompleta(
      FichaTreino(id: 'f1', nome: 'Core', criadaEm: DateTime(2026)),
      const [
        ItemFicha(
          id: 'i1',
          fichaId: 'f1',
          exercicioId: 'cat-pallof-press',
          ordem: 0,
          objetivo: ObjetivoItem.resistencia,
          series: 3,
          alvo: 20,
          faixaMin: 12,
          faixaMax: 20,
          descansoS: 45,
        ),
      ],
    ));
    final feita = await treinar(hoje);
    final futura = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 24));
    final s = (await sv.sugestoes.gerarParaSessao(feita, hoje: hoje)).novas.single;
    expect(s.tipo, TipoSugestao.series);
    await sv.sugestoes.aceitar(s.id, hoje: hoje);
    final f = (await sv.sessoes.obter(futura.sessao.id))!;
    expect(f.registros.map((r) => r.numero), [1, 2, 3, 4]);
  });

  test('sugestão fica obsoleta se o item mudou', () async {
    await fichaA();
    final feita = await treinar(hoje);
    final s = (await sv.sugestoes.gerarParaSessao(feita, hoje: hoje)).novas.single;
    final ficha = (await sv.fichas.obter('f1'))!;
    await sv.fichas.salvar(FichaCompleta(ficha.ficha, [ficha.itens.single.copyWith(cargaKg: 30)]));

    final res = await sv.sugestoes.aceitar(s.id, hoje: hoje);
    expect(res.aplicada, isFalse);
    expect((await sv.sugestoes.obter(s.id))!.status, StatusSugestao.obsoleta);
    expect((await sv.fichas.obter('f1'))!.itens.single.cargaKg, 30);
  });

  test('recusar não muda a ficha', () async {
    await fichaA();
    final feita = await treinar(hoje);
    final s = (await sv.sugestoes.gerarParaSessao(feita, hoje: hoje)).novas.single;
    await sv.sugestoes.recusar(s.id, quando: hoje);
    expect((await sv.sugestoes.obter(s.id))!.status, StatusSugestao.recusada);
    expect((await sv.fichas.obter('f1'))!.itens.single.cargaKg, 20);
    expect(await sv.sugestoes.observarPendentes().first, 0);
  });

  test('dor registrada no exercício bloqueia e gera aviso', () async {
    await fichaA();
    await sv.dores.registrar(RegistroDor(
      id: 'd1',
      exercicioId: 'cat-remada',
      regiao: 'Ombro',
      intensidade: 6,
      data: DateTime(2026, 12, 20),
    ));
    final feita = await treinar(hoje);
    final r = await sv.sugestoes.gerarParaSessao(feita, hoje: hoje);
    expect(r.novas, isEmpty);
    expect(r.avisos.single, startsWith('Remada:'));
  });

  test('semana leve depois de 5 semanas e redução das sessões dos próximos 7 dias', () async {
    await fichaA(alvo: 10);
    String? ultima;
    for (var k = 4; k >= 0; k--) {
      ultima = await treinar(DateTime(hoje.year, hoje.month, hoje.day - 7 * k), rpe: 9);
    }
    final proxima = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 23));
    final depois = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 30));

    final r = await sv.sugestoes.gerarParaSessao(ultima!, hoje: hoje);
    final deload = r.novas.single;
    expect(deload.tipo, TipoSugestao.deload);

    final res = await sv.sugestoes.aceitar(deload.id, hoje: hoje);
    expect(res.sessoesAtualizadas, 1);
    expect((await sv.sessoes.obter(proxima.sessao.id))!.totalSeries, 2);
    expect((await sv.sessoes.obter(depois.sessao.id))!.totalSeries, 3);
    expect((await sv.fichas.obter('f1'))!.itens.single.series, 3);
  });

  test('migra o banco da versão 1 para a atual', () async {
    await sv.banco.close();
    final dir = await Directory.systemTemp.createTemp('treino_migracao');
    final arquivo = File('${dir.path}/treino.sqlite');
    try {
      final v1 = BancoTreino(NativeDatabase(arquivo));
      await v1.customStatement('DROP TABLE sugestoes_progressao');
      await v1.customStatement('DROP TABLE registros_dor');
      await v1.customStatement('DROP TABLE perfis');
      await v1.customStatement('DROP TABLE eventos_kendo');
      await v1.customStatement('DROP TABLE testes_desempenho');
      await v1.customStatement('ALTER TABLE exercicios DROP COLUMN sinonimos');
      await v1.customStatement('ALTER TABLE itens_ficha DROP COLUMN grupo');
      await v1.customStatement('ALTER TABLE itens_ficha DROP COLUMN cada_lado');
      await v1.customStatement('DROP TABLE presencas_keiko');
      await v1.customStatement('ALTER TABLE fichas DROP COLUMN inicio');
      await v1.customStatement('ALTER TABLE fichas DROP COLUMN fim');
      await v1.customStatement('ALTER TABLE fichas DROP COLUMN dias_semana');
      await v1.customStatement('ALTER TABLE sessoes DROP COLUMN faltas');
      await v1.customStatement('PRAGMA user_version = 1');
      await v1.close();

      final v2 = BancoTreino(NativeDatabase(arquivo));
      final servicos = TreinoServicos(v2);
      await servicos.dores.registrar(RegistroDor(id: 'd1', regiao: 'Lombar', intensidade: 3, data: hoje));
      expect(await servicos.dores.listar(), hasLength(1));
      expect(await servicos.sugestoes.observarPendentes().first, 0);
      await v2.close();
    } finally {
      await dir.delete(recursive: true);
    }
    // O tearDown fecha de novo; um banco novo evita erro.
    sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
  });
}
