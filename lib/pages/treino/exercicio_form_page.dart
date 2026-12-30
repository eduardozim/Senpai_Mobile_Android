import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

/// Criação ou edição de um exercício personalizado.
class ExercicioFormPage extends StatefulWidget {
  final Exercicio? exercicio;

  /// Nome sugerido para um exercício novo (ex.: lido de uma ficha impressa).
  final String? nomeInicial;

  /// Valores já preenchidos de um exercício novo.
  final Exercicio? modelo;
  const ExercicioFormPage({super.key, this.exercicio, this.nomeInicial, this.modelo});

  @override
  State<ExercicioFormPage> createState() => _ExercicioFormPageState();
}

class _ExercicioFormPageState extends State<ExercicioFormPage> {
  late final _base = widget.exercicio ?? widget.modelo;
  late final _nome = TextEditingController(text: _base?.nome ?? widget.nomeInicial);
  late final _sinonimos = TextEditingController(text: _base?.sinonimos.join(', '));
  late final _equipamento = TextEditingController(text: _base?.equipamento);
  late final _instrucoes = TextEditingController(text: _base?.instrucoes);
  late var _categoria = _base?.categoria ?? CategoriaExercicio.membrosInferiores;
  late var _medida = _base?.tipoMedida ?? TipoMedida.repeticoes;
  late var _unilateral = _base?.unilateral ?? false;
  late final _focos = {...?_base?.focos};

  @override
  void dispose() {
    _nome.dispose();
    _sinonimos.dispose();
    _equipamento.dispose();
    _instrucoes.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final e = Exercicio(
      id: widget.exercicio?.id ?? novoId(),
      nome: _nome.text.trim(),
      categoria: _categoria,
      tipoMedida: _medida,
      unilateral: _unilateral,
      equipamento: _equipamento.text.trim(),
      instrucoes: _instrucoes.text.trim(),
      focos: FocoKendo.values.where(_focos.contains).toList(),
      sinonimos: lerSinonimos(_sinonimos.text),
      arquivado: _base?.arquivado ?? false,
    );
    final erro = e.validar();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    await TreinoServicos.instancia.exercicios.salvar(e);
    if (mounted) Navigator.of(context).pop(e);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration dec(String label, {String? hint, String? helper}) => InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: helper,
          filled: true,
          fillColor: SenpAiColors.superficieClara,
          border: bordaCampo,
          enabledBorder: bordaCampo,
          focusedBorder: bordaCampoFoco,
        );

    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(
        titulo: widget.exercicio == null ? 'Novo exercício' : 'Editar exercício',
        actions: [IconButton(icon: const Icon(Icons.check_rounded), tooltip: 'Salvar', onPressed: _salvar)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nome,
            textCapitalization: TextCapitalization.sentences,
            decoration: dec('Nome'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _sinonimos,
            decoration: dec(
              'Outros nomes (opcional)',
              hint: 'Separados por vírgula. Ex.: stiff, RDL',
              helper: 'Ajudam na busca e na leitura de fichas impressas',
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<CategoriaExercicio>(
            initialValue: _categoria,
            decoration: dec('Categoria'),
            items: [for (final c in CategoriaExercicio.values) DropdownMenuItem(value: c, child: Text(c.rotulo))],
            onChanged: (v) => setState(() => _categoria = v!),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<TipoMedida>(
            initialValue: _medida,
            decoration: dec('Medido em'),
            items: const [
              DropdownMenuItem(value: TipoMedida.repeticoes, child: Text('Repetições')),
              DropdownMenuItem(value: TipoMedida.tempo, child: Text('Tempo (segundos)')),
              DropdownMenuItem(value: TipoMedida.distancia, child: Text('Distância (metros)')),
            ],
            onChanged: (v) => setState(() => _medida = v!),
          ),
          const SizedBox(height: 10),
          SenpAiCard(
            child: SwitchListTile(
              title: const Text('Unilateral (um lado por vez)', style: TextStyle(fontWeight: FontWeight.w500)),
              value: _unilateral,
              activeTrackColor: SenpAiColors.indigoAizome,
              onChanged: (v) => setState(() => _unilateral = v),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _equipamento,
            decoration: dec('Equipamento'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _instrucoes,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: dec('Como fazer'),
          ),
          const CabecalhoSecao('Foco no Kendo'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in FocoKendo.values)
                FilterChip(
                  label: Text(f.rotulo),
                  selected: _focos.contains(f),
                  shape: SenpAiRadius.chipShape,
                  showCheckmark: false,
                  backgroundColor: SenpAiColors.superficieClara,
                  selectedColor: SenpAiColors.indigoAizome,
                  side: BorderSide(color: _focos.contains(f) ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
                  labelStyle: TextStyle(
                    color: _focos.contains(f) ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                    fontWeight: _focos.contains(f) ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (v) => setState(() => v ? _focos.add(f) : _focos.remove(f)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
