// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'iSubscribe';

  @override
  String get navDashboard => 'Home';

  @override
  String get navSubscriptions => 'Subs';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navAnalytics => 'Stats';

  @override
  String get navSettings => 'Settings';

  @override
  String get syncOfflineBadge => 'Local Offline';

  @override
  String get syncConnectedBadge => 'NAS Synced';

  @override
  String get syncingBadge => 'Syncing...';

  @override
  String get syncErrorBadge => 'Sync Error';

  @override
  String get monthlySpend => 'Monthly Estimate';

  @override
  String get annualTotal => 'Annual Total';

  @override
  String get activeCountLabel => 'Active Subs';

  @override
  String trialCountSuffix(int count) {
    return '$count in trial';
  }

  @override
  String get myShareOnly => 'My Share';

  @override
  String get fullBillPrice => 'Full Bill';

  @override
  String get monthlyBudget => 'Monthly Budget';

  @override
  String budgetUsedPercent(String percent) {
    return '$percent% used';
  }

  @override
  String get noBudgetSet => 'No monthly budget set';

  @override
  String get upcomingRenewals => 'Upcoming Renewals & Trials';

  @override
  String get noUpcomingRenewals => 'No upcoming renewals soon';

  @override
  String get trialEndingBadge => 'Trial Ending';

  @override
  String get autoRenew => 'Auto-renew';

  @override
  String get manualRenew => 'Manual';

  @override
  String get oneTimeBuyout => 'One-time';

  @override
  String get recurringSub => 'Recurring';

  @override
  String get trialSub => 'Trial';

  @override
  String get dueToday => 'Due today';

  @override
  String dueInDays(int days) {
    return 'In ${days}d';
  }

  @override
  String overdueDays(int days) {
    return '${days}d overdue';
  }

  @override
  String get addSubscription => 'Add Subscription';

  @override
  String get editSubscription => 'Edit Subscription';

  @override
  String get searchHint => 'Search subscriptions, presets, notes...';

  @override
  String get allFilter => 'All';

  @override
  String get statusActive => 'Active';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusExpired => 'Expired';

  @override
  String get noSubscriptionsYet => 'No subscriptions yet';

  @override
  String get noSubscriptionsDesc =>
      'Tap below to add from 50+ curated presets or create a custom entry. Works 100% offline.';

  @override
  String get choosePreset => 'Choose a Preset';

  @override
  String get customCreate => 'Custom Entry';

  @override
  String get allPresets => 'All Presets';

  @override
  String get subscriptionDetails => 'Subscription Details';

  @override
  String get recordPaymentNow => 'Record Payment';

  @override
  String get paymentRecordedSnack =>
      'Billing record saved and next billing date advanced';

  @override
  String get pauseSubscription => 'Pause';

  @override
  String get resumeSubscription => 'Resume';

  @override
  String get deleteSubscription => 'Delete';

  @override
  String get deleteConfirmTitle => 'Delete subscription?';

  @override
  String deleteConfirmBody(String name) {
    return 'This creates a sync tombstone and removes \"$name\" from your list.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get priceAndShareCard => 'Price & AA Split';

  @override
  String get billTotal => 'Bill Total';

  @override
  String get myShare => 'My Share';

  @override
  String carpoolSeatsInfo(int my, int total) {
    return '$my/$total seats · Shared';
  }

  @override
  String get carpoolMembers => 'Shared Members';

  @override
  String get addMember => 'Add Member';

  @override
  String get memberPaid => 'Paid';

  @override
  String get memberUnpaid => 'Unpaid';

  @override
  String get billingHistory => 'Billing History';

  @override
  String get noBillingHistory =>
      'No billing records yet. Tap \"Record Payment\" above to snapshot amount & FX rate.';

  @override
  String get buyoutAmortization => 'Buyout Amortization';

  @override
  String get perDay => '/day';

  @override
  String get perMonth => '/mo';

  @override
  String get perYear => '/yr';

  @override
  String get perWeek => '/wk';

  @override
  String get nameLabel => 'Service Name';

  @override
  String get priceLabel => 'Total Price';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get typeLabel => 'Type';

  @override
  String get renewalModeLabel => 'Renewal Mode';

  @override
  String get cycleCountLabel => 'Every';

  @override
  String get cycleUnitLabel => 'Cycle Unit';

  @override
  String get unitDay => 'Day';

  @override
  String get unitWeek => 'Week';

  @override
  String get unitMonth => 'Month';

  @override
  String get unitYear => 'Year';

  @override
  String get unitOnce => 'Once';

  @override
  String get startDateLabel => 'Start Date';

  @override
  String get nextBillingDateLabel => 'Next Billing Date';

  @override
  String get endDateLabel => 'End / Expiry Date (Optional)';

  @override
  String get trialEndDateLabel => 'Trial End Date';

  @override
  String get isSharedLabel => 'Family / Carpool AA Split';

  @override
  String get totalSeatsLabel => 'Total Seats';

  @override
  String get mySeatsLabel => 'My Seats';

  @override
  String get customMyShareLabel => 'Custom My Share (empty = equal split)';

  @override
  String get categoryLabel => 'Category';

  @override
  String get paymentMethodLabel => 'Payment Method';

  @override
  String get remindDaysLabel => 'Remind Days Before';

  @override
  String get notifyEnabledLabel => 'Enable Local Notifications';

  @override
  String get urlLabel => 'Manage / Cancel URL (Optional)';

  @override
  String get notesLabel => 'Notes (Optional)';

  @override
  String get calendarTitle => 'Billing Calendar';

  @override
  String get selectedDayTotal => 'Day Total';

  @override
  String get noEventsOnDay => 'No billing or trial events on this day';

  @override
  String get analyticsTitle => 'Analytics';

  @override
  String get categoryBreakdown => 'Category Breakdown (Monthly)';

  @override
  String get paymentBreakdown => 'Payment Methods';

  @override
  String get monthlyTrend => '6-Month Spending Trend';

  @override
  String get actualHistory => 'Actual';

  @override
  String get projectedSpend => 'Projected';

  @override
  String get buyoutRanking => 'One-Time Buyout Amortization';

  @override
  String get noBuyouts => 'No one-time buyout items';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get syncSection => 'Data & Cloud Sync';

  @override
  String get syncModeLocal => 'Pure Offline Mode (Default)';

  @override
  String get syncModeLocalDesc =>
      'All data stays strictly in local SQLite. Zero login required—ready to share or use offline.';

  @override
  String get syncModeNas => 'Self-Hosted NAS Server (Go Docker)';

  @override
  String get syncModeNasDesc =>
      'Connect to your own NAS backend for multi-device delta sync and .ics calendar feeds.';

  @override
  String get syncModeWebdav => 'WebDAV Sync (Phase 2)';

  @override
  String get syncModeWebdavDesc =>
      'Coming in Phase 2 for Nextcloud, Synology WebDAV, and Jianguoyun.';

  @override
  String get nasServerUrl => 'NAS Server URL';

  @override
  String get nasUrlHint =>
      'e.g. http://100.x.x.x:8080 or https://sub.example.com';

  @override
  String get testConnection => 'Test Connection';

  @override
  String get usernameOrEmail => 'Username or Email';

  @override
  String get usernameLabel => 'Username';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get login => 'Login & Sync';

  @override
  String get register => 'Register & Sync';

  @override
  String get logout => 'Disconnect NAS';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get icsCalendarUrl => 'Calendar Subscription (.ics)';

  @override
  String get copyLink => 'Copy URL';

  @override
  String get resetLink => 'Reset URL';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get preferencesSection => 'Currency, Budget & FX Rates';

  @override
  String get baseCurrency => 'Base Currency';

  @override
  String get refreshRates => 'Refresh FX Rates';

  @override
  String get customRatesTitle => 'Custom Rate Overrides';

  @override
  String get categoriesAndPayments => 'Categories & Payment Methods';

  @override
  String get dataTransferSection => 'Backup, Import & Export';

  @override
  String get exportJson => 'Export Full Backup (JSON)';

  @override
  String get importJson => 'Restore Backup (JSON)';

  @override
  String get exportCsv => 'Export Spreadsheet (CSV)';

  @override
  String get importCsv => 'Import CSV';

  @override
  String get securitySection => 'Privacy & Security';

  @override
  String get appLockTitle => 'App Lock (PIN / Biometrics)';

  @override
  String get setPinCode => 'Set 4-digit Unlock PIN';

  @override
  String get enterPinToUnlock => 'Enter PIN to unlock iSubscribe';

  @override
  String get unlockWithBiometrics => 'Unlock with Face ID / Biometrics';

  @override
  String get privacyMaskTitle => 'Hide Amounts by Default';

  @override
  String get appearanceSection => 'Appearance & Language';

  @override
  String get themeMode => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageLabel => 'Language';

  @override
  String get langZh => '简体中文';

  @override
  String get langEn => 'English';

  @override
  String get unlockButton => 'Unlock';

  @override
  String get wrongPin => 'Incorrect PIN, please try again';

  @override
  String get actionSuccess => 'Success';

  @override
  String get renewalPriceLabel => 'Next Renewal Regular Price (Optional)';

  @override
  String get renewalPriceHint =>
      'e.g. Black Friday \$99 first year, \$199 next renewal';

  @override
  String get voucherAmountLabel =>
      'Per-Cycle Voucher / Credit Offset (Optional)';

  @override
  String get voucherAmountHint =>
      'e.g. ¥300 monthly voucher offset; net out-of-pocket is tracked';

  @override
  String voucherDeductedBadge(String amount) {
    return 'Voucher -$amount';
  }

  @override
  String nextRenewalPriceBadge(String amount) {
    return 'Renews at $amount';
  }

  @override
  String get recordInitialPaymentLabel =>
      'Also log initial payment in billing history';

  @override
  String get fetchIconTooltip => 'Fetch product logo from official website';

  @override
  String get addPaymentMethod => 'Add Payment Method';

  @override
  String get manageCategories => 'Manage Categories';

  @override
  String get managePaymentMethods => 'Manage Payment Methods';

  @override
  String get addCategory => 'Add Category';

  @override
  String get paymentMethodTypeLabel => 'Payment Type';

  @override
  String get jumpToToday => 'Today';

  @override
  String get selectYearMonth => 'Select Year & Month';

  @override
  String get autoRecalculate => 'Auto';

  @override
  String itemsCount(int count) {
    return '$count items';
  }
}
