import SwiftUI

struct TrayPopupView: View {
    @Environment(TrayPopupState.self) var state
    var onStart: (Profile) -> Void = { _ in }
    var onCancel: (UUID) -> Void = { _ in }
    var onOpenMainWindow: () -> Void = {}
    var onOpenHistory: (UUID) -> Void = { _ in }
    var onQuit: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            contentArea
            Divider()
            footer
        }
        .frame(width: TrayPopupPanel.popupWidth, height: TrayPopupPanel.popupHeight)
    }

    /// Title on the left, sync summary badge on the right.
    private var header: some View {
        HStack {
            Text("Cirrus")
                .font(.headline)
            Spacer()
            summaryBadge
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    /// Summary of all profiles: running count, failed count, or all synced.
    @ViewBuilder
    private var summaryBadge: some View {
        if let summary = Self.summary(for: state.profiles.map { jobStatus(for: $0) }) {
            Badge(text: summary.text, variant: summary.variant, showsDot: summary.variant == .info)
        }
    }

    /// Computes the header badge text and variant from profile statuses.
    /// Running wins over failed; "All synced" only when every profile succeeded.
    static func summary(for statuses: [JobStatus]) -> (text: String, variant: BadgeVariant)? {
        let running = statuses.filter { $0 == .running }.count
        let failed = statuses.filter { $0 == .failed }.count
        if running > 0 { return ("\(running) running", .info) }
        if failed > 0 { return ("\(failed) failed", .destructive) }
        if !statuses.isEmpty && statuses.allSatisfy({ $0 == .success }) { return ("All synced", .success) }
        return nil
    }

    private var contentArea: some View {
        Group {
            if state.profiles.isEmpty {
                PopupEmptyState(onCreateProfile: onOpenMainWindow)
            } else {
                VStack(spacing: 0) {
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(state.profiles) { profile in
                                let status = jobStatus(for: profile)
                                let lastRun = lastSuccessfulRunDate(for: profile)
                                let startedAt = state.activeJobs[profile.id]?.startedAt

                                PopupProfileRow(
                                    profile: profile,
                                    jobStatus: status,
                                    lastRunDate: lastRun,
                                    jobStartedAt: startedAt,
                                    onStart: {
                                        if state.isNetworkConnected {
                                            state.errorMessage = nil
                                            state.isNetworkError = false
                                            onStart(profile)
                                        } else {
                                            state.errorMessage = "No network connection. Cannot start sync."
                                            state.isNetworkError = true
                                        }
                                    },
                                    onCancel: {
                                        onCancel(profile.id)
                                    },
                                    onHistory: {
                                        onOpenHistory(profile.id)
                                    }
                                )
                            }
                        }
                        .padding(6)
                    }

                    if let error = state.errorMessage {
                        errorStrip(error)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: state.isNetworkConnected) {
            if state.isNetworkConnected && state.isNetworkError {
                state.errorMessage = nil
                state.isNetworkError = false
            }
        }
    }

    /// Compact red inline strip for transient errors.
    private func errorStrip(_ message: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.circle")
            Text(message)
                .lineLimit(2)
        }
        .font(.caption)
        .foregroundStyle(.red)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .bordered(radius: Theme.Radius.control, fill: Color.red.opacity(0.06))
        .padding(.horizontal, 6)
        .padding(.bottom, 6)
    }

    private var footer: some View {
        HStack {
            Button("Open Cirrus") {
                onOpenMainWindow()
            }
            .buttonStyle(.shadcn(.ghost, size: .sm))
            Spacer()
            Button {
                onQuit()
            } label: {
                HStack(spacing: 6) {
                    Text("Quit")
                    Text("\u{2318}Q")
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.shadcn(.ghost, size: .sm))
            .keyboardShortcut("q")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private func jobStatus(for profile: Profile) -> JobStatus {
        if let job = state.activeJobs[profile.id] {
            return job.status
        }
        if let lastEntry = state.logEntries.last(where: { $0.profileId == profile.id }) {
            return lastEntry.status
        }
        return .idle
    }

    private func lastSuccessfulRunDate(for profile: Profile) -> Date? {
        state.logEntries
            .filter { $0.profileId == profile.id && $0.status == .success }
            .last?
            .completedAt
    }
}
