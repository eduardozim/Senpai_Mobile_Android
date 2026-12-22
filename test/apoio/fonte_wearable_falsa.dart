import 'package:senpaimobile/treino/modelos/wearable.dart';
import 'package:senpaimobile/treino/wearable/fonte_wearable.dart';

/// Fonte de wearable para os testes: devolve amostras a cada [passo] no
/// período pedido, com a FC de [bpm] (pelo índice da amostra).
class FonteWearableFalsa implements FonteWearable {
  DisponibilidadeWearable estado;
  bool permissao;
  bool concedeAoPedir;
  ErroWearable? erro;
  bool semDados;
  double? calorias;
  Duration passo;
  int Function(int indice) bpm;
  int leituras = 0, pedidos = 0, instalacoes = 0;

  FonteWearableFalsa({
    this.estado = DisponibilidadeWearable.disponivel,
    this.permissao = true,
    this.concedeAoPedir = true,
    this.erro,
    this.semDados = false,
    this.calorias = 250,
    this.passo = const Duration(seconds: 30),
    int Function(int indice)? bpm,
  }) : bpm = bpm ?? ((i) => 100 + (i % 8) * 10);

  @override
  String get id => 'falsa';

  @override
  Future<DisponibilidadeWearable> disponibilidade() async => estado;

  @override
  Future<void> instalar() async => instalacoes++;

  @override
  Future<bool> temPermissao() async => permissao;

  @override
  Future<bool> pedirPermissao() async {
    pedidos++;
    if (concedeAoPedir) permissao = true;
    return permissao;
  }

  @override
  Future<LeituraFc> ler(DateTime inicio, DateTime fim) async {
    leituras++;
    if (erro != null) throw erro!;
    if (semDados) return const LeituraFc([]);
    final amostras = <AmostraFc>[];
    var i = 0;
    for (var t = inicio; !t.isAfter(fim); t = t.add(passo)) {
      amostras.add(AmostraFc(t, bpm(i++)));
    }
    return LeituraFc(amostras, caloriasAtivas: calorias);
  }
}
