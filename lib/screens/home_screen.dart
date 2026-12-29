import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_date_utils.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';
import 'quick_add_sheet.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenVoiceNotes;
  final VoidCallback onOpenAlarmSettings;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
    required this.onOpenVoiceNotes,
    required this.onOpenAlarmSettings,
  });

  void _showSafeDailyBreakdown(BuildContext context, MasroofiController ctrl) {
    final c = context.mc;
    final now = DateTime.now();
    final totalMonthDays = AppDateUtils.daysInMonth(now);
    final safeMonthly = ctrl.safeDailySpend;
    final spentToday = ctrl.todayExpenses;
    final ratio =
        safeMonthly <= 0 ? 0.0 : (spentToday / safeMonthly).clamp(0.0, 1.0);
    final over = safeMonthly > 0 && spentToday > safeMonthly;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'تفاصيل المصروف اليومي الشهري الآمن',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            LuxuryCard(
              goldBorder: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _BreakdownRow(
                    label: 'الميزانية الشهرية القابلة للصرف',
                    value: ctrl.formatMoney(ctrl.monthlySpendableBudget),
                    valueColor: c.textPrimary,
                  ),
                  const SizedBox(height: 8),
                  _BreakdownRow(
                    label: 'مقسومة على أيام الشهر الكاملة',
                    value: '$totalMonthDays يوم',
                    valueColor: c.textMuted,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(color: c.border),
                  ),
                  _BreakdownRow(
                    label: 'المعدل اليومي الشهري الآمن',
                    value: '${ctrl.formatMoney(safeMonthly)} / يوم',
                    valueColor: c.gold,
                    bold: true,
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      backgroundColor: c.surfaceSubtle,
                      valueColor: AlwaysStoppedAnimation(
                        over ? c.expense : c.income,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'صرف اليوم: ${ctrl.formatMoney(spentToday)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: over ? c.expense : c.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        over
                            ? 'تجاوزت حد اليوم بـ ${ctrl.formatMoney(spentToday - safeMonthly)}'
                            : 'متبقي لليوم: ${ctrl.formatMoney(safeMonthly - spentToday)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: over ? c.expense : c.income,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LuxuryCard(
              padding: const EdgeInsets.all(14),
              child: _BreakdownRow(
                label:
                    'المتاح يومياً حتى الراتب القادم (${ctrl.daysUntilPayday} يوم)',
                value: ctrl.formatMoney(ctrl.safeDailySpendUntilPayday),
                valueColor: c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final now = DateTime.now();
    final shift = ctrl.todayShift;
    final shiftProgress = shift.progressAt(now);
    final goal = ctrl.primaryGoal;
    final recent = ctrl.transactions.take(5).toList();
    final nextAlarm = ctrl.nextAlarm;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 118),
          children: [
            // --- Top Header ---
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.surfaceElevated,
                          border: Border.all(color: c.borderGold, width: 1.5),
                        ),
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: c.gold,
                          size: 25,
                        ),
                      ),
                      Positioned(
                        bottom: 1,
                        left: 1,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.goldBright,
                            border: Border.all(color: c.background, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مرحباً، ${ctrl.displayUserName}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        'مصروفي',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: c.gold,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                _HeaderIconButton(
                  icon: Icons.mic_none_rounded,
                  tooltip: 'الملاحظات الصوتية',
                  onTap: onOpenVoiceNotes,
                ),
                const SizedBox(width: 4),
                _HeaderIconButton(
                  icon: Icons.alarm_rounded,
                  tooltip: 'المنبه',
                  badgeDot: nextAlarm != null,
                  onTap: onOpenAlarmSettings,
                ),
                const SizedBox(width: 4),
                _HeaderIconButton(
                  icon: ctrl.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  tooltip: 'تبديل المظهر',
                  onTap: () => ctrl.toggleDarkMode(),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // --- Hero Balance Card ---
            LuxuryCard(
              goldBorder: true,
              heroGlow: true,
              borderRadius: 26,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Column(
                children: [
                  Text(
                    'إجمالي الرصيد المتاح',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: c.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          ctrl.formatMoneyNumber(ctrl.availableBalance),
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          ctrl.currency.symbol,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: c.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Tappable TRUE monthly safe daily spend pill
                  InkWell(
                    onTap: () => _showSafeDailyBreakdown(context, ctrl),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: c.borderGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'اليومي الشهري الآمن: ${ctrl.formatMoney(ctrl.safeDailySpend)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: c.isDark ? c.goldBright : c.goldDark,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: c.isDark ? c.goldBright : c.goldDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  HeroBalanceChart(values: ctrl.heroChartSeries, height: 102),
                  const SizedBox(height: 12),
                  Divider(color: c.border.withValues(alpha: 0.7)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          label: 'الادخار',
                          value: ctrl.formatMoney(ctrl.thisMonthSaved),
                          color: c.gold,
                        ),
                      ),
                      Container(width: 1, height: 32, color: c.border),
                      Expanded(
                        child: _HeroStat(
                          label: 'المصروفات',
                          value: ctrl.thisMonthExpenses > 0
                              ? ctrl.formatMoney(-ctrl.thisMonthExpenses)
                              : ctrl.formatMoney(0),
                          color: c.expense,
                        ),
                      ),
                      Container(width: 1, height: 32, color: c.border),
                      Expanded(
                        child: _HeroStat(
                          label: 'الدخل',
                          value: ctrl.formatMoney(ctrl.thisMonthIncome),
                          color: c.income,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // --- Middle Two Cards ---
            Row(
              children: [
                Expanded(
                  child: LuxuryCard(
                    onTap: () => onNavigateTab(3),
                    padding: const EdgeInsets.all(15),
                    child: SizedBox(
                      height: 158,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'جدول العمل',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: c.dutyBg,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  shift.type.icon,
                                  color: shift.isWorking ? c.duty : c.textMuted,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: shift.isWorking ? shiftProgress : 0,
                              minHeight: 6,
                              backgroundColor: c.surfaceSubtle,
                              valueColor: AlwaysStoppedAnimation(c.gold),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            shift.rangeLabel,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            shift.statusTextAt(now),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: c.textMuted),
                          ),
                          if (nextAlarm != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.alarm_rounded,
                                    size: 12, color: c.gold),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'المنبه: ${AppDateUtils.formatTime12h(nextAlarm.alarm.hour, nextAlarm.alarm.minute)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LuxuryCard(
                    onTap: () => onNavigateTab(2),
                    padding: const EdgeInsets.all(15),
                    child: SizedBox(
                      height: 158,
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'هدف الادخار',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          CircularGoldProgress(
                            progress: goal?.progress ?? 0,
                            size: 68,
                            strokeWidth: 7,
                            center: Text(
                              '${((goal?.progress ?? 0) * 100).round()}%',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            goal?.title ?? 'أضف أول هدف',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          if (goal != null)
                            Text(
                              '${ctrl.formatMoneyNumber(goal.savedIqd)} / ${ctrl.formatMoneyNumber(goal.targetIqd)} ${ctrl.currency.symbol}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  TextStyle(fontSize: 10.5, color: c.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // --- Recent Transactions ---
            LuxuryCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  SectionHeader(
                    title: 'العمليات الأخيرة',
                    actionLabel: 'عرض الكل',
                    onAction: () => onNavigateTab(1),
                  ),
                  const SizedBox(height: 8),
                  if (recent.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'لا توجد عمليات بعد — اضغط على زر + لإضافة أول مصروف أو دخل.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textMuted, fontSize: 13),
                      ),
                    )
                  else
                    for (var i = 0; i < recent.length; i++) ...[
                      _RecentTransactionRow(
                        tx: recent[i],
                        amountText: ctrl.formatMoney(
                          recent[i].type == TransactionType.income
                              ? recent[i].amountIqd
                              : -recent[i].amountIqd,
                          showSign: true,
                        ),
                        onTap: () => QuickAddSheet.show(
                          context,
                          existing: recent[i],
                        ),
                      ),
                      if (i < recent.length - 1)
                        Divider(color: c.border.withValues(alpha: 0.65)),
                    ],
                ],
              ),
            ),

            if (ctrl.voiceNotes.isNotEmpty) ...[
              const SizedBox(height: 14),
              LuxuryCard(
                onTap: onOpenVoiceNotes,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(Icons.mic_rounded, color: c.gold),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الملاحظات الصوتية (${ctrl.voiceNotes.length})',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            'آخر ملاحظة: ${ctrl.voiceNotes.first.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left_rounded, color: c.gold),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool bold;

  const _BreakdownRow({
    required this.label,
    required this.value,
    required this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13.5 : 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: context.mc.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 15 : 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool badgeDot;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: c.surface,
        side: BorderSide(color: c.border),
        shape: const CircleBorder(),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, color: c.textPrimary, size: 21),
          if (badgeDot)
            Positioned(
              top: -1,
              right: -1,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: c.goldBright,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: c.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentTransactionRow extends StatelessWidget {
  final TransactionModel tx;
  final String amountText;
  final VoidCallback onTap;

  const _RecentTransactionRow({
    required this.tx,
    required this.amountText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final amountColor = tx.type == TransactionType.income
        ? c.income
        : tx.type == TransactionType.saving
            ? c.gold
            : c.expense;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
        child: Row(
          children: [
            CategoryIconBadge(category: tx.category, type: tx.type, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tx.subtitle.isNotEmpty
                        ? tx.subtitle
                        : AppDateUtils.relativeDayLabel(tx.date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: c.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              amountText,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
