import Foundation
import UIKit

enum XPadSiliconTier: String, Codable, CaseIterable {
    case a16 = "A16"
    case m1 = "M1"
    case m2 = "M2"
    case m3 = "M3"
    case m4 = "M4"
    case m5 = "M5"
    case compatible = "Apple Silicon"
}

enum XPadMetalFXQuality: String, Codable, CaseIterable, Identifiable {
    case off = "Off"
    case balanced = "Balanced"
    case quality = "Quality"

    var id: String { rawValue }
}

/// Detects iPad A16 through M1–M5 hardware tier, Jetsam headroom, and safe dual-generation Xbox defaults.
struct XPadDeviceProfile: Equatable {
    let modelIdentifier: String
    let displayName: String
    let siliconTier: XPadSiliconTier
    let physicalMemoryGB: Int
    let hostCores: Int
    let supportsProMotion120Hz: Bool
    let hasGetTaskAllow: Bool
    let hasIncreasedMemoryLimit: Bool
    let hasExtendedVirtualAddressing: Bool
    let availableMemoryMB: Int

    // Original Xbox defaults
    let ogRecommendedScale: Int
    let ogRecommendedMemoryMB: Int
    let ogVSyncRecommended: Bool
    let ogShaderCacheRecommended: Bool

    // Xbox 360 defaults
    let x360RecommendedScale: Double
    let x360RecommendedMetalFX: XPadMetalFXQuality
    let x360RecommendedJITCacheMB: Int
    let x360ReadbackResolveRecommended: Bool
    let x360TargetFPS: Int

    let tuningSummary: String

    static let current: XPadDeviceProfile = makeProfile()

    static func makeProfile() -> XPadDeviceProfile {
        let model = readMachineIdentifier()
        let bytes = ProcessInfo.processInfo.physicalMemory
        let totalGB = max(4, Int((Double(bytes) / 1_073_741_824.0).rounded()))
        let hostCores = max(4, ProcessInfo.processInfo.processorCount)
        let getTaskAllow = xpad_has_get_task_allow()
        let hasMemLimit = xpad_has_increased_memory_limit()
        let hasExtVA = xpad_has_extended_virtual_addressing()
        let availMB = Int(xpad_available_memory_mb())

        let tier = detectTier(model: model, totalGB: totalGB)
        let proMotion = (UIScreen.main.maximumFramesPerSecond >= 120)
        let friendly = friendlyName(model: model, tier: tier, totalGB: totalGB)

        let ogScale: Int
        let ogRAM: Int
        let x360Scale: Double
        let x360FX: XPadMetalFXQuality
        let x360Cache: Int
        let x360Readback: Bool
        let targetFPS: Int
        let summary: String

        if totalGB >= 15 {
            // 16 GB M1–M5 iPad Pro
            ogScale = 3
            ogRAM = 128
            x360Scale = (tier == .m4 || tier == .m5 || tier == .m3) ? 2.0 : 1.5
            x360FX = .quality
            x360Cache = hasMemLimit ? 256 : 128
            x360Readback = true
            targetFPS = proMotion ? 120 : 60
            summary = hasMemLimit
                ? "\(tier.rawValue) 16 GB with high-memory entitlement: 3x Original Xbox, \(x360Scale)x Xbox 360 + MetalFX Quality unlocked."
                : "\(tier.rawValue) 16 GB (Free Apple ID): JIT cache capped at \(x360Cache) MB for safe Jetsam headroom alongside 3x OG Xbox / \(x360Scale)x 360."
        } else if totalGB >= 7 {
            // 8 GB M1–M5 iPad Air / Pro
            ogScale = 2
            ogRAM = (tier == .m4 || tier == .m5) ? 128 : 64
            switch tier {
            case .m4, .m5:
                x360Scale = 1.5
                x360Readback = true
            case .m2, .m3:
                x360Scale = 1.25
                x360Readback = hasMemLimit
            default:
                x360Scale = 1.0
                x360Readback = false
            }
            x360FX = .quality
            x360Cache = hasMemLimit ? 128 : 96
            targetFPS = proMotion ? 120 : 60
            summary = "\(tier.rawValue) 8 GB profile: 2x Original Xbox, \(x360Scale)x Xbox 360 with MetalFX Quality (\(x360Cache) MB JIT cache)."
        } else {
            // 6 GB iPad (A16) — conservative defaults to survive free-signing Jetsam limits (~2.0–2.3 GB).
            ogScale = 1
            ogRAM = 64
            x360Scale = 1.0
            x360FX = .balanced
            x360Cache = hasMemLimit ? 96 : 64
            x360Readback = false
            targetFPS = 60
            summary = hasMemLimit
                ? "A16 6 GB profile with high-memory entitlement: 1x OG Xbox (64 MB RAM), 720p Xbox 360 with MetalFX Balanced."
                : "A16 6 GB (Free AltStore/SideStore): clamped to \(x360Cache) MB JIT cache, 1x OG Xbox & 720p Xbox 360 + MetalFX Balanced to prevent Jetsam kills."
        }

        return XPadDeviceProfile(
            modelIdentifier: model,
            displayName: friendly,
            siliconTier: tier,
            physicalMemoryGB: totalGB,
            hostCores: hostCores,
            supportsProMotion120Hz: proMotion,
            hasGetTaskAllow: getTaskAllow,
            hasIncreasedMemoryLimit: hasMemLimit,
            hasExtendedVirtualAddressing: hasExtVA,
            availableMemoryMB: availMB,
            ogRecommendedScale: ogScale,
            ogRecommendedMemoryMB: ogRAM,
            ogVSyncRecommended: true,
            ogShaderCacheRecommended: true,
            x360RecommendedScale: x360Scale,
            x360RecommendedMetalFX: x360FX,
            x360RecommendedJITCacheMB: x360Cache,
            x360ReadbackResolveRecommended: x360Readback,
            x360TargetFPS: targetFPS,
            tuningSummary: summary
        )
    }

    /// Clamps requested JIT cache size when free signing lacks `increased-memory-limit`.
    func safeJITCacheMB(requestedMB: Int) -> (effectiveMB: Int, note: String?) {
        let hasEnt = xpad_has_increased_memory_limit()
        if hasEnt {
            return (max(32, min(512, requestedMB)), nil)
        }
        let maxSafe = physicalMemoryGB >= 15 ? 128 : (physicalMemoryGB >= 7 ? 96 : 64)
        let liveAvail = Int(xpad_available_memory_mb())
        var ceiling = maxSafe
        if liveAvail > 0 && liveAvail < 1600 {
            ceiling = min(ceiling, 48)
        }
        if requestedMB > ceiling {
            return (ceiling, "Free Apple ID lacks increased-memory-limit. JIT cache clamped from \(requestedMB) MB to \(ceiling) MB for stability.")
        }
        return (requestedMB, nil)
    }

    static var isIOS26OrNewer: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
    }

    static var liveAvailableMemoryMB: Int {
        Int(xpad_available_memory_mb())
    }

    private static func readMachineIdentifier() -> String {
        var sysinfo = utsname()
        uname(&sysinfo)
        return withUnsafePointer(to: &sysinfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(cString: $0)
            }
        }
    }

    private static func detectTier(model: String, totalGB: Int) -> XPadSiliconTier {
        switch model {
        case "iPad15,7", "iPad15,8":
            return .a16
        case "iPad13,4", "iPad13,5", "iPad13,6", "iPad13,7",
             "iPad13,8", "iPad13,9", "iPad13,10", "iPad13,11",
             "iPad13,16", "iPad13,17":
            return .m1
        case "iPad14,3", "iPad14,4", "iPad14,5", "iPad14,6",
             "iPad14,8", "iPad14,9", "iPad14,10", "iPad14,11":
            return .m2
        case "iPad15,3", "iPad15,4", "iPad15,5", "iPad15,6":
            return .m3
        case "iPad16,3", "iPad16,4", "iPad16,5", "iPad16,6":
            return .m4
        case "iPad17,1", "iPad17,2", "iPad17,3", "iPad17,4":
            return .m5
        default:
            if model.hasPrefix("iPad17,") || model.hasPrefix("iPad18,") {
                return .m5
            }
            if model.hasPrefix("iPad16,") {
                return .m4
            }
            if model.hasPrefix("iPad15,") {
                return totalGB <= 6 ? .a16 : .m3
            }
            if model.hasPrefix("iPad14,") {
                return .m2
            }
            if model.hasPrefix("iPad13,") {
                return .m1
            }
            return .compatible
        }
    }

    private static func friendlyName(model: String, tier: XPadSiliconTier, totalGB: Int) -> String {
        if model.hasPrefix("iPad") {
            return "iPad \(tier.rawValue) (\(totalGB) GB)"
        }
        return "\(UIDevice.current.model) (\(totalGB) GB)"
    }
}
