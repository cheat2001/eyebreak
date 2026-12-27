import SwiftUI
import BackgroundTasks
import UserNotifications

@main
struct EyeBreakApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var timerManager = BreakTimerManager.shared
    @StateObject private var settings = AppSettings.shared
    @State private var showBreakOverlay = false

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(timerManager)
                .environmentObject(settings)
                .fullScreenCover(isPresented: $showBreakOverlay) {
                    BreakOverlayView(
                        duration: settings.breakDurationSeconds,
                        style: settings.breakStyle == .eyeExercise ? .exercise : .blur,
                        onSkip: {
                            timerManager.skipBreak()
                            showBreakOverlay = false
                        },
                        onPostpone: { minutes in
                            timerManager.postponeBreak(minutes: minutes)
                            showBreakOverlay = false
                        }
                    )
                }
                .onReceive(timerManager.$state) { state in
                    if case .breaking = state {
                        if settings.breakStyle != .notificationOnly {
                            showBreakOverlay = true
                        }
                    } else if showBreakOverlay {
                        if case .breaking = state {} else {
                            showBreakOverlay = false
                        }
                    }
                }
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        NotificationManager.shared.requestPermission()
        registerBackgroundTasks()

        if AppSettings.shared.autoStartTimer {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                BreakTimerManager.shared.start()
            }
        }

        if AppSettings.shared.ambientRemindersEnabled {
            NotificationManager.shared.scheduleAmbientReminder()
        }
        if AppSettings.shared.waterReminderEnabled {
            NotificationManager.shared.scheduleWaterReminder()
        }

        return true
    }

    private func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.eyebreak.refresh", using: nil) { task in
            self.handleBackgroundRefresh(task: task as! BGAppRefreshTask)
        }
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) {
        let manager = BreakTimerManager.shared
        if manager.state.isActive {
            NotificationManager.shared.scheduleBreakNotification(in: TimeInterval(AppSettings.shared.workIntervalSeconds))
        }
        task.setTaskCompleted(success: true)
        scheduleBackgroundRefresh()
    }

    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: "com.eyebreak.refresh")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}
