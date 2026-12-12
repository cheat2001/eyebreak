//
//  AmbientReminderView.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//  Redesigned with professional Apple-inspired liquid glass aesthetic
//

import SwiftUI

/// Professional ambient reminder with liquid glass design
struct AmbientReminderView: View {
    let reminderType: ReminderType
    let onDismiss: () -> Void
    
    @State private var scale: CGFloat = 0.1
    @State private var opacity: Double = 0
    @State private var rotation: Double = 0
    @State private var bounce: CGFloat = 0
    @State private var progress: Double = 1.0  // Countdown progress (1.0 to 0.0)
    @State private var remainingSeconds: Int = 8  // Countdown number display
    @State private var countdownTimer: Timer?
    @State private var glowPulse: Bool = false
    @State private var shimmer: Bool = false
    @State private var glassShimmer: Double = 0
    
    // Get the color theme from settings
    @ObservedObject private var settings = AppSettings.shared
    
    private var currentTheme: ColorTheme {
        settings.ambientReminderTheme
    }
    
    var body: some View {
        HStack(spacing: 18) {
            // Optimized: Simplified icon with minimal animation
            ZStack {
                // Optimized: Removed outer ethereal glow to reduce CPU usage
                
                // Liquid glass background circle
                ZStack {
                    // Base glass layer
                    Circle()
                        .fill(currentTheme.backgroundGradient())
                        .frame(width: 72, height: 72)
                        .overlay(
                            Circle()
                                .stroke(
                                    currentTheme.borderGradient(),
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 4)
                        .shadow(color: currentTheme.accentColor.opacity(0.2), radius: 15, x: 0, y: 0)
                    
                    // Optimized: Removed animated shimmer overlay to reduce CPU usage
                    
                    // Progress ring with refined styling
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            currentTheme.accentColor.opacity(currentTheme.accentOpacity),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                        )
                        .frame(width: 76, height: 76)
                        .rotationEffect(.degrees(-90))
                        .shadow(color: currentTheme.accentColor.opacity(0.3), radius: 4)
                        .animation(.linear(duration: 0.5), value: progress)
                }
                
                // SF Symbol icon with professional styling
                Image(systemName: reminderType.iconName)
                    .font(.system(size: 32, weight: .light, design: .rounded))
                    .foregroundStyle(currentTheme.textGradient())
                    .scaleEffect(scale)
                    .rotationEffect(.degrees(rotation))
                    .offset(y: bounce)
                    .shadow(color: Color.black.opacity(0.15), radius: 2, x: 0, y: 1)
                    // Optimized: Removed symbolEffect to reduce CPU usage
            }
            
            // Content section with refined typography
            VStack(alignment: .leading, spacing: 5) {
                Text(reminderType.message)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                    .tracking(0.2)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                
                Text(reminderType.subtitle)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(currentTheme.secondaryTextColor.opacity(currentTheme.secondaryTextOpacity))
                    .tracking(0.3)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Spacer()
            
            // Countdown and close controls
            VStack(spacing: 10) {
                // Minimalist countdown
                ZStack {
                    Circle()
                        .fill(currentTheme.backgroundColor.opacity(0.2))
                        .frame(width: 34, height: 34)
                        .overlay(
                            Circle()
                                .stroke(currentTheme.textColor.opacity(0.3), lineWidth: 1)
                        )
                    
                    Text("\(remainingSeconds)")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(currentTheme.textColor.opacity(currentTheme.textOpacity))
                        .contentTransition(.numericText())
                }
                
                // Refined close button
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        onDismiss()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(currentTheme.backgroundColor.opacity(0.2))
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle()
                                    .stroke(currentTheme.textColor.opacity(0.3), lineWidth: 1)
                            )
                        
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(currentTheme.textColor.opacity(0.9))
                    }
                }
                .buttonStyle(.plain)
                .opacity(opacity)
                .scaleEffect(1.0)
                .animation(.spring(response: 0.3), value: opacity)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .background(
            ZStack {
                // Professional frosted glass background with enhanced depth
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(currentTheme.backgroundGradient())
                    .blur(radius: currentTheme.glassBlurRadius)
                
                // Top highlight for glass effect
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(currentTheme.glassHighlightOpacity),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                
                // Border with subtle gradient
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(
                        currentTheme.borderGradient(),
                        lineWidth: 1.5
                    )
            }
            .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 5)
            .shadow(color: currentTheme.accentColor.opacity(0.25), radius: 25, x: 0, y: 8)
        )
        .scaleEffect(scale)
        .opacity(opacity)
        .onAppear {
            playSound()
            startAnimations()
            startCountdown()
            // Optimized: Removed glowPulse animation
            // Optimized: Removed glassShimmer animation to reduce CPU usage
        }
        .onDisappear {
            countdownTimer?.invalidate()
            countdownTimer = nil
        }
    }
    
    private func playSound() {
        // Play the same sound as break start (Glass) for consistency
        NSSound(named: "Glass")?.play()
    }
    
    private func startCountdown() {
        // Initialize remaining seconds from settings
        remainingSeconds = AppSettings.shared.ambientReminderDurationSeconds
        
        // Start countdown timer (update every second)
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [self] _ in
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            } else {
                countdownTimer?.invalidate()
                countdownTimer = nil
            }
        }
    }
    
    private func startAnimations() {
        // Get duration from settings
        let duration = TimeInterval(AppSettings.shared.ambientReminderDurationSeconds)
        
        // Smooth entrance animation
        withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
            scale = 1.0
            opacity = 1.0
        }
        
        // Countdown progress animation
        withAnimation(.linear(duration: duration)) {
            progress = 0.0
        }
        
        // Optimized: Removed floating animation to reduce CPU usage
        
        // Type-specific animations - simplified
        switch reminderType {
        case .lookAround:
            withAnimation(
                .linear(duration: 4.0)
                .repeatForever(autoreverses: false)
            ) {
                rotation = 360
            }
        case .lookLeft:
            rotation = -15
        case .lookRight:
            rotation = 15
        case .blink:
            // Optimized: Simplified blink animation
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                scale = 0.95
            }
        default:
            break
        }
    }
}

#Preview {
    AmbientReminderView(reminderType: .blink, onDismiss: {})
}

// MARK: - Animated Face

/// The ambient reminder as a small animated character instead of a text banner.
///
/// A round face in the reminder theme's colours that acts out what it is
/// asking for: it blinks slowly for "blink", and its eyes travel left, right,
/// up, down or around for the "look" reminders. A thin ring around it runs down
/// while it is on screen. Clicking it sends it away.
struct AmbientFaceView: View {
    let reminderType: ReminderType
    let duration: Int
    let onDismiss: () -> Void

    @ObservedObject private var settings = AppSettings.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var appeared = false
    @State private var eyesClosed = false
    @State private var gaze: CGSize = .zero
    @State private var hintVisible = false
    @State private var ringProgress: CGFloat = 1
    @State private var pulse = false

    private var theme: ColorTheme { settings.ambientReminderTheme }

    /// The colour of the eyes and mouth: dark on light themes, light on dark ones.
    private var ink: Color { theme.featureInk }

    private let badgeSize: CGFloat = 84
    private let faceSize: CGFloat = 66

    /// Where the eyes go for this reminder, as a unit direction.
    private var direction: CGSize {
        switch reminderType {
        case .lookLeft:  return CGSize(width: -1, height: 0)
        case .lookRight: return CGSize(width: 1, height: 0)
        case .lookUp:    return CGSize(width: 0, height: -1)
        case .lookDown:  return CGSize(width: 0, height: 1)
        case .blink, .lookAround, .custom: return .zero
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            badge
                .scaleEffect(appeared ? 1 : 0.5)
                .opacity(appeared ? 1 : 0)

            ReminderCaption(text: reminderType.message, theme: theme)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : -4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // Room above the badge for the "look up" hint.
        .padding(.top, 22)
        .contentShape(Rectangle())
        .onTapGesture(perform: dismiss)
        .task { await perform() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reminderType.message)
        .accessibilityHint("Click to dismiss")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Badge

    private var badge: some View {
        ZStack {
            // Outer ring: the theme colour, deepened
            Circle()
                .fill(theme.backgroundColor)
                .overlay(Circle().fill(Color.black.opacity(0.38)))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)

            // Time left on screen
            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(Color.white.opacity(0.55), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(4.5)

            // The face
            Circle()
                .fill(
                    LinearGradient(
                        colors: [theme.accentColor, theme.backgroundColor],
                        startPoint: .topTrailing,
                        endPoint: .bottomLeading
                    )
                )
                .overlay(
                    Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                )
                .frame(width: faceSize, height: faceSize)

            if reminderType == .custom {
                Image(systemName: reminderType.iconName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(ink)
                    .scaleEffect(pulse ? 1.08 : 0.94)
            } else {
                features
            }

            // A nudge in the direction to look
            if direction != .zero {
                Image(systemName: "chevron.compact.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .rotationEffect(.radians(atan2(direction.width, -direction.height)))
                    .offset(
                        x: direction.width * (hintVisible ? 50 : 42),
                        y: direction.height * (hintVisible ? 50 : 42)
                    )
                    .opacity(hintVisible ? 1 : 0)
            }
        }
        .frame(width: badgeSize, height: badgeSize)
        // Leave room for the direction hint outside the badge.
        .padding(.horizontal, 20)
    }

    /// Eyes and mouth. Both follow the gaze, the mouth a little less.
    private var features: some View {
        ZStack {
            HStack(spacing: 13) {
                eye
                eye
            }
            .offset(x: gaze.width * 8, y: -5 + gaze.height * 7)

            SmileShape()
                .stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 15, height: 6)
                .offset(x: gaze.width * 4, y: 13 + gaze.height * 3.5)
        }
    }

    private var eye: some View {
        ZStack {
            // Open
            Capsule()
                .fill(ink)
                .frame(width: 7.5, height: 12)
                .scaleEffect(x: 1, y: eyesClosed ? 0.15 : 1)
                .opacity(eyesClosed ? 0 : 1)

            // Closed: a contented arc
            SmileShape()
                .stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 11, height: 5)
                .rotationEffect(.degrees(180))
                .opacity(eyesClosed ? 1 : 0)
        }
        .frame(width: 12, height: 13)
    }

    // MARK: - Performance

    private func pause(_ seconds: Double) async -> Bool {
        do {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            return true
        } catch {
            return false
        }
    }

    /// Entrance, then the routine for this reminder until the view goes away.
    private func perform() async {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
            appeared = true
        }
        withAnimation(.linear(duration: Double(max(1, duration)))) {
            ringProgress = 0
        }

        // With Reduce Motion on, strike the pose once and hold it.
        if reduceMotion {
            eyesClosed = reminderType == .blink
            gaze = direction
            hintVisible = direction != .zero
            return
        }

        guard await pause(0.6) else { return }

        switch reminderType {
        case .blink:
            while !Task.isCancelled {
                withAnimation(.easeIn(duration: 0.14)) { eyesClosed = true }
                guard await pause(0.75) else { return }
                withAnimation(.easeOut(duration: 0.18)) { eyesClosed = false }
                guard await pause(0.95) else { return }
            }

        case .lookLeft, .lookRight, .lookUp, .lookDown:
            while !Task.isCancelled {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { gaze = direction }
                withAnimation(.easeOut(duration: 0.45)) { hintVisible = true }
                guard await pause(1.3) else { return }
                withAnimation(.easeInOut(duration: 0.35)) {
                    gaze = .zero
                    hintVisible = false
                }
                guard await pause(0.6) else { return }
            }

        case .lookAround:
            var step = 0
            while !Task.isCancelled {
                let angle = Double(step) * .pi / 4
                withAnimation(.easeInOut(duration: 0.4)) {
                    gaze = CGSize(width: sin(angle), height: -cos(angle))
                }
                step += 1
                guard await pause(0.42) else { return }
            }

        case .custom:
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private func dismiss() {
        withAnimation(.easeIn(duration: 0.18)) {
            appeared = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: onDismiss)
    }
}

/// A shallow upward curve: a smile, or turned over, a closed eye.
private struct SmileShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.midX, y: rect.maxY * 2 - rect.minY)
        )
        return path
    }
}

// MARK: - Animated Water Drop

/// The water reminder as a small character: a drop that fills up.
///
/// It belongs to the same family as the ambient face, with the same features
/// and ink, but its shape and its timer are water. The level inside rises with
/// a moving surface while the reminder is on screen, so the fill is the
/// countdown: when the drop is full it has had its say. Clicking sends it away.
struct WaterDropView: View {
    let message: WaterMessage
    let duration: Int
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var appeared = false
    @State private var eyesClosed = false
    @State private var startDate = Date()

    private var theme: ColorTheme { message.theme }
    private var ink: Color { theme.featureInk }
    private let dropSize = CGSize(width: 78, height: 100)

    /// Half full on arrival, so the face is always on water rather than on the
    /// darker empty part of the drop.
    private let startLevel: CGFloat = 0.5
    private let endLevel: CGFloat = 0.97

    var body: some View {
        VStack(spacing: 8) {
            drop
                .offset(y: appeared ? 0 : -28)
                .scaleEffect(appeared ? 1 : 0.6, anchor: .top)
                .opacity(appeared ? 1 : 0)

            ReminderCaption(text: message.message, theme: theme)
                .opacity(appeared ? 1 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 16)
        .contentShape(Rectangle())
        .onTapGesture(perform: dismiss)
        .task { await perform() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(message.message)
        .accessibilityHint("Click to dismiss")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Drop

    private var drop: some View {
        ZStack {
            // The empty part: the theme colour, deepened
            DropShape()
                .fill(theme.backgroundColor)
                .overlay(DropShape().fill(Color.black.opacity(0.38)))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)

            // The water. Redrawn from the clock rather than animated state, so
            // the level and the surface always agree.
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { context in
                let elapsed = context.date.timeIntervalSince(startDate)
                let level = reduceMotion ? 0.75 : waterLevel(at: elapsed)
                let phase = reduceMotion ? 0 : elapsed * 2.6

                ZStack {
                    WaveShape(level: level, phase: phase, amplitude: 2.8)
                        .fill(
                            LinearGradient(
                                colors: [theme.accentColor, theme.backgroundColor],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    // A second, fainter swell gives the surface some depth.
                    WaveShape(level: level - 0.015, phase: phase * 0.7 + 1.6, amplitude: 2.2)
                        .fill(Color.white.opacity(0.16))
                }
            }
            .padding(4)
            .clipShape(DropShape().scale(0.9, anchor: .center))

            // A soft highlight, as on a real drop
            Ellipse()
                .fill(Color.white.opacity(0.32))
                .frame(width: 8, height: 15)
                .rotationEffect(.degrees(24))
                .offset(x: -17, y: 6)

            // The face sits in the round belly of the drop.
            ZStack {
                HStack(spacing: 12) {
                    eye
                    eye
                }
                .offset(y: -5)

                SmileShape()
                    .stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 14, height: 6)
                    .offset(y: 11)
            }
            .offset(y: 20)

            DropShape()
                .stroke(Color.white.opacity(0.22), lineWidth: 1)
        }
        .frame(width: dropSize.width, height: dropSize.height)
    }

    private var eye: some View {
        ZStack {
            Capsule()
                .fill(ink)
                .frame(width: 7, height: 11)
                .scaleEffect(x: 1, y: eyesClosed ? 0.15 : 1)
                .opacity(eyesClosed ? 0 : 1)

            SmileShape()
                .stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 10, height: 5)
                .rotationEffect(.degrees(180))
                .opacity(eyesClosed ? 1 : 0)
        }
        .frame(width: 11, height: 12)
    }

    /// Eases from half full to full over the time on screen.
    private func waterLevel(at elapsed: TimeInterval) -> CGFloat {
        let progress = min(1, max(0, elapsed / Double(max(1, duration))))
        let eased = progress * progress * (3 - 2 * progress)
        return startLevel + (endLevel - startLevel) * CGFloat(eased)
    }

    // MARK: - Performance

    private func pause(_ seconds: Double) async -> Bool {
        do {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            return true
        } catch {
            return false
        }
    }

    private func perform() async {
        startDate = Date()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.58)) {
            appeared = true
        }

        if reduceMotion {
            eyesClosed = true
            return
        }

        // A couple of ordinary blinks while filling, then a contented look
        // once it is nearly full.
        let contentAfter = Double(duration) * 0.78
        var elapsed = 0.0
        while !Task.isCancelled, elapsed + 2.2 < contentAfter {
            guard await pause(2.0) else { return }
            withAnimation(.easeIn(duration: 0.09)) { eyesClosed = true }
            guard await pause(0.14) else { return }
            withAnimation(.easeOut(duration: 0.12)) { eyesClosed = false }
            elapsed += 2.2
        }
        guard await pause(max(0, contentAfter - elapsed)) else { return }
        withAnimation(.easeInOut(duration: 0.25)) { eyesClosed = true }
    }

    private func dismiss() {
        withAnimation(.easeIn(duration: 0.18)) {
            appeared = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: onDismiss)
    }
}

/// A teardrop: a point at the top widening into a round belly.
private struct DropShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.width / 2
        let centre = CGPoint(x: rect.midX, y: rect.maxY - radius)
        let tip = CGPoint(x: rect.midX, y: rect.minY)

        var path = Path()
        path.move(to: tip)
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: centre.y),
            control1: CGPoint(x: rect.midX + rect.width * 0.08, y: rect.minY + rect.height * 0.24),
            control2: CGPoint(x: rect.maxX, y: centre.y - radius * 0.92)
        )
        // In SwiftUI's flipped coordinates this runs round the bottom.
        path.addArc(center: centre, radius: radius, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        path.addCurve(
            to: tip,
            control1: CGPoint(x: rect.minX, y: centre.y - radius * 0.92),
            control2: CGPoint(x: rect.midX - rect.width * 0.08, y: rect.minY + rect.height * 0.24)
        )
        path.closeSubpath()
        return path
    }
}

/// Water up to `level` (0...1 of the height) with a rippling surface.
private struct WaveShape: Shape {
    var level: CGFloat
    var phase: Double
    var amplitude: CGFloat

    func path(in rect: CGRect) -> Path {
        let surface = rect.maxY - rect.height * min(1, max(0, level))

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: surface))

        var x = rect.minX
        while x <= rect.maxX {
            let relative = Double((x - rect.minX) / max(1, rect.width))
            let y = surface + CGFloat(sin(relative * .pi * 2 * 1.25 + phase)) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
            x += 2
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Caption

/// The line of text under a character.
///
/// These float over whatever the user has open, so the label cannot rely on
/// what is behind it: it carries its own solid background in a deepened shade
/// of the theme colour, with an edge and a shadow to lift it off both dark and
/// light windows. Longer messages wrap onto a second line.
private struct ReminderCaption: View {
    let text: String
    let theme: ColorTheme

    private let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.85)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                // Opaque: black underneath, tinted with the theme colour.
                shape
                    .fill(Color.black)
                    .overlay(shape.fill(theme.backgroundColor.opacity(0.5)))
            )
            .overlay(shape.strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 6, y: 2)
            .padding(.horizontal, 12)
    }
}

// MARK: - Feature Colour

private extension ColorTheme {
    /// Ink for a character's eyes and mouth that stays readable on this theme.
    ///
    /// The features sit on a blend of the accent and background colours, so
    /// the choice is made on their average brightness: dark ink normally,
    /// light ink on themes such as Midnight and Graphite.
    var featureInk: Color {
        let brightness = (Self.luminance(ofHex: accentColorHex) + Self.luminance(ofHex: backgroundColorHex)) / 2
        return brightness < 0.3 ? Color.white.opacity(0.92) : Color.black.opacity(0.62)
    }

    /// Relative luminance (0 = black, 1 = white) of a "#RRGGBB" colour.
    static func luminance(ofHex hex: String) -> Double {
        let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return 0.5 }

        func channel(_ shift: UInt32) -> Double {
            let component = Double((value >> shift) & 0xFF) / 255
            return component <= 0.03928 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
}
