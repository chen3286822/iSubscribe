/// Pure Dart currency conversion engine with fallback, custom override, and localized labels.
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
    'CNY': 7.25,
    'USD': 1.0,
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

  static const Map<String, String> currencyNamesZh = {
    'CNY': '人民币',
    'USD': '美元',
    'HKD': '港币',
    'TWD': '新台币',
    'JPY': '日元',
    'KRW': '韩元',
    'EUR': '欧元',
    'GBP': '英镑',
    'TRY': '土耳其里拉',
    'SGD': '新加坡元',
    'AUD': '澳元',
    'CAD': '加元',
    'CHF': '瑞士法郎',
    'RUB': '俄罗斯卢布',
    'INR': '印度卢比',
    'THB': '泰铢',
    'MYR': '马来西亚林吉特',
    'VND': '越南盾',
  };

  static const Map<String, String> currencyNamesEn = {
    'CNY': 'Chinese Yuan',
    'USD': 'US Dollar',
    'HKD': 'Hong Kong Dollar',
    'TWD': 'New Taiwan Dollar',
    'JPY': 'Japanese Yen',
    'KRW': 'South Korean Won',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'TRY': 'Turkish Lira',
    'SGD': 'Singapore Dollar',
    'AUD': 'Australian Dollar',
    'CAD': 'Canadian Dollar',
    'CHF': 'Swiss Franc',
    'RUB': 'Russian Ruble',
    'INR': 'Indian Rupee',
    'THB': 'Thai Baht',
    'MYR': 'Malaysian Ringgit',
    'VND': 'Vietnamese Dong',
  };

  static String symbolFor(String currency) {
    return currencySymbols[currency.toUpperCase()] ??
        '${currency.toUpperCase()} ';
  }

  static String labelFor(String currency, String languageCode) {
    final code = currency.toUpperCase();
    final isZh = languageCode.toLowerCase().startsWith('zh');
    final name = isZh ? currencyNamesZh[code] : currencyNamesEn[code];
    if (name == null || name.isEmpty) return code;
    return '$code - $name';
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
    if (srcPerUsd == null ||
        srcPerUsd <= 0 ||
        dstPerUsd == null ||
        dstPerUsd <= 0) {
      return 1.0;
    }
    return dstPerUsd / srcPerUsd;
  }

  double convertToBase(double amount, String sourceCurrency) {
    return amount * rateToBase(sourceCurrency);
  }
}
