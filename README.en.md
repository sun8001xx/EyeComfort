# EyeComfort

<img src="docs/screenshots/app-icon.png" alt="EyeComfort icon" width="72" height="72" align="left" hspace="12" />

A small macOS menu bar app that puts **eye-comfort switches, brightness and tone** in one panel — tap once and it takes effect.

The longer we stare at a screen, the more tired our eyes get. Some of that comes from the display itself; some comes from the system quietly "helping" — auto-adjusting brightness or colour temperature, or layering subtle processing that makes white text feel harsh. **EyeComfort hands those switches back to you: turn off what you want, tune what you want, one slider at a time.**

- Turn off built-in display processing that tires some eyes (GPU dithering / brightness compensation / colour temperature compensation / uniformity)
- Adjust screen brightness, and dim further in software when you need to
- Optional manual tone controls (contrast / white softness / warm–cool / add blue / vividness — true saturation, always on)
- Auto-restore at login; if the system resets your settings, EyeComfort quietly puts them back
- Update check: "Release notes" in the footer turns green when a new version is out; the Release notes sheet shows the new version and what's new, with one-click download of the installer
- 100% local: no network, no telemetry, no accounts

> **Compatibility**: **macOS 12 (Monterey) and later**, **universal binary for both Intel and Apple-silicon (M-series) Macs**. The four low-level display switches are only available on Apple-silicon built-in displays; on Intel Macs the app tells you so, and brightness, tone and Eye care+ keep working. External displays are still being adapted.

## Download

**Grab the installer directly (recommended):**

👉 **[Download EyeComfort 1.8 (.dmg)](https://github.com/sun8001xx/EyeComfort/releases/latest)**

Or browse [all releases](https://github.com/sun8001xx/EyeComfort/releases) and pick a version.

Three steps:
1. Open the `.dmg` and drag EyeComfort into your **Applications** folder
2. First launch may say the developer cannot be verified. In Applications, **right-click EyeComfort → Open**, then click **Open** again. This is the usual prompt for small utilities that are not on the App Store — not a virus.
3. A green sun icon appears in the menu bar (top right). Click it to open the panel.

## Friendly heads-up: before you open it, after you quit

**Before you start**
- This app changes display settings (switches, brightness, tone). Those settings are **temporary**: after a restart, a display change or closing and reopening the lid, the system may reset them. Don't worry — EyeComfort watches for that and puts them back automatically.
- If you already use **another display or dimming tool**, please **keep only one running at a time**. Two tools adjusting the same screen will fight each other: the picture may flicker, dim suddenly, or look gray. Quit the other tool before opening EyeComfort.
- When you first try **Manual tone**, drag the sliders slowly. If the picture looks gray or odd, hit **Reset to neutral** in the panel — one click puts everything back. You can't break anything.

**When you quit**
- The four switches **stay as you left them** after quitting; they don't snap back. To go back to the system default, reopen EyeComfort and turn the switch off.
- If **Manual tone** is on, quitting restores the screen's colours to normal — no odd tint is left behind.
- If **Auto-restore at login** is enabled, your settings come back the next time you log in.

**In one line**: try things freely — "Reset to neutral" is your undo button. When you're done, just quit; your screen is fine.

## Screenshots

| Presets | Features |
|---|---|
| ![Presets](docs/screenshots/en_presets.png) | ![Features](docs/screenshots/en_switches.png) |
| **Tone** | **Brightness** |
| ![Tone](docs/screenshots/en_tone.png) | ![Brightness](docs/screenshots/en_brightness.png) |
| **Eye care+** | |
| ![Eye care+](docs/screenshots/en_eye.png) | |

The interface is available in three languages (switch at the top right). Previews of the other two:

| 中文 | 日本語 |
|---|---|
| ![中文](docs/screenshots/presets.png) | ![日本語](docs/screenshots/ja_presets.png) |
| ![中文 eye](docs/screenshots/eye.png) | ![JA eye](docs/screenshots/ja_eye.png) |

Other languages: [中文](README.md) · [日本語](README.ja.md)

## How to use it

Five tabs, from simple to fine-tuning:

| Tab | What it's for |
|---|---|
| **Presets** | Ready-made sets of settings — tap to apply the whole set. Once you like your own tuning, name it and save it to switch back anytime |
| **Features** | Four switches: **on = turn that built-in processing off**. Each row tells you the current result, and the bottom tracks "off X/4" |
| **Tone** | Manual colour tuning (off by default). When on, sliders apply instantly; if things look off, **Reset to neutral** restores everything |
| **Brightness** | Screen brightness; if the lowest hardware level is still too bright, use "Dim further" (software dimming) to go lower — all the way to black |
| **Eye care+** | PWM flicker guard (minimum hardware brightness floor + software dimming), Black & white reading (experimental — see the note below) / low-color-level reading, scheduled night warming & dimming, eye-break reminders |

You can also switch between **中文 / English / 日本語** at the top right — it applies right away and is remembered next time.

A few tips:
- All four switches start at "system default". Flip one on to turn that processing off; flip it back off to restore the factory behaviour. Nothing is permanent.
- **Reset to neutral** on the Tone tab only resets colours; it never touches brightness.
- Settings live in `~/Library/Application Support/EyeComfort/`.

## Build from source (for developers)

Requires Xcode Command Line Tools (or Xcode).

```bash
# Build a universal binary (arm64 + x86_64 / macOS 12+)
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

## Tests

`Tests/main.swift` is a self-checking test runner: it asserts on the core logic **and** exercises the real display (the screen may change briefly and is restored at the end). Quit other display tools before running it:

```bash
swiftc -O -target arm64-apple-macos12.0 -sdk $(xcrun --show-sdk-path) \
  -o /tmp/eyetests Tests/main.swift \
  Sources/Brightness.swift Sources/Controller.swift Sources/Framebuffer.swift \
  Sources/LaunchAgent.swift Sources/Models.swift Sources/Store.swift Sources/ToneLUT.swift Sources/L10n.swift Sources/ColorOverlay.swift Sources/Updater.swift \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreGraphics -framework CoreFoundation -framework QuartzCore -framework UserNotifications
EYECOMFORT_HOME=/tmp/ec_test /tmp/eyetests
```

## How it works

- Four low-level switches: IOKit properties on the `IOMobileFramebufferAP` node (`enableDither` / `IOMFBBrightnessCompensationEnable` / `IOMFBTemperatureCompensationEnable` / `uniformity2D`)
- Brightness: private `DisplayServices` (`DisplayServicesGetBrightness / SetBrightness`)
- Tone: a self-built 3-channel 256-level lookup table (`CGSetDisplayTransferByTable`)
- Watcher: display-reconfiguration callback + 20-second check; re-applies when values drift or get reset
- Black & white reading (experimental) and Vividness: compositor filter layer (`CABackdropLayer` + `colorSaturate`) instead of the lookup table, so colours are truly desaturated / boosted without changing brightness. macOS may silently drop this filter after display sleep, lock or space switch — hence the "experimental / not yet stable" label; flip the switch on again if it goes back to colour
- Vividness sits in its own card at the top of the Tone tab and works even when Manual tone is off
- If another app left a colour curve on the display while **Manual tone** is off, EyeComfort restores the original table

## Known limitations

- UI, brightness, tone and Eye care+ work on macOS 12+ (universal binary for Intel and Apple silicon); the four low-level display switches are currently only available on Apple-silicon built-in displays — Intel Macs see a note and everything else still works
- External displays are still being adapted
- Tone formulas are an approximation; every panel looks a little different — trust your own eyes
- ⚠️ **Black & white reading is experimental and not yet stable**: after display sleep, locking the screen or switching spaces it may switch back to colour. Just flip the switch on again (we are still improving it)
- Uses private system interfaces; future macOS releases may break them
- Not notarized: first launch needs manual approval (see step 2 above)

## Acknowledgements

The watcher design (display-reconfiguration callback + debounce) is inspired by [Stillcolor](https://github.com/aiaf/Stillcolor), along with the many hands-on findings shared by the eye-comfort community.

## License

[MIT](LICENSE)
