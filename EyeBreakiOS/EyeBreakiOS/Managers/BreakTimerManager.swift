import Foundation
import Combine
import UIKit

class BreakTimerManager: ObservableObject {

    static let shared = BreakTimerManager()

    @Published var state: TimerState = .idle
    @Published var pausedUntil: Date?

    private(set) var pauseReasons: Set<PauseReason> = []
    private var timer: Timer?
    private var remainingSeconds: Int = 0
    private var wasWorking: Bool = true
    private var breakStartDate: Date?

    var primaryPauseReason: PauseReason? {
        if pauseReasons.contains(.manual) { return .manual }
        if pauseReasons.contains(.schedule) { return .schedule }
        return pauseReasons.first
    }

    private var settings: AppSettings { AppSettings.shared }

    private init() {
        setupAppLifecycleObservers()
    }

    private func setupAppLifecycleObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(appDidEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillEnterForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    private var backgroundDate: Date?

    @objc private func appDidEnterBackground() {
        backgroundDate = Date()
        if state.isActive {
            let remaining: Int
            switch state {
            case .working(let s), .preBreak(let s), .breaking(let s): remaining = s
            default: remaining = 0
            }
            if case .working = state {
                NotificationManager.shared.scheduleBreakNotification(in: TimeInterval(remaining))
            }
        }
    }

    @objc private func appWillEnterForeground() {
        guard let bgDate = backgroundDate else { return }
        let elapsed = Int(Date().timeIntervalSince(bgDate))
        backgroundDate = nil

        switch state {
        case .working(let s):
            let newRemaining = max(0, s - elapsed)
            if newRemaining <= 0 {
                startBreak()
            } else if newRemaining <= settings.preBreakWarningSeconds {
                state = .preBreak(remainingSeconds: newRemaining)
                remainingSeconds = newRemaining
            } else {
                remainingSeconds = newRemaining
                state = .working(remainingSeconds: newRemaining)
            }
        case .preBreak(let s):
            let newRemaining = max(0, s - elapsed)
            if newRemaining <= 0 {
                startBreak()
            } else {
                remainingSeconds = newRemaining
                state = .preBreak(remainingSeconds: newRemaining)
            }
        case .breaking(let s):
            let newRemaining = max(0, s - elapsed)
            if newRemaining <= 0 {
                completeBreak()
            } else {
                remainingSeconds = newRemaining
                state = .breaking(remainingSeconds: newRemaining)
            }
        default:
            break
        }

        NotificationManager.shared.cancelBreakNotification()
    }

    // MARK: - Timer Control

    func start() {
        guard !state.isActive else { return }
        remainingSeconds = settings.workIntervalSeconds
        state = .working(remainingSeconds: remainingSeconds)
        startTimer()

        if settings.smartScheduleEnabled && !settings.shouldShowBreaksNow {
            addPauseReason(.schedule)
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        state = .idle
        pauseReasons.removeAll()
        pausedUntil = nil
        NotificationManager.shared.cancelBreakNotification()
    }

    func takeBreakNow() {
        timer?.invalidate()
        startBreak()
    }

    func skipBreak() {
        guard case .breaking = state else { return }
        settings.updateStats(breaksSkipped: 1)
        startWorkPeriod()
    }

    func postponeBreak(minutes: Int) {
        timer?.invalidate()
        remainingSeconds = minutes * 60
        state = .working(remainingSeconds: remainingSeconds)
        startTimer()
    }

    func pause(for duration: PauseDuration) {
        pausedUntil = duration.endDate()
        addPauseReason(.manual)
    }

    func resume() {
        removePauseReason(.manual)
        pausedUntil = nil
    }

    // MARK: - Pause Reasons

    func addPauseReason(_ reason: PauseReason) {
        pauseReasons.insert(reason)
        if state.isActive {
            let seconds: Int
            switch state {
            case .working(let s), .preBreak(let s), .breaking(let s): seconds = s
            default: seconds = remainingSeconds
            }
            wasWorking = !(state == .breaking(remainingSeconds: seconds))
            remainingSeconds = seconds
            timer?.invalidate()
            state = .paused(wasWorking: wasWorking, remainingSeconds: remainingSeconds)
        }
    }

    func removePauseReason(_ reason: PauseReason) {
        pauseReasons.remove(reason)
        if pauseReasons.isEmpty, case .paused(let wasWork, let seconds) = state {
            remainingSeconds = seconds
            if wasWork {
                state = .working(remainingSeconds: remainingSeconds)
            } else {
                state = .breaking(remainingSeconds: remainingSeconds)
            }
            startTimer()
        }
    }

    // MARK: - Private

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        guard case .paused = state else {} // allow ticking unless paused

        if case .paused = state {
            if let until = pausedUntil, Date() >= until {
                removePauseReason(.manual)
                pausedUntil = nil
            }
            return
        }

        remainingSeconds -= 1

        switch state {
        case .working:
            if remainingSeconds <= 0 {
                startBreak()
            } else if remainingSeconds <= settings.preBreakWarningSeconds {
                state = .preBreak(remainingSeconds: remainingSeconds)
            } else {
                state = .working(remainingSeconds: remainingSeconds)
            }

        case .preBreak:
            if remainingSeconds <= 0 {
                startBreak()
            } else {
                state = .preBreak(remainingSeconds: remainingSeconds)
            }

        case .breaking:
            if remainingSeconds <= 0 {
                completeBreak()
            } else {
                state = .breaking(remainingSeconds: remainingSeconds)
            }

        default:
            break
        }

        if settings.smartScheduleEnabled && !settings.shouldShowBreaksNow && !pauseReasons.contains(.schedule) {
            addPauseReason(.schedule)
        } else if settings.smartScheduleEnabled && settings.shouldShowBreaksNow && pauseReasons.contains(.schedule) {
            removePauseReason(.schedule)
        }
    }

    private func startBreak() {
        remainingSeconds = settings.breakDurationSeconds
        breakStartDate = Date()
        state = .breaking(remainingSeconds: remainingSeconds)
        startTimer()

        if settings.soundEnabled {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }

    private func completeBreak() {
        let breakTime = settings.breakDurationSeconds
        settings.updateStats(breaksCompleted: 1, breakTime: breakTime)
        startWorkPeriod()

        if settings.soundEnabled {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.warning)
        }
    }

    private func startWorkPeriod() {
        remainingSeconds = settings.workIntervalSeconds
        state = .working(remainingSeconds: remainingSeconds)
        startTimer()
    }
}
