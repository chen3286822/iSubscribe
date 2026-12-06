# NAS Docker 部署指南

**iSubscribe** 服务端基于 Go + 纯 Go SQLite 构建，Docker 镜像约 **20MB**，常驻内存约 **15MB**，支持 `linux/amd64`（x86 群晖/威联通/飞牛/Unraid）与 `linux/arm64`（树莓派/ARM NAS）。

---

## 1. 推荐 `docker-compose.yml`

在 NAS 上新建目录（例如 `/volume1/docker/isubscribe`），创建 `docker-compose.yml`：

```yaml
services:
  isubscribe-server:
    image: isubscribe-server:latest
    # 或直接在仓库 server/ 目录下使用 build: .
    container_name: isubscribe
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      - PORT=8080
      - DB_PATH=/data/isubscribe.db
      # 留空则首次启动自动在 /data 下生成随机密钥并持久化；建议显式指定强随机字符串
      - JWT_SECRET=replace_with_a_long_random_secret_string
      # 首次注册完自己的账号后，强烈建议改为 false 锁定为个人私用
      - ALLOW_REGISTRATION=true
      # 自动刷新汇率间隔（小时）
      - EXCHANGE_RATE_REFRESH_HOURS=12
      # 后台推送检查间隔（分钟）与 IMAP 只读扫描调度间隔（分钟）
      - NOTIFY_CHECK_INTERVAL_MINUTES=60
      - IMAP_SCAN_TICK_MINUTES=15
      - TZ=Asia/Shanghai
    volumes:
      - ./data:/data
    healthcheck:
      test: ["CMD", "wget", "-qO-", "http://127.0.0.1:8080/api/v1/health"]
      interval: 30s
      timeout: 5s
      retries: 3
```

---

## 2. 环境变量说明

| 变量名 | 默认值 | 说明 |
| :--- | :--- | :--- |
| `PORT` | `8080` | HTTP 服务监听端口 |
| `DB_PATH` | `./data/isubscribe.db` | SQLite 数据库文件路径（需挂载持久化卷） |
| `JWT_SECRET` | 自动生成 | JWT 签名密钥；生产环境建议手动配置 >=32 位随机字符 |
| `ALLOW_REGISTRATION` | `true` | 是否允许注册新用户；自己注册好首个账号后改为 `false` 即可关闭注册 |
| `EXCHANGE_RATE_REFRESH_HOURS` | `12` | 后台拉取免费汇率接口的时间间隔；断网时自动使用内置兜底汇率 |
| `NOTIFY_CHECK_INTERVAL_MINUTES` | `60` | 检查订阅扣费预警与每月 1 日月度汇总邮件的周期（分钟） |
| `IMAP_SCAN_TICK_MINUTES` | `15` | 后台检查已启用只读邮箱扫描用户的调度周期（分钟） |

> 推送渠道（Bark / 飞书 / 企业微信 / Telegram / Discord / ntfy / SMTP）与 IMAP 邮箱只读扫描配置均可在客户端 **设置 → 智能录入与服务端增强** 中可视化管理，无需手改容器环境变量。

---

## 3. 首次部署与“锁死为私用”步骤

1. 保持 `ALLOW_REGISTRATION=true`，启动容器：
   ```bash
   docker compose up -d
   ```
2. 打开 **iSubscribe** 客户端（手机或桌面端），进入 **设置 → 云同步 → 自托管 NAS 服务端**：
   - 服务器地址填入 NAS 地址（例如 Tailscale 地址 `http://100.x.x.x:8080` 或局域网 `http://192.168.1.x:8080`）
   - 点击 **注册账号**，完成你的主账号创建并触发首次同步。
3. 回到 NAS，将 `docker-compose.yml` 中的 `ALLOW_REGISTRATION` 改为 `false`，并重建容器：
   ```bash
   docker compose up -d
   ```
   此后服务端不再接受任何新用户注册，只服务你自己的账号，同时你的数据与备份仍保留在 `./data/isubscribe.db` 中。

---

## 4. 通过 Tailscale / ZeroTier 外网访问

1. 在 NAS 与手机/电脑上均安装并登录 **Tailscale**（或 ZeroTier / WireGuard）。
2. 客户端服务器地址直接填写 NAS 的组网 IP（例如 `http://100.88.12.34:8080`）或 MagicDNS 域名（若开启 Tailscale HTTPS 则填 `https://nas.tailnet-xxxx.ts.net`）。
3. 即使 NAS 没有任何公网端口映射，手机在蜂窝网络下也能随时加密同步数据。

---

## 5. 订阅 `.ics` 扣费日历（iPhone / Mac / Outlook 原生提醒）

在 App 的 **设置 → 云同步** 页面中，可直接复制你的专属日历订阅链接：

```text
http(s)://<你的NAS地址>/ics/<你的个人ics_token>.ics
```

- **iPhone / iPad**：设置 → 日历 → 账户 → 添加账户 → 其他 → 添加已订阅的日历 → 粘贴链接。
- **macOS 日历**：文件 → 新建日历订阅 → 粘贴链接，建议自动刷新设为「每天」。
- **安全提示**：该链接依靠随机高强度 Token 鉴权，切勿公开分享；若不慎泄露，可在 App 内点击「重置日历订阅链接」立即作废旧链接。

---

## 6. 数据备份

所有服务端数据均位于宿主机挂载目录 `./data/` 中（包含 `isubscribe.db` 及 WAL 文件）。建议利用 NAS 自带的定时任务每天打包备份 `./data/` 目录。
