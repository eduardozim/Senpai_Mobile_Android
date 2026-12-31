import 'avisos/agendador_avisos.dart';
import 'avisos/servico_avisos.dart';
import 'dados/banco.dart';
import 'dados/desempenho_repositorio.dart';
import 'dados/dor_repositorio.dart';
import 'dados/evolucao_repositorio.dart';
import 'dados/exercicio_repositorio.dart';
import 'dados/exportacao_repositorio.dart';
import 'dados/fc_repositorio.dart';
import 'dados/ficha_repositorio.dart';
import 'dados/kendo_repositorio.dart';
import 'dados/sessao_repositorio.dart';
import 'dados/sugestao_repositorio.dart';
import 'wearable/fonte_wearable.dart';
import 'wearable/health_connect.dart';
import 'wearable/servico_fc.dart';

/// Ponto único de acesso ao banco e aos repositórios do módulo.
///
/// O banco é aberto na primeira vez que alguém usa [instancia]. Nos testes,
/// chame [usar] com um banco em memória antes de montar as telas.
class TreinoServicos {
  final BancoTreino banco;
  late final exercicios = ExercicioRepositorio(banco);
  late final fichas = FichaRepositorio(banco);
  late final sessoes = SessaoRepositorio(banco);
  late final sugestoes = SugestaoRepositorio(banco);
  late final dores = DorRepositorio(banco);
  late final evolucao = EvolucaoRepositorio(banco);
  late final exportacao = ExportacaoRepositorio(banco);
  late final kendo = KendoRepositorio(banco);
  late final desempenho = DesempenhoRepositorio(banco);
  late final resumosFc = FcRepositorio(banco);

  /// Fonte de wearable (Health Connect). Nos testes, passe uma falsa.
  final FonteWearable? wearable;
  late final fc = ServicoFc(wearable ?? FonteHealthConnect(), resumosFc, kendo);

  /// Onde os avisos são agendados (Android). Nos testes, passe um falso.
  final AgendadorAvisos? agendador;
  late final avisos = ServicoAvisos(agendador ?? AgendadorAndroid(), banco, sessoes, kendo);

  TreinoServicos(this.banco, {this.wearable, this.agendador});

  static TreinoServicos? _instancia;
  static TreinoServicos get instancia => _instancia ??= TreinoServicos(BancoTreino());

  static void usar(TreinoServicos servicos) => _instancia = servicos;
}
