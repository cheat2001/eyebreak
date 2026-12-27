using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Threading;
using EyeBreak.Models;
using EyeBreak.Services;

namespace EyeBreak.Views;

public partial class TimerBannerView : UserControl
{
    private readonly TimerService _timer = TimerService.Shared;
    private readonly DispatcherTimer _updateTimer;

    public TimerBannerView()
    {
        InitializeComponent();
        _updateTimer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(250) };
        _updateTimer.Tick += (_, _) => UpdateUI();
        _updateTimer.Start();
        UpdateUI();
    }

    private void UpdateUI()
    {
        StatusLabel.Text = _timer.StatusText.ToUpperInvariant();
        DetailLabel.Text = _timer.DetailText;
        DetailLabel.FontSize = _timer.IsActive ? 24 : 15;

        // Buttons
        StartBtn.Visibility = _timer.State == TimerState.Idle ? Visibility.Visible : Visibility.Collapsed;
        BreakNowBtn.Visibility = _timer.State is TimerState.Working or TimerState.PreBreak ? Visibility.Visible : Visibility.Collapsed;
        PauseBtn.Visibility = _timer.State is TimerState.Working or TimerState.PreBreak ? Visibility.Visible : Visibility.Collapsed;
        ResumeBtn.Visibility = _timer.State == TimerState.Paused ? Visibility.Visible : Visibility.Collapsed;
        StopBtn.Visibility = _timer.State != TimerState.Idle ? Visibility.Visible : Visibility.Collapsed;
        SkipBtn.Visibility = _timer.State == TimerState.Breaking ? Visibility.Visible : Visibility.Collapsed;

        // Icon & color
        var (icon, color) = _timer.State switch
        {
            TimerState.Working => ("", "#0984E3"),
            TimerState.PreBreak => ("", "#F39C12"),
            TimerState.Breaking => ("", "#00B894"),
            TimerState.Paused => ("", "#F1C40F"),
            _ => ("", "#888888")
        };
        StatusIcon.Text = icon;
        var brush = new SolidColorBrush((Color)ColorConverter.ConvertFromString(color));
        StatusIcon.Foreground = brush;

        // Progress bar
        if (ActualWidth > 0)
            ProgressBar.Width = _timer.Progress * ActualWidth;
    }

    private void Start_Click(object sender, RoutedEventArgs e) => _timer.Start();
    private void BreakNow_Click(object sender, RoutedEventArgs e) => _timer.TakeBreakNow();
    private void Pause_Click(object sender, RoutedEventArgs e) => _timer.Pause();
    private void Resume_Click(object sender, RoutedEventArgs e) => _timer.Resume();
    private void Stop_Click(object sender, RoutedEventArgs e) => _timer.Stop();
    private void Skip_Click(object sender, RoutedEventArgs e) => _timer.SkipBreak();
}
