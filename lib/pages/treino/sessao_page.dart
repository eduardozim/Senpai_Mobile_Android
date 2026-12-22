import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../tabata/tabata_sound.dart';
import '../../treino/execucao/descanso_timer.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/modelos/sessao.dart';
import '../../treino/modelos/wearable.dart';
import '../../treino/dados/sugestao_repositorio.dart';
import '../../treino/treino_servicos.dart';
import '../../treino/wearable/fonte_wearable.dart';
import '../../treino/wearable/servico_fc.dart';
import 'dores_page.dart';
import 'resumo_fc_card.dart';
import 'sugestoes_page.dart';
import 'treino_comum.dart';

/// Execução da sessão: checklist por série, realizado editável, timer de
/// descanso e finalização com RPE. Cada marcação é salva na hora.
class SessaoPage extends StatefulWidget {
  final String sessaoId;
  const SessaoPage({super.key, required this.sessaoId});

  @override
  State<SessaoPage> createState() => _SessaoPageState();
}

class _SessaoPageState extends State<SessaoPage> {
  final _servicos = TreinoServicos.instancia;
  late final _timer = DescansoTimer(onContagem: TabataSound.short, onFim: TabataSound.long);
  SessaoCompleta? _sessao;
  String _nomeFicha = '';
  Map<String, Exercicio> _exercicios = {};

  /// Bi-set/tri-set de cada item da ficha (pelo id do item).
  Map<String, ({int posicao, int tamanho})> _posicaoGrupo = {};

  /// FC lida do relógio (F5-A) e se a leitura está ligada neste celular.
  ResumoFc? _fc;
  bool _fcLigado = false;
  bool _buscandoFc = false;

  bool get _finalizada {
    final s = _sessao?.sessao.status;
    return s == StatusSessao.concluida || s == StatusSessao.parcial || s == StatusSessao.pulada;
  }

  @override
  void initState() {
    super.initState();
    _carregar();
    _ligarTela(true);
  }

  @override
  void dispose() {
    _timer.dispose();
    _ligarTela(false);
    super.dispose();
  }

  Future<void> _ligarTela(bool ligar) async {
    try {
      ligar ? await WakelockPlus.enable() : await WakelockPlus.disable();
    } catch (_) {
      // Sem suporte (ex.: testes): segue sem manter a tela acesa.
    }
  }

  Future<void> _carregar() async {
    final sessao = await _servicos.sessoes.obter(widget.sessaoId);
    if (sessao == null) return;
    final ficha = await _servicos.fichas.obter(sessao.sessao.fichaId);
    final exercicios = await _servicos.exercicios.listar(incluirArquivados: true);
    final fc = await _servicos.resumosFc.obter(widget.sessaoId);
    final fcLigado = await _servicos.fc.ligado();
    if (!mounted) return;
    setState(() {
      _sessao = sessao;
      _fc = fc;
      _fcLigado = fcLigado;
      _nomeFicha = ficha?.ficha.nome ?? '';
      _exercicios = {for (final e in exercicios) e.id: e};
      final itens = ficha?.itens ?? const <ItemFicha>[];
      _posicaoGrupo = {for (var i = 0; i < itens.length; i++) itens[i].id: ?posicaoNoGrupo(itens, i)};
    });
  }

  Future<void> _gravar(RegistroSerie novo) async {
    final atual = _sessao!;
    setState(() {
      _sessao = SessaoCompleta(atual.sessao, [for (final r in atual.registros) r.id == novo.id ? novo : r]);
    });
    await _servicos.sessoes.atualizarRegistro(novo);
  }

  Future<void> _alternar(RegistroSerie r) async {
    if (r.concluida) {
      await _gravar(r.desfazer());
      return;
    }
    if (_sessao!.sessao.status == StatusSessao.planejada) {
      await _servicos.sessoes.iniciar(widget.sessaoId);
      final s = _sessao!;
      setState(() => _sessao = SessaoCompleta(s.sessao.copyWith(status: StatusSessao.andamento), s.registros));
    }
    await _gravar(r.concluir());
    final faltam = _sessao!.registros.any((x) => !x.concluida);
    final pos = _posicaoGrupo[r.itemFichaId];
    if (faltam && pos != null && pos.posicao < pos.tamanho) {
      // Bi-set/tri-set: segue para o próximo exercício do grupo sem descanso.
      _timer.pular();
    } else if (faltam) {
      _timer.iniciar(r.descansoS);
    } else {
      _timer.pular();
    }
  }

  Future<void> _editarValores(RegistroSerie r, Exercicio e) async {
    final valores = await showDialog<(int, double?)>(
      context: context,
      builder: (_) => _DialogoValores(registro: r, exercicio: e),
    );
    if (valores == null) return;
    final (valorAlvo, valorCarga) = valores;
    final novo = RegistroSerie(
      id: r.id,
      sessaoId: r.sessaoId,
      itemFichaId: r.itemFichaId,
      exercicioId: r.exercicioId,
      ordemItem: r.ordemItem,
      numero: r.numero,
      objetivo: r.objetivo,
      alvoPlanejado: r.alvoPlanejado,
      cargaPlanejadaKg: r.cargaPlanejadaKg,
      descansoS: r.descansoS,
      alvoFeito: valorAlvo,
      cargaFeitaKg: valorCarga,
      concluida: r.concluida,
      rpe: r.rpe,
      rapida: r.rapida,
    );
    final erro = novo.validar();
    if (erro != null) {
      if (mounted) avisar(context, erro);
      return;
    }
    await _gravar(novo);
  }

  Future<void> _finalizar() async {
    final s = _sessao!;
    final resultado = await showDialog<(int, String)>(
      context: context,
      builder: (_) => _DialogoFinalizar(feitas: s.seriesConcluidas, total: s.totalSeries),
    );
    if (resultado == null) return;
    final (rpe, observacao) = resultado;
    _timer.pular();
    final finalizada = await _servicos.sessoes.finalizar(widget.sessaoId, rpe: rpe, observacao: observacao);
    await _lerFcAoFinalizar(finalizada);
    final geradas = await _servicos.sugestoes.gerarParaSessao(widget.sessaoId);
    if (!mounted) return;
    avisar(context, 'Sessão ${finalizada.status.rotulo.toLowerCase()}.');
    if (geradas.vazio) {
      Navigator.of(context).pop();
      return;
    }
    final ver = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoProgressao(resultado: geradas),
    );
    if (!mounted) return;
    if (ver == true) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SugestoesPage()));
    } else {
      Navigator.of(context).pop();
    }
  }

  /// Tenta ler o relógio logo ao finalizar, sem avisar se falhar: o relógio
  /// costuma sincronizar depois, e a sessão finalizada oferece ler de novo.
  Future<void> _lerFcAoFinalizar(Sessao sessao) async {
    if (!_fcLigado || !ServicoFc.temPeriodo(sessao)) return;
    try {
      await _servicos.fc.buscar(sessao);
    } on ErroWearable {
      // Segue sem os dados do relógio.
    }
  }

  Future<void> _buscarFc() async {
    final sessao = _sessao?.sessao;
    if (sessao == null || _buscandoFc) return;
    setState(() => _buscandoFc = true);
    String? aviso;
    ResumoFc? resumo;
    try {
      resumo = await _servicos.fc.buscar(sessao);
      if (resumo == null) {
        aviso = 'O relógio ainda não tem dados deste horário. Sincronize o relógio e tente de novo.';
      }
    } on ErroWearable catch (e) {
      aviso = e.mensagem;
    }
    if (!mounted) return;
    setState(() {
      _buscandoFc = false;
      _fc = resumo ?? _fc;
    });
    if (aviso != null) avisar(context, aviso);
  }

  /// Exercícios da sessão, na ordem, para o registro de dor.
  List<Exercicio> get _exerciciosDaSessao {
    final ids = <String>{for (final r in _sessao?.registros ?? const <RegistroSerie>[]) r.exercicioId};
    return [for (final id in ids) ?_exercicios[id]];
  }

  @override
  Widget build(BuildContext context) {
    final s = _sessao;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: tituloAppBar('Sessão'),
        centerTitle: true,
        actions: [
          if (s != null)
            IconButton(
              icon: const Icon(Icons.healing_outlined),
              tooltip: 'Registrar dor',
              onPressed: () => registrarDor(context, exercicios: _exerciciosDaSessao),
            ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator(color: Colors.black))
          : Column(
              children: [
                _cabecalho(s),
                Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 16), children: _grupos(s))),
                _BarraDescanso(timer: _timer),
                if (!_finalizada)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            shape: bordaReta,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.flag_outlined),
                          label: const Text('FINALIZAR SESSÃO'),
                          onPressed: _finalizar,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _cabecalho(SessaoCompleta s) {
    final progresso = s.totalSeries == 0 ? 0.0 : s.seriesConcluidas / s.totalSeries;
    return Container(
      width: double.infinity,
      color: Colors.grey.shade100,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_nomeFicha, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(
            [
              formatarData(s.sessao.data),
              s.sessao.status.rotulo,
              '${s.seriesConcluidas}/${s.totalSeries} séries',
              if (s.sessao.rpeSessao != null) 'RPE ${s.sessao.rpeSessao}',
            ].join(' · '),
            style: TextStyle(color: Colors.grey.shade700),
          ),
          if (s.sessao.observacao != null) ...[
            const SizedBox(height: 4),
            Text(s.sessao.observacao!, style: const TextStyle(fontStyle: FontStyle.italic)),
          ],
          if (_finalizada && _fc != null)
            ResumoFcCard(resumo: _fc!, onAtualizar: _fcLigado && !_buscandoFc ? _buscarFc : null)
          else if (_finalizada && _fcLigado && ServicoFc.temPeriodo(s.sessao))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: Colors.black),
                icon: _buscandoFc
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.favorite_border, size: 18),
                label: const Text('BUSCAR DADOS DO RELÓGIO'),
                onPressed: _buscandoFc ? null : _buscarFc,
              ),
            ),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: progresso, color: Colors.black, backgroundColor: Colors.black12, minHeight: 4),
        ],
      ),
    );
  }

  List<Widget> _grupos(SessaoCompleta s) {
    // Agrupa por item da ficha, mantendo a ordem.
    final grupos = <List<RegistroSerie>>[];
    for (final r in s.registros) {
      if (grupos.isEmpty || grupos.last.first.ordemItem != r.ordemItem) {
        grupos.add([r]);
      } else {
        grupos.last.add(r);
      }
    }
    return [
      for (final g in grupos) ..._grupo(g),
    ];
  }

  List<Widget> _grupo(List<RegistroSerie> series) {
    final primeira = series.first;
    final e = _exercicios[primeira.exercicioId];
    if (e == null) return const [];
    final pos = _posicaoGrupo[primeira.itemFichaId];
    return [
      if (pos != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Text(
            '${rotuloGrupo(pos.tamanho).toUpperCase()} ${pos.posicao}/${pos.tamanho}'
            '${pos.posicao < pos.tamanho ? ' · sem descanso, siga para o próximo' : ' · descanse depois deste'}',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),
        ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, pos == null ? 18 : 2, 16, 2),
        child: Text(e.nome, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          '${resumoPlanejado(series: series.length, alvo: primeira.alvoPlanejado, medida: e.tipoMedida, cargaKg: primeira.cargaPlanejadaKg, descansoS: primeira.descansoS)}'
          '${e.unilateral ? ' · cada lado' : ''}',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
      for (final r in series) _linhaSerie(r, e),
      const Divider(height: 1),
    ];
  }

  Widget _linhaSerie(RegistroSerie r, Exercicio e) {
    final alvo = r.alvoFeito ?? r.alvoPlanejado;
    final carga = r.cargaFeitaKg ?? r.cargaPlanejadaKg;
    final alterado = r.alvoFeito != null && (r.alvoFeito != r.alvoPlanejado || r.cargaFeitaKg != r.cargaPlanejadaKg);
    return ListTile(
      dense: true,
      enabled: !_finalizada,
      leading: Checkbox(
        value: r.concluida,
        activeColor: Colors.black,
        onChanged: _finalizada ? null : (_) => _alternar(r),
      ),
      title: Text('Série ${r.numero}'),
      subtitle: Text(
        resumoPlanejado(alvo: alvo, medida: e.tipoMedida, cargaKg: carga) + (alterado ? ' (ajustado)' : ''),
        style: TextStyle(color: r.concluida ? Colors.black : Colors.grey.shade600),
      ),
      onTap: _finalizada ? null : () => _editarValores(r, e),
      trailing: r.objetivo == ObjetivoItem.velocidade
          ? IconButton(
              tooltip: 'Execução rápida/explosiva',
              icon: Icon(r.rapida == true ? Icons.bolt : Icons.bolt_outlined,
                  color: r.rapida == true ? Colors.black : Colors.black38),
              onPressed: _finalizada ? null : () => _gravar(_comRapida(r, !(r.rapida ?? false))),
            )
          : null,
    );
  }

  RegistroSerie _comRapida(RegistroSerie r, bool rapida) => RegistroSerie(
        id: r.id,
        sessaoId: r.sessaoId,
        itemFichaId: r.itemFichaId,
        exercicioId: r.exercicioId,
        ordemItem: r.ordemItem,
        numero: r.numero,
        objetivo: r.objetivo,
        alvoPlanejado: r.alvoPlanejado,
        cargaPlanejadaKg: r.cargaPlanejadaKg,
        descansoS: r.descansoS,
        alvoFeito: r.alvoFeito,
        cargaFeitaKg: r.cargaFeitaKg,
        concluida: r.concluida,
        rpe: r.rpe,
        rapida: rapida,
      );
}

/// Barra fixa com a contagem do descanso, +15 s e pular.
class _BarraDescanso extends StatelessWidget {
  final DescansoTimer timer;
  const _BarraDescanso({required this.timer});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: timer,
      builder: (context, _) {
        if (!timer.ativo) return const SizedBox.shrink();
        final m = timer.restante ~/ 60;
        final s = (timer.restante % 60).toString().padLeft(2, '0');
        return Container(
          color: Colors.black,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: timer.progresso,
                color: Colors.white,
                backgroundColor: Colors.white24,
                minHeight: 3,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const Text('DESCANSO', style: TextStyle(color: Colors.white70, letterSpacing: 2)),
                    const SizedBox(width: 12),
                    Text('$m:$s',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => timer.adicionar(15),
                      child: const Text('+15 S', style: TextStyle(color: Colors.white)),
                    ),
                    TextButton(
                      onPressed: timer.pular,
                      child: const Text('PULAR', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Ajuste do realizado numa série. Devolve (alvo, carga).
class _DialogoValores extends StatefulWidget {
  final RegistroSerie registro;
  final Exercicio exercicio;
  const _DialogoValores({required this.registro, required this.exercicio});

  @override
  State<_DialogoValores> createState() => _DialogoValoresState();
}

class _DialogoValoresState extends State<_DialogoValores> {
  late final _alvo = TextEditingController(text: '${widget.registro.alvoFeito ?? widget.registro.alvoPlanejado}');
  late final _carga = TextEditingController(text: () {
    final c = widget.registro.cargaFeitaKg ?? widget.registro.cargaPlanejadaKg;
    return c == null ? '' : formatarNumero(c);
  }());

  @override
  void dispose() {
    _alvo.dispose();
    _carga.dispose();
    super.dispose();
  }

  void _ok() {
    final alvo = int.tryParse(_alvo.text);
    final cargaTexto = _carga.text.trim();
    final carga = lerNumero(cargaTexto);
    if (alvo == null || (cargaTexto.isNotEmpty && carga == null)) {
      avisar(context, 'Valor inválido.');
      return;
    }
    Navigator.of(context).pop((alvo, carga));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: bordaReta,
        title: Text('${widget.exercicio.nome}: série ${widget.registro.numero}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CampoNumero(controller: _alvo, rotulo: 'Realizado', sufixo: widget.exercicio.tipoMedida.unidade),
            const SizedBox(height: 12),
            CampoNumero(controller: _carga, rotulo: 'Carga', sufixo: 'kg', decimal: true, dica: 'sem carga'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(onPressed: _ok, child: const Text('OK')),
        ],
      );
}

/// Esforço (RPE) e observação ao finalizar. Devolve (rpe, observação).
class _DialogoFinalizar extends StatefulWidget {
  final int feitas;
  final int total;
  const _DialogoFinalizar({required this.feitas, required this.total});

  @override
  State<_DialogoFinalizar> createState() => _DialogoFinalizarState();
}

class _DialogoFinalizarState extends State<_DialogoFinalizar> {
  final _obs = TextEditingController();
  double _rpe = 7;

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: bordaReta,
        title: const Text('Finalizar sessão'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.feitas} de ${widget.total} séries feitas.'),
            if (widget.feitas == 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Sem séries feitas, a sessão fica como pulada.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              ),
            const SizedBox(height: 16),
            Text('Esforço da sessão (RPE): ${_rpe.round()}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Slider(
              value: _rpe,
              min: 1,
              max: 10,
              divisions: 9,
              activeColor: Colors.black,
              label: '${_rpe.round()}',
              onChanged: (v) => setState(() => _rpe = v),
            ),
            Text('1 = muito leve · 10 = máximo', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 12),
            TextField(
              controller: _obs,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.zero),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () => Navigator.of(context).pop((_rpe.round(), _obs.text)),
            child: const Text('FINALIZAR'),
          ),
        ],
      );
}

/// Resumo do que a finalização gerou: sugestões novas e avisos de dor.
class _DialogoProgressao extends StatelessWidget {
  final ResultadoGeracao resultado;
  const _DialogoProgressao({required this.resultado});

  @override
  Widget build(BuildContext context) {
    final n = resultado.novas.length;
    return AlertDialog(
      shape: bordaReta,
      title: const Text('Progressão'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (n > 0) Text(n == 1 ? '1 sugestão nova para avaliar.' : '$n sugestões novas para avaliar.'),
            for (final a in resultado.avisos)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(a, style: TextStyle(color: Colors.red.shade800)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('DEPOIS')),
        if (n > 0) TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('VER SUGESTÕES')),
      ],
    );
  }
}
