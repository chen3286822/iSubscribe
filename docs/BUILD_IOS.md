# macOS 编译安装到 iPhone 与上架指南

**iSubscribe** 采用 Flutter 单一代码库，支持在 Windows 上开发与编译桌面端，并在 macOS 笔记本上编译生成 iOS 与 macOS 原生应用。

---

## 1. 在 Mac 上准备环境

1. 从 Mac App Store 安装最新版 **Xcode**，安装后执行一次初始化：
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   ```
2. 安装 **Flutter SDK**（Apple Silicon 与 Intel 均支持）并验证环境：
   ```bash
   flutter doctor -v
   ```
3. 安装 CocoaPods（如尚未安装，推荐 Homebrew）：
   ```bash
   brew install cocoapods
   ```

---

## 2. 真机编译并安装到自己的 iPhone

1. 克隆仓库并进入客户端目录：
   ```bash
   git clone https://github.com/chen3286822/iSubscribe.git
   cd iSubscribe/app
   flutter pub get
   flutter gen-l10n
   dart run build_runner build --delete-conflicting-outputs
   ```
2. 用 Xcode 打开 iOS 工程：
   ```bash
   open ios/Runner.xcworkspace
   ```
3. 在 Xcode 左侧选择 **Runner → Signing & Capabilities**：
   - 勾选 **Automatically manage signing**
   - **Team** 选择你的 Apple ID 个人团队
   - **Bundle Identifier** 改为全球唯一的标识（例如 `com.<你的名字>.isubscribe`）
4. 用数据线连接 iPhone（或开启同一 Wi-Fi 无线调试），在 Xcode 顶部设备栏选择你的 iPhone，或直接命令行运行：
   ```bash
   flutter run --release
   ```
5. 首次在 iPhone 上运行自签 App 时，前往 iPhone **设置 → 通用 → VPN 与设备管理**，信任你的开发者证书即可打开。

---

## 2.1 在 Xcode 中启用 iOS 桌面小组件与锁屏组件 (`iSubscribeWidget`)

仓库已提供完整的 WidgetKit SwiftUI 代码（`app/ios/iSubscribeWidget/`）与主工程桥接（`app/ios/Runner/AppDelegate.swift` + `Runner.entitlements`）。在 macOS 上首次打包如需启用桌面/锁屏小组件，只需在 Xcode 中完成以下 3 步绑定：

1. 在 Xcode 菜单选择 **File → New → Target… → Widget Extension**，Product Name 填 `iSubscribeWidget`（取消勾选 Include Live Activity），并将自动生成的模板文件替换为仓库 `app/ios/iSubscribeWidget/` 中已有的 `iSubscribeWidget.swift`、`iSubscribeWidgetBundle.swift`、`Info.plist` 与 `iSubscribeWidget.entitlements`。
2. 分别选中 **Runner** 与 **iSubscribeWidget** Target 的 **Signing & Capabilities**，添加 **App Groups** 能力并勾选相同的组 ID：`group.com.isubscribe.shared`（Team 选择你的 Apple Developer 团队）。
3. 重新运行 `flutter run --release`，即可在 iPhone 主屏幕与锁屏界面添加 iSubscribe 桌面/锁屏小组件。

---

## 3. 关于 iOS 签名的 3 种选择

| 方案 | 费用 | 有效期与限制 | 适用场景 |
| :--- | :---: | :--- | :--- |
| **免费个人 Apple ID + Xcode** | 免费 | **7 天有效**，到期需用 Mac 重新编译覆盖安装一次（本地数据不丢） | 初期验证、手里常备 Mac |
| **AltStore / SideStore（自签续期）** | 免费 | 同一 Wi-Fi 或 VPN 下可**自动无线续签**，无需每周插线连 Mac | 无年费长期自用 |
| **Apple Developer Program** | **\$99 / 年** | **1 年有效** + 支持 TestFlight（90 天免连线给朋友测）+ 可正式上架 App Store | 长期省心自用或公开发布 |

---

## 4. 面向未来上架 App Store 的准备清单

本项目在 Phase 1 起已按上架标准预留架构，当你决定花 \$99/年上架时，只需补充以下合规与商店素材：

1. **同步与离线合规**：
   - App 默认进入**完全离线模式**，不强制用户拥有 NAS 账号即可完整使用全部本地记录、统计与提醒功能，完全符合 App Store Review Guidelines 审核规范。
   - Phase 2 将补齐 **WebDAV** 同步，让无 NAS 的普通用户也能使用坚果云 / Nextcloud 等通用存储同步。
2. **权限声明（已预留至 `Info.plist`）**：
   - `NSFaceIDUsageDescription`：说明生物识别锁仅用于本地保护个人订阅账单隐私。
   - 本地网络与私网 ATS：仅允许用户主动配置的私有网段 NAS 同步，不全局关闭 ATS 安全校验。
3. **商店发布素材**：
   - 准备 App Icon（1024x1024 PNG 无透明通道）与 6.7"/6.5"/5.5" iPhone + 桌面端截图
   - 托管静态的 **隐私政策（Privacy Policy）** 与 **支持页面（Support URL）**（可用 GitHub Pages 免费托管）
   - 若上架 **中国区 App Store**，需提前完成 App ICP 备案；仅上架海外区（如美区/港区）则无需备案。
