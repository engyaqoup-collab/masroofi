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

  static int daysRemainingInMonth(DateTime now) {
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return (lastDay - now.day + 1).clamp(1, 31);
  }
}
