using System.Drawing;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Threading;
using EyeBreak.Models;
using EyeBreak.Views;
using H.NotifyIcon;

namespace EyeBreak.Services;

public class TrayIconService : IDisposable
{
    private readonly TaskbarIcon _trayIcon;
    private readonly TimerService _timer;
    private readonly AppSettings _settings;
    private readonly DispatcherTimer _tooltipTimer;
    private SettingsWindow? _settingsWindow;

    public TrayIconService()
    {
        _timer = TimerService.Shared;
        _settings = AppSettings.Shared;

        _trayIcon = new TaskbarIcon
        {
            ToolTipText = "EyeBreak",
            Icon = CreateEyeIcon(),
            ContextMenu = BuildContextMenu()
        };
        _trayIcon.TrayMouseDoubleClick += (_, _) => ShowSettings();

        _tooltipTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        _tooltipTimer.Tick += (_, _) => UpdateTooltip();
        _tooltipTimer.Start();

        _timer.PropertyChanged += (_, _) => Application.Current?.Dispatcher.Invoke(UpdateContextMenu);
    }

    private static Icon CreateEyeIcon()
    {
        using var bmp = new Bitmap(32, 32);
        using var g = Graphics.FromImage(bmp);
        g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        g.Clear(System.Drawing.Color.Transparent);

        using var pen = new Pen(System.Drawing.Color.White, 2f);
        g.DrawEllipse(pen, 4, 10, 24, 12);
        using var brush = new SolidBrush(System.Drawing.Color.White);
        g.FillEllipse(brush, 12, 13, 8, 8);

        return System.Drawing.Icon.FromHandle(bmp.GetHicon());
    }

    private ContextMenu BuildContextMenu()
    {
        var menu = new ContextMenu();
        RefreshMenuItems(menu);
        return menu;
    }

    private void UpdateContextMenu()
    {
        if (_trayIcon.ContextMenu != null)
            RefreshMenuItems(_trayIcon.ContextMenu);
    }

    private void RefreshMenuItems(ContextMenu menu)
    {
        menu.Items.Clear();

        // Status
        var statusItem = new MenuItem
        {
            Header = _timer.IsActive ? $"{_timer.StatusText} {_timer.FormattedTime}" : _timer.StatusText,
            IsEnabled = false
        };
        menu.Items.Add(statusItem);
        menu.Items.Add(new Separator());

        // Start / Stop
        if (_timer.State == TimerState.Idle)
        {
            var startItem = new MenuItem { Header = "Start Timer" };
            startItem.Click += (_, _) => _timer.Start();
            menu.Items.Add(startItem);
        }
        else
        {
            if (_timer.State is TimerState.Working or TimerState.PreBreak)
            {
                var breakItem = new MenuItem { Header = "Take Break Now" };
                breakItem.Click += (_, _) => _timer.TakeBreakNow();
                menu.Items.Add(breakItem);
            }

            if (_timer.State == TimerState.Breaking)
            {
                var skipItem = new MenuItem { Header = "Skip Break" };
                skipItem.Click += (_, _) => _timer.SkipBreak();
                menu.Items.Add(skipItem);
            }

            if (_timer.State == TimerState.Paused)
            {
                var resumeItem = new MenuItem { Header = "Resume" };
                resumeItem.Click += (_, _) => _timer.Resume();
                menu.Items.Add(resumeItem);
            }
            else if (_timer.State is TimerState.Working or TimerState.PreBreak)
            {
                var pauseMenu = new MenuItem { Header = "Pause For" };
                foreach (var d in Enum.GetValues<PauseDuration>())
                {
                    var dur = d;
                    var item = new MenuItem { Header = dur.Title() };
                    item.Click += (_, _) => _timer.Pause(dur);
                    pauseMenu.Items.Add(item);
                }
                menu.Items.Add(pauseMenu);
            }

            menu.Items.Add(new Separator());

            var stopItem = new MenuItem { Header = "Stop Timer" };
            stopItem.Click += (_, _) => _timer.Stop();
            menu.Items.Add(stopItem);
        }

        menu.Items.Add(new Separator());

        var settingsItem = new MenuItem { Header = "Settings..." };
        settingsItem.Click += (_, _) => ShowSettings();
        menu.Items.Add(settingsItem);

        menu.Items.Add(new Separator());

        var quitItem = new MenuItem { Header = "Quit EyeBreak" };
        quitItem.Click += (_, _) =>
        {
            _settings.Save();
            Application.Current.Shutdown();
        };
        menu.Items.Add(quitItem);
    }

    private void UpdateTooltip()
    {
        _trayIcon.ToolTipText = _timer.IsActive
            ? $"EyeBreak - {_timer.StatusText} {_timer.FormattedTime}"
            : "EyeBreak";
    }

    public void ShowSettings()
    {
        if (_settingsWindow is { IsLoaded: true })
        {
            _settingsWindow.Activate();
            return;
        }
        _settingsWindow = new SettingsWindow();
        _settingsWindow.Show();
        _settingsWindow.Activate();
    }

    public void Dispose()
    {
        _tooltipTimer.Stop();
        _trayIcon.Dispose();
        GC.SuppressFinalize(this);
    }
}
