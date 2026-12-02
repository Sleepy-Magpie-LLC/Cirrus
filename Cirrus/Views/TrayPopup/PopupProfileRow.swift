import SwiftUI

/// A rounded, hoverable profile row in the tray popup with trailing ghost icon actions.
struct PopupProfileRow: View {
    let profile: Profile
    let jobStatus: JobStatus
    let lastRunDate: Date?
    let jobStartedAt: Date?
    var onStart: () -> Void = {}
    var onCancel: () -> Void = {}
    var onHistory: () -> Void = {}

    @State private var hovering = false

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                StatusBadge(status: jobStatus)

                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.name)
                        .font(.callout.weight(.medium))
                        .lineLimit(1)

                    metadataView
                }

                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onHistory()
            }

            actionButtons
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.control)
                .fill(hovering ? Theme.muted : .clear)
        )
        .onHover { hovering = $0 }
    }

    @ViewBuilder
    private var metadataView: some View {
        if jobStatus == .running, let startedAt = jobStartedAt {
            TimelineView(.periodic(from: startedAt, by: 1)) { _ in
                Text(elapsedString(from: startedAt))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else if let date = lastRunDate {
            Text(date, style: .relative)
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            Text("Never run")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        HStack(spacing: 2) {
            if jobStatus == .running {
                Button(action: onCancel) {
                    Image(systemName: "stop.fill")
                }
                .buttonStyle(.shadcn(.ghost, size: .icon, tint: .red))
                .help("Stop sync")
            } else {
                Button(action: onStart) {
                    Image(systemName: "play.fill")
                }
                .buttonStyle(.shadcn(.ghost, size: .icon, tint: .green))
                .help("Run sync")

                Button(action: onHistory) {
                    Image(systemName: "clock.arrow.circlepath")
                }
                .buttonStyle(.shadcn(.ghost, size: .icon))
                .help("View history")
            }
        }
    }

    private func elapsedString(from date: Date) -> String {
        let elapsed = Int(Date().timeIntervalSince(date))
        let minutes = elapsed / 60
        let seconds = elapsed % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
