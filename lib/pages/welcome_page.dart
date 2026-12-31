import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../senpai/senpai_servicos.dart';
import '../theme/senpai_brand_widgets.dart';
import '../theme/senpai_theme.dart';
import '../treino/treino_servicos.dart';
import 'entrada_page.dart';
import 'menu_page.dart';
import 'treino/treino_home_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  Future<void> _entrar(BuildContext context) async {
    final navegador = Navigator.of(context);
    void abrirMenu() {
      navegador.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MenuPage()), (_) => false);
      // Voltando a um treino recente, ou aberto por um aviso (D-049).
      final avisos = TreinoServicos.instancia.avisos;
      if (SenpaiServicos.instancia.acesso.voltarAoTreino || avisos.abrirAgenda.value) {
        avisos.abrirAgenda.value = false;
        navegador.push(MaterialPageRoute(builder: (_) => const TreinoHomePage()));
      }
    }

    var direto = false;
    try {
      direto = await SenpaiServicos.instancia.acesso.entrarDireto();
    } catch (e) {
      // Cofre ilegível: pede o login completo.
      debugPrint('Entrada: ${e.runtimeType}');
    }
    if (!context.mounted) return;
    if (direto) {
      abrirMenu();
    } else {
      navegador.push(MaterialPageRoute(
        builder: (_) => EntradaPage(aoEntrar: abrirMenu, aoApagar: navegador.pop),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      body: SenpAiDojoBackground(
        showWatermark: true,
        showCornerMarks: true,
        watermarkScale: 4.5,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
            child: Column(
              children: [
                const SizedBox(height: 12),
                // Etiqueta editorial (Hanko < 5% da tela)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 20,
                      height: 1.5,
                      color: SenpAiColors.bambuShinai,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      '01 / SENPAI TRAINING',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.2,
                        color: SenpAiColors.hanko,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 20,
                      height: 1.5,
                      color: SenpAiColors.bambuShinai,
                    ),
                  ],
                ),
                const Spacer(),
                // Emblema oficial SenpAI com selo Hanko
                const Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SenpAiEmblem(size: 144, variant: SenpAiEmblemVariant.light),
                    Positioned(
                      right: -4,
                      bottom: 2,
                      child: SenpAiHanko(size: 30),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const SenpAiWordmark(fontSize: 38),
                const SizedBox(height: 8),
                Text(
                  '先輩',
                  style: GoogleFonts.notoSerifJp(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 6,
                    color: SenpAiColors.madeiraDojo.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Seu Kendo, visto em detalhes.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: SenpAiColors.indigoAizome,
                        height: 1.2,
                      ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Evolua no seu tempo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: SenpAiColors.textoSecundario,
                    letterSpacing: 0.3,
                  ),
                ),
                const Spacer(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _entrar(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SenpAiColors.indigoAizome,
                        foregroundColor: SenpAiColors.washi,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
                        elevation: 0,
                        shape: SenpAiRadius.pillShape,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'ENTRAR',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.arrow_forward_rounded, size: 18, color: SenpAiColors.bambuShinai),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'mobile companion • dojo analytics',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: SenpAiColors.bambuEscuro,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
