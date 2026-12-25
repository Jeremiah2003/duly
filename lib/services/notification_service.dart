import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/task_item.dart';

/// Abstraction over local notification scheduling for testability.
abstract class NotificationService {
  Future<void> initialize({
    void Function(String taskId)? onNotificationTapped,
  });

  /// Returns true when the app is permitted to show notifications.
  Future<bool> hasPermission();

  /// Prompts the user for notification (and exact alarm if needed) permissions.
  Future<bool> requestPermissions();

  /// Schedules or replaces the notification for [task] if it has a future due time.
  Future<void> scheduleTaskReminder(TaskItem task);

  /// Cancels any scheduled or displayed notification for [task].
  Future<void> cancelTaskReminder(TaskItem task);

  /// Reconciles pending notifications with the current task list.
  Future<void> syncAll(List<TaskItem> tasks);

  /// Returns the task ID if the app was cold-started by tapping a notification.
  Future<String?> consumeInitialTaskId();
}

/// Android-first local notifications powered by `flutter_local_notifications`.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'duly_reminders';
  static const _channelName = 'Task reminders';
  static const _channelDescription = 'Scheduled reminders for due tasks';
  static const _androidIcon = 'ic_stat_duly';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  String? _initialTaskId;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> initialize({
    void Function(String taskId)? onNotificationTapped,
  }) async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final localInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings(_androidIcon),
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationTapped?.call(payload);
        }
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      final payload = launchDetails?.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        _initialTaskId = payload;
      }
    }

    _initialized = true;
  }

  @override
  Future<String?> consumeInitialTaskId() async {
    final id = _initialTaskId;
    _initialTaskId = null;
    return id;
  }

  @override
  Future<bool> hasPermission() async {
    if (!_initialized) return true;
    final android = _android;
    if (android == null) return true;
    try {
      return await android.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    final android = _android;
    if (android == null) return true;

    final granted = await android.requestNotificationsPermission() ?? true;
    try {
      final canExact = await android.canScheduleExactNotifications() ?? true;
      if (!canExact && granted) {
        await android.requestExactAlarmsPermission();
      }
    } catch (_) {
      // Exact alarms are optional; scheduling falls back to inexact allow-while-idle.
    }
    return granted;
  }

  NotificationDetails _details() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: _androidIcon,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      ),
    );
  }

  Future<AndroidScheduleMode> _bestScheduleMode() async {
    final android = _android;
    if (android == null) return AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      final canExact = await android.canScheduleExactNotifications() ?? false;
      return canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  @override
  Future<void> scheduleTaskReminder(TaskItem task) async {
    if (!_initialized) return;
    await cancelTaskReminder(task);

    final due = task.dueAt;
    if (task.isCompleted || !task.remind || due == null) return;
    if (!due.isAfter(DateTime.now())) return;

    final scheduledDate = tz.TZDateTime.from(due, tz.local);
    final body = task.notes.trim().isEmpty
        ? 'Task reminder due now'
        : task.notes.trim();

    try {
      final mode = await _bestScheduleMode();
      await _plugin.zonedSchedule(
        id: task.notificationId,
        title: task.title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: _details(),
        androidScheduleMode: mode,
        payload: task.id,
      );
    } catch (error) {
      debugPrint('Failed to schedule reminder for ${task.id}: $error');
    }
  }

  @override
  Future<void> cancelTaskReminder(TaskItem task) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: task.notificationId);
    } catch (error) {
      debugPrint('Failed to cancel reminder for ${task.id}: $error');
    }
  }

  @override
  Future<void> syncAll(List<TaskItem> tasks) async {
    if (!_initialized) return;
    for (final task in tasks) {
      if (task.hasFutureReminder) {
        await scheduleTaskReminder(task);
      } else {
        await cancelTaskReminder(task);
      }
    }
  }
}

/// No-op implementation used in widget tests and unsupported platforms.
class NoopNotificationService implements NotificationService {
  @override
  Future<void> initialize({
    void Function(String taskId)? onNotificationTapped,
  }) async {}

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleTaskReminder(TaskItem task) async {}

  @override
  Future<void> cancelTaskReminder(TaskItem task) async {}

  @override
  Future<void> syncAll(List<TaskItem> tasks) async {}

  @override
  Future<String?> consumeInitialTaskId() async => null;
}
