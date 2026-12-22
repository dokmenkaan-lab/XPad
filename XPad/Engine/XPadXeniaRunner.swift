import Foundation
import UIKit

struct XPadXeniaLaunchConfig {
    let titlePath: String
    let titleName: String
    let storageRoot: URL
    let contentRoot: URL
    let cacheRoot: URL
    let resolutionScale: Int
    let metalFXMode: XPadMetalFXQuality
    let jitCacheMB: Int
    let targetFPS: Int
    let useInterpreter: Bool
    let vsync: Bool
    let readbackResolve: Bool
    let muteAudio: Bool
}

struct XPadXeniaTelemetry: Equatable {
    var fps: Float = 0
    var frameTimeMs: Float = 0
    var shadersCompiled: UInt32 = 0
    var titleID: UInt32 = 0
    var running: Bool = false
    var paused: Bool = false
    var jitActive: Bool = false
    var txmActive: Bool = false
    var status: String = "Idle"
}

/// C-ABI matching `CoreBridge/Xenia360/xpad_xenia_bridge.h`
private struct CXPadXeniaConfig {
    var storage_root: UnsafePointer<CChar>?
    var content_root: UnsafePointer<CChar>?
    var cache_root: UnsafePointer<CChar>?
    var resolution_scale: Int32
    var metalfx_mode: Int32
    var jit_cache_mb: Int32
    var target_fps: Int32
    var use_interpreter: Bool
    var vsync: Bool
    var readback_resolve: Bool
    var mute_audio: Bool
    var prefer_phase_audio: Bool
}

private struct CXPadXeniaTouchState {
    var buttons: UInt16
    var left_trigger: UInt8
    var right_trigger: UInt8
    var thumb_lx: Int16
    var thumb_ly: Int16
    var thumb_rx: Int16
    var thumb_ry: Int16
}

private struct CXPadXeniaStats {
    var fps: Float = 0
    var frame_time_ms: Float = 0
    var shaders_compiled: UInt32 = 0
    var title_id: UInt32 = 0
    var running: Bool = false
    var paused: Bool = false
    var jit_active: Bool = false
    var txm_active: Bool = false
    var status: (
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
        CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar
    ) = (
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
    )
}

@MainActor
final class XPadXeniaRunner: ObservableObject {
    enum RunnerState: Equatable {
        case unavailable(String)
        case ready
        case running(String)
        case paused(String)
        case stopped
        case failed(String)

        var isRunning: Bool {
            switch self {
            case .running, .paused: return true
            default: return false
            }
        }
    }

    private typealias InitFn = @convention(c) (UnsafePointer<CXPadXeniaConfig>?) -> Bool
    private typealias AttachViewFn = @convention(c) (UnsafeMutableRawPointer?) -> Bool
    private typealias ResizeFn = @convention(c) (UInt32, UInt32, Double) -> Void
    private typealias LaunchFn = @convention(c) (UnsafePointer<CChar>?) -> Bool
    private typealias SetTouchFn = @convention(c) (UnsafePointer<CXPadXeniaTouchState>?) -> Void
    private typealias PauseFn = @convention(c) (Bool) -> Void
    private typealias StopFn = @convention(c) () -> Void
    private typealias GetStatsFn = @convention(c) (UnsafeMutablePointer<CXPadXeniaStats>?) -> Void
    private typealias UsesTXMFn = @convention(c) () -> Bool

    @Published private(set) var state: RunnerState = .unavailable("Checking libxpad-xenia-core.dylib...")
    @Published private(set) var telemetry = XPadXeniaTelemetry()

    private var handle: UnsafeMutableRawPointer?
    private var initFn: InitFn?
    private var attachViewFn: AttachViewFn?
    private var resizeFn: ResizeFn?
    private var launchFn: LaunchFn?
    private var setTouchFn: SetTouchFn?
    private var pauseFn: PauseFn?
    private var stopFn: StopFn?
    private var getStatsFn: GetStatsFn?
    private var usesTXMFn: UsesTXMFn?
    private var statsTimer: Timer?

    init() {
        refreshAvailability()
    }

    static func coreDylibURL(in bundle: Bundle = .main) -> URL? {
        let candidates = [
            bundle.bundleURL.appendingPathComponent("Frameworks/libxpad-xenia-core.dylib"),
            bundle.privateFrameworksURL?.appendingPathComponent("libxpad-xenia-core.dylib")
        ].compactMap { $0 }
        return candidates.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    var isCoreEmbedded: Bool {
        Self.coreDylibURL() != nil
    }

    func refreshAvailability() {
        guard !state.isRunning else { return }
        if Self.coreDylibURL() != nil {
            state = .ready
            telemetry.status = "Xbox 360 core ready"
        } else {
            state = .unavailable("libxpad-xenia-core.dylib is not embedded in this build.")
            telemetry.status = "Core missing"
        }
    }

    func attachView(_ view: UIView) {
        try? ensureLoaded()
        let ptr = Unmanaged.passUnretained(view).toOpaque()
        _ = attachViewFn?(ptr)
    }

    func resize(width: UInt32, height: UInt32, scale: Double) {
        resizeFn?(width, height, scale)
    }

    func updateTouchState(_ virtual: XPadControllerHub.VirtualGamepadState) {
        var cState = CXPadXeniaTouchState(
            buttons: virtual.buttons,
            left_trigger: virtual.leftTrigger,
            right_trigger: virtual.rightTrigger,
            thumb_lx: virtual.thumbLX,
            thumb_ly: virtual.thumbLY,
            thumb_rx: virtual.thumbRX,
            thumb_ry: virtual.thumbRY
        )
        setTouchFn?(&cState)
    }

    func launch(config: XPadXeniaLaunchConfig, hostView: UIView) {
        guard !state.isRunning else { return }
        do {
            try ensureLoaded()
            guard let initFn, let attachViewFn, let launchFn else {
                throw NSError(
                    domain: "com.xpad.app.xenia",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Xenia 360 bridge symbols missing."]
                )
            }

            try FileManager.default.createDirectory(at: config.storageRoot, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: config.contentRoot, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: config.cacheRoot, withIntermediateDirectories: true)

            let fxInt: Int32 = {
                switch config.metalFXMode {
                case .off: return 0
                case .balanced: return 1
                case .quality: return 2
                }
            }()

            let initialized = config.storageRoot.path.withCString { storagePtr in
                config.contentRoot.path.withCString { contentPtr in
                    config.cacheRoot.path.withCString { cachePtr in
                        var cCfg = CXPadXeniaConfig(
                            storage_root: storagePtr,
                            content_root: contentPtr,
                            cache_root: cachePtr,
                            resolution_scale: Int32(max(1, min(3, config.resolutionScale))),
                            metalfx_mode: fxInt,
                            jit_cache_mb: Int32(max(32, min(512, config.jitCacheMB))),
                            target_fps: Int32(config.targetFPS),
                            use_interpreter: config.useInterpreter,
                            vsync: config.vsync,
                            readback_resolve: config.readbackResolve,
                            mute_audio: config.muteAudio,
                            prefer_phase_audio: true
                        )
                        return initFn(&cCfg)
                    }
                }
            }

            guard initialized else {
                state = .failed("Failed to initialize Xbox 360 emulator core.")
                return
            }

            let viewPtr = Unmanaged.passUnretained(hostView).toOpaque()
            guard attachViewFn(viewPtr) else {
                state = .failed("Failed to attach Metal view to Xbox 360 presenter.")
                return
            }

            let launched = config.titlePath.withCString { titlePtr in
                launchFn(titlePtr)
            }
            if launched {
                state = .running(config.titleName)
                telemetry.running = true
                telemetry.txmActive = usesTXMFn?() ?? false
                startTelemetryPolling()
            } else {
                state = .failed("Failed to launch title: \(config.titleName)")
            }
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func setPaused(_ paused: Bool) {
        pauseFn?(paused)
        switch state {
        case .running(let title) where paused:
            state = .paused(title)
        case .paused(let title) where !paused:
            state = .running(title)
        default:
            break
        }
    }

    func stop() {
        statsTimer?.invalidate()
        statsTimer = nil
        stopFn?()
        state = .stopped
        telemetry.running = false
        telemetry.paused = false
        telemetry.status = "Stopped"
    }

    private func startTelemetryPolling() {
        statsTimer?.invalidate()
        statsTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pollStats()
            }
        }
    }

    private func pollStats() {
        guard let getStatsFn else { return }
        var raw = CXPadXeniaStats()
        getStatsFn(&raw)
        let statusStr = withUnsafePointer(to: &raw.status) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: 256) {
                String(cString: $0)
            }
        }
        telemetry = XPadXeniaTelemetry(
            fps: raw.fps,
            frameTimeMs: raw.frame_time_ms,
            shadersCompiled: raw.shaders_compiled,
            titleID: raw.title_id,
            running: raw.running,
            paused: raw.paused,
            jitActive: raw.jit_active,
            txmActive: raw.txm_active,
            status: statusStr
        )
    }

    private func ensureLoaded() throws {
        if initFn != nil { return }
        guard let url = Self.coreDylibURL() else {
            throw NSError(
                domain: "com.xpad.app.xenia",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: "libxpad-xenia-core.dylib is not embedded in XPad.app/Frameworks."]
            )
        }
        guard let h = dlopen(url.path, RTLD_NOW | RTLD_LOCAL) else {
            let err = dlerror().map { String(cString: $0) } ?? "unknown dlopen error"
            throw NSError(
                domain: "com.xpad.app.xenia",
                code: 500,
                userInfo: [NSLocalizedDescriptionKey: "dlopen(xenia) failed: \(err)"]
            )
        }
        handle = h
        if let sym = dlsym(h, "xpad_xenia_init") { initFn = unsafeBitCast(sym, to: InitFn.self) }
        if let sym = dlsym(h, "xpad_xenia_attach_view") { attachViewFn = unsafeBitCast(sym, to: AttachViewFn.self) }
        if let sym = dlsym(h, "xpad_xenia_resize") { resizeFn = unsafeBitCast(sym, to: ResizeFn.self) }
        if let sym = dlsym(h, "xpad_xenia_launch") { launchFn = unsafeBitCast(sym, to: LaunchFn.self) }
        if let sym = dlsym(h, "xpad_xenia_set_touch_state") { setTouchFn = unsafeBitCast(sym, to: SetTouchFn.self) }
        if let sym = dlsym(h, "xpad_xenia_pause") { pauseFn = unsafeBitCast(sym, to: PauseFn.self) }
        if let sym = dlsym(h, "xpad_xenia_stop") { stopFn = unsafeBitCast(sym, to: StopFn.self) }
        if let sym = dlsym(h, "xpad_xenia_get_stats") { getStatsFn = unsafeBitCast(sym, to: GetStatsFn.self) }
        if let sym = dlsym(h, "xpad_xenia_uses_txm") { usesTXMFn = unsafeBitCast(sym, to: UsesTXMFn.self) }
    }
}
