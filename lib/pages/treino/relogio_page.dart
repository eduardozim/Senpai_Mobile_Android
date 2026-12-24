import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/kendo.dart';
import '../../treino/modelos/wearable.dart';
import '../../treino/treino_servicos.dart';
import '../../treino/wearable/fonte_wearable.dart';
import 'treino_comum.dart';

/// Relógio e saúde (F5-A): ligar a leitura do Health Connect e informar a FC
/// máxima para as zonas.
class RelogioPage extends StatefulWidget {
  const RelogioPage({super.key});

  @override
  State<RelogioPage> createState() => _RelogioPageState();
}

class _RelogioPageState extends State<RelogioPage> {
  final _servico = TreinoServicos.instancia.fc;
  final _fcMaxima = TextEditingController();
  bool _carregado = false;
  bool _ligado = false;
  bool _ocupado = false;
  bool _estimada = false;
  DisponibilidadeWearable? _disponibilidade;
  PerfilKendoca _perfil = PerfilKendoca.vazio;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _fcMaxima.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final perfil = await TreinoServicos.instancia.kendo.perfil();
    final ligado = await _servico.ligado();
    final disponibilidade = await _servico.fonte.disponibilidade();
    // Permissão retirada no Health Connect: a leitura fica desligada.
    final valeLigado =
        ligado && disponibilidade == DisponibilidadeWearable.disponivel && await _servico.fonte.temPermissao();
    if (!mounted) return;
    setState(() {
      _perfil = perfil;
      _fcMaxima.text = perfil.fcMaxima?.toString() ?? '';
      _estimada = perfil.fcMaximaEstimada;
      _ligado = valeLigado;
      _disponibilidade = disponibilidade;
      _carregado = true;
    });
  }

  int? get _fcDigitada => int.tryParse(_fcMaxima.text.trim());

  Future<void> _alternar(bool ligar) async {
    if (!ligar) {
      await _servico.definirLigado(false);
      if (!mounted) return;
      setState(() => _ligado = false);
      avisar(context, 'Leitura desligada. Para retirar a permissão, use o app Health Connect.');
      return;
    }
    switch (_disponibilidade) {
      case DisponibilidadeWearable.precisaInstalar:
        final instalar = await confirmar(
          context,
          titulo: 'Health Connect',
          mensagem: 'Para ler os dados do relógio, instale ou atualize o app Health Connect pela Play Store.',
          acao: 'ABRIR A LOJA',
        );
        if (instalar) await _servico.fonte.instalar();
        return;
      case DisponibilidadeWearable.indisponivel || null:
        avisar(context, const ErroWearable(TipoErroWearable.indisponivel).mensagem);
        return;
      case DisponibilidadeWearable.disponivel:
        break;
    }
    setState(() => _ocupado = true);
    final permitido = await _servico.fonte.pedirPermissao();
    if (permitido) await _servico.definirLigado(true);
    if (!mounted) return;
    setState(() {
      _ocupado = false;
      _ligado = permitido;
    });
    avisar(
      context,
      permitido
          ? 'Pronto: ao finalizar uma sessão, o app lê os dados do relógio.'
          : const ErroWearable(TipoErroWearable.semPermissao).mensagem,
    );
  }

  Future<void> _estimar() async {
    final idade = await showDialog<int>(context: context, builder: (_) => const _DialogoIdade());
    if (idade == null || !mounted) return;
    setState(() {
      _fcMaxima.text = '${ZonasFc.estimarFcMaxima(idade)}';
      _estimada = true;
    });
  }

  Future<void> _salvar() async {
    final texto = _fcMaxima.text.trim();
    final fc = _fcDigitada;
    if (texto.isNotEmpty && fc == null) {
      avisar(context, 'FC máxima inválida.');
      return;
    }
    final perfil = _perfil.comFcMaxima(fc, estimada: _estimada);
    final erro = perfil.validar();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    await TreinoServicos.instancia.kendo.salvarPerfil(perfil);
    if (!mounted) return;
    avisar(context, 'FC máxima salva.');
    Navigator.of(context).pop();
  }

  String get _situacao => switch (_disponibilidade) {
        DisponibilidadeWearable.disponivel => _ligado ? 'Ligado' : 'Disponível neste celular',
        DisponibilidadeWearable.precisaInstalar => 'Precisa instalar ou atualizar o app Health Connect',
        _ => 'Não disponível neste celular',
      };

  @override
  Widget build(BuildContext context) {
    final fc = _fcDigitada;
    final fcValida = fc != null && fc >= ZonasFc.fcMaximaMin && fc <= ZonasFc.fcMaximaMax;
    const cinza = TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario, height: 1.4);
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(
        titulo: 'Relógio e saúde',
        actions: [
          IconButton(icon: const Icon(Icons.check_rounded), tooltip: 'Salvar', onPressed: _carregado ? _salvar : null),
        ],
      ),
      body: !_carregado
          ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
          : ListView(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
              children: [
                const CabecalhoSecao('Health Connect'),
                SenpAiCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Depois da sessão, o app lê a frequência cardíaca e as calorias ativas que o seu relógio '
                        'sincronizou com o Health Connect (Galaxy Watch, Pixel Watch e, pelos apps deles, Garmin, '
                        'Amazfit e outros). Só o resumo fica guardado, neste celular e no seu backup.',
                        style: cinza,
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Ler dados do relógio', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(_situacao),
                        value: _ligado,
                        activeThumbColor: SenpAiColors.washi,
                        activeTrackColor: SenpAiColors.indigoAizome,
                        onChanged:
                            _ocupado || _disponibilidade == DisponibilidadeWearable.indisponivel ? null : _alternar,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.privacy_tip_outlined, color: SenpAiColors.informacao),
                        title: const Text('Privacidade dos dados de saúde'),
                        trailing: const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuEscuro),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PrivacidadeSaudePage()),
                        ),
                      ),
                    ],
                  ),
                ),
                const CabecalhoSecao('FC máxima'),
                SenpAiCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Base das zonas de frequência cardíaca. O melhor é a de um teste; sem ele, a estimativa '
                        '220 − idade serve de partida, mas pode errar bastante.',
                        style: cinza,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _fcMaxima,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontFeatures: senpAiTabularFigures),
                              decoration: InputDecoration(
                                labelText: 'FC máxima',
                                suffixText: 'bpm',
                                helperText: _estimada && fcValida ? 'Estimada pela idade' : null,
                                border: bordaCampo,
                                enabledBorder: bordaCampo,
                                focusedBorder: bordaCampoFoco,
                                isDense: true,
                              ),
                              onChanged: (_) => setState(() => _estimada = false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(onPressed: _estimar, child: const Text('ESTIMAR PELA IDADE')),
                        ],
                      ),
                    ],
                  ),
                ),
                if (fcValida) ...[
                  const CabecalhoSecao('Zonas'),
                  SenpAiCard(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var z = 1; z < ZonasFc.total; z++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 78,
                                  child: Text(
                                    ZonasFc.nomes[z],
                                    style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                                  ),
                                ),
                                Text(ZonasFc.faixa(z, fc), style: const TextStyle(fontFeatures: senpAiTabularFigures)),
                              ],
                            ),
                          ),
                        const SizedBox(height: 8),
                        const Text('As zonas são uma referência para o treino, não orientação médica.', style: cinza),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _DialogoIdade extends StatefulWidget {
  const _DialogoIdade();

  @override
  State<_DialogoIdade> createState() => _DialogoIdadeState();
}

class _DialogoIdadeState extends State<_DialogoIdade> {
  final _idade = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _idade.dispose();
    super.dispose();
  }

  void _ok() {
    final idade = int.tryParse(_idade.text.trim());
    if (idade == null || idade < ZonasFc.idadeMin || idade > ZonasFc.idadeMax) {
      setState(() => _erro = 'Idade entre ${ZonasFc.idadeMin} e ${ZonasFc.idadeMax} anos');
      return;
    }
    Navigator.of(context).pop(idade);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: const Text('Estimar pela idade',
            style: TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: _idade,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontFeatures: senpAiTabularFigures),
          decoration: InputDecoration(
            labelText: 'Idade',
            suffixText: 'anos',
            errorText: _erro,
            helperText: 'Usada só para a estimativa; não fica guardada.',
            border: bordaCampo,
            enabledBorder: bordaCampo,
            focusedBorder: bordaCampoFoco,
          ),
          onSubmitted: (_) => _ok(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(onPressed: _ok, child: const Text('OK')),
        ],
      );
}

/// Texto mostrado também pelo Health Connect, no link "política de
/// privacidade" da tela de permissões (rota [rota]).
class PrivacidadeSaudePage extends StatelessWidget {
  const PrivacidadeSaudePage({super.key});

  static const rota = '/privacidade-saude';

  @override
  Widget build(BuildContext context) {
    const paragrafos = [
      'O SenpAI Mobile lê do Health Connect só a frequência cardíaca e as calorias ativas, e só do período de '
          'cada sessão de treino que você finaliza com a leitura ligada. O app não grava nada no Health Connect.',
      'Do que lê, guarda só um resumo por sessão: FC média e máxima, calorias ativas e o tempo em cada zona. '
          'As medidas uma a uma não são guardadas.',
      'O resumo fica neste celular e entra no seu backup (o arquivo que você exporta e, se você usa a Conta '
          'SenpAI, o backup na nuvem dela). Ele não vai para a IA, para o professor nem para outras pessoas.',
      'Para parar, desligue "Ler dados do relógio" em Relógio e saúde. Para retirar a permissão, use o app '
          'Health Connect. Apagar uma sessão apaga o resumo dela.',
    ];
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Dados de saúde'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SenpAiCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final p in paragrafos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(p, style: const TextStyle(height: 1.5, color: SenpAiColors.textoPrincipal)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
