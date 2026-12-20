import 'dados/banco.dart';
import 'dados/desempenho_repositorio.dart';
import 'dados/dor_repositorio.dart';
import 'dados/evolucao_repositorio.dart';
import 'dados/exercicio_repositorio.dart';
import 'dados/exportacao_repositorio.dart';
import 'dados/ficha_repositorio.dart';
import 'dados/kendo_repositorio.dart';
import 'dados/sessao_repositorio.dart';
import 'dados/sugestao_repositorio.dart';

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

  TreinoServicos(this.banco);

  static TreinoServicos? _instancia;
  static TreinoServicos get instancia => _instancia ??= TreinoServicos(BancoTreino());

  static void usar(TreinoServicos servicos) => _instancia = servicos;
}
