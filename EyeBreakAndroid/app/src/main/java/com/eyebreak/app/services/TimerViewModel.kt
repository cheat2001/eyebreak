package com.eyebreak.app.services

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.eyebreak.app.models.*
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch

class TimerViewModel(application: Application) : AndroidViewModel(application) {
    private val settingsRepo = SettingsRepository(application)

    val timerState: StateFlow<TimerUiState> = TimerService.timerState
    val settings: StateFlow<AppSettings> = settingsRepo.settingsFlow
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), AppSettings())
    val todayStats: StateFlow<BreakStats> = settingsRepo.getTodayStats()
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), BreakStats())

    fun start() = TimerService.start(getApplication())
    fun stop() = TimerService.stop(getApplication())
    fun takeBreakNow() = TimerService.takeBreakNow(getApplication())
    fun skipBreak() = TimerService.skipBreak(getApplication())
    fun pause() = TimerService.pause(getApplication())
    fun resume() = TimerService.resume(getApplication())

    fun updateSettings(transform: (AppSettings) -> AppSettings) {
        viewModelScope.launch { settingsRepo.updateSettings(transform) }
    }

    fun resetSettings() {
        viewModelScope.launch { settingsRepo.resetToDefaults() }
    }

    fun updateSessionType(type: SessionType) {
        updateSettings { s ->
            if (type != SessionType.CUSTOM) {
                s.copy(
                    sessionType = type,
                    workIntervalMinutes = type.workMinutes,
                    breakDurationSeconds = type.breakSeconds
                )
            } else {
                s.copy(sessionType = type)
            }
        }
    }
}
