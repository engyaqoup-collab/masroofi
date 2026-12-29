import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
      expect(CurrencyFormatter.format(750000, AppCurrency.iqd), '750,000 د.ع');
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

  group('SimpleAlarm & Schedule', () {
    test('one-shot alarm rolls to next day when time has passed', () {
      const alarm = SimpleAlarm(
        id: 'a1',
        hour: 7,
        minute: 0,
        label: 'صباح',
        enabled: true,
      );
      final next = alarm.nextFireTime(from: DateTime(2026, 12, 29, 8, 30));
      expect(next, DateTime(2026, 12, 30, 7, 0));
    });

    test('repeating alarm skips leave/off days when skipDaysOff is enabled', () {
      const alarm = SimpleAlarm(
        id: 'a2',
        hour: 7,
        minute: 0,
        repeatWeekdays: {1, 2, 3, 4, 5, 6, 7},
        skipDaysOff: true,
      );
      final fri = DateTime(2026, 12, 25);
      final schedule = WorkScheduleConfig(
        workingWeekdays: const {7, 1, 2, 3, 4},
        overrides: {
          AppDateUtils.dateKey(DateTime(2026, 12, 27)): ShiftOverride(
            dateKey: AppDateUtils.dateKey(DateTime(2026, 12, 27)),
            type: ShiftType.leave,
            startMinutes: 480,
            endMinutes: 960,
          ),
        },
      );
      // From Fri 10:00 -> Sat (off) -> Sun (leave) -> Mon 07:00
      final next = alarm.nextFireTime(
        from: DateTime(fri.year, fri.month, fri.day, 10, 0),
        schedule: schedule,
      );
      expect(next, DateTime(2026, 12, 28, 7, 0));
    });

    test('AlarmService picks the soonest enabled alarm', () {
      final list = [
        const SimpleAlarm(id: '1', hour: 9, minute: 0, label: 'متأخر'),
        const SimpleAlarm(
          id: '2',
          hour: 6,
          minute: 30,
          label: 'مبكر',
          enabled: false,
        ),
        const SimpleAlarm(id: '3', hour: 7, minute: 15, label: 'الأقرب'),
      ];
      final res = AlarmService.computeNextAlarm(
        list,
        from: DateTime(2026, 12, 29, 5, 0),
      );
      expect(res?.alarm.id, '3');
      expect(res?.at, DateTime(2026, 12, 29, 7, 15));
    });
  });

  group('Monthly Safe Spend & Onboarding', () {
    test('does not hardcode Ahmad and completes onboarding cleanly', () async {
      final ctrl = MasroofiController();
      await ctrl.load(seedIfEmpty: false);

      expect(ctrl.settings.userName, isEmpty);
      expect(ctrl.hasCompletedOnboarding, isFalse);

      await ctrl.completeOnboarding(
        userName: 'يعقوب',
        currency: AppCurrency.iqd,
        monthlySalaryIqd: 1500000,
        salaryDay: 1,
        isDarkMode: true,
        loadDemoData: false,
      );

      expect(ctrl.hasCompletedOnboarding, isTrue);
      expect(ctrl.displayUserName, 'يعقوب');
      expect(ctrl.isDarkMode, isTrue);
      expect(ctrl.thisMonthIncome, 1500000);
    });

    test('safeDailySpend divides by FULL month days, not remaining days',
        () async {
      final ctrl = MasroofiController();
      await ctrl.load(seedIfEmpty: false);
      await ctrl.updateSettings(
        ctrl.settings.copyWith(
          monthlySalaryIqd: 930000,
          autoSavePercent: 0,
        ),
      );
      final totalDays = AppDateUtils.daysInMonth(DateTime.now());
      expect(ctrl.safeDailySpend, closeTo(930000 / totalDays, 0.01));
    });

    test('generates smart monthly insights and report summary', () async {
      final ctrl = MasroofiController();
      await ctrl.load(seedIfEmpty: true);
      final now = DateTime.now();
      final insights = ctrl.generateMonthInsights(now);
      expect(insights, isNotEmpty);
      final report = ctrl.generateMonthlyReportText(now);
      expect(report, contains('تقرير مصروفي'));
    });
  });

  testWidgets('Onboarding shows intro slides then opens MainShell cleanly',
      (WidgetTester tester) async {
    final ctrl = MasroofiController();
    await ctrl.load(seedIfEmpty: false);

    await tester.pumpWidget(MasroofiApp(controller: ctrl, showSplash: false));
    await tester.pumpAndSettle();

    // First-time user sees onboarding walkthrough (no hardcoded "أحمد")
    expect(find.text('مصروفي'), findsWidgets);
    expect(find.textContaining('أحمد'), findsNothing);
    expect(find.text('التالي'), findsOneWidget);

    // Skip to setup slide, enter user's own name, start app
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'يعقوب');
    await tester.tap(find.text('ابدأ استخدام مصروفي'));
    await tester.pumpAndSettle();

    // Personalized greeting on Home
    expect(find.text('مرحباً، يعقوب'), findsOneWidget);
    expect(find.text('إجمالي الرصيد المتاح'), findsOneWidget);

    // Reports tab
    await tester.tap(find.text('التقارير'));
    await tester.pumpAndSettle();
    expect(find.text('التقارير والتحليلات'), findsOneWidget);
    expect(find.text('تحليلات ذكية لشهرك'), findsOneWidget);

    // Work -> Simple Alarm Clock tab
    await tester.tap(find.text('دوامي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المنبه'));
    await tester.pumpAndSettle();
    expect(find.text('منبّه جديد'), findsOneWidget);
  });
}
