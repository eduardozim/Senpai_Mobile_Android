import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/ia/contrato_ia.dart';
import '../../treino/leitura/leitor_ficha.dart';
import '../../treino/leitura/leitor_texto.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/treino_servicos.dart';
import 'exercicio_form_page.dart';
import 'exercicios_aba.dart';
import 'ficha_editor_page.dart';
import 'ia_acoes.dart';
import 'treino_comum.dart';

enum _Fonte { camera, galeria, texto, ia }

/// Leitor de texto das fotos. Trocável nos testes.
LeitorTexto leitorTextoPadrao = const LeitorTextoMlKit();

/// Ler ficha impressa (R8-A): escolhe a fonte, extrai o texto e abre a
/// revisão. Nada é salvo antes da confirmação no editor da ficha.
Future<void> lerFichaImpressa(BuildContext context) async {
  final fonte = await showModalBottomSheet<_Fonte>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SenpAiColors.superficieClara,
    shape: SenpAiRadius.sheetShape,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Text(
                'LER FICHA IMPRESSA',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: SenpAiColors.bambuEscuro,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: SenpAiColors.indigoAizome),
              title: const Text('Câmera', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Fotografe a ficha reta, com boa luz'),
              onTap: () => Navigator.of(ctx).pop(_Fonte.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: SenpAiColors.indigoAizome),
              title: const Text('Galeria', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Foto ou print já salvo'),
              onTap: () => Navigator.of(ctx).pop(_Fonte.galeria),
            ),
            ListTile(
              leading: const Icon(Icons.content_paste, color: SenpAiColors.indigoAizome),
              title: const Text('Colar texto', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Ficha recebida como mensagem'),
              onTap: () => Navigator.of(ctx).pop(_Fonte.texto),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined, color: SenpAiColors.bambuEscuro),
              title: const Text('Ler com IA', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Para fotos difíceis; requer conta SenpAI'),
              onTap: () => Navigator.of(ctx).pop(_Fonte.ia),
            ),
          ],
        ),
      ),
    ),
  );
  if (fonte == null || !context.mounted) return;
  if (fonte == _Fonte.ia) return _lerComIa(context);

  List<LinhaTexto>? linhas;
  if (fonte == _Fonte.texto) {
    final texto = await showDialog<String>(context: context, builder: (_) => const _DialogoColar());
    if (texto != null) linhas = [for (final l in texto.split('\n')) LinhaTexto(l)];
  } else {
    linhas = await _lerFoto(context, fonte == _Fonte.camera ? ImageSource.camera : ImageSource.gallery);
  }
  if (linhas == null || !context.mounted) return;
  if (linhas.every((l) => l.texto.trim().isEmpty)) {
    avisar(context, 'Nenhum texto encontrado. Tente com mais luz, a folha reta e sem sombra.');
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RevisaoLeituraPage(linhas: linhas!)));
}

/// Ler com IA (R8-B): a foto vai ao Senpai-MS e a resposta cai na mesma
/// revisão da leitura no aparelho.
Future<void> _lerComIa(BuildContext context) async {
  final ia = await prepararIa(context);
  if (ia == null || !context.mounted) return;
  final origem = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: SenpAiColors.superficieClara,
    shape: SenpAiRadius.sheetShape,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined, color: SenpAiColors.indigoAizome),
          title: const Text('Câmera', style: TextStyle(fontWeight: FontWeight.w600)),
          onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined, color: SenpAiColors.indigoAizome),
          title: const Text('Galeria', style: TextStyle(fontWeight: FontWeight.w600)),
          onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
        ),
      ]),
    ),
  );
  if (origem == null || !context.mounted) return;
  final foto = await _escolherFoto(context, origem, lado: 1600);
  if (foto == null || !context.mounted) return;
  final bytes = await foto.readAsBytes();
  final exercicios = await TreinoServicos.instancia.exercicios.listar();
  if (!context.mounted) return;
  final resposta = await comProgresso(
    context,
    (aoMudar, cancelado) =>
        ia.lerFoto(bytes, catalogoParaIa(exercicios), aoMudar: aoMudar, cancelado: cancelado),
  );
  if (resposta == null || !context.mounted) return;
  final leitura = leituraDaResposta(resposta, {for (final e in exercicios) e.id: e});
  if (leitura.itens.isEmpty) {
    avisar(context, 'A IA não encontrou exercícios na foto.');
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RevisaoLeituraPage(leitura: leitura)));
}

Future<XFile?> _escolherFoto(BuildContext context, ImageSource origem, {double lado = 2400}) async {
  // O app declara a permissão de câmera (SenpAI Camera); por isso o Android
  // exige a permissão também para abrir a câmera do sistema.
  if (origem == ImageSource.camera && !(await Permission.camera.request()).isGranted) {
    if (context.mounted) avisar(context, 'Sem permissão para usar a câmera.');
    return null;
  }
  try {
    return await ImagePicker().pickImage(source: origem, maxWidth: lado, maxHeight: lado, imageQuality: 85);
  } catch (_) {
    if (context.mounted) {
      avisar(context, 'Não foi possível abrir a ${origem == ImageSource.camera ? 'câmera' : 'galeria'}.');
    }
    return null;
  }
}

Future<List<LinhaTexto>?> _lerFoto(BuildContext context, ImageSource origem) async {
  final foto = await _escolherFoto(context, origem);
  if (foto == null || !context.mounted) return null;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        content: Row(
          children: [
            CircularProgressIndicator(color: SenpAiColors.indigoAizome),
            SizedBox(width: 20),
            Expanded(child: Text('Lendo a ficha...')),
          ],
        ),
      ),
    ),
  );
  try {
    return await leitorTextoPadrao.lerImagem(foto.path);
  } catch (_) {
    if (context.mounted) avisar(context, 'Não foi possível ler a foto.');
    return null;
  } finally {
    if (context.mounted) Navigator.of(context).pop();
  }
}

class _DialogoColar extends StatefulWidget {
  const _DialogoColar();

  @override
  State<_DialogoColar> createState() => _DialogoColarState();
}

class _DialogoColarState extends State<_DialogoColar> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Text('Colar ficha', style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: _texto,
          minLines: 6,
          maxLines: 12,
          decoration: const InputDecoration(
            hintText: 'Ex.:\nAgachamento búlgaro 4x10 20kg\nBi-set: Remada 3x12 + Face pull 3x15',
            border: bordaCampo,
            enabledBorder: bordaCampo,
            focusedBorder: bordaCampoFoco,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_texto.text),
            child: const Text('LER', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      );
}

/// Estado editável de um item lido.
class _Revisao {
  final LinhaLida linha;
  Exercicio? exercicio;
  final series = TextEditingController();
  final alvo = TextEditingController();
  final carga = TextEditingController();
  final descanso = TextEditingController();

  /// O kendoca mexeu no item: deixa de destacar as dúvidas.
  bool conferido = false;

  _Revisao(this.linha, this.exercicio) {
    series.text = linha.series?.toString() ?? '';
    alvo.text = linha.alvo?.toString() ?? '';
    carga.text = linha.cargaKg == null ? '' : formatarNumero(linha.cargaKg!);
    descanso.text = linha.descansoS?.toString() ?? '';
    _completar();
  }

  /// Preenche o que a ficha não trouxe com o padrão do exercício.
  void _completar() {
    final e = exercicio;
    if (e == null) return;
    final padrao = itemDaLinha(linha, e, id: '', fichaId: '');
    if (series.text.isEmpty) series.text = '${padrao.series}';
    if (alvo.text.isEmpty) alvo.text = '${padrao.alvo}';
    if (descanso.text.isEmpty) descanso.text = '${padrao.descansoS}';
  }

  void trocar(Exercicio e) {
    exercicio = e;
    conferido = true;
    _completar();
  }

  void dispose() {
    for (final c in [series, alvo, carga, descanso]) {
      c.dispose();
    }
  }
}

/// Revisão obrigatória da ficha lida: texto original, exercício, valores e
/// dúvidas. "Continuar" abre o editor da ficha, onde ela é salva.
class RevisaoLeituraPage extends StatefulWidget {
  /// Texto lido no aparelho (o leitor monta a leitura) ...
  final List<LinhaTexto>? linhas;

  /// ... ou leitura já pronta (Ler com IA).
  final LeituraFicha? leitura;
  const RevisaoLeituraPage({super.key, this.linhas, this.leitura})
      : assert((linhas == null) != (leitura == null), 'informe linhas ou leitura');

  @override
  State<RevisaoLeituraPage> createState() => _RevisaoLeituraPageState();
}

class _RevisaoLeituraPageState extends State<RevisaoLeituraPage> {
  LeituraFicha? _leitura;
  final _itens = <_Revisao>[];

  @override
  void initState() {
    super.initState();
    TreinoServicos.instancia.exercicios.listar().then((exercicios) {
      if (!mounted) return;
      final leitura = widget.leitura ?? lerFicha(widget.linhas!, exercicios);
      setState(() {
        _leitura = leitura;
        _itens.addAll([for (final l in leitura.itens) _Revisao(l, l.exercicio)]);
      });
    });
  }

  @override
  void dispose() {
    for (final r in _itens) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _escolher(_Revisao r) async {
    final e = await Navigator.of(context)
        .push<Exercicio>(MaterialPageRoute(builder: (_) => _EscolhaExercicioPage(linha: r.linha)));
    if (e != null && mounted) setState(() => r.trocar(e));
  }

  void _remover(_Revisao r) => setState(() {
        _itens.remove(r);
        r.dispose();
      });

  Future<void> _continuar() async {
    if (_itens.isEmpty) {
      avisar(context, 'Nenhum exercício para criar a ficha.');
      return;
    }
    final fichaId = novoId();
    final itens = <ItemFicha>[];
    for (final r in _itens) {
      final e = r.exercicio;
      if (e == null) {
        avisar(context, 'Escolha o exercício de "${r.linha.nome}".');
        return;
      }
      final series = int.tryParse(r.series.text);
      final alvo = int.tryParse(r.alvo.text);
      final descanso = int.tryParse(r.descanso.text) ?? 0;
      final cargaTexto = r.carga.text.trim();
      final carga = lerNumero(cargaTexto);
      if (series == null || alvo == null || (cargaTexto.isNotEmpty && carga == null)) {
        avisar(context, '${e.nome}: informe séries e alvo.');
        return;
      }
      final base = itemDaLinha(r.linha, e, id: novoId(), fichaId: fichaId, ordem: itens.length);
      // A faixa só continua valendo se o alvo ainda estiver dentro dela.
      final manterFaixa = base.faixaMin != null && alvo >= base.faixaMin! && alvo <= base.faixaMax!;
      final item = base.copyWith(
        series: series,
        alvo: alvo,
        cargaKg: carga,
        descansoS: descanso,
        limparCarga: carga == null,
        limparFaixa: !manterFaixa,
      );
      final erro = item.validar();
      if (erro != null) {
        avisar(context, '${e.nome}: $erro');
        return;
      }
      itens.add(item);
    }
    final titulo = _leitura?.titulo?.trim();
    final nome = titulo == null || titulo.isEmpty
        ? 'Ficha lida em ${formatarData(DateTime.now())}'
        : (titulo.length > LimitesTreino.nomeMax ? titulo.substring(0, LimitesTreino.nomeMax).trim() : titulo);
    final ficha = FichaCompleta(
      FichaTreino(id: fichaId, nome: nome, origem: OrigemFicha.foto, criadaEm: DateTime.now()),
      normalizarGrupos(itens),
    );
    await Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => FichaEditorPage(original: ficha, nova: true)));
  }

  @override
  Widget build(BuildContext context) {
    final leitura = _leitura;
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(
        titulo: 'Revisar ficha',
        actions: [IconButton(icon: const Icon(Icons.arrow_forward_rounded), tooltip: 'Continuar', onPressed: _continuar)],
      ),
      body: leitura == null
          ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _resumo(leitura),
                for (var i = 0; i < _itens.length; i++) _cartao(i),
                if (leitura.ignoradas.isNotEmpty)
                  SenpAiCard(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: ExpansionTile(
                      title: Text(
                        'Texto ignorado (${leitura.ignoradas.length})',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.textoSecundario),
                      ),
                      shape: const Border(),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final t in leitura.ignoradas)
                          Text(t, style: const TextStyle(color: SenpAiColors.textoSecundario)),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SenpAiColors.indigoAizome,
                      foregroundColor: SenpAiColors.washi,
                      shape: SenpAiRadius.pillShape,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, color: SenpAiColors.bambuShinai),
                    label: const Text('CONTINUAR', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                    onPressed: _continuar,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _resumo(LeituraFicha leitura) {
    final conferir = _itens.where((r) => !r.conferido && r.linha.baixaConfianca).length;
    return SenpAiCard(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      color: SenpAiColors.superficieSuave,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _itens.isEmpty
                ? 'Nenhum exercício reconhecido no texto.'
                : '${_itens.length} ${_itens.length == 1 ? 'exercício lido' : 'exercícios lidos'}'
                    '${conferir > 0 ? ', $conferir para conferir' : ''}.',
            style: const TextStyle(fontWeight: FontWeight.w700, color: SenpAiColors.indigoAizome),
          ),
          const SizedBox(height: 4),
          const Text(
            'Compare com a ficha original. O que a ficha não informa vem do padrão do exercício. '
            'Depois você ainda pode reordenar e ajustar no editor.',
            style: TextStyle(fontSize: 13, color: SenpAiColors.textoSecundario, height: 1.4),
          ),
          if (leitura.variasFichas)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 1, right: 6),
                    child: Icon(Icons.warning_amber_rounded, size: 16, color: SenpAiColors.atencao),
                  ),
                  Expanded(
                    child: Text(
                      'O texto parece ter mais de uma ficha. Remova os exercícios que não forem desta.',
                      style: TextStyle(color: SenpAiColors.atencao, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cartao(int i) {
    final r = _itens[i];
    final destacar = !r.conferido && r.linha.baixaConfianca;
    final grupo = r.linha.grupo;
    final tamanhoGrupo = grupo == null ? 0 : _itens.where((x) => x.linha.grupo == grupo).length;
    final e = r.exercicio;
    void conferir() {
      if (!r.conferido) setState(() => r.conferido = true);
    }

    return SenpAiCard(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 12),
      borderColor: destacar ? SenpAiColors.atencao : SenpAiColors.bordaHairline,
      borderWidth: destacar ? 1.8 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (tamanhoGrupo >= 2)
                      Text(
                        rotuloGrupo(tamanhoGrupo).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: SenpAiColors.bambuEscuro,
                        ),
                      ),
                    Text(
                      r.linha.original,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SenpAiColors.textoSecundario,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: SenpAiColors.neutro),
                tooltip: 'Remover',
                onPressed: () => _remover(r),
              ),
            ],
          ),
          InkWell(
            onTap: () => _escolher(r),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      e?.nome ?? 'Escolher exercício',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: e == null ? SenpAiColors.erro : SenpAiColors.indigoAizome,
                      ),
                    ),
                  ),
                  const Icon(Icons.swap_horiz_rounded, size: 20, color: SenpAiColors.bambuEscuro),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 4),
            child: Row(
              children: [
                Expanded(child: _campo(r.series, 'Séries', null, conferir)),
                const SizedBox(width: 8),
                Expanded(child: _campo(r.alvo, 'Alvo', e?.tipoMedida.unidade, conferir)),
                const SizedBox(width: 8),
                Expanded(child: _campo(r.carga, 'Carga', 'kg', conferir, decimal: true)),
                const SizedBox(width: 8),
                Expanded(child: _campo(r.descanso, 'Desc.', 's', conferir)),
              ],
            ),
          ),
          if (r.linha.cadaLado)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Cada lado', style: TextStyle(fontSize: 12, color: SenpAiColors.bambuEscuro)),
            ),
          if (destacar)
            for (final d in r.linha.duvidas)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1, right: 4),
                      child: Icon(Icons.warning_amber_rounded, size: 14, color: SenpAiColors.atencao),
                    ),
                    Expanded(
                      child: Text(
                        d,
                        style: const TextStyle(fontSize: 12, color: SenpAiColors.atencao, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _campo(TextEditingController c, String rotulo, String? sufixo, VoidCallback aoMudar, {bool decimal = false}) =>
      Focus(
        onFocusChange: (foco) {
          if (foco) aoMudar();
        },
        child: CampoNumero(controller: c, rotulo: rotulo, sufixo: sufixo, decimal: decimal),
      );
}

/// Escolha do exercício de uma linha lida: sugestões, catálogo ou criar.
class _EscolhaExercicioPage extends StatelessWidget {
  final LinhaLida linha;
  const _EscolhaExercicioPage({required this.linha});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: SenpAiColors.fundoClaro,
        appBar: appBarSenpai(titulo: 'Exercício'),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text('Lido: "${linha.nome}"', style: const TextStyle(color: SenpAiColors.textoSecundario)),
            ),
            if (linha.candidatos.isNotEmpty) ...[
              const CabecalhoSecao('Parecidos'),
              for (final c in linha.candidatos)
                SenpAiCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    title: Text(
                      c.exercicio.nome,
                      style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                    ),
                    subtitle: Text(
                      [
                        '${(c.nota * 100).round()}% parecido',
                        if (c.porNome != c.exercicio.nome) 'como "${c.porNome}"',
                      ].join(' · '),
                      style: const TextStyle(color: SenpAiColors.textoSecundario),
                    ),
                    onTap: () => Navigator.of(context).pop(c.exercicio),
                  ),
                ),
            ],
            const CabecalhoSecao('Outras opções'),
            SenpAiCard(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.search_rounded, color: SenpAiColors.indigoAizome),
                title: const Text('Procurar no catálogo', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () async {
                  final e = await Navigator.of(context)
                      .push<Exercicio>(MaterialPageRoute(builder: (_) => const SeletorExercicioPage()));
                  if (e != null && context.mounted) Navigator.of(context).pop(e);
                },
              ),
            ),
            SenpAiCard(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.add_rounded, color: SenpAiColors.indigoAizome),
                title: Text('Criar "${linha.nome}"', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Novo exercício personalizado'),
                onTap: () async {
                  final e = await Navigator.of(context)
                      .push<Exercicio>(MaterialPageRoute(builder: (_) => ExercicioFormPage(nomeInicial: linha.nome)));
                  if (e != null && context.mounted) Navigator.of(context).pop(e);
                },
              ),
            ),
          ],
        ),
      );
}
