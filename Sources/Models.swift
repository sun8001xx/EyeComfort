import Foundation

/// 一套可保存的显示参数（全部是运行时设置，重启后由 Watcher / 自启重套）。
struct EyeSettings: Codable, Equatable {
    // ---- 底层开关（true = 已处理 = 关掉该原厂特性；默认全 false = 系统原样，用户自己逐个打开）----
    var offDither: Bool = false          // true → enableDither = false（关闭 GPU 抖动）
    var offBrightnessComp: Bool = false  // true → IOMFBBrightnessCompensationEnable = false
    var offTempComp: Bool = false        // true → IOMFBTemperatureCompensationEnable = false
    var offUniformity: Bool = false      // true → uniformity2D = false

    // ---- 亮度 ----
    var hardwareBrightness: Double = 0.525  // 0...1（硬件背光，和 F1/F2 同一条通道；= 默认 0.40 再高 2 格 × 0.0625）
    var softwareDim: Double = 1.0           // 0...1（软件再压暗，1=不压）

    /// 是否启用自建色调查找表。默认 false：完全不碰屏幕色彩表（交给 BetterDisplay/系统），只做开关+亮度。
    var toneEngineOn: Bool = false

    // ---- 色调（软件层，自建 3 通道查找表）----
    var contrast: Double = 0.0        // -0.9...0.9 负值压白、抬高黑（灰）
    var gamma: Double = 0.0           // -0.8...0.8 正=泛白，负=压中间调
    var filterHighlight: Double = 0.596 // 0...1 只压最亮白，1=不压
    var temperature: Double = -0.065  // -0.5...0.5 正=暖，负=冷
    var bGamma: Double = 0.05         // -0.8...0.8 蓝通道，正值加蓝
    var rGamma: Double = 0.0
    var gGamma: Double = 0.0
    var saturation: Double = 0.95     // 0...2  1=正常
    var filterShadow: Double = 0.0    // 0...1  暗部（调高=加灰）

    /// 界面语义版本标记：nil = v1.1 旧配置（四开关默认全关），载入时迁移为「默认未处理，用户自己开」
    var uiSwitchesV2: Bool? = nil

    // ---- 安全基线：色调引擎打开时先能正常看 ----
    // 与 BD 实测实际生效的 0.596/0.95 等不同：旧公式把白端压到中灰导致“一片灰白”。
    // 现在新的高光曲线已对齐 BD（0.596 只柔化 3%），用户原参数保留不动。
    static let toneSafe: EyeSettings = {
        var s = EyeSettings.factory
        s.hardwareBrightness = 0.525
        s.toneEngineOn = true
        s.offDither = true; s.offBrightnessComp = true; s.offTempComp = true; s.offUniformity = true
        return s
    }()

    // ---- 一键恢复默认（出厂观感，不动底层开关）----
    static let factory = EyeSettings(offDither: false, offBrightnessComp: false, offTempComp: false,
                                     offUniformity: false, hardwareBrightness: 0.505, softwareDim: 1.0,
                                     contrast: 0, gamma: 0, filterHighlight: 1.0, temperature: 0,
                                     bGamma: 0, rGamma: 0, gGamma: 0, saturation: 1.0, filterShadow: 0)

    // ---- 实测档位 A（温和）----
    static let presetA = EyeSettings(offDither: true, offBrightnessComp: true, offTempComp: true,
                                     offUniformity: true, hardwareBrightness: 0.45, contrast: -0.08, gamma: 0.02,
                                     filterHighlight: 0.90, temperature: 0.02, saturation: 1.0)

    // ---- 实测档位 O（当前定稿）----
    static let presetO = EyeSettings(offDither: true, offBrightnessComp: true, offTempComp: true,
                                     offUniformity: true, hardwareBrightness: 0.525, contrast: 0.0, gamma: 0.0,
                                     filterHighlight: 0.596, temperature: -0.065, bGamma: 0.05, saturation: 0.95)
}

struct Profile: Codable, Identifiable, Equatable {
    var id: String { name }
    var name: String
    var settings: EyeSettings
}

/// 三档定位说明（给用户看“什么时候该点哪个”）
extension EyeSettings {
    /// 0.0625 = 一格 F2/F1 步长（常见为 16 档，0~1）
    static let brightnessStep = 0.0625
}

enum PresetCatalog {
    static let builtin: [Profile] = [
        Profile(name: "出厂默认", settings: .factory),
        Profile(name: "温和模式", settings: .presetA),
        Profile(name: "标准模式", settings: .presetO),
    ]
}

enum ParamDoc {
    struct Item {
        let title: String
        let tip: String      // 一行白话，常显在名称下方
        let detail: String   // 点 ⓘ 展开的补充说明
    }
    static let switchDocs: [String: Item] = [
        "dither": Item(title: "GPU 抖动（Dither）",
                       tip: "",
                       detail: "系统默认开着。屏幕靠像素快速交替来混出更多灰阶，细看会有点“沙沙”的颗粒感，有的人看久了眼胀、难聚焦。关掉后画面更稳，颜色过渡会略“硬”。"),
        "brightComp": Item(title: "亮度补偿",
                       tip: "",
                       detail: "系统会根据环境光自动改屏幕亮度，白底可能忽亮忽暗、显得刺眼。打开本开关 = 关掉它，之后白色更稳定。"),
        "tempComp": Item(title: "色温补偿",
                       tip: "",
                       detail: "环境光变化时系统会自动改屏幕冷暖，白底会忽黄忽白。打开本开关 = 关掉它，之后屏幕颜色更稳定。"),
        "uniformity": Item(title: "屏幕均匀性",
                       tip: "",
                       detail: "原厂设定会让屏幕边缘、四角亮度略低，看起来有点暗角。打开本开关 = 关掉它，之后整块屏幕亮度更均匀。"),
    ]
    /// 每个开关的「当前状态」一句话：on = 已套用护眼处理（即关掉了该原厂特性）
    static func switchStatus(_ key: String, on: Bool) -> String {
        let name: String
        switch key {
        case "dither": name = "GPU 抖动"
        case "brightComp": name = "亮度补偿"
        case "tempComp": name = "色温补偿"
        case "uniformity": name = "屏幕均匀性"
        default: name = ""
        }
        return on ? L("当前：已关闭%@ ✓ 护眼已生效", L(name))
                  : L("当前：系统原样（%@还开着，打开右边开关可关闭它）", L(name))
    }
    /// 开关行的标题：直接写“关闭 XX”，打开 = 生效
    static func switchTitle(_ key: String) -> String {
        switch key {
        case "dither": return "关闭 GPU 抖动（Dither）"
        case "brightComp": return "关闭亮度补偿"
        case "tempComp": return "关闭色温补偿"
        case "uniformity": return "关闭屏幕均匀性"
        default: return ""
        }
    }
    static let toneDocs: [(key: String, title: String, tip: String, detail: String)] = [
        ("contrast", "对比度",
         "往左：白底变灰不刺眼　往右：更锐更刺",
         "往左（负值）把最刺眼的白压灰一点，眼睛更舒服，但黑色也会一起变灰、像蒙层；往右（正值）更清晰锐利，也更刺眼。0 = 原样。"),
        ("filterHighlight", "白色柔化（高光）",
         "往左：白色更柔不刺眼　最右 = 不处理",
         "只管最亮的白色，不动黑色和暗部。往左拉一点就能明显减轻白底刺眼；拉太狠整个画面会发闷。一般停在 0.6～0.9。"),
        ("gamma", "整体明暗（中间调）",
         "往右：画面泛白变闷　往左：画面压暗",
         "管的是中间亮度的灰、浅色区域。往右拉整体泛白显得闷；往左拉整体偏暗。0 = 原样。"),
        ("temperature", "冷暖（色温）",
         "白底发红发粉？往左（偏冷）　发黄？往右（偏暖）",
         "把整块屏幕的颜色往冷（蓝）或暖（黄）推。觉得白底偏红、偏粉就往左拉；觉得发黄就往右拉。0 = 原样。"),
        ("bGamma", "加蓝（去白底泛红）",
         "往右：加的蓝色更多，中和白底发红/发粉",
         "单独调蓝色。白底看着发红、发粉，就往右拉一点；拉太多会发蓝发冷。建议先用「冷暖」定大方向，再用这个精修。"),
        ("saturation", "鲜艳度（饱和度）",
         "往左：颜色更素更淡　往右：更艳",
         "1.0 = 原样。往左拉颜色变淡，“素”一点眼睛没那么累；往右更鲜艳，但也更容易刺眼。"),
        ("filterShadow", "暗部提亮",
         "往右：黑色变亮发灰　一般保持 0 不动",
         "把暗部和黑色提亮，等于加一层灰光。除非觉得暗处细节看不清，否则不要动。"),
    ]
}
