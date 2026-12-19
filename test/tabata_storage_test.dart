import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/tabata/tabata_config.dart';
import 'package:senpaimobile/tabata/tabata_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TabataStorage storage;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    storage = TabataStorage();
  });

  test('sem dados salvos retorna o padrão e nenhum perfil', () async {
    expect(await storage.loadLastConfig(), const TabataConfig());
    expect(await storage.loadProfiles(), isEmpty);
    expect(await storage.loadActiveProfileId(), isNull);
  });

  test('salva e carrega a última configuração', () async {
    const cfg = TabataConfig(workSeconds: 30, rounds: 10);
    await storage.saveLastConfig(cfg);
    expect(await TabataStorage().loadLastConfig(), cfg);
  });

  test('salva, lista ordenado, substitui pelo id e exclui perfis', () async {
    await storage.saveProfile(const TabataProfile(id: 'a', name: 'zazen', config: TabataConfig()));
    await storage.saveProfile(const TabataProfile(id: 'b', name: 'Kumite', config: TabataConfig(workSeconds: 120)));
    expect((await storage.loadProfiles()).map((p) => p.name), ['Kumite', 'zazen']);

    await storage.saveProfile(const TabataProfile(id: 'b', name: 'Kumite', config: TabataConfig(workSeconds: 90)));
    final profiles = await storage.loadProfiles();
    expect(profiles.length, 2);
    expect(profiles.first.config.workSeconds, 90);

    await storage.saveActiveProfileId('a');
    await storage.deleteProfile('a');
    expect((await storage.loadProfiles()).map((p) => p.id), ['b']);
    expect(await storage.loadActiveProfileId(), isNull, reason: 'excluir o perfil ativo limpa a seleção');
  });

  test('JSON corrompido não quebra a leitura', () async {
    SharedPreferences.setMockInitialValues({
      'tabata.lastConfig': '{quebrado',
      'tabata.profiles': '[{"id":"1","name":"Ok"},{"id":"","name":"x"},42',
    });
    expect(await storage.loadLastConfig(), const TabataConfig());
    expect(await storage.loadProfiles(), isEmpty);

    SharedPreferences.setMockInitialValues({
      'tabata.profiles': '[{"id":"1","name":"Ok"},{"id":"","name":"x"},42]',
    });
    expect((await TabataStorage().loadProfiles()).map((p) => p.name), ['Ok']);
  });
}
