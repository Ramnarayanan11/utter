import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var launchAtLogin = false
    @State private var playSounds = true
    @State private var showOverlayEnabled = true
    @State private var historyEnabled = true
    @State private var appearance = AppearanceMode.system.rawValue
    @State private var retentionDays = 7
    @State private var localModel = LocalModel.current
    @State private var freedMessage: String?

    var body: some View {
        Form {
            Section("General") {
                Picker("Appearance", selection: $appearance) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.label).tag(mode.rawValue)
                    }
                }
                .onChange(of: appearance) { _, newValue in
                    appState.appearance = newValue
                    appState.applyAppearance()
                }

                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        setLaunchAtLogin(newValue)
                    }
            }

            Section("Dictation") {
                Toggle("Play sounds", isOn: $playSounds)
                    .onChange(of: playSounds) { _, newValue in
                        appState.playSounds = newValue
                    }

                LabeledContent("Show floating indicator") {
                    HStack(spacing: 10) {
                        if showOverlayEnabled {
                            Button("Reset Position") {
                                NotificationCenter.default.post(name: .resetOverlayPosition, object: nil)
                            }
                            .controlSize(.small)
                        }
                        Toggle("Show floating indicator", isOn: $showOverlayEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .onChange(of: showOverlayEnabled) { _, newValue in
                                appState.showOverlayEnabled = newValue
                                NotificationCenter.default.post(
                                    name: .overlayVisibilityChanged,
                                    object: nil,
                                    userInfo: ["enabled": newValue]
                                )
                            }
                    }
                }
            }

            if FeatureFlags.localModelChoice {
                Section {
                    localModelRows
                } header: {
                    Text("Speech model")
                } footer: {
                    Text("Speech is turned into text on this Mac. Audio never leaves it.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section {
                Toggle("Keep history", isOn: $historyEnabled)
                    .onChange(of: historyEnabled) { _, newValue in
                        appState.history.setEnabled(newValue)
                    }

                if historyEnabled {
                    Picker("Keep for", selection: $retentionDays) {
                        Text("1 day").tag(1)
                        Text("7 days").tag(7)
                        Text("30 days").tag(30)
                        Text("90 days").tag(90)
                        Text("Until I delete it").tag(0)
                    }
                    .onChange(of: retentionDays) { _, newValue in
                        appState.history.setRetentionDays(newValue)
                    }
                }
            } header: {
                Text("History")
            } footer: {
                Text("Dictations are saved as text on this Mac only, and audio is never saved. Turning history off deletes it.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("About") {
                LabeledContent("Speech model", value: "Whisper Small (English), on this Mac")
                LabeledContent("Version") {
                    switch appState.updateChecker.state {
                    case .available(let version):
                        Button("Update to \(version)") { appState.updateChecker.installUpdate() }
                    case .updating:
                        Text("Updating...").foregroundColor(.secondary)
                    case .failed:
                        Button("Update failed - retry") { appState.updateChecker.installUpdate() }
                    case .idle:
                        Text(appState.updateChecker.currentVersion).foregroundColor(.secondary)
                    }
                }
                Link("View on GitHub", destination: URL(string: "https://github.com/Ramnarayanan11/utter")!)
                Button("Run Setup Again") { appState.restartOnboarding() }
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            playSounds = appState.playSounds
            showOverlayEnabled = appState.showOverlayEnabled
            historyEnabled = appState.history.isEnabled
            retentionDays = appState.history.retentionDays
            appearance = appState.appearance
        }
    }

    // MARK: - Speech model rows

    @ViewBuilder
    private var localModelRows: some View {
        let engineState = appState.transcriptionEngine
        Picker("Model", selection: $localModel) {
            ForEach(LocalModel.allCases) { model in
                Text(model.label + (engineState.isDownloaded(model) ? "" : "  (download)")).tag(model)
            }
        }
        .onChange(of: localModel) { _, newValue in
            engineState.switchModel(to: newValue)
        }

        Text(localModel.detail)
            .font(.caption)
            .foregroundColor(.secondary)

        if engineState.isDownloading {
            ProgressView(value: engineState.downloadProgress) {
                Text("Downloading \(localModel.label)... \(Int(engineState.downloadProgress * 100))%")
                    .font(.caption)
            }
        } else if !engineState.isModelReady && !engineState.setupFailed {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Loading model...").font(.caption).foregroundColor(.secondary)
            }
        }

        if LocalModel.allCases.contains(where: { $0 != localModel && engineState.isDownloaded($0) }) {
            HStack {
                Button("Remove Other Models") {
                    let mb = engineState.removeUnusedModels()
                    freedMessage = "Freed \(mb) MB"
                }
                if let freedMessage {
                    Text(freedMessage).font(.caption).foregroundColor(.secondary)
                }
            }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            appState.launchAtLogin = enabled
        } catch {
            print("Failed to set launch at login: \(error)")
        }
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let overlayVisibilityChanged = Notification.Name("overlayVisibilityChanged")
    static let resetOverlayPosition = Notification.Name("resetOverlayPosition")
}
