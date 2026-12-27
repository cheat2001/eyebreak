using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using EyeBreak.Models;

namespace EyeBreak.Views;

public partial class StatsView : UserControl
{
    private readonly AppSettings _settings = AppSettings.Shared;

    public StatsView()
    {
        InitializeComponent();
        Loaded += (_, _) => Refresh();
    }

    private void Refresh()
    {
        var today = _settings.GetTodayStats();
        TodayCompleted.Text = today.BreaksCompleted.ToString();
        TodaySkipped.Text = today.BreaksSkipped.ToString();
        TodayTime.Text = today.TotalBreakTime >= 60
            ? $"{today.TotalBreakTime / 60}m"
            : $"{today.TotalBreakTime}s";

        var goal = _settings.DailyBreakGoal;
        GoalProgress.Text = $"{today.BreaksCompleted} / {goal} breaks";
        var pct = goal > 0 ? Math.Min(100, today.BreaksCompleted * 100 / goal) : 0;
        GoalPercent.Text = $"{pct}%";

        GoalBar.Width = ActualWidth > 60
            ? Math.Max(0, (ActualWidth - 60) * pct / 100.0)
            : 0;

        // History
        HistoryPanel.Children.Clear();
        var allStats = _settings.GetAllStats();
        for (var i = 0; i < 7; i++)
        {
            var date = DateTime.Today.AddDays(-i);
            var stats = allStats.FirstOrDefault(s => s.Date.Date == date.Date);

            var row = new Grid { Margin = new Thickness(0, 4, 0, 4) };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var dateText = new TextBlock
            {
                Text = i == 0 ? "Today" : i == 1 ? "Yesterday" : date.ToString("ddd, MMM d"),
                FontWeight = i == 0 ? FontWeights.SemiBold : FontWeights.Normal
            };
            Grid.SetColumn(dateText, 0);
            row.Children.Add(dateText);

            var completed = new TextBlock
            {
                Text = stats != null ? $"{stats.BreaksCompleted} breaks" : "No data",
                Foreground = stats != null ? (Brush)FindResource("AccentBrush") : (Brush)FindResource("SubtleText"),
                Margin = new Thickness(0, 0, 16, 0)
            };
            Grid.SetColumn(completed, 1);
            row.Children.Add(completed);

            var time = new TextBlock
            {
                Text = stats != null ? $"{stats.TotalBreakTime / 60}m" : "",
                Foreground = (Brush)FindResource("SubtleText")
            };
            Grid.SetColumn(time, 2);
            row.Children.Add(time);

            HistoryPanel.Children.Add(row);

            if (i < 6)
                HistoryPanel.Children.Add(new Separator { Margin = new Thickness(0, 4, 0, 4) });
        }
    }

    private void ResetStats_Click(object sender, RoutedEventArgs e)
    {
        var result = MessageBox.Show("Reset all statistics?", "EyeBreak",
            MessageBoxButton.YesNo, MessageBoxImage.Question);
        if (result == MessageBoxResult.Yes)
        {
            _settings.ResetStats();
            Refresh();
        }
    }
}
