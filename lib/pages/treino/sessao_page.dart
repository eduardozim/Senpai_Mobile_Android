import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../senpai/senpai_servicos.dart';
import '../../tabata/tabata_sound.dart';
import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/dados/sugestao_repositorio.dart';
import '../../treino/execucao/descanso_timer.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/modelos/sessao.dart';
import '../../treino/modelos/wearable.dart';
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

  /// Itens da ficha feitos um lado de cada vez.
  Set<String> _cadaLado = {};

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

  /// Com a sessão em andamento, o bloqueio por tempo sem uso espera.
  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    final acesso = SenpaiServicos.instancia.acesso;
    _sessao?.sessao.status == StatusSessao.andamento ? acesso.ocupar(this) : acesso.desocupar(this);
  }

  @override
  void dispose() {
    SenpaiServicos.instancia.acesso.desocupar(this);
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
      _cadaLado = {for (final i in itens) if (i.cadaLado) i.id};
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
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(
        titulo: 'Sessão',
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
          ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
          : Column(
              children: [
                _cabecalho(s),
                Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(0, 10, 0, 20), children: _grupos(s))),
                _BarraDescanso(timer: _timer),
                if (!_finalizada)
                  Container(
                    decoration: const BoxDecoration(
                      color: SenpAiColors.superficieClara,
                      border: Border(top: BorderSide(color: SenpAiColors.bordaHairline)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SenpAiColors.indigoAizome,
                              foregroundColor: SenpAiColors.washi,
                              shape: SenpAiRadius.pillShape,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            icon: const Icon(Icons.flag_outlined, color: SenpAiColors.bambuShinai),
                            label: const Text('FINALIZAR SESSÃO',
                                style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                            onPressed: _finalizar,
                          ),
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
    final completo = s.totalSeries > 0 && s.seriesConcluidas == s.totalSeries;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: SenpAiColors.superficieClara,
        border: Border(bottom: BorderSide(color: SenpAiColors.bordaHairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _nomeFicha,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: SenpAiColors.indigoAizome,
                  ),
                ),
              ),
              if (s.sessao.status == StatusSessao.concluida) const SenpAiHanko(size: 24),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              formatarData(s.sessao.data),
              s.sessao.status.rotulo,
              '${s.seriesConcluidas}/${s.totalSeries} séries',
              if (s.sessao.rpeSessao != null) 'RPE ${s.sessao.rpeSessao}',
            ].join(' · '),
            style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
          ),
          if (s.sessao.observacao != null) ...[
            const SizedBox(height: 6),
            Text(
              s.sessao.observacao!,
              style: const TextStyle(fontStyle: FontStyle.italic, color: SenpAiColors.textoSecundario),
            ),
          ],
          if (_finalizada && _fc != null)
            ResumoFcCard(resumo: _fc!, onAtualizar: _fcLigado && !_buscandoFc ? _buscarFc : null)
          else if (_finalizada && _fcLigado && ServicoFc.temPeriodo(s.sessao))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: SenpAiColors.indigoAizome),
                icon: _buscandoFc
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: SenpAiColors.indigoAizome),
                      )
                    : const Icon(Icons.favorite_border, size: 18, color: SenpAiColors.hanko),
                label: const Text('BUSCAR DADOS DO RELÓGIO'),
                onPressed: _buscandoFc ? null : _buscarFc,
              ),
            ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: SenpAiRadius.borderPill,
            child: LinearProgressIndicator(
              value: progresso,
              color: completo ? SenpAiColors.sucesso : SenpAiColors.indigoAizome,
              backgroundColor: SenpAiColors.washi,
              minHeight: 6,
            ),
          ),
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
      for (final g in grupos) _grupo(g),
    ];
  }

  Widget _grupo(List<RegistroSerie> series) {
    final primeira = series.first;
    final e = _exercicios[primeira.exercicioId];
    if (e == null) return const SizedBox.shrink();
    final pos = _posicaoGrupo[primeira.itemFichaId];
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (pos != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${rotuloGrupo(pos.tamanho).toUpperCase()} ${pos.posicao}/${pos.tamanho}'
                      '${pos.posicao < pos.tamanho ? ' · sem descanso, siga para o próximo' : ' · descanse depois deste'}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: SenpAiColors.bambuEscuro,
                      ),
                    ),
                  ),
                Text(
                  e.nome,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SenpAiColors.indigoAizome,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${resumoPlanejado(series: series.length, alvo: primeira.alvoPlanejado, medida: e.tipoMedida, cargaKg: primeira.cargaPlanejadaKg, descansoS: primeira.descansoS)}'
                  '${e.unilateral || _cadaLado.contains(primeira.itemFichaId) ? ' · $textoCadaLado' : ''}',
                  style: const TextStyle(
                    color: SenpAiColors.textoSecundario,
                    fontSize: 13,
                    fontFeatures: senpAiTabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (var i = 0; i < series.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 56),
            _linhaSerie(series[i], e),
          ],
        ],
      ),
    );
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
        activeColor: SenpAiColors.sucesso,
        onChanged: _finalizada ? null : (_) => _alternar(r),
      ),
      title: Text(
        'Série ${r.numero}',
        style: TextStyle(
          fontWeight: r.concluida ? FontWeight.w700 : FontWeight.w500,
          color: r.concluida ? SenpAiColors.sucesso : SenpAiColors.textoPrincipal,
        ),
      ),
      subtitle: Text(
        resumoPlanejado(alvo: alvo, medida: e.tipoMedida, cargaKg: carga) + (alterado ? ' (ajustado)' : ''),
        style: TextStyle(
          color: r.concluida ? SenpAiColors.indigoAizome : SenpAiColors.textoSecundario,
          fontFeatures: senpAiTabularFigures,
        ),
      ),
      onTap: _finalizada ? null : () => _editarValores(r, e),
      trailing: r.objetivo == ObjetivoItem.velocidade
          ? IconButton(
              tooltip: 'Execução rápida/explosiva',
              icon: Icon(
                r.rapida == true ? Icons.bolt_rounded : Icons.bolt_outlined,
                color: r.rapida == true ? SenpAiColors.bambuEscuro : SenpAiColors.neutro,
              ),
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

/// Barra fixa com a contagem do descanso, +15 s e pular (Modo Escuro SenpAI).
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
          color: SenpAiColors.indigoAizome,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: timer.progresso,
                color: SenpAiColors.bambuShinai,
                backgroundColor: SenpAiColors.elevadoEscuro,
                minHeight: 4,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Text(
                      'DESCANSO',
                      style: TextStyle(
                        color: SenpAiColors.bambuShinai,
                        letterSpacing: 1.8,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$m:$s',
                      style: const TextStyle(
                        color: SenpAiColors.washi,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        fontFeatures: senpAiTabularFigures,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => timer.adicionar(15),
                      child: const Text('+15 S', style: TextStyle(color: SenpAiColors.bambuShinai)),
                    ),
                    TextButton(
                      onPressed: timer.pular,
                      child: const Text('PULAR', style: TextStyle(color: SenpAiColors.washi)),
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
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: Text(
          '${widget.exercicio.nome}: série ${widget.registro.numero}',
          style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600),
        ),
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
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Row(
          children: [
            Expanded(
              child: Text(
                'Finalizar sessão',
                style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600),
              ),
            ),
            SenpAiHanko(size: 24),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.feitas} de ${widget.total} séries feitas.',
                style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: senpAiTabularFigures)),
            if (widget.feitas == 0)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Sem séries feitas, a sessão fica como pulada.',
                  style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Esforço da sessão (RPE): ${_rpe.round()}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: SenpAiColors.indigoAizome,
                fontFeatures: senpAiTabularFigures,
              ),
            ),
            Slider(
              value: _rpe,
              min: 1,
              max: 10,
              divisions: 9,
              activeColor: SenpAiColors.indigoAizome,
              label: '${_rpe.round()}',
              onChanged: (v) => setState(() => _rpe = v),
            ),
            const Text('1 = muito leve · 10 = máximo',
                style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario)),
            const SizedBox(height: 12),
            TextField(
              controller: _obs,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () => Navigator.of(context).pop((_rpe.round(), _obs.text)),
            child: const Text('FINALIZAR', style: TextStyle(fontWeight: FontWeight.w700)),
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
      shape: SenpAiRadius.dialogShape,
      backgroundColor: SenpAiColors.superficieClara,
      title: const Text('Progressão',
          style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (n > 0) Text(n == 1 ? '1 sugestão nova para avaliar.' : '$n sugestões novas para avaliar.'),
            for (final a in resultado.avisos)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2, right: 6),
                      child: Icon(Icons.warning_amber_rounded, size: 16, color: SenpAiColors.erro),
                    ),
                    Expanded(
                      child: Text(a, style: const TextStyle(color: SenpAiColors.erro, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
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
