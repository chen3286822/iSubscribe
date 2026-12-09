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
  String get oneTimeBuyout => '买断 / 囤卡';

  @override
  String get recurringSub => '周期订阅';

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
      '点击下方按钮，从 80+ 常见服务模板或自定义添加你的第一条订阅（纯离线即可使用）。';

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
  String get syncModeWebdav => 'WebDAV 网盘同步';

  @override
  String get syncModeWebdavDesc =>
      '兼容坚果云、群晖 WebDAV 与 Nextcloud，无需部署 Docker 即可多端同步。';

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
  String get icloudCalendarTitle => '写入 iCloud 日历';

  @override
  String get icloudCalendarSubtitle =>
      '在 iCloud 单独创建一个「iSubscribe」日历，把本机算出的未来扣费日写进去，提醒沿用每条订阅的提前提醒。不访问 NAS。关闭后会删除这个日历，其他日历不受影响。';

  @override
  String get icloudCalendarRemoveTitle => '停止写入并删除日历';

  @override
  String get icloudCalendarRemoveBody =>
      '将从 iCloud 删除「iSubscribe」日历，以及里面由本 App 写入的扣费日程。你的其他日历不会受影响。';

  @override
  String icloudCalendarSyncedAt(String time) {
    return '上次写入：$time';
  }

  @override
  String get icloudCalendarSyncNow => '立即更新';

  @override
  String get icloudCalendarErrorPermission =>
      '没有日历完整访问权限。请在系统设置里允许 iSubscribe 完全访问日历后，才能写入和删除这个日历。';

  @override
  String get icloudCalendarErrorNoIcloud => '这台设备没有登录 iCloud 日历，暂时无法写入。';

  @override
  String get icloudCalendarErrorFailed => '写入 iCloud 日历失败，请稍后再试。';

  @override
  String get icloudCalendarErrorUnsupported => '当前系统不支持写入 iCloud 日历。';

  @override
  String get duplicateReviewTitle => '发现重复订阅';

  @override
  String get duplicateReviewBody =>
      '这些订阅名称相同，但是各自创建的。合并会把其余几条的扣费记录转到你留下的那条，并删除其余几条。';

  @override
  String get duplicateReviewMerge => '保留这条，合并其余';

  @override
  String get duplicateReviewDelete => '删除这条';

  @override
  String get duplicateReviewKeepAll => '这组都保留';

  @override
  String get duplicateReviewLater => '稍后处理';

  @override
  String get duplicateReviewNoDate => '没有下次扣费日';

  @override
  String duplicateReviewUpdated(String time) {
    return '更新于 $time';
  }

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
  String get recordInitialPaymentLabel => '同时记一笔已付款记录';

  @override
  String get recordInitialPaymentSubtitle =>
      '适合刚付款开通的新订阅，保存后直接计入「消费分析」历史支出；补录老订阅无需开启';

  @override
  String get morePricingOptionsTitle => '更多费用与记账选项';

  @override
  String get morePricingOptionsHint => '首期特价、代金券、家庭车分摊、已付记账';

  @override
  String get enableCustomMultiTierSwitch => '开启多等级顺延会员（如 SVIP 含 VIP）';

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

  @override
  String get webdavServerUrl => 'WebDAV 地址';

  @override
  String get webdavUrlHint => '例如 https://dav.jianguoyun.com/dav 或群晖 WebDAV 地址';

  @override
  String get webdavRemoteDir => '远程同步目录';

  @override
  String get webdavPasswordHint => '应用专用密码 / 授权码';

  @override
  String get webdavSaveAndSync => '保存并立即同步';

  @override
  String get webdavDisconnect => '断开 WebDAV';

  @override
  String webdavConnectedLabel(String user, String dir) {
    return '已连接 WebDAV：$user ($dir)';
  }

  @override
  String get webdavSyncedBadge => 'WebDAV 已同步';

  @override
  String get smartIntegrationsSection => '智能录入与服务端增强';

  @override
  String get nasNotifiersTitle => 'NAS 全渠道推送（Bark / Webhook / 邮件）';

  @override
  String get nasNotifiersDesc => '配置扣费倒计时推送与每月 1 日月度账单汇总邮件';

  @override
  String get aiConfigTitle => 'AI 截图与账单识别配置';

  @override
  String get aiConfigDesc => '支持 DeepSeek / OpenAI / Gemini / 本地 Ollama';

  @override
  String get imapScannerTitle => 'NAS 邮箱账单自动扫描 (IMAP)';

  @override
  String get imapScannerDesc => '定时只读扫描账单邮件并生成待确认订阅草稿箱';

  @override
  String get nasRequiredNotice => '该功能由自托管 NAS 服务端驱动，请先在设置页连接 NAS。';

  @override
  String get goToSettings => '前往设置';

  @override
  String get addNotifierChannel => '添加推送渠道';

  @override
  String get editNotifierChannel => '编辑推送渠道';

  @override
  String get sendMonthlySummaryNow => '发送本月账单汇总';

  @override
  String monthlySummarySent(int count) {
    return '已向 $count 个渠道发送月度账单汇总';
  }

  @override
  String get notifierTypeLabel => '渠道类型';

  @override
  String get notifierNameLabel => '渠道名称';

  @override
  String get notifierEnabledLabel => '启用该推送渠道';

  @override
  String get monthlySummaryEnabledLabel => '每月 1 日接收月度账单汇总';

  @override
  String get testPushButton => '测试推送';

  @override
  String get testPushSuccess => '测试通知发送成功';

  @override
  String get noNotifiersYet => '尚未配置任何推送渠道';

  @override
  String get barkServerUrlLabel => 'Bark 服务器地址';

  @override
  String get barkDeviceKeyLabel => 'Bark Device Key';

  @override
  String get barkGroupLabel => '通知分组名称';

  @override
  String get webhookPresetLabel => 'Webhook 模板预设';

  @override
  String get webhookUrlLabel => 'Webhook 地址';

  @override
  String get webhookSecretLabel => 'Bearer 密钥（可选）';

  @override
  String get telegramChatIdLabel => 'Telegram Chat ID';

  @override
  String get smtpHostLabel => 'SMTP 服务器';

  @override
  String get smtpPortLabel => '端口';

  @override
  String get smtpUsernameLabel => '发件账号';

  @override
  String get smtpPasswordLabel => '邮箱密码 / 授权码';

  @override
  String get smtpPasswordKeepHint => '已保存密钥，留空则保持不变';

  @override
  String get smtpFromLabel => '发件人地址';

  @override
  String get smtpToLabel => '收件人地址（多个逗号分隔）';

  @override
  String get smtpUseTlsLabel => '启用 TLS / STARTTLS 加密';

  @override
  String get aiProviderPresetLabel => '快速填充模型预设';

  @override
  String get aiBaseUrlLabel => 'OpenAI 兼容 Base URL';

  @override
  String get aiApiKeyLabel => 'API Key（本地 Ollama 可留空）';

  @override
  String get aiModelLabel => '模型名称';

  @override
  String get aiTestConnection => '测试模型连接';

  @override
  String get aiSaveConfig => '保存 AI 配置';

  @override
  String get aiNotConfiguredHint =>
      '尚未配置 AI 模型：图片截图识别需配置视觉模型，纯文本可直接使用本地离线快速解析。';

  @override
  String get aiOfflineFallbackHint => '当前未配置 AI API，将使用本地离线规则解析文本';

  @override
  String get aiImportTitle => 'AI 智能识别导入';

  @override
  String get aiInputTextTab => '账单文本';

  @override
  String get aiInputImageTab => '扣费截图';

  @override
  String get aiPasteTextHint => '粘贴支付宝/微信/Apple 账单通知、银行短信或英文收据全文...';

  @override
  String get aiPickImageButton => '选择账单截图';

  @override
  String get aiChangeImageButton => '更换截图';

  @override
  String get aiAnalyzeButton => '开始智能识别';

  @override
  String get aiAnalyzing => '正在识别解析...';

  @override
  String get aiResultTitle => '识别结果预览';

  @override
  String aiConfidenceLabel(int percent) {
    return '识别置信度 $percent%';
  }

  @override
  String get aiApplyToForm => '预填到订阅表单';

  @override
  String get aiModeBadgeModel => 'AI 模型解析';

  @override
  String get aiModeBadgeLocal => '本地规则解析';

  @override
  String get imapPresetsLabel => '常见邮箱快速预设';

  @override
  String get imapEnableLabel => '开启 NAS 定时只读扫描';

  @override
  String get imapHostLabel => 'IMAP 服务器地址';

  @override
  String get imapPortLabel => 'IMAP 端口';

  @override
  String get imapTlsLabel => '使用 SSL/TLS 加密 (993)';

  @override
  String get imapUsernameLabel => '邮箱账号';

  @override
  String get imapPasswordLabel => '邮箱授权码（非登录密码）';

  @override
  String get imapPasswordKeepHint => '已保存授权码，留空则保持不变';

  @override
  String get imapMailboxLabel => '扫描文件夹';

  @override
  String get imapIntervalLabel => '扫描间隔（分钟）';

  @override
  String get imapLookbackLabel => '回溯天数';

  @override
  String get imapFiltersLabel => '发件人关键词过滤（逗号分隔，留空扫描全部）';

  @override
  String get imapFiltersHint =>
      '例如 apple.com, stripe.com, paypal.com, alipay.com';

  @override
  String get imapSaveConfig => '保存扫描配置';

  @override
  String get imapScanNow => '立即只读扫描';

  @override
  String imapScanResult(int scanned, int created) {
    return '已扫描 $scanned 封邮件，新增 $created 条待确认草稿';
  }

  @override
  String imapLastScanLabel(String time) {
    return '上次扫描：$time';
  }

  @override
  String get draftInboxTitle => '待确认订阅草稿箱';

  @override
  String get draftInboxEmpty => '暂无待确认的订阅草稿';

  @override
  String get draftInboxEmptyDesc => '在 NAS 开启邮箱只读扫描后，识别到的账单收据将自动出现在这里等待你审核入库。';

  @override
  String get draftReviewImport => '审核并入库';

  @override
  String get draftDismiss => '忽略';

  @override
  String get draftSourceSender => '发件人';

  @override
  String get draftReceivedDate => '收件日期';

  @override
  String get draftSubject => '邮件主题';

  @override
  String draftPendingBadge(int count) {
    return '$count 条待确认';
  }

  @override
  String get multiTierToggleTitle => '多等级会员 / 顺延队列';

  @override
  String get multiTierToggleSubtitle =>
      '适用于含包含关系的会员（如 SVIP 含 VIP），续费高等级时自动顺延低等级';

  @override
  String get multiTierOrderHint => '按权益从高到低排列（最上方优先生效），高等级到期后自动接力下一级';

  @override
  String get addTierButton => '添加等级';

  @override
  String get tierNameLabel => '等级名称（如 SVIP）';

  @override
  String get tierExpiresAtLabel => '到期日';

  @override
  String get tierDeferOnHigherLabel => '高等级续费时自动顺延';

  @override
  String get tierNotifyLabel => '到期/降级提醒';

  @override
  String get tierQuickPresetsLabel => '快捷等级：';

  @override
  String get tierMoveUpTooltip => '上移（提高优先级）';

  @override
  String get tierMoveDownTooltip => '下移（降低优先级）';

  @override
  String get tierTimelineTitle => '会员等级时间轴';

  @override
  String get tierRenewAction => '续费 / 记一笔';

  @override
  String get tierStateActive => '生效中';

  @override
  String tierStateQueuedDays(int days) {
    return '顺延接力 +$days天';
  }

  @override
  String get tierStateCovered => '已被更高等级覆盖';

  @override
  String get tierStateExpired => '已过期';

  @override
  String tierActiveBadge(String tier) {
    return '当前：$tier';
  }

  @override
  String tierDowngradeSubtitle(String tier, String nextTier) {
    return '$tier 到期 → 将降级为 $nextTier';
  }

  @override
  String tierFinalExpirySubtitle(String tier) {
    return '$tier 到期（全部权益结束）';
  }

  @override
  String tierListSummaryTwo(
    String activeTier,
    String activeDate,
    String nextTier,
    String nextDate,
  ) {
    return '$activeTier 至 $activeDate · 接力 $nextTier 至 $nextDate';
  }

  @override
  String tierListSummaryMany(
    String activeTier,
    String activeDate,
    int count,
    String finalDate,
  ) {
    return '$activeTier 至 $activeDate · 共 $count 级 · 最终至 $finalDate';
  }

  @override
  String get tierRenewSheetTitle => '续费 / 延长会员时长';

  @override
  String get tierRenewSelectTier => '选择续费等级';

  @override
  String get tierRenewDuration => '延长周期';

  @override
  String get tierRenewCustomDays => '自定义天数';

  @override
  String get tierRenewActualAmount => '本次实付金额';

  @override
  String get tierRenewActualAmountHint => '活动赠送或联合会员分摊可填 0';

  @override
  String get tierRenewNoteHint => '备注（如：腾讯视频+京东PLUS联合年卡）';

  @override
  String get tierRenewPreviewTitle => '顺延结果预览';

  @override
  String get tierRenewDeferredTag => '自动顺延';

  @override
  String get tierRenewConfirm => '确认续费并记账';

  @override
  String get tierRenewSuccessSnack => '已更新会员时长并记录流水';

  @override
  String get tierDuration1Month => '+1 个月';

  @override
  String get tierDuration3Months => '+3 个月';

  @override
  String get tierDuration1Year => '+1 年';

  @override
  String get tierDurationCustom => '自定义天数';

  @override
  String tierDaysRemaining(int days) {
    return '剩 $days 天';
  }

  @override
  String get tierSyncPrimaryDateAction => '同步为主到期日';

  @override
  String get enableRenewalPriceSwitch => '首期特价 / 续费调价';

  @override
  String get enableVoucherSwitch => '每期代金券 / 抵扣';

  @override
  String get oneTimePrepaidHint => '适用于买断或联合会员囤卡：不计入月均固定支出，仅跟踪到期与续期记录';

  @override
  String get multiTierCycleHint => '已开启多等级：此处周期仅用于折算月均支出，到期节点由下方等级队列托管';

  @override
  String datesManagedByTiersHint(String summary) {
    return '到期与降级节点已由上方等级队列托管：$summary';
  }

  @override
  String get matchingPresetsHint => '匹配预设模板（点击一键填充）';

  @override
  String get verifyNasData => '查看云端数据';

  @override
  String get nasCloudDataTitle => 'NAS 云端数据校验';

  @override
  String nasCloudSummary(
    int version,
    int subs,
    int active,
    int records,
    int categories,
  ) {
    return '云端版本 v$version · 订阅 $subs 项（生效中 $active 项）· 历史流水 $records 条 · 分类 $categories 个';
  }

  @override
  String get nasLastSyncAt => '上次同步';

  @override
  String get nasServerVersion => '同步版本';

  @override
  String nasPendingUploads(int count) {
    return '待上传 $count 项';
  }

  @override
  String get nasAllUploaded => '本地变更已全部上传';

  @override
  String get nasNoRemoteSubscriptions => 'NAS 云端当前还没有订阅记录';

  @override
  String get icsSetupGuideTitle => 'Windows / macOS / iOS 添加日历订阅指南';

  @override
  String icsSetupGuideBody(String url) {
    return '当前订阅链接：\n$url\n\n1. Windows 新版 Outlook（Windows 11 默认「日历」应用）：\n左侧点击「日历」图标 → 添加日历 → 从 Web 订阅 → 粘贴链接并保存。\n⚠️ 注意：新版 Outlook 通过微软云端抓取日历，要求链接必须为公网可访问的 HTTPS 地址；若您的 NAS 为局域网（192.168.x.x）或 Tailscale 私有 IP（100.x.x.x），新版 Outlook 无法直接拉取。\n\n2. Windows 局域网 / Tailscale 私有 IP 推荐方案：\n• Mozilla Thunderbird（免费桌面客户端）：日历标签页 → 新建日历 → 在网络上 → 粘贴此 .ics 链接即可本地直连 NAS 自动刷新。\n• 经典版 Outlook 桌面客户端：文件 → 账户设置 → Internet 日历 → 新建 → 粘贴链接。\n• 或直接在浏览器打开此链接下载 .ics 文件后双击导入（静态导入，不自动更新）。\n\n3. iPhone / macOS 系统日历：\n• iPhone：设置 → App → 日历 → 日历账户 → 添加账户 → 其他 → 添加已订阅的日历。\n• macOS：打开「日历」App → 文件 → 新建日历订阅（Command+Option+S）→ 粘贴链接。';
  }

  @override
  String get presetGroupByType => '按类型';

  @override
  String get presetGroupByCompany => '按公司';

  @override
  String get presetExpandCategoriesTooltip => '展开全部分类';

  @override
  String get presetCollapseCategoriesTooltip => '收起分类';

  @override
  String get presetPlanTierLabel => '选择订阅档位';

  @override
  String presetTierCountBadge(int count) {
    return '$count档';
  }

  @override
  String get presetNoMatchingTemplates => '没有匹配的预设模板';

  @override
  String get presetSourcesTitle => '预设模板库与订阅源';

  @override
  String get presetSourcesDesc => '导入第三方 YAML/JSON 模板，或订阅 GitHub 公共模板库获取更新';

  @override
  String get presetSourcesManageTooltip => '管理模板库与订阅源';

  @override
  String get presetSourcesBuiltInTitle => '内置离线模板库';

  @override
  String get presetSourcesBuiltInDesc => '随 App 打包，纯离线始终可用';

  @override
  String presetSourcesTotalSummary(int total, int builtIn, int external) {
    return '当前共 $total 个模板（内置 $builtIn · 扩展 +$external）';
  }

  @override
  String get presetSourcesAddUrl => '订阅远程地址';

  @override
  String get presetSourcesImportFile => '导入 YAML / JSON';

  @override
  String get presetSourcesExportSample => '导出示例 YAML';

  @override
  String get presetSourcesRefreshAll => '全部更新';

  @override
  String get presetSourcesUrlLabel => '模板源地址 (YAML / JSON)';

  @override
  String get presetSourcesUrlHint =>
      'https://cdn.jsdelivr.net/gh/chen3286822/iSubscribe-Presets@main/dist/presets.yaml';

  @override
  String get presetSourcesUrlHelper =>
      '支持 GitHub 仓库文件链接（自动转 raw）、jsDelivr CDN、单文件或含 includes 的多文件 index.yaml';

  @override
  String get presetSourcesNameOptional => '显示名称（可选，默认读取模板内名称）';

  @override
  String get presetSourcesTypeRemote => '远程订阅';

  @override
  String get presetSourcesTypeLocal => '本地导入';

  @override
  String get presetSourcesEmpty => '尚未添加外部模板源';

  @override
  String get presetSourcesEmptyDesc =>
      '你可以订阅 GitHub 公共 YAML 模板仓库，或导入第三方分享的 .yaml / .json 模板包来扩充内置模板库。';

  @override
  String presetSourcesCountBadge(int count) {
    return '$count 个模板';
  }

  @override
  String presetSourcesDeleteConfirm(String name) {
    return '确认移除模板源「$name」？已创建的订阅不受影响。';
  }

  @override
  String presetSourcesImportSuccess(int count) {
    return '已导入 $count 个预设模板';
  }

  @override
  String presetSourcesRefreshResult(int ok, int failed) {
    return '已更新 $ok 个远程源（失败 $failed 个）';
  }

  @override
  String get presetSourcesAutoUpdated => '订阅模板已自动更新';

  @override
  String get presetSourcesRefreshing => '正在更新…';

  @override
  String get presetSourcesExportSaved => '示例 YAML 模板已保存';

  @override
  String get presetSourcesCopiedSample => '示例 YAML 已复制到剪贴板';

  @override
  String get customIconPickerTitle => '自定义图标';

  @override
  String get customIconTapTooltip => '点击导入自定义图标';

  @override
  String get customIconFromGallery => '从本地选择图片';

  @override
  String get customIconFromCamera => '现场拍照';

  @override
  String get customIconRemove => '移除自定义图标';

  @override
  String get customIconCropHint => '导入的图片会自动按中心裁剪并缩放为图标';

  @override
  String get customIconProcessFailed => '无法处理所选图片，请换一张重试';

  @override
  String get autoFetchIconsTitle => '自动联网获取品牌图标';

  @override
  String get autoFetchIconsSubtitle => '开启后将向服务官网或公共图标代理请求目标域名的图标并本地缓存';

  @override
  String get aboutSection => '关于与合规';

  @override
  String get privacyPolicyTitle => '隐私与数据说明';

  @override
  String get privacyPolicySubtitle => '本地优先零追踪 · 可选联网功能流向';

  @override
  String get privacyPolicyBody =>
      'iSubscribe 默认采用纯本地 SQLite 存储，开发者不收集任何个人数据、埋点或使用分析。\n\n仅当您主动启用对应功能时才会发起网络请求：\n• NAS / WebDAV 同步：仅连接您自己配置的服务器；\n• 汇率更新：请求 ExchangeRate-API 公开汇率；\n• 品牌图标自动获取：按服务域名请求站点或公共图标代理（可在上方开关关闭）；\n• 远程预设源：仅拉取您主动订阅的模板地址；\n• AI 账单识别：仅将您手动提交的文本/截图发送至您配置的 LLM 接口。';

  @override
  String get openSourceLicensesTitle => '开源软件许可';

  @override
  String get openSourceLicensesSubtitle =>
      'GNU AGPL-3.0 · 含 Inter (SIL OFL 1.1) 等组件声明';

  @override
  String get fxAttributionTitle => '汇率数据来源';

  @override
  String get fxAttributionSubtitle =>
      'Rates By Exchange Rate API (exchangerate-api.com)';
}
