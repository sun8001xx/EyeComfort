import SwiftUI
import AppKit
import UserNotifications

// MARK: - 视觉基础（不依赖 SF Symbols，全部自己画，缺符号的系统上也能显示）

private let brand = Color(red: 0.10, green: 0.66, blue: 0.42)
private let brandLight = Color(red: 0.36, green: 0.84, blue: 0.60)
private let brandDark = Color(red: 0.04, green: 0.52, blue: 0.34)

/// 磨砂玻璃背景：系统高斯模糊 + 10% 透明感（放在最底层，卡片再叠半透明白）
struct GlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .popover
        v.blendingMode = .behindWindow
        v.state = .active
        v.isEmphasized = false
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}

// 绿色系辅助色：同属绿，深浅/冷暖略有区分，图标之间好辨认
private let gMint = Color(red: 0.22, green: 0.74, blue: 0.56)
private let gTeal = Color(red: 0.14, green: 0.62, blue: 0.52)
private let gLeaf = Color(red: 0.45, green: 0.72, blue: 0.28)
private let gDeep = Color(red: 0.08, green: 0.55, blue: 0.36)

/// 应用图标：绿色圆角方块 + 白色太阳（和 AppIcon 同款，保持简单）
struct AppMark: View {
    var size: CGFloat = 30
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.34, green: 0.75, blue: 0.47),
                                              Color(red: 0.20, green: 0.63, blue: 0.38)],
                                     startPoint: .top, endPoint: .bottom))
            Canvas { ctx, sz in
                let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                let r = sz.width * 0.175
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(.white))
                let w = sz.width * 0.068
                let r1 = sz.width * 0.265, r2 = sz.width * 0.405
                for i in 0..<8 {
                    let a = CGFloat(i) * .pi / 4 - .pi / 2
                    let p1 = CGPoint(x: c.x + cos(a) * r1, y: c.y + sin(a) * r1)
                    let p2 = CGPoint(x: c.x + cos(a) * r2, y: c.y + sin(a) * r2)
                    var p = Path()
                    p.move(to: p1); p.addLine(to: p2)
                    ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: w, lineCap: .round))
                }
            }
            .frame(width: size, height: size)
        }
        .frame(width: size, height: size)
        .shadow(color: brandDark.opacity(0.30), radius: 2.5, x: 0, y: 1)
    }
}

/// 小图标块：彩色浅底 + 字形
struct GlyphTile: View {
    let glyph: String
    let color: Color
    var size: CGFloat = 22
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(color.opacity(0.15))
            Text(glyph)
                .font(.system(size: size * 0.52, weight: .semibold))
                .foregroundStyle(color)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
    }
}

/// 圆角卡片容器
struct Card<Content: View>: View {
    let title: String?
    let hint: String?
    let content: Content
    @Environment(\.colorScheme) private var scheme
    private var dark: Bool { scheme == .dark }

    init(_ title: String? = nil, hint: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.hint = hint
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if let title {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(title).font(.system(size: 12, weight: .semibold))
                    if let hint {
                        Text(hint).font(.system(size: 10.5)).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)                       // 系统高斯模糊玻璃底
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(dark ? 0.07 : 0.58))  // 玻璃奶白罩层
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(dark ? 0.16 : 0.60), lineWidth: 0.8)
        )
        .shadow(color: Color.black.opacity(dark ? 0.25 : 0.06), radius: 7, x: 0, y: 2)
    }
}

/// 带图标、数值胶囊、说明的滑块行
struct ParamSlider: View {
    let glyph: String
    let color: Color
    let title: String
    let range: ClosedRange<Double>
    @Binding var value: Double
    let format: (Double) -> String
    var tip: String? = nil
    var doc: String? = nil
    var enabled: Bool = true
    var onChange: () -> Void = {}

    @State private var showDoc = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 7) {
                GlyphTile(glyph: glyph, color: color)
                Text(title).font(.system(size: 12.5))
                if let doc {
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { showDoc.toggle() }
                    } label: {
                        Text("ⓘ").font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help(doc)
                }
                Spacer(minLength: 4)
                Text(format(value))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(enabled ? color : .secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill((enabled ? color : Color.secondary).opacity(0.12)))
            }
            if let tip {
                Text(tip)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 29)
            }
            Slider(value: $value, in: range)
                .controlSize(.small)
                .tint(color)
                .disabled(!enabled)
                .onChange(of: value) { _ in onChange() }
            if showDoc, let doc {
                Text(doc)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 29)
                    .padding(.top, 2)
            }
        }
        .opacity(enabled ? 1 : 0.55)
    }
}

/// 开关行（带说明展开）
struct ToggleRow: View {
    let glyph: String
    let color: Color
    let title: String
    var tip: String? = nil
    let doc: String
    @Binding var isOn: Bool
    var onChange: () -> Void = {}

    @State private var showDoc = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                GlyphTile(glyph: glyph, color: color)
                Text(title).font(.system(size: 12.5))
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { showDoc.toggle() }
                } label: {
                    Text("ⓘ").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(doc)
                Spacer(minLength: 6)
                Toggle("", isOn: $isOn)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .tint(color)
            }
            if let tip {
                Text(tip)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 30)
            }
            if showDoc {
                Text(doc)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 30)
                    .padding(.top, 1)
            }
        }
        .onChange(of: isOn) { _ in onChange() }
    }
}

// MARK: - 主界面

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var watcher: Watcher
    @ObservedObject private var lang = Lang.shared
    @ObservedObject private var updater = UpdateChecker.shared

    enum Tab: String, CaseIterable, Identifiable {
        case presets = "档位"
        case switches = "特性"
        case tone = "色调"
        case brightness = "亮度"
        case eye = "护眼加强"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .presets
    @State private var savedName = ""
    @State private var toast = ""
    @State private var toastWork: DispatchWorkItem?
    @State private var showReleaseNotes = false

    var body: some View {
        VStack(spacing: 0) {
            header
            tabBar.padding(.horizontal, 14).padding(.top, 8)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    switch tab {
                    case .presets: presetsTab
                    case .switches: switchesTab
                    case .tone: toneTab
                    case .brightness: brightnessTab
                    case .eye: eyeTab
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 18)
            }
            Divider().opacity(0.6)
            footer
        }
        .frame(width: 380, height: 600)
        .background(
            ZStack {
                GlassBackground()                 // 背后真实高斯模糊（透出桌面/后台窗口）
                Rectangle().fill(.ultraThinMaterial)
                Color.white.opacity(0.10)         // 10% 透明磨砂罩层
            }
        )
        .tint(brand)
        .overlay(alignment: .bottom) { toastView }
        .sheet(isPresented: $showReleaseNotes) {
            ReleaseNotesView()
        }
        .onAppear {
            Reminder.shared.configure(on: store.settings.breakOn, intervalMin: store.settings.breakIntervalMin)
            updater.autoCheckIfNeeded()
        }
    }

    // MARK: 顶栏

    private var header: some View {
        HStack(spacing: 10) {
            AppMark(size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text("EyeComfort").font(.system(size: 14, weight: .semibold))
                Text(L("护眼显示调节")).font(.system(size: 10.5)).foregroundStyle(.secondary)
            }
            Spacer()
            Menu {
                ForEach(Lang.Code.allCases) { c in
                    Button {
                        lang.code = c
                    } label: {
                        if c == lang.code { Text("✓ \(c.label)") } else { Text(c.label) }
                    }
                }
            } label: {
                Text(lang.code.label)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(L("语言"))
            HStack(spacing: 5) {
                Circle()
                    .fill(watcher.running ? Color.green : Color.secondary.opacity(0.5))
                    .frame(width: 6, height: 6)
                Text(L(watcher.running ? "看护中" : "已停止"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(watcher.running ? .primary : .secondary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color.primary.opacity(0.06)))
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
    }

    private var tabBar: some View {
        HStack(spacing: 3) {
            ForEach(Tab.allCases) { t in
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { tab = t }
                } label: {
                    Text(L(t.rawValue))
                        .font(.system(size: 11.5, weight: tab == t ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(tab == t ? Color.white : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(tab == t ? brand : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.06)))
    }

    // MARK: 档位

    private var presetsTab: some View {
        VStack(spacing: 10) {
            Card(L("现成档位"), hint: L("点一下整套套用")) {
                VStack(spacing: 2) {
                    ForEach(Array(store.allProfiles.enumerated()), id: \.element.id) { idx, p in
                        presetRow(p)
                        if idx < store.allProfiles.count - 1 {
                            Divider().opacity(0.5).padding(.leading, 31)
                        }
                    }
                }
            }
            Card(L("把我的设置存成档位"), hint: L("以后一键切回")) {
                HStack(spacing: 6) {
                    TextField(L("起个名字，例如：晚上看文档"), text: $savedName)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                    Button(L("保存")) { saveCustom() }
                        .controlSize(.small)
                        .buttonStyle(.borderedProminent)
                        .disabled(savedName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            noteBox(L("档位 = 一整套现成的调好的参数（开关 + 色调 + 亮度）。点一下整套恢复，不用一个个拖。自己调顺眼后，在上面起个名字存下来。"))
        }
    }

    private func presetRow(_ p: Profile) -> some View {
        let selected = store.settings == p.settings
        let custom = store.customProfiles.contains { $0.name == p.name }
        return HStack(spacing: 6) {
            Button {
                store.settings = p.settings
                Applier.apply(p.settings)
                flash(L("已应用：%@", presetName(p)))
            } label: {
                HStack(spacing: 9) {
                    GlyphTile(glyph: selected ? "✓" : "○", color: selected ? brand : Color.secondary, size: 22)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(presetName(p))
                            .font(.system(size: 12.5, weight: selected ? .semibold : .regular))
                            .foregroundStyle(.primary)
                        Text(p.summary)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 5)
                .padding(.horizontal, 4)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(selected ? brand.opacity(0.09) : Color.clear)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if custom {
                Button {
                    store.deleteCustomProfile(p.name)
                    flash(L("已删除档位：%@", presetName(p)))
                } label: {
                    Text("✕").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L("删除这个自定义档位"))
            }
        }
    }

    private func presetName(_ p: Profile) -> String {
        let builtinNames = ["出厂默认", "温和模式", "标准模式"]
        return builtinNames.contains(p.name) ? L(p.name) : p.name
    }

    private func saveCustom() {
        let n = savedName.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return }
        store.saveCustomProfile(name: n)
        savedName = ""
        flash(L("已保存档位：%@", n))
    }

    // MARK: 特性开关（UI 语义：打开 = 关闭该系统特性；默认全部未处理 = 系统原样）

    private var switchesTab: some View {
        VStack(spacing: 10) {
            Card(L("关闭原厂特性"), hint: L("打开 = 关掉它，自己动手一项项来")) {
                VStack(spacing: 9) {
                    ToggleRow(glyph: "▦", color: gDeep, title: L(ParamDoc.switchTitle("dither")),
                              tip: ParamDoc.switchStatus("dither", on: store.settings.offDither),
                              doc: L(ParamDoc.switchDocs["dither"]!.detail),
                              isOn: $store.settings.offDither,
                              onChange: applyNow)
                    Divider().opacity(0.5)
                    ToggleRow(glyph: "☀", color: gLeaf, title: L(ParamDoc.switchTitle("brightComp")),
                              tip: ParamDoc.switchStatus("brightComp", on: store.settings.offBrightnessComp),
                              doc: L(ParamDoc.switchDocs["brightComp"]!.detail),
                              isOn: $store.settings.offBrightnessComp,
                              onChange: applyNow)
                    Divider().opacity(0.5)
                    ToggleRow(glyph: "◐", color: gTeal, title: L(ParamDoc.switchTitle("tempComp")),
                              tip: ParamDoc.switchStatus("tempComp", on: store.settings.offTempComp),
                              doc: L(ParamDoc.switchDocs["tempComp"]!.detail),
                              isOn: $store.settings.offTempComp,
                              onChange: applyNow)
                    Divider().opacity(0.5)
                    ToggleRow(glyph: "▢", color: gMint, title: L(ParamDoc.switchTitle("uniformity")),
                              tip: ParamDoc.switchStatus("uniformity", on: store.settings.offUniformity),
                              doc: L(ParamDoc.switchDocs["uniformity"]!.detail),
                              isOn: $store.settings.offUniformity,
                              onChange: applyNow)
                }
            }
            if !Framebuffer.available {
                noteBox(L("硬件不支持提示：这台 Mac 没有可调的底层显示开关（当前只在 Apple 芯片 Mac 上可用）。其余功能照常使用。"))
            }
            let openedCount = [store.settings.offDither, store.settings.offBrightnessComp,
                               store.settings.offTempComp, store.settings.offUniformity].filter { $0 }.count
            HStack(spacing: 6) {
                Text(openedCount == 4 ? "✓" : "·")
                    .font(.system(size: 11))
                Text(openedCount == 4
                     ? L("四项全部关闭 ✓ 原厂那几层自动处理都拿掉了，画面最稳定。")
                     : L("这四项出厂默认都开着。自己动手打开右侧开关 = 关掉它（已关 %d/4 项）。", openedCount))
                    .font(.system(size: 10.5))
                    .foregroundStyle(openedCount == 4 ? brand : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: 色调

    /// BetterDisplay 是否在运行（bundle id 实测：pro.betterdisplay.BetterDisplay）
    private var bdRunning: Bool {
        NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == "pro.betterdisplay.BetterDisplay" }
    }

    private var toneTab: some View {
        VStack(spacing: 10) {
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        GlyphTile(glyph: "◈", color: brand)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(L("手动调色调")).font(.system(size: 12.5, weight: .medium))
                            Text(L("打开后才生效")).font(.system(size: 10.5)).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 6)
                        Toggle("", isOn: $store.settings.toneEngineOn)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.mini)
                    }
                    if !store.settings.toneEngineOn {
                        HStack(alignment: .top, spacing: 6) {
                            Text("!")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(brand)
                                .frame(width: 15, height: 15)
                                .background(Circle().fill(brand.opacity(0.16)))
                            Text(bdRunning
                                 ? L("现在是关着的：色调由 BetterDisplay 负责。想用本应用的调色，请先退出 BetterDisplay 再打开上面的开关（两个同时改会打架）。")
                                 : L("现在是关着的：拖下面的滑块只会记住数值，屏幕不会变。想真的调屏幕，打开上面的开关即可。"))
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(brand.opacity(0.09)))
                    }
                }
            }
            .onChange(of: store.settings.toneEngineOn) { _ in
                Applier.apply(store.settings)
            }

            if store.settings.toneEngineOn {
                HStack(alignment: .top, spacing: 6) {
                    Text(bdRunning ? "!" : "✓")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(bdRunning ? .orange : brand)
                        .frame(width: 15, height: 15)
                        .background(Circle().fill((bdRunning ? Color.orange : brand).opacity(0.16)))
                    Text(bdRunning
                         ? L("已启用，但 BetterDisplay 也在运行：两边会互相覆盖画面。要调色请先退出 BetterDisplay，否则拖了可能又弹回去。")
                         : L("已启用：现在拖滑块立即改屏幕。画面发灰或颜色怪，点下面「回到中性」一键恢复。"))
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill((bdRunning ? Color.orange : brand).opacity(0.08)))

                Card(L("调色安全阀"), hint: L("觉得画面发灰/颜色怪就点这里")) {
                    Button {
                        var s = store.settings
                        s.contrast = 0; s.gamma = 0; s.filterHighlight = 1.0
                        s.temperature = 0; s.bGamma = 0; s.rGamma = 0; s.gGamma = 0
                        s.saturation = 1.0; s.filterShadow = 0
                        store.settings = s
                        Applier.apply(s)
                        flash(L("已回到中性（原样）"))
                    } label: {
                        HStack(spacing: 6) {
                            Text("↺").font(.system(size: 12, weight: .semibold))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(L("回到中性（不改亮度）")).font(.system(size: 12))
                                Text(L("所有色彩参数清零，画面先恢复正常")).font(.system(size: 10.5)).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.primary)
                }
            }

            Card(L("鲜艳度（随时生效）"), hint: L("真去色 / 加艳，不改变明暗")) {
                VStack(spacing: 12) {
                    toneSlider("saturation", glyph: "◈", color: gLeaf, title: L("鲜艳度（饱和度）"),
                               range: 0.0...1.5, value: $store.settings.saturation, fmt: { String(format: "%.2f", $0) },
                               alwaysOn: true)
                }
            }
            Card(L("色彩参数"), hint: store.settings.toneEngineOn ? L("拖动立即生效") : L("现在拖动只是保存，不会改屏幕")) {
                VStack(spacing: 12) {
                    toneSlider("contrast", glyph: "◐", color: gDeep, title: L("对比度"),
                               range: -0.9...0.9, value: $store.settings.contrast, fmt: { String(format: "%+.2f", $0) })
                    toneSlider("filterHighlight", glyph: "◒", color: gLeaf, title: L("白色柔化（高光）"),
                               range: 0.30...1.0, value: $store.settings.filterHighlight, fmt: { String(format: "%.2f", $0) })
                    toneSlider("gamma", glyph: "◑", color: gTeal, title: L("整体明暗（中间调）"),
                               range: -0.8...0.8, value: $store.settings.gamma, fmt: { String(format: "%+.2f", $0) })
                    toneSlider("temperature", glyph: "☀", color: brand, title: L("冷暖（色温）"),
                               range: -0.5...0.5, value: $store.settings.temperature, fmt: { String(format: "%+.2f", $0) })
                    toneSlider("bGamma", glyph: "B", color: gMint, title: L("加蓝（去白底泛红）"),
                               range: -0.5...0.5, value: $store.settings.bGamma, fmt: { String(format: "%+.2f", $0) })
                    toneSlider("filterShadow", glyph: "◕", color: gDeep, title: L("暗部提亮"),
                               range: 0.0...1.0, value: $store.settings.filterShadow, fmt: { String(format: "%.2f", $0) })
                }
            }
        }
    }

    private func toneSlider(_ key: String, glyph: String, color: Color, title: String,
                            range: ClosedRange<Double>, value: Binding<Double>,
                            fmt: @escaping (Double) -> String, alwaysOn: Bool = false) -> some View {
        let d = ParamDoc.toneDocs.first { $0.key == key }!
        return ParamSlider(glyph: glyph, color: color, title: title, range: range, value: value,
                           format: fmt, tip: L(d.tip), doc: L(d.detail), enabled: true,
                           onChange: alwaysOn ? applyNow : applyIfTone)
    }

    // MARK: 亮度

    private var brightnessTab: some View {
        VStack(spacing: 10) {
            Card(L("屏幕亮度"), hint: L("和 F1/F2 同一条通道")) {
                VStack(spacing: 11) {
                    ParamSlider(glyph: "☀", color: gLeaf, title: L("屏幕亮度（硬件背光）"), range: 0.0...1.0,
                                value: $store.settings.hardwareBrightness,
                                format: { String(format: "%.0f%%", $0 * 100) },
                                tip: L("和按 F1/F2 调的是同一档，最常用"),
                                onChange: applyNow)
                    ParamSlider(glyph: "◐", color: gDeep, title: L("再暗一点（软件压暗）"), range: 0.2...1.0,
                                value: $store.settings.softwareDim,
                                format: { String(format: "%.0f%%", $0 * 100) },
                                tip: L("只压画面亮度、不降硬件背光：低亮度想避开 PWM 频闪时最有用"),
                                onChange: applyNow)
                }
            }
            Card(L("恢复"), hint: L("底层开关保持不动")) {
                Button {
                    var s = EyeSettings.factory
                    s.offDither = store.settings.offDither
                    s.offBrightnessComp = store.settings.offBrightnessComp
                    s.offTempComp = store.settings.offTempComp
                    s.offUniformity = store.settings.offUniformity
                    store.settings = s
                    Applier.apply(s)
                    flash(L("已恢复出厂观感"))
                } label: {
                    HStack(spacing: 6) {
                        Text("↺").font(.system(size: 12, weight: .semibold))
                        Text(L("恢复默认（出厂观感）")).font(.system(size: 12))
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
            }
            noteBox(L("实际观感 = 硬件背光 × 软件调暗。软件调暗改的是画面像素，适合不想再压硬件背光的时候用。"))
        }
    }

    // MARK: 护眼

    private var eyeTab: some View {
        VStack(spacing: 10) {
            Card(L("PWM 频闪保护"), hint: L("低亮度时不让背光降太低")) {
                VStack(spacing: 11) {
                    ParamSlider(glyph: "▣", color: gDeep, title: L("最低硬件亮度（PWM 下限）"), range: 0.0...0.6,
                                value: $store.settings.pwmFloor,
                                format: { $0 <= 0.001 ? L("关") : String(format: "%.0f%%", $0 * 100) },
                                tip: L("向右提高：背光保底越足、越不容易频闪，暗度靠软件压\n向左降低：背光可以降得更低、省电；低亮度时频闪风险回升"),
                                onChange: applyNow)
                    HStack(spacing: 6) {
                        Text("·").font(.system(size: 11))
                        Text(L("现在硬件背光 %@，软件调暗 %@", String(format: "%.0f%%", store.settings.effectiveHardware * 100), String(format: "%.0f%%", store.settings.effectiveDim * 100)))
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.leading, 4)
                }
            }
            Card(L("阅读模式"), hint: L("想更安静地看长文时用")) {
                VStack(spacing: 9) {
                    ToggleRow(glyph: "◑", color: gTeal, title: L("黑白阅读（真去色）· 实验"),
                              tip: L("⚠️ 还不稳定：可能过一会儿自动恢复彩色，重新打开开关即可；长文阅读更不刺眼"),
                              doc: L("把屏幕真正变成黑白（合成器滤镜去色，不是把画面压灰）。适合看长文、写稿；也可以在「色调」页把鲜艳度拉到最左达到同样效果。⚠️ 这个功能还在优化中：屏幕休眠、锁屏或系统切换界面后，有可能自动恢复成彩色，需要再点一下开关。"),
                              isOn: $store.settings.grayscale, onChange: applyNow)
                    Divider().opacity(0.5)
                    ParamSlider(glyph: "▤", color: gMint, title: L("低色阶（减少色阶）"), range: 0...32,
                                value: Binding(
                                    get: { Double(store.settings.quantizeLevels) },
                                    set: { store.settings.quantizeLevels = Int($0.rounded()) }),
                                format: { $0 < 1 ? L("关") : String(format: "%.0f 阶", $0) },
                                tip: L("向右：色阶越少、画面越素、越不刺眼\n向左：色阶越多、过渡越细腻；到 0 = 关闭"),
                                onChange: applyNow)
                }
            }
            Card(L("定时护眼"), hint: L("到点自动变暖 + 变暗")) {
                VStack(spacing: 9) {
                    ToggleRow(glyph: "☾", color: brand, title: L("夜间自动变暖变暗"),
                              tip: L("到了设定时间自动切到夜间观感，白天自动恢复"),
                              doc: L("晚上自动把色温调暖、亮度按比例压低；白天恢复成你原来的设置。"),
                              isOn: $store.settings.nightOn, onChange: applyNow)
                    Divider().opacity(0.5)
                    HStack(spacing: 8) {
                        Text(L("开始")).font(.system(size: 11)).foregroundStyle(.secondary)
                        Picker("", selection: $store.settings.nightStartHour) {
                            ForEach(0..<24, id: \.self) { h in Text(String(format: "%02d:00", h)).tag(h) }
                        }.labelsHidden().controlSize(.small).frame(width: 82)
                        Text(L("结束")).font(.system(size: 11)).foregroundStyle(.secondary)
                        Picker("", selection: $store.settings.nightEndHour) {
                            ForEach(0..<24, id: \.self) { h in Text(String(format: "%02d:00", h)).tag(h) }
                        }.labelsHidden().controlSize(.small).frame(width: 82)
                        Spacer()
                    }
                    ParamSlider(glyph: "☀", color: gLeaf, title: L("夜间亮度比例"), range: 0.3...1.0,
                                value: $store.settings.nightDim,
                                format: { String(format: "%.0f%%", $0 * 100) },
                                tip: L("向右：夜间更亮、看得清\n向左：夜间更暗、更不刺眼（亮度 = 当前亮度 × 这个比例）"),
                                onChange: applyIfNight)
                    ParamSlider(glyph: "◐", color: brand, title: L("夜间变暖幅度"), range: 0.0...0.4,
                                value: $store.settings.nightWarm,
                                format: { String(format: "%+.2f", $0) },
                                tip: L("向右：夜间更暖更黄、蓝光更少\n向左：夜间更接近白天的颜色"),
                                onChange: applyIfNight)
                }
            }
            Card(L("用眼休息提醒"), hint: L("每看一段时间提醒你抬头")) {
                VStack(spacing: 9) {
                    ToggleRow(glyph: "◷", color: gTeal, title: L("定期提醒休息"),
                              tip: L("每过一段时间发一条系统通知；从打开起算"),
                              doc: L("每隔设定分钟数提醒你抬头看远处、眨眨眼（20-20-20 法则）。"),
                              isOn: $store.settings.breakOn, onChange: restartBreakTimer)
                    if store.settings.breakOn {
                        ParamSlider(glyph: "◔", color: gDeep, title: L("提醒间隔（分钟）"), range: 5...120,
                                    value: Binding(
                                        get: { Double(store.settings.breakIntervalMin) },
                                        set: { store.settings.breakIntervalMin = Int($0.rounded()) }),
                                    format: { String(format: "%.0f 分钟", $0) },
                                    tip: L("向右：间隔更长、提醒更少\n向左：提醒更频繁（一般 20 分钟比较合适）"),
                                    onChange: restartBreakTimer)
                    }
                }
            }
            noteBox(L("护眼的几个常见问题里，PWM 频闪、时间抖动和硬件亮度锁在一起：把「最低硬件亮度（PWM 下限）」设成 30%～40%，再想往暗里调就交给「软件压暗」去压画面像素。"))
        }
    }

    private func applyIfNight() {
        if store.settings.nightOn { applyNow() }
    }

    /// 打开/改间隔后重新开始计时（每 tick 调用 Reminder.shared）
    private func restartBreakTimer() {
        Reminder.shared.configure(on: store.settings.breakOn, intervalMin: store.settings.breakIntervalMin)
    }

    // MARK: 底部

    private var footer: some View {
        HStack(spacing: 8) {
            AutoStartToggle()
            Spacer()
            Button {
                showReleaseNotes = true
            } label: {
                if updater.hasUpdate {
                    HStack(spacing: 4) {
                        Circle().fill(Color(red: 0.10, green: 0.66, blue: 0.42)).frame(width: 6, height: 6)
                        Text(L("版本说明")).font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Color(red: 0.10, green: 0.66, blue: 0.42))
                } else {
                    Text(L("版本说明")).font(.system(size: 12))
                }
            }
            .controlSize(.small)
            .buttonStyle(.borderless)
            .foregroundStyle(updater.hasUpdate ? Color(red: 0.10, green: 0.66, blue: 0.42) : Color.secondary)
            .help(updater.hasUpdate ? L("有新版本可用，点开查看") : "")
            Button(L("退出")) { NSApp.terminate(nil) }
                .controlSize(.small)
                .buttonStyle(.bordered)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }

    @ViewBuilder
    private var toastView: some View {
        if !toast.isEmpty {
            HStack(spacing: 5) {
                Text("✓").font(.system(size: 10, weight: .bold))
                Text(toast).font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.black.opacity(0.80)))
            .padding(.bottom, 46)
            .transition(.opacity)
        }
    }

    private func noteBox(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 10.5))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }

    // MARK: 逻辑辅助

    private func doc(_ key: String) -> String? {
        ParamDoc.toneDocs.first { $0.key == key }?.detail
    }

    private func bind(_ get: Bool, _ set: @escaping (Bool) -> Void) -> Binding<Bool> {
        Binding(get: { get }, set: { set($0) })
    }

    private func applyNow() {
        Applier.apply(store.settings)
    }

    private func applyIfTone() {
        if store.settings.toneEngineOn { Applier.apply(store.settings) }
    }

    private func flash(_ s: String) {
        toastWork?.cancel()
        withAnimation(.easeOut(duration: 0.15)) { toast = s }
        let w = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.25)) {
                if toast == s { toast = "" }
            }
        }
        toastWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: w)
    }
}

// MARK: - 自启开关（独立视图，避免频繁刷新主界面）

struct AutoStartToggle: View {
    @State private var on = LaunchAgent.isEnabled
    var body: some View {
        Toggle(L("开机自动恢复"), isOn: $on)
            .toggleStyle(.checkbox)
            .controlSize(.small)
            .font(.system(size: 11.5))
            .onChange(of: on) { v in
                LaunchAgent.set(v)
                on = LaunchAgent.isEnabled
            }
    }
}

// MARK: - 用眼休息提醒

final class Reminder: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Reminder()
    private var timer: Timer?
    var on = false
    var intervalMin = 20

    func configure(on: Bool, intervalMin: Int) {
        self.on = on
        self.intervalMin = max(1, intervalMin)
        timer?.invalidate(); timer = nil
        guard on else { return }
        // 通知授权（首次会弹系统提示；拒绝也没关系，只是不弹通知）
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        DispatchQueue.main.async {
            let t = Timer.scheduledTimer(withTimeInterval: Double(self.intervalMin) * 60, repeats: true) { [weak self] _ in
                self?.fire()
            }
            RunLoop.main.add(t, forMode: .common)   // .common：拖动滑条 / 菜单打开时也不停
            self.timer = t
        }
    }

    func fire() {
        guard on else { return }
        let c = UNMutableNotificationContent()
        c.title = L("休息一下眼睛")
        c.body = L("看了一会儿屏幕了，抬头看看远处、眨眨眼，休息 20 秒。")
        c.sound = .default
        let r = UNNotificationRequest(identifier: "eyecomfort.break", content: c, trigger: nil)
        UNUserNotificationCenter.current().add(r)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                               withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

// MARK: - 档位摘要

extension Profile {
    var summary: String {
        let s = settings
        return L("亮度 %.0f%% · 高光 %.2f · 色温 %+.2f · 饱和 %.2f",
                 s.hardwareBrightness * 100, s.filterHighlight, s.temperature, s.saturation)
    }
}


// MARK: - 版本说明

struct ReleaseNotesView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var lang = Lang.shared
    @ObservedObject private var updater = UpdateChecker.shared
    @ObservedObject private var downloader = UpdateDownloader.shared

    private struct Note: Identifiable {
        let id = UUID()
        let version: String
        let date: String
        let items: [String]
    }

    private let notes: [Note] = [
        Note(version: "v1.8", date: "2026-12-19", items: [
            "新增「检查更新」：打开面板时后台自动去 GitHub 看一眼有没有新版（不登录、不上传任何本机信息）；有新版时底栏「版本说明」会变绿加粗带绿点，已是最新版就保持灰色。",
            "版本说明页顶部新增更新提示条：有新版时直接显示新版本号与这次更新了什么，可一键把安装包下载到「下载」文件夹并打开，拖进「应用程序」即完成升级（不改动已装文件，不需要管理员密码）。",
            "没有新版或网络不通时不打扰：显示「已是最新版本」，网络失败仅提示可稍后再试，不影响其他功能。",
        ]),
        Note(version: "v1.7", date: "2026-12-19", items: [
            "版本说明里新增「联系作者」与作者信息：作者 Allen，邮箱 MM70000@qq.com（点邮箱即可直接发信）。",
            "修复其他小问题，继续打磨使用体验。",
        ]),
        Note(version: "v1.6", date: "2026-12-18", items: [
            "「黑白阅读」改为合成器滤镜真去色：整屏真的变黑白（鲜艳度拉到 0 也是同一条通道，真去色、不再泛白）。⚠️ 说明：这个功能目前还是实验性的——屏幕休眠、锁屏或系统切换界面后，有可能自动恢复成彩色，再点一下开关即可（我们仍在继续优化）。",
            "修复「鲜艳度（饱和度）」只是泛白的问题：旧公式把白色也往下压，看起来发灰。现在真的增减颜色浓淡：0 = 全黑白，1.0 = 原样，越大越艳，不改变明暗。",
            "鲜艳度滑块挪到「色调」页顶部单独一张卡片，不打开「手动调色调」开关也随时生效。",
            "黑白阅读 / 鲜艳度在屏幕休眠、锁屏再回来后会失效（系统会悄悄撤掉合成器滤镜）：已加唤醒、解锁自动重建，但目前仍不稳定，偶尔仍会恢复彩色——遇到时重新点一下开关即可。",
            "护眼加强页所有滑块（PWM 下限 / 低色阶 / 夜间亮度 / 夜间变暖 / 提醒间隔）补上「向左 / 向右」各有什么用的说明（中 / 英 / 日三语）。",
            "修复上一版启动即闪退的问题（翻译表里同一条文案写了两遍，切到非中文语言时一查表就崩）。",
        ]),
        Note(version: "v1.5", date: "2026-12-18", items: [
            "新增「护眼加强」页签：把 BetterDisplay 里最常用的护眼项做成友好入口（PWM 最低硬件亮度下限、真·软件调暗可到全黑、灰度/低色阶阅读、定时夜间变暖变暗、用眼休息提醒）。",
            "「再暗一点（软件压暗）」改成真的软件调暗：只压画面像素、不再降硬件背光；可一路压到全黑。",
            "兼容性说明：界面与亮度/色调/护眼功能支持 macOS 12 及以上（Intel 与 Apple 芯片通用）；四个底层显示开关仅在 Apple 芯片 Mac 内置屏上可用，Intel 机型会给出提示、其余功能照常。",
        ]),
        Note(version: "v1.4", date: "2026-12-18", items: [
            "新增语言切换（中文 / English / 日本語）：面板右上角选择，立即生效并记住你的选择。",
            "界面、四个开关的说明、色调参数说明、版本说明全部提供英文与日文翻译。",
        ]),
        Note(version: "v1.3", date: "2026-12-16", items: [
            "修复：退出 BetterDisplay 后屏幕仍残留它写入的色彩曲线（白色发亮/发灰）——现在 EyeComfort 在启动、退出、每 20 秒巡检时，只要「手动调色调」是关着的，就自动把屏幕色彩还原成原样。",
            "实测：人为写入一条残留曲线后启动 EyeComfort，屏幕自动恢复原样；四个开关全部关闭（GPU 抖动 / 亮度补偿 / 色温补偿 / 屏幕均匀性）。",
        ]),
        Note(version: "v1.2", date: "2026-12-16", items: [
            "四个开关改为「自己动手打开」：默认全部未处理（系统原样）；右侧开关打开 = 关掉该项原厂处理，如「关闭 GPU 抖动」「关闭亮度补偿」「关闭色温补偿」「关闭屏幕均匀性」。",
            "每项开关下方直接显示当前结果（已关闭 ✓ 护眼已生效 / 系统原样还开着）；底部显示「已关 X/4 项」，四项全关后显示达标提示。",
            "开关可来回切：关掉开关即恢复该系统原厂开着，界面和屏幕始终一致，不会偷偷背着你改。",
            "保留 v1.1 的白色柔化修复（不再一片灰白）和「回到中性」安全阀；用户已有配置自动保留，屏幕状态不变。",
        ]),
        Note(version: "v1.1", date: "2026-12-16", items: [
            "修复「点手动调色调后整屏一片灰白」：白色柔化（高光）的算法按 BetterDisplay 实测曲线重写，现在 0.596 只是轻轻柔化（纯白 255→253），不再把白色压成中灰。",
            "新增「调色安全阀」：打开手动色调后出现「回到中性（不改亮度）」按钮，色彩参数拖乱时一键清零恢复，不用逐个拖回。",
            "色调页会检测 BetterDisplay 是否在运行：在运行时橙色提醒「两边会互相覆盖，要调色请先退出 BetterDisplay」。",
            "退出 BetterDisplay 后也能用本应用的色调滑块调回来（白色柔化可一路调回 1.00 = 不处理）。",
            "修复自定义档位重启后丢失的问题。",
            "新增默认亮度 +2 格（0.525 = 0.40 + 2×0.0625）与自动化自检（无 BetterDisplay / Stillcolor 环境下四个开关、亮度、色调均可保持）。",
        ]),
        Note(version: "v1.0", date: "2026-12-16", items: [
            "首个版本：菜单栏常驻（绿色太阳图标）、四页签界面（档位 / 特性 / 色调 / 亮度）。",
            "四个底层开关（GPU 抖动 / 亮度补偿 / 色温补偿 / 屏幕均匀性）：默认全部关闭，每个开关下方直接显示「当前已关闭 ✓ 护眼推荐」。",
            "硬件亮度（和 F1/F2 同一条通道）、软件再压暗。",
            "绿色磨砂玻璃界面、绿色系图标。",
        ]),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L("版本说明")).font(.system(size: 15, weight: .semibold))
                Spacer()
                Button(L("关闭")) { dismiss() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider().opacity(0.5)

            updateBanner
                .padding(.horizontal, 18)
                .padding(.top, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(notes) { n in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 7) {
                                Text(n.version)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(Capsule().fill(Color(red: 0.10, green: 0.66, blue: 0.42)))
                                Text(n.date).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            ForEach(Array(n.items.enumerated()), id: \.offset) { i, t in
                                HStack(alignment: .top, spacing: 6) {
                                    Text("•").font(.system(size: 11)).foregroundStyle(.secondary)
                                    Text(L(t))
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        if n.version != notes.last?.version {
                            Divider().opacity(0.4)
                        }
                    }
                    // 联系作者 / 作者信息
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text("✉").font(.system(size: 12))
                            Text(L("联系作者")).font(.system(size: 12.5, weight: .semibold))
                        }
                        HStack(spacing: 4) {
                            Text(L("作者")).font(.system(size: 11.5)).foregroundStyle(.secondary)
                            Text("Allen").font(.system(size: 11.5, weight: .medium))
                        }
                        HStack(spacing: 4) {
                            Text(L("邮箱")).font(.system(size: 11.5)).foregroundStyle(.secondary)
                            Button {
                                if let url = URL(string: "mailto:MM70000@qq.com") { NSWorkspace.shared.open(url) }
                            } label: {
                                Text("MM70000@qq.com")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color(red: 0.10, green: 0.66, blue: 0.42))
                            }
                            .buttonStyle(.plain)
                            .help(L("点一下给作者发邮件"))
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(red: 0.10, green: 0.66, blue: 0.42).opacity(0.09))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(red: 0.10, green: 0.66, blue: 0.42).opacity(0.25), lineWidth: 0.6)
                    )
                    Text(L("配置文件位置：~/Library/Application Support/EyeComfort/"))
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
                .padding(18)
            }
        }
        .frame(width: 440, height: 520)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear { updater.check(silent: true) }
    }

    // MARK: 更新提示条

    private let brandGreen = Color(red: 0.10, green: 0.66, blue: 0.42)

    @ViewBuilder
    private var updateBanner: some View {
        switch updater.state {
        case .available(let info):
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text("↑").font(.system(size: 12, weight: .bold))
                    Text(L("发现新版本 %@（当前 %@）", AppVersion.display(info.tag), updater.currentVersion))
                        .font(.system(size: 12.5, weight: .semibold))
                    Spacer()
                }
                .foregroundStyle(brandGreen)
                let bullets = ReleaseNotesParser.bullets(from: info.body, lang: lang.code.rawValue)
                if !bullets.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("这次更新了什么")).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                        ForEach(Array(bullets.prefix(6).enumerated()), id: \.offset) { _, t in
                            HStack(alignment: .top, spacing: 5) {
                                Text("•").font(.system(size: 11)).foregroundStyle(.secondary)
                                Text(t).font(.system(size: 11)).foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                // 下载状态
                switch downloader.phase {
                case .downloading:
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: downloader.progress)
                            .progressViewStyle(.linear)
                        Text(L("正在下载安装包… %d%%", Int(downloader.progress * 100)))
                            .font(.system(size: 10.5)).foregroundStyle(.secondary)
                    }
                case .done(let path):
                    Text(L("已下载并打开：%@", (path as NSString).lastPathComponent))
                        .font(.system(size: 10.5)).foregroundStyle(brandGreen)
                    Text(L("把打开的窗口里的 EyeComfort 拖进「应用程序」，选择「替换」即可完成升级。"))
                        .font(.system(size: 10.5)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                case .failed(let msg):
                    Text(L("下载失败：%@。可点「去 GitHub 下载」手动下载。", msg))
                        .font(.system(size: 10.5)).foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                case .idle:
                    HStack(spacing: 8) {
                        Button {
                            downloader.downloadAndOpen(info)
                        } label: {
                            Text(L("下载并升级")).font(.system(size: 11.5, weight: .medium))
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .tint(brandGreen)
                        .disabled(info.dmgURL.isEmpty)
                        Button {
                            if let u = URL(string: info.htmlURL) { NSWorkspace.shared.open(u) }
                        } label: {
                            Text(L("去 GitHub 下载")).font(.system(size: 11.5))
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        Spacer()
                    }
                    Text(L("点「下载并升级」会把安装包存到「下载」文件夹并自动打开，拖进「应用程序」替换旧版即可。不会改动已安装的文件，也不需要管理员密码。"))
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(brandGreen.opacity(0.10)))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(brandGreen.opacity(0.30), lineWidth: 0.6))

        case .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L("正在检查更新…")).font(.system(size: 11.5)).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.04)))

        case .upToDate:
            HStack(spacing: 6) {
                Text("✓").font(.system(size: 11, weight: .bold)).foregroundStyle(brandGreen)
                Text(L("已是最新版本（%@）", updater.currentVersion)).font(.system(size: 11.5)).foregroundStyle(.secondary)
                Spacer()
                Button {
                    updater.check()
                } label: {
                    Text(L("再查一次")).font(.system(size: 10.5))
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.04)))

        case .failed:
            HStack(spacing: 6) {
                Text("!").font(.system(size: 11, weight: .bold)).foregroundStyle(.orange)
                Text(L("检查更新失败（网络可能不通），不影响其他功能，可稍后再试。")).font(.system(size: 11.5)).foregroundStyle(.secondary)
                Spacer()
                Button {
                    updater.check()
                } label: {
                    Text(L("重试")).font(.system(size: 10.5))
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.orange.opacity(0.08)))

        case .idle:
            HStack(spacing: 6) {
                Spacer()
                Button {
                    updater.check()
                } label: {
                    Text(L("检查更新")).font(.system(size: 11.5))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Spacer()
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.primary.opacity(0.10), lineWidth: 0.6))
        }
    }
}
