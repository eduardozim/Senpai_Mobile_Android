import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/tabata/tabata_config.dart';

void main() {
  test('Tabata clássico: preparo + 8 trabalhos + 7 descansos = 4min10s', () {
    const cfg = TabataConfig();
    final phases = cfg.buildPhases();

    expect(phases.first.type, TabataPhaseType.prepare);
    expect(phases.where((p) => p.type == TabataPhaseType.work).length, 8);
    expect(phases.where((p) => p.type == TabataPhaseType.rest).length, 7);
    expect(phases.last.type, TabataPhaseType.work);
    expect(cfg.totalSeconds, 10 + 8 * 20 + 7 * 10);
  });

  test('Várias séries usam intervalo entre séries, sem descanso no fim', () {
    const cfg = TabataConfig(prepareSeconds: 0, rounds: 2, sets: 3, setRestSeconds: 30);
    final types = cfg.buildPhases().map((p) => p.type).toList();

    expect(types, [
      TabataPhaseType.work, TabataPhaseType.rest, TabataPhaseType.work, TabataPhaseType.setRest,
      TabataPhaseType.work, TabataPhaseType.rest, TabataPhaseType.work, TabataPhaseType.setRest,
      TabataPhaseType.work, TabataPhaseType.rest, TabataPhaseType.work,
    ]);
  });

  test('Fases com tempo zero são omitidas', () {
    const cfg = TabataConfig(prepareSeconds: 0, restSeconds: 0, rounds: 3);
    final phases = cfg.buildPhases();

    expect(phases.length, 3);
    expect(phases.every((p) => p.type == TabataPhaseType.work), isTrue);
  });

  test('formatSeconds', () {
    expect(formatSeconds(0), '00:00');
    expect(formatSeconds(250), '04:10');
  });

  group('Serialização', () {
    test('ida e volta preserva a configuração', () {
      const cfg = TabataConfig(prepareSeconds: 5, workSeconds: 45, restSeconds: 15, rounds: 6, sets: 3, setRestSeconds: 90);
      expect(TabataConfig.fromJson(cfg.toJson()), cfg);
    });

    test('campos ausentes ou inválidos usam o padrão', () {
      final cfg = TabataConfig.fromJson({'workSeconds': 'abc', 'rounds': 4});
      expect(cfg, const TabataConfig(rounds: 4));
    });

    test('valores fora da faixa são limitados', () {
      final cfg = TabataConfig.fromJson({'workSeconds': 1, 'rounds': 999, 'restSeconds': -10});
      expect(cfg.workSeconds, TabataConfig.workRange.min);
      expect(cfg.rounds, TabataConfig.roundsRange.max);
      expect(cfg.restSeconds, 0);
    });

    test('perfil sem id ou nome é descartado', () {
      expect(TabataProfile.fromJson({'id': '', 'name': 'X'}), isNull);
      expect(TabataProfile.fromJson({'id': '1', 'name': '  '}), isNull);
      final p = TabataProfile.fromJson({'id': '1', 'name': ' Kumite ', 'config': {'workSeconds': 120}});
      expect(p!.name, 'Kumite');
      expect(p.config.workSeconds, 120);
    });
  });
}
