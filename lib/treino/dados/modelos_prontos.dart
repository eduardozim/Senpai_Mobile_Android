import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/ficha.dart';
import '../modelos/kendo.dart';
import '../modelos/padroes.dart';
import 'catalogo_inicial.dart';

/// Um exercício do modelo. Valores nulos usam o padrão do objetivo
/// ([PadraoItem]).
class ItemModelo {
  final String exercicioId;
  final ObjetivoItem objetivo;
  final int? series;
  final int? alvo;
  final int? faixaMin;
  final int? faixaMax;
  final int? descansoS;

  const ItemModelo(this.exercicioId, this.objetivo, {this.series, this.alvo, this.faixaMin, this.faixaMax, this.descansoS});
}

/// Ficha pronta para um foco, a partir do catálogo (PLANO.md, R4 sem IA).
class ModeloFicha {
  final FocoKendo foco;
  final String descricao;

  /// Em ordem de prioridade: a duração da sessão decide quantos entram.
  final List<ItemModelo> itens;

  const ModeloFicha(this.foco, this.descricao, this.itens);
}

/// Equipamento exigido por exercício do catálogo (basta um dos listados).
/// Ausente = só peso corporal ou objetos comuns (banco, degrau, parede).
const _requer = <String, Set<Equipamento>>{
  'cat-terra-romeno': {Equipamento.halteres},
  'cat-salto-caixa': {Equipamento.caixa},
  'cat-corda': {Equipamento.corda},
  'cat-suburi-suburito': {Equipamento.suburito},
  'cat-farmer-walk': {Equipamento.halteres},
  'cat-rosca-punho': {Equipamento.halteres},
  'cat-extensao-punho': {Equipamento.halteres},
  'cat-remada': {Equipamento.halteres, Equipamento.elastico},
  'cat-desenvolvimento': {Equipamento.halteres},
  'cat-face-pull': {Equipamento.elastico},
  'cat-pallof-press': {Equipamento.elastico},
};

/// Substituto sem o equipamento exigido. Sem substituto, o exercício sai.
const _substituto = <String, String>{
  'cat-salto-caixa': 'cat-salto-unilateral-frente',
  'cat-corda': 'cat-skipping',
  'cat-terra-romeno': 'cat-agachamento-bulgaro',
  'cat-pallof-press': 'cat-prancha-lateral',
  'cat-farmer-walk': 'cat-prancha',
};

/// Quantos exercícios cabem na sessão, pela duração (D-023).
int exerciciosPorDuracao(int minutos) => switch (minutos) {
  <= 30 => 4,
  <= 45 => 5,
  <= 60 => 6,
  _ => 7,
};

/// O perfil tem o equipamento? Academia inclui halteres, elástico (polia) e
/// caixa. Sem nenhum equipamento marcado, não há restrição (perfil vazio).
bool temEquipamento(PerfilKendoca perfil, Set<Equipamento> algum) {
  final tem = perfil.equipamentos;
  if (tem.isEmpty || algum.isEmpty) return true;
  const naAcademia = {Equipamento.halteres, Equipamento.elastico, Equipamento.caixa};
  return algum.any((e) => tem.contains(e) || (tem.contains(Equipamento.academia) && naAcademia.contains(e)));
}

/// Modelos prontos, um por foco. Conteúdo inicial, para revisão por um
/// sensei ou preparador físico (PLANO.md, seção 8).
const modelosProntos = <ModeloFicha>[
  ModeloFicha(FocoKendo.ashisabaki, 'Deslocamento lateral e frontal rápido, força unilateral e tornozelo.', [
    ItemModelo('cat-saltos-laterais', ObjetivoItem.velocidade),
    ItemModelo('cat-afundo-lateral', ObjetivoItem.forca),
    ItemModelo('cat-agachamento-bulgaro', ObjetivoItem.forca),
    ItemModelo('cat-skipping', ObjetivoItem.velocidade),
    ItemModelo('cat-mobilidade-tornozelo', ObjetivoItem.prevencao),
    ItemModelo('cat-panturrilha-unilateral', ObjetivoItem.forca),
    ItemModelo('cat-corda', ObjetivoItem.resistencia),
    ItemModelo('cat-prancha-lateral', ObjetivoItem.resistencia),
  ]),
  ModeloFicha(FocoKendo.velocidade, 'Reação e velocidade do golpe: pernas rápidas, potência e punho.', [
    ItemModelo('cat-skipping', ObjetivoItem.velocidade),
    ItemModelo('cat-sprint-curto', ObjetivoItem.velocidade),
    ItemModelo('cat-salto-unilateral-frente', ObjetivoItem.velocidade),
    ItemModelo(
      'cat-suburi-suburito',
      ObjetivoItem.velocidade,
      series: 4,
      alvo: 10,
      faixaMin: 8,
      faixaMax: 12,
      descansoS: 90,
    ),
    ItemModelo('cat-saltos-laterais', ObjetivoItem.velocidade),
    ItemModelo('cat-pronacao-supinacao', ObjetivoItem.prevencao),
    ItemModelo('cat-pallof-press', ObjetivoItem.resistencia),
    ItemModelo('cat-face-pull', ObjetivoItem.prevencao),
  ]),
  ModeloFicha(FocoKendo.explosao, 'Impulsão do fumikomi: saltos, força de pernas e cuidado com a panturrilha.', [
    ItemModelo('cat-salto-caixa', ObjetivoItem.velocidade),
    ItemModelo('cat-salto-unilateral-frente', ObjetivoItem.velocidade),
    ItemModelo('cat-agachamento-bulgaro', ObjetivoItem.forca),
    ItemModelo('cat-terra-romeno', ObjetivoItem.forca),
    ItemModelo('cat-panturrilha-unilateral', ObjetivoItem.forca),
    ItemModelo('cat-panturrilha-excentrica', ObjetivoItem.prevencao),
    ItemModelo('cat-sprint-curto', ObjetivoItem.velocidade),
    ItemModelo('cat-prancha', ObjetivoItem.resistencia),
  ]),
  ModeloFicha(FocoKendo.resistencia, 'Fôlego para vários shiai seguidos: circuito com pouco descanso.', [
    ItemModelo('cat-corda', ObjetivoItem.resistencia),
    ItemModelo('cat-suburi-suburito', ObjetivoItem.resistencia, alvo: 30, faixaMin: 30, faixaMax: 60),
    ItemModelo('cat-sprint-curto', ObjetivoItem.resistencia, series: 6, alvo: 30, descansoS: 45),
    ItemModelo('cat-afundo-lateral', ObjetivoItem.resistencia),
    ItemModelo('cat-skipping', ObjetivoItem.resistencia),
    ItemModelo('cat-prancha', ObjetivoItem.resistencia),
    ItemModelo('cat-farmer-walk', ObjetivoItem.resistencia),
    ItemModelo('cat-remada', ObjetivoItem.resistencia),
  ]),
  ModeloFicha(FocoKendo.punhoAntebraco, 'Tenouchi: pegada, punho e antebraço fortes e protegidos.', [
    ItemModelo('cat-suburi-suburito', ObjetivoItem.resistencia, alvo: 30, faixaMin: 30, faixaMax: 60),
    ItemModelo('cat-rosca-punho', ObjetivoItem.resistencia),
    ItemModelo('cat-extensao-punho', ObjetivoItem.prevencao),
    ItemModelo('cat-pronacao-supinacao', ObjetivoItem.prevencao),
    ItemModelo('cat-farmer-walk', ObjetivoItem.resistencia),
    ItemModelo('cat-remada', ObjetivoItem.forca),
    ItemModelo('cat-face-pull', ObjetivoItem.prevencao),
    ItemModelo('cat-prancha', ObjetivoItem.resistencia),
  ]),
  ModeloFicha(FocoKendo.prevencao, 'Proteção de Aquiles, panturrilha, ombro, punho e lombar.', [
    ItemModelo('cat-panturrilha-excentrica', ObjetivoItem.prevencao),
    ItemModelo('cat-mobilidade-tornozelo', ObjetivoItem.prevencao),
    ItemModelo('cat-face-pull', ObjetivoItem.prevencao),
    ItemModelo('cat-extensao-punho', ObjetivoItem.prevencao),
    ItemModelo('cat-pronacao-supinacao', ObjetivoItem.prevencao),
    ItemModelo('cat-prancha-lateral', ObjetivoItem.prevencao),
    ItemModelo('cat-pallof-press', ObjetivoItem.prevencao),
    ItemModelo('cat-terra-romeno', ObjetivoItem.forca),
  ]),
  ModeloFicha(FocoKendo.core, 'Postura estável no kamae e transferência de força do quadril.', [
    ItemModelo('cat-prancha', ObjetivoItem.resistencia),
    ItemModelo('cat-prancha-lateral', ObjetivoItem.resistencia),
    ItemModelo('cat-pallof-press', ObjetivoItem.resistencia),
    ItemModelo('cat-farmer-walk', ObjetivoItem.resistencia),
    ItemModelo('cat-remada', ObjetivoItem.forca),
    ItemModelo('cat-terra-romeno', ObjetivoItem.forca),
    ItemModelo('cat-agachamento-bulgaro', ObjetivoItem.forca),
    ItemModelo('cat-panturrilha-excentrica', ObjetivoItem.prevencao),
  ]),
];

ModeloFicha modeloDoFoco(FocoKendo foco) => modelosProntos.firstWhere((m) => m.foco == foco);

/// Monta a ficha (ainda não salva) do [modelo] para o [perfil]: troca ou
/// tira exercícios sem o equipamento e corta pela duração da sessão.
FichaCompleta montarFicha(ModeloFicha modelo, PerfilKendoca perfil, {DateTime? agora}) {
  final catalogo = {for (final e in catalogoInicial) e.id: e};
  final limite = exerciciosPorDuracao(perfil.duracaoSessaoMin);
  final fichaId = novoId();
  final escolhidos = <String>{};
  final itens = <ItemFicha>[];
  for (final m in modelo.itens) {
    if (itens.length >= limite) break;
    var id = m.exercicioId;
    if (!temEquipamento(perfil, _requer[id] ?? const {})) {
      final sub = _substituto[id];
      if (sub == null || !temEquipamento(perfil, _requer[sub] ?? const {})) continue;
      id = sub;
    }
    final exercicio = catalogo[id];
    if (exercicio == null || !escolhidos.add(id)) continue;
    // Valores próprios do modelo só valem para o exercício original.
    final proprio = id == m.exercicioId;
    final padrao = PadraoItem.para(m.objetivo, exercicio.tipoMedida);
    final temFaixa = proprio && m.faixaMin != null;
    itens.add(
      ItemFicha(
        id: novoId(),
        fichaId: fichaId,
        exercicioId: id,
        ordem: itens.length,
        objetivo: m.objetivo,
        series: (proprio ? m.series : null) ?? padrao.series,
        alvo: (proprio ? m.alvo : null) ?? padrao.alvo,
        faixaMin: temFaixa ? m.faixaMin : (proprio && m.alvo != null ? null : padrao.faixaMin),
        faixaMax: temFaixa ? m.faixaMax : (proprio && m.alvo != null ? null : padrao.faixaMax),
        descansoS: (proprio ? m.descansoS : null) ?? padrao.descansoS,
      ),
    );
  }
  return FichaCompleta(
    FichaTreino(
      id: fichaId,
      nome: modelo.foco.rotulo,
      foco: modelo.foco,
      origem: OrigemFicha.modelo,
      criadaEm: agora ?? DateTime.now(),
    ),
    itens,
  );
}
