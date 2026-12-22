import CoreHaptics
import Foundation
import GameController

/// Unified physical controller + virtual touch Xbox Input hub.
@MainActor
final class XPadControllerHub: ObservableObject {
    struct VirtualGamepadState: Equatable {
        var buttons: UInt16 = 0
        var leftTrigger: UInt8 = 0
        var rightTrigger: UInt8 = 0
        var thumbLX: Int16 = 0
        var thumbLY: Int16 = 0
        var thumbRX: Int16 = 0
        var thumbRY: Int16 = 0
    }

    // XInput button bitmasks (matches XeniOS / Microsoft XINPUT_GAMEPAD_*)
    enum ButtonMask {
        static let dpadUp: UInt16        = 0x0001
        static let dpadDown: UInt16      = 0x0002
        static let dpadLeft: UInt16      = 0x0004
        static let dpadRight: UInt16     = 0x0008
        static let start: UInt16         = 0x0010
        static let back: UInt16          = 0x0020
        static let leftThumb: UInt16     = 0x0040
        static let rightThumb: UInt16    = 0x0080
        static let leftShoulder: UInt16  = 0x0100
        static let rightShoulder: UInt16 = 0x0200
        static let guide: UInt16         = 0x0400
        static let a: UInt16             = 0x1000
        static let b: UInt16             = 0x2000
        static let x: UInt16             = 0x4000
        static let y: UInt16             = 0x8000
    }

    @Published private(set) var connectedControllers: [String] = []
    @Published private(set) var hasPhysicalController: Bool = false
    @Published var virtualState = VirtualGamepadState()

    var onNavigateUp: (() -> Void)?
    var onNavigateDown: (() -> Void)?
    var onNavigateLeft: (() -> Void)?
    var onNavigateRight: (() -> Void)?
    var onConfirm: (() -> Void)?
    var onCancel: (() -> Void)?
    var onGuidePressed: (() -> Void)?
    var onTabLeft: (() -> Void)?
    var onTabRight: (() -> Void)?
    var onStateChanged: ((VirtualGamepadState) -> Void)?

    private var observers: [NSObjectProtocol] = []
    private var hapticEngine: CHHapticEngine?

    init() {
        registerObservers()
        refreshControllers()
        prepareHaptics()
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    func setVirtualButton(_ mask: UInt16, pressed: Bool) {
        if pressed {
            virtualState.buttons |= mask
            triggerLightTap()
        } else {
            virtualState.buttons &= ~mask
        }
        onStateChanged?(virtualState)
    }

    func setVirtualTrigger(left: Bool, value: Float) {
        let clamped = UInt8(max(0, min(255, Int((value * 255.0).rounded()))))
        if left {
            virtualState.leftTrigger = clamped
        } else {
            virtualState.rightTrigger = clamped
        }
        onStateChanged?(virtualState)
    }

    func setVirtualStick(left: Bool, x: Float, y: Float) {
        let ix = Int16(max(-32767, min(32767, Int((x * 32767.0).rounded()))))
        let iy = Int16(max(-32767, min(32767, Int((y * 32767.0).rounded()))))
        if left {
            virtualState.thumbLX = ix
            virtualState.thumbLY = iy
        } else {
            virtualState.thumbRX = ix
            virtualState.thumbRY = iy
        }
        onStateChanged?(virtualState)
    }

    func clearVirtualState() {
        virtualState = VirtualGamepadState()
        onStateChanged?(virtualState)
    }

    func triggerLightTap() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45)
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.55)
        let event = CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: 0)
        do {
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try hapticEngine?.makePlayer(with: pattern)
            try player?.start(atTime: 0)
        } catch {
            // Silently ignore if engine is stopped in background.
        }
    }

    func refreshControllers() {
        let controllers = GCController.controllers()
        connectedControllers = controllers.map { $0.vendorName ?? "Game Controller" }
        hasPhysicalController = !controllers.isEmpty
        controllers.forEach { bindController($0) }
    }

    private func registerObservers() {
        let nc = NotificationCenter.default
        let c1 = nc.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refreshControllers() }
        }
        let c2 = nc.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refreshControllers() }
        }
        observers = [c1, c2]
    }

    private func bindController(_ controller: GCController) {
        guard let gp = controller.extendedGamepad else { return }

        gp.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onConfirm?() }
        }
        gp.buttonB.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onCancel?() }
        }
        gp.buttonHome?.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onGuidePressed?() }
        }
        gp.leftShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onTabLeft?() }
        }
        gp.rightShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onTabRight?() }
        }
        gp.dpad.up.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onNavigateUp?() }
        }
        gp.dpad.down.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onNavigateDown?() }
        }
        gp.dpad.left.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onNavigateLeft?() }
        }
        gp.dpad.right.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            Task { @MainActor [weak self] in self?.onNavigateRight?() }
        }
    }

    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        hapticEngine = try? CHHapticEngine()
        try? hapticEngine?.start()
    }
}
