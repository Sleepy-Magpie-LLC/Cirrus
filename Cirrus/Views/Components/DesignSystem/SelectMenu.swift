import SwiftUI

/// One choice in a `SelectMenu`.
struct SelectOption<Value: Hashable>: Identifiable {
    let value: Value
    let label: String
    var systemImage: String?
    var iconColor: Color?
    /// Draws a separator line above this option.
    var dividerBefore = false

    var id: Value { value }
}

/// shadcn-style Select: a bordered trigger showing the current value with a
/// chevron, opening a rounded list with hover highlight and a checkmark on the
/// selected option. Replaces native `.menu` pickers.
struct SelectMenu<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [SelectOption<Value>]
    var placeholder = "Select…"
    /// Fixed trigger width; nil sizes to fit the current label.
    var width: CGFloat?
    var accessibilityLabel = ""

    @State private var isOpen = false
    @State private var hovering = false

    /// Max height of the open list before it scrolls.
    static var listMaxHeight: CGFloat { 280 }

    var body: some View {
        Button {
            isOpen.toggle()
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                if let current = Self.selectedOption(in: options, for: selection) {
                    optionIcon(current)
                    Text(current.label)
                        .lineLimit(1)
                } else {
                    Text(placeholder)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: Theme.Spacing.sm)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .font(.callout)
            .padding(.horizontal, 10)
            .frame(width: width, alignment: .leading)
            .frame(minHeight: 30)
            .bordered(
                radius: Theme.Radius.control,
                fill: hovering ? Theme.muted : Theme.cardBackground
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.control))
            .fixedSize(horizontal: width == nil, vertical: false)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(Self.selectedOption(in: options, for: selection)?.label ?? placeholder)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            optionList
        }
    }

    /// The open dropdown list.
    private var optionList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(options) { option in
                        if option.dividerBefore {
                            Divider().padding(.vertical, 4)
                        }
                        SelectOptionRow(
                            option: option,
                            isSelected: option.value == selection,
                            icon: optionIcon(option)
                        ) {
                            selection = option.value
                            isOpen = false
                        }
                        .id(option.value)
                    }
                }
                .padding(4)
            }
            .frame(minWidth: max(width ?? 0, 160))
            .frame(maxHeight: Self.listMaxHeight)
            .fixedSize(horizontal: true, vertical: true)
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
    }

    /// Optional leading icon for an option.
    @ViewBuilder
    private func optionIcon(_ option: SelectOption<Value>) -> some View {
        if let systemImage = option.systemImage {
            Image(systemName: systemImage)
                .foregroundStyle(option.iconColor ?? .secondary)
                .imageScale(.small)
        }
    }

    /// Finds the option matching `value`, if any.
    static func selectedOption(in options: [SelectOption<Value>], for value: Value) -> SelectOption<Value>? {
        options.first { $0.value == value }
    }
}

/// A single row in the open `SelectMenu` list.
private struct SelectOptionRow<Value: Hashable, Icon: View>: View {
    let option: SelectOption<Value>
    let isSelected: Bool
    let icon: Icon
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.sm) {
                icon
                Text(option.label)
                    .lineLimit(1)
                Spacer(minLength: Theme.Spacing.lg)
                Image(systemName: "checkmark")
                    .font(.caption.weight(.semibold))
                    .opacity(isSelected ? 1 : 0)
            }
            .font(.callout)
            .padding(.horizontal, 8)
            .frame(minHeight: 26)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(hovering ? Theme.mutedStrong : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
