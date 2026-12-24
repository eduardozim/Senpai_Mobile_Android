import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/senpai_brand_widgets.dart';
import '../theme/senpai_theme.dart';
import 'tabata_page.dart';
import 'treino/treino_home_page.dart';
import 'welcome_page.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: AppBar(
        title: const SenpAiWordmark(
          fontSize: 20,
          onDark: true,
          showEmblem: true,
          emblemSize: 30,
        ),
        centerTitle: true,
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sair',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const WelcomePage()),
              );
            },
          ),
        ],
      ),
      body: SenpAiDojoBackground(
        showWatermark: true,
        watermarkScale: 6.0,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            _buildHeaderBanner(context),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 13,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: SenpAiColors.bambuShinai,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Text(
                    'SEU TREINO DE HOJE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: SenpAiColors.bambuEscuro,
                    ),
                  ),
                ],
              ),
            ),
            _buildMenuCard(
              context,
              title: 'SenpAI Camera',
              subtitle: 'Transmitir vídeo RTSP (VLC / NVR)',
              icon: Icons.videocam_outlined,
              accentColor: SenpAiColors.indigoAizome,
              onTap: () async {
                // Solicita permissões de Câmera e Microfone ao tocar na SenpAI Camera
                Map<Permission, PermissionStatus> statuses = await [
                  Permission.camera,
                  Permission.microphone,
                ].request();

                if (statuses[Permission.camera] == PermissionStatus.granted &&
                    statuses[Permission.microphone] == PermissionStatus.granted) {
                  const platform = MethodChannel('com.senpai.senpaimobile/rtsp');
                  try {
                    await platform.invokeMethod('openRtspCamera');
                  } on PlatformException catch (e) {
                    debugPrint("Erro ao abrir câmera RTSP: '${e.message}'.");
                  }
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('É necessário conceder permissão para a Câmera e Microfone.'),
                        backgroundColor: SenpAiColors.indigoAizome,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 12),
            _buildMenuCard(
              context,
              title: 'Timer de Treino',
              subtitle: 'Tabata e intervalos com alertas sonoros',
              icon: Icons.timer_outlined,
              accentColor: SenpAiColors.bambuEscuro,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const TabataPage()),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildMenuCard(
              context,
              title: 'Preparação Física',
              subtitle: 'Agenda, fichas, catálogo e evolução',
              icon: Icons.fitness_center_rounded,
              accentColor: SenpAiColors.sucesso,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const TreinoHomePage()),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildMenuCard(
              context,
              title: 'Configurações',
              subtitle: 'Ajustes do sistema',
              icon: Icons.settings_outlined,
              accentColor: SenpAiColors.neutro,
              onTap: () {
                // TODO: Implement settings
              },
            ),
            const SizedBox(height: 28),
            const Center(
              child: Text(
                'Evolua no seu tempo • @senpai_kendo',
                style: TextStyle(
                  fontSize: 12,
                  color: SenpAiColors.bambuEscuro,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SenpAiColors.indigoAizome,
        borderRadius: SenpAiRadius.borderLg,
        border: Border.all(color: SenpAiColors.bordaEscura),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SENPAI TRAINING',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: SenpAiColors.bambuShinai,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Seu Kendo, visto em detalhes.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: SenpAiColors.washi,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Apoio técnico disciplinado para acompanhar cada etapa da sua prática.',
                  style: TextStyle(
                    fontSize: 13,
                    color: SenpAiColors.textoSecundarioEscuro,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          const Column(
            children: [
              SenpAiEmblem(size: 56, variant: SenpAiEmblemVariant.dark),
              SizedBox(height: 8),
              SenpAiHanko(size: 26, onDark: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    String? subtitle,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return SenpAiCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.10),
              borderRadius: SenpAiRadius.borderMd,
              border: Border.all(color: accentColor.withValues(alpha: 0.20)),
            ),
            child: Icon(icon, size: 24, color: accentColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: SenpAiColors.indigoAizome,
                      ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: SenpAiColors.textoSecundario,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuEscuro),
        ],
      ),
    );
  }
}
