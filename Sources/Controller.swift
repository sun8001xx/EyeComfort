import Foundation
import CoreGraphics
import AppKit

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
        // 真·饱和度 / 真·黑白：合成器滤镜覆盖层（1.0 = 关）
        ColorOverlay.shared.apply(saturation: r.overlaySaturation)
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

    private var wakeObservers: [NSObjectProtocol] = []
    private var pendingWake: DispatchWorkItem?

    func start() {
        guard timer == nil else { return }
        CGDisplayRegisterReconfigurationCallback(Watcher.callback, nil)
        // 睡眠 / 锁屏会把合成器滤镜弄失效（属性还在、窗口还可见，但系统不再应用它）：
        // 收到就先打标记，醒来 / 解锁后立刻重建一次；不要每次巡检都重建（会闪一下彩色）。
        let nc = NSWorkspace.shared.notificationCenter
        let sleepNames: [NSNotification.Name] = [NSWorkspace.willSleepNotification,
                                                 NSWorkspace.sessionDidResignActiveNotification]
        for n in sleepNames {
            wakeObservers.append(nc.addObserver(forName: n, object: nil, queue: OperationQueue.main) { _ in
                ColorOverlay.shared.markStale()
            })
        }
        let wakeNames: [NSNotification.Name] = [NSWorkspace.didWakeNotification,
                                                NSWorkspace.screensDidWakeNotification,
                                                NSWorkspace.sessionDidBecomeActiveNotification]
        for n in wakeNames {
            wakeObservers.append(nc.addObserver(forName: n, object: nil, queue: OperationQueue.main) { [weak self] _ in
                self?.coalescedReapply()
            })
        }
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            self?.reapplyIfDrifted()
        }
        running = true
    }

    func stop() {
        CGDisplayRemoveReconfigurationCallback(Watcher.callback, nil)
        for o in wakeObservers { NSWorkspace.shared.notificationCenter.removeObserver(o) }
        wakeObservers.removeAll()
        pendingWake?.cancel()
        timer?.invalidate(); timer = nil
        running = false
    }

    /// 唤醒类通知常连发多条：合并后在 0.4 / 2.0 秒各重建一次（唤醒瞬间显示器可能还没回来）
    private func coalescedReapply() {
        pendingWake?.cancel()
        let w = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.reapplyAfterWake()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                self?.reapplyAfterWake()
            }
        }
        pendingWake = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
    }

    private func reapplyAfterWake() {
        ColorOverlay.shared.refresh()
        Applier.apply(Store.shared.settings)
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
        // 合成器滤镜覆盖层被系统摘掉（睡眠唤醒/锁屏/切换用户/显示器重配置）→ 重新挂上。
        // 注意：系统会把滤镜摘掉但窗口本身还「可见」，光看 isVisible 判断不出失效，所以只要开着就定期重挂一次。
        let wantSat = r.overlaySaturation
        if abs(wantSat - 1.0) > 0.001 {
            if !ColorOverlay.shared.activeVisible || abs(ColorOverlay.shared.currentSaturation - wantSat) > 0.001 {
                ColorOverlay.shared.apply(saturation: wantSat)
            } else if ColorOverlay.shared.needsRefresh {
                // 睡过/锁过屏：只重建这一次，之后不再重复重建（避免画面每 20 秒闪一下）
                ColorOverlay.shared.refresh()
            }
        } else if ColorOverlay.shared.activeVisible {
            ColorOverlay.shared.clear()
        }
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
