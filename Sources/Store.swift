import Foundation
import AppKit

/// 持久化：当前设置 + 自定义档位 + 是否开机自启（存储于 Application Support/EyeComfort）。
final class Store: ObservableObject {
    static let shared = Store()

    private let dir: URL
    private let settingsURL: URL
    private let profilesURL: URL

    @Published var settings: EyeSettings = EyeSettings() {
        didSet { if !loading && oldValue != settings { save() } }
    }
    var dirPath: String { dir.path }
    @Published var customProfiles: [Profile] = []

    init(customDir: URL? = nil) {
        if let d = customDir {
            dir = d
        } else if let home = ProcessInfo.processInfo.environment["EYECOMFORT_HOME"] {
            // 测试用临时目录，避免动真实配置
            dir = URL(fileURLWithPath: home, isDirectory: true)
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            dir = support.appendingPathComponent("EyeComfort", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        settingsURL = dir.appendingPathComponent("config.json")
        profilesURL = dir.appendingPathComponent("profiles.json")
        load()
    }

    private var loading = false

    private func load() {
        loading = true
        defer { loading = false }
        if let data = try? Data(contentsOf: settingsURL),
           var s = try? JSONDecoder().decode(EyeSettings.self, from: data) {
            // v1.1 → v1.2：四开关改成「默认未处理，用户自己打开才关」；旧配置里已关着的四项迁回未处理
            if s.uiSwitchesV2 == nil {
                // 语义切换标记：旧版本配置的屏幕状态保持不变（原来已关的，界面上显示为已打开=已关闭）；
                // 新用户全新配置走 EyeSettings 默认值（四项 false = 未处理，自己打开才关）
                s.uiSwitchesV2 = true
            }
            loading = true
            settings = s
            loading = false
        }
        if let data = try? Data(contentsOf: profilesURL),
           let p = try? JSONDecoder().decode([Profile].self, from: data) {
            customProfiles = p
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(settings) { try? data.write(to: settingsURL, options: .atomic) }
        if let data = try? JSONEncoder().encode(customProfiles) { try? data.write(to: profilesURL, options: .atomic) }
    }

    func saveCustomProfile(name: String) {
        let p = Profile(name: name, settings: settings)
        customProfiles.removeAll { $0.name == name }
        customProfiles.append(p)
        save()
    }

    func deleteCustomProfile(_ name: String) {
        customProfiles.removeAll { $0.name == name }
        save()
    }

    var allProfiles: [Profile] { PresetCatalog.builtin + customProfiles }
}
