import SwiftUI

/// Centered empty state: icon in a muted circle, title, description and an
/// optional primary action.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    var message: String?
    var actionTitle: String?
    var compact = false
    var action: () -> Void = {}

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: compact ? 18 : 22))
                .foregroundStyle(.secondary)
                .frame(width: compact ? 40 : 52, height: compact ? 40 : 52)
                .background(Circle().fill(Theme.muted))

            VStack(spacing: 4) {
                Text(title)
                    .font(compact ? .callout.weight(.semibold) : .headline)
                if let message {
                    Text(message)
                        .font(compact ? .caption : .callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let actionTitle {
                Button(action: action) {
                    Label(actionTitle, systemImage: "plus")
                }
                .buttonStyle(.shadcn(.primary, size: compact ? .sm : .md))
            }
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
