# Deck

macOS 菜单栏应用切换器：按住一个修饰键，屏幕上弹出当前应用面板，按角标对应的字母/数字键即可切换；也可给应用绑定固定键，直接当作启动器用。

纯本地运行，无网络请求、无账号、无遥测。单个二进制 + 一份配置文件。

![Deck 应用图标](logo/AppIcon-1024.png)

## 功能

- **触发**：按住 Control / Option / Command / Shift（左右两颗同名键都能触发）弹出面板，松开收起；支持 0–400ms 延迟显示。
- **两种键位模式**
  - **自动分配**：字符范围（数字+字母 / 仅数字 / 仅字母）× 键盘布局（左手区 / 全尺寸 / 右手区）决定可用键池，按应用打开顺序占键，退出即释放。
  - **自定义绑定**：手动给应用固定专属键，退出后保留；绑定的应用即使没打开也能按键启动。目标键被占用时自动互换或覆盖。
- **面板**：键位角标、运行中应用正常显示、未打开的固定应用暗色显示、键位用完时无角标（只能鼠标点击）；每行最多 10 格自动换行；图标大小 / 位置 / 显示屏幕可调。
- **健壮性**：漏松键兜底轮询、失焦/锁屏自动复位、Esc 关闭、未映射键原样放行（不吞系统快捷键如 ⌃↑/⌃↓）。
- **设置**：三页（通用 / 键位 / 外观），键位页带实时键盘高亮图与面板预览。

## 环境要求

- macOS 12.0+
- Xcode Command Line Tools（提供 `swiftc`）：`xcode-select --install`
- 不需要完整 Xcode，不需要 CocoaPods / SPM 依赖，无第三方库

## 构建与安装

```bash
./build.sh
ditto build/Deck.app /Applications/Deck.app
open /Applications/Deck.app
```

首次运行会请求两项权限，到 **系统设置 → 隐私与安全性 → 辅助功能** 和 **输入监控** 里勾选 Deck。这是全局键盘事件监听所必需的。

### 关于签名（重要）

- 默认用 ad-hoc 签名即可构建运行。**但是**：ad-hoc 签名下每次重新构建，macOS 会认为是新应用，需要重新勾选上述两项授权。
- 想让授权跨重建保持，跑一次：

  ```bash
  ./signing/setup-signing.sh
  ./build.sh   # 会自动检测到 "Deck Local Signer" 并用它签名
  ```

  这会生成一张**本地自签证书**并导入你的登录钥匙串。它不是 Apple 开发者证书，只对本机有效，不能用于 App Store 或公证。

- 也可用环境变量指定任意已有签名身份：`DECK_SIGN_IDENTITY="你的证书名" ./build.sh`。

> `signing/` 里的 `*.pem` / `*.p12` 是本地私钥，已在 `.gitignore` 排除，任何情况下都不要提交到公开仓库。

## 项目结构

```
QuickSwitch/
├── Sources/
│   ├── Config.swift           # 配置模型、默认值、旧版配置迁移、配置读写、LaunchAgent
│   ├── RunningApps.swift      # 应用跟踪、键位分配/绑定逻辑、纯逻辑自检函数
│   ├── HotkeyMonitor.swift    # CGEvent 事件拦截、触发判定、watchdog、自检钩子
│   ├── HUD.swift              # 弹出面板视图与控制器、角标绘制、屏幕定位
│   ├── AppearancePreview.swift# 设置页内嵌的面板预览
│   ├── Preferences.swift      # 三页偏好设置 UI
│   └── AppDelegate.swift      # 启动、菜单栏图标、事件回调、激活应用、全部自检
├── Resources/
│   ├── Info.plist
│   ├── AppIcon.icns           # 应用图标
│   └── StatusIcon.pdf         # 菜单栏矢量模板图标（自动适配深浅色）
├── signing/setup-signing.sh   # 可选：生成本地自签证书
├── build.sh                   # 构建脚本（swiftc 直编）
├── docs/Deck-产品文档.md      # 完整产品/设计/验收文档
├── prototype/settings-v2.html # 设置页交互原型
└── logo/                      # 图标设计源文件与预览
```

## 定制与改进

代码是无依赖的 Swift + AppKit，改起来直接。常见改动入口：

- **改键位规则/分配算法** → `RunningApps.swift`（`refresh`、`rebind`、`addApp`、`removeBinding` 及对应的纯逻辑函数）
- **加触发键种类** → `Config.swift` 的 `TriggerKey`（`flag` / `keycodes` / `label`）
- **改面板外观/布局** → `HUD.swift` 的 `HUDView`（几何常量在类顶部）
- **改设置项** → `Preferences.swift` + `Config.swift` 的 `DeckConfig`（加字段时注意 `CodingKeys` 与 `init(from:)` 的向后兼容）
- **改事件判定** → `HotkeyMonitor.swift`（注意合成事件需关闭 `watchdogEnabled`）

改完务必跑自检（见下）。新增配置字段时用 `decodeIfPresent` 并提供默认值，保证旧用户配置文件能平滑升级。

## 自检

构建后可用命令行参数跑内部自检，输出 PASS/FAIL：

```bash
./build.sh
build/Deck.app/Contents/MacOS/Deck --selftest          # 按键链路：左右触发键都能弹出、选中、收起
build/Deck.app/Contents/MacOS/Deck --selftest-click    # 鼠标点击切换
build/Deck.app/Contents/MacOS/Deck --selftest-lostkey  # 漏松键兜底 / Esc / 未映射键放行
build/Deck.app/Contents/MacOS/Deck --selftest-bindings # 键位分配纯逻辑
build/Deck.app/Contents/MacOS/Deck --selftest-launch   # 启动未打开的应用
```

调试预览：`--debug-hud`、`--debug-prefs`、`--debug-appearance`、`--debug-bindings`、`--debug-hover`。

运行日志：`~/Library/Application Support/Deck/diagnostic.log`；配置：同目录 `config.json`。

## 已知边界

- 键位基于 macOS 虚拟键码的 ANSI 主键盘区，非 ANSI 布局（如 JIS）和客制化键盘未验证。
- 使用 CGEvent 全局监听 + 无沙箱 + 无 Hardened Runtime，**不适合上架 App Store**。请通过 GitHub Releases 分发源码或自编译版本。
- 界面目前仅简体中文。

## 许可

MIT License，见 [LICENSE](LICENSE)。可以自由使用、修改、分发，保留版权声明即可。
