import 'package:intl/intl.dart';

enum AppCurrency {
  iqd('IQD', 'د.ع', 'دينار عراقي', 0),
  usd('USD', '\$', 'دولار أمريكي', 2),
  sar('SAR', 'ر.س', 'ريال سعودي', 2),
  aed('AED', 'د.إ', 'درهم إماراتي', 2),
  eur('EUR', '€', 'يورو', 2);

  final String code;
  final String symbol;
  final String label;
  final int decimals;

  const AppCurrency(this.code, this.symbol, this.label, this.decimals);

  static AppCurrency fromCode(String? code) {
    return AppCurrency.values.firstWhere(
      (c) => c.code == code,
      orElse: () => AppCurrency.iqd,
    );
  }
}

/// All amounts inside the app database are canonically stored in IQD.
/// When displaying in another currency, we convert using `usdToIqdRate`
/// (with reasonable fixed cross-rates for SAR/AED/EUR relative to USD).
class CurrencyFormatter {
  static double _rateFromIqd(AppCurrency currency, double usdToIqdRate) {
    final safeRate = usdToIqdRate <= 0 ? 1500.0 : usdToIqdRate;
    switch (currency) {
      case AppCurrency.iqd:
        return 1.0;
      case AppCurrency.usd:
        return 1.0 / safeRate;
      case AppCurrency.sar:
        return 3.75 / safeRate;
      case AppCurrency.aed:
        return 3.67 / safeRate;
      case AppCurrency.eur:
        return 0.92 / safeRate;
    }
  }

  static double convertFromIqd(
    double amountIqd,
    AppCurrency currency, {
    double usdToIqdRate = 1500.0,
  }) {
    return amountIqd * _rateFromIqd(currency, usdToIqdRate);
  }

  static double convertToIqd(
    double amountInCurrency,
    AppCurrency currency, {
    double usdToIqdRate = 1500.0,
  }) {
    final factor = _rateFromIqd(currency, usdToIqdRate);
    if (factor == 0) return amountInCurrency;
    return amountInCurrency / factor;
  }

  static String formatNumber(
    double amountIqd,
    AppCurrency currency, {
    double usdToIqdRate = 1500.0,
  }) {
    final val = convertFromIqd(amountIqd, currency, usdToIqdRate: usdToIqdRate);
    if (currency.decimals == 0) {
      return NumberFormat('#,##0', 'en_US').format(val.round());
    }
    return NumberFormat('#,##0.##', 'en_US').format(val);
  }

  static String format(
    double amountIqd,
    AppCurrency currency, {
    double usdToIqdRate = 1500.0,
    bool showSign = false,
  }) {
    final absVal = amountIqd.abs();
    final numStr = formatNumber(absVal, currency, usdToIqdRate: usdToIqdRate);
    final sign = showSign
        ? (amountIqd > 0
            ? '+'
            : amountIqd < 0
                ? '-'
                : '')
        : (amountIqd < 0 ? '-' : '');
    if (currency == AppCurrency.usd || currency == AppCurrency.eur) {
      return '$sign${currency.symbol}$numStr';
    }
    return '$sign$numStr ${currency.symbol}';
  }

  static String formatCompact(
    double amountIqd,
    AppCurrency currency, {
    double usdToIqdRate = 1500.0,
  }) {
    final val = convertFromIqd(amountIqd, currency, usdToIqdRate: usdToIqdRate);
    if (val.abs() >= 1000000) {
      return '${(val / 1000000).toStringAsFixed(1)}M';
    }
    if (val.abs() >= 1000) {
      return '${(val / 1000).toStringAsFixed(0)}K';
    }
    return val.round().toString();
  }

  /// Parses Arabic/English digits and comma separators safely.
  static double? parseInput(String raw) {
    final normalized = raw
        .trim()
        .replaceAll(',', '')
        .replaceAll('،', '')
        .replaceAll(' ', '')
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9');
    return double.tryParse(normalized);
  }
}
