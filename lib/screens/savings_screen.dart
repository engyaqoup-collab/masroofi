import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  Future<void> _showAddGoalDialog(BuildContext context) async {
    final ctrl = context.read<MasroofiController>();
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('هدف ادخار جديد'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الهدف',
                  hintText: 'مثال: صندوق الطوارئ أو سفر',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'المبلغ المطلوب',
                  suffixText: ctrl.currency.symbol,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة (اختياري)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.mc.gold,
              foregroundColor:
                  context.mc.isDark ? const Color(0xFF1A160B) : Colors.white,
            ),
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final parsed = CurrencyFormatter.parseInput(targetCtrl.text);
              if (title.isEmpty || parsed == null || parsed <= 0) return;
              final targetIqd = CurrencyFormatter.convertToIqd(
                parsed,
                ctrl.currency,
                usdToIqdRate: ctrl.usdToIqdRate,
              );
              await ctrl.addGoal(
                title: title,
                targetIqd: targetIqd,
                note: noteCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('إضافة الهدف'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDepositDialog(
    BuildContext context,
    SavingsGoal goal,
  ) async {
    final ctrl = context.read<MasroofiController>();
    final amountCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إيداع في ${goal.title}'),
        content: TextField(
          controller: amountCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'مبلغ الإيداع',
            suffixText: ctrl.currency.symbol,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.mc.gold,
              foregroundColor:
                  context.mc.isDark ? const Color(0xFF1A160B) : Colors.white,
            ),
            onPressed: () async {
              final parsed = CurrencyFormatter.parseInput(amountCtrl.text);
              if (parsed == null || parsed <= 0) return;
              final amountIqd = CurrencyFormatter.convertToIqd(
                parsed,
                ctrl.currency,
                usdToIqdRate: ctrl.usdToIqdRate,
              );
              await ctrl.depositToGoal(goal.id, amountIqd);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('إيداع'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final s = ctrl.settings;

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
                        'الادخار والراتب',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        'خطتك التلقائية لبناء مدخراتك',
                        style: TextStyle(fontSize: 13, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showAddGoalDialog(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.gold,
                    foregroundColor:
                        c.isDark ? const Color(0xFF1A160B) : Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('هدف'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- Hero Total Savings Card ---
            LuxuryCard(
              goldBorder: true,
              heroGlow: true,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'إجمالي المدخرات في الأهداف',
                    style: TextStyle(
                      fontSize: 13,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ctrl.formatMoney(ctrl.totalGoalsSaved),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: c.gold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _SavingsMiniMetric(
                          label: 'الراتب الشهري',
                          value: ctrl.formatMoney(s.monthlySalaryIqd),
                        ),
                      ),
                      Container(width: 1, height: 32, color: c.border),
                      Expanded(
                        child: _SavingsMiniMetric(
                          label: 'نسبة الادخار التلقائي',
                          value: '${s.autoSavePercent.round()}%',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ctrl.recordMonthlySalary();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'تم تسجيل راتب الشهر (${ctrl.formatMoney(s.monthlySalaryIqd)}) مع استقطاع ${s.autoSavePercent.round()}% للادخار!',
                              ),
                            ),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.gold,
                        side: BorderSide(color: c.borderGold),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.payments_rounded, size: 19),
                      label: Text(
                        'تسجيل راتب الشهر + ادخار تلقائي (${ctrl.formatMoney(ctrl.autoSaveTargetThisMonth)})',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // --- Auto-save percentage slider card ---
            LuxuryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'قاعدة الادخار التلقائي',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.goldSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${s.autoSavePercent.round()}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: s.autoSavePercent.clamp(0, 60),
                    min: 0,
                    max: 60,
                    divisions: 12,
                    activeColor: c.gold,
                    inactiveColor: c.surfaceSubtle,
                    onChanged: (v) {
                      ctrl.updateSettings(s.copyWith(autoSavePercent: v));
                    },
                  ),
                  Text(
                    'المبلغ المستقطع تلقائياً شهرياً: ${ctrl.formatMoney(ctrl.autoSaveTargetThisMonth)}',
                    style: TextStyle(fontSize: 12, color: c.textMuted),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            SectionHeader(title: 'أهداف الادخار (${ctrl.goals.length})'),
            const SizedBox(height: 10),

            if (ctrl.goals.isEmpty)
              EmptyStateCard(
                icon: Icons.savings_rounded,
                title: 'لا توجد أهداف بعد',
                subtitle:
                    'أنشئ هدف ادخار مثل صندوق الطوارئ أو شراء جهاز وتابع نسبتك يومياً.',
                actionLabel: 'إنشاء هدف جديد',
                onAction: () => _showAddGoalDialog(context),
              )
            else
              ...ctrl.goals.map(
                (goal) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LuxuryCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircularGoldProgress(
                          progress: goal.progress,
                          size: 66,
                          strokeWidth: 7,
                          center: Text(
                            '${(goal.progress * 100).round()}%',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.title,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              if (goal.note.isNotEmpty)
                                Text(
                                  goal.note,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textMuted,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                '${ctrl.formatMoney(goal.savedIqd)} من ${ctrl.formatMoney(goal.targetIqd)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.gold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  FilledButton.tonalIcon(
                                    onPressed: () =>
                                        _showDepositDialog(context, goal),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: c.goldSoft,
                                      foregroundColor:
                                          c.isDark ? c.goldBright : c.goldDark,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(Icons.add_rounded, size: 16),
                                    label: const Text(
                                      'إيداع',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: 'حذف الهدف',
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: c.textMuted,
                                      size: 20,
                                    ),
                                    onPressed: () => ctrl.deleteGoal(goal.id),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SavingsMiniMetric extends StatelessWidget {
  final String label;
  final String value;
  const _SavingsMiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: c.textMuted),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
      ],
    );
  }
}
