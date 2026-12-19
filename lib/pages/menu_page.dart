import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'tabata_page.dart';
import 'treino/treino_home_page.dart';
import 'welcome_page.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'SenpAI Menu'.toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.w300, letterSpacing: 2),
        ),
        centerTitle: true,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const WelcomePage()),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Opacity(
            opacity: 0.03,
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/mon-bunbukan.png'),
                  repeat: ImageRepeat.repeat,
                  scale: 6.0,
                ),
              ),
            ),
          ),
          ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            children: [
              _buildMenuCard(
                context,
                title: 'SenpAI Camera',
                subtitle: 'Transmitir vídeo RTSP (VLC / NVR)',
                icon: Icons.videocam_outlined,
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
                          backgroundColor: Colors.black,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
              ),
              const SizedBox(height: 16),
              _buildMenuCard(
                context,
                title: 'Timer de Treino',
                icon: Icons.timer_outlined,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const TabataPage()),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildMenuCard(
                context,
                title: 'Preparação Física',
                icon: Icons.fitness_center,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const TreinoHomePage()),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildMenuCard(
                context,
                title: 'Configurações',
                subtitle: 'Ajustes do sistema',
                icon: Icons.settings_outlined,
                onTap: () {
                  // TODO: Implement settings
                },
              ),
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
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Material(
        color: Colors.white.withValues(alpha: 0.9),
        shape: Border.all(color: Colors.black12),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          leading: Icon(icon, size: 30, color: Colors.black),
          title: Text(
            title.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
          trailing: const Icon(Icons.chevron_right, color: Colors.black26),
          onTap: onTap,
        ),
      ),
    );
  }
}
