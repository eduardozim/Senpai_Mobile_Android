import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/treino_servicos.dart';
import 'agendar_page.dart';
import 'exercicios_aba.dart';
import 'item_editor_page.dart';
import 'treino_comum.dart';

/// Criação e edição de ficha: nome, foco e exercícios (reordenáveis).
class FichaEditorPage extends StatefulWidget {
  /// null para uma ficha nova.
  final FichaCompleta? original;

  /// [original] ainda não foi salva (ex.: montada de um modelo).
  final bool nova;
  const FichaEditorPage({super.key, this.original, this.nova = false});

  @override
  State<FichaEditorPage> createState() => _FichaEditorPageState();
}

class _FichaEditorPageState extends State<FichaEditorPage> {
  late final _nome = TextEditingController(text: widget.original?.ficha.nome);
  late FocoKendo? _foco = widget.original?.ficha.foco;
  late DateTime? _inicio = widget.original?.ficha.inicio;
  late DateTime? _fim = widget.original?.ficha.fim;
  late List<ItemFicha> _itens = normalizarGrupos([...?widget.original?.itens]);
  late final String _fichaId = widget.original?.ficha.id ?? novoId();
  Map<String, Exercicio> _exercicios = {};
  late bool _alterado = widget.nova;

  @override
  void initState() {
    super.initState();
    _nome.addListener(() => _alterado = true);
    TreinoServicos.instancia.exercicios.listar(incluirArquivados: true).then((lista) {
      if (mounted) setState(() => _exercicios = {for (final e in lista) e.id: e});
    });
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  void _mudar(VoidCallback f) => setState(() {
        f();
        _itens = normalizarGrupos(_itens);
        _alterado = true;
      });

  /// Junta o item [i] com o seguinte num bi-set/tri-set.
  void _juntar(int i) {
    final a = _itens[i], b = _itens[i + 1];
    final tamanho = (posicaoNoGrupo(_itens, i)?.tamanho ?? 1) + (posicaoNoGrupo(_itens, i + 1)?.tamanho ?? 1);
    if (tamanho > maxItensGrupo) {
      avisar(context, 'Um grupo tem no máximo $maxItensGrupo exercícios (tri-set).');
      return;
    }
    final grupo = a.grupo ?? b.grupo ?? (_itens.map((x) => x.grupo ?? 0).fold(0, (m, g) => g > m ? g : m) + 1);
    _mudar(() {
      for (var k = 0; k < _itens.length; k++) {
        final g = _itens[k].grupo;
        final doGrupo = k == i || k == i + 1 || (g != null && (g == a.grupo || g == b.grupo));
        if (doGrupo) _itens[k] = _itens[k].copyWith(grupo: grupo);
      }
    });
  }

  /// Tira o item [i] do grupo (separando-o dos vizinhos).
  void _separar(int i) => _mudar(() {
        final g = _itens[i].grupo;
        _itens[i] = _itens[i].copyWith(limparGrupo: true);
        // Os itens depois dele ganham um grupo novo, para não se juntarem aos de antes.
        final novo = _itens.map((x) => x.grupo ?? 0).fold(0, (m, x) => x > m ? x : m) + 1;
        for (var k = i + 1; k < _itens.length && _itens[k].grupo == g; k++) {
          _itens[k] = _itens[k].copyWith(grupo: novo);
        }
      });

  Future<void> _adicionar() async {
    final e = await Navigator.of(context).push<Exercicio>(
      MaterialPageRoute(builder: (_) => const SeletorExercicioPage()),
    );
    if (e == null || !mounted) return;
    _exercicios[e.id] = e;
    final item = await Navigator.of(context).push<ItemFicha>(
      MaterialPageRoute(builder: (_) => ItemEditorPage(exercicio: e, fichaId: _fichaId)),
    );
    if (item != null) _mudar(() => _itens.add(item));
  }

  Future<void> _editar(int indice) async {
    final item = _itens[indice];
    final e = _exercicios[item.exercicioId];
    if (e == null) return;
    final editado = await Navigator.of(context).push<ItemFicha>(
      MaterialPageRoute(builder: (_) => ItemEditorPage(exercicio: e, fichaId: _fichaId, item: item)),
    );
    if (editado != null) _mudar(() => _itens[indice] = editado);
  }

  Widget _campoData(String rotulo, DateTime? valor, void Function(DateTime?) aoMudar) => Expanded(
        child: InkWell(
          onTap: () async {
            final base = valor ?? _inicio ?? soData(DateTime.now());
            final d = await showDatePicker(
              context: context,
              initialDate: base,
              firstDate: DateTime(base.year - 2),
              lastDate: DateTime(base.year + 3, 12, 31),
            );
            if (d != null) _mudar(() => aoMudar(soData(d)));
          },
          child: InputDecorator(
            isEmpty: valor == null,
            decoration: InputDecoration(
              labelText: rotulo,
              isDense: true,
              filled: true,
              fillColor: SenpAiColors.superficieClara,
              border: bordaCampo,
              enabledBorder: bordaCampo,
              focusedBorder: bordaCampoFoco,
              suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              suffixIcon: valor == null
                  ? const Icon(Icons.calendar_today_outlined, size: 18, color: SenpAiColors.bambuEscuro)
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18, color: SenpAiColors.neutro),
                      tooltip: 'Limpar ${rotulo.toLowerCase()}',
                      onPressed: () => _mudar(() => aoMudar(null)),
                    ),
            ),
            child: Text(valor == null ? '' : formatarDataCompleta(valor)),
          ),
        ),
      );

  Future<FichaCompleta?> _salvar() async {
    final ficha = FichaTreino(
      id: _fichaId,
      nome: _nome.text.trim(),
      foco: _foco,
      origem: widget.original?.ficha.origem ?? OrigemFicha.manual,
      arquivada: widget.original?.ficha.arquivada ?? false,
      criadaEm: widget.original?.ficha.criadaEm ?? DateTime.now(),
      inicio: _inicio,
      fim: _fim,
      diasSemana: widget.original?.ficha.diasSemana ?? const {},
    );
    final completa = FichaCompleta(ficha, _itens);
    final erro = completa.validar();
    if (erro != null) {
      avisar(context, erro);
      return null;
    }
    final salva = await TreinoServicos.instancia.fichas.salvar(completa);
    _alterado = false;
    return salva;
  }

  Future<void> _salvarESair() async {
    final salva = await _salvar();
    if (salva != null && mounted) Navigator.of(context).pop(salva);
  }

  Future<void> _salvarEAgendar() async {
    if (_itens.isEmpty) {
      avisar(context, 'Adicione pelo menos um exercício antes de agendar.');
      return;
    }
    final salva = await _salvar();
    if (salva == null || !mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => AgendarPage(ficha: salva.ficha)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final sair = !_alterado ||
            await confirmar(context,
                titulo: 'Descartar alterações?', mensagem: 'As mudanças nesta ficha não foram salvas.', acao: 'DESCARTAR');
        if (sair && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: SenpAiColors.fundoClaro,
        appBar: appBarSenpai(
          titulo: widget.original == null || widget.nova ? 'Nova ficha' : 'Editar ficha',
          actions: [IconButton(icon: const Icon(Icons.check_rounded), tooltip: 'Salvar', onPressed: _salvarESair)],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _nome,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nome da ficha',
                  hintText: 'Ex.: Treino A: pernas e explosão',
                  filled: true,
                  fillColor: SenpAiColors.superficieClara,
                  border: bordaCampo,
                  enabledBorder: bordaCampo,
                  focusedBorder: bordaCampoFoco,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: DropdownButtonFormField<FocoKendo?>(
                initialValue: _foco,
                decoration: const InputDecoration(
                  labelText: 'Foco principal (opcional)',
                  filled: true,
                  fillColor: SenpAiColors.superficieClara,
                  border: bordaCampo,
                  enabledBorder: bordaCampo,
                  focusedBorder: bordaCampoFoco,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Nenhum')),
                  for (final f in FocoKendo.values) DropdownMenuItem(value: f, child: Text(f.rotulo)),
                ],
                onChanged: (v) => _mudar(() => _foco = v),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Row(
                children: [
                  _campoData('Início', _inicio, (d) => _inicio = d),
                  const SizedBox(width: 10),
                  _campoData('Fim', _fim, (d) => _fim = d),
                ],
              ),
            ),
            const CabecalhoSecao('Exercícios'),
            Expanded(
              child: _itens.isEmpty
                  ? const ListaVazia(icone: Icons.fitness_center, mensagem: 'Nenhum exercício na ficha.')
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _itens.length,
                      // onReorderItem já desconta o item removido do índice novo.
                      onReorderItem: (de, para) => _mudar(() => _itens.insert(para, _itens.removeAt(de))),
                      itemBuilder: (context, i) {
                        final item = _itens[i];
                        final e = _exercicios[item.exercicioId];
                        final pos = posicaoNoGrupo(_itens, i);
                        return SenpAiCard(
                          key: ValueKey(item.id),
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: ListTile(
                            leading: ReorderableDragStartListener(
                              index: i,
                              child: const Icon(Icons.drag_handle_rounded, color: SenpAiColors.neutro),
                            ),
                            title: pos == null
                                ? Text(
                                    e?.nome ?? '...',
                                    style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                                  )
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${rotuloGrupo(pos.tamanho).toUpperCase()} ${pos.posicao}/${pos.tamanho}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.4,
                                          color: SenpAiColors.bambuEscuro,
                                        ),
                                      ),
                                      Text(
                                        e?.nome ?? '...',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: SenpAiColors.indigoAizome,
                                        ),
                                      ),
                                    ],
                                  ),
                            subtitle: Text(
                              e == null
                                  ? ''
                                  : '${resumoPlanejado(series: item.series, alvo: item.alvo, medida: e.tipoMedida, cargaKg: item.cargaKg, descansoS: item.descansoS)}'
                                      '${e.unilateral || item.cadaLado ? ' · cada lado' : ''}'
                                      '\n${item.objetivo.rotulo}',
                              style: const TextStyle(
                                color: SenpAiColors.textoSecundario,
                                fontFeatures: senpAiTabularFigures,
                              ),
                            ),
                            isThreeLine: true,
                            onTap: () => _editar(i),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // O último de um bi-set pode puxar o próximo (vira
                                // tri-set); os demais do grupo podem sair dele.
                                if (i < _itens.length - 1 &&
                                    (pos == null || (pos.posicao == pos.tamanho && pos.tamanho < maxItensGrupo)))
                                  IconButton(
                                    icon: const Icon(Icons.link_rounded, color: SenpAiColors.bambuEscuro),
                                    tooltip: 'Juntar com o próximo (bi-set/tri-set)',
                                    onPressed: () => _juntar(i),
                                  )
                                else if (pos != null)
                                  IconButton(
                                    icon: const Icon(Icons.link_off_rounded, color: SenpAiColors.bambuEscuro),
                                    tooltip: 'Separar do grupo',
                                    onPressed: () => _separar(i),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.close_rounded, color: SenpAiColors.neutro),
                                  tooltip: 'Remover',
                                  onPressed: () => _mudar(() => _itens.removeAt(i)),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: SenpAiColors.superficieClara,
                border: Border(top: BorderSide(color: SenpAiColors.bordaHairline)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: bordaReta,
                            foregroundColor: SenpAiColors.indigoAizome,
                            side: const BorderSide(color: SenpAiColors.indigoAizome, width: 1.2),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('EXERCÍCIO'),
                          onPressed: _adicionar,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SenpAiColors.indigoAizome,
                            foregroundColor: SenpAiColors.washi,
                            shape: SenpAiRadius.pillShape,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.event_rounded, color: SenpAiColors.bambuShinai),
                          label: const Text('SALVAR E AGENDAR'),
                          onPressed: _salvarEAgendar,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
