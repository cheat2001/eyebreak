import SwiftUI

struct TimerView: View {
    @EnvironmentObject var timerManager: BreakTimerManager
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                TimerStatusBanner()
                    .environmentObject(timerManager)
                    .environmentObject(settings)

                VStack(spacing: 16) {
                    // Unified countdown card
                    GroupBox {
                        VStack(spacing: 12) {
                            TimerSummaryRow(
                                icon: "eye",
                                title: "Eye Break",
                                status: eyeBreakStatus,
                                countdown: timerManager.state.isActive ? eyeBreakCountdown : nil
                            )
                            Divider()
                            TimerSummaryRow(
                                icon: "sparkles",
                                title: "Ambient Reminder",
                                status: settings.ambientRemindersEnabled ? "On" : "Off",
                                countdown: nil
                            )
                            Divider()
                            TimerSummaryRow(
                                icon: "drop",
                                title: "Water Reminder",
                                status: settings.waterReminderEnabled ? "On" : "Off",
                                countdown: nil
                            )
                        }
                        .padding(.vertical, 4)
                    } label: {
                        SectionHeaderView(title: "Timers", icon: "timer", color: .blue)
                    }

                    // Session type
                    GroupBox {
                        VStack(alignment: .leading, spacing: 8) {
                            Picker("Session Type", selection: $settings.sessionType) {
                                ForEach(SessionType.allCases) { type in
                                    Text(type.rawValue).tag(type)
                                }
                            }
                            .pickerStyle(.segmented)

                            Text(sessionTypeDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } label: {
                        SectionHeaderView(title: "Session Type", icon: "clock.badge.checkmark", color: .blue)
                    }

                    // Smart Schedule
                    GroupBox {
                        SmartScheduleView()
                    } label: {
                        SectionHeaderView(title: "Smart Schedule", icon: "calendar.badge.clock", color: .purple)
                    }

                    // General settings
                    GroupBox {
                        VStack(spacing: 12) {
                            Toggle("Auto-Start Timer", isOn: $settings.autoStartTimer)
                            Toggle("Enable Sound Effects", isOn: $settings.soundEnabled)
                        }
                    } label: {
                        SectionHeaderView(title: "General", icon: "gearshape.fill", color: .gray)
                    }

                    // Reset
                    GroupBox {
                        Button(action: { settings.resetToDefaults() }) {
                            HStack {
                                Image(systemName: "arrow.counterclockwise")
                                Text("Reset to Defaults")
                            }
                            .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    } label: {
                        SectionHeaderView(title: "Reset", icon: "arrow.triangle.2.circlepath", color: .red)
                    }
                }
                .padding()
            }
        }
        .background(Color(.systemGroupedBackground))
    }

    private var eyeBreakStatus: String {
        switch timerManager.state {
        case .idle:     return "Off"
        case .working:  return "Counting down to your next break"
        case .preBreak: return "Break starting soon"
        case .breaking: return "On a break"
        case .paused:   return timerManager.primaryPauseReason?.displayText ?? "Paused"
        }
    }

    private var eyeBreakCountdown: String {
        switch timerManager.state {
        case .working(let s), .preBreak(let s), .breaking(let s):
            return String(format: "%d:%02d", s / 60, s % 60)
        case .idle, .paused:
            return "--:--"
        }
    }

    private var sessionTypeDescription: String {
        switch settings.sessionType {
        case .standard: return "20-20-20 rule: Every 20 minutes, look 20 feet away for 20 seconds"
        case .pomodoro:  return "Pomodoro technique: 25 minutes of work, 5 minutes break"
        case .custom:    return "Customize your own work and break intervals"
        }
    }
}

// MARK: - Timer Status Banner

struct TimerStatusBanner: View {
    @EnvironmentObject var timerManager: BreakTimerManager
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.16))
                        .frame(width: 44, height: 44)
                    Image(systemName: statusIcon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(statusColor)
                }
                .animation(.easeInOut(duration: 0.2), value: statusIcon)

                VStack(alignment: .leading, spacing: 2) {
                    Text(statusText)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.6)
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    Text(detailText)
                        .font(.system(size: showsCountdown ? 28 : 15, weight: showsCountdown ? .semibold : .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .contentTransition(.numericText())
                        .animation(.default, value: detailText)
                }

                Spacer(minLength: 12)

                controlButtons
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.primary.opacity(0.06))
                    Rectangle()
                        .fill(statusColor)
                        .frame(width: geometry.size.width * progress)
                        .animation(.linear(duration: 1), value: progress)
                }
            }
            .frame(height: 3)
        }
        .background(Color(.secondarySystemGroupedBackground))
    }

    private var statusIcon: String {
        switch timerManager.state {
        case .idle:     return "eye"
        case .working:  return "eye.fill"
        case .preBreak: return "bell.fill"
        case .breaking: return "eye.slash.fill"
        case .paused:   return timerManager.primaryPauseReason?.icon ?? "pause.fill"
        }
    }

    private var statusColor: Color {
        switch timerManager.state {
        case .idle:     return .gray
        case .working:  return .accentColor
        case .preBreak: return .orange
        case .breaking: return .green
        case .paused:   return .yellow
        }
    }

    private var statusText: String {
        switch timerManager.state {
        case .idle:     return "Timer off"
        case .working:  return "Next break in"
        case .preBreak: return "Break starting in"
        case .breaking: return "On a break"
        case .paused:   return "Paused"
        }
    }

    private var showsCountdown: Bool { timerManager.state.isActive }

    private var detailText: String {
        switch timerManager.state {
        case .idle:
            return "Start whenever you're ready"
        case .working(let s), .preBreak(let s), .breaking(let s):
            return String(format: "%d:%02d", s / 60, s % 60)
        case .paused:
            return pausedDetail
        }
    }

    private var progress: Double {
        switch timerManager.state {
        case .working(let s), .preBreak(let s):
            let total = Double(max(1, settings.workIntervalSeconds))
            return min(1, max(0, 1 - Double(s) / total))
        case .breaking(let s):
            let total = Double(max(1, settings.breakDurationSeconds))
            return min(1, max(0, 1 - Double(s) / total))
        case .idle, .paused:
            return 0
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 10) {
            switch timerManager.state {
            case .idle:
                Button { timerManager.start() } label: {
                    Label("Start", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)

            case .working, .preBreak:
                Button { timerManager.takeBreakNow() } label: {
                    Image(systemName: "eye.slash.fill")
                }
                .buttonStyle(.bordered)

                Menu {
                    ForEach(PauseDuration.allCases) { duration in
                        Button(duration.title) { timerManager.pause(for: duration) }
                    }
                    Divider()
                    Button("Stop Timer", role: .destructive) { timerManager.stop() }
                } label: {
                    Image(systemName: "pause.fill")
                }
                .buttonStyle(.bordered)

            case .breaking:
                Button { timerManager.skipBreak() } label: {
                    Label("Skip", systemImage: "forward.fill")
                }
                .buttonStyle(.bordered)

            case .paused:
                Button { timerManager.resume() } label: {
                    Label("Resume", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)

                Button { timerManager.stop() } label: {
                    Image(systemName: "stop.fill")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var pausedDetail: String {
        if let until = timerManager.pausedUntil, timerManager.primaryPauseReason == .manual {
            return "Until \(until.formatted(date: .omitted, time: .shortened))"
        }
        switch timerManager.primaryPauseReason {
        case .some(.manual), .none:
            return "Resume whenever you're ready"
        case .some(let reason):
            return reason.detail.prefix(1).uppercased() + reason.detail.dropFirst()
        }
    }
}
