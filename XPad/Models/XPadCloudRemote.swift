import Foundation
import Network
import SwiftUI

enum XPadCloudRegion: String, Codable, CaseIterable, Identifiable {
    case trTR = "tr-TR"
    case enUS = "en-US"
    case enGB = "en-GB"
    case deDE = "de-DE"
    case frFR = "fr-FR"
    case jaJP = "ja-JP"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .trTR: return "Türkiye (tr-TR)"
        case .enUS: return "United States (en-US)"
        case .enGB: return "United Kingdom (en-GB)"
        case .deDE: return "Deutschland (de-DE)"
        case .frFR: return "France (fr-FR)"
        case .jaJP: return "Japan (ja-JP)"
        }
    }

    static var defaultForLocale: XPadCloudRegion {
        if let code = Locale.current.language.languageCode?.identifier.lowercased(), code == "tr" {
            return .trTR
        }
        return .enUS
    }
}

enum XPadStreamQuality: String, Codable, CaseIterable, Identifiable {
    case hq1080p = "1080p High Quality"
    case balanced = "Auto / Balanced"
    case lowLatency720p = "720p Low Latency"

    var id: String { rawValue }

    var recommendedBandwidth: String {
        switch self {
        case .hq1080p: return "20+ Mbps · 5/6 GHz Wi-Fi"
        case .balanced: return "12–20 Mbps · Adaptive"
        case .lowLatency720p: return "7–12 Mbps · Cellular / Weak Wi-Fi"
        }
    }
}

enum XPadHomeConsoleModel: String, Codable, CaseIterable, Identifiable {
    case seriesX = "Xbox Series X"
    case seriesS = "Xbox Series S"
    case oneX = "Xbox One X"
    case oneS = "Xbox One S"
    case xboxOne = "Xbox One"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .seriesX: return "rectangle.portrait.fill"
        case .seriesS: return "rectangle.fill"
        default: return "tv.and.mediabox"
        }
    }
}

struct XPadHomeXboxConsole: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var model: XPadHomeConsoleModel
    var ipAddress: String
    var liveDeviceID: String // e.g. FD00123456789ABC (from Xbox Settings -> System -> Console info)

    init(
        id: UUID = UUID(),
        name: String,
        model: XPadHomeConsoleModel = .seriesX,
        ipAddress: String,
        liveDeviceID: String
    ) {
        self.id = id
        self.name = name
        self.model = model
        self.ipAddress = ipAddress
        self.liveDeviceID = liveDeviceID
    }
}

struct XPadCloudRemoteSettings: Codable, Equatable {
    var region: XPadCloudRegion = .defaultForLocale
    var quality: XPadStreamQuality = .hq1080p
    var keepScreenAwake: Bool = true
    var preferDesktopSafariUA: Bool = true
    var fillScreen: Bool = false
    var showStreamHUD: Bool = true
    var customRemoteServerURL: String = ""
}

struct XPadGamePassTitle: Identifiable, Hashable {
    let id: String
    let title: String
    let genre: String
    let touchControls: Bool
    let badge: String
    let searchQuery: String

    func launchURL(region: XPadCloudRegion) -> URL {
        let encoded = searchQuery.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let raw = "https://www.xbox.com/\(region.rawValue)/play/search?q=\(encoded)"
        return URL(string: raw) ?? URL(string: "https://www.xbox.com/\(region.rawValue)/play")!
    }
}

enum XPadWebStreamSession: Identifiable, Equatable {
    case gamePassHome(region: XPadCloudRegion)
    case gamePassTitle(title: XPadGamePassTitle, region: XPadCloudRegion)
    case remotePlayWeb(region: XPadCloudRegion, consoleName: String?)
    case customServer(name: String, url: URL)

    var id: String {
        switch self {
        case .gamePassHome(let r): return "gp-home-\(r.rawValue)"
        case .gamePassTitle(let t, _): return "gp-title-\(t.id)"
        case .remotePlayWeb(let r, let name): return "rp-\(r.rawValue)-\(name ?? "any")"
        case .customServer(let name, let url): return "custom-\(name)-\(url.absoluteString)"
        }
    }

    var displayTitle: String {
        switch self {
        case .gamePassHome: return "Xbox Cloud Gaming (Game Pass)"
        case .gamePassTitle(let t, _): return t.title
        case .remotePlayWeb(_, let name):
            if let name, !name.isEmpty {
                return "Remote Play · \(name)"
            }
            return "Xbox Remote Play"
        case .customServer(let name, _): return name
        }
    }

    var modeBadge: String {
        switch self {
        case .gamePassHome, .gamePassTitle: return "GAME PASS CLOUD"
        case .remotePlayWeb: return "REMOTE PLAY"
        case .customServer: return "LAN STREAM"
        }
    }

    var url: URL {
        switch self {
        case .gamePassHome(let r):
            return URL(string: "https://www.xbox.com/\(r.rawValue)/play")!
        case .gamePassTitle(let t, let r):
            return t.launchURL(region: r)
        case .remotePlayWeb(let r, _):
            return URL(string: "https://www.xbox.com/\(r.rawValue)/play/consoles")!
        case .customServer(_, let url):
            return url
        }
    }
}

enum XPadGamePassCatalog {
    static let featuredTitles: [XPadGamePassTitle] = [
        XPadGamePassTitle(id: "halo-infinite", title: "Halo Infinite", genre: "FPS", touchControls: false, badge: "60 FPS · Cloud", searchQuery: "Halo Infinite"),
        XPadGamePassTitle(id: "forza-horizon-5", title: "Forza Horizon 5", genre: "Racing", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Forza Horizon 5"),
        XPadGamePassTitle(id: "starfield", title: "Starfield", genre: "Sci-Fi RPG", touchControls: false, badge: "Series X Cloud", searchQuery: "Starfield"),
        XPadGamePassTitle(id: "forza-motorsport-2023", title: "Forza Motorsport", genre: "Sim Racing", touchControls: false, badge: "60 FPS · Cloud", searchQuery: "Forza Motorsport"),
        XPadGamePassTitle(id: "halo-mcc", title: "Halo: The Master Chief Collection", genre: "FPS Collection", touchControls: false, badge: "6 Games in 1", searchQuery: "Master Chief Collection"),
        XPadGamePassTitle(id: "gears-5", title: "Gears 5", genre: "Shooter", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Gears 5"),
        XPadGamePassTitle(id: "sea-of-thieves", title: "Sea of Thieves", genre: "Adventure", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Sea of Thieves"),
        XPadGamePassTitle(id: "hifi-rush", title: "Hi-Fi RUSH", genre: "Rhythm Action", touchControls: true, badge: "60 FPS · Touch", searchQuery: "Hi-Fi RUSH"),
        XPadGamePassTitle(id: "msfs", title: "Microsoft Flight Simulator", genre: "Simulation", touchControls: true, badge: "Cloud Streaming", searchQuery: "Flight Simulator"),
        XPadGamePassTitle(id: "doom-eternal", title: "DOOM Eternal", genre: "FPS", touchControls: false, badge: "60 FPS · Cloud", searchQuery: "DOOM Eternal"),
        XPadGamePassTitle(id: "skyrim-se", title: "Skyrim Special Edition", genre: "RPG", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Skyrim"),
        XPadGamePassTitle(id: "fallout-4", title: "Fallout 4", genre: "RPG", touchControls: false, badge: "60 FPS · Cloud", searchQuery: "Fallout 4"),
        XPadGamePassTitle(id: "ori-wotw", title: "Ori and the Will of the Wisps", genre: "Platformer", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Ori"),
        XPadGamePassTitle(id: "grounded", title: "Grounded", genre: "Survival", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Grounded"),
        XPadGamePassTitle(id: "psychonauts-2", title: "Psychonauts 2", genre: "Platformer", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Psychonauts 2"),
        XPadGamePassTitle(id: "minecraft-legends", title: "Minecraft Legends", genre: "Action Strategy", touchControls: true, badge: "Touch + Gamepad", searchQuery: "Minecraft Legends"),
        XPadGamePassTitle(id: "indiana-jones", title: "Indiana Jones and the Great Circle", genre: "Adventure", touchControls: false, badge: "Series X Cloud", searchQuery: "Indiana Jones"),
        XPadGamePassTitle(id: "lies-of-p", title: "Lies of P", genre: "Action RPG", touchControls: false, badge: "60 FPS · Cloud", searchQuery: "Lies of P"),
        XPadGamePassTitle(id: "dead-space", title: "Dead Space (Remake)", genre: "Survival Horror", touchControls: false, badge: "Series X Cloud", searchQuery: "Dead Space"),
        XPadGamePassTitle(id: "pentiment", title: "Pentiment", genre: "Narrative RPG", touchControls: true, badge: "Ideal for Touch", searchQuery: "Pentiment"),
    ]
}

/// Sends Xbox One / Xbox Series X|S SmartGlass UDP port 5050 power-on packets over LAN.
enum XPadXboxPowerWake {
    static func buildPowerOnPacket(liveDeviceID: String) -> Data? {
        let trimmed = liveDeviceID.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !trimmed.isEmpty, let idBytes = trimmed.data(using: .ascii) else { return nil }

        var payload = Data()
        payload.append(0x00)
        payload.append(UInt8(idBytes.count))
        payload.append(idBytes)
        payload.append(0x00)

        var packet = Data()
        packet.append(contentsOf: [0xDD, 0x02, 0x00])
        packet.append(UInt8(payload.count))
        packet.append(contentsOf: [0x00, 0x00])
        packet.append(payload)
        return packet
    }

    static func wakeConsole(ipAddress: String, liveDeviceID: String) async -> Result<String, Error> {
        let hostStr = ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !hostStr.isEmpty else {
            return .failure(NSError(domain: "com.xpad.remote", code: 1, userInfo: [NSLocalizedDescriptionKey: "Console IP address is empty."]))
        }
        guard let packet = buildPowerOnPacket(liveDeviceID: liveDeviceID) else {
            return .failure(NSError(domain: "com.xpad.remote", code: 2, userInfo: [NSLocalizedDescriptionKey: "Enter a valid Xbox Live Device ID (e.g. FD00...)."]))
        }

        let host = NWEndpoint.Host(hostStr)
        guard let port = NWEndpoint.Port(rawValue: 5050) else {
            return .failure(NSError(domain: "com.xpad.remote", code: 3, userInfo: [NSLocalizedDescriptionKey: "Invalid UDP port 5050."]))
        }

        let connection = NWConnection(host: host, port: port, using: .udp)
        let queue = DispatchQueue(label: "com.xpad.xbox.wake")
        connection.start(queue: queue)

        // Send 5 power-on UDP bursts (standard Xbox SmartGlass wake protocol)
        for _ in 0..<5 {
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                connection.send(content: packet, completion: .contentProcessed { _ in
                    cont.resume()
                })
            }
            try? await Task.sleep(nanoseconds: 180_000_000)
        }
        connection.cancel()
        return .success("Sent 5 Xbox Power-On packets (UDP 5050) to \(hostStr).")
    }
}

@MainActor
final class XPadCloudRemoteManager: ObservableObject {
    @Published var settings: XPadCloudRemoteSettings = XPadCloudRemoteSettings()
    @Published var consoles: [XPadHomeXboxConsole] = []
    @Published var activeStream: XPadWebStreamSession?
    @Published var wakeStatusMessage: String?
    @Published var isWakingConsole: Bool = false

    private let settingsURL: URL
    private let consolesURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("XPad", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        settingsURL = dir.appendingPathComponent("cloud_remote.json")
        consolesURL = dir.appendingPathComponent("consoles.json")
        load()
    }

    func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            try? data.write(to: settingsURL, options: .atomic)
        }
    }

    func saveConsoles() {
        if let data = try? JSONEncoder().encode(consoles) {
            try? data.write(to: consolesURL, options: .atomic)
        }
    }

    func addConsole(_ console: XPadHomeXboxConsole) {
        consoles.append(console)
        saveConsoles()
    }

    func removeConsole(_ console: XPadHomeXboxConsole) {
        consoles.removeAll { $0.id == console.id }
        saveConsoles()
    }

    func launchGamePassHome() {
        activeStream = .gamePassHome(region: settings.region)
    }

    func launchGamePassTitle(_ title: XPadGamePassTitle) {
        activeStream = .gamePassTitle(title: title, region: settings.region)
    }

    func launchRemotePlay(console: XPadHomeXboxConsole? = nil) {
        activeStream = .remotePlayWeb(region: settings.region, consoleName: console?.name)
    }

    func launchCustomServer() -> Bool {
        let trimmed = settings.customRemoteServerURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: trimmed) else { return false }
        activeStream = .customServer(name: "Local Xbox Stream", url: url)
        return true
    }

    func wakeConsole(_ console: XPadHomeXboxConsole) async {
        isWakingConsole = true
        wakeStatusMessage = "Waking \(console.name) (\(console.ipAddress))..."
        defer { isWakingConsole = false }

        let result = await XPadXboxPowerWake.wakeConsole(
            ipAddress: console.ipAddress,
            liveDeviceID: console.liveDeviceID
        )
        switch result {
        case .success(let msg):
            wakeStatusMessage = msg
        case .failure(let err):
            wakeStatusMessage = "Wake failed: \(err.localizedDescription)"
        }
    }

    private func load() {
        if let data = try? Data(contentsOf: settingsURL),
           let decoded = try? JSONDecoder().decode(XPadCloudRemoteSettings.self, from: data) {
            settings = decoded
        }
        if let data = try? Data(contentsOf: consolesURL),
           let decoded = try? JSONDecoder().decode([XPadHomeXboxConsole].self, from: data) {
            consoles = decoded
        }
    }
}
