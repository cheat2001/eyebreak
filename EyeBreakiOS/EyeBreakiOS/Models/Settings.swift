import Foundation
import SwiftUI

class AppSettings: ObservableObject {

    static let shared = AppSettings()

    @AppStorage("workIntervalMinutes") var workIntervalMinutes: Int = 20
    @AppStorage("breakDurationSeconds") var breakDurationSeconds: Int = 20
    @AppStorage("preBreakWarningSeconds") var preBreakWarningSeconds: Int = 30
    @AppStorage("breakStyle") private var breakStyleRaw: String = BreakStyle.blurScreen.rawValue
    @AppStorage("soundEnabled") var soundEnabled: Bool = true
    @AppStorage("sessionType") private var sessionTypeRaw: String = SessionType.standard.rawValue
    @AppStorage("autoStartTimer") var autoStartTimer: Bool = true
    @AppStorage("hasLaunchedBefore") var hasLaunchedBefore: Bool = false
    @AppStorage("allowSkippingBreaks") var allowSkippingBreaks: Bool = true
    @AppStorage("countAwayAsBreak") var countAwayAsBreak: Bool = true
    @AppStorage("dailyBreakGoal") var dailyBreakGoal: Int = 24
    @AppStorage("eyeExerciseDurationSeconds") var eyeExerciseDurationSeconds: Int = 300
    @AppStorage("exerciseIntervalSeconds") var exerciseIntervalSeconds: Int = 3

    // Ambient reminders
    @AppStorage("ambientRemindersEnabled") var ambientRemindersEnabled: Bool = false
    @AppStorage("ambientReminderIntervalMinutes") var ambientReminderIntervalMinutes: Int = 5
    @AppStorage("ambientReminderDurationSeconds") var ambientReminderDurationSeconds: Int = 8
    @AppStorage("ambientReminderStyle") private var ambientReminderStyleRaw: String = AmbientReminderStyle.face.rawValue
    @AppStorage("customReminderEmoji") var customReminderEmoji: String = ""
    @AppStorage("customReminderMessage") var customReminderMessage: String = ""
    @AppStorage("useCustomReminder") var useCustomReminder: Bool = false

    // Water reminders
    @AppStorage("waterReminderEnabled") var waterReminderEnabled: Bool = false
    @AppStorage("waterReminderInterval") var waterReminderInterval: TimeInterval = 3600
    @AppStorage("waterReminderStyle") private var waterReminderStyleRaw: String = WaterReminderStyle.drop.rawValue
    @AppStorage("customWaterReminderIcon") var customWaterReminderIcon: String = ""
    @AppStorage("customWaterReminderMessage") var customWaterReminderMessage: String = ""
    @AppStorage("useCustomWaterReminder") var useCustomWaterReminder: Bool = false

    // Smart Schedule
    @AppStorage("smartScheduleEnabled") var smartScheduleEnabled: Bool = false
    @AppStorage("workHoursStart") var workHoursStart: Double = 9.0
    @AppStorage("workHoursEnd") var workHoursEnd: Double = 17.0
    @AppStorage("pauseOnWeekends") var pauseOnWeekends: Bool = true
    @AppStorage("activeDays") private var activeDaysData: Data = {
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

    @AppStorage("ambientReminderBuiltInTheme") private var ambientBuiltInThemeID: String = ""
    @AppStorage("breakOverlayBuiltInTheme") private var breakOverlayBuiltInThemeID: String = ""
    @AppStorage("waterReminderBuiltInTheme") private var waterBuiltInThemeID: String = ""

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

    var waterReminderStyle: WaterReminderStyle {
        get { WaterReminderStyle(rawValue: waterReminderStyleRaw) ?? .drop }
        set { waterReminderStyleRaw = newValue.rawValue }
    }

    var workIntervalSeconds: Int { workIntervalMinutes * 60 }

    // MARK: - Smart Schedule

    var activeDays: Set<Int> {
        get {
            guard let decoded = try? JSONDecoder().decode(Set<Int>.self, from: activeDaysData) else {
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

    var shouldShowBreaksNow: Bool {
        guard smartScheduleEnabled else { return true }
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)
        let currentTime = Double(hour) + Double(minute) / 60.0
        guard activeDays.contains(weekday) else { return false }
        if workHoursStart <= workHoursEnd {
            return currentTime >= workHoursStart && currentTime < workHoursEnd
        } else {
            return currentTime >= workHoursStart || currentTime < workHoursEnd
        }
    }

    func timeString(from hour: Double) -> String {
        let hours = Int(hour)
        let minutes = Int((hour - Double(hours)) * 60)
        let isPM = hours >= 12
        let displayHour = hours > 12 ? hours - 12 : (hours == 0 ? 12 : hours)
        let period = isPM ? "PM" : "AM"
        return String(format: "%d:%02d %@", displayHour, minutes, period)
    }

    func dayName(for weekday: Int) -> String {
        let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        guard weekday >= 1 && weekday <= 7 else { return "" }
        return days[weekday - 1]
    }

    // MARK: - Theme Properties

    var ambientReminderThemeType: ColorThemeType {
        get { ColorThemeType(rawValue: ambientReminderThemeTypeRaw) ?? .defaultTheme }
        set { ambientReminderThemeTypeRaw = newValue.rawValue }
    }

    var ambientReminderTheme: ColorTheme {
        get {
            switch ambientReminderThemeType {
            case .defaultTheme: return .defaultTheme
            case .randomColor:
                if let cached = cachedAmbientReminderRandomTheme { return cached }
                let t = ColorTheme.randomColorTheme()
                cachedAmbientReminderRandomTheme = t
                return t
            case .custom:
                if let data = ambientReminderCustomThemeData,
                   let theme = try? JSONDecoder().decode(ColorTheme.self, from: data) {
                    return theme
                }
                return .customTheme
            }
        }
        set {
            if newValue.themeType == .custom, let data = try? JSONEncoder().encode(newValue) {
                ambientReminderCustomThemeData = data
            }
        }
    }

    var breakOverlayThemeType: ColorThemeType {
        get { ColorThemeType(rawValue: breakOverlayThemeTypeRaw) ?? .defaultTheme }
        set { breakOverlayThemeTypeRaw = newValue.rawValue }
    }

    var breakOverlayTheme: ColorTheme {
        get {
            switch breakOverlayThemeType {
            case .defaultTheme: return .defaultTheme
            case .randomColor:
                if let cached = cachedBreakOverlayRandomTheme { return cached }
                let t = ColorTheme.randomColorTheme()
                cachedBreakOverlayRandomTheme = t
                return t
            case .custom:
                if let data = breakOverlayCustomThemeData,
                   let theme = try? JSONDecoder().decode(ColorTheme.self, from: data) {
                    return theme
                }
                return .customTheme
            }
        }
        set {
            if newValue.themeType == .custom, let data = try? JSONEncoder().encode(newValue) {
                breakOverlayCustomThemeData = data
            }
        }
    }

    var waterReminderThemeType: ColorThemeType {
        get { ColorThemeType(rawValue: waterReminderThemeTypeRaw) ?? .defaultTheme }
        set { waterReminderThemeTypeRaw = newValue.rawValue }
    }

    var waterReminderTheme: ColorTheme {
        get {
            switch waterReminderThemeType {
            case .defaultTheme:
                return ColorTheme(
                    themeType: .defaultTheme,
                    backgroundColorHex: "#4D99CC",
                    backgroundOpacity: 0.75,
                    textColorHex: "#FFFFFF",
                    textOpacity: 0.95,
                    secondaryTextColorHex: "#FFFFFF",
                    secondaryTextOpacity: 0.75,
                    accentColorHex: "#66CCFF",
                    accentOpacity: 0.85,
                    glassBlurRadius: 1.0,
                    glassHighlightOpacity: 0.25
                )
            case .randomColor:
                if let cached = cachedWaterReminderRandomTheme { return cached }
                let t = ColorTheme.randomColorTheme()
                cachedWaterReminderRandomTheme = t
                return t
            case .custom:
                if let data = waterReminderCustomThemeData,
                   let theme = try? JSONDecoder().decode(ColorTheme.self, from: data) {
                    return theme
                }
                return .customTheme
            }
        }
        set {
            if newValue.themeType == .custom, let data = try? JSONEncoder().encode(newValue) {
                waterReminderCustomThemeData = data
            }
        }
    }

    func regenerateBreakOverlayRandomTheme() {
        if breakOverlayThemeType == .randomColor {
            cachedBreakOverlayRandomTheme = ColorTheme.randomColorTheme()
            objectWillChange.send()
        }
    }

    func regenerateAmbientReminderRandomTheme() {
        if ambientReminderThemeType == .randomColor {
            cachedAmbientReminderRandomTheme = ColorTheme.randomColorTheme()
            objectWillChange.send()
        }
    }

    func regenerateWaterReminderRandomTheme() {
        if waterReminderThemeType == .randomColor {
            cachedWaterReminderRandomTheme = ColorTheme.randomColorTheme()
            objectWillChange.send()
        }
    }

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

    func themeChoice(for surface: ThemeSurface) -> ThemeChoice {
        switch themeType(for: surface) {
        case .defaultTheme: return .standard
        case .randomColor:  return .random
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
            setStored(type: .custom, builtInID: "", theme: nil, for: surface)
        }
        objectWillChange.send()
    }

    func setCustomTheme(_ theme: ColorTheme, for surface: ThemeSurface) {
        var custom = theme
        custom.themeType = .custom
        setStored(type: .custom, builtInID: "", theme: custom, for: surface)
        objectWillChange.send()
    }

    var sharedThemeChoice: ThemeChoice? {
        let choices = Set(ThemeSurface.allCases.map { themeChoice(for: $0) })
        return choices.count == 1 ? choices.first : nil
    }

    // MARK: - Statistics

    private let statsKey = "breakStatistics"

    func getTodayStats() -> BreakStats {
        let allStats = getAllStats()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if let todayStats = allStats.first(where: { calendar.isDate($0.date, inSameDayAs: today) }) {
            return todayStats
        }
        return BreakStats(date: today)
    }

    func updateStats(breaksCompleted: Int = 0, breaksSkipped: Int = 0, breakTime: Int = 0) {
        var allStats = getAllStats()
        var todayStats = getTodayStats()
        todayStats.breaksCompleted += breaksCompleted
        todayStats.breaksSkipped += breaksSkipped
        todayStats.totalBreakTime += breakTime
        let calendar = Calendar.current
        allStats.removeAll { calendar.isDate($0.date, inSameDayAs: todayStats.date) }
        allStats.append(todayStats)
        allStats.sort { $0.date > $1.date }
        if allStats.count > 30 { allStats = Array(allStats.prefix(30)) }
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

    func resetToDefaults() {
        workIntervalMinutes = 20
        breakDurationSeconds = 20
        preBreakWarningSeconds = 30
        breakStyle = .blurScreen
        soundEnabled = true
        sessionType = .standard
        allowSkippingBreaks = true
        countAwayAsBreak = true
        dailyBreakGoal = 24
    }

    func completeOnboarding() {
        hasLaunchedBefore = true
    }
}
