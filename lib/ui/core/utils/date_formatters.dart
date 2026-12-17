import 'package:intl/intl.dart';

class DateFormatters {
  const DateFormatters._();

  static final DateFormat _shortMonthDay = DateFormat('MMM d');
  static final DateFormat _shortMonthDayYear = DateFormat('MMM d, y');
  static final DateFormat _weekdayShortMonthDay = DateFormat('EEE, MMM d');
  static final DateFormat _fullHeader = DateFormat('EEEE, MMM d');
  static final DateFormat _timeFormat = DateFormat('h:mm a');

  static String todaySubtitle(DateTime today) {
    return _fullHeader.format(today);
  }

  static String formatDueDate(DateTime date, DateTime referenceToday) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final normalizedToday =
        DateTime(referenceToday.year, referenceToday.month, referenceToday.day);
    final diff = normalizedDate.difference(normalizedToday).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 1 && diff <= 6) {
      return DateFormat('EEEE').format(normalizedDate);
    }
    if (normalizedDate.year == normalizedToday.year) {
      return _shortMonthDay.format(normalizedDate);
    }
    return _shortMonthDayYear.format(normalizedDate);
  }

  static String formatUpcomingHeader(DateTime date, DateTime referenceToday) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final normalizedToday =
        DateTime(referenceToday.year, referenceToday.month, referenceToday.day);
    final diff = normalizedDate.difference(normalizedToday).inDays;

    if (diff == 1) {
      return 'Tomorrow · ${_shortMonthDay.format(normalizedDate)}';
    }
    if (normalizedDate.year == normalizedToday.year) {
      return _weekdayShortMonthDay.format(normalizedDate);
    }
    return '${DateFormat('EEE').format(normalizedDate)}, ${_shortMonthDayYear.format(normalizedDate)}';
  }

  static String formatTime(int hour, int minute) {
    final dummy = DateTime(2026, 1, 1, hour, minute);
    return _timeFormat.format(dummy);
  }

  static String formatCompletedTimestamp(DateTime dt, DateTime referenceToday) {
    final dayLabel = formatDueDate(dt, referenceToday);
    final timeLabel = _timeFormat.format(dt);
    return '$dayLabel · $timeLabel';
  }
}
