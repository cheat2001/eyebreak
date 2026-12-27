import SwiftUI

// MARK: - Section Header View

struct SectionHeaderView: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .textCase(nil)
    }
}

// MARK: - Enhanced Slider Card

struct EnhancedSliderCard: View {
    let title: String
    let value: Int
    let unit: String
    let icon: String
    let color: Color
    let range: ClosedRange<Double>
    let onChange: (Double) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text("\(value) \(unit)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }

            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { newValue in
                        let rounded = newValue.rounded()
                        guard Int(rounded) != value else { return }
                        onChange(rounded)
                    }
                ),
                in: range
            )
            .labelsHidden()
            .accessibilityLabel(title)
            .accessibilityValue("\(value) \(unit)")
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Timer Summary Row

struct TimerSummaryRow: View {
    let icon: String
    let title: String
    let status: String
    let countdown: String?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(countdown == nil ? Color.secondary : Color.accentColor)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(countdown ?? "--:--")
                .font(.system(.body, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(countdown == nil ? .tertiary : .primary)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Day Button

struct DayButton: View {
    let weekday: Int
    let isActive: Bool
    let dayName: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(dayName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(isActive ? .white : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isActive
                              ? LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                              : LinearGradient(colors: [Color(.secondarySystemGroupedBackground)], startPoint: .top, endPoint: .bottom))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isActive ? Color.blue : Color.gray.opacity(0.3), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Smart Schedule View

struct SmartScheduleView: View {
    @EnvironmentObject var settings: AppSettings
    @State private var selectedPreset: SchedulePreset? = nil

    enum SchedulePreset: String, CaseIterable {
        case standard = "Standard (9-5)"
        case flexible = "Flexible (8-6)"
        case earlyBird = "Early Bird (6-2)"
        case nightOwl = "Night Owl (2-10)"
        case fullTime = "24/7"

        var hours: (start: Double, end: Double) {
            switch self {
            case .standard:  return (9.0, 17.0)
            case .flexible:  return (8.0, 18.0)
            case .earlyBird: return (6.0, 14.0)
            case .nightOwl:  return (14.0, 22.0)
            case .fullTime:  return (0.0, 24.0)
            }
        }

        var days: Set<Int> {
            self == .fullTime ? Set(1...7) : [2, 3, 4, 5, 6]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Enable Smart Schedule", isOn: $settings.smartScheduleEnabled)
                .font(.headline)

            if settings.smartScheduleEnabled {
                Divider()

                // Presets
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quick Presets")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(SchedulePreset.allCases, id: \.self) { preset in
                            Button { applyPreset(preset) } label: {
                                HStack {
                                    Image(systemName: preset == selectedPreset ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(preset == selectedPreset ? .blue : .secondary)
                                    Text(preset.rawValue)
                                        .font(.caption)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(preset == selectedPreset ? Color.blue.opacity(0.1) : Color(.secondarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(preset == selectedPreset ? Color.blue : Color.gray.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider()

                // Work hours
                VStack(alignment: .leading, spacing: 8) {
                    Text("Custom Work Hours")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Start").font(.caption).foregroundColor(.secondary)
                            Picker("Start", selection: $settings.workHoursStart) {
                                ForEach(0..<24) { hour in
                                    Text(settings.timeString(from: Double(hour))).tag(Double(hour))
                                }
                            }
                            .labelsHidden()
                            .onChange(of: settings.workHoursStart) { _, _ in selectedPreset = nil }
                        }

                        Image(systemName: "arrow.right").foregroundColor(.secondary)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("End").font(.caption).foregroundColor(.secondary)
                            Picker("End", selection: $settings.workHoursEnd) {
                                ForEach(0..<24) { hour in
                                    Text(settings.timeString(from: Double(hour))).tag(Double(hour))
                                }
                            }
                            .labelsHidden()
                            .onChange(of: settings.workHoursEnd) { _, _ in selectedPreset = nil }
                        }
                    }
                }

                Divider()

                // Active days
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Active Days")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(settings.pauseOnWeekends ? "Weekdays Only" : "All 7 Days") {
                            settings.pauseOnWeekends.toggle()
                            settings.activeDays = settings.pauseOnWeekends ? [2, 3, 4, 5, 6] : Set(1...7)
                            selectedPreset = nil
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }

                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { weekday in
                            DayButton(
                                weekday: weekday,
                                isActive: settings.activeDays.contains(weekday),
                                dayName: settings.dayName(for: weekday)
                            ) { toggleDay(weekday) }
                        }
                    }
                }

                Divider()

                // Status
                HStack {
                    Image(systemName: settings.shouldShowBreaksNow ? "checkmark.circle.fill" : "pause.circle.fill")
                        .foregroundColor(settings.shouldShowBreaksNow ? .green : .orange)
                    Text(settings.shouldShowBreaksNow ? "Breaks Active Now" : "Breaks Paused (Outside Work Hours)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(settings.shouldShowBreaksNow ? .green : .orange)
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill((settings.shouldShowBreaksNow ? Color.green : Color.orange).opacity(0.1))
                )
            }
        }
    }

    private func applyPreset(_ preset: SchedulePreset) {
        selectedPreset = preset
        settings.workHoursStart = preset.hours.start
        settings.workHoursEnd = preset.hours.end
        settings.activeDays = preset.days
        settings.pauseOnWeekends = !preset.days.contains(1) || !preset.days.contains(7)
    }

    private func toggleDay(_ weekday: Int) {
        if settings.activeDays.contains(weekday) {
            settings.activeDays.remove(weekday)
        } else {
            settings.activeDays.insert(weekday)
        }
        selectedPreset = nil
        let hasWeekends = settings.activeDays.contains(1) || settings.activeDays.contains(7)
        settings.pauseOnWeekends = !hasWeekends
    }
}

// MARK: - Custom Icon Picker View

struct CustomIconPickerView: View {
    @Binding var selectedIcon: String

    let iconOptions: [(name: String, symbol: String)] = [
        ("Eye", "eye"), ("Eye Fill", "eye.fill"), ("Sparkle", "sparkles"),
        ("Star", "star.fill"), ("Heart", "heart.fill"), ("Drop", "drop.fill"),
        ("Leaf", "leaf.fill"), ("Moon", "moon.stars.fill"), ("Sun", "sun.max.fill"),
        ("Clock", "clock.fill"), ("Bell", "bell.fill"), ("Hand Raised", "hand.raised.fill"),
        ("Figure Walk", "figure.walk"), ("Lungs", "lungs.fill"),
        ("Headphones", "headphones"), ("Cup", "cup.and.saucer.fill"),
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 50, maximum: 60), spacing: 10)], spacing: 10) {
            ForEach(iconOptions, id: \.symbol) { option in
                Button { selectedIcon = option.symbol } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(selectedIcon == option.symbol
                                  ? LinearGradient(colors: [.purple, .purple.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                  : LinearGradient(colors: [Color(.secondarySystemGroupedBackground)], startPoint: .top, endPoint: .bottom))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(selectedIcon == option.symbol ? Color.purple : Color.gray.opacity(0.3), lineWidth: selectedIcon == option.symbol ? 2 : 1)
                            )
                        Image(systemName: option.symbol)
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(selectedIcon == option.symbol ? .white : .secondary)
                    }
                    .frame(height: 50)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Custom Water Icon Picker View

struct CustomWaterIconPickerView: View {
    @Binding var selectedIcon: String

    let iconOptions: [(name: String, symbol: String)] = [
        ("Drop", "drop.fill"), ("Drop Circle", "drop.circle.fill"),
        ("Drop Triangle", "drop.triangle.fill"), ("Cup", "cup.and.saucer.fill"),
        ("Mug", "mug.fill"), ("Sparkles", "sparkles"),
        ("Leaf", "leaf.fill"), ("Heart", "heart.fill"),
        ("Sun", "sun.max.fill"), ("Moon", "moon.stars.fill"),
        ("Clock", "clock.fill"), ("Bell", "bell.fill"),
        ("Hand Raised", "hand.raised.fill"),
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 50, maximum: 60), spacing: 10)], spacing: 10) {
            ForEach(iconOptions, id: \.symbol) { option in
                Button { selectedIcon = option.symbol } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(selectedIcon == option.symbol
                                  ? LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                                  : LinearGradient(colors: [Color(.secondarySystemGroupedBackground)], startPoint: .top, endPoint: .bottom))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(selectedIcon == option.symbol ? Color.blue : Color.gray.opacity(0.3), lineWidth: selectedIcon == option.symbol ? 2 : 1)
                            )
                        Image(systemName: option.symbol)
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(selectedIcon == option.symbol ? .white : .secondary)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .frame(height: 50)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
