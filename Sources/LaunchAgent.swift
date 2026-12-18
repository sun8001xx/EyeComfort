import Foundation

/// 开机自启：仿 Stillcolor 用 LaunchAgent（RunAtLoad + open -a 自己）。
enum LaunchAgent {
    static let label = "com.eyecomfort.app.autostart"
    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }
    static var appPath: String {
        Bundle.main.bundlePath
    }

    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    static func set(_ enabled: Bool) {
        let fm = FileManager.default
        if enabled {
            try? fm.createDirectory(at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let plist: [String: Any] = [
                "Label": label,
                "ProgramArguments": ["/usr/bin/open", "-a", appPath],
                "RunAtLoad": true,
                "LimitLoadToSessionType": "Aqua",
            ]
            if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
                try? data.write(to: plistURL)
            }
            run(["launchctl", "bootstrap", "gui/\(getuid())", plistURL.path])
        } else {
            run(["launchctl", "bootout", "gui/\(getuid())/\(label)"])
            try? fm.removeItem(at: plistURL)
        }
    }

    private static func run(_ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = Array(args.dropFirst())
        try? p.run()
        p.waitUntilExit()
    }
}
