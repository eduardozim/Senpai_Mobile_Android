import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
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
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: Text(tipo.rotulo, style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: Text('${tipo.mede}.\n\n${tipo.instrucoes}', style: const TextStyle(height: 1.45)),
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
        backgroundColor: SenpAiColors.fundoClaro,
        appBar: appBarSenpai(
          titulo: 'Testes',
          actions: [IconButton(icon: const Icon(Icons.check_rounded), tooltip: 'Salvar', onPressed: _salvar)],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const SenpAiDicaBanner(
              margin: EdgeInsets.only(bottom: 14),
              mostrarHanko: false,
              texto: 'Faça os testes descansado, depois de aquecer, e sempre do mesmo jeito. '
                  'Preencha só os que fizer. Toque em ⓘ para ver como fazer cada um.',
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                shape: bordaReta,
                foregroundColor: SenpAiColors.indigoAizome,
                backgroundColor: SenpAiColors.superficieClara,
                side: const BorderSide(color: SenpAiColors.bordaHairline),
              ),
              icon: const Icon(Icons.event, color: SenpAiColors.bambuEscuro),
              label: Text(formatarData(_data)),
              onPressed: _escolherData,
            ),
            for (final tipo in TipoTeste.values) ...[
              const SizedBox(height: 14),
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
                    icon: const Icon(Icons.info_outline_rounded, color: SenpAiColors.informacao),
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
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: tipo.rotulo),
      body: StreamBuilder<List<TesteDesempenho>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
          final resumo = resumirTestes(snap.data!)[tipo];
          return ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  '${tipo.mede} · ${tipo.maiorMelhor ? 'maior é melhor' : 'menor é melhor'}',
                  style: const TextStyle(color: SenpAiColors.textoSecundario),
                ),
              ),
              if (resumo == null)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: ListaVazia(icone: Icons.timer_outlined, mensagem: 'Nenhum resultado ainda.'),
                )
              else ...[
                if (resumo.historico.length > 1)
                  SenpAiCard(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                    child: GraficoLinha(
                      pontos: [for (final t in resumo.historico) (t.data, t.valor)],
                      unidade: tipo.unidade,
                    ),
                  ),
                SenpAiCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  color: SenpAiColors.superficieSuave,
                  child: ListTile(
                    leading: const Icon(Icons.emoji_events_outlined, color: SenpAiColors.bambuEscuro),
                    title: const Text('Recorde', style: TextStyle(fontWeight: FontWeight.w700, color: SenpAiColors.indigoAizome)),
                    subtitle: Text(formatarData(resumo.recorde.data)),
                    trailing: Text(
                      '${formatarNumero(resumo.recorde.valor)} ${tipo.unidade}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SenpAiColors.indigoAizome,
                        fontFeatures: senpAiTabularFigures,
                      ),
                    ),
                  ),
                ),
                const CabecalhoSecao('Resultados'),
                for (final t in resumo.historico.reversed)
                  SenpAiCard(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      dense: true,
                      title: Text(
                        '${formatarNumero(t.valor)} ${tipo.unidade}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: SenpAiColors.indigoAizome,
                          fontFeatures: senpAiTabularFigures,
                        ),
                      ),
                      subtitle: Text(formatarData(t.data), style: const TextStyle(color: SenpAiColors.textoSecundario)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: SenpAiColors.neutro),
                        tooltip: 'Excluir',
                        onPressed: () => _excluir(t),
                      ),
                    ),
                  ),
              ],
              const CabecalhoSecao('Como fazer'),
              SenpAiCard(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(14),
                child: Text(tipo.instrucoes, style: const TextStyle(height: 1.5)),
              ),
            ],
          );
        },
      ),
    );
  }
}
