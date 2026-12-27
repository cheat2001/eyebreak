import Foundation

enum TimerState: Equatable {
    case idle
    case working(remainingSeconds: Int)
    case preBreak(remainingSeconds: Int)
    case breaking(remainingSeconds: Int)
    case paused(wasWorking: Bool, remainingSeconds: Int)

    var isActive: Bool {
        switch self {
        case .idle, .paused: return false
        case .working, .preBreak, .breaking: return true
        }
    }

    var displayText: String {
        switch self {
        case .idle:
            return "Ready to start"
        case .working(let seconds):
            return "Next break in \(formatTime(seconds))"
        case .preBreak(let seconds):
            return "Break starting in \(seconds)s"
        case .breaking(let seconds):
            return "Break time! \(seconds)s remaining"
        case .paused(_, let seconds):
            return "Paused - \(formatTime(seconds)) remaining"
        }
    }

    private func formatTime(_ totalSeconds: Int) -> String {
        String(format: "%d:%02d", totalSeconds / 60, totalSeconds % 60)
    }
}

enum PauseReason: String, CaseIterable {
    case manual
    case schedule

    var isUserClearable: Bool { self == .manual }

    var detail: String {
        switch self {
        case .manual:   return "by you"
        case .schedule: return "outside work hours"
        }
    }

    var displayText: String {
        self == .manual ? "Paused" : "Paused - \(detail)"
    }

    var icon: String {
        switch self {
        case .manual:   return "pause.circle.fill"
        case .schedule: return "calendar.badge.clock"
        }
    }
}

enum PauseDuration: CaseIterable, Identifiable {
    case minutes15
    case minutes30
    case hour1
    case hours2
    case untilTomorrow
    case indefinitely

    var id: String { title }

    var title: String {
        switch self {
        case .minutes15:     return "15 Minutes"
        case .minutes30:     return "30 Minutes"
        case .hour1:         return "1 Hour"
        case .hours2:        return "2 Hours"
        case .untilTomorrow: return "Until Tomorrow"
        case .indefinitely:  return "Until I Resume"
        }
    }

    func endDate(from now: Date = Date(), calendar: Calendar = .current) -> Date? {
        switch self {
        case .minutes15:     return now.addingTimeInterval(15 * 60)
        case .minutes30:     return now.addingTimeInterval(30 * 60)
        case .hour1:         return now.addingTimeInterval(60 * 60)
        case .hours2:        return now.addingTimeInterval(2 * 60 * 60)
        case .untilTomorrow:
            let startOfToday = calendar.startOfDay(for: now)
            return calendar.date(byAdding: .day, value: 1, to: startOfToday)
        case .indefinitely:  return nil
        }
    }
}

enum AmbientReminderStyle: String, CaseIterable, Identifiable {
    case face
    case banner

    var id: String { rawValue }

    var title: String {
        switch self {
        case .face:   return "Animated Face"
        case .banner: return "Banner"
        }
    }

    var explanation: String {
        switch self {
        case .face:   return "A small character that acts out the reminder."
        case .banner: return "A banner with an icon and a line of text."
        }
    }
}

enum BreakStyle: String, CaseIterable, Identifiable {
    case blurScreen = "Full Screen"
    case notificationOnly = "Notification Only"
    case eyeExercise = "Eye Exercise"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .blurScreen:       return "Full screen overlay during breaks"
        case .notificationOnly: return "Show a notification reminder"
        case .eyeExercise:      return "Guided eye exercise instructions"
        }
    }

    var icon: String {
        switch self {
        case .blurScreen:       return "eye.slash.fill"
        case .notificationOnly: return "bell.badge.fill"
        case .eyeExercise:      return "figure.walk"
        }
    }
}

struct BreakStats: Codable {
    var date: Date
    var breaksCompleted: Int
    var breaksSkipped: Int
    var totalBreakTime: Int

    init(date: Date = Date(), breaksCompleted: Int = 0, breaksSkipped: Int = 0, totalBreakTime: Int = 0) {
        self.date = date
        self.breaksCompleted = breaksCompleted
        self.breaksSkipped = breaksSkipped
        self.totalBreakTime = totalBreakTime
    }
}

enum SessionType: String, CaseIterable, Identifiable {
    case standard = "20-20-20"
    case pomodoro = "Pomodoro (25/5)"
    case custom = "Custom"

    var id: String { rawValue }

    var workMinutes: Int {
        switch self {
        case .standard: return 20
        case .pomodoro:  return 25
        case .custom:    return 20
        }
    }

    var breakSeconds: Int {
        switch self {
        case .standard: return 20
        case .pomodoro:  return 300
        case .custom:    return 20
        }
    }
}

enum WaterReminderStyle: String, CaseIterable, Identifiable {
    case drop = "Animated Drop"
    case fullScreen = "Full Screen"
    case ambient = "Ambient Pop-up"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .drop:       return "A small water drop animation"
        case .fullScreen: return "Full screen overlay with water reminder"
        case .ambient:    return "Gentle notification reminder"
        }
    }
}
