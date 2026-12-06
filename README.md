# iSubscribe

**Local-First, Multi-Platform Subscription Tracker with Optional Self-Hosted NAS Sync**  
**本地优先、全端同步的个人订阅与扣费管理应用（支持纯离线使用 & 可选 NAS 自托管同步）**

> [!NOTE]
> **Phase 1–3 全阶段功能均已完成实现！** 服务端（Go + SQLite：增量同步、Bark/Webhook/SMTP 推送、IMAP 只读账单扫描）与全端客户端（Flutter `ios` / `windows` / `macos`：纯离线默认、NAS & WebDAV 同步、iOS 桌面/锁屏小组件、AI 截图/文本识别、待确认草稿箱）均已配备单元测试与端到端测试。

---

## 设计初衷

各种视频会员、云存储、AI 工具、软件买断、拼车共享和域名服务散落在 Apple、支付宝、微信、Stripe 和各类官网中，绝大多数平台并不开放订阅查询 API。  
**iSubscribe** 旨在提供一个**极简、隐私安全、本地优先**的统一账本：

- **零门槛纯离线起步**：首次打开无需任何登录或服务器，纯本地 SQLite 记录与提醒，可直接分享给朋友试用。
- **可选 NAS 轻量自托管同步**：一台 NAS 跑一个约 20MB 的 Go + SQLite Docker 容器，即可通过 Tailscale / ZeroTier / WireGuard 或公网 HTTPS 实现 iPhone、Windows、macOS 多端双向增量同步。
- **一步到位面向 App Store**：遵循本地优先与隐私合规架构，内置中/英双语与深/浅色苹果风界面，未来可平滑上架 App Store。

---

## 视觉预览 (UI Preview)

| iOS 手机端（浅色 Bento 风格） | Windows / macOS 桌面端 |
| :---: | :---: |
| ![iOS Mobile Preview](docs/assets/preview-ios-mobile.jpg) | ![Desktop Light Preview](docs/assets/preview-desktop-light.jpg) |

| 深色模式（预设模板库 & 统计/同步设置） |
| :---: |
| ![Dark Mode Preview](docs/assets/preview-dark-mode.jpg) |

---

## 核心特性

- **全周期与计费模型**
  - 循环订阅（按天 / 周 / 月 / 季 / 年 / 自定义每 N 周期）
  - **自动续费 vs 手动续费**区分，以及**试用期到期重点预警**
  - **家庭车 / 拼车 AA 分摊**：记录账单总价、席位数与个人实际分摊额，追踪车友收款状态，支持“仅看我分摊 / 看总价”切换
  - **一次性买断制 / 多年会员**：按有效期或已使用天数自动折算日均/月均摊销成本
  - **独立扣费历史流水表**：每次扣费保留当日金额与汇率快照，后续涨价/改价绝不污染历史账单
- **多币种与自动汇率**
  - 支持 CNY / USD / HKD / JPY / EUR / GBP / TRY 等多币种统一折算为主币种统计
  - 内置离线兜底汇率表，联网/NAS 模式下每日自动更新汇率，并支持手动覆写汇率
- **全渠道提醒与日历**
  - 客户端原生本地通知（iOS / Windows / macOS 离线可用）
  - NAS 服务端生成标准 RFC 5545 `.ics` 扣费日历订阅链接（iPhone / Mac / Outlook 原生订阅）
  - NAS 服务端统一定时推送：**Bark / 通用 Webhook（飞书/企业微信/Telegram/Discord/ntfy）/ SMTP 邮件**（扣费预警 + 每月 1 日月度账单汇总）
  - iOS 原生桌面小组件与锁屏组件（展示本月剩余待扣费与近期到期订阅）
- **高效录入与数据主权**
  - 内置 50+ 国内外高频订阅预设模板（iCloud+、ChatGPT、Claude、Cursor、Netflix、Spotify、88VIP、京东 Plus、哔哩哔哩、百度网盘等）
  - 支持 **WebDAV 同步**（坚果云 / 群晖 WebDAV / Nextcloud），无 Docker 用户亦可跨端同步
  - 完整 JSON 无损备份恢复 & CSV 导入导出
  - **AI 截图 / 账单文本识别录入**（支持 DeepSeek / OpenAI / Gemini / 本地 Ollama，未配置 API 时支持本地规则快速解析）与 **NAS IMAP 邮箱只读扫描草稿箱**
- **隐私与安全**
  - 支持 Face ID / Touch ID / PIN 本地生物识别锁 + 首页金额一键隐私打码
  - 服务端支持多用户隔离，管理员可通过 `ALLOW_REGISTRATION=false` 一键锁死新注册为个人私用

---

## 系统架构

```mermaid
flowchart TB
    subgraph Clients["Flutter 全端客户端（iOS / Windows / macOS）"]
        UI["自适应苹果风 UI<br/>手机底部 Tab / 桌面左侧栏 · Bento 卡片 · 中英双语"]
        Domain["核心财务计算引擎<br/>周期折算 · 汇率换算 · AA分摊 · 买断摊销 · 本地通知"]
        LocalDB[("本地 SQLite (Drift)<br/>离线优先 · UUIDv4 主键 · Dirty/Tombstone 标记")]
        SyncEngine["可插拔同步引擎 (SyncEngine)"]
        LocalOnly["LocalOnly 模式<br/>(默认纯离线)"]
        NasAdapter["SelfHosted 适配器<br/>(Delta Push/Pull + JWT)"]
        WebDavAdapter["WebDAV 适配器<br/>(坚果云 / 群晖 / Nextcloud)"]

        UI --> Domain --> LocalDB
        LocalDB <--> SyncEngine
        SyncEngine --> LocalOnly
        SyncEngine --> NasAdapter
        SyncEngine --> WebDavAdapter
    end

    subgraph NAS["NAS Docker 服务端 (Go + SQLite, ~15MB RAM)"]
        API["REST API (chi)<br/>Auth · Delta Sync · FX Rates · .ics · Notifiers · Drafts"]
        Jobs["后台定时任务<br/>汇率刷新 · Bark/Webhook/SMTP 推送 · IMAP 只读扫描"]
        ServerDB[("服务端 SQLite (WAL)<br/>modernc.org/sqlite 纯 Go")]

        API <--> ServerDB
        Jobs <--> ServerDB
    end

    NasAdapter <== "Tailscale / ZeroTier / HTTPS<br/>JSON + JWT Bearer" ==> API
    CalApp["iPhone / Mac / Outlook 日历"] -- "订阅 /ics/{token}.ics" --> API
```

---

## 仓库结构

```text
iSubscribe/
├── README.md
├── AGENTS.md                 # AI 编码代理与贡献者开发规范
├── .gitignore
├── .gitattributes
├── docs/
│   ├── ARCHITECTURE.md       # 数据模型、增量同步协议与 REST API 设计
│   ├── NAS_DEPLOY.md         # NAS Docker 部署与 Tailscale / .ics 配置指南
│   ├── BUILD_IOS.md          # macOS 编译安装到 iPhone（含签名说明）与上架清单
│   ├── ROADMAP.md            # 三阶段开发路线图
│   └── assets/               # UI 预览图资源
├── server/                   # [Phase 1] Go + SQLite NAS 服务端
└── app/                      # [Phase 1] Flutter 全端客户端（iOS / Windows / macOS）
```

---

## 开发路线图

| 阶段 | 核心交付内容 | 状态 |
| :--- | :--- | :---: |
| **Phase 1: MVP 核心闭环** | 完整 6 表数据模型、Go + SQLite 服务端（鉴权/增量同步/汇率/ICS/Docker）、Flutter 全端客户端（纯离线默认、NAS 同步、50+ 预设、财务引擎、本地通知、JSON/CSV 导入导出、深浅色与中英双语） | ✅ 已完成 |
| **Phase 2: 全渠道推送与生态** | NAS 服务端推送引擎（Bark / Webhook / SMTP 邮件）、客户端 WebDAV 同步适配器、iOS 桌面与锁屏小组件 | ✅ 已完成 |
| **Phase 3: 智能半自动录入** | AI 扣费截图/短信文本识别预填（OpenAI 兼容接口 + 本地规则解析）、NAS IMAP 邮箱只读账单扫描与草稿箱确认 | ✅ 已完成 |

---

## 快速开始

### 1. 部署 NAS 服务端 (`server/`)

```bash
cd server
docker compose up -d
```

或本地源码运行：

```bash
cd server
go test -v ./...
go run ./cmd/server
```

### 2. 运行 Flutter 客户端 (`app/`)

```bash
cd app
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run -d windows   # 或在 macOS 上运行 -d macos / -d ios
```

---

## 文档索引

- [系统架构与同步协议 (docs/ARCHITECTURE.md)](docs/ARCHITECTURE.md)
- [NAS Docker 部署指南 (docs/NAS_DEPLOY.md)](docs/NAS_DEPLOY.md)
- [iOS 编译与上架指南 (docs/BUILD_IOS.md)](docs/BUILD_IOS.md)
- [三阶段功能路线图 (docs/ROADMAP.md)](docs/ROADMAP.md)
- [贡献者与 Agent 协作规范 (AGENTS.md)](AGENTS.md)
