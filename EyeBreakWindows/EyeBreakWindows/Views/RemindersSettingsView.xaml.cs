using System.Windows;
using System.Windows.Controls;
using EyeBreak.Models;
using EyeBreak.Services;

namespace EyeBreak.Views;

public partial class RemindersSettingsView : UserControl
{
    private readonly AppSettings _settings = AppSettings.Shared;
    private bool _loading = true;

    public RemindersSettingsView()
    {
        InitializeComponent();
        Loaded += OnLoaded;
    }

    private void OnLoaded(object sender, RoutedEventArgs e)
    {
        _loading = true;

        AmbientCheck.IsChecked = _settings.AmbientRemindersEnabled;
        AmbientPanel.Visibility = _settings.AmbientRemindersEnabled ? Visibility.Visible : Visibility.Collapsed;

        foreach (ComboBoxItem item in AmbientStyleCombo.Items)
            if (item.Tag?.ToString() == _settings.AmbientReminderStyle.ToString())
                AmbientStyleCombo.SelectedItem = item;

        AmbientIntervalSlider.Value = _settings.AmbientReminderIntervalMinutes;
        AmbientIntervalLabel.Text = $"{_settings.AmbientReminderIntervalMinutes} min";
        AmbientDurationSlider.Value = _settings.AmbientReminderDurationSeconds;
        AmbientDurationLabel.Text = $"{_settings.AmbientReminderDurationSeconds} sec";

        CustomReminderCheck.IsChecked = _settings.UseCustomReminder;
        CustomReminderPanel.Visibility = _settings.UseCustomReminder ? Visibility.Visible : Visibility.Collapsed;
        CustomReminderText.Text = _settings.CustomReminderMessage;

        WaterCheck.IsChecked = _settings.WaterReminderEnabled;
        WaterPanel.Visibility = _settings.WaterReminderEnabled ? Visibility.Visible : Visibility.Collapsed;

        foreach (ComboBoxItem item in WaterIntervalCombo.Items)
            if (item.Tag?.ToString() == ((int)_settings.WaterReminderInterval).ToString())
                WaterIntervalCombo.SelectedItem = item;

        foreach (ComboBoxItem item in WaterStyleCombo.Items)
            if (item.Tag?.ToString() == _settings.WaterReminderStyle.ToString())
                WaterStyleCombo.SelectedItem = item;

        CustomWaterCheck.IsChecked = _settings.UseCustomWaterReminder;
        CustomWaterPanel.Visibility = _settings.UseCustomWaterReminder ? Visibility.Visible : Visibility.Collapsed;
        CustomWaterText.Text = _settings.CustomWaterReminderMessage;

        _loading = false;
    }

    private void Ambient_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.AmbientRemindersEnabled = AmbientCheck.IsChecked == true;
        AmbientPanel.Visibility = _settings.AmbientRemindersEnabled ? Visibility.Visible : Visibility.Collapsed;
        _settings.Save();
    }

    private void AmbientStyle_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (_loading) return;
        if (AmbientStyleCombo.SelectedItem is ComboBoxItem item && item.Tag is string tag)
        {
            _settings.AmbientReminderStyle = Enum.Parse<AmbientReminderStyle>(tag);
            _settings.Save();
        }
    }

    private void AmbientInterval_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.AmbientReminderIntervalMinutes = (int)AmbientIntervalSlider.Value;
        AmbientIntervalLabel.Text = $"{_settings.AmbientReminderIntervalMinutes} min";
        _settings.Save();
    }

    private void AmbientDuration_Changed(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_loading) return;
        _settings.AmbientReminderDurationSeconds = (int)AmbientDurationSlider.Value;
        AmbientDurationLabel.Text = $"{_settings.AmbientReminderDurationSeconds} sec";
        _settings.Save();
    }

    private void CustomReminder_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.UseCustomReminder = CustomReminderCheck.IsChecked == true;
        CustomReminderPanel.Visibility = _settings.UseCustomReminder ? Visibility.Visible : Visibility.Collapsed;
        _settings.Save();
    }

    private void CustomReminderText_Changed(object sender, TextChangedEventArgs e)
    {
        if (_loading) return;
        _settings.CustomReminderMessage = CustomReminderText.Text;
        _settings.Save();
    }

    private void ShowAmbient_Click(object sender, RoutedEventArgs e)
    {
        var msg = _settings.UseCustomReminder && !string.IsNullOrEmpty(_settings.CustomReminderMessage)
            ? _settings.CustomReminderMessage
            : "Blink slowly a few times to refresh your eyes";
        NotificationService.Shared.ShowAmbientReminder(msg);
    }

    private void Water_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.WaterReminderEnabled = WaterCheck.IsChecked == true;
        WaterPanel.Visibility = _settings.WaterReminderEnabled ? Visibility.Visible : Visibility.Collapsed;
        _settings.Save();
    }

    private void WaterInterval_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (_loading) return;
        if (WaterIntervalCombo.SelectedItem is ComboBoxItem item && double.TryParse(item.Tag?.ToString(), out var secs))
        {
            _settings.WaterReminderInterval = secs;
            _settings.Save();
        }
    }

    private void WaterStyle_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (_loading) return;
        if (WaterStyleCombo.SelectedItem is ComboBoxItem item && item.Tag is string tag)
        {
            _settings.WaterReminderStyle = Enum.Parse<WaterReminderStyle>(tag);
            _settings.Save();
        }
    }

    private void CustomWater_Changed(object sender, RoutedEventArgs e)
    {
        if (_loading) return;
        _settings.UseCustomWaterReminder = CustomWaterCheck.IsChecked == true;
        CustomWaterPanel.Visibility = _settings.UseCustomWaterReminder ? Visibility.Visible : Visibility.Collapsed;
        _settings.Save();
    }

    private void CustomWaterText_Changed(object sender, TextChangedEventArgs e)
    {
        if (_loading) return;
        _settings.CustomWaterReminderMessage = CustomWaterText.Text;
        _settings.Save();
    }

    private void ShowWater_Click(object sender, RoutedEventArgs e) =>
        NotificationService.Shared.ShowWaterReminder();
}
