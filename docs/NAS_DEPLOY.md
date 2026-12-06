# NAS Docker 部署指南

**iSubscribe** 服务端基于 Go + 纯 Go SQLite 构建，Docker 镜像约 **20MB**，常驻内存约 **15MB**，支持 `linux/amd64`（x86 群晖 / 威联通 / 飞牛 fnOS / Unraid）与 `linux/arm64`（树莓派 / ARM NAS）。

---

## 1. 部署前准备（源码与目录结构）

> [!IMPORTANT]
> 目前服务端尚未发布预构建的公开 Docker Hub 镜像，需使用本仓库 `server/` 目录在 NAS 上**本地构建**。**请勿只复制单个 `docker-compose.yml` 文件**，否则会因找不到 `isubscribe-server:latest` 镜像而拉取失败。

1. 在 NAS 上新建部署目录（例如群晖 `/volume1/docker/isubscribe`）。
2. 将仓库中的 **`server/` 目录下全部文件** 上传/复制到该目录，确保包含以下结构（重点确认 **`data/` 空目录** 存在）：

```text
/volume1/docker/isubscribe/
├── cmd/
├── internal/
├── data/                 # 务必确保此目录存在（仓库内已附带 .gitkeep 占位）
├── Dockerfile
├── .dockerignore
├── docker-compose.yml
├── .env.example          # 可选：复制为 .env 进行环境变量管理
├── go.mod
└── go.sum
```

> **提示**：群晖 Docker 不会在挂载时自动创建宿主机目录。若手动创建文件而非整包复制，请务必新建一个名为 `data` 的空文件夹，否则容器启动时会报 `Bind mount failed: '.../data' does not exist`。

---

## 2. 配置说明（`docker-compose.yml` 与环境变量）

仓库内 [server/docker-compose.yml](../server/docker-compose.yml) 已针对国内外网络及 NAS 常见环境（如同时运行 AdGuardHome / 防火墙）做了通用优化：

```yaml
services:
  isubscribe-server:
    build:
      context: .
      dockerfile: Dockerfile
      # 构建阶段使用宿主机网络，避免 NAS 开启 AdGuardHome / 防火墙时桥接网络 DNS 超时
      network: host
      args:
        GOPROXY: "${GOPROXY:-https://goproxy.cn|https://proxy.golang.org|direct}"
    image: isubscribe-server:latest
    container_name: isubscribe
    restart: unless-stopped
    ports:
      # 若宿主机 8080 端口已被占用，仅修改冒号左侧端口（例如 "18080:8080"）
      - "8080:8080"
    # 若容器运行后拉取汇率或发送推送出现域名解析失败，可取消下方 dns 注释
    # dns:
    #   - 223.5.5.5
    #   - 1.1.1.1
    environment:
      - PORT=8080
      - DB_PATH=/data/isubscribe.db
      # 留空则首次启动自动在 /data 下生成随机密钥并持久化；也可显式指定 >=32 位强随机字符串
      - JWT_SECRET=${JWT_SECRET:-}
      # 首次注册完自己的账号后，强烈建议改为 false 锁定为个人私用
      - ALLOW_REGISTRATION=${ALLOW_REGISTRATION:-true}
      - EXCHANGE_RATE_REFRESH_HOURS=12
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

### 环境变量说明

| 变量名 | 默认值 | 说明 |
| :--- | :--- | :--- |
| `PORT` | `8080` | HTTP 服务监听端口 |
| `DB_PATH` | `./data/isubscribe.db` | SQLite 数据库文件路径（需挂载持久化卷） |
| `JWT_SECRET` | 自动生成 | JWT 签名密钥；生产环境建议手动配置 >=32 位随机字符 |
| `ALLOW_REGISTRATION` | `true` | 是否允许注册新用户；自己注册好首个账号后改为 `false` 即可关闭注册 |
| `EXCHANGE_RATE_REFRESH_HOURS` | `12` | 后台拉取免费汇率接口的时间间隔；断网时自动使用内置兜底汇率 |
| `NOTIFY_CHECK_INTERVAL_MINUTES` | `60` | 检查订阅扣费预警与每月 1 日月度汇总邮件的周期（分钟） |
| `IMAP_SCAN_TICK_MINUTES` | `15` | 后台检查已启用只读邮箱扫描用户的调度周期（分钟） |
| `GOPROXY`（仅构建） | `https://goproxy.cn\|https://proxy.golang.org\|direct` | Go 模块代理列表，使用 `\|` 分隔，拉取失败时自动依次回退 |

> 推送渠道（Bark / 飞书 / 企业微信 / Telegram / Discord / ntfy / SMTP）与 IMAP 邮箱只读扫描配置均可在客户端 **设置 → 智能录入与服务端增强** 中可视化管理，无需手改容器环境变量。

---

## 3. 启动服务端（图形界面 / 命令行）

### 方式 A：群晖 DSM 7.2+ Container Manager（免终端图形界面，推荐）

1. 打开 **Container Manager（容器管理器）** → 左侧菜单 **项目（Project）** → **新增（Create）**。
2. **项目名称** 填 `isubscribe`，**路径** 选择你的部署目录（例如 `/docker/isubscribe`）。
3. 弹窗提示检测到现有 `docker-compose.yml` 时，选择 **「使用现有的 docker-compose.yml」**。
4. 一路点击 **下一步 → 完成**，等待自动构建并启动容器（状态圆点变为绿色）。

### 方式 B：群晖 DSM 7.1 及以下旧版 Docker（任务计划免 SSH）

旧版「Docker」套件没有「项目」界面时，可通过控制面板任务计划一次性启动：

1. 打开 **控制面板 → 任务计划 → 新增 → 计划的任务 → 用户定义的脚本**。
2. **常规** 页：任务名称填 `start-isubscribe`，用户账号选 **`root`**，**取消勾选「已启动」**（仅手动运行，无需定时重复）。
3. **任务设置** 页 → **运行命令** 填入实际路径（可在 File Station 右键文件夹 →「属性」查看完整位置）：
   ```bash
   cd /volume1/docker/isubscribe
   docker-compose up -d --build
   ```
4. 保存后在任务列表选中该任务，点击顶部 **运行**。

### 方式 C：通用命令行 / SSH（飞牛 fnOS / 威联通 / Unraid / Linux）

在服务端目录执行：

```bash
cd /volume1/docker/isubscribe   # 或仓库 server/ 目录
docker compose up -d --build
```

*(若系统仅安装旧版 Compose v1，则使用 `docker-compose up -d --build`。)*

---

## 4. 验证启动成功

容器启动并显示运行中后，在电脑或手机浏览器打开：

```text
http://<你的NAS局域网IP>:8080/api/v1/health
```

如果看到类似下面的 JSON 返回，说明服务端已正常运行：

```json
{"allow_registration":true,"has_users":false,"status":"ok","version":"2.0.0"}
```

---

## 5. 首次注册与“锁死为私用”步骤

1. 保持 `ALLOW_REGISTRATION=true` 启动容器。
2. 打开 **iSubscribe** 客户端（手机或桌面端），进入 **设置 → 云同步 → 自托管 NAS 服务端**：
   - 服务器地址填入 NAS 地址（例如 Tailscale 地址 `http://100.x.x.x:8080` 或局域网 `http://192.168.1.x:8080`）。
   - 点击 **注册账号**，完成你的主账号创建并触发首次同步。
3. 回到 NAS，将 `docker-compose.yml` 中的 `ALLOW_REGISTRATION` 改为 `false`（若使用 `.env` 则改 `.env`），并重新应用配置：
   - **群晖 Container Manager 图形界面**：在 **项目** 列表选中 `isubscribe` → **操作 → 构建（Build）**（或重启项目）。
   - **命令行**：在目录中执行 `docker compose up -d`。
   - **验证**：再次访问 `/api/v1/health`，确认 `"allow_registration":false` 即锁定完成，同时你的数据与备份仍保留在 `./data/isubscribe.db` 中。

---

## 6. 通过 Tailscale / ZeroTier 外网访问

1. 在 NAS 与手机/电脑上均安装并登录 **Tailscale**（或 ZeroTier / WireGuard）。
2. 客户端服务器地址直接填写 NAS 的组网 IP（例如 `http://100.88.12.34:8080`）或 MagicDNS 域名（若开启 Tailscale HTTPS 则填 `https://nas.tailnet-xxxx.ts.net`）。
3. 即使 NAS 没有任何公网端口映射，手机在蜂窝网络下也能随时加密同步数据。

---

## 7. 订阅 `.ics` 扣费日历（iPhone / Mac / Outlook 原生提醒）

在 App 的 **设置 → 云同步** 页面中，可直接复制你的专属日历订阅链接：

```text
http(s)://<你的NAS地址>/ics/<你的个人ics_token>.ics
```

- **iPhone / iPad**：设置 → 日历 → 账户 → 添加账户 → 其他 → 添加已订阅的日历 → 粘贴链接。
- **macOS 日历**：文件 → 新建日历订阅 → 粘贴链接，建议自动刷新设为「每天」。
- **安全提示**：该链接依靠随机高强度 Token 鉴权，切勿公开分享；若不慎泄露，可在 App 内点击「重置日历订阅链接」立即作废旧链接。

---

## 8. 数据备份

所有服务端数据均位于宿主机挂载目录 `./data/` 中（包含 `isubscribe.db`、`isubscribe.db-wal` 及自动生成的密钥文件）。建议利用 NAS 自带的定时任务每天打包备份 `./data/` 目录。

---

## 9. 常见问题排查（FAQ）

1. **群晖构建日志出现 `□[1A□[2K` 并停在 `Pulling fs layer`**
   - **原因**：`□[1A□[2K` 是终端进度条刷新控制符，群晖网页弹窗不会渲染动态进度条；首次拉取 `golang:1.24-alpine` 镜像通常需要 **2–5 分钟**，并非卡死。可在群晖「资源监控」观察网络下行速率，耐心等待即可。
2. **`go mod download` 超时或连接失败**
   - **说明**：当前配置已默认开启 `build.network: host` 与多源自动回退 `GOPROXY=https://goproxy.cn|https://proxy.golang.org|direct`（`|` 会在网络超时或 DNS 异常时自动尝试下一个源），且已通过 `-tags timetzdata` 内嵌时区数据，无需在运行阶段执行 `apk add` 联网装包。
   - 如处于海外服务器或需要指定自建代理，可在 `.env` 或 `docker-compose.yml` 的 `build.args` 中覆盖 `GOPROXY`（例如 `https://proxy.golang.org,direct`）。
3. **构建成功但启动报错：`Bind mount failed: '.../data' does not exist`**
   - **原因**：宿主机目录下缺少 `data` 子文件夹，群晖 Docker 不会自动新建挂载目录。
   - **解决**：在 File Station 进入部署目录，手动 **新增文件夹 `data`** 后重新启动项目即可。
4. **`8080` 端口已被占用**
   - **解决**：修改 `docker-compose.yml` 中 `ports` 冒号左侧的宿主机端口，例如 `"- 18080:8080"`（右侧保持 `8080` 不变），随后客户端与健康检查地址同步改用 `:18080`。
5. **容器已启动，但服务端拉取汇率或发送推送时域名解析超时**
   - **原因**：如果 NAS 本机运行了 AdGuardHome 等 DNS 容器或设置了严格防火墙，默认 Docker 桥接网络内的容器可能无法正常解析外部域名。
   - **解决**：取消 `docker-compose.yml` 中 `dns:`（`223.5.5.5` / `1.1.1.1`）的注释后重新构建/启动容器即可。
