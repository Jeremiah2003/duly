import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Immutable representation of a task reminder.
@immutable
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    this.notes = '',
    this.dueAt,
    this.remind = true,
    this.isCompleted = false,
    this.completedAt,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String notes;
  final DateTime? dueAt;
  final bool remind;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;

  /// Deterministic positive 31-bit integer ID for local notifications.
  int get notificationId {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  bool isOverdueAt(DateTime now) {
    if (isCompleted || dueAt == null) return false;
    return dueAt!.isBefore(now);
  }

  bool isDueTodayAt(DateTime now) {
    if (dueAt == null) return false;
    return dueAt!.year == now.year &&
        dueAt!.month == now.month &&
        dueAt!.day == now.day;
  }

  bool isUpcomingAt(DateTime now) {
    if (dueAt == null) return false;
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    return dueAt!.isAfter(endOfToday);
  }

  bool get hasFutureReminder {
    return !isCompleted &&
        remind &&
        dueAt != null &&
        dueAt!.isAfter(DateTime.now());
  }

  TaskItem copyWith({
    String? id,
    String? title,
    String? notes,
    DateTime? dueAt,
    bool clearDueAt = false,
    bool? remind,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      remind: remind ?? this.remind,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'notes': notes,
      'dueAt': dueAt?.toIso8601String(),
      'remind': remind,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    return TaskItem(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      dueAt: map['dueAt'] is String ? DateTime.tryParse(map['dueAt']) : null,
      remind: (map['remind'] as bool?) ?? true,
      isCompleted: (map['isCompleted'] as bool?) ?? false,
      completedAt: map['completedAt'] is String
          ? DateTime.tryParse(map['completedAt'])
          : null,
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  static List<TaskItem> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TaskItem.fromMap)
        .toList();
  }

  static String encodeList(List<TaskItem> items) {
    return jsonEncode(items.map((item) => item.toMap()).toList());
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskItem &&
        other.id == id &&
        other.title == title &&
        other.notes == notes &&
        other.dueAt == dueAt &&
        other.remind == remind &&
        other.isCompleted == isCompleted &&
        other.completedAt == completedAt &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        notes,
        dueAt,
        remind,
        isCompleted,
        completedAt,
        createdAt,
      );
}
