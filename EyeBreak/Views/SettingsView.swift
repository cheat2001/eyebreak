//
//  SettingsView.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var timerManager: BreakTimerManager
    @EnvironmentObject var settings: AppSettings
    @Environment(\.openWindow) var openWindow

    /// Remembered between launches, so Settings reopens where it was left.
    @AppStorage("settingsSelectedTab") private var selectedTab: Tab = .general

    enum Tab: String, CaseIterable {
        case general = "General"
        case breaks = "Breaks"
        case reminders = "Reminders"
        case appearance = "Appearance"
        case statistics = "Statistics"
        case about = "About"

        var icon: String {
            switch self {
            case .general: return "gearshape.fill"
            case .breaks: return "timer"
            case .reminders: return "bell.badge.fill"
            case .appearance: return "paintpalette.fill"
            case .statistics: return "chart.bar.fill"
            case .about: return "info.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .general: return .gray
            case .breaks: return .blue
            case .reminders: return .orange
            case .appearance: return .pink
            case .statistics: return .green
            case .about: return .purple
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(Tab.allCases, id: \.self, selection: $selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .navigationSplitViewColumnWidth(170)
            .listStyle(.sidebar)
        } detail: {
            VStack(spacing: 0) {
                // Large Countdown Timer Display at the top
                TimerStatusBanner()
                    .environmentObject(timerManager)
                    .environmentObject(settings)

                Divider()

                // Main content with smooth transition
                Group {
                    switch selectedTab {
                    case .general:
                        GeneralSettingsView()
                    case .breaks:
                        BreakSettingsView()
                    case .reminders:
                        RemindersSettingsView()
                    case .appearance:
                        AppearanceSettingsView()
                    case .statistics:
                        StatsView()
                    case .about:
                        AboutView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity.combined(with: .move(edge: .trailing)))
                .animation(.easeInOut(duration: 0.2), value: selectedTab)
                .id(selectedTab) // Force view recreation for animation
            }
        }
        .navigationTitle("EyeBreak Settings")
    }
}

// MARK: - Unified Countdown Display Component

/// The three timers at a glance, as ordinary rows of the General form.
struct UnifiedCountdownCard: View {
    @EnvironmentObject var timerManager: BreakTimerManager
    @EnvironmentObject var settings: AppSettings
    @ObservedObject var ambientManager = AmbientReminderManager.shared
    @ObservedObject var waterManager = WaterReminderManager.shared

    var body: some View {
        Group {
            TimerSummaryRow(
                icon: "eye",
                title: "Eye Break",
                status: eyeBreakStatus,
                countdown: timerManager.state.isActive ? eyeBreakCountdown : nil
            )
            TimerSummaryRow(
                icon: "sparkles",
                title: "Ambient Reminder",
                status: reminderStatus(isEnabled: ambientManager.isEnabled, isLocked: ambientManager.isPausedDueToScreenLock),
                countdown: ambientManager.isEnabled ? formatTime(ambientManager.secondsUntilNextReminder) : nil
            )
            TimerSummaryRow(
                icon: "drop",
                title: "Water Reminder",
                status: reminderStatus(isEnabled: waterManager.isEnabled, isLocked: waterManager.isPausedDueToScreenLock),
                countdown: waterManager.isEnabled ? formatTime(waterManager.secondsUntilNextReminder) : nil
            )
        }
    }

    private var eyeBreakStatus: String {
        switch timerManager.state {
        case .idle:
            return "Off"
        case .working:
            return "Counting down to your next break"
        case .preBreak:
            return "Break starting soon"
        case .breaking:
            return "On a break"
        case .paused:
            return timerManager.primaryPauseReason?.displayText ?? "Paused"
        }
    }

    private var eyeBreakCountdown: String {
        switch timerManager.state {
        case .working(let seconds), .preBreak(let seconds), .breaking(let seconds):
            return formatTime(seconds)
        case .idle, .paused:
            return "--:--"
        }
    }

    private func reminderStatus(isEnabled: Bool, isLocked: Bool) -> String {
        if !isEnabled {
            return "Off"
        } else if isLocked {
            return "Paused - screen locked"
        } else if settings.smartScheduleEnabled && !settings.shouldShowBreaksNow {
            return "Paused - outside work hours"
        } else {
            return "On"
        }
    }

    private func formatTime(_ totalSeconds: Int) -> String {
        String(format: "%d:%02d", totalSeconds / 60, totalSeconds % 60)
    }
}

/// One timer: what it is, what it is doing, and how long is left.
struct TimerSummaryRow: View {
    let icon: String
    let title: String
    let status: String
    /// Time remaining, or nil when the timer is not running.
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

// MARK: - General Settings


struct GeneralSettingsView: View {
    @EnvironmentObject var settings: AppSettings
    
    var body: some View {
        Form {
            Section {
                UnifiedCountdownCard()
            } header: {
                SectionHeaderView(title: "Timers", icon: "timer", color: .blue)
            }
            
            Section {
                Toggle("Launch at Login", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { newValue in
                        settings.launchAtLogin = newValue
                        LaunchAtLoginManager.shared.setEnabled(newValue)
                    }
                ))
                .help("Automatically start EyeBreak when you log in to your Mac")
                
                Toggle("Auto-Start Timer", isOn: $settings.autoStartTimer)
                    .help("Automatically start the break timer when the app launches")
                
                Toggle("Enable Sound Effects", isOn: $settings.soundEnabled)

                Toggle("Show Countdown in Menu Bar", isOn: $settings.showMenuBarCountdown)
                    .help("Show the time until the next break beside the menu bar icon")

                Toggle("Global Keyboard Shortcuts", isOn: $settings.globalShortcutsEnabled)
                    .help("Turn off if combinations like \u{2318}\u{21E7}S or \u{2318}\u{21E7}W clash with shortcuts in your other apps")
            } header: {
                SectionHeaderView(title: "General", icon: "gearshape.fill", color: .gray)
            }

            Section {
                Toggle("Pause When I'm Away", isOn: $settings.idleDetectionEnabled)
                    .help("Pause the timer after a period without keyboard or mouse activity")

                if settings.idleDetectionEnabled {
                    Picker("Away After", selection: $settings.idleThresholdMinutes) {
                        Text("3 minutes").tag(3)
                        Text("5 minutes").tag(5)
                        Text("10 minutes").tag(10)
                        Text("15 minutes").tag(15)
                    }
                }

                Toggle("Count Locked-Screen Time as a Break", isOn: $settings.countAwayAsBreak)
                    .help("If your screen was locked or asleep for at least a break's length, the timer starts fresh when you return instead of interrupting you straight away")

                Toggle("Pause During Meetings", isOn: $settings.pauseDuringMeetings)
                    .onChange(of: settings.pauseDuringMeetings) { _, _ in
                        BreakTimerManager.shared.syncMeetingDetection()
                    }

                if settings.pauseDuringMeetings {
                    Picker("When to Pause", selection: $settings.meetingPauseMode) {
                        ForEach(MeetingPauseMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }

                    Text(settings.meetingPauseMode.explanation)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                SectionHeaderView(title: "Smart Pause", icon: "pause.circle.fill", color: .orange)
            } footer: {
                Text("EyeBreak also pauses by itself while your Mac is asleep or the screen is locked. To pause by hand, use Pause For in the menu bar.")
            }

            Section {
                Picker("Session Type", selection: $settings.sessionType) {
                    ForEach(SessionType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .onChange(of: settings.sessionType) { _, _ in
                    // Session type change will automatically update intervals
                }
            } header: {
                SectionHeaderView(title: "Session Type", icon: "clock.badge.checkmark", color: .blue)
            } footer: {
                Text(sessionTypeDescription)
            }

            Section {
                SmartScheduleView()
            } header: {
                SectionHeaderView(title: "Smart Schedule", icon: "calendar.badge.clock", color: .purple)
            } footer: {
                Text("Automatically pause breaks outside your work hours")
            }

            Section {
                Button(action: {
                    settings.resetToDefaults()
                }) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Reset to Defaults")
                    }
                    .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            } header: {
                SectionHeaderView(title: "Reset", icon: "arrow.triangle.2.circlepath", color: .red)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var sessionTypeDescription: String {
        switch settings.sessionType {
        case .standard:
            return "20-20-20 rule: Every 20 minutes, look 20 feet away for 20 seconds"
        case .pomodoro:
            return "Pomodoro technique: 25 minutes of work, 5 minutes break"
        case .custom:
            return "Customize your own work and break intervals"
        }
    }
}

// MARK: - Break Settings

struct BreakSettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            // MARK: - Timing Section
            Section {
                VStack(spacing: 12) {
                    EnhancedSliderCard(
                        title: "Work Interval",
                        value: settings.workIntervalMinutes,
                        unit: "min",
                        icon: "desktopcomputer",
                        color: .blue,
                        range: 10...60
                    ) { newValue in
                        settings.workIntervalMinutes = Int(newValue)
                    }

                    EnhancedSliderCard(
                        title: "Break Duration",
                        value: settings.breakDurationSeconds,
                        unit: "sec",
                        icon: "eye.slash",
                        color: .green,
                        range: 10...120
                    ) { newValue in
                        settings.breakDurationSeconds = Int(newValue)
                    }

                    EnhancedSliderCard(
                        title: "Pre-Break Warning",
                        value: settings.preBreakWarningSeconds,
                        unit: "sec",
                        icon: "bell.fill",
                        color: .orange,
                        range: 10...60
                    ) { newValue in
                        settings.preBreakWarningSeconds = Int(newValue)
                    }
                }
            } header: {
                SectionHeaderView(title: "Timing", icon: "clock.fill", color: .blue)
            }

            // MARK: - Break Style Section
            Section {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(BreakStyle.allCases) { style in
                        BreakStyleOptionCard(
                            style: style,
                            isSelected: settings.breakStyle == style
                        ) {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                settings.breakStyle = style
                            }
                        }
                    }
                }
                .padding(.vertical, 6)

                LabeledContent {
                    Button("Preview", action: previewBreakStyle)
                        .help("Show this break style for five seconds")
                } label: {
                    Text(settings.breakStyle.rawValue)
                    Text(settings.breakStyle.description)
                }
            } header: {
                SectionHeaderView(title: "Break Style", icon: "sparkles.rectangle.stack.fill", color: .purple)
            }

            // MARK: - Behaviour Section
            Section {
                if settings.breakStyle != .notificationOnly {
                    Picker("Cover", selection: $settings.overlayDisplayMode) {
                        ForEach(OverlayDisplayMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                }

                Toggle("Heads-Up Before a Break", isOn: $settings.preBreakHeadsUpEnabled)
                    .help("Show a small countdown under the menu bar for the last seconds before a break, with Start Now and Postpone")

                Toggle("Allow Skipping Breaks", isOn: $settings.allowSkippingBreaks)
                    .help("When off, a break cannot be skipped or postponed. Pressing Esc three times still ends it in an emergency.")
            } header: {
                SectionHeaderView(title: "During a Break", icon: "display.2", color: .indigo)
            } footer: {
                Text(settings.allowSkippingBreaks
                     ? "Breaks can be skipped with Esc or a click, or postponed for a few minutes."
                     : "Breaks run to the end. Pressing Esc three times still ends one in an emergency.")
            }

            // MARK: - Eye Exercise Section
            Section {
                VStack(spacing: 12) {
                    EnhancedSliderCard(
                        title: "Exercise Interval",
                        value: settings.exerciseIntervalSeconds,
                        unit: "sec",
                        icon: "arrow.triangle.2.circlepath",
                        color: .cyan,
                        range: 2...10
                    ) { newValue in
                        settings.exerciseIntervalSeconds = Int(newValue)
                    }

                    EnhancedSliderCard(
                        title: "Exercise Duration",
                        value: settings.eyeExerciseDurationSeconds / 60,
                        unit: "min",
                        icon: "figure.walk",
                        color: .teal,
                        range: 1...30
                    ) { newValue in
                        settings.eyeExerciseDurationSeconds = Int(newValue) * 60
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "info.circle")
                            .foregroundColor(.secondary)
                        Text("Exercise interval controls how long to hold each eye position")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 4)
                }
            } header: {
                SectionHeaderView(title: "Eye Exercise", icon: "eye.circle.fill", color: .cyan)
            }

            Section {
                Stepper(
                    "Daily Break Goal: \(settings.dailyBreakGoal)",
                    value: $settings.dailyBreakGoal,
                    in: 1...100
                )
                
                Text("Set a target for breaks to take each day")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                SectionHeaderView(title: "Goals", icon: "target", color: .green)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    // MARK: - Preview Function
    
    private func previewBreakStyle() {
        switch settings.breakStyle {
        case .blurScreen:
            // Show 5-second preview of blur with proper cleanup
            ScreenBlurManager.shared.showBreakOverlay(
                duration: 5,
                style: .blur,
                onSkip: {
                // When user clicks skip, hide the overlay
                ScreenBlurManager.shared.hideOverlay()
            })
            
            // Auto-hide after 5 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                ScreenBlurManager.shared.hideOverlay()
            }
            
        case .notificationOnly:
            // Show 5-second preview of floating window
            let window = FloatingBreakWindow()
            window.show(
                duration: 5,
                onSkip: { 
                    window.hide()
                },
                onComplete: { 
                    window.hide()
                }
            )
            
        case .eyeExercise:
            // Show 5-second preview of exercise with proper cleanup
            ScreenBlurManager.shared.showBreakOverlay(
                duration: 5,
                style: .exercise,
                onSkip: {
                // When user clicks skip, hide the overlay
                ScreenBlurManager.shared.hideOverlay()
            })
            
            // Auto-hide after 5 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                ScreenBlurManager.shared.hideOverlay()
            }
        }
    }
}

// MARK: - Reminders Settings

/// Ambient and water reminders: the gentle nudges that run alongside breaks.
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
                            AmbientReminderManager.shared.startAmbientReminders()
                        } else {
                            AmbientReminderManager.shared.stopAmbientReminders()
                        }
                    }
                )) {
                    Text("Ambient Reminders")
                    Text("A small nudge to blink or look away, without stopping your work")
                }

                if settings.ambientRemindersEnabled {
                    Picker("Style", selection: $settings.ambientReminderStyle) {
                        ForEach(AmbientReminderStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    .help(settings.ambientReminderStyle.explanation)

                    EnhancedSliderCard(
                        title: "Remind Every",
                        value: settings.ambientReminderIntervalMinutes,
                        unit: "min",
                        icon: "clock",
                        color: .orange,
                        range: 1...15
                    ) { newValue in
                        settings.ambientReminderIntervalMinutes = Int(newValue)
                    }

                    EnhancedSliderCard(
                        title: "Stay on Screen",
                        value: settings.ambientReminderDurationSeconds,
                        unit: "sec",
                        icon: "timer",
                        color: .orange,
                        range: 3...15
                    ) { newValue in
                        settings.ambientReminderDurationSeconds = Int(newValue)
                    }

                    Toggle("Use My Own Reminder", isOn: $settings.useCustomReminder)

                    if settings.useCustomReminder {
                        LabeledContent("Icon") {
                            CustomIconPickerView(selectedIcon: $settings.customReminderEmoji)
                        }

                        TextField("Message", text: $settings.customReminderMessage, prompt: Text("Take a deep breath"))
                    }

                    Button("Show a Reminder Now") {
                        AmbientReminderManager.shared.showAmbientReminder()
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
                            WaterReminderManager.shared.startWaterReminders()
                        } else {
                            WaterReminderManager.shared.stopWaterReminders()
                        }
                    }
                )) {
                    Text("Water Reminders")
                    Text("Stay hydrated through long sessions")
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
                        // Restart so the new interval applies from now.
                        if settings.waterReminderEnabled {
                            WaterReminderManager.shared.stopWaterReminders()
                            WaterReminderManager.shared.startWaterReminders()
                        }
                    }

                    Picker("Show As", selection: $settings.waterReminderStyle) {
                        ForEach(WaterReminderStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }

                    Toggle("Use My Own Reminder", isOn: $settings.useCustomWaterReminder)

                    if settings.useCustomWaterReminder {
                        LabeledContent("Icon") {
                            CustomWaterIconPickerView(selectedIcon: $settings.customWaterReminderIcon)
                        }

                        TextField("Message", text: $settings.customWaterReminderMessage, prompt: Text("Time to hydrate"))
                    }

                    Button("Show a Water Reminder Now") {
                        WaterReminderManager.shared.showWaterReminderNow()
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
        .padding()
    }
}

// MARK: - Appearance Settings

/// Colour themes for reminders and the break overlay.
struct AppearanceSettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            // MARK: - Light / Dark
            Section {
                Picker("Appearance", selection: $settings.appAppearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.title).tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                SectionHeaderView(title: "Windows", icon: "circle.lefthalf.filled", color: .gray)
            }

            // MARK: - One theme for everything
            Section {
                ThemeGallery(selection: settings.sharedThemeChoice, includesCustom: false) { choice in
                    for surface in ThemeSurface.allCases {
                        settings.setThemeChoice(choice, for: surface)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                SectionHeaderView(title: "Theme", icon: "paintpalette", color: .pink)
            } footer: {
                Text("Applies to the break screen and to ambient and water reminders. To give one of them its own look, or pick your own colours, use the sections below.")
            }

            // MARK: - Per-surface
            ForEach(ThemeSurface.allCases) { surface in
                Section {
                    SurfaceThemeEditor(surface: surface)
                } header: {
                    SectionHeaderView(title: surface.title, icon: "square.on.square", color: .blue)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

/// Theme choice, preview and (for custom colours) the editor for one surface.
struct SurfaceThemeEditor: View {
    let surface: ThemeSurface
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        let choice = settings.themeChoice(for: surface)

        ThemeGallery(selection: choice, includesCustom: true) { newChoice in
            settings.setThemeChoice(newChoice, for: surface)
        }
        .padding(.vertical, 4)

        ThemePreviewCard(theme: settings.theme(for: surface))

        if choice == .custom {
            CustomThemeEditor(
                theme: Binding(
                    get: { settings.theme(for: surface) },
                    set: { settings.setCustomTheme($0, for: surface) }
                ),
                onThemeChange: { settings.objectWillChange.send() }
            )
        }
    }
}

/// A grid of theme swatches: the standard look, random colours, the built-in
/// themes and, optionally, the user's own colours.
struct ThemeGallery: View {
    /// nil when nothing should be shown as selected (surfaces differ).
    let selection: ThemeChoice?
    let includesCustom: Bool
    let onSelect: (ThemeChoice) -> Void

    private let columns = [GridItem(.adaptive(minimum: 76, maximum: 110), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            swatch(.standard, name: "Standard") {
                ColorTheme.defaultTheme.backgroundGradient()
            }

            swatch(.random, name: "Random") {
                ZStack {
                    AngularGradient(
                        colors: [.blue, .purple, .pink, .orange, .green, .blue],
                        center: .center
                    )
                    .opacity(0.75)

                    Image(systemName: "shuffle")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }

            ForEach(BuiltInTheme.all) { builtIn in
                swatch(.builtIn(builtIn.id), name: builtIn.name) {
                    ZStack(alignment: .bottomTrailing) {
                        builtIn.theme.backgroundGradient()

                        Circle()
                            .fill(builtIn.theme.accentColor)
                            .frame(width: 10, height: 10)
                            .padding(6)
                    }
                }
            }

            if includesCustom {
                swatch(.custom, name: "Custom") {
                    ZStack {
                        Color.primary.opacity(0.08)

                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func swatch<Fill: View>(_ choice: ThemeChoice, name: String, @ViewBuilder fill: () -> Fill) -> some View {
        let isSelected = selection == choice

        return Button {
            onSelect(choice)
        } label: {
            VStack(spacing: 5) {
                fill()
                    .frame(height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                    )
                    .padding(3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                    )

                Text(name)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name) theme")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - About View

struct AboutView: View {
    @EnvironmentObject var settings: AppSettings
    @StateObject private var updateChecker = UpdateChecker.shared
    @StateObject private var accessibility = AccessibilityPermission.shared

    /// The running app's version, read from the bundle so it can't drift.
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }

    private var lastCheckedText: String {
        guard let date = updateChecker.lastUpdateCheckDate else {
            return "Not checked yet"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "Last checked \(formatter.localizedString(for: date, relativeTo: Date()))"
    }

    private static let shortcuts: [(action: String, keys: String)] = [
        ("Take a Break Now", "\u{21E7}\u{2318}B"),
        ("Start Timer", "\u{21E7}\u{2318}S"),
        ("Stop Timer", "\u{21E7}\u{2318}X"),
        ("Show a Reminder", "\u{21E7}\u{2318}R"),
        ("Show a Water Reminder", "\u{21E7}\u{2318}W"),
        ("Open Settings", "\u{21E7}\u{2318}O")
    ]

    var body: some View {
        Form {
            // MARK: - Identity
            Section {
                VStack(spacing: 6) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 84, height: 84)
                        .accessibilityHidden(true)

                    Text("EyeBreak")
                        .font(.system(size: 22, weight: .semibold))

                    Text("Version \(appVersion)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    Text("Regular breaks for healthier eyes, built on the 20-20-20 rule:\nevery 20 minutes, look 20 feet away for 20 seconds.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .listRowBackground(Color.clear)

            // MARK: - Updates
            Section {
                LabeledContent {
                    Button("Check for Updates...") {
                        updateChecker.checkForUpdates()
                    }
                    .disabled(!updateChecker.canCheckForUpdates)
                } label: {
                    Text("Software Update")
                    Text(lastCheckedText)
                }

                Toggle("Check Automatically", isOn: $updateChecker.automaticallyChecksForUpdates)
            } header: {
                SectionHeaderView(title: "Updates", icon: "arrow.down.circle", color: .blue)
            } footer: {
                Text("Updates install with one click and are signature-verified before they are installed.")
            }

            // MARK: - Keyboard Shortcuts
            Section {
                if !settings.globalShortcutsEnabled {
                    LabeledContent("Status", value: "Turned off in General")
                } else if !accessibility.isTrusted {
                    LabeledContent {
                        Button("Open Accessibility Settings") {
                            accessibility.openAccessibilitySettings()
                        }
                    } label: {
                        Label("Needs Permission", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text("macOS resets this whenever EyeBreak updates. Timers and breaks are unaffected.")
                    }
                }

                ForEach(Self.shortcuts, id: \.action) { shortcut in
                    LabeledContent(shortcut.action) {
                        Text(shortcut.keys)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                SectionHeaderView(title: "Keyboard Shortcuts", icon: "keyboard", color: .blue)
            } footer: {
                Text("These work from any app.")
            }

            // MARK: - Links
            Section {
                AboutLinkRow(title: "Website", detail: "eyebreak2.web.app", url: "https://eyebreak2.web.app")
                AboutLinkRow(title: "Release Notes", detail: "What's new in each version", url: "https://github.com/cheat2001/eyebreak/releases")
                AboutLinkRow(title: "Source Code", detail: "github.com/cheat2001/eyebreak", url: "https://github.com/cheat2001/eyebreak")
                AboutLinkRow(title: "Report an Issue", detail: "Bugs and feature requests", url: "https://github.com/cheat2001/eyebreak/issues")
            } footer: {
                Text("Free and open source under the MIT License. Your settings and statistics never leave this Mac.")
                    .frame(maxWidth: .infinity, alignment: .center)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

/// A row that opens a web page, in the style of System Settings' link rows.
struct AboutLinkRow: View {
    let title: String
    let detail: String
    let url: String

    var body: some View {
        if let destination = URL(string: url) {
            Link(destination: destination) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .foregroundStyle(.primary)
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Timer Status Banner

struct TimerStatusBanner: View {
    @EnvironmentObject var timerManager: BreakTimerManager
    @EnvironmentObject var settings: AppSettings
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                // Status glyph
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.16))
                        .frame(width: 40, height: 40)

                    Image(systemName: statusIcon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(statusColor)
                }
                .animation(.easeInOut(duration: 0.2), value: statusIcon)

                // What the timer is doing, then the number that matters
                VStack(alignment: .leading, spacing: 2) {
                    Text(statusText)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.6)
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    Text(detailText)
                        .font(.system(size: showsCountdown ? 24 : 15, weight: showsCountdown ? .semibold : .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .contentTransition(.numericText())
                        .animation(.default, value: detailText)
                }

                Spacer(minLength: 12)

                controlButtons
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            // Progress through the current work interval or break. Always
            // present, so the layout does not jump between states.
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.primary.opacity(0.06))

                    Rectangle()
                        .fill(statusColor)
                        .frame(width: geometry.size.width * progress)
                        .animation(.linear(duration: 1), value: progress)
                }
            }
            .frame(height: 3)
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var statusIcon: String {
        switch timerManager.state {
        case .idle: return "eye"
        case .working: return "eye.fill"
        case .preBreak: return "bell.fill"
        case .breaking: return "eye.slash.fill"
        case .paused: return timerManager.primaryPauseReason?.icon ?? "pause.fill"
        }
    }

    private var statusColor: Color {
        switch timerManager.state {
        case .idle:
            return .gray
        case .working:
            return .accentColor
        case .preBreak:
            return .orange
        case .breaking:
            return .green
        case .paused:
            return .yellow
        }
    }

    private var statusText: String {
        switch timerManager.state {
        case .idle:
            return "Timer off"
        case .working:
            return "Next break in"
        case .preBreak:
            return "Break starting in"
        case .breaking:
            return "On a break"
        case .paused:
            return "Paused"
        }
    }

    /// True when the second line is a running countdown rather than a sentence.
    private var showsCountdown: Bool {
        timerManager.state.isActive
    }

    private var detailText: String {
        switch timerManager.state {
        case .idle:
            return "Start whenever you're ready"
        case .working(let seconds), .preBreak(let seconds), .breaking(let seconds):
            return String(format: "%d:%02d", seconds / 60, seconds % 60)
        case .paused:
            return pausedDetail
        }
    }

    /// How far through the current phase the timer is, 0...1.
    private var progress: Double {
        switch timerManager.state {
        case .working(let seconds), .preBreak(let seconds):
            let total = Double(max(1, settings.workIntervalSeconds))
            return min(1, max(0, 1 - Double(seconds) / total))
        case .breaking(let seconds):
            let total = Double(max(1, settings.breakDurationSeconds))
            return min(1, max(0, 1 - Double(seconds) / total))
        case .idle, .paused:
            return 0
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 12) {
            switch timerManager.state {
            case .idle:
                Button {
                    timerManager.start()
                } label: {
                    Label("Start", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut("s", modifiers: [.command, .shift])
                
            case .working, .preBreak:
                Button {
                    timerManager.takeBreakNow()
                } label: {
                    Label("Break Now", systemImage: "eye.slash.fill")
                }
                .buttonStyle(.bordered)
                .keyboardShortcut("b", modifiers: [.command, .shift])
                .fixedSize()

                // Pausing and stopping share one menu so the banner stays
                // readable at the window's minimum width.
                Menu {
                    ForEach(PauseDuration.allCases) { duration in
                        Button(duration.title) {
                            timerManager.pause(for: duration)
                        }
                    }

                    Divider()

                    Button("Stop Timer") {
                        timerManager.stop()
                    }
                    .keyboardShortcut("x", modifiers: [.command, .shift])
                } label: {
                    Label("Pause", systemImage: "pause.fill")
                }
                .menuStyle(.borderedButton)
                .fixedSize()
                
            case .breaking:
                Button {
                    timerManager.skipBreak()
                } label: {
                    Label("Skip Break", systemImage: "forward.fill")
                }
                .buttonStyle(.bordered)
                
            case .paused:
                Button {
                    timerManager.resume()
                } label: {
                    Label("Resume", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    timerManager.stop()
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    /// Why the timer is paused, and for how long if that is known.
    private var pausedDetail: String {
        if let until = timerManager.pausedUntil, timerManager.primaryPauseReason == .manual {
            return "Until \(until.formatted(date: .omitted, time: .shortened))"
        }
        switch timerManager.primaryPauseReason {
        case .some(.manual), .none:
            return "Resume whenever you're ready"
        case .some(let reason):
            return reason.detail.prefix(1).uppercased() + reason.detail.dropFirst()
        }
    }
    
    private func formatTime(_ totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Section Header View

/// Section title in the standard quiet style. `icon` and `color` are accepted
/// for source compatibility but no longer drawn: a different colour on every
/// heading made nothing stand out.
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

// MARK: - Settings Section Card

struct SettingsSectionCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.2), color.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 32, height: 32)

                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [color, color.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }

                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
            }

            // Content
            content
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(NSColor.controlBackgroundColor))
                .shadow(color: .black.opacity(0.05), radius: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(color.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Break Style Option Card

/// One break style, shown as a miniature of what it puts on screen.
struct BreakStyleOptionCard: View {
    let style: BreakStyle
    let isSelected: Bool
    let onSelect: () -> Void

    // The thumbnails are drawn in the break screen's own theme, so the picker
    // previews the colours the user will actually see.
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 7) {
                BreakStyleThumbnail(style: style, theme: settings.theme(for: .breakOverlay))
                    .padding(3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2.5)
                    )

                Text(style.rawValue)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(style.description)
        .accessibilityLabel(style.rawValue)
        .accessibilityHint(style.description)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A tiny picture of a display during a break in the given style.
struct BreakStyleThumbnail: View {
    let style: BreakStyle
    let theme: ColorTheme

    var body: some View {
        ZStack {
            // The desktop underneath
            Color.primary.opacity(0.07)

            switch style {
            case .blurScreen:
                // The whole display is covered; a countdown sits in the middle.
                theme.backgroundGradient()

                VStack(spacing: 6) {
                    Capsule()
                        .fill(Color.white.opacity(0.85))
                        .frame(width: 40, height: 5)

                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 20, height: 20)
                }

            case .notificationOnly:
                // Work stays visible; a small window appears in the corner.
                VStack(alignment: .leading, spacing: 5) {
                    Capsule().fill(Color.primary.opacity(0.16)).frame(width: 50, height: 4)
                    Capsule().fill(Color.primary.opacity(0.11)).frame(width: 34, height: 4)
                    Capsule().fill(Color.primary.opacity(0.11)).frame(width: 42, height: 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(10)

                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.backgroundColor)
                    .frame(width: 38, height: 30)
                    .overlay(
                        Circle()
                            .trim(from: 0, to: 0.7)
                            .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 13, height: 13)
                    )
                    .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(8)

            case .eyeExercise:
                // A dot to follow around a guide circle.
                theme.backgroundGradient()

                Circle()
                    .stroke(Color.white.opacity(0.4), lineWidth: 1)
                    .frame(width: 44, height: 44)
                Rectangle()
                    .fill(Color.white.opacity(0.25))
                    .frame(width: 44, height: 1)
                Rectangle()
                    .fill(Color.white.opacity(0.25))
                    .frame(width: 1, height: 44)
                Circle()
                    .fill(Color.white)
                    .frame(width: 9, height: 9)
                    .offset(x: 13, y: -9)
            }
        }
        .frame(height: 78)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        )
        .accessibilityHidden(true)
    }
}

// MARK: - Enhanced Slider Card Component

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

            // Continuous, rounded to whole units: no row of tick marks, and it
            // spans the row instead of sharing it with a label.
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

// MARK: - Custom Icon Picker View

struct CustomIconPickerView: View {
    @Binding var selectedIcon: String
    
    // Curated professional SF Symbols for eye care reminders
    let iconOptions: [(name: String, symbol: String)] = [
        ("Eye", "eye"),
        ("Eye Fill", "eye.fill"),
        ("Sparkle", "sparkles"),
        ("Star", "star.fill"),
        ("Heart", "heart.fill"),
        ("Drop", "drop.fill"),
        ("Leaf", "leaf.fill"),
        ("Moon", "moon.stars.fill"),
        ("Sun", "sun.max.fill"),
        ("Clock", "clock.fill"),
        ("Bell", "bell.fill"),
        ("Hand Raised", "hand.raised.fill"),
        ("Figure Walk", "figure.walk"),
        ("Lungs", "lungs.fill"),
        ("Headphones", "headphones"),
        ("Cup", "cup.and.saucer.fill")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 60, maximum: 70), spacing: 12)
            ], spacing: 12) {
                ForEach(iconOptions, id: \.symbol) { option in
                    IconOptionButton(
                        symbol: option.symbol,
                        isSelected: selectedIcon == option.symbol,
                        onSelect: {
                            selectedIcon = option.symbol
                        }
                    )
                }
            }
            
            if selectedIcon.isEmpty {
                Text("Select an icon for your custom reminder")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
        }
    }
}

// MARK: - Icon Option Button

struct IconOptionButton: View {
    let symbol: String
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? 
                          LinearGradient(colors: [.purple, .purple.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing) :
                          LinearGradient(colors: [Color(NSColor.controlBackgroundColor)], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.purple : Color.gray.opacity(0.3), lineWidth: isSelected ? 2 : 1)
                    )
                    .shadow(color: isSelected ? Color.purple.opacity(0.3) : Color.clear, radius: 8, x: 0, y: 2)
                
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(isSelected ? .white : .secondary)
            }
            .frame(height: 60)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Custom Water Icon Picker View

struct CustomWaterIconPickerView: View {
    @Binding var selectedIcon: String
    
    // Curated water-related SF Symbols
    let iconOptions: [(name: String, symbol: String)] = [
        ("Drop", "drop.fill"),
        ("Water Bottle", "waterbottle.fill"),
        ("Drop Circle", "drop.circle.fill"),
        ("Drop Triangle", "drop.triangle.fill"),
        ("Cup", "cup.and.saucer.fill"),
        ("Mug", "mug.fill"),
        ("Figure Water", "figure.water.fitness"),
        ("Sparkles", "sparkles"),
        ("Leaf", "leaf.fill"),
        ("Heart", "heart.fill"),
        ("Hands", "hands.and.sparkles.fill"),
        ("Sun", "sun.max.fill"),
        ("Moon", "moon.stars.fill"),
        ("Clock", "clock.fill"),
        ("Bell", "bell.fill"),
        ("Hand Raised", "hand.raised.fill")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 60, maximum: 70), spacing: 12)
            ], spacing: 12) {
                ForEach(iconOptions, id: \.symbol) { option in
                    WaterIconOptionButton(
                        symbol: option.symbol,
                        isSelected: selectedIcon == option.symbol,
                        onSelect: {
                            selectedIcon = option.symbol
                        }
                    )
                }
            }
            
            if selectedIcon.isEmpty {
                Text("Select an icon for your water reminder")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
        }
    }
}

// MARK: - Water Icon Option Button

struct WaterIconOptionButton: View {
    let symbol: String
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? 
                          LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing) :
                          LinearGradient(colors: [Color(NSColor.controlBackgroundColor)], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: isSelected ? 2 : 1)
                    )
                    .shadow(color: isSelected ? Color.blue.opacity(0.3) : Color.clear, radius: 8, x: 0, y: 2)
                
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(isSelected ? .white : .secondary)
                    .symbolRenderingMode(.hierarchical)
            }
            .frame(width: 60, height: 60)
        }
        .buttonStyle(.plain)
        .help(symbol)
    }
}

// MARK: - Smart Schedule View

struct SmartScheduleView: View {
    @EnvironmentObject var settings: AppSettings
    @State private var selectedPreset: SchedulePreset? = nil
    
    enum SchedulePreset: String, CaseIterable {
        case standard = "Standard (9 AM - 5 PM)"
        case flexible = "Flexible (8 AM - 6 PM)"
        case earlyBird = "Early Bird (6 AM - 2 PM)"
        case nightOwl = "Night Owl (2 PM - 10 PM)"
        case fullTime = "24/7 (Always Active)"
        
        var hours: (start: Double, end: Double) {
            switch self {
            case .standard: return (9.0, 17.0)
            case .flexible: return (8.0, 18.0)
            case .earlyBird: return (6.0, 14.0)
            case .nightOwl: return (14.0, 22.0)
            case .fullTime: return (0.0, 24.0)
            }
        }
        
        var days: Set<Int> {
            switch self {
            case .fullTime:
                return Set(1...7) // All days
            default:
                return [2, 3, 4, 5, 6] // Monday to Friday
            }
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Enable Smart Schedule", isOn: $settings.smartScheduleEnabled)
                .font(.headline)
            
            if settings.smartScheduleEnabled {
                Divider()
                    .padding(.vertical, 4)
                
                // Quick Presets
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quick Presets")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(SchedulePreset.allCases, id: \.self) { preset in
                            Button(action: {
                                applyPreset(preset)
                            }) {
                                HStack {
                                    Image(systemName: preset == selectedPreset ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(preset == selectedPreset ? .blue : .secondary)
                                    Text(preset.rawValue)
                                        .font(.caption)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(preset == selectedPreset ? Color.blue.opacity(0.1) : Color(NSColor.controlBackgroundColor))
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
                .padding(.bottom, 8)
                
                Divider()
                
                // Custom Work Hours
                VStack(alignment: .leading, spacing: 12) {
                    Text("Custom Work Hours")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Start Time")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Picker("Start", selection: $settings.workHoursStart) {
                                ForEach(0..<24) { hour in
                                    Text(settings.timeString(from: Double(hour)))
                                        .tag(Double(hour))
                                }
                            }
                            .labelsHidden()
                            .frame(width: 120)
                            .onChange(of: settings.workHoursStart) { _, _ in
                                selectedPreset = nil
                            }
                        }
                        
                        Image(systemName: "arrow.right")
                            .foregroundColor(.secondary)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("End Time")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Picker("End", selection: $settings.workHoursEnd) {
                                ForEach(0..<24) { hour in
                                    Text(settings.timeString(from: Double(hour)))
                                        .tag(Double(hour))
                                }
                            }
                            .labelsHidden()
                            .frame(width: 120)
                            .onChange(of: settings.workHoursEnd) { _, _ in
                                selectedPreset = nil
                            }
                        }
                    }
                    
                    Text("Breaks will only show between \(settings.timeString(from: settings.workHoursStart)) and \(settings.timeString(from: settings.workHoursEnd))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                }
                .padding(.bottom, 8)
                
                Divider()
                
                // Active Days
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Active Days")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button(settings.pauseOnWeekends ? "Weekdays Only" : "All 7 Days") {
                            settings.pauseOnWeekends.toggle()
                            if settings.pauseOnWeekends {
                                settings.activeDays = [2, 3, 4, 5, 6] // Mon-Fri
                            } else {
                                settings.activeDays = Set(1...7) // All days
                            }
                            selectedPreset = nil
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                    
                    HStack(spacing: 8) {
                        ForEach(1...7, id: \.self) { weekday in
                            DayButton(
                                weekday: weekday,
                                isActive: settings.activeDays.contains(weekday),
                                dayName: settings.dayName(for: weekday)
                            ) {
                                toggleDay(weekday)
                            }
                        }
                    }
                    
                    Text("Select which days breaks should be active")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                
                // Status Indicator
                HStack {
                    Image(systemName: settings.shouldShowBreaksNow ? "checkmark.circle.fill" : "pause.circle.fill")
                        .foregroundColor(settings.shouldShowBreaksNow ? .green : .orange)
                    
                    Text(settings.shouldShowBreaksNow ? "Breaks Active Now" : "Breaks Paused (Outside Work Hours)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(settings.shouldShowBreaksNow ? .green : .orange)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill((settings.shouldShowBreaksNow ? Color.green : Color.orange).opacity(0.1))
                )
            }
        }
    }
    
    private func applyPreset(_ preset: SchedulePreset) {
        selectedPreset = preset
        let hours = preset.hours
        settings.workHoursStart = hours.start
        settings.workHoursEnd = hours.end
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
        
        // Update pause on weekends based on active days
        let hasWeekends = settings.activeDays.contains(1) || settings.activeDays.contains(7)
        settings.pauseOnWeekends = !hasWeekends
    }
}

// MARK: - Day Button Component

struct DayButton: View {
    let weekday: Int
    let isActive: Bool
    let dayName: String
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Text(dayName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(isActive ? .white : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isActive ? 
                          LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing) :
                          LinearGradient(colors: [Color(NSColor.controlBackgroundColor)], startPoint: .top, endPoint: .bottom))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isActive ? Color.blue : Color.gray.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help(isActive ? "Click to deactivate" : "Click to activate")
    }
}
