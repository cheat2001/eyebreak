//
//  StatusBarController.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import AppKit
import SwiftUI
import Combine

class StatusBarController: NSObject, ObservableObject, NSMenuDelegate {
    private(set) var statusItem: NSStatusItem?
    private var cancellables = Set<AnyCancellable>()
    private var timerManager = BreakTimerManager.shared
    private let settings = AppSettings.shared

    /// The status line at the top of the menu, kept so it can keep counting
    /// down while the menu is open.
    private weak var statusLineItem: NSMenuItem?

    override init() {
        super.init()
        // Setup status bar synchronously on main thread
        if Thread.isMainThread {
            self.setupStatusBar()
        } else {
            DispatchQueue.main.sync {
                self.setupStatusBar()
            }
        }

        // Subscribe to timer state changes to update menu bar text
        setupTimerObserver()
    }

    // MARK: - Timer Observer

    private func setupTimerObserver() {
        timerManager.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.updateMenuBarText(for: state)
            }
            .store(in: &cancellables)

        // The pause reason and the "show countdown" setting change what is
        // shown without the timer state itself changing.
        Publishers.Merge(
            timerManager.$pauseReasons.map { _ in () },
            settings.objectWillChange.map { _ in () }
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] in
            guard let self else { return }
            self.updateMenuBarText(for: self.timerManager.state)
        }
        .store(in: &cancellables)
    }

    private func updateMenuBarText(for state: TimerState) {
        guard let button = statusItem?.button else { return }

        let iconName: String
        switch state {
        case .idle:
            iconName = "eye"
        case .working, .preBreak:
            iconName = "eye.fill"
        case .breaking:
            iconName = "eye.slash.fill"
        case .paused:
            iconName = "pause.circle"
        }

        let icon = NSImage(systemSymbolName: iconName, accessibilityDescription: "EyeBreak")
        icon?.isTemplate = true

        // Apply configuration for menu bar appropriate sizing
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium, scale: .small)
        let configuredIcon = icon?.withSymbolConfiguration(config)

        // A frozen number next to a pause icon reads like a stuck countdown,
        // so the time is only shown while it is actually running.
        let timeText: String
        switch state {
        case .working(let seconds), .preBreak(let seconds), .breaking(let seconds):
            timeText = settings.showMenuBarCountdown ? formatTimeCompact(seconds) : ""
        case .idle, .paused:
            timeText = ""
        }

        // Update button
        button.image = configuredIcon

        if timeText.isEmpty {
            button.imagePosition = .imageOnly
            button.title = ""
            button.attributedTitle = NSAttributedString(string: "")
        } else {
            button.imagePosition = .imageLeading

            // Style the title
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
                .foregroundColor: NSColor.labelColor
            ]
            button.attributedTitle = NSAttributedString(string: " \(timeText)", attributes: attributes)
        }

        // Update tooltip
        button.toolTip = "EyeBreak - \(statusLine(for: state))"

        // Keep the open menu's status line live.
        statusLineItem?.title = statusLine(for: state)
    }

    private func formatTimeCompact(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// One line saying what the timer is doing right now.
    private func statusLine(for state: TimerState) -> String {
        switch state {
        case .idle:
            return "Timer is off"
        case .working(let seconds), .preBreak(let seconds):
            return "Next break in \(formatTimeCompact(seconds))"
        case .breaking(let seconds):
            return "On a break - \(formatTimeCompact(seconds)) left"
        case .paused:
            return timerManager.statusText
        }
    }

    private var todayLine: String {
        let stats = settings.getTodayStats()
        let taken = "\(stats.breaksCompleted) of \(settings.dailyBreakGoal) breaks today"
        return stats.breaksSkipped > 0 ? "\(taken), \(stats.breaksSkipped) skipped" : taken
    }
    
    private func setupStatusBar() {
        
        // Create status bar item - try VARIABLE length first
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        guard let item = statusItem else {
            return
        }
        
        
        guard let button = item.button else {
            return
        }
        
        // Set clean, simple icon
        if let icon = NSImage(systemSymbolName: "eye.fill", accessibilityDescription: "EyeBreak") {
            icon.isTemplate = true
            
            // Apply configuration for menu bar appropriate sizing
            let config = NSImage.SymbolConfiguration(pointSize: 16, weight: .regular, scale: .small)
            let configuredIcon = icon.withSymbolConfiguration(config)
            
            button.image = configuredIcon
            button.imagePosition = .imageOnly
        }
        
        button.toolTip = "EyeBreak - Eye Care Reminders"
        button.appearsDisabled = false
        
        // Force button to be visible
        button.isHidden = false
        
        
        // Make status item visible and persistent
        item.isVisible = true
        item.behavior = []  // Empty behavior = non-removable by user
        item.autosaveName = "EyeBreakStatusItem" // Persist across launches
        
        // The menu is rebuilt each time it opens (see menuNeedsUpdate), so it
        // always offers exactly the actions that make sense right now.
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        item.menu = menu
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let state = timerManager.state

        // Status
        let statusLine = infoItem(statusLine(for: state))
        menu.addItem(statusLine)
        statusLineItem = statusLine
        if state != .idle {
            menu.addItem(infoItem(todayLine))
        }

        menu.addItem(.separator())

        // Timer controls: only what applies to the current state
        switch state {
        case .idle:
            menu.addItem(item("Start Timer", #selector(startTimer), key: "s", modifiers: [.command, .shift], symbol: "play.fill"))
        case .paused:
            menu.addItem(item("Resume", #selector(resumeTimer), symbol: "play.fill"))
        case .working, .preBreak, .breaking:
            menu.addItem(item("Pause", #selector(pauseTimer), symbol: "pause.fill"))
        }

        if state != .idle {
            let pauseFor = item("Pause For", nil, symbol: "moon.zzz")
            let submenu = NSMenu()
            for duration in PauseDuration.allCases where duration != .indefinitely {
                let entry = item(duration.title, #selector(pauseForDuration(_:)))
                entry.representedObject = duration
                submenu.addItem(entry)
            }
            pauseFor.submenu = submenu
            menu.addItem(pauseFor)
        }

        menu.addItem(.separator())

        let canSkip = settings.allowSkippingBreaks

        if case .breaking = state {
            if canSkip {
                menu.addItem(item("Skip Break", #selector(skipBreak), symbol: "forward.end.fill"))
            }
        } else {
            menu.addItem(item("Take Break Now", #selector(takeBreak), key: "b", modifiers: [.command, .shift], symbol: "eye.slash"))
        }

        switch state {
        case .working where canSkip, .preBreak where canSkip, .breaking where canSkip:
            let postpone = item("Postpone Break", nil, symbol: "clock.arrow.circlepath")
            let submenu = NSMenu()
            for minutes in [1, 5, 15] {
                let entry = item(minutes == 1 ? "1 Minute" : "\(minutes) Minutes", #selector(postponeBreak(_:)))
                entry.tag = minutes
                submenu.addItem(entry)
            }
            postpone.submenu = submenu
            menu.addItem(postpone)
        default:
            break
        }

        if state != .idle {
            menu.addItem(item("Stop Timer", #selector(stopTimer), key: "x", modifiers: [.command, .shift], symbol: "stop.fill"))
        }

        menu.addItem(.separator())

        // Reminders
        menu.addItem(item("Show Reminder", #selector(showReminder), key: "r", modifiers: [.command, .shift], symbol: "sparkles"))
        menu.addItem(item("Show Water Reminder", #selector(showWaterReminder), key: "w", modifiers: [.command, .shift], symbol: "drop"))

        menu.addItem(.separator())

        menu.addItem(item("Settings...", #selector(openSettings), key: ",", symbol: "gearshape"))
        menu.addItem(item("Check for Updates...", #selector(checkForUpdates), symbol: "arrow.down.circle"))

        menu.addItem(.separator())

        menu.addItem(item("Quit EyeBreak", #selector(quit), key: "q"))
    }

    func menuDidClose(_ menu: NSMenu) {
        statusLineItem = nil
    }

    private func item(
        _ title: String,
        _ action: Selector?,
        key: String = "",
        modifiers: NSEvent.ModifierFlags = [.command],
        symbol: String? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = self
        if let symbol {
            item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        }
        return item
    }

    /// A non-interactive line of information.
    private func infoItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
    
    @objc func openSettings() {
        
        // Check if settings window already exists
        var settingsWindowExists = false
        for window in NSApp.windows {
            if window.title == "EyeBreak Settings" {
                // Window exists, just bring it to front
                window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
                settingsWindowExists = true
                break
            }
        }
        
        // If no settings window exists, open a new one using the SwiftUI Window API
        if !settingsWindowExists {
            // Use NSWorkspace to open the window via the app's URL scheme or environment
            // This will trigger the SwiftUI Window("settings") to open
            NSApp.activate(ignoringOtherApps: true)
            
            // Create the settings window through SwiftUI Window scene
            let settingsView = SettingsView()
                .environmentObject(BreakTimerManager.shared)
                .environmentObject(AppSettings.shared)
            
            let hostingController = NSHostingController(rootView: settingsView)
            let window = NSWindow(contentViewController: hostingController)
            window.title = "EyeBreak Settings"
            window.setContentSize(NSSize(width: 700, height: 600))
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.center()
            window.isReleasedWhenClosed = false
            
            window.makeKeyAndOrderFront(nil)
        }
    }
    
    @objc private func startTimer() {
        BreakTimerManager.shared.start()
    }

    @objc private func pauseTimer() {
        BreakTimerManager.shared.pause(for: .indefinitely)
    }

    @objc private func resumeTimer() {
        BreakTimerManager.shared.resume()
    }

    @objc private func pauseForDuration(_ sender: NSMenuItem) {
        guard let duration = sender.representedObject as? PauseDuration else { return }
        BreakTimerManager.shared.pause(for: duration)
    }
    
    @objc private func takeBreak() {
        BreakTimerManager.shared.takeBreakNow()
    }

    @objc private func skipBreak() {
        BreakTimerManager.shared.skipBreak()
    }

    @objc private func postponeBreak(_ sender: NSMenuItem) {
        BreakTimerManager.shared.postponeBreak(minutes: sender.tag)
    }
    
    @objc private func stopTimer() {
        BreakTimerManager.shared.stop()
    }
    
    @objc private func showReminder() {
        AmbientReminderManager.shared.showAmbientReminder()
    }
    
    @objc private func showWaterReminder() {
        WaterReminderManager.shared.showWaterReminderNow()
    }

    @MainActor @objc private func checkForUpdates() {
        UpdateChecker.shared.checkForUpdates()
    }
    
    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
