import 'dart:convert';

import '../modelos/comum.dart';
import '../modelos/desempenho.dart';
import '../modelos/exercicio.dart';
import '../modelos/ficha.dart';
import '../modelos/kendo.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';
import '../modelos/wearable.dart';

/// Formato de troca do módulo (PLANO.md, R7): backup, exportação e, no
/// futuro, sincronização com o SenpaiAI.
///
/// [versaoFormato] é do arquivo e independe da versão do banco. Mudança que
/// quebra leitura antiga: aumente a versão e trate a anterior em [ler].
class BackupTreino {
  static const formato = 'senpai.treino';
  static const versaoFormato = 1;

  final DateTime exportadoEm;

  /// Só os exercícios criados pelo kendoca (o catálogo vem com o app).
  final List<Exercicio> exercicios;

  /// Ids do catálogo que o kendoca arquivou.
  final List<String> catalogoArquivado;
  final List<FichaCompleta> fichas;
  final List<SessaoCompleta> sessoes;
  final List<SugestaoProgressao> sugestoes;
  final List<RegistroDor> dores;

  /// Perfil e agenda de Kendo (desde a F3; opcionais, então backups antigos
  /// continuam válidos e a versão do formato não mudou).
  final PerfilKendoca? perfil;
  final List<EventoKendo> eventos;

  /// Respostas "Fui" e "Não fui" do keiko (desde a D-047; opcional).
  final List<PresencaKeiko> presencasKeiko;

  /// Testes de desempenho (desde a F3-B; opcional).
  final List<TesteDesempenho> testes;

  /// Resumos de FC das sessões, lidos do relógio (desde a F5-A; opcional).
  final List<ResumoFc> resumosFc;

  const BackupTreino({
    required this.exportadoEm,
    this.exercicios = const [],
    this.catalogoArquivado = const [],
    this.fichas = const [],
    this.sessoes = const [],
    this.sugestoes = const [],
    this.dores = const [],
    this.perfil,
    this.eventos = const [],
    this.presencasKeiko = const [],
    this.testes = const [],
    this.resumosFc = const [],
  });

  int get totalSeries => sessoes.fold(0, (n, s) => n + s.registros.length);

  Map<String, dynamic> toJson() => {
        'formato': formato,
        'schemaVersion': versaoFormato,
        'exportadoEm': exportadoEm.toIso8601String(),
        'exercicios': exercicios.map((e) => e.toJson()).toList(),
        'catalogoArquivado': catalogoArquivado,
        'fichas': fichas.map((f) => f.toJson()).toList(),
        'sessoes': sessoes.map((s) => s.toJson()).toList(),
        'sugestoes': sugestoes.map((s) => s.toJson()).toList(),
        'dores': dores.map((d) => d.toJson()).toList(),
        'perfil': perfil?.toJson(),
        'eventos': eventos.map((e) => e.toJson()).toList(),
        'presencasKeiko': presencasKeiko.map((p) => p.toJson()).toList(),
        'testes': testes.map((t) => t.toJson()).toList(),
        'resumosFc': resumosFc.map((r) => r.toJson()).toList(),
      };

  String paraTexto() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Lê e valida o arquivo inteiro. Qualquer problema devolve a mensagem de
  /// erro e nenhum dado: a importação é tudo ou nada.
  static ({BackupTreino? backup, String? erro}) ler(String texto) {
    Object? json;
    try {
      json = jsonDecode(texto);
    } on FormatException {
      return (backup: null, erro: 'O arquivo não é um JSON válido.');
    }
    if (json is! Map<String, dynamic> || json['formato'] != formato) {
      return (backup: null, erro: 'O arquivo não é um backup da Preparação Física.');
    }
    final versao = intDeJson(json['schemaVersion']);
    if (versao == null || versao < 1) return (backup: null, erro: 'Versão do backup inválida.');
    if (versao > versaoFormato) {
      return (backup: null, erro: 'Backup feito por uma versão mais nova do app. Atualize o app e tente de novo.');
    }

    try {
      final exercicios = _lista(json, 'exercicios', 'Exercício', Exercicio.fromJson, (e) => e.validar());
      final fichas = _lista(json, 'fichas', 'Ficha', FichaCompleta.fromJson, (f) => f.validar());
      final sessoes = _lista(json, 'sessoes', 'Sessão', SessaoCompleta.fromJson, (s) {
        final erro = s.sessao.validar();
        if (erro != null) return erro;
        for (final r in s.registros) {
          final e = r.validar();
          if (e != null) return e;
        }
        return null;
      });
      final sugestoes = _lista(json, 'sugestoes', 'Sugestão', SugestaoProgressao.fromJson, (_) => null);
      final dores = _lista(json, 'dores', 'Registro de dor', RegistroDor.fromJson, (d) => d.validar());
      final eventos = _lista(json, 'eventos', 'Evento de Kendo', EventoKendo.fromJson, (e) => e.validar());
      final presencas = _lista(json, 'presencasKeiko', 'Presença no keiko', PresencaKeiko.fromJson, (_) => null);
      final testes = _lista(json, 'testes', 'Teste de desempenho', TesteDesempenho.fromJson, (t) => t.validar());
      final resumosFc = _lista(json, 'resumosFc', 'Resumo de FC', ResumoFc.fromJson, (r) => r.validar());
      final perfil = json['perfil'] == null ? null : PerfilKendoca.fromJson(json['perfil']);
      if (json['perfil'] != null && perfil == null) throw _ErroLeitura('Perfil inválido no backup.');
      final erroPerfil = perfil?.validar();
      if (erroPerfil != null) throw _ErroLeitura('Perfil: $erroPerfil.');
      final arquivados = json['catalogoArquivado'];

      for (final e in exercicios) {
        if (!e.personalizado) throw _ErroLeitura('O exercício "${e.nome}" está marcado como do catálogo.');
      }
      _semRepetidos(exercicios.map((e) => e.id), 'exercícios');
      _semRepetidos(fichas.map((f) => f.ficha.id), 'fichas');
      _semRepetidos(fichas.expand((f) => f.itens.map((i) => i.id)), 'itens de ficha');
      _semRepetidos(sessoes.map((s) => s.sessao.id), 'sessões');
      _semRepetidos(sessoes.expand((s) => s.registros.map((r) => r.id)), 'séries');
      _semRepetidos(resumosFc.map((r) => r.sessaoId), 'resumos de FC da mesma sessão');

      return (
        backup: BackupTreino(
          exportadoEm: dataHoraDeJson(json['exportadoEm']) ?? DateTime.now(),
          exercicios: exercicios,
          catalogoArquivado: arquivados is List ? arquivados.whereType<String>().toList() : const [],
          fichas: fichas,
          sessoes: sessoes,
          sugestoes: sugestoes,
          dores: dores,
          perfil: perfil,
          eventos: eventos,
          presencasKeiko: presencas,
          testes: testes,
          resumosFc: resumosFc,
        ),
        erro: null,
      );
    } on _ErroLeitura catch (e) {
      return (backup: null, erro: e.mensagem);
    }
  }

  static List<T> _lista<T>(
    Map<String, dynamic> json,
    String campo,
    String nome,
    T? Function(Map<String, dynamic>) ler,
    String? Function(T) validar,
  ) {
    final valor = json[campo];
    if (valor == null) return [];
    if (valor is! List) throw _ErroLeitura('Campo "$campo" inválido no backup.');
    final lista = <T>[];
    for (var i = 0; i < valor.length; i++) {
      final item = valor[i] is Map<String, dynamic> ? ler(valor[i] as Map<String, dynamic>) : null;
      if (item == null) throw _ErroLeitura('Dados incompletos no backup (${nome.toLowerCase()} nº ${i + 1}).');
      final erro = validar(item);
      if (erro != null) throw _ErroLeitura('$nome nº ${i + 1}: $erro.');
      lista.add(item);
    }
    return lista;
  }

  static void _semRepetidos(Iterable<String> ids, String nome) {
    final vistos = <String>{};
    for (final id in ids) {
      if (!vistos.add(id)) throw _ErroLeitura('Há $nome repetidos no backup.');
    }
  }
}

class _ErroLeitura implements Exception {
  final String mensagem;
  _ErroLeitura(this.mensagem);
}
