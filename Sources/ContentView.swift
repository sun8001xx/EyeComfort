import SwiftUI
import AppKit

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

    enum Tab: String, CaseIterable, Identifiable {
        case presets = "档位"
        case switches = "特性"
        case tone = "色调"
        case brightness = "亮度"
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
                        .font(.system(size: 12, weight: tab == t ? .semibold : .regular))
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
            .onChange(of: store.settings.toneEngineOn) { on in
                if on { Applier.apply(store.settings) } else { ToneLUT.reset() }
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
                    toneSlider("saturation", glyph: "◈", color: gLeaf, title: L("鲜艳度（饱和度）"),
                               range: 0.0...1.5, value: $store.settings.saturation, fmt: { String(format: "%.2f", $0) })
                    toneSlider("filterShadow", glyph: "◕", color: gDeep, title: L("暗部提亮"),
                               range: 0.0...1.0, value: $store.settings.filterShadow, fmt: { String(format: "%.2f", $0) })
                }
            }
        }
    }

    private func toneSlider(_ key: String, glyph: String, color: Color, title: String,
                            range: ClosedRange<Double>, value: Binding<Double>,
                            fmt: @escaping (Double) -> String) -> some View {
        let d = ParamDoc.toneDocs.first { $0.key == key }!
        return ParamSlider(glyph: glyph, color: color, title: title, range: range, value: value,
                           format: fmt, tip: L(d.tip), doc: L(d.detail), enabled: true, onChange: applyIfTone)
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
                    ParamSlider(glyph: "◐", color: gDeep, title: L("再暗一点（软件压暗）"), range: 0.5...1.0,
                                value: $store.settings.softwareDim,
                                format: { String(format: "%.0f%%", $0 * 100) },
                                tip: L("硬件已调到最低还是嫌亮，再用这个往下压（会略损失对比度）"),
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
            noteBox(L("实际亮度 = 硬件背光 × 软件压暗。正常情况下只调硬件背光即可。"))
        }
    }

    // MARK: 底部

    private var footer: some View {
        HStack(spacing: 8) {
            AutoStartToggle()
            Spacer()
            Button(L("版本说明")) { showReleaseNotes = true }
                .controlSize(.small)
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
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

    private struct Note: Identifiable {
        let id = UUID()
        let version: String
        let date: String
        let items: [String]
    }

    private let notes: [Note] = [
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
    }
}
