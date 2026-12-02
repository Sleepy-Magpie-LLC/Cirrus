import SwiftUI

struct IgnorePattern: Identifiable {
    let id = UUID()
    var value: String
}

/// Create/edit form for a sync profile, laid out as shadcn-style cards with a sticky footer.
struct ProfileFormView: View {
    @Environment(AppSettings.self) private var appSettings
    @Environment(ProfileStore.self) private var profileStore
    @Environment(\.dismiss) private var dismiss

    var editingProfile: Profile?

    @State private var name = ""
    @State private var nameTouched = false
    @State private var source: Endpoint = .empty
    @State private var destination: Endpoint = .empty
    @State private var action: RcloneAction = .sync
    @State private var ignorePatterns: [IgnorePattern] = []
    @State private var extraFlags = ""
    @State private var discoveredRemotes: [String] = []
    @State private var saveError: String?
    @State private var creationMode: CreationMode = .manual
    @State private var showCommandPreview = false
    @State private var showIgnorePatterns = false
    @State private var logRetentionDays: Int? = nil
    @State private var logRetentionEnabled = false
    @State private var dryRunOutput: String?
    @State private var isDryRunning = false
    @State private var scheduleEnabled = false
    @State private var schedule: CronSchedule?
    @State private var showDeleteConfirmation = false

    enum CreationMode: String, CaseIterable {
        case manual = "Manual"
        case paste = "Paste Command"
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    if editingProfile == nil {
                        creationModeTabs
                    }

                    if editingProfile != nil {
                        runningJobWarning
                    }

                    generalCard
                    endpointsCard
                    optionsCard
                    scheduleCard
                    logRetentionCard
                    dryRunCard
                }
                .padding(Theme.Spacing.xl)
            }

            if let error = saveError {
                AlertBox(title: "Could not save", message: error, systemImage: "exclamationmark.circle", tint: .red)
                    .padding(.horizontal, Theme.Spacing.xl)
                    .padding(.bottom, Theme.Spacing.md)
            }

            Divider()
            footerBar
        }
        .frame(minWidth: 500, minHeight: 400)
        .onAppear {
            loadRemotes()
            if let profile = editingProfile {
                populateFrom(profile)
            }
        }
    }

    // MARK: - Layout pieces

    /// Segmented "tabs" switching between manual entry and pasting an rclone command (new profiles only).
    private var creationModeTabs: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Picker("Creation Mode", selection: $creationMode) {
                ForEach(CreationMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if creationMode == .paste {
                Card(title: "Paste Command", description: "Fill the form from an existing rclone command.") {
                    PasteCommandView { result in
                        applyParseResult(result)
                        creationMode = .manual
                    }
                }
            }
        }
    }

    /// Footer with Delete (edit mode), Cancel and Save buttons.
    private var footerBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            if editingProfile != nil {
                Button("Delete") {
                    showDeleteConfirmation = true
                }
                .buttonStyle(.shadcn(.ghost, tint: .red))
            }

            Spacer()

            Button("Cancel") { dismiss() }
                .buttonStyle(.shadcn(.outline))
                .keyboardShortcut(.cancelAction)

            Button("Save") { saveProfile() }
                .buttonStyle(.shadcn(.primary))
                .keyboardShortcut(.defaultAction)
                .disabled(!isValid)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.vertical, Theme.Spacing.md)
        .alert("Delete Profile?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) { deleteProfile() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete \"\(editingProfile?.name ?? "")\"? This cannot be undone.")
        }
    }

    // MARK: - Sections

    /// General card: profile name and rclone action.
    private var generalCard: some View {
        Card(title: "General", description: "Name this profile and choose what rclone should do.") {
            FormField(label: "Name", error: nameError) {
                TextField("", text: $name, prompt: Text("Profile Name"))
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: name) { nameTouched = true }
            }
            FormField(label: "Action") {
                ActionSelectorView(selectedAction: $action)
            }
        }
    }

    /// Source and destination card with a link to the rclone storage docs.
    private var endpointsCard: some View {
        Card(title: "Source & Destination", description: "Where files come from and where they go.") {
            EndpointFormSection(
                title: "Source",
                endpoint: $source,
                discoveredRemotes: discoveredRemotes,
                rclonePath: appSettings.settings.rclonePath
            )
            EndpointFormSection(
                title: "Destination",
                endpoint: $destination,
                discoveredRemotes: discoveredRemotes,
                rclonePath: appSettings.settings.rclonePath
            )

            HStack(spacing: 4) {
                Text("For info on connecting to a supported storage system, see")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Link("rclone documentation", destination: URL(string: "https://rclone.org/overview/")!)
                    .font(.caption)
            }
        }
    }

    /// Options card: extra flags, ignore patterns and command preview.
    private var optionsCard: some View {
        Card(title: "Options", description: "Extra flags, ignore patterns and a preview of the final command.") {
            flagsSection
            ignorePatternsSection
            commandPreviewSection
        }
    }

    /// Collapsible ignore pattern editor.
    private var ignorePatternsSection: some View {
        let count = ignorePatterns.filter { !$0.value.isEmpty }.count
        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            disclosureButton(
                title: count > 0 ? "Ignore Patterns (\(count))" : "Ignore Patterns",
                isExpanded: showIgnorePatterns
            ) { showIgnorePatterns.toggle() }

            if showIgnorePatterns {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    ForEach($ignorePatterns) { $pattern in
                        HStack(spacing: Theme.Spacing.sm) {
                            TextField("", text: $pattern.value, prompt: Text("Pattern"))
                                .textFieldStyle(.roundedBorder)
                            Button {
                                ignorePatterns.removeAll { $0.id == pattern.id }
                            } label: {
                                Image(systemName: "minus.circle")
                            }
                            .buttonStyle(.shadcn(.ghost, size: .icon, tint: .red))
                            .help("Remove pattern")
                        }
                    }
                    Button {
                        ignorePatterns.append(IgnorePattern(value: ""))
                    } label: {
                        Label("Add Pattern", systemImage: "plus")
                    }
                    .buttonStyle(.shadcn(.outline, size: .sm))
                }
            }
        }
    }

    /// Ghost-style expand/collapse row used by collapsible option groups.
    private func disclosureButton(title: String, isExpanded: Bool, toggle: @escaping () -> Void) -> some View {
        Button {
            withAnimation { toggle() }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption2)
                    .frame(width: 10)
                Text(title)
            }
        }
        .buttonStyle(.shadcn(.ghost, size: .sm))
    }

    /// Extra rclone flags field.
    private var flagsSection: some View {
        FormField(label: "Extra Flags", helper: "Appended to the generated rclone command.") {
            TextField("", text: $extraFlags, prompt: Text("e.g., --verbose --dry-run"))
                .textFieldStyle(.roundedBorder)
        }
    }

    /// Collapsible command preview in a muted monospaced block with a copy button.
    private var commandPreviewSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            disclosureButton(title: "Command Preview", isExpanded: showCommandPreview) {
                showCommandPreview.toggle()
            }

            if showCommandPreview {
                let command = RcloneService.commandPreview(
                    rclonePath: appSettings.settings.rclonePath,
                    action: action,
                    source: source,
                    destination: destination,
                    ignorePatterns: ignorePatterns.map(\.value),
                    extraFlags: extraFlags
                )
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    Text(command)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(command, forType: .string)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.shadcn(.ghost, size: .icon))
                    .help("Copy to clipboard")
                }
                .padding(Theme.Spacing.sm)
                .bordered(radius: Theme.Radius.control, fill: Theme.muted)
            }
        }
    }

    /// Schedule card with enable toggle and cron builder.
    private var scheduleCard: some View {
        Card(title: "Schedule", description: "Run this profile automatically on a recurring schedule.") {
            Toggle("Enable automatic scheduling", isOn: $scheduleEnabled)
                .onChange(of: scheduleEnabled) {
                    if !scheduleEnabled {
                        schedule = nil
                    }
                }

            if scheduleEnabled {
                CronBuilderView(schedule: $schedule)
            }
        }
    }

    /// Log retention card with enable toggle and days field.
    private var logRetentionCard: some View {
        Card(title: "Log Retention", description: "Automatically delete old run logs for this profile.") {
            Toggle("Automatically prune old logs", isOn: $logRetentionEnabled)
                .onChange(of: logRetentionEnabled) {
                    if !logRetentionEnabled {
                        logRetentionDays = nil
                    } else if logRetentionDays == nil {
                        logRetentionDays = 30
                    }
                }

            if logRetentionEnabled {
                FormField(label: "Keep logs for (days)") {
                    TextField(
                        "",
                        value: Binding(
                            get: { logRetentionDays ?? 30 },
                            set: { logRetentionDays = max(1, min(365, $0)) }
                        ),
                        format: .number
                    )
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                }
            }
        }
    }

    private var runningJobWarning: some View {
        // UI hook for FR19: activates when JobManager (Epic 3) is injected
        EmptyView()
    }

    /// Test run card: dry run button and output in a muted monospaced block.
    private var dryRunCard: some View {
        Card(title: "Test Run", description: "Preview what would change. No files will be modified.") {
            HStack(spacing: Theme.Spacing.sm) {
                Button {
                    runDryRun()
                } label: {
                    Label("Test (Dry Run)", systemImage: "play.circle")
                }
                .buttonStyle(.shadcn(.outline))
                .disabled(!isValid || isDryRunning || appSettings.settings.rclonePath == nil)

                if isDryRunning {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let output = dryRunOutput {
                ScrollView {
                    Text(output)
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(Theme.Spacing.sm)
                }
                .frame(maxHeight: 200)
                .bordered(radius: Theme.Radius.control, fill: Theme.muted)
            }
        }
    }

    // MARK: - Computed

    /// Inline message for the name field when it is empty.
    private var nameError: String? {
        guard nameTouched else { return nil }
        return name.trimmingCharacters(in: .whitespaces).isEmpty ? "Name is required" : nil
    }

    private var isValid: Bool {
        let nameOk = !name.trimmingCharacters(in: .whitespaces).isEmpty
        let sourceOk = source.isLocal
            ? !source.path.trimmingCharacters(in: .whitespaces).isEmpty
            : !source.remoteName.trimmingCharacters(in: .whitespaces).isEmpty
        let destOk = destination.isLocal
            ? !destination.path.trimmingCharacters(in: .whitespaces).isEmpty
            : !destination.remoteName.trimmingCharacters(in: .whitespaces).isEmpty
        return nameOk && sourceOk && destOk
    }

    // MARK: - Actions

    private func loadRemotes() {
        guard let rclonePath = appSettings.settings.rclonePath else { return }
        do {
            discoveredRemotes = try RcloneService.listRemotes(rclonePath: rclonePath)
        } catch {
            // Remotes discovery failed — user can still type manually
        }
    }

    private func applyParseResult(_ result: RcloneCommandParser.ParseResult) {
        if let parsed = result.action { action = parsed }
        if let src = result.source { source = src }
        if let dst = result.destination { destination = dst }
        if !result.ignorePatterns.isEmpty { ignorePatterns = result.ignorePatterns.map { IgnorePattern(value: $0) } }
        if !result.extraFlags.isEmpty { extraFlags = result.extraFlags }
    }

    private func runDryRun() {
        guard let rclonePath = appSettings.settings.rclonePath else { return }
        isDryRunning = true
        dryRunOutput = nil

        let currentAction = action
        let currentSource = source
        let currentDest = destination
        let currentPatterns = ignorePatterns.map(\.value).filter { !$0.isEmpty }
        let currentFlags = extraFlags

        Task.detached {
            let result: String
            do {
                result = try RcloneService.dryRun(
                    rclonePath: rclonePath,
                    action: currentAction,
                    source: currentSource,
                    destination: currentDest,
                    ignorePatterns: currentPatterns,
                    extraFlags: currentFlags
                )
            } catch let error as CirrusError {
                switch error {
                case .rcloneExecutionFailed(let exitCode, let stderr):
                    let firstLine = stderr
                        .components(separatedBy: .newlines)
                        .first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
                        ?? "Unknown error"
                    result = "Error (exit code \(exitCode)): \(firstLine)"
                default:
                    result = "Error: \(error.errorDescription ?? error.localizedDescription)"
                }
            } catch {
                result = "Error: \(error.localizedDescription)"
            }
            await MainActor.run {
                let cleaned = result.strippingANSICodes()
                dryRunOutput = cleaned.isEmpty ? "No changes detected." : cleaned
                isDryRunning = false
            }
        }
    }

    private func populateFrom(_ profile: Profile) {
        name = profile.name
        source = profile.source
        destination = profile.destination
        action = profile.action
        ignorePatterns = profile.ignorePatterns.map { IgnorePattern(value: $0) }
        extraFlags = profile.extraFlags
        schedule = profile.schedule
        scheduleEnabled = profile.schedule?.enabled == true
        logRetentionDays = profile.logRetentionDays
        logRetentionEnabled = profile.logRetentionDays != nil
    }

    private func deleteProfile() {
        guard let profile = editingProfile else { return }
        do {
            try profileStore.delete(profile)
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func saveProfile() {
        let filteredPatterns = ignorePatterns.map(\.value).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        let trimmedSource = Endpoint(
            remoteName: source.remoteName.trimmingCharacters(in: .whitespaces),
            path: source.path.trimmingCharacters(in: .whitespaces)
        )
        let trimmedDest = Endpoint(
            remoteName: destination.remoteName.trimmingCharacters(in: .whitespaces),
            path: destination.path.trimmingCharacters(in: .whitespaces)
        )

        let profile: Profile
        if let existing = editingProfile {
            profile = Profile(
                id: existing.id,
                name: name.trimmingCharacters(in: .whitespaces),
                source: trimmedSource,
                destination: trimmedDest,
                action: action,
                ignorePatterns: filteredPatterns,
                extraFlags: extraFlags,
                schedule: scheduleEnabled ? schedule : nil,
                logRetentionDays: logRetentionEnabled ? logRetentionDays : nil,
                groupName: existing.groupName,
                sortOrder: existing.sortOrder,
                createdAt: existing.createdAt
            )
        } else {
            profile = Profile(
                name: name.trimmingCharacters(in: .whitespaces),
                source: trimmedSource,
                destination: trimmedDest,
                action: action,
                ignorePatterns: filteredPatterns,
                extraFlags: extraFlags,
                schedule: scheduleEnabled ? schedule : nil,
                logRetentionDays: logRetentionEnabled ? logRetentionDays : nil
            )
        }

        do {
            try profileStore.save(profile)
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }
}
