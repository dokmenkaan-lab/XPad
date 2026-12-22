import Foundation
import Network
import UIKit

@MainActor
final class XPadJITManager: ObservableObject {
    enum JITState: Equatable {
        case idle
        case checking
        case preparing
        case arming
        case readyTXM(String)
        case debuggerAttached
        case interpreterFallback
        case failed(String)

        var badgeTitle: String {
            switch self {
            case .idle: return "JIT Idle"
            case .checking: return "Checking..."
            case .preparing: return "Mounting DDI..."
            case .arming: return "Arming JIT..."
            case .readyTXM: return "TXM Armed"
            case .debuggerAttached: return "JIT Ready"
            case .interpreterFallback: return "Interpreter"
            case .failed: return "JIT Error"
            }
        }

        var isReadyForJIT: Bool {
            switch self {
            case .readyTXM, .debuggerAttached:
                return true
            default:
                return false
            }
        }
    }

    @Published private(set) var state: JITState = .idle
    @Published private(set) var hasPairingFile: Bool = false
    @Published private(set) var pairingFileName: String = "Not imported"
    @Published private(set) var localVPNReachable: Bool = false
    @Published private(set) var txmPresent: Bool?
    @Published private(set) var ddiMounted: Bool = false
    @Published private(set) var isBusy: Bool = false
    @Published var preferredScript: XPadJITScriptMode = XPadDeviceProfile.isIOS26OrNewer ? .universal : .legacy
    @Published private(set) var logs: [String] = []

    let pairingDirectoryURL: URL
    let pairingFileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.pairingDirectoryURL = docs
            .appendingPathComponent("XPad", isDirectory: true)
            .appendingPathComponent("StikJIT", isDirectory: true)
        self.pairingFileURL = pairingDirectoryURL.appendingPathComponent("pairingFile.plist")

        try? FileManager.default.createDirectory(at: pairingDirectoryURL, withIntermediateDirectories: true)
        refreshLocalStatus()
    }

    func appendLog(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let line = "[\(formatter.string(from: Date()))] \(message)"
        logs.append(line)
        if logs.count > 200 {
            logs.removeFirst(logs.count - 200)
        }
    }

    func clearLogs() {
        logs.removeAll()
    }

    func refreshLocalStatus() {
        let fm = FileManager.default
        if fm.fileExists(atPath: pairingFileURL.path) {
            hasPairingFile = true
            pairingFileName = pairingFileURL.lastPathComponent
        } else {
            hasPairingFile = false
            pairingFileName = "Not imported"
        }

        if xpad_is_cs_debugged() || xpad_is_traced() {
            state = .debuggerAttached
        } else if case .idle = state, ddiMounted {
            state = .readyTXM(preferredScript.shortName)
        }
        probeLocalDevVPN()
    }

    func importPairingFile(from sourceURL: URL) throws {
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessed { sourceURL.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: sourceURL)
        guard !data.isEmpty else {
            throw NSError(
                domain: "com.xpad.app.jit",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Selected pairing file is empty."]
            )
        }
        try FileManager.default.createDirectory(at: pairingDirectoryURL, withIntermediateDirectories: true)
        try data.write(to: pairingFileURL, options: .atomic)
        hasPairingFile = true
        pairingFileName = sourceURL.lastPathComponent
        appendLog("Imported pairing file: \(sourceURL.lastPathComponent) (\(data.count) bytes).")
    }

    func removePairingFile() {
        try? FileManager.default.removeItem(at: pairingFileURL)
        hasPairingFile = false
        pairingFileName = "Not imported"
        appendLog("Removed pairing file.")
    }

    func probeLocalDevVPN() {
        // Check if loopback utun/VPN interface or RSD endpoint is reachable on 10.7.0.1:49151 / localhost
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "com.xpad.app.vpnprobe")
        monitor.pathUpdateHandler = { [weak self] path in
            let hasVPN = path.availableInterfaces.contains { iface in
                iface.name.hasPrefix("utun") || iface.type == .other
            }
            Task { @MainActor [weak self] in
                self?.localVPNReachable = hasVPN || path.status == .satisfied
            }
            monitor.cancel()
        }
        monitor.start(queue: queue)
    }

    func probeTXM() async {
        isBusy = true
        state = .checking
        defer { isBusy = false }

        let request = XPadJITIPC.Request(operation: .probeTXM, scriptMode: preferredScript)
        let reply = await invokeHelper(request: request, timeout: 20)
        txmPresent = reply.txmPresent
        reply.transcript.forEach { appendLog($0) }
        if reply.outcome == .succeeded {
            appendLog(reply.detail)
            if xpad_is_cs_debugged() || xpad_is_traced() {
                state = .debuggerAttached
            } else {
                state = .idle
            }
        } else {
            state = .failed(reply.detail)
            appendLog("TXM probe failed: \(reply.detail)")
        }
    }

    func prepareDeviceAndMountDDI() async {
        guard let pairingData = loadPairingData() else {
            state = .failed("Import a pairing file first.")
            appendLog("Cannot prepare device: pairing file missing.")
            return
        }
        isBusy = true
        state = .preparing
        defer { isBusy = false }

        appendLog("Preparing device via XPadJITHelper...")
        let request = XPadJITIPC.Request(
            operation: .prepare,
            scriptMode: preferredScript,
            pairingData: pairingData
        )
        let reply = await invokeHelper(request: request, timeout: 120)
        reply.transcript.forEach { appendLog($0) }
        txmPresent = reply.txmPresent ?? txmPresent

        switch reply.outcome {
        case .succeeded:
            ddiMounted = true
            localVPNReachable = true
            state = .readyTXM(preferredScript.shortName)
            appendLog("Device ready: \(reply.detail)")
        case .unreachable:
            ddiMounted = false
            localVPNReachable = false
            state = .failed("LocalDevVPN unreachable: \(reply.detail)")
            appendLog("LocalDevVPN unreachable: \(reply.detail)")
        case .failed:
            ddiMounted = false
            state = .failed(reply.detail)
            appendLog("Preparation failed: \(reply.detail)")
        }
    }

    func resetCachedDDI() async {
        isBusy = true
        defer { isBusy = false }
        let request = XPadJITIPC.Request(operation: .resetDDI)
        let reply = await invokeHelper(request: request, timeout: 25)
        reply.transcript.forEach { appendLog($0) }
        if reply.outcome == .succeeded {
            ddiMounted = false
            appendLog("DDI cache cleared.")
        } else {
            appendLog("DDI reset error: \(reply.detail)")
        }
    }

    /// Arms Built-In StikJIT for the current process PID. Returns true if JIT is ready.
    func enableBuiltInJIT(scriptOverride: XPadJITScriptMode? = nil, forceScript: Bool = false) async -> Bool {
        if xpad_is_cs_debugged() || xpad_is_traced() {
            state = .debuggerAttached
            appendLog("Debugger already attached — JIT active.")
            return true
        }
        guard let pairingData = loadPairingData() else {
            state = .failed("Import a pairing file in JIT Center first.")
            appendLog("Built-In JIT skipped: no pairing file.")
            return false
        }

        let mode = scriptOverride ?? preferredScript
        isBusy = true
        state = .arming
        defer { isBusy = false }

        appendLog("Invoking Built-In StikJIT (\(mode.shortName).js) for PID \(getpid())...")
        let request = XPadJITIPC.Request(
            operation: .enable,
            scriptMode: mode,
            pairingData: pairingData,
            targetPID: getpid(),
            forceScript: forceScript
        )
        let reply = await invokeHelper(request: request, timeout: 90)
        reply.transcript.forEach { appendLog($0) }
        txmPresent = reply.txmPresent ?? txmPresent

        if reply.outcome == .succeeded {
            ddiMounted = true
            state = (xpad_is_cs_debugged() || xpad_is_traced()) ? .debuggerAttached : .readyTXM(mode.shortName)
            appendLog(reply.detail)
            return true
        } else {
            state = .failed(reply.detail)
            appendLog("Built-In JIT failed: \(reply.detail)")
            return false
        }
    }

    func markInterpreterFallback() {
        state = .interpreterFallback
        appendLog("Switched to interpreter fallback mode (slower, no JIT required).")
    }

    func openExternalStikDebug() {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.xpad.app"
        let urlString = "stikdebug://enable-jit?bundle-id=\(bundleID)"
        openURLString(urlString, label: "StikDebug")
    }

    func openExternalAltJIT() {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.xpad.app"
        openURLString("altstore://enable-jit?bundle-id=\(bundleID)", label: "AltStore/AltJIT")
    }

    func openExternalSideStore() {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.xpad.app"
        openURLString("sidestore://enable-jit?bundle-id=\(bundleID)", label: "SideStore")
    }

    func openLocalDevVPN() {
        openURLString("localdevvpn://", label: "LocalDevVPN")
    }

    private func openURLString(_ raw: String, label: String) {
        guard let url = URL(string: raw) else { return }
        appendLog("Opening \(label) (\(raw))...")
        UIApplication.shared.open(url) { [weak self] ok in
            Task { @MainActor [weak self] in
                if !ok {
                    self?.appendLog("\(label) is not installed or blocked URL scheme.")
                }
            }
        }
    }

    private func loadPairingData() -> Data? {
        try? Data(contentsOf: pairingFileURL)
    }

    private func invokeHelper(request: XPadJITIPC.Request, timeout: TimeInterval) async -> XPadJITIPC.Reply {
        await withCheckedContinuation { continuation in
            XPadJITLauncher.launch(withPayload: request.userInfo, timeout: timeout) { _, items, error in
                if let error {
                    var reply = XPadJITIPC.Reply()
                    reply.outcome = .failed
                    reply.detail = error.localizedDescription
                    continuation.resume(returning: reply)
                    return
                }
                let firstItem = items?.first as? NSExtensionItem
                let reply = XPadJITIPC.Reply(userInfo: firstItem?.userInfo)
                continuation.resume(returning: reply)
            }
        }
    }
}
