# EyeComfort

A small macOS menu bar utility that puts **eye-comfort switches + brightness + tone** into one panel. Changes apply instantly.

- Turns off built-in display processing that tires some eyes (GPU dithering / brightness compensation / color temperature compensation / uniformity correction)
- Hardware backlight brightness (same channel as F1/F2) + optional software dimming
- Optional manual tone controls (contrast / white softness / warm–cool / add blue / vividness)
- Launch at login; re-applies if the system resets things
- 100% local: no network, no telemetry, no accounts

> Apple Silicon (arm64) only, macOS 13 or later.

## Screenshots

| Presets | Features |
|---|---|
| ![Presets](docs/screenshots/en_presets.png) | ![Features](docs/screenshots/en_switches.png) |

| Tone | Brightness |
|---|---|
| ![Tone](docs/screenshots/en_tone.png) | ![Brightness](docs/screenshots/brightness.png) |

![App icon](docs/screenshots/app-icon.png)

Other languages: [中文](README.md) · [日本語](README.ja.md)

## Install

1. Download the latest `EyeComfort-x.x.dmg` from Releases and drag it to **Applications**
2. If macOS warns that the app is unsigned: right-click → Open, or run
   `xattr -dr com.apple.quarantine /Applications/EyeComfort.app`
3. A green sun icon appears in the menu bar; click it to open the panel

## Usage

The panel has four tabs:

| Tab | What it does |
|---|---|
| Presets | Ready-made sets of settings — tap to apply the whole set. You can also save your own settings as a named preset |
| Features | Four low-level switches: **on = turn that built-in feature off**. Each row shows the current result, and the bottom shows the "off X/4" progress |
| Tone | Manual tone (off by default). When on, sliders apply instantly; if things look wrong, **Reset to neutral** restores everything in one click. Warns if BetterDisplay is running (the two would conflict) |
| Brightness | Hardware backlight (same control as F1/F2) and software dimming |

Language: pick 中文 / English / 日本語 at the top right of the panel. Applies immediately and is remembered.

Notes:
- All four switches default to "system default"; flip one on to turn that built-in feature off. Flip it off to restore the factory behavior.
- **Reset to neutral** only clears color values; it never touches brightness.
- Config is stored in `~/Library/Application Support/EyeComfort/`.

## Build from source

Requires Xcode Command Line Tools (or Xcode).

```bash
# Build the .app (arm64 / macOS 13+)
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

## Tests

`Tests/main.swift` is a self-checking test runner: it asserts on the core logic **and** exercises the real display (the screen may change briefly and is restored at the end). Quit other display tools (BetterDisplay / Stillcolor) before running it:

```bash
swiftc -O -target arm64-apple-macos13.0 -sdk $(xcrun --show-sdk-path) \
  -o /tmp/eyetests Tests/main.swift \
  Sources/Brightness.swift Sources/Controller.swift Sources/Framebuffer.swift \
  Sources/LaunchAgent.swift Sources/Models.swift Sources/Store.swift Sources/ToneLUT.swift Sources/L10n.swift \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreGraphics -framework CoreFoundation
EYECOMFORT_HOME=/tmp/ec_test /tmp/eyetests
```

## How it works

- Four low-level switches: IOKit properties on the `IOMobileFramebufferAP` node (`enableDither` / `IOMFBBrightnessCompensationEnable` / `IOMFBTemperatureCompensationEnable` / `uniformity2D`)
- Hardware brightness: private `DisplayServices` (`DisplayServicesGetBrightness / SetBrightness`), the same channel F1/F2 use
- Tone: a self-built 3-channel 256-level lookup table (`CGSetDisplayTransferByTable`); the highlight/contrast/temperature formulas follow the curve measured from BetterDisplay
- Watcher: display-reconfiguration callback + 20-second check; re-applies when values drift or get reset
- If the color table still holds a leftover curve from another app while **Manual tone** is off, EyeComfort restores it to identity

## Known limitations

- Only tested on Apple Silicon built-in displays; external displays are untested
- Tone formulas are an approximation of BetterDisplay's behavior, not pixel-identical
- Uses private system interfaces; future macOS releases may break them
- Not notarized: first launch needs manual approval

## Acknowledgements

Watcher design (display-reconfiguration callback + debounce) is inspired by [Stillcolor](https://github.com/aiaf/Stillcolor). Tuning knowledge comes from BetterDisplay.

## License

[MIT](LICENSE)
