import 'package:flutter/material.dart';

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
  const ExercicioFormPage({super.key, this.exercicio, this.nomeInicial});

  @override
  State<ExercicioFormPage> createState() => _ExercicioFormPageState();
}

class _ExercicioFormPageState extends State<ExercicioFormPage> {
  late final _nome = TextEditingController(text: widget.exercicio?.nome ?? widget.nomeInicial);
  late final _sinonimos = TextEditingController(text: widget.exercicio?.sinonimos.join(', '));
  late final _equipamento = TextEditingController(text: widget.exercicio?.equipamento);
  late final _instrucoes = TextEditingController(text: widget.exercicio?.instrucoes);
  late var _categoria = widget.exercicio?.categoria ?? CategoriaExercicio.membrosInferiores;
  late var _medida = widget.exercicio?.tipoMedida ?? TipoMedida.repeticoes;
  late var _unilateral = widget.exercicio?.unilateral ?? false;
  late final _focos = {...?widget.exercicio?.focos};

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
      arquivado: widget.exercicio?.arquivado ?? false,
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
    const borda = OutlineInputBorder(borderRadius: BorderRadius.zero);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: tituloAppBar(widget.exercicio == null ? 'Novo exercício' : 'Editar exercício'),
        centerTitle: true,
        actions: [IconButton(icon: const Icon(Icons.check), tooltip: 'Salvar', onPressed: _salvar)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nome,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nome', border: borda),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _sinonimos,
            decoration: const InputDecoration(
              labelText: 'Outros nomes (opcional)',
              hintText: 'Separados por vírgula. Ex.: stiff, RDL',
              helperText: 'Ajudam na busca e na leitura de fichas impressas',
              border: borda,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<CategoriaExercicio>(
            initialValue: _categoria,
            decoration: const InputDecoration(labelText: 'Categoria', border: borda),
            items: [for (final c in CategoriaExercicio.values) DropdownMenuItem(value: c, child: Text(c.rotulo))],
            onChanged: (v) => setState(() => _categoria = v!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<TipoMedida>(
            initialValue: _medida,
            decoration: const InputDecoration(labelText: 'Medido em', border: borda),
            items: const [
              DropdownMenuItem(value: TipoMedida.repeticoes, child: Text('Repetições')),
              DropdownMenuItem(value: TipoMedida.tempo, child: Text('Tempo (segundos)')),
              DropdownMenuItem(value: TipoMedida.distancia, child: Text('Distância (metros)')),
            ],
            onChanged: (v) => setState(() => _medida = v!),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Unilateral (um lado por vez)'),
            value: _unilateral,
            activeTrackColor: Colors.black,
            onChanged: (v) => setState(() => _unilateral = v),
          ),
          TextField(
            controller: _equipamento,
            decoration: const InputDecoration(labelText: 'Equipamento', border: borda),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _instrucoes,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Como fazer', border: borda),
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
                  shape: bordaReta,
                  onSelected: (v) => setState(() => v ? _focos.add(f) : _focos.remove(f)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
