import SwiftUI

/// Design tokens for Cirrus's shadcn/ui-inspired look: flat surfaces,
/// thin borders, consistent radii and spacing. Colors adapt to light/dark mode.
enum Theme {
    /// Corner radii.
    enum Radius {
        static let card: CGFloat = 8
        static let control: CGFloat = 6
        static let pill: CGFloat = 999
    }

    /// Spacing scale.
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
    }

    /// 1px hairline border used by cards, inputs and outline buttons.
    static let border = Color.primary.opacity(0.1)
    /// Subtle fill for muted areas (code blocks, hover, selected rows).
    static let muted = Color.primary.opacity(0.05)
    /// Slightly stronger fill for hover on muted surfaces.
    static let mutedStrong = Color.primary.opacity(0.08)
    /// Background of card surfaces.
    static let cardBackground = Color(nsColor: .controlBackgroundColor)
    /// Background of page content behind cards.
    static let pageBackground = Color(nsColor: .windowBackgroundColor)
}

extension View {
    /// Applies a rounded hairline border, optionally filled, like a shadcn surface.
    func bordered(radius: CGFloat = Theme.Radius.card, fill: Color = .clear) -> some View {
        background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.border, lineWidth: 1))
    }
}
