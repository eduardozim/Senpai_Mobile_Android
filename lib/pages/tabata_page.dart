import 'package:flutter/material.dart';
import '../tabata/tabata_config.dart';
import '../tabata/tabata_storage.dart';
import 'tabata_timer_page.dart';

/// Tela de configuração do Tabata, com salvamento automático e perfis.
class TabataPage extends StatefulWidget {
  const TabataPage({super.key});

  @override
  State<TabataPage> createState() => _TabataPageState();
}

class _TabataPageState extends State<TabataPage> {
  final _storage = TabataStorage();

  bool _loading = true;
  TabataConfig _config = const TabataConfig();
  List<TabataProfile> _profiles = [];
  TabataProfile? _activeProfile;

  bool get _modified => _activeProfile != null && _activeProfile!.config != _config;

  @override
  void initState() {
    super.initState();
    _load();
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
      SnackBar(content: Text(text), backgroundColor: Colors.black, behavior: SnackBarBehavior.floating),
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
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCELAR', style: TextStyle(color: Colors.black)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel, style: const TextStyle(color: Colors.black)),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                    child: Text(
                      'PERFIS DE CONFIGURAÇÃO',
                      style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2),
                    ),
                  ),
                  if (_profiles.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                      child: Text(
                        'Nenhum perfil salvo ainda. Ajuste o treino e salve-o como perfil.',
                        style: TextStyle(color: Colors.grey.shade600),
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
                      label: const Text('SALVAR CONFIGURAÇÃO ATUAL COMO PERFIL', style: TextStyle(letterSpacing: 1)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black,
                        side: const BorderSide(color: Colors.black),
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
      leading: Icon(active ? Icons.radio_button_checked : Icons.radio_button_off, color: Colors.black),
      title: Text(p.name, style: TextStyle(fontWeight: active ? FontWeight.bold : FontWeight.normal)),
      subtitle: Text(p.config.summary, style: TextStyle(color: Colors.grey.shade600)),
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'TIMER DE TREINO',
          style: TextStyle(fontWeight: FontWeight.w300, letterSpacing: 2),
        ),
        centerTitle: true,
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
      body: Stack(
        children: [
          Opacity(
            opacity: 0.03,
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/mon-bunbukan.png'),
                  repeat: ImageRepeat.repeat,
                  scale: 6.0,
                ),
              ),
            ),
          ),
          if (_loading)
            const Center(child: CircularProgressIndicator(color: Colors.black))
          else
            Column(
              children: [
                if (_activeProfile != null) _profileBanner(),
                Expanded(child: _settingsList()),
                _footer(context),
              ],
            ),
        ],
      ),
    );
  }

  Widget _profileBanner() {
    return Material(
      color: Colors.grey.shade100,
      child: InkWell(
        onTap: _openProfiles,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.bookmark, size: 18, color: Colors.black),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'PERFIL  ', style: TextStyle(letterSpacing: 2, fontSize: 12)),
                      TextSpan(text: _activeProfile!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (_modified)
                        TextSpan(text: '  (modificado)', style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingsList() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
          icon: Icons.sports_martial_arts,
          value: _config.workSeconds,
          range: TabataConfig.workRange,
          step: 5,
          isTime: true,
          onChanged: (v) => _config.copyWith(workSeconds: v),
        ),
        _stepper(
          label: 'Descanso',
          icon: Icons.self_improvement,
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
            label: 'Intervalo entre séries',
            icon: Icons.pause_circle_outline,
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
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'TEMPO TOTAL  ${formatSeconds(_config.totalSeconds)}',
              style: TextStyle(
                color: Colors.grey.shade700,
                letterSpacing: 2,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text(
                  'INICIAR',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  elevation: 0,
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white.withValues(alpha: 0.9),
        shape: Border.all(color: Colors.black12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 28, color: Colors.black),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.remove),
                onPressed: value > range.min ? () => change(-step) : null,
              ),
              SizedBox(
                width: 64,
                child: Text(
                  isTime ? formatSeconds(value) : '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: value < range.max ? () => change(step) : null,
              ),
            ],
          ),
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: 'Nome do perfil', errorText: error),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (canSave) save();
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCELAR', style: TextStyle(color: Colors.black)),
        ),
        TextButton(
          onPressed: canSave ? save : null,
          child: Text('SALVAR', style: TextStyle(color: canSave ? Colors.black : Colors.black26)),
        ),
      ],
    );
  }
}
