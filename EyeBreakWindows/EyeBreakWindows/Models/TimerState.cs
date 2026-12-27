namespace EyeBreak.Models;

public enum TimerState
{
    Idle,
    Working,
    PreBreak,
    Breaking,
    Paused
}

public enum PauseReason
{
    Manual,
    Idle,
    SystemSleep,
    ScreenLocked,
    Schedule
}

public enum PauseDuration
{
    Minutes15,
    Minutes30,
    Hour1,
    Hours2,
    UntilTomorrow,
    Indefinitely
}

public enum BreakStyle
{
    BlurScreen,
    FloatingWindow,
    EyeExercise
}

public enum SessionType
{
    Standard,
    Pomodoro,
    Custom
}

public enum WaterReminderStyle
{
    Drop,
    BlurScreen,
    Ambient
}

public enum AmbientReminderStyle
{
    Face,
    Banner
}

public static class PauseDurationExtensions
{
    public static string Title(this PauseDuration duration) => duration switch
    {
        PauseDuration.Minutes15 => "15 Minutes",
        PauseDuration.Minutes30 => "30 Minutes",
        PauseDuration.Hour1 => "1 Hour",
        PauseDuration.Hours2 => "2 Hours",
        PauseDuration.UntilTomorrow => "Until Tomorrow",
        PauseDuration.Indefinitely => "Until I Resume",
        _ => ""
    };

    public static DateTime? EndDate(this PauseDuration duration)
    {
        var now = DateTime.Now;
        return duration switch
        {
            PauseDuration.Minutes15 => now.AddMinutes(15),
            PauseDuration.Minutes30 => now.AddMinutes(30),
            PauseDuration.Hour1 => now.AddHours(1),
            PauseDuration.Hours2 => now.AddHours(2),
            PauseDuration.UntilTomorrow => now.Date.AddDays(1),
            PauseDuration.Indefinitely => null,
            _ => null
        };
    }
}

public static class PauseReasonExtensions
{
    public static string Detail(this PauseReason reason) => reason switch
    {
        PauseReason.Manual => "by you",
        PauseReason.Idle => "you're away",
        PauseReason.SystemSleep => "PC was asleep",
        PauseReason.ScreenLocked => "screen locked",
        PauseReason.Schedule => "outside work hours",
        _ => ""
    };

    public static string DisplayText(this PauseReason reason) =>
        reason == PauseReason.Manual ? "Paused" : $"Paused - {reason.Detail()}";

    public static string Icon(this PauseReason reason) => reason switch
    {
        PauseReason.Manual => "",
        PauseReason.Idle => "",
        PauseReason.SystemSleep => "",
        PauseReason.ScreenLocked => "",
        PauseReason.Schedule => "",
        _ => ""
    };
}

public static class SessionTypeExtensions
{
    public static string DisplayName(this SessionType type) => type switch
    {
        SessionType.Standard => "20-20-20",
        SessionType.Pomodoro => "Pomodoro (25/5)",
        SessionType.Custom => "Custom",
        _ => ""
    };

    public static int WorkMinutes(this SessionType type) => type switch
    {
        SessionType.Standard => 20,
        SessionType.Pomodoro => 25,
        SessionType.Custom => 20,
        _ => 20
    };

    public static int BreakSeconds(this SessionType type) => type switch
    {
        SessionType.Standard => 20,
        SessionType.Pomodoro => 300,
        SessionType.Custom => 20,
        _ => 20
    };
}

public static class BreakStyleExtensions
{
    public static string DisplayName(this BreakStyle style) => style switch
    {
        BreakStyle.BlurScreen => "Blur Screen",
        BreakStyle.FloatingWindow => "Floating Window",
        BreakStyle.EyeExercise => "Eye Exercise",
        _ => ""
    };

    public static string Description(this BreakStyle style) => style switch
    {
        BreakStyle.BlurScreen => "Blur your screen during breaks",
        BreakStyle.FloatingWindow => "Show a small floating reminder window",
        BreakStyle.EyeExercise => "Guided eye exercise instructions",
        _ => ""
    };
}
