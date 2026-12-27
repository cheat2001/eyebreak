using System.Runtime.InteropServices;
using System.Windows.Threading;
using EyeBreak.Models;

namespace EyeBreak.Services;

public class IdleDetectorService
{
    private static IdleDetectorService? _instance;
    public static IdleDetectorService Shared => _instance ??= new IdleDetectorService();

    private readonly DispatcherTimer _checkTimer;
    private readonly AppSettings _settings;
    private bool _isIdle;

    [StructLayout(LayoutKind.Sequential)]
    private struct LASTINPUTINFO
    {
        public uint cbSize;
        public uint dwTime;
    }

    [DllImport("user32.dll")]
    private static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

    private IdleDetectorService()
    {
        _settings = AppSettings.Shared;
        _checkTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(10) };
        _checkTimer.Tick += CheckIdle;
    }

    public void Start() => _checkTimer.Start();
    public void Stop() => _checkTimer.Stop();

    private static uint GetIdleTimeMs()
    {
        var info = new LASTINPUTINFO { cbSize = (uint)Marshal.SizeOf<LASTINPUTINFO>() };
        return GetLastInputInfo(ref info) ? (uint)Environment.TickCount - info.dwTime : 0;
    }

    private void CheckIdle(object? sender, EventArgs e)
    {
        if (!_settings.IdleDetectionEnabled) return;

        var idleMs = GetIdleTimeMs();
        var thresholdMs = (uint)_settings.IdleThresholdSeconds * 1000;
        var timer = TimerService.Shared;

        if (idleMs >= thresholdMs && !_isIdle)
        {
            _isIdle = true;
            if (timer.State is TimerState.Working or TimerState.PreBreak)
                timer.PauseForReason(PauseReason.Idle);
        }
        else if (idleMs < thresholdMs && _isIdle)
        {
            _isIdle = false;
            if (timer.State == TimerState.Paused && timer.CurrentPauseReason == PauseReason.Idle)
                timer.Resume();
        }
    }
}
