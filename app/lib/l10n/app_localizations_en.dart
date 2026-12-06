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
  String get oneTimeBuyout => 'One-Time / Prepaid';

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
      'Tap below to add from 80+ curated presets or create a custom entry. Works 100% offline.';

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
  String get syncModeWebdav => 'WebDAV Sync';

  @override
  String get syncModeWebdavDesc =>
      'Sync across devices via Jianguoyun, Synology WebDAV, or Nextcloud without Docker.';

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

  @override
  String get webdavServerUrl => 'WebDAV URL';

  @override
  String get webdavUrlHint =>
      'e.g. https://dav.jianguoyun.com/dav or Synology WebDAV URL';

  @override
  String get webdavRemoteDir => 'Remote Folder';

  @override
  String get webdavPasswordHint => 'App-specific password / token';

  @override
  String get webdavSaveAndSync => 'Save & Sync Now';

  @override
  String get webdavDisconnect => 'Disconnect WebDAV';

  @override
  String webdavConnectedLabel(String user, String dir) {
    return 'WebDAV connected: $user ($dir)';
  }

  @override
  String get webdavSyncedBadge => 'WebDAV Synced';

  @override
  String get smartIntegrationsSection => 'Smart Import & Server Add-ons';

  @override
  String get nasNotifiersTitle =>
      'NAS Multi-Channel Push (Bark / Webhook / Email)';

  @override
  String get nasNotifiersDesc =>
      'Configure renewal alerts and 1st-of-month billing summary emails';

  @override
  String get aiConfigTitle => 'AI Receipt & Screenshot Recognition';

  @override
  String get aiConfigDesc =>
      'Supports DeepSeek, OpenAI, Gemini, and local Ollama';

  @override
  String get imapScannerTitle => 'NAS IMAP Email Bill Scanner';

  @override
  String get imapScannerDesc =>
      'Periodically scan billing emails read-only into the Draft Inbox';

  @override
  String get nasRequiredNotice =>
      'This feature runs on your self-hosted NAS server. Connect your NAS in Settings first.';

  @override
  String get goToSettings => 'Go to Settings';

  @override
  String get addNotifierChannel => 'Add Push Channel';

  @override
  String get editNotifierChannel => 'Edit Push Channel';

  @override
  String get sendMonthlySummaryNow => 'Send Monthly Summary Now';

  @override
  String monthlySummarySent(int count) {
    return 'Monthly summary sent to $count channel(s)';
  }

  @override
  String get notifierTypeLabel => 'Channel Type';

  @override
  String get notifierNameLabel => 'Channel Name';

  @override
  String get notifierEnabledLabel => 'Enable this channel';

  @override
  String get monthlySummaryEnabledLabel => 'Send 1st-of-month billing summary';

  @override
  String get testPushButton => 'Test Push';

  @override
  String get testPushSuccess => 'Test notification delivered';

  @override
  String get noNotifiersYet => 'No push channels configured yet';

  @override
  String get barkServerUrlLabel => 'Bark Server URL';

  @override
  String get barkDeviceKeyLabel => 'Bark Device Key';

  @override
  String get barkGroupLabel => 'Notification Group';

  @override
  String get webhookPresetLabel => 'Webhook Preset';

  @override
  String get webhookUrlLabel => 'Webhook URL';

  @override
  String get webhookSecretLabel => 'Bearer Secret (Optional)';

  @override
  String get telegramChatIdLabel => 'Telegram Chat ID';

  @override
  String get smtpHostLabel => 'SMTP Host';

  @override
  String get smtpPortLabel => 'Port';

  @override
  String get smtpUsernameLabel => 'Username';

  @override
  String get smtpPasswordLabel => 'Password / App Password';

  @override
  String get smtpPasswordKeepHint =>
      'Secret saved; leave blank to keep existing';

  @override
  String get smtpFromLabel => 'From Address';

  @override
  String get smtpToLabel => 'To Addresses (comma-separated)';

  @override
  String get smtpUseTlsLabel => 'Use TLS / STARTTLS';

  @override
  String get aiProviderPresetLabel => 'Quick Provider Presets';

  @override
  String get aiBaseUrlLabel => 'OpenAI-Compatible Base URL';

  @override
  String get aiApiKeyLabel => 'API Key (optional for local Ollama)';

  @override
  String get aiModelLabel => 'Model Name';

  @override
  String get aiTestConnection => 'Test Connection';

  @override
  String get aiSaveConfig => 'Save AI Config';

  @override
  String get aiNotConfiguredHint =>
      'AI model not configured: vision models are required for screenshots, while plain text works offline via local rules.';

  @override
  String get aiOfflineFallbackHint =>
      'No AI API configured — text will be parsed offline using local rules';

  @override
  String get aiImportTitle => 'AI Smart Bill Import';

  @override
  String get aiInputTextTab => 'Bill Text';

  @override
  String get aiInputImageTab => 'Screenshot';

  @override
  String get aiPasteTextHint =>
      'Paste Alipay/WeChat/Apple receipt text, SMS alerts, or invoice details...';

  @override
  String get aiPickImageButton => 'Choose Receipt Screenshot';

  @override
  String get aiChangeImageButton => 'Change Screenshot';

  @override
  String get aiAnalyzeButton => 'Analyze & Extract';

  @override
  String get aiAnalyzing => 'Analyzing...';

  @override
  String get aiResultTitle => 'Extracted Preview';

  @override
  String aiConfidenceLabel(int percent) {
    return 'Confidence $percent%';
  }

  @override
  String get aiApplyToForm => 'Prefill Subscription Form';

  @override
  String get aiModeBadgeModel => 'AI Model';

  @override
  String get aiModeBadgeLocal => 'Local Rules';

  @override
  String get imapPresetsLabel => 'Common Email Presets';

  @override
  String get imapEnableLabel => 'Enable Scheduled Read-Only Scan';

  @override
  String get imapHostLabel => 'IMAP Host';

  @override
  String get imapPortLabel => 'IMAP Port';

  @override
  String get imapTlsLabel => 'Use SSL/TLS (993)';

  @override
  String get imapUsernameLabel => 'Email Address';

  @override
  String get imapPasswordLabel => 'App Password (not login password)';

  @override
  String get imapPasswordKeepHint =>
      'Password saved; leave blank to keep existing';

  @override
  String get imapMailboxLabel => 'Mailbox Folder';

  @override
  String get imapIntervalLabel => 'Scan Interval (minutes)';

  @override
  String get imapLookbackLabel => 'Lookback Days';

  @override
  String get imapFiltersLabel =>
      'Sender Filters (comma-separated, empty = all)';

  @override
  String get imapFiltersHint =>
      'e.g. apple.com, stripe.com, paypal.com, alipay.com';

  @override
  String get imapSaveConfig => 'Save IMAP Config';

  @override
  String get imapScanNow => 'Scan Now (Read-Only)';

  @override
  String imapScanResult(int scanned, int created) {
    return 'Scanned $scanned email(s), created $created draft(s)';
  }

  @override
  String imapLastScanLabel(String time) {
    return 'Last scan: $time';
  }

  @override
  String get draftInboxTitle => 'Subscription Draft Inbox';

  @override
  String get draftInboxEmpty => 'No pending subscription drafts';

  @override
  String get draftInboxEmptyDesc =>
      'Once NAS IMAP read-only scanning is enabled, detected billing receipts will appear here for your review.';

  @override
  String get draftReviewImport => 'Review & Add';

  @override
  String get draftDismiss => 'Dismiss';

  @override
  String get draftSourceSender => 'Sender';

  @override
  String get draftReceivedDate => 'Received';

  @override
  String get draftSubject => 'Subject';

  @override
  String draftPendingBadge(int count) {
    return '$count pending';
  }

  @override
  String get multiTierToggleTitle => 'Multi-Tier Membership Queue';

  @override
  String get multiTierToggleSubtitle =>
      'For stacked tiers (e.g. SVIP includes VIP); renewing a higher tier auto-defers lower tiers';

  @override
  String get multiTierOrderHint =>
      'Order from highest to lowest priority; lower tiers relay automatically after higher ones expire';

  @override
  String get addTierButton => 'Add Tier';

  @override
  String get tierNameLabel => 'Tier Name (e.g. SVIP)';

  @override
  String get tierExpiresAtLabel => 'Expires On';

  @override
  String get tierDeferOnHigherLabel => 'Defer on higher tier renewal';

  @override
  String get tierNotifyLabel => 'Expiry/Downgrade Alert';

  @override
  String get tierQuickPresetsLabel => 'Quick Tiers:';

  @override
  String get tierMoveUpTooltip => 'Move up (higher priority)';

  @override
  String get tierMoveDownTooltip => 'Move down (lower priority)';

  @override
  String get tierTimelineTitle => 'Membership Tier Timeline';

  @override
  String get tierRenewAction => 'Renew / Extend';

  @override
  String get tierStateActive => 'Active';

  @override
  String tierStateQueuedDays(int days) {
    return 'Relay +${days}d';
  }

  @override
  String get tierStateCovered => 'Covered by higher tier';

  @override
  String get tierStateExpired => 'Expired';

  @override
  String tierActiveBadge(String tier) {
    return 'Active: $tier';
  }

  @override
  String tierDowngradeSubtitle(String tier, String nextTier) {
    return '$tier expires → downgrades to $nextTier';
  }

  @override
  String tierFinalExpirySubtitle(String tier) {
    return '$tier expires (all benefits end)';
  }

  @override
  String tierListSummaryTwo(
    String activeTier,
    String activeDate,
    String nextTier,
    String nextDate,
  ) {
    return '$activeTier to $activeDate · $nextTier to $nextDate';
  }

  @override
  String tierListSummaryMany(
    String activeTier,
    String activeDate,
    int count,
    String finalDate,
  ) {
    return '$activeTier to $activeDate · $count tiers · ends $finalDate';
  }

  @override
  String get tierRenewSheetTitle => 'Renew / Extend Tier';

  @override
  String get tierRenewSelectTier => 'Tier to Extend';

  @override
  String get tierRenewDuration => 'Duration';

  @override
  String get tierRenewCustomDays => 'Custom Days';

  @override
  String get tierRenewActualAmount => 'Actual Amount Paid';

  @override
  String get tierRenewActualAmountHint =>
      'Enter 0 for free promo or joint-bundle gifts';

  @override
  String get tierRenewNoteHint => 'Note (e.g. Tencent Video + JD PLUS bundle)';

  @override
  String get tierRenewPreviewTitle => 'Deferral Preview';

  @override
  String get tierRenewDeferredTag => 'Deferred';

  @override
  String get tierRenewConfirm => 'Confirm & Record';

  @override
  String get tierRenewSuccessSnack =>
      'Tier durations updated & payment recorded';

  @override
  String get tierDuration1Month => '+1 Month';

  @override
  String get tierDuration3Months => '+3 Months';

  @override
  String get tierDuration1Year => '+1 Year';

  @override
  String get tierDurationCustom => 'Custom Days';

  @override
  String tierDaysRemaining(int days) {
    return '${days}d left';
  }

  @override
  String get tierSyncPrimaryDateAction => 'Sync to primary date';

  @override
  String get enableRenewalPriceSwitch => 'Intro Price / Renewal Rate';

  @override
  String get enableVoucherSwitch => 'Per-Cycle Voucher / Credit';

  @override
  String get oneTimePrepaidHint =>
      'For buyouts or prepaid/bundle cards: excluded from monthly spend; tracks expiry & top-ups';

  @override
  String get multiTierCycleHint =>
      'Multi-tier active: cycle is only for monthly cost estimate; expiry dates follow the tier queue below';

  @override
  String datesManagedByTiersHint(String summary) {
    return 'Expiry & downgrade dates managed by tiers above: $summary';
  }

  @override
  String get matchingPresetsHint => 'Matching presets (tap to auto-fill)';

  @override
  String get verifyNasData => 'Inspect Cloud Data';

  @override
  String get nasCloudDataTitle => 'NAS Cloud Data Verification';

  @override
  String nasCloudSummary(
    int version,
    int subs,
    int active,
    int records,
    int categories,
  ) {
    return 'Server v$version · $subs subscriptions ($active active) · $records billing records · $categories categories';
  }

  @override
  String get nasLastSyncAt => 'Last Sync';

  @override
  String get nasServerVersion => 'Sync Version';

  @override
  String nasPendingUploads(int count) {
    return '$count pending upload(s)';
  }

  @override
  String get nasAllUploaded => 'All local changes uploaded';

  @override
  String get nasNoRemoteSubscriptions =>
      'No subscriptions stored on the NAS yet';

  @override
  String get icsSetupGuideTitle => 'How to Subscribe on Windows / macOS / iOS';

  @override
  String icsSetupGuideBody(String url) {
    return 'Your .ics feed URL:\n$url\n\n1. Windows (New Outlook / Win11 Calendar):\nOpen Calendar → Add calendar → Subscribe from web → Paste URL.\nNote: New Outlook fetches feeds via Microsoft cloud servers, so it requires a public HTTPS URL. LAN (192.168.x.x) or Tailscale (100.x.x.x) URLs will not be reachable from Microsoft servers.\n\n2. Windows with LAN / Tailscale Private IP:\n• Mozilla Thunderbird: Calendar tab → New Calendar → On the Network → Paste this .ics URL (connects directly from your PC).\n• Classic Outlook Desktop: Account Settings → Internet Calendars → New → Paste URL.\n• Or open the URL in a browser to download the .ics file and double-click to import once.\n\n3. iPhone / macOS Calendar:\n• iOS: Settings → Apps → Calendar → Calendar Accounts → Add Account → Other → Add Subscribed Calendar.\n• macOS: Calendar app → File → New Calendar Subscription (Cmd+Opt+S) → Paste URL.';
  }
}
