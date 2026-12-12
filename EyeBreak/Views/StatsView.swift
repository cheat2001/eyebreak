//
//  StatsView.swift
//  EyeBreak
//
//  Created on October 5, 2025.
//

import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject var settings: AppSettings
    @State private var selectedTimeRange: TimeRange = .week
    
    enum TimeRange: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        
        var days: Int {
            switch self {
            case .week: return 7
            case .month: return 30
            }
        }
    }
    
    var body: some View {
        let today = settings.getTodayStats()
        let allStats = settings.getAllStats()
        let streak = calculateStreak(from: allStats)
        let goal = max(1, settings.dailyBreakGoal)
        let goalMet = today.breaksCompleted >= goal
        let insights = generateInsights(from: allStats)

        Form {
            // MARK: - Today
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Breaks Taken")

                        Spacer()

                        Text("\(today.breaksCompleted)")
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text("of \(goal)")
                            .foregroundStyle(.secondary)
                    }

                    ProgressView(value: min(1, Double(today.breaksCompleted) / Double(goal)))
                        .tint(goalMet ? .green : .accentColor)
                        .accessibilityLabel("Progress towards daily goal")
                }
                .padding(.vertical, 2)

                LabeledContent("Breaks Skipped") {
                    Text("\(today.breaksSkipped)").monospacedDigit()
                }

                LabeledContent("Time Resting", value: formatDuration(today.totalBreakTime))

                LabeledContent("Current Streak", value: streak == 1 ? "1 day" : "\(streak) days")
            } header: {
                SectionHeaderView(title: "Today", icon: "sun.max", color: .green)
            } footer: {
                if goalMet {
                    Text("Daily goal reached.")
                }
            }

            // MARK: - History
            Section {
                Picker("Range", selection: $selectedTimeRange) {
                    ForEach(TimeRange.allCases, id: \.self) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                chartView
                    .frame(height: 180)
                    .padding(.vertical, 6)
            } header: {
                SectionHeaderView(title: "History", icon: "chart.bar", color: .blue)
            } footer: {
                Text("Breaks taken per day. Days that met your goal are shown in green.")
            }

            // MARK: - Insights
            if !insights.isEmpty {
                Section {
                    ForEach(Array(insights.enumerated()), id: \.offset) { _, insight in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: insight.icon)
                                .foregroundStyle(insight.color)
                                .frame(width: 22)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(insight.title)
                                Text(insight.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    SectionHeaderView(title: "Insights", icon: "lightbulb", color: .orange)
                }
            }

            Section {
                Button("Reset Statistics", role: .destructive) {
                    settings.resetStats()
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private var chartView: some View {
        let data = getChartData()

        return Chart(data) { item in
            BarMark(
                x: .value("Date", item.date, unit: .day),
                y: .value("Breaks", item.breaks)
            )
            .foregroundStyle(item.breaks >= settings.dailyBreakGoal ? Color.green : Color.accentColor)
            .cornerRadius(3)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: selectedTimeRange == .week ? 1 : 5)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.caption2)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                AxisValueLabel()
                    .font(.caption2)
            }
        }
    }

    // MARK: - Helper Methods

    private func formatDuration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let secs = seconds % 60
        
        if minutes > 0 {
            return "\(minutes)m \(secs)s"
        } else {
            return "\(secs)s"
        }
    }
    
    private func getChartData() -> [ChartDataPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let allStats = settings.getAllStats()
        
        var data: [ChartDataPoint] = []
        
        for i in 0..<selectedTimeRange.days {
            let date = calendar.date(byAdding: .day, value: -i, to: today)!
            let stats = allStats.first { calendar.isDate($0.date, inSameDayAs: date) }
            
            data.append(ChartDataPoint(
                date: date,
                breaks: stats?.breaksCompleted ?? 0
            ))
        }
        
        return data.reversed()
    }
    
    private func generateInsights(from stats: [BreakStats]) -> [Insight] {
        var insights: [Insight] = []
        
        // Calculate weekly average
        let recentStats = stats.prefix(7)
        let weeklyAverage = recentStats.map { $0.breaksCompleted }.reduce(0, +) / max(recentStats.count, 1)
        
        if weeklyAverage >= settings.dailyBreakGoal {
            insights.append(Insight(
                icon: "star.fill",
                title: "Excellent Progress!",
                description: "You're consistently meeting your daily break goal. Keep it up!",
                color: .green
            ))
        } else {
            insights.append(Insight(
                icon: "chart.line.uptrend.xyaxis",
                title: "Room for Improvement",
                description: "Try to increase your break frequency to meet your daily goal.",
                color: .orange
            ))
        }
        
        // Check skip rate
        let totalBreaks = recentStats.map { $0.breaksCompleted }.reduce(0, +)
        let totalSkips = recentStats.map { $0.breaksSkipped }.reduce(0, +)
        
        if totalSkips > totalBreaks / 4 {
            insights.append(Insight(
                icon: "exclamationmark.triangle.fill",
                title: "High Skip Rate",
                description: "You're skipping \(Int(Double(totalSkips) / Double(totalBreaks + totalSkips) * 100))% of breaks. Your eyes need rest!",
                color: .red
            ))
        }
        
        // Streak
        let currentStreak = calculateStreak(from: stats)
        if currentStreak >= 3 {
            insights.append(Insight(
                icon: "flame.fill",
                title: "\(currentStreak) Day Streak!",
                description: "You've taken breaks every day for \(currentStreak) days. Amazing!",
                color: .orange
            ))
        }
        
        return insights
    }
    
    private func calculateStreak(from stats: [BreakStats]) -> Int {
        let calendar = Calendar.current
        let sortedStats = stats.sorted { $0.date > $1.date }
        
        var streak = 0
        var currentDate = calendar.startOfDay(for: Date())
        
        for stat in sortedStats {
            if calendar.isDate(stat.date, inSameDayAs: currentDate) && stat.breaksCompleted > 0 {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }
        
        return streak
    }
}

// MARK: - Supporting Types

struct ChartDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let breaks: Int
}

struct Insight {
    let icon: String
    let title: String
    let description: String
    let color: Color
}
