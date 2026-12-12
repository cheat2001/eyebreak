//
//  BreakTimerManager.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import Foundation
import Combine
import AppKit

/// Manages the core timer logic for work/break cycles
class BreakTimerManager: ObservableObject {

    // MARK: - Singleton

    static let shared = BreakTimerManager()

    // MARK: - Published Properties

    @Published var state: TimerState = .idle
    @Published var settings = AppSettings.shared

    /// Every reason the timer is currently paused for. The timer only resumes
    /// once this is empty, so overlapping sources cannot resume on each other's
    /// behalf (see PauseReason).
    @Published private(set) var pauseReasons: Set<PauseReason> = []

    /// When a timed manual pause ("Pause for 30 minutes") lifts, if one is active.
    @Published private(set) var pausedUntil: Date?

    // MARK: - Private Properties

    private var timer: Timer?
    private var remainingSeconds: Int = 0

    /// Wall-clock end of the current phase. The countdown is derived from this
    /// rather than counted down tick by tick, so a late or coalesced timer
    /// firing can never stretch a work interval or a break.
    private var phaseEndDate: Date?

    private var idleDetector: IdleDetector?
    private var meetingDetector: MeetingDetector?
    private var conditionsTimer: Timer?
    private var manualPauseTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    /// True for a break the user asked for (Take Break Now). Automatic pause
    /// sources never cut such a break short, and it ignores the Smart Schedule.
    private var isUserInitiatedBreak = false

    /// When the screen was locked, asleep or showing the screen saver: the
    /// reasons that mean nobody is looking at it.
    private var awaySince: Date?

    /// Set when the user comes back after being away for at least a break's
    /// length. The next resume starts a fresh interval instead of carrying on
    /// with the old countdown, which would interrupt them moments after they
    /// sat back down.
    private var pendingNaturalBreak = false

    private static let awayReasons: Set<PauseReason> = [.systemSleep, .screenLocked, .screenSaver]

    /// How often slow-changing conditions (the Smart Schedule) are re-checked.
    private let conditionsInterval: TimeInterval = 15

    // MARK: - Initialization

    private init() {
        setupIdleDetection()
        setupMeetingDetection()
        setupWorkspaceNotifications()
    }

    deinit {
        stop()
    }

    // MARK: - Public Methods

    /// Start the timer from idle state
    func start() {
        guard state == .idle else { return }

        beginWorkInterval()
        startConditionsTimer()

        if settings.soundEnabled {
            SoundManager.shared.playSound(.start)
        }

        // Starting outside work hours should say so straight away, not after
        // the first tick.
        refreshScheduleReason()
    }

    /// Stop the timer and return to idle
    func stop() {
        let wasBreaking: Bool
        if case .breaking = state { wasBreaking = true } else { wasBreaking = false }

        invalidateTimer()
        conditionsTimer?.invalidate()
        conditionsTimer = nil
        cancelManualPauseTimer()
        state = .idle
        idleDetector?.stop()
        meetingDetector?.stop()
        pauseReasons.removeAll()
        isUserInitiatedBreak = false
        awaySince = nil
        pendingNaturalBreak = false

        if wasBreaking {
            hideBreakUI()
        }

        NotificationManager.shared.cancelAllNotifications()
    }

    /// Trigger an immediate break
    func takeBreakNow() {
        // Don't start a new break if already breaking
        if case .breaking = state {
            return
        }

        // Check if Smart Schedule allows breaks now
        if settings.smartScheduleEnabled && !settings.shouldShowBreaksNow {
            showOutsideWorkHoursAlert()
            return
        }

        beginUserInitiatedBreak()
    }

    /// Force a break even if outside work hours (from alert "Take Break Anyway")
    func forceBreakNow() {
        // Don't start a new break if already breaking
        if case .breaking = state {
            return
        }

        beginUserInitiatedBreak()
    }

    /// Skip the current break (discouraged!)
    func skipBreak() {
        guard case .breaking = state else { return }
        isUserInitiatedBreak = false

        settings.updateStats(breaksSkipped: 1)
        finishBreak(countAsCompleted: false)

        if settings.soundEnabled {
            SoundManager.shared.playSound(.skip)
        }
    }

    /// Put the current or upcoming break off for a few minutes.
    ///
    /// During a break, the break goes away and returns in `minutes`. Before
    /// one, the countdown is pushed back by `minutes`. Not counted as skipped:
    /// the break still happens, just not on top of whatever needs finishing.
    func postponeBreak(minutes: Int) {
        // Postponing is a soft skip; it goes when skipping does.
        guard settings.allowSkippingBreaks else { return }

        let delay = max(1, minutes) * 60
        let seconds: Int

        switch state {
        case .breaking:
            hideBreakUI()
            seconds = delay
        case .preBreak, .working:
            syncRemainingSeconds()
            seconds = remainingSeconds + delay
        default:
            return
        }

        isUserInitiatedBreak = false
        NotificationManager.shared.cancelAllNotifications()
        beginWorkInterval(seconds: seconds)
    }

    /// Pause the timer, recording why.
    ///
    /// Safe to call repeatedly and while already paused: the reason is simply
    /// added to the set. That matters because sources overlap — going idle
    /// during a meeting must not discard the meeting reason.
    func pause(reason: PauseReason = .manual) {
        // Nothing to pause when the timer isn't running at all.
        guard state != .idle else { return }

        pauseReasons.insert(reason)

        if Self.awayReasons.contains(reason), awaySince == nil {
            awaySince = Date()
        }

        switch state {
        case .working, .preBreak:
            freeze()

        case .breaking:
            if reason == .manual {
                // An explicit Pause during a break ends it; that is a skip.
                settings.updateStats(breaksSkipped: 1)
                finishBreak(countAsCompleted: false)
            } else if reason == .idle || isUserInitiatedBreak {
                // Stepping away is what a break is for, and a break the user
                // asked for is theirs to finish. The reason stays recorded and
                // takes effect when the break ends.
            } else {
                // A meeting started, the screen locked, the Mac slept: the
                // overlay has no business staying up. Neither skipped nor
                // completed.
                finishBreak(countAsCompleted: false)
            }

        case .paused, .idle:
            break
        }
    }

    /// Pause manually for a set length of time, or until resumed.
    func pause(for duration: PauseDuration) {
        guard state != .idle else { return }

        cancelManualPauseTimer()
        pause(reason: .manual)

        guard let endDate = duration.endDate() else { return }
        pausedUntil = endDate

        let timer = Timer(fire: endDate, interval: 0, repeats: false) { [weak self] _ in
            self?.timedPauseDidEnd()
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        manualPauseTimer = timer
    }

    /// A timed pause ran out. Unlike pressing Resume, this lifts only the manual
    /// reason: if a meeting is still going, the timer stays paused for it.
    private func timedPauseDidEnd() {
        cancelManualPauseTimer()
        pauseReasons.remove(.manual)
        resumeIfClear()
    }

    /// Clear one reason. The timer resumes only when no reasons remain, so
    /// unlocking the screen cannot restart the timer while a meeting is still
    /// in progress.
    func resume(reason: PauseReason = .manual) {
        pauseReasons.remove(reason)

        // Back at the screen: was that long enough to count as a break?
        if let awaySince, pauseReasons.isDisjoint(with: Self.awayReasons) {
            let away = Date().timeIntervalSince(awaySince)
            self.awaySince = nil
            if settings.countAwayAsBreak, away >= TimeInterval(settings.breakDurationSeconds) {
                pendingNaturalBreak = true
            }
        }

        // A manual Resume is an explicit instruction, so it also clears any
        // automatic reason that is no longer true. Reasons that still hold
        // will re-assert themselves on the next poll.
        if reason == .manual {
            pauseReasons.removeAll()
            cancelManualPauseTimer()
        }

        resumeIfClear()
    }

    private func resumeIfClear() {
        guard pauseReasons.isEmpty else { return }
        guard case .paused(_, let seconds) = state else { return }

        if pendingNaturalBreak {
            // Time away from the screen was the break. Count it and start over.
            pendingNaturalBreak = false
            settings.updateStats(breaksCompleted: 1, breakTime: settings.breakDurationSeconds)
            beginWorkInterval()
            return
        }

        // A pause always holds a work interval: breaks are ended, not frozen.
        beginWorkInterval(seconds: seconds)
    }

    /// The most relevant reason to show the user, when paused for several.
    var primaryPauseReason: PauseReason? {
        for reason in [PauseReason.manual, .meeting, .schedule, .screenLocked, .screenSaver, .systemSleep, .idle]
        where pauseReasons.contains(reason) {
            return reason
        }
        return pauseReasons.first
    }

    /// One line describing what the timer is doing, including why it is paused.
    var statusText: String {
        guard case .paused(_, let seconds) = state else { return state.displayText }

        if let pausedUntil, primaryPauseReason == .manual {
            return "Paused until \(Self.clockFormatter.string(from: pausedUntil))"
        }
        let reason = primaryPauseReason ?? .manual
        let remaining = String(format: "%d:%02d", seconds / 60, seconds % 60)
        return "\(reason.displayText) (\(remaining) left)"
    }

    private static let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    // MARK: - Phases

    /// Starts (or restarts) a work interval and its countdown.
    private func beginWorkInterval(seconds: Int? = nil) {
        let seconds = seconds ?? settings.workIntervalSeconds
        remainingSeconds = seconds
        phaseEndDate = Date().addingTimeInterval(TimeInterval(seconds))
        state = seconds <= settings.preBreakWarningSeconds && seconds < settings.workIntervalSeconds
            ? .preBreak(remainingSeconds: seconds)
            : .working(remainingSeconds: seconds)
        startTimer()
    }

    private func beginUserInitiatedBreak() {
        stop()
        isUserInitiatedBreak = true
        startConditionsTimer()
        beginBreak(notify: false)
    }

    private func beginBreak(notify: Bool) {
        let duration = settings.breakDurationSeconds
        remainingSeconds = duration
        let endDate = Date().addingTimeInterval(TimeInterval(duration))
        phaseEndDate = endDate
        state = .breaking(remainingSeconds: duration)
        startTimer()

        showBreakUI(endDate: endDate)

        if settings.soundEnabled {
            SoundManager.shared.playSound(.breakStart)
        }

        if notify {
            NotificationManager.shared.sendBreakStartNotification()
        }
    }

    /// Takes the break off screen and moves on to the next work interval, or
    /// straight into a pause if something asked for one during the break.
    private func finishBreak(countAsCompleted: Bool) {
        isUserInitiatedBreak = false

        if countAsCompleted {
            settings.updateStats(breaksCompleted: 1, breakTime: settings.breakDurationSeconds)
        }

        hideBreakUI()
        refreshScheduleReason(apply: false)

        if pauseReasons.isEmpty {
            beginWorkInterval()
        } else {
            invalidateTimer()
            remainingSeconds = settings.workIntervalSeconds
            state = .paused(wasWorking: true, remainingSeconds: remainingSeconds)
        }

        if countAsCompleted {
            if settings.soundEnabled {
                SoundManager.shared.playSound(.breakEnd)
            }
            NotificationManager.shared.sendBreakCompleteNotification()
        }
    }

    /// Stops the countdown where it is and enters the paused state.
    private func freeze() {
        syncRemainingSeconds()
        invalidateTimer()
        state = .paused(wasWorking: true, remainingSeconds: max(1, remainingSeconds))
    }

    // MARK: - Timer

    private func startTimer() {
        invalidateTimer(keepingPhase: true)

        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        // The countdown is date-based, so a little slack costs no accuracy and
        // lets the system coalesce wake-ups.
        timer.tolerance = 0.1
        // .common keeps the countdown moving while a menu is open or a slider
        // is being dragged.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        // Start idle detection if enabled
        if settings.idleDetectionEnabled {
            idleDetector?.start()
        }

        syncMeetingDetection()
    }

    private func invalidateTimer(keepingPhase: Bool = false) {
        timer?.invalidate()
        timer = nil
        if !keepingPhase {
            phaseEndDate = nil
        }
    }

    private func syncRemainingSeconds() {
        guard let phaseEndDate else { return }
        remainingSeconds = max(0, Int(phaseEndDate.timeIntervalSinceNow.rounded(.up)))
    }

    private func tick() {
        syncRemainingSeconds()

        // Smart Schedule: hold everything outside work hours, except a break
        // the user explicitly asked for.
        if !isUserInitiatedBreak && !settings.shouldShowBreaksNow {
            pause(reason: .schedule)
            return
        }

        switch state {
        case .working(let seconds):
            if remainingSeconds <= 0 {
                beginBreak(notify: true)
            } else if remainingSeconds <= settings.preBreakWarningSeconds && seconds > settings.preBreakWarningSeconds {
                // Transition to pre-break warning
                state = .preBreak(remainingSeconds: remainingSeconds)
                // The heads-up pill says the same thing more usefully; the
                // notification is only for people who switched the pill off.
                if !settings.preBreakHeadsUpEnabled {
                    NotificationManager.shared.sendPreBreakNotification(seconds: remainingSeconds)
                }
            } else if seconds != remainingSeconds {
                state = .working(remainingSeconds: remainingSeconds)
            }

        case .preBreak(let seconds):
            if remainingSeconds <= 0 {
                beginBreak(notify: true)
            } else if seconds != remainingSeconds {
                state = .preBreak(remainingSeconds: remainingSeconds)
            }

        case .breaking(let seconds):
            if remainingSeconds <= 0 {
                finishBreak(countAsCompleted: true)
            } else if seconds != remainingSeconds {
                state = .breaking(remainingSeconds: remainingSeconds)
            }

        default:
            break
        }
    }

    // MARK: - Break UI

    private func showBreakUI(endDate: Date) {
        let duration = settings.breakDurationSeconds
        let onSkip: () -> Void = { [weak self] in self?.skipBreak() }
        let onPostpone: (Int) -> Void = { [weak self] minutes in self?.postponeBreak(minutes: minutes) }

        switch settings.breakStyle {
        case .blurScreen, .eyeExercise:
            ScreenBlurManager.shared.showBreakOverlay(
                duration: duration,
                endDate: endDate,
                style: settings.breakStyle == .eyeExercise ? .exercise : .blur,
                onSkip: onSkip,
                onPostpone: onPostpone
            )
        case .notificationOnly:
            // The timer above ends the break and takes the window down; the
            // window only needs to report a skip.
            FloatingBreakWindow().show(
                duration: duration,
                endDate: endDate,
                onSkip: onSkip,
                onPostpone: onPostpone,
                onComplete: {}
            )
        }
    }

    private func hideBreakUI() {
        ScreenBlurManager.shared.hideOverlay()
        FloatingBreakWindow.shared?.hide()
    }

    // MARK: - Manual Pause

    private func cancelManualPauseTimer() {
        manualPauseTimer?.invalidate()
        manualPauseTimer = nil
        if pausedUntil != nil {
            pausedUntil = nil
        }
    }

    // MARK: - Smart Schedule

    private func startConditionsTimer() {
        conditionsTimer?.invalidate()
        let timer = Timer(timeInterval: conditionsInterval, repeats: true) { [weak self] _ in
            self?.refreshScheduleReason()
        }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        conditionsTimer = timer
    }

    /// Brings the `.schedule` pause reason in line with the Smart Schedule.
    ///
    /// Runs on a slow timer as well as on every tick, because a paused timer
    /// does not tick: without it, reminders paused at 5pm would never come back
    /// at 9am.
    private func refreshScheduleReason(apply: Bool = true) {
        let outsideHours = !settings.shouldShowBreaksNow

        if outsideHours {
            if apply {
                if !isUserInitiatedBreak { pause(reason: .schedule) }
            } else {
                pauseReasons.insert(.schedule)
            }
        } else if pauseReasons.contains(.schedule) {
            if apply {
                resume(reason: .schedule)
            } else {
                pauseReasons.remove(.schedule)
            }
        }
    }

    // MARK: - Idle Detection Setup

    private func setupIdleDetection() {
        // Read the threshold live, so changing it in Settings takes effect
        // without a relaunch.
        idleDetector = IdleDetector(threshold: { [weak self] in
            TimeInterval(self?.settings.idleThresholdSeconds ?? 300)
        })

        idleDetector?.onIdleStateChanged = { [weak self] isIdle in
            guard let self = self else { return }

            // The detector keeps running after the setting is switched off;
            // make sure a stale idle pause never outlives the setting.
            guard self.settings.idleDetectionEnabled else {
                self.resume(reason: .idle)
                return
            }

            if isIdle {
                let wasRunning = self.state.isActive
                self.pause(reason: .idle)
                if wasRunning, case .paused = self.state {
                    NotificationManager.shared.sendIdlePausedNotification()
                }
            } else {
                // User returned; only lifts the idle reason
                self.resume(reason: .idle)
            }
        }
    }

    // MARK: - Meeting Detection Setup

    private func setupMeetingDetection() {
        meetingDetector = MeetingDetector()
        meetingDetector?.onMeetingStateChanged = { [weak self] isInMeeting in
            guard let self else { return }
            if isInMeeting {
                self.pause(reason: .meeting)
            } else {
                self.resume(reason: .meeting)
            }
        }
    }

    /// Starts or stops meeting detection to match the current setting. Called
    /// when the timer starts and whenever the setting is toggled, so enabling it
    /// mid-session takes effect immediately.
    func syncMeetingDetection() {
        guard let detector = meetingDetector else { return }
        if settings.pauseDuringMeetings && state != .idle {
            if !detector.isRunning { detector.start() }
        } else if detector.isRunning {
            detector.stop()
        }
    }

    // MARK: - Screen Lock and Sleep Handling

    /// Sets up system notifications to automatically pause/resume timer during sleep and screen lock
    private func setupWorkspaceNotifications() {
        // Mac sleep events
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.willSleepNotification)
            .sink { [weak self] _ in
                self?.pause(reason: .systemSleep)
            }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in
                self?.resume(reason: .systemSleep)
            }
            .store(in: &cancellables)

        // Screen lock events
        let notificationCenter = DistributedNotificationCenter.default()

        notificationCenter.addObserver(
            forName: NSNotification.Name("com.apple.screenIsLocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.pause(reason: .screenLocked)
        }

        notificationCenter.addObserver(
            forName: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.resume(reason: .screenLocked)
        }

        // Screen saver events (treated same as screen lock)
        notificationCenter.addObserver(
            forName: NSNotification.Name("com.apple.screensaver.didstart"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.pause(reason: .screenSaver)
        }

        notificationCenter.addObserver(
            forName: NSNotification.Name("com.apple.screensaver.didstop"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.resume(reason: .screenSaver)
        }
    }

    // MARK: - Smart Schedule Alert

    private func showOutsideWorkHoursAlert() {
        let alert = NSAlert()
        alert.messageText = "Outside Work Hours"
        alert.informativeText = "Your Smart Schedule is active and breaks are currently paused.\n\nWork Hours: \(settings.timeString(from: settings.workHoursStart)) - \(settings.timeString(from: settings.workHoursEnd))\n\nWould you like to take a break anyway or adjust your schedule?"
        alert.alertStyle = .informational
        alert.icon = NSImage(systemSymbolName: "clock.badge.exclamationmark", accessibilityDescription: "Schedule")

        alert.addButton(withTitle: "Take Break Anyway")
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()

        switch response {
        case .alertFirstButtonReturn:
            // Take break anyway - use forceBreakNow method
            forceBreakNow()
        case .alertSecondButtonReturn:
            // Open settings
            NotificationCenter.default.post(name: NSNotification.Name("OpenSettings"), object: nil)
        default:
            break
        }
    }
}
