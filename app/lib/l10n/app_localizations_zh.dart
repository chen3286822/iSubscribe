// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'iSubscribe';

  @override
  String get navDashboard => '总览';

  @override
  String get navSubscriptions => '订阅';

  @override
  String get navCalendar => '日历';

  @override
  String get navAnalytics => '统计';

  @override
  String get navSettings => '设置';

  @override
  String get syncOfflineBadge => '纯本地离线';

  @override
  String get syncConnectedBadge => 'NAS 已同步';

  @override
  String get syncingBadge => '同步中...';

  @override
  String get syncErrorBadge => '同步异常';

  @override
  String get monthlySpend => '本月预计支出';

  @override
  String get annualTotal => '年度总计';

  @override
  String get activeCountLabel => '活跃订阅';

  @override
  String trialCountSuffix(int count) {
    return '$count 项试用中';
  }

  @override
  String get myShareOnly => '仅看我分摊';

  @override
  String get fullBillPrice => '看账单总价';

  @override
  String get monthlyBudget => '月度预算';

  @override
  String budgetUsedPercent(String percent) {
    return '已用 $percent%';
  }

  @override
  String get noBudgetSet => '未设置月度预算';

  @override
  String get upcomingRenewals => '即将扣费与到期';

  @override
  String get noUpcomingRenewals => '近期暂无即将扣费的订阅';

  @override
  String get trialEndingBadge => '试用期预警';

  @override
  String get autoRenew => '自动续费';

  @override
  String get manualRenew => '手动续费';

  @override
  String get oneTimeBuyout => '买断制';

  @override
  String get recurringSub => '循环订阅';

  @override
  String get trialSub => '试用期';

  @override
  String get dueToday => '今天到期';

  @override
  String dueInDays(int days) {
    return '$days 天后';
  }

  @override
  String overdueDays(int days) {
    return '已过 $days 天';
  }

  @override
  String get addSubscription => '新增订阅';

  @override
  String get editSubscription => '编辑订阅';

  @override
  String get searchHint => '搜索订阅、模板或备注...';

  @override
  String get allFilter => '全部';

  @override
  String get statusActive => '生效中';

  @override
  String get statusPaused => '已暂停';

  @override
  String get statusCancelled => '已取消';

  @override
  String get statusExpired => '已过期';

  @override
  String get noSubscriptionsYet => '还没有订阅记录';

  @override
  String get noSubscriptionsDesc =>
      '点击下方按钮，从 50+ 常见服务模板或自定义添加你的第一条订阅（纯离线即可使用）。';

  @override
  String get choosePreset => '从预设模板选择';

  @override
  String get customCreate => '自定义创建';

  @override
  String get allPresets => '全部模板';

  @override
  String get subscriptionDetails => '订阅详情';

  @override
  String get recordPaymentNow => '记录本次扣费';

  @override
  String get paymentRecordedSnack => '已生成扣费流水并推进下次扣费日';

  @override
  String get pauseSubscription => '暂停订阅';

  @override
  String get resumeSubscription => '恢复生效';

  @override
  String get deleteSubscription => '删除订阅';

  @override
  String get deleteConfirmTitle => '确认删除订阅？';

  @override
  String deleteConfirmBody(String name) {
    return '将保留墓碑标记用于多端同步，并在本地列表中移除「$name」。';
  }

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get edit => '编辑';

  @override
  String get priceAndShareCard => '费用与 AA 分摊';

  @override
  String get billTotal => '账单总价';

  @override
  String get myShare => '我的分摊';

  @override
  String carpoolSeatsInfo(int my, int total) {
    return '$my/$total 席 · 家庭车/拼车';
  }

  @override
  String get carpoolMembers => '拼车成员收款追踪';

  @override
  String get addMember => '添加车友';

  @override
  String get memberPaid => '已收款';

  @override
  String get memberUnpaid => '待收款';

  @override
  String get billingHistory => '扣费历史流水';

  @override
  String get noBillingHistory => '暂无扣费流水，点击上方「记录本次扣费」留存当次金额与汇率快照。';

  @override
  String get buyoutAmortization => '买断摊销参考';

  @override
  String get perDay => '/天';

  @override
  String get perMonth => '/月';

  @override
  String get perYear => '/年';

  @override
  String get perWeek => '/周';

  @override
  String get nameLabel => '服务名称';

  @override
  String get priceLabel => '账单总金额';

  @override
  String get currencyLabel => '币种';

  @override
  String get typeLabel => '订阅类型';

  @override
  String get renewalModeLabel => '续费方式';

  @override
  String get cycleCountLabel => '每';

  @override
  String get cycleUnitLabel => '周期单位';

  @override
  String get unitDay => '天';

  @override
  String get unitWeek => '周';

  @override
  String get unitMonth => '月';

  @override
  String get unitYear => '年';

  @override
  String get unitOnce => '一次性';

  @override
  String get startDateLabel => '开始/购买日期';

  @override
  String get nextBillingDateLabel => '下次扣费日期';

  @override
  String get endDateLabel => '有效期/结束日（可选）';

  @override
  String get trialEndDateLabel => '试用结束日期';

  @override
  String get isSharedLabel => '家庭车 / 拼车 AA 分摊';

  @override
  String get totalSeatsLabel => '总席位数';

  @override
  String get mySeatsLabel => '我占席位';

  @override
  String get customMyShareLabel => '自定义我的分摊额（留空则均摊）';

  @override
  String get categoryLabel => '所属分类';

  @override
  String get paymentMethodLabel => '付款方式';

  @override
  String get remindDaysLabel => '提前提醒天数';

  @override
  String get notifyEnabledLabel => '开启本地扣费提醒';

  @override
  String get urlLabel => '官网 / 退订链接（可选）';

  @override
  String get notesLabel => '备注（可选）';

  @override
  String get calendarTitle => '扣费日历';

  @override
  String get selectedDayTotal => '当日合计';

  @override
  String get noEventsOnDay => '这一天没有待扣费或试用期到期项';

  @override
  String get analyticsTitle => '消费分析';

  @override
  String get categoryBreakdown => '分类占比（月均）';

  @override
  String get paymentBreakdown => '付款方式分布';

  @override
  String get monthlyTrend => '近 6 个月扣费趋势';

  @override
  String get actualHistory => '历史流水';

  @override
  String get projectedSpend => '预估';

  @override
  String get buyoutRanking => '一次性买断日均摊销';

  @override
  String get noBuyouts => '暂无一次性买断项目';

  @override
  String get settingsTitle => '设置';

  @override
  String get syncSection => '数据与云同步';

  @override
  String get syncModeLocal => '完全离线模式（默认）';

  @override
  String get syncModeLocalDesc => '全部数据仅保存在本机 SQLite，无需任何账号或网络，适合纯本地记录或分享试用。';

  @override
  String get syncModeNas => '自托管 NAS 服务端（Go Docker）';

  @override
  String get syncModeNasDesc =>
      '连接你在 NAS 部署的轻量服务端，支持 iPhone / Windows / macOS 增量同步与 .ics 日历订阅。';

  @override
  String get syncModeWebdav => 'WebDAV 网盘同步（Phase 2）';

  @override
  String get syncModeWebdavDesc => '将在 Phase 2 支持坚果云、群晖 WebDAV 与 Nextcloud。';

  @override
  String get nasServerUrl => 'NAS 服务器地址';

  @override
  String get nasUrlHint => '例如 http://100.x.x.x:8080 或 https://sub.example.com';

  @override
  String get testConnection => '测试连接';

  @override
  String get usernameOrEmail => '用户名或邮箱';

  @override
  String get usernameLabel => '用户名';

  @override
  String get emailLabel => '邮箱';

  @override
  String get passwordLabel => '密码';

  @override
  String get login => '登录并同步';

  @override
  String get register => '注册账号并同步';

  @override
  String get logout => '退出 NAS 登录';

  @override
  String get syncNow => '立即同步';

  @override
  String get icsCalendarUrl => '系统日历订阅链接 (.ics)';

  @override
  String get copyLink => '复制链接';

  @override
  String get resetLink => '重置链接';

  @override
  String get copiedToClipboard => '已复制到剪贴板';

  @override
  String get preferencesSection => '币种、预算与汇率';

  @override
  String get baseCurrency => '主统计币种';

  @override
  String get refreshRates => '刷新在线汇率';

  @override
  String get customRatesTitle => '自定义汇率覆写';

  @override
  String get categoriesAndPayments => '分类与付款方式管理';

  @override
  String get dataTransferSection => '备份、导入与导出';

  @override
  String get exportJson => '导出完整备份 (JSON)';

  @override
  String get importJson => '从备份恢复 (JSON)';

  @override
  String get exportCsv => '导出表格 (CSV)';

  @override
  String get importCsv => '从 CSV 导入';

  @override
  String get securitySection => '隐私与安全';

  @override
  String get appLockTitle => '启动密码 / 生物识别锁';

  @override
  String get setPinCode => '设置 4 位解锁 PIN 码';

  @override
  String get enterPinToUnlock => '输入 PIN 码以解锁 iSubscribe';

  @override
  String get unlockWithBiometrics => '使用 Face ID / 指纹解锁';

  @override
  String get privacyMaskTitle => '默认隐藏首页金额';

  @override
  String get appearanceSection => '外观与语言';

  @override
  String get themeMode => '主题模式';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色模式';

  @override
  String get themeDark => '深色模式';

  @override
  String get languageLabel => '界面语言';

  @override
  String get langZh => '简体中文';

  @override
  String get langEn => 'English';

  @override
  String get unlockButton => '解锁';

  @override
  String get wrongPin => 'PIN 码错误，请重试';

  @override
  String get actionSuccess => '操作成功';

  @override
  String get renewalPriceLabel => '下次续费原价（首期特价时填写）';

  @override
  String get renewalPriceHint => '如黑五首年 99，下次恢复 199，则此处填 199';

  @override
  String get voucherAmountLabel => '每期代金券 / 抵扣金额（可选）';

  @override
  String get voucherAmountHint => '如每月有 300 元代金券抵扣续费，实付按减扣后计入';

  @override
  String voucherDeductedBadge(String amount) {
    return '代金券抵扣 $amount';
  }

  @override
  String nextRenewalPriceBadge(String amount) {
    return '下次恢复原价 $amount';
  }

  @override
  String get recordInitialPaymentLabel => '保存时同步记入首期已付历史流水';

  @override
  String get fetchIconTooltip => '从官网自动拉取产品图标';

  @override
  String get addPaymentMethod => '添加付款方式';

  @override
  String get manageCategories => '分类管理';

  @override
  String get managePaymentMethods => '付款方式管理';

  @override
  String get addCategory => '添加分类';

  @override
  String get paymentMethodTypeLabel => '付款方式类型';

  @override
  String get jumpToToday => '今天';

  @override
  String get selectYearMonth => '选择年月';

  @override
  String get autoRecalculate => '自动推算';

  @override
  String itemsCount(int count) {
    return '$count 项';
  }
}
