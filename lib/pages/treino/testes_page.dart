import 'package:flutter/material.dart';

import '../../treino/evolucao/desempenho.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/desempenho.dart';
import '../../treino/treino_servicos.dart';
import 'graficos.dart';
import 'treino_comum.dart';

void _mostrarInstrucoes(BuildContext context, TipoTeste tipo) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: bordaReta,
        title: Text(tipo.rotulo),
        content: Text('${tipo.mede}.\n\n${tipo.instrucoes}'),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
      ),
    );

/// Registro de uma bateria de testes: todos com a mesma data; só os
/// preenchidos são gravados.
class RegistrarTestesPage extends StatefulWidget {
  /// Dia inicial (para testes). Padrão: hoje.
  final DateTime? hoje;
  const RegistrarTestesPage({super.key, this.hoje});

  @override
  State<RegistrarTestesPage> createState() => _RegistrarTestesPageState();
}

class _RegistrarTestesPageState extends State<RegistrarTestesPage> {
  final _campos = {for (final t in TipoTeste.values) t: TextEditingController()};
  late DateTime _data = soData(widget.hoje ?? DateTime.now());

  @override
  void dispose() {
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(_data.year - 2),
      lastDate: soData(DateTime.now()).isAfter(_data) ? soData(DateTime.now()) : _data,
    );
    if (d != null) setState(() => _data = soData(d));
  }

  Future<void> _salvar() async {
    final testes = <TesteDesempenho>[];
    for (final MapEntry(key: tipo, value: campo) in _campos.entries) {
      final texto = campo.text.trim();
      if (texto.isEmpty) continue;
      final valor = lerNumero(texto);
      if (valor == null) {
        avisar(context, '${tipo.rotulo}: valor inválido.');
        return;
      }
      final t = TesteDesempenho(id: novoId(), tipo: tipo, valor: valor, data: _data);
      final erro = t.validar();
      if (erro != null) {
        avisar(context, erro);
        return;
      }
      testes.add(t);
    }
    if (testes.isEmpty) {
      avisar(context, 'Preencha pelo menos um teste.');
      return;
    }
    await TreinoServicos.instancia.desempenho.registrar(testes);
    if (!mounted) return;
    avisar(context, testes.length == 1 ? '1 resultado registrado.' : '${testes.length} resultados registrados.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: tituloAppBar('Testes'),
          centerTitle: true,
          actions: [IconButton(icon: const Icon(Icons.check), tooltip: 'Salvar', onPressed: _salvar)],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text(
              'Faça os testes descansado, depois de aquecer, e sempre do mesmo jeito. '
              'Preencha só os que fizer. Toque em ⓘ para ver como fazer cada um.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(shape: bordaReta, foregroundColor: Colors.black),
              icon: const Icon(Icons.event),
              label: Text(formatarData(_data)),
              onPressed: _escolherData,
            ),
            for (final tipo in TipoTeste.values) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CampoNumero(
                      controller: _campos[tipo]!,
                      rotulo: tipo.rotulo,
                      sufixo: tipo.unidade,
                      decimal: tipo.unidade != 'reps',
                      dica: tipo.mede,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.info_outline),
                    tooltip: 'Como fazer: ${tipo.rotulo}',
                    onPressed: () => _mostrarInstrucoes(context, tipo),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
}

/// Histórico de um teste: gráfico, recorde, instruções e resultados.
class TesteDetalhePage extends StatefulWidget {
  final TipoTeste tipo;
  const TesteDetalhePage({super.key, required this.tipo});

  @override
  State<TesteDetalhePage> createState() => _TesteDetalhePageState();
}

class _TesteDetalhePageState extends State<TesteDetalhePage> {
  final _stream = TreinoServicos.instancia.desempenho.observar();

  Future<void> _excluir(TesteDesempenho t) async {
    final ok = await confirmar(context,
        titulo: 'Excluir resultado?',
        mensagem: '${widget.tipo.rotulo}: ${formatarNumero(t.valor)} ${widget.tipo.unidade} em ${formatarData(t.data)}.',
        acao: 'EXCLUIR');
    if (ok) await TreinoServicos.instancia.desempenho.excluir(t.id);
  }

  @override
  Widget build(BuildContext context) {
    final tipo = widget.tipo;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: tituloAppBar(tipo.rotulo), centerTitle: true),
      body: StreamBuilder<List<TesteDesempenho>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
          final resumo = resumirTestes(snap.data!)[tipo];
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  '${tipo.mede} · ${tipo.maiorMelhor ? 'maior é melhor' : 'menor é melhor'}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
              if (resumo == null)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: ListaVazia(icone: Icons.timer_outlined, mensagem: 'Nenhum resultado ainda.'),
                )
              else ...[
                if (resumo.historico.length > 1)
                  GraficoLinha(
                    pontos: [for (final t in resumo.historico) (t.data, t.valor)],
                    unidade: tipo.unidade,
                  ),
                ListTile(
                  leading: const Icon(Icons.emoji_events_outlined, color: Colors.black),
                  title: const Text('Recorde'),
                  subtitle: Text(formatarData(resumo.recorde.data)),
                  trailing: Text('${formatarNumero(resumo.recorde.valor)} ${tipo.unidade}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const CabecalhoSecao('Resultados'),
                for (final t in resumo.historico.reversed) ...[
                  ListTile(
                    dense: true,
                    title: Text('${formatarNumero(t.valor)} ${tipo.unidade}'),
                    subtitle: Text(formatarData(t.data), style: TextStyle(color: Colors.grey.shade700)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Excluir',
                      onPressed: () => _excluir(t),
                    ),
                  ),
                  const Divider(height: 1),
                ],
              ],
              const CabecalhoSecao('Como fazer'),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(tipo.instrucoes)),
            ],
          );
        },
      ),
    );
  }
}
