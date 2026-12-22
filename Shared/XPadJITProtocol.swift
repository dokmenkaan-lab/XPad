import Foundation

enum XPadJITOperation: String {
    case probeTXM
    case prepare
    case resetDDI
    case enable
}

enum XPadJITScriptMode: String, CaseIterable, Identifiable, Codable {
    case universal = "universal"
    case legacy = "legacy"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .universal:
            return "Universal (brk #0xf00d · iPadOS 26/27 TXM)"
        case .legacy:
            return "Legacy (brk #0x69 · Classic TXM)"
        }
    }

    var shortName: String {
        switch self {
        case .universal: return "Universal"
        case .legacy: return "Legacy"
        }
    }
}

enum XPadJITOutcome: String {
    case succeeded
    case unreachable
    case failed
}

enum XPadJITIPC {
    private enum Key {
        static let operation = "xpad.jit.op"
        static let scriptMode = "xpad.jit.script"
        static let pairingData = "xpad.jit.pairing"
        static let targetPID = "xpad.jit.pid"
        static let forceScript = "xpad.jit.force"
        static let outcome = "xpad.jit.outcome"
        static let detail = "xpad.jit.detail"
        static let txmPresent = "xpad.jit.txm"
        static let ddiMounted = "xpad.jit.ddi"
        static let transcript = "xpad.jit.transcript"
    }

    struct Request {
        var operation: XPadJITOperation
        var scriptMode: XPadJITScriptMode = .universal
        var pairingData: Data?
        var targetPID: Int32?
        var forceScript: Bool = false

        var userInfo: [AnyHashable: Any] {
            var dict: [AnyHashable: Any] = [
                Key.operation: operation.rawValue,
                Key.scriptMode: scriptMode.rawValue,
                Key.forceScript: NSNumber(value: forceScript)
            ]
            if let pairingData {
                dict[Key.pairingData] = pairingData
            }
            if let targetPID {
                dict[Key.targetPID] = NSNumber(value: targetPID)
            }
            return dict
        }

        init(
            operation: XPadJITOperation,
            scriptMode: XPadJITScriptMode = .universal,
            pairingData: Data? = nil,
            targetPID: Int32? = nil,
            forceScript: Bool = false
        ) {
            self.operation = operation
            self.scriptMode = scriptMode
            self.pairingData = pairingData
            self.targetPID = targetPID
            self.forceScript = forceScript
        }

        init?(userInfo: [AnyHashable: Any]?) {
            guard let userInfo,
                  let rawOp = userInfo[Key.operation] as? String,
                  let op = XPadJITOperation(rawValue: rawOp) else {
                return nil
            }
            self.operation = op
            if let rawScript = userInfo[Key.scriptMode] as? String,
               let parsed = XPadJITScriptMode(rawValue: rawScript) {
                self.scriptMode = parsed
            } else {
                self.scriptMode = .universal
            }
            self.pairingData = userInfo[Key.pairingData] as? Data
            if let num = userInfo[Key.targetPID] as? NSNumber {
                self.targetPID = num.int32Value
            }
            if let force = userInfo[Key.forceScript] as? NSNumber {
                self.forceScript = force.boolValue
            }
        }
    }

    struct Reply {
        var outcome: XPadJITOutcome = .failed
        var detail: String = ""
        var txmPresent: Bool?
        var ddiMounted: Bool?
        var transcript: [String] = []

        var userInfo: [AnyHashable: Any] {
            var dict: [AnyHashable: Any] = [
                Key.outcome: outcome.rawValue,
                Key.detail: detail,
                Key.transcript: transcript
            ]
            if let txmPresent {
                dict[Key.txmPresent] = NSNumber(value: txmPresent)
            }
            if let ddiMounted {
                dict[Key.ddiMounted] = NSNumber(value: ddiMounted)
            }
            return dict
        }

        init() {}

        init(userInfo: [AnyHashable: Any]?) {
            guard let userInfo else { return }
            if let raw = userInfo[Key.outcome] as? String,
               let parsed = XPadJITOutcome(rawValue: raw) {
                self.outcome = parsed
            }
            self.detail = (userInfo[Key.detail] as? String) ?? ""
            if let txm = userInfo[Key.txmPresent] as? NSNumber {
                self.txmPresent = txm.boolValue
            }
            if let ddi = userInfo[Key.ddiMounted] as? NSNumber {
                self.ddiMounted = ddi.boolValue
            }
            if let lines = userInfo[Key.transcript] as? [String] {
                self.transcript = lines
            }
        }
    }
}
