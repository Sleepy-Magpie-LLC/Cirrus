import SwiftUI

struct HistoryTabView: View {
    @Environment(ProfileStore.self) private var profileStore
    @Environment(JobManager.self) private var jobManager
    @Environment(LogStore.self) private var logStore
    @Environment(NetworkMonitor.self) private var networkMonitor
    @Binding var externalProfileId: UUID?
    @State private var selectedProfileId: UUID?
    @State private var selectedLogEntryId: UUID?
    @State private var cancelConfirmation = false
    @State private var startError: String?
    @State private var statusFilter: JobStatus?

    /// Minimum height for the log preview pane in the split view.
    static let logPreviewMinHeight: CGFloat = 160
    /// Minimum height for the runs list pane so it stays on screen.
    static let runsListMinHeight: CGFloat = 120

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "History", description: "Past and live runs for each profile") {
                headerActions
            }
            historyContent
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            if selectedProfileId == nil {
                selectedProfileId = profileStore.profiles.first?.id
            }
            syncSelectionForCurrentProfile()
        }
        .onChange(of: externalProfileId) {
            if let id = externalProfileId {
                selectedProfileId = id
                externalProfileId = nil
            }
        }
        .onChange(of: selectedProfileId) {
            syncSelectionForCurrentProfile()
        }
        .onChange(of: selectedProfileLiveEntryId) {
            // Jump to live output when a job starts for this profile.
            if let liveId = selectedProfileLiveEntryId {
                selectedLogEntryId = liveId
            }
        }
        .alert("Error", isPresented: Binding(
            get: { startError != nil },
            set: { if !$0 { startError = nil } }
        )) {
            Button("OK") { startError = nil }
        } message: {
            if let error = startError {
                Text(error)
            }
        }
        .alert("Cancel Job", isPresented: $cancelConfirmation) {
            Button("Cancel Job", role: .destructive) {
                if let profileId = selectedProfileId {
                    jobManager.cancelJob(for: profileId)
                }
            }
            Button("Keep Running", role: .cancel) {}
        } message: {
            Text("Cancel the running job?")
        }
    }

    /// Options for the status filter select ("All" plus each finished status).
    static let statusFilterOptions: [SelectOption<JobStatus?>] = [
        SelectOption(value: nil, label: "All statuses"),
        SelectOption(value: .success, label: "Success", dividerBefore: true),
        SelectOption(value: .failed, label: "Failed"),
        SelectOption(value: .interrupted, label: "Interrupted"),
        SelectOption(value: .canceled, label: "Canceled"),
    ]

    /// Profile picker, status filter and Run/Cancel button for the page header.
    private var headerActions: some View {
        HStack(spacing: Theme.Spacing.sm) {
            SelectMenu(
                selection: $selectedProfileId,
                options: profileStore.profiles.map { profile in
                    let badge = StatusBadge(status: currentStatus(for: profile))
                    return SelectOption(
                        value: profile.id as UUID?,
                        label: profile.name,
                        systemImage: badge.symbolName,
                        iconColor: badge.color
                    )
                },
                placeholder: "Select profile",
                accessibilityLabel: "Profile"
            )

            SelectMenu(
                selection: $statusFilter,
                options: Self.statusFilterOptions,
                width: 140,
                accessibilityLabel: "Status filter"
            )

            if let profileId = selectedProfileId {
                if jobManager.isRunning(for: profileId) {
                    Button {
                        cancelConfirmation = true
                    } label: {
                        Label("Cancel", systemImage: "stop.fill")
                    }
                    .buttonStyle(.shadcn(.destructive))
                } else {
                    Button {
                        guard let profile = profileStore.profile(for: profileId) else { return }
                        guard networkMonitor.isConnected else {
                            startError = "No network connection. Cannot start sync."
                            return
                        }
                        do {
                            try jobManager.startJob(for: profile)
                        } catch {
                            startError = error.localizedDescription
                        }
                    } label: {
                        Label("Run", systemImage: "play.fill")
                    }
                    .buttonStyle(.shadcn(.primary, tint: .green))
                }
            }
        }
    }

    @ViewBuilder
    private var historyContent: some View {
        if let profileId = selectedProfileId {
            let allEntries = logStore.entries(for: profileId)
            let entries = statusFilter.map { filter in
                allEntries.filter { $0.status == filter }
            } ?? allEntries
            let isLive = jobManager.isRunning(for: profileId)

            VSplitView {
                logPanel(profileId: profileId, allEntries: allEntries)
                    .frame(minHeight: Self.logPreviewMinHeight, maxHeight: .infinity)
                    .layoutPriority(1)

                runsPanel(entries: entries, allEntries: allEntries, isLive: isLive)
                    .frame(minHeight: Self.runsListMinHeight, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            emptyHistory
        }
    }

    @ViewBuilder
    private func logPanel(profileId: UUID, allEntries: [LogEntry]) -> some View {
        let selectedEntry = selectedLogEntryId.flatMap { id in
            allEntries.first(where: { $0.id == id }) ?? logStore.entries.first(where: { $0.id == id })
        }
        let liveEntryId = jobManager.activeJobs[profileId]?.logEntryId
        // Preview follows list selection. Live stream only when that run is selected (or nothing is).
        let showingLive = jobManager.isRunning(for: profileId)
            && liveEntryId != nil
            && (selectedLogEntryId == nil || selectedLogEntryId == liveEntryId)

        VStack(alignment: .leading, spacing: 0) {
            if showingLive, let liveEntryId {
                LiveLogView(logEntryId: liveEntryId)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let selectedEntry {
                if selectedEntry.status == .running,
                   logStore.liveBuffer[selectedEntry.id] != nil {
                    LiveLogView(logEntryId: selectedEntry.id)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    LogViewerSheet(entry: selectedEntry)
                        .id(selectedEntry.id)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                emptyLogPanel
            }
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.vertical, Theme.Spacing.sm)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Runs list with a muted title; rows are tap-selectable with a muted rounded highlight.
    @ViewBuilder
    private func runsPanel(entries: [LogEntry], allEntries: [LogEntry], isLive: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Runs")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, Theme.Spacing.xs)

            if entries.isEmpty && !isLive {
                emptyHistoryList
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(entries) { entry in
                            let laterEntries = allEntries.drop(while: { $0.id != entry.id }).dropFirst()
                            let previousDuration = laterEntries
                                .first(where: { $0.status == .success })?.durationSeconds
                            let isSelected = selectedLogEntryId == entry.id
                            HistoryRunRow(entry: entry, previousDuration: previousDuration)
                                .padding(.horizontal, Theme.Spacing.md)
                                .padding(.vertical, Theme.Spacing.xs)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.Radius.control)
                                        .fill(isSelected ? Theme.mutedStrong : .clear)
                                )
                                .contentShape(Rectangle())
                                .onTapGesture { selectedLogEntryId = entry.id }
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.bottom, Theme.Spacing.sm)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyLogPanel: some View {
        EmptyStateView(
            systemImage: "doc.text.magnifyingglass",
            title: "Select a run to view its log",
            compact: true
        )
        .bordered(fill: Theme.muted)
    }

    private var emptyHistoryList: some View {
        EmptyStateView(
            systemImage: "clock.arrow.circlepath",
            title: "No Run History",
            message: "This profile hasn't been run yet.",
            compact: true
        )
    }

    private var emptyHistory: some View {
        EmptyStateView(
            systemImage: "clock.arrow.circlepath",
            title: "No Profiles",
            message: "Create a profile to see its run history here."
        )
    }

    /// Live log entry for the selected profile, if a job is running.
    private var selectedProfileLiveEntryId: UUID? {
        guard let profileId = selectedProfileId,
              jobManager.isRunning(for: profileId) else { return nil }
        return jobManager.activeJobs[profileId]?.logEntryId
    }

    private func currentStatus(for profile: Profile) -> JobStatus {
        if jobManager.isRunning(for: profile.id) {
            return .running
        }
        return logStore.lastStatus(for: profile.id) ?? .idle
    }

    /// Prefer the live run, otherwise the newest entry for this profile.
    private func syncSelectionForCurrentProfile() {
        guard let profileId = selectedProfileId else {
            selectedLogEntryId = nil
            return
        }
        if let liveId = selectedProfileLiveEntryId {
            selectedLogEntryId = liveId
            return
        }
        selectedLogEntryId = logStore.entries(for: profileId).first?.id
    }
}
