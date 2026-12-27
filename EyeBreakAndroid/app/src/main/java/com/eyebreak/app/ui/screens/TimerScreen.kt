package com.eyebreak.app.ui.screens

import androidx.compose.animation.*
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.eyebreak.app.models.*
import com.eyebreak.app.services.TimerViewModel
import com.eyebreak.app.ui.components.*
import com.eyebreak.app.ui.theme.*
import java.util.Calendar

@Composable
fun TimerScreen(viewModel: TimerViewModel) {
    val timerState by viewModel.timerState.collectAsState()
    val settings by viewModel.settings.collectAsState()

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp)
    ) {
        // Timer Status Banner
        item {
            TimerStatusBanner(
                timerState = timerState,
                settings = settings,
                onStart = { viewModel.start() },
                onStop = { viewModel.stop() },
                onBreakNow = { viewModel.takeBreakNow() },
                onSkipBreak = { viewModel.skipBreak() },
                onPause = { viewModel.pause() },
                onResume = { viewModel.resume() }
            )
        }

        // Timers Section
        item { SectionHeader("Timers") }
        item {
            SettingsCard {
                TimerSummaryRow(
                    icon = Icons.Default.RemoveRedEye,
                    title = "Eye Break",
                    status = when (timerState.state) {
                        TimerState.IDLE -> "Off"
                        TimerState.WORKING -> "Counting down"
                        TimerState.PRE_BREAK -> "Break starting soon"
                        TimerState.BREAKING -> "On a break"
                        TimerState.PAUSED -> timerState.pauseReason?.displayText ?: "Paused"
                    },
                    countdown = if (timerState.state.isActive) formatTime(timerState.remainingSeconds) else null,
                    accentColor = EyeBreakBlue
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                TimerSummaryRow(
                    icon = Icons.Default.AutoAwesome,
                    title = "Ambient Reminder",
                    status = if (settings.ambientRemindersEnabled) "On" else "Off",
                    countdown = null,
                    accentColor = EyeBreakOrange
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                TimerSummaryRow(
                    icon = Icons.Default.WaterDrop,
                    title = "Water Reminder",
                    status = if (settings.waterReminderEnabled) "On" else "Off",
                    countdown = null,
                    accentColor = EyeBreakBlue
                )
            }
        }

        // General Settings
        item { SectionHeader("General") }
        item {
            SettingsCard {
                SettingsToggleRow(
                    title = "Auto-Start Timer",
                    subtitle = "Start the break timer when the app launches",
                    checked = settings.autoStartTimer,
                    onCheckedChange = { viewModel.updateSettings { s -> s.copy(autoStartTimer = it) } }
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                SettingsToggleRow(
                    title = "Enable Sound Effects",
                    checked = settings.soundEnabled,
                    onCheckedChange = { viewModel.updateSettings { s -> s.copy(soundEnabled = it) } }
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                SettingsToggleRow(
                    title = "Allow Skipping Breaks",
                    subtitle = "When off, breaks cannot be skipped",
                    checked = settings.allowSkippingBreaks,
                    onCheckedChange = { viewModel.updateSettings { s -> s.copy(allowSkippingBreaks = it) } }
                )
            }
        }

        // Session Type
        item { SectionHeader("Session Type") }
        item {
            SettingsCard {
                SessionType.entries.forEach { type ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        RadioButton(
                            selected = settings.sessionType == type,
                            onClick = { viewModel.updateSessionType(type) }
                        )
                        Spacer(Modifier.width(8.dp))
                        Column {
                            Text(type.displayName, style = MaterialTheme.typography.bodyLarge)
                            Text(
                                when (type) {
                                    SessionType.STANDARD -> "Every 20 min, look 20 feet away for 20 sec"
                                    SessionType.POMODORO -> "25 minutes work, 5 minutes break"
                                    SessionType.CUSTOM -> "Customize your own intervals"
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }
        }

        // Smart Schedule
        item { SectionHeader("Smart Schedule") }
        item {
            SettingsCard {
                SettingsToggleRow(
                    title = "Enable Smart Schedule",
                    subtitle = "Pause breaks outside your work hours",
                    checked = settings.smartScheduleEnabled,
                    onCheckedChange = { viewModel.updateSettings { s -> s.copy(smartScheduleEnabled = it) } }
                )

                if (settings.smartScheduleEnabled) {
                    Divider(modifier = Modifier.padding(vertical = 8.dp))

                    Text(
                        "Work Hours",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(8.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceEvenly,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("Start", style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                            Text(
                                AppSettings.timeString(settings.workHoursStart),
                                style = MaterialTheme.typography.titleMedium
                            )
                        }
                        Icon(Icons.Default.ArrowForward, contentDescription = null,
                            tint = MaterialTheme.colorScheme.onSurfaceVariant)
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("End", style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                            Text(
                                AppSettings.timeString(settings.workHoursEnd),
                                style = MaterialTheme.typography.titleMedium
                            )
                        }
                    }

                    Spacer(Modifier.height(12.dp))
                    Text(
                        "Active Days",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(8.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        listOf(
                            Calendar.SUNDAY, Calendar.MONDAY, Calendar.TUESDAY,
                            Calendar.WEDNESDAY, Calendar.THURSDAY, Calendar.FRIDAY,
                            Calendar.SATURDAY
                        ).forEach { day ->
                            DayButton(
                                dayName = AppSettings.dayName(day),
                                isActive = settings.activeDays.contains(day),
                                onClick = {
                                    viewModel.updateSettings { s ->
                                        val newDays = s.activeDays.toMutableSet()
                                        if (newDays.contains(day)) newDays.remove(day) else newDays.add(day)
                                        s.copy(activeDays = newDays)
                                    }
                                },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }

                    Spacer(Modifier.height(12.dp))

                    val isActive = settings.shouldShowBreaksNow
                    Surface(
                        shape = RoundedCornerShape(8.dp),
                        color = if (isActive) Color(0xFF00B894).copy(alpha = 0.1f)
                                else EyeBreakOrange.copy(alpha = 0.1f)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(
                                if (isActive) Icons.Default.CheckCircle else Icons.Default.PauseCircle,
                                contentDescription = null,
                                tint = if (isActive) Color(0xFF00B894) else EyeBreakOrange,
                                modifier = Modifier.size(16.dp)
                            )
                            Text(
                                if (isActive) "Breaks Active Now" else "Breaks Paused (Outside Work Hours)",
                                style = MaterialTheme.typography.bodySmall,
                                fontWeight = FontWeight.Medium,
                                color = if (isActive) Color(0xFF00B894) else EyeBreakOrange
                            )
                        }
                    }
                }
            }
        }

        // Reset
        item { SectionHeader("Reset") }
        item {
            SettingsCard {
                TextButton(
                    onClick = { viewModel.resetSettings() },
                    colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error)
                ) {
                    Icon(Icons.Default.RestartAlt, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text("Reset to Defaults")
                }
            }
        }
    }
}

@Composable
fun TimerStatusBanner(
    timerState: TimerUiState,
    settings: AppSettings,
    onStart: () -> Unit,
    onStop: () -> Unit,
    onBreakNow: () -> Unit,
    onSkipBreak: () -> Unit,
    onPause: () -> Unit,
    onResume: () -> Unit
) {
    val statusColor = when (timerState.state) {
        TimerState.IDLE -> MaterialTheme.colorScheme.onSurfaceVariant
        TimerState.WORKING -> MaterialTheme.colorScheme.primary
        TimerState.PRE_BREAK -> EyeBreakOrange
        TimerState.BREAKING -> EyeBreakGreen
        TimerState.PAUSED -> EyeBreakYellow
    }

    val statusIcon = when (timerState.state) {
        TimerState.IDLE -> Icons.Default.RemoveRedEye
        TimerState.WORKING -> Icons.Default.Visibility
        TimerState.PRE_BREAK -> Icons.Default.NotificationsActive
        TimerState.BREAKING -> Icons.Default.VisibilityOff
        TimerState.PAUSED -> Icons.Default.PauseCircle
    }

    Column {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .background(MaterialTheme.colorScheme.surfaceVariant)
                .padding(horizontal = 20.dp, vertical = 14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Status icon in colored circle
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(statusColor.copy(alpha = 0.16f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    statusIcon,
                    contentDescription = null,
                    tint = statusColor,
                    modifier = Modifier.size(20.dp)
                )
            }

            Spacer(Modifier.width(14.dp))

            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = timerState.statusText.uppercase(),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    letterSpacing = 0.6.sp,
                    maxLines = 1
                )
                AnimatedContent(
                    targetState = timerState.countdownText,
                    transitionSpec = { fadeIn() togetherWith fadeOut() },
                    label = "countdown"
                ) { text ->
                    Text(
                        text = text,
                        style = if (timerState.state.isActive)
                            MaterialTheme.typography.headlineMedium
                        else
                            MaterialTheme.typography.bodyLarge,
                        fontWeight = if (timerState.state.isActive) FontWeight.SemiBold else FontWeight.Normal,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }

            // Control buttons
            when (timerState.state) {
                TimerState.IDLE -> {
                    FilledTonalButton(onClick = onStart) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("Start")
                    }
                }
                TimerState.WORKING, TimerState.PRE_BREAK -> {
                    OutlinedButton(onClick = onBreakNow) {
                        Text("Break", maxLines = 1)
                    }
                    Spacer(Modifier.width(8.dp))
                    IconButton(onClick = onPause) {
                        Icon(Icons.Default.Pause, contentDescription = "Pause")
                    }
                }
                TimerState.BREAKING -> {
                    if (settings.allowSkippingBreaks) {
                        OutlinedButton(onClick = onSkipBreak) {
                            Icon(Icons.Default.SkipNext, contentDescription = null, modifier = Modifier.size(18.dp))
                            Spacer(Modifier.width(4.dp))
                            Text("Skip")
                        }
                    }
                }
                TimerState.PAUSED -> {
                    FilledTonalButton(onClick = onResume) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("Resume")
                    }
                    Spacer(Modifier.width(8.dp))
                    IconButton(onClick = onStop) {
                        Icon(Icons.Default.Stop, contentDescription = "Stop")
                    }
                }
            }
        }

        // Progress bar
        val progress = when (timerState.state) {
            TimerState.WORKING, TimerState.PRE_BREAK -> {
                val total = settings.workIntervalSeconds.toFloat()
                if (total > 0) 1f - timerState.remainingSeconds / total else 0f
            }
            TimerState.BREAKING -> {
                val total = settings.breakDurationSeconds.toFloat()
                if (total > 0) 1f - timerState.remainingSeconds / total else 0f
            }
            else -> 0f
        }
        LinearProgressIndicator(
            progress = progress.coerceIn(0f, 1f),
            modifier = Modifier
                .fillMaxWidth()
                .height(3.dp),
            color = statusColor,
            trackColor = MaterialTheme.colorScheme.surfaceVariant
        )
    }
}

private fun formatTime(totalSeconds: Int): String {
    val minutes = totalSeconds / 60
    val seconds = totalSeconds % 60
    return "%d:%02d".format(minutes, seconds)
}
