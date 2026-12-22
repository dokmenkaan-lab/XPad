import Foundation
import StikJIT

/// Out-of-process helper running `StikJIT` over the local RSD tunnel.
///
/// Running debugger attach & TXM page blessing in a separate `.appex` process
/// avoids deadlocking XPad when `brk #0xf00d` or `brk #0x69` pauses host threads.
@objc(XPadJITService)
final class XPadJITService: NSObject, NSExtensionRequestHandling {
    private static let serialQueue = DispatchQueue(label: "com.xpad.app.jithelper.serial")

    private var ddiPaths: DDIPaths {
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        return DDIPaths.default(in: library.appendingPathComponent("StikJIT", isDirectory: true))
    }

    func beginRequest(with context: NSExtensionContext) {
        let inputItem = context.inputItems.first as? NSExtensionItem
        guard let request = XPadJITIPC.Request(userInfo: inputItem?.userInfo) else {
            var reply = XPadJITIPC.Reply()
            reply.detail = "Invalid XPad JIT helper request payload."
            complete(context, reply: reply)
            return
        }

        Self.serialQueue.async {
            let reply = self.handle(request)
            self.complete(context, reply: reply)
        }
    }

    private func handle(_ request: XPadJITIPC.Request) -> XPadJITIPC.Reply {
        var reply = XPadJITIPC.Reply()
        let appendLog: (String) -> Void = { line in
            reply.transcript.append(line)
        }

        switch request.operation {
        case .probeTXM:
            let txm = StikJIT.isTXMPresent
            reply.outcome = .succeeded
            reply.txmPresent = txm
            reply.detail = txm.map {
                $0 ? "TXM present (iPadOS 26/27 · Universal.js recommended)." : "TXM absent (classic debugger JIT)."
            } ?? "TXM status unknown."
            return reply

        case .resetDDI:
            do {
                try StikJIT.resetCachedDDI(at: ddiPaths)
                reply.outcome = .succeeded
                reply.ddiMounted = false
                reply.detail = "Developer Disk Image cache cleared."
                appendLog("DDI cache cleared at \(ddiPaths.imagePath)")
            } catch {
                reply.outcome = .failed
                reply.detail = "Failed to clear DDI cache: \(error.localizedDescription)"
                appendLog(reply.detail)
            }
            return reply

        case .prepare:
            guard let pairingData = request.pairingData else {
                reply.outcome = .failed
                reply.detail = "Import a pairing file before preparing JIT."
                return reply
            }
            do {
                try withTemporaryPairingFile(pairingData) { pairingURL in
                    let readiness = StikJIT.prepareDevice(
                        pairingFile: pairingURL,
                        paths: ddiPaths
                    ) { stage in
                        appendLog(Self.describe(stage))
                    }

                    switch readiness {
                    case .ready(let state):
                        reply.outcome = .succeeded
                        reply.ddiMounted = true
                        reply.txmPresent = state.isTXMPresent
                        reply.detail = "Device ready for Built-In JIT."
                    case .unreachable(let reason):
                        reply.outcome = .unreachable
                        reply.ddiMounted = false
                        reply.detail = reason
                    case .preparationFailed(let reason):
                        reply.outcome = .failed
                        reply.ddiMounted = false
                        reply.detail = reason
                    @unknown default:
                        reply.outcome = .failed
                        reply.detail = "Unknown device preparation result."
                    }
                }
            } catch {
                reply.outcome = .failed
                reply.detail = error.localizedDescription
            }
            return reply

        case .enable:
            guard let pairingData = request.pairingData else {
                reply.outcome = .failed
                reply.detail = "No pairing file imported."
                return reply
            }
            guard let targetPID = request.targetPID else {
                reply.outcome = .failed
                reply.detail = "Missing host process PID."
                return reply
            }
            reply.txmPresent = StikJIT.isTXMPresent
            let chosenScript: StikJIT.JITScript = (request.scriptMode == .legacy) ? .legacy : .universal
            do {
                try withTemporaryPairingFile(pairingData) { pairingURL in
                    appendLog("Arming StikJIT with \(request.scriptMode.shortName).js (force=\(request.forceScript))...")
                    try StikJIT.enableJIT(
                        targetPID: targetPID,
                        pairingFile: pairingURL,
                        ddiPaths: ddiPaths,
                        script: chosenScript,
                        forceScript: request.forceScript,
                        preparationProgress: { stage in
                            appendLog(Self.describe(stage))
                        },
                        progress: { line in
                            appendLog(line)
                        }
                    )
                    reply.outcome = .succeeded
                    reply.ddiMounted = true
                    let txmText = reply.txmPresent == true ? "TXM armed" : "debugger attached"
                    reply.detail = "Built-In JIT enabled (\(request.scriptMode.shortName).js · \(txmText))."
                }
            } catch {
                reply.outcome = .failed
                reply.detail = error.localizedDescription
                appendLog("Error: \(error.localizedDescription)")
            }
            return reply
        }
    }

    private func withTemporaryPairingFile<T>(_ data: Data, _ body: (URL) throws -> T) throws -> T {
        let dir = FileManager.default.temporaryDirectory
        let url = dir.appendingPathComponent("xpad-pair-\(UUID().uuidString).plist")
        try data.write(to: url, options: .atomic)
        defer { try? FileManager.default.removeItem(at: url) }
        return try body(url)
    }

    private func complete(_ context: NSExtensionContext, reply: XPadJITIPC.Reply) {
        let item = NSExtensionItem()
        item.userInfo = reply.userInfo
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }

    private static func describe(_ stage: StikJIT.PreparationStage) -> String {
        switch stage {
        case .checkingReachability:
            return "Checking LocalDevVPN / RSD loopback tunnel..."
        case .checkingDDI:
            return "Checking Developer Disk Image mount state..."
        case .downloadingDDI(let fraction, let status):
            let pct = Int((fraction * 100).rounded())
            return "Downloading DDI (\(pct)%): \(status)"
        case .mountingDDI(let fraction):
            let pct = Int((fraction * 100).rounded())
            return "Mounting DDI (\(pct)%)..."
        case .verifyingDDI:
            return "Verifying Developer Disk Image..."
        case .ready:
            return "Developer Disk Image mounted and verified."
        @unknown default:
            return "Preparing device..."
        }
    }
}
