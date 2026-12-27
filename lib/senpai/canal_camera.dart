import 'package:flutter/services.dart';

import 'anuncio_camera.dart';
import 'senpai_servicos.dart';

/// Ligação com a tela nativa da câmera (`RtspCameraActivity`): ela avisa o
/// que mudou, e o lado Flutter, que guarda a sessão, fala com o Senpai-MS.
class CanalCamera implements AparelhoCamera {
  const CanalCamera();
  static const canal = MethodChannel('com.senpai.senpaimobile/rtsp');

  @override
  Future<String> id() async => (await canal.invokeMethod<String>('idDaCamera'))!;

  @override
  Future<String> modelo() async => await canal.invokeMethod<String>('modeloDoAparelho') ?? '';

  /// Abre a câmera e passa a anunciá-la na conta.
  static Future<void> abrir() async {
    final anuncio = SenpaiServicos.instancia.camera;
    canal.setMethodCallHandler((chamada) async {
      if (chamada.method != 'cameraMudou') throw MissingPluginException();
      final a = (chamada.arguments as Map).cast<String, Object?>();
      final estado = EstadoCamera.values.where((e) => e.name == a['estado']).firstOrNull;
      final acesso = SenpaiServicos.instancia.acesso;
      if (estado == null) {
        acesso.desocupar(canal);
      } else {
        acesso.ocupar(canal, semLimite: estado == EstadoCamera.pronta);
      }
      // Sem esperar o servidor: a tela nativa não depende da resposta.
      anuncio.mudar(estado == null ? null : CameraLigada(estado, a['ip'] as String, a['porta'] as int)).ignore();
    });
    void mostrar() => canal.invokeMethod<void>('situacaoNaConta', anuncio.situacao.value).ignore();
    anuncio.situacao.removeListener(_mostrar ?? mostrar);
    _mostrar = mostrar;
    anuncio.situacao.addListener(mostrar);
    await canal.invokeMethod<void>('openRtspCamera');
  }

  static VoidCallback? _mostrar;
}
