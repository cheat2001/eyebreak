import SwiftUI

struct RemindersSettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            // MARK: - Ambient Reminders
            Section {
                Toggle(isOn: Binding(
                    get: { settings.ambientRemindersEnabled },
                    set: { newValue in
                        settings.ambientRemindersEnabled = newValue
                        if newValue {
                            NotificationManager.shared.scheduleAmbientReminder()
                        } else {
                            NotificationManager.shared.cancelAmbientReminder()
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ambient Reminders")
                        Text("A small nudge to blink or look away")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if settings.ambientRemindersEnabled {
                    Picker("Style", selection: $settings.ambientReminderStyle) {
                        ForEach(AmbientReminderStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)

                    EnhancedSliderCard(
                        title: "Remind Every", value: settings.ambientReminderIntervalMinutes,
                        unit: "min", icon: "clock", color: .orange, range: 1...15
                    ) { settings.ambientReminderIntervalMinutes = Int($0) }

                    EnhancedSliderCard(
                        title: "Duration", value: settings.ambientReminderDurationSeconds,
                        unit: "sec", icon: "timer", color: .orange, range: 3...15
                    ) { settings.ambientReminderDurationSeconds = Int($0) }

                    Toggle("Use My Own Reminder", isOn: $settings.useCustomReminder)

                    if settings.useCustomReminder {
                        CustomIconPickerView(selectedIcon: $settings.customReminderEmoji)
                        TextField("Message", text: $settings.customReminderMessage, prompt: Text("Take a deep breath"))
                    }
                }
            } header: {
                SectionHeaderView(title: "Ambient", icon: "sparkles", color: .orange)
            }

            // MARK: - Water Reminders
            Section {
                Toggle(isOn: Binding(
                    get: { settings.waterReminderEnabled },
                    set: { newValue in
                        settings.waterReminderEnabled = newValue
                        if newValue {
                            NotificationManager.shared.scheduleWaterReminder()
                        } else {
                            NotificationManager.shared.cancelWaterReminder()
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Water Reminders")
                        Text("Stay hydrated through long sessions")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if settings.waterReminderEnabled {
                    Picker("Remind Every", selection: $settings.waterReminderInterval) {
                        Text("30 minutes").tag(TimeInterval(1800))
                        Text("45 minutes").tag(TimeInterval(2700))
                        Text("1 hour").tag(TimeInterval(3600))
                        Text("1.5 hours").tag(TimeInterval(5400))
                        Text("2 hours").tag(TimeInterval(7200))
                    }
                    .onChange(of: settings.waterReminderInterval) { _, _ in
                        if settings.waterReminderEnabled {
                            NotificationManager.shared.scheduleWaterReminder()
                        }
                    }

                    Picker("Show As", selection: $settings.waterReminderStyle) {
                        ForEach(WaterReminderStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }

                    Toggle("Use My Own Reminder", isOn: $settings.useCustomWaterReminder)

                    if settings.useCustomWaterReminder {
                        CustomWaterIconPickerView(selectedIcon: $settings.customWaterReminderIcon)
                        TextField("Message", text: $settings.customWaterReminderMessage, prompt: Text("Time to hydrate"))
                    }
                }
            } header: {
                SectionHeaderView(title: "Water", icon: "drop.fill", color: .blue)
            } footer: {
                if settings.waterReminderEnabled {
                    Text(settings.waterReminderStyle.description)
                }
            }
        }
        .formStyle(.grouped)
    }
}
