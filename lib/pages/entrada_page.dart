import 'package:flutter/material.dart';

import '../senpai/config_senpai.dart';
import '../senpai/erros_senpai.dart';
import '../senpai/acesso.dart';
import '../senpai/chave_celular.dart';
import '../senpai/senpai_servicos.dart';
import '../theme/senpai_brand_widgets.dart';
import '../theme/senpai_theme.dart';
import 'treino/treino_comum.dart';
import 'welcome_page.dart';

/// E-mail, senha e código MFA para entrar no app (D-043). Também cobre o app
/// quando o tempo sem uso vence, e reconecta a conta depois de uma entrada
/// sem servidor.
class EntradaPage extends StatefulWidget {
  final VoidCallback aoEntrar;

  /// Depois de apagar os dados para trocar de conta. null = não oferece.
  final VoidCallback? aoApagar;

  /// O app já está aberto e falta só o MFA: entrar sem servidor não adianta.
  final bool reconectar;

  /// Aberta em Configurações para ligar a digital: a senha sozinha não basta,
  /// e o código autoriza o registro.
  final bool ligarDigital;

  const EntradaPage(
      {super.key, required this.aoEntrar, this.aoApagar, this.reconectar = false, this.ligarDigital = false});

  @override
  State<EntradaPage> createState() => _EntradaPageState();
}

class _EntradaPageState extends State<EntradaPage> with WidgetsBindingObserver {
  final _s = SenpaiServicos.instancia;
  final _url = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _codigo = TextEditingController();
  bool _carregado = false;
  bool _ocupado = false;
  bool _pedirCodigo = false;
  bool _mostrarSenha = false;
  bool _temDigital = false;

  /// A digital abre sem a senha (D-045). Ela é pedida sozinha uma vez a cada
  /// volta ao app; depois, pelo botão.
  bool _soDigital = false;
  bool _pediuDigital = false;

  /// Esperando uma resposta da pessoa, não do servidor.
  bool _perguntando = false;
  String? _erro;

  /// Só antes da primeira conta: numa tela bloqueada, trocar o servidor
  /// deixaria entrar com a senha de um servidor falso.
  bool get _editaServidor => !_s.acesso.temDono && _s.config.ambiente.enderecoEditavel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _s.acesso.carregar().catchError((Object e) => debugPrint('Entrada: ${e.runtimeType}')).then((_) {
      if (!mounted) return;
      _email.text = _s.acesso.emailDono ?? '';
      _url.text = _s.config.urlBase?.toString() ?? '';
      setState(() => _carregado = true);
      _oferecerDigital();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_ocupado) _pediuDigital = false;
    if (state == AppLifecycleState.resumed && _carregado) _oferecerDigital();
  }

  Future<void> _oferecerDigital() async {
    if (widget.reconectar || widget.ligarDigital || _pedirCodigo) return;
    final pode = await _s.acesso.podeSoDigital();
    if (!mounted) return;
    setState(() => _soDigital = pode);
    // Com o app em segundo plano, o Android cancelaria o pedido.
    final estado = WidgetsBinding.instance.lifecycleState;
    if (!pode || _pediuDigital || _ocupado || (estado != null && estado != AppLifecycleState.resumed)) return;
    await _abrirSoComDigital();
  }

  Future<void> _abrirSoComDigital() async {
    _pediuDigital = true;
    await _executar(() async {
      try {
        if (await _s.acesso.entrarSoComDigital()) {
          if (mounted) widget.aoEntrar();
          return;
        }
        _soDigital = false;
        _erro = 'A digital sozinha não vale mais. Entre com a senha.';
      } on ErroChave catch (e) {
        _soDigital = _s.celular.ligado.value;
        if (e.falha != FalhaChave.cancelada) _erro = mensagemChave(e, outroMeio: 'a senha');
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [_url, _email, _senha, _codigo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _executar(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await acao();
    } on ErroSenpai catch (e) {
      _erro = e.mensagem;
    } on ErroChave catch (e) {
      _erro = mensagemChave(e);
    } catch (e) {
      debugPrint('Entrada: ${e.runtimeType}');
      _erro = 'Não foi possível entrar. Tente de novo.';
    } finally {
      if (mounted) setState(() => _ocupado = _perguntando = false);
    }
  }

  Future<void> _entrar() async {
    if (_email.text.trim().isEmpty || _senha.text.isEmpty) {
      setState(() => _erro = 'Informe e-mail e senha.');
      return;
    }
    if (_editaServidor) {
      final erro = ConfigSenpai.validarUrl(_url.text, _s.config.ambiente);
      if (erro != null) {
        setState(() => _erro = erro);
        return;
      }
    }
    await _executar(() async {
      if (_editaServidor) await _s.definirUrl(_url.text);
      final passo = await _s.acesso.entrar(_email.text, _senha.text, exigirCodigo: widget.ligarDigital);
      final digital = passo == PassoEntrada.pedirCodigo && !widget.ligarDigital && await _s.celular.podeEntrar();
      if (!mounted) return;
      if (passo == PassoEntrada.pedirCodigo) {
        setState(() {
          _pedirCodigo = true;
          _temDigital = digital;
        });
      } else if (widget.reconectar && _s.usuario.value == null) {
        throw const ErroSenpai(TipoErroSenpai.semConexao);
      } else {
        widget.aoEntrar();
      }
    });
    if (mounted && _pedirCodigo && _temDigital) await _usarDigital();
  }

  Future<void> _usarDigital() => _executar(() async {
        try {
          await _s.acesso.verificarCelular(_senha.text);
        } on ErroChave catch (e) {
          _temDigital = _s.celular.ligado.value;
          // Cancelar é escolher o código: não é um erro.
          if (e.falha == FalhaChave.cancelada) return;
          rethrow;
        } on ErroSenpai catch (e) {
          _temDigital = _s.celular.ligado.value;
          if (!_s.conta.esperaCodigo) _pedirCodigo = false;
          // Servidor sem estas rotas: fica só o código.
          if (e.codigo == 'nao-encontrado') {
            _temDigital = false;
            return;
          }
          rethrow;
        }
        if (mounted) widget.aoEntrar();
      });

  /// Depois do código, com a sessão pronta e o app ainda fechado.
  Future<void> _depoisDoCodigo() async {
    final celular = _s.celular;
    if (!mounted || !celular.podeRegistrar || !await celular.disponivel()) return;
    final renovar = celular.precisaRenovar;
    if (mounted) setState(() => _perguntando = true);
    if (!widget.ligarDigital && !renovar) {
      if (celular.ligado.value || await celular.recusou() || !mounted) return;
      final ok = await confirmar(context,
          titulo: 'Usar a digital neste celular?',
          mensagem: 'Depois de 1 h sem uso, a digital entra no lugar do código do autenticador. '
              'A senha continua sendo pedida, e o código volta a cada 30 dias. '
              'Na Preparação Física, de 15 min a 1 h sem uso, a digital abre o app sem a senha. '
              'Você pode mudar isso em Configurações > Conta SenpAI.',
          acao: 'USAR A DIGITAL',
          recusa: 'AGORA NÃO');
      if (!ok) return celular.recusar();
    }
    if (mounted) await registrarDigital(context);
  }

  Future<void> _verificar() async {
    if (_codigo.text.trim().isEmpty) {
      setState(() => _erro = 'Informe o código de verificação.');
      return;
    }
    await _executar(() async {
      try {
        await _s.acesso.verificarCodigo(_codigo.text, _senha.text, antesDeAbrir: _depoisDoCodigo);
      } on ErroSenpai {
        _codigo.clear();
        // A pré-sessão dura 5 min e poucas tentativas: sem ela, só a senha.
        if (!_s.conta.esperaCodigo) _pedirCodigo = false;
        rethrow;
      }
      if (mounted) widget.aoEntrar();
    });
  }

  Future<void> _trocarConta() async {
    final ok = await confirmar(context,
        titulo: 'Apagar tudo e trocar de conta?',
        mensagem: 'As fichas, sessões, registros de dor e perfis do timer deste celular serão apagados '
            'e não voltam. O que já foi enviado para a nuvem continua lá.',
        acao: 'APAGAR TUDO');
    if (!ok) return;
    await _executar(() async {
      await _s.apagarDadosLocais();
      widget.aoApagar!();
    });
  }

  @override
  Widget build(BuildContext context) {
    final soSenha = _carregado && _s.acesso.bastaSenha;
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: Navigator.of(context).canPop() ? appBarSenpai(titulo: 'ENTRAR') : null,
      body: SafeArea(
        child: !_carregado
            ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: AbsorbPointer(
                      absorbing: _ocupado,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(child: SenpAiEmblem(size: 88, variant: SenpAiEmblemVariant.light)),
                            const SizedBox(height: 20),
                            Text(
                              _pedirCodigo
                                  ? 'Digite o código do seu aplicativo autenticador, ou um código de recuperação.'
                                  : soSenha
                                      ? '${_soDigital ? 'Use a digital ou digite' : 'Digite'} sua senha para continuar.'
                                      : 'Entre com sua conta SenpAI.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16, color: SenpAiColors.indigoAizome),
                            ),
                            const SizedBox(height: 20),
                            if (_pedirCodigo) ..._etapaCodigo() else ..._etapaSenha(soSenha),
                            if (_erro != null) ...[
                              const SizedBox(height: 14),
                              Text(_erro!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: SenpAiColors.hanko, fontWeight: FontWeight.w600)),
                            ],
                            const SizedBox(height: 16),
                            if (_ocupado && !_perguntando) const LinearProgressIndicator(color: SenpAiColors.indigoAizome),
                            if (!_pedirCodigo) ...[
                              const Text(
                                'Para criar a conta, recuperar a senha ou ativar o MFA, use o site do SenpAI.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: SenpAiColors.textoSecundario),
                              ),
                              if (widget.aoApagar != null && _s.acesso.temDono)
                                TextButton(
                                  onPressed: _trocarConta,
                                  style: TextButton.styleFrom(foregroundColor: SenpAiColors.textoSecundario),
                                  child: const Text('Usar outra conta'),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  List<Widget> _etapaSenha(bool soSenha) => [
        if (_editaServidor) ...[
          TextField(
            key: const Key('url'),
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: _campo('Endereço do servidor', dica: 'http://192.168.0.10:8080'),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const Key('email'),
          controller: _email,
          readOnly: soSenha,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
          decoration: _campo('E-mail'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('senha'),
          controller: _senha,
          obscureText: !_mostrarSenha,
          enableSuggestions: false,
          autocorrect: false,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _entrar(),
          decoration: _campo('Senha').copyWith(
            suffixIcon: IconButton(
              icon: Icon(_mostrarSenha ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              tooltip: _mostrarSenha ? 'Esconder a senha' : 'Mostrar a senha',
              onPressed: () => setState(() => _mostrarSenha = !_mostrarSenha),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _botao('ENTRAR', _entrar),
        if (_soDigital && soSenha) _botaoDigital(_abrirSoComDigital),
      ];

  List<Widget> _etapaCodigo() => [
        TextField(
          key: const Key('codigo'),
          controller: _codigo,
          autofocus: !_temDigital,
          autocorrect: false,
          autofillHints: const [AutofillHints.oneTimeCode],
          onSubmitted: (_) => _verificar(),
          decoration: _campo('Código de verificação'),
        ),
        const SizedBox(height: 16),
        _botao('VERIFICAR', _verificar),
        if (_temDigital) _botaoDigital(_usarDigital),
        TextButton(
          onPressed: () => setState(() {
            _s.conta.descartarEntrada();
            _codigo.clear();
            _erro = null;
            _pedirCodigo = false;
          }),
          style: TextButton.styleFrom(foregroundColor: SenpAiColors.indigoAizome),
          child: const Text('VOLTAR'),
        ),
      ];

  Widget _botaoDigital(VoidCallback acao) => TextButton.icon(
        onPressed: acao,
        style: TextButton.styleFrom(foregroundColor: SenpAiColors.indigoAizome),
        icon: const Icon(Icons.fingerprint_rounded),
        label: const Text('USAR A DIGITAL'),
      );

  Widget _botao(String texto, VoidCallback acao) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: SenpAiColors.indigoAizome,
          foregroundColor: SenpAiColors.washi,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: SenpAiRadius.pillShape,
        ),
        onPressed: acao,
        child: Text(texto),
      );

  static InputDecoration _campo(String rotulo, {String? dica}) => InputDecoration(
        labelText: rotulo,
        hintText: dica,
        filled: true,
        fillColor: SenpAiColors.superficieClara,
        border: bordaCampo,
        enabledBorder: bordaCampo,
        focusedBorder: bordaCampoFoco,
      );
}

String mensagemChave(ErroChave e, {String outroMeio = 'o código'}) => switch (e.falha) {
      FalhaChave.cancelada => 'A digital foi cancelada.',
      FalhaChave.bloqueada => 'A digital está bloqueada por muitas tentativas. Entre com $outroMeio.',
      FalhaChave.invalida => 'As digitais deste celular mudaram. Entre com $outroMeio. A digital volta depois do próximo código.',
      FalhaChave.falhou => 'Não foi possível usar a digital. Tente de novo ou use $outroMeio.',
    };

/// Registra este celular (o código acabou de ser aceito) e explica se não deu.
/// Uma falha aqui nunca impede de entrar.
Future<void> registrarDigital(BuildContext context) async {
  final celular = SenpaiServicos.instancia.celular;
  String motivo;
  try {
    await celular.registrar();
    return;
  } on ErroChave catch (e) {
    // Cancelou: na próxima vez o app pergunta, em vez de insistir.
    if (celular.precisaRenovar) await celular.desligar();
    if (e.falha == FalhaChave.cancelada) return;
    motivo = 'Não foi possível usar a digital agora.';
  } on ErroSenpai catch (e) {
    motivo = e.codigo == 'nao-encontrado' ? 'O servidor ainda não aceita a digital.' : e.mensagem;
  } catch (e) {
    debugPrint('Digital: ${e.runtimeType}');
    motivo = 'Não foi possível ligar a digital.';
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: SenpAiRadius.dialogShape,
      backgroundColor: SenpAiColors.superficieClara,
      title: const Text('A digital não foi ligada',
          style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
      content: Text('$motivo O código do autenticador continua valendo.'),
      actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('ENTENDI'))],
    ),
  );
}

/// Pergunta, encerra a sessão e volta para a tela inicial.
Future<void> sairDoApp(BuildContext context) async {
  final navegador = Navigator.of(context);
  final ok = await confirmar(context,
      titulo: 'Sair da conta?',
      mensagem: 'Os dados deste celular continuam aqui. Para voltar, será preciso a senha e o MFA (o código ou a digital).',
      acao: 'SAIR');
  if (!ok) return;
  await SenpaiServicos.instancia.acesso.sair();
  navegador.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomePage()), (_) => false);
}
