import SwiftUI

struct HistoryRunRow: View {
    let entry: LogEntry
    var previousDuration: Double?

    /// Pill status, date in medium weight, and muted duration plus delta.
    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.startedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.body.weight(.medium))

                HStack(spacing: Theme.Spacing.sm) {
                    if entry.status == .running {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            let elapsed = context.date.timeIntervalSince(entry.startedAt)
                            Label(Self.formatDuration(elapsed), systemImage: "timer")
                                .font(.caption)
                                .foregroundStyle(StatusBadge(status: .running).color)
                        }
                    } else if let duration = entry.durationSeconds {
                        Label(Self.formatDuration(duration), systemImage: "timer")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if entry.status == .success {
                            durationDelta(current: duration)
                        }
                    }
                }
            }

            Spacer()

            StatusBadge(status: entry.status, style: .pill)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func durationDelta(current: Double) -> some View {
        if let prev = previousDuration, prev > 0 {
            let change = ((current - prev) / prev) * 100
            if abs(change) >= 5 {
                let isSlower = change > 0
                HStack(spacing: 2) {
                    Image(systemName: isSlower ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption2)
                    Text(String(format: "%+.0f%%", change))
                        .font(.caption)
                }
                .foregroundStyle(isSlower ? .orange : .green)
                .help(String(format: "%@ than previous run (%@)",
                             isSlower ? "Slower" : "Faster",
                             Self.formatDuration(prev)))
            }
        }
    }

    static func formatDuration(_ seconds: Double) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        if hours > 0 { return "\(hours)h \(minutes)m \(secs)s" }
        if minutes > 0 { return "\(minutes)m \(secs)s" }
        return "\(secs)s"
    }
}
