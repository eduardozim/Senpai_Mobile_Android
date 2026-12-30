import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/modelos/padroes.dart';
import 'treino_comum.dart';

/// Edita séries, alvo, faixa, carga e descanso de um exercício da ficha.
/// Devolve o [ItemFicha] pronto (sem salvar: quem salva é o editor da ficha).
class ItemEditorPage extends StatefulWidget {
  final Exercicio exercicio;
  final String fichaId;
  final ItemFicha? item;

  const ItemEditorPage({super.key, required this.exercicio, required this.fichaId, this.item});

  @override
  State<ItemEditorPage> createState() => _ItemEditorPageState();
}

class _ItemEditorPageState extends State<ItemEditorPage> {
  late ObjetivoItem _objetivo = widget.item?.objetivo ?? objetivoSugerido(widget.exercicio.categoria);
  late bool _cadaLado = widget.item?.cadaLado ?? false;
  final _series = TextEditingController();
  final _alvo = TextEditingController();
  final _faixaMin = TextEditingController();
  final _faixaMax = TextEditingController();
  final _carga = TextEditingController();
  final _descanso = TextEditingController();

  bool get _usaFaixa => widget.exercicio.tipoMedida == TipoMedida.repeticoes;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) {
      _aplicarPadrao();
    } else {
      _series.text = '${item.series}';
      _alvo.text = '${item.alvo}';
      _faixaMin.text = item.faixaMin?.toString() ?? '';
      _faixaMax.text = item.faixaMax?.toString() ?? '';
      _carga.text = item.cargaKg == null ? '' : formatarNumero(item.cargaKg!);
      _descanso.text = '${item.descansoS}';
    }
  }

  void _aplicarPadrao() {
    final p = PadraoItem.para(_objetivo, widget.exercicio.tipoMedida);
    _series.text = '${p.series}';
    _alvo.text = '${p.alvo}';
    _faixaMin.text = p.faixaMin?.toString() ?? '';
    _faixaMax.text = p.faixaMax?.toString() ?? '';
    _descanso.text = '${p.descansoS}';
  }

  @override
  void dispose() {
    for (final c in [_series, _alvo, _faixaMin, _faixaMax, _carga, _descanso]) {
      c.dispose();
    }
    super.dispose();
  }

  void _confirmar() {
    final series = int.tryParse(_series.text);
    final alvo = int.tryParse(_alvo.text);
    final descanso = int.tryParse(_descanso.text) ?? 0;
    final cargaTexto = _carga.text.trim();
    final carga = lerNumero(cargaTexto);
    if (series == null || alvo == null) {
      avisar(context, 'Informe séries e alvo.');
      return;
    }
    if (cargaTexto.isNotEmpty && carga == null) {
      avisar(context, 'Carga inválida.');
      return;
    }
    final item = ItemFicha(
      id: widget.item?.id ?? novoId(),
      fichaId: widget.fichaId,
      exercicioId: widget.exercicio.id,
      ordem: widget.item?.ordem ?? 0,
      objetivo: _objetivo,
      series: series,
      alvo: alvo,
      faixaMin: _usaFaixa ? int.tryParse(_faixaMin.text) : null,
      faixaMax: _usaFaixa ? int.tryParse(_faixaMax.text) : null,
      cargaKg: carga,
      descansoS: descanso,
      grupo: widget.item?.grupo,
      cadaLado: _cadaLado && !widget.exercicio.unilateral,
    );
    final erro = item.validar();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final unidade = switch (widget.exercicio.tipoMedida) {
      TipoMedida.repeticoes => 'Repetições',
      TipoMedida.tempo => 'Tempo',
      TipoMedida.distancia => 'Distância',
    };
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(
        titulo: widget.item == null ? 'Adicionar' : 'Editar',
        actions: [IconButton(icon: const Icon(Icons.check_rounded), tooltip: 'Confirmar', onPressed: _confirmar)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SenpAiCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.exercicio.nome,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SenpAiColors.indigoAizome,
                  ),
                ),
                if (widget.exercicio.unilateral)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Unilateral: o alvo vale para cada lado.',
                      style: TextStyle(color: SenpAiColors.bambuEscuro, fontWeight: FontWeight.w500),
                    ),
                  ),
              ],
            ),
          ),
          const CabecalhoSecao('Objetivo'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in ObjetivoItem.values)
                ChoiceChip(
                  label: Text(o.rotulo),
                  selected: _objetivo == o,
                  shape: SenpAiRadius.chipShape,
                  backgroundColor: SenpAiColors.superficieClara,
                  selectedColor: SenpAiColors.indigoAizome,
                  side: BorderSide(color: _objetivo == o ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _objetivo == o ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                    fontWeight: _objetivo == o ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (_) => setState(() {
                    _objetivo = o;
                    // Em item novo, o objetivo traz os valores iniciais dele.
                    if (widget.item == null) _aplicarPadrao();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: CampoNumero(controller: _series, rotulo: 'Séries')),
              const SizedBox(width: 12),
              Expanded(
                child: CampoNumero(controller: _alvo, rotulo: unidade, sufixo: widget.exercicio.tipoMedida.unidade),
              ),
            ],
          ),
          if (_usaFaixa) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: CampoNumero(controller: _faixaMin, rotulo: 'Faixa: mínimo', dica: 'opcional')),
                const SizedBox(width: 12),
                Expanded(child: CampoNumero(controller: _faixaMax, rotulo: 'Faixa: máximo', dica: 'opcional')),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'A faixa orienta a progressão: ao chegar no máximo em todas as séries, o app vai sugerir subir a carga.',
                style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario, height: 1.4),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: CampoNumero(controller: _carga, rotulo: 'Carga', sufixo: 'kg', decimal: true, dica: 'sem carga'),
              ),
              const SizedBox(width: 12),
              Expanded(child: CampoNumero(controller: _descanso, rotulo: 'Descanso', sufixo: 's')),
            ],
          ),
          if (!widget.exercicio.unilateral) ...[
            const SizedBox(height: 12),
            SenpAiCard(
              child: SwitchListTile(
                title: const Text('Cada lado', style: TextStyle(fontWeight: FontWeight.w500)),
                subtitle: const Text('O alvo vale para o lado direito e depois para o esquerdo'),
                value: _cadaLado,
                activeTrackColor: SenpAiColors.indigoAizome,
                onChanged: (v) => setState(() => _cadaLado = v),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
