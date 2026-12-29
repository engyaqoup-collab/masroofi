/// Arabic date/time helpers tailored for Iraq (week starts Saturday or Sunday).
class AppDateUtils {
  static const List<String> monthsAr = [
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];

  /// Weekday labels indexed by Dart `DateTime.weekday` (1=Mon .. 7=Sun).
  static String weekdayFull(int weekday) {
    switch (weekday) {
      case DateTime.saturday:
        return 'السبت';
      case DateTime.sunday:
        return 'الأحد';
      case DateTime.monday:
        return 'الإثنين';
      case DateTime.tuesday:
        return 'الثلاثاء';
      case DateTime.wednesday:
        return 'الأربعاء';
      case DateTime.thursday:
        return 'الخميس';
      case DateTime.friday:
        return 'الجمعة';
      default:
        return '';
    }
  }

  static String weekdayShort(int weekday) {
    switch (weekday) {
      case DateTime.saturday:
        return 'س';
      case DateTime.sunday:
        return 'ح';
      case DateTime.monday:
        return 'ن';
      case DateTime.tuesday:
        return 'ث';
      case DateTime.wednesday:
        return 'ر';
      case DateTime.thursday:
        return 'خ';
      case DateTime.friday:
        return 'ج';
      default:
        return '';
    }
  }

  /// Iraqi week display order: Saturday -> Friday.
  static const List<int> weekOrder = [
    DateTime.saturday,
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String monthYearLabel(DateTime d) => '${monthsAr[d.month - 1]} ${d.year}';

  static String shortDateLabel(DateTime d) => '${d.day} ${monthsAr[d.month - 1]}';

  static String relativeDayLabel(DateTime d, [DateTime? now]) {
    final ref = dateOnly(now ?? DateTime.now());
    final target = dateOnly(d);
    final diff = target.difference(ref).inDays;
    if (diff == 0) return 'اليوم';
    if (diff == -1) return 'أمس';
    if (diff == 1) return 'غداً';
    return '${weekdayFull(target.weekday)}، ${target.day} ${monthsAr[target.month - 1]}';
  }

  static String formatMinutesOfDay(int minutes) {
    final wrapped = ((minutes % 1440) + 1440) % 1440;
    final h = (wrapped ~/ 60).toString().padLeft(2, '0');
    final m = (wrapped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Returns 12-hour alarm display pieces, e.g. `('07:30', 'ص')`.
  static ({String time, String period}) formatTime12hParts(
    int hour,
    int minute,
  ) {
    final safeH = ((hour % 24) + 24) % 24;
    final safeM = ((minute % 60) + 60) % 60;
    final isAm = safeH < 12;
    final h12 = safeH % 12 == 0 ? 12 : safeH % 12;
    final timeStr =
        '${h12.toString().padLeft(2, '0')}:${safeM.toString().padLeft(2, '0')}';
    return (time: timeStr, period: isAm ? 'ص' : 'م');
  }

  static String formatTime12h(int hour, int minute) {
    final p = formatTime12hParts(hour, minute);
    return '${p.time} ${p.period}';
  }

  static String formatCountdown(Duration diff) {
    if (diff.isNegative) return 'الآن';
    final totalMinutes = diff.inMinutes;
    if (totalMinutes < 1) return 'أقل من دقيقة';
    final days = totalMinutes ~/ 1440;
    final hours = (totalMinutes % 1440) ~/ 60;
    final mins = totalMinutes % 60;
    if (days > 0) {
      if (hours == 0) return 'بعد $days يوم';
      return 'بعد $days يوم و $hours س';
    }
    if (hours > 0) {
      if (mins == 0) return 'بعد $hours ساعة';
      return 'بعد $hours س و $mins د';
    }
    return 'بعد $mins دقيقة';
  }

  static String formatDurationClock(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  static String formatShiftDuration(int startMinutes, int endMinutes) {
    var diff = endMinutes - startMinutes;
    if (diff <= 0) diff += 1440; // overnight shift (خفارة)
    final h = diff ~/ 60;
    final m = diff % 60;
    if (m == 0) return '$h ساعة';
    return '$h س $m د';
  }

  static int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

  static int daysRemainingInMonth(DateTime now) {
    final lastDay = daysInMonth(now);
    return (lastDay - now.day + 1).clamp(1, 31);
  }

  /// Calculates remaining days (inclusive of today) until next payday.
  static int daysUntilNextPayday(DateTime now, int salaryDay) {
    final safeDay = salaryDay.clamp(1, 28);
    final today = dateOnly(now);
    DateTime nextPayday;
    if (today.day < safeDay) {
      nextPayday = DateTime(today.year, today.month, safeDay);
    } else if (today.day == safeDay) {
      nextPayday = DateTime(today.year, today.month + 1, safeDay);
    } else {
      nextPayday = DateTime(today.year, today.month + 1, safeDay);
    }
    final diff = nextPayday.difference(today).inDays;
    return diff.clamp(1, 31);
  }
}
