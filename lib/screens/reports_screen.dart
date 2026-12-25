import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_date_utils.dart';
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
  TransactionType? _filterType;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final now = DateTime.now();
    final breakdown = ctrl.categoryExpensesForMonth(now);
    final totalExp = ctrl.thisMonthExpenses;
    final weekSummary = ctrl.last7DaysSummary();

    final filtered = ctrl.transactions.where((t) {
      if (_filterType != null && t.type != _filterType) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return t.title.toLowerCase().contains(q) ||
            t.subtitle.toLowerCase().contains(q) ||
            t.category.label.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 118),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'التقارير والمصاريف',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        AppDateUtils.monthYearLabel(now),
                        style: TextStyle(fontSize: 13, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: c.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.borderGold.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    'الصافي: ${ctrl.formatMoney(ctrl.thisMonthIncome - ctrl.thisMonthExpenses)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.isDark ? c.goldBright : c.goldDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- Monthly Expense Donut Chart ---
            LuxuryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'توزيع مصاريف الشهر',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (breakdown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'لا توجد مصاريف مسجلة هذا الشهر',
                          style: TextStyle(color: c.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        SizedBox(
                          width: 130,
                          height: 130,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  sectionsSpace: 2.5,
                                  centerSpaceRadius: 42,
                                  sections: breakdown.entries.map((e) {
                                    return PieChartSectionData(
                                      value: e.value,
                                      color: e.key.color,
                                      radius: 20,
                                      showTitle: false,
                                    );
                                  }).toList(),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'المجموع',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: c.textMuted,
                                    ),
                                  ),
                                  Text(
                                    ctrl.formatMoneyNumber(totalExp),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            children: breakdown.entries.take(5).map((e) {
                              final pct = totalExp <= 0
                                  ? 0
                                  : ((e.value / totalExp) * 100).round();
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: e.key.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        e.key.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$pct%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // --- Last 7 Days Bar Chart ---
            LuxuryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مقارنة آخر 7 أيام',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
                    child: BarChart(
                      BarChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: c.border.withValues(alpha: 0.5),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, _) {
                                final idx = val.toInt();
                                if (idx < 0 || idx >= weekSummary.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    AppDateUtils.weekdayShort(
                                      weekSummary[idx].day.weekday,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: c.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(weekSummary.length, (i) {
                          final item = weekSummary[i];
                          return BarChartGroupData(
                            x: i,
                            barsSpace: 3,
                            barRods: [
                              BarChartRodData(
                                toY: item.income / 1000,
                                width: 8,
                                color: c.income,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              BarChartRodData(
                                toY: item.expense / 1000,
                                width: 8,
                                color: c.gold,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendDot(color: c.income, label: 'الدخل'),
                      const SizedBox(width: 18),
                      _LegendDot(color: c.gold, label: 'المصروف'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // --- Search & Filter ---
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث عن عملية أو تصنيف...',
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

            // --- Transactions List ---
            if (filtered.isEmpty)
              EmptyStateCard(
                icon: Icons.receipt_long_rounded,
                title: 'لا توجد نتائج',
                subtitle: 'جرّب تغيير البحث أو أضف عملية جديدة من زر +.',
                actionLabel: 'إضافة عملية',
                onAction: () => QuickAddSheet.show(context),
              )
            else
              LuxuryCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      Dismissible(
                        key: ValueKey(filtered[i].id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 16),
                          decoration: BoxDecoration(
                            color: c.expenseBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.delete_outline_rounded,
                              color: c.expense),
                        ),
                        onDismissed: (_) =>
                            ctrl.deleteTransaction(filtered[i].id),
                        child: InkWell(
                          onTap: () => QuickAddSheet.show(
                            context,
                            existing: filtered[i],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 11,
                              horizontal: 2,
                            ),
                            child: Row(
                              children: [
                                CategoryIconBadge(
                                  category: filtered[i].category,
                                  type: filtered[i].type,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        filtered[i].title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${filtered[i].category.label} • ${AppDateUtils.relativeDayLabel(filtered[i].date)}',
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
                                    filtered[i].type == TransactionType.income
                                        ? filtered[i].amountIqd
                                        : -filtered[i].amountIqd,
                                    showSign: true,
                                  ),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: filtered[i].type ==
                                            TransactionType.income
                                        ? c.income
                                        : filtered[i].type ==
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
                      if (i < filtered.length - 1)
                        Divider(color: c.border.withValues(alpha: 0.6)),
                    ],
                  ],
                ),
              ),
          ],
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
