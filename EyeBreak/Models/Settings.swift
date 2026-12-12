//
//  Settings.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import Foundation
import SwiftUI

/// App settings stored in UserDefaults
class AppSettings: ObservableObject {
    
    // MARK: - Singleton
    
    static let shared = AppSettings()
    
    // MARK: - Published Properties
    
    @AppStorage("workIntervalMinutes") var workIntervalMinutes: Int = 20
    @AppStorage("breakDurationSeconds") var breakDurationSeconds: Int = 20
    @AppStorage("preBreakWarningSeconds") var preBreakWarningSeconds: Int = 30
    @AppStorage("breakStyle") private var breakStyleRaw: String = BreakStyle.blurScreen.rawValue
    @AppStorage("soundEnabled") var soundEnabled: Bool = true
    @AppStorage("sessionType") private var sessionTypeRaw: String = SessionType.standard.rawValue
    @AppStorage("idleDetectionEnabled") var idleDetectionEnabled: Bool = true
    @AppStorage("idleThresholdMinutes") var idleThresholdMinutes: Int = 5

    // Meetings — opt-in. Someone who works remotely may be in calls most of the
    // day, which is exactly when they still need break reminders, so this stays
    // off unless the user asks for it.
    @AppStorage("pauseDuringMeetings") var pauseDuringMeetings: Bool = false
    @AppStorage("meetingPauseMode") private var meetingPauseModeRaw: String = MeetingPauseMode.screenSharing.rawValue
    // Displays — which screens the full-screen break overlay covers.
    @AppStorage("overlayDisplayMode") private var overlayDisplayModeRaw: String = OverlayDisplayMode.allDisplays.rawValue

    // The pill under the menu bar that counts down the last seconds to a break.
    @AppStorage("preBreakHeadsUpEnabled") var preBreakHeadsUpEnabled: Bool = true

    // Breaks cannot be skipped or postponed when this is off.
    @AppStorage("allowSkippingBreaks") var allowSkippingBreaks: Bool = true

    // A locked or sleeping screen for at least a break's length counts as a break.
    @AppStorage("countAwayAsBreak") var countAwayAsBreak: Bool = true

    // Menu bar
    @AppStorage("showMenuBarCountdown") var showMenuBarCountdown: Bool = true

    // Global keyboard shortcuts (⌘⇧B and friends). They fire in every app, so
    // they can collide with that app's own shortcuts; this lets them be turned off.
    @AppStorage("globalShortcutsEnabled") var globalShortcutsEnabled: Bool = true

    @AppStorage("launchAtLogin") var launchAtLogin: Bool = false
    @AppStorage("hasLaunchedBefore") var hasLaunchedBefore: Bool = false
    @AppStorage("autoStartTimer") var autoStartTimer: Bool = true // Auto-start timer when app launches
    @AppStorage("dailyBreakGoal") var dailyBreakGoal: Int = 24 // Roughly every 20 min for 8 hours
    @AppStorage("eyeExerciseDurationSeconds") var eyeExerciseDurationSeconds: Int = 300 // 5 minutes default
    @AppStorage("exerciseIntervalSeconds") var exerciseIntervalSeconds: Int = 3 // Change direction every 3 seconds
    
    // Ambient reminders
    @AppStorage("ambientRemindersEnabled") var ambientRemindersEnabled: Bool = false
    @AppStorage("ambientReminderIntervalMinutes") var ambientReminderIntervalMinutes: Int = 5 // Pop up every 5 minutes
    @AppStorage("ambientReminderDurationSeconds") var ambientReminderDurationSeconds: Int = 8 // Stay for 8 seconds
    @AppStorage("ambientReminderStyle") private var ambientReminderStyleRaw: String = AmbientReminderStyle.face.rawValue
    @AppStorage("customReminderEmoji") var customReminderEmoji: String = "" // Custom emoji
    @AppStorage("customReminderMessage") var customReminderMessage: String = "" // Custom message
    @AppStorage("useCustomReminder") var useCustomReminder: Bool = false // Use custom instead of random
    
    // Water reminders
    @AppStorage("waterReminderEnabled") var waterReminderEnabled: Bool = false
    @AppStorage("waterReminderInterval") var waterReminderInterval: TimeInterval = 3600 // 1 hour default (in seconds)
    @AppStorage("waterReminderStyle") private var waterReminderStyleRaw: String = WaterReminderStyle.blurScreen.rawValue
    @AppStorage("customWaterReminderIcon") var customWaterReminderIcon: String = "" // Custom SF Symbol icon
    @AppStorage("customWaterReminderMessage") var customWaterReminderMessage: String = "" // Custom message
    @AppStorage("useCustomWaterReminder") var useCustomWaterReminder: Bool = false // Use custom instead of random
    
    // Smart Schedule
    @AppStorage("smartScheduleEnabled") var smartScheduleEnabled: Bool = false
    @AppStorage("workHoursStart") var workHoursStart: Double = 9.0 // 9:00 AM
    @AppStorage("workHoursEnd") var workHoursEnd: Double = 17.0 // 5:00 PM
    @AppStorage("pauseOnWeekends") var pauseOnWeekends: Bool = true
    @AppStorage("activeDays") private var activeDaysData: Data = {
        // Default: Monday to Friday (1 = Sunday, 2 = Monday, ..., 7 = Saturday)
        let defaultDays: Set<Int> = [2, 3, 4, 5, 6]
        return (try? JSONEncoder().encode(defaultDays)) ?? Data()
    }()
    
    // Color Theme Settings
    @AppStorage("ambientReminderThemeType") private var ambientReminderThemeTypeRaw: String = ColorThemeType.defaultTheme.rawValue
    @AppStorage("ambientReminderCustomTheme") private var ambientReminderCustomThemeData: Data?
    @AppStorage("breakOverlayThemeType") private var breakOverlayThemeTypeRaw: String = ColorThemeType.defaultTheme.rawValue
    @AppStorage("breakOverlayCustomTheme") private var breakOverlayCustomThemeData: Data?
    @AppStorage("waterReminderThemeType") private var waterReminderThemeTypeRaw: String = ColorThemeType.defaultTheme.rawValue
    @AppStorage("waterReminderCustomTheme") private var waterReminderCustomThemeData: Data?
    
    // Which built-in theme each surface is using, if any ("" = none). The
    // theme's colours themselves live in the custom-theme slots above.
    @AppStorage("ambientReminderBuiltInTheme") private var ambientBuiltInThemeID: String = ""
    @AppStorage("breakOverlayBuiltInTheme") private var breakOverlayBuiltInThemeID: String = ""
    @AppStorage("waterReminderBuiltInTheme") private var waterBuiltInThemeID: String = ""

    // Light / dark / match system
    @AppStorage("appAppearance") private var appAppearanceRaw: String = AppAppearance.system.rawValue

    // Cached random themes (regenerated each time a new overlay/reminder appears)
    private var cachedAmbientReminderRandomTheme: ColorTheme?
    private var cachedBreakOverlayRandomTheme: ColorTheme?
    private var cachedWaterReminderRandomTheme: ColorTheme?
    
    // MARK: - Computed Properties
    
    var breakStyle: BreakStyle {
        get { BreakStyle(rawValue: breakStyleRaw) ?? .blurScreen }
        set { breakStyleRaw = newValue.rawValue }
    }
    
    var sessionType: SessionType {
        get { SessionType(rawValue: sessionTypeRaw) ?? .standard }
        set {
            sessionTypeRaw = newValue.rawValue
            // Update intervals based on session type
            if newValue != .custom {
                workIntervalMinutes = newValue.workMinutes
                breakDurationSeconds = newValue.breakSeconds
            }
        }
    }
    
    var ambientReminderStyle: AmbientReminderStyle {
        get { AmbientReminderStyle(rawValue: ambientReminderStyleRaw) ?? .face }
        set { ambientReminderStyleRaw = newValue.rawValue }
    }

    var overlayDisplayMode: OverlayDisplayMode {
        get { OverlayDisplayMode(rawValue: overlayDisplayModeRaw) ?? .allDisplays }
        set { overlayDisplayModeRaw = newValue.rawValue }
    }

    var meetingPauseMode: MeetingPauseMode {
        get { MeetingPauseMode(rawValue: meetingPauseModeRaw) ?? .screenSharing }
        set { meetingPauseModeRaw = newValue.rawValue }
    }

    var waterReminderStyle: WaterReminderStyle {
        get { WaterReminderStyle(rawValue: waterReminderStyleRaw) ?? .blurScreen }
        set { waterReminderStyleRaw = newValue.rawValue }
    }
    
    var workIntervalSeconds: Int {
        workIntervalMinutes * 60
    }
    
    var idleThresholdSeconds: Int {
        idleThresholdMinutes * 60
    }
    
    // MARK: - Smart Schedule Computed Properties
    
    /// Get the set of active days (1 = Sunday, 2 = Monday, ..., 7 = Saturday)
    var activeDays: Set<Int> {
        get {
            guard let decoded = try? JSONDecoder().decode(Set<Int>.self, from: activeDaysData) else {
                // Default: Monday to Friday
                return [2, 3, 4, 5, 6]
            }
            return decoded
        }
        set {
            if let encoded = try? JSONEncoder().encode(newValue) {
                activeDaysData = encoded
            }
        }
    }
    
    /// Check if breaks should be active right now based on smart schedule
    var shouldShowBreaksNow: Bool {
        guard smartScheduleEnabled else { return true }
        
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)
        let currentTime = Double(hour) + Double(minute) / 60.0
        
        // Check if today is an active day
        guard activeDays.contains(weekday) else {
            return false
        }
        
        // Check if current time is within work hours
        if workHoursStart <= workHoursEnd {
            // Normal case: e.g., 9:00 AM to 5:00 PM
            return currentTime >= workHoursStart && currentTime < workHoursEnd
        } else {
            // Overnight case: e.g., 10:00 PM to 6:00 AM
            return currentTime >= workHoursStart || currentTime < workHoursEnd
        }
    }
    
    /// Convert hour double to time string (e.g., 9.5 -> "9:30 AM")
    func timeString(from hour: Double) -> String {
        let hours = Int(hour)
        let minutes = Int((hour - Double(hours)) * 60)
        let isPM = hours >= 12
        let displayHour = hours > 12 ? hours - 12 : (hours == 0 ? 12 : hours)
        let period = isPM ? "PM" : "AM"
        return String(format: "%d:%02d %@", displayHour, minutes, period)
    }
    
    /// Get day name from weekday number (1 = Sun, 2 = Mon, etc.)
    func dayName(for weekday: Int) -> String {
        let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        guard weekday >= 1 && weekday <= 7 else { return "" }
        return days[weekday - 1]
    }
    
    // MARK: - Color Theme Computed Properties
    
    /// Theme type for ambient reminders
    var ambientReminderThemeType: ColorThemeType {
        get { ColorThemeType(rawValue: ambientReminderThemeTypeRaw) ?? .defaultTheme }
        set { ambientReminderThemeTypeRaw = newValue.rawValue }
    }
    
    /// Get the active theme for ambient reminders
    var ambientReminderTheme: ColorTheme {
        get {
            switch ambientReminderThemeType {
            case .defaultTheme:
                return .defaultTheme
            case .randomColor:
                // Return cached theme if available, otherwise generate new one
                if let cached = cachedAmbientReminderRandomTheme {
                    return cached
                }
                let newTheme = ColorTheme.randomColorTheme()
                cachedAmbientReminderRandomTheme = newTheme
                return newTheme
            case .custom:
                if let data = ambientReminderCustomThemeData,
                   let theme = try? JSONDecoder().decode(ColorTheme.self, from: data) {
                    return theme
                }
                return .customTheme
            }
        }
        set {
            if newValue.themeType == .custom,
               let data = try? JSONEncoder().encode(newValue) {
                ambientReminderCustomThemeData = data
            }
        }
    }
    
    /// Generate a new random theme for ambient reminders
    func regenerateAmbientReminderRandomTheme() {
        if ambientReminderThemeType == .randomColor {
            cachedAmbientReminderRandomTheme = ColorTheme.randomColorTheme()
            objectWillChange.send()
        }
    }
    
    /// Theme type for break overlay
    var breakOverlayThemeType: ColorThemeType {
        get { ColorThemeType(rawValue: breakOverlayThemeTypeRaw) ?? .defaultTheme }
        set { breakOverlayThemeTypeRaw = newValue.rawValue }
    }
    
    /// Get the active theme for break overlay
    var breakOverlayTheme: ColorTheme {
        get {
            switch breakOverlayThemeType {
            case .defaultTheme:
                return .defaultTheme
            case .randomColor:
                // Return cached theme if available, otherwise generate new one
                if let cached = cachedBreakOverlayRandomTheme {
                    return cached
                }
                let newTheme = ColorTheme.randomColorTheme()
                cachedBreakOverlayRandomTheme = newTheme
                return newTheme
            case .custom:
                if let data = breakOverlayCustomThemeData,
                   let theme = try? JSONDecoder().decode(ColorTheme.self, from: data) {
                    return theme
                }
                return .customTheme
            }
        }
        set {
            if newValue.themeType == .custom,
               let data = try? JSONEncoder().encode(newValue) {
                breakOverlayCustomThemeData = data
            }
        }
    }
    
    /// Generate a new random theme for break overlay
    func regenerateBreakOverlayRandomTheme() {
        if breakOverlayThemeType == .randomColor {
            cachedBreakOverlayRandomTheme = ColorTheme.randomColorTheme()
            objectWillChange.send()
        }
    }
    
    // MARK: - Water Reminder Theme Properties
    
    /// Theme type for water reminders
    var waterReminderThemeType: ColorThemeType {
        get { ColorThemeType(rawValue: waterReminderThemeTypeRaw) ?? .defaultTheme }
        set { waterReminderThemeTypeRaw = newValue.rawValue }
    }
    
    /// Get the active theme for water reminders
    var waterReminderTheme: ColorTheme {
        get {
            switch waterReminderThemeType {
            case .defaultTheme:
                // Water-themed blue/cyan gradient
                return ColorTheme(
                    themeType: .defaultTheme,
                    backgroundColorHex: "#4D99CC",  // Ocean blue
                    backgroundOpacity: 0.75,
                    textColorHex: "#FFFFFF",
                    textOpacity: 0.95,
                    secondaryTextColorHex: "#FFFFFF",
                    secondaryTextOpacity: 0.75,
                    accentColorHex: "#66CCFF",  // Light cyan
                    accentOpacity: 0.85,
                    glassBlurRadius: 1.0,
                    glassHighlightOpacity: 0.25
                )
            case .randomColor:
                // Return cached theme if available, otherwise generate new one
                if let cached = cachedWaterReminderRandomTheme {
                    return cached
                }
                let newTheme = ColorTheme.randomColorTheme()
                cachedWaterReminderRandomTheme = newTheme
                return newTheme
            case .custom:
                if let data = waterReminderCustomThemeData,
                   let theme = try? JSONDecoder().decode(ColorTheme.self, from: data) {
                    return theme
                }
                return .customTheme
            }
        }
        set {
            if newValue.themeType == .custom,
               let data = try? JSONEncoder().encode(newValue) {
                waterReminderCustomThemeData = data
            }
        }
    }
    
    /// Generate a new random theme for water reminders
    func regenerateWaterReminderRandomTheme() {
        if waterReminderThemeType == .randomColor {
            cachedWaterReminderRandomTheme = ColorTheme.randomColorTheme()
            objectWillChange.send()
        }
    }
    
    // MARK: - Theme Choices

    /// The theme currently shown on a surface.
    func theme(for surface: ThemeSurface) -> ColorTheme {
        switch surface {
        case .breakOverlay: return breakOverlayTheme
        case .ambient:      return ambientReminderTheme
        case .water:        return waterReminderTheme
        }
    }

    private func themeType(for surface: ThemeSurface) -> ColorThemeType {
        switch surface {
        case .breakOverlay: return breakOverlayThemeType
        case .ambient:      return ambientReminderThemeType
        case .water:        return waterReminderThemeType
        }
    }

    private func builtInThemeID(for surface: ThemeSurface) -> String {
        switch surface {
        case .breakOverlay: return breakOverlayBuiltInThemeID
        case .ambient:      return ambientBuiltInThemeID
        case .water:        return waterBuiltInThemeID
        }
    }

    private func setStored(type: ColorThemeType, builtInID: String, theme: ColorTheme?, for surface: ThemeSurface) {
        switch surface {
        case .breakOverlay:
            breakOverlayThemeType = type
            breakOverlayBuiltInThemeID = builtInID
            if let theme { breakOverlayTheme = theme }
        case .ambient:
            ambientReminderThemeType = type
            ambientBuiltInThemeID = builtInID
            if let theme { ambientReminderTheme = theme }
        case .water:
            waterReminderThemeType = type
            waterBuiltInThemeID = builtInID
            if let theme { waterReminderTheme = theme }
        }
    }

    /// What is selected for a surface: the standard look, random colours, one
    /// of the built-in themes, or the user's own colours.
    func themeChoice(for surface: ThemeSurface) -> ThemeChoice {
        switch themeType(for: surface) {
        case .defaultTheme:
            return .standard
        case .randomColor:
            return .random
        case .custom:
            let id = builtInThemeID(for: surface)
            return BuiltInTheme.named(id) != nil ? .builtIn(id) : .custom
        }
    }

    func setThemeChoice(_ choice: ThemeChoice, for surface: ThemeSurface) {
        switch choice {
        case .standard:
            setStored(type: .defaultTheme, builtInID: "", theme: nil, for: surface)
        case .random:
            setStored(type: .randomColor, builtInID: "", theme: nil, for: surface)
        case .builtIn(let id):
            guard let builtIn = BuiltInTheme.named(id) else { return }
            setStored(type: .custom, builtInID: id, theme: builtIn.theme, for: surface)
        case .custom:
            // Keeps whatever colours are there as the starting point.
            setStored(type: .custom, builtInID: "", theme: nil, for: surface)
        }
        objectWillChange.send()
    }

    /// Saves hand-picked colours, which by definition are no longer a built-in theme.
    func setCustomTheme(_ theme: ColorTheme, for surface: ThemeSurface) {
        var custom = theme
        custom.themeType = .custom
        setStored(type: .custom, builtInID: "", theme: custom, for: surface)
        objectWillChange.send()
    }

    /// The choice shared by every surface, or nil when they differ.
    var sharedThemeChoice: ThemeChoice? {
        let choices = Set(ThemeSurface.allCases.map { themeChoice(for: $0) })
        return choices.count == 1 ? choices.first : nil
    }

    // MARK: - App Appearance

    var appAppearance: AppAppearance {
        get { AppAppearance(rawValue: appAppearanceRaw) ?? .system }
        set {
            appAppearanceRaw = newValue.rawValue
            applyAppAppearance()
        }
    }

    /// Applies the light/dark choice to every window. Called at launch and
    /// whenever the setting changes.
    func applyAppAppearance() {
        switch appAppearance {
        case .system: NSApp?.appearance = nil
        case .light:  NSApp?.appearance = NSAppearance(named: .aqua)
        case .dark:   NSApp?.appearance = NSAppearance(named: .darkAqua)
        }
    }

    // MARK: - Statistics Management
    
    private let statsKey = "breakStatistics"
    
    func getTodayStats() -> BreakStats {
        let allStats = getAllStats()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let todayStats = allStats.first(where: { calendar.isDate($0.date, inSameDayAs: today) }) {
            return todayStats
        } else {
            return BreakStats(date: today)
        }
    }
    
    func updateStats(breaksCompleted: Int = 0, breaksSkipped: Int = 0, breakTime: Int = 0) {
        var allStats = getAllStats()
        var todayStats = getTodayStats()
        
        todayStats.breaksCompleted += breaksCompleted
        todayStats.breaksSkipped += breaksSkipped
        todayStats.totalBreakTime += breakTime
        
        // Remove old entry for today if exists
        let calendar = Calendar.current
        allStats.removeAll { calendar.isDate($0.date, inSameDayAs: todayStats.date) }
        
        // Add updated stats
        allStats.append(todayStats)
        
        // Keep only last 30 days
        allStats.sort { $0.date > $1.date }
        if allStats.count > 30 {
            allStats = Array(allStats.prefix(30))
        }
        
        saveStats(allStats)
        objectWillChange.send()
    }
    
    func getAllStats() -> [BreakStats] {
        guard let data = UserDefaults.standard.data(forKey: statsKey),
              let stats = try? JSONDecoder().decode([BreakStats].self, from: data) else {
            return []
        }
        return stats
    }
    
    private func saveStats(_ stats: [BreakStats]) {
        if let data = try? JSONEncoder().encode(stats) {
            UserDefaults.standard.set(data, forKey: statsKey)
        }
    }
    
    func resetStats() {
        UserDefaults.standard.removeObject(forKey: statsKey)
        objectWillChange.send()
    }
    
    // MARK: - Helper Methods
    
    func resetToDefaults() {
        workIntervalMinutes = 20
        breakDurationSeconds = 20
        preBreakWarningSeconds = 30
        breakStyle = .blurScreen
        soundEnabled = true
        sessionType = .standard
        idleDetectionEnabled = true
        idleThresholdMinutes = 5
        pauseDuringMeetings = false
        meetingPauseMode = .screenSharing
        overlayDisplayMode = .allDisplays
        allowSkippingBreaks = true
        countAwayAsBreak = true
        preBreakHeadsUpEnabled = true
        ambientReminderStyle = .face
        showMenuBarCountdown = true
        dailyBreakGoal = 24
    }
    
    func completeOnboarding() {
        hasLaunchedBefore = true
    }
}
