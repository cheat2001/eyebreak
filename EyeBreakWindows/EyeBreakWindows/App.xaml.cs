using System.Windows;
using EyeBreak.Models;
using EyeBreak.Services;
using EyeBreak.Views;

namespace EyeBreak;

public partial class App : Application
{
    private TrayIconService? _trayService;
    private BreakOverlayWindow? _overlayWindow;

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);

        var settings = AppSettings.Shared;
        var timer = TimerService.Shared;

        _trayService = new TrayIconService();

        timer.BreakStarted += OnBreakStarted;
        timer.BreakEnded += OnBreakEnded;
        timer.PreBreakWarning += OnPreBreakWarning;

        IdleDetectorService.Shared.Start();

        if (settings.AutoStartTimer)
            timer.Start();
    }

    private void OnPreBreakWarning()
    {
        NotificationService.Shared.ShowPreBreakNotification(AppSettings.Shared.PreBreakWarningSeconds);
    }

    private void OnBreakStarted()
    {
        Dispatcher.Invoke(() =>
        {
            var settings = AppSettings.Shared;

            if (settings.BreakStyle == BreakStyle.FloatingWindow)
            {
                NotificationService.Shared.ShowBreakNotification();
                return;
            }

            _overlayWindow?.Close();
            _overlayWindow = new BreakOverlayWindow();
            _overlayWindow.Show();
        });
    }

    private void OnBreakEnded()
    {
        Dispatcher.Invoke(() =>
        {
            _overlayWindow?.Close();
            _overlayWindow = null;
        });
    }

    protected override void OnExit(ExitEventArgs e)
    {
        AppSettings.Shared.Save();
        IdleDetectorService.Shared.Stop();
        _trayService?.Dispose();
        NotificationService.Shared.ClearAll();
        base.OnExit(e);
    }
}
