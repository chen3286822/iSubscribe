/// Pure Dart currency conversion engine with fallback and custom override support.
class CurrencyConverter {
  CurrencyConverter({
    Map<String, double>? usdRates,
    Map<String, double>? customRatesToBase,
    this.baseCurrency = 'CNY',
  })  : usdRates = {...defaultFallbackUsdRates, ...?usdRates},
        customRatesToBase = customRatesToBase ?? const {};

  final String baseCurrency;

  /// Exchange rates expressed as units per 1 USD (e.g. USD=1.0, CNY=7.25).
  final Map<String, double> usdRates;

  /// Optional user overrides expressed as: 1 unit of `<currency>` = `<rate>` units of [baseCurrency].
  final Map<String, double> customRatesToBase;

  static const Map<String, double> defaultFallbackUsdRates = {
    'USD': 1.0,
    'CNY': 7.25,
    'HKD': 7.78,
    'TWD': 32.40,
    'JPY': 152.0,
    'KRW': 1390.0,
    'EUR': 0.92,
    'GBP': 0.79,
    'TRY': 34.50,
    'SGD': 1.34,
    'AUD': 1.53,
    'CAD': 1.40,
    'CHF': 0.88,
    'RUB': 98.0,
    'INR': 84.5,
    'THB': 34.2,
    'MYR': 4.44,
    'VND': 25400.0,
  };

  static const Map<String, String> currencySymbols = {
    'CNY': '¥',
    'USD': r'$',
    'HKD': 'HK\$',
    'TWD': 'NT\$',
    'JPY': '¥',
    'KRW': '₩',
    'EUR': '€',
    'GBP': '£',
    'TRY': '₺',
    'SGD': 'S\$',
    'AUD': 'A\$',
    'CAD': 'C\$',
    'CHF': 'CHF ',
    'RUB': '₽',
    'INR': '₹',
    'THB': '฿',
    'MYR': 'RM',
    'VND': '₫',
  };

  static String symbolFor(String currency) {
    return currencySymbols[currency.toUpperCase()] ?? '${currency.toUpperCase()} ';
  }

  /// Returns multiplier `M` such that `amountInSource * M == amountInBase`.
  double rateToBase(String sourceCurrency) {
    final src = sourceCurrency.toUpperCase();
    final dst = baseCurrency.toUpperCase();
    if (src == dst) return 1.0;

    final custom = customRatesToBase[src];
    if (custom != null && custom > 0) {
      return custom;
    }

    final srcPerUsd = usdRates[src];
    final dstPerUsd = usdRates[dst];
    if (srcPerUsd == null || srcPerUsd <= 0 || dstPerUsd == null || dstPerUsd <= 0) {
      return 1.0;
    }
    return dstPerUsd / srcPerUsd;
  }

  double convertToBase(double amount, String sourceCurrency) {
    return amount * rateToBase(sourceCurrency);
  }
}
