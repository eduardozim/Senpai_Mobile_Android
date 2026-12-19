import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../tabata/tabata_config.dart';
import '../tabata/tabata_sound.dart';

/// Timer do Tabata em execução.
class TabataTimerPage extends StatefulWidget {
  final TabataConfig config;

  const TabataTimerPage({super.key, required this.config});

  @override
  State<TabataTimerPage> createState() => _TabataTimerPageState();
}

class _TabataTimerPageState extends State<TabataTimerPage> {
  late final List<TabataPhase> _phases;

  /// Fim acumulado (ms) de cada fase: _phaseEnds[i] = soma das durações até i.
  late final List<int> _phaseEnds;
  late final int _totalMs;

  final Stopwatch _stopwatch = Stopwatch();

  /// Ajuste aplicado ao cronômetro ao pular/voltar fases.
  int _offsetMs = 0;
  Timer? _ticker;

  int _lastPhaseIndex = -1;
  int _lastBeepSecond = -1;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _phases = widget.config.buildPhases();
    var acc = 0;
    _phaseEnds = [
      for (final p in _phases) acc += p.seconds * 1000,
    ];
    _totalMs = acc;
    WakelockPlus.enable();
    _start();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  int get _elapsedMs => _stopwatch.elapsedMilliseconds + _offsetMs;

  int get _phaseIndex {
    final elapsed = _elapsedMs;
    for (var i = 0; i < _phaseEnds.length; i++) {
      if (elapsed < _phaseEnds[i]) return i;
    }
    return _phases.length - 1;
  }

  int _phaseStartMs(int index) => index == 0 ? 0 : _phaseEnds[index - 1];

  bool get _running => _stopwatch.isRunning;

  void _start() {
    if (_finished) return;
    _stopwatch.start();
    _ticker ??= Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    _tick();
  }

  void _pause() {
    _stopwatch.stop();
    setState(() {});
  }

  void _tick() {
    if (!mounted) return;

    if (_elapsedMs >= _totalMs) {
      _finish();
      return;
    }

    final index = _phaseIndex;
    final remainingSec = ((_phaseEnds[index] - _elapsedMs) / 1000).ceil();

    if (index != _lastPhaseIndex) {
      _lastPhaseIndex = index;
      _lastBeepSecond = -1;
      TabataSound.long();
    } else if (remainingSec <= 3 && remainingSec >= 1 && remainingSec != _lastBeepSecond) {
      _lastBeepSecond = remainingSec;
      TabataSound.short();
    }

    setState(() {});
  }

  void _finish() {
    _ticker?.cancel();
    _ticker = null;
    _stopwatch.stop();
    _offsetMs = _totalMs - _stopwatch.elapsedMilliseconds;
    setState(() => _finished = true);
    TabataSound.finish();
  }

  void _jumpTo(int index) {
    _offsetMs = _phaseStartMs(index) - _stopwatch.elapsedMilliseconds;
    _lastPhaseIndex = -1; // força o bipe de início de fase
    if (_running) {
      _tick();
    } else {
      _lastPhaseIndex = index; // pausado: sem bipe, só atualiza a tela
      setState(() {});
    }
  }

  void _next() {
    if (_finished) return;
    final index = _phaseIndex;
    if (index + 1 >= _phases.length) {
      _finish();
    } else {
      _jumpTo(index + 1);
    }
  }

  void _previous() {
    if (_finished) return;
    final index = _phaseIndex;
    // Nos primeiros 2s da fase, volta para a anterior; senão reinicia a atual.
    final intoPhase = _elapsedMs - _phaseStartMs(index);
    _jumpTo(intoPhase < 2000 && index > 0 ? index - 1 : index);
  }

  void _restart() {
    _stopwatch
      ..stop()
      ..reset();
    _offsetMs = 0;
    _lastPhaseIndex = -1;
    _lastBeepSecond = -1;
    setState(() => _finished = false);
    _start();
  }

  Future<bool> _confirmExit() async {
    if (_finished || _elapsedMs == 0) return true;
    final wasRunning = _running;
    _pause();
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: const Text('Encerrar treino?'),
        content: const Text('O progresso do treino atual será perdido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CONTINUAR', style: TextStyle(color: Colors.black)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ENCERRAR', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
    if (leave != true && wasRunning) _start();
    return leave == true;
  }

  ({Color bg, Color fg}) _colorsFor(TabataPhaseType? type) {
    switch (type) {
      case TabataPhaseType.work:
        return (bg: Colors.black, fg: Colors.white);
      case TabataPhaseType.rest:
        return (bg: Colors.white, fg: Colors.black);
      case TabataPhaseType.prepare:
        return (bg: Colors.grey.shade300, fg: Colors.black);
      case TabataPhaseType.setRest:
        return (bg: Colors.grey.shade700, fg: Colors.white);
      case null:
        return (bg: Colors.white, fg: Colors.black);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = _finished ? null : _phases[_phaseIndex];
    final colors = _colorsFor(phase?.type);
    final fg = colors.fg;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmExit() && context.mounted) Navigator.of(context).pop();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: colors.bg,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: fg,
            title: const Text(
              'TIMER DE TREINO',
              style: TextStyle(fontWeight: FontWeight.w300, letterSpacing: 2),
            ),
            centerTitle: true,
          ),
          body: SafeArea(
            child: _finished ? _buildFinished(fg) : _buildRunning(phase!, fg),
          ),
        ),
      ),
    );
  }

  Widget _buildRunning(TabataPhase phase, Color fg) {
    final index = _phaseIndex;
    final phaseMs = phase.seconds * 1000;
    final remainingMs = _phaseEnds[index] - _elapsedMs;
    final remainingSec = (remainingMs / 1000).ceil();
    final totalRemainingSec = ((_totalMs - _elapsedMs) / 1000).ceil();
    final cfg = widget.config;
    final tabular = const [FontFeature.tabularFigures()];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _info('ROUND', '${phase.round}/${cfg.rounds}', fg),
              if (cfg.sets > 1) _info('SÉRIE', '${phase.set}/${cfg.sets}', fg),
              _info('RESTANTE', formatSeconds(totalRemainingSec), fg),
            ],
          ),
          const Spacer(),
          Text(
            phase.label,
            style: TextStyle(
              color: fg,
              fontSize: 36,
              fontWeight: FontWeight.w300,
              letterSpacing: 8,
            ),
          ),
          FittedBox(
            child: Text(
              formatSeconds(remainingSec),
              style: TextStyle(
                color: fg,
                fontSize: 120,
                fontWeight: FontWeight.bold,
                fontFeatures: tabular,
              ),
            ),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: phaseMs == 0 ? 1 : 1 - remainingMs / phaseMs,
            minHeight: 6,
            color: fg,
            backgroundColor: fg.withValues(alpha: 0.15),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                iconSize: 48,
                color: fg,
                tooltip: 'Fase anterior',
                icon: const Icon(Icons.skip_previous),
                onPressed: _previous,
              ),
              IconButton(
                iconSize: 96,
                color: fg,
                tooltip: _running ? 'Pausar' : 'Continuar',
                icon: Icon(_running ? Icons.pause_circle_filled : Icons.play_circle_filled),
                onPressed: _running ? _pause : _start,
              ),
              IconButton(
                iconSize: 48,
                color: fg,
                tooltip: 'Próxima fase',
                icon: const Icon(Icons.skip_next),
                onPressed: _next,
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildFinished(Color fg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_events_outlined, size: 96, color: fg),
          const SizedBox(height: 16),
          Text(
            'TREINO CONCLUÍDO',
            style: TextStyle(color: fg, fontSize: 24, letterSpacing: 4, fontWeight: FontWeight.w300),
          ),
          const SizedBox(height: 8),
          Text(
            'お疲れ様でした',
            style: TextStyle(color: fg.withValues(alpha: 0.6), fontSize: 18),
          ),
          const SizedBox(height: 40),
          OutlinedButton.icon(
            icon: const Icon(Icons.replay),
            label: const Text('REPETIR', style: TextStyle(letterSpacing: 2)),
            style: OutlinedButton.styleFrom(
              foregroundColor: fg,
              side: BorderSide(color: fg),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
            onPressed: _restart,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('VOLTAR', style: TextStyle(color: fg, letterSpacing: 2)),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value, Color fg) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: fg.withValues(alpha: 0.6), fontSize: 12, letterSpacing: 2)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: fg,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
