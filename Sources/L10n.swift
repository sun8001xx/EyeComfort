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
        "鲜艳度（随时生效）": ("Vividness (always on)", "鮮やかさ（常時有効）"),
        "真去色 / 加艳，不改变明暗": ("True desaturation / boost, brightness unchanged", "本当の彩度調整（明るさはそのまま）"),
        "往左：颜色更素（0 = 全黑白）　往右：更艳（1.0 = 原样）": ("Left: calmer, down to true black & white at 0 · Right: more vivid (1.0 = original)", "左：落ち着いた色（0 で完全な白黒）　右：より鮮やか（1.0 で元のまま）"),
        "真的增减颜色浓淡：往左越素、0 就是整屏黑白；往右更艳。1.0 = 原样，不改变明暗，所以不会泛白。":
            ("Truly adds or removes color: slide left for calmer tones — 0 makes the whole screen black & white; right for more vivid. 1.0 = unchanged; brightness stays the same, so it never washes out.",
             "色の濃さを本当に増減します：左で落ち着き、0 で画面全体が白黒。右でより鮮やか。1.0＝変更なし。明るさは変えないので白っぽくなりません。"),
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

        "联系作者": ("Contact the author", "作者に連絡"),
        "作者": ("Author", "作者"),
        "邮箱": ("Email", "メール"),
        "点一下给作者发邮件": ("Click to email the author", "クリックで作者にメール"),
        "版本说明里新增「联系作者」与作者信息：作者 Allen，邮箱 MM70000@qq.com（点邮箱即可直接发信）。":
            ("Added Contact the author and author info to Release notes: Allen, MM70000@qq.com (click the address to send an email).",
             "バージョン情報に「作者に連絡」と作者情報を追加：作者 Allen、メール MM70000@qq.com（アドレスをクリックでメール作成）。"),
        "修复其他小问题，继续打磨使用体验。":
            ("Fixed a few small issues and continued polishing the experience.",
             "その他の小さな問題を修正し、使い勝手をさらに磨きました。"),
        "发现新版本 %@（当前 %@）": ("New version %@ available (current %@)", "新しいバージョン %@ があります（現在 %@）"),
        "这次更新了什么": ("What's new", "今回の更新内容"),
        "正在下载安装包… %d%%": ("Downloading installer… %d%%", "インストーラをダウンロード中… %d%%"),
        "已下载并打开：%@": ("Downloaded and opened: %@", "ダウンロードして開きました：%@"),
        "把打开的窗口里的 EyeComfort 拖进「应用程序」，选择「替换」即可完成升级。": ("Drag EyeComfort from the opened window into Applications and choose Replace to finish upgrading.", "開いたウィンドウの EyeComfort を「アプリケーション」へドラッグし「置き換える」を選ぶと完了します。"),
        "下载失败：%@。可点「去 GitHub 下载」手动下载。": ("Download failed: %@. You can click Open on GitHub to download manually.", "ダウンロード失敗：%@。「Open on GitHub」から手動でダウンロードできます。"),
        "下载并升级": ("Download & upgrade", "ダウンロードして更新"),
        "去 GitHub 下载": ("Open on GitHub", "Open on GitHub"),
        "点「下载并升级」会把安装包存到「下载」文件夹并自动打开，拖进「应用程序」替换旧版即可。不会改动已安装的文件，也不需要管理员密码。": ("Download & upgrade saves the installer to your Downloads folder and opens it — drag EyeComfort into Applications and choose Replace. It never touches the installed copy and needs no admin password.", "「ダウンロードして更新」はインストーラを「ダウンロード」フォルダに保存して開きます。EyeComfort を「アプリケーション」へドラッグして「置き換える」を選ぶだけ。インストール済みのファイルは変更せず、管理者パスワードも不要です。"),
        "正在检查更新…": ("Checking for updates…", "更新を確認中…"),
        "已是最新版本（%@）": ("You're up to date (%@)", "最新バージョンです（%@）"),
        "再查一次": ("Check again", "再確認"),
        "检查更新失败（网络可能不通），不影响其他功能，可稍后再试。": ("Couldn't check for updates (network may be blocked). Everything else still works — try again later.", "更新の確認に失敗しました（ネットワークに接続できない可能性があります）。他の機能はそのまま使えます。後でもう一度お試しください。"),
        "重试": ("Retry", "再試行"),
        "检查更新": ("Check for updates", "更新を確認"),
        "有新版本可用，点开查看": ("A new version is available — click to view", "新しいバージョンがあります。クリックで表示"),
        "新增「检查更新」：打开面板时后台自动去 GitHub 看一眼有没有新版（不登录、不上传任何本机信息）；有新版时底栏「版本说明」会变绿加粗带绿点，已是最新版就保持灰色。":
            ("Added Check for updates: the app quietly asks GitHub once in the background when the panel opens (no sign-in, no local data uploaded). When there is a new version, Release notes in the footer turns green, bold and gets a dot; when you're up to date it stays gray.",
             "「更新を確認」を追加：パネルを開くとバックグラウンドで GitHub に最新版を問い合わせます（ログイン不要、端末情報は送信しません）。新しい版があると下部の「バージョン情報」が緑色の太字＋緑の点になり、最新なら灰色のままです。"),
        "版本说明页顶部新增更新提示条：有新版时直接显示新版本号与这次更新了什么，可一键把安装包下载到「下载」文件夹并打开，拖进「应用程序」即完成升级（不改动已装文件，不需要管理员密码）。":
            ("Release notes now has an update banner at the top: when a new version exists it shows the version number and what's new, and offers one-click download of the installer into Downloads and opens it — drag into Applications to finish. It never touches the installed copy and needs no admin password.",
             "「バージョン情報」の上部に更新バナーを追加：新しい版があるとバージョン番号と更新内容を表示し、ワンクリックでインストーラを「ダウンロード」フォルダに保存して開けます。「アプリケーション」へドラッグすれば完了（既存ファイルは変更せず、管理者パスワード不要）。"),
        "没有新版或网络不通时不打扰：显示「已是最新版本」，网络失败仅提示可稍后再试，不影响其他功能。":
            ("No nagging when up to date or offline: it simply shows \"You're up to date\", and a network failure only says to try later — everything else keeps working.",
             "最新版のときやオフラインのときは邪魔をしません。「最新バージョンです」と表示し、通信失敗時も後で再試行するよう案内するだけで、他の機能には影響しません。"),
        // 底部 / 版本说明
        "版本说明": ("Release notes", "バージョン情報"),
        "退出": ("Quit", "終了"),
        "开机自动恢复": ("Auto-restore at login", "ログイン時に自動復元"),
        "关闭": ("Close", "閉じる"),
        "配置文件位置：~/Library/Application Support/EyeComfort/":
            ("Config: ~/Library/Application Support/EyeComfort/", "設定ファイル：~/Library/Application Support/EyeComfort/"),

        // 护眼页 / 新增
        "护眼加强": ("Eye care+", "アイケア+"),
        "PWM 频闪保护": ("PWM flicker guard", "PWM フリッカー対策"),
        "低亮度时不让背光降太低": ("Keep the backlight from dropping too low", "低輝度でもバックライトを下げすぎない"),
        "最低硬件亮度（PWM 下限）": ("Hardware brightness floor (PWM)", "最小ハードウェア輝度（PWM 下限）"),
        "关": ("Off", "オフ"),
        "硬件背光不低于这个值；再暗就用软件调暗补足，避免低亮度频闪": ("Hardware backlight stays at or above this level; below it, software dimming takes over to avoid low-brightness flicker", "ハードウェア輝度はこの値を下回りません。それより暗くする分はソフトウェア調光で補い、低輝度のちらつきを防ぎます"),
        "现在硬件背光 %@，软件调暗 %@": ("Now: hardware %@, software dim %@", "現在：ハードウェア %@、ソフトウェア調光 %@"),
        "阅读模式": ("Reading modes", "リーディングモード"),
        "想更安静地看长文时用": ("For calmer long-form reading", "長文を落ち着いて読むときに"),
        "黑白阅读（真去色）· 实验": ("Black & white reading (true desaturation) · experimental", "白黒リーディング（本当のグレースケール）· 実験的"),
        "⚠️ 还不稳定：可能过一会儿自动恢复彩色，重新打开开关即可；长文阅读更不刺眼": ("⚠️ Still unstable: it may switch back to colour after a while — just flip the switch on again. Gentler for long reads.", "⚠️ まだ不安定：しばらくするとカラーに戻ることがあります。その場合はスイッチを入れ直してください。長文でも目に優しい"),
        "把屏幕真正变成黑白（合成器滤镜去色，不是把画面压灰）。适合看长文、写稿；也可以在「色调」页把鲜艳度拉到最左达到同样效果。⚠️ 这个功能还在优化中：屏幕休眠、锁屏或系统切换界面后，有可能自动恢复成彩色，需要再点一下开关。":
            ("Truly turns the screen black & white (compositor desaturation, not a gray wash). Good for long documents and writing; dragging Vividness all the way left in the Tone tab does the same. ⚠️ This feature is still being improved: after display sleep, locking the screen or switching system spaces it may switch back to colour — flip the switch on again.",
             "画面を本当に白黒にします（合成レイヤーによる彩度ゼロ。灰色に薄めるのではありません）。長文や執筆向け。「色調」タブで鮮やかさを一番左にしても同じです。⚠️ この機能はまだ調整中です：画面スリープ、ロック、システムの画面切替後にカラーへ戻ることがあります。その場合はスイッチを入れ直してください。"),
        "低色阶（减少色阶）": ("Low color levels (reduce levels)", "低階調（階調を減らす）"),
        "阶": (" levels", " 階"),
        "色阶越少画面越“素”；0 = 关闭": ("Fewer levels = plainer look; 0 = off", "階調が少ないほど控えめな見た目に。0＝オフ"),
        "定时护眼": ("Scheduled eye care", "スケジュール アイケア"),
        "到点自动变暖 + 变暗": ("Auto warm + dim at set times", "時間になったら自動で暖かく＋暗く"),
        "夜间自动变暖变暗": ("Auto warm & dim at night", "夜間は自動で暖かく・暗く"),
        "到了设定时间自动切到夜间观感，白天自动恢复": ("Switches to the night look at the set time and restores in the daytime", "設定時刻に夜間の見た目へ自動切替、昼間は元に戻ります"),
        "晚上自动把色温调暖、亮度按比例压低；白天恢复成你原来的设置。": ("At night it warms the color temperature and scales brightness down; in daytime your original settings come back.", "夜は色温を暖かくし、明るさを割合で下げます。昼間は元の設定に戻ります。"),
        "开始": ("Start", "開始"),
        "结束": ("End", "終了"),
        "夜间亮度比例": ("Night brightness ratio", "夜間の明るさ比率"),
        "夜间时屏幕亮度 = 当前亮度 × 这个比例": ("Night brightness = current brightness × this ratio", "夜間の明るさ＝現在の明るさ×この比率"),
        "夜间变暖幅度": ("Night warming amount", "夜間の暖色量"),
        "夜间在现有色温上再加这么多暖度": ("Adds this much warmth on top of the current temperature at night", "夜間、現在の色温にこのぶん暖かさを追加します"),
        "用眼休息提醒": ("Eye-break reminder", "目の休憩リマインダー"),
        "每看一段时间提醒你抬头": ("Reminds you to look up after a while", "しばらく見たら顔を上げるよう促します"),
        "定期提醒休息": ("Break reminder", "休憩リマインダー"),
        "每过一段时间发一条系统通知；从打开起算": ("Sends a system notification every set interval; counted from when you turn it on", "設定間隔でシステム通知を送ります。オンにした時点から計測"),
        "每隔设定分钟数提醒你抬头看远处、眨眨眼（20-20-20 法则）。": ("Every N minutes reminds you to look far away and blink (20-20-20 rule).", "設定した分数ごとに、遠くを見てまばたきするよう促します（20-20-20 ルール）。"),
        "提醒间隔（分钟）": ("Interval (minutes)", "間隔（分）"),
        "分钟": (" min", " 分"),
        "一般 20 分钟比较合适": ("20 minutes is a common choice", "20 分が一般的です"),
        "护眼的几个常见问题里，PWM 频闪、时间抖动和硬件亮度锁在一起：把「最低硬件亮度（PWM 下限）」设成 30%～40%，再想往暗里调就交给「软件压暗」去压画面像素。": ("Among common eye-care issues, PWM flicker, temporal dithering and hardware brightness are linked: set Minimum hardware brightness (PWM floor) to 30–40%, and dim further with software dimming instead.", "目の疲れの原因として PWM フリッカー・時間ディザリング・ハードウェア輝度は結びついています。「最小ハードウェア輝度（PWM 下限）」を 30〜40% にし、それ以上暗くしたいときは「ソフトウェア調光」で画素を暗くします。"),
        "向右提高：背光保底越足、越不容易频闪，暗度靠软件压\n向左降低：背光可以降得更低、省电；低亮度时频闪风险回升":
            ("Slide right: higher backlight floor — safer from flicker; dimness is handled in software.\nSlide left: backlight can go lower and save power, but flicker risk returns at low brightness.",
             "右へ：バックライトの下限が上がるほどフリッカーが出にくくなり、暗さはソフトウェアで補います。\n左へ：バックライトをより低くでき省電力ですが、低輝度でフリッカーのリスクが戻ります。"),
        "向右：色阶越少、画面越素、越不刺眼\n向左：色阶越多、过渡越细腻；到 0 = 关闭":
            ("Slide right: fewer levels, plainer and gentler picture.\nSlide left: more levels, smoother gradients; 0 = off.",
             "右へ：階調が少ないほど画面が素朴で目に優しくなります。\n左へ：階調が増えてグラデーションが滑らかに。0 でオフ。"),
        "向右：夜间更亮、看得清\n向左：夜间更暗、更不刺眼（亮度 = 当前亮度 × 这个比例）":
            ("Slide right: brighter at night, easier to see.\nSlide left: dimmer at night, gentler on the eyes (brightness = current × this ratio).",
             "右へ：夜間が明るく見やすくなります。\n左へ：夜間が暗く、目に優しくなります（明るさ＝現在の明るさ×この比率）。"),
        "向右：夜间更暖更黄、蓝光更少\n向左：夜间更接近白天的颜色":
            ("Slide right: warmer and yellower at night, less blue light.\nSlide left: closer to daytime colours at night.",
             "右へ：夜間がより暖かく黄色っぽくなり、ブルーライトが減ります。\n左へ：夜間も昼に近い色になります。"),
        "向右：间隔更长、提醒更少\n向左：提醒更频繁（一般 20 分钟比较合适）":
            ("Slide right: longer interval, fewer reminders.\nSlide left: more frequent reminders (20 minutes is a common choice).",
             "右へ：間隔が長く、通知が減ります。\n左へ：通知が増えます（20 分が一般的です）。"),
        "只压画面亮度、不降硬件背光：低亮度想避开 PWM 频闪时最有用": ("Dims the image only without lowering the backlight — best when avoiding PWM flicker at low brightness", "ハードウェア輝度を下げずに画面だけ暗くします。低輝度の PWM フリッカーを避けたいときに有効"),
        "实际观感 = 硬件背光 × 软件调暗。软件调暗改的是画面像素，适合不想再压硬件背光的时候用。": ("Perceived brightness = hardware × software dim. Software dim changes pixels only — use it when you don't want to push the backlight lower.", "体感の明るさ＝ハードウェア輝度×ソフトウェア調光。ソフトウェア調光は画素だけを変えるので、バックライトを下げたくないときに。"),
        "休息一下眼睛": ("Take a quick eye break", "目を少し休めましょう"),
        "看了一会儿屏幕了，抬头看看远处、眨眨眼，休息 20 秒。": ("You've been looking at the screen for a while — look far away, blink, take 20 seconds.", "しばらく画面を見ています。遠くを見てまばたきし、20 秒休みましょう。"),
        "硬件不支持提示：这台 Mac 没有可调的底层显示开关（当前只在 Apple 芯片 Mac 上可用）。其余功能照常使用。": ("This Mac doesn't expose these low-level display switches (currently only available on Apple-silicon Macs). Everything else still works.", "この Mac では下層の表示スイッチを変更できません（現在 Apple シリコン搭載 Mac のみ対応）。その他の機能はそのまま使えます。"),
        "护眼页把 BetterDisplay 里最常用的护眼项做成友好入口：避开低亮度 PWM 频闪、灰度/低色阶阅读、夜间定时变暖、用眼休息提醒。": ("The Eye care tab turns the most-used BetterDisplay eye-care items into friendly controls: avoid low-brightness PWM flicker, grayscale/low-level reading, scheduled night warming, eye-break reminders.", "アイケアタブは BetterDisplay の定番アイケア機能を使いやすくまとめました：低輝度 PWM フリッカーの回避、グレースケール／低階調表示、夜間の自動暖色・減光、目の休憩リマインダー。"),
        "最低硬件亮度（PWM 下限）：硬件背光不低于设定值，再往暗里调就自动改用软件调暗；实测设 40% 后硬件背光停在 40%，画面仍能继续变暗。": ("Minimum hardware brightness (PWM floor): hardware stays at or above the set value; dimming further switches to software dimming. Tested: at 40% the hardware stops at 40% while the image keeps getting darker.", "最小ハードウェア輝度（PWM 下限）：ハードウェア輝度は設定値を下回らず、それ以上暗くするときは自動でソフトウェア調光に切替。実測：40% に設定するとハードウェアは 40% で止まり、画面はさらに暗くできます。"),

        "新增「护眼加强」页签：把 BetterDisplay 里最常用的护眼项做成友好入口（PWM 最低硬件亮度下限、真·软件调暗可到全黑、灰度/低色阶阅读、定时夜间变暖变暗、用眼休息提醒）。":
            ("Added the Eye care+ tab: BetterDisplay's most-used eye-care items as friendly controls (PWM hardware brightness floor, true software dimming down to black, grayscale/low-level reading, scheduled night warming, eye-break reminders).",
             "「アイケア+」タブを追加：BetterDisplay の定番アイケア機能を使いやすくまとめました（PWM ハードウェア輝度の下限、全黒までの本格ソフトウェア調光、グレースケール／低階調表示、夜間の予定切替、目の休憩リマインダー）。"),
        "「再暗一点（软件压暗）」改成真的软件调暗：只压画面像素、不再降硬件背光；可一路压到全黑。":
            ("Dim further (software) is now real software dimming: it dims pixels only without lowering the backlight, and can go all the way to black.",
             "「もう少し暗く（ソフトウェア調光）」を本格的なソフトウェア調光に変更：ハードウェア輝度を下げず画素だけを暗くし、全黒まで下げられます。"),
        "新增「护眼加强」：PWM 频闪保护（最低硬件亮度 + 软件补压）、灰度/低色阶阅读、定时护眼（夜间自动变暖变暗）、用眼休息提醒（20-20-20）。":
            ("Added Eye care+: PWM flicker guard (minimum hardware brightness + software dimming), grayscale / low color levels, scheduled night warming and dimming, eye-break reminders (20-20-20).",
             "「アイケア+」を追加：PWM 対策（最小ハードウェア輝度＋ソフトウェア補完）、グレースケール／低階調表示、夜間自動暖色・減光、目の休憩リマインダー（20-20-20）。"),
        "兼容性说明：界面与亮度/色调/护眼功能支持 macOS 12 及以上（Intel 与 Apple 芯片通用）；四个底层显示开关仅在 Apple 芯片 Mac 内置屏上可用，Intel 机型会给出提示、其余功能照常。":
            ("Compatibility: the UI, brightness, tone and eye-care features work on macOS 12 and later (Intel and Apple silicon). The four low-level display switches are only available on Apple-silicon built-in displays; on Intel Macs the app tells you so and everything else still works.",
             "対応環境：UI・明るさ・色調・アイケア機能は macOS 12 以降（Intel と Apple シリコン両対応）。4つの下層表示スイッチは Apple シリコン内蔵ディスプレイのみで有効で、Intel 機ではその旨を表示し、その他の機能はそのまま使えます。"),
        "「黑白阅读」改为合成器滤镜真去色：整屏真的变黑白（鲜艳度拉到 0 也是同一条通道，真去色、不再泛白）。⚠️ 说明：这个功能目前还是实验性的——屏幕休眠、锁屏或系统切换界面后，有可能自动恢复成彩色，再点一下开关即可（我们仍在继续优化）。":
            ("Black & white reading now desaturates through the compositor filter, so the whole screen really turns black & white (Vividness at 0 uses the same path — true desaturation, no gray wash). ⚠️ Note: this feature is still experimental — after display sleep, locking the screen or switching spaces it may switch back to colour. Flip the switch on again; we are still improving it.",
             "「白黒リーディング」をコンポジタフィルターによる本物の無彩色化に変更：画面全体が本当に白黒になります（鮮やかさ 0 も同じ経路で、灰色に薄めるのではなく本当に無彩色化します）。⚠️ この機能はまだ実験的です：画面スリープ、ロック、画面切替後にカラーへ戻ることがあります。その場合はスイッチを入れ直してください（引き続き改善中です）。"),
        "修复「鲜艳度（饱和度）」只是泛白的问题：旧公式把白色也往下压，看起来发灰。现在真的增减颜色浓淡：0 = 全黑白，1.0 = 原样，越大越艳，不改变明暗。":
            ("Fixed Vividness (saturation) only washing the picture out: the old formula pulled white down too, so it looked gray. It now really scales colour: 0 = full black & white, 1.0 = original, higher = more vivid, with brightness unchanged.",
             "「鮮やかさ（彩度）」が白っぽくなるだけだった問題を修正：以前の式は白も下げるため灰色に見えました。今は色の濃さを本当に増減します：0＝完全な白黒、1.0＝元のまま、大きいほど鮮やか。明るさは変わりません。"),
        "鲜艳度滑块挪到「色调」页顶部单独一张卡片，不打开「手动调色调」开关也随时生效。":
            ("The Vividness slider moved to its own card at the top of the Tone tab and works any time, even with Manual tone switched off.",
             "「鮮やかさ」スライダーを「色調」タブ上部の独立カードに移し、「手動色調」スイッチを入れなくてもいつでも効くようにしました。"),
        "黑白阅读 / 鲜艳度在屏幕休眠、锁屏再回来后会失效（系统会悄悄撤掉合成器滤镜）：已加唤醒、解锁自动重建，但目前仍不稳定，偶尔仍会恢复彩色——遇到时重新点一下开关即可。":
            ("Black & white / Vividness could stop working after display sleep or locking the screen (macOS silently drops the compositor filter). Automatic rebuild on wake/unlock was added, but it is still not fully stable and may occasionally go back to colour — flip the switch on again if that happens.",
             "白黒リーディング／鮮やかさが画面スリープやロック後に効かなくなる問題（macOS がコンポジタフィルターを黙って外す）に対し、スリープ解除・ロック解除時の自動再構築を追加しましたが、まだ完全には安定しておらず、まれにカラーに戻ることがあります。その場合はスイッチを入れ直してください。"),
        "护眼加强页所有滑块（PWM 下限 / 低色阶 / 夜间亮度 / 夜间变暖 / 提醒间隔）补上「向左 / 向右」各有什么用的说明（中 / 英 / 日三语）。":
            ("Every slider on the Eye care+ tab (PWM floor / low colour levels / night brightness / night warmth / reminder interval) now explains what sliding left and right does (in Chinese, English and Japanese).",
             "アイケア+タブの全スライダー（PWM 下限／低階調／夜間の明るさ／夜間の暖色量／リマインダー間隔）に「左／右へ動かすとどうなるか」の説明を追加しました（中・英・日の3言語）。"),
        "修复上一版启动即闪退的问题（翻译表里同一条文案写了两遍，切到非中文语言时一查表就崩）。":
            ("Fixed the crash on launch in the previous release (one string appeared twice in the translation table, so switching to a non-Chinese language crashed immediately).",
             "前回リリースで起動直後にクラッシュする問題を修正（翻訳表に同じ文言が2回入っており、中国語以外に切り替えると直後に落ちていました）。"),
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
