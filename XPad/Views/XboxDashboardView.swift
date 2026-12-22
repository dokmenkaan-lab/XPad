import SwiftUI
import UniformTypeIdentifiers

struct XboxDashboardView: View {
    @EnvironmentObject private var store: XPadStore
    @EnvironmentObject private var jitManager: XPadJITManager
    @EnvironmentObject private var controllerHub: XPadControllerHub
    @EnvironmentObject private var xemuRunner: XPadXemuRunner
    @EnvironmentObject private var xeniaRunner: XPadXeniaRunner
    @EnvironmentObject private var cloudManager: XPadCloudRemoteManager

    @State private var showJITSheet = false
    @State private var showSystemSheet = false
    @State private var showSettingsSheet = false
    @State private var showCatalogSheet = false
    @State private var showCloudHub = false
    @State private var cloudHubTab: CloudRemoteHubSheet.HubTab = .gamePass
    @State private var catalogInitialTab: CatalogAndPacksSheet.ActiveTab = .packs
    @State private var catalogInitialPack: XPadGamePack?
    @State private var inspectingGame: XPadGame?
    @State private var showGameImporter = false
    @State private var autoPlayAfterImport = false
    @State private var showGuideDrawer = false
    @State private var activeBladeIndex = 0
    @State private var orbPulse = false
    @State private var focusedIndex = 0

    var body: some View {
        ZStack {
            dashboardBackground

            switch store.settings.theme {
            case .seriesXS:
                seriesXSDashboard
            case .blades360:
                blades360Dashboard
            case .originalOrb:
                originalOrbDashboard
            }

            if showGuideDrawer {
                xboxGuideOverlay
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            if let progress = store.isoInstallProgress {
                VStack {
                    Spacer()
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(XPadPalette.xboxGlow)
                            Text("ISO Kuruluyor: \(store.isoInstallingTitle ?? "Xbox Oyunu")")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer()
                            Text("\(Int(progress * 100))%")
                                .font(.caption.monospacedDigit().weight(.bold))
                                .foregroundColor(XPadPalette.xboxGlow)
                        }
                        ProgressView(value: progress)
                            .tint(XPadPalette.xboxGlow)
                    }
                    .padding(16)
                    .frame(maxWidth: 460)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.92)))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(XPadPalette.xboxNeon.opacity(0.65), lineWidth: 1))
                    .padding(.bottom, 74)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if let toast = store.toastMessage {
                VStack {
                    Spacer()
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(XPadPalette.xboxGlow)
                        Text(toast)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.black.opacity(0.86)))
                    .overlay(Capsule().stroke(XPadPalette.xboxNeon.opacity(0.65), lineWidth: 1))
                    .padding(.bottom, 26)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: store.settings.theme)
        .animation(.spring(response: 0.30, dampingFraction: 0.85), value: showGuideDrawer)
        .animation(.easeInOut(duration: 0.2), value: store.toastMessage)
        .onAppear {
            wireControllerNavigation()
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                orbPulse = true
            }
        }
        .fullScreenCover(item: $store.activeSession) { session in
            GamePlaySessionView(session: session)
                .environmentObject(store)
                .environmentObject(jitManager)
                .environmentObject(controllerHub)
                .environmentObject(xemuRunner)
                .environmentObject(xeniaRunner)
        }
        .fullScreenCover(item: $cloudManager.activeStream, onDismiss: {
            wireControllerNavigation()
        }) { streamSession in
            XboxCloudWebSessionView(session: streamSession)
                .environmentObject(cloudManager)
                .environmentObject(controllerHub)
        }
        .sheet(isPresented: $showCloudHub) {
            CloudRemoteHubSheet(initialTab: cloudHubTab)
                .environmentObject(store)
                .environmentObject(controllerHub)
                .environmentObject(cloudManager)
        }
        .sheet(isPresented: $showJITSheet) {
            JITCenterSheet()
                .environmentObject(jitManager)
                .environmentObject(store)
        }
        .sheet(isPresented: $showSystemSheet) {
            SystemFilesSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showSettingsSheet) {
            ConsoleSettingsSheet()
                .environmentObject(store)
                .environmentObject(controllerHub)
        }
        .sheet(isPresented: $showCatalogSheet) {
            CatalogAndPacksSheet(initialTab: catalogInitialTab, initialPack: catalogInitialPack)
                .environmentObject(store)
        }
        .sheet(item: $inspectingGame) { game in
            GameOverrideInspectorSheet(game: game, settings: store.settings)
                .environmentObject(store)
        }
        .fileImporter(
            isPresented: $showGameImporter,
            allowedContentTypes: [.data, .item],
            allowsMultipleSelection: true
        ) { result in
            let shouldAutoPlay = autoPlayAfterImport
            autoPlayAfterImport = false
            switch result {
            case .success(let urls):
                Task { @MainActor in
                    var firstInstalled: XPadGame?
                    for url in urls {
                        do {
                            let game = try await store.installGameAsync(from: url)
                            if firstInstalled == nil { firstInstalled = game }
                        } catch {
                            store.showToast("Kurulum hatası: \(error.localizedDescription)")
                        }
                    }
                    if shouldAutoPlay, let game = firstInstalled {
                        launchGameWithChecks(game)
                    }
                }
            case .failure(let error):
                store.showToast(error.localizedDescription)
            }
        }
    }

    // MARK: - Dynamic Background

    @ViewBuilder
    private var dashboardBackground: some View {
        switch store.settings.theme {
        case .seriesXS:
            ZStack {
                XPadPalette.obsidian.ignoresSafeArea()
                RadialGradient(
                    colors: [XPadPalette.xboxGreen.opacity(0.38), .clear],
                    center: .topTrailing,
                    startRadius: 20,
                    endRadius: 640
                )
                .ignoresSafeArea()
                RadialGradient(
                    colors: [XPadPalette.xboxNeon.opacity(0.14), .clear],
                    center: .bottomLeading,
                    startRadius: 20,
                    endRadius: 520
                )
                .ignoresSafeArea()
            }
        case .blades360:
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.11, blue: 0.15), Color(red: 0.03, green: 0.05, blue: 0.07)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        case .originalOrb:
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.01, green: 0.09, blue: 0.02), Color.black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                RadialGradient(
                    colors: [Color(red: 0.18, green: 0.80, blue: 0.24).opacity(orbPulse ? 0.34 : 0.22), .clear],
                    center: .center,
                    startRadius: 40,
                    endRadius: 540
                )
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Shared Top Header

    private var topCommandBar: some View {
        HStack(spacing: 14) {
            Button(action: { showGuideDrawer.toggle() }) {
                HStack(spacing: 8) {
                    Image(systemName: "xbox.logo")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(XPadPalette.xboxGlow)
                    Text("XPad")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().stroke(XPadPalette.xboxNeon.opacity(0.45), lineWidth: 1))
            }

            // Hardware chip badge
            HStack(spacing: 6) {
                Image(systemName: "cpu.fill")
                    .font(.caption)
                    .foregroundColor(XPadPalette.xboxNeon)
                Text(store.profile.displayName)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.06)))

            // Controller badge
            if controllerHub.hasPhysicalController {
                HStack(spacing: 5) {
                    Image(systemName: "gamecontroller.fill")
                        .foregroundColor(XPadPalette.xboxGlow)
                    Text("Controller Connected")
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(XPadPalette.xboxGreen.opacity(0.28)))
            }

            Spacer()

            // Theme quick cycle
            Menu {
                ForEach(XPadDashboardTheme.allCases) { theme in
                    Button {
                        store.settings.theme = theme
                        store.saveSettings()
                    } label: {
                        Label(theme.rawValue, systemImage: store.settings.theme == theme ? "checkmark" : "paintbrush")
                    }
                }
            } label: {
                Label(store.settings.theme.rawValue, systemImage: "paintbrush.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
            }

            // JIT live pill
            Button(action: { showJITSheet = true }) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(jitManager.state.isReadyForJIT ? XPadPalette.xboxGlow : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(jitManager.state.badgeTitle)
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(jitManager.state.isReadyForJIT ? XPadPalette.xboxGreen.opacity(0.38) : Color.orange.opacity(0.22)))
                .overlay(Capsule().stroke(jitManager.state.isReadyForJIT ? XPadPalette.xboxGlow.opacity(0.6) : Color.orange.opacity(0.5), lineWidth: 1))
            }

            Button(action: { showSettingsSheet = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(9)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: - Theme 1: Xbox Series X|S Dashboard

    private var seriesXSDashboard: some View {
        VStack(spacing: 0) {
            topCommandBar

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    // Quick Launch Hero Grid
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        heroActionCard(
                            title: "ISO Kur & Oyna",
                            subtitle: "Tek tuşla .iso / .xiso / .xex kur ve gir",
                            icon: "play.circle.fill",
                            accent: XPadPalette.xboxGlow
                        ) {
                            autoPlayAfterImport = true
                            showGameImporter = true
                        }

                        heroActionCard(
                            title: "Game Pass Cloud",
                            subtitle: "Xbox Cloud Gaming · 20+ Oyun",
                            icon: "cloud.fill",
                            accent: Color(red: 0.08, green: 0.78, blue: 0.36)
                        ) {
                            cloudHubTab = .gamePass
                            showCloudHub = true
                        }

                        heroActionCard(
                            title: "Remote Play",
                            subtitle: "Evdeki Xbox'a Bağlan & Uyandır",
                            icon: "antenna.radiowaves.left.and.right",
                            accent: XPadPalette.bladeCobalt
                        ) {
                            cloudHubTab = .remotePlay
                            showCloudHub = true
                        }

                        heroActionCard(
                            title: "60 Games & Packs",
                            subtitle: "Auto Specs · \(store.currentHardwareTier.shortName)",
                            icon: "sparkles.rectangle.stack.fill",
                            accent: XPadPalette.bladePurple
                        ) {
                            catalogInitialTab = .packs
                            catalogInitialPack = nil
                            showCatalogSheet = true
                        }

                        heroActionCard(
                            title: "Original Xbox Dash",
                            subtitle: store.systemStatus.originalXboxReady ? "BIOS Ready · Boot Real Dash" : "Import BIOS / MCPX",
                            icon: "opticaldisc.fill",
                            accent: Color(red: 0.22, green: 0.78, blue: 0.34)
                        ) {
                            if store.systemStatus.originalXboxReady {
                                store.activeSession = .originalDashboard
                            } else {
                                showSystemSheet = true
                            }
                        }

                        heroActionCard(
                            title: "BIOS & System Files",
                            subtitle: store.systemStatus.originalXboxReady ? "Verified" : "Setup Required",
                            icon: "internaldrive.fill",
                            accent: XPadPalette.bladeAmber
                        ) {
                            showSystemSheet = true
                        }
                    }

                    // Recommended Packs Carousel (tailored to detected iPad & Xbox generation)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundColor(XPadPalette.xboxGlow)
                            Text("Recommended Packs for \(store.currentHardwareTier.shortName)")
                                .font(.headline.weight(.bold))
                                .foregroundColor(.white)
                            Spacer()
                            Button {
                                catalogInitialTab = .games
                                catalogInitialPack = nil
                                showCatalogSheet = true
                            } label: {
                                Text("Browse All \(XPadCatalog.allGames.count) Games →")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(XPadPalette.xboxGlow)
                            }
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(XPadCatalog.recommendedPacks.sorted {
                                    $0.isTopPick(for: store.currentHardwareTier) && !$1.isTopPick(for: store.currentHardwareTier)
                                }) { pack in
                                    recommendedPackPill(pack)
                                }
                            }
                        }
                    }

                    // Quick Resume Row
                    if !store.quickResumeGames.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "bolt.circle.fill")
                                    .foregroundColor(XPadPalette.xboxGlow)
                                Text("Quick Resume")
                                    .font(.headline.weight(.bold))
                                    .foregroundColor(.white)
                            }
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 14) {
                                    ForEach(store.quickResumeGames) { game in
                                        gameTile(game, compact: true)
                                    }
                                }
                            }
                        }
                    }

                    // Filter Chips + Library Grid
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 10) {
                            Text("My Games & Apps")
                                .font(.title3.weight(.bold))
                                .foregroundColor(.white)
                            Spacer()
                            filterChip("All", selected: store.selectedFilter == nil) { store.selectedFilter = nil }
                            filterChip("OG Xbox", selected: store.selectedFilter == .originalXbox) { store.selectedFilter = .originalXbox }
                            filterChip("Xbox 360", selected: store.selectedFilter == .xbox360) { store.selectedFilter = .xbox360 }
                            Button(action: { store.rescanFolders() }) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Circle().fill(Color.white.opacity(0.08)))
                            }
                        }

                        if store.filteredGames.isEmpty {
                            emptyLibraryCard
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 195), spacing: 16)], spacing: 16) {
                                ForEach(Array(store.filteredGames.enumerated()), id: \.element.id) { idx, game in
                                    gameTile(game, compact: false, focused: controllerHub.hasPhysicalController && idx == focusedIndex)
                                }
                            }
                        }
                    }

                    // Bottom Core & Hardware Status Strip
                    HStack(spacing: 16) {
                        coreStatusBadge("OG Xbox Core", ready: xemuRunner.isCoreEmbedded, detail: xemuRunner.isCoreEmbedded ? "xemu + MoltenVK" : "Not embedded")
                        coreStatusBadge("Xbox 360 Core", ready: xeniaRunner.isCoreEmbedded, detail: xeniaRunner.isCoreEmbedded ? "XeniOS ARM64 + Metal" : "Not embedded")
                        coreStatusBadge("Jetsam Headroom", ready: store.profile.availableMemoryMB == 0 || store.profile.availableMemoryMB >= 1400, detail: store.profile.availableMemoryMB > 0 ? "\(store.profile.availableMemoryMB) MB free" : "\(store.profile.physicalMemoryGB) GB device")
                    }
                }
                .padding(24)
            }
        }
    }

    // MARK: - Theme 2: Xbox 360 Classic Blades (2005)

    private struct BladeItem: Identifiable {
        let id: Int
        let title: String
        let icon: String
        let color: Color
    }

    private let blades: [BladeItem] = [
        BladeItem(id: 0, title: "Games", icon: "gamecontroller.fill", color: XPadPalette.xboxGreen),
        BladeItem(id: 1, title: "Quick Resume", icon: "bolt.fill", color: XPadPalette.bladeCobalt),
        BladeItem(id: 2, title: "Console BIOS", icon: "internaldrive.fill", color: XPadPalette.bladeAmber),
        BladeItem(id: 3, title: "JIT & System", icon: "memorychip.fill", color: XPadPalette.bladeSlate),
        BladeItem(id: 4, title: "Themes", icon: "paintbrush.fill", color: XPadPalette.bladePurple),
    ]

    private var blades360Dashboard: some View {
        VStack(spacing: 0) {
            topCommandBar
            HStack(spacing: 8) {
                ForEach(blades) { blade in
                    let selected = (blade.id == activeBladeIndex)
                    Button(action: {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                            activeBladeIndex = blade.id
                        }
                    }) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22)
                                .fill(
                                    LinearGradient(
                                        colors: [blade.color.opacity(selected ? 0.92 : 0.65), blade.color.opacity(selected ? 0.55 : 0.25)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22)
                                        .stroke(Color.white.opacity(selected ? 0.45 : 0.16), lineWidth: selected ? 2 : 1)
                                )

                            if selected {
                                VStack(alignment: .leading, spacing: 18) {
                                    HStack {
                                        Image(systemName: blade.icon)
                                            .font(.title2.bold())
                                        Text(blade.title.uppercased())
                                            .font(.title2.weight(.black))
                                            .tracking(1.2)
                                        Spacer()
                                    }
                                    .foregroundColor(.white)

                                    Divider().overlay(Color.white.opacity(0.35))
                                    bladeContent(for: blade.id)
                                    Spacer()
                                }
                                .padding(24)
                            } else {
                                VStack(spacing: 12) {
                                    Image(systemName: blade.icon)
                                        .font(.title3.bold())
                                        .foregroundColor(.white)
                                    Text(blade.title.uppercased())
                                        .font(.caption.weight(.black))
                                        .foregroundColor(.white.opacity(0.95))
                                        .rotationEffect(.degrees(-90))
                                        .fixedSize()
                                }
                            }
                        }
                        .frame(maxWidth: selected ? .infinity : 64, maxHeight: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
        }
    }

    @ViewBuilder
    private func bladeContent(for bladeID: Int) -> some View {
        switch bladeID {
        case 0:
            VStack(alignment: .leading, spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        Button(action: {
                            autoPlayAfterImport = true
                            showGameImporter = true
                        }) {
                            Label("ISO Kur & Oyna", systemImage: "play.circle.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.white))
                        }
                        Button(action: {
                            cloudHubTab = .gamePass
                            showCloudHub = true
                        }) {
                            Label("Game Pass Cloud", systemImage: "cloud.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.black.opacity(0.35)))
                        }
                        Button(action: {
                            cloudHubTab = .remotePlay
                            showCloudHub = true
                        }) {
                            Label("Remote Play", systemImage: "antenna.radiowaves.left.and.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.black.opacity(0.35)))
                        }
                        Button(action: {
                            catalogInitialTab = .packs
                            catalogInitialPack = nil
                            showCatalogSheet = true
                        }) {
                            Label("60 Games & Packs", systemImage: "sparkles.rectangle.stack.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.black.opacity(0.35)))
                        }
                    }
                }
                if store.games.isEmpty {
                    emptyLibraryCard
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 14)], spacing: 14) {
                            ForEach(store.games) { game in
                                gameTile(game, compact: false)
                            }
                        }
                    }
                }
            }
        case 1:
            if store.quickResumeGames.isEmpty {
                Text("Play any game to populate Quick Resume.")
                    .foregroundColor(.white.opacity(0.85))
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 14)], spacing: 14) {
                    ForEach(store.quickResumeGames) { game in
                        gameTile(game, compact: false)
                    }
                }
            }
        case 2:
            VStack(alignment: .leading, spacing: 12) {
                Text(store.systemStatus.originalXboxReady ? "Original Xbox BIOS, MCPX & HDD verified." : "Import your Original Xbox MCPX, BIOS & HDD image to boot OG Xbox titles.")
                    .foregroundColor(.white)
                Button("Open System Files Manager") { showSystemSheet = true }
                    .buttonStyle(.borderedProminent)
                    .tint(.black.opacity(0.45))
            }
        case 3:
            VStack(alignment: .leading, spacing: 12) {
                Text("Built-In JIT: \(jitManager.state.badgeTitle)")
                    .font(.headline.bold())
                    .foregroundColor(.white)
                Text(store.profile.tuningSummary)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.88))
                Button("Open JIT Center") { showJITSheet = true }
                    .buttonStyle(.borderedProminent)
                    .tint(.black.opacity(0.45))
            }
        default:
            VStack(alignment: .leading, spacing: 12) {
                ForEach(XPadDashboardTheme.allCases) { theme in
                    Button(action: {
                        store.settings.theme = theme
                        store.saveSettings()
                    }) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(theme.rawValue).font(.headline.bold()).foregroundColor(.white)
                                Text(theme.subtitle).font(.caption).foregroundColor(.white.opacity(0.8))
                            }
                            Spacer()
                            if store.settings.theme == theme {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.32)))
                    }
                }
            }
        }
    }

    // MARK: - Theme 3: Original Xbox (2001) Orb

    private var originalOrbDashboard: some View {
        VStack(spacing: 0) {
            topCommandBar
            Spacer()
            HStack(spacing: 56) {
                VStack(alignment: .trailing, spacing: 18) {
                    orbMenuButton("PLAY GAME", icon: "play.fill") {
                        if let first = store.games.first {
                            launchGameWithChecks(first)
                        } else {
                            autoPlayAfterImport = true
                            showGameImporter = true
                        }
                    }
                    orbMenuButton("ISO KUR & OYNA", icon: "plus.circle.fill") {
                        autoPlayAfterImport = true
                        showGameImporter = true
                    }
                    orbMenuButton("GAME PASS CLOUD", icon: "cloud.fill") {
                        cloudHubTab = .gamePass
                        showCloudHub = true
                    }
                    orbMenuButton("GAMES & PACKS", icon: "sparkles.rectangle.stack.fill") {
                        catalogInitialTab = .packs
                        catalogInitialPack = nil
                        showCatalogSheet = true
                    }
                }

                // Glowing 2001 Jewel Orb centerpiece
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(red: 0.45, green: 1.0, blue: 0.50), Color(red: 0.04, green: 0.45, blue: 0.06), Color.black],
                                center: .topLeading,
                                startRadius: 12,
                                endRadius: 165
                            )
                        )
                        .frame(width: 240, height: 240)
                        .overlay(Circle().stroke(Color(red: 0.48, green: 1.0, blue: 0.55).opacity(0.75), lineWidth: 3))
                        .shadow(color: Color.green.opacity(orbPulse ? 0.85 : 0.48), radius: orbPulse ? 44 : 26)
                        .scaleEffect(orbPulse ? 1.03 : 0.98)

                    Image(systemName: "xbox.logo")
                        .font(.system(size: 118, weight: .black))
                        .foregroundColor(.white.opacity(0.94))
                }

                VStack(alignment: .leading, spacing: 18) {
                    orbMenuButton("REMOTE PLAY", icon: "antenna.radiowaves.left.and.right") {
                        cloudHubTab = .remotePlay
                        showCloudHub = true
                    }
                    orbMenuButton("MEMORY & BIOS", icon: "internaldrive.fill") { showSystemSheet = true }
                    orbMenuButton("JIT CORE", icon: "bolt.fill") { showJITSheet = true }
                    orbMenuButton("SETTINGS", icon: "gearshape.fill") { showSettingsSheet = true }
                }
            }
            Spacer()
            Text("XPAD DUAL-GENERATION CONSOLE · \(store.games.count) TITLES LOADED")
                .font(.caption.monospaced().weight(.semibold))
                .foregroundColor(XPadPalette.xboxGlow.opacity(0.85))
                .padding(.bottom, 22)
        }
    }

    private func orbMenuButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.headline.bold())
                    .foregroundColor(XPadPalette.xboxGlow)
                Text(title)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .tracking(1.1)
                    .foregroundColor(.white)
            }
            .frame(width: 230, height: 48)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.08, green: 0.34, blue: 0.10).opacity(0.85), Color.black.opacity(0.72)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(Capsule().stroke(XPadPalette.xboxGlow.opacity(0.65), lineWidth: 1.5))
        }
    }

    // MARK: - Slide-out Xbox Guide Drawer

    private var xboxGuideOverlay: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { showGuideDrawer = false }

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: "xbox.logo")
                        .font(.title.bold())
                        .foregroundColor(XPadPalette.xboxGlow)
                    Text("Xbox Guide")
                        .font(.title2.weight(.black))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { showGuideDrawer = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                Divider().overlay(Color.white.opacity(0.14))

                guideRow("ISO Kur & Oyna", icon: "play.circle.fill") {
                    showGuideDrawer = false
                    autoPlayAfterImport = true
                    showGameImporter = true
                }
                guideRow("Game Pass Cloud", icon: "cloud.fill") {
                    showGuideDrawer = false
                    cloudHubTab = .gamePass
                    showCloudHub = true
                }
                guideRow("Xbox Remote Play", icon: "antenna.radiowaves.left.and.right") {
                    showGuideDrawer = false
                    cloudHubTab = .remotePlay
                    showCloudHub = true
                }
                guideRow("60 Games & Recommended Packs", icon: "sparkles.rectangle.stack.fill") {
                    showGuideDrawer = false
                    catalogInitialTab = .packs
                    catalogInitialPack = nil
                    showCatalogSheet = true
                }
                guideRow("JIT Center (\(jitManager.state.badgeTitle))", icon: "bolt.shield.fill") { showGuideDrawer = false; showJITSheet = true }
                guideRow("BIOS & System Files", icon: "internaldrive.fill") { showGuideDrawer = false; showSystemSheet = true }
                guideRow("Console Settings", icon: "slider.horizontal.3") { showGuideDrawer = false; showSettingsSheet = true }

                Divider().overlay(Color.white.opacity(0.14))
                Text("SWITCH DASHBOARD THEME")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white.opacity(0.55))

                ForEach(XPadDashboardTheme.allCases) { theme in
                    Button {
                        store.settings.theme = theme
                        store.saveSettings()
                        showGuideDrawer = false
                    } label: {
                        HStack {
                            Text(theme.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                            Spacer()
                            if store.settings.theme == theme {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(XPadPalette.xboxGlow)
                            }
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.06)))
                    }
                }

                Spacer()
                Text(store.profile.tuningSummary)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(22)
            .frame(width: 320)
            .frame(maxHeight: .infinity)
            .background(XPadPalette.obsidian.opacity(0.96))
            .overlay(Rectangle().frame(width: 1).foregroundColor(XPadPalette.xboxNeon.opacity(0.35)), alignment: .trailing)
        }
    }

    private func guideRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .frame(width: 24)
                    .foregroundColor(XPadPalette.xboxGlow)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.45))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
        }
    }

    // MARK: - Subviews

    private func recommendedPackPill(_ pack: XPadGamePack) -> some View {
        let isTop = pack.isTopPick(for: store.currentHardwareTier)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: pack.iconName)
                    .font(.subheadline.bold())
                    .foregroundColor(isTop ? XPadPalette.xboxGlow : XPadPalette.bladeCobalt)
                Text(pack.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            Text("\(pack.games.count) games · \(pack.presetSummary)")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.72))
                .lineLimit(1)
            HStack(spacing: 8) {
                Button {
                    catalogInitialTab = .packs
                    catalogInitialPack = pack
                    showCatalogSheet = true
                } label: {
                    Text("View Pack")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }
                Button {
                    store.applyPackPreset(pack)
                } label: {
                    Label("Apply Specs", systemImage: "sparkles")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(XPadPalette.xboxGlow))
                }
            }
        }
        .padding(14)
        .frame(width: 285, alignment: .leading)
        .xpadGlassCard(border: isTop ? XPadPalette.xboxNeon.opacity(0.55) : .white.opacity(0.12), radius: 14)
    }

    private func heroActionCard(title: String, subtitle: String, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.title2.bold())
                    .foregroundColor(accent)
                Spacer(minLength: 4)
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
                    .lineLimit(1)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
            .xpadGlassCard(border: accent.opacity(0.42), radius: 16)
        }
        .buttonStyle(.plain)
    }

    private func filterChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundColor(selected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? XPadPalette.xboxGlow : Color.white.opacity(0.08)))
        }
    }

    private func gameTile(_ game: XPadGame, compact: Bool, focused: Bool = false) -> some View {
        Button(action: { launchGameWithChecks(game) }) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: game.generation == .originalXbox
                                    ? [XPadPalette.xboxGreen, Color(red: 0.03, green: 0.14, blue: 0.04)]
                                    : [XPadPalette.bladeCobalt, Color(red: 0.04, green: 0.12, blue: 0.24)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: compact ? 105 : 138)
                        .overlay(
                            Image(systemName: game.generation.iconName)
                                .font(.system(size: compact ? 34 : 44))
                                .foregroundColor(.white.opacity(0.28))
                        )

                    Text(game.generation.shortLabel)
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.black.opacity(0.55)))
                        .padding(8)
                }

                Text(game.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                HStack {
                    Text(game.fileExtension.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundColor(XPadPalette.xboxGlow)
                    Spacer()
                    Text(game.fileSizeFormatted)
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.6))
                }

                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(.caption2.bold())
                    Text("Oyna")
                        .font(.caption.weight(.black))
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(Capsule().fill(XPadPalette.xboxGlow))
            }
            .padding(10)
            .frame(width: compact ? 185 : nil)
            .xpadGlassCard(border: focused ? XPadPalette.xboxGlow : .white.opacity(0.12), radius: 14)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                inspectingGame = game
            } label: {
                Label("Game Specs & Auto-Tune", systemImage: "slider.horizontal.3")
            }
            Button {
                store.autoTuneGame(game)
            } label: {
                Label("Auto-Tune for \(store.currentHardwareTier.shortName)", systemImage: "sparkles")
            }
            Button {
                store.toggleFavorite(game)
            } label: {
                Label(game.favorite ? "Unfavorite" : "Favorite", systemImage: "star")
            }
            Button(role: .destructive) {
                store.removeGame(game, deleteFile: true)
            } label: {
                Label("Remove & Delete File", systemImage: "trash")
            }
        }
    }

    private var emptyLibraryCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "opticaldisc.fill")
                .font(.system(size: 46))
                .foregroundColor(XPadPalette.xboxNeon.opacity(0.85))
            Text("Henüz Xbox Oyunu Kurulmadı")
                .font(.headline.weight(.bold))
                .foregroundColor(.white)
            Text("Original Xbox (.xiso/.iso) veya Xbox 360 (.iso/.xex/.xbla) dosyanı seç — XPad otomatik kurup tek tuşla oyunu başlatsın. Ya da Game Pass Cloud / Remote Play ile hemen oyna.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.72))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 480)
            HStack(spacing: 12) {
                Button(action: {
                    autoPlayAfterImport = true
                    showGameImporter = true
                }) {
                    Label("ISO Kur & Oyna", systemImage: "play.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(XPadPalette.xboxGlow))
                }
                Button(action: {
                    cloudHubTab = .gamePass
                    showCloudHub = true
                }) {
                    Label("Game Pass Cloud", systemImage: "cloud.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.white.opacity(0.14)))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
        .xpadGlassCard(border: XPadPalette.xboxNeon.opacity(0.32), radius: 18)
    }

    private func coreStatusBadge(_ title: String, ready: Bool, detail: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: ready ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .foregroundColor(ready ? XPadPalette.xboxGlow : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.weight(.bold)).foregroundColor(.white)
                Text(detail).font(.caption2).foregroundColor(.white.opacity(0.65))
            }
            Spacer()
        }
        .padding(12)
        .xpadGlassCard(radius: 12)
    }

    private func launchGameWithChecks(_ game: XPadGame) {
        if game.generation == .originalXbox && !store.systemStatus.originalXboxReady {
            store.showToast("Original Xbox için BIOS & MCPX gerekli — Sistem Dosyaları açılıyor.")
            showSystemSheet = true
            return
        }
        launchGame(game)
    }

    private func launchGame(_ game: XPadGame) {
        store.markGameLaunched(game)
        store.activeSession = .game(game)
    }

    private func wireControllerNavigation() {
        controllerHub.onGuidePressed = {
            if store.activeSession == nil {
                showGuideDrawer.toggle()
            }
        }
        controllerHub.onTabLeft = {
            if store.settings.theme == .blades360 {
                activeBladeIndex = max(0, activeBladeIndex - 1)
            }
        }
        controllerHub.onTabRight = {
            if store.settings.theme == .blades360 {
                activeBladeIndex = min(blades.count - 1, activeBladeIndex + 1)
            }
        }
        controllerHub.onNavigateRight = {
            if !store.filteredGames.isEmpty {
                focusedIndex = (focusedIndex + 1) % store.filteredGames.count
            }
        }
        controllerHub.onNavigateLeft = {
            if !store.filteredGames.isEmpty {
                focusedIndex = (focusedIndex - 1 + store.filteredGames.count) % store.filteredGames.count
            }
        }
        controllerHub.onConfirm = {
            if store.activeSession == nil && !showGuideDrawer && focusedIndex < store.filteredGames.count {
                launchGame(store.filteredGames[focusedIndex])
            }
        }
    }
}
