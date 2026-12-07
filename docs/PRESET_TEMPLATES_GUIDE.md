# iSubscribe 订阅模板库扩展规范（YAML / JSON 与远程订阅）

iSubscribe 支持通过 **本地导入（`.yaml` / `.yml` / `.json`）** 或 **远程 URL 订阅（例如 GitHub 公开仓库、jsDelivr CDN）** 扩展内置的订阅预设模板，同时保持 **Local-First 纯离线默认可用**（未主动添加或点击更新时，App 启动零额外网络请求）。

---

## 1. 模板包格式（Schema v2，推荐 YAML）

支持单文件 `presets.yaml` 或主索引 `index.yaml` 拆分多个子文件：

```yaml
schema_version: 2
name: "Top 500 订阅模板库"
version: "2026.12.01"
updated_at: "2026-12-07"
description: "社区维护的全球主流订阅服务与会员档位库"

# 可选：新增或覆写公司元数据（用于「按公司」分组与拼音/英文首字母排序）
companies:
  figma:
    zh: "Figma"
    en: "Figma"
    zh_sort: "figma"
    en_sort: "figma"
  linear:
    zh: "Linear"
    en: "Linear"

# 可选：自定义新分类（内置已有 ai/shopping/entertainment/music-reading/cloud/tools/gaming/security/network/telecom/dining/fitness/social）
categories:
  - key: design
    zh: "设计与创意"
    en: "Design & Creative"

# 方式 A：直接内联服务列表
presets:
  - key: figma
    name: Figma
    company: figma
    category: tools
    icon: palette
    icon_url: https://cdn.simpleicons.org/figma/F24E1E
    color: "#F24E1E"
    url: https://www.figma.com
    currency: USD
    unit: month
    count: 1
    price: 15.0
    supports_stacked_tiers: false
    aliases: [figma, 设计, ui]
    plans:
      - label: Professional
        price: 15.0
        display_name: Figma Professional
      - label: Organization
        price: 45.0
        display_name: Figma Organization

# 方式 B：按公司拆分多文件仓库时，在 index.yaml 中引用相对路径
includes:
  - companies/adobe.yaml
  - companies/apple.yaml
  - companies/google.yaml
```

> 兼容 v1：也直接兼容顶层为 JSON/YAML 数组 `[ { "key": "...", "name": "...", ... } ]` 的旧格式。

---

## 2. 字段说明

### 服务条目 (`presets[]`)

| 字段 | 必填 | 说明 |
| :--- | :--- | :--- |
| `key` | 是 | 全局唯一标识符（如 `figma`、`icloud`）；与内置或前置源 `key` 相同时会覆盖更新该模板 |
| `name` | 是 | 模板显示名称 |
| `company` | 否 | 所属公司 `key`（默认 `generic`），需与内置或 `companies` 节点中的 `key` 对应 |
| `category` | 否 | 分类 `key`（默认 `other`） |
| `icon` | 否 | 内置兜底图标名（如 `sparkles`、`cloud`、`music`、`game`、`doc`、`bag`、`lock`、`code`） |
| `icon_url` | 否 | 自定义图标 URL（支持 Simple Icons SVG/PNG 或官网高清图标）；留空则自动按 `url` 抓取站点 Favicon |
| `color` | 否 | 品牌主色十六进制（默认 `#007AFF`） |
| `url` | 否 | 官网/退订管理页面链接 |
| `currency` | 否 | 默认币种 ISO 代码（如 `CNY`、`USD`、`HKD`、`EUR`、`JPY`） |
| `unit` | 否 | 计费周期单位：`day` / `week` / `month` / `year` / `once` |
| `count` | 否 | 计费周期步长（默认 `1`） |
| `price` | 否 | 默认账单金额 |
| `aliases` | 否 | 搜索别名列表（中文简称、拼音缩写、英文别名等），输入服务名称时自动模糊匹配 |
| `supports_stacked_tiers` | 否 | 是否显示「多等级会员 / 顺延队列」卡片；缺省时根据 `tiers` 是否非空自动判断 |
| `tiers` | 否 | 存在包含顺延关系的会员等级列表（从高到低，如 `["SVIP", "VIP"]`） |
| `plans` | 否 | 订阅档位列表（如 `50GB` / `200GB` / `Plus` / `Pro`） |

### 档位条目 (`plans[]`)

| 字段 | 必填 | 说明 |
| :--- | :--- | :--- |
| `label` | 是 | 档位短标签（如 `Pro`、`家庭版`、`200GB`） |
| `price` | 是 | 该档位价格 |
| `currency` | 否 | 覆盖外层币种 |
| `unit` | 否 | 覆盖外层周期单位 |
| `count` | 否 | 覆盖外层周期步长 |
| `display_name` (或 `displayName`) | 否 | 选中档位后填入「服务名称」的完整名称；缺省为 `"{name} {label}"` |

---

## 3. 官方公共模板库与客户端订阅

官方独立模板库已托管在：`https://github.com/chen3286822/iSubscribe-Presets`

1. 若自建第三方模板库，可在 GitHub 创建公开仓库，放入 `index.yaml` 与 `companies/*.yaml`。
2. 在 iSubscribe **「设置」→「预设模板库与订阅源」**（或新增订阅页右上角云下载图标）点击 **「订阅远程地址」**。
3. 粘贴以下任一链接即可自动拉取并支持后续点击更新：
   - 官方库 · 国内 CDN 加速（推荐）：`https://cdn.jsdelivr.net/gh/chen3286822/iSubscribe-Presets@main/dist/presets.yaml`
   - 官方库 · GitHub Raw：`https://raw.githubusercontent.com/chen3286822/iSubscribe-Presets/main/dist/presets.yaml`
   - 官方库 · 多文件索引版：`https://cdn.jsdelivr.net/gh/chen3286822/iSubscribe-Presets@main/index.yaml`
   - 任意 GitHub 网页链接（App 会自动转为 Raw）：`https://github.com/<user>/<repo>/blob/main/index.yaml`
