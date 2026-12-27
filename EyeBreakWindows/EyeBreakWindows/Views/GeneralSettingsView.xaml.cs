using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Threading;
using EyeBreak.Models;
using EyeBreak.Services;

namespace EyeBreak.Views;

public partial class GeneralSettingsView : UserControl
{
    private readonly AppSettings _settings = AppSettings.Shared;
    private readonly TimerService _timer = TimerService.Shared;
    private readonly DispatcherTimer _refreshTimer;
    private bool _loading = true;

    private static readonly string[] DayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

    private static readonly (string name, double start, double end, int[] days)[] Presets =
    [
        ("Standard (9-5)", 9, 17, [2,3,4,5,6]),
        ("Flexible (8-6)", 8, 18, [2,3,4,5,6]),
        ("Early Bird (6-2)", 6, 14, [2,3,4,5,6]),
        ("Night Owl (2-10)", 14, 22, [2,3,4,5,6]),
        ("24/7", 0, 24, [1,2,3,4,5,6,7]),
    ];

    public GeneralSettingsView()
    {
        InitializeComponent();
        Loaded += OnLoaded;
        _refreshTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        _refreshTimer.Tick += (_, _) => RefreshTimers();
        _refreshTimer.Start();
    }

    private void OnLoaded(object sender, RoutedEventArgs e)
    {
        _loading = true;

        AutoStartCheck.IsChecked = _settings.AutoStartTimer;
        SoundCheck.IsChecked = _settings.SoundEnabled;
        TrayCountdownCheck.IsChecked = _settings.ShowTrayCountdown;
        IdleCheck.IsChecked = _settings.IdleDetectionEnabled;
        IdleThresholdPanel.Visibility = _settings.IdleDetectionEnabled ? Visibility.Visible : Visibility.Collapsed;

        foreach (ComboBoxItem item in IdleThresholdCombo.Items)
            if (item.Tag?.ToString() == _settings.IdleThresholdMinutes.ToString())
                IdleThresholdCombo.SelectedItem = item;

        foreach (ComboBoxItem item in SessionTypeCombo.Items)
            if (item.Tag?.ToString() == _settings.SessionType.ToString())
                SessionTypeCombo.SelectedItem = item;

        SmartScheduleCheck.IsChecked = _settings.SmartScheduleEnabled;
        SchedulePanel.Visibility = _settings.SmartScheduleEnabled ? Visibility.Visible : Visibility.Collapsed;

        // Populate hour combos
        StartHourCombo.Items.Clear();
        EndHourCombo.Items.Clear();
        for (var h = 0; h < 24; h++)
        {
            var text = _settings.TimeString(h);
            StartHourCombo.Items.Add(new ComboBoxItem { Content = text, Tag = h });
            EndHourCombo.Items.Add(new ComboBoxItem { Content = text, Tag = h });
        }
        StartHourCombo.SelectedIndex = (int)_settings.WorkHoursStart;
        EndHourCombo.SelectedIndex = (int)_settings.WorkHoursEnd;

        // Presets
        PresetsPanel.Children.Clear();
        foreach (var (name, start, end, days) in Presets)
        {
            var btn = new Button
            {
                Content = name,
                Margin = new Thickness(0, 0, 8, 8),
                Padding = new Thickness(12, 6, 12, 6),
                Style = (Style)FindResource("SecondaryButton")
            };
            var s = start; var en = end; var d = days;
            btn.Click += (_, _) =>
            {
                _settings.WorkHoursStart = s;
                _settings.WorkHoursEnd = en;
                _settings.ActiveDays = new HashSet<int>(d);
                StartHourCombo.SelectedIndex = (int)s;
                EndHourCombo.SelectedIndex = (int)en;
                BuildDaysPanel();
                _settings.Save();
            };
            PresetsPanel.Children.Add(btn);
        }

        BuildDaysPanel();
        _loading = false;
    }

    private void BuildDaysPanel()
    {
        DaysPanel.Children.Clear();
        for (var i = 1; i <= 7; i++)
        {
            var day = i;
            var isActive = _settings.ActiveDays.Contains(day);
            var btn = new Button
            {
                Content = DayNames[day - 1],
                Width = 50, Height = 36,
                Margin = new Thickness(0, 0, 6, 0),
                FontSize = 11, FontWeight = FontWeights.SemiBold,
                Background = isActive ? (Brush)FindResource("AccentBrush") : new SolidColorBrush(Color.FromRgb(240, 240, 240)),
                Foreground = isActive ? Brushes.White : new SolidColorBrush(Color.FromRgb(136, 136, 136)),
                BorderThickness = new Thickness(1),
                BorderBrush = isActive ? (Brush)FindResource("AccentBrush") : new SolidColorBrush(Color.FromRgb(200, 200, 200)),
                Cursor = System.Windows.Input.Cursors.Hand
            };
            btn.Click += (_, _) =>
            {
                if (_settings.ActiveDays.Contains(day))
                    _settings.ActiveDays.Remove(day);
                else
                    _settings.ActiveDays.Add(day);
                _settings.Save();
                BuildDaysPanel();
            };
            DaysPanel.Children.Add(btn);
        }
    }

    private void RefreshTimers()
    {
        EyeBreakStatus.Text = _timer.State switch
        {
            TimerState.Idle => "Off",
            TimerState.Working => "Counting down to your next break",
            TimerState.PreBreak => "Break starting soon",
            TimerState.Breaking => "On a break",
            TimerState.Paused => _timer.CurrentPauseReason?.DisplayText() ?? "Paused",
            _ => "Off"
        };
        EyeBreakCountdown.Text = _timer.IsActive ? _timer.FormattedTime : "--:--";
        AmbientStatus.Text = _settings.AmbientRemindersEnabled ? "On" : "Off";
        WaterStatus.Text = _settings.WaterReminderEnabled ? "On" : "Off";
    }

    private void AutoStart_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.AutoStartTimer = AutoStartCheck.IsChecked == true;
        _settings.Save();
    }

    private void Sound_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.SoundEnabled = SoundCheck.IsChecked == true;
        _settings.Save();
    }

    private void TrayCountdown_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.ShowTrayCountdown = TrayCountdownCheck.IsChecked == true;
        _settings.Save();
    }

    private void Idle_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.IdleDetectionEnabled = IdleCheck.IsChecked == true;
        IdleThresholdPanel.Visibility = _settings.IdleDetectionEnabled ? Visibility.Visible : Visibility.Collapsed;
        _settings.Save();
    }

    private void IdleThreshold_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (_loading) return;
        if (IdleThresholdCombo.SelectedItem is ComboBoxItem item && int.TryParse(item.Tag?.ToString(), out var mins))
        {
            _settings.IdleThresholdMinutes = mins;
            _settings.Save();
        }
    }

    private void SessionType_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (_loading) return;
        if (SessionTypeCombo.SelectedItem is ComboBoxItem item && item.Tag is string tag)
        {
            _settings.SessionType = Enum.Parse<SessionType>(tag);
            SessionTypeDesc.Text = _settings.SessionType switch
            {
                SessionType.Standard => "20-20-20 rule: Every 20 minutes, look 20 feet away for 20 seconds",
                SessionType.Pomodoro => "Pomodoro technique: 25 minutes of work, 5 minutes break",
                SessionType.Custom => "Customize your own work and break intervals",
                _ => ""
            };
            _settings.Save();
        }
    }

    private void SmartSchedule_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.SmartScheduleEnabled = SmartScheduleCheck.IsChecked == true;
        SchedulePanel.Visibility = _settings.SmartScheduleEnabled ? Visibility.Visible : Visibility.Collapsed;
        _settings.Save();
    }

    private void WorkHours_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (_loading) return;
        if (StartHourCombo.SelectedItem is ComboBoxItem s && s.Tag is int start)
            _settings.WorkHoursStart = start;
        if (EndHourCombo.SelectedItem is ComboBoxItem en && en.Tag is int end)
            _settings.WorkHoursEnd = end;
        _settings.Save();
    }

    private void Reset_Click(object sender, RoutedEventArgs e)
    {
        var result = MessageBox.Show("Reset all settings to defaults?", "EyeBreak",
            MessageBoxButton.YesNo, MessageBoxImage.Question);
        if (result == MessageBoxResult.Yes)
        {
            _settings.ResetToDefaults();
            OnLoaded(this, new RoutedEventArgs());
        }
    }
}
