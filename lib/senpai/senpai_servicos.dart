import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../treino/ia/servico_ia.dart';
import '../treino/treino_servicos.dart';
import 'acesso.dart';
import 'anuncio_camera.dart';
import 'backup_nuvem.dart';
import 'canal_camera.dart';
import 'celular_confiavel.dart';
import 'chave_celular.dart';
import 'cliente_senpai.dart';
import 'cofre.dart';
import 'config_senpai.dart';
import 'conta_senpai.dart';
import 'tarefas_senpai.dart';

/// Ponto único de acesso à integração com o Senpai-MS (F4). O primeiro login
/// precisa do servidor (D-043); depois, o app abre sem ele.
class SenpaiServicos {
  final Cofre cofre;
  final http.Client httpCliente;
  ConfigSenpai _config;

  /// Usuário conectado (null = sem login). As telas escutam.
  final usuario = ValueNotifier<UsuarioSenpai?>(null);

  late final ClienteSenpai cliente = ClienteSenpai(
    config: () => _config,
    cliente: httpCliente,
    token: () => conta.token(),
    aoPerderSessao: () async {
      await conta.esquecer();
      usuario.value = null;
    },
  );
  late final ContaSenpai conta = ContaSenpai(cliente, cofre);

  /// A digital no lugar do código do MFA (D-044).
  late final celular = CelularConfiavel(cliente, cofre, chaveCelular,
      token: () => conta.token(), modelo: aparelhoCamera.modelo, agora: agora);
  final ChaveCelular chaveCelular;

  /// Entrada no app: senha, MFA e tempo sem uso.
  late final acesso = Acesso(
    cofre: cofre,
    conta: conta,
    celular: celular,
    usuario: usuario,
    carregarConta: carregar,
    agora: agora,
    derivar: derivar,
  );
  final DateTime Function()? agora;
  final DerivarSenha? derivar;
  late final tarefas = TarefasSenpai(cliente, intervalo: intervaloTarefas);
  late final ServicoIa ia = ServicoIaSenpai(cliente, tarefas);
  late final backup = BackupNuvem(cliente, () => TreinoServicos.instancia.exportacao);

  /// Este celular como câmera da conta. A câmera pode ser aberta antes de
  /// qualquer tela da conta, então a configuração é lida aqui.
  late final camera = AnuncioCamera(cliente, aparelhoCamera, conectada: () async {
    await carregar();
    return _config.configurado && await conta.conectada();
  });
  final AparelhoCamera aparelhoCamera;

  /// Espera entre as consultas de uma tarefa (curta nos testes).
  final Duration intervaloTarefas;

  SenpaiServicos({
    required this.cofre,
    required http.Client cliente,
    required ConfigSenpai config,
    this.intervaloTarefas = const Duration(seconds: 2),
    this.aparelhoCamera = const CanalCamera(),
    this.chaveCelular = const CanalChaveCelular(),
    this.agora,
    this.derivar,
  })
      : httpCliente = cliente,
        _config = config; // ignore: prefer_initializing_formals

  ConfigSenpai get config => _config;

  static const _chaveUrl = 'senpai.url';
  bool _carregado = false;

  /// Lê o endereço salvo (só em dev e test) e o usuário do cofre.
  Future<void> carregar() async {
    if (_carregado) return;
    _carregado = true;
    if (_config.ambiente.enderecoEditavel) {
      final salvo = (await SharedPreferences.getInstance()).getString(_chaveUrl);
      if (salvo != null && ConfigSenpai.validarUrl(salvo, _config.ambiente) == null) {
        _config = _config.comUrl(Uri.parse(salvo));
      }
    }
    usuario.value = await conta.conectada() ? await conta.usuario() : null;
  }

  /// Troca o servidor (dev e test). Sai da conta, porque a sessão é de outro
  /// servidor.
  Future<void> definirUrl(String texto) async {
    final url = Uri.parse(texto.trim());
    if (url == _config.urlBase) return;
    // O registro da digital é do servidor antigo.
    await celular.desligar();
    await sair();
    await backup.esquecer();
    _config = _config.comUrl(url);
    await (await SharedPreferences.getInstance()).setString(_chaveUrl, url.toString());
  }

  Future<void> sair() async {
    await conta.sair();
    usuario.value = null;
  }

  /// Para trocar de conta: apaga os treinos, os ajustes e a sessão. Fica só o
  /// endereço do servidor.
  Future<void> apagarDadosLocais() async {
    await TreinoServicos.instancia.banco.apagarTudo();
    final p = await SharedPreferences.getInstance();
    for (final c in p.getKeys().where((c) => c != _chaveUrl)) {
      await p.remove(c);
    }
    try {
      // Backups e planilhas exportados ficam no cache.
      await for (final f in (await getTemporaryDirectory()).list()) {
        await f.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('Limpar o cache: ${e.runtimeType}');
    }
    await acesso.esquecerDono();
  }

  static SenpaiServicos? _instancia;
  static SenpaiServicos get instancia => _instancia ??=
      SenpaiServicos(cofre: const CofreSeguro(), cliente: http.Client(), config: ConfigSenpai.doBuild());

  @visibleForTesting
  static void usar(SenpaiServicos? servicos) => _instancia = servicos;
}
