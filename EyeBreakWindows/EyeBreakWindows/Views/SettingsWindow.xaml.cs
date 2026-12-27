using System.Windows;
using System.Windows.Controls;

namespace EyeBreak.Views;

public partial class SettingsWindow : Window
{
    private readonly GeneralSettingsView _generalView = new();
    private readonly BreakSettingsView _breakView = new();
    private readonly RemindersSettingsView _remindersView = new();
    private readonly AppearanceSettingsView _appearanceView = new();
    private readonly StatsView _statsView = new();
    private readonly AboutView _aboutView = new();

    public SettingsWindow()
    {
        InitializeComponent();
        ContentArea.Content = _generalView;
    }

    private void NavList_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (NavList.SelectedItem is ListBoxItem item && item.Tag is string tag)
        {
            ContentArea.Content = tag switch
            {
                "General" => _generalView,
                "Breaks" => _breakView,
                "Reminders" => _remindersView,
                "Appearance" => _appearanceView,
                "Statistics" => _statsView,
                "About" => _aboutView,
                _ => _generalView
            };
        }
    }

    protected override void OnClosing(System.ComponentModel.CancelEventArgs e)
    {
        e.Cancel = true;
        Hide();
    }
}
