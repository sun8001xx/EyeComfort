import Foundation
import CoreGraphics
import Darwin

/// 色调 = 自建 3 通道 256 级查找表（替代 BetterDisplay 的软件色调层）。
/// 公式与 eyecomfort.py 的 _tone_lut 保持一致，这样两边观感一致。
enum ToneLUT {
    static let size = 256

    static func table(_ s: EyeSettings) -> (r: [CGGammaValue], g: [CGGammaValue], b: [CGGammaValue]) {
        var r = [CGGammaValue](repeating: 0, count: size)
        var g = [CGGammaValue](repeating: 0, count: size)
        var b = [CGGammaValue](repeating: 0, count: size)

        let dim = s.effectiveDim                  // 软件调暗（含 PWM 下限保护产生的补压）
        let levels = max(0, s.quantizeLevels)     // 0 = 不量化
        for i in 0..<size {
            let x = Double(i) / Double(size - 1)
            let chCount = s.grayscale ? 1 : 3
            for ch in 0..<chCount {
                // 与 BetterDisplay 实测色彩表逐点对齐（见 2026-12-16 调研）：
                // 通道层：R *= (1+temp)，G *= (1+temp*0.5)，B = x^(1+bGamma)；rGamma/gGamma 为各自增益
                var y = x
                if s.contrast != 0 { y = y + s.contrast * (y - 0.5) * 2 }
                if s.gamma != 0 && y > 0 && y < 1 {
                    y = pow(y, 1.0 / (1.0 + s.gamma))
                }
                switch ch {
                case 0: y *= max(0, 1.0 + s.temperature + s.rGamma)
                case 1: y *= max(0, 1.0 + s.temperature * 0.5 + s.gGamma)
                default: y = pow(max(0, y), 1.0 + s.bGamma)
                }
                // 合成器层：高光柔化 —— 与 BetterDisplay 实际走 CIHighlightShadowAdjust 的曲线对齐（0.55 以下不动，
                // 越接近白柔化越明显，1.0 = 不处理）。注意：0.596 只把 255→253（浅柔化），不是把白压成中灰。
                if s.filterHighlight < 1.0 && y > 0.55 {
                    // CIHighlightShadowAdjust 实测特征（h=0.596）：0.55 以下不动，0.75 扣 ~0.035、0.88 扣 ~0.031、
                    // 1.0 只扣 ~0.008（纯白回弹）。峰值在 0.82 的钟形 × 0.55 处的平滑淡入，保证单调不降。
                    let k = (1.0 - s.filterHighlight) / 0.404 * 0.036
                    let d = (y - 0.82) / 0.20
                    let ramp = min(1.0, max(0.0, (y - 0.55) / 0.10))   // 0.55→0.65 淡入
                    y = y - k * exp(-d * d) * ramp
                }
                if s.filterShadow > 0 { y = y + s.filterShadow * (1 - y) * 0.15 }
                // 饱和度（以 0.5 为中心缩放）
                y = (y - 0.5) * s.saturation + 0.5
                // 软件调暗（真·软件：只改画面像素，不降硬件背光）
                y *= dim
                // 低色阶阅读：把连续亮度量化成 levels 个台阶
                if levels >= 2 {
                    let L = Double(levels - 1)
                    y = (y * L).rounded() / L
                }
                let clamped = min(1.0, max(0.0, y))
                if s.grayscale {
                    r[i] = CGGammaValue(clamped); g[i] = CGGammaValue(clamped); b[i] = CGGammaValue(clamped)
                } else {
                    switch ch {
                    case 0: r[i] = CGGammaValue(clamped)
                    case 1: g[i] = CGGammaValue(clamped)
                    default: b[i] = CGGammaValue(clamped)
                    }
                }
            }
        }
        return (r, g, b)
    }

    @discardableResult
    static func apply(_ s: EyeSettings) -> Bool {
        let t = table(s)
        let err = CGSetDisplayTransferByTable(CGMainDisplayID(), UInt32(size), t.r, t.g, t.b)
        return err == .success
    }

    /// 读回系统当前 256 级查找表（验证写入是否生效/保持）
    static func readback() -> (r: [CGGammaValue], g: [CGGammaValue], b: [CGGammaValue])? {
        var r = [CGGammaValue](repeating: 0, count: size)
        var g = [CGGammaValue](repeating: 0, count: size)
        var b = [CGGammaValue](repeating: 0, count: size)
        var n: UInt32 = 0
        let err = CGGetDisplayTransferByTable(CGMainDisplayID(), UInt32(size), &r, &g, &b, &n)
        guard err == .success, Int(n) == size else { return nil }
        return (r, g, b)
    }

    /// 把「一条曲线」直接写进屏幕（灰度 / 量化时可以三通道相同）
    @discardableResult
    static func applyDirect(_ t: (r: [CGGammaValue], g: [CGGammaValue], b: [CGGammaValue])) -> Bool {
        CGSetDisplayTransferByTable(CGMainDisplayID(), UInt32(size), t.r, t.g, t.b) == .success
    }

    @discardableResult
    static func reset() -> Bool {
        let ident = (0..<size).map { CGGammaValue(Double($0) / Double(size - 1)) }
        return CGSetDisplayTransferByTable(CGMainDisplayID(), UInt32(size), ident, ident, ident) == .success
    }
}
