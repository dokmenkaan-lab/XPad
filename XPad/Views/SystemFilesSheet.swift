import SwiftUI
import UniformTypeIdentifiers

struct SystemFilesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: XPadStore

    enum ImportTarget {
        case mcpx
        case bios
        case hdd
        case eeprom
        case x360Patch
        case x360Update
    }

    @State private var activeImport: ImportTarget?
    @State private var showImporter = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Original Xbox System Files (Required for OG Xbox)") {
                    statusRow("MCPX Boot ROM (512 B)", ok: store.systemStatus.mcpxBootROMExists) {
                        beginImport(.mcpx)
                    }
                    statusRow("Flash BIOS (.bin)", ok: store.systemStatus.flashBIOSExists) {
                        beginImport(.bios)
                    }
                    statusRow("EEPROM (eeprom.bin)", ok: store.systemStatus.eepromExists) {
                        beginImport(.eeprom)
                    }
                    statusRow("Hard Drive Image (xbox_hdd.qcow2)", ok: store.systemStatus.hddImageExists) {
                        beginImport(.hdd)
                    }
                    Button {
                        do {
                            try store.createBlankXboxHDD()
                        } catch {
                            store.showToast("HDD error: \(error.localizedDescription)")
                        }
                    } label: {
                        Label("Create Blank 8 GB Sparse xbox_hdd.qcow2", systemImage: "externaldrive.badge.plus")
                    }
                }

                Section("Xbox 360 Patches & Title Updates") {
                    HStack {
                        Text("Game Patches (.patch.toml)")
                        Spacer()
                        Text("\(store.systemStatus.x360PatchesCount) files")
                            .foregroundColor(.secondary)
                        Button("Import") { beginImport(.x360Patch) }
                            .buttonStyle(.bordered)
                    }
                    HStack {
                        Text("Title Updates")
                        Spacer()
                        Text("\(store.systemStatus.x360TitleUpdatesCount) files")
                            .foregroundColor(.secondary)
                        Button("Import") { beginImport(.x360Update) }
                            .buttonStyle(.bordered)
                    }
                }

                Section("Legal Notice") {
                    Text("XPad does not include copyrighted Xbox system files, BIOS images, MCPX boot ROMs, NAND dumps, or games. You must legally dump these files from your own console.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("BIOS & System Files")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Refresh") { store.refreshSystemFiles() }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.data, .item],
                allowsMultipleSelection: false
            ) { result in
                guard case .success(let urls) = result, let url = urls.first, let target = activeImport else { return }
                do {
                    switch target {
                    case .mcpx:
                        try store.importSystemFile(from: url, targetName: "mcpx_1.0.bin", into: store.ogBIOSURL)
                    case .bios:
                        try store.importSystemFile(from: url, targetName: url.lastPathComponent, into: store.ogBIOSURL)
                    case .hdd:
                        try store.importSystemFile(from: url, targetName: url.lastPathComponent, into: store.ogBIOSURL)
                    case .eeprom:
                        try store.importSystemFile(from: url, targetName: "eeprom.bin", into: store.ogBIOSURL)
                    case .x360Patch:
                        try store.importSystemFile(from: url, targetName: url.lastPathComponent, into: store.x360PatchesURL)
                    case .x360Update:
                        try store.importSystemFile(from: url, targetName: url.lastPathComponent, into: store.x360UpdatesURL)
                    }
                } catch {
                    store.showToast("Import failed: \(error.localizedDescription)")
                }
            }
        }
    }

    private func beginImport(_ target: ImportTarget) {
        activeImport = target
        showImporter = true
    }

    private func statusRow(_ label: String, ok: Bool, onImport: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: ok ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundColor(ok ? XPadPalette.xboxGlow : .orange)
            Text(label)
            Spacer()
            Button(ok ? "Replace" : "Import", action: onImport)
                .buttonStyle(.bordered)
        }
    }
}
