import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/task_item.dart';
import '../state/task_controller.dart';
import '../theme/duly_theme.dart';
import '../utils/date_formatters.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_row.dart';

/// Main screen for Duly: editorial monochrome header, clean filter bar,
/// hairline-separated reminder groups, and crisp floating New button.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final TaskController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _clockTimer;
  TaskController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.onOpenTaskRequested = _handleOpenTaskRequest;
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    if (_controller.onOpenTaskRequested == _handleOpenTaskRequest) {
      _controller.onOpenTaskRequested = null;
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshPermissions();
      if (mounted) setState(() {});
    }
  }

  void _handleOpenTaskRequest(String taskId) {
    final task = _controller.findById(taskId);
    if (task != null && mounted) {
      _openEditor(existing: task);
    }
  }

  Future<void> _openEditor({TaskItem? existing}) async {
    final result = await TaskEditorSheet.show(
      context,
      existing: existing,
      now: _controller.now,
    );
    if (result == null || !mounted) return;

    if (result.deleted && existing != null) {
      await _deleteWithUndo(existing);
      return;
    }

    if (existing == null) {
      await _controller.addTask(
        title: result.title,
        notes: result.notes,
        dueAt: result.dueAt,
        remind: result.remind,
      );
      if (result.dueAt != null && result.remind && !_controller.notificationsAllowed) {
        await _controller.requestNotificationPermission();
      }
    } else {
      await _controller.updateTask(
        existing.copyWith(
          title: result.title,
          notes: result.notes,
          dueAt: result.dueAt,
          clearDueAt: result.dueAt == null,
          remind: result.remind,
        ),
      );
    }
  }

  Future<void> _deleteWithUndo(TaskItem task) async {
    final removed = await _controller.deleteTask(task.id);
    if (removed == null || !mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${removed.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _controller.restoreTask(removed),
          ),
        ),
      );
  }

  Future<void> _clearCompleted() async {
    final count = await _controller.clearCompleted();
    if (count == 0 || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Cleared $count completed ${count == 1 ? 'task' : 'tasks'}')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final p = context.palette;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final now = _controller.now;
        final sections = _buildSections();
        final activeCount = _controller.countFor(TaskFilter.all);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: p.background,
            floatingActionButton: _NewTaskButton(
              onPressed: () => _openEditor(),
            ),
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    dateLabel: DateFormatters.headerDate(now),
                    activeCount: activeCount,
                    isDark: isDark,
                    onToggleTheme: () => _controller.toggleThemeMode(
                      isDark ? Brightness.dark : Brightness.light,
                    ),
                  ),
                  if (!_controller.notificationsAllowed)
                    _PermissionBanner(
                      onEnable: _controller.requestNotificationPermission,
                    ),
                  _FilterBar(
                    selected: _controller.filter,
                    countFor: _controller.countFor,
                    onSelect: (filter) {
                      HapticFeedback.selectionClick();
                      _controller.setFilter(filter);
                    },
                  ),
                  Divider(color: p.hairline, height: 1),
                  Expanded(
                    child: !_controller.isLoaded
                        ? const SizedBox.shrink()
                        : sections.isEmpty
                            ? _EmptyState(filter: _controller.filter)
                            : _TaskSectionList(
                                sections: sections,
                                now: now,
                                showClearDone: _controller.filter == TaskFilter.done,
                                onClearDone: _clearCompleted,
                                onToggle: (task) => _controller.toggleComplete(task.id),
                                onTap: (task) => _openEditor(existing: task),
                                onDelete: _deleteWithUndo,
                              ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<_TaskSection> _buildSections() {
    switch (_controller.filter) {
      case TaskFilter.today:
        final overdue = _controller.overdueTasks;
        final today = _controller.dueTodayTasks;
        return [
          if (overdue.isNotEmpty) _TaskSection(label: 'OVERDUE', tasks: overdue),
          if (today.isNotEmpty) _TaskSection(label: 'TODAY', tasks: today),
        ];
      case TaskFilter.upcoming:
        final upcoming = _controller.upcomingTasks;
        return [
          if (upcoming.isNotEmpty) _TaskSection(label: 'UPCOMING', tasks: upcoming),
        ];
      case TaskFilter.all:
        final overdue = _controller.overdueTasks;
        final today = _controller.dueTodayTasks;
        final upcoming = _controller.upcomingTasks;
        final anytime = _controller.anytimeTasks;
        return [
          if (overdue.isNotEmpty) _TaskSection(label: 'OVERDUE', tasks: overdue),
          if (today.isNotEmpty) _TaskSection(label: 'TODAY', tasks: today),
          if (upcoming.isNotEmpty) _TaskSection(label: 'UPCOMING', tasks: upcoming),
          if (anytime.isNotEmpty) _TaskSection(label: 'ANYTIME', tasks: anytime),
        ];
      case TaskFilter.done:
        final done = _controller.completedTasks;
        return [
          if (done.isNotEmpty) _TaskSection(label: 'COMPLETED', tasks: done),
        ];
    }
  }
}

class _TaskSection {
  const _TaskSection({required this.label, required this.tasks});
  final String label;
  final List<TaskItem> tasks;
}

class _Header extends StatelessWidget {
  const _Header({
    required this.dateLabel,
    required this.activeCount,
    required this.isDark,
    required this.onToggleTheme,
  });

  final String dateLabel;
  final int activeCount;
  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final countText = activeCount == 0
        ? 'All clear'
        : '$activeCount open';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Duly',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '$dateLabel  ·  $countText',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: p.inkSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
            onPressed: onToggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 20,
              color: p.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.onEnable});

  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_off_outlined, size: 18, color: p.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Notifications are off. Enable to receive reminders.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: p.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onEnable,
            style: TextButton.styleFrom(
              foregroundColor: p.ink,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Enable',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selected,
    required this.countFor,
    required this.onSelect,
  });

  final TaskFilter selected;
  final int Function(TaskFilter) countFor;
  final ValueChanged<TaskFilter> onSelect;

  static const _items = [
    (TaskFilter.today, 'Today'),
    (TaskFilter.upcoming, 'Upcoming'),
    (TaskFilter.all, 'All'),
    (TaskFilter.done, 'Done'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final (filter, label) in _items)
            _FilterTab(
              label: label,
              count: countFor(filter),
              selected: selected == filter,
              accent: p.ink,
              muted: p.inkMuted,
              onTap: () => onSelect(filter),
            ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.accent,
    required this.muted,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color accent;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? accent : muted,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 5),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? accent : muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 2,
              width: selected ? 28 : 0,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskSectionList extends StatelessWidget {
  const _TaskSectionList({
    required this.sections,
    required this.now,
    required this.showClearDone,
    required this.onClearDone,
    required this.onToggle,
    required this.onTap,
    required this.onDelete,
  });

  final List<_TaskSection> sections;
  final DateTime now;
  final bool showClearDone;
  final VoidCallback onClearDone;
  final ValueChanged<TaskItem> onToggle;
  final ValueChanged<TaskItem> onTap;
  final ValueChanged<TaskItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 104),
      children: [
        for (final section in sections) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 6),
            child: Row(
              children: [
                Text(
                  '${section.label}  ·  ${section.tasks.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: p.inkMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                if (showClearDone)
                  GestureDetector(
                    onTap: onClearDone,
                    child: Text(
                      'Clear all',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.inkSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < section.tasks.length; i++) ...[
            TaskRow(
              task: section.tasks[i],
              now: now,
              onToggle: () => onToggle(section.tasks[i]),
              onTap: () => onTap(section.tasks[i]),
              onDelete: () => onDelete(section.tasks[i]),
            ),
            if (i < section.tasks.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 60, right: 24),
                child: Divider(color: p.hairline, height: 1),
              ),
          ],
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});

  final TaskFilter filter;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (icon, title, subtitle) = switch (filter) {
      TaskFilter.today => (
          Icons.check_circle_outline_rounded,
          'Nothing due today',
          'Tap New to schedule a reminder.',
        ),
      TaskFilter.upcoming => (
          Icons.calendar_today_outlined,
          'Nothing scheduled ahead',
          'Future reminders will appear here.',
        ),
      TaskFilter.all => (
          Icons.notes_rounded,
          'Quiet list',
          'Add your first task to get started.',
        ),
      TaskFilter.done => (
          Icons.history_rounded,
          'No completed tasks yet',
          'Checked-off tasks stay here until cleared.',
        ),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: p.inkMuted),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: p.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewTaskButton extends StatelessWidget {
  const _NewTaskButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.accentBg,
      borderRadius: BorderRadius.circular(28),
      elevation: 0,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 20, color: p.accentFg),
              const SizedBox(width: 6),
              Text(
                'New',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: p.accentFg,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
