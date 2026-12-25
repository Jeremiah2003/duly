/// Clean, dependency-free date and time formatting helpers for Duly.
class DateFormatters {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String headerDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday, ${date.day} $month';
  }

  static String formatTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatDateShort(DateTime date, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final dayDiff = target.difference(today).inDays;

    if (dayDiff == 0) return 'Today';
    if (dayDiff == 1) return 'Tomorrow';
    if (dayDiff == -1) return 'Yesterday';
    if (dayDiff > 1 && dayDiff < 7) {
      return _weekdays[date.weekday - 1];
    }
    final month = _months[date.month - 1];
    if (date.year != now.year) {
      return '${date.day} $month ${date.year}';
    }
    return '${_weekdays[date.weekday - 1]}, ${date.day} $month';
  }

  static String formatDueLabel(DateTime due, DateTime now) {
    final day = formatDateShort(due, now);
    return '$day · ${formatTime(due)}';
  }

  static String formatRelativeOverdue(DateTime due, DateTime now) {
    final diff = now.difference(due);
    if (diff.inMinutes < 1) return 'Overdue · just now';
    if (diff.inMinutes < 60) return 'Overdue · ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Overdue · ${diff.inHours}h ago';
    final days = diff.inDays;
    if (days == 1) return 'Overdue · Yesterday';
    return 'Overdue · ${days}d ago';
  }

  /// Next weekday helper (1 = Monday ... 7 = Sunday), always at least 1 day ahead.
  static DateTime nextWeekday(DateTime now, int weekday, {int hour = 9, int minute = 0}) {
    var daysAhead = (weekday - now.weekday) % 7;
    if (daysAhead <= 0) daysAhead += 7;
    return DateTime(now.year, now.month, now.day + daysAhead, hour, minute);
  }
}
