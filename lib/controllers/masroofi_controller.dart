import 'dart:convert';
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
  bool _isLoaded = false;
  DateTime? _nextAlarmAt;

  MasroofiController({
    StorageService? storage,
    AlarmService? alarmService,
    VoiceService? voiceService,
  })  : storage = storage ?? StorageService(),
        alarmService = alarmService ?? AlarmService(),
        voiceService = voiceService ?? VoiceService();

  // --- Getters ---
  bool get isLoaded => _isLoaded;
  AppSettings get settings => _settings;
  bool get isDarkMode => _settings.isDarkMode;
  AppCurrency get currency => _settings.currency;
  double get usdToIqdRate => _settings.usdToIqdRate;
  DateTime? get nextAlarmAt => _nextAlarmAt;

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

  // --- Formatting shortcut ---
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
  Future<void> load({bool seedIfEmpty = true}) async {
    final snap = await storage.load();
    _settings = snap.settings;
    _transactions = List<TransactionModel>.from(snap.transactions);
    _goals = List<SavingsGoal>.from(snap.goals);
    _voiceNotes = List<VoiceNote>.from(snap.voiceNotes);

    if (!snap.initialized && seedIfEmpty) {
      _seedSampleData();
      await storage.saveSettings(_settings);
      await storage.saveTransactions(_transactions);
      await storage.saveGoals(_goals);
    }

    _recomputeNextAlarm();
    _isLoaded = true;
    notifyListeners();

    // Sync real Android notifications asynchronously without blocking startup.
    alarmService.syncScheduleAlarms(
      _settings.scheduleConfig,
      _settings.alarmConfig,
    );
  }

  void _seedSampleData() {
    final now = DateTime.now();
    final emergencyId = _uuid.v4();
    final phoneId = _uuid.v4();

    _goals = [
      SavingsGoal(
        id: emergencyId,
        title: 'صندوق الطوارئ',
        targetIqd: 1000000,
        savedIqd: 650000,
        note: 'احتياطي 3 أشهر',
        createdAt: now.subtract(const Duration(days: 40)),
      ),
      SavingsGoal(
        id: phoneId,
        title: 'تحديث جهاز',
        targetIqd: 600000,
        savedIqd: 210000,
        note: 'موبايل جديد',
        createdAt: now.subtract(const Duration(days: 20)),
      ),
    ];

    _transactions = [
      TransactionModel(
        id: _uuid.v4(),
        title: 'راتب شهري',
        subtitle: 'الراتب الأساسي',
        amountIqd: 1250000,
        type: TransactionType.income,
        category: TransactionCategory.salary,
        date: DateTime(now.year, now.month, 1, 9, 0),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'تحويل تلقائي للادخار',
        subtitle: 'صندوق الطوارئ',
        amountIqd: 250000,
        type: TransactionType.saving,
        category: TransactionCategory.savings,
        date: DateTime(now.year, now.month, 1, 10, 0),
        goalId: emergencyId,
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'مسواك وسوبرماركت',
        subtitle: 'مشتريات البيت',
        amountIqd: 85000,
        type: TransactionType.expense,
        category: TransactionCategory.home,
        date: now.subtract(const Duration(days: 4, hours: 2)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'اشتراك إنترنت وكهرباء',
        subtitle: 'فواتير شهرية',
        amountIqd: 75000,
        type: TransactionType.expense,
        category: TransactionCategory.bills,
        date: now.subtract(const Duration(days: 3, hours: 4)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'مقهى ومطعم',
        subtitle: 'عشاء مع الأصدقاء',
        amountIqd: 25000,
        type: TransactionType.expense,
        category: TransactionCategory.food,
        date: now.subtract(const Duration(days: 1, hours: 5)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'مواصلات وتنقل',
        subtitle: 'وقود السيارة',
        amountIqd: 35000,
        type: TransactionType.expense,
        category: TransactionCategory.transport,
        date: now.subtract(const Duration(hours: 6)),
      ),
      TransactionModel(
        id: _uuid.v4(),
        title: 'عمل إضافي',
        subtitle: 'مشروع حر',
        amountIqd: 150000,
        type: TransactionType.income,
        category: TransactionCategory.extraIncome,
        date: now.subtract(const Duration(days: 2, hours: 3)),
      ),
    ];
  }

  // --- Computed financial metrics ---
  List<TransactionModel> transactionsForMonth(DateTime month) {
    return _transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList();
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

  /// Available spendable cash balance = all income - expenses - savings transfers.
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

  double get autoSaveTargetThisMonth =>
      (_settings.monthlySalaryIqd * (_settings.autoSavePercent / 100.0))
          .clamp(0.0, double.infinity);

  double get safeDailySpend {
    final remainingDays = AppDateUtils.daysRemainingInMonth(DateTime.now());
    final bal = availableBalance;
    if (bal <= 0) return 0;
    return bal / remainingDays;
  }

  SavingsGoal? get primaryGoal => _goals.isEmpty ? null : _goals.first;

  /// Smooth 6-point balance progression for the hero chart.
  List<double> get heroChartSeries {
    final now = DateTime.now();
    final monthTx = transactionsForMonth(now)
      ..sort((a, b) => a.date.compareTo(b.date));
    if (monthTx.isEmpty) {
      final base = _settings.monthlySalaryIqd * 0.4;
      return [base * 0.5, base * 0.65, base * 0.6, base * 0.8, base * 0.78, base];
    }

    var running = 0.0;
    final pts = <double>[];
    for (final tx in monthTx) {
      if (tx.type == TransactionType.income) {
        running += tx.amountIqd;
      } else if (tx.type == TransactionType.expense) {
        running -= tx.amountIqd;
      } else {
        // Keep savings visible positively in growth trend slightly below cash
        running -= tx.amountIqd * 0.2;
      }
      pts.add(running < 0 ? 0 : running);
    }

    if (pts.length == 1) {
      return [pts.first * 0.55, pts.first * 0.72, pts.first * 0.85, pts.first];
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

  /// Last 7 days expense totals (oldest -> newest).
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
        final nextSaved = (g.savedIqd - removed.amountIqd).clamp(0.0, double.infinity);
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

  // --- Schedule & Alarms ---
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
    await alarmService.syncScheduleAlarms(config, _settings.alarmConfig);
  }

  Future<void> updateAlarmConfig(WorkAlarmConfig config) async {
    _settings = _settings.copyWith(alarmConfig: config);
    _recomputeNextAlarm();
    await storage.saveSettings(_settings);
    notifyListeners();
    if (config.enabled) {
      await alarmService.requestPermissions();
    }
    await alarmService.syncScheduleAlarms(_settings.scheduleConfig, config);
  }

  Future<bool> testAlarmNow() async {
    await alarmService.requestPermissions();
    return alarmService.showTestAlarm(_settings.alarmConfig);
  }

  void _recomputeNextAlarm() {
    _nextAlarmAt = AlarmService.computeNextStartAlarm(
      _settings.scheduleConfig,
      _settings.alarmConfig,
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
      initialized: true,
    );
    return const JsonEncoder.withIndent('  ').convert(snap.toJson());
  }

  Future<void> resetWithDemoData() async {
    _seedSampleData();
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
