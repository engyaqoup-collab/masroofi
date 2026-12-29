import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _editName(BuildContext context) async {
    final ctrl = context.read<MasroofiController>();
    final tc = TextEditingController(text: ctrl.settings.userName);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الاسم'),
        content: TextField(
          controller: tc,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'اسمك الشخصي'),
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
              if (tc.text.trim().isNotEmpty) {
                await ctrl.updateSettings(
                  ctrl.settings.copyWith(userName: tc.text.trim()),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _editSalary(BuildContext context) async {
    final ctrl = context.read<MasroofiController>();
    final display = CurrencyFormatter.convertFromIqd(
      ctrl.settings.monthlySalaryIqd,
      ctrl.currency,
      usdToIqdRate: ctrl.usdToIqdRate,
    );
    final tc = TextEditingController(
      text: ctrl.currency.decimals == 0
          ? display.round().toString()
          : display.toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الراتب الشهري الثابت'),
        content: TextField(
          controller: tc,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'المبلغ',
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
              final parsed = CurrencyFormatter.parseInput(tc.text);
              if (parsed != null && parsed >= 0) {
                final iqd = CurrencyFormatter.convertToIqd(
                  parsed,
                  ctrl.currency,
                  usdToIqdRate: ctrl.usdToIqdRate,
                );
                await ctrl.updateSettings(
                  ctrl.settings.copyWith(monthlySalaryIqd: iqd),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _editSalaryDay(BuildContext context) async {
    final ctrl = context.read<MasroofiController>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('يوم استلام الراتب'),
        children: const [1, 5, 10, 15, 20, 25, 28].map((d) {
          return SimpleDialogOption(
            onPressed: () async {
              await ctrl.updateSettings(ctrl.settings.copyWith(salaryDay: d));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(
              'يوم $d من كل شهر',
              style: TextStyle(
                fontWeight: ctrl.settings.salaryDay == d
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: ctrl.settings.salaryDay == d
                    ? ctx.mc.gold
                    : ctx.mc.textPrimary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _editExchangeRate(BuildContext context) async {
    final ctrl = context.read<MasroofiController>();
    final tc = TextEditingController(
      text: ctrl.usdToIqdRate.round().toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('سعر صرف الدولار'),
        content: TextField(
          controller: tc,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'كم دينار لكل 1 دولار؟',
            suffixText: 'د.ع',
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
              final parsed = CurrencyFormatter.parseInput(tc.text);
              if (parsed != null && parsed > 0) {
                await ctrl.updateSettings(
                  ctrl.settings.copyWith(usdToIqdRate: parsed),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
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
      appBar: AppBar(title: const Text('الإعدادات والمظهر')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
        children: [
          LuxuryCard(
            goldBorder: true,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const AppBrandLogo(size: 62),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مصروفي',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: c.gold,
                        ),
                      ),
                      Text(
                        'إدارة ذكية للمصروف والراتب والدوام',
                        style: TextStyle(fontSize: 12.5, color: c.textMuted),
                      ),
                      Text(
                        'الإصدار 1.1.0',
                        style: TextStyle(fontSize: 11, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const SectionHeader(title: 'المظهر والألوان'),
          const SizedBox(height: 8),
          LuxuryCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: _ThemeOptionTile(
                    title: 'الأبيض والذهبي',
                    subtitle: 'الوضع الفاتح',
                    selected: !s.isDarkMode,
                    bg: const Color(0xFFFBF8F1),
                    accent: const Color(0xFFC59632),
                    textColor: const Color(0xFF1B1B18),
                    onTap: () =>
                        ctrl.updateSettings(s.copyWith(isDarkMode: false)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ThemeOptionTile(
                    title: 'الأسود والذهبي',
                    subtitle: 'الوضع الداكن',
                    selected: s.isDarkMode,
                    bg: const Color(0xFF14161B),
                    accent: const Color(0xFFE2BD62),
                    textColor: const Color(0xFFF7F5EF),
                    onTap: () =>
                        ctrl.updateSettings(s.copyWith(isDarkMode: true)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const SectionHeader(title: 'الحساب الشخصي والعملة'),
          const SizedBox(height: 8),
          LuxuryCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: c.gold),
                  title: const Text('الاسم الشخصي'),
                  trailing: Text(
                    ctrl.displayUserName,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  onTap: () => _editName(context),
                ),
                Divider(color: c.border),
                ListTile(
                  leading: Icon(Icons.payments_outlined, color: c.gold),
                  title: const Text('الراتب الشهري الثابت'),
                  trailing: Text(
                    ctrl.formatMoney(s.monthlySalaryIqd),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: c.gold,
                    ),
                  ),
                  onTap: () => _editSalary(context),
                ),
                Divider(color: c.border),
                ListTile(
                  leading: Icon(Icons.event_rounded, color: c.gold),
                  title: const Text('يوم استلام الراتب'),
                  trailing: Text(
                    'يوم ${s.salaryDay}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  onTap: () => _editSalaryDay(context),
                ),
                Divider(color: c.border),
                ListTile(
                  leading: Icon(Icons.currency_exchange_rounded, color: c.gold),
                  title: const Text('سعر الصرف (1 دولار)'),
                  trailing: Text(
                    '${s.usdToIqdRate.round()} د.ع',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  onTap: () => _editExchangeRate(context),
                ),
                Divider(color: c.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'عملة العرض',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppCurrency.values.map((cur) {
                          final active = ctrl.currency == cur;
                          return ChoiceChip(
                            selected: active,
                            showCheckmark: false,
                            label: Text(
                              '${cur.symbol}  ${cur.label}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? (c.isDark
                                        ? const Color(0xFF1A160B)
                                        : Colors.white)
                                    : c.textPrimary,
                              ),
                            ),
                            selectedColor: c.gold,
                            backgroundColor: c.surfaceSubtle,
                            side:
                                BorderSide(color: active ? c.gold : c.border),
                            onSelected: (_) => ctrl.updateSettings(
                              s.copyWith(currencyCode: cur.code),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const SectionHeader(title: 'المساعدة والبيانات'),
          const SizedBox(height: 8),
          LuxuryCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.menu_book_rounded, color: c.gold),
                  title: const Text('إعادة عرض الجولة التعريفية'),
                  subtitle: const Text('تعرّف على مزايا مصروفي من جديد'),
                  onTap: () async {
                    await ctrl.replayOnboarding();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                Divider(color: c.border),
                ListTile(
                  leading: Icon(Icons.ios_share_rounded, color: c.gold),
                  title: const Text('تصدير نسخة احتياطية (JSON)'),
                  subtitle: const Text('حفظ أو مشاركة كل بيانات مصروفي'),
                  onTap: () {
                    final jsonStr = ctrl.exportJsonBackup();
                    SharePlus.instance.share(
                      ShareParams(
                        text: jsonStr,
                        subject: 'نسخة احتياطية - تطبيق مصروفي',
                      ),
                    );
                  },
                ),
                Divider(color: c.border),
                ListTile(
                  leading: Icon(Icons.restore_rounded, color: c.duty),
                  title: const Text('إضافة أمثلة توضيحية'),
                  onTap: () async {
                    await ctrl.resetWithDemoData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم تحميل البيانات التجريبية بنجاح'),
                        ),
                      );
                    }
                  },
                ),
                Divider(color: c.border),
                ListTile(
                  leading:
                      Icon(Icons.switch_account_rounded, color: c.expense),
                  title: Text(
                    'البدء كمستخدم جديد (تصفير الحساب)',
                    style: TextStyle(color: c.expense),
                  ),
                  subtitle: const Text('يمسح البيانات ويعيدك لشاشة تسجيل الاسم'),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('تصفير الحساب والبدء من جديد'),
                        content: const Text(
                          'سيتم مسح جميع العمليات والأهداف والمنبهات والعودة إلى شاشة التعريف وتسجيل الاسم. هل أنت متأكد؟',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('إلغاء'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: c.expense,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('تصفير والبدء من جديد'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await ctrl.resetAccountToFreshStart();
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final Color bg;
  final Color accent;
  final Color textColor;
  final VoidCallback onTap;

  const _ThemeOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.bg,
    required this.accent,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accent : Colors.grey.withValues(alpha: 0.25),
            width: selected ? 2.2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration:
                      BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: accent, size: 20),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: textColor.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
