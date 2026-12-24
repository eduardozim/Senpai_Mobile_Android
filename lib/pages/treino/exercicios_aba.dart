import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/dados/exercicio_repositorio.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/treino_servicos.dart';
import 'dores_page.dart';
import 'evolucao_exercicio_page.dart';
import 'exercicio_form_page.dart';
import 'treino_comum.dart';

/// Aba do catálogo: lista com busca e filtro, detalhe e criação.
class ExerciciosAba extends StatelessWidget {
  const ExerciciosAba({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      body: ListaExercicios(
        onSelecionar: (e) => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ExercicioDetalhePage(exercicioId: e.id)),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'novo-exercicio',
        tooltip: 'Novo exercício',
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ExercicioFormPage()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Tela para escolher um exercício (usada no editor de ficha).
class SeletorExercicioPage extends StatelessWidget {
  const SeletorExercicioPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: SenpAiColors.fundoClaro,
        appBar: appBarSenpai(titulo: 'Escolher exercício'),
        body: ListaExercicios(onSelecionar: (e) => Navigator.of(context).pop(e)),
      );
}

/// Lista do catálogo com busca e filtro por categoria.
class ListaExercicios extends StatefulWidget {
  final ValueChanged<Exercicio> onSelecionar;
  const ListaExercicios({super.key, required this.onSelecionar});

  @override
  State<ListaExercicios> createState() => _ListaExerciciosState();
}

class _ListaExerciciosState extends State<ListaExercicios> {
  final _stream = TreinoServicos.instancia.exercicios.observar();
  String _busca = '';
  CategoriaExercicio? _categoria;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar exercício',
              prefixIcon: Icon(Icons.search_rounded, color: SenpAiColors.indigoAizome),
              filled: true,
              fillColor: SenpAiColors.superficieClara,
              border: bordaCampo,
              enabledBorder: bordaCampo,
              focusedBorder: bordaCampoFoco,
              isDense: true,
            ),
            onChanged: (v) => setState(() => _busca = v),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip('Todos', _categoria == null, () => setState(() => _categoria = null)),
              for (final c in CategoriaExercicio.values)
                _chip(c.rotulo, _categoria == c, () => setState(() => _categoria = c)),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Exercicio>>(
            stream: _stream,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
              final lista = ExercicioRepositorio.filtrar(snap.data!, categoria: _categoria, busca: _busca);
              if (lista.isEmpty) {
                return const ListaVazia(icone: Icons.search_off_rounded, mensagem: 'Nenhum exercício encontrado.');
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(0, 4, 0, 88),
                itemCount: lista.length,
                itemBuilder: (context, i) {
                  final e = lista[i];
                  return SenpAiCard(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      title: Text(
                        e.nome,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                      ),
                      subtitle: Text(
                        [e.categoria.rotulo, if (e.unilateral) 'unilateral', e.tipoMedida.unidade].join(' · '),
                        style: const TextStyle(color: SenpAiColors.textoSecundario),
                      ),
                      trailing: e.personalizado
                          ? const Icon(Icons.person_outline_rounded, size: 18, color: SenpAiColors.bambuEscuro)
                          : const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bordaHairline),
                      onTap: () => widget.onSelecionar(e),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chip(String texto, bool selecionado, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(
          label: Text(texto),
          selected: selecionado,
          onSelected: (_) => onTap(),
          shape: SenpAiRadius.chipShape,
          backgroundColor: SenpAiColors.superficieClara,
          selectedColor: SenpAiColors.indigoAizome,
          side: BorderSide(color: selecionado ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
          labelStyle: TextStyle(
            color: selecionado ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
            fontWeight: selecionado ? FontWeight.w600 : FontWeight.w500,
          ),
          showCheckmark: false,
        ),
      );
}

/// Detalhe do exercício: instruções, focos e ações.
class ExercicioDetalhePage extends StatelessWidget {
  final String exercicioId;
  const ExercicioDetalhePage({super.key, required this.exercicioId});

  @override
  Widget build(BuildContext context) {
    final repo = TreinoServicos.instancia.exercicios;
    return StreamBuilder<List<Exercicio>>(
      stream: repo.observar(incluirArquivados: true),
      builder: (context, snap) {
        final e = snap.data?.where((x) => x.id == exercicioId).firstOrNull;
        return Scaffold(
          backgroundColor: SenpAiColors.fundoClaro,
          appBar: appBarSenpai(
            titulo: 'Exercício',
            actions: [
              if (e != null && e.personalizado)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Editar',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ExercicioFormPage(exercicio: e)),
                  ),
                ),
            ],
          ),
          body: e == null
              ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SenpAiCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.nome,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: SenpAiColors.indigoAizome,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            [
                              e.categoria.rotulo,
                              if (e.unilateral) 'Unilateral',
                              'Medido em ${e.tipoMedida.unidade}',
                              if (e.personalizado) 'Criado por você',
                              if (e.arquivado) 'Arquivado',
                            ].join(' · '),
                            style: const TextStyle(color: SenpAiColors.textoSecundario, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    if (e.sinonimos.isNotEmpty) ...[
                      const CabecalhoSecao('Outros nomes'),
                      SenpAiCard(
                        padding: const EdgeInsets.all(14),
                        child: Text(e.sinonimos.join(', ')),
                      ),
                    ],
                    if (e.equipamento.isNotEmpty) ...[
                      const CabecalhoSecao('Equipamento'),
                      SenpAiCard(
                        padding: const EdgeInsets.all(14),
                        child: Text(e.equipamento),
                      ),
                    ],
                    if (e.instrucoes.isNotEmpty) ...[
                      const CabecalhoSecao('Como fazer'),
                      SenpAiCard(
                        padding: const EdgeInsets.all(14),
                        child: Text(e.instrucoes, style: const TextStyle(height: 1.5)),
                      ),
                    ],
                    if (e.focos.isNotEmpty) ...[
                      const CabecalhoSecao('Foco no Kendo'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in e.focos)
                            Chip(
                              label: Text(f.rotulo),
                              backgroundColor: SenpAiColors.superficieClara,
                              side: const BorderSide(color: SenpAiColors.bordaHairline),
                              shape: SenpAiRadius.chipShape,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SenpAiColors.indigoAizome,
                        foregroundColor: SenpAiColors.washi,
                        shape: SenpAiRadius.pillShape,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.show_chart_rounded, color: SenpAiColors.bambuShinai),
                      label: const Text('EVOLUÇÃO'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => EvolucaoExercicioPage(exercicioId: e.id)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: bordaReta,
                        foregroundColor: SenpAiColors.indigoAizome,
                        backgroundColor: SenpAiColors.superficieClara,
                        side: const BorderSide(color: SenpAiColors.bordaHairline),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.healing_outlined),
                      label: const Text('REGISTRAR DOR'),
                      onPressed: () => registrarDor(context, exercicioId: e.id),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: bordaReta,
                        foregroundColor: SenpAiColors.textoSecundario,
                        backgroundColor: SenpAiColors.superficieClara,
                        side: const BorderSide(color: SenpAiColors.bordaHairline),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: Icon(e.arquivado ? Icons.unarchive_outlined : Icons.archive_outlined),
                      label: Text(e.arquivado ? 'DESARQUIVAR' : 'ARQUIVAR'),
                      onPressed: () async {
                        await repo.arquivar(e.id, arquivado: !e.arquivado);
                        if (context.mounted && !e.arquivado) {
                          avisar(context, 'Exercício arquivado. Fichas e histórico continuam iguais.');
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ],
                ),
        );
      },
    );
  }
}
