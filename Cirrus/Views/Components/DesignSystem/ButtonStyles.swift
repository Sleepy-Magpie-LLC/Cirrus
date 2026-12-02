import SwiftUI

/// shadcn button variants rendered natively.
enum ShadcnVariant {
    case primary
    case secondary
    case outline
    case ghost
    case destructive
}

/// shadcn button sizes. `.icon` is a square button for a single glyph.
enum ShadcnSize {
    case sm
    case md
    case icon
}

/// Button style that reproduces shadcn/ui variants (primary, outline, ghost...)
/// with hover, pressed and disabled states.
struct ShadcnButtonStyle: ButtonStyle {
    var variant: ShadcnVariant = .primary
    var size: ShadcnSize = .md
    /// Optional tint for primary buttons; defaults to the system accent.
    var tint: Color?

    func makeBody(configuration: Configuration) -> some View {
        ShadcnButtonBody(configuration: configuration, variant: variant, size: size, tint: tint)
    }

    /// Foreground color for a variant (exposed for tests).
    static func foreground(for variant: ShadcnVariant, tint: Color? = nil) -> Color {
        switch variant {
        case .primary, .destructive: .white
        case .secondary, .outline, .ghost: tint ?? .primary
        }
    }

    /// Base fill for a variant before hover/press (exposed for tests).
    static func fill(for variant: ShadcnVariant, tint: Color? = nil) -> Color {
        switch variant {
        case .primary: tint ?? .accentColor
        case .destructive: .red
        case .secondary: Theme.mutedStrong
        case .outline: Theme.cardBackground
        case .ghost: .clear
        }
    }

    /// Whether a variant draws a hairline border (exposed for tests).
    static func hasBorder(_ variant: ShadcnVariant) -> Bool {
        variant == .outline
    }
}

/// Renders the button body. Separate view so it can track hover and enabled state.
private struct ShadcnButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let variant: ShadcnVariant
    let size: ShadcnSize
    let tint: Color?
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(size == .sm ? .caption.weight(.medium) : .callout.weight(.medium))
            .labelStyle(.titleAndIcon)
            .foregroundStyle(ShadcnButtonStyle.foreground(for: variant, tint: tint))
            .padding(.horizontal, horizontalPadding)
            .frame(minWidth: size == .icon ? height : nil, minHeight: height)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.control)
                    .fill(ShadcnButtonStyle.fill(for: variant, tint: tint))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.control)
                    .fill(hoverOverlay)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.control)
                    .strokeBorder(ShadcnButtonStyle.hasBorder(variant) ? Theme.border : .clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.control))
            .opacity(isEnabled ? 1 : 0.5)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.12), value: hovering)
    }

    private var height: CGFloat {
        switch size {
        case .sm: 24
        case .md: 30
        case .icon: 26
        }
    }

    private var horizontalPadding: CGFloat {
        switch size {
        case .sm: 8
        case .md: 12
        case .icon: 0
        }
    }

    private var hoverOverlay: Color {
        guard isEnabled else { return .clear }
        let active = configuration.isPressed ? 2.0 : (hovering ? 1.0 : 0)
        switch variant {
        case .primary, .destructive:
            return Color.black.opacity(0.1 * active)
        case .secondary, .outline, .ghost:
            return Color.primary.opacity(0.06 * active)
        }
    }
}

extension ButtonStyle where Self == ShadcnButtonStyle {
    /// shadcn-style button, e.g. `.buttonStyle(.shadcn(.outline, size: .sm))`.
    static func shadcn(_ variant: ShadcnVariant = .primary, size: ShadcnSize = .md, tint: Color? = nil) -> ShadcnButtonStyle {
        ShadcnButtonStyle(variant: variant, size: size, tint: tint)
    }
}
