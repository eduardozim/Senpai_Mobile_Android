import '../leitura/busca_exercicio.dart';
import '../leitura/leitor_ficha.dart';
import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../modelos/ficha.dart';
import '../modelos/kendo.dart';
import '../modelos/padroes.dart';

/// Contrato v1 entre o app e a IA do Senpai-MS (D-028; esquema completo em
/// `docs/preparacao-fisica/CONTRATO_SENPAI_MS.md`). Campos em snake_case,
/// como o resto da API de lá. O app valida tudo o que volta: a IA nunca
/// grava nada sozinha.

const versaoContratoIa = 1;

/// Finalidade do consentimento da IA (D-029). O texto e a versão do termo
/// vêm do Senpai-MS (`GET /api/v1/termos`, chave `preparacao-ia`): o servidor
/// só aceita a versão vigente dele.
const finalidadeIa = 'preparacao-ia';

const maxPedidoIa = 500;
const maxItensIa = 12;

/// Termo de consentimento da IA, como o Senpai-MS o serve.
class TermoIa {
  final String versao, titulo, texto;
  final bool rascunho;
  const TermoIa(this.versao, this.titulo, this.texto, {this.rascunho = false});

  /// O termo do titular para a IA, na lista de `GET /api/v1/termos`; nulo se
  /// não houver ou vier incompleto.
  static TermoIa? daLista(Object? corpo) {
    if (corpo is! List) return null;
    for (final t in corpo.whereType<Map<String, dynamic>>()) {
      if (t['chave'] != finalidadeIa || t['publico'] != 'titular') continue;
      final versao = t['versao'], titulo = t['titulo'], texto = t['texto'];
      if (versao is! String || versao.isEmpty || titulo is! String || texto is! String || texto.isEmpty) return null;
      return TermoIa(versao, titulo, texto, rascunho: t['rascunho'] == true);
    }
    return null;
  }
}

/// Perfil enviado à IA: só o necessário, sem identificação.
Map<String, dynamic> perfilParaIa(PerfilKendoca p, {int? diasAteShiai}) {
  final j = p.toJson();
  return {
    'graduacao': j['graduacao'],
    'dias_keiko': j['diasKeiko'],
    'dias_keiko_forte': j['diasKeikoForte'],
    'dias_treino': j['diasTreino'],
    'duracao_sessao_min': j['duracaoSessaoMin'],
    'equipamentos': j['equipamentos'],
    'regioes_sensiveis': j['regioesSensiveis'],
    'restricoes': p.restricoes.trim().isEmpty ? null : p.restricoes.trim(),
    'dias_ate_shiai': diasAteShiai,
  };
}

/// Catálogo enviado à IA: a resposta só pode usar estes ids.
List<Map<String, dynamic>> catalogoParaIa(Iterable<Exercicio> exercicios) => [
      for (final e in exercicios)
        if (!e.arquivado)
          {
            'id': e.id,
            'nome': e.nome,
            if (e.sinonimos.isNotEmpty) 'sinonimos': e.sinonimos,
            'categoria': e.categoria.name,
            'medida': e.tipoMedida.name,
            'unilateral': e.unilateral,
          },
    ];

Map<String, dynamic> pedidoFicha({
  required String pedido,
  FocoKendo? foco,
  required Map<String, dynamic> perfil,
  required List<Map<String, dynamic>> catalogo,
}) =>
    {
      'versao': versaoContratoIa,
      'pedido': pedido.trim(),
      'foco': foco?.name,
      'perfil': perfil,
      'catalogo': catalogo,
    };

Map<String, dynamic> pedidoLeitura({required String fotoId, required List<Map<String, dynamic>> catalogo}) =>
    {'versao': versaoContratoIa, 'foto_id': fotoId, 'catalogo': catalogo};

/// Ficha devolvida pela IA, já validada, e o que foi corrigido.
class FichaGerada {
  final FichaCompleta ficha;
  final String? explicacao;
  final List<String> avisos;
  const FichaGerada(this.ficha, this.explicacao, this.avisos);
}

String? _texto(Object? v, int max) {
  if (v is! String) return null;
  final t = v.trim();
  if (t.isEmpty) return null;
  return t.length > max ? '${t.substring(0, max).trim()}…' : t;
}

int? _inteiro(Object? v) => v is int ? v : (v is double && v == v.roundToDouble() ? v.toInt() : null);

double? _decimal(Object? v) => v is num ? v.toDouble() : null;

/// Valida a resposta de "gerar ficha". Item com exercício fora do catálogo ou
/// valor fora dos limites sai, com aviso. Sem nenhum item válido, lança
/// [FormatException].
FichaGerada fichaDaResposta(
  Map<String, dynamic> json,
  Map<String, Exercicio> catalogo, {
  FocoKendo? foco,
  DateTime? agora,
}) {
  final avisos = <String>[
    for (final a in (json['avisos'] is List ? json['avisos'] as List : const []).take(10))
      ?_texto(a, 300),
  ];
  final fichaId = novoId();
  final itens = <ItemFicha>[];
  final lista = json['itens'] is List ? json['itens'] as List : const [];
  var foraDoCatalogo = 0;
  for (final bruto in lista) {
    if (itens.length >= maxItensIa) {
      avisos.add('A IA sugeriu mais de $maxItensIa exercícios; os excedentes foram retirados.');
      break;
    }
    if (bruto is! Map<String, dynamic>) continue;
    final e = catalogo[bruto['exercicio_id']];
    if (e == null || e.arquivado) {
      foraDoCatalogo++;
      continue;
    }
    final objetivo = enumPorNome(ObjetivoItem.values, bruto['objetivo']) ?? objetivoSugerido(e.categoria);
    final padrao = PadraoItem.para(objetivo, e.tipoMedida);
    final usaFaixa = e.tipoMedida == TipoMedida.repeticoes;
    final faixaMin = usaFaixa ? _inteiro(bruto['faixa_min']) : null;
    final faixaMax = usaFaixa ? _inteiro(bruto['faixa_max']) : null;
    final temFaixa = faixaMin != null && faixaMax != null;
    final item = ItemFicha(
      id: novoId(),
      fichaId: fichaId,
      exercicioId: e.id,
      ordem: itens.length,
      objetivo: objetivo,
      series: _inteiro(bruto['series']) ?? padrao.series,
      alvo: _inteiro(bruto['alvo']) ?? padrao.alvo,
      faixaMin: temFaixa ? faixaMin : null,
      faixaMax: temFaixa ? faixaMax : null,
      cargaKg: _decimal(bruto['carga_kg']),
      descansoS: _inteiro(bruto['descanso_s']) ?? padrao.descansoS,
      grupo: _inteiro(bruto['grupo']),
    );
    final erro = item.validar();
    if (erro != null) {
      avisos.add('${e.nome}: $erro. O exercício foi retirado.');
      continue;
    }
    itens.add(item);
  }
  if (foraDoCatalogo > 0) {
    avisos.add(foraDoCatalogo == 1
        ? 'A IA sugeriu 1 exercício fora do catálogo; ele foi retirado.'
        : 'A IA sugeriu $foraDoCatalogo exercícios fora do catálogo; eles foram retirados.');
  }
  if (itens.isEmpty) throw const FormatException('A IA não devolveu exercícios válidos.');
  final nome = _texto(json['nome'], LimitesTreino.nomeMax) ?? 'Treino com IA';
  return FichaGerada(
    FichaCompleta(
      FichaTreino(
        id: fichaId,
        nome: validarNome('Nome', nome) == null ? nome : 'Treino com IA',
        foco: foco ?? enumPorNome(FocoKendo.values, json['foco']),
        origem: OrigemFicha.ia,
        criadaEm: agora ?? DateTime.now(),
      ),
      normalizarGrupos(itens),
    ),
    _texto(json['explicacao'], 1000),
    avisos,
  );
}

/// Converte a resposta de "ler ficha" para o mesmo resultado do leitor do
/// aparelho, para cair na mesma tela de revisão (R8-B).
LeituraFicha leituraDaResposta(Map<String, dynamic> json, Map<String, Exercicio> catalogo) {
  final ativos = catalogo.values.where((e) => !e.arquivado).toList();
  final brutos = (json['itens'] is List ? json['itens'] as List : const []).whereType<Map<String, dynamic>>().toList();
  final tamanhos = <int, int>{};
  for (final b in brutos) {
    final g = _inteiro(b['grupo']);
    if (g != null) tamanhos[g] = (tamanhos[g] ?? 0) + 1;
  }
  final renumerar = <int, int>{};
  final itens = <LinhaLida>[];
  for (final b in brutos.take(30)) {
    final nome = _texto(b['nome_lido'], 120) ?? _texto(b['texto_original'], 120) ?? '';
    final e = catalogo[b['exercicio_id']];
    final duvidas = <String>[];
    final candidatos = <Candidato>[
      if (e != null && !e.arquivado) Candidato(e, 1, e.nome),
      ...buscarExercicios(nome, ativos).where((c) => c.exercicio.id != e?.id),
    ];
    if (e == null || e.arquivado) duvidas.add('Exercício não reconhecido: escolha no catálogo ou crie um');
    final confianca = _decimal(b['confianca']);
    if (confianca != null && confianca < 0.7) duvidas.add('A IA marcou esta linha como incerta');

    int? limite(String campo, int min, int max, String rotulo) {
      final v = _inteiro(b[campo]);
      if (v == null) return null;
      if (v < min || v > max) {
        duvidas.add('$rotulo fora do esperado ($v): ignorado');
        return null;
      }
      return v;
    }

    final series = limite('series', LimitesTreino.seriesMin, LimitesTreino.seriesMax, 'Séries');
    final alvo = limite('alvo', LimitesTreino.alvoMin, LimitesTreino.alvoMax, 'Alvo');
    final faixaMin = limite('faixa_min', LimitesTreino.alvoMin, LimitesTreino.alvoMax, 'Faixa');
    final faixaMax = limite('faixa_max', LimitesTreino.alvoMin, LimitesTreino.alvoMax, 'Faixa');
    final descanso = limite('descanso_s', 0, LimitesTreino.descansoMaxS, 'Descanso');
    var carga = _decimal(b['carga_kg']);
    if (carga != null && (carga <= 0 || carga > LimitesTreino.cargaMaxKg)) {
      duvidas.add('Carga fora do esperado: ignorada');
      carga = null;
    }
    if (series == null) duvidas.add('Séries não encontradas: usei o padrão');
    if (alvo == null) duvidas.add('Repetições ou tempo não encontrados: usei o padrão');
    final g = _inteiro(b['grupo']);
    final grupo = g != null && tamanhos[g]! >= 2 ? (renumerar[g] ??= renumerar.length + 1) : null;
    itens.add(LinhaLida(
      original: _texto(b['texto_original'], 300) ?? nome,
      nome: nome,
      series: series,
      alvo: alvo,
      faixaMin: faixaMin != null && faixaMax != null && faixaMax > faixaMin ? faixaMin : null,
      faixaMax: faixaMin != null && faixaMax != null && faixaMax > faixaMin ? faixaMax : null,
      descansoS: descanso,
      cargaKg: carga,
      cadaLado: b['cada_lado'] == true,
      grupo: grupo,
      candidatos: candidatos,
      duvidas: duvidas,
    ));
  }
  return LeituraFicha(
    titulo: _texto(json['titulo'], LimitesTreino.nomeMax),
    itens: itens,
    ignoradas: [for (final t in (json['ignoradas'] is List ? json['ignoradas'] as List : const []).take(50)) ?_texto(t, 300)],
    variasFichas: json['varias_fichas'] == true,
  );
}
