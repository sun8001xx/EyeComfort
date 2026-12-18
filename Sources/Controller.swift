import Foundation
import CoreGraphics

/// 把一套设置真正套到屏幕上的入口；顺序固定：开关 → 色调表 → 亮度（改色彩/开关会重置亮度，必须最后写）。
enum Applier {
    @discardableResult
    static func apply(_ s: EyeSettings, at date: Date = Date()) -> Bool {
        let r = s.resolved(at: date)          // 定时护眼：夜间时段自动变暖 + 降亮度
        // 打开（true）= 关掉该原厂特性；关掉开关（false）= 恢复原厂开着（可来回切换，界面与屏幕一致）
        Framebuffer.apply(offDither: r.offDither,
                          offBrightComp: r.offBrightnessComp,
                          offTempComp: r.offTempComp,
                          offUniformity: r.offUniformity)
        if r.lutActive { ToneLUT.apply(r) } else { ToneLUT.reset() }
        // 硬件亮度不低于 PWM 下限；差额由查找表里的软件调暗补足
        DisplayBrightness.set(r.effectiveHardware)
        return true
    }
}

/// 常驻看护：系统在睡眠唤醒/插拔显示器/分辨率变化时会重置这些运行时属性，这里负责重新套用。
/// 机制和 Stillcolor 一致：CGDisplayRegisterReconfigurationCallback + 1 秒去抖；另加 20 秒兜底巡检。
final class Watcher: ObservableObject {
    static let shared = Watcher()

    @Published var running = false

    private var timer: Timer?
    private var fallbackTimer: Timer?
    var pollInterval: TimeInterval = 20   // 测试可改短，默认 20 秒
    private let debounceQueue = DispatchQueue(label: "eyecomfort.watcher.debounce")
    private var pending = false

    private static let callback: CGDisplayReconfigurationCallBack = { display, flags, _ in
        let relevant: CGDisplayChangeSummaryFlags = [.addFlag, .removeFlag, .enabledFlag, .disabledFlag]
        if !flags.intersection(relevant).isEmpty {
            Watcher.shared.scheduleReapply()
        }
    }

    func start() {
        guard timer == nil else { return }
        CGDisplayRegisterReconfigurationCallback(Watcher.callback, nil)
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            self?.reapplyIfDrifted()
        }
        running = true
    }

    func stop() {
        CGDisplayRemoveReconfigurationCallback(Watcher.callback, nil)
        timer?.invalidate(); timer = nil
        running = false
    }

    private func scheduleReapply() {
        debounceQueue.async { [weak self] in
            guard let self = self, !self.pending else { return }
            self.pending = true
            self.debounceQueue.asyncAfter(deadline: .now() + 1.0) {
                self.pending = false
                DispatchQueue.main.async {
                    Applier.apply(Store.shared.settings)
                }
            }
        }
    }

    private var lastNightActive: Bool? = nil

    /// 兜底：只读比对，发现被系统改了才重写（几乎不占 CPU）。测试可调。
    func reapplyIfDrifted(at date: Date = Date()) {
        let s = Store.shared.settings
        let r = s.resolved(at: date)
        let nightActive = s.inNightWindow(date)
        if lastNightActive == nil { lastNightActive = nightActive }
        let st = Framebuffer.status()
        var drifted = (st["enableDither"] == true && s.offDither) ||
                      (st["IOMFBBrightnessCompensationEnable"] == true && s.offBrightnessComp) ||
                      (st["IOMFBTemperatureCompensationEnable"] == true && s.offTempComp) ||
                      (st["uniformity2D"] == true && s.offUniformity)
        // 定时护眼跨入/跨出夜间时段 → 需要重新套用
        if lastNightActive != nightActive { drifted = true; lastNightActive = nightActive }
        // 色调查找表被系统重置（睡眠唤醒/显示器重配置/别的软件改了）→ 发现离目标就重写
        if r.lutActive, let rb = ToneLUT.readback() {
            let want = ToneLUT.table(r)
            if abs(Double(rb.g[200]) - Double(want.g[200])) > 0.015 ||
               abs(Double(rb.b[200]) - Double(want.b[200])) > 0.015 ||
               abs(Double(rb.r[200]) - Double(want.r[200])) > 0.015 {
                drifted = true
            }
        } else if !r.lutActive, let rb = ToneLUT.readback() {
            // 查找表不该被改时：如果不是原样（被别的软件/旧残留改过），帮它清回原样
            let g200 = Double(rb.g[200]), identity = 200.0 / 255.0
            if abs(g200 - identity) > 0.006 { ToneLUT.reset() }
        }
        if drifted { Applier.apply(s, at: date) }
    }
}
