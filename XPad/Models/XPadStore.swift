import Foundation
import SwiftUI

struct XPadSystemFileStatus: Equatable {
    var mcpxBootROMExists: Bool = false
    var flashBIOSExists: Bool = false
    var hddImageExists: Bool = false
    var eepromExists: Bool = false
    var x360SystemFilesCount: Int = 0
    var x360PatchesCount: Int = 0
    var x360TitleUpdatesCount: Int = 0

    var originalXboxReady: Bool {
        mcpxBootROMExists && flashBIOSExists && hddImageExists
    }
}

enum XPadActiveSession: Identifiable, Equatable {
    case game(XPadGame)
    case originalDashboard
    case xbox360Dashboard

    var id: String {
        switch self {
        case .game(let g): return "game-\(g.id.uuidString)"
        case .originalDashboard: return "dashboard-og"
        case .xbox360Dashboard: return "dashboard-360"
        }
    }

    var title: String {
        switch self {
        case .game(let g): return g.title
        case .originalDashboard: return "Original Xbox Dashboard"
        case .xbox360Dashboard: return "Xbox 360 Dashboard"
        }
    }

    var generation: XPadConsoleGeneration {
        switch self {
        case .game(let g): return g.generation
        case .originalDashboard: return .originalXbox
        case .xbox360Dashboard: return .xbox360
        }
    }
}

@MainActor
final class XPadStore: ObservableObject {
    @Published var profile: XPadDeviceProfile = .current
    @Published var settings: XPadSettings
    @Published var games: [XPadGame] = []
    @Published var systemStatus = XPadSystemFileStatus()
    @Published var activeSession: XPadActiveSession?
    @Published var selectedFilter: XPadConsoleGeneration?
    @Published var toastMessage: String?
    @Published var isoInstallProgress: Double?
    @Published var isoInstallingTitle: String?

    let rootURL: URL
    let ogDirURL: URL
    let ogBIOSURL: URL
    let ogROMsURL: URL
    let x360DirURL: URL
    let x360ROMsURL: URL
    let x360StorageURL: URL
    let x360ContentURL: URL
    let x360CacheURL: URL
    let x360PatchesURL: URL
    let x360UpdatesURL: URL
    let coversURL: URL
    let logsURL: URL

    private let gamesJSONURL: URL
    private let settingsJSONURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        rootURL = docs.appendingPathComponent("XPad", isDirectory: true)
        ogDirURL = rootURL.appendingPathComponent("XboxOriginal", isDirectory: true)
        ogBIOSURL = ogDirURL.appendingPathComponent("BIOS", isDirectory: true)
        ogROMsURL = ogDirURL.appendingPathComponent("ROMs", isDirectory: true)

        x360DirURL = rootURL.appendingPathComponent("Xbox360", isDirectory: true)
        x360ROMsURL = x360DirURL.appendingPathComponent("ROMs", isDirectory: true)
        x360StorageURL = x360DirURL.appendingPathComponent("Storage", isDirectory: true)
        x360ContentURL = x360DirURL.appendingPathComponent("Content", isDirectory: true)
        x360CacheURL = x360DirURL.appendingPathComponent("Cache", isDirectory: true)
        x360PatchesURL = x360StorageURL.appendingPathComponent("patches", isDirectory: true)
        x360UpdatesURL = x360StorageURL.appendingPathComponent("title_updates", isDirectory: true)

        coversURL = rootURL.appendingPathComponent("Covers", isDirectory: true)
        logsURL = rootURL.appendingPathComponent("Logs", isDirectory: true)

        gamesJSONURL = rootURL.appendingPathComponent("library.json")
        settingsJSONURL = rootURL.appendingPathComponent("settings.json")

        let detected = XPadDeviceProfile.current
        self.profile = detected
        self.settings = .tuned(for: detected)

        createDirectoryTree()
        loadSettings()
        loadLibrary()
        refreshSystemFiles()
    }

    var mcpxPath: URL { ogBIOSURL.appendingPathComponent("mcpx_1.0.bin") }
    var flashBIOSPath: URL { ogBIOSURL.appendingPathComponent("Complex_4627v1.03.bin") }
    var hddPath: URL { ogBIOSURL.appendingPathComponent("xbox_hdd.qcow2") }
    var eepromPath: URL { ogBIOSURL.appendingPathComponent("eeprom.bin") }
    var xemuConfigURL: URL { ogDirURL.appendingPathComponent("xemu-ios.toml") }

    var quickResumeGames: [XPadGame] {
        games
            .filter { $0.lastPlayedAt != nil }
            .sorted { ($0.lastPlayedAt ?? .distantPast) > ($1.lastPlayedAt ?? .distantPast) }
            .prefix(5)
            .map { $0 }
    }

    var filteredGames: [XPadGame] {
        guard let filter = selectedFilter else { return games }
        return games.filter { $0.generation == filter }
    }

    func createDirectoryTree() {
        let fm = FileManager.default
        let dirs = [
            rootURL, ogDirURL, ogBIOSURL, ogROMsURL,
            x360DirURL, x360ROMsURL, x360StorageURL, x360ContentURL,
            x360CacheURL, x360PatchesURL, x360UpdatesURL, coversURL, logsURL
        ]
        for dir in dirs {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }

    func refreshProfile() {
        profile = XPadDeviceProfile.makeProfile()
    }

    func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            try? data.write(to: settingsJSONURL, options: .atomic)
        }
    }

    func resetSettingsToDevicePreset() {
        refreshProfile()
        settings = .tuned(for: profile)
        saveSettings()
        showToast("Applied \(profile.displayName) preset")
    }

    func saveLibrary() {
        if let data = try? JSONEncoder().encode(games) {
            try? data.write(to: gamesJSONURL, options: .atomic)
        }
    }

    func refreshSystemFiles() {
        let fm = FileManager.default
        let ogItems = (try? fm.contentsOfDirectory(atPath: ogBIOSURL.path)) ?? []
        let hasMCPX = ogItems.contains { $0.lowercased().contains("mcpx") && $0.lowercased().hasSuffix(".bin") }
        let hasBIOS = ogItems.contains {
            let l = $0.lowercased()
            return l.hasSuffix(".bin") && !l.contains("mcpx") && !l.contains("eeprom")
        }
        let hasHDD = ogItems.contains {
            let l = $0.lowercased()
            return l.hasSuffix(".qcow2") || l.hasSuffix(".img") || l.hasSuffix(".vhd")
        }
        let hasEEPROM = ogItems.contains { $0.lowercased().contains("eeprom") }

        let patchCount = ((try? fm.contentsOfDirectory(atPath: x360PatchesURL.path)) ?? []).count
        let updateCount = ((try? fm.contentsOfDirectory(atPath: x360UpdatesURL.path)) ?? []).count
        let sysDir = x360StorageURL.appendingPathComponent("system", isDirectory: true)
        let sysCount = ((try? fm.contentsOfDirectory(atPath: sysDir.path)) ?? []).count

        systemStatus = XPadSystemFileStatus(
            mcpxBootROMExists: hasMCPX,
            flashBIOSExists: hasBIOS,
            hddImageExists: hasHDD,
            eepromExists: hasEEPROM,
            x360SystemFilesCount: sysCount,
            x360PatchesCount: patchCount,
            x360TitleUpdatesCount: updateCount
        )
    }

    func resolvedOGBIOSURL(kind: String) -> URL {
        let fm = FileManager.default
        let files = (try? fm.contentsOfDirectory(at: ogBIOSURL, includingPropertiesForKeys: nil)) ?? []
        switch kind {
        case "mcpx":
            return files.first { $0.lastPathComponent.lowercased().contains("mcpx") && $0.pathExtension.lowercased() == "bin" } ?? mcpxPath
        case "bios":
            return files.first {
                let l = $0.lastPathComponent.lowercased()
                return $0.pathExtension.lowercased() == "bin" && !l.contains("mcpx") && !l.contains("eeprom")
            } ?? flashBIOSPath
        case "hdd":
            return files.first {
                let ext = $0.pathExtension.lowercased()
                return ext == "qcow2" || ext == "img" || ext == "vhd"
            } ?? hddPath
        default:
            return files.first { $0.lastPathComponent.lowercased().contains("eeprom") } ?? eepromPath
        }
    }

    /// Creates a minimal valid sparse QCOW2 v3 header (8 GB virtual size) for Original Xbox HDD boot.
    func createBlankXboxHDD() throws {
        let target = hddPath
        var header = Data(count: 104)
        // Magic "QFI\xfb"
        header[0] = 0x51; header[1] = 0x46; header[2] = 0x49; header[3] = 0xfb
        // Version = 3
        writeBE32(&header, offset: 4, value: 3)
        // cluster_bits = 16 (64 KB clusters)
        writeBE32(&header, offset: 20, value: 16)
        // virtual size = 8 GB (8 * 1024^3)
        writeBE64(&header, offset: 24, value: 8 * 1024 * 1024 * 1024)
        // l1_size = 1
        writeBE32(&header, offset: 36, value: 1)
        // l1_table_offset = 0x30000 (192 KB)
        writeBE64(&header, offset: 40, value: 0x30000)
        // refcount_table_offset = 0x10000 (64 KB)
        writeBE64(&header, offset: 48, value: 0x10000)
        // refcount_table_clusters = 1
        writeBE32(&header, offset: 56, value: 1)
        // refcount_order = 4 (16-bit)
        writeBE32(&header, offset: 96, value: 4)
        // header_length = 104
        writeBE32(&header, offset: 100, value: 104)

        var fileData = Data(count: 0x40000)
        fileData.replaceSubrange(0..<header.count, with: header)
        // refcount table[0] -> refcount block at 0x20000
        writeBE64(&fileData, offset: 0x10000, value: 0x20000)
        // Mark clusters 0..3 as refcount=1
        writeBE16(&fileData, offset: 0x20000, value: 1)
        writeBE16(&fileData, offset: 0x20002, value: 1)
        writeBE16(&fileData, offset: 0x20004, value: 1)
        writeBE16(&fileData, offset: 0x20006, value: 1)

        try fileData.write(to: target, options: .atomic)
        refreshSystemFiles()
        showToast("Created blank 8 GB xbox_hdd.qcow2")
    }

    func importSystemFile(from sourceURL: URL, targetName: String, into directory: URL) throws {
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let dest = directory.appendingPathComponent(targetName.isEmpty ? sourceURL.lastPathComponent : targetName)
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: sourceURL, to: dest)
        refreshSystemFiles()
        showToast("Imported \(dest.lastPathComponent)")
    }

    @discardableResult
    func importGame(from sourceURL: URL, generation: XPadConsoleGeneration? = nil) throws -> XPadGame {
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }

        let detectedGen = detectGeneration(for: sourceURL, override: generation)
        let targetDir = (detectedGen == .originalXbox) ? ogROMsURL : x360ROMsURL
        try FileManager.default.createDirectory(at: targetDir, withIntermediateDirectories: true)
        let dest = targetDir.appendingPathComponent(sourceURL.lastPathComponent)
        if sourceURL.standardizedFileURL != dest.standardizedFileURL {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: sourceURL, to: dest)
        }
        return registerInstalledGame(at: dest, generation: detectedGen)
    }

    @discardableResult
    func installGameAsync(from sourceURL: URL, generation: XPadConsoleGeneration? = nil) async throws -> XPadGame {
        let detectedGen = detectGeneration(for: sourceURL, override: generation)
        let targetDir = (detectedGen == .originalXbox) ? ogROMsURL : x360ROMsURL
        let fileName = sourceURL.lastPathComponent
        let cleanName = sourceURL.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: ".", with: " ")

        isoInstallingTitle = cleanName
        isoInstallProgress = 0.01
        defer {
            isoInstallProgress = nil
            isoInstallingTitle = nil
        }

        let dest = targetDir.appendingPathComponent(fileName)
        let alreadyInPlace = sourceURL.standardizedFileURL == dest.standardizedFileURL

        if !alreadyInPlace {
            try await Task.detached(priority: .userInitiated) { [weak self] in
                let accessed = sourceURL.startAccessingSecurityScopedResource()
                defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }

                let fm = FileManager.default
                try fm.createDirectory(at: targetDir, withIntermediateDirectories: true)
                if fm.fileExists(atPath: dest.path) {
                    try fm.removeItem(at: dest)
                }

                var coordError: NSError?
                var copyError: Error?
                let coordinator = NSFileCoordinator()
                coordinator.coordinate(readingItemAt: sourceURL, options: [], error: &coordError) { coordinatedURL in
                    do {
                        let attrs = (try? fm.attributesOfItem(atPath: coordinatedURL.path)) ?? [:]
                        let totalBytes = max(1, (attrs[.size] as? Int64) ?? 1)

                        let reader = try FileHandle(forReadingFrom: coordinatedURL)
                        defer { try? reader.close() }
                        fm.createFile(atPath: dest.path, contents: nil)
                        let writer = try FileHandle(forWritingTo: dest)
                        defer { try? writer.close() }

                        let chunkSize = 4 * 1024 * 1024
                        var copied: Int64 = 0
                        var lastReported = -1.0

                        while true {
                            let data = try reader.read(upToCount: chunkSize) ?? Data()
                            if data.isEmpty { break }
                            try writer.write(contentsOf: data)
                            copied += Int64(data.count)
                            let progress = min(0.99, Double(copied) / Double(totalBytes))
                            if progress - lastReported >= 0.02 || progress >= 0.99 {
                                lastReported = progress
                                DispatchQueue.main.async {
                                    self?.isoInstallProgress = progress
                                }
                            }
                        }
                    } catch {
                        // Fallback to FileManager.copyItem if FileHandle fails on a virtual provider
                        do {
                            if fm.fileExists(atPath: dest.path) {
                                try? fm.removeItem(at: dest)
                            }
                            try fm.copyItem(at: coordinatedURL, to: dest)
                        } catch let fallbackError {
                            copyError = fallbackError
                        }
                    }
                }
                if let coordError { throw coordError }
                if let copyError { throw copyError }
            }.value
        }

        isoInstallProgress = 1.0
        return registerInstalledGame(at: dest, generation: detectedGen)
    }

    @discardableResult
    func downloadAndInstallGame(from remoteURL: URL, generation: XPadConsoleGeneration? = nil) async throws -> XPadGame {
        let rawName = remoteURL.lastPathComponent.isEmpty ? "xbox_game.iso" : remoteURL.lastPathComponent
        let fileName = rawName.removingPercentEncoding ?? rawName
        let ext = (fileName as NSString).pathExtension.lowercased()
        let finalFileName = ["iso", "xiso", "xex", "xbla"].contains(ext) ? fileName : "\(fileName).iso"

        let fakeURL = URL(fileURLWithPath: "/\(finalFileName)")
        let detectedGen = detectGeneration(for: fakeURL, override: generation)
        let targetDir = (detectedGen == .originalXbox) ? ogROMsURL : x360ROMsURL
        let dest = targetDir.appendingPathComponent(finalFileName)
        let cleanName = (finalFileName as NSString).deletingPathExtension
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: ".", with: " ")

        isoInstallingTitle = "İndiriliyor: \(cleanName)"
        isoInstallProgress = 0.01
        defer {
            isoInstallProgress = nil
            isoInstallingTitle = nil
        }

        let (bytes, response) = try await URLSession.shared.bytes(from: remoteURL)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(
                domain: "XPadDownload",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "Sunucu hatası (HTTP \(http.statusCode))"]
            )
        }

        let expectedLength = max(1, response.expectedContentLength)
        let fm = FileManager.default
        try fm.createDirectory(at: targetDir, withIntermediateDirectories: true)
        if fm.fileExists(atPath: dest.path) {
            try fm.removeItem(at: dest)
        }
        fm.createFile(atPath: dest.path, contents: nil)
        let writer = try FileHandle(forWritingTo: dest)
        defer { try? writer.close() }

        var buffer = Data()
        buffer.reserveCapacity(1024 * 1024)
        var received: Int64 = 0
        var lastReported = -1.0

        for try await byte in bytes {
            buffer.append(byte)
            if buffer.count >= 1024 * 1024 {
                try writer.write(contentsOf: buffer)
                received += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: true)
                let progress = expectedLength > 1
                    ? min(0.99, Double(received) / Double(expectedLength))
                    : min(0.95, Double(received) / Double(received + 10_000_000))
                if progress - lastReported >= 0.01 {
                    lastReported = progress
                    isoInstallProgress = progress
                }
            }
        }
        if !buffer.isEmpty {
            try writer.write(contentsOf: buffer)
        }

        isoInstallProgress = 1.0
        return registerInstalledGame(at: dest, generation: detectedGen)
    }

    private func detectGeneration(for url: URL, override: XPadConsoleGeneration?) -> XPadConsoleGeneration {
        if let override { return override }
        let ext = url.pathExtension.lowercased()
        if ext == "xiso" { return .originalXbox }
        if ext == "xex" || ext == "xbla" { return .xbox360 }
        let lower = url.lastPathComponent.lowercased()
        if lower.contains("360") || lower.contains("x360") { return .xbox360 }
        return .originalXbox
    }

    private func registerInstalledGame(at dest: URL, generation: XPadConsoleGeneration) -> XPadGame {
        let attrs = (try? FileManager.default.attributesOfItem(atPath: dest.path)) ?? [:]
        let size = (attrs[.size] as? Int64) ?? 0
        let cleanTitle = dest.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: ".", with: " ")

        let tier = XPadHardwarePresetTier.from(profile: profile)
        var initialOverride = XPadGameOverride()
        var matchedNote = ""
        if let matched = XPadCatalog.matchGame(forTitle: cleanTitle, generation: generation) {
            let tuned = matched.tunedSpec(for: tier, hasHighMemoryEntitlement: profile.hasIncreasedMemoryLimit)
            initialOverride = tuned.toGameOverride()
            matchedNote = " · Auto-Tuned (\(tuned.expectedFPS) FPS)"
        }

        let game = XPadGame(
            title: cleanTitle,
            generation: generation,
            filePath: dest.path,
            fileSizeBytes: size,
            override: initialOverride
        )
        games.removeAll { $0.filePath == dest.path }
        games.insert(game, at: 0)
        saveLibrary()
        showToast("Kuruldu: \(cleanTitle) (\(generation.shortLabel))\(matchedNote)")
        return game
    }

    var currentHardwareTier: XPadHardwarePresetTier {
        XPadHardwarePresetTier.from(profile: profile)
    }

    func updateOverride(_ override: XPadGameOverride, for game: XPadGame) {
        guard let idx = games.firstIndex(where: { $0.id == game.id }) else { return }
        games[idx].override = override
        saveLibrary()
        showToast("Updated specs for \(game.title)")
    }

    func autoTuneGame(_ game: XPadGame) {
        let tier = currentHardwareTier
        if let matched = XPadCatalog.matchGame(forTitle: game.title, generation: game.generation) {
            let tuned = matched.tunedSpec(for: tier, hasHighMemoryEntitlement: profile.hasIncreasedMemoryLimit)
            updateOverride(tuned.toGameOverride(), for: game)
            showToast("Auto-tuned \(game.title): \(tuned.summaryLine)")
        } else {
            let fallback: XPadGameOverride
            if game.generation == .originalXbox {
                fallback = XPadGameOverride(
                    resolutionScale: Double(profile.ogRecommendedScale),
                    metalFX: nil,
                    vsync: true,
                    readbackResolve: nil,
                    memoryMB: profile.ogRecommendedMemoryMB,
                    forceInterpreter: false
                )
            } else {
                fallback = XPadGameOverride(
                    resolutionScale: profile.x360RecommendedScale,
                    metalFX: profile.x360RecommendedMetalFX,
                    vsync: true,
                    readbackResolve: profile.x360ReadbackResolveRecommended,
                    memoryMB: nil,
                    forceInterpreter: false
                )
            }
            updateOverride(fallback, for: game)
            showToast("Applied \(profile.displayName) defaults to \(game.title)")
        }
    }

    func applyCatalogGameSpecs(_ catalogGame: XPadCatalogGame, tier: XPadHardwarePresetTier? = nil) {
        let targetTier = tier ?? currentHardwareTier
        let tuned = catalogGame.tunedSpec(for: targetTier, hasHighMemoryEntitlement: profile.hasIncreasedMemoryLimit)
        if tuned.isOriginalXbox {
            settings.ogSurfaceScale = tuned.ogScale
            settings.ogMemoryMB = tuned.ogRAM
            settings.ogVSync = true
            settings.ogShaderCache = true
        } else {
            settings.x360ResolutionScale = tuned.x360Scale
            settings.x360MetalFX = tuned.metalFX
            settings.x360JITCacheMB = tuned.jitCacheMB
            settings.x360ReadbackResolve = tuned.readbackResolve
            settings.x360TargetFPS = tuned.targetFPS
            settings.x360VSync = true
        }
        saveSettings()

        // Also update any matching imported game in library
        if let idx = games.firstIndex(where: {
            XPadCatalog.matchGame(forTitle: $0.title, generation: $0.generation)?.id == catalogGame.id
        }) {
            games[idx].override = tuned.toGameOverride()
            saveLibrary()
        }
        showToast("Applied \(catalogGame.title) specs (\(tuned.summaryLine))")
    }

    func applyPackPreset(_ pack: XPadGamePack, tier: XPadHardwarePresetTier? = nil) {
        let targetTier = tier ?? currentHardwareTier
        let hasEnt = profile.hasIncreasedMemoryLimit
        let maxWeight = pack.games.map(\.weight).max() ?? 1

        settings.ogSurfaceScale = (maxWeight >= 3 && targetTier == .a16_6GB) ? 1 : targetTier.ogScale
        settings.ogMemoryMB = (hasEnt && targetTier.ramGB >= 8) ? 128 : targetTier.ogRAM
        settings.ogVSync = true
        settings.ogShaderCache = true

        settings.x360ResolutionScale = (maxWeight >= 3 && targetTier.ramGB < 16) ? min(targetTier.x360Scale, 1.0) : targetTier.x360Scale
        settings.x360MetalFX = (maxWeight >= 3 && targetTier == .a16_6GB) ? .balanced : targetTier.metalFX
        settings.x360JITCacheMB = hasEnt ? targetTier.jitPaidMB : targetTier.jitFreeMB
        settings.x360ReadbackResolve = hasEnt ? targetTier.readbackDefault : (targetTier.readbackDefault && maxWeight <= 2)
        settings.x360TargetFPS = targetTier.targetFPS
        settings.x360VSync = true
        saveSettings()

        // Tune any already-imported games belonging to this pack
        var tunedCount = 0
        let packIDs = Set(pack.gameIDs)
        for idx in games.indices {
            if let matched = XPadCatalog.matchGame(forTitle: games[idx].title, generation: games[idx].generation),
               packIDs.contains(matched.id) {
                let spec = matched.tunedSpec(for: targetTier, hasHighMemoryEntitlement: hasEnt)
                games[idx].override = spec.toGameOverride()
                tunedCount += 1
            }
        }
        if tunedCount > 0 {
            saveLibrary()
        }
        let extra = tunedCount > 0 ? " & tuned \(tunedCount) library titles" : ""
        showToast("Applied \(pack.title) preset for \(targetTier.shortName)\(extra)")
    }

    func rescanFolders() {
        let fm = FileManager.default
        let exts: Set<String> = ["iso", "xiso", "xex", "xbla"]
        var discovered: [XPadGame] = games.filter { fm.fileExists(atPath: $0.filePath) }
        let tier = currentHardwareTier

        for (dir, gen) in [(ogROMsURL, XPadConsoleGeneration.originalXbox), (x360ROMsURL, XPadConsoleGeneration.xbox360)] {
            let items = (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.fileSizeKey])) ?? []
            for url in items where exts.contains(url.pathExtension.lowercased()) {
                if discovered.contains(where: { $0.filePath == url.path }) { continue }
                let size = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
                let title = url.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "_", with: " ")
                let override = XPadCatalog.matchGame(forTitle: title, generation: gen)?
                    .tunedSpec(for: tier, hasHighMemoryEntitlement: profile.hasIncreasedMemoryLimit)
                    .toGameOverride() ?? XPadGameOverride()
                discovered.append(XPadGame(title: title, generation: gen, filePath: url.path, fileSizeBytes: size, override: override))
            }
        }
        games = discovered
        saveLibrary()
        refreshSystemFiles()
        showToast("Library scanned (\(games.count) titles)")
    }

    func removeGame(_ game: XPadGame, deleteFile: Bool = false) {
        if deleteFile {
            try? FileManager.default.removeItem(at: game.fileURL)
        }
        games.removeAll { $0.id == game.id }
        saveLibrary()
    }

    func toggleFavorite(_ game: XPadGame) {
        guard let idx = games.firstIndex(where: { $0.id == game.id }) else { return }
        games[idx].favorite.toggle()
        saveLibrary()
    }

    func markGameLaunched(_ game: XPadGame) {
        guard let idx = games.firstIndex(where: { $0.id == game.id }) else { return }
        games[idx].lastPlayedAt = Date()
        saveLibrary()
    }

    func addPlaySeconds(_ seconds: Int, to game: XPadGame) {
        guard seconds > 0, let idx = games.firstIndex(where: { $0.id == game.id }) else { return }
        games[idx].totalPlaySeconds += seconds
        saveLibrary()
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if self?.toastMessage == message {
                self?.toastMessage = nil
            }
        }
    }

    private func loadSettings() {
        guard let data = try? Data(contentsOf: settingsJSONURL),
              let decoded = try? JSONDecoder().decode(XPadSettings.self, from: data) else {
            return
        }
        settings = decoded
    }

    private func loadLibrary() {
        guard let data = try? Data(contentsOf: gamesJSONURL),
              let decoded = try? JSONDecoder().decode([XPadGame].self, from: data) else {
            return
        }
        games = decoded
    }

    private func writeBE16(_ data: inout Data, offset: Int, value: UInt16) {
        data[offset] = UInt8((value >> 8) & 0xFF)
        data[offset + 1] = UInt8(value & 0xFF)
    }

    private func writeBE32(_ data: inout Data, offset: Int, value: UInt32) {
        for i in 0..<4 {
            data[offset + i] = UInt8((value >> ((3 - i) * 8)) & 0xFF)
        }
    }

    private func writeBE64(_ data: inout Data, offset: Int, value: UInt64) {
        for i in 0..<8 {
            data[offset + i] = UInt8((value >> ((7 - i) * 8)) & 0xFF)
        }
    }
}
