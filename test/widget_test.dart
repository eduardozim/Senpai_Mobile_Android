import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:senpaimobile/main.dart';
import 'package:senpaimobile/pages/menu_page.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('WelcomePage exibe identidade SenpAI e navega para o Menu', (tester) async {
    await tester.pumpWidget(const SenpAiApp());
    await tester.pump();

    expect(find.text('Seu Kendo, visto em detalhes.'), findsOneWidget);
    expect(find.text('Evolua no seu tempo.'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);

    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    expect(find.byType(MenuPage), findsOneWidget);
    expect(find.text('SenpAI Camera'), findsOneWidget);
    expect(find.text('Timer de Treino'), findsOneWidget);
    expect(find.text('Preparação Física'), findsOneWidget);
    expect(find.text('Configurações'), findsOneWidget);
  });
}
