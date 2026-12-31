import 'package:senpaimobile/treino/avisos/agendador_avisos.dart';
import 'package:senpaimobile/treino/avisos/plano_avisos.dart';

/// Guarda os avisos em memória e permite "tocar" num deles.
class AgendadorFalso implements AgendadorAvisos {
  final avisos = <int, AvisoTreino>{};
  int pedidos = 0;
  late void Function() tocar;

  @override
  Future<void> iniciar(void Function() aoTocar) async {
    tocar = aoTocar;
  }

  @override
  Future<void> pedirPermissao() async => pedidos++;

  @override
  Future<Set<int>> agendados() async => avisos.keys.toSet();

  @override
  Future<void> agendar(AvisoTreino aviso) async => avisos[aviso.id] = aviso;

  @override
  Future<void> cancelar(int id) async => avisos.remove(id);
}
