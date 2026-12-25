import SwiftUI
import UniformTypeIdentifiers

struct ISOInstallerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: XPadStore

    let onInstalledAndLaunch: (XPadGame) -> Void

    @State private var urlText: String = ""
    @State private var selectedGeneration: XPadConsoleGeneration? = nil
    @State private var autoLaunchAfterInstall: Bool = true
    @State private var showFilePicker: Bool = false
    @State private var isWorking: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                XPadPalette.obsidian.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Generation Picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text("KONSOL NESLİ")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.white.opacity(0.6))
                            HStack(spacing: 10) {
                                genChip("Otomatik", selected: selectedGeneration == nil) { selectedGeneration = nil }
                                genChip("Original Xbox", selected: selectedGeneration == .originalXbox) { selectedGeneration = .originalXbox }
                                genChip("Xbox 360", selected: selectedGeneration == .xbox360) { selectedGeneration = .xbox360 }
                            }
                        }

                        Toggle(isOn: $autoLaunchAfterInstall) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Kurulum bitince tek tuşla oyunu başlat")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                Text("ISO kurulduktan hemen sonra oyuna girer.")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.65))
                            }
                        }
                        .tint(XPadPalette.xboxGlow)
                        .padding(14)
                        .xpadGlassCard(radius: 14)

                        // Option 1: Pick from iPad / Files / iCloud / USB
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "folder.fill.badge.plus")
                                    .font(.title2)
                                    .foregroundColor(XPadPalette.xboxGlow)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Dosyalar'dan ISO Kur")
                                        .font(.headline.weight(.bold))
                                        .foregroundColor(.white)
                                    Text("iPad, iCloud Drive veya USB bellekteki .iso / .xiso / .xex / .xbla dosyanı seç.")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.7))
                                }
                            }
                            Button {
                                errorMessage = nil
                                showFilePicker = true
                            } label: {
                                Label("Dosya Seç & Kur", systemImage: "play.circle.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Capsule().fill(XPadPalette.xboxGlow))
                            }
                            .disabled(isWorking)
                        }
                        .padding(16)
                        .xpadGlassCard(border: XPadPalette.xboxNeon.opacity(0.45), radius: 16)

                        // Option 2: Direct URL Download & Install
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(XPadPalette.bladeCobalt)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("URL'den ISO İndir & Kur")
                                        .font(.headline.weight(.bold))
                                        .foregroundColor(.white)
                                    Text("Kendi bilgisayarın, NAS sunucun veya doğrudan ISO indirme bağlantısını yapıştır.")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.7))
                                }
                            }

                            TextField("https://.../oyun.iso", text: $urlText)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
                                .foregroundColor(.white)

                            Button {
                                startURLDownload()
                            } label: {
                                Label(isWorking ? "İndiriliyor..." : "İndir, Kur & Oyna", systemImage: "arrow.down.to.line.circle.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Capsule().fill(XPadPalette.bladeCobalt))
                            }
                            .disabled(isWorking || urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .padding(16)
                        .xpadGlassCard(border: XPadPalette.bladeCobalt.opacity(0.45), radius: 16)

                        if let progress = store.isoInstallProgress {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(store.isoInstallingTitle ?? "ISO Kuruluyor...")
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
                            .padding(14)
                            .xpadGlassCard(border: XPadPalette.xboxGlow.opacity(0.5), radius: 14)
                        }

                        if let errorMessage {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundColor(.white)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.18)))
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("ISO İndir & Kur")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                        .disabled(isWorking)
                }
            }
            .fileImporter(
                isPresented: $showFilePicker,
                allowedContentTypes: [.data, .item],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    installLocalFiles(urls)
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func genChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundColor(selected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(selected ? XPadPalette.xboxGlow : Color.white.opacity(0.1)))
        }
    }

    private func installLocalFiles(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        isWorking = true
        errorMessage = nil
        Task { @MainActor in
            defer { isWorking = false }
            var firstInstalled: XPadGame?
            for url in urls {
                do {
                    let game = try await store.installGameAsync(from: url, generation: selectedGeneration)
                    if firstInstalled == nil { firstInstalled = game }
                } catch {
                    errorMessage = "Kurulum hatası: \(error.localizedDescription)"
                }
            }
            if let game = firstInstalled {
                dismiss()
                if autoLaunchAfterInstall {
                    onInstalledAndLaunch(game)
                }
            }
        }
    }

    private func startURLDownload() {
        let trimmed = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            errorMessage = "Geçerli bir http:// veya https:// ISO bağlantısı girin."
            return
        }
        isWorking = true
        errorMessage = nil
        Task { @MainActor in
            defer { isWorking = false }
            do {
                let game = try await store.downloadAndInstallGame(from: url, generation: selectedGeneration)
                dismiss()
                if autoLaunchAfterInstall {
                    onInstalledAndLaunch(game)
                }
            } catch {
                errorMessage = "İndirme hatası: \(error.localizedDescription)"
            }
        }
    }
}
