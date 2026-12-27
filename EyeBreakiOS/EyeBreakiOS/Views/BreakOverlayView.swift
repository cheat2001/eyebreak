import SwiftUI

struct BreakOverlayView: View {
    let duration: Int
    let endDate: Date
    let style: OverlayStyle
    let onSkip: () -> Void
    let onPostpone: ((Int) -> Void)?

    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.94
    @ObservedObject private var settings = AppSettings.shared

    enum OverlayStyle {
        case blur
        case exercise
    }

    private var currentTheme: ColorTheme { settings.breakOverlayTheme }
    private let tip: String

    init(
        duration: Int,
        endDate: Date? = nil,
        style: OverlayStyle,
        onSkip: @escaping () -> Void,
        onPostpone: ((Int) -> Void)? = nil
    ) {
        self.duration = duration
        self.endDate = endDate ?? Date().addingTimeInterval(TimeInterval(duration))
        self.style = style
        self.onSkip = onSkip
        self.onPostpone = onPostpone
        self.tip = Self.tips.randomElement() ?? Self.tips[0]
    }

    private static let tips = [
        "Blink slowly a few times to refresh your eyes",
        "Let your shoulders drop and unclench your jaw",
        "Look out of a window and let your focus drift",
        "Roll your neck gently from side to side",
        "Take a slow, deep breath in -- and out",
        "Stand up and stretch if you can",
    ]

    var body: some View {
        ZStack {
            currentTheme.backgroundGradient()
                .ignoresSafeArea()

            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .opacity(0.6)

            currentTheme.backgroundColor.opacity(currentTheme.backgroundOpacity * 0.3)
                .ignoresSafeArea()

            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = remainingSeconds(at: context.date)

                VStack(spacing: 32) {
                    Spacer()

                    switch style {
                    case .blur:
                        standardBreakContent(remaining: remaining)
                    case .exercise:
                        AnimatedEyeExerciseView(remainingSeconds: remaining, totalDuration: duration)
                    }

                    Spacer()

                    controls
                }
                .padding(32)
            }
            .opacity(opacity)
            .scaleEffect(scale)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.45)) {
                opacity = 1
                scale = 1
            }
        }
        .statusBarHidden()
    }

    // MARK: - Standard Break Content

    private func standardBreakContent(remaining: Int) -> some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [currentTheme.accentColor.opacity(0.3), currentTheme.accentColor.opacity(0.2)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
                    .frame(width: 120, height: 120)
                    .opacity(0.4)

                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [currentTheme.accentColor, currentTheme.accentColor.opacity(0.8), currentTheme.backgroundColor],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: currentTheme.accentColor.opacity(0.5), radius: 20)
            }

            Text("Time for a Break")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(currentTheme.textGradient())
                .shadow(color: currentTheme.accentColor.opacity(0.3), radius: 10)
                .shadow(color: Color.black.opacity(0.3), radius: 10)

            VStack(spacing: 8) {
                Text("Look at something 20 feet away")
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))

                Text(tip)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity))
            }
            .multilineTextAlignment(.center)
            .shadow(color: Color.black.opacity(0.3), radius: 5)

            timerDisplay(remaining: remaining)
        }
    }

    // MARK: - Timer Display

    private func timerDisplay(remaining: Int) -> some View {
        let progress = duration > 0 ? CGFloat(remaining) / CGFloat(duration) : 0

        return ZStack {
            Circle()
                .stroke(currentTheme.textColor.opacity(0.18), lineWidth: 6)
                .frame(width: 110, height: 110)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(currentTheme.accentColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .frame(width: 110, height: 110)
                .rotationEffect(.degrees(-90))
                .shadow(color: currentTheme.accentColor.opacity(0.5), radius: 10)
                .animation(.linear(duration: 1), value: progress)

            VStack(spacing: 4) {
                Text(Self.countdownText(remaining))
                    .font(.system(size: remaining >= 60 ? 32 : 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(currentTheme.textGradient())
                    .shadow(color: currentTheme.accentColor.opacity(0.5), radius: 10)
                    .contentTransition(.numericText())
                    .animation(.default, value: remaining)

                Text(remaining >= 60 ? "remaining" : "seconds")
                    .font(.system(size: 10))
                    .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity))
                    .textCase(.uppercase)
                    .tracking(2)
            }
        }
        .frame(width: 120, height: 120)
    }

    private static func countdownText(_ seconds: Int) -> String {
        seconds >= 60 ? String(format: "%d:%02d", seconds / 60, seconds % 60) : "\(seconds)"
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(spacing: 14) {
            if let onPostpone, settings.allowSkippingBreaks {
                HStack(spacing: 12) {
                    postponeButton(minutes: 1, action: onPostpone)
                    postponeButton(minutes: 5, action: onPostpone)
                }
            }

            if settings.allowSkippingBreaks {
                Button { onSkip() } label: {
                    Text("Skip Break")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(currentTheme.textColor.opacity(0.12)))
                        .overlay(Capsule().stroke(currentTheme.textColor.opacity(0.22), lineWidth: 1))
                }
            }

            Text(settings.allowSkippingBreaks
                 ? "Tap Skip to end this break early"
                 : "This break can't be skipped. Look away and let your eyes rest.")
                .font(.system(size: 12, design: .rounded))
                .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity * 0.7))
                .multilineTextAlignment(.center)
        }
    }

    private func postponeButton(minutes: Int, action: @escaping (Int) -> Void) -> some View {
        Button { action(minutes) } label: {
            Label("Postpone \(minutes) min", systemImage: "clock.arrow.circlepath")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(currentTheme.textColor.opacity(0.12)))
                .overlay(Capsule().stroke(currentTheme.textColor.opacity(0.22), lineWidth: 1))
        }
    }

    private func remainingSeconds(at date: Date) -> Int {
        min(duration, max(0, Int(endDate.timeIntervalSince(date).rounded(.up))))
    }
}

// MARK: - Animated Eye Exercise View

struct AnimatedEyeExerciseView: View {
    let remainingSeconds: Int
    let totalDuration: Int

    @State private var currentDirection: ExerciseDirection = .center
    @State private var exercisePhase: Int = 0
    @State private var exerciseTimer: Timer?
    @ObservedObject private var settings = AppSettings.shared

    private var currentTheme: ColorTheme { settings.breakOverlayTheme }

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
            case .center:      return (0, 0)
            case .left:        return (-120, 0)
            case .right:       return (120, 0)
            case .up:          return (0, -100)
            case .down:        return (0, 100)
            case .topLeft:     return (-100, -80)
            case .topRight:    return (100, -80)
            case .bottomLeft:  return (-100, 80)
            case .bottomRight: return (100, 80)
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
            case .center:      return "circle.fill"
            case .left:        return "arrow.left.circle.fill"
            case .right:       return "arrow.right.circle.fill"
            case .up:          return "arrow.up.circle.fill"
            case .down:        return "arrow.down.circle.fill"
            case .topLeft:     return "arrow.up.left.circle.fill"
            case .topRight:    return "arrow.up.right.circle.fill"
            case .bottomLeft:  return "arrow.down.left.circle.fill"
            case .bottomRight: return "arrow.down.right.circle.fill"
            }
        }
    }

    let exercisePattern: [ExerciseDirection] = [
        .center, .left, .center, .right,
        .center, .up, .center, .down,
        .center, .topLeft, .center, .topRight,
        .center, .bottomLeft, .center, .bottomRight,
    ]

    var body: some View {
        VStack(spacing: 28) {
            Text("Eye Exercise")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(currentTheme.textGradient())
                .shadow(color: Color.black.opacity(0.3), radius: 10)

            ZStack {
                Circle()
                    .strokeBorder(currentTheme.textColor.opacity(0.2), lineWidth: 2)
                    .frame(width: 220, height: 220)

                Rectangle()
                    .fill(currentTheme.textColor.opacity(0.1))
                    .frame(width: 220, height: 2)

                Rectangle()
                    .fill(currentTheme.textColor.opacity(0.1))
                    .frame(width: 2, height: 220)

                Circle()
                    .fill(currentTheme.textColor.opacity(0.3))
                    .frame(width: 14, height: 14)

                ZStack {
                    Circle()
                        .fill(currentDirection.color)
                        .frame(width: 36, height: 36)
                        .shadow(color: currentDirection.color.opacity(0.5), radius: 10)

                    Image(systemName: currentDirection.iconName)
                        .font(.system(size: 18))
                        .foregroundColor(currentTheme.textColor)
                }
                .offset(x: currentDirection.offset.x, y: currentDirection.offset.y)
                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: currentDirection)
            }
            .frame(height: 220)

            VStack(spacing: 8) {
                Text(currentDirection.rawValue)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(currentDirection.color)
                    .shadow(color: Color.black.opacity(0.3), radius: 10)
                    .animation(.easeInOut(duration: 0.3), value: currentDirection)

                Text("Follow the moving dot with your eyes")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity * 0.9))
            }
            .padding(16)
            .background(currentTheme.backgroundColor.opacity(0.2))
            .cornerRadius(12)

            Text("Break ends in: \(remainingSeconds)s")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(currentTheme.backgroundColor.opacity(0.25))
                .cornerRadius(10)
        }
        .onAppear { startExerciseSequence() }
        .onDisappear { exerciseTimer?.invalidate() }
    }

    private func startExerciseSequence() {
        let interval = TimeInterval(settings.exerciseIntervalSeconds)
        exerciseTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            exercisePhase = (exercisePhase + 1) % exercisePattern.count
            currentDirection = exercisePattern[exercisePhase]
        }
    }
}
