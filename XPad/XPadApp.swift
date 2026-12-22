import SwiftUI

@main
struct XPadApp: App {
    @StateObject private var store = XPadStore()
    @StateObject private var jitManager = XPadJITManager()
    @StateObject private var controllerHub = XPadControllerHub()
    @StateObject private var xemuRunner = XPadXemuRunner()
    @StateObject private var xeniaRunner = XPadXeniaRunner()
    @StateObject private var cloudManager = XPadCloudRemoteManager()

    var body: some Scene {
        WindowGroup {
            XboxDashboardView()
                .environmentObject(store)
                .environmentObject(jitManager)
                .environmentObject(controllerHub)
                .environmentObject(xemuRunner)
                .environmentObject(xeniaRunner)
                .environmentObject(cloudManager)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    handleIncomingFile(url)
                }
        }
    }

    private func handleIncomingFile(_ url: URL) {
        let ext = url.pathExtension.lowercased()
        if ext == "mobiledevicepairing" || ext == "plist" {
            do {
                try jitManager.importPairingFile(from: url)
                store.showToast("Pairing file imported")
            } catch {
                store.showToast("Pairing import failed: \(error.localizedDescription)")
            }
            return
        }
        if ext == "iso" || ext == "xiso" || ext == "xex" || ext == "xbla" {
            Task { @MainActor in
                do {
                    let game = try await store.installGameAsync(from: url)
                    if game.generation == .originalXbox && !store.systemStatus.originalXboxReady {
                        store.showToast("ISO kuruldu! Oynamak için BIOS & System Files ekleyin.")
                    } else {
                        store.markGameLaunched(game)
                        store.activeSession = .game(game)
                    }
                } catch {
                    store.showToast("ISO kurulum hatası: \(error.localizedDescription)")
                }
            }
        }
    }
}
