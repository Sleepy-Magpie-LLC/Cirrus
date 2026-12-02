import SwiftUI

/// Profile card shown in the main window's Profiles tab: name, action and
/// status badges, source/destination, run metadata, and Run/Cancel plus a
/// overflow menu for edit, history and delete.
struct GUIProfileRow: View {
    let profile: Profile
    let jobStatus: JobStatus
    let lastRunDate: Date?
    let jobStartedAt: Date?
    var onStart: () -> Void = {}
    var onCancel: () -> Void = {}
    var onEdit: () -> Void = {}
    var onSelectHistory: () -> Void = {}
    var onDelete: () -> Void = {}

    @State private var hovering = false

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: Theme.Spacing.sm) {
                    Text(profile.name)
                        .font(.headline)
                        .lineLimit(1)
                    Badge(text: profile.action.displayDescription, variant: .outline)
                    StatusBadge(status: jobStatus, style: .pill)
                }

                HStack(spacing: 6) {
                    endpointText(profile.source.displayString)
                    Image(systemName: "arrow.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    endpointText(profile.destination.displayString)
                }

                HStack(spacing: Theme.Spacing.sm) {
                    statusInfo
                    Text("·").foregroundStyle(.tertiary)
                    scheduleInfo
                }
                .font(.caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { onSelectHistory() }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("View sync history")

            actionButtons
        }
        .padding(Theme.Spacing.lg)
        .bordered(fill: hovering ? Theme.muted : Theme.cardBackground)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }

    /// Muted monospaced endpoint label that truncates in the middle.
    private func endpointText(_ text: String) -> some View {
        Text(text)
            .font(.caption.monospaced())
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
    }

    /// Elapsed time while running, otherwise time since last successful sync.
    @ViewBuilder
    private var statusInfo: some View {
        if jobStatus == .running, let startedAt = jobStartedAt {
            TimelineView(.periodic(from: startedAt, by: 1)) { _ in
                Label("Running \(elapsedString(from: startedAt))", systemImage: "timer")
                    .foregroundStyle(.secondary)
            }
        } else if let date = lastRunDate {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Label("Synced \(Self.relativeSinceSync(from: date, now: context.date))", systemImage: "clock")
                    .foregroundStyle(.secondary)
                    .help("Last synced: \(date.formatted(date: .abbreviated, time: .shortened))")
            }
        } else {
            Label("Never run", systemImage: "clock")
                .foregroundStyle(.tertiary)
                .help("This profile has never been synced")
        }
    }

    /// Formats time since `date` as a short relative string ("30s ago", "2h ago").
    static func relativeSinceSync(from date: Date, now: Date = Date()) -> String {
        let elapsed = Int(now.timeIntervalSince(date))
        if elapsed < 0 { return "Just now" }
        if elapsed < 60 { return "\(elapsed)s ago" }
        if elapsed < 3600 {
            let minutes = elapsed / 60
            return "\(minutes)m ago"
        }
        if elapsed < 86400 {
            let hours = elapsed / 3600
            return "\(hours)h ago"
        }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    /// Next scheduled run, or a muted "No schedule" label.
    @ViewBuilder
    private var scheduleInfo: some View {
        if let schedule = profile.schedule, schedule.enabled {
            if let nextFire = try? CronParser.nextFireDate(for: schedule.expression) {
                Label("Next \(nextFire.formatted(date: .abbreviated, time: .shortened))", systemImage: "calendar.badge.clock")
                    .foregroundStyle(.secondary)
                    .help(CronParser.humanReadable(schedule.expression))
            } else {
                Label(CronParser.humanReadable(schedule.expression), systemImage: "calendar.badge.clock")
                    .foregroundStyle(.secondary)
            }
        } else {
            Label("No schedule", systemImage: "calendar")
                .foregroundStyle(.tertiary)
        }
    }

    /// Run or Cancel button plus the overflow menu.
    private var actionButtons: some View {
        HStack(spacing: Theme.Spacing.sm) {
            if jobStatus == .running {
                Button(action: onCancel) {
                    Label("Cancel", systemImage: "stop.fill")
                }
                .buttonStyle(.shadcn(.destructive))
            } else {
                Button(action: onStart) {
                    Label("Run", systemImage: "play.fill")
                }
                .buttonStyle(.shadcn(.primary, tint: .green))
                .help("Start sync now")
            }

            Menu {
                Button("Edit…", systemImage: "pencil", action: onEdit)
                Button("View History", systemImage: "clock.arrow.circlepath", action: onSelectHistory)
                Divider()
                Button("Delete…", systemImage: "trash", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .bordered(radius: Theme.Radius.control, fill: Theme.cardBackground)
            .help("More actions")
        }
    }

    /// Formats elapsed time since `date` as m:ss.
    private func elapsedString(from date: Date) -> String {
        let elapsed = Int(Date().timeIntervalSince(date))
        let minutes = elapsed / 60
        let seconds = elapsed % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
