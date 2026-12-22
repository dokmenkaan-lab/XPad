import Foundation

enum XPadConsoleGeneration: String, Codable, CaseIterable, Identifiable {
    case originalXbox = "Original Xbox"
    case xbox360 = "Xbox 360"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .originalXbox: return "OG XBOX"
        case .xbox360: return "XBOX 360"
        }
    }

    var iconName: String {
        switch self {
        case .originalXbox: return "opticaldisc.fill"
        case .xbox360: return "circle.hexagongrid.fill"
        }
    }
}

struct XPadGameOverride: Codable, Equatable {
    var resolutionScale: Double?
    var metalFX: XPadMetalFXQuality?
    var vsync: Bool?
    var readbackResolve: Bool?
    var memoryMB: Int?
    var forceInterpreter: Bool?
}

struct XPadGame: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var generation: XPadConsoleGeneration
    var filePath: String
    var coverImageName: String?
    var fileSizeBytes: Int64
    var lastPlayedAt: Date?
    var totalPlaySeconds: Int
    var favorite: Bool
    var override: XPadGameOverride

    var fileURL: URL { URL(fileURLWithPath: filePath) }
    var fileExtension: String { fileURL.pathExtension.lowercased() }

    var fileSizeFormatted: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSizeBytes)
    }

    var playTimeFormatted: String {
        if totalPlaySeconds < 60 { return "Not played" }
        let hours = totalPlaySeconds / 3600
        let mins = (totalPlaySeconds % 3600) / 60
        if hours > 0 { return "\(hours)h \(mins)m" }
        return "\(mins)m"
    }

    init(
        id: UUID = UUID(),
        title: String,
        generation: XPadConsoleGeneration,
        filePath: String,
        coverImageName: String? = nil,
        fileSizeBytes: Int64 = 0,
        lastPlayedAt: Date? = nil,
        totalPlaySeconds: Int = 0,
        favorite: Bool = false,
        override: XPadGameOverride = XPadGameOverride()
    ) {
        self.id = id
        self.title = title
        self.generation = generation
        self.filePath = filePath
        self.coverImageName = coverImageName
        self.fileSizeBytes = fileSizeBytes
        self.lastPlayedAt = lastPlayedAt
        self.totalPlaySeconds = totalPlaySeconds
        self.favorite = favorite
        self.override = override
    }
}
