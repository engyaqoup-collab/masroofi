import 'package:material_ui/material_ui.dart';

/// Custom semantic color tokens for Masroofi's dual luxury themes:
/// 1) Calm White & Gold (Default Light Mode)
/// 2) Luxury Obsidian & Gold (Dark Mode — matches `masrofi_obsidian_gold_1`)
class MasroofiColors extends ThemeExtension<MasroofiColors> {
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color navBarBackground;
  final Color border;
  final Color borderGold;
  final Color gold;
  final Color goldBright;
  final Color goldDark;
  final Color goldSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color income;
  final Color incomeBg;
  final Color expense;
  final Color expenseBg;
  final Color saving;
  final Color savingBg;
  final Color duty;
  final Color dutyBg;
  final Color heroGlow;
  final Color shadow;
  final bool isDark;

  const MasroofiColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.navBarBackground,
    required this.border,
    required this.borderGold,
    required this.gold,
    required this.goldBright,
    required this.goldDark,
    required this.goldSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.income,
    required this.incomeBg,
    required this.expense,
    required this.expenseBg,
    required this.saving,
    required this.savingBg,
    required this.duty,
    required this.dutyBg,
    required this.heroGlow,
    required this.shadow,
    required this.isDark,
  });

  /// Light Mode — الأبيض والذهبي الهادئ
  static const light = MasroofiColors(
    background: Color(0xFFF8F5EE),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFCF9F2),
    surfaceSubtle: Color(0xFFF1ECE0),
    navBarBackground: Color(0xFF1A1C21),
    border: Color(0xFFEAE2D0),
    borderGold: Color(0xFFD8B86A),
    gold: Color(0xFFC59632),
    goldBright: Color(0xFFE4BE5C),
    goldDark: Color(0xFF9C721D),
    goldSoft: Color(0xFFF6ECD1),
    textPrimary: Color(0xFF1B1B18),
    textSecondary: Color(0xFF5D594E),
    textMuted: Color(0xFF8C8575),
    income: Color(0xFF178A5B),
    incomeBg: Color(0xFFE3F5EC),
    expense: Color(0xFFCC4B43),
    expenseBg: Color(0xFFFCE9E7),
    saving: Color(0xFFB88824),
    savingBg: Color(0xFFF7EED6),
    duty: Color(0xFF2B6CB0),
    dutyBg: Color(0xFFE6F0FA),
    heroGlow: Color(0x28E2BE60),
    shadow: Color(0x142A2416),
    isDark: false,
  );

  /// Dark Mode — الأسود الفخم والذهبي (Obsidian Gold)
  static const dark = MasroofiColors(
    background: Color(0xFF0E0F12),
    surface: Color(0xFF17191E),
    surfaceElevated: Color(0xFF1F2229),
    surfaceSubtle: Color(0xFF252932),
    navBarBackground: Color(0xE61A1D24),
    border: Color(0xFF2A2D35),
    borderGold: Color(0x66D9B35C),
    gold: Color(0xFFE2BD62),
    goldBright: Color(0xFFF3D582),
    goldDark: Color(0xFFB58E38),
    goldSoft: Color(0x29E2BD62),
    textPrimary: Color(0xFFF7F5EF),
    textSecondary: Color(0xFFC0BBB0),
    textMuted: Color(0xFF86827A),
    income: Color(0xFF39C982),
    incomeBg: Color(0x2239C982),
    expense: Color(0xFFEE6C62),
    expenseBg: Color(0x22EE6C62),
    saving: Color(0xFFE6BE5C),
    savingBg: Color(0x24E6BE5C),
    duty: Color(0xFF6FA8EC),
    dutyBg: Color(0x226FA8EC),
    heroGlow: Color(0x30CFA64E),
    shadow: Color(0x66000000),
    isDark: true,
  );

  LinearGradient get goldGradient => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [goldBright, gold, goldDark],
      );

  @override
  MasroofiColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? navBarBackground,
    Color? border,
    Color? borderGold,
    Color? gold,
    Color? goldBright,
    Color? goldDark,
    Color? goldSoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? income,
    Color? incomeBg,
    Color? expense,
    Color? expenseBg,
    Color? saving,
    Color? savingBg,
    Color? duty,
    Color? dutyBg,
    Color? heroGlow,
    Color? shadow,
    bool? isDark,
  }) {
    return MasroofiColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      navBarBackground: navBarBackground ?? this.navBarBackground,
      border: border ?? this.border,
      borderGold: borderGold ?? this.borderGold,
      gold: gold ?? this.gold,
      goldBright: goldBright ?? this.goldBright,
      goldDark: goldDark ?? this.goldDark,
      goldSoft: goldSoft ?? this.goldSoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      income: income ?? this.income,
      incomeBg: incomeBg ?? this.incomeBg,
      expense: expense ?? this.expense,
      expenseBg: expenseBg ?? this.expenseBg,
      saving: saving ?? this.saving,
      savingBg: savingBg ?? this.savingBg,
      duty: duty ?? this.duty,
      dutyBg: dutyBg ?? this.dutyBg,
      heroGlow: heroGlow ?? this.heroGlow,
      shadow: shadow ?? this.shadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  MasroofiColors lerp(ThemeExtension<MasroofiColors>? other, double t) {
    if (other is! MasroofiColors) return this;
    return MasroofiColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      navBarBackground: Color.lerp(navBarBackground, other.navBarBackground, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderGold: Color.lerp(borderGold, other.borderGold, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldBright: Color.lerp(goldBright, other.goldBright, t)!,
      goldDark: Color.lerp(goldDark, other.goldDark, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeBg: Color.lerp(incomeBg, other.incomeBg, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseBg: Color.lerp(expenseBg, other.expenseBg, t)!,
      saving: Color.lerp(saving, other.saving, t)!,
      savingBg: Color.lerp(savingBg, other.savingBg, t)!,
      duty: Color.lerp(duty, other.duty, t)!,
      dutyBg: Color.lerp(dutyBg, other.dutyBg, t)!,
      heroGlow: Color.lerp(heroGlow, other.heroGlow, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension MasroofiThemeContext on BuildContext {
  MasroofiColors get mc =>
      Theme.of(this).extension<MasroofiColors>() ?? MasroofiColors.light;
}

class AppTheme {
  static const String fontFamily = 'IBMPlexSansArabic';

  static ThemeData light() => _build(MasroofiColors.light, Brightness.light);

  static ThemeData dark() => _build(MasroofiColors.dark, Brightness.dark);

  static ThemeData _build(MasroofiColors c, Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    final textTheme = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
    );

    return base.copyWith(
      brightness: brightness,
      scaffoldBackgroundColor: c.background,
      primaryColor: c.gold,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.gold,
        onPrimary: c.isDark ? const Color(0xFF1A160B) : Colors.white,
        secondary: c.goldBright,
        onSecondary: const Color(0xFF1A160B),
        error: c.expense,
        onError: Colors.white,
        surface: c.surface,
        onSurface: c.textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceSubtle,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.gold, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontFamily: fontFamily,
          color: c.textMuted,
          fontSize: 14,
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          color: c.textSecondary,
          fontSize: 14,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.border,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.isDark ? const Color(0xFF19150B) : Colors.white;
          }
          return c.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.gold;
          }
          return c.surfaceSubtle;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.gold;
          }
          return c.border;
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: c.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.isDark ? c.surfaceElevated : const Color(0xFF1C1B18),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: 13.5,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      extensions: [c],
    );
  }
}
