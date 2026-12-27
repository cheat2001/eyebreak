import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var timerManager: BreakTimerManager
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        TabView {
            NavigationStack {
                TimerView()
                    .navigationTitle("EyeBreak")
            }
            .tabItem {
                Label("Timer", systemImage: "timer")
            }

            NavigationStack {
                BreakSettingsView()
                    .navigationTitle("Breaks")
            }
            .tabItem {
                Label("Breaks", systemImage: "eye.slash.fill")
            }

            NavigationStack {
                RemindersSettingsView()
                    .navigationTitle("Reminders")
            }
            .tabItem {
                Label("Reminders", systemImage: "bell.badge.fill")
            }

            NavigationStack {
                AppearanceSettingsView()
                    .navigationTitle("Appearance")
            }
            .tabItem {
                Label("Appearance", systemImage: "paintpalette.fill")
            }

            NavigationStack {
                StatsView()
                    .navigationTitle("Statistics")
            }
            .tabItem {
                Label("Stats", systemImage: "chart.bar.fill")
            }

            NavigationStack {
                AboutView()
                    .navigationTitle("About")
            }
            .tabItem {
                Label("About", systemImage: "info.circle.fill")
            }
        }
        .environmentObject(timerManager)
        .environmentObject(settings)
    }
}
