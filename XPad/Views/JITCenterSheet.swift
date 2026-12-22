import SwiftUI
import UniformTypeIdentifiers

struct JITCenterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var jitManager: XPadJITManager
    @EnvironmentObject private var store: XPadStore

    @State private var showPairingImporter = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Built-In JIT Status") {
                    HStack {
                        Label("Engine State", systemImage: "bolt.shield.fill")
                        Spacer()
                        Text(jitManager.state.badgeTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(jitManager.state.isReadyForJIT ? XPadPalette.xboxGlow : .orange)
                    }
                    HStack {
                        Text("Pairing File")
                        Spacer()
                        Text(jitManager.pairingFileName)
                            .foregroundColor(jitManager.hasPairingFile ? XPadPalette.xboxGlow : .secondary)
                    }
                    HStack {
                        Text("TXM Hardware Check")
                        Spacer()
                        Text(jitManager.txmPresent.map { $0 ? "Present (iPadOS 26/27)" : "Absent" } ?? "Not checked")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Developer Disk Image")
                        Spacer()
                        Text(jitManager.ddiMounted ? "Mounted" : "Pending")
                            .foregroundColor(jitManager.ddiMounted ? XPadPalette.xboxGlow : .secondary)
                    }
                    Picker("JIT Script Mode", selection: $jitManager.preferredScript) {
                        ForEach(XPadJITScriptMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                }

                Section("One-Time Setup") {
                    Button {
                        showPairingImporter = true
                    } label: {
                        Label("Import Pairing File (.mobiledevicepairing / .plist)", systemImage: "doc.badge.plus")
                    }

                    Button {
                        jitManager.openLocalDevVPN()
                    } label: {
                        Label("Open LocalDevVPN", systemImage: "network.badge.shield.half.filled")
                    }

                    Button {
                        Task { await jitManager.prepareDeviceAndMountDDI() }
                    } label: {
                        Label("Prepare Device & Mount DDI", systemImage: "externaldrive.badge.checkmark")
                    }
                    .disabled(jitManager.isBusy || !jitManager.hasPairingFile)

                    Button {
                        Task { _ = await jitManager.enableBuiltInJIT() }
                    } label: {
                        Label("Enable Built-In JIT Now", systemImage: "bolt.fill")
                    }
                    .disabled(jitManager.isBusy || !jitManager.hasPairingFile)

                    Button(role: .destructive) {
                        Task { await jitManager.resetCachedDDI() }
                    } label: {
                        Label("Reset Cached DDI", systemImage: "arrow.counterclockwise")
                    }
                }

                Section("External JIT Fallbacks") {
                    Button("Launch StikDebug") { jitManager.openExternalStikDebug() }
                    Button("Enable via AltStore / AltJIT") { jitManager.openExternalAltJIT() }
                    Button("Enable via SideStore") { jitManager.openExternalSideStore() }
                    Button("Use Interpreter Fallback (No JIT)") { jitManager.markInterpreterFallback() }
                }

                Section("Live Diagnostics") {
                    if jitManager.logs.isEmpty {
                        Text("No JIT events yet.")
                            .foregroundColor(.secondary)
                    } else {
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 4) {
                                ForEach(Array(jitManager.logs.enumerated()), id: \.offset) { _, line in
                                    Text(line)
                                        .font(.caption2.monospaced())
                                        .foregroundColor(.white.opacity(0.85))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                        .frame(minHeight: 120, maxHeight: 220)
                    }
                }
            }
            .navigationTitle("JIT Center")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Probe TXM") {
                        Task { await jitManager.probeTXM() }
                    }
                    .disabled(jitManager.isBusy)
                }
            }
            .fileImporter(
                isPresented: $showPairingImporter,
                allowedContentTypes: [.propertyList, .data],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    do {
                        try jitManager.importPairingFile(from: url)
                    } catch {
                        jitManager.appendLog("Import error: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
}
