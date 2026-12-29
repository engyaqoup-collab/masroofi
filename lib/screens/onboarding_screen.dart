import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onCompleted;
  const OnboardingScreen({super.key, required this.onCompleted});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  final _nameCtrl = TextEditingController();
  final _salaryCtrl = TextEditingController();
  int _page = 0;
  AppCurrency _currency = AppCurrency.iqd;
  int _salaryDay = 1;
  bool _isDark = false;
  bool _loadDemo = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<MasroofiController>();
    _nameCtrl.text = ctrl.settings.userName;
    _currency = ctrl.currency;
    _salaryDay = ctrl.settings.salaryDay;
    _isDark = ctrl.isDarkMode;
    if (ctrl.settings.monthlySalaryIqd > 0) {
      final v = CurrencyFormatter.convertFromIqd(
        ctrl.settings.monthlySalaryIqd,
        _currency,
        usdToIqdRate: ctrl.usdToIqdRate,
      );
      _salaryCtrl.text =
          _currency.decimals == 0 ? v.round().toString() : v.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _nameCtrl.dispose();
    _salaryCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 3) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'اكتب اسمك حتى يرحب بيك التطبيق باسمك');
      return;
    }

    final ctrl = context.read<MasroofiController>();
    final parsedSalary = CurrencyFormatter.parseInput(_salaryCtrl.text) ?? 0;
    final salaryIqd = parsedSalary > 0
        ? CurrencyFormatter.convertToIqd(
            parsedSalary,
            _currency,
            usdToIqdRate: ctrl.usdToIqdRate,
          )
        : 0.0;

    await ctrl.completeOnboarding(
      userName: name,
      currency: _currency,
      monthlySalaryIqd: salaryIqd,
      salaryDay: _salaryDay,
      isDarkMode: _isDark,
      loadDemoData: _loadDemo,
    );
    widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final c = _isDark ? MasroofiColors.dark : MasroofiColors.light;

    return Theme(
      data: _isDark ? AppTheme.dark() : AppTheme.light(),
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar with skip button on intro slides
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Row(
                      children: const [
                        AppBrandLogo(size: 36),
                        SizedBox(width: 8),
                      ],
                    ),
                    Text(
                      'مصروفي',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: c.gold,
                      ),
                    ),
                    const Spacer(),
                    if (_page < 3)
                      TextButton(
                        onPressed: () {
                          _pageCtrl.animateToPage(
                            3,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: Text(
                          'تخطي',
                          style: TextStyle(
                            color: c.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Expanded(
                child: PageView(
                  controller: _pageCtrl,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _IntroSlide(
                      colors: c,
                      icon: Icons.account_balance_wallet_rounded,
                      badge: '1 / 3',
                      title: 'رتّب راتبك ومصاريفك\nبكل بساطة',
                      description:
                          'تطبيق مصروفي يحسب لك تلقائياً «المصروف اليومي الشهري الآمن» حتى يكفيك راتبك لآخر الشهر بدون ما يخلص بنص الطريق.',
                      highlights: const [
                        'تسجيل أي مصروف أو دخل بلمسة واحدة',
                        'يدعم الدينار العراقي (د.ع) والدولار (\$)',
                        'تقارير واضحة تكشف لك وين تروح فلوسك',
                      ],
                    ),
                    _IntroSlide(
                      colors: c,
                      icon: Icons.savings_rounded,
                      badge: '2 / 3',
                      title: 'ادّخر بذكاء\nوحقق أهدافك',
                      description:
                          'حدد نسبة ادخار ثابتة من راتبك الشهري وأنشئ أهداف واضحة مثل صندوق الطوارئ أو شراء جهاز أو سفر، وتابع تقدمك بحلقات ذهبية.',
                      highlights: const [
                        'نسبة ادخار تلقائية عند تسجيل الراتب',
                        'أهداف ادخار مرئية سهلة المتابعة',
                        'نسخ احتياطي لبياناتك بصيغة JSON',
                      ],
                    ),
                    _IntroSlide(
                      colors: c,
                      icon: Icons.alarm_rounded,
                      badge: '3 / 3',
                      title: 'منبّه واضح، دوام مرن،\nوملاحظات صوتية',
                      description:
                          'منبه اعتيادي بسيط يشبه منبه جهازك مع تكرار الأيام واختيار تخطي العطل، بالإضافة إلى تقويم شفتات ومُسجّل ملاحظات صوتية.',
                      highlights: const [
                        'منبهات يومية أو أسبوعية بتشغيل/إيقاف فوري',
                        'تعديل أي يوم: شفت خاص، خفارة، إجازة، إضافي',
                        'تسجيل وحفظ ملاحظاتك الصوتية داخل التطبيق',
                      ],
                    ),
                    _ProfileSetupSlide(
                      colors: c,
                      nameCtrl: _nameCtrl,
                      salaryCtrl: _salaryCtrl,
                      nameError: _nameError,
                      currency: _currency,
                      salaryDay: _salaryDay,
                      isDark: _isDark,
                      loadDemo: _loadDemo,
                      onNameChanged: (_) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                      onCurrencyChanged: (cur) =>
                          setState(() => _currency = cur),
                      onSalaryDayChanged: (d) =>
                          setState(() => _salaryDay = d),
                      onThemeChanged: (dark) => setState(() => _isDark = dark),
                      onLoadDemoChanged: (v) => setState(() => _loadDemo = v),
                    ),
                  ],
                ),
              ),

              // Bottom indicator + Next / Start button
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final active = i == _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active ? c.gold : c.border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _next,
                        style: FilledButton.styleFrom(
                          backgroundColor: c.gold,
                          foregroundColor: c.isDark
                              ? const Color(0xFF1A160B)
                              : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _page == 3 ? 'ابدأ استخدام مصروفي' : 'التالي',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroSlide extends StatelessWidget {
  final MasroofiColors colors;
  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final List<String> highlights;

  const _IntroSlide({
    required this.colors,
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.highlights,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 118,
            height: 118,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [c.heroGlow, c.goldSoft, Colors.transparent],
              ),
              border: Border.all(color: c.borderGold, width: 1.5),
            ),
            child: Icon(icon, size: 54, color: c.gold),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: c.goldSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.gold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              color: c.textSecondary,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: highlights
                  .map(
                    (h) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: c.gold, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              h,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSetupSlide extends StatelessWidget {
  final MasroofiColors colors;
  final TextEditingController nameCtrl;
  final TextEditingController salaryCtrl;
  final String? nameError;
  final AppCurrency currency;
  final int salaryDay;
  final bool isDark;
  final bool loadDemo;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final ValueChanged<int> onSalaryDayChanged;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<bool> onLoadDemoChanged;

  const _ProfileSetupSlide({
    required this.colors,
    required this.nameCtrl,
    required this.salaryCtrl,
    required this.nameError,
    required this.currency,
    required this.salaryDay,
    required this.isDark,
    required this.loadDemo,
    required this.onNameChanged,
    required this.onCurrencyChanged,
    required this.onSalaryDayChanged,
    required this.onThemeChanged,
    required this.onLoadDemoChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'عرّفنا بنفسك',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'بياناتك تحفظ على جهازك فقط — ولا يتم إرسالها لأي جهة.',
            style: TextStyle(fontSize: 13, color: c.textMuted),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: nameCtrl,
            onChanged: onNameChanged,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'اسمك الشخصي',
              hintText: 'مثال: علي، محمد، فاطمة...',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              errorText: nameError,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: salaryCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'راتبك أو دخلك الشهري (اختياري)',
              hintText: 'مثال: 1000000',
              prefixIcon: const Icon(Icons.payments_outlined),
              suffixText: currency.symbol,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<AppCurrency>(
                  initialValue: currency,
                  decoration: const InputDecoration(
                    labelText: 'العملة',
                    prefixIcon: Icon(Icons.currency_exchange_rounded),
                  ),
                  items: AppCurrency.values
                      .map(
                        (cur) => DropdownMenuItem(
                          value: cur,
                          child: Text('${cur.symbol} ${cur.label}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onCurrencyChanged(v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: salaryDay.clamp(1, 28),
                  decoration: const InputDecoration(
                    labelText: 'يوم الراتب',
                    prefixIcon: Icon(Icons.event_rounded),
                  ),
                  items: const [1, 5, 10, 15, 20, 25, 28]
                      .map(
                        (d) => DropdownMenuItem(
                          value: d,
                          child: Text('يوم $d بالشهر'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onSalaryDayChanged(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'اختر المظهر المفضل',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ThemePill(
                  label: 'أبيض وذهبي',
                  selected: !isDark,
                  bg: const Color(0xFFFBF8F1),
                  fg: const Color(0xFF1B1B18),
                  accent: const Color(0xFFC59632),
                  onTap: () => onThemeChanged(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ThemePill(
                  label: 'أسود وذهبي',
                  selected: isDark,
                  bg: const Color(0xFF15171C),
                  fg: const Color(0xFFF7F5EF),
                  accent: const Color(0xFFE2BD62),
                  onTap: () => onThemeChanged(true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                title: Text(
                  'إضافة أمثلة توضيحية للاستكشاف',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'مغلق = تبدأ بحساب فارغ ونظيف تماماً',
                  style: TextStyle(fontSize: 11.5, color: c.textMuted),
                ),
                value: loadDemo,
                onChanged: onLoadDemoChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemePill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color bg;
  final Color fg;
  final Color accent;
  final VoidCallback onTap;

  const _ThemePill({
    required this.label,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : Colors.grey.withValues(alpha: 0.3),
            width: selected ? 2.2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: accent,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
