import Foundation

enum XPadDashboardTheme: String, Codable, CaseIterable, Identifiable {
    case seriesXS = "Series X|S"
    case blades360 = "Xbox 360 Blades"
    case originalOrb = "Original Xbox (2001)"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .seriesXS: return "Modern obsidian tiles, Quick Resume & Guide"
        case .blades360: return "Classic 2005 sliding color-coded blades"
        case .originalOrb: return "Glowing emerald orb & radial menu"
        }
    }
}

struct XPadSettings: Codable, Equatable {
    var theme: XPadDashboardTheme
    var autoEnableJIT: Bool
    var showPerformanceHUD: Bool
    var virtualControllerOpacity: Double
    var virtualControllerScale: Double
    var autoHideTouchWithGamepad: Bool
    var preferredVirtualLayout: XPadVirtualLayout
    var muteAudio: Bool
    var aspectFill: Bool

    // Original Xbox global defaults
    var ogSurfaceScale: Int
    var ogMemoryMB: Int
    var ogVSync: Bool
    var ogShaderCache: Bool

    // Xbox 360 global defaults
    var x360ResolutionScale: Double
    var x360MetalFX: XPadMetalFXQuality
    var x360JITCacheMB: Int
    var x360ReadbackResolve: Bool
    var x360TargetFPS: Int
    var x360VSync: Bool

    static func tuned(for profile: XPadDeviceProfile) -> XPadSettings {
        XPadSettings(
            theme: .seriesXS,
            autoEnableJIT: true,
            showPerformanceHUD: true,
            virtualControllerOpacity: 0.82,
            virtualControllerScale: 1.0,
            autoHideTouchWithGamepad: true,
            preferredVirtualLayout: .seriesX,
            muteAudio: false,
            aspectFill: false,
            ogSurfaceScale: profile.ogRecommendedScale,
            ogMemoryMB: profile.ogRecommendedMemoryMB,
            ogVSync: profile.ogVSyncRecommended,
            ogShaderCache: profile.ogShaderCacheRecommended,
            x360ResolutionScale: profile.x360RecommendedScale,
            x360MetalFX: profile.x360RecommendedMetalFX,
            x360JITCacheMB: profile.x360RecommendedJITCacheMB,
            x360ReadbackResolve: profile.x360ReadbackResolveRecommended,
            x360TargetFPS: profile.x360TargetFPS,
            x360VSync: true
        )
    }
}
