import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../senpai/senpai_servicos.dart';
import '../tabata/tabata_config.dart';
import '../tabata/tabata_storage.dart';
import '../theme/senpai_brand_widgets.dart';
import '../theme/senpai_theme.dart';
import 'tabata_timer_page.dart';

/// Tela de configuração do Tabata, com salvamento automático e perfis.
///
/// Mantém a tela acesa e segura o bloqueio do app (D-045), também para o timer,
/// que abre por cima dela.
class TabataPage extends StatefulWidget {
  const TabataPage({super.key});

  @override
  State<TabataPage> createState() => _TabataPageState();
}

class _TabataPageState extends State<TabataPage> {
  final _storage = TabataStorage();
  final _acesso = SenpaiServicos.instancia.acesso;

  bool _loading = true;
  TabataConfig _config = const TabataConfig();
  List<TabataProfile> _profiles = [];
  TabataProfile? _activeProfile;

  bool get _modified => _activeProfile != null && _activeProfile!.config != _config;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().ignore();
    _acesso.ocupar(this);
    _load();
  }

  @override
  void dispose() {
    WakelockPlus.disable().ignore();
    _acesso.desocupar(this);
    super.dispose();
  }

  Future<void> _load() async {
    final config = await _storage.loadLastConfig();
    final profiles = await _storage.loadProfiles();
    final activeId = await _storage.loadActiveProfileId();
    if (!mounted) return;
    setState(() {
      _config = config;
      _profiles = profiles;
      _activeProfile = _findProfile(activeId);
      _loading = false;
    });
  }

  TabataProfile? _findProfile(String? id) {
    if (id == null) return null;
    for (final p in _profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> _reloadProfiles() async {
    final profiles = await _storage.loadProfiles();
    if (!mounted) return;
    setState(() {
      _profiles = profiles;
      _activeProfile = _findProfile(_activeProfile?.id);
    });
  }

  void _setConfig(TabataConfig config) {
    setState(() => _config = config);
    _storage.saveLastConfig(config);
  }

  Future<void> _setActiveProfile(TabataProfile? profile) async {
    setState(() => _activeProfile = profile);
    await _storage.saveActiveProfileId(profile?.id);
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text, style: const TextStyle(color: SenpAiColors.washi)),
        backgroundColor: SenpAiColors.indigoAizome,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: SenpAiRadius.borderMd),
      ),
    );
  }

  // ---------------- Ações de perfil ----------------

  Future<void> _applyProfile(TabataProfile profile) async {
    _setConfig(profile.config);
    await _setActiveProfile(profile);
  }

  Future<void> _saveAsProfile() async {
    final name = await _askName(
      title: 'Salvar como perfil',
      initial: _activeProfile?.name ?? '',
    );
    if (name == null || !mounted) return;

    final existing = _profiles.where((p) => p.name.toLowerCase() == name.toLowerCase()).firstOrNull;
    TabataProfile profile;
    if (existing != null) {
      final replace = await _confirm(
        title: 'Substituir perfil?',
        message: 'Já existe um perfil chamado "${existing.name}". Deseja substituí-lo pela configuração atual?',
        confirmLabel: 'SUBSTITUIR',
      );
      if (!replace) return;
      profile = existing.copyWith(config: _config);
    } else {
      profile = TabataProfile(id: TabataStorage.newId(), name: name, config: _config);
    }

    await _storage.saveProfile(profile);
    await _reloadProfiles();
    await _setActiveProfile(_findProfile(profile.id));
    if (mounted) _showMessage('Perfil "${profile.name}" salvo.');
  }

  Future<void> _renameProfile(TabataProfile profile) async {
    final name = await _askName(
      title: 'Renomear perfil',
      initial: profile.name,
      validator: (value) {
        final taken = _profiles.any((p) => p.id != profile.id && p.name.toLowerCase() == value.toLowerCase());
        return taken ? 'Já existe um perfil com esse nome.' : null;
      },
    );
    if (name == null || name == profile.name) return;
    await _storage.saveProfile(profile.copyWith(name: name));
    await _reloadProfiles();
  }

  Future<void> _updateProfile(TabataProfile profile) async {
    final ok = await _confirm(
      title: 'Atualizar perfil?',
      message: 'O perfil "${profile.name}" passará a usar a configuração atual:\n${_config.summary}',
      confirmLabel: 'ATUALIZAR',
    );
    if (!ok) return;
    await _storage.saveProfile(profile.copyWith(config: _config));
    await _reloadProfiles();
    await _setActiveProfile(_findProfile(profile.id));
    if (mounted) _showMessage('Perfil "${profile.name}" atualizado.');
  }

  Future<void> _deleteProfile(TabataProfile profile) async {
    final ok = await _confirm(
      title: 'Excluir perfil?',
      message: 'O perfil "${profile.name}" será excluído.',
      confirmLabel: 'EXCLUIR',
    );
    if (!ok) return;
    await _storage.deleteProfile(profile.id);
    if (_activeProfile?.id == profile.id) await _setActiveProfile(null);
    await _reloadProfiles();
  }

  // ---------------- Diálogos ----------------

  Future<String?> _askName({
    required String title,
    String initial = '',
    String? Function(String value)? validator,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: title, initial: initial, validator: validator),
    );
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: Text(title, style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
        content: Text(message, style: const TextStyle(color: SenpAiColors.textoPrincipal)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCELAR', style: TextStyle(color: SenpAiColors.textoSecundario)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel, style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  // ---------------- Bottom sheet de perfis ----------------

  void _openProfiles() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SenpAiColors.superficieClara,
      shape: SenpAiRadius.sheetShape,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          Future<void> run(Future<void> Function() action) async {
            await action();
            setSheet(() {});
          }

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetCtx).size.height * 0.75),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Text(
                      'PERFIS DE CONFIGURAÇÃO',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: SenpAiColors.indigoAizome,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (_profiles.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                      child: Text(
                        'Nenhum perfil salvo ainda. Ajuste o treino e salve-o como perfil.',
                        style: TextStyle(color: SenpAiColors.textoSecundario, height: 1.4),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [for (final p in _profiles) _profileTile(sheetCtx, p, run)],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('SALVAR CONFIGURAÇÃO ATUAL COMO PERFIL', style: TextStyle(letterSpacing: 0.8)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SenpAiColors.indigoAizome,
                        side: const BorderSide(color: SenpAiColors.indigoAizome, width: 1.2),
                        shape: SenpAiRadius.buttonShape,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => run(_saveAsProfile),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _profileTile(
    BuildContext sheetCtx,
    TabataProfile p,
    Future<void> Function(Future<void> Function()) run,
  ) {
    final active = _activeProfile?.id == p.id;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 20, right: 4),
      leading: Icon(
        active ? Icons.radio_button_checked : Icons.radio_button_off,
        color: active ? SenpAiColors.indigoAizome : SenpAiColors.neutro,
      ),
      title: Text(
        p.name,
        style: TextStyle(
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? SenpAiColors.indigoAizome : SenpAiColors.textoPrincipal,
        ),
      ),
      subtitle: Text(
        p.config.summary,
        style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
      ),
      onTap: () {
        _applyProfile(p);
        Navigator.of(sheetCtx).pop();
      },
      trailing: PopupMenuButton<String>(
        tooltip: 'Opções do perfil',
        onSelected: (action) {
          switch (action) {
            case 'rename':
              run(() => _renameProfile(p));
            case 'update':
              run(() => _updateProfile(p));
            case 'delete':
              run(() => _deleteProfile(p));
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'rename', child: Text('Renomear')),
          PopupMenuItem(value: 'update', child: Text('Atualizar com a configuração atual')),
          PopupMenuItem(value: 'delete', child: Text('Excluir')),
        ],
      ),
    );
  }

  // ---------------- Layout ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: AppBar(
        title: const Text(
          'TIMER DE TREINO',
          style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 1.5, fontSize: 15),
        ),
        centerTitle: true,
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: 'Restaurar padrão (20/10 x 8)',
            onPressed: _loading ? null : () => _setConfig(const TabataConfig()),
          ),
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined),
            tooltip: 'Perfis',
            onPressed: _loading ? null : _openProfiles,
          ),
        ],
      ),
      body: SenpAiDojoBackground(
        showWatermark: true,
        watermarkScale: 6.0,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
            : Column(
                children: [
                  if (_activeProfile != null) _profileBanner(),
                  Expanded(child: _settingsList()),
                  _footer(context),
                ],
              ),
      ),
    );
  }

  Widget _profileBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: SenpAiCard(
        onTap: _openProfiles,
        color: SenpAiColors.superficieSuave,
        borderColor: _modified ? SenpAiColors.bambuShinai : SenpAiColors.bordaHairline,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.bookmark_rounded, size: 18, color: SenpAiColors.bambuEscuro),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'PERFIL  ',
                      style: TextStyle(
                        letterSpacing: 1.5,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: SenpAiColors.bambuEscuro,
                      ),
                    ),
                    TextSpan(
                      text: _activeProfile!.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SenpAiColors.indigoAizome,
                      ),
                    ),
                    if (_modified)
                      const TextSpan(
                        text: '  (modificado)',
                        style: TextStyle(color: SenpAiColors.atencao, fontWeight: FontWeight.w500),
                      ),
                  ],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: SenpAiColors.bambuEscuro),
          ],
        ),
      ),
    );
  }

  Widget _settingsList() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        _stepper(
          label: 'Preparação',
          icon: Icons.hourglass_top,
          value: _config.prepareSeconds,
          range: TabataConfig.prepareRange,
          step: 5,
          isTime: true,
          onChanged: (v) => _config.copyWith(prepareSeconds: v),
        ),
        _stepper(
          label: 'Trabalho',
          icon: Icons.flash_on,
          value: _config.workSeconds,
          range: TabataConfig.workRange,
          step: 5,
          isTime: true,
          onChanged: (v) => _config.copyWith(workSeconds: v),
        ),
        _stepper(
          label: 'Descanso',
          icon: Icons.pause_circle_outline,
          value: _config.restSeconds,
          range: TabataConfig.restRange,
          step: 5,
          isTime: true,
          onChanged: (v) => _config.copyWith(restSeconds: v),
        ),
        _stepper(
          label: 'Rounds',
          icon: Icons.repeat,
          value: _config.rounds,
          range: TabataConfig.roundsRange,
          step: 1,
          onChanged: (v) => _config.copyWith(rounds: v),
        ),
        _stepper(
          label: 'Séries',
          icon: Icons.layers_outlined,
          value: _config.sets,
          range: TabataConfig.setsRange,
          step: 1,
          onChanged: (v) => _config.copyWith(sets: v),
        ),
        if (_config.sets > 1)
          _stepper(
            label: 'Descanso entre séries',
            icon: Icons.self_improvement,
            value: _config.setRestSeconds,
            range: TabataConfig.setRestRange,
            step: 15,
            isTime: true,
            onChanged: (v) => _config.copyWith(setRestSeconds: v),
          ),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: SenpAiColors.superficieClara,
        border: Border(top: BorderSide(color: SenpAiColors.bordaHairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.schedule_rounded, size: 16, color: SenpAiColors.bambuEscuro),
                  const SizedBox(width: 6),
                  Text(
                    'DURAÇÃO TOTAL  ${formatSeconds(_config.totalSeconds)}',
                    style: const TextStyle(
                      color: SenpAiColors.indigoAizome,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      fontFeatures: senpAiTabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded, color: SenpAiColors.bambuShinai),
                  label: const Text(
                    'INICIAR',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 2),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SenpAiColors.indigoAizome,
                    foregroundColor: SenpAiColors.washi,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: SenpAiRadius.pillShape,
                  ),
                  onPressed: () {
                    _storage.saveLastConfig(_config);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => TabataTimerPage(config: _config)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// [onChanged] recebe o novo valor e devolve a configuração resultante.
  Widget _stepper({
    required String label,
    required IconData icon,
    required int value,
    required ({int min, int max}) range,
    required int step,
    required TabataConfig Function(int value) onChanged,
    bool isTime = false,
  }) {
    void change(int delta) {
      final next = (value + delta).clamp(range.min, range.max);
      if (next != value) _setConfig(onChanged(next));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SenpAiCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: SenpAiColors.indigoAizome.withValues(alpha: 0.08),
                borderRadius: SenpAiRadius.borderSm,
              ),
              child: Icon(icon, size: 22, color: SenpAiColors.indigoAizome),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.8,
                  color: SenpAiColors.textoPrincipal,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.remove),
              color: SenpAiColors.indigoAizome,
              onPressed: value > range.min ? () => change(-step) : null,
            ),
            SizedBox(
              width: 64,
              child: Text(
                isTime ? formatSeconds(value) : '$value',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: SenpAiColors.indigoAizome,
                  fontFeatures: senpAiTabularFigures,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              color: SenpAiColors.indigoAizome,
              onPressed: value < range.max ? () => change(step) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo de nome do perfil. É dono do próprio controller, para que ele só
/// seja descartado depois da animação de fechamento.
class _NameDialog extends StatefulWidget {
  final String title;
  final String initial;
  final String? Function(String value)? validator;

  const _NameDialog({required this.title, required this.initial, this.validator});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _controller.text.trim();
    final error = value.isEmpty ? null : widget.validator?.call(value);
    final canSave = value.isNotEmpty && error == null;
    void save() => Navigator.of(context).pop(value);

    return AlertDialog(
      shape: SenpAiRadius.dialogShape,
      backgroundColor: SenpAiColors.superficieClara,
      title: Text(widget.title, style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Nome do perfil',
          errorText: error,
          border: const OutlineInputBorder(borderRadius: SenpAiRadius.borderSm),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (canSave) save();
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCELAR', style: TextStyle(color: SenpAiColors.textoSecundario)),
        ),
        TextButton(
          onPressed: canSave ? save : null,
          child: Text(
            'SALVAR',
            style: TextStyle(
              color: canSave ? SenpAiColors.indigoAizome : SenpAiColors.neutro,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
