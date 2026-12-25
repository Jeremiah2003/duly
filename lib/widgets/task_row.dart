import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/task_item.dart';
import '../theme/duly_theme.dart';
import '../utils/date_formatters.dart';

/// Minimalist, hairline-separated task row with swipe gestures.
class TaskRow extends StatelessWidget {
  const TaskRow({
    super.key,
    required this.task,
    required this.now,
    required this.onToggle,
    required this.onTap,
    required this.onDelete,
  });

  final TaskItem task;
  final DateTime now;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isOverdue = task.isOverdueAt(now);

    return Dismissible(
      key: ValueKey('task-${task.id}'),
      background: Container(
        color: p.accentBg,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            Icon(
              task.isCompleted ? Icons.replay_rounded : Icons.check_rounded,
              color: p.accentFg,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              task.isCompleted ? 'Restore' : 'Done',
              style: TextStyle(
                color: p.accentFg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        color: p.surfaceSubtle,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Delete',
              style: TextStyle(
                color: p.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.delete_outline_rounded,
              color: p.ink,
              size: 20,
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.selectionClick();
        if (direction == DismissDirection.startToEnd) {
          onToggle();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(),
      child: Material(
        color: p.background,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onToggle();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1, right: 14, bottom: 4),
                    child: _MonochromeCheckbox(checked: task.isCompleted),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 180),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              task.isCompleted ? FontWeight.w400 : FontWeight.w500,
                          letterSpacing: -0.15,
                          height: 1.3,
                          color: task.isCompleted ? p.inkMuted : p.ink,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: p.inkMuted,
                        ),
                        child: Text(task.title),
                      ),
                      if (task.notes.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.notes,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: task.isCompleted ? p.inkMuted : p.inkSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (task.dueAt != null) ...[
                        const SizedBox(height: 8),
                        _DueBadge(
                          dueAt: task.dueAt!,
                          now: now,
                          remind: task.remind,
                          isOverdue: isOverdue,
                          isCompleted: task.isCompleted,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonochromeCheckbox extends StatelessWidget {
  const _MonochromeCheckbox({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? p.accentBg : Colors.transparent,
        border: Border.all(
          color: checked ? p.accentBg : p.inkMuted,
          width: checked ? 1.5 : 1.4,
        ),
      ),
      child: AnimatedScale(
        scale: checked ? 1 : 0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutBack,
        child: Icon(
          Icons.check_rounded,
          size: 14,
          color: p.accentFg,
        ),
      ),
    );
  }
}

class _DueBadge extends StatelessWidget {
  const _DueBadge({
    required this.dueAt,
    required this.now,
    required this.remind,
    required this.isOverdue,
    required this.isCompleted,
  });

  final DateTime dueAt;
  final DateTime now;
  final bool remind;
  final bool isOverdue;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final label = isOverdue
        ? DateFormatters.formatRelativeOverdue(dueAt, now)
        : DateFormatters.formatDueLabel(dueAt, now);

    final fg = isOverdue
        ? p.accentFg
        : (isCompleted ? p.inkMuted : p.inkSecondary);
    final bg = isOverdue ? p.accentBg : Colors.transparent;
    final borderColor = isOverdue ? p.accentBg : p.hairline;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isOverdue ? 8 : 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            remind && !isCompleted
                ? Icons.notifications_none_rounded
                : Icons.schedule_rounded,
            size: 12,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: isOverdue ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: 0.1,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
