using System.Windows;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Threading;
using EyeBreak.Models;
using EyeBreak.Services;

namespace EyeBreak.Views;

public partial class BreakOverlayWindow : Window
{
    private readonly AppSettings _settings = AppSettings.Shared;
    private readonly TimerService _timer = TimerService.Shared;
    private readonly DispatcherTimer _countdownTimer;
    private readonly DispatcherTimer? _exerciseTimer;
    private readonly DateTime _endDate;
    private int _escCount;
    private int _exercisePhase;

    private static readonly string[] Tips =
    [
        "Blink slowly a few times to refresh your eyes",
        "Let your shoulders drop and unclench your jaw",
        "Look out of a window and let your focus drift",
        "Roll your neck gently from side to side",
        "Take a slow, deep breath in — and out",
        "Stand up and stretch if you can"
    ];

    private static readonly (string name, double x, double y, Color color)[] ExercisePattern =
    [
        ("Look at Center", 0, 0, Colors.White),
        ("Look Left", -130, 0, Colors.DodgerBlue),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Right", 130, 0, Colors.DodgerBlue),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Up", 0, -130, Colors.LimeGreen),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Down", 0, 130, Colors.LimeGreen),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Top-Left", -100, -100, Colors.MediumPurple),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Top-Right", 100, -100, Colors.MediumPurple),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Bottom-Left", -100, 100, Colors.MediumPurple),
        ("Look at Center", 0, 0, Colors.White),
        ("Look Bottom-Right", 100, 100, Colors.MediumPurple)
    ];

    public BreakOverlayWindow()
    {
        InitializeComponent();

        _endDate = DateTime.Now.AddSeconds(_settings.BreakDurationSeconds);

        // Apply theme
        var theme = _settings.BreakTheme;
        BgStop1.Color = Color.FromArgb(0xBF, theme.BackgroundColor.R, theme.BackgroundColor.G, theme.BackgroundColor.B);
        BgStop2.Color = Color.FromArgb(0xA8, theme.BackgroundColor.R, theme.BackgroundColor.G, theme.BackgroundColor.B);
        BgStop3.Color = Color.FromArgb(0xB8, theme.BackgroundColor.R, theme.BackgroundColor.G, theme.BackgroundColor.B);
        ArcBrush.Color = theme.AccentColor;

        // Set tip
        TipText.Text = Tips[Random.Shared.Next(Tips.Length)];

        // Show exercise or standard
        if (_settings.BreakStyle == BreakStyle.EyeExercise)
        {
            StandardContent.Visibility = Visibility.Collapsed;
            ExerciseContent.Visibility = Visibility.Visible;

            _exerciseTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(_settings.ExerciseIntervalSeconds) };
            _exerciseTimer.Tick += OnExerciseTick;
            _exerciseTimer.Start();
        }

        // Skip controls
        if (!_settings.AllowSkippingBreaks)
        {
            Postpone1Btn.Visibility = Visibility.Collapsed;
            Postpone5Btn.Visibility = Visibility.Collapsed;
            SkipHint.Text = "This break can't be skipped. Look away and let your eyes rest.";
        }

        // Countdown timer
        _countdownTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        _countdownTimer.Tick += OnCountdownTick;
        _countdownTimer.Start();

        // Fade in
        Loaded += (_, _) =>
        {
            var fadeIn = new DoubleAnimation(0, 1, TimeSpan.FromMilliseconds(450))
            {
                EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut }
            };
            BackgroundBorder.BeginAnimation(OpacityProperty, fadeIn);
        };

        MouseLeftButtonDown += (_, _) =>
        {
            if (_settings.AllowSkippingBreaks) Skip();
        };
    }

    private void OnCountdownTick(object? sender, EventArgs e)
    {
        var remaining = Math.Max(0, (int)(_endDate - DateTime.Now).TotalSeconds);

        if (remaining >= 60)
        {
            CountdownText.Text = $"{remaining / 60}:{remaining % 60:D2}";
            CountdownText.FontSize = 40;
            CountdownUnit.Text = "REMAINING";
        }
        else
        {
            CountdownText.Text = remaining.ToString();
            CountdownText.FontSize = 52;
            CountdownUnit.Text = "SECONDS";
        }

        ExerciseCountdown.Text = $"Break ends in: {remaining}s";

        // Update arc (approximate)
        UpdateTimerArc(remaining);

        if (remaining <= 0)
        {
            _countdownTimer.Stop();
            _exerciseTimer?.Stop();
            Close();
        }
    }

    private void UpdateTimerArc(int remaining)
    {
        var total = _settings.BreakDurationSeconds;
        if (total <= 0) return;
        var progress = (double)remaining / total;
        var angle = progress * 360;
        if (angle <= 0) { TimerArc.Data = null; return; }

        var radius = 62.0;
        var center = 70.0;
        var startAngle = -90.0;
        var endAngle = startAngle + angle;

        var startRad = startAngle * Math.PI / 180;
        var endRad = endAngle * Math.PI / 180;

        var x1 = center + radius * Math.Cos(startRad);
        var y1 = center + radius * Math.Sin(startRad);
        var x2 = center + radius * Math.Cos(endRad);
        var y2 = center + radius * Math.Sin(endRad);

        var largeArc = angle > 180;
        var geometry = new StreamGeometry();
        using (var ctx = geometry.Open())
        {
            ctx.BeginFigure(new Point(x1, y1), false, false);
            ctx.ArcTo(new Point(x2, y2), new Size(radius, radius), 0, largeArc,
                SweepDirection.Clockwise, true, true);
        }
        geometry.Freeze();
        TimerArc.Data = geometry;
    }

    private void OnExerciseTick(object? sender, EventArgs e)
    {
        _exercisePhase = (_exercisePhase + 1) % ExercisePattern.Length;
        var (name, x, y, color) = ExercisePattern[_exercisePhase];

        DirectionLabel.Text = name;
        DotBrush.Color = color;

        var xAnim = new DoubleAnimation(x, TimeSpan.FromMilliseconds(600))
        {
            EasingFunction = new CubicEase { EasingMode = EasingMode.EaseInOut }
        };
        var yAnim = new DoubleAnimation(y, TimeSpan.FromMilliseconds(600))
        {
            EasingFunction = new CubicEase { EasingMode = EasingMode.EaseInOut }
        };
        DotTransform.BeginAnimation(TranslateTransform.XProperty, xAnim);
        DotTransform.BeginAnimation(TranslateTransform.YProperty, yAnim);
    }

    private void Window_KeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Escape)
        {
            if (_settings.AllowSkippingBreaks)
            {
                Skip();
            }
            else
            {
                _escCount++;
                if (_escCount >= 3) Skip();
            }
        }
    }

    private void Skip()
    {
        _countdownTimer.Stop();
        _exerciseTimer?.Stop();
        _timer.SkipBreak();
        Close();
    }

    private void Postpone1_Click(object sender, RoutedEventArgs e)
    {
        _countdownTimer.Stop();
        _exerciseTimer?.Stop();
        _timer.PostponeBreak(1);
        Close();
    }

    private void Postpone5_Click(object sender, RoutedEventArgs e)
    {
        _countdownTimer.Stop();
        _exerciseTimer?.Stop();
        _timer.PostponeBreak(5);
        Close();
    }
}
