import 'package:flutter/material.dart';

import '../../senpai/config_senpai.dart';
import '../../senpai/conta_senpai.dart';
import '../../senpai/erros_senpai.dart';
import '../../senpai/senpai_servicos.dart';
import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/ia/contrato_ia.dart';
import '../../treino/ia/servico_ia.dart';
import '../../treino/modelos/datas.dart';
import 'treino_comum.dart';

/// Conta SenpAI (F4): servidor, login com MFA, autorização da IA e backup na
/// nuvem. Tudo opcional.
class ContaSenpaiPage extends StatefulWidget {
  const ContaSenpaiPage({super.key});

  @override
  State<ContaSenpaiPage> createState() => _ContaSenpaiPageState();
}

class _ContaSenpaiPageState extends State<ContaSenpaiPage> {
  final _s = SenpaiServicos.instancia;
  final _url = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _codigo = TextEditingController();
  bool _carregado = false;
  bool _ocupado = false;
  bool _pedirCodigo = false;
  bool? _consentiu;
  TermoIa? _termo;
  UsoIa? _uso;
  DateTime? _sincronizadoEm;

  @override
  void initState() {
    super.initState();
    _s.carregar().then((_) async {
      _url.text = _s.config.urlBase?.toString() ?? '';
      if (!mounted) return;
      setState(() => _carregado = true);
      await _atualizarConectado();
    });
    _s.usuario.addListener(_mudouUsuario);
  }

  @override
  void dispose() {
    _s.usuario.removeListener(_mudouUsuario);
    for (final c in [_url, _email, _senha, _codigo]) {
      c.dispose();
    }
    super.dispose();
  }

  void _mudouUsuario() {
    if (mounted) setState(() {});
  }

  /// Consentimento, uso da IA e última sincronização (falhas não bloqueiam).
  Future<void> _atualizarConectado() async {
    if (_s.usuario.value == null) return;
    final sincronizado = await _s.backup.sincronizadoEm();
    bool? consentiu;
    TermoIa? termo;
    UsoIa? uso;
    try {
      termo = await _s.ia.termo();
      consentiu = await _s.ia.temConsentimento();
    } on ErroSenpai {
      // Servidor sem o termo da IA (anterior à A2), ou fora do ar.
    }
    try {
      uso = await _s.ia.uso();
    } on ErroSenpai {
      // A IA ainda não existe no servidor (A4), ou está fora do ar.
    }
    if (!mounted) return;
    setState(() {
      _consentiu = consentiu;
      _termo = termo;
      _uso = uso;
      _sincronizadoEm = sincronizado;
    });
  }

  Future<void> _executar(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await acao();
    } on ErroSenpai catch (e) {
      if (mounted) avisar(context, e.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _salvarUrl() async {
    final erro = ConfigSenpai.validarUrl(_url.text, _s.config.ambiente);
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    await _executar(() async {
      await _s.definirUrl(_url.text);
      if (mounted) avisar(context, 'Servidor salvo.');
    });
  }

  Future<void> _entrar() async {
    if (_email.text.trim().isEmpty || _senha.text.isEmpty) {
      avisar(context, 'Informe e-mail e senha.');
      return;
    }
    await _executar(() async {
      final etapa = await _s.conta.entrar(_email.text, _senha.text);
      if (!mounted) return;
      if (etapa == EtapaEntrada.configurarMfaNoSite) {
        avisar(context, 'Ative a verificação em duas etapas pelo site do SenpAI e depois entre pelo app.');
        return;
      }
      setState(() => _pedirCodigo = true);
    });
  }

  Future<void> _verificar() async {
    if (_codigo.text.trim().isEmpty) {
      avisar(context, 'Informe o código do aplicativo autenticador.');
      return;
    }
    await _executar(() async {
      final u = await _s.conta.verificarMfa(_codigo.text);
      _s.usuario.value = u;
      _senha.clear();
      _codigo.clear();
      _pedirCodigo = false;
      await _atualizarConectado();
    });
  }

  Future<void> _sair() async {
    final ok = await confirmar(context,
        titulo: 'Sair da conta?', mensagem: 'Os dados deste celular continuam aqui.', acao: 'SAIR');
    if (ok) await _executar(_s.sair);
  }

  Future<void> _alternarConsentimento() async {
    if (_consentiu == true) {
      final ok = await confirmar(context,
          titulo: 'Retirar autorização?',
          mensagem: 'O app deixa de enviar dados para a IA até você autorizar de novo.',
          acao: 'RETIRAR');
      if (!ok) return;
      await _executar(() async {
        await _s.ia.revogarConsentimento();
        setState(() => _consentiu = false);
      });
    } else {
      final termo = _termo;
      if (termo == null || !await mostrarTermoIa(context, termo)) return;
      await _executar(() async {
        try {
          await _s.ia.consentir();
        } on ErroSenpai {
          // Se o termo mudou, a tela passa a mostrar o novo.
          _termo = await _s.ia.termo();
          rethrow;
        }
        setState(() => _consentiu = true);
      });
    }
  }

  Future<void> _enviarBackup() => _executar(() async {
        try {
          await _s.backup.enviar();
        } on ErroSenpai catch (e) {
          if (e.tipo != TipoErroSenpai.conflito || !mounted) rethrow;
          final substituir = await confirmar(context,
              titulo: 'A nuvem tem dados mais novos',
              mensagem: 'Outro celular enviou um backup depois deste. Substituir pelo deste celular? '
                  'Para juntar os dois, baixe primeiro e depois envie.',
              acao: 'SUBSTITUIR');
          if (!substituir) return;
          await _s.backup.enviar(substituir: true);
        }
        _sincronizadoEm = await _s.backup.sincronizadoEm();
        if (mounted) avisar(context, 'Backup enviado para a nuvem.');
      });

  Future<void> _baixarBackup() async {
    final ok = await confirmar(context,
        titulo: 'Baixar da nuvem?',
        mensagem: 'O backup da nuvem é juntado aos dados deste celular. Nada daqui é apagado.',
        acao: 'BAIXAR');
    if (!ok) return;
    await _executar(() async {
      final r = await _s.backup.baixar();
      _sincronizadoEm = await _s.backup.sincronizadoEm();
      if (mounted) {
        avisar(context, 'Baixado: ${r.fichas} fichas, ${r.sessoes} sessões, ${r.testes} testes.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _s.usuario.value;
    final ambiente = _s.config.ambiente;
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'CONTA SENPAI'),
      body: !_carregado
          ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
          : AbsorbPointer(
              absorbing: _ocupado,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
                children: [
                  if (_ocupado) const LinearProgressIndicator(color: SenpAiColors.indigoAizome),
                  const SenpAiDicaBanner(
                    titulo: 'Conta opcional e privacidade',
                    texto: 'A conta SenpAI é opcional. Com ela, você monta e lê fichas com IA e guarda '
                        'um backup na nuvem. Sem ela, tudo continua funcionando neste celular.',
                    mostrarHanko: false,
                  ),
                  const CabecalhoSecao('Servidor'),
                  SenpAiCard(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ambiente: ${ambiente.rotulo}', style: const TextStyle(color: SenpAiColors.textoSecundario)),
                        const SizedBox(height: 8),
                        if (ambiente.enderecoEditavel)
                          Row(children: [
                            Expanded(
                              child: TextField(
                                key: const Key('url'),
                                controller: _url,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Endereço',
                                  hintText: 'http://192.168.0.10:8080',
                                  filled: true,
                                  fillColor: SenpAiColors.superficieClara,
                                  border: bordaCampo,
                                  enabledBorder: bordaCampo,
                                  focusedBorder: bordaCampoFoco,
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.check_rounded, color: SenpAiColors.indigoAizome),
                              tooltip: 'Salvar servidor',
                              onPressed: _salvarUrl,
                            ),
                          ])
                        else
                          Text(
                            _s.config.urlBase?.toString() ?? 'Não configurado neste build',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                  ),
                  const CabecalhoSecao('Conta'),
                  if (usuario != null) ...[
                    SenpAiCard(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: SenpAiColors.sucesso.withValues(alpha: 0.12),
                            borderRadius: SenpAiRadius.borderSm,
                          ),
                          child: const Icon(Icons.verified_user_outlined, color: SenpAiColors.sucesso),
                        ),
                        title: Text(
                          usuario.nome ?? usuario.email,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: SenpAiColors.indigoAizome),
                        ),
                        subtitle: usuario.nome == null
                            ? null
                            : Text(usuario.email, style: const TextStyle(color: SenpAiColors.textoSecundario)),
                        trailing: TextButton(
                          onPressed: _sair,
                          style: TextButton.styleFrom(foregroundColor: SenpAiColors.hanko),
                          child: const Text('SAIR'),
                        ),
                      ),
                    ),
                    const CabecalhoSecao('IA'),
                    SenpAiCard(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_consentiu == null || _termo == null)
                            const Text('A IA ainda não está disponível neste servidor.')
                          else ...[
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: SenpAiColors.washi,
                              activeTrackColor: SenpAiColors.indigoAizome,
                              title: const Text('Autorizo enviar dados para a IA',
                                  style: TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(_consentiu! ? 'Autorizado (termo ${_termo!.versao})' : 'Não autorizado'),
                              value: _consentiu!,
                              onChanged: (_) => _alternarConsentimento(),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                foregroundColor: SenpAiColors.indigoAizome,
                              ),
                              onPressed: () => mostrarTermoIa(context, _termo!, somenteLer: true),
                              child: const Text('LER O TERMO'),
                            ),
                            if (_uso != null)
                              Text(
                                'Hoje: ${_uso!.fichasUsadas}/${_uso!.fichasLimite} fichas com IA, '
                                '${_uso!.leiturasUsadas}/${_uso!.leiturasLimite} leituras.',
                                style: const TextStyle(
                                  color: SenpAiColors.textoSecundario,
                                  fontFeatures: senpAiTabularFigures,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const CabecalhoSecao('Backup na nuvem'),
                    SenpAiCard(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _sincronizadoEm == null
                                ? 'Este celular ainda não sincronizou.'
                                : 'Última sincronização: ${formatarData(_sincronizadoEm!)}',
                            style: const TextStyle(color: SenpAiColors.textoSecundario),
                          ),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: bordaReta,
                                  foregroundColor: SenpAiColors.indigoAizome,
                                  side: const BorderSide(color: SenpAiColors.bordaHairline),
                                ),
                                onPressed: _enviarBackup,
                                icon: const Icon(Icons.cloud_upload_outlined),
                                label: const Text('ENVIAR'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: bordaReta,
                                  foregroundColor: SenpAiColors.indigoAizome,
                                  side: const BorderSide(color: SenpAiColors.bordaHairline),
                                ),
                                onPressed: _baixarBackup,
                                icon: const Icon(Icons.cloud_download_outlined),
                                label: const Text('BAIXAR'),
                              ),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ] else if (!_s.config.configurado)
                    const SenpAiCard(
                      margin: EdgeInsets.symmetric(horizontal: 16),
                      padding: EdgeInsets.all(16),
                      child: Text('Configure o servidor para entrar.'),
                    )
                  else if (!_pedirCodigo)
                    SenpAiCard(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            key: const Key('email'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'E-mail',
                              border: bordaCampo,
                              enabledBorder: bordaCampo,
                              focusedBorder: bordaCampoFoco,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const Key('senha'),
                            controller: _senha,
                            obscureText: true,
                            autofillHints: const [AutofillHints.password],
                            decoration: const InputDecoration(
                              labelText: 'Senha',
                              border: bordaCampo,
                              enabledBorder: bordaCampo,
                              focusedBorder: bordaCampoFoco,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SenpAiColors.indigoAizome,
                              foregroundColor: SenpAiColors.washi,
                              shape: SenpAiRadius.pillShape,
                            ),
                            onPressed: _entrar,
                            child: const Text('ENTRAR'),
                          ),
                        ],
                      ),
                    )
                  else
                    SenpAiCard(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Digite o código de 6 dígitos do seu aplicativo autenticador '
                            '(ou um código de recuperação).',
                            style: TextStyle(color: SenpAiColors.textoSecundario, height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const Key('codigo'),
                            controller: _codigo,
                            keyboardType: TextInputType.visiblePassword,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            decoration: const InputDecoration(
                              labelText: 'Código',
                              border: bordaCampo,
                              enabledBorder: bordaCampo,
                              focusedBorder: bordaCampoFoco,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SenpAiColors.indigoAizome,
                              foregroundColor: SenpAiColors.washi,
                              shape: SenpAiRadius.pillShape,
                            ),
                            onPressed: _verificar,
                            child: const Text('VERIFICAR'),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _pedirCodigo = false),
                            child: const Text('VOLTAR'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Mostra o termo da IA, como o servidor o serve. Devolve true se o kendoca
/// autorizou.
Future<bool> mostrarTermoIa(BuildContext context, TermoIa termo, {bool somenteLer = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: SenpAiRadius.dialogShape,
      backgroundColor: SenpAiColors.superficieClara,
      title: Text(termo.titulo, style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(termo.texto, style: const TextStyle(height: 1.45)),
            const SizedBox(height: 12),
            Text('Versão ${termo.versao}', style: const TextStyle(color: SenpAiColors.textoSecundario)),
          ],
        ),
      ),
      actions: somenteLer
          ? [TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('FECHAR'))]
          : [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('AGORA NÃO')),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('AUTORIZO', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
    ),
  );
  return ok ?? false;
}
