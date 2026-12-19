/// Modelo e lógica pura do Tabata (sem dependência de Flutter UI),
/// para poder ser testado isoladamente.
library;

enum TabataPhaseType { prepare, work, rest, setRest }

class TabataPhase {
  final TabataPhaseType type;
  final int seconds;

  /// Round atual (1-based) dentro da série.
  final int round;

  /// Série atual (1-based).
  final int set;

  const TabataPhase({
    required this.type,
    required this.seconds,
    required this.round,
    required this.set,
  });

  String get label {
    switch (type) {
      case TabataPhaseType.prepare:
        return 'PREPARAR';
      case TabataPhaseType.work:
        return 'TRABALHO';
      case TabataPhaseType.rest:
        return 'DESCANSO';
      case TabataPhaseType.setRest:
        return 'INTERVALO';
    }
  }
}

class TabataConfig {
  final int prepareSeconds;
  final int workSeconds;
  final int restSeconds;
  final int rounds;
  final int sets;
  final int setRestSeconds;

  /// Protocolo clássico: 20s de esforço / 10s de descanso x 8 rounds.
  const TabataConfig({
    this.prepareSeconds = 10,
    this.workSeconds = 20,
    this.restSeconds = 10,
    this.rounds = 8,
    this.sets = 1,
    this.setRestSeconds = 60,
  });

  // Limites usados pela tela e pela leitura do armazenamento.
  static const prepareRange = (min: 0, max: 120);
  static const workRange = (min: 5, max: 600);
  static const restRange = (min: 0, max: 600);
  static const roundsRange = (min: 1, max: 50);
  static const setsRange = (min: 1, max: 20);
  static const setRestRange = (min: 0, max: 600);

  Map<String, dynamic> toJson() => {
        'prepareSeconds': prepareSeconds,
        'workSeconds': workSeconds,
        'restSeconds': restSeconds,
        'rounds': rounds,
        'sets': sets,
        'setRestSeconds': setRestSeconds,
      };

  /// Campos ausentes ou inválidos caem no padrão; valores fora da faixa são limitados.
  factory TabataConfig.fromJson(Map<String, dynamic> json) {
    const d = TabataConfig();
    int read(String key, int fallback, ({int min, int max}) range) {
      final v = json[key];
      final n = v is num ? v.toInt() : fallback;
      return n.clamp(range.min, range.max);
    }

    return TabataConfig(
      prepareSeconds: read('prepareSeconds', d.prepareSeconds, prepareRange),
      workSeconds: read('workSeconds', d.workSeconds, workRange),
      restSeconds: read('restSeconds', d.restSeconds, restRange),
      rounds: read('rounds', d.rounds, roundsRange),
      sets: read('sets', d.sets, setsRange),
      setRestSeconds: read('setRestSeconds', d.setRestSeconds, setRestRange),
    );
  }

  /// Resumo curto, ex.: "20s / 10s x 8 · 04:10".
  String get summary {
    final series = sets > 1 ? ' · $sets séries' : '';
    return '${workSeconds}s / ${restSeconds}s x $rounds$series · ${formatSeconds(totalSeconds)}';
  }

  @override
  bool operator ==(Object other) =>
      other is TabataConfig &&
      other.prepareSeconds == prepareSeconds &&
      other.workSeconds == workSeconds &&
      other.restSeconds == restSeconds &&
      other.rounds == rounds &&
      other.sets == sets &&
      other.setRestSeconds == setRestSeconds;

  @override
  int get hashCode => Object.hash(
      prepareSeconds, workSeconds, restSeconds, rounds, sets, setRestSeconds);

  TabataConfig copyWith({
    int? prepareSeconds,
    int? workSeconds,
    int? restSeconds,
    int? rounds,
    int? sets,
    int? setRestSeconds,
  }) {
    return TabataConfig(
      prepareSeconds: prepareSeconds ?? this.prepareSeconds,
      workSeconds: workSeconds ?? this.workSeconds,
      restSeconds: restSeconds ?? this.restSeconds,
      rounds: rounds ?? this.rounds,
      sets: sets ?? this.sets,
      setRestSeconds: setRestSeconds ?? this.setRestSeconds,
    );
  }

  /// Sequência completa de fases. Não há descanso depois do último round
  /// de uma série: entre séries entra o intervalo, e no fim do treino nada.
  List<TabataPhase> buildPhases() {
    final phases = <TabataPhase>[];
    if (prepareSeconds > 0) {
      phases.add(TabataPhase(
        type: TabataPhaseType.prepare,
        seconds: prepareSeconds,
        round: 1,
        set: 1,
      ));
    }
    for (var s = 1; s <= sets; s++) {
      for (var r = 1; r <= rounds; r++) {
        phases.add(TabataPhase(
          type: TabataPhaseType.work,
          seconds: workSeconds,
          round: r,
          set: s,
        ));
        final lastRound = r == rounds;
        final lastSet = s == sets;
        if (!lastRound && restSeconds > 0) {
          phases.add(TabataPhase(
            type: TabataPhaseType.rest,
            seconds: restSeconds,
            round: r,
            set: s,
          ));
        } else if (lastRound && !lastSet && setRestSeconds > 0) {
          phases.add(TabataPhase(
            type: TabataPhaseType.setRest,
            seconds: setRestSeconds,
            round: r,
            set: s,
          ));
        }
      }
    }
    return phases;
  }

  int get totalSeconds =>
      buildPhases().fold(0, (sum, p) => sum + p.seconds);
}

/// Perfil de configuração salvo pelo usuário.
class TabataProfile {
  final String id;
  final String name;
  final TabataConfig config;

  const TabataProfile({required this.id, required this.name, required this.config});

  TabataProfile copyWith({String? name, TabataConfig? config}) =>
      TabataProfile(id: id, name: name ?? this.name, config: config ?? this.config);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'config': config.toJson()};

  /// Retorna null se o registro não tiver id/nome válidos.
  static TabataProfile? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final config = json['config'];
    if (id is! String || id.isEmpty || name is! String || name.trim().isEmpty) {
      return null;
    }
    return TabataProfile(
      id: id,
      name: name.trim(),
      config: config is Map<String, dynamic>
          ? TabataConfig.fromJson(config)
          : const TabataConfig(),
    );
  }
}

String formatSeconds(int totalSeconds) {
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
