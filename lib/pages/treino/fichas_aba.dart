import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/treino_servicos.dart';
import 'agendar_page.dart';
import 'ficha_editor_page.dart';
import 'ia_acoes.dart';
import 'ler_ficha_page.dart';
import 'modelos_page.dart';
import 'treino_comum.dart';

enum _AcaoFicha { agendar, editar, duplicar, arquivar, desarquivar, excluir }

class FichasAba extends StatefulWidget {
  const FichasAba({super.key});

  @override
  State<FichasAba> createState() => _FichasAbaState();
}

class _FichasAbaState extends State<FichasAba> {
  final _stream = TreinoServicos.instancia.fichas.observar(incluirArquivadas: true);
  bool _mostrarArquivadas = false;

  Future<void> _acao(_AcaoFicha acao, FichaTreino ficha) async {
    final repo = TreinoServicos.instancia.fichas;
    switch (acao) {
      case _AcaoFicha.agendar:
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AgendarPage(ficha: ficha)));
      case _AcaoFicha.editar:
        await _abrirEditor(ficha.id);
      case _AcaoFicha.duplicar:
        await repo.duplicar(ficha.id, novoNome: '${ficha.nome} (cópia)');
        if (mounted) avisar(context, 'Ficha duplicada.');
      case _AcaoFicha.arquivar:
      case _AcaoFicha.desarquivar:
        await repo.arquivar(ficha.id, arquivada: acao == _AcaoFicha.arquivar);
      case _AcaoFicha.excluir:
        if (await repo.temSessoes(ficha.id)) {
          if (mounted) avisar(context, 'Esta ficha tem sessões registradas. Arquive para manter o histórico.');
          return;
        }
        if (!mounted) return;
        final ok = await confirmar(context,
            titulo: 'Excluir ficha?', mensagem: 'A ficha "${ficha.nome}" será apagada.', acao: 'EXCLUIR');
        if (ok) await repo.excluir(ficha.id);
    }
  }

  Future<void> _abrirEditor(String? fichaId) async {
    final completa = fichaId == null ? null : await TreinoServicos.instancia.fichas.obter(fichaId);
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => FichaEditorPage(original: completa)));
  }

  /// Nova ficha: manual, a partir de um modelo por foco ou lida de uma
  /// ficha impressa, ou montada com IA.
  Future<void> _novaFicha() async {
    final opcao = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SenpAiColors.superficieClara,
      shape: SenpAiRadius.sheetShape,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Text(
                  'NOVA FICHA DE TREINO',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: SenpAiColors.bambuEscuro,
                  ),
                ),
              ),
              _sheetOption(ctx, 0, Icons.edit_note_rounded, 'Manual', 'Escolha os exercícios um a um'),
              _sheetOption(ctx, 1, Icons.auto_awesome_motion_outlined, 'A partir de modelo',
                  'Ficha pronta por foco, ajustada ao seu perfil'),
              _sheetOption(ctx, 2, Icons.document_scanner_outlined, 'Ler ficha impressa',
                  'Foto, print ou texto de uma ficha pronta'),
              _sheetOption(ctx, 3, Icons.auto_awesome_outlined, 'Montar com IA',
                  'Descreva o treino; requer conta SenpAI'),
            ],
          ),
        ),
      ),
    );
    if (opcao == null || !mounted) return;
    switch (opcao) {
      case 0:
        await _abrirEditor(null);
      case 1:
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ModelosPage()));
      case 2:
        await lerFichaImpressa(context);
      default:
        await montarComIa(context);
    }
  }

  Widget _sheetOption(BuildContext ctx, int value, IconData icon, String title, String subtitle) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: SenpAiColors.indigoAizome.withValues(alpha: 0.08),
            borderRadius: SenpAiRadius.borderSm,
          ),
          child: Icon(icon, color: SenpAiColors.indigoAizome),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome)),
        subtitle: Text(subtitle, style: const TextStyle(color: SenpAiColors.textoSecundario, fontSize: 13)),
        onTap: () => Navigator.of(ctx).pop(value),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      body: StreamBuilder<List<FichaTreino>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
          final todas = snap.data!;
          final ativas = todas.where((f) => !f.arquivada).toList();
          final arquivadas = todas.where((f) => f.arquivada).toList();
          if (todas.isEmpty) {
            return const ListaVazia(
              icone: Icons.assignment_outlined,
              mensagem: 'Nenhuma ficha ainda.\nToque em + para montar seu primeiro treino.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 88),
            children: [
              for (final f in ativas) _tile(f),
              if (ativas.isEmpty) const ListaVazia(icone: Icons.assignment_outlined, mensagem: 'Nenhuma ficha ativa.'),
              if (arquivadas.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: TextButton(
                    onPressed: () => setState(() => _mostrarArquivadas = !_mostrarArquivadas),
                    child: Text(
                      _mostrarArquivadas ? 'ESCONDER ARQUIVADAS' : 'MOSTRAR ARQUIVADAS (${arquivadas.length})',
                      style: const TextStyle(color: SenpAiColors.bambuEscuro, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              if (_mostrarArquivadas) for (final f in arquivadas) _tile(f),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'nova-ficha',
        tooltip: 'Nova ficha',
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: _novaFicha,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _tile(FichaTreino f) => SenpAiCard(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        color: f.arquivada ? SenpAiColors.superficieSuave : SenpAiColors.superficieClara,
        child: ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (f.arquivada ? SenpAiColors.neutro : SenpAiColors.indigoAizome).withValues(alpha: 0.10),
              borderRadius: SenpAiRadius.borderSm,
            ),
            child: Icon(
              f.arquivada ? Icons.archive_outlined : Icons.assignment_outlined,
              color: f.arquivada ? SenpAiColors.neutro : SenpAiColors.indigoAizome,
            ),
          ),
          title: Text(
            f.nome,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: f.arquivada ? SenpAiColors.neutro : SenpAiColors.indigoAizome,
            ),
          ),
          subtitle: f.foco == null && f.fim == null
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (f.foco != null)
                      Text(
                        f.foco!.rotulo,
                        style:
                            const TextStyle(color: SenpAiColors.bambuEscuro, fontWeight: FontWeight.w500, fontSize: 13),
                      ),
                    if (textoValidade(f, DateTime.now()) case final v?)
                      Text(
                        '${v.$1[0].toUpperCase()}${v.$1.substring(1)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: v.vencida || v.vencendo ? FontWeight.w600 : FontWeight.w400,
                          color: v.vencida
                              ? SenpAiColors.erro
                              : v.vencendo
                                  ? SenpAiColors.atencao
                                  : SenpAiColors.textoSecundario,
                        ),
                      ),
                  ],
                ),
          onTap: f.arquivada ? null : () => _abrirEditor(f.id),
          trailing: PopupMenuButton<_AcaoFicha>(
            tooltip: 'Opções da ficha',
            onSelected: (a) => _acao(a, f),
            itemBuilder: (_) => [
              if (!f.arquivada) ...[
                const PopupMenuItem(value: _AcaoFicha.agendar, child: Text('Agendar')),
                const PopupMenuItem(value: _AcaoFicha.editar, child: Text('Editar')),
                const PopupMenuItem(value: _AcaoFicha.duplicar, child: Text('Duplicar')),
                const PopupMenuItem(value: _AcaoFicha.arquivar, child: Text('Arquivar')),
              ] else
                const PopupMenuItem(value: _AcaoFicha.desarquivar, child: Text('Desarquivar')),
              const PopupMenuItem(value: _AcaoFicha.excluir, child: Text('Excluir')),
            ],
          ),
        ),
      );
}
