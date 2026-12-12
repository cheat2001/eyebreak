//
//  FloatingBreakWindow.swift
//  EyeBreak
//
//  Created on October 14, 2025.
//

import SwiftUI
import AppKit
import Combine

/// A small, elegant floating window that appears during "Notification Only" breaks
class FloatingBreakWindow: NSWindow {
    
    static var shared: FloatingBreakWindow?
    
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 320),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .floating
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.hasShadow = true
        self.isMovableByWindowBackground = true
        
        // Position in bottom-right corner with padding
        // Appear on the display the user is working on, not always the main one.
        let mouseLocation = NSEvent.mouseLocation
        let activeScreen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) ?? NSScreen.main
        if let screen = activeScreen {
            let screenFrame = screen.visibleFrame
            let x = screenFrame.maxX - 360  // 20px padding (340 + 20)
            let y = screenFrame.minY + 40   // 40px from bottom for better visibility
            self.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }
    
    func show(
        duration: Int,
        endDate: Date? = nil,
        onSkip: @escaping () -> Void,
        onPostpone: ((Int) -> Void)? = nil,
        onComplete: @escaping () -> Void
    ) {
        let contentView = FloatingBreakContentView(
            duration: duration,
            endDate: endDate ?? Date().addingTimeInterval(TimeInterval(duration)),
            onPostpone: onPostpone,
            onSkip: onSkip,
            onComplete: onComplete,
            window: self
        )
        
        self.contentView = NSHostingView(rootView: contentView)
        self.makeKeyAndOrderFront(nil)
        
        // Honour the sound setting like every other cue does.
        if AppSettings.shared.soundEnabled {
            NSSound.beep()
        }
        
        // Animate in
        self.alphaValue = 0
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.3
            self.animator().alphaValue = 1
        })
        
        FloatingBreakWindow.shared = self
    }
    
    func hide() {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.3
            self.animator().alphaValue = 0
        }, completionHandler: {
            self.orderOut(nil)
            // A newer window may have replaced this one while it faded out.
            if FloatingBreakWindow.shared === self {
                FloatingBreakWindow.shared = nil
            }
        })
    }
    
    // Prevent window from becoming key (so it doesn't steal focus)
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - Content View

struct FloatingBreakContentView: View {
    let duration: Int
    /// When the break ends; the countdown is read off the clock so it cannot
    /// drift from the timer that actually ends the break.
    let endDate: Date
    var onPostpone: ((Int) -> Void)? = nil
    let onSkip: () -> Void
    let onComplete: () -> Void
    weak var window: FloatingBreakWindow?

    // Drawn in the break screen's theme, like the full-screen overlay.
    @ObservedObject private var settings = AppSettings.shared

    private var theme: ColorTheme { settings.theme(for: .breakOverlay) }
    private var textColor: Color { theme.textColor.opacity(theme.textOpacity) }
    private var secondaryColor: Color { theme.secondaryTextColor.opacity(theme.secondaryTextOpacity) }
    private var canSkip: Bool { settings.allowSkippingBreaks }
    
    @State private var remainingSeconds: Int
    @State private var timer: Timer?
    @State private var progress: Double = 1.0
    @State private var isHovered: Bool = false
    
    init(
        duration: Int,
        endDate: Date? = nil,
        onPostpone: ((Int) -> Void)? = nil,
        onSkip: @escaping () -> Void,
        onComplete: @escaping () -> Void,
        window: FloatingBreakWindow?
    ) {
        self.onPostpone = onPostpone
        self.duration = duration
        self.endDate = endDate ?? Date().addingTimeInterval(TimeInterval(duration))
        self.onSkip = onSkip
        self.onComplete = onComplete
        self.window = window
        self._remainingSeconds = State(initialValue: duration)
    }
    
    var body: some View {
        VStack(spacing: 14) {
            // Header
            HStack {
                Label("EyeBreak", systemImage: "eye.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(secondaryColor)

                Spacer()

                if canSkip {
                    Button(action: handleSkip) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(textColor.opacity(0.85))
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(textColor.opacity(isHovered ? 0.22 : 0.14)))
                    }
                    .buttonStyle(.plain)
                    .help("Skip this break")
                }
            }

            // Countdown ring
            ZStack {
                Circle()
                    .stroke(textColor.opacity(0.18), lineWidth: 7)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(theme.accentColor, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: progress)

                VStack(spacing: 0) {
                    Text(remainingSeconds >= 60
                         ? String(format: "%d:%02d", remainingSeconds / 60, remainingSeconds % 60)
                         : "\(remainingSeconds)")
                        .font(.system(size: remainingSeconds >= 60 ? 28 : 36, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(textColor)
                        .contentTransition(.numericText())

                    Text(remainingSeconds >= 60 ? "left" : "seconds")
                        .font(.system(size: 10, weight: .medium))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(secondaryColor)
                }
            }
            .frame(width: 112, height: 112)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(remainingSeconds) seconds remaining")

            // Message
            VStack(spacing: 3) {
                Text("Time for a Break")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(textColor)

                Text("Look at something 20 feet away")
                    .font(.system(size: 12))
                    .foregroundStyle(secondaryColor)
            }

            // Actions
            if canSkip {
                HStack(spacing: 8) {
                    if let onPostpone {
                        actionButton("Postpone 5 min") {
                            stopTimer()
                            onPostpone(5)
                        }
                    }

                    actionButton("Skip", action: handleSkip)
                }
            } else {
                Text("This break can't be skipped")
                    .font(.system(size: 11))
                    .foregroundStyle(secondaryColor)
            }
        }
        .padding(18)
        .frame(width: 340, height: 320)
        .background(
            ZStack {
                FloatingWindowBlurView(material: .hudWindow, blendingMode: .behindWindow)
                theme.backgroundGradient()
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
        .onAppear(perform: startTimer)
        .onDisappear(perform: stopTimer)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(textColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(textColor.opacity(0.14)))
                .overlay(Capsule().strokeBorder(textColor.opacity(0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            let remaining = max(0, Int(endDate.timeIntervalSinceNow.rounded(.up)))
            if remaining > 0 {
                remainingSeconds = min(duration, remaining)
                progress = Double(remainingSeconds) / Double(max(1, duration))
            } else {
                stopTimer()
                window?.hide()
                onComplete()
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func handleSkip() {
        // The close and skip buttons do nothing when skipping is switched off.
        guard AppSettings.shared.allowSkippingBreaks else { return }
        stopTimer()
        window?.hide()
        onSkip()
    }
}

// MARK: - Floating Window Blur View (for macOS blur)

struct FloatingWindowBlurView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

// MARK: - Pre-Break Heads-Up

/// A small pill under the menu bar for the last seconds before a break.
///
/// A break that arrives with no warning lands in the middle of a sentence. The
/// pill says it is coming and offers the two things someone might want right
/// then: start it now, or push it back a few minutes.
final class PreBreakHUDController {

    static let shared = PreBreakHUDController()

    private var panel: NSPanel?
    private var cancellable: AnyCancellable?

    private init() {}

    /// Begins following the timer. Call once at launch.
    func start() {
        guard cancellable == nil else { return }
        cancellable = BreakTimerManager.shared.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                if case .preBreak = state, AppSettings.shared.preBreakHeadsUpEnabled {
                    self?.show()
                } else {
                    self?.hide()
                }
            }
    }

    private func show() {
        guard panel == nil else { return }

        let size = NSSize(width: 360, height: 52)
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.contentView = NSHostingView(rootView: PreBreakHUDView())

        // Top centre of the display in use, just below the menu bar.
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) ?? NSScreen.main
        if let visible = screen?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: visible.midX - size.width / 2, y: visible.maxY - size.height - 10))
        }

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.25
            panel.animator().alphaValue = 1
        }

        self.panel = panel
    }

    private func hide() {
        guard let panel else { return }
        self.panel = nil

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            panel.animator().alphaValue = 0
        }, completionHandler: {
            panel.contentView = nil
            panel.orderOut(nil)
            panel.close()
        })
    }
}

struct PreBreakHUDView: View {
    @ObservedObject private var timerManager = BreakTimerManager.shared
    @ObservedObject private var settings = AppSettings.shared

    private var theme: ColorTheme { settings.theme(for: .breakOverlay) }
    private var textColor: Color { theme.textColor.opacity(theme.textOpacity) }

    private var seconds: Int {
        if case .preBreak(let seconds) = timerManager.state { return seconds }
        return 0
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "eye.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.accentColor)

            Text("Break in \(String(format: "%d:%02d", seconds / 60, seconds % 60))")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(textColor)
                .contentTransition(.numericText())
                .animation(.default, value: seconds)

            Spacer(minLength: 8)

            if settings.allowSkippingBreaks {
                pillButton("Postpone") {
                    timerManager.postponeBreak(minutes: 5)
                }
                .help("Push this break back five minutes")
            }

            pillButton("Start Now") {
                timerManager.takeBreakNow()
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .frame(width: 360, height: 52)
        .background(
            ZStack {
                FloatingWindowBlurView(material: .hudWindow, blendingMode: .behindWindow)
                theme.backgroundGradient()
            }
        )
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Break starting in \(seconds) seconds")
    }

    private func pillButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(textColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(textColor.opacity(0.16)))
        }
        .buttonStyle(.plain)
    }
}
