import Foundation
import QuartzCore

struct XPadXemuLaunchConfig {
    let titleName: String
    let isDashboard: Bool
    let bootromPath: String
    let flashromPath: String
    let eepromPath: String
    let hddPath: String
    let dvdPath: String?
    let surfaceScale: Int
    let memoryMB: Int
    let vsync: Bool
    let shaderCache: Bool
    let useUniversalJIT: Bool
    let configFileURL: URL
    let logFileURL: URL
}

@MainActor
final class XPadXemuRunner: ObservableObject {
    enum RunnerState: Equatable {
        case unavailable(String)
        case ready
        case running(String)
        case exited(Int32)
        case failed(String)

        var isRunning: Bool {
            if case .running = self { return true }
            return false
        }
    }

    private typealias XemuMainFn = @convention(c) (Int32, UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32
    private typealias XemuPrimeCoroutinesFn = @convention(c) (CUnsignedInt) -> Void
    private typealias XemuSetExternalMetalLayerFn = @convention(c) (UnsafeMutableRawPointer?) -> Void
    private typealias XemuRequestShutdownFn = @convention(c) () -> Void
    private typealias QemuSystemResetRequestFn = @convention(c) (Int32) -> Void
    private typealias XemuTouchCallbackFn = @convention(c) (Int32, Int64, Float, Float) -> Void
    private typealias XemuSetTouchCallbackFn = @convention(c) (XemuTouchCallbackFn?) -> Void

    private static let qemuResetCauseGuestReset: Int32 = 7

    @Published private(set) var state: RunnerState = .unavailable("Checking libxemu-ios-core.dylib...")
    @Published private(set) var statusText: String = "Idle"

    private var handle: UnsafeMutableRawPointer?
    private var entryPoint: XemuMainFn?
    private var primeCoroutines: XemuPrimeCoroutinesFn?
    private var setExternalMetalLayer: XemuSetExternalMetalLayerFn?
    private var requestShutdownFn: XemuRequestShutdownFn?
    private var requestResetFn: QemuSystemResetRequestFn?
    private var setTouchCallbackFn: XemuSetTouchCallbackFn?
    private var workerThread: Thread?

    init() {
        refreshAvailability()
    }

    static func coreDylibURL(in bundle: Bundle = .main) -> URL? {
        let candidates = [
            bundle.bundleURL.appendingPathComponent("Frameworks/libxemu-ios-core.dylib"),
            bundle.privateFrameworksURL?.appendingPathComponent("libxemu-ios-core.dylib")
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
            statusText = "Original Xbox core ready"
        } else {
            state = .unavailable("libxemu-ios-core.dylib is not embedded in this build.")
            statusText = "Core missing"
        }
    }

    func primeCoroutinesBeforeJIT(reserve: CUnsignedInt = 640) throws {
        try ensureLoaded()
        if let prime = primeCoroutines {
            prime(reserve)
            statusText = "Coroutine pool primed (\(reserve))"
        }
    }

    func attachMetalLayer(_ layer: CAMetalLayer?) {
        try? ensureLoaded()
        let ptr = layer.map { Unmanaged.passUnretained($0).toOpaque() }
        setExternalMetalLayer?(ptr)
    }

    func writeConfig(_ config: XPadXemuLaunchConfig) throws {
        let dir = config.configFileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        func tomlString(_ raw: String) -> String {
            let escaped = raw
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            return "\"\(escaped)\""
        }

        let dvdValue = config.dvdPath.map { tomlString($0) } ?? "\"\""
        let memLimit = (config.memoryMB >= 128) ? "128" : "64"

        let toml = """
        [general]
        show_welcome = false

        [input]
        auto_bind = true

        [display]
        renderer = "VULKAN"

        [display.quality]
        surface_scale = \(max(1, min(4, config.surfaceScale)))

        [display.window]
        vsync = \(config.vsync ? "true" : "false")
        fullscreen_on_startup = true

        [audio]
        use_dsp = false

        [sys]
        mem_limit = '\(memLimit)'

        [sys.files]
        bootrom_path = \(tomlString(config.bootromPath))
        flashrom_path = \(tomlString(config.flashromPath))
        eeprom_path = \(tomlString(config.eepromPath))
        hdd_path = \(tomlString(config.hddPath))
        dvd_path = \(dvdValue)

        [net]
        enable = true
        backend = 'user'

        [perf]
        hard_fpu = true
        cache_shaders = \(config.shaderCache ? "true" : "false")
        """

        try toml.write(to: config.configFileURL, atomically: true, encoding: .utf8)
    }

    func launch(config: XPadXemuLaunchConfig, metalLayer: CAMetalLayer?) {
        guard !state.isRunning else { return }

        do {
            try ensureLoaded()
            try writeConfig(config)
            guard let entry = entryPoint else {
                throw NSError(
                    domain: "com.xpad.app.xemu",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "xemu_ios_main symbol not resolved."]
                )
            }

            if config.useUniversalJIT {
                setenv("XEMU_IOS_UNIVERSAL_JIT", "1", 1)
            } else {
                unsetenv("XEMU_IOS_UNIVERSAL_JIT")
            }

            if let layer = metalLayer {
                let ptr = Unmanaged.passUnretained(layer).toOpaque()
                setExternalMetalLayer?(ptr)
            }

            let logDir = config.logFileURL.deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: logDir, withIntermediateDirectories: true)

            let args = ["xemu", "-config_path", config.configFileURL.path]
            state = .running(config.titleName)
            statusText = config.isDashboard ? "Booting Original Xbox Dashboard..." : "Running \(config.titleName)"

            let thread = Thread { [weak self] in
                var cArgs = args.map { strdup($0) }
                defer {
                    cArgs.forEach { if let p = $0 { free(p) } }
                }
                let exitCode = cArgs.withUnsafeMutableBufferPointer { buf -> Int32 in
                    entry(Int32(buf.count), buf.baseAddress)
                }
                Task { @MainActor [weak self] in
                    self?.workerThread = nil
                    self?.state = .exited(exitCode)
                    self?.statusText = "Exited (\(exitCode))"
                }
            }
            thread.name = "com.xpad.xemu.main"
            thread.qualityOfService = .userInteractive
            thread.stackSize = 8 * 1024 * 1024
            workerThread = thread
            thread.start()
        } catch {
            state = .failed(error.localizedDescription)
            statusText = error.localizedDescription
        }
    }

    func resetConsole() {
        requestResetFn?(Self.qemuResetCauseGuestReset)
        statusText = "Console reset requested"
    }

    func stop() {
        requestShutdownFn?()
        statusText = "Shutting down Original Xbox core..."
    }

    private func ensureLoaded() throws {
        if entryPoint != nil { return }
        guard let url = Self.coreDylibURL() else {
            throw NSError(
                domain: "com.xpad.app.xemu",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: "libxemu-ios-core.dylib is not embedded in XPad.app/Frameworks."]
            )
        }
        guard let h = dlopen(url.path, RTLD_NOW | RTLD_LOCAL) else {
            let err = dlerror().map { String(cString: $0) } ?? "unknown dlopen error"
            throw NSError(
                domain: "com.xpad.app.xemu",
                code: 500,
                userInfo: [NSLocalizedDescriptionKey: "dlopen(xemu) failed: \(err)"]
            )
        }
        guard let mainSym = dlsym(h, "xemu_ios_main") else {
            let err = dlerror().map { String(cString: $0) } ?? "missing xemu_ios_main"
            throw NSError(
                domain: "com.xpad.app.xemu",
                code: 501,
                userInfo: [NSLocalizedDescriptionKey: err]
            )
        }
        handle = h
        entryPoint = unsafeBitCast(mainSym, to: XemuMainFn.self)

        if let sym = dlsym(h, "xemu_ios_coroutine_prime_global_pool") {
            primeCoroutines = unsafeBitCast(sym, to: XemuPrimeCoroutinesFn.self)
        }
        if let sym = dlsym(h, "xemu_ios_set_external_metal_layer") {
            setExternalMetalLayer = unsafeBitCast(sym, to: XemuSetExternalMetalLayerFn.self)
        }
        if let sym = dlsym(h, "xemu_ios_request_shutdown") {
            requestShutdownFn = unsafeBitCast(sym, to: XemuRequestShutdownFn.self)
        }
        if let sym = dlsym(h, "qemu_system_reset_request") {
            requestResetFn = unsafeBitCast(sym, to: QemuSystemResetRequestFn.self)
        }
        if let sym = dlsym(h, "xemu_ios_set_gameplay_touch_event_callback") {
            setTouchCallbackFn = unsafeBitCast(sym, to: XemuSetTouchCallbackFn.self)
        }
    }
}
