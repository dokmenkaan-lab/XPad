import Foundation

enum XPadCatalogCategory: String, Codable, CaseIterable, Identifiable {
    case originalXbox = "OG Xbox"
    case xbox360 = "Xbox 360"
    case xbla = "XBLA"
    case homebrew = "Homebrew"

    var id: String { rawValue }

    var consoleGeneration: XPadConsoleGeneration {
        switch self {
        case .originalXbox, .homebrew:
            return .originalXbox
        case .xbox360, .xbla:
            return .xbox360
        }
    }
}

enum XPadHardwarePresetTier: String, CaseIterable, Identifiable {
    case a16_6GB = "a16-6"
    case m13_8GB = "m13-8"
    case m45_8GB = "m45-8"
    case m15_16GB = "m15-16"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .a16_6GB: return "iPad (A16) · 6 GB"
        case .m13_8GB: return "iPad Air/Pro (M1–M3) · 8 GB"
        case .m45_8GB: return "iPad Air/Pro (M4–M5) · 8 GB"
        case .m15_16GB: return "iPad Pro (M1–M5) · 16 GB"
        }
    }

    var shortName: String {
        switch self {
        case .a16_6GB: return "A16 6 GB"
        case .m13_8GB: return "M1–M3 8 GB"
        case .m45_8GB: return "M4–M5 8 GB"
        case .m15_16GB: return "M1–M5 16 GB"
        }
    }

    var ramGB: Int {
        switch self {
        case .a16_6GB: return 6
        case .m13_8GB, .m45_8GB: return 8
        case .m15_16GB: return 16
        }
    }

    var ogScale: Int {
        switch self {
        case .a16_6GB: return 1
        case .m13_8GB, .m45_8GB: return 2
        case .m15_16GB: return 3
        }
    }

    var ogRAM: Int {
        switch self {
        case .a16_6GB, .m13_8GB: return 64
        case .m45_8GB, .m15_16GB: return 128
        }
    }

    var x360Scale: Double {
        switch self {
        case .a16_6GB: return 1.0
        case .m13_8GB: return 1.25
        case .m45_8GB: return 1.5
        case .m15_16GB: return 2.0
        }
    }

    var metalFX: XPadMetalFXQuality {
        self == .a16_6GB ? .balanced : .quality
    }

    var jitFreeMB: Int {
        switch self {
        case .a16_6GB: return 64
        case .m13_8GB, .m45_8GB: return 96
        case .m15_16GB: return 128
        }
    }

    var jitPaidMB: Int {
        switch self {
        case .a16_6GB: return 96
        case .m13_8GB, .m45_8GB: return 128
        case .m15_16GB: return 256
        }
    }

    var readbackDefault: Bool {
        self == .m45_8GB || self == .m15_16GB
    }

    var targetFPS: Int {
        (self == .m45_8GB || self == .m15_16GB) ? 120 : 60
    }

    static func from(profile: XPadDeviceProfile) -> XPadHardwarePresetTier {
        if profile.physicalMemoryGB >= 15 {
            return .m15_16GB
        }
        if profile.physicalMemoryGB >= 7 {
            switch profile.siliconTier {
            case .m4, .m5: return .m45_8GB
            default: return .m13_8GB
            }
        }
        return .a16_6GB
    }
}

enum XPadCompatibilityRating: String {
    case optimal = "Optimal"
    case playable = "Playable"
    case heavy = "Heavy"
    case openSource = "Open Source"
}

struct XPadTunedSpec: Equatable {
    let isOriginalXbox: Bool
    let expectedFPS: String
    let ogScale: Int
    let ogRAM: Int
    let x360Scale: Double
    let metalFX: XPadMetalFXQuality
    let jitCacheMB: Int
    let readbackResolve: Bool
    let targetFPS: Int
    let rating: XPadCompatibilityRating

    var summaryLine: String {
        if isOriginalXbox {
            return "\(ogScale)x · \(ogRAM) MB RAM · \(jitCacheMB) MB JIT"
        }
        let rb = readbackResolve ? " · Readback" : ""
        let scaleStr = x360Scale == floor(x360Scale) ? "\(Int(x360Scale))x" : String(format: "%.2gx", x360Scale)
        return "\(scaleStr) · MetalFX \(metalFX.rawValue) · \(jitCacheMB) MB JIT\(rb)"
    }

    func toGameOverride() -> XPadGameOverride {
        if isOriginalXbox {
            return XPadGameOverride(
                resolutionScale: Double(ogScale),
                metalFX: nil,
                vsync: true,
                readbackResolve: nil,
                memoryMB: ogRAM,
                forceInterpreter: false
            )
        }
        return XPadGameOverride(
            resolutionScale: x360Scale,
            metalFX: metalFX,
            vsync: true,
            readbackResolve: readbackResolve,
            memoryMB: nil,
            forceInterpreter: false
        )
    }
}

struct XPadCatalogGame: Identifiable, Hashable {
    let id: String
    let title: String
    let category: XPadCatalogCategory
    let genre: String
    let storageGB: Double
    let minSpec: String
    let recSpec: String
    let weight: Int // 0 = homebrew/lightest, 1 = light, 2 = medium, 3 = heavy
    let touchFriendly: Bool
    let notes: String
    let fpsA16: String
    let fpsM13: String
    let fpsM45: String
    let fpsM16: String
    let externalURL: String?

    init(
        id: String,
        title: String,
        category: XPadCatalogCategory,
        genre: String,
        storageGB: Double,
        minSpec: String,
        recSpec: String,
        weight: Int,
        touchFriendly: Bool = false,
        notes: String,
        fpsA16: String,
        fpsM13: String,
        fpsM45: String,
        fpsM16: String,
        externalURL: String? = nil
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.genre = genre
        self.storageGB = storageGB
        self.minSpec = minSpec
        self.recSpec = recSpec
        self.weight = weight
        self.touchFriendly = touchFriendly
        self.notes = notes
        self.fpsA16 = fpsA16
        self.fpsM13 = fpsM13
        self.fpsM45 = fpsM45
        self.fpsM16 = fpsM16
        self.externalURL = externalURL
    }

    func expectedFPS(for tier: XPadHardwarePresetTier) -> String {
        switch tier {
        case .a16_6GB: return fpsA16
        case .m13_8GB: return fpsM13
        case .m45_8GB: return fpsM45
        case .m15_16GB: return fpsM16
        }
    }

    func maxFPSNumeric(for tier: XPadHardwarePresetTier) -> Int {
        let str = expectedFPS(for: tier)
        let parts = str.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap(Int.init)
        return parts.last ?? 0
    }

    func tunedSpec(for tier: XPadHardwarePresetTier, hasHighMemoryEntitlement: Bool) -> XPadTunedSpec {
        let isOG = (category == .originalXbox || category == .homebrew)
        let jitMB = hasHighMemoryEntitlement ? tier.jitPaidMB : tier.jitFreeMB
        let ogScale = (weight >= 3 && tier == .a16_6GB) ? 1 : tier.ogScale
        let ogRAM = (hasHighMemoryEntitlement && tier.ramGB >= 8) ? 128 : tier.ogRAM
        let x360Scale = (weight >= 3 && tier.ramGB < 16) ? min(tier.x360Scale, 1.0) : tier.x360Scale
        let fx: XPadMetalFXQuality = (weight >= 3 && tier == .a16_6GB) ? .balanced : tier.metalFX
        let readback = hasHighMemoryEntitlement ? tier.readbackDefault : (tier.readbackDefault && weight <= 2)

        let rating: XPadCompatibilityRating
        if category == .homebrew {
            rating = .openSource
        } else if weight >= 3 && tier == .a16_6GB {
            rating = .heavy
        } else if (weight >= 3 && tier == .m13_8GB) || (weight == 2 && tier == .a16_6GB) {
            rating = .playable
        } else {
            rating = .optimal
        }

        return XPadTunedSpec(
            isOriginalXbox: isOG,
            expectedFPS: expectedFPS(for: tier),
            ogScale: ogScale,
            ogRAM: ogRAM,
            x360Scale: x360Scale,
            metalFX: fx,
            jitCacheMB: jitMB,
            readbackResolve: readback,
            targetFPS: tier.targetFPS,
            rating: rating
        )
    }
}

struct XPadGamePack: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let iconName: String
    let accentHex: String
    let consoleFocus: XPadCatalogCategory?
    let recommendedMinTier: XPadHardwarePresetTier
    let gameIDs: [String]
    let presetSummary: String

    var games: [XPadCatalogGame] {
        let map = XPadCatalog.gamesByID
        return gameIDs.compactMap { map[$0] }
    }

    var totalStorageGB: Double {
        games.reduce(0) { $0 + $1.storageGB }
    }

    func matchBadge(for tier: XPadHardwarePresetTier) -> String {
        switch (recommendedMinTier, tier) {
        case (.a16_6GB, _):
            return "Recommended for \(tier.shortName)"
        case (.m13_8GB, .a16_6GB):
            return "Best on M1+ (Playable on A16)"
        case (.m45_8GB, .a16_6GB), (.m15_16GB, .a16_6GB):
            return "M-Series Recommended"
        case (.m15_16GB, .m13_8GB):
            return "Best on M4–M5 / 16 GB"
        default:
            return "Ideal for \(tier.shortName)"
        }
    }

    func isTopPick(for tier: XPadHardwarePresetTier) -> Bool {
        switch tier {
        case .a16_6GB:
            return id == "a16-smooth-60" || id == "og-classics" || id == "xbla-arcade" || id == "homebrew-starter"
        case .m13_8GB:
            return id == "og-classics" || id == "x360-showcase" || id == "xbla-arcade" || id == "touch-rpg"
        case .m45_8GB, .m15_16GB:
            return id == "m-series-powerhouse" || id == "x360-showcase" || id == "og-classics" || id == "racing-speed"
        }
    }
}

enum XPadCatalog {
    /// 60 curated Xbox & Xbox 360 titles (24 Original Xbox, 24 Xbox 360, 8 XBLA, 4 Open-Source Homebrew)
    static let allGames: [XPadCatalogGame] = [
        // MARK: Original Xbox (24)
        XPadCatalogGame(
            id: "halo-ce", title: "Halo: Combat Evolved", category: .originalXbox, genre: "FPS",
            storageGB: 3.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Runs smoothly on A16 at 1x and scales cleanly to 2x–3x on M-series iPads with shader caching on.",
            fpsA16: "45–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "halo-2", title: "Halo 2", category: .originalXbox, genre: "FPS",
            storageGB: 4.5, minSpec: "A16, 6 GB", recSpec: "M2+, 8 GB", weight: 2,
            notes: "Leave disk shader cache enabled to reduce hitching during campaign cutscenes.",
            fpsA16: "35–50", fpsM13: "50–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "jet-set-radio-future", title: "Jet Set Radio Future", category: .originalXbox, genre: "Action",
            storageGB: 3.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Cel-shaded art holds up cleanly at 2x–3x over MoltenVK.",
            fpsA16: "40–55", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "ninja-gaiden-black", title: "Ninja Gaiden Black", category: .originalXbox, genre: "Action",
            storageGB: 6.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 2,
            notes: "Stay at 1x on A16 to keep combat frame pacing locked.",
            fpsA16: "35–50", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "forza-motorsport", title: "Forza Motorsport", category: .originalXbox, genre: "Racing",
            storageGB: 5.2, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", weight: 3,
            notes: "Heavy NV2A reflections; M-series GPUs and 128 MB RAM mode help noticeably.",
            fpsA16: "25–35", fpsM13: "40–55", fpsM45: "55–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "fable-tlc", title: "Fable: The Lost Chapters", category: .originalXbox, genre: "Action RPG",
            storageGB: 4.3, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Light VRAM usage and comfortable with on-screen or Bluetooth controls.",
            fpsA16: "45–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "star-wars-kotor", title: "Star Wars: Knights of the Old Republic", category: .originalXbox, genre: "RPG",
            storageGB: 3.9, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Turn-based combat works great with on-screen touch controls.",
            fpsA16: "45–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "star-wars-kotor-2", title: "Star Wars: KOTOR II", category: .originalXbox, genre: "RPG",
            storageGB: 4.2, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Easy on the GPU; crisp at 2x–3x on M-series iPads.",
            fpsA16: "45–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "burnout-3-takedown", title: "Burnout 3: Takedown", category: .originalXbox, genre: "Racing",
            storageGB: 2.8, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 2,
            notes: "Keep VSync enabled for steady 60 FPS arcade racing.",
            fpsA16: "38–52", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "splinter-cell-chaos-theory", title: "Splinter Cell: Chaos Theory", category: .originalXbox, genre: "Stealth",
            storageGB: 4.1, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", weight: 2,
            notes: "Dynamic shadows compile shaders on first visit; smooth afterwards.",
            fpsA16: "28–40", fpsM13: "48–60", fpsM45: "58–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "panzer-dragoon-orta", title: "Panzer Dragoon Orta", category: .originalXbox, genre: "Shooter",
            storageGB: 3.3, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Scales cleanly up to 3x on M1–M5 iPad Pro displays.",
            fpsA16: "40–55", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "gta-san-andreas-og", title: "Grand Theft Auto: San Andreas", category: .originalXbox, genre: "Open World",
            storageGB: 4.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 2, touchFriendly: true,
            notes: "Use 1x on A16 or 2x–3x on M-series iPads.",
            fpsA16: "35–50", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "project-gotham-racing-2", title: "Project Gotham Racing 2", category: .originalXbox, genre: "Racing",
            storageGB: 4.7, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", weight: 2,
            notes: "Reflections benefit from 128 MB RAM mode when available.",
            fpsA16: "25–36", fpsM13: "45–58", fpsM45: "55–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "psychonauts", title: "Psychonauts", category: .originalXbox, genre: "Platformer",
            storageGB: 3.2, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Low CPU/GPU load across every supported iPad.",
            fpsA16: "42–58", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "dead-or-alive-3", title: "Dead or Alive 3", category: .originalXbox, genre: "Fighting",
            storageGB: 2.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Fast load times and steady 60 FPS rounds.",
            fpsA16: "48–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "crimson-skies", title: "Crimson Skies: High Road to Revenge", category: .originalXbox, genre: "Flight Combat",
            storageGB: 3.6, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Vulkan/MoltenVK renderer avoids legacy OpenGL HUD glitches.",
            fpsA16: "38–52", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "ssx-3", title: "SSX 3", category: .originalXbox, genre: "Sports",
            storageGB: 2.7, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Runs comfortably at 2x on M1–M5.",
            fpsA16: "42–56", fpsM13: "58–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "conker-live-reloaded", title: "Conker: Live & Reloaded", category: .originalXbox, genre: "Platformer",
            storageGB: 4.9, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", weight: 3,
            notes: "Dense fur shaders run much steadier on M-series than A16.",
            fpsA16: "22–34", fpsM13: "42–56", fpsM45: "55–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "jade-empire", title: "Jade Empire", category: .originalXbox, genre: "Action RPG",
            storageGB: 5.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Classic BioWare martial-arts RPG; smooth frame pacing on A16 and M-series.",
            fpsA16: "44–58", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "morrowind", title: "The Elder Scrolls III: Morrowind", category: .originalXbox, genre: "RPG",
            storageGB: 1.8, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1, touchFriendly: true,
            notes: "Compact 1.8 GB image; 128 MB RAM mode cuts loading times dramatically.",
            fpsA16: "48–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "outrun-2", title: "OutRun 2", category: .originalXbox, genre: "Racing",
            storageGB: 2.3, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Arcade 60 FPS classic; gorgeous at 2x–3x over MoltenVK.",
            fpsA16: "45–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "battlefront-2-og", title: "Star Wars: Battlefront II", category: .originalXbox, genre: "Shooter",
            storageGB: 3.5, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Instant Action battles run smoothly at 1x on A16 and 2x+ on M-series.",
            fpsA16: "42–58", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "nfs-underground-2", title: "Need for Speed: Underground 2", category: .originalXbox, genre: "Racing",
            storageGB: 3.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 2,
            notes: "Keep shader cache enabled for stutter-free neon street races.",
            fpsA16: "34–48", fpsM13: "52–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "oddworld-strangers-wrath", title: "Oddworld: Stranger's Wrath", category: .originalXbox, genre: "Action",
            storageGB: 2.9, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 2,
            notes: "Hybrid FPS/platformer that scales cleanly to 2x on M-series iPads.",
            fpsA16: "36–50", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),

        // MARK: Xbox 360 (24)
        XPadCatalogGame(
            id: "halo-3", title: "Halo 3", category: .xbox360, genre: "FPS",
            storageGB: 6.4, minSpec: "M1, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Turn on MetalFX and keep JIT cache clamped on free Apple IDs.",
            fpsA16: "15–24", fpsM13: "28–40", fpsM45: "40–55", fpsM16: "55–60"
        ),
        XPadCatalogGame(
            id: "halo-reach", title: "Halo: Reach", category: .xbox360, genre: "FPS",
            storageGB: 6.6, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Large outdoor battles are heavy on PowerPC JIT.",
            fpsA16: "12–20", fpsM13: "24–35", fpsM45: "36–50", fpsM16: "48–60"
        ),
        XPadCatalogGame(
            id: "halo-3-odst", title: "Halo 3: ODST", category: .xbox360, genre: "FPS",
            storageGB: 5.9, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", weight: 3,
            notes: "Use MetalFX Quality on M-series iPads.",
            fpsA16: "16–24", fpsM13: "28–42", fpsM45: "42–56", fpsM16: "55–60"
        ),
        XPadCatalogGame(
            id: "gears-of-war", title: "Gears of War", category: .xbox360, genre: "Shooter",
            storageGB: 6.8, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", weight: 3,
            notes: "Unreal Engine 3 title; MetalFX Balanced on A16 or Quality on M-series.",
            fpsA16: "18–25", fpsM13: "30–45", fpsM45: "45–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "gears-of-war-2", title: "Gears of War 2", category: .xbox360, genre: "Shooter",
            storageGB: 6.9, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Leave Readback Resolve off on 8 GB free-signing installs.",
            fpsA16: "14–22", fpsM13: "26–38", fpsM45: "40–54", fpsM16: "52–60"
        ),
        XPadCatalogGame(
            id: "gears-of-war-3", title: "Gears of War 3", category: .xbox360, genre: "Shooter",
            storageGB: 7.3, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Heavy EDRAM usage; 16 GB iPad Pro with high-mem entitlement recommended.",
            fpsA16: "12–18", fpsM13: "22–34", fpsM45: "36–48", fpsM16: "48–60"
        ),
        XPadCatalogGame(
            id: "forza-horizon", title: "Forza Horizon", category: .xbox360, genre: "Racing",
            storageGB: 7.3, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Heavy streaming world; 16 GB iPad Pro recommended.",
            fpsA16: "12–20", fpsM13: "22–32", fpsM45: "32–45", fpsM16: "45–60"
        ),
        XPadCatalogGame(
            id: "forza-motorsport-4", title: "Forza Motorsport 4", category: .xbox360, genre: "Racing",
            storageGB: 7.8, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Targets 60 FPS; works best on 120 Hz M4/M5 iPad Pros.",
            fpsA16: "14–22", fpsM13: "25–38", fpsM45: "38–52", fpsM16: "50–60"
        ),
        XPadCatalogGame(
            id: "minecraft-x360", title: "Minecraft: Xbox 360 Edition", category: .xbox360, genre: "Sandbox",
            storageGB: 0.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Very light 360 release and smoothly playable on 6 GB iPad A16.",
            fpsA16: "40–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "left-4-dead-2", title: "Left 4 Dead 2", category: .xbox360, genre: "FPS",
            storageGB: 5.5, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", weight: 2,
            notes: "Source Engine runs well after initial shader compilation.",
            fpsA16: "22–32", fpsM13: "38–52", fpsM45: "50–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "sonic-unleashed", title: "Sonic Unleashed", category: .xbox360, genre: "Platformer",
            storageGB: 6.2, minSpec: "M1, 8 GB", recSpec: "M4/M5, 16 GB", weight: 2,
            notes: "Turn Readback Resolve off on 6–8 GB devices for faster daytime stages.",
            fpsA16: "18–26", fpsM13: "30–45", fpsM45: "45–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "sonic-generations", title: "Sonic Generations", category: .xbox360, genre: "Platformer",
            storageGB: 6.9, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", weight: 2,
            notes: "Runs well with MetalFX Quality on M-series iPads.",
            fpsA16: "20–30", fpsM13: "35–48", fpsM45: "48–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "red-dead-redemption", title: "Red Dead Redemption", category: .xbox360, genre: "Open World",
            storageGB: 7.1, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Very heavy; paid high-mem entitlement and 16 GB RAM recommended.",
            fpsA16: "10–16", fpsM13: "20–30", fpsM45: "28–40", fpsM16: "40–55"
        ),
        XPadCatalogGame(
            id: "gta-iv", title: "Grand Theft Auto IV", category: .xbox360, genre: "Open World",
            storageGB: 6.7, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "CPU-bound; keep resolution at 1x on 6–8 GB iPads.",
            fpsA16: "12–18", fpsM13: "22–32", fpsM45: "30–42", fpsM16: "42–58"
        ),
        XPadCatalogGame(
            id: "gta-v-x360", title: "Grand Theft Auto V", category: .xbox360, genre: "Open World",
            storageGB: 7.8, minSpec: "M3, 16 GB", recSpec: "M4/M5, 16 GB", weight: 3,
            notes: "Extreme memory pressure. Needs paid high-mem entitlement and 16 GB iPad Pro.",
            fpsA16: "8–14", fpsM13: "16–24", fpsM45: "24–34", fpsM16: "34–48"
        ),
        XPadCatalogGame(
            id: "skyrim-x360", title: "The Elder Scrolls V: Skyrim", category: .xbox360, genre: "RPG",
            storageGB: 3.9, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", weight: 2, touchFriendly: true,
            notes: "Compact 3.9 GB size; plays well on M3–M5 iPads.",
            fpsA16: "18–26", fpsM13: "28–40", fpsM45: "42–56", fpsM16: "55–60"
        ),
        XPadCatalogGame(
            id: "cod-black-ops-2", title: "Call of Duty: Black Ops II", category: .xbox360, genre: "FPS",
            storageGB: 7.2, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", weight: 2,
            notes: "Campaign and Zombies shine with a Bluetooth Xbox controller.",
            fpsA16: "16–25", fpsM13: "32–46", fpsM45: "46–60", fpsM16: "58–60"
        ),
        XPadCatalogGame(
            id: "cod-mw2", title: "Call of Duty: Modern Warfare 2", category: .xbox360, genre: "FPS",
            storageGB: 6.5, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", weight: 2,
            notes: "Runs well on ARM64 JIT with MetalFX Quality.",
            fpsA16: "20–30", fpsM13: "36–50", fpsM45: "50–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "fallout-new-vegas", title: "Fallout: New Vegas", category: .xbox360, genre: "RPG",
            storageGB: 5.9, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", weight: 2, touchFriendly: true,
            notes: "V.A.T.S. targeting makes it comfortable even on touch controls.",
            fpsA16: "20–28", fpsM13: "34–48", fpsM45: "48–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "portal-2", title: "Portal 2", category: .xbox360, genre: "Puzzle FPS",
            storageGB: 5.2, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", weight: 2, touchFriendly: true,
            notes: "Smooth Source Engine physics on Apple Silicon.",
            fpsA16: "24–36", fpsM13: "42–56", fpsM45: "55–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "rayman-legends", title: "Rayman Legends", category: .xbox360, genre: "Platformer",
            storageGB: 6.0, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1, touchFriendly: true,
            notes: "Light 2D rendering runs well even on 6 GB iPad A16.",
            fpsA16: "38–54", fpsM13: "58–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "dark-souls-x360", title: "Dark Souls", category: .xbox360, genre: "Action RPG",
            storageGB: 3.8, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", weight: 2,
            notes: "Compact 3.8 GB dump; physical Xbox controller strongly recommended.",
            fpsA16: "18–26", fpsM13: "28–38", fpsM45: "40–55", fpsM16: "55–60"
        ),
        XPadCatalogGame(
            id: "bioshock-x360", title: "BioShock", category: .xbox360, genre: "FPS RPG",
            storageGB: 5.7, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", weight: 2,
            notes: "Unreal Engine 2.5/3 hybrid runs steadily at 1.25x–1.5x with MetalFX Quality.",
            fpsA16: "20–30", fpsM13: "38–52", fpsM45: "52–60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "mass-effect-2", title: "Mass Effect 2", category: .xbox360, genre: "Action RPG",
            storageGB: 7.0, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", weight: 2, touchFriendly: true,
            notes: "Tactical pause wheel pairs nicely with touch or controller play.",
            fpsA16: "18–26", fpsM13: "32–46", fpsM45: "46–60", fpsM16: "58–60"
        ),

        // MARK: Xbox Live Arcade / XBLA (8)
        XPadCatalogGame(
            id: "geometry-wars-2", title: "Geometry Wars: Retro Evolved 2", category: .xbla, genre: "Twin-Stick",
            storageGB: 0.12, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1,
            notes: "Very light XBLA title; near locked 60 FPS on A16 and up.",
            fpsA16: "55–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "castle-crashers", title: "Castle Crashers", category: .xbla, genre: "Beat 'em Up",
            storageGB: 0.16, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1, touchFriendly: true,
            notes: "Tiny 2D arcade download that runs cleanly on every iPad.",
            fpsA16: "50–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "trials-hd", title: "Trials HD", category: .xbla, genre: "Racing",
            storageGB: 0.25, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Analog triggers on an Xbox controller help for precise throttle control.",
            fpsA16: "45–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "super-meat-boy", title: "Super Meat Boy", category: .xbla, genre: "Platformer",
            storageGB: 0.14, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1,
            notes: "140 MB footprint and locked 60 FPS from A16 to M5.",
            fpsA16: "55–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "shadow-complex", title: "Shadow Complex", category: .xbla, genre: "Metroidvania",
            storageGB: 0.85, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", weight: 1,
            notes: "Use MetalFX Balanced on A16 for steady frame times.",
            fpsA16: "36–50", fpsM13: "55–60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "braid-xbla", title: "Braid", category: .xbla, genre: "Puzzle Platformer",
            storageGB: 0.15, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1, touchFriendly: true,
            notes: "Tiny footprint, razor-sharp painted art, locked 60 FPS everywhere.",
            fpsA16: "60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "limbo-xbla", title: "LIMBO", category: .xbla, genre: "Puzzle Platformer",
            storageGB: 0.13, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1, touchFriendly: true,
            notes: "Simple 2-button controls make it effortless on touch screen.",
            fpsA16: "60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),
        XPadCatalogGame(
            id: "bionic-commando-rearmed", title: "Bionic Commando Rearmed", category: .xbla, genre: "Action",
            storageGB: 0.36, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 1,
            notes: "Crisp 2.5D action at locked 60 FPS with tiny storage use.",
            fpsA16: "52–60", fpsM13: "60", fpsM45: "60", fpsM16: "60"
        ),

        // MARK: Free Open-Source Homebrew & Benchmarks (4)
        XPadCatalogGame(
            id: "nxdk-homebrew", title: "NXDK Open-Source Xbox Homebrew Suite", category: .homebrew, genre: "SDK / Samples",
            storageGB: 0.05, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 0, touchFriendly: true,
            notes: "Open-source Original Xbox SDK and sample XBE/ISO binaries for testing xemu + MoltenVK.",
            fpsA16: "60", fpsM13: "60", fpsM45: "60", fpsM16: "60",
            externalURL: "https://github.com/XboxDev/nxdk"
        ),
        XPadCatalogGame(
            id: "xemu-test-suite", title: "xemu Open-Source Test & Benchmark Suite", category: .homebrew, genre: "Benchmarks",
            storageGB: 0.08, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 0, touchFriendly: true,
            notes: "NV2A rendering diagnostics and frame pacing tests from the xemu project.",
            fpsA16: "60", fpsM13: "60", fpsM45: "60", fpsM16: "60",
            externalURL: "https://github.com/xemu-project/xemu"
        ),
        XPadCatalogGame(
            id: "xenios-research-demos", title: "Xenia Open-Source Research Demos", category: .homebrew, genre: "Research Tools",
            storageGB: 0.06, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 0, touchFriendly: true,
            notes: "PowerPC JIT and Metal shader research demos from XeniOS.",
            fpsA16: "60", fpsM13: "60", fpsM45: "60", fpsM16: "60",
            externalURL: "https://github.com/xenios-jp/XeniOS"
        ),
        XPadCatalogGame(
            id: "nxdk-sdl-demos", title: "NXDK SDL2 Open-Source Mini-Games", category: .homebrew, genre: "Homebrew Games",
            storageGB: 0.04, minSpec: "A16, 6 GB", recSpec: "Any iPad", weight: 0, touchFriendly: true,
            notes: "Community SDL2 homebrew ports & sample games built with NXDK for Original Xbox.",
            fpsA16: "60", fpsM13: "60", fpsM45: "60", fpsM16: "60",
            externalURL: "https://github.com/XboxDev/nxdk-rdt"
        ),
    ]

    static let gamesByID: [String: XPadCatalogGame] = Dictionary(uniqueKeysWithValues: allGames.map { ($0.id, $0) })

    /// 8 Curated Recommended Packs ("Tavsiye Edilen Sepetler") tailored by Xbox generation & iPad hardware tier
    static let recommendedPacks: [XPadGamePack] = [
        XPadGamePack(
            id: "a16-smooth-60",
            title: "iPad (A16) 60 FPS Starter Pack",
            subtitle: "Best-running OG Xbox, XBLA & lightweight 360 hits tuned for 6 GB Jetsam headroom.",
            iconName: "bolt.shield.fill",
            accentHex: "52B043",
            consoleFocus: nil,
            recommendedMinTier: .a16_6GB,
            gameIDs: [
                "halo-ce", "fable-tlc", "star-wars-kotor", "morrowind",
                "minecraft-x360", "rayman-legends", "geometry-wars-2", "castle-crashers", "super-meat-boy"
            ],
            presetSummary: "OG 1x (64 MB) · 360 1x MetalFX Balanced · 64 MB JIT"
        ),
        XPadGamePack(
            id: "og-classics",
            title: "Original Xbox Essentials Pack",
            subtitle: "Iconic 2001–2005 Xbox exclusives tuned for xemu + MoltenVK with shader cache.",
            iconName: "opticaldisc.fill",
            accentHex: "107C10",
            consoleFocus: .originalXbox,
            recommendedMinTier: .a16_6GB,
            gameIDs: [
                "halo-ce", "halo-2", "jet-set-radio-future", "ninja-gaiden-black",
                "burnout-3-takedown", "star-wars-kotor", "fable-tlc", "outrun-2", "dead-or-alive-3"
            ],
            presetSummary: "OG 1x–3x Auto · VSync + Shader Cache On"
        ),
        XPadGamePack(
            id: "x360-showcase",
            title: "Xbox 360 Showcase Pack",
            subtitle: "Flagship Xbox 360 campaigns balanced for ARM64 JIT + MetalFX Quality.",
            iconName: "circle.hexagongrid.fill",
            accentHex: "176BCC",
            consoleFocus: .xbox360,
            recommendedMinTier: .m13_8GB,
            gameIDs: [
                "halo-3", "gears-of-war", "portal-2", "left-4-dead-2",
                "cod-mw2", "fallout-new-vegas", "bioshock-x360", "mass-effect-2"
            ],
            presetSummary: "360 1.25x–1.5x · MetalFX Quality · 96–128 MB JIT"
        ),
        XPadGamePack(
            id: "m-series-powerhouse",
            title: "M1–M5 Pro 120 Hz Power Pack",
            subtitle: "Heavyweight open-world & showcase titles pushed to 2x–3x on 8–16 GB M-series iPads.",
            iconName: "cpu.fill",
            accentHex: "8B5CF6",
            consoleFocus: .xbox360,
            recommendedMinTier: .m45_8GB,
            gameIDs: [
                "halo-reach", "forza-horizon", "forza-motorsport-4", "red-dead-redemption",
                "gears-of-war-3", "gta-iv", "skyrim-x360", "conker-live-reloaded"
            ],
            presetSummary: "360 1.5x–2x · MetalFX Quality · Readback On · 120 Hz"
        ),
        XPadGamePack(
            id: "xbla-arcade",
            title: "XBLA Arcade & Mini-Storage Pack",
            subtitle: "All 8 Xbox Live Arcade favorites under 2.2 GB total — locked 60 FPS on any iPad.",
            iconName: "arcade.stick.console.fill",
            accentHex: "D68217",
            consoleFocus: .xbla,
            recommendedMinTier: .a16_6GB,
            gameIDs: [
                "geometry-wars-2", "castle-crashers", "trials-hd", "super-meat-boy",
                "shadow-complex", "braid-xbla", "limbo-xbla", "bionic-commando-rearmed"
            ],
            presetSummary: "Tiny <2.2 GB Pack · 60 FPS on A16 through M5"
        ),
        XPadGamePack(
            id: "touch-rpg",
            title: "Touch-Friendly RPG & Adventure Pack",
            subtitle: "Turn-based, tactical pause & relaxed camera games that play great on iPad touch screen.",
            iconName: "hand.tap.fill",
            accentHex: "0EA5E9",
            consoleFocus: nil,
            recommendedMinTier: .a16_6GB,
            gameIDs: [
                "star-wars-kotor", "star-wars-kotor-2", "morrowind", "jade-empire",
                "fable-tlc", "fallout-new-vegas", "mass-effect-2", "minecraft-x360"
            ],
            presetSummary: "Virtual Controller Optimized · No Gamepad Required"
        ),
        XPadGamePack(
            id: "racing-speed",
            title: "60 FPS Racing & Action Pack",
            subtitle: "High-speed arcade & sim racers across Original Xbox and Xbox 360.",
            iconName: "flag.checkered.2.crossed",
            accentHex: "E11D48",
            consoleFocus: nil,
            recommendedMinTier: .m13_8GB,
            gameIDs: [
                "burnout-3-takedown", "outrun-2", "nfs-underground-2", "forza-motorsport",
                "project-gotham-racing-2", "forza-horizon", "forza-motorsport-4", "trials-hd"
            ],
            presetSummary: "VSync Locked · Analog Trigger Gamepad Recommended"
        ),
        XPadGamePack(
            id: "homebrew-starter",
            title: "Free Open-Source & Homebrew Pack",
            subtitle: "100% legal open-source SDK samples, NV2A benchmarks & XeniOS shader tests.",
            iconName: "chevron.left.forwardslash.chevron.right",
            accentHex: "14B8A6",
            consoleFocus: .homebrew,
            recommendedMinTier: .a16_6GB,
            gameIDs: [
                "nxdk-homebrew", "xemu-test-suite", "xenios-research-demos", "nxdk-sdl-demos"
            ],
            presetSummary: "Free GitHub Downloads · Instant Core Verification"
        ),
    ]

    /// Matches an imported filename or title against the 60-game catalog for automatic per-game spec tuning.
    static func matchGame(forTitle rawTitle: String, generation: XPadConsoleGeneration? = nil) -> XPadCatalogGame? {
        let normalized = normalize(rawTitle)
        guard !normalized.isEmpty else { return nil }

        let candidates = generation.map { gen in
            allGames.filter { $0.category.consoleGeneration == gen }
        } ?? allGames

        if let exact = candidates.first(where: { normalize($0.title) == normalized || normalize($0.id) == normalized }) {
            return exact
        }
        if let contains = candidates.first(where: {
            let ct = normalize($0.title)
            return normalized.contains(ct) || ct.contains(normalized)
        }) {
            return contains
        }

        // Token overlap fallback (e.g., "Halo_CE_USA" -> "Halo: Combat Evolved", "KOTOR2" -> "Star Wars: KOTOR II")
        let tokens = Set(normalized.split(separator: " ").map(String.init)).filter { $0.count >= 2 }
        guard !tokens.isEmpty else { return nil }
        var best: (game: XPadCatalogGame, score: Int)?
        for game in candidates {
            let gTokens = Set(normalize(game.title).split(separator: " ").map(String.init)).filter { $0.count >= 2 }
            let overlap = tokens.intersection(gTokens).count
            if overlap >= 2 || (overlap == 1 && gTokens.count == 1) {
                if best == nil || overlap > best!.score {
                    best = (game, overlap)
                }
            }
        }
        return best?.game
    }

    private static func normalize(_ text: String) -> String {
        let lower = text.lowercased()
        let cleaned = lower.map { ch -> Character in
            (ch.isLetter || ch.isNumber) ? ch : " "
        }
        return String(cleaned)
            .split(separator: " ")
            .joined(separator: " ")
    }
}
