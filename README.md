# iSubscribe

简体中文 | [English](README.en.md)

**Local-First, Multi-Platform Subscription Tracker with Optional Self-Hosted NAS Sync**  
**本地优先、全端同步的个人订阅与扣费管理应用（支持纯离线使用 & 可选 NAS 自托管同步）**

> [!NOTE]
> **Phase 1–3 全阶段功能已完成并持续迭代！** 服务端（Go + SQLite：增量同步、Bark/Webhook/SMTP 推送、IMAP 只读账单扫描）与全端客户端（Flutter `ios` / `windows` / `macos`：纯离线默认、NAS & WebDAV 同步、多等级会员顺延、外部 YAML/JSON 预设模板库、iOS 桌面/锁屏小组件、AI 截图/文本识别、待确认草稿箱）均已配备单元测试与端到端测试。

---

## 设计初衷

各种视频会员、云存储、AI 工具、软件买断、拼车共享和域名服务散落在 Apple、支付宝、微信、Stripe 和各类官网中，绝大多数平台并不开放订阅查询 API。  
**iSubscribe** 旨在提供一个**极简、隐私安全、本地优先**的统一账本：

- **零门槛纯离线起步**：首次打开无需任何登录或服务器，纯本地 SQLite 记录与提醒，可直接分享给朋友试用。
- **可选 NAS 轻量自托管同步**：一台 NAS 跑一个约 20MB 的 Go + SQLite Docker 容器，即可通过 Tailscale / ZeroTier / WireGuard 或公网 HTTPS 实现 iPhone、Windows、macOS 多端双向增量同步。
- **面向对象存储与未来上架**：遵循本地优先与隐私合规设计，内置中/英双语与深/浅色苹果风界面，预留 WebDAV 通用云同步与 App Store 所需权限配置。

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
  - **多等级会员顺延队列**：支持同一服务存在高低等级会员（如 SVIP / VIP、黑钻 / 普通会员）先后叠加工期与顺延到期展示
  - **首期优惠价 / 续费原价 / 优惠券抵扣**：精确记录首期促销价、后续续费标准价及抵扣券金额
  - **家庭车 / 拼车 AA 分摊**：记录账单总价、席位数与个人实际分摊额，追踪车友收款状态，支持“仅看我分摊 / 看总价”切换
  - **一次性买断制 / 多年会员**：按有效期或已使用天数自动折算日均/月均摊销成本
  - **独立扣费历史流水表**：每次扣费保留当日金额与汇率快照，后续涨价/改价绝不污染历史账单
- **多币种与自动汇率**
  - 支持 CNY / USD / HKD / JPY / EUR / GBP / TRY 等多币种统一折算为主币种统计，附带国旗/区旗图标标识
  - 内置离线兜底汇率表，联网/NAS 模式下每日自动更新汇率，并支持手动覆写汇率
- **全渠道提醒与日历**
  - 客户端原生本地通知（iOS / Windows / macOS 离线可用）
  - NAS 服务端生成标准 RFC 5545 `.ics` 扣费日历订阅链接（iPhone / Mac / Outlook 原生订阅）
  - NAS 服务端统一定时推送：**Bark / 通用 Webhook（飞书/企业微信/Telegram/Discord/ntfy）/ SMTP 邮件**（扣费预警 + 每月 1 日月度账单汇总）
  - iOS 原生桌面小组件与锁屏组件（展示本月剩余待扣费与近期到期订阅）
- **预设模板库与品牌图标**
  - **85+ 内置高频服务预设**（按公司归类，支持中英文及拼音缩写模糊搜索）
  - **外部 YAML/JSON 预设包与远程订阅**：对接官方社区模板库 [`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets)（已收录 **580+ 公司 / 700+ 国内外主流服务**），支持 jsDelivr CDN / GitHub Raw 订阅及启动后台静默更新
  - **高清品牌图标管线**：Full-bleed Squircle 圆角图标渲染，优先抓取 `apple-touch-icon` 与站点 Favicon 并本地磁盘缓存，支持自定义图片上传/拍照及自动居中裁剪
- **高效录入与数据主权**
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
├── README.md                 # 中文说明文档
├── README.en.md              # English README
├── LICENSE                   # GNU AGPL-3.0 开源协议
├── PRIVACY.md                # 隐私政策与数据流向说明
├── CONTRIBUTING.md           # 贡献指南与双协议 CLA 声明
├── AGENTS.md                 # AI 编码代理与贡献者开发规范
├── .gitignore
├── .gitattributes
├── deploy/                   # 一键构建与部署辅助脚本
│   ├── build-win.cmd         # Windows 一键构建脚本（含 GUI 控制台）
│   ├── build-macos.sh        # macOS 一键构建脚本（Release .app + zip）
│   ├── build-ios.sh          # macOS 一键构建 iOS / unsigned IPA 脚本
│   └── scripts/              # PowerShell 构建 GUI 实现
├── docs/
│   ├── ARCHITECTURE.md       # 数据模型、增量同步协议与 REST API 设计
│   ├── NAS_DEPLOY.md         # NAS Docker 部署与 Tailscale / .ics 配置指南
│   ├── BUILD_IOS.md          # macOS 编译安装到 iPhone（含签名说明）与上架清单
│   ├── PRESET_TEMPLATES_GUIDE.md # 外部 YAML/JSON 预设模板库与远程订阅规范
│   ├── ROADMAP.md            # 三阶段开发路线图
│   └── assets/               # UI 预览图资源
├── server/                   # Go + SQLite NAS 服务端
└── app/                      # Flutter 全端客户端（iOS / Windows / macOS）
```

---

## 开发路线图

| 阶段 | 核心交付内容 | 状态 |
| :--- | :--- | :---: |
| **Phase 1: MVP 核心闭环** | 完整数据模型、Go + SQLite 服务端（鉴权/增量同步/汇率/ICS/Docker）、Flutter 全端客户端（纯离线默认、NAS 同步、预设库、财务引擎、本地通知、JSON/CSV 导入导出、深浅色与中英双语） | ✅ 已完成 |
| **Phase 2: 全渠道推送与生态** | NAS 服务端推送引擎（Bark / Webhook / SMTP 邮件）、客户端 WebDAV 同步适配器、iOS 桌面与锁屏小组件 | ✅ 已完成 |
| **Phase 3: 智能半自动录入** | AI 扣费截图/短信文本识别预填（OpenAI 兼容接口 + 本地规则解析）、NAS IMAP 邮箱只读账单扫描与草稿箱确认 | ✅ 已完成 |
| **生态扩展与体验打磨** | 外部 YAML/JSON 模板库（[`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets) 700+ 服务）、多等级会员顺延、首期优惠/续费原价/优惠券、品牌图标自动抓取与裁剪 | ✅ 已上线并持续迭代 |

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

### 2. 运行或打包 Flutter 客户端 (`app/`)

```bash
cd app
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run -d windows   # 或在 macOS 上运行 -d macos / -d ios
```

也可使用仓库内置一键构建脚本：
- **Windows**：双击或运行 `deploy\build-win.cmd`
- **macOS**：运行 `./deploy/build-macos.sh`（默认生成 Release `.app` 与 zip）
- **iOS**：运行 `./deploy/build-ios.sh`（支持 `--no-codesign` 生成未签名 IPA）

### 3. 订阅官方扩展预设库 (`iSubscribe-Presets`)

在客户端 **「设置」→「预设模板库与订阅源」→「订阅远程地址」** 中粘贴以下链接，即可自动获取 580+ 公司 / 700+ 服务的订阅模板：

```text
https://cdn.jsdelivr.net/gh/chen3286822/iSubscribe-Presets@main/dist/presets.yaml
```

---

## 文档索引

- [系统架构与同步协议 (docs/ARCHITECTURE.md)](docs/ARCHITECTURE.md)
- [NAS Docker 部署指南 (docs/NAS_DEPLOY.md)](docs/NAS_DEPLOY.md)
- [iOS 编译与上架指南 (docs/BUILD_IOS.md)](docs/BUILD_IOS.md)
- [预设模板库扩展规范 (docs/PRESET_TEMPLATES_GUIDE.md)](docs/PRESET_TEMPLATES_GUIDE.md)
- [官方订阅模板库 (iSubscribe-Presets)](https://github.com/chen3286822/iSubscribe-Presets)
- [三阶段功能路线图 (docs/ROADMAP.md)](docs/ROADMAP.md)
- [隐私政策 (PRIVACY.md)](PRIVACY.md)
- [贡献指南与 CLA (CONTRIBUTING.md)](CONTRIBUTING.md)
- [贡献者与 Agent 协作规范 (AGENTS.md)](AGENTS.md)

---

## 开源协议与商业许可

- **开源协议**：本公开仓库采用 **[GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE)** 发布。个人用户、开发者及自托管 NAS 用户可自由学习、修改和部署本软件；任何基于本项目的公开分发或网络服务部署均须遵循 AGPL-3.0 开源义务。
- **商业双许可与官方发布**：项目版权所有者（`chen3286822`）保留将本项目代码（含独立私有仓库中的高级/付费扩展模块）以商业/专有协议用于官方 Apple App Store 等商业发行版的权利；向本仓库提交 PR 即视为同意 [CONTRIBUTING.md](CONTRIBUTING.md) 中的贡献者双许可条款。
- **隐私政策**：[PRIVACY.md](PRIVACY.md)
- **商标保留**：`iSubscribe` 名称、图标及品牌标识归项目版权所有者保留，开源代码许可不授予他人使用上述商标进行衍生上架或商业宣传的权利。

---

## 致谢与免责声明

- **汇率数据**：服务端与客户端联网汇率数据由 [ExchangeRate-API](https://www.exchangerate-api.com) 提供（Rates By Exchange Rate API）。
- **字体**：内置英文字体采用 [Inter](https://rsms.me/inter/)（SIL Open Font License 1.1）。
- **商标与价格免责声明**：本仓库内置预设及 [`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets) 中出现的所有产品名称、品牌标志、商标及注册商标均归其各自所有者所有；iSubscribe 为独立开源工具，与相关服务商无任何隶属、赞助或背书关系。模板中收录的订阅价格、周期与档位仅供参考，请以各服务商官网或实际扣费账单为准。
