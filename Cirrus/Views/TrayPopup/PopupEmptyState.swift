import SwiftUI

/// Compact empty state shown in the tray popup when no profiles exist.
struct PopupEmptyState: View {
    var onCreateProfile: () -> Void = {}

    var body: some View {
        EmptyStateView(
            systemImage: "folder.badge.plus",
            title: "No profiles yet",
            message: "Create a profile to start syncing.",
            actionTitle: "New Profile",
            compact: true,
            action: onCreateProfile
        )
    }
}
