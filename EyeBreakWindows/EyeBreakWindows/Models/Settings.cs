using System.ComponentModel;
using System.IO;
using System.Runtime.CompilerServices;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace EyeBreak.Models;

public class AppSettings : INotifyPropertyChanged
{
    private static AppSettings? _instance;
    public static AppSettings Shared => _instance ??= Load();

    public event PropertyChangedEventHandler? PropertyChanged;

    private static readonly string SettingsDir =
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "EyeBreak");
    private static readonly string SettingsPath = Path.Combine(SettingsDir, "settings.json");
    private static readonly string StatsPath = Path.Combine(SettingsDir, "stats.json");

    // Timer
    private int _workIntervalMinutes = 20;
    private int _breakDurationSeconds = 20;
    private int _preBreakWarningSeconds = 30;
    private BreakStyle _breakStyle = BreakStyle.BlurScreen;
    private bool _soundEnabled = true;
    private SessionType _sessionType = SessionType.Standard;
    private bool _autoStartTimer = true;
    private int _dailyBreakGoal = 24;
    private int _exerciseIntervalSeconds = 3;
    private int _eyeExerciseDurationSeconds = 300;
    private bool _allowSkippingBreaks = true;
    private bool _idleDetectionEnabled = true;
    private int _idleThresholdMinutes = 5;
    private bool _showTrayCountdown = true;
    private bool _launchAtLogin;

    // Ambient
    private bool _ambientRemindersEnabled;
    private int _ambientReminderIntervalMinutes = 5;
    private int _ambientReminderDurationSeconds = 8;
    private AmbientReminderStyle _ambientReminderStyle = AmbientReminderStyle.Banner;
    private bool _useCustomReminder;
    private string _customReminderMessage = "";

    // Water
    private bool _waterReminderEnabled;
    private double _waterReminderInterval = 3600;
    private WaterReminderStyle _waterReminderStyle = WaterReminderStyle.Drop;
    private bool _useCustomWaterReminder;
    private string _customWaterReminderMessage = "";

    // Schedule
    private bool _smartScheduleEnabled;
    private double _workHoursStart = 9.0;
    private double _workHoursEnd = 17.0;
    private bool _pauseOnWeekends = true;
    private HashSet<int> _activeDays = [2, 3, 4, 5, 6];

    // Theme
    private string _breakThemeId = "";
    private string _ambientThemeId = "";
    private string _waterThemeId = "";

    // Properties
    public int WorkIntervalMinutes { get => _workIntervalMinutes; set => Set(ref _workIntervalMinutes, value); }
    public int BreakDurationSeconds { get => _breakDurationSeconds; set => Set(ref _breakDurationSeconds, value); }
    public int PreBreakWarningSeconds { get => _preBreakWarningSeconds; set => Set(ref _preBreakWarningSeconds, value); }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public BreakStyle BreakStyle { get => _breakStyle; set => Set(ref _breakStyle, value); }
    public bool SoundEnabled { get => _soundEnabled; set => Set(ref _soundEnabled, value); }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public SessionType SessionType
    {
        get => _sessionType;
        set
        {
            if (Set(ref _sessionType, value) && value != SessionType.Custom)
            {
                WorkIntervalMinutes = value.WorkMinutes();
                BreakDurationSeconds = value.BreakSeconds();
            }
        }
    }

    public bool AutoStartTimer { get => _autoStartTimer; set => Set(ref _autoStartTimer, value); }
    public int DailyBreakGoal { get => _dailyBreakGoal; set => Set(ref _dailyBreakGoal, value); }
    public int ExerciseIntervalSeconds { get => _exerciseIntervalSeconds; set => Set(ref _exerciseIntervalSeconds, value); }
    public int EyeExerciseDurationSeconds { get => _eyeExerciseDurationSeconds; set => Set(ref _eyeExerciseDurationSeconds, value); }
    public bool AllowSkippingBreaks { get => _allowSkippingBreaks; set => Set(ref _allowSkippingBreaks, value); }
    public bool IdleDetectionEnabled { get => _idleDetectionEnabled; set => Set(ref _idleDetectionEnabled, value); }
    public int IdleThresholdMinutes { get => _idleThresholdMinutes; set => Set(ref _idleThresholdMinutes, value); }
    public bool ShowTrayCountdown { get => _showTrayCountdown; set => Set(ref _showTrayCountdown, value); }
    public bool LaunchAtLogin { get => _launchAtLogin; set => Set(ref _launchAtLogin, value); }

    public bool AmbientRemindersEnabled { get => _ambientRemindersEnabled; set => Set(ref _ambientRemindersEnabled, value); }
    public int AmbientReminderIntervalMinutes { get => _ambientReminderIntervalMinutes; set => Set(ref _ambientReminderIntervalMinutes, value); }
    public int AmbientReminderDurationSeconds { get => _ambientReminderDurationSeconds; set => Set(ref _ambientReminderDurationSeconds, value); }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public AmbientReminderStyle AmbientReminderStyle { get => _ambientReminderStyle; set => Set(ref _ambientReminderStyle, value); }
    public bool UseCustomReminder { get => _useCustomReminder; set => Set(ref _useCustomReminder, value); }
    public string CustomReminderMessage { get => _customReminderMessage; set => Set(ref _customReminderMessage, value); }

    public bool WaterReminderEnabled { get => _waterReminderEnabled; set => Set(ref _waterReminderEnabled, value); }
    public double WaterReminderInterval { get => _waterReminderInterval; set => Set(ref _waterReminderInterval, value); }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public WaterReminderStyle WaterReminderStyle { get => _waterReminderStyle; set => Set(ref _waterReminderStyle, value); }
    public bool UseCustomWaterReminder { get => _useCustomWaterReminder; set => Set(ref _useCustomWaterReminder, value); }
    public string CustomWaterReminderMessage { get => _customWaterReminderMessage; set => Set(ref _customWaterReminderMessage, value); }

    public bool SmartScheduleEnabled { get => _smartScheduleEnabled; set => Set(ref _smartScheduleEnabled, value); }
    public double WorkHoursStart { get => _workHoursStart; set => Set(ref _workHoursStart, value); }
    public double WorkHoursEnd { get => _workHoursEnd; set => Set(ref _workHoursEnd, value); }
    public bool PauseOnWeekends { get => _pauseOnWeekends; set => Set(ref _pauseOnWeekends, value); }
    public HashSet<int> ActiveDays { get => _activeDays; set => Set(ref _activeDays, value); }

    public string BreakThemeId { get => _breakThemeId; set => Set(ref _breakThemeId, value); }
    public string AmbientThemeId { get => _ambientThemeId; set => Set(ref _ambientThemeId, value); }
    public string WaterThemeId { get => _waterThemeId; set => Set(ref _waterThemeId, value); }

    [JsonIgnore]
    public int WorkIntervalSeconds => WorkIntervalMinutes * 60;
    [JsonIgnore]
    public int IdleThresholdSeconds => IdleThresholdMinutes * 60;

    [JsonIgnore]
    public bool ShouldShowBreaksNow
    {
        get
        {
            if (!SmartScheduleEnabled) return true;
            var now = DateTime.Now;
            var weekday = (int)now.DayOfWeek + 1; // 1=Sun..7=Sat
            if (!ActiveDays.Contains(weekday)) return false;
            var currentTime = now.Hour + now.Minute / 60.0;
            return WorkHoursStart <= WorkHoursEnd
                ? currentTime >= WorkHoursStart && currentTime < WorkHoursEnd
                : currentTime >= WorkHoursStart || currentTime < WorkHoursEnd;
        }
    }

    public ColorTheme GetTheme(string themeId)
    {
        if (string.IsNullOrEmpty(themeId) || themeId == "standard")
            return ColorTheme.Default;
        if (themeId == "random")
            return ColorTheme.Random();
        var builtIn = BuiltInTheme.Named(themeId);
        return builtIn?.Theme ?? ColorTheme.Default;
    }

    public ColorTheme BreakTheme => GetTheme(BreakThemeId);
    public ColorTheme AmbientTheme => GetTheme(AmbientThemeId);
    public ColorTheme WaterTheme => string.IsNullOrEmpty(WaterThemeId) ? ColorTheme.WaterDefault : GetTheme(WaterThemeId);

    public string TimeString(double hour)
    {
        var h = (int)hour;
        var m = (int)((hour - h) * 60);
        var isPm = h >= 12;
        var display = h > 12 ? h - 12 : (h == 0 ? 12 : h);
        return $"{display}:{m:D2} {(isPm ? "PM" : "AM")}";
    }

    public static string DayName(int weekday) => weekday switch
    {
        1 => "Sun", 2 => "Mon", 3 => "Tue", 4 => "Wed",
        5 => "Thu", 6 => "Fri", 7 => "Sat", _ => ""
    };

    // Statistics
    public void UpdateStats(int breaksCompleted = 0, int breaksSkipped = 0, int breakTime = 0)
    {
        var allStats = GetAllStats();
        var today = DateTime.Today;
        var todayStats = allStats.FirstOrDefault(s => s.Date.Date == today) ?? new BreakStats { Date = today };
        todayStats.BreaksCompleted += breaksCompleted;
        todayStats.BreaksSkipped += breaksSkipped;
        todayStats.TotalBreakTime += breakTime;
        allStats.RemoveAll(s => s.Date.Date == today);
        allStats.Add(todayStats);
        allStats.Sort((a, b) => b.Date.CompareTo(a.Date));
        if (allStats.Count > 30) allStats = allStats.Take(30).ToList();
        SaveStats(allStats);
    }

    public BreakStats GetTodayStats()
    {
        var allStats = GetAllStats();
        return allStats.FirstOrDefault(s => s.Date.Date == DateTime.Today)
               ?? new BreakStats { Date = DateTime.Today };
    }

    public List<BreakStats> GetAllStats()
    {
        try
        {
            if (!File.Exists(StatsPath)) return [];
            var json = File.ReadAllText(StatsPath);
            return JsonSerializer.Deserialize<List<BreakStats>>(json) ?? [];
        }
        catch { return []; }
    }

    private void SaveStats(List<BreakStats> stats)
    {
        try
        {
            Directory.CreateDirectory(SettingsDir);
            File.WriteAllText(StatsPath, JsonSerializer.Serialize(stats, new JsonSerializerOptions { WriteIndented = true }));
        }
        catch { }
    }

    public void ResetStats()
    {
        try { if (File.Exists(StatsPath)) File.Delete(StatsPath); } catch { }
    }

    public void ResetToDefaults()
    {
        WorkIntervalMinutes = 20;
        BreakDurationSeconds = 20;
        PreBreakWarningSeconds = 30;
        BreakStyle = BreakStyle.BlurScreen;
        SoundEnabled = true;
        SessionType = SessionType.Standard;
        IdleDetectionEnabled = true;
        IdleThresholdMinutes = 5;
        AllowSkippingBreaks = true;
        AmbientReminderStyle = AmbientReminderStyle.Banner;
        ShowTrayCountdown = true;
        DailyBreakGoal = 24;
        Save();
    }

    // Persistence
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        WriteIndented = true,
        Converters = { new JsonStringEnumConverter() }
    };

    public void Save()
    {
        try
        {
            Directory.CreateDirectory(SettingsDir);
            File.WriteAllText(SettingsPath, JsonSerializer.Serialize(this, JsonOpts));
        }
        catch { }
    }

    public static AppSettings Load()
    {
        try
        {
            if (File.Exists(SettingsPath))
            {
                var json = File.ReadAllText(SettingsPath);
                var settings = JsonSerializer.Deserialize<AppSettings>(json, JsonOpts);
                if (settings != null)
                {
                    _instance = settings;
                    return settings;
                }
            }
        }
        catch { }
        return new AppSettings();
    }

    private bool Set<T>(ref T field, T value, [CallerMemberName] string? name = null)
    {
        if (EqualityComparer<T>.Default.Equals(field, value)) return false;
        field = value;
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
        return true;
    }
}

public class BreakStats
{
    public DateTime Date { get; set; } = DateTime.Today;
    public int BreaksCompleted { get; set; }
    public int BreaksSkipped { get; set; }
    public int TotalBreakTime { get; set; }
}
