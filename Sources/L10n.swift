import Foundation

/// 界面语言：中文 / English / 日本語。基准文案为中文，其余语言查表翻译；查不到时回退中文。
final class Lang: ObservableObject {
    static let shared = Lang()

    enum Code: String, CaseIterable, Identifiable {
        case zh, en, ja
        var id: String { rawValue }
        var label: String {
            switch self {
            case .zh: return "中文"
            case .en: return "English"
            case .ja: return "日本語"
            }
        }
    }

    @Published var code: Code {
        didSet { UserDefaults.standard.set(code.rawValue, forKey: "eyecomfort.lang") }
    }

    private init() {
        code = Code(rawValue: UserDefaults.standard.string(forKey: "eyecomfort.lang") ?? "") ?? .zh
    }

    func t(_ zh: String) -> String {
        guard code != .zh, let pair = Lang.table[zh] else { return zh }
        return code == .en ? pair.en : pair.ja
    }
}

/// 取当前语言的文案；带参数时按 format 填充。
func L(_ zh: String, _ args: CVarArg...) -> String {
    let s = Lang.shared.t(zh)
    return args.isEmpty ? s : String(format: s, arguments: args)
}

extension Lang {
    /// key = 中文基准文案，value = (英文, 日文)
    static let table: [String: (en: String, ja: String)] = [
        // 顶栏 / 页签
        "护眼显示调节": ("Eye-care display tuning", "目に優しい表示調整"),
        "看护中": ("Watching", "監視中"),
        "已停止": ("Stopped", "停止中"),
        "档位": ("Presets", "プリセット"),
        "特性": ("Features", "機能"),
        "色调": ("Tone", "色調"),
        "亮度": ("Brightness", "明るさ"),
        "语言": ("Language", "言語"),
        "EyeComfort 护眼调节": ("EyeComfort display tuning", "EyeComfort 表示調整"),

        // 档位页
        "现成档位": ("Presets", "プリセット"),
        "点一下整套套用": ("Tap to apply the whole set", "タップで一式適用"),
        "把我的设置存成档位": ("Save my settings as a preset", "設定をプリセットとして保存"),
        "以后一键切回": ("Switch back anytime", "いつでも一発で切替"),
        "起个名字，例如：晚上看文档": ("Name it, e.g. Night reading", "名前（例：夜の読書）"),
        "保存": ("Save", "保存"),
        "档位 = 一整套现成的调好的参数（开关 + 色调 + 亮度）。点一下整套恢复，不用一个个拖。自己调顺眼后，在上面起个名字存下来。":
            ("A preset is a full set of tuned values (switches + tone + brightness). Tap to restore all at once. Once you like your own tuning, name it and save it above.",
             "プリセットは調整済みの値一式（スイッチ＋色調＋明るさ）。タップでまとめて復元。好みに合ったら上の欄で名前を付けて保存できます。"),
        "已应用：%@": ("Applied: %@", "適用：%@"),
        "已删除档位：%@": ("Preset deleted: %@", "プリセットを削除：%@"),
        "删除这个自定义档位": ("Delete this custom preset", "このカスタムプリセットを削除"),
        "已保存档位：%@": ("Preset saved: %@", "プリセットを保存：%@"),
        "出厂默认": ("Factory default", "工場出荷"),
        "温和模式": ("Gentle mode", "マイルドモード"),
        "标准模式": ("Standard mode", "スタンダードモード"),
        "亮度 %.0f%% · 高光 %.2f · 色温 %+.2f · 饱和 %.2f":
            ("Bri %.0f%% · HL %.2f · Temp %+.2f · Sat %.2f",
             "明るさ %.0f%% · ハイライト %.2f · 色温 %+.2f · 彩度 %.2f"),

        // 特性页
        "关闭原厂特性": ("Turn off built-in features", "標準機能をオフにする"),
        "打开 = 关掉它，自己动手一项项来": ("On = off; flip them one by one", "ON＝オフ。自分で1つずつ"),
        "四项全部关闭 ✓ 原厂那几层自动处理都拿掉了，画面最稳定。":
            ("All four off ✓ Built-in auto processing removed; most stable picture.",
             "4つすべてオフ ✓ 標準の自動処理を外しました。最も安定します。"),
        "这四项出厂默认都开着。自己动手打开右侧开关 = 关掉它（已关 %d/4 项）。":
            ("These four are on by default. Flip a switch on to turn it off (off %d/4).",
             "4つとも初期値はオン。右のスイッチをONにするとオフになります（オフ %d/4）"),
        "关闭 GPU 抖动（Dither）": ("Turn off GPU dithering (Dither)", "GPU ディザリングをオフ（Dither）"),
        "关闭亮度补偿": ("Turn off brightness compensation", "輝度補償をオフ"),
        "关闭色温补偿": ("Turn off color temp compensation", "色温補償をオフ"),
        "关闭屏幕均匀性": ("Turn off uniformity correction", "画面の均一性補正をオフ"),
        "GPU 抖动": ("GPU dithering", "GPU ディザリング"),
        "亮度补偿": ("brightness compensation", "輝度補償"),
        "色温补偿": ("color temperature compensation", "色温補償"),
        "屏幕均匀性": ("uniformity", "均一性補正"),
        "当前：已关闭%@ ✓ 护眼已生效": ("%@ is off ✓ active", "現在：%@ オフ ✓ 有効"),
        "当前：系统原样（%@还开着，打开右边开关可关闭它）":
            ("Now: system default (%@ still on; flip the right switch to turn it off)",
             "現在：システム標準（%@ はオン。右のスイッチでオフ）"),
        "系统默认开着。屏幕靠像素快速交替来混出更多灰阶，细看会有点“沙沙”的颗粒感，有的人看久了眼胀、难聚焦。关掉后画面更稳，颜色过渡会略“硬”。":
            ("On by default. The screen rapidly alternates pixels to simulate more gray levels; some people notice a faint shimmer and eye strain. Turning it off makes the picture steadier; gradients get slightly harder.",
             "初期値はオン。画素を高速に切り替えて階調を作るため、細かくざらついて見えることがあります。オフにすると画面が安定し、グラデーションはやや硬くなります。"),
        "系统会根据环境光自动改屏幕亮度，白底可能忽亮忽暗、显得刺眼。打开本开关 = 关掉它，之后白色更稳定。":
            ("The system adjusts screen brightness to ambient light, so whites may flicker or feel harsh. Flip this switch to turn it off; whites become steadier.",
             "周囲の明るさに合わせて輝度を自動調整します。白がちらついたり眩しく感じることがあります。このスイッチをオンにするとオフになり、白が安定します。"),
        "环境光变化时系统会自动改屏幕冷暖，白底会忽黄忽白。打开本开关 = 关掉它，之后屏幕颜色更稳定。":
            ("The system shifts color temperature with ambient light, so whites may turn yellowish or cool. Flip this switch to turn it off; colors become steadier.",
             "周囲の明るさで色温が自動で変わり、白が黄ばんだり青っぽくなることがあります。ONでオフになり、色が安定します。"),
        "原厂设定会让屏幕边缘、四角亮度略低，看起来有点暗角。打开本开关 = 关掉它，之后整块屏幕亮度更均匀。":
            ("The factory setting dims the edges and corners slightly, like a vignette. Flip this switch to turn it off; the whole screen becomes more even.",
             "工場出荷時は端や四隅がやや暗くなります。ONでオフになり、画面全体が均一になります。"),

        // 色调页
        "手动调色调": ("Manual tone", "手動色調"),
        "打开后才生效": ("Takes effect when enabled", "オンで有効"),
        "现在是关着的：色调由 BetterDisplay 负责。想用本应用的调色，请先退出 BetterDisplay 再打开上面的开关（两个同时改会打架）。":
            ("Off: BetterDisplay handles tone. To use this app's tone controls, quit BetterDisplay first, then turn the switch on (running both conflicts).",
             "現在オフ：色調は BetterDisplay が担当。このアプリで調整するには BetterDisplay を終了してから上のスイッチをオンに（同時使用は競合します）。"),
        "现在是关着的：拖下面的滑块只会记住数值，屏幕不会变。想真的调屏幕，打开上面的开关即可。":
            ("Off: dragging the sliders only saves values; the screen won't change. Turn the switch on to apply them.",
             "現在オフ：スライダーを動かしても値が保存されるだけで画面は変わりません。反映するには上のスイッチをオンにしてください。"),
        "已启用，但 BetterDisplay 也在运行：两边会互相覆盖画面。要调色请先退出 BetterDisplay，否则拖了可能又弹回去。":
            ("Enabled, but BetterDisplay is also running: they overwrite each other. Quit BetterDisplay before tuning.",
             "有効ですが BetterDisplay も動作中。互いに上書きするため、調整前に BetterDisplay を終了してください。"),
        "已启用：现在拖滑块立即改屏幕。画面发灰或颜色怪，点下面「回到中性」一键恢复。":
            ("Enabled: sliders now change the screen immediately. If the picture looks gray or odd, use Reset to neutral below.",
             "有効：スライダーで即座に画面が変わります。灰色や不自然になったら下の「ニュートラルに戻す」で復元できます。"),
        "调色安全阀": ("Tone safety net", "色調の安全弁"),
        "觉得画面发灰/颜色怪就点这里": ("Tap if the picture looks gray or odd", "灰色・不自然なときに"),
        "已回到中性（原样）": ("Back to neutral", "ニュートラルに戻しました"),
        "回到中性（不改亮度）": ("Reset to neutral (keeps brightness)", "ニュートラルに戻す（明るさは維持）"),
        "所有色彩参数清零，画面先恢复正常": ("Clears all color values and restores the picture", "色の値をすべてリセットして画面を戻します"),
        "色彩参数": ("Color adjustments", "色の調整"),
        "拖动立即生效": ("Drag to apply instantly", "ドラッグで即反映"),
        "现在拖动只是保存，不会改屏幕": ("Dragging only saves values for now", "現在ドラッグしても保存のみ"),

        // 色调参数
        "对比度": ("Contrast", "コントラスト"),
        "往左：白底变灰不刺眼　往右：更锐更刺": ("Left: whites turn gray, gentler · Right: sharper, harsher", "左：白が灰色で眩しくない　右：くっきり・眩しい"),
        "往左（负值）把最刺眼的白压灰一点，眼睛更舒服，但黑色也会一起变灰、像蒙层；往右（正值）更清晰锐利，也更刺眼。0 = 原样。":
            ("Negative values (left) dim the harshest whites for comfort, but blacks turn gray too, like a veil. Positive values (right) look sharper but harsher. 0 = unchanged.",
             "左（負）は眩しい白を灰色にして楽にしますが、黒も灰色になります。右（正）はくっきりしますが眩しくなります。0＝変更なし。"),
        "白色柔化（高光）": ("White softness (highlights)", "白の柔らかさ（ハイライト）"),
        "往左：白色更柔不刺眼　最右 = 不处理": ("Left: softer whites · Far right = off", "左：白が柔らかい　一番右＝処理なし"),
        "只管最亮的白色，不动黑色和暗部。往左拉一点就能明显减轻白底刺眼；拉太狠整个画面会发闷。一般停在 0.6～0.9。":
            ("Affects only the brightest whites, not blacks or shadows. A little to the left eases bright white; too far makes the picture dull. Usually 0.6–0.9.",
             "最も明るい白だけを調整し、黒や暗部は変えません。少し左で白の眩しさが軽減、戻しすぎると画面がくすみます。通常 0.6〜0.9。"),
        "整体明暗（中间调）": ("Overall brightness (midtones)", "全体の明るさ（中間調）"),
        "往右：画面泛白变闷　往左：画面压暗": ("Right: washed out · Left: darker", "右：白っぽく霞む　左：暗くなる"),
        "管的是中间亮度的灰、浅色区域。往右拉整体泛白显得闷；往左拉整体偏暗。0 = 原样。":
            ("Controls mid-level grays and light tones. Right makes it washed out and dull; left makes it darker. 0 = unchanged.",
             "中間の明るさの灰色や淡い色を調整。右で白っぽく霞み、左で暗くなります。0＝変更なし。"),
        "冷暖（色温）": ("Warm / cool (temperature)", "暖かさ・冷たさ（色温）"),
        "白底发红发粉？往左（偏冷）　发黄？往右（偏暖）": ("Whites pinkish? Left (cool) · Yellowish? Right (warm)", "白が赤っぽい→左（寒色）　黄色っぽい→右（暖色）"),
        "把整块屏幕的颜色往冷（蓝）或暖（黄）推。觉得白底偏红、偏粉就往左拉；觉得发黄就往右拉。0 = 原样。":
            ("Shifts the whole screen cooler (blue) or warmer (yellow). Pinkish whites: go left; yellowish: go right. 0 = unchanged.",
             "画面全体を寒色（青）または暖色（黄）に寄せます。赤っぽい白は左、黄色っぽい白は右。0＝変更なし。"),
        "加蓝（去白底泛红）": ("Add blue (fix pinkish whites)", "青を追加（白の赤み対策）"),
        "往右：加的蓝色更多，中和白底发红/发粉": ("Right: more blue to cancel reddish/pinkish whites", "右：青を増やし白の赤み・ピンクを打ち消す"),
        "单独调蓝色。白底看着发红、发粉，就往右拉一点；拉太多会发蓝发冷。建议先用「冷暖」定大方向，再用这个精修。":
            ("Adjusts blue only. If whites look reddish or pinkish, nudge right; too far turns bluish and cold. Set direction with Warm/cool first, then fine-tune here.",
             "青だけを個別に調整。白が赤・ピンクっぽいときは右へ。上げすぎると青く冷たくなります。まず「暖かさ・冷たさ」で方向を決め、ここで微調整。"),
        "鲜艳度（饱和度）": ("Vividness (saturation)", "鮮やかさ（彩度）"),
        "往左：颜色更素更淡　往右：更艳": ("Left: plainer, fainter · Right: more vivid", "左：落ち着いた淡い色　右：鮮やか"),
        "1.0 = 原样。往左拉颜色变淡，“素”一点眼睛没那么累；往右更鲜艳，但也更容易刺眼。":
            ("1.0 = unchanged. Left makes colors plainer and easier on the eyes; right is more vivid but harsher.",
             "1.0＝変更なし。左で色が淡くなり目が疲れにくく、右で鮮やかですが眩しくなります。"),
        "暗部提亮": ("Lift shadows", "暗部を持ち上げる"),
        "往右：黑色变亮发灰　一般保持 0 不动": ("Right: blacks turn lighter/gray · usually keep 0", "右：黒が明るく灰色に　通常は0のまま"),
        "把暗部和黑色提亮，等于加一层灰光。除非觉得暗处细节看不清，否则不要动。":
            ("Lifts shadows and blacks, like adding a gray glow. Leave it alone unless dark details are hard to see.",
             "暗部と黒を持ち上げ、灰色の膜をかけたようになります。暗部が見えにくい場合以外は触らないでください。"),

        // 亮度页
        "屏幕亮度": ("Screen brightness", "画面の明るさ"),
        "和 F1/F2 同一条通道": ("Same channel as F1/F2", "F1/F2 と同じ経路"),
        "屏幕亮度（硬件背光）": ("Brightness (hardware backlight)", "明るさ（ハードウェア）"),
        "和按 F1/F2 调的是同一档，最常用": ("Same control as F1/F2; most used", "F1/F2 と同じ調整。最も使います"),
        "再暗一点（软件压暗）": ("Dim further (software)", "もう少し暗く（ソフト）"),
        "硬件已调到最低还是嫌亮，再用这个往下压（会略损失对比度）":
            ("If hardware is at minimum and still too bright, dim here (slight contrast loss)",
             "ハードウェアが最小でも眩しいときここで暗く（コントラストはやや低下）"),
        "恢复": ("Restore", "リセット"),
        "底层开关保持不动": ("Keeps the four switches", "下層スイッチは維持"),
        "已恢复出厂观感": ("Restored factory look", "工場出荷の見た目に戻しました"),
        "恢复默认（出厂观感）": ("Restore defaults (factory look)", "初期値に戻す（工場出荷の見た目）"),
        "实际亮度 = 硬件背光 × 软件压暗。正常情况下只调硬件背光即可。":
            ("Actual brightness = hardware × software dim. Normally just adjust hardware.", "実際の明るさ＝ハードウェア×ソフト。通常はハードウェアのみでOK。"),

        // 底部 / 版本说明
        "版本说明": ("Release notes", "バージョン情報"),
        "退出": ("Quit", "終了"),
        "开机自动恢复": ("Auto-restore at login", "ログイン時に自動復元"),
        "关闭": ("Close", "閉じる"),
        "配置文件位置：~/Library/Application Support/EyeComfort/":
            ("Config: ~/Library/Application Support/EyeComfort/", "設定ファイル：~/Library/Application Support/EyeComfort/"),

        // 版本说明正文
        "新增语言切换（中文 / English / 日本語）：面板右上角选择，立即生效并记住你的选择。":
            ("Language switch added (中文 / English / 日本語): pick it at the top right; applies immediately and is remembered.",
             "言語切替を追加（中文 / English / 日本語）：右上で選択、即時反映され次回も保持されます。"),
        "界面、四个开关的说明、色调参数说明、版本说明全部提供英文与日文翻译。":
            ("The interface, switch descriptions, tone parameter tips and release notes are all translated into English and Japanese.",
             "UI、4つのスイッチ説明、色調パラメータの説明、バージョン情報を英語・日本語に翻訳しました。"),
        "修复：退出 BetterDisplay 后屏幕仍残留它写入的色彩曲线（白色发亮/发灰）——现在 EyeComfort 在启动、退出、每 20 秒巡检时，只要「手动调色调」是关着的，就自动把屏幕色彩还原成原样。":
            ("Fix: after quitting BetterDisplay, its color curve could remain on screen. EyeComfort now restores the original color table on launch, on quit, and during its 20-second check whenever Manual tone is off.",
             "修正：BetterDisplay 終了後に画面へ色カーブが残ることがありました。手動色調がオフのとき、起動時・終了時・20秒ごとの監視で元の色に戻すようにしました。"),
        "实测：人为写入一条残留曲线后启动 EyeComfort，屏幕自动恢复原样；四个开关全部关闭（GPU 抖动 / 亮度补偿 / 色温补偿 / 屏幕均匀性）。":
            ("Tested: after writing a leftover curve and launching EyeComfort, the screen returned to normal automatically; all four switches off (GPU dithering / brightness compensation / color temperature compensation / uniformity).",
             "検証：残留カーブを書き込んでから EyeComfort を起動すると自動で元に戻ることを確認。4つのスイッチはすべてオフ（GPU ディザリング／輝度補償／色温補償／均一性補正）。"),
        "四个开关改为「自己动手打开」：默认全部未处理（系统原样）；右侧开关打开 = 关掉该项原厂处理，如「关闭 GPU 抖动」「关闭亮度补偿」「关闭色温补偿」「关闭屏幕均匀性」。":
            ("The four switches are now manual: all off by default (system default). Flipping a switch on turns off that built-in feature, e.g. Turn off GPU dithering, Turn off brightness compensation.",
             "4つのスイッチを「自分でオンにする」方式に変更：初期値はすべて未処理（システム標準）。右のスイッチをオンにするとその標準機能をオフにします。"),
        "每项开关下方直接显示当前结果（已关闭 ✓ 护眼已生效 / 系统原样还开着）；底部显示「已关 X/4 项」，四项全关后显示达标提示。":
            ("Each switch shows its result right below (off ✓ active / system default still on); the bottom shows off X/4, with a done message when all four are off.",
             "各スイッチの下に現在の状態を表示（オフ ✓ 有効／システム標準のまま）。下部に「オフ X/4」を表示し、4つすべてオフで完了メッセージが出ます。"),
        "开关可来回切：关掉开关即恢复该系统原厂开着，界面和屏幕始终一致，不会偷偷背着你改。":
            ("Switches are reversible: turning one off restores the factory behavior, so the UI and screen always match.",
             "スイッチは何度でも切替可能：オフに戻すと工場出荷の状態に戻り、表示と画面が常に一致します。"),
        "保留 v1.1 的白色柔化修复（不再一片灰白）和「回到中性」安全阀；用户已有配置自动保留，屏幕状态不变。":
            ("Keeps the v1.1 white-softness fix (no more gray wash) and the Reset to neutral safety net; existing settings are preserved.",
             "v1.1 の白の柔らかさ修正（灰色一色にならない）と「ニュートラルに戻す」安全弁を維持。既存の設定はそのまま保持されます。"),
        "修复「点手动调色调后整屏一片灰白」：白色柔化（高光）的算法按 BetterDisplay 实测曲线重写，现在 0.596 只是轻轻柔化（纯白 255→253），不再把白色压成中灰。":
            ("Fixed the gray-wash when enabling Manual tone: the highlight algorithm now follows the curve measured from BetterDisplay; 0.596 only softens slightly (white 255→253) instead of turning white into mid-gray.",
             "「手動色調をオンにすると画面が灰色一色」を修正：ハイライト処理を BetterDisplay の実測カーブに合わせ、0.596 はわずかに柔らかくするだけ（白 255→253）になりました。"),
        "新增「调色安全阀」：打开手动色调后出现「回到中性（不改亮度）」按钮，色彩参数拖乱时一键清零恢复，不用逐个拖回。":
            ("Added Tone safety net: with Manual tone on, Reset to neutral (keeps brightness) clears all color values in one click.",
             "「色調の安全弁」を追加：手動色調オン時に「ニュートラルに戻す（明るさは維持）」ボタンが現れ、色の値を一括リセットできます。"),
        "色调页会检测 BetterDisplay 是否在运行：在运行时橙色提醒「两边会互相覆盖，要调色请先退出 BetterDisplay」。":
            ("The Tone tab detects if BetterDisplay is running and warns in orange that both will overwrite each other; quit BetterDisplay first.",
             "色調タブは BetterDisplay の動作を検出し、同時使用で上書きし合うことをオレンジ色で警告します。先に BetterDisplay を終了してください。"),
        "退出 BetterDisplay 后也能用本应用的色调滑块调回来（白色柔化可一路调回 1.00 = 不处理）。":
            ("After quitting BetterDisplay, this app's tone sliders work on their own (White softness can be moved back to 1.00 = off).",
             "BetterDisplay 終了後もこのアプリのスライダーで調整可能（白の柔らかさは 1.00＝処理なし まで戻せます）。"),
        "修复自定义档位重启后丢失的问题。":
            ("Fixed custom presets being lost after relaunch.", "再起動後にカスタムプリセットが消える問題を修正。"),
        "新增默认亮度 +2 格（0.525 = 0.40 + 2×0.0625）与自动化自检（无 BetterDisplay / Stillcolor 环境下四个开关、亮度、色调均可保持）。":
            ("Default brightness raised by 2 steps (0.525) and automated self-checks added (four switches, brightness and tone all hold without BetterDisplay / Stillcolor).",
             "既定の明るさを2段階上げ（0.525）、自動チェックを追加（BetterDisplay／Stillcolor なしでも4スイッチ・明るさ・色調が保持されます）。"),
        "首个版本：菜单栏常驻（绿色太阳图标）、四页签界面（档位 / 特性 / 色调 / 亮度）。":
            ("First release: menu bar app (green sun icon) with four tabs (Presets / Features / Tone / Brightness).",
             "初回リリース：メニューバー常駐（緑の太陽アイコン）、4タブ構成（プリセット／機能／色調／明るさ）。"),
        "四个底层开关（GPU 抖动 / 亮度补偿 / 色温补偿 / 屏幕均匀性）：默认全部关闭，每个开关下方直接显示「当前已关闭 ✓ 护眼推荐」。":
            ("Four low-level switches (GPU dithering / brightness compensation / color temperature compensation / uniformity): all off by default, each showing its current state underneath.",
             "4つの下層スイッチ（GPU ディザリング／輝度補償／色温補償／均一性補正）：初期値はすべてオフ、各スイッチの下に現在の状態を表示。"),
        "硬件亮度（和 F1/F2 同一条通道）、软件再压暗。":
            ("Hardware brightness (same channel as F1/F2) and software dimming.", "ハードウェア輝度（F1/F2 と同じ経路）とソフトウェア調光。"),
        "绿色磨砂玻璃界面、绿色系图标。":
            ("Green frosted-glass interface and green-toned icons.", "緑のすりガラス調 UI と緑系アイコン。"),
    ]
}
