# iSubscribe 系统架构与协议规范

本文档定义 **iSubscribe** 的整体架构、统一数据库 Schema、双向增量同步协议与 REST API 契约。

---

## 1. 设计目标

1. **Local-First（本地优先）**：客户端所有读写操作直接命中本地 SQLite，无网络、无 NAS 也可完整使用。
2. **无缝跨端增量同步**：支持“纯离线使用一段时期后，再绑定 NAS 将本地存量记录一次性同步到多端”。
3. **极端轻量的服务端**：Go + 纯 Go SQLite（`modernc.org/sqlite`），零 CGO，单容器即可部署在任意 x86/ARM NAS 上。
4. **可插拔同步适配器**：通过 `SyncProvider` 抽象同时支持：
   - `LocalOnlyProvider`（默认纯本地）
   - `SelfHostedProvider`（自建 Go NAS 服务端）
   - `WebDavProvider`（Phase 2 扩展，兼容无 Docker 的通用用户与 App Store 生态）

---

## 2. 双向增量同步时序图

```mermaid
sequenceDiagram
    participant App as Flutter 客户端 (Drift SQLite)
    participant Srv as Go NAS 服务端 (SQLite)

    Note over App: 离线或在线增删改<br/>写入 UUIDv4 主键与 updated_at_ms<br/>本地标记 is_dirty = 1<br/>删除仅写入 deleted_at_ms 墓碑

    App->>Srv: POST /api/v1/sync/push (携带所有 is_dirty=1 记录)
    Note over Srv: 开启 SQLite 事务<br/>按主键逐条比对服务端 updated_at_ms (LWW)<br/>写入变更并递增分配 user_sync_state.current_version
    Srv-->>App: 200 OK { accepted_ids, conflicts, server_version }
    App->>App: 清除 accepted_ids 的 is_dirty=0，合并 conflicts

    App->>Srv: GET /api/v1/sync/pull?since={last_sync_version}&limit=500
    Srv-->>App: 200 OK { changes (sync_version > since), server_version, has_more }
    App->>App: 事务合并到 Drift SQLite，推进 last_sync_version
```

### 同步关键机制
- **为何服务端使用 `sync_version` 游标而非客户端时间戳拉取？**  
  不同设备可能存在时钟偏差。服务端在每次 `push` 落库时按用户维度分配严格递增的整型 `sync_version`，客户端只需记住上次拉取到的 `last_sync_version`，就能确保**绝不漏拉、绝不重复丢变更**。
- **LWW（Last-Write-Wins）与保护策略**  
  当同一主键记录同时在服务端与客户端被修改时，比较 `updated_at_ms` 较新者胜出；若客户端本地存在未上传的冲突失败项，服务端在 `push` 响应的 `conflicts` 中返回服务端最新版本，由客户端合并覆盖并消除脏标记。
- **逻辑删除墓碑（Tombstone）**  
  删除操作不执行物理 `DELETE`，而是设置 `deleted_at_ms` 并更新 `updated_at_ms`，确保其他离线设备下次上线拉取增量时能同步删除。

---

## 3. 统一数据模型（客户端 & 服务端对齐）

客户端（Drift SQLite）与服务端（`modernc.org/sqlite`）共享同一套核心表结构；服务端在每张业务表额外附加 `user_id TEXT NOT NULL` 与 `sync_version INTEGER NOT NULL`，客户端本地额外附加 `is_dirty INTEGER NOT NULL DEFAULT 1`。

### 3.1 `subscriptions`（订阅主表）

```sql
CREATE TABLE subscriptions (
    id                  TEXT PRIMARY KEY,              -- 客户端生成的 UUIDv4
    name                TEXT NOT NULL,                 -- 服务名称（如 ChatGPT Plus）
    provider_key        TEXT,                          -- 预设模板 key（用于匹配品牌图标）
    icon_name           TEXT NOT NULL DEFAULT 'credit_card',
    icon_url            TEXT,                          -- 从官网拉取缓存的产品图标 URL
    brand_color         TEXT NOT NULL DEFAULT '#007AFF',
    subscription_type   TEXT NOT NULL DEFAULT 'recurring', -- recurring | trial | one_time
    renewal_mode        TEXT NOT NULL DEFAULT 'auto',      -- auto | manual
    status              TEXT NOT NULL DEFAULT 'active',    -- active | paused | cancelled | expired
    price               REAL NOT NULL,                 -- 当前周期账单总价（原币种）
    renewal_price       REAL,                          -- 下次续费恢复原价（首期特价时填写）
    voucher_amount      REAL,                          -- 每期代金券/抵扣金额（实际支出自动减扣并钳位 >= 0）
    currency            TEXT NOT NULL DEFAULT 'CNY',
    billing_cycle_unit  TEXT NOT NULL DEFAULT 'month',     -- day | week | month | year | once
    billing_cycle_count INTEGER NOT NULL DEFAULT 1,        -- 每 N 个单位（如 3 month = 季付）
    start_date          TEXT NOT NULL,                 -- YYYY-MM-DD
    next_billing_date   TEXT,                          -- YYYY-MM-DD（买断制可空）
    end_date            TEXT,                          -- YYYY-MM-DD（买断有效期 / 计划到期日）
    trial_end_date      TEXT,                          -- YYYY-MM-DD（试用期结束日）
    trial_price         REAL,                          -- 试用期费用（通常为 0）
    is_shared           INTEGER NOT NULL DEFAULT 0,    -- 0=个人独享, 1=家庭车/拼车 AA
    total_seats         INTEGER NOT NULL DEFAULT 1,
    my_seats            INTEGER NOT NULL DEFAULT 1,
    my_share_amount     REAL,                          -- 为空则按 price * my_seats / total_seats
    shared_members_json TEXT,                          -- JSON: [{"name":"小明","amount":28,"paid":true,"note":""}]
    tiers_json          TEXT,                          -- JSON: [{"name":"SVIP","expires_at":"2027-12-18","defer_on_higher_renew":true,"notify_enabled":true}]
    category_id         TEXT,
    payment_method_id   TEXT,
    remind_days_before  TEXT NOT NULL DEFAULT '[1,3]', -- JSON 数组，如 [1,3,7]
    notify_enabled      INTEGER NOT NULL DEFAULT 1,
    url                 TEXT,                          -- 退订/管理网址
    notes               TEXT,
    created_at_ms       INTEGER NOT NULL,
    updated_at_ms       INTEGER NOT NULL,
    deleted_at_ms       INTEGER                        -- 非空表示已逻辑删除
);
```

### 3.2 `billing_records`（历史扣费流水表）

每次实际扣费或手动记账时生成独立快照，保证**订阅后续调价或汇率波动不影响历史月度支出报表**。

```sql
CREATE TABLE billing_records (
    id                  TEXT PRIMARY KEY,
    subscription_id     TEXT NOT NULL,
    billed_date         TEXT NOT NULL,                 -- YYYY-MM-DD
    amount              REAL NOT NULL,                 -- 当次总账单金额（原币种）
    my_share_amount     REAL NOT NULL,                 -- 当次我实际分摊金额（原币种）
    currency            TEXT NOT NULL,
    rate_to_base        REAL NOT NULL DEFAULT 1.0,     -- 扣费当日折算主币种汇率快照
    payment_method_id   TEXT,
    status              TEXT NOT NULL DEFAULT 'paid',  -- paid | pending | skipped | refunded
    notes               TEXT,
    created_at_ms       INTEGER NOT NULL,
    updated_at_ms       INTEGER NOT NULL,
    deleted_at_ms       INTEGER
);
```

### 3.3 `categories`、`payment_methods`、`user_settings` 与 `exchange_rates`

- **`categories`**：`id`, `name`, `icon_name`, `color`, `sort_order`, `created_at_ms`, `updated_at_ms`, `deleted_at_ms`
- **`payment_methods`**：`id`, `name`, `type` (`alipay | wechat | apple_pay | card | paypal | other`), `last_four`, `color`, `created_at_ms`, `updated_at_ms`, `deleted_at_ms`
- **`user_settings`**：`id`, `base_currency`, `monthly_budget`, `default_remind_days_json`, `custom_rates_json`, `created_at_ms`, `updated_at_ms`, `deleted_at_ms`
- **`exchange_rates`**：`base_currency`, `target_currency`, `rate`, `fetched_at_ms`（服务端定时更新缓存，客户端离线兜底）

### 3.4 服务端 Phase 2 & Phase 3 扩展表

- **`notification_channels`**：`id`, `user_id`, `type` (`bark | webhook | smtp`), `name`, `enabled`, `config_json`, `monthly_summary_enabled`, `created_at_ms`, `updated_at_ms`
- **`notification_logs`**：`id`, `user_id`, `channel_id`, `dedupe_key`, `title`, `status`, `error_msg`, `sent_at_ms`（`UNIQUE(user_id, channel_id, dedupe_key)` 防重复推送）
- **`imap_configs`**：`user_id`, `enabled`, `host`, `port`, `username`, `password`, `use_tls`, `mailbox`, `scan_interval_minutes`, `lookback_days`, `sender_filters_json`, `last_scan_at_ms`, `last_error`, `updated_at_ms`
- **`subscription_drafts`**：`id`, `user_id`, `source`, `message_uid`, `sender`, `subject`, `received_date`, `snippet`, `suggested_name`, `suggested_price`, `suggested_currency`, `suggested_cycle_unit`, `suggested_cycle_count`, `suggested_type`, `suggested_next_billing_date`, `confidence`, `status` (`pending | confirmed | dismissed`), `created_at_ms`, `updated_at_ms`（`UNIQUE(user_id, message_uid)`）

---

## 4. 服务端 REST API 契约（`server/`）

| 分类 | 方法与路径 | 鉴权 | 说明 |
| :--- | :--- | :---: | :--- |
| **系统** | `GET /api/v1/health` | 公开 | 返回服务状态、版本号、是否开放注册 (`allow_registration`) |
| **鉴权** | `POST /api/v1/auth/register` | 公开* | 注册账号（受 `ALLOW_REGISTRATION` 控制，首用户自动为管理员） |
| **鉴权** | `POST /api/v1/auth/login` | 公开 | 邮箱/用户名 + 密码登录，签发 JWT |
| **鉴权** | `GET /api/v1/auth/me` | JWT | 获取当前用户信息与 `.ics` 日历订阅路径 |
| **鉴权** | `POST /api/v1/auth/ics-token/reset` | JWT | 重置用户的私有 `.ics` 订阅 Token（旧链接立即失效） |
| **同步** | `POST /api/v1/sync/push` | JWT | 批量推送客户端变更（按表分组：subscriptions / billing_records / categories / payment_methods / user_settings） |
| **同步** | `GET /api/v1/sync/pull?since=&limit=` | JWT | 拉取 `sync_version > since` 的全表增量变更 |
| **同步** | `GET /api/v1/sync/status` | JWT | 查询服务端当前 `server_version`、各表有效数据条数与最近同步的订阅摘要（用于云端数据校验） |
| **汇率** | `GET /api/v1/rates` | 公开/JWT | 返回最新多币种汇率表 |
| **日历** | `GET /ics/{ics_token}.ics` | Token | 输出标准 RFC 5545 日历流（含未来 12 个月扣费事件、试用期到期与 `VALARM` 提醒） |
| **推送** | `GET / POST /api/v1/notifiers` | JWT | 列出 / 创建用户推送渠道（Bark / Webhook / SMTP） |
| **推送** | `PUT / DELETE /api/v1/notifiers/{id}` | JWT | 更新 / 删除推送渠道（更新时密码留空则保留原密钥） |
| **推送** | `POST /api/v1/notifiers/{id}/test` | JWT | 立即发送测试推送以验证连通性 |
| **推送** | `POST /api/v1/notifiers/monthly-summary/send` | JWT | 立即向已启用月度汇总的渠道发送本月账单汇总 |
| **邮箱** | `GET / PUT /api/v1/imap/config` | JWT | 读取 / 保存用户只读 IMAP 邮箱扫描配置（响应脱敏不返回明文密码） |
| **邮箱** | `POST /api/v1/imap/scan` | JWT | 立即触发一次只读 `EXAMINE + BODY.PEEK` 扫描 |
| **草稿** | `GET /api/v1/drafts?status=` | JWT | 查询待确认（`pending`）或历史订阅草稿 |
| **草稿** | `POST /api/v1/drafts/{id}/confirm \| dismiss` | JWT | 确认入库或忽略指定草稿 |

### 4.1 WebDAV 同步协议（无 Docker 跨端同步）

- 客户端使用 Basic Auth 访问 `{serverUrl}/{remoteDir}/isubscribe_sync.json`；若目录不存在则逐级发送 `MKCOL` 创建。
- 拉取远端 JSON 后按 `updated_at_ms` 执行 LWW 合并（含 `deleted_at_ms` 墓碑记录，避免删除复活），若本地存在新增、更晚更新或脏数据则通过 `PUT` 回写完整快照并清除本地 `is_dirty`。

### 4.2 iOS 小组件 App Group 快照契约

- Flutter 客户端通过 `WidgetSnapshotService` 计算当月剩余待扣费、月均总支出与最近 3 项待到期订阅，并通过 MethodChannel `com.isubscribe/widget` 写入 App Group `group.com.isubscribe.shared` 的 `UserDefaults`（键名 `widget_snapshot_json`），触发 `WidgetCenter.shared.reloadAllTimelines()`。

---

## 5. 网络、组网与安全设计

- **适配 Tailscale / ZeroTier / WireGuard**：服务端默认监听 `0.0.0.0:8080`，既支持内网/虚拟组网私有 IP（如 `http://100.x.x.x:8080`）直连，也支持通过 Caddy / Nginx / Cloudflare Tunnel 提供公网 HTTPS。
- **iOS ATS 兼容**：iOS 端在 `Info.plist` 中保持对标准公网 HTTPS 的严格校验，仅允许本地网络/私有地址段连接自托管 NAS（满足 App Store 审核安全要求）。
- **单人私用锁死**：首位用户注册后，可在 Docker 环境变量设置 `ALLOW_REGISTRATION=false` 并重启容器，彻底关闭外部注册入口。
