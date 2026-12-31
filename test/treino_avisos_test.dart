import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/avisos/mensagens_aviso.dart';
import 'package:senpaimobile/treino/avisos/servico_avisos.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/agendador_falso.dart';

/// Dezembro de 2026: 21 é segunda-feira.
DateTime dez(int d, [int h = 0, int m = 0]) => DateTime(2026, 12, d, h, m);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('mensagens', () {
    test('cada lista passa inteira antes de repetir, e o nome da ficha entra', () {
      for (final MapEntry(key: tipo, value: lista) in mensagensAviso.entries) {
        final vistas = {for (var i = 0; i < lista.length; i++) mensagemDoDia(tipo, dez(1 + i), treino: 'Treino A')};
        expect(vistas.length, lista.length, reason: tipo.name);
        for (final m in vistas) {
          expect('${m.titulo}${m.texto}', isNot(contains('{')));
          expect(m.titulo.length, lessThan(60));
        }
        final comFicha = tipo == TipoAviso.academia || tipo == TipoAviso.academiaEKeiko;
        expect(vistas.every((m) => '${m.titulo}${m.texto}'.contains('Treino A')), comFicha, reason: tipo.name);
      }
    });

    test('com dia fixo na semana, todas as do dia a dia aparecem', () {
      for (final t in [TipoAviso.academia, TipoAviso.keiko, TipoAviso.academiaEKeiko]) {
        final n = mensagensAviso[t]!.length;
        expect({for (var i = 0; i < n; i++) mensagemDoDia(t, dez(1 + 7 * i))}.length, n);
      }
    });
  });

  group('agenda', () {
    late TreinoServicos sv;
    late AgendadorFalso falso;
    late DateTime agora;
    late ServicoAvisos avisos;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      falso = AgendadorFalso();
      agora = dez(21, 4);
      avisos = ServicoAvisos(falso, sv.banco, sv.sessoes, sv.kendo, agora: () => agora);
      for (final (id, nome) in [('a', 'Treino A'), ('b', 'Treino B')]) {
        await sv.fichas.salvar(FichaCompleta(
          FichaTreino(id: id, nome: nome, criadaEm: DateTime(2026)),
          [ItemFicha(id: '$id-1', fichaId: id, exercicioId: 'cat-remada', ordem: 0, series: 1, alvo: 30, objetivo: ObjetivoItem.resistencia)],
        ));
      }
    });
    tearDown(() async {
      await avisos.encerrar();
      await sv.banco.close();
    });

    Map<int, MensagemAviso> porDia() => {for (final a in falso.avisos.values) a.quando.day: a.mensagem};
    MensagemAviso msg(TipoAviso t, int d, [String treino = '']) => mensagemDoDia(t, dez(d), treino: treino);

    test('às 5h30, um por dia, só nos dias com treino', () async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(diasKeiko: {2, 3}));
      await sv.sessoes.agendar(fichaId: 'a', data: dez(21));
      await sv.sessoes.agendar(fichaId: 'b', data: dez(23));
      await sv.sessoes.organizar(dez(21));
      await avisos.sincronizar();

      expect(falso.avisos.values.map((a) => a.quando).every((q) => q.hour == 5 && q.minute == 30), isTrue);
      final m = porDia();
      expect(m[21], msg(TipoAviso.academia, 21, 'Treino A'));
      expect(m[22], msg(TipoAviso.keiko, 22));
      // Sem fazer o A, na quarta a Agenda mostraria o A, e não o B.
      expect(m[23], msg(TipoAviso.academiaEKeiko, 23, 'Treino A'));
      for (final d in [24, 26, 27]) {
        expect(m.containsKey(d), isFalse, reason: '$d');
      }
      // Ler a previsão não mexe na fila.
      expect((await sv.sessoes.listar()).map((s) => s.data), [dez(21), dez(23)]);
    });

    test('treino feito passa o nome para o próximo e cancela o de hoje', () async {
      final s = await sv.sessoes.agendar(fichaId: 'a', data: dez(21));
      await sv.sessoes.agendar(fichaId: 'b', data: dez(23));
      await avisos.sincronizar();
      expect(porDia()[21], isNotNull);

      await sv.sessoes.iniciar(s.sessao.id);
      await avisos.sincronizar();
      expect(porDia().containsKey(21), isFalse);
      await sv.sessoes.atualizarRegistro(s.registros.single.concluir());
      await sv.sessoes.finalizar(s.sessao.id);
      await avisos.sincronizar();
      expect(porDia()[23], msg(TipoAviso.academia, 23, 'Treino B'));
    });

    test('passou das 5h30: não agenda o de hoje, nem cancela o que o Android atrasou', () async {
      await sv.sessoes.agendar(fichaId: 'a', data: dez(21));
      agora = dez(21, 5, 40);
      await avisos.sincronizar();
      expect(porDia().containsKey(21), isFalse);

      agora = dez(21, 5);
      await avisos.sincronizar();
      agora = dez(21, 5, 40);
      await avisos.sincronizar();
      expect(porDia().containsKey(21), isTrue);
    });

    test('keiko respondido não avisa; shiai e exame têm a mensagem deles', () async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(diasKeiko: {1, 2, 3}));
      await sv.kendo.salvarEvento(EventoKendo(id: 's', tipo: TipoEventoKendo.shiai, data: dez(22)));
      await sv.kendo.salvarEvento(EventoKendo(id: 'e', tipo: TipoEventoKendo.exame, data: dez(23)));
      await sv.kendo.responderKeiko(dez(21), false);
      await avisos.sincronizar();
      final m = porDia();
      expect(m.containsKey(21), isFalse);
      expect(m[22], msg(TipoAviso.shiai, 22));
      expect(m[23], msg(TipoAviso.exame, 23));
    });

    test('mudanças na agenda chegam sozinhas aos avisos; a permissão é pedida uma vez', () async {
      await avisos.pedirPermissao();
      expect(falso.pedidos, 0, reason: 'antes de iniciar, nada');
      await avisos.iniciar();
      await avisos.pedirPermissao();
      await avisos.pedirPermissao();
      expect(falso.pedidos, 1);
      expect(avisos.abrirAgenda.value, isFalse);
      falso.tocar();
      expect(avisos.abrirAgenda.value, isTrue);

      expect(falso.avisos, isEmpty);
      final s = await sv.sessoes.agendar(fichaId: 'a', data: dez(22));
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(porDia()[22], isNotNull);
      await sv.sessoes.excluir(s.sessao.id);
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(falso.avisos, isEmpty);
    });
  });
}
