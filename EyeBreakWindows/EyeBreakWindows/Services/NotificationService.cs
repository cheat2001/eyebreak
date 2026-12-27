using Microsoft.Toolkit.Uwp.Notifications;

namespace EyeBreak.Services;

public class NotificationService
{
    private static NotificationService? _instance;
    public static NotificationService Shared => _instance ??= new NotificationService();

    public void ShowBreakNotification()
    {
        new ToastContentBuilder()
            .AddText("Time for a Break")
            .AddText("Look at something 20 feet away for 20 seconds.")
            .SetToastScenario(ToastScenario.Reminder)
            .Show();
    }

    public void ShowPreBreakNotification(int seconds)
    {
        new ToastContentBuilder()
            .AddText("Break Coming Up")
            .AddText($"Your break starts in {seconds} seconds.")
            .Show();
    }

    public void ShowAmbientReminder(string message)
    {
        new ToastContentBuilder()
            .AddText("Reminder")
            .AddText(message)
            .Show();
    }

    public void ShowWaterReminder()
    {
        new ToastContentBuilder()
            .AddText("Stay Hydrated")
            .AddText("Time to drink some water!")
            .Show();
    }

    public void ClearAll()
    {
        try { ToastNotificationManagerCompat.History.Clear(); } catch { }
    }
}
