# EyeComfort

<img src="docs/screenshots/app-icon.png" alt="EyeComfort 图标" width="72" height="72" align="left" hspace="12" />

一个 macOS 菜单栏小工具：把「护眼开关 + 亮度 + 色调」收进一个面板，点一下即生效。

用电脑的时间越长，眼睛越容易累。有些是屏幕本身的问题，有些是系统“自作聪明”的自动处理——比如看久了屏幕会发亮、白底会发刺。**EyeComfort 把这些开关交回给你自己：想关哪一项，自己动手；想调什么，自己拖滑块。**

- 关掉几个容易让眼睛累的系统默认显示处理（GPU 抖动 / 亮度补偿 / 色温补偿 / 屏幕均匀性）
- 调屏幕亮度，还能再往暗里压一档
- 可选的手动色调（对比度 / 白色柔化 / 冷暖 / 加蓝）
- 真·鲜艳度（0 = 全黑白，越大越艳，不改变明暗；随时生效）
- 「护眼加强」：PWM 频闪保护、黑白阅读（实验）、低色阶、定时夜间变暖变暗、用眼休息提醒
- 开机自动恢复；设置被系统重置了会自动追回来
- 检查更新：底栏「版本说明」有新版时变绿加粗；版本说明页顶部提示新版本与更新内容，可一键下载安装包
- 完全本地运行，不联网、不收集任何数据

> **适用机型**：**macOS 12（Monterey）及以上**，**Intel 与 Apple 芯片（M 系列）Mac 通用**（通用二进制）。四个「底层显示开关」只在 Apple 芯片 Mac 的内置屏上可用；Intel 机型会在界面上给出提示，亮度、色调和「护眼加强」等功能照常使用。外接显示器还在陆续适配中。

## 下载安装

**直接下载安装包（推荐）：**

👉 **[下载 EyeComfort 1.8 安装包（.dmg）](https://github.com/sun8001xx/EyeComfort/releases/latest)**

也可以先看 [所有版本列表](https://github.com/sun8001xx/EyeComfort/releases)，再挑一版下载。

安装三步：
1. 下载后双击 `.dmg`，把 EyeComfort 图标拖进「应用程序」文件夹
2. 第一次打开如果提示“无法验证开发者”：在「应用程序」里**右键 EyeComfort → 打开**，再点一次「打开」即可（这是未上架 App Store 的小工具都会遇到的提示，不是病毒）
3. 菜单栏右上角会出现一个绿色的太阳图标，点它就能打开面板

## 温馨提醒：打开前、关闭后

**打开前**，请先知道这几件事👇
- 这个工具会改屏幕的显示设置（开关、亮度、色调），而且这些设置是**“临时”的**：重启电脑、切换显示器、盒盖再打开之后，系统可能会把它们恢复成默认。别担心——EyeComfort 会盯着，发现被改回去就自动帮你调回来。
- 如果你电脑上**已经装了其他调光/护眼工具**，**请只保留一个在用**。两个工具同时管同一块屏幕，会互相覆盖，画面可能忽明忽暗，甚至发灰。用 EyeComfort 的话，先把其他工具退掉再开它。
- 第一次调「手动调色调」时，建议**一点一点慢慢拖**。画面一旦发灰或颜色怪，点面板里的「**回到中性**」，一键就能恢复原样，不用怕调坏。

**关闭或退出时**，也不用担心：
- 退出 EyeComfort 后，上面那四个开关**会保持你最后设置的状态**，不会自动弹回去；想恢复原样，重新打开它把开关关掉即可。
- 如果你开着「手动调色调」，退出时它会把屏幕颜色**还原成你原来的样子**，不会留下奇怪的色调。
- 如果你勾了「开机自动恢复」，下次开机它会自动按上次的设置生效。

**一句话总结**：大胆试，调乱了有「回到中性」；不想用了，退出就行，屏幕不会坏。

## 截图

| 档位 | 特性 |
|---|---|
| ![档位](docs/screenshots/presets.png) | ![特性](docs/screenshots/switches.png) |
| **色调** | **亮度** |
| ![色调](docs/screenshots/tone.png) | ![亮度](docs/screenshots/brightness.png) |
| **护眼加强** | |
| ![护眼加强](docs/screenshots/eye.png) | |

界面内置三种语言（右上角切换），下面分别是英文、日文界面预览：

| English | 日本語 |
|---|---|
| ![EN](docs/screenshots/en_presets.png) | ![JA](docs/screenshots/ja_presets.png) |
| ![EN eye](docs/screenshots/en_eye.png) | ![JA eye](docs/screenshots/ja_eye.png) |

其他语言说明：[English](README.en.md) · [日本語](README.ja.md)

## 怎么用

面板分五页，从简单到细调：

| 页签 | 它是干什么的 |
|---|---|
| **档位** | 现成的几套调好的设置，点一下整套用上；自己调顺眼后，也能起个名字存下来，以后一键切回 |
| **特性** | 四个开关：**打开 = 关掉屏幕自带的那项处理**。每项下面会直接写清楚当前结果，底部显示「已关 X/4 项」 |
| **色调** | 手动调颜色（默认关闭）。打开后拖滑块立即生效；拖乱了点「回到中性」一键恢复 |
| **亮度** | 调屏幕亮度；亮度已经拉到最低还嫌亮，可以再用「再暗一点（软件压暗）」往下压，能一路压到全黑 |
| **护眼加强** | PWM 频闪保护（最低硬件亮度下限 + 软件补暗）、黑白阅读（实验，见下方说明）/ 低色阶阅读、定时夜间自动变暖变暗、用眼休息提醒 |

右上角还能切换 **中文 / English / 日本語**，点一下立即生效，下次打开还是你选的语言。

几个小提示：
- 四个开关默认都是「系统原样」——打开开关才会去关掉那项处理；再关掉开关就恢复原厂开着，随时反悔。
- 色调页的「回到中性」**只管颜色，不动亮度**。
- 配置文件放在 `~/Library/Application Support/EyeComfort/`。

## 从源码构建（开发者）

需要 Xcode Command Line Tools（或 Xcode）。

```bash
# 构建通用二进制（arm64 + x86_64 / macOS 12+）
mkdir -p build/EyeComfort.app/Contents/MacOS build/EyeComfort.app/Contents/Resources
for arch in arm64 x86_64; do
  swiftc -O -target $arch-apple-macos12.0 -sdk $(xcrun --show-sdk-path) \
    -o /tmp/EyeComfort.$arch Sources/*.swift \
    -framework SwiftUI -framework AppKit -framework IOKit \
    -framework CoreGraphics -framework CoreFoundation -framework QuartzCore -framework UserNotifications
done
lipo -create /tmp/EyeComfort.arm64 /tmp/EyeComfort.x86_64 \
  -output build/EyeComfort.app/Contents/MacOS/EyeComfort
cp Resources/Info.plist build/EyeComfort.app/Contents/Info.plist
cp Resources/AppIcon.icns build/EyeComfort.app/Contents/Resources/AppIcon.icns
codesign -s - --force build/EyeComfort.app
open build/EyeComfort.app
```

## 测试

`Tests/main.swift` 是「单元断言 + 真机实测」合一的程序，直接对当前显示器读写，运行时屏幕会短暂变化（结束时会恢复）。建议先退出其他调光工具再跑：

```bash
swiftc -O -target arm64-apple-macos12.0 -sdk $(xcrun --show-sdk-path) \
  -o /tmp/eyetests Tests/main.swift \
  Sources/Brightness.swift Sources/Controller.swift Sources/Framebuffer.swift \
  Sources/LaunchAgent.swift Sources/Models.swift Sources/Store.swift Sources/ToneLUT.swift Sources/L10n.swift Sources/ColorOverlay.swift Sources/Updater.swift \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreGraphics -framework CoreFoundation -framework QuartzCore -framework UserNotifications
EYECOMFORT_HOME=/tmp/ec_test /tmp/eyetests
```

## 实现说明

- 四个底层开关：IOKit 写 `IOMobileFramebufferAP` 节点的运行属性（`enableDither` / `IOMFBBrightnessCompensationEnable` / `IOMFBTemperatureCompensationEnable` / `uniformity2D`）；仅 Apple 芯片内置屏有这些属性，Intel 机型自动跳过并提示
- 护眼加强：PWM 下限用 `min(硬件亮度, 下限)` 保护硬件背光、差额在查找表里做软件调暗；低色阶 / 定时变暖走同一张 256 级查找表；休息提醒用 `UNUserNotificationCenter`
- 黑白阅读（实验）与鲜艳度：不是查找表，而是合成器滤镜层（`CABackdropLayer` + `colorSaturate`），真的把彩色变黑白 / 增减颜色浓淡，不改变明暗。⚠️ 系统在屏幕休眠、锁屏或切换界面时会悄悄撤掉该滤镜，所以这个功能**目前还不稳定**：有可能过一会儿自动恢复彩色，再点一下开关即可
- 鲜艳度滑块在「色调」页顶部单独成卡，不打开「手动调色调」开关也随时生效
- 亮度：系统私有 `DisplayServices` 的 `DisplayServicesGetBrightness / SetBrightness`
- 色调：自建 3 通道 256 级查找表（`CGSetDisplayTransferByTable`）
- 看护：显示器重配置回调 + 20 秒巡检，漂移或被重置就重新套用
- 颜色查找表被其他软件留下残留时，在「手动调色调」关闭的情况下会自动还原为原样

## 已知限制

- 界面与亮度/色调/护眼加强支持 macOS 12 及以上（Intel 与 Apple 芯片通用，通用二进制）；四个底层显示开关目前仅 Apple 芯片 Mac 内置屏可用，Intel 机型会看到提示、其余功能照常
- 外接显示器还在陆续适配中
- 调色公式是近似实现，不同屏幕观感会略有差别，请按自己的眼睛为准
- 使用系统私有接口，未来 macOS 版本可能变动
- 未做公证签名，首次打开需要手动允许（见上方安装第 2 步）
- ⚠️ **黑白阅读目前是实验性功能、还不稳定**：屏幕休眠、锁屏、切换桌面空间后，有可能自动恢复成彩色；遇到时重新打开一次开关即可（我们还在继续优化，后续版本会改善）

## 致谢

借鉴了 [Stillcolor](https://github.com/aiaf/Stillcolor) 的看护思路（显示器重配置回调 + 去抖重套），以及社区里关于护眼显示的诸多实测经验。

## License

[MIT](LICENSE)
