import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct CatalogAndPacksSheet: View {
    enum ActiveTab: String, CaseIterable, Identifiable {
        case packs = "Recommended Packs"
        case games = "All 60 Games"

        var id: String { rawValue }
    }

    enum SortMode: String, CaseIterable, Identifiable {
        case bestFPS = "Best FPS"
        case titleAZ = "A–Z"
        case smallest = "Smallest"

        var id: String { rawValue }
    }

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: XPadStore

    @State private var activeTab: ActiveTab
    @State private var selectedTier: XPadHardwarePresetTier
    @State private var selectedCategory: XPadCatalogCategory?
    @State private var searchQuery: String = ""
    @State private var sortMode: SortMode = .bestFPS
    @State private var selectedPack: XPadGamePack?
    @State private var selectedGame: XPadCatalogGame?
    @State private var showGameImporter = false
    @State private var pendingImportGeneration: XPadConsoleGeneration?

    init(initialTab: ActiveTab = .packs, initialPack: XPadGamePack? = nil) {
        _activeTab = State(initialValue: initialTab)
        _selectedTier = State(initialValue: XPadHardwarePresetTier.from(profile: XPadDeviceProfile.current))
        _selectedPack = State(initialValue: initialPack)
    }

    private var hasHighMem: Bool {
        store.profile.hasIncreasedMemoryLimit
    }

    private var filteredPacks: [XPadGamePack] {
        let base = XPadCatalog.recommendedPacks.filter { pack in
            guard let cat = selectedCategory else { return true }
            if pack.consoleFocus == cat { return true }
            return pack.games.contains { $0.category == cat }
        }
        return base.sorted { lhs, rhs in
            let lTop = lhs.isTopPick(for: selectedTier)
            let rTop = rhs.isTopPick(for: selectedTier)
            if lTop != rTop { return lTop }
            return lhs.title < rhs.title
        }
    }

    private var filteredGames: [XPadCatalogGame] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let base = XPadCatalog.allGames.filter { game in
            if let cat = selectedCategory, game.category != cat { return false }
            if q.isEmpty { return true }
            return game.title.lowercased().contains(q)
                || game.genre.lowercased().contains(q)
                || game.notes.lowercased().contains(q)
                || game.category.rawValue.lowercased().contains(q)
        }
        switch sortMode {
        case .bestFPS:
            return base.sorted {
                let lFPS = $0.maxFPSNumeric(for: selectedTier)
                let rFPS = $1.maxFPSNumeric(for: selectedTier)
                if lFPS != rFPS { return lFPS > rFPS }
                return $0.weight < $1.weight
            }
        case .titleAZ:
            return base.sorted { $0.title < $1.title }
        case .smallest:
            return base.sorted { $0.storageGB < $1.storageGB }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                XPadPalette.obsidian.ignoresSafeArea()

                VStack(spacing: 14) {
                    headerControls

                    if activeTab == .packs {
                        packsGridView
                    } else {
                        gamesListView
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
            }
            .navigationTitle("Games & Recommended Packs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        pendingImportGeneration = selectedCategory?.consoleGeneration
                        showGameImporter = true
                    } label: {
                        Label("Import Game", systemImage: "plus.circle.fill")
                    }
                }
            }
            .sheet(item: $selectedPack) { pack in
                PackDetailSheet(
                    pack: pack,
                    tier: selectedTier,
                    hasHighMem: hasHighMem,
                    onApplyPack: {
                        store.applyPackPreset(pack, tier: selectedTier)
                    },
                    onSelectGame: { game in
                        selectedPack = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            selectedGame = game
                        }
                    }
                )
            }
            .sheet(item: $selectedGame) { game in
                CatalogGameDetailSheet(
                    game: game,
                    tier: selectedTier,
                    hasHighMem: hasHighMem,
                    onApplySpecs: {
                        store.applyCatalogGameSpecs(game, tier: selectedTier)
                    },
                    onImportFile: {
                        pendingImportGeneration = game.category.consoleGeneration
                        selectedGame = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showGameImporter = true
                        }
                    }
                )
            }
            .fileImporter(
                isPresented: $showGameImporter,
                allowedContentTypes: [.data, .item],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    for url in urls {
                        do {
                            try store.importGame(from: url, generation: pendingImportGeneration)
                        } catch {
                            store.showToast("Import error: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Header Controls

    private var headerControls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Picker("View", selection: $activeTab) {
                    ForEach(ActiveTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 360)

                Spacer()

                Menu {
                    ForEach(XPadHardwarePresetTier.allCases) { tier in
                        Button {
                            selectedTier = tier
                        } label: {
                            Label(
                                tier.displayName + (tier == store.currentHardwareTier ? " (This iPad)" : ""),
                                systemImage: selectedTier == tier ? "checkmark" : "ipad.landscape"
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "cpu.fill")
                            .foregroundColor(XPadPalette.xboxGlow)
                        Text(selectedTier.shortName)
                            .font(.caption.weight(.bold))
                            .foregroundColor(.white)
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.65))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.09)))
                    .overlay(Capsule().stroke(XPadPalette.xboxNeon.opacity(0.45), lineWidth: 1))
                }
            }

            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip("All Consoles", selected: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(XPadCatalogCategory.allCases) { cat in
                            categoryChip(cat.rawValue, selected: selectedCategory == cat) {
                                selectedCategory = cat
                            }
                        }
                    }
                }

                if activeTab == .games {
                    Menu {
                        ForEach(SortMode.allCases) { mode in
                            Button {
                                sortMode = mode
                            } label: {
                                Label(mode.rawValue, systemImage: sortMode == mode ? "checkmark" : "arrow.up.arrow.down")
                            }
                        }
                    } label: {
                        Label(sortMode.rawValue, systemImage: "arrow.up.arrow.down")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                }
            }

            if activeTab == .games {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.white.opacity(0.5))
                    TextField("Search 60 Xbox & Xbox 360 titles, genre, notes...", text: $searchQuery)
                        .textFieldStyle(.plain)
                        .foregroundColor(.white)
                    if !searchQuery.isEmpty {
                        Button(action: { searchQuery = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
            }
        }
    }

    // MARK: - Recommended Packs Grid

    private var packsGridView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                ForEach(filteredPacks) { pack in
                    packCard(pack)
                }
            }
            .padding(.bottom, 24)
        }
    }

    private func packCard(_ pack: XPadGamePack) -> some View {
        let isTop = pack.isTopPick(for: selectedTier)
        let accent = packAccentColor(pack)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(accent.opacity(0.24))
                        .frame(width: 44, height: 44)
                    Image(systemName: pack.iconName)
                        .font(.title3.bold())
                        .foregroundColor(accent)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(pack.title)
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                        Spacer(minLength: 4)
                    }
                    Text(pack.matchBadge(for: selectedTier))
                        .font(.caption2.weight(.bold))
                        .foregroundColor(isTop ? .black : .white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(isTop ? XPadPalette.xboxGlow : Color.white.opacity(0.14)))
                }
            }

            Text(pack.subtitle)
                .font(.caption)
                .foregroundColor(.white.opacity(0.75))
                .lineLimit(2)

            HStack(spacing: 12) {
                Label("\(pack.games.count) games", systemImage: "gamecontroller.fill")
                Label(String(format: "%.1f GB", pack.totalStorageGB), systemImage: "internaldrive")
            }
            .font(.caption2.weight(.semibold))
            .foregroundColor(.white.opacity(0.7))

            Text(pack.presetSummary)
                .font(.caption2.monospaced().weight(.semibold))
                .foregroundColor(XPadPalette.xboxGlow)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.35)))

            // Preview game chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(pack.games.prefix(5)) { g in
                        Text(g.title)
                            .font(.caption2.weight(.medium))
                            .foregroundColor(.white.opacity(0.88))
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    if pack.games.count > 5 {
                        Text("+\(pack.games.count - 5) more")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(XPadPalette.xboxGlow)
                            .padding(.horizontal, 6)
                    }
                }
            }

            HStack(spacing: 10) {
                Button {
                    selectedPack = pack
                } label: {
                    Text("Inspect Pack")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.10)))
                }

                Button {
                    store.applyPackPreset(pack, tier: selectedTier)
                } label: {
                    Label("Apply Specs", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(XPadPalette.xboxGlow))
                }
            }
        }
        .padding(16)
        .xpadGlassCard(border: isTop ? accent.opacity(0.65) : .white.opacity(0.12), radius: 16)
    }

    // MARK: - 60 Games List

    private var gamesListView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 10) {
                HStack {
                    Text("Showing \(filteredGames.count) of \(XPadCatalog.allGames.count) titles · \(selectedTier.shortName)")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white.opacity(0.65))
                    Spacer()
                }

                ForEach(filteredGames) { game in
                    let spec = game.tunedSpec(for: selectedTier, hasHighMemoryEntitlement: hasHighMem)
                    gameRow(game, spec: spec)
                }
            }
            .padding(.bottom, 24)
        }
    }

    private func gameRow(_ game: XPadCatalogGame, spec: XPadTunedSpec) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(game.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                    categoryBadge(game.category)
                    ratingBadge(spec.rating)
                    if game.touchFriendly {
                        Image(systemName: "hand.tap.fill")
                            .font(.caption2)
                            .foregroundColor(.cyan)
                    }
                }

                Text("\(game.genre) · \(String(format: "%.2g GB", game.storageGB)) · Min \(game.minSpec) · \(spec.summaryLine)")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.7))
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(spec.expectedFPS) FPS")
                    .font(.caption.monospacedDigit().weight(.black))
                    .foregroundColor(XPadPalette.xboxGlow)
                Text(selectedTier.shortName)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.55))
            }

            Button {
                store.applyCatalogGameSpecs(game, tier: selectedTier)
            } label: {
                Text("Apply")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(XPadPalette.xboxGlow))
            }

            Button {
                selectedGame = game
            } label: {
                Image(systemName: "info.circle")
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.75))
            }
        }
        .padding(14)
        .xpadGlassCard(radius: 14)
        .contentShape(Rectangle())
        .onTapGesture {
            selectedGame = game
        }
    }

    // MARK: - Helpers

    private func categoryChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundColor(selected ? .black : .white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(selected ? XPadPalette.xboxGlow : Color.white.opacity(0.08)))
        }
    }

    private func categoryBadge(_ cat: XPadCatalogCategory) -> some View {
        let color: Color = {
            switch cat {
            case .originalXbox: return XPadPalette.xboxGreen
            case .xbox360: return XPadPalette.bladeCobalt
            case .xbla: return XPadPalette.bladeAmber
            case .homebrew: return Color.teal
            }
        }()
        return Text(cat.rawValue)
            .font(.system(size: 10, weight: .black))
            .foregroundColor(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.85)))
    }

    private func ratingBadge(_ rating: XPadCompatibilityRating) -> some View {
        let color: Color = {
            switch rating {
            case .optimal: return XPadPalette.xboxGlow
            case .playable: return Color.yellow
            case .heavy: return Color.orange
            case .openSource: return Color.teal
            }
        }()
        return Text(rating.rawValue)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().stroke(color.opacity(0.65), lineWidth: 1))
    }

    private func packAccentColor(_ pack: XPadGamePack) -> Color {
        switch pack.consoleFocus {
        case .originalXbox: return XPadPalette.xboxNeon
        case .xbox360: return XPadPalette.bladeCobalt
        case .xbla: return XPadPalette.bladeAmber
        case .homebrew: return Color.teal
        case nil:
            return pack.id == "m-series-powerhouse" ? XPadPalette.bladePurple : XPadPalette.xboxGlow
        }
    }
}

// MARK: - Pack Detail Sheet

private struct PackDetailSheet: View {
    let pack: XPadGamePack
    let tier: XPadHardwarePresetTier
    let hasHighMem: Bool
    let onApplyPack: () -> Void
    let onSelectGame: (XPadCatalogGame) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Pack Overview") {
                    Text(pack.subtitle)
                        .font(.subheadline)
                    LabeledContent("Hardware Target", value: tier.displayName)
                    LabeledContent("Match Status", value: pack.matchBadge(for: tier))
                    LabeledContent("Included Titles", value: "\(pack.games.count) games")
                    LabeledContent("Est. Storage", value: String(format: "%.1f GB total", pack.totalStorageGB))
                    LabeledContent("Console Preset", value: pack.presetSummary)

                    Button {
                        onApplyPack()
                        dismiss()
                    } label: {
                        Label("Apply Recommended Pack Specs to XPad", systemImage: "sparkles")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(XPadPalette.xboxGreen)
                }

                Section("Games in This Pack (\(pack.games.count))") {
                    ForEach(pack.games) { game in
                        let spec = game.tunedSpec(for: tier, hasHighMemoryEntitlement: hasHighMem)
                        Button {
                            onSelectGame(game)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(game.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(.primary)
                                    Text("\(game.category.rawValue) · \(game.genre) · \(spec.summaryLine)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text("\(spec.expectedFPS) FPS")
                                    .font(.caption.monospacedDigit().weight(.bold))
                                    .foregroundColor(XPadPalette.xboxGlow)
                            }
                        }
                    }
                }
            }
            .navigationTitle(pack.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Catalog Game Detail Sheet

private struct CatalogGameDetailSheet: View {
    let game: XPadCatalogGame
    let tier: XPadHardwarePresetTier
    let hasHighMem: Bool
    let onApplySpecs: () -> Void
    let onImportFile: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let spec = game.tunedSpec(for: tier, hasHighMemoryEntitlement: hasHighMem)
        return NavigationStack {
            Form {
                Section("Title Information") {
                    LabeledContent("Console", value: game.category.rawValue)
                    LabeledContent("Genre", value: game.genre)
                    LabeledContent("Storage Size", value: String(format: "%.2g GB", game.storageGB))
                    LabeledContent("Min / Recommended", value: "\(game.minSpec) / \(game.recSpec)")
                    LabeledContent("Controls", value: game.touchFriendly ? "Touch-Friendly & Gamepad" : "Xbox Gamepad Recommended")
                }

                Section("Recommended Specs for \(tier.shortName)") {
                    LabeledContent("Expected Frame Rate", value: "\(spec.expectedFPS) FPS (\(spec.rating.rawValue))")
                    if spec.isOriginalXbox {
                        LabeledContent("Surface Scale", value: "\(spec.ogScale)x")
                        LabeledContent("Original Xbox RAM", value: "\(spec.ogRAM) MB")
                        LabeledContent("Shader Cache & VSync", value: "Enabled")
                    } else {
                        LabeledContent("Internal Resolution", value: String(format: "%.2gx", spec.x360Scale))
                        LabeledContent("MetalFX Upscaling", value: spec.metalFX.rawValue)
                        LabeledContent("JIT Code Cache", value: "\(spec.jitCacheMB) MB")
                        LabeledContent("Readback Resolve", value: spec.readbackResolve ? "Enabled" : "Off (Faster)")
                        LabeledContent("Target Refresh", value: "\(spec.targetFPS) Hz")
                    }
                    Text(game.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("Actions") {
                    Button {
                        onApplySpecs()
                        dismiss()
                    } label: {
                        Label("Apply These Specs to XPad", systemImage: "slider.horizontal.3")
                            .font(.subheadline.weight(.bold))
                    }

                    Button {
                        onImportFile()
                    } label: {
                        Label("Import Your Game Dump (.iso/.xiso/.xex/.xbla)", systemImage: "plus.circle.fill")
                    }

                    if let rawURL = game.externalURL, let url = URL(string: rawURL) {
                        Button {
                            UIApplication.shared.open(url)
                        } label: {
                            Label("Open Open-Source Project on GitHub", systemImage: "arrow.up.right.square")
                        }
                    }
                }
            }
            .navigationTitle(game.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Per-Game Specs Override Inspector (for Imported Library Games)

struct GameOverrideInspectorSheet: View {
    let game: XPadGame

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: XPadStore

    @State private var resolutionScale: Double
    @State private var ogMemoryMB: Int
    @State private var metalFX: XPadMetalFXQuality
    @State private var vsync: Bool
    @State private var readbackResolve: Bool
    @State private var forceInterpreter: Bool

    init(game: XPadGame, settings: XPadSettings) {
        self.game = game
        _resolutionScale = State(initialValue: game.override.resolutionScale ?? (game.generation == .originalXbox ? Double(settings.ogSurfaceScale) : settings.x360ResolutionScale))
        _ogMemoryMB = State(initialValue: game.override.memoryMB ?? settings.ogMemoryMB)
        _metalFX = State(initialValue: game.override.metalFX ?? settings.x360MetalFX)
        _vsync = State(initialValue: game.override.vsync ?? (game.generation == .originalXbox ? settings.ogVSync : settings.x360VSync))
        _readbackResolve = State(initialValue: game.override.readbackResolve ?? settings.x360ReadbackResolve)
        _forceInterpreter = State(initialValue: game.override.forceInterpreter ?? false)
    }

    private var matchedCatalogGame: XPadCatalogGame? {
        XPadCatalog.matchGame(forTitle: game.title, generation: game.generation)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Auto-Tuned Recommendation (\(store.profile.displayName))") {
                    if let matched = matchedCatalogGame {
                        let spec = matched.tunedSpec(for: store.currentHardwareTier, hasHighMemoryEntitlement: store.profile.hasIncreasedMemoryLimit)
                        LabeledContent("Matched Catalog Title", value: matched.title)
                        LabeledContent("Expected FPS", value: "\(spec.expectedFPS) FPS")
                        LabeledContent("Recommended", value: spec.summaryLine)
                        Text(matched.notes)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("No exact catalog match found; uses \(store.profile.displayName) safe console defaults.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Button {
                        store.autoTuneGame(game)
                        dismiss()
                    } label: {
                        Label("Auto-Tune Specs for This iPad", systemImage: "sparkles")
                    }
                }

                Section("Per-Game Overrides (\(game.generation.rawValue))") {
                    if game.generation == .originalXbox {
                        Picker("Surface Scale", selection: $resolutionScale) {
                            Text("1x (480p/720p)").tag(1.0)
                            Text("2x").tag(2.0)
                            Text("3x").tag(3.0)
                            Text("4x").tag(4.0)
                        }
                        Picker("Console RAM", selection: $ogMemoryMB) {
                            Text("64 MB (Retail)").tag(64)
                            Text("128 MB (Devkit)").tag(128)
                        }
                        Toggle("VSync", isOn: $vsync)
                    } else {
                        Picker("Internal Resolution", selection: $resolutionScale) {
                            Text("1x (720p)").tag(1.0)
                            Text("1.25x").tag(1.25)
                            Text("1.5x").tag(1.5)
                            Text("2x (1440p)").tag(2.0)
                        }
                        Picker("MetalFX Upscaling", selection: $metalFX) {
                            ForEach(XPadMetalFXQuality.allCases) { fx in
                                Text(fx.rawValue).tag(fx)
                            }
                        }
                        Toggle("Readback Resolve", isOn: $readbackResolve)
                        Toggle("VSync", isOn: $vsync)
                        Toggle("Force Interpreter (No JIT)", isOn: $forceInterpreter)
                    }
                }
            }
            .navigationTitle(game.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let updated = XPadGameOverride(
                            resolutionScale: resolutionScale,
                            metalFX: game.generation == .xbox360 ? metalFX : nil,
                            vsync: vsync,
                            readbackResolve: game.generation == .xbox360 ? readbackResolve : nil,
                            memoryMB: game.generation == .originalXbox ? ogMemoryMB : nil,
                            forceInterpreter: game.generation == .xbox360 ? forceInterpreter : nil
                        )
                        store.updateOverride(updated, for: game)
                        dismiss()
                    }
                }
            }
        }
    }
}
