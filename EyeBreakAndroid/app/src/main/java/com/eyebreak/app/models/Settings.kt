package com.eyebreak.app.models

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.*
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import java.util.Calendar

val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "eyebreak_settings")

// MARK: - Enums

enum class TimerState {
    IDLE, WORKING, PRE_BREAK, BREAKING, PAUSED;

    val isActive: Boolean get() = this == WORKING || this == PRE_BREAK || this == BREAKING
}

enum class BreakStyle(val displayName: String, val description: String) {
    BLUR_SCREEN("Blur Screen", "Blur your screen during breaks"),
    FLOATING_WINDOW("Floating Window", "Show a small floating reminder window"),
    EYE_EXERCISE("Eye Exercise", "Guided eye exercise instructions");
}

enum class SessionType(val displayName: String, val workMinutes: Int, val breakSeconds: Int) {
    STANDARD("20-20-20", 20, 20),
    POMODORO("Pomodoro (25/5)", 25, 300),
    CUSTOM("Custom", 20, 20);
}

enum class PauseReason(val detail: String, val icon: String) {
    MANUAL("by you", "pause_circle"),
    IDLE("you're away", "directions_walk"),
    SCREEN_OFF("screen off", "screen_lock_portrait"),
    MEETING("in a meeting", "videocam"),
    SCHEDULE("outside work hours", "calendar_today");

    val displayText: String get() = if (this == MANUAL) "Paused" else "Paused - $detail"
    val isUserClearable: Boolean get() = this == MANUAL
}

enum class PauseDuration(val title: String, val minutes: Int?) {
    MINUTES_15("15 Minutes", 15),
    MINUTES_30("30 Minutes", 30),
    HOUR_1("1 Hour", 60),
    HOURS_2("2 Hours", 120),
    UNTIL_TOMORROW("Until Tomorrow", null),
    INDEFINITELY("Until I Resume", null);

    fun endTimeMillis(): Long? = when (this) {
        MINUTES_15, MINUTES_30, HOUR_1, HOURS_2 ->
            System.currentTimeMillis() + (minutes!! * 60 * 1000L)
        UNTIL_TOMORROW -> {
            val cal = Calendar.getInstance()
            cal.add(Calendar.DAY_OF_YEAR, 1)
            cal.set(Calendar.HOUR_OF_DAY, 0)
            cal.set(Calendar.MINUTE, 0)
            cal.set(Calendar.SECOND, 0)
            cal.timeInMillis
        }
        INDEFINITELY -> null
    }
}

enum class AmbientReminderStyle(val displayName: String) {
    FACE("Animated Face"),
    BANNER("Banner");
}

enum class WaterReminderStyle(val displayName: String, val description: String) {
    DROP("Animated Drop", "A small water drop animation"),
    BLUR_SCREEN("Blur Screen", "Full screen blur overlay with water reminder"),
    AMBIENT("Ambient Pop-up", "Gentle floating reminder");
}

// MARK: - Stats

data class BreakStats(
    val date: Long = System.currentTimeMillis(),
    val breaksCompleted: Int = 0,
    val breaksSkipped: Int = 0,
    val totalBreakTime: Int = 0
)

// MARK: - Timer UI State

data class TimerUiState(
    val state: TimerState = TimerState.IDLE,
    val remainingSeconds: Int = 0,
    val pauseReason: PauseReason? = null,
    val pausedUntil: Long? = null
) {
    val displayText: String
        get() = when (state) {
            TimerState.IDLE -> "Ready to start"
            TimerState.WORKING -> "Next break in ${formatTime(remainingSeconds)}"
            TimerState.PRE_BREAK -> "Break starting in ${remainingSeconds}s"
            TimerState.BREAKING -> "Break time! ${remainingSeconds}s remaining"
            TimerState.PAUSED -> pauseReason?.displayText ?: "Paused"
        }

    val statusText: String
        get() = when (state) {
            TimerState.IDLE -> "Timer off"
            TimerState.WORKING -> "Next break in"
            TimerState.PRE_BREAK -> "Break starting in"
            TimerState.BREAKING -> "On a break"
            TimerState.PAUSED -> "Paused"
        }

    val countdownText: String
        get() = when (state) {
            TimerState.IDLE -> "Start whenever you're ready"
            TimerState.WORKING, TimerState.PRE_BREAK, TimerState.BREAKING -> formatTime(remainingSeconds)
            TimerState.PAUSED -> pauseReason?.detail?.replaceFirstChar { it.uppercase() }
                ?: "Resume whenever you're ready"
        }

    private fun formatTime(totalSeconds: Int): String {
        val minutes = totalSeconds / 60
        val seconds = totalSeconds % 60
        return "%d:%02d".format(minutes, seconds)
    }
}

// MARK: - App Settings

data class AppSettings(
    val workIntervalMinutes: Int = 20,
    val breakDurationSeconds: Int = 20,
    val preBreakWarningSeconds: Int = 30,
    val breakStyle: BreakStyle = BreakStyle.BLUR_SCREEN,
    val soundEnabled: Boolean = true,
    val sessionType: SessionType = SessionType.STANDARD,
    val autoStartTimer: Boolean = true,
    val dailyBreakGoal: Int = 24,
    val exerciseIntervalSeconds: Int = 3,
    val eyeExerciseDurationSeconds: Int = 300,
    val allowSkippingBreaks: Boolean = true,
    val ambientRemindersEnabled: Boolean = false,
    val ambientReminderIntervalMinutes: Int = 5,
    val ambientReminderDurationSeconds: Int = 8,
    val ambientReminderStyle: AmbientReminderStyle = AmbientReminderStyle.FACE,
    val useCustomReminder: Boolean = false,
    val customReminderMessage: String = "",
    val waterReminderEnabled: Boolean = false,
    val waterReminderIntervalMinutes: Int = 60,
    val waterReminderStyle: WaterReminderStyle = WaterReminderStyle.DROP,
    val useCustomWaterReminder: Boolean = false,
    val customWaterReminderMessage: String = "",
    val smartScheduleEnabled: Boolean = false,
    val workHoursStart: Double = 9.0,
    val workHoursEnd: Double = 17.0,
    val pauseOnWeekends: Boolean = true,
    val activeDays: Set<Int> = setOf(
        Calendar.MONDAY, Calendar.TUESDAY, Calendar.WEDNESDAY,
        Calendar.THURSDAY, Calendar.FRIDAY
    ),
    val themeChoice: String = "standard",
    val breakOverlayThemeId: String = "",
    val ambientThemeId: String = "",
    val waterThemeId: String = ""
) {
    val workIntervalSeconds: Int get() = workIntervalMinutes * 60

    val shouldShowBreaksNow: Boolean
        get() {
            if (!smartScheduleEnabled) return true
            val cal = Calendar.getInstance()
            val weekday = cal.get(Calendar.DAY_OF_WEEK)
            val hour = cal.get(Calendar.HOUR_OF_DAY)
            val minute = cal.get(Calendar.MINUTE)
            val currentTime = hour + minute / 60.0
            if (!activeDays.contains(weekday)) return false
            return if (workHoursStart <= workHoursEnd) {
                currentTime >= workHoursStart && currentTime < workHoursEnd
            } else {
                currentTime >= workHoursStart || currentTime < workHoursEnd
            }
        }

    companion object {
        fun timeString(hour: Double): String {
            val h = hour.toInt()
            val m = ((hour - h) * 60).toInt()
            val isPM = h >= 12
            val displayHour = when {
                h > 12 -> h - 12
                h == 0 -> 12
                else -> h
            }
            val period = if (isPM) "PM" else "AM"
            return "%d:%02d %s".format(displayHour, m, period)
        }

        fun dayName(weekday: Int): String = when (weekday) {
            Calendar.SUNDAY -> "Sun"
            Calendar.MONDAY -> "Mon"
            Calendar.TUESDAY -> "Tue"
            Calendar.WEDNESDAY -> "Wed"
            Calendar.THURSDAY -> "Thu"
            Calendar.FRIDAY -> "Fri"
            Calendar.SATURDAY -> "Sat"
            else -> ""
        }
    }
}

// MARK: - Settings Repository

class SettingsRepository(private val context: Context) {
    private val ds = context.dataStore

    private object Keys {
        val workIntervalMinutes = intPreferencesKey("workIntervalMinutes")
        val breakDurationSeconds = intPreferencesKey("breakDurationSeconds")
        val preBreakWarningSeconds = intPreferencesKey("preBreakWarningSeconds")
        val breakStyle = stringPreferencesKey("breakStyle")
        val soundEnabled = booleanPreferencesKey("soundEnabled")
        val sessionType = stringPreferencesKey("sessionType")
        val autoStartTimer = booleanPreferencesKey("autoStartTimer")
        val dailyBreakGoal = intPreferencesKey("dailyBreakGoal")
        val exerciseIntervalSeconds = intPreferencesKey("exerciseIntervalSeconds")
        val eyeExerciseDurationSeconds = intPreferencesKey("eyeExerciseDurationSeconds")
        val allowSkippingBreaks = booleanPreferencesKey("allowSkippingBreaks")
        val ambientRemindersEnabled = booleanPreferencesKey("ambientRemindersEnabled")
        val ambientReminderIntervalMinutes = intPreferencesKey("ambientReminderIntervalMinutes")
        val ambientReminderDurationSeconds = intPreferencesKey("ambientReminderDurationSeconds")
        val ambientReminderStyle = stringPreferencesKey("ambientReminderStyle")
        val useCustomReminder = booleanPreferencesKey("useCustomReminder")
        val customReminderMessage = stringPreferencesKey("customReminderMessage")
        val waterReminderEnabled = booleanPreferencesKey("waterReminderEnabled")
        val waterReminderIntervalMinutes = intPreferencesKey("waterReminderIntervalMinutes")
        val waterReminderStyle = stringPreferencesKey("waterReminderStyle")
        val useCustomWaterReminder = booleanPreferencesKey("useCustomWaterReminder")
        val customWaterReminderMessage = stringPreferencesKey("customWaterReminderMessage")
        val smartScheduleEnabled = booleanPreferencesKey("smartScheduleEnabled")
        val workHoursStart = doublePreferencesKey("workHoursStart")
        val workHoursEnd = doublePreferencesKey("workHoursEnd")
        val pauseOnWeekends = booleanPreferencesKey("pauseOnWeekends")
        val activeDaysStr = stringPreferencesKey("activeDays")
        val themeChoice = stringPreferencesKey("themeChoice")
        val breakOverlayThemeId = stringPreferencesKey("breakOverlayThemeId")
        val ambientThemeId = stringPreferencesKey("ambientThemeId")
        val waterThemeId = stringPreferencesKey("waterThemeId")
        val breaksCompletedToday = intPreferencesKey("breaksCompletedToday")
        val breaksSkippedToday = intPreferencesKey("breaksSkippedToday")
        val totalBreakTimeToday = intPreferencesKey("totalBreakTimeToday")
        val statsDate = longPreferencesKey("statsDate")
    }

    val settingsFlow: Flow<AppSettings> = ds.data.map { prefs ->
        val activeDaysStr = prefs[Keys.activeDaysStr] ?: "2,3,4,5,6"
        val activeDays = activeDaysStr.split(",").mapNotNull { it.trim().toIntOrNull() }.toSet()

        AppSettings(
            workIntervalMinutes = prefs[Keys.workIntervalMinutes] ?: 20,
            breakDurationSeconds = prefs[Keys.breakDurationSeconds] ?: 20,
            preBreakWarningSeconds = prefs[Keys.preBreakWarningSeconds] ?: 30,
            breakStyle = try { BreakStyle.valueOf(prefs[Keys.breakStyle] ?: "BLUR_SCREEN") } catch (_: Exception) { BreakStyle.BLUR_SCREEN },
            soundEnabled = prefs[Keys.soundEnabled] ?: true,
            sessionType = try { SessionType.valueOf(prefs[Keys.sessionType] ?: "STANDARD") } catch (_: Exception) { SessionType.STANDARD },
            autoStartTimer = prefs[Keys.autoStartTimer] ?: true,
            dailyBreakGoal = prefs[Keys.dailyBreakGoal] ?: 24,
            exerciseIntervalSeconds = prefs[Keys.exerciseIntervalSeconds] ?: 3,
            eyeExerciseDurationSeconds = prefs[Keys.eyeExerciseDurationSeconds] ?: 300,
            allowSkippingBreaks = prefs[Keys.allowSkippingBreaks] ?: true,
            ambientRemindersEnabled = prefs[Keys.ambientRemindersEnabled] ?: false,
            ambientReminderIntervalMinutes = prefs[Keys.ambientReminderIntervalMinutes] ?: 5,
            ambientReminderDurationSeconds = prefs[Keys.ambientReminderDurationSeconds] ?: 8,
            ambientReminderStyle = try { AmbientReminderStyle.valueOf(prefs[Keys.ambientReminderStyle] ?: "FACE") } catch (_: Exception) { AmbientReminderStyle.FACE },
            useCustomReminder = prefs[Keys.useCustomReminder] ?: false,
            customReminderMessage = prefs[Keys.customReminderMessage] ?: "",
            waterReminderEnabled = prefs[Keys.waterReminderEnabled] ?: false,
            waterReminderIntervalMinutes = prefs[Keys.waterReminderIntervalMinutes] ?: 60,
            waterReminderStyle = try { WaterReminderStyle.valueOf(prefs[Keys.waterReminderStyle] ?: "DROP") } catch (_: Exception) { WaterReminderStyle.DROP },
            useCustomWaterReminder = prefs[Keys.useCustomWaterReminder] ?: false,
            customWaterReminderMessage = prefs[Keys.customWaterReminderMessage] ?: "",
            smartScheduleEnabled = prefs[Keys.smartScheduleEnabled] ?: false,
            workHoursStart = prefs[Keys.workHoursStart] ?: 9.0,
            workHoursEnd = prefs[Keys.workHoursEnd] ?: 17.0,
            pauseOnWeekends = prefs[Keys.pauseOnWeekends] ?: true,
            activeDays = activeDays,
            themeChoice = prefs[Keys.themeChoice] ?: "standard",
            breakOverlayThemeId = prefs[Keys.breakOverlayThemeId] ?: "",
            ambientThemeId = prefs[Keys.ambientThemeId] ?: "",
            waterThemeId = prefs[Keys.waterThemeId] ?: ""
        )
    }

    suspend fun updateSettings(transform: (AppSettings) -> AppSettings) {
        ds.edit { prefs ->
            val current = settingsFromPrefs(prefs)
            val updated = transform(current)
            prefs[Keys.workIntervalMinutes] = updated.workIntervalMinutes
            prefs[Keys.breakDurationSeconds] = updated.breakDurationSeconds
            prefs[Keys.preBreakWarningSeconds] = updated.preBreakWarningSeconds
            prefs[Keys.breakStyle] = updated.breakStyle.name
            prefs[Keys.soundEnabled] = updated.soundEnabled
            prefs[Keys.sessionType] = updated.sessionType.name
            prefs[Keys.autoStartTimer] = updated.autoStartTimer
            prefs[Keys.dailyBreakGoal] = updated.dailyBreakGoal
            prefs[Keys.exerciseIntervalSeconds] = updated.exerciseIntervalSeconds
            prefs[Keys.eyeExerciseDurationSeconds] = updated.eyeExerciseDurationSeconds
            prefs[Keys.allowSkippingBreaks] = updated.allowSkippingBreaks
            prefs[Keys.ambientRemindersEnabled] = updated.ambientRemindersEnabled
            prefs[Keys.ambientReminderIntervalMinutes] = updated.ambientReminderIntervalMinutes
            prefs[Keys.ambientReminderDurationSeconds] = updated.ambientReminderDurationSeconds
            prefs[Keys.ambientReminderStyle] = updated.ambientReminderStyle.name
            prefs[Keys.useCustomReminder] = updated.useCustomReminder
            prefs[Keys.customReminderMessage] = updated.customReminderMessage
            prefs[Keys.waterReminderEnabled] = updated.waterReminderEnabled
            prefs[Keys.waterReminderIntervalMinutes] = updated.waterReminderIntervalMinutes
            prefs[Keys.waterReminderStyle] = updated.waterReminderStyle.name
            prefs[Keys.useCustomWaterReminder] = updated.useCustomWaterReminder
            prefs[Keys.customWaterReminderMessage] = updated.customWaterReminderMessage
            prefs[Keys.smartScheduleEnabled] = updated.smartScheduleEnabled
            prefs[Keys.workHoursStart] = updated.workHoursStart
            prefs[Keys.workHoursEnd] = updated.workHoursEnd
            prefs[Keys.pauseOnWeekends] = updated.pauseOnWeekends
            prefs[Keys.activeDaysStr] = updated.activeDays.joinToString(",")
            prefs[Keys.themeChoice] = updated.themeChoice
            prefs[Keys.breakOverlayThemeId] = updated.breakOverlayThemeId
            prefs[Keys.ambientThemeId] = updated.ambientThemeId
            prefs[Keys.waterThemeId] = updated.waterThemeId
        }
    }

    fun getTodayStats(): Flow<BreakStats> = ds.data.map { prefs ->
        val today = startOfDayMillis()
        val storedDate = prefs[Keys.statsDate] ?: 0L
        if (storedDate == today) {
            BreakStats(
                date = today,
                breaksCompleted = prefs[Keys.breaksCompletedToday] ?: 0,
                breaksSkipped = prefs[Keys.breaksSkippedToday] ?: 0,
                totalBreakTime = prefs[Keys.totalBreakTimeToday] ?: 0
            )
        } else {
            BreakStats(date = today)
        }
    }

    suspend fun recordBreakCompleted(breakDuration: Int) {
        ds.edit { prefs ->
            val today = startOfDayMillis()
            val storedDate = prefs[Keys.statsDate] ?: 0L
            if (storedDate != today) {
                prefs[Keys.statsDate] = today
                prefs[Keys.breaksCompletedToday] = 1
                prefs[Keys.breaksSkippedToday] = 0
                prefs[Keys.totalBreakTimeToday] = breakDuration
            } else {
                prefs[Keys.breaksCompletedToday] = (prefs[Keys.breaksCompletedToday] ?: 0) + 1
                prefs[Keys.totalBreakTimeToday] = (prefs[Keys.totalBreakTimeToday] ?: 0) + breakDuration
            }
        }
    }

    suspend fun recordBreakSkipped() {
        ds.edit { prefs ->
            val today = startOfDayMillis()
            val storedDate = prefs[Keys.statsDate] ?: 0L
            if (storedDate != today) {
                prefs[Keys.statsDate] = today
                prefs[Keys.breaksCompletedToday] = 0
                prefs[Keys.breaksSkippedToday] = 1
                prefs[Keys.totalBreakTimeToday] = 0
            } else {
                prefs[Keys.breaksSkippedToday] = (prefs[Keys.breaksSkippedToday] ?: 0) + 1
            }
        }
    }

    suspend fun resetToDefaults() {
        updateSettings { AppSettings() }
    }

    private fun settingsFromPrefs(prefs: Preferences): AppSettings {
        val activeDaysStr = prefs[Keys.activeDaysStr] ?: "2,3,4,5,6"
        val activeDays = activeDaysStr.split(",").mapNotNull { it.trim().toIntOrNull() }.toSet()
        return AppSettings(
            workIntervalMinutes = prefs[Keys.workIntervalMinutes] ?: 20,
            breakDurationSeconds = prefs[Keys.breakDurationSeconds] ?: 20,
            preBreakWarningSeconds = prefs[Keys.preBreakWarningSeconds] ?: 30,
            breakStyle = try { BreakStyle.valueOf(prefs[Keys.breakStyle] ?: "BLUR_SCREEN") } catch (_: Exception) { BreakStyle.BLUR_SCREEN },
            soundEnabled = prefs[Keys.soundEnabled] ?: true,
            sessionType = try { SessionType.valueOf(prefs[Keys.sessionType] ?: "STANDARD") } catch (_: Exception) { SessionType.STANDARD },
            autoStartTimer = prefs[Keys.autoStartTimer] ?: true,
            dailyBreakGoal = prefs[Keys.dailyBreakGoal] ?: 24,
            exerciseIntervalSeconds = prefs[Keys.exerciseIntervalSeconds] ?: 3,
            eyeExerciseDurationSeconds = prefs[Keys.eyeExerciseDurationSeconds] ?: 300,
            allowSkippingBreaks = prefs[Keys.allowSkippingBreaks] ?: true,
            ambientRemindersEnabled = prefs[Keys.ambientRemindersEnabled] ?: false,
            ambientReminderIntervalMinutes = prefs[Keys.ambientReminderIntervalMinutes] ?: 5,
            ambientReminderDurationSeconds = prefs[Keys.ambientReminderDurationSeconds] ?: 8,
            ambientReminderStyle = try { AmbientReminderStyle.valueOf(prefs[Keys.ambientReminderStyle] ?: "FACE") } catch (_: Exception) { AmbientReminderStyle.FACE },
            useCustomReminder = prefs[Keys.useCustomReminder] ?: false,
            customReminderMessage = prefs[Keys.customReminderMessage] ?: "",
            waterReminderEnabled = prefs[Keys.waterReminderEnabled] ?: false,
            waterReminderIntervalMinutes = prefs[Keys.waterReminderIntervalMinutes] ?: 60,
            waterReminderStyle = try { WaterReminderStyle.valueOf(prefs[Keys.waterReminderStyle] ?: "DROP") } catch (_: Exception) { WaterReminderStyle.DROP },
            useCustomWaterReminder = prefs[Keys.useCustomWaterReminder] ?: false,
            customWaterReminderMessage = prefs[Keys.customWaterReminderMessage] ?: "",
            activeDays = activeDays,
            smartScheduleEnabled = prefs[Keys.smartScheduleEnabled] ?: false,
            workHoursStart = prefs[Keys.workHoursStart] ?: 9.0,
            workHoursEnd = prefs[Keys.workHoursEnd] ?: 17.0,
            pauseOnWeekends = prefs[Keys.pauseOnWeekends] ?: true,
            themeChoice = prefs[Keys.themeChoice] ?: "standard",
            breakOverlayThemeId = prefs[Keys.breakOverlayThemeId] ?: "",
            ambientThemeId = prefs[Keys.ambientThemeId] ?: "",
            waterThemeId = prefs[Keys.waterThemeId] ?: ""
        )
    }

    private fun startOfDayMillis(): Long {
        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)
        return cal.timeInMillis
    }
}
