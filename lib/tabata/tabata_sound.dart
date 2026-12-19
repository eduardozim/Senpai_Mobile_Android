import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bipes do timer via ToneGenerator nativo (MainActivity), sem pacotes extras.
class TabataSound {
  static const _channel = MethodChannel('com.senpai.senpaimobile/sound');

  /// Bipe curto: contagem regressiva (3, 2, 1).
  static Future<void> short() => _beep(150);

  /// Bipe longo: início de uma nova fase.
  static Future<void> long() => _beep(600);

  /// Sequência de fim de treino.
  static Future<void> finish() async {
    for (var i = 0; i < 3; i++) {
      await _beep(300);
      await Future.delayed(const Duration(milliseconds: 400));
    }
  }

  static Future<void> _beep(int durationMs) async {
    HapticFeedback.heavyImpact();
    try {
      await _channel.invokeMethod('beep', {'durationMs': durationMs});
    } on PlatformException catch (e) {
      debugPrint('Erro ao tocar bipe: ${e.message}');
    } on MissingPluginException {
      // Plataforma sem implementação nativa (ex.: testes): ignora.
    }
  }
}
