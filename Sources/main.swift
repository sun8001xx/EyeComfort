import AppKit
import SwiftUI

// 用 AppKit 的 NSStatusItem 自己创建菜单栏图标（比 SwiftUI MenuBarExtra 在不同系统版本上更稳）。
// 自己画菜单栏太阳图标（模板图，随菜单栏深浅自动反色），不依赖系统符号是否可用。
enum StatusIcon {
    /// 菜单栏模板图标：白太阳简化版（圆 + 8 条圆头光芒），纯黑 + isTemplate 自动反色
    static func make(size: CGFloat = 18) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.setStrokeColor(NSColor.black.cgColor)
            let c = CGPoint(x: size / 2, y: size / 2)
            let r = size * 0.19
            ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            let w = size * 0.085
            let r1 = size * 0.29, r2 = size * 0.44
            ctx.setLineWidth(w)
            ctx.setLineCap(.round)
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4 - .pi / 2
                ctx.move(to: CGPoint(x: c.x + cos(a) * r1, y: c.y + sin(a) * r1))
                ctx.addLine(to: CGPoint(x: c.x + cos(a) * r2, y: c.y + sin(a) * r2))
                ctx.strokePath()
            }
            return true
        }
        img.isTemplate = true
        return img
    }
}

final class StatusBarController: NSObject {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!

    override init() {
        super.init()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = StatusIcon.make()
            button.imagePosition = .imageOnly
            button.toolTip = L("EyeComfort 护眼调节")
            button.target = self
            button.action = #selector(togglePopover(_:))
        }
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        let root = ContentView()
            .environmentObject(Store.shared)
            .environmentObject(Watcher.shared)
        let host = NSHostingController(rootView: root)
        popover.contentViewController = host
        popover.contentSize = NSSize(width: 380, height: 600)    }

    var itemVisible: Bool { statusItem?.isVisible ?? false }
    var itemLength: CGFloat { statusItem?.length ?? -1 }

    /// 诊断：状态栏按钮是否真的挂在窗口上。
    func diagnostics() -> String {
        guard let b = statusItem.button, let w = b.window else { return "no button/window" }
        return "frame=\(w.frame) visible=\(w.isVisible) screen=\(String(describing: w.screen?.frame))"
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBar: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusBar = StatusBarController()
        Applier.apply(Store.shared.settings)
        // 查找表不该被改时（色调关、无软件压暗、无 PWM 补压、无灰度/低色阶），把屏幕色彩表还原成原样：
        // 以前开过别人软件（或旧版 EyeComfort）留下的残留曲线会被清掉。
        // 注意：PWM 频闪保护靠查找表做软件补压，此时 toneEngineOn 虽为 false 但 lutActive=true，绝不能清掉。
        if !Store.shared.settings.lutActive { ToneLUT.reset() }
        Watcher.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 退出即还原：合成器滤色覆盖层收起，查找表在本来不该被改时清回原样
        ColorOverlay.shared.clear()
        if !Store.shared.settings.lutActive { ToneLUT.reset() }
    }
}

let delegate = AppDelegate()
let app = NSApplication.shared
app.delegate = delegate
app.finishLaunching()   // 必须：直接 app.run() 不会触发 applicationDidFinishLaunching
app.run()
