import SwiftUI

/// Schedule editor: frequency preset, time/day pickers and a human-readable summary.
struct CronBuilderView: View {
    @Binding var schedule: CronSchedule?

    @State private var selectedPreset: CronPreset = .daily
    @State private var rawExpression = ""
    @State private var hour = 2
    @State private var minute = 0
    @State private var selectedDays: Set<Int> = [1, 2, 3, 4, 5]

    enum CronPreset: String, CaseIterable, Identifiable {
        case every5Min = "Every 5 minutes"
        case every15Min = "Every 15 minutes"
        case every30Min = "Every 30 minutes"
        case hourly = "Hourly"
        case every6Hours = "Every 6 hours"
        case daily = "Daily"
        case weekdays = "Weekdays"
        case custom = "Custom"

        var id: String { rawValue }

        var expression: String? {
            switch self {
            case .every5Min: "*/5 * * * *"
            case .every15Min: "*/15 * * * *"
            case .every30Min: "*/30 * * * *"
            case .hourly: "0 * * * *"
            case .every6Hours: "0 */6 * * *"
            case .daily: nil // uses hour/minute
            case .weekdays: nil // uses hour/minute + days
            case .custom: nil // uses rawExpression
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            FormField(label: "Frequency") {
                SelectMenu(
                    selection: $selectedPreset,
                    options: CronPreset.allCases.map { SelectOption(value: $0, label: $0.rawValue) },
                    width: 220,
                    accessibilityLabel: "Frequency"
                )
            }

            if selectedPreset == .daily || selectedPreset == .weekdays {
                timePicker
            }

            if selectedPreset == .weekdays {
                dayOfWeekPicker
            }

            if selectedPreset == .custom {
                FormField(
                    label: "Cron expression",
                    helper: "Five fields: minute hour day month weekday",
                    error: (!CronParser.validate(rawExpression) && !rawExpression.isEmpty) ? "Invalid cron expression" : nil
                ) {
                    TextField("", text: $rawExpression, prompt: Text("e.g., 0 2 * * *"))
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                }
            }

            // Summary
            let expr = currentExpression
            if CronParser.validate(expr) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(CronParser.humanReadable(expr))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let nextFire = try? CronParser.nextFireDate(for: expr) {
                        Text("Next: \(nextFire.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onChange(of: selectedPreset) { updateSchedule() }
        .onChange(of: hour) { updateSchedule() }
        .onChange(of: minute) { updateSchedule() }
        .onChange(of: selectedDays) { updateSchedule() }
        .onChange(of: rawExpression) { updateSchedule() }
        .onAppear { loadFromSchedule() }
    }

    /// Hour and minute pickers, each with a label above.
    private var timePicker: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            FormField(label: "Hour") {
                SelectMenu(
                    selection: $hour,
                    options: (0..<24).map { SelectOption(value: $0, label: formatHour($0)) },
                    width: 110,
                    accessibilityLabel: "Hour"
                )
            }

            FormField(label: "Minute") {
                SelectMenu(
                    selection: $minute,
                    options: stride(from: 0, to: 60, by: 5).map { SelectOption(value: $0, label: String(format: ":%02d", $0)) },
                    width: 80,
                    accessibilityLabel: "Minute"
                )
            }
        }
    }

    /// Weekday toggle buttons (selected days use the primary style).
    private var dayOfWeekPicker: some View {
        FormField(label: "Days") {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(0..<7, id: \.self) { day in
                    let isOn = selectedDays.contains(day)
                    Button {
                        if isOn {
                            if selectedDays.count > 1 { selectedDays.remove(day) }
                        } else {
                            selectedDays.insert(day)
                        }
                    } label: {
                        Text(shortDayName(day))
                            .frame(minWidth: 22)
                    }
                    .buttonStyle(.shadcn(isOn ? .primary : .outline, size: .sm))
                }
            }
        }
    }

    private var currentExpression: String {
        if let expr = selectedPreset.expression {
            return expr
        }
        switch selectedPreset {
        case .daily: return "\(minute) \(hour) * * *"
        case .weekdays:
            let days = selectedDays.sorted().map(String.init).joined(separator: ",")
            return "\(minute) \(hour) * * \(days)"
        case .custom: return rawExpression
        default: return rawExpression
        }
    }

    private func updateSchedule() {
        let expr = currentExpression
        if CronParser.validate(expr) {
            schedule = CronSchedule(expression: expr, enabled: true)
        } else {
            schedule = nil
        }
    }

    private func loadFromSchedule() {
        guard let schedule = schedule else { return }

        // Try to match to a preset
        let expr = schedule.expression
        switch expr {
        case "*/5 * * * *": selectedPreset = .every5Min
        case "*/15 * * * *": selectedPreset = .every15Min
        case "*/30 * * * *": selectedPreset = .every30Min
        case "0 * * * *": selectedPreset = .hourly
        case "0 */6 * * *": selectedPreset = .every6Hours
        default:
            if let fields = try? CronParser.parseFields(expr) {
                let minuteValues = fields.minute.values
                let hourValues = fields.hour.values
                let domValues = fields.dayOfMonth.values
                let monthValues = fields.month.values
                let dowValues = fields.dayOfWeek.values

                let validMinutes = [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55]
                if domValues == Set(1...31) && monthValues == Set(1...12) {
                    if minuteValues.count == 1 && hourValues.count == 1,
                       validMinutes.contains(minuteValues.first!) {
                        hour = hourValues.first!
                        minute = minuteValues.first!
                        if dowValues == Set(0...6) {
                            selectedPreset = .daily
                        } else {
                            selectedDays = dowValues
                            selectedPreset = .weekdays
                        }
                        return
                    }
                }
            }
            rawExpression = expr
            selectedPreset = .custom
        }
    }

    private func formatHour(_ h: Int) -> String {
        let period = h >= 12 ? "PM" : "AM"
        let display = h == 0 ? 12 : (h > 12 ? h - 12 : h)
        return "\(display) \(period)"
    }

    private func shortDayName(_ day: Int) -> String {
        switch day {
        case 0: "Su"
        case 1: "Mo"
        case 2: "Tu"
        case 3: "We"
        case 4: "Th"
        case 5: "Fr"
        case 6: "Sa"
        default: "?"
        }
    }
}
