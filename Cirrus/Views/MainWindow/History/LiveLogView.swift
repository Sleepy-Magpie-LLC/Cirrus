import SwiftUI

struct LiveLogView: View {
    let logEntryId: UUID
    @Environment(LogStore.self) private var logStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var command: String? {
        logStore.entries.first(where: { $0.id == logEntryId })?.command
    }

    /// Bordered log panel with a small muted header above the streaming output.
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Theme.Spacing.sm) {
                Label("Live Output", systemImage: "antenna.radiowaves.left.and.right")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, Theme.Spacing.md)
            .frame(height: 36)
            Divider()
            logScroll
        }
        .bordered(fill: Theme.muted)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
    }

    /// Auto-scrolling monospaced output.
    private var logScroll: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let command {
                        Text("$ \(command)")
                            .font(.system(.callout, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .textSelection(.enabled)
                        Divider()
                    }

                    let buffer = logStore.liveBuffer[logEntryId] ?? "Waiting for output..."
                    let lines = buffer.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line.isEmpty ? " " : line)
                            .font(.system(.callout, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 1)
                            .background(LogViewerSheet.backgroundColor(for: line))
                    }
                    .textSelection(.enabled)
                    .id("logContent")
                }

                Color.clear.frame(height: 1).id("bottom")
            }
            .onChange(of: logStore.liveBuffer[logEntryId]) {
                if !reduceMotion {
                    withAnimation(.easeOut(duration: 0.1)) {
                        proxy.scrollTo("bottom", anchor: .bottom)
                    }
                } else {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
    }
}
