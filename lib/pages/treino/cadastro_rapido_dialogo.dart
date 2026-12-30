import 'package:flutter/material.dart';

import '../../theme/senpai_theme.dart';
import '../../treino/leitura/cadastro_rapido.dart';
import '../../treino/leitura/leitor_ficha.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/treino_servicos.dart';
import 'exercicio_form_page.dart';
import 'treino_comum.dart';

/// Cadastra em poucos toques um exercício lido da ficha (D-046). Devolve o
/// exercício já salvo, ou null se cancelado.
Future<Exercicio?> cadastrarDaFicha(BuildContext context, LinhaLida linha) =>
    showDialog<Exercicio>(context: context, builder: (_) => _CadastroRapido(exercicioDaLinha(linha)));

class _CadastroRapido extends StatefulWidget {
  final Exercicio sugestao;
  const _CadastroRapido(this.sugestao);

  @override
  State<_CadastroRapido> createState() => _CadastroRapidoState();
}

class _CadastroRapidoState extends State<_CadastroRapido> {
  late final _nome = TextEditingController(text: widget.sugestao.nome);
  late var _categoria = widget.sugestao.categoria;
  var _noCatalogo = true;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  // "Só nesta ficha" fica arquivado: a ficha e o histórico usam, mas ele não
  // aparece no catálogo. Dá para desarquivar depois.
  Exercicio get _exercicio =>
      widget.sugestao.copyWith(nome: _nome.text.trim(), categoria: _categoria, arquivado: !_noCatalogo);

  Future<void> _salvar() async {
    final e = _exercicio;
    final erro = e.validar();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    await TreinoServicos.instancia.exercicios.salvar(e);
    if (mounted) Navigator.of(context).pop(e);
  }

  Future<void> _maisOpcoes() async {
    final e = await Navigator.of(context)
        .push<Exercicio>(MaterialPageRoute(builder: (_) => ExercicioFormPage(modelo: _exercicio)));
    if (e != null && mounted) Navigator.of(context).pop(e);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Text(
          'Cadastrar exercício',
          style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nome,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
                decoration: const InputDecoration(
                  labelText: 'Nome curto',
                  border: bordaCampo,
                  enabledBorder: bordaCampo,
                  focusedBorder: bordaCampoFoco,
                ),
              ),
              if (widget.sugestao.sinonimos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Na ficha: ${widget.sugestao.sinonimos.first}',
                    style: const TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
                  ),
                ),
              const SizedBox(height: 14),
              DropdownButtonFormField<CategoriaExercicio>(
                initialValue: _categoria,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: bordaCampo,
                  enabledBorder: bordaCampo,
                  focusedBorder: bordaCampoFoco,
                ),
                items: [for (final c in CategoriaExercicio.values) DropdownMenuItem(value: c, child: Text(c.rotulo))],
                onChanged: (v) => setState(() => _categoria = v!),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Guardar no catálogo', style: TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text(_noCatalogo ? 'Fica disponível para outras fichas' : 'Vale só para esta ficha'),
                value: _noCatalogo,
                activeTrackColor: SenpAiColors.indigoAizome,
                onChanged: (v) => setState(() => _noCatalogo = v),
              ),
              TextButton(onPressed: _maisOpcoes, child: const Text('MAIS OPÇÕES')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(
            onPressed: _salvar,
            child: const Text('CADASTRAR', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      );
}
