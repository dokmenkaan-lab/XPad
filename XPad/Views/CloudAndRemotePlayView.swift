import SwiftUI
import UIKit
import WebKit

struct CloudRemoteHubSheet: View {
    enum HubTab: String, CaseIterable, Identifiable {
        case gamePass = "Game Pass Cloud"
        case remotePlay = "Remote Play"
        case settings = "Stream Settings"

        var id: String { rawValue }
    }

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var cloudManager: XPadCloudRemoteManager
    @EnvironmentObject private var controllerHub: XPadControllerHub
    @EnvironmentObject private var store: XPadStore

    @State private var activeTab: HubTab
    @State private var searchQuery: String = ""
    @State private var touchOnly: Bool = false
    @State private var showAddConsole = false

    init(initialTab: HubTab = .gamePass) {
        _activeTab = State(initialValue: initialTab)
    }

    private var filteredCloudTitles: [XPadGamePassTitle] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return XPadGamePassCatalog.featuredTitles.filter { item in
            if touchOnly && !item.touchControls { return false }
            if q.isEmpty { return true }
            return item.title.lowercased().contains(q)
                || item.genre.lowercased().contains(q)
                || item.badge.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                XPadPalette.obsidian.ignoresSafeArea()

                VStack(spacing: 14) {
                    HStack(spacing: 12) {
                        Picker("Mode", selection: $activeTab) {
                            ForEach(HubTab.allCases) { tab in
                                Text(tab.rawValue).tag(tab)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 440)

                        Spacer()

                        HStack(spacing: 6) {
                            Image(systemName: controllerHub.hasPhysicalController ? "gamecontroller.fill" : "hand.tap.fill")
                                .foregroundColor(controllerHub.hasPhysicalController ? XPadPalette.xboxGlow : .cyan)
                            Text(controllerHub.hasPhysicalController ? "Gamepad Ready" : "Touch / Gamepad")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                    switch activeTab {
                    case .gamePass:
                        gamePassTab
                    case .remotePlay:
                        remotePlayTab
                    case .settings:
                        streamSettingsTab
                    }
                }
            }
            .navigationTitle("Xbox Cloud & Remote Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                if activeTab == .remotePlay {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showAddConsole = true
                        } label: {
                            Label("Add Xbox", systemImage: "plus.circle.fill")
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddConsole) {
                AddXboxConsoleSheet { console in
                    cloudManager.addConsole(console)
                    store.showToast("Saved \(console.name)")
                }
            }
        }
    }

    // MARK: - Tab 1: Xbox Cloud Gaming (Game Pass)

    private var gamePassTab: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Hero Launch Banner
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: "cloud.fill")
                                    .font(.title2.bold())
                                    .foregroundColor(XPadPalette.xboxGlow)
                                Text("Xbox Cloud Gaming (Game Pass)")
                                    .font(.title3.weight(.black))
                                    .foregroundColor(.white)
                            }
                            Text("Stream hundreds of Xbox Series X|S & Xbox One Game Pass titles directly on your \(store.profile.displayName) — no ROM dumps or JIT needed.")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        Spacer()
                    }

                    HStack(spacing: 12) {
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                cloudManager.launchGamePassHome()
                            }
                        } label: {
                            Label("Open Full Game Pass Library", systemImage: "play.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(XPadPalette.xboxGlow))
                        }

                        Text("\(cloudManager.settings.region.label) · \(cloudManager.settings.quality.rawValue)")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(
                            LinearGradient(
                                colors: [XPadPalette.xboxGreen.opacity(0.55), XPadPalette.surface],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(XPadPalette.xboxGlow.opacity(0.45), lineWidth: 1))

                // Search & Touch Filter
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.white.opacity(0.5))
                        TextField("Search featured Game Pass Cloud titles...", text: $searchQuery)
                            .textFieldStyle(.plain)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))

                    Button {
                        touchOnly.toggle()
                    } label: {
                        Label("Touch Controls", systemImage: "hand.tap.fill")
                            .font(.caption.weight(.bold))
                            .foregroundColor(touchOnly ? .black : .white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(touchOnly ? Color.cyan : Color.white.opacity(0.09)))
                    }
                }

                Text("QUICK-LAUNCH FEATURED CLOUD TITLES (\(filteredCloudTitles.count))")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white.opacity(0.55))

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                    ForEach(filteredCloudTitles) { title in
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                cloudManager.launchGamePassTitle(title)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(title.badge)
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundColor(title.touchControls ? .black : .white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(title.touchControls ? Color.cyan : XPadPalette.xboxGreen.opacity(0.85)))
                                    Spacer()
                                    Image(systemName: "play.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(XPadPalette.xboxGlow)
                                }

                                Text(title.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Text(title.genre)
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.65))
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .xpadGlassCard(border: XPadPalette.xboxNeon.opacity(0.28), radius: 14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }

    // MARK: - Tab 2: Xbox Remote Play

    private var remotePlayTab: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Hero Remote Play Banner
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "tv.and.mediabox")
                            .font(.title2.bold())
                            .foregroundColor(XPadPalette.bladeCobalt)
                        Text("Xbox Remote Play (Home Console)")
                            .font(.title3.weight(.black))
                            .foregroundColor(.white)
                    }
                    Text("Stream your own Xbox Series X|S or Xbox One directly to your iPad over home Wi-Fi or remotely over the internet — play every installed game on your console.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))

                    HStack(spacing: 12) {
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                cloudManager.launchRemotePlay()
                            }
                        } label: {
                            Label("Connect to My Xbox Console", systemImage: "antenna.radiowaves.left.and.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(XPadPalette.bladeCobalt))
                        }

                        if !cloudManager.settings.customRemoteServerURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Button {
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    _ = cloudManager.launchCustomServer()
                                }
                            } label: {
                                Label("Open LAN Streamer", systemImage: "network")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                                    .background(Capsule().fill(Color.white.opacity(0.12)))
                            }
                        }
                    }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(
                            LinearGradient(
                                colors: [XPadPalette.bladeCobalt.opacity(0.45), XPadPalette.surface],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(XPadPalette.bladeCobalt.opacity(0.55), lineWidth: 1))

                // Saved Consoles with Wake-on-LAN UDP 5050
                HStack {
                    Text("MY SAVED XBOX CONSOLES (LAN WAKE & QUICK CONNECT)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white.opacity(0.55))
                    Spacer()
                    Button {
                        showAddConsole = true
                    } label: {
                        Label("Add Console", systemImage: "plus")
                            .font(.caption.weight(.bold))
                            .foregroundColor(XPadPalette.xboxGlow)
                    }
                }

                if let status = cloudManager.wakeStatusMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.circle.fill")
                            .foregroundColor(XPadPalette.xboxGlow)
                        Text(status)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .xpadGlassCard(border: XPadPalette.xboxGlow.opacity(0.45), radius: 12)
                }

                if cloudManager.consoles.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "wifi.router.fill")
                            .font(.largeTitle)
                            .foregroundColor(.white.opacity(0.45))
                        Text("No Home Xbox Consoles Saved Yet")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text("You can tap \"Connect to My Xbox Console\" right now to stream via Microsoft Remote Play, or add your console's IP & Xbox Live Device ID here to wake it over LAN (UDP 5050).")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 460)
                        Button("Add Home Xbox Console") {
                            showAddConsole = true
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(XPadPalette.xboxGreen)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .xpadGlassCard(radius: 16)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 290), spacing: 14)], spacing: 14) {
                        ForEach(cloudManager.consoles) { console in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Image(systemName: console.model.iconName)
                                        .font(.title3)
                                        .foregroundColor(XPadPalette.xboxGlow)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(console.name)
                                            .font(.headline.weight(.bold))
                                            .foregroundColor(.white)
                                        Text("\(console.model.rawValue) · \(console.ipAddress)")
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.68))
                                    }
                                    Spacer()
                                    Button(role: .destructive) {
                                        cloudManager.removeConsole(console)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundColor(.red.opacity(0.85))
                                    }
                                }

                                Text("Live Device ID: \(console.liveDeviceID)")
                                    .font(.caption2.monospaced())
                                    .foregroundColor(.white.opacity(0.6))

                                HStack(spacing: 10) {
                                    Button {
                                        Task { await cloudManager.wakeConsole(console) }
                                    } label: {
                                        Label("Wake (UDP 5050)", systemImage: "power")
                                            .font(.caption.weight(.bold))
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.12)))
                                    }
                                    .disabled(cloudManager.isWakingConsole)

                                    Button {
                                        dismiss()
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                            cloudManager.launchRemotePlay(console: console)
                                        }
                                    } label: {
                                        Label("Remote Play", systemImage: "play.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundColor(.black)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(RoundedRectangle(cornerRadius: 10).fill(XPadPalette.xboxGlow))
                                    }
                                }
                            }
                            .padding(16)
                            .xpadGlassCard(border: XPadPalette.bladeCobalt.opacity(0.45), radius: 16)
                        }
                    }
                }

                // Setup Checklist
                VStack(alignment: .leading, spacing: 8) {
                    Text("HOW TO ENABLE REMOTE PLAY ON YOUR XBOX")
                        .font(.caption.weight(.bold))
                        .foregroundColor(XPadPalette.xboxGlow)
                    Text("1. On your Xbox, open Settings → Devices & connections → Remote features and check \"Enable remote features\".")
                    Text("2. Under Settings → General → Power options, select \"Sleep\" so your console can wake remotely.")
                    Text("3. Find your Console IP (Network settings) and Xbox Live Device ID (System → Console info) if you want 1-tap LAN Wake.")
                    Text("4. Tap \"Connect to My Xbox Console\" above and sign in with your Microsoft account.")
                }
                .font(.caption)
                .foregroundColor(.white.opacity(0.78))
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .xpadGlassCard(radius: 14)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }

    // MARK: - Tab 3: Stream Settings

    private var streamSettingsTab: some View {
        Form {
            Section("Xbox Cloud & Remote Play Preferences") {
                Picker("Xbox Store / Cloud Region", selection: $cloudManager.settings.region) {
                    ForEach(XPadCloudRegion.allCases) { region in
                        Text(region.label).tag(region)
                    }
                }
                Picker("Target Stream Quality", selection: $cloudManager.settings.quality) {
                    ForEach(XPadStreamQuality.allCases) { q in
                        Text(q.rawValue).tag(q)
                    }
                }
                LabeledContent("Recommended Network", value: cloudManager.settings.quality.recommendedBandwidth)
                Toggle("Keep iPad Screen Awake While Streaming", isOn: $cloudManager.settings.keepScreenAwake)
                Toggle("Use Desktop Safari User-Agent (1080p WebRTC)", isOn: $cloudManager.settings.preferDesktopSafariUA)
                Toggle("Stretch Video to Fill iPad Screen", isOn: $cloudManager.settings.fillScreen)
                Toggle("Show Minimal Stream HUD Pill", isOn: $cloudManager.settings.showStreamHUD)
            }

            Section("Optional Local LAN Stream Server (Greenlight / Custom)") {
                TextField("http://192.168.1.50:3000", text: $cloudManager.settings.customRemoteServerURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                Text("Optional: enter a local Greenlight or self-hosted Xbox streaming bridge URL on your LAN.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Account & Session") {
                Button("Save Stream Preferences") {
                    cloudManager.saveSettings()
                    store.showToast("Saved Cloud & Remote Play preferences")
                }
                Button(role: .destructive) {
                    clearXboxWebSession()
                } label: {
                    Label("Clear Xbox Sign-In Cookies & Cache", systemImage: "trash")
                }
            }
        }
        .onChange(of: cloudManager.settings) { _, _ in
            cloudManager.saveSettings()
        }
    }

    private func clearXboxWebSession() {
        let storeData = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        storeData.removeData(ofTypes: types, modifiedSince: .distantPast) {
            Task { @MainActor in
                store.showToast("Cleared Xbox Cloud / Remote Play cookies")
            }
        }
    }
}

// MARK: - Add Console Sheet

private struct AddXboxConsoleSheet: View {
    let onSave: (XPadHomeXboxConsole) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String = "Living Room Xbox"
    @State private var model: XPadHomeConsoleModel = .seriesX
    @State private var ipAddress: String = "192.168.1."
    @State private var liveDeviceID: String = "FD00"

    var body: some View {
        NavigationStack {
            Form {
                Section("Console Details") {
                    TextField("Console Name", text: $name)
                    Picker("Xbox Model", selection: $model) {
                        ForEach(XPadHomeConsoleModel.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    TextField("Local IP Address (e.g. 192.168.1.42)", text: $ipAddress)
                        .keyboardType(.decimalPad)
                    TextField("Xbox Live Device ID (e.g. FD00123456789ABC)", text: $liveDeviceID)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }

                Section("Where to Find Live Device ID") {
                    Text("On your Xbox console, go to Settings → System → Console info. Copy the 16-character \"Xbox Live device ID\" (starts with FD00).")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Add Home Xbox")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let console = XPadHomeXboxConsole(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? model.rawValue : name,
                            model: model,
                            ipAddress: ipAddress.trimmingCharacters(in: .whitespacesAndNewlines),
                            liveDeviceID: liveDeviceID.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                        )
                        onSave(console)
                        dismiss()
                    }
                    .disabled(ipAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Full-Screen Xbox Cloud / Remote Play WebRTC Player

struct XboxCloudWebSessionView: View {
    let session: XPadWebStreamSession

    @EnvironmentObject private var cloudManager: XPadCloudRemoteManager
    @EnvironmentObject private var controllerHub: XPadControllerHub

    @State private var webViewRef: WKWebView?
    @State private var isLoading: Bool = true
    @State private var showGuideOverlay: Bool = false
    @State private var fillScreen: Bool = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            XPadStreamWebView(
                initialURL: session.url,
                preferDesktopUA: cloudManager.settings.preferDesktopSafariUA,
                fillScreen: fillScreen,
                onWebViewReady: { wv in
                    webViewRef = wv
                },
                onLoadingChanged: { loading in
                    isLoading = loading
                }
            )
            .ignoresSafeArea()

            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(XPadPalette.xboxGlow)
                        .scaleEffect(1.3)
                    Text("Connecting to \(session.displayTitle)...")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                }
                .padding(20)
                .xpadGlassCard(border: XPadPalette.xboxNeon.opacity(0.45), radius: 16)
            }

            // Minimal floating HUD + Xbox Guide trigger
            VStack {
                HStack {
                    if cloudManager.settings.showStreamHUD {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(XPadPalette.xboxGlow)
                                .frame(width: 7, height: 7)
                            Text(session.modeBadge)
                                .font(.caption2.weight(.black))
                                .foregroundColor(XPadPalette.xboxGlow)
                            if controllerHub.hasPhysicalController {
                                Image(systemName: "gamecontroller.fill")
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.85))
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.black.opacity(0.58)))
                    }

                    Spacer()

                    Button(action: { showGuideOverlay = true }) {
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

            if showGuideOverlay {
                streamGuideOverlay
            }
        }
        .statusBarHidden(true)
        .onAppear {
            fillScreen = cloudManager.settings.fillScreen
            if cloudManager.settings.keepScreenAwake {
                UIApplication.shared.isIdleTimerDisabled = true
            }
            controllerHub.onGuidePressed = {
                showGuideOverlay.toggle()
            }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private var streamGuideOverlay: some View {
        ZStack {
            Color.black.opacity(0.65)
                .ignoresSafeArea()
                .onTapGesture { showGuideOverlay = false }

            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "xbox.logo")
                        .font(.title2.bold())
                        .foregroundColor(XPadPalette.xboxGlow)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(session.displayTitle)
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(session.modeBadge)
                            .font(.caption2.weight(.bold))
                            .foregroundColor(XPadPalette.xboxGlow)
                    }
                    Spacer()
                }

                Divider().overlay(Color.white.opacity(0.14))

                streamGuideBtn("Resume Stream", icon: "play.fill", accent: XPadPalette.xboxGlow) {
                    showGuideOverlay = false
                }
                streamGuideBtn("Go Back", icon: "chevron.backward", accent: .white) {
                    webViewRef?.goBack()
                    showGuideOverlay = false
                }
                streamGuideBtn("Reload Stream", icon: "arrow.clockwise", accent: .white) {
                    webViewRef?.reload()
                    showGuideOverlay = false
                }
                streamGuideBtn(fillScreen ? "Video Fit: Fill → Letterbox" : "Video Fit: Letterbox → Fill", icon: "aspectratio", accent: .white) {
                    fillScreen.toggle()
                    cloudManager.settings.fillScreen = fillScreen
                    cloudManager.saveSettings()
                    showGuideOverlay = false
                }
                streamGuideBtn("Switch to Game Pass Home", icon: "cloud.fill", accent: XPadPalette.xboxNeon) {
                    let url = URL(string: "https://www.xbox.com/\(cloudManager.settings.region.rawValue)/play")!
                    webViewRef?.load(URLRequest(url: url))
                    showGuideOverlay = false
                }
                streamGuideBtn("Switch to Remote Play Consoles", icon: "tv.and.mediabox", accent: XPadPalette.bladeCobalt) {
                    let url = URL(string: "https://www.xbox.com/\(cloudManager.settings.region.rawValue)/play/consoles")!
                    webViewRef?.load(URLRequest(url: url))
                    showGuideOverlay = false
                }
                streamGuideBtn("Exit to XPad Dashboard", icon: "house.fill", accent: .red) {
                    cloudManager.activeStream = nil
                }
            }
            .padding(22)
            .frame(maxWidth: 380)
            .xpadGlassCard(border: XPadPalette.xboxNeon.opacity(0.55), radius: 22)
        }
    }

    private func streamGuideBtn(_ title: String, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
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
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
        }
    }
}

// MARK: - WKWebView UIViewRepresentable tuned for Xbox Cloud WebRTC + OAuth + Gamepad API

private struct XPadStreamWebView: UIViewRepresentable {
    let initialURL: URL
    let preferDesktopUA: Bool
    let fillScreen: Bool
    let onWebViewReady: (WKWebView) -> Void
    let onLoadingChanged: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onLoadingChanged: onLoadingChanged)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.defaultWebpagePreferences.preferredContentMode = preferDesktopUA ? .desktop : .recommended

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = true
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false

        if preferDesktopUA {
            webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        }

        webView.load(URLRequest(url: initialURL))
        DispatchQueue.main.async {
            onWebViewReady(webView)
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let fitRule = fillScreen ? "cover" : "contain"
        let js = """
        (function() {
          var styleId = 'xpad-video-fit-style';
          var el = document.getElementById(styleId);
          if (!el) {
            el = document.createElement('style');
            el.id = styleId;
            document.head.appendChild(el);
          }
          el.textContent = 'video { object-fit: \(fitRule) !important; }';
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let onLoadingChanged: (Bool) -> Void

        init(onLoadingChanged: @escaping (Bool) -> Void) {
            self.onLoadingChanged = onLoadingChanged
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            onLoadingChanged(true)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            onLoadingChanged(false)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            onLoadingChanged(false)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            onLoadingChanged(false)
        }

        // Handle Microsoft OAuth / Xbox login popups inline inside the same WKWebView
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }

        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            decisionHandler(.grant)
        }
    }
}
