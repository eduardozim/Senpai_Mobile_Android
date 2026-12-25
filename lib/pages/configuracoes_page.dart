import 'package:flutter/material.dart';

import '../theme/senpai_brand_widgets.dart';
import '../theme/senpai_theme.dart';
import 'treino/conta_senpai_page.dart';
import 'treino/exportacao_acoes.dart';
import 'treino/relogio_page.dart';
import 'treino/treino_comum.dart';

/// Configurações do aplicativo, abertas pelo menu principal (D-039).
class ConfiguracoesPage extends StatelessWidget {
  const ConfiguracoesPage({super.key});

  @override
  Widget build(BuildContext context) {
    void abrir(Widget pagina) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));

    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Configurações'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
        children: [
          const CabecalhoSecao('Conta'),
          _Secao([
            _Item(
              icone: Icons.account_circle_outlined,
              titulo: 'Conta SenpAI',
              descricao: 'Entrar, IA e backup na nuvem',
              onTap: () => abrir(const ContaSenpaiPage()),
            ),
          ]),
          const CabecalhoSecao('Saúde'),
          _Secao([
            _Item(
              icone: Icons.watch_outlined,
              titulo: 'Relógio e saúde',
              descricao: 'Health Connect, FC máxima e privacidade',
              onTap: () => abrir(const RelogioPage()),
            ),
          ]),
          // O backup cobre só este módulo: os perfis do Timer de Treino, por exemplo, ficam de fora.
          const CabecalhoSecao('Dados da Preparação Física'),
          _Secao([
            _Item(
              icone: Icons.upload_file_outlined,
              titulo: 'Exportar backup (JSON)',
              descricao: 'Cópia completa, para guardar ou trocar de celular',
              onTap: () => exportarBackup(context),
            ),
            _Item(
              icone: Icons.table_chart_outlined,
              titulo: 'Exportar planilha (CSV)',
              descricao: 'As séries das sessões, para abrir no Excel',
              onTap: () => exportarPlanilha(context),
            ),
            _Item(
              icone: Icons.download_outlined,
              titulo: 'Importar backup',
              descricao: 'Mostra um resumo e pede confirmação antes',
              onTap: () => importarBackup(context),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  final List<Widget> itens;
  const _Secao(this.itens);

  @override
  Widget build(BuildContext context) => SenpAiCard(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (final (i, item) in itens.indexed) ...[
              if (i > 0) const Divider(height: 1),
              item,
            ],
          ],
        ),
      );
}

class _Item extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String descricao;
  final VoidCallback onTap;
  const _Item({required this.icone, required this.titulo, required this.descricao, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icone, color: SenpAiColors.indigoAizome),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(descricao),
        trailing: const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuEscuro),
        onTap: onTap,
      );
}
