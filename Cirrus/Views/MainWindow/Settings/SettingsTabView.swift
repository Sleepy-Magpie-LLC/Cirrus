import SwiftUI
import ServiceManagement

struct SettingsTabView: View {
    @Environment(AppSettings.self) private var appSettings
    @Environment(LogStore.self) private var logStore
    @Environment(ProfileStore.self) private var profileStore
    @State private var loginItemEnabled = SMAppService.mainApp.status == .enabled
    @State private var isDownloading = false
    @State private var downloadError: String?
    @State private var pruneResult: String?
    @State private var settingsError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageHeader(title: "Settings", description: "Configure rclone, storage and app behavior")

                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    if let settingsError {
                        AlertBox(title: "Could not save settings", message: settingsError, systemImage: "xmark.octagon", tint: .red)
                    }
                    rcloneCard
                    storageCard
                    generalCard
                    maintenanceCard
                }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.bottom, Theme.Spacing.xl)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Cards

    private var rcloneCard: some View {
        Card(title: "rclone", description: "The rclone binary Cirrus uses to run syncs.") {
            if let path = appSettings.settings.rclonePath {
                pathRow(path: path, buttonTitle: "Browse...", action: browseForRclone)

                if let version = appSettings.rcloneVersion {
                    HStack(spacing: Theme.Spacing.sm) {
                        Text("Version")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Badge(text: version, variant: .outline)
                    }
                }
            } else {
                AlertBox(
                    title: "rclone not found",
                    message: "Cirrus needs rclone to run syncs. Download it automatically or select an existing binary.",
                    tint: .orange
                ) {
                    HStack(spacing: Theme.Spacing.sm) {
                        Button(action: downloadRclone) {
                            HStack(spacing: 6) {
                                if isDownloading {
                                    ProgressView().controlSize(.small)
                                }
                                Text("Download & Install")
                            }
                        }
                        .buttonStyle(.shadcn(.primary, size: .sm))
                        .disabled(isDownloading)

                        Button("Browse...", action: browseForRclone)
                            .buttonStyle(.shadcn(.outline, size: .sm))
                    }
                }

                if let error = downloadError {
                    AlertBox(title: "Download failed", message: error, systemImage: "xmark.octagon", tint: .red)
                }
            }
        }
    }

    private var storageCard: some View {
        Card(title: "Storage", description: "Where profiles and logs are stored.") {
            FormField(label: "Config Directory") {
                pathRow(path: appSettings.settings.configDirectory, buttonTitle: "Change...", action: changeConfigDirectory)
            }
        }
    }

    private var generalCard: some View {
        Card(title: "General", description: "Startup and window behavior.") {
            VStack(spacing: Theme.Spacing.md) {
                toggleRow(
                    title: "Launch at Login",
                    description: "Start Cirrus automatically when you log in.",
                    isOn: $loginItemEnabled
                )
                .onChange(of: loginItemEnabled) { _, newValue in
                    toggleLoginItem(enabled: newValue)
                }

                Divider()

                toggleRow(
                    title: "Show window on launch",
                    description: "Open the main window when Cirrus starts.",
                    isOn: Binding(
                        get: { appSettings.settings.showWindowOnLaunch ?? true },
                        set: { newValue in
                            saveSettings { $0.showWindowOnLaunch = newValue }
                        }
                    )
                )
            }
        }
    }

    private var maintenanceCard: some View {
        Card(title: "Maintenance", description: "Removes logs that exceed the retention period set on each profile.") {
            HStack(spacing: Theme.Spacing.sm) {
                Button("Prune Expired Logs") {
                    let countBefore = logStore.entries.count
                    logStore.pruneExpiredLogs(profiles: profileStore.profiles)
                    let removed = countBefore - logStore.entries.count
                    pruneResult = removed > 0
                        ? "Removed \(removed) expired log\(removed == 1 ? "" : "s")"
                        : "No expired logs to remove"
                }
                .buttonStyle(.shadcn(.outline, size: .sm))

                if let result = pruneResult {
                    Badge(text: result, variant: .secondary)
                }
            }
        }
    }

    // MARK: - Components

    /// Muted monospaced bordered path field with an outline button beside it.
    private func pathRow(path: String, buttonTitle: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Text(path)
                .font(.system(.callout, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .bordered(radius: Theme.Radius.control, fill: Theme.muted)
            Button(buttonTitle, action: action)
                .buttonStyle(.shadcn(.outline, size: .md))
        }
    }

    /// Label and muted description on the left, switch on the right.
    private func toggleRow(title: String, description: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: Theme.Spacing.md)
            Toggle(title, isOn: isOn)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    // MARK: - Actions

    /// Applies a settings change, surfacing any failure in the UI.
    private func saveSettings(_ transform: (inout AppSettingsModel) -> Void) {
        do {
            try appSettings.update(transform)
            settingsError = nil
        } catch {
            settingsError = error.localizedDescription
        }
    }

    private func browseForRclone() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.message = "Select rclone binary"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        saveSettings { $0.rclonePath = url.path }
        appSettings.refreshRcloneVersion()
    }

    private func changeConfigDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select configuration directory"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        saveSettings { $0.configDirectory = url.path }
    }

    private func downloadRclone() {
        isDownloading = true
        downloadError = nil

        Task {
            do {
                let path = try await RcloneService.downloadAndInstall()
                try appSettings.update { settings in
                    settings.rclonePath = path
                }
                appSettings.refreshRcloneVersion()
            } catch {
                downloadError = error.localizedDescription
            }
            isDownloading = false
        }
    }

    private func toggleLoginItem(enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginItemEnabled = SMAppService.mainApp.status == .enabled
            settingsError = "Launch at Login failed: \(error.localizedDescription)"
        }
    }
}
