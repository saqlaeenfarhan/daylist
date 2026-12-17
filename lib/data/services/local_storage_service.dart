import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  LocalStorageService({SharedPreferences? preferences})
      : _preferences = preferences;

  static const String _listsKey = 'daylist_lists_v1';
  static const String _tasksKey = 'daylist_tasks_v1';
  static const String _themeModeKey = 'daylist_theme_mode_v1';
  static const String _seededKey = 'daylist_seeded_v1';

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
