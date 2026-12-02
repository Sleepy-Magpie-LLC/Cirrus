import SwiftUI

/// shadcn badge variants.
enum BadgeVariant {
    case secondary
    case outline
    case success
    case warning
    case destructive
    case info
}

/// Small pill label, optionally with a leading status dot or icon.
struct Badge: View {
    let text: String
    var variant: BadgeVariant = .secondary
    var systemImage: String?
    var showsDot = false

    var body: some View {
        HStack(spacing: 4) {
            if showsDot {
                Circle()
                    .fill(Self.tint(for: variant))
                    .frame(width: 6, height: 6)
            }
            if let systemImage {
                Image(systemName: systemImage)
                    .imageScale(.small)
            }
            Text(text)
                .lineLimit(1)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(Self.foreground(for: variant))
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(Capsule().fill(Self.background(for: variant)))
        .overlay(Capsule().strokeBorder(variant == .outline ? Theme.border : .clear, lineWidth: 1))
    }

    /// Accent color for a variant (dot and tinted backgrounds).
    static func tint(for variant: BadgeVariant) -> Color {
        switch variant {
        case .secondary, .outline: .secondary
        case .success: .green
        case .warning: .orange
        case .destructive: .red
        case .info: .yellow
        }
    }

    /// Text color for a variant.
    static func foreground(for variant: BadgeVariant) -> Color {
        switch variant {
        case .secondary, .outline: .primary
        default: tint(for: variant)
        }
    }

    /// Background fill for a variant.
    static func background(for variant: BadgeVariant) -> Color {
        switch variant {
        case .secondary: Theme.mutedStrong
        case .outline: .clear
        default: tint(for: variant).opacity(0.12)
        }
    }
}
