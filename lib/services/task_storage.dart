import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/task_item.dart';

/// Persists tasks and lightweight preferences locally using SharedPreferences.
class TaskStorage {
  TaskStorage([SharedPreferences? prefs]) : _prefs = prefs;

  static const _tasksKey = 'duly.tasks.v1';
  static const _themeModeKey = 'duly.theme_mode.v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<List<TaskItem>> loadTasks() async {
    final prefs = await _instance();
    final raw = prefs.getString(_tasksKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      return TaskItem.decodeList(raw);
    } on FormatException {
      return const [];
    }
  }

  Future<void> saveTasks(List<TaskItem> tasks) async {
    final prefs = await _instance();
    await prefs.setString(_tasksKey, TaskItem.encodeList(tasks));
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await _instance();
    return switch (prefs.getString(_themeModeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _instance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeModeKey, value);
  }
}
