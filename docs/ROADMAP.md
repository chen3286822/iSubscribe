# iSubscribe 三阶段功能路线图

为保证代码质量与底层零重构，**iSubscribe** 在 Phase 1 即一次性落定完整的 6 表数据模型与可插拔同步协议，并分 3 个阶段稳步交付全套能力。

---

## Phase 1：MVP 核心闭环 + 全架构奠基（已完成）

### 基础设施与服务端 (`server/`)
- [x] Go + `modernc.org/sqlite` 纯 Go 零 CGO 工程初始化（WAL 模式 + 自动迁移）
- [x] 多用户注册/登录（bcrypt + JWT），支持 `ALLOW_REGISTRATION` 一键锁定私用
- [x] 双向增量同步协议（`POST /api/v1/sync/push` & `GET /api/v1/sync/pull` + 单调 `sync_version` + LWW + 墓碑删除）
- [x] 自动汇率定时拉取 + 内置离线兜底汇率表（`GET /api/v1/rates`）
- [x] 标准 RFC 5545 日历订阅输出（`GET /ics/{ics_token}.ics`）与 Token 重置
- [x] `Dockerfile`（~20MB 多架构 `amd64/arm64`）与 `docker-compose.yml`
- [x] 完整的服务端单元测试与竞态测试 (`go test -v ./...`)

### 全端客户端 (`app/` — iOS / Windows / macOS)
- [x] Drift 本地 SQLite 6 表建模与默认分类/付款方式/离线汇率初始化
- [x] 核心财务计算引擎（纯 Dart + 单元测试）：多币种折算、任意周期月/年化、家庭车 AA 分摊、一次性买断日均摊销、扣费历史流水快照生成
- [x] 50+ 国内外高频订阅预设模板（`presets.json`：品牌色、图标、默认周期与币种）
- [x] 极简现代苹果风自适应 UI（手机底部 5-Tab / 桌面左侧导航栏、浅/深色跟随系统、中/英双语国际化）
- [x] 五大核心视图：总览 Bento 看板、订阅列表/详情/历史流水、扣费日历、统计图表、设置
- [x] 安全与隐私：Face ID / Touch ID / PIN 生物锁 + 首页金额一键隐私打码
- [x] 客户端原生本地通知调度（离线可用）
- [x] JSON 完整备份恢复 & CSV 导入导出
- [x] 可插拔同步：`LocalOnly`（**默认纯离线开箱即用**）与 `SelfHosted`（连接 NAS 双向增量同步）

---

## Phase 2：全渠道推送与苹果生态增强（已完成）

- [x] **NAS 服务端统一推送引擎 (`Notifier`)**：
  - [x] **Bark** 推送（iPhone 原生必达）
  - [x] **通用 Webhook**（适配飞书、企业微信、Telegram Bot、ntfy、Discord）
  - [x] **SMTP 电子邮件**（扣费倒计时提醒 + 每月 1 日月度账单汇总邮件）
  - [x] 客户端设置页配置服务器推送渠道与测试推送按钮
- [x] **客户端 WebDAV 同步适配器**：实现 `WebDavBackend`，兼容群晖/威联通自带 WebDAV、坚果云与 Nextcloud，使无 Docker 用户也能跨端同步
- [x] **iOS 原生桌面小组件 & 锁屏组件**：展示本月剩余待扣费与最近即将到期订阅（`iSubscribeWidget` + App Group 快照桥接）

---

## Phase 3：AI 与邮箱半自动录入（已完成）

- [x] **AI 截图 / 账单文本识别录入**：
  - 用户在设置中自配 OpenAI 兼容 API（支持本地 Ollama / DeepSeek / GPT / Gemini），未配置时亦支持文本本地规则快速解析
  - 上传支付宝/微信/Apple 扣费截图或粘贴短信/邮件原文，一键解析并预填订阅表单
- [x] **NAS 服务端 IMAP 邮箱账单自动扫描**：
  - 定时只读（`EXAMINE` + `BODY.PEEK`）扫描指定账单邮件（Apple 收据、Stripe、PayPal、支付宝/银行账单）
  - 生成客户端「待确认订阅草稿箱」，人工确认后入库，避免误记垃圾邮件
