import SwiftUI

/// Shows a job status either as a colored SF Symbol (`.icon`) or as a
/// shadcn-style pill with a status dot and label (`.pill`).
struct StatusBadge: View {
    enum Style {
        case icon
        case pill
    }

    let status: JobStatus
    var style: Style = .icon

    var body: some View {
        switch style {
        case .icon:
            Image(systemName: symbolName)
                .foregroundStyle(color)
                .accessibilityLabel(accessibilityText)
        case .pill:
            Badge(text: accessibilityText, variant: badgeVariant, showsDot: true)
                .accessibilityLabel(accessibilityText)
        }
    }

    /// Badge variant matching the status color.
    var badgeVariant: BadgeVariant {
        switch status {
        case .idle: .secondary
        case .running: .info
        case .success: .success
        case .failed: .destructive
        case .canceled, .interrupted: .warning
        }
    }

    var symbolName: String {
        switch status {
        case .idle: "circle"
        case .running: "clock.fill"
        case .success: "checkmark.circle.fill"
        case .failed: "xmark.circle.fill"
        case .canceled: "minus.circle"
        case .interrupted: "exclamationmark.triangle"
        }
    }

    var color: Color {
        switch status {
        case .idle: .gray
        case .running: .yellow
        case .success: .green
        case .failed: .red
        case .canceled: .orange
        case .interrupted: .orange
        }
    }

    var accessibilityText: String {
        switch status {
        case .idle: "Idle"
        case .running: "Running"
        case .success: "Success"
        case .failed: "Failed"
        case .canceled: "Canceled"
        case .interrupted: "Interrupted"
        }
    }
}
