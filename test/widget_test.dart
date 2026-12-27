import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:senpaimobile/main.dart';
import 'package:senpaimobile/pages/entrada_page.dart';
import 'package:senpaimobile/pages/menu_page.dart';
import 'package:senpaimobile/senpai/cofre.dart';
import 'package:senpaimobile/senpai/config_senpai.dart';
import 'package:senpaimobile/senpai/senpai_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/servidor_falso.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('WelcomePage exibe identidade SenpAI e pede a conta para entrar', (tester) async {
    SharedPreferences.setMockInitialValues({});
    SenpaiServicos.usar(SenpaiServicos(
      cofre: CofreMemoria(),
      cliente: ServidorFalso().cliente,
      config: const ConfigSenpai(AmbienteSenpai.dev),
    ));
    addTearDown(() => SenpaiServicos.usar(null));
    await tester.pumpWidget(const SenpAiApp());
    await tester.pump();

    expect(find.text('Seu Kendo, visto em detalhes.'), findsOneWidget);
    expect(find.text('Evolua no seu tempo.'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);

    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    // Sem login, nada do menu aparece (o caminho completo está em acesso_test).
    expect(find.byType(EntradaPage), findsOneWidget);
    expect(find.byType(MenuPage), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
