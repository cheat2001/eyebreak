using System.ComponentModel;
using System.Runtime.CompilerServices;
using System.Windows.Threading;
using EyeBreak.Models;

namespace EyeBreak.Services;

public class TimerService : INotifyPropertyChanged
{
    private static TimerService? _instance;
    public static TimerService Shared => _instance ??= new TimerService();

    public event PropertyChangedEventHandler? PropertyChanged;
    public event Action? BreakStarted;
    public event Action? BreakEnded;
    public event Action? PreBreakWarning;

    private readonly DispatcherTimer _timer;
    private readonly AppSettings _settings;

    private TimerState _state = TimerState.Idle;
    private int _remainingSeconds;
    private PauseReason? _pauseReason;
    private DateTime? _pausedUntil;
    private int _pausedRemainingSeconds;

    public TimerState State { get => _state; private set { _state = value; OnPropertyChanged(); OnPropertyChanged(nameof(IsActive)); } }
    public int RemainingSeconds { get => _remainingSeconds; private set { _remainingSeconds = value; OnPropertyChanged(); OnPropertyChanged(nameof(FormattedTime)); } }
    public PauseReason? CurrentPauseReason { get => _pauseReason; private set { _pauseReason = value; OnPropertyChanged(); } }
    public DateTime? PausedUntil { get => _pausedUntil; private set { _pausedUntil = value; OnPropertyChanged(); } }
    public bool IsActive => State is TimerState.Working or TimerState.PreBreak or TimerState.Breaking;

    public string FormattedTime
    {
        get
        {
            var seconds = State == TimerState.Paused ? _pausedRemainingSeconds : RemainingSeconds;
            return $"{seconds / 60}:{seconds % 60:D2}";
        }
    }

    public string StatusText => State switch
    {
        TimerState.Idle => "Timer off",
        TimerState.Working => "Next break in",
        TimerState.PreBreak => "Break starting in",
        TimerState.Breaking => "On a break",
        TimerState.Paused => "Paused",
        _ => ""
    };

    public string DetailText => State switch
    {
        TimerState.Idle => "Start whenever you're ready",
        TimerState.Working or TimerState.PreBreak or TimerState.Breaking => FormattedTime,
        TimerState.Paused => CurrentPauseReason?.DisplayText() ?? "Paused",
        _ => ""
    };

    public double Progress
    {
        get
        {
            return State switch
            {
                TimerState.Working or TimerState.PreBreak =>
                    Math.Clamp(1.0 - (double)RemainingSeconds / Math.Max(1, _settings.WorkIntervalSeconds), 0, 1),
                TimerState.Breaking =>
                    Math.Clamp(1.0 - (double)RemainingSeconds / Math.Max(1, _settings.BreakDurationSeconds), 0, 1),
                _ => 0
            };
        }
    }

    private TimerService()
    {
        _settings = AppSettings.Shared;
        _timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        _timer.Tick += OnTick;
    }

    public void Start()
    {
        RemainingSeconds = _settings.WorkIntervalSeconds;
        State = TimerState.Working;
        _timer.Start();
    }

    public void Stop()
    {
        _timer.Stop();
        State = TimerState.Idle;
        RemainingSeconds = 0;
        CurrentPauseReason = null;
        PausedUntil = null;
    }

    public void TakeBreakNow()
    {
        if (State == TimerState.Idle) Start();
        RemainingSeconds = _settings.BreakDurationSeconds;
        State = TimerState.Breaking;
        BreakStarted?.Invoke();
    }

    public void SkipBreak()
    {
        if (State != TimerState.Breaking) return;
        _settings.UpdateStats(breaksSkipped: 1);
        BreakEnded?.Invoke();
        RemainingSeconds = _settings.WorkIntervalSeconds;
        State = TimerState.Working;
    }

    public void Pause(PauseDuration duration = PauseDuration.Indefinitely)
    {
        if (State is TimerState.Idle or TimerState.Paused) return;
        _pausedRemainingSeconds = RemainingSeconds;
        _timer.Stop();
        CurrentPauseReason = PauseReason.Manual;
        PausedUntil = duration.EndDate();
        State = TimerState.Paused;
    }

    public void PauseForReason(PauseReason reason)
    {
        if (State is TimerState.Idle or TimerState.Paused) return;
        _pausedRemainingSeconds = RemainingSeconds;
        _timer.Stop();
        CurrentPauseReason = reason;
        State = TimerState.Paused;
    }

    public void Resume()
    {
        if (State != TimerState.Paused) return;
        RemainingSeconds = _pausedRemainingSeconds;
        State = TimerState.Working;
        CurrentPauseReason = null;
        PausedUntil = null;
        _timer.Start();
    }

    public void PostponeBreak(int minutes)
    {
        if (State != TimerState.Breaking) return;
        BreakEnded?.Invoke();
        RemainingSeconds = minutes * 60;
        State = TimerState.Working;
    }

    private void OnTick(object? sender, EventArgs e)
    {
        if (State == TimerState.Paused)
        {
            if (PausedUntil.HasValue && DateTime.Now >= PausedUntil.Value)
                Resume();
            return;
        }

        if (!_settings.ShouldShowBreaksNow && State is TimerState.Working or TimerState.PreBreak)
        {
            PauseForReason(PauseReason.Schedule);
            return;
        }

        RemainingSeconds--;
        OnPropertyChanged(nameof(Progress));

        if (RemainingSeconds <= 0)
        {
            switch (State)
            {
                case TimerState.Working:
                    RemainingSeconds = _settings.PreBreakWarningSeconds;
                    State = TimerState.PreBreak;
                    PreBreakWarning?.Invoke();
                    break;

                case TimerState.PreBreak:
                    RemainingSeconds = _settings.BreakDurationSeconds;
                    State = TimerState.Breaking;
                    BreakStarted?.Invoke();
                    break;

                case TimerState.Breaking:
                    _settings.UpdateStats(breaksCompleted: 1, breakTime: _settings.BreakDurationSeconds);
                    BreakEnded?.Invoke();
                    RemainingSeconds = _settings.WorkIntervalSeconds;
                    State = TimerState.Working;
                    break;
            }
        }
    }

    private void OnPropertyChanged([CallerMemberName] string? name = null) =>
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
}
