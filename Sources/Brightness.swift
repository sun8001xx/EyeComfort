import Foundation
import CoreGraphics

/// 硬件亮度（和 F1/F2 同一条 DisplayServices 通道）。
enum DisplayBrightness {
    private typealias GetFn = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetFn = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private static let handle: UnsafeMutableRawPointer? = {
        dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    }()

    static func get() -> Double {
        guard let h = handle, let sym = dlsym(h, "DisplayServicesGetBrightness") else { return 0 }
        let fn = unsafeBitCast(sym, to: GetFn.self)
        var v: Float = 0
        _ = fn(CGMainDisplayID(), &v)
        return Double(v)
    }

    @discardableResult
    static func set(_ value: Double) -> Bool {
        guard let h = handle, let sym = dlsym(h, "DisplayServicesSetBrightness") else { return false }
        let fn = unsafeBitCast(sym, to: SetFn.self)
        return fn(CGMainDisplayID(), Float(min(1, max(0, value)))) == 0
    }
}
