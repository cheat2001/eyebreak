//
//  ScreenBlurManager.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import AppKit
import SwiftUI

/// Manages the full-screen overlay shown during breaks.
///
/// One overlay window per covered display. Which displays are covered is the
/// user's choice (AppSettings.overlayDisplayMode): every display by default,
/// because an overlay that leaves another screen readable is a break you can
/// simply look past.
class ScreenBlurManager {
    
    static let shared = ScreenBlurManager()

    enum OverlayStyle {
        case blur
        case exercise
    }

    /// Everything needed to rebuild the overlays if the display arrangement
    /// changes while a break is on screen.
    private struct Presentation {
        let duration: Int
        let endDate: Date
        let style: OverlayStyle
        let onSkip: () -> Void
        let onPostpone: ((Int) -> Void)?
    }
    
    private var overlayWindows: [BreakOverlayWindow] = []
    private var presentation: Presentation?
    private var screenObserver: NSObjectProtocol?

    /// Esc presses during the current break, for the emergency exit that
    /// remains when skipping is switched off.
    private var escapePresses = 0
    private let escapePressesForEmergencyExit = 3
    
    private init() {}
    
    // MARK: - Public Methods
    
    func showBreakOverlay(
        duration: Int,
        endDate: Date? = nil,
        style: OverlayStyle,
        onSkip: @escaping () -> Void,
        onPostpone: ((Int) -> Void)? = nil
    ) {
        let presentation = Presentation(
            duration: duration,
            endDate: endDate ?? Date().addingTimeInterval(TimeInterval(duration)),
            style: style,
            onSkip: onSkip,
            onPostpone: onPostpone
        )

        onMain { [weak self] in
            self?.present(presentation)
        }
    }
    
    func hideOverlay() {
        onMain { [weak self] in
            self?.dismiss()
        }
    }

    /// True while a break overlay is on screen.
    var isShowingOverlay: Bool { presentation != nil }
    
    // MARK: - Presenting

    private func present(_ presentation: Presentation) {
        // Generate a new random color theme for this break overlay (if using random color theme)
        AppSettings.shared.regenerateBreakOverlayRandomTheme()

        closeWindows(overlayWindows, animated: false)
        overlayWindows.removeAll()

        self.presentation = presentation
        escapePresses = 0
        buildWindows(animated: true)
        observeScreenChanges()
    }

    private func dismiss() {
        presentation = nil
        stopObservingScreenChanges()

        let windows = overlayWindows
        overlayWindows.removeAll()
        closeWindows(windows, animated: true)
    }

    /// Creates one overlay per covered display for the current presentation.
    private func buildWindows(animated: Bool) {
        guard let presentation else { return }

        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }

        // The display the user is working on: where the pointer is.
        let mouseLocation = NSEvent.mouseLocation
        let activeScreen = screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
            ?? NSScreen.main
            ?? screens[0]

        let covered: [NSScreen]
        switch AppSettings.shared.overlayDisplayMode {
        case .allDisplays:
            covered = screens
        case .activeDisplay:
            covered = [activeScreen]
        }

        let skip: () -> Void = { [onSkip = presentation.onSkip] in
            DispatchQueue.main.async { onSkip() }
        }

        var primaryWindow: BreakOverlayWindow?

        for screen in covered {
            let isPrimary = screen == activeScreen
            let window = makeOverlayWindow(for: screen)
            window.onEscape = { [weak self] in
                guard let self else { return }
                // With skipping off, one stray key press must not end the
                // break, but there always has to be a way out.
                if AppSettings.shared.allowSkippingBreaks {
                    skip()
                } else {
                    self.escapePresses += 1
                    if self.escapePresses >= self.escapePressesForEmergencyExit {
                        skip()
                    }
                }
            }

            // The guided exercise only makes sense where the user is looking;
            // other displays get the plain break screen.
            let view = BreakOverlayView(
                duration: presentation.duration,
                endDate: presentation.endDate,
                style: isPrimary ? presentation.style : .blur,
                isPrimary: isPrimary,
                onSkip: skip,
                onPostpone: isPrimary ? presentation.onPostpone : nil
            )

            let hostingView = FirstMouseHostingView(rootView: view)
            hostingView.frame = NSRect(origin: .zero, size: screen.frame.size)
            hostingView.autoresizingMask = [.width, .height]
            window.contentView = hostingView
            window.setFrame(screen.frame, display: true, animate: false)

            if animated {
                window.alphaValue = 0
            }

            // Shown without activating the app, so the user's Space and
            // frontmost app are left alone.
            window.orderFrontRegardless()
            overlayWindows.append(window)

            if isPrimary {
                primaryWindow = window
            }
        }

        // A non-activating panel can take the keyboard without bringing
        // EyeBreak forward: Esc works at once, and keystrokes stop landing in
        // whatever app is hidden underneath.
        (primaryWindow ?? overlayWindows.first)?.makeKey()

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.35
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                for window in overlayWindows {
                    window.animator().alphaValue = 1
                }
            }
        }
    }

    private func closeWindows(_ windows: [BreakOverlayWindow], animated: Bool) {
        guard !windows.isEmpty else { return }

        let close = {
            for window in windows {
                // Remove content views first to break retain cycles
                window.contentView = nil
                window.orderOut(nil)
                window.close()
            }
        }

        guard animated else {
            close()
            return
        }

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.25
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            for window in windows {
                window.animator().alphaValue = 0
            }
        }, completionHandler: close)
    }

    // MARK: - Display Changes

    /// A display plugged in mid-break must be covered, and one unplugged must
    /// not leave an orphaned window behind; rebuild for the new arrangement.
    private func observeScreenChanges() {
        guard screenObserver == nil else { return }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self, self.presentation != nil else { return }
            self.closeWindows(self.overlayWindows, animated: false)
            self.overlayWindows.removeAll()
            self.buildWindows(animated: false)
        }
    }

    private func stopObservingScreenChanges() {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        screenObserver = nil
    }
    
    // MARK: - Private Methods

    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }
    
    private func makeOverlayWindow(for screen: NSScreen) -> BreakOverlayWindow {
        let window = BreakOverlayWindow(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.maximumWindow)))  // Highest possible level - above everything
        window.backgroundColor = .clear  // Clear background for blur effect
        window.isOpaque = false  // Allow transparency
        window.hasShadow = false
        window.ignoresMouseEvents = false
        // CRITICAL: Use .canJoinAllSpaces to show on ALL desktops simultaneously
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .transient]
        window.acceptsMouseMovedEvents = true
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = false
        window.isFloatingPanel = true
        window.worksWhenModal = true
        
        return window
    }
}

// MARK: - Overlay Window

/// Borderless, non-activating panel for the break overlay.
///
/// Being a non-activating panel is what lets it become key (so it receives
/// Esc) without activating EyeBreak, which would otherwise pull the user off
/// their current Space or full-screen app.
final class BreakOverlayWindow: NSPanel {
    /// Called when the user presses Esc.
    var onEscape: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        // While a break is up the keyboard belongs to the overlay: Esc skips,
        // and nothing else should beep or leak through.
        if event.type == .keyDown {
            if event.keyCode == 53 { // Esc
                onEscape?()
            }
            return
        }
        super.sendEvent(event)
    }
}

/// Hosting view that acts on the first click even when its window is not key,
/// so an overlay on a secondary display responds to a single click.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

// MARK: - Sound Manager

class SoundManager {
    
    static let shared = SoundManager()
    
    enum SoundType {
        case start
        case breakStart
        case breakEnd
        case skip
    }
    
    private init() {}
    
    func playSound(_ type: SoundType) {
        let soundName: NSSound.Name
        
        switch type {
        case .start:
            soundName = .init("Blow")
        case .breakStart:
            soundName = .init("Glass")
        case .breakEnd:
            soundName = .init("Purr")
        case .skip:
            soundName = .init("Tink")
        }
        
        NSSound(named: soundName)?.play()
    }
}
