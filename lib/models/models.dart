import 'package:material_ui/material_ui.dart';
import '../core/utils/app_date_utils.dart';

enum TransactionType {
  expense,
  income,
  saving;

  String get label {
    switch (this) {
      case TransactionType.expense:
        return 'مصروف';
      case TransactionType.income:
        return 'دخل';
      case TransactionType.saving:
        return 'ادخار';
    }
  }

  static TransactionType fromName(String? name) {
    return TransactionType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => TransactionType.expense,
    );
  }
}

enum TransactionCategory {
  food('طعام ومطاعم', Icons.coffee_rounded, Color(0xFFD9943A)),
  transport('مواصلات', Icons.directions_car_rounded, Color(0xFF4A90D9)),
  bills('فواتير واشتراكات', Icons.receipt_long_rounded, Color(0xFF8A6FD6)),
  shopping('تسوق', Icons.shopping_bag_rounded, Color(0xFFDD6B7A)),
  health('صحة ودواء', Icons.medical_services_rounded, Color(0xFF3FB399)),
  home('منزل وإيجار', Icons.home_rounded, Color(0xFF6B8EAD)),
  entertainment('ترفيه', Icons.sports_esports_rounded, Color(0xFFE08C45)),
  otherExpense('مصاريف أخرى', Icons.inventory_2_rounded, Color(0xFF8C887E)),
  salary('راتب شهري', Icons.payments_rounded, Color(0xFF2CB578)),
  extraIncome('دخل إضافي', Icons.trending_up_rounded, Color(0xFF39C982)),
  savings('تحويل ادخار', Icons.savings_rounded, Color(0xFFE2BD62));

  final String label;
  final IconData icon;
  final Color color;

  const TransactionCategory(this.label, this.icon, this.color);

  bool get isExpense => index <= TransactionCategory.otherExpense.index;

  static List<TransactionCategory> forType(TransactionType type) {
    switch (type) {
      case TransactionType.expense:
        return TransactionCategory.values
            .where((c) => c.isExpense)
            .toList(growable: false);
      case TransactionType.income:
        return const [
          TransactionCategory.salary,
          TransactionCategory.extraIncome,
        ];
      case TransactionType.saving:
        return const [TransactionCategory.savings];
    }
  }

  static TransactionCategory fromName(String? name) {
    return TransactionCategory.values.firstWhere(
      (c) => c.name == name,
      orElse: () => TransactionCategory.otherExpense,
    );
  }
}

class TransactionModel {
  final String id;
  final String title;
  final String subtitle;
  final double amountIqd;
  final TransactionType type;
  final TransactionCategory category;
  final DateTime date;
  final String? goalId;

  const TransactionModel({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.amountIqd,
    required this.type,
    required this.category,
    required this.date,
    this.goalId,
  });

  TransactionModel copyWith({
    String? id,
    String? title,
    String? subtitle,
    double? amountIqd,
    TransactionType? type,
    TransactionCategory? category,
    DateTime? date,
    String? goalId,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      amountIqd: amountIqd ?? this.amountIqd,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
      goalId: goalId ?? this.goalId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'amountIqd': amountIqd,
        'type': type.name,
        'category': category.name,
        'date': date.toIso8601String(),
        'goalId': goalId,
      };

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      amountIqd: (json['amountIqd'] as num?)?.toDouble() ?? 0,
      type: TransactionType.fromName(json['type'] as String?),
      category: TransactionCategory.fromName(json['category'] as String?),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      goalId: json['goalId'] as String?,
    );
  }
}

class SavingsGoal {
  final String id;
  final String title;
  final double targetIqd;
  final double savedIqd;
  final String note;
  final DateTime createdAt;

  const SavingsGoal({
    required this.id,
    required this.title,
    required this.targetIqd,
    required this.savedIqd,
    this.note = '',
    required this.createdAt,
  });

  double get progress =>
      targetIqd <= 0 ? 0.0 : (savedIqd / targetIqd).clamp(0.0, 1.0);

  double get remainingIqd => (targetIqd - savedIqd).clamp(0.0, double.infinity);

  SavingsGoal copyWith({
    String? id,
    String? title,
    double? targetIqd,
    double? savedIqd,
    String? note,
    DateTime? createdAt,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      title: title ?? this.title,
      targetIqd: targetIqd ?? this.targetIqd,
      savedIqd: savedIqd ?? this.savedIqd,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetIqd': targetIqd,
        'savedIqd': savedIqd,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      targetIqd: (json['targetIqd'] as num?)?.toDouble() ?? 0,
      savedIqd: (json['savedIqd'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

enum ShiftType {
  regular('دوام عادي', Icons.work_rounded, Color(0xFFE2BD62)),
  special('شفت خاص', Icons.schedule_rounded, Color(0xFF6FA8EC)),
  duty('خفارة', Icons.nights_stay_rounded, Color(0xFF9F7AEA)),
  overtime('دوام إضافي', Icons.bolt_rounded, Color(0xFF39C982)),
  leave('إجازة', Icons.beach_access_rounded, Color(0xFFEE8A55)),
  off('عطلة', Icons.weekend_rounded, Color(0xFF86827A));

  final String label;
  final IconData icon;
  final Color color;

  const ShiftType(this.label, this.icon, this.color);

  bool get isWorking => this != ShiftType.leave && this != ShiftType.off;

  static ShiftType fromName(String? name) {
    return ShiftType.values.firstWhere(
      (s) => s.name == name,
      orElse: () => ShiftType.regular,
    );
  }
}

class ShiftOverride {
  final String dateKey; // YYYY-MM-DD
  final ShiftType type;
  final int startMinutes;
  final int endMinutes;
  final String note;

  const ShiftOverride({
    required this.dateKey,
    required this.type,
    required this.startMinutes,
    required this.endMinutes,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'type': type.name,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'note': note,
      };

  factory ShiftOverride.fromJson(Map<String, dynamic> json) {
    return ShiftOverride(
      dateKey: json['dateKey'] as String? ?? '',
      type: ShiftType.fromName(json['type'] as String?),
      startMinutes: (json['startMinutes'] as num?)?.toInt() ?? 480,
      endMinutes: (json['endMinutes'] as num?)?.toInt() ?? 960,
      note: json['note'] as String? ?? '',
    );
  }
}

class ResolvedShift {
  final DateTime date;
  final ShiftType type;
  final int startMinutes;
  final int endMinutes;
  final bool isOverride;
  final String note;

  const ResolvedShift({
    required this.date,
    required this.type,
    required this.startMinutes,
    required this.endMinutes,
    this.isOverride = false,
    this.note = '',
  });

  bool get isWorking => type.isWorking;

  String get rangeLabel => isWorking
      ? '${AppDateUtils.formatMinutesOfDay(startMinutes)} - ${AppDateUtils.formatMinutesOfDay(endMinutes)}'
      : type.label;

  DateTime get startDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        startMinutes ~/ 60,
        startMinutes % 60,
      );

  DateTime get endDateTime {
    var end = DateTime(
      date.year,
      date.month,
      date.day,
      endMinutes ~/ 60,
      endMinutes % 60,
    );
    if (!end.isAfter(startDateTime)) {
      end = end.add(const Duration(days: 1));
    }
    return end;
  }

  double progressAt(DateTime now) {
    if (!isWorking) return 0;
    final total = endDateTime.difference(startDateTime).inSeconds;
    if (total <= 0) return 0;
    final elapsed = now.difference(startDateTime).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  String statusTextAt(DateTime now) {
    if (!isWorking) return type.label;
    if (now.isBefore(startDateTime)) {
      final diff = startDateTime.difference(now);
      if (diff.inHours >= 1) {
        return 'يبدأ بعد ${diff.inHours} س ${diff.inMinutes % 60} د';
      }
      return 'يبدأ بعد ${diff.inMinutes.clamp(1, 59)} دقيقة';
    }
    if (now.isAfter(endDateTime)) {
      return 'انتهى دوام اليوم';
    }
    final left = endDateTime.difference(now);
    return 'الدوام الحالي • متبقي ${left.inHours} س ${left.inMinutes % 60} د';
  }
}

class WorkScheduleConfig {
  final Set<int> workingWeekdays;
  final int defaultStartMinutes; // 08:00 = 480
  final int defaultEndMinutes; // 16:00 = 960
  final Map<String, ShiftOverride> overrides;

  const WorkScheduleConfig({
    this.workingWeekdays = const {7, 1, 2, 3, 4},
    this.defaultStartMinutes = 480,
    this.defaultEndMinutes = 960,
    this.overrides = const {},
  });

  ResolvedShift resolveDay(DateTime day) {
    final clean = AppDateUtils.dateOnly(day);
    final key = AppDateUtils.dateKey(clean);
    final ov = overrides[key];
    if (ov != null) {
      return ResolvedShift(
        date: clean,
        type: ov.type,
        startMinutes: ov.startMinutes,
        endMinutes: ov.endMinutes,
        isOverride: true,
        note: ov.note,
      );
    }
    final isWork = workingWeekdays.contains(clean.weekday);
    return ResolvedShift(
      date: clean,
      type: isWork ? ShiftType.regular : ShiftType.off,
      startMinutes: defaultStartMinutes,
      endMinutes: defaultEndMinutes,
    );
  }

  WorkScheduleConfig copyWith({
    Set<int>? workingWeekdays,
    int? defaultStartMinutes,
    int? defaultEndMinutes,
    Map<String, ShiftOverride>? overrides,
  }) {
    return WorkScheduleConfig(
      workingWeekdays: workingWeekdays ?? this.workingWeekdays,
      defaultStartMinutes: defaultStartMinutes ?? this.defaultStartMinutes,
      defaultEndMinutes: defaultEndMinutes ?? this.defaultEndMinutes,
      overrides: overrides ?? this.overrides,
    );
  }

  Map<String, dynamic> toJson() => {
        'workingWeekdays': workingWeekdays.toList(),
        'defaultStartMinutes': defaultStartMinutes,
        'defaultEndMinutes': defaultEndMinutes,
        'overrides': overrides.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory WorkScheduleConfig.fromJson(Map<String, dynamic> json) {
    final rawDays = (json['workingWeekdays'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toSet() ??
        const {7, 1, 2, 3, 4};
    final rawOverrides =
        (json['overrides'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(
                k,
                ShiftOverride.fromJson(v as Map<String, dynamic>),
              ),
            ) ??
            const <String, ShiftOverride>{};
    return WorkScheduleConfig(
      workingWeekdays: rawDays,
      defaultStartMinutes: (json['defaultStartMinutes'] as num?)?.toInt() ?? 480,
      defaultEndMinutes: (json['defaultEndMinutes'] as num?)?.toInt() ?? 960,
      overrides: rawOverrides,
    );
  }
}

/// Standard, intuitive alarm clock item with clean optional extras.
class SimpleAlarm {
  final String id;
  final int hour; // 0..23
  final int minute; // 0..59
  final String label;
  final bool enabled;
  /// Empty set means one-time alarm; otherwise Dart weekdays (1=Mon..7=Sun).
  final Set<int> repeatWeekdays;
  final bool soundEnabled;
  final bool vibrateEnabled;
  final int snoozeMinutes; // 5, 10, 15
  /// Optional secondary feature: skip firing on days marked off/leave in schedule.
  final bool skipDaysOff;

  const SimpleAlarm({
    required this.id,
    required this.hour,
    required this.minute,
    this.label = 'منبه',
    this.enabled = true,
    this.repeatWeekdays = const {},
    this.soundEnabled = true,
    this.vibrateEnabled = true,
    this.snoozeMinutes = 10,
    this.skipDaysOff = false,
  });

  String get repeatSummary {
    if (repeatWeekdays.isEmpty) return 'مرة واحدة';
    if (repeatWeekdays.length == 7) return 'كل يوم';
    const workDays = {7, 1, 2, 3, 4};
    if (repeatWeekdays.length == 5 &&
        repeatWeekdays.every((d) => workDays.contains(d))) {
      return 'أيام الدوام (الأحد - الخميس)';
    }
    final sorted = AppDateUtils.weekOrder
        .where((d) => repeatWeekdays.contains(d))
        .map(AppDateUtils.weekdayFull)
        .toList();
    return sorted.join('، ');
  }

  /// Next firing `DateTime` strictly after `from`, or null if disabled.
  DateTime? nextFireTime({
    DateTime? from,
    WorkScheduleConfig? schedule,
  }) {
    if (!enabled) return null;
    final now = from ?? DateTime.now();

    if (repeatWeekdays.isEmpty) {
      var candidate = DateTime(now.year, now.month, now.day, hour, minute);
      if (!candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    for (var i = 0; i < 14; i++) {
      final d = DateTime(now.year, now.month, now.day + i, hour, minute);
      if (!d.isAfter(now)) continue;
      if (!repeatWeekdays.contains(d.weekday)) continue;
      if (skipDaysOff && schedule != null && !schedule.resolveDay(d).isWorking) {
        continue;
      }
      return d;
    }
    return null;
  }

  SimpleAlarm copyWith({
    String? id,
    int? hour,
    int? minute,
    String? label,
    bool? enabled,
    Set<int>? repeatWeekdays,
    bool? soundEnabled,
    bool? vibrateEnabled,
    int? snoozeMinutes,
    bool? skipDaysOff,
  }) {
    return SimpleAlarm(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      enabled: enabled ?? this.enabled,
      repeatWeekdays: repeatWeekdays ?? this.repeatWeekdays,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      skipDaysOff: skipDaysOff ?? this.skipDaysOff,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'label': label,
        'enabled': enabled,
        'repeatWeekdays': repeatWeekdays.toList(),
        'soundEnabled': soundEnabled,
        'vibrateEnabled': vibrateEnabled,
        'snoozeMinutes': snoozeMinutes,
        'skipDaysOff': skipDaysOff,
      };

  factory SimpleAlarm.fromJson(Map<String, dynamic> json) {
    final days = (json['repeatWeekdays'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toSet() ??
        const <int>{};
    return SimpleAlarm(
      id: json['id'] as String? ?? '',
      hour: (json['hour'] as num?)?.toInt() ?? 7,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? 'منبه',
      enabled: json['enabled'] as bool? ?? true,
      repeatWeekdays: days,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      vibrateEnabled: json['vibrateEnabled'] as bool? ?? true,
      snoozeMinutes: (json['snoozeMinutes'] as num?)?.toInt() ?? 10,
      skipDaysOff: json['skipDaysOff'] as bool? ?? false,
    );
  }
}

class WorkAlarmConfig {
  final bool enabled;
  final int leadMinutes;
  final bool endShiftEnabled;
  final bool soundEnabled;
  final bool vibrateEnabled;

  const WorkAlarmConfig({
    this.enabled = false, // Optional secondary feature in v1.1.0!
    this.leadMinutes = 30,
    this.endShiftEnabled = false,
    this.soundEnabled = true,
    this.vibrateEnabled = true,
  });

  WorkAlarmConfig copyWith({
    bool? enabled,
    int? leadMinutes,
    bool? endShiftEnabled,
    bool? soundEnabled,
    bool? vibrateEnabled,
  }) {
    return WorkAlarmConfig(
      enabled: enabled ?? this.enabled,
      leadMinutes: leadMinutes ?? this.leadMinutes,
      endShiftEnabled: endShiftEnabled ?? this.endShiftEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'leadMinutes': leadMinutes,
        'endShiftEnabled': endShiftEnabled,
        'soundEnabled': soundEnabled,
        'vibrateEnabled': vibrateEnabled,
      };

  factory WorkAlarmConfig.fromJson(Map<String, dynamic> json) {
    return WorkAlarmConfig(
      enabled: json['enabled'] as bool? ?? false,
      leadMinutes: (json['leadMinutes'] as num?)?.toInt() ?? 30,
      endShiftEnabled: json['endShiftEnabled'] as bool? ?? false,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      vibrateEnabled: json['vibrateEnabled'] as bool? ?? true,
    );
  }
}

class VoiceNote {
  final String id;
  final String title;
  final String filePath;
  final int durationSeconds;
  final DateTime createdAt;
  final String tag;

  const VoiceNote({
    required this.id,
    required this.title,
    required this.filePath,
    required this.durationSeconds,
    required this.createdAt,
    this.tag = 'ملاحظة عامة',
  });

  VoiceNote copyWith({
    String? id,
    String? title,
    String? filePath,
    int? durationSeconds,
    DateTime? createdAt,
    String? tag,
  }) {
    return VoiceNote(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createdAt: createdAt ?? this.createdAt,
      tag: tag ?? this.tag,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'durationSeconds': durationSeconds,
        'createdAt': createdAt.toIso8601String(),
        'tag': tag,
      };

  factory VoiceNote.fromJson(Map<String, dynamic> json) {
    return VoiceNote(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'ملاحظة صوتية',
      filePath: json['filePath'] as String? ?? '',
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      tag: json['tag'] as String? ?? 'ملاحظة عامة',
    );
  }
}

class AppSettings {
  final String userName;
  final bool hasCompletedOnboarding;
  final bool isDarkMode;
  final String currencyCode;
  final double usdToIqdRate;
  final double monthlySalaryIqd;
  final int salaryDay;
  final double autoSavePercent;
  final WorkScheduleConfig scheduleConfig;
  final WorkAlarmConfig alarmConfig;

  const AppSettings({
    this.userName = '',
    this.hasCompletedOnboarding = false,
    this.isDarkMode = false,
    this.currencyCode = 'IQD',
    this.usdToIqdRate = 1500.0,
    this.monthlySalaryIqd = 0.0,
    this.salaryDay = 1,
    this.autoSavePercent = 20.0,
    this.scheduleConfig = const WorkScheduleConfig(),
    this.alarmConfig = const WorkAlarmConfig(),
  });

  AppSettings copyWith({
    String? userName,
    bool? hasCompletedOnboarding,
    bool? isDarkMode,
    String? currencyCode,
    double? usdToIqdRate,
    double? monthlySalaryIqd,
    int? salaryDay,
    double? autoSavePercent,
    WorkScheduleConfig? scheduleConfig,
    WorkAlarmConfig? alarmConfig,
  }) {
    return AppSettings(
      userName: userName ?? this.userName,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      currencyCode: currencyCode ?? this.currencyCode,
      usdToIqdRate: usdToIqdRate ?? this.usdToIqdRate,
      monthlySalaryIqd: monthlySalaryIqd ?? this.monthlySalaryIqd,
      salaryDay: salaryDay ?? this.salaryDay,
      autoSavePercent: autoSavePercent ?? this.autoSavePercent,
      scheduleConfig: scheduleConfig ?? this.scheduleConfig,
      alarmConfig: alarmConfig ?? this.alarmConfig,
    );
  }

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'hasCompletedOnboarding': hasCompletedOnboarding,
        'isDarkMode': isDarkMode,
        'currency': currencyCode,
        'usdToIqdRate': usdToIqdRate,
        'monthlySalaryIqd': monthlySalaryIqd,
        'salaryDay': salaryDay,
        'autoSavePercent': autoSavePercent,
        'scheduleConfig': scheduleConfig.toJson(),
        'alarmConfig': alarmConfig.toJson(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final loadedName = json['userName'] as String? ?? '';
    return AppSettings(
      userName: loadedName,
      hasCompletedOnboarding:
          json['hasCompletedOnboarding'] as bool? ?? false,
      isDarkMode: json['isDarkMode'] as bool? ?? false,
      currencyCode: json['currency'] as String? ?? 'IQD',
      usdToIqdRate: (json['usdToIqdRate'] as num?)?.toDouble() ?? 1500.0,
      monthlySalaryIqd: (json['monthlySalaryIqd'] as num?)?.toDouble() ?? 0.0,
      salaryDay: (json['salaryDay'] as num?)?.toInt() ?? 1,
      autoSavePercent: (json['autoSavePercent'] as num?)?.toDouble() ?? 20.0,
      scheduleConfig: json['scheduleConfig'] is Map<String, dynamic>
          ? WorkScheduleConfig.fromJson(
              json['scheduleConfig'] as Map<String, dynamic>,
            )
          : const WorkScheduleConfig(),
      alarmConfig: json['alarmConfig'] is Map<String, dynamic>
          ? WorkAlarmConfig.fromJson(
              json['alarmConfig'] as Map<String, dynamic>,
            )
          : const WorkAlarmConfig(),
    );
  }
}
