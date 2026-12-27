using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using EyeBreak.Models;

namespace EyeBreak.Views;

public partial class BreakSettingsView : UserControl
{
    private readonly AppSettings _settings = AppSettings.Shared;
    private bool _loading = true;

    public BreakSettingsView()
    {
        InitializeComponent();
        Loaded += OnLoaded;
    }

    private void OnLoaded(object sender, RoutedEventArgs e)
    {
        _loading = true;

        WorkIntervalSlider.Value = _settings.WorkIntervalMinutes;
        WorkIntervalLabel.Text = $"{_settings.WorkIntervalMinutes} min";

        BreakDurationSlider.Value = _settings.BreakDurationSeconds;
        BreakDurationLabel.Text = $"{_settings.BreakDurationSeconds} sec";

        PreBreakSlider.Value = _settings.PreBreakWarningSeconds;
        PreBreakLabel.Text = $"{_settings.PreBreakWarningSeconds} sec";

        ExerciseIntervalSlider.Value = _settings.ExerciseIntervalSeconds;
        ExerciseIntervalLabel.Text = $"{_settings.ExerciseIntervalSeconds} sec";

        ExerciseDurationSlider.Value = _settings.EyeExerciseDurationSeconds / 60;
        ExerciseDurationLabel.Text = $"{_settings.EyeExerciseDurationSeconds / 60} min";

        AllowSkipCheck.IsChecked = _settings.AllowSkippingBreaks;
        UpdateSkipHint();

        GoalLabel.Text = _settings.DailyBreakGoal.ToString();

        BuildBreakStyleCards();

        _loading = false;
    }

    private void BuildBreakStyleCards()
    {
        BreakStylePanel.Children.Clear();
        foreach (var style in Enum.GetValues<BreakStyle>())
        {
            var isSelected = _settings.BreakStyle == style;
            var card = new Border
            {
                Width = 140, Height = 100,
                Margin = new Thickness(0, 0, 10, 0),
                CornerRadius = new CornerRadius(8),
                BorderThickness = new Thickness(isSelected ? 2.5 : 1),
                BorderBrush = isSelected
                    ? (Brush)FindResource("AccentBrush")
                    : new SolidColorBrush(Color.FromRgb(200, 200, 200)),
                Background = new SolidColorBrush(isSelected
                    ? Color.FromArgb(20, 9, 132, 227)
                    : Color.FromRgb(248, 248, 248)),
                Cursor = System.Windows.Input.Cursors.Hand,
                Padding = new Thickness(8)
            };

            var stack = new StackPanel { VerticalAlignment = VerticalAlignment.Center, HorizontalAlignment = HorizontalAlignment.Center };
            stack.Children.Add(new TextBlock
            {
                Text = style switch
                {
                    BreakStyle.BlurScreen => "",
                    BreakStyle.FloatingWindow => "",
                    BreakStyle.EyeExercise => "",
                    _ => ""
                },
                FontFamily = new FontFamily("Segoe MDL2 Assets"),
                FontSize = 24,
                HorizontalAlignment = HorizontalAlignment.Center,
                Foreground = isSelected ? (Brush)FindResource("AccentBrush") : Brushes.Gray
            });
            stack.Children.Add(new TextBlock
            {
                Text = style.DisplayName(),
                FontSize = 12,
                FontWeight = isSelected ? FontWeights.SemiBold : FontWeights.Normal,
                HorizontalAlignment = HorizontalAlignment.Center,
                Margin = new Thickness(0, 6, 0, 0)
            });
            card.Child = stack;

            var s = style;
            card.MouseLeftButtonUp += (_, _) =>
            {
                _settings.BreakStyle = s;
                BreakStyleDesc.Text = s.Description();
                _settings.Save();
                BuildBreakStyleCards();
            };
            BreakStylePanel.Children.Add(card);
        }
        BreakStyleDesc.Text = _settings.BreakStyle.Description();
    }

    private void UpdateSkipHint()
    {
        SkipHint.Text = _settings.AllowSkippingBreaks
            ? "Breaks can be skipped with Esc or a click, or postponed for a few minutes."
            : "Breaks run to the end. Pressing Esc three times still ends one in an emergency.";
    }

    private void WorkInterval_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.WorkIntervalMinutes = (int)WorkIntervalSlider.Value;
        WorkIntervalLabel.Text = $"{_settings.WorkIntervalMinutes} min";
        _settings.Save();
    }

    private void BreakDuration_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.BreakDurationSeconds = (int)BreakDurationSlider.Value;
        BreakDurationLabel.Text = $"{_settings.BreakDurationSeconds} sec";
        _settings.Save();
    }

    private void PreBreak_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.PreBreakWarningSeconds = (int)PreBreakSlider.Value;
        PreBreakLabel.Text = $"{_settings.PreBreakWarningSeconds} sec";
        _settings.Save();
    }

    private void ExerciseInterval_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.ExerciseIntervalSeconds = (int)ExerciseIntervalSlider.Value;
        ExerciseIntervalLabel.Text = $"{_settings.ExerciseIntervalSeconds} sec";
        _settings.Save();
    }

    private void ExerciseDuration_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.EyeExerciseDurationSeconds = (int)ExerciseDurationSlider.Value * 60;
        ExerciseDurationLabel.Text = $"{(int)ExerciseDurationSlider.Value} min";
        _settings.Save();
    }

    private void AllowSkip_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.AllowSkippingBreaks = AllowSkipCheck.IsChecked == true;
        UpdateSkipHint();
        _settings.Save();
    }

    private void GoalDown_Click(object sender, RoutedEventArgs e)
    {
        if (_settings.DailyBreakGoal > 1)
        {
            _settings.DailyBreakGoal--;
            GoalLabel.Text = _settings.DailyBreakGoal.ToString();
            _settings.Save();
        }
    }

    private void GoalUp_Click(object sender, RoutedEventArgs e)
    {
        if (_settings.DailyBreakGoal < 100)
        {
            _settings.DailyBreakGoal++;
            GoalLabel.Text = _settings.DailyBreakGoal.ToString();
            _settings.Save();
        }
    }
}
