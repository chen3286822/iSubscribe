import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../sync/sync_controller.dart';
import '../database/app_database.dart';
import '../domain/currency_converter.dart';
import '../theme/brand_icon_cache.dart';

// --- Stream Providers ---

final subscriptionsStreamProvider = StreamProvider<List<Subscription>>((ref) {
  return ref.watch(appDatabaseProvider).watchActiveSubscriptions();
});

final subscriptionByIdProvider =
    StreamProvider.family<Subscription?, String>((ref, id) {
  return ref.watch(appDatabaseProvider).watchSubscription(id);
});

final billingRecordsStreamProvider =
    StreamProvider.family<List<BillingRecord>, String?>((ref, subId) {
  return ref
      .watch(appDatabaseProvider)
      .watchBillingRecords(subscriptionId: subId);
});

final categoriesStreamProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(appDatabaseProvider).watchCategories();
});

final paymentMethodsStreamProvider = StreamProvider<List<PaymentMethod>>((ref) {
  return ref.watch(appDatabaseProvider).watchPaymentMethods();
});

final userSettingsStreamProvider = StreamProvider<UserSetting?>((ref) {
  return ref.watch(appDatabaseProvider).watchSettings();
});

final exchangeRatesStreamProvider = StreamProvider<List<ExchangeRate>>((ref) {
  return ref.watch(appDatabaseProvider).watchExchangeRates();
});

final pendingDirtyCountProvider = FutureProvider<int>((ref) async {
  ref.watch(subscriptionsStreamProvider);
  ref.watch(billingRecordsStreamProvider(null));
  ref.watch(categoriesStreamProvider);
  ref.watch(paymentMethodsStreamProvider);
  ref.watch(userSettingsStreamProvider);
  ref.watch(syncControllerProvider);
  return ref.watch(appDatabaseProvider).getPendingDirtyCount();
});

final currencyConverterProvider = Provider<CurrencyConverter>((ref) {
  final settings = ref.watch(userSettingsStreamProvider).asData?.value;
  final rateRows = ref.watch(exchangeRatesStreamProvider).asData?.value ?? [];

  final usdRates = <String, double>{...CurrencyConverter.defaultFallbackUsdRates};
  for (final r in rateRows) {
    if (r.rate > 0) {
      usdRates[r.targetCurrency] = r.rate;
    }
  }

  final custom = <String, double>{};
  if (settings?.customRatesJson != null &&
      settings!.customRatesJson!.trim().isNotEmpty) {
    try {
      final decoded =
          jsonDecode(settings.customRatesJson!) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final v = (entry.value as num?)?.toDouble();
        if (v != null && v > 0) {
          custom[entry.key.toUpperCase()] = v;
        }
      }
    } catch (_) {}
  }

  return CurrencyConverter(
    usdRates: usdRates,
    customRatesToBase: custom,
    baseCurrency: settings?.baseCurrency ?? 'CNY',
  );
});

// --- UI Preferences ---

class UseMyShareNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void set(bool value) => state = value;
  void toggle() => state = !state;
}

final useMyShareProvider = NotifierProvider<UseMyShareNotifier, bool>(
  UseMyShareNotifier.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'pref_theme_mode';

  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key) ?? 'system';
    state = ThemeMode.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class LocaleController extends Notifier<Locale> {
  static const _key = 'pref_locale';

  @override
  Locale build() {
    _load();
    return const Locale('zh');
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key) ?? 'zh';
    state = Locale(code);
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, locale.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class AutoFetchIconsController extends Notifier<bool> {
  static const _key = 'pref_auto_fetch_icons';

  @override
  bool build() {
    _load();
    return BrandIconCache.instance.autoFetchEnabled;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_key) ?? true;
    BrandIconCache.instance.autoFetchEnabled = enabled;
    state = enabled;
  }

  Future<void> setEnabled(bool enabled) async {
    BrandIconCache.instance.autoFetchEnabled = enabled;
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, enabled);
  }
}

final autoFetchIconsProvider = NotifierProvider<AutoFetchIconsController, bool>(
  AutoFetchIconsController.new,
);
