import SwiftUI

/// Textarea plus "Parse & Fill Form" action for creating a profile from a pasted rclone command.
struct PasteCommandView: View {
    @State private var commandText = ""
    @State private var parseResult: RcloneCommandParser.ParseResult?
    var onParsed: (RcloneCommandParser.ParseResult) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            FormField(label: "rclone command", helper: "Paste an rclone command to auto-fill the profile form.") {
                TextEditor(text: $commandText)
                    .font(.system(.callout, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(Theme.Spacing.xs)
                    .frame(minHeight: 80, maxHeight: 120)
                    .bordered(radius: Theme.Radius.control, fill: Theme.muted)
            }

            if let result = parseResult, !result.warnings.isEmpty {
                AlertBox(title: "Some options need attention", message: result.warnings.joined(separator: "\n"))
            }

            HStack {
                Spacer()
                Button("Parse & Fill Form") {
                    let result = RcloneCommandParser.parse(commandText)
                    parseResult = result
                    onParsed(result)
                }
                .buttonStyle(.shadcn(.primary))
                .disabled(commandText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }
}
