import AppKit
import QuartzCore

/// 合成器级色彩滤镜覆盖层（真・饱和度 / 真・灰度）。
/// 系统查找表只能逐通道调曲线（R/G/B 各一条），没法把彩色像素变灰——把三条曲线写成一样，
/// 彩色还是彩色。这里改用全屏透明、鼠标可穿透的覆盖窗，里面挂一个合成器背板层（CABackdropLayer,
/// enabled=true）+ colorSaturate 滤镜：0 = 整屏真黑白，1 = 原样，>1 = 更艳。
/// 不改变亮度、不加模糊；1.0 时直接把窗口收起来，不占资源。
///
/// 注意：屏幕休眠、锁屏再回来之后，系统会把背板层的滤镜「假活」地留着（属性还在、窗口还可见，
/// 但合成器已经不再应用它），所以唤醒 / 解锁时必须把背板层与滤镜整个换新的，光重设属性拉不回来。
final class ColorOverlay {
    static let shared = ColorOverlay()

    private var windows: [NSWindow] = []
    private var applied: Double = 1.0
    /// 系统睡眠/锁屏后置为 true，等下一轮重建（避免每 20 秒巡检都重建导致画面闪一下）
    private var stale = false

    /// 本机是否支持合成器背板层（Apple 芯片 / 近几代 macOS 都有；没有时自动退回只调查找表）
    let available: Bool = NSClassFromString("CABackdropLayer") != nil

    /// 当前正在生效的饱和度（1.0 = 覆盖层关闭）
    var currentSaturation: Double { applied }

    /// 覆盖层此刻是否真的显示在屏幕上
    var activeVisible: Bool { windows.contains { $0.isVisible } }

    /// 设置全屏饱和度；1.0 = 关闭。
    func apply(saturation: Double) {
        let s = min(2.0, max(0.0, saturation))
        if abs(s - 1.0) < 0.001 {
            clear()
            return
        }
        guard available else { return }
        applied = s
        ensureWindows()
        for w in windows {
            installBackdrop(in: w, saturation: s)
            w.orderFrontRegardless()
        }
    }

    /// 关闭覆盖层（屏幕恢复原色）
    func clear() {
        applied = 1.0
        for w in windows { w.orderOut(nil) }
    }

    /// 是否需要重建滤镜（睡眠/锁屏后置位）
    var needsRefresh: Bool { stale }

    /// 标记「系统睡眠/锁屏过了，滤镜可能已失效」，下次巡检会重建一次
    func markStale() { stale = true }

    /// 重新挂一遍滤镜（屏幕唤醒 / 解锁 / 显示器重配置后调用）。
    /// 只换窗口里面的背板层与滤镜，不销毁窗口本身（关窗再建容易出释放问题）。
    func refresh() {
        stale = false
        guard applied != 1.0, available else { return }
        ensureWindows()
        for w in windows {
            installBackdrop(in: w, saturation: applied)
            w.orderFrontRegardless()
        }
    }

    /// 在窗口里换一块全新的背板层 + 饱和度滤镜
    private func installBackdrop(in w: NSWindow, saturation: Double) {
        guard let root = w.contentView?.layer,
              let bdCls = NSClassFromString("CABackdropLayer") as? CALayer.Type,
              let fc = NSClassFromString("CAFilter") as? NSObject.Type,
              let filter = fc.perform(NSSelectorFromString("filterWithName:"), with: "colorSaturate")?
                .takeUnretainedValue() as? NSObject else { return }
        filter.setValue(NSNumber(value: saturation), forKey: "inputAmount")
        // 去掉旧背板层，换新的
        for l in (root.sublayers ?? []) where String(describing: type(of: l)).contains("Backdrop") {
            l.filters = nil
            l.removeFromSuperlayer()
        }
        let bl = bdCls.init()
        bl.frame = root.bounds
        bl.setValue(true, forKey: "enabled")
        bl.filters = [filter]
        root.addSublayer(bl)
    }

    /// 屏幕数量变化（外接屏插拔）时重建覆盖窗
    private func ensureWindows() {
        let screens = NSScreen.screens
        if windows.count != screens.count {
            for w in windows { w.orderOut(nil) }
            windows.removeAll()
        }
        guard windows.isEmpty else { return }
        for screen in screens { windows.append(makeWindow(for: screen)) }
    }

    private func makeWindow(for screen: NSScreen) -> NSWindow {
        let w = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false          // 自己管理生命周期，别让 AppKit 额外释放
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true              // 不挡鼠标、不抢焦点
        w.level = .screenSaver
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let v = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        v.wantsLayer = true
        v.layer?.backgroundColor = NSColor.clear.cgColor
        w.contentView = v
        return w
    }
}
