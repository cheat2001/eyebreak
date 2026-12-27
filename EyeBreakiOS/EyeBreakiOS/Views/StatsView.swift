import SwiftUI

struct StatsView: View {
    @EnvironmentObject var settings: AppSettings

    private var todayStats: BreakStats { settings.getTodayStats() }
    private var allStats: [BreakStats] { settings.getAllStats() }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    // Goal progress ring
                    ZStack {
                        Circle()
                            .stroke(Color.green.opacity(0.2), lineWidth: 10)
                            .frame(width: 120, height: 120)

                        Circle()
                            .trim(from: 0, to: goalProgress)
                            .stroke(Color.green, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .frame(width: 120, height: 120)
                            .rotationEffect(.degrees(-90))
                            .animation(.easeInOut, value: goalProgress)

                        VStack(spacing: 2) {
                            Text("\(todayStats.breaksCompleted)")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.green)
                            Text("of \(settings.dailyBreakGoal)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)

                    HStack(spacing: 20) {
                        statCard(title: "Completed", value: "\(todayStats.breaksCompleted)", icon: "checkmark.circle.fill", color: .green)
                        statCard(title: "Skipped", value: "\(todayStats.breaksSkipped)", icon: "forward.fill", color: .orange)
                        statCard(title: "Break Time", value: formatBreakTime(todayStats.totalBreakTime), icon: "clock.fill", color: .blue)
                    }
                }
            } header: {
                SectionHeaderView(title: "Today", icon: "sun.max.fill", color: .orange)
            }

            Section {
                if recentStats.isEmpty {
                    Text("No history yet. Start taking breaks!")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                } else {
                    ForEach(recentStats, id: \.date) { stat in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(stat.date, style: .date)
                                    .font(.subheadline)
                                Text("\(stat.breaksCompleted) breaks, \(stat.breaksSkipped) skipped")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(formatBreakTime(stat.totalBreakTime))
                                .font(.system(.subheadline, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                SectionHeaderView(title: "History", icon: "calendar", color: .blue)
            }

            Section {
                Button("Reset Statistics", role: .destructive) {
                    settings.resetStats()
                }
            }
        }
        .formStyle(.grouped)
    }

    private var goalProgress: CGFloat {
        guard settings.dailyBreakGoal > 0 else { return 0 }
        return min(1, CGFloat(todayStats.breaksCompleted) / CGFloat(settings.dailyBreakGoal))
    }

    private var recentStats: [BreakStats] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return allStats
            .filter { !calendar.isDate($0.date, inSameDayAs: today) }
            .sorted { $0.date > $1.date }
            .prefix(7)
            .map { $0 }
    }

    private func formatBreakTime(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m" }
        return "\(minutes / 60)h \(minutes % 60)m"
    }

    private func statCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)

            Text(value)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .monospacedDigit()

            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.08))
        .cornerRadius(10)
    }
}
