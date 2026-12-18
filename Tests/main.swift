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
check("高光被压：最大白 < 0.90（高光压缩 0.596 生效）", Double(t.r[255]) < 0.90,
      "白端 R=\(String(format: "%.3f", t.r[255])) G=\(String(format: "%.3f", t.g[255])) B=\(String(format: "%.3f", t.b[255]))")
check("黑位几乎不动（饱和度 0.95 抬灰 ≈0.025）", Double(t.g[0]) < 0.03, "G(0)=\(String(format: "%.4f", t.g[0]))")
check("蓝通道比红通道亮（色温 -0.065 去红偏冷 + bGamma +0.05）", Double(t.b[255]) >= Double(t.r[255]),
      "R255=\(String(format: "%.3f", t.r[255])) B255=\(String(format: "%.3f", t.b[255]))")
check("中间调被高光压缩影响很小（0.25 处接近原值）", abs(Double(t.g[64]) - 0.25) < 0.05,
      "G(0.25)=\(String(format: "%.3f", t.g[64]))")
// 对比度负值会压低黑、抬白
var contrastS = EyeSettings.factory; contrastS.filterHighlight = 1.0; contrastS.contrast = -0.08
let tc = ToneLUT.table(contrastS)
check("对比度 -0.08：0.25 处被抬向中灰（抬黑显灰）", Double(tc.g[64]) > 0.25, "G=\(String(format: "%.3f", tc.g[64]))")
// 饱和度
var satS = EyeSettings.factory; satS.filterHighlight = 1.0; satS.saturation = 0.5
let ts = ToneLUT.table(satS)
check("饱和度 0.5：中灰 0.5 不变，0.9 处向 0.5 收缩", abs(Double(ts.g[128]) - 0.5) < 0.01 && Double(ts.g[230]) < 0.75,
      "G(0.5)=\(String(format: "%.3f", ts.g[128])) G(0.9)=\(String(format: "%.3f", ts.g[230]))")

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
// softwareDim 叠加
var s2 = o; s2.hardwareBrightness = 0.50; s2.softwareDim = 0.8
Applier.apply(s2)
usleep(200_000)
check("软件压暗 0.8 × 0.50 = 0.40（写进硬件通道）", abs(DisplayBrightness.get() - 0.40) < 0.004,
      "读回 \(DisplayBrightness.get())")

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

// ---------------- 收尾还原 ----------------
Store.shared.settings = saved
Applier.apply(saved)
usleep(200_000)
print("\n== 收尾：恢复测试前亮度 \(String(format: "%.4f", origBrightness)) ==")
DisplayBrightness.set(origBrightness)
print("\n结果：通过 \(pass) 项，失败 \(fail) 项")
exit(fail == 0 ? 0 : 1)
