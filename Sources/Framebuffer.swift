import Foundation
import IOKit

/// 底层帧缓冲开关（对应 Stillcolor / BetterDisplay 的那几个属性）。
enum Framebuffer {
    private static let builtinProps = ["enableDither", "uniformity2D",
                                       "IOMFBBrightnessCompensationEnable",
                                       "IOMFBTemperatureCompensationEnable"]

    /// 找出内置屏对应的 IOMobileFramebufferAP 节点（external = No）。
    static func builtinNodes() -> [io_object_t] {
        var it: io_iterator_t = 0
        let matching = IOServiceMatching("IOMobileFramebufferAP")
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &it) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(it) }
        var out: [io_object_t] = []
        var service = IOIteratorNext(it)
        while service != 0 {
            if boolProp(service, "external") != true { out.append(service) }
            service = IOIteratorNext(it)
        }
        return out
    }

    static func boolProp(_ node: io_object_t, _ name: String) -> Bool? {
        let cfName = name as CFString
        guard let v = IORegistryEntryCreateCFProperty(node, cfName, kCFAllocatorDefault, 0)?.takeRetainedValue() else { return nil }
        if let b = v as? Bool { return b }
        if let n = v as? NSNumber { return n.boolValue }
        return nil
    }

    @discardableResult
    static func setProp(_ node: io_object_t, _ name: String, _ value: Bool) -> Bool {
        let cfName = name as CFString
        let cf: CFBoolean = value ? kCFBooleanTrue : kCFBooleanFalse
        return IORegistryEntrySetCFProperty(node, cfName, cf) == kIOReturnSuccess
    }

    /// 这台 Mac 是否提供这些底层帧缓冲开关（Apple 芯片内置屏才有；Intel / 外接屏可能为空）。
    static var available: Bool { !status().isEmpty }

    /// 读当前各开关（true = 该特性开着）。
    static func status() -> [String: Bool] {
        var out: [String: Bool] = [:]
        for node in builtinNodes() {
            for p in builtinProps {
                if let v = boolProp(node, p) { out[p] = v }
            }
        }
        return out
    }

    /// on=false 表示「关闭该特性」。
    static func apply(offDither: Bool, offBrightComp: Bool, offTempComp: Bool, offUniformity: Bool) {
        for node in builtinNodes() {
            setProp(node, "enableDither", !offDither)
            setProp(node, "IOMFBBrightnessCompensationEnable", !offBrightComp)
            setProp(node, "IOMFBTemperatureCompensationEnable", !offTempComp)
            setProp(node, "uniformity2D", !offUniformity)
        }
    }
}
