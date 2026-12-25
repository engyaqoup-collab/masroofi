import 'package:flutter_test/flutter_test.dart';
import 'package:masroofi/controllers/masroofi_controller.dart';
import 'package:masroofi/core/utils/app_date_utils.dart';
import 'package:masroofi/core/utils/currency_formatter.dart';
import 'package:masroofi/main.dart';
import 'package:masroofi/models/models.dart';
import 'package:masroofi/services/alarm_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CurrencyFormatter', () {
    test('formats IQD with comma separators and symbol', () {
      expect(
        CurrencyFormatter.format(750000, AppCurrency.iqd),
        '750,000 د.ع',
      );
      expect(
        CurrencyFormatter.format(-120000, AppCurrency.iqd, showSign: true),
        '-120,000 د.ع',
      );
      expect(
        CurrencyFormatter.format(350000, AppCurrency.iqd, showSign: true),
        '+350,000 د.ع',
      );
    });

    test('converts between IQD and USD accurately', () {
      final usd = CurrencyFormatter.convertFromIqd(
        150000,
        AppCurrency.usd,
        usdToIqdRate: 1500,
      );
      expect(usd, closeTo(100.0, 0.001));
      final backToIqd = CurrencyFormatter.convertToIqd(
        usd,
        AppCurrency.usd,
        usdToIqdRate: 1500,
      );
      expect(backToIqd, closeTo(150000.0, 0.01));
    });

    test('parses Arabic-Indic digits and commas', () {
      expect(CurrencyFormatter.parseInput('٢٥,٠٠٠'), 25000);
      expect(CurrencyFormatter.parseInput('1,250,000'), 1250000);
      expect(CurrencyFormatter.parseInput('invalid'), isNull);
    });
  });

  group('WorkSchedule & AlarmService', () {
    test('resolves Iraqi working week and honors overrides', () {
      final friday = DateTime(2026, 12, 25); // Friday
      final sunday = DateTime(2026, 12, 27); // Sunday
      final cfg = WorkScheduleConfig(
        workingWeekdays: const {7, 1, 2, 3, 4},
        defaultStartMinutes: 480,
        defaultEndMinutes: 960,
        overrides: {
          AppDateUtils.dateKey(friday): ShiftOverride(
            dateKey: AppDateUtils.dateKey(friday),
            type: ShiftType.duty,
            startMinutes: 1200, // 20:00
            endMinutes: 480, // 08:00 next day
            note: 'خفارة ليلية',
          ),
          AppDateUtils.dateKey(sunday): ShiftOverride(
            dateKey: AppDateUtils.dateKey(sunday),
            type: ShiftType.leave,
            startMinutes: 480,
            endMinutes: 960,
          ),
        },
      );

      final friShift = cfg.resolveDay(friday);
      expect(friShift.isWorking, isTrue);
      expect(friShift.type, ShiftType.duty);
      expect(friShift.endDateTime.isAfter(friShift.startDateTime), isTrue);

      final sunShift = cfg.resolveDay(sunday);
      expect(sunShift.isWorking, isFalse);
      expect(sunShift.type, ShiftType.leave);
    });

    test('computes next start alarm skipping non-working days', () {
      const cfg = WorkScheduleConfig(
        workingWeekdays: {7, 1, 2, 3, 4},
        defaultStartMinutes: 480, // 08:00
      );
      const alarm = WorkAlarmConfig(enabled: true, leadMinutes: 30);
      // Friday 10:00 -> Saturday is off -> Sunday 07:30
      final next = AlarmService.computeNextStartAlarm(
        cfg,
        alarm,
        from: DateTime(2026, 12, 25, 10, 0),
      );
      expect(next, DateTime(2026, 12, 27, 7, 30));

      final disabledNext = AlarmService.computeNextStartAlarm(
        cfg,
        alarm.copyWith(enabled: false),
        from: DateTime(2026, 12, 25, 10, 0),
      );
      expect(disabledNext, isNull);
    });
  });

  group('MasroofiController', () {
    test('tracks balance, goals, salary auto-save, and theme toggle', () async {
      final ctrl = MasroofiController();
      await ctrl.load(seedIfEmpty: false);

      expect(ctrl.isDarkMode, isFalse);
      await ctrl.toggleDarkMode();
      expect(ctrl.isDarkMode, isTrue);

      await ctrl.updateSettings(
        ctrl.settings.copyWith(
          monthlySalaryIqd: 1000000,
          autoSavePercent: 20,
        ),
      );
      expect(ctrl.autoSaveTargetThisMonth, 200000);

      await ctrl.addGoal(title: 'طوارئ', targetIqd: 500000);
      await ctrl.recordMonthlySalary();

      expect(ctrl.thisMonthIncome, 1000000);
      expect(ctrl.thisMonthSaved, 200000);
      expect(ctrl.totalGoalsSaved, 200000);
      expect(ctrl.availableBalance, 800000);

      await ctrl.addTransaction(
        title: 'قهوة',
        amountIqd: 5000,
        type: TransactionType.expense,
        category: TransactionCategory.food,
      );
      expect(ctrl.availableBalance, 795000);

      final backup = ctrl.exportJsonBackup();
      expect(backup.contains('طوارئ'), isTrue);
      expect(backup.contains('قهوة'), isTrue);
    });
  });

  testWidgets('MasroofiApp renders all tabs cleanly in Light & Dark RTL',
      (WidgetTester tester) async {
    final ctrl = MasroofiController();
    await ctrl.load(seedIfEmpty: true);

    await tester.pumpWidget(MasroofiApp(controller: ctrl, showSplash: false));
    await tester.pumpAndSettle();

    // Home screen visible
    expect(find.text('مصروفي'), findsWidgets);
    expect(find.text('إجمالي الرصيد المتاح'), findsOneWidget);

    // Navigate to Reports
    await tester.tap(find.text('التقارير'));
    await tester.pumpAndSettle();
    expect(find.text('التقارير والمصاريف'), findsOneWidget);

    // Navigate to Savings
    await tester.tap(find.text('الادخار'));
    await tester.pumpAndSettle();
    expect(find.text('الادخار والراتب'), findsOneWidget);

    // Navigate to Work tab & switch sub-tabs
    await tester.tap(find.text('دوامي'));
    await tester.pumpAndSettle();
    expect(find.text('دوامي وملاحظاتي'), findsOneWidget);

    await tester.tap(find.text('المنبه'));
    await tester.pumpAndSettle();
    expect(find.text('وقت التنبيه قبل بداية الدوام'), findsOneWidget);

    await tester.tap(find.text('الصوت'));
    await tester.pumpAndSettle();
    expect(find.text('اضغط على الميكروفون لبدء تسجيل ملاحظة'), findsOneWidget);

    // Switch to Obsidian Gold Dark Mode
    await ctrl.toggleDarkMode();
    await tester.pumpAndSettle();
    expect(ctrl.isDarkMode, isTrue);

    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('جدول العمل'), findsOneWidget);
  });
}
