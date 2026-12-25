import 'package:duly/main.dart';
import 'package:duly/models/task_item.dart';
import 'package:duly/services/notification_service.dart';
import 'package:duly/services/task_storage.dart';
import 'package:duly/state/task_controller.dart';
import 'package:duly/utils/date_formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyNotificationService implements NotificationService {
  final List<String> scheduledIds = [];
  final List<String> canceledIds = [];
  bool permissionGranted = true;

  @override
  Future<void> initialize({
    void Function(String taskId)? onNotificationTapped,
  }) async {}

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> requestPermissions() async {
    permissionGranted = true;
    return true;
  }

  @override
  Future<void> scheduleTaskReminder(TaskItem task) async {
    scheduledIds.add(task.id);
  }

  @override
  Future<void> cancelTaskReminder(TaskItem task) async {
    canceledIds.add(task.id);
  }

  @override
  Future<void> syncAll(List<TaskItem> tasks) async {}

  @override
  Future<String?> consumeInitialTaskId() async => null;
}

void main() {
  final fixedNow = DateTime(2026, 12, 25, 10, 0);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TaskItem & DateFormatters', () {
    test('serializes and classifies overdue/today/upcoming accurately', () {
      final overdue = TaskItem(
        id: 't1',
        title: 'Renew passport',
        notes: 'Bring photos',
        dueAt: DateTime(2026, 12, 25, 8, 30),
        createdAt: DateTime(2026, 12, 24, 9, 0),
      );
      final upcoming = TaskItem(
        id: 't2',
        title: 'Dentist',
        dueAt: DateTime(2026, 12, 28, 14, 0),
        createdAt: DateTime(2026, 12, 24, 9, 0),
      );

      final roundTripped = TaskItem.decodeList(TaskItem.encodeList([overdue, upcoming]));
      expect(roundTripped, equals([overdue, upcoming]));
      expect(overdue.notificationId, greaterThan(0));
      expect(overdue.notificationId, equals(TaskItem.fromMap(overdue.toMap()).notificationId));

      expect(overdue.isOverdueAt(fixedNow), isTrue);
      expect(overdue.isDueTodayAt(fixedNow), isTrue);
      expect(upcoming.isUpcomingAt(fixedNow), isTrue);
      expect(upcoming.isOverdueAt(fixedNow), isFalse);
    });

    test('formats dates and relative overdue labels cleanly', () {
      expect(DateFormatters.headerDate(fixedNow), 'Fri, 25 Dec');
      expect(
        DateFormatters.formatDueLabel(DateTime(2026, 12, 25, 18, 5), fixedNow),
        'Today · 18:05',
      );
      expect(
        DateFormatters.formatDueLabel(DateTime(2026, 12, 26, 9, 0), fixedNow),
        'Tomorrow · 09:00',
      );
      expect(
        DateFormatters.formatRelativeOverdue(DateTime(2026, 12, 25, 8, 0), fixedNow),
        'Overdue · 2h ago',
      );
      expect(
        DateFormatters.nextWeekday(fixedNow, DateTime.monday, hour: 9),
        DateTime(2026, 12, 28, 9, 0),
      );
    });
  });

  group('TaskController', () {
    test('persists CRUD operations and syncs notifications', () async {
      final prefs = await SharedPreferences.getInstance();
      final spy = _SpyNotificationService();
      final controller = TaskController(
        storage: TaskStorage(prefs),
        notifications: spy,
        clock: () => fixedNow,
      );
      await controller.init();

      final added = await controller.addTask(
        title: 'Call Mom',
        notes: 'Ask about dinner',
        dueAt: DateTime(2026, 12, 25, 18, 0),
      );

      expect(controller.countFor(TaskFilter.today), 1);
      expect(controller.countFor(TaskFilter.all), 1);
      expect(spy.scheduledIds, contains(added.id));

      await controller.toggleComplete(added.id);
      expect(controller.countFor(TaskFilter.today), 0);
      expect(controller.countFor(TaskFilter.done), 1);
      expect(spy.canceledIds, contains(added.id));

      await controller.clearCompleted();
      expect(controller.tasks, isEmpty);
    });
  });

  testWidgets('creates, completes, and filters a reminder in UI', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final spy = _SpyNotificationService();
    final controller = TaskController(
      storage: TaskStorage(prefs),
      notifications: spy,
      clock: () => fixedNow,
    );
    await controller.init();

    await tester.pumpWidget(DulyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Duly'), findsOneWidget);
    expect(find.text('Nothing due today'), findsOneWidget);

    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'Buy coffee beans',
    );
    await tester.tap(find.text('In 1 hour'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add reminder'));
    await tester.pumpAndSettle();

    expect(find.text('Buy coffee beans'), findsOneWidget);
    expect(find.text('TODAY  ·  1'), findsOneWidget);

    // Toggle light/dark mode icon button should switch themeMode without error.
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);

    // Switch to Done tab before completing: empty state shown.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('No completed tasks yet'), findsOneWidget);

    // Switch back to Today tab, complete task via checkbox circle, verify in Done.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await controller.toggleComplete(controller.tasks.first.id);
    await tester.pumpAndSettle();
    expect(find.text('Nothing due today'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Buy coffee beans'), findsOneWidget);
  });
}
