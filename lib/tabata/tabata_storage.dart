import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tabata_config.dart';

/// Persistência local do Tabata: última configuração usada e perfis do usuário.
class TabataStorage {
  static const _lastConfigKey = 'tabata.lastConfig';
  static const _profilesKey = 'tabata.profiles';
  static const _activeProfileKey = 'tabata.activeProfileId';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ---- Última configuração ----

  Future<TabataConfig> loadLastConfig() async {
    final raw = (await _prefs).getString(_lastConfigKey);
    if (raw == null) return const TabataConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return TabataConfig.fromJson(decoded);
    } on FormatException catch (e) {
      debugPrint('Tabata: configuração salva inválida, usando padrão ($e)');
    }
    return const TabataConfig();
  }

  Future<void> saveLastConfig(TabataConfig config) async {
    await (await _prefs).setString(_lastConfigKey, jsonEncode(config.toJson()));
  }

  // ---- Perfil ativo ----

  Future<String?> loadActiveProfileId() async => (await _prefs).getString(_activeProfileKey);

  Future<void> saveActiveProfileId(String? id) async {
    final prefs = await _prefs;
    if (id == null) {
      await prefs.remove(_activeProfileKey);
    } else {
      await prefs.setString(_activeProfileKey, id);
    }
  }

  // ---- Perfis ----

  /// Perfis ordenados por nome (sem diferenciar maiúsculas).
  Future<List<TabataProfile>> loadProfiles() async {
    final raw = (await _prefs).getString(_profilesKey);
    if (raw == null) return [];
    final profiles = <TabataProfile>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final p = TabataProfile.fromJson(item);
            if (p != null) profiles.add(p);
          }
        }
      }
    } on FormatException catch (e) {
      debugPrint('Tabata: perfis salvos inválidos, ignorando ($e)');
    }
    profiles.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return profiles;
  }

  /// Insere ou substitui (pelo id) um perfil.
  Future<void> saveProfile(TabataProfile profile) async {
    final profiles = await loadProfiles();
    final i = profiles.indexWhere((p) => p.id == profile.id);
    if (i >= 0) {
      profiles[i] = profile;
    } else {
      profiles.add(profile);
    }
    await _writeProfiles(profiles);
  }

  Future<void> deleteProfile(String id) async {
    final profiles = await loadProfiles()
      ..removeWhere((p) => p.id == id);
    await _writeProfiles(profiles);
    if (await loadActiveProfileId() == id) await saveActiveProfileId(null);
  }

  Future<void> _writeProfiles(List<TabataProfile> profiles) async {
    await (await _prefs).setString(
      _profilesKey,
      jsonEncode([for (final p in profiles) p.toJson()]),
    );
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();
}
