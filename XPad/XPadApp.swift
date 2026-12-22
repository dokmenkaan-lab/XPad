import SwiftUI

@main
struct XPadApp: App {
    @StateObject private var store = XPadStore()
    @StateObject private var jitManager = XPadJITManager()
    @StateObject private var controllerHub = XPadControllerHub()
    @StateObject private var xemuRunner = XPadXemuRunner()
    @StateObject private var xeniaRunner = XPadXeniaRunner()

    var body: some Scene {
        WindowGroup {
            XboxDashboardView()
                .environmentObject(store)
                .environmentObject(jitManager)
                .environmentObject(controllerHub)
                .environmentObject(xemuRunner)
                .environmentObject(xeniaRunner)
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
            do {
                try store.importGame(from: url)
            } catch {
                store.showToast("Game import failed: \(error.localizedDescription)")
            }
        }
    }
}
