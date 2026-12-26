import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cliente_senpai.dart';
import 'erros_senpai.dart';
import 'rotas_senpai.dart';

enum EstadoCamera { pronta, pausada }

/// O que a tela da câmera transmite agora. O endereço muda com a rede.
class CameraLigada {
  final EstadoCamera estado;
  final String ip;
  final int porta;
  const CameraLigada(this.estado, this.ip, this.porta);

  /// Sem Wi-Fi, a tela nativa informa 0.0.0.0: não há o que anunciar.
  bool get temRede => ip.isNotEmpty && ip != '0.0.0.0';
}

/// O que o aparelho sabe de si: o identificador da câmera e o modelo.
abstract interface class AparelhoCamera {
  /// UUID sorteado na instalação, nunca um identificador do aparelho.
  Future<String> id();
  Future<String> modelo();
}

/// Anuncia este celular na conta enquanto a câmera está ligada (M7 a M9,
/// F08-08f do Senpai-MS), para a luta ao vivo usá-lo sem ninguém digitar o
/// endereço. É um extra: sem conta ou sem servidor, o vídeo segue igual.
///
/// Só um pedido por vez, sempre com o estado mais novo. Assim, um anúncio
/// atrasado não chega depois do desligamento e a câmera não volta à lista.
class AnuncioCamera {
  final ClienteSenpai _cliente;
  final Future<bool> Function() _conectada;
  final AparelhoCamera _aparelho;

  AnuncioCamera(this._cliente, this._aparelho, {required Future<bool> Function() conectada})
      : _conectada = conectada; // ignore: prefer_initializing_formals

  static const nomeMaximo = 40;
  static const _chaveNome = 'senpai.camera.nome';
  static const _tempoLimite = Duration(seconds: 8);
  static const _novaTentativa = Duration(seconds: 5);
  static const _renovacaoPadrao = Duration(seconds: 15);

  static const conectando = 'Conectando ao SenpAI...';
  static const pronta = 'Pronta: escolha este celular no computador';
  static const emUso = 'Em uso na luta';
  static const semConexao = 'Sem conexão com o SenpAI';
  static const semConta = 'Entre na sua conta';

  /// Frase mostrada na tela da câmera; vazia com a câmera desligada.
  final situacao = ValueNotifier<String>('');

  CameraLigada? _camera;
  bool _anunciada = false;
  bool _trabalhando = false;
  bool _mudou = false;
  Timer? _proxima;
  Duration _renovar = _renovacaoPadrao;

  /// A câmera ligou, pausou, voltou ou trocou de endereço; null = desligou.
  Future<void> mudar(CameraLigada? camera) async {
    if (_camera == null && camera != null) situacao.value = conectando;
    _camera = camera;
    if (camera == null) situacao.value = '';
    await _sincronizar();
  }

  Future<void> _sincronizar() async {
    _mudou = true;
    if (_trabalhando) return;
    _trabalhando = true;
    _proxima?.cancel();
    Duration? espera;
    try {
      while (_mudou) {
        _mudou = false;
        final camera = _camera;
        espera = camera == null ? await _desligar() : await _anunciar(camera);
      }
    } finally {
      _trabalhando = false;
    }
    if (espera != null) _proxima = Timer(espera, _sincronizar);
  }

  /// Devolve em quanto tempo anunciar de novo; null = só na próxima mudança.
  Future<Duration?> _anunciar(CameraLigada camera) async {
    try {
      if (!await _conectada()) {
        _mostrar(semConta);
        return null;
      }
      if (!camera.temRede) {
        _mostrar(semConexao);
        return null;
      }
      final corpo = {'nome': await nome(), 'estado': camera.estado.name, 'ip': camera.ip, 'porta': camera.porta};
      // Antes da resposta: num tempo esgotado, o servidor pode ter recebido.
      _anunciada = true;
      final r = await _cliente
          .chamar(RotasSenpai.anunciarCamera, parametros: {'camera_id': await _aparelho.id()}, json: corpo)
          .timeout(_tempoLimite);
      final segundos = r.json['renovar_em_s'];
      _renovar = segundos is int && segundos > 0 ? Duration(seconds: segundos) : _renovacaoPadrao;
      _mostrar(r.json['em_uso'] == true
          ? emUso
          : camera.estado == EstadoCamera.pronta
              ? pronta
              : conectando);
      return _renovar;
    } on TimeoutException {
      _mostrar(semConexao);
      return _novaTentativa;
    } on ErroSenpai catch (e) {
      _mostrar(_frase(e));
      return switch (e.tipo) {
        // A sessão acabou: só um novo login resolve.
        TipoErroSenpai.naoAutenticado => null,
        TipoErroSenpai.semConexao || TipoErroSenpai.tempoEsgotado => _novaTentativa,
        _ => e.repetirEm ?? _renovar,
      };
    } catch (e) {
      // Cofre ou preferências ilegíveis: o vídeo não pode depender disso.
      debugPrint('Anúncio da câmera: ${e.runtimeType}');
      _mostrar(semConexao);
      return _renovar;
    }
  }

  Future<Duration?> _desligar() async {
    if (!_anunciada) return null;
    _anunciada = false;
    try {
      await _cliente
          .chamar(RotasSenpai.desligarCamera, parametros: {'camera_id': await _aparelho.id()})
          .timeout(_tempoLimite);
    } catch (e) {
      // Sem servidor, a câmera sai da lista sozinha quando o anúncio vence.
      debugPrint('Desligar a câmera: ${e.runtimeType}');
    }
    return null;
  }

  void _mostrar(String frase) {
    if (_camera != null) situacao.value = frase;
  }

  static String _frase(ErroSenpai e) => switch (e.codigo) {
        'limite-cameras' => 'A conta já tem 4 celulares ligados',
        'endereco-recusado' => 'O SenpAI não aceita câmeras desta rede Wi-Fi',
        'so-no-app' => 'O SenpAI está sem o acesso do app ligado',
        'conta-suspensa' => 'Esta conta está suspensa',
        'entrada-invalida' => 'O SenpAI recusou os dados deste celular',
        _ => e.tipo == TipoErroSenpai.naoAutenticado ? semConta : semConexao,
      };

  /// Nome deste celular na lista; o padrão é o modelo, sem o nome da pessoa.
  Future<String> nome() async {
    final salvo = (await SharedPreferences.getInstance()).getString(_chaveNome);
    if (salvo != null) return salvo;
    final modelo = limparNome(await _aparelho.modelo());
    return modelo.isEmpty ? 'Celular' : modelo;
  }

  /// Vazio volta ao padrão. Vale a partir do próximo anúncio.
  Future<void> definirNome(String texto) async {
    final p = await SharedPreferences.getInstance();
    final limpo = limparNome(texto);
    if (limpo.isEmpty) {
      await p.remove(_chaveNome);
    } else {
      await p.setString(_chaveNome, limpo);
    }
  }

  /// O mesmo que o servidor aceita: sem caracteres de controle, espaços
  /// simples e até 40 caracteres (contados como lá, por código Unicode).
  static String limparNome(String texto) {
    final visivel = texto.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'\p{C}', unicode: true), '').trim();
    return String.fromCharCodes(visivel.runes.take(nomeMaximo)).trim();
  }
}
