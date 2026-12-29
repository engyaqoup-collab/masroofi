import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_date_utils.dart';
import '../core/utils/currency_formatter.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';
import 'quick_add_sheet.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _searchCtrl = TextEditingController();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  TransactionType? _filterType;
  TransactionCategory? _filterCategory;
  bool _monthlyBarsMode = true; // true = 4 weeks in month, false = last 7 days
  int _touchedPieIndex = -1;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
      _touchedPieIndex = -1;
      _filterCategory = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();

    final monthTx = ctrl.transactionsForMonth(_selectedMonth);
    final totalInc = ctrl.incomeForMonth(_selectedMonth);
    final totalExp = ctrl.expensesForMonth(_selectedMonth);
    final totalSav = ctrl.savedForMonth(_selectedMonth);
    final net = totalInc - totalExp - totalSav;
    final savingsRate = (ctrl.savingsRateForMonth(_selectedMonth) * 100).round();
    final actualDailyAvg = ctrl.actualDailyAvgForMonth(_selectedMonth);
    final safeDaily = ctrl.safeDailySpend;
    final breakdown = ctrl.categoryExpensesForMonth(_selectedMonth);
    final counts = ctrl.categoryCountsForMonth(_selectedMonth);
    final topCategory = breakdown.isEmpty ? null : breakdown.entries.first;
    final insights = ctrl.generateMonthInsights(_selectedMonth);

    final monthlyBuckets = ctrl.weeklyBucketsForMonth(_selectedMonth);
    final last7 = ctrl.last7DaysSummary();

    final filtered = monthTx.where((t) {
      if (_filterType != null && t.type != _filterType) return false;
      if (_filterCategory != null && t.category != _filterCategory) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return t.title.toLowerCase().contains(q) ||
            t.subtitle.toLowerCase().contains(q) ||
            t.category.label.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    // Group transactions by day
    final grouped = <DateTime, List<TransactionModel>>{};
    for (final tx in filtered) {
      final d = AppDateUtils.dateOnly(tx.date);
      grouped.putIfAbsent(d, () => []).add(tx);
    }
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 118),
          children: [
            // --- Executive Header with Month Navigator + Share ---
            Row(
              children: [
                Expanded(
                  child: Text(
                    'التقارير والتحليلات',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'مشاركة التقرير الشهري',
                  onPressed: () {
                    SharePlus.instance.share(
                      ShareParams(
                        text: ctrl.generateMonthlyReportText(_selectedMonth),
                        subject:
                            'تقرير مصروفي - ${AppDateUtils.monthYearLabel(_selectedMonth)}',
                      ),
                    );
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: c.goldSoft,
                    foregroundColor: c.gold,
                  ),
                  icon: const Icon(Icons.ios_share_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Month switcher pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => _shiftMonth(-1),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          AppDateUtils.monthYearLabel(_selectedMonth),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          'الصافي: ${ctrl.formatMoney(net, showSign: true)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: net >= 0 ? c.income : c.expense,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _shiftMonth(1),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // --- 3 Executive KPI Cards ---
            Row(
              children: [
                Expanded(
                  child: _KpiTile(
                    label: 'نسبة الادخار',
                    value: '$savingsRate%',
                    subtitle: savingsRate >= 20
                        ? 'ممتاز'
                        : savingsRate >= 10
                            ? 'جيد'
                            : 'تحتاج رفع',
                    accent: savingsRate >= 20
                        ? c.income
                        : savingsRate >= 10
                            ? c.gold
                            : c.expense,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KpiTile(
                    label: 'الصرف اليومي',
                    value: ctrl.formatMoneyNumber(actualDailyAvg),
                    subtitle: safeDaily > 0
                        ? (actualDailyAvg <= safeDaily
                            ? 'ضمن الحد ✓'
                            : 'فوق الحد!')
                        : ctrl.currency.symbol,
                    accent: safeDaily > 0 && actualDailyAvg > safeDaily
                        ? c.expense
                        : c.gold,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KpiTile(
                    label: 'أعلى تصنيف',
                    value: topCategory == null
                        ? '—'
                        : '${((topCategory.value / (totalExp <= 0 ? 1 : totalExp)) * 100).round()}%',
                    subtitle: topCategory?.key.label ?? 'لا يوجد',
                    accent: topCategory?.key.color ?? c.textMuted,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // --- Smart Financial Insights Card ---
            LuxuryCard(
              goldBorder: true,
              heroGlow: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: c.gold, size: 19),
                      const SizedBox(width: 6),
                      Text(
                        'تحليلات ذكية لشهرك',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...insights.map(
                    (line) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(top: 7, left: 8),
                            decoration: BoxDecoration(
                              color: c.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // --- Interactive Comparison Chart (Monthly Weeks / Last 7 Days) ---
            LuxuryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'حركة الدخل والمصروف',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: c.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MiniToggle(
                              label: 'شهري',
                              selected: _monthlyBarsMode,
                              onTap: () =>
                                  setState(() => _monthlyBarsMode = true),
                            ),
                            _MiniToggle(
                              label: '7 أيام',
                              selected: !_monthlyBarsMode,
                              onTap: () =>
                                  setState(() => _monthlyBarsMode = false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 185,
                    child: _buildBarChart(
                      context,
                      ctrl,
                      _monthlyBarsMode
                          ? monthlyBuckets
                              .map((b) => (
                                    label: b.label,
                                    income: b.income,
                                    expense: b.expense,
                                  ))
                              .toList()
                          : last7
                              .map((d) => (
                                    label:
                                        AppDateUtils.weekdayShort(d.day.weekday),
                                    income: d.income,
                                    expense: d.expense,
                                  ))
                              .toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendDot(color: c.income, label: 'الدخل'),
                      const SizedBox(width: 20),
                      _LegendDot(color: c.gold, label: 'المصروف'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // --- Interactive Donut + Ranked Category Progress Bars ---
            LuxuryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'توزيع المصاريف حسب التصنيف',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      if (_filterCategory != null)
                        TextButton(
                          onPressed: () =>
                              setState(() => _filterCategory = null),
                          child: const Text('إلغاء الفلتر'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (breakdown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'لا توجد مصاريف مسجلة في هذا الشهر',
                          style: TextStyle(color: c.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: 170,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              sectionsSpace: 3,
                              centerSpaceRadius: 54,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (!event.isInterestedForInteractions ||
                                      response?.touchedSection == null) {
                                    return;
                                  }
                                  final idx = response!
                                      .touchedSection!.touchedSectionIndex;
                                  setState(() {
                                    _touchedPieIndex =
                                        _touchedPieIndex == idx ? -1 : idx;
                                  });
                                },
                              ),
                              sections: List.generate(breakdown.length, (i) {
                                final e = breakdown.entries.elementAt(i);
                                final active = _touchedPieIndex == i ||
                                    _filterCategory == e.key;
                                return PieChartSectionData(
                                  value: e.value,
                                  color: e.key.color,
                                  radius: active ? 28 : 21,
                                  showTitle: false,
                                );
                              }),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _touchedPieIndex >= 0 &&
                                        _touchedPieIndex < breakdown.length
                                    ? breakdown.entries
                                        .elementAt(_touchedPieIndex)
                                        .key
                                        .label
                                    : 'إجمالي الصرف',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.textMuted,
                                ),
                              ),
                              Text(
                                _touchedPieIndex >= 0 &&
                                        _touchedPieIndex < breakdown.length
                                    ? ctrl.formatMoneyNumber(
                                        breakdown.entries
                                            .elementAt(_touchedPieIndex)
                                            .value,
                                      )
                                    : ctrl.formatMoneyNumber(totalExp),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                ctrl.currency.symbol,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.gold,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...breakdown.entries.map((e) {
                      final pct =
                          totalExp <= 0 ? 0.0 : (e.value / totalExp).clamp(0, 1);
                      final selected = _filterCategory == e.key;
                      final txCount = counts[e.key] ?? 0;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() {
                          _filterCategory = selected ? null : e.key;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: selected
                                ? c.goldSoft.withValues(alpha: 0.65)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: selected
                                ? Border.all(color: c.borderGold)
                                : null,
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(e.key.icon,
                                      size: 18, color: e.key.color),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${e.key.label} ($txCount)',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    ctrl.formatMoney(e.value),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${(pct * 100).round()}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: e.key.color,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: pct.toDouble(),
                                  minHeight: 6,
                                  backgroundColor: c.surfaceSubtle,
                                  valueColor:
                                      AlwaysStoppedAnimation(e.key.color),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),
            SectionHeader(title: 'سجل العمليات (${filtered.length})'),
            const SizedBox(height: 8),

            // Search & Filter
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم أو التصنيف...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChipBtn(
                    label: 'الكل',
                    selected: _filterType == null,
                    onTap: () => setState(() => _filterType = null),
                  ),
                  const SizedBox(width: 8),
                  ...TransactionType.values.map(
                    (t) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterChipBtn(
                        label: t.label,
                        selected: _filterType == t,
                        onTap: () => setState(() => _filterType = t),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Grouped Daily Ledger
            if (sortedDays.isEmpty)
              EmptyStateCard(
                icon: Icons.receipt_long_rounded,
                title: 'لا توجد عمليات مطابقة',
                subtitle: 'جرّب تغيير الشهر أو البحث، أو أضف عملية من زر +.',
                actionLabel: 'إضافة عملية',
                onAction: () => QuickAddSheet.show(context),
              )
            else
              ...sortedDays.map((day) {
                final items = grouped[day]!;
                final dayNet = items.fold<double>(
                  0,
                  (sum, t) => sum +
                      (t.type == TransactionType.income
                          ? t.amountIqd
                          : -t.amountIqd),
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LuxuryCard(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              AppDateUtils.relativeDayLabel(day),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: c.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              ctrl.formatMoney(dayNet, showSign: true),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: dayNet >= 0 ? c.income : c.expense,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Divider(color: c.border.withValues(alpha: 0.7)),
                        for (var i = 0; i < items.length; i++) ...[
                          Dismissible(
                            key: ValueKey(items[i].id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 16),
                              decoration: BoxDecoration(
                                color: c.expenseBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.delete_outline_rounded,
                                  color: c.expense),
                            ),
                            onDismissed: (_) =>
                                ctrl.deleteTransaction(items[i].id),
                            child: InkWell(
                              onTap: () => QuickAddSheet.show(
                                context,
                                existing: items[i],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 2,
                                ),
                                child: Row(
                                  children: [
                                    CategoryIconBadge(
                                      category: items[i].category,
                                      type: items[i].type,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            items[i].title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            items[i].subtitle.isNotEmpty
                                                ? '${items[i].category.label} • ${items[i].subtitle}'
                                                : items[i].category.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: c.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      ctrl.formatMoney(
                                        items[i].type == TransactionType.income
                                            ? items[i].amountIqd
                                            : -items[i].amountIqd,
                                        showSign: true,
                                      ),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: items[i].type ==
                                                TransactionType.income
                                            ? c.income
                                            : items[i].type ==
                                                    TransactionType.saving
                                                ? c.gold
                                                : c.expense,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (i < items.length - 1)
                            Divider(color: c.border.withValues(alpha: 0.55)),
                        ],
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(
    BuildContext context,
    MasroofiController ctrl,
    List<({String label, double income, double expense})> data,
  ) {
    final c = context.mc;
    double maxVal = 0;
    for (final d in data) {
      if (d.income > maxVal) maxVal = d.income;
      if (d.expense > maxVal) maxVal = d.expense;
    }
    if (maxVal <= 0) maxVal = 100000;

    return BarChart(
      BarChartData(
        maxY: maxVal * 1.18,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) =>
                c.isDark ? c.surfaceElevated : const Color(0xFF1C1B18),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = rodIndex == 0 ? 'الدخل' : 'المصروف';
              return BarTooltipItem(
                '$label\n${ctrl.formatMoney(rod.toY)}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxVal / 3,
          getDrawingHorizontalLine: (_) => FlLine(
            color: c.border.withValues(alpha: 0.5),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: maxVal / 3,
              getTitlesWidget: (val, _) {
                if (val <= 0) return const SizedBox.shrink();
                return Text(
                  CurrencyFormatter.formatCompact(
                    val,
                    ctrl.currency,
                    usdToIqdRate: ctrl.usdToIqdRate,
                  ),
                  style: TextStyle(fontSize: 10, color: c.textMuted),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= data.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    data[idx].label,
                    style: TextStyle(
                      fontSize: 11,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(data.length, (i) {
          final item = data[i];
          return BarChartGroupData(
            x: i,
            barsSpace: 4,
            barRods: [
              BarChartRodData(
                toY: item.income,
                width: _monthlyBarsMode ? 14 : 9,
                color: c.income,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
              ),
              BarChartRodData(
                toY: item.expense,
                width: _monthlyBarsMode ? 14 : 9,
                color: c.gold,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return LuxuryCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      borderRadius: 18,
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: c.textMuted),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _MiniToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? c.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? (c.isDark ? const Color(0xFF1A160B) : Colors.white)
                : c.textMuted,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: context.mc.textSecondary),
        ),
      ],
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: selected
              ? (c.isDark ? const Color(0xFF1A160B) : Colors.white)
              : c.textPrimary,
        ),
      ),
      selectedColor: c.gold,
      backgroundColor: c.surface,
      side: BorderSide(color: selected ? c.gold : c.border),
      onSelected: (_) => onTap(),
    );
  }
}
