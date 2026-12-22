import QuartzCore
import SwiftUI

struct GamePlaySessionView: View {
    let session: XPadActiveSession

    @EnvironmentObject private var store: XPadStore
    @EnvironmentObject private var jitManager: XPadJITManager
    @EnvironmentObject private var controllerHub: XPadControllerHub
    @EnvironmentObject private var xemuRunner: XPadXemuRunner
    @EnvironmentObject private var xeniaRunner: XPadXeniaRunner

    @State private var hostView: XPadMetalHostView?
    @State private var hostLayer: CAMetalLayer?
    @State private var showGuideMenu = false
    @State private var showTouchControls = true
    @State private var currentFPS: Double = 0
    @State private var bootMessage: String = "Preparing console..."
    @State private var hasStarted = false
    @State private var sessionStartDate = Date()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            MetalGameSurfaceView(
                aspectFill: store.settings.aspectFill,
                targetFPS: store.settings.x360TargetFPS,
                onViewReady: { view in
                    hostView = view
                    hostLayer = view.metalLayer
                    if !hasStarted {
                        hasStarted = true
                        Task { await startEmulation(view: view) }
                    }
                },
                onGeometryChanged: { size, scale, layer in
                    hostLayer = layer
                    if session.generation == .xbox360 {
                        xeniaRunner.resize(
                            width: UInt32(max(1, size.width * scale)),
                            height: UInt32(max(1, size.height * scale)),
                            scale: Double(scale)
                        )
                    }
                },
                onFPSUpdate: { fps in
                    currentFPS = fps
                }
            )
            .ignoresSafeArea()

            // Virtual controller overlay (auto-hides if physical controller connected and enabled)
            if showTouchControls && !(store.settings.autoHideTouchWithGamepad && controllerHub.hasPhysicalController) {
                VirtualXboxControllerOverlay(
                    controllerHub: controllerHub,
                    layout: session.generation == .originalXbox ? .originalDuke : store.settings.preferredVirtualLayout,
                    opacity: store.settings.virtualControllerOpacity,
                    scale: store.settings.virtualControllerScale
                ) {
                    showGuideMenu = true
                }
            }

            // Minimal top-left HUD pill
            VStack {
                HStack {
                    if store.settings.showPerformanceHUD {
                        HStack(spacing: 10) {
                            Text(session.generation.shortLabel)
                                .font(.caption2.weight(.black))
                                .foregroundColor(XPadPalette.xboxGlow)
                            Text(String(format: "%.0f FPS", xeniaRunner.telemetry.fps > 0 ? Double(xeniaRunner.telemetry.fps) : currentFPS))
                                .font(.caption2.monospacedDigit().weight(.bold))
                                .foregroundColor(.white)
                            Text(jitManager.state.badgeTitle)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.black.opacity(0.62)))
                    }
                    Spacer()
                    Button(action: { showGuideMenu = true }) {
                        Image(systemName: "xbox.logo")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(XPadPalette.xboxGlow)
                            .padding(8)
                            .background(Circle().fill(Color.black.opacity(0.62)))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                Spacer()
            }

            // Boot / error banner when core is unavailable or initializing
            if let errorBannerText = statusBannerText {
                VStack(spacing: 14) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 38))
                        .foregroundColor(.orange)
                    Text(session.title)
                        .font(.title3.weight(.bold))
                        .foregroundColor(.white)
                    Text(errorBannerText)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.82))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 460)
                    Button("Return to Xbox Dashboard") {
                        exitSession()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(XPadPalette.xboxGreen)
                }
                .padding(28)
                .xpadGlassCard(border: Color.orange.opacity(0.45), radius: 20)
            }

            if showGuideMenu {
                inGameGuideOverlay
            }
        }
        .statusBarHidden(true)
        .onAppear {
            sessionStartDate = Date()
            controllerHub.onStateChanged = { state in
                if session.generation == .xbox360 {
                    xeniaRunner.updateTouchState(state)
                }
            }
            controllerHub.onGuidePressed = {
                showGuideMenu.toggle()
            }
        }
        .onDisappear {
            controllerHub.clearVirtualState()
        }
    }

    private var statusBannerText: String? {
        switch session.generation {
        case .originalXbox:
            if case .unavailable(let msg) = xemuRunner.state { return msg }
            if case .failed(let msg) = xemuRunner.state { return msg }
        case .xbox360:
            if case .unavailable(let msg) = xeniaRunner.state { return msg }
            if case .failed(let msg) = xeniaRunner.state { return msg }
        }
        return nil
    }

    private var inGameGuideOverlay: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()
                .onTapGesture { showGuideMenu = false }

            VStack(spacing: 14) {
                HStack {
                    Image(systemName: "xbox.logo")
                        .font(.title2.bold())
                        .foregroundColor(XPadPalette.xboxGlow)
                    Text(session.title)
                        .font(.headline.weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                }
                Divider().overlay(Color.white.opacity(0.14))

                guideButton("Resume Game", icon: "play.fill", accent: XPadPalette.xboxGlow) {
                    if session.generation == .xbox360 { xeniaRunner.setPaused(false) }
                    showGuideMenu = false
                }
                guideButton(showTouchControls ? "Hide Touch Controller" : "Show Touch Controller", icon: "gamecontroller.fill", accent: .white) {
                    showTouchControls.toggle()
                    showGuideMenu = false
                }
                guideButton(store.settings.aspectFill ? "Aspect: Fill → Fit" : "Aspect: Fit → Fill", icon: "aspectratio", accent: .white) {
                    store.settings.aspectFill.toggle()
                    store.saveSettings()
                }
                if session.generation == .originalXbox {
                    guideButton("Reset Console", icon: "arrow.counterclockwise", accent: .orange) {
                        xemuRunner.resetConsole()
                        showGuideMenu = false
                    }
                }
                guideButton("Quit to Xbox Dashboard", icon: "house.fill", accent: .red) {
                    exitSession()
                }
            }
            .padding(24)
            .frame(maxWidth: 380)
            .xpadGlassCard(border: XPadPalette.xboxNeon.opacity(0.55), radius: 22)
        }
    }

    private func guideButton(_ title: String, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(accent)
                    .frame(width: 24)
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
        }
    }

    private func startEmulation(view: XPadMetalHostView) async {
        // Attempt built-in JIT if auto-enable is on and not yet active
        var useInterpreter = false
        if store.settings.autoEnableJIT && !jitManager.state.isReadyForJIT {
            if session.generation == .originalXbox {
                try? xemuRunner.primeCoroutinesBeforeJIT(reserve: 640)
            }
            let ok = await jitManager.enableBuiltInJIT()
            if !ok && session.generation == .xbox360 {
                useInterpreter = true
                jitManager.markInterpreterFallback()
            }
        }

        switch session.generation {
        case .originalXbox:
            let isDash: Bool
            let dvdPath: String?
            let override: XPadGameOverride?
            if case .game(let g) = session {
                isDash = false
                dvdPath = g.filePath
                override = g.override
            } else {
                isDash = true
                dvdPath = nil
                override = nil
            }
            let cfg = XPadXemuLaunchConfig(
                titleName: session.title,
                isDashboard: isDash,
                bootromPath: store.resolvedOGBIOSURL(kind: "mcpx").path,
                flashromPath: store.resolvedOGBIOSURL(kind: "bios").path,
                eepromPath: store.resolvedOGBIOSURL(kind: "eeprom").path,
                hddPath: store.resolvedOGBIOSURL(kind: "hdd").path,
                dvdPath: dvdPath,
                surfaceScale: Int(override?.resolutionScale ?? Double(store.settings.ogSurfaceScale)),
                memoryMB: override?.memoryMB ?? store.settings.ogMemoryMB,
                vsync: override?.vsync ?? store.settings.ogVSync,
                shaderCache: store.settings.ogShaderCache,
                useUniversalJIT: XPadDeviceProfile.isIOS26OrNewer || (jitManager.txmPresent == true),
                configFileURL: store.xemuConfigURL,
                logFileURL: store.logsURL.appendingPathComponent("xemu-latest.log")
            )
            xemuRunner.launch(config: cfg, metalLayer: view.metalLayer)

        case .xbox360:
            guard case .game(let g) = session else {
                bootMessage = "Select an Xbox 360 ISO / XEX / XBLA title from your library."
                return
            }
            let cacheCheck = store.profile.safeJITCacheMB(requestedMB: store.settings.x360JITCacheMB)
            if let note = cacheCheck.note {
                store.showToast(note)
            }
            let cfg = XPadXeniaLaunchConfig(
                titlePath: g.filePath,
                titleName: g.title,
                storageRoot: store.x360StorageURL,
                contentRoot: store.x360ContentURL,
                cacheRoot: store.x360CacheURL,
                resolutionScale: Int(g.override.resolutionScale ?? store.settings.x360ResolutionScale),
                metalFXMode: g.override.metalFX ?? store.settings.x360MetalFX,
                jitCacheMB: cacheCheck.effectiveMB,
                targetFPS: store.settings.x360TargetFPS,
                useInterpreter: g.override.forceInterpreter ?? useInterpreter,
                vsync: g.override.vsync ?? store.settings.x360VSync,
                readbackResolve: g.override.readbackResolve ?? store.settings.x360ReadbackResolve,
                muteAudio: store.settings.muteAudio
            )
            xeniaRunner.launch(config: cfg, hostView: view)
        }
    }

    private func exitSession() {
        let elapsed = Int(Date().timeIntervalSince(sessionStartDate))
        if case .game(let g) = session {
            store.addPlaySeconds(elapsed, to: g)
        }
        switch session.generation {
        case .originalXbox: xemuRunner.stop()
        case .xbox360: xeniaRunner.stop()
        }
        store.activeSession = nil
    }
}
