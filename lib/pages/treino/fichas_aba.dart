import 'package:flutter/material.dart';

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
      shape: bordaReta,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_note, color: Colors.black),
              title: const Text('Manual'),
              subtitle: const Text('Escolha os exercícios um a um'),
              onTap: () => Navigator.of(ctx).pop(0),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_motion_outlined, color: Colors.black),
              title: const Text('A partir de modelo'),
              subtitle: const Text('Ficha pronta por foco, ajustada ao seu perfil'),
              onTap: () => Navigator.of(ctx).pop(1),
            ),
            ListTile(
              leading: const Icon(Icons.document_scanner_outlined, color: Colors.black),
              title: const Text('Ler ficha impressa'),
              subtitle: const Text('Foto, print ou texto de uma ficha pronta'),
              onTap: () => Navigator.of(ctx).pop(2),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined, color: Colors.black),
              title: const Text('Montar com IA'),
              subtitle: const Text('Descreva o treino; requer conta SenpAI'),
              onTap: () => Navigator.of(ctx).pop(3),
            ),
          ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<FichaTreino>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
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
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              for (final f in ativas) _tile(f),
              if (ativas.isEmpty) const ListaVazia(icone: Icons.assignment_outlined, mensagem: 'Nenhuma ficha ativa.'),
              if (arquivadas.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _mostrarArquivadas = !_mostrarArquivadas),
                  child: Text(
                    _mostrarArquivadas ? 'ESCONDER ARQUIVADAS' : 'MOSTRAR ARQUIVADAS (${arquivadas.length})',
                    style: const TextStyle(color: Colors.black54),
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
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        shape: bordaReta,
        onPressed: _novaFicha,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _tile(FichaTreino f) => Column(
        children: [
          ListTile(
            leading: Icon(f.arquivada ? Icons.archive_outlined : Icons.assignment_outlined,
                color: f.arquivada ? Colors.black38 : Colors.black),
            title: Text(f.nome, style: TextStyle(color: f.arquivada ? Colors.black45 : null)),
            subtitle: f.foco == null ? null : Text(f.foco!.rotulo, style: TextStyle(color: Colors.grey.shade600)),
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
          const Divider(height: 1),
        ],
      );
}
