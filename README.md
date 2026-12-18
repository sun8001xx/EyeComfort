# EyeComfort

一个 macOS 菜单栏小工具：把「护眼开关 + 亮度 + 色调」收进一个界面，点一下即生效。

- 关掉几个容易让眼睛累的系统默认显示处理（GPU 抖动 / 亮度补偿 / 色温补偿 / 屏幕均匀性）
- 硬件背光亮度（和 F1/F2 同一条通道）+ 软件再压暗
- 可选的手动色调（对比度 / 白色柔化 / 冷暖 / 加蓝 / 鲜艳度）
- 开机自启；被系统重置后自动追回
- 完全本地运行，不联网、不收集任何数据

> 仅支持 Apple Silicon Mac（arm64），macOS 13 及以上。

## 截图

| Presets | Features |
|---|---|
| ![Presets](docs/screenshots/presets.png) | ![Features](docs/screenshots/switches.png) |
| **Tone** | **Brightness** |
| ![Tone](docs/screenshots/tone.png) | ![Brightness](docs/screenshots/brightness.png) |

English / 日本語:

| English | 日本語 |
|---|---|
| ![EN](docs/screenshots/en_presets.png) | ![JA](docs/screenshots/ja_presets.png) |

![App icon](docs/screenshots/app-icon.png)

Other languages: [English](README.en.md) · [日本語](README.ja.md)

## 安装

1. 从 Releases 下载最新的 `EyeComfort-x.x.dmg`，拖进「应用程序」
2. 首次打开若提示未签名：右键 → 打开，或执行
   `xattr -dr com.apple.quarantine /Applications/EyeComfort.app`
3. 运行后菜单栏出现一个绿色太阳图标，点它打开面板

## 使用

面板分四页：

| 页签 | 作用 |
|---|---|
| 档位 | 现成的几套参数，点一下整套套用；也可以把自己的设置存成档位 |
| 特性 | 四个底层开关：**打开 = 关掉这项原厂处理**。每项下方会显示当前结果，底部有「已关 X/4 项」进度 |
| 色调 | 手动调色调（默认关闭）。打开后滑块立即生效；拖乱了点「回到中性」一键恢复。检测到 BetterDisplay 在运行会提醒两边会互相覆盖 |
| 亮度 | 硬件背光（和 F1/F2 同一通道）与软件再压暗 |

语言：面板右上角可切换 中文 / English / 日本語，立即生效并记住选择。

tips：
- 四个开关默认都是「系统原样」，自己动手打开才会去关掉对应的原厂处理；关掉开关即恢复原厂开着。
- 色调页的「回到中性」只清色彩参数，不动亮度。
- 配置文件在 `~/Library/Application Support/EyeComfort/`。

## 从源码构建

需要 Xcode Command Line Tools（或 Xcode）。

```bash
# 构建 .app（arm64 / macOS 13+）
mkdir -p build/EyeComfort.app/Contents/MacOS build/EyeComfort.app/Contents/Resources
swiftc -O -target arm64-apple-macos13.0 \
  -sdk $(xcrun --show-sdk-path) \
  -o build/EyeComfort.app/Contents/MacOS/EyeComfort \
  Sources/*.swift \
  -framework SwiftUI -framework AppKit -framework IOKit \
  -framework CoreGraphics -framework CoreFoundation
cp Resources/Info.plist build/EyeComfort.app/Contents/Info.plist
cp Resources/AppIcon.icns build/EyeComfort.app/Contents/Resources/AppIcon.icns
codesign -s - --force build/EyeComfort.app
open build/EyeComfort.app
```

## 测试

`Tests/main.swift` 是「单元断言 + 真机实测」合一的程序，直接对当前显示器读写，运行时屏幕会短暂变化（结束时会恢复）。建议先退出正在使用的显示调色工具（如 BetterDisplay / Stillcolor）再跑：

```bash
swiftc -O -target arm64-apple-macos13.0 -sdk $(xcrun --show-sdk-path) \
  -o /tmp/eyetests Tests/main.swift \
  Sources/Brightness.swift Sources/Controller.swift Sources/Framebuffer.swift \
  Sources/LaunchAgent.swift Sources/Models.swift Sources/Store.swift Sources/ToneLUT.swift Sources/L10n.swift \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreGraphics -framework CoreFoundation
EYECOMFORT_HOME=/tmp/ec_test /tmp/eyetests
```

## 实现说明

- 四个底层开关：IOKit 写 `IOMobileFramebufferAP` 节点的运行属性（`enableDither` / `IOMFBBrightnessCompensationEnable` / `IOMFBTemperatureCompensationEnable` / `uniformity2D`）
- 硬件亮度：系统私有 `DisplayServices` 的 `DisplayServicesGetBrightness / SetBrightness`（与 F1/F2 同一条通道）
- 色调：自建 3 通道 256 级查找表（`CGSetDisplayTransferByTable`），高光/对比度/色温公式按 BetterDisplay 实测曲线对齐
- 看护：显示器重配置回调 + 20 秒巡检，漂移或被重置就重新套用
- 颜色查找表被系统或其他软件留下残留时，在本应用「手动调色调」关闭的情况下会自动还原为原样

## 已知限制

- 只用 Apple Silicon 内置屏实测过；外接显示器未验证
- 调色公式是对 BetterDisplay 行为的近似，不是逐像素等同
- 系统私有接口，未来 macOS 版本可能变动
- 未做公证签名，首次打开需要手动允许

## 致谢

借鉴了 [Stillcolor](https://github.com/aiaf/Stillcolor) 的看护思路（显示器重配置回调 + 去抖重套），以及 BetterDisplay 的调参经验。

## License

[MIT](LICENSE)
