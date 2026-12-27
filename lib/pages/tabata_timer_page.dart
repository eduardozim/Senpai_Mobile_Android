import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../senpai/senpai_servicos.dart';
import '../tabata/tabata_config.dart';
import '../tabata/tabata_sound.dart';
import '../theme/senpai_brand_widgets.dart';
import '../theme/senpai_theme.dart';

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
    SenpaiServicos.instancia.acesso.ocupar(this);
    _start();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WakelockPlus.disable();
    SenpaiServicos.instancia.acesso.desocupar(this);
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
    SenpaiServicos.instancia.acesso.desocupar(this);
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
    SenpaiServicos.instancia.acesso.ocupar(this);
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
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Text('Encerrar treino?',
            style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: const Text('O progresso do treino atual será perdido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CONTINUAR', style: TextStyle(color: SenpAiColors.textoSecundario)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ENCERRAR',
                style: TextStyle(color: SenpAiColors.hanko, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (leave != true && wasRunning) _start();
    return leave == true;
  }

  ({Color bg, Color fg, Color accent, Color cardBg, IconData icon}) _colorsFor(TabataPhaseType? type) {
    switch (type) {
      case TabataPhaseType.work:
        return (
          bg: SenpAiColors.indigoAizome,
          fg: SenpAiColors.washi,
          accent: SenpAiColors.bambuShinai,
          cardBg: SenpAiColors.elevadoEscuro,
          icon: Icons.flash_on_rounded,
        );
      case TabataPhaseType.rest:
        return (
          bg: SenpAiColors.washi,
          fg: SenpAiColors.indigoAizome,
          accent: SenpAiColors.bambuEscuro,
          cardBg: SenpAiColors.superficieClara,
          icon: Icons.self_improvement_rounded,
        );
      case TabataPhaseType.prepare:
        return (
          bg: SenpAiColors.fundoEscuro,
          fg: SenpAiColors.washi,
          accent: SenpAiColors.bambuShinai,
          cardBg: SenpAiColors.menuEscuro,
          icon: Icons.hourglass_top_rounded,
        );
      case TabataPhaseType.setRest:
        return (
          bg: SenpAiColors.menuEscuro,
          fg: SenpAiColors.washi,
          accent: SenpAiColors.bambuShinai,
          cardBg: SenpAiColors.indigoAizome,
          icon: Icons.spa_outlined,
        );
      case null:
        return (
          bg: SenpAiColors.washi,
          fg: SenpAiColors.indigoAizome,
          accent: SenpAiColors.sucesso,
          cardBg: SenpAiColors.superficieClara,
          icon: Icons.emoji_events_outlined,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = _finished ? null : _phases[_phaseIndex];
    final colors = _colorsFor(phase?.type);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmExit()) navigator.pop();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        color: colors.bg,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: colors.fg,
            elevation: 0,
            title: const Text(
              'TIMER DE TREINO',
              style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 1.8, fontSize: 15),
            ),
            centerTitle: true,
          ),
          body: SafeArea(
            child: _finished ? _buildFinished(colors) : _buildRunning(phase!, colors),
          ),
        ),
      ),
    );
  }

  Widget _buildRunning(
    TabataPhase phase,
    ({Color bg, Color fg, Color accent, Color cardBg, IconData icon}) colors,
  ) {
    final index = _phaseIndex;
    final phaseMs = phase.seconds * 1000;
    final remainingMs = _phaseEnds[index] - _elapsedMs;
    final remainingSec = (remainingMs / 1000).ceil();
    final totalRemainingSec = ((_totalMs - _elapsedMs) / 1000).ceil();
    final cfg = widget.config;
    final isLightBg = colors.bg == SenpAiColors.washi;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _info('ROUND', '${phase.round}/${cfg.rounds}', colors, isLightBg)),
              if (cfg.sets > 1) ...[
                const SizedBox(width: 10),
                Expanded(child: _info('SÉRIE', '${phase.set}/${cfg.sets}', colors, isLightBg)),
              ],
              const SizedBox(width: 10),
              Expanded(child: _info('RESTANTE', formatSeconds(totalRemainingSec), colors, isLightBg)),
            ],
          ),
          const Spacer(),
          SenpAiStatusBadge(
            label: phase.label,
            icon: colors.icon,
            color: colors.accent,
            onDark: !isLightBg,
          ),
          const SizedBox(height: 12),
          FittedBox(
            child: Text(
              formatSeconds(remainingSec),
              style: TextStyle(
                color: colors.fg,
                fontSize: 124,
                fontWeight: FontWeight.w700,
                fontFeatures: senpAiTabularFigures,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: SenpAiRadius.borderPill,
            child: LinearProgressIndicator(
              value: phaseMs == 0 ? 1 : 1 - remainingMs / phaseMs,
              minHeight: 8,
              color: colors.accent,
              backgroundColor: colors.fg.withValues(alpha: 0.16),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                iconSize: 44,
                color: colors.fg,
                tooltip: 'Fase anterior',
                icon: const Icon(Icons.skip_previous_rounded),
                onPressed: _previous,
              ),
              IconButton(
                iconSize: 92,
                color: colors.fg,
                tooltip: _running ? 'Pausar' : 'Continuar',
                icon: Icon(_running ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded),
                onPressed: _running ? _pause : _start,
              ),
              IconButton(
                iconSize: 44,
                color: colors.fg,
                tooltip: 'Próxima fase',
                icon: const Icon(Icons.skip_next_rounded),
                onPressed: _next,
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildFinished(({Color bg, Color fg, Color accent, Color cardBg, IconData icon}) colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SenpAiStatusBadge(
              label: 'SESSÃO CONCLUÍDA',
              icon: Icons.check_circle_outline_rounded,
              color: SenpAiColors.sucesso,
            ),
            const SizedBox(height: 24),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: SenpAiColors.sucesso.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(color: SenpAiColors.sucesso.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.emoji_events_outlined, size: 48, color: SenpAiColors.sucesso),
            ),
            const SizedBox(height: 20),
            Text(
              'TREINO CONCLUÍDO',
              style: TextStyle(
                color: colors.fg,
                fontSize: 22,
                letterSpacing: 3,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'お疲れ様でした',
                  style: GoogleFonts.notoSerifJp(
                    color: SenpAiColors.madeiraDojo,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 10),
                const SenpAiHanko(size: 26),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 240,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.replay_rounded, color: SenpAiColors.bambuShinai),
                label: const Text('REPETIR', style: TextStyle(letterSpacing: 1.8, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SenpAiColors.indigoAizome,
                  foregroundColor: SenpAiColors.washi,
                  shape: SenpAiRadius.pillShape,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                onPressed: _restart,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('VOLTAR', style: TextStyle(color: colors.fg, letterSpacing: 1.8, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(
    String label,
    String value,
    ({Color bg, Color fg, Color accent, Color cardBg, IconData icon}) colors,
    bool isLightBg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: SenpAiRadius.borderMd,
        border: Border.all(color: isLightBg ? SenpAiColors.bordaHairline : SenpAiColors.bordaEscura),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: isLightBg ? SenpAiColors.bambuEscuro : SenpAiColors.bambuShinai,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: colors.fg,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFeatures: senpAiTabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
