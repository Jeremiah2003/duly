import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/task_item.dart';
import '../services/notification_service.dart';
import '../services/task_storage.dart';

enum TaskFilter { today, upcoming, all, done }

/// Holds task state, persists changes locally, and keeps notifications in sync.
class TaskController extends ChangeNotifier {
  TaskController({
    required this._storage,
    required this._notifications,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TaskStorage _storage;
  final NotificationService _notifications;
  final DateTime Function() _clock;
  final Random _random = Random();

  List<TaskItem> _tasks = const [];
  TaskFilter _filter = TaskFilter.today;
  ThemeMode _themeMode = ThemeMode.system;
  bool _notificationsAllowed = true;
  bool _isLoaded = false;

  void Function(String taskId)? onOpenTaskRequested;

  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  TaskFilter get filter => _filter;
  ThemeMode get themeMode => _themeMode;
  bool get notificationsAllowed => _notificationsAllowed;
  bool get isLoaded => _isLoaded;
  DateTime get now => _clock();

  Future<void> init() async {
    final loadedTasks = await _storage.loadTasks();
    final loadedTheme = await _storage.loadThemeMode();

    _tasks = _sorted(loadedTasks);
    _themeMode = loadedTheme;
    _isLoaded = true;
    notifyListeners();

    await _notifications.initialize(
      onNotificationTapped: (taskId) => onOpenTaskRequested?.call(taskId),
    );
    _notificationsAllowed = await _notifications.hasPermission();
    await _notifications.syncAll(_tasks);
    notifyListeners();

    final initialTaskId = await _notifications.consumeInitialTaskId();
    if (initialTaskId != null) {
      onOpenTaskRequested?.call(initialTaskId);
    }
  }

  Future<void> refreshPermissions() async {
    final allowed = await _notifications.hasPermission();
    if (allowed != _notificationsAllowed) {
      _notificationsAllowed = allowed;
      notifyListeners();
    }
  }

  Future<void> requestNotificationPermission() async {
    final granted = await _notifications.requestPermissions();
    _notificationsAllowed = granted;
    if (granted) {
      await _notifications.syncAll(_tasks);
    }
    notifyListeners();
  }

  void setFilter(TaskFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  Future<void> toggleThemeMode(Brightness currentBrightness) async {
    _themeMode = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    notifyListeners();
    await _storage.saveThemeMode(_themeMode);
  }

  TaskItem? findById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  String _generateId() {
    final ts = _clock().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(1 << 20).toRadixString(36);
    return '$ts-$salt';
  }

  Future<TaskItem> addTask({
    required String title,
    String notes = '',
    DateTime? dueAt,
    bool remind = true,
  }) async {
    final task = TaskItem(
      id: _generateId(),
      title: title.trim(),
      notes: notes.trim(),
      dueAt: dueAt,
      remind: dueAt != null && remind,
      createdAt: _clock(),
    );

    _tasks = _sorted([task, ..._tasks]);
    notifyListeners();

    await _storage.saveTasks(_tasks);
    await _notifications.scheduleTaskReminder(task);
    return task;
  }

  Future<void> updateTask(TaskItem updated) async {
    final cleaned = updated.copyWith(
      title: updated.title.trim(),
      notes: updated.notes.trim(),
      remind: updated.dueAt != null && updated.remind,
    );
    _tasks = _sorted([
      for (final task in _tasks)
        if (task.id == cleaned.id) cleaned else task,
    ]);
    notifyListeners();

    await _storage.saveTasks(_tasks);
    await _notifications.scheduleTaskReminder(cleaned);
  }

  Future<void> toggleComplete(String id) async {
    final existing = findById(id);
    if (existing == null) return;

    final nextCompleted = !existing.isCompleted;
    final updated = existing.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? _clock() : null,
      clearCompletedAt: !nextCompleted,
    );

    _tasks = _sorted([
      for (final task in _tasks)
        if (task.id == id) updated else task,
    ]);
    notifyListeners();

    await _storage.saveTasks(_tasks);
    if (nextCompleted) {
      await _notifications.cancelTaskReminder(updated);
    } else {
      await _notifications.scheduleTaskReminder(updated);
    }
  }

  Future<TaskItem?> deleteTask(String id) async {
    final existing = findById(id);
    if (existing == null) return null;

    _tasks = _tasks.where((task) => task.id != id).toList();
    notifyListeners();

    await _storage.saveTasks(_tasks);
    await _notifications.cancelTaskReminder(existing);
    return existing;
  }

  Future<void> restoreTask(TaskItem task) async {
    if (findById(task.id) != null) return;
    _tasks = _sorted([..._tasks, task]);
    notifyListeners();

    await _storage.saveTasks(_tasks);
    await _notifications.scheduleTaskReminder(task);
  }

  Future<int> clearCompleted() async {
    final removed = _tasks.where((t) => t.isCompleted).toList();
    if (removed.isEmpty) return 0;

    _tasks = _tasks.where((t) => !t.isCompleted).toList();
    notifyListeners();

    await _storage.saveTasks(_tasks);
    for (final task in removed) {
      await _notifications.cancelTaskReminder(task);
    }
    return removed.length;
  }

  int countFor(TaskFilter filter) {
    final ref = now;
    return switch (filter) {
      TaskFilter.today => _tasks
          .where((t) => !t.isCompleted && (t.isOverdueAt(ref) || t.isDueTodayAt(ref)))
          .length,
      TaskFilter.upcoming => _tasks
          .where((t) => !t.isCompleted && t.isUpcomingAt(ref))
          .length,
      TaskFilter.all => _tasks.where((t) => !t.isCompleted).length,
      TaskFilter.done => _tasks.where((t) => t.isCompleted).length,
    };
  }

  List<TaskItem> get activeTasks => _tasks.where((t) => !t.isCompleted).toList();

  List<TaskItem> get overdueTasks {
    final ref = now;
    return _tasks.where((t) => t.isOverdueAt(ref)).toList();
  }

  List<TaskItem> get dueTodayTasks {
    final ref = now;
    return _tasks
        .where((t) => !t.isCompleted && t.isDueTodayAt(ref) && !t.isOverdueAt(ref))
        .toList();
  }

  List<TaskItem> get upcomingTasks {
    final ref = now;
    return _tasks.where((t) => !t.isCompleted && t.isUpcomingAt(ref)).toList();
  }

  List<TaskItem> get anytimeTasks =>
      _tasks.where((t) => !t.isCompleted && t.dueAt == null).toList();

  List<TaskItem> get completedTasks =>
      _tasks.where((t) => t.isCompleted).toList()
        ..sort((a, b) {
          final ad = a.completedAt ?? a.createdAt;
          final bd = b.completedAt ?? b.createdAt;
          return bd.compareTo(ad);
        });

  List<TaskItem> _sorted(List<TaskItem> items) {
    final copy = List<TaskItem>.from(items);
    copy.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      if (a.dueAt != null && b.dueAt != null) {
        final cmp = a.dueAt!.compareTo(b.dueAt!);
        if (cmp != 0) return cmp;
      } else if (a.dueAt != null) {
        return -1;
      } else if (b.dueAt != null) {
        return 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }
}
