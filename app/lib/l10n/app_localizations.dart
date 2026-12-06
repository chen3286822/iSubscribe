import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'iSubscribe'**
  String get appTitle;

  /// No description provided for @navDashboard.
  ///
  /// In zh, this message translates to:
  /// **'总览'**
  String get navDashboard;

  /// No description provided for @navSubscriptions.
  ///
  /// In zh, this message translates to:
  /// **'订阅'**
  String get navSubscriptions;

  /// No description provided for @navCalendar.
  ///
  /// In zh, this message translates to:
  /// **'日历'**
  String get navCalendar;

  /// No description provided for @navAnalytics.
  ///
  /// In zh, this message translates to:
  /// **'统计'**
  String get navAnalytics;

  /// No description provided for @navSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get navSettings;

  /// No description provided for @syncOfflineBadge.
  ///
  /// In zh, this message translates to:
  /// **'纯本地离线'**
  String get syncOfflineBadge;

  /// No description provided for @syncConnectedBadge.
  ///
  /// In zh, this message translates to:
  /// **'NAS 已同步'**
  String get syncConnectedBadge;

  /// No description provided for @syncingBadge.
  ///
  /// In zh, this message translates to:
  /// **'同步中...'**
  String get syncingBadge;

  /// No description provided for @syncErrorBadge.
  ///
  /// In zh, this message translates to:
  /// **'同步异常'**
  String get syncErrorBadge;

  /// No description provided for @monthlySpend.
  ///
  /// In zh, this message translates to:
  /// **'本月预计支出'**
  String get monthlySpend;

  /// No description provided for @annualTotal.
  ///
  /// In zh, this message translates to:
  /// **'年度总计'**
  String get annualTotal;

  /// No description provided for @activeCountLabel.
  ///
  /// In zh, this message translates to:
  /// **'活跃订阅'**
  String get activeCountLabel;

  /// No description provided for @trialCountSuffix.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项试用中'**
  String trialCountSuffix(int count);

  /// No description provided for @myShareOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅看我分摊'**
  String get myShareOnly;

  /// No description provided for @fullBillPrice.
  ///
  /// In zh, this message translates to:
  /// **'看账单总价'**
  String get fullBillPrice;

  /// No description provided for @monthlyBudget.
  ///
  /// In zh, this message translates to:
  /// **'月度预算'**
  String get monthlyBudget;

  /// No description provided for @budgetUsedPercent.
  ///
  /// In zh, this message translates to:
  /// **'已用 {percent}%'**
  String budgetUsedPercent(String percent);

  /// No description provided for @noBudgetSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置月度预算'**
  String get noBudgetSet;

  /// No description provided for @upcomingRenewals.
  ///
  /// In zh, this message translates to:
  /// **'即将扣费与到期'**
  String get upcomingRenewals;

  /// No description provided for @noUpcomingRenewals.
  ///
  /// In zh, this message translates to:
  /// **'近期暂无即将扣费的订阅'**
  String get noUpcomingRenewals;

  /// No description provided for @trialEndingBadge.
  ///
  /// In zh, this message translates to:
  /// **'试用期预警'**
  String get trialEndingBadge;

  /// No description provided for @autoRenew.
  ///
  /// In zh, this message translates to:
  /// **'自动续费'**
  String get autoRenew;

  /// No description provided for @manualRenew.
  ///
  /// In zh, this message translates to:
  /// **'手动续费'**
  String get manualRenew;

  /// No description provided for @oneTimeBuyout.
  ///
  /// In zh, this message translates to:
  /// **'买断制'**
  String get oneTimeBuyout;

  /// No description provided for @recurringSub.
  ///
  /// In zh, this message translates to:
  /// **'循环订阅'**
  String get recurringSub;

  /// No description provided for @trialSub.
  ///
  /// In zh, this message translates to:
  /// **'试用期'**
  String get trialSub;

  /// No description provided for @dueToday.
  ///
  /// In zh, this message translates to:
  /// **'今天到期'**
  String get dueToday;

  /// No description provided for @dueInDays.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天后'**
  String dueInDays(int days);

  /// No description provided for @overdueDays.
  ///
  /// In zh, this message translates to:
  /// **'已过 {days} 天'**
  String overdueDays(int days);

  /// No description provided for @addSubscription.
  ///
  /// In zh, this message translates to:
  /// **'新增订阅'**
  String get addSubscription;

  /// No description provided for @editSubscription.
  ///
  /// In zh, this message translates to:
  /// **'编辑订阅'**
  String get editSubscription;

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索订阅、模板或备注...'**
  String get searchHint;

  /// No description provided for @allFilter.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get allFilter;

  /// No description provided for @statusActive.
  ///
  /// In zh, this message translates to:
  /// **'生效中'**
  String get statusActive;

  /// No description provided for @statusPaused.
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get statusPaused;

  /// No description provided for @statusCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get statusCancelled;

  /// No description provided for @statusExpired.
  ///
  /// In zh, this message translates to:
  /// **'已过期'**
  String get statusExpired;

  /// No description provided for @noSubscriptionsYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有订阅记录'**
  String get noSubscriptionsYet;

  /// No description provided for @noSubscriptionsDesc.
  ///
  /// In zh, this message translates to:
  /// **'点击下方按钮，从 50+ 常见服务模板或自定义添加你的第一条订阅（纯离线即可使用）。'**
  String get noSubscriptionsDesc;

  /// No description provided for @choosePreset.
  ///
  /// In zh, this message translates to:
  /// **'从预设模板选择'**
  String get choosePreset;

  /// No description provided for @customCreate.
  ///
  /// In zh, this message translates to:
  /// **'自定义创建'**
  String get customCreate;

  /// No description provided for @allPresets.
  ///
  /// In zh, this message translates to:
  /// **'全部模板'**
  String get allPresets;

  /// No description provided for @subscriptionDetails.
  ///
  /// In zh, this message translates to:
  /// **'订阅详情'**
  String get subscriptionDetails;

  /// No description provided for @recordPaymentNow.
  ///
  /// In zh, this message translates to:
  /// **'记录本次扣费'**
  String get recordPaymentNow;

  /// No description provided for @paymentRecordedSnack.
  ///
  /// In zh, this message translates to:
  /// **'已生成扣费流水并推进下次扣费日'**
  String get paymentRecordedSnack;

  /// No description provided for @pauseSubscription.
  ///
  /// In zh, this message translates to:
  /// **'暂停订阅'**
  String get pauseSubscription;

  /// No description provided for @resumeSubscription.
  ///
  /// In zh, this message translates to:
  /// **'恢复生效'**
  String get resumeSubscription;

  /// No description provided for @deleteSubscription.
  ///
  /// In zh, this message translates to:
  /// **'删除订阅'**
  String get deleteSubscription;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认删除订阅？'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'将保留墓碑标记用于多端同步，并在本地列表中移除「{name}」。'**
  String deleteConfirmBody(String name);

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get edit;

  /// No description provided for @priceAndShareCard.
  ///
  /// In zh, this message translates to:
  /// **'费用与 AA 分摊'**
  String get priceAndShareCard;

  /// No description provided for @billTotal.
  ///
  /// In zh, this message translates to:
  /// **'账单总价'**
  String get billTotal;

  /// No description provided for @myShare.
  ///
  /// In zh, this message translates to:
  /// **'我的分摊'**
  String get myShare;

  /// No description provided for @carpoolSeatsInfo.
  ///
  /// In zh, this message translates to:
  /// **'{my}/{total} 席 · 家庭车/拼车'**
  String carpoolSeatsInfo(int my, int total);

  /// No description provided for @carpoolMembers.
  ///
  /// In zh, this message translates to:
  /// **'拼车成员收款追踪'**
  String get carpoolMembers;

  /// No description provided for @addMember.
  ///
  /// In zh, this message translates to:
  /// **'添加车友'**
  String get addMember;

  /// No description provided for @memberPaid.
  ///
  /// In zh, this message translates to:
  /// **'已收款'**
  String get memberPaid;

  /// No description provided for @memberUnpaid.
  ///
  /// In zh, this message translates to:
  /// **'待收款'**
  String get memberUnpaid;

  /// No description provided for @billingHistory.
  ///
  /// In zh, this message translates to:
  /// **'扣费历史流水'**
  String get billingHistory;

  /// No description provided for @noBillingHistory.
  ///
  /// In zh, this message translates to:
  /// **'暂无扣费流水，点击上方「记录本次扣费」留存当次金额与汇率快照。'**
  String get noBillingHistory;

  /// No description provided for @buyoutAmortization.
  ///
  /// In zh, this message translates to:
  /// **'买断摊销参考'**
  String get buyoutAmortization;

  /// No description provided for @perDay.
  ///
  /// In zh, this message translates to:
  /// **'/天'**
  String get perDay;

  /// No description provided for @perMonth.
  ///
  /// In zh, this message translates to:
  /// **'/月'**
  String get perMonth;

  /// No description provided for @perYear.
  ///
  /// In zh, this message translates to:
  /// **'/年'**
  String get perYear;

  /// No description provided for @perWeek.
  ///
  /// In zh, this message translates to:
  /// **'/周'**
  String get perWeek;

  /// No description provided for @nameLabel.
  ///
  /// In zh, this message translates to:
  /// **'服务名称'**
  String get nameLabel;

  /// No description provided for @priceLabel.
  ///
  /// In zh, this message translates to:
  /// **'账单总金额'**
  String get priceLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In zh, this message translates to:
  /// **'币种'**
  String get currencyLabel;

  /// No description provided for @typeLabel.
  ///
  /// In zh, this message translates to:
  /// **'订阅类型'**
  String get typeLabel;

  /// No description provided for @renewalModeLabel.
  ///
  /// In zh, this message translates to:
  /// **'续费方式'**
  String get renewalModeLabel;

  /// No description provided for @cycleCountLabel.
  ///
  /// In zh, this message translates to:
  /// **'每'**
  String get cycleCountLabel;

  /// No description provided for @cycleUnitLabel.
  ///
  /// In zh, this message translates to:
  /// **'周期单位'**
  String get cycleUnitLabel;

  /// No description provided for @unitDay.
  ///
  /// In zh, this message translates to:
  /// **'天'**
  String get unitDay;

  /// No description provided for @unitWeek.
  ///
  /// In zh, this message translates to:
  /// **'周'**
  String get unitWeek;

  /// No description provided for @unitMonth.
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get unitMonth;

  /// No description provided for @unitYear.
  ///
  /// In zh, this message translates to:
  /// **'年'**
  String get unitYear;

  /// No description provided for @unitOnce.
  ///
  /// In zh, this message translates to:
  /// **'一次性'**
  String get unitOnce;

  /// No description provided for @startDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'开始/购买日期'**
  String get startDateLabel;

  /// No description provided for @nextBillingDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'下次扣费日期'**
  String get nextBillingDateLabel;

  /// No description provided for @endDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'有效期/结束日（可选）'**
  String get endDateLabel;

  /// No description provided for @trialEndDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'试用结束日期'**
  String get trialEndDateLabel;

  /// No description provided for @isSharedLabel.
  ///
  /// In zh, this message translates to:
  /// **'家庭车 / 拼车 AA 分摊'**
  String get isSharedLabel;

  /// No description provided for @totalSeatsLabel.
  ///
  /// In zh, this message translates to:
  /// **'总席位数'**
  String get totalSeatsLabel;

  /// No description provided for @mySeatsLabel.
  ///
  /// In zh, this message translates to:
  /// **'我占席位'**
  String get mySeatsLabel;

  /// No description provided for @customMyShareLabel.
  ///
  /// In zh, this message translates to:
  /// **'自定义我的分摊额（留空则均摊）'**
  String get customMyShareLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In zh, this message translates to:
  /// **'所属分类'**
  String get categoryLabel;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In zh, this message translates to:
  /// **'付款方式'**
  String get paymentMethodLabel;

  /// No description provided for @remindDaysLabel.
  ///
  /// In zh, this message translates to:
  /// **'提前提醒天数'**
  String get remindDaysLabel;

  /// No description provided for @notifyEnabledLabel.
  ///
  /// In zh, this message translates to:
  /// **'开启本地扣费提醒'**
  String get notifyEnabledLabel;

  /// No description provided for @urlLabel.
  ///
  /// In zh, this message translates to:
  /// **'官网 / 退订链接（可选）'**
  String get urlLabel;

  /// No description provided for @notesLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注（可选）'**
  String get notesLabel;

  /// No description provided for @calendarTitle.
  ///
  /// In zh, this message translates to:
  /// **'扣费日历'**
  String get calendarTitle;

  /// No description provided for @selectedDayTotal.
  ///
  /// In zh, this message translates to:
  /// **'当日合计'**
  String get selectedDayTotal;

  /// No description provided for @noEventsOnDay.
  ///
  /// In zh, this message translates to:
  /// **'这一天没有待扣费或试用期到期项'**
  String get noEventsOnDay;

  /// No description provided for @analyticsTitle.
  ///
  /// In zh, this message translates to:
  /// **'消费分析'**
  String get analyticsTitle;

  /// No description provided for @categoryBreakdown.
  ///
  /// In zh, this message translates to:
  /// **'分类占比（月均）'**
  String get categoryBreakdown;

  /// No description provided for @paymentBreakdown.
  ///
  /// In zh, this message translates to:
  /// **'付款方式分布'**
  String get paymentBreakdown;

  /// No description provided for @monthlyTrend.
  ///
  /// In zh, this message translates to:
  /// **'近 6 个月扣费趋势'**
  String get monthlyTrend;

  /// No description provided for @actualHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史流水'**
  String get actualHistory;

  /// No description provided for @projectedSpend.
  ///
  /// In zh, this message translates to:
  /// **'预估'**
  String get projectedSpend;

  /// No description provided for @buyoutRanking.
  ///
  /// In zh, this message translates to:
  /// **'一次性买断日均摊销'**
  String get buyoutRanking;

  /// No description provided for @noBuyouts.
  ///
  /// In zh, this message translates to:
  /// **'暂无一次性买断项目'**
  String get noBuyouts;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @syncSection.
  ///
  /// In zh, this message translates to:
  /// **'数据与云同步'**
  String get syncSection;

  /// No description provided for @syncModeLocal.
  ///
  /// In zh, this message translates to:
  /// **'完全离线模式（默认）'**
  String get syncModeLocal;

  /// No description provided for @syncModeLocalDesc.
  ///
  /// In zh, this message translates to:
  /// **'全部数据仅保存在本机 SQLite，无需任何账号或网络，适合纯本地记录或分享试用。'**
  String get syncModeLocalDesc;

  /// No description provided for @syncModeNas.
  ///
  /// In zh, this message translates to:
  /// **'自托管 NAS 服务端（Go Docker）'**
  String get syncModeNas;

  /// No description provided for @syncModeNasDesc.
  ///
  /// In zh, this message translates to:
  /// **'连接你在 NAS 部署的轻量服务端，支持 iPhone / Windows / macOS 增量同步与 .ics 日历订阅。'**
  String get syncModeNasDesc;

  /// No description provided for @syncModeWebdav.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 网盘同步（Phase 2）'**
  String get syncModeWebdav;

  /// No description provided for @syncModeWebdavDesc.
  ///
  /// In zh, this message translates to:
  /// **'将在 Phase 2 支持坚果云、群晖 WebDAV 与 Nextcloud。'**
  String get syncModeWebdavDesc;

  /// No description provided for @nasServerUrl.
  ///
  /// In zh, this message translates to:
  /// **'NAS 服务器地址'**
  String get nasServerUrl;

  /// No description provided for @nasUrlHint.
  ///
  /// In zh, this message translates to:
  /// **'例如 http://100.x.x.x:8080 或 https://sub.example.com'**
  String get nasUrlHint;

  /// No description provided for @testConnection.
  ///
  /// In zh, this message translates to:
  /// **'测试连接'**
  String get testConnection;

  /// No description provided for @usernameOrEmail.
  ///
  /// In zh, this message translates to:
  /// **'用户名或邮箱'**
  String get usernameOrEmail;

  /// No description provided for @usernameLabel.
  ///
  /// In zh, this message translates to:
  /// **'用户名'**
  String get usernameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get passwordLabel;

  /// No description provided for @login.
  ///
  /// In zh, this message translates to:
  /// **'登录并同步'**
  String get login;

  /// No description provided for @register.
  ///
  /// In zh, this message translates to:
  /// **'注册账号并同步'**
  String get register;

  /// No description provided for @logout.
  ///
  /// In zh, this message translates to:
  /// **'退出 NAS 登录'**
  String get logout;

  /// No description provided for @syncNow.
  ///
  /// In zh, this message translates to:
  /// **'立即同步'**
  String get syncNow;

  /// No description provided for @icsCalendarUrl.
  ///
  /// In zh, this message translates to:
  /// **'系统日历订阅链接 (.ics)'**
  String get icsCalendarUrl;

  /// No description provided for @copyLink.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get copyLink;

  /// No description provided for @resetLink.
  ///
  /// In zh, this message translates to:
  /// **'重置链接'**
  String get resetLink;

  /// No description provided for @copiedToClipboard.
  ///
  /// In zh, this message translates to:
  /// **'已复制到剪贴板'**
  String get copiedToClipboard;

  /// No description provided for @preferencesSection.
  ///
  /// In zh, this message translates to:
  /// **'币种、预算与汇率'**
  String get preferencesSection;

  /// No description provided for @baseCurrency.
  ///
  /// In zh, this message translates to:
  /// **'主统计币种'**
  String get baseCurrency;

  /// No description provided for @refreshRates.
  ///
  /// In zh, this message translates to:
  /// **'刷新在线汇率'**
  String get refreshRates;

  /// No description provided for @customRatesTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义汇率覆写'**
  String get customRatesTitle;

  /// No description provided for @categoriesAndPayments.
  ///
  /// In zh, this message translates to:
  /// **'分类与付款方式管理'**
  String get categoriesAndPayments;

  /// No description provided for @dataTransferSection.
  ///
  /// In zh, this message translates to:
  /// **'备份、导入与导出'**
  String get dataTransferSection;

  /// No description provided for @exportJson.
  ///
  /// In zh, this message translates to:
  /// **'导出完整备份 (JSON)'**
  String get exportJson;

  /// No description provided for @importJson.
  ///
  /// In zh, this message translates to:
  /// **'从备份恢复 (JSON)'**
  String get importJson;

  /// No description provided for @exportCsv.
  ///
  /// In zh, this message translates to:
  /// **'导出表格 (CSV)'**
  String get exportCsv;

  /// No description provided for @importCsv.
  ///
  /// In zh, this message translates to:
  /// **'从 CSV 导入'**
  String get importCsv;

  /// No description provided for @securitySection.
  ///
  /// In zh, this message translates to:
  /// **'隐私与安全'**
  String get securitySection;

  /// No description provided for @appLockTitle.
  ///
  /// In zh, this message translates to:
  /// **'启动密码 / 生物识别锁'**
  String get appLockTitle;

  /// No description provided for @setPinCode.
  ///
  /// In zh, this message translates to:
  /// **'设置 4 位解锁 PIN 码'**
  String get setPinCode;

  /// No description provided for @enterPinToUnlock.
  ///
  /// In zh, this message translates to:
  /// **'输入 PIN 码以解锁 iSubscribe'**
  String get enterPinToUnlock;

  /// No description provided for @unlockWithBiometrics.
  ///
  /// In zh, this message translates to:
  /// **'使用 Face ID / 指纹解锁'**
  String get unlockWithBiometrics;

  /// No description provided for @privacyMaskTitle.
  ///
  /// In zh, this message translates to:
  /// **'默认隐藏首页金额'**
  String get privacyMaskTitle;

  /// No description provided for @appearanceSection.
  ///
  /// In zh, this message translates to:
  /// **'外观与语言'**
  String get appearanceSection;

  /// No description provided for @themeMode.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get themeMode;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色模式'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色模式'**
  String get themeDark;

  /// No description provided for @languageLabel.
  ///
  /// In zh, this message translates to:
  /// **'界面语言'**
  String get languageLabel;

  /// No description provided for @langZh.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get langZh;

  /// No description provided for @langEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get langEn;

  /// No description provided for @unlockButton.
  ///
  /// In zh, this message translates to:
  /// **'解锁'**
  String get unlockButton;

  /// No description provided for @wrongPin.
  ///
  /// In zh, this message translates to:
  /// **'PIN 码错误，请重试'**
  String get wrongPin;

  /// No description provided for @actionSuccess.
  ///
  /// In zh, this message translates to:
  /// **'操作成功'**
  String get actionSuccess;

  /// No description provided for @renewalPriceLabel.
  ///
  /// In zh, this message translates to:
  /// **'下次续费原价（首期特价时填写）'**
  String get renewalPriceLabel;

  /// No description provided for @renewalPriceHint.
  ///
  /// In zh, this message translates to:
  /// **'如黑五首年 99，下次恢复 199，则此处填 199'**
  String get renewalPriceHint;

  /// No description provided for @voucherAmountLabel.
  ///
  /// In zh, this message translates to:
  /// **'每期代金券 / 抵扣金额（可选）'**
  String get voucherAmountLabel;

  /// No description provided for @voucherAmountHint.
  ///
  /// In zh, this message translates to:
  /// **'如每月有 300 元代金券抵扣续费，实付按减扣后计入'**
  String get voucherAmountHint;

  /// No description provided for @voucherDeductedBadge.
  ///
  /// In zh, this message translates to:
  /// **'代金券抵扣 {amount}'**
  String voucherDeductedBadge(String amount);

  /// No description provided for @nextRenewalPriceBadge.
  ///
  /// In zh, this message translates to:
  /// **'下次恢复原价 {amount}'**
  String nextRenewalPriceBadge(String amount);

  /// No description provided for @recordInitialPaymentLabel.
  ///
  /// In zh, this message translates to:
  /// **'保存时同步记入首期已付历史流水'**
  String get recordInitialPaymentLabel;

  /// No description provided for @fetchIconTooltip.
  ///
  /// In zh, this message translates to:
  /// **'从官网自动拉取产品图标'**
  String get fetchIconTooltip;

  /// No description provided for @addPaymentMethod.
  ///
  /// In zh, this message translates to:
  /// **'添加付款方式'**
  String get addPaymentMethod;

  /// No description provided for @manageCategories.
  ///
  /// In zh, this message translates to:
  /// **'分类管理'**
  String get manageCategories;

  /// No description provided for @managePaymentMethods.
  ///
  /// In zh, this message translates to:
  /// **'付款方式管理'**
  String get managePaymentMethods;

  /// No description provided for @addCategory.
  ///
  /// In zh, this message translates to:
  /// **'添加分类'**
  String get addCategory;

  /// No description provided for @paymentMethodTypeLabel.
  ///
  /// In zh, this message translates to:
  /// **'付款方式类型'**
  String get paymentMethodTypeLabel;

  /// No description provided for @jumpToToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get jumpToToday;

  /// No description provided for @selectYearMonth.
  ///
  /// In zh, this message translates to:
  /// **'选择年月'**
  String get selectYearMonth;

  /// No description provided for @autoRecalculate.
  ///
  /// In zh, this message translates to:
  /// **'自动推算'**
  String get autoRecalculate;

  /// No description provided for @itemsCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项'**
  String itemsCount(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
