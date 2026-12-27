import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GistSyncConfig {
  const GistSyncConfig({
    this.token = '',
    this.gistId = '',
    this.lastSyncedAt,
  });

  final String token;
  final String gistId;
  final DateTime? lastSyncedAt;

  bool get isConfigured => token.trim().isNotEmpty;
  bool get hasGistId => gistId.trim().isNotEmpty;

  GistSyncConfig copyWith({
    String? token,
    String? gistId,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
  }) {
    return GistSyncConfig(
      token: token ?? this.token,
      gistId: gistId ?? this.gistId,
      lastSyncedAt:
          clearLastSyncedAt ? null : (lastSyncedAt ?? this.lastSyncedAt),
    );
  }
}

class LocalStorageService {
  LocalStorageService({SharedPreferences? preferences})
      : _preferences = preferences;

  static const String _listsKey = 'daylist_lists_v1';
  static const String _tasksKey = 'daylist_tasks_v1';
  static const String _themeModeKey = 'daylist_theme_mode_v1';
  static const String _seededKey = 'daylist_seeded_v1';
  static const String _localUpdatedAtKey = 'daylist_local_updated_at_v1';
  static const String _gistTokenKey = 'daylist_gist_token_v1';
  static const String _gistIdKey = 'daylist_gist_id_v1';
  static const String _lastSyncedAtKey = 'daylist_last_synced_at_v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<bool> isSeeded() async {
    final prefs = await _prefs();
    return prefs.getBool(_seededKey) ?? false;
  }

  Future<void> markSeeded() async {
    final prefs = await _prefs();
    await prefs.setBool(_seededKey, true);
  }

  Future<List<Map<String, dynamic>>> loadRawLists() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_listsKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> saveRawLists(List<Map<String, dynamic>> lists) async {
    final prefs = await _prefs();
    await prefs.setString(_listsKey, jsonEncode(lists));
  }

  Future<List<Map<String, dynamic>>> loadRawTasks() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_tasksKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> saveRawTasks(List<Map<String, dynamic>> tasks) async {
    final prefs = await _prefs();
    await prefs.setString(_tasksKey, jsonEncode(tasks));
  }

  Future<DateTime?> loadLocalUpdatedAt() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_localUpdatedAtKey);
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  Future<void> saveLocalUpdatedAt(DateTime timestamp) async {
    final prefs = await _prefs();
    await prefs.setString(
      _localUpdatedAtKey,
      timestamp.toUtc().toIso8601String(),
    );
  }

  Future<GistSyncConfig> loadGistSyncConfig() async {
    final prefs = await _prefs();
    final rawLastSync = prefs.getString(_lastSyncedAtKey);
    return GistSyncConfig(
      token: prefs.getString(_gistTokenKey) ?? '',
      gistId: prefs.getString(_gistIdKey) ?? '',
      lastSyncedAt:
          rawLastSync != null ? DateTime.tryParse(rawLastSync) : null,
    );
  }

  Future<void> saveGistSyncConfig(GistSyncConfig config) async {
    final prefs = await _prefs();
    await prefs.setString(_gistTokenKey, config.token.trim());
    await prefs.setString(_gistIdKey, config.gistId.trim());
    if (config.lastSyncedAt != null) {
      await prefs.setString(
        _lastSyncedAtKey,
        config.lastSyncedAt!.toUtc().toIso8601String(),
      );
    } else {
      await prefs.remove(_lastSyncedAtKey);
    }
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_themeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _prefs();
    await prefs.setString(_themeModeKey, mode.name);
  }
}
