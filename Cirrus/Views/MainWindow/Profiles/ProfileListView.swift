import SwiftUI

struct ProfileListView: View {
    var onSelectHistory: ((UUID) -> Void)?

    @Environment(ProfileStore.self) private var profileStore
    @Environment(JobManager.self) private var jobManager
    @Environment(LogStore.self) private var logStore
    @State private var showingNewProfile = false
    @State private var editingProfile: Profile?
    @State private var profileToDelete: Profile?
    @State private var profileToCancel: Profile?
    @State private var startError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageHeader(
                title: "Profiles",
                description: "Sync jobs that run rclone on demand or on a schedule"
            ) {
                Button {
                    showingNewProfile = true
                } label: {
                    Label("New Profile", systemImage: "plus")
                }
                .buttonStyle(.shadcn(.primary))
                .keyboardShortcut("n", modifiers: .command)
            }

            if profileStore.profiles.isEmpty {
                emptyState
            } else {
                profileList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.pageBackground)
        .sheet(isPresented: $showingNewProfile) {
            ProfileFormView()
        }
        .sheet(item: $editingProfile) { profile in
            ProfileFormView(editingProfile: profile)
        }
        .alert("Delete Profile", isPresented: Binding(
            get: { profileToDelete != nil },
            set: { if !$0 { profileToDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let profile = profileToDelete {
                    do {
                        try profileStore.delete(profile)
                    } catch {
                        startError = "Couldn't delete '\(profile.name)': \(error.localizedDescription)"
                    }
                    profileToDelete = nil
                }
            }
            Button("Cancel", role: .cancel) {
                profileToDelete = nil
            }
        } message: {
            if let profile = profileToDelete {
                Text("Delete '\(profile.name)'? This cannot be undone.")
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
        .alert("Cancel Job", isPresented: Binding(
            get: { profileToCancel != nil },
            set: { if !$0 { profileToCancel = nil } }
        )) {
            Button("Cancel Job", role: .destructive) {
                if let profile = profileToCancel {
                    jobManager.cancelJob(for: profile.id)
                    profileToCancel = nil
                }
            }
            Button("Keep Running", role: .cancel) {
                profileToCancel = nil
            }
        } message: {
            if let profile = profileToCancel {
                Text("Cancel the running job for '\(profile.name)'?")
            }
        }
    }

    /// Shown when no profiles exist yet.
    private var emptyState: some View {
        EmptyStateView(
            systemImage: "folder.badge.plus",
            title: "No profiles yet",
            message: "Create a profile to start syncing your files with rclone.",
            actionTitle: "New Profile"
        ) {
            showingNewProfile = true
        }
    }

    /// Scrollable stack of profile cards.
    private var profileList: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Spacing.md) {
                ForEach(profileStore.profiles) { profile in
                    profileCard(profile)
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.xl)
        }
    }

    /// Builds the card for one profile with its callbacks and context menu.
    private func profileCard(_ profile: Profile) -> some View {
        GUIProfileRow(
            profile: profile,
            jobStatus: jobStatus(for: profile),
            lastRunDate: lastSuccessfulRunDate(for: profile),
            jobStartedAt: jobManager.activeJobs[profile.id]?.startedAt,
            onStart: {
                do {
                    try jobManager.startJob(for: profile)
                } catch {
                    startError = error.localizedDescription
                }
            },
            onCancel: {
                profileToCancel = profile
            },
            onEdit: {
                editingProfile = profile
            },
            onSelectHistory: {
                onSelectHistory?(profile.id)
            },
            onDelete: {
                profileToDelete = profile
            }
        )
        .contextMenu {
            Button("Edit…") {
                editingProfile = profile
            }
            Button("View History") {
                onSelectHistory?(profile.id)
            }
            Divider()
            Button("Delete…", role: .destructive) {
                profileToDelete = profile
            }
        }
    }

    private func jobStatus(for profile: Profile) -> JobStatus {
        if let job = jobManager.activeJobs[profile.id] {
            return job.status
        }
        if let lastEntry = logStore.entries.last(where: { $0.profileId == profile.id }) {
            return lastEntry.status
        }
        return .idle
    }

    private func lastSuccessfulRunDate(for profile: Profile) -> Date? {
        logStore.entries
            .filter { $0.profileId == profile.id && $0.status == .success }
            .last?
            .completedAt
    }

}
