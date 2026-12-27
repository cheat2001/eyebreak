import SwiftUI

struct BreakSettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    EnhancedSliderCard(
                        title: "Work Interval", value: settings.workIntervalMinutes,
                        unit: "min", icon: "desktopcomputer", color: .blue, range: 10...60
                    ) { settings.workIntervalMinutes = Int($0) }

                    EnhancedSliderCard(
                        title: "Break Duration", value: settings.breakDurationSeconds,
                        unit: "sec", icon: "eye.slash", color: .green, range: 10...120
                    ) { settings.breakDurationSeconds = Int($0) }

                    EnhancedSliderCard(
                        title: "Pre-Break Warning", value: settings.preBreakWarningSeconds,
                        unit: "sec", icon: "bell.fill", color: .orange, range: 10...60
                    ) { settings.preBreakWarningSeconds = Int($0) }
                }
            } header: {
                SectionHeaderView(title: "Timing", icon: "clock.fill", color: .blue)
            }

            Section {
                Picker("Break Style", selection: $settings.breakStyle) {
                    ForEach(BreakStyle.allCases) { style in
                        HStack {
                            Image(systemName: style.icon)
                            Text(style.rawValue)
                        }
                        .tag(style)
                    }
                }

                Text(settings.breakStyle.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                SectionHeaderView(title: "Break Style", icon: "sparkles.rectangle.stack.fill", color: .purple)
            }

            Section {
                Toggle("Allow Skipping Breaks", isOn: $settings.allowSkippingBreaks)
            } header: {
                SectionHeaderView(title: "During a Break", icon: "display.2", color: .indigo)
            } footer: {
                Text(settings.allowSkippingBreaks
                     ? "Breaks can be skipped or postponed."
                     : "Breaks run to the end.")
            }

            Section {
                VStack(spacing: 12) {
                    EnhancedSliderCard(
                        title: "Exercise Interval", value: settings.exerciseIntervalSeconds,
                        unit: "sec", icon: "arrow.triangle.2.circlepath", color: .cyan, range: 2...10
                    ) { settings.exerciseIntervalSeconds = Int($0) }

                    EnhancedSliderCard(
                        title: "Exercise Duration", value: settings.eyeExerciseDurationSeconds / 60,
                        unit: "min", icon: "figure.walk", color: .teal, range: 1...30
                    ) { settings.eyeExerciseDurationSeconds = Int($0) * 60 }

                    HStack(spacing: 8) {
                        Image(systemName: "info.circle")
                            .foregroundColor(.secondary)
                        Text("Exercise interval controls how long to hold each eye position")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                SectionHeaderView(title: "Eye Exercise", icon: "eye.circle.fill", color: .cyan)
            }

            Section {
                Stepper("Daily Break Goal: \(settings.dailyBreakGoal)", value: $settings.dailyBreakGoal, in: 1...100)
                Text("Set a target for breaks to take each day")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                SectionHeaderView(title: "Goals", icon: "target", color: .green)
            }
        }
        .formStyle(.grouped)
    }
}
