# AGENTS.md — iSubscribe 协作与编码规范

本文件为人类贡献者及 AI 编码代理（Coding Agents）提供 **iSubscribe** 项目的核心架构约束、目录边界、构建测试命令与开发约定。在修改或新增代码前，请先遵循以下原则。

---

## 1. 核心架构不变量（不可违背）

1. **Local-First 与默认纯离线可用**
   - Flutter 客户端必须始终以本地 SQLite（Drift）作为唯一读写数据源（Single Source of Truth）。
   - App 首次启动**禁止强制弹出登录页或服务器配置引导**；默认处于 `LocalOnly` 纯离线模式，保证无网络、无 NAS 用户（例如分享给朋友试用）开箱即用。
2. **同步元数据约定**
   - 所有可同步实体的主键必须由客户端离线生成 **UUIDv4**。
   - 所有可同步表必须包含 `created_at_ms`、`updated_at_ms`、`deleted_at_ms`（逻辑删除墓碑，毫秒时间戳）。
   - 客户端本地表额外维护 `is_dirty`（整型布尔 `0/1`）；服务端表额外维护 `user_id` 与单调递增的 `sync_version`（按用户作用域严格递增）。
   - 删除同步一律写入 `deleted_at_ms` 墓碑，**严禁在同步实体上执行物理 `DELETE`**（避免离线端同步时数据复活）。
   - 冲突解决默认采用基于 `updated_at_ms` 的 LWW（Last-Write-Wins）；服务端 `pull` 必须使用服务端分配的 `sync_version` 游标，避免设备间系统时钟偏差导致漏同步。
3. **财务数据准确性**
   - `billing_records`（历史扣费流水）必须保存扣费当次金额快照与 `rate_to_base` 汇率快照；修改订阅价格或后续汇率变动时**不得回改历史流水**。
   - 核心财务计算逻辑（周期折算、AA 分摊、买断摊销、汇率换算、下次扣费日推算）必须保留在纯 Dart 层（`app/lib/core/domain/`），不依赖 Flutter Widget 树，且必须配备高覆盖单元测试。
4. **Go 服务端零 CGO 与极致轻量**
   - 服务端使用纯 Go SQLite 驱动 `modernc.org/sqlite`，构建时保持 `CGO_ENABLED=0`，确保可无痛交叉编译 `linux/amd64` 与 `linux/arm64` 静态二进制及超小 Alpine Docker 镜像。
   - 服务端 SQLite 连接必须开启 `PRAGMA journal_mode=WAL;`、`PRAGMA busy_timeout=5000;`、`PRAGMA foreign_keys=ON;`。
5. **跨平台与国际化**
   - UI 遵循极简现代苹果风（圆角 Bento 卡片、清晰字号层级、Brand Squircle 图标），自适应移动端（底部 Tab）与桌面端（左侧导航栏）。
   - 所有用户可见文案必须通过 Flutter `l10n` ARB 文件（`zh` / `en`）管理，禁止在 Widget 中硬编码业务展示文本。
   - iOS 端配置需兼容用户通过 Tailscale / ZeroTier 等私网 IP（如 `100.x.x.x` HTTP）连接 NAS，同时严禁放开无关公网明文 HTTP 例外。

---

## 2. 仓库结构与职责边界

```text
server/                 # Go + SQLite NAS 服务端
├── cmd/server/         # 程序入口与优雅停机
└── internal/
    ├── config/         # 环境变量解析与默认值
    ├── db/             # SQLite 连接池配置与内嵌 Schema 迁移
    ├── auth/           # 用户注册/登录、ALLOW_REGISTRATION 控制、JWT、ICS Token
    ├── sync/           # Push/Pull 双向增量同步引擎
    ├── rates/          # 汇率拉取与离线兜底
    ├── ics/            # RFC 5545 .ics 日历生成
    └── notifier/       # [Phase 2] Bark / Webhook / SMTP 推送抽象

app/                    # Flutter 全端客户端（目标平台：ios, windows, macos）
├── assets/data/        # 预设服务模板 presets.json 与兜底汇率 fallback_rates.json
└── lib/
    ├── l10n/           # 中/英双语 ARB 资源
    ├── core/           # theme, database (Drift), domain, presets, notifications, security, transfer
    ├── sync/           # SyncEngine 接口及 LocalOnly / SelfHosted / WebDAV 实现
    └── features/       # shell, dashboard, subscriptions, calendar, analytics, settings
```

---

## 3. 开发环境约定（Windows 主机）

- **避免中文用户名路径污染**：若本机用户目录包含非 ASCII 字符（例如 `C:\Users\<中文用户名>`），Go 与 Flutter 工具链及包缓存应安装并配置到纯英文目录（推荐 `E:\Dev\`）：
  - `GOROOT=E:\Dev\go`、`GOPATH=E:\Dev\gopath`、`GOCACHE=E:\Dev\gocache`
  - `FLUTTER_ROOT=E:\Dev\flutter`、`PUB_CACHE=E:\Dev\pub-cache`
  - `TEMP=E:\Dev\tmp`、`TMP=E:\Dev\tmp`（防止 `dart run build_runner` 编译 AOT builder 时因系统临时目录含中文路径报错）
- Windows 原生构建依赖 Visual Studio 2022（含 VC++ x86/x64 工具链与 CMake），且编译含原生插件的 Windows 应用需开启系统「开发人员模式」。

---

## 4. 构建、检查与测试命令

### Go 服务端 (`server/`)

```bash
# 运行全部单元测试与竞态检测
cd server
go test -v -race ./...

# 本地运行服务端
go run ./cmd/server

# 交叉编译 Linux x86_64 与 ARM64 静态二进制
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o bin/isubscribe-linux-amd64 ./cmd/server
CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -o bin/isubscribe-linux-arm64 ./cmd/server
```

### Flutter 客户端 (`app/`)

```bash
cd app

# 代码生成（Drift / Riverpod 如使用 build_runner）
dart run build_runner build --delete-conflicting-outputs

# 静态分析与单元测试
flutter analyze
flutter test

# 构建 Windows Release 桌面应用
flutter build windows --release

# macOS 上构建 iOS / macOS（需 Xcode）
flutter build macos --release
flutter build ios --no-codesign
```

---

## 5. 提交与文档规范

- 采用约定式提交（Conventional Commits）：`feat:`、`fix:`、`docs:`、`refactor:`、`test:`、`chore:`。
- **严禁提交**任何真实环境密钥、`.env`、本地测试 SQLite 数据库（`*.db`）、Xcode 个人签名证书或 `.ipa` 产物。
- 修改数据库 Schema、同步协议或 API 接口时，需同步更新 `docs/ARCHITECTURE.md`。
