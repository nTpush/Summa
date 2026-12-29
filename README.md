# Summa · 星尘计算器

> 归于精确，望向无限 · Return to precision. Look toward the infinite.  
> 回归与展望，无限遐想。

同一件作品的两种表情，通过右上角「归于精确」/「望向无限」互相切换：

- **星尘模式（A）**：WKWebView 加载随应用打包的 `StarMap/StarMap.html`，浩瀚星空与玻璃星体；默认慢动作，可连续输入，每按一次数字，星尘在夜空里连出一段艺术化星座，不打断计算。
- **科学模式（B）**：纯原生 SwiftUI 实现的标准进阶科学计算器，传统暖色调面板（暖米白机身、暖砂显示屏、陶土 AC、琥珀等号、深棕等宽字）。整行表达式编辑、括号高亮、隐式乘法、宇宙常数、天文尺度、单位换算、进制与位运算、复数、统计、矩阵、方程求解、精度档、存储键与历史再引用。

两种模式共享同一份本机历史记录（最多 50 条）与原生设置 / 关于 / 功能介绍 / 隐私政策 / 历史页面。项目无第三方依赖，完全离线运行。

## 文件结构

| 文件 | 职责 |
|---|---|
| `StarMapApp.swift` | A/B 模式容器、WebView 宿主、CoreMotion 倾斜视差与 `starMap` 消息桥 |
| `StarMap.html` | 星尘模式的单文件离线页面（星空、星座、玻璃按键、四则计算、设置与帮助） |
| `AppInfo.swift` | 产品标识、可一键复制的联系邮箱、完整隐私政策页与功能介绍页 |
| `SharedStore.swift` | 共享历史与设置、原生关于 / 设置 / 历史页 |
| `CalcEngine.swift` | 科学计算内核：表达式解析、精确分数与浮点并行、复数、函数 |
| `CalcTools.swift` | 宇宙常数、单位与天文尺度换算、统计、矩阵、方程求解 |
| `ScienceCalculatorView.swift` | 科学模式主界面、括号高亮表达式输入、主键盘 |
| `ScienceDrawers.swift` | 科学函数、常数、换算、统计、矩阵、求解、进制等二级抽屉 |
| `docs/privacy.html` | 公开隐私政策页（App Store Connect 隐私政策 URL） |
| `docs/APP_STORE.md` | App Store 上架资料、描述、隐私标签与提交前检查清单 |

## 在 Mac 上运行

1. 用 Xcode 打开 `StarMap.xcodeproj`。
2. 选择 **StarMap** 方案和 iOS 16.4 或更高版本的 iPhone / iPad 模拟器，按 **⌘R**。
3. 命令行构建需附加 `OTHER_SWIFT_FLAGS=-disable-sandbox`：
   ```sh
   xcodebuild -project StarMap.xcodeproj -scheme StarMap -configuration Debug \
     -sdk iphonesimulator OTHER_SWIFT_FLAGS=-disable-sandbox build
   ```
4. 如需安装到真机，在 **StarMap → Signing & Capabilities** 选择自己的 Team，并确认 Bundle Identifier `com.ntpush.summa` 已在 Apple Developer 注册，再选中设备运行。

## 隐私与联系

- 完全离线、无账号、无广告、无统计或追踪；偏好与最近 50 条历史只保存在本机，可一键清空。
- 应用内「关于 → 隐私政策」和「设置 → 隐私政策」提供完整隐私说明与可一键复制的联系邮箱；星尘模式「设置 → 隐私政策」也可直达同一页面。
- 公开隐私政策页：`docs/privacy.html`。启用 GitHub Pages（`main` 分支 `/docs`）后对应 `https://ntpush.github.io/Summa/privacy.html`。
- 联系邮箱：`1095950397@qq.com`（统一定义在 `StarMap/AppInfo.swift` 的 `AppInfo.contactEmail`）。

## 使用与验证

- 星尘模式：点数字即可连续输入；星座图形为艺术演绎，不作为天文定位依据。支持键盘、结果复制、主题配色与静置 30 秒变暗休眠。
- 科学模式：点 `SCI` 打开函数与工具抽屉；`DEG/RAD` 切换角度单位；历史记录可点算式载入继续编辑重算，或点「用结果」插入结果。有理数运算保留精确分数（如 `1/3 + 1/6 = 1/2`），出现超越函数时自动切 15 位浮点，设置中可选 30 位档。
- 结果：长按或点复制按钮可复制，亦可系统分享。
- 真机验收时，请覆盖横竖屏、安全区、VoiceOver、动态字体、低电量模式、后台恢复、剪贴板、飞行模式重启，以及 A/B 切换后历史记录的一致性。

## 项目状态

源码工程，已在 Xcode 下通过 iOS 模拟器 Debug / Release 编译，尚未真机验证或提交 App Store。上架资料与检查清单见 `docs/APP_STORE.md`。

原生侧只允许加载包内 `StarMap.html`；网页与原生层的交互协议为 `starMap` 消息（`motion` / `navigate` / `history` / `recall` / `share`）与 `starmap:device`、`starmap:tilt`、`starmap:history`、`starmap:recall`、`starmap:edit`、`starmap:share` 事件。
