# Privacy Policy / 隐私政策

Effective Date / 生效日期: 2026-12-07

---

## English

### 1. Overview & Zero Developer Data Collection
**iSubscribe** is a local-first subscription and billing tracker. The project author does **not** operate any central cloud analytics, telemetry, crash-reporting, advertising, or user-tracking servers. By default, all subscriptions, billing history, categories, payment methods, and settings stay strictly on your own device inside a local SQLite database.

### 2. Data Storage & Optional Sync
- **Local-Only Mode (Default)**: All data remains locally on your device.
- **Self-Hosted NAS Sync (Optional)**: If you configure a self-hosted iSubscribe server URL, your encrypted HTTPS (or private network such as Tailscale/ZeroTier) client communicates solely with the server you control.
- **WebDAV Sync (Optional)**: If you enable WebDAV sync, encrypted backups/sync snapshots are transmitted only to the WebDAV server URL and credentials you provide.

### 3. Optional Network Features
Each of the following network requests occurs only when the corresponding feature is enabled or triggered by you:
- **Exchange Rate Refresh**: When online in supported sync modes or on the self-hosted server, exchange rates are fetched from [ExchangeRate-API](https://www.exchangerate-api.com) (`open.er-api.com`) without sending any personal subscription items.
- **Brand Icon Auto-Fetching**: To display service logos when you add a subscription with a website URL, the app may request `/apple-touch-icon.png` or `/favicon.ico` from that service domain, as well as public favicon lookup proxies (`favicon.im` and Google S2 Favicons `www.google.com/s2/favicons`). Only the service domain name is included in the request. You can turn this off anytime under **Settings → Privacy & Security → Auto-Fetch Brand Icons**.
- **Remote Preset Subscriptions**: The app only fetches remote YAML/JSON preset packs from URLs you explicitly subscribe to (such as `iSubscribe-Presets` via jsDelivr CDN or GitHub Raw).
- **AI Receipt & Text Parsing**: Only when you manually tap to parse a receipt screenshot or pasted text with AI configured does the app send that specific image/text directly to the AI endpoint you configured (e.g. DeepSeek, OpenAI, Gemini, or your local Ollama instance). Local rule-based parsing runs 100% offline.
- **NAS IMAP Billing Scanner & Push Notifiers**: When configured on your self-hosted NAS server, IMAP scanning and Bark/Webhook/SMTP notifications are executed exclusively by your own NAS server.

### 4. Device Permissions
- **Face ID / Touch ID / Biometrics**: Used solely on-device to unlock the app when App Lock is enabled. Biometric data never leaves Apple/Windows system frameworks.
- **Camera & Photo Library**: Used only when you choose to take a photo or pick an image to customize a subscription icon or scan a receipt.
- **Local Network**: Used only to reach your self-hosted NAS server on a LAN or virtual private network (e.g., Tailscale/ZeroTier).

### 5. Your Control & Contact
You can export (JSON/CSV), delete subscriptions, disconnect sync, or disable auto icon fetching at any time. For questions or privacy inquiries, please open an issue at https://github.com/chen3286822/iSubscribe.

---

## 简体中文

### 1. 概述与零开发者数据收集
**iSubscribe** 是一款本地优先（Local-First）的个人订阅与扣费管理应用。项目作者**不**运营任何中心化统计、埋点、崩溃收集、广告追踪或云端用户数据库。默认情况下，您的所有订阅记录、历史扣费流水、分类、支付方式与偏好设置均仅保存在您设备本地的 SQLite 数据库中。

### 2. 本地存储与可选同步
- **纯离线模式（默认）**：所有数据仅保存在本地设备中，不发起任何同步请求。
- **自托管 NAS 同步（可选）**：仅当您主动配置自己的 NAS 服务端地址并登录时，客户端才会与您自己控制的服务器进行双向增量同步。
- **WebDAV 同步（可选）**：仅当您主动启用 WebDAV 同步时，数据才会上传至您自己配置的 WebDAV 服务地址（如坚果云、群晖或 Nextcloud）。

### 3. 可选联网功能说明
以下外部网络请求仅在您主动启用或触发对应功能时发生：
- **汇率更新**：在联网刷新汇率时，服务端/客户端向 [ExchangeRate-API](https://www.exchangerate-api.com)（`open.er-api.com`）请求公开汇率表，请求中不包含任何个人订阅记录。
- **品牌图标自动获取**：当您为订阅填写官网链接且本地无缓存图标时，客户端可能会向对应服务域名请求 `/apple-touch-icon.png` 或 `/favicon.ico`，或向公共图标代理（`favicon.im` 与 `www.google.com/s2/favicons`）请求该域名的公开图标。请求仅包含服务域名，不包含价格、账号或个人备注。您可随时在 **「设置」→「隐私与安全」→「自动联网获取品牌图标」** 中关闭此功能。
- **远程预设模板订阅**：仅在您主动订阅外部 YAML/JSON 模板源（如 `iSubscribe-Presets`）时从您配置的地址拉取模板文件。
- **AI 截图与账单文本识别**：仅在您主动点击识别按钮且配置了 AI 接口时，才会将您选中的单次截图或账单文本直接发送至您自行配置的大模型服务商（如 DeepSeek、OpenAI、Gemini 或本地 Ollama）；未配置 API 时默认使用纯离线本地规则解析。
- **NAS IMAP 账单扫描与通知推送**：仅在您自己的 NAS 服务端配置后，由您的 NAS 服务器按您的配置执行只读邮箱扫描与 Bark / Webhook / SMTP 推送。

### 4. 设备权限说明
- **Face ID / Touch ID / 生物识别**：仅用于在您开启应用锁时进行本地身份解锁，生物识别信息完全由操作系统安全框架处理，App 本身不会读取或上传。
- **相机与相册**：仅用于您主动上传自定义订阅图标或选取待识别的账单截图。
- **本地网络权限**：仅用于在局域网或 Tailscale / ZeroTier 等虚拟组网环境下连接您自建的 NAS 同步服务端。

### 5. 数据控制与联系方式
您可随时在设置中导出 JSON/CSV 备份、关闭网络同步或关闭自动图标抓取。如有隐私或合规问题，可通过 https://github.com/chen3286822/iSubscribe/issues 联系项目维护者。
