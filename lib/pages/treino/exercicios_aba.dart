import 'package:flutter/material.dart';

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
      backgroundColor: Colors.transparent,
      body: ListaExercicios(
        onSelecionar: (e) => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ExercicioDetalhePage(exercicioId: e.id)),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'novo-exercicio',
        tooltip: 'Novo exercício',
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        shape: bordaReta,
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
        backgroundColor: Colors.white,
        appBar: AppBar(title: tituloAppBar('Escolher exercício'), centerTitle: true),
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar exercício',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.zero),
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
              if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
              final lista = ExercicioRepositorio.filtrar(snap.data!, categoria: _categoria, busca: _busca);
              if (lista.isEmpty) {
                return const ListaVazia(icone: Icons.search_off, mensagem: 'Nenhum exercício encontrado.');
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: lista.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final e = lista[i];
                  return ListTile(
                    title: Text(e.nome),
                    subtitle: Text(
                      [e.categoria.rotulo, if (e.unilateral) 'unilateral', e.tipoMedida.unidade].join(' · '),
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    trailing: e.personalizado ? const Icon(Icons.person_outline, size: 18) : null,
                    onTap: () => widget.onSelecionar(e),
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
          shape: bordaReta,
          selectedColor: Colors.black,
          labelStyle: TextStyle(color: selecionado ? Colors.white : Colors.black),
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
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: tituloAppBar('Exercício'),
            centerTitle: true,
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
              ? const Center(child: CircularProgressIndicator(color: Colors.black))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(e.nome, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      [
                        e.categoria.rotulo,
                        if (e.unilateral) 'Unilateral',
                        'Medido em ${e.tipoMedida.unidade}',
                        if (e.personalizado) 'Criado por você',
                        if (e.arquivado) 'Arquivado',
                      ].join(' · '),
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    if (e.sinonimos.isNotEmpty) ...[
                      const CabecalhoSecao('Outros nomes'),
                      Text(e.sinonimos.join(', ')),
                    ],
                    if (e.equipamento.isNotEmpty) ...[
                      const CabecalhoSecao('Equipamento'),
                      Text(e.equipamento),
                    ],
                    if (e.instrucoes.isNotEmpty) ...[
                      const CabecalhoSecao('Como fazer'),
                      Text(e.instrucoes),
                    ],
                    if (e.focos.isNotEmpty) ...[
                      const CabecalhoSecao('Foco no Kendo'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final f in e.focos) Chip(label: Text(f.rotulo), shape: bordaReta)],
                      ),
                    ],
                    const SizedBox(height: 32),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: bordaReta,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.show_chart),
                      label: const Text('EVOLUÇÃO'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => EvolucaoExercicioPage(exercicioId: e.id)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: bordaReta,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.healing_outlined),
                      label: const Text('REGISTRAR DOR'),
                      onPressed: () => registrarDor(context, exercicioId: e.id),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: bordaReta,
                        foregroundColor: Colors.black,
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
