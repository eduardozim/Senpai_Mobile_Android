// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'banco.dart';

// ignore_for_file: type=lint
class $ExerciciosTable extends Exercicios
    with TableInfo<$ExerciciosTable, Exercicio> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExerciciosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CategoriaExercicio, String>
  categoria = GeneratedColumn<String>(
    'categoria',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CategoriaExercicio>($ExerciciosTable.$convertercategoria);
  @override
  late final GeneratedColumnWithTypeConverter<TipoMedida, String> tipoMedida =
      GeneratedColumn<String>(
        'tipo_medida',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TipoMedida>($ExerciciosTable.$convertertipoMedida);
  static const VerificationMeta _unilateralMeta = const VerificationMeta(
    'unilateral',
  );
  @override
  late final GeneratedColumn<bool> unilateral = GeneratedColumn<bool>(
    'unilateral',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unilateral" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _equipamentoMeta = const VerificationMeta(
    'equipamento',
  );
  @override
  late final GeneratedColumn<String> equipamento = GeneratedColumn<String>(
    'equipamento',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _instrucoesMeta = const VerificationMeta(
    'instrucoes',
  );
  @override
  late final GeneratedColumn<String> instrucoes = GeneratedColumn<String>(
    'instrucoes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<FocoKendo>, String> focos =
      GeneratedColumn<String>(
        'focos',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<FocoKendo>>($ExerciciosTable.$converterfocos);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> sinonimos =
      GeneratedColumn<String>(
        'sinonimos',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($ExerciciosTable.$convertersinonimos);
  static const VerificationMeta _personalizadoMeta = const VerificationMeta(
    'personalizado',
  );
  @override
  late final GeneratedColumn<bool> personalizado = GeneratedColumn<bool>(
    'personalizado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("personalizado" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _arquivadoMeta = const VerificationMeta(
    'arquivado',
  );
  @override
  late final GeneratedColumn<bool> arquivado = GeneratedColumn<bool>(
    'arquivado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("arquivado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nome,
    categoria,
    tipoMedida,
    unilateral,
    equipamento,
    instrucoes,
    focos,
    sinonimos,
    personalizado,
    arquivado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exercicios';
  @override
  VerificationContext validateIntegrity(
    Insertable<Exercicio> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('unilateral')) {
      context.handle(
        _unilateralMeta,
        unilateral.isAcceptableOrUnknown(data['unilateral']!, _unilateralMeta),
      );
    }
    if (data.containsKey('equipamento')) {
      context.handle(
        _equipamentoMeta,
        equipamento.isAcceptableOrUnknown(
          data['equipamento']!,
          _equipamentoMeta,
        ),
      );
    }
    if (data.containsKey('instrucoes')) {
      context.handle(
        _instrucoesMeta,
        instrucoes.isAcceptableOrUnknown(data['instrucoes']!, _instrucoesMeta),
      );
    }
    if (data.containsKey('personalizado')) {
      context.handle(
        _personalizadoMeta,
        personalizado.isAcceptableOrUnknown(
          data['personalizado']!,
          _personalizadoMeta,
        ),
      );
    }
    if (data.containsKey('arquivado')) {
      context.handle(
        _arquivadoMeta,
        arquivado.isAcceptableOrUnknown(data['arquivado']!, _arquivadoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Exercicio map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Exercicio(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      categoria: $ExerciciosTable.$convertercategoria.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}categoria'],
        )!,
      ),
      tipoMedida: $ExerciciosTable.$convertertipoMedida.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tipo_medida'],
        )!,
      ),
      unilateral: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unilateral'],
      )!,
      equipamento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipamento'],
      )!,
      instrucoes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instrucoes'],
      )!,
      focos: $ExerciciosTable.$converterfocos.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}focos'],
        )!,
      ),
      sinonimos: $ExerciciosTable.$convertersinonimos.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sinonimos'],
        )!,
      ),
      personalizado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}personalizado'],
      )!,
      arquivado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}arquivado'],
      )!,
    );
  }

  @override
  $ExerciciosTable createAlias(String alias) {
    return $ExerciciosTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CategoriaExercicio, String, String>
  $convertercategoria = const EnumNameConverter<CategoriaExercicio>(
    CategoriaExercicio.values,
  );
  static JsonTypeConverter2<TipoMedida, String, String> $convertertipoMedida =
      const EnumNameConverter<TipoMedida>(TipoMedida.values);
  static TypeConverter<List<FocoKendo>, String> $converterfocos =
      const FocosConverter();
  static TypeConverter<List<String>, String> $convertersinonimos =
      const TextosConverter();
}

class ExerciciosCompanion extends UpdateCompanion<Exercicio> {
  final Value<String> id;
  final Value<String> nome;
  final Value<CategoriaExercicio> categoria;
  final Value<TipoMedida> tipoMedida;
  final Value<bool> unilateral;
  final Value<String> equipamento;
  final Value<String> instrucoes;
  final Value<List<FocoKendo>> focos;
  final Value<List<String>> sinonimos;
  final Value<bool> personalizado;
  final Value<bool> arquivado;
  final Value<int> rowid;
  const ExerciciosCompanion({
    this.id = const Value.absent(),
    this.nome = const Value.absent(),
    this.categoria = const Value.absent(),
    this.tipoMedida = const Value.absent(),
    this.unilateral = const Value.absent(),
    this.equipamento = const Value.absent(),
    this.instrucoes = const Value.absent(),
    this.focos = const Value.absent(),
    this.sinonimos = const Value.absent(),
    this.personalizado = const Value.absent(),
    this.arquivado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExerciciosCompanion.insert({
    required String id,
    required String nome,
    required CategoriaExercicio categoria,
    required TipoMedida tipoMedida,
    this.unilateral = const Value.absent(),
    this.equipamento = const Value.absent(),
    this.instrucoes = const Value.absent(),
    this.focos = const Value.absent(),
    this.sinonimos = const Value.absent(),
    this.personalizado = const Value.absent(),
    this.arquivado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nome = Value(nome),
       categoria = Value(categoria),
       tipoMedida = Value(tipoMedida);
  static Insertable<Exercicio> custom({
    Expression<String>? id,
    Expression<String>? nome,
    Expression<String>? categoria,
    Expression<String>? tipoMedida,
    Expression<bool>? unilateral,
    Expression<String>? equipamento,
    Expression<String>? instrucoes,
    Expression<String>? focos,
    Expression<String>? sinonimos,
    Expression<bool>? personalizado,
    Expression<bool>? arquivado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nome != null) 'nome': nome,
      if (categoria != null) 'categoria': categoria,
      if (tipoMedida != null) 'tipo_medida': tipoMedida,
      if (unilateral != null) 'unilateral': unilateral,
      if (equipamento != null) 'equipamento': equipamento,
      if (instrucoes != null) 'instrucoes': instrucoes,
      if (focos != null) 'focos': focos,
      if (sinonimos != null) 'sinonimos': sinonimos,
      if (personalizado != null) 'personalizado': personalizado,
      if (arquivado != null) 'arquivado': arquivado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExerciciosCompanion copyWith({
    Value<String>? id,
    Value<String>? nome,
    Value<CategoriaExercicio>? categoria,
    Value<TipoMedida>? tipoMedida,
    Value<bool>? unilateral,
    Value<String>? equipamento,
    Value<String>? instrucoes,
    Value<List<FocoKendo>>? focos,
    Value<List<String>>? sinonimos,
    Value<bool>? personalizado,
    Value<bool>? arquivado,
    Value<int>? rowid,
  }) {
    return ExerciciosCompanion(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      categoria: categoria ?? this.categoria,
      tipoMedida: tipoMedida ?? this.tipoMedida,
      unilateral: unilateral ?? this.unilateral,
      equipamento: equipamento ?? this.equipamento,
      instrucoes: instrucoes ?? this.instrucoes,
      focos: focos ?? this.focos,
      sinonimos: sinonimos ?? this.sinonimos,
      personalizado: personalizado ?? this.personalizado,
      arquivado: arquivado ?? this.arquivado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (categoria.present) {
      map['categoria'] = Variable<String>(
        $ExerciciosTable.$convertercategoria.toSql(categoria.value),
      );
    }
    if (tipoMedida.present) {
      map['tipo_medida'] = Variable<String>(
        $ExerciciosTable.$convertertipoMedida.toSql(tipoMedida.value),
      );
    }
    if (unilateral.present) {
      map['unilateral'] = Variable<bool>(unilateral.value);
    }
    if (equipamento.present) {
      map['equipamento'] = Variable<String>(equipamento.value);
    }
    if (instrucoes.present) {
      map['instrucoes'] = Variable<String>(instrucoes.value);
    }
    if (focos.present) {
      map['focos'] = Variable<String>(
        $ExerciciosTable.$converterfocos.toSql(focos.value),
      );
    }
    if (sinonimos.present) {
      map['sinonimos'] = Variable<String>(
        $ExerciciosTable.$convertersinonimos.toSql(sinonimos.value),
      );
    }
    if (personalizado.present) {
      map['personalizado'] = Variable<bool>(personalizado.value);
    }
    if (arquivado.present) {
      map['arquivado'] = Variable<bool>(arquivado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExerciciosCompanion(')
          ..write('id: $id, ')
          ..write('nome: $nome, ')
          ..write('categoria: $categoria, ')
          ..write('tipoMedida: $tipoMedida, ')
          ..write('unilateral: $unilateral, ')
          ..write('equipamento: $equipamento, ')
          ..write('instrucoes: $instrucoes, ')
          ..write('focos: $focos, ')
          ..write('sinonimos: $sinonimos, ')
          ..write('personalizado: $personalizado, ')
          ..write('arquivado: $arquivado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$ExercicioInsertable implements Insertable<Exercicio> {
  Exercicio _object;
  _$ExercicioInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return ExerciciosCompanion(
      id: Value(_object.id),
      nome: Value(_object.nome),
      categoria: Value(_object.categoria),
      tipoMedida: Value(_object.tipoMedida),
      unilateral: Value(_object.unilateral),
      equipamento: Value(_object.equipamento),
      instrucoes: Value(_object.instrucoes),
      focos: Value(_object.focos),
      sinonimos: Value(_object.sinonimos),
      personalizado: Value(_object.personalizado),
      arquivado: Value(_object.arquivado),
    ).toColumns(false);
  }
}

extension ExercicioToInsertable on Exercicio {
  _$ExercicioInsertable toInsertable() {
    return _$ExercicioInsertable(this);
  }
}

class $FichasTable extends Fichas with TableInfo<$FichasTable, FichaTreino> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FichasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FocoKendo?, String> foco =
      GeneratedColumn<String>(
        'foco',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<FocoKendo?>($FichasTable.$converterfocon);
  @override
  late final GeneratedColumnWithTypeConverter<OrigemFicha, String> origem =
      GeneratedColumn<String>(
        'origem',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OrigemFicha>($FichasTable.$converterorigem);
  static const VerificationMeta _arquivadaMeta = const VerificationMeta(
    'arquivada',
  );
  @override
  late final GeneratedColumn<bool> arquivada = GeneratedColumn<bool>(
    'arquivada',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("arquivada" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _criadaEmMeta = const VerificationMeta(
    'criadaEm',
  );
  @override
  late final GeneratedColumn<DateTime> criadaEm = GeneratedColumn<DateTime>(
    'criada_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inicioMeta = const VerificationMeta('inicio');
  @override
  late final GeneratedColumn<DateTime> inicio = GeneratedColumn<DateTime>(
    'inicio',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fimMeta = const VerificationMeta('fim');
  @override
  late final GeneratedColumn<DateTime> fim = GeneratedColumn<DateTime>(
    'fim',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Set<int>, String> diasSemana =
      GeneratedColumn<String>(
        'dias_semana',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<Set<int>>($FichasTable.$converterdiasSemana);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nome,
    foco,
    origem,
    arquivada,
    criadaEm,
    inicio,
    fim,
    diasSemana,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fichas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FichaTreino> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('arquivada')) {
      context.handle(
        _arquivadaMeta,
        arquivada.isAcceptableOrUnknown(data['arquivada']!, _arquivadaMeta),
      );
    }
    if (data.containsKey('criada_em')) {
      context.handle(
        _criadaEmMeta,
        criadaEm.isAcceptableOrUnknown(data['criada_em']!, _criadaEmMeta),
      );
    } else if (isInserting) {
      context.missing(_criadaEmMeta);
    }
    if (data.containsKey('inicio')) {
      context.handle(
        _inicioMeta,
        inicio.isAcceptableOrUnknown(data['inicio']!, _inicioMeta),
      );
    }
    if (data.containsKey('fim')) {
      context.handle(
        _fimMeta,
        fim.isAcceptableOrUnknown(data['fim']!, _fimMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FichaTreino map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FichaTreino(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      foco: $FichasTable.$converterfocon.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}foco'],
        ),
      ),
      origem: $FichasTable.$converterorigem.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origem'],
        )!,
      ),
      arquivada: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}arquivada'],
      )!,
      criadaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criada_em'],
      )!,
      inicio: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}inicio'],
      ),
      fim: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fim'],
      ),
      diasSemana: $FichasTable.$converterdiasSemana.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}dias_semana'],
        )!,
      ),
    );
  }

  @override
  $FichasTable createAlias(String alias) {
    return $FichasTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FocoKendo, String, String> $converterfoco =
      const EnumNameConverter<FocoKendo>(FocoKendo.values);
  static JsonTypeConverter2<FocoKendo?, String?, String?> $converterfocon =
      JsonTypeConverter2.asNullable($converterfoco);
  static JsonTypeConverter2<OrigemFicha, String, String> $converterorigem =
      const EnumNameConverter<OrigemFicha>(OrigemFicha.values);
  static TypeConverter<Set<int>, String> $converterdiasSemana =
      const DiasSemanaConverter();
}

class FichasCompanion extends UpdateCompanion<FichaTreino> {
  final Value<String> id;
  final Value<String> nome;
  final Value<FocoKendo?> foco;
  final Value<OrigemFicha> origem;
  final Value<bool> arquivada;
  final Value<DateTime> criadaEm;
  final Value<DateTime?> inicio;
  final Value<DateTime?> fim;
  final Value<Set<int>> diasSemana;
  final Value<int> rowid;
  const FichasCompanion({
    this.id = const Value.absent(),
    this.nome = const Value.absent(),
    this.foco = const Value.absent(),
    this.origem = const Value.absent(),
    this.arquivada = const Value.absent(),
    this.criadaEm = const Value.absent(),
    this.inicio = const Value.absent(),
    this.fim = const Value.absent(),
    this.diasSemana = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FichasCompanion.insert({
    required String id,
    required String nome,
    this.foco = const Value.absent(),
    required OrigemFicha origem,
    this.arquivada = const Value.absent(),
    required DateTime criadaEm,
    this.inicio = const Value.absent(),
    this.fim = const Value.absent(),
    this.diasSemana = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nome = Value(nome),
       origem = Value(origem),
       criadaEm = Value(criadaEm);
  static Insertable<FichaTreino> custom({
    Expression<String>? id,
    Expression<String>? nome,
    Expression<String>? foco,
    Expression<String>? origem,
    Expression<bool>? arquivada,
    Expression<DateTime>? criadaEm,
    Expression<DateTime>? inicio,
    Expression<DateTime>? fim,
    Expression<String>? diasSemana,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nome != null) 'nome': nome,
      if (foco != null) 'foco': foco,
      if (origem != null) 'origem': origem,
      if (arquivada != null) 'arquivada': arquivada,
      if (criadaEm != null) 'criada_em': criadaEm,
      if (inicio != null) 'inicio': inicio,
      if (fim != null) 'fim': fim,
      if (diasSemana != null) 'dias_semana': diasSemana,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FichasCompanion copyWith({
    Value<String>? id,
    Value<String>? nome,
    Value<FocoKendo?>? foco,
    Value<OrigemFicha>? origem,
    Value<bool>? arquivada,
    Value<DateTime>? criadaEm,
    Value<DateTime?>? inicio,
    Value<DateTime?>? fim,
    Value<Set<int>>? diasSemana,
    Value<int>? rowid,
  }) {
    return FichasCompanion(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      foco: foco ?? this.foco,
      origem: origem ?? this.origem,
      arquivada: arquivada ?? this.arquivada,
      criadaEm: criadaEm ?? this.criadaEm,
      inicio: inicio ?? this.inicio,
      fim: fim ?? this.fim,
      diasSemana: diasSemana ?? this.diasSemana,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (foco.present) {
      map['foco'] = Variable<String>(
        $FichasTable.$converterfocon.toSql(foco.value),
      );
    }
    if (origem.present) {
      map['origem'] = Variable<String>(
        $FichasTable.$converterorigem.toSql(origem.value),
      );
    }
    if (arquivada.present) {
      map['arquivada'] = Variable<bool>(arquivada.value);
    }
    if (criadaEm.present) {
      map['criada_em'] = Variable<DateTime>(criadaEm.value);
    }
    if (inicio.present) {
      map['inicio'] = Variable<DateTime>(inicio.value);
    }
    if (fim.present) {
      map['fim'] = Variable<DateTime>(fim.value);
    }
    if (diasSemana.present) {
      map['dias_semana'] = Variable<String>(
        $FichasTable.$converterdiasSemana.toSql(diasSemana.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FichasCompanion(')
          ..write('id: $id, ')
          ..write('nome: $nome, ')
          ..write('foco: $foco, ')
          ..write('origem: $origem, ')
          ..write('arquivada: $arquivada, ')
          ..write('criadaEm: $criadaEm, ')
          ..write('inicio: $inicio, ')
          ..write('fim: $fim, ')
          ..write('diasSemana: $diasSemana, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$FichaTreinoInsertable implements Insertable<FichaTreino> {
  FichaTreino _object;
  _$FichaTreinoInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return FichasCompanion(
      id: Value(_object.id),
      nome: Value(_object.nome),
      foco: Value(_object.foco),
      origem: Value(_object.origem),
      arquivada: Value(_object.arquivada),
      criadaEm: Value(_object.criadaEm),
      inicio: Value(_object.inicio),
      fim: Value(_object.fim),
      diasSemana: Value(_object.diasSemana),
    ).toColumns(false);
  }
}

extension FichaTreinoToInsertable on FichaTreino {
  _$FichaTreinoInsertable toInsertable() {
    return _$FichaTreinoInsertable(this);
  }
}

class $ItensFichaTable extends ItensFicha
    with TableInfo<$ItensFichaTable, ItemFicha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItensFichaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fichaIdMeta = const VerificationMeta(
    'fichaId',
  );
  @override
  late final GeneratedColumn<String> fichaId = GeneratedColumn<String>(
    'ficha_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fichas (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _exercicioIdMeta = const VerificationMeta(
    'exercicioId',
  );
  @override
  late final GeneratedColumn<String> exercicioId = GeneratedColumn<String>(
    'exercicio_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exercicios (id)',
    ),
  );
  static const VerificationMeta _ordemMeta = const VerificationMeta('ordem');
  @override
  late final GeneratedColumn<int> ordem = GeneratedColumn<int>(
    'ordem',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ObjetivoItem, String> objetivo =
      GeneratedColumn<String>(
        'objetivo',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ObjetivoItem>($ItensFichaTable.$converterobjetivo);
  static const VerificationMeta _seriesMeta = const VerificationMeta('series');
  @override
  late final GeneratedColumn<int> series = GeneratedColumn<int>(
    'series',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alvoMeta = const VerificationMeta('alvo');
  @override
  late final GeneratedColumn<int> alvo = GeneratedColumn<int>(
    'alvo',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _faixaMinMeta = const VerificationMeta(
    'faixaMin',
  );
  @override
  late final GeneratedColumn<int> faixaMin = GeneratedColumn<int>(
    'faixa_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _faixaMaxMeta = const VerificationMeta(
    'faixaMax',
  );
  @override
  late final GeneratedColumn<int> faixaMax = GeneratedColumn<int>(
    'faixa_max',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cargaKgMeta = const VerificationMeta(
    'cargaKg',
  );
  @override
  late final GeneratedColumn<double> cargaKg = GeneratedColumn<double>(
    'carga_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descansoSMeta = const VerificationMeta(
    'descansoS',
  );
  @override
  late final GeneratedColumn<int> descansoS = GeneratedColumn<int>(
    'descanso_s',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grupoMeta = const VerificationMeta('grupo');
  @override
  late final GeneratedColumn<int> grupo = GeneratedColumn<int>(
    'grupo',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cadaLadoMeta = const VerificationMeta(
    'cadaLado',
  );
  @override
  late final GeneratedColumn<bool> cadaLado = GeneratedColumn<bool>(
    'cada_lado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("cada_lado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fichaId,
    exercicioId,
    ordem,
    objetivo,
    series,
    alvo,
    faixaMin,
    faixaMax,
    cargaKg,
    descansoS,
    grupo,
    cadaLado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'itens_ficha';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemFicha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ficha_id')) {
      context.handle(
        _fichaIdMeta,
        fichaId.isAcceptableOrUnknown(data['ficha_id']!, _fichaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fichaIdMeta);
    }
    if (data.containsKey('exercicio_id')) {
      context.handle(
        _exercicioIdMeta,
        exercicioId.isAcceptableOrUnknown(
          data['exercicio_id']!,
          _exercicioIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exercicioIdMeta);
    }
    if (data.containsKey('ordem')) {
      context.handle(
        _ordemMeta,
        ordem.isAcceptableOrUnknown(data['ordem']!, _ordemMeta),
      );
    } else if (isInserting) {
      context.missing(_ordemMeta);
    }
    if (data.containsKey('series')) {
      context.handle(
        _seriesMeta,
        series.isAcceptableOrUnknown(data['series']!, _seriesMeta),
      );
    } else if (isInserting) {
      context.missing(_seriesMeta);
    }
    if (data.containsKey('alvo')) {
      context.handle(
        _alvoMeta,
        alvo.isAcceptableOrUnknown(data['alvo']!, _alvoMeta),
      );
    } else if (isInserting) {
      context.missing(_alvoMeta);
    }
    if (data.containsKey('faixa_min')) {
      context.handle(
        _faixaMinMeta,
        faixaMin.isAcceptableOrUnknown(data['faixa_min']!, _faixaMinMeta),
      );
    }
    if (data.containsKey('faixa_max')) {
      context.handle(
        _faixaMaxMeta,
        faixaMax.isAcceptableOrUnknown(data['faixa_max']!, _faixaMaxMeta),
      );
    }
    if (data.containsKey('carga_kg')) {
      context.handle(
        _cargaKgMeta,
        cargaKg.isAcceptableOrUnknown(data['carga_kg']!, _cargaKgMeta),
      );
    }
    if (data.containsKey('descanso_s')) {
      context.handle(
        _descansoSMeta,
        descansoS.isAcceptableOrUnknown(data['descanso_s']!, _descansoSMeta),
      );
    } else if (isInserting) {
      context.missing(_descansoSMeta);
    }
    if (data.containsKey('grupo')) {
      context.handle(
        _grupoMeta,
        grupo.isAcceptableOrUnknown(data['grupo']!, _grupoMeta),
      );
    }
    if (data.containsKey('cada_lado')) {
      context.handle(
        _cadaLadoMeta,
        cadaLado.isAcceptableOrUnknown(data['cada_lado']!, _cadaLadoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ItemFicha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemFicha(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fichaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ficha_id'],
      )!,
      exercicioId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercicio_id'],
      )!,
      ordem: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordem'],
      )!,
      objetivo: $ItensFichaTable.$converterobjetivo.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}objetivo'],
        )!,
      ),
      series: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}series'],
      )!,
      alvo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}alvo'],
      )!,
      faixaMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}faixa_min'],
      ),
      faixaMax: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}faixa_max'],
      ),
      cargaKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carga_kg'],
      ),
      descansoS: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}descanso_s'],
      )!,
      grupo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grupo'],
      ),
      cadaLado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}cada_lado'],
      )!,
    );
  }

  @override
  $ItensFichaTable createAlias(String alias) {
    return $ItensFichaTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ObjetivoItem, String, String> $converterobjetivo =
      const EnumNameConverter<ObjetivoItem>(ObjetivoItem.values);
}

class ItensFichaCompanion extends UpdateCompanion<ItemFicha> {
  final Value<String> id;
  final Value<String> fichaId;
  final Value<String> exercicioId;
  final Value<int> ordem;
  final Value<ObjetivoItem> objetivo;
  final Value<int> series;
  final Value<int> alvo;
  final Value<int?> faixaMin;
  final Value<int?> faixaMax;
  final Value<double?> cargaKg;
  final Value<int> descansoS;
  final Value<int?> grupo;
  final Value<bool> cadaLado;
  final Value<int> rowid;
  const ItensFichaCompanion({
    this.id = const Value.absent(),
    this.fichaId = const Value.absent(),
    this.exercicioId = const Value.absent(),
    this.ordem = const Value.absent(),
    this.objetivo = const Value.absent(),
    this.series = const Value.absent(),
    this.alvo = const Value.absent(),
    this.faixaMin = const Value.absent(),
    this.faixaMax = const Value.absent(),
    this.cargaKg = const Value.absent(),
    this.descansoS = const Value.absent(),
    this.grupo = const Value.absent(),
    this.cadaLado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItensFichaCompanion.insert({
    required String id,
    required String fichaId,
    required String exercicioId,
    required int ordem,
    required ObjetivoItem objetivo,
    required int series,
    required int alvo,
    this.faixaMin = const Value.absent(),
    this.faixaMax = const Value.absent(),
    this.cargaKg = const Value.absent(),
    required int descansoS,
    this.grupo = const Value.absent(),
    this.cadaLado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fichaId = Value(fichaId),
       exercicioId = Value(exercicioId),
       ordem = Value(ordem),
       objetivo = Value(objetivo),
       series = Value(series),
       alvo = Value(alvo),
       descansoS = Value(descansoS);
  static Insertable<ItemFicha> custom({
    Expression<String>? id,
    Expression<String>? fichaId,
    Expression<String>? exercicioId,
    Expression<int>? ordem,
    Expression<String>? objetivo,
    Expression<int>? series,
    Expression<int>? alvo,
    Expression<int>? faixaMin,
    Expression<int>? faixaMax,
    Expression<double>? cargaKg,
    Expression<int>? descansoS,
    Expression<int>? grupo,
    Expression<bool>? cadaLado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fichaId != null) 'ficha_id': fichaId,
      if (exercicioId != null) 'exercicio_id': exercicioId,
      if (ordem != null) 'ordem': ordem,
      if (objetivo != null) 'objetivo': objetivo,
      if (series != null) 'series': series,
      if (alvo != null) 'alvo': alvo,
      if (faixaMin != null) 'faixa_min': faixaMin,
      if (faixaMax != null) 'faixa_max': faixaMax,
      if (cargaKg != null) 'carga_kg': cargaKg,
      if (descansoS != null) 'descanso_s': descansoS,
      if (grupo != null) 'grupo': grupo,
      if (cadaLado != null) 'cada_lado': cadaLado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItensFichaCompanion copyWith({
    Value<String>? id,
    Value<String>? fichaId,
    Value<String>? exercicioId,
    Value<int>? ordem,
    Value<ObjetivoItem>? objetivo,
    Value<int>? series,
    Value<int>? alvo,
    Value<int?>? faixaMin,
    Value<int?>? faixaMax,
    Value<double?>? cargaKg,
    Value<int>? descansoS,
    Value<int?>? grupo,
    Value<bool>? cadaLado,
    Value<int>? rowid,
  }) {
    return ItensFichaCompanion(
      id: id ?? this.id,
      fichaId: fichaId ?? this.fichaId,
      exercicioId: exercicioId ?? this.exercicioId,
      ordem: ordem ?? this.ordem,
      objetivo: objetivo ?? this.objetivo,
      series: series ?? this.series,
      alvo: alvo ?? this.alvo,
      faixaMin: faixaMin ?? this.faixaMin,
      faixaMax: faixaMax ?? this.faixaMax,
      cargaKg: cargaKg ?? this.cargaKg,
      descansoS: descansoS ?? this.descansoS,
      grupo: grupo ?? this.grupo,
      cadaLado: cadaLado ?? this.cadaLado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fichaId.present) {
      map['ficha_id'] = Variable<String>(fichaId.value);
    }
    if (exercicioId.present) {
      map['exercicio_id'] = Variable<String>(exercicioId.value);
    }
    if (ordem.present) {
      map['ordem'] = Variable<int>(ordem.value);
    }
    if (objetivo.present) {
      map['objetivo'] = Variable<String>(
        $ItensFichaTable.$converterobjetivo.toSql(objetivo.value),
      );
    }
    if (series.present) {
      map['series'] = Variable<int>(series.value);
    }
    if (alvo.present) {
      map['alvo'] = Variable<int>(alvo.value);
    }
    if (faixaMin.present) {
      map['faixa_min'] = Variable<int>(faixaMin.value);
    }
    if (faixaMax.present) {
      map['faixa_max'] = Variable<int>(faixaMax.value);
    }
    if (cargaKg.present) {
      map['carga_kg'] = Variable<double>(cargaKg.value);
    }
    if (descansoS.present) {
      map['descanso_s'] = Variable<int>(descansoS.value);
    }
    if (grupo.present) {
      map['grupo'] = Variable<int>(grupo.value);
    }
    if (cadaLado.present) {
      map['cada_lado'] = Variable<bool>(cadaLado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItensFichaCompanion(')
          ..write('id: $id, ')
          ..write('fichaId: $fichaId, ')
          ..write('exercicioId: $exercicioId, ')
          ..write('ordem: $ordem, ')
          ..write('objetivo: $objetivo, ')
          ..write('series: $series, ')
          ..write('alvo: $alvo, ')
          ..write('faixaMin: $faixaMin, ')
          ..write('faixaMax: $faixaMax, ')
          ..write('cargaKg: $cargaKg, ')
          ..write('descansoS: $descansoS, ')
          ..write('grupo: $grupo, ')
          ..write('cadaLado: $cadaLado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$ItemFichaInsertable implements Insertable<ItemFicha> {
  ItemFicha _object;
  _$ItemFichaInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return ItensFichaCompanion(
      id: Value(_object.id),
      fichaId: Value(_object.fichaId),
      exercicioId: Value(_object.exercicioId),
      ordem: Value(_object.ordem),
      objetivo: Value(_object.objetivo),
      series: Value(_object.series),
      alvo: Value(_object.alvo),
      faixaMin: Value(_object.faixaMin),
      faixaMax: Value(_object.faixaMax),
      cargaKg: Value(_object.cargaKg),
      descansoS: Value(_object.descansoS),
      grupo: Value(_object.grupo),
      cadaLado: Value(_object.cadaLado),
    ).toColumns(false);
  }
}

extension ItemFichaToInsertable on ItemFicha {
  _$ItemFichaInsertable toInsertable() {
    return _$ItemFichaInsertable(this);
  }
}

class $SessoesTable extends Sessoes with TableInfo<$SessoesTable, Sessao> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessoesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fichaIdMeta = const VerificationMeta(
    'fichaId',
  );
  @override
  late final GeneratedColumn<String> fichaId = GeneratedColumn<String>(
    'ficha_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fichas (id)',
    ),
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<StatusSessao, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<StatusSessao>($SessoesTable.$converterstatus);
  static const VerificationMeta _iniciadaEmMeta = const VerificationMeta(
    'iniciadaEm',
  );
  @override
  late final GeneratedColumn<DateTime> iniciadaEm = GeneratedColumn<DateTime>(
    'iniciada_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _concluidaEmMeta = const VerificationMeta(
    'concluidaEm',
  );
  @override
  late final GeneratedColumn<DateTime> concluidaEm = GeneratedColumn<DateTime>(
    'concluida_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rpeSessaoMeta = const VerificationMeta(
    'rpeSessao',
  );
  @override
  late final GeneratedColumn<int> rpeSessao = GeneratedColumn<int>(
    'rpe_sessao',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<DateTime>, String> faltas =
      GeneratedColumn<String>(
        'faltas',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<DateTime>>($SessoesTable.$converterfaltas);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fichaId,
    data,
    status,
    iniciadaEm,
    concluidaEm,
    rpeSessao,
    observacao,
    faltas,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessoes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Sessao> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ficha_id')) {
      context.handle(
        _fichaIdMeta,
        fichaId.isAcceptableOrUnknown(data['ficha_id']!, _fichaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fichaIdMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('iniciada_em')) {
      context.handle(
        _iniciadaEmMeta,
        iniciadaEm.isAcceptableOrUnknown(data['iniciada_em']!, _iniciadaEmMeta),
      );
    }
    if (data.containsKey('concluida_em')) {
      context.handle(
        _concluidaEmMeta,
        concluidaEm.isAcceptableOrUnknown(
          data['concluida_em']!,
          _concluidaEmMeta,
        ),
      );
    }
    if (data.containsKey('rpe_sessao')) {
      context.handle(
        _rpeSessaoMeta,
        rpeSessao.isAcceptableOrUnknown(data['rpe_sessao']!, _rpeSessaoMeta),
      );
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Sessao map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Sessao(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fichaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ficha_id'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      status: $SessoesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      iniciadaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}iniciada_em'],
      ),
      concluidaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}concluida_em'],
      ),
      rpeSessao: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rpe_sessao'],
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
      faltas: $SessoesTable.$converterfaltas.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}faltas'],
        )!,
      ),
    );
  }

  @override
  $SessoesTable createAlias(String alias) {
    return $SessoesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<StatusSessao, String, String> $converterstatus =
      const EnumNameConverter<StatusSessao>(StatusSessao.values);
  static TypeConverter<List<DateTime>, String> $converterfaltas =
      const DatasConverter();
}

class SessoesCompanion extends UpdateCompanion<Sessao> {
  final Value<String> id;
  final Value<String> fichaId;
  final Value<DateTime> data;
  final Value<StatusSessao> status;
  final Value<DateTime?> iniciadaEm;
  final Value<DateTime?> concluidaEm;
  final Value<int?> rpeSessao;
  final Value<String?> observacao;
  final Value<List<DateTime>> faltas;
  final Value<int> rowid;
  const SessoesCompanion({
    this.id = const Value.absent(),
    this.fichaId = const Value.absent(),
    this.data = const Value.absent(),
    this.status = const Value.absent(),
    this.iniciadaEm = const Value.absent(),
    this.concluidaEm = const Value.absent(),
    this.rpeSessao = const Value.absent(),
    this.observacao = const Value.absent(),
    this.faltas = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessoesCompanion.insert({
    required String id,
    required String fichaId,
    required DateTime data,
    required StatusSessao status,
    this.iniciadaEm = const Value.absent(),
    this.concluidaEm = const Value.absent(),
    this.rpeSessao = const Value.absent(),
    this.observacao = const Value.absent(),
    this.faltas = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fichaId = Value(fichaId),
       data = Value(data),
       status = Value(status);
  static Insertable<Sessao> custom({
    Expression<String>? id,
    Expression<String>? fichaId,
    Expression<DateTime>? data,
    Expression<String>? status,
    Expression<DateTime>? iniciadaEm,
    Expression<DateTime>? concluidaEm,
    Expression<int>? rpeSessao,
    Expression<String>? observacao,
    Expression<String>? faltas,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fichaId != null) 'ficha_id': fichaId,
      if (data != null) 'data': data,
      if (status != null) 'status': status,
      if (iniciadaEm != null) 'iniciada_em': iniciadaEm,
      if (concluidaEm != null) 'concluida_em': concluidaEm,
      if (rpeSessao != null) 'rpe_sessao': rpeSessao,
      if (observacao != null) 'observacao': observacao,
      if (faltas != null) 'faltas': faltas,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessoesCompanion copyWith({
    Value<String>? id,
    Value<String>? fichaId,
    Value<DateTime>? data,
    Value<StatusSessao>? status,
    Value<DateTime?>? iniciadaEm,
    Value<DateTime?>? concluidaEm,
    Value<int?>? rpeSessao,
    Value<String?>? observacao,
    Value<List<DateTime>>? faltas,
    Value<int>? rowid,
  }) {
    return SessoesCompanion(
      id: id ?? this.id,
      fichaId: fichaId ?? this.fichaId,
      data: data ?? this.data,
      status: status ?? this.status,
      iniciadaEm: iniciadaEm ?? this.iniciadaEm,
      concluidaEm: concluidaEm ?? this.concluidaEm,
      rpeSessao: rpeSessao ?? this.rpeSessao,
      observacao: observacao ?? this.observacao,
      faltas: faltas ?? this.faltas,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fichaId.present) {
      map['ficha_id'] = Variable<String>(fichaId.value);
    }
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $SessoesTable.$converterstatus.toSql(status.value),
      );
    }
    if (iniciadaEm.present) {
      map['iniciada_em'] = Variable<DateTime>(iniciadaEm.value);
    }
    if (concluidaEm.present) {
      map['concluida_em'] = Variable<DateTime>(concluidaEm.value);
    }
    if (rpeSessao.present) {
      map['rpe_sessao'] = Variable<int>(rpeSessao.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (faltas.present) {
      map['faltas'] = Variable<String>(
        $SessoesTable.$converterfaltas.toSql(faltas.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessoesCompanion(')
          ..write('id: $id, ')
          ..write('fichaId: $fichaId, ')
          ..write('data: $data, ')
          ..write('status: $status, ')
          ..write('iniciadaEm: $iniciadaEm, ')
          ..write('concluidaEm: $concluidaEm, ')
          ..write('rpeSessao: $rpeSessao, ')
          ..write('observacao: $observacao, ')
          ..write('faltas: $faltas, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$SessaoInsertable implements Insertable<Sessao> {
  Sessao _object;
  _$SessaoInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return SessoesCompanion(
      id: Value(_object.id),
      fichaId: Value(_object.fichaId),
      data: Value(_object.data),
      status: Value(_object.status),
      iniciadaEm: Value(_object.iniciadaEm),
      concluidaEm: Value(_object.concluidaEm),
      rpeSessao: Value(_object.rpeSessao),
      observacao: Value(_object.observacao),
      faltas: Value(_object.faltas),
    ).toColumns(false);
  }
}

extension SessaoToInsertable on Sessao {
  _$SessaoInsertable toInsertable() {
    return _$SessaoInsertable(this);
  }
}

class $RegistrosSerieTable extends RegistrosSerie
    with TableInfo<$RegistrosSerieTable, RegistroSerie> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RegistrosSerieTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessaoIdMeta = const VerificationMeta(
    'sessaoId',
  );
  @override
  late final GeneratedColumn<String> sessaoId = GeneratedColumn<String>(
    'sessao_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessoes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _itemFichaIdMeta = const VerificationMeta(
    'itemFichaId',
  );
  @override
  late final GeneratedColumn<String> itemFichaId = GeneratedColumn<String>(
    'item_ficha_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exercicioIdMeta = const VerificationMeta(
    'exercicioId',
  );
  @override
  late final GeneratedColumn<String> exercicioId = GeneratedColumn<String>(
    'exercicio_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exercicios (id)',
    ),
  );
  static const VerificationMeta _ordemItemMeta = const VerificationMeta(
    'ordemItem',
  );
  @override
  late final GeneratedColumn<int> ordemItem = GeneratedColumn<int>(
    'ordem_item',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numeroMeta = const VerificationMeta('numero');
  @override
  late final GeneratedColumn<int> numero = GeneratedColumn<int>(
    'numero',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ObjetivoItem, String> objetivo =
      GeneratedColumn<String>(
        'objetivo',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ObjetivoItem>($RegistrosSerieTable.$converterobjetivo);
  static const VerificationMeta _alvoPlanejadoMeta = const VerificationMeta(
    'alvoPlanejado',
  );
  @override
  late final GeneratedColumn<int> alvoPlanejado = GeneratedColumn<int>(
    'alvo_planejado',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cargaPlanejadaKgMeta = const VerificationMeta(
    'cargaPlanejadaKg',
  );
  @override
  late final GeneratedColumn<double> cargaPlanejadaKg = GeneratedColumn<double>(
    'carga_planejada_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descansoSMeta = const VerificationMeta(
    'descansoS',
  );
  @override
  late final GeneratedColumn<int> descansoS = GeneratedColumn<int>(
    'descanso_s',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alvoFeitoMeta = const VerificationMeta(
    'alvoFeito',
  );
  @override
  late final GeneratedColumn<int> alvoFeito = GeneratedColumn<int>(
    'alvo_feito',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cargaFeitaKgMeta = const VerificationMeta(
    'cargaFeitaKg',
  );
  @override
  late final GeneratedColumn<double> cargaFeitaKg = GeneratedColumn<double>(
    'carga_feita_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _concluidaMeta = const VerificationMeta(
    'concluida',
  );
  @override
  late final GeneratedColumn<bool> concluida = GeneratedColumn<bool>(
    'concluida',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("concluida" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rpeMeta = const VerificationMeta('rpe');
  @override
  late final GeneratedColumn<int> rpe = GeneratedColumn<int>(
    'rpe',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rapidaMeta = const VerificationMeta('rapida');
  @override
  late final GeneratedColumn<bool> rapida = GeneratedColumn<bool>(
    'rapida',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("rapida" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessaoId,
    itemFichaId,
    exercicioId,
    ordemItem,
    numero,
    objetivo,
    alvoPlanejado,
    cargaPlanejadaKg,
    descansoS,
    alvoFeito,
    cargaFeitaKg,
    concluida,
    rpe,
    rapida,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'registros_serie';
  @override
  VerificationContext validateIntegrity(
    Insertable<RegistroSerie> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sessao_id')) {
      context.handle(
        _sessaoIdMeta,
        sessaoId.isAcceptableOrUnknown(data['sessao_id']!, _sessaoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessaoIdMeta);
    }
    if (data.containsKey('item_ficha_id')) {
      context.handle(
        _itemFichaIdMeta,
        itemFichaId.isAcceptableOrUnknown(
          data['item_ficha_id']!,
          _itemFichaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_itemFichaIdMeta);
    }
    if (data.containsKey('exercicio_id')) {
      context.handle(
        _exercicioIdMeta,
        exercicioId.isAcceptableOrUnknown(
          data['exercicio_id']!,
          _exercicioIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exercicioIdMeta);
    }
    if (data.containsKey('ordem_item')) {
      context.handle(
        _ordemItemMeta,
        ordemItem.isAcceptableOrUnknown(data['ordem_item']!, _ordemItemMeta),
      );
    } else if (isInserting) {
      context.missing(_ordemItemMeta);
    }
    if (data.containsKey('numero')) {
      context.handle(
        _numeroMeta,
        numero.isAcceptableOrUnknown(data['numero']!, _numeroMeta),
      );
    } else if (isInserting) {
      context.missing(_numeroMeta);
    }
    if (data.containsKey('alvo_planejado')) {
      context.handle(
        _alvoPlanejadoMeta,
        alvoPlanejado.isAcceptableOrUnknown(
          data['alvo_planejado']!,
          _alvoPlanejadoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_alvoPlanejadoMeta);
    }
    if (data.containsKey('carga_planejada_kg')) {
      context.handle(
        _cargaPlanejadaKgMeta,
        cargaPlanejadaKg.isAcceptableOrUnknown(
          data['carga_planejada_kg']!,
          _cargaPlanejadaKgMeta,
        ),
      );
    }
    if (data.containsKey('descanso_s')) {
      context.handle(
        _descansoSMeta,
        descansoS.isAcceptableOrUnknown(data['descanso_s']!, _descansoSMeta),
      );
    } else if (isInserting) {
      context.missing(_descansoSMeta);
    }
    if (data.containsKey('alvo_feito')) {
      context.handle(
        _alvoFeitoMeta,
        alvoFeito.isAcceptableOrUnknown(data['alvo_feito']!, _alvoFeitoMeta),
      );
    }
    if (data.containsKey('carga_feita_kg')) {
      context.handle(
        _cargaFeitaKgMeta,
        cargaFeitaKg.isAcceptableOrUnknown(
          data['carga_feita_kg']!,
          _cargaFeitaKgMeta,
        ),
      );
    }
    if (data.containsKey('concluida')) {
      context.handle(
        _concluidaMeta,
        concluida.isAcceptableOrUnknown(data['concluida']!, _concluidaMeta),
      );
    }
    if (data.containsKey('rpe')) {
      context.handle(
        _rpeMeta,
        rpe.isAcceptableOrUnknown(data['rpe']!, _rpeMeta),
      );
    }
    if (data.containsKey('rapida')) {
      context.handle(
        _rapidaMeta,
        rapida.isAcceptableOrUnknown(data['rapida']!, _rapidaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RegistroSerie map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RegistroSerie(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessaoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sessao_id'],
      )!,
      itemFichaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_ficha_id'],
      )!,
      exercicioId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercicio_id'],
      )!,
      ordemItem: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordem_item'],
      )!,
      numero: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}numero'],
      )!,
      objetivo: $RegistrosSerieTable.$converterobjetivo.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}objetivo'],
        )!,
      ),
      alvoPlanejado: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}alvo_planejado'],
      )!,
      cargaPlanejadaKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carga_planejada_kg'],
      ),
      descansoS: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}descanso_s'],
      )!,
      alvoFeito: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}alvo_feito'],
      ),
      cargaFeitaKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carga_feita_kg'],
      ),
      concluida: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}concluida'],
      )!,
      rpe: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rpe'],
      ),
      rapida: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}rapida'],
      ),
    );
  }

  @override
  $RegistrosSerieTable createAlias(String alias) {
    return $RegistrosSerieTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ObjetivoItem, String, String> $converterobjetivo =
      const EnumNameConverter<ObjetivoItem>(ObjetivoItem.values);
}

class RegistrosSerieCompanion extends UpdateCompanion<RegistroSerie> {
  final Value<String> id;
  final Value<String> sessaoId;
  final Value<String> itemFichaId;
  final Value<String> exercicioId;
  final Value<int> ordemItem;
  final Value<int> numero;
  final Value<ObjetivoItem> objetivo;
  final Value<int> alvoPlanejado;
  final Value<double?> cargaPlanejadaKg;
  final Value<int> descansoS;
  final Value<int?> alvoFeito;
  final Value<double?> cargaFeitaKg;
  final Value<bool> concluida;
  final Value<int?> rpe;
  final Value<bool?> rapida;
  final Value<int> rowid;
  const RegistrosSerieCompanion({
    this.id = const Value.absent(),
    this.sessaoId = const Value.absent(),
    this.itemFichaId = const Value.absent(),
    this.exercicioId = const Value.absent(),
    this.ordemItem = const Value.absent(),
    this.numero = const Value.absent(),
    this.objetivo = const Value.absent(),
    this.alvoPlanejado = const Value.absent(),
    this.cargaPlanejadaKg = const Value.absent(),
    this.descansoS = const Value.absent(),
    this.alvoFeito = const Value.absent(),
    this.cargaFeitaKg = const Value.absent(),
    this.concluida = const Value.absent(),
    this.rpe = const Value.absent(),
    this.rapida = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RegistrosSerieCompanion.insert({
    required String id,
    required String sessaoId,
    required String itemFichaId,
    required String exercicioId,
    required int ordemItem,
    required int numero,
    required ObjetivoItem objetivo,
    required int alvoPlanejado,
    this.cargaPlanejadaKg = const Value.absent(),
    required int descansoS,
    this.alvoFeito = const Value.absent(),
    this.cargaFeitaKg = const Value.absent(),
    this.concluida = const Value.absent(),
    this.rpe = const Value.absent(),
    this.rapida = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessaoId = Value(sessaoId),
       itemFichaId = Value(itemFichaId),
       exercicioId = Value(exercicioId),
       ordemItem = Value(ordemItem),
       numero = Value(numero),
       objetivo = Value(objetivo),
       alvoPlanejado = Value(alvoPlanejado),
       descansoS = Value(descansoS);
  static Insertable<RegistroSerie> custom({
    Expression<String>? id,
    Expression<String>? sessaoId,
    Expression<String>? itemFichaId,
    Expression<String>? exercicioId,
    Expression<int>? ordemItem,
    Expression<int>? numero,
    Expression<String>? objetivo,
    Expression<int>? alvoPlanejado,
    Expression<double>? cargaPlanejadaKg,
    Expression<int>? descansoS,
    Expression<int>? alvoFeito,
    Expression<double>? cargaFeitaKg,
    Expression<bool>? concluida,
    Expression<int>? rpe,
    Expression<bool>? rapida,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessaoId != null) 'sessao_id': sessaoId,
      if (itemFichaId != null) 'item_ficha_id': itemFichaId,
      if (exercicioId != null) 'exercicio_id': exercicioId,
      if (ordemItem != null) 'ordem_item': ordemItem,
      if (numero != null) 'numero': numero,
      if (objetivo != null) 'objetivo': objetivo,
      if (alvoPlanejado != null) 'alvo_planejado': alvoPlanejado,
      if (cargaPlanejadaKg != null) 'carga_planejada_kg': cargaPlanejadaKg,
      if (descansoS != null) 'descanso_s': descansoS,
      if (alvoFeito != null) 'alvo_feito': alvoFeito,
      if (cargaFeitaKg != null) 'carga_feita_kg': cargaFeitaKg,
      if (concluida != null) 'concluida': concluida,
      if (rpe != null) 'rpe': rpe,
      if (rapida != null) 'rapida': rapida,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RegistrosSerieCompanion copyWith({
    Value<String>? id,
    Value<String>? sessaoId,
    Value<String>? itemFichaId,
    Value<String>? exercicioId,
    Value<int>? ordemItem,
    Value<int>? numero,
    Value<ObjetivoItem>? objetivo,
    Value<int>? alvoPlanejado,
    Value<double?>? cargaPlanejadaKg,
    Value<int>? descansoS,
    Value<int?>? alvoFeito,
    Value<double?>? cargaFeitaKg,
    Value<bool>? concluida,
    Value<int?>? rpe,
    Value<bool?>? rapida,
    Value<int>? rowid,
  }) {
    return RegistrosSerieCompanion(
      id: id ?? this.id,
      sessaoId: sessaoId ?? this.sessaoId,
      itemFichaId: itemFichaId ?? this.itemFichaId,
      exercicioId: exercicioId ?? this.exercicioId,
      ordemItem: ordemItem ?? this.ordemItem,
      numero: numero ?? this.numero,
      objetivo: objetivo ?? this.objetivo,
      alvoPlanejado: alvoPlanejado ?? this.alvoPlanejado,
      cargaPlanejadaKg: cargaPlanejadaKg ?? this.cargaPlanejadaKg,
      descansoS: descansoS ?? this.descansoS,
      alvoFeito: alvoFeito ?? this.alvoFeito,
      cargaFeitaKg: cargaFeitaKg ?? this.cargaFeitaKg,
      concluida: concluida ?? this.concluida,
      rpe: rpe ?? this.rpe,
      rapida: rapida ?? this.rapida,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessaoId.present) {
      map['sessao_id'] = Variable<String>(sessaoId.value);
    }
    if (itemFichaId.present) {
      map['item_ficha_id'] = Variable<String>(itemFichaId.value);
    }
    if (exercicioId.present) {
      map['exercicio_id'] = Variable<String>(exercicioId.value);
    }
    if (ordemItem.present) {
      map['ordem_item'] = Variable<int>(ordemItem.value);
    }
    if (numero.present) {
      map['numero'] = Variable<int>(numero.value);
    }
    if (objetivo.present) {
      map['objetivo'] = Variable<String>(
        $RegistrosSerieTable.$converterobjetivo.toSql(objetivo.value),
      );
    }
    if (alvoPlanejado.present) {
      map['alvo_planejado'] = Variable<int>(alvoPlanejado.value);
    }
    if (cargaPlanejadaKg.present) {
      map['carga_planejada_kg'] = Variable<double>(cargaPlanejadaKg.value);
    }
    if (descansoS.present) {
      map['descanso_s'] = Variable<int>(descansoS.value);
    }
    if (alvoFeito.present) {
      map['alvo_feito'] = Variable<int>(alvoFeito.value);
    }
    if (cargaFeitaKg.present) {
      map['carga_feita_kg'] = Variable<double>(cargaFeitaKg.value);
    }
    if (concluida.present) {
      map['concluida'] = Variable<bool>(concluida.value);
    }
    if (rpe.present) {
      map['rpe'] = Variable<int>(rpe.value);
    }
    if (rapida.present) {
      map['rapida'] = Variable<bool>(rapida.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RegistrosSerieCompanion(')
          ..write('id: $id, ')
          ..write('sessaoId: $sessaoId, ')
          ..write('itemFichaId: $itemFichaId, ')
          ..write('exercicioId: $exercicioId, ')
          ..write('ordemItem: $ordemItem, ')
          ..write('numero: $numero, ')
          ..write('objetivo: $objetivo, ')
          ..write('alvoPlanejado: $alvoPlanejado, ')
          ..write('cargaPlanejadaKg: $cargaPlanejadaKg, ')
          ..write('descansoS: $descansoS, ')
          ..write('alvoFeito: $alvoFeito, ')
          ..write('cargaFeitaKg: $cargaFeitaKg, ')
          ..write('concluida: $concluida, ')
          ..write('rpe: $rpe, ')
          ..write('rapida: $rapida, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$RegistroSerieInsertable implements Insertable<RegistroSerie> {
  RegistroSerie _object;
  _$RegistroSerieInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return RegistrosSerieCompanion(
      id: Value(_object.id),
      sessaoId: Value(_object.sessaoId),
      itemFichaId: Value(_object.itemFichaId),
      exercicioId: Value(_object.exercicioId),
      ordemItem: Value(_object.ordemItem),
      numero: Value(_object.numero),
      objetivo: Value(_object.objetivo),
      alvoPlanejado: Value(_object.alvoPlanejado),
      cargaPlanejadaKg: Value(_object.cargaPlanejadaKg),
      descansoS: Value(_object.descansoS),
      alvoFeito: Value(_object.alvoFeito),
      cargaFeitaKg: Value(_object.cargaFeitaKg),
      concluida: Value(_object.concluida),
      rpe: Value(_object.rpe),
      rapida: Value(_object.rapida),
    ).toColumns(false);
  }
}

extension RegistroSerieToInsertable on RegistroSerie {
  _$RegistroSerieInsertable toInsertable() {
    return _$RegistroSerieInsertable(this);
  }
}

class $SugestoesProgressaoTable extends SugestoesProgressao
    with TableInfo<$SugestoesProgressaoTable, SugestaoProgressao> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SugestoesProgressaoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fichaIdMeta = const VerificationMeta(
    'fichaId',
  );
  @override
  late final GeneratedColumn<String> fichaId = GeneratedColumn<String>(
    'ficha_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemFichaIdMeta = const VerificationMeta(
    'itemFichaId',
  );
  @override
  late final GeneratedColumn<String> itemFichaId = GeneratedColumn<String>(
    'item_ficha_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exercicioIdMeta = const VerificationMeta(
    'exercicioId',
  );
  @override
  late final GeneratedColumn<String> exercicioId = GeneratedColumn<String>(
    'exercicio_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessaoIdMeta = const VerificationMeta(
    'sessaoId',
  );
  @override
  late final GeneratedColumn<String> sessaoId = GeneratedColumn<String>(
    'sessao_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventoIdMeta = const VerificationMeta(
    'eventoId',
  );
  @override
  late final GeneratedColumn<String> eventoId = GeneratedColumn<String>(
    'evento_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TipoSugestao, String> tipo =
      GeneratedColumn<String>(
        'tipo',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TipoSugestao>($SugestoesProgressaoTable.$convertertipo);
  static const VerificationMeta _regraMeta = const VerificationMeta('regra');
  @override
  late final GeneratedColumn<String> regra = GeneratedColumn<String>(
    'regra',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _motivoMeta = const VerificationMeta('motivo');
  @override
  late final GeneratedColumn<String> motivo = GeneratedColumn<String>(
    'motivo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ValoresItem?, String> de =
      GeneratedColumn<String>(
        'de',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ValoresItem?>($SugestoesProgressaoTable.$converterden);
  @override
  late final GeneratedColumnWithTypeConverter<ValoresItem?, String> para =
      GeneratedColumn<String>(
        'para',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ValoresItem?>($SugestoesProgressaoTable.$converterparan);
  @override
  late final GeneratedColumnWithTypeConverter<StatusSugestao, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<StatusSugestao>(
        $SugestoesProgressaoTable.$converterstatus,
      );
  static const VerificationMeta _criadaEmMeta = const VerificationMeta(
    'criadaEm',
  );
  @override
  late final GeneratedColumn<DateTime> criadaEm = GeneratedColumn<DateTime>(
    'criada_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _respondidaEmMeta = const VerificationMeta(
    'respondidaEm',
  );
  @override
  late final GeneratedColumn<DateTime> respondidaEm = GeneratedColumn<DateTime>(
    'respondida_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fichaId,
    itemFichaId,
    exercicioId,
    sessaoId,
    eventoId,
    tipo,
    regra,
    motivo,
    de,
    para,
    status,
    criadaEm,
    respondidaEm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sugestoes_progressao';
  @override
  VerificationContext validateIntegrity(
    Insertable<SugestaoProgressao> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ficha_id')) {
      context.handle(
        _fichaIdMeta,
        fichaId.isAcceptableOrUnknown(data['ficha_id']!, _fichaIdMeta),
      );
    }
    if (data.containsKey('item_ficha_id')) {
      context.handle(
        _itemFichaIdMeta,
        itemFichaId.isAcceptableOrUnknown(
          data['item_ficha_id']!,
          _itemFichaIdMeta,
        ),
      );
    }
    if (data.containsKey('exercicio_id')) {
      context.handle(
        _exercicioIdMeta,
        exercicioId.isAcceptableOrUnknown(
          data['exercicio_id']!,
          _exercicioIdMeta,
        ),
      );
    }
    if (data.containsKey('sessao_id')) {
      context.handle(
        _sessaoIdMeta,
        sessaoId.isAcceptableOrUnknown(data['sessao_id']!, _sessaoIdMeta),
      );
    }
    if (data.containsKey('evento_id')) {
      context.handle(
        _eventoIdMeta,
        eventoId.isAcceptableOrUnknown(data['evento_id']!, _eventoIdMeta),
      );
    }
    if (data.containsKey('regra')) {
      context.handle(
        _regraMeta,
        regra.isAcceptableOrUnknown(data['regra']!, _regraMeta),
      );
    } else if (isInserting) {
      context.missing(_regraMeta);
    }
    if (data.containsKey('motivo')) {
      context.handle(
        _motivoMeta,
        motivo.isAcceptableOrUnknown(data['motivo']!, _motivoMeta),
      );
    } else if (isInserting) {
      context.missing(_motivoMeta);
    }
    if (data.containsKey('criada_em')) {
      context.handle(
        _criadaEmMeta,
        criadaEm.isAcceptableOrUnknown(data['criada_em']!, _criadaEmMeta),
      );
    } else if (isInserting) {
      context.missing(_criadaEmMeta);
    }
    if (data.containsKey('respondida_em')) {
      context.handle(
        _respondidaEmMeta,
        respondidaEm.isAcceptableOrUnknown(
          data['respondida_em']!,
          _respondidaEmMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SugestaoProgressao map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SugestaoProgressao(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fichaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ficha_id'],
      ),
      itemFichaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_ficha_id'],
      ),
      exercicioId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercicio_id'],
      ),
      sessaoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sessao_id'],
      ),
      eventoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evento_id'],
      ),
      tipo: $SugestoesProgressaoTable.$convertertipo.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tipo'],
        )!,
      ),
      regra: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}regra'],
      )!,
      motivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo'],
      )!,
      de: $SugestoesProgressaoTable.$converterden.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}de'],
        ),
      ),
      para: $SugestoesProgressaoTable.$converterparan.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}para'],
        ),
      ),
      status: $SugestoesProgressaoTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      criadaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criada_em'],
      )!,
      respondidaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}respondida_em'],
      ),
    );
  }

  @override
  $SugestoesProgressaoTable createAlias(String alias) {
    return $SugestoesProgressaoTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TipoSugestao, String, String> $convertertipo =
      const EnumNameConverter<TipoSugestao>(TipoSugestao.values);
  static TypeConverter<ValoresItem, String> $converterde =
      const ValoresConverter();
  static TypeConverter<ValoresItem?, String?> $converterden =
      NullAwareTypeConverter.wrap($converterde);
  static TypeConverter<ValoresItem, String> $converterpara =
      const ValoresConverter();
  static TypeConverter<ValoresItem?, String?> $converterparan =
      NullAwareTypeConverter.wrap($converterpara);
  static JsonTypeConverter2<StatusSugestao, String, String> $converterstatus =
      const EnumNameConverter<StatusSugestao>(StatusSugestao.values);
}

class SugestoesProgressaoCompanion extends UpdateCompanion<SugestaoProgressao> {
  final Value<String> id;
  final Value<String?> fichaId;
  final Value<String?> itemFichaId;
  final Value<String?> exercicioId;
  final Value<String?> sessaoId;
  final Value<String?> eventoId;
  final Value<TipoSugestao> tipo;
  final Value<String> regra;
  final Value<String> motivo;
  final Value<ValoresItem?> de;
  final Value<ValoresItem?> para;
  final Value<StatusSugestao> status;
  final Value<DateTime> criadaEm;
  final Value<DateTime?> respondidaEm;
  final Value<int> rowid;
  const SugestoesProgressaoCompanion({
    this.id = const Value.absent(),
    this.fichaId = const Value.absent(),
    this.itemFichaId = const Value.absent(),
    this.exercicioId = const Value.absent(),
    this.sessaoId = const Value.absent(),
    this.eventoId = const Value.absent(),
    this.tipo = const Value.absent(),
    this.regra = const Value.absent(),
    this.motivo = const Value.absent(),
    this.de = const Value.absent(),
    this.para = const Value.absent(),
    this.status = const Value.absent(),
    this.criadaEm = const Value.absent(),
    this.respondidaEm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SugestoesProgressaoCompanion.insert({
    required String id,
    this.fichaId = const Value.absent(),
    this.itemFichaId = const Value.absent(),
    this.exercicioId = const Value.absent(),
    this.sessaoId = const Value.absent(),
    this.eventoId = const Value.absent(),
    required TipoSugestao tipo,
    required String regra,
    required String motivo,
    this.de = const Value.absent(),
    this.para = const Value.absent(),
    required StatusSugestao status,
    required DateTime criadaEm,
    this.respondidaEm = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       regra = Value(regra),
       motivo = Value(motivo),
       status = Value(status),
       criadaEm = Value(criadaEm);
  static Insertable<SugestaoProgressao> custom({
    Expression<String>? id,
    Expression<String>? fichaId,
    Expression<String>? itemFichaId,
    Expression<String>? exercicioId,
    Expression<String>? sessaoId,
    Expression<String>? eventoId,
    Expression<String>? tipo,
    Expression<String>? regra,
    Expression<String>? motivo,
    Expression<String>? de,
    Expression<String>? para,
    Expression<String>? status,
    Expression<DateTime>? criadaEm,
    Expression<DateTime>? respondidaEm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fichaId != null) 'ficha_id': fichaId,
      if (itemFichaId != null) 'item_ficha_id': itemFichaId,
      if (exercicioId != null) 'exercicio_id': exercicioId,
      if (sessaoId != null) 'sessao_id': sessaoId,
      if (eventoId != null) 'evento_id': eventoId,
      if (tipo != null) 'tipo': tipo,
      if (regra != null) 'regra': regra,
      if (motivo != null) 'motivo': motivo,
      if (de != null) 'de': de,
      if (para != null) 'para': para,
      if (status != null) 'status': status,
      if (criadaEm != null) 'criada_em': criadaEm,
      if (respondidaEm != null) 'respondida_em': respondidaEm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SugestoesProgressaoCompanion copyWith({
    Value<String>? id,
    Value<String?>? fichaId,
    Value<String?>? itemFichaId,
    Value<String?>? exercicioId,
    Value<String?>? sessaoId,
    Value<String?>? eventoId,
    Value<TipoSugestao>? tipo,
    Value<String>? regra,
    Value<String>? motivo,
    Value<ValoresItem?>? de,
    Value<ValoresItem?>? para,
    Value<StatusSugestao>? status,
    Value<DateTime>? criadaEm,
    Value<DateTime?>? respondidaEm,
    Value<int>? rowid,
  }) {
    return SugestoesProgressaoCompanion(
      id: id ?? this.id,
      fichaId: fichaId ?? this.fichaId,
      itemFichaId: itemFichaId ?? this.itemFichaId,
      exercicioId: exercicioId ?? this.exercicioId,
      sessaoId: sessaoId ?? this.sessaoId,
      eventoId: eventoId ?? this.eventoId,
      tipo: tipo ?? this.tipo,
      regra: regra ?? this.regra,
      motivo: motivo ?? this.motivo,
      de: de ?? this.de,
      para: para ?? this.para,
      status: status ?? this.status,
      criadaEm: criadaEm ?? this.criadaEm,
      respondidaEm: respondidaEm ?? this.respondidaEm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fichaId.present) {
      map['ficha_id'] = Variable<String>(fichaId.value);
    }
    if (itemFichaId.present) {
      map['item_ficha_id'] = Variable<String>(itemFichaId.value);
    }
    if (exercicioId.present) {
      map['exercicio_id'] = Variable<String>(exercicioId.value);
    }
    if (sessaoId.present) {
      map['sessao_id'] = Variable<String>(sessaoId.value);
    }
    if (eventoId.present) {
      map['evento_id'] = Variable<String>(eventoId.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(
        $SugestoesProgressaoTable.$convertertipo.toSql(tipo.value),
      );
    }
    if (regra.present) {
      map['regra'] = Variable<String>(regra.value);
    }
    if (motivo.present) {
      map['motivo'] = Variable<String>(motivo.value);
    }
    if (de.present) {
      map['de'] = Variable<String>(
        $SugestoesProgressaoTable.$converterden.toSql(de.value),
      );
    }
    if (para.present) {
      map['para'] = Variable<String>(
        $SugestoesProgressaoTable.$converterparan.toSql(para.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $SugestoesProgressaoTable.$converterstatus.toSql(status.value),
      );
    }
    if (criadaEm.present) {
      map['criada_em'] = Variable<DateTime>(criadaEm.value);
    }
    if (respondidaEm.present) {
      map['respondida_em'] = Variable<DateTime>(respondidaEm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SugestoesProgressaoCompanion(')
          ..write('id: $id, ')
          ..write('fichaId: $fichaId, ')
          ..write('itemFichaId: $itemFichaId, ')
          ..write('exercicioId: $exercicioId, ')
          ..write('sessaoId: $sessaoId, ')
          ..write('eventoId: $eventoId, ')
          ..write('tipo: $tipo, ')
          ..write('regra: $regra, ')
          ..write('motivo: $motivo, ')
          ..write('de: $de, ')
          ..write('para: $para, ')
          ..write('status: $status, ')
          ..write('criadaEm: $criadaEm, ')
          ..write('respondidaEm: $respondidaEm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$SugestaoProgressaoInsertable implements Insertable<SugestaoProgressao> {
  SugestaoProgressao _object;
  _$SugestaoProgressaoInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return SugestoesProgressaoCompanion(
      id: Value(_object.id),
      fichaId: Value(_object.fichaId),
      itemFichaId: Value(_object.itemFichaId),
      exercicioId: Value(_object.exercicioId),
      sessaoId: Value(_object.sessaoId),
      eventoId: Value(_object.eventoId),
      tipo: Value(_object.tipo),
      regra: Value(_object.regra),
      motivo: Value(_object.motivo),
      de: Value(_object.de),
      para: Value(_object.para),
      status: Value(_object.status),
      criadaEm: Value(_object.criadaEm),
      respondidaEm: Value(_object.respondidaEm),
    ).toColumns(false);
  }
}

extension SugestaoProgressaoToInsertable on SugestaoProgressao {
  _$SugestaoProgressaoInsertable toInsertable() {
    return _$SugestaoProgressaoInsertable(this);
  }
}

class $RegistrosDorTable extends RegistrosDor
    with TableInfo<$RegistrosDorTable, RegistroDor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RegistrosDorTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exercicioIdMeta = const VerificationMeta(
    'exercicioId',
  );
  @override
  late final GeneratedColumn<String> exercicioId = GeneratedColumn<String>(
    'exercicio_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exercicios (id)',
    ),
  );
  static const VerificationMeta _regiaoMeta = const VerificationMeta('regiao');
  @override
  late final GeneratedColumn<String> regiao = GeneratedColumn<String>(
    'regiao',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intensidadeMeta = const VerificationMeta(
    'intensidade',
  );
  @override
  late final GeneratedColumn<int> intensidade = GeneratedColumn<int>(
    'intensidade',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    exercicioId,
    regiao,
    intensidade,
    data,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'registros_dor';
  @override
  VerificationContext validateIntegrity(
    Insertable<RegistroDor> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('exercicio_id')) {
      context.handle(
        _exercicioIdMeta,
        exercicioId.isAcceptableOrUnknown(
          data['exercicio_id']!,
          _exercicioIdMeta,
        ),
      );
    }
    if (data.containsKey('regiao')) {
      context.handle(
        _regiaoMeta,
        regiao.isAcceptableOrUnknown(data['regiao']!, _regiaoMeta),
      );
    } else if (isInserting) {
      context.missing(_regiaoMeta);
    }
    if (data.containsKey('intensidade')) {
      context.handle(
        _intensidadeMeta,
        intensidade.isAcceptableOrUnknown(
          data['intensidade']!,
          _intensidadeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_intensidadeMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RegistroDor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RegistroDor(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      exercicioId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercicio_id'],
      ),
      regiao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}regiao'],
      )!,
      intensidade: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intensidade'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $RegistrosDorTable createAlias(String alias) {
    return $RegistrosDorTable(attachedDatabase, alias);
  }
}

class RegistrosDorCompanion extends UpdateCompanion<RegistroDor> {
  final Value<String> id;
  final Value<String?> exercicioId;
  final Value<String> regiao;
  final Value<int> intensidade;
  final Value<DateTime> data;
  final Value<String?> observacao;
  final Value<int> rowid;
  const RegistrosDorCompanion({
    this.id = const Value.absent(),
    this.exercicioId = const Value.absent(),
    this.regiao = const Value.absent(),
    this.intensidade = const Value.absent(),
    this.data = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RegistrosDorCompanion.insert({
    required String id,
    this.exercicioId = const Value.absent(),
    required String regiao,
    required int intensidade,
    required DateTime data,
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       regiao = Value(regiao),
       intensidade = Value(intensidade),
       data = Value(data);
  static Insertable<RegistroDor> custom({
    Expression<String>? id,
    Expression<String>? exercicioId,
    Expression<String>? regiao,
    Expression<int>? intensidade,
    Expression<DateTime>? data,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (exercicioId != null) 'exercicio_id': exercicioId,
      if (regiao != null) 'regiao': regiao,
      if (intensidade != null) 'intensidade': intensidade,
      if (data != null) 'data': data,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RegistrosDorCompanion copyWith({
    Value<String>? id,
    Value<String?>? exercicioId,
    Value<String>? regiao,
    Value<int>? intensidade,
    Value<DateTime>? data,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return RegistrosDorCompanion(
      id: id ?? this.id,
      exercicioId: exercicioId ?? this.exercicioId,
      regiao: regiao ?? this.regiao,
      intensidade: intensidade ?? this.intensidade,
      data: data ?? this.data,
      observacao: observacao ?? this.observacao,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (exercicioId.present) {
      map['exercicio_id'] = Variable<String>(exercicioId.value);
    }
    if (regiao.present) {
      map['regiao'] = Variable<String>(regiao.value);
    }
    if (intensidade.present) {
      map['intensidade'] = Variable<int>(intensidade.value);
    }
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RegistrosDorCompanion(')
          ..write('id: $id, ')
          ..write('exercicioId: $exercicioId, ')
          ..write('regiao: $regiao, ')
          ..write('intensidade: $intensidade, ')
          ..write('data: $data, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$RegistroDorInsertable implements Insertable<RegistroDor> {
  RegistroDor _object;
  _$RegistroDorInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return RegistrosDorCompanion(
      id: Value(_object.id),
      exercicioId: Value(_object.exercicioId),
      regiao: Value(_object.regiao),
      intensidade: Value(_object.intensidade),
      data: Value(_object.data),
      observacao: Value(_object.observacao),
    ).toColumns(false);
  }
}

extension RegistroDorToInsertable on RegistroDor {
  _$RegistroDorInsertable toInsertable() {
    return _$RegistroDorInsertable(this);
  }
}

class $PerfisTable extends Perfis with TableInfo<$PerfisTable, Perfi> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PerfisTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PerfilKendoca, String> dados =
      GeneratedColumn<String>(
        'dados',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PerfilKendoca>($PerfisTable.$converterdados);
  @override
  List<GeneratedColumn> get $columns => [id, dados];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'perfis';
  @override
  VerificationContext validateIntegrity(
    Insertable<Perfi> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Perfi map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Perfi(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dados: $PerfisTable.$converterdados.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}dados'],
        )!,
      ),
    );
  }

  @override
  $PerfisTable createAlias(String alias) {
    return $PerfisTable(attachedDatabase, alias);
  }

  static TypeConverter<PerfilKendoca, String> $converterdados =
      const PerfilConverter();
}

class Perfi extends DataClass implements Insertable<Perfi> {
  final int id;
  final PerfilKendoca dados;
  const Perfi({required this.id, required this.dados});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['dados'] = Variable<String>(
        $PerfisTable.$converterdados.toSql(dados),
      );
    }
    return map;
  }

  PerfisCompanion toCompanion(bool nullToAbsent) {
    return PerfisCompanion(id: Value(id), dados: Value(dados));
  }

  factory Perfi.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Perfi(
      id: serializer.fromJson<int>(json['id']),
      dados: serializer.fromJson<PerfilKendoca>(json['dados']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dados': serializer.toJson<PerfilKendoca>(dados),
    };
  }

  Perfi copyWith({int? id, PerfilKendoca? dados}) =>
      Perfi(id: id ?? this.id, dados: dados ?? this.dados);
  Perfi copyWithCompanion(PerfisCompanion data) {
    return Perfi(
      id: data.id.present ? data.id.value : this.id,
      dados: data.dados.present ? data.dados.value : this.dados,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Perfi(')
          ..write('id: $id, ')
          ..write('dados: $dados')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dados);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Perfi && other.id == this.id && other.dados == this.dados);
}

class PerfisCompanion extends UpdateCompanion<Perfi> {
  final Value<int> id;
  final Value<PerfilKendoca> dados;
  const PerfisCompanion({
    this.id = const Value.absent(),
    this.dados = const Value.absent(),
  });
  PerfisCompanion.insert({
    this.id = const Value.absent(),
    required PerfilKendoca dados,
  }) : dados = Value(dados);
  static Insertable<Perfi> custom({
    Expression<int>? id,
    Expression<String>? dados,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dados != null) 'dados': dados,
    });
  }

  PerfisCompanion copyWith({Value<int>? id, Value<PerfilKendoca>? dados}) {
    return PerfisCompanion(id: id ?? this.id, dados: dados ?? this.dados);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dados.present) {
      map['dados'] = Variable<String>(
        $PerfisTable.$converterdados.toSql(dados.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PerfisCompanion(')
          ..write('id: $id, ')
          ..write('dados: $dados')
          ..write(')'))
        .toString();
  }
}

class $EventosKendoTable extends EventosKendo
    with TableInfo<$EventosKendoTable, EventoKendo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventosKendoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TipoEventoKendo, String> tipo =
      GeneratedColumn<String>(
        'tipo',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TipoEventoKendo>($EventosKendoTable.$convertertipo);
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<IntensidadeKendo, String>
  intensidade = GeneratedColumn<String>(
    'intensidade',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<IntensidadeKendo>($EventosKendoTable.$converterintensidade);
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tipo,
    data,
    intensidade,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'eventos_kendo';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventoKendo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EventoKendo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventoKendo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tipo: $EventosKendoTable.$convertertipo.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tipo'],
        )!,
      ),
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      intensidade: $EventosKendoTable.$converterintensidade.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}intensidade'],
        )!,
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $EventosKendoTable createAlias(String alias) {
    return $EventosKendoTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TipoEventoKendo, String, String> $convertertipo =
      const EnumNameConverter<TipoEventoKendo>(TipoEventoKendo.values);
  static JsonTypeConverter2<IntensidadeKendo, String, String>
  $converterintensidade = const EnumNameConverter<IntensidadeKendo>(
    IntensidadeKendo.values,
  );
}

class EventosKendoCompanion extends UpdateCompanion<EventoKendo> {
  final Value<String> id;
  final Value<TipoEventoKendo> tipo;
  final Value<DateTime> data;
  final Value<IntensidadeKendo> intensidade;
  final Value<String?> observacao;
  final Value<int> rowid;
  const EventosKendoCompanion({
    this.id = const Value.absent(),
    this.tipo = const Value.absent(),
    this.data = const Value.absent(),
    this.intensidade = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventosKendoCompanion.insert({
    required String id,
    required TipoEventoKendo tipo,
    required DateTime data,
    required IntensidadeKendo intensidade,
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       data = Value(data),
       intensidade = Value(intensidade);
  static Insertable<EventoKendo> custom({
    Expression<String>? id,
    Expression<String>? tipo,
    Expression<DateTime>? data,
    Expression<String>? intensidade,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tipo != null) 'tipo': tipo,
      if (data != null) 'data': data,
      if (intensidade != null) 'intensidade': intensidade,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventosKendoCompanion copyWith({
    Value<String>? id,
    Value<TipoEventoKendo>? tipo,
    Value<DateTime>? data,
    Value<IntensidadeKendo>? intensidade,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return EventosKendoCompanion(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      data: data ?? this.data,
      intensidade: intensidade ?? this.intensidade,
      observacao: observacao ?? this.observacao,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(
        $EventosKendoTable.$convertertipo.toSql(tipo.value),
      );
    }
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (intensidade.present) {
      map['intensidade'] = Variable<String>(
        $EventosKendoTable.$converterintensidade.toSql(intensidade.value),
      );
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventosKendoCompanion(')
          ..write('id: $id, ')
          ..write('tipo: $tipo, ')
          ..write('data: $data, ')
          ..write('intensidade: $intensidade, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$EventoKendoInsertable implements Insertable<EventoKendo> {
  EventoKendo _object;
  _$EventoKendoInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return EventosKendoCompanion(
      id: Value(_object.id),
      tipo: Value(_object.tipo),
      data: Value(_object.data),
      intensidade: Value(_object.intensidade),
      observacao: Value(_object.observacao),
    ).toColumns(false);
  }
}

extension EventoKendoToInsertable on EventoKendo {
  _$EventoKendoInsertable toInsertable() {
    return _$EventoKendoInsertable(this);
  }
}

class $PresencasKeikoTable extends PresencasKeiko
    with TableInfo<$PresencasKeikoTable, PresencaKeiko> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PresencasKeikoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _foiMeta = const VerificationMeta('foi');
  @override
  late final GeneratedColumn<bool> foi = GeneratedColumn<bool>(
    'foi',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("foi" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Set<ModalidadeKendo>, String>
  modalidades =
      GeneratedColumn<String>(
        'modalidades',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<Set<ModalidadeKendo>>(
        $PresencasKeikoTable.$convertermodalidades,
      );
  @override
  List<GeneratedColumn> get $columns => [data, foi, modalidades];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'presencas_keiko';
  @override
  VerificationContext validateIntegrity(
    Insertable<PresencaKeiko> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('foi')) {
      context.handle(
        _foiMeta,
        foi.isAcceptableOrUnknown(data['foi']!, _foiMeta),
      );
    } else if (isInserting) {
      context.missing(_foiMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {data};
  @override
  PresencaKeiko map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PresencaKeiko(
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      foi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}foi'],
      )!,
      modalidades: $PresencasKeikoTable.$convertermodalidades.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}modalidades'],
        )!,
      ),
    );
  }

  @override
  $PresencasKeikoTable createAlias(String alias) {
    return $PresencasKeikoTable(attachedDatabase, alias);
  }

  static TypeConverter<Set<ModalidadeKendo>, String> $convertermodalidades =
      const ModalidadesConverter();
}

class PresencasKeikoCompanion extends UpdateCompanion<PresencaKeiko> {
  final Value<DateTime> data;
  final Value<bool> foi;
  final Value<Set<ModalidadeKendo>> modalidades;
  final Value<int> rowid;
  const PresencasKeikoCompanion({
    this.data = const Value.absent(),
    this.foi = const Value.absent(),
    this.modalidades = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PresencasKeikoCompanion.insert({
    required DateTime data,
    required bool foi,
    this.modalidades = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : data = Value(data),
       foi = Value(foi);
  static Insertable<PresencaKeiko> custom({
    Expression<DateTime>? data,
    Expression<bool>? foi,
    Expression<String>? modalidades,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (data != null) 'data': data,
      if (foi != null) 'foi': foi,
      if (modalidades != null) 'modalidades': modalidades,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PresencasKeikoCompanion copyWith({
    Value<DateTime>? data,
    Value<bool>? foi,
    Value<Set<ModalidadeKendo>>? modalidades,
    Value<int>? rowid,
  }) {
    return PresencasKeikoCompanion(
      data: data ?? this.data,
      foi: foi ?? this.foi,
      modalidades: modalidades ?? this.modalidades,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (foi.present) {
      map['foi'] = Variable<bool>(foi.value);
    }
    if (modalidades.present) {
      map['modalidades'] = Variable<String>(
        $PresencasKeikoTable.$convertermodalidades.toSql(modalidades.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PresencasKeikoCompanion(')
          ..write('data: $data, ')
          ..write('foi: $foi, ')
          ..write('modalidades: $modalidades, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$PresencaKeikoInsertable implements Insertable<PresencaKeiko> {
  PresencaKeiko _object;
  _$PresencaKeikoInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return PresencasKeikoCompanion(
      data: Value(_object.data),
      foi: Value(_object.foi),
      modalidades: Value(_object.modalidades),
    ).toColumns(false);
  }
}

extension PresencaKeikoToInsertable on PresencaKeiko {
  _$PresencaKeikoInsertable toInsertable() {
    return _$PresencaKeikoInsertable(this);
  }
}

class $TestesDesempenhoTable extends TestesDesempenho
    with TableInfo<$TestesDesempenhoTable, TesteDesempenho> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TestesDesempenhoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TipoTeste, String> tipo =
      GeneratedColumn<String>(
        'tipo',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TipoTeste>($TestesDesempenhoTable.$convertertipo);
  static const VerificationMeta _valorMeta = const VerificationMeta('valor');
  @override
  late final GeneratedColumn<double> valor = GeneratedColumn<double>(
    'valor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, tipo, valor, data, observacao];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'testes_desempenho';
  @override
  VerificationContext validateIntegrity(
    Insertable<TesteDesempenho> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('valor')) {
      context.handle(
        _valorMeta,
        valor.isAcceptableOrUnknown(data['valor']!, _valorMeta),
      );
    } else if (isInserting) {
      context.missing(_valorMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TesteDesempenho map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TesteDesempenho(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tipo: $TestesDesempenhoTable.$convertertipo.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tipo'],
        )!,
      ),
      valor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}valor'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $TestesDesempenhoTable createAlias(String alias) {
    return $TestesDesempenhoTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TipoTeste, String, String> $convertertipo =
      const EnumNameConverter<TipoTeste>(TipoTeste.values);
}

class TestesDesempenhoCompanion extends UpdateCompanion<TesteDesempenho> {
  final Value<String> id;
  final Value<TipoTeste> tipo;
  final Value<double> valor;
  final Value<DateTime> data;
  final Value<String?> observacao;
  final Value<int> rowid;
  const TestesDesempenhoCompanion({
    this.id = const Value.absent(),
    this.tipo = const Value.absent(),
    this.valor = const Value.absent(),
    this.data = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TestesDesempenhoCompanion.insert({
    required String id,
    required TipoTeste tipo,
    required double valor,
    required DateTime data,
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       valor = Value(valor),
       data = Value(data);
  static Insertable<TesteDesempenho> custom({
    Expression<String>? id,
    Expression<String>? tipo,
    Expression<double>? valor,
    Expression<DateTime>? data,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tipo != null) 'tipo': tipo,
      if (valor != null) 'valor': valor,
      if (data != null) 'data': data,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TestesDesempenhoCompanion copyWith({
    Value<String>? id,
    Value<TipoTeste>? tipo,
    Value<double>? valor,
    Value<DateTime>? data,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return TestesDesempenhoCompanion(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      observacao: observacao ?? this.observacao,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(
        $TestesDesempenhoTable.$convertertipo.toSql(tipo.value),
      );
    }
    if (valor.present) {
      map['valor'] = Variable<double>(valor.value);
    }
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TestesDesempenhoCompanion(')
          ..write('id: $id, ')
          ..write('tipo: $tipo, ')
          ..write('valor: $valor, ')
          ..write('data: $data, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$TesteDesempenhoInsertable implements Insertable<TesteDesempenho> {
  TesteDesempenho _object;
  _$TesteDesempenhoInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return TestesDesempenhoCompanion(
      id: Value(_object.id),
      tipo: Value(_object.tipo),
      valor: Value(_object.valor),
      data: Value(_object.data),
      observacao: Value(_object.observacao),
    ).toColumns(false);
  }
}

extension TesteDesempenhoToInsertable on TesteDesempenho {
  _$TesteDesempenhoInsertable toInsertable() {
    return _$TesteDesempenhoInsertable(this);
  }
}

class $ResumosFcTable extends ResumosFc
    with TableInfo<$ResumosFcTable, ResumoFc> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ResumosFcTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessaoIdMeta = const VerificationMeta(
    'sessaoId',
  );
  @override
  late final GeneratedColumn<String> sessaoId = GeneratedColumn<String>(
    'sessao_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessoes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _inicioMeta = const VerificationMeta('inicio');
  @override
  late final GeneratedColumn<DateTime> inicio = GeneratedColumn<DateTime>(
    'inicio',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fimMeta = const VerificationMeta('fim');
  @override
  late final GeneratedColumn<DateTime> fim = GeneratedColumn<DateTime>(
    'fim',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fcMediaMeta = const VerificationMeta(
    'fcMedia',
  );
  @override
  late final GeneratedColumn<int> fcMedia = GeneratedColumn<int>(
    'fc_media',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fcMaximaMeta = const VerificationMeta(
    'fcMaxima',
  );
  @override
  late final GeneratedColumn<int> fcMaxima = GeneratedColumn<int>(
    'fc_maxima',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fcReferenciaMeta = const VerificationMeta(
    'fcReferencia',
  );
  @override
  late final GeneratedColumn<int> fcReferencia = GeneratedColumn<int>(
    'fc_referencia',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<int>, String>
  segundosPorZona = GeneratedColumn<String>(
    'segundos_por_zona',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<List<int>>($ResumosFcTable.$convertersegundosPorZona);
  static const VerificationMeta _caloriasAtivasMeta = const VerificationMeta(
    'caloriasAtivas',
  );
  @override
  late final GeneratedColumn<double> caloriasAtivas = GeneratedColumn<double>(
    'calorias_ativas',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amostrasMeta = const VerificationMeta(
    'amostras',
  );
  @override
  late final GeneratedColumn<int> amostras = GeneratedColumn<int>(
    'amostras',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fonteMeta = const VerificationMeta('fonte');
  @override
  late final GeneratedColumn<String> fonte = GeneratedColumn<String>(
    'fonte',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lidoEmMeta = const VerificationMeta('lidoEm');
  @override
  late final GeneratedColumn<DateTime> lidoEm = GeneratedColumn<DateTime>(
    'lido_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessaoId,
    inicio,
    fim,
    fcMedia,
    fcMaxima,
    fcReferencia,
    segundosPorZona,
    caloriasAtivas,
    amostras,
    fonte,
    lidoEm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'resumos_fc';
  @override
  VerificationContext validateIntegrity(
    Insertable<ResumoFc> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sessao_id')) {
      context.handle(
        _sessaoIdMeta,
        sessaoId.isAcceptableOrUnknown(data['sessao_id']!, _sessaoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessaoIdMeta);
    }
    if (data.containsKey('inicio')) {
      context.handle(
        _inicioMeta,
        inicio.isAcceptableOrUnknown(data['inicio']!, _inicioMeta),
      );
    } else if (isInserting) {
      context.missing(_inicioMeta);
    }
    if (data.containsKey('fim')) {
      context.handle(
        _fimMeta,
        fim.isAcceptableOrUnknown(data['fim']!, _fimMeta),
      );
    } else if (isInserting) {
      context.missing(_fimMeta);
    }
    if (data.containsKey('fc_media')) {
      context.handle(
        _fcMediaMeta,
        fcMedia.isAcceptableOrUnknown(data['fc_media']!, _fcMediaMeta),
      );
    } else if (isInserting) {
      context.missing(_fcMediaMeta);
    }
    if (data.containsKey('fc_maxima')) {
      context.handle(
        _fcMaximaMeta,
        fcMaxima.isAcceptableOrUnknown(data['fc_maxima']!, _fcMaximaMeta),
      );
    } else if (isInserting) {
      context.missing(_fcMaximaMeta);
    }
    if (data.containsKey('fc_referencia')) {
      context.handle(
        _fcReferenciaMeta,
        fcReferencia.isAcceptableOrUnknown(
          data['fc_referencia']!,
          _fcReferenciaMeta,
        ),
      );
    }
    if (data.containsKey('calorias_ativas')) {
      context.handle(
        _caloriasAtivasMeta,
        caloriasAtivas.isAcceptableOrUnknown(
          data['calorias_ativas']!,
          _caloriasAtivasMeta,
        ),
      );
    }
    if (data.containsKey('amostras')) {
      context.handle(
        _amostrasMeta,
        amostras.isAcceptableOrUnknown(data['amostras']!, _amostrasMeta),
      );
    } else if (isInserting) {
      context.missing(_amostrasMeta);
    }
    if (data.containsKey('fonte')) {
      context.handle(
        _fonteMeta,
        fonte.isAcceptableOrUnknown(data['fonte']!, _fonteMeta),
      );
    } else if (isInserting) {
      context.missing(_fonteMeta);
    }
    if (data.containsKey('lido_em')) {
      context.handle(
        _lidoEmMeta,
        lidoEm.isAcceptableOrUnknown(data['lido_em']!, _lidoEmMeta),
      );
    } else if (isInserting) {
      context.missing(_lidoEmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessaoId};
  @override
  ResumoFc map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ResumoFc(
      sessaoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sessao_id'],
      )!,
      inicio: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}inicio'],
      )!,
      fim: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fim'],
      )!,
      fcMedia: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fc_media'],
      )!,
      fcMaxima: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fc_maxima'],
      )!,
      fcReferencia: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fc_referencia'],
      ),
      segundosPorZona: $ResumosFcTable.$convertersegundosPorZona.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}segundos_por_zona'],
        )!,
      ),
      caloriasAtivas: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}calorias_ativas'],
      ),
      amostras: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amostras'],
      )!,
      fonte: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fonte'],
      )!,
      lidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}lido_em'],
      )!,
    );
  }

  @override
  $ResumosFcTable createAlias(String alias) {
    return $ResumosFcTable(attachedDatabase, alias);
  }

  static TypeConverter<List<int>, String> $convertersegundosPorZona =
      const InteirosConverter();
}

class ResumosFcCompanion extends UpdateCompanion<ResumoFc> {
  final Value<String> sessaoId;
  final Value<DateTime> inicio;
  final Value<DateTime> fim;
  final Value<int> fcMedia;
  final Value<int> fcMaxima;
  final Value<int?> fcReferencia;
  final Value<List<int>> segundosPorZona;
  final Value<double?> caloriasAtivas;
  final Value<int> amostras;
  final Value<String> fonte;
  final Value<DateTime> lidoEm;
  final Value<int> rowid;
  const ResumosFcCompanion({
    this.sessaoId = const Value.absent(),
    this.inicio = const Value.absent(),
    this.fim = const Value.absent(),
    this.fcMedia = const Value.absent(),
    this.fcMaxima = const Value.absent(),
    this.fcReferencia = const Value.absent(),
    this.segundosPorZona = const Value.absent(),
    this.caloriasAtivas = const Value.absent(),
    this.amostras = const Value.absent(),
    this.fonte = const Value.absent(),
    this.lidoEm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ResumosFcCompanion.insert({
    required String sessaoId,
    required DateTime inicio,
    required DateTime fim,
    required int fcMedia,
    required int fcMaxima,
    this.fcReferencia = const Value.absent(),
    required List<int> segundosPorZona,
    this.caloriasAtivas = const Value.absent(),
    required int amostras,
    required String fonte,
    required DateTime lidoEm,
    this.rowid = const Value.absent(),
  }) : sessaoId = Value(sessaoId),
       inicio = Value(inicio),
       fim = Value(fim),
       fcMedia = Value(fcMedia),
       fcMaxima = Value(fcMaxima),
       segundosPorZona = Value(segundosPorZona),
       amostras = Value(amostras),
       fonte = Value(fonte),
       lidoEm = Value(lidoEm);
  static Insertable<ResumoFc> custom({
    Expression<String>? sessaoId,
    Expression<DateTime>? inicio,
    Expression<DateTime>? fim,
    Expression<int>? fcMedia,
    Expression<int>? fcMaxima,
    Expression<int>? fcReferencia,
    Expression<String>? segundosPorZona,
    Expression<double>? caloriasAtivas,
    Expression<int>? amostras,
    Expression<String>? fonte,
    Expression<DateTime>? lidoEm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessaoId != null) 'sessao_id': sessaoId,
      if (inicio != null) 'inicio': inicio,
      if (fim != null) 'fim': fim,
      if (fcMedia != null) 'fc_media': fcMedia,
      if (fcMaxima != null) 'fc_maxima': fcMaxima,
      if (fcReferencia != null) 'fc_referencia': fcReferencia,
      if (segundosPorZona != null) 'segundos_por_zona': segundosPorZona,
      if (caloriasAtivas != null) 'calorias_ativas': caloriasAtivas,
      if (amostras != null) 'amostras': amostras,
      if (fonte != null) 'fonte': fonte,
      if (lidoEm != null) 'lido_em': lidoEm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ResumosFcCompanion copyWith({
    Value<String>? sessaoId,
    Value<DateTime>? inicio,
    Value<DateTime>? fim,
    Value<int>? fcMedia,
    Value<int>? fcMaxima,
    Value<int?>? fcReferencia,
    Value<List<int>>? segundosPorZona,
    Value<double?>? caloriasAtivas,
    Value<int>? amostras,
    Value<String>? fonte,
    Value<DateTime>? lidoEm,
    Value<int>? rowid,
  }) {
    return ResumosFcCompanion(
      sessaoId: sessaoId ?? this.sessaoId,
      inicio: inicio ?? this.inicio,
      fim: fim ?? this.fim,
      fcMedia: fcMedia ?? this.fcMedia,
      fcMaxima: fcMaxima ?? this.fcMaxima,
      fcReferencia: fcReferencia ?? this.fcReferencia,
      segundosPorZona: segundosPorZona ?? this.segundosPorZona,
      caloriasAtivas: caloriasAtivas ?? this.caloriasAtivas,
      amostras: amostras ?? this.amostras,
      fonte: fonte ?? this.fonte,
      lidoEm: lidoEm ?? this.lidoEm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessaoId.present) {
      map['sessao_id'] = Variable<String>(sessaoId.value);
    }
    if (inicio.present) {
      map['inicio'] = Variable<DateTime>(inicio.value);
    }
    if (fim.present) {
      map['fim'] = Variable<DateTime>(fim.value);
    }
    if (fcMedia.present) {
      map['fc_media'] = Variable<int>(fcMedia.value);
    }
    if (fcMaxima.present) {
      map['fc_maxima'] = Variable<int>(fcMaxima.value);
    }
    if (fcReferencia.present) {
      map['fc_referencia'] = Variable<int>(fcReferencia.value);
    }
    if (segundosPorZona.present) {
      map['segundos_por_zona'] = Variable<String>(
        $ResumosFcTable.$convertersegundosPorZona.toSql(segundosPorZona.value),
      );
    }
    if (caloriasAtivas.present) {
      map['calorias_ativas'] = Variable<double>(caloriasAtivas.value);
    }
    if (amostras.present) {
      map['amostras'] = Variable<int>(amostras.value);
    }
    if (fonte.present) {
      map['fonte'] = Variable<String>(fonte.value);
    }
    if (lidoEm.present) {
      map['lido_em'] = Variable<DateTime>(lidoEm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ResumosFcCompanion(')
          ..write('sessaoId: $sessaoId, ')
          ..write('inicio: $inicio, ')
          ..write('fim: $fim, ')
          ..write('fcMedia: $fcMedia, ')
          ..write('fcMaxima: $fcMaxima, ')
          ..write('fcReferencia: $fcReferencia, ')
          ..write('segundosPorZona: $segundosPorZona, ')
          ..write('caloriasAtivas: $caloriasAtivas, ')
          ..write('amostras: $amostras, ')
          ..write('fonte: $fonte, ')
          ..write('lidoEm: $lidoEm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class _$ResumoFcInsertable implements Insertable<ResumoFc> {
  ResumoFc _object;
  _$ResumoFcInsertable(this._object);
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    return ResumosFcCompanion(
      sessaoId: Value(_object.sessaoId),
      inicio: Value(_object.inicio),
      fim: Value(_object.fim),
      fcMedia: Value(_object.fcMedia),
      fcMaxima: Value(_object.fcMaxima),
      fcReferencia: Value(_object.fcReferencia),
      segundosPorZona: Value(_object.segundosPorZona),
      caloriasAtivas: Value(_object.caloriasAtivas),
      amostras: Value(_object.amostras),
      fonte: Value(_object.fonte),
      lidoEm: Value(_object.lidoEm),
    ).toColumns(false);
  }
}

extension ResumoFcToInsertable on ResumoFc {
  _$ResumoFcInsertable toInsertable() {
    return _$ResumoFcInsertable(this);
  }
}

abstract class _$BancoTreino extends GeneratedDatabase {
  _$BancoTreino(QueryExecutor e) : super(e);
  $BancoTreinoManager get managers => $BancoTreinoManager(this);
  late final $ExerciciosTable exercicios = $ExerciciosTable(this);
  late final $FichasTable fichas = $FichasTable(this);
  late final $ItensFichaTable itensFicha = $ItensFichaTable(this);
  late final $SessoesTable sessoes = $SessoesTable(this);
  late final $RegistrosSerieTable registrosSerie = $RegistrosSerieTable(this);
  late final $SugestoesProgressaoTable sugestoesProgressao =
      $SugestoesProgressaoTable(this);
  late final $RegistrosDorTable registrosDor = $RegistrosDorTable(this);
  late final $PerfisTable perfis = $PerfisTable(this);
  late final $EventosKendoTable eventosKendo = $EventosKendoTable(this);
  late final $PresencasKeikoTable presencasKeiko = $PresencasKeikoTable(this);
  late final $TestesDesempenhoTable testesDesempenho = $TestesDesempenhoTable(
    this,
  );
  late final $ResumosFcTable resumosFc = $ResumosFcTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    exercicios,
    fichas,
    itensFicha,
    sessoes,
    registrosSerie,
    sugestoesProgressao,
    registrosDor,
    perfis,
    eventosKendo,
    presencasKeiko,
    testesDesempenho,
    resumosFc,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'fichas',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('itens_ficha', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessoes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('registros_serie', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessoes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('resumos_fc', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ExerciciosTableCreateCompanionBuilder = ExerciciosCompanion Function({
  required String id,
  required String nome,
  required CategoriaExercicio categoria,
  required TipoMedida tipoMedida,
  Value<bool> unilateral,
  Value<String> equipamento,
  Value<String> instrucoes,
  Value<List<FocoKendo>> focos,
  Value<List<String>> sinonimos,
  Value<bool> personalizado,
  Value<bool> arquivado,
  Value<int> rowid,
});
typedef $$ExerciciosTableUpdateCompanionBuilder = ExerciciosCompanion Function({
  Value<String> id,
  Value<String> nome,
  Value<CategoriaExercicio> categoria,
  Value<TipoMedida> tipoMedida,
  Value<bool> unilateral,
  Value<String> equipamento,
  Value<String> instrucoes,
  Value<List<FocoKendo>> focos,
  Value<List<String>> sinonimos,
  Value<bool> personalizado,
  Value<bool> arquivado,
  Value<int> rowid,
});

final class $$ExerciciosTableReferences
    extends BaseReferences<_$BancoTreino, $ExerciciosTable, Exercicio> {
  $$ExerciciosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ItensFichaTable, List<ItemFicha>>
  _itensFichaRefsTable(_$BancoTreino db) => MultiTypedResultKey.fromTable(
    db.itensFicha,
    aliasName: 'exercicios__id__itens_ficha__exercicio_id',
  );

  $$ItensFichaTableProcessedTableManager get itensFichaRefs {
    final manager = $$ItensFichaTableTableManager(
      $_db,
      $_db.itensFicha,
    ).filter((f) => f.exercicioId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itensFichaRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RegistrosSerieTable, List<RegistroSerie>>
  _registrosSerieRefsTable(_$BancoTreino db) => MultiTypedResultKey.fromTable(
    db.registrosSerie,
    aliasName: 'exercicios__id__registros_serie__exercicio_id',
  );

  $$RegistrosSerieTableProcessedTableManager get registrosSerieRefs {
    final manager = $$RegistrosSerieTableTableManager(
      $_db,
      $_db.registrosSerie,
    ).filter((f) => f.exercicioId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_registrosSerieRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RegistrosDorTable, List<RegistroDor>>
  _registrosDorRefsTable(_$BancoTreino db) => MultiTypedResultKey.fromTable(
    db.registrosDor,
    aliasName: 'exercicios__id__registros_dor__exercicio_id',
  );

  $$RegistrosDorTableProcessedTableManager get registrosDorRefs {
    final manager = $$RegistrosDorTableTableManager(
      $_db,
      $_db.registrosDor,
    ).filter((f) => f.exercicioId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_registrosDorRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ExerciciosTableFilterComposer
    extends Composer<_$BancoTreino, $ExerciciosTable> {
  $$ExerciciosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CategoriaExercicio, CategoriaExercicio, String>
  get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<TipoMedida, TipoMedida, String>
  get tipoMedida => $composableBuilder(
    column: $table.tipoMedida,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get unilateral => $composableBuilder(
    column: $table.unilateral,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipamento => $composableBuilder(
    column: $table.equipamento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instrucoes => $composableBuilder(
    column: $table.instrucoes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<FocoKendo>, List<FocoKendo>, String>
  get focos => $composableBuilder(
    column: $table.focos,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get sinonimos => $composableBuilder(
    column: $table.sinonimos,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get personalizado => $composableBuilder(
    column: $table.personalizado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get arquivado => $composableBuilder(
    column: $table.arquivado,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> itensFichaRefs(
    Expression<bool> Function($$ItensFichaTableFilterComposer f) f,
  ) {
    final $$ItensFichaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itensFicha,
      getReferencedColumn: (t) => t.exercicioId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItensFichaTableFilterComposer(
            $db: $db,
            $table: $db.itensFicha,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> registrosSerieRefs(
    Expression<bool> Function($$RegistrosSerieTableFilterComposer f) f,
  ) {
    final $$RegistrosSerieTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.registrosSerie,
      getReferencedColumn: (t) => t.exercicioId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RegistrosSerieTableFilterComposer(
            $db: $db,
            $table: $db.registrosSerie,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> registrosDorRefs(
    Expression<bool> Function($$RegistrosDorTableFilterComposer f) f,
  ) {
    final $$RegistrosDorTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.registrosDor,
      getReferencedColumn: (t) => t.exercicioId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RegistrosDorTableFilterComposer(
            $db: $db,
            $table: $db.registrosDor,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExerciciosTableOrderingComposer
    extends Composer<_$BancoTreino, $ExerciciosTable> {
  $$ExerciciosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoMedida => $composableBuilder(
    column: $table.tipoMedida,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unilateral => $composableBuilder(
    column: $table.unilateral,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipamento => $composableBuilder(
    column: $table.equipamento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instrucoes => $composableBuilder(
    column: $table.instrucoes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get focos => $composableBuilder(
    column: $table.focos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sinonimos => $composableBuilder(
    column: $table.sinonimos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get personalizado => $composableBuilder(
    column: $table.personalizado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get arquivado => $composableBuilder(
    column: $table.arquivado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExerciciosTableAnnotationComposer
    extends Composer<_$BancoTreino, $ExerciciosTable> {
  $$ExerciciosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CategoriaExercicio, String> get categoria =>
      $composableBuilder(column: $table.categoria, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TipoMedida, String> get tipoMedida =>
      $composableBuilder(
        column: $table.tipoMedida,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get unilateral => $composableBuilder(
    column: $table.unilateral,
    builder: (column) => column,
  );

  GeneratedColumn<String> get equipamento => $composableBuilder(
    column: $table.equipamento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get instrucoes => $composableBuilder(
    column: $table.instrucoes,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<FocoKendo>, String> get focos =>
      $composableBuilder(column: $table.focos, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get sinonimos =>
      $composableBuilder(column: $table.sinonimos, builder: (column) => column);

  GeneratedColumn<bool> get personalizado => $composableBuilder(
    column: $table.personalizado,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get arquivado =>
      $composableBuilder(column: $table.arquivado, builder: (column) => column);

  Expression<T> itensFichaRefs<T extends Object>(
    Expression<T> Function($$ItensFichaTableAnnotationComposer a) f,
  ) {
    final $$ItensFichaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itensFicha,
      getReferencedColumn: (t) => t.exercicioId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItensFichaTableAnnotationComposer(
            $db: $db,
            $table: $db.itensFicha,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> registrosSerieRefs<T extends Object>(
    Expression<T> Function($$RegistrosSerieTableAnnotationComposer a) f,
  ) {
    final $$RegistrosSerieTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.registrosSerie,
      getReferencedColumn: (t) => t.exercicioId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RegistrosSerieTableAnnotationComposer(
            $db: $db,
            $table: $db.registrosSerie,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> registrosDorRefs<T extends Object>(
    Expression<T> Function($$RegistrosDorTableAnnotationComposer a) f,
  ) {
    final $$RegistrosDorTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.registrosDor,
      getReferencedColumn: (t) => t.exercicioId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RegistrosDorTableAnnotationComposer(
            $db: $db,
            $table: $db.registrosDor,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExerciciosTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $ExerciciosTable,
          Exercicio,
          $$ExerciciosTableFilterComposer,
          $$ExerciciosTableOrderingComposer,
          $$ExerciciosTableAnnotationComposer,
          $$ExerciciosTableCreateCompanionBuilder,
          $$ExerciciosTableUpdateCompanionBuilder,
          (Exercicio, $$ExerciciosTableReferences),
          Exercicio,
          PrefetchHooks Function({
            bool itensFichaRefs,
            bool registrosSerieRefs,
            bool registrosDorRefs,
          })
        > {
  $$ExerciciosTableTableManager(_$BancoTreino db, $ExerciciosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExerciciosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExerciciosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExerciciosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<CategoriaExercicio> categoria = const Value.absent(),
                Value<TipoMedida> tipoMedida = const Value.absent(),
                Value<bool> unilateral = const Value.absent(),
                Value<String> equipamento = const Value.absent(),
                Value<String> instrucoes = const Value.absent(),
                Value<List<FocoKendo>> focos = const Value.absent(),
                Value<List<String>> sinonimos = const Value.absent(),
                Value<bool> personalizado = const Value.absent(),
                Value<bool> arquivado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExerciciosCompanion(
                id: id,
                nome: nome,
                categoria: categoria,
                tipoMedida: tipoMedida,
                unilateral: unilateral,
                equipamento: equipamento,
                instrucoes: instrucoes,
                focos: focos,
                sinonimos: sinonimos,
                personalizado: personalizado,
                arquivado: arquivado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nome,
                required CategoriaExercicio categoria,
                required TipoMedida tipoMedida,
                Value<bool> unilateral = const Value.absent(),
                Value<String> equipamento = const Value.absent(),
                Value<String> instrucoes = const Value.absent(),
                Value<List<FocoKendo>> focos = const Value.absent(),
                Value<List<String>> sinonimos = const Value.absent(),
                Value<bool> personalizado = const Value.absent(),
                Value<bool> arquivado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExerciciosCompanion.insert(
                id: id,
                nome: nome,
                categoria: categoria,
                tipoMedida: tipoMedida,
                unilateral: unilateral,
                equipamento: equipamento,
                instrucoes: instrucoes,
                focos: focos,
                sinonimos: sinonimos,
                personalizado: personalizado,
                arquivado: arquivado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExerciciosTable, Exercicio>(table),
                  $$ExerciciosTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                itensFichaRefs = false,
                registrosSerieRefs = false,
                registrosDorRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (itensFichaRefs) db.itensFicha,
                    if (registrosSerieRefs) db.registrosSerie,
                    if (registrosDorRefs) db.registrosDor,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (itensFichaRefs)
                        await $_getPrefetchedDataByColumns<
                          Exercicio,
                          $ExerciciosTable,
                          ItemFicha,
                          $ItensFichaTable
                        >(
                          currentTable: table,
                          referencedTable: $$ExerciciosTableReferences
                              ._itensFichaRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExerciciosTableReferences(
                                db,
                                table,
                                p0,
                              ).itensFichaRefs,
                          currentColumn: 'id',
                          referencedColumn: 'exercicio_id',
                          typedResults: items,
                        ),
                      if (registrosSerieRefs)
                        await $_getPrefetchedDataByColumns<
                          Exercicio,
                          $ExerciciosTable,
                          RegistroSerie,
                          $RegistrosSerieTable
                        >(
                          currentTable: table,
                          referencedTable: $$ExerciciosTableReferences
                              ._registrosSerieRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExerciciosTableReferences(
                                db,
                                table,
                                p0,
                              ).registrosSerieRefs,
                          currentColumn: 'id',
                          referencedColumn: 'exercicio_id',
                          typedResults: items,
                        ),
                      if (registrosDorRefs)
                        await $_getPrefetchedDataByColumns<
                          Exercicio,
                          $ExerciciosTable,
                          RegistroDor,
                          $RegistrosDorTable
                        >(
                          currentTable: table,
                          referencedTable: $$ExerciciosTableReferences
                              ._registrosDorRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExerciciosTableReferences(
                                db,
                                table,
                                p0,
                              ).registrosDorRefs,
                          currentColumn: 'id',
                          referencedColumn: 'exercicio_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ExerciciosTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $ExerciciosTable,
      Exercicio,
      $$ExerciciosTableFilterComposer,
      $$ExerciciosTableOrderingComposer,
      $$ExerciciosTableAnnotationComposer,
      $$ExerciciosTableCreateCompanionBuilder,
      $$ExerciciosTableUpdateCompanionBuilder,
      (Exercicio, $$ExerciciosTableReferences),
      Exercicio,
      PrefetchHooks Function({
        bool itensFichaRefs,
        bool registrosSerieRefs,
        bool registrosDorRefs,
      })
    >;
typedef $$FichasTableCreateCompanionBuilder = FichasCompanion Function({
  required String id,
  required String nome,
  Value<FocoKendo?> foco,
  required OrigemFicha origem,
  Value<bool> arquivada,
  required DateTime criadaEm,
  Value<DateTime?> inicio,
  Value<DateTime?> fim,
  Value<Set<int>> diasSemana,
  Value<int> rowid,
});
typedef $$FichasTableUpdateCompanionBuilder = FichasCompanion Function({
  Value<String> id,
  Value<String> nome,
  Value<FocoKendo?> foco,
  Value<OrigemFicha> origem,
  Value<bool> arquivada,
  Value<DateTime> criadaEm,
  Value<DateTime?> inicio,
  Value<DateTime?> fim,
  Value<Set<int>> diasSemana,
  Value<int> rowid,
});

final class $$FichasTableReferences
    extends BaseReferences<_$BancoTreino, $FichasTable, FichaTreino> {
  $$FichasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ItensFichaTable, List<ItemFicha>>
  _itensFichaRefsTable(_$BancoTreino db) => MultiTypedResultKey.fromTable(
    db.itensFicha,
    aliasName: 'fichas__id__itens_ficha__ficha_id',
  );

  $$ItensFichaTableProcessedTableManager get itensFichaRefs {
    final manager = $$ItensFichaTableTableManager(
      $_db,
      $_db.itensFicha,
    ).filter((f) => f.fichaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itensFichaRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessoesTable, List<Sessao>> _sessoesRefsTable(
    _$BancoTreino db,
  ) => MultiTypedResultKey.fromTable(
    db.sessoes,
    aliasName: 'fichas__id__sessoes__ficha_id',
  );

  $$SessoesTableProcessedTableManager get sessoesRefs {
    final manager = $$SessoesTableTableManager(
      $_db,
      $_db.sessoes,
    ).filter((f) => f.fichaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessoesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FichasTableFilterComposer
    extends Composer<_$BancoTreino, $FichasTable> {
  $$FichasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FocoKendo?, FocoKendo, String> get foco =>
      $composableBuilder(
        column: $table.foco,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<OrigemFicha, OrigemFicha, String> get origem =>
      $composableBuilder(
        column: $table.origem,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get arquivada => $composableBuilder(
    column: $table.arquivada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get criadaEm => $composableBuilder(
    column: $table.criadaEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fim => $composableBuilder(
    column: $table.fim,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Set<int>, Set<int>, String> get diasSemana =>
      $composableBuilder(
        column: $table.diasSemana,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  Expression<bool> itensFichaRefs(
    Expression<bool> Function($$ItensFichaTableFilterComposer f) f,
  ) {
    final $$ItensFichaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itensFicha,
      getReferencedColumn: (t) => t.fichaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItensFichaTableFilterComposer(
            $db: $db,
            $table: $db.itensFicha,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessoesRefs(
    Expression<bool> Function($$SessoesTableFilterComposer f) f,
  ) {
    final $$SessoesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.fichaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableFilterComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FichasTableOrderingComposer
    extends Composer<_$BancoTreino, $FichasTable> {
  $$FichasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get foco => $composableBuilder(
    column: $table.foco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origem => $composableBuilder(
    column: $table.origem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get arquivada => $composableBuilder(
    column: $table.arquivada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get criadaEm => $composableBuilder(
    column: $table.criadaEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fim => $composableBuilder(
    column: $table.fim,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get diasSemana => $composableBuilder(
    column: $table.diasSemana,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FichasTableAnnotationComposer
    extends Composer<_$BancoTreino, $FichasTable> {
  $$FichasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FocoKendo?, String> get foco =>
      $composableBuilder(column: $table.foco, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OrigemFicha, String> get origem =>
      $composableBuilder(column: $table.origem, builder: (column) => column);

  GeneratedColumn<bool> get arquivada =>
      $composableBuilder(column: $table.arquivada, builder: (column) => column);

  GeneratedColumn<DateTime> get criadaEm =>
      $composableBuilder(column: $table.criadaEm, builder: (column) => column);

  GeneratedColumn<DateTime> get inicio =>
      $composableBuilder(column: $table.inicio, builder: (column) => column);

  GeneratedColumn<DateTime> get fim =>
      $composableBuilder(column: $table.fim, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Set<int>, String> get diasSemana =>
      $composableBuilder(
        column: $table.diasSemana,
        builder: (column) => column,
      );

  Expression<T> itensFichaRefs<T extends Object>(
    Expression<T> Function($$ItensFichaTableAnnotationComposer a) f,
  ) {
    final $$ItensFichaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itensFicha,
      getReferencedColumn: (t) => t.fichaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItensFichaTableAnnotationComposer(
            $db: $db,
            $table: $db.itensFicha,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessoesRefs<T extends Object>(
    Expression<T> Function($$SessoesTableAnnotationComposer a) f,
  ) {
    final $$SessoesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.fichaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FichasTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $FichasTable,
          FichaTreino,
          $$FichasTableFilterComposer,
          $$FichasTableOrderingComposer,
          $$FichasTableAnnotationComposer,
          $$FichasTableCreateCompanionBuilder,
          $$FichasTableUpdateCompanionBuilder,
          (FichaTreino, $$FichasTableReferences),
          FichaTreino,
          PrefetchHooks Function({bool itensFichaRefs, bool sessoesRefs})
        > {
  $$FichasTableTableManager(_$BancoTreino db, $FichasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FichasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FichasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FichasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<FocoKendo?> foco = const Value.absent(),
                Value<OrigemFicha> origem = const Value.absent(),
                Value<bool> arquivada = const Value.absent(),
                Value<DateTime> criadaEm = const Value.absent(),
                Value<DateTime?> inicio = const Value.absent(),
                Value<DateTime?> fim = const Value.absent(),
                Value<Set<int>> diasSemana = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FichasCompanion(
                id: id,
                nome: nome,
                foco: foco,
                origem: origem,
                arquivada: arquivada,
                criadaEm: criadaEm,
                inicio: inicio,
                fim: fim,
                diasSemana: diasSemana,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nome,
                Value<FocoKendo?> foco = const Value.absent(),
                required OrigemFicha origem,
                Value<bool> arquivada = const Value.absent(),
                required DateTime criadaEm,
                Value<DateTime?> inicio = const Value.absent(),
                Value<DateTime?> fim = const Value.absent(),
                Value<Set<int>> diasSemana = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FichasCompanion.insert(
                id: id,
                nome: nome,
                foco: foco,
                origem: origem,
                arquivada: arquivada,
                criadaEm: criadaEm,
                inicio: inicio,
                fim: fim,
                diasSemana: diasSemana,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FichasTable, FichaTreino>(table),
                  $$FichasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({itensFichaRefs = false, sessoesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (itensFichaRefs) db.itensFicha,
                    if (sessoesRefs) db.sessoes,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (itensFichaRefs)
                        await $_getPrefetchedDataByColumns<
                          FichaTreino,
                          $FichasTable,
                          ItemFicha,
                          $ItensFichaTable
                        >(
                          currentTable: table,
                          referencedTable: $$FichasTableReferences
                              ._itensFichaRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FichasTableReferences(
                                db,
                                table,
                                p0,
                              ).itensFichaRefs,
                          currentColumn: 'id',
                          referencedColumn: 'ficha_id',
                          typedResults: items,
                        ),
                      if (sessoesRefs)
                        await $_getPrefetchedDataByColumns<
                          FichaTreino,
                          $FichasTable,
                          Sessao,
                          $SessoesTable
                        >(
                          currentTable: table,
                          referencedTable: $$FichasTableReferences
                              ._sessoesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FichasTableReferences(
                                db,
                                table,
                                p0,
                              ).sessoesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'ficha_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$FichasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $FichasTable,
      FichaTreino,
      $$FichasTableFilterComposer,
      $$FichasTableOrderingComposer,
      $$FichasTableAnnotationComposer,
      $$FichasTableCreateCompanionBuilder,
      $$FichasTableUpdateCompanionBuilder,
      (FichaTreino, $$FichasTableReferences),
      FichaTreino,
      PrefetchHooks Function({bool itensFichaRefs, bool sessoesRefs})
    >;
typedef $$ItensFichaTableCreateCompanionBuilder = ItensFichaCompanion Function({
  required String id,
  required String fichaId,
  required String exercicioId,
  required int ordem,
  required ObjetivoItem objetivo,
  required int series,
  required int alvo,
  Value<int?> faixaMin,
  Value<int?> faixaMax,
  Value<double?> cargaKg,
  required int descansoS,
  Value<int?> grupo,
  Value<bool> cadaLado,
  Value<int> rowid,
});
typedef $$ItensFichaTableUpdateCompanionBuilder = ItensFichaCompanion Function({
  Value<String> id,
  Value<String> fichaId,
  Value<String> exercicioId,
  Value<int> ordem,
  Value<ObjetivoItem> objetivo,
  Value<int> series,
  Value<int> alvo,
  Value<int?> faixaMin,
  Value<int?> faixaMax,
  Value<double?> cargaKg,
  Value<int> descansoS,
  Value<int?> grupo,
  Value<bool> cadaLado,
  Value<int> rowid,
});

final class $$ItensFichaTableReferences
    extends BaseReferences<_$BancoTreino, $ItensFichaTable, ItemFicha> {
  $$ItensFichaTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FichasTable _fichaIdTable(_$BancoTreino db) =>
      db.fichas.createAlias('itens_ficha__ficha_id__fichas__id');

  $$FichasTableProcessedTableManager get fichaId {
    final $_column = $_itemColumn<String>('ficha_id')!;

    final manager = $$FichasTableTableManager(
      $_db,
      $_db.fichas,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fichaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ExerciciosTable _exercicioIdTable(_$BancoTreino db) =>
      db.exercicios.createAlias('itens_ficha__exercicio_id__exercicios__id');

  $$ExerciciosTableProcessedTableManager get exercicioId {
    final $_column = $_itemColumn<String>('exercicio_id')!;

    final manager = $$ExerciciosTableTableManager(
      $_db,
      $_db.exercicios,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exercicioIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ItensFichaTableFilterComposer
    extends Composer<_$BancoTreino, $ItensFichaTable> {
  $$ItensFichaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordem => $composableBuilder(
    column: $table.ordem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ObjetivoItem, ObjetivoItem, String>
  get objetivo => $composableBuilder(
    column: $table.objetivo,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get alvo => $composableBuilder(
    column: $table.alvo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get faixaMin => $composableBuilder(
    column: $table.faixaMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get faixaMax => $composableBuilder(
    column: $table.faixaMax,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cargaKg => $composableBuilder(
    column: $table.cargaKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get descansoS => $composableBuilder(
    column: $table.descansoS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grupo => $composableBuilder(
    column: $table.grupo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get cadaLado => $composableBuilder(
    column: $table.cadaLado,
    builder: (column) => ColumnFilters(column),
  );

  $$FichasTableFilterComposer get fichaId {
    final $$FichasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fichaId,
      referencedTable: $db.fichas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FichasTableFilterComposer(
            $db: $db,
            $table: $db.fichas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ExerciciosTableFilterComposer get exercicioId {
    final $$ExerciciosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableFilterComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItensFichaTableOrderingComposer
    extends Composer<_$BancoTreino, $ItensFichaTable> {
  $$ItensFichaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordem => $composableBuilder(
    column: $table.ordem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get objetivo => $composableBuilder(
    column: $table.objetivo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get alvo => $composableBuilder(
    column: $table.alvo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get faixaMin => $composableBuilder(
    column: $table.faixaMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get faixaMax => $composableBuilder(
    column: $table.faixaMax,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cargaKg => $composableBuilder(
    column: $table.cargaKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get descansoS => $composableBuilder(
    column: $table.descansoS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grupo => $composableBuilder(
    column: $table.grupo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get cadaLado => $composableBuilder(
    column: $table.cadaLado,
    builder: (column) => ColumnOrderings(column),
  );

  $$FichasTableOrderingComposer get fichaId {
    final $$FichasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fichaId,
      referencedTable: $db.fichas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FichasTableOrderingComposer(
            $db: $db,
            $table: $db.fichas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ExerciciosTableOrderingComposer get exercicioId {
    final $$ExerciciosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableOrderingComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItensFichaTableAnnotationComposer
    extends Composer<_$BancoTreino, $ItensFichaTable> {
  $$ItensFichaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get ordem =>
      $composableBuilder(column: $table.ordem, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ObjetivoItem, String> get objetivo =>
      $composableBuilder(column: $table.objetivo, builder: (column) => column);

  GeneratedColumn<int> get series =>
      $composableBuilder(column: $table.series, builder: (column) => column);

  GeneratedColumn<int> get alvo =>
      $composableBuilder(column: $table.alvo, builder: (column) => column);

  GeneratedColumn<int> get faixaMin =>
      $composableBuilder(column: $table.faixaMin, builder: (column) => column);

  GeneratedColumn<int> get faixaMax =>
      $composableBuilder(column: $table.faixaMax, builder: (column) => column);

  GeneratedColumn<double> get cargaKg =>
      $composableBuilder(column: $table.cargaKg, builder: (column) => column);

  GeneratedColumn<int> get descansoS =>
      $composableBuilder(column: $table.descansoS, builder: (column) => column);

  GeneratedColumn<int> get grupo =>
      $composableBuilder(column: $table.grupo, builder: (column) => column);

  GeneratedColumn<bool> get cadaLado =>
      $composableBuilder(column: $table.cadaLado, builder: (column) => column);

  $$FichasTableAnnotationComposer get fichaId {
    final $$FichasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fichaId,
      referencedTable: $db.fichas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FichasTableAnnotationComposer(
            $db: $db,
            $table: $db.fichas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ExerciciosTableAnnotationComposer get exercicioId {
    final $$ExerciciosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableAnnotationComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItensFichaTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $ItensFichaTable,
          ItemFicha,
          $$ItensFichaTableFilterComposer,
          $$ItensFichaTableOrderingComposer,
          $$ItensFichaTableAnnotationComposer,
          $$ItensFichaTableCreateCompanionBuilder,
          $$ItensFichaTableUpdateCompanionBuilder,
          (ItemFicha, $$ItensFichaTableReferences),
          ItemFicha,
          PrefetchHooks Function({bool fichaId, bool exercicioId})
        > {
  $$ItensFichaTableTableManager(_$BancoTreino db, $ItensFichaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItensFichaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItensFichaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ItensFichaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> fichaId = const Value.absent(),
                Value<String> exercicioId = const Value.absent(),
                Value<int> ordem = const Value.absent(),
                Value<ObjetivoItem> objetivo = const Value.absent(),
                Value<int> series = const Value.absent(),
                Value<int> alvo = const Value.absent(),
                Value<int?> faixaMin = const Value.absent(),
                Value<int?> faixaMax = const Value.absent(),
                Value<double?> cargaKg = const Value.absent(),
                Value<int> descansoS = const Value.absent(),
                Value<int?> grupo = const Value.absent(),
                Value<bool> cadaLado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItensFichaCompanion(
                id: id,
                fichaId: fichaId,
                exercicioId: exercicioId,
                ordem: ordem,
                objetivo: objetivo,
                series: series,
                alvo: alvo,
                faixaMin: faixaMin,
                faixaMax: faixaMax,
                cargaKg: cargaKg,
                descansoS: descansoS,
                grupo: grupo,
                cadaLado: cadaLado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String fichaId,
                required String exercicioId,
                required int ordem,
                required ObjetivoItem objetivo,
                required int series,
                required int alvo,
                Value<int?> faixaMin = const Value.absent(),
                Value<int?> faixaMax = const Value.absent(),
                Value<double?> cargaKg = const Value.absent(),
                required int descansoS,
                Value<int?> grupo = const Value.absent(),
                Value<bool> cadaLado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItensFichaCompanion.insert(
                id: id,
                fichaId: fichaId,
                exercicioId: exercicioId,
                ordem: ordem,
                objetivo: objetivo,
                series: series,
                alvo: alvo,
                faixaMin: faixaMin,
                faixaMax: faixaMax,
                cargaKg: cargaKg,
                descansoS: descansoS,
                grupo: grupo,
                cadaLado: cadaLado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ItensFichaTable, ItemFicha>(table),
                  $$ItensFichaTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({fichaId = false, exercicioId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (fichaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.fichaId,
                        referencedTable: $$ItensFichaTableReferences
                            ._fichaIdTable(db),
                        referencedColumn: $$ItensFichaTableReferences
                            ._fichaIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (exercicioId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.exercicioId,
                        referencedTable: $$ItensFichaTableReferences
                            ._exercicioIdTable(db),
                        referencedColumn: $$ItensFichaTableReferences
                            ._exercicioIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ItensFichaTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $ItensFichaTable,
      ItemFicha,
      $$ItensFichaTableFilterComposer,
      $$ItensFichaTableOrderingComposer,
      $$ItensFichaTableAnnotationComposer,
      $$ItensFichaTableCreateCompanionBuilder,
      $$ItensFichaTableUpdateCompanionBuilder,
      (ItemFicha, $$ItensFichaTableReferences),
      ItemFicha,
      PrefetchHooks Function({bool fichaId, bool exercicioId})
    >;
typedef $$SessoesTableCreateCompanionBuilder = SessoesCompanion Function({
  required String id,
  required String fichaId,
  required DateTime data,
  required StatusSessao status,
  Value<DateTime?> iniciadaEm,
  Value<DateTime?> concluidaEm,
  Value<int?> rpeSessao,
  Value<String?> observacao,
  Value<List<DateTime>> faltas,
  Value<int> rowid,
});
typedef $$SessoesTableUpdateCompanionBuilder = SessoesCompanion Function({
  Value<String> id,
  Value<String> fichaId,
  Value<DateTime> data,
  Value<StatusSessao> status,
  Value<DateTime?> iniciadaEm,
  Value<DateTime?> concluidaEm,
  Value<int?> rpeSessao,
  Value<String?> observacao,
  Value<List<DateTime>> faltas,
  Value<int> rowid,
});

final class $$SessoesTableReferences
    extends BaseReferences<_$BancoTreino, $SessoesTable, Sessao> {
  $$SessoesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FichasTable _fichaIdTable(_$BancoTreino db) =>
      db.fichas.createAlias('sessoes__ficha_id__fichas__id');

  $$FichasTableProcessedTableManager get fichaId {
    final $_column = $_itemColumn<String>('ficha_id')!;

    final manager = $$FichasTableTableManager(
      $_db,
      $_db.fichas,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fichaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$RegistrosSerieTable, List<RegistroSerie>>
  _registrosSerieRefsTable(_$BancoTreino db) => MultiTypedResultKey.fromTable(
    db.registrosSerie,
    aliasName: 'sessoes__id__registros_serie__sessao_id',
  );

  $$RegistrosSerieTableProcessedTableManager get registrosSerieRefs {
    final manager = $$RegistrosSerieTableTableManager(
      $_db,
      $_db.registrosSerie,
    ).filter((f) => f.sessaoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_registrosSerieRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ResumosFcTable, List<ResumoFc>>
  _resumosFcRefsTable(_$BancoTreino db) => MultiTypedResultKey.fromTable(
    db.resumosFc,
    aliasName: 'sessoes__id__resumos_fc__sessao_id',
  );

  $$ResumosFcTableProcessedTableManager get resumosFcRefs {
    final manager = $$ResumosFcTableTableManager(
      $_db,
      $_db.resumosFc,
    ).filter((f) => f.sessaoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_resumosFcRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessoesTableFilterComposer
    extends Composer<_$BancoTreino, $SessoesTable> {
  $$SessoesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<StatusSessao, StatusSessao, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get iniciadaEm => $composableBuilder(
    column: $table.iniciadaEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get concluidaEm => $composableBuilder(
    column: $table.concluidaEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rpeSessao => $composableBuilder(
    column: $table.rpeSessao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<DateTime>, List<DateTime>, String>
  get faltas => $composableBuilder(
    column: $table.faltas,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$FichasTableFilterComposer get fichaId {
    final $$FichasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fichaId,
      referencedTable: $db.fichas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FichasTableFilterComposer(
            $db: $db,
            $table: $db.fichas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> registrosSerieRefs(
    Expression<bool> Function($$RegistrosSerieTableFilterComposer f) f,
  ) {
    final $$RegistrosSerieTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.registrosSerie,
      getReferencedColumn: (t) => t.sessaoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RegistrosSerieTableFilterComposer(
            $db: $db,
            $table: $db.registrosSerie,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> resumosFcRefs(
    Expression<bool> Function($$ResumosFcTableFilterComposer f) f,
  ) {
    final $$ResumosFcTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.resumosFc,
      getReferencedColumn: (t) => t.sessaoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResumosFcTableFilterComposer(
            $db: $db,
            $table: $db.resumosFc,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessoesTableOrderingComposer
    extends Composer<_$BancoTreino, $SessoesTable> {
  $$SessoesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get iniciadaEm => $composableBuilder(
    column: $table.iniciadaEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get concluidaEm => $composableBuilder(
    column: $table.concluidaEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rpeSessao => $composableBuilder(
    column: $table.rpeSessao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get faltas => $composableBuilder(
    column: $table.faltas,
    builder: (column) => ColumnOrderings(column),
  );

  $$FichasTableOrderingComposer get fichaId {
    final $$FichasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fichaId,
      referencedTable: $db.fichas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FichasTableOrderingComposer(
            $db: $db,
            $table: $db.fichas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessoesTableAnnotationComposer
    extends Composer<_$BancoTreino, $SessoesTable> {
  $$SessoesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumnWithTypeConverter<StatusSessao, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get iniciadaEm => $composableBuilder(
    column: $table.iniciadaEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get concluidaEm => $composableBuilder(
    column: $table.concluidaEm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rpeSessao =>
      $composableBuilder(column: $table.rpeSessao, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<DateTime>, String> get faltas =>
      $composableBuilder(column: $table.faltas, builder: (column) => column);

  $$FichasTableAnnotationComposer get fichaId {
    final $$FichasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fichaId,
      referencedTable: $db.fichas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FichasTableAnnotationComposer(
            $db: $db,
            $table: $db.fichas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> registrosSerieRefs<T extends Object>(
    Expression<T> Function($$RegistrosSerieTableAnnotationComposer a) f,
  ) {
    final $$RegistrosSerieTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.registrosSerie,
      getReferencedColumn: (t) => t.sessaoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RegistrosSerieTableAnnotationComposer(
            $db: $db,
            $table: $db.registrosSerie,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> resumosFcRefs<T extends Object>(
    Expression<T> Function($$ResumosFcTableAnnotationComposer a) f,
  ) {
    final $$ResumosFcTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.resumosFc,
      getReferencedColumn: (t) => t.sessaoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResumosFcTableAnnotationComposer(
            $db: $db,
            $table: $db.resumosFc,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessoesTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $SessoesTable,
          Sessao,
          $$SessoesTableFilterComposer,
          $$SessoesTableOrderingComposer,
          $$SessoesTableAnnotationComposer,
          $$SessoesTableCreateCompanionBuilder,
          $$SessoesTableUpdateCompanionBuilder,
          (Sessao, $$SessoesTableReferences),
          Sessao,
          PrefetchHooks Function({
            bool fichaId,
            bool registrosSerieRefs,
            bool resumosFcRefs,
          })
        > {
  $$SessoesTableTableManager(_$BancoTreino db, $SessoesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessoesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessoesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessoesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> fichaId = const Value.absent(),
                Value<DateTime> data = const Value.absent(),
                Value<StatusSessao> status = const Value.absent(),
                Value<DateTime?> iniciadaEm = const Value.absent(),
                Value<DateTime?> concluidaEm = const Value.absent(),
                Value<int?> rpeSessao = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<List<DateTime>> faltas = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessoesCompanion(
                id: id,
                fichaId: fichaId,
                data: data,
                status: status,
                iniciadaEm: iniciadaEm,
                concluidaEm: concluidaEm,
                rpeSessao: rpeSessao,
                observacao: observacao,
                faltas: faltas,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String fichaId,
                required DateTime data,
                required StatusSessao status,
                Value<DateTime?> iniciadaEm = const Value.absent(),
                Value<DateTime?> concluidaEm = const Value.absent(),
                Value<int?> rpeSessao = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<List<DateTime>> faltas = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessoesCompanion.insert(
                id: id,
                fichaId: fichaId,
                data: data,
                status: status,
                iniciadaEm: iniciadaEm,
                concluidaEm: concluidaEm,
                rpeSessao: rpeSessao,
                observacao: observacao,
                faltas: faltas,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessoesTable, Sessao>(table),
                  $$SessoesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                fichaId = false,
                registrosSerieRefs = false,
                resumosFcRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (registrosSerieRefs) db.registrosSerie,
                    if (resumosFcRefs) db.resumosFc,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (fichaId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fichaId,
                            referencedTable: $$SessoesTableReferences
                                ._fichaIdTable(db),
                            referencedColumn: $$SessoesTableReferences
                                ._fichaIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (registrosSerieRefs)
                        await $_getPrefetchedDataByColumns<
                          Sessao,
                          $SessoesTable,
                          RegistroSerie,
                          $RegistrosSerieTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessoesTableReferences
                              ._registrosSerieRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessoesTableReferences(
                                db,
                                table,
                                p0,
                              ).registrosSerieRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sessao_id',
                          typedResults: items,
                        ),
                      if (resumosFcRefs)
                        await $_getPrefetchedDataByColumns<
                          Sessao,
                          $SessoesTable,
                          ResumoFc,
                          $ResumosFcTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessoesTableReferences
                              ._resumosFcRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessoesTableReferences(
                                db,
                                table,
                                p0,
                              ).resumosFcRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sessao_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessoesTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $SessoesTable,
      Sessao,
      $$SessoesTableFilterComposer,
      $$SessoesTableOrderingComposer,
      $$SessoesTableAnnotationComposer,
      $$SessoesTableCreateCompanionBuilder,
      $$SessoesTableUpdateCompanionBuilder,
      (Sessao, $$SessoesTableReferences),
      Sessao,
      PrefetchHooks Function({
        bool fichaId,
        bool registrosSerieRefs,
        bool resumosFcRefs,
      })
    >;
typedef $$RegistrosSerieTableCreateCompanionBuilder =
    RegistrosSerieCompanion Function({
      required String id,
      required String sessaoId,
      required String itemFichaId,
      required String exercicioId,
      required int ordemItem,
      required int numero,
      required ObjetivoItem objetivo,
      required int alvoPlanejado,
      Value<double?> cargaPlanejadaKg,
      required int descansoS,
      Value<int?> alvoFeito,
      Value<double?> cargaFeitaKg,
      Value<bool> concluida,
      Value<int?> rpe,
      Value<bool?> rapida,
      Value<int> rowid,
    });
typedef $$RegistrosSerieTableUpdateCompanionBuilder =
    RegistrosSerieCompanion Function({
      Value<String> id,
      Value<String> sessaoId,
      Value<String> itemFichaId,
      Value<String> exercicioId,
      Value<int> ordemItem,
      Value<int> numero,
      Value<ObjetivoItem> objetivo,
      Value<int> alvoPlanejado,
      Value<double?> cargaPlanejadaKg,
      Value<int> descansoS,
      Value<int?> alvoFeito,
      Value<double?> cargaFeitaKg,
      Value<bool> concluida,
      Value<int?> rpe,
      Value<bool?> rapida,
      Value<int> rowid,
    });

final class $$RegistrosSerieTableReferences
    extends BaseReferences<_$BancoTreino, $RegistrosSerieTable, RegistroSerie> {
  $$RegistrosSerieTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessoesTable _sessaoIdTable(_$BancoTreino db) =>
      db.sessoes.createAlias('registros_serie__sessao_id__sessoes__id');

  $$SessoesTableProcessedTableManager get sessaoId {
    final $_column = $_itemColumn<String>('sessao_id')!;

    final manager = $$SessoesTableTableManager(
      $_db,
      $_db.sessoes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessaoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ExerciciosTable _exercicioIdTable(_$BancoTreino db) => db.exercicios
      .createAlias('registros_serie__exercicio_id__exercicios__id');

  $$ExerciciosTableProcessedTableManager get exercicioId {
    final $_column = $_itemColumn<String>('exercicio_id')!;

    final manager = $$ExerciciosTableTableManager(
      $_db,
      $_db.exercicios,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exercicioIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RegistrosSerieTableFilterComposer
    extends Composer<_$BancoTreino, $RegistrosSerieTable> {
  $$RegistrosSerieTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemFichaId => $composableBuilder(
    column: $table.itemFichaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordemItem => $composableBuilder(
    column: $table.ordemItem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ObjetivoItem, ObjetivoItem, String>
  get objetivo => $composableBuilder(
    column: $table.objetivo,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get alvoPlanejado => $composableBuilder(
    column: $table.alvoPlanejado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cargaPlanejadaKg => $composableBuilder(
    column: $table.cargaPlanejadaKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get descansoS => $composableBuilder(
    column: $table.descansoS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get alvoFeito => $composableBuilder(
    column: $table.alvoFeito,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cargaFeitaKg => $composableBuilder(
    column: $table.cargaFeitaKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get concluida => $composableBuilder(
    column: $table.concluida,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rpe => $composableBuilder(
    column: $table.rpe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get rapida => $composableBuilder(
    column: $table.rapida,
    builder: (column) => ColumnFilters(column),
  );

  $$SessoesTableFilterComposer get sessaoId {
    final $$SessoesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessaoId,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableFilterComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ExerciciosTableFilterComposer get exercicioId {
    final $$ExerciciosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableFilterComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RegistrosSerieTableOrderingComposer
    extends Composer<_$BancoTreino, $RegistrosSerieTable> {
  $$RegistrosSerieTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemFichaId => $composableBuilder(
    column: $table.itemFichaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordemItem => $composableBuilder(
    column: $table.ordemItem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get objetivo => $composableBuilder(
    column: $table.objetivo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get alvoPlanejado => $composableBuilder(
    column: $table.alvoPlanejado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cargaPlanejadaKg => $composableBuilder(
    column: $table.cargaPlanejadaKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get descansoS => $composableBuilder(
    column: $table.descansoS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get alvoFeito => $composableBuilder(
    column: $table.alvoFeito,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cargaFeitaKg => $composableBuilder(
    column: $table.cargaFeitaKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get concluida => $composableBuilder(
    column: $table.concluida,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rpe => $composableBuilder(
    column: $table.rpe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get rapida => $composableBuilder(
    column: $table.rapida,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessoesTableOrderingComposer get sessaoId {
    final $$SessoesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessaoId,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableOrderingComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ExerciciosTableOrderingComposer get exercicioId {
    final $$ExerciciosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableOrderingComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RegistrosSerieTableAnnotationComposer
    extends Composer<_$BancoTreino, $RegistrosSerieTable> {
  $$RegistrosSerieTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemFichaId => $composableBuilder(
    column: $table.itemFichaId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ordemItem =>
      $composableBuilder(column: $table.ordemItem, builder: (column) => column);

  GeneratedColumn<int> get numero =>
      $composableBuilder(column: $table.numero, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ObjetivoItem, String> get objetivo =>
      $composableBuilder(column: $table.objetivo, builder: (column) => column);

  GeneratedColumn<int> get alvoPlanejado => $composableBuilder(
    column: $table.alvoPlanejado,
    builder: (column) => column,
  );

  GeneratedColumn<double> get cargaPlanejadaKg => $composableBuilder(
    column: $table.cargaPlanejadaKg,
    builder: (column) => column,
  );

  GeneratedColumn<int> get descansoS =>
      $composableBuilder(column: $table.descansoS, builder: (column) => column);

  GeneratedColumn<int> get alvoFeito =>
      $composableBuilder(column: $table.alvoFeito, builder: (column) => column);

  GeneratedColumn<double> get cargaFeitaKg => $composableBuilder(
    column: $table.cargaFeitaKg,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get concluida =>
      $composableBuilder(column: $table.concluida, builder: (column) => column);

  GeneratedColumn<int> get rpe =>
      $composableBuilder(column: $table.rpe, builder: (column) => column);

  GeneratedColumn<bool> get rapida =>
      $composableBuilder(column: $table.rapida, builder: (column) => column);

  $$SessoesTableAnnotationComposer get sessaoId {
    final $$SessoesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessaoId,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ExerciciosTableAnnotationComposer get exercicioId {
    final $$ExerciciosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableAnnotationComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RegistrosSerieTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $RegistrosSerieTable,
          RegistroSerie,
          $$RegistrosSerieTableFilterComposer,
          $$RegistrosSerieTableOrderingComposer,
          $$RegistrosSerieTableAnnotationComposer,
          $$RegistrosSerieTableCreateCompanionBuilder,
          $$RegistrosSerieTableUpdateCompanionBuilder,
          (RegistroSerie, $$RegistrosSerieTableReferences),
          RegistroSerie,
          PrefetchHooks Function({bool sessaoId, bool exercicioId})
        > {
  $$RegistrosSerieTableTableManager(
    _$BancoTreino db,
    $RegistrosSerieTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RegistrosSerieTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RegistrosSerieTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RegistrosSerieTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessaoId = const Value.absent(),
                Value<String> itemFichaId = const Value.absent(),
                Value<String> exercicioId = const Value.absent(),
                Value<int> ordemItem = const Value.absent(),
                Value<int> numero = const Value.absent(),
                Value<ObjetivoItem> objetivo = const Value.absent(),
                Value<int> alvoPlanejado = const Value.absent(),
                Value<double?> cargaPlanejadaKg = const Value.absent(),
                Value<int> descansoS = const Value.absent(),
                Value<int?> alvoFeito = const Value.absent(),
                Value<double?> cargaFeitaKg = const Value.absent(),
                Value<bool> concluida = const Value.absent(),
                Value<int?> rpe = const Value.absent(),
                Value<bool?> rapida = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RegistrosSerieCompanion(
                id: id,
                sessaoId: sessaoId,
                itemFichaId: itemFichaId,
                exercicioId: exercicioId,
                ordemItem: ordemItem,
                numero: numero,
                objetivo: objetivo,
                alvoPlanejado: alvoPlanejado,
                cargaPlanejadaKg: cargaPlanejadaKg,
                descansoS: descansoS,
                alvoFeito: alvoFeito,
                cargaFeitaKg: cargaFeitaKg,
                concluida: concluida,
                rpe: rpe,
                rapida: rapida,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessaoId,
                required String itemFichaId,
                required String exercicioId,
                required int ordemItem,
                required int numero,
                required ObjetivoItem objetivo,
                required int alvoPlanejado,
                Value<double?> cargaPlanejadaKg = const Value.absent(),
                required int descansoS,
                Value<int?> alvoFeito = const Value.absent(),
                Value<double?> cargaFeitaKg = const Value.absent(),
                Value<bool> concluida = const Value.absent(),
                Value<int?> rpe = const Value.absent(),
                Value<bool?> rapida = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RegistrosSerieCompanion.insert(
                id: id,
                sessaoId: sessaoId,
                itemFichaId: itemFichaId,
                exercicioId: exercicioId,
                ordemItem: ordemItem,
                numero: numero,
                objetivo: objetivo,
                alvoPlanejado: alvoPlanejado,
                cargaPlanejadaKg: cargaPlanejadaKg,
                descansoS: descansoS,
                alvoFeito: alvoFeito,
                cargaFeitaKg: cargaFeitaKg,
                concluida: concluida,
                rpe: rpe,
                rapida: rapida,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RegistrosSerieTable, RegistroSerie>(table),
                  $$RegistrosSerieTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessaoId = false, exercicioId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessaoId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessaoId,
                        referencedTable: $$RegistrosSerieTableReferences
                            ._sessaoIdTable(db),
                        referencedColumn: $$RegistrosSerieTableReferences
                            ._sessaoIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (exercicioId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.exercicioId,
                        referencedTable: $$RegistrosSerieTableReferences
                            ._exercicioIdTable(db),
                        referencedColumn: $$RegistrosSerieTableReferences
                            ._exercicioIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RegistrosSerieTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $RegistrosSerieTable,
      RegistroSerie,
      $$RegistrosSerieTableFilterComposer,
      $$RegistrosSerieTableOrderingComposer,
      $$RegistrosSerieTableAnnotationComposer,
      $$RegistrosSerieTableCreateCompanionBuilder,
      $$RegistrosSerieTableUpdateCompanionBuilder,
      (RegistroSerie, $$RegistrosSerieTableReferences),
      RegistroSerie,
      PrefetchHooks Function({bool sessaoId, bool exercicioId})
    >;
typedef $$SugestoesProgressaoTableCreateCompanionBuilder =
    SugestoesProgressaoCompanion Function({
      required String id,
      Value<String?> fichaId,
      Value<String?> itemFichaId,
      Value<String?> exercicioId,
      Value<String?> sessaoId,
      Value<String?> eventoId,
      required TipoSugestao tipo,
      required String regra,
      required String motivo,
      Value<ValoresItem?> de,
      Value<ValoresItem?> para,
      required StatusSugestao status,
      required DateTime criadaEm,
      Value<DateTime?> respondidaEm,
      Value<int> rowid,
    });
typedef $$SugestoesProgressaoTableUpdateCompanionBuilder =
    SugestoesProgressaoCompanion Function({
      Value<String> id,
      Value<String?> fichaId,
      Value<String?> itemFichaId,
      Value<String?> exercicioId,
      Value<String?> sessaoId,
      Value<String?> eventoId,
      Value<TipoSugestao> tipo,
      Value<String> regra,
      Value<String> motivo,
      Value<ValoresItem?> de,
      Value<ValoresItem?> para,
      Value<StatusSugestao> status,
      Value<DateTime> criadaEm,
      Value<DateTime?> respondidaEm,
      Value<int> rowid,
    });

class $$SugestoesProgressaoTableFilterComposer
    extends Composer<_$BancoTreino, $SugestoesProgressaoTable> {
  $$SugestoesProgressaoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fichaId => $composableBuilder(
    column: $table.fichaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemFichaId => $composableBuilder(
    column: $table.itemFichaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exercicioId => $composableBuilder(
    column: $table.exercicioId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessaoId => $composableBuilder(
    column: $table.sessaoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventoId => $composableBuilder(
    column: $table.eventoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TipoSugestao, TipoSugestao, String> get tipo =>
      $composableBuilder(
        column: $table.tipo,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get regra => $composableBuilder(
    column: $table.regra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ValoresItem?, ValoresItem, String> get de =>
      $composableBuilder(
        column: $table.de,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<ValoresItem?, ValoresItem, String> get para =>
      $composableBuilder(
        column: $table.para,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<StatusSugestao, StatusSugestao, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get criadaEm => $composableBuilder(
    column: $table.criadaEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get respondidaEm => $composableBuilder(
    column: $table.respondidaEm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SugestoesProgressaoTableOrderingComposer
    extends Composer<_$BancoTreino, $SugestoesProgressaoTable> {
  $$SugestoesProgressaoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fichaId => $composableBuilder(
    column: $table.fichaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemFichaId => $composableBuilder(
    column: $table.itemFichaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exercicioId => $composableBuilder(
    column: $table.exercicioId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessaoId => $composableBuilder(
    column: $table.sessaoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventoId => $composableBuilder(
    column: $table.eventoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get regra => $composableBuilder(
    column: $table.regra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get de => $composableBuilder(
    column: $table.de,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get para => $composableBuilder(
    column: $table.para,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get criadaEm => $composableBuilder(
    column: $table.criadaEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get respondidaEm => $composableBuilder(
    column: $table.respondidaEm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SugestoesProgressaoTableAnnotationComposer
    extends Composer<_$BancoTreino, $SugestoesProgressaoTable> {
  $$SugestoesProgressaoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fichaId =>
      $composableBuilder(column: $table.fichaId, builder: (column) => column);

  GeneratedColumn<String> get itemFichaId => $composableBuilder(
    column: $table.itemFichaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exercicioId => $composableBuilder(
    column: $table.exercicioId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sessaoId =>
      $composableBuilder(column: $table.sessaoId, builder: (column) => column);

  GeneratedColumn<String> get eventoId =>
      $composableBuilder(column: $table.eventoId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TipoSugestao, String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get regra =>
      $composableBuilder(column: $table.regra, builder: (column) => column);

  GeneratedColumn<String> get motivo =>
      $composableBuilder(column: $table.motivo, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ValoresItem?, String> get de =>
      $composableBuilder(column: $table.de, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ValoresItem?, String> get para =>
      $composableBuilder(column: $table.para, builder: (column) => column);

  GeneratedColumnWithTypeConverter<StatusSugestao, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get criadaEm =>
      $composableBuilder(column: $table.criadaEm, builder: (column) => column);

  GeneratedColumn<DateTime> get respondidaEm => $composableBuilder(
    column: $table.respondidaEm,
    builder: (column) => column,
  );
}

class $$SugestoesProgressaoTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $SugestoesProgressaoTable,
          SugestaoProgressao,
          $$SugestoesProgressaoTableFilterComposer,
          $$SugestoesProgressaoTableOrderingComposer,
          $$SugestoesProgressaoTableAnnotationComposer,
          $$SugestoesProgressaoTableCreateCompanionBuilder,
          $$SugestoesProgressaoTableUpdateCompanionBuilder,
          (
            SugestaoProgressao,
            BaseReferences<
              _$BancoTreino,
              $SugestoesProgressaoTable,
              SugestaoProgressao
            >,
          ),
          SugestaoProgressao,
          PrefetchHooks Function()
        > {
  $$SugestoesProgressaoTableTableManager(
    _$BancoTreino db,
    $SugestoesProgressaoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SugestoesProgressaoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SugestoesProgressaoTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SugestoesProgressaoTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> fichaId = const Value.absent(),
                Value<String?> itemFichaId = const Value.absent(),
                Value<String?> exercicioId = const Value.absent(),
                Value<String?> sessaoId = const Value.absent(),
                Value<String?> eventoId = const Value.absent(),
                Value<TipoSugestao> tipo = const Value.absent(),
                Value<String> regra = const Value.absent(),
                Value<String> motivo = const Value.absent(),
                Value<ValoresItem?> de = const Value.absent(),
                Value<ValoresItem?> para = const Value.absent(),
                Value<StatusSugestao> status = const Value.absent(),
                Value<DateTime> criadaEm = const Value.absent(),
                Value<DateTime?> respondidaEm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SugestoesProgressaoCompanion(
                id: id,
                fichaId: fichaId,
                itemFichaId: itemFichaId,
                exercicioId: exercicioId,
                sessaoId: sessaoId,
                eventoId: eventoId,
                tipo: tipo,
                regra: regra,
                motivo: motivo,
                de: de,
                para: para,
                status: status,
                criadaEm: criadaEm,
                respondidaEm: respondidaEm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> fichaId = const Value.absent(),
                Value<String?> itemFichaId = const Value.absent(),
                Value<String?> exercicioId = const Value.absent(),
                Value<String?> sessaoId = const Value.absent(),
                Value<String?> eventoId = const Value.absent(),
                required TipoSugestao tipo,
                required String regra,
                required String motivo,
                Value<ValoresItem?> de = const Value.absent(),
                Value<ValoresItem?> para = const Value.absent(),
                required StatusSugestao status,
                required DateTime criadaEm,
                Value<DateTime?> respondidaEm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SugestoesProgressaoCompanion.insert(
                id: id,
                fichaId: fichaId,
                itemFichaId: itemFichaId,
                exercicioId: exercicioId,
                sessaoId: sessaoId,
                eventoId: eventoId,
                tipo: tipo,
                regra: regra,
                motivo: motivo,
                de: de,
                para: para,
                status: status,
                criadaEm: criadaEm,
                respondidaEm: respondidaEm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SugestoesProgressaoTable, SugestaoProgressao>(
                    table,
                  ),
                  BaseReferences<
                    _$BancoTreino,
                    $SugestoesProgressaoTable,
                    SugestaoProgressao
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SugestoesProgressaoTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $SugestoesProgressaoTable,
      SugestaoProgressao,
      $$SugestoesProgressaoTableFilterComposer,
      $$SugestoesProgressaoTableOrderingComposer,
      $$SugestoesProgressaoTableAnnotationComposer,
      $$SugestoesProgressaoTableCreateCompanionBuilder,
      $$SugestoesProgressaoTableUpdateCompanionBuilder,
      (
        SugestaoProgressao,
        BaseReferences<
          _$BancoTreino,
          $SugestoesProgressaoTable,
          SugestaoProgressao
        >,
      ),
      SugestaoProgressao,
      PrefetchHooks Function()
    >;
typedef $$RegistrosDorTableCreateCompanionBuilder =
    RegistrosDorCompanion Function({
      required String id,
      Value<String?> exercicioId,
      required String regiao,
      required int intensidade,
      required DateTime data,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$RegistrosDorTableUpdateCompanionBuilder =
    RegistrosDorCompanion Function({
      Value<String> id,
      Value<String?> exercicioId,
      Value<String> regiao,
      Value<int> intensidade,
      Value<DateTime> data,
      Value<String?> observacao,
      Value<int> rowid,
    });

final class $$RegistrosDorTableReferences
    extends BaseReferences<_$BancoTreino, $RegistrosDorTable, RegistroDor> {
  $$RegistrosDorTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ExerciciosTable _exercicioIdTable(_$BancoTreino db) =>
      db.exercicios.createAlias('registros_dor__exercicio_id__exercicios__id');

  $$ExerciciosTableProcessedTableManager? get exercicioId {
    final $_column = $_itemColumn<String>('exercicio_id');
    if ($_column == null) return null;
    final manager = $$ExerciciosTableTableManager(
      $_db,
      $_db.exercicios,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exercicioIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RegistrosDorTableFilterComposer
    extends Composer<_$BancoTreino, $RegistrosDorTable> {
  $$RegistrosDorTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get regiao => $composableBuilder(
    column: $table.regiao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intensidade => $composableBuilder(
    column: $table.intensidade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );

  $$ExerciciosTableFilterComposer get exercicioId {
    final $$ExerciciosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableFilterComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RegistrosDorTableOrderingComposer
    extends Composer<_$BancoTreino, $RegistrosDorTable> {
  $$RegistrosDorTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get regiao => $composableBuilder(
    column: $table.regiao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intensidade => $composableBuilder(
    column: $table.intensidade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExerciciosTableOrderingComposer get exercicioId {
    final $$ExerciciosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableOrderingComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RegistrosDorTableAnnotationComposer
    extends Composer<_$BancoTreino, $RegistrosDorTable> {
  $$RegistrosDorTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get regiao =>
      $composableBuilder(column: $table.regiao, builder: (column) => column);

  GeneratedColumn<int> get intensidade => $composableBuilder(
    column: $table.intensidade,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );

  $$ExerciciosTableAnnotationComposer get exercicioId {
    final $$ExerciciosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exercicioId,
      referencedTable: $db.exercicios,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciciosTableAnnotationComposer(
            $db: $db,
            $table: $db.exercicios,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RegistrosDorTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $RegistrosDorTable,
          RegistroDor,
          $$RegistrosDorTableFilterComposer,
          $$RegistrosDorTableOrderingComposer,
          $$RegistrosDorTableAnnotationComposer,
          $$RegistrosDorTableCreateCompanionBuilder,
          $$RegistrosDorTableUpdateCompanionBuilder,
          (RegistroDor, $$RegistrosDorTableReferences),
          RegistroDor,
          PrefetchHooks Function({bool exercicioId})
        > {
  $$RegistrosDorTableTableManager(_$BancoTreino db, $RegistrosDorTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RegistrosDorTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RegistrosDorTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RegistrosDorTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> exercicioId = const Value.absent(),
                Value<String> regiao = const Value.absent(),
                Value<int> intensidade = const Value.absent(),
                Value<DateTime> data = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RegistrosDorCompanion(
                id: id,
                exercicioId: exercicioId,
                regiao: regiao,
                intensidade: intensidade,
                data: data,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> exercicioId = const Value.absent(),
                required String regiao,
                required int intensidade,
                required DateTime data,
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RegistrosDorCompanion.insert(
                id: id,
                exercicioId: exercicioId,
                regiao: regiao,
                intensidade: intensidade,
                data: data,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RegistrosDorTable, RegistroDor>(table),
                  $$RegistrosDorTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({exercicioId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (exercicioId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.exercicioId,
                        referencedTable: $$RegistrosDorTableReferences
                            ._exercicioIdTable(db),
                        referencedColumn: $$RegistrosDorTableReferences
                            ._exercicioIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RegistrosDorTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $RegistrosDorTable,
      RegistroDor,
      $$RegistrosDorTableFilterComposer,
      $$RegistrosDorTableOrderingComposer,
      $$RegistrosDorTableAnnotationComposer,
      $$RegistrosDorTableCreateCompanionBuilder,
      $$RegistrosDorTableUpdateCompanionBuilder,
      (RegistroDor, $$RegistrosDorTableReferences),
      RegistroDor,
      PrefetchHooks Function({bool exercicioId})
    >;
typedef $$PerfisTableCreateCompanionBuilder = PerfisCompanion Function({
  Value<int> id,
  required PerfilKendoca dados,
});
typedef $$PerfisTableUpdateCompanionBuilder = PerfisCompanion Function({
  Value<int> id,
  Value<PerfilKendoca> dados,
});

class $$PerfisTableFilterComposer
    extends Composer<_$BancoTreino, $PerfisTable> {
  $$PerfisTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PerfilKendoca, PerfilKendoca, String>
  get dados => $composableBuilder(
    column: $table.dados,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$PerfisTableOrderingComposer
    extends Composer<_$BancoTreino, $PerfisTable> {
  $$PerfisTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dados => $composableBuilder(
    column: $table.dados,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PerfisTableAnnotationComposer
    extends Composer<_$BancoTreino, $PerfisTable> {
  $$PerfisTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PerfilKendoca, String> get dados =>
      $composableBuilder(column: $table.dados, builder: (column) => column);
}

class $$PerfisTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $PerfisTable,
          Perfi,
          $$PerfisTableFilterComposer,
          $$PerfisTableOrderingComposer,
          $$PerfisTableAnnotationComposer,
          $$PerfisTableCreateCompanionBuilder,
          $$PerfisTableUpdateCompanionBuilder,
          (Perfi, BaseReferences<_$BancoTreino, $PerfisTable, Perfi>),
          Perfi,
          PrefetchHooks Function()
        > {
  $$PerfisTableTableManager(_$BancoTreino db, $PerfisTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PerfisTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PerfisTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PerfisTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<PerfilKendoca> dados = const Value.absent(),
          }) => PerfisCompanion(id: id, dados: dados),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required PerfilKendoca dados,
          }) => PerfisCompanion.insert(id: id, dados: dados),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PerfisTable, Perfi>(table),
                  BaseReferences<_$BancoTreino, $PerfisTable, Perfi>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PerfisTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $PerfisTable,
      Perfi,
      $$PerfisTableFilterComposer,
      $$PerfisTableOrderingComposer,
      $$PerfisTableAnnotationComposer,
      $$PerfisTableCreateCompanionBuilder,
      $$PerfisTableUpdateCompanionBuilder,
      (Perfi, BaseReferences<_$BancoTreino, $PerfisTable, Perfi>),
      Perfi,
      PrefetchHooks Function()
    >;
typedef $$EventosKendoTableCreateCompanionBuilder =
    EventosKendoCompanion Function({
      required String id,
      required TipoEventoKendo tipo,
      required DateTime data,
      required IntensidadeKendo intensidade,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$EventosKendoTableUpdateCompanionBuilder =
    EventosKendoCompanion Function({
      Value<String> id,
      Value<TipoEventoKendo> tipo,
      Value<DateTime> data,
      Value<IntensidadeKendo> intensidade,
      Value<String?> observacao,
      Value<int> rowid,
    });

class $$EventosKendoTableFilterComposer
    extends Composer<_$BancoTreino, $EventosKendoTable> {
  $$EventosKendoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TipoEventoKendo, TipoEventoKendo, String>
  get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<IntensidadeKendo, IntensidadeKendo, String>
  get intensidade => $composableBuilder(
    column: $table.intensidade,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventosKendoTableOrderingComposer
    extends Composer<_$BancoTreino, $EventosKendoTable> {
  $$EventosKendoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get intensidade => $composableBuilder(
    column: $table.intensidade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventosKendoTableAnnotationComposer
    extends Composer<_$BancoTreino, $EventosKendoTable> {
  $$EventosKendoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TipoEventoKendo, String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumnWithTypeConverter<IntensidadeKendo, String> get intensidade =>
      $composableBuilder(
        column: $table.intensidade,
        builder: (column) => column,
      );

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$EventosKendoTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $EventosKendoTable,
          EventoKendo,
          $$EventosKendoTableFilterComposer,
          $$EventosKendoTableOrderingComposer,
          $$EventosKendoTableAnnotationComposer,
          $$EventosKendoTableCreateCompanionBuilder,
          $$EventosKendoTableUpdateCompanionBuilder,
          (
            EventoKendo,
            BaseReferences<_$BancoTreino, $EventosKendoTable, EventoKendo>,
          ),
          EventoKendo,
          PrefetchHooks Function()
        > {
  $$EventosKendoTableTableManager(_$BancoTreino db, $EventosKendoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventosKendoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventosKendoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventosKendoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<TipoEventoKendo> tipo = const Value.absent(),
                Value<DateTime> data = const Value.absent(),
                Value<IntensidadeKendo> intensidade = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventosKendoCompanion(
                id: id,
                tipo: tipo,
                data: data,
                intensidade: intensidade,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required TipoEventoKendo tipo,
                required DateTime data,
                required IntensidadeKendo intensidade,
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventosKendoCompanion.insert(
                id: id,
                tipo: tipo,
                data: data,
                intensidade: intensidade,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventosKendoTable, EventoKendo>(table),
                  BaseReferences<
                    _$BancoTreino,
                    $EventosKendoTable,
                    EventoKendo
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventosKendoTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $EventosKendoTable,
      EventoKendo,
      $$EventosKendoTableFilterComposer,
      $$EventosKendoTableOrderingComposer,
      $$EventosKendoTableAnnotationComposer,
      $$EventosKendoTableCreateCompanionBuilder,
      $$EventosKendoTableUpdateCompanionBuilder,
      (
        EventoKendo,
        BaseReferences<_$BancoTreino, $EventosKendoTable, EventoKendo>,
      ),
      EventoKendo,
      PrefetchHooks Function()
    >;
typedef $$PresencasKeikoTableCreateCompanionBuilder =
    PresencasKeikoCompanion Function({
      required DateTime data,
      required bool foi,
      Value<Set<ModalidadeKendo>> modalidades,
      Value<int> rowid,
    });
typedef $$PresencasKeikoTableUpdateCompanionBuilder =
    PresencasKeikoCompanion Function({
      Value<DateTime> data,
      Value<bool> foi,
      Value<Set<ModalidadeKendo>> modalidades,
      Value<int> rowid,
    });

class $$PresencasKeikoTableFilterComposer
    extends Composer<_$BancoTreino, $PresencasKeikoTable> {
  $$PresencasKeikoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get foi => $composableBuilder(
    column: $table.foi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    Set<ModalidadeKendo>,
    Set<ModalidadeKendo>,
    String
  >
  get modalidades => $composableBuilder(
    column: $table.modalidades,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$PresencasKeikoTableOrderingComposer
    extends Composer<_$BancoTreino, $PresencasKeikoTable> {
  $$PresencasKeikoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get foi => $composableBuilder(
    column: $table.foi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modalidades => $composableBuilder(
    column: $table.modalidades,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PresencasKeikoTableAnnotationComposer
    extends Composer<_$BancoTreino, $PresencasKeikoTable> {
  $$PresencasKeikoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<bool> get foi =>
      $composableBuilder(column: $table.foi, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Set<ModalidadeKendo>, String>
  get modalidades => $composableBuilder(
    column: $table.modalidades,
    builder: (column) => column,
  );
}

class $$PresencasKeikoTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $PresencasKeikoTable,
          PresencaKeiko,
          $$PresencasKeikoTableFilterComposer,
          $$PresencasKeikoTableOrderingComposer,
          $$PresencasKeikoTableAnnotationComposer,
          $$PresencasKeikoTableCreateCompanionBuilder,
          $$PresencasKeikoTableUpdateCompanionBuilder,
          (
            PresencaKeiko,
            BaseReferences<_$BancoTreino, $PresencasKeikoTable, PresencaKeiko>,
          ),
          PresencaKeiko,
          PrefetchHooks Function()
        > {
  $$PresencasKeikoTableTableManager(
    _$BancoTreino db,
    $PresencasKeikoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PresencasKeikoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PresencasKeikoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PresencasKeikoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> data = const Value.absent(),
                Value<bool> foi = const Value.absent(),
                Value<Set<ModalidadeKendo>> modalidades = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PresencasKeikoCompanion(
                data: data,
                foi: foi,
                modalidades: modalidades,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime data,
                required bool foi,
                Value<Set<ModalidadeKendo>> modalidades = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PresencasKeikoCompanion.insert(
                data: data,
                foi: foi,
                modalidades: modalidades,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PresencasKeikoTable, PresencaKeiko>(table),
                  BaseReferences<
                    _$BancoTreino,
                    $PresencasKeikoTable,
                    PresencaKeiko
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PresencasKeikoTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $PresencasKeikoTable,
      PresencaKeiko,
      $$PresencasKeikoTableFilterComposer,
      $$PresencasKeikoTableOrderingComposer,
      $$PresencasKeikoTableAnnotationComposer,
      $$PresencasKeikoTableCreateCompanionBuilder,
      $$PresencasKeikoTableUpdateCompanionBuilder,
      (
        PresencaKeiko,
        BaseReferences<_$BancoTreino, $PresencasKeikoTable, PresencaKeiko>,
      ),
      PresencaKeiko,
      PrefetchHooks Function()
    >;
typedef $$TestesDesempenhoTableCreateCompanionBuilder =
    TestesDesempenhoCompanion Function({
      required String id,
      required TipoTeste tipo,
      required double valor,
      required DateTime data,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$TestesDesempenhoTableUpdateCompanionBuilder =
    TestesDesempenhoCompanion Function({
      Value<String> id,
      Value<TipoTeste> tipo,
      Value<double> valor,
      Value<DateTime> data,
      Value<String?> observacao,
      Value<int> rowid,
    });

class $$TestesDesempenhoTableFilterComposer
    extends Composer<_$BancoTreino, $TestesDesempenhoTable> {
  $$TestesDesempenhoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TipoTeste, TipoTeste, String> get tipo =>
      $composableBuilder(
        column: $table.tipo,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TestesDesempenhoTableOrderingComposer
    extends Composer<_$BancoTreino, $TestesDesempenhoTable> {
  $$TestesDesempenhoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TestesDesempenhoTableAnnotationComposer
    extends Composer<_$BancoTreino, $TestesDesempenhoTable> {
  $$TestesDesempenhoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TipoTeste, String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<double> get valor =>
      $composableBuilder(column: $table.valor, builder: (column) => column);

  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$TestesDesempenhoTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $TestesDesempenhoTable,
          TesteDesempenho,
          $$TestesDesempenhoTableFilterComposer,
          $$TestesDesempenhoTableOrderingComposer,
          $$TestesDesempenhoTableAnnotationComposer,
          $$TestesDesempenhoTableCreateCompanionBuilder,
          $$TestesDesempenhoTableUpdateCompanionBuilder,
          (
            TesteDesempenho,
            BaseReferences<
              _$BancoTreino,
              $TestesDesempenhoTable,
              TesteDesempenho
            >,
          ),
          TesteDesempenho,
          PrefetchHooks Function()
        > {
  $$TestesDesempenhoTableTableManager(
    _$BancoTreino db,
    $TestesDesempenhoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TestesDesempenhoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TestesDesempenhoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TestesDesempenhoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<TipoTeste> tipo = const Value.absent(),
                Value<double> valor = const Value.absent(),
                Value<DateTime> data = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TestesDesempenhoCompanion(
                id: id,
                tipo: tipo,
                valor: valor,
                data: data,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required TipoTeste tipo,
                required double valor,
                required DateTime data,
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TestesDesempenhoCompanion.insert(
                id: id,
                tipo: tipo,
                valor: valor,
                data: data,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TestesDesempenhoTable, TesteDesempenho>(table),
                  BaseReferences<
                    _$BancoTreino,
                    $TestesDesempenhoTable,
                    TesteDesempenho
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TestesDesempenhoTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $TestesDesempenhoTable,
      TesteDesempenho,
      $$TestesDesempenhoTableFilterComposer,
      $$TestesDesempenhoTableOrderingComposer,
      $$TestesDesempenhoTableAnnotationComposer,
      $$TestesDesempenhoTableCreateCompanionBuilder,
      $$TestesDesempenhoTableUpdateCompanionBuilder,
      (
        TesteDesempenho,
        BaseReferences<_$BancoTreino, $TestesDesempenhoTable, TesteDesempenho>,
      ),
      TesteDesempenho,
      PrefetchHooks Function()
    >;
typedef $$ResumosFcTableCreateCompanionBuilder = ResumosFcCompanion Function({
  required String sessaoId,
  required DateTime inicio,
  required DateTime fim,
  required int fcMedia,
  required int fcMaxima,
  Value<int?> fcReferencia,
  required List<int> segundosPorZona,
  Value<double?> caloriasAtivas,
  required int amostras,
  required String fonte,
  required DateTime lidoEm,
  Value<int> rowid,
});
typedef $$ResumosFcTableUpdateCompanionBuilder = ResumosFcCompanion Function({
  Value<String> sessaoId,
  Value<DateTime> inicio,
  Value<DateTime> fim,
  Value<int> fcMedia,
  Value<int> fcMaxima,
  Value<int?> fcReferencia,
  Value<List<int>> segundosPorZona,
  Value<double?> caloriasAtivas,
  Value<int> amostras,
  Value<String> fonte,
  Value<DateTime> lidoEm,
  Value<int> rowid,
});

final class $$ResumosFcTableReferences
    extends BaseReferences<_$BancoTreino, $ResumosFcTable, ResumoFc> {
  $$ResumosFcTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessoesTable _sessaoIdTable(_$BancoTreino db) =>
      db.sessoes.createAlias('resumos_fc__sessao_id__sessoes__id');

  $$SessoesTableProcessedTableManager get sessaoId {
    final $_column = $_itemColumn<String>('sessao_id')!;

    final manager = $$SessoesTableTableManager(
      $_db,
      $_db.sessoes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessaoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ResumosFcTableFilterComposer
    extends Composer<_$BancoTreino, $ResumosFcTable> {
  $$ResumosFcTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fim => $composableBuilder(
    column: $table.fim,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fcMedia => $composableBuilder(
    column: $table.fcMedia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fcMaxima => $composableBuilder(
    column: $table.fcMaxima,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fcReferencia => $composableBuilder(
    column: $table.fcReferencia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<int>, List<int>, String>
  get segundosPorZona => $composableBuilder(
    column: $table.segundosPorZona,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get caloriasAtivas => $composableBuilder(
    column: $table.caloriasAtivas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amostras => $composableBuilder(
    column: $table.amostras,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fonte => $composableBuilder(
    column: $table.fonte,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lidoEm => $composableBuilder(
    column: $table.lidoEm,
    builder: (column) => ColumnFilters(column),
  );

  $$SessoesTableFilterComposer get sessaoId {
    final $$SessoesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessaoId,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableFilterComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ResumosFcTableOrderingComposer
    extends Composer<_$BancoTreino, $ResumosFcTable> {
  $$ResumosFcTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fim => $composableBuilder(
    column: $table.fim,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fcMedia => $composableBuilder(
    column: $table.fcMedia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fcMaxima => $composableBuilder(
    column: $table.fcMaxima,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fcReferencia => $composableBuilder(
    column: $table.fcReferencia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get segundosPorZona => $composableBuilder(
    column: $table.segundosPorZona,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get caloriasAtivas => $composableBuilder(
    column: $table.caloriasAtivas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amostras => $composableBuilder(
    column: $table.amostras,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fonte => $composableBuilder(
    column: $table.fonte,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lidoEm => $composableBuilder(
    column: $table.lidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessoesTableOrderingComposer get sessaoId {
    final $$SessoesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessaoId,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableOrderingComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ResumosFcTableAnnotationComposer
    extends Composer<_$BancoTreino, $ResumosFcTable> {
  $$ResumosFcTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get inicio =>
      $composableBuilder(column: $table.inicio, builder: (column) => column);

  GeneratedColumn<DateTime> get fim =>
      $composableBuilder(column: $table.fim, builder: (column) => column);

  GeneratedColumn<int> get fcMedia =>
      $composableBuilder(column: $table.fcMedia, builder: (column) => column);

  GeneratedColumn<int> get fcMaxima =>
      $composableBuilder(column: $table.fcMaxima, builder: (column) => column);

  GeneratedColumn<int> get fcReferencia => $composableBuilder(
    column: $table.fcReferencia,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<int>, String> get segundosPorZona =>
      $composableBuilder(
        column: $table.segundosPorZona,
        builder: (column) => column,
      );

  GeneratedColumn<double> get caloriasAtivas => $composableBuilder(
    column: $table.caloriasAtivas,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amostras =>
      $composableBuilder(column: $table.amostras, builder: (column) => column);

  GeneratedColumn<String> get fonte =>
      $composableBuilder(column: $table.fonte, builder: (column) => column);

  GeneratedColumn<DateTime> get lidoEm =>
      $composableBuilder(column: $table.lidoEm, builder: (column) => column);

  $$SessoesTableAnnotationComposer get sessaoId {
    final $$SessoesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessaoId,
      referencedTable: $db.sessoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessoesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ResumosFcTableTableManager
    extends
        RootTableManager<
          _$BancoTreino,
          $ResumosFcTable,
          ResumoFc,
          $$ResumosFcTableFilterComposer,
          $$ResumosFcTableOrderingComposer,
          $$ResumosFcTableAnnotationComposer,
          $$ResumosFcTableCreateCompanionBuilder,
          $$ResumosFcTableUpdateCompanionBuilder,
          (ResumoFc, $$ResumosFcTableReferences),
          ResumoFc,
          PrefetchHooks Function({bool sessaoId})
        > {
  $$ResumosFcTableTableManager(_$BancoTreino db, $ResumosFcTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ResumosFcTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ResumosFcTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ResumosFcTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessaoId = const Value.absent(),
                Value<DateTime> inicio = const Value.absent(),
                Value<DateTime> fim = const Value.absent(),
                Value<int> fcMedia = const Value.absent(),
                Value<int> fcMaxima = const Value.absent(),
                Value<int?> fcReferencia = const Value.absent(),
                Value<List<int>> segundosPorZona = const Value.absent(),
                Value<double?> caloriasAtivas = const Value.absent(),
                Value<int> amostras = const Value.absent(),
                Value<String> fonte = const Value.absent(),
                Value<DateTime> lidoEm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResumosFcCompanion(
                sessaoId: sessaoId,
                inicio: inicio,
                fim: fim,
                fcMedia: fcMedia,
                fcMaxima: fcMaxima,
                fcReferencia: fcReferencia,
                segundosPorZona: segundosPorZona,
                caloriasAtivas: caloriasAtivas,
                amostras: amostras,
                fonte: fonte,
                lidoEm: lidoEm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessaoId,
                required DateTime inicio,
                required DateTime fim,
                required int fcMedia,
                required int fcMaxima,
                Value<int?> fcReferencia = const Value.absent(),
                required List<int> segundosPorZona,
                Value<double?> caloriasAtivas = const Value.absent(),
                required int amostras,
                required String fonte,
                required DateTime lidoEm,
                Value<int> rowid = const Value.absent(),
              }) => ResumosFcCompanion.insert(
                sessaoId: sessaoId,
                inicio: inicio,
                fim: fim,
                fcMedia: fcMedia,
                fcMaxima: fcMaxima,
                fcReferencia: fcReferencia,
                segundosPorZona: segundosPorZona,
                caloriasAtivas: caloriasAtivas,
                amostras: amostras,
                fonte: fonte,
                lidoEm: lidoEm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ResumosFcTable, ResumoFc>(table),
                  $$ResumosFcTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessaoId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessaoId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessaoId,
                        referencedTable: $$ResumosFcTableReferences
                            ._sessaoIdTable(db),
                        referencedColumn: $$ResumosFcTableReferences
                            ._sessaoIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ResumosFcTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoTreino,
      $ResumosFcTable,
      ResumoFc,
      $$ResumosFcTableFilterComposer,
      $$ResumosFcTableOrderingComposer,
      $$ResumosFcTableAnnotationComposer,
      $$ResumosFcTableCreateCompanionBuilder,
      $$ResumosFcTableUpdateCompanionBuilder,
      (ResumoFc, $$ResumosFcTableReferences),
      ResumoFc,
      PrefetchHooks Function({bool sessaoId})
    >;

class $BancoTreinoManager {
  final _$BancoTreino _db;
  $BancoTreinoManager(this._db);
  $$ExerciciosTableTableManager get exercicios =>
      $$ExerciciosTableTableManager(_db, _db.exercicios);
  $$FichasTableTableManager get fichas =>
      $$FichasTableTableManager(_db, _db.fichas);
  $$ItensFichaTableTableManager get itensFicha =>
      $$ItensFichaTableTableManager(_db, _db.itensFicha);
  $$SessoesTableTableManager get sessoes =>
      $$SessoesTableTableManager(_db, _db.sessoes);
  $$RegistrosSerieTableTableManager get registrosSerie =>
      $$RegistrosSerieTableTableManager(_db, _db.registrosSerie);
  $$SugestoesProgressaoTableTableManager get sugestoesProgressao =>
      $$SugestoesProgressaoTableTableManager(_db, _db.sugestoesProgressao);
  $$RegistrosDorTableTableManager get registrosDor =>
      $$RegistrosDorTableTableManager(_db, _db.registrosDor);
  $$PerfisTableTableManager get perfis =>
      $$PerfisTableTableManager(_db, _db.perfis);
  $$EventosKendoTableTableManager get eventosKendo =>
      $$EventosKendoTableTableManager(_db, _db.eventosKendo);
  $$PresencasKeikoTableTableManager get presencasKeiko =>
      $$PresencasKeikoTableTableManager(_db, _db.presencasKeiko);
  $$TestesDesempenhoTableTableManager get testesDesempenho =>
      $$TestesDesempenhoTableTableManager(_db, _db.testesDesempenho);
  $$ResumosFcTableTableManager get resumosFc =>
      $$ResumosFcTableTableManager(_db, _db.resumosFc);
}
