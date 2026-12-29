import 'dart:convert';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../core/utils/app_date_utils.dart';
import '../core/utils/currency_formatter.dart';
import '../models/models.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';
import '../services/voice_service.dart';

class MasroofiController extends ChangeNotifier {
  final StorageService storage;
  final AlarmService alarmService;
  final VoiceService voiceService;
  final Uuid _uuid = const Uuid();

  AppSettings _settings = const AppSettings();
  List<TransactionModel> _transactions = [];
  List<SavingsGoal> _goals = [];
  List<VoiceNote> _voiceNotes = [];
  List<SimpleAlarm> _alarms = [];
  bool _isLoaded = false;
  bool _notificationsEnabled = true;
  ({SimpleAlarm alarm, DateTime at})? _nextAlarm;

  MasroofiController({
    StorageService? storage,
    AlarmService? alarmService,
    VoiceService? voiceService,
  })  : storage = storage ?? StorageService(),
        alarmService = alarmService ?? AlarmService(),
        voiceService = voiceService ?? VoiceService();

  // --- Core Getters ---
  bool get isLoaded => _isLoaded;
  AppSettings get settings => _settings;
  bool get hasCompletedOnboarding => _settings.hasCompletedOnboarding;
  bool get isDarkMode => _settings.isDarkMode;
  AppCurrency get currency => AppCurrency.fromCode(_settings.currencyCode);
  double get usdToIqdRate => _settings.usdToIqdRate;
  bool get notificationsEnabled => _notificationsEnabled;
  ({SimpleAlarm alarm, DateTime at})? get nextAlarm => _nextAlarm;
  DateTime? get nextAlarmAt => _nextAlarm?.at;

  String get displayUserName =>
      _settings.userName.trim().isEmpty ? 'صديقي' : _settings.userName.trim();

  List<TransactionModel> get transactions {
    final copy = List<TransactionModel>.from(_transactions);
    copy.sort((a, b) => b.date.compareTo(a.date));
    return copy;
  }

  List<SavingsGoal> get goals => List.unmodifiable(_goals);

  List<VoiceNote> get voiceNotes {
    final copy = List<VoiceNote>.from(_voiceNotes);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  List<SimpleAlarm> get alarms {
    final copy = List<SimpleAlarm>.from(_alarms);
    copy.sort((a, b) {
      final am = a.hour * 60 + a.minute;
      final bm = b.hour * 60 + b.minute;
      return am.compareTo(bm);
    });
    return copy;
  }

  // --- Formatting ---
  String formatMoney(double amountIqd, {bool showSign = false}) =>
      CurrencyFormatter.format(
        amountIqd,
        currency,
        usdToIqdRate: usdToIqdRate,
        showSign: showSign,
      );

  String formatMoneyNumber(double amountIqd) => CurrencyFormatter.formatNumber(
        amountIqd,
        currency,
        usdToIqdRate: usdToIqdRate,
      );

  // --- Lifecycle ---
  Future<void> load({bool seedIfEmpty = false}) async {
    final snap = await storage.load();
    _settings = snap.settings;
    _transactions = List<TransactionModel>.from(snap.transactions);
    _goals = List<SavingsGoal>.from(snap.goals);
    _voiceNotes = List<VoiceNote>.from(snap.voiceNotes);
    _alarms = List<SimpleAlarm>.from(snap.alarms);

    // Upgrade migration for v1.0.0 users who had fake "أحمد" data
    if (snap.initialized && !_settings.hasCompletedOnboarding) {
      if (_settings.userName == 'أحمد' && _transactions.isNotEmpty) {
        _settings = _settings.copyWith(hasCompletedOnboarding: true);
      }
    }

    if (!snap.initialized && seedIfEmpty) {
      _seedSampleData();
      _settings = _settings.copyWith(hasCompletedOnboarding: true);
      await storage.saveSettings(_settings);
      await storage.saveTransactions(_transactions);
      await storage.saveGoals(_goals);
    }

    _recomputeNextAlarm();
    _isLoaded = true;
    notifyListeners();

    _notificationsEnabled = await alarmService.areNotificationsEnabled();
    notifyListeners();
    await _syncAlarms();
  }

  Future<void> completeOnboarding({
    required String userName,
    required AppCurrency currency,
    required double monthlySalaryIqd,
    required int salaryDay,
    required bool isDarkMode,
    bool loadDemoData = false,
  }) async {
    _settings = _settings.copyWith(
      userName: userName.trim(),
      currencyCode: currency.code,
      monthlySalaryIqd: monthlySalaryIqd,
      salaryDay: salaryDay.clamp(1, 28),
      isDarkMode: isDarkMode,
      hasCompletedOnboarding: true,
    );
    await storage.saveSettings(_settings);

    if (loadDemoData && _transactions.isEmpty) {
      _seedSampleData(salaryOverride: monthlySalaryIqd > 0 ? monthlySalaryIqd : 1250000);
      await storage.saveTransactions(_transactions);
      await storage.saveGoals(_goals);
    } else if (!loadDemoData && monthlySalaryIqd > 0 && _transactions.isEmpty) {
      final now = DateTime.now();
      _transactions.add(
        TransactionModel(
          id: _uuid.v4(),
          title: 'راتب شهري',
          subtitle: AppDateUtils.monthYearLabel(now),
          amountIqd: monthlySalaryIqd,
          type: TransactionType.income,
          category: TransactionCategory.salary,
          date: now,
        ),
      );
      await storage.saveTransactions(_transactions);
    }

    _recomputeNextAlarm();
    notifyListeners();
  }

  Future<void> replayOnboarding() async {
    _settings = _settings.copyWith(hasCompletedOnboarding: false);
    await storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> resetAccountToFreshStart() async {
    await storage.resetAccount();
    _settings = const AppSettings();
    _transactions.clear();
    _goals.clear();
    _voiceNotes.clear();
    _alarms.clear();
    _nextAlarm = null;
    notifyListeners();
    await _syncAlarms();
  }

  void _seedSampleData({double salaryOverride = 1250000}) {
    final now = DateTime.now();
    final emergencyId = _uuid.v4();
    final deviceId = _uuid.v4();

    _goals = [
      SavingsGoal(
        id: emergencyId,
        title: 'صندوق الطوارئ',
        targetIqd: 1000000,
        savedIqd: 450000,
        note: 'احتياطي 3 أشهر',
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      SavingsGoal(
        id: deviceId,
        title: 'تحديث جهاز',
        targetIqd: 600000,
        savedIqd: 180000,
        note: 'هدف شخصي',
        createdAt: now.subtract(const Duration(days: 15)),
      ),
    ];

    _transactions = [
      TransactionModel(
        id: _uuid.v4(),
        title: 'راتب شهري',
        subtitle: AppDateUtils.monthYearLabel(now),
        amountIqd: salaryOverride,
        type: TransactionType.income,
        category: TransactionCategory.salary,
        date: DateTime(now.year, now.month, 1, 9, 0),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'ادخار تلقائي',
        subtitle: 'صندوق الطوارئ',
        amountIqd: (salaryOverride * 0.2).roundToDouble(),
        type: TransactionType.saving,
        category: TransactionCategory.savings,
        date: DateTime(now.year, now.month, 1, 10, 0),
        goalId: emergencyId,
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'مسواك ومشتريات البيت',
        subtitle: 'سوبرماركت',
        amountIqd: 85000,
        type: TransactionType.expense,
        category: TransactionCategory.home,
        date: now.subtract(const Duration(days: 6, hours: 2)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'اشتراك إنترنت وكهرباء',
        subtitle: 'فواتير شهرية',
        amountIqd: 75000,
        type: TransactionType.expense,
        category: TransactionCategory.bills,
        date: now.subtract(const Duration(days: 4, hours: 3)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'مقهى ومطعم',
        subtitle: 'عشاء',
        amountIqd: 25000,
        type: TransactionType.expense,
        category: TransactionCategory.food,
        date: now.subtract(const Duration(days: 2, hours: 4)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'مواصلات وتنقل',
        subtitle: 'وقود',
        amountIqd: 35000,
        type: TransactionType.expense,
        category: TransactionCategory.transport,
        date: now.subtract(const Duration(hours: 5)),
      ),
    ];

    if (_alarms.isEmpty) {
      _alarms = [
        SimpleAlarm(
          id: _uuid.v4(),
          hour: 7,
          minute: 0,
          label: 'الاستيقاظ للدوام',
          enabled: false,
          repeatWeekdays: const {7, 1, 2, 3, 4},
          skipDaysOff: true,
        ),
      ];
      storage.saveAlarms(_alarms);
    }
  }

  // --- Monthly Financial Metrics ---
  List<TransactionModel> transactionsForMonth(DateTime month) {
    return _transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  double incomeForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amountIqd);

  double expensesForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amountIqd);

  double savedForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => t.type == TransactionType.saving)
      .fold(0.0, (sum, t) => sum + t.amountIqd);

  double get thisMonthIncome => incomeForMonth(DateTime.now());
  double get thisMonthExpenses => expensesForMonth(DateTime.now());
  double get thisMonthSaved => savedForMonth(DateTime.now());

  double get todayExpenses {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return _transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              AppDateUtils.dateOnly(t.date) == today,
        )
        .fold(0.0, (s, t) => s + t.amountIqd);
  }

  double get availableBalance {
    final income = _transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amountIqd);
    final expense = _transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amountIqd);
    final saved = _transactions
        .where((t) => t.type == TransactionType.saving)
        .fold(0.0, (s, t) => s + t.amountIqd);
    return income - expense - saved;
  }

  double get totalGoalsSaved =>
      _goals.fold(0.0, (sum, g) => sum + g.savedIqd);

  double get monthlyBaseIncome {
    final monthInc = thisMonthIncome;
    return monthInc > 0 ? monthInc : _settings.monthlySalaryIqd;
  }

  double get autoSaveTargetThisMonth =>
      (monthlyBaseIncome * (_settings.autoSavePercent / 100.0))
          .clamp(0.0, double.infinity);

  /// Spendable monthly budget after deducting the planned auto-save rule.
  double get monthlySpendableBudget {
    final plannedSaving = math.max(thisMonthSaved, autoSaveTargetThisMonth);
    return (monthlyBaseIncome - plannedSaving).clamp(0.0, double.infinity);
  }

  /// TRUE monthly safe daily allowance: monthly spendable budget ÷ full days in month (30/31).
  /// Never inflated near the end of the month!
  double get safeDailySpend {
    final days = AppDateUtils.daysInMonth(DateTime.now());
    return monthlySpendableBudget / days;
  }

  /// Secondary metric: remaining available balance ÷ days remaining until next payday.
  int get daysUntilPayday =>
      AppDateUtils.daysUntilNextPayday(DateTime.now(), _settings.salaryDay);

  double get safeDailySpendUntilPayday {
    final bal = availableBalance;
    if (bal <= 0) return 0;
    return bal / daysUntilPayday;
  }

  SavingsGoal? get primaryGoal => _goals.isEmpty ? null : _goals.first;

  double actualDailyAvgForMonth(DateTime month) {
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    final elapsedDays = isCurrent
        ? now.day.clamp(1, 31)
        : AppDateUtils.daysInMonth(month);
    return expensesForMonth(month) / elapsedDays;
  }

  double savingsRateForMonth(DateTime month) {
    final inc = incomeForMonth(month);
    if (inc <= 0) return 0;
    final saved = savedForMonth(month);
    final exp = expensesForMonth(month);
    final effectiveSaved = saved > 0 ? saved : (inc - exp).clamp(0.0, inc);
    return (effectiveSaved / inc).clamp(0.0, 1.0);
  }

  /// Smooth 6-7 point progression for the hero chart.
  List<double> get heroChartSeries {
    final monthTx = transactionsForMonth(DateTime.now())
      ..sort((a, b) => a.date.compareTo(b.date));
    if (monthTx.isEmpty) {
      return const [0, 0, 0, 0, 0, 0];
    }

    var running = 0.0;
    final pts = <double>[];
    for (final tx in monthTx) {
      if (tx.type == TransactionType.income) {
        running += tx.amountIqd;
      } else if (tx.type == TransactionType.expense) {
        running -= tx.amountIqd;
      } else {
        running -= tx.amountIqd * 0.25;
      }
      pts.add(running < 0 ? 0 : running);
    }

    if (pts.length == 1) {
      return [pts.first * 0.6, pts.first * 0.78, pts.first * 0.9, pts.first];
    }
    if (pts.length > 7) {
      final step = (pts.length - 1) / 6;
      return List.generate(7, (i) => pts[(i * step).round()]);
    }
    return pts;
  }

  Map<TransactionCategory, double> categoryExpensesForMonth(DateTime month) {
    final map = <TransactionCategory, double>{};
    for (final t in transactionsForMonth(month)) {
      if (t.type != TransactionType.expense) continue;
      map[t.category] = (map[t.category] ?? 0) + t.amountIqd;
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }

  Map<TransactionCategory, int> categoryCountsForMonth(DateTime month) {
    final map = <TransactionCategory, int>{};
    for (final t in transactionsForMonth(month)) {
      if (t.type != TransactionType.expense) continue;
      map[t.category] = (map[t.category] ?? 0) + 1;
    }
    return map;
  }

  List<({DateTime day, double expense, double income})> last7DaysSummary() {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      var exp = 0.0;
      var inc = 0.0;
      for (final t in _transactions) {
        if (AppDateUtils.dateOnly(t.date) == day) {
          if (t.type == TransactionType.expense) exp += t.amountIqd;
          if (t.type == TransactionType.income) inc += t.amountIqd;
        }
      }
      return (day: day, expense: exp, income: inc);
    });
  }

  /// 4 weekly buckets inside a specific month for the upgraded Reports chart.
  List<({String label, double expense, double income})> weeklyBucketsForMonth(
    DateTime month,
  ) {
    final txs = transactionsForMonth(month);
    final buckets = [
      (start: 1, end: 7, label: 'أسبوع 1'),
      (start: 8, end: 14, label: 'أسبوع 2'),
      (start: 15, end: 21, label: 'أسبوع 3'),
      (start: 22, end: 31, label: 'أسبوع 4'),
    ];
    return buckets.map((b) {
      var exp = 0.0;
      var inc = 0.0;
      for (final t in txs) {
        if (t.date.day >= b.start && t.date.day <= b.end) {
          if (t.type == TransactionType.expense) exp += t.amountIqd;
          if (t.type == TransactionType.income) inc += t.amountIqd;
        }
      }
      return (label: b.label, expense: exp, income: inc);
    }).toList();
  }

  ({DateTime day, double amount})? topSpendingDayForMonth(DateTime month) {
    final map = <DateTime, double>{};
    for (final t in transactionsForMonth(month)) {
      if (t.type != TransactionType.expense) continue;
      final d = AppDateUtils.dateOnly(t.date);
      map[d] = (map[d] ?? 0) + t.amountIqd;
    }
    if (map.isEmpty) return null;
    final top = map.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (day: top.key, amount: top.value);
  }

  /// Actionable Arabic insights derived strictly from real user numbers.
  List<String> generateMonthInsights(DateTime month) {
    final insights = <String>[];
    final exp = expensesForMonth(month);
    final inc = incomeForMonth(month);
    final breakdown = categoryExpensesForMonth(month);

    if (exp <= 0 && inc <= 0) {
      return const [
        'سجل أول دخل أو مصروف لهذا الشهر حتى تبدأ التحليلات الذكية بالظهور تلقائياً.',
      ];
    }

    if (breakdown.isNotEmpty && exp > 0) {
      final top = breakdown.entries.first;
      final pct = ((top.value / exp) * 100).round();
      insights.add(
        'أعلى صرف هذا الشهر في «${top.key.label}» بنسبة $pct% (${formatMoney(top.value)}).',
      );
    }

    final safe = safeDailySpend;
    final actualAvg = actualDailyAvgForMonth(month);
    if (safe > 0 && exp > 0) {
      final diffPct = (((actualAvg - safe) / safe) * 100).round();
      if (diffPct <= 0) {
        insights.add(
          'أداء ممتاز! معدل صرفك اليومي (${formatMoney(actualAvg)}) أقل من حدك الشهري الآمن (${formatMoney(safe)}).',
        );
      } else {
        insights.add(
          'انتبه: معدل صرفك اليومي (${formatMoney(actualAvg)}) أعلى بـ $diffPct% من حدك الشهري الآمن (${formatMoney(safe)}).',
        );
      }
    }

    final topDay = topSpendingDayForMonth(month);
    if (topDay != null) {
      insights.add(
        'أكثر يوم صرفت فيه: ${AppDateUtils.weekdayFull(topDay.day.weekday)} ${topDay.day.day} (${formatMoney(topDay.amount)}).',
      );
    }

    if (inc > 0) {
      final projectedEnd = inc - (actualAvg * AppDateUtils.daysInMonth(month));
      if (projectedEnd >= 0) {
        insights.add(
          'إذا استمريت بنفس الوتيرة، المتوقع يبقى معك ${formatMoney(projectedEnd)} نهاية الشهر.',
        );
      }
    }

    return insights;
  }

  String generateMonthlyReportText(DateTime month) {
    final label = AppDateUtils.monthYearLabel(month);
    final inc = incomeForMonth(month);
    final exp = expensesForMonth(month);
    final sav = savedForMonth(month);
    final rate = (savingsRateForMonth(month) * 100).round();
    final sb = StringBuffer()
      ..writeln('تقرير مصروفي — $label')
      ..writeln('------------------------')
      ..writeln('إجمالي الدخل: ${formatMoney(inc)}')
      ..writeln('إجمالي المصروفات: ${formatMoney(exp)}')
      ..writeln('الادخار المسجل: ${formatMoney(sav)} ($rate%)')
      ..writeln('الرصيد الصافي: ${formatMoney(inc - exp - sav)}')
      ..writeln('المعدل اليومي للصرف: ${formatMoney(actualDailyAvgForMonth(month))}');
    final breakdown = categoryExpensesForMonth(month);
    if (breakdown.isNotEmpty) {
      sb.writeln('\nتوزيع المصاريف:');
      for (final e in breakdown.entries) {
        final pct = exp <= 0 ? 0 : ((e.value / exp) * 100).round();
        sb.writeln('• ${e.key.label}: ${formatMoney(e.value)} ($pct%)');
      }
    }
    return sb.toString();
  }

  // --- Transactions CRUD ---
  Future<void> addTransaction({
    required String title,
    String subtitle = '',
    required double amountIqd,
    required TransactionType type,
    required TransactionCategory category,
    DateTime? date,
    String? goalId,
  }) async {
    final tx = TransactionModel(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? category.label : title.trim(),
      subtitle: subtitle.trim(),
      amountIqd: amountIqd,
      type: type,
      category: category,
      date: date ?? DateTime.now(),
      goalId: goalId,
    );
    _transactions.add(tx);

    if (type == TransactionType.saving && goalId != null) {
      final idx = _goals.indexWhere((g) => g.id == goalId);
      if (idx != -1) {
        final g = _goals[idx];
        _goals[idx] = g.copyWith(savedIqd: g.savedIqd + amountIqd);
        await storage.saveGoals(_goals);
      }
    }

    await storage.saveTransactions(_transactions);
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    final idx = _transactions.indexWhere((t) => t.id == updated.id);
    if (idx == -1) return;
    _transactions[idx] = updated;
    await storage.saveTransactions(_transactions);
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final removed = _transactions.removeAt(idx);
    if (removed.type == TransactionType.saving && removed.goalId != null) {
      final gIdx = _goals.indexWhere((g) => g.id == removed.goalId);
      if (gIdx != -1) {
        final g = _goals[gIdx];
        final nextSaved =
            (g.savedIqd - removed.amountIqd).clamp(0.0, double.infinity);
        _goals[gIdx] = g.copyWith(savedIqd: nextSaved);
        await storage.saveGoals(_goals);
      }
    }
    await storage.saveTransactions(_transactions);
    notifyListeners();
  }

  // --- Savings Goals CRUD ---
  Future<void> addGoal({
    required String title,
    required double targetIqd,
    double initialSavedIqd = 0,
    String note = '',
  }) async {
    _goals.add(
      SavingsGoal(
        id: _uuid.v4(),
        title: title.trim(),
        targetIqd: targetIqd,
        savedIqd: initialSavedIqd,
        note: note.trim(),
        createdAt: DateTime.now(),
      ),
    );
    await storage.saveGoals(_goals);
    notifyListeners();
  }

  Future<void> depositToGoal(String goalId, double amountIqd) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx == -1 || amountIqd <= 0) return;
    final g = _goals[idx];
    await addTransaction(
      title: 'إيداع ادخار',
      subtitle: g.title,
      amountIqd: amountIqd,
      type: TransactionType.saving,
      category: TransactionCategory.savings,
      goalId: goalId,
    );
  }

  Future<void> deleteGoal(String goalId) async {
    _goals.removeWhere((g) => g.id == goalId);
    await storage.saveGoals(_goals);
    notifyListeners();
  }

  Future<void> recordMonthlySalary() async {
    final now = DateTime.now();
    await addTransaction(
      title: 'راتب شهري',
      subtitle: AppDateUtils.monthYearLabel(now),
      amountIqd: _settings.monthlySalaryIqd,
      type: TransactionType.income,
      category: TransactionCategory.salary,
      date: now,
    );
    final autoSave = autoSaveTargetThisMonth;
    if (autoSave > 0 && _goals.isNotEmpty) {
      await depositToGoal(_goals.first.id, autoSave);
    }
  }

  // --- Simple Alarm Clock CRUD ---
  Future<void> addAlarm({
    required int hour,
    required int minute,
    String label = 'منبه',
    Set<int> repeatWeekdays = const {},
    bool soundEnabled = true,
    bool vibrateEnabled = true,
    int snoozeMinutes = 10,
    bool skipDaysOff = false,
  }) async {
    final alarm = SimpleAlarm(
      id: _uuid.v4(),
      hour: hour,
      minute: minute,
      label: label.trim().isEmpty ? 'منبه' : label.trim(),
      enabled: true,
      repeatWeekdays: repeatWeekdays,
      soundEnabled: soundEnabled,
      vibrateEnabled: vibrateEnabled,
      snoozeMinutes: snoozeMinutes,
      skipDaysOff: skipDaysOff,
    );
    _alarms.add(alarm);
    await storage.saveAlarms(_alarms);
    _recomputeNextAlarm();
    notifyListeners();
    await alarmService.requestPermissions();
    _notificationsEnabled = await alarmService.areNotificationsEnabled();
    await _syncAlarms();
    notifyListeners();
  }

  Future<void> updateAlarm(SimpleAlarm updated) async {
    final idx = _alarms.indexWhere((a) => a.id == updated.id);
    if (idx == -1) return;
    _alarms[idx] = updated;
    await storage.saveAlarms(_alarms);
    _recomputeNextAlarm();
    notifyListeners();
    if (updated.enabled) {
      await alarmService.requestPermissions();
      _notificationsEnabled = await alarmService.areNotificationsEnabled();
    }
    await _syncAlarms();
    notifyListeners();
  }

  Future<void> toggleAlarm(String id, bool enabled) async {
    final idx = _alarms.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    await updateAlarm(_alarms[idx].copyWith(enabled: enabled));
  }

  Future<void> deleteAlarm(String id) async {
    _alarms.removeWhere((a) => a.id == id);
    await storage.saveAlarms(_alarms);
    _recomputeNextAlarm();
    notifyListeners();
    await _syncAlarms();
  }

  Future<void> requestAlarmPermissions() async {
    await alarmService.requestPermissions();
    _notificationsEnabled = await alarmService.areNotificationsEnabled();
    notifyListeners();
    await _syncAlarms();
  }

  // --- Schedule & Optional Shift Reminder ---
  ResolvedShift get todayShift =>
      _settings.scheduleConfig.resolveDay(DateTime.now());

  ResolvedShift shiftForDay(DateTime day) =>
      _settings.scheduleConfig.resolveDay(day);

  Future<void> toggleWorkingWeekday(int weekday) async {
    final days = Set<int>.from(_settings.scheduleConfig.workingWeekdays);
    if (days.contains(weekday)) {
      days.remove(weekday);
    } else {
      days.add(weekday);
    }
    await _updateSchedule(
      _settings.scheduleConfig.copyWith(workingWeekdays: days),
    );
  }

  Future<void> setDefaultShiftHours(int startMinutes, int endMinutes) async {
    await _updateSchedule(
      _settings.scheduleConfig.copyWith(
        defaultStartMinutes: startMinutes,
        defaultEndMinutes: endMinutes,
      ),
    );
  }

  Future<void> setDayOverride({
    required DateTime day,
    required ShiftType type,
    required int startMinutes,
    required int endMinutes,
    String note = '',
  }) async {
    final key = AppDateUtils.dateKey(day);
    final nextOverrides =
        Map<String, ShiftOverride>.from(_settings.scheduleConfig.overrides);
    nextOverrides[key] = ShiftOverride(
      dateKey: key,
      type: type,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      note: note.trim(),
    );
    await _updateSchedule(
      _settings.scheduleConfig.copyWith(overrides: nextOverrides),
    );
  }

  Future<void> clearDayOverride(DateTime day) async {
    final key = AppDateUtils.dateKey(day);
    final nextOverrides =
        Map<String, ShiftOverride>.from(_settings.scheduleConfig.overrides);
    nextOverrides.remove(key);
    await _updateSchedule(
      _settings.scheduleConfig.copyWith(overrides: nextOverrides),
    );
  }

  Future<void> _updateSchedule(WorkScheduleConfig config) async {
    _settings = _settings.copyWith(scheduleConfig: config);
    _recomputeNextAlarm();
    await storage.saveSettings(_settings);
    notifyListeners();
    await _syncAlarms();
  }

  Future<void> updateAlarmConfig(WorkAlarmConfig config) async {
    _settings = _settings.copyWith(alarmConfig: config);
    await storage.saveSettings(_settings);
    notifyListeners();
    if (config.enabled) {
      await alarmService.requestPermissions();
    }
    await _syncAlarms();
  }

  Future<bool> testAlarmNow() async {
    await alarmService.requestPermissions();
    _notificationsEnabled = await alarmService.areNotificationsEnabled();
    notifyListeners();
    return alarmService.showTestAlarm();
  }

  Future<void> _syncAlarms() async {
    await alarmService.syncAllAlarms(
      alarms: _alarms,
      schedule: _settings.scheduleConfig,
      shiftReminder: _settings.alarmConfig,
    );
  }

  void _recomputeNextAlarm() {
    _nextAlarm = AlarmService.computeNextAlarm(
      _alarms,
      schedule: _settings.scheduleConfig,
    );
  }

  // --- Voice Notes ---
  Future<void> addVoiceNote({
    required String title,
    required String filePath,
    required int durationSeconds,
    String tag = 'ملاحظة عامة',
  }) async {
    _voiceNotes.add(
      VoiceNote(
        id: _uuid.v4(),
        title: title.trim().isEmpty
            ? 'ملاحظة صوتية ${AppDateUtils.shortDateLabel(DateTime.now())}'
            : title.trim(),
        filePath: filePath,
        durationSeconds: durationSeconds,
        createdAt: DateTime.now(),
        tag: tag,
      ),
    );
    await storage.saveVoiceNotes(_voiceNotes);
    notifyListeners();
  }

  Future<void> deleteVoiceNote(String id) async {
    final idx = _voiceNotes.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    final note = _voiceNotes.removeAt(idx);
    await voiceService.deleteFile(note.filePath);
    await storage.saveVoiceNotes(_voiceNotes);
    notifyListeners();
  }

  // --- Settings & Data Management ---
  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    _recomputeNextAlarm();
    await storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    await updateSettings(_settings.copyWith(isDarkMode: !_settings.isDarkMode));
  }

  String exportJsonBackup() {
    final snap = MasroofiSnapshot(
      settings: _settings,
      transactions: _transactions,
      goals: _goals,
      voiceNotes: _voiceNotes,
      alarms: _alarms,
      initialized: true,
    );
    return const JsonEncoder.withIndent('  ').convert(snap.toJson());
  }

  Future<void> resetWithDemoData() async {
    _seedSampleData(
      salaryOverride: _settings.monthlySalaryIqd > 0
          ? _settings.monthlySalaryIqd
          : 1250000,
    );
    await storage.saveTransactions(_transactions);
    await storage.saveGoals(_goals);
    notifyListeners();
  }

  Future<void> clearFinancialData() async {
    _transactions.clear();
    _goals.clear();
    await storage.clearAll();
    notifyListeners();
  }

  @override
  void dispose() {
    voiceService.dispose();
    super.dispose();
  }
}
