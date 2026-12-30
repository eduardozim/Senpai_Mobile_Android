import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../modelos/comum.dart';
import '../modelos/desempenho.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../modelos/ficha.dart';
import '../modelos/kendo.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';
import '../modelos/wearable.dart';
import 'catalogo_inicial.dart';

part 'banco.g.dart';

// Depois de mudar este arquivo, gere o código de novo:
//   dart run build_runner build
// O banco.g.dart gerado fica versionado no git.

/// Guarda a lista de focos como JSON com os nomes do enum.
class FocosConverter extends TypeConverter<List<FocoKendo>, String> {
  const FocosConverter();

  @override
  List<FocoKendo> fromSql(String fromDb) {
    final lista = jsonDecode(fromDb);
    if (lista is! List) return const [];
    return lista.map((f) => enumPorNome(FocoKendo.values, f)).whereType<FocoKendo>().toList();
  }

  @override
  String toSql(List<FocoKendo> value) => jsonEncode(value.map((f) => f.name).toList());
}

/// Guarda uma lista de textos como JSON (ex.: sinônimos do exercício).
class TextosConverter extends TypeConverter<List<String>, String> {
  const TextosConverter();

  @override
  List<String> fromSql(String fromDb) {
    final lista = jsonDecode(fromDb);
    return lista is List ? lista.whereType<String>().toList() : const [];
  }

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Guarda uma lista de inteiros como JSON (ex.: segundos por zona de FC).
class InteirosConverter extends TypeConverter<List<int>, String> {
  const InteirosConverter();

  @override
  List<int> fromSql(String fromDb) {
    final lista = jsonDecode(fromDb);
    return lista is List ? lista.whereType<int>().toList() : const [];
  }

  @override
  String toSql(List<int> value) => jsonEncode(value);
}

/// Guarda os dias da semana (1 a 7) como JSON.
class DiasSemanaConverter extends TypeConverter<Set<int>, String> {
  const DiasSemanaConverter();

  @override
  Set<int> fromSql(String fromDb) => diasDeJson(jsonDecode(fromDb));

  @override
  String toSql(Set<int> value) => jsonEncode(value.toList()..sort());
}

/// Guarda uma lista de datas (sem hora) como JSON.
class DatasConverter extends TypeConverter<List<DateTime>, String> {
  const DatasConverter();

  @override
  List<DateTime> fromSql(String fromDb) => datasDeJson(jsonDecode(fromDb));

  @override
  String toSql(List<DateTime> value) => jsonEncode(value.map(dataParaJson).toList());
}

/// Guarda as modalidades do keiko como JSON, pelos códigos do SenpAI.
class ModalidadesConverter extends TypeConverter<Set<ModalidadeKendo>, String> {
  const ModalidadesConverter();

  @override
  Set<ModalidadeKendo> fromSql(String fromDb) => modalidadesDeJson(jsonDecode(fromDb));

  @override
  String toSql(Set<ModalidadeKendo> value) => jsonEncode(modalidadesParaJson(value));
}

/// Guarda os valores de um item (de/para da sugestão) como JSON.
class ValoresConverter extends TypeConverter<ValoresItem, String> {
  const ValoresConverter();

  @override
  ValoresItem fromSql(String fromDb) =>
      ValoresItem.fromJson(jsonDecode(fromDb)) ?? const ValoresItem(series: 1, alvo: 1, descansoS: 0);

  @override
  String toSql(ValoresItem value) => jsonEncode(value.toJson());
}

/// Guarda o perfil inteiro como JSON (uma linha só).
class PerfilConverter extends TypeConverter<PerfilKendoca, String> {
  const PerfilConverter();

  @override
  PerfilKendoca fromSql(String fromDb) => PerfilKendoca.fromJson(jsonDecode(fromDb)) ?? PerfilKendoca.vazio;

  @override
  String toSql(PerfilKendoca value) => jsonEncode(value.toJson());
}

@UseRowClass(Exercicio, generateInsertable: true)
class Exercicios extends Table {
  TextColumn get id => text()();
  TextColumn get nome => text()();
  TextColumn get categoria => textEnum<CategoriaExercicio>()();
  TextColumn get tipoMedida => textEnum<TipoMedida>()();
  BoolColumn get unilateral => boolean().withDefault(const Constant(false))();
  TextColumn get equipamento => text().withDefault(const Constant(''))();
  TextColumn get instrucoes => text().withDefault(const Constant(''))();
  TextColumn get focos => text().map(const FocosConverter()).withDefault(const Constant('[]'))();
  TextColumn get sinonimos => text().map(const TextosConverter()).withDefault(const Constant('[]'))();
  BoolColumn get personalizado => boolean().withDefault(const Constant(true))();
  BoolColumn get arquivado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(FichaTreino, generateInsertable: true)
class Fichas extends Table {
  TextColumn get id => text()();
  TextColumn get nome => text()();
  TextColumn get foco => textEnum<FocoKendo>().nullable()();
  TextColumn get origem => textEnum<OrigemFicha>()();
  BoolColumn get arquivada => boolean().withDefault(const Constant(false))();
  DateTimeColumn get criadaEm => dateTime()();
  DateTimeColumn get inicio => dateTime().nullable()();
  DateTimeColumn get fim => dateTime().nullable()();
  TextColumn get diasSemana => text().map(const DiasSemanaConverter()).withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(ItemFicha, generateInsertable: true)
class ItensFicha extends Table {
  TextColumn get id => text()();
  TextColumn get fichaId => text().references(Fichas, #id, onDelete: KeyAction.cascade)();
  TextColumn get exercicioId => text().references(Exercicios, #id)();
  IntColumn get ordem => integer()();
  TextColumn get objetivo => textEnum<ObjetivoItem>()();
  IntColumn get series => integer()();
  IntColumn get alvo => integer()();
  IntColumn get faixaMin => integer().nullable()();
  IntColumn get faixaMax => integer().nullable()();
  RealColumn get cargaKg => real().nullable()();
  IntColumn get descansoS => integer()();
  IntColumn get grupo => integer().nullable()();
  BoolColumn get cadaLado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(Sessao, generateInsertable: true)
class Sessoes extends Table {
  TextColumn get id => text()();

  /// Sem cascade: ficha com sessões não pode ser excluída, só arquivada.
  TextColumn get fichaId => text().references(Fichas, #id)();
  DateTimeColumn get data => dateTime()();
  TextColumn get status => textEnum<StatusSessao>()();
  DateTimeColumn get iniciadaEm => dateTime().nullable()();
  DateTimeColumn get concluidaEm => dateTime().nullable()();
  IntColumn get rpeSessao => integer().nullable()();
  TextColumn get observacao => text().nullable()();
  TextColumn get faltas => text().map(const DatasConverter()).withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(RegistroSerie, generateInsertable: true)
class RegistrosSerie extends Table {
  TextColumn get id => text()();
  TextColumn get sessaoId => text().references(Sessoes, #id, onDelete: KeyAction.cascade)();

  /// Sem chave estrangeira: o item da ficha pode mudar ou ser removido depois.
  TextColumn get itemFichaId => text()();
  TextColumn get exercicioId => text().references(Exercicios, #id)();
  IntColumn get ordemItem => integer()();
  IntColumn get numero => integer()();
  TextColumn get objetivo => textEnum<ObjetivoItem>()();
  IntColumn get alvoPlanejado => integer()();
  RealColumn get cargaPlanejadaKg => real().nullable()();
  IntColumn get descansoS => integer()();
  IntColumn get alvoFeito => integer().nullable()();
  RealColumn get cargaFeitaKg => real().nullable()();
  BoolColumn get concluida => boolean().withDefault(const Constant(false))();
  IntColumn get rpe => integer().nullable()();
  BoolColumn get rapida => boolean().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(SugestaoProgressao, generateInsertable: true)
class SugestoesProgressao extends Table {
  TextColumn get id => text()();

  /// Sem chaves estrangeiras: a sugestão continua no histórico mesmo se o
  /// item sair da ficha.
  TextColumn get fichaId => text().nullable()();
  TextColumn get itemFichaId => text().nullable()();
  TextColumn get exercicioId => text().nullable()();
  TextColumn get sessaoId => text().nullable()();
  TextColumn get eventoId => text().nullable()();
  TextColumn get tipo => textEnum<TipoSugestao>()();
  TextColumn get regra => text()();
  TextColumn get motivo => text()();
  TextColumn get de => text().map(const ValoresConverter()).nullable()();
  TextColumn get para => text().map(const ValoresConverter()).nullable()();
  TextColumn get status => textEnum<StatusSugestao>()();
  DateTimeColumn get criadaEm => dateTime()();
  DateTimeColumn get respondidaEm => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(RegistroDor, generateInsertable: true)
class RegistrosDor extends Table {
  TextColumn get id => text()();
  TextColumn get exercicioId => text().nullable().references(Exercicios, #id)();
  TextColumn get regiao => text()();
  IntColumn get intensidade => integer()();
  DateTimeColumn get data => dateTime()();
  TextColumn get observacao => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Perfil do kendoca: uma linha só, com id 1 (D-020).
class Perfis extends Table {
  IntColumn get id => integer()();
  TextColumn get dados => text().map(const PerfilConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

@UseRowClass(EventoKendo, generateInsertable: true)
class EventosKendo extends Table {
  TextColumn get id => text()();
  TextColumn get tipo => textEnum<TipoEventoKendo>()();
  DateTimeColumn get data => dateTime()();
  TextColumn get intensidade => textEnum<IntensidadeKendo>()();
  TextColumn get observacao => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Presença no keiko, uma linha por dia respondido (D-047).
@UseRowClass(PresencaKeiko, generateInsertable: true)
class PresencasKeiko extends Table {
  DateTimeColumn get data => dateTime()();
  BoolColumn get foi => boolean()();
  TextColumn get modalidades => text().map(const ModalidadesConverter()).withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {data};
}

@UseRowClass(TesteDesempenho, generateInsertable: true)
class TestesDesempenho extends Table {
  TextColumn get id => text()();
  TextColumn get tipo => textEnum<TipoTeste>()();
  RealColumn get valor => real()();
  DateTimeColumn get data => dateTime()();
  TextColumn get observacao => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Resumo da FC da sessão, lido do relógio (F5-A, D-034): sem as amostras.
@UseRowClass(ResumoFc, generateInsertable: true)
class ResumosFc extends Table {
  TextColumn get sessaoId => text().references(Sessoes, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get inicio => dateTime()();
  DateTimeColumn get fim => dateTime()();
  IntColumn get fcMedia => integer()();
  IntColumn get fcMaxima => integer()();
  IntColumn get fcReferencia => integer().nullable()();
  TextColumn get segundosPorZona => text().map(const InteirosConverter())();
  RealColumn get caloriasAtivas => real().nullable()();
  IntColumn get amostras => integer()();
  TextColumn get fonte => text()();
  DateTimeColumn get lidoEm => dateTime()();

  @override
  Set<Column> get primaryKey => {sessaoId};
}

/// Banco local do módulo Preparação Física (arquivo `treino.sqlite`).
///
/// Para mudar o esquema: aumente [schemaVersion], adicione o passo em
/// `onUpgrade` e registre a mudança no ACOMPANHAMENTO.md.
@DriftDatabase(tables: [Exercicios, Fichas, ItensFicha, Sessoes, RegistrosSerie, SugestoesProgressao, RegistrosDor, Perfis, EventosKendo, PresencasKeiko, TestesDesempenho, ResumosFc])
class BancoTreino extends _$BancoTreino {
  /// Sem [executor], abre o arquivo do app. Nos testes, passe
  /// `NativeDatabase.memory()`.
  BancoTreino([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'treino'));

  @override
  int get schemaVersion => 9;

  // Histórico do esquema:
  //   1: exercícios, fichas, itens, sessões e séries (F0)
  //   2: sugestões de progressão e registros de dor (F2)
  //   3: perfil, eventos de Kendo e sugestões ligadas a um shiai (F3-A)
  //   4: testes de desempenho (F3-B)
  //   5: sinônimos dos exercícios e bi-set/tri-set nos itens da ficha (F3-C)
  //   6: resumo da frequência cardíaca da sessão, lido do relógio (F5-A)
  //   7: "cada lado" nos itens da ficha (D-046)
  //   8: validade e dias da ficha, faltas da sessão e presença no keiko (D-047)
  //   9: modalidades treinadas no keiko (D-048)

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, de, para) async {
          if (de < 2) {
            await m.createTable(sugestoesProgressao);
            await m.createTable(registrosDor);
          }
          if (de < 3) {
            // Na v2 a tabela de sugestões não tinha eventoId; criada agora (de
            // < 2), ela já nasce com a coluna.
            if (de >= 2) await m.addColumn(sugestoesProgressao, sugestoesProgressao.eventoId);
            await m.createTable(perfis);
            await m.createTable(eventosKendo);
          }
          if (de < 4) await m.createTable(testesDesempenho);
          if (de < 5) {
            await m.addColumn(exercicios, exercicios.sinonimos);
            await m.addColumn(itensFicha, itensFicha.grupo);
          }
          if (de < 6) await m.createTable(resumosFc);
          if (de < 7) await m.addColumn(itensFicha, itensFicha.cadaLado);
          if (de < 8) {
            await m.addColumn(fichas, fichas.inicio);
            await m.addColumn(fichas, fichas.fim);
            await m.addColumn(fichas, fichas.diasSemana);
            await m.addColumn(sessoes, sessoes.faltas);
            await m.createTable(presencasKeiko);
          } else if (de < 9) {
            // Só para quem vem da v8: criada acima, a tabela já tem a coluna.
            await m.addColumn(presencasKeiko, presencasKeiko.modalidades);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await _gravarCatalogo();
        },
      );

  Future<void> _gravarCatalogo() async {
    // Insere exercícios novos do catálogo sem mexer nos existentes
    // (que o kendoca pode ter arquivado).
    await batch((b) => b.insertAll(
          exercicios,
          catalogoInicial.map((e) => e.toInsertable()),
          mode: InsertMode.insertOrIgnore,
        ));
    // Os sinônimos do catálogo acompanham a versão do app (o kendoca
    // não edita exercícios do catálogo).
    await batch((b) {
      for (final e in catalogoInicial) {
        b.update(exercicios, ExerciciosCompanion(sinonimos: Value(e.sinonimos)),
            where: (t) => t.id.equals(e.id) & t.personalizado.equals(false));
      }
    });
  }

  /// Volta ao estado da instalação: só o catálogo inicial.
  Future<void> apagarTudo() async {
    await transaction(() async {
      await customStatement('PRAGMA defer_foreign_keys = ON');
      for (final t in allTables) {
        await delete(t).go();
      }
      await _gravarCatalogo();
    });
    // Sem isto, o conteúdo apagado continuaria no arquivo.
    await customStatement('VACUUM');
  }
}
