# EyeComfort

<img src="docs/screenshots/app-icon.png" alt="EyeComfort アイコン" width="72" height="72" align="left" hspace="12" />

macOS のメニューバー常駐ユーティリティ。「目に優しいスイッチ ＋ 明るさ ＋ 色調」を 1 つのパネルにまとめ、タップですぐ反映します。

画面を見続ける時間が長いほど、目は疲れやすくなります。原因はディスプレイそのものだったり、システムの“おせっかいな自動調整”（周囲に合わせて明るさや色温を変えたり、白をまぶしく見せる処理を重ねたり）だったりします。**EyeComfort は、そのスイッチをあなたの手に戻します。切りたいものは自分でオフに、合わせたいものは自分でスライダーを動かす——それだけです。**

- 目の疲れの原因になりやすい標準の表示処理をオフに（GPU ディザリング / 輝度補償 / 色温補償 / 画面の均一性補正）
- 画面の明るさ調整。さらに暗くしたいときは「もう少し暗く」でソフトウェア的に下げられます
- 任意の手動色調（コントラスト / 白の柔らかさ / 暖かさ・冷たさ / 青の追加）
- 鮮やかさ（本物の彩度調整・常時有効）
- ログイン時に自動復元。システムに設定をリセットされても、そっと元に戻します
- 更新チェック：新しい版があると下部の「バージョン情報」が緑色に。バージョン情報の上部に新バージョンと更新内容を表示し、ワンクリックでインストーラをダウンロードできます
- 完全ローカル動作：通信なし、データ収集なし

> **対応環境**：**macOS 12（Monterey）以降**、**Intel と Apple シリコン（M シリーズ）の両方に対応**（ユニバーサルバイナリ）。4 つの下層表示スイッチは Apple シリコン内蔵ディスプレイでのみ利用可能で、Intel 機ではその旨を表示し、明るさ・色調・「アイケア+」はそのまま使えます。外付けディスプレイは順次対応中です。

## ダウンロード

**インストーラーを直接ダウンロード（おすすめ）：**

👉 **[EyeComfort 1.8 をダウンロード（.dmg）](https://github.com/sun8001xx/EyeComfort/releases/latest)**

[すべてのリリース](https://github.com/sun8001xx/EyeComfort/releases) から好きなバージョンを選ぶこともできます。

インストールは 3 ステップ：
1. `.dmg` を開き、EyeComfort を「アプリケーション」フォルダへドラッグ
2. 初回起動時に「開発元を検証できません」と出た場合：「アプリケーション」で **EyeComfort を右クリック →「開く」**、もう一度「開く」をクリック。App Store 以外の小さなツールではよくある表示で、ウイルスではありません
3. メニューバー右上に緑の太陽アイコンが現れます。クリックするとパネルが開きます

## やさしい注意書き：使い始める前に / 終了したあとに

**使い始める前に**
- このアプリは画面の表示設定（スイッチ・明るさ・色調）を変更します。これらの設定は**一時的**で、再起動・ディスプレイの切替・フタの開け閉めのあとにシステムが初期値へ戻すことがあります。ご安心ください——EyeComfort が監視していて、戻されたら自動で元に戻します。
- **他の表示調整ツールをもう使っている場合**は、**どちらか 1 つだけ**にしてください。2 つのツールが同じ画面を同時に触ると上書きし合い、ちらついたり急に暗くなったり、灰色っぽく見えることがあります。EyeComfort を使うときは、先に他のツールを終了してください。
- はじめて「手動色調」を試すときは、**スライダーを少しずつ動かしてください**。画面が灰色っぽくなったり色が変になったりしたら、パネルの「**ニュートラルに戻す**」を押せば一発で元に戻ります。壊れる心配はありません。

**終了するとき**
- 終了しても、4 つのスイッチは**最後に設定した状態のまま**で、勝手に戻りません。初期値に戻したいときは EyeComfort を開き直してスイッチをオフにしてください。
- 「手動色調」をオンにしている場合、終了時に画面の色は**元の状態に戻ります**。変な色味は残りません。
- 「ログイン時に自動復元」にチェックを入れていれば、次回ログイン時に前回の設定が自動で反映されます。

**ひとことで**：いろいろ試してみてください——「ニュートラルに戻す」が取り消しボタンです。使わないときは終了するだけ。画面は壊れません。

## スクリーンショット

| プリセット | 機能 |
|---|---|
| ![プリセット](docs/screenshots/ja_presets.png) | ![機能](docs/screenshots/ja_switches.png) |
| **色調** | **明るさ** |
| ![色調](docs/screenshots/ja_tone.png) | ![明るさ](docs/screenshots/ja_brightness.png) |
| **アイケア+** | |
| ![アイケア+](docs/screenshots/ja_eye.png) | |

UI は 3 言語に対応（右上で切替）。ほかの 2 言語のプレビュー：

| 中文 | English |
|---|---|
| ![中文](docs/screenshots/presets.png) | ![English](docs/screenshots/en_presets.png) |
| ![中文 eye](docs/screenshots/eye.png) | ![EN eye](docs/screenshots/en_eye.png) |

他の言語：[中文](README.md) · [English](README.en.md)

## 使い方

パネルは 5 つのタブに分かれています。やさしい順に：

| タブ | 内容 |
|---|---|
| **プリセット** | 調整済みの設定一式。タップでまとめて適用。好みに合ったら名前を付けて保存し、いつでも一発で切替 |
| **機能** | 4 つのスイッチ：**オン = その標準処理をオフにする**。各行の下に現在の状態、下部に「オフ X/4」を表示 |
| **色調** | 手動色調（初期値はオフ）。オンにするとスライダーが即反映。おかしくなったら「ニュートラルに戻す」で一発復元 |
| **明るさ** | 画面の明るさ。ハードウェアが最小でも眩しいときは「もう少し暗く」で下げられます |

右上で **中文 / English / 日本語** を切替できます。即時反映され、次回も保持されます。

補足：
- 4 つのスイッチは初期値が「システム標準」。オンにするとその処理をオフにし、オフに戻すと工場出荷の状態に戻ります。何度でも戻せます。
- 色調タブの「ニュートラルに戻す」は**色の値だけ**をリセットし、明るさには触りません。
- 設定ファイル：`~/Library/Application Support/EyeComfort/`。

## ソースからビルド（開発者向け）

Xcode Command Line Tools（または Xcode）が必要です。

```bash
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

## テスト

`Tests/main.swift` は「単体アサート ＋ 実機チェック」を兼ねた自己診断プログラムです。実際の画面を一時的に変更します（最後に元へ戻します）。他の表示ツールは終了してから実行してください。

```bash
swiftc -O -target arm64-apple-macos12.0 -sdk $(xcrun --show-sdk-path) \
  -o /tmp/eyetests Tests/main.swift \
  Sources/Brightness.swift Sources/Controller.swift Sources/Framebuffer.swift \
  Sources/LaunchAgent.swift Sources/Models.swift Sources/Store.swift Sources/ToneLUT.swift Sources/L10n.swift Sources/ColorOverlay.swift Sources/Updater.swift \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreGraphics -framework CoreFoundation -framework QuartzCore -framework UserNotifications
EYECOMFORT_HOME=/tmp/ec_test /tmp/eyetests
```

## 仕組み

- 4 つの下層スイッチ：`IOMobileFramebufferAP` ノードの IOKit プロパティ（`enableDither` / `IOMFBBrightnessCompensationEnable` / `IOMFBTemperatureCompensationEnable` / `uniformity2D`）
- 明るさ：プライベート `DisplayServices`（`DisplayServicesGetBrightness / SetBrightness`）
- 色調：独自の 3 チャンネル 256 階調ルックアップテーブル（`CGSetDisplayTransferByTable`）
- 監視：ディスプレイ再設定コールバック ＋ 20 秒ごとのチェック。値がずれたりリセットされたら再適用
- 白黒リーディング（実験的）と鮮やかさ：ルックアップテーブルではなく、コンポジタのフィルター層（`CABackdropLayer` + `colorSaturate`）で本当に無彩色化／彩度アップします（明るさは変わりません）。画面スリープ・ロック・スペース切替のあと macOS がこのフィルターを黙って外すことがあるため「実験的・不安定」と表示しています。カラーに戻ったらスイッチを入れ直してください
- 鮮やかさは「色調」タブ上部の独立カードにあり、「手動色調」がオフでも常に有効です
- 「手動色調」がオフのとき、他のアプリが残した色カーブがあれば元の状態に戻します

## 既知の制限

- UI・明るさ・色調・アイケア+ は macOS 12 以降（Intel／Apple シリコン両対応のユニバーサルバイナリ）。4 つの下層表示スイッチは現在 Apple シリコン内蔵ディスプレイのみ有効で、Intel 機では案内を表示し、その他は通常どおり使えます
- ⚠️ **白黒リーディングは実験的機能で、まだ不安定です**：画面スリープ、ロック、スペース切替のあとカラーに戻ることがあります。その場合はスイッチを入れ直してください（引き続き改善中です）
- 外付けディスプレイは順次対応中
- 色調の式は近似です。パネルによって見え方が少し違うので、ご自身の目を基準に調整してください
- プライベートなシステム API を使用しているため、将来の macOS で動かなくなる可能性があります
- 公証（notarization）未対応のため、初回起動時に手動での許可が必要です（上の手順 2 を参照）

## 謝辞

監視の仕組み（ディスプレイ再設定コールバック ＋ デバウンス）は [Stillcolor](https://github.com/aiaf/Stillcolor) に着想を得ています。また、目の保護に関するコミュニティの多くの実測知見に基づいています。

## ライセンス

[MIT](LICENSE)
