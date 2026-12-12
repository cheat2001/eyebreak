//
//  TimerState.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import Foundation

/// Represents the current state of the break timer
enum TimerState: Equatable {
    case idle              // Timer not started
    case working(remainingSeconds: Int)  // Working period
    case preBreak(remainingSeconds: Int) // Warning period before break
    case breaking(remainingSeconds: Int) // Break period
    case paused(wasWorking: Bool, remainingSeconds: Int) // Paused; see BreakTimerManager.pauseReasons
    
    var isActive: Bool {
        switch self {
        case .idle, .paused:
            return false
        case .working, .preBreak, .breaking:
            return true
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
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

/// Why the timer is currently paused.
///
/// Several independent sources can pause the timer — the user, going idle,
/// the screen locking, a meeting starting. They overlap constantly in practice
/// (you present, then step away, then come back), so the timer tracks the set
/// of active reasons and only resumes once every one of them has cleared.
/// Resuming on the first reason to clear would, for example, pop a break
/// overlay up mid-presentation just because the screen had been unlocked.
enum PauseReason: String, CaseIterable {
    case manual
    case idle
    case systemSleep
    case screenLocked
    case screenSaver
    case meeting
    case schedule

    /// Whether the user should be able to override this by pressing Resume.
    /// Automatic reasons re-assert themselves on the next poll, so only a
    /// manual pause is meaningfully user-clearable.
    var isUserClearable: Bool { self == .manual }

    /// Short explanation shown next to "Paused" in the menu and settings.
    var detail: String {
        switch self {
        case .manual:       return "by you"
        case .idle:         return "you're away"
        case .systemSleep:  return "Mac was asleep"
        case .screenLocked: return "screen locked"
        case .screenSaver:  return "screen saver"
        case .meeting:      return "in a meeting"
        case .schedule:     return "outside work hours"
        }
    }

    var displayText: String {
        self == .manual ? "Paused" : "Paused - \(detail)"
    }

    var icon: String {
        switch self {
        case .manual:       return "pause.circle.fill"
        case .idle:         return "figure.walk"
        case .systemSleep:  return "moon.zzz.fill"
        case .screenLocked: return "lock.fill"
        case .screenSaver:  return "sparkles.tv.fill"
        case .meeting:      return "video.fill"
        case .schedule:     return "calendar.badge.clock"
        }
    }
}

/// How long a manual pause lasts. A pause with an end is the difference
/// between "pause for this meeting" and discovering at 5pm that reminders have
/// been off since the morning.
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

    /// When the pause should lift, or nil for "until I resume".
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

/// How an ambient reminder looks.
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
        case .face:
            return "A small character that acts out the reminder: it blinks, or looks the way it is asking you to."
        case .banner:
            return "A banner with an icon and a line of text."
        }
    }
}

/// Which displays the full-screen break overlay covers.
enum OverlayDisplayMode: String, CaseIterable, Identifiable {
    case allDisplays
    case activeDisplay

    var id: String { rawValue }

    var title: String {
        switch self {
        case .allDisplays:   return "All Displays"
        case .activeDisplay: return "Active Display Only"
        }
    }

    var explanation: String {
        switch self {
        case .allDisplays:
            return "Every connected display is covered, so there is nowhere else to keep looking."
        case .activeDisplay:
            return "Only the display your pointer is on is covered. Other displays stay visible."
        }
    }
}

/// Break style options
enum BreakStyle: String, CaseIterable, Identifiable {
    case blurScreen = "Blur Screen"
    case notificationOnly = "Floating Window"
    case eyeExercise = "Eye Exercise"
    
    var id: String { rawValue }
    
    var description: String {
        switch self {
        case .blurScreen:
            return "Blur your screen during breaks"
        case .notificationOnly:
            return "Show a small floating reminder window"
        case .eyeExercise:
            return "Guided eye exercise instructions"
        }
    }
    
    var icon: String {
        switch self {
        case .blurScreen:
            return "eye.slash.fill"
        case .notificationOnly:
            return "rectangle.inset.filled.and.person.filled"
        case .eyeExercise:
            return "figure.walk"
        }
    }
}

/// Statistics for tracking break history
struct BreakStats: Codable {
    var date: Date
    var breaksCompleted: Int
    var breaksSkipped: Int
    var totalBreakTime: Int // in seconds
    
    init(date: Date = Date(), breaksCompleted: Int = 0, breaksSkipped: Int = 0, totalBreakTime: Int = 0) {
        self.date = date
        self.breaksCompleted = breaksCompleted
        self.breaksSkipped = breaksSkipped
        self.totalBreakTime = totalBreakTime
    }
}

/// Session type for different work patterns
enum SessionType: String, CaseIterable, Identifiable {
    case standard = "20-20-20"
    case pomodoro = "Pomodoro (25/5)"
    case custom = "Custom"
    
    var id: String { rawValue }
    
    var workMinutes: Int {
        switch self {
        case .standard:
            return 20
        case .pomodoro:
            return 25
        case .custom:
            return 20 // Default, will be overridden by user settings
        }
    }
    
    var breakSeconds: Int {
        switch self {
        case .standard:
            return 20
        case .pomodoro:
            return 300 // 5 minutes
        case .custom:
            return 20 // Default, will be overridden by user settings
        }
    }
}

/// Water reminder style options
enum WaterReminderStyle: String, CaseIterable, Identifiable {
    case drop = "Animated Drop"
    case blurScreen = "Blur Screen"
    case ambient = "Ambient Pop-up"
    
    var id: String { rawValue }
    
    var description: String {
        switch self {
        case .drop:
            return "A small water drop that fills up while it is on screen"
        case .blurScreen:
            return "Full screen blur overlay with water reminder"
        case .ambient:
            return "Gentle floating reminder window at top of screen"
        }
    }
}
