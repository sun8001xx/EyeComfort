import Foundation
import AppKit

/// 版本号比较（纯函数，可单测）。
enum AppVersion {
    /// "v1.8" / "1.8.0" → [1, 8, 0]
    static func parse(_ s: String) -> [Int] {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("v") || t.hasPrefix("V") { t.removeFirst() }
        // 去掉预发布后缀（-beta.1 之类）
        if let i = t.firstIndex(where: { !($0.isNumber || $0 == ".") }) { t = String(t[..<i]) }
        let parts = t.split(separator: ".").map { Int($0) ?? 0 }
        return parts.isEmpty ? [0] : parts
    }

    /// latest 是否比 current 新
    static func isNewer(_ latest: String, than current: String) -> Bool {
        let a = parse(latest), b = parse(current)
        let n = max(a.count, b.count)
        for i in 0..<n {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// "v1.8" → "1.8"（界面显示用）
    static func display(_ tag: String) -> String {
        var t = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("v") || t.hasPrefix("V") { t.removeFirst() }
        return t
    }
}

/// GitHub Release 里的一段信息（只留界面需要的字段）。
struct ReleaseInfo: Codable, Equatable {
    var tag: String          // "v1.8"
    var name: String
    var body: String         // 发行说明原文（Markdown）
    var dmgURL: String       // 安装包直链
    var dmgSize: Int64
    var htmlURL: String
}

/// 从发行说明里抽出「某个语言版本的更新要点」。发行说明按 中文 / English / 日本語 排，中间用 `---` 分隔。
enum ReleaseNotesParser {
    static func bullets(from body: String, lang: String) -> [String] {
        guard !body.isEmpty else { return [] }
        // 按分隔线切块
        let chunks = body.components(separatedBy: "\n---").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let marker: String
        switch lang {
        case "en": marker = "(English)"
        case "ja": marker = "（日本語）"
        default: marker = "下载"
        }
        let chunk = chunks.first { $0.contains(marker) } ?? chunks.first ?? body
        var out: [String] = []
        var inSection = false
        for raw in chunk.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("## ") {
                let low = line.lowercased()
                if low.contains("更新") || low.contains("what's new") || low.contains("what’s new") {
                    inSection = true
                } else if inSection {
                    inSection = false     // 遇到「温馨提醒」等下一节就停
                }
                continue
            }
            guard inSection else { continue }
            if line.hasPrefix("- ") {
                var t = String(line.dropFirst(2))
                t = t.replacingOccurrences(of: "**", with: "")
                t = t.trimmingCharacters(in: .whitespaces)
                if !t.isEmpty { out.append(t) }
            }
        }
        return out
    }
}

/// 检查更新：请求 GitHub 最新 Release，和本机版本比。只读，不登录、不上传任何信息。
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available(ReleaseInfo)
        case failed
    }

    @Published private(set) var state: State = .idle
    let currentVersion: String

    private let apiURL = URL(string: "https://api.github.com/repos/sun8001xx/EyeComfort/releases/latest")!
    private let cacheKey = "eyecomfort.update.cache"
    private let cacheTimeKey = "eyecomfort.update.time"
    private let cacheTTL: TimeInterval = 6 * 3600        // 6 小时内不重复查
    private var task: URLSessionDataTask?

    init(currentVersion: String? = nil) {
        let v = currentVersion
            ?? (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
            ?? "0"
        self.currentVersion = v
        loadCacheIfFresh()
    }

    var hasUpdate: Bool {
        if case .available = state { return true }
        return false
    }

    var latestInfo: ReleaseInfo? {
        if case .available(let i) = state { return i }
        return nil
    }

    /// 打开面板时调用：6 小时内查过就用缓存；没查过安静地查一次（失败不打扰）。
    func autoCheckIfNeeded() {
        let t = UserDefaults.standard.double(forKey: cacheTimeKey)
        if t > 0 && Date().timeIntervalSince1970 - t < cacheTTL {
            return
        }
        if state == .checking { return }
        check()
    }

    /// 手动/自动检查。`silent` = 失败时保持原状态（不打扰）。
    func check(silent: Bool = false) {
        if state == .checking { return }
        if !silent { state = .checking }
        var req = URLRequest(url: apiURL, timeoutInterval: 12)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("EyeComfort/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        task?.cancel()
        task = URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            guard let self = self else { return }
            func finish(_ newState: State) {
                DispatchQueue.main.async { self.state = newState }
            }
            guard err == nil, let data = data, let _ = resp as? HTTPURLResponse else {
                finish(silent ? self.state : .failed)
                return
            }
            guard let info = UpdateChecker.decodeRelease(data) else {
                finish(silent ? self.state : .failed)
                return
            }
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: self.cacheTimeKey)
            if let enc = try? JSONEncoder().encode(info) { UserDefaults.standard.set(enc, forKey: self.cacheKey) }
            if AppVersion.isNewer(info.tag, than: self.currentVersion) {
                finish(.available(info))
            } else {
                finish(.upToDate)
            }
        }
        task?.resume()
    }

    /// 解析 GitHub releases/latest 的 JSON
    static func decodeRelease(_ data: Data) -> ReleaseInfo? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = obj["tag_name"] as? String, !tag.isEmpty else { return nil }
        let name = obj["name"] as? String ?? tag
        let body = obj["body"] as? String ?? ""
        let html = obj["html_url"] as? String ?? "https://github.com/sun8001xx/EyeComfort/releases/latest"
        var dmgURL = ""
        var dmgSize: Int64 = 0
        if let assets = obj["assets"] as? [[String: Any]] {
            for a in assets {
                let n = a["name"] as? String ?? ""
                if n.lowercased().hasSuffix(".dmg"), let u = a["browser_download_url"] as? String {
                    dmgURL = u
                    dmgSize = (a["size"] as? NSNumber)?.int64Value ?? 0
                    break
                }
            }
        }
        return ReleaseInfo(tag: tag, name: name, body: body, dmgURL: dmgURL, dmgSize: dmgSize, htmlURL: html)
    }

    private func loadCacheIfFresh() {
        let t = UserDefaults.standard.double(forKey: cacheTimeKey)
        guard t > 701_000_000, Date().timeIntervalSince1970 - t < cacheTTL,
              let data = UserDefaults.standard.data(forKey: cacheKey),
              let info = try? JSONDecoder().decode(ReleaseInfo.self, from: data) else { return }
        if AppVersion.isNewer(info.tag, than: currentVersion) {
            state = .available(info)
        } else {
            state = .upToDate
        }
    }
}

/// 方案 A：一键把新版 dmg 下载到「下载」文件夹并打开（拖进「应用程序」替换旧版即可），不改动已安装的文件、不需要管理员密码。
final class UpdateDownloader: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static let shared = UpdateDownloader()

    enum Phase: Equatable {
        case idle
        case downloading
        case done(String)       // 已保存到的路径
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var progress: Double = 0     // 0...1；未知总大小时保持 0
    private var session: URLSession?
    private var task: URLSessionDownloadTask?

    func reset() {
        if case .downloading = phase { return }
        phase = .idle
        progress = 0
    }

    func downloadAndOpen(_ info: ReleaseInfo) {
        guard !info.dmgURL.isEmpty, let url = URL(string: info.dmgURL) else {
            phase = .failed("缺少安装包下载地址")
            return
        }
        if case .downloading = phase { return }
        progress = 0
        phase = .downloading
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 600
        let s = URLSession(configuration: cfg, delegate: self, delegateQueue: OperationQueue.main)
        session = s
        task = s.downloadTask(with: url)
        task?.resume()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        progress = min(1, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite))
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        // 目标：~/Downloads/EyeComfort-<版本>.dmg
        let tag = downloadTask.originalRequest?.url?.lastPathComponent ?? "EyeComfort.dmg"
        let fm = FileManager.default
        let downloads = fm.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dest = downloads.appendingPathComponent(tag)
        do {
            if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
            try fm.moveItem(at: location, to: dest)
            progress = 1
            phase = .done(dest.path)
            // 打开安装包（挂载后 Finder 会弹出来，拖进应用程序即可）
            NSWorkspace.shared.open(dest)
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error, case .downloading = phase {
            phase = .failed(error.localizedDescription)
        }
        self.task = nil
        self.session = nil
    }
}
