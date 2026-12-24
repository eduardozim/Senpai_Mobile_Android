import 'package:flutter/material.dart';

import '../../theme/senpai_theme.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/kendo.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

/// Perfil do kendoca: graduação, keiko, dias de treino, duração, equipamentos
/// e regiões sensíveis.
class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  final _restricoes = TextEditingController();
  bool _carregado = false;
  String? _graduacao;
  Set<int> _keiko = {};
  Set<int> _keikoForte = {};
  Set<int> _treino = {};
  int _duracao = 45;
  Set<Equipamento> _equipamentos = {};
  Set<RegiaoSensivel> _regioes = {};

  /// O perfil lido, para manter o que esta tela não edita (FC máxima, que
  /// fica em "Relógio e saúde").
  PerfilKendoca _lido = PerfilKendoca.vazio;

  @override
  void initState() {
    super.initState();
    TreinoServicos.instancia.kendo.perfil().then((p) {
      if (!mounted) return;
      setState(() {
        _lido = p;
        _graduacao = p.graduacao;
        _keiko = {...p.diasKeiko};
        _keikoForte = {...p.diasKeikoForte};
        _treino = {...p.diasTreino};
        _duracao = p.duracaoSessaoMin;
        _equipamentos = {...p.equipamentos};
        _regioes = {...p.regioesSensiveis};
        _restricoes.text = p.restricoes;
        _carregado = true;
      });
    });
  }

  @override
  void dispose() {
    _restricoes.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final perfil = PerfilKendoca(
      graduacao: _graduacao,
      diasKeiko: _keiko,
      diasKeikoForte: _keikoForte.intersection(_keiko),
      diasTreino: _treino,
      duracaoSessaoMin: _duracao,
      equipamentos: _equipamentos,
      regioesSensiveis: _regioes,
      restricoes: _restricoes.text.trim(),
      fcMaxima: _lido.fcMaxima,
      fcMaximaEstimada: _lido.fcMaximaEstimada,
    );
    final erro = perfil.validar();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    await TreinoServicos.instancia.kendo.salvarPerfil(perfil);
    if (!mounted) return;
    avisar(context, 'Perfil salvo.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(
        titulo: 'Perfil',
        actions: [
          IconButton(icon: const Icon(Icons.check_rounded), tooltip: 'Salvar', onPressed: _carregado ? _salvar : null),
        ],
      ),
      body: !_carregado
          ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                const CabecalhoSecao('Graduação'),
                DropdownButtonFormField<String?>(
                  initialValue: _graduacao,
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: SenpAiColors.superficieClara,
                    border: bordaCampo,
                    enabledBorder: bordaCampo,
                    focusedBorder: bordaCampoFoco,
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Não informada')),
                    for (final g in graduacoes) DropdownMenuItem<String?>(value: g, child: Text(rotuloGraduacao(g))),
                  ],
                  onChanged: (v) => setState(() => _graduacao = v),
                ),
                const CabecalhoSecao('Dias de keiko'),
                _Dias(
                  selecionados: _keiko,
                  onChanged: (d) => setState(() {
                    _keiko = d;
                    _keikoForte = _keikoForte.intersection(d);
                  }),
                ),
                if (_keiko.isNotEmpty) ...[
                  const CabecalhoSecao('Keiko forte'),
                  const Text(
                    'Nos dias marcados, o app avisa sobre treino pesado de pernas nas 48 h anteriores.',
                    style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
                  ),
                  const SizedBox(height: 6),
                  _Dias(
                    selecionados: _keikoForte,
                    disponiveis: _keiko,
                    onChanged: (d) => setState(() => _keikoForte = d),
                  ),
                ],
                const CabecalhoSecao('Dias para musculação'),
                _Dias(selecionados: _treino, onChanged: (d) => setState(() => _treino = d)),
                const CabecalhoSecao('Duração da sessão'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in duracoesSessao)
                      ChoiceChip(
                        label: Text('$m min'),
                        selected: _duracao == m,
                        shape: SenpAiRadius.chipShape,
                        showCheckmark: false,
                        backgroundColor: SenpAiColors.superficieClara,
                        selectedColor: SenpAiColors.indigoAizome,
                        side: BorderSide(color: _duracao == m ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
                        labelStyle: TextStyle(
                          color: _duracao == m ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                          fontWeight: _duracao == m ? FontWeight.w600 : FontWeight.w500,
                        ),
                        onSelected: (_) => setState(() => _duracao = m),
                      ),
                  ],
                ),
                const CabecalhoSecao('Equipamentos'),
                const Text(
                  'Sem nenhum marcado, os modelos usam todos os exercícios.',
                  style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
                ),
                const SizedBox(height: 6),
                _Opcoes<Equipamento>(
                  valores: Equipamento.values,
                  rotulo: (e) => e.rotulo,
                  selecionados: _equipamentos,
                  onChanged: (s) => setState(() => _equipamentos = s),
                ),
                const CabecalhoSecao('Regiões que pedem cuidado'),
                _Opcoes<RegiaoSensivel>(
                  valores: RegiaoSensivel.values,
                  rotulo: (r) => r.rotulo,
                  selecionados: _regioes,
                  onChanged: (s) => setState(() => _regioes = s),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _restricoes,
                  maxLines: 3,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Lesões e restrições (opcional)',
                    filled: true,
                    fillColor: SenpAiColors.superficieClara,
                    border: bordaCampo,
                    enabledBorder: bordaCampo,
                    focusedBorder: bordaCampoFoco,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Seleção de dias da semana (1 = segunda ... 7 = domingo).
class _Dias extends StatelessWidget {
  final Set<int> selecionados;
  final Set<int>? disponiveis;
  final ValueChanged<Set<int>> onChanged;
  const _Dias({required this.selecionados, required this.onChanged, this.disponiveis});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (var d = 1; d <= 7; d++)
            if (disponiveis == null || disponiveis!.contains(d))
              FilterChip(
                label: Text(diaSemanaCurto(d)),
                selected: selecionados.contains(d),
                shape: SenpAiRadius.chipShape,
                showCheckmark: false,
                backgroundColor: SenpAiColors.superficieClara,
                selectedColor: SenpAiColors.indigoAizome,
                side: BorderSide(
                  color: selecionados.contains(d) ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline,
                ),
                labelStyle: TextStyle(
                  color: selecionados.contains(d) ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                  fontWeight: selecionados.contains(d) ? FontWeight.w600 : FontWeight.w500,
                ),
                onSelected: (sim) => onChanged(sim ? {...selecionados, d} : ({...selecionados}..remove(d))),
              ),
        ],
      );
}

class _Opcoes<T> extends StatelessWidget {
  final List<T> valores;
  final String Function(T) rotulo;
  final Set<T> selecionados;
  final ValueChanged<Set<T>> onChanged;
  const _Opcoes({required this.valores, required this.rotulo, required this.selecionados, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final v in valores)
            FilterChip(
              label: Text(rotulo(v)),
              selected: selecionados.contains(v),
              shape: SenpAiRadius.chipShape,
              showCheckmark: false,
              backgroundColor: SenpAiColors.superficieClara,
              selectedColor: SenpAiColors.indigoAizome,
              side: BorderSide(
                color: selecionados.contains(v) ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline,
              ),
              labelStyle: TextStyle(
                color: selecionados.contains(v) ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                fontWeight: selecionados.contains(v) ? FontWeight.w600 : FontWeight.w500,
              ),
              onSelected: (sim) => onChanged(sim ? {...selecionados, v} : ({...selecionados}..remove(v))),
            ),
        ],
      );
}
