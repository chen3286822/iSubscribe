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
  /// **'买断 / 囤卡'**
  String get oneTimeBuyout;

  /// No description provided for @recurringSub.
  ///
  /// In zh, this message translates to:
  /// **'周期订阅'**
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
  /// **'点击下方按钮，从 80+ 常见服务模板或自定义添加你的第一条订阅（纯离线即可使用）。'**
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
  /// **'WebDAV 网盘同步'**
  String get syncModeWebdav;

  /// No description provided for @syncModeWebdavDesc.
  ///
  /// In zh, this message translates to:
  /// **'兼容坚果云、群晖 WebDAV 与 Nextcloud，无需部署 Docker 即可多端同步。'**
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

  /// No description provided for @icloudCalendarTitle.
  ///
  /// In zh, this message translates to:
  /// **'写入 iCloud 日历'**
  String get icloudCalendarTitle;

  /// No description provided for @icloudCalendarSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'在 iCloud 单独创建一个「iSubscribe」日历，把本机算出的未来扣费日写进去，提醒沿用每条订阅的提前提醒。不访问 NAS。关闭后会删除这个日历，其他日历不受影响。'**
  String get icloudCalendarSubtitle;

  /// No description provided for @icloudCalendarRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'停止写入并删除日历'**
  String get icloudCalendarRemoveTitle;

  /// No description provided for @icloudCalendarRemoveBody.
  ///
  /// In zh, this message translates to:
  /// **'将从 iCloud 删除「iSubscribe」日历，以及里面由本 App 写入的扣费日程。你的其他日历不会受影响。'**
  String get icloudCalendarRemoveBody;

  /// No description provided for @icloudCalendarSyncedAt.
  ///
  /// In zh, this message translates to:
  /// **'上次写入：{time}'**
  String icloudCalendarSyncedAt(String time);

  /// No description provided for @icloudCalendarSyncNow.
  ///
  /// In zh, this message translates to:
  /// **'立即更新'**
  String get icloudCalendarSyncNow;

  /// No description provided for @icloudCalendarErrorPermission.
  ///
  /// In zh, this message translates to:
  /// **'没有日历完整访问权限。请在系统设置里允许 iSubscribe 完全访问日历后，才能写入和删除这个日历。'**
  String get icloudCalendarErrorPermission;

  /// No description provided for @icloudCalendarErrorNoIcloud.
  ///
  /// In zh, this message translates to:
  /// **'这台设备没有登录 iCloud 日历，暂时无法写入。'**
  String get icloudCalendarErrorNoIcloud;

  /// No description provided for @icloudCalendarErrorFailed.
  ///
  /// In zh, this message translates to:
  /// **'写入 iCloud 日历失败，请稍后再试。'**
  String get icloudCalendarErrorFailed;

  /// No description provided for @icloudCalendarErrorUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前系统不支持写入 iCloud 日历。'**
  String get icloudCalendarErrorUnsupported;

  /// No description provided for @duplicateReviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现重复订阅'**
  String get duplicateReviewTitle;

  /// No description provided for @duplicateReviewBody.
  ///
  /// In zh, this message translates to:
  /// **'这些订阅名称相同，但是各自创建的。合并会把其余几条的扣费记录转到你留下的那条，并删除其余几条。'**
  String get duplicateReviewBody;

  /// No description provided for @duplicateReviewMerge.
  ///
  /// In zh, this message translates to:
  /// **'保留这条，合并其余'**
  String get duplicateReviewMerge;

  /// No description provided for @duplicateReviewDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除这条'**
  String get duplicateReviewDelete;

  /// No description provided for @duplicateReviewKeepAll.
  ///
  /// In zh, this message translates to:
  /// **'这组都保留'**
  String get duplicateReviewKeepAll;

  /// No description provided for @duplicateReviewLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后处理'**
  String get duplicateReviewLater;

  /// No description provided for @duplicateReviewNoDate.
  ///
  /// In zh, this message translates to:
  /// **'没有下次扣费日'**
  String get duplicateReviewNoDate;

  /// No description provided for @duplicateReviewUpdated.
  ///
  /// In zh, this message translates to:
  /// **'更新于 {time}'**
  String duplicateReviewUpdated(String time);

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
  /// **'同时记一笔已付款记录'**
  String get recordInitialPaymentLabel;

  /// No description provided for @recordInitialPaymentSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'适合刚付款开通的新订阅，保存后直接计入「消费分析」历史支出；补录老订阅无需开启'**
  String get recordInitialPaymentSubtitle;

  /// No description provided for @morePricingOptionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'更多费用与记账选项'**
  String get morePricingOptionsTitle;

  /// No description provided for @morePricingOptionsHint.
  ///
  /// In zh, this message translates to:
  /// **'首期特价、代金券、家庭车分摊、已付记账'**
  String get morePricingOptionsHint;

  /// No description provided for @enableCustomMultiTierSwitch.
  ///
  /// In zh, this message translates to:
  /// **'开启多等级顺延会员（如 SVIP 含 VIP）'**
  String get enableCustomMultiTierSwitch;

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

  /// No description provided for @webdavServerUrl.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 地址'**
  String get webdavServerUrl;

  /// No description provided for @webdavUrlHint.
  ///
  /// In zh, this message translates to:
  /// **'例如 https://dav.jianguoyun.com/dav 或群晖 WebDAV 地址'**
  String get webdavUrlHint;

  /// No description provided for @webdavRemoteDir.
  ///
  /// In zh, this message translates to:
  /// **'远程同步目录'**
  String get webdavRemoteDir;

  /// No description provided for @webdavPasswordHint.
  ///
  /// In zh, this message translates to:
  /// **'应用专用密码 / 授权码'**
  String get webdavPasswordHint;

  /// No description provided for @webdavSaveAndSync.
  ///
  /// In zh, this message translates to:
  /// **'保存并立即同步'**
  String get webdavSaveAndSync;

  /// No description provided for @webdavDisconnect.
  ///
  /// In zh, this message translates to:
  /// **'断开 WebDAV'**
  String get webdavDisconnect;

  /// No description provided for @webdavConnectedLabel.
  ///
  /// In zh, this message translates to:
  /// **'已连接 WebDAV：{user} ({dir})'**
  String webdavConnectedLabel(String user, String dir);

  /// No description provided for @webdavSyncedBadge.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 已同步'**
  String get webdavSyncedBadge;

  /// No description provided for @smartIntegrationsSection.
  ///
  /// In zh, this message translates to:
  /// **'智能录入与服务端增强'**
  String get smartIntegrationsSection;

  /// No description provided for @nasNotifiersTitle.
  ///
  /// In zh, this message translates to:
  /// **'NAS 全渠道推送（Bark / Webhook / 邮件）'**
  String get nasNotifiersTitle;

  /// No description provided for @nasNotifiersDesc.
  ///
  /// In zh, this message translates to:
  /// **'配置扣费倒计时推送与每月 1 日月度账单汇总邮件'**
  String get nasNotifiersDesc;

  /// No description provided for @aiConfigTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 截图与账单识别配置'**
  String get aiConfigTitle;

  /// No description provided for @aiConfigDesc.
  ///
  /// In zh, this message translates to:
  /// **'支持 DeepSeek / OpenAI / Gemini / 本地 Ollama'**
  String get aiConfigDesc;

  /// No description provided for @imapScannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'NAS 邮箱账单自动扫描 (IMAP)'**
  String get imapScannerTitle;

  /// No description provided for @imapScannerDesc.
  ///
  /// In zh, this message translates to:
  /// **'定时只读扫描账单邮件并生成待确认订阅草稿箱'**
  String get imapScannerDesc;

  /// No description provided for @nasRequiredNotice.
  ///
  /// In zh, this message translates to:
  /// **'该功能由自托管 NAS 服务端驱动，请先在设置页连接 NAS。'**
  String get nasRequiredNotice;

  /// No description provided for @goToSettings.
  ///
  /// In zh, this message translates to:
  /// **'前往设置'**
  String get goToSettings;

  /// No description provided for @addNotifierChannel.
  ///
  /// In zh, this message translates to:
  /// **'添加推送渠道'**
  String get addNotifierChannel;

  /// No description provided for @editNotifierChannel.
  ///
  /// In zh, this message translates to:
  /// **'编辑推送渠道'**
  String get editNotifierChannel;

  /// No description provided for @sendMonthlySummaryNow.
  ///
  /// In zh, this message translates to:
  /// **'发送本月账单汇总'**
  String get sendMonthlySummaryNow;

  /// No description provided for @monthlySummarySent.
  ///
  /// In zh, this message translates to:
  /// **'已向 {count} 个渠道发送月度账单汇总'**
  String monthlySummarySent(int count);

  /// No description provided for @notifierTypeLabel.
  ///
  /// In zh, this message translates to:
  /// **'渠道类型'**
  String get notifierTypeLabel;

  /// No description provided for @notifierNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'渠道名称'**
  String get notifierNameLabel;

  /// No description provided for @notifierEnabledLabel.
  ///
  /// In zh, this message translates to:
  /// **'启用该推送渠道'**
  String get notifierEnabledLabel;

  /// No description provided for @monthlySummaryEnabledLabel.
  ///
  /// In zh, this message translates to:
  /// **'每月 1 日接收月度账单汇总'**
  String get monthlySummaryEnabledLabel;

  /// No description provided for @testPushButton.
  ///
  /// In zh, this message translates to:
  /// **'测试推送'**
  String get testPushButton;

  /// No description provided for @testPushSuccess.
  ///
  /// In zh, this message translates to:
  /// **'测试通知发送成功'**
  String get testPushSuccess;

  /// No description provided for @noNotifiersYet.
  ///
  /// In zh, this message translates to:
  /// **'尚未配置任何推送渠道'**
  String get noNotifiersYet;

  /// No description provided for @barkServerUrlLabel.
  ///
  /// In zh, this message translates to:
  /// **'Bark 服务器地址'**
  String get barkServerUrlLabel;

  /// No description provided for @barkDeviceKeyLabel.
  ///
  /// In zh, this message translates to:
  /// **'Bark Device Key'**
  String get barkDeviceKeyLabel;

  /// No description provided for @barkGroupLabel.
  ///
  /// In zh, this message translates to:
  /// **'通知分组名称'**
  String get barkGroupLabel;

  /// No description provided for @webhookPresetLabel.
  ///
  /// In zh, this message translates to:
  /// **'Webhook 模板预设'**
  String get webhookPresetLabel;

  /// No description provided for @webhookUrlLabel.
  ///
  /// In zh, this message translates to:
  /// **'Webhook 地址'**
  String get webhookUrlLabel;

  /// No description provided for @webhookSecretLabel.
  ///
  /// In zh, this message translates to:
  /// **'Bearer 密钥（可选）'**
  String get webhookSecretLabel;

  /// No description provided for @telegramChatIdLabel.
  ///
  /// In zh, this message translates to:
  /// **'Telegram Chat ID'**
  String get telegramChatIdLabel;

  /// No description provided for @smtpHostLabel.
  ///
  /// In zh, this message translates to:
  /// **'SMTP 服务器'**
  String get smtpHostLabel;

  /// No description provided for @smtpPortLabel.
  ///
  /// In zh, this message translates to:
  /// **'端口'**
  String get smtpPortLabel;

  /// No description provided for @smtpUsernameLabel.
  ///
  /// In zh, this message translates to:
  /// **'发件账号'**
  String get smtpUsernameLabel;

  /// No description provided for @smtpPasswordLabel.
  ///
  /// In zh, this message translates to:
  /// **'邮箱密码 / 授权码'**
  String get smtpPasswordLabel;

  /// No description provided for @smtpPasswordKeepHint.
  ///
  /// In zh, this message translates to:
  /// **'已保存密钥，留空则保持不变'**
  String get smtpPasswordKeepHint;

  /// No description provided for @smtpFromLabel.
  ///
  /// In zh, this message translates to:
  /// **'发件人地址'**
  String get smtpFromLabel;

  /// No description provided for @smtpToLabel.
  ///
  /// In zh, this message translates to:
  /// **'收件人地址（多个逗号分隔）'**
  String get smtpToLabel;

  /// No description provided for @smtpUseTlsLabel.
  ///
  /// In zh, this message translates to:
  /// **'启用 TLS / STARTTLS 加密'**
  String get smtpUseTlsLabel;

  /// No description provided for @aiProviderPresetLabel.
  ///
  /// In zh, this message translates to:
  /// **'快速填充模型预设'**
  String get aiProviderPresetLabel;

  /// No description provided for @aiBaseUrlLabel.
  ///
  /// In zh, this message translates to:
  /// **'OpenAI 兼容 Base URL'**
  String get aiBaseUrlLabel;

  /// No description provided for @aiApiKeyLabel.
  ///
  /// In zh, this message translates to:
  /// **'API Key（本地 Ollama 可留空）'**
  String get aiApiKeyLabel;

  /// No description provided for @aiModelLabel.
  ///
  /// In zh, this message translates to:
  /// **'模型名称'**
  String get aiModelLabel;

  /// No description provided for @aiTestConnection.
  ///
  /// In zh, this message translates to:
  /// **'测试模型连接'**
  String get aiTestConnection;

  /// No description provided for @aiSaveConfig.
  ///
  /// In zh, this message translates to:
  /// **'保存 AI 配置'**
  String get aiSaveConfig;

  /// No description provided for @aiNotConfiguredHint.
  ///
  /// In zh, this message translates to:
  /// **'尚未配置 AI 模型：图片截图识别需配置视觉模型，纯文本可直接使用本地离线快速解析。'**
  String get aiNotConfiguredHint;

  /// No description provided for @aiOfflineFallbackHint.
  ///
  /// In zh, this message translates to:
  /// **'当前未配置 AI API，将使用本地离线规则解析文本'**
  String get aiOfflineFallbackHint;

  /// No description provided for @aiImportTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 智能识别导入'**
  String get aiImportTitle;

  /// No description provided for @aiInputTextTab.
  ///
  /// In zh, this message translates to:
  /// **'账单文本'**
  String get aiInputTextTab;

  /// No description provided for @aiInputImageTab.
  ///
  /// In zh, this message translates to:
  /// **'扣费截图'**
  String get aiInputImageTab;

  /// No description provided for @aiPasteTextHint.
  ///
  /// In zh, this message translates to:
  /// **'粘贴支付宝/微信/Apple 账单通知、银行短信或英文收据全文...'**
  String get aiPasteTextHint;

  /// No description provided for @aiPickImageButton.
  ///
  /// In zh, this message translates to:
  /// **'选择账单截图'**
  String get aiPickImageButton;

  /// No description provided for @aiChangeImageButton.
  ///
  /// In zh, this message translates to:
  /// **'更换截图'**
  String get aiChangeImageButton;

  /// No description provided for @aiAnalyzeButton.
  ///
  /// In zh, this message translates to:
  /// **'开始智能识别'**
  String get aiAnalyzeButton;

  /// No description provided for @aiAnalyzing.
  ///
  /// In zh, this message translates to:
  /// **'正在识别解析...'**
  String get aiAnalyzing;

  /// No description provided for @aiResultTitle.
  ///
  /// In zh, this message translates to:
  /// **'识别结果预览'**
  String get aiResultTitle;

  /// No description provided for @aiConfidenceLabel.
  ///
  /// In zh, this message translates to:
  /// **'识别置信度 {percent}%'**
  String aiConfidenceLabel(int percent);

  /// No description provided for @aiApplyToForm.
  ///
  /// In zh, this message translates to:
  /// **'预填到订阅表单'**
  String get aiApplyToForm;

  /// No description provided for @aiModeBadgeModel.
  ///
  /// In zh, this message translates to:
  /// **'AI 模型解析'**
  String get aiModeBadgeModel;

  /// No description provided for @aiModeBadgeLocal.
  ///
  /// In zh, this message translates to:
  /// **'本地规则解析'**
  String get aiModeBadgeLocal;

  /// No description provided for @imapPresetsLabel.
  ///
  /// In zh, this message translates to:
  /// **'常见邮箱快速预设'**
  String get imapPresetsLabel;

  /// No description provided for @imapEnableLabel.
  ///
  /// In zh, this message translates to:
  /// **'开启 NAS 定时只读扫描'**
  String get imapEnableLabel;

  /// No description provided for @imapHostLabel.
  ///
  /// In zh, this message translates to:
  /// **'IMAP 服务器地址'**
  String get imapHostLabel;

  /// No description provided for @imapPortLabel.
  ///
  /// In zh, this message translates to:
  /// **'IMAP 端口'**
  String get imapPortLabel;

  /// No description provided for @imapTlsLabel.
  ///
  /// In zh, this message translates to:
  /// **'使用 SSL/TLS 加密 (993)'**
  String get imapTlsLabel;

  /// No description provided for @imapUsernameLabel.
  ///
  /// In zh, this message translates to:
  /// **'邮箱账号'**
  String get imapUsernameLabel;

  /// No description provided for @imapPasswordLabel.
  ///
  /// In zh, this message translates to:
  /// **'邮箱授权码（非登录密码）'**
  String get imapPasswordLabel;

  /// No description provided for @imapPasswordKeepHint.
  ///
  /// In zh, this message translates to:
  /// **'已保存授权码，留空则保持不变'**
  String get imapPasswordKeepHint;

  /// No description provided for @imapMailboxLabel.
  ///
  /// In zh, this message translates to:
  /// **'扫描文件夹'**
  String get imapMailboxLabel;

  /// No description provided for @imapIntervalLabel.
  ///
  /// In zh, this message translates to:
  /// **'扫描间隔（分钟）'**
  String get imapIntervalLabel;

  /// No description provided for @imapLookbackLabel.
  ///
  /// In zh, this message translates to:
  /// **'回溯天数'**
  String get imapLookbackLabel;

  /// No description provided for @imapFiltersLabel.
  ///
  /// In zh, this message translates to:
  /// **'发件人关键词过滤（逗号分隔，留空扫描全部）'**
  String get imapFiltersLabel;

  /// No description provided for @imapFiltersHint.
  ///
  /// In zh, this message translates to:
  /// **'例如 apple.com, stripe.com, paypal.com, alipay.com'**
  String get imapFiltersHint;

  /// No description provided for @imapSaveConfig.
  ///
  /// In zh, this message translates to:
  /// **'保存扫描配置'**
  String get imapSaveConfig;

  /// No description provided for @imapScanNow.
  ///
  /// In zh, this message translates to:
  /// **'立即只读扫描'**
  String get imapScanNow;

  /// No description provided for @imapScanResult.
  ///
  /// In zh, this message translates to:
  /// **'已扫描 {scanned} 封邮件，新增 {created} 条待确认草稿'**
  String imapScanResult(int scanned, int created);

  /// No description provided for @imapLastScanLabel.
  ///
  /// In zh, this message translates to:
  /// **'上次扫描：{time}'**
  String imapLastScanLabel(String time);

  /// No description provided for @draftInboxTitle.
  ///
  /// In zh, this message translates to:
  /// **'待确认订阅草稿箱'**
  String get draftInboxTitle;

  /// No description provided for @draftInboxEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无待确认的订阅草稿'**
  String get draftInboxEmpty;

  /// No description provided for @draftInboxEmptyDesc.
  ///
  /// In zh, this message translates to:
  /// **'在 NAS 开启邮箱只读扫描后，识别到的账单收据将自动出现在这里等待你审核入库。'**
  String get draftInboxEmptyDesc;

  /// No description provided for @draftReviewImport.
  ///
  /// In zh, this message translates to:
  /// **'审核并入库'**
  String get draftReviewImport;

  /// No description provided for @draftDismiss.
  ///
  /// In zh, this message translates to:
  /// **'忽略'**
  String get draftDismiss;

  /// No description provided for @draftSourceSender.
  ///
  /// In zh, this message translates to:
  /// **'发件人'**
  String get draftSourceSender;

  /// No description provided for @draftReceivedDate.
  ///
  /// In zh, this message translates to:
  /// **'收件日期'**
  String get draftReceivedDate;

  /// No description provided for @draftSubject.
  ///
  /// In zh, this message translates to:
  /// **'邮件主题'**
  String get draftSubject;

  /// No description provided for @draftPendingBadge.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条待确认'**
  String draftPendingBadge(int count);

  /// No description provided for @multiTierToggleTitle.
  ///
  /// In zh, this message translates to:
  /// **'多等级会员 / 顺延队列'**
  String get multiTierToggleTitle;

  /// No description provided for @multiTierToggleSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'适用于含包含关系的会员（如 SVIP 含 VIP），续费高等级时自动顺延低等级'**
  String get multiTierToggleSubtitle;

  /// No description provided for @multiTierOrderHint.
  ///
  /// In zh, this message translates to:
  /// **'按权益从高到低排列（最上方优先生效），高等级到期后自动接力下一级'**
  String get multiTierOrderHint;

  /// No description provided for @addTierButton.
  ///
  /// In zh, this message translates to:
  /// **'添加等级'**
  String get addTierButton;

  /// No description provided for @tierNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'等级名称（如 SVIP）'**
  String get tierNameLabel;

  /// No description provided for @tierExpiresAtLabel.
  ///
  /// In zh, this message translates to:
  /// **'到期日'**
  String get tierExpiresAtLabel;

  /// No description provided for @tierDeferOnHigherLabel.
  ///
  /// In zh, this message translates to:
  /// **'高等级续费时自动顺延'**
  String get tierDeferOnHigherLabel;

  /// No description provided for @tierNotifyLabel.
  ///
  /// In zh, this message translates to:
  /// **'到期/降级提醒'**
  String get tierNotifyLabel;

  /// No description provided for @tierQuickPresetsLabel.
  ///
  /// In zh, this message translates to:
  /// **'快捷等级：'**
  String get tierQuickPresetsLabel;

  /// No description provided for @tierMoveUpTooltip.
  ///
  /// In zh, this message translates to:
  /// **'上移（提高优先级）'**
  String get tierMoveUpTooltip;

  /// No description provided for @tierMoveDownTooltip.
  ///
  /// In zh, this message translates to:
  /// **'下移（降低优先级）'**
  String get tierMoveDownTooltip;

  /// No description provided for @tierTimelineTitle.
  ///
  /// In zh, this message translates to:
  /// **'会员等级时间轴'**
  String get tierTimelineTitle;

  /// No description provided for @tierRenewAction.
  ///
  /// In zh, this message translates to:
  /// **'续费 / 记一笔'**
  String get tierRenewAction;

  /// No description provided for @tierStateActive.
  ///
  /// In zh, this message translates to:
  /// **'生效中'**
  String get tierStateActive;

  /// No description provided for @tierStateQueuedDays.
  ///
  /// In zh, this message translates to:
  /// **'顺延接力 +{days}天'**
  String tierStateQueuedDays(int days);

  /// No description provided for @tierStateCovered.
  ///
  /// In zh, this message translates to:
  /// **'已被更高等级覆盖'**
  String get tierStateCovered;

  /// No description provided for @tierStateExpired.
  ///
  /// In zh, this message translates to:
  /// **'已过期'**
  String get tierStateExpired;

  /// No description provided for @tierActiveBadge.
  ///
  /// In zh, this message translates to:
  /// **'当前：{tier}'**
  String tierActiveBadge(String tier);

  /// No description provided for @tierDowngradeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{tier} 到期 → 将降级为 {nextTier}'**
  String tierDowngradeSubtitle(String tier, String nextTier);

  /// No description provided for @tierFinalExpirySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{tier} 到期（全部权益结束）'**
  String tierFinalExpirySubtitle(String tier);

  /// No description provided for @tierListSummaryTwo.
  ///
  /// In zh, this message translates to:
  /// **'{activeTier} 至 {activeDate} · 接力 {nextTier} 至 {nextDate}'**
  String tierListSummaryTwo(
    String activeTier,
    String activeDate,
    String nextTier,
    String nextDate,
  );

  /// No description provided for @tierListSummaryMany.
  ///
  /// In zh, this message translates to:
  /// **'{activeTier} 至 {activeDate} · 共 {count} 级 · 最终至 {finalDate}'**
  String tierListSummaryMany(
    String activeTier,
    String activeDate,
    int count,
    String finalDate,
  );

  /// No description provided for @tierRenewSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'续费 / 延长会员时长'**
  String get tierRenewSheetTitle;

  /// No description provided for @tierRenewSelectTier.
  ///
  /// In zh, this message translates to:
  /// **'选择续费等级'**
  String get tierRenewSelectTier;

  /// No description provided for @tierRenewDuration.
  ///
  /// In zh, this message translates to:
  /// **'延长周期'**
  String get tierRenewDuration;

  /// No description provided for @tierRenewCustomDays.
  ///
  /// In zh, this message translates to:
  /// **'自定义天数'**
  String get tierRenewCustomDays;

  /// No description provided for @tierRenewActualAmount.
  ///
  /// In zh, this message translates to:
  /// **'本次实付金额'**
  String get tierRenewActualAmount;

  /// No description provided for @tierRenewActualAmountHint.
  ///
  /// In zh, this message translates to:
  /// **'活动赠送或联合会员分摊可填 0'**
  String get tierRenewActualAmountHint;

  /// No description provided for @tierRenewNoteHint.
  ///
  /// In zh, this message translates to:
  /// **'备注（如：腾讯视频+京东PLUS联合年卡）'**
  String get tierRenewNoteHint;

  /// No description provided for @tierRenewPreviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'顺延结果预览'**
  String get tierRenewPreviewTitle;

  /// No description provided for @tierRenewDeferredTag.
  ///
  /// In zh, this message translates to:
  /// **'自动顺延'**
  String get tierRenewDeferredTag;

  /// No description provided for @tierRenewConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认续费并记账'**
  String get tierRenewConfirm;

  /// No description provided for @tierRenewSuccessSnack.
  ///
  /// In zh, this message translates to:
  /// **'已更新会员时长并记录流水'**
  String get tierRenewSuccessSnack;

  /// No description provided for @tierDuration1Month.
  ///
  /// In zh, this message translates to:
  /// **'+1 个月'**
  String get tierDuration1Month;

  /// No description provided for @tierDuration3Months.
  ///
  /// In zh, this message translates to:
  /// **'+3 个月'**
  String get tierDuration3Months;

  /// No description provided for @tierDuration1Year.
  ///
  /// In zh, this message translates to:
  /// **'+1 年'**
  String get tierDuration1Year;

  /// No description provided for @tierDurationCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义天数'**
  String get tierDurationCustom;

  /// No description provided for @tierDaysRemaining.
  ///
  /// In zh, this message translates to:
  /// **'剩 {days} 天'**
  String tierDaysRemaining(int days);

  /// No description provided for @tierSyncPrimaryDateAction.
  ///
  /// In zh, this message translates to:
  /// **'同步为主到期日'**
  String get tierSyncPrimaryDateAction;

  /// No description provided for @enableRenewalPriceSwitch.
  ///
  /// In zh, this message translates to:
  /// **'首期特价 / 续费调价'**
  String get enableRenewalPriceSwitch;

  /// No description provided for @enableVoucherSwitch.
  ///
  /// In zh, this message translates to:
  /// **'每期代金券 / 抵扣'**
  String get enableVoucherSwitch;

  /// No description provided for @oneTimePrepaidHint.
  ///
  /// In zh, this message translates to:
  /// **'适用于买断或联合会员囤卡：不计入月均固定支出，仅跟踪到期与续期记录'**
  String get oneTimePrepaidHint;

  /// No description provided for @multiTierCycleHint.
  ///
  /// In zh, this message translates to:
  /// **'已开启多等级：此处周期仅用于折算月均支出，到期节点由下方等级队列托管'**
  String get multiTierCycleHint;

  /// No description provided for @datesManagedByTiersHint.
  ///
  /// In zh, this message translates to:
  /// **'到期与降级节点已由上方等级队列托管：{summary}'**
  String datesManagedByTiersHint(String summary);

  /// No description provided for @matchingPresetsHint.
  ///
  /// In zh, this message translates to:
  /// **'匹配预设模板（点击一键填充）'**
  String get matchingPresetsHint;

  /// No description provided for @verifyNasData.
  ///
  /// In zh, this message translates to:
  /// **'查看云端数据'**
  String get verifyNasData;

  /// No description provided for @nasCloudDataTitle.
  ///
  /// In zh, this message translates to:
  /// **'NAS 云端数据校验'**
  String get nasCloudDataTitle;

  /// No description provided for @nasCloudSummary.
  ///
  /// In zh, this message translates to:
  /// **'云端版本 v{version} · 订阅 {subs} 项（生效中 {active} 项）· 历史流水 {records} 条 · 分类 {categories} 个'**
  String nasCloudSummary(
    int version,
    int subs,
    int active,
    int records,
    int categories,
  );

  /// No description provided for @nasLastSyncAt.
  ///
  /// In zh, this message translates to:
  /// **'上次同步'**
  String get nasLastSyncAt;

  /// No description provided for @nasServerVersion.
  ///
  /// In zh, this message translates to:
  /// **'同步版本'**
  String get nasServerVersion;

  /// No description provided for @nasPendingUploads.
  ///
  /// In zh, this message translates to:
  /// **'待上传 {count} 项'**
  String nasPendingUploads(int count);

  /// No description provided for @nasAllUploaded.
  ///
  /// In zh, this message translates to:
  /// **'本地变更已全部上传'**
  String get nasAllUploaded;

  /// No description provided for @nasNoRemoteSubscriptions.
  ///
  /// In zh, this message translates to:
  /// **'NAS 云端当前还没有订阅记录'**
  String get nasNoRemoteSubscriptions;

  /// No description provided for @icsSetupGuideTitle.
  ///
  /// In zh, this message translates to:
  /// **'Windows / macOS / iOS 添加日历订阅指南'**
  String get icsSetupGuideTitle;

  /// No description provided for @icsSetupGuideBody.
  ///
  /// In zh, this message translates to:
  /// **'当前订阅链接：\n{url}\n\n1. Windows 新版 Outlook（Windows 11 默认「日历」应用）：\n左侧点击「日历」图标 → 添加日历 → 从 Web 订阅 → 粘贴链接并保存。\n⚠️ 注意：新版 Outlook 通过微软云端抓取日历，要求链接必须为公网可访问的 HTTPS 地址；若您的 NAS 为局域网（192.168.x.x）或 Tailscale 私有 IP（100.x.x.x），新版 Outlook 无法直接拉取。\n\n2. Windows 局域网 / Tailscale 私有 IP 推荐方案：\n• Mozilla Thunderbird（免费桌面客户端）：日历标签页 → 新建日历 → 在网络上 → 粘贴此 .ics 链接即可本地直连 NAS 自动刷新。\n• 经典版 Outlook 桌面客户端：文件 → 账户设置 → Internet 日历 → 新建 → 粘贴链接。\n• 或直接在浏览器打开此链接下载 .ics 文件后双击导入（静态导入，不自动更新）。\n\n3. iPhone / macOS 系统日历：\n• iPhone：设置 → App → 日历 → 日历账户 → 添加账户 → 其他 → 添加已订阅的日历。\n• macOS：打开「日历」App → 文件 → 新建日历订阅（Command+Option+S）→ 粘贴链接。'**
  String icsSetupGuideBody(String url);

  /// No description provided for @presetGroupByType.
  ///
  /// In zh, this message translates to:
  /// **'按类型'**
  String get presetGroupByType;

  /// No description provided for @presetGroupByCompany.
  ///
  /// In zh, this message translates to:
  /// **'按公司'**
  String get presetGroupByCompany;

  /// No description provided for @presetExpandCategoriesTooltip.
  ///
  /// In zh, this message translates to:
  /// **'展开全部分类'**
  String get presetExpandCategoriesTooltip;

  /// No description provided for @presetCollapseCategoriesTooltip.
  ///
  /// In zh, this message translates to:
  /// **'收起分类'**
  String get presetCollapseCategoriesTooltip;

  /// No description provided for @presetPlanTierLabel.
  ///
  /// In zh, this message translates to:
  /// **'选择订阅档位'**
  String get presetPlanTierLabel;

  /// No description provided for @presetTierCountBadge.
  ///
  /// In zh, this message translates to:
  /// **'{count}档'**
  String presetTierCountBadge(int count);

  /// No description provided for @presetNoMatchingTemplates.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的预设模板'**
  String get presetNoMatchingTemplates;

  /// No description provided for @presetSourcesTitle.
  ///
  /// In zh, this message translates to:
  /// **'预设模板库与订阅源'**
  String get presetSourcesTitle;

  /// No description provided for @presetSourcesDesc.
  ///
  /// In zh, this message translates to:
  /// **'导入第三方 YAML/JSON 模板，或订阅 GitHub 公共模板库获取更新'**
  String get presetSourcesDesc;

  /// No description provided for @presetSourcesManageTooltip.
  ///
  /// In zh, this message translates to:
  /// **'管理模板库与订阅源'**
  String get presetSourcesManageTooltip;

  /// No description provided for @presetSourcesBuiltInTitle.
  ///
  /// In zh, this message translates to:
  /// **'内置离线模板库'**
  String get presetSourcesBuiltInTitle;

  /// No description provided for @presetSourcesBuiltInDesc.
  ///
  /// In zh, this message translates to:
  /// **'随 App 打包，纯离线始终可用'**
  String get presetSourcesBuiltInDesc;

  /// No description provided for @presetSourcesTotalSummary.
  ///
  /// In zh, this message translates to:
  /// **'当前共 {total} 个模板（内置 {builtIn} · 扩展 +{external}）'**
  String presetSourcesTotalSummary(int total, int builtIn, int external);

  /// No description provided for @presetSourcesAddUrl.
  ///
  /// In zh, this message translates to:
  /// **'订阅远程地址'**
  String get presetSourcesAddUrl;

  /// No description provided for @presetSourcesImportFile.
  ///
  /// In zh, this message translates to:
  /// **'导入 YAML / JSON'**
  String get presetSourcesImportFile;

  /// No description provided for @presetSourcesExportSample.
  ///
  /// In zh, this message translates to:
  /// **'导出示例 YAML'**
  String get presetSourcesExportSample;

  /// No description provided for @presetSourcesRefreshAll.
  ///
  /// In zh, this message translates to:
  /// **'全部更新'**
  String get presetSourcesRefreshAll;

  /// No description provided for @presetSourcesUrlLabel.
  ///
  /// In zh, this message translates to:
  /// **'模板源地址 (YAML / JSON)'**
  String get presetSourcesUrlLabel;

  /// No description provided for @presetSourcesUrlHint.
  ///
  /// In zh, this message translates to:
  /// **'https://cdn.jsdelivr.net/gh/chen3286822/iSubscribe-Presets@main/dist/presets.yaml'**
  String get presetSourcesUrlHint;

  /// No description provided for @presetSourcesUrlHelper.
  ///
  /// In zh, this message translates to:
  /// **'支持 GitHub 仓库文件链接（自动转 raw）、jsDelivr CDN、单文件或含 includes 的多文件 index.yaml'**
  String get presetSourcesUrlHelper;

  /// No description provided for @presetSourcesNameOptional.
  ///
  /// In zh, this message translates to:
  /// **'显示名称（可选，默认读取模板内名称）'**
  String get presetSourcesNameOptional;

  /// No description provided for @presetSourcesTypeRemote.
  ///
  /// In zh, this message translates to:
  /// **'远程订阅'**
  String get presetSourcesTypeRemote;

  /// No description provided for @presetSourcesTypeLocal.
  ///
  /// In zh, this message translates to:
  /// **'本地导入'**
  String get presetSourcesTypeLocal;

  /// No description provided for @presetSourcesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'尚未添加外部模板源'**
  String get presetSourcesEmpty;

  /// No description provided for @presetSourcesEmptyDesc.
  ///
  /// In zh, this message translates to:
  /// **'你可以订阅 GitHub 公共 YAML 模板仓库，或导入第三方分享的 .yaml / .json 模板包来扩充内置模板库。'**
  String get presetSourcesEmptyDesc;

  /// No description provided for @presetSourcesCountBadge.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个模板'**
  String presetSourcesCountBadge(int count);

  /// No description provided for @presetSourcesDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认移除模板源「{name}」？已创建的订阅不受影响。'**
  String presetSourcesDeleteConfirm(String name);

  /// No description provided for @presetSourcesImportSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已导入 {count} 个预设模板'**
  String presetSourcesImportSuccess(int count);

  /// No description provided for @presetSourcesRefreshResult.
  ///
  /// In zh, this message translates to:
  /// **'已更新 {ok} 个远程源（失败 {failed} 个）'**
  String presetSourcesRefreshResult(int ok, int failed);

  /// No description provided for @presetSourcesAutoUpdated.
  ///
  /// In zh, this message translates to:
  /// **'订阅模板已自动更新'**
  String get presetSourcesAutoUpdated;

  /// No description provided for @presetSourcesRefreshing.
  ///
  /// In zh, this message translates to:
  /// **'正在更新…'**
  String get presetSourcesRefreshing;

  /// No description provided for @presetSourcesExportSaved.
  ///
  /// In zh, this message translates to:
  /// **'示例 YAML 模板已保存'**
  String get presetSourcesExportSaved;

  /// No description provided for @presetSourcesCopiedSample.
  ///
  /// In zh, this message translates to:
  /// **'示例 YAML 已复制到剪贴板'**
  String get presetSourcesCopiedSample;

  /// No description provided for @customIconPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义图标'**
  String get customIconPickerTitle;

  /// No description provided for @customIconTapTooltip.
  ///
  /// In zh, this message translates to:
  /// **'点击导入自定义图标'**
  String get customIconTapTooltip;

  /// No description provided for @customIconFromGallery.
  ///
  /// In zh, this message translates to:
  /// **'从本地选择图片'**
  String get customIconFromGallery;

  /// No description provided for @customIconFromCamera.
  ///
  /// In zh, this message translates to:
  /// **'现场拍照'**
  String get customIconFromCamera;

  /// No description provided for @customIconRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除自定义图标'**
  String get customIconRemove;

  /// No description provided for @customIconCropHint.
  ///
  /// In zh, this message translates to:
  /// **'导入的图片会自动按中心裁剪并缩放为图标'**
  String get customIconCropHint;

  /// No description provided for @customIconProcessFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法处理所选图片，请换一张重试'**
  String get customIconProcessFailed;

  /// No description provided for @autoFetchIconsTitle.
  ///
  /// In zh, this message translates to:
  /// **'自动联网获取品牌图标'**
  String get autoFetchIconsTitle;

  /// No description provided for @autoFetchIconsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'开启后将向服务官网或公共图标代理请求目标域名的图标并本地缓存'**
  String get autoFetchIconsSubtitle;

  /// No description provided for @aboutSection.
  ///
  /// In zh, this message translates to:
  /// **'关于与合规'**
  String get aboutSection;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In zh, this message translates to:
  /// **'隐私与数据说明'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'本地优先零追踪 · 可选联网功能流向'**
  String get privacyPolicySubtitle;

  /// No description provided for @privacyPolicyBody.
  ///
  /// In zh, this message translates to:
  /// **'iSubscribe 默认采用纯本地 SQLite 存储，开发者不收集任何个人数据、埋点或使用分析。\n\n仅当您主动启用对应功能时才会发起网络请求：\n• NAS / WebDAV 同步：仅连接您自己配置的服务器；\n• 汇率更新：请求 ExchangeRate-API 公开汇率；\n• 品牌图标自动获取：按服务域名请求站点或公共图标代理（可在上方开关关闭）；\n• 远程预设源：仅拉取您主动订阅的模板地址；\n• AI 账单识别：仅将您手动提交的文本/截图发送至您配置的 LLM 接口。'**
  String get privacyPolicyBody;

  /// No description provided for @openSourceLicensesTitle.
  ///
  /// In zh, this message translates to:
  /// **'开源软件许可'**
  String get openSourceLicensesTitle;

  /// No description provided for @openSourceLicensesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'GNU AGPL-3.0 · 含 Inter (SIL OFL 1.1) 等组件声明'**
  String get openSourceLicensesSubtitle;

  /// No description provided for @fxAttributionTitle.
  ///
  /// In zh, this message translates to:
  /// **'汇率数据来源'**
  String get fxAttributionTitle;

  /// No description provided for @fxAttributionSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'Rates By Exchange Rate API (exchangerate-api.com)'**
  String get fxAttributionSubtitle;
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
