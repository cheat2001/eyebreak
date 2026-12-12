//
//  BreakOverlayView.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import SwiftUI

struct BreakOverlayView: View {
    let duration: Int
    /// When the break ends. Every display's overlay counts down to the same
    /// instant, so they stay in step with each other and with the timer that
    /// actually ends the break.
    let endDate: Date
    let style: ScreenBlurManager.OverlayStyle
    /// The overlay on the display the user is working on carries the controls;
    /// the others stay quiet.
    let isPrimary: Bool
    let onSkip: () -> Void
    let onPostpone: ((Int) -> Void)?
    
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.94
    @AccessibilityFocusState private var isMessageFocused: Bool
    
    // Get the color theme from settings
    @ObservedObject private var settings = AppSettings.shared
    
    private var currentTheme: ColorTheme {
        settings.breakOverlayTheme
    }

    /// One suggestion per break, so the screen is not identical every time.
    private let tip: String
    
    init(
        duration: Int,
        endDate: Date? = nil,
        style: ScreenBlurManager.OverlayStyle,
        isPrimary: Bool = true,
        onSkip: @escaping () -> Void,
        onPostpone: ((Int) -> Void)? = nil
    ) {
        self.duration = duration
        self.endDate = endDate ?? Date().addingTimeInterval(TimeInterval(duration))
        self.style = style
        self.isPrimary = isPrimary
        self.onSkip = onSkip
        self.onPostpone = onPostpone
        self.tip = Self.tips.randomElement() ?? Self.tips[0]
    }

    private static let tips = [
        "Blink slowly a few times to refresh your eyes",
        "Let your shoulders drop and unclench your jaw",
        "Look out of a window and let your focus drift",
        "Roll your neck gently from side to side",
        "Take a slow, deep breath in — and out",
        "Stand up and stretch if you can"
    ]
    
    var body: some View {
        ZStack {
            // Theme-based background gradient
            currentTheme.backgroundGradient()
                .ignoresSafeArea()
            
            // Background blur
            VisualEffectView(
                material: .hudWindow,
                blendingMode: .behindWindow
            )
            .ignoresSafeArea()
            .opacity(0.8)
            
            // Dimming overlay with theme color
            currentTheme.backgroundColor.opacity(currentTheme.backgroundOpacity * 0.3)
                .ignoresSafeArea()
            
            // The countdown is derived from the clock once a second rather than
            // kept in view state, so nothing here can drift or outlive the break.
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = remainingSeconds(at: context.date)

                VStack(spacing: 40) {
                    Spacer()
                    
                    // Main content based on style
                    switch style {
                    case .blur:
                        standardBreakContent(remaining: remaining)
                    case .exercise:
                        AnimatedEyeExerciseView(remainingSeconds: remaining, totalDuration: duration)
                    }
                    
                    Spacer()
                    
                    if isPrimary {
                        controls
                    }
                }
                .padding(40)
            }
            .opacity(opacity)
            .scaleEffect(scale)
        }
        .contentShape(Rectangle())
        .onAppear {
            startAnimation()
            isMessageFocused = true
        }
        .onTapGesture {
            guard settings.allowSkippingBreaks else { return }
            DispatchQueue.main.async {
                onSkip()
            }
        }
    }
    
    // MARK: - Standard Break Content
    
    private func standardBreakContent(remaining: Int) -> some View {
        VStack(spacing: 32) {
            // Optimized: Simplified icon with minimal animation
            ZStack {
                // Single outer glow ring
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                currentTheme.accentColor.opacity(0.3),
                                currentTheme.accentColor.opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
                    .frame(width: 140, height: 140)
                    .opacity(0.4)
                
                // Main icon with gradient (no animation)
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                currentTheme.accentColor,
                                currentTheme.accentColor.opacity(0.8),
                                currentTheme.backgroundColor
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: currentTheme.accentColor.opacity(0.5), radius: 20)
            }
            
            // Title with gradient
            Text("Time for a Break")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(currentTheme.textGradient())
                .shadow(color: currentTheme.accentColor.opacity(0.3), radius: 10)
                .shadow(color: Color.black.opacity(0.3), radius: 10)
                .accessibilityFocused($isMessageFocused)
            
            if isPrimary {
                VStack(spacing: 12) {
                    Text("Look at something 20 feet away")
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                    
                    Text(tip)
                        .font(.system(size: 16, design: .rounded))
                        .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity))
                }
                .multilineTextAlignment(.center)
                .shadow(color: Color.black.opacity(0.3), radius: 5)
            }
            
            // Enhanced timer display
            timerDisplay(remaining: remaining)
        }
    }
    
    // MARK: - Timer Display
    
    private func timerDisplay(remaining: Int) -> some View {
        let progress = duration > 0 ? CGFloat(remaining) / CGFloat(duration) : 0

        return ZStack {
            // Track
            Circle()
                .stroke(currentTheme.textColor.opacity(0.18), lineWidth: 8)
                .frame(width: 130, height: 130)
            
            // Progress
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    currentTheme.accentColor,
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .frame(width: 130, height: 130)
                .rotationEffect(.degrees(-90))
                .shadow(color: currentTheme.accentColor.opacity(0.5), radius: 10)
                .animation(.linear(duration: 1), value: progress)
            
            // Countdown text
            VStack(spacing: 4) {
                Text(Self.countdownText(remaining))
                    .font(.system(size: remaining >= 60 ? 40 : 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(currentTheme.textGradient())
                    .shadow(color: currentTheme.accentColor.opacity(0.5), radius: 10)
                    .contentTransition(.numericText())
                    .animation(.default, value: remaining)
                
                Text(remaining >= 60 ? "remaining" : "seconds")
                    .font(.caption)
                    .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity))
                    .textCase(.uppercase)
                    .tracking(2)
            }
        }
        .frame(width: 140, height: 140)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(remaining) seconds remaining")
    }

    /// "45" under a minute, "1:30" above it.
    private static func countdownText(_ seconds: Int) -> String {
        seconds >= 60 ? String(format: "%d:%02d", seconds / 60, seconds % 60) : "\(seconds)"
    }
    
    // MARK: - Controls
    
    private var controls: some View {
        VStack(spacing: 16) {
            if let onPostpone, settings.allowSkippingBreaks {
                HStack(spacing: 12) {
                    postponeButton(minutes: 1, action: onPostpone)
                    postponeButton(minutes: 5, action: onPostpone)
                }
            }

            Text(settings.allowSkippingBreaks
                 ? "Press Esc or click anywhere to skip"
                 : "This break can't be skipped. Look away and let your eyes rest.")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity * 0.7))
        }
    }

    private func postponeButton(minutes: Int, action: @escaping (Int) -> Void) -> some View {
        Button {
            action(minutes)
        } label: {
            Label("Postpone \(minutes) min", systemImage: "clock.arrow.circlepath")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(
                    Capsule().fill(currentTheme.textColor.opacity(0.12))
                )
                .overlay(
                    Capsule().stroke(currentTheme.textColor.opacity(0.22), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .help("Come back to this break in \(minutes) minute\(minutes == 1 ? "" : "s")")
    }
    
    // MARK: - Methods

    private func remainingSeconds(at date: Date) -> Int {
        min(duration, max(0, Int(endDate.timeIntervalSince(date).rounded(.up))))
    }
    
    private func startAnimation() {
        withAnimation(.easeOut(duration: 0.45)) {
            opacity = 1
            scale = 1
        }
    }
}

// MARK: - Animated Eye Exercise View

struct AnimatedEyeExerciseView: View {
    let remainingSeconds: Int
    let totalDuration: Int
    
    @State private var currentDirection: ExerciseDirection = .center
    @State private var exercisePhase: Int = 0
    @State private var dotOffset: CGFloat = 0
    @State private var exerciseTimer: Timer?
    @ObservedObject private var settings = AppSettings.shared
    
    private var currentTheme: ColorTheme {
        settings.breakOverlayTheme
    }
    
    enum ExerciseDirection: String {
        case center = "Look at Center"
        case left = "Look Left"
        case right = "Look Right"
        case up = "Look Up"
        case down = "Look Down"
        case topLeft = "Look Top-Left"
        case topRight = "Look Top-Right"
        case bottomLeft = "Look Bottom-Left"
        case bottomRight = "Look Bottom-Right"
        
        var offset: (x: CGFloat, y: CGFloat) {
            switch self {
            case .center: return (0, 0)
            case .left: return (-250, 0)
            case .right: return (250, 0)
            case .up: return (0, -200)
            case .down: return (0, 200)
            case .topLeft: return (-200, -150)
            case .topRight: return (200, -150)
            case .bottomLeft: return (-200, 150)
            case .bottomRight: return (200, 150)
            }
        }
        
        var color: Color {
            switch self {
            case .center: return .white
            case .left, .right: return .blue
            case .up, .down: return .green
            case .topLeft, .topRight, .bottomLeft, .bottomRight: return .purple
            }
        }
        
        var iconName: String {
            switch self {
            case .center: return "circle.fill"
            case .left: return "arrow.left.circle.fill"
            case .right: return "arrow.right.circle.fill"
            case .up: return "arrow.up.circle.fill"
            case .down: return "arrow.down.circle.fill"
            case .topLeft: return "arrow.up.left.circle.fill"
            case .topRight: return "arrow.up.right.circle.fill"
            case .bottomLeft: return "arrow.down.left.circle.fill"
            case .bottomRight: return "arrow.down.right.circle.fill"
            }
        }
    }
    
    let exercisePattern: [ExerciseDirection] = [
        .center, .left, .center, .right,
        .center, .up, .center, .down,
        .center, .topLeft, .center, .topRight,
        .center, .bottomLeft, .center, .bottomRight
    ]
    
    var body: some View {
        VStack(spacing: 40) {
            // Title
            Text("Eye Exercise")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(currentTheme.textGradient())
                .shadow(color: Color.black.opacity(0.3), radius: 10)
            
            // Optimized: Reduced exercise area size to reduce rendering load
            ZStack {
                // Background guide
                Circle()
                    .strokeBorder(currentTheme.textColor.opacity(0.2), lineWidth: 2)
                    .frame(width: 400, height: 400)
                
                // Horizontal guide line
                Rectangle()
                    .fill(currentTheme.textColor.opacity(0.1))
                    .frame(width: 400, height: 2)
                
                // Vertical guide line
                Rectangle()
                    .fill(currentTheme.textColor.opacity(0.1))
                    .frame(width: 2, height: 400)
                
                // Center reference point
                Circle()
                    .fill(currentTheme.textColor.opacity(0.3))
                    .frame(width: 20, height: 20)
                
                // Optimized: Simplified animated moving dot
                ZStack {
                    // Main dot (removed glow effect to improve performance)
                    Circle()
                        .fill(currentDirection.color)
                        .frame(width: 50, height: 50)
                        .shadow(color: currentDirection.color.opacity(0.5), radius: 10)
                    
                    // Icon indicator
                    Image(systemName: currentDirection.iconName)
                        .font(.system(size: 24))
                        .foregroundColor(currentTheme.textColor)
                }
                .offset(x: currentDirection.offset.x * 0.65, y: currentDirection.offset.y * 0.65)
                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: currentDirection)
            }
            .frame(height: 400)
            
            // Direction instruction
            VStack(spacing: 12) {
                Text(currentDirection.rawValue)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(currentDirection.color)
                    .shadow(color: Color.black.opacity(0.3), radius: 10)
                    .animation(.easeInOut(duration: 0.3), value: currentDirection)
                
                Text("Follow the moving dot with your eyes")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
                    .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity * 0.9))
            }
            .padding(20)
            .background(currentTheme.backgroundColor.opacity(0.2))
            .cornerRadius(16)
            
            // Timer countdown
            Text("Break ends in: \(remainingSeconds)s")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(currentTheme.backgroundColor.opacity(0.25))
                .cornerRadius(12)
        }
        .onAppear {
            startExerciseSequence()
        }
        .onDisappear {
            exerciseTimer?.invalidate()
        }
    }
    
    private func startExerciseSequence() {
        // Change direction based on user's configured interval
        let interval = TimeInterval(settings.exerciseIntervalSeconds)
        exerciseTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            exercisePhase = (exercisePhase + 1) % exercisePattern.count
            currentDirection = exercisePattern[exercisePhase]
        }
    }
}

// MARK: - Visual Effect View (for blur)

struct VisualEffectView: NSViewRepresentable {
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

// MARK: - Optimized: Removed AnimatedGradientBackground and FloatingParticlesView to reduce CPU usage
// These heavy animation effects were causing performance issues
