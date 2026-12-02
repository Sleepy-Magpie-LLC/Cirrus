import SwiftUI

/// shadcn-style card: rounded surface with a hairline border and an optional
/// title/description header above its content.
struct Card<Content: View>: View {
    var title: String?
    var description: String?
    var padding: CGFloat = Theme.Spacing.lg
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            if title != nil || description != nil {
                VStack(alignment: .leading, spacing: 2) {
                    if let title {
                        Text(title)
                            .font(.headline)
                    }
                    if let description {
                        Text(description)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .bordered(fill: Theme.cardBackground)
    }
}

/// Label-above-field form row with optional helper or error text.
struct FormField<Content: View>: View {
    let label: String
    var helper: String?
    var error: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline.weight(.medium))
            content
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            } else if let helper {
                Text(helper)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
