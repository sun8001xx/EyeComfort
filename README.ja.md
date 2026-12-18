# EyeComfort

macOS のメニューバー常駐ユーティリティ。「目に優しいスイッチ ＋ 明るさ ＋ 色調」を 1 つのパネルにまとめ、タップですぐ反映します。

- 目の疲れの原因になりやすい標準の表示処理をオフに（GPU ディザリング / 輝度補償 / 色温補償 / 画面の均一性補正）
- ハードウェア輝度（F1/F2 と同じ経路）＋ ソフトウェア調光
- 任意の手動色調（コントラスト / 白の柔らかさ / 暖かさ・冷たさ / 青の追加 / 鮮やかさ）
- ログイン時に自動復元。システムにリセットされても再適用します
- 完全ローカル動作：通信なし、データ収集なし

> Apple Silicon（arm64）のみ、macOS 13 以降。

## スクリーンショット

| プリセット | 機能 |
|---|---|
| ![プリセット](docs/screenshots/ja_presets.png) | ![機能](docs/screenshots/ja_switches.png) |

| 色調 | 明るさ |
|---|---|
| ![色調](docs/screenshots/ja_tone.png) | ![明るさ](docs/screenshots/brightness.png) |

![アプリアイコン](docs/screenshots/app-icon.png)

他の言語：[中文](README.md) · [English](README.en.md)

## インストール

1. Releases から最新の `EyeComfort-x.x.dmg` をダウンロードし、「アプリケーション」へドラッグ
2. 未署名のため警告が出る場合：右クリック →「開く」、または
   `xattr -dr com.apple.quarantine /Applications/EyeComfort.app`
3. メニューバーに緑の太陽アイコンが表示されます。クリックでパネルを開きます

## 使い方

パネルは 4 つのタブに分かれています。

| タブ | 内容 |
|---|---|
| プリセット | 調整済みの設定一式。タップでまとめて適用。自分の設定を名前付きで保存できます |
| 機能 | 4 つの下層スイッチ：**オン = その標準機能をオフにする**。各行の下に現在の状態、下部に「オフ X/4」を表示 |
| 色調 | 手動色調（初期値はオフ）。オンにするとスライダーが即反映。おかしくなったら「ニュートラルに戻す」で一発復元。BetterDisplay の動作中は競合を警告 |
| 明るさ | ハードウェア輝度（F1/F2 と同じ）とソフトウェア調光 |

言語：パネル右上で 中文 / English / 日本語 を切替。即時反映され、次回も保持されます。

補足：
- 4 つのスイッチは初期値が「システム標準」。オンにするとその標準機能をオフにし、オフに戻すと工場出荷の状態に戻ります。
- 「ニュートラルに戻す」は色の値だけをリセットし、明るさには触りません。
- 設定ファイル：`~/Library/Application Support/EyeComfort/`。

## ソースからビルド

Xcode Command Line Tools（または Xcode）が必要です。

```bash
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

## テスト

`Tests/main.swift` は「単体アサート ＋ 実機チェック」を兼ねた自己診断プログラムです。実際の画面を一時的に変更します（最後に元へ戻します）。BetterDisplay / Stillcolor など他の表示ツールは終了してから実行してください。

```bash
swiftc -O -target arm64-apple-macos13.0 -sdk $(xcrun --show-sdk-path) \
  -o /tmp/eyetests Tests/main.swift \
  Sources/Brightness.swift Sources/Controller.swift Sources/Framebuffer.swift \
  Sources/LaunchAgent.swift Sources/Models.swift Sources/Store.swift Sources/ToneLUT.swift Sources/L10n.swift \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreGraphics -framework CoreFoundation
EYECOMFORT_HOME=/tmp/ec_test /tmp/eyetests
```

## 仕組み

- 4 つの下層スイッチ：`IOMobileFramebufferAP` ノードの IOKit プロパティ（`enableDither` / `IOMFBBrightnessCompensationEnable` / `IOMFBTemperatureCompensationEnable` / `uniformity2D`）
- ハードウェア輝度：プライベート `DisplayServices`（`DisplayServicesGetBrightness / SetBrightness`、F1/F2 と同じ経路）
- 色調：独自の 3 チャンネル 256 階調ルックアップテーブル（`CGSetDisplayTransferByTable`）。ハイライト／コントラスト／色温の式は BetterDisplay の実測カーブに合わせています
- 監視：ディスプレイ再設定コールバック ＋ 20 秒ごとのチェック。値がずれたりリセットされたら再適用
- 「手動色調」がオフのとき、他のアプリが残した色カーブがあれば元の状態に戻します

## 既知の制限

- Apple Silicon 内蔵ディスプレイでのみ検証済み。外付けディスプレイは未検証
- 色調の式は BetterDisplay の挙動の近似で、画素単位で同一ではありません
- プライベートなシステム API を使用しているため、将来の macOS で動かなくなる可能性があります
- 公証（notarization）未対応のため、初回起動時に手動での許可が必要です

## 謝辞

監視の仕組み（ディスプレイ再設定コールバック ＋ デバウンス）は [Stillcolor](https://github.com/aiaf/Stillcolor) に着想を得ています。調整の知見は BetterDisplay に基づきます。

## ライセンス

[MIT](LICENSE)
