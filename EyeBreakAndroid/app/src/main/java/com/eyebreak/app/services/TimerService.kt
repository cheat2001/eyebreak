package com.eyebreak.app.services

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.CountDownTimer
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationManagerCompat
import com.eyebreak.app.models.*
import com.eyebreak.app.ui.screens.BreakOverlayActivity
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*

class TimerService : Service() {

    companion object {
        private val _timerState = MutableStateFlow(TimerUiState())
        val timerState: StateFlow<TimerUiState> = _timerState.asStateFlow()

        private var instance: TimerService? = null

        fun start(context: Context) {
            context.startForegroundService(Intent(context, TimerService::class.java).apply {
                action = "START"
            })
        }

        fun stop(context: Context) {
            context.startService(Intent(context, TimerService::class.java).apply {
                action = "STOP"
            })
        }

        fun takeBreakNow(context: Context) {
            context.startService(Intent(context, TimerService::class.java).apply {
                action = "BREAK_NOW"
            })
        }

        fun skipBreak(context: Context) {
            context.startService(Intent(context, TimerService::class.java).apply {
                action = "SKIP_BREAK"
            })
        }

        fun pause(context: Context) {
            context.startService(Intent(context, TimerService::class.java).apply {
                action = "PAUSE"
            })
        }

        fun resume(context: Context) {
            context.startService(Intent(context, TimerService::class.java).apply {
                action = "RESUME"
            })
        }
    }

    private var countDownTimer: CountDownTimer? = null
    private val scope = CoroutineScope(Dispatchers.Main + SupervisorJob())
    private lateinit var settingsRepo: SettingsRepository
    private var currentSettings = AppSettings()
    private var wakeLock: PowerManager.WakeLock? = null

    private val actionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                NotificationHelper.ACTION_TAKE_BREAK -> startBreak()
                NotificationHelper.ACTION_PAUSE -> pauseTimer()
                NotificationHelper.ACTION_STOP -> stopTimer()
                NotificationHelper.ACTION_SKIP_BREAK -> skipCurrentBreak()
                NotificationHelper.ACTION_RESUME -> resumeTimer()
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        settingsRepo = SettingsRepository(applicationContext)
        NotificationHelper.createChannels(this)

        scope.launch {
            settingsRepo.settingsFlow.collect { settings ->
                currentSettings = settings
            }
        }

        val filter = IntentFilter().apply {
            addAction(NotificationHelper.ACTION_TAKE_BREAK)
            addAction(NotificationHelper.ACTION_PAUSE)
            addAction(NotificationHelper.ACTION_STOP)
            addAction(NotificationHelper.ACTION_SKIP_BREAK)
            addAction(NotificationHelper.ACTION_RESUME)
        }
        registerReceiver(actionReceiver, filter, RECEIVER_NOT_EXPORTED)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "START" -> startTimer()
            "STOP" -> stopTimer()
            "BREAK_NOW" -> startBreak()
            "SKIP_BREAK" -> skipCurrentBreak()
            "PAUSE" -> pauseTimer()
            "RESUME" -> resumeTimer()
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        countDownTimer?.cancel()
        scope.cancel()
        releaseWakeLock()
        try { unregisterReceiver(actionReceiver) } catch (_: Exception) {}
    }

    private fun startTimer() {
        val notification = NotificationHelper.buildTimerNotification(
            this, "EyeBreak", "Timer starting...", isWorking = true
        ).build()
        startForeground(NotificationHelper.TIMER_NOTIFICATION_ID, notification)

        startWorkCountdown()
    }

    private fun startWorkCountdown() {
        countDownTimer?.cancel()
        val totalMs = currentSettings.workIntervalSeconds * 1000L

        _timerState.value = TimerUiState(
            state = TimerState.WORKING,
            remainingSeconds = currentSettings.workIntervalSeconds
        )

        countDownTimer = object : CountDownTimer(totalMs, 1000) {
            override fun onTick(millisUntilFinished: Long) {
                val remaining = (millisUntilFinished / 1000).toInt()
                _timerState.value = TimerUiState(
                    state = if (remaining <= currentSettings.preBreakWarningSeconds)
                        TimerState.PRE_BREAK else TimerState.WORKING,
                    remainingSeconds = remaining
                )
                updateNotification(remaining)
            }

            override fun onFinish() {
                startBreak()
            }
        }.start()
    }

    private fun startBreak() {
        countDownTimer?.cancel()
        acquireWakeLock()

        val breakDuration = if (currentSettings.breakStyle == BreakStyle.EYE_EXERCISE)
            currentSettings.eyeExerciseDurationSeconds
        else
            currentSettings.breakDurationSeconds

        _timerState.value = TimerUiState(
            state = TimerState.BREAKING,
            remainingSeconds = breakDuration
        )

        val overlayIntent = Intent(this, BreakOverlayActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("duration", breakDuration)
            putExtra("style", currentSettings.breakStyle.name)
        }
        startActivity(overlayIntent)

        countDownTimer = object : CountDownTimer(breakDuration * 1000L, 1000) {
            override fun onTick(millisUntilFinished: Long) {
                val remaining = (millisUntilFinished / 1000).toInt()
                _timerState.value = TimerUiState(
                    state = TimerState.BREAKING,
                    remainingSeconds = remaining
                )
                try {
                    val notification = NotificationHelper.buildBreakNotification(
                        this@TimerService, remaining
                    ).build()
                    NotificationManagerCompat.from(this@TimerService)
                        .notify(NotificationHelper.TIMER_NOTIFICATION_ID, notification)
                } catch (_: SecurityException) {}
            }

            override fun onFinish() {
                scope.launch {
                    settingsRepo.recordBreakCompleted(breakDuration)
                }
                releaseWakeLock()
                sendBroadcast(Intent("com.eyebreak.BREAK_FINISHED").setPackage(packageName))
                startWorkCountdown()
            }
        }.start()
    }

    private fun skipCurrentBreak() {
        if (_timerState.value.state == TimerState.BREAKING) {
            countDownTimer?.cancel()
            releaseWakeLock()
            scope.launch { settingsRepo.recordBreakSkipped() }
            sendBroadcast(Intent("com.eyebreak.BREAK_FINISHED").setPackage(packageName))
            startWorkCountdown()
        }
    }

    private fun pauseTimer() {
        countDownTimer?.cancel()
        _timerState.value = TimerUiState(
            state = TimerState.PAUSED,
            remainingSeconds = _timerState.value.remainingSeconds,
            pauseReason = PauseReason.MANUAL
        )
        try {
            val notification = NotificationHelper.buildTimerNotification(
                this, "EyeBreak - Paused", "Timer paused", isWorking = false
            ).build()
            NotificationManagerCompat.from(this)
                .notify(NotificationHelper.TIMER_NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {}
    }

    private fun resumeTimer() {
        val remaining = _timerState.value.remainingSeconds
        if (remaining > 0) {
            _timerState.value = TimerUiState(
                state = TimerState.WORKING,
                remainingSeconds = remaining
            )
            countDownTimer = object : CountDownTimer(remaining * 1000L, 1000) {
                override fun onTick(millisUntilFinished: Long) {
                    val rem = (millisUntilFinished / 1000).toInt()
                    _timerState.value = TimerUiState(
                        state = if (rem <= currentSettings.preBreakWarningSeconds)
                            TimerState.PRE_BREAK else TimerState.WORKING,
                        remainingSeconds = rem
                    )
                    updateNotification(rem)
                }
                override fun onFinish() { startBreak() }
            }.start()
        } else {
            startWorkCountdown()
        }
    }

    private fun stopTimer() {
        countDownTimer?.cancel()
        _timerState.value = TimerUiState(state = TimerState.IDLE)
        releaseWakeLock()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun updateNotification(remaining: Int) {
        val state = _timerState.value.state
        val title = when (state) {
            TimerState.WORKING -> "EyeBreak"
            TimerState.PRE_BREAK -> "Break soon!"
            else -> "EyeBreak"
        }
        val minutes = remaining / 60
        val seconds = remaining % 60
        val text = "Next break in %d:%02d".format(minutes, seconds)
        try {
            val notification = NotificationHelper.buildTimerNotification(
                this, title, text, isWorking = true
            ).build()
            NotificationManagerCompat.from(this)
                .notify(NotificationHelper.TIMER_NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {}
    }

    private fun acquireWakeLock() {
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
            "EyeBreak::BreakWakeLock"
        ).apply { acquire(10 * 60 * 1000L) }
    }

    private fun releaseWakeLock() {
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
    }
}
