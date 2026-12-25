import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/task_item.dart';
import '../theme/duly_theme.dart';
import '../utils/date_formatters.dart';

/// Result returned from [TaskEditorSheet] when saved or deleted.
class TaskEditorResult {
  const TaskEditorResult.save({
    required this.title,
    required this.notes,
    required this.dueAt,
    required this.remind,
  }) : deleted = false;

  const TaskEditorResult.delete()
      : title = '',
        notes = '',
        dueAt = null,
        remind = false,
        deleted = true;

  final String title;
  final String notes;
  final DateTime? dueAt;
  final bool remind;
  final bool deleted;
}

/// Bottom sheet for creating a new task or editing an existing reminder.
class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.existing,
    required this.now,
  });

  final TaskItem? existing;
  final DateTime now;

  static Future<TaskEditorResult?> show(
    BuildContext context, {
    TaskItem? existing,
    DateTime? now,
  }) {
    return showModalBottomSheet<TaskEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TaskEditorSheet(
        existing: existing,
        now: now ?? DateTime.now(),
      ),
    );
  }

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  DateTime? _dueAt;
  bool _remind = true;
  bool _showValidationError = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _dueAt = existing?.dueAt;
    _remind = existing?.remind ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<_QuickPreset> _buildPresets() {
    final now = widget.now;
    final inOneHour = DateTime(now.year, now.month, now.day, now.hour + 1, now.minute);
    final tonight = DateTime(now.year, now.month, now.day, 18, 0);
    final tomorrowMorning = DateTime(now.year, now.month, now.day + 1, 9, 0);
    final nextMonday = DateFormatters.nextWeekday(now, DateTime.monday, hour: 9);

    return [
      _QuickPreset(label: 'In 1 hour', value: inOneHour),
      if (tonight.isAfter(now.add(const Duration(minutes: 15))))
        _QuickPreset(label: 'Today 18:00', value: tonight),
      _QuickPreset(label: 'Tomorrow 09:00', value: tomorrowMorning),
      _QuickPreset(label: 'Next Mon', value: nextMonday),
    ];
  }

  bool _isSameMinute(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day &&
        a.hour == b.hour &&
        a.minute == b.minute;
  }

  Future<void> _pickDate() async {
    final now = widget.now;
    final initial = _dueAt ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(DateTime(now.year - 1)) ? now : initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;

    final hour = _dueAt?.hour ?? (now.hour + 1) % 24;
    final minute = _dueAt?.minute ?? 0;
    setState(() {
      _dueAt = DateTime(picked.year, picked.month, picked.day, hour, minute);
    });
  }

  Future<void> _pickTime() async {
    final base = _dueAt ?? widget.now.add(const Duration(hours: 1));
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _dueAt = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      HapticFeedback.selectionClick();
      setState(() => _showValidationError = true);
      return;
    }

    HapticFeedback.lightImpact();
    Navigator.of(context).pop(
      TaskEditorResult.save(
        title: title,
        notes: _notesController.text.trim(),
        dueAt: _dueAt,
        remind: _dueAt != null && _remind,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final presets = _buildPresets();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    _isEditing ? 'EDIT TASK' : 'NEW TASK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: p.inkMuted,
                    ),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete task',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop(const TaskEditorResult.delete());
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: p.inkSecondary,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _titleController,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: p.ink,
                ),
                onChanged: (_) {
                  if (_showValidationError) {
                    setState(() => _showValidationError = false);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'What needs to get done?',
                  hintStyle: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.4,
                    color: p.inkMuted,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                  errorText: _showValidationError ? 'Enter a task title' : null,
                  errorStyle: TextStyle(
                    color: p.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextField(
                controller: _notesController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 3,
                style: TextStyle(
                  fontSize: 14.5,
                  color: p.inkSecondary,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  hintText: 'Add details (optional)',
                  hintStyle: TextStyle(fontSize: 14.5, color: p.inkMuted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.only(bottom: 12),
                ),
              ),
              Divider(color: p.hairline),
              const SizedBox(height: 16),
              Text(
                'QUICK SCHEDULE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: p.inkMuted,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in presets)
                    _ScheduleChip(
                      label: preset.label,
                      selected: _isSameMinute(_dueAt, preset.value),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _dueAt = preset.value;
                          _remind = true;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.calendar_today_outlined,
                      label: 'Date',
                      value: _dueAt == null
                          ? 'None'
                          : DateFormatters.formatDateShort(_dueAt!, widget.now),
                      active: _dueAt != null,
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.schedule_rounded,
                      label: 'Time',
                      value: _dueAt == null
                          ? '—'
                          : DateFormatters.formatTime(_dueAt!),
                      active: _dueAt != null,
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              if (_dueAt != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _remind
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        size: 18,
                        color: _remind ? p.ink : p.inkMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Notify at due time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: p.ink,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _remind,
                        onChanged: (value) {
                          HapticFeedback.selectionClick();
                          setState(() => _remind = value);
                        },
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _dueAt = null);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: p.inkSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Remove date & reminder',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accentBg,
                    foregroundColor: p.accentFg,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                  child: Text(_isEditing ? 'Save changes' : 'Add reminder'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPreset {
  const _QuickPreset({required this.label, required this.value});
  final String label;
  final DateTime value;
}

class _ScheduleChip extends StatelessWidget {
  const _ScheduleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.accentBg : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? p.accentBg : p.hairline,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? p.accentFg : p.inkSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: active ? p.surfaceSubtle : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? p.ink.withValues(alpha: 0.18) : p.hairline,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: active ? p.ink : p.inkMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: p.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: active ? p.ink : p.inkMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
