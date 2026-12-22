import SwiftUI

struct ConsoleSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: XPadStore
    @EnvironmentObject private var controllerHub: XPadControllerHub

    var body: some View {
        NavigationStack {
            Form {
                Section("Hardware Profile (A16 → M5)") {
                    LabeledContent("Detected Device", value: store.profile.displayName)
                    LabeledContent("Model ID", value: store.profile.modelIdentifier)
                    LabeledContent("CPU Cores", value: "\(store.profile.hostCores)")
                    LabeledContent("ProMotion 120 Hz", value: store.profile.supportsProMotion120Hz ? "Supported" : "60 Hz")
                    LabeledContent("get-task-allow", value: store.profile.hasGetTaskAllow ? "Yes" : "No")
                    LabeledContent("increased-memory-limit", value: store.profile.hasIncreasedMemoryLimit ? "Granted" : "Free Signing Clamp")
                    if store.profile.availableMemoryMB > 0 {
                        LabeledContent("Live Jetsam Headroom", value: "\(store.profile.availableMemoryMB) MB")
                    }
                    Text(store.profile.tuningSummary)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Button("Apply Optimal Preset for This iPad") {
                        store.resetSettingsToDevicePreset()
                    }
                }

                Section("Dashboard Theme") {
                    Picker("Theme", selection: $store.settings.theme) {
                        ForEach(XPadDashboardTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                }

                Section("Original Xbox Defaults") {
                    Stepper("Surface Scale: \(store.settings.ogSurfaceScale)x", value: $store.settings.ogSurfaceScale, in: 1...4)
                    Picker("Console RAM", selection: $store.settings.ogMemoryMB) {
                        Text("64 MB (Retail)").tag(64)
                        Text("128 MB (Devkit)").tag(128)
                    }
                    Toggle("VSync", isOn: $store.settings.ogVSync)
                    Toggle("Disk Shader Cache", isOn: $store.settings.ogShaderCache)
                }

                Section("Xbox 360 Defaults") {
                    Picker("Internal Resolution", selection: $store.settings.x360ResolutionScale) {
                        Text("1x (720p)").tag(1.0)
                        Text("1.25x").tag(1.25)
                        Text("1.5x").tag(1.5)
                        Text("2x (1440p)").tag(2.0)
                    }
                    Picker("MetalFX Upscaling", selection: $store.settings.x360MetalFX) {
                        ForEach(XPadMetalFXQuality.allCases) { fx in
                            Text(fx.rawValue).tag(fx)
                        }
                    }
                    Stepper("JIT Code Cache: \(store.settings.x360JITCacheMB) MB", value: $store.settings.x360JITCacheMB, in: 32...256, step: 16)
                    Toggle("Readback Resolve", isOn: $store.settings.x360ReadbackResolve)
                    Toggle("VSync", isOn: $store.settings.x360VSync)
                    Picker("Target Refresh Rate", selection: $store.settings.x360TargetFPS) {
                        Text("60 Hz").tag(60)
                        if store.profile.supportsProMotion120Hz {
                            Text("120 Hz ProMotion").tag(120)
                        }
                    }
                }

                Section("Controls & Display") {
                    Toggle("Auto-Enable Built-In JIT on Launch", isOn: $store.settings.autoEnableJIT)
                    Toggle("Show Performance HUD", isOn: $store.settings.showPerformanceHUD)
                    Toggle("Auto-Hide Touch With Gamepad", isOn: $store.settings.autoHideTouchWithGamepad)
                    Toggle("Mute Audio", isOn: $store.settings.muteAudio)
                    Picker("Virtual Controller Skin", selection: $store.settings.preferredVirtualLayout) {
                        ForEach(XPadVirtualLayout.allCases) { layout in
                            Text(layout.rawValue).tag(layout)
                        }
                    }
                    VStack(alignment: .leading) {
                        Text("Touch Opacity: \(Int(store.settings.virtualControllerOpacity * 100))%")
                        Slider(value: $store.settings.virtualControllerOpacity, in: 0.25...1.0)
                    }
                    VStack(alignment: .leading) {
                        Text("Touch Scale: \(String(format: "%.2fx", store.settings.virtualControllerScale))")
                        Slider(value: $store.settings.virtualControllerScale, in: 0.75...1.30)
                    }
                }
            }
            .navigationTitle("Console Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save & Close") {
                        store.saveSettings()
                        dismiss()
                    }
                }
            }
        }
    }
}
