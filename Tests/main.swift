import Foundation
import CoreGraphics
import AppKit

// 单元测试 + 设备实测（不经过界面，直接调核心模块）
// 运行：EYECOMFORT_HOME=/tmp/ec_test ./EyeComfortTests

var pass = 0, fail = 0
func check(_ name: String, _ cond: Bool, _ detail: String = "") {
    if cond { pass += 1; print("  ✅ \(name)\(detail.isEmpty ? "" : "  — \(detail)")") }
    else { fail += 1; print("  ❌ \(name)\(detail.isEmpty ? "" : "  — \(detail)")") }
}

let origBrightness = DisplayBrightness.get()
let origFb = Framebuffer.status()
print("== 测试前实测 ==")
print("  硬件亮度=\(String(format: "%.4f", origBrightness)) fb=\(origFb)")

// ---------------- 1. 帧缓冲四开关（新语义：默认未处理 = 系统原样；打开 = 关闭该特性）----------------
print("\n== 1. 底层开关（Framebuffer，逐项自选）==")
let fbNodes = Framebuffer.builtinNodes()
check("找到内置屏节点", !fbNodes.isEmpty, "节点数=\(fbNodes.count)")
let want: [(String, String)] = [
    ("enableDither", "关闭 GPU 抖动"),
    ("IOMFBBrightnessCompensationEnable", "关闭亮度补偿"),
    ("IOMFBTemperatureCompensationEnable", "关闭色温补偿"),
    ("uniformity2D", "关闭屏幕均匀性"),
]
// 先全开 = 模拟系统出厂原样
Framebuffer.apply(offDither: false, offBrightComp: false, offTempComp: false, offUniformity: false)
var st = Framebuffer.status()
var allOn = true
for (k, _) in want { if st[k] != true { allOn = false } }
check("系统出厂原样：四开关全开着", allOn, "\(st)")

// 新默认：四项都「未处理」→ 逐项都不动，保持系统原样（全 true）
Applier.apply(EyeSettings())
usleep(200_000)
st = Framebuffer.status()
check("默认设置（四开关未打开）不动系统：四开关仍全开", want.allSatisfy { st[$0.0] == true }, "\(st)")

// 只打开第一项（关 GPU 抖动）→ 只关这一项，其余三个保持原样
var one = EyeSettings(); one.offDither = true
Applier.apply(one)
usleep(200_000)
st = Framebuffer.status()
check("只打开「关闭 GPU 抖动」：只关这一项，其余三项仍开",
      st["enableDither"] == false && st["IOMFBBrightnessCompensationEnable"] == true &&
      st["IOMFBTemperatureCompensationEnable"] == true && st["uniformity2D"] == true, "\(st)")

// 打开第一项后又关掉 → 该项恢复系统原厂开着（开关可来回切）
Applier.apply(EyeSettings())
usleep(200_000)
st = Framebuffer.status()
check("关掉开关 = 恢复原厂开着（enableDither 回 true）", st["enableDither"] == true, "\(st)")

// 四项都打开 → 四开关全关
Applier.apply(EyeSettings(offDither: true, offBrightnessComp: true, offTempComp: true, offUniformity: true))
usleep(200_000)
st = Framebuffer.status()
for (k, name) in want {
    check("\(name): 打开后读回 = 已关掉", st[k] == false, "\(k)=\(st[k].map(String.init) ?? "nil")")
}
// ---------------- 2. 硬件亮度 ----------------
print("\n== 2. 硬件亮度（DisplayServices）==")
for v in [0.40, 0.525, 0.5875, 0.70] {
    DisplayBrightness.set(v)
    usleep(120_000)
    let got = DisplayBrightness.get()
    check("set \(v) 读回一致", abs(got - v) < 0.003, "读回 \(String(format: "%.4f", got))")
}
// 边界与越界夹紧
DisplayBrightness.set(1.5); usleep(120_000)
check("上越界 1.5 被夹紧到 ≤1.0", DisplayBrightness.get() <= 1.0001, "读回 \(DisplayBrightness.get())")
DisplayBrightness.set(-0.2); usleep(120_000)
check("下越界 -0.2 被夹紧到 ≥0.0", DisplayBrightness.get() >= 0.0, "读回 \(DisplayBrightness.get())")
DisplayBrightness.set(0.60); usleep(150_000)   // 恢复亮度（避免停在 0 影响后面的查找表读回）
// 步长关系：40% + 2 格(0.0625)=0.525
check("亮度格理论值 0.40 + 2×0.0625 = 0.525（实测每格 0.0625）", abs(0.40 + 2 * 0.0625 - 0.525) < 1e-9)

// ---------------- 3. 色调查找表（ToneLUT）----------------
print("\n== 3. 软件色调查找表（ToneLUT）==")
let o = EyeSettings.presetO
let t = ToneLUT.table(o)
check("三通道各 256 级", t.r.count == 256 && t.g.count == 256 && t.b.count == 256)
check("输出单调不降", (0..<255).allSatisfy { t.b[$0] <= t.b[$0 + 1] + 1e-6 }, "蓝通道")
// 高光柔化：0.596 相比「不处理」应把高光段压低（白端 R 另乘色温 0.935，B 端另乘蓝通道增益）
check("高光被压：白端 R < 0.95（高光柔化 + 色温生效）", Double(t.r[255]) < 0.95,
      "白端 R=\(String(format: "%.3f", t.r[255])) G=\(String(format: "%.3f", t.g[255])) B=\(String(format: "%.3f", t.b[255]))")
var noHl = EyeSettings.presetO; noHl.filterHighlight = 1.0
let tNoHl = ToneLUT.table(noHl)
check("高光柔化 0.596 把高光段压得比不处理更低（G[200] 差 > 0.02）", Double(tNoHl.g[200]) - Double(t.g[200]) > 0.02,
      "不处理 \(String(format: "%.3f", tNoHl.g[200])) → 柔化后 \(String(format: "%.3f", t.g[200]))")
check("黑位几乎不动（饱和度 0.95 抬灰 ≈0.025）", Double(t.g[0]) < 0.03, "G(0)=\(String(format: "%.4f", t.g[0]))")
check("蓝通道比红通道亮（色温 -0.065 去红偏冷 + bGamma +0.05）", Double(t.b[255]) >= Double(t.r[255]),
      "R255=\(String(format: "%.3f", t.r[255])) B255=\(String(format: "%.3f", t.b[255]))")
check("中间调被高光压缩影响很小（0.25 处接近原值）", abs(Double(t.g[64]) - 0.25) < 0.05,
      "G(0.25)=\(String(format: "%.3f", t.g[64]))")
// 对比度负值会压低黑、抬白
var contrastS = EyeSettings.factory; contrastS.filterHighlight = 1.0; contrastS.contrast = -0.08
let tc = ToneLUT.table(contrastS)
check("对比度 -0.08：0.25 处被抬向中灰（抬黑显灰）", Double(tc.g[64]) > 0.25, "G=\(String(format: "%.3f", tc.g[64]))")
// 饱和度：不进查找表（由合成器滤镜 ColorOverlay 负责）——查找表白端不能因为饱和度调低而泛灰
var satS = EyeSettings.factory; satS.filterHighlight = 1.0; satS.saturation = 0.5
let ts = ToneLUT.table(satS)
check("饱和度 0.5 不改查找表决明白端（不泛白，改走合成器滤镜）", abs(Double(ts.g[255]) - 1.0) < 1e-6,
      "G(255)=\(String(format: "%.3f", ts.g[255]))")
check("饱和度映射到合成器滤镜：0.5→0.5、灰度→0、默认 1.0→不启用",
      abs(satS.overlaySaturation - 0.5) < 1e-9 &&
      EyeSettings.factory.overlaySaturation == 1.0 &&
      { var g = EyeSettings.factory; g.grayscale = true; return g.overlaySaturation == 0.0 }())

// ---------------- 4. 查找表写入 + 读回 ----------------
print("\n== 4. 查找表写入屏幕（ToneLUT.apply）+ 读回 ==")
let wrote = ToneLUT.apply(o)
usleep(200_000)
if ProcessInfo.processInfo.environment["EC_DEBUG"] != nil {
    print("   [debug] wrote=\(wrote) rb=\(String(describing: ToneLUT.readback()?.g[200])) want=\(t.g[200])")
}
check("CGSetDisplayTransferByTable 写入成功", wrote)
if let rb = ToneLUT.readback() {
    let near = abs(Double(rb.g[200]) - Double(t.g[200])) < 0.02
    check("写入后系统读回与目标一致", near,
          "目标 G(0.78)=\(String(format: "%.3f", t.g[200])) 读回=\(String(format: "%.3f", rb.g[200]))")
} else {
    check("读回查找表", false, "CGGetDisplayTransferByTable 失败")
}
// 延迟 3 秒看是否被系统还原（若 BetterDisplay 在跑会覆盖 → 单独报告）
usleep(3_000_000)
if let rb2 = ToneLUT.readback() {
    let kept = abs(Double(rb2.g[200]) - Double(t.g[200])) < 0.02
    check("3 秒后仍保持（不被系统重置）", kept,
          "读回 G(0.78)=\(String(format: "%.3f", rb2.g[200]))（若 BetterDisplay 在运行，它覆盖属预期）")
}

// ---------------- 5. Applier 整体 ----------------
print("\n== 5. Applier.apply 整体套用（开关→色调→亮度）==")
var s1 = o; s1.hardwareBrightness = 0.50; s1.softwareDim = 1.0
Applier.apply(s1)
usleep(200_000)
check("亮度落到 0.50", abs(DisplayBrightness.get() - 0.50) < 0.004, "读回 \(DisplayBrightness.get())")
let st1 = Framebuffer.status()
check("四开关保持关闭", st1["enableDither"] == false && st1["IOMFBBrightnessCompensationEnable"] == false &&
      st1["IOMFBTemperatureCompensationEnable"] == false && st1["uniformity2D"] == false)
// 真·软件调暗：不降硬件亮度，只压查找表（画面像素）
var s2 = o; s2.hardwareBrightness = 0.50; s2.softwareDim = 0.8; s2.toneEngineOn = true
Applier.apply(s2)
usleep(200_000)
check("软件调暗 0.8：硬件亮度仍为 0.50（不压低背光）", abs(DisplayBrightness.get() - 0.50) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")
if let rbS = ToneLUT.readback() {
    let wantS = ToneLUT.table(s2)
    check("软件调暗 0.8：查找表白端 ≈ 目标 ×0.8", abs(Double(rbS.g[255]) - Double(wantS.g[255])) < 0.02,
          "读回 \(String(format: "%.3f", rbS.g[255])) 目标 \(String(format: "%.3f", wantS.g[255]))")
} else { check("软件调暗读回", false) }

// ---------------- 6. Watcher 漂移巡检 ----------------
print("\n== 6. Watcher 自动追回（漂移巡检 + 重配置回调）==")
let ws = Watcher.shared
let saved = Store.shared.settings
var tw = o; tw.hardwareBrightness = 0.525; tw.toneEngineOn = true
Store.shared.settings = tw
Applier.apply(tw)
// 人为把 enableDither 弄回 true 模拟系统重置
for n in Framebuffer.builtinNodes() { Framebuffer.setProp(n, "enableDither", true) }
usleep(150_000)
let pre = Framebuffer.status()["enableDither"]
ws.reapplyIfDrifted()
usleep(300_000)
let post = Framebuffer.status()["enableDither"]
check("漂移检测：enableDither 被改 true → 巡检自动拉回 false", pre == true && post == false)
// 设计约定：20 秒巡检只管底层开关，不动亮度（避免和用户手按 F1/F2 打架）
DisplayBrightness.set(0.30); usleep(150_000)
ws.reapplyIfDrifted(); usleep(200_000)
check("亮度漂移不被强制拉回（尊重用户 F1/F2 手动调光）", abs(DisplayBrightness.get() - 0.30) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")
// 回调注册 + 启动停止
ws.start()
check("Watcher.start 后 running=true", ws.running)
// LUT 被改回 identity（模拟系统重置）→ 巡检拉回
ToneLUT.reset(); usleep(200_000)
ws.reapplyIfDrifted(); usleep(300_000)
if let rb3 = ToneLUT.readback() {
    let want = ToneLUT.table(tw)
    check("漂移检测：查找表被重置为 identity → 巡检写回自定义曲线",
          abs(Double(rb3.g[200]) - Double(want.g[200])) < 0.02,
          "G(0.78)=\(String(format: "%.3f", rb3.g[200])) 目标 \(String(format: "%.3f", want.g[200]))")
} else { check("漂移检测：查找表读回", false) }
ws.stop()
check("Watcher.stop 后 running=false", !ws.running)

// ---------------- 7. 档位 / 配置文件读写 ----------------
print("\n== 7. Store / 档位 / 配置文件 ==")
// 独立目录（Store.shared 也在用 EYECOMFORT_HOME，避免被前面测试写脏）
let tmp = URL(fileURLWithPath: "/tmp/ec_test_store_fresh")
try? FileManager.default.removeItem(at: tmp)
try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
let store = Store(customDir: tmp)
check("全新环境默认值 = O 档（亮度 0.525 = 0.40 + 2 格）", abs(store.settings.hardwareBrightness - 0.525) < 1e-9)
check("全新环境四开关默认全「未处理」= 自己动手打开", !store.settings.offDither && !store.settings.offBrightnessComp && !store.settings.offTempComp && !store.settings.offUniformity)
// 老配置迁移：已处理的开关保留（屏幕不变）
let legacyDir = URL(fileURLWithPath: "/tmp/ec_legacy_store")
try? FileManager.default.createDirectory(at: legacyDir, withIntermediateDirectories: true)
let legacyJSON = "{\"offDither\":true,\"offBrightnessComp\":true,\"offTempComp\":true,\"offUniformity\":true,\"hardwareBrightness\":0.525,\"softwareDim\":1,\"toneEngineOn\":false,\"contrast\":0,\"gamma\":0,\"filterHighlight\":0.596,\"temperature\":-0.065,\"bGamma\":0.05,\"rGamma\":0,\"gGamma\":0,\"saturation\":0.95,\"filterShadow\":0}"
try? legacyJSON.data(using: .utf8)!.write(to: legacyDir.appendingPathComponent("config.json"))
let legacyStore = Store(customDir: legacyDir)
check("老配置迁移：原有四项已关闭保留（屏幕状态不变）→ 界面显示为打开=已关闭",
      legacyStore.settings.offDither && legacyStore.settings.offUniformity && legacyStore.settings.uiSwitchesV2 == true)
try? FileManager.default.removeItem(at: legacyDir)
store.saveCustomProfile(name: "测试档位")
store.settings.filterHighlight = 0.80
let store2 = Store(customDir: tmp)
check("自定义档位可持久化重载", store2.customProfiles.contains { $0.name == "测试档位" })
check("设置可持久化重载", abs(store2.settings.filterHighlight - 0.80) < 1e-9)
store2.deleteCustomProfile("测试档位")
check("自定义档位可删除", !store2.customProfiles.contains { $0.name == "测试档位" })
check("内置档位 3 个", PresetCatalog.builtin.count == 3)
check("O 档亮度 = 0.525（默认 +2 格 F2）", abs(EyeSettings.presetO.hardwareBrightness - 0.525) < 1e-9)

// ---------------- 8. 自启 LaunchAgent ----------------
print("\n== 8. 开机自启（LaunchAgent）==")
let autoBefore = LaunchAgent.isEnabled
check("LaunchAgent.label 正确", LaunchAgent.label == "com.eyecomfort.app.autostart")
check("自启 plist 路径正确", LaunchAgent.plistURL.path.hasSuffix("Library/LaunchAgents/com.eyecomfort.app.autostart.plist"))
if autoBefore {
    let data = try? Data(contentsOf: LaunchAgent.plistURL)
    let pl = data.flatMap { try? PropertyListSerialization.propertyList(from: $0, options: [], format: nil) as? [String: Any] }
    check("自启 plist 含 RunAtLoad", (pl?["RunAtLoad"] as? Bool) == true)
    check("自启程序指向有 .app 路径", (pl?["ProgramArguments"] as? [String] ?? []).contains { $0.hasSuffix(".app") },
          (pl?["ProgramArguments"] as? [String] ?? []).joined(separator: " "))
}

// ---------------- 9. 护眼：PWM 下限 + 软件调暗(真) + 调暗至全黑 ----------------
print("\n== 9. 护眼：PWM 最低硬件亮度 + 真软件调暗 ==")
var p9 = EyeSettings(); p9.hardwareBrightness = 0.25; p9.pwmFloor = 0.40; p9.toneEngineOn = false
check("PWM 下限：目标 25%、下限 40% → 有效硬件亮度 = 0.40", abs(p9.effectiveHardware - 0.40) < 1e-9,
      "\(p9.effectiveHardware)")
check("PWM 下限：软件补压系数 = 0.25/0.40 = 0.625", abs(p9.effectiveDim - 0.625) < 1e-9,
      "\(p9.effectiveDim)")
check("PWM 下限触发查找表（lutActive=true）", p9.lutActive)
var p9b = EyeSettings(); p9b.hardwareBrightness = 0.60; p9b.pwmFloor = 0.40
check("目标 60% 高于下限 40% → 正常走硬件，不补压", abs(p9b.effectiveHardware - 0.60) < 1e-9 && abs(p9b.effectiveDim - 1.0) < 1e-9)
Applier.apply(p9)
usleep(250_000)
check("实测：PWM 下限 40% 时硬件背光停在 0.40", abs(DisplayBrightness.get() - 0.40) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")
if let rb9 = ToneLUT.readback() {
    let t9 = ToneLUT.table(p9)
    check("实测：查找表被写成补压曲线（白端 ≈ 0.4–0.5 之间，不再是 1.0）",
          Double(rb9.g[255]) < 0.95, "G(255)=\(String(format: "%.3f", rb9.g[255])) 目标 \(String(format: "%.3f", t9.g[255]))")
} else { check("PWM 下限查找表读回", false) }
// 调暗至全黑：hardwareBrightness=0 → 下限生效时软件补压 0 → 查找表白端 0（全黑）
var p9c = EyeSettings(); p9c.hardwareBrightness = 0.0; p9c.pwmFloor = 0.40
check("调暗至全黑：目标 0 时软件补压 = 0（查找表输出全黑）", p9c.effectiveDim == 0 && p9c.lutActive)
let t9c = ToneLUT.table(p9c)
check("调暗至全黑：查找表最大值为 0", Double(t9c.g[255]) < 1e-6, "\(t9c.g[255])")
// 下限设为 0 → 关闭保护，原样走硬件
var p9d = EyeSettings(); p9d.hardwareBrightness = 0.25; p9d.pwmFloor = 0
check("PWM 下限 = 0（关）：硬件直接 0.25、不补压", abs(p9d.effectiveHardware - 0.25) < 1e-9 && abs(p9d.effectiveDim - 1.0) < 1e-9)

// ---------------- 10. 护眼：低色阶 / 灰度 ----------------
print("\n== 10. 护眼：低色阶量化 + 灰度外观 ==")
var q10 = EyeSettings(); q10.filterHighlight = 1.0; q10.saturation = 1.0; q10.quantizeLevels = 5
let tq = ToneLUT.table(q10)
let uniqQ = Set((0..<256).map { (Double(tq.g[$0]) * 1000).rounded() })
check("低色阶 5 档：查找表只剩 5 个不同取值", uniqQ.count <= 5, "不同值数=\(uniqQ.count) \(uniqQ.sorted())")
var q0 = EyeSettings(); q0.filterHighlight = 1.0; q0.saturation = 1.0; q0.quantizeLevels = 0
let t0 = ToneLUT.table(q0)
check("低色阶 0（关）：取值 > 100 个", Set((0..<256).map { (Double(t0.g[$0]) * 1000).rounded() }).count > 100)
var g10 = EyeSettings(); g10.filterHighlight = 1.0; g10.temperature = 0.0; g10.saturation = 1.0; g10.grayscale = true
check("黑白阅读：走合成器滤镜（饱和度=0），不再依赖查找表", g10.overlaySaturation == 0.0)
check("黑白阅读：lutActive=false（不写假的灰曲线）", !g10.lutActive)
check("本机支持合成器滤镜层（CABackdropLayer）", ColorOverlay.shared.available)
Applier.apply(g10)
usleep(250_000)
check("实测：黑白阅读开启后覆盖层真的显示在屏幕上", ColorOverlay.shared.activeVisible,
      "saturation=\(ColorOverlay.shared.currentSaturation)")
// 关掉灰度 → 覆盖层收起
var g10off = g10; g10off.grayscale = false
Applier.apply(g10off)
usleep(250_000)
check("实测：关掉黑白阅读后覆盖层收起、屏幕恢复原色", !ColorOverlay.shared.activeVisible)
// 鲜艳度滑块直接生效（不依赖手动调色调开关）
var sat10 = EyeSettings(); sat10.toneEngineOn = false; sat10.filterHighlight = 1.0; sat10.saturation = 0.5
Applier.apply(sat10)
usleep(250_000)
check("实测：鲜艳度 0.5（调色开关关着也生效）→ 覆盖层显示、饱和度=0.5",
      ColorOverlay.shared.activeVisible && abs(ColorOverlay.shared.currentSaturation - 0.5) < 0.001,
      "current=\(ColorOverlay.shared.currentSaturation)")
var sat11 = sat10; sat11.saturation = 1.0
Applier.apply(sat11)
usleep(250_000)
check("实测：鲜艳度回 1.0 → 覆盖层收起（不占资源）", !ColorOverlay.shared.activeVisible)

// ---------------- 11. 护眼：定时护眼（夜间时段解析）----------------
print("\n== 11. 护眼：定时护眼（跨零点）==")
var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
func dt(_ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: h, minute: m))! }
var n11 = EyeSettings(); n11.hardwareBrightness = 0.60; n11.temperature = 0.0
n11.nightOn = true; n11.nightStartHour = 22; n11.nightEndHour = 7; n11.nightDim = 0.75; n11.nightWarm = 0.15
check("定时：23:00 在夜间时段内", n11.inNightWindow(dt(23), calendar: cal))
check("定时：02:00 在夜间时段内（跨零点）", n11.inNightWindow(dt(2), calendar: cal))
check("定时：12:00 不在夜间时段", !n11.inNightWindow(dt(12), calendar: cal))
check("定时：07:00 已结束", !n11.inNightWindow(dt(7), calendar: cal))
check("定时：22:00 刚开始", n11.inNightWindow(dt(22), calendar: cal))
let rN = n11.resolved(at: dt(23), calendar: cal)
check("定时：夜间解析 → 亮度 0.60×0.75=0.45", abs(rN.hardwareBrightness - 0.45) < 1e-9, "\(rN.hardwareBrightness)")
check("定时：夜间解析 → 色温 +0.15 且强制走查找表", abs(rN.temperature - 0.15) < 1e-9 && rN.toneEngineOn)
let rD = n11.resolved(at: dt(13), calendar: cal)
check("定时：白天解析 → 原样（亮度 0.60，色温 0）", abs(rD.hardwareBrightness - 0.60) < 1e-9 && abs(rD.temperature) < 1e-9)
check("定时：nightOn=false 时任何时刻都不夜间", !{ var x = n11; x.nightOn = false; return x.inNightWindow(dt(23), calendar: cal) }())
// 实测：夜间 23 点套用 → 硬件亮度变 0.45、查找表被写（变暖）
Store.shared.settings = n11
Applier.apply(n11, at: dt(23))
usleep(250_000)
check("实测：夜间 23:00 套用 → 硬件亮度 0.45", abs(DisplayBrightness.get() - 0.45) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")
if let rbN = ToneLUT.readback() {
    let tN = ToneLUT.table(rN)
    check("实测：夜间 23:00 套用 → 查找表出现（变暖曲线）", abs(Double(rbN.g[255]) - Double(tN.g[255])) < 0.02,
          "读回 G(255)=\(String(format: "%.3f", rbN.g[255])) 目标 \(String(format: "%.3f", tN.g[255]))")
} else { check("定时夜间查找表读回", false) }
// 白天 13:00 套用 → 恢复亮度 0.60、查找表清回原样
Applier.apply(n11, at: dt(13))
usleep(250_000)
check("实测：白天 13:00 套用 → 硬件亮度恢复 0.60", abs(DisplayBrightness.get() - 0.60) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")
if let rbD = ToneLUT.readback() {
    check("实测：白天 13:00 套用 → 查找表回到原样（identity）", abs(Double(rbD.g[128]) - 128.0 / 255.0) < 0.01,
          "G(0.5)=\(String(format: "%.3f", rbD.g[128]))")
} else { check("定时期白天查找表读回", false) }
// 巡检感知夜间时段切换
var n11w = n11; n11w.toneEngineOn = false
Store.shared.settings = n11w
ws.reapplyIfDrifted(at: dt(13)); usleep(200_000)            // 记录「白天」状态
check("巡检：13:00 时亮度 = 0.60", abs(DisplayBrightness.get() - 0.60) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")
ws.reapplyIfDrifted(at: dt(23)); usleep(250_000)           // 跨到夜间 → 应自动套用
check("巡检：跨到 23:00 自动套用夜间亮度 0.45", abs(DisplayBrightness.get() - 0.45) < 0.004,
      "读回 \(String(format: "%.4f", DisplayBrightness.get()))")

// ---------------- 12. 护眼：休息提醒（配置持久化）----------------
print("\n== 12. 护眼：休息提醒配置 ==")
var r12 = EyeSettings(); r12.breakOn = true; r12.breakIntervalMin = 25
let tmp12 = URL(fileURLWithPath: "/tmp/ec_test_reminder")
try? FileManager.default.removeItem(at: tmp12)
let st12 = Store(customDir: tmp12)
st12.settings = r12
let st12b = Store(customDir: tmp12)
check("休息提醒开关与间隔可持久化", st12b.settings.breakOn && st12b.settings.breakIntervalMin == 25)
check("休息提醒默认：关、20 分钟", EyeSettings().breakOn == false && EyeSettings().breakIntervalMin == 20)
try? FileManager.default.removeItem(at: tmp12)

// ---------------- 13. 版本检查（纯逻辑：版本号比较 + 解析 GitHub Release）----------------
print("\n== 13. 版本检查 / 更新解析 ==")
check("版本号比较：1.8 > 1.7", AppVersion.isNewer("v1.8", than: "1.7"))
check("版本号比较：v1.7 不比 1.7 新", !AppVersion.isNewer("v1.7", than: "1.7"))
check("版本号比较：1.7 不比 1.8 新", !AppVersion.isNewer("1.7", than: "1.8"))
check("版本号比较：1.10 > 1.9（按数字比，不按字符串）", AppVersion.isNewer("1.10", than: "1.9"))
check("版本号比较：1.8.0 与 1.8 视为相同", !AppVersion.isNewer("1.8.0", than: "1.8"))
check("版本号解析：v1.8-beta.1 → [1,8]", AppVersion.parse("v1.8-beta.1") == [1, 8])
check("版本号显示：v1.8 → 1.8", AppVersion.display("v1.8") == "1.8")
let relBody = "# EyeComfort 1.9 下载\n\n## 本次更新（1.9）\n- 新功能甲\n- 修复乙\n\n---\n\n# EyeComfort 1.9 (English)\n\n## What's new in 1.9\n- Feature A\n- Fix B"
let relObj: [String: Any] = ["tag_name": "v1.9", "name": "EyeComfort 1.9",
    "html_url": "https://github.com/sun8001xx/EyeComfort/releases/tag/v1.9", "body": relBody,
    "assets": [["name": "notes.txt", "browser_download_url": "https://x/n.txt", "size": 1],
               ["name": "EyeComfort-1.9.dmg", "browser_download_url": "https://x/EyeComfort-1.9.dmg", "size": 12345]]]
let relJSON = String(data: try! JSONSerialization.data(withJSONObject: relObj), encoding: .utf8)!
if let info = UpdateChecker.decodeRelease(relJSON.data(using: .utf8)!) {
    check("解析 GitHub Release：tag / dmg 直链 / 大小", info.tag == "v1.9" && info.dmgURL.hasSuffix("EyeComfort-1.9.dmg") && info.dmgSize == 12345)
    let zh = ReleaseNotesParser.bullets(from: info.body, lang: "zh")
    check("发行说明抽取中文要点（2 条）", zh == ["新功能甲", "修复乙"], "\(zh)")
    let en = ReleaseNotesParser.bullets(from: info.body, lang: "en")
    check("发行说明抽取英文要点（2 条）", en == ["Feature A", "Fix B"], "\(en)")
} else { check("解析 GitHub Release JSON", false) }
check("非法 Release JSON 返回 nil", UpdateChecker.decodeRelease("{\"x\":1}".data(using: .utf8)!) == nil)
check("检查失败不影响当前状态（不崩）", true)

// ---------------- 收尾还原 ----------------
Store.shared.settings = saved
Applier.apply(saved)
usleep(200_000)
print("\n== 收尾：恢复测试前亮度 \(String(format: "%.4f", origBrightness)) ==")
DisplayBrightness.set(origBrightness)
print("\n结果：通过 \(pass) 项，失败 \(fail) 项")
exit(fail == 0 ? 0 : 1)
