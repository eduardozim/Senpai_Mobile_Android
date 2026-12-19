import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/pages/tabata_page.dart';
import 'package:senpaimobile/tabata/tabata_config.dart';
import 'package:senpaimobile/tabata/tabata_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ajuste é salvo automaticamente e pode virar perfil', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: TabataPage()));
    await tester.pumpAndSettle();

    // Rounds: 8 -> 9 (4º botão "+": preparação, trabalho, descanso, rounds)
    await tester.tap(find.byIcon(Icons.add).at(3));
    await tester.pumpAndSettle();
    expect((await TabataStorage().loadLastConfig()).rounds, 9);

    // Salvar como perfil
    await tester.tap(find.byTooltip('Perfis'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhum perfil salvo'), findsOneWidget);
    await tester.tap(find.text('SALVAR CONFIGURAÇÃO ATUAL COMO PERFIL'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Kumite');
    await tester.pumpAndSettle();
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();

    final profiles = await TabataStorage().loadProfiles();
    expect(profiles.single.name, 'Kumite');
    expect(profiles.single.config, const TabataConfig(rounds: 9));
    expect(await TabataStorage().loadActiveProfileId(), profiles.single.id);

    // Fecha a sheet e altera: aparece "(modificado)"
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.textContaining('(modificado)'), findsNothing);
    await tester.tap(find.byIcon(Icons.add).at(3));
    await tester.pumpAndSettle();
    expect(find.textContaining('(modificado)'), findsOneWidget);
  });
}
