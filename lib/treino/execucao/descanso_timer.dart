import 'dart:async';

import 'package:flutter/foundation.dart';

/// Contagem regressiva do descanso entre séries.
///
/// [tick] é público para os testes avançarem o tempo sem esperar.
class DescansoTimer extends ChangeNotifier {
  /// Chamado em 3, 2 e 1 segundos restantes.
  final VoidCallback? onContagem;

  /// Chamado quando o descanso termina sozinho (não ao pular).
  final VoidCallback? onFim;

  DescansoTimer({this.onContagem, this.onFim});

  Timer? _timer;
  int _total = 0;
  int _restante = 0;

  int get total => _total;
  int get restante => _restante;
  bool get ativo => _restante > 0;

  /// Fração já passada (0 a 1), para a barra de progresso.
  double get progresso => _total == 0 ? 0 : 1 - _restante / _total;

  void iniciar(int segundos) {
    _timer?.cancel();
    if (segundos <= 0) {
      pular();
      return;
    }
    _total = segundos;
    _restante = segundos;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    notifyListeners();
  }

  void tick() {
    if (!ativo) return;
    _restante--;
    if (_restante > 0 && _restante <= 3) onContagem?.call();
    if (_restante == 0) {
      _timer?.cancel();
      _timer = null;
      onFim?.call();
    }
    notifyListeners();
  }

  void adicionar(int segundos) {
    if (!ativo) return;
    _restante += segundos;
    _total += segundos;
    notifyListeners();
  }

  void pular() {
    _timer?.cancel();
    _timer = null;
    _restante = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
